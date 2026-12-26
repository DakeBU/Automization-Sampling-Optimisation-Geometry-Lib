# Reversing a countable Markov chain

If the chain is in equilibrium and we watch a transition backward, what law should the previous state have? How can we tell whether the backward chain actually equals the forward one?

This focused **compatibility port** brings one slice of [Google DeepMind's Formal Papers / PaperLib, `TimeReversal.lean`](https://github.com/google-deepmind/formal-papers/blob/e40841e338ca701766205118b02a9f4339ceef94/PaperLib/Probability/MarkovChain/TimeReversal.lean#L67-L230) onto Samplinglib's Lean **4.33.0**. The code is adapted from the PaperLib contributors' [Apache-2.0-licensed repository](https://github.com/google-deepmind/formal-papers/blob/e40841e338ca701766205118b02a9f4339ceef94/LICENSE); changes to definitions/proofs and local reuse are identified in the source header. This packet can be replayed with local Samplinglib, not just with the upstream project. It is outside the production import root and does **not** award Registry, textbook or whole-paper credit.

## What to read

Let `K` be a kernel on a countable measurable space with measurable singletons and let π be a measure. Write `πₓ = π{x}` and `Kₓᵧ = K(x,{y})`. The definition does not require either a finite stationary law or a Markov kernel.

1. **Turn the arrow around.** At an atom with `0 < πₓ < ∞`, the reversed row gives y mass `πᵧ Kᵧₓ / πₓ`. This is the probability-flow version of Bayes' rule. The whole row is constructed as a scaled counting measure with this density, not guessed from a matrix. At null or infinite atoms, PaperLib deliberately picks the point mass at x. [Definition and local singleton formula](AtomicReversal.lean).
2. **Why the row has mass one.** Assume π is σ-finite and stationary for K. The countable bind integral gives `∑ᵧ πᵧ Kᵧₓ = πₓ`. A positive atom is finite, so dividing by its mass normalizes that row. At a null atom the fallback already has mass one, and each incoming flux is zero because it is a nonnegative summand of zero. Thus the flux identity `πₓ K*ₓᵧ = πᵧ Kᵧₓ` holds at **all** atoms, including null ones (`flux`, `markov`).
3. **Stationarity and the second reversal.** If K is also Markov, summing dual flux over x gives `∑ₓ πₓ K*ₓᵧ = πᵧ ∑ₓ Kᵧₓ = πᵧ`. Reversing the flux identity again recovers K on every positive atom; the second assertion does not need forward row normalization (`invariant`, `involution_on_positive`).
4. **Do the two directions agree?** Forward/backward equality on positive atoms is equivalent to reversibility, assuming only σ-finiteness and stationarity. In one direction apply detailed balance to singletons and divide by the positive finite mass. Conversely use dual flux and the equality of rows, or zero mass at the other states; Samplinglib's [atomic-to-setwise balance theorem](../../AutoSamplingTheory/TechnicalLemmas/Probability/KernelReversibility.lean) then yields actual measure-theoretic reversibility. This last implication genuinely calls the local theorem. It does not rely on a separately installed TauCeti theorem.
5. **An actual consumer.** [The regression](AtomicReversalTests.lean) instantiates the construction with the library's [ordered two-bit heat-bath example](../../AutoSamplingTheory/ExampleCases/DiscreteSampling/OrderedHeatBath.lean). Both directions preserve the same full-support probability and reversing twice recovers the sweep, but reversing once changes it. The computed forward and backward oriented fluxes in the parent are 9/128 and 3/128. A second test exercises the actual fallback definition at both exceptional atom types.

**Boundary.** Sigma-finite measures need not have strictly positive atoms. We do not recover arbitrary forward transitions from the null-atom fallback. We also do not transport time reversal to a general non-atomic state space, identify prefix/path laws, or deduce a mixing theorem. Those need additional objects, not a change of labels. The full upstream module (including trajectory laws and example chains) is not claimed to have been replayed by this test.

## Local replay

Run from the repository root with the pinned Lake packages available:

```sh
python proof-attempts/paperlib-markov/check_atomic_reversal.py
```

Optionally pass `--lake-root PATH` for another prepared checkout with identical toolchain and manifest. The test elaborates both Samplinglib parents from this checkout and the two packet files into a fresh temporary directory; it requires a kernel axiom receipt for each of the five assertions and the concrete regression, and rejects axioms outside Lean's standard three. No full-project recompilation, external Lean package, or network request is needed once the pinned dependencies are installed.

**Review scope, 2026-12-08.** An independent reviewer compared the atomic construction and its boundaries against the pinned PaperLib source, then replayed the regression from the Samplinglib sources with the pinned dependencies. All six axiom receipts contained only the allowed standard axioms. Reviewed source SHA-256: `82c407da5b1ca2b5bf05a08a97483386ad209d9a7649aa5a4443f79b313b5787`; tests: `df1e767897e75db76b8d6d145411f09b15670d5097cc88b41c5d58d90f5340ff`. This was a source-aware review, **not** a blind decoder receipt or a production certification.
