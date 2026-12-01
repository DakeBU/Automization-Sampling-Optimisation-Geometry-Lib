# The observable operator of one reflected PBPS step

The first equality of (B.7) decomposes the observable operator of the actual transition (3.11). For a starting pair `(x,y)`, the auxiliary coordinate becomes `2x−y`. The two conditional branches then either resample the position from its Gibbs law or run the conditional half-turn until time π. [Source](https://arxiv.org/html/2609.06905v1#A2.E7)

The public declaration is `ActualOneStepObservable.actual_one_step_observable`. It uses the same conditional half-turn and transition as `actual_augmented_half_turn_l2`. The proof identifies the Gibbs law of the resampling branch at every auxiliary coordinate and uses invariance of the reflection to transport each representative's almost-everywhere formula. Applying the Hilbert adjoint reverses the order of the factors. The forward law of a general finite-χ² input and the block estimate of Theorem 3.5 still require separate proofs. [Lean source](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualOneStepObservable.lean)

Run `lake build Tests.ProximalBPSActualOneStepObservable` to check both products and the integral formula for their common observable operator. [Test](../../../Tests/ProximalBPSActualOneStepObservable.lean) · [Statement seal](../../paper-contributions/PBPS/actual-one-step-observable-seal.json)
