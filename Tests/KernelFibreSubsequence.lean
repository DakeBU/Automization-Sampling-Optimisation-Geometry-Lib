import AutoSamplingTheory.TechnicalLemmas.Probability.KernelFibreSubsequence
import Mathlib.MeasureTheory.Integral.Bochner.Basic

open MeasureTheory ProbabilityTheory Filter
open scoped ENNReal Topology
open AutoSamplingTheory.TechnicalLemmas.Probability.KernelFibreSubsequence

#print axioms invariant_kernel_fibre_subsequence

namespace KernelFibreSubsequenceTest
noncomputable section

variable {X : Type*} [MeasurableSpace X]

/-- The use made of the lemma: for an invariant Markov kernel and real functions converging
in `L²(μ)`, the kernel averages converge along a subsequence for almost every base point. -/
private theorem averages_converge {μ : Measure X} {κ : Kernel X X} [IsMarkovKernel κ]
    (hκ : κ.Invariant μ) (f : ℕ → X → ℝ) (g : X → ℝ)
    (hf : ∀ n, MemLp (f n) 2 μ) (hg : MemLp g 2 μ)
    (hlim : Tendsto (fun n => eLpNorm (fun x => f n x - g x) 2 μ) atTop (𝓝 0)) :
    ∃ ns : ℕ → ℕ, StrictMono ns ∧
      ∀ᵐ y ∂μ, Tendsto (fun k => ∫ x, f (ns k) x ∂κ y) atTop (𝓝 (∫ x, g x ∂κ y)) := by
  obtain ⟨ns, hns, h⟩ :=
    invariant_kernel_fibre_subsequence hκ (by norm_num) (by norm_num) f g hf hg hlim
  refine ⟨ns, hns, h.mono fun y hy => ?_⟩
  obtain ⟨mf, mg, t⟩ := hy
  refine tendsto_integral_of_L1 _ mg.1
    (Eventually.of_forall fun k => (mf (ns k)).integrable (by norm_num)) ?_
  refine tendsto_of_tendsto_of_tendsto_of_le_of_le tendsto_const_nhds t (fun _ => zero_le)
    fun k => ?_
  rw [← eLpNorm_one_eq_lintegral_enorm]
  exact eLpNorm_le_eLpNorm_of_exponent_le (by norm_num) ((mf (ns k)).1.sub mg.1)

/-- A probability measure is invariant under the constant kernel with that value. -/
private theorem const_invariant (μ : Measure X) [IsProbabilityMeasure μ] :
    (Kernel.const X μ).Invariant μ := by
  refine Measure.ext fun s hs => ?_
  rw [Measure.bind_apply hs (Kernel.aemeasurable _)]
  simp

/-- The hypotheses can be met: for the constant kernel the conclusion returns convergence in
`L^p(μ)` itself, along a subsequence, at almost every base point. -/
example (μ : Measure X) [IsProbabilityMeasure μ] (f : ℕ → X → ℝ) (g : X → ℝ)
    (hf : ∀ n, MemLp (f n) 3 μ) (hg : MemLp g 3 μ)
    (hlim : Tendsto (fun n => eLpNorm (fun x => f n x - g x) 3 μ) atTop (𝓝 0)) :
    ∃ ns : ℕ → ℕ, StrictMono ns ∧
      ∀ᵐ _ ∂μ, Tendsto (fun k => eLpNorm (fun x => f (ns k) x - g x) 3 μ) atTop (𝓝 0) := by
  obtain ⟨ns, hns, h⟩ := invariant_kernel_fibre_subsequence (const_invariant μ)
    (by norm_num) (by norm_num) f g hf hg hlim
  exact ⟨ns, hns, h.mono fun y hy => by simpa using hy.2.2⟩

end
end KernelFibreSubsequenceTest
