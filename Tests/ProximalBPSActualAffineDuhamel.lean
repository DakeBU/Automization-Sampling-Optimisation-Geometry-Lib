import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel
open scoped ENNReal NNReal Topology Interval

set_option maxHeartbeats 2400000
set_option maxRecDepth 12000

#print axioms actual_affine_duhamel

/-- Check the initial position at zero and the positive cosine forcing at a quarter turn. -/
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
      let ℓ := fun z : E × E => inner ℝ a (z.1 - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun z : E × E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ z.2 (d z.1)) 0)^2 * (inner ℝ a (d z.1) / ‖d z.1‖^2)
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hℓ : MemLp ℓ 2 νw, ∃ hv : MemLp v 2 νw, ∃ hk : MemLp k 2 νw,
          let L := hℓ.toLp ℓ
          let M := hv.toLp v
          let K := hk.toLp k
          B 0 L = L ∧ B ⟨Real.pi/2, by positivity⟩ L =
            M + ∫ s in (0 : ℝ)..(Real.pi/2), Real.cos s • B s.toNNReal K := by
  intro physical y wRef a xRef μy ν normalize denormalize q νw wbar ℓ v g d k A
  obtain ⟨hn, hd, result⟩ := actual_affine_duhamel hα hαβ hV hH hη hβη y wRef a
  refine ⟨hn, hd, ?_⟩
  intro U S B
  obtain ⟨hℓ, hv, hk, result⟩ := result
  refine ⟨hℓ, hv, hk, ?_⟩
  intro L M K
  constructor
  · have atZero := (result.1 0).2
    change B 0 L = Real.cos 0 • L + Real.sin 0 • M +
      ∫ s in (0 : ℝ)..0, Real.sin (0-s) • B s.toNNReal K at atZero
    simpa only [Real.cos_zero, Real.sin_zero, one_smul, zero_smul, add_zero,
      intervalIntegral.integral_same] using atZero
  have quarter := (result.1 ⟨Real.pi/2, by positivity⟩).2
  change B ⟨Real.pi/2, by positivity⟩ L =
    Real.cos (Real.pi/2) • L + Real.sin (Real.pi/2) • M +
      ∫ s in (0 : ℝ)..(Real.pi/2), Real.sin (Real.pi/2 - s) • B s.toNNReal K at quarter
  simpa only [Real.cos_pi_div_two, Real.sin_pi_div_two, zero_smul, one_smul, zero_add,
    Real.sin_pi_div_two_sub] using quarter
