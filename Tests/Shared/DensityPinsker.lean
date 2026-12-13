import AutoSamplingTheory.TechnicalLemmas.Probability.DensityPinsker

open MeasureTheory InformationTheory Real
open AutoSamplingTheory.TechnicalLemmas.Probability.DensityPinsker

variable {Ω : Type*} [MeasurableSpace Ω] (μ ν : Measure Ω)
  [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
  (hac : μ ≪ ν) (hi : Integrable (llr μ ν) μ)

include hac hi in
example (b : ℝ) (hb : (klDiv μ ν).toReal ≤ b) :
    (∫ x, |(μ.rnDeriv ν x).toReal - 1| ∂ν) ≤ Real.sqrt (2 * b) := by
  exact le_sqrt_of_sq_le ((rnL1_sq_le_two_klDiv μ ν hac hi).trans (by linarith))

include hac hi in
example : ((∫ x, |(μ.rnDeriv ν x).toReal - 1| ∂ν) / 2)^2 ≤ (klDiv μ ν).toReal / 2 := by
  nlinarith only [rnL1_sq_le_two_klDiv μ ν hac hi]
