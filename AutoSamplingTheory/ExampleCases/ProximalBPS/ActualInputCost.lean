import AutoSamplingTheory.ExampleCases.ProximalBPS.OptimizedComplexity

/-! # The query cost of optimized PBPS under the actual starting distribution -/
namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualInputCost
open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal
open private run average_cost measurable_run from AutoSamplingTheory.TechnicalLemmas.Probability.RandomizedProgram
open private tuned_parameters from AutoSamplingTheory.ExampleCases.ProximalBPS.OptimizedComplexity
open private steps_bound parameters from AutoSamplingTheory.ExampleCases.ProximalBPS.ImplementableSampler
noncomputable section

/-- Independently sample the RGO, coin, momentum and thinning clocks. The conditional
clock bound holds after the random RGO output and the momentum have both been fixed. -/
private theorem average_components {U C E W : Type*}
    [MeasurableSpace U] [MeasurableSpace C] [MeasurableSpace E] [MeasurableSpace W]
    (R : Measure U) (coin : Measure C) (γ : Measure E) (Q : Measure W)
    [IsProbabilityMeasure R] [IsProbabilityMeasure coin] [IsProbabilityMeasure γ] [IsProbabilityMeasure Q]
    (rq : U → ℝ≥0∞) (b : U → E → W → ℝ≥0∞) (hr : Measurable rq)
    (hm : Measurable fun w : U × C × E × W => b w.1 w.2.2.1 w.2.2.2)
    {r c : ℝ≥0∞} (hR : ∫⁻ u, rq u ∂R ≤ r) (hQ : ∀ u p, ∫⁻ t, b u p t ∂Q ≤ c)
    (budget : ℝ≥0∞) :
    ∫⁻ w, budget + rq w.1 + (1 + b w.1 w.2.2.1 w.2.2.2) ∂R.prod (coin.prod (γ.prod Q)) ≤
      budget + r + (1 + c) := by
  have hthin : ∫⁻ w : U × C × E × W, b w.1 w.2.2.1 w.2.2.2 ∂R.prod (coin.prod (γ.prod Q)) ≤ c := by
    rw [lintegral_prod _ hm.aemeasurable]
    refine (lintegral_mono (g := fun _ => c) fun u => ?_).trans_eq (by simp)
    have h : Measurable (fun w : C × E × W => b u w.2.1 w.2.2) := hm.comp (measurable_const (a := u) |>.prodMk measurable_id)
    rw [lintegral_prod _ h.aemeasurable]
    refine (lintegral_mono (g := fun _ => c) fun z => ?_).trans_eq (by simp)
    have h' : Measurable (fun w : E × W => b u w.1 w.2) := h.comp (measurable_const (a := z) |>.prodMk measurable_id)
    rw [lintegral_prod _ h'.aemeasurable]
    exact (lintegral_mono (g := fun _ => c) (hQ u)).trans_eq (by simp)
  have hr' : Measurable fun w : U × C × E × W => rq w.1 := hr.comp measurable_fst
  have hav : ∫⁻ w : U × C × E × W, rq w.1 ∂R.prod (coin.prod (γ.prod Q)) ≤ r := by
    rw [lintegral_prod _ hr'.aemeasurable]
    simpa using hR
  have hsum : Measurable (fun w : U × C × E × W => budget + rq w.1) := measurable_const.add hr'
  rw [lintegral_add_left hsum, lintegral_add_left measurable_const, lintegral_add_left measurable_const]
  simpa using add_le_add (add_le_add_right hav budget) (add_le_add_right hthin 1)

/-- At time k the next random input is fresh, even when the past has stopped the run.
Tonelli then sums the conditional bounds for the actual initial law. -/
private theorem total_from_conditional {X S W : Type*}
    [MeasurableSpace X] [MeasurableSpace S] [MeasurableSpace W]
    (start : Measure X) [IsProbabilityMeasure start] (noise : Measure W) [IsProbabilityMeasure noise]
    (init : X → S) (hi : Measurable init) (F : S → W → S)
    (hf : Measurable fun p : S × W => F p.1 p.2) (cost : S → W → ℕ)
    (hc : Measurable fun p : S × W => cost p.1 p.2)
    {B : ℝ≥0∞} (hB : ∀ s, ∫⁻ w, (cost s w : ℝ≥0∞) ∂noise ≤ B) (T : ℕ) :
    let path := start.prod (Measure.infinitePi fun _ : ℕ => noise)
    let n := fun p : X × (ℕ → W) =>
      ∑ k ∈ Finset.range T, cost (run F (init p.1) p.2 k) (p.2 k)
    Measurable n ∧ (∫⁻ p, (n p : ℝ≥0∞) ∂path) ≤ T * B := by
  intro path n
  have one (k : ℕ) : Measurable fun p : X × (ℕ → W) => cost (run F (init p.1) p.2 k) (p.2 k) :=
    hc.comp (((measurable_run hf k).comp ((hi.comp measurable_fst).prodMk measurable_snd)).prodMk
      ((measurable_pi_apply k).comp measurable_snd))
  refine ⟨Finset.measurable_fun_sum _ fun k _ => one k, ?_⟩
  have hnat := measurable_of_countable fun n : ℕ => (n : ℝ≥0∞)
  have hi' (p : X × (ℕ → W)) : (n p : ℝ≥0∞) =
      ∑ k ∈ Finset.range T, (cost (run F (init p.1) p.2 k) (p.2 k) : ℝ≥0∞) := Nat.cast_sum _ _
  have hmeas (k : ℕ) : Measurable (fun p : X × (ℕ → W) => (cost (run F (init p.1) p.2 k) (p.2 k) : ℝ≥0∞)) := hnat.comp (one k)
  rw [lintegral_congr hi', lintegral_finsetSum (Finset.range T) (fun k _ => hmeas k)]
  refine (Finset.sum_le_sum (g := fun _ => B) fun k _ => ?_).trans_eq (by simp)
  change (∫⁻ p, (cost (run F (init p.1) p.2 k) (p.2 k) : ℝ≥0∞) ∂start.prod (Measure.infinitePi fun _ : ℕ => noise)) ≤ B
  have hm : Measurable (fun p : X × (ℕ → W) => (cost (run F (init p.1) p.2 k) (p.2 k) : ℝ≥0∞)) := hnat.comp (one k)
  rw [lintegral_prod _ hm.aemeasurable]
  refine (lintegral_mono (g := fun _ => B) fun x => ?_).trans_eq (by simp)
  have hc' : Measurable (fun p : S × W => (cost p.1 p.2 : ℝ≥0∞)) := hnat.comp hc
  exact (average_cost noise hf (cost := fun s w => (cost s w : ℝ≥0∞)) hc' k (init x)).trans_le <| by
    exact (lintegral_mono (g := fun _ => B) fun w => hB _).trans_eq (by simp)

/-- Convert the uniform budget to the scale of Corollary 4.4. -/
private theorem scaled_budget {T Q : ℕ} {p G b B : ℝ} (hp : 0 ≤ p) (hp' : p ≤ 1)
    (hQ : 1 ≤ (Q : ℝ)) (hG : 0 ≤ G) (hb : 0 ≤ b) (hT : (T : ℝ) ≤ 5102 * G)
    (htune : G * (Q + b) ≤ B) :
    (T : ℝ≥0∞) * ((Q : ℝ≥0∞) + ENNReal.ofReal (1 + 2 * Real.exp 2) +
      (1 + ENNReal.ofReal p)) ≤ ENNReal.ofReal (10 ^ 6 * B) := by
  have he : Real.exp 2 ≤ 9 := by
    have h : Real.exp 1 ≤ 3 := le_trans Real.exp_one_lt_d9.le (by norm_num)
    rw [show (2 : ℝ) = (2 : ℕ) * 1 by norm_num, Real.exp_nat_mul]
    exact (pow_le_pow_left₀ (Real.exp_pos 1).le h 2).trans (by norm_num)
  have q : (Q : ℝ) + (1 + 2 * Real.exp 2) + (1 + p) ≤ 22 * (Q + b) := by linarith
  have bound : (T : ℝ) * (Q + (1 + 2 * Real.exp 2) + (1 + p)) ≤ 10 ^ 6 * B := calc
    _ ≤ (5102 * G) * (22 * (Q + b)) := mul_le_mul hT q (by positivity) (by positivity)
    _ = 112244 * (G * (Q + b)) := by ring
    _ ≤ 112244 * B := by gcongr
    _ ≤ _ := by have : 0 ≤ B := (mul_nonneg hG (by positivity)).trans htune; linarith
  apply (le_of_eq_of_le _ (ENNReal.ofReal_le_ofReal bound))
  simp (disch := positivity) only [ENNReal.ofReal_mul, ENNReal.ofReal_add, ENNReal.ofReal_natCast,
    ENNReal.ofReal_one]


local notation "AttemptTape " E:arg => (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ)
local notation "TransitionNoise " E:arg => (AttemptTape E × ℝ × E × (ℕ → ℝ × ℝ))
local notation "StateAndNoise " E:arg => ((E × E × Bool) × TransitionNoise E)

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2400000 in
open Classical in
/-- The optimized PBPS program has a uniform conditional query budget at every state.
This bounds its total cost under the actual starting probability measure in SPHMC §7.2. -/
theorem actual_input_query_bound
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] [Nontrivial E]
    {V : E → ℝ} {α β : ℝ≥0} {Δ ε : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hΔ : 1 ≤ Δ) (hε : 0 < ε) (hε' : ε < 1 / 4) (actual : Measure E) [IsProbabilityMeasure actual] :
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
    -- The whole run, its output and its total number of gradient evaluations.
    let P := (actual.prod γ).prod (Measure.infinitePi (fun _ : ℕ => noise))
    let state : (E × E) × (ℕ → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) → ℕ →
        E × E × Bool := fun ω k =>
      Nat.rec (ω.1.1, ω.1.1 + Real.sqrt η • ω.1.2, true) (fun i s => step s (ω.2 i)) k
    let queries : (E × E) × (ℕ → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) → ℕ :=
      fun ω => ∑ k ∈ Finset.range T, cost (state ω k) (ω.2 k)
    let bound : ℝ := K_opt * Real.sqrt κ * (d + L) ^ (1 / 4 : ℝ) * L ^ (3 / 4 : ℝ) *
      (Δ + Real.log (4 / ε)) * Real.log (κ * L)
    let perStep : ℝ≥0∞ := Qprox + ENNReal.ofReal (1 + 2 * Real.exp 2) +
      (1 + ENNReal.ofReal (Real.pi * cap))
    IsProbabilityMeasure P ∧ Measurable queries ∧
      (∫⁻ ω, (queries ω : ℝ≥0∞) ∂P) ≤ T * perStep ∧
      (T : ℝ≥0∞) * perStep ≤ ENNReal.ofReal (10 ^ 6 * bound) := by
  intro Kopt copt d κ L η γ K ℓ cap ρ N T Qprox centre residual descent fails stop prox
    attempt arc velocity factor accept first draw drawCost Φ S rate pass loop halfTurn step cost
    R Q noise P state queries bound perStep
  have hαβ' : (α : ℝ) ≤ β := by exact_mod_cast hαβ
  have hd : (1 : ℝ) ≤ d := by
    have h : 1 ≤ finrank ℝ E := finrank_pos
    change (1 : ℝ) ≤ (finrank ℝ E : ℝ)
    exact_mod_cast h
  obtain ⟨hη, hβη, hsmall, htune, -⟩ := tuned_parameters hα hαβ' hd hΔ hε hε'
  change 0 < η at hη
  change (β : ℝ) * η ≤ 1 at hβη
  change (β : ℝ) * η * (Real.sqrt (d * ℓ) + ℓ) ≤ 1 / 10 ^ 6 at hsmall
  let a := ε / (6 * T)
  let r := 2 * Real.sqrt κ * (1 + Real.sqrt (2 * (Δ + 4 * Real.log (1 / a) + Real.log 2) / d))
  obtain ⟨⟨-, hsmallDim⟩, -, -, hlevel, -, -, hproxBudget, -, -⟩ :=
    parameters hα hαβ' hη hβη hd hΔ hε hε' hsmall
  change (1 : ℝ) ≤ ℓ at hlevel
  change 2 * (1 + Real.log (1 + r)) ≤ (Qprox : ℝ) at hproxBudget
  have hβ : 0 < (β : ℝ) := hα.trans_le hαβ'
  have hcap : 0 < cap := by dsimp only [cap]; positivity
  have hcoin : IsProbabilityMeasure (volume.restrict (Set.Icc (0 : ℝ) 1)) := ⟨by simp⟩
  have hγ : IsProbabilityMeasure γ := by dsimp only [γ]; infer_instance
  obtain ⟨hrprob, hdm, hrcm, hrc, -⟩ :=
    RestrictedGaussianOracle.restricted_gaussian_oracle hα hαβ hV hH hη
  obtain ⟨-, -, -, hcapped, -⟩ := CappedHalfTurn.capped_half_turn hα hαβ hV hH hη hβη hsmallDim
  obtain ⟨hqprob, htm, htc⟩ := hcapped cap hcap
  change Measurable (fun p : (E × E) × AttemptTape E => draw p.1.1 p.1.2 p.2) at hdm
  change Measurable (fun p : (E × E) × AttemptTape E => drawCost p.1.1 p.1.2 p.2) at hrcm
  change Measurable (fun p : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) =>
    halfTurn p.1.1.1 p.1.1.2 p.1.2 p.2) at htm
  have hrprob' : IsProbabilityMeasure R := hrprob
  have hqprob' : IsProbabilityMeasure Q := hqprob
  have hnoise : IsProbabilityMeasure noise := by dsimp only [noise]; infer_instance
  have hpath : IsProbabilityMeasure P := by dsimp only [P]; infer_instance
  obtain ⟨-, -, hstop, hsm, hpm⟩ := FirstOrderProx.first_order_prox hα hαβ hV hH hη hβη
  have hstop₁ (y x : E) : residual y ((descent y)^[stop y x] x) ≤ Real.sqrt (d * η) :=
    (hstop y x).1
  have hfails (y x : E) : fails y x ↔ Qprox ≤ stop y x := by
    constructor
    · intro h
      by_contra hlt
      exact absurd (hstop₁ y x) (not_le.2 (h _ (not_le.1 hlt)))
    · intro h n hn
      exact not_le.1 (Nat.notMem_of_lt_sInf (hn.trans_le h))
  let y := fun p : StateAndNoise E => (2 : ℝ) • p.1.1 - p.1.2.1
  have hy : Measurable y := by dsimp only [y]; fun_prop
  have hyx : Measurable (fun p : StateAndNoise E => (y p, p.1.1)) := hy.prodMk (by fun_prop)
  have proxM : Measurable (fun q : E × E => prox q.1 q.2) := hpm
  have stopM : Measurable (fun q : E × E => stop q.1 q.2) := hsm
  let params := fun p : StateAndNoise E => (y p, prox (y p) p.1.1)
  have hmParams : Measurable params := hy.prodMk (proxM.comp hyx)
  have harg : Measurable (fun p : StateAndNoise E => (params p, p.2.1)) := hmParams.prodMk (by fun_prop)
  let xt := fun p : StateAndNoise E => draw (y p) (prox (y p) p.1.1) p.2.1
  have hxt : Measurable xt := hdm.comp harg
  let turn := fun p : StateAndNoise E => halfTurn (y p) (xt p) (p.1.1, p.2.2.2.1) p.2.2.2.2
  have hturn : Measurable turn := htm.comp (((hy.prodMk hxt).prodMk (by fun_prop)).prodMk (by fun_prop))
  have hstopSet : MeasurableSet {p : StateAndNoise E | p.1.2.2 = false} := measurableSet_eq_fun (by fun_prop) measurable_const
  have hfailSet : MeasurableSet {p : StateAndNoise E | fails (y p) p.1.1} := by
    simp only [hfails]
    exact measurableSet_le measurable_const (stopM.comp hyx)
  have hcoinSet : MeasurableSet {p : StateAndNoise E | p.2.2.1 ≤ ρ} := measurableSet_le (by fun_prop) measurable_const
  have stepM : Measurable (fun p : StateAndNoise E => step p.1 p.2) := Measurable.ite (hstopSet.union hfailSet)
    (by fun_prop) (Measurable.ite hcoinSet (hxt.prodMk (hy.prodMk measurable_const))
      ((measurable_fst.comp (measurable_fst.comp hturn)).prodMk (hy.prodMk measurable_const)))
  have costM : Measurable (fun p : StateAndNoise E => cost p.1 p.2) := Measurable.ite hstopSet measurable_const
    (Measurable.ite hfailSet measurable_const ((((stopM.comp hyx).add_const 1).add (hrcm.comp harg)).add
      (Measurable.ite hcoinSet measurable_const ((measurable_snd.comp hturn).const_add 1))))
  have conditional (s : E × E × Bool) : ∫⁻ w, (cost s w : ℝ≥0∞) ∂noise ≤ perStep := by
    let ys := (2 : ℝ) • s.1 - s.2.1
    let xh := prox ys s.1
    let nh := fun (u : AttemptTape E) (p : E) (t : ℕ → ℝ × ℝ) =>
      ((halfTurn ys (draw ys xh u) (s.1, p) t).2 : ℝ≥0∞)
    let rq := fun (u : AttemptTape E) => (drawCost ys xh u : ℝ≥0∞)
    have natM := measurable_of_countable fun n : ℕ => (n : ℝ≥0∞)
    have fixed : Measurable (fun u : AttemptTape E => ((ys, xh), u)) :=
      measurable_const.prodMk measurable_id
    have h1 : Measurable rq := natM.comp (hrcm.comp fixed)
    have h2 : Measurable (fun w : TransitionNoise E => nh w.1 w.2.2.1 w.2.2.2) :=
      natM.comp (measurable_snd.comp (hturn.comp (measurable_const.prodMk measurable_id :
        Measurable (fun w : TransitionNoise E => (s, w)))))
    have major (w : TransitionNoise E) : (cost s w : ℝ≥0∞) ≤ Qprox + rq w.1 + (1 + nh w.1 w.2.2.1 w.2.2.2) := by
      dsimp only [cost]
      split_ifs with hdead hfail hcoin'
      · simp only [Nat.cast_zero, zero_le]
      · exact (le_self_add : (Qprox : ℝ≥0∞) ≤ Qprox + rq w.1).trans le_self_add
      all_goals
        have idx : stop ys s.1 + 1 ≤ Qprox := Nat.succ_le_of_lt (lt_of_not_ge fun h => hfail ((hfails _ _).2 h))
        push_cast
        change (stop ys s.1 : ℝ≥0∞) + 1 + rq w.1 + _ ≤ _
        have idx' : (stop ys s.1 : ℝ≥0∞) + 1 ≤ Qprox := by exact_mod_cast idx
        gcongr <;> first | exact idx' | exact zero_le
    exact (lintegral_mono major).trans <| average_components R _ γ Q rq nh h1 h2
      (hrc ys xh).2 (fun u p => (htc ys (draw ys xh u) (s.1, p)).2.le) Qprox
  let init := fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2, true)
  obtain ⟨meas, total⟩ := total_from_conditional (actual.prod γ) noise init (by dsimp [init]; fun_prop)
    step stepM cost costM conditional T
  refine ⟨hpath, meas, total, ?_⟩
  let G := 1 / Real.sqrt (α * η) * Real.sqrt (Real.log (Real.exp 1 / (α * η)))
  let scale := K / Real.sqrt (α * η) * Real.sqrt (Real.log (Real.exp 1 / (α * η))) *
    (Δ + Real.log (4 / ε))
  let b := β * η * (Real.sqrt (d * ℓ) + ℓ)
  have hx : 0 < (α : ℝ) * η := mul_pos hα hη
  have hx1 : (α : ℝ) * η ≤ 1 := (mul_le_mul_of_nonneg_right hαβ' hη.le).trans hβη
  have he : Real.exp 2 ≤ 9 := by
    rw [show (2 : ℝ) = (2 : ℕ) * 1 by norm_num, Real.exp_nat_mul]
    exact (pow_le_pow_left₀ (Real.exp_pos 1).le (show Real.exp 1 ≤ 3 from Real.exp_one_lt_d9.le.trans (by norm_num)) 2).trans (by norm_num)
  have hlog : 2 ≤ Real.log (4 / ε) := by
    rw [Real.le_log_iff_exp_le (by positivity), le_div_iff₀ hε]
    nlinarith [mul_le_mul_of_nonneg_right he hε.le]
  have hS : 3 ≤ Δ + Real.log (4 / ε) := by linarith
  have upperT := (steps_bound hx hx1 hS).2.2.2.2
  change (T : ℝ) ≤ 5102 * (K * (Δ + Real.log (4 / ε)) * G) at upperT
  have rearrange : K * (Δ + Real.log (4 / ε)) * G = scale := by dsimp [G, scale]; ring
  have rq1 : (1 : ℝ) ≤ Qprox := by
    have hr0 : 0 ≤ r := by dsimp [r]; positivity
    linarith [Real.log_nonneg (by linarith : 1 ≤ 1 + r)]
  have hcp : Real.pi * cap ≤ 1 := by
    have hc : cap ≤ 1 / 10 := by
      change 10^5 * (β : ℝ) * η * (Real.sqrt (d * ℓ) + ℓ) ≤ 1 / 10
      linarith only [hsmall]
    nlinarith [mul_le_mul_of_nonneg_right Real.pi_lt_four.le hcap.le]
  exact scaled_budget (mul_nonneg Real.pi_pos.le hcap.le) hcp rq1
    (G := scale) (by dsimp [scale]; positivity) (b := b) (by dsimp [b]; positivity)
    (rearrange ▸ upperT) htune

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualInputCost
