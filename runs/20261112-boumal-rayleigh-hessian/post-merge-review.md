# Boumal §5.5 Rayleigh Hessian closeout

[PR #409](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/pull/409) merged at `b4cb5bfb0df9773b22c61dea498bd41d3a3ec9e8`, with reviewed head `7af0fd95a17dd13e7510298ec602f7d84804a87e`. Closeout is coordinated in [issue #453](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/453).

## Independent post-merge review and Exposition Seal

Reviewer `/root/boumal518_purification` accepted scoped purification and the Exposition Seal at `a69108ab41842c6ebc67a83d43b9114246eb2eab`, subject to rendered site and graph checks. The reviewer checked the author PDF (2023 annotated pre-publication snapshot, printed p. 96 / PDF p. 112), the five declarations, the tests, both source items and their lesson units, and the pinned source topology. These inputs, the semantic records, the sphere gradient parents, and the compiler pins match the merged version. The reviewer reused the original independent source/compiler and decoder results. This closeout adds a current-snapshot review, with no claim of a fresh blind reconstruction.

The compressed reading route expands to these [source regions](../../proof-obligations/boumal-exercise-5-18/source-topology.md) and exact leaves in `AutoSamplingTheory.TechnicalLemmas.Geometry.SphereRayleighHessian`.

| Source | Lean leaf | Mathematical step |
| --- | --- | --- |
| H1 | `halfRayleighGradientExtension` | Extend the sphere gradient by the ambient polynomial. |
| H2 | `halfRayleighTangentHessian` | Restrict the derivative's input and project its output to the tangent plane. |
| H3 | `sphere_half_rayleigh_gradient_pairing` | Identify the true restriction differential using the inclusion and the induced metric. |
| H4 | `sphere_half_rayleigh_tangent_hessian_apply` | Differentiate the extension, remove the normal term, and evaluate the tangent form. The private `half_rayleigh_gradient_extension_derivative` supplies genuine differentiability. |
| X | `sphere_half_rayleigh_second_order_stationary_min` | Translate stationarity to the eigenvector equation, identify the gap with the Hessian form on the tangent component of a comparison point, then compare normalized eigenvectors. |

H3 supplies the source interpretation of stationarity. X directly calls H4. The review found the sole module import supplies a real dependency, the private derivative is called, and each public definition or theorem has a separate mathematical role. Mathlib's implication from minimum to eigenvector has a different direction from the terminal result. The explicit formula for the normal projector recovers the expanded source expression. The current reader's assumption ledgers preserve the scope of each move.

The sealed source case is the half-normalized quadratic for a symmetric operator on the unit sphere in a finite-dimensional real Euclidean space, with its induced metric. Global optimality and least-eigenvalue attainment follow from stationarity and nonnegative tangent Hessian, including the one-dimensional case. The three broader analytic interfaces retain their recorded domain differences and exact source specializations. General Corollary 5.16, general second-order sufficiency, and Chapter 5 remain open.

Reviewed SHA-256 inputs:

| Input | SHA-256 |
| --- | --- |
| `AutoSamplingTheory/TechnicalLemmas/Geometry/SphereRayleighHessian.lean` | `e9143f2f81001cc2932762161ff30d290d584fe9ea4d0dcf70df1b8111c1c7a3` |
| `Tests/Shared/SphereRayleighHessian.lean` | `3a9343891618bf60c18480c607eeb28bbbf9acb8bc205a318bdce984231f798a` |
| `website/content/declaration_lessons/sphere-rayleigh-hessian.json` | `ce45ecd3d3e95a7753cb2743023e7cd048bb222510e017749bc58686d72bfaa7` |
| `website/content/publications/sphere-rayleigh-hessian.json` | `6c697ed170f04e6da58392bb94866311ae0bab2bab93c9c028cb489ba4d5ee66` |
| `proof-obligations/boumal-exercise-5-18/source-topology.md` | `25553366991ca4c45d7614394d02d93b8ca30eb8ee9b92673d1237ba387fe109` |
| `research-wiki/semantic-roundtrip/audits/boumal-rayleigh-hessian.json` | `835280e9343862fe4c0cec3ca561f414261678213010cf5373984585ff527c5a` |

## Build and reader evidence

- Fresh focused `lake build Tests.Shared.SphereRayleighHessian` passed 2,686 jobs. The three theorem traces listed only `propext`, `Classical.choice` and `Quot.sound`. Root `Tests.lean` imports this module. The [main formalization workflow](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/actions/runs/46676869145) passed the full Lean, Tests and ASTIS consistency gate at `a69108ab4`.
- [Main site deployment](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/actions/runs/46676867887) succeeded. The deployed Exercise 5.18 section rendered six MathJax blocks without reported math errors. The exact Lean statement and proof were initially folded, and the proof opened to the orthogonal-decomposition code.
- The local site build and `graph-check --cell` for all five cells succeeded. The live focused exercise graph showed the selected exact theorem and its owning module, with five nodes and four edges. Lean ownership, source correspondence and audit overlays retain their separate meanings. No new Functor edge is introduced.
