# The actual augmented half-turn on joint L²

The module realizes equation (A.9) for the same conditional transition used in the reflected PBPS step (3.11). For a fixed auxiliary coordinate, it samples a new position from the actual conditional half-turn. The resulting joint kernel is reversible and its operator is a self-adjoint Markov contraction. [Source](https://arxiv.org/html/2609.06905v1#A1.E9)

The public declaration is `AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedHalfTurnL2.actual_augmented_half_turn_l2`. It reuses three formal parents.

- `actual_augmented_kernel_invariant` supplies the path, the conditional kernel, its disintegration and the formula for the reflected step.
- `retained_coordinate_isReversible` integrates conditional detailed balance over the retained coordinate.
- `invariant_kernel_l2_operator` realizes the joint kernel and gives self-adjointness from detailed balance.

The private coordinate-change lemma transports both endpoints of a transition through a measurable equivalence. The theorem then identifies the fibre integral for each real L² representative almost everywhere. The adjoint density update for the full reflected step and the block contraction in Theorem 3.5 remain open.

Run `lake build Tests.ProximalBPSActualAugmentedHalfTurnL2` for the test that extracts both transition formulas together. The compiled proof, frozen statement and independent review are available in the same checkout. [Lean source](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAugmentedHalfTurnL2.lean) · [Statement seal](../../paper-contributions/PBPS/actual-augmented-half-turn-l2-seal.json) · [Review](../../../runs/semantic-roundtrip/ASTIS-REVIEW-result-20261201-c.json)
