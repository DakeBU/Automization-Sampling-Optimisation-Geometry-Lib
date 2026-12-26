module

public import Mathlib.Analysis.SpecialFunctions.Pow.Real
public import Mathlib.MeasureTheory.Integral.IntervalIntegral.Basic

import Mathlib.Analysis.SpecialFunctions.Integrals.Basic
import Mathlib.MeasureTheory.Function.ConvergenceInMeasure

/-!
# Rost's Hydrodynamic Limit Shape and Moment Convergence Bridges

This module establishes two reusable analytic and probabilistic bridges arising in hydrodynamic
limits of corner-growth and interacting-particle Markov chains (Rost 1981):

1. **Discrete finite-support moments, bias–variance decomposition, and $L^2$/a.e. limit bridges**:
   weighted expectation (`ProbabilityTheory.finsetExpectation`), second moment around a reference
   value (`ProbabilityTheory.finsetSecondMoment`), variance (`ProbabilityTheory.finsetVariance`),
   and standard deviation (`ProbabilityTheory.finsetStdDev`) over arbitrary finite index sets,
   together with the exact bias–variance decomposition
   (`ProbabilityTheory.finsetSecondMoment_eq_variance_add_sq`), convergence of expectations,
   variances, and standard deviations from vanishing second moments, and a general measure-theoretic
   $L^2$ vs. almost-everywhere limit identification theorem
   (`ProbabilityTheory.eq_of_tendsto_ae_of_tendsto_integral_sq_sub`) on arbitrary probability spaces
   without boundedness assumptions.
2. **Rost's 2D limit-shape curve**: the parabolic profile `ProbabilityTheory.rostProfile`, the curve
   predicate `ProbabilityTheory.OnRostCurve`, scaling equivariance, the exact area integral
   $\int_0^{h^2} (h - \sqrt{x})^2\,\mathrm{d}x = h^4 / 6$ (`ProbabilityTheory.rostAreaIntegral_eq`),
   the $1/6$ circumscribed-square ratio, the unit-area constant $h_* = 6^{1/4}$
   (`ProbabilityTheory.rostUnitAreaConst`), and the main-diagonal coordinate and Euclidean length
   $\sqrt{3}/2$ at unit area (`ProbabilityTheory.rostMainDiagLength_unitArea`).
3. **Rost's 3D limit-shape surface**: the surface predicate `ProbabilityTheory.OnRost3DSurface`, the
   exact volume integral $\int_0^{h^2} \mathrm{Area}(h - \sqrt{x})\,\mathrm{d}x = h^6 / 90$
   (`ProbabilityTheory.rost3DVolumeIntegral_eq`) and its explicit iterated-integral representation,
   and the unit-volume constant $h_{3,*} = 90^{1/6}$ (`ProbabilityTheory.rost3DUnitVolumeConst`).

## Main declarations

- `ProbabilityTheory.finsetExpectation`, `ProbabilityTheory.finsetSecondMoment`,
  `ProbabilityTheory.finsetVariance`, `ProbabilityTheory.finsetStdDev`: finite-support weighted
  expectation, second moment around $c$, variance, and standard deviation with `_def`, `@[simp]`
  evaluation APIs, and nonnegativity.
- `ProbabilityTheory.finsetSecondMoment_eq_variance_add_sq`,
  `ProbabilityTheory.tendsto_finsetExpectation_of_secondMoment_tendsto_zero`,
  `ProbabilityTheory.tendsto_finsetVariance_zero_of_secondMoment_tendsto_zero`,
  `ProbabilityTheory.tendsto_finsetStdDev_zero_of_secondMoment_tendsto_zero`,
  `ProbabilityTheory.eq_of_secondMoment_tendsto_zero_of_expectation_tendsto`: discrete bias–variance
  decomposition and convergence corollaries.
- `ProbabilityTheory.eq_of_tendsto_ae_of_tendsto_integral_sq_sub`: general probability-space bridge
  identifying an almost-everywhere constant limit $c$ with an $L^2$ constant limit $C$.
- `ProbabilityTheory.rostProfile`, `ProbabilityTheory.OnRostCurve`,
  `ProbabilityTheory.onRostCurve_iff_eq_rostProfile`, `ProbabilityTheory.onRostCurve_scaling`,
  `ProbabilityTheory.rostAreaIntegral`, `ProbabilityTheory.rostAreaIntegral_eq`,
  `ProbabilityTheory.rostCircumscribedSquareArea`,
  `ProbabilityTheory.rostAreaIntegral_div_circumscribedSquareArea`,
  `ProbabilityTheory.rostUnitAreaConst`, `ProbabilityTheory.rostAreaIntegral_rostUnitAreaConst`,
  `ProbabilityTheory.rostMainDiagCoord`, `ProbabilityTheory.rostMainDiagLength`,
  `ProbabilityTheory.rostMainDiagLength_unitArea`: 2D Rost limit-shape geometry, area, and diagonal
  invariants.
- `ProbabilityTheory.OnRost3DSurface`, `ProbabilityTheory.rost3DVolumeIntegral`,
  `ProbabilityTheory.rost3DVolumeIntegral_eq_iterated`,
  `ProbabilityTheory.rost3DVolumeIntegral_eq`, `ProbabilityTheory.rost3DUnitVolumeConst`,
  `ProbabilityTheory.rost3DVolumeIntegral_rost3DUnitVolumeConst`: 3D Rost limit-shape surface and
  exact volume invariants.
- `ProbabilityTheory.exists_onRostCurve`, `ProbabilityTheory.exists_not_onRostCurve`,
  `ProbabilityTheory.exists_onRost3DSurface`, `ProbabilityTheory.exists_not_onRost3DSurface`:
  nontrivial positive and negative witnesses.
-/

@[expose] public section

open Filter MeasureTheory
open scoped Topology ENNReal

namespace ProbabilityTheory

/-! ### Discrete finite-support moments, bias–variance, and $L^2$/a.e. limit bridges -/

section DiscreteMoments

variable {ι : Type*}

/-- Weighted expectation $\sum_{i \in s} f(i)\,w(i)$ of a real observable $f$ against weights $w$
over a finite index set $s$. -/
def finsetExpectation (s : Finset ι) (w f : ι → ℝ) : ℝ :=
  ∑ i ∈ s, f i * w i

/-- Unfolding formula for `ProbabilityTheory.finsetExpectation`. -/
lemma finsetExpectation_def (s : Finset ι) (w f : ι → ℝ) :
    finsetExpectation s w f = ∑ i ∈ s, f i * w i :=
  rfl

