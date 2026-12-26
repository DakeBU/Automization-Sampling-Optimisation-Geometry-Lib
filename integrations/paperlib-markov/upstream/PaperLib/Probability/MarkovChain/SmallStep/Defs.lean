module

public import Mathlib.Analysis.InnerProductSpace.LinearMap
public import Mathlib.Analysis.SpecialFunctions.Pow.Real
public import Mathlib.Probability.Kernel.Defs
public import TauCeti.Probability.Process.MarkovChain

import Mathlib.Analysis.Convex.Integral
import Mathlib.Analysis.Normed.Module.Convex
import Mathlib.MeasureTheory.Integral.Bochner.ContinuousLinearMap

/-!
# Small-Step Markov Processes: Rescaled Moments and Guarded Moment Bounds

This module develops the foundational definitions and estimates for small-step Markov chains
evolving in a subset $I$ of a separable real Hilbert space $E$:

1. **Rescaled increments and rank-one operators** (`ProbabilityTheory.smallStepIncrement`,
   `ProbabilityTheory.rankOneOp`): the rescaled step $H_\theta(x, y) = \theta^{-1}(y - x)$, the
   rank-one continuous linear operator $u \otimes u : v \mapsto \langle u, v \rangle u$, its
   operator norm $\|u \otimes u\| = \|u\|^2$, and its local Lipschitz continuity.
2. **Conditional moments and path moments** (`ProbabilityTheory.smallStepDrift`,
   `ProbabilityTheory.smallStepSecondMoment`, `ProbabilityTheory.smallStepCov`,
   `ProbabilityTheory.smallStepThirdMoment`, `ProbabilityTheory.smallStepMean`,
   `ProbabilityTheory.smallStepVar`): the rescaled drift $w(x, \theta)$, second-moment operator
   $S(x, \theta)$, covariance operator $s(x, \theta) = S(x, \theta) - w(x, \theta) \otimes
   w(x, \theta)$, third absolute moment $r(x, \theta)$, chain mean $\mu_n(x)$, and scalar
   variance $\omega_n(x)$.
3. **Guarded moment bounds and centered decompositions**
   (`ProbabilityTheory.norm_smallStepDrift_le`,
   `ProbabilityTheory.integral_norm_sq_le_of_thirdMoment_le`,
   `ProbabilityTheory.norm_smallStepCov_le`,
   `ProbabilityTheory.smallStepCov_eq_integral_sub`,
   `ProbabilityTheory.add_smul_smallStepDrift_mem`,
   `ProbabilityTheory.smallStepVar_le_integral_norm_sub_sq`,
   `ProbabilityTheory.integral_const_add_smallStepIncrement_sub_drift_sq`): $L^1$ and $L^2$
   integrability and bounds from the third-moment bound $r(x, \theta) \le R$, Bochner-integral
   commutativity for centered rank-one covariances, convex-set invariance of the one-step Euler
   update, and Hilbert variance minimization and Pythagorean decompositions.

## Main declarations

* `ProbabilityTheory.smallStepIncrement`, `ProbabilityTheory.rankOneOp`: rescaled step and
  rank-one operator $u \otimes u$.
* `ProbabilityTheory.smallStepDrift`, `ProbabilityTheory.smallStepSecondMoment`,
  `ProbabilityTheory.smallStepCov`, `ProbabilityTheory.smallStepThirdMoment`: one-step rescaled
  conditional moments of a kernel.
* `ProbabilityTheory.smallStepMean`, `ProbabilityTheory.smallStepVar`: time-$n$ expectation and
  variance of a homogeneous Markov chain started at $x$.
* `ProbabilityTheory.norm_smallStepDrift_le`,
  `ProbabilityTheory.integral_norm_sq_le_of_thirdMoment_le`,
  `ProbabilityTheory.norm_smallStepCov_le`: first- and second-moment bounds controlled by $R^{1/3}$
  and $R^{2/3}$.
* `ProbabilityTheory.smallStepVar_le_integral_norm_sub_sq`,
  `ProbabilityTheory.integral_const_add_smallStepIncrement_sub_drift_sq`,
  `ProbabilityTheory.integral_norm_sub_smallStepDrift_sq_le`: centered variance minimization,
  Pythagorean second-moment decomposition, and centered second-moment bound.
-/

public section

noncomputable section

open Filter MeasureTheory Metric ProbabilityTheory Set Topology
open scoped ENNReal InnerProductSpace NNReal

namespace ProbabilityTheory

section Increment

variable {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]

/-- Rescaled increment $\theta^{-1} (y - x)$ of a step from $x$ to $y$ at step size $\theta$. -/
def smallStepIncrement (θ : ℝ) (x y : E) : E :=
  θ⁻¹ • (y - x)

/-- Function-level definitional formula for `smallStepIncrement θ x`. -/
theorem smallStepIncrement_def (θ : ℝ) (x : E) :
    smallStepIncrement (E := E) θ x = fun y ↦ θ⁻¹ • (y - x) := by
  rfl

/-- Pointwise evaluation formula for `smallStepIncrement θ x y`. -/
theorem smallStepIncrement_apply (θ : ℝ) (x y : E) :
    smallStepIncrement θ x y = θ⁻¹ • (y - x) := by
  rfl

/-- At $y = x$, the rescaled increment vanishes. -/
@[simp]
theorem smallStepIncrement_self (θ : ℝ) (x : E) : smallStepIncrement θ x x = 0 := by
  simp [smallStepIncrement]

/-- At zero step size $\theta = 0$, the totalized rescaled increment vanishes. -/
@[simp]
theorem smallStepIncrement_zero (x y : E) : smallStepIncrement 0 x y = 0 := by
  simp [smallStepIncrement]

/-- Scaling `smallStepIncrement θ x y` by nonzero $\theta$ recovers the raw displacement $y - x$. -/
@[simp]
theorem smul_smallStepIncrement {θ : ℝ} (hθ : θ ≠ 0) (x y : E) :
    θ • smallStepIncrement θ x y = y - x := by
  rw [smallStepIncrement_apply, smul_inv_smul₀ hθ]

/-- Adding $\theta$ times the rescaled increment to $x$ recovers $y$ when $\theta \neq 0$. -/
theorem add_smul_smallStepIncrement {θ : ℝ} (hθ : θ ≠ 0) (x y : E) :
    x + θ • smallStepIncrement θ x y = y := by
  rw [smul_smallStepIncrement hθ, add_sub_cancel]

/-- Norm of the rescaled increment in terms of $|\theta|^{-1}$ and $\|y - x\|$. -/
theorem norm_smallStepIncrement (θ : ℝ) (x y : E) :
    ‖smallStepIncrement θ x y‖ = |θ|⁻¹ * ‖y - x‖ := by
  rw [smallStepIncrement_apply, norm_smul, Real.norm_eq_abs, abs_inv]

/-- Displacement norm $\|y - x\|$ expressed as $\theta$ times the rescaled increment norm for
$\theta > 0$. -/
theorem norm_sub_eq_mul_norm_smallStepIncrement {θ : ℝ} (hθ : 0 < θ) (x y : E) :
    ‖y - x‖ = θ * ‖smallStepIncrement θ x y‖ := by
  rw [norm_smallStepIncrement, abs_of_pos hθ, mul_inv_cancel_left₀ hθ.ne']

/-- Continuity of $y \mapsto \theta^{-1}(y - x)$. -/
theorem continuous_smallStepIncrement (θ : ℝ) (x : E) :
    Continuous (smallStepIncrement θ x) := by
  change Continuous fun y : E ↦ θ⁻¹ • (y - x)
  fun_prop

/-- Borel measurability of $y \mapsto \theta^{-1}(y - x)$. -/
theorem measurable_smallStepIncrement [MeasurableSpace E] [BorelSpace E] (θ : ℝ) (x : E) :
    Measurable (smallStepIncrement θ x) :=
  (continuous_smallStepIncrement θ x).measurable

end Increment

section RankOne

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]

