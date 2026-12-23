# Source Proof Graph for the PBPS scalar resolvent integral

The normalization in D.4 makes K = M/m ≥ 1. The [preceding display](https://arxiv.org/html/2609.06905v1#A4.Ex9) gives the three formulas for the maximum over r ∈ [1,K]. The [last display](https://arxiv.org/html/2609.06905v1#A4.Ex10) substitutes that maximum into the scalar integral. The proof inputs and the missing elementary calculation are:

1. The intervals from 0 to 1, from 1 to K, and from K to infinity exhaust the positive ray up to endpoints, which have zero length.
2. The first integral is arctan(1) − arctan(0) = π/4.
3. The second is (log K − log 1)/2 = log K/2. The interval can be empty when K = 1.
4. In the tail set u = t/K. The factor K in the integration element cancels the factor 1/K in the rescaled integrand. The resulting integral from 1 to infinity is π/2 − arctan(1) = π/4. This is finite.
5. Multiplying the sum by 2/π gives 1 + log K/π.

The operator argument uses the scalar integral to bound the norm of A B⁻¹ A after the normalized resolvent estimate. Establishing a valid operator resolvent representation and the pointwise comparison lies on the other incoming path to that norm bound. Neither is asserted by the scalar evaluation.
