# Samplinglib contributor and Codex contract

This contract applies to every contributor, including `jicheng9617`, `andyjm3`, `hudsonchen`, and automated coding agents acting for them. It complements `AGENTS.md`, `.agents/skills/astis-substantive-advance/SKILL.md`, `docs/theorem-publication-protocol.md`, `docs/proof-digestion-protocol.md`, and `docs/evidence-routed-memory-protocol.md`.

## 1. Plan for a shared Lean graph before proving locally

### At start, resume, and handoff

Run `python tools/astis_milestones.py sync CELL_ID` with the proposed or existing
public Cell ID. This fetches main without merging into the worktree, shows
that Cell's recorded history on the fetched revision, and looks for matching
open issues and PRs. A search miss is not a reservation. Also check nearby
claims by source anchor, target type and owned files: a different ID may name
the same mathematics. If remote visibility is unavailable, do not infer the
target is free. Read the linked GitHub searches or ask the existing owner.
Fast-forward a clean main or integrate current main safely in the topic branch.

Before writing, publish the Cell ID, source anchor, owner and files in the
existing Frontier Cell issue or draft PR; reuse an existing claim rather than
opening both. Recheck after publishing. If claims race, pause the overlapping
writer until the owners agree on one writer or disjoint child statements.
Independent cells can run concurrently; shared interfaces and integration have
one owner. Push a focused, reproducible checkpoint to the existing branch/PR
at a meaningful handoff or blocker, then refresh before stabilization. No
force-push, polling daemon, second Goal for the same delta, or separate ledger.
The [milestone reader](https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/progress/milestones.html)
shows merged repository records, not live branch reservations or a proof score.

### Escalate retrieval only when it can save a proof

