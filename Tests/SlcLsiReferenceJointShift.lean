import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceJointShift

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.AngularDegree
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceJointShift

noncomputable section

/-- Check the coefficient-position reference law and its reverse, with no
caller-supplied probability laws or location density. -/
example :
  ∀ (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ),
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
    let S := fun i : L ↦ ∑ j : Fin (h - i.val + 1), (2 ^ (74 * (h + 1))) ^ j.val
    let a := fun (i : L) (p : P) ↦ 1 / ((p.val.val : ℝ) ^ 4 * (S i : ℝ) ^ 2 *
      Real.sqrt ((h - i.val + 1 : ℕ) * Real.log (2 * (2 : ℝ) ^ (64 * (h + 1)) * S i)))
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
    let sCoord := fun (x : X) (k : Σ b : B, C b) ↦
      let i := k.1.1
      let p := k.1.2
      if ∃ j, tail x i j = 0 then 0 else
        -(β i) * c x i * (Real.sqrt n.val * a i p) *
          ∏ r, (NormedSpace.normalize (tail x i r.2.1)) (k.2 r)
    let shift := fun x : X ↦ (WithLp.toLp 2 (sCoord x) : Ω)
    let w := fun (x : X) (ξ : Ω) ↦ Real.exp (-(∑ i : L, β i * H x ξ i))
    let m := fun x : X ↦ ∫ ξ, w x ξ ∂μ
    let γ : Measure X := Measure.pi fun _ : L ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let M := ∫ x, m x ∂γ
    let Q := (μ.prod γ).withDensity (fun z ↦ ENNReal.ofReal (w z.2 z.1 / M))
    let posLaw := Q.map Prod.snd
    let translate := fun z : Ω × X ↦ (z.1 + shift z.2, z.2)
    let center := fun z : Ω × X ↦ (z.1 - shift z.2, z.2)
    Q = (μ.prod posLaw).map translate ∧ Q.map center = μ.prod posLaw :=
  referenceJoint_eq_map_shift_and_map_center

#print axioms referenceJoint_eq_map_shift_and_map_center
