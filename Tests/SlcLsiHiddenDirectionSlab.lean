import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.HiddenDirectionSlab

open MeasureTheory
open scoped ENNReal
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.HiddenDirectionSlab

/-- Check the actual uniform-direction crossing inequality with the source
radii, endpoint conventions and constant, without a supplied isotropy premise. -/
example :
∀ (n : ℕ+)
    (x y : EuclideanSpace ℝ (Fin n.val)) (ρ : ℝ)
    (_hx : ‖x‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val))
    (_hy : ‖y‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val))
    (_hρpos : 0 < ρ) (_hρmax : ρ ≤ 1 / 4)
    (_hclose : min ‖NormedSpace.normalize x - NormedSpace.normalize y‖
      ‖NormedSpace.normalize x + NormedSpace.normalize y‖ ≤ ρ),
    let τ := (volume : Measure (EuclideanSpace ℝ (Fin n.val))).toSphere
    let σ : Measure (EuclideanSpace ℝ (Fin n.val)) := (τ Set.univ)⁻¹ • τ.map Subtype.val
    σ.real {v | (9 / 20 : ℝ) < |inner ℝ v x| ∧ |inner ℝ v y| ≤ (7 / 25 : ℝ)} ≤ 256 * ρ ^ 2 :=
  hiddenDirection_slabCrossing_le

#print axioms hiddenDirection_slabCrossing_le
