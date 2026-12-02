import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionExpectation

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionExpectation
open scoped ENNReal NNReal Topology Interval

#print axioms actual_affine_position_expectation

/-- For the same physical starting phase, differences of two clock-expected
positions use the signed integral of the chosen clock-expected momentum. -/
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
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    let Z := physical.choose
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let wbar := ∫ w, w ∂(μy.map (fun x => (Real.sqrt η)⁻¹ • (x - y)))
      let ℓ := fun z : E × E => inner ℝ a ((Real.sqrt η)⁻¹ • (z.1 - y) - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let op := fun (f : E × E → ℝ) (t : ℝ≥0) (z : E × E) =>
        ∫ w, f (Z y xRef z t w) ∂P
      ∀ z : E × E, ∀ s t : ℝ≥0,
        IntervalIntegrable (fun u : ℝ => op v u.toNNReal z) volume (s : ℝ) (t : ℝ) ∧
        op ℓ t z - op ℓ s z = ∫ u in (s : ℝ)..(t : ℝ), op v u.toNNReal z := by
  intro P physical Z y wRef a xRef μy wbar ℓ v op z s t
  have h := (actual_affine_position_expectation hα hαβ hV hH hη hβη y wRef a).1 z
  obtain ⟨_,_,is,es⟩ := h s
  obtain ⟨_,_,it,et⟩ := h t
  refine ⟨is.symm.trans it, ?_⟩
  rw [← intervalIntegral.integral_add_adjacent_intervals is.symm it,
    intervalIntegral.integral_symm (a := 0) (b := (s : ℝ)), ← es, ← et]
  ring
