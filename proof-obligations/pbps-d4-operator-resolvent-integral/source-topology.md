# Source Proof Graph for the PBPS operator integral

The source normalizes to I ≼ B ≼ KI, reduces the desired comparison to the norm of AB⁻¹A, and uses its equality to the norm of the sandwiched integral in the first integral display of Lemma D.4. The standard scalar input is (2/π)∫₀∞(t²+b²)⁻¹ dt = b⁻¹ for b>0. For operators this step requires genuine bounded inverses, a convergent operator-norm integral, and an identity before multiplication by A.

The real proof uses the path B_s=I+s²(B-I), which always satisfies I ≼ B_s. Let R_s(t)=(t²I+B_s²)⁻¹. Coercivity gives ‖R_s(t)‖≤(1+t²)⁻¹. The parameter derivative of B_s R_s(t) is minus the t-derivative of (2s)(B-I)t R_s(t). The commuting factors here are B-I, B_s and the shifted-square inverse. The derivative is dominated on bounded s intervals by a constant times (1+t²)⁻¹. The boundary term is zero at t=0 and at t=∞. Thus ∫₀∞ B_s R_s(t) dt is constant. At s=0 the operator reduces to I and the integral is (π/2)I. Evaluating at s=1 and multiplying by B⁻¹ gives the representation.

The sandwich, integral norm inequality, pointwise estimate and scalar integral then lead to the logarithmic comparison constant. This cell proves the inverse representation and integrability, allowing that subsequent combination.
