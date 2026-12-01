import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualL2StrongContinuity
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAbsoluteNextEventTime

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMarkedBounceCompensator
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 4500000
set_option maxRecDepth 16000

private theorem surviving_history_integral {Ω H : Type*} [MeasurableSpace Ω] [MeasurableSpace H]
    (μ : Measure Ω) (hist : Ω → H) (S : Set Ω) (W J : H → ℝ≥0∞)
    (hh : Measurable hist) (hS : MeasurableSet S) (hW : Measurable W) (hJ : Measurable J)
    (he : ∀ A, MeasurableSet A → μ (hist ⁻¹' A ∩ S) = ∫⁻ h in A, W h ∂μ.map hist) :
    (∫⁻ h, J h * W h ∂μ.map hist) = ∫⁻ w, S.indicator (fun w => J (hist w)) w ∂μ := by
  have hm : (μ.restrict S).map hist = (μ.map hist).withDensity W := by
    ext A hA
    rw [Measure.map_apply hh hA, Measure.restrict_apply (hA.preimage hh), withDensity_apply W hA, he A hA]
  rw [lintegral_indicator hS, ← lintegral_map hJ hh, hm, lintegral_withDensity_eq_lintegral_mul _ hW hJ]
  apply lintegral_congr
  intro h
  exact mul_comm _ _

private theorem before_successor (b : ℝ≥0) (s : ℝ) (h : (b : ℝ) < s) (q : WithTop ℝ≥0) :
    (((s - b).toNNReal : ℝ≥0) : WithTop ℝ≥0) < q ↔
      (s.toNNReal : WithTop ℝ≥0) <
        (if q = ⊤ then ⊤ else ((b + q.untopD 0 : ℝ≥0) : WithTop ℝ≥0)) := by
  induction q using WithTop.recTopCoe with
  | top => simp only [if_true,WithTop.coe_lt_top]
  | coe v =>
    simp only [WithTop.coe_ne_top, if_false, WithTop.untopD_coe, WithTop.coe_lt_coe]
    rw [← NNReal.coe_lt_coe, ← NNReal.coe_lt_coe (r₁ := s.toNNReal),
      Real.coe_toNNReal _ (sub_nonneg.mpr h.le), Real.coe_toNNReal _ (b.coe_nonneg.trans h.le), NNReal.coe_add]
    constructor <;> intro h' <;> linarith

/-- Expected sum of every nonnegative incoming mark at actual bounces through a finite horizon. -/
theorem actual_marked_bounce_compensator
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
      ∀ F : ℝ × (E × E) → ℝ≥0∞, Measurable F →
        let recAt := fun w j => record y xRef z₀ (ε w) j
        let time := fun r : (ℝ≥0 × (E × E)) ⊕ Unit => r.elim (fun a => (a.1 : ℝ)) (fun _ => 0)
        let live := fun r : (ℝ≥0 × (E × E)) ⊕ Unit => r.elim (fun _ => true) (fun _ => false)
        let state := fun r : (ℝ≥0 × (E × E)) ⊕ Unit => r.elim Prod.snd (fun _ => (0,0))
        let mark := fun (w : ℕ → ℝ) (j : ℕ) =>
          let b := time (recAt w (j+1))
          if live (recAt w (j+1)) = true ∧ b ≤ (T : ℝ) then
            F (b, Φ y xRef (b - time (recAt w j)) (state (recAt w j)))
          else 0
        (∀ j, Measurable (fun w => mark w j)) ∧
        (∀ᵐ w ∂P, {j : ℕ | live (recAt w (j+1)) = true ∧ time (recAt w (j+1)) ≤ (T : ℝ)}.Finite) ∧
        (∫⁻ w, ∑' j : ℕ, mark w j ∂P) =
          ∫⁻ w, ∫⁻ s in Set.Ioc (0 : ℝ) (T : ℝ),
            F (s, Z y xRef z₀ s.toNNReal w) *
              ENNReal.ofReal (rate xRef (Z y xRef z₀ s.toNNReal w)) ∂volume ∂P := by
  classical
  intro P ε c Φ S rate Λ τ next record Z y r z₀ T F hF recAt time live state mark
  let Rec := (ℝ≥0 × (E × E)) ⊕ Unit
  let stamp : Rec → WithTop ℝ≥0 := fun h => h.elim (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤)
  let eTime := fun (w : ℕ → ℝ) j => stamp (recAt w j)
  let phase := fun (w : ℕ → ℝ) (s : ℝ) => Z y r z₀ s.toNNReal w
  let cost := fun (w : ℕ → ℝ) (s : ℝ) => F (s, phase w s) * ENNReal.ofReal (rate r (phase w s))
  let I := Set.Ioc (0 : ℝ) (T : ℝ)
  let occ := fun (j : ℕ) (w : ℕ → ℝ) (s : ℝ) =>
    if eTime w j < (s.toNNReal : WithTop ℝ≥0) ∧ (s.toNNReal : WithTop ℝ≥0) < eTime w (j+1)
    then cost w s else 0
  obtain ⟨_,hstep,_,hrec,htime,_,_,_,_,hstrict⟩ :=
    ActualFiniteJumpRecursion.actual_fixed_reference_finite_jump_recursion hα hαβ hV hH hη hβη
  have hinput : Measurable (fun w : ℕ → ℝ => ((y,r),z₀,ε w)) := by dsimp [ε]; fun_prop
  have hrM (j : ℕ) : Measurable (fun w => recAt w j) := (hrec j).comp hinput
  have heM (j : ℕ) : Measurable (fun w => eTime w j) := (htime j).comp hinput
  have haM : Measurable time := (measurable_fst.coe_nnreal_real).sumElim measurable_const
  have hstM : Measurable state := measurable_snd.sumElim measurable_const
  have hlM : Measurable live := measurable_const.sumElim measurable_const
  have hflow := (ActualHarmonicFlow.actual_harmonic_flow_laws hα hαβ hV hH hη hβη).2.1
  have hfixed : Measurable (fun p : ℝ × (E × E) => Φ y r p.1 p.2) :=
    hflow.comp ((measurable_const (a := (y,r))).prodMk measurable_id)
  have hg := AutoSamplingTheory.TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one (hV.of_le (by norm_num))
  have hrate : Measurable (rate r) := by dsimp [rate]; fun_prop
  have hnon (z : E × E) : 0 ≤ rate r z := mul_nonneg (Real.sqrt_nonneg _) (le_max_left _ _)
  have hphys := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose_spec
  have hpM : Measurable (Function.uncurry phase) :=
    hphys.1.comp ((measurable_const (a := ((y,r),z₀))).prodMk
      ((measurable_real_toNNReal.comp measurable_snd).prodMk measurable_fst))
  have hcM : Measurable (Function.uncurry cost) :=
    (hF.comp (measurable_snd.prodMk hpM)).mul (ENNReal.measurable_ofReal.comp (hrate.comp hpM))
  have hoM (n : ℕ) : Measurable (Function.uncurry (occ n)) := by
    have ht : Measurable (fun p : (ℕ → ℝ) × ℝ => (p.2.toNNReal : WithTop ℝ≥0)) :=
      WithTop.measurable_coe.comp (measurable_real_toNNReal.comp measurable_snd)
    exact hcM.ite ((measurableSet_lt ((heM n).comp measurable_fst) ht).inter
      (measurableSet_lt ht ((heM (n+1)).comp measurable_fst))) measurable_const
  have hmM (n : ℕ) : Measurable (fun w => mark w n) := by
    have h₀ := haM.comp (hrM n)
    have h₁ := haM.comp (hrM (n+1))
    have hp := hfixed.comp ((h₁.sub h₀).prodMk (hstM.comp (hrM n)))
    exact (hF.comp (h₁.prodMk hp)).ite
      (((hlM.comp (hrM (n+1))) (measurableSet_singleton true)).inter
        (measurableSet_le h₁ measurable_const)) measurable_const
  refine ⟨hmM,?_,?_⟩
  · filter_upwards [ActualNonaccumulation.actual_fixed_reference_event_time_nonaccumulation
      hα hαβ hV hH hη hβη y r z₀] with w hw
    apply ((hw.2 T).preimage (f := Nat.succ) Nat.succ_injective.injOn).subset
    intro j hj
    change eTime w (j+1) ≤ (T : WithTop ℝ≥0)
    change live (recAt w (j+1)) = true ∧ time (recAt w (j+1)) ≤ _ at hj
    cases h : recAt w (j+1) with
    | inr u => simp [h,live] at hj
    | inl q =>
      change stamp (recAt w (j+1)) ≤ _
      rw [h]
      exact WithTop.coe_le_coe.mpr (by exact_mod_cast (show (q.1 : ℝ) ≤ T by simpa [h,time] using hj.2))
  have per_record (n : ℕ) : (∫⁻ w, mark w n ∂P) = ∫⁻ w, ∫⁻ t in I, occ n w t ∂volume ∂P := by
    let Hist := Fin (n+1) → Rec
    let last : Fin (n+1) := ⟨n,Nat.lt_succ_self n⟩
    let H : (ℕ → ℝ) → Hist := fun w j => recAt w j.val
    let raw : Rec → ℝ := fun z => match z with
      | Sum.inl q => (q.1 : ℝ)
      | Sum.inr _ => 0
    have hraw : raw = time := by funext q; cases q <;> rfl
    let a : Hist → ℝ := fun h => raw (h last)
    let U := fun w => raw (recAt w (n+1))
    let μ := P.map H
    let pre := fun (h : Hist) (s : ℝ) => Φ y r (s - a h) (state (h last))
    let G : Hist × ℝ → ℝ≥0∞ := fun p => if p.2 ≤ (T : ℝ) then F (p.2,pre p.1 p.2) else 0
    let B : Set (ℕ → ℝ) := {w | (∃ q, recAt w n = Sum.inl q) ∧
      (∃ q, recAt w (n+1) = Sum.inl q) ∧ a (H w) < U w ∧ U w < ((T+1 : ℝ≥0) : ℝ)}
    let D : Hist → ℝ → ℝ≥0∞ := fun h u =>
      if a h < u ∧ u < ((T+1 : ℝ≥0) : ℝ) then
        match h last with
        | Sum.inl q => ENNReal.ofReal (rate r (Φ y r (u-a h) q.2) *
            Real.exp (-Λ y r q.2 (u-a h).toNNReal))
        | Sum.inr _ => 0
      else 0
    have hameas : Measurable a := by
      change Measurable (fun h : Hist => raw (h last))
      rw [hraw]
      exact haM.comp (measurable_pi_apply last)
    have hev : Measurable (fun h : Hist => state (h last)) :=
      hstM.comp (measurable_pi_apply last)
    have hinput' : Measurable (fun p : Hist × ℝ => (p.2-a p.1,state (p.1 last))) :=
      (measurable_snd.sub (hameas.comp measurable_fst)).prodMk (hev.comp measurable_fst)
    have hpre : Measurable (Function.uncurry pre) := by
      exact hfixed.comp (f := fun p : Hist × ℝ => (p.2-a p.1,state (p.1 last))) hinput'
    have hG : Measurable G := (hF.comp (measurable_snd.prodMk hpre)).ite
      (measurableSet_le measurable_snd measurable_const) measurable_const
    obtain ⟨hHM,_,_,_,_,_,_,tests⟩ := ActualAbsoluteNextEventTime.actual_absolute_next_event_time_law
      hα hαβ hV hH hη hβη y r z₀ n
    have hHmeas : Measurable H := hHM
    obtain ⟨hD₀,_,hB₀,_,_,_,_,_,_,_,_,_,testG,_⟩ :=
      tests (fun _ => T+1) measurable_const
    have hD : Measurable (Function.uncurry D) := hD₀
    have hB : MeasurableSet B := hB₀
    have hden : (∫⁻ w in B, G (H w,U w) ∂P) = ∫⁻ h, ∫⁻ t : ℝ, G (h,t) * D h t ∂volume ∂μ := by
      have he := (testG G hG).2 Set.univ MeasurableSet.univ
      simp only [Set.preimage_univ,Set.inter_univ,Measure.restrict_univ] at he
      exact he
    have hclock := AutoSamplingTheory.TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws
    let : IsProbabilityMeasure P := hclock.1
    let : IsProbabilityMeasure μ := Measure.isProbabilityMeasure_map hHmeas.aemeasurable
    have hmark : (∫⁻ w, mark w n ∂P) = ∫⁻ w in B, G (H w,U w) ∂P := by
      rw [← lintegral_indicator hB]
      apply lintegral_congr_ae
      have hgood : ∀ᵐ w ∂P, ∀ j : ℕ, 0 < ε w j := by
        filter_upwards [hclock.2.2.2.1] with w hw
        intro j
        exact Real.toNNReal_pos.mpr (hw j).1
      filter_upwards [hgood] with w hw
      rcases Classical.em (w ∈ B) with hb | hb
      · rw [Set.indicator_of_mem hb]
        obtain ⟨_,⟨q,hq⟩,_,_⟩ := hb
        simp [mark,G,U,hraw,live,hq,pre,H,a,last]
      · rw [Set.indicator_of_notMem hb]
        cases h₁ : recAt w (n+1) with
        | inr u => simp [mark,h₁,live]
        | inl q =>
          have hlate : ¬ (q.1 : ℝ) ≤ T := by
            intro hqt
            apply hb
            cases h₀ : recAt w n with
            | inr u =>
              change next y r _ (recAt w n) = _ at h₁
              simp [h₀,next] at h₁
            | inl z =>
              have hlt := (hstrict y r z₀ (ε w) n z h₀).2 q (hw n) h₁
              refine ⟨⟨z,h₀⟩,⟨q,h₁⟩,?_,?_⟩
              · change raw (recAt w n) < raw (recAt w (n+1))
                simpa [h₀,h₁,raw] using hlt
              · change raw (recAt w (n+1)) < _
                simp only [h₁,raw,NNReal.coe_add,NNReal.coe_one]
                linarith
          simp [mark,h₁,live,time,hlate]
    rw [hmark,hden,lintegral_lintegral_swap (hG.mul hD).aemeasurable,
      lintegral_lintegral_swap (hoM n).aemeasurable, ← lintegral_indicator measurableSet_Ioc]
    apply lintegral_congr
    intro t
    by_cases ht : t ∈ I
    · rw [Set.indicator_of_mem ht]
      have hpos : 0 < t := ht.1
      have hle : t ≤ (T : ℝ) := ht.2
      have hlt : t < ((T+1 : ℝ≥0) : ℝ) := by
        simp only [NNReal.coe_add,NNReal.coe_one]
        linarith
      let d : Hist → ℝ≥0 := fun h => (t-a h).toNNReal
      let W : Hist → ℝ≥0∞ := fun h => match h last with
        | Sum.inl q => ENNReal.ofReal (Real.exp (-Λ y r q.2 (d h)))
        | Sum.inr _ => 0
      let surv : Set (ℕ → ℝ) := {w | match recAt w n with
        | Sum.inl q => (d (H w) : WithTop ℝ≥0) < τ y r q.2 (ε w n)
        | Sum.inr _ => False}
      let J : Hist → ℝ≥0∞ := fun h => if a h < t then
        F (t,pre h t) * ENNReal.ofReal (rate r (pre h t)) else 0
      have hpr : Measurable (fun h => pre h t) :=
        hpre.comp (f := fun h : Hist => (h,t)) (measurable_id.prodMk measurable_const)
      have hJ : Measurable J := ((hF.comp (measurable_const.prodMk hpr)).mul
        (ENNReal.measurable_ofReal.comp (hrate.comp hpr))).ite
          (measurableSet_lt hameas measurable_const) measurable_const
      have hs := ActualConditionalNextWaitSurvival.actual_conditional_next_wait_survival
        hα hαβ hV hH hη hβη y r z₀ n d (measurable_const.sub hameas).real_toNNReal
      have hS : MeasurableSet surv :=
        hs.1.preimage (hHmeas.prodMk (measurable_pi_lambda _ (fun _ => measurable_pi_apply n)))
      have hW : Measurable W := hs.2.1
      have hcond : ∀ A, MeasurableSet A →
          P (H ⁻¹' A ∩ surv) = ∫⁻ h in A, W h ∂μ := hs.2.2.2
      calc
        _ = ∫⁻ h, J h * W h ∂μ := by
          apply lintegral_congr
          intro h
          by_cases hb : a h < t
          · have hD' : D h t = ENNReal.ofReal (rate r (pre h t)) * W h := by
              cases hh : h last <;> simp only [D,if_pos (And.intro hb hlt),W,pre,state,hh,d,
                Sum.elim_inl,mul_zero,ENNReal.ofReal_mul (hnon _)]
            simp only [G,if_pos hle,J,if_pos hb,hD',mul_assoc]
          · simp [D,hb,J]
        _ = ∫⁻ w, surv.indicator (fun w => J (H w)) w ∂P :=
          surviving_history_integral P H surv W J hHmeas hS hW hJ hcond
        _ = ∫⁻ w, occ n w t ∂P := by
          apply lintegral_congr
          intro w
          cases hr : recAt w n with
          | inr x =>
            have hns : w ∉ surv := by simp [surv,hr]
            have htop : eTime w n = ⊤ := by change stamp (recAt w n) = _; rw [hr]; rfl
            rw [Set.indicator_of_notMem hns]
            symm
            apply if_neg
            intro hboth
            rw [htop] at hboth
            exact not_lt_of_ge le_top hboth.1
          | inl q =>
            have ha' : a (H w) = (q.1 : ℝ) := by change raw (recAt w n) = _; simp [hr,raw]
            have he' : eTime w n = (q.1 : WithTop ℝ≥0) := by change stamp (recAt w n) = _; rw [hr]; rfl
            have hbiff : eTime w n < (t.toNNReal : WithTop ℝ≥0) ↔ (q.1 : ℝ) < t := by
              rw [he',WithTop.coe_lt_coe,← NNReal.coe_lt_coe,Real.coe_toNNReal _ hpos.le]
            by_cases hb : (q.1 : ℝ) < t
            · have he'': eTime w (n+1) = if τ y r q.2 (ε w n) = ⊤ then ⊤ else
                  ((q.1 + (τ y r q.2 (ε w n)).untopD 0 : ℝ≥0) : WithTop ℝ≥0) := by
                change stamp (next y r _ (recAt w n)) = _
                rw [hr]
                dsimp only [next]
                split <;> rfl
              have hsv : w ∈ surv ↔ (t.toNNReal : WithTop ℝ≥0) < eTime w (n+1) := by
                simp only [surv,Set.mem_ofPred_eq,hr,d,ha',he'']
                exact before_successor q.1 t hb _
              by_cases hn : (t.toNNReal : WithTop ℝ≥0) < eTime w (n+1)
              · have htimeq : q.1 ≤ t.toNNReal := by exact_mod_cast hb.le.trans_eq (Real.coe_toNNReal _ hpos.le).symm
                have hz := hphys.2.1 y r z₀ w t.toNNReal n q ⟨(hbiff.mpr hb).le,hn⟩ hr
                rw [NNReal.coe_sub htimeq,Real.coe_toNNReal _ hpos.le] at hz
                have hp : phase w t = pre (H w) t := by
                  change Z y r z₀ t.toNNReal w = Φ y r (t-a (H w)) (state (recAt w n))
                  simpa only [ha',hr,state,Sum.elim_inl] using hz
                simp only [Set.indicator_of_mem (hsv.mpr hn), J, ha',if_pos hb,
                  occ,if_pos (And.intro (hbiff.mpr hb) hn),cost,hp]
              · rw [Set.indicator_of_notMem (mt hsv.mp hn)]
                exact (if_neg (fun hboth => hn hboth.2)).symm
            · have hz : J (H w) = 0 := by simp [J,ha',hb]
              rw [Set.indicator_apply,hz,ite_self]
              exact (if_neg (fun hboth => hb (hbiff.mp hboth.1))).symm
    · rw [Set.indicator_of_notMem ht]
      apply lintegral_eq_zero_of_ae_eq_zero
      filter_upwards with h
      by_cases hle : t ≤ (T : ℝ)
      · have ht₀ : t ≤ 0 := le_of_not_gt (fun hp => ht ⟨hp,hle⟩)
        have hb : ¬ a h < t := by
          have h₀ : 0 ≤ a h := by cases hh : h last <;> simp [a,raw,hh]
          exact not_lt.mpr (ht₀.trans h₀)
        simp [D,hb]
      · simp [G,hle]
  rw [lintegral_tsum (fun j => (hmM j).aemeasurable)]
  simp_rw [per_record]
  rw [← lintegral_tsum]
  · apply lintegral_congr_ae
    filter_upwards [ActualPhysicalTimeCover.actual_fixed_reference_physical_time_cover
      hα hαβ hV hH hη hβη y r z₀] with w hw
    have hsection (j : ℕ) : Measurable (occ j w) :=
      (hoM j).comp (f := fun s : ℝ => (w,s)) (measurable_const.prodMk measurable_id)
    rw [← lintegral_tsum (μ := volume.restrict I) (f := fun j s => occ j w s)
      (fun j => (hsection j).aemeasurable)]
    apply lintegral_congr_ae
    have hnull : ∀ᵐ t ∂(volume.restrict I), ∀ n : ℕ, t ≠ time (recAt w n) := by
      rw [ae_all_iff]
      intro n
      exact (Set.countable_singleton (time (recAt w n))).ae_notMem _
    filter_upwards [ae_restrict_mem measurableSet_Ioc,hnull] with t ht havoid
    obtain ⟨j,hj,uniq⟩ := hw.1 t.toNNReal
    obtain ⟨q,⟨hr,_,_⟩,_⟩ := hw.2 t.toNNReal j hj.1 hj.2
    change recAt w j = Sum.inl q at hr
    have hlo : eTime w j < (t.toNNReal : WithTop ℝ≥0) := by
      apply lt_of_le_of_ne hj.1
      change stamp (recAt w j) ≠ _
      intro he
      have heq : q.1 = t.toNNReal := by simpa only [hr,stamp,Sum.elim_inl,WithTop.coe_inj] using he
      apply havoid j
      simp only [hr,time,Sum.elim_inl,heq,Real.coe_toNNReal _ ht.1.le]
    rw [tsum_eq_single j]
    · exact if_pos ⟨hlo,hj.2⟩
    · intro k hk
      apply if_neg
      intro hh
      exact hk (uniq k ⟨hh.1.le,hh.2⟩)
  · intro n
    exact ((hoM n).lintegral_prod_right').aemeasurable

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMarkedBounceCompensator
