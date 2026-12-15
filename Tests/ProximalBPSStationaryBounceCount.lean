import AutoSamplingTheory.ExampleCases.ProximalBPS.StationaryBounceCount

open MeasureTheory ProbabilityTheory Module
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped ENNReal NNReal RealInnerProductSpace

#print axioms StationaryBounceCount.stationary_bounce_count

namespace ProximalBPSStationaryBounceCountTest
noncomputable section

set_option maxHeartbeats 800000 in
set_option maxRecDepth 12000 in
/-- If `2π β η √d ≤ 1`, the process started at equilibrium makes on average at most one bounce up
to time `π`. For fixed `y` and `x` the count is a measurable function of the random input, so the
inner integral is an expectation. -/
theorem at_most_one_bounce
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (hd : 2 * Real.pi * β * η * Real.sqrt (finrank ℝ E) ≤ 1) :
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
    let eventTime : E → E → (E × E) → (ℕ → ℝ≥0) → ℕ → WithTop ℝ≥0 :=
      fun y xRef z₀ e n => (record y xRef z₀ e n).elim
        (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤)
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ : Measure E := stdGaussian E
    let M : E → Measure ((E × E) × (ℕ → ℝ)) := fun y => ((q y).prod γ).prod P
    let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let π : Measure (E × E) := Measure.map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    let count : E → E → (E × E) → (ℕ → ℝ) → ℕ∞ := fun y xRef z₀ sample =>
      {n : ℕ | eventTime y xRef z₀ (ε sample) (n + 1) ≤ (tπ : WithTop ℝ≥0)}.encard
    ∫⁻ z, ∫⁻ w, (count z.2 w.1.1 (z.1, w.1.2) w.2 : ℝ≥0∞) ∂M z.2 ∂π ≤ 1 ∧
      ∀ y : E, ∀ x : E, AEMeasurable
        (fun w => (count y w.1.1 (x, w.1.2) w.2 : ℝ≥0∞)) (M y) := by
  intro P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ π count
  have h := StationaryBounceCount.stationary_bounce_count hα hαβ hV hH hη hβη
  refine ⟨h.2.2.2.trans ?_, fun y x => ?_⟩
  · rw [ENNReal.ofReal_le_one]
    exact hd
  · exact (h.2.2.1.comp (g := fun a : ((E × E) × (E × E)) × (ℕ → ℝ) =>
      (count a.1.1.1 a.1.1.2 a.1.2 a.2 : ℝ≥0∞))
      (((measurable_const.prodMk measurable_fst.fst).prodMk
        (measurable_const.prodMk measurable_fst.snd)).prodMk measurable_snd)).aemeasurable

end
end ProximalBPSStationaryBounceCountTest
