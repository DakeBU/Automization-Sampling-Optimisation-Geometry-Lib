"""Index upstream Git blobs, not working copies. External discovery is not proof admission."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from collections import Counter
from pathlib import Path

PIN = "e40841e338ca701766205118b02a9f4339ceef94"
TREE = "e406982054adbd66cbad5a194210203ba4976936"
TAUCETI_433 = "300a11453493c8aed49d49a49409c79b8fd185c5"
# The *PaperLib* lock, not the TauCeti 4.33 release. Only the licensed,
# source-pinned support closure is exposed, not the full TauCeti package.
TAU_LOCK = "d91980bdc255e6e50506be147ad9bcb88eb9fcc0"
QUADRATIC = "TauCeti.Analysis.SpecialFunctions.Exp.QuadraticBound"
POWER = "TauCeti.Probability.Kernel.Composition.Power"
PROCESS = "TauCeti.Probability.Process.MarkovChain"
PREFIX = "PaperLib/Probability/MarkovChain"
REPO = "https://github.com/google-deepmind/formal-papers"
INDEX = Path(__file__).resolve().parents[1] / "research-wiki/external-lean-libraries/paperlib-markov-index.json"
SOURCE_ZIP = INDEX.parents[2] / "integrations/paperlib-markov/paperlib-markov-source.zip"
DIRECT_IMPORT = re.compile(r"(?m)^[ \t]*(?:(?:public|private|meta|all)\s+)*import\s+([A-Za-z0-9_'.]+)")
RISK = re.compile(r"(?m)^[ \t]*(?:(?:private|public|noncomputable|protected|unsafe)\s+)*(axiom|megatheorem)\s+(\S+)")
# Only match actual commands, not documentation examples in nested Lean comments.
NORMAL = re.compile(r'/-|--[^\n]*|"(?:\\.|[^"\\])*"', re.S)
BLOCK = re.compile(r'/-|-/')


def commands(src):
    depth = 0
    chunks = []
    pos = 0
    while pos < len(src):
        token = (BLOCK if depth else NORMAL).search(src, pos)
        stop = token.start() if token else len(src)
        segment = src[pos:stop]
        chunks.append(("\n" * segment.count("\n") or " ") if depth else segment)
        if not token:
            break
        s = token.group()
        if s == "/-":
            depth += 1
        elif s == "-/" and depth:
            depth -= 1
        chunks.append("\n" * s.count("\n") or " ")
        pos = token.end()
    return "".join(chunks)


def git(checkout, *args, data=None):
    return subprocess.run(["git", "-C", str(checkout), *args], input=data,
                          stdout=subprocess.PIPE, check=True).stdout


def git_sources(checkout):
    actual = git(checkout, "rev-parse", f"{PIN}:{PREFIX}").decode().strip()
    if actual != TREE:
        raise ValueError("Wrong upstream tree")
    rows = [x.split("\t", 1) for x in git(checkout, "ls-tree", "-r", PIN, "--", PREFIX).decode().splitlines()]
    blobs = [(name[len(PREFIX) + 1:], head.split()[2]) for head, name in rows if name.endswith(".lean")]
    stream = git(checkout, "cat-file", "--batch", data="".join(h + "\n" for _, h in blobs).encode())
    pos = 0
    for name, oid in blobs:
        end = stream.index(b"\n", pos)
        sha, typ, length = stream[pos:end].split()
        raw = stream[end + 1:end + 1 + int(length)]
        pos = end + 2 + int(length)
        if sha.decode() != oid or typ != b"blob":
            raise ValueError("Unexpected Git blob")
        yield name, oid, raw


def record(name, oid, raw):
    src = raw.decode("utf-8-sig")
    title = re.search(r"(?m)^#\s+(.+)", src)
    code = commands(src)
    return dict(path=name, blob=oid, title=title[1].strip() if title else name[:-5],
                imports=sorted(set(DIRECT_IMPORT.findall(code))),
                explicit_trust_commands=[" ".join(m) for m in RISK.findall(code)])


def snapshot(checkout):
    return dict(revision=PIN, tree=TREE, modules=[record(*row) for row in git_sources(checkout)])


def source_bundle(checkout):
    """Portable source evidence; deliberately outside all Lake source roots."""
    with zipfile.ZipFile(SOURCE_ZIP, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        def put(name, raw):
            info = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, raw, compress_type=zipfile.ZIP_DEFLATED)
        put("LICENSE", git(checkout, "show", PIN + ":LICENSE"))
        put("SOURCE.txt", f"The PaperLib contributors · Google DeepMind formal-papers\n{REPO}/tree/{PIN}/{PREFIX}\nUnmodified source only. See LICENSE (Apache-2.0). Not a standalone Lake project.\n".encode())
        for name, _, raw in git_sources(checkout):
            put(PREFIX + "/" + name, raw)


def check_bundle(data):
    with zipfile.ZipFile(SOURCE_ZIP) as archive:
        names = ["LICENSE", "SOURCE.txt"] + [PREFIX + "/" + r["path"] for r in data["modules"]]
        if archive.namelist() != names or archive.read("LICENSE") != (SOURCE_ZIP.parent / "upstream/LICENSE").read_bytes().replace(b"\r\n", b"\n"):
            raise ValueError("Incorrect source bundle or license")
        if PIN.encode() not in archive.read("SOURCE.txt"):
            raise ValueError("Missing upstream pin in archive")
        for r in data["modules"]:
            raw = archive.read(PREFIX + "/" + r["path"])
            oid = hashlib.sha1(b"blob " + str(len(raw)).encode() + b"\0" + raw).hexdigest()
            if record(r["path"], oid, raw) != r:
                raise ValueError("Source bytes or metadata differ: " + r["path"])


def validate(data):
    if (data["revision"], data["tree"]) != (PIN, TREE):
        raise ValueError("Wrong revision or subtree")
    # Reconstruct the Git tree ID recursively. Deleting even a nested module
    # or substituting an object changes the Merkle root. This slice is Lean-only.
    tree = {}
    for r in data["modules"]:
        parts = r["path"].split("/")
        if not all(re.fullmatch(r"[A-Za-z0-9_]+", x) for x in parts[:-1]) or not re.fullmatch(r"[A-Za-z0-9_]+\.lean", parts[-1]):
            raise ValueError("Invalid module path")
        d = tree
        for part in parts[:-1]:
            d = d.setdefault(part, {})
        if parts[-1] in d:
            raise ValueError("Duplicate module")
        d[parts[-1]] = bytes.fromhex(r["blob"])
        if not r["title"] or sorted(set(r["imports"])) != r["imports"]:
            raise ValueError("Invalid inventory row")
    def digest(d):
        buf = bytearray()
        for name, entry in sorted(d.items(), key=lambda kv: kv[0] + ("/" if isinstance(kv[1], dict) else "")):
            directory = isinstance(entry, dict)
            buf.extend((("40000" if directory else "100644") + " " + name).encode() + b"\0")
            buf.extend(digest(entry) if directory else entry)
        return hashlib.sha1(b"tree " + str(len(buf)).encode() + b"\0" + buf).digest()
    if digest(tree).hex() != TREE:
        raise ValueError("Inventory does not match upstream's complete subtree")


def load():
    data = json.loads(INDEX.read_text(encoding="utf-8"))
    validate(data)
    validate_vendor(data)
    return data


def check_pins(root=None):
    """The optional workspace inherits exactly the parent's compiler and locked packages."""
    root = INDEX.parents[2] if root is None else root
    adapter = root / "integrations/paperlib-markov"
    tools = [(p / "lean-toolchain").read_text(encoding="utf-8").strip() for p in (root, adapter)]
    if tools != ["leanprover/lean4:v4.33.0"] * 2:
        raise ValueError("Use the same pinned Lean 4.33.0 in both workspaces")
    base, child = [json.loads((p / "lake-manifest.json").read_text(encoding="utf-8")) for p in (root, adapter)]
    pathdeps = [p for p in child["packages"] if p["type"] != "git"]
    if (len(pathdeps) != 1 or pathdeps[0]["name"] != "auto_sampling_theory"
            or pathdeps[0]["type"] != "path" or (adapter / pathdeps[0]["dir"]).resolve() != root.resolve()):
        raise ValueError("Adapter must consume the actual parent checkout")
    def locked(packages):
        # Only the inherited/direct flag is expected to differ between workspaces.
        return sorted(({k: v for k, v in x.items() if k != "inherited"} for x in packages),
                      key=lambda x: x["name"])
    if locked(base["packages"]) != locked([p for p in child["packages"] if p["type"] == "git"]):
        raise ValueError("Adapter Lake manifest drifted from the project's locked dependencies")


def check_compiler(version, lake_version, pin, workspace):
    # A release candidate (or 4.33.0+local) isn't the pinned release.
    wanted = pin.removeprefix("leanprover/lean4:v")
    if (not re.match(r"Lean \(version " + re.escape(wanted) + r"[,)]", version)
            or f"(Lean version {wanted})" not in lake_version):
        raise ValueError(f"{workspace}: expected Lean and Lake from {pin}, got "
                         f"{version.strip()} / {lake_version.strip()}. Check PATH, "
                         "ELAN_TOOLCHAIN and directory overrides; do not upgrade the manifest.")


def check_runtime(root):
    check_pins(root)
    pin = (root / "lean-toolchain").read_text(encoding="utf-8").strip()
    for cwd in (root, root / "integrations/paperlib-markov"):
        output = [subprocess.check_output([name, "--version"], cwd=cwd, text=True).strip()
                  for name in ("lean", "lake")]
        check_compiler(*output, pin, cwd)
    base = json.loads((root / "lake-manifest.json").read_text(encoding="utf-8"))
    packages = root / base["packagesDir"]
    check_cached_revisions(packages, base["packages"])
    return packages


def check_cached_revisions(packages, dependencies):
    for dep in dependencies:
        checkout = packages / dep["name"]
        if dep["type"] == "git" and checkout.exists():
            if not (checkout / ".git").exists() or git(checkout, "rev-parse", "HEAD").decode().strip() != dep["rev"]:
                raise ValueError(f"Cached {dep['name']} is not at locked {dep['rev']}. "
                                 "Leave local work intact; use a clean pinned dependency checkout.")


def check_external_consumer(root, packages):
    """Let a new Lake project resolve this path dependency and compile the actual examples."""
    adapter = root / "integrations/paperlib-markov"
    clean_env = {k: v for k, v in os.environ.items() if k.upper() not in ("LEAN_PATH", "LEAN_SRC_PATH")}
    # The package already populated the exact dependency cache. Creating a
    # consumer manifest shouldn't trigger a second whole-Mathlib download.
    clean_env["MATHLIB_NO_CACHE_ON_UPDATE"] = "1"
    with tempfile.TemporaryDirectory(prefix="samplinglib-consumer-") as temporary:
        client = Path(temporary)
        shutil.copyfile(root / "lean-toolchain", client / "lean-toolchain")
        shutil.copyfile(adapter / "examples/NewProof.lean", client / "ReaderProof.lean")
        quote = lambda p: json.dumps(p.resolve().as_posix(), ensure_ascii=False)
        (client / "lakefile.toml").write_text(
            'name = "samplinglib_external_reader"\ndefaultTargets = ["ReaderProof"]\n'
            f'packagesDir = {quote(packages)}\n\n[[require]]\n'
            f'name = "samplinglib_paperlib_markov"\npath = {quote(adapter)}\n\n'
            '[[lean_lib]]\nname = "ReaderProof"\n', encoding="utf-8")
        subprocess.run(["lake", "build"], cwd=client, env=clean_env, check=True)
        def commits(path):
            manifest = json.loads((path / "lake-manifest.json").read_text(encoding="utf-8"))
            return {d["name"]: (d["url"], d["rev"], d.get("subDir")) for d in manifest["packages"]
                    if d["type"] == "git"}
        if commits(client) != commits(root):
            raise ValueError("Fresh downstream Lake resolution changed the project's pinned dependencies")
    print("New external project compiled the reader proofs with the same locked dependencies.")


