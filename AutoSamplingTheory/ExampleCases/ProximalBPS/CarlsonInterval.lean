import Mathlib.Analysis.SpecialFunctions.Integrals.Basic
import Mathlib.MeasureTheory.Function.L2Space

/-! # The interpolation estimate in the sharpness example of PBPS Remark D.5 -/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.CarlsonInterval

open MeasureTheory Set Real

/-- Every square-integrable input in the interval example satisfies the integral
Carlson inequality with the universal coefficient π. -/
theorem interval_carlson {K : ℝ} (hK : 1 < K) (f : ℝ → ℝ)
    (hf : MemLp f 2 (volume.restrict (Set.Icc 1 K))) :
    (∫ x in Set.Icc 1 K, f x) ^ 2 ≤ Real.pi *
      Real.sqrt (∫ x in Set.Icc 1 K, f x ^ 2) *
      Real.sqrt (∫ x in Set.Icc 1 K, (x * f x) ^ 2) := by
  let μ := volume.restrict (Icc 1 K)
  have hmem : ∀ᵐ x ∂μ, x ∈ Icc 1 K := ae_restrict_mem measurableSet_Icc
  have hfi : Integrable f μ := hf.integrable (by norm_num)
  have hsq : Integrable (fun x => f x ^ 2) μ := hf.integrable_sq
  have hxsq : Integrable (fun x => (x * f x) ^ 2) μ := by
    simp only [mul_pow]
    refine hsq.bdd_mul (by fun_prop) (c := K ^ 2) ?_
    filter_upwards [hmem] with x hx
    rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg x)]
    exact pow_le_pow_left₀ (by linarith [hx.1]) hx.2 _
  let I := ∫ x, f x ∂μ
  let F := ∫ x, f x ^ 2 ∂μ
  let G := ∫ x, (x * f x) ^ 2 ∂μ
  change I ^ 2 ≤ π * √F * √G
  have hF : 0 ≤ F := integral_nonneg fun _ => sq_nonneg _
  have hFG : F ≤ G := by
    apply integral_mono_ae hsq hxsq
    filter_upwards [hmem] with x hx
    rw [mul_pow]
    have : 1 ≤ x ^ 2 := by nlinarith [hx.1, sq_nonneg (x - 1)]
    simpa only [one_mul] using mul_le_mul_of_nonneg_right this (sq_nonneg (f x))
  by_cases hzero : F = 0
  · have hz : (fun x => f x ^ 2) =ᵐ[μ] 0 :=
      (integral_eq_zero_iff_of_nonneg_ae (ae_of_all _ fun _ => sq_nonneg _) hsq).1 hzero
    have hfz : f =ᵐ[μ] 0 := hz.mono fun x hx => by
      change f x ^ 2 = 0 at hx
      simpa using hx
    have hi : I = 0 := by simp [I, integral_congr_ae hfz]
    simp [hi, hzero]
  have hFp : 0 < F := lt_of_le_of_ne hF (Ne.symm hzero)
  have hGp := hFp.trans_le hFG
  -- Integrate the square obtained by weighting f with t² + x².
  have parameter (t : ℝ) (ht : 0 < t) : 2 * t / π * I ^ 2 ≤ t ^ 2 * F + G := by
    let b := 2 * t / π * I
    have hw (x : ℝ) : 0 < t ^ 2 + x ^ 2 := by positivity
    have hiw : Integrable (fun x : ℝ => (t ^ 2 + x ^ 2)⁻¹) μ :=
      (show Continuous (fun x : ℝ => (t ^ 2 + x ^ 2)⁻¹) from
        Continuous.inv₀ (by fun_prop) fun x => (hw x).ne').integrableOn_Icc
    have hrec : (∫ x, (t ^ 2 + x ^ 2)⁻¹ ∂μ) ≤ t⁻¹ * (π / 2) := by
      dsimp only [μ]
      rw [integral_Icc_eq_integral_Ioc, ← intervalIntegral.integral_of_le hK.le,
        integral_inv_sq_add_sq ht.ne']
      gcongr
      exact sub_le_self _ (arctan_nonneg.mpr (by positivity)) |>.trans (arctan_lt_pi_div_two _).le
    have hpoint (x : ℝ) :
        2 * b * f x ≤ t ^ 2 * f x ^ 2 + (x * f x) ^ 2 + b ^ 2 * (t ^ 2 + x ^ 2)⁻¹ := by
      rw [← div_eq_mul_inv]
      rw [← sub_le_iff_le_add']
      apply (le_div_iff₀ (hw x)).2
      nlinarith only [sq_nonneg ((t ^ 2 + x ^ 2) * f x - b)]
    have h := integral_mono (hfi.const_mul (2 * b))
      (((hsq.const_mul (t ^ 2)).add hxsq).add (hiw.const_mul (b ^ 2))) hpoint
    simp only [Pi.add_apply] at h
    have hsum : Integrable (fun x => t ^ 2 * f x ^ 2 + (x * f x) ^ 2) μ :=
      (hsq.const_mul (t ^ 2)).add hxsq
    rw [integral_add hsum (hiw.const_mul (b ^ 2))] at h
    rw [integral_add (hsq.const_mul (t ^ 2)) hxsq] at h
    simp only [integral_const_mul] at h
    change 2 * b * I ≤ t ^ 2 * F + G + b ^ 2 * _ at h
    have h' := h.trans (add_le_add_right (mul_le_mul_of_nonneg_left hrec (sq_nonneg b)) _)
    dsimp only [b] at h'
    field_simp [ht.ne', Real.pi_pos.ne'] at h' ⊢
    nlinarith [mul_pos ht Real.pi_pos]
  -- At the minimizing scale the two quadratic contributions agree.
  have hu := Real.sqrt_pos.2 hFp
  have hv := Real.sqrt_pos.2 hGp
  have h := parameter (√G / √F) (div_pos hv hu)
  rw [div_pow, Real.sq_sqrt hF, Real.sq_sqrt hGp.le, div_mul_cancel₀ _ hFp.ne'] at h
  field_simp [hu.ne', Real.pi_pos.ne'] at h
  apply (le_of_mul_le_mul_left _ hv)
  calc
    √G * I ^ 2 ≤ √F * π * G := by linarith only [h]
    _ = √G * (π * √F * √G) := by nth_rw 1 [← Real.sq_sqrt hGp.le]; ring

end AutoSamplingTheory.ExampleCases.ProximalBPS.CarlsonInterval
