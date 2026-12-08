/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors' Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use the pinned spelling of the convex mean-value Lipschitz bound. -/
module

public import PaperLib.Probability.MarkovChain.SmallStep.Defs
public import PaperLib.Probability.MarkovChain.SmallStep.UniformReachability
public import Mathlib.Analysis.Calculus.FDeriv.Basic

import Mathlib.Analysis.Calculus.MeanValue
import Mathlib.Analysis.Convex.Integral
import Mathlib.Analysis.Normed.Module.Convex
import Mathlib.Analysis.ODE.DiscreteGronwall
import Mathlib.Probability.Kernel.Composition.IntegralCompProd

/-!
# Norman's $O(\theta)$ Variance Bound for Small-Step Markov Chains

This module establishes Norman's (1972, Theorem 8.1.1) $O(\theta)$ uniform variance bound
(`ProbabilityTheory.norman_variance_bound`) for families of small-step Markov kernels
$\kappa_\theta$ in a separable real Hilbert space $E$:

* Under conditions `(a.2)`, `(b.1)`–`(b.2)`, and `(c)` on measurable invariant subsets
  $I_\theta \subseteq I$ of a closed convex set $I$, the chain states $X_n$ have integrable third
  and second moments, the expected states $\mu_n(x)$ stay in $I$, and the scalar variance
  $\omega_n(x) = \mathbb{E}_x[\|X_n - \mu_n(x)\|^2]$ satisfies $\omega_n(x) \le C \theta$
  uniformly over $x \in I_\theta$ and $n\theta \le T$.

## Main declarations

* `ProbabilityTheory.norman_variance_bound_of_lipschitzOn`: $O(\theta)$ scalar variance bound
  assuming only Lipschitz continuity of $w$ on $I$.
* `ProbabilityTheory.norman_variance_bound`: $O(\theta)$ scalar variance bound and convexity
  invariance of $\mu_n(x)$ under `(b.1)`–`(b.2)`.
-/

public section

noncomputable section

open Filter MeasureTheory Metric ProbabilityTheory Set Topology
open scoped ENNReal InnerProductSpace NNReal

namespace ProbabilityTheory

section VarianceHelpers

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]
  [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E]

private theorem cube_add_le (a b : ℝ) (ha : 0 ≤ a) (hb : 0 ≤ b) :
    (a + b) ^ 3 ≤ 4 * (a ^ 3 + b ^ 3) := by
  have h : 0 ≤ 3 * (a - b) ^ 2 * (a + b) := mul_nonneg (by positivity) (by linarith)
  linarith

private theorem sq_add_le (a b : ℝ) : (a + b) ^ 2 ≤ 2 * a ^ 2 + 2 * b ^ 2 := by
  nlinarith [sq_nonneg (a - b)]

omit [CompleteSpace E] [SecondCountableTopology E] in
private theorem integrable_norm_sub_cube_step {κ : Kernel E E} {θ R : ℝ} (hθ : 0 < θ) {u x : E}
    (h3u : Integrable (fun y ↦ ‖smallStepIncrement θ u y‖ ^ 3) (κ u))
    (hRu : smallStepThirdMoment κ θ u ≤ R) [IsProbabilityMeasure (κ u)] :
    Integrable (fun y ↦ ‖y - x‖ ^ 3) (κ u) ∧
      ∫ y, ‖y - x‖ ^ 3 ∂(κ u) ≤ 4 * (θ ^ 3 * R + ‖u - x‖ ^ 3) := by
  have h3_diff : Integrable (fun y ↦ ‖y - u‖ ^ 3) (κ u) := by
    have hpt : (fun y ↦ ‖y - u‖ ^ 3) = fun y ↦ θ ^ 3 * ‖smallStepIncrement θ u y‖ ^ 3 := by
      funext y
      rw [norm_sub_eq_mul_norm_smallStepIncrement hθ, mul_pow]
    rw [hpt]
    exact h3u.const_mul (θ ^ 3)
  have hpt_le : ∀ y : E, ‖y - x‖ ^ 3 ≤ 4 * (‖y - u‖ ^ 3 + ‖u - x‖ ^ 3) := by
    intro y
    have htri : ‖y - x‖ ≤ ‖y - u‖ + ‖u - x‖ := by
      simpa using norm_sub_le_norm_sub_add_norm_sub y u x
    exact (pow_le_pow_left₀ (norm_nonneg _) htri 3).trans
      (cube_add_le _ _ (norm_nonneg _) (norm_nonneg _))
  have hint : Integrable (fun y ↦ ‖y - x‖ ^ 3) (κ u) := by
    refine ((h3_diff.add (integrable_const (‖u - x‖ ^ 3))).const_mul 4).mono' ?_ ?_
    · exact (by fun_prop : Continuous fun y : E ↦ ‖y - x‖ ^ 3).stronglyMeasurable
        |>.aestronglyMeasurable
    · refine ae_of_all _ fun y ↦ ?_
      simp only [Pi.add_apply]
      rw [Real.norm_of_nonneg (pow_nonneg (norm_nonneg _) 3)]
      exact hpt_le y
  refine ⟨hint, ?_⟩
  have hmono : ∫ y, ‖y - x‖ ^ 3 ∂(κ u) ≤ ∫ y, 4 * (‖y - u‖ ^ 3 + ‖u - x‖ ^ 3) ∂(κ u) :=
    integral_mono hint ((h3_diff.add (integrable_const _)).const_mul 4) hpt_le
  rw [integral_const_mul, integral_add h3_diff (integrable_const _), integral_const] at hmono
  have h3_bound : ∫ y, ‖y - u‖ ^ 3 ∂(κ u) ≤ θ ^ 3 * R := by
    have hpt : (fun y ↦ ‖y - u‖ ^ 3) = fun y ↦ θ ^ 3 * ‖smallStepIncrement θ u y‖ ^ 3 := by
      funext y
      rw [norm_sub_eq_mul_norm_smallStepIncrement hθ, mul_pow]
    rw [hpt, integral_const_mul]
    exact mul_le_mul_of_nonneg_left (by simpa [smallStepThirdMoment_def] using hRu)
      (pow_nonneg hθ.le 3)
  simp only [measureReal_def, measure_univ, ENNReal.toReal_one, one_smul] at hmono
  linarith

private theorem markovChain_integrability_and_mean_mem {I S : Set E} (hI_closed : IsClosed I)
    (hI_conv : Convex ℝ I) (hS_sub : S ⊆ I) (hS_meas : MeasurableSet S)
    {κ : Kernel E E} [IsMarkovKernel κ] (hsupp : ∀ x ∈ S, ∀ᵐ y ∂(κ x), y ∈ S)
    {θ R : ℝ} (hθ : 0 < θ)
    (hc : ∀ x ∈ S, Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x) ∧
      smallStepThirdMoment κ θ x ≤ R)
    {x : E} (hx : x ∈ S) (n : ℕ) :
    Integrable (fun ω ↦ ‖ω n - x‖ ^ 3) (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) ∧
      Integrable (fun ω ↦ ω n) (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) ∧
      Integrable (fun ω ↦ ‖ω n‖ ^ 2)
        (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) ∧
      Integrable (fun ω ↦ ‖ω n - smallStepMean κ n x‖ ^ 2)
        (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ) ∧
      smallStepMean κ n x ∈ I := by
  let P := TauCeti.Probability.markovChainLaw (Measure.dirac x) κ
  have hae_S : ∀ k : ℕ, ∀ᵐ y ∂((κ ^ k) x), y ∈ S :=
    (markovChain_ae_mem_of_pres κ hS_meas hsupp hx).1
  have hae_P : ∀ k : ℕ, ∀ᵐ ω ∂P, ω k ∈ S :=
    (markovChain_ae_mem_of_pres κ hS_meas hsupp hx).2
  have h3 : ∀ k : ℕ, Integrable (fun ω ↦ ‖ω k - x‖ ^ 3) P := by
    intro k
    induction k with
    | zero =>
      have hev : (fun ω : ℕ → E ↦ ‖ω 0 - x‖ ^ 3) =ᵐ[P] fun _ ↦ (0 : ℝ) := by
        filter_upwards [TauCeti.Probability.markovChainLaw_dirac_ae_apply_zero κ x] with ω hω
        simp [hω]
      exact (integrable_const (0 : ℝ)).congr hev.symm
    | succ k ih =>
      have : IsMarkovKernel (κ ^ k) := isMarkovKernel_pow κ k
      let ν_k := (κ ^ k) x
      have hpair_law : P.map (fun ω ↦ (ω k, ω (k + 1))) = ν_k ⊗ₘ κ := by
        rw [TauCeti.Probability.markovChainLaw_map_pair_succ, Measure.markovChainLaw_map_eval,
          Measure.dirac_bind (Kernel.measurable _)]
      have hpair_meas : Measurable fun ω : ℕ → E ↦ (ω k, ω (k + 1)) :=
        (measurable_pi_apply k).prodMk (measurable_pi_apply (k + 1))
      let g : E × E → ℝ := fun p ↦ ‖p.2 - x‖ ^ 3
      have hg_cont : Continuous g := by
        change Continuous fun p : E × E ↦ ‖p.2 - x‖ ^ 3
        fun_prop
      let f_k : E → ℝ := fun u ↦ ‖u - x‖ ^ 3
      have hf_cont : Continuous f_k := by
        dsimp [f_k]
        fun_prop
      have ih_ν : Integrable f_k ν_k := by
        have hmap_k : P.map (fun ω ↦ ω k) = ν_k := by
          rw [Measure.markovChainLaw_map_eval, Measure.dirac_bind (Kernel.measurable _)]
        have ih_map : Integrable f_k (P.map (fun ω : ℕ → E ↦ ω k)) :=
          (integrable_map_measure hf_cont.aestronglyMeasurable
            (measurable_pi_apply k).aemeasurable).2 ih
        rwa [← hmap_k]
      have hg_compProd : Integrable g (ν_k ⊗ₘ κ) := by
        rw [Measure.integrable_compProd_iff hg_cont.stronglyMeasurable.aestronglyMeasurable]
        refine ⟨?_, ?_⟩
        · filter_upwards [hae_S k] with u hu
          exact (integrable_norm_sub_cube_step hθ (hc u hu).1 (hc u hu).2).1
        · have hmeas_int : AEStronglyMeasurable (fun u ↦ ∫ y, ‖g (u, y)‖ ∂(κ u)) ν_k := by
            have hfn : (fun u ↦ ∫ y, ‖g (u, y)‖ ∂(κ u)) =
                fun u ↦ ∫ y, ‖y - x‖ ^ 3 ∂(κ u) := by
              funext u
              congr 1
              funext y
              exact Real.norm_of_nonneg (pow_nonneg (norm_nonneg _) 3)
            rw [hfn]
            exact (by fun_prop : Continuous fun y : E ↦ ‖y - x‖ ^ 3).stronglyMeasurable
              |>.integral_kernel.aestronglyMeasurable
          refine ((integrable_const (4 * (θ ^ 3 * R))).add (ih_ν.const_mul 4)).mono'
              hmeas_int ?_
          filter_upwards [hae_S k] with u hu
          have h_nonneg : 0 ≤ ∫ y, ‖g (u, y)‖ ∂(κ u) := integral_nonneg fun _ ↦ norm_nonneg _
          rw [Real.norm_of_nonneg h_nonneg]
          have hbd := (integrable_norm_sub_cube_step (x := x) hθ (hc u hu).1 (hc u hu).2).2
          have heq_norm : ∫ y, ‖g (u, y)‖ ∂(κ u) = ∫ y, ‖y - x‖ ^ 3 ∂(κ u) := by
            congr 1
            funext y
            exact Real.norm_of_nonneg (pow_nonneg (norm_nonneg _) 3)
          rw [heq_norm]
          simp only [Pi.add_apply]
          linarith
      rw [← hpair_law] at hg_compProd
      exact (integrable_map_measure hg_cont.stronglyMeasurable.aestronglyMeasurable
        hpair_meas.aemeasurable).1 hg_compProd
  have h3_n := h3 n
  have hω_meas : Measurable (fun ω : ℕ → E ↦ ω n) := measurable_pi_apply n
  have h1_diff : Integrable (fun ω ↦ ω n - x) P := by
    refine ((integrable_const (1 : ℝ)).add h3_n).mono'
      (hω_meas.sub measurable_const).aestronglyMeasurable ?_
    refine ae_of_all _ fun ω ↦ ?_
    simp only [Pi.add_apply]
    rcases le_or_gt ‖ω n - x‖ 1 with h | h
    · linarith [pow_nonneg (norm_nonneg (ω n - x)) 3]
    · nlinarith [sq_nonneg ‖ω n - x‖]
  have h1 : Integrable (fun ω ↦ ω n) P := by
    have hsum := h1_diff.add (integrable_const x)
    refine hsum.congr (ae_of_all _ fun ω ↦ ?_)
    simp
  have h2_diff : Integrable (fun ω ↦ ‖ω n - x‖ ^ 2) P := by
    refine ((integrable_const (1 : ℝ)).add h3_n).mono' ?_ ?_
    · exact (continuous_norm.pow 2).comp_aestronglyMeasurable
        (hω_meas.sub measurable_const).aestronglyMeasurable
    · refine ae_of_all _ fun ω ↦ ?_
      simp only [Pi.add_apply]
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      rcases le_or_gt ‖ω n - x‖ 1 with h | h
      · have : ‖ω n - x‖ ^ 2 ≤ 1 := by nlinarith [norm_nonneg (ω n - x)]
        linarith [pow_nonneg (norm_nonneg (ω n - x)) 3]
      · nlinarith [sq_nonneg ‖ω n - x‖]
  have h2 : Integrable (fun ω ↦ ‖ω n‖ ^ 2) P := by
    refine ((h2_diff.const_mul 2).add (integrable_const (2 * ‖x‖ ^ 2))).mono' ?_ ?_
    · exact (continuous_norm.pow 2).comp_aestronglyMeasurable hω_meas.aestronglyMeasurable
    · refine ae_of_all _ fun ω ↦ ?_
      simp only [Pi.add_apply]
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have htri : ‖ω n‖ ≤ ‖ω n - x‖ + ‖x‖ := by
        calc
          ‖ω n‖ = ‖(ω n - x) + x‖ := by abel_nf
          _ ≤ ‖ω n - x‖ + ‖x‖ := norm_add_le _ _
      exact (pow_le_pow_left₀ (norm_nonneg _) htri 2).trans (sq_add_le _ _)
  have hvar : Integrable (fun ω ↦ ‖ω n - smallStepMean κ n x‖ ^ 2) P := by
    refine ((h2.const_mul 2).add
        (integrable_const (2 * ‖smallStepMean κ n x‖ ^ 2))).mono' ?_ ?_
    · exact (continuous_norm.pow 2).comp_aestronglyMeasurable
        (hω_meas.sub measurable_const).aestronglyMeasurable
    · refine ae_of_all _ fun ω ↦ ?_
      simp only [Pi.add_apply]
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have htri : ‖ω n - smallStepMean κ n x‖ ≤ ‖ω n‖ + ‖smallStepMean κ n x‖ := norm_sub_le _ _
      exact (pow_le_pow_left₀ (norm_nonneg _) htri 2).trans (sq_add_le _ _)
  have hmean_mem : smallStepMean κ n x ∈ I := by
    rw [smallStepMean_def]
    refine Convex.integral_mem hI_conv hI_closed ?_ h1
    filter_upwards [hae_P n] with ω hω
    exact hS_sub hω
  exact ⟨h3_n, h1, h2, hvar, hmean_mem⟩