Start with local declarations, pinned Mathlib, shared Cells and known relevant
upstreams. Stop on an exact callable match. **Without waiting for a prompt**,
if a real paper/textbook consumer would otherwise require reproving a nontrivial
general lemma, or a typed API gap blocks it, run one bounded cross-library
search. Query the mathematical statement, an equivalent formulation and its
key Lean types, not just the paper or algorithm name. Use a declaration index
(e.g. [Formalpedia](https://github.com/prove2me/formalpedia)) or targeted
repository search; read the exact statements of the few closest candidates.
For public terms, e.g. run
`python tools/astis_milestones.py lookup "reversible kernel" "detailed balance" "IsReversible"`.
The optional authenticated Prove2Me API uses `PROVE2ME_READ_TOKEN` only on its
own host. Without an account, use `lookup --checkout PATH_TO_PERMITTED_UPSTREAM
"IsReversible" "detailed balance"` for capped, revision-pinned literal matches.
If a service is unavailable, record "unavailable", not "no match". Do not send
private material or search a restricted source outside its permitted purpose.
For the Zhou–Suzuki SLC/LSI paper, add `--compare` to the sync command at
such a checkpoint to check its external mission for changes. External updates
are leads to compare with the pinned paper, not changes to our target.

Use the existing `reuse_plan.searched_existing` and `decision_reason`: note
the query/scope, candidate declaration and revision, decisive hypothesis or
conclusion mismatch, and reuse, minimal adaptation/port, analogy only, or
proceed locally. A bounded miss is not proof of nonexistence; do not repeat
unchanged searches. Check license, dependencies (including placeholders),
definitions and our pinned compiler before admitting a port. No dependency
just to raise a reuse count. Only actual uses enter the Lean graph; an analogy
is not an edge. Never expose candidate proofs to blind decoders or expand
closed benchmark retrieval. Existing ATLAS restrictions apply.

### Optimize the critical mathematical path, not the number of Cells

Start a paper milestone at the consuming theorem. Try to assemble its exact
typed conclusion from existing parents before assigning new leaves. Name the
first missing argument. Parallelize independent missing arguments, never a
second implementation of the same one. A multi-line bridge can be tested as
an anonymous example before opening a permanent declaration. For a concrete
PBPS (2.18) experiment see [the pinned-toolchain probe](../proof-attempts/pbps/RenyiAugmentationProbe.lean).
Carry unchanged evidence forward by exact source, statement, proof and dependency
revision. Reopen affected obligations when any changes; never recycle a review
for a different target. Group ready, disjoint Cells for existing integration
and website checks when gates permit. Report which source obligation became
callable and which blocks the root, not how many wrappers or status transitions
were produced. Compare projects only on matched goals and clocks, separating
elapsed time, active work and reuse of pre-existing formalizations.

Before creating a declaration, search Samplinglib, Mathlib, and the relevant compatible upstreams (for example Optlib, CvxLean, StatsMLlib when applicable). Prefer an existing canonical lemma. If a missing lower-level result has at least two realistic consumers, make it one `route: shared` Frontier Cell instead of copying it into each textbook route.

The objective is not to maximize the raw number of helper declarations. It is to maximize mathematically meaningful reuse: fewer canonical leaves, more genuine consumers, explicit adapters where hypotheses differ, and no wrapper lemmas created only to make a reuse count larger.

For subject/resource discovery, use the existing `/resources/` directory and
`docs/research-resource-intake.md`: the pinned Optlib module inventory and complete
Optimization × AI Forum bibliography are external references, not proof credit.
Check existing local/OpenAI intake before scheduling duplicate work; promote only
through this same theorem-publication contract. No extra resource-only review
workflow or automatic Lean port is required.

Every new or changed production declaration must record a `reuse_plan` in its Frontier Cell with:

- `searched_existing`: exact local/upstream regions or declarations searched;
- `reused_declarations`: exact ASTIS declarations actually called by the authored proof;
- `new_shared_declarations`: new canonical shared declarations introduced by this advance;
- `known_consumers` and `planned_consumers`;
- `no_duplicate_wrapper: true`;
- `decision_reason`: why this abstraction boundary is the most reusable faithful one.

A `new_canonical_shared` declaration must name at least two real consumers.

## 2. Reader standard: Chapter 1.3 is the reference

Samplinglib covers sampling, optimisation, and geometry. Use mathematical
examples and terminology from those domains in shared reader templates,
tutorials and benchmark tasks. Other projects belong in attribution or an
explicitly labelled related-work comparison, not in Samplinglib's identity.

English is the public website language. Write page copy, proof walkthroughs,
Lean and non-Lean Bench material, navigation, accessibility labels, and
client-rendered explanations and messages in English at the source. Do not
switch languages based on browser locale or saved preferences. Preserve exact
Lean snippets, mathematical notation, names, and bibliographic identifiers.
The final site check and browser smoke tests cover the English reader contract.

Use `textbook/chapter-01/section-1-3.html` as the presentation reference. A theorem is not publication-ready when its webpage is only a code listing, theorem inventory, status table, or giant detached proof dump.

For every source statement represented by the contribution, the reader must keep the following adjacent and in source order:

1. the original source statement or attributed faithful restatement, with exact edition/anchor;
2. notation and all explicit/hidden assumptions;
3. a readable natural-language mathematical proof with displayed formulas;
4. source assumptions versus actual Lean assumptions, including API-only assumptions;
5. the exact Lean statement in a closed disclosure;
6. the exact Lean proof in a closed disclosure;
7. ASTIS parents actually reused;
8. Mathlib and compatible external-library facts actually used (Optlib, CvxLean, StatsMLlib, etc. when applicable);
9. the remaining red boundary: what this declaration does *not* prove.

The authored source of truth is `website/content/declaration_lessons/*.json` plus `website/content/publications/*.json`. Do not hand-edit generated `_site` HTML.

Each changed binding's Frontier Cell records a `reader_contract` whose reference is `textbook/chapter-01/section-1-3.html` and explicitly confirms: source order, source-adjacent statement/proof, natural-language formula proof, visible hidden assumptions, folded Lean, and visible external dependencies.

## 3. Encoder–denoiser is mandatory for source-facing claims

Compilation only certifies the Lean proposition. It does not certify that the proposition means the cited theorem.

For a source-facing theorem, use the canonical semantic round trip:

- original theorem / faithful attributed restatement;
- Lean statement;
- source-blind reconstruction from Lean only;
- independent anti-anchored source review;
- separately reviewed theorem repair when a source gap is proposed.

The formalizer, blind decoder, and source reviewer must be distinct actors. Source repairs never silently mutate `faithfulPaper`.

## 4. Four mathematical graph views, plus Overview navigation

Every source-facing Anchor follows the four-view proof-digestion stack from `docs/proof-digestion-protocol.md` and the evidence-routed learning contract from `docs/evidence-routed-memory-protocol.md`; the existing `graph_contribution` Frontier-Cell fields remain the machine-readable integration contract during schema migration.

### Source Proof Graph

Answers **how the author proved it**. It is reconstructed source-first, with exhaustive source-region coverage, direct consumer-use edges, `SOURCE_GAP` nodes and explicit OR-routes. Implementation Lean must not determine this topology.

### Lean Branches / Dependency Graph

This view contains compiler-backed module/declaration structure. Formal structural edges are solid. Source-name scans, curated source correspondences, candidate substrates, and conceptual relations are never promoted to theorem implication.

### Compressed Shared Spine

Answers **which mathematical primitives recur after implementation bookkeeping is removed**. It is produced by the purification pass, preserves lossless drill-down to source/Lean leaves, and never erases hypothesis adapters.

### Functor Hypergraph

Run the conceptual-mirror audit for every substantive advance. Use `none-found` when there is no new reusable cross-domain mechanism. If there is one, publish a typed conceptual-mirror discovery with stable `family:` / `transport:` / `concept:` ids, hypothesis map, conclusion map, source evidence, and failure boundary. The creator cannot independently validate the mirror.

A conceptual mirror is not a Lean theorem edge or a certified functor unless a separate formal certificate exists.

### Overview Graph (navigation, not a fifth proof semantics)

Overview records source/library/frontier placement and generated publication progress around the four mathematical views. A theorem may update the source route without claiming chapter completion.

## 5. Graph colour and edge semantics are part of truth, not decoration

Preserve the canonical graph semantics:

- evidence-status colouring distinguishes compiled / partial / audited / planned / open / proposal states;
- library-scope colouring is a separate view and never upgrades evidence;
- formal module/declaration structure uses solid edges;
- source, curated, scan-derived, semantic, and conceptual overlays use dashed edges.

Do not invent route-specific colours that imply a theorem has stronger evidence than it has. Do not render a conceptual mirror as a solid Lean dependency.

The Frontier Cell records:

- `lean_view`: `new-node`, `reuse-only`, or `integration-node`;
- `overview_view`: `updated` or `no-change-with-reason`;
- `functor_view`: `none-found`, `candidate-published`, or `stabilized`;
- `edge_semantics: "formal-solid; overlays-dashed"`;
- `color_semantics: "evidence-status; library-scope"`;
- graph focus targets and the visual review performed.

## 6. Stabilization and collaboration safety

Exploration workers do not edit shared aggregators, root tests, semantic registries, or global graph truth. The stabilization owner rebases/clean-ports onto current `main`, then updates public imports, root tests, publication/semantic metadata, graph views, and website surfaces.

Never overwrite another contributor's append-only or registry work with an old branch snapshot. When a shared metadata file has moved on `main`, merge semantically or use the repository's fragment/serialized mechanism rather than taking one side wholesale.

Before merge, run at least:

```bash
python3 tools/astis_contributor_contract.py check --base BASE_COMMIT
python3 tools/astis_publication.py check --base BASE_COMMIT
python3 tools/astis_semantic_roundtrip.py check
python3 tools/astis_frontier_cells.py check
python3 website/scripts/build_site.py
python3 tools/astis_publication.py graph-check --cell CELL_ID
python3 website/scripts/check_site.py
lake build Tests
python3 tools/astis.py check
```

The incremental contributor check requires `--base`, or `--ci` with
`PUBLICATION_BASE`. There is no `--strict` flag. It reports the resolved base,
HEAD and affected declarations/cells; it includes untracked production and
publication metadata in local checks. No affected targets is reported as N/A,
not as certification of the whole inventory.

Changed lessons, source items, individual publication bindings and Frontier
Cells are checked even without a Lean edit. Deletions retain their old targets
so removing a binding or lesson cannot hide it from the check. Changed unbound
planned cells must also supply the three cell contracts, without claiming a
compiled theorem. Unchanged metadata outside the comparison scope is not
certified by this incremental command; the publication, semantic, Lean and site
gates remain independently required.

The `Contributor contract` CI workflow runs on pushes, PRs and merge groups.
It uses the PR/merge-group base or previous push tip. For a new topic branch
whose previous tip is zero, it uses the merge base with `origin/main`, not
`HEAD^`. A manual workflow run uses its selected commit as base; this checks
regressions but may have no changed contribution. Missing CI base, unavailable
Git history or initial creation of `main` without an explicit base fails closed.

The PR must state the graph delta, remaining mathematical boundary, reuse decision, and reader/source-fidelity status. Generated `_site/` output is never committed.

## 7. Minimal Codex instruction

A contributor can start Codex with:

> Read `AGENTS.md`, `docs/contributor-codex-contract.md`, `docs/theorem-publication-protocol.md`, `docs/proof-digestion-protocol.md`, `docs/evidence-routed-memory-protocol.md`, and `.agents/skills/astis-substantive-advance/SKILL.md` before planning. Treat Chapter 1.3 as the reader-quality reference. Reuse and generalize canonical shared Lean lemmas before adding route-local copies; record actual and planned consumers. Complete the encoder–denoiser audit. Publish the exact Lean/Overview/Functor graph delta using canonical colour and solid/dashed edge semantics. Do not merge or claim completion until the current-main publication, semantic, graph, site, root Tests, and ASTIS gates pass.
