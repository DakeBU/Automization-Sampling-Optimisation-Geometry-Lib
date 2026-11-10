import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceNearDirection

open MeasureTheory
open scoped ENNReal
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceNearDirection

/-- Exercise both product-law bounds, including the factor given by the
probability of the qualifying observation event. -/
example :
∀ {Ω : Type*} [MeasurableSpace Ω]
    (n : ℕ+) (μ : Measure Ω) [IsProbabilityMeasure μ]
    (x y : Ω → EuclideanSpace ℝ (Fin n.val)) (_hx : Measurable x) (_hy : Measurable y)
    (G : Set Ω) (_hG : MeasurableSet G) (ρ : ℝ) (_hρpos : 0 < ρ) (_hρmax : ρ ≤ 1 / 4)
    (_hgood : ∀ a ∈ G,
      ‖x a‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val) ∧
      ‖y a‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val) ∧
      min ‖NormedSpace.normalize (x a) - NormedSpace.normalize (y a)‖
        ‖NormedSpace.normalize (x a) + NormedSpace.normalize (y a)‖ < ρ),
    let τ := (volume : Measure (EuclideanSpace ℝ (Fin n.val))).toSphere
    let σ : Measure (EuclideanSpace ℝ (Fin n.val)) := (τ Set.univ)⁻¹ • τ.map Subtype.val
    let A : Set (Ω × EuclideanSpace ℝ (Fin n.val)) :=
      {z | z.1 ∈ G ∧ (9 / 20 : ℝ) < |inner ℝ z.2 (x z.1)| ∧
        |inner ℝ z.2 (y z.1)| ≤ (7 / 25 : ℝ)}
    (μ.prod σ).real A ≤ (256 * ρ ^ 2) * μ.real G ∧
      (μ.prod σ).real A ≤ 256 * ρ ^ 2 :=
  referenceNearDirection_crossing_le

#print axioms referenceNearDirection_crossing_le