/-- Rank-one continuous linear operator $u \otimes u : v \mapsto \langle u, v \rangle u$. -/
def rankOneOp (u : E) : E →L[ℝ] E :=
  (innerSL ℝ u).smulRight u

/-- Definitional formula for `rankOneOp u`. -/
theorem rankOneOp_def (u : E) :
    rankOneOp u = (innerSL ℝ u).smulRight u := by
  rfl

/-- Evaluation of `rankOneOp u` on $v \in E$. -/
@[simp]
theorem rankOneOp_apply (u v : E) : rankOneOp u v = ⟪u, v⟫_ℝ • u := by
  rfl

/-- The rank-one operator attached to $0$ is the zero operator. -/
@[simp]
theorem rankOneOp_zero : rankOneOp (0 : E) = 0 := by
  ext v
  simp

/-- Invariance of `rankOneOp` under negation. -/
@[simp]
theorem rankOneOp_neg (u : E) : rankOneOp (-u) = rankOneOp u := by
  ext v
  simp

/-- Quadratic homogeneity $(c u) \otimes (c u) = c^2 (u \otimes u)$ of `rankOneOp`. -/
theorem rankOneOp_smul (c : ℝ) (u : E) : rankOneOp (c • u) = (c ^ 2) • rankOneOp u := by
  ext v
  simp only [rankOneOp_apply, smul_apply, inner_smul_left, RCLike.conj_to_real]
  rw [smul_smul, smul_smul]
  congr 1
  ring

/-- Operator norm identity $\|u \otimes u\| = \|u\|^2$. -/
@[simp]
theorem norm_rankOneOp (u : E) : ‖rankOneOp u‖ = ‖u‖ ^ 2 := by
  refine le_antisymm ?_ ?_
  · refine ContinuousLinearMap.opNorm_le_bound _ (sq_nonneg _) fun v ↦ ?_
    rw [rankOneOp_apply, norm_smul, Real.norm_eq_abs]
    calc
      |⟪u, v⟫_ℝ| * ‖u‖ ≤ (‖u‖ * ‖v‖) * ‖u‖ :=
        mul_le_mul_of_nonneg_right (abs_real_inner_le_norm u v) (norm_nonneg u)
      _ = ‖u‖ ^ 2 * ‖v‖ := by ring
  · by_cases hu : ‖u‖ = 0
    · simp [hu]
    · have hpos : 0 < ‖u‖ := lt_of_le_of_ne (norm_nonneg u) (Ne.symm hu)
      have h1 : ‖u‖ ^ 2 * ‖u‖ = ‖rankOneOp u u‖ := by
        rw [rankOneOp_apply, norm_smul, real_inner_self_eq_norm_sq,
          Real.norm_of_nonneg (sq_nonneg _)]
      have h2 : ‖rankOneOp u u‖ ≤ ‖rankOneOp u‖ * ‖u‖ := ContinuousLinearMap.le_opNorm _ _
      exact le_of_mul_le_mul_right (h1.trans_le h2) hpos

/-- Local Lipschitz operator-norm bound
$\|u \otimes u - v \otimes v\| \le (\|u\| + \|v\|)\|u - v\|$. -/
theorem norm_rankOneOp_sub_le (u v : E) :
    ‖rankOneOp u - rankOneOp v‖ ≤ (‖u‖ + ‖v‖) * ‖u - v‖ := by
  refine ContinuousLinearMap.opNorm_le_bound _ (by positivity) fun z ↦ ?_
  have hdiff : (rankOneOp u - rankOneOp v) z =
      ⟪u - v, z⟫_ℝ • u + ⟪v, z⟫_ℝ • (u - v) := by
    simp only [sub_apply, rankOneOp_apply, inner_sub_left, sub_smul, smul_sub]
    abel
  rw [hdiff]
  calc
    ‖⟪u - v, z⟫_ℝ • u + ⟪v, z⟫_ℝ • (u - v)‖
        ≤ ‖⟪u - v, z⟫_ℝ • u‖ + ‖⟪v, z⟫_ℝ • (u - v)‖ := norm_add_le _ _
    _ = |⟪u - v, z⟫_ℝ| * ‖u‖ + |⟪v, z⟫_ℝ| * ‖u - v‖ := by
        simp only [norm_smul, Real.norm_eq_abs]
    _ ≤ (‖u - v‖ * ‖z‖) * ‖u‖ + (‖v‖ * ‖z‖) * ‖u - v‖ := by
        gcongr
        · exact abs_real_inner_le_norm _ _
        · exact abs_real_inner_le_norm _ _
    _ = (‖u‖ + ‖v‖) * ‖u - v‖ * ‖z‖ := by ring

/-- Continuity of $u \mapsto u \otimes u$ into `E →L[ℝ] E`. -/
theorem continuous_rankOneOp : Continuous (rankOneOp (E := E)) := by
  rw [continuous_iff_continuousAt]
  intro u
  rw [Metric.continuousAt_iff]
  intro ε hε
  let M : ℝ := 2 * ‖u‖ + 1
  have hM : 0 < M := by positivity
  refine ⟨min 1 (ε / M), lt_min zero_lt_one (div_pos hε hM), fun v hv ↦ ?_⟩
  rw [dist_eq_norm] at hv ⊢
  have hv1 : ‖v - u‖ < 1 := hv.trans_le (min_le_left _ _)
  have hv2 : ‖v - u‖ < ε / M := hv.trans_le (min_le_right _ _)
  have hnorm_v : ‖v‖ ≤ ‖u‖ + 1 := by
    calc
      ‖v‖ = ‖u + (v - u)‖ := by abel_nf
      _ ≤ ‖u‖ + ‖v - u‖ := norm_add_le _ _
      _ ≤ ‖u‖ + 1 := by linarith
  calc
    ‖rankOneOp v - rankOneOp u‖ ≤ (‖v‖ + ‖u‖) * ‖v - u‖ := norm_rankOneOp_sub_le v u
    _ ≤ M * ‖v - u‖ := by
        refine mul_le_mul_of_nonneg_right ?_ (norm_nonneg _)
        dsimp [M]
        linarith
    _ < M * (ε / M) := mul_lt_mul_of_pos_left hv2 hM
    _ = ε := mul_div_cancel₀ ε hM.ne'

/-- Bilinear expansion of $(u - w) \otimes (u - w)$. -/
theorem rankOneOp_sub (u w : E) :
    rankOneOp (u - w) = rankOneOp u - (innerSL ℝ u).smulRight w -
      (innerSL ℝ w).smulRight u + rankOneOp w := by
  ext z
  simp only [add_apply, sub_apply, rankOneOp_apply, ContinuousLinearMap.smulRight_apply,
    coe_innerSL_apply, inner_sub_left, sub_smul, smul_sub]
  abel

end RankOne

section Moments

variable {E : Type*} [NormedAddCommGroup E] [MeasurableSpace E]

/-- Rescaled drift $w(x, \theta) = \int \theta^{-1}(y - x)\,\kappa(x, dy)$ of a transition kernel
$\kappa$ at step size $\theta$. -/
def smallStepDrift [NormedSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) : E :=
  ∫ y, smallStepIncrement θ x y ∂(κ x)

/-- Definitional integral formula for `smallStepDrift κ θ x`. -/
theorem smallStepDrift_def [NormedSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) :
    smallStepDrift κ θ x = ∫ y, smallStepIncrement θ x y ∂(κ x) := by
  rfl

/-- Rescaled second-moment operator $S(x, \theta) = \int H_\theta(x, y) \otimes H_\theta(x, y)\,
\kappa(x, dy)$. -/
def smallStepSecondMoment [InnerProductSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) :
    E →L[ℝ] E :=
  ∫ y, rankOneOp (smallStepIncrement θ x y) ∂(κ x)

/-- Definitional integral formula for `smallStepSecondMoment κ θ x`. -/
theorem smallStepSecondMoment_def [InnerProductSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) :
    smallStepSecondMoment κ θ x = ∫ y, rankOneOp (smallStepIncrement θ x y) ∂(κ x) := by
  rfl

/-- Rescaled covariance operator $s(x, \theta) = S(x, \theta) - w(x, \theta) \otimes w(x, \theta)$
of a transition kernel $\kappa$. -/
def smallStepCov [InnerProductSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) : E →L[ℝ] E :=
  smallStepSecondMoment κ θ x - rankOneOp (smallStepDrift κ θ x)

/-- Definitional formula for `smallStepCov κ θ x`. -/
theorem smallStepCov_def [InnerProductSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) :
    smallStepCov κ θ x = smallStepSecondMoment κ θ x - rankOneOp (smallStepDrift κ θ x) := by
  rfl

/-- Rescaled third absolute moment $r(x, \theta) = \int \|H_\theta(x, y)\|^3\,\kappa(x, dy)$. -/
def smallStepThirdMoment [NormedSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) : ℝ :=
  ∫ y, ‖smallStepIncrement θ x y‖ ^ 3 ∂(κ x)

/-- Definitional integral formula for `smallStepThirdMoment κ θ x`. -/
theorem smallStepThirdMoment_def [NormedSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) :
    smallStepThirdMoment κ θ x = ∫ y, ‖smallStepIncrement θ x y‖ ^ 3 ∂(κ x) := by
  rfl

/-- Nonnegativity of the rescaled third absolute moment `smallStepThirdMoment κ θ x`. -/
theorem smallStepThirdMoment_nonneg [NormedSpace ℝ E] (κ : Kernel E E) (θ : ℝ) (x : E) :
    0 ≤ smallStepThirdMoment κ θ x := by
  rw [smallStepThirdMoment_def]
  exact integral_nonneg fun _ ↦ pow_nonneg (norm_nonneg _) 3

/-- Expected state $\mu_n(x) = \mathbb{E}_x[X_n]$ of the homogeneous Markov chain started at
$x$. -/
def smallStepMean [NormedSpace ℝ E] (κ : Kernel E E) [IsMarkovKernel κ] (n : ℕ) (x : E) : E :=
  ∫ ω, ω n ∂(TauCeti.Probability.markovChainLaw (Measure.dirac x) κ)

/-- Definitional integral formula for `smallStepMean κ n x`. -/
theorem smallStepMean_def [NormedSpace ℝ E] (κ : Kernel E E) [IsMarkovKernel κ] (n : ℕ) (x : E) :
    smallStepMean κ n x =
      ∫ ω, ω n ∂(TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) := by
  rfl

/-- Scalar variance $\omega_n(x) = \mathbb{E}_x[\|X_n - \mu_n(x)\|^2]$ of the homogeneous Markov
chain started at $x$. -/
def smallStepVar [NormedSpace ℝ E] (κ : Kernel E E) [IsMarkovKernel κ] (n : ℕ) (x : E) : ℝ :=
  ∫ ω, ‖ω n - smallStepMean κ n x‖ ^ 2 ∂(TauCeti.Probability.markovChainLaw (Measure.dirac x) κ)

/-- Definitional integral formula for `smallStepVar κ n x`. -/
theorem smallStepVar_def [NormedSpace ℝ E] (κ : Kernel E E) [IsMarkovKernel κ] (n : ℕ) (x : E) :
    smallStepVar κ n x =
      ∫ ω, ‖ω n - smallStepMean κ n x‖ ^ 2
        ∂(TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) := by
  rfl

/-- Nonnegativity of the scalar chain variance `smallStepVar κ n x`. -/
theorem smallStepVar_nonneg [NormedSpace ℝ E] (κ : Kernel E E) [IsMarkovKernel κ] (n : ℕ) (x : E) :
    0 ≤ smallStepVar κ n x := by
  rw [smallStepVar_def]
  exact integral_nonneg fun _ ↦ sq_nonneg _

/-- At time $0$, the expected chain state started at $x$ equals $x$. -/
@[simp]
theorem smallStepMean_zero [NormedSpace ℝ E] [CompleteSpace E] [BorelSpace E]
    (κ : Kernel E E) [IsMarkovKernel κ] (x : E) :
    smallStepMean κ 0 x = x := by
  rw [smallStepMean_def]
  have hev : (fun ω : ℕ → E ↦ ω 0) =ᵐ[TauCeti.Probability.markovChainLaw (Measure.dirac x) κ]
      fun _ ↦ x :=
    TauCeti.Probability.markovChainLaw_dirac_ae_apply_zero κ x
  rw [integral_congr_ae hev, integral_const]
  simp [measureReal_def]

/-- At time $0$, the scalar variance of the chain started deterministically at $x$ is $0$. -/
@[simp]
theorem smallStepVar_zero [NormedSpace ℝ E] [CompleteSpace E] [BorelSpace E]
    (κ : Kernel E E) [IsMarkovKernel κ] (x : E) :
    smallStepVar κ 0 x = 0 := by
  rw [smallStepVar_def, smallStepMean_zero]
  have hev : (fun ω : ℕ → E ↦ ‖ω 0 - x‖ ^ 2)
      =ᵐ[TauCeti.Probability.markovChainLaw (Measure.dirac x) κ] fun _ ↦ (0 : ℝ) := by
    filter_upwards [TauCeti.Probability.markovChainLaw_dirac_ae_apply_zero κ x] with ω hω
    simp [hω]
  simp [integral_congr_ae hev]

end Moments

section MomentBounds

private theorem norm_le_one_add_cube (t : ℝ) (ht : 0 ≤ t) : t ≤ 1 + t ^ 3 := by
  rcases le_or_gt t 1 with h | h
  · linarith [pow_nonneg ht 3]
  · nlinarith [sq_nonneg t]

private theorem norm_sq_le_one_add_cube (t : ℝ) (ht : 0 ≤ t) : t ^ 2 ≤ 1 + t ^ 3 := by
  rcases le_or_gt t 1 with h | h
  · have : t ^ 2 ≤ 1 := by nlinarith
    linarith [pow_nonneg ht 3]
  · nlinarith [sq_nonneg t]

private theorem three_mul_sq_mul_le_cube (a t : ℝ) (ha : 0 ≤ a) (ht : 0 ≤ t) :
    3 * a ^ 2 * t ≤ t ^ 3 + 2 * a ^ 3 := by
  have h : 0 ≤ (t - a) ^ 2 * (t + 2 * a) := mul_nonneg (sq_nonneg _) (by linarith)
  linarith

private theorem three_mul_mul_sq_le_cube (a t : ℝ) (ha : 0 ≤ a) (ht : 0 ≤ t) :
    3 * a * t ^ 2 ≤ 2 * t ^ 3 + a ^ 3 := by
  have h : 0 ≤ (t - a) ^ 2 * (2 * t + a) := mul_nonneg (sq_nonneg _) (by linarith)
  linarith

section Integrability

