/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.SpatialMoment
import Mathlib.MeasureTheory.Integral.Prod

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.AngularDegree

/-!
# Joint integrability of the literal linear Gaussian weight

Zhou–Suzuki, arXiv:2611.05813v1 (CC BY 4.0), Eq. (70) and the identification
of its normalizer with the spatial integral of Eq. (51). This proves the
needed joint measurability and Fubini step, not the normalized law of Eq. (71).
-/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.JointLinearMoment

open RadialEnvelope WeightedRadialMGF SpatialMoment

/-- The actual linear exponential is jointly measurable and product-integrable.
Both the product integral and the coefficient-outer integral equal the
location-outer spatial normalizer. -/
theorem linearWeight_joint_integrable_integral_eq (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ) :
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
    let γ : Measure X := Measure.pi fun _ : L ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let w := fun z : Ω × X ↦ Real.exp (-(∑ i : L, β i * H z.2 z.1 i))
    let M := ∫ x, (∫ ξ, w (ξ, x) ∂μ) ∂γ
    Measurable w ∧ Integrable w (μ.prod γ) ∧
      (∫ z, w z ∂(μ.prod γ)) = M ∧
      (∫ ξ, (∫ x, w (ξ, x) ∂γ) ∂μ) = M := by
  intro L X P B C E degree χ tail c field Ω H μ γ w M
  have hEval {J : Type} [Fintype J] (k : J) :
      Measurable (fun u : EuclideanSpace ℝ J ↦ u k) :=
    (measurable_pi_apply k).comp (WithLp.measurable_ofLp 2 (J → ℝ))
  have hTail (i : L) (j : Fin (h - i.val + 1)) :
      Measurable (fun z : Ω × X ↦ tail z.2 i j) :=
    (measurable_pi_apply (⟨i.val + j.val, by omega⟩ : L)).comp measurable_snd
  have hNorm (i : L) (j : Fin (h - i.val + 1)) :
      Measurable (fun z : Ω × X ↦ NormedSpace.normalize (tail z.2 i j)) :=
    (hTail i j).norm.inv.smul (hTail i j)
  let block := fun (i : L) (p : P) (z : Ω × X) ↦
    (WithLp.toLp 2 (fun k : C (i, p) ↦ z.1 ⟨(i, p), k⟩) : E (i, p))
  have hBlock (i : L) (p : P) : Measurable (block i p) :=
    (WithLp.measurable_toLp 2 (C (i, p) → ℝ)).comp
      (measurable_pi_lambda _ (fun k ↦
        (hEval (⟨(i, p), k⟩ : Σ b : B, C b)).comp measurable_fst))
  have hTerm (i : L) (p : P) :
      Measurable (fun z : Ω × X ↦ angularDegreeComponent n h i (degree p)
        (fun j ↦ NormedSpace.normalize (tail z.2 i j)) (block i p z)) := by
    dsimp only [angularDegreeComponent]
    refine measurable_const.mul (Finset.measurable_fun_sum Finset.univ fun k _ ↦ ?_)
    refine ((hEval k).comp (hBlock i p)).mul (Finset.measurable_fun_prod Finset.univ fun s _ ↦ ?_)
    exact (hEval (k s)).comp (hNorm i s.2.1)
  have hZero (i : L) : MeasurableSet {z : Ω × X | ∃ j, tail z.2 i j = 0} := by
    rw [show {z : Ω × X | ∃ j, tail z.2 i j = 0} =
        ⋃ j : Fin (h - i.val + 1), {z : Ω × X | tail z.2 i j = 0} by
      ext z
      simp]
    exact MeasurableSet.iUnion (fun j ↦ measurableSet_eq_fun (hTail i j) measurable_const)
  have hH (i : L) : Measurable (fun z : Ω × X ↦ H z.2 z.1 i) := by
    have hc : Continuous (fun x : X ↦ c x i) :=
      (radialCutoff_continuous_mem_Icc_eq_one n h i).1
    change Measurable (fun z : Ω × X ↦
      if ∃ j, tail z.2 i j = 0 then 0 else c z.2 i * ∑ p : P,
        angularDegreeComponent n h i (degree p)
          (fun j ↦ NormedSpace.normalize (tail z.2 i j)) (block i p z))
    exact Measurable.ite (hZero i) measurable_const
      ((hc.measurable.comp measurable_snd).mul (Finset.measurable_fun_sum _ fun p _ ↦ hTerm i p))
  have hw : Measurable w := Real.continuous_exp.measurable.comp
    (Finset.measurable_fun_sum Finset.univ (fun i _ ↦ measurable_const.mul (hH i))).neg
  let ν : Measure (EuclideanSpace ℝ (Fin n.val)) :=
    (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
  let _ : IsProbabilityMeasure ν :=
    Measure.isProbabilityMeasure_map (WithLp.measurable_toLp 2 (Fin n.val → ℝ)).aemeasurable
  let _ : IsProbabilityMeasure γ :=
    show IsProbabilityMeasure (Measure.pi fun _ : L ↦ ν) from inferInstance
  have hSection (x : X) : Integrable (fun ξ ↦ w (ξ, x)) μ :=
    (weightedRadialLevels_gaussian_mgf n h β x).2.1
  have hmInt : Integrable (fun x ↦ ∫ ξ, w (ξ, x) ∂μ) γ :=
    (linearMoment_spatialEnvelope n h β).2.1
  have hwInt : Integrable w (μ.prod γ) := by
    refine (integrable_prod_iff' hw.aestronglyMeasurable).2
      ⟨Filter.Eventually.of_forall hSection, ?_⟩
    have hnorm (z : Ω × X) : ‖w z‖ = w z := Real.norm_of_nonneg (Real.exp_pos _).le
    simpa only [hnorm] using hmInt
  have hProd : (∫ z, w z ∂(μ.prod γ)) = M := integral_prod_symm w hwInt
  exact ⟨hw, hwInt, hProd, (integral_prod w hwInt).symm.trans hProd⟩

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.JointLinearMoment
