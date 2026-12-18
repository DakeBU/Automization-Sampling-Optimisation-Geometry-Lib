import AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.IdealRGOIdentification
import AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.PoissonRejection
import AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.TerminalSamplerAccuracyCost
import AutoSamplingTheory.TechnicalLemmas.Analysis.Calculus.Gradient
import AutoSamplingTheory.TechnicalLemmas.Analysis.QuadraticRegularization
import AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
import Mathlib.Analysis.Complex.ExponentialBounds

/-!
# The restricted Gaussian oracle of Proximal BPS

Theorem 4.1 of arXiv:2609.06905v1. The conditional law of `X` given `Y = y` is sampled by
first-order rejection. A Gaussian proposal is centred at `y - η ∇V(x̂)`, where `x̂` is an approximate
proximal point. It is accepted with a probability that is estimated without bias from gradients of
`V` at random points. The sampler and its accuracy come from the theory of first-order rejection
sampling, which is formalized in the Smoothed Picard HMC folder. Here it is specialized to the
conditional law of Proximal BPS, with one source of randomness for all inputs `(y, x̂)`.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.RestrictedGaussianOracle

open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal
open private firstOutput totalCost attemptLaw accepted unitUniform from
  AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.PoissonRejection
open private cachedEstimator from
  AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.TerminalSamplerAccuracyCost
open private ideal_volume_law from
  AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.IdealRGOIdentification
open private measurable_at_first from
  AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
noncomputable section

