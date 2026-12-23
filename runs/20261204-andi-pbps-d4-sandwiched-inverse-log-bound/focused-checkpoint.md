# PBPS D.4 logarithmic sandwiched inverse bound

[Issue #464](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/464) records the source boundary at the [last display of PBPS Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Ex10).

The proof moves the two fixed factors A inside the genuine operator integral, derives integrability of the sandwich, and composes the pointwise norm bound and scalar integral. The exact coefficient is 1+log(K)/π. The real Hilbert space, positive operator assumptions, normalized Loewner bounds and vector inequality are those of the source application.

`lake build Tests.ProximalBPSSandwichedInverseLogBound` passed 2,977 jobs on Lean 4.33.0. The K=1 test specializes the coefficient to one. The B=2I and K=2 test instantiates the nontrivial normalization parameter and actual bounded inverse. Lean reports only propext, Classical.choice and Quot.sound.

The declaration joins three independently reviewed parents in the Lean graph and the PBPS source route. Its remaining consumer is the quadratic-form reduction to the Loewner conclusion, followed by the removal of normalization. No conceptual transport edge is assigned.

The source-blind reconstruction and independent source review agree with the pinned normalized real Hilbert-space statement. Independent verification checked proof commit `9bd768d66fc76349e385cc65d3bfb1566f860d96`, rebuilt the focused test and freshly elaborated the theorem and test. The canonical closure scan found zero hits. The branch includes main `8a63c7ea9` and passed the complete ASTIS gate, with 9,388 library build jobs and 9,782 root test jobs.

A temporary Lean probe imported the current root Tests together with all five D.4 focused test modules and elaborated the new theorem. The shared root import changes belong to stabilization.
