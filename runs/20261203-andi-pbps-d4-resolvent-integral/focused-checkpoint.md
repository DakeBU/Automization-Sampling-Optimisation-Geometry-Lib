# PBPS D.4 scalar integral checkpoint

Source is [Chen–Chewi–Lu–Zhang v1, Appendix D.3, last display of Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Ex10). [Issue #461](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/461) records ownership. The preceding pointwise result is reused from issue #460, with its production file unchanged.

Lean 4.33.0 and pinned Mathlib db584cd6d46c92f209a44c0f1c829460d327499d. `lake build Tests.ProximalBPSResolventRatioIntegral` passed 2,740 jobs. The test instantiates the degenerate interval K=1, then asserts integrability and the logarithmic term for K=2. The axiom trace is propext, Classical.choice and Quot.sound. The exact statement and the six-part reader proof are bound by ASTIS-RT-20261203-PBPSResolventRatioIntegral.

The publication adds a PBPS scalar proof edge for the integral, with the Lean import of the scalar supremum and the Mathlib analysis dependencies. The normalized operator resolvent representation, the operator majorization and the final Loewner-order conclusion remain separate source obligations. There is no conceptual transport corresponding to the elementary rescaling.

The independent reviewer found the source and blind reconstruction equivalent after exposing integrability and checking the endpoint convention. The anti-anchored review checked all six exact excerpts. An independent formal verifier checked the proof commit `a8b0057173178530dc15604bec3a522660f98fa3`, recompiled the module and tests directly, and found zero fake closures in the repository scan of 1,244 Lean files. See the corresponding `VERIFIED` event in `runs/substantive_advances.jsonl`.
