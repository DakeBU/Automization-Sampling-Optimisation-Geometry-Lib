import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel
import Mathlib.Analysis.SpecialFunctions.Integrals.Basic

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.FixedReferenceHalfTurn

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Interval
noncomputable section

/-- A sine-weighted contraction orbit on a half turn has norm at most twice
the norm of its input. -/
private theorem half_turn_integral_bound {H : Type*} [NormedAddCommGroup H]
    [NormedSpace ℝ H] (B : ℝ≥0 → H →L[ℝ] H) (K : H)
    (contract : ∀ t, ‖B t K‖ ≤ ‖K‖) :
    ‖∫ s in (0 : ℝ)..Real.pi, Real.sin s • B s.toNNReal K‖ ≤ 2 * ‖K‖ := by
  calc
    _ ≤ ∫ s in (0 : ℝ)..Real.pi, Real.sin s * ‖K‖ := by
      apply intervalIntegral.norm_integral_le_of_norm_le Real.pi_pos.le
      · apply Filter.Eventually.of_forall
        intro s hs
        have hsin := Real.sin_nonneg_of_nonneg_of_le_pi hs.1.le hs.2
        rw [norm_smul, Real.norm_eq_abs, abs_of_nonneg hsin]
        exact mul_le_mul_of_nonneg_left (contract _) hsin
      · exact (Real.continuous_sin.mul continuous_const).intervalIntegrable _ _
    _ = 2 * ‖K‖ := by
      rw [intervalIntegral.integral_mul_const, integral_sin, Real.cos_zero, Real.cos_pi]
      ring

/-- Fixed-reference part of the first norm estimate in Proposition C.2, with
the physical PBPS contraction conjugated onto the normalized stationary phase. -/
theorem actual_fixed_reference_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let ν := μy.prod (stdGaussian E)
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x - y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let q := μy.map normalize
      let νw := q.prod (stdGaussian E)
      let wbar := ∫ w, w ∂q
      let ℓ := fun z : E × E => inner ℝ a (z.1 - wbar)
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun z : E × E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ z.2 (d z.1)) 0)^2 * (inner ℝ a (d z.1) / ‖d z.1‖^2)
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hℓ : MemLp ℓ 2 νw, ∃ hk : MemLp k 2 νw,
          let L := hℓ.toLp ℓ
          let K := hk.toLp k
          ‖L + B ⟨Real.pi, Real.pi_pos.le⟩ L‖^2 ≤ 4 * ‖K‖^2 := by
  classical
  intro physical y wRef a xRef μy ν normalize denormalize q νw wbar ℓ g d k A
  obtain ⟨hn, hd, hℓ, _, hk, _, half⟩ :=
    ActualAffineDuhamel.actual_affine_duhamel hα hαβ hV hH hη hβη y wRef a
  refine ⟨hn, hd, ?_⟩
  intro U S B
  refine ⟨hℓ, hk, ?_⟩
  intro L K
  change L + B ⟨Real.pi, Real.pi_pos.le⟩ L =
    ∫ s in (0 : ℝ)..Real.pi, Real.sin s • B s.toNNReal K at half
  have contract (t : ℝ≥0) : ‖B t K‖ ≤ ‖K‖ := by
    have hA := ((physical.choose_spec.2.2.2.2.2.2 y xRef).choose_spec.2.2.1 t).1
    change ‖U (A t (S K))‖ ≤ ‖K‖
    rw [U.norm_map]
    calc
      _ ≤ ‖A t‖ * ‖S K‖ := (A t).le_opNorm _
      _ ≤ 1 * ‖S K‖ := mul_le_mul_of_nonneg_right hA (norm_nonneg _)
      _ = ‖K‖ := by rw [one_mul, S.norm_map]
  rw [half]
  calc
    _ ≤ (2 * ‖K‖)^2 :=
      pow_le_pow_left₀ (norm_nonneg _) (half_turn_integral_bound B K contract) 2
    _ = 4 * ‖K‖^2 := by ring

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.FixedReferenceHalfTurn
