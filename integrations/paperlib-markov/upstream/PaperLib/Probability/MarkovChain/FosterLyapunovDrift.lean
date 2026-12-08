/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors' Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use Mathlib 4.33 extended-norm identities and the integral of a constant under the Markov row. -/
module

public import Mathlib.MeasureTheory.Integral.Bochner.Basic
public import Mathlib.Probability.Kernel.Composition.Comp
public import Mathlib.Probability.Kernel.Defs
public import TauCeti.Probability.Process.MarkovChain
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Algebra.Order.Ring.GeomSum
import Mathlib.MeasureTheory.Integral.Lebesgue.Countable
import Mathlib.MeasureTheory.Integral.Lebesgue.Markov
import Mathlib.Probability.Kernel.Composition.IntegralCompProd
import Mathlib.Probability.Kernel.MeasurableIntegral

/-!
# Geometric Foster–Lyapunov Drift for Discrete-Time Markov Kernels

This module formalizes the discrete-time geometric Foster–Lyapunov drift condition for
time-homogeneous Markov transition kernels on a general measurable space, together with the
resulting multi-step geometric expectation bounds along kernel powers and the canonical
Ionescu–Tulcea Markov chain path law, as well as Markov tail concentration bounds.

## Main declarations

* `ProbabilityTheory.Kernel.HasGeometricDrift`: geometric Foster–Lyapunov drift predicate for a
  transition kernel `κ`, nonnegative potential `V`, return set `C`, contraction rate `lam`, and
  additive constant `b`.
* `ProbabilityTheory.Kernel.HasGeometricDrift.integral_le_add`: global one-step bound
  `∫ y, V y ∂κ x ≤ lam * V x + b` across all states `x`.
* `ProbabilityTheory.Kernel.HasGeometricDrift.mono`: monotonicity of geometric drift in the
  contraction rate `lam ∈ [lamMin, 1)`.
* `ProbabilityTheory.Kernel.HasGeometricDrift.integral_pow_le`: multi-step geometric expectation
  bound `∫ y, V y ∂(κ ^ n) x ≤ lam ^ n * V x + b * (1 - lam)⁻¹`.
* `ProbabilityTheory.Kernel.HasGeometricDrift.integral_markovChainLaw_le`: marginal expectation
  bound along `TauCeti.Probability.markovChainLaw (Measure.dirac x) κ`.
* `ProbabilityTheory.Kernel.HasGeometricDrift.prob_ge_le`: Markov tail bound on
  `{w | r ≤ V (w n)}` under `TauCeti.Probability.markovChainLaw (Measure.dirac x) κ`.

## Source correspondence

* S. P. Meyn and R. L. Tweedie, *Markov Chains and Stochastic Stability*, 2nd ed., Cambridge
  University Press, 2009, Chapter 15.
* D. Chatterjee and J. Lygeros, *On stability and performance of stochastic predictive control
  techniques*, IEEE Trans. Automat. Control 60 (2015), no. 2, 509–514, Proposition 1.
-/

open MeasureTheory ProbabilityTheory
open scoped ENNReal

public section

namespace ProbabilityTheory.Kernel

variable {α : Type*} [MeasurableSpace α]

/-- Geometric Foster–Lyapunov drift condition for a transition kernel `κ` with nonnegative
potential `V : α → ℝ`, return set `C : Set α`, contraction rate `lam ∈ [0, 1)`, and additive
constant `b ≥ 0`. -/
def HasGeometricDrift (κ : Kernel α α) (V : α → ℝ) (C : Set α) (lam b : ℝ) : Prop :=
  (∀ x, 0 ≤ V x) ∧ 0 ≤ lam ∧ lam < 1 ∧ 0 ≤ b ∧
    (∀ x ∉ C, Integrable V (κ x) ∧ ∫ y, V y ∂κ x ≤ lam * V x) ∧
    (∀ x ∈ C, Integrable V (κ x) ∧ ∫ y, V y ∂κ x ≤ b)

/-- Unfolding characterization of `HasGeometricDrift`. -/
@[simp]
theorem hasGeometricDrift_iff (κ : Kernel α α) (V : α → ℝ) (C : Set α) (lam b : ℝ) :
    HasGeometricDrift κ V C lam b ↔
      (∀ x, 0 ≤ V x) ∧ 0 ≤ lam ∧ lam < 1 ∧ 0 ≤ b ∧
        (∀ x ∉ C, Integrable V (κ x) ∧ ∫ y, V y ∂κ x ≤ lam * V x) ∧
        (∀ x ∈ C, Integrable V (κ x) ∧ ∫ y, V y ∂κ x ≤ b) :=
  Iff.rfl

namespace HasGeometricDrift

variable {κ : Kernel α α} {V : α → ℝ} {C : Set α} {lam b : ℝ}

/-- The potential `V` is non-negative everywhere under `HasGeometricDrift`. -/
theorem nonneg (h : HasGeometricDrift κ V C lam b) (x : α) : 0 ≤ V x :=
  h.1 x

/-- The contraction rate `lam` is non-negative under `HasGeometricDrift`. -/
theorem lam_nonneg (h : HasGeometricDrift κ V C lam b) : 0 ≤ lam :=
  h.2.1

/-- The contraction rate `lam` is strictly less than `1` under `HasGeometricDrift`. -/
theorem lam_lt_one (h : HasGeometricDrift κ V C lam b) : lam < 1 :=
  h.2.2.1

/-- The additive return-set bound `b` is non-negative under `HasGeometricDrift`. -/
theorem b_nonneg (h : HasGeometricDrift κ V C lam b) : 0 ≤ b :=
  h.2.2.2.1

/-- One-step integrability of `V` under `κ x` for every starting state `x`. -/
theorem integrable_one_step (h : HasGeometricDrift κ V C lam b) (x : α) :
    Integrable V (κ x) := by
  by_cases hx : x ∈ C
  · exact (h.2.2.2.2.2 x hx).1
  · exact (h.2.2.2.2.1 x hx).1

/-- Global one-step Foster–Lyapunov drift bound `∫ y, V y ∂κ x ≤ lam * V x + b` for every `x`. -/
theorem integral_le_add (h : HasGeometricDrift κ V C lam b) (x : α) :
    ∫ y, V y ∂κ x ≤ lam * V x + b := by
  by_cases hx : x ∈ C
  · have hb := (h.2.2.2.2.2 x hx).2
    have hnonneg : 0 ≤ lam * V x := mul_nonneg h.lam_nonneg (h.nonneg x)
    linarith
  · have hlam := (h.2.2.2.2.1 x hx).2
    have hb := h.b_nonneg
    linarith

/-- Monotonicity of `HasGeometricDrift` when relaxing the contraction rate to `lam' ∈ [lam, 1)`. -/
theorem mono (h : HasGeometricDrift κ V C lam b) {lam' : ℝ}
    (hMin : lam ≤ lam') (hLt : lam' < 1) :
    HasGeometricDrift κ V C lam' b := by
  refine ⟨h.1, le_trans h.lam_nonneg hMin, hLt, h.b_nonneg, ?_, h.2.2.2.2.2⟩
  intro x hx
  obtain ⟨hint, hbound⟩ := h.2.2.2.2.1 x hx
  refine ⟨hint, le_trans hbound ?_⟩
  exact mul_le_mul_of_nonneg_right hMin (h.nonneg x)

/-- Simultaneous induction proving `n`-step integrability and the partial geometric sum bound
`∫ y, V y ∂(κ ^ n) x ≤ lam ^ n * V x + b * ∑ j ∈ Finset.range n, lam ^ j`. -/
private theorem integrable_and_integral_pow_le_geom_sum
    (h : HasGeometricDrift κ V C lam b) [IsMarkovKernel κ] (hV : Measurable V) :
    ∀ (n : ℕ) (x : α),
      Integrable V ((κ ^ n) x) ∧
        ∫ y, V y ∂(κ ^ n) x ≤ lam ^ n * V x + b * ∑ j ∈ Finset.range n, lam ^ j
  | 0, x => by
    have h0 : (κ ^ 0) x = Measure.dirac x := by
      rw [pow_zero]
      exact Kernel.id_apply x
    rw [h0]
    have hFin : HasFiniteIntegral V (Measure.dirac x) := by
      rw [HasFiniteIntegral, lintegral_dirac' x hV.enorm]
      exact enorm_lt_top
    refine ⟨⟨hV.aestronglyMeasurable, hFin⟩, ?_⟩
    rw [integral_dirac' V x hV.stronglyMeasurable]
    simp
  | n + 1, x => by
    have ih := integrable_and_integral_pow_le_geom_sum h hV n
    have hpow : (κ ^ (n + 1)) x = ((κ ^ n) ∘ₖ κ) x := by
      rw [pow_succ]
      rfl
    set B : ℝ := b * ∑ j ∈ Finset.range n, lam ^ j
    have hB_nonneg : 0 ≤ B :=
      mul_nonneg h.b_nonneg (Finset.sum_nonneg fun j _ => pow_nonneg h.lam_nonneg j)
    have hInner_nonneg : ∀ y, 0 ≤ ∫ z, V z ∂(κ ^ n) y := fun y =>
      integral_nonneg h.nonneg
    have hInner_le : ∀ y, ∫ z, V z ∂(κ ^ n) y ≤ lam ^ n * V y + B := fun y =>
      (ih y).2
    have hMaj_int : Integrable (fun y => lam ^ n * V y + B) (κ x) :=
      ((h.integrable_one_step x).const_mul (lam ^ n)).add (integrable_const B)
    have hInner_meas : StronglyMeasurable (fun y => ∫ z, V z ∂(κ ^ n) y) :=
      hV.stronglyMeasurable.integral_kernel
    have hInner_int : Integrable (fun y => ∫ z, V z ∂(κ ^ n) y) (κ x) :=
      hMaj_int.mono' hInner_meas.aestronglyMeasurable
        (Filter.Eventually.of_forall fun y => by
          rw [Real.norm_of_nonneg (hInner_nonneg y)]
          exact hInner_le y)
    have hFinite : HasFiniteIntegral V (((κ ^ n) ∘ₖ κ) x) := by
      rw [HasFiniteIntegral, Kernel.lintegral_comp (κ ^ n) κ x hV.enorm]
      have hEq :
          (fun y => ∫⁻ z, ‖V z‖ₑ ∂(κ ^ n) y) =
            fun y => ENNReal.ofReal (∫ z, V z ∂(κ ^ n) y) := by
        funext y
        have hEnorm : (fun z => ‖V z‖ₑ) = fun z => ENNReal.ofReal (V z) := by
          funext z
          rw [Real.enorm_eq_ofReal_abs, abs_of_nonneg (h.nonneg z)]
        rw [hEnorm, ← ofReal_integral_eq_lintegral_ofReal (ih y).1
          (Filter.Eventually.of_forall h.nonneg)]
      rw [hEq, ← ofReal_integral_eq_lintegral_ofReal hInner_int
        (Filter.Eventually.of_forall hInner_nonneg)]
      exact ENNReal.ofReal_lt_top
    have hIntNext : Integrable V (((κ ^ n) ∘ₖ κ) x) :=
      ⟨hV.aestronglyMeasurable, hFinite⟩
    refine ⟨hpow ▸ hIntNext, ?_⟩
    rw [hpow, Kernel.integral_comp hIntNext]
    calc
      ∫ y, ∫ z, V z ∂(κ ^ n) y ∂κ x
        ≤ ∫ y, (lam ^ n * V y + B) ∂κ x :=
          integral_mono hInner_int hMaj_int hInner_le
      _ = lam ^ n * (∫ y, V y ∂κ x) + B := by
          rw [integral_add ((h.integrable_one_step x).const_mul _) (integrable_const B),
            integral_const_mul]
          simp
      _ ≤ lam ^ n * (lam * V x + b) + B :=
          add_le_add_left
            (mul_le_mul_of_nonneg_left (h.integral_le_add x) (pow_nonneg h.lam_nonneg n)) B
      _ = lam ^ (n + 1) * V x + b * ∑ j ∈ Finset.range (n + 1), lam ^ j := by
          rw [Finset.sum_range_succ, pow_succ']
          dsimp [B]
          ring

/-- `n`-step integrability of `V` under `(κ ^ n) x` for a Markov kernel `κ`. -/
theorem integrable_pow (h : HasGeometricDrift κ V C lam b) [IsMarkovKernel κ]
    (hV : Measurable V) (n : ℕ) (x : α) :
    Integrable V ((κ ^ n) x) :=
  (h.integrable_and_integral_pow_le_geom_sum hV n x).1

/-- Multi-step partial geometric sum bound
`∫ y, V y ∂(κ ^ n) x ≤ lam ^ n * V x + b * ∑ j ∈ Finset.range n, lam ^ j`. -/
theorem integral_pow_le_geom_sum (h : HasGeometricDrift κ V C lam b) [IsMarkovKernel κ]
    (hV : Measurable V) (n : ℕ) (x : α) :
    ∫ y, V y ∂(κ ^ n) x ≤ lam ^ n * V x + b * ∑ j ∈ Finset.range n, lam ^ j :=
  (h.integrable_and_integral_pow_le_geom_sum hV n x).2

/-- Closed-form multi-step geometric Foster–Lyapunov drift bound
`∫ y, V y ∂(κ ^ n) x ≤ lam ^ n * V x + b * (1 - lam)⁻¹`. -/
theorem integral_pow_le (h : HasGeometricDrift κ V C lam b) [IsMarkovKernel κ]
    (hV : Measurable V) (n : ℕ) (x : α) :
    ∫ y, V y ∂(κ ^ n) x ≤ lam ^ n * V x + b * (1 - lam)⁻¹ := by
  have h1 : 0 < 1 - lam := sub_pos.mpr h.lam_lt_one
  have hgeom : (∑ j ∈ Finset.range n, lam ^ j) * (1 - lam) = 1 - lam ^ n :=
    geom_sum_mul_neg lam n
  have hle1 : (∑ j ∈ Finset.range n, lam ^ j) * (1 - lam) ≤ 1 := by
    linarith [pow_nonneg h.lam_nonneg n]
  have hsum : ∑ j ∈ Finset.range n, lam ^ j ≤ (1 - lam)⁻¹ := by
    have hmul := mul_le_mul_of_nonneg_right hle1 (inv_nonneg.mpr h1.le)
    rwa [mul_assoc, mul_inv_cancel₀ h1.ne', mul_one, one_mul] at hmul
  exact le_trans (h.integral_pow_le_geom_sum hV n x)
    (add_le_add_right (mul_le_mul_of_nonneg_left hsum h.b_nonneg) _)

/-- Marginal expectation bound along the canonical Markov chain path law started at `x`:
`∫ w, V (w n) ∂markovChainLaw (Measure.dirac x) κ ≤ lam ^ n * V x + b * (1 - lam)⁻¹`. -/
theorem integral_markovChainLaw_le (h : HasGeometricDrift κ V C lam b) [IsMarkovKernel κ]
    (hV : Measurable V) (n : ℕ) (x : α) :
    ∫ w, V (w n) ∂TauCeti.Probability.markovChainLaw (Measure.dirac x) κ ≤
      lam ^ n * V x + b * (1 - lam)⁻¹ := by
  have hmap : (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ).map (fun w => w n) =
      (κ ^ n) x := by
    rw [Measure.markovChainLaw_map_eval, Measure.dirac_bind (Kernel.measurable _)]
  have hint : Integrable V
      ((TauCeti.Probability.markovChainLaw (Measure.dirac x) κ).map (fun w => w n)) := by
    rw [hmap]
    exact h.integrable_pow hV n x
  have heq : ∫ w, V (w n) ∂TauCeti.Probability.markovChainLaw (Measure.dirac x) κ =
      ∫ y, V y ∂(κ ^ n) x := by
    rw [← hmap, integral_map (measurable_pi_apply n).aemeasurable hint.aestronglyMeasurable]
  rw [heq]
  exact h.integral_pow_le hV n x

/-- Markov tail concentration bound along the canonical Markov chain path law started at `x`:
for `r > 0`, `(markovChainLaw (Measure.dirac x) κ).real {w | r ≤ V (w n)}` is bounded by
`(lam ^ n * V x + b * (1 - lam)⁻¹) / r`. -/
theorem prob_ge_le (h : HasGeometricDrift κ V C lam b) [IsMarkovKernel κ]
    (hV : Measurable V) (n : ℕ) (x : α) {r : ℝ} (hr : 0 < r) :
    (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ).real {w | r ≤ V (w n)} ≤
      (lam ^ n * V x + b * (1 - lam)⁻¹) / r := by
  have hmap : (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ).map (fun w => w n) =
      (κ ^ n) x := by
    rw [Measure.markovChainLaw_map_eval, Measure.dirac_bind (Kernel.measurable _)]
  have hint : Integrable (fun w : ℕ → α => V (w n))
      (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) := by
    refine (integrable_map_measure (f := fun w : ℕ → α => w n) (g := V)
      hV.aestronglyMeasurable (measurable_pi_apply n).aemeasurable).mp ?_
    rw [hmap]
    exact h.integrable_pow hV n x
  have hmarkov := mul_meas_ge_le_integral_of_nonneg (f := fun w : ℕ → α => V (w n))
    (Filter.Eventually.of_forall fun w => h.nonneg (w n)) hint r
  rw [le_div_iff₀' hr]
  exact le_trans hmarkov (h.integral_markovChainLaw_le hV n x)

end HasGeometricDrift

end ProbabilityTheory.Kernel
