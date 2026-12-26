import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualL2StrongContinuity
import Mathlib.MeasureTheory.Integral.IntervalIntegral.FundThmCalculus

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionEvolution
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 1800000
set_option maxRecDepth 10000

/-- At any finite time the normalized affine position increment is the integral of
its physical momentum on the same clock-driven trajectory, including across bounces. -/
theorem actual_affine_position_evolution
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
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let wbar := ∫ w, w ∂(μy.map (fun x => (Real.sqrt η)⁻¹ • (x - y)))
      ∀ᵐ sample ∂P, ∀ T : ℝ≥0,
        ∃ n : ℕ, ∃ u : ℝ≥0, ∃ z : E × E,
          record y xRef z₀ (ε sample) n = Sum.inl (u, z) ∧ u ≤ T ∧
          (T : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1) ∧
          ∀ a : E,
            let phase := fun t : ℝ => Z y xRef z₀ t.toNNReal sample
            let pos := fun x : E => inner ℝ a ((Real.sqrt η)⁻¹ • (x - y) - wbar)
            IntervalIntegrable (fun t => inner ℝ a (phase t).2) volume 0 (T : ℝ) ∧
            pos (phase T).1 - pos z₀.1 = ∫ t in (0 : ℝ)..(T : ℝ), inner ℝ a (phase t).2 := by
  classical
  intro P ε c Φ S rate Λ τ next record eventTime Z y wRef z₀ xRef μy wbar
  have hproc := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose_spec.2.1
  have harc (sample : ℕ → ℝ) (t : ℝ≥0) (n : ℕ) (u : ℝ≥0) (z : E × E)
      (hr : record y xRef z₀ (ε sample) n = Sum.inl (u,z))
      (hut : u ≤ t) (ht : (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n+1)) :
      Z y xRef z₀ t sample = Φ y xRef ((t-u : ℝ≥0) : ℝ) z := by
    apply hproc y xRef z₀ sample t n (u,z) _ hr
    constructor
    · change eventTime y xRef z₀ (ε sample) n ≤ (t : WithTop ℝ≥0)
      simp only [eventTime, hr, Sum.elim_inl, WithTop.coe_le_coe]
      exact hut
    · exact ht
  obtain ⟨_, _, hzero, _, _, hderiv, _⟩ :=
    ActualHarmonicFlow.actual_harmonic_flow_laws hα hαβ hV hH hη hβη
  have hcover := ActualPhysicalTimeCover.actual_fixed_reference_physical_time_cover
    hα hαβ hV hH hη hβη y xRef z₀
  filter_upwards [hcover] with sample hs
  intro T
  obtain ⟨n, hn, _⟩ := hs.1 T
  obtain ⟨⟨u,z⟩, ⟨hr,hu,_⟩, _⟩ := hs.2 T n hn.1 hn.2
  refine ⟨n,u,z,hr,hu,hn.2,?_⟩
  intro a phase pos
  let v := fun t : ℝ => inner ℝ a (phase t).2
  have flight (j : ℕ) (b t : ℝ≥0) (q : E × E)
      (hb : record y xRef z₀ (ε sample) j = Sum.inl (b,q))
      (hbt : b ≤ t) (hnext : (t : WithTop ℝ≥0) ≤ eventTime y xRef z₀ (ε sample) (j+1)) :
      IntervalIntegrable v volume (b : ℝ) (t : ℝ) ∧
      pos (Φ y xRef ((t : ℝ) - b) q).1 - pos q.1 = ∫ s in (b : ℝ)..(t : ℝ), v s := by
    let f := fun s : ℝ => Φ y xRef (s-b) q
    let vf := fun s : ℝ => inner ℝ a (f s).2
    have hd (s : ℝ) : HasDerivAt (fun r => pos (f r).1) (vf s) s := by
      have hx : HasDerivAt (fun r => (f r).1) (Real.sqrt η • (f s).2) s :=
        HasDerivAt.comp_sub_const s (b : ℝ) (hderiv y xRef (s-b) q).1
      have hw := ((hx.sub_const y).const_smul (Real.sqrt η)⁻¹).sub_const wbar
      have hh := (innerSL ℝ a).hasFDerivAt.comp_hasDerivAt s hw
      convert hh using 1 <;> first
        | rfl
        | simp [vf, smul_smul, (Real.sqrt_pos.mpr hη).ne']
    have hc : Continuous vf := by dsimp [vf, f, Φ]; fun_prop
    have hi := hc.intervalIntegrable (b : ℝ) (t : ℝ) (μ := volume)
    have hae : vf =ᵐ[volume.restrict (Set.uIoc (b : ℝ) (t : ℝ))] v := by
      filter_upwards [ae_restrict_mem measurableSet_uIoc,
        (Set.countable_singleton (t : ℝ)).ae_notMem (volume.restrict (Set.uIoc (b : ℝ) (t : ℝ)))] with s hst hne
      rw [Set.uIoc_of_le (show (b : ℝ) ≤ (t : ℝ) from hbt)] at hst
      have hs0 : 0 ≤ s := b.coe_nonneg.trans hst.1.le
      have hco := Real.coe_toNNReal s hs0
      have hbs : b ≤ s.toNNReal := by exact_mod_cast (hst.1.le.trans_eq hco.symm)
      have hst' : s.toNNReal < t := by
        exact_mod_cast (hco.trans_lt (lt_of_le_of_ne hst.2 hne))
      have hpath := harc sample s.toNNReal j b q hb hbs ((WithTop.coe_lt_coe.mpr hst').trans_le hnext)
      rw [NNReal.coe_sub hbs, hco] at hpath
      exact congrArg (fun z : E × E => inner ℝ a z.2) hpath.symm
    refine ⟨hi.congr_ae hae, ?_⟩
    rw [← intervalIntegral.integral_congr_ae_restrict hae,
      intervalIntegral.integral_eq_sub_of_hasDerivAt (fun s _ => hd s) hi]
    simp only [f, sub_self]
    rw [show Φ y xRef 0 q = q from hzero y xRef q]
  have completed (j : ℕ) : ∀ b : ℝ≥0, ∀ q : E × E,
      record y xRef z₀ (ε sample) j = Sum.inl (b,q) →
      IntervalIntegrable v volume 0 (b : ℝ) ∧
      pos q.1 - pos z₀.1 = ∫ s in (0 : ℝ)..(b : ℝ), v s := by
    induction j with
    | zero =>
      intro b q hb
      change Sum.inl (0,z₀) = (Sum.inl (b,q) : (ℝ≥0 × (E × E)) ⊕ Unit) at hb
      cases hb
      simp
    | succ j ih =>
      intro b q hb
      have hrnext := hb
      cases hprev : record y xRef z₀ (ε sample) j with
      | inr dead =>
        change next y xRef _ (record y xRef z₀ (ε sample) j) = _ at hb
        simp [hprev,next] at hb
      | inl prev =>
        obtain ⟨b₀,q₀⟩ := prev
        obtain ⟨ip,ep⟩ := ih b₀ q₀ hprev
        change next y xRef _ (record y xRef z₀ (ε sample) j) = _ at hb
        rw [hprev] at hb
        dsimp only [next] at hb
        split at hb
        · contradiction
        · have he := Sum.inl.inj hb
          have he' := congrArg Prod.fst he
          have hp := congrArg (fun q : ℝ≥0 × (E × E) => q.2.1) he
          dsimp only at he' hp
          let wait := (τ y xRef q₀ (ε sample j)).untopD 0
          change b₀ + wait = b at he'
          change (Φ y xRef (wait : ℝ) q₀).1 = q.1 at hp
          have hb₀ : b₀ ≤ b := he' ▸ le_add_of_nonneg_right (show 0 ≤ wait from bot_le)
          have ht : (b : WithTop ℝ≥0) ≤ eventTime y xRef z₀ (ε sample) (j+1) := by
            change _ ≤ (record y xRef z₀ (ε sample) (j+1)).elim _ _
            rw [hrnext]
            exact le_rfl
          obtain ⟨iflight,eflight⟩ := flight j b₀ b q₀ hprev hb₀ ht
          have hdelta : (b : ℝ) - b₀ = (wait : ℝ) := by rw [← he', NNReal.coe_add]; ring
          rw [hdelta, hp] at eflight
          refine ⟨ip.trans iflight, ?_⟩
          rw [← intervalIntegral.integral_add_adjacent_intervals ip iflight, ← ep, ← eflight]
          ring
  obtain ⟨ip,ep⟩ := completed n u z hr
  obtain ⟨iflight,eflight⟩ := flight n u T z hr hu hn.2.le
  have hend := harc sample T n u z hr hu hn.2
  rw [NNReal.coe_sub hu] at hend
  change IntervalIntegrable v volume 0 (T : ℝ) ∧
    pos (Z y xRef z₀ (T : ℝ).toNNReal sample).1 - pos z₀.1 =
      ∫ s in (0 : ℝ)..(T : ℝ), v s
  refine ⟨ip.trans iflight, ?_⟩
  rw [Real.toNNReal_coe, hend, ← intervalIntegral.integral_add_adjacent_intervals ip iflight,
    ← ep, ← eflight]
  ring

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionEvolution
