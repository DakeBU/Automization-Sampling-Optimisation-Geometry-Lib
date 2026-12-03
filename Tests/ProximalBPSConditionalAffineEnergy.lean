import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineEnergy

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped RealInnerProductSpace ContDiff NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineEnergy

#print axioms actual_conditional_affine_energy

namespace ProximalBPSConditionalAffineEnergyTest
noncomputable section

/-- The operator and the gradient constructed for (B.13) satisfy the two characterizations,
and for every `u` in the closed-gradient domain the function `(I - U) u` has a gradient there.
So the hypotheses of the estimate can be met, and it holds for these objects. -/
private theorem nonvacuous
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1 / 64) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let q := fun y : E => ((volume : Measure E).tilted
      (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map (fun x => (Real.sqrt η)⁻¹ • (x - y))
    ∃ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
        ∃ d : Lp E 2 ν, (u - T u, d) ∈ G.closure.graph ∧
          (‖v‖ ^ 2 - ∫ y, ‖∫ x, v x ∂S y‖ ^ 2 ∂ν) +
            ∫ y, (‖∫ x, v x ∂S y‖ ^ 2 -
              covarianceBilin (q y) (∫ x, v x ∂S y) (∫ x, v x ∂S y)) ∂ν ≤ 3 * ‖d‖ * ‖v‖ := by
  intro μ J ν S q
  have hβη1 : (β : ℝ) * η ≤ 1 := hβη.trans (by norm_num)
  obtain ⟨-, G, hdense, -, -, hG, T, K, hTK⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hβη1
  have hT := fun u => (hTK u).2.2.1
  refine ⟨T, G, hT, hG, hdense, fun u v huv => ?_⟩
  obtain ⟨w, hw, -⟩ :=
    MacroscopicDerivativeFormula.actual_macroscopic_derivative_formula
      hα hαβ hV hH hη hβη1 T hT G hG u v huv
  have hd : (u - T u, v - w) ∈ G.closure.graph := G.closure.graph.sub_mem huv hw
  exact ⟨v - w, hd,
    (actual_conditional_affine_energy hα hαβ hV hH hη hβη T hT G hG u v (v - w) huv hd).2.2⟩

/-- The form in which the proof of Proposition C.5 uses the estimate: each of the two
nonnegative terms on the left of (C.18) is bounded by the right side. -/
private theorem each_term
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1 / 64) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let Λ := J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2))
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let q := fun y : E => ((volume : Measure E).tilted
      (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map (fun x => (Real.sqrt η)⁻¹ • (x - y))
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
            u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
        ∀ (u : Lp ℝ 2 ν) (v d : Lp E 2 ν), (u, v) ∈ G.closure.graph →
          (u - T u, d) ∈ G.closure.graph →
          let a := fun y : E => ∫ x, v x ∂S y
          let e := fun p : E × E =>
            u p.2 - (∫ x, u x ∂S p.1) - inner ℝ (a p.1) (p.2 - ∫ x, x ∂S p.1)
          ∫ y, (‖a y‖ ^ 2 - covarianceBilin (q y) (a y) (a y)) ∂ν ≤ 3 * ‖d‖ * ‖v‖ ∧
            ∫ p, e p ^ 2 ∂Λ ≤ 12 * η * ‖d‖ * ‖v‖ := by
  intro μ J ν Λ S q T hT G hG u v d huv hd a e
  have hβη1 : (β : ℝ) * η ≤ 1 := hβη.trans (by norm_num)
  obtain ⟨h0, -, h⟩ :=
    actual_conditional_affine_energy hα hαβ hV hH hη hβη T hT G hG u v d huv hd
  obtain ⟨-, -, -, -, -, -, C16, C17⟩ :=
    ConditionalAffineApproximation.actual_conditional_affine_approximation
      hα hαβ hV hH hη hβη1 G hG u v huv
  have R0 : 0 ≤ ‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν := by
    rw [← C16]
    exact integral_nonneg fun p => sq_nonneg _
  have D0 : 0 ≤ ∫ y, (‖a y‖ ^ 2 - covarianceBilin (q y) (a y) (a y)) ∂ν :=
    integral_nonneg h0
  have h' : (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν) +
      ∫ y, (‖a y‖ ^ 2 - covarianceBilin (q y) (a y) (a y)) ∂ν ≤ 3 * ‖d‖ * ‖v‖ := h
  have C17' : ∫ p, e p ^ 2 ∂Λ ≤ 4 * η * (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν) := C17
  refine ⟨by linarith, C17'.trans ?_⟩
  have hR : ‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν ≤ 3 * ‖d‖ * ‖v‖ := by linarith
  have := mul_le_mul_of_nonneg_left hR (by positivity : (0 : ℝ) ≤ 4 * η)
  linarith

/-- Both parts of the lemma in one statement. For every scale with `βη ≤ 1`: the conditional
mean of the gradient, the affine part and the error are square integrable, the block
`P^⊥ U P` applied to `u` is represented by the sum of the affine part and the error, which is
(C.15), the error has conditional mean zero, and (C.16) and (C.17) hold. The function
`(I - U) u` has a gradient `d` in the closed-gradient domain, by the formula of Lemma C.1.
If moreover `βη ≤ 1/64`, then for this `d` the function `a_yᵀ (I - Σ_y) a_y` is nonnegative
and integrable and the energy estimate (C.18) holds with the constant 3. -/
theorem conditional_affine_approximation_and_energy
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
    let Λ := J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2))
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let q := fun y : E => ((volume : Measure E).tilted
      (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map (fun x => (Real.sqrt η)⁻¹ • (x - y))
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
            u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
        ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
          let a := fun y : E => ∫ x, v x ∂S y
          let m := fun y : E => ∫ x, x ∂S y
          let ℓ := fun p : E × E => inner ℝ (a p.1) (p.2 - m p.1)
          let e := fun p : E × E => u p.2 - (∫ x, u x ∂S p.1) - ℓ p
          let D := fun y : E => ‖a y‖ ^ 2 - covarianceBilin (q y) (a y) (a y)
          (MemLp a 2 ν ∧ MemLp ℓ 2 Λ ∧ MemLp e 2 Λ ∧
            (∀ U : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J,
              (∀ g : Lp ℝ 2 J,
                (U g : E × E → ℝ) =ᵐ[J] fun p => g (p.1, (2 : ℝ) • p.1 - p.2)) →
              ∀ M : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 J,
                (∀ f : Lp ℝ 2 ν, (M f : E × E → ℝ) =ᵐ[J] fun p => f p.2) →
                ((U (M u) - P (U (M u)) : Lp ℝ 2 J) : E × E → ℝ) =ᵐ[J]
                  fun p => ℓ (p.2, (2 : ℝ) • p.1 - p.2) + e (p.2, (2 : ℝ) • p.1 - p.2)) ∧
            (∀ᵐ y ∂ν, Integrable (fun x => e (y, x)) (S y) ∧ ∫ x, e (y, x) ∂S y = 0) ∧
            MemLp (fun p : E × E => v p.2 - a p.1) 2 Λ ∧
            ∫ p, ‖v p.2 - a p.1‖ ^ 2 ∂Λ = ‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν ∧
            ∫ p, e p ^ 2 ∂Λ ≤ 4 * η * (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν)) ∧
          (∃ d : Lp E 2 ν, (u - T u, d) ∈ G.closure.graph) ∧
          ((β : ℝ) * η ≤ 1 / 64 →
            ∀ d : Lp E 2 ν, (u - T u, d) ∈ G.closure.graph →
              (∀ y, 0 ≤ D y) ∧ Integrable D ν ∧
                (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν) + ∫ y, D y ∂ν ≤ 3 * ‖d‖ * ‖v‖) := by
  intro μ J ν P Λ S q T hT G hG u v huv a m ℓ e D
  obtain ⟨w, hw, -⟩ :=
    MacroscopicDerivativeFormula.actual_macroscopic_derivative_formula
      hα hαβ hV hH hη hβη T hT G hG u v huv
  exact ⟨ConditionalAffineApproximation.actual_conditional_affine_approximation
      hα hαβ hV hH hη hβη G hG u v huv,
    ⟨v - w, G.closure.graph.sub_mem huv hw⟩,
    fun h d hd => actual_conditional_affine_energy hα hαβ hV hH hη h T hT G hG u v d huv hd⟩

#print axioms conditional_affine_approximation_and_energy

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
`η ∈ (0, 1/64]`, the endpoint `βη = 1/64` included, and the estimate holds for the operator and
the gradient constructed for it. -/
example (η : ℝ) (hη : 0 < η) (hη1 : η ≤ 1 / 64) :
    let μ := (volume : Measure ℝ).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian ℝ)).map (fun p : ℝ × ℝ => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : ℝ => (volume : Measure ℝ).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let q := fun y : ℝ => ((volume : Measure ℝ).tilted
      (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map (fun x => (Real.sqrt η)⁻¹ • (x - y))
    ∃ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp ℝ 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : ℝ → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      (∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : ℝ → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      ∀ (u : Lp ℝ 2 ν) (v : Lp ℝ 2 ν), (u, v) ∈ G.closure.graph →
        ∃ d : Lp ℝ 2 ν, (u - T u, d) ∈ G.closure.graph ∧
          (‖v‖ ^ 2 - ∫ y, ‖∫ x, v x ∂S y‖ ^ 2 ∂ν) +
            ∫ y, (‖∫ x, v x ∂S y‖ ^ 2 -
              covarianceBilin (q y) (∫ x, v x ∂S y) (∫ x, v x ∂S y)) ∂ν ≤ 3 * ‖d‖ * ‖v‖ :=
  nonvacuous (E := ℝ) (V := V) (α := 1) (β := 1) (η := η) (by norm_num) le_rfl c2 hessian
    hη (by simpa using hη1)

end
end ProximalBPSConditionalAffineEnergyTest
