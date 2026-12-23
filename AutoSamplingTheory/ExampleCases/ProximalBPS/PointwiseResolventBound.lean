import AutoSamplingTheory.ExampleCases.ProximalBPS.ResolventRatioEnvelope
import Mathlib.Analysis.InnerProductSpace.Positive
import Mathlib.Analysis.InnerProductSpace.Rayleigh
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith

open ContinuousLinearMap Set
open scoped Ring

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.PointwiseResolventBound

/-- The actual sandwiched resolvent is bounded by the scalar envelope in PBPS Lemma D.4. -/
theorem norm_sandwich_resolvent_le {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H]
    (A B : H →L[ℝ] H) (K t : ℝ) (hK : 1 ≤ K) (ht : 0 ≤ t)
    (hA : A.IsPositive) (hB₁ : 1 ≤ B) (hBK : B ≤ K • (1 : H →L[ℝ] H))
    (hdom : ∀ v : H, ‖A v‖ ^ 2 ≤ ‖v‖ * ‖B v‖) :
    IsUnit (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2) ∧
      ‖A * (t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2)⁻¹ʳ * A‖ ≤
        sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Set.Icc 1 K) := by
  have hId : (0 : H →L[ℝ] H) ≤ 1 := (nonneg_iff_isPositive _).mpr isPositive_one
  have hB := (nonneg_iff_isPositive B).mp (hId.trans hB₁)
  have hK₀ : 0 ≤ K := zero_le_one.trans hK
  have hlo (u : H) : ‖u‖ ^ 2 ≤ inner ℝ (B u) u := by
    have h := ((ContinuousLinearMap.le_def _ _).mp hB₁).inner_nonneg_left u
    simpa [sub_apply, one_apply_eq_self, inner_sub_left, real_inner_self_eq_norm_sq] using h
  have hhi (u : H) : inner ℝ (B u) u ≤ K * ‖u‖ ^ 2 := by
    have h := ((ContinuousLinearMap.le_def _ _).mp hBK).inner_nonneg_left u
    simpa [sub_apply, smul_apply, one_apply_eq_self, inner_sub_left, real_inner_smul_left,
      real_inner_self_eq_norm_sq] using h
  have hBnorm : ‖B‖ ≤ K := by
    rw [B.norm_eq_iSup_rayleighQuotient hB.isSymmetric]
    apply ciSup_le
    intro u
    by_cases hu : u = 0
    · simpa [hu] using hK₀
    · have hu₀ : 0 < ‖u‖ ^ 2 := pow_pos (norm_pos_iff.mpr hu) _
      change |(inner ℝ (B u) u) / ‖u‖ ^ 2| ≤ K
      rw [abs_of_nonneg (div_nonneg (hB.inner_nonneg_left u) hu₀.le), div_le_iff₀ hu₀]
      exact hhi u
  have hB_lower (u : H) : ‖u‖ ≤ ‖B u‖ := by
    by_cases hu : u = 0
    · simp [hu]
    · apply le_of_mul_le_mul_right _ (norm_pos_iff.mpr hu)
      simpa [pow_two] using (hlo u).trans (real_inner_le_norm (B u) u)
  let T : H →L[ℝ] H := t ^ 2 • (1 : H →L[ℝ] H) + B ^ 2
  have hinner (u : H) : inner ℝ (T u) u = t ^ 2 * ‖u‖ ^ 2 + ‖B u‖ ^ 2 := by
    have hs : inner ℝ (B (B u)) u = ‖B u‖ ^ 2 :=
      (hB.isSymmetric (B u) u).trans (real_inner_self_eq_norm_sq _)
    simp [T, pow_two B, add_apply, smul_apply, one_apply_eq_self, mul_apply_eq_comp,
      inner_add_left, real_inner_smul_left, hs]
  have hunit : IsUnit T := by
    apply isUnit_of_forall_le_norm_inner_map T (c := 1) zero_lt_one
    intro u
    have h := hB_lower u
    rw [NNReal.coe_one, mul_one]
    calc
      ‖u‖ ^ 2 ≤ ‖B u‖ ^ 2 := pow_le_pow_left₀ (norm_nonneg _) h _
      _ ≤ inner ℝ (T u) u := by
        rw [hinner]
        exact le_add_of_nonneg_left (by positivity)
      _ ≤ ‖inner ℝ (T u) u‖ := le_abs_self _
  let C := sSup ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K)
  have hbdd : BddAbove ((fun r : ℝ => r / (t ^ 2 + r ^ 2)) '' Icc 1 K) := by
    refine ⟨1, ?_⟩
    rintro _ ⟨r, hr, rfl⟩
    have hr₀ : 0 < r := zero_lt_one.trans_le hr.1
    exact (div_le_one₀ (by positivity)).2 (by nlinarith [hr.1, sq_nonneg t])
  have hratio {r : ℝ} (hr : r ∈ Icc 1 K) : r / (t ^ 2 + r ^ 2) ≤ C :=
    le_csSup hbdd ⟨r, hr, rfl⟩
  have hC : 0 ≤ C := by
    dsimp only [C]
    rw [ResolventRatioEnvelope.resolvent_ratio_csSup t K ht hK]
    split_ifs <;> positivity
  have hform (u : H) : ‖A u‖ ^ 2 ≤ C * inner ℝ (T u) u := by
    by_cases hu : u = 0
    · simp [hu]
    have hu₀ : 0 < ‖u‖ := norm_pos_iff.mpr hu
    let r := ‖B u‖ / ‖u‖
    have hr : r ∈ Icc 1 K := ⟨(le_div_iff₀ hu₀).2 (by simpa using hB_lower u),
      (div_le_iff₀ hu₀).2 ((B.le_opNorm u).trans
        (mul_le_mul_of_nonneg_right hBnorm (norm_nonneg _)))⟩
    have hr₀ : 0 < r := zero_lt_one.trans_le hr.1
    have he := (div_le_iff₀ (by positivity : 0 < t ^ 2 + r ^ 2)).mp (hratio hr)
    have hscale : (t ^ 2 + r ^ 2) * ‖u‖ ^ 2 = t ^ 2 * ‖u‖ ^ 2 + ‖B u‖ ^ 2 := by
      dsimp [r]
      field_simp
    calc
      ‖A u‖ ^ 2 ≤ ‖u‖ * ‖B u‖ := hdom u
      _ = r * ‖u‖ ^ 2 := by dsimp [r]; field_simp
      _ ≤ C * (t ^ 2 + r ^ 2) * ‖u‖ ^ 2 := mul_le_mul_of_nonneg_right he (sq_nonneg _)
      _ = C * inner ℝ (T u) u := by rw [mul_assoc, hscale, hinner]
  refine ⟨hunit, ?_⟩
  apply opNorm_le_bound _ hC
  intro x
  let u := T⁻¹ʳ (A x)
  change ‖A u‖ ≤ C * ‖x‖
  have hTu : T u = A x := by
    change (T * T⁻¹ʳ) (A x) = A x
    rw [Ring.mul_inverse_cancel T hunit, one_apply_eq_self]
  have hAu : ‖A u‖ ^ 2 ≤ C * (‖x‖ * ‖A u‖) := calc
    ‖A u‖ ^ 2 ≤ C * inner ℝ (T u) u := hform u
    _ = C * inner ℝ x (A u) := by
      rw [hTu]
      exact congrArg (C * ·) (hA.isSymmetric x u)
    _ ≤ C * (‖x‖ * ‖A u‖) := mul_le_mul_of_nonneg_left (real_inner_le_norm _ _) hC
  by_cases hzero : ‖A u‖ = 0
  · rw [hzero]
    positivity
  · apply le_of_mul_le_mul_right _ ((norm_nonneg _).lt_of_ne' hzero)
    simpa only [pow_two, mul_assoc] using hAu

end AutoSamplingTheory.ExampleCases.ProximalBPS.PointwiseResolventBound
