"""The Markov-chain intake reader, projected from the immutable external inventory."""
from html import escape
from pathlib import Path
import re
from zipfile import ZipFile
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
    end = re.search(r"\n(?:/--|/-!|@\[|(?:(?:private|protected|public|noncomputable) )*(?:theorem|lemma|def|instance|section|namespace|end|set_option)\b)", rest)
    return escape(rest[:end.start() if end else None].strip())


def render():
    data = intake.load()
    native = intake.validate_vendor(data)
    adapted = intake.ports()
    def status(file):
        if file in adapted:
            return "locally importable · 4.33 adaptation"
        return "locally importable · unmodified upstream" if file in native else "upstream source only"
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
        ("reversible_iff_fixed_on_positive", "When do the forward and backward rows agree?",
         r"The forward chain is reversible exactly when its rows equal the reverse on positive atoms. The singleton balance test supplied by Samplinglib turns those atomic equations into the setwise detailed-balance condition."),
    ]
    rows = "".join(f'<details><summary>{escape(title)}</summary><p>{escape(proof)}</p><details><summary>Exact Lean: {name}</summary><pre><code class="language-lean">{exact(name,src)}</code></pre></details></details>' for name,title,proof in proofs)
    native_guides = {
        "HomogeneousHitting.lean": ("absorbingChain_ae_exists_mem_true", "Will a two-state chain ever reach its absorbing state?",
            r"Start from any probability law on \(\{0,1\}\). State 1 is absorbing; from 0 the probability of staying put is \(0\le p<1\). Then the chain reaches 1 at a finite time almost surely.",
            r"If the chain has not yet hit 1, its chance of reaching 1 in the very next step is \(1-p>0\). Iterating this bound gives \(\Pr(T>n)\le p^n\to0\). The Lean proof supplies that one-step path to the uniform hitting theorem. At \(p=1\), a chain started at 0 never hits 1. This is entrance, not positive-time return."),
        "PotentialTheory.lean": ("isLeast_entranceProb", "Why is the hitting probability the least superharmonic majorant?",
            r"For a Markov kernel \(P\) on a measurable space and a measurable target \(A\), let \(u(x)\) be the probability of ever entering \(A\), counting time zero. Among measurable \(v:S\to[0,\infty]\) with \(v\ge1\) on \(A\) and \(Pv\le v\) off \(A\), \(u\) is the pointwise least.",
            r"First-step conditioning gives \(u=1\) on \(A\) and \(Pu=u\) off \(A\). For the reverse comparison, bound the probability of a hit by time \(n\) by \(v\): at each point outside \(A\), apply \(P\) to the preceding bound and then use \(Pv\le v\). Take the increasing union over \(n\). No finite expected hitting time or uniqueness of all harmonic solutions is assumed."),
        "ConductanceDigraph.lean": ("cutsetFlux_eq_of_isDivFree", "What does a cut measure in a finite directed network?",
            r"Partition the vertices into \(V_L,V_R\). A real current \(j(x,y)=-j(y,x)\) has zero divergence at each interior vertex. If \(L\subseteq V_L\) and \(V_L\setminus L\) is interior, the outward flux across the cut equals the total divergence on \(L\).",
            r"Sum \(\sum_y j(x,y)\) over \(x\in V_L\). Terms on internal edges cancel in opposite pairs. The remaining double sum is the flux to \(V_R\). Removing interior vertices with zero divergence leaves \(\sum_{x\in L}\sum_y j(x,y)\). The current is antisymmetric; the theorem does not assume symmetric transition rates."),
        "ChainExitProb.lean": ("chainDigraph_exitProb_eq", "Which endpoint does a nearest-neighbor walk reach first?",
            r"On \(\{0,\ldots,N+1\}\), let \(c_R(i)>0\) at each interior vertex and allow nonnegative left rates (the rate from \(i\) to \(i-1\) is \(c_L(i-1)\)). Define \(w_0=1,\ w_{i+1}=w_i c_L(i)/c_R(i+1)\) for \(0\le i<N\), and \(S_m=\sum_{i<m}w_i\). From \(x\), the probability of reaching \(N+1\) before 0 is \(S_x/S_{N+1}\).",
            r"The boundary values are 0 and 1 because \(S_{N+1}\ge w_0=1\). Inside, \(c_R(i)w_i=c_L(i-1)w_{i-1}\), exactly the balance of the adjacent increments of \(S\). Thus the ratio is harmonic. The positive right rates give a path to the boundary; the finite Dirichlet problem identifies the ratio with the exit probability."),
        "TraceReduction.lean": ("exitProb_traceVertex_eq", "Can we remove a state without changing who wins the exit race?",
            r"On a finite discrete conductance digraph, remove a vertex \(z\) outside two disjoint target sets \(A,B\). Assume positive out-rate at \(z\); every vertex outside the targets must have positive out-rate and a positive-rate path to their union. From any retained state, the trace graph gives exactly the original probability of hitting \(A\) before \(B\).",
            r"Solve the harmonic equation at \(z\) and substitute its value into the remaining equations. For \(i\ne j\), this produces the rate \(q'_{ij}=q_{ij}+q_{iz}q_{zj}/q_z\), with \(q_z\) the total out-rate. Reachability survives elimination; the boundary values and harmonic equations therefore give the same exit probability. This does not preserve the number of steps or the path law."),
        "SpectralGapBernstein/JiangBernstein.lean": ("measureReal_sum_ge_le_jiangBernstein_stationary", "When does a dependent sum have a Bernstein tail?",
            r"Take a process with the actual stationary path law of a Markov kernel with invariant probability \(\pi\). The norm of its real operator on mean-zero \(L^2(\pi)\) must satisfy \(\rho<1\); reversibility is not required. For \(T\ge1\), let each observable \(f_t\) be measurable, centered under \(\pi\) and bounded everywhere by \(|f_t|\le c\), with \(c>0\). Write \(S=\sum_{t<T} f_t(X_t)\) and \(V=\sum_{t<T}\int f_t^2\,d\pi\), the sum of marginal variances, not the variance of the sum. For \(u>0\), \(\Pr(S\ge u)\le\exp[-u^2/(2\alpha_1V+2\alpha_2cu)]\), with \(\alpha_1=(1+\rho)/(1-\rho)\), \(\alpha_2=1/3\) if \(\rho=0\) and \(5/(1-\rho)\) otherwise.",
            r"Transfer the sum to the canonical path law. The block exponential-moment bound controls \(\mathbb E e^{sS}\); Chernoff’s inequality and an admissible choice of \(s>0\) give the displayed tail. For a different initial probability \(\nu\ll\pi\), the separate burn-in result requires a finite density norm for \(1<p\le\infty\): its prefactor after burn-in is no larger than the original norm and the denominator picks up the conjugate exponent. No strict improvement with burn-in is promised."),
        "SmallStep/UniformReachability.lean": ("markovChain_ae_frequently_mem_of_uniform_reach", "When will the chain return arbitrarily late?",
            r"Start at a point in a measurable region \(S\) that each transition preserves almost surely. For a measurable target \(U\), suppose there is one time \(n_0\ge0\) and one \(\eta>0\) such that \(\Pr_x(X_{n_0}\in U)\ge\eta\) for every \(x\in S\). Then with probability one, for every \(m\) there is a \(t\ge m\) with \(X_t\in U\).",
            r"At a fixed block boundary the Markov property restarts the chain at its current state. For positive block length, missing the target in successive blocks has probability at most \((1-\eta)^j\) after \(j\) trials. Apply the hitting argument after each deterministic time and take the countable intersection; zero block length means the allowed states are already in the target. No independent trials, stationary law, or limiting visit frequency is assumed."),
        "StochasticBarrier.lean": ("finiteHorizonSafetyProb_const_ge_of_barrier", "How likely is the whole path to stay safe?",
            r"Let \(K\) be a Markov kernel, \(S\) a measurable safe set and \(B\ge0\) everywhere with \(B\ge1\) outside \(S\). At every safe \(x\) require row integrability and \(KB(x)\le B(x)+\beta\), with \(\beta\ge0\). Starting at any \(x\), the chance that every state from time zero to \(H\) is safe is at least \(1-\min\{B(x)+H\beta,1\}\).",
            r"Outside \(S\), failure has occurred and is bounded by \(B\). Inside \(S\), condition on the next state and apply the drift inequality. Backward induction adds at most one \(\beta\) per step; failure also has probability at most one. Take the complement. This finite-horizon event differs from testing safety only at time \(H\)."),
        "SmallStep/NormanVariance.lean": ("norman_variance_bound", "How far can a small-step chain spread around its own mean?",
            r"In a complete second-countable real Hilbert space with its Borel structure, start at a point of a measurable, almost-surely preserved region \(I_\theta\) inside a closed convex \(I\). For sufficiently small admissible \(\theta>0\), the mean rescaled increment approximates a drift \(w\) to uniform error \(K_w\theta\); \(w\) has a bounded derivative within \(I\). The rescaled increment has an integrable and uniformly bounded absolute third moment. For each finite \(T\ge0\), uniformly for \(n\theta\le T\), the mean lies in \(I\) and \(V_n=\mathbb E\|X_n-\mathbb EX_n\|^2\le C_T\theta\). The mean and centered second moment exist.",
            r"The derivative bound on the convex set makes the drift Lipschitz. The one-step variance estimate has the form \(V_{k+1}\le(1+\alpha\theta)V_k+\gamma\theta^2\). With \(V_0=0\), summing up to \(n\le T/\theta\) gives order \(\theta\), not an infinite-time concentration or diffusion-limit claim."),
        "SpectralGapBernstein/BlockMGF.lean": ("eLpNorm_rnDeriv_comp_le", "Can a Markov update increase a density norm?",
            r"Let the Markov kernel \(Q\) preserve a probability \(\pi\), and let the finite input measure \(\nu\ll\pi\). Then \(Q\nu\ll\pi\) and, for \(1\le p\le\infty\), \(\|d(Q\nu)/d\pi\|_p\le\|d\nu/d\pi\|_p\) as extended seminorms. No reversibility or finite initial norm is required.",
            r"For \(p=1\), both integrals equal the input mass. For \(p=\infty\), a density bound \(\nu\le M\pi\) passes through the positive kernel. At intermediate exponents, test with a truncated power of the output density; Jensen on each row, invariance and Hölder control the pairing, then monotone convergence removes the truncation. This is not strict contraction and does not provide a sampling cost or mixing time."),
        "FosterLyapunovDrift.lean": ("prob_ge_le", "How far can the chain be from its low-energy region at time n?",
            r"Start a homogeneous Markov chain at \(x\). Let \(V\ge0\) be measurable and integrable against every transition row. Suppose \(0\le\lambda<1\), \(b\ge0\), and the one-step mean of \(V\) is at most \(\lambda V(z)\) off a set \(C\), and at most \(b\) on \(C\). For \(r>0\), the actual path law satisfies \(\Pr_x(V(X_n)\ge r)\le[\lambda^n V(x)+b/(1-\lambda)]/r\).",
            r"Both one-step inequalities imply \(KV\le\lambda V+b\). Iterate and integrate the geometric sum, retaining integrability at each step. The time-\(n\) marginal is the \(n\)-step transition from \(x\), so Markov's inequality gives the bound. This controls one observation time, not the chance of ever leaving a set, a return time, or mixing."),
        "SmallStep/Defs.lean": ("smallStepMoments_symmetric_step", "What do the rescaled moments of one symmetric step measure?",
            r"Fix \(x\in\mathbb R\) and \(\theta\ne0\). Use a kernel whose row is the equal mixture of the atoms \(x+\theta\) and \(x-\theta\). At \(x\) the rescaled increment \(H=(Y-x)/\theta\) has mean zero, covariance operator \(1\otimes1\), and third absolute moment one.",
            r"The two possible values are \(+1\) and \(-1\). They cancel in the mean; the two rank-one squares agree, and both absolute cubes equal one. This is a one-step calculation at the specified base point, not a limit theorem or an assertion that this constant kernel is a translation-invariant random walk."),
        "SpectralGapBernstein/MarkovL2.lean": ("isReversible_iff_isSelfAdjoint_markovL2Op", "What does detailed balance look like on observables?",
            r"Let \(K\) be a Markov kernel with finite invariant measure \(\pi\). The operator \(Tf(x)=\int f(y)K(x,dy)\) on real \(L^2(\pi)\) is self-adjoint exactly when \(K\) is reversible. No strictly positive atom masses, finite state space, or positive gap is required.",
            r"At stationarity the two-point measure is \(J(dx,dy)=\pi(dx)K(x,dy)\). Detailed balance lets us swap \(x,y\) in the inner product, giving \(\langle Tf,g\rangle=\langle f,Tg\rangle\). Conversely, test that identity on the indicators of two measurable sets: they belong to \(L^2\) since \(\pi\) is finite. The resulting equality is precisely the balance of traffic between the two sets."),
        "DriftAnalysis/SymWalkSurvival.lean": ("symWalkSurv_lower_bound", "How long can a lazy symmetric walk stay inside an interval?",
            r"Start the killed-walk recurrence at zero, with probabilities \(r,1-2r,r\) for a left step, a hold and a right step. For natural radius \(d\) and step count \(m\), assume \(4\log 10\le d\), \(0\le 2r\le1\) and \(2rm\le d^2/(2\log 10)\). Its surviving mass after \(m\) steps is at least \(4/5\).",
            r"Apply one step to \(z\mapsto\cosh(\theta z)\): it multiplies the function by \(1+2r(\cosh\theta-1)\). Compare the killed recurrence with this barrier and take \(\theta=2\log(10)/d\). Bounding the multiplier through \(m\) steps leaves at most \(1/5\) mass lost. This theorem is about the specified recurrence; identifying a different stochastic process with it needs another proof."),
        "DriftAnalysis/NegativeDriftMGF.lean": ("condExp_exp_mul_abs_le_of_tail_bound", "When does a conditional jump-tail bound control an exponential moment?",
            r"On a probability space let \(\mathcal G\) be a sub-σ-algebra, \(E\in\mathcal G\), and \(\Delta\) a measurable real increment. On \(E\), suppose \(\Pr(|\Delta|\ge j\mid\mathcal G)\le r/(1+\delta)^j\) almost surely for every integer \(j\ge0\), with \(r\ge1,\ \delta>0,\ 0<c\le\log(1+\delta)/2\). Then \(1_E e^{c|\Delta|/r}\) is integrable; its conditional expectation is at most \(1_E B\) almost surely.",
            r"Truncate the increment and sum the contributions of the integer tail levels. For \(q=e^c/(1+\delta)<1\) the resulting bound is \(B=e^c+c e^c\sum_{j\ge0}q^{j+1}\). Pass to the limit only after controlling the integrals. No independence or exit-time conclusion is assumed. The full module also derives a one-step drift contraction with additional hypotheses."),
        "BinomialDecay.lean": ("binomialDecayHitProb_rec", "How do survivor counts determine a hitting probability?",
            r"For \(0\le q<1\) and natural counts \(l<n\), let \(H_l(n)\) be the probability that the binomial decay chain starting at \(n\) ever visits \(l\). Then \(H_l(n)=\sum_{k=0}^n {n\choose k}q^k(1-q)^{n-k} H_l(k)\).",
            r"The target is not hit at time zero. Partition by which particles survive the first step, apply the remaining-lifetime law on each event, then group subsets of the same size. The term \(k=n\) is present: all particles can survive."),
        "BirthDeathHardy.lean": ("birthDeathGap_fin_two", "What is the exact two-state gap?",
            r"Take positive state masses \(p_0+p_1=1\) and positive edge weight \(b\). The Poincaré gap for these weights is \(b/(p_0p_1)\).",
            r"Variance is \(p_0p_1(f_1-f_0)^2\); the edge energy is \(b(f_1-f_0)^2\). Their ratio is constant on nonconstant functions, and a two-valued test function attains it. This is the stated energy convention, not a bound for every Markov kernel."),
        "GenerativeFlowNetwork.lean": ("diamond_visitProb_sink_one", "Why is one sink reached with probability 3/4?",
            r"In the specified five-state diamond flow network, sink 3 has visitation probability \(3/4\).",
            r"The local flow-conservation theorem turns sink probability into its reward divided by all sink rewards. Here those numbers are 3 and 4. The Lean proof checks that the vertex is a sink and that total reward is positive before dividing."),
        "PolyaUrn/Basic.lean": ("totalWeight_ae_eq", "What is deterministic in a random urn?",
            r"In the balanced urn process with replacement row sum \(\theta\) and almost surely fixed initial vector \(x_0\), at each natural \(n\) the total weight equals \(\sum_j x_{0j}+n\theta\) almost surely.",
            r"On each update event, sum the coordinate changes. Regardless of the colour drawn, its replacement row sums to the same \(\theta\). Induct from the initial total. The conclusion concerns the total, not individual colour counts."),
        "RunLengthEmbedding.lean": ("measureReal_stepRunHistogram_eq_dotProduct", "Can a run histogram be computed by a finite chain?",
            r"For a word of \(M\ge1\) steps, let its internal indicators be measurable, mutually independent and Bernoulli with common success probability \(p\) under a probability law. For target length \(b\ge2\), count cap \(L\ge\lfloor M/b\rfloor\), and \(w\le L\), the exact probability of \(w\) blocks of length \(b\) is a matrix-power observable.",
            r"Replace the block histogram by the exact count of indicator runs of length \(b-1\). Start at the specified finite-state initial vector, apply the transition matrix \(M-1\) times, and take its dot product with the observable for \(w\). This uses independence, unlike the deterministic block-grouping identity."),
        "UniformHitting.lean": ("ae_exists_mem_of_partialTraj_reach", "When is a hit certain?",
            r"Start with a probability law supported on a measurable invariant region. If every history ending there has probability at least \(\varepsilon>0\) to hit a measurable target within a fixed positive number of steps, almost every trajectory eventually hits it.",
            r"Condition on each successive block. Its chance of missing again is at most \(1-\varepsilon\); after \(m\) blocks the probability of never having hit is at most \((1-\varepsilon)^m\to0\). The blocks need not be independent, and the kernels may change with time."),
        "HamiltonFilter.lean": ("sum_hamiltonFilterStep_eq_one", "Why does a filter update still sum to one?",
            r"Start from two nonnegative regime weights summing to one. In the two-state Gaussian model with a common mean, positive standard deviations and valid transition probabilities, the filtered weights sum to one for every real observation.",
            r"Predict the two regime masses, multiply each by its emission density, and call the results \(a_0,a_1\). Their sum is the strictly positive marginal likelihood. Thus \(\sum_j a_j/(a_0+a_1)=1\). The Lean proof establishes positivity before cancelling the denominator."),
        "BernoulliRunCounts.lean": ("sum_eq_sum_stepBlockLengths", "Why can repeated steps be counted in blocks?",
            r"Take a nonempty finite word with values in an additive commutative monoid. A true internal indicator requires its neighboring values to agree. Summing over all positions gives the same answer as weighting one representative of each block by its length.",
            r"Partition the positions into consecutive intervals of lengths \(\ell_i\). Each interval contributes \(\ell_i\) copies of its representative. The lengths sum to the word length, so there are neither gaps nor overlaps. This identity does not assume random or independent indicators."),
        "RostShape.lean": ("finsetSecondMoment_eq_variance_add_sq", "How does squared error split into variance and bias?",
            r"For finite real weights summing to one, put \(m=\sum_i w_i f_i\). Then \(\sum_i w_i(f_i-c)^2=\sum_i w_i(f_i-m)^2+(m-c)^2\). The identity itself does not require nonnegative weights.",
            r"Expand \((f_i-m+m-c)^2\). The cross term vanishes because \(\sum_i w_i(f_i-m)=0\). Nonnegativity is needed later to bound squared bias by the second moment; it is not needed for this algebraic identity.")
    }
    if set(native_guides) != set(native):
        raise ValueError("Every locally importable original needs its reading card")
    native_rows = ""
    for file in native:
        name, question, statement, proof = native_guides[file]
        local = (intake.SOURCE_ZIP.parent / "upstream" / intake.PREFIX / file).read_text(encoding="utf-8")
        with ZipFile(intake.SOURCE_ZIP) as upstream:
            original = upstream.read(intake.PREFIX + "/" + file).decode("utf-8-sig")
        start = re.search(r"(?m)^theorem " + name + r"\b", original)
        if not start:
            raise ValueError("Missing attributed theorem " + name)
        line = original.count("\n", 0, start.start()) + 1
        card_id = {'SpectralGapBernstein/MarkovL2.lean': ' id="spectral"',
                   'FosterLyapunovDrift.lean': ' id="drift-tail"',
                   'SmallStep/Defs.lean': ' id="step-moments"', 'SmallStep/UniformReachability.lean': ' id="return-visits"',
                   'StochasticBarrier.lean': ' id="path-safety"', 'SmallStep/NormanVariance.lean': ' id="step-variance"',
                   'SpectralGapBernstein/BlockMGF.lean': ' id="density-contraction"',
                   'SpectralGapBernstein/JiangBernstein.lean': ' id="bernstein-tail"',
                   'HomogeneousHitting.lean': ' id="absorbing-hit"', 'PotentialTheory.lean': ' id="least-entrance"',
                   'ConductanceDigraph.lean': ' id="cut-flux"', 'ChainExitProb.lean': ' id="chain-exit"',
                   'TraceReduction.lean': ' id="trace-exit"'}.get(file, '')
        example = ""
        if file == "SpectralGapBernstein/MarkovL2.lean":
            demo = (intake.SOURCE_ZIP.parent / "examples/NewProof.lean").read_text(encoding="utf-8")
            begin = demo.index("open AutoSamplingTheory.TechnicalLemmas.Probability.RandomScanHeatBath in")
            end = demo.index("-- End of the random-site example.", begin)
            example = (r'<p><strong>Try it on a sampler.</strong> Samplinglib proves detailed balance for its actual random-site Boolean heat bath even when some states have zero target mass. Apply the forward implication above: its operator is self-adjoint. An ordered sweep need not be. This argument supplies no strict contraction rate: even the identity kernel is reversible.</p>'
                       + '<details><summary>Lean: the Samplinglib heat bath meets the PaperLib criterion</summary><pre><code class="language-lean">'
                       + escape(demo[begin:end].strip()) + '</code></pre></details>'
                       + '<p><a href="../lean-foundations.html?view=functor&amp;focus=transport:mcmc-stationary-pair-reversal">See the stationary-pair symmetry on the conceptual graph</a></p>')
        elif file == "FosterLyapunovDrift.lean":
            demo = (intake.SOURCE_ZIP.parent / "examples/NewProof.lean").read_text(encoding="utf-8")
            begin = demo.index("-- A path-law tail estimate")
            end = demo.index("-- End of the halving-chain example.", begin)
            example = (r'<p><strong>Check it on a chain.</strong> For \(X_{n+1}=X_n/2\), take \(V(z)=|z|\), \(C=\varnothing\), \(\lambda=1/2\) and \(b=0\). Each row is a point mass, so its mean energy is exactly \(|z|/2\). The theorem gives \(\Pr_x(|X_n|\ge r)\le 2^{-n}|x|/r\).</p>'
                       + '<details><summary>Lean: check the drift hypotheses and apply the tail bound</summary><pre><code class="language-lean">'
                       + escape(demo[begin:end].strip()) + '</code></pre></details>')
        elif file in ("StochasticBarrier.lean", "SpectralGapBernstein/BlockMGF.lean"):
            demo = (intake.SOURCE_ZIP.parent / "examples/NewProof.lean").read_text(encoding="utf-8")
            if file == "StochasticBarrier.lean":
                start_tag, end_tag = "-- A path event", "-- End of the safety example."
                explanation = r"For the halving chain, \(B(x)=|x|\) dominates failure outside \([-1,1]\). Starting at zero, both initial charge and drift error vanish: the whole path stays safe through any prescribed horizon."
            else:
                start_tag, end_tag = "-- A real sampler", "-- End of the density example."
                explanation = r"Samplinglib proves that the random-site heat bath preserves its target, even with null atoms. Substituting that invariant kernel gives the bound for an actual sampler. This does not transfer unbounded costs from a nearby proxy."
            example = ('<p>' + explanation + '</p><details><summary>Lean: apply this to the actual kernel</summary><pre><code class="language-lean">'
                       + escape(demo[demo.index(start_tag):demo.index(end_tag)].strip()) + '</code></pre></details>')
            if file == "SpectralGapBernstein/BlockMGF.lean":
                example += '<p><a href="../lean-foundations.html?view=functor&amp;focus=transport:proxy-warm-handoff">Compare the proxy warm-start handoff</a>: this is a related mechanism, not a proof of that composition.</p>'
        elif file == "SpectralGapBernstein/JiangBernstein.lean":
            demo = (intake.SOURCE_ZIP.parent / "examples/NewProof.lean").read_text(encoding="utf-8")
            snippet = demo[demo.index("-- The nonreversible three-state witness"):demo.index("-- End of the three-state concentration example.")]
            example = (r'<p><strong>A nonreversible example.</strong> On the lazy directed three-cycle the norm is \(1/2\); hence \(\alpha_1=3\), \(\alpha_2=10\), and the denominator is \(6V+20cu\). In contrast the reversible identity chain on two states has norm one and a centered observable whose upper tail at threshold \(T\) stays at \(1/2\) for all \(T\ge1\).</p>'
                       + '<details><summary>Lean: combine the three-state witness with the tail theorem</summary><pre><code class="language-lean">'
                       + escape(snippet.strip()) + '</code></pre></details>'
                       + '<p><a href="../lean-foundations.html?view=functor&amp;focus=transport:mcmc-stationary-pair-reversal">Compare reversibility and gap on the graph</a>. Neither replaces the actual path-law assumption.</p>')
        elif file == "TraceReduction.lean":
            example = ('<p><a href="../lean-foundations.html?view=functor&amp;focus=transport:discrete-boundary-elimination">'
                       'Locate boundary elimination in the conceptual graph</a>. The named source theorem above, '
                       'not this graph edge, proves the exit-probability identity.</p>')
        elif file == "ChainExitProb.lean":
            demo = (intake.SOURCE_ZIP.parent / "examples/NewProof.lean").read_text(encoding="utf-8")
            snippet = demo[demo.index("-- A gambler's ruin calculation"):demo.index("-- End of the gambler's ruin example.")]
            example = (r'<p><strong>Try unit rates.</strong> Now \(w_i=1\) by induction, so \(S_m=m\). '
                       r'The probability is \(x/(N+1)\) from every site, including both endpoints.</p>'
                       + '<details><summary>Lean: derive the answer from any starting site</summary><pre><code class="language-lean">'
                       + escape(snippet.strip()) + '</code></pre></details>')
        # Guide prose is plain text plus TeX, not markup. In particular an index
        # such as i<N must survive HTML parsing before MathJax sees the text.
        native_rows += (f'<details{card_id}><summary>{escape(question)} · {escape(file[:-5])}</summary><p>{escape(statement)}</p><p>{escape(proof)}</p>'
                        + anchor(f"{file}#L{line}", "Original theorem and proof · The PaperLib contributors")
                        + f' · {status(file)}<details><summary>Exact Lean: {name}</summary><pre><code class="language-lean">{exact(name, local)}</code></pre></details>' + example + '</details>')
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
                         " · " + status(key) + "</li>")
        trail += "<details><summary>" + question + "</summary><ul>" + "".join(items) + "</ul></details>"
    inv = "".join('<li data-resource-entry data-search="' + escape((r["path"] + " " + r["title"]).casefold(), quote=True)
                  + '">' + anchor(r["path"], r["title"]) + " <code>" + escape(r["path"]) + "</code>"
                  + " · " + status(r["path"])
                  + (" · explicit upstream trust command" if r["explicit_trust_commands"] else "") + "</li>" for r in data["modules"])
    return ('''<header><p class="eyebrow">Sampling resources / Markov chains</p><h1>Markov chains: from a question to a proof</h1>
<p class="lede">Choose the quantity you want to understand. Each reading starts with a calculation; open the Lean only when you want to see exactly what is checked.</p>
<nav aria-label="Markov-chain reading paths"><ul>
<li><a href="#reverse">Which way does a stationary chain run?</a> Compare forward and backward traffic.</li>
<li><a href="#chain-exit">Which endpoint does a walk hit first?</a> Start with a finite path, then <a href="#trace-exit">remove one state</a>.</li>
<li><a href="#bernstein-tail">How large can a sum along a trajectory get?</a> Check the gap and initialization.</li>
<li><a href="#imports">Which modules can I import?</a> Use the pinned package, not the source archive.</li>
</ul></nav></header>
<section id="reverse"><h2>Countable-state time reversal</h2>
<p>Write π<sub>x</sub> for the mass at x and K(x,y) for a singleton transition. The state space is countable with measurable singletons, and π is sigma-finite and invariant. Proving that π is stationary for the backward kernel uses the extra assumption that each forward row has mass one. The fixed-point criterion itself does not need it.</p>'''
            + rows + '<p>Source: ' + anchor("TimeReversal.lean#L67-L230", "The PaperLib contributors, TimeReversal") +
            '. The Lean 4.33 adaptation uses Samplinglib’s existing singleton balance theorem. In the ordered two-bit heat bath the reverse differs once but restores the sweep after two reversals. This tests the actual chain, not an assumed counterexample. Full path-law reversal is not ported.</p><p><a href="data/AtomicReversal.lean" download>Download adapted Lean</a> · <a href="data/AtomicReversalTests.lean" download>Read the two-bit test</a> · <a href="../lean-foundations.html?view=functor&amp;focus=transport:mcmc-stationary-pair-reversal">Locate the mechanism on the graph</a></p></section>'
            + '<details><summary>Another use of conditioning: the proximal sampler</summary><p>A Gaussian forward step adds noise; the backward step draws from the normalized posterior. For a normalized measurable density and a positive step size the position update preserves the target and is reversible. This does not prove reversibility of the ordered joint update or any query-cost bound. Samplinglib already constructs the conditional for an arbitrary initial probability measure.</p>'
            + anchor("ProximalSampler.lean#L426-L598", "Inspect the upstream construction") + ' · <a href="../lean-foundations.html?view=functor&amp;focus=transport:gibbs-prox">Compare a proximal minimizer with a Gibbs draw</a></details>'
            + f'<section id="imports"><h2>What can I import?</h2><p>On Lean 4.33.0, {len(native)} complete PaperLib modules are importable ({len(native)-len(adapted)} unchanged, {len(adapted)} adapted). Two drift modules share one unchanged <a href="https://github.com/TauCetiProject/TauCeti/blob/{intake.TAU_LOCK}/TauCeti/Analysis/SpecialFunctions/Exp/QuadraticBound.lean">exponential bound from the Tau Ceti contributors</a>. The remaining {len(data["modules"])-len(native)} are source-only; the time-reversal construction is a separate partial port. Choose a worked theorem:</p>' + native_rows
            + '<p>Open <code>integrations/paperlib-markov</code> as your Lean workspace and run <code>lake build</code>. Start your proof with:</p><pre><code>import SamplinglibMarkov</code></pre><details><summary>Using a separate Lake project, or seeing the wrong Lean version?</summary><p>From the Samplinglib checkout, run <code>python tools/paperlib_markov.py doctor</code> to check Lean, Lake and the dependency pins. The <a href="https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/tree/main/integrations/paperlib-markov#readme">package guide</a> shows the path dependency. No second compiler or custom Lean search path is needed.</p></details><p>Compatibility and local axiom checks do not confer ASTIS ownership, independent source certification or textbook completion.</p></section>'
            + '<section><h2>Explore by mathematical question</h2><p>These reading paths select source modules; they do not turn their results into local proofs.</p>' + trail + '</section>'
            + '<p><a href="data/paperlib-markov-source.zip" download>Download all original Lean sources and their license</a>. For reading and porting; this archive is not a standalone build.</p>'
            + f'<details><summary>Search all {len(data["modules"])} upstream modules</summary><label for="resource-query">Module or topic</label> <input id="resource-query" type="search"><p data-resource-count aria-live="polite"></p><ol class="resource-list">{inv}</ol></details>'
            + f'<footer><p>Upstream Lean 4.36.0: <a href="{intake.REPO}/tree/{intake.PIN}/{intake.PREFIX}">Google DeepMind formal-papers / The PaperLib contributors</a> · <a href="{intake.REPO}/blob/{intake.PIN}/LICENSE">Apache-2.0</a>. Indexing is not proof admission. In particular, the grid-colouring mixing result is an explicit upstream megatheorem; check transitive axioms before reuse.</p></footer>')
