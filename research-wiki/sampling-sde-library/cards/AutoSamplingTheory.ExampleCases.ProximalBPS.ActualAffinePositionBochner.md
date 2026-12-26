# Affine position evolution in the stationary Hilbert space

Fix the observation, the normalized reference and an affine direction. Write \(q_y\) for the conditional law of the normalized position and \(\gamma\) for the Gaussian momentum law. On \(L^2(q_y\otimes\gamma)\), the actual fixed-reference transition operator satisfies
\[
 T_t\ell-\ell=\int_0^t T_s v\,ds,\qquad \ell(w,p)=\langle a,w-\bar w_y\rangle,\quad v(w,p)=\langle a,p\rangle.
\]
The pointwise clock expectation supplies a jointly measurable scalar representative for each time section. Distances from fixed square-integrable functions then give strong measurability of the orbit. Contractivity bounds its norm on every finite interval. Pairing against any element of the Hilbert space and applying scalar Fubini identifies the Bochner integral with the physical position increment. The change \(w=(x-y)/\sqrt\eta\) and its inverse carry this identity into the normalized phase space. The momentum equation and its forcing are the remaining inputs for the Duhamel formula. [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualAffinePositionBochner` to check the theorem and its signed two-time specialization in normalized coordinates. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffinePositionBochner.lean) · [Test](../../../Tests/ProximalBPSActualAffinePositionBochner.lean)
