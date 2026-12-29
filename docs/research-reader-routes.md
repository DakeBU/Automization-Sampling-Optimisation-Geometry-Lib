# Subject readers and the next lower-bound route

This is the 2026-11-09 user-directed reader/formalization lane, coordinated in
[issue #388](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/388).
It does not claim another collaborator's proof cells or replace the four-paper
phase order. Recheck current main, PRs and cell ownership before every proof packet.

## Where things belong

| Reader question | Canonical destination |
| --- | --- |
| Which sampling setting/method should I study? | `sampling/index.html`, then SampleWiki's regime-first directory |
| How does the textbook argument work? | Existing source-aligned textbook chapter/section |
| What does this paper add? | One canonical SampleWiki paper reader: statement → proof route → verified work |
| What cannot algorithms do? | `lower-bounds/index.html`, independent of Log-Concave Sampling |
| What is the finite-state starting point? | `libraries/discrete-sampling/index.html` → actual random-scan law → reversibility → open quantitative adapters |
| What is proved, reviewed or still missing? | Existing publication/semantic/Frontier evidence projected to `/progress/` and the local reader |
| Which lemma is actually reused? | Exact existing `decl:` node and its canonical owning module/lesson |
| Which method is analogous across domains? | Reviewed Functor family with hypothesis adapters; never a fabricated solid Lean edge |

Do not add a paper/frontier classification level inside SampleWiki. Its sampling
regimes remain first. Lower Bounds is a thematic cross-library door, not an
eighth textbook. MCMC is a method lens, discrete is a state-space lens, and strong
log-concavity/LSI are target assumptions. The new nonlinear query paper concerns
continuous targets; it must not be filed as Discrete Sampling.

The first screen should answer the question, show a few meaningful next actions,
and state the proof boundary. Detailed source inventories, evidence and supporting
calculations go behind descriptive disclosures or focused pages. Never put all
Lean in a detached final appendix: keep each exact statement/proof fold beside
the corresponding authored mathematical proof. Avoid duplicated full proof DOM.

### Two lower-bound questions, one shared graph

Lower Bounds first splits by the quantified algorithm class, not by textbook:
**algorithm-specific** (MALA, specified leapfrog HMC, midpoint schemes and
method sharpness) versus **general within an explicit oracle model** (optimisation,
Gaussian query complexity and nonlinear SLC/LSI targets). A general oracle
claim still has information, randomization, adaptivity, initialization and cost
restrictions; it is not an unrestricted impossibility theorem.

Method readers link back to the matching algorithm chapters (Chewi5.2,7.5,7.6)
and the existing Methods × targets nodes. Reversible-kernel/Dirichlet conventions
connect MCMC and discrete sampling; integrator recurrences connect numerical
upper/lower analyses; information restriction and separation connect oracle
arguments across optimisation and sampling. These reading relations do not add
solid Lean implications. Reuse an exact declaration only when the hypotheses
and actual call are present; compare mechanisms in reviewed Functor adapters.

Initial primary reading references are Lee–Shen–Tian (NeurIPS2021,
arXiv2106.05480) and Wu–Schmidler–Chen (arXiv2109.13055v2 / JMLR2022).
Their MALA/HMC lower bounds are reading/formalization targets, not newly admitted
proofs. Warmness regimes, relaxation versus mixing time, fixed versus randomized
trajectory policies and gradient queries per transition must stay distinct.
Do not transfer a leapfrog bound to SPHMC merely because both names contain HMC.

## Zhou–Suzuki, arXiv:2611.05813v1

Source/title/authors/license/PDF fingerprint and the three restatements live once
in `website/content/samplewiki_companion_frontiers.json`. The preliminary source
outline is there too. `functor_hypergraph.json` carries the matching citation,
not an invented transport theorem. The source is CC BY 4.0; the reader is an
attributed ASTIS adaptation. No endorsement is implied.

Primary reader: `example-cases/samplewiki/companions/slc-lsi-query-complexity.html`.
Cross-links: Lower Bounds; SampleWiki; the existing textbook research-extension
projection with Chapters 2, 4 and 9 as reading context. These chapter placements
are not source-text theorem claims or new formal dependencies. Optimisation §4
is relevant for the oracle perspective, not a proved rate-preserving reduction.

Keep three closures separate:

1. Theorem 4: measurable exact oracle model, Gaussian conditioning/decoupling,
   gated tensor hard family, algorithm test failure, target mass moments,
   admissibility conditioning and dimension padding. Its §6.5 proof directly
   gives the capped-query bound.
2. Theorem 8: the actual correlated unknown initializer, two-sided warmness,
   shifted-Gaussian comparison, localization/slab estimates, query truncation,
   and padding. One initializer sample is not an initializer-density oracle.
3. Theorem 9: hidden-cap family and test, local/angular/global functional
   inequalities, common Gaussian warmness, parameter scaling and expected cost.
   No convexity premise is added to the LSI class.

The full paper remains open. An outline is not exhaustive source-region coverage
or a Statement Seal. Before a main theorem is sealed, enumerate its substantive
source proof regions and cited/approximation steps, then obtain independent
topology review. Preserve exact quantifiers, measures, constants and domains.

The first integrated packet is Fact 12, §6.4, Eq. (60): for nonnegative real
g,b with g+b>0, `b/(g+b) ≤ b+(1-sqrt g)^2 ≤ b+(1-g)^2`. PR #392 merged this
one independently reviewed scalar edge; its Cell and publication binding retain
the actual evidence. PR #393 merged the Gaussian symmetry/cosh ingredient of
Fact 10 in the existing Probability layer. The subsequent literal positive-scale
truncation and actual-Gaussian-variable adapter have passed independent review;
their integration/merge/purification state is read from the canonical Cell, not
inferred from this route description. On a proof page, show the theorem and its
three mathematical moves first; keep the full construction in a named, initially
closed definition fold, with exact Lean adjacent to both explanation layers.
See `research-wiki/paper-contributions/SlcLsiQueryComplexity/energy-truncation-integration.md`
for the next boundary: actual coefficient law → conditional level iteration →
actual normalizer moments → Theorem 7's normalization argument. These remaining
arrows are a plan until the corresponding Lean declarations actually call each other.
The subsequent applications must prove their own measurability, positivity,
independence and moment bounds; those do not become extra premises of Theorem 7.

**Which branch needs which normalizer?** Follow the warm-start reference law
from the [spatial moment](../AutoSamplingTheory/ExampleCases/SlcLsiQueryComplexity/SpatialMoment.lean)
after Eq. (51), through [the product integral and Fubini](../AutoSamplingTheory/ExampleCases/SlcLsiQueryComplexity/JointLinearMoment.lean)
in Eq. (70), to [the position marginal](../AutoSamplingTheory/ExampleCases/SlcLsiQueryComplexity/ReferenceLocationLaw.lean)
in Eq. (71). The last step identifies the density on measurable position
events; it neither conditions the coefficients nor bounds a query transcript.
There are two different laws in the shell comparison:

1. For the baseline, the [standard Gaussian squared-norm moment](../AutoSamplingTheory/TechnicalLemmas/Probability/StdGaussianQuadraticMGF.lean)
   controls both tails of a variance-2/3 block. A union bound over the
   $h+1$ blocks gives [Eq. (53)](../AutoSamplingTheory/ExampleCases/SlcLsiQueryComplexity/BaselineShell.lean).
   The logarithm estimates use the odd-power series for $0\le r<1$;
   the two substitutions are $r=5/59$ and $r=43/443$.
2. For the [actual reference position marginal](../AutoSamplingTheory/ExampleCases/SlcLsiQueryComplexity/ReferenceShell.lean),
   the position density relative to the baseline equals its maximum on the entire shell.
   The normalizer cannot exceed this maximum; hence the shell gains mass, and
   its complement inherits the same finite bound. This last conclusion does **not**
   follow just by dividing the outside probability by the inside probability.
   Neither an adaptive query transcript nor a conditional coefficient law is being bounded.

**How do you actually sample the two reference coordinates in Eq. (65)?**
Draw the position $X$ from the Eq. (71) position marginal, independently draw a
standard Gaussian coefficient vector $Z$, and return $(Z+s(X),X)$.
Why is this the right joint law? At a [fixed position](../AutoSamplingTheory/ExampleCases/SlcLsiQueryComplexity/ReferenceCoefficientSlice.lean),
completing the square turns the normalized coefficient weight into translation
by the measurable shift $s(x)$. For a [joint event](../AutoSamplingTheory/ExampleCases/SlcLsiQueryComplexity/ReferenceJointShift.lean),
integrate its fixed-position sections against the actual position marginal.
Subtracting the shift recovers the product law: it is the **centered**
coefficient, not the original one, that is independent of $X$. This proves
the coefficient–position part of [Eq. (65)](https://arxiv.org/html/2611.05813v1#S7.E65),
not the hidden direction, random seed, or comparison with the nonlinear warm input.

Separately, [Lemma 6.2](https://arxiv.org/html/2611.05813v1#S6.SS2)
compares the **nonlinear** gated masses to the same scale. That branch needs the
earlier gates' measurability and a conditional estimate at each level; exchanging
the integrals of the linear weight does not supply either fact.

## Discrete Sampling work, without duplicate foundations

The previous source inventory's `scaffold` flags do not erase already reviewed
shared heat-bath results. The subject reader resolves the existing
`proof_readers.json` entries and their build/Cell/semantic evidence. It does not
mark the whole CSV chapter formalized. The exact Boolean specialization and
source repair boundaries remain in each focused proof reader.

The next analytic path is finite reversible Dirichlet pair-sum identity →
appropriate gap/entropy contraction → model-specific estimates, not another
stationarity wrapper. Fix total/per-site clock, positive support, feasible
pinnings and discrete-time periodicity. Read the existing reuse audit before
MLSI work: totalized `Real.log` at zero is not standard jump dissipation.

## Maintenance and acceptance

`subject_readers.py` owns the small subject orientation; it links canonical
proofs without copying them. `samplewiki_companions.py` owns the paper projection;
`samplewiki_placements.py` already puts admitted bindings in textbook extensions.
No new progress ledger is introduced. Publication status and compiler graph truth
continue to use their existing sources and checks.

Run focused tests, then the canonical site build/check once on the stable batch:

```bash
python -m unittest tools.tests.test_subject_readers tools.tests.test_lower_bounds tools.tests.test_samplewiki_navigation tools.tests.test_samplewiki_companions tools.tests.test_discrete_sampling
python website/scripts/build_site.py
python website/scripts/check_site.py
```

Run browser checks with Playwright and an installed Chromium browser; on Windows
an existing Edge installation can be selected with `--channel msedge`:

```bash
python website/scripts/check_subject_readers_browser.py
```

The check serves the built site only for its duration, closes the server, and
saves desktop/mobile screenshots under ignored `.astis/subject-reader-browser/`.
Finish the build before starting checks; do not regenerate `_site` while a
validator is reading it.

Actually inspect desktop/mobile entry → statement → proof → adjacent Lean,
rendered MathJax, the new source outline and an existing exact Lean node. Record
PR/merge/deployment separately. Lean changes additionally require the existing
Statement Seal, focused compile, independent encoder–denoiser/source review,
publication/graph gates and root tests. A reader batch does not finish the Goal.
