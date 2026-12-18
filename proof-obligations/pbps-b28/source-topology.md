# PBPS actual one-step corrector change

Source Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, Appendix B.3, proof of Lemma B.4, [Eq. (B.28)](https://arxiv.org/html/2609.06905v1#A2.E28). The v1 HTML snapshot has SHA-256 `d81e929496ff33f8895ebdb45b5b7f3eba89a069806d97d5bbbd7a6c0c032760`, as pinned in the preceding cell. The independent source-only reader `/root/pbps_b28_source_topology` reconstructed the edges below from the original, before seeing implementation Lean.

| Source node | Anchor | Ingredient |
| --- | --- | --- |
| model | (1.1), (2.6)–(2.8), (3.11), (B.5), (B.7) | Real centered observables under the joint law. The reflected step is the paper's exact Proximal BPS transition. |
| blocks | (B.10), (B.15), (B.16) | Macroscopic reflection A, positive defect root Γ, its two-sided inverse restricted to the centered macroscopic subspace, and polar isometry W into the microscopic space. |
| corrector | (B.20) | The half-difference of squared coordinate norms minus the real cross term with coefficient AΓ⁻¹. |
| ideal | (B.21) | The algebraic ideal step U(P−Q) changes the corrector by −‖f_P‖²+‖f_V‖². |
| shift | (B.27) and preceding residual | The actual-minus-ideal coordinate difference is (Γrρ, −Arρ), with rρ=W* [I+(1−ρ)H_perp]f_perp. |
| perturbation | (B.27)–(B.28), cross and quadratic terms | Real inner-product symmetry cancels the g_V terms. Commutation, the centered inverse and A²+Γ²=I give the linear term ⟨g_P,Γ⁻¹rρ⟩ and square term ‖rρ‖²/2. |
| combine | (B.28) | Add the ideal and perturbation changes. |

Source topology: model → blocks and shift; blocks → corrector; corrector and the ideal projected rotation → ideal; corrector and shift → perturbation; ideal and perturbation → combine. The source's inverse acts only on centered macroscopic observables. No Lyapunov weight appears in (B.28). The ordinary energy inequality (B.18) is a separate branch. The half-turn bound (B.17) enters the later bound (B.29) on the unrefreshed residual, then the bound on the refreshed residual and the Lyapunov decay. None of those quantitative bounds is needed here.

The implementation must align the witnesses of already verified (B.27) and the existing corrector-perturbation theorem. Both marginal isometries are pullbacks by snd and both constants equal 1 almost everywhere. Both reflections are pullbacks by the actual reflection. The two compressed reflection blocks then agree. Their roots agree by positivity and equality of squares. The polar factors agree by the same off-diagonal block and centered root invertibility. The two microscopic maps are the same complement projection. These are representation identifications in the proof. The source supplies no corresponding additional premise.
