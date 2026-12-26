import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumExpectation

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumExpectation
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 3000000
set_option maxRecDepth 14000

#print axioms actual_affine_momentum_expectation

/-- Zero elapsed time preserves initial momentum and a vanishing gradient difference leaves only harmonic acceleration. -/
example
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let Z := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose
    ∀ y wRef a : E, ∀ z₀ : E × E,
      let r := y + Real.sqrt η • wRef
      let Q := fun s : ℝ≥0 => Measure.map (Z y r z₀ s) P
      let v := fun z : E × E => inner ℝ a z.2
      let normPos := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
      let wbar := ∫ w, w ∂(μy.map normPos)
      let ℓ := fun w : E => inner ℝ a (w-wbar)
      let g := fun w : E => Real.sqrt η • gradient V (y + Real.sqrt η • w)
      let d := fun w : E => g w - g wRef
      let k := fun (w p : E) => -inner ℝ a (wbar+g wRef) -
        2 * (max (inner ℝ p (d w)) 0)^2 * (inner ℝ a (d w) / ‖d w‖^2)
      let force := fun z : E × E => -ℓ (normPos z.1) + k (normPos z.1) z.2
      (∫ z, v z ∂Q 0) = v z₀ ∧
      ∀ z : E × E, gradient V z.1 = gradient V r →
        force z = inner ℝ a (-(Real.sqrt η)⁻¹ • (z.1-(y-η • gradient V r))) := by
  intro P Z y wRef a z₀ r Q v normPos μy wbar ℓ g d k force
  obtain ⟨hf,_,_,_,_,_,_,_,_,he⟩ := actual_affine_momentum_expectation hα hαβ hV hH hη hβη y wRef a z₀ 0
  constructor
  · change (∫ z, v z ∂Q 0) - v z₀ = ∫ s in (0 : ℝ)..((0 : ℝ≥0) : ℝ), ∫ z, force z ∂Q s.toNNReal at he
    simpa only [NNReal.coe_zero,intervalIntegral.integral_same,sub_eq_zero] using he
  · intro z hz
    refine (hf z).symm.trans ?_
    change _ + _ * (Real.sqrt η * max 0 (inner ℝ z.2 (gradient V z.1-gradient V r))) = _
    have hzero : (Real.sqrt η * max 0 (inner ℝ z.2 (gradient V z.1-gradient V r))) = 0 := by
      simp only [hz,sub_self,inner_zero_right,max_self,mul_zero]
    rw [hzero,mul_zero,add_zero]

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumExpectation
