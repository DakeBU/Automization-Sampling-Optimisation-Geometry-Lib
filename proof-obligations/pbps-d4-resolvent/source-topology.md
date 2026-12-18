# Scalar supremum in PBPS Lemma D.4

Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, [Appendix D.3](https://arxiv.org/html/2609.06905v1#A4.Ex9), Lemma D.4 proof, the three-case scalar supremum immediately after setting r to the ratio of the two norms. Independent source-only reader `/root/pbps_d4_source_only` reconstructed this step from the original before inspecting implementation Lean.

| Node | Source ingredient |
| --- | --- |
| Normalize | With m rescaled to 1, the operator bounds put the norm ratio in [1,K], where K=M/m≥1. The resolvent parameter ranges over t≥0. |
| Compare | For r,s in [1,K], the difference q_t(s)−q_t(r) has the sign of (s−r)(t²−sr), where q_t(r)=r/(t²+r²). Both denominators are positive. |
| Attain | Take s=1 for t<1, s=t for 1≤t≤K, and s=K for K<t. In each case the product is nonnegative for every admissible r. The formulas agree at both breakpoints, including K=1. |
| Consume | Substitute the three exact maxima in the [three scalar integrals](https://arxiv.org/html/2609.06905v1#A4.Ex10) in the proof of D.4. The operator comparison then feeds Proposition B.2. |

Only the scalar maximum is formalized here. Taking a supremum over the enclosing interval bounds the operator expression even when a particular norm ratio is not realized. The operator resolvent identity, the scalar integrals, the logarithmic Loewner bound and (B.17)/(B.29) are beyond this cell.
