/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.RadialEnvelope
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.WeightedRadialMGF

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.AngularDegree

/-!
# The actual spatial linear Gaussian moment

Zhou–Suzuki, arXiv:2611.05813v1 (CC BY 4.0), after Eq. (51), Definition 6.1,
and the shell estimate for the spatial marginal after Eq. (71). The inner
expectation is under the original coefficient law. This module does not
interchange the integrals in Eq. (70) or construct the joint tilted law.
-/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.SpatialMoment

open RadialEnvelope WeightedRadialMGF

/-- The coefficient expectation has its bounded continuous spatial envelope.
Its integral against the actual spatial Gaussian is positive and bounds
the contribution of the good shell. -/
theorem linearMoment_spatialEnvelope (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ) :
    let L := Fin (h + 1)
    let X := L → EuclideanSpace ℝ (Fin n.val)
    let P := {p : Fin (2 ^ (64 * (h + 1)) + 1) // Even p.val ∧ 4 ≤ p.val}
    let B := L × P
    let C := fun b : B ↦
      ((Fin b.2.val.val × (Σ j : Fin (h - b.1.val + 1),
        Fin ((2 ^ (74 * (h + 1))) ^ j.val))) → Fin n.val)
    let E := fun b : B ↦ EuclideanSpace ℝ (C b)
    let degree := fun p : P ↦
      (⟨p.val.val, p.property.1, p.property.2, Nat.le_of_lt_succ p.val.isLt⟩ :
        {p : ℕ // Even p ∧ 4 ≤ p ∧ p ≤ 2 ^ (64 * (h + 1))})
    let S := fun i : L ↦ ∑ j : Fin (h - i.val + 1), (2 ^ (74 * (h + 1))) ^ j.val
    let a := fun (i : L) (p : P) ↦ 1 / ((p.val.val : ℝ) ^ 4 * (S i : ℝ) ^ 2 *
      Real.sqrt ((h - i.val + 1 : ℕ) * Real.log (2 * (2 : ℝ) ^ (64 * (h + 1)) * S i)))
    let χ := fun r : ℝ ↦
      expNegInvGlue (r - 13 / 20) /
        (expNegInvGlue (r - 13 / 20) + expNegInvGlue (7 / 10 - r)) *
      (expNegInvGlue (1 - r) /
        (expNegInvGlue (1 - r) + expNegInvGlue (r - 19 / 20)))
    let tail := fun (x : X) (i : L) (j : Fin (h - i.val + 1)) ↦ x ⟨i.val + j.val, by omega⟩
    let c := fun (x : X) (i : L) ↦ ∏ j, χ (‖tail x i j‖ / Real.sqrt n.val)
    let field := fun (x : X) (i : L) (z : (p : P) → E (i, p)) ↦
      if ∃ j, tail x i j = 0 then 0 else
        c x i * ∑ p : P, angularDegreeComponent n h i (degree p)
          (fun j ↦ NormedSpace.normalize (tail x i j)) (z p)
    let Ω := EuclideanSpace ℝ (Σ b : B, C b)
    let H := fun (x : X) (ξ : Ω) (i : L) ↦ field x i
      (fun p ↦ WithLp.toLp 2 (fun k : C (i, p) ↦ ξ ⟨(i, p), k⟩))
    let μ := stdGaussian Ω
    let m := fun x : X ↦ ∫ ξ, Real.exp (-(∑ i : L, β i * H x ξ i)) ∂μ
    let mStar := Real.exp ((n.val : ℝ) * (∑ i : L, β i ^ 2 * ∑ p : P, (a i p) ^ 2) / 2)
    let γ : Measure X := Measure.pi fun _ : L ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let R : Set X := {x | ∀ j : L, ‖x j‖ / Real.sqrt n.val ∈ Set.Icc (3 / 4 : ℝ) (9 / 10)}
    let M := ∫ x, m x ∂γ
    Continuous m ∧ Integrable m γ ∧ MeasurableSet R ∧
      (∀ x, m x ∈ Set.Icc (1 : ℝ) mStar) ∧ Set.EqOn m (fun _ ↦ mStar) R ∧
      M ∈ Set.Icc (1 : ℝ) mStar ∧ mStar * γ.real R ≤ M := by
  intro L X P B C E degree S a χ tail c field Ω H μ m mStar γ R M
  let v := fun i : L ↦ ∑ p : P, (a i p) ^ 2
  let V := fun x : X ↦ (n.val : ℝ) * ∑ i : L, β i ^ 2 * (c x i) ^ 2 * v i
  let Vstar := (n.val : ℝ) * ∑ i : L, β i ^ 2 * v i
  have hmEq (x : X) : m x = Real.exp (V x / 2) :=
    (weightedRadialLevels_gaussian_mgf n h β x).2.2
  have hCutCont (i : L) : Continuous (fun x : X ↦ c x i) :=
    (radialCutoff_continuous_mem_Icc_eq_one n h i).1
  have hCutRange (x : X) (i : L) : c x i ∈ Set.Icc (0 : ℝ) 1 :=
    (radialCutoff_continuous_mem_Icc_eq_one n h i).2.1 x
  have hCutOne (x : X) (hx : x ∈ R) (i : L) : c x i = 1 := by
    apply (radialCutoff_continuous_mem_Icc_eq_one n h i).2.2 x
    intro j
    have hj := hx ⟨i.val + j.val, by omega⟩
    exact ⟨le_trans (by norm_num) hj.1, le_trans hj.2 (by norm_num)⟩
  have hVcont : Continuous V := by
    refine continuous_const.mul (continuous_finsetSum Finset.univ fun i _ ↦ ?_)
    exact (continuous_const.mul ((hCutCont i).pow 2)).mul continuous_const
  have hmCont : Continuous m := by
    rw [show m = (fun x ↦ Real.exp (V x / 2)) from funext hmEq]
    exact Real.continuous_exp.comp (hVcont.div_const 2)
  have hn : 0 ≤ (n.val : ℝ) := Nat.cast_nonneg _
  have hv (i : L) : 0 ≤ v i := Finset.sum_nonneg (fun p _ ↦ sq_nonneg (a i p))
  have hV0 (x : X) : 0 ≤ V x :=
    mul_nonneg hn (Finset.sum_nonneg fun i _ ↦
      mul_nonneg (mul_nonneg (sq_nonneg _) (sq_nonneg _)) (hv i))
  have hVle (x : X) : V x ≤ Vstar := by
    apply mul_le_mul_of_nonneg_left _ hn
    apply Finset.sum_le_sum
    intro i _
    have hc := hCutRange x i
    have hc2 : (c x i) ^ 2 ≤ 1 := by
      rw [pow_two]
      exact mul_le_one₀ hc.2 hc.1 hc.2
    calc
      β i ^ 2 * (c x i) ^ 2 * v i ≤ β i ^ 2 * 1 * v i :=
        mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hc2 (sq_nonneg _)) (hv i)
      _ = β i ^ 2 * v i := by rw [mul_one]
  have hmRange (x : X) : m x ∈ Set.Icc (1 : ℝ) mStar := by
    rw [hmEq x]
    refine ⟨?_, Real.exp_le_exp.mpr (div_le_div_of_nonneg_right (hVle x) (by norm_num))⟩
    simpa only [Real.exp_zero] using
      (Real.exp_le_exp.mpr (div_nonneg (hV0 x) (by norm_num : (0 : ℝ) ≤ 2)))
  have hmShell : Set.EqOn m (fun _ ↦ mStar) R := by
    intro x hx
    have hvEq : V x = Vstar := by
      apply congrArg ((n.val : ℝ) * ·)
      refine Finset.sum_congr rfl (fun i _ ↦ ?_)
      rw [hCutOne x hx i, one_pow, mul_one]
    rw [hmEq x, hvEq]
  have hR : MeasurableSet R := by
    have hr (j : L) : Continuous (fun x : X ↦ ‖x j‖ / Real.sqrt n.val) :=
      (continuous_apply j).norm.div_const _
    rw [show R = ⋂ j : L,
      (fun x : X ↦ ‖x j‖ / Real.sqrt n.val) ⁻¹' Set.Icc (3 / 4 : ℝ) (9 / 10) by
      ext x
      simp [R]]
    exact MeasurableSet.iInter (fun j ↦ (hr j).measurable measurableSet_Icc)
  let ν : Measure (EuclideanSpace ℝ (Fin n.val)) :=
    (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
  let _ : IsProbabilityMeasure ν :=
    Measure.isProbabilityMeasure_map (WithLp.measurable_toLp 2 (Fin n.val → ℝ)).aemeasurable
  let _ : IsProbabilityMeasure γ :=
    show IsProbabilityMeasure (Measure.pi fun _ : L ↦ ν) from inferInstance
  have hmInt : Integrable m γ :=
    Integrable.of_bound hmCont.aestronglyMeasurable mStar
      (Filter.Eventually.of_forall fun x ↦ by
        rw [Real.norm_of_nonneg (zero_le_one.trans (hmRange x).1)]
        exact (hmRange x).2)
  have hMRange : M ∈ Set.Icc (1 : ℝ) mStar := by
    refine ⟨?_, ?_⟩
    · simpa only [M, integral_const, probReal_univ, one_smul] using
        integral_mono (integrable_const (μ := γ) (1 : ℝ)) hmInt (fun x ↦ (hmRange x).1)
    · simpa only [M, integral_const, probReal_univ, one_smul] using
        integral_mono hmInt (integrable_const (μ := γ) mStar) (fun x ↦ (hmRange x).2)
  let g := R.indicator (fun _ : X ↦ mStar)
  have hgInt : Integrable g γ := (integrable_const mStar).indicator hR
  have hgLe (x : X) : g x ≤ m x := by
    by_cases hx : x ∈ R
    · simp only [g, Set.indicator_of_mem hx, hmShell hx, le_refl]
    · simp only [g, Set.indicator_of_notMem hx]
      exact zero_le_one.trans (hmRange x).1
  have hShellM : mStar * γ.real R ≤ M := by
    have h := integral_mono hgInt hmInt hgLe
    rw [show (∫ x, g x ∂γ) = mStar * γ.real R by
      simpa only [g, smul_eq_mul, mul_comm] using integral_indicator_const (μ := γ) mStar hR] at h
    exact h
  exact ⟨hmCont, hmInt, hR, hmRange, hmShell, hMRange, hShellM⟩

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.SpatialMoment
