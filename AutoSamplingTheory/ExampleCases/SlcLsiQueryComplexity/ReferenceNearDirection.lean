/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.HiddenDirectionSlab

/-! The near-direction averaging step in the proof of Zhou–Suzuki,
arXiv:2611.05813v1 Theorem 8, §7.1 after Eq. (67) (CC BY 4.0).
This uses an independent spherical direction factor. It does not construct
the paper's oracle run or identify its observable law. -/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceNearDirection

open MeasureTheory
open scoped ENNReal
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.HiddenDirectionSlab

noncomputable section

/-- Integrate the fixed-point crossing estimate over qualifying observations
in the product law with an independent, uniform hidden direction. -/
theorem referenceNearDirection_crossing_le {Ω : Type*} [MeasurableSpace Ω]
    (n : ℕ+) (μ : Measure Ω) [IsProbabilityMeasure μ]
    (x y : Ω → EuclideanSpace ℝ (Fin n.val)) (hx : Measurable x) (hy : Measurable y)
    (G : Set Ω) (hG : MeasurableSet G) (ρ : ℝ) (hρpos : 0 < ρ) (hρmax : ρ ≤ 1 / 4)
    (hgood : ∀ a ∈ G,
      ‖x a‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val) ∧
      ‖y a‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val) ∧
      min ‖NormedSpace.normalize (x a) - NormedSpace.normalize (y a)‖
        ‖NormedSpace.normalize (x a) + NormedSpace.normalize (y a)‖ < ρ) :
    let τ := (volume : Measure (EuclideanSpace ℝ (Fin n.val))).toSphere
    let σ : Measure (EuclideanSpace ℝ (Fin n.val)) := (τ Set.univ)⁻¹ • τ.map Subtype.val
    let A : Set (Ω × EuclideanSpace ℝ (Fin n.val)) :=
      {z | z.1 ∈ G ∧ (9 / 20 : ℝ) < |inner ℝ z.2 (x z.1)| ∧
        |inner ℝ z.2 (y z.1)| ≤ (7 / 25 : ℝ)}
    (μ.prod σ).real A ≤ (256 * ρ ^ 2) * μ.real G ∧
      (μ.prod σ).real A ≤ 256 * ρ ^ 2 := by
  intro τ σ A
  let E := EuclideanSpace ℝ (Fin n.val)
  let _ : NeZero n.val := ⟨n.ne_zero⟩
  let _ : NeZero τ := ⟨Measure.toSphere_ne_zero volume⟩
  let η : Measure (Metric.sphere (0 : E) 1) := (τ Set.univ)⁻¹ • τ
  let _ : IsProbabilityMeasure η := inferInstance
  have hσ : σ = η.map Subtype.val := by rw [Measure.map_smul]
  let _ : IsProbabilityMeasure σ := hσ.symm ▸
    Measure.isProbabilityMeasure_map measurable_subtype_coe.aemeasurable
  have hX : Measurable (fun z : Ω × E ↦ |inner ℝ z.2 (x z.1)|) :=
    continuous_abs.measurable.comp (Measurable.inner (𝕜 := ℝ) measurable_snd
      (hx.comp measurable_fst))
  have hY : Measurable (fun z : Ω × E ↦ |inner ℝ z.2 (y z.1)|) :=
    continuous_abs.measurable.comp (Measurable.inner (𝕜 := ℝ) measurable_snd
      (hy.comp measurable_fst))
  have hA : MeasurableSet A := (hG.preimage measurable_fst).inter
    ((measurableSet_lt measurable_const hX).inter (measurableSet_le hY measurable_const))
  let c : ℝ := 256 * ρ ^ 2
  have hc : 0 ≤ c := by positivity
  have hSections (a : Ω) :
      σ (Prod.mk a ⁻¹' A) ≤ G.indicator (fun _ ↦ ENNReal.ofReal c) a := by
    by_cases ha : a ∈ G
    · have hSet : Prod.mk a ⁻¹' A =
          {v : E | (9 / 20 : ℝ) < |inner ℝ v (x a)| ∧
            |inner ℝ v (y a)| ≤ (7 / 25 : ℝ)} := by
        ext v
        change (a ∈ G ∧ _) ↔ _
        exact ⟨And.right, fun h ↦ ⟨ha, h⟩⟩
      rw [hSet, Set.indicator_of_mem ha]
      obtain ⟨hxa, hya, hclose⟩ := hgood a ha
      have h := hiddenDirection_slabCrossing_le n (x a) (y a) ρ hxa hya hρpos hρmax hclose.le
      have h' := ENNReal.ofReal_le_ofReal h
      change ENNReal.ofReal (σ.real _) ≤ ENNReal.ofReal c at h'
      simpa only [measureReal_def, ENNReal.ofReal_toReal (measure_ne_top σ _)] using h'
    · have hSet : Prod.mk a ⁻¹' A = ∅ := by
        ext v
        change (a ∈ G ∧ _) ↔ v ∈ (∅ : Set E)
        simp [ha]
      simp [hSet, Set.indicator_of_notMem ha]
  have hBound : (μ.prod σ) A ≤ ENNReal.ofReal c * μ G := by
    rw [Measure.prod_apply hA, ← setLIntegral_const G (ENNReal.ofReal c),
      ← lintegral_indicator hG]
    exact lintegral_mono hSections
  have hReal := ENNReal.toReal_mono
    (ENNReal.mul_ne_top ENNReal.ofReal_ne_top (measure_ne_top μ G)) hBound
  rw [ENNReal.toReal_mul, ENNReal.toReal_ofReal hc] at hReal
  exact ⟨hReal, hReal.trans (mul_le_of_le_one_right hc measureReal_le_one)⟩

end

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceNearDirection
