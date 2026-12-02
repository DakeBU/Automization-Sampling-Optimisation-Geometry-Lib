import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualHalfTurnReversibility
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualL2StrongContinuity
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock
import AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingL2
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance
import AutoSamplingTheory.TechnicalLemmas.Analysis.GibbsGradientMoment
import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.GibbsLinearCovarianceUpper
import AutoSamplingTheory.TechnicalLemmas.StochasticProcesses.GaussianFourthMoment
import Mathlib.Analysis.SpecialFunctions.Integrals.Basic
import Mathlib.MeasureTheory.Function.L2Space
import Mathlib.MeasureTheory.Integral.Prod
import Mathlib.Probability.Distributions.Gaussian.Fernique
import Mathlib.Probability.Distributions.Gaussian.Multivariate
import Mathlib.Probability.Kernel.Composition.IntegralCompProd
import Mathlib.Probability.Moments.Variance
import Mathlib.Tactic

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineHalfTurn

namespace AffineCovarianceDefect
noncomputable section

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal

set_option backward.isDefEq.respectTransparency false

/-- Strong convexity supplies a uniform lower bound on the normalized covariance defect
for every observation, including all real directions in a zero-dimensional fibre. -/
private theorem affine_covariance_defect_lower
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x a : E, α * ‖a‖^2 ≤ fderiv ℝ (fderiv ℝ V) x a a ∧
      fderiv ℝ (fderiv ℝ V) x a a ≤ β * ‖a‖^2)
    (hη : 0 < η) (y a : E) :
    let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let q := μy.map (fun x => (Real.sqrt η)⁻¹ • (x-y))
    α*η/(1+α*η) * ‖a‖^2 ≤ ‖a‖^2 - covarianceBilin q a a := by
  classical
  let : CompleteSpace E := FiniteDimensional.complete ℝ E
  intro μy q
  let W := fun x => V x+η⁻¹/2*‖x-y‖^2
  have hW : ContDiff ℝ 2 W := hV.add (contDiff_const.mul ((contDiff_id.sub contDiff_const).norm_sq (𝕜:=ℝ)))
  have hVd : Differentiable ℝ V := hV.differentiable (by norm_num)
  have hVdd : Differentiable ℝ (fderiv ℝ V) := (hV.fderiv_right (m:=1) (by norm_num)).differentiable_one
  have hq (x : E) : HasFDerivAt (fun z => η⁻¹/2*‖z-y‖^2)
      (η⁻¹ • innerSL ℝ (x-y)) x := by
    convert (((hasFDerivAt_id x).sub_const y).norm_sq).const_mul (η⁻¹/2)
      using 1 <;> first | rfl | (ext a; simp;ring)
  have hWfd (x : E) : fderiv ℝ W x = fderiv ℝ V x+η⁻¹ • innerSL ℝ (x-y) :=
    ((hVd x).hasFDerivAt.add (hq x)).fderiv
  let J : E →L[ℝ] (E →L[ℝ] ℝ) :=
    {toFun := fun a => innerSL ℝ a
     map_add' := by intros;ext;simp
     map_smul' := by intros;ext;simp
     cont := (innerSL ℝ (E:=E)).continuous}
  have hWdd (x : E) : HasFDerivAt (fderiv ℝ W)
      (fderiv ℝ (fderiv ℝ V) x+η⁻¹ • J) x := by
    rw [show fderiv ℝ W=(fun z => fderiv ℝ V z+η⁻¹ • innerSL ℝ (z-y)) from funext hWfd]
    convert (hVdd x).hasFDerivAt.add ((J.hasFDerivAt.comp x ((hasFDerivAt_id x).sub_const y)).const_smul η⁻¹) using 1 <;> rfl
  have hb (x a : E) : (α+η⁻¹)*‖a‖^2 ≤ fderiv ℝ (fderiv ℝ W) x a a ∧
      fderiv ℝ (fderiv ℝ W) x a a ≤ (β+η⁻¹)*‖a‖^2 := by
    rw [(hWdd x).fderiv]
    change (α+η⁻¹)*‖a‖^2 ≤ fderiv ℝ (fderiv ℝ V) x a a+η⁻¹*inner ℝ a a ∧
      fderiv ℝ (fderiv ℝ V) x a a+η⁻¹*inner ℝ a a ≤ (β+η⁻¹)*‖a‖^2
    rw [real_inner_self_eq_norm_sq]
    constructor <;> nlinarith [(hH x a).1,(hH x a).2]
  have hm : 0<α+η⁻¹ := add_pos hα (inv_pos.mpr hη)
  have hmM : α+η⁻¹≤β+η⁻¹ := by
    simpa only [add_comm] using (add_le_add_right (show α ≤ β from hαβ) η⁻¹)
  have hz : μy = (volume : Measure E).tilted (fun x => -W x) := by
    unfold μy W
    congr 1
    funext x
    field_simp
  let m : ℝ≥0 := ⟨α + η⁻¹, hm.le⟩
  let M : ℝ≥0 := ⟨β + η⁻¹, hm.le.trans hmM⟩
  obtain ⟨hp, hX, _⟩ := TechnicalLemmas.Analysis.GibbsGradientMoment.gibbs_covariance_lower
    (α := m) (β := M) hm hmM hW hb
  have hI := TechnicalLemmas.Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn
    hm (hW.differentiable (by norm_num))
    (TechnicalLemmas.Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower
      hW (fun x v => (hb x v).1))
  have hcov := TechnicalLemmas.FunctionalInequalities.GibbsLinearCovarianceUpper.gibbs_linear_covariance_upper
    W hW hI (integral_exp_pos hI) (α+η⁻¹) (β+η⁻¹) hm hmM
    (fun x v => (hb x v).1) (fun x v => (hb x v).2) hX a
  change covarianceBilin ((volume : Measure E).tilted (fun x => -W x)) a a ≤ _ at hcov
  rw [← hz] at hp hX hcov
  let : IsProbabilityMeasure μy := hp
  let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
  have hn : Measurable normalize := by dsimp [normalize]; fun_prop
  let : IsProbabilityMeasure q := Measure.isProbabilityMeasure_map hn.aemeasurable
  have hqX : MemLp id 2 q := by
    apply (memLp_map_measure_iff (μ := μy) (g := id) (by fun_prop) hn.aemeasurable).2
    exact (hX.sub (memLp_const y)).const_smul _
  have linear (x : E) :
      inner ℝ a (normalize x) = (Real.sqrt η)⁻¹ * (inner ℝ a x - inner ℝ a y) := by
    simp [normalize, real_inner_smul_right, inner_sub_right]
  have hscale : covarianceBilin q a a = (Real.sqrt η)⁻¹^2 * covarianceBilin μy a a := by
    rw [covarianceBilin_self hqX a, covarianceBilin_self hX a]
    change variance (fun u => inner ℝ a u) (μy.map normalize) = _
    rw [variance_map (by fun_prop) hn.aemeasurable]
    simp only [Function.comp_def, linear]
    rw [variance_const_mul, variance_sub_const (X := fun u : E => inner ℝ a u)
      (by fun_prop) (inner ℝ a y)]
  have hr : (Real.sqrt η)⁻¹^2 = η⁻¹ := by rw [inv_pow, Real.sq_sqrt hη.le]
  have hden : 0 < 1 + α*η := by positivity
  have upper : covarianceBilin q a a ≤ ‖a‖^2/(1+α*η) := by
    rw [hscale, hr]
    calc
      _ ≤ η⁻¹ * (‖a‖^2 / (α+η⁻¹)) := mul_le_mul_of_nonneg_left hcov (inv_nonneg.mpr hη.le)
      _ = ‖a‖^2/(1+α*η) := by
        field_simp
        ring
  calc
    _ = ‖a‖^2 - ‖a‖^2/(1+α*η) := by field_simp; ring
    _ ≤ _ := sub_le_sub_left upper _

end
end AffineCovarianceDefect

namespace AffineForcingSecondMoment
noncomputable section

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

private theorem positive_second : (∫ x : ℝ, (max x 0)^2 ∂gaussianReal 0 1) = 1/2 := by
  have h := positive_even_half 1 (by decide)
  norm_num [full_second] at h ⊢
  exact h

private theorem positive_fourth : (∫ x : ℝ, (max x 0)^4 ∂gaussianReal 0 1) = 3/2 := by
  have h := positive_even_half 2 (by decide)
  norm_num [full_fourth] at h ⊢
  exact h

/-- First and second Gaussian momentum moments of the signed bounce correction. -/
private theorem bounce_moments {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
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
private theorem integrable_centered_square (hh : MemLp h 2 q) (r : Ω) :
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
private theorem integrable_reference_average (hh : MemLp h 2 q) :
    Integrable (fun r => ∫ w, (h w - ∫ x, h x ∂q)^2 + 5 * (h w - h r)^2 ∂q) q := by
  simp_rw [reference_section hh]
  have hc : MemLp (fun r => h r - ∫ x, h x ∂q) 2 q := hh.sub (memLp_const _)
  exact (integrable_const _).add (hc.integrable_sq.const_mul 5)

/-- The independent position and reference give one centered variance from the
conditional mean and ten from the conditional variance of the forcing. -/
private theorem average_centered_square (hh : MemLp h 2 q) :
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


/-- For each observation and direction in Appendix C.2, integrate the literal
Duhamel forcing over an independent reference, position and Gaussian momentum.
The equality is the second-moment calculation in the proof of Proposition C.2. -/
private theorem affine_forcing_second_moment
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
end AffineForcingSecondMoment

namespace FixedReferenceHalfTurn
noncomputable section

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Interval

/-- A sine-weighted contraction orbit on a half turn has norm at most twice
the norm of its input. -/
private theorem half_turn_integral_bound {H : Type*} [NormedAddCommGroup H]
    [NormedSpace ℝ H] (B : ℝ≥0 → H →L[ℝ] H) (K : H)
    (contract : ∀ t, ‖B t K‖ ≤ ‖K‖) :
    ‖∫ s in (0 : ℝ)..Real.pi, Real.sin s • B s.toNNReal K‖ ≤ 2 * ‖K‖ := by
  calc
    _ ≤ ∫ s in (0 : ℝ)..Real.pi, Real.sin s * ‖K‖ := by
      apply intervalIntegral.norm_integral_le_of_norm_le Real.pi_pos.le
      · apply Filter.Eventually.of_forall
        intro s hs
        have hsin := Real.sin_nonneg_of_nonneg_of_le_pi hs.1.le hs.2
        rw [norm_smul, Real.norm_eq_abs, abs_of_nonneg hsin]
        exact mul_le_mul_of_nonneg_left (contract _) hsin
      · exact (Real.continuous_sin.mul continuous_const).intervalIntegrable _ _
    _ = 2 * ‖K‖ := by
      rw [intervalIntegral.integral_mul_const, integral_sin, Real.cos_zero, Real.cos_pi]
      ring

/-- Fixed-reference part of the first norm estimate in Proposition C.2, with
the physical PBPS contraction conjugated onto the normalized stationary phase. -/
private theorem actual_fixed_reference_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let ν := μy.prod (stdGaussian E)
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x - y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let q := μy.map normalize
      let νw := q.prod (stdGaussian E)
      let wbar := ∫ w, w ∂q
      let ℓ := fun z : E × E => inner ℝ a (z.1 - wbar)
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun z : E × E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ z.2 (d z.1)) 0)^2 * (inner ℝ a (d z.1) / ‖d z.1‖^2)
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hℓ : MemLp ℓ 2 νw, ∃ hk : MemLp k 2 νw,
          let L := hℓ.toLp ℓ
          let K := hk.toLp k
          ‖L + B ⟨Real.pi, Real.pi_pos.le⟩ L‖^2 ≤ 4 * ‖K‖^2 := by
  classical
  intro physical y wRef a xRef μy ν normalize denormalize q νw wbar ℓ g d k A
  obtain ⟨hn, hd, hℓ, _, hk, _, half⟩ :=
    ActualAffineDuhamel.actual_affine_duhamel hα hαβ hV hH hη hβη y wRef a
  refine ⟨hn, hd, ?_⟩
  intro U S B
  refine ⟨hℓ, hk, ?_⟩
  intro L K
  change L + B ⟨Real.pi, Real.pi_pos.le⟩ L =
    ∫ s in (0 : ℝ)..Real.pi, Real.sin s • B s.toNNReal K at half
  have contract (t : ℝ≥0) : ‖B t K‖ ≤ ‖K‖ := by
    have hA := ((physical.choose_spec.2.2.2.2.2.2 y xRef).choose_spec.2.2.1 t).1
    change ‖U (A t (S K))‖ ≤ ‖K‖
    rw [U.norm_map]
    calc
      _ ≤ ‖A t‖ * ‖S K‖ := (A t).le_opNorm _
      _ ≤ 1 * ‖S K‖ := mul_le_mul_of_nonneg_right hA (norm_nonneg _)
      _ = ‖K‖ := by rw [one_mul, S.norm_map]
  rw [half]
  calc
    _ ≤ (2 * ‖K‖)^2 :=
      pow_le_pow_left₀ (norm_nonneg _) (half_turn_integral_bound B K contract) 2
    _ = 4 * ‖K‖^2 := by ring

end
end FixedReferenceHalfTurn

namespace PhysicalAffinePhaseBound
noncomputable section

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal

private theorem square_integral_rep {X : Type*} [MeasurableSpace X] {μ : Measure X}
    (F : Lp ℝ 2 μ) {f : X → ℝ} (hf : ⇑F =ᵐ[μ] f) :
    (∫ x, (f x)^2 ∂μ) = ‖F‖^2 := by
  rw [← real_inner_self_eq_norm_sq, L2.inner_def]
  apply integral_congr_ae
  filter_upwards [hf] with x hx
  simp [hx, Real.norm_eq_abs]

/-- At fixed normalized reference, integrate the actual clock-averaged physical
phase, and control its squared deviation by the normalized forcing second moment. -/
private theorem actual_physical_affine_phase_bound
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    let Z := physical.choose
    let P := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let ν := μy.prod (stdGaussian E)
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x - y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let q := μy.map normalize
      let νw := q.prod (stdGaussian E)
      let wbar := ∫ w, w ∂q
      let f := fun x : E => inner ℝ a (normalize x - wbar)
      let T := fun z : E × E => ∫ e, f (Z y xRef z πt e).1 ∂P
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun z : E × E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ z.2 (d z.1)) 0)^2 * (inner ℝ a (d z.1) / ‖d z.1‖^2)
      MemLp (fun z : E × E => f z.1 + T z) 2 ν ∧
        (∫ z : E × E, (f z.1 + T z)^2 ∂ν) ≤ 4 * ∫ z, (k z)^2 ∂νw := by
  classical
  intro physical Z P πt y wRef a xRef μy ν normalize denormalize q νw wbar f T g d k
  let ℓ := fun z : E × E => inner ℝ a (z.1 - wbar)
  let F := fun z : E × E => f z.1
  let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
  obtain ⟨hn, hd, hℓ, hk, bound⟩ :=
    FixedReferenceHalfTurn.actual_fixed_reference_half_turn hα hαβ hV hH hη hβη y wRef a
  let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
  let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
  let L := hℓ.toLp ℓ
  let K := hk.toLp k
  change ‖L + U (A πt (S L))‖^2 ≤ 4 * ‖K‖^2 at bound
  obtain ⟨_, _, _, _, _, _, hsu, _⟩ :=
    ActualAffinePositionBochner.actual_affine_position_bochner hα hαβ hV hH hη hβη y wRef a
  change ∀ z : Lp ℝ 2 ν, S (U z) = z at hsu
  have hF : MemLp F 2 ν := hℓ.comp_measurePreserving hn
  have hSL : S L = hF.toLp F := rfl
  have hA := ((physical.choose_spec.2.2.2.2.2.2 y xRef).choose_spec.2.2.1 πt).2
  obtain ⟨hT, hAT⟩ := (hA F hF).2.1
  change A πt (hF.toLp F) = hT.toLp T at hAT
  have hsum : MemLp (fun z : E × E => f z.1 + T z) 2 ν := hF.add hT
  refine ⟨hsum, ?_⟩
  have image : S (L + U (A πt (S L))) = hsum.toLp _ := by
    rw [map_add, hsu, hSL, hAT]
    exact (hF.toLp_add hT).symm
  have norms : ‖L + U (A πt (S L))‖ = ‖hsum.toLp _‖ :=
    (S.norm_map _).symm.trans (congrArg (fun v : Lp ℝ 2 ν => ‖v‖) image)
  rw [square_integral_rep (hsum.toLp _) hsum.coeFn_toLp,
    square_integral_rep K hk.coeFn_toLp, ← norms]
  exact bound

end
end PhysicalAffinePhaseBound

namespace ReferenceJensen
noncomputable section

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal


private theorem sq_integral_le_integral_sq {X : Type*} [MeasurableSpace X]
    {μ : Measure X} [IsProbabilityMeasure μ] {f : X → ℝ} (hf : MemLp f 2 μ) :
    (∫ x, f x ∂μ)^2 ≤ ∫ x, (f x)^2 ∂μ := by
  have h := variance_nonneg f μ
  rw [variance_eq_sub hf] at h
  exact sub_nonneg.mp h

private theorem integral_row_L2 {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    {μ : Measure X} {ν : Measure Y} [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
    {F : X × Y → ℝ} (hF : Measurable F) (h2 : MemLp F 2 (μ.prod ν)) :
    MemLp (fun x => ∫ y, F (x,y) ∂ν) 2 μ := by
  have hm := hF.stronglyMeasurable.integral_prod_right' (ν := ν)
  refine (memLp_two_iff_integrable_sq hm.aestronglyMeasurable).2 ?_
  apply h2.integrable_sq.integral_prod_left.mono_nonneg (hm.pow 2).aestronglyMeasurable
    (.of_forall fun _ => sq_nonneg _)
  filter_upwards [h2.integrable_sq.prod_right_ae] with x hx
  exact sq_integral_le_integral_sq ((memLp_two_iff_integrable_sq
    (hF.comp measurable_prodMk_left).aestronglyMeasurable).2 hx)

set_option maxRecDepth 12000 in
set_option maxHeartbeats 1600000 in
/-- Jensen in the independent reference and momentum, after averaging the real threshold path.
The kernel is the actual returned half-turn. The phase path is the same witness used in C.3. -/
private theorem actual_affine_reference_jensen
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) :
    let actual := ActualHalfTurnReversibility.actual_half_turn_reversible
      hα hαβ hV hH hη (show (β : ℝ)*η ≤ 1 by linarith)
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity
      hα hαβ hV hH hη (show (β : ℝ)*η ≤ 1 by linarith)
    let Z := physical.choose
    let H := actual.choose_spec.2.2.2.2.choose_spec.2.2.choose
    let P := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    ∀ y a : E,
      let μ := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
      let q := μ.map normalize
      let wbar := ∫ w, w ∂q
      let f := fun x : E => inner ℝ a (normalize x - wbar)
      let draws := μ.prod (stdGaussian E)
      ∀ᵐ x ∂μ,
        let F := fun u : (E × E) × (ℕ → ℝ) => f (Z y u.1.1 (x, u.1.2) πt u.2).1
        let G := fun u : E × E => ∫ e, F (u,e) ∂P
        MemLp F 2 (draws.prod P) ∧ MemLp G 2 draws ∧
        (∫ x', f x' ∂H (y,x)) = ∫ u, G u ∂draws ∧
        (f x + ∫ x', f x' ∂H (y,x))^2 ≤ ∫ u, (f x + G u)^2 ∂draws := by
  classical
  intro actual physical Z H P πt y a μ normalize q wbar f draws
  have normM : Measurable normalize := by dsimp [normalize]; fun_prop
  have fM : Measurable f := by dsimp [f]; fun_prop
  obtain ⟨hq, hw, _⟩ :=
    ConditionalGradientCovariance.conditional_gradient_covariance hα (by exact_mod_cast hαβ)
      hV hH hη hsmall y
  have hFq : MemLp (fun w : E => inner ℝ a (w-wbar)) 2 q :=
    (hw.sub (memLp_const wbar)).const_inner a
  have hf : MemLp f 2 μ := (memLp_map_measure_iff
    (by fun_prop : AEStronglyMeasurable (fun w : E => inner ℝ a (w-wbar)) (μ.map normalize))
    normM.aemeasurable).mp hFq
  have hr := actual.choose_spec.2.2.2.2.choose_spec
  have hrow (c : E) := hr.2.1 c
  let Mph := fun c : E => (volume : Measure E).tilted (fun x => -V x - ‖x-c‖^2/(2*η))
  have he : Mph y = μ := by
    apply congrArg (fun L : E → ℝ => (volume : Measure E).tilted L)
    funext x
    ring
  let R := actual.choose_spec.2.2.2.2.choose
  let : IsMarkovKernel R := hr.1
  let : IsProbabilityMeasure μ := by
    have hrm : R y = Mph y := hrow y
    rw [← he, ← hrm]
    exact inferInstanceAs (IsProbabilityMeasure (R y))
  let : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  let : IsProbabilityMeasure draws := inferInstanceAs (IsProbabilityMeasure (μ.prod (stdGaussian E)))
  have hkernel := hr.2.2.choose_spec
  let : IsMarkovKernel H := hkernel.1
  let κ : Kernel E E := H.comap (fun x : E => (y,x)) (by fun_prop)
  have hinv : κ.Invariant μ := by rw [← he]; exact (hkernel.2.1 y).invariant
  have hfi : Integrable (fun x => (f x)^2) (κ ∘ₘ μ) := by
    simpa only [hinv.def] using hf.integrable_sq
  filter_upwards [Measure.ae_integrable_of_integrable_comp hfi] with x hx
  intro F G
  let T := fun u : (E × E) × (ℕ → ℝ) => (Z y u.1.1 (x, u.1.2) πt u.2).1
  have tm : Measurable T := (physical.choose_spec.1.comp
    (((measurable_const.prodMk measurable_fst.fst).prodMk (measurable_const.prodMk measurable_fst.snd)).prodMk
      (measurable_const.prodMk measurable_snd))).fst
  have law : H (y,x) = (draws.prod P).map T := by
    let D := fun u : (E × E) × (ℕ → ℝ) => (actual.choose y u.1.1 (x, u.1.2) πt u.2).1
    have dm : Measurable D := (actual.choose_spec.1.comp
      (((measurable_const.prodMk measurable_fst.fst).prodMk (measurable_const.prodMk measurable_fst.snd)).prodMk
        (measurable_const.prodMk measurable_snd))).fst
    have hlaw := hkernel.2.2.1 y x
    change H (y,x) = (((Mph y).prod (stdGaussian E)).prod P).map D at hlaw
    rw [he] at hlaw
    apply hlaw.trans
    apply Measure.map_congr
    apply (Measure.ae_prod_iff_ae_ae (measurableSet_eq_fun dm tm)).2
    refine .of_forall fun u => ?_
    filter_upwards [actual.choose_spec.2.2.2.1 y u.1 (x,u.2)] with e hcovered
    obtain ⟨n, v, hstart, hfinish, hrecord, _⟩ := hcovered.1 πt
    have hA := actual.choose_spec.2.1 y u.1 (x,u.2) e πt n v hstart hfinish hrecord
    have hB := physical.choose_spec.2.1 y u.1 (x,u.2) e πt n v ⟨hstart,hfinish⟩ hrecord
    exact congrArg Prod.fst (hA.trans hB.symm)
  have hfx : MemLp f 2 (H (y,x)) :=
    (memLp_two_iff_integrable_sq fM.aestronglyMeasurable).2 hx
  rw [law] at hfx
  have hF : MemLp F 2 (draws.prod P) :=
    (memLp_map_measure_iff fM.aestronglyMeasurable tm.aemeasurable).mp hfx
  have hG : MemLp G 2 draws := integral_row_L2 (fM.comp tm) hF
  have hrep : (∫ x', f x' ∂H (y,x)) = ∫ u, G u ∂draws := by
    rw [law, integral_map tm.aemeasurable fM.aestronglyMeasurable]
    exact integral_prod F (hF.integrable (by norm_num))
  refine ⟨hF, hG, hrep, ?_⟩
  rw [hrep]
  have hs := sq_integral_le_integral_sq ((memLp_const (f x)).add hG)
  simpa [Pi.add_apply, integral_add (integrable_const _) (hG.integrable (by norm_num))] using hs

end
end ReferenceJensen

namespace ConditionalAffineHalfTurn
noncomputable section

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal


/-- Integrate an estimate over independent start and reference, interchanging their roles. -/
private theorem integrate_reference_bound
    {X P : Type*} [MeasurableSpace X] [MeasurableSpace P]
    {μ : Measure X} {γ : Measure P} [IsProbabilityMeasure μ] [IsProbabilityMeasure γ]
    (F : X × X × P → ℝ) (Fmeas : Measurable F) (Fpos : ∀ z, 0 ≤ F z)
    (K L : X → ℝ) (Kint : Integrable K μ) (Lmeas : Measurable L) (Lpos : ∀ x, 0 ≤ L x)
    (fixed : ∀ r, Integrable (fun z : X × P => F (r,z)) (μ.prod γ) ∧
      (∫ z : X × P, F (r,z) ∂μ.prod γ) ≤ K r)
    (start : ∀ᵐ x ∂μ, L x ≤ ∫ u : X × P, F (u.1,x,u.2) ∂μ.prod γ) :
    Integrable L μ ∧ (∫ x, L x ∂μ) ≤ ∫ r, K r ∂μ := by
  let joint := μ.prod (μ.prod γ)
  have rowI : Integrable (fun r => ∫ z : X × P, F (r,z) ∂μ.prod γ) μ := by
    apply Kint.mono_nonneg Fmeas.stronglyMeasurable.integral_prod_right'.aestronglyMeasurable
    · exact .of_forall fun _ => integral_nonneg (fun _ => Fpos _)
    · exact .of_forall fun r => (fixed r).2
  have allI : Integrable F joint := by
    apply (integrable_prod_iff Fmeas.aestronglyMeasurable).2
    refine ⟨.of_forall fun r => (fixed r).1, ?_⟩
    simpa only [Real.norm_eq_abs, abs_of_nonneg (Fpos _)] using rowI
  let s := fun z : X × X × P => (z.2.1,z.1,z.2.2)
  have ass := measurePreserving_prodAssoc μ μ γ
  have mp : MeasurePreserving s joint joint := ass.comp
    (((Measure.measurePreserving_swap (μ := μ) (ν := μ)).prod (MeasurePreserving.id γ)).comp
      (MeasurePreserving.symm MeasurableEquiv.prodAssoc ass))
  have swapI : Integrable (F ∘ s) joint := mp.integrable_comp_of_integrable allI
  have afterI : Integrable (fun x => ∫ u : X × P, F (u.1,x,u.2) ∂μ.prod γ) μ :=
    swapI.integral_prod_left
  have LI : Integrable L μ := afterI.mono_nonneg Lmeas.aestronglyMeasurable
    (.of_forall Lpos) start
  refine ⟨LI, ?_⟩
  calc
    _ ≤ ∫ x, ∫ u : X × P, F (u.1,x,u.2) ∂μ.prod γ ∂μ := integral_mono_ae LI afterI start
    _ = ∫ z, F (s z) ∂joint := (integral_prod _ swapI).symm
    _ = ∫ z, F z ∂joint := (integral_map mp.measurable.aemeasurable Fmeas.aestronglyMeasurable).symm.trans
      (congrArg (fun m : Measure (X × X × P) => ∫ z, F z ∂m) mp.map_eq)
    _ = ∫ r, ∫ z : X × P, F (r,z) ∂μ.prod γ ∂μ := integral_prod _ allI
    _ ≤ ∫ r, K r ∂μ := integral_mono rowI Kint (fun r => (fixed r).2)

set_option maxRecDepth 12000 in
set_option maxHeartbeats 1800000 in
/-- The conditional conclusion (C.11) of PBPS Proposition C.2 for the actual returned half-turn.
The square is integrable and has the same integral in physical and normalized coordinates. -/
private theorem conditional_affine_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) (y a : E) :
    let actual := ActualHalfTurnReversibility.actual_half_turn_reversible
      hα hαβ hV hH hη (show (β : ℝ)*η ≤ 1 by linarith)
    let H := actual.choose_spec.2.2.2.2.choose_spec.2.2.choose
    let μ := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let n := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
    let d := fun w : E => y + Real.sqrt η • w
    let q := μ.map n
    let wbar := ∫ w, w ∂q
    let ℓ := fun w : E => inner ℝ a (w - wbar)
    let Hℓ := fun x => ∫ t, ℓ (n t) ∂H (y,x)
    let D := fun x => (ℓ (n x) + Hℓ x)^2
    Integrable D μ ∧ Integrable (fun w => (ℓ w + Hℓ (d w))^2) q ∧
      (∫ x, D x ∂μ) = (∫ w, (ℓ w + Hℓ (d w))^2 ∂q) ∧
      (∫ w, (ℓ w + Hℓ (d w))^2 ∂q) ≤ 88 * (β : ℝ)*η*(‖a‖^2 - covarianceBilin q a a) := by
  classical
  intro actual H μ n d q wbar ℓ Hℓ D
  let γ := stdGaussian E
  let P := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
  let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
  have hcap : (β : ℝ)*η ≤ 1 := by linarith
  let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hcap
  let Z := physical.choose
  let f := fun x => ℓ (n x)
  let T := fun (r : E) (z : E × E) => ∫ e, f (Z y r z πt e).1 ∂P
  let A := fun z : E × E × E => (f z.2.1 + T z.1 z.2)^2
  let g := fun w : E => Real.sqrt η • gradient V (d w)
  let k := fun (r w p : E) => -inner ℝ a (wbar + g r) -
    2 * (max (inner ℝ p (g w - g r)) 0)^2 * (inner ℝ a (g w - g r) / ‖g w - g r‖^2)
  let B := fun z : E × E × E => (k z.1 z.2.1 z.2.2)^2
  let Bmean := fun r => ∫ z : E × E, B (r,z) ∂q.prod γ
  let K := fun r => 4 * Bmean (n r)
  have nr : Measurable n := by dsimp [n]; fun_prop
  have dr : Measurable d := by dsimp [d]; fun_prop
  have nz := (Real.sqrt_pos.mpr hη).ne'
  have dn (x : E) : d (n x) = x := by simp [d,n,smul_smul,nz]
  have nm : MeasurePreserving n μ q := ⟨nr,rfl⟩
  obtain ⟨hprob, _, _⟩ := ConditionalGradientCovariance.conditional_gradient_covariance
    hα (by exact_mod_cast hαβ) hV hH hη hsmall y
  let : IsProbabilityMeasure q := hprob
  let : IsProbabilityMeasure μ := Measure.isProbabilityMeasure_of_map n
  let : IsProbabilityMeasure γ := inferInstanceAs (IsProbabilityMeasure (stdGaussian E))
  let : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  let : IsMarkovKernel H := actual.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec.1
  have fM : Measurable f := by dsimp [f,ℓ]; fun_prop
  have tm : Measurable (fun z : E × E × E => T z.1 z.2) := by
    let obs : E × E → ℝ := fun z => f z.1
    have obsM : Measurable obs := fM.comp measurable_fst
    have m := (physical.choose_spec.2.2.2.2.2.1 obs obsM).1
    exact m.comp (((measurable_const.prodMk measurable_fst).prodMk measurable_snd).prodMk measurable_const)
  have am : Measurable A := ((fM.comp measurable_snd.fst).add tm).pow_const 2
  have Gcont : Continuous g := by
    have hgrad := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num : (1 : WithTop ℕ∞) ≤ 2))
    dsimp [g,d]
    fun_prop
  have bm : Measurable B := by dsimp only [B,k]; fun_prop
  have bi := AffineForcingSecondMoment.affine_forcing_second_moment hα
    (by exact_mod_cast hαβ) hV hH hη hsmall y a
  obtain ⟨_, bInt, _, bBound⟩ := bi
  change Integrable B (q.prod (q.prod γ)) at bInt
  change (∫ z, B z ∂q.prod (q.prod γ)) ≤ 22*(β : ℝ)*η*(‖a‖^2-covarianceBilin q a a) at bBound
  have mInt : Integrable Bmean q := bInt.integral_prod_left
  have mm : Measurable Bmean := bm.stronglyMeasurable.integral_prod_right'.measurable
  have Kint : Integrable K μ := (nm.integrable_comp_of_integrable mInt).const_mul 4
  have fKernel : Measurable Hℓ := by
    exact fM.stronglyMeasurable.integral_kernel.measurable.comp (measurable_const.prodMk measurable_id)
  have dm : Measurable D := (fM.add fKernel).pow_const 2
  have fixed (r : E) : Integrable (fun z : E × E => A (r,z)) (μ.prod γ) ∧
      (∫ z : E × E, A (r,z) ∂μ.prod γ) ≤ K r := by
    obtain ⟨hL, bound⟩ := PhysicalAffinePhaseBound.actual_physical_affine_phase_bound
      hα hαβ hV hH hη hcap y (n r) a
    change MemLp (fun z : E × E => f z.1 + T (d (n r)) z) 2 (μ.prod γ) at hL
    change (∫ z : E × E, (f z.1 + T (d (n r)) z)^2 ∂μ.prod γ) ≤ K r at bound
    rw [dn] at hL bound
    exact ⟨hL.integrable_sq, bound⟩
  have start : ∀ᵐ x ∂μ, D x ≤ ∫ u : E × E, A (u.1,x,u.2) ∂μ.prod γ := by
    filter_upwards [ReferenceJensen.actual_affine_reference_jensen hα hαβ hV hH hη hsmall y a]
      with x hx using hx.2.2.2
  obtain ⟨DI, estimate⟩ := integrate_reference_bound A am (fun _ => sq_nonneg _)
    K D Kint dm (fun _ => sq_nonneg _) fixed start
  let R := fun w => (ℓ w + Hℓ (d w))^2
  have rm : Measurable R := by dsimp [R,ℓ]; fun_prop
  have rep : R ∘ n = D := by ext x; dsimp [R,D,Function.comp_def]; rw [dn]
  have rI : Integrable R q := (integrable_map_measure rm.aestronglyMeasurable nr.aemeasurable).2
    (rep ▸ DI : Integrable (R ∘ n) μ)
  have rEq : (∫ w, R w ∂q) = ∫ x, D x ∂μ := by
    change (∫ w, R w ∂μ.map n) = _
    rw [integral_map nr.aemeasurable rm.aestronglyMeasurable]
    exact integral_congr_ae (.of_forall (congrFun rep))
  refine ⟨DI, rI, rEq.symm, rEq.trans_le (estimate.trans ?_)⟩
  calc
    (∫ r, K r ∂μ) = 4 * ∫ r, Bmean r ∂q := by
      dsimp only [K]
      rw [integral_const_mul]
      congr 1
      exact (integral_map nr.aemeasurable mm.aestronglyMeasurable).symm
    _ = 4 * ∫ z, B z ∂q.prod (q.prod γ) := by rw [integral_prod _ bInt]
    _ ≤ _ := by linarith

end
end ConditionalAffineHalfTurn

namespace GlobalAffineMembership
noncomputable section

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped ENNReal NNReal

/-- For a measurable coefficient field with integrable normalized covariance defect,
the centered affine fibre observable belongs to the joint Gibbs L² space.
Its conditional means vanish at every observation and its energy is the integrated
directional covariance. -/
private theorem actual_global_affine_membership
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, α * ‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ β * ‖v‖^2)
    (hη : 0 < η) (a : E → E) (ha : Measurable a) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2))
    let μy := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let normalize := fun y x : E => (Real.sqrt η)⁻¹ • (x-y)
    let q := fun y => (μy y).map (normalize y)
    let wbar := fun y => ∫ w, w ∂q y
    let f := fun z : E × E => inner ℝ (a z.2) (normalize z.2 z.1 - wbar z.2)
    Integrable (fun y => ‖a y‖^2 - covarianceBilin (q y) (a y) (a y)) J.snd →
    Measurable f ∧ MemLp f 2 J ∧ (∀ y, (∫ x, f (x,y) ∂μy y) = 0) ∧
      (∫ z, (f z)^2 ∂J) = (∫ y, covarianceBilin (q y) (a y) (a y) ∂J.snd) ∧
      ∃ R : Kernel E E, IsMarkovKernel R ∧ (∀ y, R y = μy y) ∧
        J.map Prod.swap = J.snd ⊗ₘ R := by
  classical
  let : CompleteSpace E := FiniteDimensional.complete ℝ E
  intro μ J μy normalize q wbar f hdef
  obtain ⟨hZ, hJ, _⟩ := GibbsAugmentation.normalized_augmentation_density
    hα hV (fun x v => (hH x v).1) hη
  have hI : Integrable (fun x => Real.exp (-V x)) (volume : Measure E) :=
    Integrable.of_integral_ne_zero hZ.ne'
  let : IsProbabilityMeasure μ := isProbabilityMeasure_tilted hI
  let : IsProbabilityMeasure J := hJ
  obtain ⟨R, hR, hrow, hcond⟩ :=
    TechnicalLemmas.Probability.GaussianConditionalKernel.exists_tilted_isCondKernel μ hη
  let : IsMarkovKernel R := hR
  have hpost (y : E) : R y = μy y := by
    rw [hrow]
    dsimp only [μ, μy]
    rw [tilted_tilted hI]
    congr 1
    funext x
    simp only [Pi.add_apply]
    ring
  have hdis : J.map Prod.swap = J.snd ⊗ₘ R := by
    simpa only [Measure.fst_map_swap] using hcond.disintegrate.symm
  have hnorm (y : E) : Measurable (normalize y) := by dsimp [normalize]; fun_prop
  have hd (y : E) : q y = (R y).map (normalize y) := by rw [hpost]
  have prob (y : E) : IsProbabilityMeasure (q y) := by
    rw [hd]; exact Measure.isProbabilityMeasure_map (hnorm y).aemeasurable
  have normLp (y : E) : MemLp (normalize y) 2 (R y) := by
    have hx := (TechnicalLemmas.Measure.GaussianConvolutionRegularity.gaussian_convolution_derivatives
      μ (C := 1) hη zero_lt_one).1 y
    have hxR : MemLp (fun x : E => x) 2 (R y) := by simpa only [hrow] using hx.2
    exact (hxR.sub (memLp_const y)).const_smul _
  have idLp (y : E) : MemLp id 2 (q y) := by
    rw [hd]
    exact (memLp_map_measure_iff (g := id) (by fun_prop) (hnorm y).aemeasurable).2 (normLp y)
  have mean (y : E) : wbar y = ∫ x, normalize y x ∂R y := by
    change (∫ w, w ∂q y) = _
    rw [hd]
    exact integral_map (hnorm y).aemeasurable (by fun_prop)
  have hbar : Measurable wbar := by
    rw [funext mean]
    have hn : Measurable (fun z : E × E => normalize z.1 z.2) := by dsimp [normalize]; fun_prop
    exact (hn.stronglyMeasurable.integral_kernel_prod_right' (κ := R)).measurable
  have hf : Measurable f := by dsimp [f, normalize]; fun_prop
  have fibreLp (y : E) : MemLp (fun x => f (x,y)) 2 (R y) :=
    ((normLp y).sub (memLp_const (wbar y))).const_inner (a y)
  have centred (y : E) : (∫ x, f (x,y) ∂μy y) = 0 := by
    rw [← hpost]
    have hn := (normLp y).integrable one_le_two
    change (∫ x, inner ℝ (a y) (normalize y x - wbar y) ∂R y) = 0
    have hsub : Integrable (fun x => normalize y x - wbar y) (R y) := hn.sub (integrable_const _)
    rw [integral_inner hsub, integral_sub hn (integrable_const _)]
    simp [mean y]
  let c := fun y : E => covarianceBilin (q y) (a y) (a y)
  have energy (y : E) : (∫ x, (f (x,y))^2 ∂R y) = c y := by
    let := prob y
    change _ = covarianceBilin (q y) (a y) (a y)
    rw [covarianceBilin_apply (idLp y)]
    change _ = ∫ w, inner ℝ (a y) (w-wbar y) * inner ℝ (a y) (w-wbar y) ∂q y
    conv_rhs => rw [hd y, integral_map (hnorm y).aemeasurable (by fun_prop)]
    simp only [f, pow_two]
  let G := fun z : E × E => (f z.swap)^2
  have hG : Measurable G := (hf.comp measurable_swap).pow_const _
  have hc : Measurable c := by
    rw [← funext energy]
    exact (hG.stronglyMeasurable.integral_kernel_prod_right' (κ := R)).measurable
  let b := α*η/(1+α*η)
  have hb : 0 < b := by dsimp [b]; positivity
  have lower (y : E) : b * ‖a y‖^2 ≤ ‖a y‖^2 - c y :=
    AffineCovarianceDefect.affine_covariance_defect_lower hα hαβ hV hH hη y (a y)
  have ha2 : Integrable (fun y => ‖a y‖^2) J.snd := by
    refine (hdef.const_mul b⁻¹).mono_nonneg ((ha.norm.pow_const 2).aestronglyMeasurable)
      (Filter.Eventually.of_forall fun y => sq_nonneg _) (Filter.Eventually.of_forall fun y => ?_)
    have h := mul_le_mul_of_nonneg_left (lower y) (inv_nonneg.mpr hb.le)
    simpa only [← mul_assoc, inv_mul_cancel₀ hb.ne', one_mul] using h
  have hcI : Integrable c J.snd := by
    refine ha2.mono_nonneg hc.aestronglyMeasurable
      (Filter.Eventually.of_forall fun y => covarianceBilin_self_nonneg _) ?_
    filter_upwards with y
    have h := (mul_nonneg hb.le (sq_nonneg ‖a y‖)).trans (lower y)
    linarith
  have hGI : Integrable G (J.snd ⊗ₘ R) := by
    apply (Measure.integrable_compProd_iff hG.aestronglyMeasurable).2
    refine ⟨Filter.Eventually.of_forall (fun y => (fibreLp y).integrable_sq), ?_⟩
    convert hcI using 1
    funext y
    simpa only [G, Prod.swap_prod_mk, Real.norm_eq_abs, abs_pow, sq_abs] using energy y
  have hswapI : Integrable G (J.map Prod.swap) := hdis ▸ hGI
  have hsq : Integrable (fun z => (f z)^2) J := by
    exact (integrable_map_measure hG.aestronglyMeasurable measurable_swap.aemeasurable).1 hswapI
  refine ⟨hf, (memLp_two_iff_integrable_sq hf.aestronglyMeasurable).2 hsq, centred, ?_,
    R, hR, hpost, hdis⟩
  calc
    (∫ z, (f z)^2 ∂J) = ∫ z, G z ∂J.map Prod.swap :=
      (integral_map measurable_swap.aemeasurable hG.aestronglyMeasurable).symm
    _ = ∫ z, G z ∂J.snd ⊗ₘ R := by rw [hdis]
    _ = ∫ y, c y ∂J.snd := (Measure.integral_compProd hGI).trans
      (integral_congr_ae (Filter.Eventually.of_forall energy))

end
end GlobalAffineMembership

namespace MicroscopicReferenceKernel
noncomputable section

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal
set_option maxRecDepth 12000
set_option maxHeartbeats 1800000

private theorem projection_integral_of_representative
    {E : Type*} [MeasurableSpace E] (J : Measure (E × E)) [IsProbabilityMeasure J]
    (R : Kernel E E) [IsMarkovKernel R] (cond : (J.map Prod.swap).IsCondKernel R)
    (f : E × E → ℝ) (hf : MemLp f 2 J) :
    ∀ᵐ z ∂J, (∫ x, (hf.toLp f) (x,z.2) ∂R z.2) = ∫ x, f (x,z.2) ∂R z.2 := by
  have disint : J.snd ⊗ₘ R = J.map Prod.swap := by
    simpa only [Measure.fst_map_swap] using cond.disintegrate
  have hswap : (fun z : E × E => (hf.toLp f) (z.2,z.1)) =ᵐ[J.snd ⊗ₘ R]
      (fun z => f (z.2,z.1)) := by
    rw [disint]
    change ∀ᵐ z ∂J.map (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E),
      (hf.toLp f) (z.2,z.1) = f (z.2,z.1)
    rw [← (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E).map_ae]
    exact hf.coeFn_toLp
  have fibre := ae_of_ae_map measurable_snd.aemeasurable (Measure.ae_ae_of_ae_compProd hswap)
  filter_upwards [fibre] with z hz
  exact integral_congr_ae hz

/-- The genuine augmented position-observation law. -/
private def augmentedLaw {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    (V : E → ℝ) (η : ℝ) : Measure (E × E) :=
  (((volume : Measure E).tilted (fun x => -V x)).prod (stdGaussian E)).map
    (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2))

section Selectors
variable
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hβη : (β : ℝ)*η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1)

/-- The returned-position half-turn used in the reference Jensen identity. -/
private def referenceKernel : Kernel (E × E) E :=
  (ActualHalfTurnReversibility.actual_half_turn_reversible hα hαβ hV hH hη hβη
  ).choose_spec.2.2.2.2.choose_spec.2.2.choose

/-- The return kernel selected in the actual microscopic block. -/
private def microReturnKernel : Kernel (E × E) E :=
  (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  ).2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose

/-- The physical conditional averaging operator selected in the microscopic block. -/
private def blockOperator : Lp ℝ 2 (augmentedLaw V η) →L[ℝ] Lp ℝ 2 (augmentedLaw V η) :=
  (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  ).2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec.2.2.2.2.2.2.choose_spec.2.2.2.choose_spec.2.2.2.choose

end Selectors

/-- Read the return kernel and microscopic block directly from the original PBPS
construction. The reversible half-turn obtained independently at the trajectory
level gives the same return kernel for each initial position and observation. -/
private theorem actual_microscopic_reference_kernel
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hβη : (β : ℝ)*η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let H := referenceKernel hα hαβ hV hH hη hβη
    let J := augmentedLaw V η
    letI : IsProbabilityMeasure J :=
      (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt).2.choose
    let Hmicro := microReturnKernel hα hαβ hV hH hη hβη ρ hρpos hρlt
    let A := blockOperator hα hαβ hV hH hη hβη ρ hρpos hρlt
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
    let D := Q ∘L A ∘L Q
    let μy := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    Hmicro = H ∧
      (∀ (f : E × E → ℝ) (hf : MemLp f 2 J),
        (∀ᵐ z ∂J, Integrable (fun x => f (x,z.2)) (H (z.2,z.1))) ∧
        (A (hf.toLp f) : E × E → ℝ) =ᵐ[J]
          (fun z => ∫ x, f (x,z.2) ∂H (z.2,z.1))) ∧
      (∀ (f : E × E → ℝ) (hf : MemLp f 2 J),
        (projY (hf.toLp f) : E × E → ℝ) =ᵐ[J]
          (fun z => ∫ x, f (x,z.2) ∂μy z.2)) ∧
      D = A - projY ∧ ∀ g : Lp ℝ 2 J, projY g = 0 → D g = A g := by
  classical
  intro H J Hmicro A projY Q D μy
  let actual := ActualHalfTurnReversibility.actual_half_turn_reversible hα hαβ hV hH hη hβη
  let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure J := micro.2.choose
  let path := micro.2.choose_spec.choose_spec
  let rows := path.2.2.2.2.choose_spec
  let ret := rows.2.2.choose_spec
  let augmented := ret.2.2.2.2.2.2.choose_spec
  let half := augmented.2.2.2.choose_spec
  let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
  have identical : Hmicro = H := by
    apply Kernel.ext
    rintro ⟨y,x⟩
    refine (ret.2.2.1 y x).trans (Eq.trans ?_
      (actual.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec.2.2.1 y x).symm)
    apply Measure.map_congr
    filter_upwards [ret.2.2.2.2.1 y x] with w hw
    obtain ⟨n,v,hstart,hend,hrecord,_,_,harc⟩ := hw.2
    have hother := actual.choose_spec.2.1 y w.1.1 (x,w.1.2) w.2 πt n v hstart hend hrecord
    exact congrArg Prod.fst (harc.trans hother.symm)
  have aData := half.2.2.2.choose_spec
  have reflect := aData.2.2.2.2.2.choose_spec
  have stepData := reflect.2.2.2.2.choose_spec
  have result := stepData.2.2.2.2.2.2.2
  have hD : D = A - projY := result.2.2.1
  refine ⟨identical, ?_, ?_, hD, ?_⟩
  · intro f hf
    rw [← identical]
    exact aData.2.2.1 f hf
  · intro f hf
    let R := path.2.2.2.2.choose
    let : IsMarkovKernel R := rows.1
    have cond : (J.map Prod.swap).IsCondKernel R := ret.2.2.2.2.2.1
    let q := fun y : E => (volume : Measure E).tilted (fun x => -V x - ‖x-y‖^2/(2*η))
    have rq (y : E) : R y = q y := rows.2.1 y
    have eqy (y : E) : q y = μy y :=
      congrArg ((volume : Measure E).tilted)
        (funext fun x : E => by ring : (fun x => -V x - ‖x-y‖^2/(2*η)) =
          (fun x => -(V x + ‖x-y‖^2/(2*η))))
    have proj : (projY (hf.toLp f) : E × E → ℝ) =ᵐ[J]
        (fun z => ∫ x, (hf.toLp f) (x,z.2) ∂q z.2) := reflect.2.2.2.1 (hf.toLp f)
    filter_upwards [proj, projection_integral_of_representative J R cond f hf] with z hz hrep
    rw [rq, eqy] at hrep
    rw [eqy z.2] at hz
    exact hz.trans hrep
  · intro g hg
    rw [hD, sub_apply, hg, sub_zero]

end
end MicroscopicReferenceKernel

namespace GlobalAffineHalfTurn
noncomputable section

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal

private theorem ae_rows {E : Type*} [MeasurableSpace E]
    {J : Measure (E × E)} [IsProbabilityMeasure J] {R : Kernel E E} [IsMarkovKernel R]
    (hswap : J.map Prod.swap = J.snd ⊗ₘ R) {p : E × E → Prop} (hp : ∀ᵐ z ∂J, p z) :
    ∀ᵐ y ∂J.snd, ∀ᵐ x ∂R y, p (x,y) := by
  apply Measure.ae_ae_of_ae_compProd (p := fun z => p z.swap)
  rw [← hswap]
  change ∀ᵐ z ∂J.map (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E), p z.swap
  rwa [← MeasurableEquiv.prodComm.map_ae]

/-- Integrate a fibre bound for any representative of a joint L² class. -/
private theorem norm_sq_of_fibre_bound {E : Type*} [MeasurableSpace E]
    {J : Measure (E × E)} [IsProbabilityMeasure J] {R : Kernel E E} [IsMarkovKernel R]
    (hswap : J.map Prod.swap = J.snd ⊗ₘ R)
    (F : Lp ℝ 2 J) (f : E × E → ℝ) (rep : ⇑F =ᵐ[J] f)
    {g : E → ℝ} (hg : Integrable g J.snd)
    (rows : ∀ y, (∫ x, (f (x,y))^2 ∂R y) ≤ g y) :
    ‖F‖^2 ≤ ∫ y, g y ∂J.snd := by
  let sq := fun z : E × E => (F z.swap)^2
  have hi : Integrable sq (J.snd ⊗ₘ R) := by
    rw [← hswap]
    change Integrable sq (J.map (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E))
    rw [integrable_map_equiv]
    exact (Lp.memLp F).integrable_sq
  have hrow := (Measure.integrable_compProd_iff hi.aestronglyMeasurable).1 hi
  have hs : Integrable (fun y => ∫ x, sq (y,x) ∂R y) J.snd := by
    simpa only [sq, Real.norm_eq_abs, abs_pow, sq_abs] using hrow.2
  calc
    ‖F‖^2 = ∫ z, (F z)^2 ∂J := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      simp only [real_inner_self_eq_norm_sq, Real.norm_eq_abs, sq_abs]
    _ = ∫ z, sq z ∂(J.snd ⊗ₘ R) := by
      rw [← hswap]
      exact (integral_map_equiv (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E) sq).symm
    _ = ∫ y, ∫ x, sq (y,x) ∂R y ∂J.snd := Measure.integral_compProd hi
    _ ≤ _ := by
      apply integral_mono_ae hs hg
      filter_upwards [ae_rows hswap rep] with y he
      exact (integral_congr_ae (he.mono fun x hx => congrArg (fun t : ℝ => t^2) hx)).le.trans (rows y)

/-- Conditional expectation given the observation in the actual joint law. -/
private def observationProjection
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α η : ℝ} (hα : 0 < α) (hV : ContDiff ℝ 2 V)
    (hlower : ∀ x v : E, α*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v) (hη : 0 < η) :
    Lp ℝ 2 (MicroscopicReferenceKernel.augmentedLaw V η) →L[ℝ]
      Lp ℝ 2 (MicroscopicReferenceKernel.augmentedLaw V η) := by
  let J := MicroscopicReferenceKernel.augmentedLaw V η
  let : IsProbabilityMeasure J :=
    (GibbsAugmentation.normalized_augmentation_density hα hV hlower hη).2.1
  exact (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
    ∘L condExpL2 ℝ ℝ measurable_snd.comap_le

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2500000 in
/-- The global assertion of Proposition C.2 for the microscopic block of the
actual PBPS half-turn. Every admissible refresh parameter gives this estimate. -/
private def global_affine_half_turn_statement
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) : Prop :=
    let J := MicroscopicReferenceKernel.augmentedLaw V η
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := observationProjection hα hV (fun x v => (hH x v).1) hη
    let μy := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let n := fun y x : E => (Real.sqrt η)⁻¹ • (x-y)
    let q := fun y => (μy y).map (n y)
    let wbar := fun y => ∫ w, w ∂q y
    ∀ a : E → E, Measurable a →
      let f := fun z : E × E => inner ℝ (a z.2) (n z.2 z.1 - wbar z.2)
      let defect := fun y => ‖a y‖^2 - covarianceBilin (q y) (a y) (a y)
      Integrable defect J.snd →
      ∃ hf : MemLp f 2 J, ∀ (ρ : ℝ) (hρ : 0 < ρ) (hρ' : ρ < 1),
        let A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := MicroscopicReferenceKernel.blockOperator hα hαβ hV hH hη
          (hsmall.trans (by norm_num : (1 : ℝ)/2 ≤ 1)) ρ hρ hρ'
        let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
        let D := Q ∘L A ∘L Q
        let L := hf.toLp f
        projY L = 0 ∧ ‖L + D L‖^2 ≤ 88 * (β : ℝ) * η * ∫ y, defect y ∂J.snd

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2500000 in
private theorem global_affine_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) : global_affine_half_turn_statement hα hαβ hV hH hη hsmall := by
  unfold global_affine_half_turn_statement
  classical
  intro J projY μy n q wbar a ha f defect hdef
  let : IsProbabilityMeasure J :=
    (GibbsAugmentation.normalized_augmentation_density hα hV (fun x v => (hH x v).1) hη).2.1
  obtain ⟨_, hf, centered, _, R, hR, hRy, hswap⟩ :=
    GlobalAffineMembership.actual_global_affine_membership hα hαβ hV hH hη a ha hdef
  refine ⟨hf, ?_⟩
  intro ρ hρ hρ' A Q D L
  let : IsMarkovKernel R := hR
  have hcap : (β : ℝ)*η ≤ 1 := hsmall.trans (by norm_num)
  let H := MicroscopicReferenceKernel.referenceKernel hα hαβ hV hH hη hcap
  obtain ⟨_, action, mean, _, restrict⟩ :=
    MicroscopicReferenceKernel.actual_microscopic_reference_kernel hα hαβ hV hH hη hcap ρ hρ hρ'
  have zero : projY L = 0 := by
    apply Lp.ext
    have mp := mean f hf
    change ⇑(projY L) =ᵐ[J] (fun z => ∫ x, f (x,z.2) ∂μy z.2) at mp
    exact (mp.trans (.of_forall fun z => centered z.2)).trans
      (Lp.coeFn_zero (E := ℝ) (p := 2) (μ := J)).symm
  refine ⟨zero, ?_⟩
  have same : D L = A L := restrict L zero
  rw [same]
  let residual := fun z : E × E => f z + ∫ x, f (x,z.2) ∂H (z.2,z.1)
  have repA := (action f hf).2
  change (A L : E × E → ℝ) =ᵐ[J] (fun z => ∫ x, f (x,z.2) ∂H (z.2,z.1)) at repA
  have rep : ⇑(L + A L) =ᵐ[J] residual :=
    (Lp.coeFn_add L (A L)).trans (hf.coeFn_toLp.add repA)
  have row (y : E) : (∫ x, (residual (x,y))^2 ∂R y) ≤ 88 * (β : ℝ) * η * defect y := by
    have est := ConditionalAffineHalfTurn.conditional_affine_half_turn hα hαβ hV hH hη hsmall y (a y)
    rw [hRy]
    exact est.2.2.1.le.trans est.2.2.2
  rw [← integral_const_mul]
  exact norm_sq_of_fibre_bound (J := J) (R := R) hswap (L + A L) residual rep (hdef.const_mul _) row

end
end GlobalAffineHalfTurn


open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal

noncomputable section

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2500000 in
/-- **PBPS Proposition C.2.** For the returned-position kernel `H` of the actual half-turn
and its averaging operator `A` on the joint law, a centered affine observable is nearly
reversed: conditionally on each observation (C.11), and globally on the microscopic block
`D = (1 - Π_Y) A (1 - Π_Y)` for an observation-dependent measurable direction. -/
theorem actual_affine_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 2)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let Z := (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
      (hsmall.trans one_half_lt_one.le) ρ hρpos hρlt).2.choose_spec.choose
    let μy := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
    let γ := stdGaussian E
    let clocks := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
    let n := fun y x : E => (Real.sqrt η)⁻¹ • (x - y)
    let q := fun y : E => (μy y).map (n y)
    let wbar := fun y : E => ∫ w, w ∂q y
    ∃ (H : Kernel (E × E) E) (A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J),
      IsMarkovKernel H ∧
      (∀ y x : E, H (y, x) = Measure.map
        (fun w : (E × E) × (ℕ → ℝ) => (Z y w.1.1 (x, w.1.2) tπ w.2).1)
        (((μy y).prod γ).prod clocks)) ∧
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (A (hf.toLp f) : E × E → ℝ) =ᵐ[J]
          fun z => ∫ u, f (u, z.2) ∂H (z.2, z.1)) ∧
      (∀ y a : E,
        let ℓ := fun x : E => inner ℝ a (n y x - wbar y)
        let r := fun x : E => ℓ x + ∫ t, ℓ t ∂H (y, x)
        Integrable (fun x => r x ^ 2) (μy y) ∧
        (∫ x, r x ^ 2 ∂μy y) ≤
          88 * (β : ℝ) * η * (‖a‖ ^ 2 - covarianceBilin (q y) a a)) ∧
      ∀ a : E → E, Measurable a →
        let f := fun z : E × E => inner ℝ (a z.2) (n z.2 z.1 - wbar z.2)
        let defect := fun y : E => ‖a y‖ ^ 2 - covarianceBilin (q y) (a y) (a y)
        Integrable defect J.snd →
        ∃ hf : MemLp f 2 J,
          let L := hf.toLp f
          let D := Q ∘L A ∘L Q
          projY L = 0 ∧ ‖L + D L‖ ^ (2 : ℕ) ≤ 88 * (β : ℝ) * η * ∫ y, defect y ∂J.snd := by
  classical
  intro Z μy γ clocks tπ μ J projY Q n q wbar
  have hcap : (β : ℝ) * η ≤ 1 := hsmall.trans one_half_lt_one.le
  let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hcap ρ hρpos hρlt
  let path := micro.2.choose_spec.choose_spec
  let rows := path.2.2.2.2.choose_spec
  let ret := rows.2.2.choose_spec
  let H := MicroscopicReferenceKernel.referenceKernel hα hαβ hV hH hη hcap
  let A := MicroscopicReferenceKernel.blockOperator hα hαβ hV hH hη hcap ρ hρpos hρlt
  obtain ⟨same, action, _, _, _⟩ :=
    MicroscopicReferenceKernel.actual_microscopic_reference_kernel hα hαβ hV hH hη hcap ρ hρpos hρlt
  have eqy (y : E) : (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η)) = μy y :=
    congrArg ((volume : Measure E).tilted) (funext fun x : E => by ring)
  refine ⟨H, A, ?_, ?_, fun f hf => (action f hf).2, ?_, ?_⟩
  · exact Eq.mp (congrArg IsMarkovKernel same) ret.1
  · intro y x
    have h : MicroscopicReferenceKernel.microReturnKernel hα hαβ hV hH hη hcap ρ hρpos hρlt (y, x) =
        Measure.map (fun w : (E × E) × (ℕ → ℝ) => (Z y w.1.1 (x, w.1.2) tπ w.2).1)
          ((((volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))).prod γ).prod
            clocks) := ret.2.2.1 y x
    rw [eqy y, same] at h
    exact h
  · intro y a
    have c := ConditionalAffineHalfTurn.conditional_affine_half_turn hα hαβ hV hH hη hsmall y a
    exact ⟨c.1, c.2.2.1.le.trans c.2.2.2⟩
  · intro a ha f defect hdef
    have g := GlobalAffineHalfTurn.global_affine_half_turn hα hαβ hV hH hη hsmall
    unfold GlobalAffineHalfTurn.global_affine_half_turn_statement at g
    obtain ⟨hf, all⟩ := g a ha hdef
    exact ⟨hf, all ρ hρpos hρlt⟩

end

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineHalfTurn
