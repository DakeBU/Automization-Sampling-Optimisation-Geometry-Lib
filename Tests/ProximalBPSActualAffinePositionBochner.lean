import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionBochner

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionBochner
open scoped ENNReal NNReal Topology Interval

set_option maxHeartbeats 2400000
set_option maxRecDepth 12000

#print axioms actual_affine_position_bochner

private theorem signed_increment {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H]
    (f : ℝ → H) (g : ℝ≥0 → H) (c : H)
    (h : ∀ t : ℝ≥0, IntervalIntegrable f volume 0 (t : ℝ) ∧
      g t - c = ∫ u in (0 : ℝ)..(t : ℝ), f u) (s t : ℝ≥0) :
    IntervalIntegrable f volume (s : ℝ) (t : ℝ) ∧
      g t - g s = ∫ u in (s : ℝ)..(t : ℝ), f u := by
  obtain ⟨is,es⟩ := h s
  obtain ⟨it,et⟩ := h t
  refine ⟨is.symm.trans it,?_⟩
  rw [← intervalIntegral.integral_add_adjacent_intervals is.symm it,
    intervalIntegral.integral_symm (a := 0) (b := (s : ℝ)), ← es, ← et]
  abel

/-- In the normalized conditional phase space the identity gives the genuine
signed Bochner increment between any two observation times. -/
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
      let wbar := ∫ w, w ∂(μy.map (fun x => (Real.sqrt η)⁻¹ • (x - y)))
      let ℓ := fun z : E × E => inner ℝ a ((Real.sqrt η)⁻¹ • (z.1 - y) - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let νw := (μy.map normalize).prod (stdGaussian E)
      let ℓw := fun z : E × E => inner ℝ a (z.1 - wbar)
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hℓw : MemLp ℓw 2 νw, ∃ hvw : MemLp v 2 νw,
          ∀ s t : ℝ≥0,
            IntervalIntegrable (fun u : ℝ => B u.toNNReal (hvw.toLp v)) volume (s : ℝ) (t : ℝ) ∧
            B t (hℓw.toLp ℓw) - B s (hℓw.toLp ℓw) =
              ∫ u in (s : ℝ)..(t : ℝ), B u.toNNReal (hvw.toLp v) := by
  intro physical y wRef a xRef μy ν wbar ℓ v A normalize denormalize νw ℓw
  obtain ⟨_,_,hn,hd,h⟩ := actual_affine_position_bochner hα hαβ hV hH hη hβη y wRef a
  refine ⟨hn,hd,?_⟩
  intro U S B
  obtain ⟨hℓw,hvw,_,_,_,_,he⟩ := h
  refine ⟨hℓw,hvw,?_⟩
  exact signed_increment (fun u : ℝ => B u.toNNReal (hvw.toLp v))
    (fun t : ℝ≥0 => B t (hℓw.toLp ℓw)) (hℓw.toLp ℓw) (fun t => (he t).2.2)
