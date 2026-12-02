# Position along the fixed-reference PBPS trajectory

Fix the observation \(y\), normalized reference \(\widetilde w\) and initial phase \((x_0,p_0)\). Write \(W_t=(X_t-y)/\sqrt\eta\) and let \(\bar w_y\) be the standardized conditional position mean. On one event of full clock probability, every finite time \(T\) lies in a live flight. For all directions \(a\), the physical velocity projection is integrable and
\[
\langle a,W_T-\bar w_y\rangle-\langle a,W_0-\bar w_y\rangle
=\int_0^T\langle a,P_s\rangle\,ds .
\]
Differentiating the harmonic flight yields \(\dot W=P\). At a bounce only the velocity reflects. Summing the changes of position through the completed flights and the last partial flight proves the formula. The first integrated operator equation in Lemma C.3 additionally requires taking the clock expectation and identifying its stationary phase-space integral. [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualAffinePositionEvolution` for the trajectory identity and its two-time test. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffinePositionEvolution.lean) · [Test](../../../Tests/ProximalBPSActualAffinePositionEvolution.lean)
