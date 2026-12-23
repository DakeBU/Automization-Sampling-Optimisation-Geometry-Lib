# PBPS actual one-step corrector

Issue [#457](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/457) owns the exact corrector change (B.28) in Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1. See the [Statement Seal](../../proof-obligations/pbps-b28/statement-seal.md) and [Source Proof Graph](../../proof-obligations/pbps-b28/source-topology.md).

The literal reflected operator and its coordinate displacement come from `actual_update_components`. The ideal corrector and the perturbation formula come from `actual_corrector_perturbation`. The proof identifies the marginal and reflection pullbacks, the centered constant and complement projection, and hence the two compressed reflection blocks. It uses positive root uniqueness on real L² after zero extension along the same isometry. Inverting the shared centered root then identifies the polar factors. The ideal and perturbation energies are added using the same actual residual. The ranges 0 < ρ < 1 and βη ≤ 1 apply to the exact identity.

The production module hash is `6728e8eb35a2e5eeac1cf453ddb71b2a8a8027bfbea14369a74b6fa7e1a020e2`. Lean 4.33.0 built this module from the pinned dependencies. Independent reviewer `/root/pbps_b28_source_topology` read the whole module at these bytes atop `8192320ff7400436244d3eec64e357d8e5352afc`, checked the source and exact coefficients, and freshly elaborated the module with Lean 4.33.0. Both compiler checks reported only `propext`, `Classical.choice`, and `Quot.sound`. ASTIS forbidden-pattern scan reported zero hits.

The initial direct theorem header triggered an elaborator free-variable error. The sealed literal Prop version preserves the proposition and the source boundary. The proof uses an explicit polar rewrite to avoid Lean choosing the defining equality for substitution, then adds the two equalities by scalar algebra. The compiler-printed decoder input elides the name of the internal proof of the nonnegative time π so the anonymous packet carries no theorem or source identity.

The quantitative residual estimates (B.29)–(B.31), Lyapunov decay, the capped implementation and sampler cost remain open. The full root test entry, Registry and main integration belong to the shared integration lane.

## Focused regression and source review

`lake build Tests.ProximalBPSActualOneStepCorrector` passed on Lean 4.33.0 in 4,017 jobs. Test SHA-256 `ce9c5e712463f25d5eb1a85102f9cc005962c06fe0413d4d238a6b42cae178ae`; final focused build-log SHA-256 `2e1216cafee1bf750b4de9fd767e88c2ed66e4dbcb813bc2d008a96c102bc13c`. The test uses the actual invariant kernel and its observable action. For every centered macroscopic input, it derives that the microscopic residual vanishes and the corrector decreases by exactly the squared norm of that input. The final test types the adjoint between the two actual subspaces and uses a scalar-specific inner-product zero identity.

The [source-blind reconstruction](decoder-result.json) and [independent source review](source-review-result.json) are retained with their input packets. The source-equivalence verdict covers the production statement and full proof under the paper's parameter specialization. That review recorded the preceding consumer attempts separately. The focused regression result above applies to the final test bytes.

The contributor contract, reviewed publication and semantic registry checks passed. Root integration remains serialized.

## Independent checkpoint and reader inspection

Independent verifier `pbps_b28_source_topology` checked the production and test blobs at `65b41d4fb287222c0b2a412f2d9ccb5cb5deec07`, replayed the focused test in 4,017 jobs, matched the fresh focused log and production compile to those exact bytes, and checked the publication binding, semantic registry and forbidden-pattern scan. The ledger records `VERIFIED`.

The desktop preview rendered the source statement, four proof steps, assumptions and dependency provenance. The third Lean step opened and rendered the exact perturbation excerpt at 1280 px without page overflow. The graph check passed and its browser focus showed the declaration's owning module, evidence card, semantic audit and PBPS source correspondence. Module import edges give the actual dependencies `ActualCorrectorPerturbation`, `ActualUpdateComponents` and `L2RealSquareRootUnique`. The Overview receives the (B.28) source mapping. The identity lives on the same operator model, so the conceptual audit found no new Functor edge. The public compile badge still depends on the aggregate gate.

The first full site check identified a snapshot mismatch: the generated reader saw the newly verified working-tree Cell, while the replay ZIP read the earlier committed Cell. Build the reader and replay from the same committed checkpoint.
