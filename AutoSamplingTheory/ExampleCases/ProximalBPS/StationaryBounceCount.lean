import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMarkedBounceCompensator
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepDensity
import AutoSamplingTheory.ExampleCases.ProximalBPS.EventRateTail

/-!
# The stationary number of bounces

Proposition 3.3 of arXiv:2609.06905v1. The expected number of bounces of the ideal half-turn
process is the expected integral of its rate. At equilibrium the state has the same law at every
time, so Lemma A.3 bounds the integrand.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.StationaryBounceCount

open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal
noncomputable section

/-- The expected time integral of a function of the reference point and the state of a
stationary process is the length of the time interval times its mean at equilibrium. The
reference point is drawn first; the position is an independent draw from the same law. -/
private theorem stationary_path_integral {X Ω : Type*} [MeasurableSpace X] [MeasurableSpace Ω]
    (q γ : Measure X) (P : Measure Ω) [IsProbabilityMeasure q] [IsProbabilityMeasure γ]
    [IsProbabilityMeasure P] {Z : X → X × X → ℝ≥0 → Ω → X × X}
    (hZ : Measurable fun a : (X × (X × X)) × ℝ≥0 × Ω => Z a.1.1 a.1.2 a.2.1 a.2.2)
    (hinv : ∀ r : X, ∀ t : ℝ≥0,
      MeasurePreserving (fun a : (X × X) × Ω => Z r a.1 t a.2) ((q.prod γ).prod P) (q.prod γ))
    {g : X × (X × X) → ℝ≥0∞} (hg : Measurable g) (T : ℝ≥0) :
    ∫⁻ x, ∫⁻ w : (X × X) × Ω, (∫⁻ t in Set.Ioc (0 : ℝ) T,
        g (w.1.1, Z w.1.1 (x, w.1.2) t.toNNReal w.2)) ∂(q.prod γ).prod P ∂q =
      T * ∫⁻ a : (X × X) × X, g (a.2, a.1) ∂(q.prod γ).prod q := by
  let G : X × (X × X) × Ω → ℝ≥0∞ := fun a =>
    ∫⁻ t in Set.Ioc (0 : ℝ) T, g (a.1, Z a.1 a.2.1 t.toNNReal a.2.2)
  have hjoint : Measurable fun b : (X × (X × X) × Ω) × ℝ =>
      g (b.1.1, Z b.1.1 b.1.2.1 b.2.toNNReal b.1.2.2) :=
    hg.comp (measurable_fst.fst.prodMk (hZ.comp
      ((measurable_fst.fst.prodMk measurable_fst.snd.fst).prodMk
        (measurable_snd.real_toNNReal.prodMk measurable_fst.snd.snd))))
  have hG : Measurable G := hjoint.lintegral_prod_right'
  have hfix (r : X) : ∫⁻ a : (X × X) × Ω, G (r, a) ∂(q.prod γ).prod P =
      T * ∫⁻ z, g (r, z) ∂q.prod γ := by
    have hr : Measurable fun b : ((X × X) × Ω) × ℝ => g (r, Z r b.1.1 b.2.toNNReal b.1.2) :=
      hjoint.comp ((measurable_const.prodMk measurable_fst).prodMk measurable_snd)
    dsimp only [G]
    rw [lintegral_lintegral_swap hr.aemeasurable]
    have hslice (t : ℝ) : ∫⁻ a : (X × X) × Ω, g (r, Z r a.1 t.toNNReal a.2) ∂(q.prod γ).prod P =
        ∫⁻ z, g (r, z) ∂q.prod γ :=
      (hinv r t.toNNReal).lintegral_comp (hg.comp (measurable_const.prodMk measurable_id))
    simp_rw [hslice]
    rw [lintegral_const, Measure.restrict_apply MeasurableSet.univ, Set.univ_inter,
      Real.volume_Ioc, sub_zero, ENNReal.ofReal_coe_nnreal, mul_comm]
  have hsplit (x : X) : ∫⁻ w : (X × X) × Ω, G (w.1.1, (x, w.1.2), w.2) ∂(q.prod γ).prod P =
      ∫⁻ r, ∫⁻ p, ∫⁻ s, G (r, (x, p), s) ∂P ∂γ ∂q := by
    have h1 : Measurable fun w : (X × X) × Ω => G (w.1.1, (x, w.1.2), w.2) := by fun_prop
    rw [lintegral_prod _ h1.aemeasurable]
    exact lintegral_prod _ h1.lintegral_prod_right'.aemeasurable
  have hmerge (r : X) : ∫⁻ x, ∫⁻ p, ∫⁻ s, G (r, (x, p), s) ∂P ∂γ ∂q =
      ∫⁻ a : (X × X) × Ω, G (r, a) ∂(q.prod γ).prod P := by
    have h1 : Measurable fun a : (X × X) × Ω => G (r, a) := by fun_prop
    rw [lintegral_prod _ h1.aemeasurable]
    exact (lintegral_prod _ h1.lintegral_prod_right'.aemeasurable).symm
  have h3 : Measurable fun a : (X × X) × X × Ω => G (a.1.2, (a.1.1, a.2.1), a.2.2) := by fun_prop
  have hswap : Measurable (Function.uncurry fun x r =>
      ∫⁻ p, ∫⁻ s, G (r, (x, p), s) ∂P ∂γ) := by
    have h4 : Measurable fun b : ((X × X) × X) × Ω => G (b.1.1.2, (b.1.1.1, b.1.2), b.2) := by
      fun_prop
    exact h4.lintegral_prod_right'.lintegral_prod_right'
  calc _ = ∫⁻ x, ∫⁻ r, ∫⁻ p, ∫⁻ s, G (r, (x, p), s) ∂P ∂γ ∂q ∂q := lintegral_congr hsplit
    _ = ∫⁻ r, ∫⁻ x, ∫⁻ p, ∫⁻ s, G (r, (x, p), s) ∂P ∂γ ∂q ∂q :=
        lintegral_lintegral_swap hswap.aemeasurable
    _ = ∫⁻ r, T * ∫⁻ z, g (r, z) ∂q.prod γ ∂q := lintegral_congr fun r => (hmerge r).trans (hfix r)
    _ = _ := by
        have h5 : Measurable fun a : (X × X) × X => g (a.2, a.1) := by fun_prop
        rw [lintegral_prod_symm' _ h5, lintegral_const_mul _ h5.lintegral_prod_left']

/-- A record of the event list lies before time `T` if and only if it is live and its time is at
most `T`. -/
private theorem live_before_iff {X : Type*} (a : (ℝ≥0 × X) ⊕ Unit) (T : ℝ≥0) :
    a.elim (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤) ≤ (T : WithTop ℝ≥0) ↔
      a.elim (fun _ => true) (fun _ => false) = true ∧
        a.elim (fun a => (a.1 : ℝ)) (fun _ => 0) ≤ (T : ℝ) := by
  rcases a with a | a
  · simp only [Sum.elim_inl, WithTop.coe_le_coe, true_and, NNReal.coe_le_coe]
  · simp only [Sum.elim_inr, Bool.false_eq_true, false_and, iff_false]
    exact not_le.mpr (WithTop.coe_lt_top T)

/-- A bound for the average given `Y = y`, uniform in `y`, bounds the average over the joint law. -/
private theorem lintegral_joint_le {X Ω : Type*} [MeasurableSpace X] [MeasurableSpace Ω]
    (π : Measure (X × X)) [IsProbabilityMeasure π] (R : Kernel X X) [IsMarkovKernel R]
    (hR : (π.map Prod.swap).IsCondKernel R) (W : Kernel X Ω) [IsMarkovKernel W]
    {f : (X × X) × Ω → ℝ≥0∞} (hf : Measurable f) {C : ℝ≥0∞}
    (h : ∀ y, ∫⁻ x, ∫⁻ w, f ((x, y), w) ∂W y ∂R y ≤ C) :
    ∫⁻ z, ∫⁻ w, f (z, w) ∂W z.2 ∂π ≤ C := by
  have hF : Measurable fun z : X × X => ∫⁻ w, f (z, w) ∂W z.2 :=
    hf.lintegral_kernel_prod_right' (κ := W.comap Prod.snd measurable_snd)
  have hF' : Measurable fun z : X × X => ∫⁻ w, f (z.swap, w) ∂W z.1 := hF.comp measurable_swap
  have : IsProbabilityMeasure (π.map Prod.swap) :=
    Measure.isProbabilityMeasure_map measurable_swap.aemeasurable
  calc ∫⁻ z, ∫⁻ w, f (z, w) ∂W z.2 ∂π
      = ∫⁻ z, ∫⁻ w, f (z.swap, w) ∂W z.1 ∂π.map Prod.swap :=
        (lintegral_map hF' measurable_swap).symm
    _ = ∫⁻ y, ∫⁻ x, ∫⁻ w, f ((x, y), w) ∂W y ∂R y ∂(π.map Prod.swap).fst := by
        conv_lhs => rw [← (π.map Prod.swap).disintegrate R]
        exact Measure.lintegral_compProd hF'
    _ ≤ ∫⁻ _, C ∂(π.map Prod.swap).fst := lintegral_mono h
    _ = C := by simp

set_option maxHeartbeats 1600000 in
set_option maxRecDepth 12000 in
/-- Proposition 3.3 with `K_id = 2π`. The process is the ideal half-turn process of Algorithm 1,
started at equilibrium; `count` is its number of bounces up to time `π`. -/
theorem stationary_bounce_count
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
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
    IsProbabilityMeasure π ∧ (∀ y : E, IsProbabilityMeasure (M y)) ∧
      Measurable (fun a : ((E × E) × (E × E)) × (ℕ → ℝ) =>
        (count a.1.1.1 a.1.1.2 a.1.2 a.2 : ℝ≥0∞)) ∧
      ∫⁻ z, ∫⁻ w, (count z.2 w.1.1 (z.1, w.1.2) w.2 : ℝ≥0∞) ∂M z.2 ∂π ≤
        ENNReal.ofReal (2 * Real.pi * β * η * Real.sqrt (finrank ℝ E)) := by
  classical
  intro P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ π count
  let Z := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose
  have hphys := (ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη).choose_spec
  have hcomp := ActualMarkedBounceCompensator.actual_marked_bounce_compensator hα hαβ hV hH hη hβη
  obtain ⟨-, -, -, -, htime, -⟩ :=
    ActualFiniteJumpRecursion.actual_fixed_reference_finite_jump_recursion hα hαβ hV hH hη hβη
  have hε : Measurable ε := by dsimp only [ε]; fun_prop
  let ind : ((E × E) × (E × E)) × (ℕ → ℝ) → ℕ → ℝ≥0∞ := fun a n =>
    if eventTime a.1.1.1 a.1.1.2 a.1.2 (ε a.2) (n + 1) ≤ (tπ : WithTop ℝ≥0) then 1 else 0
  have hind (n : ℕ) : Measurable fun a => ind a n := by
    have h := (htime (n + 1)).comp (measurable_fst.fst.prodMk
      (measurable_fst.snd.prodMk (hε.comp measurable_snd)) :
        Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ) => (a.1.1, a.1.2, ε a.2))
    exact Measurable.ite (h measurableSet_Iic) measurable_const measurable_const
  have hcount (a : ((E × E) × (E × E)) × (ℕ → ℝ)) :
      (count a.1.1.1 a.1.1.2 a.1.2 a.2 : ℝ≥0∞) = ∑' n, ind a n := by
    dsimp only [count]
    rw [← ENNReal.tsum_set_one, tsum_subtype _ fun _ => (1 : ℝ≥0∞)]
    exact tsum_congr fun n => by simp only [Set.indicator_apply, Set.mem_ofPred_eq, ind]
  have hcountM : Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ) =>
      (count a.1.1.1 a.1.1.2 a.1.2 a.2 : ℝ≥0∞) := by
    simp_rw [hcount]
    exact Measurable.tsum hind
  obtain ⟨hμ, hπ, -, -, -, -, -, R, hR, hRq, -, -, -, -, -, -, hcond, -⟩ :=
    ActualOneStepDensity.actual_one_step_density hα hαβ hV hH hη hβη (1 / 2)
      (by norm_num) (by norm_num)
  have hP : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  have hRq' (y : E) : R y = q y := hRq y
  have hq (y : E) : IsProbabilityMeasure (q y) := by rw [← hRq' y]; infer_instance
  have hM (y : E) : IsProbabilityMeasure (M y) := by dsimp only [M]; infer_instance
  apply And.intro hπ
  apply And.intro hM
  apply And.intro hcountM
  -- The expected count from a fixed input is the expected integral of the rate.
  have hmean (y r : E) (z₀ : E × E) : ∫⁻ w, (count y r z₀ w : ℝ≥0∞) ∂P =
      ∫⁻ w, (∫⁻ t in Set.Ioc (0 : ℝ) tπ,
        ENNReal.ofReal (rate r (Z y r z₀ t.toNNReal w))) ∂P := by
    have h := (hcomp y r z₀ tπ (fun _ => 1) measurable_const).2.2
    have hl : ∀ w : ℕ → ℝ, (count y r z₀ w : ℝ≥0∞) = ∑' n : ℕ,
        if ((record y r z₀ (ε w) (n + 1)).elim (fun _ => true) (fun _ => false)) = true ∧
          (record y r z₀ (ε w) (n + 1)).elim (fun a => (a.1 : ℝ)) (fun _ => 0) ≤ (tπ : ℝ)
        then (1 : ℝ≥0∞) else 0 := fun w => by
      rw [hcount (((y, r), z₀), w)]
      exact tsum_congr fun n => if_congr (live_before_iff (record y r z₀ (ε w) (n + 1)) tπ) rfl rfl
    simp_rw [hl]
    simp only [one_mul] at h
    exact h
  have hgrad : Measurable (gradient V) :=
    (TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))).measurable
  have hrate : Measurable fun a : E × (E × E) => ENNReal.ofReal (rate a.1 a.2) := by
    dsimp only [rate]; fun_prop
  have hZm : Measurable fun a : ((E × E) × (E × E)) × ℝ≥0 × (ℕ → ℝ) =>
      Z a.1.1.1 a.1.1.2 a.1.2 a.2.1 a.2.2 := hphys.1
  have hinv (y r : E) (t : ℝ≥0) : MeasurePreserving (fun a : (E × E) × (ℕ → ℝ) => Z y r a.1 t a.2)
      (((q y).prod γ).prod P) ((q y).prod γ) := by
    have h := (hphys.2.2.2.2.1 y r t).1
    have he : (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η))) = q y :=
      congrArg _ (funext fun x => by ring)
    change MeasurePreserving _ ((((volume : Measure E).tilted
      (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).prod γ).prod P) (((volume : Measure E).tilted
      (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).prod γ) at h
    rwa [he] at h
  clear_value count
  -- For each `y`, average over the independent position, reference point and momentum.
  have hy (y : E) : ∫⁻ x, ∫⁻ w, (count y w.1.1 (x, w.1.2) w.2 : ℝ≥0∞) ∂M y ∂q y ≤
      ENNReal.ofReal (2 * Real.pi * β * η * Real.sqrt (finrank ℝ E)) := by
    have hZy : Measurable fun a : (E × (E × E)) × ℝ≥0 × (ℕ → ℝ) => Z y a.1.1 a.1.2 a.2.1 a.2.2 :=
      hZm.comp (((measurable_const.prodMk measurable_fst.fst).prodMk measurable_fst.snd).prodMk
        measurable_snd)
    have htail := (EventRateTail.event_rate_tail hα hαβ hV hH hη y).2.2 0 le_rfl
    have hstat := stationary_path_integral (q y) γ P hZy (hinv y) hrate tπ
    have hfib (x : E) : ∫⁻ w, (count y w.1.1 (x, w.1.2) w.2 : ℝ≥0∞) ∂M y =
        ∫⁻ w : (E × E) × (ℕ → ℝ), (∫⁻ t in Set.Ioc (0 : ℝ) tπ, ENNReal.ofReal
          (rate w.1.1 (Z y w.1.1 (x, w.1.2) t.toNNReal w.2))) ∂((q y).prod γ).prod P := by
      have h₁ : Measurable fun w : (E × E) × (ℕ → ℝ) =>
          (count y w.1.1 (x, w.1.2) w.2 : ℝ≥0∞) :=
        hcountM.comp (((measurable_const.prodMk measurable_fst.fst).prodMk
          (measurable_const.prodMk measurable_fst.snd)).prodMk measurable_snd)
      have h₂ : Measurable fun w : (E × E) × (ℕ → ℝ) => ∫⁻ t in Set.Ioc (0 : ℝ) tπ, ENNReal.ofReal
          (rate w.1.1 (Z y w.1.1 (x, w.1.2) t.toNNReal w.2)) := by
        have h₃ : Measurable fun b : ((E × E) × (ℕ → ℝ)) × ℝ => ENNReal.ofReal
            (rate b.1.1.1 (Z y b.1.1.1 (x, b.1.1.2) b.2.toNNReal b.1.2)) :=
          hrate.comp (measurable_fst.fst.fst.prodMk (hZy.comp
            ((measurable_fst.fst.fst.prodMk (measurable_const.prodMk measurable_fst.fst.snd)).prodMk
              (measurable_snd.real_toNNReal.prodMk measurable_fst.snd))))
        exact h₃.lintegral_prod_right'
      change ∫⁻ w, _ ∂((q y).prod γ).prod P = _
      rw [lintegral_prod _ h₁.aemeasurable, lintegral_prod _ h₂.aemeasurable]
      exact lintegral_congr fun a => hmean y a.1 (x, a.2)
    calc _ = _ := lintegral_congr hfib
      _ = _ := hstat
      _ ≤ (tπ : ℝ≥0∞) * ENNReal.ofReal (2 * β * η * Real.sqrt (finrank ℝ E)) := by
          gcongr
          simpa only [mul_zero, Real.sqrt_zero, add_zero, sub_zero, neg_zero, Real.exp_zero,
            mul_one] using htail
      _ = _ := by
          rw [← ENNReal.ofReal_coe_nnreal, ← ENNReal.ofReal_mul tπ.coe_nonneg]
          congr 1
          change Real.pi * _ = _
          ring
  -- Average over `y`.
  let W : Kernel E ((E × E) × (ℕ → ℝ)) := (R ×ₖ Kernel.const E γ) ×ₖ Kernel.const E P
  have hW (y : E) : W y = M y := by
    dsimp only [W, M]
    rw [Kernel.prod_apply, Kernel.prod_apply, Kernel.const_apply, Kernel.const_apply, hRq']
  have hf : Measurable fun b : (E × E) × ((E × E) × (ℕ → ℝ)) =>
      (count b.1.2 b.2.1.1 (b.1.1, b.2.1.2) b.2.2 : ℝ≥0∞) :=
    hcountM.comp (((measurable_fst.snd.prodMk measurable_snd.fst.fst).prodMk
      (measurable_fst.fst.prodMk measurable_snd.fst.snd)).prodMk measurable_snd.snd)
  have h := lintegral_joint_le π R hcond W hf (C := ENNReal.ofReal
    (2 * Real.pi * β * η * Real.sqrt (finrank ℝ E))) fun y => by
      rw [hW, hRq']; exact hy y
  simpa only [hW] using h

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.StationaryBounceCount
