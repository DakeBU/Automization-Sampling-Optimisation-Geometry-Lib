import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumEvolution

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumEvolution
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 1800000
set_option maxRecDepth 10000

#print axioms actual_affine_momentum_evolution

/-- A nonzero directional mark at the first bounce prevents dropping the bounce at its own horizon. -/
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
    let eventTime : E → E → (E × E) → (ℕ → ℝ≥0) → ℕ → WithTop ℝ≥0 :=
      fun y xRef z₀ e n => (record y xRef z₀ e n).elim
        (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤)
    let Z := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose
    ∀ y wRef : E, ∀ z₀ : E × E,
      let xRef := y + Real.sqrt η • wRef
      let recAt := fun sample j => record y xRef z₀ (ε sample) j
      let read := fun r : (ℝ≥0 × (E × E)) ⊕ Unit => r.elim id (fun _ => (0,0))
      let live := fun r : (ℝ≥0 × (E × E)) ⊕ Unit => r.elim (fun _ => true) (fun _ => false)
      let mark := fun sample j =>
        let before := read (recAt sample j)
        let after := read (recAt sample (j+1))
        if live (recAt sample (j+1)) = true then
          after.2.2 - (Φ y xRef ((after.1 : ℝ) - before.1) before.2).2
        else 0
      ∀ᵐ sample ∂P, ∀ (u : ℝ≥0) (q : E × E),
        recAt sample 1 = Sum.inl (u,q) →
        (u : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) 2 →
        ∀ a : E, inner ℝ a (mark sample 0) ≠ 0 →
          let phase := fun t : ℝ => Z y xRef z₀ t.toNNReal sample
          let acc := fun t : ℝ => inner ℝ a (-(Real.sqrt η)⁻¹ • ((phase t).1 - c y xRef))
          inner ℝ a (phase u).2 - inner ℝ a z₀.2 ≠ ∫ t in (0 : ℝ)..(u : ℝ), acc t := by
  intro P ε c Φ S rate Λ τ next record eventTime Z y wRef z₀ xRef recAt read live mark
  have he := (actual_affine_momentum_evolution hα hαβ hV hH hη hβη y wRef z₀).2
  have hc := ActualPhysicalTimeCover.actual_fixed_reference_physical_time_cover
    hα hαβ hV hH hη hβη y xRef z₀
  filter_upwards [he,hc] with w hw hcover
  intro u q h₁ hlater a hmark phase acc
  obtain ⟨n,b,z,hr,hle,hnext,hom⟩ := hw u
  change recAt w n = Sum.inl (b,z) at hr
  have hn : n = 1 := (hcover.1 u).unique
    (show eventTime y xRef z₀ (ε w) n ≤ (u : WithTop ℝ≥0) ∧ _ from ⟨by
      change (recAt w n).elim _ _ ≤ _
      simpa only [hr,Sum.elim_inl,WithTop.coe_le_coe] using hle, hnext⟩)
    (show eventTime y xRef z₀ (ε w) 1 ≤ (u : WithTop ℝ≥0) ∧ _ from ⟨by
      change (recAt w 1).elim _ _ ≤ _
      simp only [h₁,Sum.elim_inl,le_refl], hlater⟩)
  subst n
  have h := (hom a).2
  simp only [Finset.sum_range_one] at h
  intro hdrop
  have hm := h.symm.trans hdrop
  change (∫ t in (0 : ℝ)..(u : ℝ), acc t) + inner ℝ a (mark w 0) = _ at hm
  exact hmark (add_left_cancel (hm.trans (add_zero _).symm))

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumEvolution
