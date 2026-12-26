import AutoSamplingTheory.ExampleCases.ProximalBPS.RoughMeanGradient
import AutoSamplingTheory.ExampleCases.ProximalBPS.SourceMeanGradientDomain
import AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredDefectOperator
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalScoreDomain
import AutoSamplingTheory.TechnicalLemmas.Analysis.GibbsGradientMean
import AutoSamplingTheory.TechnicalLemmas.Probability.KernelFibreSubsequence

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicDerivativeFormula
open MeasureTheory ProbabilityTheory InnerProductSpace Filter
open TechnicalLemmas.Probability.KernelFibreSubsequence
open scoped RealInnerProductSpace ContDiff NNReal ENNReal Topology
noncomputable section

section Fibre

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- Integration by parts against a Gibbs law for a compactly supported `C¹` function. -/
private theorem gibbs_compact_ibp (W φ : E → ℝ) (hW : ContDiff ℝ 1 W) (hφ : ContDiff ℝ 1 φ)
    (hc : HasCompactSupport φ) (a : E) :
    let q := (volume : Measure E).tilted (fun x => -W x)
    (∫ x, fderiv ℝ φ x a ∂q) = ∫ x, φ x * fderiv ℝ W x a ∂q := by
  intro q
  let e := fun x : E => Real.exp (-W x)
  have he : ContDiff ℝ 1 e := hW.neg.exp
  have de (x : E) : fderiv ℝ e x a = -(e x * fderiv ℝ W x a) := by
    rw [show fderiv ℝ e x = _ from ((hW.differentiable (by norm_num) x).hasFDerivAt.neg.exp).fderiv]
    simp [e]
  have cW : Continuous fun x => fderiv ℝ W x a :=
    (hW.continuous_fderiv (by norm_num)).clm_apply continuous_const
  have cφ : Continuous fun x => fderiv ℝ φ x a :=
    (hφ.continuous_fderiv (by norm_num)).clm_apply continuous_const
  have i1 : Integrable (fun x => fderiv ℝ e x a * φ x) (volume : Measure E) := by
    have : (fun x => fderiv ℝ e x a * φ x) = fun x => -(e x * fderiv ℝ W x a) * φ x := by
      funext x
      rw [de]
    rw [this]
    exact ((he.continuous.mul cW).neg.mul hφ.continuous).integrable_of_hasCompactSupport
      hc.mul_left
  have i2 : Integrable (fun x => e x * fderiv ℝ φ x a) (volume : Measure E) :=
    (he.continuous.mul cφ).integrable_of_hasCompactSupport
      ((hc.fderiv_apply ℝ a).mul_left)
  have i3 : Integrable (fun x => e x * φ x) (volume : Measure E) :=
    (he.continuous.mul hφ.continuous).integrable_of_hasCompactSupport hc.mul_left
  have ibp := integral_mul_fderiv_eq_neg_fderiv_mul_of_integrable i1 i2 i3
    (fun x _ => he.differentiable (by norm_num) x) (fun x _ => hφ.differentiable (by norm_num) x)
  dsimp only [q]
  rw [integral_tilted, integral_tilted]
  simp only [smul_eq_mul]
  have norm (h : E → ℝ) : (∫ x, (Real.exp (-W x) / ∫ x, Real.exp (-W x)) * h x) =
      (∫ x, e x * h x) / ∫ x, e x := by
    rw [← integral_div]
    exact integral_congr_ae (Eventually.of_forall fun x => by dsimp only [e]; ring)
  rw [norm, norm, ibp]
  congr 1
  rw [← integral_neg]
  exact integral_congr_ae (Eventually.of_forall fun x => by dsimp only; rw [de]; ring)

/-- The conditional potential, its gradient and the moments of the conditional law. -/
private theorem conditional_potential_facts {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) (y : E) :
    let S := (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let W := fun x : E => V ((1 / 2 : ℝ) • (y + x)) + ‖y - x‖ ^ 2 / (8 * η)
    let g := fun x : E => gradient V ((1 / 2 : ℝ) • (y + x))
    IsProbabilityMeasure S ∧ ContDiff ℝ 2 W ∧
      (∀ x, gradient W x = (1 / 2 : ℝ) • g x + (1 / (4 * η)) • (x - y)) ∧
      Integrable (gradient W) S ∧ (∫ x, gradient W x ∂S) = 0 ∧ MemLp g 2 S := by
  intro S W g
  have hWC : ContDiff ℝ 2 W :=
    (hV.comp (by fun_prop)).add (((contDiff_const.sub contDiff_id).norm_sq (𝕜 := ℝ)).div_const _)
  have hWd (x : E) : HasFDerivAt W
      ((1 / 2 : ℝ) • fderiv ℝ V ((1 / 2 : ℝ) • (y + x)) - (1 / (4 * η)) • innerSL ℝ (y - x)) x := by
    have hmid : HasFDerivAt (fun x : E => (1 / 2 : ℝ) • (y + x))
        ((1 / 2 : ℝ) • ContinuousLinearMap.id ℝ E) x :=
      ((hasFDerivAt_id x).const_add y).const_smul (1 / 2 : ℝ)
    have hv := ((hV.differentiable (by norm_num)) ((1 / 2 : ℝ) • (y + x))).hasFDerivAt.comp x hmid
    have hq := (((hasFDerivAt_id x).const_sub y).norm_sq).mul_const (8 * η)⁻¹
    have e : W = (V ∘ fun x => (1 / 2 : ℝ) • (y + x)) + fun z => ‖y - id z‖ ^ 2 * (8 * η)⁻¹ := by
      funext z
      simp [W, div_eq_mul_inv]
    rw [e]
    refine (hv.add hq).congr_fderiv ?_
    ext a
    simp
    field_simp
    ring
  have hgrad (x : E) : gradient W x = (1 / 2 : ℝ) • g x + (1 / (4 * η)) • (x - y) := by
    apply ext_inner_right ℝ
    intro a
    rw [inner_gradient_left, (hWd x).fderiv]
    simp [g, inner_add_left, inner_smul_left, inner_sub_left]
    ring
  obtain ⟨R, S', -, -, -, -, hfib⟩ :=
    ConditionalScoreDomain.conditional_curvature_and_score_domain
      hα hαβ hV hH hη hβη
  obtain ⟨-, -, -, hess, hlow, -, -⟩ := hfib y
  have eW : (fun u : E => V ((1 / 2 : ℝ) • (y + u)) + ‖u - y‖ ^ 2 / (8 * η)) = W := by
    funext u
    simp only [W, norm_sub_rev]
  have hess' (u v : E) : fderiv ℝ (fderiv ℝ W) u v v =
      (1 / 4 : ℝ) * fderiv ℝ (fderiv ℝ V) ((1 / 2 : ℝ) • (y + u)) v v +
        (1 / (4 * η)) * inner ℝ v v := by
    rw [← eW]
    exact (hess u v v).1
  have hlow' (u v : E) : (((α : ℝ) + 1 / η) / 4) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ W) u v v := by
    rw [← eW]
    exact hlow u v
  let a' : ℝ≥0 := ⟨((α : ℝ) + 1 / η) / 4, by positivity⟩
  let b' : ℝ≥0 := ⟨((β : ℝ) + 1 / η) / 4, by positivity⟩
  have ha' : 0 < a' := by
    change (0 : ℝ) < ((α : ℝ) + 1 / η) / 4
    positivity
  have hab : a' ≤ b' := by
    change ((α : ℝ) + 1 / η) / 4 ≤ ((β : ℝ) + 1 / η) / 4
    have : (α : ℝ) ≤ β := hαβ
    linarith
  have hH' (x v : E) : (a' : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ W) x v v ∧
      fderiv ℝ (fderiv ℝ W) x v v ≤ (b' : ℝ) * ‖v‖ ^ 2 := by
    refine ⟨hlow' x v, ?_⟩
    rw [hess' x v, real_inner_self_eq_norm_sq]
    have := (hH ((1 / 2 : ℝ) • (y + x)) v).2
    have e1 : (((β : ℝ) + 1 / η) / 4) * ‖v‖ ^ 2 =
        (1 / 4 : ℝ) * ((β : ℝ) * ‖v‖ ^ 2) + 1 / (4 * η) * ‖v‖ ^ 2 := by
      field_simp
    change _ ≤ (((β : ℝ) + 1 / η) / 4) * ‖v‖ ^ 2
    rw [e1]
    linarith
  have eS : S = (volume : Measure E).tilted (fun x => -W x) := by
    dsimp only [S, W]
    congr 1
    funext x
    ring
  obtain ⟨hprob, hgi, hg0⟩ :=
    TechnicalLemmas.Analysis.GibbsGradientMean.integrable_gradient_and_integral_eq_zero
      ha' hWC hH'
  obtain ⟨-, hsq, -⟩ :=
    TechnicalLemmas.Analysis.GibbsGradientMoment.gibbs_gradient_moment
      ha' hab hWC hH'
  obtain ⟨-, hid, -⟩ :=
    TechnicalLemmas.Analysis.GibbsGradientMoment.gibbs_covariance_lower
      ha' hab hWC hH'
  rw [← eS] at hprob hgi hg0 hsq hid
  have cgW : Continuous (gradient W) :=
    TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hWC.of_le (by norm_num))
  have mW : MemLp (gradient W) 2 S :=
    (memLp_two_iff_integrable_sq_norm cgW.aestronglyMeasurable).mpr hsq
  have mg : MemLp g 2 S := by
    have e : g = fun x => (2 : ℝ) • gradient W x - (1 / (2 * η)) • (id x - y) := by
      funext x
      rw [hgrad x]
      simp only [id, smul_add, smul_smul]
      have h1 : (2 : ℝ) * (1 / 2) = 1 := by norm_num
      have h2 : (2 : ℝ) * (1 / (4 * η)) = 1 / (2 * η) := by field_simp; ring
      rw [h1, h2, one_smul]
      abel
    rw [e]
    exact (mW.const_smul 2).sub ((hid.sub (memLp_const y)).const_smul _)
  exact ⟨hprob, hWC, hgrad, hgi, hg0, mg⟩

/-- The derivative formula at every point for a smooth compactly supported function. -/
private theorem smooth_derivative_formula {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (φ : E → ℝ) (hφ : ContDiff ℝ ∞ φ) (hc : HasCompactSupport φ) (y : E) :
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let g := fun y x : E => gradient V ((1 / 2 : ℝ) • (y + x))
    gradient (fun z => ∫ x, φ x ∂S z) y =
      (∫ x, gradient φ x ∂S y) -
        ((∫ x, φ x • g y x ∂S y) - (∫ x, φ x ∂S y) • ∫ x, g y x ∂S y) := by
  intro S g
  obtain ⟨R, S', -, -, -, -, hSd, hder⟩ :=
    ConditionalScore.reflected_conditional_covariance
      hα hV hH hη
  obtain ⟨hsI, hfsI, hfd⟩ := hder φ hφ hc y
  have eS (z : E) : S' z = S z := hSd z
  simp only [eS] at hsI hfsI hfd
  obtain ⟨hprob, hWC, hgrad, hgi, hg0, mg⟩ := conditional_potential_facts hα hαβ hV hH hη hβη y
  let W := fun x : E => V ((1 / 2 : ℝ) • (y + x)) + ‖y - x‖ ^ 2 / (8 * η)
  have hSW : S y = (volume : Measure E).tilted (fun x => -W x) := by
    dsimp only [S, W]
    congr 1
    funext x
    ring
  have hφ1 : ContDiff ℝ 1 φ := hφ.of_le (by norm_num)
  have cg : Continuous (g y) :=
    (TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))).comp (by fun_prop)
  have cgφ : Continuous (gradient φ) :=
    TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hφ1
  apply ext_inner_right ℝ
  intro a
  rw [inner_gradient_left, hfd.fderiv]
  simp only [sub_apply, smul_apply, smul_eq_mul]
  rw [ContinuousLinearMap.integral_apply hfsI a, ContinuousLinearMap.integral_apply hsI a]
  have hgrad' (x : E) : gradient W x = (1 / 2 : ℝ) • g y x + (1 / (4 * η)) • (x - y) := hgrad x
  have pt (x : E) :
      (-(1 / 2 : ℝ) • fderiv ℝ V ((1 / 2 : ℝ) • (y + x)) - (1 / (4 * η)) • innerSL ℝ (y - x)) a =
        inner ℝ (gradient W x) a - inner ℝ (g y x) a := by
    rw [hgrad' x]
    simp only [g, inner_add_left, inner_smul_left, inner_sub_left, inner_gradient_left,
      sub_apply, smul_apply, innerSL_apply_apply,
      smul_eq_mul, RCLike.conj_to_real]
    ring
  have innerInt (f : E → E) (hf : Integrable f (S y)) :
      ∫ x, inner ℝ (f x) a ∂S y = inner ℝ (∫ x, f x ∂S y) a := by
    rw [real_inner_comm, ← integral_inner hf a]
    simp only [real_inner_comm]
  have hgi' : Integrable (gradient W) (S y) := hgi
  have hg0' : ∫ x, gradient W x ∂S y = 0 := hg0
  have ig : Integrable (g y) (S y) := by
    have : IsProbabilityMeasure (S y) := hprob
    exact MemLp.integrable (by norm_num) mg
  have cW : Continuous (gradient W) :=
    TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hWC.of_le (by norm_num))
  have hfin : IsFiniteMeasure (S y) := by
    have : IsProbabilityMeasure (S y) := hprob
    infer_instance
  have iφW : Integrable (fun x => φ x * fderiv ℝ W x a) (S y) :=
    (hφ1.continuous.mul (((hWC.of_le (by norm_num : (1 : WithTop ℕ∞) ≤ 2)).continuous_fderiv
      (by norm_num)).clm_apply continuous_const)).integrable_of_hasCompactSupport hc.mul_right
  have iφg : Integrable (fun x => φ x • g y x) (S y) :=
    (hφ1.continuous.smul cg).integrable_of_hasCompactSupport hc.smul_right
  have iGφ : Integrable (gradient φ) (S y) :=
    cgφ.integrable_of_hasCompactSupport (by
      have := (hc.fderiv ℝ).comp_left (g := (toDual ℝ E).symm) (map_zero _)
      exact this)
  have e1 : ∫ x, (φ x • (-(1 / 2 : ℝ) • fderiv ℝ V ((1 / 2 : ℝ) • (y + x)) -
      (1 / (4 * η)) • innerSL ℝ (y - x))) a ∂S y =
      inner ℝ (∫ x, gradient φ x ∂S y) a - inner ℝ (∫ x, φ x • g y x ∂S y) a := by
    have ibp := gibbs_compact_ibp W φ (hWC.of_le (by norm_num)) hφ1 hc a
    rw [← hSW] at ibp
    have iφga : Integrable (fun x => φ x * inner ℝ (g y x) a) (S y) :=
      (iφg.inner_const a).congr (Eventually.of_forall fun x => by simp [inner_smul_left])
    rw [← innerInt _ iGφ, ← innerInt _ iφg]
    simp only [inner_gradient_left, inner_smul_left, RCLike.conj_to_real]
    rw [ibp, ← integral_sub iφW iφga]
    refine integral_congr_ae (Eventually.of_forall fun x => ?_)
    simp only [smul_apply, smul_eq_mul, pt x, inner_gradient_left]
    ring
  have e2 : ∫ x, (-(1 / 2 : ℝ) • fderiv ℝ V ((1 / 2 : ℝ) • (y + x)) -
      (1 / (4 * η)) • innerSL ℝ (y - x)) a ∂S y = -inner ℝ (∫ x, g y x ∂S y) a := by
    simp only [pt]
    rw [integral_sub (hgi'.inner_const a) (ig.inner_const a), innerInt _ hgi', innerInt _ ig,
      hg0', inner_zero_left, zero_sub]
  rw [e1, e2]
  simp only [inner_sub_left, inner_smul_left, RCLike.conj_to_real]
  ring

end Fibre

section Convergence

variable {X : Type*} [MeasurableSpace X] {m : Measure X}
  {F : Type*} [NormedAddCommGroup F] [NormedSpace ℝ F]

/-- On a probability space, convergence in `L²` gives convergence of the Bochner integrals. -/
private theorem tendsto_integral_of_l2 [IsProbabilityMeasure m]
    (f : X → F) (fs : ℕ → X → F) (hf : MemLp f 2 m) (hfs : ∀ k, MemLp (fs k) 2 m)
    (h : Tendsto (fun k => eLpNorm (fun x => fs k x - f x) 2 m) atTop (𝓝 0)) :
    Tendsto (fun k => ∫ x, fs k x ∂m) atTop (𝓝 (∫ x, f x ∂m)) := by
  refine tendsto_integral_of_L1 _ hf.1
    (Eventually.of_forall fun k => (hfs k).integrable (by norm_num)) ?_
  refine tendsto_of_tendsto_of_tendsto_of_le_of_le tendsto_const_nhds h (fun _ => zero_le)
    fun k => ?_
  rw [← eLpNorm_one_eq_lintegral_enorm]
  exact eLpNorm_le_eLpNorm_of_exponent_le (by norm_num) ((hfs k).1.sub hf.1)

/-- Convergence in `L²` gives convergence of the Bochner integrals of the functions multiplied
by a fixed square-integrable function. -/
private theorem tendsto_integral_smul_of_l2
    (a : X → ℝ) (as : ℕ → X → ℝ) (g : X → F)
    (hg : MemLp g 2 m) (ha : MemLp a 2 m) (has : ∀ k, MemLp (as k) 2 m)
    (h : Tendsto (fun k => eLpNorm (fun x => as k x - a x) 2 m) atTop (𝓝 0)) :
    Tendsto (fun k => ∫ x, as k x • g x ∂m) atTop (𝓝 (∫ x, a x • g x ∂m)) := by
  refine tendsto_integral_of_L1 _ (ha.1.smul hg.1)
    (Eventually.of_forall fun k => memLp_one_iff_integrable.mp (hg.smul (has k))) ?_
  have bound (k : ℕ) : ∫⁻ x, ‖as k x • g x - a x • g x‖ₑ ∂m ≤
      eLpNorm (fun x => as k x - a x) 2 m * eLpNorm g 2 m := by
    have e : (fun x => as k x • g x - a x • g x) = (fun x => as k x - a x) • g := by
      funext x
      simp [sub_smul]
    rw [← eLpNorm_one_eq_lintegral_enorm, e]
    exact eLpNorm_smul_le_mul_eLpNorm hg.1 ((has k).1.sub ha.1)
  refine tendsto_of_tendsto_of_tendsto_of_le_of_le tendsto_const_nhds ?_ (fun _ => zero_le) bound
  have := ENNReal.Tendsto.mul_const h (Or.inr hg.2.ne)
  simpa using this

end Convergence

/-- **PBPS Lemma C.1, the derivative formula (C.8).** Let `T` be the macroscopic reflection
`(T u)(y) = E[u(Y₋) | Y₊ = y]` on `L²(π_η^Y)` and let `G` be the gradient on smooth compactly
supported functions. If `u` is in the domain of the closure of `G`, with gradient `v`, then
`T u` is in that domain and, for almost every `y`, its gradient at `y` is
`E[v(Y₋) | Y₊ = y] - Cov(u(Y₋), ∇V(X) | Y₊ = y)`, where `X = (Y₊ + Y₋) / 2`. The four
conditional integrals in this expression exist for almost every `y`. -/
theorem actual_macroscopic_derivative_formula
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let g := fun y x : E => gradient V ((1 / 2 : ℝ) • (y + x))
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
            u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
        ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
          ∃ w : Lp E 2 ν, (T u, w) ∈ G.closure.graph ∧
            ∀ᵐ y ∂ν,
              Integrable (v : E → E) (S y) ∧ Integrable (u : E → ℝ) (S y) ∧
              Integrable (g y) (S y) ∧ Integrable (fun x => u x • g y x) (S y) ∧
              w y = (∫ x, v x ∂S y) -
                ((∫ x, u x • g y x ∂S y) - (∫ x, u x ∂S y) • ∫ x, g y x ∂S y) := by
  classical
  intro μ J ν S g T hT G hG u v huv
  obtain ⟨hμ, hJ, hν, S₀, hS₀, hSd, hSc, hSf, hSs, -⟩ :=
    CenteredDefectOperator.actual_centered_selfadjoint_defect
      hα hαβ hV hH hη hβη
  obtain ⟨-, G₀, -, hClosable, -, hG₀, T', K, hTK⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient
      hα hαβ hV hH hη hβη
  obtain ⟨-, G₂, -, -, -, hG₂, hlit⟩ :=
    SourceMeanGradientDomain.literal_source_mean_in_closed_gradient
      hα hαβ hV hH hη hβη
  let : IsProbabilityMeasure ν := hν
  let : IsMarkovKernel S₀ := hS₀
  let Λ := J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2))
  let : Λ.IsCondKernel S₀ := hSc
  have eT' : T' = T := ContinuousLinearMap.ext fun u => Lp.ext ((hTK u).2.2.1.trans (hT u).symm)
  have eG₀ : G = G₀ := LinearPMap.eq_of_eq_graph (by
    ext ⟨a, b⟩
    rw [hG, hG₀])
  have eG₂ : G = G₂ := LinearPMap.eq_of_eq_graph (by
    ext ⟨a, b⟩
    rw [hG, hG₂])
  subst eG₀
  subst eG₂
  have hSy (y : E) : S y = S₀ y := (hSd y).symm
  have hcomp : ν ⊗ₘ S₀ = Λ := by
    calc
      ν ⊗ₘ S₀ = Λ.fst ⊗ₘ S₀ := by rw [hSf]
      _ = Λ := Measure.disintegrate Λ S₀
  -- the reflected conditional law leaves `ν` invariant
  have hinv : S₀.Invariant ν := by
    have h := Measure.snd_compProd ν S₀
    rw [hcomp, hSs] at h
    exact h.symm
  -- an almost sure property under `ν` holds almost surely on almost every fibre
  have fibre_ae {p : E → Prop} (hp : ∀ᵐ x ∂ν, p x) : ∀ᵐ y ∂ν, ∀ᵐ x ∂S₀ y, p x := by
    apply Measure.ae_ae_of_ae_comp
    rw [hinv.def]
    exact hp
  -- approximating smooth functions
  have hcl := huv
  rw [← hClosable.graph_closure_eq_closure_graph] at hcl
  obtain ⟨z, hz, hzlim⟩ := mem_closure_iff_seq_limit.mp
    (show (u, v) ∈ closure (G.graph : Set (Lp ℝ 2 ν × Lp E 2 ν)) from hcl)
  choose φ hφ hφc hφu hφv using fun n => (hG (z n).1 (z n).2).mp (hz n)
  -- the formula for each approximant, almost everywhere
  have step (n : ℕ) : ∀ᵐ y ∂ν, (K (z n).1) y =
      (∫ x, gradient (φ n) x ∂S y) -
        ((∫ x, φ n x • g y x ∂S y) - (∫ x, φ n x ∂S y) • ∫ x, g y x ∂S y) := by
    obtain ⟨hTf, hGrad, hmem⟩ := hlit (φ n) (hφ n) (hφc n)
    have e1 : T (z n).1 = hTf.toLp _ := by
      apply Lp.ext
      filter_upwards [hT (z n).1, hTf.coeFn_toLp, fibre_ae (hφu n)] with y h1 h2 h3
      rw [h1, h2]
      have h3' : ((z n).1 : E → ℝ) =ᵐ[S y] φ n := by
        rw [hSy y]
        exact h3
      exact integral_congr_ae h3'
    have e2 : K (z n).1 = hGrad.toLp _ :=
      G.closure.mem_graph_snd_inj (eT' ▸ (hTK (z n).1).1) hmem e1
    rw [e2]
    filter_upwards [hGrad.coeFn_toLp] with y h
    rw [h]
    exact smooth_derivative_formula hα hαβ hV hH hη hβη (φ n) (hφ n) (hφc n) y
  refine ⟨K u, eT' ▸ (hTK u).1, ?_⟩
  -- the smooth functions and their gradients are square integrable for every finite measure
  have memφ (m : Measure E) [IsFiniteMeasure m] (n : ℕ) :
      MemLp (φ n) 2 m ∧ MemLp (gradient (φ n)) 2 m := by
    have hφ1 : ContDiff ℝ 1 (φ n) := (hφ n).of_le (by norm_num)
    have cg := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hφ1
    have hcg : HasCompactSupport (gradient (φ n)) :=
      ((hφc n).fderiv ℝ).comp_left (g := (toDual ℝ E).symm) (map_zero _)
    exact ⟨(hφ n).continuous.memLp_of_hasCompactSupport (hφc n),
      cg.memLp_of_hasCompactSupport hcg⟩
  -- convergence in `L²(ν)` of the smooth functions and of their gradients
  have tz1 : Tendsto (fun n => (z n).1) atTop (𝓝 u) := (continuous_fst.tendsto _).comp hzlim
  have tz2 : Tendsto (fun n => (z n).2) atTop (𝓝 v) := (continuous_snd.tendsto _).comp hzlim
  have cA : Tendsto (fun n => eLpNorm (fun x => φ n x - u x) 2 ν) atTop (𝓝 0) := by
    refine ((Lp.tendsto_Lp_iff_tendsto_eLpNorm' _ _).mp tz1).congr fun n => eLpNorm_congr_ae ?_
    filter_upwards [hφu n] with x hx
    simp [hx]
  have cB : Tendsto (fun n => eLpNorm (fun x => gradient (φ n) x - v x) 2 ν) atTop (𝓝 0) := by
    refine ((Lp.tendsto_Lp_iff_tendsto_eLpNorm' _ _).mp tz2).congr fun n => eLpNorm_congr_ae ?_
    filter_upwards [hφv n] with x hx
    simp [hx]
  -- a subsequence along which both converge on almost every fibre, and the gradients of the
  -- means converge almost everywhere
  obtain ⟨n₁, hn₁, f₁⟩ := invariant_kernel_fibre_subsequence hinv (by norm_num) (by norm_num)
    φ (u : E → ℝ) (fun n => (memφ ν n).1) (Lp.memLp u) cA
  obtain ⟨n₂, hn₂, f₂⟩ := invariant_kernel_fibre_subsequence hinv (by norm_num) (by norm_num)
    (fun n => gradient (φ (n₁ n))) (v : E → E) (fun n => (memφ ν _).2) (Lp.memLp v)
    (cB.comp hn₁.tendsto_atTop)
  have tK : Tendsto (fun n => K (z (n₁ (n₂ n))).1) atTop (𝓝 (K u)) :=
    ((K.continuous.tendsto _).comp tz1).comp (hn₁.comp hn₂).tendsto_atTop
  obtain ⟨n₃, hn₃, f₃⟩ := (tendstoInMeasure_of_tendsto_Lp tK).exists_seq_tendsto_ae
  let ms : ℕ → ℕ := fun k => n₁ (n₂ (n₃ k))
  filter_upwards [f₁, f₂, f₃, ae_all_iff.mpr step] with y h1 h2 h3 hstep
  obtain ⟨-, mu', tA⟩ := h1
  obtain ⟨-, mv', tB⟩ := h2
  obtain ⟨-, -, -, -, -, mg⟩ := conditional_potential_facts hα hαβ hV hH hη hβη y
  have mg' : MemLp (g y) 2 (S₀ y) := by
    rw [← hSy y]
    exact mg
  have tA' : Tendsto (fun k => eLpNorm (fun x => φ (ms k) x - u x) 2 (S₀ y)) atTop (𝓝 0) :=
    tA.comp (hn₂.comp hn₃).tendsto_atTop
  have tB' : Tendsto (fun k => eLpNorm (fun x => gradient (φ (ms k)) x - v x) 2 (S₀ y))
      atTop (𝓝 0) := tB.comp hn₃.tendsto_atTop
  -- the three conditional integrals converge
  have L1 := tendsto_integral_of_l2 (m := S₀ y) (v : E → E) (fun k => gradient (φ (ms k)))
    mv' (fun k => (memφ (S₀ y) _).2) tB'
  have L3 := tendsto_integral_of_l2 (m := S₀ y) (u : E → ℝ) (fun k => φ (ms k))
    mu' (fun k => (memφ (S₀ y) _).1) tA'
  have L2 := tendsto_integral_smul_of_l2 (m := S₀ y) (u : E → ℝ) (fun k => φ (ms k)) (g y)
    mg' mu' (fun k => (memφ (S₀ y) _).1) tA'
  have hk (k : ℕ) : (K (z (ms k)).1) y = (∫ x, gradient (φ (ms k)) x ∂S₀ y) -
      ((∫ x, φ (ms k) x • g y x ∂S₀ y) -
        (∫ x, φ (ms k) x ∂S₀ y) • ∫ x, g y x ∂S₀ y) := by
    have h := hstep (ms k)
    rw [hSy y] at h
    exact h
  have L := L1.sub (L2.sub (L3.smul_const (∫ x, g y x ∂S₀ y)))
  have hlim := tendsto_nhds_unique h3 (L.congr fun k => (hk k).symm)
  rw [hSy y]
  exact ⟨mv'.integrable (by norm_num), mu'.integrable (by norm_num),
    mg'.integrable (by norm_num), memLp_one_iff_integrable.mp (mg'.smul mu'), hlim⟩

end

end AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicDerivativeFormula
