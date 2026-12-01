#!/usr/bin/env bash
set -euo pipefail

# Run from the root of the full Samplinglib checkout with the pinned toolchain.
sources=$(cd -- "$(dirname -- "$0")" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

lake build AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance \
  AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel \
  AutoSamplingTheory.TechnicalLemmas.StochasticProcesses.GaussianFourthMoment
lake env bash -eu -c '
  sources=$1
  scratch=$2
  export LEAN_PATH="$scratch:${LEAN_PATH:-}"
  for module in AffineForcingSecondMoment ForcingRegression FixedReferenceHalfTurn AffineCovarianceDefect; do
    lean -R "$sources" -o "$scratch/$module.olean" "$sources/$module.lean"
  done
' replay "$sources" "$scratch"
