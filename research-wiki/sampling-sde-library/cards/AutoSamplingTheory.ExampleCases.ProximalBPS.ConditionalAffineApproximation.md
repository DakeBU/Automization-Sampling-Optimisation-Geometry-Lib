# Conditional affine approximation in PBPS: (C.15)–(C.17)

Let \(V\) be twice continuously differentiable with \(\alpha I\preceq\nabla^2V\preceq\beta I\) for constants \(0<\alpha\le\beta\), and let \(\eta>0\) with \(\beta\eta\le1\). Let \(X\sim\mu\propto e^{-V}\) and \(Z\sim\mathcal N(0,I)\) be independent, \(Y_\pm=X\pm\sqrt\eta\,Z\), and let \(\pi_\eta^Y\) be the common law of \(Y_+\) and \(Y_-\). Let \(\nabla\) be the closure of the gradient on smooth compactly supported functions in \(L^2(\pi_\eta^Y)\) and let \(w\) be in its domain. Put \(a_y=\mathbb E[\nabla w(Y_-)\mid Y_+=y]\), \(m_y=\mathbb E[Y_-\mid Y_+=y]\) and
\[
\varepsilon_y(u)=w(u)-\mathbb E[w(Y_-)\mid Y_+=y]-a_y^\top(u-m_y).
\]
Then \(y\mapsto a_y\) is square integrable, \(\varepsilon_y\) has conditional mean zero for almost every \(y\), the component \(\mathsf U_{\perp\mathsf P}w\) created by reflection equals \(a_{Y_+}^\top(Y_--m_{Y_+})+\varepsilon_{Y_+}(Y_-)\) with both terms square integrable, and
\[
\mathbb E\bigl[\varepsilon_{Y_+}(Y_-)^2\bigr]\le4\eta\,\mathcal R,\qquad\mathcal R=\|\nabla w\|^2-\int\|a_y\|^2\,\pi_\eta^Y(dy)=\mathbb E\|\nabla w(Y_-)-a_{Y_+}\|^2.
\]
These are (C.15), (C.17) and (C.16). The source writes them in the coordinate \(W=(X-Y_+)/\sqrt\eta\), which equals \((Y_--Y_+)/(2\sqrt\eta)\), with conditional mean \(\bar w_y=\mathbb E[W\mid Y_+=y]=(m_y-y)/(2\sqrt\eta)\); there \(a_y^\top(Y_--m_y)=2\sqrt\eta\,a_y^\top(W-\bar w_y)\) and \(\varepsilon_y(Y_-)=e_y(W)\). The letter \(\varepsilon_y\) is used here for the error that the source calls \(e_y\); the source uses \(\varepsilon_y\) for a covariance vector in the proof of (C.18). The condition \(\beta\eta\le1\) is the range \(\eta\in(0,1/\beta]\) in which Section 2.2 of the source introduces the scale; the first part of Lemma C.6 does not repeat it.

The conditional law of \(Y_-\) satisfies the Poincaré inequality with constant \(4\eta\). The source applies the same inequality in the coordinate \(W\), where the constant is at most \(1\), to \(e_y\) after differentiating. Lean applies it to smooth approximations of \(w\) minus a linear function and passes to a subsequence that converges in \(L^2\) of the conditional law for almost every \(y\). The energy estimate (C.18) is a separate entry. [Original lemma](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem6)

Run `lake build Tests.ProximalBPSConditionalAffineApproximation`. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ConditionalAffineApproximation.lean) · [Tests](../../../Tests/ProximalBPSConditionalAffineApproximation.lean)
