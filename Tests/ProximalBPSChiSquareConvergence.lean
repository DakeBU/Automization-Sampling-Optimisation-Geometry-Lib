import AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped ENNReal NNReal

#print axioms ChiSquareConvergence.actual_chi_square_convergence

namespace ProximalBPSChiSquareConvergenceTest
noncomputable section

/-- Enough blocks make the bound (3.15) smaller than any given accuracy. -/
theorem blocks_suffice (a : ℝ) {δ : ℝ} (hδ : 0 < δ) :
    ∃ j : ℕ, 1 / 2 * a * Real.exp (-(j : ℝ) / 2) ≤ δ := by
  obtain ⟨j, hj⟩ := exists_nat_ge (a / δ)
  refine ⟨j, ?_⟩
  have h1 : a ≤ j * δ := (div_le_iff₀ hδ).mp hj
  have h2 : (1 + (j : ℝ) / 2) * Real.exp (-(j : ℝ) / 2) ≤ 1 := by
    calc
      _ ≤ Real.exp ((j : ℝ) / 2) * Real.exp (-(j : ℝ) / 2) :=
        mul_le_mul_of_nonneg_right (by linarith [Real.add_one_le_exp ((j : ℝ) / 2)]) (Real.exp_pos _).le
      _ = 1 := by
        rw [← Real.exp_add]
        ring_nf
        exact Real.exp_zero
  have h3 := Real.exp_pos (-(j : ℝ) / 2)
  nlinarith [mul_le_mul_of_nonneg_right h1 h3.le, mul_le_mul_of_nonneg_left h2 hδ.le, mul_pos hδ h3]

set_option maxHeartbeats 2400000 in
set_option maxRecDepth 12000 in
/-- A consequence that names no constant. Every step of the chain replaces `y` by `2x - y`, and from
every initial law with square-integrable density the position converges to the target, uniformly over
events. -/
theorem position_marginal_converges
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64) :
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let π : Measure (E × E) := Measure.map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod (stdGaussian E))
    ∃ K : Kernel (E × E) (E × E), IsMarkovKernel K ∧
      (∀ z : E × E, (K z).snd = Measure.dirac ((2 : ℝ) • z.1 - z.2)) ∧
      ∀ ν₀ : Measure (E × E), IsProbabilityMeasure ν₀ → ν₀ ≪ π →
        (∫⁻ z, ν₀.rnDeriv π z ^ 2 ∂π) ≠ ∞ → ∀ δ : ℝ, 0 < δ → ∃ T : ℕ, ∀ s : Set E, MeasurableSet s →
          |((K ^ T : Kernel (E × E) (E × E)) ∘ₘ ν₀).fst.real s - μ.real s| ≤ δ := by
  classical
  intro μ π
  obtain ⟨⟨hρ, hρ'⟩, hμ, hπ, Z, -, -, -, -, H, hH', -, K, hK, hrow, conv⟩ :=
    ChiSquareConvergence.actual_chi_square_convergence hα hαβ hV hH hη hsmall
  refine ⟨K, hK, fun z => ?_, fun ν₀ hν₀ hac hfin δ hδ => ?_⟩
  · have total := (hK.isProbabilityMeasure z).measure_univ
    rw [hrow z] at total ⊢
    rw [← Set.univ_prod_univ, Measure.prod_prod, measure_univ (μ := Measure.dirac _), mul_one] at total
    rw [Measure.snd, Measure.map_snd_prod, total, one_smul]
  · obtain ⟨N, hN⟩ := exists_nat_ge (5100 / Real.sqrt ((α : ℝ) * η) *
      Real.sqrt (Real.log (Real.exp 1 / ((α : ℝ) * η))))
    have finite : (if ν₀ ≪ π then (∫⁻ z, ν₀.rnDeriv π z ^ 2 ∂π) - 1 else ∞) < ∞ := by
      rw [if_pos hac]
      exact tsub_le_self.trans_lt hfin.lt_top
    obtain ⟨j, hj⟩ := blocks_suffice (Real.sqrt
      (if ν₀ ≪ π then (∫⁻ z, ν₀.rnDeriv π z ^ 2 ∂π) - 1 else ∞).toReal) hδ
    exact ⟨j * N, fun s hs => ((conv N hN ν₀ hν₀ finite j).2 s hs).trans hj⟩

end
end ProximalBPSChiSquareConvergenceTest

#print axioms ProximalBPSChiSquareConvergenceTest.position_marginal_converges