@[simp, grind =]
lemma finsetExpectation_empty (w f : ι → ℝ) :
    finsetExpectation (∅ : Finset ι) w f = 0 := by
  simp [finsetExpectation_def]

@[simp, grind =]
lemma finsetExpectation_singleton (i : ι) (w f : ι → ℝ) :
    finsetExpectation ({i} : Finset ι) w f = f i * w i := by
  simp [finsetExpectation_def]

/-- Weighted second moment $\sum_{i \in s} w(i)\,(f(i) - c)^2$ of a real observable $f$ around a
reference value $c$ over a finite index set $s$. -/
def finsetSecondMoment (s : Finset ι) (w f : ι → ℝ) (c : ℝ) : ℝ :=
  ∑ i ∈ s, w i * (f i - c) ^ 2

/-- Unfolding formula for `ProbabilityTheory.finsetSecondMoment`. -/
lemma finsetSecondMoment_def (s : Finset ι) (w f : ι → ℝ) (c : ℝ) :
    finsetSecondMoment s w f c = ∑ i ∈ s, w i * (f i - c) ^ 2 :=
  rfl

@[simp, grind =]
lemma finsetSecondMoment_empty (w f : ι → ℝ) (c : ℝ) :
    finsetSecondMoment (∅ : Finset ι) w f c = 0 := by
  simp [finsetSecondMoment_def]

@[simp, grind =]
lemma finsetSecondMoment_singleton (i : ι) (w f : ι → ℝ) (c : ℝ) :
    finsetSecondMoment ({i} : Finset ι) w f c = w i * (f i - c) ^ 2 := by
  simp [finsetSecondMoment_def]

/-- Nonnegativity of `ProbabilityTheory.finsetSecondMoment` for nonnegative weights on $s$. -/
lemma finsetSecondMoment_nonneg {s : Finset ι} {w : ι → ℝ} (hw : ∀ i ∈ s, 0 ≤ w i)
    (f : ι → ℝ) (c : ℝ) : 0 ≤ finsetSecondMoment s w f c :=
  Finset.sum_nonneg fun i hi ↦ mul_nonneg (hw i hi) (sq_nonneg _)

/-- Weighted variance $\sum_{i \in s} w(i)\,(f(i) - \mathbb{E}[f])^2$ of a real observable $f$
against weights $w$ over a finite index set $s$. -/
def finsetVariance (s : Finset ι) (w f : ι → ℝ) : ℝ :=
  finsetSecondMoment s w f (finsetExpectation s w f)

/-- Unfolding formula for `ProbabilityTheory.finsetVariance`. -/
lemma finsetVariance_def (s : Finset ι) (w f : ι → ℝ) :
    finsetVariance s w f = finsetSecondMoment s w f (finsetExpectation s w f) :=
  rfl

@[simp, grind =]
lemma finsetVariance_empty (w f : ι → ℝ) :
    finsetVariance (∅ : Finset ι) w f = 0 := by
  simp [finsetVariance_def]

@[simp, grind =]
lemma finsetVariance_singleton (i : ι) (w f : ι → ℝ) :
    finsetVariance ({i} : Finset ι) w f = w i * (f i - f i * w i) ^ 2 := by
  simp [finsetVariance_def]

/-- Nonnegativity of `ProbabilityTheory.finsetVariance` for nonnegative weights on $s$. -/
lemma finsetVariance_nonneg {s : Finset ι} {w : ι → ℝ} (hw : ∀ i ∈ s, 0 ≤ w i) (f : ι → ℝ) :
    0 ≤ finsetVariance s w f :=
  finsetSecondMoment_nonneg hw f (finsetExpectation s w f)

/-- Weighted standard deviation $\sqrt{\mathrm{Var}(f)}$ of a real observable $f$ against weights
$w$ over a finite index set $s$. -/
noncomputable def finsetStdDev (s : Finset ι) (w f : ι → ℝ) : ℝ :=
  Real.sqrt (finsetVariance s w f)

/-- Unfolding formula for `ProbabilityTheory.finsetStdDev`. -/
lemma finsetStdDev_def (s : Finset ι) (w f : ι → ℝ) :
    finsetStdDev s w f = Real.sqrt (finsetVariance s w f) :=
  rfl

@[simp, grind =]
lemma finsetStdDev_empty (w f : ι → ℝ) :
    finsetStdDev (∅ : Finset ι) w f = 0 := by
  simp [finsetStdDev_def]

@[simp, grind =]
lemma finsetStdDev_singleton (i : ι) (w f : ι → ℝ) :
    finsetStdDev ({i} : Finset ι) w f = Real.sqrt (w i * (f i - f i * w i) ^ 2) := by
  simp [finsetStdDev_def]

/-- Nonnegativity of `ProbabilityTheory.finsetStdDev`. -/
lemma finsetStdDev_nonneg (s : Finset ι) (w f : ι → ℝ) :
    0 ≤ finsetStdDev s w f :=
  Real.sqrt_nonneg _

/-- **Discrete bias–variance decomposition**: whenever the weights on $s$ sum to $1$, the weighted
second moment around any $c \in \mathbb{R}$ splits as the variance plus the squared bias
$(\mathbb{E}[f] - c)^2$. -/
theorem finsetSecondMoment_eq_variance_add_sq {s : Finset ι} {w : ι → ℝ}
    (hsum : ∑ i ∈ s, w i = 1) (f : ι → ℝ) (c : ℝ) :
    finsetSecondMoment s w f c = finsetVariance s w f + (finsetExpectation s w f - c) ^ 2 := by
  set m := finsetExpectation s w f with hm
  have hpt : ∀ i ∈ s,
      w i * (f i - c) ^ 2 =
        w i * (f i - m) ^ 2 + 2 * (m - c) * (f i * w i - m * w i) + (m - c) ^ 2 * w i := by
    intro i _
    ring
  rw [finsetSecondMoment_def, Finset.sum_congr rfl hpt, Finset.sum_add_distrib,
    Finset.sum_add_distrib, ← Finset.mul_sum, ← Finset.mul_sum, Finset.sum_sub_distrib,
    ← Finset.mul_sum, hsum, mul_one, finsetVariance_def, finsetSecondMoment_def, hm,
    finsetExpectation_def]
  ring

