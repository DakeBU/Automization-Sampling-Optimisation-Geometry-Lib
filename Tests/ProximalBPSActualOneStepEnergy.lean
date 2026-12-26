import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepEnergy

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepEnergy

#print axioms actual_one_step_energy

/-- The same observable integral loses no ordinary squared norm on a purely
macroscopic input. On every input, its loss controls the microscopic component. -/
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
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
    ∃ (K : Kernel (E × E) (E × E)) (C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J),
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (C (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z) ∧
      (∀ f : Lp ℝ 2 J, projY f = f → ‖C f‖ ^ 2 = ‖f‖ ^ 2) ∧
      ∀ f : Lp ℝ 2 J, ‖C f‖ ^ 2 - ‖f‖ ^ 2 ≤ -ρ * ‖Q f‖ ^ 2 := by
  intro μ J projY Q
  obtain ⟨H, K, A, C, _, _, _, _, _, _, hC, he⟩ :=
    actual_one_step_energy hα hαβ hV hH hη hβη ρ hρpos hρlt
  refine ⟨K, C, hC, ?_, fun f => (he f).2.1.trans (he f).2.2⟩
  intro f hf
  have hQf : Q f = 0 := by change f - projY f = 0; rw [hf, sub_self]
  have h := (he f).1
  change ‖C f‖ ^ 2 - ‖f‖ ^ 2 = (1 - ρ) ^ 2 * ‖(Q ∘L A ∘L Q) (Q f)‖ ^ 2 - ‖Q f‖ ^ 2 at h
  simpa [hQf, sub_eq_zero] using h
