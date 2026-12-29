/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.RadialEnvelope
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.AngularDegree
import AutoSamplingTheory.TechnicalLemmas.StochasticProcesses.Girsanov
import Mathlib.Analysis.Normed.Module.Normalize

/-! The fixed-position coefficient slice in the proof of Zhou–Suzuki
Lemma 7.2, arXiv:2611.05813v1 §7.3 (CC BY 4.0). This uses the linear
weight from Eq. (70), not the nonlinear target weight. Joining these
slices into the joint Eq. (65) experiment is separate. -/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceCoefficientSlice

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical
open AngularDegree RadialEnvelope
open AutoSamplingTheory.TechnicalLemmas.Gaussian
open AutoSamplingTheory.TechnicalLemmas.StochasticProcesses.Girsanov

noncomputable section

private theorem finiteShiftedGaussianPathMeasure_eq_map_add
    {ι : Type*} [Fintype ι] (s : ι → ℝ) :
    finiteShiftedGaussianPathMeasure s =
      (stdGaussian (EuclideanSpace ℝ ι)).map
        (fun z ↦ z + (WithLp.toLp 2 s : EuclideanSpace ℝ ι)) := by
  let T : (ι → ℝ) → (ι → ℝ) := fun z i ↦ z i + s i
  have hp : (Measure.pi (fun _ : ι ↦ gaussianReal 0 1)).map T =
      Measure.pi (fun i : ι ↦ gaussianReal (s i) 1) := by
    have ht (i : ι) : AEMeasurable (fun z : ℝ ↦ z + s i) (gaussianReal 0 1) :=
      by fun_prop
    calc
      (Measure.pi (fun _ : ι ↦ gaussianReal 0 1)).map T =
          Measure.pi (fun i : ι ↦ (gaussianReal 0 1).map (fun z : ℝ ↦ z + s i)) :=
        Measure.pi_map_pi ht
      _ = _ := by simp_rw [gaussianReal_map_add_const, zero_add]
  have hpack : Measurable (WithLp.toLp 2 : (ι → ℝ) → EuclideanSpace ℝ ι) :=
    WithLp.measurable_toLp 2 (ι → ℝ)
  rw [finiteShiftedGaussianPathMeasure, ← hp, ← map_pi_eq_stdGaussian,
    Measure.map_map hpack (by fun_prop : Measurable T),
    Measure.map_map (by fun_prop) hpack]
  rfl

/-- The literal negative weighted tensor features form a measurable shift.
At each deterministic position the actual linear weight, divided by its
coefficient integral, gives the corresponding translated Gaussian. -/
theorem referenceCoefficientSlice_eq_map_add_shift (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ) :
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
    let sCoord := fun (x : X) (k : Σ b : B, C b) ↦
      let i := k.1.1
      let p := k.1.2
      if ∃ j, tail x i j = 0 then 0 else
        -(β i) * c x i * (Real.sqrt n.val * a i p) *
          ∏ r, (NormedSpace.normalize (tail x i r.2.1)) (k.2 r)
    let shift := fun x : X ↦ (WithLp.toLp 2 (sCoord x) : Ω)
    let w := fun (x : X) (ξ : Ω) ↦ Real.exp (-(∑ i : L, β i * H x ξ i))
    let m := fun x : X ↦ ∫ ξ, w x ξ ∂μ
    Measurable shift ∧ (∀ x ξ, inner ℝ (shift x) ξ = -(∑ i : L, β i * H x ξ i)) ∧
      ∀ x : X, m x = Real.exp (‖shift x‖ ^ 2 / 2) ∧
        μ.withDensity (fun ξ ↦ ENNReal.ofReal (w x ξ / m x)) =
          μ.map (fun ξ ↦ ξ + shift x) := by
  intro L X P B C E degree S a χ tail c field Ω H μ sCoord shift w m
  have hEval {J : Type} [Fintype J] (k : J) :
      Measurable (fun u : EuclideanSpace ℝ J ↦ u k) :=
    (measurable_pi_apply k).comp (WithLp.measurable_ofLp 2 (J → ℝ))
  have hTail (i : L) (j : Fin (h - i.val + 1)) :
      Measurable (fun x : X ↦ tail x i j) :=
    measurable_pi_apply (⟨i.val + j.val, by omega⟩ : L)
  have hNorm (i : L) (j : Fin (h - i.val + 1)) :
      Measurable (fun x : X ↦ NormedSpace.normalize (tail x i j)) :=
    (hTail i j).norm.inv.smul (hTail i j)
  have hZero (i : L) : MeasurableSet {x : X | ∃ j, tail x i j = 0} := by
    rw [show {x : X | ∃ j, tail x i j = 0} =
        ⋃ j : Fin (h - i.val + 1), {x : X | tail x i j = 0} by
      ext x
      simp]
    exact MeasurableSet.iUnion (fun j ↦ measurableSet_eq_fun (hTail i j) measurable_const)
  have hc (i : L) : Measurable (fun x : X ↦ c x i) :=
    ((radialCutoff_continuous_mem_Icc_eq_one n h i).1).measurable
  have hsCoord (k : Σ b : B, C b) : Measurable (fun x ↦ sCoord x k) := by
    rcases k with ⟨⟨i, p⟩, k⟩
    change Measurable (fun x : X ↦ if ∃ j, tail x i j = 0 then 0 else
      -(β i) * c x i * (Real.sqrt n.val * a i p) *
        ∏ r, (NormedSpace.normalize (tail x i r.2.1)) (k r))
    exact Measurable.ite (hZero i) measurable_const
      (((measurable_const.mul (hc i)).mul measurable_const).mul
        (Finset.measurable_fun_prod _ fun r _ ↦ (hEval (k r)).comp (hNorm i r.2.1)))
  have hs : Measurable shift :=
    (WithLp.measurable_toLp 2 ((Σ b : B, C b) → ℝ)).comp (measurable_pi_lambda _ hsCoord)
  have hLinear (x : X) (ξ : Ω) :
      inner ℝ (shift x) ξ = -(∑ i : L, β i * H x ξ i) := by
    change inner ℝ (WithLp.toLp 2 (sCoord x) : Ω)
      (WithLp.toLp 2 (fun k : Σ b : B, C b ↦ ξ k) : Ω) = _
    rw [inner_toLp_toLp_eq_sum_mul, Fintype.sum_sigma, Fintype.sum_prod_type,
      ← Finset.sum_neg_distrib]
    refine Finset.sum_congr rfl (fun i _ ↦ ?_)
    by_cases hz : ∃ j, tail x i j = 0
    · simp [sCoord, H, field, hz]
    · simp only [sCoord, H, field, hz, if_false]
      have hSlots : ((∑ j : Fin (h - i.val + 1),
          (2 ^ (74 * (h + 1))) ^ j.val : ℕ) : ℝ) = S i := by
        simp only [S, Nat.cast_sum, Nat.cast_pow, Nat.cast_ofNat]
      have hterm (p : P) :
          angularDegreeComponent n h i (degree p)
            (fun j ↦ NormedSpace.normalize (tail x i j))
            (WithLp.toLp 2 fun k : C (i, p) ↦ ξ ⟨(i, p), k⟩) =
          (Real.sqrt n.val * a i p) *
            ∑ k : C (i, p), ξ ⟨(i, p), k⟩ *
              ∏ r, (NormedSpace.normalize (tail x i r.2.1)) (k r) := by
        dsimp only [angularDegreeComponent, degree]
        rw [hSlots]
      simp_rw [hterm]
      rw [← neg_mul, ← mul_assoc, Finset.mul_sum]
      refine Finset.sum_congr rfl (fun p _ ↦ ?_)
      simp only [Finset.mul_sum]
      refine Finset.sum_congr rfl (fun k _ ↦ ?_)
      ring
  refine ⟨hs, hLinear, fun x ↦ ?_⟩
  have hw : w x = fun ξ ↦ Real.exp (inner ℝ (shift x) ξ) :=
    funext fun ξ ↦ congrArg Real.exp (hLinear x ξ).symm
  let l : StrongDual ℝ Ω := innerSL ℝ (shift x)
  have hmap : μ.map l = gaussianReal 0 (‖shift x‖ ^ 2).toNNReal := by
    change (stdGaussian Ω).map l = _
    rw [IsGaussian.map_eq_gaussianReal l, integral_strongDual_stdGaussian,
      variance_dual_stdGaussian]
    simp only [l, innerSL_apply_norm]
  have hm : m x = Real.exp (‖shift x‖ ^ 2 / 2) := by
    change (∫ ξ, w x ξ ∂μ) = _
    rw [hw]
    simpa [mgf, l, Real.toNNReal_of_nonneg (sq_nonneg ‖shift x‖)] using
      (mgf_gaussianReal hmap (1 : ℝ))
  refine ⟨hm, ?_⟩
  rw [← show finiteShiftedGaussianPathMeasure (sCoord x) =
    μ.map (fun ξ ↦ ξ + shift x) from finiteShiftedGaussianPathMeasure_eq_map_add (sCoord x),
    finiteGaussianGirsanovCylinderMeasure_eq_withDensity]
  congr 1
  funext ξ
  rw [hw, hm, ← Real.exp_sub]
  rfl

end

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceCoefficientSlice
