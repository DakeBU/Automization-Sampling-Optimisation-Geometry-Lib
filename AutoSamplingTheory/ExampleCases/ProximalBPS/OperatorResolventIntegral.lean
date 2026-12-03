import Mathlib.Analysis.Calculus.ParametricIntegral
import Mathlib.Analysis.InnerProductSpace.Positive
import Mathlib.Analysis.SpecialFunctions.ImproperIntegrals
import Mathlib.Tactic.Module

open ContinuousLinearMap Filter MeasureTheory Set
open scoped Ring Topology

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.OperatorResolventIntegral

section Proof

variable {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℝ H] [CompleteSpace H]

local notation "Op" => H →L[ℝ] H

private theorem unit_and_inverse_norm_of_coercive (T : Op) {c : ℝ}
    (hc : 0 < c) (hT : ∀ u : H, c * ‖u‖ ^ 2 ≤ inner ℝ (T u) u) :
    IsUnit T ∧ ‖T⁻¹ʳ‖ ≤ c⁻¹ := by
  have huT : IsUnit T := by
    apply isUnit_of_forall_le_norm_inner_map T (c := ⟨c, hc.le⟩) hc
    intro u
    rw [mul_comm]
    exact (hT u).trans (le_abs_self _)
  refine ⟨huT, opNorm_le_bound _ (inv_nonneg.mpr hc.le) ?_⟩
  intro x
  let u := T⁻¹ʳ x
  change ‖u‖ ≤ c⁻¹ * ‖x‖
  have hTu : T u = x := by
    change (T * T⁻¹ʳ) x = x
    rw [Ring.mul_inverse_cancel T huT, one_apply_eq_self]
  by_cases hu : u = 0
  · simp [hu, mul_nonneg (inv_nonneg.mpr hc.le) (norm_nonneg x)]
  apply (le_inv_mul_iff₀ hc).2
  apply le_of_mul_le_mul_right _ (norm_pos_iff.mpr hu)
  calc
    c * ‖u‖ * ‖u‖ = c * ‖u‖ ^ 2 := by rw [pow_two, mul_assoc]
    _ ≤ inner ℝ (T u) u := hT u
    _ ≤ ‖x‖ * ‖u‖ := hTu ▸ real_inner_le_norm x u

private noncomputable def shiftedSquare (B : Op) (t : ℝ) : Op :=
  t ^ 2 • (1 : Op) + B ^ 2

omit [CompleteSpace H] in
private theorem lower_form (B : Op) (hB : 1 ≤ B) (u : H) :
    ‖u‖ ^ 2 ≤ inner ℝ (B u) u := by
  have h := ((ContinuousLinearMap.le_def _ _).mp hB).inner_nonneg_left u
  simpa [sub_apply, one_apply_eq_self, inner_sub_left, real_inner_self_eq_norm_sq] using h

private theorem shifted_unit_and_norm (B : Op) (hB : 1 ≤ B) (t : ℝ) :
    IsUnit (shiftedSquare B t) ∧ ‖(shiftedSquare B t)⁻¹ʳ‖ ≤ (1 + t ^ 2)⁻¹ := by
  have hId : (0 : Op) ≤ 1 := (nonneg_iff_isPositive _).mpr isPositive_one
  have hBpos := (nonneg_iff_isPositive B).mp (hId.trans hB)
  apply unit_and_inverse_norm_of_coercive _ (by positivity)
  intro u
  have hB_lower : ‖u‖ ≤ ‖B u‖ := by
    by_cases hu : u = 0
    · simp [hu]
    · apply le_of_mul_le_mul_right _ (norm_pos_iff.mpr hu)
      simpa [pow_two] using (lower_form B hB u).trans (real_inner_le_norm (B u) u)
  have hBsq : inner ℝ (B (B u)) u = ‖B u‖ ^ 2 :=
    (hBpos.isSymmetric (B u) u).trans (real_inner_self_eq_norm_sq _)
  have hinner : inner ℝ (shiftedSquare B t u) u = t ^ 2 * ‖u‖ ^ 2 + ‖B u‖ ^ 2 := by
    simp [shiftedSquare, pow_two B, add_apply, smul_apply, one_apply_eq_self, mul_apply_eq_comp,
      inner_add_left, real_inner_smul_left, hBsq]
  calc
    (1 + t ^ 2) * ‖u‖ ^ 2 = t ^ 2 * ‖u‖ ^ 2 + ‖u‖ ^ 2 := by ring
    _ ≤ t ^ 2 * ‖u‖ ^ 2 + ‖B u‖ ^ 2 :=
      add_le_add le_rfl (pow_le_pow_left₀ (norm_nonneg _) hB_lower _)
    _ = inner ℝ (shiftedSquare B t u) u := hinner.symm

private theorem hasDerivAt_ringInverse_curve {f : ℝ → Op} {d : Op} {s : ℝ}
    (hf : HasDerivAt f d s) (hu : IsUnit (f s)) :
    HasDerivAt (fun w => (f w)⁻¹ʳ) (-((f s)⁻¹ʳ * d * (f s)⁻¹ʳ)) s := by
  obtain ⟨u, hu⟩ := hu
  have hi := hasFDerivAt_ringInverse (𝕜 := ℝ) u
  have h := (hu ▸ hi).comp_hasDerivAt s hf
  simpa only [neg_apply, ContinuousLinearMap.mulLeftRight_apply,
    Function.comp_def, ← Ring.inverse_unit, hu] using h

private theorem hasDerivAt_shifted_inverse (B : Op) (hB : 1 ≤ B) (t : ℝ) :
    HasDerivAt (fun x => (shiftedSquare B x)⁻¹ʳ)
      (-(2 * t) • ((shiftedSquare B t)⁻¹ʳ * (shiftedSquare B t)⁻¹ʳ)) t := by
  have hT : HasDerivAt (shiftedSquare B) ((2 * t) • (1 : Op)) t := by
    change HasDerivAt (fun x : ℝ => x ^ 2 • (1 : Op) + B ^ 2) ((2 * t) • (1 : Op)) t
    simpa using ((((hasDerivAt_id t).pow 2).smul_const (1 : Op)).add_const (B ^ 2))
  simpa [mul_smul_comm, smul_mul_assoc, neg_smul] using
    hasDerivAt_ringInverse_curve hT (shifted_unit_and_norm B hB t).1

private noncomputable def operatorPath (B : Op) (s : ℝ) : Op :=
  1 + s ^ 2 • (B - 1)

omit [CompleteSpace H] in
private theorem one_le_operatorPath (B : Op) (hB : 1 ≤ B) (s : ℝ) :
    1 ≤ operatorPath B s := by
  have hpos := (ContinuousLinearMap.le_def _ _).mp hB
  rw [ContinuousLinearMap.le_def, operatorPath, add_sub_cancel_left]
  exact hpos.smul_of_nonneg (sq_nonneg _)

private noncomputable def pathInverse (B : Op) (s t : ℝ) : Op :=
  (shiftedSquare (operatorPath B s) t)⁻¹ʳ

private noncomputable def pathIntegrand (B : Op) (s t : ℝ) : Op :=
  operatorPath B s * pathInverse B s t

private noncomputable def pathVelocity (B : Op) (s : ℝ) : Op :=
  (2 * s) • (B - 1)

private noncomputable def derivativeIntegrand (B : Op) (s t : ℝ) : Op :=
  pathVelocity B s * ((2 * t ^ 2) • (pathInverse B s t * pathInverse B s t) -
    pathInverse B s t)

omit [CompleteSpace H] in
private theorem commute_ringInverse_right {X Y : Op} (hXY : Commute X Y)
    (hY : IsUnit Y) : Commute X Y⁻¹ʳ := by
  obtain ⟨Y, rfl⟩ := hY
  rw [Ring.inverse_unit]
  exact hXY.units_inv_right

private theorem hasDerivAt_pathIntegrand (B : Op) (hB : 1 ≤ B) (s t : ℝ) :
    HasDerivAt (fun v => pathIntegrand B v t) (derivativeIntegrand B s t) s := by
  let U := operatorPath B s
  let d := pathVelocity B s
  let R := pathInverse B s t
  let T := shiftedSquare U t
  have hunit : IsUnit T := (shifted_unit_and_norm U (one_le_operatorPath B hB s) t).1
  have hU : HasDerivAt (operatorPath B) d s := by
    change HasDerivAt (fun x : ℝ => 1 + x ^ 2 • (B - 1)) ((2 * s) • (B - 1)) s
    simpa using ((((hasDerivAt_id s).pow 2).smul_const (B - 1)).const_add (1 : Op))
  have hT : HasDerivAt (fun v => shiftedSquare (operatorPath B v) t) (d * U + U * d) s := by
    change HasDerivAt (fun v => t ^ 2 • (1 : Op) + operatorPath B v ^ 2) (d * U + U * d) s
    simpa only [Pi.mul_apply, ← pow_two] using (hU.mul hU).const_add (t ^ 2 • (1 : Op))
  have hR := hasDerivAt_ringInverse_curve hT hunit
  have hdU : Commute d U := by
    exact ((Commute.one_right (B - 1)).add_right
      ((Commute.refl (B - 1)).smul_right (s ^ 2))).smul_left (2 * s)
  have hUR : Commute U R := commute_ringInverse_right
    (((Commute.one_right U).smul_right (t ^ 2)).add_right ((Commute.refl U).pow_right 2)) hunit
  have hdR : Commute d R := commute_ringInverse_right
    (((Commute.one_right d).smul_right (t ^ 2)).add_right (hdU.pow_right 2)) hunit
  have hcancel : (t ^ 2 • (1 : Op) + U ^ 2) * R = 1 := Ring.mul_inverse_cancel T hunit
  have hURR : U ^ 2 * (R * R) = R - t ^ 2 • (R * R) := by
    apply eq_sub_of_add_eq
    calc
      U ^ 2 * (R * R) + t ^ 2 • (R * R) = (t ^ 2 • (1 : Op) + U ^ 2) * (R * R) := by
        simp [add_mul, add_comm]
      _ = R := by rw [← mul_assoc, hcancel, one_mul]
  have hmove : U * (R * (d * U) * R) = d * (U ^ 2 * (R * R)) := by
    calc
      U * (R * (d * U) * R) = U * ((R * d) * (U * R)) := by simp only [mul_assoc]
      _ = U * (d * (U * (R * R))) := by
        rw [← hdR.eq, mul_assoc d, ← mul_assoc R, ← hUR.eq]
        simp [mul_assoc]
      _ = d * (U ^ 2 * (R * R)) := by rw [← mul_assoc U, ← hdU.eq]; simp [pow_two, mul_assoc]
  have hcalc : d * R + U * (- (R * (d * U + U * d) * R)) =
      d * ((2 * t ^ 2) • (R * R) - R) := by
    rw [← hdU.eq, ← two_smul ℝ (d * U), mul_smul_comm, smul_mul_assoc, mul_neg,
      mul_smul_comm, hmove, hURR]
    simp only [mul_sub, mul_smul_comm, smul_sub, smul_smul]
    module
  change HasDerivAt (fun v => operatorPath B v * (shiftedSquare (operatorPath B v) t)⁻¹ʳ)
    (d * ((2 * t ^ 2) • (R * R) - R)) s
  rw [← hcalc]
  exact hU.mul hR

private theorem continuous_pathInverse (B : Op) (hB : 1 ≤ B) (s : ℝ) :
    Continuous (pathInverse B s) :=
  continuous_iff_continuousAt.2 fun t =>
    (hasDerivAt_shifted_inverse (operatorPath B s) (one_le_operatorPath B hB s) t).continuousAt

private theorem integrable_pathInverse (B : Op) (hB : 1 ≤ B) (s : ℝ) :
    IntegrableOn (pathInverse B s) (Ioi 0) := by
  apply Integrable.mono' integrable_inv_one_add_sq.integrableOn
    (continuous_pathInverse B hB s).aestronglyMeasurable
  exact Eventually.of_forall fun t =>
    (shifted_unit_and_norm (operatorPath B s) (one_le_operatorPath B hB s) t).2

private theorem norm_derivativeIntegrand_le (B : Op) (hB : 1 ≤ B) {s : ℝ} (hs : s ∈ Ioo (-2) 2)
    (t : ℝ) : ‖derivativeIntegrand B s t‖ ≤ (12 * ‖B - 1‖) * (1 + t ^ 2)⁻¹ := by
  let R := pathInverse B s t
  let b : ℝ := (1 + t ^ 2)⁻¹
  have hR : ‖R‖ ≤ b := (shifted_unit_and_norm (operatorPath B s) (one_le_operatorPath B hB s) t).2
  have htR : t ^ 2 * ‖R‖ ≤ 1 := calc
    _ ≤ t ^ 2 * b := mul_le_mul_of_nonneg_left hR (sq_nonneg _)
    _ ≤ 1 := (div_le_one₀ (by positivity : 0 < 1 + t ^ 2)).2 (le_add_of_nonneg_left zero_le_one)
  have hQ : ‖(2 * t ^ 2) • (R * R) - R‖ ≤ 3 * b := calc
    _ ≤ ‖(2 * t ^ 2) • (R * R)‖ + ‖R‖ := norm_sub_le _ _
    _ ≤ (2 * t ^ 2) * (‖R‖ * ‖R‖) + ‖R‖ := by
      rw [norm_smul, Real.norm_eq_abs, abs_of_nonneg (by positivity)]
      gcongr
      exact norm_mul_le _ _
    _ = 2 * (t ^ 2 * ‖R‖) * ‖R‖ + ‖R‖ := by ring
    _ ≤ 2 * 1 * b + b := by gcongr
    _ = 3 * b := by ring
  have hd : ‖pathVelocity B s‖ ≤ 4 * ‖B - 1‖ := by
    rw [pathVelocity, norm_smul, Real.norm_eq_abs]
    apply mul_le_mul_of_nonneg_right _ (norm_nonneg _)
    exact abs_le.2 ⟨by linarith [hs.1], by linarith [hs.2]⟩
  calc
    _ ≤ ‖pathVelocity B s‖ * ‖(2 * t ^ 2) • (R * R) - R‖ := norm_mul_le _ _
    _ ≤ (4 * ‖B - 1‖) * (3 * b) :=
      mul_le_mul hd hQ (norm_nonneg _) (by positivity)
    _ = (12 * ‖B - 1‖) * (1 + t ^ 2)⁻¹ := by dsimp [b]; ring

private theorem integral_derivativeIntegrand_zero (B : Op) (hB : 1 ≤ B) (s : ℝ)
    (hi : IntegrableOn (derivativeIntegrand B s) (Ioi 0)) :
    (∫ t in Ioi (0 : ℝ), derivativeIntegrand B s t) = 0 := by
  let G (t : ℝ) := -(pathVelocity B s * (t • pathInverse B s t))
  have hderiv (t : ℝ) : HasDerivAt G (derivativeIntegrand B s t) t := by
    have hR := hasDerivAt_shifted_inverse (operatorPath B s) (one_le_operatorPath B hB s) t
    have hh := (((hasDerivAt_id t).smul hR).const_mul (pathVelocity B s)).neg
    have ht : t * (2 * t) = 2 * t ^ 2 := by ring
    convert hh using 1 <;> try rfl
    simp only [derivativeIntegrand, pathInverse, id_eq, one_smul, neg_smul, smul_neg, smul_smul, ht]
    simp only [mul_sub, mul_add, mul_neg]
    abel
  have htop : Tendsto G atTop (𝓝 0) := by
    apply tendsto_zero_iff_norm_tendsto_zero.2
    refine squeeze_zero' (g := fun t => ‖pathVelocity B s‖ * t⁻¹)
      (.of_forall fun t => norm_nonneg (G t)) ?_ ?_
    · filter_upwards [eventually_ge_atTop (1 : ℝ)] with t ht
      have ht0 : 0 < t := zero_lt_one.trans_le ht
      have hdiv : t * (1 + t ^ 2)⁻¹ ≤ t⁻¹ := by
        rw [← div_eq_mul_inv, ← one_div]
        exact (div_le_div_iff₀ (by positivity) ht0).2 (by nlinarith)
      calc
        ‖G t‖ ≤ ‖pathVelocity B s‖ * (t * ‖pathInverse B s t‖) := by
          calc
            ‖G t‖ = ‖pathVelocity B s * (t • pathInverse B s t)‖ := norm_neg _
            _ ≤ ‖pathVelocity B s‖ * ‖t • pathInverse B s t‖ := norm_mul_le _ _
            _ = _ := by rw [norm_smul, Real.norm_eq_abs, abs_of_nonneg ht0.le]
        _ ≤ ‖pathVelocity B s‖ * (t * (1 + t ^ 2)⁻¹) :=
          mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left
            (shifted_unit_and_norm (operatorPath B s) (one_le_operatorPath B hB s) t).2 ht0.le)
            (norm_nonneg _)
        _ ≤ ‖pathVelocity B s‖ * t⁻¹ := mul_le_mul_of_nonneg_left hdiv (norm_nonneg _)
    · simpa using (tendsto_inv_atTop_zero (𝕜 := ℝ)).const_mul ‖pathVelocity B s‖
  simpa [G] using integral_Ioi_of_hasDerivAt_of_tendsto' (fun t _ => hderiv t) hi htop

private theorem hasDerivAt_pathIntegral_zero (B : Op) (hB : 1 ≤ B) {s : ℝ}
    (hs : s ∈ Ioo (-2) 2) :
    HasDerivAt (fun v => ∫ t in Ioi (0 : ℝ), pathIntegrand B v t) 0 s := by
  let μ := (volume : Measure ℝ).restrict (Ioi 0)
  have hFcont (x : ℝ) : Continuous (pathIntegrand B x) :=
    continuous_const.mul (continuous_pathInverse B hB x)
  have hDcont : Continuous (derivativeIntegrand B s) := by
    have hR := continuous_pathInverse B hB s
    unfold derivativeIntegrand
    fun_prop
  have hFint : Integrable (pathIntegrand B s) μ :=
    (ContinuousLinearMap.mul ℝ Op (operatorPath B s)).integrable_comp (integrable_pathInverse B hB s)
  have hbound : Integrable (fun t : ℝ => (12 * ‖B - 1‖) * (1 + t ^ 2)⁻¹) μ :=
    (integrable_inv_one_add_sq.integrableOn :
      Integrable (fun t : ℝ => (1 + t ^ 2)⁻¹) μ).const_mul _
  obtain ⟨hint, hderiv⟩ := hasDerivAt_integral_of_dominated_loc_of_deriv_le
    (μ := μ) (F := pathIntegrand B) (F' := derivativeIntegrand B)
    (Ioo_mem_nhds hs.1 hs.2)
    (.of_forall fun x => (hFcont x).aestronglyMeasurable) hFint hDcont.aestronglyMeasurable
    (.of_forall fun t x hx => norm_derivativeIntegrand_le B hB hx t) hbound
    (.of_forall fun t x _ => hasDerivAt_pathIntegrand B hB x t)
  rw [integral_derivativeIntegrand_zero B hB s hint] at hderiv
  exact hderiv

private theorem integral_pathIntegrand_zero (B : Op) :
    (∫ t in Ioi (0 : ℝ), pathIntegrand B 0 t) = (Real.pi / 2) • (1 : Op) := by
  have heq (t : ℝ) : pathIntegrand B 0 t = (1 + t ^ 2)⁻¹ • (1 : Op) := by
    have hshift : shiftedSquare (1 : Op) t = (1 + t ^ 2) • (1 : Op) := by
      simp [shiftedSquare, add_smul, add_comm]
    have hunit := (shifted_unit_and_norm (1 : Op) le_rfl t).1
    change operatorPath B 0 * (shiftedSquare (operatorPath B 0) t)⁻¹ʳ = _
    have hPath : operatorPath B 0 = 1 := by simp [operatorPath]
    rw [hPath, one_mul]
    symm
    rw [← one_mul ((shiftedSquare (1 : Op) t)⁻¹ʳ)]
    apply (Ring.eq_mul_inverse_iff_mul_eq _ _ _ hunit).2
    rw [hshift, smul_mul_smul, one_mul, inv_mul_cancel₀ (by positivity), one_smul]
  simp_rw [heq]
  rw [integral_smul_const, integral_Ioi_inv_one_add_sq, Real.arctan_zero, sub_zero]

end Proof

/-- The real operator inverse as a convergent resolvent integral in PBPS Lemma D.4. -/
theorem inverse_eq_resolvent_integral {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (B : H →L[ℝ] H) (hB : 1 ≤ B) :
    IsUnit B ∧
      IntegrableOn (fun t : ℝ => (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2)⁻¹ʳ) (Set.Ioi 0) ∧
      B⁻¹ʳ = (2 / Real.pi) •
        (∫ t in Set.Ioi (0 : ℝ), (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2)⁻¹ʳ) := by
  have hunit : IsUnit B := (unit_and_inverse_norm_of_coercive B zero_lt_one (by
    simpa only [one_mul] using lower_form B hB)).1
  let J (s : ℝ) := ∫ t in Ioi (0 : ℝ), pathIntegrand B s t
  have hderiv (s : ℝ) (hs : s ∈ Icc 0 1) : HasDerivAt J 0 s :=
    hasDerivAt_pathIntegral_zero B hB ⟨by linarith [hs.1], by linarith [hs.2]⟩
  have hj : J 1 = J 0 :=
    constant_of_has_deriv_right_zero
      (fun s hs => (hderiv s hs).continuousAt.continuousWithinAt)
      (fun s hs => (hderiv s (mem_Icc_of_Ico hs)).hasDerivWithinAt) 1 (by norm_num)
  have hPath : operatorPath B 1 = B := by simp [operatorPath]
  have hint : IntegrableOn (fun t : ℝ => (shiftedSquare B t)⁻¹ʳ) (Ioi 0) := by
    have h := integrable_pathInverse B hB 1
    change IntegrableOn (fun t => (shiftedSquare (operatorPath B 1) t)⁻¹ʳ) (Ioi 0) at h
    rwa [hPath] at h
  let I : H →L[ℝ] H := ∫ t in Ioi (0 : ℝ), (shiftedSquare B t)⁻¹ʳ
  have hmul : B * I = (Real.pi / 2) • (1 : H →L[ℝ] H) := calc
    _ = J 1 := by
      dsimp only [J, I, pathIntegrand, pathInverse]
      rw [hPath, integral_const_mul_of_integrable hint]
    _ = J 0 := hj
    _ = _ := integral_pathIntegrand_zero B
  have hI : I = (Real.pi / 2) • B⁻¹ʳ := by
    have h := congrArg (fun x => B⁻¹ʳ * x) hmul
    simpa only [Ring.inverse_mul_cancel_left B I hunit, mul_smul_comm, mul_one] using h
  refine ⟨hunit, hint, ?_⟩
  change B⁻¹ʳ = (2 / Real.pi) • I
  have hfactor : (2 / Real.pi) * (Real.pi / 2) = 1 := by field_simp [Real.pi_ne_zero]
  rw [hI, smul_smul, hfactor, one_smul]

end AutoSamplingTheory.ExampleCases.ProximalBPS.OperatorResolventIntegral
