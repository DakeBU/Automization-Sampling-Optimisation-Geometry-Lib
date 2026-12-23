import AutoSamplingTheory.ExampleCases.ProximalBPS.LogarithmicSharpness

open MeasureTheory Real
open AutoSamplingTheory.ExampleCases.ProximalBPS.LogarithmicSharpness

namespace ProximalBPSLogarithmicSharpnessTest

/-- At spectral ratio exp(2π), even a universal comparison coefficient of one
fails. This exercises the lower bound beyond its identity-operator branch. -/
theorem coefficient_at_exp_two_pi {C : ℝ}
    (hC : let K := exp (2 * π)
      let H := Lp ℝ 2 (volume.restrict (Set.Icc (1 : ℝ) K))
      ∀ S T : H →L[ℝ] H, S.IsPositive → (1 : H →L[ℝ] H) ≤ T → T ≤ K • 1 →
        (∀ f : H, ‖S f‖ ^ 2 ≤ ‖f‖ * ‖T f‖) → S ^ 2 ≤ C • T) :
    2 ≤ C := by
  have hK : 1 < exp (2 * π) := Real.one_lt_exp_iff.mpr (by positivity)
  obtain ⟨A, B, u, _, _, _, _, _, _, _, _, _, lower⟩ := logarithmic_sharpness hK
  have h := (le_max_right 1 _).trans (lower C hC)
  rwa [log_exp, mul_div_cancel_right₀ _ Real.pi_pos.ne'] at h

end ProximalBPSLogarithmicSharpnessTest

#print axioms logarithmic_sharpness
#print axioms ProximalBPSLogarithmicSharpnessTest.coefficient_at_exp_two_pi
