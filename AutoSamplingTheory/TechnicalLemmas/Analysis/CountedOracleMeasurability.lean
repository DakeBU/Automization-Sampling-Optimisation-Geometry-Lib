/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.TechnicalLemmas.Analysis.QuadraticRegularizationOracle
import Mathlib.MeasureTheory.MeasurableSpace.Embedding
import Mathlib.MeasureTheory.MeasurableSpace.Instances

/-! A measurable execution interface for the existing finite adaptive
interpreter. This supplies an abstract ingredient of the common capped run
used in Zhou–Suzuki, arXiv:2611.05813v1 §2.2 and §7.3 (CC BY 4.0). -/

namespace AutoSamplingTheory.TechnicalLemmas.Analysis.CountedOracleMeasurability

open MeasureTheory

/-- The full tagged run record is jointly measurable in the oracle parameter
and initial state. Only an oracle call consumes one unit of fuel. -/
theorem measurable_run_with_parameter_and_count_le {Θ S Q A X : Type*}
    [MeasurableSpace Θ] [MeasurableSpace S] [MeasurableSpace Q]
    [MeasurableSpace A] [MeasurableSpace X]
    (next : S → X ⊕ Q) (update : S → Q → A → S) (reply : Θ → Q → A)
    (hnext : Measurable next)
    (hupdate : Measurable (fun z : S × Q × A ↦ update z.1 z.2.1 z.2.2))
    (hreply : Measurable (fun z : Θ × Q ↦ reply z.1 z.2))
    (fuel : ℕ) :
    let obs := fun z : Θ × S ↦
      let r := QuadraticRegularizationOracle.run next update (reply z.1) fuel z.2
      ((r.1.1, (Equiv.optionEquivSumPUnit X r.1.2 : X ⊕ PUnit)), r.2)
    Measurable obs ∧ ∀ z, (obs z).2 ≤ fuel := by
  let T := Θ × S
  let R := (S × (X ⊕ PUnit)) × ℕ
  let obs (k : ℕ) (z : T) : R :=
    let r := QuadraticRegularizationOracle.run next update (reply z.1) k z.2
    ((r.1.1, Equiv.optionEquivSumPUnit X r.1.2), r.2)
  change Measurable (obs fuel) ∧ ∀ z, (obs fuel z).2 ≤ fuel
  let split := MeasurableEquiv.prodSumDistrib T X Q
  have hLeft (z : T) (x : X) : split (z, Sum.inl x) = Sum.inl (z, x) := rfl
  have hRight (z : T) (q : Q) : split (z, Sum.inr q) = Sum.inr (z, q) := rfl
  have hDecision : Measurable (fun z : T ↦ split (z, next z.2)) :=
    split.measurable.comp (measurable_id.prodMk (hnext.comp measurable_snd))
  let halt (z : T × X) : R := ((z.1.2, Sum.inl z.2), 0)
  let exhausted (z : T × Q) : R := ((z.1.2, Sum.inr PUnit.unit), 0)
  have hHalt : Measurable halt :=
    (measurable_fst.snd.prodMk (measurable_inl.comp measurable_snd)).prodMk measurable_const
  have hExhausted : Measurable exhausted :=
    (measurable_fst.snd.prodMk measurable_const).prodMk measurable_const
  let assemble (g : T × Q → R) (z : T) : R :=
    Sum.elim halt g (split (z, next z.2))
  have hAssemble {g : T × Q → R} (hg : Measurable g) : Measurable (assemble g) :=
    (hHalt.sumElim hg).comp hDecision
  let advance (z : T × Q) : T :=
    (z.1.1, update z.1.2 z.2 (reply z.1.1 z.2))
  have hAdvance : Measurable advance :=
    measurable_fst.fst.prodMk (hupdate.comp (measurable_fst.snd.prodMk
      (measurable_snd.prodMk (hreply.comp (measurable_fst.fst.prodMk measurable_snd)))))
  let increment (r : R) : R := (r.1, r.2 + 1)
  have hIncrement : Measurable increment :=
    measurable_fst.prodMk ((measurable_of_countable (fun k : ℕ ↦ k + 1)).comp measurable_snd)
  have hZero : obs 0 = assemble exhausted := by
    funext z
    cases hz : next z.2 <;>
      (conv_lhs => dsimp only [obs]; rw [QuadraticRegularizationOracle.run, hz]) <;>
      simp [assemble, halt, exhausted, hz, hLeft, hRight]
  have hSucc (k : ℕ) : obs (k + 1) = assemble (increment ∘ obs k ∘ advance) := by
    funext z
    cases hz : next z.2 <;>
      (conv_lhs => dsimp only [obs]; rw [QuadraticRegularizationOracle.run, hz]) <;>
      simp [obs, assemble, halt, increment, advance, hz, hLeft, hRight]
  induction fuel with
  | zero =>
    rw [hZero]
    refine ⟨hAssemble hExhausted, ?_⟩
    intro z
    cases hz : next z.2 <;> simp [assemble, halt, exhausted, hz, hLeft, hRight]
  | succ k ih =>
    rw [hSucc]
    refine ⟨hAssemble (hIncrement.comp (ih.1.comp hAdvance)), ?_⟩
    intro z
    cases hz : next z.2 with
    | inl x => simp [assemble, halt, hz, hLeft]
    | inr q =>
      simpa [assemble, increment, hz, hRight] using Nat.succ_le_succ (ih.2 (advance (z, q)))

end AutoSamplingTheory.TechnicalLemmas.Analysis.CountedOracleMeasurability
