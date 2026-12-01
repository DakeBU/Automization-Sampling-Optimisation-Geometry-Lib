import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepDensity

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepDensity

#print axioms actual_one_step_density

/-- Read the forward law from the same reflected mixture row and reversed
adjoint product. The input law is arbitrary on the square-integrable density domain. -/
example
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod (stdGaussian E))
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let q := fun y : E => (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    ∃ (H : Kernel (E × E) E) (K : Kernel (E × E) (E × E)) (A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J)
      (U : Lp ℝ 2 J →ₗᵢ[ℝ] Lp ℝ 2 J),
      (∀ z : E × E, K z =
        (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
          ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
          (Measure.dirac ((2 : ℝ) • z.1 - z.2))) ∧
      ∀ ν : Measure (E × E), IsProbabilityMeasure ν → ν ≪ J →
        ∀ hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J,
        let g := (ρ • projY + (1 - ρ) • A) (U (hd.toLp (fun z => (ν.rnDeriv J z).toReal)))
        (∀ᵐ z ∂J, 0 ≤ g z) ∧ (∫ z, g z ∂J) = 1 ∧
          K ∘ₘ ν = J.withDensity (fun z => ENNReal.ofReal (g z)) ∧
          (fun z => ((K ∘ₘ ν).rnDeriv J z).toReal) =ᵐ[J] g := by
  intro μ J projY q
  obtain ⟨_, _, _, _, _, _, _, _, _, _, H, _, _, _, _, _, _, K, _, _, hKlaw,
    _, _, _, _, A, _, _, _, _, _, U, _, _, _, _, C, _, _, _, _, _, hadj, _, hdens⟩ :=
    actual_one_step_density hα hαβ hV hH hη hβη ρ hρpos hρlt
  refine ⟨H, K, A, U, hKlaw, ?_⟩
  intro ν hν hac hd
  have h := hdens ν hν hac hd
  rw [hadj] at h
  exact h
