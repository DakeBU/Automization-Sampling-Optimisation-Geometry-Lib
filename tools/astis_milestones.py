"""Read-only collaborator checkpoint. No background polling or status writes."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from collections import defaultdict
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import HTTPRedirectHandler, Request, build_opener

ROOT = Path(__file__).resolve().parents[1]
REPO = "DakeBU/Automization-Sampling-Optimisation-Geometry-Lib"
GITHUB = "https://github.com/" + REPO
LEDGER = "runs/substantive_advances.jsonl"
MISSION = "Towards the Query Complexity of Sampling under Strong Log-Concavity and Log-Sobolev Inequalities"
MISSION_URL = "https://prove2.me/missions/" + MISSION.replace(" ", "_") + "/milestones"


def histories(lines):
    """Join only on the proposal's explicit Cell ID. Preserve recorded event order."""
    packets, cells = {}, defaultdict(list)
    for line in lines:
        if not line.strip():
            continue
        r = json.loads(line)
        aid = r["advance_id"]
        if r["event"] == "proposal":
            packet = {"advance": aid, "goal": r["goal"], "events": []}
            packets[aid] = packet
            cells[r["frontier_cell"]].append(packet)
        elif aid not in packets:
            raise ValueError(f"Orphan event for {aid}")
        elif r["event"] not in ("transition", "checkpoint"):
            raise ValueError(f"Unknown ledger event: {r['event']}")
        event = (r["created_at"], r.get("to_state") or r.get("state") or "CHECKPOINT",
                 r.get("worker_id") or r.get("created_by") or "",
                 r.get("exact_residual", "") if r["event"] == "checkpoint" else "")
        packets[aid]["events"].append(event)
    return cells


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, encoding="utf-8", timeout=45)


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None  # Never forward credentials to another endpoint.


def read_api(url, token=None):
    headers = {"User-Agent": "Samplinglib-milestone-reader", "Accept": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    with build_opener(NoRedirect()).open(Request(url, headers=headers), timeout=8) as response:
        raw = response.read(512_001)
    if len(raw) > 512_000:
        raise ValueError("Oversized response; use the human reader")
    return json.loads(raw)


def compare_mission(cache, read=read_api):
    """Compare only the first page, by stable ID. Cache metadata digests, never proofs."""
    base = "https://prove2.me/api/v1/missions"
    token = os.environ.get("PROVE2ME_READ_TOKEN")
    data = read(base + "?" + urlencode({"q": "Towards Query Complexity Sampling", "limit": 10}), token)
    matches = [m for m in data["missions"] if m["name"].casefold() == MISSION.casefold()]
    if len(matches) != 1 or not re.fullmatch(r"[a-zA-Z0-9-]+", matches[0]["id"]):
        raise ValueError("No unique matching public mission")
    rows = read(base + "/" + matches[0]["id"] + "/milestones?limit=20&offset=0", token)["milestones"]
    old = json.loads(cache.read_text("utf-8")) if cache.exists() else {}
    new = {}
    print("External observations only (first 20 in mission order; never proof credit):")
    for row in rows:
        th = row.get("theorem") or {}
        fields = [row[k] for k in ("title", "sort_order", "milestone_description")] + [th.get("id"), th.get("status")]
        digest = hashlib.sha256(json.dumps(fields, ensure_ascii=True).encode()).hexdigest()
        key = row["id"]
        new[key] = digest
        if old.get(key) != digest:
            print("  " + ("changed" if key in old else "observed") + ": "
                  + clean(row["title"]) + " — " + clean(th.get("status") or "unlinked"))
    if new == old:
        print("  No change in the observed page.")
    elif old.keys() - new.keys():
        print("  Previously observed entries left this page; deletion is not inferred.")
    tmp = cache.with_suffix(f".{os.getpid()}.tmp")
    tmp.write_text(json.dumps(new), encoding="utf-8")
    tmp.replace(cache)


def clean(value):
    return " ".join(str(value).split())[:220]


def lookup_checkout(checkout, queries):
    """No network/token needed: inspect a permitted upstream at an immutable commit."""
    sha = subprocess.check_output(["git", "-C", str(checkout), "rev-parse", "--verify", "HEAD^{commit}"],
                                  text=True, timeout=10).strip()
    for q in queries:
        cmd = ["git", "-C", str(checkout), "grep", "-IinF", "-e", q, sha, "--", "*.lean"]
        hits = 0
        with subprocess.Popen(cmd, stdout=subprocess.PIPE, encoding="utf-8", errors="replace") as proc:
            try:
                for line in proc.stdout:
                    print(clean(line))
                    hits += 1
                    if hits >= 3:
                        break
            finally:
                if hits >= 3:
                    proc.terminate()
            if not hits and proc.wait() not in (0, 1):
                raise ValueError("Upstream search failed")
        if not hits:
            print("No literal match at", sha, "for", q)


def validate_queries(queries):
    if not 1 <= len(queries) <= 3 or any(not 0 < len(q.strip()) <= 160 or len(q.split()) > 8 for q in queries):
        raise ValueError("Use 1–3 short public query variants (at most eight words each)")


def lookup(queries, read=read_api):
    validate_queries(queries)
    args = [("q", q) for q in queries] + [
        ("status", "Proved"), ("env", "all"), ("limit", "3"), ("view", "compact")]
    doc = read("https://prove2.me/api/v1/theorems?" + urlencode(args), os.environ.get("PROVE2ME_READ_TOKEN"))
    print("External candidates only; inspect the exact statement, solution, license and revision.")
    for row in doc["theorems"]:
        print(clean(row["theorem_name"]), clean(row.get("theorem_id", "")),
              clean(row["formal_statement"]), sep=" | ")
    if not doc["theorems"]:
        print("No match in this bounded query. Not proof of absence.")


def open_claims(cell):
    query = urlencode({"q": f'repo:{REPO} is:open "{cell}" in:title,body', "per_page": 12})
    path = "search/issues?" + query
    if shutil.which("gh"):
        result = subprocess.run(["gh", "api", "--hostname", "github.com", path],
                                capture_output=True, timeout=14)
        if result.returncode == 0:
            return json.loads(result.stdout)
    return read_api("https://api.github.com/" + path)


def sync(cell, compare):
    if not re.fullmatch(r"ASTIS-[A-Za-z0-9_-]{1,165}", cell):
        raise ValueError("Expected a public ASTIS-… Cell ID")
    # The checkout may be a contributor's fork. Do not mistake its main for upstream.
    ref = "refs/remotes/samplinglib-checkpoint/main"
    git("fetch", "--no-tags", GITHUB + ".git", f"refs/heads/main:{ref}")
    sha = git("rev-parse", ref).strip()
    print("Canonical main:", sha, "(working files and branch were not changed)")
    path = "research-wiki/frontier-cells/" + cell + ".json"
    if git("ls-tree", "--name-only", sha, "--", path).strip():
        record = json.loads(git("show", sha + ":" + path))
        print("Cell:", record["status"], "—", clean(record["title"]))
    else:
        print("No such Cell file on this main; this does NOT mean unclaimed.")
    for packet in histories(git("show", sha + ":" + LEDGER).splitlines()).get(cell, []):
        print(packet["advance"], ":", " → ".join(e[1] for e in packet["events"]))
    visible = True
    try:
        results = open_claims(cell)
        for item in results["items"]:
            print("Open issue/PR:", clean(item["title"]), item["html_url"])
        print("Exact-ID search hits:", results["total_count"], "(not an ownership lock)")
        if results.get("incomplete_results") or results["total_count"] > len(results["items"]):
            raise ValueError("Partial issue/PR search")
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        print("Live claims UNKNOWN:", exc)
        visible = False
    print("Also check nearby claims:", GITHUB + "/issues", "and", GITHUB + "/pulls")
    if compare:
        try:
            cache = Path(git("rev-parse", "--absolute-git-dir").strip()) / "samplinglib-mission-read.json"
            compare_mission(cache)
        except (OSError, ValueError, KeyError) as exc:
            print("External milestones UNKNOWN (optional; not an empty list):", exc, MISSION_URL)
    return 0 if visible else 2


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    refresh = sub.add_parser("sync", help="read canonical main and visible overlapping claims")
    refresh.add_argument("cell")
    refresh.add_argument("--compare", action="store_true", help="compare the SLC/LSI external mission (optional PROVE2ME_READ_TOKEN)")
    search = sub.add_parser("lookup", help="one bounded external search using public terms only")
    search.add_argument("queries", nargs="+")
    search.add_argument("--checkout", type=Path, help="instead search a licensed local upstream's pinned HEAD, offline")
    args = parser.parse_args()
    try:
        if args.command == "lookup":
            validate_queries(args.queries)
            if args.checkout:
                lookup_checkout(args.checkout, args.queries)
            else:
                lookup(args.queries)
        else:
            sys.exit(sync(args.cell, args.compare))
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as err:
        sys.exit("Remote or local data unavailable; do not infer a free claim or absent lemma: " + str(err))
