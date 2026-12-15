# PBPS scalar resolvent integral Statement Seal v1

Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, [Appendix D.3, proof of Lemma D.4](https://arxiv.org/html/2609.06905v1#A4.Ex10), scalar evaluation on the right-hand side of the last display.

For every real K ≥ 1, the function t ↦ sup_{1 ≤ r ≤ K} r/(t²+r²) is Lebesgue integrable on (0,∞), and 2/π times its integral is 1+log(K)/π. This expresses the source's three-integral evaluation using the actual scalar majorant from the preceding display. Integrability is implicit in the source's finite improper integral and is proved explicitly. The use of the open endpoint at zero has no effect under Lebesgue measure. Positivity of K and every denominator used on its corresponding interval is derived. No operator hypotheses are needed by this scalar calculation.

```lean
theorem resolvent_ratio_integral (K : ℝ) (hK : 1 ≤ K) :
    IntegrableOn (fun t : ℝ => sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K))
      (Ioi 0) ∧
    (2 / Real.pi) *
      (∫ t in Ioi (0 : ℝ), sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K)) =
      1 + Real.log K / Real.pi
```
