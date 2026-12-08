# Markov-chain tools from PaperLib

Samplinglib keeps its own Lean 4.33.0/Mathlib pin. This opt-in Lake **package** imports Samplinglib itself, uses the same pinned Mathlib checkout, and preserves the upstream names. It does not change the root Lake configuration (part of the historical Bench evidence). It is a compatible **subset**, not a dependency on Lean 4.36. Do not install another package defining these module names in the same workspace.

```sh
lake -d integrations/paperlib-markov build MarkovIntakeCheck
python tools/paperlib_markov.py check
python tools/paperlib_markov.py search conductance
python tools/paperlib_markov.py find-lean glauber_grid_three_coloring_mixing
```

**Write a proof.** Open `integrations/paperlib-markov` as the Lean editor workspace. Start a file with `import SamplinglibMarkov` for both libraries, or import only `AtomicReversal` or `PaperLib.Probability.MarkovChain.UniformHitting`. See [a complete downstream proof](examples/NewProof.lean). From this directory, run `lake build` followed by `lake env lean examples/NewProof.lean`. From a separate Lake project on the same toolchain, require the subpackage (e.g. in your `lakefile.toml`, add a `[[require]]` named `samplinglib_paperlib_markov` with `path = "../Samplinglib/integrations/paperlib-markov"` adjusted for your checkout); then `lake build` resolves the imports normally. No `LEAN_PATH`, second compiler, or copied oleans.

**Credit.** The four files under `upstream/PaperLib/Probability/MarkovChain/` are from [The PaperLib contributors, Google DeepMind formal-papers](https://github.com/google-deepmind/formal-papers/tree/e40841e338ca701766205118b02a9f4339ceef94/PaperLib/Probability/MarkovChain), Apache-2.0. Their file headers and [license](upstream/LICENSE) are retained. The umbrella import, compatibility tests, guide and index are Samplinglib additions. No endorsement is implied. These files are third-party results, not new ASTIS-owned leaves.

| Import suffix | What can be reused | Boundary |
|---|---|---|
| UniformHitting | A time-inhomogeneous chain almost surely hits a measurable set when every admissible starting history has a uniform positive chance to reach it within a fixed block. | The initial law must be supported on the invariant starting region. Almost-sure hitting does not certify mixing. |
| HamiltonFilter | Prediction, Gaussian emissions and normalization in a two-regime hidden Markov model. | A Bayesian filtering update is not a draw from the posterior or a mixing-time theorem. |
| BernoulliRunCounts | Exact finite-word run counts and sums over the induced partition into step blocks. | The combinatorial partition does not require or establish independence of random steps. |
| RostShape | Explicit shape integrals and moment-convergence bridges for growth processes. | The algebraic/analytic bridges do not supply all probabilistic inputs to a shape theorem. |

## What was not imported

For offline reading, the [complete source ZIP](paperlib-markov-source.zip) contains all 213 original Lean files at their original paths and their upstream license. It is not a prebuilt library and contains no transitive packages. The check recomputes every Git blob, the recursive Git tree and the metadata from the actual archived source. Use `find-lean` to search exact code without downloading or checking out the external repository.

The [index](../../research-wiki/external-lean-libraries/paperlib-markov-index.json) includes **every nested module** with its blob ID, upstream title, imports and lexical trust flags. It is a search index, not a theorem checker. At this pin only eight modules directly import Mathlib alone. Four replay unmodified; the other four failed the direct 4.33 check: `BinomialDecay` (missing measure-scalar typeclass instance), `BirthDeathHardy` (new Mathlib module path), `GenerativeFlowNetwork` (induction alternative names), and `PolyaUrn/Basic` (changed finite-dimensional API, among other errors). These are compatibility failures, not refutations. No classification of the remaining modules as unprovable is implied.

In particular, `GlauberGridColoring.glauber_grid_three_coloring_mixing` (file/name shorthand) uses the upstream **megatheorem** command. Neither absence of a local text marker nor a successful upstream build excludes hidden transitive axioms. Do not count the catalogue as a set of checked declarations.

**Refresh:** use a clone containing the full fixed subtree, then run `python tools/paperlib_markov.py check --checkout PATH` to compare the index to the original commit, ignoring worktree changes. An intentional re-pin requires auditing the license, upstream toolchain/manifest, tree ID, all retained file identities and clean builds before updating the index with `refresh --checkout PATH`. Runtime checks and website generation do not contact upstream.
