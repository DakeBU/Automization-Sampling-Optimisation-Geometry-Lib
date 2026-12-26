import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualL2StrongContinuity
import Mathlib.MeasureTheory.Integral.IntervalIntegral.FundThmCalculus

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumEvolution
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 1800000
set_option maxRecDepth 10000

/-- Along the actual physical process, directional momentum accumulates the
harmonic acceleration and every signed pre-to-post bounce mark through the horizon. -/
theorem actual_affine_momentum_evolution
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
      (∀ j : ℕ, Measurable (fun sample => mark sample j)) ∧
      ∀ᵐ sample ∂P, ∀ T : ℝ≥0,
        ∃ n : ℕ, ∃ u : ℝ≥0, ∃ z : E × E,
          recAt sample n = Sum.inl (u, z) ∧ u ≤ T ∧
          (T : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1) ∧
          ∀ a : E,
            let phase := fun t : ℝ => Z y xRef z₀ t.toNNReal sample
            let acc := fun t : ℝ => inner ℝ a (-(Real.sqrt η)⁻¹ • ((phase t).1 - c y xRef))
            IntervalIntegrable acc volume 0 (T : ℝ) ∧
            inner ℝ a (phase T).2 - inner ℝ a z₀.2 =
              (∫ t in (0 : ℝ)..(T : ℝ), acc t) +
                ∑ j ∈ Finset.range n, inner ℝ a (mark sample j) := by
  classical
  intro P ε c Φ S rate Λ τ next record eventTime Z y wRef z₀ xRef recAt read live mark
  have hproc := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose_spec.2.1
  have harc (sample : ℕ → ℝ) (t : ℝ≥0) (j : ℕ) (b : ℝ≥0) (q : E × E)
      (hr : recAt sample j = Sum.inl (b,q)) (hbt : b ≤ t)
      (ht : (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (j+1)) :
      Z y xRef z₀ t sample = Φ y xRef ((t-b : ℝ≥0) : ℝ) q := by
    apply hproc y xRef z₀ sample t j (b,q) _ hr
    refine ⟨?_,ht⟩
    change (recAt sample j).elim (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤) ≤ _
    simpa only [hr, Sum.elim_inl, WithTop.coe_le_coe] using hbt
  obtain ⟨_, hΦM, hzero, _, _, hderiv, _⟩ :=
    ActualHarmonicFlow.actual_harmonic_flow_laws hα hαβ hV hH hη hβη
  have hfinite := ActualFiniteJumpRecursion.actual_fixed_reference_finite_jump_recursion
    hα hαβ hV hH hη hβη
  have hrec (j : ℕ) : Measurable (fun sample => recAt sample j) :=
    (hfinite.2.2.2.1 j).comp
      (show Measurable (fun sample : ℕ → ℝ => ((y,xRef),z₀,ε sample)) by dsimp [ε]; fun_prop)
  have hread : Measurable read := measurable_id.sumElim measurable_const
  have hlive : Measurable live := measurable_const.sumElim measurable_const
  constructor
  · intro j
    have hp := hread.comp (hrec j)
    have hq := hread.comp (hrec (j+1))
    have hf : Measurable (fun w => Φ y xRef
        (((read (recAt w (j+1))).1 : ℝ) - (read (recAt w j)).1) (read (recAt w j)).2) := by
      exact hΦM.comp ((measurable_const (a := (y,xRef))).prodMk
        ((hq.fst.coe_nnreal_real.sub hp.fst.coe_nnreal_real).prodMk hp.snd))
    exact (hq.snd.snd.sub hf.snd).ite
      ((hlive.comp (hrec (j+1))) (measurableSet_singleton true)) measurable_const
  have hacc (x : E) :
      -(Real.sqrt η)⁻¹ • (x-y) - Real.sqrt η • gradient V xRef =
        -(Real.sqrt η)⁻¹ • (x - c y xRef) := by
    have hd : x - c y xRef = (x-y) + η • gradient V xRef := by dsimp [c]; abel
    have hcoef : -(Real.sqrt η)⁻¹ * η = -Real.sqrt η := by
      field_simp [(Real.sqrt_pos.mpr hη).ne']
      nlinarith [Real.sq_sqrt hη.le]
    rw [hd, smul_add, smul_smul, hcoef, neg_smul, neg_smul, sub_eq_add_neg]
  filter_upwards [ActualPhysicalTimeCover.actual_fixed_reference_physical_time_cover
    hα hαβ hV hH hη hβη y xRef z₀] with sample hs
  intro T
  obtain ⟨n,hn,_⟩ := hs.1 T
  obtain ⟨⟨u,z⟩,⟨hr,hu,_⟩,_⟩ := hs.2 T n hn.1 hn.2
  refine ⟨n,u,z,hr,hu,hn.2,?_⟩
  intro a phase acc
  let mom := fun q : E × E => inner ℝ a q.2
  let drift := fun q : E × E => inner ℝ a (-(Real.sqrt η)⁻¹ • (q.1 - c y xRef))
  have flight (j : ℕ) (b t : ℝ≥0) (q : E × E) (hb : recAt sample j = Sum.inl (b,q))
      (hbt : b ≤ t) (hnext : (t : WithTop ℝ≥0) ≤ eventTime y xRef z₀ (ε sample) (j+1)) :
      IntervalIntegrable acc volume (b : ℝ) (t : ℝ) ∧
      mom (Φ y xRef ((t : ℝ)-b) q) - mom q = ∫ s in (b : ℝ)..(t : ℝ), acc s := by
    let f := fun s : ℝ => Φ y xRef (s-b) q
    have hd (s : ℝ) : HasDerivAt (fun r => mom (f r)) (drift (f s)) s := by
      have hp := HasDerivAt.comp_sub_const s (b : ℝ) (hderiv y xRef (s-b) q).2
      have he := (innerSL ℝ a).hasFDerivAt.comp_hasDerivAt s hp
      convert he using 1 <;> first
        | rfl
        | exact congrArg (fun v : E => inner ℝ a v) (hacc (f s).1).symm
    have hc : Continuous (fun s => drift (f s)) := by dsimp [drift,f,Φ]; fun_prop
    have hi := hc.intervalIntegrable (b : ℝ) (t : ℝ) (μ := volume)
    have hae : (fun s => drift (f s)) =ᵐ[volume.restrict (Set.uIoc (b : ℝ) (t : ℝ))] acc := by
      filter_upwards [ae_restrict_mem measurableSet_uIoc,
        (Set.countable_singleton (t : ℝ)).ae_notMem (volume.restrict (Set.uIoc (b : ℝ) (t : ℝ)))] with s hst hne
      rw [Set.uIoc_of_le (show (b : ℝ) ≤ (t : ℝ) from hbt)] at hst
      have hco := Real.coe_toNNReal s (b.coe_nonneg.trans hst.1.le)
      have hbs : b ≤ s.toNNReal := by exact_mod_cast (hst.1.le.trans_eq hco.symm)
      have hst' : s.toNNReal < t := by exact_mod_cast (hco.trans_lt (lt_of_le_of_ne hst.2 hne))
      have ha := harc sample s.toNNReal j b q hb hbs ((WithTop.coe_lt_coe.mpr hst').trans_le hnext)
      rw [NNReal.coe_sub hbs,hco] at ha
      exact congrArg drift ha.symm
    refine ⟨hi.congr_ae hae,?_⟩
    rw [← intervalIntegral.integral_congr_ae_restrict hae,
      intervalIntegral.integral_eq_sub_of_hasDerivAt (fun t _ => hd t) hi]
    simp only [f,sub_self]
    rw [show Φ y xRef 0 q = q from hzero y xRef q]
  have completed (j : ℕ) : ∀ b : ℝ≥0, ∀ q : E × E, recAt sample j = Sum.inl (b,q) →
      IntervalIntegrable acc volume 0 (b : ℝ) ∧
      mom q - mom z₀ = (∫ s in (0 : ℝ)..(b : ℝ), acc s) +
        ∑ k ∈ Finset.range j, inner ℝ a (mark sample k) := by
    induction j with
    | zero =>
      intro b q hb
      change Sum.inl (0,z₀) = (Sum.inl (b,q) : (ℝ≥0 × (E × E)) ⊕ Unit) at hb
      cases hb
      simp
    | succ j ih =>
      intro b q hb
      cases hprev : recAt sample j with
      | inr dead =>
        change next y xRef _ (recAt sample j) = _ at hb
        simp [hprev,next] at hb
      | inl prev =>
        obtain ⟨b₀,q₀⟩ := prev
        obtain ⟨ip,ep⟩ := ih b₀ q₀ hprev
        have hb' := hb
        change next y xRef _ (recAt sample j) = _ at hb'
        rw [hprev] at hb'
        dsimp only [next] at hb'
        split at hb'
        · contradiction
        · have hb₀ : b₀ ≤ b := by
            have he := congrArg Prod.fst (Sum.inl.inj hb')
            change b₀ + _ = b at he
            exact he ▸ le_add_of_nonneg_right bot_le
          have ht : (b : WithTop ℝ≥0) ≤ eventTime y xRef z₀ (ε sample) (j+1) := by
            change _ ≤ (recAt sample (j+1)).elim _ _
            rw [hb]
            exact le_rfl
          obtain ⟨iflight,eflight⟩ := flight j b₀ b q₀ hprev hb₀ ht
          have hj : inner ℝ a (mark sample j) =
              mom q - mom (Φ y xRef ((b : ℝ)-b₀) q₀) := by
            simp [mark,hprev,hb,read,live,mom,inner_sub_right]
          refine ⟨ip.trans iflight,?_⟩
          rw [← intervalIntegral.integral_add_adjacent_intervals ip iflight,
            Finset.sum_range_succ,hj,← eflight]
          linarith only [ep]
  obtain ⟨ip,ep⟩ := completed n u z hr
  obtain ⟨iflight,eflight⟩ := flight n u T z hr hu hn.2.le
  have hend := harc sample T n u z hr hu hn.2
  rw [NNReal.coe_sub hu] at hend
  refine ⟨ip.trans iflight,?_⟩
  change mom (Z y xRef z₀ (T : ℝ).toNNReal sample) - mom z₀ = _
  rw [Real.toNNReal_coe, hend, ← intervalIntegral.integral_add_adjacent_intervals ip iflight, ← eflight]
  linarith only [ep]

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumEvolution
