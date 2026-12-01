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
                if paper.name == "SPHMC":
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

    def test_sphmc_composition_uses_one_canonical_tv_declaration(self):
        self.check_paper("ASTIS-SW-SPHMC-2026", "sphmc-markov-tv-contraction", "Tests.KernelTotalVariation",
                         {"Theorem 1.1", "Theorem 1.2", "Theorem 5.1", "Theorem 1.3"})
