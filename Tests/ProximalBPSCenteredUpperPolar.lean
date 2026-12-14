import AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredUpperPolar

open MeasureTheory ProbabilityTheory InnerProductSpace
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal RealInnerProductSpace ContDiff
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound

#print axioms CenteredUpperPolar.actual_centered_upper_polar_estimate

namespace ProximalBPSCenteredUpperPolarTest
noncomputable section

set_option maxHeartbeats 1400000 in
set_option maxRecDepth 12000 in
/-- On an upper-range eigenvector, the centered physical estimate has exactly quadratic
spectral scaling, as required for the comparison across spectral scales in B.2. -/
theorem upper_defect_eigenvector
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
          ∀ v : HP0, e.symm (v : HP) ∈ (K - A).ker →
            ∀ ev : ℝ, R v = ev • v →
              ‖Z v + D (Z v)‖ ^ (2 : ℕ) ≤ (64 : ℝ) * ev ^ (2 : ℕ) * ‖v‖ ^ (2 : ℕ) := by
  intro μ J ν S ops P Q D M mY HP
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  let : NormedAddCommGroup HP := HP.normedAddCommGroup
  let : InnerProductSpace ℝ HP := HP.innerProductSpace
  obtain ⟨e, T, Γ, K, he, ht, hg, hs, hk, hks, q, hq, R, Inv, hr, hl, hi, hiso, estimate⟩ :=
    CenteredUpperPolar.actual_centered_upper_polar_estimate hα hαβ hV hH hη hsmall ρ hρ hρ'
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
  intro v hv ev eigen
  have square : R (R v) = (ev * ev) • v := calc
    R (R v) = R (ev • v) := congrArg R eigen
    _ = ev • R v := R.map_smul ev v
    _ = ev • (ev • v) := congrArg (fun u : HP0 => ev • u) eigen
    _ = (ev * ev) • v := smul_smul ev ev v
  calc
    _ ≤ (64 : ℝ) * ‖v‖ * ‖R (R v)‖ := (estimate v hv).2
    _ = _ := by
      have scalarNorm : ‖(ev * ev) • v‖ = |ev * ev| * ‖v‖ := norm_smul _ _
      rw [square, scalarNorm, abs_of_nonneg (mul_self_nonneg ev)]
      ring

end
end ProximalBPSCenteredUpperPolarTest

#print axioms ProximalBPSCenteredUpperPolarTest.upper_defect_eigenvector
