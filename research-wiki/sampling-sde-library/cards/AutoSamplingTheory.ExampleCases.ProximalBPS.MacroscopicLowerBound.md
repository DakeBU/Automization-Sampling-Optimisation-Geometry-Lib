# Lower bound for the macroscopic reflection in PBPS

Let \(V\) be twice continuously differentiable with \(\alpha I\preceq\nabla^2V\preceq\beta I\) for constants \(0<\alpha\le\beta\), and let \(\eta>0\). Let \(X\sim\mu\propto e^{-V}\) and \(Z\sim\mathcal N(0,I)\) be independent, \(Y_\pm=X\pm\sqrt\eta\,Z\), and let \(\pi_\eta^Y\) be the common law of \(Y_+\) and \(Y_-\). On \(L^2(\pi_\eta^Y)\) the macroscopic reflection acts by \((\mathsf U_{\mathsf P\mathsf P}f)(y)=\mathbb E[f(Y_-)\mid Y_+=y]\). Let \(\nabla\) be the closure of the gradient on smooth compactly supported functions. For \(\beta\eta\le1\) and every \(g\) in its domain,
\[
\langle g,(I-\mathsf U_{\mathsf P\mathsf P})g\rangle\le 2\eta\,\|\nabla g\|^2 ,
\]
which is (C.6), and for every \(f\in L^2(\pi_\eta^Y)\),
\[
\langle f,\mathsf U_{\mathsf P\mathsf P}f\rangle\ge-\tfrac12\,\|f\|^2 .
\]
On the mean-zero subspace the second estimate is the lower bound in (B.14) of Lemma B.1. The source concludes from (C.7) by the spectral theorem; Lean uses an explicit identity between nonnegative quadratic terms. The proof of Lemma C.6 uses the bound through the inequality before (C.22), and the proof of Proposition B.2 uses it to split the spectrum. Both lie on the route to Theorem 3.5. [Original lemma](https://arxiv.org/html/2609.06905v1#A2.Thmtheorem1)

Run `lake build Tests.ProximalBPSMacroscopicLowerBound`. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/MacroscopicLowerBound.lean) · [Tests](../../../Tests/ProximalBPSMacroscopicLowerBound.lean)
