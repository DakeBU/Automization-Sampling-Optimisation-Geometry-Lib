import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepObservable

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepObservable

#print axioms actual_one_step_observable

/-- Read the noncommutative order in both formulas, together with the observable
integral for the same K. This extraction assumes only the paper's inputs. -/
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
    ∃ (K : Kernel (E × E) (E × E)) (A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J)
      (U : Lp ℝ 2 J →ₗᵢ[ℝ] Lp ℝ 2 J) (C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J),
      K.Invariant J ∧ IsSelfAdjoint A ∧
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (C (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z) ∧
      C = U.toContinuousLinearMap ∘L (ρ • projY + (1 - ρ) • A) ∧
      C.adjoint = (ρ • projY + (1 - ρ) • A) ∘L U.toContinuousLinearMap := by
  intro μ J projY
  obtain ⟨_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, K, _, hKi, _,
    _, _, _, _, A, hs, _, _, _, _, U, _, _, _, _, C, _, hc, _, _, hob, hadj⟩ :=
    actual_one_step_observable hα hαβ hV hH hη hβη ρ hρpos hρlt
  exact ⟨K, A, U, C, hKi, hs, fun f hf => (hc f hf).2, hob, hadj⟩