private theorem one_step_variance_recurrence {I S : Set E} (hI_closed : IsClosed I)
    (hI_conv : Convex ℝ I) (hS_sub : S ⊆ I) (hS_meas : MeasurableSet S)
    {κ : Kernel E E} [IsMarkovKernel κ] (hsupp : ∀ x ∈ S, ∀ᵐ y ∂(κ x), y ∈ S)
    {w : E → E} {B : ℝ≥0} (hw_lip : LipschitzOnWith B w I)
    {θ K_w R : ℝ} (hθ_pos : 0 < θ) (hθ_le : θ ≤ 1)
    (ha2 : ∀ x ∈ S, ‖smallStepDrift κ θ x - w x‖ ≤ K_w * θ)
    (hc : ∀ x ∈ S, Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ x) ∧
      smallStepThirdMoment κ θ x ≤ R)
    {x : E} (hx : x ∈ S) (n : ℕ) :
    let α₁ : ℝ := 1 + 4 * (B : ℝ) + 2 * (B : ℝ) ^ 2
    let β₀ : ℝ := 2 * K_w ^ 2 + R ^ (2 / 3 : ℝ)
    smallStepVar κ (n + 1) x ≤ (1 + α₁ * θ) * smallStepVar κ n x + β₀ * θ ^ 2 := by
  intro α₁ β₀
  have : IsMarkovKernel (κ ^ n) := isMarkovKernel_pow κ n
  let P := TauCeti.Probability.markovChainLaw (Measure.dirac x) κ
  let ν_n := (κ ^ n) x
  have hP_n := markovChain_integrability_and_mean_mem hI_closed hI_conv hS_sub hS_meas
    hsupp hθ_pos hc hx n
  have hP_succ := markovChain_integrability_and_mean_mem hI_closed hI_conv hS_sub hS_meas
    hsupp hθ_pos hc hx (n + 1)
  rcases hP_n with ⟨_, _, _, hvar_n, hm_mem⟩
  rcases hP_succ with ⟨_, h1_succ, h2_succ, _, _⟩
  set m := smallStepMean κ n x
  have h_min : smallStepVar κ (n + 1) x ≤ ∫ ω, ‖ω (n + 1) - (m + θ • w m)‖ ^ 2 ∂P :=
    smallStepVar_le_integral_norm_sub_sq h1_succ h2_succ (m + θ • w m)
  have hpair_law : P.map (fun ω ↦ (ω n, ω (n + 1))) = ν_n ⊗ₘ κ := by
    rw [TauCeti.Probability.markovChainLaw_map_pair_succ, Measure.markovChainLaw_map_eval,
      Measure.dirac_bind (Kernel.measurable _)]
  have hpair_meas : Measurable fun ω : ℕ → E ↦ (ω n, ω (n + 1)) :=
    (measurable_pi_apply n).prodMk (measurable_pi_apply (n + 1))
  let F : E × E → ℝ := fun p ↦ ‖p.2 - (m + θ • w m)‖ ^ 2
  have hF_cont : Continuous F := by
    change Continuous fun p : E × E ↦ ‖p.2 - (m + θ • w m)‖ ^ 2
    fun_prop
  have h2_succ_c : Integrable (fun ω ↦ ‖ω (n + 1) - (m + θ • w m)‖ ^ 2) P := by
    refine ((h2_succ.const_mul 2).add
        (integrable_const (2 * ‖m + θ • w m‖ ^ 2))).mono' ?_ ?_
    · exact (continuous_norm.pow 2).comp_aestronglyMeasurable
        ((measurable_pi_apply (n + 1)).sub measurable_const).aestronglyMeasurable
    · refine ae_of_all _ fun ω ↦ ?_
      simp only [Pi.add_apply]
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact (pow_le_pow_left₀ (norm_nonneg _) (norm_sub_le _ _) 2).trans (sq_add_le _ _)
  have hF_int : Integrable F (ν_n ⊗ₘ κ) := by
    rw [← hpair_law]
    exact (integrable_map_measure hF_cont.stronglyMeasurable.aestronglyMeasurable
      hpair_meas.aemeasurable).2 h2_succ_c
  have hF_eq : ∫ ω, ‖ω (n + 1) - (m + θ • w m)‖ ^ 2 ∂P =
      ∫ u, ∫ y, ‖y - (m + θ • w m)‖ ^ 2 ∂(κ u) ∂ν_n := by
    calc
      ∫ ω, ‖ω (n + 1) - (m + θ • w m)‖ ^ 2 ∂P
          = ∫ p, F p ∂(P.map (fun ω ↦ (ω n, ω (n + 1)))) := by
            rw [integral_map hpair_meas.aemeasurable
              hF_cont.stronglyMeasurable.aestronglyMeasurable]
      _ = ∫ p, F p ∂(ν_n ⊗ₘ κ) := by rw [hpair_law]
      _ = ∫ u, ∫ y, ‖y - (m + θ • w m)‖ ^ 2 ∂(κ u) ∂ν_n := Measure.integral_compProd hF_int
  have hae_S : ∀ᵐ u ∂ν_n, u ∈ S := (markovChain_ae_mem_of_pres κ hS_meas hsupp hx).1 n
  have hmap_n : P.map (fun ω ↦ ω n) = ν_n := by
    rw [Measure.markovChainLaw_map_eval, Measure.dirac_bind (Kernel.measurable _)]
  let f_var : E → ℝ := fun u ↦ ‖u - m‖ ^ 2
  have hf_var_cont : Continuous f_var := by
    dsimp [f_var]
    fun_prop
  have hvar_ν : ∫ u, f_var u ∂ν_n = smallStepVar κ n x := by
    have hv_eq : ∫ u, f_var u ∂(P.map (fun ω : ℕ → E ↦ ω n)) = ∫ ω, f_var (ω n) ∂P :=
      integral_map (measurable_pi_apply n).aemeasurable hf_var_cont.aestronglyMeasurable
    rw [smallStepVar_def, ← hmap_n]
    simpa [f_var, m] using hv_eq
  have hvar_int_ν : Integrable f_var ν_n := by
    have hv_map : Integrable f_var (P.map (fun ω : ℕ → E ↦ ω n)) :=
      (integrable_map_measure hf_var_cont.aestronglyMeasurable
        (measurable_pi_apply n).aemeasurable).2 hvar_n
    rwa [← hmap_n]
  have h_inner_bound : ∀ᵐ u ∂ν_n,
      ∫ y, ‖y - (m + θ • w m)‖ ^ 2 ∂(κ u) ≤
        (1 + α₁ * θ) * ‖u - m‖ ^ 2 + β₀ * θ ^ 2 := by
    filter_upwards [hae_S] with u hu
    rcases hc u hu with ⟨h3u, hRu⟩
    have h1u : Integrable (smallStepIncrement θ u) (κ u) := integrable_smallStepIncrement h3u
    have h2u : Integrable (fun y ↦ ‖smallStepIncrement θ u y‖ ^ 2) (κ u) :=
      integrable_norm_sq_smallStepIncrement h3u
    let D : E := (u - m) + θ • (w u - w m) + θ • (smallStepDrift κ θ u - w u)
    have hsplit : (fun y ↦ ‖y - (m + θ • w m)‖ ^ 2) =
        fun y ↦ ‖D + θ • (smallStepIncrement θ u y - smallStepDrift κ θ u)‖ ^ 2 := by
      funext y
      have hy_eq : y = u + θ • smallStepIncrement θ u y :=
        (add_smul_smallStepIncrement hθ_pos.ne' u y).symm
      have heq : y - (m + θ • w m) =
          D + θ • (smallStepIncrement θ u y - smallStepDrift κ θ u) := by
        calc
          y - (m + θ • w m) = (u + θ • smallStepIncrement θ u y) - (m + θ • w m) := by
              conv_lhs => rw [hy_eq]
          _ = D + θ • (smallStepIncrement θ u y - smallStepDrift κ θ u) := by
              dsimp [D]
              simp only [smul_sub]
              abel
      rw [heq]
    rw [hsplit, integral_const_add_smallStepIncrement_sub_drift_sq h1u h2u D]
    have hcentered : θ ^ 2 * ∫ y, ‖smallStepIncrement θ u y - smallStepDrift κ θ u‖ ^ 2 ∂(κ u) ≤
        θ ^ 2 * R ^ (2 / 3 : ℝ) :=
      mul_le_mul_of_nonneg_left (integral_norm_sub_smallStepDrift_sq_le h3u hRu) (sq_nonneg θ)
    have hD_norm : ‖D‖ ≤ (1 + (B : ℝ) * θ) * ‖u - m‖ + K_w * θ ^ 2 := by
      have hlip_um : ‖w u - w m‖ ≤ (B : ℝ) * ‖u - m‖ := by
        simpa [dist_eq_norm] using hw_lip.dist_le_mul u (hS_sub hu) m hm_mem
      have hdrift_u : ‖smallStepDrift κ θ u - w u‖ ≤ K_w * θ := ha2 u hu
      have htri : ‖D‖ ≤ ‖(u - m) + θ • (w u - w m)‖ + ‖θ • (smallStepDrift κ θ u - w u)‖ :=
        norm_add_le _ _
      have h1 : ‖(u - m) + θ • (w u - w m)‖ ≤ (1 + (B : ℝ) * θ) * ‖u - m‖ := by
        calc
          ‖(u - m) + θ • (w u - w m)‖ ≤ ‖u - m‖ + ‖θ • (w u - w m)‖ := norm_add_le _ _
          _ = ‖u - m‖ + θ * ‖w u - w m‖ := by
              rw [norm_smul, Real.norm_of_nonneg hθ_pos.le]
          _ ≤ ‖u - m‖ + θ * ((B : ℝ) * ‖u - m‖) := by gcongr
          _ = (1 + (B : ℝ) * θ) * ‖u - m‖ := by ring
      have h2 : ‖θ • (smallStepDrift κ θ u - w u)‖ ≤ K_w * θ ^ 2 := by
        rw [norm_smul, Real.norm_of_nonneg hθ_pos.le]
        calc
          θ * ‖smallStepDrift κ θ u - w u‖ ≤ θ * (K_w * θ) :=
              mul_le_mul_of_nonneg_left hdrift_u hθ_pos.le
          _ = K_w * θ ^ 2 := by ring
      linarith
    have hD_sq : ‖D‖ ^ 2 ≤
        (1 + θ) * ((1 + (B : ℝ) * θ) * ‖u - m‖) ^ 2 + (1 + θ⁻¹) * (K_w * θ ^ 2) ^ 2 := by
      set a := (1 + (B : ℝ) * θ) * ‖u - m‖
      set b := K_w * θ ^ 2
      have hD_sq1 : ‖D‖ ^ 2 ≤ (a + b) ^ 2 := pow_le_pow_left₀ (norm_nonneg _) hD_norm 2
      have hcross : 2 * a * b ≤ θ * a ^ 2 + θ⁻¹ * b ^ 2 := by
        have hsq : 0 ≤ (θ * a - b) ^ 2 := sq_nonneg _
        have hmul : θ * (2 * a * b) ≤ θ * (θ * a ^ 2 + θ⁻¹ * b ^ 2) := by
          have heq : θ * (θ * a ^ 2 + θ⁻¹ * b ^ 2) - θ * (2 * a * b) = (θ * a - b) ^ 2 := by
            field_simp [hθ_pos.ne']
            ring
          linarith
        exact le_of_mul_le_mul_left hmul hθ_pos
      linarith
    have hcoeff1 : (1 + θ) * (1 + (B : ℝ) * θ) ^ 2 ≤ 1 + α₁ * θ := by
      have hpoly : (1 + θ) * (1 + (B : ℝ) * θ) ^ 2 =
          1 + (1 + 2 * (B : ℝ)) * θ + (2 * (B : ℝ) + (B : ℝ) ^ 2) * θ ^ 2 +
            (B : ℝ) ^ 2 * θ ^ 3 := by ring
      have hθ2 : θ ^ 2 ≤ θ := by nlinarith
      have hθ3 : θ ^ 3 ≤ θ := by nlinarith
      have hB0 : 0 ≤ (B : ℝ) := B.coe_nonneg
      nlinarith [sq_nonneg (B : ℝ)]
    have hcoeff2 : (1 + θ⁻¹) * (K_w * θ ^ 2) ^ 2 ≤ 2 * K_w ^ 2 * θ ^ 2 := by
      have hstep1 : (1 + θ⁻¹) * (K_w * θ ^ 2) ^ 2 = K_w ^ 2 * (θ ^ 4 + θ ^ 3) := by
        field_simp [hθ_pos.ne']
      have hθsq1 : θ ^ 2 ≤ 1 := by nlinarith
      have h1 : θ ^ 4 ≤ θ ^ 2 := by nlinarith [sq_nonneg θ]
      have h2 : θ ^ 3 ≤ θ ^ 2 := by nlinarith [sq_nonneg θ]
      have h3 : K_w ^ 2 * (θ ^ 4 + θ ^ 3) ≤ K_w ^ 2 * (2 * θ ^ 2) :=
        mul_le_mul_of_nonneg_left (by linarith) (sq_nonneg K_w)
      linarith
    have hterm1 : (1 + θ) * ((1 + (B : ℝ) * θ) * ‖u - m‖) ^ 2 ≤
        (1 + α₁ * θ) * ‖u - m‖ ^ 2 := by
      rw [mul_pow, ← mul_assoc]
      exact mul_le_mul_of_nonneg_right hcoeff1 (sq_nonneg _)
    calc
      ‖D‖ ^ 2 + θ ^ 2 * ∫ y, ‖smallStepIncrement θ u y - smallStepDrift κ θ u‖ ^ 2 ∂(κ u)
          ≤ (1 + α₁ * θ) * ‖u - m‖ ^ 2 + 2 * K_w ^ 2 * θ ^ 2 + θ ^ 2 * R ^ (2 / 3 : ℝ) := by
            linarith [hD_sq, hterm1, hcoeff2, hcentered]
      _ = (1 + α₁ * θ) * ‖u - m‖ ^ 2 + β₀ * θ ^ 2 := by
            dsimp [β₀]
            ring
  have hRHS_int : Integrable (fun u ↦ (1 + α₁ * θ) * f_var u + β₀ * θ ^ 2) ν_n :=
    (hvar_int_ν.const_mul (1 + α₁ * θ)).add (integrable_const _)
  have hLHS_int : Integrable (fun u ↦ ∫ y, ‖y - (m + θ • w m)‖ ^ 2 ∂(κ u)) ν_n := by
    simpa [F] using hF_int.integral_compProd
  have hint_mono : ∫ u, ∫ y, ‖y - (m + θ • w m)‖ ^ 2 ∂(κ u) ∂ν_n ≤
      ∫ u, ((1 + α₁ * θ) * f_var u + β₀ * θ ^ 2) ∂ν_n :=
    integral_mono_ae hLHS_int hRHS_int h_inner_bound
  rw [integral_add (hvar_int_ν.const_mul (1 + α₁ * θ)) (integrable_const _),
    integral_const_mul, integral_const, hvar_ν] at hint_mono
  simp only [measureReal_def, measure_univ, ENNReal.toReal_one, one_smul] at hint_mono
  exact h_min.trans (hF_eq.trans_le hint_mono)

end VarianceHelpers

section VarianceTheorem

private theorem le_exp_of_recurrence {a : ℕ → ℝ} {α β : ℝ} (ha0 : 0 ≤ a 0)
    (hα : 0 ≤ α) (hβ : 0 ≤ β) (hrec : ∀ k, a (k + 1) ≤ (1 + α) * a k + β) (n : ℕ) :
    a n ≤ (a 0 + (n : ℝ) * β) * Real.exp ((n : ℝ) * α) := by
  have h := discrete_gronwall (u := a) (c := fun _ ↦ α) (b := fun _ ↦ β) (n₀ := 0)
    ha0 (fun k _ ↦ hrec k) (fun _ _ ↦ hα) (fun _ _ ↦ hβ) (Nat.zero_le n)
  simpa [Finset.sum_const, nsmul_eq_mul] using h

/-- **Norman's Variance Bound (Lipschitz drift version)**: under drift approximation `(a.2)`,
Lipschitz continuity of $w$ on $I$, and third-moment bound `(c)` for Markov kernels
$\kappa_\theta$ ($\theta \in J$) preserving measurable sets $I_\theta \subseteq I$, the scalar
variance $\omega_n(x)$ satisfies $\omega_n(x) \le C \theta$ uniformly in $x \in I_\theta$ and
$n\theta \le T$, with $\mu_n(x) \in I$. -/
theorem norman_variance_bound_of_lipschitzOn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]
    [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E]
    (J : Set ℝ) (hJ_sub : J ⊆ Set.Ioi 0)
    (I : Set E) (hI_closed : IsClosed I) (hI_conv : Convex ℝ I)
    (I_θ : ℝ → Set E) (hIθ_sub : ∀ θ ∈ J, I_θ θ ⊆ I)
    (hIθ_meas : ∀ θ ∈ J, MeasurableSet (I_θ θ))
    (κ : ℝ → Kernel E E) [∀ θ, IsMarkovKernel (κ θ)]
    (hκ_supp : ∀ θ ∈ J, ∀ x ∈ I_θ θ, ∀ᵐ y ∂(κ θ x), y ∈ I_θ θ)
    (w : E → E) {B : ℝ≥0} (hw_lip : LipschitzOnWith B w I)
    (ha2 : ∃ K_w ≥ 0, ∃ θ_w > 0, ∀ θ ∈ J, θ < θ_w → ∀ x ∈ I_θ θ,
      ‖smallStepDrift (κ θ) θ x - w x‖ ≤ K_w * θ)
    (hc : ∃ R : ℝ, ∃ θ_c > 0, ∀ θ ∈ J, θ < θ_c → ∀ x ∈ I_θ θ,
      Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ θ x) ∧
        smallStepThirdMoment (κ θ) θ x ≤ R)
    (T : ℝ) (hT : 0 ≤ T) :
    ∃ C ≥ 0, ∃ θ₀ > 0, ∀ θ ∈ J, θ < θ₀ → ∀ x ∈ I_θ θ, ∀ n : ℕ, (n : ℝ) * θ ≤ T →
      Integrable (fun ω ↦ ω n) (TauCeti.Probability.markovChainLaw (Measure.dirac x) (κ θ)) ∧
        Integrable (fun ω ↦ ‖ω n - smallStepMean (κ θ) n x‖ ^ 2)
          (TauCeti.Probability.markovChainLaw (Measure.dirac x) (κ θ)) ∧
        smallStepMean (κ θ) n x ∈ I ∧
        smallStepVar (κ θ) n x ≤ C * θ := by
  obtain ⟨K_w, _, θ_w, hθw, ha2'⟩ := ha2
  obtain ⟨R, θ_c, hθc, hc'⟩ := hc
  let α₁ : ℝ := 1 + 4 * (B : ℝ) + 2 * (B : ℝ) ^ 2
  let β₀ : ℝ := 2 * K_w ^ 2 + max R 0 ^ (2 / 3 : ℝ)
  let C : ℝ := T * β₀ * Real.exp (T * α₁)
  have hα₁ : 0 ≤ α₁ := by positivity
  have hβ₀ : 0 ≤ β₀ := by positivity
  have hC : 0 ≤ C := by positivity
  refine ⟨C, hC, min 1 (min θ_w θ_c), lt_min zero_lt_one (lt_min hθw hθc), ?_⟩
  intro θ hθJ hθ_lt x hx n hnT
  have hθ_pos : 0 < θ := hJ_sub hθJ
  have hθ_le : θ ≤ 1 := (hθ_lt.trans_le (min_le_left _ _)).le
  have hθw_lt : θ < θ_w := hθ_lt.trans_le ((min_le_right _ _).trans (min_le_left _ _))
  have hθc_lt : θ < θ_c := hθ_lt.trans_le ((min_le_right _ _).trans (min_le_right _ _))
  have hR_nonneg : 0 ≤ R := (smallStepThirdMoment_nonneg (κ θ) θ x).trans (hc' θ hθJ hθc_lt x hx).2
  have hmaxR : max R 0 = R := max_eq_left hR_nonneg
  have hpack := markovChain_integrability_and_mean_mem hI_closed hI_conv (hIθ_sub θ hθJ)
    (hIθ_meas θ hθJ) (hκ_supp θ hθJ) hθ_pos (hc' θ hθJ hθc_lt) hx n
  refine ⟨hpack.2.1, hpack.2.2.2.1, hpack.2.2.2.2, ?_⟩
  have hrec : ∀ k : ℕ, smallStepVar (κ θ) (k + 1) x ≤
      (1 + α₁ * θ) * smallStepVar (κ θ) k x + β₀ * θ ^ 2 := by
    intro k
    have hstep := one_step_variance_recurrence hI_closed hI_conv (hIθ_sub θ hθJ) (hIθ_meas θ hθJ)
      (hκ_supp θ hθJ) hw_lip hθ_pos hθ_le (ha2' θ hθJ hθw_lt) (hc' θ hθJ hθc_lt) hx k
    simpa [α₁, β₀, hmaxR] using hstep
  have hgron := le_exp_of_recurrence (a := fun k ↦ smallStepVar (κ θ) k x)
    (smallStepVar_nonneg (κ θ) 0 x) (mul_nonneg hα₁ hθ_pos.le) (mul_nonneg hβ₀ (sq_nonneg θ))
    hrec n
  rw [smallStepVar_zero, zero_add] at hgron
  have hexp : Real.exp ((n : ℝ) * (α₁ * θ)) ≤ Real.exp (T * α₁) := by
    rw [Real.exp_le_exp]
    have heq : (n : ℝ) * (α₁ * θ) = ((n : ℝ) * θ) * α₁ := by ring
    rw [heq]
    exact mul_le_mul_of_nonneg_right hnT hα₁
  calc
    smallStepVar (κ θ) n x ≤ ((n : ℝ) * (β₀ * θ ^ 2)) * Real.exp ((n : ℝ) * (α₁ * θ)) := hgron
    _ ≤ ((n : ℝ) * (β₀ * θ ^ 2)) * Real.exp (T * α₁) := by gcongr
    _ = (((n : ℝ) * θ) * β₀ * Real.exp (T * α₁)) * θ := by ring
    _ ≤ (T * β₀ * Real.exp (T * α₁)) * θ := by gcongr
    _ = C * θ := rfl

/-- **Norman's Variance Bound**: under conditions `(a.2)`, `(b.1)`–`(b.2)`, and `(c)` for Markov
kernels $\kappa_\theta$ ($\theta \in J$) preserving measurable sets $I_\theta \subseteq I$, the
scalar variance $\omega_n(x)$ satisfies $\omega_n(x) \le C \theta$ uniformly in $x \in I_\theta$
and $n\theta \le T$, with $\mu_n(x) \in I$. -/
theorem norman_variance_bound
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]
    [MeasurableSpace E] [BorelSpace E] [SecondCountableTopology E]
    (J : Set ℝ) (hJ_sub : J ⊆ Set.Ioi 0)
    (I : Set E) (hI_closed : IsClosed I) (hI_conv : Convex ℝ I)
    (I_θ : ℝ → Set E) (hIθ_sub : ∀ θ ∈ J, I_θ θ ⊆ I)
    (hIθ_meas : ∀ θ ∈ J, MeasurableSet (I_θ θ))
    (κ : ℝ → Kernel E E) [∀ θ, IsMarkovKernel (κ θ)]
    (hκ_supp : ∀ θ ∈ J, ∀ x ∈ I_θ θ, ∀ᵐ y ∂(κ θ x), y ∈ I_θ θ)
    (w : E → E) (w' : E → E →L[ℝ] E)
    (ha2 : ∃ K_w ≥ 0, ∃ θ_w > 0, ∀ θ ∈ J, θ < θ_w → ∀ x ∈ I_θ θ,
      ‖smallStepDrift (κ θ) θ x - w x‖ ≤ K_w * θ)
    (hb1 : ∀ x ∈ I, HasFDerivWithinAt w (w' x) I x)
    (hb2 : ∃ B : ℝ≥0, ∀ x ∈ I, ‖w' x‖₊ ≤ B)
    (hc : ∃ R : ℝ, ∃ θ_c > 0, ∀ θ ∈ J, θ < θ_c → ∀ x ∈ I_θ θ,
      Integrable (fun y ↦ ‖smallStepIncrement θ x y‖ ^ 3) (κ θ x) ∧
        smallStepThirdMoment (κ θ) θ x ≤ R)
    (T : ℝ) (hT : 0 ≤ T) :
    ∃ C ≥ 0, ∃ θ₀ > 0, ∀ θ ∈ J, θ < θ₀ → ∀ x ∈ I_θ θ, ∀ n : ℕ, (n : ℝ) * θ ≤ T →
      Integrable (fun ω ↦ ω n) (TauCeti.Probability.markovChainLaw (Measure.dirac x) (κ θ)) ∧
        Integrable (fun ω ↦ ‖ω n - smallStepMean (κ θ) n x‖ ^ 2)
          (TauCeti.Probability.markovChainLaw (Measure.dirac x) (κ θ)) ∧
        smallStepMean (κ θ) n x ∈ I ∧
        smallStepVar (κ θ) n x ≤ C * θ := by
  obtain ⟨B, hb2'⟩ := hb2
  exact norman_variance_bound_of_lipschitzOn J hJ_sub I hI_closed hI_conv I_θ hIθ_sub hIθ_meas
    κ hκ_supp w (hI_conv.lipschitzOnWith_of_nnnorm_hasFDerivWithin_le hb1 hb2') ha2 hc T hT

end VarianceTheorem

end ProbabilityTheory
