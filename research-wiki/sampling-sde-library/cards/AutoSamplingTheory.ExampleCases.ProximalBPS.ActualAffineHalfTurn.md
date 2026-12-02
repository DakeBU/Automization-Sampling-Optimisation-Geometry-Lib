# Weighted half-turn estimate for affine functions in PBPS

Let \(q_y\) be the law of \(W=(X-y)/\sqrt\eta\) conditional on \(Y=y\), with mean \(\bar w_y\) and covariance \(\Sigma_y\), and let \(\mathsf H\) be the returned-position kernel of the ideal conditional half-turn process, Algorithm 1 of Section 3.2. For \(\beta\eta\le1/2\) and \(\ell_{a,y}(w)=\langle a,w-\bar w_y\rangle\), Proposition C.2 gives
\[
\|(I+\mathsf H_y)\ell_{a,y}\|_{L^2(q_y)}^2\le 88\,\beta\eta\,a^\top(I-\Sigma_y)a .
\]
For a measurable field \(y\mapsto a_y\) with \(\int a_y^\top(I-\Sigma_y)a_y\,\pi_\eta^Y(dy)<\infty\), the observable \(\ell(x,y)=\ell_{a_y,y}((x-y)/\sqrt\eta)\) is square integrable with vanishing conditional mean, and the microscopic block \(\mathsf D=(I-\Pi_Y)\mathsf A(I-\Pi_Y)\) satisfies
\[
\|\ell+\mathsf D\ell\|^2\le 88\,\beta\eta\int a_y^\top(I-\Sigma_y)a_y\,\pi_\eta^Y(dy).
\]
The source states a universal constant; Lean obtains 88. The proof of Proposition C.5 uses the global estimate. Through Proposition B.2 and Lemma B.4 it enters Theorem 3.5. [Original proposition](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem2)

Run `lake build Tests.ProximalBPSActualAffineHalfTurn`. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffineHalfTurn.lean) · [Tests](../../../Tests/ProximalBPSActualAffineHalfTurn.lean)
