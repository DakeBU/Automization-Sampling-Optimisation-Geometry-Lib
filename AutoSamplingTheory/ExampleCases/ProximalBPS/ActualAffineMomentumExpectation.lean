import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMarkedBounceCompensator
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumEvolution

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumExpectation
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 3000000
set_option maxRecDepth 14000

private theorem scaled_reflection_jump {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (a p h : E) (u : ℝ) (hu : 0 < u) :
    inner ℝ a ((p - (2 * inner ℝ p h / ‖h‖^2) • h) - p) *
        (u * max 0 (inner ℝ p h)) =
      -(2 * (max (inner ℝ p (u • h)) 0)^2 *
        (inner ℝ a (u • h) / ‖u • h‖^2)) := by
  have hv : p - (2 * inner ℝ p h / ‖h‖^2) • h - p = -((2 * inner ℝ p h / ‖h‖^2) • h) := by abel
  rw [hv,inner_neg_right,real_inner_smul_right,real_inner_smul_right,real_inner_smul_right,
    norm_smul,Real.norm_eq_abs,abs_of_pos hu]
  by_cases hz : h = 0
  · simp [hz]
  by_cases hp : 0 ≤ inner ℝ p h
  · rw [max_eq_right hp,max_eq_left (mul_nonneg hu.le hp)]
    field_simp [hu.ne',norm_ne_zero_iff.mpr hz]
  · rw [max_eq_left (le_of_not_ge hp),max_eq_right (mul_nonpos_of_nonneg_of_nonpos hu.le (le_of_not_ge hp))]
    simp

private theorem finite_signed_part {Ω X : Type*} [MeasurableSpace Ω] [MeasurableSpace X]
    (P : Measure Ω) (μ : Measure X) (J : Ω → ℝ≥0∞) (f : X → ℝ)
    (hm : Measurable J) (hi : Integrable f μ)
    (he : (∫⁻ w, J w ∂P) = ∫⁻ x, ENNReal.ofReal (f x) ∂μ) :
    (∫⁻ w, J w ∂P) < ⊤ ∧ Integrable (fun w => (J w).toReal) P ∧
    (∫ w, (J w).toReal ∂P) = (∫⁻ x, ENNReal.ofReal (f x) ∂μ).toReal := by
  have hfin : (∫⁻ w, J w ∂P) < ⊤ := by
    rw [he]
    refine lt_of_le_of_lt (lintegral_mono (fun x => ?_)) hi.2
    rw [← ofReal_norm]
    exact ENNReal.ofReal_le_ofReal (le_abs_self _)
  exact ⟨hfin,integrable_toReal_of_lintegral_ne_top hm.aemeasurable hfin.ne,
    (integral_toReal hm.aemeasurable (ae_lt_top hm hfin.ne)).trans (congrArg ENNReal.toReal he)⟩

/-- The actual signed reflection expectation and the fixed-start scalar momentum equation. -/
theorem actual_affine_momentum_expectation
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
    ∀ y wRef a : E, ∀ z₀ : E × E, ∀ T : ℝ≥0,
      let r := y + Real.sqrt η • wRef
      let Q := fun s : ℝ≥0 => Measure.map (Z y r z₀ s) P
      let v := fun z : E × E => inner ℝ a z.2
      let acc := fun z : E × E => inner ℝ a (-(Real.sqrt η)⁻¹ • (z.1-c y r))
      let jump := fun z : E × E => inner ℝ a ((S r z).2-z.2)
      let flowForce := fun z : E × E => acc z + jump z * rate r z
      let normPos := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
      let wbar := ∫ w, w ∂(μy.map normPos)
      let ℓ := fun w : E => inner ℝ a (w-wbar)
      let g := fun w : E => Real.sqrt η • gradient V (y + Real.sqrt η • w)
      let d := fun w : E => g w - g wRef
      let k := fun (w p : E) => -inner ℝ a (wbar+g wRef) -
        2 * (max (inner ℝ p (d w)) 0)^2 * (inner ℝ a (d w) / ‖d w‖^2)
      let force := fun z : E × E => -ℓ (normPos z.1) + k (normPos z.1) z.2
      let recAt := fun w j => record y r z₀ (ε w) j
      let read := fun q : (ℝ≥0 × (E × E)) ⊕ Unit => q.elim id (fun _ => (0,0))
      let live := fun q : (ℝ≥0 × (E × E)) ⊕ Unit => q.elim (fun _ => true) (fun _ => false)
      let total := fun (sign : ℝ) (w : ℕ → ℝ) => ∑' j : ℕ,
        let prev := read (recAt w j)
        let after := read (recAt w (j+1))
        if live (recAt w (j+1)) = true ∧ after.1 ≤ T then
          ENNReal.ofReal (sign * jump (Φ y r ((after.1 : ℝ)-prev.1) prev.2))
        else 0
      (∀ z, flowForce z = force z) ∧
      (∫⁻ w, total 1 w ∂P) < ⊤ ∧ (∫⁻ w, total (-1) w ∂P) < ⊤ ∧
      Integrable (fun w => (total 1 w).toReal) P ∧
      Integrable (fun w => (total (-1) w).toReal) P ∧
      (∫ w, (total 1 w).toReal - (total (-1) w).toReal ∂P) =
        (∫ s in (0 : ℝ)..(T : ℝ), ∫ z, jump z * rate r z ∂Q s.toNNReal) ∧
      Integrable v (Q T) ∧ (∀ s : ℝ≥0, Integrable force (Q s)) ∧
      IntervalIntegrable (fun s : ℝ => ∫ z, force z ∂Q s.toNNReal) volume 0 (T : ℝ) ∧
      (∫ z, v z ∂Q T) - v z₀ = ∫ s in (0 : ℝ)..(T : ℝ), ∫ z, force z ∂Q s.toNNReal := by
  classical
  intro P ε c Φ S rate Λ τ next record Z y wRef a z₀ T r Q v acc jump flowForce normPos μy wbar ℓ g d k force recAt read live total
  let σ := (volume : Measure ℝ).restrict (Set.Ioc (0 : ℝ) T)
  let : IsFiniteMeasure σ := by dsimp [σ]; infer_instance
  let : IsProbabilityMeasure P := AutoSamplingTheory.TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  let phase := fun t : ℝ => fun w => Z y r z₀ t.toNNReal w
  let b := fun z : E × E => jump z * rate r z
  have hphysical := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose_spec
  have hzM : Measurable (Function.uncurry phase) := hphysical.1.comp
    (show Measurable (fun pt : ℝ × (ℕ → ℝ) => (((y,r),z₀),pt.1.toNNReal,pt.2)) by fun_prop)
  have hrowM (t : ℝ≥0) : Measurable (Z y r z₀ t) := hphysical.1.comp
    (show Measurable (fun w : ℕ → ℝ => (((y,r),z₀),t,w)) by fun_prop)
  obtain ⟨hSM,_,hRate,_,hRefl,_,_,hRateNN,_,hLayer⟩ :=
    ActualBounceRate.actual_bounce_rate_energy_laws hα hαβ hV hH hη hβη
  have hS : Measurable (S r) := hSM.comp ((measurable_const (a := r)).prodMk measurable_id)
  have hj : Measurable jump := (innerSL ℝ a).continuous.measurable.comp (hS.snd.sub measurable_snd)
  have hrate : Measurable (rate r) := hRate.comp ((measurable_const (a := r)).prodMk measurable_id)
  have hb : Measurable b := hj.mul hrate
  have hac : Measurable acc := by dsimp [acc]; fun_prop
  have hv : Measurable v := by dsimp [v]; fun_prop
  have hnorm (x : E) : y + Real.sqrt η • normPos x = x := by
    dsimp [normPos]
    rw [smul_smul,mul_inv_cancel₀ (Real.sqrt_pos.mpr hη).ne',one_smul]
    abel
  have hd (x : E) : d (normPos x) = Real.sqrt η • (gradient V x - gradient V r) := by
    dsimp only [d,g]; rw [hnorm,smul_sub]
  have hforce (z : E × E) : flowForce z = force z := by
    have hphys : -(Real.sqrt η)⁻¹ • (z.1-c y r) = -(normPos z.1 + g wRef) := by
      have hcen : z.1-c y r = z.1-y + η • gradient V r := by dsimp [c]; abel
      have hcoef : (Real.sqrt η)⁻¹ * η = Real.sqrt η := by
        field_simp [(Real.sqrt_pos.mpr hη).ne']
        nlinarith [Real.sq_sqrt hη.le]
      rw [hcen,neg_smul,smul_add,smul_smul,hcoef]
    have hJ := scaled_reflection_jump a z.2 (gradient V z.1-gradient V r) (Real.sqrt η) (Real.sqrt_pos.mpr hη)
    change acc z + jump z * rate r z = _
    rw [show jump z * rate r z = _ from hJ]
    dsimp only [force,acc,k,ℓ]
    rw [hd,hphys,inner_neg_right,inner_sub_right,inner_add_right,inner_add_right]
    ring
  refine ⟨hforce,?_⟩
  let energy := fun z : E × E => (η⁻¹ * ‖z.1-c y r‖^2 + ‖z.2‖^2)/2
  let B := Real.sqrt (2*energy z₀)
  let L := Real.sqrt (2*η*energy z₀)
  let C := Real.sqrt η * (β : ℝ) * B * (L + ‖c y r-r‖)
  let Vcap := ‖a‖ * B
  let Acap := ‖a‖ * (Real.sqrt η)⁻¹ * L
  let Jcap := (2*‖a‖*B) * C
  obtain ⟨_,hstep,_,_,_,hmono,_,harcs,_,_⟩ :=
    ActualFiniteJumpRecursion.actual_fixed_reference_finite_jump_recursion hα hαβ hV hH hη hβη
  have hshell : ∀ᵐ w ∂P, ∀ t : ℝ≥0, energy (Z y r z₀ t w) = energy z₀ := by
    filter_upwards [ActualPhysicalTimeCover.actual_fixed_reference_physical_time_cover
      hα hαβ hV hH hη hβη y r z₀] with w hw
    intro t
    obtain ⟨n,hn,_⟩ := hw.1 t
    obtain ⟨q,⟨hr,_,hq⟩,_⟩ := hw.2 t n hn.1 hn.2
    rw [show Z = (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose from rfl,
      hphysical.2.1 y r z₀ w t n q hn hr]
    exact ((harcs y r z₀ (ε w) n q hr).2 (t-q.1) hq).1
  have bounds (z : E × E) (he : energy z = energy z₀) :
      |v z| ≤ Vcap ∧ |acc z| ≤ Acap ∧ |b z| ≤ Jcap := by
    obtain ⟨hp,hx,hr⟩ := (hLayer y r z₀).2 z he
    change ‖z.2‖ ≤ B at hp
    change ‖z.1-c y r‖ ≤ L at hx
    change rate r z ≤ C at hr
    have hR : ‖(S r z).2‖ = ‖z.2‖ := (hRefl (gradient V z.1-gradient V r) z.2).2.1
    have hv' : |v z| ≤ Vcap := (abs_real_inner_le_norm a _).trans (mul_le_mul_of_nonneg_left hp (norm_nonneg a))
    have hacc' : |acc z| ≤ Acap := by
      apply (abs_real_inner_le_norm a _).trans
      rw [norm_smul,Real.norm_eq_abs,abs_neg,abs_of_nonneg (inv_nonneg.mpr (Real.sqrt_nonneg _))]
      dsimp [Acap]; rw [mul_assoc]
      exact mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hx (inv_nonneg.mpr (Real.sqrt_nonneg _))) (norm_nonneg _)
    have hjump : |jump z| ≤ 2*‖a‖*B := by
      apply (abs_real_inner_le_norm a _).trans
      calc
        _ ≤ ‖a‖ * (‖(S r z).2‖ + ‖z.2‖) := mul_le_mul_of_nonneg_left (norm_sub_le _ _) (norm_nonneg _)
        _ ≤ ‖a‖ * (B+B) := by rw [hR]; exact mul_le_mul_of_nonneg_left (add_le_add hp hp) (norm_nonneg _)
        _ = _ := by ring
    refine ⟨hv',hacc',?_⟩
    change |jump z * rate r z| ≤ _
    rw [abs_mul,abs_of_nonneg (hRateNN r z).1]
    exact mul_le_mul hjump hr (hRateNN r z).1 ((abs_nonneg _).trans hjump)
  have integrals (f : E × E → ℝ) (hm : Measurable f) (M : ℝ)
      (hh : ∀ z, energy z = energy z₀ → |f z| ≤ M) :
      Integrable (fun pt : ℝ × (ℕ → ℝ) => f (phase pt.1 pt.2)) (σ.prod P) ∧
        ∀ t : ℝ≥0, Integrable f (Q t) := by
    constructor
    · apply (integrable_const M).mono' (hm.comp hzM).aestronglyMeasurable
      filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := σ) (ν := P)).ae hshell] with pt he
      exact hh _ (he pt.1.toNNReal)
    · intro t
      rw [integrable_map_measure hm.aestronglyMeasurable (hrowM t).aemeasurable]
      apply (integrable_const M).mono' (hm.comp (hrowM t)).aestronglyMeasurable
      filter_upwards [hshell] with w he using hh _ (he t)
  obtain ⟨ib,rb⟩ := integrals b hb Jcap (fun z he => (bounds z he).2.2)
  obtain ⟨ia,ra⟩ := integrals acc hac Acap (fun z he => (bounds z he).2.1)
  have rv := (integrals v hv Vcap (fun z he => (bounds z he).1)).2
  let pre := fun (w : ℕ → ℝ) j => Φ y r
    (((read (recAt w (j+1))).1 : ℝ)-(read (recAt w j)).1) (read (recAt w j)).2
  let eligible := fun (w : ℕ → ℝ) j =>
    live (recAt w (j+1)) = true ∧ (read (recAt w (j+1))).1 ≤ T
  let term := fun (sign : ℝ) w j => if eligible w j then ENNReal.ofReal (sign * jump (pre w j)) else 0
  let Zb := fun pt : ℝ × (ℕ → ℝ) => b (phase pt.1 pt.2)
  have comp (sign : ℝ) : Measurable (total sign) ∧
      (∫⁻ w, total sign w ∂P) = ∫⁻ pt, ENNReal.ofReal (sign*Zb pt) ∂(σ.prod P) := by
    let time := fun q : (ℝ≥0 × (E × E)) ⊕ Unit => q.elim (fun z => (z.1 : ℝ)) (fun _ => 0)
    let state := fun q : (ℝ≥0 × (E × E)) ⊕ Unit => q.elim Prod.snd (fun _ => (0,0))
    let m := fun (w : ℕ → ℝ) j =>
      let t := time (recAt w (j+1))
      if live (recAt w (j+1)) = true ∧ t ≤ (T : ℝ) then
        ENNReal.ofReal (sign*jump (Φ y r (t-time (recAt w j)) (state (recAt w j)))) else 0
    have hm := ActualMarkedBounceCompensator.actual_marked_bounce_compensator
      hα hαβ hV hH hη hβη y r z₀ T (fun p => ENNReal.ofReal (sign*jump p.2))
      ((measurable_const.mul (hj.comp measurable_snd)).ennreal_ofReal)
    have hmeas (j : ℕ) : Measurable (fun w => m w j) := hm.1 j
    have hmterm (w : ℕ → ℝ) (j : ℕ) : m w j = term sign w j := by
      cases hh : recAt w j <;> cases hn : recAt w (j+1) <;>
        simp only [m,term,eligible,pre,read,time,state,hh,hn,Sum.elim_inl,Sum.elim_inr,id_eq] <;> rfl
    have hme (j : ℕ) : Measurable (fun w => term sign w j) := by simpa only [hmterm] using hmeas j
    refine ⟨Measurable.tsum hme,?_⟩
    have he := hm.2.2
    change (∫⁻ w, ∑' j, m w j ∂P) = ∫⁻ w, ∫⁻ t,
      ENNReal.ofReal (sign*jump (phase t w))*ENNReal.ofReal (rate r (phase t w)) ∂σ ∂P at he
    change (∫⁻ w, ∑' j, term sign w j ∂P) = _
    simp only [hmterm] at he
    have hfm : Measurable (fun pt => ENNReal.ofReal (sign*Zb pt)) :=
      (measurable_const.mul (hb.comp hzM)).ennreal_ofReal
    rw [he,lintegral_prod_symm (fun pt => ENNReal.ofReal (sign*Zb pt)) hfm.aemeasurable]
    apply lintegral_congr; intro w
    apply lintegral_congr; intro t
    rw [← ENNReal.ofReal_mul' (hRateNN r _).1,mul_assoc]
  have bp := comp 1
  have bn := comp (-1)
  have ep : (∫⁻ w, total 1 w ∂P) = ∫⁻ pt, ENNReal.ofReal (Zb pt) ∂(σ.prod P) := by simpa only [one_mul] using bp.2
  have en : (∫⁻ w, total (-1) w ∂P) = ∫⁻ pt, ENNReal.ofReal (-Zb pt) ∂(σ.prod P) := by simpa only [neg_one_mul] using bn.2
  obtain ⟨fp,ip,hp⟩ := finite_signed_part P (σ.prod P) (total 1) Zb bp.1 ib ep
  obtain ⟨fn,ineg,hn⟩ := finite_signed_part P (σ.prod P) (total (-1)) (fun pt => -Zb pt) bn.1 ib.neg en
  let sumJ := fun w => (total 1 w).toReal - (total (-1) w).toReal
  have eJ : (∫ w, sumJ w ∂P) = ∫ pt, Zb pt ∂(σ.prod P) := by
    rw [show (∫ w, sumJ w ∂P) = _ from integral_sub ip ineg,hp,hn]
    exact (integral_eq_lintegral_pos_part_sub_lintegral_neg_part ib).symm
  have row (f : E × E → ℝ) (hm : Measurable f) (t : ℝ≥0) :
      (∫ z, f z ∂Q t) = ∫ w, f (Z y r z₀ t w) ∂P :=
    integral_map (hrowM t).aemeasurable hm.aestronglyMeasurable
  have timed (f : E × E → ℝ) (hm : Measurable f)
      (hi : Integrable (fun pt : ℝ × (ℕ → ℝ) => f (phase pt.1 pt.2)) (σ.prod P)) :
      IntervalIntegrable (fun s : ℝ => ∫ z, f z ∂Q s.toNNReal) volume 0 (T : ℝ) ∧
      (∫ pt, f (phase pt.1 pt.2) ∂(σ.prod P)) =
        ∫ s in (0 : ℝ)..(T : ℝ), ∫ z, f z ∂Q s.toNNReal := by
    simp_rw [row f hm]
    exact ⟨(intervalIntegrable_iff_integrableOn_Ioc_of_le T.coe_nonneg).2 hi.integral_prod_left,by
      rw [intervalIntegral.integral_of_le T.coe_nonneg]
      exact integral_prod _ hi⟩
  have hforceM : Measurable force := by
    rw [show force = flowForce from funext (fun z => (hforce z).symm)]
    exact hac.add hb
  have rf (t : ℝ≥0) : Integrable force (Q t) := by
    rw [show force = flowForce from funext (fun z => (hforce z).symm)]
    exact (ra t).add (rb t)
  have hprod : Integrable (fun pt : ℝ × (ℕ → ℝ) => force (phase pt.1 pt.2)) (σ.prod P) := by
    rw [show force = flowForce from funext (fun z => (hforce z).symm)]; exact ia.add ib
  have ti := timed force hforceM hprod
  refine ⟨fp,fn,ip,ineg,eJ.trans (timed b hb ib).2,rv T,rf,ti.1,?_⟩
  let recorded := fun (w : ℕ → ℝ) j => if live (recAt w (j+1)) = true then
    (read (recAt w (j+1))).2.2 - (pre w j).2 else 0
  have identify (w : ℕ → ℝ) (j : ℕ) (hl : live (recAt w (j+1)) = true) :
      inner ℝ a (recorded w j) = jump (pre w j) := by
    have hnext : recAt w (j+1) = next y r (ε w j) (recAt w j) := rfl
    cases hq : recAt w j with
    | inr u => simp [hnext,hq,next,live] at hl
    | inl q =>
      rw [hq] at hnext
      dsimp only [next] at hnext
      split at hnext
      · simp [hnext,live] at hl
      · simp only [recorded,if_pos hl,pre,hq,hnext,read,Sum.elim_inl,id_eq,NNReal.coe_add,add_sub_cancel_left]
        rfl
  have path : ∀ᵐ w ∂P, v (Z y r z₀ T w) - v z₀ =
      (∫ s in (0 : ℝ)..(T : ℝ), acc (phase s w)) + sumJ w := by
    filter_upwards [ActualAffineMomentumEvolution.actual_affine_momentum_evolution
      hα hαβ hV hH hη hβη y wRef z₀ |>.2] with w hw
    obtain ⟨n,u,z,hr,hu,hnxt,he⟩ := hw T
    let stamp := fun q : (ℝ≥0 × (E × E)) ⊕ Unit => q.elim (fun t => (t.1 : WithTop ℝ≥0)) (fun _ => ⊤)
    let event := fun k => stamp (recAt w k)
    have hmon : Monotone event := (hmono y r z₀ (ε w)).2
    change recAt w n = Sum.inl (u,z) at hr
    have here : event n ≤ (T : WithTop ℝ≥0) := by change stamp (recAt w n) ≤ _; rw [hr]; exact WithTop.coe_le_coe.mpr hu
    change (T : WithTop ℝ≥0) < event (n+1) at hnxt
    have hel (j : ℕ) : eligible w j ↔ j < n := by
      have hguard : eligible w j ↔ event (j+1) ≤ (T : WithTop ℝ≥0) := by
        cases hh : recAt w (j+1) <;> simp only [eligible,event,hh,read,live,stamp,Sum.elim_inl,Sum.elim_inr,
          id_eq,WithTop.coe_le_coe,Bool.false_eq_true,false_and,WithTop.top_le_iff,WithTop.coe_ne_top,iff_self,true_and]
      rw [hguard]
      constructor
      · intro hj
        by_contra! hn'
        exact (not_lt_of_ge ((hmon (Nat.succ_le_succ hn')).trans hj)) hnxt
      · intro hj; exact (hmon hj).trans here
    have cutoff (s : ℝ) : total s w = ∑ j ∈ Finset.range n, ENNReal.ofReal (s*jump (pre w j)) := by
      change (∑' j, term s w j) = _
      rw [tsum_eq_sum (s := Finset.range n) (fun j hj => if_neg (mt (hel j).mp (by simpa using hj)))]
      apply Finset.sum_congr rfl; intro j hj; exact if_pos ((hel j).mpr (Finset.mem_range.mp hj))
    have hsum : sumJ w = ∑ j ∈ Finset.range n, inner ℝ a (recorded w j) := by
      rw [show sumJ w = (total 1 w).toReal-(total (-1) w).toReal from rfl,cutoff,cutoff,
        ENNReal.toReal_sum (fun _ _ => ENNReal.ofReal_ne_top),ENNReal.toReal_sum (fun _ _ => ENNReal.ofReal_ne_top),
        ← Finset.sum_sub_distrib]
      apply Finset.sum_congr rfl; intro j hj
      rw [identify w j (((hel j).mpr (Finset.mem_range.mp hj)).1)]
      simp only [one_mul,neg_one_mul,ENNReal.toReal_ofReal',max_zero_sub_max_neg_zero_eq_self]
    rw [hsum]
    have heq := (he a).2
    change v (Z y r z₀ (T : ℝ).toNNReal w) - v z₀ =
      (∫ s in (0 : ℝ)..(T : ℝ), acc (phase s w)) + ∑ j ∈ Finset.range n, inner ℝ a (recorded w j) at heq
    simpa only [Real.toNNReal_coe] using heq
  let acPath := fun w => ∫ s in (0 : ℝ)..(T : ℝ), acc (phase s w)
  have iac : Integrable acPath P := by
    dsimp only [acPath]; simp only [intervalIntegral.integral_of_le T.coe_nonneg]; exact ia.integral_prod_right
  have eac : (∫ w, acPath w ∂P) = ∫ pt, acc (phase pt.1 pt.2) ∂(σ.prod P) := by
    dsimp only [acPath]; simp only [intervalIntegral.integral_of_le T.coe_nonneg]; exact (integral_prod_symm _ ia).symm
  have iv : Integrable (fun w => v (Z y r z₀ T w)) P :=
    (integrable_map_measure hv.aestronglyMeasurable (hrowM T).aemeasurable).mp (rv T)
  have ij : Integrable sumJ P := ip.sub ineg
  have e := integral_congr_ae path
  change (∫ w, v (Z y r z₀ T w) - v z₀ ∂P) = ∫ w, acPath w + sumJ w ∂P at e
  rw [integral_sub iv (integrable_const _),integral_const,probReal_univ,one_smul,
    integral_add iac ij,eac,eJ] at e
  rw [row v hv,← ti.2,e]
  refine (integral_add ia ib).symm.trans ?_
  exact integral_congr_ae (Filter.Eventually.of_forall (fun pt => hforce (phase pt.1 pt.2)))

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumExpectation
