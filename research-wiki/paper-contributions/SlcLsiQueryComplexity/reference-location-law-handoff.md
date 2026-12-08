# Eq. (71): reference probability and position marginal

[Zhou–Suzuki v1 Eq. (71)](https://arxiv.org/html/2611.05813v1#S7.E71)
uses the actual product Gaussian reweighted by the linear exponential.
The verified Eq. (70) product integral is exactly the strictly positive M
from SpatialMoment. Divide by M to obtain mass one. For every measurable
position event, take its second-coordinate preimage, apply restricted
Tonelli, and identify the inner coefficient integral via Eq. (51).
The actual pushforward is therefore the original spatial Gaussian with
density m/M, not just an abstract probability measure.

Statement sealed at `e13743466`; exact candidate
`09dbbbadd` passed `lake build Tests.SlcLsiReferenceLocationLaw` (3200 jobs) and the exact
anonymous typecheck. Focused tests exercise actual mass one and an arbitrary
measurable position event. Only standard axioms. Initial artifact-read
failure was resolved without proof or toolchain changes.

## Next boundaries

Use this marginal with the shell equality and `M ≥ m_* γ_n(R)`
to prove the reference shell comparison, keeping positivity of shell mass and
the exact chi-square tail separate. The conditional Gaussian coefficient
shift requires its own actual feature representation and probability proof.
Neither nonlinear mass estimates nor any main lower bound is claimed here.
