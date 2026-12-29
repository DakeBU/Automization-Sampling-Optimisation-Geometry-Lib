"""Offline regressions for the licensed PaperLib intake."""
import sys
import shutil
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools"), str(ROOT / "website/scripts")]
import paperlib_markov as intake
import paperlib_markov_reader as reader


class PaperLibIntake(unittest.TestCase):
    def test_effective_versions_must_be_the_exact_release(self):
        pin = "leanprover/lean4:v4.33.0"
        lean = "Lean (version 4.33.0, x86_64-unknown-linux-gnu, commit abc, Release)"
        lake = "Lake version 5.0.0-src+abc (Lean version 4.33.0)"
        intake.check_compiler(lean, lake, pin, "external project")
        for a, b in [(lean.replace("4.33.0", x), lake) for x in ("4.36.0", "4.33.0-rc1", "4.33.0+local")] + [
                (lean, lake.replace("4.33.0", "4.36.0"))]:
            with self.subTest(lean=a, lake=b), self.assertRaisesRegex(ValueError, "ELAN_TOOLCHAIN"):
                intake.check_compiler(a, b, pin, "external project")

    def test_nested_comments_strings_and_line_comments(self):
        src = '/- text " -- /- axiom hidden : False -/ -/\nimport Mathlib\n-- axiom alsoHidden\n' + 'def s := "axiom bogus /-"\nmegatheorem realClaim : True\n'
        code = intake.commands(src)
        self.assertEqual(intake.DIRECT_IMPORT.findall(code), ["Mathlib"])
        self.assertEqual(intake.RISK.findall(code), [("megatheorem", "realClaim")])

    def test_cache_is_optional_but_an_existing_wrong_revision_is_not_repaired(self):
        dep = {"type": "git", "name": "mathlib", "rev": "abc"}
        with tempfile.TemporaryDirectory() as tmp:
            cache = Path(tmp)
            intake.check_cached_revisions(cache, [dep])
            (cache / "mathlib/.git").mkdir(parents=True)
            with patch.object(intake, "git", return_value=b"def\n") as read_only:
                with self.assertRaisesRegex(ValueError, "not at locked abc"):
                    intake.check_cached_revisions(cache, [dep])
                read_only.assert_called_once_with(cache / "mathlib", "rev-parse", "HEAD")

    def test_deleted_nested_module_breaks_tree(self):
        data = intake.load()
        cut = dict(data, modules=[r for r in data["modules"] if r["path"] != "Controlled/Basic.lean"])
        with self.assertRaisesRegex(ValueError, "complete subtree"):
            intake.validate(cut)

    def test_complete_bundle_and_reader(self):
        data = intake.load()
        intake.check_bundle(data)
        html = reader.render()
        self.assertEqual(html.count("<li data-resource-entry "), len(data["modules"]))
        self.assertEqual(html.count("Exact Lean:"), 6 + len(intake.validate_vendor(data)))
        self.assertEqual([len(layer) for layer in intake.closed_layers(data)], [8, 1])
        self.assertEqual(intake.closed_layers(data)[1], ["RunLengthEmbedding.lean"])
        self.assertIn("theorem reversible_iff_fixed_on_positive", html)
        self.assertIn("paperlib-markov-source.zip", html)

    def test_only_the_locked_support_unlocks_the_drift_pair(self):
        data = intake.load()
        flat = lambda layers: {p for group in layers for p in group}
        plain = flat(intake.closed_layers(data))
        extended = flat(intake.closed_layers(data, {intake.QUADRATIC}))
        self.assertEqual(extended - plain, {"DriftAnalysis/NegativeDriftMGF.lean",
                                            "DriftAnalysis/SymWalkSurvival.lean"})
        spectral = {"SpectralGapBernstein/MarkovL2.lean"}
        self.assertEqual(flat(intake.closed_layers(data, {intake.POWER})) - plain, spectral)
        process = {"SmallStep/Defs.lean", "FosterLyapunovDrift.lean"}
        self.assertEqual(flat(intake.closed_layers(data, {intake.PROCESS})) - plain, process)
        fixed = {"SmallStep/UniformReachability.lean", "StochasticBarrier.lean"}
        property_name = "TauCeti.Probability.MarkovChain.MarkovProperty"
        self.assertEqual(flat(intake.closed_layers(data, {property_name})) - plain, fixed)
        consumers = {"SmallStep/NormanVariance.lean", "SpectralGapBernstein/BlockMGF.lean"}
        prior = extended | spectral | process | fixed | consumers
        bernstein = {"SpectralGapBernstein/JiangBernstein.lean"}
        absorbing = "TauCeti.Probability.MarkovChain.Examples.Absorbing"
        support_names = intake.support_modules()
        self.assertEqual(flat(intake.closed_layers(data, support_names - {absorbing, "TauCeti.Probability.Kernel.Invariance"})), prior)
        self.assertEqual(flat(intake.closed_layers(data, support_names - {absorbing})), prior | bernstein)
        hitting = {"HomogeneousHitting.lean", "PotentialTheory.lean", "ConductanceDigraph.lean",
                   "ChainExitProb.lean", "TraceReduction.lean"}
        self.assertEqual(set(intake.validate_vendor(data)), prior | bernstein | hitting)
        with tempfile.TemporaryDirectory() as tmp:
            support = Path(tmp) / "support"
            shutil.copytree(intake.SOURCE_ZIP.parent / "support", support)
            self.assertEqual(intake.support_modules(support), intake.support_modules())
            self.assertEqual(len(intake.support_modules(support)), 15)
            (support / "LICENSE").write_text("wrong license", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Wrong source or license"):
                intake.support_modules(support)
            (support / "Unreviewed.lean").write_text("-- unlisted", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Unexpected TauCeti"):
                intake.support_modules(support)

    def test_spectral_card_connects_an_actual_sampler_without_a_gap_claim(self):
        html = reader.render()
        self.assertEqual(html.count('id="spectral"'), 1)
        self.assertIn("theorem isReversible_iff_isSelfAdjoint_markovL2Op", html)
        self.assertIn("(randomScan_isReversible π).invariant", html)
        self.assertIn("supplies no strict contraction rate", html)
        graph = intake.json.loads((ROOT / "website/content/functor_hypergraph.json").read_text(encoding="utf-8"))
        edge = next(e for e in graph["hyperedges"] if e["id"] == "transport:mcmc-stationary-pair-reversal")
        self.assertEqual(edge["status"], "not-Lean-certified")
        self.assertIn("paperlib-spectral-e40841e", edge["source_ids"])
        self.assertIn(intake.PIN, graph["sources"]["paperlib-spectral-e40841e"]["url"])

    def test_modified_support_and_path_examples(self):
        with tempfile.TemporaryDirectory() as tmp:
            support = Path(tmp) / "support"
            shutil.copytree(intake.SOURCE_ZIP.parent / "support", support)
            traj = support / "TauCeti/Probability/Kernel/IonescuTulcea/Traj.lean"
            body = traj.read_text(encoding="utf-8")
            self.assertIn("Copyright (c) 2024 Etienne Marion.", body)
            traj.write_text(body.replace("Changes:", "Edits:"), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "missing its attribution"):
                intake.support_modules(support)
        html = reader.render()
        self.assertIn('id="step-moments"', html)
        self.assertIn('id="drift-tail"', html)
        self.assertIn('drift.prob_ge_le', html)
        self.assertIn('not the chance of ever leaving a set', html)

    def test_fixed_time_property_consumers_have_distinct_reader_anchors(self):
        html = reader.render()
        for anchor in ("return-visits", "path-safety", "step-variance", "density-contraction"):
            self.assertEqual(html.count(f'id="{anchor}"'), 1)
        self.assertIn("finiteHorizonSafetyProb_const_ge_of_barrier", html)
        self.assertIn("eLpNorm_rnDeriv_comp_le (randomScan π)", html)
        self.assertIn("No independent trials, stationary law, or limiting visit frequency", html)
        self.assertIn("does not transfer unbounded costs", html)
        self.assertIn('id="bernstein-tail"', html)
        self.assertIn("exists_nonReversible_markovChain_jiangBernstein", html)


if __name__ == "__main__":
    unittest.main()
