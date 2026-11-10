/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import AutoSamplingTheory.TechnicalLemmas.Probability.SphereHaar
import Mathlib.Analysis.Normed.Module.Normalize
import Mathlib.MeasureTheory.Function.SpecialFunctions.Inner

/-! The fixed-point hidden-direction crossing estimate in Zhou–Suzuki,
arXiv:2611.05813v1, Lemma 7.4 and §7.5 (CC BY 4.0).
The direction has the actual normalized Euclidean surface law. -/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.HiddenDirectionSlab

open MeasureTheory Matrix
open scoped BigOperators ENNReal
open AutoSamplingTheory.TechnicalLemmas.Probability.OrthogonalHaar
open AutoSamplingTheory.TechnicalLemmas.Probability.SphereHaar

noncomputable section

/-- Each column of a Haar orthogonal basis has the same spherical law.
Parseval and averaging over the columns give its projection moment. -/
private theorem surface_inner_sq (n : ℕ+) (e : EuclideanSpace ℝ (Fin n.val)) :
    let τ := (volume : Measure (EuclideanSpace ℝ (Fin n.val))).toSphere
    let σ : Measure (EuclideanSpace ℝ (Fin n.val)) := (τ Set.univ)⁻¹ • τ.map Subtype.val
    IsProbabilityMeasure σ ∧ Integrable (fun v ↦ inner ℝ v e ^ 2) σ ∧
      (∫ v, inner ℝ v e ^ 2 ∂σ) = ‖e‖ ^ 2 / n.val := by
  classical
  intro τ σ
  let E := EuclideanSpace ℝ (Fin n.val)
  let G := Matrix.orthogonalGroup (Fin n.val) ℝ
  let μ := orthogonalHaar n.val
  let _ : IsProbabilityMeasure μ := (orthogonalHaar_spec n.val).1
  let col (j : Fin n.val) (O : G) : E :=
    WithLp.toLp 2 (fun i ↦ (O : Matrix (Fin n.val) (Fin n.val) ℝ) i j)
  have hCol (j : Fin n.val) : Continuous (col j) :=
    (PiLp.continuous_toLp 2 (fun _ : Fin n.val ↦ ℝ)).comp
      (continuous_pi (fun i ↦ continuous_subtype_val.matrix_elem i j))
  have hMap (j : Fin n.val) : μ.map (col j) = σ :=
    column_map_eq_normalized_surface j
  have hProb : IsProbabilityMeasure σ := by
    let j : Fin n.val := ⟨0, n.pos⟩
    rw [← hMap j]
    exact Measure.isProbabilityMeasure_map (hCol j).measurable.aemeasurable
  let _ : IsProbabilityMeasure σ := hProb
  have hSphere : ∀ᵐ v ∂σ, ‖v‖ = 1 := by
    let η : Measure (Metric.sphere (0 : E) 1) := (τ Set.univ)⁻¹ • τ
    have hσ : σ = η.map Subtype.val := by rw [Measure.map_smul]
    rw [hσ]
    apply (ae_map_iff measurable_subtype_coe.aemeasurable
      (isClosed_eq continuous_norm continuous_const).measurableSet).2
    exact Filter.Eventually.of_forall (fun v ↦ mem_sphere_zero_iff_norm.mp v.property)
  let f : E → ℝ := fun v ↦ inner ℝ v e ^ 2
  have hf : Continuous f := (continuous_id.inner continuous_const).pow 2
  have hInt : Integrable f σ := by
    refine (integrable_const (‖e‖ ^ 2 : ℝ)).mono' hf.aestronglyMeasurable ?_
    filter_upwards [hSphere] with v hv
    change ‖inner ℝ v e ^ 2‖ ≤ ‖e‖ ^ 2
    rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _), ← sq_abs (inner ℝ v e)]
    have hvBound := abs_real_inner_le_norm v e
    rw [hv, one_mul] at hvBound
    exact pow_le_pow_left₀ (abs_nonneg _) hvBound 2
  have hIntCol (j : Fin n.val) : Integrable (fun O ↦ f (col j O)) μ := by
    have h : Integrable f (μ.map (col j)) := by rw [hMap j]; exact hInt
    exact (integrable_map_measure hf.aestronglyMeasurable
      (hCol j).measurable.aemeasurable).mp h
  have hParseval (O : G) : ∑ j : Fin n.val, f (col j O) = ‖e‖ ^ 2 := by
    let U : unitary (E →L[ℝ] E) :=
      ⟨Matrix.toEuclideanCLM (𝕜 := ℝ) (n := Fin n.val)
        (O : Matrix (Fin n.val) (Fin n.val) ℝ),
        Unitary.map_mem (Matrix.toEuclideanCLM (𝕜 := ℝ) (n := Fin n.val)) O.property⟩
    let b := (EuclideanSpace.basisFun (Fin n.val) ℝ).map (Unitary.linearIsometryEquiv U)
    have hColBasis (j : Fin n.val) : b j = col j O := by
      rw [show b j = (Unitary.linearIsometryEquiv U) (EuclideanSpace.basisFun (Fin n.val) ℝ j)
        from OrthonormalBasis.map_apply _ _ _, EuclideanSpace.basisFun_apply]
      apply (WithLp.equiv 2 (Fin n.val → ℝ)).injective
      change (O : Matrix (Fin n.val) (Fin n.val) ℝ) *ᵥ Pi.single j 1 = fun i ↦
        (O : Matrix (Fin n.val) (Fin n.val) ℝ) i j
      rw [Matrix.mulVec_single_one]
      rfl
    simpa only [f, hColBasis] using b.sum_sq_inner_right e
  have hAvg : ‖e‖ ^ 2 = (n.val : ℝ) * (∫ v, f v ∂σ) := by
    calc
      ‖e‖ ^ 2 = ∫ _ : G, ‖e‖ ^ 2 ∂μ := by rw [integral_const, probReal_univ, one_smul]
      _ = ∫ O, ∑ j : Fin n.val, f (col j O) ∂μ :=
        integral_congr_ae (Filter.Eventually.of_forall fun O ↦ (hParseval O).symm)
      _ = ∑ j : Fin n.val, ∫ O, f (col j O) ∂μ :=
        integral_finsetSum _ (fun j _ ↦ hIntCol j)
      _ = ∑ _ : Fin n.val, ∫ v, f v ∂σ := by
        refine Finset.sum_congr rfl fun j _ ↦ ?_
        rw [← hMap j, integral_map (hCol j).measurable.aemeasurable
          hf.aestronglyMeasurable]
      _ = (n.val : ℝ) * (∫ v, f v ∂σ) := by simp
  refine ⟨hProb, hInt, ?_⟩
  exact (eq_div_iff (Nat.cast_ne_zero.mpr n.ne_zero)).2 (by
    simpa only [mul_comm] using hAvg.symm)

/-- The fixed-point slab-crossing probability with the source's exact
norm bands, projective distance, thresholds and constant. -/
theorem hiddenDirection_slabCrossing_le (n : ℕ+)
    (x y : EuclideanSpace ℝ (Fin n.val)) (ρ : ℝ)
    (hx : ‖x‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val))
    (hy : ‖y‖ ∈ Set.Icc (3 / 4 * Real.sqrt n.val) (9 / 10 * Real.sqrt n.val))
    (hρpos : 0 < ρ) (hρmax : ρ ≤ 1 / 4)
    (hclose : min ‖NormedSpace.normalize x - NormedSpace.normalize y‖
      ‖NormedSpace.normalize x + NormedSpace.normalize y‖ ≤ ρ) :
    let τ := (volume : Measure (EuclideanSpace ℝ (Fin n.val))).toSphere
    let σ : Measure (EuclideanSpace ℝ (Fin n.val)) := (τ Set.univ)⁻¹ • τ.map Subtype.val
    σ.real {v | (9 / 20 : ℝ) < |inner ℝ v x| ∧ |inner ℝ v y| ≤ (7 / 25 : ℝ)} ≤ 256 * ρ ^ 2 := by
  intro τ σ
  have hn : (0 : ℝ) < n.val := by exact_mod_cast n.pos
  have hsqrt := Real.sqrt_pos.2 hn
  have hxpos : 0 < ‖x‖ := (by positivity : 0 < 3 / 4 * Real.sqrt n.val).trans_le hx.1
  have hypos : 0 < ‖y‖ := (by positivity : 0 < 3 / 4 * Real.sqrt n.val).trans_le hy.1
  let u := NormedSpace.normalize x
  let w := NormedSpace.normalize y
  let α := inner ℝ u w
  have hu : ‖u‖ = 1 := NormedSpace.norm_normalize (norm_pos_iff.mp hxpos)
  have hw : ‖w‖ = 1 := NormedSpace.norm_normalize (norm_pos_iff.mp hypos)
  have hρsq : ρ ^ 2 ≤ (1 / 4 : ℝ) ^ 2 :=
    pow_le_pow_left₀ hρpos.le hρmax 2
  have hα : 1 - ρ ^ 2 / 2 ≤ |α| := by
    change min ‖u - w‖ ‖u + w‖ ≤ ρ at hclose
    rcases min_le_iff.mp hclose with hd | hd
    · have hp := pow_le_pow_left₀ (norm_nonneg (u - w)) hd 2
      rw [norm_sub_sq_real, hu, hw] at hp
      change 1 ^ 2 - 2 * α + 1 ^ 2 ≤ ρ ^ 2 at hp
      linarith [le_abs_self α]
    · have hp := pow_le_pow_left₀ (norm_nonneg (u + w)) hd 2
      rw [norm_add_sq_real, hu, hw] at hp
      change 1 ^ 2 + 2 * α + 1 ^ 2 ≤ ρ ^ 2 at hp
      linarith [neg_le_abs α]
  have hαEq : α = inner ℝ x y / (‖x‖ * ‖y‖) := by
    dsimp [α, u, w, NormedSpace.normalize]
    rw [real_inner_smul_left, real_inner_smul_right]
    field_simp [hxpos.ne', hypos.ne']
  let c := inner ℝ x y / ‖x‖ ^ 2
  let e := y - c • x
  have hcEq : c = (‖y‖ / ‖x‖) * α := by
    rw [hαEq]
    dsimp [c]
    field_simp [hxpos.ne', hypos.ne']
  have hRatio : (5 / 6 : ℝ) ≤ ‖y‖ / ‖x‖ := by
    apply (le_div_iff₀ hxpos).2
    linarith [hx.2, hy.1]
  have hSlack : 0 < 1 - ρ ^ 2 / 2 := by nlinarith only [hρsq]
  have hc : (5 / 6 : ℝ) * (1 - ρ ^ 2 / 2) ≤ |c| := by
    rw [hcEq, abs_mul, abs_of_pos (div_pos hypos hxpos)]
    exact mul_le_mul hRatio hα hSlack.le (by positivity)
  have heEq : ‖e‖ ^ 2 = ‖y‖ ^ 2 * (1 - α ^ 2) := by
    change ‖y - c • x‖ ^ 2 = _
    rw [norm_sub_sq_real, real_inner_smul_right, real_inner_comm x y,
      norm_smul, Real.norm_eq_abs, mul_pow, sq_abs, hαEq]
    dsimp [c]
    field_simp [hxpos.ne', hypos.ne']
    ring
  have hαsq : (1 - ρ ^ 2 / 2) ^ 2 ≤ α ^ 2 := by
    rw [← sq_abs α]
    exact pow_le_pow_left₀ hSlack.le hα 2
  have heFactor : 1 - α ^ 2 ≤ ρ ^ 2 := by
    nlinarith only [hαsq, sq_nonneg (ρ ^ 2)]
  have hySq : ‖y‖ ^ 2 ≤ (n.val : ℝ) := by
    have hyRoot : ‖y‖ ≤ Real.sqrt n.val := by linarith [hy.2]
    simpa only [Real.sq_sqrt hn.le] using pow_le_pow_left₀ (norm_nonneg y) hyRoot 2
  have heBound : ‖e‖ ^ 2 ≤ (n.val : ℝ) * ρ ^ 2 := by
    rw [heEq]
    exact (mul_le_mul_of_nonneg_left heFactor (sq_nonneg _)).trans
      (mul_le_mul_of_nonneg_right hySq (sq_nonneg _))
  let event : Set (EuclideanSpace ℝ (Fin n.val)) :=
    {v | (9 / 20 : ℝ) < |inner ℝ v x| ∧ |inner ℝ v y| ≤ (7 / 25 : ℝ)}
  let f : EuclideanSpace ℝ (Fin n.val) → ℝ := fun v ↦ inner ℝ v e ^ 2
  have hEvent : event ⊆ {v | (1 / 16 : ℝ) ^ 2 ≤ f v} := by
    intro v hv
    change (9 / 20 : ℝ) < |inner ℝ v x| ∧ |inner ℝ v y| ≤ (7 / 25 : ℝ) at hv
    have hId : c * inner ℝ v x = inner ℝ v y - inner ℝ v e := by
      simp [e, inner_sub_right, real_inner_smul_right]
    have hTriangle : |c| * |inner ℝ v x| ≤ |inner ℝ v y| + |inner ℝ v e| := by
      rw [← abs_mul, hId]
      exact abs_sub _ _
    have hcPos : 0 < |c| := (mul_pos (by norm_num) hSlack).trans_le hc
    have hProd : (5 / 6 : ℝ) * (1 - ρ ^ 2 / 2) * (9 / 20) <
        |c| * |inner ℝ v x| :=
      (mul_le_mul_of_nonneg_right hc (by norm_num)).trans_lt
        (mul_lt_mul_of_pos_left hv.1 hcPos)
    have hThreshold : (1 / 16 : ℝ) < |inner ℝ v e| := by
      nlinarith only [hProd, hTriangle, hv.2, hρsq]
    change (1 / 16 : ℝ) ^ 2 ≤ inner ℝ v e ^ 2
    rw [← sq_abs (inner ℝ v e)]
    exact pow_le_pow_left₀ (by norm_num) hThreshold.le 2
  obtain ⟨hProb, hInt, hMoment⟩ := surface_inner_sq n e
  let _ : IsProbabilityMeasure σ := hProb
  have hInt' : Integrable f σ := hInt
  have hMarkov := mul_meas_ge_le_integral_of_nonneg
    (Filter.Eventually.of_forall (fun v ↦ sq_nonneg (inner ℝ v e))) hInt' ((1 / 16 : ℝ) ^ 2)
  have hMomentBound : (∫ v, f v ∂σ) ≤ ρ ^ 2 := by
    change (∫ v, inner ℝ v e ^ 2 ∂σ) ≤ ρ ^ 2
    rw [show (∫ v, inner ℝ v e ^ 2 ∂σ) = ‖e‖ ^ 2 / n.val from hMoment]
    exact (div_le_iff₀ hn).2 (by simpa only [mul_comm] using heBound)
  change σ.real event ≤ 256 * ρ ^ 2
  calc
    σ.real event ≤ σ.real {v | (1 / 16 : ℝ) ^ 2 ≤ f v} := measureReal_mono hEvent
    _ ≤ 256 * ρ ^ 2 := by nlinarith only [hMarkov, hMomentBound]

end

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.HiddenDirectionSlab
