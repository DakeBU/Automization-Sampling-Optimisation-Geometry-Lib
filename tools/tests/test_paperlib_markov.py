"""Offline regressions for the licensed PaperLib intake."""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools"), str(ROOT / "website/scripts")]
import paperlib_markov as intake
import paperlib_markov_reader as reader


class PaperLibIntake(unittest.TestCase):
    def test_nested_comments_strings_and_line_comments(self):
        src = '/- text " -- /- axiom hidden : False -/ -/\nimport Mathlib\n-- axiom alsoHidden\n' + 'def s := "axiom bogus /-"\nmegatheorem realClaim : True\n'
        code = intake.commands(src)
        self.assertEqual(intake.DIRECT_IMPORT.findall(code), ["Mathlib"])
        self.assertEqual(intake.RISK.findall(code), [("megatheorem", "realClaim")])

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


if __name__ == "__main__":
    unittest.main()
