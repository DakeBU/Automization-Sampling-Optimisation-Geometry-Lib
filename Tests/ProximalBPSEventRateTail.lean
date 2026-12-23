import AutoSamplingTheory.ExampleCases.ProximalBPS.EventRateTail

open MeasureTheory ProbabilityTheory Module
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped ENNReal NNReal RealInnerProductSpace

#print axioms EventRateTail.event_rate_tail

namespace ProximalBPSEventRateTailTest
noncomputable section

/-- The form printed in the paper: universal constants in (A.10) and (A.11), chosen before the
dimension, the potential and all parameters. Here `C = 4` and `c = 1`. -/
theorem universal_constants : ∃ C c : ℝ, 0 < C ∧ 0 < c ∧
    ∀ (E : Type) [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
      [MeasurableSpace E] [BorelSpace E] (V : E → ℝ) (α β : ℝ≥0) (η : ℝ) (y : E),
      0 < (α : ℝ) → α ≤ β → ContDiff ℝ 2 V →
      (∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
        fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2) →
      0 < η →
      let q : Measure E := (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
      let Q : Measure ((E × E) × E) := (q.prod (stdGaussian E)).prod q
      let rate : (E × E) × E → ℝ := fun w =>
        Real.sqrt η * max 0 (inner ℝ w.1.2 (gradient V w.1.1 - gradient V w.2))
      (∀ u : ℝ, 0 ≤ u →
        Q.real {w | C * β * η * (Real.sqrt (finrank ℝ E * u) + u) < rate w} ≤ C * Real.exp (-u)) ∧
      ∀ l : ℝ, 0 ≤ l →
        ∫⁻ w, ENNReal.ofReal (rate w - C * β * η * (Real.sqrt (finrank ℝ E * l) + l)) ∂Q ≤
          ENNReal.ofReal (C * β * η * Real.sqrt (finrank ℝ E) * Real.exp (-(c * l))) := by
  refine ⟨4, 1, by norm_num, one_pos, ?_⟩
  intro E _ _ _ _ _ V α β η y hα hαβ hV hH hη q Q rate
  obtain ⟨-, h₁, h₂⟩ := EventRateTail.event_rate_tail hα hαβ hV hH hη y
  refine ⟨fun u hu => (h₁ u hu).trans ?_, fun l hl => (h₂ l hl).trans (ENNReal.ofReal_le_ofReal ?_)⟩
  · linarith [Real.exp_pos (-u)]
  · rw [one_mul]
    gcongr
    norm_num

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The hypotheses hold for the standard Gaussian potential `V x = ‖x‖² / 2` with `α = β = 1`. -/
theorem gaussian_potential {η : ℝ} (hη : 0 < η) (y : E) {u : ℝ} (hu : 0 ≤ u) :
    let V : E → ℝ := fun x => ‖x‖ ^ 2 / 2
    let q : Measure E := (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    ((q.prod (stdGaussian E)).prod q).real
        {w | 4 * η * (Real.sqrt (finrank ℝ E * u) + u) <
          Real.sqrt η * max 0 (inner ℝ w.1.2 (w.1.1 - w.2))} ≤ Real.exp (-u) := by
  intro V q
  have hd (x : E) : HasFDerivAt V (innerSL ℝ x) x := by
    have h := (hasFDerivAt_id x).norm_sq.const_mul (1 / 2 : ℝ)
    refine (h.congr_fderiv ?_).congr_of_eventuallyEq (Filter.Eventually.of_forall fun y => ?_)
    · ext v; simp
    · simp only [V, id]; ring
  have hg (x : E) : gradient V x = x :=
    (hasGradientAt_iff_hasFDerivAt.mpr (hd x)).gradient
  have hd₂ (x v : E) : fderiv ℝ (fderiv ℝ V) x v v = ‖v‖ ^ 2 := by
    rw [show fderiv ℝ V = innerSL ℝ from funext fun x => (hd x).fderiv,
      ContinuousLinearMap.fderiv, innerSL_apply_apply, real_inner_self_eq_norm_sq]
  have hV : ContDiff ℝ 2 V := (contDiff_norm_sq ℝ).div_const 2
  have h := (EventRateTail.event_rate_tail (V := V) (α := 1) (β := 1) (by norm_num) le_rfl hV
    (fun x v => by rw [hd₂]; simp) hη y).2.1 u hu
  simpa only [hg, NNReal.coe_one, mul_one] using h

end
end ProximalBPSEventRateTailTest
