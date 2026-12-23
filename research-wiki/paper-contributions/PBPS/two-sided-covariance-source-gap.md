# Regularity in PBPS Lemma D.3

Lemma D.3 bounds the covariance of the normalized law with density proportional to $e^{-W}$ between $L^{-1}I$ and $m^{-1}I$. The proof in Lean requires $W\in C^2$. Equation (D.8) states the pointwise bounds $mI\preceq D^2W\preceq LI$ in the strong log-concavity setting of Appendix D.2. Independent review verified the compiled theorem on its $C^2$ domain. The conditional potential in Proposition 2.1 belongs to this domain by (1.1) and (2.9). [Original lemma](https://arxiv.org/html/2609.06905v1#A4.Thmtheorem3) · [Target assumptions](https://arxiv.org/html/2609.06905v1#S1.E1) · [Conditional potential](https://arxiv.org/html/2609.06905v1#S2.E9) · [Independent review receipt](../../../runs/semantic-roundtrip/ASTIS-REVIEW-result-20261223-two-sided-covariance.json)

## A bounded, discontinuous Hessian

Choose a smooth compactly supported function $\chi$ on $\mathbb R$ equal to 1 near zero. Set $p(0)=0$ and $p(x)=\chi(x)x^4\sin(1/x)$ for $x\ne0$. Near zero, for $x\ne0$,

$$
p'(x)=4x^3\sin(1/x)-x^2\cos(1/x),\qquad
p''(x)=12x^2\sin(1/x)-6x\cos(1/x)-\sin(1/x).
$$

The difference quotients at zero give $p'(0)=p''(0)=0$. Along $x_n=(\pi/2+2\pi n)^{-1}$ and $y_n=(3\pi/2+2\pi n)^{-1}$, the second derivative tends to $-1$ and $1$, respectively. It is bounded near zero by the displayed formula and bounded away from zero by smoothness and compact support. Taking $B=\sup_x |p''(x)|$ and $W(x)=x^2+p(x)/(1+B)$ gives

$$
1<2-\frac{B}{1+B}\le W''(x)\le 2+\frac{B}{1+B}<3.
$$

Thus $W$ is 1-strongly convex on $\mathbb R$ and satisfies (D.8) with $m=1,L=3$. Its second derivative is discontinuous at zero, which excludes it from the compiled declaration.

## Outstanding formal statement

For the literal standalone result, replace the premise `ContDiff ℝ 2 W` by `Differentiable ℝ W` and `Differentiable ℝ (fderiv ℝ W)`. Retain $m>0$, the two pointwise quadratic-form bounds on the Hessian, and the existing finite-dimensional real Borel inner product space. For the normalized Gibbs law $\nu$ with mean $a$, the open theorem must establish that $\nu$ is a probability measure, the position belongs to $L^2(\nu)$, and for every $v$,

$$
L^{-1}\|v\|^2\le\int\langle v,z-a\rangle^2\,d\nu(z)\le m^{-1}\|v\|^2.
$$

The same constants apply in every direction, including the zero vector. The compiled Gaussian regression attains both endpoints for $W(z)=c\|z\|^2/2$ with $c>0$. [Verified C² declaration](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/blob/ac34f332237cf6ce0f896c684aa1b3985e80dd20/AutoSamplingTheory/ExampleCases/ProximalBPS/TwoSidedCovariance.lean#L18-L61) · [Gaussian equality regression](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/blob/ac34f332237cf6ce0f896c684aa1b3985e80dd20/Tests/ProximalBPSTwoSidedCovariance.lean)
