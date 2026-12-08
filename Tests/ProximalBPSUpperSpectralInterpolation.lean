import AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralInterpolation
import AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicDefectRoot

open MeasureTheory ProbabilityTheory InnerProductSpace
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal RealInnerProductSpace ContDiff
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound

#print axioms UpperSpectralInterpolation.actual_upper_spectral_interpolation

namespace ProximalBPSUpperSpectralInterpolationTest
noncomputable section

-- Read the estimate on the joint macroscopic subspace, with its transported defect root.
theorem joint_macroscopic_interpolation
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
      ∀ f : HP, e.symm f ∈ (K - A).ker →
        let ΓP : HP →L[ℝ] HP := e.conjStarAlgEquiv Γ
        let b := Q (ops.2 (f : Lp ℝ 2 J))
        ‖b + D b‖ ^ 2 ≤ 64 * ‖ΓP f‖ * ‖ΓP (ΓP (ΓP f))‖ := by
  intro μ J ν S ops P Q D M mY HP
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  obtain ⟨-, -, -, -, -, kernel, -, hk, -, -, -, e, he, _, -, -, -, T, -,
    hT, -, -, -, -, Γ, hΓ, hs, -⟩ :=
    MacroscopicDefectRoot.actual_unique_positive_macroscopic_defect_root
      hα hαβ hV hH hη (hsmall.trans (by norm_num))
  have action (u : Lp ℝ 2 ν) : (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y := by
    apply (hT u).2.1.trans
    apply Filter.Eventually.of_forall
    intro y
    change (∫ x, u x ∂kernel y) = ∫ x, u x ∂S y
    rw [hk y]
  obtain ⟨K, hK, hsq, -, -, bound⟩ := UpperSpectralInterpolation.actual_upper_spectral_interpolation
    hα hαβ hV hH hη hsmall ρ hρ hρ' T action Γ hΓ hs
  refine ⟨e, T, Γ, K, he, action, hΓ, hs, ?_⟩
  intro A
  refine ⟨hK, hsq, ?_⟩
  intro f hf ΓP b
  have lift : M (e.symm f) = (f : Lp ℝ 2 J) := by rw [← he, e.apply_symm_apply]
  have h := bound (e.symm f) hf
  change ‖Q (ops.2 (M (e.symm f))) + D (Q (ops.2 (M (e.symm f))))‖^2 ≤ _ at h
  rw [lift] at h
  simpa only [ΓP, LinearIsometryEquiv.conjStarAlgEquiv_apply_apply,
    LinearIsometryEquiv.symm_apply_apply, LinearIsometryEquiv.norm_map] using h

end
end ProximalBPSUpperSpectralInterpolationTest

#print axioms ProximalBPSUpperSpectralInterpolationTest.joint_macroscopic_interpolation
