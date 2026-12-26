# Convergence in L^p on almost every fibre of an invariant kernel

Let \(X\) be a measurable space, \(\mu\) a measure on \(X\) and \(\kappa\) a kernel on \(X\), that is a measurable family \(y\mapsto\kappa_y\) of measures on \(X\). Assume that \(\mu\) is invariant: \(\int\kappa_y(A)\,\mu(dy)=\mu(A)\) for every measurable set \(A\). Let \(0<p<\infty\), and let \(f_n\) and \(g\) be functions in \(L^p(\mu)\) with values in a normed additive commutative group and with \(\|f_n-g\|_{L^p(\mu)}\to0\). Then there are indices \(n_1<n_2<\cdots\) such that, for \(\mu\)-almost every \(y\), every \(f_n\) and \(g\) belong to \(L^p(\kappa_y)\) and
\[
\|f_{n_k}-g\|_{L^p(\kappa_y)}\longrightarrow0\qquad(k\to\infty).
\]
The measure \(\mu\) need not be finite and the measures \(\kappa_y\) need not have total mass one. Convergence holds along a subsequence only, and the case \(p=\infty\) is not covered. The theorem does not construct a kernel and does not prove invariance.

The proof averages the \(p\)-th moments of the differences over the fibres, which by invariance gives \(\|f_n-g\|_{L^p(\mu)}^p\), and extracts a subsequence whose averaged moments are summable. It is a standard fact of measure theory, stated here for use in two proofs of PBPS (arXiv:2609.06905v1): the extension of the derivative formula (C.8) of Lemma C.1 from smooth compactly supported functions, and the Poincaré step before (C.17) in the proof of Lemma C.6. There \(\mu\) is the law of \(Y_+\) and \(\kappa_y\) the conditional law of \(Y_-\) given \(Y_+=y\). The paper states no lemma of this form. [Mathlib definition of invariance](https://github.com/leanprover-community/mathlib4/blob/db584cd6d46c92f209a44c0f1c829460d327499d/Mathlib/Probability/Kernel/Invariance.lean)

Run `lake build Tests.KernelFibreSubsequence`. [Lean proof](../../../AutoSamplingTheory/TechnicalLemmas/Probability/KernelFibreSubsequence.lean) · [Tests](../../../Tests/KernelFibreSubsequence.lean)
