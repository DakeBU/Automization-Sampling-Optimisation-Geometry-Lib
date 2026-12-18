"""Build a pinned replay archive of paper test targets and verified publication bindings."""
from __future__ import annotations

import hashlib
import io
import json
import re
import subprocess
import tarfile
import zipfile
from dataclasses import dataclass
from pathlib import Path

import astis_publication as publication
import astis_site

ROOT = Path(__file__).resolve().parents[2]
REPOSITORY = "https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib"
SITE = "https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/"
MODEL = "website/content/samplewiki_companion_frontiers.json"


@dataclass(frozen=True)
class ReplayPaper:
    name: str
    slug: str
    boundary: str
    numbered_result_suite: str | None = None

    @property
    def case(self) -> str:
        return f"ASTIS-SW-{self.name}-2026"

    @property
    def page(self) -> str:
        return f"example-cases/samplewiki/companions/{self.slug}.html"

    @property
    def download(self) -> str:
        return f"downloads/{self.slug}-research-pack.zip"

    @property
    def window(self) -> str:
        return f"conversion-windows/{self.case}.md"

    @property
    def target(self) -> str:
        return f"Tests.{self.name}Replay"

    @property
    def driver(self) -> str:
        return self.target.replace(".", "/") + ".lean"


PAPERS = {p.case: p for p in (
    ReplayPaper("PBPS", "proximal-bouncy-particle",
                "The driver includes all 25 numbered propositions, theorems, lemmas and corollaries. "
                "The numbered index records the scope and source-review status of each result. "
                "The SPHMC-to-PBPS composition and the sharpness example in Remark D.5 are separate.",
                numbered_result_suite="Tests.ProximalBPSNumberedResults"),
    ReplayPaper("SPHMC", "smoothed-picard-hmc",
                "The terminal Wasserstein guarantee in Theorem 1.1, the full-run higher-moment bound "
                "for the smoothed target in Theorem 5.1, and the recursive output and warm-proxy "
                "guarantees in Theorem 1.2 remain open. The shared TV contraction in Theorem 1.3 "
                "covers a common kernel. The composed sampler’s accuracy and expected cost from "
                "its actual input remain open."),
)}
BY_PAGE = {p.page: p for p in PAPERS.values()}


def project_files(paper: ReplayPaper) -> tuple[str, ...]:
    from project_licensing import LICENSE_FILES

    return (*LICENSE_FILES, "lakefile.lean", "lean-toolchain", "lake-manifest.json", paper.window)


def json_bytes(obj) -> bytes:
    return (json.dumps(obj, ensure_ascii=False, indent=2) + "\n").encode()


def snapshot(revision: str, paper: ReplayPaper) -> dict[str, bytes]:
    # Read committed blobs even when a researcher is previewing a dirty checkout.
    paths = [*project_files(paper), "AutoSamplingTheory.lean", "Tests.lean", "AutoSamplingTheory", "Tests", MODEL,
             "website/content/publications", "website/content/declaration_lessons", "research-wiki/frontier-cells"]
    tar = subprocess.check_output(["git", "archive", "--format=tar", revision, "--", *paths], cwd=ROOT)
    with tarfile.open(fileobj=io.BytesIO(tar)) as archive:
        return {entry.name: archive.extractfile(entry).read() for entry in archive if entry.isfile()}


def json_records(files, folder):
    return (json.loads(raw) for name, raw in files.items() if name.startswith(folder + "/") and name.endswith(".json"))


def test_modules(lesson) -> list[str]:
    tests = lesson["tests"]
    entries = tests.values() if isinstance(tests, dict) else tests
    names = set()
    for entry in entries:
        if isinstance(entry, str):
            for value in re.findall(r"\bTests(?:[./][A-Za-z0-9_']+)+", entry):
                names.add(value.removesuffix(".lean").replace("/", "."))
    return sorted(names)


def numbered_entries(paper: ReplayPaper, items, data: dict, lessons: dict) -> list[dict]:
    import publication_reader

    index = []
    for item in items:
        if item["chapter_path"] != paper.page:
            continue
        for binding in item["bindings"]:
            if not publication.verified_binding(binding, data):
                continue
            declaration = data["declarations"][binding["declaration"]]
            index.append(dict(item=item["id"], title=item["title"], source=item["source"]["url"],
                              anchor=item["source"]["anchor"], role=binding["role"],
                              declaration=declaration.full_name, file=declaration.source_file,
                              line=declaration.source_line, tests=test_modules(lessons[declaration.full_name]),
                              binding=binding, reader=SITE + publication_reader.source_proof_path(item)))
    index.sort(key=lambda row: (row["item"], row["declaration"]))
    if not index:
        raise ValueError(f"{paper.name} has no replayable verified publication bindings")
    return index


def write_archive(output: Path, paper: ReplayPaper) -> None:
    import research_workspace

    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    files = snapshot(revision, paper)
    model = json.loads(files[MODEL])
    workspaces = research_workspace.build_payload(model)["workspaces"]
    workspace = next(row for row in workspaces if row["id"] == paper.case and row["slug"] == paper.slug)
    source = model["sources"][workspace["source_records"][0]["id"]]
    modules, declarations = astis_site.scan_project_sources(
        (p, raw.decode()) for p, raw in files.items() if p.endswith(".lean") and p != "lakefile.lean")
    by_module = {m.name: m for m in modules}
    data = {
        "declarations": {d.full_name: d for d in declarations},
        "cells": {c["cell_id"]: c for c in json_records(files, "research-wiki/frontier-cells") if "cell_id" in c},
    }
    lessons = {u["declaration"]: u for f in json_records(files, "website/content/declaration_lessons") for u in f["units"]}
    items = [item for page in json_records(files, "website/content/publications") for item in page["items"]]
    index = numbered_entries(paper, items, data, lessons)
    targets = {data["declarations"][row["declaration"]].module for row in index}
    targets.update(test for row in index for test in row["tests"])
    if paper.numbered_result_suite:
        targets.add(paper.numbered_result_suite)
    support = {}
    for theorem in workspace["theorems"]:
        for step in theorem["steps"]:
            for name in step["compiled_support"]:
                declaration = data["declarations"][name]
                targets.add(declaration.module)
                path = declaration.source_file
                support[path] = hashlib.sha256(files[path]).hexdigest()

    entries = {name: files[name] for name in project_files(paper)}
    todo = list(targets)
    external = set()
    while todo:
        module = by_module[todo.pop()]
        if module.source_file in entries:
            continue
        entries[module.source_file] = files[module.source_file]
        for dep in module.imports:
            if dep.partition(".")[0] in {"AutoSamplingTheory", "Tests"}:
                todo.append(dep)
            elif dep.partition(".")[0] == "Mathlib":
                external.add(dep)
    # Retain the source paths used by the earlier research-workspace format.
    for path in support:
        entries["lean/" + path] = files[path]
    entries["mathlib-modules.txt"] = ("\n".join(sorted(external)) + "\n").encode()
    driver = paper.driver
    if driver in files:
        raise ValueError(f"Generated replay driver conflicts with {driver}")
    checks = [f"#print axioms {name}" for name in sorted({r["declaration"] for r in index})]
    entries[driver] = ("\n".join(f"import {t}" for t in sorted(targets)) + "\n\n" + "\n".join(checks) + "\n").encode()

    blob = f"{REPOSITORY}/blob/{revision}/"
    rows = [f"# {paper.name} source index", "",
            "Each entry lists its original paper reference, its role in the formalization, the exact Lean declaration and any separately named test modules.", ""]
    case = next(case for case in model["cases"] if case["id"] == paper.case)
    if case.get("numbered_statements"):
        import paper_number_index
        source_rows = paper_number_index.resolve(case, source, items, data, route_theorems=workspace["theorems"])
        rows.extend(paper_number_index.markdown(source_rows, index, SITE, paper.page))
        rows.extend(["## Verified Lean declarations", ""])
    if paper.numbered_result_suite:
        suite_path = by_module[paper.numbered_result_suite].source_file
        rows.extend([f"[All numbered Lean results and their regression tests]({suite_path}).",
                     "The module groups the axiom checks by the paper’s original numbering.", ""])
    numbers = {(r["item"], r["declaration"]): n for n, r in enumerate(index, 1)}
    for number, r in enumerate(index, 1):
        rows.extend([f"{number}. **{r['title']}** <a id=\"entry-{number}\"></a> · {r['role']}. [{r['anchor']}]({r['source']})",
                     f"   [`{r['declaration']}`]({r['file']}) · [Immutable source, line {r['line']}]({blob}{r['file']}#L{r['line']}) · [Read the statement and proof]({r['reader']})"])
        if r["tests"]:
            rows.append("   Named tests include " + ", ".join(f"[`{t}`]({t.replace('.', '/')}.lean)" for t in r["tests"]) + ".")
        rows.append("")
    rows.extend(["## Paper statements and proof steps", "",
                 "The original reader gives the assumptions and mathematical route for each open main result. "
                 "The links below identify the specific steps with a verified declaration in this index.", ""])
    for theorem in workspace["theorems"]:
        rows.append(f"- [{theorem['title']}]({SITE}{paper.page}#{theorem['id']})")
        for reference in research_workspace.theorem_sources(workspace, theorem):
            rows.append(f"  - [{reference['title']}]({reference['url']})")
        for step in theorem["steps"]:
            for name in step["compiled_support"]:
                number = numbers.get((step.get("support_item"), name))
                if number is not None:
                    rows.append(f"  - {step['title']} · [entry {number}](#entry-{number})")
    rows.append("")
    entries["PAPER-INDEX.md"] = "\n".join(rows).encode()
    entries["MANIFEST.json"] = json_bytes(dict(schema_version="2.0", workspace_id=paper.case, revision=revision,
        source_metadata=MODEL, source=source, source_records=workspace["source_records"],
        conversion_window=paper.window, entries=index, numbered_result_suite=paper.numbered_result_suite,
        compiled_support_modules=[{"path": p, "sha256": h} for p, h in sorted(support.items())],
        build_target=paper.target, boundary=paper.boundary))
    entries["workspace.json"] = json_bytes(workspace)
    entries["workspace.md"] = research_workspace.workspace_markdown(workspace).encode()
    entries["workspace.html"] = research_workspace.standalone_html(workspace).encode()
    entries["README.md"] = (f"# {source['title']}\n\n" + ", ".join(source["authors"]) + "\n\n"
        f"This archive replays the Samplinglib proof components and shared prerequisites mapped to the [{paper.name} paper]({source['url']}) at [commit {revision[:12]}]({REPOSITORY}/tree/{revision}). "
        f"{paper.boundary}\n\n"
        f"The [numbered source index](PAPER-INDEX.md) maps each paper reference to its Lean source and tests. "
        f"The [conversion window]({paper.window}) records earlier formalization work.\n\n"
        "## Rebuild from a clean extraction\n\nInstall Git and elan, then run these commands from the extracted directory.\n\n"
        f"```sh\nshasum -a 256 -c SHA256SUMS\nlake env lean --version\nlake exe cache get $(cat mathlib-modules.txt)\nlake build {paper.target}\n```\n\n"
        "On Linux, `sha256sum -c SHA256SUMS` also verifies every other file in the archive. "
        "Lake uses the exact Lean release in `lean-toolchain` and the dependency revisions in `lake-manifest.json`. "
        "The cache command retrieves the external Mathlib dependencies needed by these sources. "
        "If a matching package cache is already available in `.lake/packages`, go directly to the final build command.\n\n"
        f"The [replay driver]({driver}) imports the indexed production modules and named tests, then prints the axioms of every indexed declaration. "
        "All other Lean files and the Lake configuration are copied from the pinned revision. Lake compiles the project sources in the extracted directory.\n").encode()
    entries["SHA256SUMS"] = "".join(f"{hashlib.sha256(body).hexdigest()}  {name}\n" for name, body in sorted(entries.items())).encode()
    archive_path = output / paper.download
    archive_path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive_path, "w") as archive:
        for name, body in sorted(entries.items()):
            info = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, body, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)


def validate_archive(output: Path, archive: zipfile.ZipFile, paper: ReplayPaper) -> list[str]:
    """Verify the archive linked by the original paper page."""
    errors = []
    href = astis_site.relative_prefix(paper.page) + paper.download
    if f'href="{href}" download' not in (output / paper.page).read_text(encoding="utf-8"):
        errors.append(f"{paper.name} reader is missing its replay download")
    required = {"PAPER-INDEX.md", "MANIFEST.json", "workspace.json", "mathlib-modules.txt",
                paper.driver, "SHA256SUMS", *project_files(paper)}
    paths = set(archive.namelist())
    if missing := required - paths:
        return errors + [f"{paper.name} replay is missing " + ", ".join(sorted(missing))]
    manifest = json.loads(archive.read("MANIFEST.json"))
    workspace = json.loads(archive.read("workspace.json"))
    context = json.loads((output / "downloads" / f"{paper.slug}-research-context.json").read_bytes())
    if workspace != context:
        errors.append(f"{paper.name} replay theorem routes differ from the paper workspace")
    if manifest.get("source_records") != context["source_records"]:
        errors.append(f"{paper.name} replay bibliography differs from the original paper reader")
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    if (manifest.get("workspace_id"), manifest.get("revision"), manifest.get("build_target"), manifest.get("conversion_window")) != (
            paper.case, revision, paper.target, paper.window):
        errors.append(f"{paper.name} replay has an incorrect paper, revision, build target or conversion window")
    expected = "".join(f"{hashlib.sha256(archive.read(p)).hexdigest()}  {p}\n"
                       for p in sorted(paths - {"SHA256SUMS"}))
    if len(paths) != len(archive.namelist()) or archive.read("SHA256SUMS") != expected.encode():
        errors.append(f"{paper.name} replay file list or digests differ from the delivered contents")
    data = publication.inputs()
    index = numbered_entries(paper, publication.load(), data, data["lessons"])
    if manifest.get("entries") != index:
        errors.append(f"{paper.name} replay index differs from the reader's verified publication bindings")
    support_paths = {data["declarations"][name].source_file for theorem in context["theorems"]
                     for step in theorem["steps"] for name in step["compiled_support"]}
    support = manifest.get("compiled_support_modules", [])
    if [row["path"] for row in support] != sorted(support_paths):
        errors.append(f"{paper.name} replay omits or duplicates a source used in its theorem routes")
    for row in support:
        path = row["path"]
        if (path not in paths or f"lean/{path}" not in paths or
                archive.read(path) != archive.read(f"lean/{path}") or
                hashlib.sha256(archive.read(path)).hexdigest() != row["sha256"]):
            errors.append(f"{paper.name} replay has inconsistent support source for {path}")
    driver = archive.read(paper.driver).decode().splitlines()
    checks = [line.removeprefix("#print axioms ") for line in driver if line.startswith("#print axioms ")]
    if paper.numbered_result_suite:
        suite = paper.numbered_result_suite
        if (manifest.get("numbered_result_suite") != suite or f"import {suite}" not in driver
                or suite.replace(".", "/") + ".lean" not in paths):
            errors.append(f"{paper.name} replay is missing its numbered theorem suite")
    if checks != sorted({row["declaration"] for row in index}):
        errors.append(f"{paper.name} replay must check the axioms of each indexed declaration once")
    markdown = archive.read("PAPER-INDEX.md").decode()
    model = json.loads((ROOT / MODEL).read_bytes())
    case = next(case for case in model["cases"] if case["id"] == paper.case)
    if case.get("numbered_statements"):
        import paper_number_index
        rows = paper_number_index.resolve(case, model["sources"][case["source_ids"][0]], publication.load(), data,
                                         route_theorems=workspace["theorems"])
        section = "\n".join(paper_number_index.markdown(rows, index, SITE, paper.page))
        page = (output / paper.page).read_text(encoding="utf-8")
        if section not in markdown or any(page.count(f'id="{row["id"]}"') != 1 or
                                          f'href="{row["url"]}"' not in page for row in rows):
            errors.append(f"{paper.name} original-number index differs between the paper and the replay")
    for number, row in enumerate(index, 1):
        needed = {row["file"], *(name.replace(".", "/") + ".lean" for name in row["tests"])}
        imports = {data["declarations"][row["declaration"]].module, *row["tests"]}
        if not needed <= paths or any(f"import {m}" not in driver for m in imports):
            errors.append(f"{paper.name} replay is missing a source or test import for {row['declaration']}")
        if f'id="entry-{number}"' not in markdown or f"({row['reader']})" not in markdown:
            errors.append(f"{paper.name} replay is missing a numbered entry or proof link for {row['declaration']}")
    return errors
