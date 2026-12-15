import AutoSamplingTheory.TechnicalLemmas.Probability.StrongLogConcaveNormTail
import AutoSamplingTheory.TechnicalLemmas.Analysis.QuadraticRegularization
import AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexMinimizer
import AutoSamplingTheory.TechnicalLemmas.Analysis.Calculus.Gradient
import Mathlib.Probability.Distributions.Gaussian.Multivariate

/-!
# The tail of the bounce rate at equilibrium

Lemma A.3 of arXiv:2609.06905v1. The position and the reference point are independent draws from
the conditional law `π_η^{X | Y = y}`, and the momentum is an independent standard Gaussian vector.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.EventRateTail

open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal RealInnerProductSpace
open AutoSamplingTheory.TechnicalLemmas
noncomputable section

section
variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The exponential moment of a linear function of a standard Gaussian vector. -/
private theorem gaussian_exp_inner (v : E) :
    ∫⁻ p, ENNReal.ofReal (Real.exp (inner ℝ p v)) ∂stdGaussian E =
      ENNReal.ofReal (Real.exp (‖v‖ ^ 2 / 2)) := by
  let L : StrongDual ℝ E := innerSL ℝ v
  have hL (p : E) : L p = inner ℝ p v := by
    dsimp only [L]; rw [innerSL_apply_apply]; exact real_inner_comm _ _
  have hlaw : (stdGaussian E).map L = gaussianReal 0 (‖v‖₊ ^ 2) := by
    rw [IsGaussian.map_eq_gaussianReal, integral_strongDual_stdGaussian, variance_dual_stdGaussian]
    congr 1
    ext
    rw [Real.coe_toNNReal _ (sq_nonneg _)]
    simp [L, innerSL_apply_norm]
  have hmgf := mgf_gaussianReal hlaw 1
  have hint : Integrable (fun p => Real.exp (1 * L p)) (stdGaussian E) := by
    rw [← mgf_pos_iff, hmgf]
    exact Real.exp_pos _
  simp only [mgf, one_mul, hL] at hmgf hint
  rw [← ofReal_integral_eq_lintegral_ofReal hint (Filter.Eventually.of_forall fun _ =>
    (Real.exp_pos _).le), hmgf]
  simp

/-- `(1 - z)^{-1/2} ≤ e^z` for `0 ≤ z ≤ 1/2`. -/
private theorem inv_sqrt_le_exp {z : ℝ} (hz : 0 ≤ z) (hz' : z ≤ 1 / 2) :
    (Real.sqrt (1 - z))⁻¹ ≤ Real.exp z := by
  have h₁ : 0 < 1 - z := by linarith
  have h₂ : 1 ≤ (1 - z) * Real.exp z ^ 2 := by
    rw [← Real.exp_nat_mul]
    have h := Real.add_one_le_exp ((2 : ℕ) * z)
    push_cast at h ⊢
    nlinarith
  rw [← Real.sqrt_inv, Real.sqrt_le_left (Real.exp_pos _).le, inv_le_iff_one_le_mul₀ h₁, mul_comm]
  exact h₂

/-- A scale at which Chernoff's exponent is at most `-u`. -/
private theorem tail_scale {d u : ℝ} (hu : 0 ≤ u) :
    ∃ τ : ℝ, 0 ≤ τ ∧ τ ≤ 1 / 2 ∧ 4 * τ ^ 2 * d - 4 * τ * (Real.sqrt (d * u) + u) ≤ -u := by
  rcases le_or_gt d u with h | h
  · refine ⟨1 / 2, by norm_num, le_rfl, ?_⟩
    nlinarith [Real.sqrt_nonneg (d * u)]
  · have hd' : 0 < d := hu.trans_lt h
    have hs : 0 ≤ Real.sqrt (u / d) := Real.sqrt_nonneg _
    have h₁ : Real.sqrt (u / d) ^ 2 * d = u := by
      rw [Real.sq_sqrt (by positivity), div_mul_cancel₀ _ hd'.ne']
    have h₂ : Real.sqrt (u / d) * Real.sqrt (d * u) = u := by
      rw [← Real.sqrt_mul (by positivity), show u / d * (d * u) = u ^ 2 by field_simp,
        Real.sqrt_sq hu]
    have h₃ : Real.sqrt (u / d) ≤ 1 := Real.sqrt_le_one.mpr ((div_le_one hd').mpr h.le)
    refine ⟨1 / 2 * Real.sqrt (u / d), by positivity, by linarith, ?_⟩
    nlinarith [mul_nonneg hs hu]

/-- A scale at which the exponential bound for the excess decays like `exp (-l)`. -/
private theorem excess_scale {d l : ℝ} (hd : 1 ≤ d) (hl : 0 ≤ l) :
    ∃ τ : ℝ, 0 < τ ∧ τ ≤ 1 / 2 ∧
      τ⁻¹ * Real.exp (4 * τ ^ 2 * d - 4 * τ * (Real.sqrt (d * l) + l) - 1) ≤
        2 * Real.sqrt d * Real.exp (-l) := by
  have hd' : 0 < d := one_pos.trans_le hd
  have hsd : 1 ≤ Real.sqrt d := Real.one_le_sqrt.mpr hd
  have key {τ : ℝ} (hτ : 0 < τ) (h₁ : τ⁻¹ ≤ 2 * Real.sqrt d)
      (h₂ : 4 * τ ^ 2 * d - 4 * τ * (Real.sqrt (d * l) + l) - 1 ≤ -l) :
      τ⁻¹ * Real.exp (4 * τ ^ 2 * d - 4 * τ * (Real.sqrt (d * l) + l) - 1) ≤
        2 * Real.sqrt d * Real.exp (-l) := by gcongr
  rcases le_or_gt d l with h | h
  · refine ⟨1 / 2, by norm_num, le_rfl, key (by norm_num) (by norm_num; linarith) ?_⟩
    nlinarith [Real.sqrt_nonneg (d * l)]
  · rcases le_or_gt 1 l with h1 | h1
    · have hl' : 0 < l := one_pos.trans_le h1
      have hs : 0 < Real.sqrt (l / d) := Real.sqrt_pos.mpr (by positivity)
      have h₁ : Real.sqrt (l / d) ^ 2 * d = l := by
        rw [Real.sq_sqrt (by positivity), div_mul_cancel₀ _ hd'.ne']
      have h₂ : Real.sqrt (l / d) * Real.sqrt (d * l) = l := by
        rw [← Real.sqrt_mul (by positivity), show l / d * (d * l) = l ^ 2 by field_simp,
          Real.sqrt_sq hl]
      have h₃ : Real.sqrt (l / d) ≤ 1 := Real.sqrt_le_one.mpr ((div_le_one hd').mpr h.le)
      have h₄ : 1 ≤ Real.sqrt (l / d) * Real.sqrt d := by
        rw [← Real.sqrt_mul (by positivity), div_mul_cancel₀ _ hd'.ne']
        exact Real.one_le_sqrt.mpr h1
      refine ⟨1 / 2 * Real.sqrt (l / d), by positivity, by linarith, key (by positivity) ?_ ?_⟩
      · rw [inv_le_iff_one_le_mul₀ (by positivity)]
        nlinarith
      · nlinarith [mul_nonneg hs.le hl]
    · have h₁ : (Real.sqrt d)⁻¹ ^ 2 * d = 1 := by
        rw [inv_pow, Real.sq_sqrt hd'.le, inv_mul_cancel₀ hd'.ne']
      have h₂ : (Real.sqrt d)⁻¹ * Real.sqrt (d * l) = Real.sqrt l := by
        rw [Real.sqrt_mul hd'.le, inv_mul_cancel_left₀ (by positivity)]
      have h₃ : l ≤ Real.sqrt l := Real.le_sqrt_of_sq_le (by nlinarith)
      have h₄ : (Real.sqrt d)⁻¹ ≤ 1 := inv_le_one_of_one_le₀ hsd
      have h₅ : 0 < (Real.sqrt d)⁻¹ := by positivity
      refine ⟨1 / 2 * (Real.sqrt d)⁻¹, by positivity, by linarith, key (by positivity) ?_ ?_⟩
      · rw [mul_inv, inv_inv]; norm_num
      · nlinarith [mul_nonneg h₅.le hl]

/-- The exponential moment of the signed rate, at the scale `τ / (β η)`. -/
private theorem rate_mgf {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (y : E) {τ : ℝ} (hτ : 0 ≤ τ) (hτ' : τ ≤ 1 / 2) :
    let q : Measure E := (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    IsProbabilityMeasure q ∧
    ∫⁻ w : (E × E) × E, ENNReal.ofReal (Real.exp (τ / (β * η) *
        (Real.sqrt η * inner ℝ w.1.2 (gradient V w.1.1 - gradient V w.2))))
      ∂(q.prod (stdGaussian E)).prod q ≤ ENNReal.ofReal (Real.exp (4 * τ ^ 2 * finrank ℝ E)) := by
  intro q
  have hβ : 0 < (β : ℝ) := hα.trans_le (by exact_mod_cast hαβ)
  let r : ℝ≥0 := ⟨η⁻¹, (inv_pos.mpr hη).le⟩
  let W : E → ℝ := fun x => V x + (r : ℝ) / 2 * ‖x - y‖ ^ 2
  obtain ⟨hsc, -⟩ := Analysis.QuadraticRegularization.strongConvexOn_and_lipschitzWith_gradient_add_quadratic
    (r := r) hV hH y
  have hL : LipschitzWith β (gradient V) := by
    have h := (Analysis.QuadraticRegularization.strongConvexOn_and_lipschitzWith_gradient_add_quadratic
      (r := 0) hV hH y).2
    simpa using h
  have hW : Differentiable ℝ W := (hV.differentiable (by norm_num)).add
    (((differentiable_id.sub_const y).norm_sq ℝ).const_mul _)
  have hq : q = (volume : Measure E).tilted (fun x => -W x) := by
    dsimp only [q, W, r]
    congr 1
    funext x
    change _ = -(V x + η⁻¹ / 2 * ‖x - y‖ ^ 2)
    field_simp
    ring
  have hm : 0 < ((α + r : ℝ≥0) : ℝ) := by
    push_cast; exact add_pos_of_pos_of_nonneg hα r.coe_nonneg
  obtain ⟨p, -, hp⟩ := Analysis.StrongConvexMinimizer.exists_isMinOn_and_gradient_eq_zero hm hW hsc
  have hprob : IsProbabilityMeasure q := by
    rw [hq]
    exact isProbabilityMeasure_tilted
      (Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn hm hW hsc)
  refine ⟨hprob, ?_⟩
  have hrη : (r : ℝ) = η⁻¹ := rfl
  let A : E → ℝ≥0∞ := fun x => ENNReal.ofReal (Real.exp (2 * τ ^ 2 / η / 2 * ‖x - p‖ ^ 2))
  have hA : Measurable A := by fun_prop
  have hAint : ∫⁻ x, A x ∂q ≤ ENNReal.ofReal (Real.exp (2 * τ ^ 2 * finrank ℝ E)) := by
    have hratio : 2 * τ ^ 2 / η / ((α + r : ℝ≥0) : ℝ) ≤ 2 * τ ^ 2 := by
      rw [div_div, NNReal.coe_add, hrη, mul_add, mul_inv_cancel₀ hη.ne']
      exact div_le_self (by positivity) (by linarith [mul_pos hη hα])
    have hτ2 : 2 * τ ^ 2 ≤ 1 / 2 := by nlinarith
    have hs : 2 * τ ^ 2 / η < ((α + r : ℝ≥0) : ℝ) := by
      rw [NNReal.coe_add, hrη, ← one_div]
      have : 2 * τ ^ 2 / η ≤ 1 / η := by gcongr; linarith
      linarith
    have h := (Probability.StrongLogConcaveNormTail.distance_to_critical_point hm hW hsc hp).2.1
      (2 * τ ^ 2 / η) (by positivity) hs
    rw [hq]
    refine h.trans (ENNReal.ofReal_le_ofReal ?_)
    calc _ ≤ Real.exp (2 * τ ^ 2) ^ finrank ℝ E := by
          gcongr
          exact (inv_sqrt_le_exp (by positivity) (hratio.trans hτ2)).trans (Real.exp_le_exp.mpr hratio)
      _ = _ := by rw [← Real.exp_nat_mul, mul_comm]
  have hg : Measurable (gradient V) := hL.continuous.measurable
  have hmeas : Measurable fun w : (E × E) × E => ENNReal.ofReal (Real.exp (τ / (β * η) *
      (Real.sqrt η * inner ℝ w.1.2 (gradient V w.1.1 - gradient V w.2)))) := by fun_prop
  have hinner (x x' : E) : ∫⁻ z, ENNReal.ofReal (Real.exp (τ / (β * η) *
      (Real.sqrt η * inner ℝ z (gradient V x - gradient V x')))) ∂stdGaussian E ≤ A x * A x' := by
    have hc : (fun z : E => ENNReal.ofReal (Real.exp (τ / (β * η) *
        (Real.sqrt η * inner ℝ z (gradient V x - gradient V x'))))) = fun z =>
        ENNReal.ofReal (Real.exp (inner ℝ z
          ((τ / (β * η) * Real.sqrt η) • (gradient V x - gradient V x')))) := by
      funext z; rw [inner_smul_right, mul_assoc]
    rw [hc, gaussian_exp_inner, ← ENNReal.ofReal_mul (Real.exp_pos _).le, ← Real.exp_add]
    refine ENNReal.ofReal_le_ofReal (Real.exp_le_exp.mpr ?_)
    have h₁ : ‖gradient V x - gradient V x'‖ ≤ β * ‖x - x'‖ := by
      simpa only [dist_eq_norm] using hL.dist_le_mul x x'
    have h₂ : ‖x - x'‖ ^ 2 ≤ 2 * (‖x - p‖ ^ 2 + ‖x' - p‖ ^ 2) := by
      have h := norm_sub_le (x - p) (x' - p)
      rw [sub_sub_sub_cancel_right] at h
      nlinarith [sq_nonneg (‖x - p‖ - ‖x' - p‖), norm_nonneg (x - x'), norm_nonneg (x - p),
        norm_nonneg (x' - p)]
    have h₃ : ‖gradient V x - gradient V x'‖ ^ 2 ≤ β ^ 2 * (2 * (‖x - p‖ ^ 2 + ‖x' - p‖ ^ 2)) := by
      calc _ ≤ (β * ‖x - x'‖) ^ 2 := by gcongr
        _ = β ^ 2 * ‖x - x'‖ ^ 2 := by ring
        _ ≤ _ := by gcongr
    rw [norm_smul, mul_pow, Real.norm_of_nonneg (by positivity), mul_pow, Real.sq_sqrt hη.le]
    calc (τ / (β * η)) ^ 2 * η * ‖gradient V x - gradient V x'‖ ^ 2 / 2
        ≤ (τ / (β * η)) ^ 2 * η * (β ^ 2 * (2 * (‖x - p‖ ^ 2 + ‖x' - p‖ ^ 2))) / 2 := by gcongr
      _ = _ := by field_simp
  rw [lintegral_prod_symm' _ hmeas]
  calc _ = ∫⁻ x', ∫⁻ x, ∫⁻ z, ENNReal.ofReal (Real.exp (τ / (β * η) *
        (Real.sqrt η * inner ℝ z (gradient V x - gradient V x')))) ∂stdGaussian E ∂q ∂q := by
        refine lintegral_congr fun x' => ?_
        exact lintegral_prod _ (hmeas.comp (measurable_id.prodMk measurable_const)).aemeasurable
    _ ≤ ∫⁻ x', ∫⁻ x, A x * A x' ∂q ∂q := by gcongr with x' x; exact hinner x x'
    _ = (∫⁻ x, A x ∂q) * ∫⁻ x', A x' ∂q := by
        simp_rw [lintegral_mul_const _ hA]
        rw [lintegral_const_mul _ hA]
    _ ≤ ENNReal.ofReal (Real.exp (2 * τ ^ 2 * finrank ℝ E)) *
        ENNReal.ofReal (Real.exp (2 * τ ^ 2 * finrank ℝ E)) := by gcongr
    _ = _ := by
        rw [← ENNReal.ofReal_mul (Real.exp_pos _).le, ← Real.exp_add]
        congr 2
        ring

end

/-- Lemma A.3. The constant `C` of the threshold is `4`; the two bounds hold with the factors
`1` and `2` and with `c = 1`. -/
theorem event_rate_tail
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (y : E) :
    let q : Measure E := (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let Q : Measure ((E × E) × E) := (q.prod (stdGaussian E)).prod q
    let rate : (E × E) × E → ℝ := fun w =>
      Real.sqrt η * max 0 (inner ℝ w.1.2 (gradient V w.1.1 - gradient V w.2))
    let cap : ℝ → ℝ := fun u => 4 * β * η * (Real.sqrt (finrank ℝ E * u) + u)
    IsProbabilityMeasure q ∧
      (∀ u : ℝ, 0 ≤ u → Q.real {w | cap u < rate w} ≤ Real.exp (-u)) ∧
      ∀ l : ℝ, 0 ≤ l → ∫⁻ w, ENNReal.ofReal (rate w - cap l) ∂Q ≤
        ENNReal.ofReal (2 * β * η * Real.sqrt (finrank ℝ E) * Real.exp (-l)) := by
  intro q Q rate cap
  have hβ : 0 < (β : ℝ) := hα.trans_le (by exact_mod_cast hαβ)
  have hβη : 0 < (β : ℝ) * η := mul_pos hβ hη
  obtain ⟨hq, -⟩ := rate_mgf hα hαβ hV hH hη y (le_refl 0) (by norm_num)
  change IsProbabilityMeasure q at hq
  have hs : 0 ≤ Real.sqrt η := Real.sqrt_nonneg _
  let g : (E × E) × E → ℝ := fun w =>
    Real.sqrt η * inner ℝ w.1.2 (gradient V w.1.1 - gradient V w.2)
  have hgrad : Continuous (gradient V) :=
    Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one (hV.of_le (by norm_num))
  have hg : Measurable g := by have := hgrad.measurable; fun_prop
  have hrate (w) : rate w = max 0 (g w) := by
    dsimp only [rate, g]; rw [mul_max_of_nonneg _ _ hs, mul_zero]
  have hcap {u : ℝ} (hu : 0 ≤ u) : 0 ≤ cap u := by positivity
  have hmgf {τ : ℝ} (hτ : 0 ≤ τ) (hτ' : τ ≤ 1 / 2) :
      ∫⁻ w, ENNReal.ofReal (Real.exp (τ / (β * η) * g w)) ∂Q ≤
        ENNReal.ofReal (Real.exp (4 * τ ^ 2 * finrank ℝ E)) :=
    (rate_mgf hα hαβ hV hH hη y hτ hτ').2
  have hscale (τ u : ℝ) : τ / (β * η) * cap u =
      4 * τ * (Real.sqrt (finrank ℝ E * u) + u) := by dsimp only [cap]; field_simp
  refine ⟨hq, fun u hu => ?_, fun l hl => ?_⟩
  · obtain ⟨τ, hτ, hτ', hexp⟩ := tail_scale (d := finrank ℝ E) hu
    have hc : 0 ≤ τ / (β * η) := by positivity
    have hsub : {w | cap u < rate w} ⊆ {w | ENNReal.ofReal (Real.exp (τ / (β * η) * cap u)) ≤
        ENNReal.ofReal (Real.exp (τ / (β * η) * g w))} := by
      intro w hw
      rw [Set.mem_ofPred_eq, hrate, lt_max_iff] at hw
      have hw' := hw.resolve_left (not_lt.mpr (hcap hu))
      exact ENNReal.ofReal_le_ofReal (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left hw'.le hc))
    have h := (mul_le_mul_right (measure_mono hsub) _).trans
      ((mul_meas_ge_le_lintegral (μ := Q) (by fun_prop) _).trans (hmgf hτ hτ'))
    have h' := ENNReal.toReal_mono ENNReal.ofReal_ne_top h
    rw [ENNReal.toReal_mul, ENNReal.toReal_ofReal (Real.exp_pos _).le,
      ENNReal.toReal_ofReal (Real.exp_pos _).le, hscale] at h'
    change Real.exp _ * Q.real _ ≤ _ at h'
    rw [← le_div_iff₀' (Real.exp_pos _), ← Real.exp_sub] at h'
    exact h'.trans (Real.exp_le_exp.mpr hexp)
  · rcases Nat.eq_zero_or_pos (finrank ℝ E) with hd | hd
    · have := finrank_zero_iff.mp hd
      have h0 (w) : ENNReal.ofReal (rate w - cap l) = 0 := by
        rw [ENNReal.ofReal_eq_zero, hrate]
        have : g w = 0 := by
          dsimp only [g]; rw [Subsingleton.elim w.1.2 0, inner_zero_left, mul_zero]
        rw [this, max_self]
        linarith [hcap hl]
      simp only [h0, lintegral_zero]
      exact zero_le
    · obtain ⟨τ, hτ, hτ', hexp⟩ := excess_scale (d := finrank ℝ E) (by exact_mod_cast hd) hl
      have hc : 0 < τ / (β * η) := by positivity
      have hpoint (w) : ENNReal.ofReal (rate w - cap l) ≤
          ENNReal.ofReal (β * η / τ * Real.exp (-(τ / (β * η) * cap l) - 1)) *
            ENNReal.ofReal (Real.exp (τ / (β * η) * g w)) := by
        rw [← ENNReal.ofReal_mul (by positivity), mul_assoc, ← Real.exp_add, hrate]
        rcases le_total (g w) 0 with h | h
        · rw [max_eq_left h]
          refine (ENNReal.ofReal_eq_zero.mpr ?_).trans_le zero_le
          linarith [hcap hl]
        · rw [max_eq_right h]
          refine ENNReal.ofReal_le_ofReal ?_
          have h₁ := Real.add_one_le_exp (τ / (β * η) * (g w - cap l) - 1)
          rw [sub_add_cancel] at h₁
          calc g w - cap l = β * η / τ * (τ / (β * η) * (g w - cap l)) := by field_simp
            _ ≤ β * η / τ * Real.exp (τ / (β * η) * (g w - cap l) - 1) := by gcongr
            _ = _ := by congr 2; ring
      calc ∫⁻ w, ENNReal.ofReal (rate w - cap l) ∂Q
          ≤ ∫⁻ w, ENNReal.ofReal (β * η / τ * Real.exp (-(τ / (β * η) * cap l) - 1)) *
              ENNReal.ofReal (Real.exp (τ / (β * η) * g w)) ∂Q := lintegral_mono hpoint
        _ ≤ ENNReal.ofReal (β * η / τ * Real.exp (-(τ / (β * η) * cap l) - 1)) *
              ENNReal.ofReal (Real.exp (4 * τ ^ 2 * finrank ℝ E)) := by
            rw [lintegral_const_mul _ (by fun_prop)]
            gcongr
            exact hmgf hτ.le hτ'
        _ ≤ _ := by
            rw [← ENNReal.ofReal_mul (by positivity), mul_assoc, ← Real.exp_add, hscale]
            refine ENNReal.ofReal_le_ofReal ?_
            calc _ = β * η * (τ⁻¹ * Real.exp (4 * τ ^ 2 * finrank ℝ E -
                  4 * τ * (Real.sqrt (finrank ℝ E * l) + l) - 1)) := by
                  rw [div_eq_mul_inv, mul_assoc]; congr 3; ring
              _ ≤ β * η * (2 * Real.sqrt (finrank ℝ E) * Real.exp (-l)) := by gcongr
              _ = _ := by ring

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.EventRateTail
