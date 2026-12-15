import AutoSamplingTheory.TechnicalLemmas.Analysis.HessianStrongConvexity
import AutoSamplingTheory.TechnicalLemmas.Probability.StrongLogConcaveNormTail
import AutoSamplingTheory.TechnicalLemmas.Measure.IsotropicGaussianDensity

open MeasureTheory ProbabilityTheory Module
open AutoSamplingTheory.TechnicalLemmas
open scoped ENNReal RealInnerProductSpace

#print axioms Probability.StrongLogConcaveNormTail.distance_to_critical_point

namespace StrongLogConcaveNormTailTest
noncomputable section

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The standard Gaussian law has the potential `‖x‖² / 2`. -/
theorem stdGaussian_eq_tilted :
    stdGaussian E = (volume : Measure E).tilted (fun x => -(‖x‖ ^ 2 / 2)) := by
  let C : ℝ := (Real.sqrt (2 * Real.pi))⁻¹ ^ finrank ℝ E
  have hC : 0 < C := by positivity
  have h : stdGaussian E = (volume : Measure E).withDensity
      (fun x => ENNReal.ofReal (C * Real.exp (-(‖x‖ ^ 2 / 2)))) := by
    have h := Measure.IsotropicGaussianDensity.map_sqrt_smul_stdGaussian_eq_withDensity
      (E := E) 1 one_pos
    simpa only [Real.sqrt_one, one_smul, Measure.map_id', mul_one, neg_div] using h
  have hmass : ENNReal.ofReal C * ∫⁻ x : E, ENNReal.ofReal (Real.exp (-(‖x‖ ^ 2 / 2))) = 1 := by
    have h₁ := measure_univ (μ := stdGaussian E)
    rw [h, withDensity_apply _ MeasurableSet.univ, setLIntegral_univ] at h₁
    simp_rw [ENNReal.ofReal_mul hC.le] at h₁
    rwa [lintegral_const_mul _ (by fun_prop)] at h₁
  have hfin : ∫⁻ x : E, ENNReal.ofReal (Real.exp (-(‖x‖ ^ 2 / 2))) ≠ ∞ := by
    intro htop
    rw [htop, ENNReal.mul_top (ENNReal.ofReal_pos.mpr hC).ne'] at hmass
    exact ENNReal.top_ne_one hmass
  have hint : C * ∫ x : E, Real.exp (-(‖x‖ ^ 2 / 2)) = 1 := by
    rw [integral_eq_lintegral_of_nonneg_ae (Filter.Eventually.of_forall fun _ =>
      (Real.exp_pos _).le) (by fun_prop)]
    simpa [ENNReal.toReal_mul, ENNReal.toReal_ofReal hC.le] using congrArg ENNReal.toReal hmass
  rw [h, Measure.tilted]
  congr 1
  funext x
  congr 1
  rw [eq_div_iff (fun h0 => by rw [h0, mul_zero] at hint; exact zero_ne_one hint)]
  linear_combination Real.exp (-(‖x‖ ^ 2 / 2)) * hint

/-- The Gaussian half of (4.16) in arXiv:2609.06905v1: the case `W x = ‖x‖² / 2`, `m = 1`. -/
theorem gaussian_norm_tail {u : ℝ} (hu : 0 ≤ u) :
    (stdGaussian E).real {z | Real.sqrt (finrank ℝ E) + Real.sqrt (2 * u) < ‖z‖} ≤
      Real.exp (-u) := by
  have hg (x : E) : HasGradientAt (fun x : E => ‖x‖ ^ 2 / 2) x x := by
    rw [hasGradientAt_iff_hasFDerivAt]
    have h := (hasFDerivAt_id x).norm_sq.const_mul (1 / 2 : ℝ)
    refine (h.congr_fderiv ?_).congr_of_eventuallyEq (Filter.Eventually.of_forall fun y => ?_)
    · ext v; simp
    · simp only [id]; ring
  have hsc : StrongConvexOn Set.univ 1 fun x : E => ‖x‖ ^ 2 / 2 := by
    rw [strongConvexOn_iff_convex]
    refine (convexOn_const 0 convex_univ).congr fun x _ => ?_
    ring
  have h := (Probability.StrongLogConcaveNormTail.distance_to_critical_point one_pos
    (fun x => (hg x).differentiableAt) hsc (hg 0).gradient).2.2 u hu
  simpa only [← stdGaussian_eq_tilted, div_one, sub_zero] using h

/-- The last inequality of (4.16), for a potential with `∇²V ≽ α I` and its minimizer `x⋆`. -/
theorem two_norm_tails {V : E → ℝ} {α : ℝ} (hα : 0 < α) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, α * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v) {xs : E}
    (hxs : IsMinOn V Set.univ xs) {u : ℝ} (hu : 0 ≤ u) :
    ((volume : Measure E).tilted (fun x => -V x)).real
        {x | Real.sqrt (finrank ℝ E / α) + Real.sqrt (2 * u / α) < ‖x - xs‖} +
      (stdGaussian E).real {z | Real.sqrt (finrank ℝ E) + Real.sqrt (2 * u) < ‖z‖} ≤
        2 * Real.exp (-u) := by
  have hg : gradient V xs = 0 := by
    rw [gradient, (hxs.isLocalMin Filter.univ_mem).fderiv_eq_zero, map_zero]
  have h₁ := (Probability.StrongLogConcaveNormTail.distance_to_critical_point hα
    (hV.differentiable (by norm_num))
    (Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower hV hH) hg).2.2 u hu
  linarith [h₁, gaussian_norm_tail (E := E) hu]

end
end StrongLogConcaveNormTailTest
