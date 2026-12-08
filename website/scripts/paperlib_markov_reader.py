"""The Markov-chain intake reader, projected from the immutable external inventory."""
from html import escape
from pathlib import Path
import re
import paperlib_markov as intake

ROOT = Path(__file__).resolve().parents[2]
PACKET = ROOT / "proof-attempts/paperlib-markov"
FILE = PACKET / "AtomicReversal.lean"
URL = f"{intake.REPO}/blob/{intake.PIN}/{intake.PREFIX}"


def exact(name, src):
    # Preserve the statement + proof from the compiled file; do not hand-copy Lean.
    start = re.search(r"(?m)^(?:theorem|def) " + re.escape(name) + r"\b", src)
    if not start:
        raise ValueError("Missing displayed Lean declaration: " + name)
    rest = src[start.start():]
    end = re.search(r"\n\n(?:/--|private theorem |end )", rest)
    return escape(rest[:end.start() if end else None].strip())


def render():
    data = intake.load()
    native = intake.validate_vendor(data)
    src = FILE.read_text(encoding="utf-8")
    def anchor(path, title):
        return f'<a href="{URL}/{escape(path, quote=True)}">{escape(title)}</a>'
    proofs = [
        ("backward", "What if the current state has mass zero?",
         r"For \(0<\pi_x<\infty\), set \(K^*(x,y)=\pi_yK(y,x)/\pi_x\). At a null or infinite atom choose the point mass at \(x\). This specifies a version there; it is not forced by the observed flow."),
        ("flux", "Why does the backward flux match?",
         r"Invariance gives \(\sum_y\pi_yK(y,x)=\pi_x\). At a positive atom, multiply the definition by \(\pi_x\). At a null atom the nonnegative summands are all zero. Sigma-finiteness excludes infinite singleton mass."),
        ("markov", "Why is every backward row a probability?",
         r"The incoming mass at \(x\) is \(\pi_x\), so the normalized row sums to one. The fallback row also sums to one. This step does not assume the forward kernel is Markov."),
        ("invariant", "Is the same measure stationary backwards?",
         r"Now assume the forward kernel is Markov. Sum the flux identity in the other direction: the forward row sums to one. Equality on all singletons determines a measure on this countable space."),
        ("involution_on_positive", "What happens if we reverse twice?",
         r"Use flux twice and cancel the finite positive mass of the starting atom. This recovers the original row on positive atoms, with no equality claimed off support."),
        ("reversible_iff_fixed_on_positive", "When can a stationary movie be played backwards?",
         r"The forward chain is reversible exactly when its rows equal the reverse on positive atoms. The singleton balance test supplied by Samplinglib turns those atomic equations into the setwise detailed-balance condition."),
    ]
    rows = "".join(f'<details><summary>{title}</summary><p>{proof}</p><details><summary>Exact Lean: {name}</summary><pre><code class="language-lean">{exact(name,src)}</code></pre></details></details>' for name,title,proof in proofs)
    by_path = {r["path"]: r for r in data["modules"]}
    routes = [
        ("How long until the chain hits a set?", ["UniformHitting", "HarmonicHittingTime", "AbsorbingMarkovChain/Moments"]),
        ("When does equilibrium forget its starting point?", ["Conductance", "Reversible/SpectralGapMixing", "PoincareVarianceDecay"]),
        ("How can two copies of a chain meet?", ["TrajectoryCoupling", "WilsonCoupling", "Controlled/SamplingCoupling"]),
        ("What controls returns on an unbounded space?", ["FosterLyapunovDrift", "HarrisErgodic", "NummelinSplitting"]),
        ("How do conditional updates build a sampler?", ["GibbsAveraging", "ProximalSampler", "IsingProximalSampler/Decomposition"]),
        ("What changes if only observations are visible?", ["HamiltonFilter", "HiddenMarkov", "ForwardFiltering"]),
        ("What structure survives a change of representation?", ["KernelInterop/MatrixKernelEquiv", "TimeReversal", "TransitiveLumping"]),
    ]
    trail = ""
    for question, names in routes:
        items = []
        for name in names:
            key = name + ".lean"
            items.append("<li>" + anchor(key, by_path[key]["title"]) +
                         (" · locally importable original" if key in native else " · upstream") + "</li>")
        trail += "<details><summary>" + question + "</summary><ul>" + "".join(items) + "</ul></details>"
    inv = "".join('<li data-resource-entry data-search="' + escape((r["path"] + " " + r["title"]).casefold(), quote=True)
                  + '">' + anchor(r["path"], r["title"]) + " <code>" + escape(r["path"]) + "</code>"
                  + (" · importable upstream module" if r["path"] in native else " · external source")
                  + (" · explicit upstream trust command" if r["explicit_trust_commands"] else "") + "</li>" for r in data["modules"])
    return ('''<header><p class="eyebrow">Sampling resources / Markov chains</p><h1>Which way does a stationary chain run?</h1>
<p class="lede">Watch two successive states at equilibrium. Swapping their order defines backward traffic; seeing the same traffic in both directions is an extra symmetry.</p></header>
<section id="reverse"><h2>Countable-state time reversal</h2>
<p>Write π<sub>x</sub> for the mass at x and K(x,y) for a singleton transition. The state space is countable with measurable singletons, and π is sigma-finite and invariant. Proving that π is stationary for the backward kernel uses the extra assumption that each forward row has mass one. The fixed-point criterion itself does not need it.</p>'''
            + rows + '<p>Source: ' + anchor("TimeReversal.lean#L67-L230", "The PaperLib contributors, TimeReversal") +
            '. The Lean 4.33 adaptation uses Samplinglib’s existing singleton balance theorem. In the ordered two-bit heat bath the reverse differs once but restores the sweep after two reversals. This tests the actual chain, not an assumed counterexample. Full path-law reversal is not ported.</p><p><a href="data/AtomicReversal.lean" download>Download adapted Lean</a> · <a href="data/AtomicReversalTests.lean" download>Read the two-bit test</a> · <a href="../lean-foundations.html?view=functor&amp;focus=transport:mcmc-stationary-pair-reversal">Locate the mechanism on the graph</a></p></section>'
            + '<details><summary>Another use of conditioning: the proximal sampler</summary><p>A Gaussian forward step adds noise; the backward step draws from the normalized posterior. For a normalized measurable density and a positive step size the position update preserves the target and is reversible. This does not prove reversibility of the ordered joint update or any query-cost bound. Samplinglib already constructs the conditional for an arbitrary initial probability measure.</p>'
            + anchor("ProximalSampler.lean#L426-L598", "Inspect the upstream construction") + ' · <a href="../lean-foundations.html?view=functor&amp;focus=transport:gibbs-prox">Compare a proximal minimizer with a Gibbs draw</a></details>'
            + '<section><h2>What can I import?</h2><p>Samplinglib stays on Lean 4.33.0. These four unmodified, separately licensed modules build in its optional PaperLib target:</p><ul>'
            + ''.join('<li>'+anchor(n,n[:-5])+': '+escape(next(r["title"] for r in data["modules"] if r["path"]==n))+'</li>' for n in native)
            + '</ul><pre><code>import PaperLib.Probability.MarkovChain.UniformHitting\nimport AtomicReversal</code></pre><p>Compatibility and local axiom checks do not confer ASTIS ownership, independent source certification or textbook completion.</p></section>'
            + '<section><h2>Explore by mathematical question</h2><p>These reading paths select source modules; they do not turn their results into local proofs.</p>' + trail + '</section>'
            + '<p><a href="data/paperlib-markov-source.zip" download>Download all original Lean sources and their license</a>. For reading and porting; this archive is not a standalone build.</p>'
            + f'<details><summary>Search all {len(data["modules"])} upstream modules</summary><label for="resource-query">Module or topic</label> <input id="resource-query" type="search"><p data-resource-count aria-live="polite"></p><ol class="resource-list">{inv}</ol></details>'
            + f'<footer><p>Upstream Lean 4.36.0: <a href="{intake.REPO}/tree/{intake.PIN}/{intake.PREFIX}">Google DeepMind formal-papers / The PaperLib contributors</a> · <a href="{intake.REPO}/blob/{intake.PIN}/LICENSE">Apache-2.0</a>. Indexing is not proof admission. In particular, the grid-colouring mixing result is an explicit upstream megatheorem; check transitive axioms before reuse.</p></footer>')
