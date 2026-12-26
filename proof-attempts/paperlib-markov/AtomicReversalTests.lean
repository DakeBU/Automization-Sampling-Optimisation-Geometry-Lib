import AtomicReversal
import AutoSamplingTheory.ExampleCases.DiscreteSampling.OrderedHeatBath

/-! Regression tests. The first is a concrete consumer, not an arbitrary
reversibility hypothesis: the proof gets its chain and stationary probability
from the library's actual ordered two-bit conditional-update sweep. The second
test guards the chosen values on null and infinite atoms independently. -/
open MeasureTheory ProbabilityTheory
open scoped ENNReal ProbabilityTheory
open SamplinglibIntake.AtomicReversal

namespace SamplinglibIntake.AtomicReversalTests

theorem stationarySweepDiffersFromBackward :
    ∃ (π : Measure (Bool × Bool)) (K : Kernel (Bool × Bool) (Bool × Bool)),
      IsProbabilityMeasure π ∧ IsMarkovKernel K ∧ K.Invariant π ∧
      IsMarkovKernel (backward K π) ∧ (backward K π).Invariant π ∧
      backward (backward K π) π = K ∧ backward K π ≠ K := by
  obtain ⟨hπ, hpos, hP, hQ, _, _, _, _, _, hi, hn⟩ :=
    AutoSamplingTheory.ExampleCases.DiscreteSampling.OrderedHeatBath.ordered_heat_bath_invariant_not_reversible
  let _ := hπ
  let _ := hP
  let _ := hQ
  refine ⟨_, _, hπ, inferInstance, hi, markov hi, invariant hi,
    Kernel.ext fun x => involution_on_positive hi (hpos x), ?_⟩
  intro he
  apply hn
  apply (reversible_iff_fixed_on_positive hi).2
  intro x _
  rw [he]

example {S : Type*} [MeasurableSpace S] [Countable S] [MeasurableSingletonClass S]
    (K : Kernel S S) (π : Measure S) (x : S) (hx : π {x} = 0 ∨ π {x} = ∞) :
    backward K π x = Measure.dirac x := by
  rcases hx with zero | infinite <;> simp [backward, Kernel.ofFunOfCountable, *]

#print axioms SamplinglibIntake.AtomicReversal.flux
#print axioms SamplinglibIntake.AtomicReversal.markov
#print axioms SamplinglibIntake.AtomicReversal.invariant
#print axioms SamplinglibIntake.AtomicReversal.involution_on_positive
#print axioms SamplinglibIntake.AtomicReversal.reversible_iff_fixed_on_positive
#print axioms stationarySweepDiffersFromBackward

end SamplinglibIntake.AtomicReversalTests

