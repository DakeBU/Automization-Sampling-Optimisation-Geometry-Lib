import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualUpdateComponents

open MeasureTheory ProbabilityTheory
open scoped NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualUpdateComponents

/-- For a centered observable fixed by the conditional projection, the actual
operator reduces to reflection. This checks vanishing of the residual on the
macroscopic subspace, rather than only testing the zero observable. -/
example {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η ρ : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2))
      (μ.prod (stdGaussian E))
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    ∃ C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J,
      C (Lp.const 2 J (1 : ℝ)) = Lp.const 2 J (1 : ℝ) ∧
      ∀ f : Lp ℝ 2 J, (∫ z, f z ∂J) = 0 → projY f = f →
        (C f : E × E → ℝ) =ᵐ[J] fun z => f (z.1, (2 : ℝ) • z.1 - z.2) := by
  classical
  intro μ J projY
  obtain ⟨_, hJ, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _,
    _, _, A, _, _, _, _, _, U, hU, _, _, _, C, _, _, _, hCone, _,
    e, he, oneY, honeY, A0, Γ0, hA0, hPos, hSquare, W, hIso, hW, R0, hR0, hComponents⟩ :=
    actual_update_components hα hαβ hV hH hη hβη ρ hρpos hρlt
  refine ⟨C, hCone, ?_⟩
  intro f hf hPf
  have hQf : (1 - projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J) f = 0 := by
    change f - projY f = 0
    rw [hPf, sub_self]
  have hRf : R0 f = 0 := Subtype.ext ((hR0 f).trans hQf)
  let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
  let D := Q ∘L A ∘L Q
  have hDiff : C f - U (projY f - Q f) =
      U (↑(ρ • R0 f + (1 - ρ) • (R0 f + R0 (D (R0 f)))) : Lp ℝ 2 J) :=
    (hComponents f hf).2.1
  have hQf' : Q f = 0 := hQf
  have hEq : C f = U f := by
    apply sub_eq_zero.mp
    rw [hPf, hQf', hRf] at hDiff
    simpa only [sub_zero, Submodule.coe_zero, smul_zero, map_zero, zero_add] using hDiff
  rw [hEq]
  exact hU f

#print axioms actual_update_components
