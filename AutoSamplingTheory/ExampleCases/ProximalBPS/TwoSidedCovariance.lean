import AutoSamplingTheory.TechnicalLemmas.Analysis.GibbsGradientMoment
import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.GibbsLinearCovarianceUpper

/-!
# Two-sided covariance bound

Lemma D.3 of arXiv:2609.06905v1. If the second derivative of the potential `W` lies between `m > 0`
and `L`, then the covariance of the law with density proportional to `exp (-W)` lies between `1 / L`
and `1 / m`. The proof joins the Cramér–Rao lower bound and the variance bound for linear functions.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.TwoSidedCovariance

open MeasureTheory ProbabilityTheory
noncomputable section

/-- Lemma D.3: `L⁻¹ I ≼ Cov(Z) ≼ m⁻¹ I` for `Z ∼ ν ∝ exp (-W)`, written as quadratic forms. -/
theorem two_sided_covariance
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {W : E → ℝ} {m L : ℝ} (hm : 0 < m) (hW : ContDiff ℝ 2 W)
    (hH : ∀ z v : E, m * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ W) z v v ∧
      fderiv ℝ (fderiv ℝ W) z v v ≤ L * ‖v‖ ^ 2) :
    let ν : Measure E := (volume : Measure E).tilted (fun z => -W z)
    let mean : E := ∫ z, z ∂ν
    IsProbabilityMeasure ν ∧ MemLp (fun z : E => z) 2 ν ∧
    ∀ v : E, L⁻¹ * ‖v‖ ^ 2 ≤ ∫ z, inner ℝ v (z - mean) ^ 2 ∂ν ∧
      ∫ z, inner ℝ v (z - mean) ^ 2 ∂ν ≤ m⁻¹ * ‖v‖ ^ 2 := by
  intro ν mean
  -- A bound above the curvature also in dimension zero.
  let M : ℝ := max m L
  have hmM : m ≤ M := le_max_left _ _
  have hM (z v : E) : fderiv ℝ (fderiv ℝ W) z v v ≤ M * ‖v‖ ^ 2 :=
    (hH z v).2.trans (mul_le_mul_of_nonneg_right (le_max_right _ _) (sq_nonneg _))
  obtain ⟨hν, hX, hlow⟩ := TechnicalLemmas.Analysis.GibbsGradientMoment.gibbs_covariance_lower
    (α := ⟨m, hm.le⟩) (β := ⟨M, hm.le.trans hmM⟩) hm hmM hW fun z v => ⟨(hH z v).1, hM z v⟩
  have hX' : MemLp (fun z : E => z) 2 ν := hX
  have hi : Integrable (fun z => Real.exp (-W z)) :=
    TechnicalLemmas.Analysis.StrongConvexGibbsIntegrability.integrable_exp_neg_of_strongConvexOn hm
      (hW.differentiable (by norm_num))
      (TechnicalLemmas.Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower hW
        fun z v => (hH z v).1)
  have hup := TechnicalLemmas.FunctionalInequalities.GibbsLinearCovarianceUpper.gibbs_linear_covariance_upper
    W hW hi (integral_exp_pos hi) m M hm hmM (fun z v => (hH z v).1) hM hX
  have hcov (v : E) : covarianceBilin ν v v = ∫ z, inner ℝ v (z - mean) ^ 2 ∂ν := by
    have hmean : ∫ z, inner ℝ v z ∂ν = inner ℝ v mean :=
      integral_inner (𝕜 := ℝ) (hX'.integrable (by norm_num)) v
    rw [covarianceBilin_self hX, variance_eq_integral (by fun_prop)]
    change ∫ z, (inner ℝ v z - ∫ x, inner ℝ v x ∂ν) ^ 2 ∂ν = _
    rw [hmean]
    simp only [inner_sub_right]
  refine ⟨hν, hX', fun v => ⟨?_, ?_⟩⟩
  · rw [← hcov v]
    rcases eq_or_ne v 0 with rfl | hv
    · simp
    · have hv2 : 0 < ‖v‖ ^ 2 := by positivity
      have hmL : m ≤ L := le_of_mul_le_mul_right ((hH 0 v).1.trans (hH 0 v).2) hv2
      have hML : M = L := max_eq_right hmL
      have h := hlow v
      rw [mul_comm, ← div_eq_mul_inv, ← hML]; exact h
  · rw [← hcov v, mul_comm, ← div_eq_mul_inv]; exact hup v

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.TwoSidedCovariance
