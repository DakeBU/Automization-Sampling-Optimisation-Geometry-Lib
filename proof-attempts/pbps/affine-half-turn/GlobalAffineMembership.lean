import AffineCovarianceDefect
import AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingL2
import Mathlib.Probability.Kernel.Composition.IntegralCompProd

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped ENNReal NNReal
namespace AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalAffineMembership
noncomputable section

/-- For a measurable coefficient field with integrable normalized covariance defect,
the centered affine fibre observable belongs to the joint Gibbs L² space.
Its conditional means vanish at every observation and its energy is the integrated
directional covariance. -/
theorem actual_global_affine_membership
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, α * ‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ β * ‖v‖^2)
    (hη : 0 < η) (a : E → E) (ha : Measurable a) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2))
    let μy := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let normalize := fun y x : E => (Real.sqrt η)⁻¹ • (x-y)
    let q := fun y => (μy y).map (normalize y)
    let wbar := fun y => ∫ w, w ∂q y
    let f := fun z : E × E => inner ℝ (a z.2) (normalize z.2 z.1 - wbar z.2)
    Integrable (fun y => ‖a y‖^2 - covarianceBilin (q y) (a y) (a y)) J.snd →
    Measurable f ∧ MemLp f 2 J ∧ (∀ y, (∫ x, f (x,y) ∂μy y) = 0) ∧
      (∫ z, (f z)^2 ∂J) = (∫ y, covarianceBilin (q y) (a y) (a y) ∂J.snd) ∧
      ∃ R : Kernel E E, IsMarkovKernel R ∧ (∀ y, R y = μy y) ∧
        J.map Prod.swap = J.snd ⊗ₘ R := by
  classical
  let : CompleteSpace E := FiniteDimensional.complete ℝ E
  intro μ J μy normalize q wbar f hdef
  obtain ⟨hZ, hJ, _⟩ := GibbsAugmentation.normalized_augmentation_density
    hα hV (fun x v => (hH x v).1) hη
  have hI : Integrable (fun x => Real.exp (-V x)) (volume : Measure E) :=
    Integrable.of_integral_ne_zero hZ.ne'
  let : IsProbabilityMeasure μ := isProbabilityMeasure_tilted hI
  let : IsProbabilityMeasure J := hJ
  obtain ⟨R, hR, hrow, hcond⟩ :=
    TechnicalLemmas.Probability.GaussianConditionalKernel.exists_tilted_isCondKernel μ hη
  let : IsMarkovKernel R := hR
  have hpost (y : E) : R y = μy y := by
    rw [hrow]
    dsimp only [μ, μy]
    rw [tilted_tilted hI]
    congr 1
    funext x
    simp only [Pi.add_apply]
    ring
  have hdis : J.map Prod.swap = J.snd ⊗ₘ R := by
    simpa only [Measure.fst_map_swap] using hcond.disintegrate.symm
  have hnorm (y : E) : Measurable (normalize y) := by dsimp [normalize]; fun_prop
  have hd (y : E) : q y = (R y).map (normalize y) := by rw [hpost]
  have prob (y : E) : IsProbabilityMeasure (q y) := by
    rw [hd]; exact Measure.isProbabilityMeasure_map (hnorm y).aemeasurable
  have normLp (y : E) : MemLp (normalize y) 2 (R y) := by
    have hx := (TechnicalLemmas.Measure.GaussianConvolutionRegularity.gaussian_convolution_derivatives
      μ (C := 1) hη zero_lt_one).1 y
    have hxR : MemLp (fun x : E => x) 2 (R y) := by simpa only [hrow] using hx.2
    exact (hxR.sub (memLp_const y)).const_smul _
  have idLp (y : E) : MemLp id 2 (q y) := by
    rw [hd]
    exact (memLp_map_measure_iff (g := id) (by fun_prop) (hnorm y).aemeasurable).2 (normLp y)
  have mean (y : E) : wbar y = ∫ x, normalize y x ∂R y := by
    change (∫ w, w ∂q y) = _
    rw [hd]
    exact integral_map (hnorm y).aemeasurable (by fun_prop)
  have hbar : Measurable wbar := by
    rw [funext mean]
    have hn : Measurable (fun z : E × E => normalize z.1 z.2) := by dsimp [normalize]; fun_prop
    exact (hn.stronglyMeasurable.integral_kernel_prod_right' (κ := R)).measurable
  have hf : Measurable f := by dsimp [f, normalize]; fun_prop
  have fibreLp (y : E) : MemLp (fun x => f (x,y)) 2 (R y) :=
    ((normLp y).sub (memLp_const (wbar y))).const_inner (a y)
  have centred (y : E) : (∫ x, f (x,y) ∂μy y) = 0 := by
    rw [← hpost]
    have hn := (normLp y).integrable one_le_two
    change (∫ x, inner ℝ (a y) (normalize y x - wbar y) ∂R y) = 0
    have hsub : Integrable (fun x => normalize y x - wbar y) (R y) := hn.sub (integrable_const _)
    rw [integral_inner hsub, integral_sub hn (integrable_const _)]
    simp [mean y]
  let c := fun y : E => covarianceBilin (q y) (a y) (a y)
  have energy (y : E) : (∫ x, (f (x,y))^2 ∂R y) = c y := by
    let := prob y
    change _ = covarianceBilin (q y) (a y) (a y)
    rw [covarianceBilin_apply (idLp y)]
    change _ = ∫ w, inner ℝ (a y) (w-wbar y) * inner ℝ (a y) (w-wbar y) ∂q y
    conv_rhs => rw [hd y, integral_map (hnorm y).aemeasurable (by fun_prop)]
    simp only [f, pow_two]
  let G := fun z : E × E => (f z.swap)^2
  have hG : Measurable G := (hf.comp measurable_swap).pow_const _
  have hc : Measurable c := by
    rw [← funext energy]
    exact (hG.stronglyMeasurable.integral_kernel_prod_right' (κ := R)).measurable
  let b := α*η/(1+α*η)
  have hb : 0 < b := by dsimp [b]; positivity
  have lower (y : E) : b * ‖a y‖^2 ≤ ‖a y‖^2 - c y :=
    AffineCovarianceDefect.affine_covariance_defect_lower hα hαβ hV hH hη y (a y)
  have ha2 : Integrable (fun y => ‖a y‖^2) J.snd := by
    refine (hdef.const_mul b⁻¹).mono_nonneg ((ha.norm.pow_const 2).aestronglyMeasurable)
      (Filter.Eventually.of_forall fun y => sq_nonneg _) (Filter.Eventually.of_forall fun y => ?_)
    have h := mul_le_mul_of_nonneg_left (lower y) (inv_nonneg.mpr hb.le)
    simpa only [← mul_assoc, inv_mul_cancel₀ hb.ne', one_mul] using h
  have hcI : Integrable c J.snd := by
    refine ha2.mono_nonneg hc.aestronglyMeasurable
      (Filter.Eventually.of_forall fun y => covarianceBilin_self_nonneg _) ?_
    filter_upwards with y
    have h := (mul_nonneg hb.le (sq_nonneg ‖a y‖)).trans (lower y)
    linarith
  have hGI : Integrable G (J.snd ⊗ₘ R) := by
    apply (Measure.integrable_compProd_iff hG.aestronglyMeasurable).2
    refine ⟨Filter.Eventually.of_forall (fun y => (fibreLp y).integrable_sq), ?_⟩
    convert hcI using 1
    funext y
    simpa only [G, Prod.swap_prod_mk, Real.norm_eq_abs, abs_pow, sq_abs] using energy y
  have hswapI : Integrable G (J.map Prod.swap) := hdis ▸ hGI
  have hsq : Integrable (fun z => (f z)^2) J := by
    exact (integrable_map_measure hG.aestronglyMeasurable measurable_swap.aemeasurable).1 hswapI
  refine ⟨hf, (memLp_two_iff_integrable_sq hf.aestronglyMeasurable).2 hsq, centred, ?_,
    R, hR, hpost, hdis⟩
  calc
    (∫ z, (f z)^2 ∂J) = ∫ z, G z ∂J.map Prod.swap :=
      (integral_map measurable_swap.aemeasurable hG.aestronglyMeasurable).symm
    _ = ∫ z, G z ∂J.snd ⊗ₘ R := by rw [hdis]
    _ = ∫ y, c y ∂J.snd := (Measure.integral_compProd hGI).trans
      (integral_congr_ae (Filter.Eventually.of_forall energy))

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalAffineMembership
