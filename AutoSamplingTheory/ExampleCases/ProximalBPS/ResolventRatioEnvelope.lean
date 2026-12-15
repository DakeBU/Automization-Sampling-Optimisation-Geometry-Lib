import Mathlib.Algebra.Order.Archimedean.Real.Basic
import Mathlib.Order.ConditionallyCompletePartialOrder.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.SplitIfs

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioEnvelope

/-- The attained scalar supremum in the proof of PBPS Lemma D.4. -/
theorem resolvent_ratio_csSup (t K : ℝ) (ht : 0 ≤ t) (hK : 1 ≤ K) :
    sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Set.Icc 1 K) =
      if t < 1 then 1 / (t ^ 2 + 1)
      else if t ≤ K then 1 / (2 * t)
      else K / (t ^ 2 + K ^ 2) := by
  apply IsGreatest.csSup_eq
  split_ifs with ht1 htK
  · -- For t < 1, the left endpoint attains the maximum.
    refine ⟨⟨1, ⟨le_rfl, hK⟩, by norm_num⟩, ?_⟩
    rintro _ ⟨r, hr, rfl⟩
    have hr_pos : 0 < r := zero_lt_one.trans_le hr.1
    have ht_sq : t ^ 2 ≤ 1 := by
      simpa using pow_le_pow_left₀ ht ht1.le 2
    apply (div_le_div_iff₀ (by positivity) (by positivity)).2
    have hfactor : 0 ≤ (r - 1) * (r - t ^ 2) :=
      mul_nonneg (sub_nonneg.mpr hr.1) (sub_nonneg.mpr (ht_sq.trans hr.1))
    nlinarith only [hfactor]
  · -- In the interior regime, the loss from t is a square.
    have ht_pos : 0 < t := zero_lt_one.trans_le (le_of_not_gt ht1)
    refine ⟨⟨t, ⟨le_of_not_gt ht1, htK⟩, ?_⟩, ?_⟩
    · apply (div_eq_div_iff (by positivity) (by positivity)).2
      ring
    · rintro _ ⟨r, hr, rfl⟩
      apply (div_le_div_iff₀ (by positivity) (by positivity)).2
      nlinarith only [sq_nonneg (r - t)]
  · -- For K < t, the right endpoint attains the maximum.
    refine ⟨⟨K, ⟨hK, le_rfl⟩, rfl⟩, ?_⟩
    rintro _ ⟨r, hr, rfl⟩
    have hr_pos : 0 < r := zero_lt_one.trans_le hr.1
    have hK_pos : 0 < K := zero_lt_one.trans_le hK
    have hKr : K * r ≤ t ^ 2 := calc
      K * r ≤ K * K := mul_le_mul_of_nonneg_left hr.2 hK_pos.le
      _ = K ^ 2 := (pow_two K).symm
      _ ≤ t ^ 2 := pow_le_pow_left₀ hK_pos.le (le_of_lt (lt_of_not_ge htK)) 2
    apply (div_le_div_iff₀ (by positivity) (by positivity)).2
    have hfactor : 0 ≤ (K - r) * (t ^ 2 - K * r) :=
      mul_nonneg (sub_nonneg.mpr hr.2) (sub_nonneg.mpr hKr)
    nlinarith only [hfactor]

end AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioEnvelope
