"""A navigation projection of published source targets, Cells and their SAU history."""
import json
from html import escape

from astis_milestones import GITHUB, LEDGER, MISSION_URL, histories


def e(value):
    return escape(str(value), quote=True)


def details(cell, packets, git=None):
    cid = cell["cell_id"]
    path = f'research-wiki/frontier-cells/{cid}.json'
    evidence = (f'<a href="{e(git.web_root)}/blob/{e(git.commit)}/{e(path)}">Cell and supporting evidence</a>'
                if git and git.public_source_links and git.commit_published and git.web_root and path not in git.dirty_files
                else f'Cell record: <code>{e(path)}</code>')
    sections = []
    for packet in packets:
        events = "".join(
            f'<li><time datetime="{e(ts)}">{e(ts[:10])} {e(ts[11:16])}</time> '
            f'<strong>{e(state.lower().replace("_", " "))}</strong> · {e(worker)}'
            + (f'<p>{e(residual)}</p>' if residual else '') + '</li>'
            for ts, state, worker, residual in packet["events"])
        sections.append(f'<p>{e(packet["goal"])}</p><ol class="ms-trail">{events}</ol>')
    notes = ''.join(sections) or '<p>No SAU timeline linked to this Cell. Missing history is not an open or failed proof.</p>'
    block = (cell.get("blocked") or {}).get("reason")
    return (f'<details class="ms-cell" id="{e(cid)}"><summary>{e(cell["title"])}'
            f' <small>{e(cell["status"].replace("_", " "))}</small></summary>'
            f'<p>{e(cell["source_anchor"])}</p>'
            + (f'<p>Recorded blocker: {e(block)}</p>' if block else '')
            + f'{notes}<p>{evidence}</p></details>')


def render(root, groups, git=None):
    data = json.loads((root / "website/content/samplewiki_companion_frontiers.json").read_bytes())
    with (root / LEDGER).open(encoding="utf-8") as stream:
        history = histories(stream)
    ordered = {}
    for route, cells in groups.items():
        def last(cell):
            return max((p["events"][-1][0] for p in history.get(cell["cell_id"], [])), default="")
        ordered[route] = sorted(cells, key=lambda c: (last(c), c["cell_id"]), reverse=True)
    pages, papers = {}, []
    for row in [*data["cases"], data["composition"]]:
        url = "../example-cases/samplewiki/companions/" + row["slug"] + ".html"
        targets = "".join(f'<li><a href="{e(url)}#{e(t["id"])}">{e(t["title"])}</a> · {e(t["anchor"])}</li>'
                          for t in row["theorems"])
        related = []
        if len(row["source_ids"]) == 1:
            edition = data["sources"][row["source_ids"][0]]["version"]
            for route, cells in ordered.items():
                for c in cells:
                    source = (c.get("source_detail_audit") or {}).get("primary_edition", "")
                    if source in (edition, "arXiv:" + edition):
                        related.append(f'<li><a href="milestones-{e(route)}.html#{e(c["cell_id"])}">{e(c["title"])}</a></li>')
        related_note = (f'<details><summary>Cells citing this exact edition ({len(related)})</summary>'
                        f'<ul>{"".join(related)}</ul></details>' if related else '')
        comparison = (f'<p><a href="{e(MISSION_URL)}">Compare the external Prove2Me mission</a>'
                      ' · separate project, not Samplinglib evidence.</p>' if row["slug"] == "slc-lsi-query-complexity" else '')
        papers.append(f'<details class="ms-cell" id="{e(row["slug"])}"><summary>{e(row["title"])}</summary><ul>{targets}</ul>'
                      f'{related_note}{comparison}</details>')
    nav = []
    for route, cells in ordered.items():
        label = {"mcmc": "MCMC", "shared": "Shared foundations", "samplewiki-route": "SampleWiki"}.get(
            route, route.replace("-", " ").capitalize())
        file = f"milestones-{route}.html"
        nav.append(f'<li><a href="{file}">{e(label)}</a> · {len(cells)} recorded cells</li>')
        body = (f'<section class="page-hero compact"><p><a href="milestones.html">All milestones</a></p>'
                f'<h1>{e(label)}: iteration history</h1><p>Most recently logged work first. '
                'Expand a theorem to read the dated transitions. The summary is the Cell status; '
                'a transition belongs to an individual advance, not the entire paper.</p></section>')
        pages[file] = (f"{label}: iteration history", body + '<section aria-label="Cell histories">'
                       + (''.join(details(c, history.get(c["cell_id"], []), git) for c in cells)
                          or '<p>No Frontier Cell recorded on this route yet.</p>') + '</section>')
    pages["milestones.html"] = ("Research milestones", (
        '<section class="page-hero compact"><p><a href="index.html">Current Progress</a></p>'
        '<h1>Research milestones</h1><p>Which result are we trying to prove? What changed in its proof? '
        'Start with the source statement, then open the dated work on a theorem-sized Cell.</p></section>'
        '<section><h2>Paper targets</h2><p>These are reading destinations, not completion badges. '
        'A Cell citing the same paper is not automatically a proof of the main result.</p>'
        + ''.join(papers) + '</section><section><h2>Iteration history by route</h2><ul>' + ''.join(nav)
        + '</ul><p>From the Frontier Cells and advance ledger in this site build. Counts are not percentages. '
        f'For work not yet merged, check <a href="{GITHUB}/issues">open claims</a> and '
        f'<a href="{GITHUB}/pulls">pull requests</a>.</p></section>'))
    return pages
