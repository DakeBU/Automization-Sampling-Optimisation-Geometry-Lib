import AutoSamplingTheory.ExampleCases.ProximalBPS.PositiveOperatorComparison

open ContinuousLinearMap
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped RealInnerProductSpace

#print axioms PositiveOperatorComparison.positive_operator_comparison

namespace ProximalBPSPositiveOperatorComparisonTest

/-- When `B` is a multiple `m` of the identity, the logarithm vanishes and the comparison is
`A² ≤ m I`. Taking `A = √m I` shows that the constant one cannot be lowered. -/
theorem scalar_bound {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℝ H] [CompleteSpace H]
    (A : H →L[ℝ] H) {m : ℝ} (hm : 0 < m) (hA : A.IsPositive)
    (hdom : ∀ v : H, ‖A v‖ ^ 2 ≤ ‖v‖ * ‖(m • (1 : H →L[ℝ] H)) v‖) :
    A ^ 2 ≤ m • (1 : H →L[ℝ] H) := by
  have h := PositiveOperatorComparison.positive_operator_comparison
    A (m • (1 : H →L[ℝ] H)) hm le_rfl hA le_rfl le_rfl hdom
  rwa [div_self hm.ne', Real.log_one, zero_div, add_zero, one_smul] at h

/-- The comparison as an inequality of quadratic forms, as it is used in Proposition B.2. -/
theorem form_bound {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℝ H] [CompleteSpace H]
    (A B : H →L[ℝ] H) {m M : ℝ} (hm : 0 < m) (hmM : m ≤ M) (hA : A.IsPositive)
    (hBm : m • (1 : H →L[ℝ] H) ≤ B) (hBM : B ≤ M • (1 : H →L[ℝ] H))
    (hdom : ∀ v : H, ‖A v‖ ^ 2 ≤ ‖v‖ * ‖B v‖) (v : H) :
    ‖A v‖ ^ 2 ≤ (1 + Real.log (M / m) / Real.pi) * ⟪B v, v⟫ := by
  have h := IsPositive.inner_nonneg_left
    (PositiveOperatorComparison.positive_operator_comparison A B hm hmM hA hBm hBM hdom) v
  change 0 ≤ ⟪(1 + Real.log (M / m) / Real.pi) • B v - (A ^ 2) v, v⟫ at h
  have square : ⟪(A ^ 2) v, v⟫ = ‖A v‖ ^ 2 := by
    rw [pow_two]
    change ⟪A (A v), v⟫ = _
    rw [hA.inner_left_eq_inner_right, real_inner_self_eq_norm_sq]
  rw [inner_sub_left, real_inner_smul_left, square] at h
  exact sub_nonneg.mp h

end ProximalBPSPositiveOperatorComparisonTest

#print axioms ProximalBPSPositiveOperatorComparisonTest.scalar_bound
#print axioms ProximalBPSPositiveOperatorComparisonTest.form_bound
