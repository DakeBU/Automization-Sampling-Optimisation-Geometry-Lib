# Exact weighted radial Gaussian and Eq. (51)

[The source Eq. (51)](https://arxiv.org/html/2611.05813v1#S6.E51)
takes expectation over the actual coefficient vector at one fixed x.
`WeightedRadialMGF.weightedRadialLevels_gaussian_mgf` proves the weighted
centered law, integrability of its negative exponential, and the precise
expectation `exp (V / 2)` with `V = n * ∑ i, β_i² * C_i(x)² * v_i`.
It uses the original full carrier, the literal fields and the same location
throughout. The source's deterministic positive weights specialize the
theorem's arbitrary deterministic real weights; no estimate on their
recursion, large-n bound or admissibility is generalized.

The implementation extracts exact marginals and independence from
`radialLevels_hasLaw`, applies Mathlib's deterministic Gaussian scaling
and finite independent Gaussian sum, derives all needed moments, and
evaluates `mgf_gaussianReal` at −1. Positivity plus `mgf_pos_iff`
verifies the real integral is not a default value for a nonintegrable
function. There is no positive-variance premise and no new generic wrapper.

The signature/source review was sealed at
`0e4eacb18`; candidate
`9792e5925` passed focused Tests3195 and the
exact anonymous proposition check under Lean4.33.0 / pinned Mathlib.
The Cell and its accepted audit (when reviewed) carry current state.
This note does not imply Registry credit or deployment.

## Next mathematical consumers

The immediate §6.1 consumer is the literal cutoff envelope: prove
`0 ≤ C_i(x) ≤ 1` and its unit plateau on the good shell (with exact
breakpoints), then deduce the pointwise bounds on m(x) and its value on
the shell. Pinned Mathlib already supplies `expNegInvGlue.nonneg`,
`pos_of_pos`, and `zero_of_nonpos`; each denominator pair has arguments
with sum 1/20, so the literal quotient needs no positivity premise.
The spatial integral M additionally needs measurability.
The §6.2 conditional comparison is a different branch: show the actual
gate and earlier load factors are measurable in the earlier coefficient
blocks; then derive conditional independence and the iterative estimate.
The linear weight is not the full nonlinear weight outside the good event.
No mass estimate or main lower bound is closed.