/-- An exponential tilt by a function of `f` can be applied after the map `f`. -/
private theorem map_tilted_comp {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    (μ : Measure X) {f : X → Y} (hf : Measurable f) {g : Y → ℝ} (hg : Measurable g) :
    (μ.tilted fun x => g (f x)).map f = (μ.map f).tilted g := by
  ext s hs
  rw [Measure.map_apply hf hs, tilted_apply' _ _ (hf hs), tilted_apply' _ _ hs,
    setLIntegral_map hs (by fun_prop) hf, integral_map hf.aemeasurable (by fun_prop)]

/-- The first accepted entry, and the number of evaluations up to it. -/
private theorem first_accepted {Y X : Type*} (A : Set Y) (g : Y → X) (x₀ : X) (c : Y → ℕ)
    {ω : ℕ → Y} (h : ∃ n, ω n ∈ A) :
    firstOutput A g x₀ ω = g (ω (sInf {n | ω n ∈ A})) ∧
      totalCost A (fun y => (c y : ℝ≥0∞)) ω =
        ((∑ n ∈ Finset.range (sInf {n | ω n ∈ A} + 1), c (ω n) : ℕ) : ℝ≥0∞) := by
  classical
  have hN : sInf {n | ω n ∈ A} = Nat.find h := Nat.sInf_def h
  constructor
  · unfold firstOutput
    rw [dif_pos h, hN]
  · unfold totalCost
    rw [tsum_eq_sum (s := Finset.range (sInf {n | ω n ∈ A} + 1))]
    · push_cast
      refine Finset.sum_congr rfl fun n hn => if_pos fun i hi => ?_
      rw [Finset.mem_range, hN] at hn
      exact Nat.find_min h (by omega)
    · intro n hn
      rw [Finset.mem_range, not_lt, hN] at hn
      exact if_neg fun hall => hall _ hn (Nat.find_spec h)

/-- A bound on the second moment of a density gives a bound on the chi-square divergence. -/
private theorem chi_square_le {X : Type*} [MeasurableSpace X] {μ ν : Measure X} [SigmaFinite μ]
    [SigmaFinite ν] (hi : Integrable (fun x => (μ.rnDeriv ν x).toReal ^ (2 : ℝ)) ν) {c : ℝ}
    (hc : 0 ≤ c) (hb : ∫ x, (μ.rnDeriv ν x).toReal ^ (2 : ℝ) ∂ν ≤ 1 + c) :
    (∫⁻ x, μ.rnDeriv ν x ^ 2 ∂ν) - 1 ≤ ENNReal.ofReal c := by
  have e : ∫⁻ x, μ.rnDeriv ν x ^ 2 ∂ν =
      ENNReal.ofReal (∫ x, (μ.rnDeriv ν x).toReal ^ (2 : ℝ) ∂ν) := by
    rw [ofReal_integral_eq_lintegral_ofReal hi (Filter.Eventually.of_forall fun x => by positivity)]
    refine lintegral_congr_ae ((μ.rnDeriv_lt_top ν).mono fun x hx => ?_)
    show μ.rnDeriv ν x ^ 2 = ENNReal.ofReal ((μ.rnDeriv ν x).toReal ^ (2 : ℝ))
    rw [Real.rpow_two, ENNReal.ofReal_pow ENNReal.toReal_nonneg, ENNReal.ofReal_toReal hx.ne]
  rw [e]
  calc ENNReal.ofReal _ - 1 ≤ ENNReal.ofReal (1 + c) - 1 :=
        tsub_le_tsub_right (ENNReal.ofReal_le_ofReal hb) 1
    _ = ENNReal.ofReal c := by
        rw [ENNReal.ofReal_add zero_le_one hc, ENNReal.ofReal_one,
          ENNReal.add_sub_cancel_left ENNReal.one_ne_top]

/-- The step condition (4.3) gives the step condition of the rejection sampler. -/
private theorem step_condition {β η d L : ℝ} (hβ : 0 ≤ β) (hη : 0 < η) (hd : 0 ≤ d)
    (hL : Real.log 2 < L) (h : 256 * β * (Real.sqrt (d * L) + L) ≤ η⁻¹) :
    64 * β * (Real.sqrt (d * (2 + L)) + (2 + L)) ≤ 1 / η ∧ β * η < 1 := by
  have hlog : (0.69 : ℝ) < Real.log 2 := by
    have := Real.log_two_gt_d9; norm_num at this ⊢; linarith
  have hL0 : 0 < L := by linarith
  have hs : Real.sqrt (d * (2 + L)) ≤ 2 * Real.sqrt (d * L) := by
    have e : (2 : ℝ) * Real.sqrt (d * L) = Real.sqrt (4 * (d * L)) := by
      rw [Real.sqrt_mul (show (0 : ℝ) ≤ 4 by norm_num) (d * L), show (4 : ℝ) = 2 ^ 2 by norm_num,
        Real.sqrt_sq (by norm_num)]
    rw [e]
    exact Real.sqrt_le_sqrt (by nlinarith)
  have hsq : 0 ≤ Real.sqrt (d * L) := Real.sqrt_nonneg _
  refine ⟨?_, ?_⟩
  · rw [one_div]
    refine le_trans ?_ h
    nlinarith [mul_nonneg hβ hsq, mul_nonneg hβ hL0.le, mul_le_mul_of_nonneg_left hs hβ]
  · have h1 : 256 * β * L ≤ η⁻¹ := le_trans (by nlinarith [mul_nonneg hβ hsq]) h
    have h2 := mul_le_mul_of_nonneg_right h1 hη.le
    rw [inv_mul_cancel₀ hη.ne'] at h2
    nlinarith [mul_nonneg hβ hη.le]

open Classical in
/-- **Theorem 4.1 of arXiv:2609.06905v1**, with `K_RGO = 256`. The random input `ω` of the sampler is
a sequence of independent attempts, whose law does not depend on `y` and `x̂`. The sampler queries
`∇V` once at `x̂` and once for every factor of every attempt up to the first accepted one. -/
theorem restricted_gaussian_oracle
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] [Nontrivial E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) :
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ : Measure E := stdGaussian E
    let attempt : Measure (E × ℕ × (ℕ → ℝ × E) × ℝ) :=
      γ.prod ((poissonMeasure 2).prod
        ((Measure.infinitePi (fun _ : ℕ => (volume.restrict (Set.Ioc (0 : ℝ) 1)).prod γ)).prod
          (volume.restrict (Set.Icc (0 : ℝ) 1))))
    let R : Measure (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) := Measure.infinitePi (fun _ : ℕ => attempt)
    let centre : E → E → E := fun y xh => y - η • gradient V xh
    let arc : E → E → E → ℝ × E → E := fun y xh z w =>
      centre y xh + (Real.sqrt η * Real.sin (Real.pi / 2 * w.1)) • z +
        (Real.sqrt η * Real.cos (Real.pi / 2 * w.1)) • w.2
    let velocity : E → ℝ × E → E := fun z w => (Real.sqrt η * (Real.pi / 2)) •
      (Real.cos (Real.pi / 2 * w.1) • z - Real.sin (Real.pi / 2 * w.1) • w.2)
    let factor : E → E → E → ℝ × E → ℝ := fun y xh z w =>
      (1 + min 1 (max (-1) (inner ℝ (velocity z w)
        (gradient V xh - gradient V (arc y xh z w))))) / 2
    let accept : E → E → E × ℕ × (ℕ → ℝ × E) × ℝ → Prop := fun y xh a =>
      a.2.2.2 ≤ ∏ i ∈ Finset.range a.2.1, factor y xh a.1 (a.2.2.1 i)
    let first : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → ℕ := fun y xh ω =>
      sInf {n | accept y xh (ω n)}
    let draw : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → E := fun y xh ω =>
      centre y xh + Real.sqrt η • (ω (first y xh ω)).1
    let queries : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → ℕ := fun y xh ω =>
      1 + ∑ n ∈ Finset.range (first y xh ω + 1), (ω n).2.1
    let chiSq : Measure E → Measure E → ℝ≥0∞ := fun ν ν' =>
      if ν ≪ ν' then (∫⁻ x, ν.rnDeriv ν' x ^ 2 ∂ν') - 1 else ∞
    IsProbabilityMeasure R ∧
    Measurable (fun a : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) => draw a.1.1 a.1.2 a.2) ∧
    Measurable (fun a : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) => queries a.1.1 a.1.2 a.2) ∧
    (∀ y xh : E, (∀ᵐ ω ∂R, ∃ n : ℕ, accept y xh (ω n)) ∧
      ∫⁻ ω, (queries y xh ω : ℝ≥0∞) ∂R ≤ ENNReal.ofReal (1 + 2 * Real.exp 2)) ∧
    ∀ δ : ℝ, 0 < δ → δ < 1 / 2 →
      256 * (β : ℝ) * (Real.sqrt (finrank ℝ E * Real.log (1 / δ)) + Real.log (1 / δ)) ≤ η⁻¹ →
      ∀ y xh : E, ‖y - η • gradient V xh - xh‖ ≤ Real.sqrt (finrank ℝ E * η) →
        IsProbabilityMeasure (q y) ∧ IsProbabilityMeasure (R.map (draw y xh)) ∧
        chiSq (q y) (R.map (draw y xh)) ≤ ENNReal.ofReal (δ ^ 2) ∧
        chiSq (R.map (draw y xh)) (q y) ≤ ENNReal.ofReal (δ ^ 2) := by
  classical
  intro q γ attempt R centre arc velocity factor accept first draw queries chiSq
  have hβ : 0 < (β : ℝ) := hα.trans_le (by exact_mod_cast hαβ)
  have hg : Measurable (gradient V) :=
    (AutoSamplingTheory.TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))).measurable
  let ν : Measure (ℝ × E) := (volume.restrict (Set.Ioc (0 : ℝ) 1)).prod γ
  let W : ((E × E) × E) × (ℝ × E) → ℝ := fun p => min 1 (max (-1) (inner ℝ (velocity p.1.2 p.2)
    (gradient V p.1.1.2 - gradient V (arc p.1.1.1 p.1.1.2 p.1.2 p.2))))
  have hu1 : IsProbabilityMeasure (volume.restrict (Set.Ioc (0 : ℝ) 1)) := ⟨by simp⟩
  have hu2 : IsProbabilityMeasure (volume.restrict (Set.Icc (0 : ℝ) 1)) := ⟨by simp⟩
  have hν : IsProbabilityMeasure ν := by dsimp only [ν, γ]; infer_instance
  have hatt : IsProbabilityMeasure attempt := by dsimp only [attempt, γ]; infer_instance
  have hRp : IsProbabilityMeasure R := by dsimp only [R]; infer_instance
  have hcentre : Measurable fun a : E × E => centre a.1 a.2 := by dsimp only [centre]; fun_prop
  have hW : Measurable W := by dsimp only [W, velocity, arc, centre]; fun_prop
  have hb (s : E × E) (x : E) (z : ℝ × E) : |W ((s, x), z)| ≤ 1 :=
    abs_le.2 ⟨le_min (by norm_num) (le_max_left _ _), min_le_left _ _⟩
  obtain ⟨Rk, -, hRk⟩ :=
    SmoothedPicardHMC.PoissonRejection.poisson_rejection_output (Kernel.const (E × E) γ) ν W hW 1
      one_pos hb 0
  have hatteq : attemptLaw γ ν (⟨2 * 1, by positivity⟩ : ℝ≥0) = attempt := by
    have e : (⟨2 * 1, by positivity⟩ : ℝ≥0) = 2 := by simp only [mul_one]; rfl
    rw [e]
    rfl
  have hacc (y xh : E) : accepted (fun p : E × (ℝ × E) => W (((y, xh), p.1), p.2)) 1 =
      {a | accept y xh a} := by
    ext a
    change a.2.2.2 ≤ ∏ i : Fin a.2.1, (1 + W (((y, xh), a.1), a.2.2.1 i.val)) / (2 * 1) ↔
      a.2.2.2 ≤ ∏ i ∈ Finset.range a.2.1, factor y xh a.1 (a.2.2.1 i)
    rw [Finset.prod_range, mul_one]
  have hsampler (y xh : E) :
      Measurable (firstOutput {a | accept y xh a} Prod.fst (0 : E)) ∧
      R.map (firstOutput {a | accept y xh a} Prod.fst 0) =
        γ.tilted (fun z => ∫ w, W (((y, xh), z), w) ∂ν) ∧
      R {ω | ∀ n, ω n ∉ {a | accept y xh a}} = 0 ∧
      ∫⁻ ω, totalCost {a | accept y xh a} (fun a => (a.2.1 : ℝ≥0∞)) ω ∂R ≤
        ENNReal.ofReal (2 * Real.exp 2) := by
    obtain ⟨hmeas, hmap, htilt, -, -, -, hnever, -, -, -, hcost⟩ := hRk (y, xh)
    rw [htilt] at hmap
    simp only [Kernel.const_apply, hatteq, hacc] at hmeas hmap hnever hcost
    simp only [mul_one] at hcost
    exact ⟨hmeas, hmap, hnever, hcost⟩
  have hD (n : ℕ) : MeasurableSet
      {a : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) | accept a.1.1 a.1.2 (a.2 n)} := by
    have hfac : Measurable fun p : ((E × E) × E) × (ℝ × E) =>
        factor p.1.1.1 p.1.1.2 p.1.2 p.2 := by
      dsimp only [factor, velocity, arc, centre]; fun_prop
    clear_value factor
    have hprod : Measurable fun p : ℕ × ((E × E) × E × (ℕ → ℝ × E)) =>
        ∏ i ∈ Finset.range p.1, factor p.2.1.1 p.2.1.2 p.2.2.1 (p.2.2.2 i) := by
      refine measurable_from_prod_countable_right fun n => ?_
      change Measurable fun r : (E × E) × E × (ℕ → ℝ × E) =>
        ∏ i ∈ Finset.range n, factor r.1.1 r.1.2 r.2.1 (r.2.2 i)
      exact Finset.measurable_fun_prod (Finset.range n) fun i _ =>
        hfac.comp (by fun_prop : Measurable fun r : (E × E) × E × (ℕ → ℝ × E) =>
          ((r.1, r.2.1), r.2.2 i))
    exact measurableSet_le (f := fun a => (a.2 n).2.2.2) (by fun_prop)
      (hprod.comp (by fun_prop : Measurable
        fun a : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) =>
          ((a.2 n).2.1, (a.1, (a.2 n).1, (a.2 n).2.2.1))))
  have hdraw : Measurable fun a : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) =>
      draw a.1.1 a.1.2 a.2 :=
    measurable_at_first hD
      (F := fun n a => centre a.1.1 a.1.2 + Real.sqrt η • (a.2 n).1) fun n => by
        dsimp only [centre]; fun_prop
  have hqueries : Measurable fun a : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) =>
      queries a.1.1 a.1.2 a.2 :=
    measurable_at_first hD
      (F := fun n a => 1 + ∑ k ∈ Finset.range (n + 1), (a.2 k).2.1) fun n => by fun_prop
  refine ⟨hRp, hdraw, hqueries, fun y xh => ?_, fun δ hδ hδ' hstep y xh hres => ?_⟩
  · obtain ⟨-, -, hnever, hcost⟩ := hsampler y xh
    have hae : ∀ᵐ ω ∂R, ∃ n, accept y xh (ω n) := by
      rw [ae_iff]
      refine Eq.trans (congrArg R ?_) hnever
      ext ω
      simp only [not_exists, Set.mem_ofPred_eq]
    refine ⟨hae, ?_⟩
    calc ∫⁻ ω, (queries y xh ω : ℝ≥0∞) ∂R
        = ∫⁻ ω, 1 + totalCost {a | accept y xh a} (fun a => (a.2.1 : ℝ≥0∞)) ω ∂R := by
          refine lintegral_congr_ae (hae.mono fun ω hω => ?_)
          change ((1 + ∑ n ∈ Finset.range (sInf {n | accept y xh (ω n)} + 1), (ω n).2.1 : ℕ) :
            ℝ≥0∞) = 1 + totalCost {a | accept y xh a} (fun a => (a.2.1 : ℝ≥0∞)) ω
          rw [(first_accepted {a | accept y xh a} Prod.fst (0 : E) (fun a => a.2.1) hω).2,
            Nat.cast_add, Nat.cast_one]
          rfl
      _ = 1 + ∫⁻ ω, totalCost {a | accept y xh a} (fun a => (a.2.1 : ℝ≥0∞)) ω ∂R := by
          rw [lintegral_add_left measurable_const, lintegral_const, measure_univ, mul_one]
      _ ≤ 1 + ENNReal.ofReal (2 * Real.exp 2) := add_le_add le_rfl hcost
      _ = ENNReal.ofReal (1 + 2 * Real.exp 2) := by
          rw [ENNReal.ofReal_add zero_le_one (by positivity), ENNReal.ofReal_one]
  · have hd1 : 0 < (finrank ℝ E : ℝ) := Nat.cast_pos.2 finrank_pos
    have hL : Real.log 2 < Real.log (1 / δ) :=
      Real.log_lt_log (by norm_num) (by rw [lt_div_iff₀ hδ]; linarith)
    obtain ⟨hstep', hβη⟩ := step_condition hβ.le hη hd1.le hL hstep
    have hlip : LipschitzWith β (gradient V) := by
      have hh := (AutoSamplingTheory.TechnicalLemmas.Analysis.QuadraticRegularization.strongConvexOn_and_lipschitzWith_gradient_add_quadratic
        (r := 0) hV hH (0 : E)).2
      simpa using hh
    have hVd : Differentiable ℝ V := hV.differentiable (by norm_num)
    obtain ⟨-, -, -, -, hqh, hpi, hpq, hqp, hfi, hri, -, -, hfb, hrb, -, -, -, -⟩ :=
      SmoothedPicardHMC.TerminalSamplerAccuracyCost.terminal_sampler_accuracy_cost V hVd η β 2 δ
        hη hβ le_rfl hδ hδ'.le hd1 hlip y xh hres hstep'
    let νS : Measure (ℝ × E) :=
      (volume.restrict (Set.Ioc (0 : ℝ) 1)).prod (γ.map fun z => Real.sqrt η • z)
    let mS : E → ℝ := fun x => ∫ a, min 1 (max (-1)
      (cachedEstimator V (centre y xh) (gradient V xh) (x, a))) ∂νS
    let aff : E → E := fun z => centre y xh + Real.sqrt η • z
    have haff : Measurable aff := by dsimp only [aff]; fun_prop
    have hest : Measurable fun p : E × (ℝ × E) =>
        min 1 (max (-1) (cachedEstimator V (centre y xh) (gradient V xh) p)) := by
      unfold cachedEstimator; fun_prop
    have hmS : Measurable mS := hest.stronglyMeasurable.integral_prod_right'.measurable
    have hmean (z : E) : ∫ w, W (((y, xh), z), w) ∂ν = mS (aff z) := by
      have hscale : ν.map (fun p : ℝ × E => (p.1, Real.sqrt η • p.2)) = νS := by
        have h := (Measure.map_prod_map (volume.restrict (Set.Ioc (0 : ℝ) 1)) γ measurable_id
          (show Measurable (fun z : E => Real.sqrt η • z) by fun_prop)).symm
        simp only [Measure.map_id] at h
        exact h
      change _ = ∫ a, min 1 (max (-1)
        (cachedEstimator V (centre y xh) (gradient V xh) (aff z, a))) ∂νS
      rw [← hscale, integral_map (μ := ν) (φ := fun p : ℝ × E => (p.1, Real.sqrt η • p.2))
        (f := fun a => min 1 (max (-1) (cachedEstimator V (centre y xh) (gradient V xh) (aff z, a))))
        (by fun_prop) (hest.comp measurable_prodMk_left).aestronglyMeasurable]
      refine integral_congr_ae (Filter.Eventually.of_forall fun w => ?_)
      change min 1 (max (-1) (inner ℝ (velocity z w) (gradient V xh - gradient V (arc y xh z w)))) =
        min 1 (max (-1) (cachedEstimator V (centre y xh) (gradient V xh)
          (aff z, (w.1, Real.sqrt η • w.2))))
      have e1 : velocity z w = (Real.pi / 2) • (Real.cos (Real.pi / 2 * w.1) • (Real.sqrt η • z) -
          Real.sin (Real.pi / 2 * w.1) • (Real.sqrt η • w.2)) := by
        dsimp only [velocity]; module
      have e2 : arc y xh z w = centre y xh + Real.sin (Real.pi / 2 * w.1) • (Real.sqrt η • z) +
          Real.cos (Real.pi / 2 * w.1) • (Real.sqrt η • w.2) := by
        dsimp only [arc]; module
      unfold cachedEstimator
      simp only [aff, add_sub_cancel_left]
      rw [e1, e2]
    have hlaw : R.map (draw y xh) = (γ.map aff).tilted mS := by
      obtain ⟨hmeas, hmap, hnever, -⟩ := hsampler y xh
      have hae : ∀ᵐ ω ∂R, ∃ n, accept y xh (ω n) := by
        rw [ae_iff]
        refine Eq.trans (congrArg R ?_) hnever
        ext ω
        simp only [not_exists, Set.mem_ofPred_eq]
      have e : draw y xh =ᵐ[R] aff ∘ firstOutput {a | accept y xh a} Prod.fst 0 :=
        hae.mono fun ω hω => by
          change centre y xh + Real.sqrt η • (ω (sInf {n | accept y xh (ω n)})).1 =
            centre y xh + Real.sqrt η • firstOutput {a | accept y xh a} Prod.fst 0 ω
          rw [(first_accepted {a | accept y xh a} Prod.fst (0 : E) (fun a => a.2.1) hω).1]
          rfl
      rw [Measure.map_congr e, ← Measure.map_map haff hmeas, hmap]
      have hm : (fun z => ∫ w, W (((y, xh), z), w) ∂ν) = fun z => mS (aff z) := funext hmean
      rw [hm]
      exact map_tilted_comp γ haff hmS
    have htarget : ((stdGaussian E).map (fun z => y + Real.sqrt η • z)).tilted (fun x => -V x) =
        q y := by
      rw [ideal_volume_law V hVd β hlip η hη hβη y]
      have e : (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η)) =
          fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)) := by funext x; ring
      change _ = (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
      rw [e]
      rfl
    have hq1 : IsProbabilityMeasure (q y) := by rw [← htarget]; exact hpi
    have hl1 : IsProbabilityMeasure (R.map (draw y xh)) := by rw [hlaw]; exact hqh
    refine ⟨hq1, hl1, ?_, ?_⟩
    · change (if q y ≪ R.map (draw y xh) then
        (∫⁻ x, (q y).rnDeriv (R.map (draw y xh)) x ^ 2 ∂(R.map (draw y xh))) - 1 else ∞) ≤ _
      rw [if_pos (by rw [hlaw, ← htarget]; exact hpq)]
      exact chi_square_le (by rw [hlaw, ← htarget]; exact hfi) (sq_nonneg δ)
        (by rw [hlaw, ← htarget]; exact hfb)
    · change (if R.map (draw y xh) ≪ q y then
        (∫⁻ x, (R.map (draw y xh)).rnDeriv (q y) x ^ 2 ∂q y) - 1 else ∞) ≤ _
      rw [if_pos (by rw [hlaw, ← htarget]; exact hqp)]
      exact chi_square_le (by rw [hlaw, ← htarget]; exact hri) (sq_nonneg δ)
        (by rw [hlaw, ← htarget]; exact hrb)

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.RestrictedGaussianOracle
