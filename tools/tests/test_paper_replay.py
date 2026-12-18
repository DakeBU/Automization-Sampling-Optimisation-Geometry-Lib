"""Check the supported paper downloads through their shared archive writer."""
import json
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools"), str(ROOT / "website/scripts")]

import paper_replay


class PaperReplayTests(unittest.TestCase):
    def check_paper(self, case, support_item, original_test, theorem_prefixes):
        paper = paper_replay.PAPERS[case]
        with tempfile.TemporaryDirectory() as work:
            output = Path(work)
            paper_replay.write_archive(output, paper)
            with zipfile.ZipFile(output / paper.download) as archive:
                manifest = json.loads(archive.read("MANIFEST.json"))
                workspace = json.loads(archive.read("workspace.json"))
                driver = archive.read(paper.driver).decode().splitlines()
                index = archive.read("PAPER-INDEX.md").decode()
                self.assertEqual((manifest["workspace_id"], manifest["build_target"], manifest["conversion_window"]),
                                 (case, paper.target, paper.window))
                self.assertIn(paper.window, archive.namelist())
                self.assertLessEqual(theorem_prefixes, {t["title"].split(". ", 1)[0] for t in workspace["theorems"]})
                if paper.name == "PBPS":
                    self.assertIn("## Index by original paper number", index)
                    self.assertEqual(index.count("### "), 30)
                    suite = manifest["numbered_result_suite"]
                    self.assertIn(f"import {suite}", driver)
                    suite_text = archive.read(suite.replace(".", "/") + ".lean").decode()
                    labels = [line[3:] for line in suite_text.splitlines() if line.startswith("-- ")]
                    printed = [line.split(" · ")[0][4:] for line in index.splitlines()
                               if line.startswith(("### Theorem ", "### Proposition ", "### Lemma ", "### Corollary "))]
                    self.assertEqual(labels, printed)
                    self.assertEqual(len(labels), 25)
                    for name in ("Tests.ProximalBPSSharpCorrectorEnergy.genuine_actual_modified_energy_equivalence",
                                 "ProximalBPSConditionalAffineEnergyTest.conditional_affine_approximation_and_energy"):
                        self.assertIn("#print axioms " + name, suite_text)
                    for name in ("JointLawGeometry", "HalfTurnMarkov", "HalfTurnSemigroup",
                                 "MacroscopicCoercivity", "TwoSidedCovariance", "OptimizedComplexity"):
                        self.assertIn(f"AutoSamplingTheory/ExampleCases/ProximalBPS/{name}.lean", archive.namelist())
                    self.assertIn("genuine_actual_modified_energy_equivalence`](Tests/ProximalBPSSharpCorrectorEnergy.lean)", index)
                    self.assertIn("### Definition D.2", index)
                    self.assertIn("### Proposition 4.2", index)
                    self.assertIn("## Verified Lean declarations", index)
                    for n, entry in enumerate(manifest["entries"], 1):
                        if entry["item"] == "pbps-actual-affine-position-evolution":
                            source_index = index.split("## Verified Lean declarations", 1)[0]
                            self.assertIn(f"[entry {n}](#entry-{n})", source_index)
                if paper.name == "SPHMC":
                    original_index = index.split("## Verified Lean declarations", 1)[0]
                    self.assertEqual(original_index.count("### "), 62)
                    self.assertEqual(original_index.count("### Theorem 1.3 ·"), 1)
                    composition_row = original_index.split("### Theorem 1.3 ·", 1)[1].split("### Remark 1.4", 1)[0]
                    self.assertIn("#cold-high-accuracy)", composition_row)
                    tv_rows = [n for n, r in enumerate(manifest["entries"], 1)
                               if r["item"] == "sphmc-markov-tv-contraction"]
                    self.assertEqual(len(tv_rows), 1)
                    self.assertIn(f"[entry {tv_rows[0]}](#entry-{tv_rows[0]})", composition_row)
                    self.assertNotIn("Checked conclusion", composition_row)
                    references = {r["id"]: r["url"] for r in manifest["source_records"]}
                    self.assertEqual(references, {"sphmc-2026": "https://arxiv.org/html/2609.06906v1",
                                                  "pbps-2026": "https://arxiv.org/html/2609.06905v1"})
                    for theorem in workspace["theorems"]:
                        expected = list(references) if theorem["id"] == "cold-high-accuracy" else ["sphmc-2026"]
                        self.assertEqual(theorem["source_ids"], expected)
                    composition = archive.read("workspace.html").decode().split("Theorem 1.3.", 1)[1]
                    self.assertTrue(all(f'href="{url}"' in composition for url in references.values()))
                rows = [(n, r) for n, r in enumerate(manifest["entries"], 1) if r["item"] == support_item]
                self.assertEqual(len(rows), 1)
                number, row = rows[0]
                self.assertIn(original_test, row["tests"])
                self.assertIn(original_test.replace(".", "/") + ".lean", archive.namelist())
                self.assertEqual(driver.count("import " + original_test), 1)
                self.assertEqual(driver.count("#print axioms " + row["declaration"]), 1)
                self.assertIn(f"[entry {number}](#entry-{number})", index)
                self.assertIn(f"proofs/source-{support_item}.html", row["reader"])

    def test_pbps_keeps_its_own_energy_test_and_original_route(self):
        self.check_paper("ASTIS-SW-PBPS-2026", "pbps-actual-one-step-energy", "Tests.ProximalBPSActualOneStepEnergy",
                         {"Corollary 4.4", "Theorem 3.5", "Theorem 4.3"})

    def test_pbps_original_numbers_have_unique_printed_anchors_and_reviewed_links(self):
        import paper_number_index
        import samplewiki_companions

        model = samplewiki_companions.load()
        case = next(case for case in model["cases"] if case["id"] == "ASTIS-SW-PBPS-2026")
        items = paper_replay.publication.load()
        data = paper_replay.publication.inputs()
        rows = paper_number_index.resolve(case, model["sources"]["pbps-2026"], items, data)
        # A1–A4 are the arXiv HTML section IDs for the four printed appendices.
        sections = [("2", "S2", 2), ("3", "S3", 6), ("4", "S4", 4),
                    ("A", "A1", 3), ("B", "A2", 4), ("C", "A3", 6), ("D", "A4", 5)]
        expected = [(f"{number}.{i}", f"{section}.Thmtheorem{i}")
                    for number, section, count in sections for i in range(1, count + 1)]
        self.assertEqual([(r["number"], r["fragment"]) for r in rows], expected)
        self.assertEqual([r["number"] for r in rows if r["kind"] == "Definition"], ["2.2", "D.1", "D.2"])
        self.assertEqual([r["number"] for r in rows if r["kind"] == "Remark"], ["3.6", "D.5"])
        blob = paper_replay.REPOSITORY + "/blob/" + "a" * 40 + "/"
        page = paper_number_index.html(rows, "../../../", blob)
        test = next(r["test"] for r in rows if r["number"] == "B.3")
        self.assertEqual(test.full_name, "Tests.ProximalBPSSharpCorrectorEnergy.genuine_actual_modified_energy_equivalence")
        self.assertIn(f'href="{blob}{test.source_file}#L{test.source_line}"', page)
        self.assertIn("Original lemma B.3", page)
        self.assertNotIn('class="paper-verified-index"', page)
        self.assertNotIn('class="paper-verified-unit"', page)
        for row in rows:
            self.assertEqual(page.count(f'id="{row["id"]}"'), 1)
            self.assertEqual(page.count(f'href="{row["url"]}"'), 1)
            for _, _, path in row["links"]:
                self.assertIn(f'href="../../../{path}"', page)
            if route := row.get("route"):
                self.assertIn(f'href="#{route}"', page)
        with self.assertRaisesRegex(ValueError, "no reviewed publication"):
            paper_number_index.resolve(case, model["sources"]["pbps-2026"], [], data)

    def test_sphmc_original_numbers_separate_algorithms_and_share_the_composition_route(self):
        import paper_number_index
        import samplewiki_companions

        model = samplewiki_companions.load()
        case = next(case for case in model["cases"] if case["id"] == "ASTIS-SW-SPHMC-2026")
        routes = case["theorems"] + model["composition"]["theorems"]
        rows = paper_number_index.resolve(case, model["sources"]["sphmc-2026"], paper_replay.publication.load(),
                                          paper_replay.publication.inputs(), route_theorems=routes)
        sections = [("1", "S1", 4), ("3", "S3", 4), ("4", "S4", 17), ("5", "S5", 9),
                    ("6", "S6", 6), ("7", "S7", 2), ("A", "A1", 4), ("B", "A2", 2),
                    ("C", "A3", 8), ("D", "A4", 4), ("E", "A5", 2)]
        expected = [(f"{number}.{i}", f"{section}.Thmtheorem{i}")
                    for number, section, count in sections for i in range(1, count + 1)]
        self.assertEqual([(row["number"], row["fragment"]) for row in rows], expected)
        self.assertEqual([r["number"] for r in rows if r["kind"] == "Algorithm"],
                         ["3.1", "3.2", "3.3", "3.4", "A.3", "D.2", "E.1"])
        self.assertEqual([r["number"] for r in rows if r["kind"] == "Remark"], ["1.4", "4.12"])
        self.assertIn("53 numbered results.", paper_number_index.coverage(rows))
        composition = next(row for row in rows if row["number"] == "1.3")
        self.assertEqual(composition["route"], model["composition"]["theorems"][0]["id"])
        self.assertNotIn("conclusion_item", composition)
        self.assertEqual(composition["support_items"], [
            "sphmc-markov-tv-contraction", "pbps-actual-input-accuracy", "pbps-actual-input-cost",
        ])

    def test_sphmc_composition_uses_one_canonical_tv_declaration(self):
        self.check_paper("ASTIS-SW-SPHMC-2026", "sphmc-markov-tv-contraction", "Tests.KernelTotalVariation",
                         {"Theorem 1.1", "Theorem 1.2", "Theorem 5.1", "Theorem 1.3"})
