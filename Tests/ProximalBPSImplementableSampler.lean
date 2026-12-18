import AutoSamplingTheory.ExampleCases.ProximalBPS.OptimizedComplexity

/-!
# Checks of Theorem 4.3 and Corollary 4.4

The corollary is applied to the standard Gaussian law in every dimension `n + 1`, started from the law
itself. All hypotheses are verified, and the resulting bound on the expected number of gradient queries has
one constant for all dimensions.
-/

open MeasureTheory ProbabilityTheory Module
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped ENNReal NNReal RealInnerProductSpace

#print axioms ImplementableSampler.implementable_proximal_bps
#print axioms OptimizedComplexity.optimized_gradient_complexity

namespace ProximalBPSImplementableSamplerTest
noncomputable section

open Classical in
/-- For the standard Gaussian law in dimension `n + 1`, `Δ = 1` and `ε = 1 / 8` there is a randomized
program whose output is `1 / 8`-close to the target on every event. Its expected number of gradient queries
is at most `(n + 1) ^ (1 / 4)` times powers of logarithms and a constant that does not depend on `n`. -/
theorem gaussian_target (n : ℕ) :
    let E := EuclideanSpace ℝ (Fin (n + 1))
    let μ : Measure E := (volume : Measure E).tilted (fun x => -(‖x‖ ^ 2 / 2))
    let L : ℝ := 1 + Real.log (10 ^ 20 * ((n + 1 : ℕ) : ℝ) * 1 / (1 / 8))
    ∃ (Ω : Type) (_ : MeasurableSpace Ω) (P : Measure Ω) (output : Ω → E) (queries : Ω → ℕ),
      IsProbabilityMeasure P ∧ Measurable output ∧ Measurable queries ∧
      (∀ A : Set E, MeasurableSet A → |P.real (output ⁻¹' A) - μ.real A| ≤ 1 / 8) ∧
      ∫⁻ ω, (queries ω : ℝ≥0∞) ∂P ≤ ENNReal.ofReal (2 * 10 ^ 20 *
        (Real.sqrt 1 * ((n + 1 : ℕ) : ℝ) ^ (1 / 4 : ℝ)) *
          (L * (1 + Real.log (4 / (1 / 8))) * Real.log (1 * L))) := by
  intro E μ L
  let V : E → ℝ := fun x => ‖x‖ ^ 2 / 2
  have hV : ContDiff ℝ 2 V := (contDiff_norm_sq ℝ).div_const 2
  have hd (x : E) : fderiv ℝ V x = innerSL ℝ x := by
    have h := (hasStrictFDerivAt_norm_sq x).hasFDerivAt.mul_const (2⁻¹ : ℝ)
    have e : V = fun x => ‖x‖ ^ 2 * 2⁻¹ := by funext x; simp only [V, div_eq_mul_inv]
    rw [e, h.fderiv]
    ext v
    simp
  have hdd (x : E) : fderiv ℝ (fderiv ℝ V) x = innerSL ℝ := by
    rw [show fderiv ℝ V = fun x => innerSL ℝ x from funext hd]
    exact (innerSL ℝ : E →L[ℝ] E →L[ℝ] ℝ).fderiv
  have hH (x v : E) : ((1 : ℝ≥0) : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ ((1 : ℝ≥0) : ℝ) * ‖v‖ ^ 2 := by
    rw [hdd, show (innerSL ℝ : E →L[ℝ] E →L[ℝ] ℝ) v v = ‖v‖ ^ 2 from real_inner_self_eq_norm_sq v]
    norm_num
  have hμ : IsProbabilityMeasure μ := by
    refine isProbabilityMeasure_tilted ?_
    exact AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn
      one_pos (hV.differentiable (by norm_num))
      (AutoSamplingTheory.TechnicalLemmas.Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower
        hV fun x v => (hH x v).1)
  have h := OptimizedComplexity.optimized_gradient_complexity (V := V) (α := 1) (β := 1) (Δ := 1)
    (ε := 1 / 8) (by norm_num) le_rfl hV hH le_rfl (by norm_num) (by norm_num) μ
  have hself : ∫⁻ x, μ.rnDeriv μ x ^ 2 ∂μ = 1 := by
    rw [lintegral_congr_ae (g := fun _ => 1)]
    · simp
    · filter_upwards [Measure.rnDeriv_self μ] with x hx
      rw [hx, one_pow]
  obtain ⟨-, -, h2, h3, h4, -, -, h7, h8, h9⟩ := h (by
    change (if μ ≪ μ then ENNReal.log (∫⁻ x, μ.rnDeriv μ x ^ 2 ∂μ) else ⊤) ≤ ((1 : ℝ) : EReal)
    rw [if_pos Measure.AbsolutelyContinuous.rfl, hself, ENNReal.log_one]
    exact_mod_cast zero_le_one)
  refine ⟨_, _, _, _, _, h2, h3, h4, h7, h8.trans (ENNReal.ofReal_le_ofReal (h9.trans_eq ?_))⟩
  simp only [finrank_euclideanSpace_fin, NNReal.coe_one, div_one, E, L]

end
end ProximalBPSImplementableSamplerTest
