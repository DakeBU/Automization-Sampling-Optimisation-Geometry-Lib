import Mathlib.InformationTheory.KullbackLeibler.Basic
open MeasureTheory InformationTheory

#check (∀ {x : ℝ}, 0 ≤ x → 3 * (x - 1)^2 ≤ 2 * (x + 2) * klFun x)
#check (∀ {x : ℝ}, 0 ≤ x → ∀ t : ℝ,
  2 * t * |x - 1| ≤ 2 * klFun x + t^2 / 3 * (x + 2))
#check (∀ {Ω : Type*} [MeasurableSpace Ω]
    (μ ν : Measure Ω) [IsProbabilityMeasure μ] [IsProbabilityMeasure ν],
    μ ≪ ν → Integrable (llr μ ν) μ →
    (∫ x, |(μ.rnDeriv ν x).toReal - 1| ∂ν)^2 ≤ 2 * (klDiv μ ν).toReal)

