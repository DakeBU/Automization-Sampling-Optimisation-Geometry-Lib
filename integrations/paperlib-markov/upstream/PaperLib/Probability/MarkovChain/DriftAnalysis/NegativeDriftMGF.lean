/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use 4.33 extended-norm names and explicit indicator membership witnesses. -/
module

public import Mathlib.Analysis.SpecialFunctions.Log.Basic
public import Mathlib.MeasureTheory.Function.ConditionalExpectation.Basic
public import Mathlib.Probability.Process.Adapted

import Mathlib.Analysis.SpecialFunctions.Exponential
import Mathlib.MeasureTheory.Function.ConditionalExpectation.Indicator
import Mathlib.MeasureTheory.Function.ConditionalExpectation.PullOut
import Mathlib.MeasureTheory.Function.ConditionalExpectation.Real
import Mathlib.MeasureTheory.Integral.DominatedConvergence
import TauCeti.Analysis.SpecialFunctions.Exp.QuadraticBound

/-!
# Conditional Exponential Moment and Contraction Bounds for Negative Drift

This module establishes the analytical Taylor remainder bounds, canonical Oliveto–Witt drift
constants (`negDriftAbsMGFBound`, `negDriftQuadConst`, `negDriftParam`), and conditional
exponential moment / one-step contraction inequalities used in
`PaperLib.Probability.MarkovChain.DriftAnalysis.NegativeDrift`.

## Main declarations

* `PaperLib.ProbabilityTheory.exp_sub_one_sub_le_sq_div_two_mul_exp_max_zero`,
  `PaperLib.ProbabilityTheory.abs_exp_sub_one_sub_le_sq_div_two_mul_exp_max_zero`,
  `PaperLib.ProbabilityTheory.exp_mul_sub_one_sub_le_sq_mul_exp_abs`: global quadratic Taylor
  remainder bounds for `Real.exp`.
* `PaperLib.ProbabilityTheory.negDriftAbsMGFBound`,
  `PaperLib.ProbabilityTheory.negDriftQuadConst`,
  `PaperLib.ProbabilityTheory.negDriftParam`: explicit drift constants depending only on `ε` and
  `δ`.
* `PaperLib.ProbabilityTheory.condExp_exp_mul_abs_le_of_tail_bound`,
  `PaperLib.ProbabilityTheory.condExp_exp_sub_succ_le_of_ge_of_tail_bound`,
  `PaperLib.ProbabilityTheory.condExp_exp_mul_sub_one_sub_le_of_tail_bound`,
  `PaperLib.ProbabilityTheory.condExp_exp_sub_succ_le_of_negativeDrift`: conditional exponential
  MGF, boundary overshoot, Taylor remainder, and one-step contraction inequalities under conditional
  jump-tail decay.
-/

public section

open Filter Finset MeasureTheory ProbabilityTheory Set
open scoped ENNReal BigOperators Nat Topology

namespace PaperLib.ProbabilityTheory

/-! ### 1. Exponential quadratic Taylor bounds and explicit drift constants -/

section AnalyticBounds

private lemma exp_sub_one_le_mul_exp (u : ℝ) : Real.exp u - 1 ≤ u * Real.exp u := by
  have hmul : (-u + 1) * Real.exp u ≤ Real.exp (-u) * Real.exp u :=
    mul_le_mul_of_nonneg_right (Real.add_one_le_exp (-u)) (Real.exp_pos u).le
  rw [← Real.exp_add, neg_add_cancel, Real.exp_zero] at hmul; linarith

/-- Global quadratic Taylor upper bound for `Real.exp`: for all `u : ℝ`,
`Real.exp u - 1 - u ≤ (u ^ 2 / 2) * Real.exp (max u 0)`. -/
theorem exp_sub_one_sub_le_sq_div_two_mul_exp_max_zero (u : ℝ) :
    Real.exp u - 1 - u ≤ u ^ 2 / 2 * Real.exp (max u 0) := by
  rcases le_or_gt u 0 with hu | hu
  · rw [max_eq_right hu, Real.exp_zero, mul_one]
    linarith [Real.exp_le_one_add_add_sq_div_two_of_nonpos hu]
  · rw [max_eq_left hu.le]
    have hexp : HasSum (fun n : ℕ ↦ u ^ n / n !) (Real.exp u) := by
      rw [Real.exp_eq_exp_ℝ]; exact NormedSpace.expSeries_div_hasSum_exp u
    have hrem : HasSum (fun n : ℕ ↦ u ^ (n + 2) / (n + 2)!) (Real.exp u - 1 - u) := by
      simpa [Finset.sum_range_succ, sub_sub] using (hasSum_nat_add_iff' 2).mpr hexp
    refine hasSum_le (fun n ↦ ?_) hrem (hexp.mul_left (u ^ 2 / 2))
    have hfac : (2 * n ! : ℝ) ≤ ((n + 2)! : ℝ) := by
      have h2 : 2 ≤ (n + 2) * (n + 1) := by nlinarith
      exact_mod_cast show 2 * n ! ≤ (n + 2)! by
        rw [Nat.factorial_succ, Nat.factorial_succ, ← mul_assoc]; exact Nat.mul_le_mul_right _ h2
    have _hu2 : 0 ≤ u ^ 2 * u ^ n := mul_nonneg (sq_nonneg u) (pow_nonneg hu.le n)
    calc u ^ (n + 2) / ((n + 2)! : ℝ) = (u ^ 2 * u ^ n) / ((n + 2)! : ℝ) := by rw [pow_add]; ring
      _ ≤ (u ^ 2 * u ^ n) / (2 * (n ! : ℝ)) := by gcongr
      _ = u ^ 2 / 2 * (u ^ n / (n ! : ℝ)) := by ring

/-- Absolute-value quadratic Taylor bound for `Real.exp`: for all `u : ℝ`,
`|Real.exp u - 1 - u| ≤ (u ^ 2 / 2) * Real.exp (max u 0)`. -/
theorem abs_exp_sub_one_sub_le_sq_div_two_mul_exp_max_zero (u : ℝ) :
    |Real.exp u - 1 - u| ≤ u ^ 2 / 2 * Real.exp (max u 0) := by
  rw [abs_of_nonneg (by linarith [Real.add_one_le_exp u])]
  exact exp_sub_one_sub_le_sq_div_two_mul_exp_max_zero u

/-- Scaled quadratic Taylor remainder bound: for `0 ≤ α` and `Δ : ℝ`,
`Real.exp (α * Δ) - 1 - α * Δ ≤ (α ^ 2 / 2) * (|Δ| ^ 2 * Real.exp (α * |Δ|))`. -/
theorem exp_mul_sub_one_sub_le_sq_mul_exp_abs {α : ℝ} (hα : 0 ≤ α) (Δ : ℝ) :
    Real.exp (α * Δ) - 1 - α * Δ ≤ α ^ 2 / 2 * (|Δ| ^ 2 * Real.exp (α * |Δ|)) := by
  have hmax : max (α * Δ) 0 ≤ α * |Δ| :=
    max_le (mul_le_mul_of_nonneg_left (le_abs_self Δ) hα) (mul_nonneg hα (abs_nonneg Δ))
  calc Real.exp (α * Δ) - 1 - α * Δ
      ≤ (α * Δ) ^ 2 / 2 * Real.exp (max (α * Δ) 0) :=
          exp_sub_one_sub_le_sq_div_two_mul_exp_max_zero (α * Δ)
    _ ≤ (α * Δ) ^ 2 / 2 * Real.exp (α * |Δ|) := by gcongr
    _ = α ^ 2 / 2 * (|Δ| ^ 2 * Real.exp (α * |Δ|)) := by rw [mul_pow, sq_abs]; ring

/-- Uniform `r`-independent exponential moment bound `C₀(c, δ)` for `exp ((c / r) * |Δ|)`. -/
noncomputable def negDriftAbsMGFBound (c δ : ℝ) : ℝ :=
  Real.exp c + c * Real.exp c * ∑' j : ℕ, (Real.exp c / (1 + δ)) ^ (j + 1)

/-- Definitional unfolding of `negDriftAbsMGFBound`. -/
theorem negDriftAbsMGFBound_def (c δ : ℝ) :
    negDriftAbsMGFBound c δ =
      Real.exp c + c * Real.exp c * ∑' j : ℕ, (Real.exp c / (1 + δ)) ^ (j + 1) := by rfl

/-- At `c = 0`, `negDriftAbsMGFBound 0 δ = 1`. -/
@[simp, grind =]
theorem negDriftAbsMGFBound_zero_left (δ : ℝ) : negDriftAbsMGFBound 0 δ = 1 := by
  simp [negDriftAbsMGFBound_def]

/-- Constant `C₁(c, δ)` controlling the quadratic remainder `E[exp (α * Δ) - 1 - α * Δ | ℱ]`
as `C₁(c, δ) * c ^ 2 / r`. -/
noncomputable def negDriftQuadConst (c δ : ℝ) : ℝ :=
  (Real.exp c + ∑' j : ℕ, ((j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1))) / 2

/-- Definitional unfolding of `negDriftQuadConst`. -/
theorem negDriftQuadConst_def (c δ : ℝ) :
    negDriftQuadConst c δ = (Real.exp c +
      ∑' j : ℕ, ((j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1))) / 2 := by rfl

private lemma exp_div_one_add_lt_one {c δ : ℝ} (hδ : 0 < δ) (hc : c ≤ Real.log (1 + δ) / 2) :
    Real.exp c / (1 + δ) < 1 :=
  (div_lt_one (by linarith)).mpr ((Real.exp_le_exp.mpr hc).trans_lt
    ((Real.exp_lt_exp.mpr (div_lt_self (Real.log_pos (by linarith)) one_lt_two)).trans_eq
      (Real.exp_log (by linarith))))

private lemma summable_exp_div_one_add_succ {c δ : ℝ} (hδ : 0 < δ)
    (hc : c ≤ Real.log (1 + δ) / 2) :
    Summable fun j : ℕ ↦ (Real.exp c / (1 + δ)) ^ (j + 1) :=
  (summable_nat_add_iff 1).mpr
    (summable_geometric_of_lt_one (by positivity) (exp_div_one_add_lt_one hδ hc))

private lemma summable_sq_exp_div_one_add_succ {c δ : ℝ} (hδ : 0 < δ)
    (hc : c ≤ Real.log (1 + δ) / 2) :
    Summable fun j : ℕ ↦ (j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1) := by
  have hnorm : ‖Real.exp c / (1 + δ)‖ < 1 := by
    rw [Real.norm_of_nonneg (by positivity)]; exact exp_div_one_add_lt_one hδ hc
  have hs := ((summable_pow_mul_geometric_of_norm_lt_one 2 hnorm).add
    ((summable_pow_mul_geometric_of_norm_lt_one 1 hnorm).mul_left 4)).add
    ((summable_pow_mul_geometric_of_norm_lt_one 0 hnorm).mul_left 4)
  refine (hs.mul_left (Real.exp c ^ 2 / (1 + δ))).congr fun j ↦ ?_
  have hexp : Real.exp (c * (j + 2)) = Real.exp c ^ 2 * (Real.exp c) ^ j := by
    rw [show c * ((j : ℝ) + 2) = ((2 : ℕ) : ℝ) * c + (j : ℕ) * c by push_cast; ring,
      Real.exp_add, Real.exp_nat_mul, Real.exp_nat_mul]
  rw [hexp, pow_one, pow_zero, one_mul, div_pow]; field_simp [show (1 + δ) ≠ 0 by linarith]; ring

/-- For `0 ≤ c` and `0 < δ`, `1 ≤ negDriftAbsMGFBound c δ`. -/
theorem one_le_negDriftAbsMGFBound {c δ : ℝ} (hc : 0 ≤ c) (hδ : 0 < δ) :
    1 ≤ negDriftAbsMGFBound c δ := by
  rw [negDriftAbsMGFBound_def]
  have hts : 0 ≤ c * Real.exp c * ∑' j : ℕ, (Real.exp c / (1 + δ)) ^ (j + 1) :=
    mul_nonneg (mul_nonneg hc (Real.exp_pos c).le) (tsum_nonneg fun _ ↦ by positivity)
  linarith [Real.one_le_exp hc]

/-- For `0 ≤ c` and `0 < δ`, `0 < negDriftAbsMGFBound c δ`. -/
theorem negDriftAbsMGFBound_pos {c δ : ℝ} (hc : 0 ≤ c) (hδ : 0 < δ) :
    0 < negDriftAbsMGFBound c δ := lt_of_lt_of_le one_pos (one_le_negDriftAbsMGFBound hc hδ)

/-- For all `c` and `δ > 0`, `0 < negDriftQuadConst c δ`. -/
theorem negDriftQuadConst_pos (c : ℝ) {δ : ℝ} (hδ : 0 < δ) : 0 < negDriftQuadConst c δ := by
  rw [negDriftQuadConst_def]
  have hts : 0 ≤ ∑' j : ℕ, (j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1) :=
    tsum_nonneg fun _ ↦ by positivity
  linarith [Real.exp_pos c]

private lemma negDriftQuadConst_mono {c₁ c₂ δ : ℝ} (hδ : 0 < δ) (hc : c₁ ≤ c₂)
    (hc₂ : c₂ ≤ Real.log (1 + δ) / 2) : negDriftQuadConst c₁ δ ≤ negDriftQuadConst c₂ δ := by
  rw [negDriftQuadConst_def, negDriftQuadConst_def]
  have hts := (summable_sq_exp_div_one_add_succ hδ (hc.trans hc₂)).tsum_le_tsum
    (fun j ↦ by gcongr) (summable_sq_exp_div_one_add_succ hδ hc₂)
  linarith [Real.exp_le_exp.mpr hc]

/-- Canonical scaling constant `c = negDriftParam ε δ` depending only on `ε` and `δ`. -/
noncomputable def negDriftParam (ε δ : ℝ) : ℝ :=
  min (Real.log (1 + δ) / 2) (ε / (2 * negDriftQuadConst (Real.log (1 + δ) / 2) δ))

/-- Definitional unfolding of `negDriftParam`. -/
theorem negDriftParam_def (ε δ : ℝ) :
    negDriftParam ε δ =
      min (Real.log (1 + δ) / 2) (ε / (2 * negDriftQuadConst (Real.log (1 + δ) / 2) δ)) := by
  rfl

/-- At `ε = 0` and `0 ≤ δ`, `negDriftParam 0 δ = 0`. -/
@[simp, grind =]
theorem negDriftParam_zero_left {δ : ℝ} (hδ : 0 ≤ δ) : negDriftParam 0 δ = 0 := by
  rw [negDriftParam_def, zero_div]
  exact min_eq_right (div_nonneg (Real.log_nonneg (by linarith)) two_pos.le)

/-- At `δ = 0` and `0 ≤ ε`, `negDriftParam ε 0 = 0`. -/
@[simp, grind =]
theorem negDriftParam_zero_right {ε : ℝ} (hε : 0 ≤ ε) : negDriftParam ε 0 = 0 := by
  rw [negDriftParam_def, add_zero, Real.log_one, zero_div]
  have hq : 0 ≤ negDriftQuadConst 0 0 := by
    rw [negDriftQuadConst_def]
    exact div_nonneg (add_nonneg (Real.exp_pos 0).le (tsum_nonneg fun _ ↦ by positivity))
      two_pos.le
  exact min_eq_left (div_nonneg hε (mul_nonneg two_pos.le hq))

/-- For `0 < ε` and `0 < δ`, `0 < negDriftParam ε δ`. -/
theorem negDriftParam_pos {ε δ : ℝ} (hε : 0 < ε) (hδ : 0 < δ) : 0 < negDriftParam ε δ := by
  rw [negDriftParam_def]
  exact lt_min (div_pos (Real.log_pos (by linarith)) two_pos)
    (div_pos hε (mul_pos two_pos (negDriftQuadConst_pos _ hδ)))

/-- `negDriftParam ε δ ≤ Real.log (1 + δ) / 2`. -/
theorem negDriftParam_le_half_log (ε δ : ℝ) : negDriftParam ε δ ≤ Real.log (1 + δ) / 2 := by
  rw [negDriftParam_def]; exact min_le_left _ _

/-- `negDriftQuadConst (negDriftParam ε δ) δ * negDriftParam ε δ ≤ ε / 2` for `0 < ε, 0 < δ`. -/
theorem negDriftQuadConst_mul_negDriftParam_le {ε δ : ℝ} (hε : 0 < ε) (hδ : 0 < δ) :
    negDriftQuadConst (negDriftParam ε δ) δ * negDriftParam ε δ ≤ ε / 2 := by
  set θ := Real.log (1 + δ) / 2; set c := negDriftParam ε δ
  have hq_pos : 0 < negDriftQuadConst θ δ := negDriftQuadConst_pos θ hδ
  have hmono : negDriftQuadConst c δ ≤ negDriftQuadConst θ δ :=
    negDriftQuadConst_mono hδ (negDriftParam_le_half_log ε δ) le_rfl
  calc negDriftQuadConst c δ * c
      ≤ negDriftQuadConst θ δ * c := mul_le_mul_of_nonneg_right hmono (negDriftParam_pos hε hδ).le
    _ ≤ negDriftQuadConst θ δ * (ε / (2 * negDriftQuadConst θ δ)) :=
        mul_le_mul_of_nonneg_left (min_le_right _ _) hq_pos.le
    _ = ε / 2 := by field_simp [hq_pos.ne']

end AnalyticBounds

/-! ### 2. Conditional exponential MGF and one-step contraction bounds -/

section TailMGF

variable {Ω : Type*} {m m0 : MeasurableSpace Ω} {μ : Measure Ω}

private lemma ae_le_of_forall_setIntegral_le_of_stronglyMeasurable
    (hm : m ≤ m0) {u v : Ω → ℝ} (hu_m : StronglyMeasurable[m] u) (hv_m : StronglyMeasurable[m] v)
    (hu_int : Integrable u μ) (hv_int : Integrable v μ)
    (hset : ∀ s : Set Ω, MeasurableSet[m] s → ∫ x in s, u x ∂μ ≤ ∫ x in s, v x ∂μ) :
    u ≤ᵐ[μ] v := by
  let A : Set Ω := {x | v x < u x}
  have hA_m : MeasurableSet[m] A := measurableSet_lt hv_m.measurable hu_m.measurable
  have hA : MeasurableSet A := hm A hA_m
  have hsub_nn : 0 ≤ᵐ[μ.restrict A] (u - v) := by
    filter_upwards [ae_restrict_mem hA] with x hx using sub_nonneg.mpr (le_of_lt hx)
  have hsub_le : ∫ x in A, (u - v) x ∂μ ≤ 0 := by
    change ∫ x in A, (u x - v x) ∂μ ≤ 0
    rw [integral_sub hu_int.integrableOn hv_int.integrableOn]; linarith [hset A hA_m]
  have hzero : (u - v) =ᵐ[μ.restrict A] 0 :=
    (integral_eq_zero_iff_of_nonneg_ae hsub_nn (hu_int.integrableOn.sub hv_int.integrableOn)).mp
      (le_antisymm hsub_le (integral_nonneg_of_ae hsub_nn))
  have hnull : μ A = 0 := by
    by_contra hne
    have hAE : (μ.restrict A) {x | x ∈ A ∧ (u - v) x = 0} = 0 := by
      have hsub_empty : {x | x ∈ A ∧ (u - v) x = 0} = ∅ := by
        ext x; simp only [Set.mem_ofPred_eq, Set.mem_empty_iff_false, iff_false]
        rintro ⟨hxA, hxz⟩; exact absurd (sub_eq_zero.mp hxz) (ne_of_gt hxA)
      rw [hsub_empty, measure_empty]
    have huniv : μ.restrict A Set.univ = 0 :=
      (Set.union_compl_self {x | x ∈ A ∧ (u - v) x = 0}) ▸
        measure_union_null hAE (ae_iff.mp ((ae_restrict_mem hA).and hzero))
    rw [Measure.restrict_apply_univ] at huniv; exact hne huniv
  rw [EventuallyLE, ae_iff]; convert hnull using 2; ext x; simp [A]

private lemma integrable_and_condExp_range_sum {f : ℕ → Ω → ℝ}
    (hf : ∀ j, Integrable (f j) μ) (N : ℕ) :
    Integrable (∑ j ∈ Finset.range N, f j) μ ∧
      μ[∑ j ∈ Finset.range N, f j | m] =ᵐ[μ] ∑ j ∈ Finset.range N, μ[f j | m] := by
  induction N with
  | zero => simp [condExp_zero]
  | succ N ih =>
    rw [Finset.sum_range_succ, Finset.sum_range_succ]
    exact ⟨ih.1.add (hf N), (condExp_add ih.1 (hf N) m).trans (ih.2.add EventuallyEq.rfl)⟩

private lemma integrable_and_condExp_le_of_tail_bound [IsProbabilityMeasure μ]
    (hm : m ≤ m0) {E : Set Ω} (hE : MeasurableSet[m] E)
    {U : Ω → ℝ} (hU_meas : Measurable U) (hU_nn : ∀ ω, 0 ≤ U ω)
    {r δ : ℝ} (h_tail : ∀ j : ℕ,
      E.indicator (μ[{ω | (j : ℝ) ≤ U ω}.indicator (1 : Ω → ℝ) | m]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j)
    {psi : ℝ → ℝ} (hpsi_meas : Measurable psi) (hpsi_nn : ∀ x, 0 ≤ x → 0 ≤ psi x)
    {w : ℕ → ℝ} (hw0 : 0 ≤ w 0) (hw_mono : Monotone w) (hpsi_le : ∀ x, 0 ≤ x → psi x ≤ w ⌊x⌋₊)
    {B : ℝ} (hB_bound : ∀ N : ℕ,
      w 0 + ∑ j ∈ Finset.range N, (w (j + 1) - w j) * (r / (1 + δ) ^ (j + 1)) ≤ B) :
    Integrable (E.indicator (fun ω ↦ psi (U ω))) μ ∧
      μ[E.indicator (fun ω ↦ psi (U ω)) | m] ≤ᵐ[μ] E.indicator (fun _ ↦ B) := by
  have hB_nn : 0 ≤ B := hw0.trans (by simpa using hB_bound 0)
  have hE0 : MeasurableSet E := hm E hE
  let g : Ω → ℝ := E.indicator (fun ω ↦ psi (U ω))
  let g_trunc : ℕ → Ω → ℝ := fun N ↦ (E ∩ {ω | U ω < (N : ℝ)}).indicator (fun ω ↦ psi (U ω))
  let indU : ℕ → Ω → ℝ := fun j ↦ ({ω | ((j + 1 : ℕ) : ℝ) ≤ U ω}).indicator (1 : Ω → ℝ)
  let T_fun : ℕ → Ω → ℝ := fun N ↦
    E.indicator (fun _ ↦ w 0) + ∑ j ∈ Finset.range N, (w (j + 1) - w j) • E.indicator (indU j)
  have hindU_int : ∀ j, Integrable (indU j) μ := fun j ↦
    (integrable_const (1 : ℝ)).indicator (measurableSet_Ici.preimage hU_meas)
  have hgt_nn : ∀ N ω, 0 ≤ g_trunc N ω := fun N ω ↦
    Set.indicator_nonneg (fun _ _ ↦ hpsi_nn _ (hU_nn _)) ω
  have hgt_le_g : ∀ N ω, g_trunc N ω ≤ g ω := fun N ω ↦ by
    by_cases hω : ω ∈ E
    · by_cases hN : U ω < (N : ℝ)
      · simp [g_trunc, g, hω, hN]
      · simp only [g_trunc, g, Set.indicator_of_notMem (show ω ∉ E ∩ {ω | U ω < (N : ℝ)} from
          fun h ↦ hN h.2), Set.indicator_of_mem hω]; exact hpsi_nn _ (hU_nn ω)
    · simp [g_trunc, g, hω]
  have hgt_le_T : ∀ N ω, g_trunc N ω ≤ T_fun N ω := fun N ω ↦ by
    by_cases hω : ω ∈ E ∩ {ω | U ω < (N : ℝ)}
    · have hk_lt : ⌊U ω⌋₊ < N := (Nat.floor_lt (hU_nn ω)).mpr hω.2
      have hsum_ge : ∑ j ∈ Finset.range ⌊U ω⌋₊, (w (j + 1) - w j) ≤
          ∑ j ∈ Finset.range N, (w (j + 1) - w j) * indU j ω := by
        have hcongr : ∑ j ∈ Finset.range ⌊U ω⌋₊, (w (j + 1) - w j) =
            ∑ j ∈ Finset.range ⌊U ω⌋₊, (w (j + 1) - w j) * indU j ω :=
          Finset.sum_congr rfl fun j hj ↦ by
            have hj_le := (Nat.le_floor_iff (hU_nn ω)).mp (Finset.mem_range.mp hj)
            dsimp only [indU]
            rw [Set.indicator_of_mem (show ω ∈ {ω | ((j + 1 : ℕ) : ℝ) ≤ U ω} from hj_le),
              Pi.one_apply, mul_one]
        exact hcongr.trans_le (Finset.sum_le_sum_of_subset_of_nonneg (Finset.range_mono hk_lt.le)
          fun j _ _ ↦ mul_nonneg (sub_nonneg.mpr (hw_mono (Nat.le_succ j)))
            (Set.indicator_nonneg (fun _ _ ↦ zero_le_one) _))
      have htel : w 0 + ∑ j ∈ Finset.range ⌊U ω⌋₊, (w (j + 1) - w j) = w ⌊U ω⌋₊ := by
        rw [Finset.sum_range_sub (fun j ↦ w j) ⌊U ω⌋₊]; ring
      dsimp only [g_trunc, T_fun]
      simp only [Set.indicator_of_mem hω, Pi.add_apply, Finset.sum_apply, Pi.smul_apply,
        smul_eq_mul, Set.indicator_of_mem hω.1]
      exact (hpsi_le (U ω) (hU_nn ω)).trans (by linarith [htel, hsum_ge])
    · simp only [g_trunc, Set.indicator_of_notMem hω, T_fun, Pi.add_apply, Finset.sum_apply,
        Pi.smul_apply, smul_eq_mul]
      exact add_nonneg (Set.indicator_nonneg (fun _ _ ↦ hw0) _) (Finset.sum_nonneg fun j _ ↦
        mul_nonneg (sub_nonneg.mpr (hw_mono (Nat.le_succ j)))
          (Set.indicator_nonneg (fun _ _ ↦ Set.indicator_nonneg (fun _ _ ↦ zero_le_one) _) _))
  have hgt_meas : ∀ N, Measurable (g_trunc N) := fun N ↦
    (hpsi_meas.comp hU_meas).indicator (hE0.inter (measurableSet_Iio.preimage hU_meas))
  have hgt_int : ∀ N, Integrable (g_trunc N) μ := fun N ↦
    Integrable.of_bound (hgt_meas N).aestronglyMeasurable (w N) (Eventually.of_forall fun ω ↦ by
      rw [Real.norm_of_nonneg (hgt_nn N ω)]
      by_cases hω : ω ∈ E ∩ {ω | U ω < (N : ℝ)}
      · simp only [g_trunc, Set.indicator_of_mem hω]
        exact (hpsi_le (U ω) (hU_nn ω)).trans (hw_mono ((Nat.floor_lt (hU_nn ω)).mpr hω.2).le)
      · simp only [g_trunc, Set.indicator_of_notMem hω]; exact hw0.trans (hw_mono (Nat.zero_le N)))
  have hterm_int : ∀ j, Integrable ((w (j + 1) - w j) • E.indicator (indU j)) μ := fun j ↦
    ((hindU_int j).indicator hE0).smul (w (j + 1) - w j)
  have hT_int : ∀ N, Integrable (T_fun N) μ := fun N ↦
    ((integrable_const (w 0)).indicator hE0).add
      (integrable_and_condExp_range_sum (m := m) hterm_int N).1
  have hT_ce : ∀ N, μ[T_fun N | m] ≤ᵐ[μ] E.indicator (fun _ ↦ B) := fun N ↦ by
    have hbase : μ[E.indicator (fun _ ↦ w 0) | m] = E.indicator (fun _ ↦ w 0) :=
      condExp_of_stronglyMeasurable hm (stronglyMeasurable_const.indicator hE)
        ((integrable_const (w 0)).indicator hE0)
    have hsum_pair := integrable_and_condExp_range_sum (m := m) hterm_int N
    have hsum_smul : (∑ j ∈ Finset.range N, μ[(w (j + 1) - w j) • E.indicator (indU j) | m]) =ᵐ[μ]
        ∑ j ∈ Finset.range N, (w (j + 1) - w j) • μ[E.indicator (indU j) | m] := by
      have hball : ∀ᵐ ω ∂μ, ∀ j ∈ Finset.range N,
          μ[(w (j + 1) - w j) • E.indicator (indU j) | m] ω =
            ((w (j + 1) - w j) • μ[E.indicator (indU j) | m]) ω :=
        (ae_ball_iff (Finset.countable_toSet (Finset.range N))).mpr fun j _ ↦
          condExp_smul (w (j + 1) - w j) (E.indicator (indU j)) m
      filter_upwards [hball] with ω hω; simp only [Finset.sum_apply]; exact Finset.sum_congr rfl hω
    have hadd_ce : μ[T_fun N | m] =ᵐ[μ] E.indicator (fun _ ↦ w 0) +
        ∑ j ∈ Finset.range N, (w (j + 1) - w j) • μ[E.indicator (indU j) | m] := by
      have hadd := condExp_add ((integrable_const (w 0)).indicator hE0) hsum_pair.1 m
      rw [hbase] at hadd; exact hadd.trans (EventuallyEq.rfl.add (hsum_pair.2.trans hsum_smul))
    have hball_le : ∀ᵐ ω ∂μ, ∀ j ∈ Finset.range N,
        μ[E.indicator (indU j) | m] ω ≤ E.indicator (fun _ ↦ r / (1 + δ) ^ (j + 1)) ω := by
      refine (ae_ball_iff (Finset.countable_toSet (Finset.range N))).mpr fun j _ ↦ ?_
      filter_upwards [condExp_indicator (hindU_int j) hE, h_tail (j + 1)] with ω hω1 hω2
      rw [hω1]; by_cases hωE : ω ∈ E
      · simp only [Set.indicator_of_mem hωE] at hω2 ⊢; exact hω2
      · simp [Set.indicator_of_notMem hωE]
    filter_upwards [hadd_ce, hball_le] with ω hω1 hω2
    rw [hω1]; simp only [Pi.add_apply, Finset.sum_apply, Pi.smul_apply, smul_eq_mul]
    by_cases hωE : ω ∈ E
    · simp only [Set.indicator_of_mem hωE] at hω2 ⊢
      refine (add_le_add le_rfl (Finset.sum_le_sum fun j hj ↦ mul_le_mul_of_nonneg_left
        (hω2 j hj) (sub_nonneg.mpr (hw_mono (Nat.le_succ j))))).trans (hB_bound N)
    · simp only [Set.indicator_of_notMem hωE, zero_add]
      exact Finset.sum_nonpos fun j hj ↦ mul_nonpos_of_nonneg_of_nonpos
        (sub_nonneg.mpr (hw_mono (Nat.le_succ j)))
        (by simpa [Set.indicator_of_notMem hωE] using hω2 j hj)
  have hint_gt_le_B : ∀ N, ∫ ω, g_trunc N ω ∂μ ≤ B := fun N ↦
    (integral_mono (hgt_int N) (hT_int N) (hgt_le_T N)).trans
      ((integral_condExp hm).symm.trans_le ((integral_mono_ae integrable_condExp
        ((integrable_const B).indicator hE0) (hT_ce N)).trans
        ((integral_mono ((integrable_const B).indicator hE0) (integrable_const B)
          (fun ω ↦ Set.indicator_le_self' (fun _ _ ↦ hB_nn) ω)).trans (by simp))))
  have hgt_mono : Monotone fun N ω ↦ (‖g_trunc N ω‖ₑ) := fun N₁ N₂ hN ω ↦ by
    dsimp only; rw [Real.enorm_eq_ofReal_abs, Real.enorm_eq_ofReal_abs,
      abs_of_nonneg (hgt_nn N₁ ω), abs_of_nonneg (hgt_nn N₂ ω)]
    refine ENNReal.ofReal_le_ofReal ?_
    by_cases hω : ω ∈ E ∩ {ω | U ω < (N₁ : ℝ)}
    · have hω2 : ω ∈ E ∩ {ω | U ω < (N₂ : ℝ)} :=
        ⟨hω.1, (show U ω < (N₁ : ℝ) from hω.2).trans_le (Nat.cast_le.mpr hN)⟩
      simp [g_trunc, Set.indicator_of_mem hω, Set.indicator_of_mem hω2]
    · simp only [g_trunc, Set.indicator_of_notMem hω]; exact hgt_nn N₂ ω
  have hsup_eq : ∀ ω, (⨆ N : ℕ, ‖g_trunc N ω‖ₑ) = ‖g ω‖ₑ := fun ω ↦ by
    refine le_antisymm (iSup_le fun N ↦ ?_) ?_
    · rw [Real.enorm_eq_ofReal_abs, Real.enorm_eq_ofReal_abs, abs_of_nonneg (hgt_nn N ω),
        abs_of_nonneg (Set.indicator_nonneg (fun _ _ ↦ hpsi_nn _ (hU_nn _)) ω)]
      exact ENNReal.ofReal_le_ofReal (hgt_le_g N ω)
    · obtain ⟨N, hN⟩ := exists_nat_gt (U ω)
      refine le_iSup_of_le N ?_; by_cases hωE : ω ∈ E <;> simp [g_trunc, g, hωE, hN]
  have hg_lint : ∫⁻ ω, ‖g ω‖ₑ ∂μ < ⊤ := by
    rw [(lintegral_congr fun ω ↦ (hsup_eq ω).symm).trans
      (lintegral_iSup (fun N ↦ (hgt_meas N).enorm) hgt_mono)]
    refine lt_of_le_of_lt (iSup_le fun N ↦ ?_) (ENNReal.ofReal_lt_top (r := B))
    have heq : (fun ω ↦ ‖g_trunc N ω‖ₑ) = fun ω ↦ ENNReal.ofReal (g_trunc N ω) := by
      funext ω; rw [Real.enorm_eq_ofReal_abs, abs_of_nonneg (hgt_nn N ω)]
    rw [heq, ← ofReal_integral_eq_lintegral_ofReal (hgt_int N) (Eventually.of_forall (hgt_nn N))]
    exact ENNReal.ofReal_le_ofReal (hint_gt_le_B N)
  have hg_int : Integrable g μ :=
    ⟨((hpsi_meas.comp hU_meas).indicator hE0).aestronglyMeasurable, hg_lint⟩
  refine ⟨hg_int, ae_le_of_forall_setIntegral_le_of_stronglyMeasurable hm stronglyMeasurable_condExp
    (stronglyMeasurable_const.indicator hE) integrable_condExp ((integrable_const B).indicator hE0)
    fun s hs_m ↦ ?_⟩
  rw [setIntegral_condExp hm hg_int hs_m]
  have htend : Tendsto (fun N ↦ ∫ ω in s, g_trunc N ω ∂μ) atTop (𝓝 (∫ ω in s, g ω ∂μ)) :=
    tendsto_integral_of_dominated_convergence (fun ω ↦ g ω)
      (fun N ↦ (hgt_int N).aestronglyMeasurable.restrict) hg_int.integrableOn
      (fun N ↦ Eventually.of_forall fun ω ↦ by
        rw [Real.norm_of_nonneg (hgt_nn N ω)]; exact hgt_le_g N ω)
      (Eventually.of_forall fun ω ↦ by
        obtain ⟨N₀, hN₀⟩ := exists_nat_gt (U ω)
        refine tendsto_atTop_of_eventually_const (i₀ := N₀) fun N hN ↦ ?_
        have hN' : U ω < (N : ℝ) := hN₀.trans_le (Nat.cast_le.mpr hN)
        by_cases hωE : ω ∈ E <;> simp [g_trunc, g, hωE, hN'])
  exact le_of_tendsto htend (Eventually.of_forall fun N ↦
    (setIntegral_mono_on (hgt_int N).integrableOn (hT_int N).integrableOn (hm s hs_m)
      fun ω _ ↦ hgt_le_T N ω).trans ((setIntegral_condExp hm (hT_int N) hs_m).symm.trans_le
      (setIntegral_mono_ae integrable_condExp.integrableOn
        ((integrable_const B).indicator hE0).integrableOn (hT_ce N))))

/-- Under conditional jump-tail bound `P[|Δ| ≥ j | m] ≤ r / (1 + δ)^j` on an `m`-measurable
event `E`, setting `α = c / r` (`0 < c ≤ log(1 + δ) / 2`, `1 ≤ r`) yields an `r`-independent
exponential moment bound `E[E.indicator (exp (α * |Δ|)) | m] ≤ E.indicator (C₀(c, δ))`. -/
theorem condExp_exp_mul_abs_le_of_tail_bound [IsProbabilityMeasure μ]
    (hm : m ≤ m0) {E : Set Ω} (hE : MeasurableSet[m] E)
    {Δ : Ω → ℝ} (hΔ_meas : Measurable Δ)
    {c δ r : ℝ} (hc0 : 0 < c) (hδ : 0 < δ) (hc_log : c ≤ Real.log (1 + δ) / 2) (hr : 1 ≤ r)
    (h_tail : ∀ j : ℕ,
      E.indicator (μ[{ω | (j : ℝ) ≤ |Δ ω|}.indicator (1 : Ω → ℝ) | m]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j) :
    Integrable (E.indicator (fun ω ↦ Real.exp ((c / r) * |Δ ω|))) μ ∧
      μ[E.indicator (fun ω ↦ Real.exp ((c / r) * |Δ ω|)) | m] ≤ᵐ[μ]
        E.indicator (fun _ ↦ negDriftAbsMGFBound c δ) := by
  have hr_pos : 0 < r := lt_of_lt_of_le zero_lt_one hr
  set α : ℝ := c / r
  have hα_pos : 0 < α := div_pos hc0 hr_pos
  have hα_le_c : α ≤ c := div_le_self hc0.le hr
  have hs := summable_exp_div_one_add_succ hδ hc_log
  refine integrable_and_condExp_le_of_tail_bound hm hE (continuous_abs.measurable.comp hΔ_meas)
    (fun ω ↦ abs_nonneg (Δ ω)) h_tail
    (Real.continuous_exp.comp (continuous_const.mul continuous_id)).measurable
    (fun _ _ ↦ (Real.exp_pos _).le) (w := fun j ↦ Real.exp (α * (j + 1)))
    (Real.exp_pos _).le (fun i j hij ↦ Real.exp_le_exp.mpr (by gcongr))
    (fun x _ ↦ Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left (Nat.lt_floor_add_one x).le
      hα_pos.le)) (B := negDriftAbsMGFBound c δ) fun N ↦ ?_
  rw [negDriftAbsMGFBound_def]
  have h0 : Real.exp (α * (((0 : ℕ) : ℝ) + 1)) ≤ Real.exp c := by
    simpa using Real.exp_le_exp.mpr hα_le_c
  have hterm : ∀ j ∈ Finset.range N,
      (Real.exp (α * ((j + 1 : ℕ) + 1)) - Real.exp (α * (j + 1))) * (r / (1 + δ) ^ (j + 1)) ≤
        c * Real.exp c * (Real.exp c / (1 + δ)) ^ (j + 1) := fun j _ ↦ by
    have hdiff : Real.exp (α * ((j + 1 : ℕ) + 1)) - Real.exp (α * (j + 1)) =
        Real.exp (α * (j + 1)) * (Real.exp α - 1) := by
      push_cast; rw [mul_add, mul_one, Real.exp_add]; ring
    have hexp_j : Real.exp (α * (j + 1)) ≤ (Real.exp c) ^ (j + 1) := by
      rw [← Real.exp_nat_mul]; refine Real.exp_le_exp.mpr ?_
      rw [mul_comm α]; push_cast; exact mul_le_mul_of_nonneg_left hα_le_c (by positivity)
    have hexp1_nn : 0 ≤ Real.exp α - 1 := sub_nonneg.mpr (Real.one_le_exp hα_pos.le)
    have hexp1_le : Real.exp α - 1 ≤ α * Real.exp c :=
      (exp_sub_one_le_mul_exp α).trans
        (mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hα_le_c) hα_pos.le)
    calc (Real.exp (α * ((j + 1 : ℕ) + 1)) - Real.exp (α * (j + 1))) * (r / (1 + δ) ^ (j + 1))
        = Real.exp (α * (j + 1)) * (Real.exp α - 1) * (r / (1 + δ) ^ (j + 1)) := by rw [hdiff]
      _ ≤ (Real.exp c) ^ (j + 1) * (α * Real.exp c) * (r / (1 + δ) ^ (j + 1)) := by gcongr
      _ = c * Real.exp c * (Real.exp c / (1 + δ)) ^ (j + 1) := by
          rw [div_pow, show α = c / r from rfl]; field_simp [hr_pos.ne']
  calc Real.exp (α * (((0 : ℕ) : ℝ) + 1)) + ∑ j ∈ Finset.range N,
          (Real.exp (α * ((j + 1 : ℕ) + 1)) - Real.exp (α * (j + 1))) * (r / (1 + δ) ^ (j + 1))
      ≤ Real.exp c + c * Real.exp c * ∑ j ∈ Finset.range N, (Real.exp c / (1 + δ)) ^ (j + 1) :=
          (add_le_add h0 (Finset.sum_le_sum hterm)).trans_eq (by rw [← Finset.mul_sum])
    _ ≤ Real.exp c + c * Real.exp c * ∑' j : ℕ, (Real.exp c / (1 + δ)) ^ (j + 1) := by
          gcongr; exact hs.sum_le_tsum (Finset.range N) fun j _ ↦ by positivity

/-- **Boundary exponential moment bound under jump-tail decay**: on `{b ≤ Y t}`, for `a < b` and
`α = c / r` (`0 < c ≤ Real.log (1 + δ) / 2`, `1 ≤ r`),
`{ω | b ≤ Y t ω}.indicator (fun ω ↦ exp (α * (b - Y (t + 1) ω)))` is integrable and satisfies
`E[1_{b ≤ Y t} * exp (α * (b - Y (t + 1))) | ℱ t] ≤ 1_{b ≤ Y t} * C₀(c, δ)`. -/
theorem condExp_exp_sub_succ_le_of_ge_of_tail_bound [IsProbabilityMeasure μ]
    {ℱ : Filtration ℕ m0} {Y : ℕ → Ω → ℝ} {a b c δ r : ℝ}
    (hY : StronglyAdapted ℱ Y) (hab : a < b) (hc0 : 0 < c) (hδ : 0 < δ)
    (hc_log : c ≤ Real.log (1 + δ) / 2) (hr : 1 ≤ r) (t : ℕ)
    (h_tail : ∀ j : ℕ, {ω | a < Y t ω}.indicator
      (μ[{ω | (j : ℝ) ≤ |Y (t + 1) ω - Y t ω|}.indicator (1 : Ω → ℝ) | ℱ t]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j) :
    Integrable ({ω | b ≤ Y t ω}.indicator
      (fun ω ↦ Real.exp ((c / r) * (b - Y (t + 1) ω)))) μ ∧
      μ[{ω | b ≤ Y t ω}.indicator
          (fun ω ↦ Real.exp ((c / r) * (b - Y (t + 1) ω))) | ℱ t] ≤ᵐ[μ]
        {ω | b ≤ Y t ω}.indicator (fun _ ↦ negDriftAbsMGFBound c δ) := by
  have hr_pos : 0 < r := lt_of_lt_of_le zero_lt_one hr
  set α : ℝ := c / r
  have hα_pos : 0 < α := div_pos hc0 hr_pos
  set Eb : Set Ω := {ω | b ≤ Y t ω}
  have hEb_m : MeasurableSet[ℱ t] Eb := measurableSet_Ici.preimage (hY t).measurable
  have hEb0 : MeasurableSet Eb := (ℱ.le t) Eb hEb_m
  have hΔ_meas : Measurable (fun ω ↦ Y (t + 1) ω - Y t ω) :=
    ((hY (t + 1)).measurable.mono (ℱ.le (t + 1)) le_rfl).sub
      ((hY t).measurable.mono (ℱ.le t) le_rfl)
  have h_tail_Eb : ∀ j : ℕ,
      Eb.indicator (μ[{ω | (j : ℝ) ≤ |Y (t + 1) ω - Y t ω|}.indicator (1 : Ω → ℝ) | ℱ t]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j := fun j ↦ by
    filter_upwards [h_tail j] with ω hω
    by_cases hωb : ω ∈ Eb
    · rw [Set.indicator_of_mem hωb]; rwa [Set.indicator_of_mem (show ω ∈ {v | a < Y t v} from hab.trans_le hωb)] at hω
    · simp only [Set.indicator_of_notMem hωb]; positivity
  have hmgf := condExp_exp_mul_abs_le_of_tail_bound (ℱ.le t) hEb_m hΔ_meas hc0 hδ hc_log hr
    h_tail_Eb
  have hf_meas : Measurable (Eb.indicator (fun ω ↦ Real.exp (α * (b - Y (t + 1) ω)))) :=
    ((Real.continuous_exp.comp
      (continuous_const.mul (continuous_const.sub continuous_id))).measurable.comp
        ((hY (t + 1)).measurable.mono (ℱ.le (t + 1)) le_rfl)).indicator hEb0
  have hf_le : ∀ ω, Eb.indicator (fun ω ↦ Real.exp (α * (b - Y (t + 1) ω))) ω ≤
      Eb.indicator (fun ω ↦ Real.exp (α * |Y (t + 1) ω - Y t ω|)) ω := fun ω ↦ by
    by_cases hωb : ω ∈ Eb
    · rw [Set.indicator_of_mem hωb, Set.indicator_of_mem hωb]
      refine Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left ?_ hα_pos.le)
      calc b - Y (t + 1) ω ≤ Y t ω - Y (t + 1) ω := sub_le_sub_right hωb _
        _ ≤ |Y (t + 1) ω - Y t ω| := by rw [abs_sub_comm]; exact le_abs_self _
    · simp [Set.indicator_of_notMem hωb]
  have hf_norm_le : ∀ ω, ‖Eb.indicator (fun ω ↦ Real.exp (α * (b - Y (t + 1) ω))) ω‖ ≤
      Eb.indicator (fun ω ↦ Real.exp (α * |Y (t + 1) ω - Y t ω|)) ω := fun ω ↦ by
    have hnn : 0 ≤ Eb.indicator (fun ω ↦ Real.exp (α * (b - Y (t + 1) ω))) ω :=
      Set.indicator_nonneg (fun _ _ ↦ (Real.exp_pos _).le) ω
    rw [Real.norm_of_nonneg hnn]
    exact hf_le ω
  have hf_int : Integrable (Eb.indicator (fun ω ↦ Real.exp (α * (b - Y (t + 1) ω)))) μ :=
    hmgf.1.mono' hf_meas.aestronglyMeasurable (Eventually.of_forall hf_norm_le)
  exact ⟨hf_int, (condExp_mono hf_int hmgf.1 (Eventually.of_forall hf_le)).trans hmgf.2⟩

/-- Quadratic Taylor remainder bound under conditional jump-tail decay:
`E[E.indicator (exp (α * Δ) - 1 - α * Δ) | m] ≤ E.indicator (C₁(c, δ) * c ^ 2 / r)`. -/
theorem condExp_exp_mul_sub_one_sub_le_of_tail_bound [IsProbabilityMeasure μ]
    (hm : m ≤ m0) {E : Set Ω} (hE : MeasurableSet[m] E)
    {Δ : Ω → ℝ} (hΔ_meas : Measurable Δ)
    {c δ r : ℝ} (hc0 : 0 < c) (hδ : 0 < δ) (hc_log : c ≤ Real.log (1 + δ) / 2) (hr : 1 ≤ r)
    (h_tail : ∀ j : ℕ,
      E.indicator (μ[{ω | (j : ℝ) ≤ |Δ ω|}.indicator (1 : Ω → ℝ) | m]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j) :
    Integrable (E.indicator (fun ω ↦ Real.exp ((c / r) * Δ ω) - 1 - (c / r) * Δ ω)) μ ∧
      μ[E.indicator (fun ω ↦ Real.exp ((c / r) * Δ ω) - 1 - (c / r) * Δ ω) | m] ≤ᵐ[μ]
        E.indicator (fun _ ↦ negDriftQuadConst c δ * c ^ 2 / r) := by
  have hr_pos : 0 < r := lt_of_lt_of_le zero_lt_one hr
  set α : ℝ := c / r
  have hα_pos : 0 < α := div_pos hc0 hr_pos
  have hα_le_c : α ≤ c := div_le_self hc0.le hr
  have hs := summable_sq_exp_div_one_add_succ hδ hc_log
  let psi : ℝ → ℝ := fun x ↦ x ^ 2 * Real.exp (α * x)
  have hpsi_meas : Measurable psi :=
    ((continuous_id.pow 2).mul
      (Real.continuous_exp.comp (continuous_const.mul continuous_id))).measurable
  have hquad := integrable_and_condExp_le_of_tail_bound hm hE
    (continuous_abs.measurable.comp hΔ_meas) (fun ω ↦ abs_nonneg (Δ ω)) h_tail hpsi_meas
    (fun x _ ↦ by positivity) (w := fun j ↦ (j + 1 : ℝ) ^ 2 * Real.exp (α * (j + 1)))
    (by positivity) (fun i j hij ↦ by dsimp only; gcongr)
    (fun x _ ↦ by have hlt := Nat.lt_floor_add_one x; dsimp only [psi]; gcongr)
    (B := r * (2 * negDriftQuadConst c δ)) fun N ↦ by
      have h0 : ((0 : ℕ) + 1 : ℝ) ^ 2 * Real.exp (α * ((0 : ℕ) + 1)) ≤ r * Real.exp c := by
        simp only [Nat.cast_zero, zero_add, one_pow, one_mul, mul_one]
        exact (Real.exp_le_exp.mpr hα_le_c).trans (le_mul_of_one_le_left (Real.exp_pos c).le hr)
      have hterm : ∀ j ∈ Finset.range N,
          (((j + 1 : ℕ) + 1 : ℝ) ^ 2 * Real.exp (α * ((j + 1 : ℕ) + 1)) -
            ((j : ℝ) + 1) ^ 2 * Real.exp (α * (j + 1))) * (r / (1 + δ) ^ (j + 1)) ≤
            r * ((j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1)) := fun j _ ↦ by
        have hdiff_le : ((j + 1 : ℕ) + 1 : ℝ) ^ 2 * Real.exp (α * ((j + 1 : ℕ) + 1)) -
            ((j : ℝ) + 1) ^ 2 * Real.exp (α * (j + 1)) ≤
            (j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) := by
          have hnn : 0 ≤ ((j : ℝ) + 1) ^ 2 * Real.exp (α * (j + 1)) := by positivity
          have hexp_le : Real.exp (α * ((j : ℝ) + 2)) ≤ Real.exp (c * (j + 2)) :=
            Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right hα_le_c (by positivity))
          have hmul_le := mul_le_mul_of_nonneg_left hexp_le (sq_nonneg ((j : ℝ) + 2))
          have hsq : ((j : ℝ) + 1 + 1) ^ 2 = ((j : ℝ) + 2) ^ 2 := by ring
          have hadd : α * ((j : ℝ) + 1 + 1) = α * ((j : ℝ) + 2) := by ring
          push_cast; rw [hsq, hadd]; linarith
        exact (mul_le_mul_of_nonneg_right hdiff_le (by positivity)).trans_eq (by ring)
      calc ((0 : ℕ) + 1 : ℝ) ^ 2 * Real.exp (α * ((0 : ℕ) + 1)) + ∑ j ∈ Finset.range N,
              (((j + 1 : ℕ) + 1 : ℝ) ^ 2 * Real.exp (α * ((j + 1 : ℕ) + 1)) -
                ((j : ℝ) + 1) ^ 2 * Real.exp (α * (j + 1))) * (r / (1 + δ) ^ (j + 1))
          ≤ r * Real.exp c + ∑ j ∈ Finset.range N,
              r * ((j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1)) :=
              add_le_add h0 (Finset.sum_le_sum hterm)
        _ = r * (Real.exp c + ∑ j ∈ Finset.range N,
              (j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1)) := by
              rw [← Finset.mul_sum, mul_add]
        _ ≤ r * (2 * negDriftQuadConst c δ) := by
              rw [negDriftQuadConst_def]
              have hdiv : 2 * ((Real.exp c + ∑' j : ℕ,
                  (j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1)) / 2) =
                  Real.exp c + ∑' j : ℕ,
                    (j + 2 : ℝ) ^ 2 * Real.exp (c * (j + 2)) / (1 + δ) ^ (j + 1) := by ring
              rw [hdiv]; gcongr; exact hs.sum_le_tsum (Finset.range N) fun j _ ↦ by positivity
  let f_rem : Ω → ℝ := fun ω ↦ Real.exp (α * Δ ω) - 1 - α * Δ ω
  have hf_meas : Measurable (E.indicator f_rem) :=
    (((Real.continuous_exp.comp (continuous_const.mul continuous_id)).sub continuous_const).sub
      (continuous_const.mul continuous_id)).measurable.comp hΔ_meas |>.indicator (hm E hE)
  have hf_bound : ∀ ω, ‖E.indicator f_rem ω‖ ≤ (α ^ 2 / 2) * E.indicator (fun ω ↦ psi |Δ ω|) ω :=
    fun ω ↦ by
      by_cases hωE : ω ∈ E
      · have hnn : 0 ≤ f_rem ω := by dsimp only [f_rem]; linarith [Real.add_one_le_exp (α * Δ ω)]
        rw [Set.indicator_of_mem hωE, Set.indicator_of_mem hωE, Real.norm_of_nonneg hnn]
        exact exp_mul_sub_one_sub_le_sq_mul_exp_abs hα_pos.le (Δ ω)
      · simp [Set.indicator_of_notMem hωE]
  have hf_int : Integrable (E.indicator f_rem) μ :=
    (hquad.1.const_mul (α ^ 2 / 2)).mono' hf_meas.aestronglyMeasurable
      (Eventually.of_forall hf_bound)
  refine ⟨hf_int, ?_⟩
  have hmono_ce : μ[E.indicator f_rem | m] ≤ᵐ[μ]
      μ[(α ^ 2 / 2) • E.indicator (fun ω ↦ psi |Δ ω|) | m] :=
    condExp_mono hf_int (hquad.1.smul (α ^ 2 / 2)) (Eventually.of_forall fun ω ↦ by
      by_cases hωE : ω ∈ E
      · simp only [Set.indicator_of_mem hωE, Pi.smul_apply, smul_eq_mul]
        exact exp_mul_sub_one_sub_le_sq_mul_exp_abs hα_pos.le (Δ ω)
      · simp [Set.indicator_of_notMem hωE])
  filter_upwards [hmono_ce, condExp_smul (α ^ 2 / 2) (E.indicator (fun ω ↦ psi |Δ ω|)) m, hquad.2]
    with ω h1 h2 h3
  have hle : μ[E.indicator f_rem | m] ω ≤
      (α ^ 2 / 2) * E.indicator (fun _ ↦ r * (2 * negDriftQuadConst c δ)) ω :=
    h1.trans (h2 ▸ mul_le_mul_of_nonneg_left h3 (by positivity))
  by_cases hωE : ω ∈ E
  · simp only [Set.indicator_of_mem hωE] at hle ⊢
    refine hle.trans_eq ?_; dsimp only [α]; field_simp [hr_pos.ne']
  · simpa [Set.indicator_of_notMem hωE] using hle

private lemma integrable_indicator_of_tail_bound [IsProbabilityMeasure μ]
    (hm : m ≤ m0) {E : Set Ω} (hE : MeasurableSet[m] E)
    {Δ : Ω → ℝ} (hΔ_meas : Measurable Δ) {δ r : ℝ} (hδ : 0 < δ) (hr : 1 ≤ r)
    (h_tail : ∀ j : ℕ,
      E.indicator (μ[{ω | (j : ℝ) ≤ |Δ ω|}.indicator (1 : Ω → ℝ) | m]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j) :
    Integrable (E.indicator Δ) μ := by
  set c : ℝ := Real.log (1 + δ) / 2
  have hc0 : 0 < c := div_pos (Real.log_pos (by linarith)) two_pos
  have hα_pos : 0 < c / r := div_pos hc0 (lt_of_lt_of_le zero_lt_one hr)
  have hmgf := (condExp_exp_mul_abs_le_of_tail_bound hm hE hΔ_meas hc0 hδ le_rfl hr h_tail).1
  refine (hmgf.const_mul (c / r)⁻¹).mono' (hΔ_meas.indicator (hm E hE)).aestronglyMeasurable
    (Eventually.of_forall fun ω ↦ ?_)
  by_cases hωE : ω ∈ E
  · rw [Set.indicator_of_mem hωE, Set.indicator_of_mem hωE, Real.norm_eq_abs]
    have h1 := Real.add_one_le_exp (c / r * |Δ ω|)
    calc |Δ ω| = (c / r)⁻¹ * (c / r * |Δ ω|) := by field_simp [hα_pos.ne']
      _ ≤ (c / r)⁻¹ * Real.exp (c / r * |Δ ω|) :=
          mul_le_mul_of_nonneg_left (by linarith) (inv_pos.mpr hα_pos).le
  · simp [Set.indicator_of_notMem hωE]

/-- **One-step exponential contraction under negative drift**: on `{a < Y t < b}`, for
`c = negDriftParam ε δ` and `α = c / r`, the conditional expectation of
`1_{a < Y t < b} * exp (α * (b - Y (t + 1)))` given `ℱ t` is bounded by
`exp (-c * ε / (2 * r)) * 1_{a < Y t < b} * exp (α * (b - Y t))`. -/
theorem condExp_exp_sub_succ_le_of_negativeDrift [IsProbabilityMeasure μ]
    {ℱ : Filtration ℕ m0} {Y : ℕ → Ω → ℝ} {a b ε δ r : ℝ}
    (hY : StronglyAdapted ℱ Y) (hε : 0 < ε) (hδ : 0 < δ) (hr : 1 ≤ r) (t : ℕ)
    (h_drift : {ω | a < Y t ω ∧ Y t ω < b}.indicator (fun _ ↦ ε) ≤ᵐ[μ]
      μ[{ω | a < Y t ω ∧ Y t ω < b}.indicator (fun ω ↦ Y (t + 1) ω - Y t ω) | ℱ t])
    (h_tail : ∀ j : ℕ, {ω | a < Y t ω}.indicator
      (μ[{ω | (j : ℝ) ≤ |Y (t + 1) ω - Y t ω|}.indicator (1 : Ω → ℝ) | ℱ t]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j) :
    Integrable ({ω | a < Y t ω ∧ Y t ω < b}.indicator
      (fun ω ↦ Real.exp ((negDriftParam ε δ / r) * (b - Y (t + 1) ω)))) μ ∧
      μ[{ω | a < Y t ω ∧ Y t ω < b}.indicator
          (fun ω ↦ Real.exp ((negDriftParam ε δ / r) * (b - Y (t + 1) ω))) | ℱ t] ≤ᵐ[μ]
        {ω | a < Y t ω ∧ Y t ω < b}.indicator (fun ω ↦
          Real.exp (-(negDriftParam ε δ * ε / (2 * r))) *
            Real.exp ((negDriftParam ε δ / r) * (b - Y t ω))) := by
  set c : ℝ := negDriftParam ε δ
  have hc0 : 0 < c := negDriftParam_pos hε hδ
  have hr_pos : 0 < r := lt_of_lt_of_le zero_lt_one hr
  set α : ℝ := c / r
  have hα_pos : 0 < α := div_pos hc0 hr_pos
  set E_ab : Set Ω := {ω | a < Y t ω ∧ Y t ω < b}
  have hYt_m : Measurable[ℱ t] (Y t) := (hY t).measurable
  have hEab_m : MeasurableSet[ℱ t] E_ab := measurableSet_Ioo.preimage hYt_m
  have hEab0 : MeasurableSet E_ab := (ℱ.le t) E_ab hEab_m
  let Δ : Ω → ℝ := fun ω ↦ Y t ω - Y (t + 1) ω
  have hΔ_meas : Measurable Δ :=
    (hYt_m.mono (ℱ.le t) le_rfl).sub ((hY (t + 1)).measurable.mono (ℱ.le (t + 1)) le_rfl)
  have h_tail_Eab : ∀ j : ℕ,
      E_ab.indicator (μ[{ω | (j : ℝ) ≤ |Δ ω|}.indicator (1 : Ω → ℝ) | ℱ t]) ≤ᵐ[μ]
        fun _ ↦ r / (1 + δ) ^ j := fun j ↦ by
    have hcongr : {ω | (j : ℝ) ≤ |Δ ω|} = {ω | (j : ℝ) ≤ |Y (t + 1) ω - Y t ω|} := by
      ext ω; simp [Δ, abs_sub_comm]
    rw [hcongr]; filter_upwards [h_tail j] with ω hω
    by_cases hωE : ω ∈ E_ab
    · rw [Set.indicator_of_mem hωE]; rwa [Set.indicator_of_mem (show ω ∈ {v | a < Y t v} from hωE.1)] at hω
    · simp only [Set.indicator_of_notMem hωE]; positivity
  have hΔ_int : Integrable (E_ab.indicator Δ) μ :=
    integrable_indicator_of_tail_bound (ℱ.le t) hEab_m hΔ_meas hδ hr h_tail_Eab
  have hΔ_fwd_int : Integrable (E_ab.indicator (fun ω ↦ Y (t + 1) ω - Y t ω)) μ :=
    hΔ_int.neg.congr (Eventually.of_forall fun ω ↦ by by_cases hωE : ω ∈ E_ab <;> simp [Δ, hωE])
  have hrem := condExp_exp_mul_sub_one_sub_le_of_tail_bound (ℱ.le t) hEab_m hΔ_meas hc0 hδ
    (negDriftParam_le_half_log ε δ) hr h_tail_Eab
  let Z : Ω → ℝ := fun ω ↦ Real.exp (α * Δ ω)
  have hZ_eq : E_ab.indicator Z =
      E_ab.indicator (fun _ ↦ (1 : ℝ)) + α • E_ab.indicator Δ +
        E_ab.indicator (fun ω ↦ Real.exp (α * Δ ω) - 1 - α * Δ ω) := by
    ext ω; by_cases hω : ω ∈ E_ab <;> simp [Z, hω]
  have hZ_int : Integrable (E_ab.indicator Z) μ := by
    rw [hZ_eq]; exact (((integrable_const (1 : ℝ)).indicator hEab0).add (hΔ_int.smul α)).add hrem.1
  have hZ_ce : μ[E_ab.indicator Z | ℱ t] ≤ᵐ[μ]
      E_ab.indicator (fun _ ↦ Real.exp (-(c * ε / (2 * r)))) := by
    have hadd1 := condExp_add
      (((integrable_const (1 : ℝ)).indicator hEab0).add (hΔ_int.smul α)) hrem.1 (ℱ t)
    have hadd2 := condExp_add ((integrable_const (1 : ℝ)).indicator hEab0) (hΔ_int.smul α) (ℱ t)
    have h1_ce : μ[E_ab.indicator (fun _ ↦ (1 : ℝ)) | ℱ t] = E_ab.indicator (fun _ ↦ (1 : ℝ)) :=
      condExp_of_stronglyMeasurable (ℱ.le t) (stronglyMeasurable_const.indicator hEab_m)
        ((integrable_const (1 : ℝ)).indicator hEab0)
    have hneg_ce : μ[E_ab.indicator Δ | ℱ t] =ᵐ[μ]
        - μ[E_ab.indicator (fun ω ↦ Y (t + 1) ω - Y t ω) | ℱ t] := by
      have hneg_Δ : E_ab.indicator Δ = - E_ab.indicator (fun ω ↦ Y (t + 1) ω - Y t ω) := by
        ext ω; by_cases hω : ω ∈ E_ab <;>
          simp [Δ, Set.indicator_of_mem, Set.indicator_of_notMem, hω]
      rw [hneg_Δ]; exact condExp_neg _ (ℱ t)
    have hfwd_ind : μ[E_ab.indicator (fun ω ↦ Y (t + 1) ω - Y t ω) | ℱ t] =ᵐ[μ]
        E_ab.indicator (μ[E_ab.indicator (fun ω ↦ Y (t + 1) ω - Y t ω) | ℱ t]) := by
      have h := condExp_indicator hΔ_fwd_int hEab_m
      rwa [Set.indicator_indicator, Set.inter_self] at h
    have hrem_ind : μ[E_ab.indicator (fun ω ↦ Real.exp (α * Δ ω) - 1 - α * Δ ω) | ℱ t] =ᵐ[μ]
        E_ab.indicator
          (μ[E_ab.indicator (fun ω ↦ Real.exp (α * Δ ω) - 1 - α * Δ ω) | ℱ t]) := by
      have h := condExp_indicator hrem.1 hEab_m; rwa [Set.indicator_indicator, Set.inter_self] at h
    have hqc : negDriftQuadConst c δ * c ^ 2 / r ≤ c * ε / (2 * r) :=
      (show negDriftQuadConst c δ * c ^ 2 / r =
          (negDriftQuadConst c δ * c) * (c / r) by ring).trans_le
        ((mul_le_mul_of_nonneg_right (negDriftQuadConst_mul_negDriftParam_le hε hδ)
          (by positivity)).trans_eq (by ring))
    have hexp_ge : 1 - c / r * ε + negDriftQuadConst c δ * c ^ 2 / r ≤
        Real.exp (-(c * ε / (2 * r))) := by
      have hlin := Real.add_one_le_exp (-(c * ε / (2 * r)))
      have hhalf : c / r * ε - c * ε / (2 * r) = c * ε / (2 * r) := by ring
      linarith
    rw [hZ_eq]
    filter_upwards [hadd1, hadd2, condExp_smul α (E_ab.indicator Δ) (ℱ t), hneg_ce, hfwd_ind,
      hrem_ind, h_drift, hrem.2] with ω hω1 hω2 hω3 hω4 hωf hωr hω5 hω6
    rw [hω1, Pi.add_apply, hω2, Pi.add_apply, h1_ce, hω3, Pi.smul_apply, smul_eq_mul, hω4,
      Pi.neg_apply]
    by_cases hωE : ω ∈ E_ab
    · simp only [Set.indicator_of_mem hωE] at hω5 hω6 ⊢
      have h1 : α * -μ[E_ab.indicator (fun ω ↦ Y (t + 1) ω - Y t ω) | ℱ t] ω ≤ α * (-ε) :=
        mul_le_mul_of_nonneg_left (neg_le_neg hω5) hα_pos.le
      dsimp only [α] at h1 ⊢; linarith
    · rw [hωf, hωr]; simp [Set.indicator_of_notMem hωE]
  let W : Ω → ℝ := E_ab.indicator (fun ω ↦ Real.exp (α * (b - Y t ω)))
  have hW_m : StronglyMeasurable[ℱ t] W :=
    ((Real.continuous_exp.comp
      (continuous_const.mul (continuous_const.sub continuous_id))).measurable.comp
        hYt_m).stronglyMeasurable.indicator hEab_m
  have hW_bound : ∀ ω, ‖W ω‖ ≤ Real.exp (α * (b - a)) := fun ω ↦ by
    dsimp only [W]; by_cases hωE : ω ∈ E_ab
    · rw [Set.indicator_of_mem hωE, Real.norm_of_nonneg (Real.exp_pos _).le]
      exact Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left (sub_le_sub_left hωE.1.le b) hα_pos.le)
    · simp [Set.indicator_of_notMem hωE, (Real.exp_pos _).le]
  have hprod_eq : E_ab.indicator (fun ω ↦ Real.exp (α * (b - Y (t + 1) ω))) =
      W * E_ab.indicator Z := by
    ext ω; by_cases hωE : ω ∈ E_ab
    · simp only [W, Z, Δ, Pi.mul_apply, Set.indicator_of_mem hωE, ← Real.exp_add]; congr 1; ring
    · simp [W, Set.indicator_of_notMem hωE]
  have hprod_int : Integrable (E_ab.indicator (fun ω ↦ Real.exp (α * (b - Y (t + 1) ω)))) μ :=
    hprod_eq ▸ hZ_int.bdd_mul (hW_m.mono (ℱ.le t)).aestronglyMeasurable
      (Eventually.of_forall hW_bound)
  refine ⟨hprod_int, ?_⟩; rw [hprod_eq]
  filter_upwards [condExp_mul_of_stronglyMeasurable_left hW_m (hprod_eq ▸ hprod_int) hZ_int,
    hZ_ce] with ω hω1 hω2
  rw [hω1, Pi.mul_apply]; by_cases hωE : ω ∈ E_ab
  · have hW_nn : 0 ≤ W ω := by simp only [W, Set.indicator_of_mem hωE]; exact (Real.exp_pos _).le
    simpa [W, Set.indicator_of_mem hωE, mul_comm] using mul_le_mul_of_nonneg_left hω2 hW_nn
  · simp [W, Set.indicator_of_notMem hωE]

end TailMGF

end PaperLib.ProbabilityTheory
