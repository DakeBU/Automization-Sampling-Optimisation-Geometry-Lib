/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceCoefficientSlice
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceLocationLaw
import Mathlib.MeasureTheory.Function.SpecialFunctions.Inner

/-! The coefficient-position part of Zhou–Suzuki Lemma 7.2,
arXiv:2611.05813v1 (CC BY 4.0): Eq. (71) is the joint law of Eq. (65),
and subtracting the position-dependent shift recovers independence.
This does not yet add the algorithm seed, warm-start comparison or run. -/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceJointShift

open MeasureTheory ProbabilityTheory
open scoped BigOperators Classical ENNReal
open AngularDegree ReferenceCoefficientSlice ReferenceLocationLaw SpatialMoment

noncomputable section

/-- Assemble measurable translated slices by evaluating both laws on an
arbitrary measurable event and integrating the same sections. -/
private theorem withDensity_prod_eq_map_sections
    {Ω X : Type*} [MeasurableSpace Ω] [MeasurableSpace X]
    (μ : Measure Ω) [SFinite μ] (γ : Measure X) [SFinite γ]
    (d g : Ω × X → ℝ≥0∞) (r : X → ℝ≥0∞) [SFinite (γ.withDensity r)]
    (hd : Measurable d) (hg : Measurable g) (hr : Measurable r)
    (T : Ω × X → Ω) (hT : Measurable T)
    (hfactor : ∀ z, d z = r z.2 * g z)
    (hSlice : ∀ x, μ.withDensity (fun ξ ↦ g (ξ, x)) =
      μ.map (fun ξ ↦ T (ξ, x))) :
    (μ.prod γ).withDensity d =
      (μ.prod (γ.withDensity r)).map (fun z ↦ (T z, z.2)) := by
  let F : Ω × X → Ω × X := fun z ↦ (T z, z.2)
  have hF : Measurable F := hT.prodMk measurable_snd
  ext A hA
  let sectionAt (x : X) : Set Ω := (fun ξ ↦ (ξ, x)) ⁻¹' A
  have hSec (x : X) : MeasurableSet (sectionAt x) := hA.preimage measurable_prodMk_right
  let mass (x : X) : ℝ≥0∞ := μ ((fun ξ ↦ (ξ, x)) ⁻¹' (F ⁻¹' A))
  have hm : Measurable mass := measurable_measure_prodMk_right (hA.preimage hF)
  have hs (x : X) : (∫⁻ ξ, A.indicator d (ξ, x) ∂μ) = r x * mass x := by
    calc
      (∫⁻ ξ, A.indicator d (ξ, x) ∂μ) =
          ∫⁻ ξ, r x * (sectionAt x).indicator (fun η ↦ g (η, x)) ξ ∂μ := by
        apply lintegral_congr
        intro ξ
        by_cases h : (ξ, x) ∈ A <;> simp [sectionAt, h, hfactor]
      _ = r x * (∫⁻ ξ, (sectionAt x).indicator (fun η ↦ g (η, x)) ξ ∂μ) :=
        lintegral_const_mul _
          (Measurable.indicator (hg.comp measurable_prodMk_right) (hSec x))
      _ = r x * mass x := by
        have hTx : Measurable (fun ξ : Ω ↦ T (ξ, x)) :=
          hT.comp measurable_prodMk_right
        rw [lintegral_indicator (hSec x), ← withDensity_apply _ (hSec x),
          hSlice x, Measure.map_apply hTx (hSec x)]
        rfl
  calc
    (μ.prod γ).withDensity d A = ∫⁻ z, A.indicator d z ∂μ.prod γ := by
      rw [withDensity_apply _ hA, lintegral_indicator hA]
    _ = ∫⁻ x, ∫⁻ ξ, A.indicator d (ξ, x) ∂μ ∂γ :=
      lintegral_prod_symm' _ (hd.indicator hA)
    _ = ∫⁻ x, r x * mass x ∂γ := lintegral_congr hs
    _ = ∫⁻ x, mass x ∂γ.withDensity r :=
      (lintegral_withDensity_eq_lintegral_mul γ hr hm).symm
    _ = ((μ.prod (γ.withDensity r)).map F) A := by
      rw [Measure.map_apply hF hA, Measure.prod_apply_symm (hA.preimage hF)]

/-- The literal linear reference experiment is obtained by shifting an
independent standard coefficient draw by the negative weighted features
at the actual reference position. Centering the joint law reverses it. -/
theorem referenceJoint_eq_map_shift_and_map_center (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ) :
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
    let γ : Measure X := Measure.pi fun _ : L ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let M := ∫ x, m x ∂γ
    let Q := (μ.prod γ).withDensity (fun z ↦ ENNReal.ofReal (w z.2 z.1 / M))
    let posLaw := Q.map Prod.snd
    let translate := fun z : Ω × X ↦ (z.1 + shift z.2, z.2)
    let center := fun z : Ω × X ↦ (z.1 - shift z.2, z.2)
    Q = (μ.prod posLaw).map translate ∧ Q.map center = μ.prod posLaw := by
  intro L X P B C E degree S a χ tail c field Ω H μ sCoord shift w m γ M Q posLaw
    translate center
  obtain ⟨hs, hInner, hSlice⟩ := referenceCoefficientSlice_eq_map_add_shift n h β
  have hShift : Measurable shift := hs
  have hMass (x : X) : m x = Real.exp (‖shift x‖ ^ 2 / 2) := (hSlice x).1
  have hKernel (x : X) : μ.withDensity (fun ξ ↦ ENNReal.ofReal (w x ξ / m x)) =
      μ.map (fun ξ ↦ ξ + shift x) := (hSlice x).2
  have hShiftSnd : Measurable (fun z : Ω × X ↦ shift z.2) :=
    hShift.comp measurable_snd
  have hW : Measurable (fun z : Ω × X ↦ w z.2 z.1) := by
    have hEq : (fun z : Ω × X ↦ w z.2 z.1) =
        fun z ↦ Real.exp (inner ℝ (shift z.2) z.1) := by
      funext z
      exact congrArg Real.exp (hInner z.2 z.1).symm
    rw [hEq]
    exact (hShiftSnd.inner measurable_fst).exp
  have hm : Measurable m := by
    rw [funext hMass]
    exact ((hShift.norm.pow_const (2 : ℕ)).div_const 2).exp
  have hmPos (x : X) : 0 < m x := hMass x ▸ Real.exp_pos _
  have hMOne : 1 ≤ M := (linearMoment_spatialEnvelope n h β).2.2.2.2.2.1.1
  have hMPos : 0 < M := zero_lt_one.trans_le hMOne
  let r : X → ℝ≥0∞ := fun x ↦ ENNReal.ofReal (m x / M)
  let g : Ω × X → ℝ≥0∞ := fun z ↦ ENNReal.ofReal (w z.2 z.1 / m z.2)
  let d : Ω × X → ℝ≥0∞ := fun z ↦ ENNReal.ofReal (w z.2 z.1 / M)
  have hr : Measurable r := ENNReal.measurable_ofReal.comp (hm.div_const M)
  have hg : Measurable g := ENNReal.measurable_ofReal.comp
    (hW.div (hm.comp measurable_snd))
  have hd : Measurable d := ENNReal.measurable_ofReal.comp (hW.div_const M)
  have hFactor (z : Ω × X) : d z = r z.2 * g z := by
    change ENNReal.ofReal (w z.2 z.1 / M) =
      ENNReal.ofReal (m z.2 / M) * ENNReal.ofReal (w z.2 z.1 / m z.2)
    rw [← ENNReal.ofReal_mul (div_nonneg (hmPos z.2).le hMPos.le)]
    congr 1
    field_simp [(hmPos z.2).ne', hMPos.ne']
  have hProb : IsProbabilityMeasure Q := (referenceLaw_isProbabilityMeasure_map_snd n h β).1
  have hPos : posLaw = γ.withDensity r := (referenceLaw_isProbabilityMeasure_map_snd n h β).2
  let _ : IsProbabilityMeasure Q := hProb
  let _ : IsProbabilityMeasure posLaw :=
    Measure.isProbabilityMeasure_map measurable_snd.aemeasurable
  let _ : IsProbabilityMeasure (γ.withDensity r) := hPos ▸ ‹IsProbabilityMeasure posLaw›
  let ν : Measure (EuclideanSpace ℝ (Fin n.val)) :=
    (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
  let _ : IsProbabilityMeasure ν :=
    Measure.isProbabilityMeasure_map (WithLp.measurable_toLp 2 (Fin n.val → ℝ)).aemeasurable
  let _ : IsProbabilityMeasure γ :=
    show IsProbabilityMeasure (Measure.pi fun _ : L ↦ ν) from inferInstance
  have hAdd : Measurable (fun z : Ω × X ↦ z.1 + shift z.2) :=
    measurable_fst.add hShiftSnd
  have hTranslate : Measurable translate := hAdd.prodMk measurable_snd
  have hCenter : Measurable center :=
    (measurable_fst.sub hShiftSnd).prodMk measurable_snd
  have hForward : Q = (μ.prod posLaw).map translate := by
    rw [hPos]
    exact withDensity_prod_eq_map_sections μ γ d g r hd hg hr _ hAdd hFactor hKernel
  have hInverse : center ∘ translate = id := by
    funext z
    exact Prod.ext (add_sub_cancel_right z.1 (shift z.2)) rfl
  refine ⟨hForward, ?_⟩
  calc
    Q.map center = ((μ.prod posLaw).map translate).map center :=
      congrArg (fun U : Measure (Ω × X) ↦ U.map center) hForward
    _ = μ.prod posLaw := by rw [Measure.map_map hCenter hTranslate, hInverse, Measure.map_id]

end

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceJointShift
