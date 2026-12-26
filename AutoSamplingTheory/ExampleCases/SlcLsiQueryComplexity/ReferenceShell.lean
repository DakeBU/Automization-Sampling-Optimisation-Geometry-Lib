/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceLocationLaw
import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.BaselineShell
import Mathlib.MeasureTheory.Measure.OpenPos

/-! The position shell in the proof of Zhou–Suzuki Lemma 7.2,
arXiv:2611.05813v1, §7.3 (CC BY 4.0). The finite estimate reuses the
baseline bound Eq. (53). It does not compare the reference to an actual
warm-start law or use the source depth schedule. -/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceShell

open MeasureTheory ProbabilityTheory Set
open scoped BigOperators Classical
open AngularDegree BaselineShell ReferenceLocationLaw SpatialMoment

private theorem baselineShell_measureReal_pos (n : ℕ+) (h : ℕ) :
    let X := Fin (h + 1) → EuclideanSpace ℝ (Fin n.val)
    let γ : Measure X := Measure.pi fun _ : Fin (h + 1) ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let R : Set X := {x | ∀ j : Fin (h + 1),
      ‖x j‖ / Real.sqrt n.val ∈ Icc (3 / 4 : ℝ) (9 / 10)}
    0 < γ.real R := by
  let L := Fin (h + 1)
  let E := EuclideanSpace ℝ (Fin n.val)
  let ρ : Measure (Fin n.val → ℝ) := Measure.pi fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3)
  let pack : (Fin n.val → ℝ) → E := WithLp.toLp 2
  let ν := ρ.map pack
  let γ : Measure (L → E) := Measure.pi fun _ : L ↦ ν
  let r := Real.sqrt (n.val : ℝ)
  let U : Set E := {z | ‖z‖ / r ∈ Ioo (3 / 4 : ℝ) (9 / 10)}
  let R : Set (L → E) := {x | ∀ j : L, ‖x j‖ / r ∈ Icc (3 / 4 : ℝ) (9 / 10)}
  let i : Fin n.val := ⟨0, n.pos⟩
  let a : ℝ := (4 / 5) * r
  have hr : 0 < r := by dsimp [r]; positivity
  have ha : 0 ≤ a := by dsimp [a]; positivity
  have hpack : Continuous pack := PiLp.continuous_toLp 2 (fun _ : Fin n.val ↦ ℝ)
  have hU : IsOpen U :=
    isOpen_Ioo.preimage (continuous_norm.div_const r)
  have hne : (pack ⁻¹' U).Nonempty := by
    refine ⟨Pi.single i a, ?_⟩
    change ‖PiLp.single 2 (β := fun _ : Fin n.val ↦ ℝ) i a‖ / r ∈ Ioo (3 / 4 : ℝ) (9 / 10)
    rw [PiLp.norm_single, Real.norm_eq_abs, abs_of_nonneg ha,
      show a / r = (4 / 5 : ℝ) by dsimp [a]; field_simp]
    norm_num [Set.mem_Ioo]
  have : Measure.IsOpenPosMeasure (gaussianReal 0 (2 / 3)) :=
    (gaussianReal_absolutelyContinuous' 0 (v := 2 / 3) (by norm_num)).isOpenPosMeasure
  have : Measure.IsOpenPosMeasure ρ := by dsimp [ρ]; infer_instance
  have hνU : 0 < ν U := by
    change 0 < ρ.map pack U
    rw [Measure.map_apply hpack.measurable hU.measurableSet]
    exact (hU.preimage hpack).measure_pos ρ hne
  have : IsProbabilityMeasure ν := Measure.isProbabilityMeasure_map hpack.measurable.aemeasurable
  have : IsProbabilityMeasure γ := show IsProbabilityMeasure (Measure.pi fun _ : L ↦ ν)
    from inferInstance
  have hprod : 0 < γ (Set.pi Set.univ (fun _ : L ↦ U)) := by
    change 0 < (Measure.pi fun _ : L ↦ ν) (Set.pi Set.univ (fun _ : L ↦ U))
    rw [Measure.pi_pi]
    exact bot_lt_iff_ne_bot.mpr (Finset.prod_ne_zero_iff.mpr (fun _ _ ↦ hνU.ne'))
  have hsub : Set.pi Set.univ (fun _ : L ↦ U) ⊆ R := by
    intro x hx j
    exact Ioo_subset_Icc_self (hx j (Set.mem_univ j))
  exact ENNReal.toReal_pos (ne_of_gt (hprod.trans_le (measure_mono hsub))) (measure_ne_top γ R)

/-- The actual Eq. (71) position marginal satisfies the source ratio
bound and the explicit finite baseline rate, with the denominator proved
positive rather than assumed. -/
theorem referenceLocation_measureReal_compl_shell_le (n : ℕ+) (h : ℕ) (β : Fin (h + 1) → ℝ) :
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
    let refLoc := Q.map Prod.snd
    let R : Set X := {x | ∀ j : L, ‖x j‖ / Real.sqrt n.val ∈ Set.Icc (3 / 4 : ℝ) (9 / 10)}
    0 < γ.real R ∧
      refLoc.real Rᶜ ≤ γ.real Rᶜ / γ.real R ∧
      refLoc.real Rᶜ ≤ 2 * ((h : ℝ) + 1) * Real.exp (-(n.val : ℝ) / 150) := by
  intro L X P B C E degree χ tail c field Ω H μ γ w m M Q refLoc R
  let ν : Measure (EuclideanSpace ℝ (Fin n.val)) :=
    (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
  have : IsProbabilityMeasure ν :=
    Measure.isProbabilityMeasure_map (WithLp.measurable_toLp 2 (Fin n.val → ℝ)).aemeasurable
  have : IsProbabilityMeasure γ := show IsProbabilityMeasure (Measure.pi fun _ : L ↦ ν)
    from inferInstance
  obtain ⟨hQ, hRef⟩ := referenceLaw_isProbabilityMeasure_map_snd n h β
  have : IsProbabilityMeasure Q := hQ
  have : IsProbabilityMeasure refLoc := Measure.isProbabilityMeasure_map measurable_snd.aemeasurable
  obtain ⟨_, hmInt, hR, hmRange, hmShell, hMRange, _⟩ :=
    linearMoment_spatialEnvelope n h β
  have hMpos : 0 < M := zero_lt_one.trans_le hMRange.1
  have hnonneg (x : X) : 0 ≤ m x / M :=
    div_nonneg (zero_le_one.trans (hmRange x).1) hMpos.le
  have hdInt : Integrable (fun x : X ↦ m x / M) (γ.restrict R) :=
    (hmInt.div_const M).restrict
  have hR' : MeasurableSet R := hR
  have hRefR : refLoc.real R = ∫ x in R, m x / M ∂γ := by
    change (refLoc R).toReal = _
    rw [show refLoc = γ.withDensity (fun x ↦ ENNReal.ofReal (m x / M)) from hRef,
      withDensity_apply _ hR', ← ofReal_integral_eq_lintegral_ofReal hdInt
        (Filter.Eventually.of_forall hnonneg),
      ENNReal.toReal_ofReal (integral_nonneg hnonneg)]
  have hplateau : γ.real R ≤ refLoc.real R := by
    rw [hRefR]
    have h1 : ∀ᵐ x ∂γ.restrict R, (1 : ℝ) ≤ m x / M :=
      (ae_restrict_mem hR').mono fun x hx ↦
        (le_div_iff₀ hMpos).mpr (by
          rw [one_mul]
          exact hMRange.2.trans_eq (hmShell hx).symm)
    simpa only [integral_const, measureReal_restrict_apply_univ, smul_eq_mul, mul_one] using
      integral_mono_ae (integrable_const (μ := γ.restrict R) (1 : ℝ)) hdInt h1
  have hdom : refLoc.real Rᶜ ≤ γ.real Rᶜ := by
    have hRefSum := measureReal_add_measureReal_compl (μ := refLoc) hR'
    have hγsum := measureReal_add_measureReal_compl (μ := γ) hR'
    rw [probReal_univ] at hRefSum hγsum
    linarith
  have hpos : 0 < γ.real R := baselineShell_measureReal_pos n h
  have hle : γ.real R ≤ 1 := by
    rw [← probReal_univ (μ := γ)]
    exact measureReal_mono (Set.subset_univ R)
  refine ⟨hpos, ?_, hdom.trans (baselineGaussian_measureReal_compl_shell_le n h)⟩
  exact hdom.trans ((le_div_iff₀ hpos).mpr (mul_le_of_le_one_right measureReal_nonneg hle))

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.ReferenceShell
