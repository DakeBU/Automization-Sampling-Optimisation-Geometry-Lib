import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedHalfTurnL2

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedHalfTurnL2

#print axioms actual_augmented_half_turn_l2

/-- Extract the fibre integral and the reflected transition together. Both use
the same H, with the auxiliary coordinate fixed in A and reflected first in K. -/
example {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2))
      (μ.prod (stdGaussian E))
    let q := fun y : E => (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    ∃ (H : Kernel (E × E) E) (K : Kernel (E × E) (E × E))
      (A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J),
      (∀ z : E × E, K z =
        (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
        ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
        (Measure.dirac ((2 : ℝ) • z.1 - z.2))) ∧
      IsSelfAdjoint A ∧
      ∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (A (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ u, f (u, z.2) ∂H (z.2, z.1) := by
  intro μ J q
  obtain ⟨_, _, _, _, _, _, _, _, _, _, H, _, _, _, _, _, _, K, _, _, hK,
    _, _, _, _, A, hsa, _, hreps, _, _⟩ :=
    actual_augmented_half_turn_l2 hα hαβ hV hH hη hβη ρ hρpos hρlt
  exact ⟨H, K, A, hK, hsa, fun f hf => (hreps f hf).2⟩
