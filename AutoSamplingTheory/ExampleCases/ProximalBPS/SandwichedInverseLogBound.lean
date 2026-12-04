import AutoSamplingTheory.ExampleCases.ProximalBPS.OperatorResolventIntegral
import AutoSamplingTheory.ExampleCases.ProximalBPS.PointwiseResolventBound
import AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioIntegral

open ContinuousLinearMap MeasureTheory Set
open scoped Ring

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.SandwichedInverseLogBound

/-- The exact logarithmic norm bound in the last display of PBPS Lemma D.4. -/
theorem norm_sandwiched_inverse_le_log_bound {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (A B : H →L[ℝ] H) (K : ℝ) (hK : 1 ≤ K)
    (hA : A.IsPositive) (hB₁ : 1 ≤ B) (hBK : B ≤ K • (1 : H →L[ℝ] H))
    (hdom : ∀ v : H, ‖A v‖ ^ 2 ≤ ‖v‖ * ‖B v‖) :
    ‖A * B⁻¹ʳ * A‖ ≤ 1 + Real.log K / Real.pi := by
  let R (t : ℝ) := (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2)⁻¹ʳ
  let F (t : ℝ) := A * R t * A
  let envelope (t : ℝ) := sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K)
  obtain ⟨_, hR, hInverse⟩ := OperatorResolventIntegral.inverse_eq_resolvent_integral B hB₁
  change IntegrableOn R (Ioi 0) at hR
  change B⁻¹ʳ = (2 / Real.pi) • (∫ t in Ioi (0 : ℝ), R t) at hInverse
  have hLeft : IntegrableOn (fun t => A * R t) (Ioi 0) :=
    (ContinuousLinearMap.mul ℝ (H →L[ℝ] H) A).integrable_comp hR
  have hF : IntegrableOn F (Ioi 0) :=
    ((ContinuousLinearMap.mul ℝ (H →L[ℝ] H)).flip A).integrable_comp hLeft
  have hSandwich : A * B⁻¹ʳ * A = (2 / Real.pi) • (∫ t in Ioi (0 : ℝ), F t) := by
    change _ = (2 / Real.pi) • (∫ t in Ioi (0 : ℝ), (A * R t) * A)
    rw [integral_mul_const_of_integrable hLeft, integral_const_mul_of_integrable hR,
      hInverse, mul_smul_comm, smul_mul_assoc]
  obtain ⟨hEnvelope, hValue⟩ := ResolventRatioIntegral.resolvent_ratio_integral K hK
  change IntegrableOn envelope (Ioi 0) at hEnvelope
  change (2 / Real.pi) * (∫ t in Ioi (0 : ℝ), envelope t) = 1 + Real.log K / Real.pi at hValue
  have hPointwise : ∀ᵐ t ∂(volume : Measure ℝ).restrict (Ioi 0), ‖F t‖ ≤ envelope t :=
    ae_restrict_of_forall_mem measurableSet_Ioi fun t ht =>
      (PointwiseResolventBound.norm_sandwich_resolvent_le
        A B K t hK (le_of_lt ht) hA hB₁ hBK hdom).2
  have hScale : 0 ≤ 2 / Real.pi := by positivity
  calc
    _ = (2 / Real.pi) * ‖∫ t in Ioi (0 : ℝ), F t‖ := by
      rw [hSandwich, norm_smul, Real.norm_eq_abs, abs_of_nonneg hScale]
    _ ≤ (2 / Real.pi) * (∫ t in Ioi (0 : ℝ), ‖F t‖) :=
      mul_le_mul_of_nonneg_left (norm_integral_le_integral_norm _) hScale
    _ ≤ (2 / Real.pi) * (∫ t in Ioi (0 : ℝ), envelope t) :=
      mul_le_mul_of_nonneg_left (integral_mono_ae hF.norm hEnvelope hPointwise) hScale
    _ = _ := hValue

end AutoSamplingTheory.ExampleCases.ProximalBPS.SandwichedInverseLogBound
