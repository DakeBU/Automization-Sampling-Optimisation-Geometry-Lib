# Momentum along the actual fixed-reference trajectory

Fix the observation, reference and starting phase, and let \(c=y-\eta\nabla V(x_{\rm ref})\). For almost every sequence of clocks, every finite observation time \(T\) and every direction \(a\) satisfy
\[
\langle a,P_T-P_0\rangle=\int_0^T\left\langle a,-(X_s-c)/\sqrt\eta\right\rangle ds+\sum_{0<u_j\le T}\langle a,P_{u_j}-P_{u_j-}\rangle .
\]
Each pre-bounce velocity comes from the preceding recorded state by harmonic flight over the actual elapsed time. The next live record contains the post-bounce velocity. Adding the complete flights and the final partial flight proves the formula. If a bounce occurs at the observation time, its jump contributes and the final flight has length zero. Taking expectations of this signed sum requires a compensator for the actual clock process. [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualAffineMomentumEvolution` to check the identity and the effect of omitting a nonzero mark at the first bounce. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffineMomentumEvolution.lean) · [Test](../../../Tests/ProximalBPSActualAffineMomentumEvolution.lean)
