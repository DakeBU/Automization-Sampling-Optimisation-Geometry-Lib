import AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicDerivativeFormula

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped RealInnerProductSpace ContDiff NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicDerivativeFormula

#print axioms actual_macroscopic_derivative_formula

namespace ProximalBPSMacroscopicDerivativeFormulaTest
noncomputable section

/-- The operator and the gradient constructed for (B.13) satisfy the two characterizations,
which are part of the statement, so the formula holds for them and the theorem is not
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
    let g := fun y x : E => gradient V ((1 / 2 : ℝ) • (y + x))
    ∃ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
        ∃ w : Lp E 2 ν, (T u, w) ∈ G.closure.graph ∧
          ∀ᵐ y ∂ν, w y = (∫ x, v x ∂S y) -
            ((∫ x, u x • g y x ∂S y) - (∫ x, u x ∂S y) • ∫ x, g y x ∂S y) := by
  intro μ J ν S g
  obtain ⟨-, G, hdense, -, -, hG, T, K, hTK⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hβη
  have hT := fun u => (hTK u).2.2.1
  refine ⟨T, G, hT, hG, hdense, fun u v huv => ?_⟩
  obtain ⟨w, hw, hf⟩ :=
    actual_macroscopic_derivative_formula hα hαβ hV hH hη hβη T hT G hG u v huv
  exact ⟨w, hw, hf.mono fun y hy => hy.2.2.2.2⟩

/-- The form in which the source uses the formula to obtain (C.19): the gradient of
`(I - U) w` is `∇w - E[∇w | ·] + Cov(w, ∇V(X) | ·)`. -/
private theorem before_C19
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
    let g := fun y x : E => gradient V ((1 / 2 : ℝ) • (y + x))
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
            u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
        ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
          ∃ w : Lp E 2 ν, (u - T u, w) ∈ G.closure.graph ∧
            ∀ᵐ y ∂ν, w y = v y - (∫ x, v x ∂S y) +
              ((∫ x, u x • g y x ∂S y) - (∫ x, u x ∂S y) • ∫ x, g y x ∂S y) := by
  intro μ J ν S g T hT G hG u v huv
  obtain ⟨w, hw, hf⟩ :=
    actual_macroscopic_derivative_formula hα hαβ hV hH hη hβη T hT G hG u v huv
  refine ⟨v - w, G.closure.graph.sub_mem huv hw, ?_⟩
  filter_upwards [hf, Lp.coeFn_sub v w] with y hy hsub
  rw [hsub, Pi.sub_apply, hy.2.2.2.2]
  abel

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
`η ∈ (0, 1]`, the endpoint `βη = 1` included, and the formula holds for the operator and the
gradient constructed for it. At the endpoint both sides of the formula vanish; for `η < 1`
they do not in general. -/
example (η : ℝ) (hη : 0 < η) (hη1 : η ≤ 1) :
    let μ := (volume : Measure ℝ).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian ℝ)).map (fun p : ℝ × ℝ => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : ℝ => (volume : Measure ℝ).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let g := fun y x : ℝ => gradient V ((1 / 2 : ℝ) • (y + x))
    ∃ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp ℝ 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : ℝ → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : ℝ → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      ∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.closure.graph →
        ∃ w : Lp ℝ 2 ν, (T u, w) ∈ G.closure.graph ∧
          ∀ᵐ y ∂ν, w y = (∫ x, v x ∂S y) -
            ((∫ x, u x • g y x ∂S y) - (∫ x, u x ∂S y) • ∫ x, g y x ∂S y) :=
  nonvacuous (E := ℝ) (V := V) (α := 1) (β := 1) (η := η) (by norm_num) le_rfl c2 hessian
    hη (by simpa using hη1)

end
end ProximalBPSMacroscopicDerivativeFormulaTest
