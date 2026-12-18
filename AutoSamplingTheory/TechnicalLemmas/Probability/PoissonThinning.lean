import Mathlib.MeasureTheory.Integral.IntegralEqImproper
import Mathlib.MeasureTheory.Integral.IntervalIntegral.AbsolutelyContinuousFun
import Mathlib.Probability.Distributions.Exponential
import Mathlib.Probability.ProductMeasure
import Mathlib.Tactic

/-!
# Poisson thinning with a capped rate

The loop of the capped-rate simulation in Section 4.2 of arXiv:2609.06905v1, for a general flow,
jump map and rate. Section 2.1 of that paper recalls the method (Lewis and Shedler). Candidate times
arrive at a fixed rate `L`, and a candidate at the state `z` is accepted with probability
`min 1 (rate z / L)`. The rate does not have to stay below `L`.

Three facts are proved. The loop ends after finitely many passes. The number of candidates, which is
the number of gradient queries, has mean `L` times the length of the time interval. The final state
satisfies the backward equation of the process that jumps at the truncated rate `min (rate z) L`.
-/

namespace AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal
noncomputable section

/-- The first entry and the remaining entries of an independent sequence are independent, and the
remaining entries have the law of the whole sequence. -/
private theorem peel_first {W : Type*} [MeasurableSpace W] (ν : Measure W) [IsProbabilityMeasure ν]
    {F : W → (ℕ → W) → ℝ≥0∞} (hF : Measurable (Function.uncurry F)) :
    ∫⁻ ω, F (ω 0) (fun n => ω (n + 1)) ∂Measure.infinitePi (fun _ : ℕ => ν) =
      ∫⁻ a, ∫⁻ ω, F a ω ∂Measure.infinitePi (fun _ : ℕ => ν) ∂ν := by
  classical
  let Q := Measure.infinitePi fun _ : ℕ => ν
  let cons : W × (ℕ → W) → ℕ → W := fun p n => Nat.casesOn n p.1 p.2
  have hcons : Measurable cons := measurable_pi_lambda _ fun n => by
    cases n with
    | zero => exact measurable_fst
    | succ n => exact (measurable_pi_apply n).comp measurable_snd
  have key : (ν.prod Q).map cons = Q := by
    refine Measure.eq_infinitePi _ fun s t ht => ?_
    obtain ⟨N, hN⟩ : ∃ N, s ⊆ Finset.range (N + 1) :=
      ⟨s.sup id, fun i hi => Finset.mem_range_succ_iff.2 (Finset.le_sup (f := id) hi)⟩
    let t' : ℕ → Set W := fun i => if i ∈ s then t i else univ
    have ht' (i : ℕ) : MeasurableSet (t' i) := by
      by_cases h : i ∈ s <;> simp [t', h, ht i]
    have hset : (s : Set ℕ).pi t = ((Finset.range (N + 1) : Finset ℕ) : Set ℕ).pi t' := by
      ext x
      simp only [mem_pi, Finset.mem_coe]
      constructor
      · intro h i _
        by_cases hi : i ∈ s
        · simpa [t', hi] using h i hi
        · simp [t', hi]
      · intro h i hi
        simpa [t', hi] using h i (hN hi)
    have hpre : cons ⁻¹' ((Finset.range (N + 1) : Finset ℕ) : Set ℕ).pi t' =
        t' 0 ×ˢ ((Finset.range N : Finset ℕ) : Set ℕ).pi fun i => t' (i + 1) := by
      ext p
      simp only [mem_preimage, mem_pi, Finset.mem_coe, Finset.mem_range, mem_prod]
      constructor
      · exact fun h => ⟨h 0 (Nat.succ_pos N), fun i hi => h (i + 1) (Nat.succ_lt_succ hi)⟩
      · rintro ⟨h0, h⟩ i hi
        cases i with
        | zero => exact h0
        | succ i => exact h i (Nat.lt_of_succ_lt_succ hi)
    rw [Measure.map_apply hcons (.pi s.countable_toSet fun i _ => ht i), hset, hpre,
      Measure.prod_prod, Measure.infinitePi_pi _ fun i _ => ht' (i + 1)]
    have hprod : ∏ i ∈ s, ν (t i) = ∏ i ∈ Finset.range (N + 1), ν (t' i) := by
      rw [← Finset.prod_subset hN fun i _ hi => by simp [t', hi]]
      exact Finset.prod_congr rfl fun i hi => by simp [t', hi]
    rw [hprod, Finset.prod_range_succ', mul_comm]
  have hpair : Measurable fun ω : ℕ → W => ((ω 0, fun n => ω (n + 1)) : W × (ℕ → W)) := by fun_prop
  have hF' : Measurable fun ω : ℕ → W => F (ω 0) fun n => ω (n + 1) := hF.comp hpair
  calc _ = ∫⁻ ω, F (ω 0) (fun n => ω (n + 1)) ∂(ν.prod Q).map cons := by rw [key]
    _ = ∫⁻ p, F p.1 p.2 ∂ν.prod Q := lintegral_map hF' hcons
    _ = _ := lintegral_prod _ hF.aemeasurable

/-- The law of a candidate waiting time, as a density on the positive half-line. -/
private theorem lintegral_exp {L : ℝ} {F : ℝ → ℝ≥0∞} (hF : Measurable F) :
    ∫⁻ x, F x ∂expMeasure L = ∫⁻ x in Ioi 0, ENNReal.ofReal (L * Real.exp (-(L * x))) * F x := by
  have hd : Measurable (exponentialPDF L) := (measurable_exponentialPDFReal L).ennreal_ofReal
  change ∫⁻ x, F x ∂volume.withDensity (exponentialPDF L) = _
  rw [lintegral_withDensity_eq_lintegral_mul _ hd hF, ← setLIntegral_congr Ioi_ae_eq_Ici.symm,
    ← lintegral_indicator measurableSet_Ici]
  refine lintegral_congr fun x => ?_
  by_cases hx : 0 ≤ x
  · simp [indicator_of_mem (mem_Ici.2 hx), exponentialPDF_of_nonneg hx]
  · rw [indicator_of_notMem (by simpa using hx), Pi.mul_apply, exponentialPDF_of_neg (not_le.1 hx),
      zero_mul]

/-- Splitting the integral over a waiting time at the remaining time `D`. -/
private theorem lintegral_exp_split {L D : ℝ} (hL : 0 < L) (hD : 0 ≤ D) {F : ℝ → ℝ≥0∞}
    (hF : Measurable F) {C : ℝ≥0∞} (hC : ∀ x, D ≤ x → F x = C) :
    ∫⁻ x, F x ∂expMeasure L =
      (∫⁻ x in Ioc 0 D, ENNReal.ofReal (L * Real.exp (-(L * x))) * F x) +
        ENNReal.ofReal (Real.exp (-(L * D))) * C := by
  have hd : Measurable fun x : ℝ => ENNReal.ofReal (L * Real.exp (-(L * x))) := by fun_prop
  rw [lintegral_exp hF, ← Ioc_union_Ioi_eq_Ioi hD,
    lintegral_union measurableSet_Ioi (Ioc_disjoint_Ioi le_rfl)]
  congr 1
  rw [setLIntegral_congr_fun measurableSet_Ioi (g := fun x =>
      ENNReal.ofReal (L * Real.exp (-(L * x))) * C) fun x hx => by
    simp only [hC x (le_of_lt hx)], lintegral_mul_const _ hd]
  congr 1
  have hder (x : ℝ) : HasDerivAt (fun x => -Real.exp (-(L * x))) (L * Real.exp (-(L * x))) x := by
    have h := (((hasDerivAt_id' x).const_mul L).neg.exp).neg
    exact h.congr_deriv (by change -(Real.exp (-(L * x)) * -(L * 1)) = _; ring)
  have hlim : Filter.Tendsto (fun x => -Real.exp (-(L * x))) Filter.atTop (nhds 0) := by
    simpa using (Real.tendsto_exp_neg_atTop_nhds_zero.comp
      (Filter.tendsto_id.const_mul_atTop hL)).neg
  have hcont : ContinuousWithinAt (fun x => -Real.exp (-(L * x))) (Ici D) D :=
    (hder D).continuousAt.continuousWithinAt
  have hi := integrableOn_Ioi_deriv_of_nonneg hcont (fun x _ => hder x) (fun x _ => by positivity) hlim
  have hv := integral_Ioi_of_hasDerivAt_of_nonneg hcont (fun x _ => hder x)
    (fun x _ => by positivity) hlim
  rw [← ofReal_integral_eq_lintegral_ofReal hi (ae_of_all _ fun x => by positivity), hv]
  congr 1
  ring

/-- The candidate arrives within time `D` with probability `1 - exp (-L D)`. -/
private theorem exp_clock {L D : ℝ} (hL : 0 < L) (hD : 0 ≤ D) :
    ∫⁻ x in Ioc 0 D, ENNReal.ofReal (L * Real.exp (-(L * x))) = ENNReal.ofReal (1 - Real.exp (-(L * D))) := by
  have := isProbabilityMeasure_expMeasure hL
  have h := lintegral_exp_split hL hD (F := fun _ => 1) measurable_const (C := 1) fun _ _ => rfl
  simp only [lintegral_one, measure_univ, mul_one] at h
  rw [ENNReal.ofReal_sub _ (Real.exp_pos _).le, ENNReal.ofReal_one, h,
    ENNReal.add_sub_cancel_right ENNReal.ofReal_ne_top]

/-- The identity `P (u < D) + L E (D - u)₊ = L D` for an exponential time `u` of rate `L`. -/
private theorem exp_clock_balance {L D : ℝ} (hL : 0 < L) (hD : 0 ≤ D) :
    ∫⁻ x in Ioc 0 D, ENNReal.ofReal (L * Real.exp (-(L * x))) * (1 + ENNReal.ofReal (L * (D - x))) =
      ENNReal.ofReal (L * D) := by
  have e : ∫⁻ x in Ioc 0 D, ENNReal.ofReal (L * Real.exp (-(L * x))) * (1 + ENNReal.ofReal (L * (D - x))) =
      ∫⁻ x in Ioc 0 D, ENNReal.ofReal (L * Real.exp (-(L * x)) * (1 + L * (D - x))) := by
    refine setLIntegral_congr_fun measurableSet_Ioc fun x hx => ?_
    have h : 0 ≤ L * (D - x) := mul_nonneg hL.le (sub_nonneg.2 hx.2)
    rw [ENNReal.ofReal_mul (p := L * Real.exp (-(L * x))) (by positivity),
      ENNReal.ofReal_add zero_le_one h, ENNReal.ofReal_one]
  have hder (x : ℝ) : HasDerivAt (fun x => -((D - x) * (L * Real.exp (-(L * x)))))
      (L * Real.exp (-(L * x)) * (1 + L * (D - x))) x := by
    have h1 : HasDerivAt (fun x => D - x) (-1) x := (hasDerivAt_id' x).const_sub D
    have h2 := (((hasDerivAt_id' x).const_mul L).neg.exp).const_mul L
    exact (h1.mul h2).neg.congr_deriv (by
      change -(-1 * (L * Real.exp (-(L * x))) + (D - x) * (L * (Real.exp (-(L * x)) * -(L * 1)))) = _
      ring)
  have hint : IntervalIntegrable (fun x => L * Real.exp (-(L * x)) * (1 + L * (D - x))) volume 0 D :=
    (by fun_prop : Continuous fun x => L * Real.exp (-(L * x)) * (1 + L * (D - x))).intervalIntegrable _ _
  rw [e, ← ofReal_integral_eq_lintegral_ofReal
    ((intervalIntegrable_iff_integrableOn_Ioc_of_le hD).1 hint)
    ((ae_restrict_mem measurableSet_Ioc).mono fun x hx => by
      have : 0 ≤ D - x := sub_nonneg.2 hx.2
      simp only [Pi.zero_apply]; positivity),
    ← intervalIntegral.integral_of_le hD,
    intervalIntegral.integral_eq_sub_of_hasDerivAt (fun x _ => hder x) hint]
  congr 1
  simp; ring

/-- The renewal equation of the candidate clock in differential form. If `g` at time `v` is the
average of the final value `C` and of `H` at the next candidate time, then `g' = L (g - H)`. -/
private theorem renewal_to_backward {L s T : ℝ} (hL : 0 < L) {g H : ℝ → ℝ≥0∞} {C : ℝ≥0∞}
    (hg : Measurable g) (hH : Measurable H) (hg1 : ∀ v, g v ≤ 1) (hH1 : ∀ v, H v ≤ 1) (hC : C ≤ 1)
    (h : ∀ v ∈ Icc s T, g v = (∫⁻ y in Ioc v T, ENNReal.ofReal (L * Real.exp (-(L * (y - v)))) * H y)
      + ENNReal.ofReal (Real.exp (-(L * (T - v)))) * C) {t : ℝ} (hst : s ≤ t) (htT : t ≤ T) :
    g s + ∫⁻ v in Ioc s t, ENNReal.ofReal L * g v = g t + ∫⁻ v in Ioc s t, ENNReal.ofReal L * H v := by
  -- Everything is bounded, so the statement can be proved for real-valued functions.
  have fin {k : ℝ → ℝ≥0∞} (h1 : ∀ v, k v ≤ 1) (v : ℝ) : k v ≠ ∞ := ne_top_of_le_ne_top ENNReal.one_ne_top (h1 v)
  have bound {k : ℝ → ℝ≥0∞} (h1 : ∀ v, k v ≤ 1) (v : ℝ) : (k v).toReal ≤ 1 :=
    ENNReal.toReal_le_of_le_ofReal zero_le_one (by simpa using h1 v)
  have loc {k : ℝ → ℝ≥0∞} (hk : Measurable k) (h1 : ∀ v, k v ≤ 1) {w : ℝ → ℝ} (hw : Continuous w)
      (a b : ℝ) : IntervalIntegrable (fun v => w v * (k v).toReal) volume a b := by
    have h1' : IntervalIntegrable (fun v => (k v).toReal) volume a b := by
      refine (intervalIntegrable_const (c := (1 : ℝ))).mono_fun hk.ennreal_toReal.aestronglyMeasurable ?_
      exact ae_of_all _ fun v => by
        dsimp only
        rw [Real.norm_of_nonneg ENNReal.toReal_nonneg, norm_one]; exact bound h1 v
    exact h1'.continuousOn_mul hw.continuousOn
  have conv {k : ℝ → ℝ≥0∞} (hk : Measurable k) (h1 : ∀ v, k v ≤ 1) {w : ℝ → ℝ} (hw : Continuous w)
      (hw0 : ∀ v, 0 ≤ w v) {a b : ℝ} (hab : a ≤ b) :
      ∫⁻ v in Ioc a b, ENNReal.ofReal (w v) * k v = ENNReal.ofReal (∫ v in a..b, w v * (k v).toReal) := by
    rw [intervalIntegral.integral_of_le hab, ofReal_integral_eq_lintegral_ofReal
      ((intervalIntegrable_iff_integrableOn_Ioc_of_le hab).1 (loc hk h1 hw a b))
      (ae_of_all _ fun v => mul_nonneg (hw0 v) ENNReal.toReal_nonneg)]
    refine lintegral_congr fun v => ?_
    rw [ENNReal.ofReal_mul (hw0 v), ENNReal.ofReal_toReal (fin h1 v)]
  let c := C.toReal
  let m : ℝ → ℝ := fun v => L * Real.exp (-(L * v)) * (H v).toReal
  let G : ℝ → ℝ := fun v => Real.exp (-(L * T)) * c + ∫ y in v..T, m y
  have hm (a b : ℝ) : IntervalIntegrable m volume a b := loc hH hH1 (by fun_prop) a b
  have hgG (v : ℝ) (hv : v ∈ Icc s T) : (g v).toReal = Real.exp (L * v) * G v := by
    have hcC : C = ENNReal.ofReal c := (ENNReal.ofReal_toReal (ne_top_of_le_ne_top ENNReal.one_ne_top hC)).symm
    rw [h v hv, conv hH hH1 (w := fun y => L * Real.exp (-(L * (y - v)))) (by fun_prop)
      (fun y => by positivity) hv.2, hcC, ← ENNReal.ofReal_mul (Real.exp_pos _).le,
      ← ENNReal.ofReal_add (intervalIntegral.integral_nonneg hv.2 fun y _ => by positivity)
        (mul_nonneg (Real.exp_pos _).le ENNReal.toReal_nonneg),
      ENNReal.toReal_ofReal (add_nonneg (intervalIntegral.integral_nonneg hv.2 fun y _ => by positivity)
        (mul_nonneg (Real.exp_pos _).le ENNReal.toReal_nonneg))]
    have e1 : ∫ y in v..T, L * Real.exp (-(L * (y - v))) * (H y).toReal =
        Real.exp (L * v) * ∫ y in v..T, m y := by
      rw [← intervalIntegral.integral_const_mul]
      refine intervalIntegral.integral_congr fun y _ => ?_
      have e : Real.exp (-(L * (y - v))) = Real.exp (L * v) * Real.exp (-(L * y)) := by
        rw [← Real.exp_add]; ring_nf
      simp only [m, e]; ring
    have e2 : Real.exp (-(L * (T - v))) = Real.exp (L * v) * Real.exp (-(L * T)) := by
      rw [← Real.exp_add]; ring_nf
    rw [e1, e2]
    simp only [G]; ring
  have hsT : s ≤ T := hst.trans htT
  -- Integration by parts for the absolutely continuous function `G`.
  have hGac : AbsolutelyContinuousOnInterval G s t := by
    have h1 := ((hm s t).absolutelyContinuousOnInterval_intervalIntegral left_mem_uIcc).neg
    have h2 : AbsolutelyContinuousOnInterval
        (fun _ : ℝ => Real.exp (-(L * T)) * c + ∫ y in s..T, m y) s t :=
      (contDiffOn_const (n := 1)).absolutelyContinuousOnInterval
    have e : G = fun v => (Real.exp (-(L * T)) * c + ∫ y in s..T, m y) + -(∫ y in s..v, m y) := by
      funext v
      have := intervalIntegral.integral_add_adjacent_intervals (hm s v) (hm v T)
      simp only [G]; linarith
    rw [e]
    exact h2.add h1
  have hE1 : ContDiffOn ℝ 1 (fun v => Real.exp (L * v)) (uIcc s t) := by fun_prop
  have hEac := hE1.absolutelyContinuousOnInterval
  have hGd : ∀ᵐ v, v ∈ uIoc s t → deriv G v = -m v := by
    filter_upwards [(hm s T).ae_hasDerivAt_integral] with v hv hmem
    have hmem' : v ∈ uIcc s T := by
      rw [uIoc_of_le hst] at hmem
      exact uIcc_of_le hsT ▸ ⟨hmem.1.le, hmem.2.trans htT⟩
    have h1 := (hv hmem' T right_mem_uIcc).neg.const_add (Real.exp (-(L * T)) * c)
    have e : G = fun v => Real.exp (-(L * T)) * c + -(∫ y in T..v, m y) := by
      funext v; rw [← intervalIntegral.integral_symm]
    rw [e]
    exact h1.deriv
  have hEd (v : ℝ) : deriv (fun v => Real.exp (L * v)) v = L * Real.exp (L * v) := by
    have h := (((hasDerivAt_id' v).const_mul L).exp).deriv
    rw [h]; ring
  have parts := hEac.integral_deriv_mul_eq_sub hGac
  have real : (∫ v in s..t, L * (g v).toReal) - ∫ v in s..t, L * (H v).toReal =
      (g t).toReal - (g s).toReal := by
    rw [hgG s ⟨le_rfl, hsT⟩, hgG t ⟨hst, htT⟩, ← parts,
      ← intervalIntegral.integral_sub (loc hg hg1 continuous_const s t) (loc hH hH1 continuous_const s t)]
    refine intervalIntegral.integral_congr_ae ?_
    filter_upwards [hGd] with v hv hmem
    have hmem' : v ∈ Icc s T := by
      rw [uIoc_of_le hst] at hmem; exact ⟨hmem.1.le, hmem.2.trans htT⟩
    have e : Real.exp (L * v) * m v = L * (H v).toReal := by
      have e1 : Real.exp (L * v) * Real.exp (-(L * v)) = 1 := by rw [← Real.exp_add]; simp
      calc _ = L * (Real.exp (L * v) * Real.exp (-(L * v))) * (H v).toReal := by simp only [m]; ring
        _ = _ := by rw [e1, mul_one]
    rw [hgG v hmem', hv hmem, hEd]
    linear_combination e
  have hp {k : ℝ → ℝ≥0∞} : 0 ≤ ∫ v in s..t, L * (k v).toReal :=
    intervalIntegral.integral_nonneg hst fun v _ => mul_nonneg hL.le ENNReal.toReal_nonneg
  rw [conv hg hg1 continuous_const (fun _ => hL.le) hst, conv hH hH1 continuous_const (fun _ => hL.le) hst,
    ← ENNReal.ofReal_toReal (fin hg1 s), ← ENNReal.ofReal_toReal (fin hg1 t),
    ← ENNReal.ofReal_add ENNReal.toReal_nonneg hp, ← ENNReal.ofReal_add ENNReal.toReal_nonneg hp]
  congr 1
  linarith

/-- Reading a sequence of measurable functions at the first index with a given property. -/
private theorem measurable_at_first {A Y : Type*} [MeasurableSpace A] [MeasurableSpace Y]
    {D : ℕ → Set A} (hD : ∀ n, MeasurableSet (D n)) {F : ℕ → A → Y} (hF : ∀ n, Measurable (F n)) :
    Measurable fun a => F (sInf {n | a ∈ D n}) a := by
  have hN : Measurable fun a => sInf {n | a ∈ D n} := by
    refine measurable_of_Iic fun m => ?_
    have e : (fun a => sInf {n | a ∈ D n}) ⁻¹' Iic m =
        (⋃ n ∈ Finset.range (m + 1), D n) ∪ ⋂ n, (D n)ᶜ := by
      ext a
      simp only [mem_preimage, mem_Iic, mem_union, mem_iUnion, Finset.mem_range, mem_iInter,
        mem_compl_iff, exists_prop, Nat.lt_succ_iff]
      constructor
      · intro h
        by_cases hex : ∃ n, a ∈ D n
        · exact Or.inl ⟨_, h, Nat.sInf_mem (s := {n | a ∈ D n}) hex⟩
        · exact Or.inr (not_exists.1 hex)
      · rintro (⟨n, hn, ha⟩ | h)
        · exact (Nat.sInf_le (s := {n | a ∈ D n}) ha).trans hn
        · have e : {n | a ∈ D n} = ∅ := eq_empty_iff_forall_notMem.2 h
          simp only [e, Nat.sInf_empty, zero_le]
    rw [e]
    exact (Finset.measurableSet_biUnion _ fun n _ => hD n).union (.iInter fun n => (hD n).compl)
  exact (measurable_from_prod_countable_left hF : Measurable fun p : A × ℕ => F p.2 p.1).comp
    (measurable_id.prodMk hN)

section loop
variable {Θ X : Type*} (Φ : Θ → ℝ → X → X) (S : Θ → X → X) (rate : Θ → X → ℝ) (L T : ℝ)

/-- One pass through the loop. The state consists of the time, the phase point and the number of
queries made so far; `a` holds the candidate waiting time and the acceptance variable. -/
private def onePass (θ : Θ) (a : ℝ × ℝ) (s : ℝ × X × ℕ) : ℝ × X × ℕ :=
  if s.1 < T then
    let u := min a.1 (T - s.1)
    let z := Φ θ u s.2.1
    if s.1 + u < T then
      (s.1 + u, if a.2 ≤ min 1 (rate θ z / L) then S θ z else z, s.2.2 + 1)
    else (s.1 + u, z, s.2.2)
  else s

/-- The state after `n` passes. -/
private def loop (θ : Θ) (s : ℝ × X × ℕ) (ω : ℕ → ℝ × ℝ) (n : ℕ) : ℝ × X × ℕ :=
  Nat.rec s (fun k r => onePass Φ S rate L T θ (ω k) r) n

/-- The state after the first pass that reaches the final time. -/
private def run (θ : Θ) (s : ℝ × X × ℕ) (ω : ℕ → ℝ × ℝ) : ℝ × X × ℕ :=
  loop Φ S rate L T θ s ω (sInf {n | T ≤ (loop Φ S rate L T θ s ω n).1})

variable {Φ S rate L T} {θ : Θ}

private theorem pass_done {s : ℝ × X × ℕ} (h : T ≤ s.1) (a : ℝ × ℝ) :
    onePass Φ S rate L T θ a s = s := if_neg (not_lt.2 h)

private theorem pass_time {s : ℝ × X × ℕ} (h : s.1 < T) (a : ℝ × ℝ) :
    (onePass Φ S rate L T θ a s).1 = s.1 + min a.1 (T - s.1) := by
  unfold onePass
  rw [if_pos h]
  dsimp only
  split_ifs <;> rfl

private theorem pass_time_le {s : ℝ × X × ℕ} (h : s.1 ≤ T) (a : ℝ × ℝ) :
    (onePass Φ S rate L T θ a s).1 ≤ T := by
  rcases h.lt_or_eq with h | h
  · rw [pass_time h]
    linarith [min_le_right a.1 (T - s.1)]
  · rw [pass_done h.ge]; exact h.le

private theorem loop_front (s : ℝ × X × ℕ) (ω : ℕ → ℝ × ℝ) (n : ℕ) :
    loop Φ S rate L T θ s ω (n + 1) =
      loop Φ S rate L T θ (onePass Φ S rate L T θ (ω 0) s) (fun k => ω (k + 1)) n := by
  induction n with
  | zero => rfl
  | succ n ih => exact congrArg (onePass Φ S rate L T θ (ω (n + 1))) ih

private theorem loop_stays {s : ℝ × X × ℕ} {ω : ℕ → ℝ × ℝ} {m n : ℕ} (hmn : m ≤ n)
    (h : T ≤ (loop Φ S rate L T θ s ω m).1) :
    loop Φ S rate L T θ s ω n = loop Φ S rate L T θ s ω m := by
  induction n, hmn using Nat.le_induction with
  | base => rfl
  | succ n _ ih =>
    change onePass Φ S rate L T θ (ω n) (loop Φ S rate L T θ s ω n) = _
    rw [ih, pass_done h]

/-- The final state can be read off after any number of passes that reaches the final time. -/
private theorem run_eq {s : ℝ × X × ℕ} {ω : ℕ → ℝ × ℝ} {n : ℕ}
    (h : T ≤ (loop Φ S rate L T θ s ω n).1) :
    run Φ S rate L T θ s ω = loop Φ S rate L T θ s ω n :=
  (loop_stays (Nat.sInf_le h) (Nat.sInf_mem (s := {n | T ≤ (loop Φ S rate L T θ s ω n).1}) ⟨n, h⟩)).symm

private theorem run_front {s : ℝ × X × ℕ} {ω : ℕ → ℝ × ℝ}
    (h : ∃ n, T ≤ (loop Φ S rate L T θ s ω n).1) :
    run Φ S rate L T θ s ω =
      run Φ S rate L T θ (onePass Φ S rate L T θ (ω 0) s) (fun k => ω (k + 1)) := by
  obtain ⟨n, hn⟩ := h
  have h1 : T ≤ (loop Φ S rate L T θ s ω (n + 1)).1 := by rwa [loop_stays n.le_succ hn]
  rw [run_eq h1, run_eq (loop_front s ω n ▸ h1), loop_front]

/-- The number of earlier queries is only carried along. -/
private theorem loop_counter (t : ℝ) (z : X) (k : ℕ) (ω : ℕ → ℝ × ℝ) (n : ℕ) :
    loop Φ S rate L T θ (t, z, k) ω n = ((loop Φ S rate L T θ (t, z, 0) ω n).1,
      (loop Φ S rate L T θ (t, z, 0) ω n).2.1, k + (loop Φ S rate L T θ (t, z, 0) ω n).2.2) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change onePass Φ S rate L T θ (ω n) (loop Φ S rate L T θ (t, z, k) ω n) =
      ((onePass Φ S rate L T θ (ω n) (loop Φ S rate L T θ (t, z, 0) ω n)).1,
        (onePass Φ S rate L T θ (ω n) (loop Φ S rate L T θ (t, z, 0) ω n)).2.1,
        k + (onePass Φ S rate L T θ (ω n) (loop Φ S rate L T θ (t, z, 0) ω n)).2.2)
    rw [ih]
    generalize loop Φ S rate L T θ (t, z, 0) ω n = r
    unfold onePass
    dsimp only
    split_ifs <;> simp only [add_assoc]

private theorem run_counter (t : ℝ) (z : X) (k : ℕ) (ω : ℕ → ℝ × ℝ) :
    (run Φ S rate L T θ (t, z, k) ω).2.1 = (run Φ S rate L T θ (t, z, 0) ω).2.1 := by
  have e : {n | T ≤ (loop Φ S rate L T θ (t, z, k) ω n).1} =
      {n | T ≤ (loop Φ S rate L T θ (t, z, 0) ω n).1} := by
    ext n; simp only [mem_ofPred_eq, loop_counter t z k]
  unfold run
  rw [e, loop_counter t z k]

variable [MeasurableSpace Θ] [MeasurableSpace X]

private theorem measurable_pass (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2) :
    Measurable fun a : Θ × (ℝ × ℝ) × (ℝ × X × ℕ) => onePass Φ S rate L T a.1 a.2.1 a.2.2 := by
  have ht : Measurable fun a : Θ × (ℝ × ℝ) × (ℝ × X × ℕ) => a.2.2.1 := by fun_prop
  have hu : Measurable fun a : Θ × (ℝ × ℝ) × (ℝ × X × ℕ) => min a.2.1.1 (T - a.2.2.1) := by fun_prop
  have hz : Measurable fun a : Θ × (ℝ × ℝ) × (ℝ × X × ℕ) =>
      Φ a.1 (min a.2.1.1 (T - a.2.2.1)) a.2.2.2.1 :=
    hΦ.comp (measurable_fst.prodMk (hu.prodMk (by fun_prop)))
  have hSz := hS.comp (measurable_fst.prodMk hz)
  have hrz := hr.comp (measurable_fst.prodMk hz)
  refine Measurable.ite (measurableSet_lt ht measurable_const) ?_ (by fun_prop)
  refine Measurable.ite (measurableSet_lt (ht.add hu) measurable_const) ?_ ?_
  · refine (ht.add hu).prodMk (Measurable.prodMk ?_ (by fun_prop))
    exact Measurable.ite (measurableSet_le (by fun_prop) (measurable_const.min (hrz.div_const L))) hSz hz
  · exact (ht.add hu).prodMk (hz.prodMk (by fun_prop))

private theorem measurable_loop (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2) (n : ℕ) :
    Measurable fun a : (Θ × ℝ × X × ℕ) × (ℕ → ℝ × ℝ) => loop Φ S rate L T a.1.1 a.1.2 a.2 n := by
  induction n with
  | zero => exact measurable_fst.snd
  | succ n ih =>
    exact (measurable_pass hΦ hS hr).comp
      (measurable_fst.fst.prodMk (((measurable_pi_apply n).comp measurable_snd).prodMk ih))

private theorem measurable_run (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2) :
    Measurable fun a : (Θ × ℝ × X × ℕ) × (ℕ → ℝ × ℝ) => run Φ S rate L T a.1.1 a.1.2 a.2 := by
  have hl := measurable_loop (L := L) (T := T) hΦ hS hr
  exact measurable_at_first (fun n => measurableSet_le measurable_const (hl n).fst) hl

/-- The law of one candidate: an exponential waiting time and an independent uniform variable. -/
private def candidate (L : ℝ) : Measure (ℝ × ℝ) := (expMeasure L).prod (volume.restrict (Icc 0 1))

private theorem uniform_prob : IsProbabilityMeasure (volume.restrict (Icc (0 : ℝ) 1)) :=
  ⟨by simp⟩

private theorem candidate_prob (hL : 0 < L) : IsProbabilityMeasure (candidate L) := by
  have := isProbabilityMeasure_expMeasure hL
  have := uniform_prob
  unfold candidate; infer_instance

/-- Accepting with probability `p` mixes the two outcomes with weights `p` and `1 - p`. -/
private theorem uniform_split {p : ℝ} (h0 : 0 ≤ p) (h1 : p ≤ 1) (A B : ℝ≥0∞) :
    ∫⁻ y in Icc (0 : ℝ) 1, (if y ≤ p then A else B) = ENNReal.ofReal p * A + ENNReal.ofReal (1 - p) * B := by
  have e : (Icc (0 : ℝ) 1) = Icc 0 p ∪ Ioc p 1 := (Icc_union_Ioc_eq_Icc h0 h1).symm
  have hd : Disjoint (Icc 0 p) (Ioc p 1) :=
    disjoint_left.2 fun x hx hx' => absurd hx.2 (not_le.2 hx'.1)
  rw [e, lintegral_union measurableSet_Ioc hd,
    setLIntegral_congr_fun measurableSet_Icc (g := fun _ => A) fun y hy => if_pos hy.2,
    setLIntegral_congr_fun measurableSet_Ioc (g := fun _ => B) fun y hy => if_neg (not_le.2 hy.1)]
  simp [mul_comm]

omit [MeasurableSpace Θ] [MeasurableSpace X] in
private theorem accept_weight (hL : 0 < L) (hpos : ∀ θ z, 0 ≤ rate θ z) (z : X) :
    0 ≤ min 1 (rate θ z / L) ∧ min 1 (rate θ z / L) ≤ 1 :=
  ⟨le_min zero_le_one (div_nonneg (hpos θ z) hL.le), min_le_left _ _⟩

/-- The average over one pass. Either a candidate comes before the final time, and it is accepted
or rejected, or the pass ends at the final time. -/
private theorem one_pass_mean (hL : 0 < L) (hpos : ∀ θ z, 0 ≤ rate θ z)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2)
    {F : ℝ × X × ℕ → ℝ≥0∞} (hF : Measurable F) {t : ℝ} (ht : t < T) (z : X) (k : ℕ) :
    ∫⁻ a, F (onePass Φ S rate L T θ a (t, z, k)) ∂candidate L =
      (∫⁻ x in Ioc 0 (T - t), ENNReal.ofReal (L * Real.exp (-(L * x))) *
        (ENNReal.ofReal (min 1 (rate θ (Φ θ x z) / L)) * F (t + x, S θ (Φ θ x z), k + 1) +
          ENNReal.ofReal (1 - min 1 (rate θ (Φ θ x z) / L)) * F (t + x, Φ θ x z, k + 1))) +
      ENNReal.ofReal (Real.exp (-(L * (T - t)))) * F (T, Φ θ (T - t) z, k) := by
  have := isProbabilityMeasure_expMeasure hL
  have := uniform_prob
  have hm : Measurable fun a : ℝ × ℝ => F (onePass Φ S rate L T θ a (t, z, k)) :=
    hF.comp ((measurable_pass (L := L) (T := T) hΦ hS hr).comp
      (measurable_const.prodMk (measurable_id.prodMk measurable_const)))
  have hD : 0 < T - t := sub_pos.2 ht
  unfold candidate
  rw [lintegral_prod _ hm.aemeasurable, lintegral_exp_split hL hD.le hm.lintegral_prod_right'
    (C := F (T, Φ θ (T - t) z, k)) fun x hx => ?_]
  · congr 1
    rw [← setLIntegral_congr (Ioo_ae_eq_Ioc (a := (0 : ℝ)) (b := T - t)),
      ← setLIntegral_congr (Ioo_ae_eq_Ioc (a := (0 : ℝ)) (b := T - t))]
    refine setLIntegral_congr_fun measurableSet_Ioo fun x hx => ?_
    congr 1
    obtain ⟨h0, h1⟩ := accept_weight (θ := θ) hL hpos (Φ θ x z)
    rw [← uniform_split h0 h1]
    refine lintegral_congr fun y => ?_
    have e1 : min x (T - t) = x := min_eq_left hx.2.le
    have e2 : t + x < T := by linarith [hx.2]
    unfold onePass
    simp only [if_pos ht, e1, if_pos e2]
    split_ifs <;> rfl
  · have e1 : min x (T - t) = T - t := min_eq_right hx
    have e (y : ℝ) : onePass Φ S rate L T θ (x, y) (t, z, k) = (T, Φ θ (T - t) z, k) := by
      unfold onePass
      simp only [if_pos ht, e1, add_sub_cancel, lt_irrefl, if_false]
    simp only [e]
    simp

private theorem mix_le {p : ℝ} (h0 : 0 ≤ p) (h1 : p ≤ 1) {A B C : ℝ≥0∞} (hA : A ≤ C) (hB : B ≤ C) :
    ENNReal.ofReal p * A + ENNReal.ofReal (1 - p) * B ≤ C := by
  calc _ ≤ ENNReal.ofReal p * C + ENNReal.ofReal (1 - p) * C := by gcongr
    _ = C := by rw [← add_mul, ← ENNReal.ofReal_add h0 (sub_nonneg.2 h1)]; simp

/-- The first pass uses the first candidate; the rest of the loop uses the remaining ones. -/
private theorem stream_front (hL : 0 < L)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2)
    {G : (ℝ × X × ℕ) × (ℕ → ℝ × ℝ) → ℝ≥0∞} (hG : Measurable G) (s : ℝ × X × ℕ) :
    ∫⁻ ω, G (onePass Φ S rate L T θ (ω 0) s, fun k => ω (k + 1))
        ∂Measure.infinitePi (fun _ : ℕ => candidate L) =
      ∫⁻ a, ∫⁻ ω, G (onePass Φ S rate L T θ a s, ω)
        ∂Measure.infinitePi (fun _ : ℕ => candidate L) ∂candidate L := by
  have := candidate_prob hL
  have hp : Measurable fun q : (ℝ × ℝ) × (ℕ → ℝ × ℝ) => (onePass Φ S rate L T θ q.1 s, q.2) :=
    ((measurable_pass (L := L) (T := T) hΦ hS hr).comp
      (measurable_const.prodMk (measurable_fst.prodMk measurable_const))).prodMk measurable_snd
  exact peel_first (candidate L) (F := fun a ω => G (onePass Φ S rate L T θ a s, ω)) (hG.comp hp)

/-- A pass ends at the final time with probability at least `exp (-L (T - t₀))`. A bounded weight
of the time that vanishes at the final time therefore decays geometrically in the mean. -/
private theorem still_running (hL : 0 < L) (hpos : ∀ θ z, 0 ≤ rate θ z)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2)
    {w : ℝ → ℝ≥0∞} (hw : Measurable w) (hw0 : ∀ t, T ≤ t → w t = 0) {t₀ : ℝ} {C : ℝ≥0∞}
    (hwC : ∀ t, t₀ ≤ t → w t ≤ C) (n : ℕ) : ∀ s : ℝ × X × ℕ, t₀ ≤ s.1 →
      ∫⁻ ω, w (loop Φ S rate L T θ s ω n).1 ∂Measure.infinitePi (fun _ : ℕ => candidate L) ≤
        ENNReal.ofReal (1 - Real.exp (-(L * (T - t₀)))) ^ n * C := by
  have := candidate_prob hL
  let Q := Measure.infinitePi fun _ : ℕ => candidate L
  have hdone (n : ℕ) {s : ℝ × X × ℕ} (hs : T ≤ s.1) :
      ∫⁻ ω, w (loop Φ S rate L T θ s ω n).1 ∂Q = 0 := by
    have e (ω : ℕ → ℝ × ℝ) : loop Φ S rate L T θ s ω n = s := loop_stays (Nat.zero_le n) hs
    simp only [e, hw0 _ hs, lintegral_zero]
  induction n with
  | zero =>
    intro s hs
    refine (lintegral_mono (g := fun _ => C) fun ω => hwC _ hs).trans ?_
    simp
  | succ n ih =>
    intro s hs
    let G : (ℝ × X × ℕ) × (ℕ → ℝ × ℝ) → ℝ≥0∞ := fun p => w (loop Φ S rate L T θ p.1 p.2 n).1
    have hG : Measurable G := hw.comp ((measurable_loop (L := L) (T := T) hΦ hS hr n).comp
      ((measurable_const.prodMk measurable_fst).prodMk measurable_snd)).fst
    have hF : Measurable fun s => ∫⁻ ω, G (s, ω) ∂Q := hG.lintegral_prod_right'
    have hstep : ∫⁻ ω, w (loop Φ S rate L T θ s ω (n + 1)).1 ∂Q =
        ∫⁻ a, ∫⁻ ω, G (onePass Φ S rate L T θ a s, ω) ∂Q ∂candidate L := by
      rw [← stream_front hL hΦ hS hr hG]
      simp only [loop_front, G, Q]
    obtain ⟨t, z, k⟩ := s
    change t₀ ≤ t at hs
    refine hstep.trans_le ?_
    rcases lt_or_ge t T with ht | ht
    · rw [one_pass_mean hL hpos hΦ hS hr hF ht z k, hdone n (s := (T, _, k)) le_rfl, mul_zero, add_zero]
      calc _ ≤ ∫⁻ x in Ioc 0 (T - t), ENNReal.ofReal (L * Real.exp (-(L * x))) *
              (ENNReal.ofReal (1 - Real.exp (-(L * (T - t₀)))) ^ n * C) := by
            refine setLIntegral_mono' measurableSet_Ioc fun x hx => ?_
            gcongr
            obtain ⟨h0, h1⟩ := accept_weight (θ := θ) hL hpos (Φ θ x z)
            have hx' : t₀ ≤ t + x := hs.trans (le_add_of_nonneg_right hx.1.le)
            exact mix_le h0 h1 (ih _ hx') (ih _ hx')
        _ = ENNReal.ofReal (1 - Real.exp (-(L * (T - t)))) *
              (ENNReal.ofReal (1 - Real.exp (-(L * (T - t₀)))) ^ n * C) := by
            rw [lintegral_mul_const _ (by fun_prop), exp_clock hL (sub_nonneg.2 ht.le)]
        _ ≤ _ := by
            rw [pow_succ', mul_assoc]
            gcongr
    · simp only [pass_done (s := (t, z, k)) ht]
      rw [hdone n (s := (t, z, k)) ht]
      simp

/-- The loop reaches the final time after finitely many passes. -/
private theorem terminates (hL : 0 < L) (hpos : ∀ θ z, 0 ≤ rate θ z)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2)
    (s : ℝ × X × ℕ) : ∀ᵐ ω ∂Measure.infinitePi (fun _ : ℕ => candidate L),
      ∃ n, T ≤ (loop Φ S rate L T θ s ω n).1 := by
  have := candidate_prob hL
  let Q := Measure.infinitePi fun _ : ℕ => candidate L
  have hm (n : ℕ) : MeasurableSet {ω | (loop Φ S rate L T θ s ω n).1 < T} := by
    have h := (measurable_loop (L := L) (T := T) hΦ hS hr n).comp
      ((measurable_const (a := (θ, s))).prodMk (measurable_id (α := ℕ → ℝ × ℝ)))
    exact measurableSet_lt (f := fun ω => (loop Φ S rate L T θ s ω n).1) h.fst measurable_const
  have hb (n : ℕ) : Q {ω | (loop Φ S rate L T θ s ω n).1 < T} ≤
      ENNReal.ofReal (1 - Real.exp (-(L * (T - s.1)))) ^ n := by
    have h := still_running (θ := θ) hL hpos hΦ hS hr (w := (Iio T).indicator 1) (t₀ := s.1) (C := 1)
      (measurable_one.indicator measurableSet_Iio) (fun t ht => indicator_of_notMem (by simpa using ht) _)
      (fun t _ => indicator_le_self' (fun _ _ => zero_le_one) t) n s le_rfl
    rw [mul_one] at h
    refine le_trans (le_of_eq ?_) h
    rw [← lintegral_indicator_one (hm n)]
    rfl
  have hq : ENNReal.ofReal (1 - Real.exp (-(L * (T - s.1)))) < 1 := by
    rw [← ENNReal.ofReal_one]
    exact (ENNReal.ofReal_lt_ofReal_iff one_pos).2 (by linarith [Real.exp_pos (-(L * (T - s.1)))])
  have h0 : Q (⋂ n, {ω | (loop Φ S rate L T θ s ω n).1 < T}) = 0 := by
    refine le_antisymm (ge_of_tendsto' (ENNReal.tendsto_pow_atTop_nhds_zero_of_lt_one hq) fun n => ?_)
      (zero_le)
    exact (measure_mono (iInter_subset _ n)).trans (hb n)
  refine (measure_eq_zero_iff_ae_notMem.1 h0).mono fun ω hω => ?_
  simpa only [mem_iInter, mem_ofPred_eq, not_forall, not_lt] using hω

omit [MeasurableSpace Θ] [MeasurableSpace X] in
private theorem loop_time_le {s : ℝ × X × ℕ} (hs : s.1 ≤ T) (ω : ℕ → ℝ × ℝ) (n : ℕ) :
    (loop Φ S rate L T θ s ω n).1 ≤ T := by
  induction n with
  | zero => exact hs
  | succ n ih => exact pass_time_le ih _

omit [MeasurableSpace Θ] [MeasurableSpace X] in
private theorem loop_count_mono (s : ℝ × X × ℕ) (ω : ℕ → ℝ × ℝ) :
    Monotone fun n => (loop Φ S rate L T θ s ω n).2.2 := by
  refine monotone_nat_of_le_succ fun n => ?_
  change (loop Φ S rate L T θ s ω n).2.2 ≤ (onePass Φ S rate L T θ (ω n) (loop Φ S rate L T θ s ω n)).2.2
  generalize loop Φ S rate L T θ s ω n = r
  unfold onePass
  dsimp only
  split_ifs <;> simp

/-- The expected number of queries plus `L` times the expected remaining time does not change
from one pass to the next. -/
private theorem count_balance (hL : 0 < L) (hpos : ∀ θ z, 0 ≤ rate θ z)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2)
    (n : ℕ) : ∀ s : ℝ × X × ℕ, s.1 ≤ T →
      ∫⁻ ω, (((loop Φ S rate L T θ s ω n).2.2 : ℝ≥0∞) +
          ENNReal.ofReal (L * (T - (loop Φ S rate L T θ s ω n).1)))
          ∂Measure.infinitePi (fun _ : ℕ => candidate L) = s.2.2 + ENNReal.ofReal (L * (T - s.1)) := by
  have := candidate_prob hL
  let Q := Measure.infinitePi fun _ : ℕ => candidate L
  let F : ℝ × X × ℕ → ℝ≥0∞ := fun s => (s.2.2 : ℝ≥0∞) + ENNReal.ofReal (L * (T - s.1))
  have hF : Measurable F := by fun_prop
  induction n with
  | zero => intro s _; simp [loop]
  | succ n ih =>
    intro s hs
    let G : (ℝ × X × ℕ) × (ℕ → ℝ × ℝ) → ℝ≥0∞ := fun p => F (loop Φ S rate L T θ p.1 p.2 n)
    have hG : Measurable G := hF.comp ((measurable_loop (L := L) (T := T) hΦ hS hr n).comp
      ((measurable_const.prodMk measurable_fst).prodMk measurable_snd))
    have hstep : ∫⁻ ω, F (loop Φ S rate L T θ s ω (n + 1)) ∂Q =
        ∫⁻ a, F (onePass Φ S rate L T θ a s) ∂candidate L := by
      calc _ = ∫⁻ a, ∫⁻ ω, G (onePass Φ S rate L T θ a s, ω) ∂Q ∂candidate L := by
            rw [← stream_front hL hΦ hS hr hG]
            simp only [loop_front, G, Q]
        _ = _ := lintegral_congr fun a => ih _ (pass_time_le hs a)
    refine hstep.trans ?_
    obtain ⟨t, z, k⟩ := s
    change t ≤ T at hs
    rcases hs.lt_or_eq with ht | ht
    · rw [one_pass_mean hL hpos hΦ hS hr hF ht z k]
      have hD : 0 ≤ T - t := sub_nonneg.2 hs
      have e : ∫⁻ x in Ioc 0 (T - t), ENNReal.ofReal (L * Real.exp (-(L * x))) *
          (ENNReal.ofReal (min 1 (rate θ (Φ θ x z) / L)) * F (t + x, S θ (Φ θ x z), k + 1) +
            ENNReal.ofReal (1 - min 1 (rate θ (Φ θ x z) / L)) * F (t + x, Φ θ x z, k + 1)) =
          ∫⁻ x in Ioc 0 (T - t), (ENNReal.ofReal (L * Real.exp (-(L * x))) * k +
            ENNReal.ofReal (L * Real.exp (-(L * x))) * (1 + ENNReal.ofReal (L * (T - t - x)))) := by
        refine lintegral_congr fun x => ?_
        obtain ⟨h0, h1⟩ := accept_weight (θ := θ) hL hpos (Φ θ x z)
        have e1 : F (t + x, Φ θ x z, k + 1) = k + (1 + ENNReal.ofReal (L * (T - t - x))) := by
          simp only [F]; push_cast; rw [add_assoc]; congr 3; ring
        change _ * (_ * F (t + x, Φ θ x z, k + 1) + _ * F (t + x, Φ θ x z, k + 1)) = _
        rw [e1, ← add_mul, ← ENNReal.ofReal_add h0 (sub_nonneg.2 h1), ← mul_add]
        simp
      rw [e, lintegral_add_left (by fun_prop), lintegral_mul_const _ (by fun_prop), exp_clock hL hD,
        exp_clock_balance hL hD]
      simp only [F, sub_self, mul_zero, ENNReal.ofReal_zero, add_zero]
      have e3 : ENNReal.ofReal (1 - Real.exp (-(L * (T - t)))) * (k : ℝ≥0∞) +
          ENNReal.ofReal (Real.exp (-(L * (T - t)))) * k = k := by
        rw [← add_mul, ← ENNReal.ofReal_add (by
          have : 0 ≤ L * (T - t) := mul_nonneg hL.le hD
          linarith [Real.exp_le_one_iff.2 (neg_nonpos.2 this)]) (Real.exp_pos _).le]
        simp
      rw [add_right_comm, e3]
    · have := candidate_prob hL
      simp only [pass_done (s := (t, z, k)) ht.ge, lintegral_const, measure_univ, mul_one, F]

/-- The expected number of queries is `L` times the length of the time interval. -/
private theorem mean_count (hL : 0 < L) (hpos : ∀ θ z, 0 ≤ rate θ z)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2)
    {s : ℝ × X × ℕ} (hs : s.1 ≤ T) :
    ∫⁻ ω, ((run Φ S rate L T θ s ω).2.2 : ℝ≥0∞) ∂Measure.infinitePi (fun _ : ℕ => candidate L) =
      s.2.2 + ENNReal.ofReal (L * (T - s.1)) := by
  have := candidate_prob hL
  let Q := Measure.infinitePi fun _ : ℕ => candidate L
  have hl (n : ℕ) : Measurable fun ω => loop Φ S rate L T θ s ω n :=
    (measurable_loop (L := L) (T := T) hΦ hS hr n).comp
      ((measurable_const (a := (θ, s))).prodMk (measurable_id (α := ℕ → ℝ × ℝ)))
  have hN (n : ℕ) : Measurable fun ω => ((loop Φ S rate L T θ s ω n).2.2 : ℝ≥0∞) := by
    have := (hl n).snd.snd
    fun_prop
  have h1 : Filter.Tendsto (fun n => ∫⁻ ω, ((loop Φ S rate L T θ s ω n).2.2 : ℝ≥0∞) ∂Q) Filter.atTop
      (nhds (∫⁻ ω, ((run Φ S rate L T θ s ω).2.2 : ℝ≥0∞) ∂Q)) := by
    refine lintegral_tendsto_of_tendsto_of_monotone (fun n => (hN n).aemeasurable)
      (ae_of_all _ fun ω m n hmn => Nat.cast_le.2 (loop_count_mono s ω hmn)) ?_
    filter_upwards [terminates (T := T) (θ := θ) hL hpos hΦ hS hr s] with ω ⟨m, hm⟩
    refine tendsto_const_nhds.congr' ((Filter.eventually_ge_atTop m).mono fun n hn => ?_)
    simp only [run_eq hm, loop_stays hn hm]
  have h2 (n : ℕ) : ∫⁻ ω, ((loop Φ S rate L T θ s ω n).2.2 : ℝ≥0∞) ∂Q +
      ∫⁻ ω, ENNReal.ofReal (L * (T - (loop Φ S rate L T θ s ω n).1)) ∂Q =
        s.2.2 + ENNReal.ofReal (L * (T - s.1)) := by
    rw [← lintegral_add_left (hN n)]
    exact count_balance hL hpos hΦ hS hr n s hs
  have h3 : Filter.Tendsto (fun n => ∫⁻ ω, ENNReal.ofReal (L * (T - (loop Φ S rate L T θ s ω n).1)) ∂Q)
      Filter.atTop (nhds 0) := by
    have hq : ENNReal.ofReal (1 - Real.exp (-(L * (T - s.1)))) < 1 := by
      rw [← ENNReal.ofReal_one]
      exact (ENNReal.ofReal_lt_ofReal_iff one_pos).2 (by linarith [Real.exp_pos (-(L * (T - s.1)))])
    have h := ENNReal.Tendsto.mul_const (b := ENNReal.ofReal (L * (T - s.1)))
      (ENNReal.tendsto_pow_atTop_nhds_zero_of_lt_one hq) (Or.inr ENNReal.ofReal_ne_top)
    rw [zero_mul] at h
    refine tendsto_of_tendsto_of_tendsto_of_le_of_le tendsto_const_nhds h (fun _ => zero_le) fun n => ?_
    exact still_running (w := fun t => ENNReal.ofReal (L * (T - t))) hL hpos hΦ hS hr (by fun_prop)
      (fun t ht => ENNReal.ofReal_of_nonpos (mul_nonpos_of_nonneg_of_nonpos hL.le (sub_nonpos.2 ht)))
      (fun t ht => ENNReal.ofReal_le_ofReal (mul_le_mul_of_nonneg_left (by linarith) hL.le)) n s le_rfl
  have h4 := h1.add h3
  rw [add_zero] at h4
  exact tendsto_nhds_unique h4 (tendsto_const_nhds.congr fun n => (h2 n).symm)

/-- The backward equation of the loop: the mean of `f` at the final state, as a function of the
starting point, satisfies the mild equation of the process with rate `min (rate) L`. -/
private theorem loop_backward (hL : 0 < L) (hpos : ∀ θ z, 0 ≤ rate θ z)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2) (hr : Measurable fun a : Θ × X => rate a.1 a.2)
    (hzero : ∀ θ z, Φ θ 0 z = z)
    (hflow : ∀ θ s t z, 0 ≤ s → 0 ≤ t → Φ θ (s + t) z = Φ θ t (Φ θ s z))
    {f : X → ℝ≥0∞} (hf : Measurable f) (hf1 : ∀ z, f z ≤ 1) :
    let value : ℝ → X → ℝ≥0∞ := fun t z => ∫⁻ ω, f (run Φ S rate L T θ (t, z, 0) ω).2.1
      ∂Measure.infinitePi (fun _ : ℕ => candidate L)
    Measurable (Function.uncurry value) ∧ (∀ t z, value t z ≤ 1) ∧ (∀ z, value T z = f z) ∧
      ∀ s t z, s ≤ t → t ≤ T →
        value s z + ∫⁻ v in Ioc s t, ENNReal.ofReal (min (rate θ (Φ θ (v - s) z)) L) *
            value v (Φ θ (v - s) z) =
          value t (Φ θ (t - s) z) + ∫⁻ v in Ioc s t, ENNReal.ofReal (min (rate θ (Φ θ (v - s) z)) L) *
            value v (S θ (Φ θ (v - s) z)) := by
  intro value
  have := candidate_prob hL
  let Q := Measure.infinitePi fun _ : ℕ => candidate L
  let G : (ℝ × X × ℕ) × (ℕ → ℝ × ℝ) → ℝ≥0∞ := fun p => f (run Φ S rate L T θ p.1 p.2).2.1
  have hG : Measurable G := hf.comp ((measurable_run (L := L) (T := T) hΦ hS hr).comp
    ((measurable_const.prodMk measurable_fst).prodMk measurable_snd)).snd.fst
  let U : ℝ × X × ℕ → ℝ≥0∞ := fun s => ∫⁻ ω, G (s, ω) ∂Q
  have hU : Measurable U := hG.lintegral_prod_right'
  have hUv (t : ℝ) (z : X) (k : ℕ) : U (t, z, k) = value t z :=
    lintegral_congr fun ω => congrArg f (run_counter t z k ω)
  have hvm : Measurable (Function.uncurry value) :=
    hU.comp (measurable_fst.prodMk (measurable_snd.prodMk measurable_const))
  have hv1 (t : ℝ) (z : X) : value t z ≤ 1 :=
    (lintegral_mono fun ω => hf1 _).trans (by simp)
  have hvT (z : X) : value T z = f z := by
    have e (ω : ℕ → ℝ × ℝ) : run Φ S rate L T θ (T, z, 0) ω = (T, z, 0) := run_eq (n := 0) le_rfl
    simp only [value, e]
    simp
  refine ⟨hvm, hv1, hvT, fun s t z hst htT => ?_⟩
  have hmean (s : ℝ × X × ℕ) : U s = ∫⁻ a, U (onePass Φ S rate L T θ a s) ∂candidate L := by
    rw [← stream_front hL hΦ hS hr hG]
    refine lintegral_congr_ae ?_
    filter_upwards [terminates (T := T) (θ := θ) hL hpos hΦ hS hr s] with ω hω
    exact congrArg (fun r => f r.2.1) (run_front hω)
  -- Follow the flow from `(s, z)`.
  let path : ℝ → X := fun v => Φ θ (v - s) z
  let p : ℝ → ℝ := fun v => min 1 (rate θ (path v) / L)
  let g : ℝ → ℝ≥0∞ := fun v => value v (path v)
  let A : ℝ → ℝ≥0∞ := fun v => value v (S θ (path v))
  let H : ℝ → ℝ≥0∞ := fun v => ENNReal.ofReal (p v) * A v + ENNReal.ofReal (1 - p v) * g v
  have hpath : Measurable path :=
    hΦ.comp (measurable_const.prodMk ((measurable_id.sub_const s).prodMk measurable_const))
  have hrp : Measurable fun v => rate θ (path v) := hr.comp (measurable_const.prodMk hpath)
  have hp : Measurable p := measurable_const.min (hrp.div_const L)
  have hg : Measurable g := hvm.comp (measurable_id.prodMk hpath)
  have hA : Measurable A := hvm.comp (measurable_id.prodMk (hS.comp (measurable_const.prodMk hpath)))
  have hH : Measurable H := (hp.ennreal_ofReal.mul hA).add ((hp.const_sub 1).ennreal_ofReal.mul hg)
  have hp01 (v : ℝ) : 0 ≤ p v ∧ p v ≤ 1 := accept_weight hL hpos _
  have hH1 (v : ℝ) : H v ≤ 1 := mix_le (hp01 v).1 (hp01 v).2 (hv1 _ _) (hv1 _ _)
  have renewal : ∀ v ∈ Icc s T, g v = (∫⁻ y in Ioc v T, ENNReal.ofReal (L * Real.exp (-(L * (y - v)))) * H y)
      + ENNReal.ofReal (Real.exp (-(L * (T - v)))) * f (path T) := by
    intro v hv
    rcases hv.2.lt_or_eq with hvT' | rfl
    · have hpT : Φ θ (T - v) (path v) = path T := by
        change Φ θ (T - v) (Φ θ (v - s) z) = Φ θ (T - s) z
        rw [← hflow θ _ _ z (sub_nonneg.2 hv.1) (sub_nonneg.2 hv.2)]
        congr 1; ring
      change value v (path v) = _
      rw [← hUv v (path v) 0, hmean, one_pass_mean hL hpos hΦ hS hr hU hvT' (path v) 0, hUv, hvT, hpT]
      congr 1
      have hshift := (measurePreserving_sub_right (volume : Measure ℝ) v).setLIntegral_comp_preimage
        (s := Ioc 0 (T - v)) measurableSet_Ioc (f := fun x => ENNReal.ofReal (L * Real.exp (-(L * x))) *
          (ENNReal.ofReal (min 1 (rate θ (Φ θ x (path v)) / L)) *
              U (v + x, S θ (Φ θ x (path v)), 0 + 1) +
            ENNReal.ofReal (1 - min 1 (rate θ (Φ θ x (path v)) / L)) *
              U (v + x, Φ θ x (path v), 0 + 1))) (by
          have h1 : Measurable fun x : ℝ => Φ θ x (path v) :=
            hΦ.comp (measurable_const.prodMk (measurable_id.prodMk measurable_const))
          have h2 : Measurable fun x : ℝ => S θ (Φ θ x (path v)) := hS.comp (measurable_const.prodMk h1)
          have h3 : Measurable fun x : ℝ => rate θ (Φ θ x (path v)) := hr.comp (measurable_const.prodMk h1)
          have h4 : Measurable fun x : ℝ => U (v + x, S θ (Φ θ x (path v)), 0 + 1) :=
            hU.comp ((measurable_const.add measurable_id).prodMk (h2.prodMk measurable_const))
          have h5 : Measurable fun x : ℝ => U (v + x, Φ θ x (path v), 0 + 1) :=
            hU.comp ((measurable_const.add measurable_id).prodMk (h1.prodMk measurable_const))
          fun_prop)
      have hpre : (fun x => x - v) ⁻¹' Ioc 0 (T - v) = Ioc v T := by
        ext x; simp only [mem_preimage, mem_Ioc, sub_pos, sub_le_sub_iff_right]
      rw [hpre] at hshift
      rw [← hshift]
      refine setLIntegral_congr_fun measurableSet_Ioc fun y hy => ?_
      have hy' : Φ θ (y - v) (path v) = path y := by
        change Φ θ (y - v) (Φ θ (v - s) z) = Φ θ (y - s) z
        rw [← hflow θ _ _ z (sub_nonneg.2 hv.1) (sub_nonneg.2 hy.1.le)]
        congr 1; ring
      simp only [hy', hUv, add_sub_cancel, H, A, g, p]
    · simp only [g, hvT, Ioc_self, Measure.restrict_empty, lintegral_zero_measure, zero_add, sub_self,
        mul_zero, neg_zero, Real.exp_zero, ENNReal.ofReal_one, one_mul]
  have main := renewal_to_backward hL hg hH (fun v => hv1 _ _) hH1 (hf1 _) renewal hst htT
  -- Remove the rejected candidates from both sides.
  let R : ℝ → ℝ≥0∞ := fun v => ENNReal.ofReal (L - min (rate θ (path v)) L) * g v
  have hR : Measurable R := (measurable_const.sub (hrp.min measurable_const)).ennreal_ofReal.mul hg
  have hmin (v : ℝ) : L * p v = min (rate θ (path v)) L := by
    simp only [p]
    rw [mul_min_of_nonneg _ _ hL.le, mul_one, mul_div_cancel₀ _ hL.ne', min_comm]
  have hmin0 (v : ℝ) : 0 ≤ min (rate θ (path v)) L := le_min (hpos _ _) hL.le
  have e1 (v : ℝ) : ENNReal.ofReal L * g v = ENNReal.ofReal (min (rate θ (path v)) L) * g v + R v := by
    simp only [R]
    rw [← add_mul, ← ENNReal.ofReal_add (hmin0 v) (sub_nonneg.2 (min_le_right _ _))]
    congr 2; ring
  have e2 (v : ℝ) : ENNReal.ofReal L * H v = ENNReal.ofReal (min (rate θ (path v)) L) * A v + R v := by
    simp only [H, R]
    rw [mul_add, ← mul_assoc, ← mul_assoc, ← ENNReal.ofReal_mul hL.le, ← ENNReal.ofReal_mul hL.le, hmin,
      mul_sub, mul_one, hmin]
  have hRfin : ∫⁻ v in Ioc s t, R v ≠ ∞ := by
    refine ne_top_of_le_ne_top ?_ (lintegral_mono (g := fun _ => ENNReal.ofReal L) fun v => ?_)
    · simp [ENNReal.mul_eq_top]
    · calc R v ≤ ENNReal.ofReal L * 1 := by
            simp only [R]
            gcongr
            · linarith [hmin0 v]
            · exact hv1 _ _
        _ = _ := mul_one _
  simp only [e1, e2] at main
  rw [lintegral_add_right _ hR, lintegral_add_right _ hR, ← add_assoc, ← add_assoc,
    ENNReal.add_left_inj hRfin] at main
  have h0 : path s = z := by simp only [path, sub_self, hzero]
  have hgs : g s = value s z := by simp only [g, h0]
  rw [hgs] at main
  exact main
end loop

/-- Poisson thinning with a cap, the loop of the capped-rate simulation in Section 4.2 of
arXiv:2609.06905v1. Candidates arrive at rate `L`; a candidate at the state `z` is accepted with
probability `min 1 (rate z / L)`. The loop reaches the final time, uses `L` times the elapsed time
queries in expectation, and its final state satisfies the backward equation of the process that
jumps at the truncated rate `min (rate z) L`. The parameter `θ` collects the data that stay fixed
during the simulation. -/
theorem poisson_thinning_loop {Θ X : Type*} [MeasurableSpace Θ] [MeasurableSpace X]
    {Φ : Θ → ℝ → X → X} {S : Θ → X → X} {rate : Θ → X → ℝ} {L T : ℝ} (hL : 0 < L)
    (hpos : ∀ θ z, 0 ≤ rate θ z)
    (hΦ : Measurable fun a : Θ × ℝ × X => Φ a.1 a.2.1 a.2.2)
    (hS : Measurable fun a : Θ × X => S a.1 a.2)
    (hrate : Measurable fun a : Θ × X => rate a.1 a.2)
    (hzero : ∀ θ z, Φ θ 0 z = z)
    (hflow : ∀ θ s t z, 0 ≤ s → 0 ≤ t → Φ θ (s + t) z = Φ θ t (Φ θ s z)) :
    let Q : Measure (ℕ → ℝ × ℝ) := Measure.infinitePi fun _ : ℕ =>
      (expMeasure L).prod (volume.restrict (Set.Icc 0 1))
    let pass : Θ → ℝ × ℝ → ℝ × X × ℕ → ℝ × X × ℕ := fun θ a s =>
      if s.1 < T then
        let u := min a.1 (T - s.1)
        let z := Φ θ u s.2.1
        if s.1 + u < T then
          (s.1 + u, if a.2 ≤ min 1 (rate θ z / L) then S θ z else z, s.2.2 + 1)
        else (s.1 + u, z, s.2.2)
      else s
    let loop : Θ → ℝ × X × ℕ → (ℕ → ℝ × ℝ) → ℕ → ℝ × X × ℕ := fun θ s ω n =>
      Nat.rec s (fun k r => pass θ (ω k) r) n
    let final : Θ → ℝ × X × ℕ → (ℕ → ℝ × ℝ) → ℝ × X × ℕ := fun θ s ω =>
      loop θ s ω (sInf {n | T ≤ (loop θ s ω n).1})
    IsProbabilityMeasure Q ∧
    (∀ θ s, s.1 ≤ T → ∀ᵐ ω ∂Q, ∃ n, (loop θ s ω n).1 = T) ∧
    (Measurable fun a : (Θ × ℝ × X × ℕ) × (ℕ → ℝ × ℝ) => final a.1.1 a.1.2 a.2) ∧
    (∀ θ s, s.1 ≤ T →
      ∫⁻ ω, ((final θ s ω).2.2 : ℝ≥0∞) ∂Q = s.2.2 + ENNReal.ofReal (L * (T - s.1))) ∧
    ∀ θ, ∀ f : X → ℝ≥0∞, Measurable f → (∀ z, f z ≤ 1) →
      let value : ℝ → X → ℝ≥0∞ := fun t z => ∫⁻ ω, f (final θ (t, z, 0) ω).2.1 ∂Q
      (Measurable fun a : ℝ × X => value a.1 a.2) ∧ (∀ z, value T z = f z) ∧
      ∀ s t z, s ≤ t → t ≤ T →
        value s z + ∫⁻ v in Set.Ioc s t, ENNReal.ofReal (min (rate θ (Φ θ (v - s) z)) L) *
            value v (Φ θ (v - s) z) =
          value t (Φ θ (t - s) z) + ∫⁻ v in Set.Ioc s t,
            ENNReal.ofReal (min (rate θ (Φ θ (v - s) z)) L) * value v (S θ (Φ θ (v - s) z)) := by
  intro Q pass loop final
  have := candidate_prob hL
  refine ⟨inferInstanceAs (IsProbabilityMeasure (Measure.infinitePi fun _ : ℕ => candidate L)),
    fun θ s hs => ?_, measurable_run hΦ hS hrate, fun θ s hs => mean_count hL hpos hΦ hS hrate hs,
    fun θ f hf hf1 => ?_⟩
  · filter_upwards [terminates (T := T) (θ := θ) hL hpos hΦ hS hrate s] with ω ⟨n, hn⟩
    exact ⟨n, le_antisymm (loop_time_le hs ω n) hn⟩
  · obtain ⟨h1, -, h2, h3⟩ := loop_backward (T := T) (θ := θ) hL hpos hΦ hS hrate hzero hflow hf hf1
    exact ⟨h1, h2, h3⟩

end
end AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
