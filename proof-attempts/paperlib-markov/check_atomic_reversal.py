"""Focused Lean replay; no network, production build output, or proof-status writes.

From the repo root: python proof-attempts/paperlib-markov/check_atomic_reversal.py
Optionally pass --lake-root PATH to a prepared checkout with the *same* two pins.
"""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
EXPECTED = {
    "SamplinglibIntake.AtomicReversal.flux",
    "SamplinglibIntake.AtomicReversal.markov",
    "SamplinglibIntake.AtomicReversal.invariant",
    "SamplinglibIntake.AtomicReversal.involution_on_positive",
    "SamplinglibIntake.AtomicReversal.reversible_iff_fixed_on_positive",
    "SamplinglibIntake.AtomicReversalTests.stationarySweepDiffersFromBackward",
}


def check() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lake-root", type=Path, default=ROOT)
    parser.add_argument("--inside", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    cache = args.lake_root.resolve()
    if not args.inside:
        for pin in ("lean-toolchain", "lake-manifest.json"):
            if (cache / pin).read_text(encoding="utf-8") != (ROOT / pin).read_text(encoding="utf-8"):
                raise SystemExit(f"cache {pin} differs from the Samplinglib checkout")
        subprocess.run(["lake", "env", sys.executable, str(Path(__file__).resolve()), "--inside"],
                       cwd=cache, check=True)
        return
    lean = shutil.which("lean")
    if not lean:
        raise SystemExit("Lean unavailable in Lake environment")
    version = subprocess.check_output([lean, "--version"], text=True)
    if "version 4.33.0," not in version:
        raise SystemExit(f"wrong toolchain: {version}")
    print(version.strip(), flush=True)
    with tempfile.TemporaryDirectory(prefix="samplinglib-atomic-reversal-") as target:
        env = os.environ.copy()
        # Resolve Lake's relative dependency paths before switching roots.
        paths = [str(Path(p).resolve()) for p in env.get("LEAN_PATH", "").split(os.pathsep) if p]
        env["LEAN_PATH"] = os.pathsep.join([target, *paths])
        modules = [
            (ROOT, "AutoSamplingTheory/TechnicalLemmas/Probability/KernelReversibility"),
            (ROOT, "AutoSamplingTheory/ExampleCases/DiscreteSampling/OrderedHeatBath"),
            (HERE, "AtomicReversal"),
            (HERE, "AtomicReversalTests"),
        ]
        for root, stem in modules:
            out = Path(target) / (stem + ".olean")
            out.parent.mkdir(parents=True, exist_ok=True)
            result = subprocess.run([lean, "-R", str(root), "-o", str(out),
                                     str(root / (stem + ".lean"))], env=env, capture_output=True,
                                    encoding="utf-8", errors="replace")
            if result.returncode:
                sys.stderr.write(result.stdout + result.stderr)
                raise SystemExit(result.returncode)
            if result.stderr:
                sys.stderr.write(result.stderr)
            if stem == "AtomicReversalTests":
                receipts = dict(re.findall(r"'([^']+)' depends on axioms:\s*\[([^\]]*)\]",
                                           result.stdout))
                if set(receipts) != EXPECTED:
                    raise SystemExit(f"incomplete kernel axiom receipts: {receipts!r}")
                for name, ax in receipts.items():
                    if not {x.strip() for x in ax.split(",")} <= {"propext", "Classical.choice", "Quot.sound"}:
                        raise SystemExit(f"unexpected axioms for {name}: {ax}")
                print(result.stdout.strip())
            print(f"OK {stem}", flush=True)


if __name__ == "__main__":
    check()
