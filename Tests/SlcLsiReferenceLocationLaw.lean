import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceLocationLaw

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.AngularDegree
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceLocationLaw

/-- Verify mass one and the exact probability of every measurable position
event under the literal joint reference law. -/
example (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ) :
    let L := Fin (h + 1)
    let X := L → EuclideanSpace ℝ (Fin n.val)
    let P := {p : Fin (2 ^ (64 * (h + 1)) + 1) // Even p.val ∧ 4 ≤ p.val}
    let B := L × P
    let C := fun b : B ↦
      ((Fin b.2.val.val × (Σ j : Fin (h - b.1.val + 1),
        Fin ((2 ^ (74 * (h + 1))) ^ j.val))) → Fin n.val)
    let E := fun b : B ↦ EuclideanSpace ℝ (C b)
    let degree := fun p : P ↦
      (⟨p.val.val, p.property.1, p.property.2, Nat.le_of_lt_succ p.val.isLt⟩ :
        {p : ℕ // Even p ∧ 4 ≤ p ∧ p ≤ 2 ^ (64 * (h + 1))})
    let χ := fun r : ℝ ↦
      expNegInvGlue (r - 13 / 20) /
        (expNegInvGlue (r - 13 / 20) + expNegInvGlue (7 / 10 - r)) *
      (expNegInvGlue (1 - r) /
        (expNegInvGlue (1 - r) + expNegInvGlue (r - 19 / 20)))
    let tail := fun (x : X) (i : L) (j : Fin (h - i.val + 1)) ↦ x ⟨i.val + j.val, by omega⟩
    let c := fun (x : X) (i : L) ↦ ∏ j, χ (‖tail x i j‖ / Real.sqrt n.val)
    let field := fun (x : X) (i : L) (z : (p : P) → E (i, p)) ↦
      if ∃ j, tail x i j = 0 then 0 else
        c x i * ∑ p : P, angularDegreeComponent n h i (degree p)
          (fun j ↦ NormedSpace.normalize (tail x i j)) (z p)
    let Ω := EuclideanSpace ℝ (Σ b : B, C b)
    let H := fun (x : X) (ξ : Ω) (i : L) ↦ field x i
      (fun p ↦ WithLp.toLp 2 (fun k : C (i, p) ↦ ξ ⟨(i, p), k⟩))
    let μ := stdGaussian Ω
    let γ : Measure X := Measure.pi fun _ : L ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let w := fun z : Ω × X ↦ Real.exp (-(∑ i : L, β i * H z.2 z.1 i))
    let m := fun x : X ↦ ∫ ξ, w (ξ, x) ∂μ
    let M := ∫ x, m x ∂γ
    let Q := (μ.prod γ).withDensity (fun z ↦ ENNReal.ofReal (w z / M))
    Q Set.univ = 1 ∧
      ∀ s : Set X, MeasurableSet s →
        Q (Prod.snd ⁻¹' s) = ∫⁻ x in s, ENNReal.ofReal (m x / M) ∂γ := by
  intro L X P B C E degree χ tail c field Ω H μ γ w m M Q
  have hQ := referenceLaw_isProbabilityMeasure_map_snd n h β
  change IsProbabilityMeasure Q ∧
    Q.map Prod.snd = γ.withDensity (fun x ↦ ENNReal.ofReal (m x / M)) at hQ
  refine ⟨hQ.1.measure_univ, ?_⟩
  intro s hs
  rw [← Measure.map_apply measurable_snd hs, hQ.2, withDensity_apply _ hs]

#print axioms referenceLaw_isProbabilityMeasure_map_snd
