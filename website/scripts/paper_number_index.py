"""Project a paper's printed numbering onto the reviewed publication bindings."""
from collections import Counter
from html import escape
from itertools import groupby

import astis_publication as publication


def resolve(case, source, items, data, *, route_theorems=None):
    """Resolve every cited item against the same audited catalog used by the replay."""
    import publication_reader

    catalog = {item["id"]: item for item in items}
    routes = {theorem["id"] for theorem in (case["theorems"] if route_theorems is None else route_theorems)}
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
        test = None
        if name := statement.get("conclusion_test"):
            test = data["declarations"].get(name)
            if not witness or not test or not test.module.startswith("Tests.") or test.has_placeholder:
                raise ValueError(f"Missing conclusion test for {statement['label']}: {name}")
        rows.append(dict(**statement, kind=kind, number=number, test=test, url=source["url"] + "#" + fragment,
                         id="paper-number-" + number.replace(".", "-").lower(), links=links))
    return rows


def coverage(rows):
    counts = Counter(row["kind"] for row in rows)
    results = sum(counts[kind] for kind in ("Theorem", "Proposition", "Lemma", "Corollary"))
    matched = sum(bool(row.get("conclusion_item")) for row in rows)
    other = [f"{counts[kind]} {kind.lower()}s" for kind in ("Definition", "Algorithm", "Remark") if counts[kind]]
    reviewed = sum(bool(row.get("review_url")) for row in rows
                   if row["kind"] in ("Theorem", "Proposition", "Lemma", "Corollary"))
    if reviewed:
        review_text = f"{reviewed} have independent source review records."
    else:
        review_text = f"{results - matched} have remaining proof steps or await a full source match."
    return (f"{results} numbered results. {matched} have a matching checked conclusion. "
            f"{review_text} "
            f"The index also includes {' and '.join(other)}.")


def html(rows, prefix, blob):
    out = ['<details class="paper-number-index" id="paper-number-index">'
           '<summary>Index by original paper number</summary>', f'<p>{escape(coverage(rows))}</p>']
    for section, entries in groupby(rows, key=lambda r: r["number"].split(".")[0]):
        out.append(f'<h3>{"Appendix" if section.isalpha() else "Section"} {escape(section)}</h3>')
        for row in entries:
            matched = ' · Checked conclusion' if row.get("conclusion_item") else ''
            out.append(f'<details class="paper-number-row" id="{escape(row["id"])}">'
                       f'<summary>{escape(row["label"])} · {escape(row["title"])}{matched}</summary>'
                       f'<p>{escape(row["scope"])}</p><p><a href="{escape(row["url"])}">'
                       f'Original {escape(row["kind"].lower())} {escape(row["number"])}</a>')
            if review := row.get("review_url"):
                out.append(f' · <a href="{escape(review)}">Independent source review</a>')
            if route := row.get("route"):
                out.append(f' · <a href="#{escape(route)}">Statement and proof route</a>')
            if test := row["test"]:
                href = f"{blob}{test.source_file}#L{test.source_line}"
                out.append(f' · <a href="{escape(href)}">Compiled conclusion: <code>{escape(test.full_name)}</code></a>')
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
                    f'- [Original {row["kind"].lower()} {row["number"]}]({row["url"]})'])
        if review := row.get("review_url"):
            out.append(f'- [Independent source review]({review})')
        if test := row["test"]:
            if not any(test.module in entries[n - 1]["tests"] for n in by_item[row["conclusion_item"]]):
                raise ValueError(f"The replay omits the bound conclusion test {test.full_name}")
            out.append(f'- Compiled conclusion: [`{test.full_name}`]({test.source_file}) (line {test.source_line})')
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
