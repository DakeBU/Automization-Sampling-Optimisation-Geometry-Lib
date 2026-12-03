# PBPS D.4 pointwise operator resolvent checkpoint

[Issue #462](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/462) claims the normalized pointwise inequality before the scalar integral in [arXiv:2609.06905v1, Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Ex9).

The actual bounded inverse is obtained from the shifted square's coercivity on a real Hilbert space. Evaluating the quadratic-form estimate at the inverse image of Ax gives the operator bound directly. This avoids relying on a continuous functional calculus for real endomorphisms or adding a square-root premise. The earlier scalar profile supplies the supremum's nonnegativity.

`lake build Tests.ProximalBPSPointwiseResolventBound` passed 2,711 jobs with Lean 4.33.0 and pinned Mathlib db584cd6d46c92f209a44c0f1c829460d327499d. At t=0 and K=1 the test exercises invertibility and the norm bound. At t=K=2 it exercises the positive parameter and the exact endpoint of the scalar middle branch. The axiom report lists propext, Classical.choice and Quot.sound.

The reader publishes the four formula-driven steps and exact folded Lean excerpts. Graph scope comprises the pointwise declaration, module import from the scalar supremum, source and fidelity links, and the PBPS overview. There is no new conceptual transport. The operator inverse integral representation and final comparison remain separate obligations.
