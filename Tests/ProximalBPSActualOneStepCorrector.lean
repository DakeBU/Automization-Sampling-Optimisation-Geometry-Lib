import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepCorrector

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal RealInnerProductSpace
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepCorrector

set_option maxHeartbeats 8000000 in
/-- The actual step changes the corrector by exactly the negative squared
input norm on the centered macroscopic subspace. The residual vanishes for
every such input, without assuming that the input itself vanishes. -/
example {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η ρ : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2))
      (μ.prod (stdGaussian E))
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    ∃ (K : Kernel (E × E) (E × E)) (C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J)
        (energy : Lp ℝ 2 J → ℝ),
      K.Invariant J ∧
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (C (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z) ∧
      (∀ f : Lp ℝ 2 J, (∫ z, f z ∂J) = 0 → P f = f →
        energy (C f) - energy f = -‖f‖ ^ 2) := by
  classical
  intro μ J P
  obtain ⟨_, _hJ, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _,
    K, _, hInvK, _, _, _, _, _, A, _, _, _, _, _, _, _, _, _, _,
    C, _, hKernel, _, _, _, e, _, oneY, _, A0, Γ0, _, _, _, Inv,
    _, _, W, _, _, R0, hR0, hChange⟩ :=
    actual_one_step_corrector hα hαβ hV hH hη hβη ρ hρpos hρlt
  let L := Lp ℝ 2 J
  let mY : MeasurableSpace (E × E) :=
    MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)
  let _ : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  let _ : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  let HP := lpMeas ℝ ℝ mY 2 J
  let HP0 := (innerSL ℝ (e oneY)).ker
  let _ : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  let _ : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  let _ : CompleteSpace HP0 := (innerSL ℝ (e oneY)).isClosed_ker.completeSpace_coe
  let Hperp := P.ker
  let _ : NormedAddCommGroup Hperp := Hperp.normedAddCommGroup
  let _ : InnerProductSpace ℝ Hperp := Hperp.innerProductSpace
  let _ : CompleteSpace Hperp := P.isClosed_ker.completeSpace_coe
  change HP0 →L[ℝ] Hperp at W
  change L →L[ℝ] Hperp at R0
  let Wstar : Hperp →L[ℝ] HP0 := W.adjoint
  let ι : HP0 →ₗᵢ[ℝ] L := HP.subtypeₗᵢ.comp HP0.subtypeₗᵢ
  let j := ι.toContinuousLinearMap
  let corrector (u v : HP0) : ℝ :=
    (‖u‖ ^ 2 - ‖v‖ ^ 2) / 2 - inner ℝ (A0 (Inv u)) v
  let energy (f : L) : ℝ := corrector (j.adjoint (P f)) (Wstar (R0 f))
  refine ⟨K, C, energy, hInvK, fun f hf => (hKernel f hf).2, ?_⟩
  intro f hf hPf
  obtain ⟨fP, gP, kP, hfP, _, hkP, hStep⟩ := hChange f hf
  change j fP = P f at hfP
  change j kP = P (C f) at hkP
  have hj (u : HP0) : j.adjoint (j u) = u := DFunLike.congr_fun ι.adjoint_comp_self u
  have hRf : R0 f = 0 := by
    apply Subtype.ext
    change (R0 f : L) = 0
    rw [hR0]
    change f - P f = 0
    rw [hPf, sub_self]
  have hn : ‖fP‖ = ‖f‖ := (ι.norm_map fP).symm.trans (congrArg norm (hfP.trans hPf))
  let Q : L →L[ℝ] L := 1 - P
  let D := Q ∘L A ∘L Q
  let rρ : HP0 := Wstar (ρ • R0 f + (1 - ρ) • (R0 f + R0 (D (R0 f))))
  have hVzero : Wstar (R0 f) = 0 :=
    (congrArg (fun x : Hperp => Wstar x) hRf).trans Wstar.map_zero
  have hrzero : rρ = 0 := by
    dsimp only [rρ]
    rw [hRf]
    simp only [Submodule.coe_zero, map_zero, smul_zero, zero_add]
  change corrector kP (Wstar (R0 (C f))) - corrector fP (Wstar (R0 f)) =
    -‖fP‖ ^ 2 + ‖Wstar (R0 f)‖ ^ 2 + inner ℝ gP (Inv rρ) + ‖rρ‖ ^ 2 / 2 at hStep
  rw [hVzero, hrzero, map_zero] at hStep
  have hZeroInner : inner ℝ gP (0 : HP0) = 0 := inner_zero_right (𝕜 := ℝ) gP
  have hZeroNorm : ‖(0 : HP0)‖ = 0 := norm_zero
  simp only [hZeroInner, hZeroNorm, zero_pow (by decide : (2 : ℕ) ≠ 0), zero_div, add_zero] at hStep
  dsimp only [energy]
  rw [← hfP, ← hkP, hj, hj, hVzero]
  exact hStep.trans (congrArg (fun x : ℝ => -x ^ 2) hn)

#print axioms actual_one_step_corrector
