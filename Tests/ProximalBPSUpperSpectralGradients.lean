import AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralGradients

open MeasureTheory ProbabilityTheory InnerProductSpace
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal RealInnerProductSpace ContDiff

#print axioms UpperSpectralGradients.actual_upper_spectral_gradient_bounds

noncomputable section

-- Instantiate all three operators and specialize on the included spectral endpoint.
example {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∃ (T Γ : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      Γ.IsPositive ∧ Γ * Γ = 1 - T * T ∧
      (∀ (f : Lp ℝ 2 ν) (g : Lp E 2 ν), (f, g) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧ f =ᵐ[ν] φ ∧ g =ᵐ[ν] gradient φ) ∧
      ∀ w : Lp ℝ 2 ν, T w = (1 / 2 : ℝ) • w →
        ∃ v d : Lp E 2 ν, (w, v) ∈ G.closure.graph ∧ (w - T w, d) ∈ G.closure.graph ∧
          Real.sqrt η * ‖v‖ ≤ ‖Γ w‖ ∧ Real.sqrt η * ‖d‖ ≤ (2 / 3 : ℝ) * ‖Γ (Γ (Γ w))‖ := by
  intro μ J ν S
  have hscale : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  obtain ⟨-, -, -, kernel, -, hk, -, -, -, T, -, hT, -, Γ, hΓ, hs, -⟩ :=
    RealDefectRoot.actual_positive_real_defect_root hα hαβ hV hH hη hscale
  obtain ⟨-, G, -, -, -, hG, -⟩ := RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hscale
  have action (u : Lp ℝ 2 ν) : (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y := by
    apply (hT u).2.1.trans
    apply Filter.Eventually.of_forall
    intro y
    change (∫ x, u x ∂kernel y) = ∫ x, u x ∂S y
    rw [hk y]
  obtain ⟨K, -, -, -, endpoint, bounds⟩ := UpperSpectralGradients.actual_upper_spectral_gradient_bounds
    hα hαβ hV hH hη hsmall T action G hG Γ hΓ hs
  refine ⟨T, Γ, G, action, hΓ, hs, hG, ?_⟩
  intro w hw
  exact bounds w (endpoint w (sub_eq_zero.mpr hw))

end
