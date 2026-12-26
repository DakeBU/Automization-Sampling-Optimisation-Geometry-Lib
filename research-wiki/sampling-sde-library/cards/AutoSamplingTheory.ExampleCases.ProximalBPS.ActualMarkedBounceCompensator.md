# Marks of the actual fixed-reference bounce clock

Fix an observation, reference, starting phase and a finite horizon \(T\). For every nonnegative measurable mark \(F\) of time and phase, the expected sum over the incoming phases at the actual bounce times satisfies
\[
\mathbb E\!\sum_{0<u_j\le T}F(u_j,Z_{u_j-})
 =\mathbb E\!\int_0^T F(s,Z_s)\lambda_r(Z_s)\,ds .
\]
Condition on the history at the beginning of a flight. Its next-event density is the product of its instantaneous intensity and its probability of survival along the harmonic flight. The time spent on that flight carries the same survival probability. Integrating the mark against the two descriptions gives equal nonnegative integrals. Summing over flight indices by Tonelli gives the identity, including any terminal bounce. Taking the constant mark one gives the expected number of bounces. Averaging over stationary inputs and estimating that integral remain necessary for the dimension bound in Proposition 3.3. To apply the formula to signed momentum jumps in Lemma C.3 one must first establish finite integrals for their positive and negative parts. [Original Proposition 3.3](https://arxiv.org/html/2609.06905v1#S3.Thmtheorem3) · [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualMarkedBounceCompensator` to check the marked identity and its specialization to bounce counts. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualMarkedBounceCompensator.lean) · [Test](../../../Tests/ProximalBPSActualMarkedBounceCompensator.lean)
