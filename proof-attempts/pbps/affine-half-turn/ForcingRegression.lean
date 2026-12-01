import AffineForcingSecondMoment

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingSecondMoment
open AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance

namespace ForcingRegression

/-- With a standard Gaussian target, observation 3 and step size 1/4, the
normalized fibre has mean -6/5 and variance 4/5. On the diagonal the forcing
is a nonzero constant. Away from the diagonal its momentum variance is
positive, and averaging its square over all three independent variables gives 11/20. -/
theorem shifted_quadratic_forcing :
    let V := fun x : ℝ => x^2/2
    let μ := (volume : Measure ℝ).tilted (fun x => -(V x + ‖x-(3:ℝ)‖^2/(2*(1/4))))
    let q := μ.map (fun x => (Real.sqrt (1/4))⁻¹ • (x-3))
    let g := fun w : ℝ => Real.sqrt (1/4) • gradient V (3 + Real.sqrt (1/4) • w)
    let wbar := ∫ w, w ∂q
    let d := fun w r => g w - g r
    let k := fun r w p : ℝ => -inner ℝ 1 (wbar + g r) -
      2 * (max (inner ℝ p (d w r)) 0)^2 * (inner ℝ 1 (d w r) / ‖d w r‖^2)
    (∀ p, k 0 0 p = -3/10) ∧ variance (k 0 2) (stdGaussian ℝ) = 5/4 ∧
      (∫ z : ℝ × ℝ × ℝ, (k z.1 z.2.1 z.2.2)^2 ∂q.prod (q.prod (stdGaussian ℝ))) = 11/20 := by
  intro V μ q g wbar d k
  have fder (z : ℝ) : deriv V z = z := by simp [V]
  let I := ContinuousLinearMap.id ℝ ℝ
  have fdV : fderiv ℝ V = fun z : ℝ => z • I := by
    funext z
    ext
    rw [fderiv_eq_deriv_mul, fder]
    rfl
  have hH (z t : ℝ) : (1:ℝ)*‖t‖^2 ≤ fderiv ℝ (fderiv ℝ V) z t t ∧
      fderiv ℝ (fderiv ℝ V) z t t ≤ (1:ℝ)*‖t‖^2 := by
    have dD : HasDerivAt (fun z : ℝ => z • I) I z := by
      simpa using (hasDerivAt_id z).smul_const I
    rw [fdV, fderiv_eq_smul_deriv, dD.deriv]
    simp [I,Real.norm_eq_abs,sq]
  have c2 : ContDiff ℝ 2 V := by dsimp [V]; fun_prop
  obtain ⟨hprob,hw,_,mean,mixed,_⟩ := conditional_gradient_covariance
    (η:=1/4) (by norm_num) le_rfl c2 hH (by norm_num) (by norm_num) 3
  let : IsProbabilityMeasure q := hprob
  have hw' : Integrable id q := hw.integrable (by norm_num)
  have gform : g = fun w : ℝ => (1/4)*id w + 3/2 := by
    funext w
    dsimp only [g]
    rw [show Real.sqrt (1/4) = 1/2 by norm_num, gradient_eq_deriv', fder]
    change 1/2*(3+1/2*w) = 1/4*w+3/2
    ring
  change (∫ w, g w ∂q) = -wbar at mean
  rw [gform, integral_add (hw'.const_mul _) (integrable_const _), integral_const_mul,
    integral_const] at mean
  simp only [id_eq, probReal_univ, one_smul] at mean
  have hwbar : wbar = -6/5 := by dsimp only [wbar] at *; linarith only [mean]
  have h11 := mixed 1 1
  change covariance (fun w : ℝ => inner ℝ 1 w) (fun w => inner ℝ 1 (g w)) q =
    inner ℝ (1:ℝ) 1 - covarianceBilin q 1 1 at h11
  simp only [RCLike.inner_apply,conj_trivial,mul_one,one_mul,covarianceBilin_real] at h11
  change covariance id g q = 1 - variance id q at h11
  rw [gform,covariance_add_const_right (hw'.const_mul _) _,covariance_const_mul_right,
    covariance_self hw.aemeasurable] at h11
  change (1/4) * variance id q = 1 - variance id q at h11
  have varW : variance id q = 4/5 := by linarith only [h11]
  have varG : variance g q = 1/20 := by
    rw [gform, variance_add_const (hw'.const_mul _).aestronglyMeasurable _,
      variance_const_mul, varW]
    norm_num
  obtain ⟨cond,_,product,_⟩ := affine_forcing_second_moment (η:=1/4)
    (by norm_num) le_rfl c2 hH (by norm_num) (by norm_num) 3 1
  have v02 := (cond 0 2).2
  change variance (k 0 2) (stdGaussian ℝ) = 5 * (inner ℝ 1 (g 2) - inner ℝ 1 (g 0))^2 at v02
  change (∫ z : ℝ × ℝ × ℝ, (k z.1 z.2.1 z.2.2)^2 ∂q.prod (q.prod (stdGaussian ℝ))) =
      11 * variance (fun w => inner ℝ 1 (g w)) q at product
  refine ⟨?_, ?_, ?_⟩
  · intro p
    norm_num [k,d,hwbar,gform,RCLike.inner_apply]
  · rw [v02,gform]
    norm_num [RCLike.inner_apply]
  · rw [product]
    simpa [RCLike.inner_apply, varG] using (show 11*(1/20 : ℝ) = 11/20 by norm_num)

#print axioms affine_forcing_second_moment
#print axioms shifted_quadratic_forcing

end ForcingRegression
