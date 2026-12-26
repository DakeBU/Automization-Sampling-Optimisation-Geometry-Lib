# Eq. (70): joint integrability and integral order

[Zhou–Suzuki v1 Eq. (70)](https://arxiv.org/html/2611.05813v1#S7.E70) uses
the actual linear exponential under the original coefficient × spatial
Gaussian, not the nonlinear target weight. The two previous integrability
facts are distinct: the coefficient section at each x follows from Eq. (51);
the spatial integral of that coefficient expectation follows from SpatialMoment.
This packet proves joint measurability through the finite angular polynomials,
the literal cutoff and the measurable zero-block branch. Positivity identifies
the coefficient norm integral with m. Product integrability and Fubini now
identify both integration orders with M.

Statement sealed at `689a38ae8`; exact candidate `22008fbeb`.
`lake build Tests.SlcLsiJointLinearMoment` passed 3198 jobs, including the actual Eq. (70) equality.
The exact expanded anonymous proposition typechecks and the only axioms are
the standard three. Two local elaboration fixes annotated the spatial and
coefficient projection index types; no change to the theorem statement.

## Next consumer

Use the genuine product integral and 1≤M from SpatialMoment to normalize
the joint law in Eq. (71), then identify the location marginal by testing
measurable spatial sets. Conditional Gaussian shift, shell tails, nonlinear
mass comparisons and every main lower bound remain separate.
