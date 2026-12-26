import contextlib
import io
import json
import sys
import tempfile
import unittest
from html.parser import HTMLParser
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch
from urllib.parse import parse_qs, unquote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools"), str(ROOT / "website/scripts")]
import astis_frontier_cells as frontier
import astis_milestones as board
import milestone_reader as reader


class Anchors(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids, self.links = [], []

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if "id" in a:
            self.ids.append(a["id"])
        if tag == "a":
            self.links.append(a["href"])


class Milestones(unittest.TestCase):
    def test_actual_reader_targets_and_history(self):
        groups = {k: [] for k in frontier.ROUTES}
        for cell in frontier.load_cells():
            groups[cell["route"]].append(cell)
        pages = reader.render(ROOT, groups)
        self.assertEqual(len(pages), 1 + len(groups))
        parsed = {}
        for name, (_, body) in pages.items():
            p = Anchors()
            p.feed(body)
            self.assertEqual(len(p.ids), len(set(p.ids)))
            parsed[name] = p
        content = json.loads((ROOT / "website/content/samplewiki_companion_frontiers.json").read_bytes())
        expected = {f'../example-cases/samplewiki/companions/{row["slug"]}.html#{t["id"]}'
                    for row in [*content["cases"], content["composition"]] for t in row["theorems"]}
        links = parsed["milestones.html"].links
        self.assertEqual(expected, {h for h in links if h.startswith("../example-cases/")})
        for href in links:
            if href.startswith("milestones-"):
                path, _, anchor = href.partition("#")
                self.assertIn(path, parsed)
                if anchor:
                    self.assertIn(unquote(anchor), parsed[path].ids)
        for route, cells in groups.items():
            self.assertEqual(set(parsed[f"milestones-{route}.html"].ids), {c["cell_id"] for c in cells})

    def test_history_does_not_promote_or_sort_away_revisions(self):
        rows = [{"event": "proposal", "state": "PROPOSED", "frontier_cell": "one", "goal": "goal"},
                *[{"event": "transition", "to_state": s} for s in ("VERIFIED", "STABILIZING", "VERIFIED")]]
        result = board.histories(json.dumps(dict(r, advance_id="a", created_at="t")) for r in rows)
        self.assertEqual([e[1] for e in result["one"][0]["events"]], ["PROPOSED", "VERIFIED", "STABILIZING", "VERIFIED"])
        cell = dict(cell_id="two", title="<unsafe>", source_anchor="source", status="claimed")
        body = reader.details(cell, [])
        self.assertIn("&lt;unsafe&gt;", body)
        self.assertIn("No SAU timeline", body)
        git = SimpleNamespace(web_root=board.GITHUB, commit="a"*40, public_source_links=True,
                              commit_published=True, dirty_files=set())
        self.assertIn("/blob/" + git.commit + "/", reader.details(cell, [], git))
        git.commit_published = False
        self.assertNotIn("/blob/", reader.details(cell, [], git))

    def test_external_diff_and_bounded_lookup(self):
        row = {"id": "m", "title": "First", "sort_order": 1, "milestone_description": "x", "theorem": None}
        def api(url, token):
            if "/milestones?" in url:
                return {"milestones": [row]}
            return {"missions": [{"name": board.MISSION, "id": "pinned"}]}
        with tempfile.TemporaryDirectory() as tmp, contextlib.redirect_stdout(io.StringIO()) as output:
            cache = Path(tmp) / "snapshot"
            board.compare_mission(cache, api)
            board.compare_mission(cache, api)
            row["milestone_description"] = "corrected assumption"
            board.compare_mission(cache, api)
            self.assertIn("observed: First", output.getvalue())
            self.assertIn("No change", output.getvalue())
            self.assertIn("changed: First", output.getvalue())
            def search(url, token):
                q = parse_qs(urlsplit(url).query)
                self.assertEqual((q["q"], q["limit"], q["status"]), (["one", "two"], ["3"], ["Proved"]))
                return {"theorems": []}
            board.lookup(["one", "two"], search)
            with self.assertRaises(ValueError):
                board.lookup(["x"] * 4, search)

    def test_unknown_live_visibility_is_not_a_free_claim(self):
        with patch.object(board, "git", side_effect=["", "abc", "", ""]), \
                patch.object(board, "open_claims", side_effect=OSError("offline")), \
                contextlib.redirect_stdout(io.StringIO()) as out:
            self.assertEqual(board.sync("ASTIS-test", False), 2)
            self.assertIn("UNKNOWN", out.getvalue())
