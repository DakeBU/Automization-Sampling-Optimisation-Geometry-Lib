# Continuing Bench Goal

Build a source-grounded AI knowledge/reasoning benchmark across eight domains:
Log-Concave Sampling, SampleWiki, Optimisation, Riemannian Optimisation,
Statistical Optimal Transport, Discrete Sampling, Lower Bounds, and MCMC.
The active Goal lives in the current human chat; this file is its durable
handoff, not a parallel scheduler. Preserve unrelated frontiers and collaborator files.

## Continuation checkpoint (2026-12-28)

The projection question [sogb-055](reviews/formal-28/README.md) distinguishes
a general calculation from the unit-vector theorem the learner can actually
prove in Lean. This is a new public task in an existing family, not fresh
test data. For current counts run `python tools/sog_bench.py check`; inspect
the coverage export before selecting another exercise.

Next priorities:

1. Test proof finding with the two [reader prompts](PROOF_FINDING.md).
   Record locating a call, explaining its premise and rejecting an invalid
   extension separately. A browser check cannot tell us if a reader learned.
2. Grade the [frozen prose attempts](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/493)
   independently before discussing their answers. Keep scorer plumbing,
   model accuracy and held-out evaluation separate.
3. Seek a source-backed multi-step problem with genuinely different reasoning
   from the public families. Lean L5 is empty; do not promote a shorter task
   to fill it. Keep unreleased test families and solutions off the public tree.
   Check the Lower Bounds introductory and advanced gaps against real sources.
   Validate the isolated tool loop before scoring any model-generated Lean.

## Continuation checkpoint (2026-12-27)

PR482 adds six guided compiler slices. The two reader checks in
[Proof finding](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/blob/main/benchmarks/samplingoptimisationgeometrybench/PROOF_FINDING.md)
are proposed usability tasks, not study results. Issue483's structured
path pilot is a separate frozen public experiment. It removes JSON syntax
as a hurdle; neither arm solved a complete item. Preserve first attempts.
Prioritize checking why a retrieved ingredient applies, not merely naming
it. Use separate evidence for reader comprehension, model retrieval,
mathematical explanations and isolated Lean acceptance. Any new graded
questions require independent review. Keep expanding source-backed exercises
and unexposed families; do not tune on these six families and claim a test
result. This software checkpoint adds no new mathematical claims.

## Continuation checkpoint (2026-11-17)

Use current catalog/review/compiler receipts, not the historical counts and
open-item lists below. The stopped-work pair's release is tracked in PR433;
exact-head integration and deployment are separate from its earlier native
candidate and semantic acceptance. The next evaluation increment records a
small paired graph-access experiment under
`runs/20261117-bench-local-graph-first`: two public families, fresh conditions,
pinned local model, unedited outputs and replayable accounting. All four
outputs violate the action format; neither condition makes a valid graph
lookup or final. This is a protocol diagnostic, not mathematical calibration.
Do not retry that unchanged small-model protocol or repair its archived outputs
to obtain a success. A stronger model or structured-output condition requires a
new frozen selection. Source/exercise depth, human grading, broader actual-model
evaluation and genuinely private families remain required; no Bench experiment
advances the paper frontiers or Registry.

Lower Bounds was added to the Goal on 2026-11-10. Seven-domain references in
the historical checkpoints below predate this addition. Use the cross-library
[Lower Bounds research route](../../docs/lower-bounds-reader.md), preserving
the distinction between method-specific sharpness and an oracle-model lower
bound with explicit information, algorithm and cost assumptions. This domain
starts with visible coverage gaps; an existing proof or reader link is not
an admitted QA task. Keep existing core bindings and split identities intact.

## Current owner priority: a usable research benchmark (2026-11-05)

The public umbrella is **Sampling-Optimisation-Geometry-Bench**, with peer
SamplingBench, OptimisationBench and GeometryBench entry points. These are
overlapping navigation collections of the existing catalog, not new datasets,
families or splits. Benchmarks and Libraries are sibling sidebar shelves;
Lean Graph and Functor Hypergraph must be visible before secondary project tools.
Use short visual landing pages, then drill down to tasks, complete statements,
formula proofs, optional adjacent Lean and source/evidence. Do not hide missing
verification behind an attractive illustration or truncate mathematical content.

Next order: (1) finish the current verified prerequisite's safe publication and
ship the hierarchical visual reader; (2) implement and actually test the isolated
fixed-target Agentic Lean submission environment, including target/axiom checks,
failure accounting, compiler interaction and hostile/incorrect software fixtures;
(3) support real declared model runs and mathematical grading with honest
provenance, contamination and calibration boundaries; (4) continue broader
reasoning depth across the curriculum and actual textbook exercises. Graph JSON trials
and trusted-reference compilation are not an Agentic Lean benchmark. A portable
ZIP, API-shaped metadata or a redesigned landing page does not complete this Goal.
Do not spend this reader/evaluator phase manufacturing further background wrappers.
Already verified mathematics and older frontiers remain intact, not abandoned.
See docs/bench-reader-contract.md and ECOSYSTEM.md for acceptance.

Current2026-11-06 checkpoint: PR379 is merged at main747b4653 with successful
PR/main software gates and actual public nine-route reader readback. Detailed
receipts are in runs/20261105-bench-lean-runtime. The experimental fixed-target
CLI's controlled software acceptance is not a measured model benchmark.
The separate codex/sog-bench-model-bridge packet now has independently reviewed
code for canonical external termination and response identity; its original
failed designs/code reports are preserved under runs/20261106-bench-model-bridge.
PR382 has since merged at33dc30db with all exact4f4122bc gates and independent
raw-artifact acceptance of the new controlled Linux bridge fixtures. Receipts
and actual ZIP are in the same run directory. Fresh main/public acceptance and
authorized provider/model trials are still separate requirements.
Do not repeat the completed visual hierarchy or turn mocked API-shaped
fixtures into model scores. Missing model authorization does not license paid
calls; continue dependency-ready source/exercise depth while it is unavailable.
The next compact-LSI domain route now has an independent reuse preflight and
actual type-only elaboration under proof-obligations/chewi-exercise-1-7. It
requires canonicalizing existing generic private C2 cutoff limits, preserving
the compact-C-infinity source premise and deriving actual gradient-L2 inputs.
It remains unsealed/unimplemented and admits no additional exercise or QA.

Reader milestone1 is now actually merged/deployed at main692973fc (PR377), with
fresh PR/main gates and nine public desktop/mobile routes read back, including
all three subject prompt-download hashes and both graph entrances. The independent
energy helper seal is separately recorded in its existing Cell. Continue item2:
the issue378 fixed-target runtime reuses compatible pinned comparator/lean4export
and real Landrun inside Linux Docker, not compiler/stdout-only grading. Its source
and static packet tests are a work-in-progress, not native acceptance or a model
score; see lean-runtime/README.md. Keep website executor-pending labels until the
actual scoped runtime/hostile-fixture/harness acceptance is evidenced.

## Admission order

Owner readability/ecosystem clarification (2026-11-04): a task inventory is not
a usable Bench. Maintain clear browse/train/evaluate/expert entry routes,
correctly rendered mathematical assumptions and proofs, separate prompt-only
agent inputs from training/reference/verifier material, explicit runtime and
scoring contracts, and immediate actual Lean-graph positions with coverage
boundaries. Follow ECOSYSTEM.md. Learn from Terminal-Bench/Harbor organization,
not their task data. A task package does not itself provide a tested isolated
Lean evaluator, a native harness adapter or a held-out test split.

1. Establish a versioned curriculum, track-specific L1–L5 reasoning levels, explicit gaps, public-development split and graph truth boundaries.
2. Expand small subject-balanced batches from existing original/permission-cleared library results. Natural-language questions need not pretend to have an equivalent Lean task. A support lemma is not an aligned formal view.
3. Independently decode and compare each proposed pair; bind accepted review to its exact content/source/target. Compilation, semantic review, mathematical source fidelity and publication are distinct. Draft questions remain draft until then.
4. Add trustworthy structured graph tasks, then declaration/source-proof/hypergraph tasks only where the evidence actually supports them. Module imports never certify theorem entailment. Export only audited, license-eligible slices, never the full mixed upstream graph.
5. Add auditable response/run records, human or validated semantic grading for prose, and deterministic structural grading where possible. Untrusted Lean needs a separately isolated executor and fixed-target checks before any model evaluation.
6. Calibrate with recorded model/human runs and reserve genuinely new private families before publishing answers. No public item or variant becomes an unseen test merely by changing a split field.
7. Integrate stable batches, CI and the hierarchical reader; pull before shared integration and push at bounded, tested checkpoints. Do not mark the whole Goal complete after one batch.

## Current continuation checkpoint

The v0.5 paired sphere and conditional-kernel packet is merged in main at b191868b3b6a731968807fdd6ceefd18bb206739 (PR360). Formal round 5 checks the genuine sphere differential and integrable event-error average against actual source and independent blind reconstructions. A bibliography-only correction reuses byte-identical anonymous input/output from initial staging round 4; no decoder or verdict is fabricated. Derived reviewed-subset exports exclude future drafts and stale items. Compilation alone is not editorial acceptance.

The v0.6 packet is merged at 7c9d637e85cd000a55bbfe9661748dd1b55d2b4d (PR361), with clean PR/main Bench, contributor and site/Pages workflows and its public manifest verified. It adds auditable first-answer prose archives and actual-human rubric recording, not an AI grader or measured model run. Frozen graph review checks source arrows/scoring and lowers an overstated ablation difficulty to L1 after two independently rejected proposals; the final exact proposal has its own independent acceptance. Preserve all three graph rounds and their raw report hashes. User-supplied run provenance is declared, not authenticated. Neither frozen hashes nor a score file prove model execution or correctness of a human judgment.

The v0.7 packet is merged at e34d9e3af808f99ab60767031ba347dc3e9244ae (PR362), with successful clean PR/main workflows. It adds a genuine multi-module transport composition exercise: strict near-optimal plan selection → shared-middle conditional gluing → measurable pair-cost identities → extended L² Minkowski. Its independent-coordinate Bernoulli counterexample refutes a marginal identification, not the true triangle inequality. Formal round 6 independently accepts the pair with conclusion-only formal coverage and provisional L4 labels. Admission must still be recomputed from the exact bindings, never inferred merely from this checkpoint. The task reuses the existing source proof and introduces no production theorem or Registry credit.

The v0.8 graph packet is merged at 03d84aeb7e69d9347aa2d4a2a54ce24703d90c55 (PR363), with successful PR/main checks and its public manifest verified. It turns that bounded `body.getUsedConstants` probe into a source-bound replayable artifact and two linked structural tasks. Graph round 4 independently audits both evidence kinds under explicit historical supersession; graph round 5 independently accepts only the g002 L2→L1 correction. Compiler replay, editorial admission and experimental calibration remain separate. Recorded source hashes alone cannot detect a deliberately resigned false edge; fresh compiler replay is mandatory in Lean CI. The slice omits private/unselected/Mathlib constants, so no path is not full-closure independence, and a path is not mathematical necessity. The website separates the evidence kinds and links back to the existing mathematical proof/background; no new production mathematics or Registry credit is claimed.

The v0.9 packet is merged at 11af1951d8728eb7b69a6e374e990dc7c1bb36bc (PR364), with successful PR/main workflows and public v0.9 manifest verified. It adds the actual global supporting-vector norm bound and finite-measure conditional-resampling invariance pairs (NL L3 / Lean L2), plus a standalone finite-run subgradient energy/best-iterate/rate exercise (NL L3, not aligned Lean). Formal round 7 and prose round 3 preserve their original repair-required reports. A fresh reviewer accepts exact scoring/prose/difficulty repairs: equivalent valid counterexamples receive credit, and the optimization proof derives its own norm estimate. The optional full supporting module sits below that proof with retained Optlib notices, not formal QA credit. Scoped repair overlays cannot change sources, assumptions, questions, families or Lean targets, and source drift invalidates current admission.

The v0.10 packet is merged at 9e63a06e1f08399ca7d6c6f014c0cd78e718c1f8 (PR365), with successful PR/main checks and public v0.10 manifest verified. It adds selected-curve chord-to-first-order limiting (NL/Lean L3), actual gradient-flow objective decay (provisional NL/Lean L4), and a natural-language countable/co-countable kernel quantifier audit (L3; no aligned formal counterexample). The first two share a conservative public family: the scalar limit is a real ancestor of the strong-convexity adapter used by the flow proof, not a certified Riemannian/Wasserstein transfer. The actual trajectory, genuine derivatives, closed-interval continuity, minimizer, positive observation time and zero-curvature branch stay explicit. The kernel example refutes common-null-set inference, not averaged-law equality; Mathlib's countability-qualified uniqueness interface is not contradicted. Current mathematical admission is recomputed from formal round 8 / prose round 4; no paper or textbook completion is claimed.

