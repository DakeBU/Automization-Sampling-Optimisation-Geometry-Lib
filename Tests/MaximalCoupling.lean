import AutoSamplingTheory.TechnicalLemmas.Probability.MaximalCoupling

/-!
# Checks of the maximal coupling

If the two output laws differ by at most `c` on every event, the outputs agree up to an event of
probability `c`. Every other coupling separates the outputs at least as often as the laws differ. For two
biased coins the bound is the difference of the two success probabilities.
-/

namespace MaximalCouplingTest
open MeasureTheory ProbabilityTheory AutoSamplingTheory.TechnicalLemmas.Probability
open scoped ENNReal

/-- A bound for every event gives a bound for the coupling, for every parameter. -/
theorem differ_le {S X Ω₁ Ω₂ : Type*} [MeasurableSpace S] [MeasurableSpace X] [MeasurableSpace Ω₁]
    [MeasurableSpace Ω₂] [StandardBorelSpace X] [StandardBorelSpace Ω₁] [StandardBorelSpace Ω₂]
    (P₁ : Kernel S Ω₁) [IsMarkovKernel P₁] (P₂ : Kernel S Ω₂) [IsMarkovKernel P₂]
    {f₁ : S × Ω₁ → X} {f₂ : S × Ω₂ → X} (hf₁ : Measurable f₁) (hf₂ : Measurable f₂) :
    ∃ Γ : Kernel S (Ω₁ × Ω₂), IsMarkovKernel Γ ∧ Γ.fst = P₁ ∧ Γ.snd = P₂ ∧ ∀ s c,
      (∀ A, MeasurableSet A → P₁ s {ω | f₁ (s, ω) ∈ A} ≤ P₂ s {ω | f₂ (s, ω) ∈ A} + c) →
        Γ s {ω | f₁ (s, ω.1) ≠ f₂ (s, ω.2)} ≤ c := by
  obtain ⟨Γ, hΓ, h₁, h₂, h⟩ := MaximalCoupling.exists_maximal_coupling P₁ P₂ hf₁ hf₂
  exact ⟨Γ, hΓ, h₁, h₂, fun s c hc =>
    (h s).1.trans_le (iSup₂_le fun A hA => tsub_le_iff_left.2 (hc A hA))⟩

/-- The first half of the statement in Section 2.3 of arXiv:2609.06905v1: for every coupling of the two
inputs, the outputs differ with probability at least the difference of their laws on any event. -/
theorem coupling_inequality {X Ω₁ Ω₂ : Type*} [MeasurableSpace X] [MeasurableSpace Ω₁]
    [MeasurableSpace Ω₂] [StandardBorelSpace X] [StandardBorelSpace Ω₁] [StandardBorelSpace Ω₂]
    (ρ : Measure (Ω₁ × Ω₂)) [IsProbabilityMeasure ρ] {f₁ : Ω₁ → X} {f₂ : Ω₂ → X}
    (hf₁ : Measurable f₁) (hf₂ : Measurable f₂) {A : Set X} (hA : MeasurableSet A) :
    ρ.fst {ω | f₁ ω ∈ A} - ρ.snd {ω | f₂ ω ∈ A} ≤ ρ {ω | f₁ ω.1 ≠ f₂ ω.2} := by
  obtain ⟨Γ, -, -, -, h⟩ := MaximalCoupling.exists_maximal_coupling (S := Unit)
    (Kernel.const Unit ρ.fst) (Kernel.const Unit ρ.snd) (hf₁.comp measurable_snd)
    (hf₂.comp measurable_snd)
  obtain ⟨h₁, h₂⟩ := h ()
  calc ρ.fst {ω | f₁ ω ∈ A} - ρ.snd {ω | f₂ ω ∈ A} ≤ Γ () {ω | f₁ ω.1 ≠ f₂ ω.2} :=
        (le_iSup₂_of_le A hA le_rfl).trans h₁.ge
    _ ≤ _ := h₂ ρ rfl rfl

/-- Two coins with success probabilities `q ≤ p` can be tossed together so that the results differ
with probability exactly `p - q`. Here both coins use a uniform random number. -/
theorem coins {p q : ℝ≥0∞} (hqp : q ≤ p) (hp : p ≤ 1) :
    ∃ Γ : Measure (Bool × Bool), IsProbabilityMeasure Γ ∧ Γ {a | a.1 = true} = p ∧
      Γ {a | a.2 = true} = q ∧ Γ {a | a.1 ≠ a.2} = p - q := by
  let B (r : ℝ≥0∞) : Measure Bool := r • Measure.dirac true + (1 - r) • Measure.dirac false
  have hB {r : ℝ≥0∞} (hr : r ≤ 1) : IsProbabilityMeasure (B r) := ⟨by simp [B, add_tsub_cancel_of_le hr]⟩
  have ht (r : ℝ≥0∞) : B r {true} = r := by simp [B]
  have hf (r : ℝ≥0∞) : B r {false} = 1 - r := by simp [B]
  have := hB hp
  have := hB (hqp.trans hp)
  obtain ⟨Γ, hΓ, h₁, h₂, h⟩ := MaximalCoupling.exists_maximal_coupling (S := Unit) (X := Bool)
    (Kernel.const Unit (B p)) (Kernel.const Unit (B q)) (f₁ := Prod.snd) (f₂ := Prod.snd)
    measurable_snd measurable_snd
  refine ⟨Γ (), inferInstance, ?_, ?_, ?_⟩
  · have e := congrArg (fun κ : Kernel Unit Bool => κ () {true}) h₁
    simp only [Kernel.fst_apply' _ _ (measurableSet_singleton true), Kernel.const_apply, ht] at e
    exact e
  · have e := congrArg (fun κ : Kernel Unit Bool => κ () {true}) h₂
    simp only [Kernel.snd_apply' _ _ (measurableSet_singleton true), Kernel.const_apply, ht] at e
    exact e
  · refine (h ()).1.trans (le_antisymm (iSup₂_le fun A hA => ?_) (le_iSup₂_of_le {true} (by simp) ?_))
    · simp only [Kernel.const_apply, Set.ofPred_mem_eq]
      have e (r : ℝ≥0∞) : B r A = r * A.indicator 1 true + (1 - r) * A.indicator 1 false := by
        simp [B, Measure.dirac_apply' _ hA]
      rw [e, e]
      by_cases h1 : true ∈ A <;> by_cases h2 : false ∈ A <;>
        simp [h1, h2, add_tsub_cancel_of_le hp, add_tsub_cancel_of_le (hqp.trans hp)]
      calc 1 = 1 - q + q := (tsub_add_cancel_of_le (hqp.trans hp)).symm
        _ ≤ p - q + (1 - q) + p := add_le_add le_add_self hqp
    · simp only [Kernel.const_apply, Set.mem_singleton_iff]
      exact (congrArg₂ (· - ·) (ht p) (ht q)).ge
end MaximalCouplingTest

#print axioms MaximalCouplingTest.differ_le
#print axioms MaximalCouplingTest.coins
#print axioms MaximalCouplingTest.coupling_inequality
#print axioms AutoSamplingTheory.TechnicalLemmas.Probability.MaximalCoupling.exists_maximal_coupling
