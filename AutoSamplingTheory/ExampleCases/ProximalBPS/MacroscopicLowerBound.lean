import AutoSamplingTheory.ExampleCases.ProximalBPS.RoughMeanGradient
import AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredDefectOperator
import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare
import AutoSamplingTheory.TechnicalLemmas.Measure.GaussianSqrtDensityDomain

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicLowerBound
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped RealInnerProductSpace ContDiff NNReal Topology
noncomputable section

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- A symmetric contraction whose defect is controlled as in (C.6) and (B.13) is bounded
below by minus one half. With `w = f + 2 T f` and
`Q = ‖f‖² - ‖T f‖² - 2 ⟪T f, T f - T (T f)⟫`, the proof is the identity
`‖f‖² + 2 ⟪f, T f⟫ = (4/9) Q + (1/16) ‖2 T w - (8/9) w‖² + (83/324) ‖w‖² + (1/4) (‖w‖² - ‖T w‖²)`
between nonnegative terms, so no spectral theorem is used. -/
private theorem lower_half_of_dirichlet {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] (T : H →L[ℝ] H)
    (hsa : ∀ x y, inner ℝ (T x) y = inner ℝ x (T y)) (hcontr : ∀ x, ‖T x‖ ≤ ‖x‖)
    (hQ : ∀ x, 2 * inner ℝ (T x) (T x - T (T x)) ≤ ‖x‖ ^ 2 - ‖T x‖ ^ 2) (f : H) :
    -(1 / 2) * ‖f‖ ^ 2 ≤ inner ℝ f (T f) := by
  set a := T f with ha
  set b := T a with hb
  have hfb : inner ℝ f b = inner ℝ a a := (hsa f a).symm
  have hbf : inner ℝ b f = inner ℝ a a := by rw [real_inner_comm, hfb]
  have haf : inner ℝ a f = inner ℝ f a := real_inner_comm _ _
  have hba : inner ℝ b a = inner ℝ a b := real_inner_comm _ _
  have q := hQ f
  rw [← ha, ← hb, inner_sub_right, ← real_inner_self_eq_norm_sq,
    ← real_inner_self_eq_norm_sq] at q
  have c2 : ‖T (f + (2 : ℝ) • a)‖ ^ 2 ≤ ‖f + (2 : ℝ) • a‖ ^ 2 :=
    pow_le_pow_left₀ (norm_nonneg _) (hcontr _) 2
  rw [map_add, map_smul, ← ha, ← hb, ← real_inner_self_eq_norm_sq,
    ← real_inner_self_eq_norm_sq] at c2
  simp only [inner_add_left, inner_add_right, real_inner_smul_left, real_inner_smul_right,
    haf, hba] at c2
  have w0 : 0 ≤ inner ℝ (f + (2 : ℝ) • a) (f + (2 : ℝ) • a) := real_inner_self_nonneg
  simp only [inner_add_left, inner_add_right, real_inner_smul_left, real_inner_smul_right,
    haf] at w0
  have v0 : 0 ≤ inner ℝ ((2 : ℝ) • (a + (2 : ℝ) • b) - (8 / 9 : ℝ) • (f + (2 : ℝ) • a))
      ((2 : ℝ) • (a + (2 : ℝ) • b) - (8 / 9 : ℝ) • (f + (2 : ℝ) • a)) := real_inner_self_nonneg
  simp only [inner_add_left, inner_add_right, inner_sub_left, inner_sub_right,
    real_inner_smul_left, real_inner_smul_right, hfb, hbf, haf, hba] at v0
  rw [← real_inner_self_eq_norm_sq]
  linear_combination (2 / 9) * q + (1 / 32) * v0 + (83 / 648) * w0 + (1 / 8) * c2

/-- The standard Gaussian is the normalized Gibbs law of the quadratic potential. This is the
case of a vanishing perturbation in the Gaussian density-domain theorem. -/
private theorem std_gaussian_gibbs_law :
    Integrable (fun u : E => Real.exp (-(‖u‖ ^ 2 / 2))) (volume : Measure E) ∧
      stdGaussian E = (volume : Measure E).tilted (fun u => -(‖u‖ ^ 2 / 2)) := by
  have h := (TechnicalLemmas.Measure.GaussianSqrtDensityDomain.gaussian_sqrt_density_domain
    (E := E) (rho := fun _ => 0) (L := 0) contDiff_const rfl (by simp)
    (fun u v => by simp)).2.2.1
  have law : stdGaussian E = (volume : Measure E).tilted (fun u => -(‖u‖ ^ 2 / 2)) := by
    simpa using h
  refine ⟨?_, law⟩
  by_contra hn
  rw [tilted_of_not_integrable hn] at law
  exact (IsProbabilityMeasure.ne_zero (stdGaussian E)) law

/-- The Gaussian Poincaré inequality with constant one, for continuously differentiable
functions with square integrable gradient. -/
private theorem std_gaussian_poincare {h : E → ℝ} (hh : ContDiff ℝ 1 h)
    (h2 : MemLp h 2 (stdGaussian E)) (hg : MemLp (gradient h) 2 (stdGaussian E)) :
    (∫ z, (h z - ∫ w, h w ∂stdGaussian E) ^ 2 ∂stdGaussian E) ≤
      ∫ z, ‖gradient h z‖ ^ 2 ∂stdGaussian E := by
  obtain ⟨hI, law⟩ := std_gaussian_gibbs_law (E := E)
  let W := fun u : E => ‖u‖ ^ 2 / 2
  have hW : ContDiff ℝ 2 W := (contDiff_id.norm_sq (𝕜 := ℝ)).div_const 2
  let L : E →L[ℝ] E →L[ℝ] ℝ := (toDual ℝ E).toContinuousLinearMap
  have d1 : fderiv ℝ W = fun w => L w := funext fun w => by
    have q : HasFDerivAt (fun u : E => ‖u‖ ^ 2 / 2) (L w) w := by
      convert! ((hasFDerivAt_id w).norm_sq).const_mul (1 / 2 : ℝ) using 1 <;>
        first | rfl | (funext u; simp only [id_eq]; ring) | (ext a; simp [L])
    exact q.fderiv
  have hess (x a : E) : fderiv ℝ (fderiv ℝ W) x a a = ‖a‖ ^ 2 := by
    rw [d1, show fderiv ℝ (fun w => L w) x = L from L.fderiv]
    simp [L]
  have p := TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare.gibbs_c1_variance_poincare
    W hW hI (integral_exp_pos hI) 1 1 one_pos le_rfl
    (fun x a => by rw [hess, one_mul]) (fun x a => by rw [hess, one_mul])
  dsimp only at p
  rw [← law] at p
  have r := (p h hh h2 hg).2
  simpa only [one_mul, TechnicalLemmas.FunctionalInequalities.Poincare.variance,
    TechnicalLemmas.FunctionalInequalities.Poincare.dirichletEnergy] using r

