# Literal radial cutoff: deterministic envelope

[Zhou–Suzuki v1, Eq. (16) and footnote 2](https://arxiv.org/html/2611.05813v1#S4.E16)
define the two exact unscaled glue quotients and their product over the trailing
normalized radii. `RadialEnvelope.radialCutoff_continuous_mem_Icc_eq_one` proves
global continuity, containment in the unit interval, and equality on the
closed plateau [0.70,0.95]. Neither continuity nor range requires a nonzero
block. The test applies the exact narrower good shell [0.75,0.90].

The sealed statement is at `c9d3144b8`; exact code candidate
`843f9639b` passed `lake build Tests.SlcLsiRadialEnvelope` (2475 jobs).
The only used axioms are the standard three. Reader proof: positive
denominators, scalar range and plateau, then spatial composition and finite
product. The reference to the paper and the future dependency on the
deterministic envelope do not turn into Lean edges until used.

## Next consumer

Use the actual squared coefficients in Eq. (51) and this exact cutoff
product to prove continuity and the bounds for the linear moment `m`,
and its plateau equality. This serves §6.1's spatial scale `M` and §7's
reference initial-point density. Derive the actual spatial integrability
before integrating; neither that integral nor any mass comparison is in
this packet. Support, derivative estimates, nonlinear gates, conditional
iteration, second moments and all lower bounds remain separate.
