import AutoSamplingTheory.ExampleCases.ProximalBPS.CarlsonInterval
import Mathlib.Analysis.InnerProductSpace.Positive
import Mathlib.MeasureTheory.Function.Holder

/-! # Sharpness of the logarithmic comparison in PBPS Remark D.5 -/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.LogarithmicSharpness

open MeasureTheory Real InnerProductSpace
open scoped ENNReal

private theorem norm_sq_integral {μ : Measure ℝ} (v : Lp ℝ 2 μ) :
    ‖v‖ ^ 2 = ∫ x, (v x) ^ 2 ∂μ := by
  rw [← real_inner_self_eq_norm_sq, L2.inner_def]
  simp [sq]

private theorem positive_multiplier {μ : Measure ℝ} {H : Lp ℝ 2 μ →L[ℝ] Lp ℝ 2 μ}
    {m : ℝ → ℝ} (hm : ∀ᵐ x ∂μ, 0 ≤ m x)
    (h : ∀ f, H f =ᵐ[μ] fun x => m x * f x) : H.IsPositive := by
  rw [ContinuousLinearMap.isPositive_iff]
  constructor
  · intro f g
    simp only [ContinuousLinearMap.coe_coe, L2.inner_def]
    apply integral_congr_ae
    filter_upwards [h f, h g] with x hf hg
    simp [RCLike.inner_apply, hf, hg]
    ring
  · intro f
    rw [L2.inner_def]
    apply integral_nonneg_of_ae
    filter_upwards [h f, hm] with x hf hx
    simpa [RCLike.inner_apply, hf, mul_comm, mul_left_comm, mul_assoc, sq] using
      mul_nonneg hx (sq_nonneg (f x))

private theorem form_bound {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℝ H]
    {S T : H →L[ℝ] H} (hS : S.IsPositive) {C : ℝ} (h : S ^ 2 ≤ C • T) (v : H) :
    ‖S v‖ ^ 2 ≤ C * inner ℝ (T v) v := by
  have q := ((ContinuousLinearMap.le_def _ _).mp h).inner_nonneg_left v
  simp only [sub_apply, smul_apply, inner_sub_left, real_inner_smul_left, pow_two,
    mul_apply_eq_comp, sub_nonneg] at q
  rwa [hS.inner_left_eq_inner_right (S v) v, real_inner_self_eq_norm_sq] at q

