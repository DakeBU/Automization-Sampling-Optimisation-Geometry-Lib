# Gradient bound for the actual PBPS half-turn

Let \(T w(y)=\mathbb E[w(Y_-)\mid Y_+=y]\), where \(Y_\pm=X\pm\sqrt\eta Z\), \(X\sim\mu\propto e^{-V}\), and \(Z\) is an independent standard Gaussian. Write \(M w(x,y)=w(y)\), \(Uf(x,y)=f(x,2x-y)\), and let \(Q\) subtract the conditional expectation given \(Y_+\). If \(A\) averages the position returned by the actual conditional trajectory at time \(\pi\), put \(D=QAQ\) and \(b=QUMw\).

Assume \(V\in C^2\), \(0<\alpha I\preceq\nabla^2V\preceq\beta I\), \(\eta>0\), \(\beta\eta\le1/64\) and \(0<\rho<1\). For each \(w\) in the domain of the closed gradient under the observation law, \(w-Tw\) belongs to the same domain and
\[
\|b+Db\|^2\le96\eta\,\|\nabla(w-Tw)\|\,\|\nabla w\|.
\]
The left norm uses the joint Gibbs–Gaussian law. Both gradient norms use the observation marginal.

The affine decomposition (C.15) uses the centered conditional displacement. A change of variables identifies the same affine observable under the joint law, and its half-turn is controlled by Proposition C.2. The conditional remainder keeps its mean-square norm under the pullback and (C.17) bounds it. The triangle inequality and (C.18) give the gradient product above. Proposition C.5 next uses both estimates in (C.28) on the upper spectral subspace. [Original display](https://arxiv.org/html/2609.06905v1#A3.Ex70)

Run `lake build Tests.ProximalBPSHalfTurnGradientBound`. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/HalfTurnGradientBound.lean) · [Regression](../../../Tests/ProximalBPSHalfTurnGradientBound.lean)
