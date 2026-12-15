import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare
import AutoSamplingTheory.TechnicalLemmas.Probability.GaussianConditionalKernel
import AutoSamplingTheory.TechnicalLemmas.Measure.GaussianConvolutionRegularity
import AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.SmoothedGibbsPotential
import AutoSamplingTheory.ExampleCases.ProximalBPS.GaussianReflection
import AutoSamplingTheory.ExampleCases.ProximalBPS.GibbsAugmentation
import AutoSamplingTheory.ExampleCases.ProximalBPS.TwoSidedCovariance

/-!
# Geometry of the joint law

Proposition 2.1 of arXiv:2609.06905v1. The joint law of `X ∼ exp (-V)` and `Y = X + √η Z` has
well-conditioned conditional laws of `X` given `Y = y`, a marginal law of `Y` with explicit curvature
bounds, and a reflection symmetry. The Poincaré inequality is stated for every continuously
differentiable function; both sides may be infinite.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.JointLawGeometry

open MeasureTheory ProbabilityTheory Module
noncomputable section

/-- The bounded smooth truncations `n arctan (a / n)` converge to `a`. -/
private theorem tendsto_arctan_trunc (a : ℝ) :
    Filter.Tendsto (fun n : ℕ => ((n : ℝ) + 1) * Real.arctan (a / ((n : ℝ) + 1))) Filter.atTop
      (nhds a) := by
  have h : HasDerivAt (fun t : ℝ => Real.arctan (a * t)) a 0 := by
    have := (Real.hasDerivAt_arctan (a * 0)).comp (0 : ℝ) ((hasDerivAt_id (0 : ℝ)).const_mul a)
    simpa [Function.comp_def] using this
  have h3 : Filter.Tendsto (fun n : ℕ => (1 : ℝ) / ((n : ℝ) + 1)) Filter.atTop
      (nhdsWithin 0 {0}ᶜ) :=
    tendsto_nhdsWithin_iff.2 ⟨tendsto_one_div_add_atTop_nhds_zero_nat,
      Filter.Eventually.of_forall fun n => by
        have : (0 : ℝ) < n + 1 := by positivity
        simp [this.ne']⟩
  refine (h.tendsto_slope_zero.comp h3).congr fun n => ?_
  simp [Function.comp, div_eq_mul_inv]

/-- Twice the variance is the mean squared difference of two independent copies. -/
private theorem pair_square {X : Type*} [MeasurableSpace X] {ν : Measure X} [IsProbabilityMeasure ν]
    {g : X → ℝ} (hg : MemLp g 2 ν) :
    ∫⁻ p : X × X, ENNReal.ofReal ((g p.1 - g p.2) ^ 2) ∂ν.prod ν =
      ENNReal.ofReal (2 * ∫ x, (g x - ∫ x', g x' ∂ν) ^ 2 ∂ν) := by
  set c : ℝ := ∫ x', g x' ∂ν with hc
  have hi : Integrable g ν := hg.integrable (by norm_num)
  have h1 : Integrable (fun p : X × X => (g p.1 - c) ^ 2) (ν.prod ν) :=
    ((hg.sub (memLp_const c)).integrable_sq).comp_fst ν
  have h2 : Integrable (fun p : X × X => (g p.2 - c) ^ 2) (ν.prod ν) :=
    ((hg.sub (memLp_const c)).integrable_sq).comp_snd ν
  have h3 : Integrable (fun p : X × X => (g p.1 - c) * (g p.2 - c)) (ν.prod ν) :=
    (hi.sub (integrable_const c)).mul_prod (hi.sub (integrable_const c))
  have e : (fun p : X × X => (g p.1 - g p.2) ^ 2) =
      fun p => (g p.1 - c) ^ 2 + (g p.2 - c) ^ 2 - 2 * ((g p.1 - c) * (g p.2 - c)) := by
    funext p; ring
  have hint : Integrable (fun p : X × X => (g p.1 - g p.2) ^ 2) (ν.prod ν) := by
    rw [e]; exact (h1.add h2).sub (h3.const_mul 2)
  rw [← ofReal_integral_eq_lintegral_ofReal hint (Filter.Eventually.of_forall fun p => sq_nonneg _), e]
  congr 1
  have hz : ∫ x, (g x - c) ∂ν = 0 := by
    rw [integral_sub hi (integrable_const c)]; simp [hc]
  have i1 : ∫ p : X × X, (g p.1 - c) ^ 2 ∂ν.prod ν = ∫ x, (g x - c) ^ 2 ∂ν := by
    simpa using integral_fun_fst (μ := ν) (ν := ν) (fun x => (g x - c) ^ 2)
  have i2 : ∫ p : X × X, (g p.2 - c) ^ 2 ∂ν.prod ν = ∫ x, (g x - c) ^ 2 ∂ν := by
    simpa using integral_fun_snd (μ := ν) (ν := ν) (fun x => (g x - c) ^ 2)
  have i3 : ∫ p : X × X, 2 * ((g p.1 - c) * (g p.2 - c)) ∂ν.prod ν = 0 := by
    rw [integral_const_mul, integral_prod_mul (fun x => g x - c) (fun x => g x - c), hz]; simp
  calc ∫ p : X × X, ((g p.1 - c) ^ 2 + (g p.2 - c) ^ 2 - 2 * ((g p.1 - c) * (g p.2 - c))) ∂ν.prod ν
      = ∫ p : X × X, ((g p.1 - c) ^ 2 + (g p.2 - c) ^ 2) ∂ν.prod ν -
          ∫ p : X × X, 2 * ((g p.1 - c) * (g p.2 - c)) ∂ν.prod ν :=
        integral_sub (h1.add h2) (h3.const_mul 2)
    _ = 2 * ∫ x, (g x - c) ^ 2 ∂ν := by rw [integral_add h1 h2, i1, i2, i3]; ring

section curvature
variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The Poincaré inequality of a strongly log-concave law for every continuously differentiable
function, with values in `[0, ∞]`. -/
private theorem poincare_all {W : E → ℝ} {m M : ℝ} (hm : 0 < m) (hmM : m ≤ M) (hW : ContDiff ℝ 2 W)
    (hH : ∀ z v : E, m * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ W) z v v ∧
      fderiv ℝ (fderiv ℝ W) z v v ≤ M * ‖v‖ ^ 2)
    (hi : Integrable (fun z => Real.exp (-W z))) {f : E → ℝ} (hf : ContDiff ℝ 1 f) :
    ∫⁻ x, ENNReal.ofReal ((f x - ∫ x', f x' ∂(volume : Measure E).tilted (fun z => -W z)) ^ 2)
        ∂(volume : Measure E).tilted (fun z => -W z) ≤
      ENNReal.ofReal m⁻¹ * ∫⁻ x, ENNReal.ofReal (‖gradient f x‖ ^ 2)
        ∂(volume : Measure E).tilted (fun z => -W z) := by
  set ν : Measure E := (volume : Measure E).tilted (fun z => -W z) with hν
  have : IsProbabilityMeasure ν := isProbabilityMeasure_tilted hi
  set D : ENNReal := ∫⁻ x, ENNReal.ofReal (‖gradient f x‖ ^ 2) ∂ν with hD
  rcases eq_or_ne D ⊤ with htop | htop
  · rw [htop, ENNReal.mul_top (by simpa using hm)]; exact le_top
  have hgc : Continuous (gradient f) :=
    TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hf
  have hgi : Integrable (fun x => ‖gradient f x‖ ^ 2) ν :=
    ⟨(hgc.norm.pow 2).aestronglyMeasurable, by
      rw [hasFiniteIntegral_iff_ofReal (Filter.Eventually.of_forall fun x => sq_nonneg _)]
      exact lt_top_iff_ne_top.2 htop⟩
  have hgL : MemLp (gradient f) 2 ν := (memLp_two_iff_integrable_sq_norm hgc.aestronglyMeasurable).2 hgi
  -- Bounded truncations with smaller gradients.
  let F : ℕ → E → ℝ := fun n x => ((n : ℝ) + 1) * Real.arctan (f x / ((n : ℝ) + 1))
  have hn0 (n : ℕ) : (0 : ℝ) < (n : ℝ) + 1 := by positivity
  have hFc (n : ℕ) : ContDiff ℝ 1 (F n) :=
    contDiff_const.mul (Real.contDiff_arctan.comp (hf.div_const _))
  have hFg (n : ℕ) (x : E) : ‖gradient (F n) x‖ ≤ ‖gradient f x‖ := by
    have hd : HasFDerivAt f (fderiv ℝ f x) x := (hf.differentiable (by norm_num) x).hasFDerivAt
    have h1 : HasFDerivAt (F n)
        (((n : ℝ) + 1) • ((1 / (1 + (f x / ((n : ℝ) + 1)) ^ 2)) • (((n : ℝ) + 1)⁻¹ • fderiv ℝ f x))) x := by
      have h2 : HasFDerivAt (fun z => f z / ((n : ℝ) + 1)) (((n : ℝ) + 1)⁻¹ • fderiv ℝ f x) x := by
        simpa [div_eq_inv_mul] using hd.const_mul (((n : ℝ) + 1)⁻¹)
      exact (h2.arctan).const_mul _
    have h3 : ‖gradient (F n) x‖ = ‖fderiv ℝ (F n) x‖ := by simp [gradient]
    have h4 : ‖gradient f x‖ = ‖fderiv ℝ f x‖ := by simp [gradient]
    rw [h3, h4, h1.fderiv, smul_smul, smul_smul, norm_smul]
    refine mul_le_of_le_one_left (norm_nonneg _) ?_
    have h5 : ((n : ℝ) + 1) * (1 / (1 + (f x / ((n : ℝ) + 1)) ^ 2)) * ((n : ℝ) + 1)⁻¹ =
        1 / (1 + (f x / ((n : ℝ) + 1)) ^ 2) := by
      field_simp [(hn0 n).ne']
    have h6 : 0 ≤ (f x / ((n : ℝ) + 1)) ^ 2 := sq_nonneg _
    rw [mul_assoc, ← mul_assoc, h5, Real.norm_of_nonneg (by positivity)]
    exact (div_le_one (by positivity)).2 (by linarith)
  have hFL (n : ℕ) : MemLp (F n) 2 ν := by
    refine MemLp.of_bound (hFc n).continuous.aestronglyMeasurable (((n : ℝ) + 1) * (Real.pi / 2))
      (Filter.Eventually.of_forall fun x => ?_)
    rw [Real.norm_eq_abs, abs_mul, abs_of_pos (hn0 n)]
    exact mul_le_mul_of_nonneg_left (abs_le.2 ⟨(Real.neg_pi_div_two_lt_arctan _).le,
      (Real.arctan_lt_pi_div_two _).le⟩) (hn0 n).le
  have hFG (n : ℕ) : MemLp (gradient (F n)) 2 ν :=
    hgL.mono (TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hFc n)).aestronglyMeasurable (Filter.Eventually.of_forall fun x => hFg n x)
  have hP := TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare.gibbs_c1_variance_poincare
    W hW hi (integral_exp_pos hi) m M hm hmM (fun z v => (hH z v).1) (fun z v => (hH z v).2)
  have hvar (n : ℕ) : ∫ x, (F n x - ∫ x', F n x' ∂ν) ^ 2 ∂ν ≤ m⁻¹ * ∫ x, ‖gradient f x‖ ^ 2 ∂ν := by
    have h1 : m * ∫ x, (F n x - ∫ x', F n x' ∂ν) ^ 2 ∂ν ≤ ∫ x, ‖gradient (F n) x‖ ^ 2 ∂ν :=
      (hP (F n) (hFc n) (hFL n) (hFG n)).2
    have h2 : ∫ x, ‖gradient (F n) x‖ ^ 2 ∂ν ≤ ∫ x, ‖gradient f x‖ ^ 2 ∂ν :=
      integral_mono (hFG n).integrable_norm_pow' hgi fun x => by
        have := hFg n x; dsimp only; gcongr
    rw [← div_eq_inv_mul, le_div_iff₀ hm, mul_comm]
    exact h1.trans h2
  -- Fatou's lemma for the squared differences of two independent copies.
  let G : ℕ → E × E → ENNReal := fun n p => ENNReal.ofReal ((F n p.1 - F n p.2) ^ 2)
  have hfat : ∫⁻ p : E × E, ENNReal.ofReal ((f p.1 - f p.2) ^ 2) ∂ν.prod ν ≤
      ENNReal.ofReal (2 * (m⁻¹ * ∫ x, ‖gradient f x‖ ^ 2 ∂ν)) := by
    have hlim (p : E × E) : Filter.Tendsto (fun n => G n p) Filter.atTop
        (nhds (ENNReal.ofReal ((f p.1 - f p.2) ^ 2))) :=
      ENNReal.tendsto_ofReal (((tendsto_arctan_trunc (f p.1)).sub (tendsto_arctan_trunc (f p.2))).pow 2)
    calc ∫⁻ p : E × E, ENNReal.ofReal ((f p.1 - f p.2) ^ 2) ∂ν.prod ν
        = ∫⁻ p : E × E, Filter.liminf (fun n => G n p) Filter.atTop ∂ν.prod ν :=
          lintegral_congr fun p => (hlim p).liminf_eq.symm
      _ ≤ Filter.liminf (fun n => ∫⁻ p : E × E, G n p ∂ν.prod ν) Filter.atTop := by
          refine lintegral_liminf_le fun n => ?_
          have := (hFc n).continuous.measurable
          exact ENNReal.measurable_ofReal.comp
            (((this.comp measurable_fst).sub (this.comp measurable_snd)).pow_const 2)
      _ ≤ ENNReal.ofReal (2 * (m⁻¹ * ∫ x, ‖gradient f x‖ ^ 2 ∂ν)) := by
          refine Filter.liminf_le_of_le ⟨0, Filter.Eventually.of_forall fun n => bot_le⟩ fun b hb => ?_
          obtain ⟨n, hn⟩ := hb.exists
          refine hn.trans ?_
          change ∫⁻ p : E × E, ENNReal.ofReal ((F n p.1 - F n p.2) ^ 2) ∂ν.prod ν ≤ _
          rw [pair_square (hFL n)]
          exact ENNReal.ofReal_le_ofReal (by linarith [hvar n])
  have hfm : Measurable f := hf.continuous.measurable
  -- Hence the function is square-integrable.
  have hfL : MemLp f 2 ν := by
    have h1 : ∫⁻ x', ∫⁻ x, ENNReal.ofReal ((f x - f x') ^ 2) ∂ν ∂ν ≠ ⊤ := by
      rw [← lintegral_prod_symm' (fun p : E × E => ENNReal.ofReal ((f p.1 - f p.2) ^ 2))
        (by fun_prop)]
      exact ne_top_of_le_ne_top ENNReal.ofReal_ne_top hfat
    obtain ⟨x', hx'⟩ := (ae_lt_top (by fun_prop) h1).exists
    have h2 : MemLp (fun x => f x - f x') 2 ν := by
      rw [memLp_two_iff_integrable_sq (by fun_prop)]
      exact ⟨by fun_prop, by
        rw [hasFiniteIntegral_iff_ofReal (Filter.Eventually.of_forall fun x => sq_nonneg _)]
        exact hx'⟩
    have h3 : f = (fun x => f x - f x') + fun _ => f x' := by funext x; simp
    rw [h3]; exact h2.add (memLp_const (f x'))
  have hv0 : 0 ≤ ∫ x, (f x - ∫ x', f x' ∂ν) ^ 2 ∂ν := integral_nonneg fun x => sq_nonneg _
  have hD0 : 0 ≤ m⁻¹ * ∫ x, ‖gradient f x‖ ^ 2 ∂ν :=
    mul_nonneg (inv_pos.2 hm).le (integral_nonneg fun x => sq_nonneg _)
  rw [pair_square hfL, ENNReal.ofReal_le_ofReal_iff (by positivity)] at hfat
  have hsq : Integrable (fun x => (f x - ∫ x', f x' ∂ν) ^ 2) ν :=
    (hfL.sub (memLp_const (∫ x', f x' ∂ν))).integrable_sq
  rw [hD, ← ofReal_integral_eq_lintegral_ofReal hgi (Filter.Eventually.of_forall fun x => sq_nonneg _),
    ← ENNReal.ofReal_mul (inv_pos.2 hm).le, ← ofReal_integral_eq_lintegral_ofReal hsq
      (Filter.Eventually.of_forall fun x => sq_nonneg _)]
  exact ENNReal.ofReal_le_ofReal (by linarith)

omit [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] in
/-- The conditional potential and its second derivative. -/
private theorem conditional_hessian {V : E → ℝ} (hV : ContDiff ℝ 2 V) (η : ℝ) (y : E) :
    ContDiff ℝ 2 (fun x => V x + ‖x - y‖ ^ 2 / (2 * η)) ∧
    ∀ x v : E, fderiv ℝ (fderiv ℝ (fun x => V x + ‖x - y‖ ^ 2 / (2 * η))) x v v =
      fderiv ℝ (fderiv ℝ V) x v v + η⁻¹ * ‖v‖ ^ 2 := by
  have hVd : Differentiable ℝ V := hV.differentiable (by norm_num)
  have hVdd : Differentiable ℝ (fderiv ℝ V) :=
    (hV.fderiv_right (m := 1) (by norm_num)).differentiable (by norm_num)
  refine ⟨hV.add (((contDiff_id.sub contDiff_const).norm_sq (𝕜 := ℝ)).div_const _), fun x v => ?_⟩
  have hq (x : E) : HasFDerivAt (fun z : E => ‖z - y‖ ^ 2 / (2 * η)) (η⁻¹ • innerSL ℝ (x - y)) x := by
    have h := (((hasFDerivAt_id x).sub_const y).norm_sq).const_mul ((2 * η)⁻¹)
    have e : (fun z : E => ‖z - y‖ ^ 2 / (2 * η)) = fun z => (2 * η)⁻¹ * ‖z - y‖ ^ 2 := by
      funext z; rw [div_eq_inv_mul]
    rw [e]
    have e2 : η⁻¹ • innerSL ℝ (x - y) =
        (2 * η)⁻¹ • (2 • (innerSL ℝ (id x - y)).comp (ContinuousLinearMap.id ℝ E)) := by
      refine ContinuousLinearMap.ext fun v => ?_
      simp only [smul_apply, innerSL_apply_apply, smul_eq_mul, mul_inv, id_eq,
        ContinuousLinearMap.comp_apply, ContinuousLinearMap.id_apply, nsmul_eq_mul, Nat.cast_ofNat]
      ring
    rw [e2]; exact h
  have hfd : fderiv ℝ (fun x => V x + ‖x - y‖ ^ 2 / (2 * η)) =
      fun x => fderiv ℝ V x + η⁻¹ • innerSL ℝ (x - y) :=
    funext fun x => ((hVd x).hasFDerivAt.add (hq x)).fderiv
  let J : E →L[ℝ] E →L[ℝ] ℝ :=
    { toFun := fun v => innerSL ℝ v
      map_add' := fun a b => map_add _ a b
      map_smul' := fun c a => by ext; simp
      cont := (innerSL ℝ (E := E)).continuous }
  have hdd : HasFDerivAt (fun x => fderiv ℝ V x + η⁻¹ • innerSL ℝ (x - y))
      (fderiv ℝ (fderiv ℝ V) x + η⁻¹ • J) x :=
    (hVdd x).hasFDerivAt.add ((J.hasFDerivAt.comp x
      ((hasFDerivAt_id x).sub_const y)).const_smul η⁻¹)
  rw [hfd, hdd.fderiv]
  change fderiv ℝ (fderiv ℝ V) x v v + η⁻¹ * inner ℝ v v = _
  rw [real_inner_self_eq_norm_sq]

/-- A probability measure with density proportional to `exp g` is the normalized law. -/
private theorem eq_tilted_of_density {X : Type*} [MeasurableSpace X] {μ ν : Measure X}
    [IsProbabilityMeasure ν] {g : X → ℝ} (hg : Measurable g) {k : ℝ} (hk : 0 < k)
    (h : ν = μ.withDensity (fun x => ENNReal.ofReal (k * Real.exp (g x)))) : ν = μ.tilted g := by
  have h1 : ∫⁻ x, ENNReal.ofReal (k * Real.exp (g x)) ∂μ = 1 := by
    have := measure_univ (μ := ν)
    rwa [h, withDensity_apply _ MeasurableSet.univ, Measure.restrict_univ] at this
  have hi : Integrable (fun x => k * Real.exp (g x)) μ :=
    ⟨(by fun_prop : Measurable fun x => k * Real.exp (g x)).aestronglyMeasurable, by
      rw [hasFiniteIntegral_iff_ofReal (Filter.Eventually.of_forall fun x => by positivity), h1]
      exact ENNReal.one_lt_top⟩
  have h2 : k * ∫ x, Real.exp (g x) ∂μ = 1 := by
    rw [← integral_const_mul, integral_eq_lintegral_of_nonneg_ae
      (Filter.Eventually.of_forall fun x => by positivity) hi.aestronglyMeasurable, h1]
    rfl
  have h3 : ∫ x, Real.exp (g x) ∂μ = k⁻¹ := eq_inv_of_mul_eq_one_right h2
  rw [h, Measure.tilted, h3]
  congr 1; funext x; rw [div_inv_eq_mul, mul_comm]

end curvature

/-- Proposition 2.1. `joint` is the law (2.6), `q y` the conditional law of `X` given `Y = y` with
the potential `Vy y` of (2.9), and `U` the potential of the law of `Y`. The conclusions are, in this
order: (2.7) and (2.8); for every `y` the bounds (2.10), (2.11) and (2.12); the condition number; the
bounds (2.13); and the reflection (2.14). -/
theorem joint_law_geometry
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : NNReal} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let Vy : E → E → ℝ := fun y x => V x + ‖x - y‖ ^ 2 / (2 * η)
    let joint : Measure (E × E) := (volume : Measure (E × E)).tilted (fun z => -Vy z.2 z.1)
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let q : E → Measure E := fun y => (volume : Measure E).tilted (fun x => -Vy y x)
    let U : E → ℝ := fun y => -Real.log (∫ x, Real.exp (-Vy y x))
    let mean : E → E := fun y => ∫ x, x ∂q y
    IsProbabilityMeasure joint ∧
    joint = Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod (stdGaussian E)) ∧
    (∃ R : Kernel E E, IsMarkovKernel R ∧ (∀ y, R y = q y) ∧ joint.map Prod.swap = joint.snd ⊗ₘ R) ∧
    (∀ y : E, IsProbabilityMeasure (q y) ∧ ContDiff ℝ 2 (Vy y) ∧
      (∀ x v : E, (α + η⁻¹) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ (Vy y)) x v v ∧
        fderiv ℝ (fderiv ℝ (Vy y)) x v v ≤ (β + η⁻¹) * ‖v‖ ^ 2) ∧
      (∀ f : E → ℝ, ContDiff ℝ 1 f →
        ∫⁻ x, ENNReal.ofReal ((f x - ∫ x', f x' ∂q y) ^ 2) ∂q y ≤
          ENNReal.ofReal (η / (1 + α * η)) * ∫⁻ x, ENNReal.ofReal (‖gradient f x‖ ^ 2) ∂q y) ∧
      MemLp (fun x : E => x) 2 (q y) ∧
      ∀ v : E, η / (1 + β * η) * ‖v‖ ^ 2 ≤ ∫ x, inner ℝ v (x - mean y) ^ 2 ∂q y ∧
        ∫ x, inner ℝ v (x - mean y) ^ 2 ∂q y ≤ η / (1 + α * η) * ‖v‖ ^ 2) ∧
    (β + η⁻¹) / (α + η⁻¹) = (1 + β * η) / (1 + α * η) ∧ (1 + β * η) / (1 + α * η) ≤ 2 ∧
    joint.snd = (volume : Measure E).tilted (fun y => -U y) ∧ ContDiff ℝ 2 U ∧
    (∀ y v : E, α / (1 + α * η) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ U) y v v ∧
      fderiv ℝ (fderiv ℝ U) y v v ≤ β / (1 + β * η) * ‖v‖ ^ 2) ∧
    Function.Involutive (fun z : E × E => (z.1, (2 : ℝ) • z.1 - z.2)) ∧
    joint.map (fun z : E × E => (z.1, (2 : ℝ) • z.1 - z.2)) = joint := by
  intro Vy joint μ q U mean
  have hβ : 0 < (β : ℝ) := hα.trans_le (by exact_mod_cast hαβ)
  have hη' : 0 < η⁻¹ := inv_pos.2 hη
  have haη : 0 < 1 + (α : ℝ) * η := by positivity
  have hbη : 0 < 1 + (β : ℝ) * η := by positivity
  have hαi : ((α : ℝ) + η⁻¹)⁻¹ = η / (1 + α * η) := by field_simp; ring
  have hβi : ((β : ℝ) + η⁻¹)⁻¹ = η / (1 + β * η) := by field_simp; ring
  have hVc : Continuous V := hV.continuous
  -- The potential of the target and its normalization.
  have hi : Integrable (fun x => Real.exp (-V x)) :=
    TechnicalLemmas.Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn hα
      (hV.differentiable (by norm_num))
      (TechnicalLemmas.Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower hV
        fun z v => (hH z v).1)
  have hμ : IsProbabilityMeasure μ := isProbabilityMeasure_tilted hi
  set ZV : ℝ := ∫ x, Real.exp (-V x) with hZV
  have hZ : 0 < ZV := integral_exp_pos hi
  -- The joint law is the law of the pair `(X, X + √η Z)`.
  obtain ⟨-, hjP, hjd⟩ := GibbsAugmentation.normalized_augmentation_density hα hV
    (fun x v => (hH x v).1) hη
  have hjoint : Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod (stdGaussian E)) =
      joint := by
    refine eq_tilted_of_density (by dsimp only [Vy]; fun_prop)
      (k := ((Real.sqrt (2 * Real.pi * η))⁻¹) ^ finrank ℝ E / ZV) (by positivity) ?_
    refine hjd.trans ?_
    congr 1; funext z
    dsimp only [Vy]
    rw [norm_sub_rev z.2 z.1, neg_add, ← sub_eq_add_neg]
  have hjoint' : IsProbabilityMeasure joint := hjoint ▸ hjP
  -- The conditional law.
  obtain ⟨hWc, hWH⟩ : (∀ y, ContDiff ℝ 2 (Vy y)) ∧ ∀ y x v : E, fderiv ℝ (fderiv ℝ (Vy y)) x v v =
      fderiv ℝ (fderiv ℝ V) x v v + η⁻¹ * ‖v‖ ^ 2 :=
    ⟨fun y => (conditional_hessian hV η y).1, fun y => (conditional_hessian hV η y).2⟩
  have hWb (y x v : E) : (α + η⁻¹) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ (Vy y)) x v v ∧
      fderiv ℝ (fderiv ℝ (Vy y)) x v v ≤ (β + η⁻¹) * ‖v‖ ^ 2 := by
    rw [hWH]; constructor <;> nlinarith [hH x v]
  have hma : 0 < (α : ℝ) + η⁻¹ := by positivity
  have hcov (y : E) := TwoSidedCovariance.two_sided_covariance hma (hWc y) (hWb y)
  have hqi (y : E) : Integrable (fun x => Real.exp (-Vy y x)) :=
    TechnicalLemmas.Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn hma
      ((hWc y).differentiable (by norm_num))
      (TechnicalLemmas.Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower (hWc y)
        fun z v => (hWb y z v).1)
  have hRq (y : E) : μ.tilted (fun x => -‖x - y‖ ^ 2 / (2 * η)) = q y := by
    dsimp only [μ, q, Vy]
    rw [tilted_tilted hi]
    congr 1; funext x; simp only [Pi.add_apply]; ring
  have hqP (y : E) : IsProbabilityMeasure (q y) := isProbabilityMeasure_tilted (hqi y)
  -- The conditional laws form a disintegration of the joint law.
  have hker : ∃ R : Kernel E E, IsMarkovKernel R ∧ (∀ y, R y = q y) ∧
      joint.map Prod.swap = joint.snd ⊗ₘ R := by
    obtain ⟨R, hR, hRy, hRc⟩ :=
      TechnicalLemmas.Probability.GaussianConditionalKernel.exists_tilted_isCondKernel μ hη
    refine ⟨R, hR, fun y => (hRy y).trans (hRq y), ?_⟩
    rw [hjoint] at hRc
    have h1 := hRc.disintegrate
    have h2 : (joint.map Prod.swap).fst = joint.snd := by
      rw [Measure.fst, Measure.snd, Measure.map_map measurable_fst measurable_swap]; rfl
    rw [h2] at h1; exact h1.symm
  -- The second marginal and its potential.
  have hUe (y : E) : U y = -Real.log (ZV * ∫ x, Real.exp (-‖y - x‖ ^ 2 / (2 * η)) ∂μ) := by
    dsimp only [U, Vy, μ]
    rw [integral_tilted, ← integral_const_mul]
    congr 2
    refine integral_congr_ae (Filter.Eventually.of_forall fun x => ?_)
    dsimp only
    rw [← hZV, smul_eq_mul, ← mul_assoc, mul_div_cancel₀ _ hZ.ne', ← Real.exp_add, norm_sub_rev y x]
    congr 1; ring
  have hUf : U = fun y => -Real.log (ZV * ∫ x, Real.exp (-‖y - x‖ ^ 2 / (2 * η)) ∂μ) := funext hUe
  obtain ⟨-, -, hUH⟩ :=
    TechnicalLemmas.Measure.GaussianConvolutionRegularity.gaussian_convolution_derivatives μ hη hZ
  have hcb (y v : E) : covarianceBilin (q y) v v = ∫ x, inner ℝ v (x - mean y) ^ 2 ∂q y := by
    have hX : MemLp (fun x : E => x) 2 (q y) := (hcov y).2.1
    have hm : ∫ x, inner ℝ v x ∂q y = inner ℝ v (mean y) :=
      integral_inner (𝕜 := ℝ) (hX.integrable (by norm_num)) v
    rw [covarianceBilin_self hX, variance_eq_integral (by fun_prop), hm]
    simp only [inner_sub_right]
  have hUb (y v : E) : fderiv ℝ (fderiv ℝ U) y v v =
      ‖v‖ ^ 2 / η - (∫ x, inner ℝ v (x - mean y) ^ 2 ∂q y) / η ^ 2 := by
    rw [hUf, hUH y v v, real_inner_self_eq_norm_sq]
    change ‖v‖ ^ 2 / η - covarianceBilin (μ.tilted fun x => -‖x - y‖ ^ 2 / (2 * η)) v v / η ^ 2 = _
    rw [hRq, hcb]
  -- The marginal density is a Gaussian average of the target.
  obtain ⟨hsnd, hZpos, hZc, -⟩ :=
    TechnicalLemmas.Measure.GaussianConvolutionRegularity.gaussian_convolution_potential_c2 μ hη
  have hC : 0 < ((Real.sqrt (2 * Real.pi * η))⁻¹) ^ finrank ℝ E := by positivity
  have hZy (y : E) : 0 < ∫ x, Real.exp (-‖y - x‖ ^ 2 / (2 * η)) ∂μ :=
    pos_of_mul_pos_right (hZpos y) hC.le
  have hUc : ContDiff ℝ 2 U := by
    rw [hUf]
    exact ((contDiff_const.mul hZc).log fun y => (mul_pos hZ (hZy y)).ne').neg
  have hmarg : joint.snd = (volume : Measure E).tilted (fun y => -U y) := by
    have hjs : joint.snd = (μ.prod (stdGaussian E)).map (fun p => p.1 + Real.sqrt η • p.2) := by
      rw [← hjoint, Measure.snd, Measure.map_map measurable_snd (by fun_prop)]; rfl
    have : IsProbabilityMeasure joint.snd := inferInstance
    refine eq_tilted_of_density (hUc.continuous.measurable.neg)
      (k := ((Real.sqrt (2 * Real.pi * η))⁻¹) ^ finrank ℝ E / ZV) (by positivity) ?_
    rw [hjs, hsnd]
    congr 1; funext y
    rw [hUe, neg_neg, Real.exp_log (mul_pos hZ (hZy y)), ← mul_assoc, div_mul_cancel₀ _ hZ.ne']
  refine ⟨hjoint', hjoint.symm, hker, fun y => ⟨hqP y, hWc y, hWb y, fun f hf => ?_, (hcov y).2.1,
    fun v => ?_⟩, ?_, ?_, ?_, ?_, fun y v => ?_, ?_⟩
  · have h := poincare_all hma (add_le_add (by exact_mod_cast hαβ) le_rfl) (hWc y) (hWb y) (hqi y) hf
    rwa [hαi] at h
  · have h := (hcov y).2.2 v
    rwa [hαi, hβi] at h
  · rw [div_eq_div_iff hma.ne' haη.ne']; field_simp; ring
  · rw [div_le_iff₀ haη]; nlinarith [mul_pos hα hη]
  · exact hmarg
  · exact hUc
  · have h := (hcov y).2.2 v
    rw [hαi, hβi] at h
    rw [hUb]
    have e1 : (α : ℝ) / (1 + α * η) * ‖v‖ ^ 2 = ‖v‖ ^ 2 / η - η / (1 + α * η) * ‖v‖ ^ 2 / η ^ 2 := by
      field_simp; ring
    have e2 : (β : ℝ) / (1 + β * η) * ‖v‖ ^ 2 = ‖v‖ ^ 2 / η - η / (1 + β * η) * ‖v‖ ^ 2 / η ^ 2 := by
      field_simp; ring
    rw [e1, e2]
    have hη2 : 0 < η ^ 2 := by positivity
    constructor
    · exact sub_le_sub_left ((div_le_div_iff_of_pos_right hη2).2 h.2) _
    · exact sub_le_sub_left ((div_le_div_iff_of_pos_right hη2).2 h.1) _
  · have h := GaussianReflection.reflection_preserves_augmentation μ η hη
    rw [hjoint] at h; exact h

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.JointLawGeometry
