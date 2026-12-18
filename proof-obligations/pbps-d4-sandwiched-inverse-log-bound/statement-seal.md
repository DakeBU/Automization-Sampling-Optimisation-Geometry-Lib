# PBPS D.4 normalized sandwiched inverse norm Statement Seal v1

[Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, Appendix D.3, proof of Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Ex10), final display at HTML line 1659. The Hilbert space is real here, as in the paper's L² setting of Definition D.1. The paper's normalization is I ≼ B ≼ KI with K=M/m≥1.

Let A and B be bounded positive operators with I ≼ B ≼ KI on a real Hilbert space. Suppose ‖Av‖²≤‖v‖‖Bv‖ for every v. Then ‖AB⁻¹A‖≤1+log(K)/π. Positivity and self-adjointness of B follow from I ≼ B. The inverse representation supplies genuine bounded invertibility and positive-ray Bochner integrability. The final quadratic-form comparison and removal of normalization are separate obligations.

```lean
theorem norm_sandwiched_inverse_le_log_bound {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (A B : H →L[ℝ] H) (K : ℝ) (hK : 1 ≤ K)
    (hA : A.IsPositive) (hB₁ : 1 ≤ B) (hBK : B ≤ K • (1 : H →L[ℝ] H))
    (hdom : ∀ v : H, ‖A v‖ ^ 2 ≤ ‖v‖ * ‖B v‖) :
    ‖A * B⁻¹ʳ * A‖ ≤ 1 + Real.log K / Real.pi
```
