# External Lean And Textbook Reference Cards

Memory cards for Mathlib, external Lean projects, and textbooks used as
references or port sources.  These are not local proof certificates;
a theorem becomes callable only after ASTIS owns a compiled Lean
declaration for it.

## Active References

| Reference | Card | Role |
|---|---|---|
| Mathlib | `mathlib.md` | primary local API and upstream target |
| Google DeepMind / The PaperLib contributors | [Markov-chain intake](../../integrations/paperlib-markov/README.md) | Complete pinned subtree index; opt-in, attributed Lean 4.33 compatibility subset; upstream axioms and conceptual correspondences are not project-owned proofs. |
| Chewi Log-Concave Sampling | `log-concave-sampling-notes.md` | primary roadmap for `ASTIS-CHEWI-001` |
| `YuanheZ/lean-stat-learning-theory` | `lean-stat-learning-theory.md` | probability/statistics porting style and reusable proof patterns |
| `auto-res/lean-rademacher` | `lean-rademacher.md` | Rademacher and empirical-process reference patterns |
| `junwei-lu/Lean-Asymptotic-Statistical-Theory` | `lean-asymptotic-statistical-theory.md` | hypothesis audit, dependency graph, Gaussian/Prekopa-style `ForMathlib` reference |
| `facebookresearch/atlas-lean` v1 | `atlas-v1.md` | pinned external declaration memory across 26 textbooks; route candidate search and port provenance |

## Prove2Me: sampling reuse pilot (2026-12-01)

The [public Formalpedia snapshot](https://github.com/prove2me/formalpedia/tree/22c157a4124cae346929f3f8ef86a31c3c0e63f2)
is discovery evidence, not a Samplinglib certificate. Its relevant environment
is Lean 4.33.1 / Mathlib `0df444a`; keep Samplinglib on its own pin. A scout
can search **filenames** with `git ls-tree -r --name-only REV -- envs` on a
shared metadata-only mirror, then fetch just the matched statements and
solutions. Do not run full-content grep on a blobless million-file export.
Share the pinned hits; each collaborator need not build another mirror.

| Zhou–Suzuki lower-bound target | Public evidence | Where to start |
|---|---|---|
| [Theorem 8: one warm sample](https://prove2.me/theorems/c94990d0-d0aa-4dc1-8f8f-5d056b3cbd2b) | [Accepted solution](https://prove2.me/submissions/2e820665-506a-4e64-8770-8279365a2ce6); 7 direct theorem imports | Inspect the warm algorithm, stopped query count, hard family and Lemmas 7.1–7.4 before attempting a port. |
| [Theorem 9: smooth LSI lower bound](https://prove2.me/theorems/9d7e4e23-2fe1-504c-ad48-703f30b434a8) | [Accepted solution](https://prove2.me/submissions/8e171e3d-de4a-4b08-af06-7ae08d91323a); 6 direct theorem imports | Its rescaling argument uses TV contraction under a measurable map. [Our checked adapter](../../proof-attempts/slc-lsi/TVMapReuseProbe.lean) calls the existing general Markov-kernel contraction, not a new wrapper. Transfer of stopping times and expected queries is separate. |

These are **lower** bounds, not Chen–Chewi–Lu–Zhang's PBPS upper bound.
Theorem 8's statement/first-solution creation timestamps are Nov 11/28;
Theorem 9's are Nov 29/30. These are platform timestamps, not human or
compute hours. The export also contains [a different log-concave sampling
lemma](https://prove2.me/theorems/197eeee7-7d80-4b29-91be-d7ea006992ad)
whose source explicitly credits the existing OpenAI Lean proof. A name scan
of this snapshot did not identify the PBPS main theorem; it cannot exclude
alternate names, unpublished missions or excluded material.

For the distinct PBPS route, the [order-two initialization probe](../../proof-attempts/pbps/RenyiAugmentationProbe.lean)
uses the pinned Mathlib RN identity directly. Neither probe registers an
external result, closes a full paper or transfers TV accuracy to unbounded cost.
