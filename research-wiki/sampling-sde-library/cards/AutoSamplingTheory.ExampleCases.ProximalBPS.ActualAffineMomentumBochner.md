# The stationary momentum equation for a fixed PBPS reference

Let \(q_y\) be the conditional law of \((X-y)/\sqrt\eta\), let \(\gamma\) be standard Gaussian momentum, and write \(T_s\) for the actual normalized transition operator at a fixed reference. In the real Hilbert space \(L^2(q_y\otimes\gamma)\) the directional momentum satisfies
\[
T_T[v_a]-[v_a]=\int_0^T T_s[-\ell_{a,y}+k_{a,\widetilde w}]\,ds
\]
as a Bochner integral for every finite horizon. The true clock expectation provides a jointly measurable representative in physical coordinates. Its stationary norm is uniformly bounded by that of the force observable. The integral of that representative equals the fixed-start momentum increment, whose stationary class is square integrable. Applying the same section-integral lemma as in the position equation identifies the Hilbert-valued integral. The norm-preserving coordinate change transfers the result to normalized phase space. The two integrated equations are the inputs to the variation-of-constants step in Lemma C.3. [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualAffineMomentumBochner` to check the stationary equation. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffineMomentumBochner.lean) · [Test](../../../Tests/ProximalBPSActualAffineMomentumBochner.lean)
