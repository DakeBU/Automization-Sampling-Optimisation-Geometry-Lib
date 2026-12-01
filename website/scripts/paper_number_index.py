"""Project a paper's printed numbering onto the reviewed publication bindings."""
from collections import Counter
from html import escape
from itertools import groupby

import astis_publication as publication


def resolve(case, source, items, data):
    """Resolve every cited item against the same audited catalog used by the replay."""
    import publication_reader

    catalog = {item["id"]: item for item in items}
    routes = {theorem["id"] for theorem in case["theorems"]}
    labels, fragments, rows = set(), set(), []
    for statement in case["numbered_statements"]:
        kind, number = statement["label"].split()
        fragment = statement["fragment"]
        if number in labels or fragment in fragments:
            raise ValueError(f"Duplicate paper number or source anchor for {statement['label']}")
        labels.add(number)
        fragments.add(fragment)
        if statement.get("route") and statement["route"] not in routes:
            raise ValueError(f"Unknown paper statement route for {statement['label']}")
        witness = statement.get("conclusion_item")
        ids = ([witness] if witness else []) + statement.get("support_items", [])
        links = []
        for ident in ids:
            item = catalog.get(ident)
            if not item or not any(publication.verified_binding(binding, data) and
                                   (ident != witness or binding["role"] == "proof-edge")
                                   for binding in item["bindings"]):
                raise ValueError(f"{statement['label']} has no reviewed publication for {ident}")
            links.append((ident, item["title"], publication_reader.source_proof_path(item)))
        rows.append(dict(**statement, kind=kind, number=number, url=source["url"] + "#" + fragment,
                         id="paper-number-" + number.replace(".", "-").lower(), links=links))
    return rows


def coverage(rows):
    counts = Counter(row["kind"] for row in rows)
    results = len(rows) - counts["Definition"] - counts["Remark"]
    matched = sum(bool(row.get("conclusion_item")) for row in rows)
    return (f"{results} numbered results. {matched} have a matching checked conclusion. "
            f"{results - matched} have remaining proof steps or await a full source match. "
            f"The index also includes {counts['Definition']} definitions and {counts['Remark']} remarks.")


def html(rows, prefix):
    out = ['<details class="paper-verified-index" id="paper-number-index">'
           '<summary>Index by original paper number</summary>', f'<p>{escape(coverage(rows))}</p>']
    for section, entries in groupby(rows, key=lambda r: r["number"].split(".")[0]):
        out.append(f'<h3>{"Appendix" if section.isalpha() else "Section"} {escape(section)}</h3>')
        for row in entries:
            matched = ' · Checked conclusion' if row.get("conclusion_item") else ''
            out.append(f'<details class="paper-verified-unit" id="{escape(row["id"])}">'
                       f'<summary>{escape(row["label"])} · {escape(row["title"])}{matched}</summary>'
                       f'<p>{escape(row["scope"])}</p><p><a href="{escape(row["url"])}">'
                       f'Original {escape(row["label"].lower())}</a>')
            if route := row.get("route"):
                out.append(f' · <a href="#{escape(route)}">Statement and proof route</a>')
            out.append('</p>')
            if row["links"]:
                out.append('<ul>' + ''.join(f'<li><a href="{escape(prefix + path)}">{escape(title)}</a></li>'
                                            for _, title, path in row["links"]) + '</ul>')
            out.append('</details>')
    return ''.join(out) + '</details>'


def markdown(rows, entries, site, page):
    by_item = {}
    for n, entry in enumerate(entries, 1):
        by_item.setdefault(entry["item"], []).append(n)
    out = ['## Index by original paper number', '', coverage(rows), '']
    for row in rows:
        matched = ' · Checked conclusion' if row.get("conclusion_item") else ''
        out.extend([f'### {row["label"]} · {row["title"]}{matched}', '', row["scope"], '',
                    f'- [Original {row["label"].lower()}]({row["url"]})'])
        if route := row.get("route"):
            out.append(f'- [Statement and proof route]({site}{page}#{route})')
        for ident, title, path in row["links"]:
            if ident in by_item:
                numbers = ", ".join(f'[entry {n}](#entry-{n})' for n in by_item[ident])
                out.append(f'- {title} · {numbers}')
            else:
                out.append(f'- [Shared proof: {title}]({site}{path})')
        out.append('')
    return out
