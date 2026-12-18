import AutoSamplingTheory.TechnicalLemmas.Probability.RandomizedProgram

/-!
# Checks of the comparison of a program with a chain

A device that breaks with a small probability in every step is compared with a device that never breaks.
-/

namespace RandomizedProgramTest
open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.TechnicalLemmas.Probability
open scoped ENNReal

#print axioms RandomizedProgram.randomized_program_comparison

open Classical in
/-- In every step an independent input `ω i` breaks the device if it lies in `A`. After `T` steps the
device is broken with probability at most `T Q(A)`. The chain of the comparison never leaves the working
state. -/
theorem broken_by_time {Ω : Type*} [MeasurableSpace Ω] (Q : Measure Ω) [IsProbabilityMeasure Q]
    {A : Set Ω} (hA : MeasurableSet A) (T : ℕ) :
    Measure.infinitePi (fun _ : ℕ => Q)
      {ω | (Nat.rec true (fun i s => if ω i ∈ A then false else s) T : Bool) = false} ≤ T * Q A := by
  let F : Bool → Ω → Bool := fun s w => if w ∈ A then false else s
  have hF : Measurable fun a : Bool × Ω => F a.1 a.2 :=
    Measurable.ite (measurable_snd hA) measurable_const measurable_fst
  have hstep : ∀ k < T, ∀ g : Bool → ℝ≥0∞, Measurable g → (∀ s, g s ≤ 1) →
      ∫⁻ _, ∫⁻ w, g (F true w) ∂Q ∂Measure.dirac () ≤ (∫⁻ _, g true ∂Measure.dirac ()) + Q A := by
    intro _ _ g hg hg1
    rw [lintegral_const, lintegral_const, measure_univ, mul_one, mul_one]
    calc ∫⁻ w, g (F true w) ∂Q ≤ ∫⁻ w, g true + A.indicator 1 w ∂Q := by
          refine lintegral_mono fun w => ?_
          by_cases h : w ∈ A
          · rw [Set.indicator_of_mem h]
            exact (hg1 _).trans le_add_self
          · simp [F, h]
      _ = g true + Q A := by
          rw [lintegral_add_left measurable_const, lintegral_indicator_one hA]
          simp
  have h := (RandomizedProgram.randomized_program_comparison Q hF (cost := fun _ _ => 0) measurable_const
    (e := fun _ : Unit => true) measurable_const (fun _ => Measure.dirac ()) (Q A) T hstep).2.1 T le_rfl
    (fun s => if s = false then 1 else 0) (measurable_of_countable _) (fun s => by split_ifs <;> simp)
  have hm : MeasurableSet {ω : ℕ → Ω | (Nat.rec true (fun i s => if ω i ∈ A then false else s) T : Bool) =
      false} := by
    have h1 := (RandomizedProgram.randomized_program_comparison Q hF (cost := fun _ _ => 0) measurable_const
      (e := fun _ : Unit => true) measurable_const (fun _ => Measure.dirac ()) (Q A) T hstep).1 T
    exact (h1.comp (measurable_const (a := true) |>.prodMk measurable_id)) (measurableSet_singleton false)
  rw [← lintegral_indicator_one hm]
  simpa [Set.indicator, F] using h

end RandomizedProgramTest
