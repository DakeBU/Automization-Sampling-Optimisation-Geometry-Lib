import AutoSamplingTheory.ExampleCases.ProximalBPS.FirstOrderProx

open Module
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal

#print axioms FirstOrderProx.first_order_prox

namespace ProximalBPSFirstOrderProxTest
noncomputable section

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The form used in Theorem 4.3. If the initial residual is at most `r √(d η)`, a budget of
`2 (1 + log (1 + r))` queries is enough to find a point with a small residual. -/
theorem budget {V : E → ℝ} {α β : ℝ≥0} {η : ℝ} (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) {y x : E} {r : ℝ} {Q : ℕ} (hd : 0 < finrank ℝ E)
    (hr : ‖y - η • gradient V x - x‖ ≤ r * Real.sqrt (finrank ℝ E * η))
    (hQ : 2 * (1 + Real.log (1 + r)) ≤ Q) :
    ∃ n < Q, ∃ z : E, z = (fun x : E => x - (2 / ((α : ℝ) + β + 2 / η)) •
        (gradient V x + η⁻¹ • (x - y)))^[n] x ∧
      ‖y - η • gradient V z - z‖ ≤ Real.sqrt (finrank ℝ E * η) := by
  obtain ⟨-, -, h, -⟩ := FirstOrderProx.first_order_prox hα hαβ hV hH hη hβη
  obtain ⟨h1, h2⟩ := h y x
  have hs : 0 < Real.sqrt (finrank ℝ E * η) := Real.sqrt_pos.2 (by positivity)
  refine ⟨_, ?_, _, rfl, h1⟩
  have h3 : ‖y - η • gradient V x - x‖ / Real.sqrt (finrank ℝ E * η) ≤ r := (div_le_iff₀ hs).2 hr
  have h4 : (0 : ℝ) ≤ ‖y - η • gradient V x - x‖ / Real.sqrt (finrank ℝ E * η) := by positivity
  have h5 := h2.trans ((by gcongr : _ ≤ 2 * (1 + Real.log (1 + r))).trans hQ)
  exact_mod_cast h5

omit [MeasurableSpace E] [BorelSpace E] in
/-- For the standard Gaussian potential and `η = 1`, one step from any start reaches the exact proximal
point `y / 2`, where the residual vanishes. -/
theorem gaussian_step (x y : E) :
    let z := x - (2 / ((1 : ℝ) + 1 + 2 / 1)) •
      (gradient (fun x : E => ‖x‖ ^ 2 / 2) x + (1 : ℝ)⁻¹ • (x - y))
    z = (1 / 2 : ℝ) • y ∧ y - (1 : ℝ) • gradient (fun x : E => ‖x‖ ^ 2 / 2) z - z = 0 := by
  intro z
  have hV (x : E) : gradient (fun x : E => ‖x‖ ^ 2 / 2) x = x := by
    refine HasGradientAt.gradient ?_
    rw [hasGradientAt_iff_hasFDerivAt]
    have h := (hasFDerivAt_id x).norm_sq.const_mul (1 / 2 : ℝ)
    refine (h.congr_fderiv ?_).congr_of_eventuallyEq (Filter.Eventually.of_forall fun y => ?_)
    · ext v; simp
    · simp only [id]; ring
  have h : z = (1 / 2 : ℝ) • y := by
    dsimp only [z]
    rw [hV]
    module
  refine ⟨h, ?_⟩
  rw [hV, h]
  module

end
end ProximalBPSFirstOrderProxTest