variable {E : Type*} [NormedAddCommGroup E] [MeasurableSpace E] [BorelSpace E]

/-- Bochner integrability of `smallStepIncrement θ x` under a finite measure with integrable third
norm moment. -/
theorem integrable_smallStepIncrement [NormedSpace ℝ E] [SecondCountableTopology E]
    {κ : Kernel E E} {θ : ℝ} {x : E} [IsFiniteMeasure (κ x)]
    (h3 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x)) :
    Integrable (smallStepIncrement θ x) (κ x) := by
  refine ((integrable_const (1 : ℝ)).add h3).mono'
    (measurable_smallStepIncrement θ x).aestronglyMeasurable ?_
  exact ae_of_all _ fun y ↦ norm_le_one_add_cube _ (norm_nonneg _)

/-- Integrability of `y ↦ ‖smallStepIncrement θ x y‖ ^ 2` under a finite measure with integrable
third norm moment. -/
theorem integrable_norm_sq_smallStepIncrement [NormedSpace ℝ E]
    {κ : Kernel E E} {θ : ℝ} {x : E} [IsFiniteMeasure (κ x)]
    (h3 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x)) :
    Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 2) (κ x) := by
  refine ((integrable_const (1 : ℝ)).add h3).mono' ?_ ?_
  · exact ((measurable_smallStepIncrement θ x).norm.pow_const 2).aestronglyMeasurable
  · exact ae_of_all _ fun y ↦ by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact norm_sq_le_one_add_cube _ (norm_nonneg _)

/-- Bochner integrability of `y ↦ rankOneOp (smallStepIncrement θ x y)` from second-moment
integrability. -/
theorem integrable_rankOneOp_smallStepIncrement [InnerProductSpace ℝ E]
    [SecondCountableTopology E] {κ : Kernel E E} {θ : ℝ} {x : E}
    (h2 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 2) (κ x)) :
    Integrable (fun y ↦ rankOneOp (smallStepIncrement θ x y)) (κ x) := by
  have hm : AEStronglyMeasurable (fun y ↦ rankOneOp (smallStepIncrement θ x y)) (κ x) :=
    continuous_rankOneOp.comp_aestronglyMeasurable
      (measurable_smallStepIncrement θ x).aestronglyMeasurable
  refine h2.mono' hm (ae_of_all _ fun y ↦ ?_)
  rw [norm_rankOneOp]

end Integrability

/-- Drift norm bound $\|a_\theta(x)\| \le R^{1/3}$ from a third-moment bound $c_\theta(x) \le R$. -/
theorem norm_smallStepDrift_le {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E]
    {κ : Kernel E E} [IsMarkovKernel κ] {θ : ℝ} {x : E} {R : ℝ}
    (h3 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x))
    (hR : smallStepThirdMoment κ θ x ≤ R) :
    ‖smallStepDrift κ θ x‖ ≤ R ^ (1 / 3 : ℝ) := by
  have hR0 : 0 ≤ R := (smallStepThirdMoment_nonneg κ θ x).trans hR
  have h1 : Integrable (smallStepIncrement θ x) (κ x) := integrable_smallStepIncrement h3
  by_cases hRz : R = 0
  · subst hRz
    have hz : (∫ y, ‖smallStepIncrement θ x y‖ ^ 3 ∂(κ x)) = 0 :=
      le_antisymm (by simpa [smallStepThirdMoment_def] using hR)
        (integral_nonneg fun _ ↦ pow_nonneg (norm_nonneg _) 3)
    have hae : ∀ᵐ y ∂(κ x), ‖smallStepIncrement θ x y‖ ^ 3 = 0 :=
      (integral_eq_zero_iff_of_nonneg (fun _ ↦ pow_nonneg (norm_nonneg _) 3) h3).1 hz
    have hae0 : ∀ᵐ y ∂(κ x), smallStepIncrement θ x y = 0 := by
      filter_upwards [hae] with y hy
      exact norm_eq_zero.1 ((pow_eq_zero_iff (by norm_num)).1 hy)
    rw [smallStepDrift_def, integral_congr_ae hae0, integral_zero, norm_zero]
    simp
  · have hRpos : 0 < R := lt_of_le_of_ne hR0 (Ne.symm hRz)
    set a : ℝ := R ^ (1 / 3 : ℝ)
    have ha : 0 < a := Real.rpow_pos_of_pos hRpos _
    have ha3 : a ^ 3 = R := by
      dsimp [a]
      rw [← Real.rpow_natCast, ← Real.rpow_mul hR0]
      norm_num
    have hpt : ∀ y, 3 * a ^ 2 * ‖smallStepIncrement θ x y‖ ≤
        ‖smallStepIncrement θ x y‖ ^ 3 + 2 * a ^ 3 :=
      fun y ↦ three_mul_sq_mul_le_cube a _ ha.le (norm_nonneg _)
    have hint : ∫ y, (3 * a ^ 2 * ‖smallStepIncrement θ x y‖) ∂(κ x) ≤
        ∫ y, (‖smallStepIncrement θ x y‖ ^ 3 + 2 * a ^ 3) ∂(κ x) :=
      integral_mono (h1.norm.const_mul _) (h3.add (integrable_const _)) hpt
    rw [integral_const_mul, integral_add h3 (integrable_const _), integral_const] at hint
    simp only [measureReal_def, measure_univ, ENNReal.toReal_one, one_smul,
      ← smallStepThirdMoment_def] at hint
    have hint2 : 3 * a ^ 2 * ∫ y, ‖smallStepIncrement θ x y‖ ∂(κ x) ≤ 3 * a ^ 3 := by
      linarith [hR, ha3]
    have hnorm : ∫ y, ‖smallStepIncrement θ x y‖ ∂(κ x) ≤ a := by nlinarith [sq_pos_of_pos ha]
    exact (norm_integral_le_integral_norm _).trans hnorm

/-- Second-moment integral bound $\int \|\Delta_\theta(x, y)\|^2\,\kappa(x, dy) \le R^{2/3}$ from
a third-moment bound $c_\theta(x) \le R$. -/
theorem integral_norm_sq_le_of_thirdMoment_le {E : Type*} [NormedAddCommGroup E]
    [NormedSpace ℝ E] [MeasurableSpace E] [BorelSpace E]
    {κ : Kernel E E} [IsMarkovKernel κ] {θ : ℝ} {x : E} {R : ℝ}
    (h3 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x))
    (hR : smallStepThirdMoment κ θ x ≤ R) :
    ∫ y, ‖smallStepIncrement θ x y‖ ^ 2 ∂(κ x) ≤ R ^ (2 / 3 : ℝ) := by
  have hR0 : 0 ≤ R := (smallStepThirdMoment_nonneg κ θ x).trans hR
  have h2 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 2) (κ x) :=
    integrable_norm_sq_smallStepIncrement h3
  by_cases hRz : R = 0
  · subst hRz
    have hz : (∫ y, ‖smallStepIncrement θ x y‖ ^ 3 ∂(κ x)) = 0 :=
      le_antisymm (by simpa [smallStepThirdMoment_def] using hR)
        (integral_nonneg fun _ ↦ pow_nonneg (norm_nonneg _) 3)
    have hae : ∀ᵐ y ∂(κ x), ‖smallStepIncrement θ x y‖ ^ 3 = 0 :=
      (integral_eq_zero_iff_of_nonneg (fun _ ↦ pow_nonneg (norm_nonneg _) 3) h3).1 hz
    have hae2 : ∀ᵐ y ∂(κ x), ‖smallStepIncrement θ x y‖ ^ 2 = 0 := by
      filter_upwards [hae] with y hy
      simp [(pow_eq_zero_iff (by norm_num)).1 hy]
    rw [integral_congr_ae hae2, integral_zero]
    simp
  · have hRpos : 0 < R := lt_of_le_of_ne hR0 (Ne.symm hRz)
    set a : ℝ := R ^ (1 / 3 : ℝ)
    have ha : 0 < a := Real.rpow_pos_of_pos hRpos _
    have ha3 : a ^ 3 = R := by
      dsimp [a]
      rw [← Real.rpow_natCast, ← Real.rpow_mul hR0]
      norm_num
    have ha2 : a ^ 2 = R ^ (2 / 3 : ℝ) := by
      dsimp [a]
      rw [← Real.rpow_natCast, ← Real.rpow_mul hR0]
      norm_num
    have hpt : ∀ y, 3 * a * ‖smallStepIncrement θ x y‖ ^ 2 ≤
        2 * ‖smallStepIncrement θ x y‖ ^ 3 + a ^ 3 :=
      fun y ↦ three_mul_mul_sq_le_cube a _ ha.le (norm_nonneg _)
    have hint : ∫ y, (3 * a * ‖smallStepIncrement θ x y‖ ^ 2) ∂(κ x) ≤
        ∫ y, (2 * ‖smallStepIncrement θ x y‖ ^ 3 + a ^ 3) ∂(κ x) :=
      integral_mono (h2.const_mul _) ((h3.const_mul 2).add (integrable_const _)) hpt
    rw [integral_const_mul, integral_add (h3.const_mul 2) (integrable_const _), integral_const_mul,
      integral_const] at hint
    simp only [measureReal_def, measure_univ, ENNReal.toReal_one, one_smul,
      ← smallStepThirdMoment_def] at hint
    have hint2 : 3 * a * ∫ y, ‖smallStepIncrement θ x y‖ ^ 2 ∂(κ x) ≤ 3 * a * a ^ 2 := by
      linarith [hR, ha3]
    rw [← ha2]
    nlinarith

/-- Operator-norm bound $\|S_\theta(x)\| \le R^{2/3}$ on the rescaled second-moment operator from
$c_\theta(x) \le R$. -/
theorem norm_smallStepSecondMoment_le {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [MeasurableSpace E] [BorelSpace E]
    {κ : Kernel E E} [IsMarkovKernel κ] {θ : ℝ} {x : E} {R : ℝ}
    (h3 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x))
    (hR : smallStepThirdMoment κ θ x ≤ R) :
    ‖smallStepSecondMoment κ θ x‖ ≤ R ^ (2 / 3 : ℝ) := by
  rw [smallStepSecondMoment_def]
  calc
    ‖∫ y, rankOneOp (smallStepIncrement θ x y) ∂(κ x)‖
        ≤ ∫ y, ‖rankOneOp (smallStepIncrement θ x y)‖ ∂(κ x) :=
      norm_integral_le_integral_norm _
    _ = ∫ y, ‖smallStepIncrement θ x y‖ ^ 2 ∂(κ x) := by simp_rw [norm_rankOneOp]
    _ ≤ R ^ (2 / 3 : ℝ) := integral_norm_sq_le_of_thirdMoment_le h3 hR

/-- Operator-norm bound $\|b_\theta(x)\| \le 2 R^{2/3}$ on the rescaled covariance operator from
$c_\theta(x) \le R$. -/
theorem norm_smallStepCov_le {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E]
    {κ : Kernel E E} [IsMarkovKernel κ] {θ : ℝ} {x : E} {R : ℝ}
    (h3 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x))
    (hR : smallStepThirdMoment κ θ x ≤ R) :
    ‖smallStepCov κ θ x‖ ≤ 2 * R ^ (2 / 3 : ℝ) := by
  have hR0 : 0 ≤ R := (smallStepThirdMoment_nonneg κ θ x).trans hR
  have hS := norm_smallStepSecondMoment_le h3 hR
  have hw := norm_smallStepDrift_le h3 hR
  have hw2 : ‖rankOneOp (smallStepDrift κ θ x)‖ ≤ R ^ (2 / 3 : ℝ) := by
    rw [norm_rankOneOp]
    have hrw : (R ^ (1 / 3 : ℝ)) ^ 2 = R ^ (2 / 3 : ℝ) := by
      rw [← Real.rpow_natCast, ← Real.rpow_mul hR0]
      norm_num
    rw [← hrw]
    exact pow_le_pow_left₀ (norm_nonneg _) hw 2
  rw [smallStepCov_def]
  calc
    ‖smallStepSecondMoment κ θ x - rankOneOp (smallStepDrift κ θ x)‖
        ≤ ‖smallStepSecondMoment κ θ x‖ + ‖rankOneOp (smallStepDrift κ θ x)‖ :=
      norm_sub_le _ _
    _ ≤ R ^ (2 / 3 : ℝ) + R ^ (2 / 3 : ℝ) := add_le_add hS hw2
    _ = 2 * R ^ (2 / 3 : ℝ) := by ring

private noncomputable def rankOneLeft {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (w : E) : E →L[ℝ] (E →L[ℝ] E) :=
  ((ContinuousLinearMap.smulRightL ℝ E E).flip w).comp (innerSL ℝ)

private theorem rankOneLeft_apply {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (w u : E) : rankOneLeft w u = (innerSL ℝ u).smulRight w := by
  rfl

private noncomputable def rankOneRight {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (w : E) : E →L[ℝ] (E →L[ℝ] E) :=
  (ContinuousLinearMap.smulRightL ℝ E E) (innerSL ℝ w)

private theorem rankOneRight_apply {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (w u : E) : rankOneRight w u = (innerSL ℝ w).smulRight u := by
  rfl

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]
  [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E]

/-- Centered integral formula
$b_\theta(x) = \int (\Delta_\theta(x, y) - a_\theta(x)) \otimes (\Delta_\theta(x, y) -
a_\theta(x))\,\kappa(x, dy)$ for `smallStepCov`. -/
theorem smallStepCov_eq_integral_sub {κ : Kernel E E} [IsMarkovKernel κ] {θ : ℝ} {x : E}
    (h2 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 2) (κ x)) :
    ∫ y, rankOneOp (smallStepIncrement θ x y - smallStepDrift κ θ x) ∂(κ x) =
      smallStepCov κ θ x := by
  have hm : AEStronglyMeasurable (smallStepIncrement θ x) (κ x) :=
    (measurable_smallStepIncrement θ x).aestronglyMeasurable
  have h1 : Integrable (smallStepIncrement θ x) (κ x) := by
    refine ((integrable_const (1 : ℝ)).add h2).mono' hm (ae_of_all _ fun y ↦ ?_)
    simp only [Pi.add_apply]
    rcases le_or_gt ‖smallStepIncrement θ x y‖ 1 with h | h
    · linarith [sq_nonneg ‖smallStepIncrement θ x y‖]
    · nlinarith
  have hrank : Integrable (fun y ↦ rankOneOp (smallStepIncrement θ x y)) (κ x) :=
    integrable_rankOneOp_smallStepIncrement h2
  set w := smallStepDrift κ θ x
  have hL1 : Integrable (fun y ↦ rankOneLeft w (smallStepIncrement θ x y)) (κ x) :=
    (rankOneLeft w).integrable_comp h1
  have hL2 : Integrable (fun y ↦ rankOneRight w (smallStepIncrement θ x y)) (κ x) :=
    (rankOneRight w).integrable_comp h1
  have hsub : (fun y ↦ rankOneOp (smallStepIncrement θ x y - w)) =
      fun y ↦ ((rankOneOp (smallStepIncrement θ x y) -
        rankOneLeft w (smallStepIncrement θ x y)) -
        rankOneRight w (smallStepIncrement θ x y)) + rankOneOp w := by
    funext y
    exact rankOneOp_sub _ _
  have hint_add : ∫ y, (((rankOneOp (smallStepIncrement θ x y) -
      rankOneLeft w (smallStepIncrement θ x y)) -
      rankOneRight w (smallStepIncrement θ x y)) + rankOneOp w) ∂(κ x) =
      ∫ y, ((rankOneOp (smallStepIncrement θ x y) -
        rankOneLeft w (smallStepIncrement θ x y)) -
        rankOneRight w (smallStepIncrement θ x y)) ∂(κ x) + ∫ _, rankOneOp w ∂(κ x) :=
    integral_add ((hrank.sub hL1).sub hL2) (integrable_const _)
  have hint_sub2 : ∫ y, ((rankOneOp (smallStepIncrement θ x y) -
      rankOneLeft w (smallStepIncrement θ x y)) -
      rankOneRight w (smallStepIncrement θ x y)) ∂(κ x) =
      ∫ y, (rankOneOp (smallStepIncrement θ x y) -
        rankOneLeft w (smallStepIncrement θ x y)) ∂(κ x) -
        ∫ y, rankOneRight w (smallStepIncrement θ x y) ∂(κ x) :=
    integral_sub (hrank.sub hL1) hL2
  have hint_sub1 : ∫ y, (rankOneOp (smallStepIncrement θ x y) -
      rankOneLeft w (smallStepIncrement θ x y)) ∂(κ x) =
      ∫ y, rankOneOp (smallStepIncrement θ x y) ∂(κ x) -
        ∫ y, rankOneLeft w (smallStepIncrement θ x y) ∂(κ x) :=
    integral_sub hrank hL1
  rw [hsub, hint_add, hint_sub2, hint_sub1, (rankOneLeft w).integral_comp_comm h1,
    (rankOneRight w).integral_comp_comm h1, integral_const]
  simp only [measureReal_def, measure_univ, ENNReal.toReal_one, one_smul,
    ← smallStepDrift_def, ← smallStepSecondMoment_def, rankOneLeft_apply,
    rankOneRight_apply]
  rw [smallStepCov_def, rankOneOp_def]
  change smallStepSecondMoment κ θ x -
      ((innerSL ℝ) (smallStepDrift κ θ x)).smulRight (smallStepDrift κ θ x) -
      ((innerSL ℝ) (smallStepDrift κ θ x)).smulRight (smallStepDrift κ θ x) +
      ((innerSL ℝ) (smallStepDrift κ θ x)).smulRight (smallStepDrift κ θ x) =
    smallStepSecondMoment κ θ x -
      ((innerSL ℝ) (smallStepDrift κ θ x)).smulRight (smallStepDrift κ θ x)
  abel

omit [BorelSpace E] [SecondCountableTopology E] in
/-- Convex-set invariance of the one-step conditional expectation $x + \theta a_\theta(x)$ when
$\kappa(x, \cdot)$ is supported almost surely in a closed convex set $I$. -/
theorem add_smul_smallStepDrift_mem {I : Set E} (hI_closed : IsClosed I) (hI_conv : Convex ℝ I)
    {κ : Kernel E E} [IsMarkovKernel κ] {θ : ℝ} (hθ : θ ≠ 0) {x : E}
    (hsupp : ∀ᵐ y ∂(κ x), y ∈ I) (h1 : Integrable (smallStepIncrement θ x) (κ x)) :
    x + θ • smallStepDrift κ θ x ∈ I := by
  have hint_id : Integrable (fun y : E ↦ y) (κ x) := by
    have hconst : Integrable (fun _ : E ↦ x) (κ x) := integrable_const x
    have hsmul : Integrable (fun y ↦ θ • smallStepIncrement θ x y) (κ x) := h1.smul θ
    have heq : (fun y : E ↦ y) = fun y ↦ x + θ • smallStepIncrement θ x y := by
      funext y
      exact (add_smul_smallStepIncrement hθ x y).symm
    rw [heq]
    exact hconst.add hsmul
  have heq : x + θ • smallStepDrift κ θ x = ∫ y : E, y ∂(κ x) := by
    calc
      x + θ • smallStepDrift κ θ x
          = ∫ _ : E, x ∂(κ x) + ∫ y, θ • smallStepIncrement θ x y ∂(κ x) := by
            rw [smallStepDrift_def, integral_smul, integral_const]
            simp [measureReal_def]
      _ = ∫ y, (x + θ • smallStepIncrement θ x y) ∂(κ x) :=
            (integral_add (integrable_const x) (h1.smul θ)).symm
      _ = ∫ y : E, y ∂(κ x) := by
            refine integral_congr_ae (ae_of_all _ fun y ↦ ?_)
            exact add_smul_smallStepIncrement hθ x y
  rw [heq]
  exact hI_conv.integral_mem hI_closed hsupp hint_id

omit [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E] in
private theorem integral_norm_sub_integral_sq_le {α : Type*} [MeasurableSpace α] {μ : Measure α}
    [IsProbabilityMeasure μ] {Y : α → E} (hY : Integrable Y μ)
    (hY2 : Integrable (fun ω ↦ ‖Y ω‖ ^ 2) μ) (c : E) :
    ∫ ω, ‖Y ω - ∫ ω', Y ω' ∂μ‖ ^ 2 ∂μ ≤ ∫ ω, ‖Y ω - c‖ ^ 2 ∂μ := by
  set m := ∫ ω', Y ω' ∂μ
  have hYm2 : Integrable (fun ω ↦ ‖Y ω - m‖ ^ 2) μ := by
    refine ((hY2.const_mul 2).add (integrable_const (2 * ‖m‖ ^ 2))).mono' ?_ ?_
    · exact (continuous_norm.pow 2).comp_aestronglyMeasurable
        (hY.aestronglyMeasurable.sub aestronglyMeasurable_const)
    · refine ae_of_all _ fun ω ↦ ?_
      simp only [Pi.add_apply]
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have htri : ‖Y ω - m‖ ≤ ‖Y ω‖ + ‖m‖ := norm_sub_le _ _
      have hsq : ‖Y ω - m‖ ^ 2 ≤ (‖Y ω‖ + ‖m‖) ^ 2 := pow_le_pow_left₀ (norm_nonneg _) htri 2
      nlinarith [sq_nonneg (‖Y ω‖ - ‖m‖)]
  have hsub : Integrable (fun ω ↦ Y ω - m) μ := hY.sub (integrable_const m)
  have hinner : Integrable (fun ω ↦ ⟪Y ω - m, m - c⟫_ℝ) μ := by
    have heq : (fun ω ↦ ⟪Y ω - m, m - c⟫_ℝ) = fun ω ↦ (innerSL ℝ (m - c)) (Y ω - m) := by
      funext ω
      exact real_inner_comm _ _
    rw [heq]
    exact (innerSL ℝ (m - c)).integrable_comp hsub
  have hinner_eq : ∫ ω, ⟪Y ω - m, m - c⟫_ℝ ∂μ = 0 := by
    have h1 : (fun ω ↦ ⟪Y ω - m, m - c⟫_ℝ) =
        fun ω ↦ (innerSL ℝ (m - c)) (Y ω - m) := by
      funext ω
      exact real_inner_comm _ _
    have h0 : ∫ ω, (Y ω - m) ∂μ = 0 := by
      rw [integral_sub hY (integrable_const m), integral_const]
      simp [measureReal_def, m]
    rw [h1, (innerSL ℝ (m - c)).integral_comp_comm hsub, h0, map_zero]
  have hdecomp : (fun ω ↦ ‖Y ω - c‖ ^ 2) =
      fun ω ↦ (‖Y ω - m‖ ^ 2 + 2 * ⟪Y ω - m, m - c⟫_ℝ) + ‖m - c‖ ^ 2 := by
    funext ω
    have heq : Y ω - c = (Y ω - m) + (m - c) := by abel
    rw [heq, norm_add_sq_real]
  have hint_add : ∫ ω, ((‖Y ω - m‖ ^ 2 + 2 * ⟪Y ω - m, m - c⟫_ℝ) + ‖m - c‖ ^ 2) ∂μ =
      ∫ ω, (‖Y ω - m‖ ^ 2 + 2 * ⟪Y ω - m, m - c⟫_ℝ) ∂μ + ∫ _, ‖m - c‖ ^ 2 ∂μ :=
    integral_add (hYm2.add (hinner.const_mul 2)) (integrable_const _)
  rw [hdecomp, hint_add, integral_add hYm2 (hinner.const_mul 2), integral_const_mul, hinner_eq,
    mul_zero, add_zero, integral_const]
  simp only [measureReal_def, measure_univ, ENNReal.toReal_one, one_smul]
  exact le_add_of_nonneg_right (sq_nonneg _)

omit [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E] in
private theorem integral_const_add_centered_sq {α : Type*} [MeasurableSpace α] {μ : Measure α}
    [IsProbabilityMeasure μ] {Y : α → E} (hY : Integrable Y μ)
    (hY2 : Integrable (fun ω ↦ ‖Y ω‖ ^ 2) μ) (d : E) :
    ∫ ω, ‖d + (Y ω - ∫ ω', Y ω' ∂μ)‖ ^ 2 ∂μ =
      ‖d‖ ^ 2 + ∫ ω, ‖Y ω - ∫ ω', Y ω' ∂μ‖ ^ 2 ∂μ := by
  set m := ∫ ω', Y ω' ∂μ
  have hYm2 : Integrable (fun ω ↦ ‖Y ω - m‖ ^ 2) μ := by
    refine ((hY2.const_mul 2).add (integrable_const (2 * ‖m‖ ^ 2))).mono' ?_ ?_
    · exact (continuous_norm.pow 2).comp_aestronglyMeasurable
        (hY.aestronglyMeasurable.sub aestronglyMeasurable_const)
    · refine ae_of_all _ fun ω ↦ ?_
      simp only [Pi.add_apply]
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have htri : ‖Y ω - m‖ ≤ ‖Y ω‖ + ‖m‖ := norm_sub_le _ _
      have hsq : ‖Y ω - m‖ ^ 2 ≤ (‖Y ω‖ + ‖m‖) ^ 2 := pow_le_pow_left₀ (norm_nonneg _) htri 2
      nlinarith [sq_nonneg (‖Y ω‖ - ‖m‖)]
  have hsub : Integrable (fun ω ↦ Y ω - m) μ := hY.sub (integrable_const m)
  have hinner : Integrable (fun ω ↦ ⟪d, Y ω - m⟫_ℝ) μ :=
    (innerSL ℝ d).integrable_comp hsub
  have hinner_eq : ∫ ω, ⟪d, Y ω - m⟫_ℝ ∂μ = 0 := by
    have h0 : ∫ ω, (Y ω - m) ∂μ = 0 := by
      rw [integral_sub hY (integrable_const m), integral_const]
      simp [measureReal_def, m]
    rw [show (fun ω ↦ ⟪d, Y ω - m⟫_ℝ) = fun ω ↦ (innerSL ℝ d) (Y ω - m) from rfl,
      (innerSL ℝ d).integral_comp_comm hsub, h0, map_zero]
  have hdecomp : (fun ω ↦ ‖d + (Y ω - m)‖ ^ 2) =
      fun ω ↦ (‖d‖ ^ 2 + 2 * ⟪d, Y ω - m⟫_ℝ) + ‖Y ω - m‖ ^ 2 := by
    funext ω
    rw [norm_add_sq_real]
  have hint_add : ∫ ω, ((‖d‖ ^ 2 + 2 * ⟪d, Y ω - m⟫_ℝ) + ‖Y ω - m‖ ^ 2) ∂μ =
      ∫ ω, (‖d‖ ^ 2 + 2 * ⟪d, Y ω - m⟫_ℝ) ∂μ + ∫ ω, ‖Y ω - m‖ ^ 2 ∂μ :=
    integral_add ((integrable_const _).add (hinner.const_mul 2)) hYm2
  rw [hdecomp, hint_add, integral_add (integrable_const _) (hinner.const_mul 2),
    integral_const_mul, hinner_eq, mul_zero, add_zero, integral_const]
  simp [measureReal_def]

omit [BorelSpace E] [SecondCountableTopology E] in
/-- Variational minimization property of `smallStepVar`:
$\omega_n(x) \le \mathbb{E}_x[\|X_n - c\|^2]$ for every constant vector $c \in E$. -/
theorem smallStepVar_le_integral_norm_sub_sq {κ : Kernel E E} [IsMarkovKernel κ] {n : ℕ} {x : E}
    (h1 : Integrable (fun ω ↦ ω n) (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ))
    (h2 : Integrable (fun ω ↦ ‖ω n‖ ^ 2)
      (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ))
    (c : E) :
    smallStepVar κ n x ≤
      ∫ ω, ‖ω n - c‖ ^ 2 ∂(TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) := by
  rw [smallStepVar_def, smallStepMean_def]
  exact integral_norm_sub_integral_sq_le h1 h2 c

omit [BorelSpace E] [SecondCountableTopology E] in
/-- Pythagorean decomposition for a constant vector plus a scaled centered small-step increment:
$\int_E \|d + \theta(\Delta_\theta(x, y) - a_\theta(x))\|^2\,\kappa(x, dy) =
\|d\|^2 + \theta^2 \int_E \|\Delta_\theta(x, y) - a_\theta(x)\|^2\,\kappa(x, dy)$. -/
theorem integral_const_add_smallStepIncrement_sub_drift_sq {κ : Kernel E E} {θ : ℝ} {x : E}
    [IsProbabilityMeasure (κ x)]
    (h1 : Integrable (smallStepIncrement θ x) (κ x))
    (h2 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 2) (κ x)) (d : E) :
    ∫ y, ‖d + θ • (smallStepIncrement θ x y - smallStepDrift κ θ x)‖ ^ 2 ∂(κ x) =
      ‖d‖ ^ 2 + θ ^ 2 * ∫ y, ‖smallStepIncrement θ x y - smallStepDrift κ θ x‖ ^ 2 ∂(κ x) := by
  let Y : E → E := fun y ↦ θ • smallStepIncrement θ x y
  have hY1 : Integrable Y (κ x) := h1.smul θ
  have hY2 : Integrable (fun y ↦ ‖Y y‖ ^ 2) (κ x) := by
    have heq : (fun y ↦ ‖Y y‖ ^ 2) = fun y ↦ θ ^ 2 * ‖smallStepIncrement θ x y‖ ^ 2 := by
      funext y
      simp [Y, norm_smul, Real.norm_eq_abs, mul_pow, sq_abs]
    rw [heq]
    exact h2.const_mul (θ ^ 2)
  have hY_mean : ∫ y', Y y' ∂(κ x) = θ • smallStepDrift κ θ x := by
    dsimp [Y]
    rw [integral_smul, smallStepDrift_def]
  have hLHS : (fun y ↦ ‖d + θ • (smallStepIncrement θ x y - smallStepDrift κ θ x)‖ ^ 2) =
      fun y ↦ ‖d + (Y y - ∫ y', Y y' ∂(κ x))‖ ^ 2 := by
    funext y
    rw [hY_mean, ← smul_sub]
  have hRHS : ∫ y, ‖Y y - ∫ y', Y y' ∂(κ x)‖ ^ 2 ∂(κ x) =
      θ ^ 2 * ∫ y, ‖smallStepIncrement θ x y - smallStepDrift κ θ x‖ ^ 2 ∂(κ x) := by
    have hpt : (fun y ↦ ‖Y y - ∫ y', Y y' ∂(κ x)‖ ^ 2) =
        fun y ↦ θ ^ 2 * ‖smallStepIncrement θ x y - smallStepDrift κ θ x‖ ^ 2 := by
      funext y
      rw [hY_mean]
      dsimp [Y]
      rw [← smul_sub, norm_smul, Real.norm_eq_abs, mul_pow, sq_abs]
    rw [hpt, integral_const_mul]
  rw [hLHS, integral_const_add_centered_sq hY1 hY2 d, hRHS]

/-- Under a third-moment bound $r(x, \theta) \le R$, the centered second moment around the
rescaled drift $w(x, \theta)$ is at most $R^{2/3}$. -/
theorem integral_norm_sub_smallStepDrift_sq_le {κ : Kernel E E} [IsMarkovKernel κ]
    {θ : ℝ} {x : E} {R : ℝ}
    (h3 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x))
    (hR : smallStepThirdMoment κ θ x ≤ R) :
    ∫ y, ‖smallStepIncrement θ x y - smallStepDrift κ θ x‖ ^ 2 ∂(κ x) ≤ R ^ (2 / 3 : ℝ) := by
  have h1 : Integrable (smallStepIncrement θ x) (κ x) := integrable_smallStepIncrement h3
  have h2 : Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 2) (κ x) :=
    integrable_norm_sq_smallStepIncrement h3
  rw [smallStepDrift_def]
  calc
    ∫ y, ‖smallStepIncrement θ x y - ∫ y', smallStepIncrement θ x y' ∂(κ x)‖ ^ 2 ∂(κ x)
        ≤ ∫ y, ‖smallStepIncrement θ x y - 0‖ ^ 2 ∂(κ x) :=
      integral_norm_sub_integral_sq_le h1 h2 0
    _ = ∫ y, ‖smallStepIncrement θ x y‖ ^ 2 ∂(κ x) := by simp
    _ ≤ R ^ (2 / 3 : ℝ) := integral_norm_sq_le_of_thirdMoment_le h3 hR

end MomentBounds

section Examples

/-- Real-line deterministic-drift example computing rescaled drift, covariance, and third moment. -/
theorem smallStepMoments_deterministic_add (θ c : ℝ) (hθ : θ ≠ 0) (x : ℝ) :
    let κ : Kernel ℝ ℝ := Kernel.deterministic (fun y ↦ y + θ * c) (by fun_prop)
    smallStepDrift κ θ x = c ∧
      smallStepCov κ θ x = 0 ∧
      smallStepThirdMoment κ θ x = |c| ^ 3 := by
  intro κ
  have hd : smallStepDrift κ θ x = c := by
    rw [smallStepDrift_def]
    simp only [κ, Kernel.deterministic_apply, integral_dirac, smallStepIncrement_apply, smul_eq_mul,
      add_sub_cancel_left, inv_mul_cancel_left₀ hθ]
  have hS : smallStepSecondMoment κ θ x = rankOneOp c := by
    rw [smallStepSecondMoment_def]
    simp only [κ, Kernel.deterministic_apply, integral_dirac, smallStepIncrement_apply, smul_eq_mul,
      add_sub_cancel_left, inv_mul_cancel_left₀ hθ]
  have hcov : smallStepCov κ θ x = 0 := by
    rw [smallStepCov_def, hS, hd, sub_self]
  have h3 : smallStepThirdMoment κ θ x = |c| ^ 3 := by
    rw [smallStepThirdMoment_def]
    simp [κ, Kernel.deterministic_apply, smallStepIncrement_apply, smul_eq_mul,
      abs_mul, inv_mul_cancel_left₀ (abs_ne_zero.2 hθ)]
  exact ⟨hd, hcov, h3⟩

private theorem symmetricStep_integral {F : Type*} [NormedAddCommGroup F] [NormedSpace ℝ F]
    [CompleteSpace F] (θ x : ℝ) (f : ℝ → F) :
    ∫ y, f y ∂((1 / 2 : ℝ≥0∞) • Measure.dirac (x + θ) + (1 / 2 : ℝ≥0∞) • Measure.dirac (x - θ)) =
      (1 / 2 : ℝ) • f (x + θ) + (1 / 2 : ℝ) • f (x - θ) := by
  have h1 : Integrable f ((1 / 2 : ℝ≥0∞) • Measure.dirac (x + θ)) :=
    (integrable_dirac (by simp)).smul_measure (by norm_num)
  have h2 : Integrable f ((1 / 2 : ℝ≥0∞) • Measure.dirac (x - θ)) :=
    (integrable_dirac (by simp)).smul_measure (by norm_num)
  rw [integral_add_measure h1 h2, integral_smul_measure, integral_smul_measure,
    integral_dirac, integral_dirac]
  simp [ENNReal.toReal_inv]

/-- Symmetric random-step example on $\mathbb{R}$ jumping to $x \pm \theta$ with equal probability
$1/2$, having zero rescaled drift, unit rank-one covariance, and unit third moment. -/
theorem smallStepMoments_symmetric_step (θ : ℝ) (hθ : θ ≠ 0) (x : ℝ) :
    let μ : Measure ℝ :=
      (1 / 2 : ℝ≥0∞) • Measure.dirac (x + θ) + (1 / 2 : ℝ≥0∞) • Measure.dirac (x - θ)
    let κ : Kernel ℝ ℝ := Kernel.const ℝ μ
    smallStepDrift κ θ x = 0 ∧
      smallStepCov κ θ x = rankOneOp (1 : ℝ) ∧
      smallStepThirdMoment κ θ x = 1 := by
  intro μ κ
  have hinc_pos : smallStepIncrement θ x (x + θ) = 1 := by
    simp [smallStepIncrement_apply, hθ]
  have hinc_neg : smallStepIncrement θ x (x - θ) = -1 := by
    rw [smallStepIncrement_apply]
    simp [sub_eq_add_neg, hθ]
  have hd : smallStepDrift κ θ x = 0 := by
    rw [smallStepDrift_def, Kernel.const_apply]
    dsimp [μ]
    rw [symmetricStep_integral θ x (smallStepIncrement θ x), hinc_pos, hinc_neg]
    norm_num
  have hS : smallStepSecondMoment κ θ x = rankOneOp (1 : ℝ) := by
    rw [smallStepSecondMoment_def, Kernel.const_apply,
      symmetricStep_integral θ x (fun y ↦ rankOneOp (smallStepIncrement θ x y)),
      hinc_pos, hinc_neg, rankOneOp_neg, ← add_smul]
    norm_num
  have hcov : smallStepCov κ θ x = rankOneOp (1 : ℝ) := by
    rw [smallStepCov_def, hS, hd, rankOneOp_zero, sub_zero]
  have h3 : smallStepThirdMoment κ θ x = 1 := by
    rw [smallStepThirdMoment_def, Kernel.const_apply,
      symmetricStep_integral θ x (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3), hinc_pos, hinc_neg]
    norm_num
  exact ⟨hd, hcov, h3⟩

end Examples

end ProbabilityTheory
