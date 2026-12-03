import AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicDerivativeFormula
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineApproximation
import AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicLowerBound
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance
import AutoSamplingTheory.ExampleCases.ProximalBPS.RoughMeanGradient
import AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredDefectOperator
import AutoSamplingTheory.TechnicalLemmas.Measure.AffineGibbs
import AutoSamplingTheory.TechnicalLemmas.Analysis.Calculus.Gradient
import Mathlib.Probability.Moments.CovarianceBilin

/-!
# PBPS Lemma C.6, (C.18): the energy estimate

Source: Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, Appendix C.3, Lemma C.6, second part, with the
steps (C.19)–(C.27) of its proof.

Let `w` be in the domain of the closed gradient on `L²(π_η^Y)`, let `a_y` be the conditional
mean of `∇w(Y₋)` given `Y₊ = y`, and let `Σ_y` be the conditional covariance of
`W = (X - Y₊) / √η`. With `𝓡 = ‖∇w‖² - ∫ ‖a_y‖² dπ_η^Y`, the paper states that
`𝓡 + ∫ a_yᵀ (I - Σ_y) a_y dπ_η^Y ≤ C ‖∇(I - U_PP) w‖ ‖∇w‖` when `βη` is below a universal
constant. This file proves the estimate for `βη ≤ 1/64` with `C = 3`.

The proof follows the paper. The derivative formula (C.8) gives the gradient of `(I - U_PP) w`
on almost every fibre, which is (C.19). Its pairing with `∇w(y) + a_y` is estimated on each
fibre with Lemma C.4, (C.20) and (C.21); Young's inequality with fixed weights is used where
the paper applies the Cauchy–Schwarz inequality after integration. Integration over `y`, (C.17)
and (C.22) then give the estimate.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineEnergy
open MeasureTheory ProbabilityTheory InnerProductSpace Filter
open scoped RealInnerProductSpace ENNReal NNReal Topology ContDiff
noncomputable section