The v0.11 graph packet is merged at a7da01d7b9ff663939a076e3766a342167640428 (PR366), with successful clean PR/main checks and public v0.11 manifest verified. It adds a second replayed compiler slice over the existing curve-limit/first-order/flow proofs and the midpoint branch. g006 asks for actual selected proof paths; g007 combines paths with whitelisted direct occurrences in unexpanded elaborated statement types. Profiles are not binder roles, necessary assumptions or full type closures. Both source slices now pin the union of ALL selected modules' local import closures. Independent graph round 6 found the isolated midpoint ancestor gap; its failed evidence, actual old extractor and old snapshots remain intact. A distinct graph-7 reviewer accepts the corrected exact scope after fresh replays and drift tests, without seeing old verdicts. The corpus's mathematical cores and formal targets are unchanged. No production Lean, Registry, frontier or cycle/memory change is authorized by this packet. Compiler replay, editorial admission, integration and deployment remain distinct evidence.

The v0.12 packet is merged at 68b3141f6f41c337f9802ea9b401483afce944c0 (PR367), with successful clean PR/main checks and public v0.12 manifest verified. It adds the actual directional Gibbs covariance pair (NL/Lean L3) and an original weak-convexity smoothing audit (NL L4, deliberately unpaired). Formal round 9 accepts the exact existing Poincaré-to-covariance proof, retaining normalization, both curvature bounds and vector L². Prose round 5 checks the unnormalized Gaussian-domination adapter, signed endpoints, absolute-value Lipschitz constant, total-mass boundary and concave-quadratic example; a distinct exact-repair reviewer accepts only the proposed L5→L4 correction. Original reports remain immutable. Four additional actual support declarations and their union of local import closures are now explicitly bound, with source links in the folded reader; they confer no aligned-Lean credit. All prior bindings/graph evidence remain unchanged. Local review, reference compilation, clean integration and public read-back remain separate. No production theorem, Registry or old frontier/cycle change is made.

The v0.13 packet is merged at 0db2df9cb133e46d2c3c15831ebbe943599f734d (PR368), with successful fresh PR/main checks and public v0.13 manifest verified. It adds a finite Boolean-cube entropy/RMS induction exercise (NL L3, no aligned task) and the actual compact Gaussian log-Sobolev composition (NL L4 / Lean L3). Prose round 6 and formal round 10 independently accept their exact mathematics/rubrics and coverage boundaries, with no repair requests. The former exposes the substantive private induction without turning its terminal packaging call into a fake hard reconstruction exercise. The latter uses real finite laws, compact observers, zero-mass-safe homogeneous entropy, the full flip sum with 16BK/√m error, and the exact factor 1/2×4=2; all domains/limits are actual parent conclusions, not new public premises. This is existing library reuse with no new production theorem or Registry credit. The initially failed site job used an unsupported Ubuntu 26.04 / Playwright 1.57 combination; only its browser runner is now pinned to supported Ubuntu 24.04, with a regression check. The successful fresh checks, not the old failed run, establish integration.

The owner additionally requires actual numbered exercises from the cited Chewi textbooks with complete original answers and owned Lean/graph placement. The required programme below, the README and TEXTBOOK_EXERCISES.md are durable handoff instructions. The v0.14 packet implements the first such item: Optimization v1 Exercise 3.2, printed/PDF p.23, with the primary PDF hash and both canonical requested parts. Its complete original mathematical answer reuses two actual owned core answers and graph nodes. Prose round 7 independently checks source fidelity, semantic slots and both parts; a separate exact-scoring reviewer accepts the narrow rubric correction allowing any valid minimax proof over the requested nonnegative steps. Preserve both original reports. Named owned answers receive their own module/axiom probe, separate from the existing fixed Lean reconstruction tasks. There is no new theorem, aligned Lean QA, full eigenvalue-list/iteration-complexity formalization or whole-book exercise certification. The reader and source map compute editorial state and current module-build evidence separately. This paragraph records local review, not clean integration or public deployment of v0.14. Do not relabel the 027/028 original questions as original-book exercises.

