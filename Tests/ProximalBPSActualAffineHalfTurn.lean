import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineHalfTurn

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineHalfTurn

#print axioms actual_affine_half_turn

namespace ProximalBPSActualAffineHalfTurnTest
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

private instance prob_joint : IsProbabilityMeasure J :=
  (GibbsAugmentation.normalized_augmentation_density (α:=1) (η:=η)
    (by norm_num) c2 (fun x v => (hessian x v).1) (by norm_num [η])).2.1

private theorem defect_integrable : Integrable defect J.snd := by
  rw [show defect = fun _ : ℝ => (1/3:ℝ) from funext defect_eq]
  exact integrable_const _

private abbrev projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
  (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace ℝ)) 2 J).subtypeL
    ∘L condExpL2 ℝ ℝ measurable_snd.comap_le

set_option maxRecDepth 12000 in
set_option maxHeartbeats 1800000 in
/-- At the endpoint βη = 1/2, for the quadratic potential and a direction that changes sign
with the observation, the covariance defect is 1/3 on every fibre. Both the conditional
estimate (C.11) and the global microscopic estimate therefore give 44/3. -/
example :
    ∃ (H : Kernel (ℝ × ℝ) ℝ) (A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J),
      (∀ y : ℝ, (∫ x, (observable (x,y) + ∫ t, observable (t,y) ∂H (y,x))^2 ∂fibre y) ≤ 44/3) ∧
      ∃ hf : MemLp observable 2 J, projY (hf.toLp observable) = 0 ∧
        ‖hf.toLp observable +
          ((1 - projY) ∘L A ∘L (1 - projY)) (hf.toLp observable)‖^2 ≤ 44/3 := by
  obtain ⟨H, A, _, _, _, cond, glob⟩ := actual_affine_half_turn (E:=ℝ) (V:=V) (α:=1) (β:=1) (η:=η)
    (by norm_num) le_rfl c2 hessian (by norm_num [η]) (by norm_num [η])
    (1/3) (by norm_num) (by norm_num)
  refine ⟨H, A, fun y => ?_, ?_⟩
  · have h := (cond y (direction y)).2
    change _ ≤ 88*(1:ℝ)*η * defect y at h
    rw [defect_eq] at h
    convert h using 1
    norm_num [η]
  · obtain ⟨hf, zero, bound⟩ := glob direction measurable_direction defect_integrable
    refine ⟨hf, zero, ?_⟩
    change _ ≤ 88*(1:ℝ)*η * ∫ y, defect y ∂J.snd at bound
    apply bound.trans_eq
    simp_rw [defect_eq]
    norm_num [η]

end
end ProximalBPSActualAffineHalfTurnTest
