import AutoSamplingTheory.TechnicalLemmas.Analysis.GibbsGradientMoment
import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.GibbsLinearCovarianceUpper

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.AffineCovarianceDefect

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false

/-- Strong convexity supplies a uniform lower bound on the normalized covariance defect
for every observation, including all real directions in a zero-dimensional fibre. -/
theorem affine_covariance_defect_lower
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
end AutoSamplingTheory.ExampleCases.ProximalBPS.AffineCovarianceDefect
