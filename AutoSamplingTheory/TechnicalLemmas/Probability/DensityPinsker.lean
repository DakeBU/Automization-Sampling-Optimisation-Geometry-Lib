import Mathlib.InformationTheory.KullbackLeibler.Basic
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

/-! # Pinsker's inequality in density form

The optimal constant follows from a rational lower bound on the
Kullback--Leibler integrand and a single scalar square completion.
The absolute continuity and finite log-likelihood assumptions ensure
that converting the extended divergence to a real number loses no mass.
-/

noncomputable section
open MeasureTheory InformationTheory Set

namespace AutoSamplingTheory.TechnicalLemmas.Probability.DensityPinsker

/-- Rational lower bound with second-order contact at one. -/
private theorem klFun_rational_lower {x : ℝ} (hx : 0 ≤ x) :
    3 * (x - 1)^2 ≤ 2 * (x + 2) * klFun x := by
  let f := fun y : ℝ => klFun y - 3 * (y - 1)^2 / (2 * (y + 2))
  let g := fun y : ℝ => Real.log y - 3 / 2 + (27 / 2) / (y + 2)^2
  have df (y : ℝ) (hy : 0 < y) : HasDerivAt f (g y) y := by
    have h := ((hasDerivAt_id' y).sub_const (1 : ℝ)).pow 2
    have hden := ((hasDerivAt_id' y).add_const (2 : ℝ)).const_mul (2 : ℝ)
    have hd := (hasDerivAt_klFun hy.ne').sub ((h.const_mul (3 : ℝ)).div hden (by positivity))
    convert hd using 1
    all_goals first | rfl | (simp only [g, Pi.pow_apply]; field_simp; ring)
  have dg (y : ℝ) (hy : 0 < y) :
      HasDerivAt g ((y-1)^2 * (y+8) / (y * (y+2)^3)) y := by
    have hd := ((Real.hasDerivAt_log hy.ne').sub_const (3/2 : ℝ)).add
      ((hasDerivAt_const y (27/2 : ℝ)).div (((hasDerivAt_id' y).add_const (2 : ℝ)).pow 2)
        (by change (y+2)^2 ≠ (0 : ℝ); positivity))
    convert hd using 1
    all_goals first | rfl | (simp only [Pi.pow_apply]; field_simp; ring)
  have hg : MonotoneOn g (Ioi 0) := by
    apply monotoneOn_of_deriv_nonneg (convex_Ioi (0 : ℝ))
    · exact fun y hy => (dg y hy).continuousAt.continuousWithinAt
    · exact fun y hy => (dg y (interior_subset hy)).differentiableAt.differentiableWithinAt
    · intro y hy
      have hpos : 0 < y := interior_subset hy
      rw [(dg y hpos).deriv]
      positivity
  have hf : ContinuousOn f (Ici 0) := by
    apply continuous_klFun.continuousOn.sub
    exact (by fun_prop : Continuous (fun y : ℝ => 3 * (y - 1)^2)).continuousOn.div
      (by fun_prop) (fun y hy => by have : 0 ≤ y := hy; positivity)
  have h1 : g 1 = 0 := by norm_num [g]
  have h2 : f 1 = 0 := by norm_num [f, klFun_one]
  have hfx : 0 ≤ f x := by
    rcases lt_trichotomy x 1 with h|h|h
    · obtain ⟨c,hc,he⟩ := exists_hasDerivAt_eq_slope f g h
        (hf.mono (fun _ hz => hx.trans hz.1)) (fun y hy => df y (hx.trans_lt hy.1))
      have hc' : 0 < c := hx.trans_lt hc.1
      have le := hg (show c ∈ Ioi (0:ℝ) from hc') (by norm_num : (1:ℝ) ∈ Ioi 0) hc.2.le
      rw [h1,he,h2] at le
      have := (div_le_iff₀ (sub_pos.mpr h)).mp le
      linarith
    · exact (h.symm ▸ h2).ge
    · obtain ⟨c,hc,he⟩ := exists_hasDerivAt_eq_slope f g h
        (hf.mono (fun _ hz => le_trans zero_le_one hz.1))
        (fun y hy => df y (zero_lt_one.trans hy.1))
      have hc' : 0 < c := zero_lt_one.trans hc.1
      have le := hg (by norm_num : (1:ℝ) ∈ Ioi 0) (show c ∈ Ioi (0:ℝ) from hc') hc.1.le
      rw [h1,he,h2] at le
      have := (le_div_iff₀ (sub_pos.mpr h)).mp le
      linarith
  unfold f at hfx
  rw [mul_comm (2 * (x + 2))]
  exact (div_le_iff₀ (by positivity : 0 < 2 * (x + 2))).mp (sub_nonneg.mp hfx)

/-- Pointwise quadratic dual estimate for the L¹ distance. -/
private theorem klFun_abs_dual {x : ℝ} (hx : 0 ≤ x) (t : ℝ) :
    2 * t * |x - 1| ≤ 2 * klFun x + t^2 / 3 * (x + 2) := by
  have h := klFun_rational_lower hx
  rw [← sq_abs (x - 1)] at h
  apply le_of_mul_le_mul_right _ (show 0 < x + 2 by positivity)
  nlinarith only [h, sq_nonneg (t * (x+2) - 3 * |x-1|)]

/-- Pinsker's inequality for probability measures, in the convention
where total variation is half the displayed L¹ integral. -/
theorem rnL1_sq_le_two_klDiv {Ω : Type*} [MeasurableSpace Ω]
    (μ ν : Measure Ω) [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
    (hac : μ ≪ ν) (hi : Integrable (llr μ ν) μ) :
    (∫ x, |(μ.rnDeriv ν x).toReal - 1| ∂ν)^2 ≤ 2 * (klDiv μ ν).toReal := by
  let r := fun x => (μ.rnDeriv ν x).toReal
  let t := ∫ x, |r x - 1| ∂ν
  have hr : Integrable r ν := Measure.integrable_toReal_rnDeriv
  have hmass : (∫ x, r x ∂ν) = 1 := by
    rw [show (∫ x, r x ∂ν) = μ.real univ from Measure.integral_toReal_rnDeriv hac]
    simp
  have hk : Integrable (fun x => klFun (r x)) ν := (integrable_klFun_rnDeriv_iff hac).mpr hi
  have habs := (hr.sub (integrable_const (1:ℝ))).abs
  have ha : Integrable (fun x => r x + 2) ν := hr.add (integrable_const (2:ℝ))
  have he : (∫ x, 2 * t * |r x - 1| ∂ν) ≤
      ∫ x, 2 * klFun (r x) + t^2 / 3 * (r x + 2) ∂ν :=
    integral_mono (habs.const_mul (2*t))
      ((hk.const_mul 2).add (ha.const_mul (t^2/3)))
      (fun x => klFun_abs_dual ENNReal.toReal_nonneg t)
  rw [integral_add (hk.const_mul 2) (ha.const_mul (t^2/3)), integral_const_mul,
    integral_const_mul, integral_const_mul, integral_add hr (integrable_const (2:ℝ)),
    hmass, integral_const, probReal_univ, one_smul] at he
  rw [toReal_klDiv_eq_integral_klFun hac]
  change 2 * t * t ≤ 2 * (∫ x, klFun (r x) ∂ν) + t^2 / 3 * (1 + 2) at he
  change t^2 ≤ 2 * (∫ x, klFun (r x) ∂ν)
  linarith

end AutoSamplingTheory.TechnicalLemmas.Probability.DensityPinsker
