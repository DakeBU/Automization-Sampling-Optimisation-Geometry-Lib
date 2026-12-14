import AutoSamplingTheory.ExampleCases.ProximalBPS.ComplementaryPolar

open MeasureTheory ProbabilityTheory InnerProductSpace
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal RealInnerProductSpace ContDiff
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound

#print axioms ComplementaryPolar.actual_complementary_polar_estimate

namespace ProximalBPSComplementaryPolarTest
noncomputable section

set_option maxHeartbeats 1400000 in
set_option maxRecDepth 12000 in
/-- A nonzero complementary input has a positive defect norm, so division in the
operator comparison is legitimate and its residual-to-defect ratio is at most four. -/
theorem relative_residual
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64)
    (ρ : ℝ) (hρ : 0 < ρ) (hρ' : ρ < 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let ops := halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ'
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - P
    let D := Q ∘L ops.1 ∘L Q
    let M := Lp.compMeasurePreservingₗᵢ ℝ Prod.snd (show MeasurePreserving _ J ν from ⟨measurable_snd, rfl⟩)
    let mY := MeasurableSpace.comap (Prod.snd : E × E → E) (inferInstance : MeasurableSpace E)
    letI : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    letI : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
    let HP := lpMeas ℝ ℝ mY 2 J
    ∃ (e : Lp ℝ 2 ν ≃ₗᵢ[ℝ] HP) (T Γ K : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν),
      (∀ u : Lp ℝ 2 ν, (e u : Lp ℝ 2 J) = M u) ∧
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      Γ.IsPositive ∧ Γ * Γ = 1 - T * T ∧
      let A := T - (1 / 2 : ℝ) • (1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
      K.IsPositive ∧ K * K = A * A ∧
      ∃ qP : HP, (∀ f : HP, inner ℝ qP f = ∫ y, (e.symm f) y ∂ν) ∧
        let HP0 := (innerSL ℝ qP).ker
        let ΓP := e.conjStarAlgEquiv Γ
        ∃ (R Inv : HP0 →L[ℝ] HP0),
          (∀ v : HP0, (R v : HP) = ΓP (v : HP)) ∧ Inv * R = 1 ∧ R * Inv = 1 ∧
          let Z := fun v : HP0 => Q (ops.2 ((Inv v : HP) : Lp ℝ 2 J))
          (∀ v : HP0, ‖Z v‖ = ‖v‖) ∧
          ∀ v : HP0, e.symm (v : HP) ∈ (K - A).kerᗮ →
            v ≠ 0 → 0 < ‖R v‖ ∧ ‖Z v + D (Z v)‖ / ‖R v‖ ≤ (4 : ℝ)
 := by
  intro μ J ν S ops P Q D M mY HP
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  let : NormedAddCommGroup HP := HP.normedAddCommGroup
  let : InnerProductSpace ℝ HP := HP.innerProductSpace
  obtain ⟨e, T, Γ, K, he, ht, hg, hs, hk, hks, q, hq, R, Inv, hr, hl, hi, hiso, estimate⟩ :=
    ComplementaryPolar.actual_complementary_polar_estimate hα hαβ hV hH hη hsmall ρ hρ hρ'
  refine ⟨e, T, Γ, K, he, ht, hg, hs, ?_⟩
  intro A
  refine ⟨hk, hks, q, hq, ?_⟩
  intro HP0 ΓP
  let : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  let : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  change HP0 →L[ℝ] HP0 at R Inv
  refine ⟨R, Inv, hr, hl, hi, ?_⟩
  intro Z
  refine ⟨hiso, ?_⟩
  intro v hv hn
  obtain ⟨-, residual, defect⟩ := estimate v hv
  have positive : 0 < ‖R v‖ := by linarith [norm_pos_iff.mpr hn]
  exact ⟨positive, (div_le_iff₀ positive).mpr (residual.trans defect)⟩

end
end ProximalBPSComplementaryPolarTest

#print axioms ProximalBPSComplementaryPolarTest.relative_residual
