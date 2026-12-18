# Source Proof Graph for the pointwise PBPS resolvent bound

The normalized bounds in [Appendix D.3](https://arxiv.org/html/2609.06905v1#A4.Thmtheorem4) control ‖Bu‖/‖u‖ between 1 and K. Self-adjointness identifies the quadratic form of T=t²I+B² with t²‖u‖²+‖Bu‖². Its lower bound by ‖u‖² makes T invertible even at t=0.

The [source argument](https://arxiv.org/html/2609.06905v1#A4.Ex9) uses the inverse square root of T to express the sandwich norm as the supremum of ‖Au‖²/⟨Tu,u⟩, then dominates each quotient by r/(t²+r²). The formal proof preserves the resulting bound and bypasses that intermediate equality. For u=T⁻¹Ax, self-adjointness gives ⟨Tu,u⟩=⟨x,Au⟩. The same scalar inequality gives ‖Au‖²≤C⟨Tu,u⟩. After Cauchy–Schwarz one may cancel ‖Au‖ when positive. This proves the asserted norm bound for the very same inverse.

The scalar envelope has already been evaluated pointwise and integrated. The separate operator integral representation, the norm/integral passage, and the concluding Loewner comparison still have to be joined to this estimate.
