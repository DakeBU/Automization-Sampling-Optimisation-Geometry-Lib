import AutoSamplingTheory.ExampleCases.ProximalBPS.SandwichedInverseLogBound

open ContinuousLinearMap
open AutoSamplingTheory.ExampleCases.ProximalBPS.SandwichedInverseLogBound
open scoped Ring

-- B=I at K=1 gives the exact constant 1.
example : ‖(1 : ℝ →L[ℝ] ℝ) * (1 : ℝ →L[ℝ] ℝ)⁻¹ʳ * 1‖ ≤ 1 := by
  have h := norm_sandwiched_inverse_le_log_bound
    (1 : ℝ →L[ℝ] ℝ) (1 : ℝ →L[ℝ] ℝ) 1 le_rfl
    isPositive_one le_rfl (by rw [one_smul])
    (by intro v; simp [pow_two])
  rwa [Real.log_one, zero_div, add_zero] at h

-- B=2I checks the nontrivial normalization parameter with an actual inverse.
example : ‖(1 : ℝ →L[ℝ] ℝ) * ((2 : ℝ) • (1 : ℝ →L[ℝ] ℝ))⁻¹ʳ * 1‖ ≤
    1 + Real.log 2 / Real.pi := by
  let B : ℝ →L[ℝ] ℝ := (2 : ℝ) • 1
  have hB : 1 ≤ B := by
    rw [ContinuousLinearMap.le_def]
    dsimp only [B]
    rw [two_smul, add_sub_cancel_right]
    exact isPositive_one
  have hDom (v : ℝ) : ‖(1 : ℝ →L[ℝ] ℝ) v‖ ^ 2 ≤ ‖v‖ * ‖B v‖ := by
    change ‖v‖ ^ 2 ≤ ‖v‖ * ‖(2 : ℝ) • v‖
    have hTwo : ‖(2 : ℝ)‖ = 2 := by norm_num [Real.norm_eq_abs]
    rw [norm_smul, hTwo]
    nlinarith [sq_nonneg ‖v‖]
  exact norm_sandwiched_inverse_le_log_bound (1 : ℝ →L[ℝ] ℝ) B 2 (by norm_num)
    isPositive_one hB le_rfl hDom

#print axioms norm_sandwiched_inverse_le_log_bound
