import AutoSamplingTheory.ExampleCases.ProximalBPS.GibbsAugmentation
import AutoSamplingTheory.TechnicalLemmas.Analysis.QuadraticRegularization
import AutoSamplingTheory.TechnicalLemmas.Measure.GaussianConvolutionRegularity
import AutoSamplingTheory.TechnicalLemmas.Probability.GaussianConditionalKernel
import Mathlib.MeasureTheory.Function.LpSeminorm.Prod
import Mathlib.MeasureTheory.Function.L2Space
import Mathlib.Probability.Distributions.Gaussian.Fernique

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingL2

private theorem bounce_bound {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (a p d : E) :
    |2 * (max (inner ℝ p d) 0) ^ 2 * (inner ℝ a d / ‖d‖ ^ 2)| ≤
      2 * ‖a‖ * ‖p‖ ^ 2 * ‖d‖ := by
  by_cases hz : d = 0
  · simp [hz]
  have hm : max (inner ℝ p d) 0 ≤ ‖p‖ * ‖d‖ :=
    max_le (real_inner_le_norm p d) (mul_nonneg (norm_nonneg _) (norm_nonneg _))
  rw [abs_mul, abs_mul, abs_div, abs_of_nonneg (by norm_num : 0 ≤ (2 : ℝ)),
    abs_of_nonneg (sq_nonneg (max (inner ℝ p d) 0)), abs_of_nonneg (sq_nonneg ‖d‖)]
  calc
    _ ≤ 2 * (‖p‖ * ‖d‖) ^ 2 * ((‖a‖ * ‖d‖) / ‖d‖ ^ 2) := by
      exact mul_le_mul
        (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (le_max_right _ _) hm 2) (by norm_num))
        (div_le_div_of_nonneg_right (abs_real_inner_le_norm a d) (sq_nonneg _))
        (div_nonneg (abs_nonneg _) (sq_nonneg _)) (by positivity)
    _ = _ := by field_simp [norm_ne_zero_iff.mpr hz]

/-- The fixed-fibre square-integrability paragraph of Lemma C.3 for the standardized
conditional position and independent Gaussian momentum. -/
theorem affine_forcing_l2
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β η : ℝ} (hα : 0 < α) (hαβ : α ≤ β)
    (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, α * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ β * ‖v‖ ^ 2) (hη : 0 < η) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let γ := stdGaussian E
    let J := Measure.map (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    ∃ R : Kernel E E, IsMarkovKernel R ∧ (J.map Prod.swap).IsCondKernel R ∧
      (∀ y : E, R y = μ.tilted (fun x => -‖x - y‖ ^ 2 / (2 * η))) ∧
      ∀ y wRef a : E,
        let q := (R y).map (fun x => (Real.sqrt η)⁻¹ • (x - y))
        let wbar := ∫ w, w ∂q
        let g := fun w => Real.sqrt η • gradient V (y + Real.sqrt η • w)
        let d := fun w => g w - g wRef
        let b := fun w p => 2 * (max (inner ℝ p (d w)) 0) ^ 2 *
          (inner ℝ a (d w) / ‖d w‖ ^ 2)
        let k := fun z : E × E => -inner ℝ a (wbar + g wRef) - b z.1 z.2
        (∀ w p : E, |b w p| ≤ 2 * ‖a‖ * ‖p‖ ^ 2 * ‖d w‖ ∧
          2 * ‖a‖ * ‖p‖ ^ 2 * ‖d w‖ ≤ 2 * β * η * ‖a‖ * ‖p‖ ^ 2 * ‖w - wRef‖) ∧
        MemLp k 2 (q.prod γ) ∧
        MemLp (fun z : E × E => inner ℝ a (z.1 - wbar)) 2 (q.prod γ) ∧
        MemLp (fun z : E × E => inner ℝ a z.2) 2 (q.prod γ) := by
  classical
  let : CompleteSpace E := FiniteDimensional.complete ℝ E
  intro μ γ J
  have hZ := (GibbsAugmentation.normalized_augmentation_density hα hV (fun x v => (hH x v).1) hη).1
  let : IsProbabilityMeasure μ := isProbabilityMeasure_tilted (Integrable.of_integral_ne_zero hZ.ne')
  obtain ⟨R, hR, hrow, hj⟩ := TechnicalLemmas.Probability.GaussianConditionalKernel.exists_tilted_isCondKernel μ hη
  let : IsMarkovKernel R := hR
  refine ⟨R, hR, hj, hrow, ?_⟩
  intro y wRef a q wbar g d b k
  have hβ : 0 ≤ β := hα.le.trans hαβ
  let B : ℝ≥0 := ⟨β, hβ⟩
  have hLip : LipschitzWith B (gradient V) := by
    simpa using
      (TechnicalLemmas.Analysis.QuadraticRegularization.strongConvexOn_and_lipschitzWith_gradient_add_quadratic
        (m := ⟨α, hα.le⟩) (L := B) (r := 0) hV hH (0 : E)).2
  have hgrad : Continuous (gradient V) := hLip.continuous
  have hg : Continuous g := by dsimp [g]; fun_prop
  have hd : Continuous d := hg.sub continuous_const
  have hscale (w : E) : ‖d w‖ ≤ β * η * ‖w - wRef‖ := by
    have hx : y + Real.sqrt η • w - (y + Real.sqrt η • wRef) = Real.sqrt η • (w - wRef) := by
      rw [smul_sub]; abel
    change ‖Real.sqrt η • gradient V _ - Real.sqrt η • gradient V _‖ ≤ _
    rw [← smul_sub, norm_smul, Real.norm_eq_abs, abs_of_nonneg (Real.sqrt_nonneg _)]
    calc
      _ ≤ Real.sqrt η * (β * ‖y + Real.sqrt η • w - (y + Real.sqrt η • wRef)‖) :=
        mul_le_mul_of_nonneg_left (hLip.norm_sub_le _ _) (Real.sqrt_nonneg _)
      _ = β * (Real.sqrt η) ^ 2 * ‖w - wRef‖ := by
        rw [hx, norm_smul, Real.norm_eq_abs, abs_of_nonneg (Real.sqrt_nonneg _)]; ring
      _ = _ := by rw [Real.sq_sqrt hη.le]
  have hbound (w p : E) : |b w p| ≤ 2 * ‖a‖ * ‖p‖ ^ 2 * ‖d w‖ ∧
      2 * ‖a‖ * ‖p‖ ^ 2 * ‖d w‖ ≤ 2 * β * η * ‖a‖ * ‖p‖ ^ 2 * ‖w - wRef‖ := by
    refine ⟨bounce_bound a p (d w), ?_⟩
    calc
      _ ≤ (2 * ‖a‖ * ‖p‖ ^ 2) * (β * η * ‖w - wRef‖) :=
        mul_le_mul_of_nonneg_left (hscale w) (by positivity)
      _ = _ := by ring
  have hm := (TechnicalLemmas.Measure.GaussianConvolutionRegularity.gaussian_convolution_derivatives
    μ (C := 1) hη zero_lt_one).1 y
  have hX : MemLp (fun x : E => x) 2 (R y) := by simpa only [hrow] using hm.2
  have hnormalize : Measurable (fun x : E => (Real.sqrt η)⁻¹ • (x-y)) := by fun_prop
  let : IsProbabilityMeasure q := Measure.isProbabilityMeasure_map hnormalize.aemeasurable
  have hW : MemLp (fun w : E => w) 2 q := by
    apply (memLp_map_measure_iff (μ := R y) (g := fun w : E => w)
      (by fun_prop) hnormalize.aemeasurable).2
    exact (hX.sub (memLp_const y)).const_smul (Real.sqrt η)⁻¹
  have hmoment2 : Integrable (fun w : E => ‖w - wRef‖ ^ 2) q :=
    (hW.sub (memLp_const wRef)).integrable_norm_pow (p := 2) (by decide)
  have hmoment4 : Integrable (fun p : E => ‖p‖ ^ 4) γ :=
    (IsGaussian.memLp_id (stdGaussian E) 4 (by simp)).integrable_norm_pow (p := 4) (by decide)
  let weight := fun z : E × E => ‖z.1 - wRef‖ * ‖z.2‖ ^ 2
  have hw : MemLp weight 2 (q.prod γ) := by
    refine (memLp_two_iff_integrable_sq (by dsimp [weight]; fun_prop)).2 ?_
    convert hmoment2.mul_prod hmoment4 using 1
    ext z
    dsimp [weight]
    ring
  have hb : MemLp (fun z : E × E => b z.1 z.2) 2 (q.prod γ) := by
    apply (hw.const_mul (2 * β * η * ‖a‖)).mono'
    · apply Measurable.aestronglyMeasurable
      dsimp only [b]
      fun_prop
    · filter_upwards with z
      rw [Real.norm_eq_abs]
      exact ((hbound z.1 z.2).1.trans (hbound z.1 z.2).2).trans_eq (by dsimp [weight]; ring)
  refine ⟨hbound, (memLp_const (-inner ℝ a (wbar + g wRef))).sub hb, ?_, ?_⟩
  · exact ((hW.sub (memLp_const wbar)).const_inner a).comp_fst γ
  · exact ((IsGaussian.memLp_id (stdGaussian E) 2 (by simp)).const_inner a).comp_snd q

end AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingL2
