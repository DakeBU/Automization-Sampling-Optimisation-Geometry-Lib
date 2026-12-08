import AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
import AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralGradients
import Batteries.Tactic.OpenPrivate

/-! # Proposition C.5 for the actual PBPS half-turn -/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralInterpolation
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal RealInnerProductSpace ContDiff
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
noncomputable section

/-- On the closed upper spectral subspace, the squared joint half-turn residual is
bounded by the product of the first and third defect-root norms, as in (C.14). -/
theorem actual_upper_spectral_interpolation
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
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ Γ : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν, Γ.IsPositive → Γ * Γ = 1 - T * T →
        let A := T - (1 / 2 : ℝ) • (1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
        ∃ K : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν, K.IsPositive ∧ K * K = A * A ∧
          let H := (K - A).ker
          (∀ w ∈ Hᗮ, A w = -K w) ∧ (∀ w : Lp ℝ 2 ν, A w = 0 → w ∈ H) ∧
          ∀ w ∈ H, let b := Q (ops.2 (M w))
            ‖b + D b‖ ^ 2 ≤ 64 * ‖Γ w‖ * ‖Γ (Γ (Γ w))‖
 := by
  classical
  intro μ J ν S ops P Q D M T hT Γ hΓ hs A
  obtain ⟨-, G, -, -, -, hG, -⟩ := RoughMeanGradient.actual_rough_mean_gradient
    hα hαβ hV hH hη (hsmall.trans (by norm_num))
  obtain ⟨K, hK, hKs, hminus, hthreshold, gradients⟩ :=
    UpperSpectralGradients.actual_upper_spectral_gradient_bounds
      hα hαβ hV hH hη hsmall T hT G hG Γ hΓ hs
  refine ⟨K, hK, hKs, ?_⟩
  intro H
  refine ⟨hminus, hthreshold, ?_⟩
  intro w hw b
  obtain ⟨v, d, hv, hd, hv_bound, hd_bound⟩ := gradients w hw
  obtain ⟨d', hd', residual⟩ := HalfTurnGradientBound.actual_half_turn_gradient_bound
    hα hαβ hV hH hη hsmall ρ hρ hρ' T hT G hG w v hv
  have same : d' = d := by
    obtain ⟨x, hx, hval⟩ := G.closure.mem_graph_iff.mp hd'
    obtain ⟨y, hy, hyval⟩ := G.closure.mem_graph_iff.mp hd
    have hxy : x = y := Subtype.ext (hx.trans hy.symm)
    exact hval.symm.trans (hxy ▸ hyval)
  subst d'
  calc
    ‖b + D b‖ ^ 2 ≤ 96 * η * ‖d‖ * ‖v‖ := residual
    _ = 96 * (Real.sqrt η)^2 * ‖d‖ * ‖v‖ := by rw [Real.sq_sqrt hη.le]
    _ = 96 * (Real.sqrt η * ‖v‖) * (Real.sqrt η * ‖d‖) := by ring
    _ ≤ 96 * ‖Γ w‖ * ((2 / 3 : ℝ) * ‖Γ (Γ (Γ w))‖) := by gcongr
    _ = 64 * ‖Γ w‖ * ‖Γ (Γ (Γ w))‖ := by ring

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralInterpolation
