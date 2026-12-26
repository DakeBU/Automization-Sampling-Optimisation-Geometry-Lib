# Derivative formula for the macroscopic reflection in PBPS

Let \(V\) be twice continuously differentiable with \(\alpha I\preceq\nabla^2V\preceq\beta I\) for constants \(0<\alpha\le\beta\), and let \(\eta>0\) with \(\beta\eta\le1\). Let \(X\sim\mu\propto e^{-V}\) and \(Z\sim\mathcal N(0,I)\) be independent, \(Y_\pm=X\pm\sqrt\eta\,Z\), and let \(\pi_\eta^Y\) be the common law of \(Y_+\) and \(Y_-\). On \(L^2(\pi_\eta^Y)\) the macroscopic reflection acts by \((\mathsf U_{\mathsf P\mathsf P}f)(y)=\mathbb E[f(Y_-)\mid Y_+=y]\). Let \(\nabla\) be the closure of the gradient on smooth compactly supported functions. For every \(f\) in its domain, \(\mathsf U_{\mathsf P\mathsf P}f\) is in the domain and, for \(\pi_\eta^Y\)-almost every \(y\),
\[
\nabla\mathsf U_{\mathsf P\mathsf P}f(y)=\mathbb E[\nabla f(Y_-)\mid Y_+=y]-\mathrm{Cov}\bigl(f(Y_-),\nabla V(X)\mid Y_+=y\bigr),
\]
which is (C.8). The conditional expectations exist for those \(y\). The condition \(\beta\eta\le1\) is the range \(\eta\in(0,1/\beta]\) in which Section 2.2 of the source introduces the scale; the statement of Lemma C.1 does not repeat it.

For smooth compactly supported \(f\) the formula follows from the representation (C.1), the integration by parts (C.9) and the vanishing conditional mean of \(\tfrac12\nabla V(X)-(y-Y_-)/(4\eta)\). The source extends it by continuity of every term in \(L^2\). Lean passes to a subsequence that converges in \(L^2\) of the conditional law for almost every \(y\). The proof of Lemma C.6 uses the formula to obtain (C.19). [Original lemma](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem1)

Run `lake build Tests.ProximalBPSMacroscopicDerivativeFormula`. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/MacroscopicDerivativeFormula.lean) · [Tests](../../../Tests/ProximalBPSMacroscopicDerivativeFormula.lean)
