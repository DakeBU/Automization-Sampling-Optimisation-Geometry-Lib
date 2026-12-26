import Mathlib.Probability.Kernel.Invariance
import Mathlib.Probability.Kernel.Composition.MeasureComp
import Mathlib.MeasureTheory.Function.LpSeminorm.Basic
import Mathlib.Analysis.SpecialFunctions.Pow.Continuity

/-!
# Convergence in `L^p` on the fibres of an invariant kernel

A measure `μ` is invariant under a kernel `κ` when `∫ κ y A ∂μ = μ A` for every measurable
`A`. Then the average over `y` of the `p`-th moment of a function under `κ y` is its `p`-th
moment under `μ`. Consequently a function in `L^p(μ)` is in `L^p(κ y)` for almost every `y`,
and a sequence converging in `L^p(μ)` has a subsequence converging in `L^p(κ y)` for almost
every `y`. Neither finiteness of `μ` nor `κ y Set.univ = 1` is assumed.

The consumers are the proofs of Lemma C.1 and Lemma C.6 of PBPS (arXiv:2609.06905v1), where
`μ` is the law of `Y₊` and `κ y` the conditional law of `Y₋` given `Y₊ = y`. The paper
states no lemma of this form.
-/

namespace AutoSamplingTheory.TechnicalLemmas.Probability.KernelFibreSubsequence
open MeasureTheory ProbabilityTheory Filter
open scoped ENNReal Topology
noncomputable section

/-- Summable integrals give almost-everywhere convergence to zero. -/
private theorem ae_tendsto_zero_of_tsum_lintegral {X : Type*} [MeasurableSpace X] {μ : Measure X}
    (d : ℕ → X → ℝ≥0∞) (hd : ∀ k, Measurable (d k))
    (hsum : ∑' k, ∫⁻ y, d k y ∂μ ≠ ∞) :
    ∀ᵐ y ∂μ, Tendsto (fun k => d k y) atTop (𝓝 0) := by
  have h1 : ∫⁻ y, ∑' k, d k y ∂μ ≠ ∞ := by
    rw [lintegral_tsum fun k => (hd k).aemeasurable]
    exact hsum
  filter_upwards [ae_lt_top (Measurable.tsum hd) h1] with y hy
  exact ENNReal.tendsto_atTop_zero_of_tsum_ne_top hy.ne

/-- A sequence tending to zero has a subsequence with summable terms. -/
private theorem exists_subseq_tsum_ne_top (c : ℕ → ℝ≥0∞) (hc : Tendsto c atTop (𝓝 0)) :
    ∃ ns : ℕ → ℕ, StrictMono ns ∧ ∑' k, c (ns k) ≠ ∞ := by
  have h (k : ℕ) : ∀ᶠ n in atTop, c n ≤ (2⁻¹ : ℝ≥0∞) ^ k :=
    hc.eventually_le_const (ENNReal.pow_pos (by simp) k)
  obtain ⟨ns, hns, hle⟩ := extraction_forall_of_eventually h
  refine ⟨ns, hns, ne_top_of_le_ne_top ?_ (ENNReal.tsum_le_tsum hle)⟩
  rw [ENNReal.tsum_geometric]
  simp

/-- **Convergence in `L^p` under an invariant measure passes to the fibres of the kernel.**
Let `κ` be a kernel on `X` and `μ` a measure with `μ κ = μ`, and let `0 < p < ∞`. If
`f n → g` in `L^p(μ)`, then every `f n` and `g` belong to `L^p(κ y)` for `μ`-almost every `y`,
and along a subsequence `f (ns k) → g` in `L^p(κ y)` for `μ`-almost every `y`. -/
theorem invariant_kernel_fibre_subsequence
    {X : Type*} [MeasurableSpace X] {μ : Measure X} {κ : Kernel X X} (hκ : κ.Invariant μ)
    {F : Type*} [NormedAddCommGroup F] {p : ℝ≥0∞} (hp0 : p ≠ 0) (hp : p ≠ ∞)
    (f : ℕ → X → F) (g : X → F)
    (hf : ∀ n, MemLp (f n) p μ) (hg : MemLp g p μ)
    (hlim : Tendsto (fun n => eLpNorm (fun x => f n x - g x) p μ) atTop (𝓝 0)) :
    ∃ ns : ℕ → ℕ, StrictMono ns ∧
      ∀ᵐ y ∂μ, (∀ n, MemLp (f n) p (κ y)) ∧ MemLp g p (κ y) ∧
        Tendsto (fun k => eLpNorm (fun x => f (ns k) x - g x) p (κ y)) atTop (𝓝 0) := by
  classical
  set q := p.toReal with hq
  have hq0 : 0 < q := ENNReal.toReal_pos hp0 hp
  -- strongly measurable versions
  let f' : ℕ → X → F := fun n => (hf n).1.mk (f n)
  let g' : X → F := hg.1.mk g
  have hf' (n : ℕ) : StronglyMeasurable (f' n) := (hf n).1.stronglyMeasurable_mk
  have hg' : StronglyMeasurable g' := hg.1.stronglyMeasurable_mk
  have ef (n : ℕ) : f n =ᵐ[μ] f' n := (hf n).1.ae_eq_mk
  have eg : g =ᵐ[μ] g' := hg.1.ae_eq_mk
  -- a property holding `μ`-almost everywhere holds almost everywhere on almost every fibre
  have tr {P : X → Prop} (h : ∀ᵐ x ∂μ, P x) : ∀ᵐ y ∂μ, ∀ᵐ x ∂κ y, P x := by
    apply Measure.ae_ae_of_ae_comp
    rw [hκ.def]
    exact h
  have efib : ∀ᵐ y ∂μ, (∀ n, f n =ᵐ[κ y] f' n) ∧ g =ᵐ[κ y] g' := by
    have h1 : ∀ᵐ x ∂μ, (∀ n, f n x = f' n x) ∧ g x = g' x := by
      filter_upwards [ae_all_iff.mpr ef, eg] with x h1 h2 using ⟨h1, h2⟩
    filter_upwards [tr h1] with y hy
    exact ⟨fun n => hy.mono fun x hx => hx.1 n, hy.mono fun x hx => hx.2⟩
  -- invariance for integrals of nonnegative measurable functions
  have inv (h : X → ℝ≥0∞) (hh : Measurable h) :
      ∫⁻ y, ∫⁻ x, h x ∂κ y ∂μ = ∫⁻ x, h x ∂μ := by
    have h1 := Measure.lintegral_bind (m := μ) (μ := κ) κ.measurable.aemeasurable
      hh.aemeasurable
    rw [← h1, hκ.def]
  -- fibre moments of the differences
  let D : ℕ → X → ℝ≥0∞ := fun n y => ∫⁻ x, ‖f' n x - g' x‖ₑ ^ q ∂κ y
  have mD (n : ℕ) : Measurable fun x => ‖f' n x - g' x‖ₑ ^ q :=
    ((hf' n).sub hg').enorm.pow_const q
  have hD (n : ℕ) : Measurable (D n) := Measurable.lintegral_kernel (mD n)
  have iD (n : ℕ) : ∫⁻ y, D n y ∂μ = eLpNorm (fun x => f n x - g x) p μ ^ q := by
    rw [inv _ (mD n)]
    have e : (fun x => f n x - g x) =ᵐ[μ] fun x => f' n x - g' x := (ef n).sub eg
    rw [eLpNorm_congr_ae e, eLpNorm_eq_lintegral_rpow_enorm_toReal hp0 hp, ← ENNReal.rpow_mul,
      one_div, inv_mul_cancel₀ hq0.ne', ENNReal.rpow_one]
  have lim : Tendsto (fun n => ∫⁻ y, D n y ∂μ) atTop (𝓝 0) := by
    simp only [iD]
    have h := (ENNReal.continuous_rpow_const (y := q)).tendsto 0 |>.comp hlim
    simpa [Function.comp_def, ENNReal.zero_rpow_of_pos hq0] using h
  -- a subsequence along which the fibre moments tend to zero almost everywhere
  obtain ⟨ns, hns, hsum⟩ := exists_subseq_tsum_ne_top _ lim
  have hae := ae_tendsto_zero_of_tsum_lintegral (fun k => D (ns k)) (fun k => hD (ns k)) hsum
  -- finiteness of the fibre moments
  have fin (h : X → F) (hh : StronglyMeasurable h) (hm : eLpNorm h p μ < ∞) :
      ∀ᵐ y ∂μ, MemLp h p (κ y) := by
    have h1 : ∫⁻ y, ∫⁻ x, ‖h x‖ₑ ^ q ∂κ y ∂μ ≠ ∞ := by
      rw [inv _ (hh.enorm.pow_const q)]
      exact (lintegral_rpow_enorm_lt_top_of_eLpNorm_lt_top hp0 hp hm).ne
    filter_upwards [ae_lt_top (Measurable.lintegral_kernel (hh.enorm.pow_const q)) h1] with y hy
    exact ⟨hh.aestronglyMeasurable,
      (eLpNorm_lt_top_iff_lintegral_rpow_enorm_lt_top hp0 hp).mpr hy⟩
  have finf : ∀ᵐ y ∂μ, ∀ n, MemLp (f' n) p (κ y) :=
    ae_all_iff.mpr fun n => fin (f' n) (hf' n) (by
      rw [← eLpNorm_congr_ae (ef n)]
      exact (hf n).2)
  have fing : ∀ᵐ y ∂μ, MemLp g' p (κ y) := fin g' hg' (by
    rw [← eLpNorm_congr_ae eg]
    exact hg.2)
  -- conclusion on the fibres, for the original functions
  refine ⟨ns, hns, ?_⟩
  filter_upwards [efib, finf, fing, hae] with y hy hfy hgy hty
  refine ⟨fun n => (hfy n).ae_eq (hy.1 n).symm, hgy.ae_eq hy.2.symm, ?_⟩
  have e (k : ℕ) : eLpNorm (fun x => f (ns k) x - g x) p (κ y) = D (ns k) y ^ (1 / q) := by
    have e1 : (fun x => f (ns k) x - g x) =ᵐ[κ y] fun x => f' (ns k) x - g' x :=
      (hy.1 (ns k)).sub hy.2
    rw [eLpNorm_congr_ae e1, eLpNorm_eq_lintegral_rpow_enorm_toReal hp0 hp]
  simp only [e]
  have h := (ENNReal.continuous_rpow_const (y := 1 / q)).tendsto 0 |>.comp hty
  simpa [Function.comp_def, ENNReal.zero_rpow_of_pos (inv_pos.mpr hq0)] using h

end
end AutoSamplingTheory.TechnicalLemmas.Probability.KernelFibreSubsequence
