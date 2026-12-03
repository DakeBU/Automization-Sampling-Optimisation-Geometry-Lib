# PBPS D.4 real operator resolvent integral Statement Seal v1

[Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, Appendix D.3, proof of Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Thmtheorem4), first integral display following the normalization and Loewner reduction (HTML line 1646). The display sandwiches the inverse-resolvent representation by the two factors A. This cell proves the operator representation before multiplication by A. It uses the real Hilbert setting of Definition D.1 and the normalized lower bound I ≼ B. The upper bound is irrelevant to this proof ingredient and remains part of the paper's full comparison.

On a real Hilbert space let B be a bounded operator with I ≼ B in the Loewner order. Then B is invertible, the positive-ray operator-valued function t ↦ (t²I+B²)⁻¹ is Bochner integrable for Lebesgue measure, and B⁻¹ = (2/π) • ∫₀∞ (t²I+B²)⁻¹ dt. The null endpoint zero is omitted in the Lebesgue domain; shifted-square inverses are genuine, including at zero. Positivity and self-adjointness follow from the lower bound. No separability or finite dimension is assumed.

```lean
theorem inverse_eq_resolvent_integral {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (B : H →L[ℝ] H) (hB : 1 ≤ B) :
    IsUnit B ∧
      IntegrableOn (fun t : ℝ => (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2)⁻¹ʳ) (Set.Ioi 0) ∧
      B⁻¹ʳ = (2 / Real.pi) •
        (∫ t in Set.Ioi (0 : ℝ), (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2)⁻¹ʳ)
```
