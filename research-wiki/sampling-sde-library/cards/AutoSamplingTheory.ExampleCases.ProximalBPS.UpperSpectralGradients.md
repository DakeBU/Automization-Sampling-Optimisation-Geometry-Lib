# Gradient estimates on the upper spectral subspace

Let \(V\in C^2\) on a finite-dimensional real Euclidean space satisfy \(\alpha I\preceq\nabla^2 V\preceq\beta I\), with \(0<\alpha\le\beta\). Fix \(\eta>0\) with \(\beta\eta\le1/64\).

Let \(X\) have the normalized Gibbs law of \(V\). For an independent standard Gaussian \(Z\), put \(Y_\pm=X\pm\sqrt\eta Z\), and write \(\nu\) for their common marginal. On \(L^2(\nu)\) let \(Tf(y)=\mathbb E[f(Y_-)\mid Y_+=y]\) and \(\Gamma=(I-T^2)^{1/2}\). The gradient is the closure of the gradient on smooth compactly supported functions.

If \(w\) lies in the spectral subspace of \(T\) for \([1/2,1]\), then \(w\) and \((I-T)w\) both have square-integrable gradients. Their gradient norms obey the two inequalities below.
\[
\sqrt\eta\,\|\nabla w\|\le\|\Gamma w\|,\qquad \sqrt\eta\,\|\nabla(I-T)w\|\le\tfrac23\,\|\Gamma^3w\|.
\]

These are both lines of (C.28). Proposition C.5 next substitutes them into the gradient-product estimate for the actual microscopic half-turn to obtain (C.14). [Original paper](https://arxiv.org/html/2609.06905v1#A3.E28)

Run `lake build Tests.ProximalBPSUpperSpectralGradients`. [Proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/UpperSpectralGradients.lean) · [Regression](../../../Tests/ProximalBPSUpperSpectralGradients.lean)
