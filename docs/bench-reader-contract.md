# Bench reader and evaluation contract

Owner-directed refinement, 2026-11-05. This extends the current Bench Goal; it
does not create another Goal or certify a theorem, model score or evaluation
backend. Canonical questions, families, splits and source reviews are unchanged.

## Navigation and reading depth

Write public Bench questions, proofs, rubrics and UI text in English, including
interactive prompts and optional Lean explanations. Use examples from sampling,
optimisation, and geometry; apply the shared [Samplinglib reader standard](contributor-codex-contract.md#2-reader-standard-chapter-13-is-the-reference).

- Public name: **Sampling-Optimisation-Geometry-Bench**. Keep existing URLs and
  machine identifiers compatible. SamplingBench, OptimisationBench and
  GeometryBench are three views of the same catalog. Riemannian and other shared
  tasks may cross-list; global counts deduplicate core/family identity.
- Libraries and Benchmarks are peer sidebar sections. Lean Graph and Functor
  Hypergraph have immediate visible links, not names buried in project utilities.
- Landing pages show a small number of visual choices and short captions. Move
  coverage matrices, protocol details and downloads to disclosures or focused
  pages. Search/pagination changes presentation only; every task remains reachable.
- Preserve complete reviewed assumptions, statements, formula proofs, adjacent
  folded exact Lean, source, test and graph links in the task/reader drill-down.
  Never shorten gold answers or alter review/status data for cosmetic reasons.
- Check expanded proofs at phone and desktop widths with MathJax loaded. Wrap
  whole terms at top-level relations before considering horizontal scrolling.
  Keep grouping, quantifier order, indices, signs and restrictions intact;
  preserve a scrollable fallback for indivisible expressions. Test the
  rendered token sequence against the reviewed mathematics, not just screenshots.
- Navigation SVGs are original schematic illustrations, not proof certificates.
  Actual formal structure, source-proof overlays and conceptual mechanisms keep
  their distinct evidence meanings in the real graph views.

On QA pages, lead with the question identity and a local reading index. State
the objects, notation and hypotheses before the derivation; keep the reviewed
proof, rubric and optional Lean within that question. For paired questions,
say which mathematical obligations the fixed proposition checks and which
prose reasoning it does not. Use an adjacent step correspondence when the
Lean route differs from the written proof. Show primary references with their
actual edition and location; distinguish attribution, external Mathlib calls,
owned proofs and comparison-only graph links. A proof, compiler check,
independent alignment review, native acceptance and measured result are
different claims.

## What the benchmark must measure

### Find the proof before scoring the answer

The proof finder is a **reader** of the registered compiler snapshots, never
an extra model input. Start with a mathematical question. Trace a consumer to
an ingredient, open the exact declaration at each hop, then check the
hypotheses in the linked solution. A search miss means only "no directed path
in this selection". Do not infer independence, necessity or equivalence. The
global library map has its own arrow convention; never splice name scans,
imports, different snapshots or conceptual parallels into a compiler path.

For each selected hop, show the reader the literal reference inside the
consumer proof when available. Match the entire name or a compatible suffix
after the outer statement assignment, excluding strings and comments.
Preserve file line numbers and link them only on the source revision that
supplied the declaration. Keep verbatim Lean folded beside it. These are
navigation hints, **not** compiler-resolved source spans: no textual match
can create an edge or disprove an implicit use. On a path change discard
the previous highlight, including on back/forward navigation.

Test the reader on a positive multi-hop route, a negative comparison, an
exact source jump and a small screen. For evaluation, separate whether a solver
used the protocol, saw the relevant edges, and submitted a correct first final.
Report missing trials separately. Public worked examples cannot measure unseen
generalization or the causal effect of a visual aid. Compare
[LeanDojo's premise selection](https://arxiv.org/abs/2306.15626) and
[Terminal-Bench's agent evaluations](https://www.tbench.ai/): retrieving
evidence and solving a task are distinct outcomes.

### Knowledge, reasoning and tools

The intended tasks test domain knowledge, mathematical reasoning and Agentic Lean
proof work, not merely familiarity with an interface. NL and Lean views retain
separate levels and scoring. L1–L5 is provisional until empirical calibration.
No easy filler, fabricated research answers or import-distance difficulty.

Readiness must be visible. At this checkpoint, prose run recording requires
mathematical human assessment; native Harbor executes Graph JSON tasks; trusted
Lean references compile. These do not supply a safe arbitrary-submission Lean
evaluator or measured agent performance. The Goal next requires an actually tested
isolated fixed-target Lean environment with faithful target/axiom checks, useful
compiler interaction, resource/network bounds and full failure accounting. An
initial supported submission subset must state its restrictions, not claim full
Lean-language or security coverage. Do not execute model Lean on the host.

Real model runs must record model/version, prompts, retrieval/tools, attempts,
resources, raw responses, grading and failures. Oracle/nop software fixtures are
not model scores. Public-dev families are not held-out tests; answers and verifier
material stay outside prompt-only packages. Keep restricted ATLAS material out.

## Acceptance and maintenance

Build the existing static site; do not introduce a disconnected frontend or
another manually maintained theorem-status list. Collection membership comes
from website/content/bench_navigation.json and the canonical eight-domain catalog.
Lower Bounds is one cross-cutting domain within SamplingBench and
OptimisationBench, not a fourth portal or a second proof registry. Its domain
page links to the research reader and shows any missing tracks as gaps.
Counts and links are computed from real records. Preserve source/review bindings.

Check all three collection routes, collection overlap/identity, task search and
pagination, source/graph links, folded metadata, keyboard use and desktop/mobile
screenshots. Verify visible navigation and first-screen density, not just HTML
existence. Reuse the all-core offline formula/Lean/copy/download checks. Maintain
whole-site link/status checks and actual clean CI/deployment/public read-back.
Do not declare the whole website human-ready from three screenshots, or complete
the Bench Goal after one UI or theorem packet.
