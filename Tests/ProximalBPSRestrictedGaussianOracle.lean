import AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence
import AutoSamplingTheory.ExampleCases.ProximalBPS.RestrictedGaussianOracle

open MeasureTheory ProbabilityTheory Module
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped ENNReal NNReal RealInnerProductSpace
open private memLp_density chi_square_eq event_bound from
  AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence

#print axioms RestrictedGaussianOracle.restricted_gaussian_oracle

namespace ProximalBPSRestrictedGaussianOracleTest
noncomputable section

open Classical in
/-- A chi-square divergence of at most `δ²` bounds the discrepancy on every event by `δ / 2`. This is
the form in which Theorem 4.3 uses the accuracy of the sampler. -/
theorem event_error {X : Type*} [MeasurableSpace X] (ν J : Measure X) [IsProbabilityMeasure ν]
    [IsProbabilityMeasure J] {δ : ℝ} (hδ : 0 ≤ δ)
    (h : (if ν ≪ J then (∫⁻ x, ν.rnDeriv J x ^ 2 ∂J) - 1 else ∞) ≤ ENNReal.ofReal (δ ^ 2))
    {A : Set X} (hA : MeasurableSet A) : |ν.real A - J.real A| ≤ δ / 2 := by
  by_cases hac : ν ≪ J
  · rw [if_pos hac] at h
    have hd := memLp_density J ν (h.trans_lt ENNReal.ofReal_lt_top)
    rw [(chi_square_eq J ν hac hd).2, ENNReal.ofReal_le_ofReal_iff (sq_nonneg δ)] at h
    have := event_bound J ν hac hd A hA
    have := (sq_le_sq₀ (norm_nonneg _) hδ).1 h
    linarith
  · rw [if_neg hac] at h
    exact absurd h (by simp)

/-- The hypotheses can be satisfied. In dimension one take the standard Gaussian potential, `y = 0`,
the exact proximal point `0` and `δ = 1 / 4`. With a small step the sampler accepts almost surely, uses
a bounded expected number of queries and has an error of at most `1 / 8` on every event. -/
theorem standard_gaussian :
    let E := EuclideanSpace ℝ (Fin 1)
    let V : E → ℝ := fun x => ‖x‖ ^ 2 / 2
    ∃ η : ℝ, 0 < η ∧ ∃ (Ω : Type) (_ : MeasurableSpace Ω) (P : Measure Ω) (draw : Ω → E)
      (queries : Ω → ℕ), IsProbabilityMeasure P ∧
        ∫⁻ ω, (queries ω : ℝ≥0∞) ∂P ≤ ENNReal.ofReal (1 + 2 * Real.exp 2) ∧
        ∀ A : Set E, MeasurableSet A → |(P.map draw).real A -
          ((volume : Measure E).tilted (fun x => -V x - ‖x - 0‖ ^ 2 / (2 * η))).real A| ≤ 1 / 8 := by
  intro E V
  have hlog : 0 < Real.log (1 / (1 / 4 : ℝ)) := Real.log_pos (by norm_num)
  let L : ℝ := 256 * (Real.sqrt (finrank ℝ E * Real.log (1 / (1 / 4 : ℝ))) + Real.log (1 / (1 / 4 : ℝ)))
  have hL : 0 < L := by positivity
  have hV : ContDiff ℝ 2 V := (contDiff_norm_sq ℝ).div_const 2
  have hd (x : E) : fderiv ℝ V x = innerSL ℝ x := by
    have h := (hasStrictFDerivAt_norm_sq x).hasFDerivAt.mul_const (2⁻¹ : ℝ)
    have e : V = fun x => ‖x‖ ^ 2 * 2⁻¹ := by funext x; simp only [V, div_eq_mul_inv]
    rw [e, h.fderiv]
    ext v
    simp
  have hdd (x : E) : fderiv ℝ (fderiv ℝ V) x = innerSL ℝ := by
    rw [show fderiv ℝ V = fun x => innerSL ℝ x from funext hd]
    exact (innerSL ℝ : E →L[ℝ] E →L[ℝ] ℝ).fderiv
  have hgrad (x : E) : gradient V x = x := by
    rw [gradient, hd]
    exact (InnerProductSpace.toDual ℝ E).symm_apply_apply x
  obtain ⟨hR, -, -, hcost, hacc⟩ := RestrictedGaussianOracle.restricted_gaussian_oracle
    (V := V) (α := 1) (β := 1) (η := L⁻¹) (by norm_num) le_rfl hV
    (fun x v => by
      rw [hdd, show (innerSL ℝ : E →L[ℝ] E →L[ℝ] ℝ) v v = ‖v‖ ^ 2 from real_inner_self_eq_norm_sq v]
      norm_num) (inv_pos.2 hL)
  obtain ⟨h1, h2, -, h4⟩ := hacc (1 / 4) (by norm_num) (by norm_num)
    (by rw [inv_inv, NNReal.coe_one, mul_one]) 0 0
    (by rw [hgrad, smul_zero, sub_zero, sub_zero, norm_zero]; exact Real.sqrt_nonneg _)
  have h5 := fun (A : Set E) (hA : MeasurableSet A) =>
    (event_error _ _ (by norm_num : (0 : ℝ) ≤ 1 / 4) h4 hA).trans (by norm_num : (1 / 4 : ℝ) / 2 ≤ 1 / 8)
  exact ⟨L⁻¹, inv_pos.2 hL, _, _, _, _, _, hR, (hcost 0 0).2, h5⟩

end
end ProximalBPSRestrictedGaussianOracleTest
