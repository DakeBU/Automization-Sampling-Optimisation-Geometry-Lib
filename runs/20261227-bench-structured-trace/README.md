# Can a model select a proof path when it need not write JSON?

**Public development diagnostic, not a ranking.** Six existing path questions, one
per eligible compiled family, each run once in two conditions. All twelve
first submissions were well formed **by construction**. Neither condition
produced a submission with both an exact set and a correct evidence boundary.

| Observed | Snapshot | Model-directed inspections |
|---|---:|---:|
| Exact set of targets | 1/6 | 1/6 |
| Correctly declined a necessity claim | 1/6 | 1/6 |
| Both on the same task (original score) | 0/6 | 0/6 |
| Positive paths available in the supplied evidence | 11/11 | 5/11 |
| Missed positives / extra targets | 0 / 7 | 0 / 6 |
| Inspections | 0 | 20 |
| Input tokens (repeated prompts included) | 31,695 | 33,920 |
| Single-token decisions | 26 | 51 |

The snapshot set was exact only on g005; the lookup set only on g008.
The boundary was correct only on g007 in each condition. On g008 the lookup
transcript did not even expose the positive path. Conversely, g010 and g011
exposed all positive paths in lookup mode yet both sets included extra targets.
Seeing evidence, naming a set and interpreting the evidence are different.
Both post-hoc controls (always pick all / none and deny necessity) scored zero.
These observations do not identify a cause, establish a graph benefit, or
estimate a model's ability to prove mathematics.

## Reproduce offline

```bash
python tools/sog_bench_graph_choice_report.py --output runs/20261227-bench-structured-trace --plan-sha256 a9b664003124923313803b088c6e9c6e183bc276330a0ce8abe5d6e439e887fb
python -m unittest tools.tests.test_sog_bench_graph_choice
```

[Issue #483](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/483)
specified the six IDs, access conditions and eight-inspection cap before
collection. [The plan](suite/selection.json) pins the prompts, task bindings,
model revision, asset hashes, packages and policy. Qwen2.5-0.5B-Instruct ran
locally on CPU without provider calls. No solver saw reference answers, proof
guides, operator records or other trajectories. Public exposure before the run
is unknown. This is separate from the [unedited JSONL trial](../20261117-bench-local-graph-first/README.md);
the tasks, action space and output constraints differ.

Each [decision](choices) records the supplied messages, input IDs, permitted
tokens' logits, selected token and elapsed time including tokenization.
[Action traces](suite/runs) include observations, first submissions and scores.
On the collection machine, re-tokenizing all 77 inputs and selected labels
matched the captures. The offline replay checks framing, evidence, greedy
decisions, action bytes, grades and a pinned capture digest; it does not run a
tokenizer or attest model identity, inference or timing. In particular g010's
snapshot took over 1,000 seconds of recorded wall time; do not infer a speed
comparison. No weights, generated code, independent assessment or private
results are included.
