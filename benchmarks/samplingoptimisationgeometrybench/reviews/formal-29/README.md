# Which way does a query lower bound travel?

**sogb-056 · Lower Bounds / Optimisation · public development · L4/L4
(provisional).** The algorithm goes from a strongly convex solver to a convex
one. An impossibility result goes the other way, provided it rules out
**every** program in the target model. A fixed-step example does not do that.

This is an original question on the small-error regime of Sinho Chewi's
[Lectures on Optimization, v1, §4.1, Lemma 4.2](https://arxiv.org/html/2605.07006v1#S4.SS1)
and [§1.1](https://arxiv.org/html/2605.07006v1#S1.SS1), not a numbered
exercise. Samplinglib specifies a deterministic interpreter with exact
value/gradient replies, properness for compact balls, a gradient Lipschitz
bound and natural-valued fuel. Its bound is not an equivalence between
arbitrary oracle models or a claim about machine time.

## Read the proof by obligation

1. [Certify the objective](../../../../AutoSamplingTheory/TechnicalLemmas/Analysis/QuadraticRegularizationFirstOrder.lean#L21).
   The true gradient changes by a known linear term. Use the declared
   smoothness bound before evaluating the budget.
2. [Construct the minimizer](../../../../AutoSamplingTheory/TechnicalLemmas/Analysis/QuadraticRegularizationTransfer.lean#L22).
   A compact ball suffices. The comparison at the original minimizer
   supplies both the radius and the remaining half of the accuracy budget.
3. [Read the interpreter](../../../../AutoSamplingTheory/TechnicalLemmas/Analysis/QuadraticRegularizationOracle.lean#L18)
   before [the simulation](../../../../AutoSamplingTheory/TechnicalLemmas/Analysis/QuadraticRegularizationOracle.lean#L33).
   Zero fuel does not preclude an immediate halt. The successful run must
   actually return a point; a bound on an exhausted run would be useless.
4. [Put the parts together](../../../../AutoSamplingTheory/TechnicalLemmas/Analysis/UniformRegularization.lean#L22).
   The callbacks precede the objective quantifier. Try finding where
   monotonicity of the budget might seem necessary, then check the exact
   equality in `hratio`. See also the [one-query test](../../../../Tests/Shared/UniformRegularization.lean#L14).

Lean reconstructs the forward implication. The conditional impossibility
argument and the limitation of fixed-method evidence are assessed in prose.
The links above identify existing proofs, not a new compiler graph or score.

[Anonymous input](packets/anonymous-input.json) ·
[Independent reconstruction](decoder.json) ·
[Source packet](packets/reviewer-input.json) ·
[Independent comparison](source-review.json).