Next: continue the real Exercise 1.7 route in Log-Concave Sampling, then the cited Statistical Optimal Transport exercises, reusing canonical results and closing only genuine substantive gaps. Source-only review found and corrected a centering/compact-support and LSI-domain ambiguity; preserve both original and successor input/review artifacts under proof-obligations/chewi-exercise-1-7. The dedicated compensated-entropy prerequisite has an exact sealed signature, focused compiler evidence and an accepted packet-bound independent semantic/code review. Exact-commit verification, integration and reader/graph acceptance are distinct; ASTIS-SHARED-bounded-density-kl-linearization is authoritative, not this checkpoint. Probability-KL identification, Fisher convergence, LSI application/domain extension and the full PI test class remain separate open obligations. No second exercise is admitted merely by creating this packet. Continue broader seven-domain reasoning depth rather than duplicate Gibbs/kernel/projection wrappers. L5 remains empty after independent review rejected overclassification; do not hunt for a cosmetic label. All seven domains have a paired formal substrate, not full depth coverage. Complete textbook-exercise coverage, cross-domain/two-track depth, richer source-proof/hypergraph evidence, calibrated difficulty, private-family evaluation, authenticated execution and safe arbitrary-submission execution remain open. Do not call the whole Goal complete after this packet.
The v0.14 numbered-exercise packet subsequently merged at c2b61a411e22002d035e873489a156430f2a4721 (PR369), with successful public deployment. The reader/ecosystem update merged at a0ab049dc5d5241d06c9f18bcf7af52f63ab650b (PR373): all 29 mathematical cores were browser-checked with external networking blocked, and the public training/expert pages, prompt-only ZIP hashes, 49 task views, 42 training pairs and 29 graph positions were actually read back. This is interface/infrastructure progress, not new mathematics or a measured model score.

Current ecosystem continuation: implement and actually test the optional native Harbor graph adapter, using the existing admitted tasks and unchanged scorer, separate verification, runtime limits and complete positive/negative software fixtures. Export success is not runtime acceptance; preserve failed native evidence and never turn infrastructure errors into model scores. Then continue source-auditing real exercises in Log-Concave Sampling and the cited Statistical Optimal Transport route, reusing canonical results and closing only genuine substantive gaps. Continue broader seven-domain reasoning depth rather than duplicate Gibbs/kernel/projection wrappers. L5 remains empty after independent review rejected overclassification; do not hunt for a cosmetic label. All seven domains have a paired formal substrate, not full depth coverage. Complete textbook-exercise coverage, cross-domain/two-track depth, richer source-proof/hypergraph evidence, calibrated difficulty, private-family evaluation, authenticated execution and safe arbitrary-submission execution remain open. Do not call the whole Goal complete after this packet.

Native adapter checkpoint: run 41800349808 accepts source commit 875dd2b593429e4900aaa58621ab4dae8a92d4bc (seven oracle=1, seven nop=0, no exceptions). The actual raw artifact confirms 21 UID/network/cgroup observations, including loopback-only interfaces and PID cap 128. HARBOR.md preserves the two failed proxy-policy routes and the stronger native compose solution; do not repeat them or reinterpret their infrastructure errors as model scores. Packaging, clean PR integration and public deployment are separate later gates. Existing question/review bindings and the mathematical frontier remain unchanged. Continue safe Lean-verifier work and the required textbook-exercise programme, broader reasoning depth, actual-model provenance/private-family/calibration work; this graph-only runtime checkpoint does not complete any of those requirements.

That adapter subsequently merged and deployed at 2b0bb00ec6977bc6dd03fd5cfb854e5dcf6521d3 (PR374), with successful clean PR/main/native/site checks and public ZIP/member-hash readback. The next real boundary is pre-transfer collection: a verifier's 64 KiB parser cap does not cap Harbor's earlier download. Version-2 work adds a root-owned bounded handoff and mandatory receipt; failed collection must remain an unscored infrastructure failure. This closes only the declared-answer channel, not automatic logs or whole storage. Do not execute hostile model Lean on the host or call this a security certificate. The textbook-exercise, seven-domain depth, calibration, private-family and actual-model requirements remain intact.
The version-2 declared-answer packet subsequently merged at ed709a7f320dfd6046df99572ffec13dd4d1392b (PR375). Main native run41814836320 passed19 controlled software trials; site/Pages41814836784 and Bench/Lean41814836319 passed. Actual public readback verified49 task views,42 training pairs,29 expert positions and all7 native-v2 task member hashes. This is not a model score, arbitrary-Lean evaluator, log/storage bound or security certification. Do not repeat this completed transport packet instead of advancing the required mathematical exercise programme.

## Required textbook-exercise programme (owner clarification)

Current mathematical checkpoint (2026-11-04): the actual compensated-integral
prerequisite merged in PR371 at `9bb7a739`, with all exact-head PR checks green
and its public formula/Lean/graph reader actually checked. Independent postmerge
purification and the scoped Exposition Seal are recorded in the same cell, not
inferred from the merge. The original PR372 actual-law/finite-KL construction
subsequently merged at `387ae4e5`, after all six corrected exact-head checks
passed. Its earlier hosted-runner disk failure is retained; no gate was bypassed.
The accepted PR and main merge trees are identical, not relabelled as fresh
main-CI compilation. Public Pages387 read-back and the independent construction-
only postmerge purification/Exposition Seal now pass. The larger publication's
future KL/Fisher/LSI/PI obligations remain open; scope is recorded explicitly in
the Cell and immutable postmerge report. The KL composition example is checked,
not another public leaf or admitted QA.

The explicit square-root perturbation-energy result is already independently
VERIFIED at `891a5c9b`; its existing stabilization lane is now claimed on
`codex/sog-bench-perturbation-energy`. Its original PR376 is now merged at actual
main207e4b30 after all six exact-head7172466e checks succeeded. The single public
calculus/Registry/root-test integration is real, with unchanged reviewed code.
The initial site failure and two-axis graph-framing correction are preserved.
Main Pages41983784202 succeeded, and the actual public reader at207e4b30 was
checked on desktop/mobile with its six formula steps, exact folded Lean and
graph focus. A distinct reviewer accepted helper-only postmerge purification
and the Exposition Seal, restricted to actual-finite-sqrt-energy and
quadratic-sqrt-energy-limit. Reports live in the existing energy run directory.
Fresh main formalization41983784280 was still in progress at that observation;
accepted exact-head compilation is not relabelled as fresh main compilation.
The new visual Bench reader is a separate pending delivery, not covered by this
mathematical helper's seal. Do not reprove the unchanged packet.
Presentation-only local graph framing, resize/occlusion checks and compact exact-
identifier headings preserve topology; the ecosystem contract records these
reader rules. Unrelated collaborator drafts remain untouched and unstaged.
It derives actual
energy integrability and the coefficient1/4, not canonical RN Fisher information
or LSI admissibility. The next domain route must reuse the generic private cutoff
limits already in GaussianLogSobolev (raw discovery
`ASTIS-DISC-20261105-GenericCutoffLimitsAlreadyPrivate`), with affected-source/QA
binding audits and the C-infinity versus C2 test-class distinction preserved.
Actual source-test energy production, LSI admissibility, uncentering and PI/core
closure remain separate. RN a.e. equality is not a differentiability transfer
rule. This work does not close Exercise1.7 or change old paper/frontier/cycle
boundaries; no new QA is admitted by these supporting results.

Next-book source preparation has also checked the pinned Statistical Optimal
Transport PDF and Chapter1, Section1.8, Exercise6 (printed44/PDF50), the Gaussian
mixture W2 comparison. This is source intake only, not an admitted question,
formalized answer or calibrated level. Existing concrete-coupling upper bridges
are reusable, but the bounded Bochner-mean interface cannot be applied to the
unbounded identity/Gaussian cost by silently adding bounded-support assumptions.
Complete answers, true formal coverage and independent QA review remain required.

The Bench must include, but is not limited to, **actual exercises in the Sinho Chewi textbooks used by the library**, alongside original library-grounded QA. Prioritize the actual numbered exercises of *Log-Concave Sampling*, *Lectures on Optimization* and the cited *Statistical Optimal Transport* route, after checking each work's precise authorship/edition and license. Original QA is not a substitute for this programme and must never be relabelled as an original-book exercise merely because it uses the same lemma.

For every admitted textbook exercise, preserve its exact source identity, edition/PDF hash, chapter/section, exercise number and subparts, printed/PDF pages, source URL, wording/license boundary, and original assumptions. Supply an ASTIS-authored complete statement and stepwise formula solution, with every added/missing condition and any restricted/generalized formal domain explicitly explained. Reuse already compiled and source-reviewed owned results; do not manufacture duplicate wrappers or imply that a partial exercise solution closes the whole exercise. Required new substantive exercise proofs follow the normal publication protocol and attach to the appropriate existing shared/textbook dependency tree, without resetting or claiming the older paper/textbook frontiers.

Each solution must expose adjacent folded exact Lean, proof-step correspondence, existing actual declaration/graph links, tests, independent semantic/proof evidence and remaining obligations. Distinguish natural-language answer completeness, equivalent Lean conclusion, compiler evidence and formal graph placement. A supporting module alone is not full exercise formalization. Alternative correct proofs must receive credit; “best answer” means an independently checked, complete and readable reference solution, not an unsubstantiated comparative quality claim.

Check primary source and reuse current publication/source-correspondence metadata before authoring. If full-text reuse is not explicitly permitted, publish original faithful restatements/solutions and precise links rather than copied textbook or solution-manual prose. No restricted ATLAS/index/derivative data may enter this programme. Exercise families/subparts/derived tasks remain together for contamination control. Actual exercise admission and public development eligibility must be separately validated; unresolved source/license/coverage issues remain explicit gaps.

The first source-audited entry is chewi-opt-v1-exercise-3-2, routed through the canonical publication and GradientDescentOptimalStep cells. Its Bench admission is computed from exact current reviews, never inferred from source intake or this checkpoint. It must not replace the other cited textbooks' exercise coverage. New entries extend textbook_exercises.json and reuse canonical publication part bindings; do not maintain a parallel hand-edited theorem-status list.

Coverage is computed by `python tools/sog_bench.py coverage`; do not copy counts here. Data and prose are authored once in the catalog; the website and downloadable exports project those same records. Keep the root Lean version at 4.33.0 and never count Bench examples as new Registry leaves.

Fixed-target runtime checkpoint: native run42010581633 accepts head72d5322d for
all13 existing aligned reference targets and5 negative fixtures. Raw native-04
JSON and the three earlier failed attempts are preserved in the existing runtime
run directory. This is neither a model score nor full Agentic Lean readiness.
Next test actual denied I/O and resource/invalid-input limits, then a bounded
agent compiler-interaction trajectory with a frozen first-final denominator and
independent runtime review. Do not repeat successful target packaging or use
interface work to replace these real evaluator requirements. The site remains
executor pending until the full declared acceptance scope is actually satisfied.

Native05 run42016774565/head ebfe3c14 repeated all13+5 target/negative successes
and passed real trusted-write/TCP denial. The wall kill was resource-limit at
180.3s, but the test's marker was hidden by pinned Lean's #eval buffering, so the
hostile gate failed; flood/invalid-input native cases were unrun. Retain native-05
raw evidence. The next source packet repairs only the probe output, tests denied
supervisor-fd access, and adds bounded compiler-tool/workspace plus frozen full-
selection accounting. All need new native acceptance; independent runtime review,
authenticated model runs, calibration/private families and exercise/depth work
remain required. Do not convert software fixture acceptance into model scores,
security certification, new Registry leaves or whole-Goal completion.

Native06/head8a852fac is terminal failed too; preserve its exact92-file archive.
The wall kill works but Lake's IO.Process.output buffers even child OS stdout.
Do not repeat the same observation route or waive the marker/output tests.
The schema3 candidate adds actual readonly direct-Lean elaboration through
lake env + real Landrun before the unchanged official comparator. No writable
project/cache, no artifact output, no new acceptance path: precheck only rejects
or permits mandatory semantic/axiom/kernel verification. The same whole-call
180-second and aggregate diagnostic limits apply; native cache-write denial,
wall/flood, invalid-input and workspace replays must really pass. Local contract
tests are not that acceptance or a model measurement. The public executor stays
pending until its declared native and independent-review scope is accepted.

Native07/d4663c33 is a typed launcher mismatch, not a source proof failure:
the trusted version probe rejects ABI8 when the direct call incorrectly asks
for strict10. Preserve raw native-07 evidence. The successor matches the pinned
comparator's --best-effort negotiation but still independently rejects ABI<6;
do not promise unsupported ABI9/10 controls. Run every declared reference,
negative, I/O/resource/input and workspace case again. A repaired launch,37 local
contract tests or independent static review is not a native/model pass. Source
PR381 is separately clean-ported over Huanjian main994992ba with candidate608;
do not mix that proof's progress into evaluator or exercise-completion counts.

## Current reader / execution handoff (2026-11-05)

The visual reader hierarchy merged/deployed in PR377 at692973fc: public umbrella
Sampling-Optimisation-Geometry-Bench, separate Sampling/Optimisation/Geometry
doors, Benchmarks beside Libraries, and first-level Lean/Functor graph links.
The seven-domain curriculum and all existing task identities remain shared.
Compact visual landings lead to full formula proofs and adjacent folded exact
Lean in drilldown; do not replace rigor with thumbnails or restore inventory
walls. Actual29-core browser/public acceptance is recorded in that PR.

The real untrusted-Lean executor is a different, still-unaccepted draft PR379.
Native06/head8a852fac accepts13 references/five negative proofs and actual
write/TCP-denial probes. Wall termination works but its start marker is buffered
by Lake; the fixture fails. Output flood, invalid-file and workspace trajectories
remain unrun there. Inspect the pinned Lake IO.Process.output observation API
before another run; do not repeat an unchanged probe, silently loosen limits,
execute submitted Lean on the host, or relabel scripted software tests as actual
model measurements. Keep the public executor-pending label until real acceptance.

An independent source-backed Exercise1.7 input producer is VERIFIED at exact
eead411e, now serially STABILIZING in PR381. It derives genuine smoothness and
actual finite integrals of sqrt(1+epsilon*f) from a bounded smooth f with compact
derivative support, reusing the existing energy technology. Local root Tests,
site/graph and desktop/mobile formula/folded-Lean checks pass; all29 existing
QA bindings and recursive source contexts are unchanged. Clean CI, merge,
deployment and scoped independent postmerge seal remain separate. This does
not admit another exercise or prove LSI extension/application, canonical Fisher,
uncentering or PI/core closure. Preserve the private-generic-cutoff discovery.

Next prioritize acceptance of the actual Agentic Lean environment and its
separate independent runtime/security review, while completing only substantive
source-ready mathematics. Actual-provider trajectories/provenance, calibration,
private families and complete seven-domain/textbook depth remain outstanding.
No visual delivery or one helper closes this Goal.

Source helper update: PR381 actually merged at c843e133 after every exact
d7df928e current-base check succeeded. Huanjian's main607 contribution and all
foreign ledger bytes are preserved; Registry608 adds only this one source-class
producer, no new QA/exercise or paper completion. Local root9632/ASTIS/site and
desktop-mobile formula/folded-Lean/graph checks pass. Public release/readback and
independent scoped postmerge seal remain separate. Runtime PR379/native08 is a
different unaccepted lane; its repaired ABI negotiation may not lower minimum6
or waive any reference/negative/resource/input/workspace case. Keep completing
actual Agentic Lean acceptance rather than cosmetically repeating visual work.

Native08/34af8bac now passes all declared controlled native cases; independent
raw ZIP/member, canonical-packet and workspace-chain acceptance is recorded in
the existing runtime run directory. This closes the bounded experimental CLI's
software test boundary only. Main integration, reader delivery, authenticated
actual provider/tool runs, calibration/private families and source/math depth
remain open. Never relabel these34 controlled cases as model performance. The
owner approved Pages build_type=workflow with URL/history/protection preserved;
the stale own deployment job was normally re-run against the validated artifact,
not bypassed. Confirm live release/reader bytes before issuing any public seal.

Publication continuation (2026-11-06): head779828ca is pushed over mainc843e133;
the canonical13 operator packets and runtime/policy bytes retain their exact
native08 identity. The independent helper-only public readback and postmerge
seal are now recorded in runs/20261105-compact-gradient-sqrt-test; this is not
full Exercise1.7 or another admitted QA. Current-head CI/integration and the
experimental CLI's reader delivery are still separate. The browser gate must
check the explicit experimental-CLI/hosted-pending label and the initially folded
setup/evidence links, not require the superseded trusted-reference-only label.
After integration, prioritize an actual bounded model/tool trajectory with raw
prompt/response provenance and preselected failure accounting, then substantive
seven-domain/textbook depth. Do not substitute another software fixture for a
model measurement, weaken isolation, or expand this Goal's success boundary.
