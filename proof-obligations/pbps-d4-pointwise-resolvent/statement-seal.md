# PBPS D.4 pointwise resolvent comparison Statement Seal v1

[Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, Appendix D.3](https://arxiv.org/html/2609.06905v1#A4.Ex9), after normalization and before integration, including the immediately preceding norm-quotient argument. The paper uses real Hilbert spaces for the (L^2) operators in Definition D.1.

Let A and B be bounded positive operators on a real Hilbert space. Fix real K ≥ 1 and t ≥ 0. Assume I ≼ B ≼ KI and ‖Av‖² ≤ ‖v‖ ‖Bv‖ for every v. The shifted square T = t²I+B² is invertible and the norm of A T⁻¹ A is at most sup_{r∈[1,K]} r/(t²+r²).

In Lean, the operator order is the Loewner order, positivity of A includes self-adjointness, and the lower order bound implies positivity and self-adjointness of B. The inverse is the ring inverse, with its genuine invertibility proved explicitly by the same declaration. No finite dimension, separability, or extra spectral assumptions are imposed. This is the normalized pointwise part of the proof. The Bochner integral representation and final operator inequality are separate.

```lean
theorem norm_sandwich_resolvent_le {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (A B : H →L[ℝ] H) (K t : ℝ) (hK : 1 ≤ K) (ht : 0 ≤ t)
    (hA : A.IsPositive) (hB₁ : 1 ≤ B) (hBK : B ≤ K • (1 : H →L[ℝ] H))
    (hdom : ∀ v : H, ‖A v‖ ^ 2 ≤ ‖v‖ * ‖B v‖) :
    IsUnit (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2) ∧
      ‖A * (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2)⁻¹ʳ * A‖ ≤
        sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Set.Icc 1 K)
```
