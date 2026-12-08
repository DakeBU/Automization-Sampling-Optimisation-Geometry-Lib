import AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound

open MeasureTheory ProbabilityTheory InnerProductSpace
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal RealInnerProductSpace ContDiff

#print axioms HalfTurnGradientBound.actual_half_turn_gradient_bound

noncomputable section

-- Apply the bound to every smoothed input T u using the operators and the
-- gradient witness supplied by the actual conditional kernel in (B.13).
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
    (ρ : ℝ) (hρ : 0 < ρ) (hρ' : ρ < 1) :=
  let μ := (volume : Measure E).tilted (fun x => -V x)
  let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
  let ν := J.snd
  let rough := RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη
    (hsmall.trans (by norm_num))
  let G := rough.2.choose
  let gradientSpec := rough.2.choose_spec
  let T := gradientSpec.2.2.2.2.choose
  let K := gradientSpec.2.2.2.2.choose_spec.choose
  let actions := gradientSpec.2.2.2.2.choose_spec.choose_spec
  let estimate := HalfTurnGradientBound.actual_half_turn_gradient_bound hα hαβ hV hH hη
    hsmall ρ hρ hρ' T (fun u => (actions u).2.2.1) G gradientSpec.2.2.2.1
  fun u : Lp ℝ 2 ν =>
    show ∃ d : Lp E 2 ν, (T u - T (T u), d) ∈ G.closure.graph ∧
        ‖(_ : Lp ℝ 2 J) + _‖ ^ 2 ≤ 96 * η * ‖d‖ * ‖K u‖ from
      estimate (T u) (K u) (actions u).1

end
