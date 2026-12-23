import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualInputCost

open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal
open AutoSamplingTheory.ExampleCases.ProximalBPS

#print axioms ActualInputCost.actual_input_query_bound

namespace ProximalBPSActualInputCostTest
noncomputable section

set_option maxRecDepth 12000 in
set_option maxHeartbeats 1000000 in
open Classical in
/-- Even from a prescribed point, the query count of the noisy physical run is
measurable and its expectation obeys the optimized bound. -/
theorem cost_from_a_point_mass
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] [Nontrivial E]
    {V : E → ℝ} {α β : ℝ≥0} {Δ ε : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hΔ : 1 ≤ Δ) (hε : 0 < ε) (hε' : ε < 1 / 4) (initial : E) :
    -- Constants and the step size.
    let K_opt : ℝ := 10 ^ 20
    let c_opt : ℝ := 1 / 10 ^ 12
    let d : ℝ := finrank ℝ E
    let κ : ℝ := β / α
    let L : ℝ := Δ + Real.log (K_opt * d * κ / ε)
    let η : ℝ := c_opt / (β * (Real.sqrt (d * L) + L))
    let γ : Measure E := stdGaussian E
    -- Parameters of the program.
    let K : ℝ := 10 ^ 5
    let ℓ : ℝ := K * (Δ + Real.log (K * d * κ / (ε * α * η)))
    let cap : ℝ := K * β * η * (Real.sqrt (d * ℓ) + ℓ)
    let ρ : ℝ := 1 / 2 * Real.sqrt (α * η * Real.log (Real.exp 1 / (α * η)))
    let N : ℕ := ⌈5100 / Real.sqrt (α * η) * Real.sqrt (Real.log (Real.exp 1 / (α * η)))⌉₊
    let T : ℕ := ⌈K * (Δ + Real.log (4 / ε))⌉₊ * N
    let Qprox : ℕ := ⌈K * Real.log (κ * ℓ)⌉₊
    -- A gradient iteration with a residual test and a budget of `Qprox` evaluations.
    let centre : E → E → E := fun y r => y - η • gradient V r
    let residual : E → E → ℝ := fun y x => ‖centre y x - x‖
    let descent : E → E → E := fun y x =>
      x - (2 / ((α : ℝ) + β + 2 / η)) • (gradient V x + η⁻¹ • (x - y))
    let fails : E → E → Prop := fun y x =>
      ∀ n < Qprox, Real.sqrt (d * η) < residual y ((descent y)^[n] x)
    let stop : E → E → ℕ := fun y x => sInf {n | residual y ((descent y)^[n] x) ≤ Real.sqrt (d * η)}
    let prox : E → E → E := fun y x => (descent y)^[stop y x] x
    -- A rejection sampler. Each attempt has a random number of factors.
    let attempt : Measure (E × ℕ × (ℕ → ℝ × E) × ℝ) :=
      γ.prod ((poissonMeasure 2).prod
        ((Measure.infinitePi (fun _ : ℕ => (volume.restrict (Set.Ioc (0 : ℝ) 1)).prod γ)).prod
          (volume.restrict (Set.Icc (0 : ℝ) 1))))
    let arc : E → E → E → ℝ × E → E := fun y xh z w =>
      centre y xh + (Real.sqrt η * Real.sin (Real.pi / 2 * w.1)) • z +
        (Real.sqrt η * Real.cos (Real.pi / 2 * w.1)) • w.2
    let velocity : E → ℝ × E → E := fun z w => (Real.sqrt η * (Real.pi / 2)) •
      (Real.cos (Real.pi / 2 * w.1) • z - Real.sin (Real.pi / 2 * w.1) • w.2)
    let factor : E → E → E → ℝ × E → ℝ := fun y xh z w =>
      (1 + min 1 (max (-1) (inner ℝ (velocity z w)
        (gradient V xh - gradient V (arc y xh z w))))) / 2
    let accept : E → E → E × ℕ × (ℕ → ℝ × E) × ℝ → Prop := fun y xh a =>
      a.2.2.2 ≤ ∏ i ∈ Finset.range a.2.1, factor y xh a.1 (a.2.2.1 i)
    let first : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → ℕ := fun y xh ω =>
      sInf {n | accept y xh (ω n)}
    let draw : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → E := fun y xh ω =>
      centre y xh + Real.sqrt η • (ω (first y xh ω)).1
    let drawCost : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → ℕ := fun y xh ω =>
      1 + ∑ n ∈ Finset.range (first y xh ω + 1), (ω n).2.1
    -- A motion with random reflections up to time `π`. Candidate times arrive at the rate `cap`.
    let Φ : E → E → ℝ → (E × E) → (E × E) := fun y r t z =>
      (centre y r + Real.cos t • (z.1 - centre y r) + (Real.sqrt η * Real.sin t) • z.2,
       (-Real.sin t / Real.sqrt η) • (z.1 - centre y r) + Real.cos t • z.2)
    let S : E → (E × E) → (E × E) := fun r z =>
      (z.1, z.2 - (2 * inner ℝ z.2 (gradient V z.1 - gradient V r) /
        ‖gradient V z.1 - gradient V r‖ ^ 2) • (gradient V z.1 - gradient V r))
    let rate : E → (E × E) → ℝ := fun r z =>
      Real.sqrt η * max 0 (inner ℝ z.2 (gradient V z.1 - gradient V r))
    let pass : E → E → ℝ × ℝ → ℝ × (E × E) × ℕ → ℝ × (E × E) × ℕ := fun y r a s =>
      if s.1 < Real.pi then
        let u := min a.1 (Real.pi - s.1)
        let z := Φ y r u s.2.1
        if s.1 + u < Real.pi then
          (s.1 + u, if a.2 ≤ min 1 (rate r z / cap) then S r z else z, s.2.2 + 1)
        else (s.1 + u, z, s.2.2)
      else s
    let loop : E → E → (E × E) → (ℕ → ℝ × ℝ) → ℕ → ℝ × (E × E) × ℕ := fun y r z₀ ω n =>
      Nat.rec (0, z₀, 0) (fun k s => pass y r (ω k) s) n
    let halfTurn : E → E → (E × E) → (ℕ → ℝ × ℝ) → (E × E) × ℕ := fun y r z₀ ω =>
      (loop y r z₀ ω (sInf {n | Real.pi ≤ (loop y r z₀ ω n).1})).2
    -- One transition, its number of gradient evaluations, and the law of its random input.
    let step : E × E × Bool → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ) →
        E × E × Bool := fun s w =>
      let y := (2 : ℝ) • s.1 - s.2.1
      if s.2.2 = false ∨ fails y s.1 then (s.1, s.2.1, false) else
        let xt := draw y (prox y s.1) w.1
        if w.2.1 ≤ ρ then (xt, y, true) else ((halfTurn y xt (s.1, w.2.2.1) w.2.2.2).1.1, y, true)
    let cost : E × E × Bool → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ) → ℕ := fun s w =>
      let y := (2 : ℝ) • s.1 - s.2.1
      if s.2.2 = false then 0 else if fails y s.1 then Qprox else
        let xt := draw y (prox y s.1) w.1
        stop y s.1 + 1 + drawCost y (prox y s.1) w.1 +
          if w.2.1 ≤ ρ then 0 else 1 + (halfTurn y xt (s.1, w.2.2.1) w.2.2.2).2
    let R : Measure (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) := Measure.infinitePi (fun _ : ℕ => attempt)
    let Q : Measure (ℕ → ℝ × ℝ) :=
      Measure.infinitePi fun _ : ℕ => (expMeasure cap).prod (volume.restrict (Set.Icc 0 1))
    let noise : Measure ((ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) :=
      R.prod ((volume.restrict (Set.Icc (0 : ℝ) 1)).prod (γ.prod Q))
    -- Charge every step of the run starting at the prescribed point.
    let P := ((Measure.dirac initial).prod γ).prod (Measure.infinitePi (fun _ : ℕ => noise))
    let state : (E × E) × (ℕ → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) → ℕ →
        E × E × Bool := fun ω k =>
      Nat.rec (ω.1.1, ω.1.1 + Real.sqrt η • ω.1.2, true) (fun i s => step s (ω.2 i)) k
    let queries : (E × E) × (ℕ → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) → ℕ :=
      fun ω => ∑ k ∈ Finset.range T, cost (state ω k) (ω.2 k)
    let bound : ℝ := K_opt * Real.sqrt κ * (d + L) ^ (1 / 4 : ℝ) * L ^ (3 / 4 : ℝ) *
      (Δ + Real.log (4 / ε)) * Real.log (κ * L)
    Measurable queries ∧ (∫⁻ ω, (queries ω : ℝ≥0∞) ∂P) ≤ ENNReal.ofReal (10 ^ 6 * bound) := by
  intro Kopt copt d κ L η γ K ℓ cap ρ N T Qprox centre residual descent fails stop prox
    attempt arc velocity factor accept first draw drawCost Φ S rate pass loop halfTurn step cost
    R Q noise P state queries bound
  have result := ActualInputCost.actual_input_query_bound hα hαβ hV hH hΔ hε hε' (Measure.dirac initial)
  extract_lets at result
  exact ⟨result.2.1, result.2.2.1.trans result.2.2.2⟩

end
end ProximalBPSActualInputCostTest

#print axioms ProximalBPSActualInputCostTest.cost_from_a_point_mass
