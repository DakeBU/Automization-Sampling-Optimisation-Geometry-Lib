import Mathlib.Analysis.SpecialFunctions.Gaussian.GaussianIntegral
import Mathlib.Probability.Distributions.Gaussian.Multivariate

/-! The exact exponential moment of the squared norm of a standard Gaussian.

This is the normalized moment used before Eq. (53) of Zhou–Suzuki,
arXiv:2611.05813v1. It also supplies the centered smooth-case moment in the
SPHMC gradient-arc estimate (arXiv:2602.01338v1, Lemma B.6 and Appendix D.1).
The density/product argument is extracted from the prior private proof in
`SmoothGradientArcMoment`. Scaling a source-specific law and applying Chernoff
are separate.
-/

namespace AutoSamplingTheory.TechnicalLemmas.Probability.StdGaussianQuadraticMGF

open MeasureTheory ProbabilityTheory

noncomputable section

private theorem gaussian_weighted_exp (t x : ℝ) :
    gaussianPDFReal 0 1 x * Real.exp (t * x ^ 2) =
      (1 / Real.sqrt (2 * Real.pi)) * Real.exp (-(1 / 2 - t) * x ^ 2) := by
  simp only [gaussianPDFReal, NNReal.coe_one, mul_one, sub_zero]
  rw [mul_assoc, ← Real.exp_add]
  congr 2 <;> ring

private theorem quadratic_integrable (t : ℝ) (ht : t < 1 / 2) :
    Integrable (fun x : ℝ => Real.exp (t * x ^ 2)) (gaussianReal 0 1) := by
  rw [gaussianReal_of_var_ne_zero _ (by norm_num : (1 : NNReal) ≠ 0)]
  apply (integrable_withDensity_iff_integrable_smul'
    (measurable_gaussianPDF 0 1) (by simp [gaussianPDF_def])).mpr
  simp only [gaussianPDF_def, ENNReal.toReal_ofReal (gaussianPDFReal_nonneg _ _ _),
    smul_eq_mul, gaussian_weighted_exp]
  exact (integrable_exp_neg_mul_sq (by linarith : 0 < 1 / 2 - t)).const_mul _

private theorem quadratic_integral (t : ℝ) (ht : t < 1 / 2) :
    (∫ x : ℝ, Real.exp (t * x ^ 2) ∂gaussianReal 0 1) =
      (Real.sqrt (1 - 2 * t))⁻¹ := by
  rw [integral_gaussianReal_eq_integral_smul (by norm_num : (1 : NNReal) ≠ 0)]
  simp_rw [smul_eq_mul, gaussian_weighted_exp]
  rw [integral_const_mul, integral_gaussian, one_div, ← Real.sqrt_inv,
    ← Real.sqrt_mul (inv_nonneg.mpr (by positivity : 0 ≤ 2 * Real.pi)), ← Real.sqrt_inv]
  congr 1
  have hp := Real.pi_pos
  have hden : 1 / 2 - t ≠ 0 := by linarith
  have hden2 : 1 - 2 * t ≠ 0 := by linarith
  field_simp

private theorem basis_exp_product {E : Type*} [NormedAddCommGroup E]
    [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
    (t : ℝ) (x : Fin (Module.finrank ℝ E) → ℝ) :
    Real.exp (t * ‖∑ i, x i • stdOrthonormalBasis ℝ E i‖ ^ 2) =
      ∏ i, Real.exp (t * (x i) ^ 2) := by
  have hn : ‖∑ i, x i • stdOrthonormalBasis ℝ E i‖ ^ 2 = ∑ i, (x i) ^ 2 := by
    simpa [real_inner_self_eq_norm_sq, pow_two] using
      (stdOrthonormalBasis ℝ E).orthonormal.inner_sum x x Finset.univ
  rw [hn, Finset.mul_sum, Real.exp_sum]

/-- The squared-norm exponential of a standard Gaussian is integrable for
every real `t < 1/2`; its integral is the product of the exact scalar
integrals in any orthonormal basis. The dimension-zero product is one. -/
theorem integrable_exp_mul_norm_sq_and_integral_stdGaussian {E : Type*}
    [NormedAddCommGroup E] [InnerProductSpace ℝ E] [FiniteDimensional ℝ E]
    [MeasurableSpace E] [BorelSpace E] (t : ℝ) (ht : t < 1 / 2) :
    Integrable (fun x : E ↦ Real.exp (t * ‖x‖ ^ 2)) (stdGaussian E) ∧
      (∫ x : E, Real.exp (t * ‖x‖ ^ 2) ∂stdGaussian E) =
        ((Real.sqrt (1 - 2 * t))⁻¹) ^ Module.finrank ℝ E := by
  have hmap : Measurable
      (fun x : Fin (Module.finrank ℝ E) → ℝ => ∑ i, x i • stdOrthonormalBasis ℝ E i) :=
    by fun_prop
  have hp := Integrable.fintype_prod
    (fun _ : Fin (Module.finrank ℝ E) => quadratic_integrable t ht)
  constructor
  · unfold stdGaussian
    apply (integrable_map_measure (by fun_prop) hmap.aemeasurable).mpr
    simpa only [Function.comp_def, basis_exp_product] using hp
  · unfold stdGaussian
    rw [integral_map hmap.aemeasurable (by fun_prop)]
    simp_rw [basis_exp_product]
    rw [integral_fintype_prod_eq_pow (fun x : ℝ => Real.exp (t * x ^ 2)),
      quadratic_integral t ht]
    simp

end

end AutoSamplingTheory.TechnicalLemmas.Probability.StdGaussianQuadraticMGF
