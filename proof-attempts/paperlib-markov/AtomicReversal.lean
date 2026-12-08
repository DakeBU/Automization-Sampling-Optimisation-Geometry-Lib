/-
Copyright (c) 2026 The PaperLib contributors and the Samplinglib contributors.
Released under Apache 2.0 license as described in the file LICENSE.

Adaptation of Google DeepMind's formal-papers, commit
e40841e338ca701766205118b02a9f4339ceef94,
PaperLib/Probability/MarkovChain/TimeReversal.lean (lines 67–230).
Changes: isolated the atomic construction on Lean 4.33, removed TauCeti
dependencies, derived the singleton sum from Mathlib's bind integral and
reused Samplinglib's atomic-to-setwise reversibility theorem.
-/
import AutoSamplingTheory.TechnicalLemmas.Probability.KernelReversibility
import Mathlib.MeasureTheory.Measure.WithDensity

/-!
# Countable time reversal: compatibility port, not a published library theorem

If the stationary mass at x is finite and positive, divide the flow from y to
x by that mass. Otherwise choose the Dirac row at x. Under stationarity and
sigma-finiteness, incoming flow at a null atom vanishes term by term; no
strict positivity assumption is needed for reversibility on the support.
No trajectory law, convergence rate, general-state disintegration, or
reversibility of an arbitrary stationary chain is asserted.
-/
noncomputable section
open MeasureTheory ProbabilityTheory
open scoped ENNReal
namespace SamplinglibIntake.AtomicReversal

variable {S : Type*} [MeasurableSpace S] [Countable S] [MeasurableSingletonClass S]

/-- At both zero and infinite atoms use the source's Dirac fallback. -/
def backward (κ : Kernel S S) (π : Measure S) : Kernel S S :=
  Kernel.ofFunOfCountable fun x =>
    if 0 < π {x} ∧ π {x} < ∞ then
      (π {x})⁻¹ • Measure.count.withDensity (fun y => π {y} * κ y {x})
    else Measure.dirac x

private theorem backward_singleton {κ : Kernel S S} {π : Measure S} {x : S}
    (hx : 0 < π {x} ∧ π {x} < ∞) (y : S) :
    backward κ π x {y} = (π {x})⁻¹ * (π {y} * κ y {x}) := by
  simp [backward, Kernel.ofFunOfCountable, hx,
    withDensity_apply _ (measurableSet_singleton y)]

private theorem incoming {κ : Kernel S S} {π : Measure S}
    (h : κ.Invariant π) (x : S) :
    ∑' y : S, π {y} * κ y {x} = π {x} := by
  have H := congrArg (fun m : Measure S => m {x}) h.def
  rw [Measure.bind_apply (measurableSet_singleton x) κ.aemeasurable, lintegral_countable'] at H
  simpa only [mul_comm] using H

/-- The stationary flux for the reversed transition x→y equals that for y→x. -/
theorem flux {κ : Kernel S S} {π : Measure S} [SigmaFinite π]
    (h : κ.Invariant π) (x y : S) :
    π {x} * backward κ π x {y} = π {y} * κ y {x} := by
  have ht : π {x} < ∞ := measure_singleton_lt_top
  rcases eq_zero_or_pos (π {x}) with h0 | hp
  · rw [h0, zero_mul]
    exact ((ENNReal.tsum_eq_zero.mp ((incoming h x).trans h0)) y).symm
  · rw [backward_singleton ⟨hp, ht⟩, ← mul_assoc,
      ENNReal.mul_inv_cancel hp.ne' ht.ne, one_mul]

/-- All reversed rows have mass one, even when the forward kernel is not assumed Markov. -/
theorem markov {κ : Kernel S S} {π : Measure S} [SigmaFinite π]
    (h : κ.Invariant π) : IsMarkovKernel (backward κ π) := by
  refine ⟨fun x => ⟨?_⟩⟩
  have ht : π {x} < ∞ := measure_singleton_lt_top
  rcases eq_zero_or_pos (π {x}) with h0 | hp
  · simp [backward, Kernel.ofFunOfCountable, h0]
  · simp [backward, Kernel.ofFunOfCountable, hp, ht, lintegral_count,
      incoming h x, ENNReal.inv_mul_cancel hp.ne' ht.ne]

/-- With a Markov forward kernel the backward kernel preserves the same measure. -/
theorem invariant {κ : Kernel S S} [IsMarkovKernel κ] {π : Measure S}
    [SigmaFinite π] (h : κ.Invariant π) : (backward κ π).Invariant π := by
  apply Measure.ext_of_singleton
  intro y
  rw [Measure.bind_apply (measurableSet_singleton y) (backward κ π).aemeasurable,
    lintegral_countable']
  have row : ∑' x : S, κ y {x} = 1 := by
    simpa only [Set.indicator_univ, measure_univ] using
      Measure.tsum_indicator_apply_singleton (κ y) Set.univ MeasurableSet.univ
  calc
    ∑' x : S, backward κ π x {y} * π {x}
        = ∑' x : S, π {y} * κ y {x} := tsum_congr fun x => (mul_comm ..).trans (flux h x y)
    _ = π {y} := by rw [ENNReal.tsum_mul_left, row, mul_one]

/-- Dividing the dual flux once more recovers the forward row where the
stationary atom is positive; no forward Markov assumption is required. -/
theorem involution_on_positive {κ : Kernel S S} {π : Measure S} [SigmaFinite π]
    (h : κ.Invariant π) {x : S} (hp : 0 < π {x}) :
    backward (backward κ π) π x = κ x := by
  have ht : π {x} < ∞ := measure_singleton_lt_top
  apply Measure.ext_of_singleton
  intro y
  rw [backward_singleton ⟨hp, ht⟩, flux h y x, ← mul_assoc,
    ENNReal.inv_mul_cancel hp.ne' ht.ne, one_mul]

/-- Fixed-point characterization on positive atoms. No assertion about the
forward row at a null atom follows from stationary flux. -/
theorem reversible_iff_fixed_on_positive {κ : Kernel S S} {π : Measure S}
    [SigmaFinite π] (h : κ.Invariant π) :
    κ.IsReversible π ↔ ∀ x : S, 0 < π {x} → backward κ π x = κ x := by
  constructor
  · intro hr x hp
    apply Measure.ext_of_singleton
    intro y
    have bal := hr (measurableSet_singleton x) (measurableSet_singleton y)
    simp only [lintegral_singleton] at bal
    have ht : π {x} < ∞ := measure_singleton_lt_top
    rw [backward_singleton ⟨hp, ht⟩, mul_comm (π {y}), ← bal,
      mul_comm (κ x {y}), ← mul_assoc, ENNReal.inv_mul_cancel hp.ne' ht.ne, one_mul]
  · intro hf
    apply AutoSamplingTheory.TechnicalLemmas.Probability.KernelReversibility.isReversible_of_singleton_balance
    intro x y
    rw [← flux h x y]
    rcases eq_zero_or_pos (π {x}) with h0 | hp
    · simp [h0]
    · rw [hf x hp]

end SamplinglibIntake.AtomicReversal

