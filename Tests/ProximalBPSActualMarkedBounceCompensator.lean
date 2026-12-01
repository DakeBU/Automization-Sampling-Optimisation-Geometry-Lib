import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMarkedBounceCompensator

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMarkedBounceCompensator
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 4500000
set_option maxRecDepth 16000

#print axioms actual_marked_bounce_compensator

/-- A unit mark counts every live successor through T. -/
example
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let ε : (ℕ → ℝ) → ℕ → ℝ≥0 := fun sample k => Real.toNNReal (sample k)
    let c : E → E → E := fun y xRef => y - η • gradient V xRef
    let Φ : E → E → ℝ → (E × E) → (E × E) := fun y xRef t z =>
      (c y xRef + Real.cos t • (z.1 - c y xRef) +
          (Real.sqrt η * Real.sin t) • z.2,
       (-Real.sin t / Real.sqrt η) • (z.1 - c y xRef) + Real.cos t • z.2)
    let S : E → (E × E) → (E × E) := fun xRef z =>
      (z.1, z.2 - (2 * inner ℝ z.2 (gradient V z.1 - gradient V xRef) /
        ‖gradient V z.1 - gradient V xRef‖ ^ 2) • (gradient V z.1 - gradient V xRef))
    let rate : E → (E × E) → ℝ := fun xRef z =>
      Real.sqrt η * max 0 (inner ℝ z.2 (gradient V z.1 - gradient V xRef))
    let Λ : E → E → (E × E) → ℝ≥0 → ℝ := fun y xRef z t =>
      ∫ s in (0 : ℝ)..(t : ℝ), rate xRef (Φ y xRef s z)
    let τ : E → E → (E × E) → ℝ≥0 → WithTop ℝ≥0 := fun y xRef z e =>
      MeasureTheory.hittingAfter
        (fun t : ℝ≥0 => fun a : (E × E) × (E × E) × ℝ≥0 =>
          Λ a.1.1 a.1.2 a.2.1 t - (a.2.2 : ℝ))
        (Set.Ici (0 : ℝ)) 0 ((y, xRef), z, e)
    let next : E → E → ℝ≥0 → ((ℝ≥0 × (E × E)) ⊕ Unit) →
        ((ℝ≥0 × (E × E)) ⊕ Unit) := fun y xRef e r =>
      match r with
      | Sum.inr _ => Sum.inr ()
      | Sum.inl a =>
        if τ y xRef a.2 e = ⊤ then Sum.inr () else
          Sum.inl (a.1 + (τ y xRef a.2 e).untopD 0,
            S xRef (Φ y xRef (((τ y xRef a.2 e).untopD 0 : ℝ≥0) : ℝ) a.2))
    let record : E → E → (E × E) → (ℕ → ℝ≥0) → ℕ →
        ((ℝ≥0 × (E × E)) ⊕ Unit) := fun y xRef z₀ e n =>
      Nat.rec (Sum.inl (0, z₀)) (fun k r => next y xRef (e k) r) n
    let Z := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose
    ∀ y xRef : E, ∀ z₀ : E × E, ∀ T : ℝ≥0,
      let recAt := fun w j => record y xRef z₀ (ε w) j
      let time := fun q : (ℝ≥0 × (E × E)) ⊕ Unit => q.elim (fun a => (a.1 : ℝ)) (fun _ => 0)
      let live := fun q : (ℝ≥0 × (E × E)) ⊕ Unit => q.elim (fun _ => true) (fun _ => false)
      (∫⁻ w, ∑' j : ℕ,
        if live (recAt w (j+1)) = true ∧ time (recAt w (j+1)) ≤ (T : ℝ) then (1 : ℝ≥0∞) else 0 ∂P) =
        ∫⁻ w, ∫⁻ s in Set.Ioc (0 : ℝ) (T : ℝ),
          ENNReal.ofReal (rate xRef (Z y xRef z₀ s.toNNReal w)) ∂volume ∂P := by
  intro P ε c Φ S rate Λ τ next record Z y r z₀ T recAt time live
  have h := (actual_marked_bounce_compensator hα hαβ hV hH hη hβη y r z₀ T
    (fun _ => 1) measurable_const).2.2
  change (∫⁻ w, ∑' j : ℕ, if live (recAt w (j+1)) = true ∧
      time (recAt w (j+1)) ≤ (T : ℝ) then (1 : ℝ≥0∞) else 0 ∂P) =
    ∫⁻ w, ∫⁻ s in Set.Ioc (0 : ℝ) (T : ℝ),
      1 * ENNReal.ofReal (rate r (Z y r z₀ s.toNNReal w)) ∂volume ∂P at h
  simpa only [one_mul] using h

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMarkedBounceCompensator
