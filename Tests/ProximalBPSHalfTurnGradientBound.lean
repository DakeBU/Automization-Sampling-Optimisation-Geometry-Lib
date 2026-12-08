import AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound

open MeasureTheory ProbabilityTheory InnerProductSpace
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal RealInnerProductSpace ContDiff

#print axioms HalfTurnGradientBound.actual_half_turn_gradient_bound

noncomputable section

-- Supply the actual conditional-mean operator and the densely defined gradient.
set_option maxHeartbeats 2400000 in
set_option maxRecDepth 12000 in
example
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
    let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
      (hsmall.trans (by norm_num)) ρ hρ hρ'
    let ret := micro.2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec
    let half := ret.2.2.2.2.2.2.choose_spec.2.2.2.choose_spec
    let A := half.2.2.2.choose
    let U := half.2.2.2.choose_spec.2.2.2.2.2.choose
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - P
    let D := Q ∘L A ∘L Q
    let M := Lp.compMeasurePreservingₗᵢ ℝ Prod.snd (show MeasurePreserving _ J ν from ⟨measurable_snd, rfl⟩)
    ∃ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      (∀ (f : Lp ℝ 2 ν) (g : Lp E 2 ν), (f, g) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧ f =ᵐ[ν] φ ∧ g =ᵐ[ν] gradient φ) ∧
      Dense (G.domain : Set (Lp ℝ 2 ν)) ∧
      ∀ (w : Lp ℝ 2 ν) (v : Lp E 2 ν), (w, v) ∈ G.closure.graph →
        ∃ d : Lp E 2 ν, (w - T w, d) ∈ G.closure.graph ∧
          ‖Q (U (M w)) + D (Q (U (M w)))‖^2 ≤ 96 * η * ‖d‖ * ‖v‖ := by
  intro μ J ν S micro ret half A U P Q D M
  obtain ⟨_, G, hdense, _, _, hG, T, _, hTK⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη (hsmall.trans (by norm_num))
  have hT := fun u => (hTK u).2.2.1
  exact ⟨T, G, hT, hG, hdense,
    HalfTurnGradientBound.actual_half_turn_gradient_bound hα hαβ hV hH hη hsmall ρ hρ hρ' T hT G hG⟩

end
