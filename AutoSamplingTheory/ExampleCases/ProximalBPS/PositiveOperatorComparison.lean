import AutoSamplingTheory.ExampleCases.ProximalBPS.SandwichedInverseLogBound

/-!
# PBPS Lemma D.4: comparison of positive operators

Chen, Chewi, Lu and Zhang, arXiv:2609.06905v1, Appendix D.3.
-/

open ContinuousLinearMap
open scoped Ring RealInnerProductSpace

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.PositiveOperatorComparison

/-- A norm bound on `A B⁻¹ A` bounds the form of `A²` by the form of `B`. Evaluating the form of
`B` at `L v - B⁻¹ A² v` takes the place of the square root `B^{1/2}`. -/
private theorem sq_le_of_norm_sandwich_le {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (A B : H →L[ℝ] H) {L : ℝ} (hL : 0 < L) (hA : A.IsPositive) (hB : B.IsPositive)
    (hunit : IsUnit B) (hnorm : ‖A * B⁻¹ʳ * A‖ ≤ L) (v : H) :
    ‖A v‖ ^ 2 ≤ L * ⟪B v, v⟫ := by
  set w := B⁻¹ʳ (A (A v)) with hw
  have hBw : B w = A (A v) := DFunLike.congr_fun (Ring.mul_inverse_cancel B hunit) (A (A v))
  have hcross : ⟪B v, w⟫ = ‖A v‖ ^ 2 := by
    rw [hB.inner_left_eq_inner_right, hBw, ← hA.inner_left_eq_inner_right,
      real_inner_self_eq_norm_sq]
  have hself : ⟪B w, w⟫ ≤ L * ‖A v‖ ^ 2 := by
    have hform : ⟪B w, w⟫ = ⟪A v, (A * B⁻¹ʳ * A) (A v)⟫ := by
      rw [hBw, hA.inner_left_eq_inner_right]; rfl
    calc
      ⟪B w, w⟫ ≤ ‖A v‖ * ‖(A * B⁻¹ʳ * A) (A v)‖ := hform ▸ real_inner_le_norm _ _
      _ ≤ ‖A v‖ * (L * ‖A v‖) := by
        gcongr
        exact (ContinuousLinearMap.le_opNorm _ _).trans (by gcongr)
      _ = L * ‖A v‖ ^ 2 := by ring
  have hpos := hB.re_inner_nonneg_left (L • v - w)
  change 0 ≤ ⟪B (L • v - w), L • v - w⟫ at hpos
  have hexpand : ⟪B (L • v - w), L • v - w⟫ =
      L ^ 2 * ⟪B v, v⟫ - 2 * L * ‖A v‖ ^ 2 + ⟪B w, w⟫ := by
    have hsymm : ⟪B w, v⟫ = ‖A v‖ ^ 2 := by
      rw [hB.inner_left_eq_inner_right, real_inner_comm, hcross]
    simp only [map_sub, map_smul, inner_sub_left, inner_sub_right, real_inner_smul_left,
      real_inner_smul_right, hcross, hsymm]
    ring
  rw [hexpand] at hpos
  have hfinal : 0 ≤ L * (L * ⟪B v, v⟫ - ‖A v‖ ^ 2) := by nlinarith only [hpos, hself]
  exact sub_nonneg.mp (nonneg_of_mul_nonneg_right hfinal hL)

/-- Comparison of positive operators, PBPS Lemma D.4. The interpolation inequality
`‖A v‖² ≤ ‖v‖ ‖B v‖` and `m I ≤ B ≤ M I` give `A² ≤ (1 + log (M / m) / π) B`. -/
theorem positive_operator_comparison {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (A B : H →L[ℝ] H) {m M : ℝ} (hm : 0 < m) (hmM : m ≤ M)
    (hA : A.IsPositive)
    (hBm : m • (1 : H →L[ℝ] H) ≤ B) (hBM : B ≤ M • (1 : H →L[ℝ] H))
    (hdom : ∀ v : H, ‖A v‖ ^ 2 ≤ ‖v‖ * ‖B v‖) :
    A ^ 2 ≤ (1 + Real.log (M / m) / Real.pi) • B := by
  have hm' : 0 ≤ m⁻¹ := (inv_pos.mpr hm).le
  have hs : Real.sqrt m⁻¹ * Real.sqrt m⁻¹ = m⁻¹ := Real.mul_self_sqrt hm'
  have hK : 1 ≤ M / m := (one_le_div hm).mpr hmM
  have hL : 0 < 1 + Real.log (M / m) / Real.pi :=
    add_pos_of_pos_of_nonneg one_pos (div_nonneg (Real.log_nonneg hK) Real.pi_pos.le)
  -- Normalize the lower bound of `B` to one, as in the first line of the source proof.
  let A' : H →L[ℝ] H := Real.sqrt m⁻¹ • A
  let B' : H →L[ℝ] H := m⁻¹ • B
  have hA' : A'.IsPositive := hA.smul_of_nonneg (Real.sqrt_nonneg _)
  have hB'₁ : 1 ≤ B' := by
    have h := hBm.smul_of_nonneg hm'
    rw [smul_sub, smul_smul, inv_mul_cancel₀ hm.ne', one_smul] at h
    exact h
  have hB'K : B' ≤ (M / m) • (1 : H →L[ℝ] H) := by
    have h := hBM.smul_of_nonneg hm'
    rw [smul_sub, smul_smul, inv_mul_eq_div] at h
    exact h
  have hB' : B'.IsPositive := by
    have h := hB'₁.add isPositive_one
    rwa [sub_add_cancel] at h
  have hdom' (v : H) : ‖A' v‖ ^ 2 ≤ ‖v‖ * ‖B' v‖ := by
    change ‖Real.sqrt m⁻¹ • A v‖ ^ 2 ≤ ‖v‖ * ‖m⁻¹ • B v‖
    rw [norm_smul, norm_smul, Real.norm_of_nonneg (Real.sqrt_nonneg _),
      Real.norm_of_nonneg hm', mul_pow, Real.sq_sqrt hm']
    calc
      m⁻¹ * ‖A v‖ ^ 2 ≤ m⁻¹ * (‖v‖ * ‖B v‖) := mul_le_mul_of_nonneg_left (hdom v) hm'
      _ = ‖v‖ * (m⁻¹ * ‖B v‖) := by ring
  have hunit := (OperatorResolventIntegral.inverse_eq_resolvent_integral B' hB'₁).1
  have hnorm := SandwichedInverseLogBound.norm_sandwiched_inverse_le_log_bound
    A' B' (M / m) hK hA' hB'₁ hB'K hdom'
  have hself : IsSelfAdjoint ((1 + Real.log (M / m) / Real.pi) • B - A ^ 2) := by
    have hBself : IsSelfAdjoint B := by
      have h := (IsSelfAdjoint.all m).smul hB'.isSelfAdjoint
      rwa [show m • B' = B by rw [smul_smul, mul_inv_cancel₀ hm.ne', one_smul]] at h
    exact ((IsSelfAdjoint.all _).smul hBself).sub (hA.isSelfAdjoint.pow 2)
  refine isPositive_def'.mpr ⟨hself, fun v => ?_⟩
  have hbound := sq_le_of_norm_sandwich_le A' B' hL hA' hB' hunit hnorm v
  change ‖Real.sqrt m⁻¹ • A v‖ ^ 2 ≤ _ * ⟪m⁻¹ • B v, v⟫ at hbound
  rw [norm_smul, Real.norm_of_nonneg (Real.sqrt_nonneg _), mul_pow, Real.sq_sqrt hm',
    real_inner_smul_left] at hbound
  have hscaled : ‖A v‖ ^ 2 ≤ (1 + Real.log (M / m) / Real.pi) * ⟪B v, v⟫ :=
    le_of_mul_le_mul_left (hbound.trans_eq (by ring)) (inv_pos.mpr hm)
  have hsquare : ⟪(A ^ 2) v, v⟫ = ‖A v‖ ^ 2 := by
    rw [pow_two]
    change ⟪A (A v), v⟫ = _
    rw [hA.inner_left_eq_inner_right, real_inner_self_eq_norm_sq]
  change 0 ≤ ⟪(1 + Real.log (M / m) / Real.pi) • B v - (A ^ 2) v, v⟫
  rw [inner_sub_left, real_inner_smul_left, hsquare]
  exact sub_nonneg.mpr hscaled

end AutoSamplingTheory.ExampleCases.ProximalBPS.PositiveOperatorComparison
