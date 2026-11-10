import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.RadialEnvelope

open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.RadialEnvelope
open scoped BigOperators

/-- The paper's narrower good shell lies in the exact plateau of every level. -/
example (n : ℕ+) (h : ℕ) (i : Fin (h + 1))
    (x : Fin (h + 1) → EuclideanSpace ℝ (Fin n.val))
    (hx : ∀ j, ‖x j‖ / Real.sqrt n.val ∈ Set.Icc (3 / 4 : ℝ) (9 / 10)) :
    let χ := fun r : ℝ ↦
      expNegInvGlue (r - 13 / 20) /
        (expNegInvGlue (r - 13 / 20) + expNegInvGlue (7 / 10 - r)) *
      (expNegInvGlue (1 - r) /
        (expNegInvGlue (1 - r) + expNegInvGlue (r - 19 / 20)))
    (∏ j : Fin (h - i.val + 1), χ (‖x ⟨i.val + j.val, by omega⟩‖ / Real.sqrt n.val)) = 1 := by
  intro χ
  apply (radialCutoff_continuous_mem_Icc_eq_one n h i).2.2 x
  intro j
  have hj := hx ⟨i.val + j.val, by omega⟩
  exact ⟨le_trans (by norm_num) hj.1, le_trans hj.2 (by norm_num)⟩

#print axioms radialCutoff_continuous_mem_Icc_eq_one
