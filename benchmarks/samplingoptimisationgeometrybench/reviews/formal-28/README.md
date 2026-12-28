# Where does the unit-sphere hypothesis enter?

**sogb-055 · Geometry · public development.** Start with the
[projected columns](../../../../AutoSamplingTheory/TechnicalLemmas/Geometry/SphereProjectedNoise.lean#L13).
Expanding both arguments of a bilinear form gives two mixed sums. Each
recovers the radial entry by linearity in its own argument, without symmetry.
The last sum has coefficient $\|w\|^2$. Only the substitution
$\|w\|^2=1$ turns the net coefficient into $-1$.

- **Read the [unit-vector proof](../../../../AutoSamplingTheory/TechnicalLemmas/Geometry/SphereDiffusionGenerator.lean#L20).**
  Find `hleft` and `hright`, then look for `hw` in `hsq`.
  The Lean task asks for this equality with total derivatives (provisional L2).
  It does not establish regularity.
- **See [the actual use](../../../../AutoSamplingTheory/TechnicalLemmas/Geometry/SphereDiffusionGenerator.lean#L75).**
  The generator calculation first rescales the noise columns. The trace
  identity handles only the second-order term. The radial drift still
  contributes a first-order correction.
- **Test the boundary.** The prose task (provisional L3) also asks for the
  general coefficient, a smooth counterexample and a classical regularity
  condition. These are not part of the binary Lean score.

This is an original Samplinglib supplement, not a numbered exercise or a new
production theorem. It shares the public sphere-tangent-projection family
with sogb-005, sogb-011 and sogb-016. No separate graph task is inferred.

[Anonymous input](packets/anonymous-input.json) ·
[Blind reconstruction](decoder.json) ·
[Comparison packet](packets/reviewer-input.json) ·
[Source and scoring review](source-review.json).
Editorial review, compilation and model performance are separate checks.
