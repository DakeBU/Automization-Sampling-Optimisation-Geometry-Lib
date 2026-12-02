# Clock expectation of the PBPS affine position increment

Fix the observation, normalized reference and direction. For any initial phase \(z\), write \(Z_s\) for the actual clock-driven trajectory and \(v(x,p)=\langle a,p\rangle\). The harmonic energy around the fixed flight center is conserved both during flights and at reflections. Consequently \(|v(Z_s)|\) has a bound depending on the initial phase and direction throughout every bounded time interval. Joint time-and-clock integrability follows under restricted Lebesgue time and the product exponential clock law. By Fubini,
\[
\mathbb E_z\ell(Z_T)-\ell(z)=\int_0^T\mathbb E_z v(Z_s)\,ds.
\]
The right-hand side is a square-integrable function of the initial phase. Its class equals \(A_T[\ell]-[\ell]\) for the actual fixed-reference operator and the stationary conditional phase measure. Identifying it with the Bochner integral of the \(L^2\)-valued map \(s\mapsto A_s[v]\) requires a further argument. [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualAffinePositionExpectation` for the pointwise scalar identity, the stationary class and its directed two-time test. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffinePositionExpectation.lean) · [Test](../../../Tests/ProximalBPSActualAffinePositionExpectation.lean)
