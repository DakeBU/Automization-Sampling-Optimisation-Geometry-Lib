import AutoSamplingTheory.TechnicalLemmas.Probability.OrderTwoDataProcessing

/-!
# Checks of the data processing inequality of order two

The lift of a start law to position and auxiliary variable keeps the Rényi divergence of order two.
This is the equality (2.18) of arXiv:2609.06905v1. One direction is the lift and the other one is the
projection to the position, so both follow from the data processing inequality.
-/

namespace OrderTwoDataProcessingTest
open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.TechnicalLemmas.Probability
open scoped ENNReal

#print axioms OrderTwoDataProcessing.order_two_data_processing

open Classical in
/-- (2.18): drawing the second variable from a common kernel does not change `D₂`. -/
theorem lifted_start {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y] (ν π : Measure X)
    [IsProbabilityMeasure ν] [IsProbabilityMeasure π] (κ : Kernel X Y) [IsMarkovKernel κ] :
    (if ν ⊗ₘ κ ≪ π ⊗ₘ κ then
        ENNReal.log (∫⁻ a, (ν ⊗ₘ κ).rnDeriv (π ⊗ₘ κ) a ^ 2 ∂(π ⊗ₘ κ)) else (⊤ : EReal)) =
      if ν ≪ π then ENNReal.log (∫⁻ x, ν.rnDeriv π x ^ 2 ∂π) else ⊤ := by
  refine le_antisymm ?_ ?_
  · have h := (OrderTwoDataProcessing.order_two_data_processing ν π (Kernel.id ×ₖ κ)).2
    rwa [← Measure.compProd_eq_comp_prod, ← Measure.compProd_eq_comp_prod] at h
  · have h := (OrderTwoDataProcessing.order_two_data_processing (ν ⊗ₘ κ) (π ⊗ₘ κ)
      (Kernel.deterministic Prod.fst measurable_fst)).2
    rw [Measure.deterministic_comp_eq_map, Measure.deterministic_comp_eq_map] at h
    have e (ρ : Measure X) [IsProbabilityMeasure ρ] : (ρ ⊗ₘ κ).map Prod.fst = ρ := Measure.fst_compProd ρ κ
    rwa [e ν, e π] at h

end OrderTwoDataProcessingTest