section Fibre
variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The reflected conditional law is the image of the law of the rescaled displacement under
`w ↦ y + 2√η w`. -/
private theorem reflected_eq_map (V : E → ℝ) (y : E) {η : ℝ} (hη : 0 < η) :
    (volume : Measure E).tilted
        (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η)) =
      (((volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map
        (fun x => (Real.sqrt η)⁻¹ • (x - y))).map
          (fun w => y + (2 * Real.sqrt η) • w) := by
  have hr : Real.sqrt η ≠ 0 := (Real.sqrt_pos.mpr hη).ne'
  rw [Measure.map_map (by fun_prop) (by fun_prop)]
  have hcomp : ((fun w : E => y + (2 * Real.sqrt η) • w) ∘
      fun x : E => (Real.sqrt η)⁻¹ • (x - y)) = fun x : E => -y + (2 : ℝ) • x := by
    funext x
    simp only [Function.comp_apply, smul_smul]
    rw [mul_assoc, mul_inv_cancel₀ hr, mul_one]
    module
  rw [hcomp, TechnicalLemmas.Measure.AffineGibbs.map_affine_gibbs
    (fun x : E => V x + ‖x - y‖ ^ 2 / (2 * η)) (-y) (s := 2) (by norm_num)]
  congr 1
  funext x
  have ha : (2 : ℝ)⁻¹ • (x - -y) = (1 / 2 : ℝ) • (y + x) := by
    rw [sub_neg_eq_add, add_comm]
    norm_num
  have hb : (2 : ℝ)⁻¹ • (x - -y) - y = (1 / 2 : ℝ) • (x - y) := by
    module
  rw [hb, ha, norm_smul, norm_sub_rev x y]
  norm_num [Real.norm_eq_abs]
  field_simp
  ring

/-- Young's inequality for a product of two square-integrable functions. -/
private theorem integral_mul_le_young {X : Type*} [MeasurableSpace X] {m : Measure X}
    (f g : X → ℝ) (hf : MemLp f 2 m) (hg : MemLp g 2 m) {τ : ℝ} (hτ : 0 < τ) :
    ∫ x, f x * g x ∂m ≤
      τ / 2 * ∫ x, f x ^ 2 ∂m + 1 / (2 * τ) * ∫ x, g x ^ 2 ∂m := by
  have i1 : Integrable (fun x => f x ^ 2) m := hf.integrable_sq
  have i2 : Integrable (fun x => g x ^ 2) m := hg.integrable_sq
  have i3 : Integrable (fun x => f x * g x) m := hf.integrable_mul hg
  rw [← integral_const_mul, ← integral_const_mul,
    ← integral_add (i1.const_mul _) (i2.const_mul _)]
  refine integral_mono i3 ((i1.const_mul _).add (i2.const_mul _)) fun x => ?_
  have h : 0 ≤ (τ * f x - g x) ^ 2 / (2 * τ) := by positivity
  have e : (τ * f x - g x) ^ 2 / (2 * τ) =
      τ / 2 * f x ^ 2 + 1 / (2 * τ) * g x ^ 2 - f x * g x := by
    field_simp
    ring
  rw [e] at h
  change f x * g x ≤ τ / 2 * f x ^ 2 + 1 / (2 * τ) * g x ^ 2
  linarith

set_option maxHeartbeats 1600000 in
/-- Lemma C.4 and (C.21) in the coordinate of the reflected point `Y₋ = y + 2√η W`. -/
private theorem fibre_covariance {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1 / 2) (y : E) :
    let S := (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let q := ((volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map
      (fun x => (Real.sqrt η)⁻¹ • (x - y))
    let g := fun x : E => gradient V ((1 / 2 : ℝ) • (y + x))
    let m := ∫ x, x ∂S
    let B := fun a b : E => inner ℝ a b - covarianceBilin q a b
    IsProbabilityMeasure S ∧ MemLp (id : E → E) 2 S ∧ MemLp g 2 S ∧
    (∀ a b : E, ∫ x, inner ℝ a (x - m) * inner ℝ b (g x) ∂S = 2 * B a b) ∧
    (∀ b : E,
      ∫ x, (inner ℝ b (g x) - ∫ t, inner ℝ b (g t) ∂S) ^ 2 ∂S ≤ 2 * β * B b b) ∧
    (∀ a b : E,
      ∫ x, inner ℝ a (x - m) * inner ℝ b (x - m) ∂S = 4 * η * covarianceBilin q a b) ∧
    (∀ b : E, 0 ≤ B b b ∧ B b b ≤ β * η * ‖b‖ ^ 2) := by
  classical
  let : CompleteSpace E := FiniteDimensional.complete ℝ E
  intro S q g m B
  let r := Real.sqrt η
  have hr : 0 < r := Real.sqrt_pos.mpr hη
  have hr2 : r * r = η := Real.mul_self_sqrt hη.le
  let Φ := fun w : E => y + (2 * r) • w
  have hΦ : Measurable Φ := by fun_prop
  have hS : S = q.map Φ := reflected_eq_map V y hη
  let gq := fun w : E => r • gradient V (y + r • w)
  obtain ⟨hq, hid, hg, -, hcov, hvar⟩ :=
    ConditionalGradientCovariance.conditional_gradient_covariance
      (α := (α : ℝ)) (β := (β : ℝ)) hα (by exact_mod_cast hαβ) hV hH hη hβη y
  change IsProbabilityMeasure q at hq
  change MemLp (id : E → E) 2 q at hid
  change MemLp gq 2 q at hg
  change ∀ a b : E, covariance (fun w : E => inner ℝ a w) (fun w => inner ℝ b (gq w)) q =
      inner ℝ a b - covarianceBilin q a b at hcov
  change ∀ a : E, variance (fun w => inner ℝ a (gq w)) q ≤
      ((β : ℝ) * η / (1 - β * η)) * (‖a‖ ^ 2 - covarianceBilin q a a) ∧
      ((β : ℝ) * η / (1 - β * η)) * (‖a‖ ^ 2 - covarianceBilin q a a) ≤
        2 * β * η * (‖a‖ ^ 2 - covarianceBilin q a a) at hvar
  let : IsProbabilityMeasure q := hq
  have cgrad : Continuous (gradient V) :=
    TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))
  have cg : Continuous g := cgrad.comp (by fun_prop)
  have gΦ (w : E) : g (Φ w) = r⁻¹ • gq w := by
    change gradient V ((1 / 2 : ℝ) • (y + (y + (2 * r) • w))) =
      r⁻¹ • (r • gradient V (y + r • w))
    rw [smul_smul, inv_mul_cancel₀ hr.ne', one_smul]
    congr 1
    module
  let wbar := ∫ w, w ∂q
  have iid : Integrable (fun w : E => w) q := hid.integrable (by norm_num)
  have hm : m = y + (2 * r) • wbar := by
    change ∫ x, x ∂S = _
    rw [hS, integral_map hΦ.aemeasurable (f := fun x : E => x)
      continuous_id.aestronglyMeasurable]
    change ∫ w, (y + (2 * r) • w) ∂q = _
    have i2 : Integrable (fun w : E => (2 * r) • w) q := iid.smul (2 * r)
    rw [integral_add (f := fun _ : E => y) (g := fun w : E => (2 * r) • w)
      (integrable_const y) i2, integral_const, integral_smul]
    simp [wbar]
  have Φm (w : E) : Φ w - m = (2 * r) • (w - wbar) := by
    rw [hm]
    change y + (2 * r) • w - (y + (2 * r) • wbar) = _
    module
  -- scalar observables on the rescaled fibre
  have mX (a : E) : MemLp (fun w : E => inner ℝ a w) 2 q := hid.const_inner a
  have mY (b : E) : MemLp (fun w : E => inner ℝ b (gq w)) 2 q := hg.const_inner b
  have EX (a : E) : ∫ w, inner ℝ a w ∂q = inner ℝ a wbar := integral_inner iid a
  have eXc (a : E) : (fun w : E => inner ℝ a (w - wbar)) =
      fun w => inner ℝ a w - inner ℝ a wbar := by
    funext w
    rw [inner_sub_right]
  have mXc (a : E) : MemLp (fun w : E => inner ℝ a (w - wbar)) 2 q := by
    rw [eXc]
    exact (mX a).sub (memLp_const _)
  have EXc (a : E) : ∫ w, inner ℝ a (w - wbar) ∂q = 0 := by
    rw [eXc, integral_sub ((mX a).integrable (by norm_num)) (integrable_const _), EX,
      integral_const]
    simp
  have covXY (a b : E) : ∫ w, inner ℝ a (w - wbar) * inner ℝ b (gq w) ∂q = B a b := by
    have i1 : Integrable (fun w => inner ℝ a w * inner ℝ b (gq w)) q :=
      (mX a).integrable_mul (mY b)
    have i2 : Integrable (fun w => inner ℝ b (gq w)) q := (mY b).integrable (by norm_num)
    have e : ∫ w, inner ℝ a (w - wbar) * inner ℝ b (gq w) ∂q =
        ∫ w, (inner ℝ a w * inner ℝ b (gq w) -
          inner ℝ a wbar * inner ℝ b (gq w)) ∂q := by
      refine integral_congr_ae (Eventually.of_forall fun w => ?_)
      change inner ℝ a (w - wbar) * _ = _
      rw [inner_sub_right]
      ring
    rw [e, integral_sub i1 (i2.const_mul _), integral_const_mul]
    change _ = inner ℝ a b - covarianceBilin q a b
    rw [← hcov a b, covariance_eq_sub (mX a) (mY b), EX a]
    rfl
  -- the covariance identity of Lemma C.4 in the coordinate of `Y₋`
  have mg : MemLp g 2 S := by
    rw [hS]
    refine (memLp_map_measure_iff cg.aestronglyMeasurable hΦ.aemeasurable).mpr ?_
    have : g ∘ Φ = fun w => r⁻¹ • gq w := funext gΦ
    rw [this]
    exact hg.const_smul r⁻¹
  have h3 (a b : E) : ∫ x, inner ℝ a (x - m) * inner ℝ b (g x) ∂S = 2 * B a b := by
    have cc : Continuous fun x : E => inner ℝ a (x - m) * inner ℝ b (g x) :=
      (continuous_const.inner (continuous_id.sub continuous_const)).mul
        (continuous_const.inner cg)
    rw [hS, integral_map hΦ.aemeasurable cc.aestronglyMeasurable, ← covXY a b,
      ← integral_const_mul]
    refine integral_congr_ae (Eventually.of_forall fun w => ?_)
    change inner ℝ a (Φ w - m) * inner ℝ b (g (Φ w)) =
      2 * (inner ℝ a (w - wbar) * inner ℝ b (gq w))
    rw [Φm, gΦ, real_inner_smul_right, real_inner_smul_right]
    field_simp
  -- the variance bound of Lemma C.4 in the coordinate of `Y₋`
  have h4 (b : E) :
      ∫ x, (inner ℝ b (g x) - ∫ t, inner ℝ b (g t) ∂S) ^ 2 ∂S ≤ 2 * β * B b b := by
    have cb : Continuous fun x => inner ℝ b (g x) := continuous_const.inner cg
    have e1 : ∫ t, inner ℝ b (g t) ∂S = r⁻¹ * ∫ w, inner ℝ b (gq w) ∂q := by
      rw [hS, integral_map hΦ.aemeasurable cb.aestronglyMeasurable, ← integral_const_mul]
      refine integral_congr_ae (Eventually.of_forall fun w => ?_)
      change inner ℝ b (g (Φ w)) = _
      rw [gΦ, real_inner_smul_right]
    have cs : Continuous fun x =>
        (inner ℝ b (g x) - r⁻¹ * ∫ w, inner ℝ b (gq w) ∂q) ^ 2 :=
      (cb.sub continuous_const).pow 2
    rw [e1, hS, integral_map hΦ.aemeasurable cs.aestronglyMeasurable]
    have e2 : ∫ w, (inner ℝ b (g (Φ w)) - r⁻¹ * ∫ w, inner ℝ b (gq w) ∂q) ^ 2 ∂q =
        η⁻¹ * variance (fun w => inner ℝ b (gq w)) q := by
      rw [variance_eq_integral (mY b).1.aemeasurable,
        ← integral_const_mul η⁻¹
          (fun w => (inner ℝ b (gq w) - ∫ x, inner ℝ b (gq x) ∂q) ^ 2)]
      refine integral_congr_ae (Eventually.of_forall fun w => ?_)
      change (inner ℝ b (g (Φ w)) - _) ^ 2 = _
      rw [gΦ, real_inner_smul_right, ← mul_sub, mul_pow, inv_pow, sq r, hr2]
    rw [e2]
    have hv := (hvar b).1.trans (hvar b).2
    calc η⁻¹ * variance (fun w => inner ℝ b (gq w)) q
        ≤ η⁻¹ * (2 * β * η * (‖b‖ ^ 2 - covarianceBilin q b b)) :=
          mul_le_mul_of_nonneg_left hv (inv_nonneg.mpr hη.le)
      _ = 2 * β * B b b := by
          change _ = 2 * β * (inner ℝ b b - covarianceBilin q b b)
          rw [real_inner_self_eq_norm_sq]
          field_simp
  -- second moments of `Y₋` about its conditional mean
  have h6 (a b : E) :
      ∫ x, inner ℝ a (x - m) * inner ℝ b (x - m) ∂S = 4 * η * covarianceBilin q a b := by
    have cc : Continuous fun x : E => inner ℝ a (x - m) * inner ℝ b (x - m) :=
      (continuous_const.inner (continuous_id.sub continuous_const)).mul
        (continuous_const.inner (continuous_id.sub continuous_const))
    rw [covarianceBilin_apply hid a b, hS, integral_map hΦ.aemeasurable cc.aestronglyMeasurable,
      ← integral_const_mul]
    refine integral_congr_ae (Eventually.of_forall fun w => ?_)
    change inner ℝ a (Φ w - m) * inner ℝ b (Φ w - m) =
      4 * η * (inner ℝ a (w - wbar) * inner ℝ b (w - wbar))
    rw [Φm, real_inner_smul_right, real_inner_smul_right, ← hr2]
    ring
  -- (C.21)
  have h5 (b : E) : 0 ≤ B b b ∧ B b b ≤ β * η * ‖b‖ ^ 2 := by
    have hL : 0 < (β : ℝ) * η := mul_pos (hα.trans_le (by exact_mod_cast hαβ)) hη
    have hv := hvar b
    have hB : ‖b‖ ^ 2 - covarianceBilin q b b = B b b := by
      change _ = inner ℝ b b - _
      rw [real_inner_self_eq_norm_sq]
    rw [hB] at hv
    have h0 : 0 ≤ B b b := by
      have h := (variance_nonneg (fun w => inner ℝ b (gq w)) q).trans (hv.1.trans hv.2)
      by_contra hneg
      rw [not_le] at hneg
      nlinarith
    refine ⟨h0, ?_⟩
    set lam := (β : ℝ) * η / (1 - β * η) with hlam
    have hD : 0 < 1 - (β : ℝ) * η := by linarith
    have hlam0 : 0 < lam := div_pos hL hD
    have hlamD : lam * (1 - (β : ℝ) * η) = β * η := by
      rw [hlam]
      field_simp
    have mYc : MemLp (fun w => inner ℝ b (gq w) - ∫ t, inner ℝ b (gq t) ∂q) 2 q :=
      (mY b).sub (memLp_const _)
    have young := integral_mul_le_young (fun w => inner ℝ b (w - wbar))
      (fun w => inner ℝ b (gq w) - ∫ t, inner ℝ b (gq t) ∂q) (mXc b) mYc hlam0
    have lhs :
        ∫ w, inner ℝ b (w - wbar) * (inner ℝ b (gq w) - ∫ t, inner ℝ b (gq t) ∂q) ∂q =
          B b b := by
      have i1 : Integrable (fun w => inner ℝ b (w - wbar) * inner ℝ b (gq w)) q :=
        (mXc b).integrable_mul (mY b)
      have i2 : Integrable (fun w => inner ℝ b (w - wbar)) q := (mXc b).integrable (by norm_num)
      have e :
          ∫ w, inner ℝ b (w - wbar) * (inner ℝ b (gq w) - ∫ t, inner ℝ b (gq t) ∂q) ∂q =
          ∫ w, (inner ℝ b (w - wbar) * inner ℝ b (gq w) -
            (∫ t, inner ℝ b (gq t) ∂q) * inner ℝ b (w - wbar)) ∂q :=
        integral_congr_ae (Eventually.of_forall fun w => by ring)
      rw [e, integral_sub i1 (i2.const_mul _), integral_const_mul, EXc, covXY]
      ring
    have first : ∫ w, inner ℝ b (w - wbar) ^ 2 ∂q = covarianceBilin q b b := by
      rw [covarianceBilin_apply hid b b]
      exact integral_congr_ae (Eventually.of_forall fun w => sq _)
    have second :
        ∫ w, (inner ℝ b (gq w) - ∫ t, inner ℝ b (gq t) ∂q) ^ 2 ∂q ≤ lam * B b b := by
      rw [← variance_eq_integral (mY b).1.aemeasurable]
      exact hv.1
    rw [lhs, first] at young
    have hc : covarianceBilin q b b = ‖b‖ ^ 2 - B b b := by rw [← hB]; ring
    have key : (1 + lam) * B b b ≤ lam * ‖b‖ ^ 2 := by
      have h2 : 1 / (2 * lam) * ∫ w, (inner ℝ b (gq w) - ∫ t, inner ℝ b (gq t) ∂q) ^ 2 ∂q ≤
          1 / (2 * lam) * (lam * B b b) :=
        mul_le_mul_of_nonneg_left second (by positivity)
      have h3 : 1 / (2 * lam) * (lam * B b b) = B b b / 2 := by
        field_simp
      rw [hc] at young
      nlinarith
    calc B b b = (1 - (β : ℝ) * η) * ((1 + lam) * B b b) := by
          rw [show (1 - (β : ℝ) * η) * ((1 + lam) * B b b) =
            ((1 - (β : ℝ) * η) + lam * (1 - (β : ℝ) * η)) * B b b by ring, hlamD]
          ring
      _ ≤ (1 - (β : ℝ) * η) * (lam * ‖b‖ ^ 2) := mul_le_mul_of_nonneg_left key hD.le
      _ = β * η * ‖b‖ ^ 2 := by
          rw [← mul_assoc, mul_comm (1 - (β : ℝ) * η) lam, hlamD]
  -- the reflected conditional law is a probability measure with finite second moment
  have hSp : IsProbabilityMeasure S := by
    rw [hS]
    exact Measure.isProbabilityMeasure_map hΦ.aemeasurable
  have hSid : MemLp (id : E → E) 2 S := by
    rw [hS]
    refine (memLp_map_measure_iff aestronglyMeasurable_id hΦ.aemeasurable).mpr ?_
    exact (memLp_const y).add (hid.const_smul (2 * r))
  exact ⟨hSp, hSid, mg, h3, h4, h6, h5⟩

set_option maxHeartbeats 800000 in
/-- The inequality on one fibre behind (C.19)–(C.27). For a square-integrable `u`, vectors
`a`, `b`, the conditional covariance vector `N = Cov(u(Y₋), ∇V(X))` and the error `e` of the
affine approximation of `u` with coefficient `a`. -/
private theorem fibre_energy {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1 / 64) (y : E) (u : E → ℝ) (a b : E) :
    let S := (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let q := ((volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map
      (fun x => (Real.sqrt η)⁻¹ • (x - y))
    let g := fun x : E => gradient V ((1 / 2 : ℝ) • (y + x))
    MemLp u 2 S →
      ‖b‖ ^ 2 - ‖a‖ ^ 2 + 2 * (‖a‖ ^ 2 - covarianceBilin q a a) ≤
        inner ℝ (b + a)
            (b - a + ((∫ x, u x • g x ∂S) - (∫ x, u x ∂S) • ∫ x, g x ∂S)) +
          5 / 256 * ‖b - a‖ ^ 2 +
          (16 * η)⁻¹ * ∫ x, (u x - (∫ x, u x ∂S) - inner ℝ a (x - ∫ x, x ∂S)) ^ 2 ∂S := by
  classical
  intro S q g mu
  obtain ⟨hp, hid, mg, h3, h4, -, h5⟩ :=
    fibre_covariance hα hαβ hV hH hη (hβη.trans (by norm_num)) y
  change IsProbabilityMeasure S at hp
  change MemLp (id : E → E) 2 S at hid
  change MemLp g 2 S at mg
  let : IsProbabilityMeasure S := hp
  let m := ∫ x, x ∂S
  let c := ∫ x, u x ∂S
  let e := fun x : E => u x - c - inner ℝ a (x - m)
  let N := (∫ x, u x • g x ∂S) - c • ∫ x, g x ∂S
  let B := fun p r : E => inner ℝ p r - covarianceBilin q p r
  change ∀ p r : E, ∫ x, inner ℝ p (x - m) * inner ℝ r (g x) ∂S = 2 * B p r at h3
  change ∀ r : E, ∫ x, (inner ℝ r (g x) - ∫ t, inner ℝ r (g t) ∂S) ^ 2 ∂S ≤ 2 * β * B r r at h4
  change ∀ r : E, 0 ≤ B r r ∧ B r r ≤ β * η * ‖r‖ ^ 2 at h5
  change ‖b‖ ^ 2 - ‖a‖ ^ 2 + 2 * (‖a‖ ^ 2 - covarianceBilin q a a) ≤
    inner ℝ (b + a) (b - a + N) + 5 / 256 * ‖b - a‖ ^ 2 + (16 * η)⁻¹ * ∫ x, e x ^ 2 ∂S
  have t0 : 0 ≤ (β : ℝ) * η := mul_nonneg β.2 hη.le
  -- integrability
  have mlin (p : E) : MemLp (fun x : E => inner ℝ p (x - m)) 2 S :=
    (hid.sub (memLp_const m)).const_inner p
  have mgb (p : E) : MemLp (fun x => inner ℝ p (g x)) 2 S := mg.const_inner p
  have me : MemLp e 2 S := (mu.sub (memLp_const c)).sub (mlin a)
  have iu : Integrable u S := mu.integrable (by norm_num)
  have ig : Integrable g S := mg.integrable (by norm_num)
  have iug : Integrable (fun x => u x • g x) S := memLp_one_iff_integrable.mp (mg.smul mu)
  have iid : Integrable (fun x : E => x) S := hid.integrable (by norm_num)
  have ie : Integrable e S := me.integrable (by norm_num)
  have mean_lin (p : E) : ∫ x, inner ℝ p (x - m) ∂S = 0 := by
    have iidm : Integrable (fun x : E => x - m) S := iid.sub (integrable_const m)
    rw [integral_inner iidm p, integral_sub iid (integrable_const m), integral_const]
    simp [m]
  have mean_e : ∫ x, e x ∂S = 0 := by
    have i1 : Integrable (fun x => u x - c) S := iu.sub (integrable_const c)
    have i2 : Integrable (fun x => inner ℝ a (x - m)) S := (mlin a).integrable (by norm_num)
    change ∫ x, (u x - c - inner ℝ a (x - m)) ∂S = 0
    rw [integral_sub i1 i2, integral_sub iu (integrable_const c), integral_const, mean_lin]
    simp [c]
  -- the covariance vector tested against a direction, the form behind (C.19)
  have hN (p : E) : inner ℝ p N = 2 * B a p +
      ∫ x, e x * (inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) ∂S := by
    let Gp := fun x => inner ℝ p (g x)
    let gbar := ∫ t, Gp t ∂S
    have i1 : Integrable (fun x => inner ℝ a (x - m) * Gp x) S :=
      (mlin a).integrable_mul (mgb p)
    have i2 : Integrable (fun x => e x * Gp x) S := me.integrable_mul (mgb p)
    have i3 : Integrable Gp S := (mgb p).integrable (by norm_num)
    have e1 : ∫ x, u x * Gp x ∂S = c * gbar + 2 * B a p + ∫ x, e x * Gp x ∂S := by
      have hpt : (fun x => u x * Gp x) =
          fun x => c * Gp x + inner ℝ a (x - m) * Gp x + e x * Gp x := by
        funext x
        simp only [e]
        ring
      have i13 : Integrable (fun x => c * Gp x + inner ℝ a (x - m) * Gp x) S :=
        (i3.const_mul c).add i1
      rw [hpt, integral_add i13 i2, integral_add (i3.const_mul c) i1,
        integral_const_mul, h3 a p]
    have e2 : ∫ x, e x * (Gp x - gbar) ∂S = ∫ x, e x * Gp x ∂S := by
      have hpt : (fun x => e x * (Gp x - gbar)) = fun x => e x * Gp x - gbar * e x := by
        funext x
        ring
      rw [hpt, integral_sub i2 (ie.const_mul gbar), integral_const_mul, mean_e]
      ring
    calc inner ℝ p N = (∫ x, inner ℝ p (u x • g x) ∂S) - c * ∫ x, inner ℝ p (g x) ∂S := by
          simp only [N]
          rw [inner_sub_right, real_inner_smul_right, integral_inner iug p, integral_inner ig p]
      _ = (∫ x, u x * Gp x ∂S) - c * gbar := by
          congr 1
          exact integral_congr_ae (Eventually.of_forall fun x => real_inner_smul_right _ _ _)
      _ = 2 * B a p + ∫ x, e x * (Gp x - gbar) ∂S := by
          rw [e1, e2]
          ring
  -- conditional Cauchy–Schwarz in the form of Young's inequality, (C.20)
  have hY (p : E) : -(∫ x, e x * (inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) ∂S) ≤
      (16 * η)⁻¹ * (∫ x, e x ^ 2 ∂S) + 8 * (β * η) * B p p := by
    have mh : MemLp (fun x => inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) 2 S :=
      (mgb p).sub (memLp_const _)
    have young := integral_mul_le_young (fun x => -e x)
      (fun x => inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) me.neg mh
      (show (0 : ℝ) < 1 / (8 * η) by positivity)
    have el : ∫ x, -e x * (inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) ∂S =
        -(∫ x, e x * (inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) ∂S) := by
      rw [← integral_neg]
      exact integral_congr_ae (Eventually.of_forall fun x => by ring)
    have es : ∫ x, (-e x) ^ 2 ∂S = ∫ x, e x ^ 2 ∂S :=
      integral_congr_ae (Eventually.of_forall fun x => by ring)
    rw [el, es] at young
    have c1 : 1 / (8 * η) / 2 = (16 * η)⁻¹ := by
      field_simp
      ring
    have c2 : 1 / (2 * (1 / (8 * η))) = 4 * η := by
      field_simp
      ring
    rw [c1, c2] at young
    have h4' := mul_le_mul_of_nonneg_left (h4 p) (by positivity : (0 : ℝ) ≤ 4 * η)
    calc -(∫ x, e x * (inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) ∂S)
        ≤ (16 * η)⁻¹ * (∫ x, e x ^ 2 ∂S) +
            4 * η * ∫ x, (inner ℝ p (g x) - ∫ t, inner ℝ p (g t) ∂S) ^ 2 ∂S := young
      _ ≤ (16 * η)⁻¹ * (∫ x, e x ^ 2 ∂S) + 4 * η * (2 * β * B p p) := by linarith
      _ = (16 * η)⁻¹ * (∫ x, e x ^ 2 ∂S) + 8 * (β * η) * B p p := by ring
  -- the bilinear form `I - Σ_y`
  have Bexp (x z : E) (s : ℝ) :
      B (x + s • z) (x + s • z) = B x x + 2 * s * B x z + s ^ 2 * B z z := by
    simp only [B, inner_add_left, inner_add_right, real_inner_smul_left, real_inner_smul_right,
      map_add, map_smul, _root_.add_apply, _root_.smul_apply, smul_eq_mul]
    rw [real_inner_comm x z, covarianceBilin_comm z x]
    ring
  have Bright (x z : E) (s : ℝ) : B x (z + s • x) = B x z + s * B x x := by
    simp only [B, inner_add_right, real_inner_smul_right, map_add, map_smul, smul_eq_mul]
    ring
  -- the algebra on the fibre
  set r := b - a with hr
  have hba : b + a = r + (2 : ℝ) • a := by
    rw [hr]
    module
  have q1 := Bexp a r 1
  have q2 := Bexp r a 2
  have q3 := Bexp r a (-2)
  have n1 := (h5 (a + (1 : ℝ) • r)).1
  have n3 := (h5 (r + (-2 : ℝ) • a)).1
  have n2 := (h5 (r + (2 : ℝ) • a)).1
  have ua := (h5 a).1
  have ur := (h5 r).2
  have sym : B r a = B a r := by
    simp only [B]
    rw [real_inner_comm, covarianceBilin_comm]
  have f1 : B r r ≤ ‖r‖ ^ 2 / 64 := by
    have := mul_le_mul_of_nonneg_right hβη (sq_nonneg ‖r‖)
    linarith
  have f2 : 8 * ((β : ℝ) * η) * B (r + (2 : ℝ) • a) (r + (2 : ℝ) • a) ≤
      B (r + (2 : ℝ) • a) (r + (2 : ℝ) • a) / 8 := by
    have := mul_le_mul_of_nonneg_right hβη n2
    linarith
  have hin : inner ℝ (b + a) (b - a + N) = ‖b‖ ^ 2 - ‖a‖ ^ 2 + inner ℝ (b + a) N := by
    rw [inner_add_right, inner_add_left, inner_sub_right, inner_sub_right,
      real_inner_self_eq_norm_sq, real_inner_self_eq_norm_sq, real_inner_comm a b]
    ring
  have hNp := hN (b + a)
  have hYp := hY (b + a)
  have hBa : B a (b + a) = B a r + 2 * B a a := by
    rw [hba]
    exact Bright a r 2
  have eaa : ‖a‖ ^ 2 - covarianceBilin q a a = B a a := by
    simp only [B]
    rw [real_inner_self_eq_norm_sq]
  rw [hba] at hYp
  rw [hin, hNp, hBa, eaa]
  rw [hba]
  rw [sym] at q2 q3
  nlinarith [sq_nonneg ‖r‖]

end Fibre

section Hilbert

variable {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℝ H] [CompleteSpace H]

/-- `(I - T)² ≤ 3 (I - T²)` for a self-adjoint contraction with `T ≥ -1/2`, the inequality
displayed before (C.22). -/
private theorem norm_sub_sq_le_three (T : H →L[ℝ] H) (hsa : IsSelfAdjoint T)
    (hc : ∀ u, ‖T u‖ ≤ ‖u‖) (low : ∀ u, -(1 / 2) * ‖u‖ ^ 2 ≤ inner ℝ u (T u)) (u : H) :
    ‖u - T u‖ ^ 2 ≤ 3 * (‖u‖ ^ 2 - ‖T u‖ ^ 2) := by
  have sym := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hsa
  set a := T u with ha
  set b := T a with hb
  have hub : inner ℝ u b = inner ℝ a a := (sym u a).symm
  have hau : inner ℝ a u = inner ℝ u a := real_inner_comm _ _
  have c : inner ℝ (a + (1 / 2 : ℝ) • u) (T (a + (1 / 2 : ℝ) • u)) ≤
      inner ℝ (a + (1 / 2 : ℝ) • u) (a + (1 / 2 : ℝ) • u) := by
    rw [real_inner_self_eq_norm_sq, sq]
    exact (real_inner_le_norm _ _).trans
      (mul_le_mul_of_nonneg_left (hc _) (norm_nonneg _))
  rw [map_add, map_smul, ← ha, ← hb] at c
  have l := low (u - a)
  rw [map_sub, ← ha, ← hb, ← real_inner_self_eq_norm_sq] at l
  simp only [inner_add_left, inner_add_right, inner_sub_left, inner_sub_right,
    real_inner_smul_left, real_inner_smul_right, hub, hau] at c l
  rw [← real_inner_self_eq_norm_sq, ← real_inner_self_eq_norm_sq, ← real_inner_self_eq_norm_sq]
  simp only [inner_sub_left, inner_sub_right, hau]
  linarith

end Hilbert

/-- The squared norm of a class in `L²` is the second moment of any function in the class. -/
private theorem norm_sq_eq_integral {X : Type*} [MeasurableSpace X] {m : Measure X}
    {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (f : Lp F 2 m) (g : X → F) (h : f =ᵐ[m] g) : ‖f‖ ^ 2 = ∫ x, ‖g x‖ ^ 2 ∂m := by
  rw [← real_inner_self_eq_norm_sq, L2.inner_def]
  refine integral_congr_ae ?_
  filter_upwards [h] with x hx
  rw [hx, real_inner_self_eq_norm_sq]

set_option maxHeartbeats 1600000 in
/-- **PBPS Lemma C.6, the energy estimate (C.18), with the constants `c = 1/64` and `C = 3`.**
Let `βη ≤ 1/64`. Let `u` be in the domain of the closed gradient on `L²(π_η^Y)` with gradient
`v`, and let `d` be the gradient of `(I - U_PP) u`. Write `a y = E[v(Y₋) | Y₊ = y]` and let
`Σ_y` be the covariance of `W = (X - Y₊) / √η` given `Y₊ = y`. Then
`a_yᵀ (I - Σ_y) a_y ≥ 0` for every `y`, this function of `y` is integrable, and
`(‖v‖² - ∫ ‖a_y‖² dπ_η^Y) + ∫ a_yᵀ (I - Σ_y) a_y dπ_η^Y ≤ 3 ‖d‖ ‖v‖`. -/
theorem actual_conditional_affine_energy
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1 / 64) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let q := fun y : E => ((volume : Measure E).tilted
      (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))).map (fun x => (Real.sqrt η)⁻¹ • (x - y))
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
            u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
        ∀ (u : Lp ℝ 2 ν) (v d : Lp E 2 ν), (u, v) ∈ G.closure.graph →
          (u - T u, d) ∈ G.closure.graph →
          let a := fun y : E => ∫ x, v x ∂S y
          let D := fun y : E => ‖a y‖ ^ 2 - covarianceBilin (q y) (a y) (a y)
          (∀ y, 0 ≤ D y) ∧ Integrable D ν ∧
            (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν) + ∫ y, D y ∂ν ≤ 3 * ‖d‖ * ‖v‖ := by
  classical
  intro μ J ν S q T hT G hG u v d huv hd a D
  have hβη1 : (β : ℝ) * η ≤ 1 := hβη.trans (by norm_num)
  have hβη2 : (β : ℝ) * η ≤ 1 / 2 := hβη.trans (by norm_num)
  obtain ⟨hμ, hJ, hν, S₀, hS₀, hSd, hSc, hSf, hSs, U, -, -, -, M, -, T', hsa, hT', -⟩ :=
    CenteredDefectOperator.actual_centered_selfadjoint_defect hα hαβ hV hH hη hβη1
  obtain ⟨-, G₀, -, hClosable, -, hG₀, -⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hβη1
  let : IsProbabilityMeasure ν := hν
  let : IsMarkovKernel S₀ := hS₀
  let Λ := J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2))
  let : Λ.IsCondKernel S₀ := hSc
  have hSy (y : E) : S y = S₀ y := (hSd y).symm
  have hT'S (f : Lp ℝ 2 ν) : (T' f : E → ℝ) =ᵐ[ν] fun y => ∫ x, f x ∂S y := by
    refine (hT' f).2.2.2.1.trans (Eventually.of_forall fun y => ?_)
    change (∫ x, f x ∂S₀ y) = ∫ x, f x ∂S y
    rw [hSy y]
  have eT : T = T' := ContinuousLinearMap.ext fun f => Lp.ext ((hT f).trans (hT'S f).symm)
  subst eT
  have eG₀ : G = G₀ := LinearPMap.eq_of_eq_graph (by
    ext ⟨a, b⟩
    rw [hG, hG₀])
  subst eG₀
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
  -- the results of the appendix that the proof combines
  obtain ⟨ma, -, me, -, -, -, C16, C17⟩ :=
    ConditionalAffineApproximation.actual_conditional_affine_approximation
      hα hαβ hV hH hη hβη1 G hG u v huv
  obtain ⟨w, hw, hform⟩ :=
    MacroscopicDerivativeFormula.actual_macroscopic_derivative_formula
      hα hαβ hV hH hη hβη1 T hT G hG u v huv
  have low := (MacroscopicLowerBound.actual_macroscopic_lower_bound
    hα hαβ hV hH hη hβη1 T hT).2
  -- the gradient of `(I - U) u` is `v - w`
  have hdw : d = v - w := by
    have h1 : (u - T u, v - w) ∈ G.closure.graph := G.closure.graph.sub_mem huv hw
    exact G.closure.mem_graph_snd_inj hd h1 rfl
  subst hdw
  -- the conditional means, written with the kernel
  let a₀ : E → E := fun y => ∫ x, v x ∂S₀ y
  let m₀ : E → E := fun y => ∫ x, x ∂S₀ y
  let c₀ : E → ℝ := fun y => ∫ x, u x ∂S₀ y
  let ℓ₀ : E × E → ℝ := fun p => inner ℝ (a₀ p.1) (p.2 - m₀ p.1)
  let e₀ : E × E → ℝ := fun p => u p.2 - c₀ p.1 - ℓ₀ p
  let D₀ : E → ℝ := fun y => ‖a₀ y‖ ^ 2 - covarianceBilin (q y) (a₀ y) (a₀ y)
  have ea : a = a₀ := funext fun y => by
    change (∫ x, v x ∂S y) = ∫ x, v x ∂S₀ y
    rw [hSy y]
  have ee : (fun p : E × E => u p.2 - (∫ x, u x ∂S p.1) -
      inner ℝ (a p.1) (p.2 - ∫ x, x ∂S p.1)) = e₀ := by
    funext p
    change u p.2 - (∫ x, u x ∂S p.1) - inner ℝ (a p.1) (p.2 - ∫ x, x ∂S p.1) =
      u p.2 - (∫ x, u x ∂S₀ p.1) - inner ℝ (a₀ p.1) (p.2 - ∫ x, x ∂S₀ p.1)
    rw [hSy p.1, ea]
  have eD : D = D₀ := funext fun y => by
    change ‖a y‖ ^ 2 - covarianceBilin (q y) (a y) (a y) =
      ‖a₀ y‖ ^ 2 - covarianceBilin (q y) (a₀ y) (a₀ y)
    rw [ea]
  have ma₀ : MemLp a₀ 2 ν := by
    rw [← ea]
    exact ma
  have me₀ : MemLp e₀ 2 Λ := by
    rw [← ee]
    exact me
  have C16₀ : ∫ p, ‖v p.2 - a₀ p.1‖ ^ 2 ∂Λ = ‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν := by
    rw [← ea]
    exact C16
  have C17₀ : ∫ p, e₀ p ^ 2 ∂Λ ≤ 4 * η * (‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν) := by
    rw [← ee, ← ea]
    exact C17
  have R0 : 0 ≤ ‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν := by
    rw [← C16₀]
    exact integral_nonneg fun p => sq_nonneg _
  -- measurability
  have su : StronglyMeasurable (u : E → ℝ) := Lp.stronglyMeasurable u
  have sv : StronglyMeasurable (v : E → E) := Lp.stronglyMeasurable v
  have sa : StronglyMeasurable a₀ :=
    (sv.comp_measurable measurable_snd).integral_kernel_prod_right' (κ := S₀)
  have sm : StronglyMeasurable m₀ :=
    (measurable_snd (α := E) (β := E)).stronglyMeasurable.integral_kernel_prod_right' (κ := S₀)
  have sℓ : StronglyMeasurable ℓ₀ :=
    (sa.comp_measurable measurable_fst).inner
      (measurable_snd.stronglyMeasurable.sub (sm.comp_measurable measurable_fst))
  -- the form `I - Σ_y` at the conditional mean, (C.21)
  have hD (y : E) : 0 ≤ D₀ y ∧ D₀ y ≤ β * η * ‖a₀ y‖ ^ 2 ∧
      covarianceBilin (q y) (a₀ y) (a₀ y) = (4 * η)⁻¹ * ∫ x, ℓ₀ (y, x) ^ 2 ∂S₀ y := by
    obtain ⟨-, -, -, -, -, h6, h5⟩ := fibre_covariance hα hαβ hV hH hη hβη2 y
    rw [← hSd y] at h6
    have h5' := h5 (a₀ y)
    beta_reduce at h5'
    rw [real_inner_self_eq_norm_sq] at h5'
    refine ⟨h5'.1, h5'.2, ?_⟩
    have e1 : ∫ x, ℓ₀ (y, x) ^ 2 ∂S₀ y = 4 * η * covarianceBilin (q y) (a₀ y) (a₀ y) := by
      rw [← h6 (a₀ y) (a₀ y)]
      exact integral_congr_ae (Eventually.of_forall fun x => sq _)
    rw [e1]
    field_simp
  have ia2 : Integrable (fun y => ‖a₀ y‖ ^ 2) ν :=
    (memLp_two_iff_integrable_sq_norm sa.aestronglyMeasurable).mp ma₀
  have sD : StronglyMeasurable D₀ := by
    have h : D₀ = fun y => ‖a₀ y‖ ^ 2 - (4 * η)⁻¹ * ∫ x, ℓ₀ (y, x) ^ 2 ∂S₀ y :=
      funext fun y => by
        change ‖a₀ y‖ ^ 2 - covarianceBilin (q y) (a₀ y) (a₀ y) = _
        rw [(hD y).2.2]
    rw [h]
    exact (sa.norm.pow 2).sub
      (((sℓ.pow 2).integral_kernel_prod_right' (κ := S₀)).const_mul _)
  have iD : Integrable D₀ ν := by
    refine Integrable.mono' (ia2.const_mul ((β : ℝ) * η)) sD.aestronglyMeasurable
      (Eventually.of_forall fun y => ?_)
    rw [Real.norm_of_nonneg (hD y).1]
    exact (hD y).2.1
  -- square integrability of `u` on almost every fibre
  have hu2 : ∀ᵐ y ∂ν, MemLp (u : E → ℝ) 2 (S₀ y) := by
    have mu2 : MemLp (fun p : E × E => u p.2) 2 Λ := by
      have h : MemLp (u : E → ℝ) 2 Λ.snd := by
        rw [hSs]
        exact Lp.memLp u
      exact h.comp_of_map measurable_snd.aemeasurable
    have iu2 : Integrable (fun p : E × E => u p.2 ^ 2) (ν ⊗ₘ S₀) := by
      rw [hcomp]
      exact mu2.integrable_sq
    filter_upwards [((Measure.integrable_compProd_iff iu2.aestronglyMeasurable).mp iu2).1]
      with y hy
    exact (memLp_two_iff_integrable_sq su.aestronglyMeasurable).mpr hy
  -- (C.19)–(C.27) on almost every fibre
  have point : ∀ᵐ y ∂ν,
      ‖v y‖ ^ 2 - ‖a₀ y‖ ^ 2 + 2 * D₀ y ≤
        inner ℝ (v y + a₀ y) ((v - w : Lp E 2 ν) y) + 5 / 256 * ‖v y - a₀ y‖ ^ 2 +
          (16 * η)⁻¹ * ∫ x, e₀ (y, x) ^ 2 ∂S₀ y := by
    filter_upwards [hu2, hform, Lp.coeFn_sub v w] with y h1 h2 h3
    have key := fibre_energy hα hαβ hV hH hη hβη y (u : E → ℝ) (a₀ y) (v y)
    dsimp only at key
    rw [← hSd y] at key h2
    let Ny : E := (∫ x, u x • gradient V ((1 / 2 : ℝ) • (y + x)) ∂S₀ y) -
      (∫ x, u x ∂S₀ y) • ∫ x, gradient V ((1 / 2 : ℝ) • (y + x)) ∂S₀ y
    have hwy : w y = a₀ y - Ny := h2.2.2.2.2
    have key' : ‖v y‖ ^ 2 - ‖a₀ y‖ ^ 2 + 2 * D₀ y ≤
        inner ℝ (v y + a₀ y) (v y - a₀ y + Ny) + 5 / 256 * ‖v y - a₀ y‖ ^ 2 +
          (16 * η)⁻¹ * ∫ x, e₀ (y, x) ^ 2 ∂S₀ y := key h1
    have hd' : (v - w : Lp E 2 ν) y = v y - a₀ y + Ny := by
      rw [h3, Pi.sub_apply, hwy]
      abel
    rw [hd']
    exact key'
  -- the terms of the integrated inequality
  have iv2 : Integrable (fun y => ‖v y‖ ^ 2) ν :=
    (memLp_two_iff_integrable_sq_norm (Lp.memLp v).1).mp (Lp.memLp v)
  have nv : ‖v‖ ^ 2 = ∫ y, ‖v y‖ ^ 2 ∂ν :=
    norm_sq_eq_integral v _ (Filter.EventuallyEq.refl _ _)
  let aL : Lp E 2 ν := ma₀.toLp a₀
  have haL : aL =ᵐ[ν] a₀ := ma₀.coeFn_toLp
  have naL : ‖aL‖ ^ 2 = ∫ y, ‖a₀ y‖ ^ 2 ∂ν := norm_sq_eq_integral aL a₀ haL
  have aLle : ‖aL‖ ≤ ‖v‖ := by
    have h : ‖aL‖ ^ 2 ≤ ‖v‖ ^ 2 := by
      rw [naL]
      linarith
    exact (sq_le_sq₀ (norm_nonneg _) (norm_nonneg _)).mp h
  have ipair : Integrable (fun y => inner ℝ (v y + a₀ y) ((v - w : Lp E 2 ν) y)) ν := by
    refine (L2.integrable_inner (𝕜 := ℝ) (v + aL) (v - w)).congr ?_
    filter_upwards [Lp.coeFn_add v aL, haL] with y h1 h2
    rw [h1, Pi.add_apply, h2]
  have epair : ∫ y, inner ℝ (v y + a₀ y) ((v - w : Lp E 2 ν) y) ∂ν =
      inner ℝ (v + aL) (v - w) := by
    rw [L2.inner_def]
    refine integral_congr_ae ?_
    filter_upwards [Lp.coeFn_add v aL, haL] with y h1 h2
    rw [h1, Pi.add_apply, h2]
  have bpair : inner ℝ (v + aL) (v - w) ≤ 2 * ‖v‖ * ‖v - w‖ := by
    calc inner ℝ (v + aL) (v - w) ≤ ‖v + aL‖ * ‖v - w‖ := real_inner_le_norm _ _
      _ ≤ (‖v‖ + ‖aL‖) * ‖v - w‖ :=
          mul_le_mul_of_nonneg_right (norm_add_le _ _) (norm_nonneg _)
      _ ≤ (‖v‖ + ‖v‖) * ‖v - w‖ :=
          mul_le_mul_of_nonneg_right (by linarith) (norm_nonneg _)
      _ = 2 * ‖v‖ * ‖v - w‖ := by ring
  have mdiff : MemLp (fun y => v y - a₀ y) 2 ν := (Lp.memLp v).sub ma₀
  have idiff : Integrable (fun y => ‖v y - a₀ y‖ ^ 2) ν :=
    (memLp_two_iff_integrable_sq_norm mdiff.1).mp mdiff
  have ie : Integrable (fun p => e₀ p ^ 2) (ν ⊗ₘ S₀) := by
    rw [hcomp]
    exact me₀.integrable_sq
  have iE : Integrable (fun y => ∫ x, e₀ (y, x) ^ 2 ∂S₀ y) ν := by
    refine ((Measure.integrable_compProd_iff ie.aestronglyMeasurable).mp ie).2.congr
      (Eventually.of_forall fun y => integral_congr_ae (Eventually.of_forall fun x => ?_))
    exact Real.norm_of_nonneg (sq_nonneg _)
  -- (C.17), integrated over the fibres
  have bE : ∫ y, ∫ x, e₀ (y, x) ^ 2 ∂S₀ y ∂ν ≤
      4 * η * (‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν) := by
    rw [← Measure.integral_compProd ie, hcomp]
    exact C17₀
  -- (C.22): the inequality `(I - U)² ≤ 3 (I - U²)` in each coordinate of `v`
  have C22 : ∫ y, ‖v y - a₀ y‖ ^ 2 ∂ν ≤ 3 * (‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν) := by
    have hv1 : ∀ᵐ y ∂ν, Integrable (v : E → E) (S₀ y) := by
      filter_upwards [hform] with y hy
      rw [← hSd y] at hy
      exact hy.1
    let bs := stdOrthonormalBasis ℝ E
    have sqn (x : ℝ) : ‖x‖ ^ 2 = x ^ 2 := by rw [Real.norm_eq_abs, sq_abs]
    have coord (i : Fin (Module.finrank ℝ E)) :
        ∫ y, inner ℝ (bs i) (v y - a₀ y) ^ 2 ∂ν ≤
          3 * ((∫ y, inner ℝ (bs i) (v y) ^ 2 ∂ν) - ∫ y, inner ℝ (bs i) (a₀ y) ^ 2 ∂ν) := by
      have mi : MemLp (fun y => inner ℝ (bs i) (v y)) 2 ν := (Lp.memLp v).const_inner (bs i)
      let ui : Lp ℝ 2 ν := mi.toLp _
      have hui : ui =ᵐ[ν] fun y => inner ℝ (bs i) (v y) := mi.coeFn_toLp
      have e1 : (T ui : E → ℝ) =ᵐ[ν] fun y => inner ℝ (bs i) (a₀ y) := by
        filter_upwards [(hT' ui).2.2.2.1, fibre_ae hui, hv1] with y h1 h2 h3
        rw [h1, integral_congr_ae h2]
        exact integral_inner h3 (bs i)
      have e2 : (ui - T ui : Lp ℝ 2 ν) =ᵐ[ν] fun y => inner ℝ (bs i) (v y - a₀ y) := by
        filter_upwards [Lp.coeFn_sub ui (T ui), hui, e1] with y h1 h2 h3
        rw [h1, Pi.sub_apply, h2, h3, inner_sub_right]
      have h := norm_sub_sq_le_three T hsa (fun f => (hT' f).2.2.1) low ui
      rw [norm_sq_eq_integral _ _ e2, norm_sq_eq_integral _ _ hui,
        norm_sq_eq_integral _ _ e1] at h
      simp only [sqn] at h
      exact h
    have isq (f : E → E) (hf : MemLp f 2 ν) (i : Fin (Module.finrank ℝ E)) :
        Integrable (fun y => inner ℝ (bs i) (f y) ^ 2) ν :=
      (hf.const_inner (bs i)).integrable_sq
    have esum (f : E → E) (hf : MemLp f 2 ν) :
        ∫ y, ‖f y‖ ^ 2 ∂ν = ∑ i, ∫ y, inner ℝ (bs i) (f y) ^ 2 ∂ν := by
      rw [← integral_finsetSum _ fun i _ => isq f hf i]
      exact integral_congr_ae (Eventually.of_forall fun y => (bs.sum_sq_inner_right (f y)).symm)
    rw [esum _ mdiff, nv, esum _ (Lp.memLp v), esum _ ma₀, ← Finset.sum_sub_distrib,
      Finset.mul_sum]
    exact Finset.sum_le_sum fun i _ => coord i
  -- integrate the inequality on the fibres
  have i12 : Integrable (fun y => ‖v y‖ ^ 2 - ‖a₀ y‖ ^ 2) ν := iv2.sub ia2
  have i1 : Integrable (fun y => ‖v y‖ ^ 2 - ‖a₀ y‖ ^ 2 + 2 * D₀ y) ν :=
    i12.add (iD.const_mul 2)
  have i21 : Integrable (fun y => inner ℝ (v y + a₀ y) ((v - w : Lp E 2 ν) y) +
      5 / 256 * ‖v y - a₀ y‖ ^ 2) ν := ipair.add (idiff.const_mul _)
  have i2 : Integrable (fun y => inner ℝ (v y + a₀ y) ((v - w : Lp E 2 ν) y) +
      5 / 256 * ‖v y - a₀ y‖ ^ 2 + (16 * η)⁻¹ * ∫ x, e₀ (y, x) ^ 2 ∂S₀ y) ν :=
    i21.add (iE.const_mul _)
  have mono := integral_mono_ae i1 i2 point
  rw [integral_add i12 (iD.const_mul 2), integral_sub iv2 ia2, integral_const_mul, ← nv,
    integral_add i21 (iE.const_mul _), integral_add ipair (idiff.const_mul _),
    integral_const_mul, integral_const_mul, epair] at mono
  have D0 : 0 ≤ ∫ y, D₀ y ∂ν := integral_nonneg fun y => (hD y).1
  have bE' : (16 * η)⁻¹ * ∫ y, ∫ x, e₀ (y, x) ^ 2 ∂S₀ y ∂ν ≤
      (‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν) / 4 := by
    have h := mul_le_mul_of_nonneg_left bE (by positivity : (0 : ℝ) ≤ (16 * η)⁻¹)
    have e : (16 * η)⁻¹ * (4 * η * (‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν)) =
        (‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν) / 4 := by
      field_simp
      ring
    rw [e] at h
    exact h
  rw [eD, ea]
  refine ⟨fun y => (hD y).1, iD, ?_⟩
  linarith

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineEnergy
