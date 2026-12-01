from __future__ import annotations

import json
import html
import re
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import astis_site
from astis_site import (
    RegistryEntry,
    SourceDeclaration,
    validate_chapter_1_evidence,
)
from astis_site_source_index import source_index_from_project_scan


DECLARATION_NAME = "AutoSamplingTheory.Example.proved"
ROOT = Path(__file__).resolve().parents[2]
RIGOROUS_REFERENCES = ROOT / "website" / "static" / "rigorous-references.json"
RIGOROUS_LESSONS = ROOT / "website" / "static" / "rigorous-lessons.json"


def planned_item(index: int) -> dict[str, object]:
    return {
        "id": f"chapter1-statement-{index}",
        "source_route_id": f"chewi-chapter1-statement-{index}",
        "source_correspondence_id": "",
        "source_kind": f"Statement {index}",
        "book_page": 3,
        "pdf_page": 15,
        "page": "book 3 / PDF 15",
        "source_url": "https://chewisinho.github.io/main.pdf#page=15",
        "coverage_kind": "proved_theorem",
        "coverage_status": "planned",
        "required_declarations": [],
        "focused_tests": [],
        "registry_keys": [],
        "residual_blockers": ["Lean proof not yet implemented."],
    }


def matrix() -> list[dict[str, object]]:
    return [planned_item(index) for index in range(1, 126)]


def declaration() -> SourceDeclaration:
    return SourceDeclaration(
        full_name=DECLARATION_NAME,
        short_name="proved",
        kind="theorem",
        module="AutoSamplingTheory.Example",
        source_file="AutoSamplingTheory/Example.lean",
        source_line=1,
        source_text="theorem proved : True := by simp",
        docstring="",
        anchor="decl-proved",
        has_placeholder=False,
        placeholder_tokens=[],
    )


def registry_entry() -> RegistryEntry:
    return RegistryEntry(
        key="example.proved",
        local_decl=DECLARATION_NAME,
        upstream_decl="",
        upstream_file="",
        status="formalizedLocal",
        tags=[],
        sald_use="",
        note="",
        source_file="AutoSamplingTheory/Example.lean",
        explicit_test=False,
    )


class SourceIndexTests(unittest.TestCase):
    def test_registry_dependencies_respect_import_closure(self) -> None:
        entries = astis_site.parse_registry()
        with patch.object(astis_site, 'source_index',
                          side_effect=lambda: source_index_from_project_scan(astis_site)):
            entries, _ = astis_site.enrich_entries(entries)
        by_name = {entry.local_decl: entry for entry in entries}
        converse = by_name[
            'AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexGradientConverse.'
            'strongConvexOn_of_gradient_inner_lower_bound']
        # It only imports Mathlib; .const_mul is a derivative operation, not
        # the similarly named ASTIS LogConcaveOn.const_mul theorem.
        self.assertEqual(converse.dependencies, [])
        forward = by_name[
            'AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexFirstOrder.'
            'gradient_inner_lower_bound_of_strongConvexOn']
        self.assertIn(
            'AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexFirstOrder.'
            'firstOrder_lower_bound_of_strongConvexOn', forward.dependencies)

        marked = by_name["AutoSamplingTheory.ExampleCases.ProximalBPS."
                         "ActualMarkedBounceCompensator.actual_marked_bounce_compensator"]
        self.assertNotIn("AutoSamplingTheory.TechnicalLemmas.Geometry.LogConcavity.LogConcaveOn.mul",
                         marked.dependencies)
        self.assertIn("AutoSamplingTheory.ExampleCases.ProximalBPS."
                      "ActualAbsoluteNextEventTime.actual_absolute_next_event_time_law", marked.dependencies)
        half_turn = by_name["AutoSamplingTheory.ExampleCases.ProximalBPS."
                            "ActualAugmentedHalfTurnL2.actual_augmented_half_turn_l2"]
        self.assertNotIn("AutoSamplingTheory.TechnicalLemmas.Geometry.LogConcavity.LogConcaveOn.prod",
                         half_turn.dependencies)
        log_concavity = "AutoSamplingTheory.TechnicalLemmas.Geometry.LogConcavity.LogConcaveOn."
        for method in ("quasiconcaveOn", "restrict_superlevel"):
            self.assertIn(log_concavity + "convex_superlevel", by_name[log_concavity + method].dependencies)

        gibbs_shape = by_name["AutoSamplingTheory.TechnicalLemmas.Geometry.LogConcavity."
                              "logConcaveOn_const_mul_exp_neg_of_convexOn"]
        with self.subTest(consumer=gibbs_shape.short_name):
            self.assertIn(log_concavity + "const_mul", gibbs_shape.dependencies)
        stoch = "AutoSamplingTheory.TechnicalLemmas.StochasticProcesses."
        ito = by_name[stoch + "ElementaryItoIsometry.integral_weightedIncrement_sq"]
        with self.subTest(consumer=ito.short_name):
            self.assertIn(stoch + "BrownianMotion.IsBrownianMotionWithFiltration.integral_increment_sq",
                          ito.dependencies)

    def test_registry_matches_qualified_names_without_guessing_dot_receivers(self) -> None:
        # The lexical fixture includes deliberately ambiguous and unresolved spellings.
        sources = [
            ("AutoSamplingTheory/Geometry.lean", """namespace Geometry
def LogConcaveOn (s f : Nat) := True
theorem Property := True
theorem make (h : Property) : LogConcaveOn s (fun x => (f x)) := h
theorem unrelated (h : LogConcaveOn s f) : Property := h
theorem partial (x y : Nat) : LogConcaveOn s f := h
theorem compound (h : Property) : LogConcaveOn s f → Property := h
theorem generic {LogConcaveOn : Type} (h : LogConcaveOn) : LogConcaveOn := h
theorem LogConcaveOn.mul := 1
theorem LogConcaveOn.prod := 2
end Geometry"""),
            ("AutoSamplingTheory/Other.lean", """namespace Other
theorem Pair.prod := 3
theorem Geometry.LogConcaveOn.prod := 4
end Other"""),
            ("AutoSamplingTheory/Use.lean", """import AutoSamplingTheory.Geometry
import AutoSamplingTheory.Other
namespace Use
theorem projected (hG hD : Prop) := (hG.mul hD, (id hG).mul hD, hG.prod hD)
-- LogConcaveOn.mul, Other.Pair.prod
theorem exactNames := (LogConcaveOn.mul, _root_.Geometry.LogConcaveOn.prod)
theorem partialName := Pair.prod
theorem binderCrossScope (h : Geometry.LogConcaveOn s f) := h.mul
theorem localFactory (h : Geometry.LogConcaveOn s f) (make : Other) := (make h).mul
theorem methodFromCall := (Geometry.make h).mul
theorem unrelatedResult := (Geometry.unrelated h).mul
theorem partialApplication := (Geometry.partial x).mul
theorem compoundResult := (Geometry.compound h).mul
theorem genericResult := (Geometry.generic h).mul
theorem localType {LogConcaveOn : Type} (h : LogConcaveOn) := h.mul
theorem chained := LogConcaveOn.mul.mp
theorem absolute := Geometry.LogConcaveOn.prod
theorem wrongRoot := _root_.LogConcaveOn.prod
theorem ambiguous := prod
end Use
namespace Geometry.LogConcaveOn
theorem localName := prod
theorem typedReceiver (hf : LogConcaveOn s f) := hf.mul
theorem foreignReceiver (hG : Measurable G) := hG.mul
theorem rebound (hf : LogConcaveOn s f) := fun hf => hf.mul
end Geometry.LogConcaveOn
namespace Geometry.LogConcaveOn.Inner
theorem parentScope := prod
end Geometry.LogConcaveOn.Inner"""),
        ]
        modules, declarations = astis_site.scan_project_sources(sources)
        entries = [RegistryEntry(d.full_name, d.full_name, "", "", "formalizedLocal", [], "", "")
                   for d in declarations if d.full_name != "Geometry.LogConcaveOn"]
        with patch.object(astis_site, "scan_project_sources", return_value=(modules, declarations)), \
                patch.object(astis_site, "source_index", side_effect=lambda: source_index_from_project_scan(astis_site)):
            astis_site.enrich_entries(entries)
        deps = {entry.local_decl: set(entry.dependencies) for entry in entries}
        self.assertEqual(deps["Use.projected"], set())
        self.assertEqual(deps["Use.exactNames"], {"Geometry.LogConcaveOn.mul", "Geometry.LogConcaveOn.prod"})
        self.assertEqual(deps["Use.partialName"], {"Other.Pair.prod"})
        self.assertIn("Geometry.LogConcaveOn.mul", deps["Use.binderCrossScope"])
        self.assertIn("Geometry.LogConcaveOn.mul", deps["Use.methodFromCall"])
        for case in ("localFactory", "unrelatedResult", "partialApplication", "compoundResult",
                     "genericResult", "localType"):
            self.assertNotIn("Geometry.LogConcaveOn.mul", deps["Use." + case])
        self.assertEqual(deps["Use.chained"], {"Geometry.LogConcaveOn.mul"})
        self.assertEqual(deps["Use.absolute"], {"Geometry.LogConcaveOn.prod"})
        self.assertEqual(deps["Use.wrongRoot"], set())
        self.assertEqual(deps["Use.ambiguous"], set())
        self.assertEqual(deps["Geometry.LogConcaveOn.localName"], {"Geometry.LogConcaveOn.prod"})
        self.assertEqual(deps["Geometry.LogConcaveOn.Inner.parentScope"], {"Geometry.LogConcaveOn.prod"})
        self.assertEqual(deps["Geometry.LogConcaveOn.typedReceiver"], {"Geometry.LogConcaveOn.mul"})
        self.assertEqual(deps["Geometry.LogConcaveOn.foreignReceiver"], set())
        self.assertEqual(deps["Geometry.LogConcaveOn.rebound"], set())

    def test_dotted_local_name_keeps_enclosing_namespace(self) -> None:
        indexed, _ = source_index_from_project_scan(astis_site)
        self.assertIn(
            "AutoSamplingTheory.TechnicalLemmas.Geometry.LogConcavity.LogConcaveOn.mul",
            indexed,
        )


class SourceLinkPinTests(unittest.TestCase):
    def test_local_exact_links_expand_complete_real_modules(self) -> None:
        paths = [ROOT / "AutoSamplingTheory/TechnicalLemmas/FunctionalInequalities/CenteredDomainPoincare.lean",
                 ROOT / "Tests/CenteredPoincare.lean"]
        with patch.object(astis_site, "project_lean_paths", return_value=paths):
            modules, _ = astis_site.scan_project_sources()
        git = astis_site.GitContext("a" * 40, "local", "", "", False, False, set())
        gate = astis_site.GateEvidence(False, False, "", "", "", [], "renderer test")
        with patch.object(astis_site, "_ACTIVE_GIT", git), patch.object(astis_site, "_ACTIVE_GATE", gate):
            for module in modules:
                with self.subTest(module=module.name):
                    rendered = astis_site.render_source_module(module, [])
                    full = re.search(r'<section id="complete-module-source">.*?<code class="language-lean">(.*?)</code>',
                                     rendered, re.S)
                    self.assertIsNotNone(full)
                    self.assertEqual(html.unescape(full.group(1)), (ROOT / module.source_file).read_text(encoding="utf-8"))
                    self.assertIn("Source excerpt truncated", rendered)
                    for decl in module.declarations:
                        href, label = astis_site.source_href(decl, from_path="declarations/example.html")
                        self.assertTrue(href.endswith("#complete-module-source"))
                        self.assertEqual(label, "local preview source")

    def test_dirty_source_keeps_complete_local_target(self) -> None:
        decl = declaration()
        git = astis_site.GitContext("a" * 40, "local", "", "https://github.com/example/repo",
                                   True, True, {decl.source_file})
        with patch.object(astis_site, "_ACTIVE_GIT", git):
            href, label = astis_site.source_href(decl, from_path="declarations/example.html")
            self.assertTrue(href.endswith("#complete-module-source"))
            self.assertEqual(label, "local preview source")
            git.dirty_files.clear()
            href, label = astis_site.source_href(decl, from_path="declarations/example.html")
            self.assertEqual(href, f"{git.web_root}/blob/{git.commit}/{decl.source_file}#L1")
            self.assertTrue(label.startswith("published source at "))

    def test_historical_local_provenance_is_immutable_but_not_current_source(self) -> None:
        root = "https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib"
        current = "a" * 40
        historical = "b" * 40
        url = f"{root}/blob/{historical}/AutoSamplingTheory/Example.lean"
        self.assertIsNone(
            astis_site.source_commit_link_error(
                url, current, root, require_current_local=False
            )
        )
        self.assertIn(
            "generated commit",
            astis_site.source_commit_link_error(
                url, current, root, require_current_local=True
            ),
        )

    def test_unpinned_local_blob_is_never_accepted(self) -> None:
        root = "https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib"
        url = f"{root}/blob/main/AutoSamplingTheory/Example.lean"
        error = astis_site.source_commit_link_error(
            url, "a" * 40, root, require_current_local=False
        )
        self.assertIn("immutable commit", error)


class ChapterOneEvidenceTests(unittest.TestCase):
    def test_duplicate_source_route_is_rejected(self) -> None:
        items = matrix()
        items[1]["source_route_id"] = items[0]["source_route_id"]
        errors = validate_chapter_1_evidence(
            {"chapter_1_completion_matrix": items, "source_correspondence": []},
            [],
            {},
        )
        self.assertTrue(any("source route is reused 2 times" in error for error in errors))

    def test_complete_item_without_focused_test_is_rejected(self) -> None:
        items = matrix()
        items[0].update(
            {
                "source_correspondence_id": "source-row",
                "coverage_status": "complete",
                "required_declarations": [DECLARATION_NAME],
                "registry_keys": ["example.proved"],
                "residual_blockers": [],
            }
        )
        source = {
            "id": "source-row",
            "source_kind": items[0]["source_kind"],
            "book_page": 3,
            "pdf_page": 15,
            "page": "book 3 / PDF 15",
            "source_url": "https://chewisinho.github.io/main.pdf#page=15",
            "status": "compiled",
            "local_status": "compiled",
            "route_status": "compiled",
        }
        errors = validate_chapter_1_evidence(
            {"chapter_1_completion_matrix": items, "source_correspondence": [source]},
            [registry_entry()],
            {DECLARATION_NAME: declaration()},
        )
        self.assertIn(
            "chapter1-statement-1: complete item has no focused test",
            errors,
        )

    def test_strict_gate_rejects_partial_and_planned_items(self) -> None:
        items = matrix()
        items[0]["coverage_status"] = "partial"
        errors = validate_chapter_1_evidence(
            {"chapter_1_completion_matrix": items, "source_correspondence": []},
            [],
            {},
            require_complete=True,
        )
        self.assertTrue(any("coverage status is partial" in error for error in errors))
        self.assertTrue(any("coverage status is planned" in error for error in errors))

    def test_compiled_metadata_alone_cannot_close_an_item(self) -> None:
        items = matrix()
        items[0].update(
            {
                "source_correspondence_id": "source-row",
                "coverage_status": "complete",
                "residual_blockers": [],
            }
        )
        source = {
            "id": "source-row",
            "source_kind": items[0]["source_kind"],
            "book_page": 3,
            "pdf_page": 15,
            "page": "book 3 / PDF 15",
            "source_url": "https://chewisinho.github.io/main.pdf#page=15",
            "status": "compiled",
            "local_status": "compiled",
            "route_status": "compiled",
        }
        errors = validate_chapter_1_evidence(
            {"chapter_1_completion_matrix": items, "source_correspondence": [source]},
            [],
            {},
        )
        self.assertTrue(any("no required declaration" in error for error in errors))
        self.assertTrue(any("no focused test" in error for error in errors))
        self.assertTrue(any("no Registry key" in error for error in errors))


class RigorousReferenceTests(unittest.TestCase):
    def test_rigorous_reference_asset_has_auditable_structure(self) -> None:
        data = json.loads(RIGOROUS_REFERENCES.read_text(encoding="utf-8"))
        self.assertEqual(data.get("schema_version"), 1)
        entries = data.get("entries")
        self.assertIsInstance(entries, list)
        self.assertGreater(len(entries), 0)

        ids: set[str] = set()
        for entry in entries:
            self.assertIsInstance(entry, dict)
            entry_id = str(entry.get("id", ""))
            self.assertTrue(entry_id)
            self.assertNotIn(entry_id, ids)
            ids.add(entry_id)

            source_items = entry.get("source_items")
            declarations = entry.get("declarations")
            additions = entry.get("astis_additions")
            references = entry.get("references")
            self.assertIsInstance(source_items, list)
            self.assertGreater(len(source_items), 0)
            self.assertIsInstance(declarations, list)
            self.assertGreater(len(declarations), 0)
            self.assertIsInstance(additions, list)
            self.assertGreater(len(additions), 0)
            self.assertIsInstance(references, list)
            self.assertGreater(len(references), 0)

            urls: set[str] = set()
            for reference in references:
                self.assertIsInstance(reference, dict)
                for field in ("kind", "label", "url", "note"):
                    self.assertTrue(str(reference.get(field, "")).strip())
                url = str(reference["url"])
                self.assertTrue(url.startswith("https://"))
                self.assertNotIn(url, urls)
                urls.add(url)

    def test_stochastic_localization_points_to_original_and_formal_sources(self) -> None:
        data = json.loads(RIGOROUS_REFERENCES.read_text(encoding="utf-8"))
        entries = {entry["id"]: entry for entry in data["entries"]}
        ito = entries["chapter-1-ito-integral-localization"]
        kinds = {reference["kind"] for reference in ito["references"]}
        labels = " ".join(reference["label"] for reference in ito["references"])
        self.assertIn("original paper", kinds)
        self.assertIn("classic textbook", kinds)
        self.assertIn("formal library", kinds)
        self.assertIn("Kiyosi Itô", labels)
        self.assertIn("Mathlib", labels)


class RigorousLessonTests(unittest.TestCase):
    def test_rigorous_lessons_contain_formulas_proof_steps_and_lean_nodes(self) -> None:
        data = json.loads(RIGOROUS_LESSONS.read_text(encoding="utf-8"))
        self.assertEqual(data.get("schema_version"), 1)
        entries = data.get("entries")
        self.assertIsInstance(entries, list)
        self.assertGreaterEqual(len(entries), 2)

        ids: set[str] = set()
        for entry in entries:
            self.assertIsInstance(entry, dict)
            entry_id = str(entry.get("id", ""))
            self.assertTrue(entry_id)
            self.assertNotIn(entry_id, ids)
            ids.add(entry_id)
            self.assertTrue(str(entry.get("source_item", "")))
            self.assertTrue(str(entry.get("scope_note", "")))
            declarations = entry.get("declarations")
            formulas = entry.get("formula_latex")
            steps = entry.get("proof_steps")
            self.assertIsInstance(declarations, list)
            self.assertGreater(len(declarations), 0)
            self.assertIsInstance(formulas, list)
            self.assertGreater(len(formulas), 0)
            self.assertTrue(all("\\[" in formula and "\\]" in formula for formula in formulas))
            self.assertIsInstance(steps, list)
            self.assertGreater(len(steps), 0)
            for step in steps:
                self.assertTrue(str(step.get("title", "")).strip())
                self.assertTrue(str(step.get("body", "")).strip())
                nodes = step.get("lean_nodes")
                self.assertIsInstance(nodes, list)
                self.assertGreater(len(nodes), 0)
                self.assertTrue(all(str(node).startswith("AutoSamplingTheory.") for node in nodes))

    def test_localization_lesson_explains_closed_1_1_16_bridge(self) -> None:
        data = json.loads(RIGOROUS_LESSONS.read_text(encoding="utf-8"))
        text = json.dumps(data, ensure_ascii=False)
        self.assertIn("Proposition 1.1.16 additionally needs random-stopping consistency", text)
        self.assertIn("is now compiled separately", text)
        self.assertIn("grid-valued stopping", text)
        self.assertIn("stopping-graph nullity", text)
        self.assertIn("assembled in Proposition 1.1.16", text)
        self.assertNotIn("keeps Proposition 1.1.16 partial", text)

if __name__ == "__main__":
    unittest.main()
