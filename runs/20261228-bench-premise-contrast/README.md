# Does the conclusion survive a change of premise?

[Pre-collection commitment](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/501#issuecomment-8152219867) · [Questions, solutions and two independent agent reviews](../../benchmarks/samplingoptimisationgeometrybench/premises/) · [Plan](plan.json) · [First decisions](decisions/) · [Scores](report.json)

A single answer can look right because a model prefers the first option. We kept the claim fixed, changed one assumption and asked the model to decide each version twice, swapping the answer order. A family passes only if **both cases are right in both orders**. This is public practice on six existing families, not 48 independent problems, a leaderboard or a test of proof writing.

## One CPU run, Qwen2.5-0.5B-Instruct

| Input | Correct choices | Disagreements after swapping labels | Valid case right both ways | Invalid case right both ways | Complete families |
| --- | ---: | ---: | ---: | ---: | ---: |
| Question alone | 10/24 | 8/12 | 1/6 | 0/6 | 0/6 |
| Same rule supplied to both cases | 10/24 | 8/12 | 1/6 | 0/6 | 0/6 |

No failures or omissions. The model chose A 20 times in each condition. The rule changed two of 24 matched choices, one in each direction. The aggregate scores alone hide this. Individual scores should be read against the controls: always choosing A, always saying “follows” and always saying “not guaranteed” each get 12/24 and pass zero families. Only the first of these controls changes meaning on every order swap.

For example, two kernels can preserve the uniform law but their mixture can lose it when the weight depends on the current state. A constant weight can be pulled outside the sum. On two states, mixing the identity and the swap with respective identity weights 3/4 and 1/4 makes both rows (3/4, 1/4). The counterexample pinpoints the step the reader needs to check. The Lean anchor is for the parent task, not a certificate for both variations.

## How to check it

Run from the repository root with Python alone. The command verifies the frozen plan, reviewed parent bindings, full set of decision records, message hashes, allowed choices, winning logits and byte-identical report. No model or network is needed.

```sh
python tools/sog_bench_premises.py replay --output runs/20261228-bench-premise-contrast --plan-sha256 36c3e4551f8fa573b1929f40e8b2d7d67e05233e7f6049a95c366c042f3a3394 --decisions-sha256 3e7db3f2fcf043be09e83026c1480b7da6e1bdf4a062bf42eaee75df590180e0
```

Plan and capture hashes in CI are supplied independently of the report. Each decision used a fresh chat, no search, feedback or retry, and a single greedy token restricted to A or B. Each file name encodes the public parent, variant index, condition and order (AB = A means follows; BA reverses that mapping). Only the two messages were passed as content. The model revision, asset digests, CPU settings and adapter hashes are in the plan. Local offline re-tokenization matched all 48 input sequences and decoded choices. Replay checks archived records, not the authenticity of a model or wall clock. The timings are not hardware-normalized.

Anonymized blind solutions and a separate source check preceded model collection. They are agent reviews, not human judgments. None of these six families is eligible for a fresh private split. Prior model exposure is unknown. A supplied rule is neither retrieved evidence nor a proof. No conclusion about the usefulness of hints, graphs or any other model follows from this pilot.
