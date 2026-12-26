# Conditional gradient covariance in PBPS

Let \(q_y\) be the law of \(W=(X-y)/\sqrt\eta\) conditional on \(Y=y\), with covariance \(\Sigma_y\), and let \(g_y(w)=\sqrt\eta\,\nabla V(y+\sqrt\eta\,w)\). For \(L=\beta\eta\le 1/2\), Lemma C.4 gives \(\mathbb E g_y(W)=-\mathbb EW\) and
\[
\operatorname{Cov}(W,g_y(W))=I-\Sigma_y,\qquad
\operatorname{Cov}(g_y(W))\preceq\frac{L}{1-L}(I-\Sigma_y)\preceq 2L(I-\Sigma_y).
\]
Lean proves the mixed covariance identity on every pair of directions and tests each operator inequality on every single direction. Proposition C.2 uses the last inequality to bound the averaged squared forcing. [Original lemma](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem4)

Run `lake build Tests.ProximalBPSConditionalGradientCovariance`. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ConditionalGradientCovariance.lean) · [Tests](../../../Tests/ProximalBPSConditionalGradientCovariance.lean)
