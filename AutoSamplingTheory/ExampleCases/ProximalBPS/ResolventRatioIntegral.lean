import AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioEnvelope
import Mathlib.Analysis.SpecialFunctions.ImproperIntegrals

open MeasureTheory Set

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioIntegral

/-- The positive-ray integral of the scalar resolvent envelope in PBPS Lemma D.4. -/
theorem resolvent_ratio_integral (K : ℝ) (hK : 1 ≤ K) :
    IntegrableOn (fun t : ℝ => sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K))
      (Ioi 0) ∧
    (2 / Real.pi) *
      (∫ t in Ioi (0 : ℝ), sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K)) =
      1 + Real.log K / Real.pi := by
  let envelope (t : ℝ) := sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K)
  change IntegrableOn envelope (Ioi 0) ∧
    (2 / Real.pi) * (∫ t in Ioi (0 : ℝ), envelope t) = 1 + Real.log K / Real.pi
  have hK_pos : 0 < K := zero_lt_one.trans_le hK
  have hleft : EqOn envelope (fun t => (1 + t ^ 2)⁻¹) (Ioc 0 1) := by
    intro t ht
    change 0 < t ∧ t ≤ 1 at ht
    rcases ht.2.lt_or_eq with ht1 | rfl
    · simpa [envelope, ht1, add_comm, one_div] using
        ResolventRatioEnvelope.resolvent_ratio_csSup t K ht.1.le hK
    · norm_num [envelope, ResolventRatioEnvelope.resolvent_ratio_csSup 1 K zero_le_one hK, hK]
  have hmiddle : EqOn envelope (fun t => (1 / 2) * t⁻¹) (Ioc 1 K) := by
    intro t ht
    change 1 < t ∧ t ≤ K at ht
    dsimp only [envelope]
    rw [ResolventRatioEnvelope.resolvent_ratio_csSup t K
      (zero_le_one.trans ht.1.le) hK, if_neg ht.1.not_gt, if_pos ht.2]
    simp [one_div, mul_comm]
  have hright : EqOn envelope (fun t => K / (t ^ 2 + K ^ 2)) (Ioi K) := by
    intro t ht
    have htK : K < t := ht
    dsimp only [envelope]
    rw [ResolventRatioEnvelope.resolvent_ratio_csSup t K
      (hK_pos.trans htK).le hK, if_neg (hK.trans htK.le).not_gt, if_neg htK.not_ge]
  have hscale (t : ℝ) : K / (t ^ 2 + K ^ 2) =
      K⁻¹ * (1 + (K⁻¹ * t) ^ 2)⁻¹ := by
    have hden : t ^ 2 + K ^ 2 ≠ 0 := by positivity
    have hden' : 1 + (K⁻¹ * t) ^ 2 ≠ 0 := by positivity
    field_simp [hK_pos.ne', hden, hden']
    ring
  have hscaled : IntegrableOn (fun t : ℝ => (1 + (K⁻¹ * t) ^ 2)⁻¹) (Ioi K) :=
    (integrableOn_Ioi_comp_mul_left_iff (fun t : ℝ => (1 + t ^ 2)⁻¹) K
      (inv_pos.mpr hK_pos)).mpr integrable_inv_one_add_sq.integrableOn
  have hfirst : IntegrableOn envelope (Ioc 0 1) :=
    integrable_inv_one_add_sq.integrableOn.congr_fun hleft.symm measurableSet_Ioc
  have hmidContinuous : ContinuousOn (fun t : ℝ => (1 / 2) * t⁻¹) (Icc 1 K) :=
    continuousOn_const.mul (continuous_id.continuousOn.inv₀ fun _ ht =>
      (zero_lt_one.trans_le ht.1).ne')
  have hsecond : IntegrableOn envelope (Ioc 1 K) :=
    (hmidContinuous.intervalIntegrable_of_Icc hK).1.congr_fun hmiddle.symm measurableSet_Ioc
  have hthird : IntegrableOn envelope (Ioi K) := by
    have htail : IntegrableOn (fun t => K⁻¹ * (1 + (K⁻¹ * t) ^ 2)⁻¹) (Ioi K) :=
      hscaled.const_mul K⁻¹
    exact htail.congr_fun (fun t ht => (hscale t).symm.trans (hright ht).symm) measurableSet_Ioi
  have hfinite : IntegrableOn envelope (Ioc 0 K) := by
    rw [← Ioc_union_Ioc_eq_Ioc zero_le_one hK, integrableOn_union]
    exact ⟨hfirst, hsecond⟩
  refine ⟨by
    rw [← Ioc_union_Ioi_eq_Ioi (zero_le_one.trans hK), integrableOn_union]
    exact ⟨hfinite, hthird⟩, ?_⟩
  have hfirstValue : (∫ t in Ioc (0 : ℝ) 1, envelope t) = Real.pi / 4 := by
    rw [setIntegral_congr_fun measurableSet_Ioc hleft, ← intervalIntegral.integral_of_le zero_le_one,
      integral_inv_one_add_sq, Real.arctan_one, Real.arctan_zero, sub_zero]
  have hsecondValue : (∫ t in Ioc 1 K, envelope t) = Real.log K / 2 := by
    rw [setIntegral_congr_fun measurableSet_Ioc hmiddle, ← intervalIntegral.integral_of_le hK,
      intervalIntegral.integral_const_mul, integral_inv_of_pos zero_lt_one hK_pos, div_one]
    ring
  have hthirdValue : (∫ t in Ioi K, envelope t) = Real.pi / 4 := by
    rw [setIntegral_congr_fun measurableSet_Ioi hright]
    simp_rw [hscale]
    rw [integral_const_mul, ← smul_eq_mul,
      integral_comp_mul_left_Ioi' (fun t : ℝ => (1 + t ^ 2)⁻¹) K (inv_pos.mpr hK_pos),
      inv_mul_cancel₀ hK_pos.ne', integral_Ioi_inv_one_add_sq, Real.arctan_one]
    ring
  rw [← Ioc_union_Ioi_eq_Ioi (zero_le_one.trans hK),
    setIntegral_union Ioc_disjoint_Ioi_same measurableSet_Ioi hfinite hthird,
    ← Ioc_union_Ioc_eq_Ioc zero_le_one hK,
    setIntegral_union (Ioc_disjoint_Ioc_of_le le_rfl) measurableSet_Ioc hfirst hsecond,
    hfirstValue, hsecondValue, hthirdValue]
  field_simp [Real.pi_ne_zero]
  ring

end AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioIntegral
