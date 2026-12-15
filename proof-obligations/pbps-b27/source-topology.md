# PBPS (B.27) source proof graph

Version arXiv:2609.06905v1, pinned HTML snapshot SHA-256 `d81e929496ff33f8895ebdb45b5b7f3eba89a069806d97d5bbbd7a6c0c032760`. Independent source-only reviewer `/root/pbps_b27_source_topology` checked the primary source and recovered these regions separately from the Lean implementation.

| Node | Source use | Role |
| --- | --- | --- |
| joint | (1.1), (2.6)–(2.8), (2.14) | Real stationary augmented L², Gaussian augmentation, and the involutive reflection. |
| law | Proposition 3.2, (3.11), Proposition 3.4, (A.9) | Actual half-turn terminal draw and actual retained and reflected kernels, with the same joint law. |
| projection | (B.1)–(B.6) | Conditional projection onto second-coordinate observables, microscopic complement, and the reflection blocks. The half-turn commutes with the projection and is the identity on its range. |
| actual-factor | (B.7), `#A2.E7` | Factor the observable of the actual kernel as U[P+(1−ρ)QHQ]. |
| centered-polar | (B.10)–(B.16), `#A2.E11`, `#A2.E15`, `#A2.E16` | The centered defect root is invertible and the off-diagonal reflection block has isometric polar factor W. |
| ideal | `#A2.Ex10`, `#A2.Ex11` | Set g=U(P−Q)f and use its precise macro and polar coordinates. |
| intertwine | `#A2.SS3.p5.6`, `#A2.Ex14` | The reflected microscopic input has macro block ΓW* and polar block −A₀W*. |
| literal-residual | `#A2.SS3.p8`, `#A2.EGx13`, `#A2.Ex27` | Actual minus ideal equals U applied to the microscopic residual. Split that residual into refreshment and the deviation of the half-turn from −I, then apply the single centered polar adjoint. |
| projection-residual | `#A2.EGx14`, `#A2.SS3.p8.4`, `#A2.E27` | Apply the two block maps to that same residual and add the two ideal components. |

The dependency chain is joint → law/projection → actual-factor and centered-polar → intertwine. The ideal definition and actual-factor give the literal residual. That residual and intertwine give the two formulas. The Lean bridge identifies the common reflection by its unique almost-everywhere pullback action. It is not an additional paper assumption.

Excluded regions: numbered (B.20)–(B.21) and (B.28) are corrector energies. Proposition B.2, (B.17)–(B.18), (B.22)–(B.26), and (B.29) onward are estimates or subsequent uses. Equation (B.27) uses neither an estimate nor a guessed energy or law. The source B.3–B.4 ranges ρ≤1/2 and βη≤c₀ apply to the surrounding argument. The isolated algebra extends them to ρ<1 and βη≤1, the ranges of the actual factor and centered polar producers.
