import AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexFirstOrder
import AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexGibbsIntegrability
import Mathlib.MeasureTheory.Measure.Haar.NormedSpace
import Mathlib.MeasureTheory.Measure.Tilted

/-!
# Distance to the mode under a strongly log-concave law

Let `μ ∝ exp (-W)` with `W` differentiable and `m`-strongly convex on a `d`-dimensional real inner
product space, and let `p` be its critical point. The exponential moments of `‖X - p‖²` are at
most those of a centred Gaussian vector with covariance `m⁻¹ I`. The proof dilates space around
`p`; it needs no integration by parts. Chernoff's inequality then bounds the tail of `‖X - p‖`.

arXiv:2609.06905v1 uses two such tails in (4.16). For the distance to the minimizer it combines a
second-moment bound with the concentration inequality (D.7), and for a Gaussian vector it uses the
Gaussian norm tail. Here one argument gives both.
-/

namespace AutoSamplingTheory.TechnicalLemmas.Probability.StrongLogConcaveNormTail

open MeasureTheory Module
open scoped ENNReal RealInnerProductSpace
noncomputable section

section
variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

omit [MeasurableSpace E] [BorelSpace E] in
/-- Moving away from the critical point by the factor `r ≥ 1` raises an `m`-strongly convex
potential at least as much as the quadratic `m ‖z‖² / 2`. -/
private theorem potential_dilation {W : E → ℝ} {m r : ℝ} {p : E} (hW : Differentiable ℝ W)
    (hsc : StrongConvexOn Set.univ m W) (hp : gradient W p = 0) (hr : 1 ≤ r) (z : E) :
    W (p + z) + m / 2 * (r ^ 2 - 1) * ‖z‖ ^ 2 ≤ W (p + r • z) := by
  have hg := fun (x : E) (_ : x ∈ Set.univ) => (hW x).hasGradientAt
  have h₁ := Analysis.StrongConvexFirstOrder.firstOrder_lower_bound_of_strongConvexOn hsc hg
    (x := p + z) (y := p + r • z) (Set.mem_univ _) (Set.mem_univ _)
  have h₂ := Analysis.StrongConvexFirstOrder.gradient_inner_lower_bound_of_strongConvexOn hsc hg
    (x := p) (y := p + z) (Set.mem_univ _) (Set.mem_univ _)
  have hd : p + r • z - (p + z) = (r - 1) • z := by rw [sub_smul, one_smul]; abel
  rw [hd, inner_smul_right, norm_smul, Real.norm_of_nonneg (by linarith), mul_pow] at h₁
  rw [hp, sub_zero, add_sub_cancel_left] at h₂
  have h₃ := mul_le_mul_of_nonneg_left h₂ (by linarith : 0 ≤ r - 1)
  nlinarith [h₁, h₃]

/-- Exponential moments of the squared distance to the critical point: at most those of a centred
Gaussian vector with covariance `m⁻¹ I`. -/
private theorem exp_sq_dist_le {W : E → ℝ} {m s : ℝ} {p : E} (hW : Differentiable ℝ W)
    (hsc : StrongConvexOn Set.univ m W) (hp : gradient W p = 0) (hs : 0 ≤ s) (hsm : s < m) :
    ∫⁻ x, ENNReal.ofReal (Real.exp (s / 2 * ‖x - p‖ ^ 2))
        ∂(volume : Measure E).tilted (fun x => -W x) ≤
      ENNReal.ofReal ((Real.sqrt (1 - s / m))⁻¹ ^ finrank ℝ E) := by
  have hm : 0 < m := hs.trans_lt hsm
  have hs' : 0 < 1 - s / m := by rw [sub_pos, div_lt_one hm]; exact hsm
  let r := (Real.sqrt (1 - s / m))⁻¹
  have hr₀ : 0 < r := inv_pos.mpr (Real.sqrt_pos.mpr hs')
  have hr : 1 ≤ r := one_le_inv_iff₀.mpr ⟨Real.sqrt_pos.mpr hs',
    Real.sqrt_le_one.mpr (by linarith [div_nonneg hs hm.le])⟩
  have hrs : s * r ^ 2 = m * (r ^ 2 - 1) := by
    have h : r ^ 2 * (1 - s / m) = 1 := by
      rw [inv_pow, Real.sq_sqrt hs'.le, inv_mul_cancel₀ hs'.ne']
    field_simp at h
    linarith
  let w : E → ℝ := fun x => -W x
  have hw : Measurable w := hW.continuous.measurable.neg
  have : IsProbabilityMeasure ((volume : Measure E).tilted w) := isProbabilityMeasure_tilted
    (Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn hm hW hsc)
  let C := ∫ x, Real.exp (w x)
  let F : E → ℝ≥0∞ := fun x =>
    ENNReal.ofReal (Real.exp (w x) / C) * ENNReal.ofReal (Real.exp (s / 2 * ‖x - p‖ ^ 2))
  let G : E → ℝ≥0∞ := fun x => ENNReal.ofReal (Real.exp (w x) / C)
  have hF : Measurable F := by fun_prop
  have hC : 0 ≤ C := integral_nonneg fun _ => (Real.exp_pos _).le
  have hG : ∫⁻ x, G x = 1 := by
    have h := measure_univ (μ := (volume : Measure E).tilted w)
    rwa [tilted_apply' _ _ MeasurableSet.univ, setLIntegral_univ] at h
  have hpoint (z : E) : F (p + r • z) ≤ G (p + z) := by
    dsimp only [F, G]
    rw [← ENNReal.ofReal_mul (by positivity), div_mul_eq_mul_div, ← Real.exp_add]
    refine ENNReal.ofReal_le_ofReal (div_le_div_of_nonneg_right (Real.exp_le_exp.mpr ?_) hC)
    have h := potential_dilation hW hsc hp hr z
    rw [add_sub_cancel_left, norm_smul, Real.norm_of_nonneg hr₀.le, mul_pow]
    dsimp only [w]
    nlinarith [congrArg (fun a => a / 2 * ‖z‖ ^ 2) hrs]
  have hscale : ∫⁻ z, F (p + z) = ENNReal.ofReal (r ^ finrank ℝ E) * ∫⁻ z, F (p + r • z) := by
    have h := lintegral_map (μ := (volume : Measure E)) (f := fun z => F (p + z))
      (hF.comp (measurable_const_add p)) (measurable_const_smul r)
    rw [Measure.map_addHaar_smul volume hr₀.ne', lintegral_smul_measure, smul_eq_mul,
      abs_of_nonneg (by positivity)] at h
    rw [← h, ← mul_assoc, ← ENNReal.ofReal_mul (by positivity), mul_inv_cancel₀ (by positivity),
      ENNReal.ofReal_one, one_mul]
  calc ∫⁻ x, ENNReal.ofReal (Real.exp (s / 2 * ‖x - p‖ ^ 2)) ∂(volume : Measure E).tilted w
      = ∫⁻ x, F x := lintegral_tilted _ _
    _ = ∫⁻ z, F (p + z) := (lintegral_add_left_eq_self F p).symm
    _ = ENNReal.ofReal (r ^ finrank ℝ E) * ∫⁻ z, F (p + r • z) := hscale
    _ ≤ ENNReal.ofReal (r ^ finrank ℝ E) * ∫⁻ z, G (p + z) := by gcongr with z; exact hpoint z
    _ = ENNReal.ofReal (r ^ finrank ℝ E) := by
        rw [lintegral_add_left_eq_self G p, hG, mul_one]

/-- The distance to the critical point exceeds `√(d/m) + √(2u/m)` with probability at most
`exp (-u)`. -/
private theorem norm_tail {W : E → ℝ} {m u : ℝ} {p : E} (hm : 0 < m) (hW : Differentiable ℝ W)
    (hsc : StrongConvexOn Set.univ m W) (hp : gradient W p = 0) (hu : 0 ≤ u) :
    (volume : Measure E).tilted (fun x => -W x)
        {x | Real.sqrt (finrank ℝ E / m) + Real.sqrt (2 * u / m) < ‖x - p‖} ≤
      ENNReal.ofReal (Real.exp (-u)) := by
  let μ := (volume : Measure E).tilted (fun x => -W x)
  change μ _ ≤ _
  rcases Nat.eq_zero_or_pos (finrank ℝ E) with hd | hd
  · have := finrank_zero_iff.mp hd
    have h : {x : E | Real.sqrt (finrank ℝ E / m) + Real.sqrt (2 * u / m) < ‖x - p‖} = ∅ := by
      ext x
      simp only [Set.mem_ofPred_eq, Set.mem_empty_iff_false, iff_false, not_lt]
      rw [Subsingleton.elim x p, sub_self, norm_zero]
      positivity
    rw [h, measure_empty]
    exact zero_le
  have hd' : (0 : ℝ) < finrank ℝ E := by exact_mod_cast hd
  set a := Real.sqrt (finrank ℝ E) with ha
  set t := Real.sqrt (2 * u) with ht
  have ha₀ : 0 < a := Real.sqrt_pos.mpr hd'
  have ht₀ : 0 ≤ t := Real.sqrt_nonneg _
  have ha2 : a ^ 2 = finrank ℝ E := Real.sq_sqrt hd'.le
  have ht2 : t ^ 2 = 2 * u := Real.sq_sqrt (by positivity)
  have hsum : 0 < a + t := by positivity
  let s := m * (t / (a + t))
  have hs : 0 ≤ s := by positivity
  have hsm : s < m := by
    have h : t / (a + t) < 1 := (div_lt_one hsum).mpr (by linarith)
    exact (mul_lt_mul_of_pos_left h hm).trans_eq (mul_one m)
  have hR : Real.sqrt (finrank ℝ E / m) + Real.sqrt (2 * u / m) = (a + t) / Real.sqrt m := by
    rw [Real.sqrt_div' _ hm.le, Real.sqrt_div' _ hm.le, add_div]
  have hsR : s / 2 * ((a + t) / Real.sqrt m) ^ 2 = t * (a + t) / 2 := by
    rw [div_pow, Real.sq_sqrt hm.le]
    dsimp only [s]
    field_simp
  have hmoment := exp_sq_dist_le hW hsc hp hs hsm
  have hfactor : (Real.sqrt (1 - s / m))⁻¹ ^ finrank ℝ E ≤ Real.exp (a * t / 2) := by
    have h₁ : 1 - s / m = (1 + t / a)⁻¹ := by
      dsimp only [s]
      field_simp
      ring
    have h₂ : Real.sqrt (1 + t / a) ≤ Real.exp (t / a / 2) := by
      rw [Real.sqrt_le_left (Real.exp_pos _).le, ← Real.exp_nat_mul]
      calc 1 + t / a = t / a + 1 := add_comm _ _
        _ ≤ Real.exp (t / a) := Real.add_one_le_exp _
        _ = Real.exp ((2 : ℕ) * (t / a / 2)) := by push_cast; ring_nf
    rw [h₁, Real.sqrt_inv, inv_inv]
    calc Real.sqrt (1 + t / a) ^ finrank ℝ E ≤ Real.exp (t / a / 2) ^ finrank ℝ E := by gcongr
      _ = Real.exp (a * t / 2) := by
          rw [← Real.exp_nat_mul, ← ha2]
          congr 1
          field_simp
  have hf : Measurable fun x : E => ENNReal.ofReal (Real.exp (s / 2 * ‖x - p‖ ^ 2)) := by fun_prop
  have hsub : {x : E | Real.sqrt (finrank ℝ E / m) + Real.sqrt (2 * u / m) < ‖x - p‖} ⊆
      {x | ENNReal.ofReal (Real.exp (t * (a + t) / 2)) ≤
        ENNReal.ofReal (Real.exp (s / 2 * ‖x - p‖ ^ 2))} := by
    intro x hx
    rw [Set.mem_ofPred_eq, hR] at hx
    refine ENNReal.ofReal_le_ofReal (Real.exp_le_exp.mpr ?_)
    rw [← hsR]
    gcongr
  have hmarkov := mul_meas_ge_le_lintegral (μ := μ) hf (ENNReal.ofReal (Real.exp (t * (a + t) / 2)))
  have hprod : ENNReal.ofReal (Real.exp (t * (a + t) / 2)) * μ {x : E |
      Real.sqrt (finrank ℝ E / m) + Real.sqrt (2 * u / m) < ‖x - p‖} ≤
      ENNReal.ofReal (Real.exp (a * t / 2)) :=
    ((mul_le_mul_right (measure_mono hsub) _).trans hmarkov).trans
      (hmoment.trans (ENNReal.ofReal_le_ofReal hfactor))
  have hinv : ENNReal.ofReal (Real.exp (-u)) * ENNReal.ofReal (Real.exp (t * (a + t) / 2)) =
      ENNReal.ofReal (Real.exp (a * t / 2)) := by
    rw [← ENNReal.ofReal_mul (Real.exp_pos _).le, ← Real.exp_add]
    congr 2
    nlinarith
  rw [← hinv, mul_comm] at hprod
  exact (ENNReal.mul_le_mul_iff_left (ENNReal.ofReal_pos.mpr (Real.exp_pos _)).ne'
    ENNReal.ofReal_ne_top).mp hprod

end

/-- A law with an `m`-strongly convex potential, seen from the critical point `p` of the potential:
the exponential moments of `‖X - p‖²` are at most the Gaussian ones, and `‖X - p‖` exceeds
`√(d/m) + √(2u/m)` with probability at most `exp (-u)`. -/
theorem distance_to_critical_point
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {W : E → ℝ} {m : ℝ} {p : E} (hm : 0 < m)
    (hW : Differentiable ℝ W) (hsc : StrongConvexOn Set.univ m W) (hp : gradient W p = 0) :
    let μ : Measure E := (volume : Measure E).tilted (fun x => -W x)
    IsProbabilityMeasure μ ∧
      (∀ s : ℝ, 0 ≤ s → s < m → ∫⁻ x, ENNReal.ofReal (Real.exp (s / 2 * ‖x - p‖ ^ 2)) ∂μ ≤
        ENNReal.ofReal ((Real.sqrt (1 - s / m))⁻¹ ^ finrank ℝ E)) ∧
      ∀ u : ℝ, 0 ≤ u →
        μ.real {x | Real.sqrt (finrank ℝ E / m) + Real.sqrt (2 * u / m) < ‖x - p‖} ≤
          Real.exp (-u) := by
  intro μ
  refine ⟨isProbabilityMeasure_tilted
    (Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn hm hW hsc),
    fun s hs hsm => exp_sq_dist_le hW hsc hp hs hsm, fun u hu => ?_⟩
  exact ENNReal.toReal_le_of_le_ofReal (Real.exp_pos _).le (norm_tail hm hW hsc hp hu)

end

end AutoSamplingTheory.TechnicalLemmas.Probability.StrongLogConcaveNormTail
