import AutoSamplingTheory.ExampleCases.ProximalBPS.PointwiseResolventBound

open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped Ring

-- At t=0 the positivity of B, rather than the shift, supplies invertibility.
example :
    IsUnit ((0 : ℝ) ^ 2 • (1 : ℝ →L[ℝ] ℝ) + 1 ^ 2) ∧
      ‖(1 : ℝ →L[ℝ] ℝ) * ((0 : ℝ) ^ 2 • (1 : ℝ →L[ℝ] ℝ) + 1 ^ 2)⁻¹ʳ * 1‖ ≤ 1 := by
  have h := PointwiseResolventBound.norm_sandwich_resolvent_le
    (1 : ℝ →L[ℝ] ℝ) (1 : ℝ →L[ℝ] ℝ) 1 0 le_rfl (by norm_num)
    ContinuousLinearMap.isPositive_one le_rfl (by simp)
    (by intro v; simp [pow_two])
  have hEnvelope :
      sSup ((fun r : ℝ => r / ((0 : ℝ) ^ 2 + r ^ 2)) '' Set.Icc 1 1) = 1 := by
    rw [ResolventRatioEnvelope.resolvent_ratio_csSup 0 1 (by norm_num) le_rfl]
    norm_num
  rwa [hEnvelope] at h

-- With K=2 and t=2 the scalar bound uses the central branch at its right endpoint.
example :
    ‖(1 : ℝ →L[ℝ] ℝ) * ((2 : ℝ) ^ 2 • (1 : ℝ →L[ℝ] ℝ) + 1 ^ 2)⁻¹ʳ * 1‖ ≤ 1 / 4 := by
  have hBK : (1 : ℝ →L[ℝ] ℝ) ≤ (2 : ℝ) • (1 : ℝ →L[ℝ] ℝ) := by
    rw [ContinuousLinearMap.le_def]
    have heq : ((2 : ℝ) • (1 : ℝ →L[ℝ] ℝ)) - 1 = 1 := by
      rw [two_smul, add_sub_cancel_right]
    rw [heq]
    exact ContinuousLinearMap.isPositive_one
  have h := (PointwiseResolventBound.norm_sandwich_resolvent_le
    (1 : ℝ →L[ℝ] ℝ) (1 : ℝ →L[ℝ] ℝ) 2 2 (by norm_num) (by positivity)
    ContinuousLinearMap.isPositive_one le_rfl hBK
    (by intro v; simp [pow_two])).2
  rw [ResolventRatioEnvelope.resolvent_ratio_csSup 2 2 (by positivity) (by norm_num)] at h
  norm_num at h ⊢
  exact h

#print axioms PointwiseResolventBound.norm_sandwich_resolvent_le
