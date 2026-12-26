import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance

#print axioms conditional_gradient_covariance

/-- Swapping the two independent test directions preserves the mixed covariance. -/
example
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x a : E, α * ‖a‖^2 ≤ fderiv ℝ (fderiv ℝ V) x a a ∧
      fderiv ℝ (fderiv ℝ V) x a a ≤ β * ‖a‖^2)
    (hη : 0 < η) (hβη : β * η ≤ 1/2) (y : E) :
    let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let q := μy.map (fun x => (Real.sqrt η)⁻¹ • (x-y))
    let g := fun w : E => Real.sqrt η • gradient V (y + Real.sqrt η • w)
    ∀ a b : E, covariance (fun w : E => inner ℝ a w) (fun w => inner ℝ b (g w)) q =
      covariance (fun w : E => inner ℝ b w) (fun w => inner ℝ a (g w)) q := by
  intro μy q g a b
  obtain ⟨_, hw, _, _, mixed, _⟩ := conditional_gradient_covariance hα hαβ hV hH hη hβη y
  rw [mixed a b, mixed b a, real_inner_comm a b]
  congr 1
  exact covarianceBilin_comm _ _

/-- At the permitted endpoint βη=1/2, the first ratio in (C.13) is exactly one. -/
example
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x a : E, α * ‖a‖^2 ≤ fderiv ℝ (fderiv ℝ V) x a a ∧
      fderiv ℝ (fderiv ℝ V) x a a ≤ β * ‖a‖^2)
    (hη : 0 < η) (hedge : β * η = 1/2) (y : E) :
    let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let q := μy.map (fun x => (Real.sqrt η)⁻¹ • (x-y))
    let g := fun w : E => Real.sqrt η • gradient V (y + Real.sqrt η • w)
    let covW := covarianceBilin q
    ∀ a : E, variance (fun w => inner ℝ a (g w)) q ≤ ‖a‖^2 - covW a a := by
  intro μy q g covW a
  have h := ((conditional_gradient_covariance hα hαβ hV hH hη hedge.le y).2.2.2.2.2 a).1
  change variance (fun w => inner ℝ a (g w)) q ≤ (β*η/(1-β*η))*(‖a‖^2 - covW a a) at h
  rw [hedge] at h
  norm_num at h
  exact h
