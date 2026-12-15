# PBPS Lemma D.4 scalar maximum

Issue [#460](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/460) covers the [scalar supremum](https://arxiv.org/html/2609.06905v1#A4.Ex9) in the proof of Lemma D.4. The producer is `ResolventRatioEnvelope.resolvent_ratio_csSup`. See the [Statement Seal](../../proof-obligations/pbps-d4-resolvent/statement-seal.md) and [Source Proof Graph](../../proof-obligations/pbps-d4-resolvent/source-topology.md).

The proof exhibits an admissible maximizer in each case and uses positive cross multiplication to establish its upper-bound property. Mathlib's `IsGreatest.csSup_eq` converts the attained maximum to the source's supremum. The direct consumer is the scalar resolvent integral in [the next display](https://arxiv.org/html/2609.06905v1#A4.Ex10). The operator resolvent integral and logarithmic Loewner estimate remain open.

`lake build Tests.ProximalBPSResolventRatioEnvelope` passed in 996 jobs on Lean 4.33.0. The test exercises t=0, t=1, t=K>1 and the singleton K=1 at t>1. Exact numerals in the last two specializations are normalized after rewriting with the theorem. Axiom inspection reported only `propext`, `Classical.choice`, and `Quot.sound`. The full repository forbidden-closure scan returned zero hits.

- SHA-256 of the theorem module `ac463ba3fac482800cb7f8dac2735c3107a354fc29f73c796c75f5909125429f`
- SHA-256 of the final test module `8e5c56b445ab6b100c68284a02941f529649719cad8399d7a7053674a5d399fe`
- SHA-256 of the focused build log `efdcbbcef93263efd8fc8961b7779564492aaef326fd11dcb043670474e52e59`

The [source-blind reconstruction](decoder-result.json) and [independent source review](source-review-result.json) are bound to the current production code, source and reader lesson. The source review covers this exact scalar proof step.

Independent verifier `pbps_d4_source_only` matched the production and test bytes of `925691e291e2df2b91ae40425b9e25d457cdb0ac`, built the focused test in 996 jobs and ran fresh Lean checks on both files. The ledger records `VERIFIED`.

The Underlying Lean Graph receives the standalone module and exact statement with its source correspondence and semantic audit. The Overview contribution is a source binding to the scalar proof step. The original-number row still leaves the operator comparison open. The conceptual audit found no Functor edge. The independent source review also verified the render order and all three folded proof excerpts. The final test root import and Registry integration belong to the shared stabilization lane.
