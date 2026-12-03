import AutoSamplingTheory.ExampleCases.ProximalBPS.OperatorResolventIntegral

open MeasureTheory Set
open AutoSamplingTheory.ExampleCases.ProximalBPS.OperatorResolventIntegral
open scoped Ring

-- At B=I the normalized operator integral is the identity.
example :
    (2 / Real.pi) •
      (∫ t in Ioi (0 : ℝ), (t ^ 2 • (1 : ℝ →L[ℝ] ℝ) + 1 ^ 2)⁻¹ʳ) = 1 := by
  have h := (inverse_eq_resolvent_integral (1 : ℝ →L[ℝ] ℝ) le_rfl).2.2
  rw [Ring.inverse_one] at h
  exact h.symm

-- Rescaling B to 2I changes the unnormalized integral from π/2 to π/4.
example :
    IntegrableOn (fun t : ℝ =>
      (t ^ 2 • (1 : ℝ →L[ℝ] ℝ) + ((2 : ℝ) • 1) ^ 2)⁻¹ʳ) (Ioi 0) ∧
    (∫ t in Ioi (0 : ℝ), (t ^ 2 • (1 : ℝ →L[ℝ] ℝ) + ((2 : ℝ) • 1) ^ 2)⁻¹ʳ) =
      (Real.pi / 4) • (1 : ℝ →L[ℝ] ℝ) := by
  let B : ℝ →L[ℝ] ℝ := (2 : ℝ) • 1
  have hB : 1 ≤ B := by
    rw [ContinuousLinearMap.le_def]
    dsimp only [B]
    rw [two_smul, add_sub_cancel_right]
    exact ContinuousLinearMap.isPositive_one
  have h := inverse_eq_resolvent_integral B hB
  refine ⟨h.2.1, ?_⟩
  have hInv : B⁻¹ʳ = (1 / 2 : ℝ) • (1 : ℝ →L[ℝ] ℝ) := by
    symm
    rw [← one_mul (B⁻¹ʳ)]
    apply (Ring.eq_mul_inverse_iff_mul_eq _ _ _ h.1).2
    norm_num [B, smul_mul_smul, smul_smul]
  have hI := congrArg ((Real.pi / 2) • ·) (hInv.symm.trans h.2.2)
  have hfactor : (Real.pi / 2) * (2 / Real.pi) = 1 := by field_simp [Real.pi_ne_zero]
  have hquarter : Real.pi / 2 * (1 / 2) = Real.pi / 4 := by ring
  simp only [smul_smul, hfactor, hquarter, one_smul] at hI
  exact hI.symm

#print axioms inverse_eq_resolvent_integral
