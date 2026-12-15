import Mathlib.Analysis.SpecialFunctions.Log.ENNRealLogExp
import Mathlib.MeasureTheory.Integral.MeanInequalities
import Mathlib.MeasureTheory.Measure.Decomposition.RadonNikodym
import Mathlib.Probability.Kernel.Composition.MeasureComp

/-!
# The order-two Rényi divergence does not increase under a Markov kernel

Let `ν ≪ π` and let `κ` be a Markov kernel. The laws `κ ∘ₘ ν` and `κ ∘ₘ π` of one step from `ν` and `π`
satisfy `κ ∘ₘ ν ≪ κ ∘ₘ π`, and the second moment of their density is at most the second moment of the
density of `ν`. This is the data processing inequality for the Rényi divergence of order two. Proximal
BPS uses it to keep a warm start along the whole chain, in the proof of Theorem 4.3 of
arXiv:2609.06905v1.

The proof is by duality and two applications of the Cauchy--Schwarz inequality. The density is
truncated first, so that all quantities are finite.
-/

namespace AutoSamplingTheory.TechnicalLemmas.Probability.OrderTwoDataProcessing

open MeasureTheory ProbabilityTheory
open scoped ENNReal

/-- The Cauchy--Schwarz inequality for nonnegative functions. -/
private theorem cauchy_schwarz {X : Type*} [MeasurableSpace X] (μ : Measure X) {f g : X → ℝ≥0∞}
    (hf : Measurable f) (hg : Measurable g) :
    (∫⁻ x, f x * g x ∂μ) ^ 2 ≤ (∫⁻ x, f x ^ 2 ∂μ) * ∫⁻ x, g x ^ 2 ∂μ := by
  have h := ENNReal.lintegral_mul_le_Lp_mul_Lq μ Real.HolderConjugate.two_two hf.aemeasurable
    hg.aemeasurable
  simp only [ENNReal.rpow_two, Pi.mul_apply] at h
  calc _ ≤ ((∫⁻ x, f x ^ 2 ∂μ) ^ (1 / 2 : ℝ) * (∫⁻ x, g x ^ 2 ∂μ) ^ (1 / 2 : ℝ)) ^ 2 :=
        pow_le_pow_left₀ (by simp) h 2
    _ = _ := by
        rw [mul_pow, ← ENNReal.rpow_two, ← ENNReal.rpow_two, ← ENNReal.rpow_mul, ← ENNReal.rpow_mul]
        norm_num

variable {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]

/-- The bound in duality form: integrating a function against the law after one step. -/
private theorem dual_bound {ν π : Measure X} [IsFiniteMeasure ν] [IsFiniteMeasure π] (h : ν ≪ π)
    (κ : Kernel X Y) [IsMarkovKernel κ] {g : Y → ℝ≥0∞} (hg : Measurable g) :
    (∫⁻ y, g y ∂(κ ∘ₘ ν)) ^ 2 ≤ (∫⁻ x, ν.rnDeriv π x ^ 2 ∂π) * ∫⁻ y, g y ^ 2 ∂(κ ∘ₘ π) := by
  have hm : Measurable fun x => ∫⁻ y, g y ∂κ x := hg.lintegral_kernel
  have e : ∫⁻ y, g y ∂(κ ∘ₘ ν) = ∫⁻ x, ν.rnDeriv π x * ∫⁻ y, g y ∂κ x ∂π := by
    rw [Measure.lintegral_bind κ.aemeasurable hg.aemeasurable]
    exact (lintegral_rnDeriv_mul h hm.aemeasurable).symm
  have hx : ∫⁻ x, (∫⁻ y, g y ∂κ x) ^ 2 ∂π ≤ ∫⁻ y, g y ^ 2 ∂(κ ∘ₘ π) := by
    rw [Measure.lintegral_bind κ.aemeasurable (hg.pow_const 2).aemeasurable]
    refine lintegral_mono fun x => ?_
    simpa using cauchy_schwarz (κ x) hg (measurable_const (a := (1 : ℝ≥0∞)))
  rw [e]
  exact (cauchy_schwarz π (ν.measurable_rnDeriv π) hm).trans (by gcongr)

open Classical in
/-- **Data processing for the Rényi divergence of order two.** One step of a Markov kernel preserves
absolute continuity and does not increase the second moment of the density. Hence it does not
increase `D₂(ν ‖ π) = log ∫ (dν/dπ)² dπ`, which is infinite when `ν` is not absolutely continuous. -/
theorem order_two_data_processing (ν π : Measure X) [IsFiniteMeasure ν] [IsFiniteMeasure π]
    (κ : Kernel X Y) [IsMarkovKernel κ] :
    (ν ≪ π → κ ∘ₘ ν ≪ κ ∘ₘ π ∧
      ∫⁻ y, (κ ∘ₘ ν).rnDeriv (κ ∘ₘ π) y ^ 2 ∂(κ ∘ₘ π) ≤ ∫⁻ x, ν.rnDeriv π x ^ 2 ∂π) ∧
    (if κ ∘ₘ ν ≪ κ ∘ₘ π then
        ENNReal.log (∫⁻ y, (κ ∘ₘ ν).rnDeriv (κ ∘ₘ π) y ^ 2 ∂(κ ∘ₘ π)) else (⊤ : EReal)) ≤
      if ν ≪ π then ENNReal.log (∫⁻ x, ν.rnDeriv π x ^ 2 ∂π) else ⊤ := by
  have key (h : ν ≪ π) : κ ∘ₘ ν ≪ κ ∘ₘ π ∧
      ∫⁻ y, (κ ∘ₘ ν).rnDeriv (κ ∘ₘ π) y ^ 2 ∂(κ ∘ₘ π) ≤ ∫⁻ x, ν.rnDeriv π x ^ 2 ∂π := by
    have hac : κ ∘ₘ ν ≪ κ ∘ₘ π := h.comp_right κ
    refine ⟨hac, ?_⟩
    set ν' := κ ∘ₘ ν
    set π' := κ ∘ₘ π
    have hgm : Measurable (ν'.rnDeriv π') := ν'.measurable_rnDeriv π'
    -- The bound for the truncated density.
    have htrunc (n : ℕ) : ∫⁻ y, min (ν'.rnDeriv π' y) n ^ 2 ∂π' ≤ ∫⁻ x, ν.rnDeriv π x ^ 2 ∂π := by
      let g : Y → ℝ≥0∞ := fun y => min (ν'.rnDeriv π' y) n
      have hg : Measurable g := hgm.min measurable_const
      have hfin : ∫⁻ y, g y ^ 2 ∂π' ≠ ∞ := by
        refine ((lintegral_mono fun y => pow_le_pow_left₀ (by simp) (min_le_right _ _) 2).trans_lt
          (?_ : ∫⁻ _, (n : ℝ≥0∞) ^ 2 ∂π' < ∞)).ne
        rw [lintegral_const]
        exact ENNReal.mul_lt_top (ENNReal.pow_lt_top (ENNReal.natCast_lt_top n)) (measure_lt_top _ _)
      have h1 : ∫⁻ y, g y ^ 2 ∂π' ≤ ∫⁻ y, g y ∂ν' := by
        rw [← lintegral_rnDeriv_mul hac hg.aemeasurable]
        refine lintegral_mono fun y => ?_
        rw [sq]
        gcongr
        exact min_le_left _ _
      have h2 := (pow_le_pow_left₀ (by simp) h1 2).trans (dual_bound h κ hg)
      rcases eq_or_ne (∫⁻ y, g y ^ 2 ∂π') 0 with h0 | h0
      · exact h0.trans_le (by simp)
      · rw [sq] at h2
        exact (ENNReal.mul_le_mul_iff_left h0 hfin).1 h2
    -- Remove the truncation.
    have hlim : ∫⁻ y, ν'.rnDeriv π' y ^ 2 ∂π' = ⨆ n : ℕ, ∫⁻ y, min (ν'.rnDeriv π' y) n ^ 2 ∂π' := by
      rw [← lintegral_iSup (fun n => (hgm.min measurable_const).pow_const 2)
        (fun m n hmn y => pow_le_pow_left₀ (by simp)
          (min_le_min le_rfl (by exact_mod_cast hmn)) 2)]
      refine lintegral_congr fun y => ?_
      rw [← ENNReal.iSup_pow, ← inf_iSup_eq, ENNReal.iSup_natCast, inf_top_eq]
    rw [hlim]
    exact iSup_le htrunc
  refine ⟨key, ?_⟩
  by_cases h : ν ≪ π
  · rw [if_pos h, if_pos (key h).1]
    exact ENNReal.log_le_log_iff.2 (key h).2
  · rw [if_neg h]
    exact le_top

end AutoSamplingTheory.TechnicalLemmas.Probability.OrderTwoDataProcessing
