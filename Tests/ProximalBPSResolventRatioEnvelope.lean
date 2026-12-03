import AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioEnvelope

open AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioEnvelope

example :
    sSup ((fun r : ℝ => r / (0 ^ 2 + r ^ 2)) '' Set.Icc 1 3) = 1 := by
  simpa using resolvent_ratio_csSup 0 3 (by norm_num) (by norm_num)

example :
    sSup ((fun r : ℝ => r / (1 ^ 2 + r ^ 2)) '' Set.Icc 1 3) = 1 / 2 := by
  simpa using resolvent_ratio_csSup 1 3 (by norm_num) (by norm_num)

example :
    sSup ((fun r : ℝ => r / (3 ^ 2 + r ^ 2)) '' Set.Icc 1 3) = 1 / 6 := by
  rw [resolvent_ratio_csSup 3 3 (by norm_num) (by norm_num)]
  norm_num

example :
    sSup ((fun r : ℝ => r / (2 ^ 2 + r ^ 2)) '' Set.Icc 1 1) = 1 / 5 := by
  rw [resolvent_ratio_csSup 2 1 (by norm_num) (by norm_num)]
  norm_num

#print axioms resolvent_ratio_csSup
