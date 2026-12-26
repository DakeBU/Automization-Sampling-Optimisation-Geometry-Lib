import AutoSamplingTheory.TechnicalLemmas.Probability.KernelTotalVariation

/-!
Compatibility check for the measurable postprocessing step `tvAtMost_map`
used in `props_alg` in the public solution of Zhou–Suzuki Theorem 9:
https://prove2.me/submissions/8e171e3d-de4a-4b08-af06-7ae08d91323a .
This is an independent application of Samplinglib's existing Markov-kernel
contraction, not a port of the external proof body or of its full algorithm.
It does not transport query counts or prove a new sampling lower bound.
-/

open MeasureTheory ProbabilityTheory

example {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    (μ ν : Measure X) [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
    (f : X → Y) (hf : Measurable f) {ε : ℝ}
    (h : ∀ s, MeasurableSet s → |μ.real s - ν.real s| ≤ ε) :
    ∀ t, MeasurableSet t → |(μ.map f).real t - (ν.map f).real t| ≤ ε := by
  simpa only [Measure.deterministic_comp_eq_map hf] using
    AutoSamplingTheory.TechnicalLemmas.Probability.KernelTotalVariation.abs_real_comp_sub_le
      μ ν (Kernel.deterministic f hf) h
