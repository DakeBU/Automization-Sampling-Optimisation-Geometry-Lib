import AutoSamplingTheory.TechnicalLemmas.Probability.StdGaussianQuadraticMGF

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.TechnicalLemmas.Probability.StdGaussianQuadraticMGF

-- Positive tilt (needed in the upper-tail argument).
example (n : ℕ) :
    Integrable (fun x : EuclideanSpace ℝ (Fin n) => Real.exp ((1 / 4) * ‖x‖ ^ 2))
      (stdGaussian (EuclideanSpace ℝ (Fin n))) :=
  (integrable_exp_mul_norm_sq_and_integral_stdGaussian (1 / 4) (by norm_num)).1

-- Negative tilt (needed in the lower-tail argument), with the exact normalizer.
example (n : ℕ) :
    (∫ x : EuclideanSpace ℝ (Fin n), Real.exp (-(1 / 2) * ‖x‖ ^ 2)
      ∂stdGaussian (EuclideanSpace ℝ (Fin n))) =
      ((Real.sqrt 2)⁻¹) ^ Module.finrank ℝ (EuclideanSpace ℝ (Fin n)) := by
  simpa only [show (1 : ℝ) - 2 * (-(1 / 2)) = 2 by norm_num] using
    (integrable_exp_mul_norm_sq_and_integral_stdGaussian
      (E := EuclideanSpace ℝ (Fin n)) (-(1 / 2)) (by norm_num)).2

#print axioms integrable_exp_mul_norm_sq_and_integral_stdGaussian
