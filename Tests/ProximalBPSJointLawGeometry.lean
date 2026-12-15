import AutoSamplingTheory.ExampleCases.ProximalBPS.JointLawGeometry

/-!
# Check of Proposition 2.1

For the standard Gaussian potential all two-sided bounds are equalities. The theorem then gives the exact
conditional covariance `η / (1 + η)` and the exact curvature `1 / (1 + η)` of the marginal potential. The
second check rewrites the reflection symmetry: the pair `(X, X - √η Z)` has the same law as `(X, X + √η Z)`.
-/

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal

#print axioms JointLawGeometry.joint_law_geometry

namespace ProximalBPSJointLawGeometryTest
noncomputable section

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]

private theorem quadratic_hessian : ContDiff ℝ 2 (fun x : E => ‖x‖ ^ 2 / 2) ∧
    ∀ x v : E, fderiv ℝ (fderiv ℝ (fun x : E => ‖x‖ ^ 2 / 2)) x v v = ‖v‖ ^ 2 := by
  refine ⟨(contDiff_norm_sq ℝ).div_const 2, fun x v => ?_⟩
  have hd : fderiv ℝ (fun x : E => ‖x‖ ^ 2 / 2) = fun x => innerSL ℝ x := by
    funext x
    have h := (hasStrictFDerivAt_norm_sq x).hasFDerivAt.mul_const (2⁻¹ : ℝ)
    have e : (fun x : E => ‖x‖ ^ 2 / 2) = fun x => ‖x‖ ^ 2 * 2⁻¹ := by funext x; ring
    rw [e, h.fderiv]
    ext v
    simp
  rw [hd, show fderiv ℝ (fun x : E => innerSL ℝ x) x = innerSL ℝ from
    (innerSL ℝ : E →L[ℝ] E →L[ℝ] ℝ).fderiv]
  exact real_inner_self_eq_norm_sq v

variable [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- Equality in (2.12) and (2.13) for the standard Gaussian potential. -/
theorem gaussian_case {η : ℝ} (hη : 0 < η) (hη1 : η ≤ 1) (y v : E) :
    let q : Measure E := (volume : Measure E).tilted (fun x => -(‖x‖ ^ 2 / 2 + ‖x - y‖ ^ 2 / (2 * η)))
    let U : E → ℝ := fun y =>
      -Real.log (∫ x : E, Real.exp (-(‖x‖ ^ 2 / 2 + ‖x - y‖ ^ 2 / (2 * η))))
    ∫ x, inner ℝ v (x - ∫ x', x' ∂q) ^ 2 ∂q = η / (1 + η) * ‖v‖ ^ 2 ∧
      fderiv ℝ (fderiv ℝ U) y v v = 1 / (1 + η) * ‖v‖ ^ 2 := by
  intro q U
  obtain ⟨-, -, -, hy, -, -, -, -, hU, -⟩ := JointLawGeometry.joint_law_geometry
    (V := fun x : E => ‖x‖ ^ 2 / 2) (α := 1) (β := 1) (η := η) (by norm_num) le_rfl
    quadratic_hessian.1 (fun x v => by rw [quadratic_hessian.2]; norm_num) hη (by simpa using hη1)
  have h1 := (hy y).2.2.2.2.2 v
  have h2 := hU y v
  simp only [NNReal.coe_one, one_mul] at h1 h2
  exact ⟨le_antisymm h1.2 h1.1, le_antisymm h2.2 h2.1⟩

/-- The symmetry (2.14) in terms of the variables of (2.7). -/
theorem reflected_pair {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    Measure.map (fun z : E × E => (z.1, z.1 - Real.sqrt η • z.2)) (μ.prod (stdGaussian E)) =
      Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod (stdGaussian E)) := by
  intro μ
  obtain ⟨-, hj, -, -, -, -, -, -, -, -, hr⟩ :=
    JointLawGeometry.joint_law_geometry hα hαβ hV hH hη hβη
  rw [hj, Measure.map_map (by fun_prop) (by fun_prop)] at hr
  refine Eq.trans (congrArg (fun f => Measure.map f _) (funext fun z => ?_)) hr
  simp only [Function.comp_apply, Prod.mk.injEq, true_and]
  rw [two_smul]; abel

end
end ProximalBPSJointLawGeometryTest
