import AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning

/-!
# Comparing a randomized program with a Markov chain

A program keeps a state. In each step it applies a fixed measurable map to the state and to a fresh
random input, and it pays a cost. The states of a Markov chain are embedded in the states of the
program. Suppose that, whenever the program starts a step from the law `ν_k` of the chain at time `k`,
the law of its next state exceeds the law `ν_{k+1}` by at most `δ` on every test function between zero
and one. Then after `k` steps the law of the state exceeds `ν_k` by at most `k δ`. The same comparison
bounds the expected total cost by the cost along the chain.

This is the union bound (4.17) and the query count (4.18) in the proof of Theorem 4.3 of
arXiv:2609.06905v1. No coupling of the whole trajectories has to be constructed.
-/

namespace AutoSamplingTheory.TechnicalLemmas.Probability.RandomizedProgram

open MeasureTheory ProbabilityTheory
open scoped ENNReal
open private peel_first from
  AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
noncomputable section

variable {S Ω : Type*} [MeasurableSpace S] [MeasurableSpace Ω]

/-- The state after `k` steps. -/
private def run (F : S → Ω → S) (s : S) (ω : ℕ → Ω) (k : ℕ) : S :=
  Nat.rec s (fun i z => F z (ω i)) k

omit [MeasurableSpace S] [MeasurableSpace Ω] in
private theorem run_succ' (F : S → Ω → S) (s : S) (ω : ℕ → Ω) (k : ℕ) :
    run F s ω (k + 1) = run F (F s (ω 0)) (fun i => ω (i + 1)) k := by
  induction k with
  | zero => rfl
  | succ k ih =>
    change F (run F s ω (k + 1)) (ω (k + 1)) = F (run F (F s (ω 0)) (fun i => ω (i + 1)) k) (ω (k + 1))
    rw [ih]

private theorem measurable_run {F : S → Ω → S} (hF : Measurable fun a : S × Ω => F a.1 a.2) (k : ℕ) :
    Measurable fun a : S × (ℕ → Ω) => run F a.1 a.2 k := by
  induction k with
  | zero => exact measurable_fst
  | succ k ih => exact hF.comp (ih.prodMk ((measurable_pi_apply k).comp measurable_snd))

