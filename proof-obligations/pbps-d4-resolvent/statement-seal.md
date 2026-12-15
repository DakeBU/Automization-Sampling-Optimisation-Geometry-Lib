# PBPS scalar resolvent supremum Statement Seal v1

Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, [Appendix D.3, proof of Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Ex9), the three-case supremum after the normalized norm ratio. The [source graph](source-topology.md) identifies the following operator consumer.

The domain is real t≥0 and K≥1, with the supremum over the closed interval [1,K]. The interval is nonempty and the denominator stays positive, including t=0. The central branch includes both endpoints. Lean expresses the interval supremum as `sSup` of the image of `Set.Icc 1 K`. The proof exhibits an attained maximum in each branch, supplying the conditions under which this real conditional supremum has the claimed value. These are derived facts.

The exact Π-type probe passed in Lean 4.33.0. Probe SHA-256 `f95a0efb1c837ca62f0639ff5e9a4320782b62511c3cf5e62228e884d16e761e`. Signature SHA-256 `9c7ab2898e3954f15172531c4712d2c980db28f6aaeebeb6cbb4989c0ca30f02` with LF and terminal newline.

```lean
theorem resolvent_ratio_csSup (t K : ℝ) (ht : 0 ≤ t) (hK : 1 ≤ K) :
    sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Set.Icc 1 K) =
      if t < 1 then 1 / (t ^ 2 + 1)
      else if t ≤ K then 1 / (2 * t)
      else K / (t ^ 2 + K ^ 2)
```
