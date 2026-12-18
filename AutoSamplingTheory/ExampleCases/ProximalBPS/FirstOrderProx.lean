import AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.TerminalReferenceGradientDescent
import AutoSamplingTheory.TechnicalLemmas.Analysis.GradientDescentOptimalStep
import AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
import Mathlib.Analysis.Complex.ExponentialBounds

/-!
# The proximal solver of Proximal BPS

The estimate (4.4) of arXiv:2609.06905v1. The sampler of Theorem 4.1 needs an approximate proximal
point. Gradient descent on the regularized potential `V_y(x) = V(x) + ‖x - y‖² / (2η)` finds one. For
`β η ≤ 1` the potential `V_y` has a condition number of at most two, and one step with the step size
`2 / (α + β + 2 / η)` reduces the residual `‖y - η ∇V(x) - x‖` by the factor three. The number of
gradient queries is therefore logarithmic in the initial residual.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.FirstOrderProx

open Module
open scoped NNReal
open private regularized_data from
  AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.TerminalReferenceGradientDescent
open private measurable_at_first from
  AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
noncomputable section

/-- A quantity that starts at `r` and is divided by three in every step is at most `s` after
logarithmically many steps. -/
private theorem first_small {r s : ℝ} (hr : 0 ≤ r) (hs : 0 < s) :
    ∃ n : ℕ, (1 / 3 : ℝ) ^ n * r ≤ s ∧ (n : ℝ) + 1 ≤ 2 * (1 + Real.log (1 + r / s)) := by
  have hq : 0 ≤ r / s := div_nonneg hr hs.le
  have hl : 0 ≤ Real.log (1 + r / s) := Real.log_nonneg (by linarith)
  refine ⟨⌈Real.log (1 + r / s)⌉₊, ?_, ?_⟩
  · have h1 : (1 / 3 : ℝ) ^ ⌈Real.log (1 + r / s)⌉₊ ≤ (1 + r / s)⁻¹ := by
      calc (1 / 3 : ℝ) ^ ⌈Real.log (1 + r / s)⌉₊ ≤ Real.exp (-1) ^ ⌈Real.log (1 + r / s)⌉₊ := by
            refine pow_le_pow_left₀ (by norm_num) ?_ _
            rw [Real.exp_neg, one_div]
            exact inv_anti₀ (Real.exp_pos 1) (Real.exp_one_lt_d9.le.trans (by norm_num))
        _ = Real.exp (-(⌈Real.log (1 + r / s)⌉₊ : ℝ)) := by
            rw [← Real.exp_nat_mul]; congr 1; ring
        _ ≤ Real.exp (-Real.log (1 + r / s)) :=
            Real.exp_le_exp.2 (neg_le_neg (Nat.le_ceil _))
        _ = (1 + r / s)⁻¹ := by rw [Real.exp_neg, Real.exp_log (by linarith)]
    calc _ ≤ (1 + r / s)⁻¹ * r := mul_le_mul_of_nonneg_right h1 hr
      _ ≤ s := by
          rw [inv_mul_le_iff₀ (by linarith)]
          have e : (1 + r / s) * s = s + r := by field_simp
          linarith
  · have := Nat.ceil_lt_add_one hl
    linarith

/-- **The estimate (4.4) of arXiv:2609.06905v1**, with `K_prox = 2`. The solver evaluates `∇V` at the
start and at every iterate, and it stops at the first point whose residual is small enough. -/
theorem first_order_prox
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let residual : E → E → ℝ := fun y x => ‖y - η • gradient V x - x‖
    let step : E → E → E := fun y x =>
      x - (2 / ((α : ℝ) + β + 2 / η)) • (gradient V x + η⁻¹ • (x - y))
    let stop : E → E → ℕ := fun y x =>
      sInf {n | residual y ((step y)^[n] x) ≤ Real.sqrt (finrank ℝ E * η)}
    (∀ y x : E, gradient (fun z => V z + ‖z - y‖ ^ 2 / (2 * η)) x = gradient V x + η⁻¹ • (x - y) ∧
      residual y x = η * ‖gradient (fun z => V z + ‖z - y‖ ^ 2 / (2 * η)) x‖) ∧
    (∀ (y x : E) (n : ℕ), residual y ((step y)^[n] x) ≤ (1 / 3) ^ n * residual y x) ∧
    (∀ y x : E, residual y ((step y)^[stop y x] x) ≤ Real.sqrt (finrank ℝ E * η) ∧
      (stop y x : ℝ) + 1 ≤
        2 * (1 + Real.log (1 + residual y x / Real.sqrt (finrank ℝ E * η)))) ∧
    Measurable (fun a : E × E => stop a.1 a.2) ∧
    Measurable (fun a : E × E => (step a.1)^[stop a.1 a.2] a.2) := by
  intro residual step stop
  have hβ : 0 < (β : ℝ) := hα.trans_le (by exact_mod_cast hαβ)
  have hαβ' : (α : ℝ) ≤ β := by exact_mod_cast hαβ
  have hgc : Continuous (gradient V) :=
    AutoSamplingTheory.TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))
  let r : ℝ≥0 := ⟨η⁻¹, inv_nonneg.2 hη.le⟩
  have hfun (y : E) : (fun z : E => V z + ‖z - y‖ ^ 2 / (2 * η)) =
      fun z => V z + (r : ℝ) / 2 * ‖z - y‖ ^ 2 := by
    funext z
    change _ = V z + η⁻¹ / 2 * ‖z - y‖ ^ 2
    field_simp
  have hgrad (y x : E) : gradient (fun z => V z + ‖z - y‖ ^ 2 / (2 * η)) x =
      gradient V x + η⁻¹ • (x - y) := by
    rw [hfun]
    exact (regularized_data hV hH y).2.2.2.1 x
  have hres (y x : E) : residual y x = η * ‖gradient V x + η⁻¹ • (x - y)‖ := by
    have e : y - η • gradient V x - x = -(η • (gradient V x + η⁻¹ • (x - y))) := by
      rw [smul_add, smul_smul, mul_inv_cancel₀ hη.ne', one_smul]; abel
    change ‖y - η • gradient V x - x‖ = _
    rw [e, norm_neg, norm_smul, Real.norm_of_nonneg hη.le]
  -- One step of gradient descent divides the residual by three.
  have hone (y x : E) : residual y (step y x) ≤ 1 / 3 * residual y x := by
    obtain ⟨hF, hsc, -, hg, hu⟩ := regularized_data (r := r) hV hH y
    set F : E → ℝ := fun z => V z + (r : ℝ) / 2 * ‖z - y‖ ^ 2 with hFdef
    have hr : (r : ℝ) = η⁻¹ := rfl
    have hr0 : 0 < (r : ℝ) := inv_pos.2 hη
    have hrβ : (β : ℝ) ≤ r := by rw [hr, le_inv_comm₀ hβ hη, ← one_div, le_div_iff₀ hβ]; linarith
    let h : ℝ := 2 / ((α + r : ℝ) + (β + r))
    have hh : 0 < h := by positivity
    have hT (z : E) : step y z = z - h • gradient F z := by
      have e : (2 : ℝ) / ((α : ℝ) + β + 2 / η) = h := by
        change _ = 2 / ((α + r : ℝ) + (β + r))
        rw [hr]; congr 1; ring
      change z - (2 / ((α : ℝ) + β + 2 / η)) • (gradient V z + η⁻¹ • (z - y)) = _
      rw [e, hg, hr]
    have hcon := (AutoSamplingTheory.TechnicalLemmas.Analysis.GradientDescentOptimalStep.optimal_gradient_step
      hF hsc (by positivity) (by positivity) (by linarith) hu x (step y x)).1
    have hdisp (z : E) : step y z - z = -(h • gradient F z) := by rw [hT]; abel
    change ‖step y x - h • gradient F (step y x) - (x - h • gradient F x)‖ ≤ _ at hcon
    rw [← hT x, ← hT (step y x), hdisp (step y x), hdisp x, norm_neg, norm_neg, norm_smul, norm_smul,
      Real.norm_of_nonneg hh.le] at hcon
    have hθ : (β + r - (α + r)) / ((α + r : ℝ) + (β + r)) ≤ 1 / 3 := by
      rw [div_le_iff₀ (by positivity)]; linarith
    have hn := norm_nonneg (gradient F x)
    have hcon' : h * ‖gradient F (step y x)‖ ≤ h * (1 / 3 * ‖gradient F x‖) :=
      hcon.trans (by nlinarith [mul_nonneg hh.le hn])
    have hstep := le_of_mul_le_mul_left hcon' hh
    rw [hres y (step y x), hres y x, ← hr, ← hg, ← hg]
    nlinarith
  have hdecay (y x : E) (n : ℕ) : residual y ((step y)^[n] x) ≤ (1 / 3) ^ n * residual y x := by
    induction n with
    | zero => simp
    | succ n ih =>
      rw [Function.iterate_succ_apply']
      calc residual y (step y ((step y)^[n] x)) ≤ 1 / 3 * residual y ((step y)^[n] x) := hone _ _
        _ ≤ 1 / 3 * ((1 / 3) ^ n * residual y x) := mul_le_mul_of_nonneg_left ih (by norm_num)
        _ = (1 / 3) ^ (n + 1) * residual y x := by ring
  have hfind (y x : E) : ∃ n : ℕ, residual y ((step y)^[n] x) ≤ Real.sqrt (finrank ℝ E * η) ∧
      (n : ℝ) + 1 ≤ 2 * (1 + Real.log (1 + residual y x / Real.sqrt (finrank ℝ E * η))) := by
    rcases (norm_nonneg (y - η • gradient V x - x)).eq_or_lt with h0 | h0
    · have h0' : residual y x = 0 := h0.symm
      exact ⟨0, h0'.trans_le (Real.sqrt_nonneg _), by simp [h0']⟩
    · have hd : 0 < finrank ℝ E := finrank_pos_iff_exists_ne_zero.2 ⟨_, norm_pos_iff.1 h0⟩
      have hs : 0 < Real.sqrt (finrank ℝ E * η) := Real.sqrt_pos.2 (by positivity)
      obtain ⟨n, hn, hn'⟩ := first_small h0.le hs
      exact ⟨n, (hdecay y x n).trans hn, hn'⟩
  have hstepc (n : ℕ) : Continuous fun a : E × E => (step a.1)^[n] a.2 := by
    induction n with
    | zero => exact continuous_snd
    | succ n ih =>
      simp only [Function.iterate_succ_apply']
      dsimp only [step] at ih ⊢
      fun_prop
  have hD (n : ℕ) : MeasurableSet
      {a : E × E | residual a.1 ((step a.1)^[n] a.2) ≤ Real.sqrt (finrank ℝ E * η)} := by
    refine measurableSet_le (Continuous.measurable ?_) measurable_const
    dsimp only [residual]
    exact ((continuous_fst.sub ((hgc.comp (hstepc n)).const_smul η)).sub (hstepc n)).norm
  refine ⟨fun y x => ⟨hgrad y x, by rw [hgrad]; exact hres y x⟩, hdecay, fun y x => ?_,
    measurable_at_first hD (F := fun n _ => n) fun _ => measurable_const,
    measurable_at_first hD (F := fun n a => (step a.1)^[n] a.2) fun n => (hstepc n).measurable⟩
  obtain ⟨n, hn, hn'⟩ := hfind y x
  refine ⟨Nat.sInf_mem (s := {n | residual y ((step y)^[n] x) ≤ Real.sqrt (finrank ℝ E * η)}) ⟨n, hn⟩,
    le_trans ?_ hn'⟩
  have : stop y x ≤ n := Nat.sInf_le hn
  have : (stop y x : ℝ) ≤ n := by exact_mod_cast this
  linarith

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.FirstOrderProx
