/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors' Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use the 4.33 extended norm and Lp identities, explicit measure scalar evaluation, Holder product order, finite product monotonicity and if_pos. -/
module

public import PaperLib.Probability.MarkovChain.SpectralGapBernstein.MarkovL2
public import TauCeti.Probability.Process.MarkovChain

import Mathlib.Analysis.SpecialFunctions.Exponential
import TauCeti.Analysis.SpecialFunctions.Exp.QuadraticBound
import TauCeti.Probability.MarkovChain.MarkovProperty

/-!
# Block-Contraction MGF Bounds for Non-Reversible Markov Chains

This module develops the Jiang–Sun–Fan (2018) constants, Radon–Nikodym $L^p(\pi)$ pushforward
contraction, and block-contraction operator factorization on $L^2(\pi)$ for time-inhomogeneous
additive functionals $S_T = \sum_{t=0}^{T-1} f_t(X_t)$ of a Markov chain $(X_t)_{t \in \mathbb{N}}$
on an arbitrary measurable state space $(X, \mathcal{B}_X)$ whose transition kernel `P` admits an
invariant probability measure `π` and a positive absolute $L^2(\pi)$ spectral gap
(`markovSpectralRadius P hπ < 1`), without reversibility, irreducibility, or Harris-recurrence
hypotheses:

1. **Jiang–Sun–Fan constants and Radon–Nikodym $L^p(\pi)$ norms**: `MeasureTheory.jiangAlpha1`,
   `MeasureTheory.jiangAlpha2` (`(1, 1/3)` at `ρ = 0` and `((1 + ρ)/(1 - ρ), 5/(1 - ρ))` for
   `ρ ≠ 0`), real Hölder conjugate `MeasureTheory.holderConjReal`, and the Radon–Nikodym $L^p(\pi)$
   norm `MeasureTheory.rnDerivLpNorm`, together with contraction under invariant Markov pushforward
   (`MeasureTheory.eLpNorm_rnDeriv_comp_le`, `MeasureTheory.rnDerivLpNorm_comp_pow_le`,
   `MeasureTheory.one_le_rnDerivLpNorm`).
2. **Block-contraction factorization and stationary MGF**: Factoring
   `markovL2Op P hπ = D_√ρ ∘L P̃ ∘L D_√ρ` on `Lp ℝ 2 π` reduces the path-law MGF
   `∫ ω, exp (s * ∑ t ∈ range T, f t (ω t)) ∂(markovChainLaw π P)` to the product of self-adjoint
   norms `‖D_√ρ ∘L E_t ∘L D_√ρ‖`, yielding the two-term exponential bound
   `MeasureTheory.mgf_sum_markovChainLaw_stationary_le_raw` and the sub-gamma bound
   `MeasureTheory.mgf_sum_markovChainLaw_stationary_le`.

## Main declarations

* `MeasureTheory.jiangAlpha1`, `MeasureTheory.jiangAlpha2`, `MeasureTheory.holderConjReal`,
  `MeasureTheory.rnDerivLpNorm`.
* `MeasureTheory.eLpNorm_rnDeriv_comp_le`, `MeasureTheory.rnDerivLpNorm_comp_pow_le`,
  `MeasureTheory.one_le_rnDerivLpNorm`.
* `MeasureTheory.mgf_sum_markovChainLaw_stationary_le_raw`,
  `MeasureTheory.mgf_sum_markovChainLaw_stationary_le`.
-/

public section

noncomputable section

open ProbabilityTheory Filter Set Finset TauCeti.Probability
open scoped ENNReal NNReal InnerProductSpace Topology

namespace MeasureTheory

/-! ### 1. Jiang–Sun–Fan constants, Hölder conjugates, and Radon–Nikodym $L^p(\pi)$ norms -/

section ConstantsAndRNNorm

/-- Jiang–Sun–Fan asymptotic variance inflation factor `α₁(η) = (1 + η) / (1 - η)`. -/
@[expose]
def jiangAlpha1 (η : ℝ) : ℝ := (1 + η) / (1 - η)

theorem jiangAlpha1_def (η : ℝ) : jiangAlpha1 η = (1 + η) / (1 - η) := rfl

@[simp, grind =]
theorem jiangAlpha1_zero : jiangAlpha1 0 = 1 := by simp [jiangAlpha1]

theorem jiangAlpha1_pos {η : ℝ} (h0 : 0 ≤ η) (h1 : η < 1) : 0 < jiangAlpha1 η :=
  div_pos (by linarith) (by linarith)

theorem one_le_jiangAlpha1 {η : ℝ} (h0 : 0 ≤ η) (h1 : η < 1) : 1 ≤ jiangAlpha1 η := by
  rw [jiangAlpha1_def, le_div_iff₀ (by linarith)]; linarith

/-- Jiang–Sun–Fan linear scale factor `α₂(η) = 1 / 3` if `η = 0` and `5 / (1 - η)` if `η ≠ 0`. -/
@[expose]
def jiangAlpha2 (η : ℝ) : ℝ := if η = 0 then 1 / 3 else 5 / (1 - η)

theorem jiangAlpha2_def (η : ℝ) : jiangAlpha2 η = if η = 0 then 1 / 3 else 5 / (1 - η) := rfl

@[simp, grind =]
theorem jiangAlpha2_zero : jiangAlpha2 0 = 1 / 3 := by simp [jiangAlpha2]

theorem jiangAlpha2_of_ne_zero {η : ℝ} (hη : η ≠ 0) : jiangAlpha2 η = 5 / (1 - η) := by
  simp [jiangAlpha2, hη]

theorem jiangAlpha2_pos {η : ℝ} (h1 : η < 1) : 0 < jiangAlpha2 η := by
  by_cases hη : η = 0
  · subst hη; norm_num [jiangAlpha2]
  · rw [jiangAlpha2_of_ne_zero hη]; exact div_pos (by norm_num) (by linarith)

/-- Real Hölder conjugate exponent `q(p) ∈ [1, ∞)` associated with `p ∈ (1, ∞]`:
`1` when `p = ∞` and `p.toReal / (p.toReal - 1)` otherwise.
For `p ≤ 1`, this totalized formula takes junk values (`0` at `p = 1`, negative on `(0, 1)`). -/
@[expose]
def holderConjReal (p : ℝ≥0∞) : ℝ :=
  if p = ∞ then 1 else p.toReal / (p.toReal - 1)

/-- Unfolding lemma for `holderConjReal` (for `p ≤ 1`, the formula is totalized via real division
by `p.toReal - 1`). -/
theorem holderConjReal_def (p : ℝ≥0∞) :
    holderConjReal p = if p = ∞ then 1 else p.toReal / (p.toReal - 1) := rfl

@[simp, grind =]
theorem holderConjReal_top : holderConjReal ∞ = 1 := by simp [holderConjReal]

theorem holderConjReal_of_ne_top {p : ℝ≥0∞} (hp : p ≠ ∞) :
    holderConjReal p = p.toReal / (p.toReal - 1) := by
  simp [holderConjReal, hp]

theorem one_le_holderConjReal {p : ℝ≥0∞} (hp : 1 < p) : 1 ≤ holderConjReal p := by
  by_cases htop : p = ∞
  · simp [htop]
  · have hpR : 1 < p.toReal := by
      simpa using (ENNReal.toReal_lt_toReal ENNReal.one_ne_top htop).mpr hp
    rw [holderConjReal_of_ne_top htop, le_div_iff₀ (by linarith)]
    linarith

theorem holderConjReal_pos {p : ℝ≥0∞} (hp : 1 < p) : 0 < holderConjReal p :=
  zero_lt_one.trans_le (one_le_holderConjReal hp)

/-- Real $L^p(\pi)$ norm `‖dν / dπ‖_{L^p(π)}` of the Radon–Nikodym derivative `ν.rnDeriv π`. -/
@[expose]
def rnDerivLpNorm {X : Type*} [MeasurableSpace X] (ν π : Measure X) (p : ℝ≥0∞) : ℝ :=
  (eLpNorm (ν.rnDeriv π) p π).toReal

theorem rnDerivLpNorm_def {X : Type*} [MeasurableSpace X] (ν π : Measure X) (p : ℝ≥0∞) :
    rnDerivLpNorm ν π p = (eLpNorm (ν.rnDeriv π) p π).toReal := rfl

theorem rnDerivLpNorm_nonneg {X : Type*} [MeasurableSpace X] (ν π : Measure X) (p : ℝ≥0∞) :
    0 ≤ rnDerivLpNorm ν π p := ENNReal.toReal_nonneg

@[simp, grind =]
theorem rnDerivLpNorm_self {X : Type*} [MeasurableSpace X] (π : Measure X) [IsProbabilityMeasure π]
    {p : ℝ≥0∞} (hp0 : p ≠ 0) :
    rnDerivLpNorm π π p = 1 := by
  have hae : π.rnDeriv π =ᵐ[π] fun _ ↦ (1 : ℝ≥0∞) := π.rnDeriv_self
  rw [rnDerivLpNorm_def, eLpNorm_congr_ae hae,
    eLpNorm_const _ hp0 (IsProbabilityMeasure.ne_zero π)]
  simp

/-- Hölder lower bound `1 ≤ ‖dν / dπ‖_{L^p(π)}` for any probability measure `ν ≪ π` and `1 ≤ p`
with finite Radon–Nikodym $L^p(\pi)$ norm. -/
theorem one_le_rnDerivLpNorm {X : Type*} [MeasurableSpace X] {ν π : Measure X}
    [IsProbabilityMeasure ν] [IsProbabilityMeasure π] (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 ≤ p)
    (hfin : eLpNorm (ν.rnDeriv π) p π < ∞) :
    1 ≤ rnDerivLpNorm ν π p := by
  have hrn_asm : AEStronglyMeasurable (ν.rnDeriv π) π :=
    (ν.measurable_rnDeriv π).aestronglyMeasurable
  have hle1 : (1 : ℝ≥0∞) ≤ eLpNorm (ν.rnDeriv π) p π := by
    calc (1 : ℝ≥0∞)
        = ν Set.univ := measure_univ.symm
      _ = ∫⁻ x, ν.rnDeriv π x ∂π := (Measure.lintegral_rnDeriv hνπ).symm
      _ = eLpNorm (ν.rnDeriv π) 1 π := by
          rw [eLpNorm_one_eq_lintegral_enorm]; simp
      _ ≤ eLpNorm (ν.rnDeriv π) p π := by
          simpa using eLpNorm_le_eLpNorm_mul_rpow_measure_univ hp1 hrn_asm
  simpa [rnDerivLpNorm_def] using ENNReal.toReal_mono hfin.ne hle1

/-- Invariant Markov pushforward contracts the `ℝ≥0∞`-valued $L^p(\pi)$ seminorm of Radon–Nikodym
derivatives for all `1 ≤ p ≤ ∞`. -/
theorem eLpNorm_rnDeriv_comp_le {X : Type*} [MeasurableSpace X] (Q : Kernel X X) [IsMarkovKernel Q]
    {ν π : Measure X} [IsFiniteMeasure ν] [IsProbabilityMeasure π] (hπ : Q.Invariant π)
    (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 ≤ p) :
    eLpNorm ((Q ∘ₘ ν).rnDeriv π) p π ≤ eLpNorm (ν.rnDeriv π) p π := by
  by_cases hfin : eLpNorm (ν.rnDeriv π) p π = ∞
  · rw [hfin]; exact le_top
  have hQν_ac : Q ∘ₘ ν ≪ π := by rw [← hπ.def]; exact hνπ.comp_right Q
  rcases eq_or_lt_of_le hp1 with rfl | hp_gt1
  · simp only [eLpNorm_one_eq_lintegral_enorm, enorm_eq_self]
    rw [Measure.lintegral_rnDeriv hQν_ac, Measure.lintegral_rnDeriv hνπ,
      Measure.bind_apply MeasurableSet.univ Q.aemeasurable]
    simp
  by_cases htop : p = ∞
  · subst htop
    set M := eLpNorm (ν.rnDeriv π) ∞ π
    have hae_le : ∀ᵐ x ∂π, ν.rnDeriv π x ≤ M := by
      have h := ae_le_eLpNormEssSup (f := ν.rnDeriv π) (μ := π)
      simpa [M, eLpNorm_exponent_top] using h
    have hQν_le : Q ∘ₘ ν ≤ M • π := by
      refine Measure.le_iff.mpr fun B hB ↦ ?_
      have hνB : ∫⁻ x, Q x B ∂ν ≤ M * ∫⁻ x, Q x B ∂π := by
        rw [← lintegral_rnDeriv_mul hνπ (Q.measurable_coe hB).aemeasurable,
          ← lintegral_const_mul _ (Q.measurable_coe hB)]
        exact lintegral_mono_ae (hae_le.mono fun _ hx ↦ mul_le_mul_of_nonneg_right hx bot_le)
      change (Q ∘ₘ ν) B ≤ M * π B
      rw [Measure.bind_apply hB Q.aemeasurable, ← hπ.def,
        Measure.bind_apply hB Q.aemeasurable]
      exact hνB
    have hg_le : (Q ∘ₘ ν).rnDeriv π ≤ᵐ[π] fun _ ↦ M := by
      refine ae_le_of_forall_setLIntegral_le_of_sigmaFinite ((Q ∘ₘ ν).measurable_rnDeriv π)
        fun s hs _ ↦ ?_
      rw [Measure.setLIntegral_rnDeriv hQν_ac s, setLIntegral_const, mul_comm]
      exact (hQν_le s).trans_eq (by simp [smul_eq_mul, mul_comm])
    rw [eLpNorm_exponent_top]
    exact essSup_le_of_ae_le M (hg_le.mono fun _ hx ↦ by simpa using hx)
  · set f := ν.rnDeriv π
    set g := (Q ∘ₘ ν).rnDeriv π
    have hf_meas : Measurable f := ν.measurable_rnDeriv π
    have hg_meas : Measurable g := (Q ∘ₘ ν).measurable_rnDeriv π
    have hp0 : p ≠ 0 := (zero_lt_one.trans hp_gt1).ne'
    set r : ℝ := p.toReal
    have hr1 : 1 < r := by
      simpa [r] using (ENNReal.toReal_lt_toReal ENNReal.one_ne_top htop).mpr hp_gt1
    have hr0 : 0 < r := zero_lt_one.trans hr1
    set qR : ℝ := r / (r - 1)
    have hqR1 : 1 < qR := by rw [one_lt_div (by linarith)]; linarith
    have hqR0 : 0 < qR := zero_lt_one.trans hqR1
    have hpq_conj : r.HolderConjugate qR := by
      rw [Real.holderConjugate_iff]
      refine ⟨hr1, ?_⟩
      have h1 : r ≠ 0 := hr0.ne'
      have h2 : r - 1 ≠ 0 := by linarith
      dsimp [qR]; field_simp; ring
    have hrq_eq : (r - 1) * qR = r := mul_div_cancel₀ _ (by linarith)
    let gTrunc : ℕ → X → ℝ≥0∞ := fun K x ↦ min (g x) (K : ℝ≥0∞)
    have hgTrunc_meas : ∀ K, Measurable (gTrunc K) := fun K ↦ hg_meas.min measurable_const
    have hgTrunc_bound : ∀ K : ℕ,
        (∫⁻ y, gTrunc K y ^ r ∂π) ^ r⁻¹ ≤ eLpNorm f p π := fun K ↦ by
      set IK := ∫⁻ y, gTrunc K y ^ r ∂π
      have hIK_lt : IK < ∞ := by
        refine (lintegral_mono (g := fun _ ↦ (K : ℝ≥0∞) ^ r) fun y ↦ ?_).trans_lt ?_
        · exact ENNReal.rpow_le_rpow (min_le_right _ _) hr0.le
        · simp [ENNReal.rpow_lt_top_of_nonneg hr0.le]
      rcases eq_or_ne IK 0 with hIK0 | hIK_pos
      · rw [hIK0, ENNReal.zero_rpow_of_pos (inv_pos.mpr hr0)]; exact bot_le
      let ψ : X → ℝ≥0∞ := fun y ↦ gTrunc K y ^ (r - 1)
      have hψ_meas : Measurable ψ := (hgTrunc_meas K).pow_const (r - 1)
      have hIK_le_pair : IK ≤ ∫⁻ y, g y * ψ y ∂π := by
        refine lintegral_mono fun y ↦ ?_
        have hsplit : gTrunc K y ^ r = gTrunc K y * ψ y := by
          dsimp [ψ]
          have hadd := ENNReal.rpow_add_of_nonneg (x := gTrunc K y) (y := 1) (z := r - 1)
            zero_le_one (by linarith)
          rw [add_sub_cancel, ENNReal.rpow_one] at hadd
          exact hadd
        rw [hsplit]
        exact mul_le_mul_of_nonneg_right (min_le_left _ _) bot_le
      have hpair_eq : ∫⁻ y, g y * ψ y ∂π = ∫⁻ x, f x * (∫⁻ y, ψ y ∂(Q x)) ∂π := by
        rw [lintegral_rnDeriv_mul hQν_ac hψ_meas.aemeasurable,
          Measure.lintegral_bind Q.aemeasurable hψ_meas.aemeasurable,
          ← lintegral_rnDeriv_mul hνπ hψ_meas.lintegral_kernel.aemeasurable]
      have hQψ_Lq : (∫⁻ x, (∫⁻ y, ψ y ∂(Q x)) ^ qR ∂π) ^ qR⁻¹ ≤ IK ^ qR⁻¹ := by
        refine ENNReal.rpow_le_rpow ?_ (inv_nonneg.mpr hqR0.le)
        have hjensen : ∀ x : X, (∫⁻ y, ψ y ∂(Q x)) ^ qR ≤ ∫⁻ y, ψ y ^ qR ∂(Q x) := fun x ↦ by
          have h := ENNReal.lintegral_mul_le_Lp_mul_Lq (Q x) hpq_conj.symm
            hψ_meas.aemeasurable aemeasurable_const (g := fun _ ↦ (1 : ℝ≥0∞))
          have h' : ∫⁻ y, ψ y ∂(Q x) ≤ (∫⁻ y, ψ y ^ qR ∂(Q x)) ^ qR⁻¹ := by
            simpa [one_div] using h
          calc (∫⁻ y, ψ y ∂(Q x)) ^ qR
              ≤ ((∫⁻ y, ψ y ^ qR ∂(Q x)) ^ qR⁻¹) ^ qR := ENNReal.rpow_le_rpow h' hqR0.le
            _ = ∫⁻ y, ψ y ^ qR ∂(Q x) := by
                rw [← ENNReal.rpow_mul, inv_mul_cancel₀ hqR0.ne', ENNReal.rpow_one]
        calc ∫⁻ x, (∫⁻ y, ψ y ∂(Q x)) ^ qR ∂π
            ≤ ∫⁻ x, ∫⁻ y, ψ y ^ qR ∂(Q x) ∂π := lintegral_mono hjensen
          _ = ∫⁻ y, ψ y ^ qR ∂(Q ∘ₘ π) :=
              (Measure.lintegral_bind Q.aemeasurable (hψ_meas.pow_const qR).aemeasurable).symm
          _ = ∫⁻ y, ψ y ^ qR ∂π := by rw [hπ.def]
          _ = IK := by
              refine lintegral_congr fun y ↦ ?_
              dsimp [ψ]; rw [← ENNReal.rpow_mul, hrq_eq]
      have hholder := ENNReal.lintegral_mul_le_Lp_mul_Lq π hpq_conj
        hf_meas.aemeasurable (hψ_meas.lintegral_kernel (κ := Q)).aemeasurable
      have hf_eq : (∫⁻ x, f x ^ r ∂π) ^ (1 / r) = eLpNorm f p π := by
        rw [eLpNorm_eq_eLpNorm' hp0 htop, eLpNorm']
        simp [r]
      have htot : IK ≤ eLpNorm f p π * IK ^ qR⁻¹ := by
        calc IK ≤ ∫⁻ y, g y * ψ y ∂π := hIK_le_pair
          _ = ∫⁻ x, f x * (∫⁻ y, ψ y ∂(Q x)) ∂π := hpair_eq
          _ ≤ (∫⁻ x, f x ^ r ∂π) ^ (1 / r) * (∫⁻ x, (∫⁻ y, ψ y ∂(Q x)) ^ qR ∂π) ^ (1 / qR) :=
              hholder
          _ = eLpNorm f p π * (∫⁻ x, (∫⁻ y, ψ y ∂(Q x)) ^ qR ∂π) ^ qR⁻¹ := by
              rw [hf_eq, one_div]
          _ ≤ eLpNorm f p π * IK ^ qR⁻¹ := mul_le_mul_of_nonneg_left hQψ_Lq bot_le
      have hIK_split : IK = IK ^ r⁻¹ * IK ^ qR⁻¹ := by
        rw [← ENNReal.rpow_add _ _ hIK_pos hIK_lt.ne]
        have hinv : r⁻¹ + qR⁻¹ = 1 := by simpa [one_div] using hpq_conj.inv_add_inv_eq_one
        rw [hinv, ENNReal.rpow_one]
      have hq_ne0 : IK ^ qR⁻¹ ≠ 0 :=
        (ENNReal.rpow_pos (pos_iff_ne_zero.mpr hIK_pos) hIK_lt.ne).ne'
      have hq_netop : IK ^ qR⁻¹ ≠ ∞ :=
        ENNReal.rpow_ne_top_of_nonneg (inv_nonneg.mpr hqR0.le) hIK_lt.ne
      have htot' : IK ^ r⁻¹ * IK ^ qR⁻¹ ≤ eLpNorm f p π * IK ^ qR⁻¹ := by
        calc IK ^ r⁻¹ * IK ^ qR⁻¹ = IK := hIK_split.symm
          _ ≤ eLpNorm f p π * IK ^ qR⁻¹ := htot
      calc IK ^ r⁻¹
          = (IK ^ r⁻¹ * IK ^ qR⁻¹) * (IK ^ qR⁻¹)⁻¹ := by
            rw [mul_assoc, ENNReal.mul_inv_cancel hq_ne0 hq_netop, mul_one]
        _ ≤ (eLpNorm f p π * IK ^ qR⁻¹) * (IK ^ qR⁻¹)⁻¹ :=
            mul_le_mul_of_nonneg_right htot' bot_le
        _ = eLpNorm f p π := by
            rw [mul_assoc, ENNReal.mul_inv_cancel hq_ne0 hq_netop, mul_one]
    have hmono : Monotone fun K : ℕ ↦ fun y ↦ gTrunc K y ^ r := fun K₁ K₂ hK y ↦
      ENNReal.rpow_le_rpow (min_le_min_left _ (Nat.cast_le.mpr hK)) hr0.le
    have hiSup : ∀ y, g y ^ r = ⨆ K : ℕ, gTrunc K y ^ r := fun y ↦ by
      have h1 : (⨆ K : ℕ, gTrunc K y) = g y := by
        refine le_antisymm (iSup_le fun K ↦ min_le_left _ _) ?_
        by_cases hgy : g y = ∞
        · have heq : (fun K : ℕ ↦ gTrunc K y) = fun K : ℕ ↦ (K : ℝ≥0∞) := by
            ext K; simp [gTrunc, hgy]
          rw [heq, ENNReal.iSup_natCast, hgy]
        · obtain ⟨K, hK⟩ := exists_nat_ge (g y).toReal
          have hgyK : g y ≤ (K : ℝ≥0∞) := by
            rw [← ENNReal.ofReal_toReal hgy]
            exact (ENNReal.ofReal_le_ofReal hK).trans_eq (ENNReal.ofReal_natCast K)
          exact le_iSup_of_le K (min_eq_left hgyK).ge
      rw [← h1]
      exact (ENNReal.monotone_rpow_of_nonneg hr0.le).map_iSup_of_continuousAt
        ENNReal.continuous_rpow_const.continuousAt (by simp [ENNReal.zero_rpow_of_pos hr0])
    rw [eLpNorm_eq_eLpNorm' hp0 htop, eLpNorm']
    simp only [enorm_eq_self, one_div]
    change (∫⁻ y, g y ^ r ∂π) ^ r⁻¹ ≤ eLpNorm f p π
    have hlint : ∫⁻ y, g y ^ r ∂π = ⨆ K : ℕ, ∫⁻ y, gTrunc K y ^ r ∂π := by
      rw [lintegral_congr hiSup, lintegral_iSup (fun K ↦ (hgTrunc_meas K).pow_const r) hmono]
    rw [hlint]
    have hrpow_le : ∀ K : ℕ, ∫⁻ y, gTrunc K y ^ r ∂π ≤ eLpNorm f p π ^ r := fun K ↦ by
      have h := ENNReal.rpow_le_rpow (hgTrunc_bound K) hr0.le
      rwa [← ENNReal.rpow_mul, inv_mul_cancel₀ hr0.ne', ENNReal.rpow_one] at h
    calc (⨆ K : ℕ, ∫⁻ y, gTrunc K y ^ r ∂π) ^ r⁻¹
        ≤ (eLpNorm f p π ^ r) ^ r⁻¹ :=
          ENNReal.rpow_le_rpow (iSup_le hrpow_le) (inv_nonneg.mpr hr0.le)
      _ = eLpNorm f p π := by
          rw [← ENNReal.rpow_mul, mul_inv_cancel₀ hr0.ne', ENNReal.rpow_one]

/-- Contraction of the real Radon–Nikodym $L^p(\pi)$ norm along `t₀`-step Markov burn-in
pushforwards `(P ^ t₀) ∘ₘ ν`. -/
theorem rnDerivLpNorm_comp_pow_le {X : Type*} [MeasurableSpace X] (P : Kernel X X)
    [IsMarkovKernel P] {ν π : Measure X} [IsFiniteMeasure ν] [IsProbabilityMeasure π]
    (hπ : P.Invariant π) (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 ≤ p)
    (hfin : eLpNorm (ν.rnDeriv π) p π < ∞) (t₀ : ℕ) :
    ((P ^ t₀ : Kernel X X) ∘ₘ ν) ≪ π ∧
      eLpNorm (((P ^ t₀ : Kernel X X) ∘ₘ ν).rnDeriv π) p π < ∞ ∧
      rnDerivLpNorm ((P ^ t₀ : Kernel X X) ∘ₘ ν) π p ≤ rnDerivLpNorm ν π p := by
  have hQ_inv : (P ^ t₀ : Kernel X X).Invariant π := hπ.pow t₀
  have hQν_ac : ((P ^ t₀ : Kernel X X) ∘ₘ ν) ≪ π := by
    rw [← hQ_inv.def]; exact hνπ.comp_right (P ^ t₀)
  have hle := eLpNorm_rnDeriv_comp_le (P ^ t₀) hQ_inv hνπ hp1
  exact ⟨hQν_ac, hle.trans_lt hfin, ENNReal.toReal_mono hfin.ne hle⟩

end ConstantsAndRNNorm

/-! ### 2. Block-contraction factorization and stationary MGF bounds -/

section BlockContractionMGF

private lemma exp_sub_one_sub_le_quad {y c : ℝ} (hc : 0 < c) (hy : |y| ≤ c) :
    Real.exp y - 1 - y ≤ (y ^ 2 / c ^ 2) * (Real.exp c - 1 - c) := by
  have hsum_y : HasSum (fun n : ℕ ↦ y ^ (n + 2) / (n + 2).factorial) (Real.exp y - 1 - y) := by
    have hs : HasSum (fun n : ℕ ↦ y ^ n / n.factorial) (Real.exp y) := by
      rw [Real.exp_eq_exp_ℝ]; exact NormedSpace.expSeries_div_hasSum_exp y
    simpa [Finset.sum_range_succ, sub_sub] using (hasSum_nat_add_iff' 2).2 hs
  have hsum_c : HasSum (fun n : ℕ ↦ (y ^ 2 / c ^ 2) * (c ^ (n + 2) / (n + 2).factorial))
      ((y ^ 2 / c ^ 2) * (Real.exp c - 1 - c)) := by
    have hs : HasSum (fun n : ℕ ↦ c ^ n / n.factorial) (Real.exp c) := by
      rw [Real.exp_eq_exp_ℝ]; exact NormedSpace.expSeries_div_hasSum_exp c
    have hs2 : HasSum (fun n : ℕ ↦ c ^ (n + 2) / (n + 2).factorial) (Real.exp c - 1 - c) := by
      simpa [Finset.sum_range_succ, sub_sub] using (hasSum_nat_add_iff' 2).2 hs
    exact hs2.mul_left _
  refine hasSum_le (fun n ↦ ?_) hsum_y hsum_c
  calc y ^ (n + 2) / (n + 2).factorial
      ≤ |y ^ (n + 2)| / (n + 2).factorial :=
        div_le_div_of_nonneg_right (le_abs_self _) (Nat.cast_nonneg _)
    _ = (|y| ^ n * y ^ 2) / (n + 2).factorial := by rw [abs_pow, pow_add, sq_abs]
    _ ≤ (c ^ n * y ^ 2) / (n + 2).factorial :=
        div_le_div_of_nonneg_right
          (mul_le_mul_of_nonneg_right (pow_le_pow_left₀ (abs_nonneg y) hy n) (sq_nonneg y))
          (Nat.cast_nonneg _)
    _ = (y ^ 2 / c ^ 2) * (c ^ (n + 2) / (n + 2).factorial) := by
        have hc0 : c ≠ 0 := hc.ne'
        rw [pow_add]; field_simp

private lemma exp_sub_one_sq_le_quad {y c : ℝ} (hc : 0 < c) (hy : |y| ≤ c) :
    (Real.exp y - 1) ^ 2 ≤ (y ^ 2 / c ^ 2) * (Real.exp c - 1) ^ 2 := by
  have habs : |Real.exp y - 1| ≤ (|y| / c) * (Real.exp c - 1) := by
    have hsum_abs : HasSum (fun n : ℕ ↦ |y| ^ (n + 1) / (n + 1).factorial)
        (Real.exp |y| - 1) := by
      have hs : HasSum (fun n : ℕ ↦ |y| ^ n / n.factorial) (Real.exp |y|) := by
        rw [Real.exp_eq_exp_ℝ]; exact NormedSpace.expSeries_div_hasSum_exp |y|
      simpa [Finset.sum_range_succ] using (hasSum_nat_add_iff' 1).2 hs
    have hsum_c : HasSum (fun n : ℕ ↦ (|y| / c) * (c ^ (n + 1) / (n + 1).factorial))
        ((|y| / c) * (Real.exp c - 1)) := by
      have hs : HasSum (fun n : ℕ ↦ c ^ n / n.factorial) (Real.exp c) := by
        rw [Real.exp_eq_exp_ℝ]; exact NormedSpace.expSeries_div_hasSum_exp c
      have hs1 : HasSum (fun n : ℕ ↦ c ^ (n + 1) / (n + 1).factorial) (Real.exp c - 1) := by
        simpa [Finset.sum_range_succ] using (hasSum_nat_add_iff' 1).2 hs
      exact hs1.mul_left _
    have hle_ey : |Real.exp y - 1| ≤ Real.exp |y| - 1 := by
      rcases le_total 0 y with hy0 | hy0
      · rw [abs_of_nonneg hy0, abs_of_nonneg (sub_nonneg.mpr (Real.one_le_exp hy0))]
      · have hy1 : Real.exp y ≤ 1 := Real.exp_le_one_iff.mpr hy0
        rw [abs_of_nonpos hy0, abs_of_nonpos (sub_nonpos.mpr hy1), neg_sub]
        have hprod : Real.exp y * Real.exp (-y) = 1 := by
          rw [← Real.exp_add, add_neg_cancel, Real.exp_zero]
        have h1 : 1 - Real.exp y = Real.exp y * (Real.exp (-y) - 1) := by linarith
        rw [h1]
        exact mul_le_of_le_one_left (sub_nonneg.mpr (Real.one_le_exp (neg_nonneg.mpr hy0))) hy1
    refine hle_ey.trans (hasSum_le (fun n ↦ ?_) hsum_abs hsum_c)
    have hc0 : c ≠ 0 := hc.ne'
    have hpow : |y| ^ n * |y| ≤ c ^ n * |y| :=
      mul_le_mul_of_nonneg_right (pow_le_pow_left₀ (abs_nonneg y) hy n) (abs_nonneg y)
    calc |y| ^ (n + 1) / (n + 1).factorial
        = (|y| ^ n * |y|) / (n + 1).factorial := by rw [pow_succ]
      _ ≤ (c ^ n * |y|) / (n + 1).factorial :=
          div_le_div_of_nonneg_right hpow (Nat.cast_nonneg _)
      _ = (|y| / c) * (c ^ (n + 1) / (n + 1).factorial) := by rw [pow_succ]; field_simp
  have hsq := pow_le_pow_left₀ (abs_nonneg _) habs 2
  rwa [sq_abs, mul_pow, div_pow, sq_abs] at hsq

private lemma jiang_rational_step_bound {ρ u : ℝ} (hρ0 : 0 ≤ ρ) (hu0 : 0 ≤ u)
    (h5u : 5 * u < 1 - ρ) :
    0 < 1 - ρ * Real.exp u ∧
      ρ * (Real.exp u - 1) ^ 2 / (1 - ρ * Real.exp u) ≤ ρ * u ^ 2 / (1 - ρ - 5 * u) := by
  have hu_lt1 : u < 1 := by linarith
  have hexp_le : Real.exp u ≤ 1 / (1 - u) := by
    have h1 : 0 < 1 - u := by linarith
    rw [le_div_iff₀ h1]
    have hle : 1 - u ≤ Real.exp (-u) := by linarith [Real.add_one_le_exp (-u)]
    calc Real.exp u * (1 - u) ≤ Real.exp u * Real.exp (-u) :=
          mul_le_mul_of_nonneg_left hle (Real.exp_pos u).le
      _ = 1 := by rw [← Real.exp_add, add_neg_cancel, Real.exp_zero]
  have hρ_lt : ρ < 1 - 5 * u := by linarith
  have hden_pos : 0 < 1 - ρ * Real.exp u := by
    have h1 : (1 - 5 * u) * Real.exp u ≤ 1 := by
      have hle : 1 - 5 * u ≤ 1 - u := by linarith
      calc (1 - 5 * u) * Real.exp u ≤ (1 - u) * Real.exp u :=
            mul_le_mul_of_nonneg_right hle (Real.exp_pos u).le
        _ ≤ (1 - u) * (1 / (1 - u)) :=
            mul_le_mul_of_nonneg_left hexp_le (by linarith)
        _ = 1 := mul_one_div_cancel (by linarith)
    have h2 : ρ * Real.exp u < (1 - 5 * u) * Real.exp u :=
      mul_lt_mul_of_pos_right hρ_lt (Real.exp_pos u)
    linarith
  refine ⟨hden_pos, ?_⟩
  rw [div_le_div_iff₀ hden_pos (by linarith)]
  have hexp_sub1 : Real.exp u - 1 ≤ u / (1 - u) := by
    have h1 : 0 < 1 - u := by linarith
    refine (sub_le_sub_right hexp_le 1).trans_eq ?_
    field_simp; ring
  have hF0 : 0 ≤ u ^ 2 - (Real.exp u - 1) ^ 2 * (1 - 5 * u) := by
    have hsq : (Real.exp u - 1) ^ 2 ≤ u ^ 2 / (1 - u) ^ 2 := by
      have h := pow_le_pow_left₀ (sub_nonneg.mpr (Real.one_le_exp hu0)) hexp_sub1 2
      rwa [div_pow] at h
    have h15_pos : 0 < 1 - 5 * u := by linarith
    have h1u_sq : 1 - 5 * u ≤ (1 - u) ^ 2 := by nlinarith
    calc 0 = u ^ 2 - (u ^ 2 / (1 - u) ^ 2) * (1 - u) ^ 2 := by
          rw [div_mul_cancel₀ _ (by positivity), sub_self]
      _ ≤ u ^ 2 - (u ^ 2 / (1 - u) ^ 2) * (1 - 5 * u) := by gcongr
      _ ≤ u ^ 2 - (Real.exp u - 1) ^ 2 * (1 - 5 * u) := by gcongr
  have hF1 : 0 ≤ 1 - (1 - 5 * u) * Real.exp u := by
    have hle : 1 - 5 * u ≤ 1 - u := by linarith
    have h1 : (1 - 5 * u) * Real.exp u ≤ (1 - u) * (1 / (1 - u)) :=
      (mul_le_mul_of_nonneg_right hle (Real.exp_pos u).le).trans
        (mul_le_mul_of_nonneg_left hexp_le (by linarith))
    rw [mul_one_div_cancel (by linarith)] at h1
    linarith
  have hcomb : 0 ≤ u ^ 2 * (1 - ρ * Real.exp u) - (Real.exp u - 1) ^ 2 * (1 - ρ - 5 * u) := by
    have h15_pos : 0 < 1 - 5 * u := by linarith
    have hid : (1 - 5 * u) *
        (u ^ 2 * (1 - ρ * Real.exp u) - (Real.exp u - 1) ^ 2 * (1 - ρ - 5 * u)) =
        (1 - 5 * u - ρ) * (u ^ 2 - (Real.exp u - 1) ^ 2 * (1 - 5 * u)) +
          ρ * u ^ 2 * (1 - (1 - 5 * u) * Real.exp u) := by ring
    have hprod_nonneg : 0 ≤ (1 - 5 * u) *
        (u ^ 2 * (1 - ρ * Real.exp u) - (Real.exp u - 1) ^ 2 * (1 - ρ - 5 * u)) := by
      rw [hid]
      exact add_nonneg (mul_nonneg (by linarith) hF0)
        (mul_nonneg (mul_nonneg hρ0 (sq_nonneg u)) hF1)
    exact nonneg_of_mul_nonneg_right hprod_nonneg h15_pos
  nlinarith

private lemma opNorm_le_of_isSelfAdjoint_nonneg {E : Type*} [NormedAddCommGroup E]
    [InnerProductSpace ℝ E] [CompleteSpace E] {A : E →L[ℝ] E} (hsa : IsSelfAdjoint A)
    (hpos : ∀ u, 0 ≤ ⟪A u, u⟫_ℝ) {C : ℝ} (hC : 0 ≤ C) (hub : ∀ u, ‖u‖ = 1 → ⟪A u, u⟫_ℝ ≤ C) :
    ‖A‖ ≤ C := by
  have hsymm := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hsa
  refine ContinuousLinearMap.opNorm_le_of_re_inner_le hC fun x y hx hy ↦ ?_
  change ⟪A x, y⟫_ℝ ≤ C
  have hdiff : 0 ≤ ⟪A (x - y), x - y⟫_ℝ := hpos (x - y)
  have hexpand : ⟪A (x - y), x - y⟫_ℝ = ⟪A x, x⟫_ℝ + ⟪A y, y⟫_ℝ - 2 * ⟪A x, y⟫_ℝ := by
    have hxy : ⟪A y, x⟫_ℝ = ⟪A x, y⟫_ℝ := (hsymm y x).trans (real_inner_comm _ _)
    rw [map_sub, inner_sub_left, inner_sub_right, inner_sub_right, hxy]
    ring
  linarith [hub x hx, hub y hy]

private lemma memLp_mul_of_bdd {X : Type*} [MeasurableSpace X] (π : Measure X) {w : X → ℝ}
    (hw : Measurable w) {M : ℝ} (hw_bdd : ∀ x, |w x| ≤ M) (u : Lp ℝ 2 π) :
    MemLp (fun x ↦ w x * (u : X → ℝ) x) 2 π ∧
      eLpNorm (fun x ↦ w x * (u : X → ℝ) x) 2 π ≤ ENNReal.ofReal M * eLpNorm u 2 π := by
  have hw_top : MemLp w ∞ π :=
    memLp_top_of_bound hw.aestronglyMeasurable M (ae_of_all π fun x ↦ by
      rw [Real.norm_eq_abs]; exact hw_bdd x)
  have hle_w : eLpNorm w ∞ π ≤ ENNReal.ofReal M := by
    rw [eLpNorm_exponent_top]
    refine essSup_le_of_ae_le _ (ae_of_all π fun x ↦ ?_)
    change ‖w x‖ₑ ≤ ENNReal.ofReal M
    rw [← ofReal_norm, Real.norm_eq_abs]
    exact ENNReal.ofReal_le_ofReal (hw_bdd x)
  have hle : eLpNorm (w • (u : X → ℝ)) 2 π ≤ ENNReal.ofReal M * eLpNorm u 2 π :=
    (eLpNorm_smul_le_eLpNorm_top_mul_eLpNorm 2 (Lp.memLp u).1 w).trans
      (mul_le_mul_of_nonneg_right hle_w bot_le)
  exact ⟨(Lp.memLp u).mul hw_top, hle⟩

private def mulBoundedL2 {X : Type*} [MeasurableSpace X] (π : Measure X) {w : X → ℝ}
    (hw : Measurable w) {M : ℝ} (hM0 : 0 ≤ M) (hw_bdd : ∀ x, |w x| ≤ M) :
    Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
  LinearMap.mkContinuous
    { toFun := fun u ↦ (memLp_mul_of_bdd π hw hw_bdd u).1.toLp (fun x ↦ w x * u x)
      map_add' := fun u v ↦ by
        ext1
        have huv := memLp_mul_of_bdd π hw hw_bdd (u + v)
        have hu := memLp_mul_of_bdd π hw hw_bdd u
        have hv := memLp_mul_of_bdd π hw hw_bdd v
        filter_upwards [MemLp.coeFn_toLp huv.1, Lp.coeFn_add (hu.1.toLp _) (hv.1.toLp _),
          MemLp.coeFn_toLp hu.1, MemLp.coeFn_toLp hv.1, Lp.coeFn_add u v] with x h1 h2 h3 h4 h5
        rw [h1, h2, Pi.add_apply, h3, h4, h5, Pi.add_apply, mul_add]
      map_smul' := fun c u ↦ by
        dsimp only [RingHom.id_apply]
        ext1
        have hcu := memLp_mul_of_bdd π hw hw_bdd (c • u)
        have hu := memLp_mul_of_bdd π hw hw_bdd u
        filter_upwards [MemLp.coeFn_toLp hcu.1, Lp.coeFn_smul c (hu.1.toLp _),
          MemLp.coeFn_toLp hu.1, Lp.coeFn_smul c u] with x h1 h2 h3 h4
        rw [h1, h2, Pi.smul_apply, h3, h4, Pi.smul_apply, smul_eq_mul, smul_eq_mul, mul_left_comm] }
    M
    (fun u ↦ by
      dsimp only [LinearMap.coe_mk, AddHom.coe_mk]
      rw [Lp.norm_toLp, Lp.norm_def]
      have hfin : ENNReal.ofReal M * eLpNorm u 2 π ≠ ∞ :=
        ENNReal.mul_ne_top ENNReal.ofReal_ne_top (Lp.eLpNorm_ne_top u)
      have hreal := ENNReal.toReal_mono hfin (memLp_mul_of_bdd π hw hw_bdd u).2
      rwa [ENNReal.toReal_mul, ENNReal.toReal_ofReal hM0] at hreal)

private lemma coeFn_mulBoundedL2 {X : Type*} [MeasurableSpace X] (π : Measure X) {w : X → ℝ}
    (hw : Measurable w) {M : ℝ} (hM0 : 0 ≤ M) (hw_bdd : ∀ x, |w x| ≤ M) (u : Lp ℝ 2 π) :
    (mulBoundedL2 π hw hM0 hw_bdd u : X → ℝ) =ᵐ[π] fun x ↦ w x * u x :=
  MemLp.coeFn_toLp (memLp_mul_of_bdd π hw hw_bdd u).1

private lemma isSelfAdjoint_mulBoundedL2 {X : Type*} [MeasurableSpace X] (π : Measure X)
    {w : X → ℝ} (hw : Measurable w) {M : ℝ} (hM0 : 0 ≤ M) (hw_bdd : ∀ x, |w x| ≤ M) :
    IsSelfAdjoint (mulBoundedL2 π hw hM0 hw_bdd) := by
  rw [ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric]
  intro u v
  simp only [ContinuousLinearMap.coe_coe, L2.inner_def]
  refine integral_congr_ae ?_
  filter_upwards [coeFn_mulBoundedL2 π hw hM0 hw_bdd u,
    coeFn_mulBoundedL2 π hw hM0 hw_bdd v] with x hu hv
  simp only [RCLike.inner_apply, conj_trivial, hu, hv]; ring

private lemma norm_jiangBlockStepOp_le {X : Type*} [MeasurableSpace X] {π : Measure X}
    [IsProbabilityMeasure π] {ρ : ℝ} (hρ0 : 0 ≤ ρ) {c s : ℝ} (hc : 0 < c) (hs0 : 0 ≤ s)
    (h5 : 5 * c * s < 1 - ρ) {f : X → ℝ} (hf_meas : Measurable f)
    (hf_mean : ∫ x, f x ∂π = 0) (hf_bdd : ∀ x, |f x| ≤ c) :
    let D : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
      meanProjL2 π + Real.sqrt ρ • (ContinuousLinearMap.id ℝ (Lp ℝ 2 π) - meanProjL2 π)
    let E : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
      mulBoundedL2 π (hf_meas.const_mul s).exp (Real.exp_pos (s * c)).le
        (fun x ↦ by
          rw [abs_of_pos (Real.exp_pos _)]
          exact Real.exp_le_exp.mpr (by
            calc s * f x ≤ s * |f x| := mul_le_mul_of_nonneg_left (le_abs_self _) hs0
              _ ≤ s * c := mul_le_mul_of_nonneg_left (hf_bdd x) hs0))
    ‖D ∘L E ∘L D‖ ≤
      Real.exp ((∫ x, f x ^ 2 ∂π) / c ^ 2 * (Real.exp (s * c) - 1 - s * c) +
        (∫ x, f x ^ 2 ∂π) * ρ * s ^ 2 / (1 - ρ - 5 * c * s)) := by
  intro D E
  have hD_sa : IsSelfAdjoint D := by
    rw [ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric]
    intro x y
    have hsP : ⟪meanProjL2 π x, y⟫_ℝ = ⟪x, meanProjL2 π y⟫_ℝ :=
      ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp (isSelfAdjoint_meanProjL2 π) x y
    change ⟪D x, y⟫_ℝ = ⟪x, D y⟫_ℝ
    simp only [D, add_apply, smul_apply, sub_apply, ContinuousLinearMap.id_apply,
      inner_add_left, inner_add_right, inner_smul_left, inner_smul_right,
      inner_sub_left, inner_sub_right, conj_trivial]
    rw [hsP]
  have hE_sa : IsSelfAdjoint E := isSelfAdjoint_mulBoundedL2 π _ _ _
  have hDED_sa : IsSelfAdjoint (D ∘L E ∘L D) := by
    rw [ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric]
    have hsD := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hD_sa
    have hsE := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hE_sa
    intro x y
    change ⟪D (E (D x)), y⟫_ℝ = ⟪x, D (E (D y))⟫_ℝ
    have h1 : ⟪D (E (D x)), y⟫_ℝ = ⟪E (D x), D y⟫_ℝ := hsD (E (D x)) y
    have h2 : ⟪E (D x), D y⟫_ℝ = ⟪D x, E (D y)⟫_ℝ := hsE (D x) (D y)
    have h3 : ⟪D x, E (D y)⟫_ℝ = ⟪x, D (E (D y))⟫_ℝ := hsD x (E (D y))
    exact (h1.trans h2).trans h3
  have hDED_inner : ∀ u : Lp ℝ 2 π,
      ⟪(D ∘L E ∘L D) u, u⟫_ℝ = ∫ x, Real.exp (s * f x) * (D u : X → ℝ) x ^ 2 ∂π := fun u ↦ by
    have hsymmD := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hD_sa
    calc ⟪(D ∘L E ∘L D) u, u⟫_ℝ
        = ⟪D (E (D u)), u⟫_ℝ := rfl
      _ = ⟪E (D u), D u⟫_ℝ := hsymmD _ _
      _ = ∫ x, Real.exp (s * f x) * (D u : X → ℝ) x ^ 2 ∂π := by
          rw [L2.inner_def]
          refine integral_congr_ae ?_
          filter_upwards [coeFn_mulBoundedL2 π _ _ _ (D u)] with x hx
          simp only [RCLike.inner_apply, conj_trivial]
          rw [hx]; ring
  have hDED_pos : ∀ u : Lp ℝ 2 π, 0 ≤ ⟪(D ∘L E ∘L D) u, u⟫_ℝ := fun u ↦ by
    rw [hDED_inner]
    exact integral_nonneg fun x ↦ mul_nonneg (Real.exp_pos _).le (sq_nonneg _)
  set σsq : ℝ := ∫ x, f x ^ 2 ∂π
  have hσsq_nonneg : 0 ≤ σsq := integral_nonneg fun x ↦ sq_nonneg _
  set R : ℝ := σsq / c ^ 2 * (Real.exp (s * c) - 1 - s * c) +
    σsq * ρ * s ^ 2 / (1 - ρ - 5 * c * s)
  refine opNorm_le_of_isSelfAdjoint_nonneg hDED_sa hDED_pos (Real.exp_pos R).le fun u hu ↦ ?_
  set γ : ℝ := ∫ x, (u : X → ℝ) x ∂π
  set v : Lp ℝ 2 π := u - meanProjL2 π u
  have hv_cent : ∫ x, (v : X → ℝ) x ∂π = 0 :=
    mem_centeredL2_iff.mp (sub_meanProjL2_mem_centeredL2 π u)
  have hnorm_γ : ‖meanProjL2 π u‖ = |γ| := by
    rw [meanProjL2_apply, Lp.norm_const' (2 : ℝ≥0∞) π γ two_ne_zero ENNReal.ofNat_ne_top]
    simp [probReal_univ]
  have hpyth : γ ^ 2 + ‖v‖ ^ 2 = 1 := by
    have h := norm_sq_eq_norm_sq_meanProjL2_add_sub π u
    rw [hu, one_pow, hnorm_γ, sq_abs] at h
    exact h.symm
  have hγ_le1 : |γ| ≤ 1 := by
    have h : |γ| ^ 2 ≤ 1 ^ 2 := by rw [sq_abs]; linarith [sq_nonneg ‖v‖]
    exact le_of_sq_le_sq h zero_le_one
  have hDu_eq : D u = Lp.const 2 π γ + Real.sqrt ρ • v := by
    simp only [D, v, add_apply, smul_apply, sub_apply, ContinuousLinearMap.id_apply]
    rfl
  have hDu_coe : (D u : X → ℝ) =ᵐ[π] fun x ↦ γ + Real.sqrt ρ * (v : X → ℝ) x := by
    rw [hDu_eq]
    filter_upwards [Lp.coeFn_add (Lp.const 2 π γ) (Real.sqrt ρ • v),
      Lp.coeFn_const 2 π γ, Lp.coeFn_smul (Real.sqrt ρ) v] with x h1 h2 h3
    rw [h1, Pi.add_apply, h2, h3, Pi.smul_apply, Function.const_apply, smul_eq_mul]
  have hsc_le : ∀ x, s * f x ≤ s * c := fun x ↦
    calc s * f x ≤ s * |f x| := mul_le_mul_of_nonneg_left (le_abs_self _) hs0
      _ ≤ s * c := mul_le_mul_of_nonneg_left (hf_bdd x) hs0
  have hexp_sub_bdd : ∀ x, |Real.exp (s * f x) - 1| ≤ Real.exp (s * c) + 1 := fun x ↦ by
    have hle := Real.exp_le_exp.mpr (hsc_le x)
    calc |Real.exp (s * f x) - 1| ≤ |Real.exp (s * f x)| + |1| := abs_sub _ _
      _ = Real.exp (s * f x) + 1 := by rw [abs_of_pos (Real.exp_pos _), abs_one]
      _ ≤ Real.exp (s * c) + 1 := by linarith
  have hf_int : Integrable f π :=
    Integrable.of_bound hf_meas.aestronglyMeasurable c
      (ae_of_all π fun x ↦ by rw [Real.norm_eq_abs]; exact hf_bdd x)
  have hf_sq_int : Integrable (fun x ↦ f x ^ 2) π :=
    Integrable.of_bound (hf_meas.pow_const 2).aestronglyMeasurable (c ^ 2) (ae_of_all π fun x ↦ by
      rw [Real.norm_eq_abs, abs_pow]
      exact pow_le_pow_left₀ (abs_nonneg _) (hf_bdd x) 2)
  have hexp_int : Integrable (fun x ↦ Real.exp (s * f x)) π :=
    Integrable.of_bound (hf_meas.const_mul s).exp.aestronglyMeasurable (Real.exp (s * c))
      (ae_of_all π fun x ↦ by
        rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
        exact Real.exp_le_exp.mpr (hsc_le x))
  have hv_int : Integrable v π := (Lp.memLp v).integrable one_le_two
  have hv_sq_int : Integrable (fun x ↦ (v : X → ℝ) x ^ 2) π := (Lp.memLp v).integrable_sq
  have hexp_sub_v_int : Integrable (fun x ↦ (Real.exp (s * f x) - 1) * (v : X → ℝ) x) π :=
    Integrable.bdd_mul hv_int (c := Real.exp (s * c) + 1)
      ((hf_meas.const_mul s).exp.sub measurable_const).aestronglyMeasurable
      (ae_of_all π fun x ↦ by rw [Real.norm_eq_abs]; exact hexp_sub_bdd x)
  have hexp_vsq_int : Integrable (fun x ↦ Real.exp (s * f x) * (v : X → ℝ) x ^ 2) π :=
    Integrable.bdd_mul hv_sq_int (c := Real.exp (s * c))
      (hf_meas.const_mul s).exp.aestronglyMeasurable (ae_of_all π fun x ↦ by
        rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
        exact Real.exp_le_exp.mpr (hsc_le x))
  set a : ℝ := ∫ x, Real.exp (s * f x) ∂π
  have hquad_eq : ⟪(D ∘L E ∘L D) u, u⟫_ℝ =
      γ ^ 2 * a + 2 * γ * Real.sqrt ρ * (∫ x, (Real.exp (s * f x) - 1) * (v : X → ℝ) x ∂π) +
        ρ * ∫ x, Real.exp (s * f x) * (v : X → ℝ) x ^ 2 ∂π := by
    rw [hDED_inner]
    let g1 : X → ℝ := fun x ↦ γ ^ 2 * Real.exp (s * f x)
    let g2 : X → ℝ := fun x ↦ 2 * γ * Real.sqrt ρ * ((Real.exp (s * f x) - 1) * (v : X → ℝ) x)
    let g3 : X → ℝ := fun x ↦ 2 * γ * Real.sqrt ρ * (v : X → ℝ) x
    let g4 : X → ℝ := fun x ↦ ρ * (Real.exp (s * f x) * (v : X → ℝ) x ^ 2)
    have hg1 : Integrable g1 π := hexp_int.const_mul (γ ^ 2)
    have hg2 : Integrable g2 π := hexp_sub_v_int.const_mul _
    have hg3 : Integrable g3 π := hv_int.const_mul _
    have hg4 : Integrable g4 π := hexp_vsq_int.const_mul ρ
    have hcongr : (fun x ↦ Real.exp (s * f x) * (D u : X → ℝ) x ^ 2) =ᵐ[π]
        fun x ↦ (g1 x + (g2 x + g3 x)) + g4 x := by
      filter_upwards [hDu_coe] with x hx
      dsimp only [g1, g2, g3, g4]
      rw [hx]
      have hsq_ρ : Real.sqrt ρ ^ 2 = ρ := Real.sq_sqrt hρ0
      ring_nf; rw [hsq_ρ]; ring
    rw [integral_congr_ae hcongr,
      integral_add (f := fun x ↦ g1 x + (g2 x + g3 x)) (g := g4) (hg1.add (hg2.add hg3)) hg4,
      integral_add (f := g1) (g := fun x ↦ g2 x + g3 x) hg1 (hg2.add hg3),
      integral_add (f := g2) (g := g3) hg2 hg3]
    dsimp only [g1, g2, g3, g4]
    rw [integral_const_mul, integral_const_mul, integral_const_mul, integral_const_mul,
      hv_cent, mul_zero, add_zero]
  have ha_ge1 : 1 ≤ a := by
    have hlin : ∀ x, (1 : ℝ) + s * f x ≤ Real.exp (s * f x) := fun x ↦ by
      linarith [Real.add_one_le_exp (s * f x)]
    have h1 : Integrable (fun _ : X ↦ (1 : ℝ)) π := integrable_const 1
    have h2 : Integrable (fun x : X ↦ s * f x) π := hf_int.const_mul s
    have hmono := integral_mono (f := fun x ↦ (1 : ℝ) + s * f x) (h1.add h2) hexp_int hlin
    rw [integral_add h1 h2, integral_const, probReal_univ, one_smul, integral_const_mul,
      hf_mean, mul_zero, add_zero] at hmono
    exact hmono
  have ha_le : a ≤ 1 + σsq / c ^ 2 * (Real.exp (s * c) - 1 - s * c) := by
    rcases eq_or_lt_of_le hs0 with rfl | hs_pos
    · simp [a]
    · have hsc : 0 < s * c := mul_pos hs_pos hc
      let hA : X → ℝ := fun _ ↦ 1
      let hB : X → ℝ := fun x ↦ s * f x
      let hC : X → ℝ := fun x ↦ (f x ^ 2 / c ^ 2) * (Real.exp (s * c) - 1 - s * c)
      have hpwise : ∀ x, Real.exp (s * f x) ≤ (hA x + hB x) + hC x := fun x ↦ by
        dsimp only [hA, hB, hC]
        have h := exp_sub_one_sub_le_quad hsc (y := s * f x) (by
          rw [abs_mul, abs_of_pos hs_pos]
          exact mul_le_mul_of_nonneg_left (hf_bdd x) hs0)
        have hratio : (s * f x) ^ 2 / (s * c) ^ 2 = f x ^ 2 / c ^ 2 := by
          rw [mul_pow, mul_pow, mul_div_mul_left _ _ (pow_ne_zero 2 hs_pos.ne')]
        rw [hratio] at h; linarith
      have hiA : Integrable hA π := integrable_const 1
      have hiB : Integrable hB π := hf_int.const_mul s
      have hiC : Integrable hC π := (hf_sq_int.div_const (c ^ 2)).mul_const _
      have hmono := integral_mono (g := fun x ↦ (hA x + hB x) + hC x)
        hexp_int ((hiA.add hiB).add hiC) hpwise
      rw [integral_add (f := fun x ↦ hA x + hB x) (g := hC) (hiA.add hiB) hiC,
        integral_add (f := hA) (g := hB) hiA hiB] at hmono
      dsimp only [hA, hB, hC] at hmono
      rwa [integral_const, probReal_univ, one_smul, integral_const_mul, hf_mean, mul_zero, add_zero,
        integral_mul_const, integral_div] at hmono
  have hmem_expsub : MemLp (fun x ↦ Real.exp (s * f x) - 1) 2 π :=
    MemLp.of_bound ((hf_meas.const_mul s).exp.sub measurable_const).aestronglyMeasurable
      (Real.exp (s * c) + 1) (ae_of_all π fun x ↦ by
        rw [Real.norm_eq_abs]; exact hexp_sub_bdd x)
  let wLp : Lp ℝ 2 π := hmem_expsub.toLp (fun x ↦ Real.exp (s * f x) - 1)
  have hcross_cs : |∫ x, (Real.exp (s * f x) - 1) * (v : X → ℝ) x ∂π| ≤ ‖wLp‖ * ‖v‖ := by
    have heq : ∫ x, (Real.exp (s * f x) - 1) * (v : X → ℝ) x ∂π = ⟪wLp, v⟫_ℝ := by
      rw [L2.inner_def]
      refine integral_congr_ae ?_
      filter_upwards [MemLp.coeFn_toLp hmem_expsub] with x hx
      rw [RCLike.inner_apply, conj_trivial, hx, mul_comm]
    rw [heq]; exact abs_real_inner_le_norm wLp v
  have hwLp_sq_le : ‖wLp‖ ^ 2 ≤ (σsq / c ^ 2) * (Real.exp (s * c) - 1) ^ 2 := by
    have hnorm_sq : ‖wLp‖ ^ 2 = ∫ x, (Real.exp (s * f x) - 1) ^ 2 ∂π := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      refine integral_congr_ae ?_
      filter_upwards [MemLp.coeFn_toLp hmem_expsub] with x hx
      rw [RCLike.inner_apply, conj_trivial, hx, sq]
    rw [hnorm_sq]
    rcases eq_or_lt_of_le hs0 with rfl | hs_pos
    · simp
    · have hsc : 0 < s * c := mul_pos hs_pos hc
      have hpwise : ∀ x, (Real.exp (s * f x) - 1) ^ 2 ≤
          (f x ^ 2 / c ^ 2) * (Real.exp (s * c) - 1) ^ 2 := fun x ↦ by
        have h := exp_sub_one_sq_le_quad hsc (y := s * f x) (by
          rw [abs_mul, abs_of_pos hs_pos]
          exact mul_le_mul_of_nonneg_left (hf_bdd x) hs0)
        have hratio : (s * f x) ^ 2 / (s * c) ^ 2 = f x ^ 2 / c ^ 2 := by
          rw [mul_pow, mul_pow, mul_div_mul_left _ _ (pow_ne_zero 2 hs_pos.ne')]
        rwa [hratio] at h
      have hmono := integral_mono hmem_expsub.integrable_sq
        ((hf_sq_int.div_const (c ^ 2)).mul_const _) hpwise
      rwa [integral_mul_const, integral_div] at hmono
  have hvsq_bound : ∫ x, Real.exp (s * f x) * (v : X → ℝ) x ^ 2 ∂π ≤
      Real.exp (s * c) * ‖v‖ ^ 2 := by
    have hv_norm_sq : ‖v‖ ^ 2 = ∫ x, (v : X → ℝ) x ^ 2 ∂π := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      exact integral_congr_ae (ae_of_all π fun x ↦ by simp [sq])
    rw [hv_norm_sq, ← integral_const_mul]
    refine integral_mono hexp_vsq_int (hv_sq_int.const_mul _) fun x ↦ ?_
    exact mul_le_mul_of_nonneg_right (Real.exp_le_exp.mpr (hsc_le x)) (sq_nonneg _)
  set b : ℝ := Real.sqrt ρ * ‖wLp‖
  have hb_nonneg : 0 ≤ b := mul_nonneg (Real.sqrt_nonneg ρ) (norm_nonneg wLp)
  have hstep1 : ⟪(D ∘L E ∘L D) u, u⟫_ℝ ≤
      γ ^ 2 * a + 2 * |γ| * b * ‖v‖ + ρ * Real.exp (s * c) * ‖v‖ ^ 2 := by
    rw [hquad_eq]
    have hmid : 2 * γ * Real.sqrt ρ * ∫ x, (Real.exp (s * f x) - 1) * (v : X → ℝ) x ∂π ≤
        2 * |γ| * b * ‖v‖ := by
      calc 2 * γ * Real.sqrt ρ * ∫ x, (Real.exp (s * f x) - 1) * (v : X → ℝ) x ∂π
          ≤ |2 * γ * Real.sqrt ρ * ∫ x, (Real.exp (s * f x) - 1) * (v : X → ℝ) x ∂π| :=
            le_abs_self _
        _ = 2 * |γ| * Real.sqrt ρ * |∫ x, (Real.exp (s * f x) - 1) * (v : X → ℝ) x ∂π| := by
            rw [abs_mul, abs_mul, abs_mul, abs_of_nonneg zero_le_two,
              abs_of_nonneg (Real.sqrt_nonneg ρ)]
        _ ≤ 2 * |γ| * Real.sqrt ρ * (‖wLp‖ * ‖v‖) :=
            mul_le_mul_of_nonneg_left hcross_cs (by positivity)
        _ = 2 * |γ| * b * ‖v‖ := by dsimp [b]; ring
    have hlast : ρ * ∫ x, Real.exp (s * f x) * (v : X → ℝ) x ^ 2 ∂π ≤
        ρ * Real.exp (s * c) * ‖v‖ ^ 2 := by
      calc ρ * ∫ x, Real.exp (s * f x) * (v : X → ℝ) x ^ 2 ∂π
          ≤ ρ * (Real.exp (s * c) * ‖v‖ ^ 2) := mul_le_mul_of_nonneg_left hvsq_bound hρ0
        _ = ρ * Real.exp (s * c) * ‖v‖ ^ 2 := (mul_assoc _ _ _).symm
    linarith
  have h5u : 5 * (s * c) < 1 - ρ := by linarith
  obtain ⟨hden_pos, hrat⟩ := jiang_rational_step_bound hρ0 (mul_nonneg hs0 hc.le) h5u
  have ha_sub_pos : 0 < a - ρ * Real.exp (s * c) := by linarith
  have hcomplete_sq : γ ^ 2 * a + 2 * |γ| * b * ‖v‖ + ρ * Real.exp (s * c) * ‖v‖ ^ 2 ≤
      a + b ^ 2 / (a - ρ * Real.exp (s * c)) := by
    have hγ_sq : γ ^ 2 = 1 - ‖v‖ ^ 2 := by linarith
    have h2 : 2 * |γ| * b * ‖v‖ ≤ 2 * b * ‖v‖ := by
      have h1 : |γ| * (2 * b * ‖v‖) ≤ 1 * (2 * b * ‖v‖) :=
        mul_le_mul_of_nonneg_right hγ_le1 (by positivity)
      linarith
    have hsq_nonneg : 0 ≤ (a - ρ * Real.exp (s * c)) *
        (‖v‖ - b / (a - ρ * Real.exp (s * c))) ^ 2 := by positivity
    have hexp_alg : a - (a - ρ * Real.exp (s * c)) * ‖v‖ ^ 2 + 2 * b * ‖v‖ =
        a + b ^ 2 / (a - ρ * Real.exp (s * c)) -
          (a - ρ * Real.exp (s * c)) * (‖v‖ - b / (a - ρ * Real.exp (s * c))) ^ 2 := by
      have hne : a - ρ * Real.exp (s * c) ≠ 0 := ha_sub_pos.ne'
      field_simp; ring
    calc γ ^ 2 * a + 2 * |γ| * b * ‖v‖ + ρ * Real.exp (s * c) * ‖v‖ ^ 2
        ≤ (1 - ‖v‖ ^ 2) * a + 2 * b * ‖v‖ + ρ * Real.exp (s * c) * ‖v‖ ^ 2 := by
          rw [hγ_sq]; linarith
      _ = a - (a - ρ * Real.exp (s * c)) * ‖v‖ ^ 2 + 2 * b * ‖v‖ := by ring
      _ ≤ a + b ^ 2 / (a - ρ * Real.exp (s * c)) := by linarith
  have hb_sq_le : b ^ 2 ≤ ρ * (σsq / c ^ 2) * (Real.exp (s * c) - 1) ^ 2 := by
    dsimp [b]
    rw [mul_pow, Real.sq_sqrt hρ0, mul_assoc]
    exact mul_le_mul_of_nonneg_left hwLp_sq_le hρ0
  have hfrac_le : b ^ 2 / (a - ρ * Real.exp (s * c)) ≤
      σsq * ρ * s ^ 2 / (1 - ρ - 5 * c * s) := by
    calc b ^ 2 / (a - ρ * Real.exp (s * c))
        ≤ (ρ * (σsq / c ^ 2) * (Real.exp (s * c) - 1) ^ 2) / (1 - ρ * Real.exp (s * c)) :=
          div_le_div₀ (by positivity) hb_sq_le hden_pos (by linarith)
      _ = (σsq / c ^ 2) * (ρ * (Real.exp (s * c) - 1) ^ 2 / (1 - ρ * Real.exp (s * c))) := by
          ring
      _ ≤ (σsq / c ^ 2) * (ρ * (s * c) ^ 2 / (1 - ρ - 5 * (s * c))) :=
          mul_le_mul_of_nonneg_left hrat (div_nonneg hσsq_nonneg (sq_nonneg c))
      _ = σsq * ρ * s ^ 2 / (1 - ρ - 5 * c * s) := by
          have hc_ne : c ^ 2 ≠ 0 := pow_ne_zero 2 hc.ne'
          rw [mul_pow, show 5 * (s * c) = 5 * c * s by ring]
          field_simp
  calc ⟪(D ∘L E ∘L D) u, u⟫_ℝ
      ≤ a + b ^ 2 / (a - ρ * Real.exp (s * c)) := hstep1.trans hcomplete_sq
    _ ≤ 1 + R := by dsimp [R]; linarith
    _ ≤ Real.exp R := by linarith [Real.add_one_le_exp R]

private lemma exists_jiangBlockFactorization {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsProbabilityMeasure π]
    (hπ : P.Invariant π) :
    let ρ := markovSpectralRadius P hπ
    let D : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
      meanProjL2 π + Real.sqrt ρ • (ContinuousLinearMap.id ℝ (Lp ℝ 2 π) - meanProjL2 π)
    ∃ Ptilde : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π,
      ‖Ptilde‖ ≤ 1 ∧ markovL2Op P hπ = D ∘L Ptilde ∘L D ∧
      D (Lp.const 2 π 1) = Lp.const 2 π 1 := by
  intro ρ D
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  have hD_one : D (Lp.const 2 π 1) = Lp.const 2 π 1 := by simp [D]
  rcases eq_or_lt_of_le hρ0 with hρ_eq | hρ_pos
  · have hTP_eq : markovL2Op P hπ = meanProjL2 π := by
      have h0 : ‖markovL2Op P hπ - meanProjL2 π‖ = 0 := by
        rw [← markovSpectralRadius_eq_norm_sub_meanProjL2 P hπ]
        exact hρ_eq.symm
      exact sub_eq_zero.mp (norm_eq_zero.mp h0)
    have hD_eq : D = meanProjL2 π := by
      ext1 u; simp [D, ← hρ_eq]
    refine ⟨ContinuousLinearMap.id ℝ (Lp ℝ 2 π), ContinuousLinearMap.norm_id_le, ?_, hD_one⟩
    rw [hTP_eq, hD_eq]
    ext1 u; simp
  · let Ptilde : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
      meanProjL2 π + ρ⁻¹ • (markovL2Op P hπ - meanProjL2 π)
    have hnorm : ‖Ptilde‖ ≤ 1 := by
      refine ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun u ↦ ?_
      rw [one_mul]
      let w0 : Lp ℝ 2 π := (markovL2Op P hπ - meanProjL2 π) u
      have hw0_cent : w0 ∈ centeredL2 π := by
        rw [← meanProjL2_eq_zero_iff]
        have hcomp : meanProjL2 π (markovL2Op P hπ u) = meanProjL2 π u := by
          rw [← ContinuousLinearMap.comp_apply, meanProjL2_comp_markovL2Op]
        change meanProjL2 π ((markovL2Op P hπ - meanProjL2 π) u) = 0
        rw [sub_apply, map_sub, hcomp, meanProjL2_idem, sub_self]
      have horth : ⟪meanProjL2 π u, ρ⁻¹ • w0⟫_ℝ = 0 :=
        inner_const_of_mem_centeredL2 _ ((centeredL2 π).smul_mem ρ⁻¹ hw0_cent)
      have hsq_apply : ‖Ptilde u‖ ^ 2 = ‖meanProjL2 π u‖ ^ 2 + ‖ρ⁻¹ • w0‖ ^ 2 := by
        change ‖meanProjL2 π u + ρ⁻¹ • w0‖ ^ 2 = _
        rw [norm_add_sq_real, horth]; ring
      have hw0_le : ‖ρ⁻¹ • w0‖ ≤ ‖u - meanProjL2 π u‖ := by
        let g : centeredL2 π := ⟨u - meanProjL2 π u, sub_meanProjL2_mem_centeredL2 π u⟩
        have h1 : w0 = (centeredMarkovL2Op P hπ g).1 := by
          have hcomp : markovL2Op P hπ (meanProjL2 π u) = meanProjL2 π u := by
            rw [← ContinuousLinearMap.comp_apply, markovL2Op_comp_meanProjL2]
          change (markovL2Op P hπ - meanProjL2 π) u = markovL2Op P hπ (u - meanProjL2 π u)
          rw [sub_apply, map_sub, hcomp]
        have h2 : ‖w0‖ ≤ ρ * ‖u - meanProjL2 π u‖ := by
          rw [h1, Submodule.norm_coe]
          exact (centeredMarkovL2Op P hπ).le_opNorm g
        rw [norm_smul, Real.norm_of_nonneg (inv_nonneg.mpr hρ0)]
        calc ρ⁻¹ * ‖w0‖ ≤ ρ⁻¹ * (ρ * ‖u - meanProjL2 π u‖) :=
              mul_le_mul_of_nonneg_left h2 (inv_nonneg.mpr hρ0)
          _ = ‖u - meanProjL2 π u‖ := inv_mul_cancel_left₀ hρ_pos.ne' _
      have hsq_le : ‖Ptilde u‖ ^ 2 ≤ ‖u‖ ^ 2 := by
        rw [hsq_apply, norm_sq_eq_norm_sq_meanProjL2_add_sub π u]
        exact add_le_add_right (pow_le_pow_left₀ (norm_nonneg _) hw0_le 2) _
      exact le_of_sq_le_sq hsq_le (norm_nonneg u)
    have hfac : markovL2Op P hπ = D ∘L Ptilde ∘L D := by
      ext1 u
      set p0 := meanProjL2 π u with hp0_def
      set v0 := u - p0 with hv0_def
      set w0 := (markovL2Op P hπ - meanProjL2 π) u with hw0_def
      have hp0_idem : meanProjL2 π p0 = p0 := meanProjL2_idem π u
      have hv0_mean : meanProjL2 π v0 = 0 := by
        rw [hv0_def, map_sub, hp0_idem, sub_self]
      have hw0_mean : meanProjL2 π w0 = 0 := by
        have hcomp : meanProjL2 π (markovL2Op P hπ u) = p0 := by
          rw [hp0_def, ← ContinuousLinearMap.comp_apply, meanProjL2_comp_markovL2Op]
        rw [hw0_def, sub_apply, map_sub, hcomp, hp0_idem, sub_self]
      have hTP_p0 : markovL2Op P hπ p0 = p0 := by
        rw [hp0_def, ← ContinuousLinearMap.comp_apply, markovL2Op_comp_meanProjL2]
      have hsub_p0 : (markovL2Op P hπ - meanProjL2 π) p0 = 0 := by
        rw [sub_apply, hTP_p0, hp0_idem, sub_self]
      have hsub_v0 : (markovL2Op P hπ - meanProjL2 π) v0 = w0 := by
        rw [hv0_def, hw0_def, sub_apply, sub_apply, map_sub, map_sub, hTP_p0, hp0_idem,
          sub_sub_sub_cancel_right]
      have hDu : D u = p0 + Real.sqrt ρ • v0 := rfl
      have hPDu : Ptilde (D u) = p0 + (ρ⁻¹ * Real.sqrt ρ) • w0 := by
        change (meanProjL2 π + ρ⁻¹ • (markovL2Op P hπ - meanProjL2 π)) (D u) = _
        rw [hDu, add_apply, map_add, map_smul, hp0_idem, hv0_mean, smul_zero, add_zero,
          smul_apply, map_add, map_smul, hsub_p0, hsub_v0, zero_add, smul_smul]
      have hDPDu : D (Ptilde (D u)) = markovL2Op P hπ u := by
        change (meanProjL2 π + Real.sqrt ρ • (ContinuousLinearMap.id ℝ (Lp ℝ 2 π) - meanProjL2 π))
          (Ptilde (D u)) = _
        rw [hPDu, add_apply, map_add, map_smul, hp0_idem, hw0_mean, smul_zero, add_zero,
          smul_apply, map_add, map_smul, sub_apply, ContinuousLinearMap.id_apply, hp0_idem,
          sub_self, zero_add, sub_apply, ContinuousLinearMap.id_apply, hw0_mean, sub_zero,
          smul_smul]
        have hmul_ρ : Real.sqrt ρ * (ρ⁻¹ * Real.sqrt ρ) = 1 := by
          rw [mul_left_comm, ← sq, Real.sq_sqrt hρ0, inv_mul_cancel₀ hρ_pos.ne']
        rw [hmul_ρ, one_smul, hw0_def, sub_apply, ← hp0_def, add_sub_cancel]
      exact hDPDu.symm
    exact ⟨Ptilde, hnorm, hfac, hD_one⟩

/-- Recursive backward Markov expectation operator sequence for path-space exponential products. -/
private def pathExpVec {X : Type*} [MeasurableSpace X] (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} [IsProbabilityMeasure π] (hπ : P.Invariant π) (s c : ℝ) (f : ℕ → X → ℝ)
    (hf_meas : ∀ t, Measurable (f t)) (hf_bdd : ∀ t x, |f t x| ≤ c) :
    ℕ → Lp ℝ 2 π
  | 0 => Lp.const 2 π 1
  | k + 1 =>
    let M := Real.exp (|s| * c)
    have hM0 : 0 ≤ M := (Real.exp_pos _).le
    have hw_bdd : ∀ t x, |Real.exp (s * f t x)| ≤ M := fun t x ↦ by
      rw [abs_of_pos (Real.exp_pos _)]
      exact Real.exp_le_exp.mpr ((le_abs_self _).trans
        (by rw [abs_mul]; exact mul_le_mul_of_nonneg_left (hf_bdd t x) (abs_nonneg s)))
    let E0 := mulBoundedL2 π (hf_meas 0 |>.const_mul s).exp hM0 (hw_bdd 0)
    E0 (markovL2Op P hπ (pathExpVec P hπ s c (fun t ↦ f (t + 1))
      (fun t ↦ hf_meas (t + 1)) (fun t x ↦ hf_bdd (t + 1) x) k))

/-- Pointwise conditional path MGF `x ↦ E_x[exp (s * ∑ t ∈ range T, f t (X_t))]`. -/
private def pathExpDirac {X : Type*} [MeasurableSpace X] (P : Kernel X X) [IsMarkovKernel P]
    (s : ℝ) (f : ℕ → X → ℝ) (T : ℕ) (x : X) : ℝ :=
  ∫ ω, Real.exp (s * ∑ t ∈ Finset.range T, f t (ω t)) ∂(P.markovChainKernel x)

private lemma pathExpDirac_succ {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] (s c : ℝ) (f : ℕ → X → ℝ)
    (hf_meas : ∀ t, Measurable (f t)) (hf_bdd : ∀ t x, |f t x| ≤ c) (k : ℕ) (x : X) :
    pathExpDirac P s f (k + 1) x =
      Real.exp (s * f 0 x) * markovBochnerFun P (pathExpDirac P s (fun t ↦ f (t + 1)) k) x := by
  let f' : ℕ → X → ℝ := fun t ↦ f (t + 1)
  have hf'_meas : ∀ t, Measurable (f' t) := fun t ↦ hf_meas (t + 1)
  have hf'_bdd : ∀ t y, |f' t y| ≤ c := fun t y ↦ hf_bdd (t + 1) y
  let gTail : (ℕ → X) → ℝ := fun ω ↦ Real.exp (s * ∑ t ∈ Finset.range k, f' t (ω t))
  have hgTail_meas : Measurable gTail :=
    Measurable.exp
      ((Finset.measurable_sum _ fun t _ ↦ (hf'_meas t).comp (measurable_pi_apply t)).const_mul s)
  have hgTail_bdd : ∀ ω, ‖gTail ω‖ ≤ Real.exp (|s| * (k * c)) := fun ω ↦ by
    rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
    refine Real.exp_le_exp.mpr ((le_abs_self _).trans ?_)
    rw [abs_mul]
    refine mul_le_mul_of_nonneg_left ?_ (abs_nonneg s)
    calc |∑ t ∈ Finset.range k, f' t (ω t)|
        ≤ ∑ t ∈ Finset.range k, |f' t (ω t)| := Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _ ∈ Finset.range k, c := Finset.sum_le_sum fun t _ ↦ hf'_bdd t (ω t)
      _ = k * c := by simp
  have hae_f0 : ∀ᵐ ω ∂(markovChainLaw (Measure.dirac x) P), f 0 (ω 0) = f 0 x := by
    have hlaw : HasLaw (fun ω : ℕ → X ↦ f 0 (ω 0)) (Measure.dirac (f 0 x))
        (markovChainLaw (Measure.dirac x) P) := by
      refine ⟨((hf_meas 0).comp (measurable_pi_apply 0)).aemeasurable, ?_⟩
      change ((markovChainLaw (Measure.dirac x) P).map ((f 0) ∘ fun ω : ℕ → X ↦ ω 0)) = _
      rw [← Measure.map_map (hf_meas 0) (measurable_pi_apply 0),
        markovChainLaw_map_eval_zero, Measure.map_dirac' (hf_meas 0)]
    exact hlaw.ae_eq_of_dirac
  have hcongr : (fun ω : ℕ → X ↦ Real.exp (s * ∑ t ∈ Finset.range (k + 1), f t (ω t)))
      =ᵐ[P.markovChainKernel x]
      fun ω ↦ Real.exp (s * f 0 x) * gTail ((shift X)^[1] ω) := by
    rw [Kernel.markovChainKernel_apply]
    filter_upwards [hae_f0] with ω hω0
    rw [Finset.sum_range_succ', mul_add, add_comm, Real.exp_add, hω0]
    rfl
  rw [pathExpDirac, integral_congr_ae hcongr, integral_const_mul]
  congr 1
  rw [Kernel.markovChainKernel_apply]
  have hshift_law : (markovChainLaw (Measure.dirac x) P).map (shift X)^[1] =
      markovChainLaw (P x) P := by
    rw [Measure.markovChainLaw_map_shift_iterate, pow_one, Measure.dirac_bind P.measurable]
  have hgTail_int_Px : Integrable gTail (markovChainLaw (P x) P) :=
    Integrable.of_bound hgTail_meas.aestronglyMeasurable _ (ae_of_all _ hgTail_bdd)
  have h1 : ∫ ω, gTail ((shift X)^[1] ω) ∂(markovChainLaw (Measure.dirac x) P) =
      ∫ η, gTail η ∂(markovChainLaw (P x) P) := by
    rw [← hshift_law,
      integral_map (measurable_shift_iterate 1).aemeasurable
        (by rw [hshift_law]; exact hgTail_int_Px.aestronglyMeasurable)]
  rw [h1, Measure.markovChainLaw_eq_comp]
  have hgTail_comp : Integrable gTail ((P.markovChainKernel ∘ₖ Kernel.const Unit (P x)) ()) := by
    rwa [← Measure.comp_eq_comp_const_apply, ← Measure.markovChainLaw_eq_comp]
  rw [Measure.comp_eq_comp_const_apply, Kernel.integral_comp hgTail_comp]
  rfl

private lemma pathExpVec_ae_eq_pathExpDirac {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsProbabilityMeasure π]
    (hπ : P.Invariant π) (s c : ℝ) :
    ∀ (T : ℕ) (f : ℕ → X → ℝ) (hf_meas : ∀ t, Measurable (f t)) (hf_bdd : ∀ t x, |f t x| ≤ c),
      (pathExpVec P hπ s c f hf_meas hf_bdd T : X → ℝ) =ᵐ[π] pathExpDirac P s f T := by
  intro T
  induction T with
  | zero =>
    intro f hf_meas hf_bdd
    refine (Lp.coeFn_const 2 π (1 : ℝ)).trans (ae_of_all π fun x ↦ ?_)
    simp [pathExpDirac, probReal_univ]
  | succ k ih =>
    intro f hf_meas hf_bdd
    let f' : ℕ → X → ℝ := fun t ↦ f (t + 1)
    have hf'_meas : ∀ t, Measurable (f' t) := fun t ↦ hf_meas (t + 1)
    have hf'_bdd : ∀ t x, |f' t x| ≤ c := fun t x ↦ hf_bdd (t + 1) x
    have ih_k := ih f' hf'_meas hf'_bdd
    have hcomp : (pathExpVec P hπ s c f' hf'_meas hf'_bdd k : X → ℝ) =ᵐ[P ∘ₘ π]
        pathExpDirac P s f' k := by
      rwa [hπ.def]
    have hT_ae : (markovL2Op P hπ (pathExpVec P hπ s c f' hf'_meas hf'_bdd k) : X → ℝ) =ᵐ[π]
        markovBochnerFun P (pathExpDirac P s f' k) := by
      filter_upwards [coeFn_markovL2Op P hπ _, Measure.ae_ae_of_ae_comp hcomp] with x hx1 hx2
      rw [hx1, markovBochnerFun_apply, markovBochnerFun_apply]
      exact integral_congr_ae hx2
    filter_upwards [coeFn_mulBoundedL2 π _ _ _
      (markovL2Op P hπ (pathExpVec P hπ s c f' hf'_meas hf'_bdd k)), hT_ae] with x hx1 hx2
    rw [pathExpVec, hx1, hx2, pathExpDirac_succ P s c f hf_meas hf_bdd k x]

private lemma integral_exp_sum_markovChainLaw_eq_inner_pathExpVec {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsProbabilityMeasure π]
    (hπ : P.Invariant π) (s c : ℝ) :
    ∀ (T : ℕ) (f : ℕ → X → ℝ) (hf_meas : ∀ t, Measurable (f t)) (hf_bdd : ∀ t x, |f t x| ≤ c),
      ∫ ω, Real.exp (s * ∑ t ∈ Finset.range T, f t (ω t)) ∂(markovChainLaw π P) =
        ⟪Lp.const 2 π 1, pathExpVec P hπ s c f hf_meas hf_bdd T⟫_ℝ := by
  intro T f hf_meas hf_bdd
  let G : (ℕ → X) → ℝ := fun ω ↦ Real.exp (s * ∑ t ∈ Finset.range T, f t (ω t))
  have hG_meas : Measurable G :=
    Measurable.exp
      ((Finset.measurable_sum _ fun t _ ↦ (hf_meas t).comp (measurable_pi_apply t)).const_mul s)
  have hG_bdd : ∀ ω, ‖G ω‖ ≤ Real.exp (|s| * (T * c)) := fun ω ↦ by
    rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
    refine Real.exp_le_exp.mpr ((le_abs_self _).trans ?_)
    rw [abs_mul]
    refine mul_le_mul_of_nonneg_left ?_ (abs_nonneg s)
    calc |∑ t ∈ Finset.range T, f t (ω t)|
        ≤ ∑ t ∈ Finset.range T, |f t (ω t)| := Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _ ∈ Finset.range T, c := Finset.sum_le_sum fun t _ ↦ hf_bdd t (ω t)
      _ = T * c := by simp
  have hG_comp : Integrable G ((P.markovChainKernel ∘ₖ Kernel.const Unit π) ()) := by
    rw [← Measure.comp_eq_comp_const_apply, ← Measure.markovChainLaw_eq_comp]
    exact Integrable.of_bound hG_meas.aestronglyMeasurable _ (ae_of_all _ hG_bdd)
  have hint_eq : ∫ ω, G ω ∂(markovChainLaw π P) = ∫ x, pathExpDirac P s f T x ∂π := by
    rw [Measure.markovChainLaw_eq_comp, Measure.comp_eq_comp_const_apply,
      Kernel.integral_comp hG_comp]
    rfl
  rw [hint_eq, L2.inner_def]
  refine integral_congr_ae ?_
  filter_upwards [Lp.coeFn_const 2 π (1 : ℝ),
    pathExpVec_ae_eq_pathExpDirac P hπ s c T f hf_meas hf_bdd] with x h1 h2
  rw [RCLike.inner_apply, conj_trivial, h1, Function.const_apply, mul_one, h2]

/-- Norm propagation along `D_√ρ (pathExpVec ... (k + 1))`: for all `k ≥ 0`, when `s ≥ 0` and
`5 * c * s < 1 - ρ`, `‖D (pathExpVec ... (k + 1))‖` is bounded by the product of the `k + 1`
single-step exponential factors. -/
private lemma norm_D_pathExpVec_succ_le {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsProbabilityMeasure π]
    (hπ : P.Invariant π) {c s : ℝ} (hc : 0 < c) (hs0 : 0 ≤ s)
    (h5 : 5 * c * s < 1 - markovSpectralRadius P hπ) :
    let ρ := markovSpectralRadius P hπ
    let D : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
      meanProjL2 π + Real.sqrt ρ • (ContinuousLinearMap.id ℝ (Lp ℝ 2 π) - meanProjL2 π)
    ∀ (k : ℕ) (f : ℕ → X → ℝ) (hf_meas : ∀ t, Measurable (f t)),
      (∀ t ≤ k, ∫ x, f t x ∂π = 0) → ∀ (hf_bdd : ∀ t x, |f t x| ≤ c),
      ‖D (pathExpVec P hπ s c f hf_meas hf_bdd (k + 1))‖ ≤
        Real.exp (∑ t ∈ Finset.range (k + 1),
          ((∫ x, f t x ^ 2 ∂π) / c ^ 2 * (Real.exp (s * c) - 1 - s * c) +
            (∫ x, f t x ^ 2 ∂π) * ρ * s ^ 2 / (1 - ρ - 5 * c * s))) := by
  intro ρ D
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  obtain ⟨Ptilde, hPtilde_norm, hTP_fac, hD_one⟩ := exists_jiangBlockFactorization P hπ
  have hnorm_one : ‖Lp.const 2 π (1 : ℝ)‖ = 1 := by
    rw [Lp.norm_const' (2 : ℝ≥0∞) π (1 : ℝ) two_ne_zero ENNReal.ofNat_ne_top]
    simp [probReal_univ]
  -- Note that `mulBoundedL2` is independent of the bound proof `M`:
  have hmul_eq : ∀ {w : X → ℝ} (hw : Measurable w) {M₁ M₂ : ℝ} (h1 : 0 ≤ M₁) (h2 : 0 ≤ M₂)
      (hb1 : ∀ x, |w x| ≤ M₁) (hb2 : ∀ x, |w x| ≤ M₂) (u : Lp ℝ 2 π),
      mulBoundedL2 π hw h1 hb1 u = mulBoundedL2 π hw h2 hb2 u := by
    intro w hw M₁ M₂ h1 h2 hb1 hb2 u
    ext1
    exact (coeFn_mulBoundedL2 π hw h1 hb1 u).trans (coeFn_mulBoundedL2 π hw h2 hb2 u).symm
  intro k
  induction k with
  | zero =>
    intro f hf_meas hf_mean hf_bdd
    rw [Finset.sum_range_one]
    have hvec1 : D (pathExpVec P hπ s c f hf_meas hf_bdd 1) =
        (D ∘L mulBoundedL2 π (hf_meas 0 |>.const_mul s).exp (Real.exp_pos (s * c)).le
          (fun x ↦ by
            rw [abs_of_pos (Real.exp_pos _)]
            exact Real.exp_le_exp.mpr (by
              calc s * f 0 x ≤ s * |f 0 x| := mul_le_mul_of_nonneg_left (le_abs_self _) hs0
                _ ≤ s * c := mul_le_mul_of_nonneg_left (hf_bdd 0 x) hs0)) ∘L D)
          (Lp.const 2 π 1) := by
      have hD1 : D (Lp.const 2 π 1) = Lp.const 2 π 1 := hD_one
      simp only [pathExpVec, markovL2Op_const, ContinuousLinearMap.comp_apply]
      rw [hD1]
      exact congrArg D (hmul_eq _ _ _ _ _ _)
    rw [hvec1]
    calc ‖(D ∘L _ ∘L D) (Lp.const 2 π 1)‖
        ≤ ‖D ∘L _ ∘L D‖ * ‖Lp.const 2 π (1 : ℝ)‖ := ContinuousLinearMap.le_opNorm _ _
      _ = ‖D ∘L _ ∘L D‖ := by rw [hnorm_one, mul_one]
      _ ≤ _ := norm_jiangBlockStepOp_le hρ0 hc hs0 h5 (hf_meas 0) (hf_mean 0 le_rfl) (hf_bdd 0)
  | succ k ih =>
    intro f hf_meas hf_mean hf_bdd
    let f' : ℕ → X → ℝ := fun t ↦ f (t + 1)
    have hf'_meas : ∀ t, Measurable (f' t) := fun t ↦ hf_meas (t + 1)
    have hf'_mean : ∀ t ≤ k, ∫ x, f' t x ∂π = 0 := fun t ht ↦ hf_mean (t + 1) (by omega)
    have hf'_bdd : ∀ t x, |f' t x| ≤ c := fun t x ↦ hf_bdd (t + 1) x
    let E0 : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
      mulBoundedL2 π (hf_meas 0 |>.const_mul s).exp (Real.exp_pos (s * c)).le
        (fun x ↦ by
          rw [abs_of_pos (Real.exp_pos _)]
          exact Real.exp_le_exp.mpr (by
            calc s * f 0 x ≤ s * |f 0 x| := mul_le_mul_of_nonneg_left (le_abs_self _) hs0
              _ ≤ s * c := mul_le_mul_of_nonneg_left (hf_bdd 0 x) hs0))
    set vTail := pathExpVec P hπ s c f' hf'_meas hf'_bdd (k + 1)
    have hstep_eq : D (pathExpVec P hπ s c f hf_meas hf_bdd ((k + 1) + 1)) =
        (D ∘L E0 ∘L D) (Ptilde (D vTail)) := by
      have hpv : pathExpVec P hπ s c f hf_meas hf_bdd ((k + 1) + 1) = E0 (markovL2Op P hπ vTail) :=
        hmul_eq (hf_meas 0 |>.const_mul s).exp _ (Real.exp_pos (s * c)).le _ _
          (markovL2Op P hπ vTail)
      rw [hpv, hTP_fac]; rfl
    have hstep0_norm : ‖D ∘L E0 ∘L D‖ ≤
        Real.exp ((∫ x, f 0 x ^ 2 ∂π) / c ^ 2 * (Real.exp (s * c) - 1 - s * c) +
          (∫ x, f 0 x ^ 2 ∂π) * ρ * s ^ 2 / (1 - ρ - 5 * c * s)) :=
      norm_jiangBlockStepOp_le hρ0 hc hs0 h5 (hf_meas 0) (hf_mean 0 (by omega)) (hf_bdd 0)
    have hPtilde_le : ‖Ptilde (D vTail)‖ ≤ ‖D vTail‖ :=
      (Ptilde.le_opNorm (D vTail)).trans
        (mul_le_of_le_one_left (norm_nonneg _) hPtilde_norm)
    have hih := ih f' hf'_meas hf'_mean hf'_bdd
    rw [Finset.sum_range_succ', add_comm (∑ _ ∈ _, _) _, Real.exp_add, hstep_eq]
    calc ‖(D ∘L E0 ∘L D) (Ptilde (D vTail))‖
        ≤ ‖D ∘L E0 ∘L D‖ * ‖Ptilde (D vTail)‖ := ContinuousLinearMap.le_opNorm _ _
      _ ≤ ‖D ∘L E0 ∘L D‖ * ‖D vTail‖ :=
          mul_le_mul_of_nonneg_left hPtilde_le (norm_nonneg _)
      _ ≤ _ := mul_le_mul hstep0_norm hih (norm_nonneg _) (Real.exp_pos _).le

/-- **Stationary Jiang–Sun–Fan two-term exponential MGF bound**:
for `T ≥ 1`, `c > 0`, `s ≥ 0` with `5 * c * s < 1 - markovSpectralRadius P hπ`, and observables
`f 0, …, f (T - 1)` centered under `π` and bounded in absolute value by `c`,
`E_π[exp (s * ∑ t < T, f t (X_t))]` is bounded by the two-term block-contraction exponential. -/
theorem mgf_sum_markovChainLaw_stationary_le_raw {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsProbabilityMeasure π]
    (hπ : P.Invariant π)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {s : ℝ} (hs0 : 0 ≤ s) (hs_lt : 5 * c * s < 1 - markovSpectralRadius P hπ) :
    let ρ := markovSpectralRadius P hπ
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    ∫ ω, Real.exp (s * ∑ t ∈ Finset.range T, f t (ω t)) ∂(markovChainLaw π P) ≤
      Real.exp ((T : ℝ) * σT_sq / c ^ 2 * (Real.exp (s * c) - 1 - s * c) +
        (T : ℝ) * σT_sq * ρ * s ^ 2 / (1 - ρ - 5 * c * s)) := by
  intro ρ σT_sq
  let fExt : ℕ → X → ℝ := fun t x ↦ if t < T then f t x else 0
  have hfExt_meas : ∀ t, Measurable (fExt t) := fun t ↦ by
    by_cases ht : t < T
    · simpa [fExt, ht] using hf_meas t ht
    · simp [fExt, ht]
  have hfExt_bdd : ∀ t x, |fExt t x| ≤ c := fun t x ↦ by
    by_cases ht : t < T
    · simpa [fExt, ht] using hf_bdd t ht x
    · simp [fExt, ht, hc.le]
  have hsum_eq : ∀ ω : ℕ → X,
      (∑ t ∈ Finset.range T, f t (ω t)) = ∑ t ∈ Finset.range T, fExt t (ω t) := fun ω ↦
    Finset.sum_congr rfl fun t ht ↦ by simp [fExt, Finset.mem_range.mp ht]
  simp_rw [hsum_eq]
  rw [integral_exp_sum_markovChainLaw_eq_inner_pathExpVec P hπ s c T fExt hfExt_meas hfExt_bdd]
  obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le' hT
  let D : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
    meanProjL2 π + Real.sqrt ρ • (ContinuousLinearMap.id ℝ (Lp ℝ 2 π) - meanProjL2 π)
  have hD_sa : IsSelfAdjoint D := by
    rw [ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric]
    intro x y
    have hsP : ⟪meanProjL2 π x, y⟫_ℝ = ⟪x, meanProjL2 π y⟫_ℝ :=
      ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp (isSelfAdjoint_meanProjL2 π) x y
    change ⟪D x, y⟫_ℝ = ⟪x, D y⟫_ℝ
    simp only [D, add_apply, smul_apply, sub_apply, ContinuousLinearMap.id_apply,
      inner_add_left, inner_add_right, inner_smul_left, inner_smul_right,
      inner_sub_left, inner_sub_right, conj_trivial]
    rw [hsP]
  have hD_one : D (Lp.const 2 π 1) = Lp.const 2 π 1 := by simp [D]
  have hnorm_one : ‖Lp.const 2 π (1 : ℝ)‖ = 1 := by
    rw [Lp.norm_const' (2 : ℝ≥0∞) π (1 : ℝ) two_ne_zero ENNReal.ofNat_ne_top]
    simp [probReal_univ]
  have hfExt_mean : ∀ t ≤ k, ∫ x, fExt t x ∂π = 0 := fun t ht ↦ by
    have ht' : t < k + 1 := by omega
    have hfeq : fExt t = f t := funext fun x ↦ if_pos ht'
    rw [hfeq]
    exact hf_mean t ht'
  have hinner_le : ⟪Lp.const 2 π 1, pathExpVec P hπ s c fExt hfExt_meas hfExt_bdd (k + 1)⟫_ℝ ≤
      ‖D (pathExpVec P hπ s c fExt hfExt_meas hfExt_bdd (k + 1))‖ := by
    have hsymm := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hD_sa
    calc ⟪Lp.const 2 π 1, pathExpVec P hπ s c fExt hfExt_meas hfExt_bdd (k + 1)⟫_ℝ
        = ⟪D (Lp.const 2 π 1), pathExpVec P hπ s c fExt hfExt_meas hfExt_bdd (k + 1)⟫_ℝ := by
          rw [hD_one]
      _ = ⟪Lp.const 2 π 1, D (pathExpVec P hπ s c fExt hfExt_meas hfExt_bdd (k + 1))⟫_ℝ :=
          hsymm _ _
      _ ≤ ‖Lp.const 2 π (1 : ℝ)‖ *
            ‖D (pathExpVec P hπ s c fExt hfExt_meas hfExt_bdd (k + 1))‖ :=
          real_inner_le_norm _ _
      _ = ‖D (pathExpVec P hπ s c fExt hfExt_meas hfExt_bdd (k + 1))‖ := by
          rw [hnorm_one, one_mul]
  refine hinner_le.trans ((norm_D_pathExpVec_succ_le P hπ hc hs0 hs_lt k fExt hfExt_meas
    hfExt_mean hfExt_bdd).trans_eq ?_)
  congr 1
  have hT_ne : ((k + 1 : ℕ) : ℝ) ≠ 0 := by positivity
  have hT_sigma : ((k + 1 : ℕ) : ℝ) * σT_sq =
      ∑ t ∈ Finset.range (k + 1), ∫ x, f t x ^ 2 ∂π :=
    mul_div_cancel₀ _ hT_ne
  have hsum_fExt : (∑ t ∈ Finset.range (k + 1),
      ((∫ x, fExt t x ^ 2 ∂π) / c ^ 2 * (Real.exp (s * c) - 1 - s * c) +
        (∫ x, fExt t x ^ 2 ∂π) * ρ * s ^ 2 / (1 - ρ - 5 * c * s))) =
      (∑ t ∈ Finset.range (k + 1), ∫ x, f t x ^ 2 ∂π) / c ^ 2 * (Real.exp (s * c) - 1 - s * c) +
        (∑ t ∈ Finset.range (k + 1), ∫ x, f t x ^ 2 ∂π) * ρ * s ^ 2 / (1 - ρ - 5 * c * s) := by
    have h1 : ∀ t ∈ Finset.range (k + 1), ∫ x, fExt t x ^ 2 ∂π = ∫ x, f t x ^ 2 ∂π := fun t ht ↦ by
      have ht' : t < k + 1 := Finset.mem_range.mp ht
      have hfeq : fExt t = f t := funext fun x ↦ if_pos ht'
      rw [hfeq]
    calc _ = ∑ t ∈ Finset.range (k + 1),
          ((∫ x, f t x ^ 2 ∂π) * ((Real.exp (s * c) - 1 - s * c) / c ^ 2) +
            (∫ x, f t x ^ 2 ∂π) * (ρ * s ^ 2 / (1 - ρ - 5 * c * s))) := by
          refine Finset.sum_congr rfl fun t ht ↦ ?_
          rw [h1 t ht]; ring
      _ = _ := by
          rw [Finset.sum_add_distrib, ← Finset.sum_mul, ← Finset.sum_mul]
          ring
  rw [hsum_fExt, ← hT_sigma]

/-- **Stationary Jiang–Sun–Fan sub-gamma MGF bound**:
for `s ≥ 0` with `jiangAlpha2 ρ * c * s < 1`, the stationary exponential moment is bounded by
`exp (T * jiangAlpha1 ρ * σ_T^2 * s^2 / (2 * (1 - jiangAlpha2 ρ * c * s)))`, recovering
`(α₁(0), α₂(0)) = (1, 1/3)` at `ρ = 0` and `((1 + ρ)/(1 - ρ), 5/(1 - ρ))` for `ρ > 0`. -/
theorem mgf_sum_markovChainLaw_stationary_le {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsProbabilityMeasure π]
    (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {s : ℝ} (hs0 : 0 ≤ s) (hs_lt : jiangAlpha2 (markovSpectralRadius P hπ) * c * s < 1) :
    let ρ := markovSpectralRadius P hπ
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    ∫ ω, Real.exp (s * ∑ t ∈ Finset.range T, f t (ω t)) ∂(markovChainLaw π P) ≤
      Real.exp ((T : ℝ) * jiangAlpha1 ρ * σT_sq * s ^ 2 /
        (2 * (1 - jiangAlpha2 ρ * c * s))) := by
  intro ρ σT_sq
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  have hs_lt' : jiangAlpha2 ρ * c * s < 1 := hs_lt
  have hV_nonneg : 0 ≤ (T : ℝ) * σT_sq :=
    mul_nonneg (Nat.cast_nonneg T)
      (div_nonneg (Finset.sum_nonneg fun t _ ↦ integral_nonneg fun x ↦ sq_nonneg _)
        (Nat.cast_nonneg T))
  rcases eq_or_lt_of_le hρ0 with hρ_eq | hρ_pos
  · have hTP_eq : markovL2Op P hπ = meanProjL2 π := by
      have h0 : ‖markovL2Op P hπ - meanProjL2 π‖ = 0 := by
        rw [← markovSpectralRadius_eq_norm_sub_meanProjL2 P hπ]
        exact hρ_eq.symm
      exact sub_eq_zero.mp (norm_eq_zero.mp h0)
    have hcs_lt3 : s * c < 3 := by
      rw [← hρ_eq, jiangAlpha2_zero] at hs_lt'; linarith
    let fExt : ℕ → X → ℝ := fun t x ↦ if t < T then f t x else 0
    have hfExt_meas : ∀ t, Measurable (fExt t) := fun t ↦ by
      by_cases ht : t < T
      · simpa [fExt, ht] using hf_meas t ht
      · simp [fExt, ht]
    have hfExt_bdd : ∀ t x, |fExt t x| ≤ c := fun t x ↦ by
      by_cases ht : t < T
      · simpa [fExt, ht] using hf_bdd t ht x
      · simp [fExt, ht, hc.le]
    have hsum_eq : ∀ ω : ℕ → X,
        (∑ t ∈ Finset.range T, f t (ω t)) = ∑ t ∈ Finset.range T, fExt t (ω t) := fun ω ↦
      Finset.sum_congr rfl fun t ht ↦ by simp [fExt, Finset.mem_range.mp ht]
    simp_rw [hsum_eq]
    rw [integral_exp_sum_markovChainLaw_eq_inner_pathExpVec P hπ s c T fExt hfExt_meas hfExt_bdd]
    have hind_zero : ∀ (m : ℕ) (g : ℕ → X → ℝ) (hg_meas : ∀ t, Measurable (g t))
        (hg_bdd : ∀ t x, |g t x| ≤ c),
        ⟪Lp.const 2 π 1, pathExpVec P hπ s c g hg_meas hg_bdd m⟫_ℝ =
          ∏ t ∈ Finset.range m, ∫ x, Real.exp (s * g t x) ∂π := by
      intro m
      induction m with
      | zero =>
        intro g hg_meas hg_bdd
        simp only [Finset.range_zero, Finset.prod_empty, pathExpVec]
        rw [real_inner_self_eq_norm_sq,
          Lp.norm_const' (2 : ℝ≥0∞) π (1 : ℝ) two_ne_zero ENNReal.ofNat_ne_top]
        simp [probReal_univ]
      | succ m ihm =>
        intro g hg_meas hg_bdd
        let g' : ℕ → X → ℝ := fun t ↦ g (t + 1)
        have hg'_meas : ∀ t, Measurable (g' t) := fun t ↦ hg_meas (t + 1)
        have hg'_bdd : ∀ t x, |g' t x| ≤ c := fun t x ↦ hg_bdd (t + 1) x
        set tailV := pathExpVec P hπ s c g' hg'_meas hg'_bdd m
        have htail_int : ∫ x, (tailV : X → ℝ) x ∂π = ⟪Lp.const 2 π 1, tailV⟫_ℝ := by
          rw [L2.inner_def]
          refine integral_congr_ae ?_
          filter_upwards [Lp.coeFn_const 2 π (1 : ℝ)] with x hx
          rw [RCLike.inner_apply, conj_trivial, hx, Function.const_apply, mul_one]
        rw [Finset.prod_range_succ', mul_comm]
        simp only [pathExpVec]
        rw [hTP_eq, meanProjL2_apply, L2.inner_def]
        refine (integral_congr_ae (g := fun x ↦ Real.exp (s * g 0 x) *
            (∫ y, (tailV : X → ℝ) y ∂π)) ?_).trans ?_
        · filter_upwards [Lp.coeFn_const 2 π (1 : ℝ),
            coeFn_mulBoundedL2 π _ _ _ (Lp.const 2 π (∫ y, (tailV : X → ℝ) y ∂π)),
            Lp.coeFn_const 2 π (∫ y, (tailV : X → ℝ) y ∂π)] with x h1 h2 h3
          rw [RCLike.inner_apply, conj_trivial, h1, h2, h3]
          simp [mul_comm]
        · rw [integral_mul_const, htail_int, ihm g' hg'_meas hg'_bdd]
    rw [hind_zero T fExt hfExt_meas hfExt_bdd, ← hρ_eq, jiangAlpha1_zero, jiangAlpha2_zero]
    have hfactor : ∀ t ∈ Finset.range T,
        0 ≤ ∫ x, Real.exp (s * fExt t x) ∂π ∧
          ∫ x, Real.exp (s * fExt t x) ∂π ≤
            Real.exp ((∫ x, f t x ^ 2 ∂π) * s ^ 2 / (2 * (1 - 1 / 3 * c * s))) := by
      intro t ht
      have ht' : t < T := Finset.mem_range.mp ht
      have hfeq : fExt t = f t := funext fun x ↦ by simp [fExt, ht']
      rw [hfeq]
      refine ⟨integral_nonneg fun x ↦ (Real.exp_pos _).le, ?_⟩
      have hf_int : Integrable (f t) π :=
        Integrable.of_bound (hf_meas t ht').aestronglyMeasurable c
          (ae_of_all π fun x ↦ by rw [Real.norm_eq_abs]; exact hf_bdd t ht' x)
      have hf_sq_int : Integrable (fun x ↦ f t x ^ 2) π :=
        Integrable.of_bound ((hf_meas t ht').pow_const 2).aestronglyMeasurable (c ^ 2)
          (ae_of_all π fun x ↦ by
            rw [Real.norm_eq_abs, abs_pow]
            exact pow_le_pow_left₀ (abs_nonneg _) (hf_bdd t ht' x) 2)
      have hexp_int : Integrable (fun x ↦ Real.exp (s * f t x)) π :=
        Integrable.of_bound ((hf_meas t ht').const_mul s).exp.aestronglyMeasurable
          (Real.exp (s * c)) (ae_of_all π fun x ↦ by
            rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
            exact Real.exp_le_exp.mpr (by
              calc s * f t x ≤ s * |f t x| := mul_le_mul_of_nonneg_left (le_abs_self _) hs0
                _ ≤ s * c := mul_le_mul_of_nonneg_left (hf_bdd t ht' x) hs0))
      let hA : X → ℝ := fun _ ↦ 1
      let hB : X → ℝ := fun x ↦ s * f t x
      let hC : X → ℝ := fun x ↦ f t x ^ 2 * (s ^ 2 / (2 * (1 - s * c / 3)))
      have hpwise : ∀ x, Real.exp (s * f t x) ≤ (hA x + hB x) + hC x := fun x ↦ by
        dsimp only [hA, hB, hC]
        have hxc : s * f t x ≤ s * c := by
          calc s * f t x ≤ s * |f t x| := mul_le_mul_of_nonneg_left (le_abs_self _) hs0
            _ ≤ s * c := mul_le_mul_of_nonneg_left (hf_bdd t ht' x) hs0
        have hq := Real.exp_le_one_add_add_sq_div_of_le hxc (mul_nonneg hs0 hc.le) hcs_lt3
        linarith [show (s * f t x) ^ 2 / (2 * (1 - s * c / 3)) =
          f t x ^ 2 * (s ^ 2 / (2 * (1 - s * c / 3))) by ring]
      have hiA : Integrable hA π := integrable_const 1
      have hiB : Integrable hB π := hf_int.const_mul s
      have hiC : Integrable hC π := hf_sq_int.mul_const _
      have hmono := integral_mono (g := fun x ↦ (hA x + hB x) + hC x)
        hexp_int ((hiA.add hiB).add hiC) hpwise
      rw [integral_add (f := fun x ↦ hA x + hB x) (g := hC) (hiA.add hiB) hiC,
        integral_add (f := hA) (g := hB) hiA hiB] at hmono
      dsimp only [hA, hB, hC] at hmono
      rw [integral_const, probReal_univ, one_smul, integral_const_mul, hf_mean t ht',
        mul_zero, add_zero, integral_mul_const] at hmono
      refine hmono.trans ?_
      have heq_den : (∫ x, f t x ^ 2 ∂π) * (s ^ 2 / (2 * (1 - s * c / 3))) =
          (∫ x, f t x ^ 2 ∂π) * s ^ 2 / (2 * (1 - 1 / 3 * c * s)) := by ring
      rw [heq_den]
      linarith [Real.add_one_le_exp ((∫ x, f t x ^ 2 ∂π) * s ^ 2 / (2 * (1 - 1 / 3 * c * s)))]
    calc ∏ t ∈ Finset.range T, ∫ x, Real.exp (s * fExt t x) ∂π
        ≤ ∏ t ∈ Finset.range T,
            Real.exp ((∫ x, f t x ^ 2 ∂π) * s ^ 2 / (2 * (1 - 1 / 3 * c * s))) :=
          Finset.prod_le_prod (fun t ht ↦ (hfactor t ht).1) (fun t ht ↦ (hfactor t ht).2)
      _ = Real.exp (∑ t ∈ Finset.range T,
            (∫ x, f t x ^ 2 ∂π) * s ^ 2 / (2 * (1 - 1 / 3 * c * s))) :=
          (Real.exp_sum _ _).symm
      _ = Real.exp ((T : ℝ) * 1 * σT_sq * s ^ 2 / (2 * (1 - 1 / 3 * c * s))) := by
          congr 1
          have hT_ne : (T : ℝ) ≠ 0 := by positivity
          have hT_sigma : (T : ℝ) * σT_sq = ∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π :=
            mul_div_cancel₀ _ hT_ne
          simp_rw [div_eq_mul_inv, mul_assoc, ← Finset.sum_mul]
          rw [← hT_sigma]; ring
  · have hα2 : jiangAlpha2 ρ = 5 / (1 - ρ) := jiangAlpha2_of_ne_zero hρ_pos.ne'
    have h5cs : 5 * c * s < 1 - ρ := by
      rw [hα2] at hs_lt'
      have h1 : 0 < 1 - ρ := sub_pos.mpr hgap
      have heq : 5 / (1 - ρ) * c * s = 5 * (c * s) / (1 - ρ) := by ring
      rw [heq, div_lt_one h1] at hs_lt'
      linarith
    refine (mgf_sum_markovChainLaw_stationary_le_raw P hπ hT hc hf_meas hf_mean hf_bdd
      hs0 h5cs).trans ?_
    refine Real.exp_le_exp.mpr ?_
    set u := s * c
    have hu0 : 0 ≤ u := mul_nonneg hs0 hc.le
    have hu_lt3 : u < 3 := by linarith
    have hexp_quad : Real.exp u - 1 - u ≤ u ^ 2 / (2 * (1 - u / 3)) := by
      linarith [Real.exp_le_one_add_add_sq_div_of_le le_rfl hu0 hu_lt3]
    have hden1 : 0 < 1 - ρ - 5 * c * s := by linarith
    have hden2 : 0 < 1 - u / 3 := by linarith
    have hrat_u : u ^ 2 / (2 * (1 - u / 3)) ≤ (1 - ρ) * u ^ 2 / (2 * (1 - ρ - 5 * c * s)) := by
      rw [div_le_div_iff₀ (by positivity) (by positivity)]
      have hle_den : (1 - ρ - 5 * c * s) ≤ (1 - ρ) * (1 - u / 3) := by
        dsimp [u]
        have h : 0 ≤ (15 - (1 - ρ)) * c * s / 3 := by
          have : 0 ≤ 15 - (1 - ρ) := by linarith
          positivity
        linarith
      nlinarith [sq_nonneg u]
    have hterm1 : (T : ℝ) * σT_sq / c ^ 2 * (Real.exp (s * c) - 1 - s * c) ≤
        (T : ℝ) * σT_sq * (1 - ρ) * s ^ 2 / (2 * (1 - ρ - 5 * c * s)) := by
      calc (T : ℝ) * σT_sq / c ^ 2 * (Real.exp u - 1 - u)
          ≤ (T : ℝ) * σT_sq / c ^ 2 * ((1 - ρ) * u ^ 2 / (2 * (1 - ρ - 5 * c * s))) :=
            mul_le_mul_of_nonneg_left (hexp_quad.trans hrat_u) (div_nonneg hV_nonneg (sq_nonneg c))
        _ = (T : ℝ) * σT_sq * (1 - ρ) * s ^ 2 / (2 * (1 - ρ - 5 * c * s)) := by
            have hc_ne : c ^ 2 ≠ 0 := pow_ne_zero 2 hc.ne'
            dsimp [u]; field_simp
    have hsum_alg : (T : ℝ) * σT_sq * (1 - ρ) * s ^ 2 / (2 * (1 - ρ - 5 * c * s)) +
        (T : ℝ) * σT_sq * ρ * s ^ 2 / (1 - ρ - 5 * c * s) =
        (T : ℝ) * jiangAlpha1 ρ * σT_sq * s ^ 2 / (2 * (1 - jiangAlpha2 ρ * c * s)) := by
      rw [jiangAlpha1_def, hα2]
      have h1 : 1 - ρ ≠ 0 := (sub_pos.mpr hgap).ne'
      have h2 : 1 - ρ - 5 * c * s ≠ 0 := hden1.ne'
      have h3 : 1 - 5 / (1 - ρ) * c * s = (1 - ρ - 5 * c * s) / (1 - ρ) := by field_simp
      rw [h3]
      field_simp; ring
    linarith

end BlockContractionMGF

end MeasureTheory