/-- If the weighted second moments of a sequence of finite-support observables around $c$ tend to
$0$ along a filter $l$ under probability weights, then their expectations converge to $c$. -/
theorem tendsto_finsetExpectation_of_secondMoment_tendsto_zero {α : Type*} {l : Filter α}
    {s : α → Finset ι} {w f : α → ι → ℝ} {c : ℝ}
    (hnonneg : ∀ᶠ a in l, ∀ i ∈ s a, 0 ≤ w a i)
    (hsum : ∀ᶠ a in l, ∑ i ∈ s a, w a i = 1)
    (hM2 : Tendsto (fun a ↦ finsetSecondMoment (s a) (w a) (f a) c) l (𝓝 0)) :
    Tendsto (fun a ↦ finsetExpectation (s a) (w a) (f a)) l (𝓝 c) := by
  have hsq : Tendsto (fun a ↦ (finsetExpectation (s a) (w a) (f a) - c) ^ 2) l (𝓝 0) := by
    refine squeeze_zero' (Eventually.of_forall fun a ↦ sq_nonneg _) ?_ hM2
    filter_upwards [hnonneg, hsum] with a ha_nn ha_sum
    rw [finsetSecondMoment_eq_variance_add_sq ha_sum (f a) c]
    linarith [finsetVariance_nonneg ha_nn (f a)]
  have habs : Tendsto (fun a ↦ |finsetExpectation (s a) (w a) (f a) - c|) l (𝓝 0) := by
    have hsqrt := (Real.continuous_sqrt.tendsto 0).comp hsq
    simpa only [Function.comp_def, Real.sqrt_sq_eq_abs, Real.sqrt_zero] using hsqrt
  rw [tendsto_iff_norm_sub_tendsto_zero]
  simpa only [Real.norm_eq_abs] using habs

/-- If the weighted second moments of a sequence of finite-support observables around $c$ tend to
$0$ along a filter $l$ under probability weights, then their variances converge to $0$. -/
theorem tendsto_finsetVariance_zero_of_secondMoment_tendsto_zero {α : Type*} {l : Filter α}
    {s : α → Finset ι} {w f : α → ι → ℝ} {c : ℝ}
    (hnonneg : ∀ᶠ a in l, ∀ i ∈ s a, 0 ≤ w a i)
    (hsum : ∀ᶠ a in l, ∑ i ∈ s a, w a i = 1)
    (hM2 : Tendsto (fun a ↦ finsetSecondMoment (s a) (w a) (f a) c) l (𝓝 0)) :
    Tendsto (fun a ↦ finsetVariance (s a) (w a) (f a)) l (𝓝 0) := by
  refine squeeze_zero' ?_ ?_ hM2
  · filter_upwards [hnonneg] with a ha_nn
    exact finsetVariance_nonneg ha_nn (f a)
  · filter_upwards [hsum] with a ha_sum
    rw [finsetSecondMoment_eq_variance_add_sq ha_sum (f a) c]
    linarith [sq_nonneg (finsetExpectation (s a) (w a) (f a) - c)]

/-- If the weighted second moments of a sequence of finite-support observables around $c$ tend to
$0$ along a filter $l$ under probability weights, then their standard deviations converge to $0$. -/
theorem tendsto_finsetStdDev_zero_of_secondMoment_tendsto_zero {α : Type*} {l : Filter α}
    {s : α → Finset ι} {w f : α → ι → ℝ} {c : ℝ}
    (hnonneg : ∀ᶠ a in l, ∀ i ∈ s a, 0 ≤ w a i)
    (hsum : ∀ᶠ a in l, ∑ i ∈ s a, w a i = 1)
    (hM2 : Tendsto (fun a ↦ finsetSecondMoment (s a) (w a) (f a) c) l (𝓝 0)) :
    Tendsto (fun a ↦ finsetStdDev (s a) (w a) (f a)) l (𝓝 0) := by
  have hvar := tendsto_finsetVariance_zero_of_secondMoment_tendsto_zero hnonneg hsum hM2
  have hsqrt := (Real.continuous_sqrt.tendsto 0).comp hvar
  simpa only [Function.comp_def, finsetStdDev_def, Real.sqrt_zero] using hsqrt

/-- Uniqueness of limits for finite-support observables: if along a nontrivial filter $l$ the
weighted second moments around $c$ tend to $0$ and the expectations converge to $c'$, then
$c = c'$. -/
theorem eq_of_secondMoment_tendsto_zero_of_expectation_tendsto {α : Type*} {l : Filter α} [NeBot l]
    {s : α → Finset ι} {w f : α → ι → ℝ} {c c' : ℝ}
    (hnonneg : ∀ᶠ a in l, ∀ i ∈ s a, 0 ≤ w a i)
    (hsum : ∀ᶠ a in l, ∑ i ∈ s a, w a i = 1)
    (hM2 : Tendsto (fun a ↦ finsetSecondMoment (s a) (w a) (f a) c) l (𝓝 0))
    (hmean : Tendsto (fun a ↦ finsetExpectation (s a) (w a) (f a)) l (𝓝 c')) :
    c = c' :=
  tendsto_nhds_unique
    (tendsto_finsetExpectation_of_secondMoment_tendsto_zero hnonneg hsum hM2) hmean

end DiscreteMoments

section L2AEBridge

variable {Ω : Type*} {mΩ : MeasurableSpace Ω}

/-- **General $L^2$ vs. almost-everywhere constant-limit bridge**: on any probability space
$(\Omega, \mu)$, if a sequence of `AEStronglyMeasurable` real random variables $X_n$ converges
$\mu$-almost everywhere to $c$ and satisfies $\int_\Omega (X_n - C)^2\,\mathrm{d}\mu \to 0$ with
each $(X_n - C)^2$ integrable, then $C = c$ (with no boundedness assumption on $X_n$). -/
theorem eq_of_tendsto_ae_of_tendsto_integral_sq_sub {μ : Measure Ω} [IsProbabilityMeasure μ]
    {X : ℕ → Ω → ℝ} (hmeas : ∀ n, AEStronglyMeasurable (X n) μ) {c C : ℝ}
    (hAE : ∀ᵐ ω ∂μ, Tendsto (fun n ↦ X n ω) atTop (𝓝 c))
    (hInt : ∀ n, Integrable (fun ω ↦ (X n ω - C) ^ 2) μ)
    (hL2 : Tendsto (fun n ↦ ∫ ω, (X n ω - C) ^ 2 ∂μ) atTop (𝓝 0)) :
    C = c := by
  have hM_c : TendstoInMeasure μ X atTop (fun _ ↦ c) :=
    tendstoInMeasure_of_tendsto_ae hmeas hAE
  have hM_C : TendstoInMeasure μ X atTop (fun _ ↦ C) := by
    rw [tendstoInMeasure_iff_measureReal_dist]
    intro ε hε
    have hε2 : 0 < ε ^ 2 := sq_pos_of_pos hε
    have hdiv : Tendsto (fun n ↦ (∫ ω, (X n ω - C) ^ 2 ∂μ) / ε ^ 2) atTop (𝓝 0) := by
      simpa only [zero_div] using hL2.div_const (ε ^ 2)
    refine squeeze_zero (fun n ↦ measureReal_nonneg) (fun n ↦ ?_) hdiv
    rw [le_div_iff₀' hε2]
    have hsub : {ω : Ω | ε ≤ dist (X n ω) C} ⊆ {ω : Ω | ε ^ 2 ≤ (X n ω - C) ^ 2} := by
      intro ω hω
      simp only [Set.mem_ofPred_eq, Real.dist_eq] at hω ⊢
      have hsq : |ε| ≤ |X n ω - C| := by rwa [abs_of_pos hε]
      exact sq_le_sq.mpr hsq
    have hmono : μ.real {ω : Ω | ε ≤ dist (X n ω) C} ≤
        μ.real {ω : Ω | ε ^ 2 ≤ (X n ω - C) ^ 2} :=
      measureReal_mono hsub
    have hmarkov :=
      mul_meas_ge_le_integral_of_nonneg (Eventually.of_forall fun ω ↦ sq_nonneg (X n ω - C))
        (hInt n) (ε ^ 2)
    exact (mul_le_mul_of_nonneg_left hmono hε2.le).trans hmarkov
  have hae_eq : (fun _ : Ω ↦ C) =ᵐ[μ] (fun _ : Ω ↦ c) :=
    tendstoInMeasure_ae_unique hM_C hM_c
  obtain ⟨_, hEq⟩ := hae_eq.exists
  exact hEq

end L2AEBridge

/-! ### Rost's 2D limit-shape curve -/

section Rost2D

/-- Rost's 2D hydrodynamic limit-shape profile $y = (h - \sqrt{x})^2$ at scale
$h \in \mathbb{R}$. -/
noncomputable def rostProfile (h x : ℝ) : ℝ :=
  (h - Real.sqrt x) ^ 2

/-- Unfolding formula for `ProbabilityTheory.rostProfile`. -/
lemma rostProfile_def (h x : ℝ) : rostProfile h x = (h - Real.sqrt x) ^ 2 :=
  rfl

@[simp, grind =]
lemma rostProfile_zero (h : ℝ) : rostProfile h 0 = h ^ 2 := by
  simp [rostProfile_def]

@[simp, grind =]
lemma rostProfile_sq {h : ℝ} (hh : 0 ≤ h) : rostProfile h (h ^ 2) = 0 := by
  simp [rostProfile_def, Real.sqrt_sq hh]

/-- Nonnegativity of `ProbabilityTheory.rostProfile`. -/
lemma rostProfile_nonneg (h x : ℝ) : 0 ≤ rostProfile h x :=
  sq_nonneg _

/-- Predicate asserting that $(x, y) \in \mathbb{R}^2$ lies on Rost's 2D limit-shape curve
$\sqrt{x} + \sqrt{y} = h$ in the first quadrant $x \ge 0$, $y \ge 0$. -/
def OnRostCurve (h x y : ℝ) : Prop :=
  0 ≤ x ∧ 0 ≤ y ∧ Real.sqrt x + Real.sqrt y = h

/-- Unfolding formula for `ProbabilityTheory.OnRostCurve`. -/
lemma onRostCurve_def (h x y : ℝ) :
    OnRostCurve h x y = (0 ≤ x ∧ 0 ≤ y ∧ Real.sqrt x + Real.sqrt y = h) :=
  rfl

@[simp, grind =]
lemma onRostCurve_iff {h x y : ℝ} :
    OnRostCurve h x y ↔ 0 ≤ x ∧ 0 ≤ y ∧ Real.sqrt x + Real.sqrt y = h :=
  Iff.rfl

/-- Symmetry of Rost's 2D curve under coordinate swap $(x, y) \mapsto (y, x)$. -/
lemma onRostCurve_comm {h x y : ℝ} : OnRostCurve h x y ↔ OnRostCurve h y x := by
  simp only [onRostCurve_iff, add_comm]
  tauto

/-- For $h \ge 0$, a point $(x, y)$ lies on Rost's 2D limit-shape curve if and only if
$0 \le x \le h^2$ and $y = (h - \sqrt{x})^2$. -/
theorem onRostCurve_iff_eq_rostProfile {h x y : ℝ} (hh : 0 ≤ h) :
    OnRostCurve h x y ↔ 0 ≤ x ∧ x ≤ h ^ 2 ∧ y = rostProfile h x := by
  rw [onRostCurve_iff, rostProfile_def]
  constructor
  · rintro ⟨hx, hy, hsum⟩
    have hsqrt_le : Real.sqrt x ≤ h := by linarith [Real.sqrt_nonneg y]
    have hx_le : x ≤ h ^ 2 := by
      calc x = (Real.sqrt x) ^ 2 := (Real.sq_sqrt hx).symm
        _ ≤ h ^ 2 := sq_le_sq' (by linarith [Real.sqrt_nonneg x]) hsqrt_le
    have hy_eq : y = (h - Real.sqrt x) ^ 2 := by
      have hsy : Real.sqrt y = h - Real.sqrt x := by linarith
      calc y = (Real.sqrt y) ^ 2 := (Real.sq_sqrt hy).symm
        _ = (h - Real.sqrt x) ^ 2 := by rw [hsy]
    exact ⟨hx, hx_le, hy_eq⟩
  · rintro ⟨hx, hx_le, rfl⟩
    refine ⟨hx, sq_nonneg _, ?_⟩
    have hsqrt_le : Real.sqrt x ≤ h := by
      calc Real.sqrt x ≤ Real.sqrt (h ^ 2) := Real.sqrt_le_sqrt hx_le
        _ = h := Real.sqrt_sq hh
    rw [Real.sqrt_sq (sub_nonneg.mpr hsqrt_le)]
    ring

/-- Scaling equivariance of Rost's 2D curve: for every $s > 0$, $(s x, s y)$ lies on the curve at
scale $\sqrt{s}\,h$ if and only if $(x, y)$ lies on the curve at scale $h$. -/
theorem onRostCurve_scaling {s h x y : ℝ} (hs : 0 < s) :
    OnRostCurve (Real.sqrt s * h) (s * x) (s * y) ↔ OnRostCurve h x y := by
  rw [onRostCurve_iff, onRostCurve_iff]
  have hsq_pos : 0 < Real.sqrt s := Real.sqrt_pos.mpr hs
  have hmx : 0 ≤ s * x ↔ 0 ≤ x := mul_nonneg_iff_right_nonneg_of_pos hs
  have hmy : 0 ≤ s * y ↔ 0 ≤ y := mul_nonneg_iff_right_nonneg_of_pos hs
  rw [hmx, hmy, Real.sqrt_mul hs.le, Real.sqrt_mul hs.le, ← mul_add,
    mul_right_inj' hsq_pos.ne']

/-- Area enclosed between the coordinate axes and Rost's 2D limit-shape curve at scale $h$:
$\int_0^{h^2} (h - \sqrt{x})^2\,\mathrm{d}x$. -/
noncomputable def rostAreaIntegral (h : ℝ) : ℝ :=
  ∫ x in (0 : ℝ)..(h ^ 2), rostProfile h x

/-- Unfolding formula for `ProbabilityTheory.rostAreaIntegral`. -/
lemma rostAreaIntegral_def (h : ℝ) :
    rostAreaIntegral h = ∫ x in (0 : ℝ)..(h ^ 2), rostProfile h x :=
  rfl

@[simp, grind =]
lemma rostAreaIntegral_zero : rostAreaIntegral 0 = 0 := by
  simp [rostAreaIntegral_def]

/-- Exact area enclosed by Rost's 2D limit-shape curve: for every $h \ge 0$,
$\int_0^{h^2} (h - \sqrt{x})^2\,\mathrm{d}x = h^4 / 6$. -/
theorem rostAreaIntegral_eq {h : ℝ} (hh : 0 ≤ h) :
    rostAreaIntegral h = h ^ 4 / 6 := by
  have hprof : ∀ x ∈ Set.uIcc (0 : ℝ) (h ^ 2),
      rostProfile h x = h ^ 2 - 2 * h * x ^ ((1 : ℝ) / 2) + x := by
    intro x hx
    rw [Set.uIcc_of_le (sq_nonneg h)] at hx
    rw [rostProfile_def, sub_sq, Real.sq_sqrt hx.1, Real.sqrt_eq_rpow]
  rw [rostAreaIntegral_def, intervalIntegral.integral_congr hprof]
  have hi1 : IntervalIntegrable (fun _ : ℝ ↦ h ^ 2) volume 0 (h ^ 2) :=
    intervalIntegrable_const
  have hi2 : IntervalIntegrable (fun x : ℝ ↦ 2 * h * x ^ ((1 : ℝ) / 2)) volume 0 (h ^ 2) :=
    (intervalIntegral.intervalIntegrable_rpow' (by norm_num)).const_mul (2 * h)
  have hi3 : IntervalIntegrable (fun x : ℝ ↦ x) volume 0 (h ^ 2) :=
    continuous_id.intervalIntegrable 0 (h ^ 2)
  rw [intervalIntegral.integral_add (hi1.sub hi2) hi3, intervalIntegral.integral_sub hi1 hi2,
    intervalIntegral.integral_const_mul, intervalIntegral.integral_const,
    integral_rpow (Or.inl (by norm_num)), integral_id]
  have hrpow : (h ^ 2) ^ ((1 : ℝ) / 2 + 1) = h ^ 3 := by
    calc (h ^ 2) ^ ((1 : ℝ) / 2 + 1)
        = (h ^ (2 : ℝ)) ^ ((3 : ℝ) / 2) := by
          norm_num [Real.rpow_two]
      _ = h ^ ((2 : ℝ) * ((3 : ℝ) / 2)) := (Real.rpow_mul hh 2 ((3 : ℝ) / 2)).symm
      _ = h ^ (3 : ℝ) := by norm_num
      _ = h ^ 3 := Real.rpow_natCast h 3
  have hzero : (0 : ℝ) ^ ((1 : ℝ) / 2 + 1) = 0 := Real.zero_rpow (by norm_num)
  rw [hrpow, hzero]
  simp only [sub_zero, smul_eq_mul]
  ring

/-- Area $(h^2)^2 = h^4$ of the circumscribed square $[0, h^2]^2$ bounding Rost's 2D curve. -/
def rostCircumscribedSquareArea (h : ℝ) : ℝ :=
  (h ^ 2) ^ 2

/-- Unfolding formula for `ProbabilityTheory.rostCircumscribedSquareArea`. -/
lemma rostCircumscribedSquareArea_def (h : ℝ) :
    rostCircumscribedSquareArea h = (h ^ 2) ^ 2 :=
  rfl

@[simp, grind =]
lemma rostCircumscribedSquareArea_zero : rostCircumscribedSquareArea 0 = 0 := by
  simp [rostCircumscribedSquareArea_def]

/-- Rost's 2D limit-shape region occupies exactly $1/6$ of its circumscribed square $[0, h^2]^2$
for every $h > 0$. -/
theorem rostAreaIntegral_div_circumscribedSquareArea {h : ℝ} (hh : 0 < h) :
    rostAreaIntegral h / rostCircumscribedSquareArea h = 1 / 6 := by
  rw [rostAreaIntegral_eq hh.le, rostCircumscribedSquareArea_def]
  have h4 : h ^ 4 ≠ 0 := pow_ne_zero 4 hh.ne'
  have hsq : (h ^ 2) ^ 2 = h ^ 4 := by ring
  rw [hsq]
  field_simp [h4]

/-- The unique positive scale constant $h_* = 6^{1/4}$ normalizing Rost's 2D limit-shape area to
$1$. -/
noncomputable def rostUnitAreaConst : ℝ :=
  (6 : ℝ) ^ ((1 : ℝ) / 4)

/-- Unfolding formula for `ProbabilityTheory.rostUnitAreaConst`. -/
lemma rostUnitAreaConst_def : rostUnitAreaConst = (6 : ℝ) ^ ((1 : ℝ) / 4) :=
  rfl

/-- Positivity of `ProbabilityTheory.rostUnitAreaConst`. -/
theorem rostUnitAreaConst_pos : 0 < rostUnitAreaConst := by
  rw [rostUnitAreaConst_def]
  positivity

/-- Fourth power identity: `rostUnitAreaConst ^ 4 = 6`. -/
@[simp, grind =]
theorem rostUnitAreaConst_pow_four : rostUnitAreaConst ^ 4 = 6 := by
  rw [rostUnitAreaConst_def, ← Real.rpow_natCast, ← Real.rpow_mul (by norm_num : (0 : ℝ) ≤ 6)]
  norm_num

/-- Among nonnegative scales $h \ge 0$, Rost's 2D limit-shape area equals $1$ if and only if
$h = 6^{1/4}$. -/
theorem rostAreaIntegral_eq_one_iff {h : ℝ} (hh : 0 ≤ h) :
    rostAreaIntegral h = 1 ↔ h = rostUnitAreaConst := by
  rw [rostAreaIntegral_eq hh]
  constructor
  · intro h1
    have hpow : h ^ 4 = rostUnitAreaConst ^ 4 := by
      rw [rostUnitAreaConst_pow_four]
      linarith
    exact (pow_left_inj₀ hh rostUnitAreaConst_pos.le (by norm_num)).mp hpow
  · rintro rfl
    rw [rostUnitAreaConst_pow_four]
    norm_num

/-- At scale $h_* = 6^{1/4}$, Rost's 2D limit-shape region has unit area $1$. -/
@[simp, grind =]
theorem rostAreaIntegral_rostUnitAreaConst : rostAreaIntegral rostUnitAreaConst = 1 :=
  (rostAreaIntegral_eq_one_iff rostUnitAreaConst_pos.le).mpr rfl

/-- Coordinate $x = y = (h / 2)^2$ where Rost's 2D limit-shape curve intersects the main diagonal
$x = y$. -/
noncomputable def rostMainDiagCoord (h : ℝ) : ℝ :=
  (h / 2) ^ 2

/-- Unfolding formula for `ProbabilityTheory.rostMainDiagCoord`. -/
lemma rostMainDiagCoord_def (h : ℝ) : rostMainDiagCoord h = (h / 2) ^ 2 :=
  rfl

@[simp, grind =]
lemma rostMainDiagCoord_zero : rostMainDiagCoord 0 = 0 := by
  simp [rostMainDiagCoord_def]

/-- For every $h \ge 0$, the main-diagonal point $((h/2)^2, (h/2)^2)$ lies on Rost's 2D curve at
scale $h$. -/
theorem onRostCurve_mainDiagCoord {h : ℝ} (hh : 0 ≤ h) :
    OnRostCurve h (rostMainDiagCoord h) (rostMainDiagCoord h) := by
  rw [onRostCurve_iff, rostMainDiagCoord_def]
  refine ⟨sq_nonneg _, sq_nonneg _, ?_⟩
  rw [Real.sqrt_sq (by linarith)]
  ring

/-- Euclidean distance $\sqrt{2}\,(h/2)^2$ from the origin to the main-diagonal point of Rost's 2D
limit-shape curve at scale $h$. -/
noncomputable def rostMainDiagLength (h : ℝ) : ℝ :=
  Real.sqrt 2 * rostMainDiagCoord h

/-- Unfolding formula for `ProbabilityTheory.rostMainDiagLength`. -/
lemma rostMainDiagLength_def (h : ℝ) :
    rostMainDiagLength h = Real.sqrt 2 * rostMainDiagCoord h :=
  rfl

@[simp, grind =]
lemma rostMainDiagLength_zero : rostMainDiagLength 0 = 0 := by
  simp [rostMainDiagLength_def]

/-- Closed form for `ProbabilityTheory.rostMainDiagLength`: $\sqrt{2}\,h^2 / 4$. -/
theorem rostMainDiagLength_eq (h : ℝ) :
    rostMainDiagLength h = Real.sqrt 2 * h ^ 2 / 4 := by
  rw [rostMainDiagLength_def, rostMainDiagCoord_def]
  ring

/-- At unit area ($h_* = 6^{1/4}$), the main-diagonal Euclidean distance from the origin to Rost's
2D limit-shape curve equals $\sqrt{3} / 2$. -/
@[simp, grind =]
theorem rostMainDiagLength_unitArea :
    rostMainDiagLength rostUnitAreaConst = Real.sqrt 3 / 2 := by
  rw [rostMainDiagLength_eq]
  have hsq : rostUnitAreaConst ^ 2 = Real.sqrt 6 := by
    have h4 : (rostUnitAreaConst ^ 2) ^ 2 = 6 := by
      calc (rostUnitAreaConst ^ 2) ^ 2 = rostUnitAreaConst ^ 4 := by ring
        _ = 6 := rostUnitAreaConst_pow_four
    have hnonneg : 0 ≤ rostUnitAreaConst ^ 2 := sq_nonneg _
    rw [← Real.sqrt_sq hnonneg, h4]
  rw [hsq, ← Real.sqrt_mul (by norm_num : (0 : ℝ) ≤ 2),
    show (2 : ℝ) * 6 = 2 ^ 2 * 3 by norm_num,
    Real.sqrt_mul (by norm_num : (0 : ℝ) ≤ 2 ^ 2), Real.sqrt_sq (by norm_num : (0 : ℝ) ≤ 2)]
  ring

/-- Positive nontrivial witness on $\mathbb{R}^2$: $(1, 1)$ lies on Rost's 2D curve at scale $2$. -/
theorem exists_onRostCurve : ∃ (h x y : ℝ), 0 < h ∧ 0 < x ∧ 0 < y ∧ OnRostCurve h x y :=
  ⟨2, 1, 1, by norm_num, by norm_num, by norm_num, by rw [onRostCurve_iff]; norm_num⟩

/-- Negative nontrivial witness on $\mathbb{R}^2$: $(1, 4)$ does not lie on Rost's 2D curve at
scale $2$ (since $\sqrt{1} + \sqrt{4} = 3 \ne 2$). -/
theorem exists_not_onRostCurve :
    ∃ (h x y : ℝ), 0 < h ∧ 0 < x ∧ 0 < y ∧ ¬ OnRostCurve h x y := by
  refine ⟨2, 1, 4, by norm_num, by norm_num, by norm_num, ?_⟩
  rw [onRostCurve_iff]
  rintro ⟨_, _, hsum⟩
  have h4 : Real.sqrt 4 = 2 := by
    rw [show (4 : ℝ) = 2 ^ 2 by norm_num, Real.sqrt_sq (by norm_num)]
  norm_num [h4] at hsum

end Rost2D

/-! ### Rost's 3D limit-shape surface -/

section Rost3D

/-- Predicate asserting that $(x, y, z) \in \mathbb{R}^3$ lies on Rost's 3D limit-shape surface
$\sqrt{x} + \sqrt{y} + \sqrt{z} = h$ in the first octant $x, y, z \ge 0$. -/
def OnRost3DSurface (h x y z : ℝ) : Prop :=
  0 ≤ x ∧ 0 ≤ y ∧ 0 ≤ z ∧ Real.sqrt x + Real.sqrt y + Real.sqrt z = h

/-- Unfolding formula for `ProbabilityTheory.OnRost3DSurface`. -/
lemma onRost3DSurface_def (h x y z : ℝ) :
    OnRost3DSurface h x y z =
      (0 ≤ x ∧ 0 ≤ y ∧ 0 ≤ z ∧ Real.sqrt x + Real.sqrt y + Real.sqrt z = h) :=
  rfl

@[simp, grind =]
lemma onRost3DSurface_iff {h x y z : ℝ} :
    OnRost3DSurface h x y z ↔
      0 ≤ x ∧ 0 ≤ y ∧ 0 ≤ z ∧ Real.sqrt x + Real.sqrt y + Real.sqrt z = h :=
  Iff.rfl

/-- Volume enclosed between the coordinate planes and Rost's 3D limit-shape surface at scale $h$,
expressed by slicing along the first coordinate $x \in [0, h^2]$:
$\int_0^{h^2} \mathrm{Area}_{2\mathrm{D}}(h - \sqrt{x})\,\mathrm{d}x$. -/
noncomputable def rost3DVolumeIntegral (h : ℝ) : ℝ :=
  ∫ x in (0 : ℝ)..(h ^ 2), rostAreaIntegral (h - Real.sqrt x)

/-- Unfolding formula for `ProbabilityTheory.rost3DVolumeIntegral`. -/
lemma rost3DVolumeIntegral_def (h : ℝ) :
    rost3DVolumeIntegral h = ∫ x in (0 : ℝ)..(h ^ 2), rostAreaIntegral (h - Real.sqrt x) :=
  rfl

@[simp, grind =]
lemma rost3DVolumeIntegral_zero : rost3DVolumeIntegral 0 = 0 := by
  simp [rost3DVolumeIntegral_def]

/-- Explicit iterated-integral representation of `ProbabilityTheory.rost3DVolumeIntegral`:
$\int_0^{h^2} \int_0^{(h - \sqrt{x})^2} (h - \sqrt{x} - \sqrt{y})^2\,\mathrm{d}y\,\mathrm{d}x$. -/
theorem rost3DVolumeIntegral_eq_iterated (h : ℝ) :
    rost3DVolumeIntegral h =
      ∫ x in (0 : ℝ)..(h ^ 2),
        ∫ y in (0 : ℝ)..((h - Real.sqrt x) ^ 2), (h - Real.sqrt x - Real.sqrt y) ^ 2 := by
  simp only [rost3DVolumeIntegral_def, rostAreaIntegral_def, rostProfile_def]

private lemma rpow_sq_mul_nat {h : ℝ} (hh : 0 ≤ h) (k : ℕ) :
    (h ^ 2) ^ ((k : ℝ) / 2 + 1) = h ^ (k + 2) := by
  calc (h ^ 2) ^ ((k : ℝ) / 2 + 1)
      = (h ^ (2 : ℝ)) ^ (((k + 2 : ℕ) : ℝ) / 2) := by
        rw [Real.rpow_two]
        congr 1
        push_cast
        ring
    _ = h ^ ((2 : ℝ) * (((k + 2 : ℕ) : ℝ) / 2)) :=
        (Real.rpow_mul hh 2 (((k + 2 : ℕ) : ℝ) / 2)).symm
    _ = h ^ ((k + 2 : ℕ) : ℝ) := by
        congr 1
        ring
    _ = h ^ (k + 2) := Real.rpow_natCast h (k + 2)

/-- Exact volume enclosed by Rost's 3D limit-shape surface: for every $h \ge 0$,
$\int_0^{h^2} \mathrm{Area}_{2\mathrm{D}}(h - \sqrt{x})\,\mathrm{d}x = h^6 / 90$. -/
theorem rost3DVolumeIntegral_eq {h : ℝ} (hh : 0 ≤ h) :
    rost3DVolumeIntegral h = h ^ 6 / 90 := by
  have hslice : ∀ x ∈ Set.uIcc (0 : ℝ) (h ^ 2),
      rostAreaIntegral (h - Real.sqrt x) =
        (h ^ 4 - 4 * h ^ 3 * x ^ ((1 : ℝ) / 2) + 6 * h ^ 2 * x -
          4 * h * x ^ ((3 : ℝ) / 2) + x ^ 2) / 6 := by
    intro x hx
    rw [Set.uIcc_of_le (sq_nonneg h)] at hx
    have hsub : 0 ≤ h - Real.sqrt x := by
      have hle : Real.sqrt x ≤ h := by
        calc Real.sqrt x ≤ Real.sqrt (h ^ 2) := Real.sqrt_le_sqrt hx.2
          _ = h := Real.sqrt_sq hh
      linarith
    rw [rostAreaIntegral_eq hsub]
    have hsq : Real.sqrt x ^ 2 = x := Real.sq_sqrt hx.1
    have hr1 : Real.sqrt x = x ^ ((1 : ℝ) / 2) := Real.sqrt_eq_rpow x
    have hr3 : Real.sqrt x ^ 3 = x ^ ((3 : ℝ) / 2) := by
      rw [hr1, ← Real.rpow_natCast, ← Real.rpow_mul hx.1]
      norm_num
    have hr4 : Real.sqrt x ^ 4 = x ^ 2 := by
      calc Real.sqrt x ^ 4 = (Real.sqrt x ^ 2) ^ 2 := by ring
        _ = x ^ 2 := by rw [hsq]
    have hexp : (h - Real.sqrt x) ^ 4 =
        h ^ 4 - 4 * h ^ 3 * Real.sqrt x + 6 * h ^ 2 * Real.sqrt x ^ 2 -
          4 * h * Real.sqrt x ^ 3 + Real.sqrt x ^ 4 := by ring
    rw [hexp, hr4, hr3, hsq, hr1]
  rw [rost3DVolumeIntegral_def, intervalIntegral.integral_congr hslice,
    intervalIntegral.integral_div]
  have hi0 : IntervalIntegrable (fun _ : ℝ ↦ h ^ 4) volume 0 (h ^ 2) :=
    intervalIntegrable_const
  have hi1 : IntervalIntegrable (fun x : ℝ ↦ 4 * h ^ 3 * x ^ ((1 : ℝ) / 2)) volume 0 (h ^ 2) :=
    (intervalIntegral.intervalIntegrable_rpow' (by norm_num)).const_mul (4 * h ^ 3)
  have hi2 : IntervalIntegrable (fun x : ℝ ↦ 6 * h ^ 2 * x) volume 0 (h ^ 2) :=
    (continuous_id.intervalIntegrable 0 (h ^ 2)).const_mul (6 * h ^ 2)
  have hi3 : IntervalIntegrable (fun x : ℝ ↦ 4 * h * x ^ ((3 : ℝ) / 2)) volume 0 (h ^ 2) :=
    (intervalIntegral.intervalIntegrable_rpow' (by norm_num)).const_mul (4 * h)
  have hi4 : IntervalIntegrable (fun x : ℝ ↦ x ^ 2) volume 0 (h ^ 2) :=
    (continuous_pow 2).intervalIntegrable 0 (h ^ 2)
  rw [intervalIntegral.integral_add (((hi0.sub hi1).add hi2).sub hi3) hi4,
    intervalIntegral.integral_sub ((hi0.sub hi1).add hi2) hi3,
    intervalIntegral.integral_add (hi0.sub hi1) hi2,
    intervalIntegral.integral_sub hi0 hi1,
    intervalIntegral.integral_const,
    intervalIntegral.integral_const_mul,
    intervalIntegral.integral_const_mul,
    intervalIntegral.integral_const_mul,
    integral_rpow (Or.inl (by norm_num)),
    integral_id,
    integral_rpow (Or.inl (by norm_num)),
    integral_pow]
  have h1 : (h ^ 2) ^ ((1 : ℝ) / 2 + 1) = h ^ 3 := by
    simpa only [Nat.cast_one] using rpow_sq_mul_nat hh 1
  have h3 : (h ^ 2) ^ ((3 : ℝ) / 2 + 1) = h ^ 5 := by
    simpa only [Nat.cast_ofNat] using rpow_sq_mul_nat hh 3
  have hz1 : (0 : ℝ) ^ ((1 : ℝ) / 2 + 1) = 0 := Real.zero_rpow (by norm_num)
  have hz3 : (0 : ℝ) ^ ((3 : ℝ) / 2 + 1) = 0 := Real.zero_rpow (by norm_num)
  rw [h1, h3, hz1, hz3]
  simp only [sub_zero, smul_eq_mul, zero_pow (by norm_num : 2 + 1 ≠ 0)]
  norm_num
  ring

/-- The unique positive scale constant $h_{3,*} = 90^{1/6}$ normalizing Rost's 3D limit-shape
volume to $1$. -/
noncomputable def rost3DUnitVolumeConst : ℝ :=
  (90 : ℝ) ^ ((1 : ℝ) / 6)

/-- Unfolding formula for `ProbabilityTheory.rost3DUnitVolumeConst`. -/
lemma rost3DUnitVolumeConst_def : rost3DUnitVolumeConst = (90 : ℝ) ^ ((1 : ℝ) / 6) :=
  rfl

/-- Positivity of `ProbabilityTheory.rost3DUnitVolumeConst`. -/
theorem rost3DUnitVolumeConst_pos : 0 < rost3DUnitVolumeConst := by
  rw [rost3DUnitVolumeConst_def]
  positivity

/-- Sixth power identity: `rost3DUnitVolumeConst ^ 6 = 90`. -/
@[simp, grind =]
theorem rost3DUnitVolumeConst_pow_six : rost3DUnitVolumeConst ^ 6 = 90 := by
  rw [rost3DUnitVolumeConst_def, ← Real.rpow_natCast,
    ← Real.rpow_mul (by norm_num : (0 : ℝ) ≤ 90)]
  norm_num

/-- Among nonnegative scales $h \ge 0$, Rost's 3D limit-shape volume equals $1$ if and only if
$h = 90^{1/6}$. -/
theorem rost3DVolumeIntegral_eq_one_iff {h : ℝ} (hh : 0 ≤ h) :
    rost3DVolumeIntegral h = 1 ↔ h = rost3DUnitVolumeConst := by
  rw [rost3DVolumeIntegral_eq hh]
  constructor
  · intro h1
    have hpow : h ^ 6 = rost3DUnitVolumeConst ^ 6 := by
      rw [rost3DUnitVolumeConst_pow_six]
      linarith
    exact (pow_left_inj₀ hh rost3DUnitVolumeConst_pos.le (by norm_num)).mp hpow
  · rintro rfl
    rw [rost3DUnitVolumeConst_pow_six]
    norm_num

/-- At scale $h_{3,*} = 90^{1/6}$, Rost's 3D limit-shape region has unit volume $1$. -/
@[simp, grind =]
theorem rost3DVolumeIntegral_rost3DUnitVolumeConst :
    rost3DVolumeIntegral rost3DUnitVolumeConst = 1 :=
  (rost3DVolumeIntegral_eq_one_iff rost3DUnitVolumeConst_pos.le).mpr rfl

/-- Positive nontrivial witness on $\mathbb{R}^3$: $(1, 1, 1)$ lies on Rost's 3D surface at scale
$3$. -/
theorem exists_onRost3DSurface :
    ∃ (h x y z : ℝ), 0 < h ∧ 0 < x ∧ 0 < y ∧ 0 < z ∧ OnRost3DSurface h x y z :=
  ⟨3, 1, 1, 1, by norm_num, by norm_num, by norm_num, by norm_num,
    by rw [onRost3DSurface_iff]; norm_num⟩

/-- Negative nontrivial witness on $\mathbb{R}^3$: $(1, 1, 4)$ does not lie on Rost's 3D surface at
scale $3$ (since $\sqrt{1} + \sqrt{1} + \sqrt{4} = 4 \ne 3$). -/
theorem exists_not_onRost3DSurface :
    ∃ (h x y z : ℝ), 0 < h ∧ 0 < x ∧ 0 < y ∧ 0 < z ∧ ¬ OnRost3DSurface h x y z := by
  refine ⟨3, 1, 1, 4, by norm_num, by norm_num, by norm_num, by norm_num, ?_⟩
  rw [onRost3DSurface_iff]
  rintro ⟨_, _, _, hsum⟩
  have h4 : Real.sqrt 4 = 2 := by
    rw [show (4 : ℝ) = 2 ^ 2 by norm_num, Real.sqrt_sq (by norm_num)]
  norm_num [h4] at hsum

end Rost3D

end ProbabilityTheory
