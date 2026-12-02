import AutoSamplingTheory.TechnicalLemmas.Analysis.GibbsGradientMean
import AutoSamplingTheory.TechnicalLemmas.Measure.AffineGibbs
import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped ENNReal NNReal
noncomputable section
set_option maxHeartbeats 2000000
set_option maxRecDepth 10000

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- Move the conditional position law to its normalized Lebesgue density. -/
private theorem normalized_fibre (V : E → ℝ) (y : E) {η : ℝ} (hη : 0 < η) :
    ((volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))).map
        (fun x => (Real.sqrt η)⁻¹ • (x-y)) =
      volume.tilted (fun w => -(‖w‖^2/2 + V (y + Real.sqrt η • w))) := by
  let r := Real.sqrt η
  let W := fun x : E => V x + ‖x-y‖^2/(2*η)
  have hr : r ≠ 0 := (Real.sqrt_pos.mpr hη).ne'
  have h := TechnicalLemmas.Measure.AffineGibbs.map_affine_gibbs
    W (-(r⁻¹ • y)) (s := r⁻¹) (inv_ne_zero hr)
  have eqn : (volume.tilted (fun x => -W x)).map (fun x => r⁻¹ • (x-y)) =
      volume.tilted (fun w => -W (y+r • w)) := by
    convert! h using 1
    · congr 1
      funext x
      simp [sub_eq_add_neg,add_comm]
    · congr 1
      funext w
      simp [inv_inv,smul_add,smul_smul,hr,add_comm]
  rw [eqn]
  congr 1
  funext w
  dsimp only [W]
  rw [add_sub_cancel_left, norm_smul, Real.norm_eq_abs, mul_pow, sq_abs,
    show r^2 = η from Real.sq_sqrt hη.le]
  field_simp [hη.ne']
  ring

omit [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] in
/-- Positivity on b·v−Hv gives the square bound for a positive symmetric Hessian. -/
private theorem hessian_square (H : E →L[ℝ] E) (b : ℝ) (hb : 0 < b)
    (hs : ∀ u v, inner ℝ (H u) v = inner ℝ u (H v))
    (h : ∀ u, 0 ≤ inner ℝ (H u) u ∧ inner ℝ (H u) u ≤ b*‖u‖^2) (v : E) :
    ‖H v‖^2 ≤ b*inner ℝ (H v) v := by
  have t := (h (b • v - H v)).1
  have diag : inner ℝ (H (H v)) v = ‖H v‖^2 := by rw [hs, real_inner_self_eq_norm_sq]
  simp only [map_sub, map_smul, inner_sub_left, inner_sub_right, real_inner_smul_left,
    real_inner_smul_right, diag, real_inner_self_eq_norm_sq] at t
  have hmul : b * (‖H v‖^2 - b*inner ℝ (H v) v) ≤ 0 := by
    nlinarith only [t, (h (H v)).2]
  exact sub_nonpos.mp (nonpos_of_mul_nonpos_right hmul hb)

omit [MeasurableSpace E] [BorelSpace E] in
private theorem fibre_calculus [CompleteSpace E] {V : E → ℝ} {α β η : ℝ}
    (hα : 0 < α) (hαβ : α ≤ β) (hη : 0 < η) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x a : E, α*‖a‖^2 ≤ fderiv ℝ (fderiv ℝ V) x a a ∧
      fderiv ℝ (fderiv ℝ V) x a a ≤ β*‖a‖^2) (y : E) :
    let U := fun w : E => ‖w‖^2/2 + V (y+Real.sqrt η • w)
    let g := fun w : E => Real.sqrt η • gradient V (y+Real.sqrt η • w)
    ContDiff ℝ 2 U ∧ (∀ w, gradient U w = w + g w) ∧
    (∀ w a, ‖a‖^2 ≤ fderiv ℝ (fderiv ℝ U) w a a ∧
      fderiv ℝ (fderiv ℝ U) w a a ≤ (1+β*η)*‖a‖^2) ∧
    ∀ a : E, let f := fun w => inner ℝ a (g w)
      ContDiff ℝ 1 f ∧ ∀ w, 0 ≤ fderiv ℝ f w a ∧
        fderiv ℝ f w a ≤ (β*η)*‖a‖^2 ∧ ‖gradient f w‖^2 ≤ (β*η)*fderiv ℝ f w a := by
  intro U g
  let r := Real.sqrt η
  let A := fun w : E => y+r • w
  let D : E →L[ℝ] E := r • ContinuousLinearMap.id ℝ E
  let J : E →L[ℝ] E →L[ℝ] ℝ := (toDual ℝ E).toContinuousLinearMap
  have hA (w : E) : HasFDerivAt A D w := by
    change HasFDerivAt (fun w : E => y+r • w) D w
    convert ((hasFDerivAt_id w).const_smul r).const_add y using 1
    simp
  have hVd := hV.differentiable (by norm_num : (2 : WithTop ℕ∞) ≠ 0)
  have hVdd := (hV.fderiv_right (m := 1) (by norm_num)).differentiable_one
  have chain (w : E) : HasFDerivAt (fun u => V (A u)) (r • fderiv ℝ V (A w)) w := by
    have eqn : (fderiv ℝ V (A w)).comp D = r • fderiv ℝ V (A w) := by
      ext a
      simp [D]
    rw [← eqn]
    exact (hVd (A w)).hasFDerivAt.comp w (hA w)
  have quad (w : E) : HasFDerivAt (fun u : E => ‖u‖^2/2) (J w) w := by
    convert! ((hasFDerivAt_id w).norm_sq).const_mul (1/2 : ℝ) using 1 <;>
      first | rfl | (funext u; simp only [id_eq]; ring) | (ext a; simp [J])
  have DU : fderiv ℝ U = fun w => J w + r • fderiv ℝ V (A w) :=
    funext fun w => ((quad w).add (chain w)).fderiv
  have hU : ContDiff ℝ 2 U :=
    ((contDiff_id.norm_sq (𝕜 := ℝ)).div_const 2).add
      (hV.comp (contDiff_const.add (contDiff_id.const_smul r)))
  have grad (w : E) : gradient U w = w + g w := by
    apply ext_inner_right ℝ
    intro a
    rw [inner_gradient_left, DU]
    simp [J,g,A,r,inner_add_left,real_inner_smul_left,inner_gradient_left]
  have DU2 (w a : E) : fderiv ℝ (fderiv ℝ U) w a a =
      ‖a‖^2 + η*fderiv ℝ (fderiv ℝ V) (A w) a a := by
    rw [DU]
    have hdd : HasFDerivAt (fun z => J z + r • fderiv ℝ V (A z))
        (J + r • (fderiv ℝ (fderiv ℝ V) (A w)).comp D) w := J.hasFDerivAt (x := w) |>.add (((hVdd (A w)).hasFDerivAt.comp w (hA w)).const_smul r)
    rw [hdd.fderiv]
    change inner ℝ a a + r * (fderiv ℝ (fderiv ℝ V) (A w) (r • a)) a = _
    simp only [map_smul, smul_apply, smul_eq_mul, real_inner_self_eq_norm_sq, ← mul_assoc]
    rw [show r*r=η by simpa only [pow_two] using Real.sq_sqrt hη.le]
  have hb : 0 < β*η := mul_pos (hα.trans_le hαβ) hη
  refine ⟨hU, grad, ?_, ?_⟩
  · intro w a
    rw [DU2]
    constructor
    · have h := le_trans (mul_nonneg hα.le (sq_nonneg _)) (hH (A w) a).1
      linarith [mul_nonneg hη.le h]
    · linarith [mul_le_mul_of_nonneg_left (hH (A w) a).2 hη.le]
  · intro a f
    have repr : f = fun w => r * fderiv ℝ V (A w) a := by
      funext w
      dsimp only [f,g]
      rw [real_inner_smul_right, real_inner_comm, inner_gradient_left]
    have hAC : ContDiff ℝ 1 A := contDiff_const.add (contDiff_id.const_smul r)
    have hfc : ContDiff ℝ 1 f := repr ▸
      contDiff_const.mul (((hV.fderiv_right (m := 1) (by norm_num)).comp hAC).clm_apply contDiff_const)
    refine ⟨hfc, ?_⟩
    intro w
    let H := η • continuousLinearMapOfBilin (fderiv ℝ (fderiv ℝ V) (A w))
    have form (u b : E) : inner ℝ (H u) b = η*fderiv ℝ (fderiv ℝ V) (A w) u b := by
      change inner ℝ (η • continuousLinearMapOfBilin (fderiv ℝ (fderiv ℝ V) (A w)) u) b = _
      rw [real_inner_smul_left, continuousLinearMapOfBilin_apply]
    have hs (u b : E) : inner ℝ (H u) b = inner ℝ u (H b) := by
      calc
        _ = η*fderiv ℝ (fderiv ℝ V) (A w) u b := form u b
        _ = η*fderiv ℝ (fderiv ℝ V) (A w) b u := by rw [hV.contDiffAt.isSymmSndFDerivAt (by norm_num) u b]
        _ = inner ℝ u (H b) := (form b u).symm.trans (real_inner_comm _ _)
    have hform (u : E) : 0 ≤ inner ℝ (H u) u ∧ inner ℝ (H u) u ≤ (β*η)*‖u‖^2 := by
      rw [form]
      constructor
      · exact mul_nonneg hη.le ((mul_nonneg hα.le (sq_nonneg _)).trans (hH (A w) u).1)
      · linarith [mul_le_mul_of_nonneg_left (hH (A w) u).2 hη.le]
    have df (u : E) : fderiv ℝ f w u = inner ℝ (H a) u := by
      rw [repr]
      have he := ((((hVdd (A w)).hasFDerivAt.comp w (hA w)).clm_apply (hasFDerivAt_const a w)).const_mul r)
      rw [show fderiv ℝ (fun z => r * fderiv ℝ V (A z) a) w = _ from he.fderiv, hs,
        show inner ℝ a (H u) = inner ℝ (H u) a from real_inner_comm _ _, form]
      simp [D, ← mul_assoc, show r*r=η by simpa only [pow_two] using Real.sq_sqrt hη.le]
    have gf : gradient f w = H a := by
      apply ext_inner_right ℝ
      intro u
      rw [inner_gradient_left, df]
    rw [df, gf]
    exact ⟨(hform a).1, (hform a).2, hessian_square H _ hb hs hform a⟩

/-- The normalized Gibbs integration-by-parts identity for each of the two tests. -/
private theorem covariance_score [CompleteSpace E] (U : E → ℝ) (hU : ContDiff ℝ 2 U)
    (hI : Integrable (fun w => Real.exp (-U w)) (volume : Measure E))
    (b : E) (f : E → ℝ) (hf : ContDiff ℝ 1 f) :
    let q := (volume : Measure E).tilted (fun w => -U w)
    let score := fun w => inner ℝ b (gradient U w)
    IsProbabilityMeasure q → MemLp f 2 q → MemLp score 2 q →
    (∫ w, score w ∂q) = 0 → Integrable (fun w => fderiv ℝ f w b) q →
    covariance f score q = ∫ w, fderiv ℝ f w b ∂q := by
  intro q score hprob hp hs hmean hdf
  let e := fun w => Real.exp (-U w)
  have he : ContDiff ℝ 1 e := (hU.of_le (by norm_num)).neg.exp
  have de (w : E) : fderiv ℝ e w b = -(e w * score w) := by
    rw [show fderiv ℝ e w = _ from ((hU.differentiable (by norm_num) w).hasFDerivAt.neg.exp).fderiv]
    dsimp only [score,e]
    rw [real_inner_comm,inner_gradient_left]
    simp
  have toVolume (φ : E → ℝ) (hφ : Integrable φ q) :
      Integrable (fun w => e w * φ w) (volume : Measure E) :=
    (integrable_tilted_iff hI φ).mp hφ
  have de_f : (fun w => fderiv ℝ e w b * f w) = fun w => -(e w * (f w * score w)) := by
    funext w
    rw [de]
    ring
  have h1 : Integrable (fun w => fderiv ℝ e w b * f w) (volume : Measure E) := by
    rw [de_f]
    exact (toVolume _ (hp.integrable_mul hs)).neg
  have ibp := integral_mul_fderiv_eq_neg_fderiv_mul_of_integrable h1
    (toVolume _ hdf) (toVolume _ (hp.integrable (by norm_num)))
    (fun w _ => he.differentiable_one w) (fun w _ => hf.differentiable_one w)
  rw [de_f,integral_neg,neg_neg] at ibp
  have normalized (φ : E → ℝ) : (∫ w, φ w ∂q) =
      (∫ w, e w * φ w)/(∫ w, e w) := by
    rw [integral_tilted]
    simp only [smul_eq_mul]
    rw [← integral_div]
    apply integral_congr_ae
    filter_upwards with w
    dsimp only [e]
    ring
  rw [covariance_eq_sub hp hs, hmean, mul_zero, sub_zero, normalized, normalized]
  exact congrArg (fun t => t/(∫ w, e w)) ibp.symm

/-- Conditional gradient mean and both covariance statements of PBPS Lemma C.4. -/
theorem conditional_gradient_covariance
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x a : E, α * ‖a‖^2 ≤ fderiv ℝ (fderiv ℝ V) x a a ∧
      fderiv ℝ (fderiv ℝ V) x a a ≤ β * ‖a‖^2)
    (hη : 0 < η) (hβη : β * η ≤ 1/2) (y : E) :
    let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let q := μy.map (fun x => (Real.sqrt η)⁻¹ • (x-y))
    let g := fun w : E => Real.sqrt η • gradient V (y + Real.sqrt η • w)
    let covW := covarianceBilin q
    IsProbabilityMeasure q ∧ MemLp (id : E → E) 2 q ∧ MemLp g 2 q ∧
    (∫ w, g w ∂q) = -(∫ w, w ∂q) ∧
    (∀ a b : E, covariance (fun w : E => inner ℝ a w) (fun w => inner ℝ b (g w)) q =
      inner ℝ a b - covW a b) ∧
    ∀ a : E, variance (fun w => inner ℝ a (g w)) q ≤
      (β*η/(1-β*η)) * (‖a‖^2 - covW a a) ∧
      (β*η/(1-β*η)) * (‖a‖^2 - covW a a) ≤ 2*β*η * (‖a‖^2 - covW a a) := by
  classical
  let : CompleteSpace E := FiniteDimensional.complete ℝ E
  intro μy q g covW
  let U := fun w : E => ‖w‖^2/2 + V (y + Real.sqrt η • w)
  let L := β*η
  have hL : 0 < L := mul_pos (hα.trans_le hαβ) hη
  have hsmall : L ≤ 1/2 := hβη
  have law : q = volume.tilted (fun w => -U w) := normalized_fibre V y hη
  obtain ⟨hU, grad, curvature, component⟩ := fibre_calculus hα hαβ hη hV hH y
  change ∀ w, gradient U w = w + g w at grad
  let M : ℝ≥0 := ⟨1+L, by linarith⟩
  have hM : (1 : ℝ≥0) ≤ M := by exact_mod_cast (show (1 : ℝ) ≤ 1+L by linarith)
  have hcurv : ∀ w a : E, ((1 : ℝ≥0) : ℝ)*‖a‖^2 ≤ fderiv ℝ (fderiv ℝ U) w a a ∧
      fderiv ℝ (fderiv ℝ U) w a a ≤ (M : ℝ)*‖a‖^2 := by
    change ∀ w a : E, 1*‖a‖^2 ≤ fderiv ℝ (fderiv ℝ U) w a a ∧
      fderiv ℝ (fderiv ℝ U) w a a ≤ (1+β*η)*‖a‖^2
    simpa only [one_mul,U] using curvature
  obtain ⟨hp, hw, _⟩ := TechnicalLemmas.Analysis.GibbsGradientMoment.gibbs_covariance_lower
    (α := 1) (β := M) zero_lt_one hM hU hcurv
  rw [← law] at hp hw
  let : IsProbabilityMeasure q := hp
  have hscore := TechnicalLemmas.Analysis.GibbsGradientMean.integrable_gradient_and_integral_eq_zero
    (α := 1) (β := M) zero_lt_one hU hcurv
  obtain ⟨_, hscore1, mean⟩ := hscore
  rw [← law] at hscore1 mean
  have energy := (TechnicalLemmas.Analysis.GibbsGradientMoment.gibbs_gradient_moment
    (α := 1) (β := M) zero_lt_one hM hU hcurv).2.1
  rw [← law] at energy
  have hscore2 : MemLp (gradient U) 2 q :=
    (memLp_two_iff_integrable_sq_norm (TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hU.of_le (by norm_num))).aestronglyMeasurable).2 energy
  have hg : MemLp g 2 q := by
    apply (memLp_congr_ae (f := gradient U - id) (g := g) ?_).mp (hscore2.sub hw)
    filter_upwards with w
    change gradient U w - w = g w
    rw [grad]
    abel
  have meanEq : (∫ w, w ∂q) + (∫ w, g w ∂q) = 0 := by
    change (∫ w, id w ∂q) + (∫ w, g w ∂q) = 0
    rw [← integral_add (hw.integrable (by norm_num)) (hg.integrable (by norm_num))]
    exact (integral_congr_ae (Filter.Eventually.of_forall fun w => (grad w).symm)).trans mean
  have gmean : (∫ w, g w ∂q) = -(∫ w, w ∂q) := by
    rw [← add_eq_zero_iff_eq_neg, add_comm]
    exact meanEq
  refine ⟨hp, hw, hg, gmean, ?_⟩
  have hI : Integrable (fun w => Real.exp (-U w)) (volume : Measure E) :=
    TechnicalLemmas.Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn
      (m := 1) zero_lt_one (hU.differentiable (by norm_num))
      (TechnicalLemmas.Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower
        hU (fun w a => (hcurv w a).1))
  let X := fun a (w : E) => inner ℝ a w
  let G := fun a (w : E) => inner ℝ a (g w)
  let score := fun b (w : E) => inner ℝ b (gradient U w)
  have hx (a : E) : MemLp (X a) 2 q := hw.const_inner a
  have hG (a : E) : MemLp (G a) 2 q := hg.const_inner a
  have hs (a : E) : MemLp (score a) 2 q := hscore2.const_inner a
  have split (b : E) : score b = X b + G b := by
    funext w
    simp only [score, grad, inner_add_right, Pi.add_apply, X, G]
  have meanS (b : E) : (∫ w, score b w ∂q) = 0 := by
    change (∫ w, (innerSL ℝ b) (gradient U w) ∂q) = 0
    rw [(innerSL ℝ b).integral_comp_comm hscore1, mean, map_zero]
  have ibp (b : E) (f : E → ℝ) (hf : ContDiff ℝ 1 f) (h : MemLp f 2 q)
      (hd : Integrable (fun w => fderiv ℝ f w b) q) :
      covariance f (score b) q = ∫ w, fderiv ℝ f w b ∂q := by
    have bridge := covariance_score U hU hI b f hf
    rw [← law] at bridge
    exact bridge hp h (hs b) (meanS b) hd
  have mixed (a b : E) : covariance (X a) (G b) q = inner ℝ a b - covW a b := by
    have deriv (w : E) : fderiv ℝ (X a) w b = inner ℝ a b :=
      congrArg (fun D : E →L[ℝ] ℝ => D b) (innerSL ℝ a).fderiv
    have hdx : Integrable (fun w => fderiv ℝ (X a) w b) q := by simp only [deriv]; exact integrable_const _
    have h := ibp b (X a) (innerSL ℝ a).contDiff (hx a) hdx
    rw [split, covariance_add_right (hx a) (hx b) (hG b)] at h
    simp only [deriv, integral_const, probReal_univ, one_smul] at h
    have varW : covW a b = covariance (X a) (X b) q := covarianceBilin_apply_eq_cov hw a b
    linarith
  refine ⟨mixed, ?_⟩
  intro a
  let f := G a
  let D := fun w => fderiv ℝ f w a
  obtain ⟨hc, hess⟩ := component a
  change ContDiff ℝ 1 f at hc
  change ∀ w, 0 ≤ D w ∧ D w ≤ L*‖a‖^2 ∧ ‖gradient f w‖^2 ≤ L*D w at hess
  have hDmeas : Continuous D := (hc.continuous_fderiv (by norm_num)).clm_apply continuous_const
  have hD : Integrable D q := (integrable_const (L*‖a‖^2)).mono' hDmeas.aestronglyMeasurable
    (Filter.Eventually.of_forall fun w => by
      rw [Real.norm_eq_abs, abs_of_nonneg (hess w).1]
      exact (hess w).2.1)
  have gradM := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hc
  have gradLp : MemLp (gradient f) 2 q := by
    apply MemLp.of_bound gradM.aestronglyMeasurable (L*‖a‖)
    filter_upwards with w
    apply (sq_le_sq₀ (norm_nonneg _) (mul_nonneg hL.le (norm_nonneg _))).mp
    calc
      _ ≤ L*D w := (hess w).2.2
      _ ≤ L*(L*‖a‖^2) := mul_le_mul_of_nonneg_left (hess w).2.1 hL.le
      _ = _ := by ring
  have hdiag := ibp a f hc (hG a) hD
  rw [split, covariance_add_right (hG a) (hx a) (hG a), covariance_self (hG a).aemeasurable] at hdiag
  have swap : covariance f (X a) q = covariance (X a) (G a) q := covariance_comm _ _
  rw [swap, mixed, real_inner_self_eq_norm_sq] at hdiag
  change ‖a‖^2 - covW a a + variance f q = ∫ w, D w ∂q at hdiag
  have pi := TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare.gibbs_c1_variance_poincare
    U hU hI (integral_exp_pos hI) 1 (1+L) zero_lt_one (by linarith)
    (fun w v => (hcurv w v).1) (fun w v => (hcurv w v).2)
  rw [← law] at pi
  obtain ⟨_, poincare⟩ := pi f hc (hG a) gradLp
  change 1*(∫ w, (f w - ∫ z, f z ∂q)^2 ∂q) ≤ ∫ w, ‖gradient f w‖^2 ∂q at poincare
  rw [one_mul, ← variance_eq_integral (hG a).aemeasurable] at poincare
  have hsq := (memLp_two_iff_integrable_sq_norm gradLp.aestronglyMeasurable).1 gradLp
  have bound := integral_mono hsq (hD.const_mul L) (fun w => (hess w).2.2)
  rw [integral_const_mul, ← hdiag] at bound
  have vnon := variance_nonneg f q
  have scaled : (1-L)*variance f q ≤ L*(‖a‖^2 - covW a a) := by
    linarith only [poincare.trans bound]
  have den : 0 < 1-L := by linarith
  have defect : 0 ≤ ‖a‖^2 - covW a a := nonneg_of_mul_nonneg_right
    ((mul_nonneg den.le vnon).trans scaled) hL
  change variance f q ≤ L/(1-L)*(‖a‖^2 - covW a a) ∧
    L/(1-L)*(‖a‖^2 - covW a a) ≤ 2*β*η*(‖a‖^2 - covW a a)
  constructor
  · rw [div_mul_eq_mul_div, le_div_iff₀ den, mul_comm]
    exact scaled
  · have c : L/(1-L) ≤ 2*L := (div_le_iff₀ den).2 (by nlinarith [mul_nonneg hL.le (show 0 ≤ 1-2*L by linarith)])
    have eqn : 2*L=2*β*η := by dsimp [L]; ring
    exact (mul_le_mul_of_nonneg_right c defect).trans_eq (by rw [eqn])

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance
