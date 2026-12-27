# When does a gradient bound survive reparametrization?

**sogb-054 · Optimisation · public development.** The task asks readers to
find exactly which part of a conclusion follows from a library theorem.
The public family is shared with sogb-002 and sogb-010. Provisional levels:
L4 for the proof and counterexample, L3 for the narrower Lean reconstruction.

- [Chewi, Lectures on Optimization, v1](https://arxiv.org/html/2605.07006v1#S2):
  [standing conventions, p. 12](https://arxiv.org/pdf/2605.07006v1#page=12),
  [Definition 2.5, p. 14](https://arxiv.org/pdf/2605.07006v1#page=14),
  [Exercise 2.3, p. 17](https://arxiv.org/pdf/2605.07006v1#page=17).
  Printed and PDF pages agree. The PDF matches the existing book pin
  `9e28afeacb0121b79691fadc6af9c145ccd787bffd2cf9c3f2310806112e644b`.
  This is an original question with added diagnostics, not a transcription.
- [Owned proof](../../../../AutoSamplingTheory/TechnicalLemmas/Analysis/StrongConvexPLPullback.lean#L28)
  and [nonlinear test](../../../../Tests/Shared/StrongConvexPLPullback.lean#L65).
  The proof uses the [first-order model](../../../../AutoSamplingTheory/TechnicalLemmas/Analysis/StrongConvexFirstOrder.lean#L45)
  and Mathlib's chain rule and adjoint identity. It constructs the minimizing
  preimage and the numerical inequality. It does not prove the composite is
  continuously differentiable. The projection and oscillatory example are
  prose only. No independent graph question or new Lean theorem is claimed.
- [Anonymous input](packets/anonymous-input.json), [blind reconstruction](decoder.json),
  [review input](packets/reviewer-input.json), [source and scoring review](source-review.json).
  Editorial acceptance checks this exact question, proof and four-point rubric.
  That is separate from trusted compilation, native model execution and calibration.