def support_modules(directory=None, *, checkout=None):
    """Verify the complete licensed support slice, not an installed TauCeti namespace."""
    directory = SOURCE_ZIP.parent / "support" if directory is None else directory
    spec = json.loads((SOURCE_ZIP.parent / "support-sources.json").read_text(encoding="utf-8"))
    if spec["revision"] != TAU_LOCK or spec["schema_version"] != 1:
        raise ValueError("Wrong support source lock")
    modules = spec["modules"]
    if not all(re.fullmatch(r"TauCeti(?:\.[A-Za-z0-9_]+)+", m) for m in modules):
        raise ValueError("Invalid TauCeti module path")
    roots = set(re.findall(r'"(TauCeti\.[A-Za-z0-9_.]+)"', (SOURCE_ZIP.parent / "lakefile.toml").read_text(encoding="utf-8")))
    if roots != set(modules):
        raise ValueError("Lake must build every declared support module")
    files = {mod.replace(".", "/") + ".lean": row for mod, row in modules.items()}
    if {p.relative_to(directory).as_posix() for p in directory.rglob("*.lean")} != set(files):
        raise ValueError("Unexpected TauCeti support module set")
    files["LICENSE"] = {"upstream_sha256": "b40930bbcf80744c86c46a12bc9da056641d722716c378f5659b9e555ef833e1"}
    for name, row in files.items():
        raw = (directory / name).read_bytes().replace(b"\r\n", b"\n")
        upstream = row["upstream_sha256"]
        if not re.fullmatch(r"[0-9a-f]{64}", upstream):
            raise ValueError("Invalid support fingerprint: " + name)
        if checkout is not None and hashlib.sha256(git(checkout, "show", TAU_LOCK + ":" + name)).hexdigest() != upstream:
            raise ValueError("Support fingerprint differs from upstream Git: " + name)
        if "sha256_lf" in row:
            header = raw.partition(b"\nmodule\n")[0]
            if not (row.get("change") and TAU_LOCK.encode() in header and b"Changes:" in header
                    and b"compatibility adaptation by Samplinglib" in header and row["sha256_lf"] != upstream):
                raise ValueError("Modified support file missing its attribution or change record: " + name)
        if hashlib.sha256(raw).hexdigest() != row.get("sha256_lf", upstream):
            raise ValueError("Wrong source or license at TauCeti " + TAU_LOCK + ": " + name)
    return set(modules)


def closed_layers(data, support=()):
    """Least import closure from Mathlib and the explicitly supplied, certified support names."""
    prefix = PREFIX.replace("/", ".") + "."
    needs = {prefix + r["path"][:-5].replace("/", "."):
             {i for i in r["imports"] if i != "Mathlib" and not i.startswith("Mathlib.")}
             for r in data["modules"]}
    ready, layers = set(support), []
    while batch := sorted(n for n, deps in needs.items() if n not in ready and deps <= ready):
        ready.update(batch)
        layers.append([n[len(prefix):].replace(".", "/") + ".lean" for n in batch])
    return layers


def ports():
    spec = json.loads((SOURCE_ZIP.parent / "compatibility.json").read_text(encoding="utf-8"))
    if spec["revision"] != PIN or spec["schema_version"] != 1:
        raise ValueError("Wrong port record")
    return spec["ports"]


def validate_vendor(data):
    base = INDEX.parents[2] / "integrations/paperlib-markov/upstream"
    library = base / PREFIX
    modules = {p.relative_to(library).as_posix(): p for p in library.rglob("*.lean")}
    upstream = {r["path"]: r["blob"] for r in data["modules"]}
    support = support_modules()
    required = {n for layer in closed_layers(data, support) for n in layer}
    adapted = ports()
    if not set(adapted) <= required:
        raise ValueError("Unexpected or unintegrated adaptation")
    if set(modules) != required:
        raise ValueError("Unaudited change to the optional PaperLib target")
    def blob(path):
        # Native Windows worktrees may convert LF in an unmodified text file.
        b = path.read_bytes().replace(b"\r\n", b"\n")
        return hashlib.sha1(b"blob " + str(len(b)).encode() + b"\0" + b).hexdigest()
    if blob(base / "LICENSE") != "d645695673349e3947e8e5ae42332d0ac3164cd7":
        raise ValueError("Upstream license changed")
    for name, file in modules.items():
        if name in adapted:
            normalized = file.read_bytes().replace(b"\r\n", b"\n")
            header = normalized.partition(b"\nmodule\n")[0]
            if not (b"compatibility adaptation by Samplinglib" in header and PIN.encode() in header
                    and b"Changes:" in header):
                raise ValueError("Missing upstream attribution or modification notice: " + name)
            digest = hashlib.sha256(normalized).hexdigest()
            if digest != adapted[name]["sha256_lf"] or not adapted[name]["change"].strip():
                raise ValueError("4.33 adaptation drifted: " + name)
        elif blob(file) != upstream[name]:
            raise ValueError("Vendored source no longer matches PaperLib: " + name)
    prefix = PREFIX.replace("/", ".") + "."
    expected = {prefix + n[:-5].replace("/", ".") for n in required}
    umbrella = set(DIRECT_IMPORT.findall(commands((base / "PaperLib.lean").read_text(encoding="utf-8"))))
    trust = set(re.findall(r"`(PaperLib\.Probability\.MarkovChain\.[A-Za-z.0-9_]+)",
                           (base.parent / "MarkovIntakeCheck.lean").read_text(encoding="utf-8")))
    if umbrella != expected or trust != expected:
        raise ValueError("Every listed module must be importable and kernel-audited")
    support_trust = set(re.findall(r"`(TauCeti\.[A-Za-z.0-9_]+)",
                                   (base.parent / "MarkovIntakeCheck.lean").read_text(encoding="utf-8")))
    if support_trust != support:
        raise ValueError("Every TauCeti support module must be kernel-audited")
    return sorted(modules)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("command", choices=("refresh", "check", "search", "find-lean", "compat", "build", "doctor", "tau-audit"))
    p.add_argument("query", nargs="?", default="")
    p.add_argument("--checkout", type=Path, help="Git clone containing the exact pin (required for refresh)")
    p.add_argument("--support-checkout", type=Path, help="With check: compare TauCeti originals against its pinned Git objects")
    a = p.parse_args()
    root = INDEX.parents[2]
    if a.command == "doctor":
        check_runtime(root)
        print("Lean and Lake run on the fixed 4.33.0 release in both workspaces; existing dependency revisions match.")
        return
    if a.command == "refresh":
        if not a.checkout:
            p.error("refresh needs --checkout")
        data = snapshot(a.checkout)
        validate(data)
        source_bundle(a.checkout)
        INDEX.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    data = load()
    if a.command in ("refresh", "check", "find-lean"):
        check_bundle(data)
    if a.command in ("check", "compat", "build"):
        check_pins()
    if a.command == "check" and a.checkout and data != snapshot(a.checkout):
        raise ValueError("Stale module metadata")
    if a.support_checkout:
        if a.command != "check":
            p.error("--support-checkout applies only to check")
        support_modules(checkout=a.support_checkout)
    if a.command == "tau-audit":
        if not a.checkout:
            p.error("tau-audit needs --checkout PATH to a TauCeti clone containing v4.33.0")
        tree = git(a.checkout, "ls-tree", "-r", "--name-only", TAUCETI_433, "--", "TauCeti").decode().splitlines()
        found = {s[:-5].replace("/", ".") for s in tree if s.endswith(".lean")}
        requested = {s for r in data["modules"] for s in r["imports"] if s.startswith("TauCeti.")}
        pin = git(a.checkout, "show", TAUCETI_433 + ":lean-toolchain").decode().strip()
        deps = json.loads(git(a.checkout, "show", TAUCETI_433 + ":lake-manifest.json"))["packages"]
        mathlib = next(d["rev"] for d in deps if d["name"] == "mathlib")
        print(f"TauCeti {TAUCETI_433}: {pin}; Mathlib {mathlib}")
        print(f"{len(requested & found)}/{len(requested)} exact direct import paths present; path matches are not compiler evidence.")
        for name in sorted(requested):
            if not a.query or a.query.casefold() in name.casefold():
                print(("present " if name in found else "absent  ") + name)
    elif a.command == "build":
        # Large independent Mathlib imports can exceed the memory of CI or a laptop when
        # launched together. Build the complete modules in dependency order; Lake reuses them.
        package = SOURCE_ZIP.parent
        packages = check_runtime(root)
        validate_vendor(data)
        for layer in closed_layers(data, support_modules()):
            for file in layer:
                target = (PREFIX + "/" + file[:-5]).replace("/", ".")
                subprocess.run(["lake", "build", target], cwd=package, check=True)
        subprocess.run(["lake", "build", "MarkovIntakeCheck"], cwd=package, check=True)
        subprocess.run(["lake", "build", "AutoSamplingTheory.TechnicalLemmas.Probability.RandomScanHeatBathReversibility"],
                       cwd=package, check=True)
        check_external_consumer(root, packages)
    elif a.command == "compat":
        layers = closed_layers(data, support_modules())
        for i, layer in enumerate(layers, 1):
            print(f"Import layer {i}: " + ", ".join(layer))
        names = {p for layer in layers for p in layer}
        print(f"{len(names)} full modules ({len(names) - len(ports())} unchanged; {len(ports())} adapted); "
              f"{sum(map(len, closed_layers(data)))} need only Mathlib and subtree imports; "
              f"{len(data['modules']) - len(names)} remain source-only. Atomic time reversal is a separate partial port.")
        if a.query:
            for r in data["modules"]:
                if a.query.casefold() in r["path"].casefold():
                    deps = [d for d in r["imports"] if not d.startswith("Mathlib.")]
                    print(r["path"], "imports:", ", ".join(deps) or "Mathlib only")
    elif a.command == "find-lean":
        if not a.query.strip():
            p.error("find-lean needs literal text or a declaration name")
        with zipfile.ZipFile(SOURCE_ZIP) as archive:
            for row in data["modules"]:
                name = PREFIX + "/" + row["path"]
                for i, line in enumerate(archive.read(name).decode("utf-8-sig").splitlines(), 1):
                    if a.query.casefold() in line.casefold():
                        print(f"{REPO}/blob/{PIN}/{name}#L{i}  {line.strip()}")
    elif a.command == "search":
        for r in data["modules"]:
            if a.query.casefold() in (r["path"] + " " + r["title"]).casefold():
                print(f"{r['path']}: {r['title']}\n  {REPO}/blob/{PIN}/{PREFIX}/{r['path']}")
    else:
        flags = Counter(x.split()[0] for r in data["modules"] for x in r["explicit_trust_commands"])
        print(f"{len(data['modules'])} pinned source modules; explicit trust commands: {dict(flags)}; no proof credit")


if __name__ == "__main__":
    main()
