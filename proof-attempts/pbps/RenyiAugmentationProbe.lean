import Mathlib.Probability.Kernel.Composition.RadonNikodym

/-!
# PBPS (2.18): compatibility probe on the project's pinned Mathlib

For the initialization step of arXiv:2609.06905v1, adjoining the same
conditional draw to both input laws leaves the squared density moment
unchanged. The Radon–Nikodym derivative depends only on the retained
coordinate; its first marginal still has the reference input law.

Compare the real-valued integral in
`AcceleratedLogConcave.Probability.rnSquare_integral_compProd` in
`jianfenglu/accelerated-logconcave-sampling` at 813156c7. This independent
extended-nonnegative integral argument uses only pinned Mathlib. A finite
Rényi bound additionally needs the original absolute continuity and finite
moment. Identifying the actual initialized Gaussian joint law is separate.
This anonymous check is not a public Samplinglib declaration or main result.
-/

open MeasureTheory ProbabilityTheory
open scoped ENNReal

example {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    (ν μ : Measure X) [IsProbabilityMeasure ν] [IsProbabilityMeasure μ]
    (K : Kernel X Y) [IsMarkovKernel K] :
    (∫⁻ z, (((ν ⊗ₘ K).rnDeriv (μ ⊗ₘ K)) z) ^ 2 ∂(μ ⊗ₘ K)) =
      ∫⁻ x, (ν.rnDeriv μ x) ^ 2 ∂μ := by
  have first : MeasurePreserving Prod.fst (μ ⊗ₘ K) μ :=
    ⟨measurable_fst, Measure.fst_compProd μ K⟩
  calc
    _ = ∫⁻ z, (ν.rnDeriv μ z.1) ^ 2 ∂(μ ⊗ₘ K) :=
      lintegral_congr_ae ((rnDeriv_measure_compProd_left ν μ K).mono
        (fun z hz => congrArg (fun r : ℝ≥0∞ => r ^ 2) hz))
    _ = _ := first.lintegral_comp ((ν.measurable_rnDeriv μ).pow_const 2)
