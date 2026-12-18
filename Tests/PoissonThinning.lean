import AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning

/-!
# A check of the thinning loop

The state is `true` until the first accepted candidate and `false` afterwards. The rate is a
constant `r` while the state is `true`. The loop must then find no accepted candidate up to time `T`
with probability `exp (-min r L * T)`: the truncated rate, for `r ≤ L` and for `r > L`.
-/

namespace PoissonThinningTest
open MeasureTheory ProbabilityTheory AutoSamplingTheory.TechnicalLemmas.Probability
open scoped ENNReal
noncomputable section

/-- A bounded function with `u s = 1 - m ∫ₛᵀ u` is an exponential. -/
private theorem exponential_of_mild {u : ℝ → ℝ} {m s T : ℝ} (hu : ∀ a b, IntervalIntegrable u volume a b)
    (hs : s ≤ T) (h : ∀ t ≤ T, u t = 1 - m * ∫ v in t..T, u v) : u s = Real.exp (-(m * (T - s))) := by
  let G : ℝ → ℝ := fun t => 1 - m * ∫ v in t..T, u v
  have hG : Continuous G := by
    have h1 : Continuous fun t => ∫ v in T..t, u v := intervalIntegral.continuous_primitive hu T
    have e : G = fun t => 1 - m * -(∫ v in T..t, u v) := by
      funext t; rw [← intervalIntegral.integral_symm]
    rw [e]; fun_prop
  have hGu : ∀ t ≤ T, G t = 1 - m * ∫ v in t..T, G v := fun t ht => by
    have e : ∫ v in t..T, G v = ∫ v in t..T, u v :=
      intervalIntegral.integral_congr fun v hv => (h v (Set.uIcc_of_le ht ▸ hv).2).symm
    rw [e]
  let K : ℝ → ℝ := fun t => (1 - m * ∫ v in t..T, G v) * Real.exp (-(m * t))
  have hK (t : ℝ) : HasDerivAt K ((m * G t - m * (1 - m * ∫ v in t..T, G v)) * Real.exp (-(m * t))) t := by
    have h1 := (intervalIntegral.integral_hasDerivAt_left (hG.intervalIntegrable t T)
      hG.stronglyMeasurable.stronglyMeasurableAtFilter hG.continuousAt).const_mul m |>.const_sub 1
    have h2 := ((hasDerivAt_id' t).const_mul m).neg.exp
    exact (h1.mul h2).congr_deriv (by
      change -(m * -G t) * Real.exp (-(m * t)) +
        (1 - m * ∫ v in t..T, G v) * (Real.exp (-(m * t)) * -(m * 1)) = _
      ring)
  have hconst := constant_of_has_deriv_right_zero (f := K) (a := s) (b := T)
    (fun t _ => (hK t).continuousAt.continuousWithinAt) (fun t ht => by
      have := (hK t).hasDerivWithinAt (s := Set.Ici t)
      rw [← hGu t ht.2.le, sub_self, zero_mul] at this
      exact this) T ⟨hs, le_rfl⟩
  have e1 : K T = Real.exp (-(m * T)) := by simp [K]
  have e2 : K s = u s * Real.exp (-(m * s)) := by
    change (1 - m * ∫ v in s..T, G v) * _ = _
    rw [← hGu s hs]
    exact congrArg (· * _) (h s hs).symm
  rw [e1, e2] at hconst
  have e3 : Real.exp (-(m * s)) ≠ 0 := (Real.exp_pos _).ne'
  rw [← mul_left_inj' e3, ← hconst, ← Real.exp_add]
  ring_nf

/-- The probability of no accepted candidate on `[0, T]`, for a constant rate `r` and a cap `L`. -/
theorem no_event_probability {r L T : ℝ} (hr : 0 ≤ r) (hL : 0 < L) (hT : 0 ≤ T) :
    let pass : ℝ × ℝ → ℝ × Bool × ℕ → ℝ × Bool × ℕ := fun a s =>
      if s.1 < T then
        let u := min a.1 (T - s.1)
        if s.1 + u < T then
          (s.1 + u, if a.2 ≤ min 1 ((if s.2.1 then r else 0) / L) then false else s.2.1, s.2.2 + 1)
        else (s.1 + u, s.2.1, s.2.2)
      else s
    let loop : (ℕ → ℝ × ℝ) → ℕ → ℝ × Bool × ℕ := fun ω n =>
      Nat.rec (0, true, 0) (fun k s => pass (ω k) s) n
    Measure.infinitePi (fun _ : ℕ => (expMeasure L).prod (volume.restrict (Set.Icc 0 1)))
      {ω | (loop ω (sInf {n | T ≤ (loop ω n).1})).2.1 = true} = ENNReal.ofReal (Real.exp (-(min r L * T))) := by
  intro pass loop
  let m := min r L
  have hm : 0 ≤ m := le_min hr hL.le
  let f : Bool → ℝ≥0∞ := fun z => if z then 1 else 0
  have hf (z : Bool) : f z ≤ 1 := by cases z <;> simp [f]
  obtain ⟨hQ, -, hfin, -, hback⟩ := PoissonThinning.poisson_thinning_loop (Θ := Unit) (X := Bool)
    (Φ := fun _ _ z => z) (S := fun _ _ => false) (rate := fun _ z => if z then r else 0) (L := L) (T := T)
    hL (fun _ z => by cases z <;> simp [hr]) (by fun_prop) (by fun_prop)
    (measurable_of_countable (fun z : Bool => if z then r else 0) |>.comp measurable_snd)
    (fun _ _ => rfl) (fun _ _ _ _ _ _ => rfl)
  obtain ⟨hval, hend, hmild⟩ := hback () f (measurable_of_countable f) hf
  generalize hQ' : Measure.infinitePi (fun _ : ℕ => (expMeasure L).prod
      ((volume : Measure ℝ).restrict (Set.Icc 0 1))) = Q
    at hQ hfin hval hend hmild ⊢
  -- The mean of `f` at the final state, as a function of the starting time and state.
  let final : ℝ × Bool × ℕ → (ℕ → ℝ × ℝ) → ℝ × Bool × ℕ := fun s ω =>
    Nat.rec (motive := fun _ => ℝ × Bool × ℕ) s (fun k s => pass (ω k) s)
      (sInf {n : ℕ | T ≤ (Nat.rec (motive := fun _ => ℝ × Bool × ℕ) s (fun k s => pass (ω k) s) n).1})
  let value : ℝ → Bool → ℝ≥0∞ := fun t z => ∫⁻ ω, f (final (t, z, 0) ω).2.1 ∂Q
  change Measurable fun a : ℝ × Bool => value a.1 a.2 at hval
  change ∀ z, value T z = f z at hend
  have mild : ∀ s z, s ≤ T → value s z + ∫⁻ v in Set.Ioc s T,
      ENNReal.ofReal (min (if z then r else 0) L) * value v z =
        f z + ∫⁻ v in Set.Ioc s T, ENNReal.ofReal (min (if z then r else 0) L) * value v false :=
    fun s z hs => hend z ▸ hmild s T z hs le_rfl
  have le1 (t : ℝ) (z : Bool) : value t z ≤ 1 := (lintegral_mono fun ω => hf _).trans (by simp)
  -- After the first accepted candidate nothing changes any more.
  have dead (s : ℝ) (hs : s ≤ T) : value s false = 0 := by
    have h := mild s false hs
    simpa [min_eq_left hL.le, f] using h
  let u : ℝ → ℝ := fun t => (value t true).toReal
  have hum : Measurable u := (hval.comp (measurable_id.prodMk measurable_const)).ennreal_toReal
  have hu1 (t : ℝ) : u t ≤ 1 := ENNReal.toReal_le_of_le_ofReal zero_le_one (by simpa using le1 t true)
  have hui (a b : ℝ) : IntervalIntegrable u volume a b :=
    (intervalIntegrable_const (c := (1 : ℝ))).mono_fun hum.aestronglyMeasurable
      (ae_of_all _ fun t => by
        dsimp only
        rw [Real.norm_of_nonneg ENNReal.toReal_nonneg, norm_one]; exact hu1 t)
  have hfin' (t : ℝ) : value t true = ENNReal.ofReal (u t) :=
    (ENNReal.ofReal_toReal (ne_top_of_le_ne_top ENNReal.one_ne_top (le1 t true))).symm
  have alive : ∀ t ≤ T, u t = 1 - m * ∫ v in t..T, u v := fun t ht => by
    have h := mild t true ht
    have e0 : ∫⁻ v in Set.Ioc t T, ENNReal.ofReal (min (if true then r else 0) L) * value v false = 0 := by
      rw [setLIntegral_congr_fun measurableSet_Ioc (g := fun _ => 0) fun v hv => by rw [dead v hv.2, mul_zero]]
      simp
    have e1 : ∫⁻ v in Set.Ioc t T, ENNReal.ofReal (min (if true then r else 0) L) * value v true =
        ENNReal.ofReal (m * ∫ v in t..T, u v) := by
      simp only [if_true, hfin']
      rw [lintegral_const_mul _ hum.ennreal_ofReal, intervalIntegral.integral_of_le ht,
        ENNReal.ofReal_mul hm, ofReal_integral_eq_lintegral_ofReal
          ((intervalIntegrable_iff_integrableOn_Ioc_of_le ht).1 (hui t T))
          (ae_of_all _ fun _ => ENNReal.toReal_nonneg)]
    have hi : 0 ≤ m * ∫ v in t..T, u v :=
      mul_nonneg hm (intervalIntegral.integral_nonneg ht fun _ _ => ENNReal.toReal_nonneg)
    rw [e0, e1, hfin', ← ENNReal.ofReal_add ENNReal.toReal_nonneg hi] at h
    have h' := congrArg ENNReal.toReal h
    rw [ENNReal.toReal_ofReal (add_nonneg ENNReal.toReal_nonneg hi)] at h'
    simp only [f, if_true, add_zero, ENNReal.toReal_one] at h'
    linarith
  have hexp := exponential_of_mild hui hT alive
  rw [sub_zero] at hexp
  rw [← hexp, ← hfin']
  have hset : MeasurableSet {ω | (loop ω (sInf {n | T ≤ (loop ω n).1})).2.1 = true} := by
    have h := (hfin.comp (measurable_const.prodMk measurable_id :
      Measurable fun ω : ℕ → ℝ × ℝ => (((), ((0 : ℝ), true, 0)), ω))).snd.fst
    exact h (measurableSet_singleton true)
  rw [← lintegral_indicator_one hset]
  exact lintegral_congr fun ω => by simp only [Set.indicator_apply, Set.mem_ofPred_eq, Pi.one_apply, f]; rfl
end
end PoissonThinningTest

#print axioms PoissonThinningTest.no_event_probability
#print axioms AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning.poisson_thinning_loop
