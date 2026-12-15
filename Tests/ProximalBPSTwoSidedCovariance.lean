import AutoSamplingTheory.ExampleCases.ProximalBPS.TwoSidedCovariance

/-!
# Check of Lemma D.3

For the potential `c ‖x‖² / 2` the two bounds agree. The theorem then gives the exact covariance of the
centered Gaussian law with variance `1 / c` in every direction.
-/

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS

#print axioms TwoSidedCovariance.two_sided_covariance

namespace ProximalBPSTwoSidedCovarianceTest
noncomputable section

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]

theorem quadratic_hessian (c : ℝ) : ContDiff ℝ 2 (fun x : E => c * (‖x‖ ^ 2 / 2)) ∧
    ∀ x v : E, fderiv ℝ (fderiv ℝ (fun x : E => c * (‖x‖ ^ 2 / 2))) x v v = c * ‖v‖ ^ 2 := by
  refine ⟨contDiff_const.mul ((contDiff_norm_sq ℝ).div_const 2), fun x v => ?_⟩
  have hd : fderiv ℝ (fun x : E => c * (‖x‖ ^ 2 / 2)) = fun x => c • innerSL ℝ x := by
    funext x
    have h := (hasStrictFDerivAt_norm_sq x).hasFDerivAt.const_mul (c * 2⁻¹)
    have e : (fun x : E => c * (‖x‖ ^ 2 / 2)) = fun x => c * 2⁻¹ * ‖x‖ ^ 2 := by funext x; ring
    rw [e, h.fderiv]
    ext v
    simp
    ring
  have hdd : HasFDerivAt (fun x : E => c • innerSL ℝ x) (c • (innerSL ℝ : E →L[ℝ] E →L[ℝ] ℝ)) x :=
    (innerSL ℝ : E →L[ℝ] E →L[ℝ] ℝ).hasFDerivAt.const_smul c
  rw [hd, hdd.fderiv]
  change c * inner ℝ v v = _
  rw [real_inner_self_eq_norm_sq]

/-- The law with density proportional to `exp (-c ‖x‖² / 2)` has variance `1 / c` in every direction. -/
theorem gaussian_covariance [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {c : ℝ} (hc : 0 < c) (v : E) :
    let ν : Measure E := (volume : Measure E).tilted (fun x => -(c * (‖x‖ ^ 2 / 2)))
    ∫ z, inner ℝ v (z - ∫ x, x ∂ν) ^ 2 ∂ν = c⁻¹ * ‖v‖ ^ 2 := by
  intro ν
  have h := (TwoSidedCovariance.two_sided_covariance (E := E) hc (quadratic_hessian c).1
    (fun x v => ⟨((quadratic_hessian c).2 x v).ge, ((quadratic_hessian c).2 x v).le⟩)).2.2 v
  exact le_antisymm h.2 h.1

end
end ProximalBPSTwoSidedCovarianceTest
