"""Build the original PBPS research pack with replayable, commit-pinned Lean sources."""
from __future__ import annotations

import hashlib
import io
import json
import re
import subprocess
import tarfile
import zipfile
from pathlib import Path

import astis_publication as publication
import astis_site

ROOT = Path(__file__).resolve().parents[2]
CASE = "ASTIS-SW-PBPS-2026"
PAGE = "example-cases/samplewiki/companions/proximal-bouncy-particle.html"
DOWNLOAD = "downloads/proximal-bouncy-particle-research-pack.zip"
REPOSITORY = "https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib"
MODEL = "website/content/samplewiki_companion_frontiers.json"
WINDOW = "conversion-windows/ASTIS-SW-PBPS-2026.md"


def project_files() -> tuple[str, ...]:
    from project_licensing import LICENSE_FILES

    return (*LICENSE_FILES, "lakefile.lean", "lean-toolchain", "lake-manifest.json", WINDOW)


def json_bytes(obj) -> bytes:
    return (json.dumps(obj, ensure_ascii=False, indent=2) + "\n").encode()


def snapshot(revision: str) -> dict[str, bytes]:
    # Read committed blobs even when a researcher is previewing a dirty checkout.
    paths = [*project_files(), "AutoSamplingTheory.lean", "Tests.lean", "AutoSamplingTheory", "Tests", MODEL,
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


def write_archive(output: Path) -> None:
    import research_workspace

    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    files = snapshot(revision)
    model = json.loads(files[MODEL])
    paper = model["sources"]["pbps-2026"]
    workspaces = research_workspace.build_payload(model)["workspaces"]
    workspace = next(row for row in workspaces if row["id"] == CASE)
    modules, declarations = astis_site.scan_project_sources(
        (p, raw.decode()) for p, raw in files.items() if p.endswith(".lean") and p != "lakefile.lean")
    by_module = {m.name: m for m in modules}
    data = {
        "declarations": {d.full_name: d for d in declarations},
        "cells": {c["cell_id"]: c for c in json_records(files, "research-wiki/frontier-cells") if "cell_id" in c},
    }
    lessons = {u["declaration"]: u for f in json_records(files, "website/content/declaration_lessons") for u in f["units"]}
    index = []
    targets = set()
    for page in json_records(files, "website/content/publications"):
        for item in page["items"]:
            if item["chapter_path"] != PAGE:
                continue
            for binding in item["bindings"]:
                if not publication.verified_binding(binding, data):
                    continue
                declaration = data["declarations"][binding["declaration"]]
                tests = test_modules(lessons[declaration.full_name])
                targets.update([declaration.module, *tests])
                index.append(dict(item=item["id"], title=item["title"], source=item["source"]["url"],
                                  anchor=item["source"]["anchor"], role=binding["role"],
                                  declaration=declaration.full_name, file=declaration.source_file,
                                  line=declaration.source_line, tests=tests))
    index.sort(key=lambda row: (row["item"], row["declaration"]))
    if not index:
        raise ValueError("PBPS has no replayable verified publication bindings")

    support = {}
    for theorem in workspace["theorems"]:
        for step in theorem["steps"]:
            for name in step["compiled_support"]:
                declaration = data["declarations"][name]
                targets.add(declaration.module)
                path = declaration.source_file
                support[path] = hashlib.sha256(files[path]).hexdigest()

    entries = {name: files[name] for name in project_files()}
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
    driver = "Tests/PBPSReplay.lean"
    if driver in files:
        raise ValueError(f"Generated replay driver conflicts with {driver}")
    checks = [f"#print axioms {name}" for name in sorted({r["declaration"] for r in index})]
    entries[driver] = ("\n".join(f"import {t}" for t in sorted(targets)) + "\n\n" + "\n".join(checks) + "\n").encode()

    blob = f"{REPOSITORY}/blob/{revision}/"
    rows = ["# PBPS source index", "",
            "Each entry lists its original paper reference, its role in the formalization, the exact Lean declaration and any separately named test modules.", ""]
    for number, r in enumerate(index, 1):
        rows.extend([f"{number}. **{r['title']}** · {r['role']}. [{r['anchor']}]({r['source']})",
                     f"   [`{r['declaration']}`]({r['file']}) · [Immutable source, line {r['line']}]({blob}{r['file']}#L{r['line']})"])
        if r["tests"]:
            rows.append("   Named tests include " + ", ".join(f"[`{t}`]({t.replace('.', '/')}.lean)" for t in r["tests"]) + ".")
        rows.append("")
    entries["PAPER-INDEX.md"] = "\n".join(rows).encode()
    entries["MANIFEST.json"] = json_bytes(dict(schema_version="2.0", workspace_id=CASE, revision=revision,
        source_metadata=MODEL, source=paper, conversion_window=WINDOW, entries=index,
        compiled_support_modules=[{"path": p, "sha256": h} for p, h in sorted(support.items())],
        build_target="Tests.PBPSReplay", boundary="One or more source-mapped components and prerequisites per entry. The paper's mixing, implementation and query bounds remain open."))
    entries["workspace.json"] = json_bytes(workspace)
    entries["workspace.md"] = research_workspace.workspace_markdown(workspace).encode()
    entries["workspace.html"] = research_workspace.standalone_html(workspace).encode()
    entries["README.md"] = (f"# {paper['title']}\n\n" + ", ".join(paper["authors"]) + "\n\n"
        f"This archive replays the Samplinglib proof components and shared prerequisites mapped to the [PBPS paper]({paper['url']}) at [commit {revision[:12]}]({REPOSITORY}/tree/{revision}). "
        "The mixing rate in Theorem 3.5, the implemented sampler’s precision and expected gradients in Theorem 4.3 and Corollary 4.4, and the end-to-end warm-start composition remain open.\n\n"
        f"The [numbered source index](PAPER-INDEX.md) maps each paper reference to its Lean source and tests. "
        f"The [conversion window]({WINDOW}) records earlier formalization work.\n\n"
        "## Rebuild from a clean extraction\n\nInstall Git and elan, then run these commands from the extracted directory.\n\n"
        "```sh\nshasum -a 256 -c SHA256SUMS\nlake env lean --version\nlake exe cache get $(cat mathlib-modules.txt)\nlake build Tests.PBPSReplay\n```\n\n"
        "On Linux, `sha256sum -c SHA256SUMS` also verifies every other file in the archive. "
        "Lake uses the exact Lean release in `lean-toolchain` and the dependency revisions in `lake-manifest.json`. "
        "The cache command retrieves the external Mathlib dependencies needed by these sources. "
        "If a matching package cache is already available in `.lake/packages`, go directly to the final build command.\n\n"
        "The [replay driver](Tests/PBPSReplay.lean) imports the indexed production modules and named tests, then prints the axioms of every indexed declaration. "
        "All other Lean files and the Lake configuration are copied from the pinned revision. Lake compiles the project sources in the extracted directory.\n").encode()
    entries["SHA256SUMS"] = "".join(f"{hashlib.sha256(body).hexdigest()}  {name}\n" for name, body in sorted(entries.items())).encode()
    archive_path = output / DOWNLOAD
    archive_path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive_path, "w") as archive:
        for name, body in sorted(entries.items()):
            info = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, body, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)


def validate_archive(output: Path, archive: zipfile.ZipFile) -> list[str]:
    """Verify the archive linked by the original paper page."""
    errors = []
    href = astis_site.relative_prefix(PAGE) + DOWNLOAD
    if f'href="{href}" download' not in (output / PAGE).read_text(encoding="utf-8"):
        errors.append("PBPS reader is missing its replay download")
    required = {"PAPER-INDEX.md", "MANIFEST.json", "Tests/PBPSReplay.lean", "SHA256SUMS", *project_files()}
    paths = set(archive.namelist())
    if missing := required - paths:
        return errors + ["PBPS replay is missing " + ", ".join(sorted(missing))]
    manifest = json.loads(archive.read("MANIFEST.json"))
    if not manifest.get("entries") or not re.fullmatch(r"[0-9a-f]{40}", manifest.get("revision", "")):
        errors.append("PBPS replay needs a numbered proof index and an immutable revision")
    expected = "".join(f"{hashlib.sha256(archive.read(p)).hexdigest()}  {p}\n"
                       for p in sorted(paths - {"SHA256SUMS"}))
    if archive.read("SHA256SUMS") != expected.encode():
        errors.append("PBPS replay file digests differ from the delivered contents")
    for row in manifest["entries"]:
        needed = {row["file"], *(name.replace(".", "/") + ".lean" for name in row["tests"])}
        if not needed <= paths:
            errors.append(f"PBPS replay is missing source for {row['declaration']}")
    return errors