/-- For a fixed centre, the Gaussian Poincaré inequality applied to the odd difference
`z ↦ φ (x + r z) - φ (x - r z)`, whose Gaussian mean vanishes by symmetry. -/
private theorem gaussian_difference_energy {φ : E → ℝ} (hφ : ContDiff ℝ 1 φ) {C D : ℝ}
    (hC : ∀ x, |φ x| ≤ C) (hD : ∀ x, ‖gradient φ x‖ ≤ D) (r : ℝ) (x : E) :
    (∫ z, (φ (x + r • z) - φ (x - r • z)) ^ 2 ∂stdGaussian E) ≤
      2 * r ^ 2 * ∫ z, (‖gradient φ (x + r • z)‖ ^ 2 + ‖gradient φ (x - r • z)‖ ^ 2)
        ∂stdGaussian E := by
  let γ := stdGaussian E
  let h := fun z : E => φ (x + r • z) - φ (x - r • z)
  have cg := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hφ
  have hp : ContDiff ℝ 1 (fun z : E => φ (x + r • z)) :=
    hφ.comp (contDiff_const.add (contDiff_id.const_smul r))
  have hm : ContDiff ℝ 1 (fun z : E => φ (x - r • z)) :=
    hφ.comp (contDiff_const.sub (contDiff_id.const_smul r))
  have hh : ContDiff ℝ 1 h := hp.sub hm
  have hd : Differentiable ℝ φ := hφ.differentiable (by norm_num)
  have gradh : gradient h = fun z => r • (gradient φ (x + r • z) + gradient φ (x - r • z)) := by
    funext z
    have a1 : HasFDerivAt (fun z : E => x + r • z) (r • ContinuousLinearMap.id ℝ E) z :=
      ((hasFDerivAt_id z).const_smul r).const_add x
    have a2 : HasFDerivAt (fun z : E => x - r • z) (-(r • ContinuousLinearMap.id ℝ E)) z :=
      ((hasFDerivAt_id z).const_smul r).const_sub x
    have b1 := (hd (x + r • z)).hasFDerivAt.comp z a1
    have b2 := (hd (x - r • z)).hasFDerivAt.comp z a2
    apply HasGradientAt.gradient
    rw [hasGradientAt_iff_hasFDerivAt]
    have e : (toDual ℝ E) (r • (gradient φ (x + r • z) + gradient φ (x - r • z))) =
        (fderiv ℝ φ (x + r • z)).comp (r • ContinuousLinearMap.id ℝ E) -
          (fderiv ℝ φ (x - r • z)).comp (-(r • ContinuousLinearMap.id ℝ E)) := by
      ext v
      rw [toDual_apply_apply, real_inner_smul_left, inner_add_left, inner_gradient_left,
        inner_gradient_left]
      simp only [ContinuousLinearMap.comp_smulₛₗ, RingHom.id_apply, ContinuousLinearMap.comp_id,
        ContinuousLinearMap.comp_neg, sub_neg_eq_add, add_apply, smul_apply, smul_eq_mul]
      ring
    rw [e]
    exact b1.sub b2
  have neg_inv : γ.map (fun z : E => -z) = γ := by
    have := stdGaussian_map (LinearIsometryEquiv.neg ℝ : E ≃ₗᵢ[ℝ] E)
    simpa using this
  have swap : (∫ z, φ (x - r • z) ∂γ) = ∫ z, φ (x + r • z) ∂γ := by
    conv_rhs => rw [← neg_inv]
    rw [integral_map measurable_neg.aemeasurable hp.continuous.aestronglyMeasurable]
    simp [sub_eq_add_neg]
  have bp (z : E) : ‖φ (x + r • z)‖ ≤ C := hC _
  have bm (z : E) : ‖φ (x - r • z)‖ ≤ C := hC _
  have ip : Integrable (fun z : E => φ (x + r • z)) γ :=
    Integrable.of_bound hp.continuous.aestronglyMeasurable C (.of_forall bp)
  have im : Integrable (fun z : E => φ (x - r • z)) γ :=
    Integrable.of_bound hm.continuous.aestronglyMeasurable C (.of_forall bm)
  have mean : (∫ z, h z ∂γ) = 0 := by
    change (∫ z, (φ (x + r • z) - φ (x - r • z)) ∂γ) = 0
    rw [integral_sub ip im, swap, sub_self]
  have h2 : MemLp h 2 γ := MemLp.of_bound hh.continuous.aestronglyMeasurable (C + C)
    (.of_forall fun z => (norm_sub_le _ _).trans (add_le_add (bp z) (bm z)))
  have cgp : Continuous (fun z : E => gradient φ (x + r • z)) :=
    cg.comp (continuous_const.add (continuous_id.const_smul r))
  have cgm : Continuous (fun z : E => gradient φ (x - r • z)) :=
    cg.comp (continuous_const.sub (continuous_id.const_smul r))
  have cgh : Continuous (fun z : E => r • (gradient φ (x + r • z) + gradient φ (x - r • z))) :=
    continuous_const.smul (cgp.add cgm)
  have hg2 : MemLp (gradient h) 2 γ := by
    rw [gradh]
    refine MemLp.of_bound cgh.aestronglyMeasurable (|r| * (D + D)) (.of_forall fun z => ?_)
    rw [norm_smul, Real.norm_eq_abs]
    exact mul_le_mul_of_nonneg_left ((norm_add_le _ _).trans (add_le_add (hD _) (hD _)))
      (abs_nonneg r)
  have P := std_gaussian_poincare hh h2 hg2
  rw [mean] at P
  simp only [sub_zero] at P
  have isq : Integrable (fun z : E => ‖gradient φ (x + r • z)‖ ^ 2) γ :=
    Integrable.of_bound (cgp.norm.pow 2).aestronglyMeasurable (D ^ 2) (.of_forall fun z => by
      rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
      exact pow_le_pow_left₀ (norm_nonneg _) (hD _) 2)
  have isqm : Integrable (fun z : E => ‖gradient φ (x - r • z)‖ ^ 2) γ :=
    Integrable.of_bound (cgm.norm.pow 2).aestronglyMeasurable (D ^ 2) (.of_forall fun z => by
      rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
      exact pow_le_pow_left₀ (norm_nonneg _) (hD _) 2)
  calc
    (∫ z, (φ (x + r • z) - φ (x - r • z)) ^ 2 ∂γ) ≤ ∫ z, ‖gradient h z‖ ^ 2 ∂γ := P
    _ ≤ ∫ z, 2 * r ^ 2 * (‖gradient φ (x + r • z)‖ ^ 2 + ‖gradient φ (x - r • z)‖ ^ 2) ∂γ := by
      have isum : Integrable (fun z : E => 2 * r ^ 2 *
          (‖gradient φ (x + r • z)‖ ^ 2 + ‖gradient φ (x - r • z)‖ ^ 2)) γ :=
        (isq.add isqm).const_mul _
      apply integral_mono_of_nonneg (.of_forall fun z => sq_nonneg _) isum
      refine .of_forall fun z => ?_
      rw [gradh]
      change ‖r • (gradient φ (x + r • z) + gradient φ (x - r • z))‖ ^ 2 ≤
        2 * r ^ 2 * (‖gradient φ (x + r • z)‖ ^ 2 + ‖gradient φ (x - r • z)‖ ^ 2)
      rw [norm_smul, mul_pow, Real.norm_eq_abs, sq_abs]
      have par := parallelogram_law_with_norm ℝ (gradient φ (x + r • z)) (gradient φ (x - r • z))
      have e : r ^ 2 * ‖gradient φ (x + r • z) + gradient φ (x - r • z)‖ ^ 2 =
          2 * r ^ 2 * (‖gradient φ (x + r • z)‖ ^ 2 + ‖gradient φ (x - r • z)‖ ^ 2) -
            r ^ 2 * ‖gradient φ (x + r • z) - gradient φ (x - r • z)‖ ^ 2 := by
        linear_combination (r ^ 2) * par
      rw [e]
      linarith [mul_nonneg (sq_nonneg r)
        (sq_nonneg ‖gradient φ (x + r • z) - gradient φ (x - r • z)‖)]
    _ = _ := integral_const_mul _ _

/-- The pointwise Gaussian estimate integrated over the centre, written on the law of the
reflected pair `(X + r Z, X - r Z)`. -/
private theorem reflected_pair_energy (μ : Measure E) [IsProbabilityMeasure μ] (r : ℝ)
    {φ : E → ℝ} (hφ : ContDiff ℝ 1 φ) {C D : ℝ} (hC : ∀ x, |φ x| ≤ C)
    (hD : ∀ x, ‖gradient φ x‖ ≤ D) :
    let Λ := (μ.prod (stdGaussian E)).map
      (fun p : E × E => (p.1 + r • p.2, p.1 - r • p.2))
    (∫ p, (φ p.1 - φ p.2) ^ 2 ∂Λ) ≤
      2 * r ^ 2 * ((∫ p, ‖gradient φ p.1‖ ^ 2 ∂Λ) + ∫ p, ‖gradient φ p.2‖ ^ 2 ∂Λ) := by
  intro Λ
  let γ := stdGaussian E
  let m := fun p : E × E => (p.1 + r • p.2, p.1 - r • p.2)
  have hm : Measurable m := by fun_prop
  have cφ := hφ.continuous
  have cg := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hφ
  have e0 : (∫ p, (φ p.1 - φ p.2) ^ 2 ∂Λ) =
      ∫ p, (φ (p.1 + r • p.2) - φ (p.1 - r • p.2)) ^ 2 ∂μ.prod γ :=
    integral_map hm.aemeasurable (by fun_prop : Continuous fun p : E × E =>
      (φ p.1 - φ p.2) ^ 2).aestronglyMeasurable
  have e1 : (∫ p, ‖gradient φ p.1‖ ^ 2 ∂Λ) = ∫ p, ‖gradient φ (p.1 + r • p.2)‖ ^ 2 ∂μ.prod γ :=
    integral_map hm.aemeasurable (by fun_prop : Continuous fun p : E × E =>
      ‖gradient φ p.1‖ ^ 2).aestronglyMeasurable
  have e2 : (∫ p, ‖gradient φ p.2‖ ^ 2 ∂Λ) = ∫ p, ‖gradient φ (p.1 - r • p.2)‖ ^ 2 ∂μ.prod γ :=
    integral_map hm.aemeasurable (by fun_prop : Continuous fun p : E × E =>
      ‖gradient φ p.2‖ ^ 2).aestronglyMeasurable
  have i0 : Integrable (fun p : E × E => (φ (p.1 + r • p.2) - φ (p.1 - r • p.2)) ^ 2)
      (μ.prod γ) :=
    Integrable.of_bound (by fun_prop : Continuous fun p : E × E =>
      (φ (p.1 + r • p.2) - φ (p.1 - r • p.2)) ^ 2).aestronglyMeasurable ((C + C) ^ 2)
      (.of_forall fun p => by
        rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
        have h1 := abs_le.mp (hC (p.1 + r • p.2))
        have h2 := abs_le.mp (hC (p.1 - r • p.2))
        exact sq_le_sq' (by linarith) (by linarith))
  have i1 : Integrable (fun p : E × E => ‖gradient φ (p.1 + r • p.2)‖ ^ 2) (μ.prod γ) :=
    Integrable.of_bound (by fun_prop : Continuous fun p : E × E =>
      ‖gradient φ (p.1 + r • p.2)‖ ^ 2).aestronglyMeasurable (D ^ 2) (.of_forall fun p => by
        rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
        exact pow_le_pow_left₀ (norm_nonneg _) (hD _) 2)
  have i2 : Integrable (fun p : E × E => ‖gradient φ (p.1 - r • p.2)‖ ^ 2) (μ.prod γ) :=
    Integrable.of_bound (by fun_prop : Continuous fun p : E × E =>
      ‖gradient φ (p.1 - r • p.2)‖ ^ 2).aestronglyMeasurable (D ^ 2) (.of_forall fun p => by
        rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
        exact pow_le_pow_left₀ (norm_nonneg _) (hD _) 2)
  have i3 : Integrable (fun p : E × E => 2 * r ^ 2 *
      (‖gradient φ (p.1 + r • p.2)‖ ^ 2 + ‖gradient φ (p.1 - r • p.2)‖ ^ 2)) (μ.prod γ) :=
    (i1.add i2).const_mul _
  rw [e0, e1, e2, ← integral_add i1 i2, ← integral_const_mul, integral_prod _ i0,
    integral_prod _ i3]
  apply integral_mono i0.integral_prod_left i3.integral_prod_left
  intro x
  exact (gaussian_difference_energy hφ hC hD r x).trans_eq (integral_const_mul _ _).symm

/-- **PBPS Lemma B.1, the lower bound in (B.14), with (C.6).** Let `T` be the macroscopic
reflection `(T u)(y) = E[u(Y₋) | Y₊ = y]` on `L²(π_η^Y)`. For the gradient `G` on smooth
compactly supported functions, the quadratic form of `I - T` is at most `2 η ‖∇u‖²` on the
domain of the closure of `G`. On all of `L²(π_η^Y)`, `T` is bounded below by `-1/2`; this
second bound does not refer to a gradient. -/
theorem actual_macroscopic_lower_bound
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
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      (∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
            u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
        ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
          inner ℝ u (u - T u) ≤ 2 * η * ‖v‖ ^ 2) ∧
      ∀ u : Lp ℝ 2 ν, -(1 / 2) * ‖u‖ ^ 2 ≤ inner ℝ u (T u) := by
  classical
  intro μ J ν S T hT
  obtain ⟨hμ, hJ, hν, S₀, hS₀, hSd, hSc, hSf, hSs, U, -, -, -, M, -, T₀, hsa₀, hT₀, -⟩ :=
    CenteredDefectOperator.actual_centered_selfadjoint_defect hα hαβ hV hH hη hβη
  obtain ⟨-, G, -, hClosable, -, hG, T', K, hTK⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hβη
  let : IsProbabilityMeasure μ := hμ
  let : IsProbabilityMeasure ν := hν
  let : IsMarkovKernel S₀ := hS₀
  let Λ := J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2))
  let : Λ.IsCondKernel S₀ := hSc
  have eT₀ : T₀ = T := ContinuousLinearMap.ext fun u => Lp.ext <| by
    have h := (hT₀ u).2.2.2.1
    simp only [hSd] at h
    exact h.trans (hT u).symm
  have eT' : T' = T := ContinuousLinearMap.ext fun u => Lp.ext ((hTK u).2.2.1.trans (hT u).symm)
  have eG (G₁ : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν)
      (hG₁ : ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G₁.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) : G₁ = G :=
    LinearPMap.eq_of_eq_graph (by
      ext ⟨u, v⟩
      rw [hG₁, hG])
  have hsa (x y : Lp ℝ 2 ν) : inner ℝ (T x) y = inner ℝ x (T y) :=
    (ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp (eT₀ ▸ hsa₀)) x y
  have hcontr (x : Lp ℝ 2 ν) : ‖T x‖ ≤ ‖x‖ := eT' ▸ (hTK x).2.1
  have hfst : Λ.fst = ν := hSf
  have hsnd : Λ.snd = ν := hSs
  have hSy (y : E) : S y = S₀ y := (hSd y).symm
  obtain ⟨r, hrdef⟩ : ∃ r : ℝ, r = Real.sqrt η := ⟨_, rfl⟩
  have hr : r ^ 2 = η := by rw [hrdef, Real.sq_sqrt hη.le]
  have hΛ : Λ = (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1 + r • p.2, p.1 - r • p.2)) := by
    dsimp only [Λ, J]
    rw [Measure.map_map (by fun_prop) (by fun_prop), hrdef]
    congr 1
    funext p
    change (p.1 + Real.sqrt η • p.2, (2 : ℝ) • p.1 - (p.1 + Real.sqrt η • p.2)) =
      (p.1 + Real.sqrt η • p.2, p.1 - Real.sqrt η • p.2)
    rw [two_smul]
    congr 1
    abel
  have hΛp : IsProbabilityMeasure Λ := Measure.isProbabilityMeasure_map (by fun_prop)
  have hcomp : ν ⊗ₘ S₀ = Λ := by
    calc
      ν ⊗ₘ S₀ = Λ.fst ⊗ₘ S₀ := by rw [hSf]
      _ = Λ := Measure.disintegrate Λ S₀
  have hstation : S₀ ∘ₘ ν = ν := by
    rw [← Measure.snd_compProd, hcomp]
    exact hSs
  have smooth (u : Lp ℝ 2 ν) (v : Lp E 2 ν) (h : (u, v) ∈ G.graph) :
      inner ℝ u (u - T u) ≤ 2 * η * ‖v‖ ^ 2 := by
    obtain ⟨φ, hφ, hc, hu, hv⟩ := (hG u v).mp h
    have hφ1 : ContDiff ℝ 1 φ := hφ.of_le (by norm_num)
    have cφ := hφ1.continuous
    have cg := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hφ1
    obtain ⟨C, hC⟩ := cφ.bounded_above_of_compact_support hc
    obtain ⟨D, hD'⟩ := (hφ1.continuous_fderiv (by norm_num)).bounded_above_of_compact_support
      (hc.fderiv ℝ)
    have hD (x : E) : ‖gradient φ x‖ ≤ D := by
      simpa [gradient] using hD' x
    have C0 : 0 ≤ C := (norm_nonneg _).trans (hC 0)
    have En := reflected_pair_energy μ r hφ1 hC hD
    dsimp only at En
    rw [← hΛ] at En
    have fstI (g : E → ℝ) (hg : Continuous g) : (∫ p, g p.1 ∂Λ) = ∫ y, g y ∂ν := by
      rw [← hfst]
      exact (integral_map measurable_fst.aemeasurable hg.aestronglyMeasurable).symm
    have sndI (g : E → ℝ) (hg : Continuous g) : (∫ p, g p.2 ∂Λ) = ∫ y, g y ∂ν := by
      rw [← hsnd]
      exact (integral_map measurable_snd.aemeasurable hg.aestronglyMeasurable).symm
    have nu : ‖u‖ ^ 2 = ∫ y, (φ y) ^ 2 ∂ν := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      exact integral_congr_ae (hu.mono fun y hy => by
        simp only [hy, real_inner_self_eq_norm_sq, Real.norm_eq_abs, sq_abs])
    have nv : ‖v‖ ^ 2 = ∫ y, ‖gradient φ y‖ ^ 2 ∂ν := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      exact integral_congr_ae (hv.mono fun y hy => by
        simp only [hy, real_inner_self_eq_norm_sq])
    have bound (F : E × E → ℝ) (hF : Continuous F) (B : ℝ) (hB : ∀ p, |F p| ≤ B) :
        Integrable F Λ := Integrable.of_bound hF.aestronglyMeasurable B (.of_forall hB)
    have iprod : Integrable (fun p : E × E => φ p.1 * φ p.2) Λ :=
      bound _ (by fun_prop) (C * C) fun p => by
        rw [abs_mul]
        exact mul_le_mul (hC _) (hC _) (abs_nonneg _) C0
    have i1 : Integrable (fun p : E × E => (φ p.1) ^ 2) Λ :=
      bound _ (by fun_prop) (C ^ 2) fun p => by
        rw [abs_of_nonneg (sq_nonneg _)]
        exact sq_le_sq' (by linarith [abs_le.mp (hC p.1)]) (abs_le.mp (hC p.1)).2
    have i2 : Integrable (fun p : E × E => (φ p.2) ^ 2) Λ :=
      bound _ (by fun_prop) (C ^ 2) fun p => by
        rw [abs_of_nonneg (sq_nonneg _)]
        exact sq_le_sq' (by linarith [abs_le.mp (hC p.2)]) (abs_le.mp (hC p.2)).2
    have fiber : ∀ᵐ y ∂ν, (u : E → ℝ) =ᵐ[S₀ y] φ :=
      Measure.ae_ae_of_ae_comp (by rw [hstation]; exact hu)
    have cross : inner ℝ u (T u) = ∫ p, φ p.1 * φ p.2 ∂Λ := by
      rw [L2.inner_def, ← hcomp, Measure.integral_compProd (hcomp ▸ iprod)]
      apply integral_congr_ae
      filter_upwards [hu, hT u, fiber] with y hy hTy hfy
      rw [hTy, hy, hSy y, integral_congr_ae hfy, integral_const_mul, RCLike.inner_apply,
        conj_trivial]
      ring
    have expand : (∫ p, (φ p.1 - φ p.2) ^ 2 ∂Λ) =
        (∫ p, (φ p.1) ^ 2 ∂Λ) + (∫ p, (φ p.2) ^ 2 ∂Λ) - 2 * ∫ p, φ p.1 * φ p.2 ∂Λ := by
      have i12 : Integrable (fun p : E × E => (φ p.1) ^ 2 + (φ p.2) ^ 2) Λ := i1.add i2
      have ip2 : Integrable (fun p : E × E => 2 * (φ p.1 * φ p.2)) Λ := iprod.const_mul 2
      rw [← integral_add i1 i2, ← integral_const_mul, ← integral_sub i12 ip2]
      refine integral_congr_ae (.of_forall fun p => ?_)
      dsimp only
      ring
    rw [fstI (fun y => (φ y) ^ 2) (by fun_prop), sndI (fun y => (φ y) ^ 2) (by fun_prop)] at expand
    rw [expand, fstI (fun y => ‖gradient φ y‖ ^ 2) (by fun_prop),
      sndI (fun y => ‖gradient φ y‖ ^ 2) (by fun_prop), hr] at En
    rw [inner_sub_right, real_inner_self_eq_norm_sq, cross, nu, nv]
    linarith
  have closed (u : Lp ℝ 2 ν) (v : Lp E 2 ν) (h : (u, v) ∈ G.closure.graph) :
      inner ℝ u (u - T u) ≤ 2 * η * ‖v‖ ^ 2 := by
    rw [← hClosable.graph_closure_eq_closure_graph] at h
    have hc : IsClosed {p : Lp ℝ 2 ν × Lp E 2 ν |
        inner ℝ p.1 (p.1 - T p.1) ≤ 2 * η * ‖p.2‖ ^ 2} :=
      isClosed_le (by fun_prop) (by fun_prop)
    exact closure_minimal (s := (G.graph : Set (Lp ℝ 2 ν × Lp E 2 ν)))
      (fun p hp => smooth p.1 p.2 hp) hc h
  refine ⟨fun G₁ hG₁ => ?_, fun u => lower_half_of_dirichlet T hsa hcontr (fun x => ?_) u⟩
  · rw [eG G₁ hG₁]
    exact closed
  · have b := hTK x
    rw [eT'] at b
    have c := closed (T x) (K x) b.1
    linarith [b.2.2.2.2.2]

end

end AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicLowerBound
