import AutoSamplingTheory.ExampleCases.ProximalBPS.CarlsonInterval

open MeasureTheory Real Set
open AutoSamplingTheory.ExampleCases.ProximalBPS.CarlsonInterval

#print axioms interval_carlson

namespace ProximalBPSCarlsonIntervalTest

/-- Test Carlson's estimate on the specific reciprocal function of Remark D.5. -/
theorem reciprocal_witness {K : ℝ} (hK : 1 < K) :
    (log K) ^ 2 ≤ π * √(∫ x in Icc (1 : ℝ) K, x⁻¹ ^ 2) * √(K - 1) := by
  let μ := volume.restrict (Icc 1 K)
  have hmem : ∀ᵐ x ∂μ, x ∈ Icc 1 K := ae_restrict_mem measurableSet_Icc
  have hf : MemLp (fun x : ℝ => x⁻¹) 2 μ := by
    apply MemLp.of_bound (by fun_prop) 1
    filter_upwards [hmem] with x hx
    rw [Real.norm_eq_abs, abs_of_nonneg (inv_nonneg.mpr (by linarith [hx.1]))]
    exact inv_le_one_of_one_le₀ hx.1
  have h := interval_carlson hK (fun x => x⁻¹) hf
  have hint : (∫ x in Icc (1 : ℝ) K, x⁻¹) = log K := by
    rw [integral_Icc_eq_integral_Ioc, ← intervalIntegral.integral_of_le hK.le,
      integral_inv_of_pos zero_lt_one (zero_lt_one.trans hK), div_one]
  have hnorm : (∫ x in Icc (1 : ℝ) K, (x * x⁻¹) ^ 2) = K - 1 := by
    calc
      _ = ∫ _ in Icc (1 : ℝ) K, (1 : ℝ) := by
        apply integral_congr_ae
        filter_upwards [hmem] with x hx
        simp [show x ≠ 0 by linarith [hx.1]]
      _ = _ := by simp [Real.volume_real_Icc_of_le hK.le]
  rwa [hint, hnorm] at h

end ProximalBPSCarlsonIntervalTest

#print axioms ProximalBPSCarlsonIntervalTest.reciprocal_witness
