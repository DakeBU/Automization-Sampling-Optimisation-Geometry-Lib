import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal InnerProductSpace

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepEnergy

/-- The ordinary one-step energy balance (B.18) for the actual reflected transition.
The estimate controls the squared norm of the conditional-mean-zero component. -/
theorem actual_one_step_energy
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let Z := (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη
      ρ hρpos hρlt).2.choose_spec.choose
    let q := fun y : E => (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ := stdGaussian E
    let clocks := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
    ∃ (H : Kernel (E × E) E) (K : Kernel (E × E) (E × E))
      (A C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J),
      IsMarkovKernel H ∧ IsMarkovKernel K ∧ K.Invariant J ∧
      (∀ y x : E, H (y, x) = Measure.map
        (fun w : (E × E) × (ℕ → ℝ) => (Z y w.1.1 (x, w.1.2) tπ w.2).1)
        (((q y).prod γ).prod clocks)) ∧
      (∀ z : E × E, K z =
        (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
          ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
          (Measure.dirac ((2 : ℝ) • z.1 - z.2))) ∧
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (A (hf.toLp f) : E × E → ℝ) =ᵐ[J]
          fun z => ∫ u, f (u, z.2) ∂H (z.2, z.1)) ∧
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (C (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z) ∧
      let D := Q ∘L A ∘L Q
      ∀ f : Lp ℝ 2 J,
        ‖C f‖ ^ 2 - ‖f‖ ^ 2 = (1 - ρ) ^ 2 * ‖D (Q f)‖ ^ 2 - ‖Q f‖ ^ 2 ∧
        ‖C f‖ ^ 2 - ‖f‖ ^ 2 ≤ -(ρ * (2 - ρ)) * ‖Q f‖ ^ 2 ∧
        -(ρ * (2 - ρ)) * ‖Q f‖ ^ 2 ≤ -ρ * ‖Q f‖ ^ 2 := by
  classical
  intro Z q γ clocks tπ μ J projY Q
  have parent := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure J := parent.2.choose
  obtain ⟨_, _, _, _, _, _, _, H, hHk, _, hHlaw, _, _, _, K, hK, hKi, hKlaw,
    _, _, _, _, A, _, _, hA, _, _, U, _, _, _, _, C, _, hC, _, _, _, _, _,
    _, _, _, _, hblock, hmic, _⟩ := parent.2.choose_spec.choose_spec
  refine ⟨H, K, A, C, hHk, hK, hKi, hHlaw, hKlaw, fun f hf => (hA f hf).2,
    fun f hf => (hC f hf).2, ?_⟩
  intro D f
  have hp : IsSelfAdjoint projY ∧ projY ∘L projY = projY := by
    let m : MeasurableSpace (E × E) := MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)
    let _ : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    let : Fact (m ≤ Prod.instMeasurableSpace) := ⟨measurable_snd.comap_le⟩
    exact ⟨isSelfAdjoint_starProjection (lpMeas ℝ ℝ m 2 J),
      (lpMeas ℝ ℝ m 2 J).isIdempotentElem_starProjection⟩
  have hPP : projY (projY f) = projY f := congrArg (fun L : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J => L f) hp.2
  have hPQ : projY (Q f) = 0 := by simp [Q, hPP]
  have hQQ : Q (Q f) = Q f := by
    change Q f - projY (Q f) = Q f
    rw [hPQ, sub_zero]
  have hsplit : projY f + Q f = f := by
    change projY f + (f - projY f) = f
    abel
  have orth (v : Lp ℝ 2 J) (hv : projY v = 0) : ⟪projY f, v⟫_ℝ = 0 := by
    have hi := projY.adjoint_inner_left v f
    simpa only [hp.1.adjoint_eq, hv, inner_zero_right] using hi
  have pyth (u v : Lp ℝ 2 J) (h : ⟪u, v⟫_ℝ = 0) :
      ‖u + v‖ ^ 2 = ‖u‖ ^ 2 + ‖v‖ ^ 2 := by
    simpa only [pow_two] using norm_add_sq_eq_norm_sq_add_norm_sq_real h
  have hf : ‖f‖ ^ 2 = ‖projY f‖ ^ 2 + ‖Q f‖ ^ 2 := by
    exact (congrArg (fun v : Lp ℝ 2 J => ‖v‖ ^ 2) hsplit.symm).trans
      (pyth _ _ (orth (Q f) hPQ))
  obtain ⟨hclosed, hDq, hnorm, _⟩ := hmic (Q f) hPQ
  have hDmic : projY (D (Q f)) = 0 := by rw [hDq]; exact hclosed
  have hDQ : D (Q f) = D f := by
    change Q (A (Q (Q f))) = Q (A (Q f))
    rw [hQQ]
  have hact : C f = U (projY f + (1 - ρ) • D (Q f)) := by rw [hblock, hDQ]; rfl
  have hout : ‖C f‖ ^ 2 = ‖projY f‖ ^ 2 + (1 - ρ) ^ 2 * ‖D (Q f)‖ ^ 2 := by
    rw [hact, U.norm_map, pyth]
    · rw [norm_smul, Real.norm_eq_abs, abs_of_nonneg (sub_nonneg.mpr hρlt.le), mul_pow]
    · rw [real_inner_smul_right, orth _ hDmic, mul_zero]
  have he : ‖C f‖ ^ 2 - ‖f‖ ^ 2 = (1 - ρ) ^ 2 * ‖D (Q f)‖ ^ 2 - ‖Q f‖ ^ 2 := by
    rw [hf, hout]
    ring
  refine ⟨he, ?_, ?_⟩
  · rw [he]
    calc
      _ ≤ (1 - ρ) ^ 2 * ‖Q f‖ ^ 2 - ‖Q f‖ ^ 2 :=
        sub_le_sub_right (mul_le_mul_of_nonneg_left
          (pow_le_pow_left₀ (norm_nonneg _) hnorm 2) (sq_nonneg (1 - ρ))) _
      _ = _ := by ring
  · apply mul_le_mul_of_nonneg_right _ (sq_nonneg _)
    nlinarith [mul_nonneg hρpos.le (sub_nonneg.mpr hρlt.le)]

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepEnergy
