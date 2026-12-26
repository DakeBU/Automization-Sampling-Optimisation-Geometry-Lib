import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumBochner

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumBochner
open scoped ENNReal NNReal Topology Interval

set_option maxHeartbeats 2400000
set_option maxRecDepth 12000

#print axioms actual_affine_momentum_bochner

/-- The zero-time row preserves momentum, and any oriented interval gives the momentum increment. -/
example
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let ν := μy.prod (stdGaussian E)
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x - y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let q := μy.map normalize
      let νw := q.prod (stdGaussian E)
      let wbar := ∫ w, w ∂q
      let ℓ := fun w : E => inner ℝ a (w - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun w p : E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ p (d w)) 0)^2 * (inner ℝ a (d w) / ‖d w‖^2)
      let F := fun z : E × E => -ℓ z.1 + k z.1 z.2
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hv : MemLp v 2 νw, ∃ hF : MemLp F 2 νw,
          B 0 (hv.toLp v) = hv.toLp v ∧
          ∀ s t : ℝ≥0,
            IntervalIntegrable (fun u : ℝ => B u.toNNReal (hF.toLp F)) volume (s : ℝ) (t : ℝ) ∧
            B t (hv.toLp v) - B s (hv.toLp v) =
              ∫ u in (s : ℝ)..(t : ℝ), B u.toNNReal (hF.toLp F) := by
  intro physical y wRef a xRef μy ν normalize denormalize q νw wbar ℓ v g d k F A
  obtain ⟨hn, hd, coordinate⟩ := actual_affine_momentum_bochner hα hαβ hV hH hη hβη y wRef a
  refine ⟨hn, hd, ?_⟩
  intro U S B
  obtain ⟨hv, hF, h⟩ := coordinate
  change ∀ T : ℝ≥0, IntervalIntegrable (fun s : ℝ => B s.toNNReal (hF.toLp F)) volume 0 (T : ℝ) ∧
    B T (hv.toLp v) - hv.toLp v = ∫ s in (0 : ℝ)..(T : ℝ), B s.toNNReal (hF.toLp F) at h
  refine ⟨hv, hF, ?_, ?_⟩
  · exact sub_eq_zero.mp (by simpa using (h 0).2)
  · intro s t
    obtain ⟨is, es⟩ := h s
    obtain ⟨it, et⟩ := h t
    refine ⟨is.symm.trans it, ?_⟩
    rw [← intervalIntegral.integral_add_adjacent_intervals is.symm it,
      intervalIntegral.integral_symm (a := 0) (b := (s : ℝ)), ← es, ← et]
    abel
