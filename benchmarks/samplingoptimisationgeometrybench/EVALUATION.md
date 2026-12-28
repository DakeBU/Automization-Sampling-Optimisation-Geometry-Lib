# Run and assess the public development tasks

This is a reproducible **recording and human-grading workflow**, not an AI execution service, a private test set or an automatic correctness certificate. Public references may already be in a model's training data. No leaderboard or held-out scores are published. The single archived local-model Lean feedback diagnostic is separately identified and [can be replayed offline](#offline-replay-of-the-recorded-lean-diagnostic).

## 1. Choose the tasks and allowed tools

Use `reviewed-questions.jsonl` for the currently admitted mathematical tasks. Before collecting answers, choose the core IDs, track, model and exact version, retrieval policy, tools, seed and decoding settings. Preserve your original prompt/transcript, timestamps, token counts and provider receipt where available. The recorder checks declared metadata, not whether you actually followed it.

Copy `examples/prose-run.json` and replace its placeholders. Its `task_ids` deliberately select only two questions. Keep natural-language and Lean runs separate; paired views are not independent samples. “Closed-book” is a declared condition, not a guarantee that a public item is uncontaminated.

Give the model **only** each selected prompt record, plus your stated tool policy. Do not include `reference.jsonl`, reference Lean, rubric packets or reviewer reports in a closed-book prompt. Open-library runs must be reported separately. The frozen prompt export is the catalog question, not an automatically observed provider transcript.

For a planned run, generate the exact selection before requesting any answers:

```bash
python tools/sog_bench_prose.py plan --run-metadata run.json --output .astis/sog-bench/runs/my-plan
```

This writes only `plan.json` and ordered, prompt-only `prompts.jsonl`. Use that
prompt file for the run. Record the printed SHA-256 separately before starting;
for a chronology claim, use an independently timestamped record and retain the
receipt. Do not put credentials in metadata or publish private run data. The
local digest binds bytes, not time or actual model execution.

## 2. Preserve the first raw answers

Each line of `responses.jsonl` has:

```json
{"id":"sogb-015","binding_sha256":"COPY_FROM_THE_SELECTED_PROMPT","track":"natural-language","attempt":1,"response":"THE_UNEDITED_FIRST_ANSWER"}
```

Bindings come from that exact export, not a hard-coded example. Keep line breaks inside the JSON string. Unknown/unselected IDs, duplicate answers, stale bindings and later attempts are rejected. Missing or empty answers stay in the selected denominator and receive zero. Do not discard hard questions or retry before scoring.

## 3. Freeze a fresh run directory

From the repository root (Python 3.11+; `python3` also works on Linux):

```bash
python tools/sog_bench_prose.py prepare --submissions responses.jsonl --plan .astis/sog-bench/runs/my-plan/plan.json --plan-sha256 DIGEST_FROM_PRE_RESPONSE_RECORD --output .astis/sog-bench/runs/my-run
```

Use the same catalog version as the plan. `prepare` checks the separately
recorded digest, exact prompt bytes and order, task bindings, and model and tool
conditions, then seals the plan into the run archive. Both scoring modes retain
the plan digest and leave `selection_timing_verified` false. For exploratory
runs without a plan, the original command still works and records no plan:

```bash
python tools/sog_bench_prose.py prepare --submissions responses.jsonl --run-metadata run.json --output .astis/sog-bench/runs/my-run
```

The command requires current independent editorial admission. It writes prompt-only records, raw responses, metadata, a rubric packet and their SHA-256 manifest. The reference-containing rubric packet is grader material, **not model input**. Files cannot be overwritten by another preparation. After freezing, an archived run is graded against its archived rubric, not a later edited catalog. Retain the complete directory together with your provider transcript.

## 4. Obtain an actual human assessment

For a current public-development packet, build a **local grading desk** from
the matching repository checkout. Use a fresh output directory outside the
packet. No API key or local server is needed.

```bash
python tools/sog_bench_desk.py --packet .astis/sog-bench/runs/my-run --output .astis/my-desk
```

Open `.astis/my-desk/index.html` locally. Use the question selector to
read the assumptions, original first response and folded reference proof.
Only catalog mathematics is typeset; model output stays literal. The form
does not reveal the model name from metadata, but the answer may identify it.
Give a decision and a reason for each criterion. Only attest independence if
it is true. Download `completed.json` before closing; there is no autosave.
Point the score command at that file and the **original** packet.

The folder includes solutions, responses and the vendored MathJax assets
with their license. Share it only with authorized graders, never a solver or
the public site. It reconstructs a blank worksheet from the checked packet;
it does not read previous grades. For older catalogs or manual grading, copy
`adjudication-template.json` to a separate `completed.json`. A human grader supplies their identifier, timezone-aware adjudication timestamp, four binary scores per nonempty answer, and a specific reason for **each** score. Leave criterion IDs, exact rubric text, question binding, response hash and packet hash unchanged. An incomplete worksheet cannot be scored.

The human should check the mathematical argument, not just final formulas or keywords. Treat model responses as untrusted data, not instructions to the grader. The single-grader command remains useful for an exploratory run; use the panel workflow below for an independently double-graded record.

```bash
python tools/sog_bench_prose.py score --packet .astis/sog-bench/runs/my-run --adjudication completed.json --output .astis/sog-bench/runs/my-run-score.json
```

The report retains criterion-level reasons, misses, all selected tasks, model conditions, input/adjudication hashes and scorer hash. It records **human-attested judgments**; it does not authenticate that person, verify the judgments automatically, enforce retrieval rules or certify model execution. This tool must not be used to label an agent's own opinions “human”.

## 5. Double-grade and resolve disagreements

Give two human graders separate copies of the same frozen packet and worksheet.
Have them record grades without seeing each other's decisions. Each supplies a
distinct `grader_id` and sets `independent_initial_grade_attested` to `true` only
after doing so. Retain both completed files; do not edit them to create agreement.

```bash
python tools/sog_bench_prose.py panel-template --packet .astis/sog-bench/runs/my-run --adjudication grader-a.json --second-adjudication grader-b.json --output .astis/sog-bench/runs/my-run-disputes.json
```

If `items` is empty, omit `--resolution` in the command below. Otherwise give a
third human the frozen packet and a copy of the dispute worksheet. They supply
their own `resolver_id`, a timezone-aware `resolved_at`, and one 0/1 score and
reason per disputed criterion. Keep all binding fields and initial scores
unchanged. A resolution cannot revise agreement, add a grade for a missing
answer, or leave a dispute unresolved. Pass the initial grades in the same order.

```bash
python tools/sog_bench_prose.py score-panel --packet .astis/sog-bench/runs/my-run --adjudication grader-a.json --second-adjudication grader-b.json --resolution resolved.json --output .astis/sog-bench/runs/my-run-panel.json
```

The panel report preserves both initial scores and reasons, the resolution, and
the SHA-256 bindings to the canonical JSON of both initial adjudications and
the resolved worksheet. Retain those three source files with the run archive.
Pre-resolution agreement counts only compared criteria of nonempty responses;
it is not a reliability statistic. The recorder validates the records, not the
graders' identities, independence, or mathematical judgment.

Both score commands report the ordinary selected-core points and an exact
`family_macro_rate` fraction: compute points divided by possible points within
each represented family, then average those fractions with equal family weight.
Per-family and per-level rows include selected counts and misses. A missing or
empty response remains worth zero in every applicable denominator. Unselected
levels are absent, not failures; these are descriptive results for this one
selection and track, not calibration, uncertainty estimates, or a combined
natural-language/Lean score.

## Other tracks and limitations

### Does the proof need this assumption?

In **Evaluate → Change one assumption**, try both versions before opening the hint or solutions.
The [paired trial](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/tree/main/runs/20261228-bench-premise-contrast)
uses six existing public families, not new unseen tasks. It checks whether a model
can distinguish a valid argument from a nearby counterexample even after swapping
the two answer labels. The primary measure requires all four decisions per family.
Report order disagreement and missing records separately. This is a recognition
diagnostic, not a substitute for assessing reasoning or running Lean.

**Bring your own model.** Use Python from the corresponding repository revision.
Choose a new run folder. Replace the example model, revision and settings with
the exact configuration before looking at any answers. No keys are needed by
the runner. Keep credentials and private responses out of Git.

```sh
python tools/sog_bench_premises_exchange.py --run .astis/pair-run prepare --model MODEL --revision REVISION --settings "greedy, max output 16 tokens"
```

1. Save the printed plan hash before collecting answers. The run directory contains
   `plan.json` for the operator and `questions.jsonl` (the same 48 records as the
   website download for this revision). Each line has an opaque `id` and `messages`.
