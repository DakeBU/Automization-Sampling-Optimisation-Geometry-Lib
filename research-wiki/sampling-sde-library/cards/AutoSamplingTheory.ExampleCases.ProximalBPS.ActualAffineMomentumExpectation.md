# Directional momentum from a fixed PBPS initial phase

Fix the observation, reference, direction \(a\), physical initial phase \(z_0\) and finite horizon \(T\). Write \(Q_s(z_0,\cdot)\) for the law of the actual phase at time \(s\) and \(v_a(x,p)=\langle a,p\rangle\). If \(j_a\) is the signed reflection increment at the incoming phase and \(c=y-\eta\nabla V(r)\), then
\[
Q_T v_a(z_0)-v_a(z_0)
=\int_0^T Q_s\!\left[-\langle a,(x-c)/\sqrt\eta\rangle+\lambda_r j_a\right](z_0)\,ds .
\]
On the energy shell of the given input, the intensity and the absolute directional jump are bounded. Their product controls both the positive and the negative marked sums on the finite time interval. The nonnegative compensation identity gives two finite expectations. Subtract them, integrate the pathwise momentum balance and take the pushforward by the true phase at each time. In normalized coordinates the bracket is the paper’s \(-\ell_{a,y}+k_{a,\widetilde w}\), including the case of zero gradient difference. The stationary Hilbert-space identity and the variation-of-constants formula are subsequent steps in the proof. [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualAffineMomentumExpectation` to check the fixed-start result. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffineMomentumExpectation.lean) · [Test](../../../Tests/ProximalBPSActualAffineMomentumExpectation.lean)
