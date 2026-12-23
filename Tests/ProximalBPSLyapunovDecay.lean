import AutoSamplingTheory.ExampleCases.ProximalBPS.LyapunovDecay

open MeasureTheory ProbabilityTheory InnerProductSpace ContinuousLinearMap
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal RealInnerProductSpace
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
open private gap_le_quarter from AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalHalfTurnBound
open private one_le_log_inv from AutoSamplingTheory.ExampleCases.ProximalBPS.LyapunovDecay

#print axioms LyapunovDecay.actual_lyapunov_decay

namespace ProximalBPSLyapunovDecayTest
noncomputable section

/-- A function that decreases by a fixed factor along a map and is comparable with the squared norm
gives geometric decay of the squared norm. -/
theorem norm_decay_of_one_step {F : Type*} [NormedAddCommGroup F] [NormedSpace ℝ F]
    (K : F →L[ℝ] F) (L : F → ℝ) (good : F → Prop) {t : ℝ} (ht : 0 ≤ t)
    (h : ∀ f, good f → good (K f) ∧ 1 / 2 * ‖f‖ ^ 2 ≤ L f ∧ L f ≤ 3 / 2 * ‖f‖ ^ 2 ∧ L (K f) ≤ t * L f)
    (f : F) (hf : good f) (n : ℕ) : ‖(K ^ n) f‖ ^ 2 ≤ 3 * t ^ n * ‖f‖ ^ 2 := by
  have key : good ((K ^ n) f) ∧ L ((K ^ n) f) ≤ t ^ n * L f := by
    induction n with
    | zero => exact ⟨hf, by simp⟩
    | succ n ih =>
      rw [pow_succ']
      change good (K ((K ^ n) f)) ∧ L (K ((K ^ n) f)) ≤ t ^ (n + 1) * L f
      refine ⟨(h _ ih.1).1, (h _ ih.1).2.2.2.trans ?_⟩
      calc
        t * L ((K ^ n) f) ≤ t * (t ^ n * L f) := mul_le_mul_of_nonneg_left ih.2 ht
        _ = t ^ (n + 1) * L f := by ring
  have h1 := (h _ key.1).2.1
  have h2 := mul_le_mul_of_nonneg_left (h f hf).2.2.1 (pow_nonneg ht n)
  linarith only [h1, h2, key.2]

set_option maxHeartbeats 2400000 in
set_option maxRecDepth 12000 in
/-- The form used in the proof of Theorem 3.5: `n` steps of the chain multiply the squared `L²`
norm of every mean-zero function by at most `3 (1 - ρ / (1600 Λ)) ^ n`. -/
theorem iterated_l2_decay
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64)
    (ρ : ℝ) (hρ : 0 < ρ) (hρ' : ρ < 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ops := halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ'
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let K : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      ops.2.toContinuousLinearMap ∘L (ρ • P + (1 - ρ) • ops.1)
    let γ : ℝ := 2 * Real.sqrt ((α : ℝ) * η) / (1 + (α : ℝ) * η)
    let Λ : ℝ := Real.log (1 / γ) + (ρ / γ) ^ 2
    ∀ f : Lp ℝ 2 J, (∫ z, f z ∂J) = 0 → ∀ n : ℕ,
      ‖(K ^ n) f‖ ^ 2 ≤ 3 * (1 - 1 / 1600 * ρ / Λ) ^ n * ‖f‖ ^ 2 := by
  intro μ J ops P K γ Λ f hf n
  have hγ0 : 0 < γ := by
    have := mul_pos hα hη
    positivity
  have hlog := one_le_log_inv hγ0 (gap_le_quarter hα.le hη.le
    ((mul_le_mul_of_nonneg_right (by exact_mod_cast hαβ) hη.le).trans hsmall))
  have hΛ : 1 ≤ Λ := hlog.trans (le_add_of_nonneg_right (sq_nonneg _))
  have hrate : 0 ≤ 1 - 1 / 1600 * ρ / Λ := by
    have h : 1 / 1600 * ρ / Λ ≤ 1 / 1600 * ρ := div_le_self (by positivity) hΛ
    linarith
  obtain ⟨_, -, _, _, _, _, _, _, -, -, -, -, -, -, -, -, -, decay⟩ :=
    LyapunovDecay.actual_lyapunov_decay hα hαβ hV hH hη hsmall ρ hρ hρ'
  exact norm_decay_of_one_step K _ (fun g => (∫ z, g z ∂J) = 0) hrate decay f hf n

end
end ProximalBPSLyapunovDecayTest

#print axioms ProximalBPSLyapunovDecayTest.iterated_l2_decay
