# Spatial linear moment and the reference Gaussian

[Zhou–Suzuki v1, Eq. (51)](https://arxiv.org/html/2611.05813v1#S6.E51)
gives the coefficient expectation at fixed x. Its explicit form and the exact
cutoff give continuity and the comparison with the uncut exponential. Use the
literal product of centered variance-2/3 coordinates, including measurable
Euclidean packaging, to derive integrability and both bounds on the integral.
A measurable good-shell indicator gives the lower bound used after
[Eq. (71)](https://arxiv.org/html/2611.05813v1#S7.E71).
The source's narrower all-block shell is used exactly.

The statement was sealed at `e9d7a9797`; candidate
`d8e44b481` passed `lake build Tests.SlcLsiSpatialMoment` (3197 jobs).
The test checks the actual shell lower bound and the zero-weight M=1 case;
the exact anonymous proposition typechecks. Only standard axioms are used.
The first local proof attempt had a redundant final tactic, fixed without
changing the statement. The two exact theorem parents are the cutoff and the
coefficient moment; the rest is Mathlib finite probability and integration.

## Next boundary

Before identifying the warm-start normalizer in Eq. (70) with this spatial
integral, prove joint measurability of the actual linear exponential in
the coefficient/location pair and use nonnegative Tonelli with the necessary
finiteness witness. The normalized joint law, Gaussian conditionals, shell
tail estimates, the nonlinear load comparison and every main lower bound
remain separate. For §6.2, the actual prior-gate measurability and conditional
recursion are independent of this deterministic envelope.
