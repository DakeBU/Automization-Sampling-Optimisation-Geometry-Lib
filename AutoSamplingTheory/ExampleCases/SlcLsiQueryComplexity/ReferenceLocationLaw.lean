/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.JointLinearMoment
import AutoSamplingTheory.TechnicalLemmas.Measure.RadonNikodym

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.AngularDegree

/-!
# The joint reference probability and its position marginal

Zhou–Suzuki, arXiv:2611.05813v1 (CC BY 4.0), Eq. (71) and the subsequent
reference initial-point law. This is the literal linear tilt of the two
Gaussians, not the nonlinear target law or a conditional coefficient law.
-/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceLocationLaw

open JointLinearMoment SpatialMoment WeightedRadialMGF
open AutoSamplingTheory.TechnicalLemmas.Measure.RadonNikodym

/-- The actual Eq. (71) joint density has mass one and the exact spatial
marginal is its coefficient integral divided by the same normalizer. -/
theorem referenceLaw_isProbabilityMeasure_map_snd (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ) :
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
    let m := fun x : X ↦ ∫ ξ, w (ξ, x) ∂μ
    let M := ∫ x, m x ∂γ
    let Q := (μ.prod γ).withDensity (fun z ↦ ENNReal.ofReal (w z / M))
    IsProbabilityMeasure Q ∧
      Q.map Prod.snd = γ.withDensity (fun x ↦ ENNReal.ofReal (m x / M)) := by
  intro L X P B C E degree χ tail c field Ω H μ γ w m M Q
  have hJoint := linearWeight_joint_integrable_integral_eq n h β
  have hw : Measurable w := hJoint.1
  have hwInt : Integrable w (μ.prod γ) := hJoint.2.1
  have hIntegral : (∫ z, w z ∂(μ.prod γ)) = M := hJoint.2.2.1
  have hMone : 1 ≤ M := (linearMoment_spatialEnvelope n h β).2.2.2.2.2.1.1
  have hMpos : 0 < M := zero_lt_one.trans_le hMone
  have hNonneg (z : Ω × X) : 0 ≤ w z / M :=
    div_nonneg (Real.exp_pos _).le hMpos.le
  let d := fun z : Ω × X ↦ ENNReal.ofReal (w z / M)
  have hd : Measurable d := ENNReal.measurable_ofReal.comp (hw.div_const M)
  have hMass : (∫⁻ z, d z ∂(μ.prod γ)) = 1 := by
    change (∫⁻ z, ENNReal.ofReal (w z / M) ∂(μ.prod γ)) = 1
    rw [← ofReal_integral_eq_lintegral_ofReal (hwInt.div_const M)
      (Filter.Eventually.of_forall hNonneg), integral_div, hIntegral, div_self hMpos.ne',
      ENNReal.ofReal_one]
  have hProb : IsProbabilityMeasure Q :=
    isProbabilityMeasure_withDensity_of_lintegral_eq_one (μ.prod γ) d hMass
  have hCoeff (x : X) : Integrable (fun ξ ↦ w (ξ, x)) μ :=
    (weightedRadialLevels_gaussian_mgf n h β x).2.1
  have hSlice (x : X) : (∫⁻ ξ, d (ξ, x) ∂μ) = ENNReal.ofReal (m x / M) := by
    change (∫⁻ ξ, ENNReal.ofReal (w (ξ, x) / M) ∂μ) = ENNReal.ofReal (m x / M)
    rw [← ofReal_integral_eq_lintegral_ofReal ((hCoeff x).div_const M)
      (Filter.Eventually.of_forall fun ξ ↦ hNonneg (ξ, x)), integral_div]
  let ν : Measure (EuclideanSpace ℝ (Fin n.val)) :=
    (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
  let _ : IsProbabilityMeasure ν :=
    Measure.isProbabilityMeasure_map (WithLp.measurable_toLp 2 (Fin n.val → ℝ)).aemeasurable
  let _ : IsProbabilityMeasure γ :=
    show IsProbabilityMeasure (Measure.pi fun _ : L ↦ ν) from inferInstance
  refine ⟨hProb, ?_⟩
  ext s hs
  rw [Measure.map_apply measurable_snd hs,
    show (Prod.snd ⁻¹' s : Set (Ω × X)) = Set.univ ×ˢ s by
      ext z
      simp]
  change ((μ.prod γ).withDensity d) (Set.univ ×ˢ s) =
    (γ.withDensity fun x ↦ ENNReal.ofReal (m x / M)) s
  rw [withDensity_apply d (MeasurableSet.univ.prod hs), withDensity_apply _ hs]
  calc
    (∫⁻ z in Set.univ ×ˢ s, d z ∂(μ.prod γ)) = ∫⁻ x in s, ∫⁻ ξ, d (ξ, x) ∂μ ∂γ := by
      simpa only [Measure.restrict_univ] using
        setLIntegral_prod_symm (μ := μ) (ν := γ) (s := Set.univ) (t := s) d hd.aemeasurable
    _ = ∫⁻ x in s, ENNReal.ofReal (m x / M) ∂γ := lintegral_congr hSlice

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceLocationLaw
