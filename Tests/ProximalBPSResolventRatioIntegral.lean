import AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioIntegral

open MeasureTheory Set
open AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioIntegral

-- The degenerate central interval contributes zero.
example :
    (2 / Real.pi) *
      (∫ t in Ioi (0 : ℝ), sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 1)) = 1 := by
  simpa using (resolvent_ratio_integral 1 le_rfl).2

-- A nondegenerate interval exposes both the integrability and logarithmic term.
example :
    IntegrableOn (fun t : ℝ => sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 2))
      (Ioi 0) ∧
    (2 / Real.pi) *
      (∫ t in Ioi (0 : ℝ), sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 2)) =
      1 + Real.log 2 / Real.pi :=
  resolvent_ratio_integral 2 (by norm_num)

#print axioms resolvent_ratio_integral
