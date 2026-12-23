import AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicCoercivity

/-!
# Check of Lemma B.1

The operator `U_PP` of the lemma maps functions with mean zero to functions with mean zero. So its bound
on these functions can be iterated: the chain that moves from `Y₊` to `Y₋` forgets its start at the
geometric rate `((1 - αη) / (1 + αη)) ^ n`.
-/

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal

#print axioms MacroscopicCoercivity.uniform_macroscopic_coercivity

namespace ProximalBPSMacroscopicCoercivityTest
noncomputable section

theorem geometric_decay
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let joint : Measure (E × E) := Measure.map (fun z => (z.1, z.1 + Real.sqrt η • z.2))
      (((volume : Measure E).tilted fun x => -V x).prod (stdGaussian E))
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η))
    ∃ (I : Lp ℝ 2 joint.snd →L[ℝ] Lp ℝ 2 joint) (P U : Lp ℝ 2 joint →L[ℝ] Lp ℝ 2 joint)
      (T : Lp ℝ 2 joint.snd →L[ℝ] Lp ℝ 2 joint.snd),
      (∀ f : Lp ℝ 2 joint.snd, I f =ᵐ[joint] fun z => f z.2) ∧
      (∀ g : Lp ℝ 2 joint, P g =ᵐ[joint] fun z => ∫ x, g (x, z.2) ∂q z.2) ∧
      (∀ g : Lp ℝ 2 joint, U g =ᵐ[joint] fun z => g (z.1, (2 : ℝ) • z.1 - z.2)) ∧
      I ∘L T = P ∘L U ∘L P ∘L I ∧
      ∀ f : Lp ℝ 2 joint.snd, ∫ y, f y ∂joint.snd = 0 → ∀ n : ℕ,
        ∫ y, (T ^ n) f y ∂joint.snd = 0 ∧ ‖(T ^ n) f‖ ≤ ((1 - α * η) / (1 + α * η)) ^ n * ‖f‖ := by
  intro joint q
  obtain ⟨-, -, I, P, U, T, Γ, hI, hP, hU, hT, -, -, -, h⟩ :=
    MacroscopicCoercivity.uniform_macroscopic_coercivity hα hαβ hV hH hη hβη
  have ha : (α : ℝ) * η ≤ 1 :=
    (mul_le_mul_of_nonneg_right (by exact_mod_cast hαβ) hη.le).trans hβη
  have hr : 0 ≤ (1 - α * η) / (1 + α * η) := div_nonneg (sub_nonneg.2 ha) (by positivity)
  refine ⟨I, P, U, T, hI, hP, hU, hT, fun f hf n => ?_⟩
  induction n with
  | zero => simpa using hf
  | succ n ih =>
    obtain ⟨h1, -, h2, -⟩ := h _ ih.1
    rw [pow_succ', pow_succ', mul_assoc]
    exact ⟨h1, h2.trans (mul_le_mul_of_nonneg_left ih.2 hr)⟩

end
end ProximalBPSMacroscopicCoercivityTest
