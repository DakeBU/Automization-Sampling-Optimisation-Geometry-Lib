import Mathlib.Probability.Distributions.Gaussian.Multivariate
import Mathlib.Probability.Distributions.Gaussian.Fernique
import Mathlib.MeasureTheory.Function.L2Space
import Mathlib.Tactic
import Mathlib.Probability.Moments.Variance
import Mathlib.MeasureTheory.Integral.Prod
import AutoSamplingTheory.TechnicalLemmas.StochasticProcesses.GaussianFourthMoment
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingSecondMoment

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal

namespace PBPSMomentumProjection

private noncomputable abbrev G := gaussianReal 0 1

private theorem full_second : (∫ x : ℝ, x ^ 2 ∂G) = 1 := by
  have h := variance_fun_id_gaussianReal (μ := 0) (v := 1)
  rw [variance_eq_integral measurable_id'.aemeasurable] at h
  simpa [G] using h

private theorem full_fourth : (∫ x : ℝ, x ^ 4 ∂G) = 3 := by
  simpa [G] using
    AutoSamplingTheory.TechnicalLemmas.StochasticProcesses.GaussianFourthMoment.integral_pow_four_gaussianReal_zero 1

private theorem positive_power_integrable (n : ℕ) :
    Integrable (fun x : ℝ => (max x 0)^n) G := by
  have h := (memLp_id_gaussianReal' (μ := 0) (v := 1) (p := (n : ℝ≥0∞)) (by simp)).integrable_norm_pow' (p := n)
  apply h.mono' (by fun_prop)
  filter_upwards with x
  simp only [id_eq, Real.norm_eq_abs, abs_pow, abs_of_nonneg (le_max_right x 0)]
  exact pow_le_pow_left₀ (le_max_right _ _) (max_le (le_abs_self _) (abs_nonneg _)) _

private theorem positive_even_half (m : ℕ) (hm : m ≠ 0) :
    (∫ x : ℝ, (max x 0)^(2*m) ∂G) = (∫ x : ℝ, x^(2*m) ∂G) / 2 := by
  let f : ℝ → ℝ := fun x => (max x 0)^(2*m)
  have hg : G.map (fun x : ℝ => -x) = G := by simp [G, gaussianReal_map_neg]
  have hi : Integrable f G := positive_power_integrable _
  have hin : Integrable (fun x : ℝ => f (-x)) G := by
    apply (integrable_map_measure (f := fun x : ℝ => -x) (g := f) (μ := G)
      (by unfold f; fun_prop) (by fun_prop)).mp
    rwa [hg]
  have he : (∫ x : ℝ, f (-x) ∂G) = ∫ x : ℝ, f x ∂G := by
    calc _ = ∫ x : ℝ, f x ∂G.map (fun x : ℝ => -x) :=
           (integral_map (by fun_prop) (by dsimp [f]; fun_prop)).symm
         _ = _ := by rw [hg]
  have hsum : (fun x : ℝ => f x + f (-x)) = fun x : ℝ => x^(2*m) := by
    funext x
    rcases le_total 0 x with hx | hx
    · simp [f, max_eq_left hx, max_eq_right (neg_nonpos.mpr hx), hm]
    · simp [f, max_eq_right hx, max_eq_left (neg_nonneg.mpr hx), hm, pow_mul]
  have hsplit := integral_add hi hin
  change (∫ x, f x + f (-x) ∂G) = _ at hsplit
  rw [hsum, he] at hsplit
  change (∫ x, f x ∂G) = _
  linarith

theorem positive_second : (∫ x : ℝ, (max x 0)^2 ∂gaussianReal 0 1) = 1/2 := by
  have h := positive_even_half 1 (by decide)
  norm_num [full_second] at h ⊢
  exact h

theorem positive_fourth : (∫ x : ℝ, (max x 0)^4 ∂gaussianReal 0 1) = 3/2 := by
  have h := positive_even_half 2 (by decide)
  norm_num [full_fourth] at h ⊢
  exact h

/-- First and second Gaussian momentum moments of the signed bounce correction. -/
theorem bounce_moments {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] (a d : E) :
    let b := fun p : E => 2 * (max (inner ℝ p d) 0)^2 * (inner ℝ a d / ‖d‖^2)
    MemLp b 2 (stdGaussian E) ∧ (∫ p, b p ∂stdGaussian E) = inner ℝ a d ∧
      (∫ p, (b p)^2 ∂stdGaussian E) = 6 * (inner ℝ a d)^2 := by
  intro b
  by_cases hd : d = 0
  · simp [b, hd]
  have hn : ‖d‖ ≠ 0 := norm_ne_zero_iff.mpr hd
  let u : E := ‖d‖⁻¹ • d
  have hu : ‖u‖ = 1 := by simp [u, norm_smul, hn]
  have hmap : (stdGaussian E).map (fun p : E => inner ℝ u p) = G := by
    change (stdGaussian E).map (innerSL ℝ u) = _
    rw [IsGaussian.map_eq_gaussianReal, integral_strongDual_stdGaussian,
      variance_dual_stdGaussian, innerSL_apply_norm, hu]
    norm_num [G]
  let t := fun p : E => max (inner ℝ u p) 0
  have hpower (n : ℕ) : (∫ p : E, (t p)^n ∂stdGaussian E) =
      ∫ x : ℝ, (max x 0)^n ∂G := by
    rw [← hmap, integral_map (by fun_prop) (by fun_prop)]
  have ht : MemLp (fun p : E => (t p)^2) 2 (stdGaussian E) := by
    have hp : MemLp (fun x : ℝ => (max x 0)^2) 2 G := by
      apply (memLp_two_iff_integrable_sq (by fun_prop)).mpr
      simpa only [← pow_mul] using positive_power_integrable 4
    exact hp.comp_measurePreserving ⟨by fun_prop, hmap⟩
  have hb : b = fun p : E => (2 * inner ℝ a d) * (t p)^2 := by
    funext p
    have hip : inner ℝ p d = ‖d‖ * inner ℝ u p := by
      rw [real_inner_comm d p]
      simp [u, real_inner_smul_left, hn]
    have hm : max (inner ℝ p d) 0 = ‖d‖ * t p := by
      rw [hip, show ‖d‖ * t p = max (‖d‖ * inner ℝ u p) (‖d‖ * 0) from
        mul_max_of_nonneg _ _ (norm_nonneg d)]
      rw [mul_zero]
    dsimp [b]
    rw [hm]
    field_simp [hn]
  rw [hb]
  refine ⟨ht.const_mul _, ?_, ?_⟩
  · rw [integral_const_mul, hpower 2, positive_second]
    ring
  · simp_rw [mul_pow, ← pow_mul]
    rw [integral_const_mul, hpower, show 2 * 2 = 4 by decide, positive_fourth]
    ring

end PBPSMomentumProjection

open MeasureTheory ProbabilityTheory

namespace PBPSForcingIndependent

variable {Ω : Type*} [MeasurableSpace Ω] {q : Measure Ω} [IsProbabilityMeasure q]
  {h : Ω → ℝ}

/-- The squared distance to a fixed reference splits into variance and squared bias. -/
private theorem shifted_second_moment (hh : MemLp h 2 q) (c : ℝ) :
    (∫ w, (h w - c)^2 ∂q) = variance h q + ((∫ w, h w ∂q) - c)^2 := by
  have hshift : MemLp (fun w => h w - c) 2 q := hh.sub (memLp_const c)
  have v := variance_eq_sub hshift
  rw [variance_sub_const hh.aestronglyMeasurable c] at v
  change variance h q = (∫ w, (h w - c)^2 ∂q) - (∫ w, h w - c ∂q)^2 at v
  rw [integral_sub (hh.integrable one_le_two) (integrable_const c)] at v
  simpa using (eq_add_of_sub_eq v.symm)

/-- Integrability of the position section of the conditional forcing second moment. -/
theorem integrable_centered_square (hh : MemLp h 2 q) (r : Ω) :
    Integrable (fun w => (h w - ∫ x, h x ∂q)^2 + 5 * (h w - h r)^2) q := by
  have hc : MemLp (fun w => h w - ∫ x, h x ∂q) 2 q := hh.sub (memLp_const _)
  have hr : MemLp (fun w => h w - h r) 2 q := hh.sub (memLp_const _)
  exact hc.integrable_sq.add (hr.integrable_sq.const_mul 5)

private theorem reference_section (hh : MemLp h 2 q) (r : Ω) :
    (∫ w, (h w - ∫ x, h x ∂q)^2 + 5 * (h w - h r)^2 ∂q) =
      6 * variance h q + 5 * (h r - ∫ x, h x ∂q)^2 := by
  have hc : MemLp (fun w => h w - ∫ x, h x ∂q) 2 q := hh.sub (memLp_const _)
  have hr : MemLp (fun w => h w - h r) 2 q := hh.sub (memLp_const _)
  rw [integral_add hc.integrable_sq (hr.integrable_sq.const_mul 5),
    integral_const_mul, ← variance_eq_integral hh.aemeasurable, shifted_second_moment hh]
  ring

/-- Integrability after averaging the position at fixed reference. -/
theorem integrable_reference_average (hh : MemLp h 2 q) :
    Integrable (fun r => ∫ w, (h w - ∫ x, h x ∂q)^2 + 5 * (h w - h r)^2 ∂q) q := by
  simp_rw [reference_section hh]
  have hc : MemLp (fun r => h r - ∫ x, h x ∂q) 2 q := hh.sub (memLp_const _)
  exact (integrable_const _).add (hc.integrable_sq.const_mul 5)

/-- The independent position and reference give one centered variance from the
conditional mean and ten from the conditional variance of the forcing. -/
theorem average_centered_square (hh : MemLp h 2 q) :
    (∫ r, ∫ w, (h w - ∫ x, h x ∂q)^2 + 5 * (h w - h r)^2 ∂q ∂q) =
      11 * variance h q := by
  simp_rw [reference_section hh]
  have hc : MemLp (fun r => h r - ∫ x, h x ∂q) 2 q := hh.sub (memLp_const _)
  rw [integral_add (integrable_const _) (hc.integrable_sq.const_mul 5),
    integral_const, integral_const_mul, ← variance_eq_integral hh.aemeasurable]
  simp only [probReal_univ, one_smul]
  ring

end PBPSForcingIndependent

open MeasureTheory

private theorem integrable_prod_three_of_nonneg
    {A B C : Type*} [MeasurableSpace A] [MeasurableSpace B] [MeasurableSpace C]
    {μ : Measure A} {ν : Measure B} {ρ : Measure C} [SFinite μ] [SFinite ν] [SFinite ρ]
    {F : A × B × C → ℝ} (hm : Measurable F) (hpos : ∀ z, 0 ≤ F z)
    (hρ : ∀ r w, Integrable (fun p => F (r, w, p)) ρ)
    (hν : ∀ r, Integrable (fun w => ∫ p, F (r, w, p) ∂ρ) ν)
    (hμ : Integrable (fun r => ∫ w, ∫ p, F (r, w, p) ∂ρ ∂ν) μ) :
    Integrable F (μ.prod (ν.prod ρ)) ∧
      (∫ z, F z ∂μ.prod (ν.prod ρ)) = ∫ r, ∫ w, ∫ p, F (r, w, p) ∂ρ ∂ν ∂μ := by
  have hrows (r : A) : Integrable (fun z : B × C => F (r, z)) (ν.prod ρ) := by
    apply (integrable_prod_iff (hm.comp measurable_prodMk_left).aestronglyMeasurable).2
    refine ⟨Filter.Eventually.of_forall (hρ r), ?_⟩
    simpa only [Function.comp_apply, Real.norm_eq_abs, abs_of_nonneg (hpos _)] using hν r
  have hrow_eq (r : A) :
      (∫ z : B × C, F (r, z) ∂ν.prod ρ) = ∫ w, ∫ p, F (r, w, p) ∂ρ ∂ν :=
    integral_prod _ (hrows r)
  have hall : Integrable F (μ.prod (ν.prod ρ)) := by
    apply (integrable_prod_iff hm.aestronglyMeasurable).2
    refine ⟨Filter.Eventually.of_forall hrows, ?_⟩
    simpa only [Real.norm_eq_abs, abs_of_nonneg (hpos _), hrow_eq] using hμ
  exact ⟨hall, (integral_prod F hall).trans (integral_congr_ae (.of_forall hrow_eq))⟩

open MeasureTheory ProbabilityTheory

noncomputable section

/-- For each observation and direction in Appendix C.2, integrate the literal
Duhamel forcing over an independent reference, position and Gaussian momentum.
The equality is the second-moment calculation in the proof of Proposition C.2. -/
theorem affine_forcing_second_moment
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, α * ‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ β * ‖v‖^2)
    (hη : 0 < η) (hβη : β * η ≤ 1/2) (y a : E) :
    let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let q := μy.map (fun x => (Real.sqrt η)⁻¹ • (x-y))
    let g := fun w : E => Real.sqrt η • gradient V (y + Real.sqrt η • w)
    let wbar := ∫ w, w ∂q
    let h := fun w => inner ℝ a (g w)
    let d := fun w r => g w - g r
    let k := fun r w p => -inner ℝ a (wbar + g r) -
      2 * (max (inner ℝ p (d w r)) 0)^2 * (inner ℝ a (d w r) / ‖d w r‖^2)
    let law := q.prod (q.prod (stdGaussian E))
    (∀ r w : E, (∫ p, k r w p ∂stdGaussian E) = -(h w - ∫ u, h u ∂q) ∧
      variance (k r w) (stdGaussian E) = 5 * (h w - h r)^2) ∧
    Integrable (fun z : E × E × E => (k z.1 z.2.1 z.2.2)^2) law ∧
    (∫ z : E × E × E, (k z.1 z.2.1 z.2.2)^2 ∂law) = 11 * variance h q ∧
    (∫ z : E × E × E, (k z.1 z.2.1 z.2.2)^2 ∂law) ≤
      22 * β * η * (‖a‖^2 - covarianceBilin q a a) := by
  classical
  let : CompleteSpace E := FiniteDimensional.complete ℝ E
  intro μy q g wbar h d k law
  obtain ⟨hq, _, hg, mean, _, cov⟩ :=
    ConditionalGradientCovariance.conditional_gradient_covariance hα hαβ hV hH hη hβη y
  change IsProbabilityMeasure q at hq
  let : IsProbabilityMeasure q := hq
  change MemLp g 2 q at hg
  change (∫ u, g u ∂q) = -wbar at mean
  have hh : MemLp h 2 q := hg.const_inner a
  have mean_h : (∫ u, h u ∂q) = -inner ℝ a wbar := by
    dsimp [h]
    rw [integral_inner (hg.integrable one_le_two), mean, inner_neg_right]
  have conditional (r w : E) :
      MemLp (k r w) 2 (stdGaussian E) ∧
      (∫ p, k r w p ∂stdGaussian E) = -(h w - ∫ u, h u ∂q) ∧
      variance (k r w) (stdGaussian E) = 5 * (h w - h r)^2 := by
    let b := fun p : E => 2 * (max (inner ℝ p (d w r)) 0)^2 *
      (inner ℝ a (d w r) / ‖d w r‖^2)
    let c := -inner ℝ a (wbar + g r)
    obtain ⟨hb, first, second⟩ := PBPSMomentumProjection.bounce_moments a (d w r)
    change MemLp b 2 (stdGaussian E) at hb
    change (∫ p, b p ∂stdGaussian E) = inner ℝ a (d w r) at first
    change (∫ p, (b p)^2 ∂stdGaussian E) = 6 * (inner ℝ a (d w r))^2 at second
    have hd : inner ℝ a (d w r) = h w - h r := inner_sub_right _ _ _
    change MemLp (fun p => c - b p) 2 (stdGaussian E) ∧ _
    refine ⟨(memLp_const c).sub hb, ?_, ?_⟩
    · change (∫ p, c - b p ∂stdGaussian E) = _
      rw [integral_sub (integrable_const _) (hb.integrable one_le_two), integral_const,
        first, hd, mean_h]
      simp only [c, inner_add_right, probReal_univ, one_smul, h]
      ring
    · change variance (fun p => c - b p) (stdGaussian E) = _
      rw [variance_const_sub hb.aestronglyMeasurable c, variance_eq_sub hb]
      simp only [Pi.pow_apply]
      rw [second, first, hd]
      ring
  let F := fun z : E × E × E => (k z.1 z.2.1 z.2.2)^2
  have section_eq (r w : E) : (∫ p, F (r,w,p) ∂stdGaussian E) =
      (h w - ∫ u, h u ∂q)^2 + 5 * (h w - h r)^2 := by
    obtain ⟨hk, first, var⟩ := conditional r w
    rw [variance_eq_sub hk, first] at var
    change (∫ p, (k r w p)^2 ∂stdGaussian E) = _
    simp only [Pi.pow_apply, neg_sq] at var
    linarith
  have hgcont : Continuous g := by
    have hc := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num : (1 : WithTop ℕ∞) ≤ 2))
    dsimp [g]
    fun_prop
  have hm : Measurable F := by
    dsimp only [F,k,d]
    fun_prop
  obtain ⟨hF, iterate⟩ := integrable_prod_three_of_nonneg
    (μ := q) (ν := q) (ρ := stdGaussian E) hm (fun _ => sq_nonneg _)
    (fun r w => (conditional r w).1.integrable_sq)
    (fun r => by simp_rw [section_eq]; exact PBPSForcingIndependent.integrable_centered_square hh r)
    (by simp_rw [section_eq]; exact PBPSForcingIndependent.integrable_reference_average hh)
  rw [show (∫ r, ∫ w, ∫ p, F (r,w,p) ∂stdGaussian E ∂q ∂q) = 11 * variance h q by
    simp_rw [section_eq]; exact PBPSForcingIndependent.average_centered_square hh] at iterate
  refine ⟨fun r w => (conditional r w).2, hF, iterate, ?_⟩
  change (∫ z, F z ∂law) ≤ _
  rw [iterate]
  have bound := (cov a).1.trans (cov a).2
  change variance h q ≤ 2*β*η * (‖a‖^2 - covarianceBilin q a a) at bound
  linarith

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingSecondMoment
