import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceShell

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.AngularDegree
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceShell

/- Test the entire pinned law, shell, denominator and conclusion without
supplying any side condition on n, h or β. -/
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
    let refLoc := Q.map Prod.snd
    let R : Set X := {x | ∀ j : L, ‖x j‖ / Real.sqrt n.val ∈ Set.Icc (3 / 4 : ℝ) (9 / 10)}
    0 < γ.real R ∧
      refLoc.real Rᶜ ≤ γ.real Rᶜ / γ.real R ∧
      refLoc.real Rᶜ ≤ 2 * ((h : ℝ) + 1) * Real.exp (-(n.val : ℝ) / 150) :=
  referenceLocation_measureReal_compl_shell_le

#print axioms referenceLocation_measureReal_compl_shell_le
