# Proposition C.2 · Weighted half-turn estimate for affine functions

Fan Chen, Sinho Chewi, Jianfeng Lu and Matthew S. Zhang prove that their ideal half-turn nearly reverses a centered affine observable. These Lean files replay the conditional and global estimates from the proof of Proposition C.2 in *Accelerated High-Accuracy Sampling from a Warm Start via the Proximal Bouncy Particle Sampler*. [Paper, Appendix C.2](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem2)

## Statement

The potential is twice continuously differentiable with Hessian between $\alpha I$ and $\beta I$, where $0<\alpha\le\beta$. The step is positive and $\beta\eta\le1/2$. At observation $y$, let $q_y$ be the conditional law of $(X-y)/\sqrt\eta$, with mean $\bar w_y$ and covariance $\Sigma_y$. For each direction $a$, let $\ell_{a,y}(w)=\langle a,w-\bar w_y\rangle$. The actual returned-position kernel $H_y$ satisfies

$$
\|(I+H_y)\ell_{a,y}\|_{L^2(q_y)}^2
\le 88\,\beta\eta\,a^\top(I-\Sigma_y)a .
$$

A measurable direction $a_y$ may vary with the observation. If $d(y)=a_y^\top(I-\Sigma_y)a_y$ has finite integral under the observation marginal, the corresponding observable $L$ lies in joint $L^2$ and its conditional mean is zero. For the true microscopic block $D=(I-\Pi_Y)H(I-\Pi_Y)$, the global estimate is

$$
\|L+D L\|^2\le 88\,\beta\eta\int d(y)\,\pi_\eta^Y(dy).
$$

The source states a universal constant. The Lean proof obtains 88. The local replay targets are [the conditional estimate](ConditionalAffineHalfTurn.lean) and [the global estimate](GlobalAffineHalfTurn.lean).

## Proof

1. Write $g_y(w)=\sqrt\eta\,\nabla V(y+\sqrt\eta\,w)$. At fixed position $w$ and reference $r$, the momentum variance of the C.3 forcing is $5\langle a,g_y(w)-g_y(r)\rangle^2$. Equal gradients make the bounce term vanish and leave the drift. Averaging over independent draws $w,r$ gives ten copies of the directional gradient variance. The squared conditional mean contributes one more. Fubini applies to the integrable squared forcing. Lemma C.4 bounds its expectation by $22\beta\eta\,a^\top(I-\Sigma_y)a$. [Forcing moment](AffineForcingSecondMoment.lean)
2. At a fixed reference, integrate the sine-weighted C.3 identity over one half-turn. The phase semigroup contracts and the sine integrates to two, giving a factor of four after squaring. The normalization isometry identifies the result with the squared physical path expectation. [Fixed-reference bound](FixedReferenceHalfTurn.lean) · [Physical coordinates](PhysicalAffinePhaseBound.lean)
3. Apply Jensen to the reference and momentum in the actual returned-position kernel. Its paths and the C.3 phase paths agree on each covered arc. Invariance makes the unbounded affine path observation square integrable. Integrating this inequality and using the preceding estimates gives the factor $4\cdot22=88$. [Pathwise Jensen inequality](ReferenceJensen.lean)
4. The lower bound $I-\Sigma_y\succeq\alpha\eta(1+\alpha\eta)^{-1}I$ gives joint square integrability under the assumed weighted integral. Disintegration gives conditional mean zero. On this centered subspace the actual block acts by the same kernel used in the conditional bound. Integrate that bound at $a=a_y$. [Covariance lower bound](AffineCovarianceDefect.lean) · [Joint membership](GlobalAffineMembership.lean) · [Kernel identity](MicroscopicReferenceKernel.lean)

## Replay

From the root of a full checkout of this revision, run `bash proof-attempts/pbps/affine-half-turn/replay.sh`. It builds the required production imports with the pinned toolchain and compiles every proof and regression into a fresh temporary directory.

The forcing regression uses a shifted Gaussian fibre with joint second moment $11/20$. The half-turn regression exercises the endpoint $\beta\eta=1/2$ and an observation-dependent direction. [Forcing test](ForcingRegression.lean) · [Half-turn test](HalfTurnRegression.lean)

The source comparison identifies the kernels and assumptions used for each inequality. A separate reader reconstructed the two conclusions from the declarations. [Comparison with the paper](review/proposition-comparison.txt) · [Independent reconstruction](review/proposition-reconstruction.txt)

These files are a proof checkpoint for the existing production work. The paper's publication status is tracked through [PR #452](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/pull/452).