2. Send only `messages` to your model. Start a fresh context each time; no retrieval,
   tools, response repair, retries or cross-question feedback. Record the first
   raw text verbatim as a JSON string. In a separate UTF-8 file write one object per
   line, for example `{"id":"<copy the exact id>","reply":"B"}`. Use JSON `null`
   for a request failure. Keep the original file; do not include secrets or logs.
3. Replace `DIGEST` with the hash from step 1. The scorer writes a new
   `report.json` once, including a digest of the raw reply file. Retain the
   plan, questions, replies and report together.

```sh
python tools/sog_bench_premises_exchange.py --run .astis/pair-run score --plan-sha256 DIGEST --replies .astis/pair-run/replies.jsonl
```

Only uppercase A or B after trimming surrounding whitespace is a valid answer.
Extra prose is invalid. Unknown IDs, duplicate rows, malformed records and files
over 4 MiB are rejected. Missing, failed and invalid decisions all count against
the 24 planned choices per condition. Order disagreement uses only fully observed
pairs; publish its denominator. Results are operator-reported. This text protocol
is distinct from the restricted-token run: it admits formatting errors. Scoring
does not authenticate the model or enforce its execution environment.

For a declared graph subset, copy the exported `examples/graph-run.json`, fill
the actual run/model/time fields and set `task_ids` **before** collecting
answers. Unknown, duplicate or empty selections are rejected. Missing answers
stay in that selected denominator; unselected submissions are rejected. A subset
report is explicitly labelled as such, never a full-suite score. Omitting
`task_ids` preserves the older all-current-graph-tasks behavior.

Graph answers echo the visible question's `prompt_sha256` (see the graph
`response-template.json`), not the operator's answer-bound digest. The
score archive binds the first captured response to the exact frozen reference.
Duplicate JSON keys (including within answers) and non-finite constants are
rejected instead of silently normalized.
The explicit `--legacy-graph-bindings` switch is for reproducing old scores;
old visible bindings do not meet this prompt-only contract.

- **Graph JSON:** `python tools/sog_bench.py grade-graph --submissions graph-responses.jsonl --run-metadata graph-run.json --output .astis/my-graph-run` deterministically checks an exact source-hashed structural snapshot. Its metadata uses `prompt_profile: "given-snapshot"`. Reference self-tests are software tests, not measured model performance. See the [graph policy](README.md#graph-questions-and-scoring).
- **Graph lookup:** the [bounded retrieval condition](#graph-lookup-without-the-snapshot) uses the same tasks and scorer, but the model must request its own evidence. Report the two conditions separately, not as independent questions or a combined score.
- **Native graph environment:** [HARBOR.md](HARBOR.md) supplies the optional Harbor task exporter, pinned runtime and separate JSON verifier. Oracle/nop rewards test the integration only; a paid-agent setup, trajectory and provider run must be separately evidenced before reporting model performance. The full operator package includes answers, unlike `agent-tasks.zip`.
- **Lean:** `python tools/sog_bench.py check-lean` compiles trusted extracted references only. For submitted tactics on admitted fixed targets, use the separate [experimental isolated Linux CLI](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/tree/main/benchmarks/samplingoptimisationgeometrybench/lean-runtime) under its documented resource, tool and submission limits. This is not a hosted service, unrestricted Lean execution, or measured model performance.
- **Agent-selected tools:** compare the statement-lookup API condition and the bounded compiler-graph JSONL condition separately; see the [model bridge guide](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/blob/main/benchmarks/samplingoptimisationgeometrybench/lean-runtime/MODEL.md). Scripted native trials are not model scores.
- **Difficulty:** labels are provisional editorial judgments, not empirical calibration. Module-import distance does not measure mathematical depth. A review correction can lower a label without adding a question or proving mathematics.
- **Training/test separation:** all these families are public-dev. The [held-out family preflight](FAMILY_ISOLATION.md) checks a local reservation against declared public history; it is not a released test split or contamination guarantee. Never relabel a public variant as unseen. Restricted ATLAS material, indexes and derivatives must not enter this workflow.
- **Exports:** references and prompts are separated, but the full pilot ZIP contains both. Give models the prompt-only file, not the ZIP. Frozen review reports remain audit-only and are excluded from training/reference bundles.

### Offline replay of the recorded Lean diagnostic

From the repository root on Windows or Linux:

```bash
python tools/sog_bench_pilot_replay.py --check-current-task
```

This reads the [committed live-v031 archive and its provenance](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/tree/main/runs/20261110-bench-local-lean-first),
checks its published digest, replays the two native verdicts from their
framed outputs, and verifies the unedited submissions and the actual
diagnostic delivered to the second model turn. The optional flag also
checks that the current fixed task matches the archived prompt, template,
and task packet. The recorded result is 0/1 on one public-dev target:
identical output token IDs and proof body on both turns. Replay does not
run Lean, load weights, verify inference or authenticate an operator. The
check and submit were operator-scheduled, with no matched no-feedback
control. Do not use the evidence ZIP as model input.

A [paired follow-up](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/tree/main/runs/20261112-bench-lean-diagnostic-ablation)
generated both second turns on the same pinned CPU model, holding the
recorded first answer and failed-check status fixed. Only the diagnostic
text was withheld in one condition. The responses were byte-identical
to each other and to the archived final, so the record cites the same
prior native rejection, not two fresh Lean results. This is still a
single public-dev diagnostic, not a calibration or general effect claim.

### Graph lookup without the snapshot

This experimental operator CLI selects one currently admitted compiled-body
graph task. It gives the agent the question, scope and tool schema, but no
snapshot, reference answer or repository access. Compare it with the supplied-
snapshot condition on the **same** public-dev family, ideally in fresh model
sessions. No different L1–L5 label or held-out claim follows from the tool setting.

```bash
python tools/sog_bench_graph_search.py run --task-id sogb-g007 --max-lookups 8 --output .astis/sog-bench/runs/my-graph-lookup
python tools/sog_bench_graph_search.py replay --run .astis/sog-bench/runs/my-graph-lookup
```

Run the first command in a foreground pipe controlled by the operator. It sends
the prompt on stdout before reading requests; send one UTF-8 JSON object per
line and forward only the resulting stdout messages to the agent:

- `{"action":"find","query":"gradient pairing"}` returns up to eight matching
  declaration IDs and labels in the selected slice. It cannot search the
  repository, other families or restricted material.
- `{"action":"inspect","id":"EXACT_DECLARATION_ID"}` returns only that node's
  selected direct proof-body parents and statement-constant occurrences.
- Send `action: "submit"` and one `answer` object with `nodes` (distinct exact
  IDs) and `entails_mathematical_necessity` (Boolean). The first parsed object
  declaring `submit` is final even if its answer is invalid. No score or
  reference is returned to the agent.

Invalid lookups spend budget. Once it is used, submit or stop; another lookup
terminates without a final. EOF and oversize requests retain the selected task
in the denominator. Keep the operator directory private: it contains the
exact task including gold, the prompt, the bounded raw requests and observations,
and the canonical graph score. Replay checks all of them against the exact
task, tool and scorer, not wall-clock chronology or model identity.

The pipe CLI does not call a provider, execute Lean or constrain a separate
agent process outside the pipe. Do not give the agent a shell in the operator
checkout. The controlled tool tests do not establish model performance.

#### Paired suites across families (any JSONL agent)

Use `tools/sog_bench_graph_suite.py` to freeze both conditions before
collecting any responses. Select one admitted compiled-body question per
family. Record the agent and revision plus decoding/retrieval settings in a
local JSON file, for example
`{"kind":"declared-agent","agent":"your-agent","revision":"exact-revision","settings":{"seed":17}}`.
Use `controlled-software-fixture` instead for scripted inputs.

```bash
python tools/sog_bench_graph_suite.py plan --suite .astis/my-paired-run --task-id sogb-g007 --task-id sogb-g010 --max-lookups 8 --provenance provenance.json
python tools/sog_bench_graph_suite.py record --suite .astis/my-paired-run --plan-sha256 SAVED_DIGEST --task-id sogb-g007 --profile given-snapshot
python tools/sog_bench_graph_suite.py record --suite .astis/my-paired-run --plan-sha256 SAVED_DIGEST --task-id sogb-g007 --profile bounded-compiled-graph-lookup-v1
python tools/sog_bench_graph_suite.py account --suite .astis/my-paired-run --plan-sha256 SAVED_DIGEST
```

Save the printed selection digest and the repository revision separately;
replay against the same task and tool versions. Run each selected task in each
condition in a **fresh conversation**; do not give an agent the suite directory,
other condition's trace, reference, or score. Forward only stdout and send
one action JSON line at a time. The supplied-snapshot condition accepts
no lookups. `record` reserves the case before reading its first response and
will not overwrite an unfinished case or a final. Keep input and output logs
private to the operator unless the agent's terms and the task's rights allow
publication.

After collectors stop, `account` replays exact raw actions and observations,
including the first final if any. Its report includes the preselected
denominator for both conditions, separately identifies exact replayed pairs,
and retains unstarted and interrupted archives as unscored (`null`). An
observed EOF without a final is a replayed outcome, not an omitted task.
The JSONL recorder cannot tell whether EOF came from a model stop or a
transport failure. Use a transport-aware adapter when that distinction
matters, and do not report a provider or operator failure as a model miss.
No survivor-only percentage is emitted. This verifies the operator archive,
not the identity, chronology or retrieval compliance of an external agent.
Use the same prompts, model and tool policy if comparing results; even a
complete public-dev run is not evidence of held-out generalization.

#### Did the solver receive the proof ingredients?

After the trial ends, replay the **same** paired archive. For example, from
the repository root, this command needs neither a model nor network access:

```bash
python tools/sog_bench_graph_diagnostics.py --suite runs/20261117-bench-local-graph-first/suite --plan-sha256 0a2abcf1f00e17983683c3f4652d23310011c55f1a4ebdf3ae5e34dbc7d989e0
```

Use your own suite and saved planning digest for a new run. Read three columns
of evidence separately:

1. **Interaction.** A successful `find` (even with no hits) or `inspect` counts
   as a valid lookup. Unknown IDs and invalid requests use budget. A lookup
   attempted after exhaustion terminates the trial without another charge.
2. **Available evidence.** For each positive answer, could one follow a full
   path using only outgoing lists actually returned to the solver? A direct
   shared parent must appear for every target. A typed path also exposes the
   starting target's statement profile. A search hit alone supplies no edges.
   The snapshot already supplies all selected lists. This measures availability,
   not attention, use, negative-answer coverage or necessity.
3. **First final.** Missing submissions, malformed submissions, incorrect node
   sets and overclaims of necessity are successive checks. A correct answer
   with no retrieval still gets its original credit. A full set of retrieved
   witnesses earns no points by itself. Pending results stay null.

In the archived example, the supplied snapshots provide 2/2 and 3/3 positive
witnesses. Neither lookup transcript provides any. All four trials lack a
submitted final. This is a protocol diagnostic, not a measured benefit of
retrieval. The report is operator-only: never give it or the wider interactive
proof finder to a solver under either condition.

#### Can the solver choose evidence without having to write JSON?

Use **structured path choices** to separate a graph decision from free-form
tool syntax. This is a different task interface, not a repair of an earlier
trial. The adapter serializes the submission; well-formed JSON earns no
evidence of model skill. Do not pool these results with free-form trials.

1. Freeze one public path question per eligible compiled family. Shared-parent
   questions need a different answer space and are excluded.
2. For each question give a fresh context either the selected snapshot or
   only the targets, interface and up to eight one-hop inspections. In the
   latter condition the model can stop immediately or inspect an unvisited
   ID named in the prompt or in an actual response. No automatic lookups.
3. Ask separately whether each target qualifies and whether the evidence
   proves necessity. Each decision sees the same final evidence, not earlier
   answers. The prompt already explains the limits of graph evidence:
   the last decision checks instruction following, not a mathematical discovery.
4. Keep each allowed next-token score, selected token, prompt, input IDs and
   elapsed decision time. Replay checks the visible evidence, greedy selection,
   serialized actions and first-final score. It does **not** authenticate
   inference, duration, tokenization or model identity.

For an independent run, use a **new** directory and keep the printed digest.
Use the pinned local files described below, plus `tokenizers==0.22.2`.

```bash
python tools/sog_bench_graph_choice.py plan --output .astis/new-path-trial
python tools/sog_bench_graph_choice.py run --output .astis/new-path-trial --plan-sha256 SAVED_DIGEST --model-directory LOCAL_PINNED_MODEL
python tools/sog_bench_graph_choice.py replay --output .astis/new-path-trial --plan-sha256 SAVED_DIGEST
python tools/sog_bench_graph_diagnostics.py --suite .astis/new-path-trial/suite --plan-sha256 SAVED_DIGEST
```

See the [first six-family trace](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/tree/main/runs/20261227-bench-structured-trace)
for a one-command report, including two no-graph controls and all failed cases.
No weights or provider calls are needed to replay. If a run stops, keep the
original directory and use the suite's `account` command for partial results;
do not retry individual decisions. The proof finder is for human inspection
afterward, not an additional solver tool.

#### Optional foreground model comparison

**Without an API key:** the pinned local CPU pilot uses the same paired
JSONL suite. It reuses the previously recorded Qwen2.5-0.5B-Instruct revision,
asset hashes and inference packages; no automatic model download or model
selection is performed. Supply a local directory matching that pin.

```bash
python tools/sog_bench_graph_local.py plan --task-id sogb-g007 --task-id sogb-g010 --max-lookups 8 --output .astis/my-local-graph-pilot
python tools/sog_bench_graph_local.py run --output .astis/my-local-graph-pilot --plan-sha256 SAVED_DIGEST --model-directory PATH_TO_PINNED_ASSETS
python tools/sog_bench_graph_local.py replay --output .astis/my-local-graph-pilot --plan-sha256 SAVED_DIGEST
```

Save the printed digest before inference. The two conditions use fresh
conversations; the lookup condition lets the model choose its queries.
Only the selected prompt and actual lookup observations reach the model.
Raw generations and token IDs are preserved: no JSON repair, fence removal,
answer retry or extra evidence is inserted. Multiline output is consumed as
the emitted JSONL stream, including invalid lines, and the first final stops
the collector. Unconsumed output remains in the raw model record.

The fixed pilot allows 192 new tokens per turn and 8192 input tokens.
These small-model limits are experimental conditions, not recommended
limits for stronger models. A model-load/inference failure stops the run;
unfinished/unstarted cases remain unscored in `sog_bench_graph_suite.py
account`, not model failures. Complete replay checks messages, raw actions,
actual observations and deterministic scoring; it does not authenticate
inference or check that recorded token IDs decode to the text. An independent
tokenizer readback is a separate check. This runs graph JSON only, never
submitted Lean or generated commands. No held-out or calibrated result follows.

The [first recorded local graph diagnostic](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/tree/main/runs/20261117-bench-local-graph-first)
retains two families under both conditions. All four outputs violated the
action format: no valid final or lookup was made. Each condition records 0/2,
not evidence about mathematical ability or the effect of graph access. Raw
generations, actual observations and replayable accounting are available;
failures were not repaired or dropped.

With `OPENAI_API_KEY` configured outside Git, the separate adapter can run
both evidence conditions for one admitted task. Set an actual requested model
and its exact expected returned snapshot; neither is inferred from an alias.

```bash
python tools/sog_bench_graph_model.py --task-id sogb-g007 --model REQUESTED_MODEL --expected-model RETURNED_SNAPSHOT --max-lookups 8 --max-output-tokens 512 --output .astis/sog-bench/runs/my-graph-model-comparison
```

This makes paid API calls. The supplied-snapshot condition makes at most one
call; the fresh lookup conversation makes at most one per allowed lookup plus
one final call. There are no automatic retries or tool, filesystem or network
capabilities beyond the selected graph slice. The adapter uses the documented
[Responses function-call protocol](https://developers.openai.com/api/docs/guides/function-calling)
and retains the preselected condition order, exact prompts, raw requests and
responses, transport receipts and tool observations. Share no operator archive
as model input. HTTP/transport/identity failures remain unscored, not zero;
missing or invalid model finals remain selected. A partial comparison is not
a matched comparison. Keep both profiles separate and do not infer unseen
generalization, calibrated difficulty, Lean capability or authenticated model
performance from this public-dev graph-only pilot.

To verify a complete archive without credentials or new model calls:

```bash
python tools/sog_bench_graph_model_replay.py --task-id sogb-g007 --run .astis/sog-bench/runs/my-graph-model-comparison
```

Use the checkout bound in the original selection. Replay leaves the archive
unchanged and regenerates both condition prompts, every request, lookup
observation, first-final score and the comparison manifest from the recorded
response bytes. A re-signed hash list does not bypass these comparisons. A
complete HTTP error receipt stays unscored; if the transport saved no bounded
raw response, the archive cannot be fully replayed and must not acquire a
score. This verifies internal consistency, not provider authenticity or an
independent second model run.

See [README](README.md), [curriculum](curriculum.json), [continuing Goal](GOAL.md) and [license scope](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/blob/main/LICENSE_SCOPE.md).
