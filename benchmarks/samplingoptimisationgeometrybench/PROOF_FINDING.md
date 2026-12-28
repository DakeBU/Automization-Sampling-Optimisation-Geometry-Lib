# Does the proof finder help a reader?

[Try the six guides](https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/benchmarks/samplingoptimisationgeometrybench/proof-finder/index.html)
· [Evaluation boundary](EVALUATION.md)

A path is useful if a reader can locate the proof step, explain its
hypothesis and avoid an invalid generalization. This is a walkthrough and
a proposed usability check, **not** a human result, graded Bench item or
claim that visualization improves accuracy.

## Try it: where does a transport plan get mass one?

Open the [transport guide](https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/benchmarks/samplingoptimisationgeometrybench/proof-finder/transport.html).
Start at the strict Wasserstein triangle estimate. It chooses two plans with
costs below the supplied thresholds. Follow the gluing step, expand its Lean
proof and find the two local probability instances. They come from a marginal,
not from the cost estimate. Compare with the norm inequality. A missing
path there only describes the selected graph, not all possible proofs.

The arrows here go **from the proof to an ingredient it mentions**. The
library map uses the reverse convention and also contains non-proof links.
The same lemma can be reused in a second guide; do not concatenate two
different projections into a new formal path.

## Share the exact step you want to discuss

Open the question on a step card before reading Lean. It shows which objects
are substituted, the calculation, and the limit of that argument. Copy
**Link to this step** to reopen that explanation. The next disclosure locates
the name in the proof; the full declaration is separate. Changing the route
hides the example-specific calculations.

- [Mass one in gluing](https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/benchmarks/samplingoptimisationgeometrybench/proof-finder/transport.html#why-isProbabilityMeasure_of_isCoupling_left)
  and [mass one for bounded costs](https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/benchmarks/samplingoptimisationgeometrybench/proof-finder/feature-law.html#why-isProbabilityMeasure_of_isCoupling_left)
  use the **same** lemma for different reasons. At that node, try the
  [row-sum comparison](https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/benchmarks/samplingoptimisationgeometrybench/premises/index.html#sogb-015).
  Change equality to an upper bound, decide whether the step still works,
  then follow either link back to the proof that needs it. This is a practice
  example, not another graph edge. It is excluded from the offline study.
- [Which half of the step theorem?](https://dakebu.github.io/Automization-Sampling-Optimisation-Geometry-Lib/benchmarks/samplingoptimisationgeometrybench/proof-finder/lower-bounds.html#why-optimal_gradient_step)
  Follow the highlighted call to the second projection. The next edge leads to
  a bound used for the first projection. A route through declarations is not
  a dependency proof for every conjunct of their conclusions.

These are teaching notes attached to checked references, not new formal
claims or separate scored questions. Do not give these links to a solver
in a closed-book trial or a reader assigned to source search alone.

## Run a comparison with a colleague

The [local comparison kit](readers/README.md) distributes one of these two
prompts per reader. Both arms search the same revision of the technical Lean
library; the guide arm additionally has the six interactive paths. The guide
is bundled, not the changing public website. No real participants are bundled.

Use readers who have not already seen the relevant guide. Give **one** of
the following prompts to each reader, not this page or the key. Within each
prompt randomly assign readers to one of two starting points:

- **Source:** the repository at the same commit, with ordinary file search.
- **Guide:** the same repository plus the proof-finder index, with its
  explanations, path controls and exact source jumps.

Allow the same time and the same source access in both arms. Agree on the
time limit before starting; do not provide AI hints, an answer or a second
attempt. A reader who has seen a worked guide can instead give design
feedback, outside this comparison. This compares the **whole guide** with
source search, not the isolated effect of drawing arrows.

**A · Transport.** In `wassersteinDistance_lt_add_of_lt`, find where the
two chosen plans are treated as probability measures. Which marginal
justifies each use? Does this require an optimal plan? Give the source
locations and the argument.

**B · Sampling.** In `randomScan_apply_singleton`, why can the proof
use an ordinary event-conditional law at the supplied state? Find the
coordinate-update step, explain what stays fixed, and say what could go
wrong on a null fibre. Give the source locations and the argument.

Record one row locally per assignment, including timeouts and failures.
Use no names or contact information. The site does not collect these data.

```csv
commit,prompt,arm,limit_seconds,outcome,seconds_to_first_correct_source,location,reason,boundary
```

Use `complete`, `timeout`, `withdrawn` or `unavailable`. Leave unobserved
values blank. Have someone unaware of the arm mark the following three
checks separately (1 or 0), accepting correct alternative explanations.
Keep the source lines and mathematical justification for adjudication.
Report counts and denominators by prompt and arm, missing outcomes and
time to a correct source among successful searches separately. Do not
drop timeouts, impute missing times as zero, or call click counts utility.
Do not publish participant data without consent.

<details>
<summary>Facilitator key · open only after the first answer</summary>

**A.** Location: the [strict triangle proof](../../AutoSamplingTheory/TechnicalLemmas/Measure/WassersteinTriangle.lean#L42)
calls [gluing](../../AutoSamplingTheory/TechnicalLemmas/Measure/TransportGluing.lean#L81);
its two `letI` lines use the [left marginal lemma](../../AutoSamplingTheory/TechnicalLemmas/Measure/Transport.lean#L81).
Reason: for a plan with first marginal $\mu_i$, the preimage of the whole
space under the first projection is the whole product. Therefore
$\gamma_{ij}(E\times E)=\mu_i(E)=1$, with $i=1$ and $i=2$, respectively.
Boundary: being below the two thresholds suffices; attainment of the
infima is not used. The middle marginal agreement is a separate requirement
for gluing.

**B.** Location: the [random-scan proof](../../AutoSamplingTheory/TechnicalLemmas/Probability/RandomScanHeatBath.lean#L38)
establishes `hpos` for each index and uses the [positive-fibre identity](../../AutoSamplingTheory/TechnicalLemmas/Probability/CoordinateHeatBathConditional.lean#L21).
Reason: $F_i(x)=\{z:z_{-i}=x_{-i}\}$ contains $x$, so
$\mu(F_i(x))\geq\mu(\{x\})>0$. The [block update](../../AutoSamplingTheory/TechnicalLemmas/Probability/HeatBath.lean#L44)
fixes the retained block with a Dirac mass and resamples the other block.
Boundary: at a null fibre, normalization by its mass does not justify
that pointwise identity. A chosen conditional kernel can still have a value
there. A zero-mass singleton alone does not imply a zero-mass fibre.

</details>

## What motivated these checks?

[Explorable Proofs](https://arxiv.org/abs/2604.02598v3) links written
steps to formal representations and studies comprehension.
[Lean Graph Search](https://arxiv.org/abs/2610.22339) and
[LeanSearch v2](https://arxiv.org/abs/2605.13137) investigate retrieval
and downstream proof success. These are preprints, not evidence about
this website. The separate [model pilot](../../runs/20261227-bench-structured-trace/README.md)
measures structured graph answers, not readers or theorem proving.
