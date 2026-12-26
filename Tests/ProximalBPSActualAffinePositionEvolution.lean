import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionEvolution

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionEvolution
open scoped ENNReal NNReal Topology Interval

#print axioms actual_affine_position_evolution

/-- Two observations on the same clock sample obey the signed interval identity,
even if the interval runs backwards or contains collisions. -/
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
    ∀ y wRef : E, ∀ z₀ : E × E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let wbar := ∫ w, w ∂(μy.map (fun x => (Real.sqrt η)⁻¹ • (x - y)))
      ∀ᵐ sample ∂P, ∀ s t : ℝ≥0, ∀ a : E,
        let phase := fun v : ℝ => Z y xRef z₀ v.toNNReal sample
        let pos := fun x : E => inner ℝ a ((Real.sqrt η)⁻¹ • (x - y) - wbar)
        IntervalIntegrable (fun v => inner ℝ a (phase v).2) volume (s : ℝ) (t : ℝ) ∧
        pos (phase t).1 - pos (phase s).1 =
          ∫ v in (s : ℝ)..(t : ℝ), inner ℝ a (phase v).2 := by
  intro P Z y wRef z₀ xRef μy wbar
  filter_upwards [actual_affine_position_evolution hα hαβ hV hH hη hβη y wRef z₀] with sample hs
  intro s t a phase pos
  obtain ⟨_,_,_,_,_,_,h₁⟩ := hs s
  obtain ⟨_,_,_,_,_,_,h₂⟩ := hs t
  obtain ⟨i₁,e₁⟩ := h₁ a
  obtain ⟨i₂,e₂⟩ := h₂ a
  refine ⟨i₁.symm.trans i₂, ?_⟩
  rw [← intervalIntegral.integral_add_adjacent_intervals i₁.symm i₂,
    intervalIntegral.integral_symm (a := 0) (b := (s : ℝ)), ← e₁, ← e₂]
  ring
