/-
Copyright (c) 2026 Samplinglib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Analysis.SpecialFunctions.SmoothTransition
import Mathlib.Data.PNat.Basic

open scoped BigOperators

/-!
# The literal radial cutoff at a spatial location

Zhou–Suzuki, arXiv:2611.05813v1 (CC BY 4.0), Eq. (16) and footnote 2.
This isolates the continuity, range and plateau used after Eq. (51) and
in the reference spatial marginal following Eq. (71).
-/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.RadialEnvelope

/-- The actual trailing-block cutoff is continuous and lies in `[0,1]`.
It is one when each participating normalized radius lies in the scalar plateau.
This is not a differentiability or support statement. -/
theorem radialCutoff_continuous_mem_Icc_eq_one (n : ℕ+) (h : ℕ) (i : Fin (h + 1)) :
    let χ := fun r : ℝ ↦
      expNegInvGlue (r - 13 / 20) /
        (expNegInvGlue (r - 13 / 20) + expNegInvGlue (7 / 10 - r)) *
      (expNegInvGlue (1 - r) /
        (expNegInvGlue (1 - r) + expNegInvGlue (r - 19 / 20)))
    let r := fun (x : Fin (h + 1) → EuclideanSpace ℝ (Fin n.val))
        (j : Fin (h - i.val + 1)) ↦
      ‖x ⟨i.val + j.val, by omega⟩‖ / Real.sqrt n.val
    let C := fun x ↦ ∏ j, χ (r x j)
    Continuous C ∧ (∀ x, C x ∈ Set.Icc (0 : ℝ) 1) ∧
      ∀ x, (∀ j, r x j ∈ Set.Icc (7 / 10 : ℝ) (19 / 20)) → C x = 1 := by
  intro χ r C
  have hden (a b : ℝ) (hab : 0 < a + b) :
      0 < expNegInvGlue a + expNegInvGlue b := by
    by_cases ha : 0 < a
    · exact add_pos_of_pos_of_nonneg (expNegInvGlue.pos_of_pos ha) (expNegInvGlue.nonneg b)
    · have hb : 0 < b := by linarith [le_of_not_gt ha]
      exact add_pos_of_nonneg_of_pos (expNegInvGlue.nonneg a) (expNegInvGlue.pos_of_pos hb)
  have hleft (t : ℝ) : 0 < expNegInvGlue (t - 13 / 20) + expNegInvGlue (7 / 10 - t) :=
    hden _ _ (by linarith)
  have hright (t : ℝ) : 0 < expNegInvGlue (1 - t) + expNegInvGlue (t - 19 / 20) :=
    hden _ _ (by linarith)
  have hχ_cont : Continuous χ := by
    have hρ : Continuous expNegInvGlue := (expNegInvGlue.contDiff (n := 0)).continuous
    have h₁ : Continuous (fun t : ℝ ↦ expNegInvGlue (t - 13 / 20)) :=
      hρ.comp (continuous_id.sub continuous_const)
    have h₂ : Continuous (fun t : ℝ ↦ expNegInvGlue (7 / 10 - t)) :=
      hρ.comp (continuous_const.sub continuous_id)
    have h₃ : Continuous (fun t : ℝ ↦ expNegInvGlue (1 - t)) :=
      hρ.comp (continuous_const.sub continuous_id)
    have h₄ : Continuous (fun t : ℝ ↦ expNegInvGlue (t - 19 / 20)) :=
      hρ.comp (continuous_id.sub continuous_const)
    exact (h₁.div (h₁.add h₂) (fun t ↦ (hleft t).ne')).mul
      (h₃.div (h₃.add h₄) (fun t ↦ (hright t).ne'))
  have hratio (a b : ℝ) (hd : 0 < expNegInvGlue a + expNegInvGlue b) :
      expNegInvGlue a / (expNegInvGlue a + expNegInvGlue b) ∈ Set.Icc (0 : ℝ) 1 :=
    ⟨div_nonneg (expNegInvGlue.nonneg a) hd.le,
      (div_le_one hd).2 (le_add_of_nonneg_right (expNegInvGlue.nonneg b))⟩
  have hχ_range (t : ℝ) : χ t ∈ Set.Icc (0 : ℝ) 1 := by
    have h₁ := hratio (t - 13 / 20) (7 / 10 - t) (hleft t)
    have h₂ := hratio (1 - t) (t - 19 / 20) (hright t)
    exact ⟨mul_nonneg h₁.1 h₂.1, mul_le_one₀ h₁.2 h₂.1 h₂.2⟩
  have hχ_one (t : ℝ) (ht : t ∈ Set.Icc (7 / 10 : ℝ) (19 / 20)) : χ t = 1 := by
    have hp₁ : 0 < expNegInvGlue (t - 13 / 20) :=
      expNegInvGlue.pos_of_pos (by linarith [ht.1])
    have hp₂ : 0 < expNegInvGlue (1 - t) :=
      expNegInvGlue.pos_of_pos (by linarith [ht.2])
    have hz₁ : expNegInvGlue (7 / 10 - t) = 0 :=
      expNegInvGlue.zero_of_nonpos (sub_nonpos.mpr ht.1)
    have hz₂ : expNegInvGlue (t - 19 / 20) = 0 :=
      expNegInvGlue.zero_of_nonpos (sub_nonpos.mpr ht.2)
    simp only [χ, hz₁, hz₂, add_zero, div_self hp₁.ne', div_self hp₂.ne', one_mul]
  refine ⟨?_, ?_, ?_⟩
  · refine continuous_finsetProd Finset.univ (fun j _ ↦ hχ_cont.comp ?_)
    have hcoord : Continuous (fun x : Fin (h + 1) → EuclideanSpace ℝ (Fin n.val) ↦
        x ⟨i.val + j.val, by omega⟩) := continuous_apply _
    exact hcoord.norm.div_const _
  · intro x
    exact ⟨Finset.prod_nonneg (fun j _ ↦ (hχ_range (r x j)).1),
      Finset.prod_le_one (fun j _ ↦ (hχ_range (r x j)).1) (fun j _ ↦ (hχ_range (r x j)).2)⟩
  · intro x hx
    exact Finset.prod_eq_one (fun j _ ↦ hχ_one (r x j) (hx j))

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.RadialEnvelope
