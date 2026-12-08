# Proposition C.5. Interpolation on the upper spectral subspace

Let \(V\in C^2\) on a finite-dimensional real Euclidean space, with \(0<\alpha I\preceq\nabla^2V\preceq\beta I\), and fix \(\eta>0\), \(\beta\eta\le1/64\), and the chain parameter \(0<\rho<1\).

Let \(X\sim\mu\propto e^{-V}\), let \(Z\) be an independent standard Gaussian, and set \(Y_\pm=X\pm\sqrt\eta Z\). Write \(J\) for the law of \((X,Y_+)\) and \(\nu\) for the observation marginal. The conditional mean is \(Tw(y)=\mathbb E[w(Y_-)\mid Y_+=y]\). Take \(\Gamma=(I-T^2)^{1/2}\) and \(w\in\operatorname{ran}\mathbf1_{[1/2,1]}(T)\).

On \(L^2(J)\), let \(P\) be conditional expectation given \(Y_+\), \(Q=I-P\), \(Mw(x,y)=w(y)\), and \(Uf(x,y)=f(x,2x-y)\). If \(L\) averages the position returned by the conditional PBPS trajectory at time \(\pi\), put \(D=QLQ\) and \(b=QUMw\).

On the upper spectral subspace, the effect of the actual microscopic half-turn on the fluctuation created by the reflection is bounded by the first and third powers of the macroscopic defect root.
\[
\|(I+\mathsf H_{\perp\perp})\mathsf U_{\perp\mathsf P}w\|^2=\|b+Db\|^2\le64\,\|\Gamma w\|\,\|\Gamma^3 w\|.
\]

This proves (C.14). Proposition B.2 subsequently uses the polar isometry, the logarithmic comparison in Lemma D.4, and a separate estimate on the complementary subspace to reach (B.17). [Original paper](https://arxiv.org/html/2609.06905v1#A3.E14)

Run `lake build Tests.ProximalBPSUpperSpectralInterpolation`. [Proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/UpperSpectralInterpolation.lean) · [Regression](../../../Tests/ProximalBPSUpperSpectralInterpolation.lean)
