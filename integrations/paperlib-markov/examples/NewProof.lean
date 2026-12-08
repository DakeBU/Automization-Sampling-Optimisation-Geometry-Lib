import SamplinglibMarkov

open MeasureTheory ProbabilityTheory SamplinglibIntake.AtomicReversal

-- A downstream proof with both stationary directions available in the same environment.
example {S : Type*} [MeasurableSpace S] [MeasurableSingletonClass S] [Countable S]
    {π : Measure S} [SigmaFinite π] {K : Kernel S S} [IsMarkovKernel K] (h : K.Invariant π) :
    IsMarkovKernel (backward K π) ∧ (backward K π).Invariant π :=
  ⟨markov h, invariant h⟩
