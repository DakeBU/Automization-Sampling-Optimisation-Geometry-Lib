import GlobalAffineHalfTurn

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal

namespace HalfTurnRegression
noncomputable section

private abbrev V := fun x : ℝ => x^2/2
private abbrev η : ℝ := 1/2
private theorem c2 : ContDiff ℝ 2 V := by fun_prop
private theorem hessian (z t : ℝ) :
    (1:ℝ)*‖t‖^2 ≤ fderiv ℝ (fderiv ℝ V) z t t ∧
      fderiv ℝ (fderiv ℝ V) z t t ≤ (1:ℝ)*‖t‖^2 := by
  let I := ContinuousLinearMap.id ℝ ℝ
  have fd : fderiv ℝ V = fun z : ℝ => z • I := by
    funext z
    ext
    rw [fderiv_eq_deriv_mul, show deriv V z = z by simp]
    rfl
  have dD : HasDerivAt (fun z : ℝ => z • I) I z := by
    simpa using (hasDerivAt_id z).smul_const I
  rw [fd, fderiv_eq_smul_deriv, dD.deriv]
  simp [I, Real.norm_eq_abs, sq]

private abbrev μ := (volume : Measure ℝ).tilted (fun x => -V x)
private abbrev J := (μ.prod (stdGaussian ℝ)).map
    (fun z : ℝ × ℝ => (z.1,z.1 + Real.sqrt η • z.2))
private abbrev fibre (y : ℝ) :=
  (volume : Measure ℝ).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
private abbrev n (y x : ℝ) := (Real.sqrt η)⁻¹ • (x-y)
private abbrev q (y : ℝ) := (fibre y).map (n y)

private def direction (y : ℝ) : ℝ := if 0 ≤ y then 1 else -1
private theorem measurable_direction : Measurable direction :=
  Measurable.ite measurableSet_Ici measurable_const measurable_const
private abbrev observable (z : ℝ × ℝ) :=
  inner ℝ (direction z.2) (n z.2 z.1 - ∫ w, w ∂q z.2)

/-- The switch at zero is genuinely nonconstant and preserves the conditional variance. -/
private theorem fibre_variance (y : ℝ) :
    variance id (q y) = 2/3 ∧ covarianceBilin (q y) (direction y) (direction y) = 2/3 := by
  obtain ⟨hq, hw, _, _, hm, _⟩ :=
    ConditionalGradientCovariance.conditional_gradient_covariance (α:=1) (β:=1) (η:=η)
      (by norm_num) le_rfl c2 hessian (by norm_num [η]) (by norm_num [η]) y
  let : IsProbabilityMeasure (q y) := hq
  have hw' : Integrable id (q y) := hw.integrable (by norm_num)
  let g := fun w : ℝ => Real.sqrt η • gradient V (y + Real.sqrt η • w)
  have gform : g = fun w : ℝ => η * id w + Real.sqrt η*y := by
    funext w
    dsimp only [g]
    rw [gradient_eq_deriv', show deriv V (y+Real.sqrt η • w) = y+Real.sqrt η • w by simp]
    change Real.sqrt η * (y+Real.sqrt η * w) = η*w+Real.sqrt η*y
    nlinarith only [congrArg (fun a : ℝ => a*w) (Real.sq_sqrt (show 0 ≤ η by norm_num [η]))]
  have h := hm 1 1
  change covariance (fun w : ℝ => inner ℝ 1 w) (fun w => inner ℝ 1 (g w)) (q y) =
    inner ℝ (1:ℝ) 1 - covarianceBilin (q y) 1 1 at h
  simp only [RCLike.inner_apply,conj_trivial,mul_one,one_mul,covarianceBilin_real] at h
  change covariance id g (q y) = 1 - variance id (q y) at h
  rw [gform,covariance_add_const_right (hw'.const_mul _) _,covariance_const_mul_right,
    covariance_self hw.aemeasurable] at h
  change (1/2) * variance id (q y) = 1 - variance id (q y) at h
  have v : variance id (q y) = 2/3 := by linarith only [h]
  refine ⟨v, ?_⟩
  rw [covarianceBilin_real_self, v]
  by_cases hs : 0 ≤ y <;> norm_num [direction, hs]

private abbrev defect (y : ℝ) := ‖direction y‖^2 - covarianceBilin (q y) (direction y) (direction y)
private theorem defect_eq (y : ℝ) : defect y = 1/3 := by
  rw [defect, (fibre_variance y).2]
  by_cases hs : 0 ≤ y <;> norm_num [direction, hs]

private abbrev cap := (show (1:ℝ) * η ≤ 1 by norm_num [η])
private abbrev actual :=
  ActualHalfTurnReversibility.actual_half_turn_reversible (α:=1) (β:=1) (η:=η)
    (by norm_num) le_rfl c2 hessian (by norm_num [η]) cap
private abbrev H := actual.choose_spec.2.2.2.2.choose_spec.2.2.choose

/-- Equation C.11 bounds the physical returned half-turn on each fibre even at βη=1/2. -/
theorem conditional_endpoint (y : ℝ) :
    (∫ x, (observable (x,y) + ∫ t, observable (t,y) ∂H (y,x))^2 ∂fibre y) ≤ 44/3 := by
  have est := ConditionalAffineHalfTurn.conditional_affine_half_turn
    (α:=1) (β:=1) (η:=η) (by norm_num) le_rfl c2 hessian
    (by norm_num [η]) (by norm_num [η]) y (direction y)
  have h := est.2.2.1.le.trans est.2.2.2
  change _ ≤ 88*(1:ℝ)*η * defect y at h
  rw [defect_eq] at h
  convert h using 1
  norm_num [η]

private instance prob_joint : IsProbabilityMeasure J :=
  (GibbsAugmentation.normalized_augmentation_density (α:=1) (η:=η)
    (by norm_num) c2 (fun x v => (hessian x v).1) (by norm_num [η])).2.1

private theorem defect_integrable : Integrable defect J.snd := by
  rw [show defect = fun _ : ℝ => (1/3:ℝ) from funext defect_eq]
  exact integrable_const _

private theorem observable_norm (hf : MemLp observable 2 J) :
    ‖hf.toLp observable‖^2 = 2/3 := by
  have row := GlobalAffineMembership.actual_global_affine_membership (α:=1) (β:=1) (η:=η)
    (by norm_num) le_rfl c2 hessian (by norm_num [η]) direction measurable_direction defect_integrable
  have moment := row.2.2.2.1
  change (∫ z, (observable z)^2 ∂J) =
    ∫ y, covarianceBilin (q y) (direction y) (direction y) ∂J.snd at moment
  calc
    _ = ∫ z, ((hf.toLp observable) z)^2 ∂J := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      simp only [real_inner_self_eq_norm_sq, Real.norm_eq_abs, sq_abs]
    _ = ∫ z, (observable z)^2 ∂J :=
      integral_congr_ae (hf.coeFn_toLp.mono fun z hz => congrArg (fun t : ℝ => t^2) hz)
    _ = _ := by simp_rw [moment, (fibre_variance _).2]; simp

private abbrev micro :=
  ActualMicroscopicBlock.actual_microscopic_block (α:=1) (β:=1) (η:=η)
    (by norm_num) le_rfl c2 hessian (by norm_num [η]) cap (1/3) (by norm_num) (by norm_num)
set_option maxRecDepth 12000 in
set_option maxHeartbeats 1800000 in
private noncomputable def A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
  let rows := micro.2.choose_spec.choose_spec.2.2.2.2.choose_spec
  let ret := rows.2.2.choose_spec
  let augmented := ret.2.2.2.2.2.2.choose_spec
  let half := augmented.2.2.2.choose_spec
  half.2.2.2.choose
private abbrev projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
  (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace ℝ)) 2 J).subtypeL
    ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
private abbrev D : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := (1 - projY) ∘L A ∘L (1 - projY)

set_option maxRecDepth 12000 in
set_option maxHeartbeats 1800000 in
/-- For the sign-changing observable, the input has positive norm, the macroscopic
projection vanishes, and the actual microscopic half-turn residual has the stated
numerical bound on the joint physical law. -/
theorem global_endpoint :
    ∃ hf : MemLp observable 2 J, let L := hf.toLp observable
      ‖L‖^2 = 2/3 ∧ projY L = 0 ∧ ‖L + D L‖^2 ≤ 44/3 := by
  obtain ⟨hf, all⟩ := GlobalAffineHalfTurn.global_affine_half_turn (E:=ℝ) (V:=V) (α:=1) (β:=1) (η:=η)
    (by norm_num) le_rfl c2 hessian (by norm_num [η]) (by norm_num [η])
    direction measurable_direction defect_integrable
  let L : Lp ℝ 2 J := hf.toLp observable
  have check := all (1/3) (by norm_num) (by norm_num)
  change projY L = 0 ∧ ‖L + D L‖^2 ≤ 88*(1:ℝ)*η * ∫ y, defect y ∂J.snd at check
  refine ⟨hf, observable_norm hf, check.1, ?_⟩
  apply check.2.trans_eq
  simp_rw [defect_eq]
  norm_num [η]

#print axioms GlobalAffineHalfTurn.global_affine_half_turn
#print axioms global_endpoint
#print axioms ConditionalAffineHalfTurn.conditional_affine_half_turn
#print axioms conditional_endpoint

end
end HalfTurnRegression
