# PBPS D.4 real operator resolvent integral checkpoint

[Issue #463](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/issues/463) claims the normalized inverse integral used in [arXiv:2609.06905v1, Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Thmtheorem4), first integral display at HTML line 1646.

The proof preserves the actual real Hilbert space. Coercivity makes the shifted square a unit and bounds its inverse by (1+t²)⁻¹ in norm. Along B_s=I+s²(B-I), the derivative of the integral of B_s times the shifted inverse is an operator-valued boundary term with zero limits. Comparison to B_0=I computes the constant, giving the inverse on B_1=B. The proof uses pinned Mathlib calculus without a finite-dimensional, separability, CFC or inverse premise.

`lake build Tests.ProximalBPSOperatorResolventIntegral` passed 2,973 jobs. The B=I test checks the normalized equality. The B=2I test checks integrability and the unnormalized π/4 coefficient. Lean 4.33.0 reports only propext, Classical.choice and Quot.sound. The complete ASTIS branch check passed the 9,384-job library build and 9,774-job root test build. Public root aggregation remains for the stabilization lane.

The reader folds the exact Lean for the five mathematical steps alongside formulas. The source and fidelity links lead to the new declaration, without adding a conceptual transport or claiming completion of the Loewner conclusion. The next source operation is to sandwich the established identity and use the pointwise bound with the scalar envelope integral.

The independent source review accepts the exact real proof ingredient after elaborating the inverse and Bochner integral, and verifies five source-linked code regions. Its three recorded scope, assumption and conclusion deltas are informational. The independent formal verifier checked exact proof commit `269fe82240ec81cd92971ad23052a763f54e7c44`, then rebuilt the focused target and freshly elaborated the theorem and test. The canonical closure scan found zero hits. A separate direct import probe combined the root Tests module with all four D.4 regression modules successfully.