/-- For the two explicit interval operators in Remark D.5, the reciprocal input
forces a logarithmic lower bound on any coefficient valid in Lemma D.4. -/
theorem logarithmic_sharpness {K : ℝ} (hK : 1 < K) :
    let μ := volume.restrict (Set.Icc (1 : ℝ) K)
    let H := Lp ℝ 2 μ
    ∃ (A B : H →L[ℝ] H) (u : H),
      (∀ f : H, A f =ᵐ[μ] fun _ => (√(π * (K - 1)))⁻¹ * ∫ x, f x ∂μ) ∧
      (∀ f : H, B f =ᵐ[μ] fun x => x * f x) ∧
      A.IsPositive ∧ (1 : H →L[ℝ] H) ≤ B ∧ B ≤ K • (1 : H →L[ℝ] H) ∧
      (∀ f : H, ‖A f‖ ^ 2 ≤ ‖f‖ * ‖B f‖) ∧
      (u =ᵐ[μ] fun x => x⁻¹) ∧ ‖A u‖ ^ 2 = (log K) ^ 2 / π ∧
      inner ℝ (B u) u = log K ∧
      ∀ C : ℝ, (∀ S T : H →L[ℝ] H, S.IsPositive →
        (1 : H →L[ℝ] H) ≤ T → T ≤ K • (1 : H →L[ℝ] H) →
        (∀ f : H, ‖S f‖ ^ 2 ≤ ‖f‖ * ‖T f‖) → S ^ 2 ≤ C • T) →
        max 1 (log K / π) ≤ C
    := by
  intro μ H
  have hmem : ∀ᵐ x ∂μ, x ∈ Set.Icc 1 K := ae_restrict_mem measurableSet_Icc
  have hxTop : MemLp (fun x : ℝ => x) ∞ μ := by
    apply memLp_top_of_bound (by fun_prop) K
    filter_upwards [hmem] with x hx
    simpa only [Real.norm_eq_abs, abs_of_nonneg (by linarith [hx.1] : 0 ≤ x)] using hx.2
  -- Multiplication by the interval coordinate has spectrum between one and K.
  let M := ContinuousLinearMap.mul ℝ ℝ
  let B : H →L[ℝ] H := M.holderL μ ∞ 2 2 (hxTop.toLp _)
  have hB (f : H) : B f =ᵐ[μ] fun x => x * f x := by
    filter_upwards [M.coeFn_holder (r := 2) (hxTop.toLp _) f, hxTop.coeFn_toLp] with x hx hx'
    change B f x = (hxTop.toLp _ x) * f x at hx
    rwa [hx'] at hx
  have hlo : (1 : H →L[ℝ] H) ≤ B := by
    apply (ContinuousLinearMap.le_def _ _).2
    apply positive_multiplier (m := fun x => x - 1)
    · filter_upwards [hmem] with x hx using sub_nonneg.mpr hx.1
    · intro f
      filter_upwards [Lp.coeFn_sub (B f) f, hB f] with x hx hx'
      change (B f - f) x = (x - 1) * f x
      simpa only [Pi.sub_apply, hx', sub_mul, one_mul] using hx
  have hhi : B ≤ K • (1 : H →L[ℝ] H) := by
    apply (ContinuousLinearMap.le_def _ _).2
    apply positive_multiplier (m := fun x => K - x)
    · filter_upwards [hmem] with x hx using sub_nonneg.mpr hx.2
    · intro f
      filter_upwards [Lp.coeFn_sub (K • f) (B f), Lp.coeFn_smul K f, hB f] with x hx hs hx'
      change (K • f - B f) x = (K - x) * f x
      simpa only [Pi.sub_apply, hs, hx', Pi.smul_apply, smul_eq_mul, sub_mul] using hx
  -- The normalized rank-one operator integrates against the function with constant value one.
  let e : H := (memLp_const (μ := μ) (p := 2) (1 : ℝ)).toLp _
  have he : e =ᵐ[μ] fun _ => (1 : ℝ) := MemLp.coeFn_toLp _
  have hinner (f : H) : inner ℝ e f = ∫ x, f x ∂μ := by
    rw [L2.inner_def]
    apply integral_congr_ae
    filter_upwards [he] with x hx
    simp [RCLike.inner_apply, hx]
  let s := (√(π * (K - 1)))⁻¹
  let A : H →L[ℝ] H := s • rankOne ℝ e e
  have hApos : A.IsPositive :=
    (isPositive_rankOne_self (𝕜 := ℝ) e).smul_of_nonneg (inv_nonneg.mpr (sqrt_nonneg _))
  have hA (f : H) : A f =ᵐ[μ] fun _ => s * ∫ x, f x ∂μ := by
    change (s • (rankOne ℝ e e f)) =ᵐ[μ] _
    rw [rankOne_apply, smul_smul, hinner]
    filter_upwards [Lp.coeFn_smul (s * ∫ x, f x ∂μ) e, he] with x hx hx'
    simpa [hx'] using hx
  have hAsq (f : H) : ‖A f‖ ^ 2 = (∫ x, f x ∂μ) ^ 2 / π := by
    rw [norm_sq_integral]
    calc
      _ = ∫ _ : ℝ, (s * ∫ y, f y ∂μ) ^ 2 ∂μ := by
        apply integral_congr_ae
        filter_upwards [hA f] with x hx using congrArg (· ^ 2) hx
      _ = _ := by
        dsimp only [s, μ]
        simp only [integral_const, Measure.real, Measure.restrict_apply_univ, Real.volume_Icc,
          ENNReal.toReal_ofReal (sub_nonneg.mpr hK.le), smul_eq_mul, mul_pow, inv_pow,
          Real.sq_sqrt (mul_nonneg Real.pi_pos.le (sub_nonneg.mpr hK.le))]
        field_simp [Real.pi_pos.ne', (sub_pos.mpr hK).ne']
  -- Carlson supplies the interpolation inequality for every square-integrable input.
  have hinterp (f : H) : ‖A f‖ ^ 2 ≤ ‖f‖ * ‖B f‖ := by
    rw [hAsq, div_le_iff₀ Real.pi_pos]
    have h := CarlsonInterval.interval_carlson hK f (Lp.memLp f)
    have hBx : (∫ x, (x * f x) ^ 2 ∂μ) = ‖B f‖ ^ 2 := by
      rw [norm_sq_integral]
      apply integral_congr_ae
      filter_upwards [hB f] with x hx using congrArg (· ^ 2) hx.symm
    change _ ≤ π * √(∫ x, (f x) ^ 2 ∂μ) * √(∫ x, (x * f x) ^ 2 ∂μ) at h
    rw [← norm_sq_integral, hBx, Real.sqrt_sq (norm_nonneg _), Real.sqrt_sq (norm_nonneg _)] at h
    linarith only [h]
  -- On the reciprocal input the two quadratic forms can be evaluated exactly.
  have hrec : MemLp (fun x : ℝ => x⁻¹) 2 μ := by
    apply MemLp.of_bound (by fun_prop) 1
    filter_upwards [hmem] with x hx
    rw [Real.norm_eq_abs, abs_of_nonneg (inv_nonneg.mpr (by linarith [hx.1]))]
    exact inv_le_one_of_one_le₀ hx.1
  let u : H := hrec.toLp _
  have hu : u =ᵐ[μ] fun x => x⁻¹ := hrec.coeFn_toLp
  have hui : (∫ x, u x ∂μ) = log K := by
    rw [integral_congr_ae hu]
    dsimp only [μ]
    rw [integral_Icc_eq_integral_Ioc, ← intervalIntegral.integral_of_le hK.le,
      integral_inv_of_pos zero_lt_one (zero_lt_one.trans hK), div_one]
  have hAu := hAsq u
  rw [hui] at hAu
  have hBu : inner ℝ (B u) u = log K := by
    rw [L2.inner_def, ← hui]
    apply integral_congr_ae
    filter_upwards [hB u, hu, hmem] with x hx hv hm
    simp [RCLike.inner_apply, hx, hv, show x ≠ 0 by linarith [hm.1]]
  refine ⟨A, B, u, hA, hB, hApos, hlo, hhi, hinterp, hu, hAu, hBu, ?_⟩
  intro C hC
  have hlog := Real.log_pos hK
  -- Apply the same universal comparison to the identity and to the displayed pair.
  apply max_le
  · have hu_ne : u ≠ 0 := by
      intro hz
      rw [hz, map_zero, inner_zero_right] at hBu
      exact hlog.ne' hBu.symm
    have q := hC 1 1 ContinuousLinearMap.isPositive_one (le_refl _) (by
      apply (ContinuousLinearMap.le_def _ _).2
      have hp := (ContinuousLinearMap.isPositive_one (E := H) (𝕜 := ℝ)).smul_of_nonneg
        (sub_nonneg.mpr hK.le)
      simpa only [sub_smul, one_smul] using hp) (fun f => by simp [sq])
    have b := form_bound ContinuousLinearMap.isPositive_one q u
    simp only [one_apply_eq_self, real_inner_self_eq_norm_sq] at b
    nlinarith only [b, sq_pos_of_pos (norm_pos_iff.mpr hu_ne)]
  · have b := form_bound hApos (hC A B hApos hlo hhi hinterp) u
    rw [hAu, hBu] at b
    rw [div_le_iff₀ Real.pi_pos]
    field_simp [Real.pi_pos.ne'] at b
    nlinarith only [b, hlog, mul_pos hlog Real.pi_pos]
end AutoSamplingTheory.ExampleCases.ProximalBPS.LogarithmicSharpness
