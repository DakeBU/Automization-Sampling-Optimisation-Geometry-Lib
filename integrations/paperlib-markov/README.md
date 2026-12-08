# Markov-chain tools from PaperLib

Samplinglib keeps its own Lean 4.33.0/Mathlib pin. This opt-in Lake **package** imports Samplinglib itself, uses the same pinned Mathlib checkout, and preserves the upstream names. It does not change the root Lake configuration (part of the historical Bench evidence). It is a compatible **subset**, not a dependency on Lean 4.36. Do not install another package defining these module names in the same workspace.

```sh
python tools/paperlib_markov.py build
python tools/paperlib_markov.py doctor
python tools/paperlib_markov.py compat
python tools/paperlib_markov.py check
python tools/paperlib_markov.py search conductance
python tools/paperlib_markov.py find-lean glauber_grid_three_coloring_mixing
```

**Write a proof.** Open `integrations/paperlib-markov` as the Lean editor workspace. Start a file with `import SamplinglibMarkov` for both libraries, or import only `AtomicReversal` or `PaperLib.Probability.MarkovChain.UniformHitting`. See [a complete downstream proof](examples/NewProof.lean). From the repository root, `python tools/paperlib_markov.py build` also builds the example’s Samplinglib prerequisites and checks the proof. From a separate Lake project on the same toolchain, require the subpackage (e.g. in your `lakefile.toml`, add a `[[require]]` named `samplinglib_paperlib_markov` with `path = "../Samplinglib/integrations/paperlib-markov"` adjusted for your checkout); then `lake build` resolves the imports normally. No `LEAN_PATH`, second compiler, or copied oleans.

**Credit.** The complete Markov-chain modules are from [The PaperLib contributors, Google DeepMind formal-papers](https://github.com/google-deepmind/formal-papers/tree/e40841e338ca701766205118b02a9f4339ceef94/PaperLib/Probability/MarkovChain), Apache-2.0. `compat` reports byte-identical files separately from [attributed proof adaptations](compatibility.json); the counts are derived from the source closure. The unchanged archive retains all originals and [the license](upstream/LICENSE). The umbrella import, compatibility tests, guide and index are Samplinglib additions. No endorsement is implied. None is a new ASTIS-owned leaf.

**Troubleshooting version drift.** From the repository root, run `python tools/paperlib_markov.py doctor`.
It checks both effective Lean/Lake installations, both manifests and the Git revisions of already installed
dependencies without running `lake update` or rewriting a lock. If Lean is not installed yet, Elan may
install the pinned release. Run `build` for proof evidence:
CI also creates a fresh external Lake project, resolves the path dependency, checks the reader proofs without
a custom `LEAN_PATH`, and compares its resulting dependency revisions to Samplinglib's.

**Choosing a path-space result.** These four complete modules reuse the fixed-time Markov property from
[Tau Ceti](https://github.com/TauCetiProject/TauCeti/blob/d91980bdc255e6e50506be147ad9bcb88eb9fcc0/TauCeti/Probability/MarkovChain/MarkovProperty.lean)
directly or through their imports. Their statements answer different questions:

| Question | PaperLib import suffix | Not implied |
|---|---|---|
| Will a chain with a uniform chance to hit a target return arbitrarily late? | `SmallStep.UniformReachability` | A stationary law or positive limiting visit frequency |
| Can one bound the chance of staying safe at **every** time up to H? | `StochasticBarrier` | Infinite-horizon safety for an arbitrary chain |
| How does variance about the chain's own mean scale on a fixed time interval? | `SmallStep.NormanVariance` | An ODE limit, or a bound uniform over infinite time |
| Does an invariant Markov update increase the density's extended Lp seminorm? | `SpectralGapBernstein.BlockMGF` | A strict contraction rate or a cost transfer from TV proximity |

The separate `SpectralGapBernstein.JiangBernstein` module **does** give a tail bound: it assumes
a strict mean-zero operator-norm gap and the specified process law. Its nonstationary theorem additionally
requires absolute continuity and a finite density norm; positive burn-in does not guarantee strict improvement.
The [worked three-state example](examples/NewProof.lean) combines the actual nonreversible witness with the stationary
tail inequality, keeping its constants. No gap is asserted for an arbitrary sampler.

The external [reader proof](examples/NewProof.lean) applies the barrier to the actual halving kernel and the density estimate to Samplinglib's random-site heat bath. Both libraries compile in the same environment.

| Import suffix | What can be reused | Boundary |
|---|---|---|
| UniformHitting | A time-inhomogeneous chain almost surely hits a measurable set when every admissible starting history has a uniform positive chance to reach it within a fixed block. | The initial law must be supported on the invariant starting region. Almost-sure hitting does not certify mixing. |
| HamiltonFilter | Prediction, Gaussian emissions and normalization in a two-regime hidden Markov model. | A Bayesian filtering update is not a draw from the posterior or a mixing-time theorem. |
| BernoulliRunCounts | Exact finite-word run counts and sums over the induced partition into step blocks. | The combinatorial partition does not require or establish independence of random steps. |
| RostShape | Explicit shape integrals and moment-convergence bridges for growth processes. | The algebraic/analytic bridges do not supply all probabilistic inputs to a shape theorem. |

**A finite-path calculation.** With unit jump rates on sites $0,\ldots,N+1$,
the probability of reaching the right endpoint before the left from site $x$
is $x/(N+1)$. [The worked Lean proof](examples/NewProof.lean) obtains this by
specializing the uneven-rate formula in ChainExitProb: every resistance
weight is one. HomogeneousHitting answers eventual entrance, PotentialTheory
identifies the least superharmonic majorant, and ConductanceDigraph supplies
the directed network. TraceReduction preserves the exit probability when a
positive-out-rate vertex is eliminated under the boundary reachability assumptions;
it does not assert preservation of hitting times or mixing. These imports reuse
[Tau Ceti's absorbing-chain support](https://github.com/TauCetiProject/TauCeti/blob/d91980bdc255e6e50506be147ad9bcb88eb9fcc0/TauCeti/Probability/MarkovChain/Examples/Absorbing.lean).

## More importable modules

Five more complete modules are available in this package: **BirthDeathHardy** (weighted Hardy bounds and birth–death gaps), **GenerativeFlowNetwork** (finite DAG flow and trajectory balance), **PolyaUrn/Basic** (balanced urns and their process), **BinomialDecay** (survivor counts and hitting probabilities), and **RunLengthEmbedding** (exact finite-state embedding of run counts). The last one calls the retained Bernoulli-run module. All five preserve upstream public statements and definitions. In BinomialDecay the local private exponential change-of-variables proofs use the 4.33 Jacobian theorem on all of ℝ, not an added integrability assumption. Independent source comparison checked these diffs against the pin; this does not certify unrelated source modules or create Registry entries.

## Complete source archive and import boundary

**Drift and survival.** Two more modules share one dependency: [the Tau Ceti contributors’ quadratic exponential bounds](https://github.com/TauCetiProject/TauCeti/blob/d91980bdc255e6e50506be147ad9bcb88eb9fcc0/TauCeti/Analysis/SpecialFunctions/Exp/QuadraticBound.lean), included unmodified with [their own Apache-2.0 license](support/LICENSE). This is the revision in PaperLib’s upstream lock, not a dependency on the whole newer TauCeti package. The shared estimate bounds `exp(x)` above by `1 + x + x²/2` for nonpositive `x`; the module also provides a bound for `x ≤ c < 3` with `c ≥ 0`.

- `DriftAnalysis.NegativeDriftMGF`: geometric conditional jump tails imply integrability of a restricted exponential moment. Its one-step drift contraction is not a global hitting-time result.
- `DriftAnalysis.SymWalkSurvival`: a hyperbolic-cosine barrier gives survival at least 4/5 for an explicit killed lazy-walk recurrence, in the theorem’s time/radius regime. It is not an identification with an arbitrary process.

**From reversibility to a self-adjoint operator.** `SpectralGapBernstein.MarkovL2` builds the real and Hilbert-valued operators for a stationary Markov kernel. For a finite invariant measure, detailed balance is equivalent to self-adjointness on real L². The [worked example](examples/NewProof.lean) applies this to Samplinglib’s actual random-site heat bath, without full support. The module calls [Tau Ceti’s kernel powers](https://github.com/TauCetiProject/TauCeti/blob/d91980bdc255e6e50506be147ad9bcb88eb9fcc0/TauCeti/Probability/Kernel/Composition/Power.lean), retained unchanged under the same Tau Ceti license. The quantity called `markovSpectralRadius` is the norm on the mean-zero subspace: strict contraction requires a separate estimate. No general Bernstein inequality or sampler-specific mixing time follows here.

**Path laws and drift.** `FosterLyapunovDrift` gives a fixed-time tail bound along the actual homogeneous chain: one-step drift is iterated, then Markov’s inequality is applied to the time marginal. See the halving-chain example in [NewProof.lean](examples/NewProof.lean). `SmallStep/Defs` is the unchanged upstream development of rescaled increments, means, covariance and centered moments. Its symmetric two-atom calculation is not a diffusion approximation. Both modules share [Tau Ceti’s path-law construction](https://github.com/TauCetiProject/TauCeti/blob/d91980bdc255e6e50506be147ad9bcb88eb9fcc0/TauCeti/Probability/Process/MarkovChain.lean). The [support lock](support-sources.json) identifies every original, credits proof-only adaptations, and keeps the upstream and local hashes distinct. For an independent upstream comparison run `python tools/paperlib_markov.py check --support-checkout PATH_TO_TAUCETI` with the exact locked commit available.

For offline reading, the [complete source ZIP](paperlib-markov-source.zip) contains all 213 original Lean files at their original paths and their upstream license. It is not a prebuilt library and contains no transitive packages. The check recomputes every Git blob, the recursive Git tree and the metadata from the actual archived source. Use `find-lean` to search exact code without downloading or checking out the external repository.

The [index](../../research-wiki/external-lean-libraries/paperlib-markov-index.json) includes every nested module with its blob ID, upstream title, imports and lexical trust flags. The least import closure from Mathlib has two layers: eight direct modules, then RunLengthEmbedding. All nine have been built on 4.33. The audited support files unlock further complete modules. Use `python tools/paperlib_markov.py compat` for the current importable and source-only counts. The separate partial atomic reversal port does not make the full upstream TimeReversal module importable. Run `python tools/paperlib_markov.py compat TimeReversal` to inspect its direct imports; do not infer mathematical impossibility from this boundary.

In particular, `GlauberGridColoring.glauber_grid_three_coloring_mixing` (file/name shorthand) uses the upstream **megatheorem** command. Neither absence of a local text marker nor a successful upstream build excludes hidden transitive axioms. Do not count the catalogue as a set of checked declarations.

**Why not just install an older TauCeti?** [TauCeti v4.33.0](https://github.com/TauCetiProject/TauCeti/tree/300a11453493c8aed49d49a49409c79b8fd185c5) uses our exact Mathlib commit, but only **1 of the 82 distinct directly requested TauCeti module paths** exists there. The other 81 names are not evidence of a usable API; conversely absence of a path does not prove a mathematical result is missing. Run `python tools/paperlib_markov.py tau-audit --checkout PATH_TO_TAUCETI` for the reproducible list. For additional imports choose an actual consumer, compare statements in both pins and compile its smallest missing dependency; do not silently add a 4.36 package or manufacture compatibility theorems.

**Refresh:** use a clone containing the full fixed subtree, then run `python tools/paperlib_markov.py check --checkout PATH` to compare the index to the original commit, ignoring worktree changes. An intentional re-pin requires auditing the license, upstream toolchain/manifest, tree ID, all retained file identities and clean builds before updating the index with `refresh --checkout PATH`. Runtime checks and website generation do not contact upstream.
