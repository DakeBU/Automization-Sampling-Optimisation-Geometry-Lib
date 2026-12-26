import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineApproximation

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped RealInnerProductSpace ContDiff NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineApproximation

#print axioms actual_conditional_affine_approximation

namespace ProximalBPSConditionalAffineApproximationTest
noncomputable section

/-- The gradient constructed for (B.13) satisfies the characterization, which is part of the
statement, so the estimate holds for it and the theorem is not vacuous. -/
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
    let Λ := J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2))
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∃ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
      (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
        let a := fun y : E => ∫ x, v x ∂S y
        let m := fun y : E => ∫ x, x ∂S y
        let e := fun p : E × E =>
          u p.2 - (∫ x, u x ∂S p.1) - inner ℝ (a p.1) (p.2 - m p.1)
        ∫ p, e p ^ 2 ∂Λ ≤ 4 * η * (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν) := by
  intro μ J ν Λ S
  obtain ⟨-, G, hdense, -, -, hG, -⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hβη
  refine ⟨G, hG, hdense, fun u v huv => ?_⟩
  exact (actual_conditional_affine_approximation hα hαβ hV hH hη hβη G hG u v huv).2.2.2.2.2.2.2

/-- The conditional mean of the gradient is a contraction in `L²`: this is `0 ≤ 𝓡` in
(C.16), obtained from the identity of the theorem. -/
private theorem conditional_mean_contraction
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
    ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
      (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
      ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
        ∫ y, ‖∫ x, v x ∂S y‖ ^ 2 ∂ν ≤ ‖v‖ ^ 2 := by
  intro μ J ν S G hG u v huv
  obtain ⟨-, -, -, -, -, -, h16, -⟩ :=
    actual_conditional_affine_approximation hα hαβ hV hH hη hβη G hG u v huv
  have h0 : 0 ≤ ∫ p, ‖v p.2 - ∫ x, v x ∂S p.1‖ ^ 2
      ∂J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2)) :=
    integral_nonneg fun p => sq_nonneg _
  rw [h16] at h0
  linarith

/-- (C.15) in the form displayed in the proof: a reflection and an embedding with the two
almost-everywhere formulas exist, and for them the block `P^⊥ U P` applied to `u` is
`u(Y₋) - E[u(Y₋) | Y₊]`, which is square integrable under the joint law. -/
private theorem block_formula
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
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E))
        2 J).subtypeL ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∃ (U : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J) (M : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 J),
      (∀ g : Lp ℝ 2 J, (U g : E × E → ℝ) =ᵐ[J] fun p => g (p.1, (2 : ℝ) • p.1 - p.2)) ∧
      (∀ f : Lp ℝ 2 ν, (M f : E × E → ℝ) =ᵐ[J] fun p => f p.2) ∧
      ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
            u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
        ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
          ((U (M u) - P (U (M u)) : Lp ℝ 2 J) : E × E → ℝ) =ᵐ[J]
              (fun p => u ((2 : ℝ) • p.1 - p.2) - ∫ x, u x ∂S p.2) ∧
            MemLp (fun p : E × E => u ((2 : ℝ) • p.1 - p.2) - ∫ x, u x ∂S p.2) 2 J := by
  intro μ J ν P S
  obtain ⟨-, -, -, -, -, -, -, -, -, U, hU, -, -, M, hM, -⟩ :=
    CenteredDefectOperator.actual_centered_selfadjoint_defect hα hαβ hV hH hη hβη
  refine ⟨U.toContinuousLinearMap, M.toContinuousLinearMap, hU, hM, fun G hG u v huv => ?_⟩
  obtain ⟨-, -, -, h15, -⟩ :=
    actual_conditional_affine_approximation hα hαβ hV hH hη hβη G hG u v huv
  have h := h15 U.toContinuousLinearMap hU M.toContinuousLinearMap hM
  have key : ((U.toContinuousLinearMap (M.toContinuousLinearMap u) -
      P (U.toContinuousLinearMap (M.toContinuousLinearMap u)) : Lp ℝ 2 J) : E × E → ℝ) =ᵐ[J]
      fun p => u ((2 : ℝ) • p.1 - p.2) - ∫ x, u x ∂S p.2 := by
    filter_upwards [h] with p hp
    rw [hp]
    ring
  exact ⟨key, (memLp_congr_ae key).1 (Lp.memLp _)⟩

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

/-- The standard Gaussian target satisfies the standing assumptions for every scale
`η ∈ (0, 1]`, the endpoint `βη = 1` included, and the estimate holds for the gradient
constructed for it. -/
example (η : ℝ) (hη : 0 < η) (hη1 : η ≤ 1) :
    let μ := (volume : Measure ℝ).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian ℝ)).map (fun p : ℝ × ℝ => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let Λ := J.map (fun p : ℝ × ℝ => (p.2, (2 : ℝ) • p.1 - p.2))
    let S := fun y : ℝ => (volume : Measure ℝ).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∃ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp ℝ 2 ν,
      (∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : ℝ → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      ∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.closure.graph →
        let a := fun y : ℝ => ∫ x, v x ∂S y
        let m := fun y : ℝ => ∫ x, x ∂S y
        let e := fun p : ℝ × ℝ =>
          u p.2 - (∫ x, u x ∂S p.1) - inner ℝ (a p.1) (p.2 - m p.1)
        ∫ p, e p ^ 2 ∂Λ ≤ 4 * η * (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν) :=
  nonvacuous (E := ℝ) (V := V) (α := 1) (β := 1) (η := η) (by norm_num) le_rfl c2 hessian
    hη (by simpa using hη1)

end
end ProximalBPSConditionalAffineApproximationTest