/-- Averaging over the first input separately. -/
private theorem average_succ (Q : Measure Ω) [IsProbabilityMeasure Q] {F : S → Ω → S}
    (hF : Measurable fun a : S × Ω => F a.1 a.2) {g : S → ℝ≥0∞} (hg : Measurable g) (k : ℕ) (s : S) :
    ∫⁻ ω, g (run F s ω (k + 1)) ∂Measure.infinitePi (fun _ : ℕ => Q) =
      ∫⁻ w, ∫⁻ ω, g (run F (F s w) ω k) ∂Measure.infinitePi (fun _ : ℕ => Q) ∂Q := by
  simp only [run_succ']
  exact peel_first Q (F := fun w ω => g (run F (F s w) ω k))
    (hg.comp ((measurable_run hF k).comp
      ((hF.comp (measurable_const.prodMk measurable_fst)).prodMk measurable_snd)))

/-- The cost of step `k` has the mean cost at the state at time `k` as its average. -/
private theorem average_cost (Q : Measure Ω) [IsProbabilityMeasure Q] {F : S → Ω → S}
    (hF : Measurable fun a : S × Ω => F a.1 a.2) {cost : S → Ω → ℝ≥0∞}
    (hcost : Measurable fun a : S × Ω => cost a.1 a.2) (k : ℕ) (s : S) :
    ∫⁻ ω, cost (run F s ω k) (ω k) ∂Measure.infinitePi (fun _ : ℕ => Q) =
      ∫⁻ ω, ∫⁻ w, cost (run F s ω k) w ∂Q ∂Measure.infinitePi (fun _ : ℕ => Q) := by
  have hC : Measurable fun s => ∫⁻ w, cost s w ∂Q := hcost.lintegral_prod_right'
  induction k generalizing s with
  | zero =>
    have h := peel_first Q (F := fun w _ => cost s w)
      (hcost.comp (measurable_const.prodMk measurable_fst))
    refine Eq.trans h ?_
    change ∫⁻ w, ∫⁻ _, cost s w ∂Measure.infinitePi (fun _ : ℕ => Q) ∂Q =
      ∫⁻ _, ∫⁻ w, cost s w ∂Q ∂Measure.infinitePi (fun _ : ℕ => Q)
    simp
  | succ k ih =>
    rw [average_succ Q hF hC]
    simp only [run_succ']
    have h := peel_first Q (F := fun w ω => cost (run F (F s w) ω k) (ω k))
      (hcost.comp (((measurable_run hF k).comp
        ((hF.comp (measurable_const.prodMk measurable_fst)).prodMk measurable_snd)).prodMk
          ((measurable_pi_apply k).comp measurable_snd)))
    rw [h]
    exact lintegral_congr fun w => ih (F s w)

/-- **Comparing a randomized program with a sequence of laws.** The program starts in the state
`e x` with `x` distributed by `ν 0`, and applies `F` with a fresh input in every step. If one step from
`ν k` overshoots `ν (k + 1)` by at most `δ` on every test function between zero and one, then the state
after `k` steps overshoots `ν k` by at most `k δ`. The expected total cost is bounded in the same
way. -/
theorem randomized_program_comparison {X S Ω : Type*} [MeasurableSpace X] [MeasurableSpace S]
    [MeasurableSpace Ω] (Q : Measure Ω) [IsProbabilityMeasure Q] {F : S → Ω → S}
    (hF : Measurable fun a : S × Ω => F a.1 a.2) {cost : S → Ω → ℝ≥0∞}
    (hcost : Measurable fun a : S × Ω => cost a.1 a.2) {e : X → S} (he : Measurable e)
    (ν : ℕ → Measure X) [IsProbabilityMeasure (ν 0)] (δ : ℝ≥0∞) (T : ℕ)
    (hstep : ∀ k < T, ∀ g : S → ℝ≥0∞, Measurable g → (∀ s, g s ≤ 1) →
      ∫⁻ x, ∫⁻ w, g (F (e x) w) ∂Q ∂ν k ≤ (∫⁻ x, g (e x) ∂ν (k + 1)) + δ) :
    let P : Measure (ℕ → Ω) := Measure.infinitePi (fun _ : ℕ => Q)
    let state : S → (ℕ → Ω) → ℕ → S := fun s ω k => Nat.rec s (fun i z => F z (ω i)) k
    (∀ k : ℕ, Measurable fun a : S × (ℕ → Ω) => state a.1 a.2 k) ∧
    (∀ k ≤ T, ∀ g : S → ℝ≥0∞, Measurable g → (∀ s, g s ≤ 1) →
      ∫⁻ x, ∫⁻ ω, g (state (e x) ω k) ∂P ∂ν 0 ≤ (∫⁻ x, g (e x) ∂ν k) + k * δ) ∧
    ∀ (a M : ℝ≥0∞) (h : S → ℝ≥0∞), Measurable h → (∀ s, h s ≤ 1) →
      (∀ s, ∫⁻ w, cost s w ∂Q ≤ a + M * h s) →
      ∫⁻ x, ∫⁻ ω, ∑ k ∈ Finset.range T, cost (state (e x) ω k) (ω k) ∂P ∂ν 0 ≤
        ∑ k ∈ Finset.range T, (a + M * ((∫⁻ x, h (e x) ∂ν k) + k * δ)) := by
  intro P state
  have hP : IsProbabilityMeasure P := by dsimp only [P]; infer_instance
  have hA (g : S → ℝ≥0∞) (hg : Measurable g) (k : ℕ) :
      Measurable fun s => ∫⁻ ω, g (run F s ω k) ∂P :=
    (hg.comp (measurable_run hF k)).lintegral_prod_right'
  have compare (g : S → ℝ≥0∞) (hg : Measurable g) (hg1 : ∀ s, g s ≤ 1) (k : ℕ) :
      ∀ j, j + k ≤ T → ∫⁻ x, ∫⁻ ω, g (run F (e x) ω k) ∂P ∂ν j ≤ (∫⁻ x, g (e x) ∂ν (j + k)) + k * δ := by
    induction k with
    | zero =>
      intro j _
      change ∫⁻ x, ∫⁻ _, g (e x) ∂P ∂ν j ≤ _
      simp
    | succ k ih =>
      intro j hj
      have h1 := hstep j (by omega) (fun s => ∫⁻ ω, g (run F s ω k) ∂P) (hA g hg k) fun s =>
        (lintegral_mono (g := fun _ => 1) fun ω => hg1 _).trans_eq (by simp)
      have h2 := ih (j + 1) (by omega)
      calc ∫⁻ x, ∫⁻ ω, g (run F (e x) ω (k + 1)) ∂P ∂ν j
          = ∫⁻ x, ∫⁻ w, ∫⁻ ω, g (run F (F (e x) w) ω k) ∂P ∂Q ∂ν j :=
            lintegral_congr fun x => average_succ Q hF hg k (e x)
        _ ≤ _ := h1
        _ ≤ (∫⁻ x, g (e x) ∂ν (j + 1 + k)) + k * δ + δ := by gcongr
        _ = _ := by rw [show j + 1 + k = j + (k + 1) by omega]; push_cast; ring
  refine ⟨fun k => measurable_run hF k, fun k hk g hg hg1 => ?_, fun a M h hh hh1 hc => ?_⟩
  · have := compare g hg hg1 k 0 (by omega)
    rwa [zero_add] at this
  · have hm (k : ℕ) : Measurable fun b : S × (ℕ → Ω) => cost (run F b.1 b.2 k) (b.2 k) :=
      hcost.comp ((measurable_run hF k).prodMk ((measurable_pi_apply k).comp measurable_snd))
    calc ∫⁻ x, ∫⁻ ω, ∑ k ∈ Finset.range T, cost (run F (e x) ω k) (ω k) ∂P ∂ν 0
        = ∑ k ∈ Finset.range T, ∫⁻ x, ∫⁻ ω, cost (run F (e x) ω k) (ω k) ∂P ∂ν 0 := by
          have h1 (x : X) : ∫⁻ ω, ∑ k ∈ Finset.range T, cost (run F (e x) ω k) (ω k) ∂P =
              ∑ k ∈ Finset.range T, ∫⁻ ω, cost (run F (e x) ω k) (ω k) ∂P :=
            lintegral_finsetSum _ fun k _ => (hm k).comp (measurable_const.prodMk measurable_id)
          have h2 (k : ℕ) : Measurable fun x => ∫⁻ ω, cost (run F (e x) ω k) (ω k) ∂P :=
            (hm k).lintegral_prod_right'.comp he
          simp only [h1]
          exact lintegral_finsetSum _ fun k _ => h2 k
      _ ≤ _ := Finset.sum_le_sum fun k hk => ?_
    have hk' : k ≤ T := (Finset.mem_range.1 hk).le
    calc ∫⁻ x, ∫⁻ ω, cost (run F (e x) ω k) (ω k) ∂P ∂ν 0
        = ∫⁻ x, ∫⁻ ω, ∫⁻ w, cost (run F (e x) ω k) w ∂Q ∂P ∂ν 0 :=
          lintegral_congr fun x => average_cost Q hF hcost k (e x)
      _ ≤ ∫⁻ x, ∫⁻ ω, a + M * h (run F (e x) ω k) ∂P ∂ν 0 :=
          lintegral_mono fun x => lintegral_mono fun ω => hc _
      _ = a + M * ∫⁻ x, ∫⁻ ω, h (run F (e x) ω k) ∂P ∂ν 0 := by
          have h1 (x : X) : Measurable fun ω => h (run F (e x) ω k) :=
            hh.comp ((measurable_run hF k).comp (measurable_const.prodMk measurable_id))
          have h2 (x : X) : ∫⁻ ω, a + M * h (run F (e x) ω k) ∂P =
              a + M * ∫⁻ ω, h (run F (e x) ω k) ∂P := by
            rw [lintegral_add_left measurable_const, lintegral_const_mul _ (h1 x)]
            simp
          have h3 : Measurable fun x => ∫⁻ ω, h (run F (e x) ω k) ∂P := (hA h hh k).comp he
          simp only [h2]
          rw [lintegral_add_left measurable_const, lintegral_const_mul _ h3]
          simp
      _ ≤ _ := by
          have := compare h hh hh1 k 0 (by omega)
          rw [zero_add] at this
          gcongr

end
end AutoSamplingTheory.TechnicalLemmas.Probability.RandomizedProgram
