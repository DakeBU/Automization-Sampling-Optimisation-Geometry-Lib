import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock

#print axioms actual_microscopic_block

/-- Extract the actual one-step integral together with its microscopic action.
For a conditionally centered input the state-dependent half-turn stays microscopic,
and reflection preserves the norm of the weighted half-turn output. -/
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
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (C (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z) ∧
      (A ∘L projY = projY ∧ projY ∘L A = projY) ∧
      ∀ f : Lp ℝ 2 J, projY f = 0 →
        projY (A f) = 0 ∧ C f = (1 - ρ) • U (A f) ∧ ‖C f‖ ≤ (1 - ρ) * ‖f‖ := by
  intro μ J projY
  obtain ⟨_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, K, _, _, _,
    _, _, _, _, A, _, _, _, _, _, U, _, _, _, _, C, _, hC, _, _, _, _, _,
    hAP, hPA, _, _, hblock, hmic, _⟩ :=
    actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  refine ⟨K, A, U, C, fun f hf => (hC f hf).2, ⟨hAP, hPA⟩, ?_⟩
  intro f hf
  obtain ⟨hclosed, hDf, _, hbound⟩ := hmic f hf
  refine ⟨hclosed, ?_, hbound⟩
  rw [hblock, ContinuousLinearMap.comp_apply, add_apply, hf, zero_add,
    smul_apply, hDf, map_smul]
  rfl
