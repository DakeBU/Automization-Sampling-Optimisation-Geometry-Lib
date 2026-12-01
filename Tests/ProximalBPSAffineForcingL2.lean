import AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingL2

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingL2

#print axioms affine_forcing_l2

/-- At the reference position the denominator vanishes for every momentum.
The same genuine conditional row also supports the three L² observables. -/
example
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, α * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ β * ‖v‖ ^ 2) (hη : 0 < η) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let γ := stdGaussian E
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    ∃ R : Kernel E E, IsMarkovKernel R ∧ (J.map Prod.swap).IsCondKernel R ∧
      (∀ y : E, R y = μ.tilted (fun x => -‖x - y‖ ^ 2 / (2 * η))) ∧
      ∀ y wRef a : E,
        let q := (R y).map (fun x => (Real.sqrt η)⁻¹ • (x - y))
        let wbar := ∫ w, w ∂q
        let g := fun w => Real.sqrt η • gradient V (y + Real.sqrt η • w)
        let d := fun w => g w - g wRef
        let b := fun w p => 2 * (max (inner ℝ p (d w)) 0) ^ 2 *
          (inner ℝ a (d w) / ‖d w‖ ^ 2)
        let k := fun z : E × E => -inner ℝ a (wbar + g wRef) - b z.1 z.2
        (∀ p : E, b wRef p = 0) ∧
        MemLp k 2 (q.prod γ) ∧
        MemLp (fun z : E × E => inner ℝ a (z.1 - wbar)) 2 (q.prod γ) ∧
        MemLp (fun z : E × E => inner ℝ a z.2) 2 (q.prod γ) := by
  intro μ γ J
  obtain ⟨R, hR, hc, hrow, h⟩ := affine_forcing_l2 hα hαβ hV hH hη
  refine ⟨R, hR, hc, hrow, ?_⟩
  intro y wRef a q wbar g d b k
  exact ⟨fun p => by simp [b, d], (h y wRef a).2⟩
