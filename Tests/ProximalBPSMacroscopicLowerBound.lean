import AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicLowerBound

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped RealInnerProductSpace ContDiff NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicLowerBound

#print axioms actual_macroscopic_lower_bound

namespace ProximalBPSMacroscopicLowerBoundTest
noncomputable section

/-- The operator and the gradient constructed for (B.13) satisfy the two characterizations,
which are part of the statement, so both conclusions hold for them and the theorem is not
vacuous. -/
private theorem nonvacuous
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∃ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
        inner ℝ u (u - T u) ≤ 2 * η * ‖v‖ ^ 2) ∧
      ∀ u : Lp ℝ 2 ν, -(1 / 2) * ‖u‖ ^ 2 ≤ inner ℝ u (T u) := by
  intro μ J ν S
  obtain ⟨-, G, hdense, -, -, hG, T, K, hTK⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hβη
  have hT := fun u => (hTK u).2.2.1
  obtain ⟨h1, h2⟩ := actual_macroscopic_lower_bound hα hαβ hV hH hη hβη T hT
  exact ⟨T, G, hT, hG, hdense, h1 G hG, h2⟩

/-- The use the source makes of the lower bound before (C.22): together with symmetry and
contraction it gives `(I - U)² ≤ 3 (I - U²)` on all of `L²(π_η^Y)`, with no centring. -/
private theorem before_C22
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∃ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧ IsSelfAdjoint T ∧
      ∀ u : Lp ℝ 2 ν, ‖u - T u‖ ^ 2 ≤ 3 * (‖u‖ ^ 2 - ‖T u‖ ^ 2) := by
  intro μ J ν S
  obtain ⟨-, -, -, S₀, -, hSd, -, -, -, U, -, -, -, M, -, T, hsa, hT, -⟩ :=
    CenteredDefectOperator.actual_centered_selfadjoint_defect hα hαβ hV hH hη hβη
  have hTS : ∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y := fun u => by
    have h := (hT u).2.2.2.1
    simp only [hSd] at h
    exact h
  have low := (actual_macroscopic_lower_bound hα hαβ hV hH hη hβη T hTS).2
  have sym := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hsa
  refine ⟨T, hTS, hsa, fun u => ?_⟩
  set a := T u with ha
  set b := T a with hb
  have hub : inner ℝ u b = inner ℝ a a := (sym u a).symm
  have hau : inner ℝ a u = inner ℝ u a := real_inner_comm _ _
  -- the contraction on `w = a + u / 2`, whose image is `b + a / 2`
  have c : inner ℝ (a + (1 / 2 : ℝ) • u) (T (a + (1 / 2 : ℝ) • u)) ≤
      inner ℝ (a + (1 / 2 : ℝ) • u) (a + (1 / 2 : ℝ) • u) := by
    rw [real_inner_self_eq_norm_sq, sq]
    exact (real_inner_le_norm _ _).trans
      (mul_le_mul_of_nonneg_left (hT _).2.2.1 (norm_nonneg _))
  rw [map_add, map_smul, ← ha, ← hb] at c
  -- the lower bound on `z = u - a`, whose image is `a - b`
  have l := low (u - a)
  rw [map_sub, ← ha, ← hb, ← real_inner_self_eq_norm_sq] at l
  simp only [inner_add_left, inner_add_right, inner_sub_left, inner_sub_right,
    real_inner_smul_left, real_inner_smul_right, hub, hau] at c l
  rw [← real_inner_self_eq_norm_sq, ← real_inner_self_eq_norm_sq, ← real_inner_self_eq_norm_sq]
  simp only [inner_sub_left, inner_sub_right, hau]
  linarith

private abbrev V := fun x : ℝ => x ^ 2 / 2
private theorem c2 : ContDiff ℝ 2 V := by fun_prop
private theorem hessian (z t : ℝ) :
    (1 : ℝ) * ‖t‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) z t t ∧
      fderiv ℝ (fderiv ℝ V) z t t ≤ (1 : ℝ) * ‖t‖ ^ 2 := by
  let I := ContinuousLinearMap.id ℝ ℝ
  have fd : fderiv ℝ V = fun z : ℝ => z • I := by
    funext z
    ext
    rw [fderiv_eq_deriv_mul, show deriv V z = z by simp]
    rfl
  have dD : HasDerivAt (fun z : ℝ => z • I) I z := by
    simpa using (hasDerivAt_id z).smul_const I
  rw [fd, fderiv_eq_smul_deriv, dD.deriv]
  simp [I, Real.norm_eq_abs, sq]

/-- The standard Gaussian target at the endpoint βη = 1 satisfies the standing assumptions.
Both conclusions hold for the operator and the gradient constructed for it. -/
example :
    let μ := (volume : Measure ℝ).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian ℝ)).map (fun p : ℝ × ℝ => (p.1, p.1 + Real.sqrt 1 • p.2))
    let ν := J.snd
    let S := fun y : ℝ => (volume : Measure ℝ).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * 1))
    ∃ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp ℝ 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : ℝ → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : ℝ → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.closure.graph →
        inner ℝ u (u - T u) ≤ 2 * 1 * ‖v‖ ^ 2) ∧
      ∀ u : Lp ℝ 2 ν, -(1 / 2) * ‖u‖ ^ 2 ≤ inner ℝ u (T u) :=
  nonvacuous (E := ℝ) (V := V) (α := 1) (β := 1) (η := 1) (by norm_num) le_rfl c2 hessian
    one_pos (by norm_num)

/-- At the same endpoint, the inequality used before (C.22). -/
example :
    let μ := (volume : Measure ℝ).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian ℝ)).map (fun p : ℝ × ℝ => (p.1, p.1 + Real.sqrt 1 • p.2))
    let ν := J.snd
    let S := fun y : ℝ => (volume : Measure ℝ).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * 1))
    ∃ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : ℝ → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧ IsSelfAdjoint T ∧
      ∀ u : Lp ℝ 2 ν, ‖u - T u‖ ^ 2 ≤ 3 * (‖u‖ ^ 2 - ‖T u‖ ^ 2) :=
  before_C22 (E := ℝ) (V := V) (α := 1) (β := 1) (η := 1) (by norm_num) le_rfl c2 hessian
    one_pos (by norm_num)

end
end ProximalBPSMacroscopicLowerBoundTest
