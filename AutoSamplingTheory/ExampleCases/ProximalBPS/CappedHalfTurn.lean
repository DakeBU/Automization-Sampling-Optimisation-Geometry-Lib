import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualPhysicalTimeCover
import AutoSamplingTheory.ExampleCases.ProximalBPS.StationaryBounceCount
import AutoSamplingTheory.TechnicalLemmas.Probability.MaximalCoupling
import AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
import Mathlib.Analysis.Real.Pi.Bounds
import Mathlib.Analysis.SpecialFunctions.Log.ENNRealLogExp

/-!
# The half-turn with a capped rate

Proposition 4.2 of arXiv:2609.06905v1. The capped-rate simulation of Section 4.2 runs the half-turn
process with the bounce rate truncated at a constant `L`. Started from a law with bounded order-two
Rényi divergence, its final position can be coupled with the final position of the ideal process so
that the two differ with small probability. The expected number of gradient queries is `π L`.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.CappedHalfTurn

open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal
open private stationary_path_integral lintegral_joint_le from
  AutoSamplingTheory.ExampleCases.ProximalBPS.StationaryBounceCount
open private measurable_at_first from
  AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
noncomputable section

/-- A case distinction between two measurable functions, with a parameter. -/
private theorem measurable_elim {A B C Y : Type*} [MeasurableSpace A] [MeasurableSpace B]
    [MeasurableSpace C] [MeasurableSpace Y] {r : A → B ⊕ C} (hr : Measurable r) {f : A → B → Y}
    {g : A → C → Y} (hf : Measurable fun a : A × B => f a.1 a.2)
    (hg : Measurable fun a : A × C => g a.1 a.2) : Measurable fun a => (r a).elim (f a) (g a) := by
  have h := ((hf.sumElim hg).comp (MeasurableEquiv.prodSumDistrib A B C).measurable).comp
    (measurable_id.prodMk hr)
  have e : (fun a => (r a).elim (f a) (g a)) = fun a =>
      Sum.elim (fun a : A × B => f a.1 a.2) (fun a : A × C => g a.1 a.2)
        (MeasurableEquiv.prodSumDistrib A B C (a, r a)) := by
    funext a
    rcases r a with b | b <;> rfl
  rw [e]
  exact h

/-- Follow the ideal path through its events. Between two events the function `w` changes by the
backward equation of the capped loop, and at an event the path jumps from `b` to `S b`. The
records are those of the ideal process: `Sum.inl (t, x)` is the event time with the state after the
jump. -/
private theorem telescope_along_path {X : Type*} {Φ : ℝ → X → X} {S : X → X} {f r : X → ℝ≥0∞}
    {w : ℝ → X → ℝ≥0∞} {T : ℝ≥0} {z₀ : X} {rec : ℕ → (ℝ≥0 × X) ⊕ Unit} {z : ℝ≥0 → X}
    (h0 : rec 0 = Sum.inl (0, z₀)) (hdead : ∀ n, rec n = Sum.inr () → rec (n + 1) = Sum.inr ())
    (hnext : ∀ n a b, rec n = Sum.inl a → rec (n + 1) = Sum.inl b →
      a.1 ≤ b.1 ∧ b.2 = S (Φ ((b.1 : ℝ) - a.1) a.2))
    (hfin : ∃ n, (T : WithTop ℝ≥0) <
      (rec (n + 1)).elim (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤))
    (hz : ∀ n a (t : ℝ≥0), rec n = Sum.inl a → a.1 ≤ t →
      (t : WithTop ℝ≥0) < (rec (n + 1)).elim (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤) →
        z t = Φ ((t : ℝ) - a.1) a.2)
    (hw : ∀ s t : ℝ, ∀ x, s ≤ t → t ≤ T →
      w s x + ∫⁻ v in Set.Ioc s t, r (Φ (v - s) x) * w v (Φ (v - s) x) =
        w t (Φ (t - s) x) + ∫⁻ v in Set.Ioc s t, r (Φ (v - s) x) * w v (S (Φ (v - s) x)))
    (hwT : ∀ x, w T x = f x) (state₀ : X) :
    let time := fun a : (ℝ≥0 × X) ⊕ Unit => a.elim (fun a => (a.1 : ℝ)) (fun _ => 0)
    let live := fun a : (ℝ≥0 × X) ⊕ Unit => a.elim (fun _ => true) (fun _ => false)
    let state := fun a : (ℝ≥0 × X) ⊕ Unit => a.elim Prod.snd (fun _ => state₀)
    let mark := fun (F : ℝ × X → ℝ≥0∞) (j : ℕ) =>
      if live (rec (j + 1)) = true ∧ time (rec (j + 1)) ≤ (T : ℝ) then
        F (time (rec (j + 1)), Φ (time (rec (j + 1)) - time (rec j)) (state (rec j))) else 0
    w 0 z₀ + ∑' j, mark (fun p => w p.1 (S p.2)) j +
        ∫⁻ v in Set.Ioc (0 : ℝ) T, r (z v.toNNReal) * w v (z v.toNNReal) =
      f (z T) + ∑' j, mark (fun p => w p.1 p.2) j +
        ∫⁻ v in Set.Ioc (0 : ℝ) T, r (z v.toNNReal) * w v (S (z v.toNNReal)) := by
  intro time live state mark
  let evt : ℕ → WithTop ℝ≥0 := fun n => (rec n).elim (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤)
  have split {g : ℝ → ℝ≥0∞} {a b c : ℝ} (hab : a ≤ b) (hbc : b ≤ c) :
      ∫⁻ v in Set.Ioc a c, g v = (∫⁻ v in Set.Ioc a b, g v) + ∫⁻ v in Set.Ioc b c, g v := by
    rw [← Set.Ioc_union_Ioc_eq_Ioc hab hbc,
      lintegral_union measurableSet_Ioc (Set.Ioc_disjoint_Ioc_of_le le_rfl)]
  have hmono : Monotone evt := by
    refine monotone_nat_of_le_succ fun n => ?_
    simp only [evt]
    rcases h1 : rec n with a | a
    · rcases h2 : rec (n + 1) with b | b
      · exact WithTop.coe_le_coe.2 (hnext n a b h1 h2).1
      · exact le_top
    · rw [hdead n h1]
  -- One flow interval, from the event `n` to a time `t` before the next event.
  have piece (n : ℕ) (a : ℝ≥0 × X) (t : ℝ≥0) (ha : rec n = Sum.inl a) (hat : a.1 ≤ t)
      (ht : (t : WithTop ℝ≥0) ≤ evt (n + 1)) (htT : t ≤ T) :
      w a.1 a.2 + ∫⁻ v in Set.Ioc (a.1 : ℝ) t, r (z v.toNNReal) * w v (z v.toNNReal) =
        w t (Φ ((t : ℝ) - a.1) a.2) +
          ∫⁻ v in Set.Ioc (a.1 : ℝ) t, r (z v.toNNReal) * w v (S (z v.toNNReal)) := by
    have e (g : ℝ → X → ℝ≥0∞) : ∫⁻ v in Set.Ioc (a.1 : ℝ) t, g v (z v.toNNReal) =
        ∫⁻ v in Set.Ioc (a.1 : ℝ) t, g v (Φ (v - a.1) a.2) := by
      rw [← Measure.restrict_congr_set Ioo_ae_eq_Ioc]
      refine setLIntegral_congr_fun measurableSet_Ioo fun v hv => ?_
      have hv0 : 0 ≤ v := a.1.coe_nonneg.trans hv.1.le
      have hvt : v.toNNReal < t := (Real.toNNReal_lt_iff_lt_coe hv0).2 hv.2
      have h := hz n a v.toNNReal ha (NNReal.le_toNNReal_of_coe_le hv.1.le)
        ((WithTop.coe_lt_coe.2 hvt).trans_le ht)
      rw [Real.coe_toNNReal v hv0] at h
      simp only [h]
    rw [e fun v x => r x * w v x, e fun v x => r x * w v (S x)]
    exact hw a.1 t a.2 (by exact_mod_cast hat) (by exact_mod_cast htT)
  -- Sum the identities up to the event `n`.
  have partialSum (n : ℕ) (hn : evt n ≤ T) : ∃ a, rec n = Sum.inl a ∧ a.1 ≤ T ∧
      w 0 z₀ + ∑ j ∈ Finset.range n, mark (fun p => w p.1 (S p.2)) j +
          ∫⁻ v in Set.Ioc (0 : ℝ) a.1, r (z v.toNNReal) * w v (z v.toNNReal) =
        w a.1 a.2 + ∑ j ∈ Finset.range n, mark (fun p => w p.1 p.2) j +
          ∫⁻ v in Set.Ioc (0 : ℝ) a.1, r (z v.toNNReal) * w v (S (z v.toNNReal)) := by
    induction n with
    | zero => exact ⟨(0, z₀), h0, zero_le, by simp⟩
    | succ n ih =>
      obtain ⟨a, ha, haT, ih⟩ := ih ((hmono n.le_succ).trans hn)
      rcases hb : rec (n + 1) with b | b
      · have hbT : b.1 ≤ T := by
          simp only [evt, hb, Sum.elim_inl] at hn
          exact WithTop.coe_le_coe.1 hn
        obtain ⟨hab, hS⟩ := hnext n a b ha hb
        refine ⟨b, rfl, hbT, ?_⟩
        have hp := piece n a b.1 ha hab (by simp only [evt, hb, Sum.elim_inl, le_refl]) hbT
        have hm (F : ℝ × X → ℝ≥0∞) : mark F n = F (b.1, Φ ((b.1 : ℝ) - a.1) a.2) := by
          simp only [mark, live, time, state, ha, hb, Sum.elim_inl, true_and]
          exact if_pos (by exact_mod_cast hbT)
        rw [Finset.sum_range_succ, Finset.sum_range_succ, hm fun p => w p.1 (S p.2), hm fun p => w p.1 p.2,
          split a.1.coe_nonneg (by exact_mod_cast hab : (a.1 : ℝ) ≤ b.1),
          split (g := fun v => r (z v.toNNReal) * w v (S (z v.toNNReal))) a.1.coe_nonneg
            (by exact_mod_cast hab : (a.1 : ℝ) ≤ b.1), hS]
        simp only
        calc _ = (w 0 z₀ + ∑ j ∈ Finset.range n, mark (fun p => w p.1 (S p.2)) j +
                ∫⁻ v in Set.Ioc (0 : ℝ) a.1, r (z v.toNNReal) * w v (z v.toNNReal)) +
              w b.1 (S (Φ ((b.1 : ℝ) - a.1) a.2)) +
              ∫⁻ v in Set.Ioc (a.1 : ℝ) b.1, r (z v.toNNReal) * w v (z v.toNNReal) := by ring
          _ = (w a.1 a.2 + ∫⁻ v in Set.Ioc (a.1 : ℝ) b.1, r (z v.toNNReal) * w v (z v.toNNReal)) +
              ∑ j ∈ Finset.range n, mark (fun p => w p.1 p.2) j +
              (∫⁻ v in Set.Ioc (0 : ℝ) a.1, r (z v.toNNReal) * w v (S (z v.toNNReal))) +
              w b.1 (S (Φ ((b.1 : ℝ) - a.1) a.2)) := by rw [ih]; ring
          _ = _ := by rw [hp]; ring
      · simp only [evt, hb, Sum.elim_inr] at hn
        exact absurd hn (not_le.2 (WithTop.coe_lt_top T))
  -- The last event before `T`, and the remaining interval.
  classical
  let N := Nat.find hfin
  have hN : (T : WithTop ℝ≥0) < evt (N + 1) := Nat.find_spec hfin
  have hN' : evt N ≤ T := by
    rcases Nat.eq_zero_or_pos N with h | h
    · rw [h]; simp only [evt, h0, Sum.elim_inl]; exact WithTop.coe_le_coe.2 zero_le
    · obtain ⟨m, hm⟩ := Nat.exists_eq_succ_of_ne_zero h.ne'
      have := Nat.find_min hfin (show m < N by omega)
      rw [hm]; exact not_lt.1 this
  obtain ⟨a, ha, haT, hsum⟩ := partialSum N hN'
  have hlast := piece N a T ha haT hN.le le_rfl
  have hzT := hz N a T ha haT hN
  have hzero (F : ℝ × X → ℝ≥0∞) (j : ℕ) (hj : j ∉ Finset.range N) : mark F j = 0 := by
    have h1 : (T : WithTop ℝ≥0) < evt (j + 1) :=
      hN.trans_le (hmono (by simpa using hj))
    refine if_neg fun h => ?_
    rcases hb : rec (j + 1) with b | b
    · simp only [evt, hb, Sum.elim_inl, WithTop.coe_lt_coe] at h1
      simp only [hb, live, time, Sum.elim_inl, true_and] at h
      exact absurd h1 (not_lt.2 (by exact_mod_cast h))
    · simp [hb, live] at h
  rw [tsum_eq_sum (hzero fun p => w p.1 (S p.2)), tsum_eq_sum (hzero fun p => w p.1 p.2),
    split a.1.coe_nonneg (by exact_mod_cast haT : (a.1 : ℝ) ≤ T),
    split (g := fun v => r (z v.toNNReal) * w v (S (z v.toNNReal))) a.1.coe_nonneg
      (by exact_mod_cast haT : (a.1 : ℝ) ≤ T), hzT, ← hwT]
  calc _ = (w 0 z₀ + ∑ j ∈ Finset.range N, mark (fun p => w p.1 (S p.2)) j +
          ∫⁻ v in Set.Ioc (0 : ℝ) a.1, r (z v.toNNReal) * w v (z v.toNNReal)) +
        ∫⁻ v in Set.Ioc (a.1 : ℝ) T, r (z v.toNNReal) * w v (z v.toNNReal) := by ring
    _ = (w a.1 a.2 + ∫⁻ v in Set.Ioc (a.1 : ℝ) T, r (z v.toNNReal) * w v (z v.toNNReal)) +
        ∑ j ∈ Finset.range N, mark (fun p => w p.1 p.2) j +
        ∫⁻ v in Set.Ioc (0 : ℝ) a.1, r (z v.toNNReal) * w v (S (z v.toNNReal)) := by rw [hsum]; ring
    _ = _ := by rw [hlast]; ring

/-- Average the path identity. The expected sums over the events are expected integrals against the
ideal rate `ρ = c + e`, where `c` is the capped rate and `e` the excess. The contributions of the
capped rate agree on both sides and are finite, so only the excess remains. -/
private theorem excess_bound {Ω : Type*} [MeasurableSpace Ω] {P : Measure Ω} [IsProbabilityMeasure P]
    {I : Measure ℝ} [IsFiniteMeasure I] {a C : ℝ≥0∞} (hC : C ≠ ∞) {M₁ M₂ F : Ω → ℝ≥0∞}
    {c e u v : Ω × ℝ → ℝ≥0∞}
    (hM₁ : Measurable M₁) (hM₂ : Measurable M₂) (hc : Measurable c)
    (hu : Measurable u) (hv : Measurable v) (hcC : ∀ p, c p ≤ C) (hu1 : ∀ p, u p ≤ 1) (hv1 : ∀ p, v p ≤ 1)
    (path : ∀ᵐ w ∂P, a + M₁ w + ∫⁻ t, c (w, t) * u (w, t) ∂I = F w + M₂ w + ∫⁻ t, c (w, t) * v (w, t) ∂I)
    (comp₁ : ∫⁻ w, M₁ w ∂P = ∫⁻ w, ∫⁻ t, v (w, t) * (c (w, t) + e (w, t)) ∂I ∂P)
    (comp₂ : ∫⁻ w, M₂ w ∂P = ∫⁻ w, ∫⁻ t, u (w, t) * (c (w, t) + e (w, t)) ∂I ∂P) :
    ∫⁻ w, F w ∂P ≤ a + ∫⁻ w, ∫⁻ t, e (w, t) ∂I ∂P := by
  have hin {g : Ω × ℝ → ℝ≥0∞} (hg : Measurable g) : Measurable fun w => ∫⁻ t, g (w, t) ∂I :=
    hg.lintegral_prod_right'
  have mul {g h : Ω × ℝ → ℝ≥0∞} (hg : Measurable g) (hh : Measurable h) :
      Measurable fun p => g p * h p := hg.mul hh
  have fin {g : Ω × ℝ → ℝ≥0∞} (hg1 : ∀ p, g p ≤ 1) : ∫⁻ w, ∫⁻ t, c (w, t) * g (w, t) ∂I ∂P ≠ ∞ := by
    refine ne_top_of_le_ne_top (ENNReal.mul_ne_top hC (measure_ne_top I Set.univ))
      ((lintegral_mono (g := fun _ => C * I Set.univ) fun w => ?_).trans (by simp))
    calc _ ≤ ∫⁻ _, C ∂I := lintegral_mono fun t => (mul_le_mul' (hcC _) (hg1 _)).trans_eq (mul_one C)
      _ = _ := lintegral_const C
  have dist {g : Ω × ℝ → ℝ≥0∞} (hg : Measurable g) : ∫⁻ w, ∫⁻ t, g (w, t) * (c (w, t) + e (w, t)) ∂I ∂P =
      (∫⁻ w, ∫⁻ t, c (w, t) * g (w, t) ∂I ∂P) + ∫⁻ w, ∫⁻ t, e (w, t) * g (w, t) ∂I ∂P := by
    rw [← lintegral_add_left (hin (mul hc hg))]
    refine lintegral_congr fun w => ?_
    have h1 : Measurable fun t => c (w, t) * g (w, t) :=
      (mul hc hg).comp (measurable_const.prodMk measurable_id)
    rw [← lintegral_add_left h1]
    exact lintegral_congr fun t => by ring
  have avg := lintegral_congr_ae path
  rw [lintegral_add_right _ (hin (mul hc hu)), lintegral_add_right _ hM₁, lintegral_const, measure_univ,
    mul_one, lintegral_add_right _ (hin (mul hc hv)), lintegral_add_right _ hM₂, comp₁, comp₂, dist hv,
    dist hu] at avg
  have key : a + ∫⁻ w, ∫⁻ t, e (w, t) * v (w, t) ∂I ∂P =
      ∫⁻ w, F w ∂P + ∫⁻ w, ∫⁻ t, e (w, t) * u (w, t) ∂I ∂P := by
    refine (ENNReal.add_left_inj (ENNReal.add_ne_top.2 ⟨fin hu1, fin hv1⟩)).1 ?_
    refine Eq.trans ?_ (avg.trans ?_) <;> ring
  exact (le_self_add.trans_eq key.symm).trans (add_le_add le_rfl (lintegral_mono fun w =>
    lintegral_mono fun t => (mul_le_mul' le_rfl (hv1 _)).trans_eq (mul_one _)))

/-- Cauchy–Schwarz for a change of the starting law. -/
private theorem change_start {Ω : Type*} [MeasurableSpace Ω] {ν π : Measure Ω} [IsProbabilityMeasure ν]
    [IsProbabilityMeasure π] (hac : ν ≪ π) {g : Ω → ℝ≥0∞} (hg : Measurable g) (hg1 : ∀ z, g z ≤ 1)
    {A B : ℝ≥0∞} (hA : ∫⁻ z, ν.rnDeriv π z ^ 2 ∂π ≤ A) (hB : ∫⁻ z, g z ∂π ≤ B) :
    ∫⁻ z, g z ∂ν ≤ (A * B) ^ (1 / 2 : ℝ) := by
  have h := ENNReal.lintegral_mul_le_Lp_mul_Lq π Real.HolderConjugate.two_two
    (Measure.measurable_rnDeriv ν π).aemeasurable hg.aemeasurable
  calc ∫⁻ z, g z ∂ν = ∫⁻ z, (ν.rnDeriv π * g) z ∂π := by
        conv_lhs => rw [← Measure.withDensity_rnDeriv_eq ν π hac]
        exact lintegral_withDensity_eq_lintegral_mul _ (Measure.measurable_rnDeriv ν π) hg
    _ ≤ _ := h
    _ ≤ A ^ (1 / 2 : ℝ) * B ^ (1 / 2 : ℝ) := by
        gcongr
        · exact (lintegral_congr fun z => by norm_cast).trans_le hA
        · refine (lintegral_mono fun z => ?_).trans hB
          calc g z ^ (2 : ℝ) = g z * g z := by rw [← pow_two]; norm_cast
            _ ≤ g z * 1 := by gcongr; exact hg1 z
            _ = _ := mul_one _
    _ = _ := (ENNReal.mul_rpow_of_nonneg _ _ (by norm_num)).symm

set_option maxHeartbeats 1600000 in
set_option maxRecDepth 12000 in
open Classical in
/-- Proposition 4.2 with `c_evt = 1 / 7` and `K_evt = 4`. `ideal` is the state at time `π` of the
ideal half-turn process. `capped L` is the final state of the capped-rate simulation with the cap
`L`, together with its number of gradient queries. The coupling `Γ` draws the clocks of the two
processes together; the start, the reference point and the initial momentum are shared. -/
theorem capped_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (hsmall : (β : ℝ) * η * Real.sqrt (finrank ℝ E) ≤ 1 / 7) :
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
    let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    let ideal : E → E → (E × E) → (ℕ → ℝ) → E × E := fun y xRef z₀ sample =>
      (record y xRef z₀ (ε sample)
        (sInf {n | (tπ : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1)})).elim
        (fun a => Φ y xRef (Real.pi - a.1) a.2) (fun _ => z₀)
    let pass : ℝ → E → E → ℝ × ℝ → ℝ × (E × E) × ℕ → ℝ × (E × E) × ℕ := fun L y xRef a s =>
      if s.1 < Real.pi then
        let u := min a.1 (Real.pi - s.1)
        let z := Φ y xRef u s.2.1
        if s.1 + u < Real.pi then
          (s.1 + u, if a.2 ≤ min 1 (rate xRef z / L) then S xRef z else z, s.2.2 + 1)
        else (s.1 + u, z, s.2.2)
      else s
    let loop : ℝ → E → E → (E × E) → (ℕ → ℝ × ℝ) → ℕ → ℝ × (E × E) × ℕ := fun L y xRef z₀ ω n =>
      Nat.rec (0, z₀, 0) (fun k s => pass L y xRef (ω k) s) n
    let capped : ℝ → E → E → (E × E) → (ℕ → ℝ × ℝ) → (E × E) × ℕ := fun L y xRef z₀ ω =>
      (loop L y xRef z₀ ω (sInf {n | Real.pi ≤ (loop L y xRef z₀ ω n).1})).2
    let Q : ℝ → Measure (ℕ → ℝ × ℝ) := fun L =>
      Measure.infinitePi fun _ : ℕ => (expMeasure L).prod (volume.restrict (Set.Icc 0 1))
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ : Measure E := stdGaussian E
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let π : Measure (E × E) := Measure.map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    let D₂ : Measure (E × E) → Measure (E × E) → EReal := fun ν ν' =>
      if ν ≪ ν' then ENNReal.log (∫⁻ z, ν.rnDeriv ν' z ^ 2 ∂ν') else ⊤
    let ℓ : ℝ → ℝ → ℝ := fun ξ Δ => 4 * (Δ + Real.log (1 / ξ))
    let cap : ℝ → ℝ → ℝ := fun ξ Δ =>
      4 * β * η * (Real.sqrt (finrank ℝ E * ℓ ξ Δ) + ℓ ξ Δ)
    IsProbabilityMeasure π ∧ (∀ y : E, IsProbabilityMeasure (q y)) ∧
    Measurable (fun a : ((E × E) × (E × E)) × (ℕ → ℝ) => ideal a.1.1.1 a.1.1.2 a.1.2 a.2) ∧
    (∀ L : ℝ, 0 < L → IsProbabilityMeasure (Q L) ∧
      Measurable (fun a : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) =>
        capped L a.1.1.1 a.1.1.2 a.1.2 a.2) ∧
      ∀ y xRef : E, ∀ z₀ : E × E,
        (∀ᵐ ω ∂Q L, ∃ n : ℕ, (loop L y xRef z₀ ω n).1 = Real.pi) ∧
        ∫⁻ ω, ((capped L y xRef z₀ ω).2 : ℝ≥0∞) ∂Q L = ENNReal.ofReal (Real.pi * L)) ∧
    ∀ ξ Δ L : ℝ, 0 < ξ → ξ < 1 / 2 → 1 ≤ Δ → cap ξ Δ ≤ L → 0 < L ∧
      ∃ Γ : Kernel (((E × E) × E) × E) ((ℕ → ℝ) × (ℕ → ℝ × ℝ)), IsMarkovKernel Γ ∧
        (∀ s : ((E × E) × E) × E, (Γ s).fst = P ∧ (Γ s).snd = Q L) ∧
        ∀ ν₀ : Measure (E × E), IsProbabilityMeasure ν₀ → D₂ ν₀ π ≤ (Δ : EReal) →
          ∫⁻ z, ∫⁻ xRef, ∫⁻ p₀, Γ ((z, xRef), p₀) {w | (ideal z.2 xRef (z.1, p₀) w.1).1 ≠
            (capped L z.2 xRef (z.1, p₀) w.2).1.1} ∂γ ∂q z.2 ∂ν₀ ≤ ENNReal.ofReal ξ := by
  intro P ε c Φ S rate Λ τ next record eventTime tπ ideal pass loop capped Q q γ μ π D₂ ℓ cap
  let Z := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose
  have hphys := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose_spec
  have hcomp := ActualMarkedBounceCompensator.actual_marked_bounce_compensator hα hαβ hV hH hη hβη
  have hcover := ActualPhysicalTimeCover.actual_fixed_reference_physical_time_cover hα hαβ hV hH hη hβη
  obtain ⟨-, hrecS, -, hrecM, htime, hmono, -⟩ :=
    ActualFiniteJumpRecursion.actual_fixed_reference_finite_jump_recursion hα hαβ hV hH hη hβη
  obtain ⟨-, hflowM, hflow0, hflowadd, -⟩ :=
    ActualHarmonicFlow.actual_harmonic_flow_laws hα hαβ hV hH hη hβη
  obtain ⟨-, hπ, -, -, -, -, -, R, hR, hRq, -, -, -, -, -, -, hcond, -⟩ :=
    ActualOneStepDensity.actual_one_step_density hα hαβ hV hH hη hβη (1 / 2)
      (by norm_num) (by norm_num)
  have hP : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  have hRq' (y : E) : R y = q y := hRq y
  have hq (y : E) : IsProbabilityMeasure (q y) := by rw [← hRq' y]; infer_instance
  have hgrad : Measurable (gradient V) :=
    (TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))).measurable
  have hSM : Measurable fun a : (E × E) × (E × E) => S a.1.2 a.2 := by dsimp only [S]; fun_prop
  have hrateM : Measurable fun a : (E × E) × (E × E) => rate a.1.2 a.2 := by
    dsimp only [rate]; fun_prop
  have hrate0 (xRef : E) (z : E × E) : 0 ≤ rate xRef z :=
    mul_nonneg (Real.sqrt_nonneg _) (le_max_left _ _)
  -- The capped loop is a thinning loop.
  have thin (L : ℝ) (hL : 0 < L) := TechnicalLemmas.Probability.PoissonThinning.poisson_thinning_loop
    (Θ := E × E) (X := E × E) (Φ := fun θ t z => Φ θ.1 θ.2 t z) (S := fun θ z => S θ.2 z)
    (rate := fun θ z => rate θ.2 z) (L := L) (T := Real.pi) hL (fun θ z => hrate0 θ.2 z) hflowM hSM hrateM
    (fun θ z => hflow0 θ.1 θ.2 z) (fun θ s t z _ _ => by rw [add_comm]; exact hflowadd θ.1 θ.2 t s z)
  have hcapM (L : ℝ) (hL : 0 < L) : Measurable (fun a : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) =>
      capped L a.1.1.1 a.1.1.2 a.1.2 a.2) := by
    obtain ⟨-, -, t3, -, -⟩ := thin L hL
    exact (t3.comp ((measurable_fst.fst.prodMk (measurable_const.prodMk
      (measurable_fst.snd.prodMk measurable_const))).prodMk measurable_snd :
        Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) => ((a.1.1, ((0 : ℝ), a.1.2, 0)), a.2))).snd
  have hZm : Measurable fun a : ((E × E) × (E × E)) × ℝ≥0 × (ℕ → ℝ) =>
      Z a.1.1.1 a.1.1.2 a.1.2 a.2.1 a.2.2 := hphys.1
  have hidealM : Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ) =>
      ideal a.1.1.1 a.1.1.2 a.1.2 a.2 := by
    have hε : Measurable ε := by dsimp only [ε]; fun_prop
    have hin : Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ) => (a.1.1, a.1.2, ε a.2) :=
      measurable_fst.fst.prodMk (measurable_fst.snd.prodMk (hε.comp measurable_snd))
    have hg : Measurable fun a : (((E × E) × (E × E)) × (ℕ → ℝ)) × (ℝ≥0 × (E × E)) =>
        Φ a.1.1.1.1 a.1.1.1.2 (Real.pi - a.2.1) a.2.2 :=
      hflowM.comp (measurable_fst.fst.fst.prodMk
        ((measurable_const.sub measurable_snd.fst.coe_nnreal_real).prodMk measurable_snd.snd))
    exact measurable_at_first (fun n => measurableSet_lt measurable_const ((htime (n + 1)).comp hin))
      fun n => measurable_elim ((hrecM n).comp hin)
        (f := fun a b => Φ a.1.1.1 a.1.1.2 (Real.pi - b.1) b.2) (g := fun a _ => a.1.2)
        hg measurable_fst.fst.snd
  -- For a fixed input, the two outputs differ in law by at most the expected excess rate.
  have compare (L : ℝ) (hL : 0 < L) (y r : E) (z₀ : E × E) {f : E × E → ℝ≥0∞} (hf : Measurable f)
      (hf1 : ∀ z, f z ≤ 1) : ∫⁻ w, f (Z y r z₀ tπ w) ∂P ≤ (∫⁻ ω, f (capped L y r z₀ ω).1 ∂Q L) +
        ∫⁻ w, (∫⁻ t in Set.Ioc (0 : ℝ) tπ, ENNReal.ofReal (rate r (Z y r z₀ t.toNNReal w) - L)) ∂P := by
    obtain ⟨hQ, -, -, -, hval⟩ := thin L hL
    have hv := hval (y, r) f hf hf1
    extract_lets value at hv
    obtain ⟨hvm, hvT, hback⟩ := hv
    have hv1 (t : ℝ) (z : E × E) : value t z ≤ 1 := by
      refine (lintegral_mono (g := fun _ => 1) fun ω => hf1 _).trans ?_
      rw [lintegral_one]; exact prob_le_one
    have hSr : Measurable (S r) := hSM.comp ((measurable_const (a := (y, r))).prodMk measurable_id)
    have hrr : Measurable (rate r) := hrateM.comp ((measurable_const (a := (y, r))).prodMk measurable_id)
    have hpath : Measurable fun p : (ℕ → ℝ) × ℝ => Z y r z₀ p.2.toNNReal p.1 :=
      hZm.comp ((measurable_const (a := ((y, r), z₀))).prodMk
        ((measurable_real_toNNReal.comp measurable_snd).prodMk measurable_fst))
    have h₁ := hcomp y r z₀ tπ (fun p => value p.1 (S r p.2))
      (hvm.comp (measurable_fst.prodMk (hSr.comp measurable_snd)))
    have h₂ := hcomp y r z₀ tπ (fun p => value p.1 p.2) hvm
    have split (z : E × E) : ENNReal.ofReal (rate r z) =
        ENNReal.ofReal (min (rate r z) L) + ENNReal.ofReal (rate r z - L) := by
      rcases le_total (rate r z) L with h | h
      · rw [min_eq_left h, ENNReal.ofReal_of_nonpos (sub_nonpos.2 h), add_zero]
      · rw [min_eq_right h, ← ENNReal.ofReal_add hL.le (sub_nonneg.2 h), add_sub_cancel]
    refine excess_bound (I := volume.restrict (Set.Ioc (0 : ℝ) tπ)) (a := value 0 z₀)
      (C := ENNReal.ofReal L) ENNReal.ofReal_ne_top
      (c := fun p => ENNReal.ofReal (min (rate r (Z y r z₀ p.2.toNNReal p.1)) L))
      (e := fun p => ENNReal.ofReal (rate r (Z y r z₀ p.2.toNNReal p.1) - L))
      (u := fun p => value p.2 (Z y r z₀ p.2.toNNReal p.1))
      (v := fun p => value p.2 (S r (Z y r z₀ p.2.toNNReal p.1)))
      (Measurable.tsum h₁.1) (Measurable.tsum h₂.1)
      ((hrr.comp hpath).min measurable_const).ennreal_ofReal
      (hvm.comp (measurable_snd.prodMk hpath)) (hvm.comp (measurable_snd.prodMk (hSr.comp hpath)))
      (fun p => ENNReal.ofReal_le_ofReal (min_le_right _ _)) (fun p => hv1 _ _) (fun p => hv1 _ _) ?_
      (h₁.2.2.trans (lintegral_congr fun w => lintegral_congr fun t => by rw [split]))
      (h₂.2.2.trans (lintegral_congr fun w => lintegral_congr fun t => by rw [split]))
    filter_upwards [hcover y r z₀] with w hw
    refine telescope_along_path (Φ := Φ y r) (S := S r) (r := fun z => ENNReal.ofReal (min (rate r z) L))
      (T := tπ) (rec := record y r z₀ (ε w)) (z := fun t => Z y r z₀ t w) rfl ?_ ?_ ?_ ?_ hback hvT (0, 0)
    · intro n h
      change next y r (ε w n) (record y r z₀ (ε w) n) = _
      rw [h]
    · intro n a b ha hb
      by_cases hτ : τ y r a.2 (ε w n) = ⊤
      · exact absurd ((((hrecS y r z₀ (ε w) n).2 a ha).1.2 hτ).symm.trans hb) Sum.inr_ne_inl
      · have h := Sum.inl.inj ((((hrecS y r z₀ (ε w) n).2 a ha).2 hτ).symm.trans hb)
        rw [← h]
        exact ⟨le_self_add, by rw [NNReal.coe_add, add_sub_cancel_left]⟩
    · obtain ⟨n, ⟨-, hn⟩, -⟩ := hw.1 tπ
      exact ⟨n, hn⟩
    · intro n a t ha hat ht
      have hI : eventTime y r z₀ (ε w) n ≤ (t : WithTop ℝ≥0) := by
        dsimp only [eventTime]
        rw [ha]
        exact WithTop.coe_le_coe.2 hat
      have h := hphys.2.1 y r z₀ w t n a ⟨hI, ht⟩ ha
      rw [NNReal.coe_sub hat] at h
      exact h
  refine ⟨hπ, hq, hidealM, fun L hL => ?_, fun ξ Δ L hξ hξ' hΔ hL => ?_⟩
  · obtain ⟨t1, t2, -, t4, -⟩ := thin L hL
    refine ⟨t1, hcapM L hL, fun y xRef z₀ => ⟨t2 (y, xRef) (0, z₀, 0) Real.pi_pos.le, ?_⟩⟩
    have h := t4 (y, xRef) (0, z₀, 0) Real.pi_pos.le
    simp only [Nat.cast_zero, zero_add, sub_zero] at h
    rw [mul_comm]
    exact h
  · have hlog : 0 < Real.log (1 / ξ) := Real.log_pos (by rw [lt_div_iff₀ hξ]; linarith)
    have hℓ0 : 0 < ℓ ξ Δ := by dsimp only [ℓ]; linarith
    have hβ : 0 < (β : ℝ) := hα.trans_le (by exact_mod_cast hαβ)
    have hcap0 : 0 < cap ξ Δ := by
      have := Real.sqrt_nonneg (finrank ℝ E * ℓ ξ Δ)
      dsimp only [cap]; positivity
    have hL0 : 0 < L := hcap0.trans_le hL
    refine ⟨hL0, ?_⟩
    have hQ : IsProbabilityMeasure (Q L) := (thin L hL0).1
    -- Couple the two final positions for every start, reference point and momentum.
    let f₁ : (((E × E) × E) × E) × (ℕ → ℝ) → E := fun a =>
      (Z a.1.1.1.2 a.1.1.2 (a.1.1.1.1, a.1.2) tπ a.2).1
    let f₂ : (((E × E) × E) × E) × (ℕ → ℝ × ℝ) → E := fun a =>
      (capped L a.1.1.1.2 a.1.1.2 (a.1.1.1.1, a.1.2) a.2).1.1
    have hf₁ : Measurable f₁ := by
      have h : Measurable fun a : (((E × E) × E) × E) × (ℕ → ℝ) =>
          (((a.1.1.1.2, a.1.1.2), (a.1.1.1.1, a.1.2)), tπ, a.2) := by fun_prop
      exact (hZm.comp h).fst
    have hf₂ : Measurable f₂ := by
      have h : Measurable fun a : (((E × E) × E) × E) × (ℕ → ℝ × ℝ) =>
          (((a.1.1.1.2, a.1.1.2), (a.1.1.1.1, a.1.2)), a.2) := by fun_prop
      exact ((hcapM L hL0).comp h).fst.fst
    obtain ⟨Γ, hΓ, hΓ₁, hΓ₂, hΓ₃⟩ := TechnicalLemmas.Probability.MaximalCoupling.exists_maximal_coupling
      (Kernel.const (((E × E) × E) × E) P) (Kernel.const (((E × E) × E) × E) (Q L)) hf₁ hf₂
    have hfst (s : ((E × E) × E) × E) : (Γ s).fst = P := by
      have h := congrArg (fun κ : Kernel (((E × E) × E) × E) (ℕ → ℝ) => κ s) hΓ₁
      rw [Kernel.fst_apply, Kernel.const_apply] at h
      exact h
    have hsnd (s : ((E × E) × E) × E) : (Γ s).snd = Q L := by
      have h := congrArg (fun κ : Kernel (((E × E) × E) × E) (ℕ → ℝ × ℝ) => κ s) hΓ₂
      rw [Kernel.snd_apply, Kernel.const_apply] at h
      exact h
    refine ⟨Γ, hΓ, fun s => ⟨hfst s, hsnd s⟩, fun ν₀ hν₀ hD => ?_⟩
    -- The final positions differ with probability at most the expected excess of the rate.
    have hexc : Measurable fun b : ((((E × E) × E) × E) × (ℕ → ℝ)) × ℝ => ENNReal.ofReal
        (rate b.1.1.1.2 (Z b.1.1.1.1.2 b.1.1.1.2 (b.1.1.1.1.1, b.1.1.2) b.2.toNNReal b.1.2) - L) := by
      have h : Measurable fun b : ((((E × E) × E) × E) × (ℕ → ℝ)) × ℝ =>
          (((b.1.1.1.1.2, b.1.1.1.2), (b.1.1.1.1.1, b.1.1.2)), b.2.toNNReal, b.1.2) := by fun_prop
      have h' : Measurable fun b : ((((E × E) × E) × E) × (ℕ → ℝ)) × ℝ =>
          (b.1.1.1.1.2, b.1.1.1.2) := by fun_prop
      exact ((hrateM.comp (h'.prodMk (hZm.comp h))).sub measurable_const).ennreal_ofReal
    have hexc' : Measurable fun b : (((E × E) × E) × E) × (ℕ → ℝ) => ∫⁻ t in Set.Ioc (0 : ℝ) tπ,
        ENNReal.ofReal (rate b.1.1.2 (Z b.1.1.1.2 b.1.1.2 (b.1.1.1.1, b.1.2) t.toNNReal b.2) - L) :=
      hexc.lintegral_prod_right'
    let G : ((E × E) × E) × E → ℝ≥0∞ := fun s => ∫⁻ w, (∫⁻ t in Set.Ioc (0 : ℝ) tπ,
      ENNReal.ofReal (rate s.1.2 (Z s.1.1.2 s.1.2 (s.1.1.1, s.2) t.toNNReal w) - L)) ∂P
    have hG : Measurable G := hexc'.lintegral_prod_right'
    have hdiff (s : ((E × E) × E) × E) : Γ s {w | f₁ (s, w.1) ≠ f₂ (s, w.2)} ≤ G s := by
      rw [(hΓ₃ s).1]
      refine iSup₂_le fun A hA => tsub_le_iff_left.2 ?_
      simp only [Kernel.const_apply]
      let f : E × E → ℝ≥0∞ := (Prod.fst ⁻¹' A).indicator 1
      have hf : Measurable f := measurable_one.indicator (measurable_fst hA)
      have hf1 (z : E × E) : f z ≤ 1 := Set.indicator_le_self' (fun _ _ => zero_le_one) z
      have m₁ : Measurable fun w : ℕ → ℝ => f₁ (s, w) := hf₁.comp (measurable_const.prodMk measurable_id)
      have m₂ : Measurable fun ω : ℕ → ℝ × ℝ => f₂ (s, ω) :=
        hf₂.comp (measurable_const.prodMk measurable_id)
      have e₁ : P {w | f₁ (s, w) ∈ A} = ∫⁻ w, f (Z s.1.1.2 s.1.2 (s.1.1.1, s.2) tπ w) ∂P :=
        (lintegral_indicator_one (m₁ hA)).symm
      have e₂ : Q L {ω | f₂ (s, ω) ∈ A} = ∫⁻ ω, f (capped L s.1.1.2 s.1.2 (s.1.1.1, s.2) ω).1 ∂Q L :=
        (lintegral_indicator_one (m₂ hA)).symm
      rw [e₁, e₂]
      exact compare L hL0 s.1.1.2 s.1.2 (s.1.1.1, s.2) hf hf1
    -- At equilibrium the average excess is exponentially small.
    have hmean : ∫⁻ z, ∫⁻ r, ∫⁻ p, G ((z, r), p) ∂γ ∂R z.2 ∂π ≤ ENNReal.ofReal (Real.exp (-ℓ ξ Δ)) := by
      refine lintegral_joint_le π R hcond R hG.lintegral_prod_right' fun y => ?_
      rw [hRq']
      have hinv (r : E) (t : ℝ≥0) : MeasurePreserving (fun a : (E × E) × (ℕ → ℝ) => Z y r a.1 t a.2)
          (((q y).prod γ).prod P) ((q y).prod γ) := by
        have h := (hphys.2.2.2.2.1 y r t).1
        have he : (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η))) = q y :=
          congrArg _ (funext fun x => by ring)
        change MeasurePreserving _ ((((volume : Measure E).tilted
          (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).prod γ).prod P) (((volume : Measure E).tilted
          (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).prod γ) at h
        rwa [he] at h
      have hZy : Measurable fun a : (E × (E × E)) × ℝ≥0 × (ℕ → ℝ) => Z y a.1.1 a.1.2 a.2.1 a.2.2 :=
        hZm.comp (((measurable_const.prodMk measurable_fst.fst).prodMk measurable_fst.snd).prodMk
          measurable_snd)
      have hexcess : Measurable fun a : E × (E × E) => ENNReal.ofReal (rate a.1 a.2 - L) :=
        ((hrateM.comp (((measurable_const (a := y)).prodMk measurable_fst).prodMk measurable_snd)).sub
          measurable_const).ennreal_ofReal
      have hstat := stationary_path_integral (q y) γ P hZy hinv hexcess tπ
      have htail := (EventRateTail.event_rate_tail hα hαβ hV hH hη y).2.2 (ℓ ξ Δ) hℓ0.le
      have hfib (x : E) : ∫⁻ r, ∫⁻ p, G (((x, y), r), p) ∂γ ∂q y = ∫⁻ w : (E × E) × (ℕ → ℝ),
          (∫⁻ t in Set.Ioc (0 : ℝ) tπ, ENNReal.ofReal
            (rate w.1.1 (Z y w.1.1 (x, w.1.2) t.toNNReal w.2) - L)) ∂((q y).prod γ).prod P := by
        have h : Measurable fun w : (E × E) × (ℕ → ℝ) => ∫⁻ t in Set.Ioc (0 : ℝ) tπ,
            ENNReal.ofReal (rate w.1.1 (Z y w.1.1 (x, w.1.2) t.toNNReal w.2) - L) :=
          hexc'.comp ((((measurable_const (a := (x, y))).prodMk measurable_fst.fst).prodMk
            measurable_fst.snd).prodMk measurable_snd)
        rw [lintegral_prod _ h.aemeasurable, lintegral_prod _ h.lintegral_prod_right'.aemeasurable]
      calc _ = _ := lintegral_congr hfib
        _ = _ := hstat
        _ ≤ (tπ : ℝ≥0∞) * ENNReal.ofReal
              (2 * β * η * Real.sqrt (finrank ℝ E) * Real.exp (-ℓ ξ Δ)) := by
            gcongr
            exact (lintegral_mono fun w => ENNReal.ofReal_le_ofReal (sub_le_sub_left hL _)).trans htail
        _ ≤ _ := by
            rw [← ENNReal.ofReal_coe_nnreal, ← ENNReal.ofReal_mul tπ.coe_nonneg]
            refine ENNReal.ofReal_le_ofReal ?_
            change Real.pi * _ ≤ _
            have hpi : Real.pi < 3.15 := Real.pi_lt_d2
            have h0 : 0 ≤ (β : ℝ) * η * Real.sqrt (finrank ℝ E) := by positivity
            calc _ = 2 * (Real.pi * ((β : ℝ) * η * Real.sqrt (finrank ℝ E))) * Real.exp (-ℓ ξ Δ) := by ring
              _ ≤ 2 * (3.15 * (1 / 7)) * Real.exp (-ℓ ξ Δ) := by gcongr
              _ ≤ 1 * Real.exp (-ℓ ξ Δ) := by gcongr; norm_num
              _ = _ := one_mul _
    -- The ideal final state is the state of the path at time `π`, up to a null set.
    have hideal (y r : E) (z₀ : E × E) : ∀ᵐ w ∂P, ideal y r z₀ w = Z y r z₀ tπ w := by
      filter_upwards [hcover y r z₀] with w hw
      obtain ⟨n, ⟨h1, h2⟩, -⟩ := hw.1 tπ
      have hn : sInf {m | (tπ : WithTop ℝ≥0) < eventTime y r z₀ (ε w) (m + 1)} = n := by
        refine le_antisymm (Nat.sInf_le h2) (not_lt.1 fun hlt => ?_)
        have h3 := Nat.sInf_mem (s := {m | (tπ : WithTop ℝ≥0) < eventTime y r z₀ (ε w) (m + 1)}) ⟨n, h2⟩
        exact absurd (h3.trans_le ((hmono y r z₀ (ε w)).2 hlt)) (not_lt.2 h1)
      have h3 : (record y r z₀ (ε w) n).elim
        (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤) ≤ (tπ : WithTop ℝ≥0) := h1
      rcases hrec : record y r z₀ (ε w) n with b | b
      · rw [hrec] at h3
        have h4 := hphys.2.1 y r z₀ w tπ n b ⟨h1, h2⟩ hrec
        rw [NNReal.coe_sub (WithTop.coe_le_coe.1 h3)] at h4
        dsimp only [ideal]
        rw [hn, hrec]
        exact h4.symm
      · rw [hrec] at h3
        exact absurd h3 (not_le.2 (WithTop.coe_lt_top tπ))
    have hsame (z : E × E) (r p : E) : Γ ((z, r), p) {w | (ideal z.2 r (z.1, p) w.1).1 ≠
        (capped L z.2 r (z.1, p) w.2).1.1} =
          Γ ((z, r), p) {w | f₁ (((z, r), p), w.1) ≠ f₂ (((z, r), p), w.2)} := by
      refine measure_congr ?_
      have h := hideal z.2 r (z.1, p)
      rw [← hfst ((z, r), p)] at h
      filter_upwards [ae_of_ae_map measurable_fst.aemeasurable h] with w hw
      change ((ideal z.2 r (z.1, p) w.1).1 ≠ _) = (_ ≠ _)
      rw [hw]
    -- Change the starting law.
    have hD' : MeasurableSet {b : (((E × E) × E) × E) × ((ℕ → ℝ) × (ℕ → ℝ × ℝ)) |
        f₁ (b.1, b.2.1) ≠ f₂ (b.1, b.2.2)} :=
      (measurableSet_eq_fun (hf₁.comp (measurable_fst.prodMk measurable_snd.fst))
        (hf₂.comp (measurable_fst.prodMk measurable_snd.snd))).compl
    have hgm : Measurable fun z : E × E => ∫⁻ r, ∫⁻ p,
        Γ ((z, r), p) {w | f₁ (((z, r), p), w.1) ≠ f₂ (((z, r), p), w.2)} ∂γ ∂R z.2 :=
      (Kernel.measurable_kernel_prodMk_left hD').lintegral_prod_right'.lintegral_kernel_prod_right'
        (κ := R.comap Prod.snd measurable_snd)
    have hg1 (z : E × E) : ∫⁻ r, ∫⁻ p,
        Γ ((z, r), p) {w | f₁ (((z, r), p), w.1) ≠ f₂ (((z, r), p), w.2)} ∂γ ∂R z.2 ≤ 1 :=
      (lintegral_mono (g := fun _ => 1) fun r =>
        (lintegral_mono (g := fun _ => 1) fun p => prob_le_one).trans_eq (by simp)).trans_eq (by simp)
    obtain ⟨hac, hsq⟩ : ν₀ ≪ π ∧ ∫⁻ z, ν₀.rnDeriv π z ^ 2 ∂π ≤ ENNReal.ofReal (Real.exp Δ) := by
      dsimp only [D₂] at hD
      split_ifs at hD with h
      · refine ⟨h, ?_⟩
        rw [← EReal.exp_coe, ← ENNReal.exp_log (∫⁻ z, ν₀.rnDeriv π z ^ 2 ∂π)]
        exact EReal.exp_monotone hD
      · exact absurd hD (not_le.2 (EReal.coe_lt_top Δ))
    have hfinal := change_start hac hgm hg1 hsq
      ((lintegral_mono fun z => lintegral_mono fun r => lintegral_mono fun p =>
        hdiff ((z, r), p)).trans hmean)
    simp only [hsame, ← hRq']
    refine hfinal.trans ?_
    rw [← ENNReal.ofReal_mul (Real.exp_pos _).le, ← Real.exp_add,
      ENNReal.ofReal_rpow_of_nonneg (Real.exp_pos _).le (by norm_num), ← Real.exp_mul]
    refine ENNReal.ofReal_le_ofReal ?_
    rw [← Real.le_log_iff_exp_le hξ]
    have e : Real.log (1 / ξ) = -Real.log ξ := by rw [one_div, Real.log_inv]
    dsimp only [ℓ]
    rw [e] at hlog ⊢
    linarith

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.CappedHalfTurn
