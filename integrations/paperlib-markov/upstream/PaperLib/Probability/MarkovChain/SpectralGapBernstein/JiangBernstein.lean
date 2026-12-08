/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors' Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use the pinned Lp identities, construct pushforward HasLaw, qualify measure evaluation, and decide the finite cycle witness equalities. -/
module

public import PaperLib.Probability.MarkovChain.SpectralGapBernstein.BlockMGF
public import Mathlib.Probability.HasLaw

import Mathlib.Analysis.Convex.Integral
import Mathlib.Probability.Moments.Basic
import TauCeti.Probability.Kernel.Invariance
import TauCeti.Probability.MarkovChain.MarkovProperty

/-!
# Jiang–Sun–Fan Bernstein Inequalities and Witnesses for Non-Reversible Markov Chains

Building on the block-contraction MGF estimates in
`PaperLib.Probability.MarkovChain.SpectralGapBernstein.BlockMGF`, this module establishes the
Jiang–Sun–Fan (2018) stationary, non-stationary, and burn-in Bernstein concentration inequalities
and sharpness/realizability witnesses for Markov chains $(X_t)_{t \in \mathbb{N}}$ on an arbitrary
measurable state space $(X, \mathcal{B}_X)$ whose transition kernel `P` admits an invariant
probability measure `π` and a positive absolute $L^2(\pi)$ spectral gap
(`markovSpectralRadius P hπ < 1`):

1. **Stationary Bernstein concentration**: Optimizing the Chernoff parameter on `(0, (α₂ c)⁻¹)` and
   transporting along `HasLaw (fun ω n ↦ Y n ω) (markovChainLaw π P) μ` yields
   `MeasureTheory.measureReal_sum_ge_le_jiangBernstein_stationary` and the finite-sample quantile
   bound `MeasureTheory.measureReal_sum_gt_quantile_le_jiangBernstein_stationary`.
2. **Non-stationary and burn-in Bernstein concentration**: Combining Radon–Nikodym $L^p(\pi)$
   Hölder change of measure with conditional Jensen along the measurable path-law kernel
   `P.markovChainKernel` yields non-stationary MGF, tail, and quantile bounds
   (`MeasureTheory.mgf_sum_markovChainLaw_nonstationary_le_raw`,
   `MeasureTheory.mgf_sum_markovChainLaw_nonstationary_le`,
   `MeasureTheory.measureReal_sum_ge_le_jiangBernstein_nonstationary`,
   `MeasureTheory.measureReal_sum_gt_quantile_le_jiangBernstein_nonstationary`) and burn-in
   trajectory block corollaries (`MeasureTheory.measureReal_sum_shift_ge_le_jiangBernstein_burnIn`,
   `MeasureTheory.measureReal_sum_shift_gt_quantile_le_jiangBernstein_burnIn`).
3. **Realizability and sharpness witnesses**: The lazy directed 3-cycle (`Fin 3`) realizes a
   strictly non-reversible Markov chain with `markovSpectralRadius = 1/2` and `rnDerivLpNorm = 3`,
   while the two-state identity kernel (`Bool`, `markovSpectralRadius = 1`) exhibits constant tail
   probability `1/2` for all horizons `T ≥ 1`.

## Main declarations

* `MeasureTheory.measureReal_sum_ge_le_jiangBernstein_stationary`,
  `MeasureTheory.measureReal_sum_gt_quantile_le_jiangBernstein_stationary`.
* `MeasureTheory.mgf_sum_markovChainLaw_nonstationary_le_raw`,
  `MeasureTheory.mgf_sum_markovChainLaw_nonstationary_le`,
  `MeasureTheory.measureReal_sum_ge_le_jiangBernstein_nonstationary`,
  `MeasureTheory.measureReal_sum_gt_quantile_le_jiangBernstein_nonstationary`.
* `MeasureTheory.measureReal_sum_shift_ge_le_jiangBernstein_burnIn`,
  `MeasureTheory.measureReal_sum_shift_gt_quantile_le_jiangBernstein_burnIn`.
* `MeasureTheory.exists_nonReversible_markovChain_jiangBernstein`,
  `MeasureTheory.exists_markovChain_spectralRadius_one_violating_concentration`.
-/

@[expose] public section

noncomputable section

open ProbabilityTheory Filter Set Finset TauCeti.Probability
open scoped ENNReal NNReal InnerProductSpace Topology

namespace MeasureTheory

/-! ### 1. Sub-gamma Chernoff optimization and quantile inversion -/

section SubGammaChernoff

/-- Sub-gamma Chernoff optimization: if `P(S ≥ u) ≤ C * exp (-s * u + V * s^2 / (2 * (1 - b * s)))`
for every `s ∈ [0, b⁻¹)`, then `P(S ≥ u) ≤ C * exp (-u^2 / (2 * V + 2 * b * u))` for all `u > 0`,
`V ≥ 0`, `b > 0`, `C ≥ 0`. -/
private lemma chernoff_subgamma_bound {P_tail C u V b : ℝ} (hC0 : 0 ≤ C)
    (hu : 0 < u) (hV : 0 ≤ V) (hb : 0 < b)
    (hmgf : ∀ s : ℝ, 0 ≤ s → b * s < 1 →
      P_tail ≤ C * Real.exp (-s * u + V * s ^ 2 / (2 * (1 - b * s)))) :
    P_tail ≤ C * Real.exp (-u ^ 2 / (2 * V + 2 * b * u)) := by
  rcases eq_or_lt_of_le hC0 with rfl | hC_pos
  · have h0 := hmgf 0 le_rfl (by simp)
    rw [zero_mul] at h0 ⊢
    exact h0
  rcases eq_or_lt_of_le hV with rfl | hV_pos
  · have h_tend : Tendsto (fun n : ℕ ↦ (1 : ℝ) / ((n : ℝ) + 2)) atTop (nhds 0) :=
      (tendsto_one_div_add_atTop_nhds_zero_nat.comp (tendsto_add_atTop_nat 1)).congr
        fun n ↦ by simp [add_assoc, one_add_one_eq_two]
    have h_arg_lim : -((1 - 0) / b) * u ≤ -u ^ 2 / (2 * 0 + 2 * b * u) := by
      have h1 : -((1 - 0) / b) * u = -(2 * (u / (2 * b))) := by ring
      have h2 : -u ^ 2 / (2 * 0 + 2 * b * u) = -(u / (2 * b)) := by
        have hbne : b ≠ 0 := hb.ne'
        have hune : u ≠ 0 := hu.ne'
        field_simp; ring
      rw [h1, h2]
      have hpos : 0 < u / (2 * b) := by positivity
      linarith
    have htend_rhs : Tendsto (fun n : ℕ ↦ C * Real.exp (-((1 - 1 / ((n : ℝ) + 2)) / b) * u))
        atTop (nhds (C * Real.exp (-((1 - 0) / b) * u))) :=
      ((Real.continuous_exp.tendsto _).comp
        (((tendsto_const_nhds.sub h_tend).div_const b).neg.mul tendsto_const_nhds)).const_mul C
    refine (le_of_tendsto_of_tendsto' (b := atTop) tendsto_const_nhds htend_rhs fun n ↦ ?_).trans
      (mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr h_arg_lim) hC0)
    set sn : ℝ := (1 - 1 / ((n : ℝ) + 2)) / b
    have hdiv_pos : (0 : ℝ) < 1 / ((n : ℝ) + 2) := by positivity
    have hn2 : (1 : ℝ) < (n : ℝ) + 2 := by linarith [Nat.cast_nonneg (α := ℝ) n]
    have hdiv_lt1 : 1 / ((n : ℝ) + 2) < 1 := (div_lt_one (by positivity)).mpr hn2
    have hsn0 : 0 ≤ sn := div_nonneg (by linarith) hb.le
    have hbsn : b * sn < 1 := by
      dsimp [sn]; rw [mul_div_cancel₀ _ hb.ne']; linarith
    simpa using hmgf sn hsn0 hbsn
  · -- Strictly positive variance `V > 0`: evaluate at `s* = u / (V + b * u) ∈ (0, b⁻¹)`!
    let sStar : ℝ := u / (V + b * u)
    have hden_pos : 0 < V + b * u := by positivity
    have hs0 : 0 ≤ sStar := div_nonneg hu.le hden_pos.le
    have hbs_lt : b * sStar < 1 := by
      dsimp [sStar]
      rw [mul_div_assoc', div_lt_one hden_pos]
      linarith
    refine (hmgf sStar hs0 hbs_lt).trans ?_
    refine mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr ?_) hC0
    have h1_sub : 1 - b * sStar = V / (V + b * u) := by
      dsimp [sStar]
      have hne : V + b * u ≠ 0 := hden_pos.ne'
      field_simp; ring
    have hexp_eq : -sStar * u + V * sStar ^ 2 / (2 * (1 - b * sStar)) =
        -u ^ 2 / (2 * (V + b * u)) := by
      rw [h1_sub]
      dsimp [sStar]
      have hne1 : V + b * u ≠ 0 := hden_pos.ne'
      have hne2 : V ≠ 0 := hV_pos.ne'
      field_simp; ring
    rw [hexp_eq]
    have hden2 : 0 < 2 * V + 2 * b * u := by positivity
    have hden_eq : 2 * (V + b * u) = 2 * V + 2 * b * u := by ring
    rw [hden_eq]

/-- Algebraic quantile inversion for sub-gamma tail bounds:
if `u = √(2 * V * L) + 2 * b * L` with `L > 0`, `V ≥ 0`, `b > 0`, then
`-u'^2 / (2 * V + 2 * b * u') < -L` for every `u' > u`. -/
private lemma subgamma_quantile_exponent_lt {V b L u' : ℝ} (hV : 0 ≤ V) (hb : 0 < b)
    (hL : 0 < L) (hu' : Real.sqrt (2 * V * L) + 2 * b * L < u') :
    -u' ^ 2 / (2 * V + 2 * b * u') < -L := by
  have hu'_pos : 0 < u' := by
    have h1 : 0 ≤ Real.sqrt (2 * V * L) := Real.sqrt_nonneg _
    have h2 : 0 < 2 * b * L := by positivity
    linarith
  have hden_pos : 0 < 2 * V + 2 * b * u' := by positivity
  rw [div_lt_iff₀ hden_pos]
  have hsqrt : Real.sqrt (2 * V * L) < u' - 2 * b * L := by linarith
  have h1 : 0 ≤ u' - 2 * b * L := (Real.sqrt_nonneg _).trans hsqrt.le
  have hsq : 2 * V * L < (u' - 2 * b * L) ^ 2 := by
    have h := pow_lt_pow_left₀ hsqrt (Real.sqrt_nonneg _) two_ne_zero
    rwa [Real.sq_sqrt (by positivity)] at h
  have h_prod : 2 * V * L + 2 * b * L * u' < u' ^ 2 := by
    nlinarith [mul_nonneg (by positivity : 0 ≤ 2 * b * L) h1]
  calc -u' ^ 2 < -(2 * V * L + 2 * b * L * u') := by linarith
    _ = -L * (2 * V + 2 * b * u') := by ring

/-- Strict tail `μ.real {ω | u < Z ω}` is bounded by `δ` whenever
`μ.real {ω | u' ≤ Z ω} ≤ C * exp (-u'^2 / (2 * V + 2 * b * u'))` for all `u' > 0` and
`u = √(2 * V * log(C / δ)) + 2 * b * log(C / δ)` with `0 < δ < C`. -/
private lemma measureReal_gt_quantile_of_tail_bound_lt {Ω : Type*} [MeasurableSpace Ω]
    {μ : Measure Ω} [IsProbabilityMeasure μ] {Z : Ω → ℝ}
    {C V b δ : ℝ} (hV : 0 ≤ V) (hb : 0 < b) (hδ : 0 < δ) (hδC : δ < C)
    (htail : ∀ u' : ℝ, 0 < u' →
      μ.real {ω | u' ≤ Z ω} ≤ C * Real.exp (-u' ^ 2 / (2 * V + 2 * b * u'))) :
    let L := Real.log (C / δ)
    μ.real {ω | Real.sqrt (2 * V * L) + 2 * b * L < Z ω} ≤ δ := by
  intro L
  have hC_pos : 0 < C := hδ.trans hδC
  have hratio_gt1 : 1 < C / δ := (one_lt_div hδ).mpr hδC
  have hL_pos : 0 < L := Real.log_pos hratio_gt1
  set u := Real.sqrt (2 * V * L) + 2 * b * L
  have hunion : {ω | u < Z ω} = ⋃ n : ℕ, {ω | u + 1 / ((n : ℝ) + 1) ≤ Z ω} := by
    ext ω; simp only [Set.mem_ofPred_eq, Set.mem_iUnion]
    refine ⟨fun hlt ↦ ?_, fun ⟨n, hn⟩ ↦ ?_⟩
    · obtain ⟨n, hn⟩ := exists_nat_one_div_lt (sub_pos.mpr hlt)
      exact ⟨n, by linarith⟩
    · have hpos : (0 : ℝ) < 1 / ((n : ℝ) + 1) := by positivity
      linarith
  have hmono_sets : Monotone (fun n : ℕ ↦ {ω | u + 1 / ((n : ℝ) + 1) ≤ Z ω}) := by
    intro m n hmn ω hω
    dsimp only [Set.mem_ofPred_eq] at hω ⊢
    have hle : 1 / ((n : ℝ) + 1) ≤ 1 / ((m : ℝ) + 1) :=
      one_div_le_one_div_of_le (by positivity) (by exact_mod_cast Nat.add_le_add_right hmn 1)
    linarith
  have hbound_n : ∀ n : ℕ, μ {ω | u + 1 / ((n : ℝ) + 1) ≤ Z ω} ≤ ENNReal.ofReal δ := fun n ↦ by
    set un := u + 1 / ((n : ℝ) + 1)
    have hun_gt : u < un := by
      dsimp [un]; linarith [show (0 : ℝ) < 1 / ((n : ℝ) + 1) by positivity]
    have hun_pos : 0 < un := by
      have : 0 < u := add_pos_of_nonneg_of_pos (Real.sqrt_nonneg _) (by positivity)
      linarith
    have hexp_lt : -un ^ 2 / (2 * V + 2 * b * un) < -L :=
      subgamma_quantile_exponent_lt hV hb hL_pos hun_gt
    have hreal_le : μ.real {ω | un ≤ Z ω} ≤ δ := by
      calc μ.real {ω | un ≤ Z ω}
          ≤ C * Real.exp (-un ^ 2 / (2 * V + 2 * b * un)) := htail un hun_pos
        _ ≤ C * Real.exp (-L) :=
            mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hexp_lt.le) hC_pos.le
        _ = δ := by
            dsimp [L]
            rw [Real.exp_neg, Real.exp_log (div_pos hC_pos hδ), inv_div,
              mul_div_cancel₀ _ hC_pos.ne']
    rw [measureReal_def] at hreal_le
    exact (ENNReal.le_ofReal_iff_toReal_le (measure_ne_top μ _) hδ.le).mpr hreal_le
  have h_iUnion_le : μ {ω | u < Z ω} ≤ ENNReal.ofReal δ := by
    rw [hunion, hmono_sets.measure_iUnion]
    exact iSup_le hbound_n
  rw [measureReal_def]
  exact (ENNReal.toReal_mono ENNReal.ofReal_ne_top h_iUnion_le).trans_eq
    (ENNReal.toReal_ofReal hδ.le)

end SubGammaChernoff

/-! ### 2. Stationary Jiang–Sun–Fan Bernstein tail and quantile inequalities -/

section StationaryBernstein

/-- **Stationary Jiang–Sun–Fan Bernstein tail inequality**:
for any process `(Y_t)_{t ∈ ℕ}` with law `markovChainLaw π P` on `(Ω, μ)`, `T ≥ 1`, `c > 0`, and
centered observables `f 0, …, f (T - 1)` bounded by `c`,
`μ.real {ω | u ≤ ∑ t < T, f t (Y t ω)} ≤ exp (-u^2 / (2 * T * α₁(ρ) * σ_T^2 + 2 * α₂(ρ) * c * u))`
for every `u > 0`. -/
theorem measureReal_sum_ge_le_jiangBernstein_stationary {X Ω : Type*} [MeasurableSpace X]
    [MeasurableSpace Ω] (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsProbabilityMeasure π] {μ : Measure Ω} {Y : ℕ → Ω → X}
    (hY : HasLaw (fun ω n ↦ Y n ω) (markovChainLaw π P) μ)
    (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {u : ℝ} (hu : 0 < u) :
    let ρ := markovSpectralRadius P hπ
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    μ.real {ω | u ≤ ∑ t ∈ Finset.range T, f t (Y t ω)} ≤
      Real.exp (-u ^ 2 /
        (2 * (T : ℝ) * jiangAlpha1 ρ * σT_sq + 2 * jiangAlpha2 ρ * c * u)) := by
  intro ρ σT_sq
  let Spath : (ℕ → X) → ℝ := fun η ↦ ∑ t ∈ Finset.range T, f t (η t)
  have hSpath_meas : Measurable Spath :=
    Finset.measurable_sum _ fun t ht ↦
      (hf_meas t (Finset.mem_range.mp ht)).comp (measurable_pi_apply t)
  -- Transfer from `(Ω, μ)` to `(ℕ → X, markovChainLaw π P)` via `hY.map_eq`:
  have hprob_eq : μ.real {ω | u ≤ ∑ t ∈ Finset.range T, f t (Y t ω)} =
      (markovChainLaw π P).real {η | u ≤ Spath η} := by
    have hset : {ω | u ≤ ∑ t ∈ Finset.range T, f t (Y t ω)} =
        (fun ω n ↦ Y n ω) ⁻¹' {η | u ≤ Spath η} := rfl
    have hm_ev : MeasurableSet {η | u ≤ Spath η} := measurableSet_Ici.preimage hSpath_meas
    rw [hset, measureReal_def, measureReal_def, ← hY.map_eq,
      Measure.map_apply_of_aemeasurable hY.aemeasurable hm_ev]
  rw [hprob_eq]
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  have hV_nonneg : 0 ≤ (T : ℝ) * jiangAlpha1 ρ * σT_sq := by
    have hα1 : 0 < jiangAlpha1 ρ := jiangAlpha1_pos hρ0 hgap
    have hσ : 0 ≤ σT_sq :=
      div_nonneg (Finset.sum_nonneg fun t _ ↦ integral_nonneg fun x ↦ sq_nonneg _)
        (Nat.cast_nonneg T)
    positivity
  have hb_pos : 0 < jiangAlpha2 ρ * c := mul_pos (jiangAlpha2_pos hgap) hc
  have hbound := chernoff_subgamma_bound
    (P_tail := (markovChainLaw π P).real {η | u ≤ Spath η})
    (C := 1) (u := u) (V := (T : ℝ) * jiangAlpha1 ρ * σT_sq)
    (b := jiangAlpha2 ρ * c) zero_le_one hu hV_nonneg hb_pos
    (fun s hs0 hbs ↦ ?_)
  · simpa [mul_assoc] using hbound
  · rw [one_mul]
    have h_int : Integrable (fun η ↦ Real.exp (s * Spath η)) (markovChainLaw π P) := by
      refine Integrable.of_bound (hSpath_meas.const_mul s).exp.aestronglyMeasurable
        (Real.exp (s * (T * c))) (ae_of_all _ fun η ↦ ?_)
      rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
      refine Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left ?_ hs0)
      calc Spath η ≤ |Spath η| := le_abs_self _
        _ ≤ ∑ t ∈ Finset.range T, |f t (η t)| := Finset.abs_sum_le_sum_abs _ _
        _ ≤ ∑ _ ∈ Finset.range T, c :=
            Finset.sum_le_sum fun t ht ↦ hf_bdd t (Finset.mem_range.mp ht) (η t)
        _ = T * c := by simp
    have hchern := measure_ge_le_exp_mul_mgf (μ := markovChainLaw π P) (X := Spath) u hs0 h_int
    have hmgf_le := mgf_sum_markovChainLaw_stationary_le P hπ hgap hT hc hf_meas hf_mean hf_bdd
      hs0 (by simpa [mul_assoc] using hbs)
    calc (markovChainLaw π P).real {η | u ≤ Spath η}
        ≤ Real.exp (-s * u) * mgf Spath (markovChainLaw π P) s := hchern
      _ ≤ Real.exp (-s * u) *
            Real.exp ((T : ℝ) * jiangAlpha1 ρ * σT_sq * s ^ 2 /
              (2 * (1 - jiangAlpha2 ρ * c * s))) :=
          mul_le_mul_of_nonneg_left hmgf_le (Real.exp_pos _).le
      _ = Real.exp (-s * u + ((T : ℝ) * jiangAlpha1 ρ * σT_sq) * s ^ 2 /
            (2 * (1 - (jiangAlpha2 ρ * c) * s))) := by
          rw [← Real.exp_add, mul_assoc (jiangAlpha2 ρ) c s]

/-- **Stationary Jiang–Sun–Fan Bernstein quantile inequality**: for every `δ ∈ (0, 1)`, the
strict upper tail above `√(2 * T * α₁(ρ) * σ_T^2 * log(1/δ)) + 2 * α₂(ρ) * c * log(1/δ)` is at
most `δ`. -/
theorem measureReal_sum_gt_quantile_le_jiangBernstein_stationary {X Ω : Type*}
    [MeasurableSpace X] [MeasurableSpace Ω] (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} [IsProbabilityMeasure π] {μ : Measure Ω} [IsProbabilityMeasure μ]
    {Y : ℕ → Ω → X} (hY : HasLaw (fun ω n ↦ Y n ω) (markovChainLaw π P) μ)
    (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {δ : ℝ} (hδ0 : 0 < δ) (hδ1 : δ < 1) :
    let ρ := markovSpectralRadius P hπ
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    μ.real {ω | Real.sqrt (2 * (T : ℝ) * jiangAlpha1 ρ * σT_sq * Real.log (1 / δ)) +
        2 * jiangAlpha2 ρ * c * Real.log (1 / δ) <
          ∑ t ∈ Finset.range T, f t (Y t ω)} ≤ δ := by
  intro ρ σT_sq
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  have hV_nonneg : 0 ≤ (T : ℝ) * jiangAlpha1 ρ * σT_sq := by
    have hα1 : 0 < jiangAlpha1 ρ := jiangAlpha1_pos hρ0 hgap
    have hσ : 0 ≤ σT_sq :=
      div_nonneg (Finset.sum_nonneg fun t _ ↦ integral_nonneg fun x ↦ sq_nonneg _)
        (Nat.cast_nonneg T)
    positivity
  have hb_pos : 0 < jiangAlpha2 ρ * c := mul_pos (jiangAlpha2_pos hgap) hc
  have hq := measureReal_gt_quantile_of_tail_bound_lt
    (μ := μ) (Z := fun ω ↦ ∑ t ∈ Finset.range T, f t (Y t ω))
    (C := 1) (V := (T : ℝ) * jiangAlpha1 ρ * σT_sq) (b := jiangAlpha2 ρ * c) (δ := δ)
    hV_nonneg hb_pos hδ0 hδ1 (fun u' hu' ↦ by
      simpa [one_mul, mul_assoc] using measureReal_sum_ge_le_jiangBernstein_stationary
        P hY hπ hgap hT hc hf_meas hf_mean hf_bdd hu')
  simpa [mul_assoc] using hq

end StationaryBernstein

/-! ### 3. Non-stationary Radon–Nikodym $L^p(\pi)$ change of measure and burn-in -/

section NonstationaryAndBurnIn

/-- Radon–Nikodym $L^p(\pi)$ Hölder + conditional Jensen bridge along `P.markovChainKernel`. -/
private lemma mgf_markovChainLaw_le_rnDerivLpNorm_mul_stationary {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {ν π : Measure X} [IsProbabilityMeasure ν]
    [IsProbabilityMeasure π] (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 < p)
    (hfin : eLpNorm (ν.rnDeriv π) p π < ∞) {S : (ℕ → X) → ℝ} (hS_meas : Measurable S)
    {B : ℝ} (hS_bdd : ∀ ω, |S ω| ≤ B) {s : ℝ} (hs0 : 0 ≤ s) :
    let q := holderConjReal p
    ∫ ω, Real.exp (s * S ω) ∂(markovChainLaw ν P) ≤
      rnDerivLpNorm ν π p *
        (∫ ω, Real.exp ((q * s) * S ω) ∂(markovChainLaw π P)) ^ q⁻¹ := by
  intro q
  have hq1 : 1 ≤ q := one_le_holderConjReal hp1
  have hq_pos : 0 < q := holderConjReal_pos hp1
  let G : (ℕ → X) → ℝ := fun ω ↦ Real.exp (s * S ω)
  let Gq : (ℕ → X) → ℝ := fun ω ↦ Real.exp ((q * s) * S ω)
  have hG_meas : Measurable G := (hS_meas.const_mul s).exp
  have hGq_meas : Measurable Gq := (hS_meas.const_mul (q * s)).exp
  have hG_bdd : ∀ ω, ‖G ω‖ ≤ Real.exp (s * B) := fun ω ↦ by
    rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
    exact Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left ((le_abs_self _).trans (hS_bdd ω)) hs0)
  have hGq_bdd : ∀ ω, ‖Gq ω‖ ≤ Real.exp ((q * s) * B) := fun ω ↦ by
    rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
    exact Real.exp_le_exp.mpr
      (mul_le_mul_of_nonneg_left ((le_abs_self _).trans (hS_bdd ω)) (mul_nonneg hq_pos.le hs0))
  -- Disintegrate `markovChainLaw μ₀ P = P.markovChainKernel ∘ₘ μ₀` for both `ν` and `π`:
  let φ : X → ℝ := fun x ↦ ∫ ω, G ω ∂(P.markovChainKernel x)
  let ψ : X → ℝ := fun x ↦ ∫ ω, Gq ω ∂(P.markovChainKernel x)
  have hφ_sm : StronglyMeasurable φ :=
    (hG_meas.stronglyMeasurable.comp_measurable measurable_snd).integral_kernel_prod_right'
  have hψ_sm : StronglyMeasurable ψ :=
    (hGq_meas.stronglyMeasurable.comp_measurable measurable_snd).integral_kernel_prod_right'
  have hφ_nonneg : ∀ x, 0 ≤ φ x := fun x ↦ integral_nonneg fun _ ↦ (Real.exp_pos _).le
  have hψ_nonneg : ∀ x, 0 ≤ ψ x := fun x ↦ integral_nonneg fun _ ↦ (Real.exp_pos _).le
  have hGq_eq_rpow : ∀ ω, G ω ^ q = Gq ω := fun ω ↦ by
    dsimp [G, Gq]
    rw [← Real.exp_mul, mul_comm (s * S ω) q, mul_assoc]
  have hjensen : ∀ x : X, φ x ^ q ≤ ψ x := fun x ↦ by
    rcases eq_or_lt_of_le hq1 with hq_eq1 | hq_gt1
    · rw [← hq_eq1, Real.rpow_one]
      exact (integral_congr_ae (ae_of_all _ fun ω ↦ by
        dsimp [G, Gq]; rw [← hq_eq1, one_mul])).le
    · have hconv : ConvexOn ℝ (Set.Ici 0) (fun z : ℝ ↦ z ^ q) :=
        (strictConvexOn_rpow hq_gt1).convexOn
      have hcont : ContinuousOn (fun z : ℝ ↦ z ^ q) (Set.Ici 0) :=
        ContinuousOn.rpow_const continuousOn_id fun _ _ ↦ Or.inr hq_pos.le
      have hG_int : Integrable G (P.markovChainKernel x) :=
        Integrable.of_bound hG_meas.aestronglyMeasurable _ (ae_of_all _ hG_bdd)
      have hGq_int : Integrable (fun ω ↦ G ω ^ q) (P.markovChainKernel x) := by
        simp_rw [hGq_eq_rpow]
        exact Integrable.of_bound hGq_meas.aestronglyMeasurable _ (ae_of_all _ hGq_bdd)
      have hjen := hconv.map_integral_le hcont isClosed_Ici
        (ae_of_all _ fun ω ↦ (Real.exp_pos _).le) hG_int hGq_int
      refine hjen.trans_eq (integral_congr_ae (ae_of_all _ fun ω ↦ hGq_eq_rpow ω))
  have hint_ν : ∫ ω, G ω ∂(markovChainLaw ν P) = ∫ x, φ x ∂ν := by
    have hcomp : Integrable G ((P.markovChainKernel ∘ₖ Kernel.const Unit ν) ()) := by
      rw [← Measure.comp_eq_comp_const_apply, ← Measure.markovChainLaw_eq_comp]
      exact Integrable.of_bound hG_meas.aestronglyMeasurable _ (ae_of_all _ hG_bdd)
    rw [Measure.markovChainLaw_eq_comp, Measure.comp_eq_comp_const_apply,
      Kernel.integral_comp hcomp]
    simp [φ]
  have hint_π : ∫ ω, Gq ω ∂(markovChainLaw π P) = ∫ x, ψ x ∂π := by
    have hcomp : Integrable Gq ((P.markovChainKernel ∘ₖ Kernel.const Unit π) ()) := by
      rw [← Measure.comp_eq_comp_const_apply, ← Measure.markovChainLaw_eq_comp]
      exact Integrable.of_bound hGq_meas.aestronglyMeasurable _ (ae_of_all _ hGq_bdd)
    rw [Measure.markovChainLaw_eq_comp, Measure.comp_eq_comp_const_apply,
      Kernel.integral_comp hcomp]
    simp [ψ]
  rw [hint_ν, hint_π]
  have hφ_int_ν : Integrable φ ν := by
    refine Integrable.of_bound hφ_sm.aestronglyMeasurable (Real.exp (s * B))
      (ae_of_all _ fun x ↦ ?_)
    rw [Real.norm_eq_abs, abs_of_nonneg (hφ_nonneg x)]
    have hG_int : Integrable G (P.markovChainKernel x) :=
      Integrable.of_bound hG_meas.aestronglyMeasurable _ (ae_of_all _ hG_bdd)
    calc φ x ≤ ∫ ω, Real.exp (s * B) ∂(P.markovChainKernel x) :=
          integral_mono hG_int (integrable_const _) fun ω ↦ (le_abs_self _).trans
            (by rw [← Real.norm_eq_abs]; exact hG_bdd ω)
      _ = Real.exp (s * B) := by simp [probReal_univ]
  have hψ_int_π : Integrable ψ π := by
    refine Integrable.of_bound hψ_sm.aestronglyMeasurable (Real.exp ((q * s) * B))
      (ae_of_all _ fun x ↦ ?_)
    rw [Real.norm_eq_abs, abs_of_nonneg (hψ_nonneg x)]
    have hGq_int : Integrable Gq (P.markovChainKernel x) :=
      Integrable.of_bound hGq_meas.aestronglyMeasurable _ (ae_of_all _ hGq_bdd)
    calc ψ x ≤ ∫ ω, Real.exp ((q * s) * B) ∂(P.markovChainKernel x) :=
          integral_mono hGq_int (integrable_const _) fun ω ↦ (le_abs_self _).trans
            (by rw [← Real.norm_eq_abs]; exact hGq_bdd ω)
      _ = Real.exp ((q * s) * B) := by simp [probReal_univ]
  have h_lhs_enn : ENNReal.ofReal (∫ x, φ x ∂ν) =
      ∫⁻ x, ν.rnDeriv π x * ENNReal.ofReal (φ x) ∂π := by
    rw [ofReal_integral_eq_lintegral_ofReal hφ_int_ν (ae_of_all _ hφ_nonneg),
      lintegral_rnDeriv_mul hνπ hφ_sm.measurable.ennreal_ofReal.aemeasurable]
  have h_rhs_enn : ENNReal.ofReal (∫ x, ψ x ∂π) = ∫⁻ x, ENNReal.ofReal (ψ x) ∂π :=
    ofReal_integral_eq_lintegral_ofReal hψ_int_π (ae_of_all _ hψ_nonneg)
  have hφ_le_ψ : ∀ x, ENNReal.ofReal (φ x) ^ q ≤ ENNReal.ofReal (ψ x) := fun x ↦ by
    rw [ENNReal.ofReal_rpow_of_nonneg (hφ_nonneg x) hq_pos.le]
    exact ENNReal.ofReal_le_ofReal (hjensen x)
  by_cases htop : p = ∞
  · -- Case `p = ∞`, `q = 1`:
    subst htop
    have hq_eq1 : q = 1 := holderConjReal_top
    rw [hq_eq1, inv_one, Real.rpow_one]
    set M := eLpNorm (ν.rnDeriv π) ∞ π
    have hae_le : ∀ᵐ x ∂π, ν.rnDeriv π x ≤ M := by
      have h := ae_le_eLpNormEssSup (f := ν.rnDeriv π) (μ := π)
      simpa [M, eLpNorm_exponent_top] using h
    have henn_le : ENNReal.ofReal (∫ x, φ x ∂ν) ≤ M * ENNReal.ofReal (∫ x, ψ x ∂π) := by
      rw [h_lhs_enn, h_rhs_enn, ← lintegral_const_mul _ hψ_sm.measurable.ennreal_ofReal]
      refine lintegral_mono_ae (hae_le.mono fun x hx ↦ ?_)
      calc ν.rnDeriv π x * ENNReal.ofReal (φ x)
          ≤ M * ENNReal.ofReal (φ x) := mul_le_mul_of_nonneg_right hx bot_le
        _ ≤ M * ENNReal.ofReal (ψ x) := by
            have h1 := hφ_le_ψ x
            rw [hq_eq1, ENNReal.rpow_one] at h1
            exact mul_le_mul_of_nonneg_left h1 bot_le
    have hfin_rhs : M * ENNReal.ofReal (∫ x, ψ x ∂π) ≠ ∞ :=
      ENNReal.mul_ne_top hfin.ne ENNReal.ofReal_ne_top
    have htoReal := ENNReal.toReal_mono hfin_rhs henn_le
    rwa [ENNReal.toReal_ofReal (integral_nonneg hφ_nonneg), ENNReal.toReal_mul,
      ENNReal.toReal_ofReal (integral_nonneg hψ_nonneg), ← rnDerivLpNorm_def] at htoReal
  · -- Case `1 < p < ∞`: Hölder inequality on `ℝ≥0∞` (`ENNReal.lintegral_mul_le_Lp_mul_Lq`)!
    have hp0 : p ≠ 0 := (zero_lt_one.trans hp1).ne'
    set r : ℝ := p.toReal
    have hr1 : 1 < r := by
      simpa [r] using (ENNReal.toReal_lt_toReal ENNReal.one_ne_top htop).mpr hp1
    have hpq_conj : r.HolderConjugate q := by
      rw [Real.holderConjugate_iff]
      refine ⟨hr1, ?_⟩
      have hq_eq : q = r / (r - 1) := holderConjReal_of_ne_top htop
      rw [hq_eq]
      have h1 : r ≠ 0 := (zero_lt_one.trans hr1).ne'
      have h2 : r - 1 ≠ 0 := by linarith
      field_simp; ring
    have hf_eq : (∫⁻ x, ν.rnDeriv π x ^ r ∂π) ^ (1 / r) = eLpNorm (ν.rnDeriv π) p π := by
      rw [eLpNorm_eq_eLpNorm' hp0 htop, eLpNorm']
      simp [r]
    have hholder := ENNReal.lintegral_mul_le_Lp_mul_Lq π hpq_conj
      (ν.measurable_rnDeriv π).aemeasurable hφ_sm.measurable.ennreal_ofReal.aemeasurable
    have henn_le : ENNReal.ofReal (∫ x, φ x ∂ν) ≤
        eLpNorm (ν.rnDeriv π) p π * (ENNReal.ofReal (∫ x, ψ x ∂π)) ^ q⁻¹ := by
      rw [h_lhs_enn, h_rhs_enn]
      calc ∫⁻ x, ν.rnDeriv π x * ENNReal.ofReal (φ x) ∂π
          ≤ (∫⁻ x, ν.rnDeriv π x ^ r ∂π) ^ (1 / r) *
              (∫⁻ x, ENNReal.ofReal (φ x) ^ q ∂π) ^ (1 / q) := hholder
        _ = eLpNorm (ν.rnDeriv π) p π * (∫⁻ x, ENNReal.ofReal (φ x) ^ q ∂π) ^ q⁻¹ := by
            rw [hf_eq, one_div]
        _ ≤ eLpNorm (ν.rnDeriv π) p π * (∫⁻ x, ENNReal.ofReal (ψ x) ∂π) ^ q⁻¹ :=
            mul_le_mul_of_nonneg_left
              (ENNReal.rpow_le_rpow (lintegral_mono hφ_le_ψ) (inv_nonneg.mpr hq_pos.le)) bot_le
    have hfin_rhs : eLpNorm (ν.rnDeriv π) p π * (ENNReal.ofReal (∫ x, ψ x ∂π)) ^ q⁻¹ ≠ ∞ :=
      ENNReal.mul_ne_top hfin.ne
        (ENNReal.rpow_ne_top_of_nonneg (inv_nonneg.mpr hq_pos.le) ENNReal.ofReal_ne_top)
    have htoReal := ENNReal.toReal_mono hfin_rhs henn_le
    rw [ENNReal.toReal_ofReal (integral_nonneg hφ_nonneg), ENNReal.toReal_mul,
      ← ENNReal.toReal_rpow, ENNReal.toReal_ofReal (integral_nonneg hψ_nonneg),
      ← rnDerivLpNorm_def] at htoReal
    exact htoReal

/-- **Non-stationary Jiang–Sun–Fan two-term exponential MGF bound**:
for `ν ≪ π` with `1 < p ≤ ∞` and finite Radon–Nikodym $L^p(\pi)$ norm, `q = holderConjReal p`,
and `0 ≤ s` with `5 * q * c * s < 1 - ρ`, `E_ν[exp(s * S_T)]` is bounded by `rnDerivLpNorm ν π p`
times the rescaled two-term exponential. -/
theorem mgf_sum_markovChainLaw_nonstationary_le_raw {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {ν π : Measure X} [IsProbabilityMeasure ν]
    [IsProbabilityMeasure π] (hπ : P.Invariant π)
    (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 < p) (hfin : eLpNorm (ν.rnDeriv π) p π < ∞)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {s : ℝ} (hs0 : 0 ≤ s)
    (hs_lt : 5 * holderConjReal p * c * s < 1 - markovSpectralRadius P hπ) :
    let ρ := markovSpectralRadius P hπ
    let q := holderConjReal p
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    ∫ ω, Real.exp (s * ∑ t ∈ Finset.range T, f t (ω t)) ∂(markovChainLaw ν P) ≤
      rnDerivLpNorm ν π p *
        Real.exp ((T : ℝ) * σT_sq / (q * c ^ 2) * (Real.exp (q * s * c) - 1 - q * s * c) +
          (T : ℝ) * q * σT_sq * ρ * s ^ 2 / (1 - ρ - 5 * q * c * s)) := by
  intro ρ q σT_sq
  have hq_pos : 0 < q := holderConjReal_pos hp1
  let Spath : (ℕ → X) → ℝ := fun ω ↦ ∑ t ∈ Finset.range T, f t (ω t)
  have hS_meas : Measurable Spath :=
    Finset.measurable_sum _ fun t ht ↦
      (hf_meas t (Finset.mem_range.mp ht)).comp (measurable_pi_apply t)
  have hS_bdd : ∀ ω, |Spath ω| ≤ T * c := fun ω ↦ by
    calc |Spath ω| ≤ ∑ t ∈ Finset.range T, |f t (ω t)| := Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _ ∈ Finset.range T, c :=
          Finset.sum_le_sum fun t ht ↦ hf_bdd t (Finset.mem_range.mp ht) (ω t)
      _ = T * c := by simp
  have hbridge := mgf_markovChainLaw_le_rnDerivLpNorm_mul_stationary P hνπ hp1 hfin hS_meas
    hS_bdd hs0
  have hqs_lt : 5 * c * (q * s) < 1 - ρ := by linarith
  have hstat := mgf_sum_markovChainLaw_stationary_le_raw P hπ hT hc hf_meas hf_mean hf_bdd
    (mul_nonneg hq_pos.le hs0) hqs_lt
  refine hbridge.trans ?_
  refine mul_le_mul_of_nonneg_left ?_ (rnDerivLpNorm_nonneg ν π p)
  calc (∫ ω, Real.exp ((q * s) * Spath ω) ∂(markovChainLaw π P)) ^ q⁻¹
      ≤ (Real.exp ((T : ℝ) * σT_sq / c ^ 2 * (Real.exp ((q * s) * c) - 1 - (q * s) * c) +
          (T : ℝ) * σT_sq * ρ * (q * s) ^ 2 / (1 - ρ - 5 * c * (q * s)))) ^ q⁻¹ :=
        Real.rpow_le_rpow (integral_nonneg fun _ ↦ (Real.exp_pos _).le) hstat
          (inv_nonneg.mpr hq_pos.le)
    _ = Real.exp (((T : ℝ) * σT_sq / c ^ 2 * (Real.exp ((q * s) * c) - 1 - (q * s) * c) +
          (T : ℝ) * σT_sq * ρ * (q * s) ^ 2 / (1 - ρ - 5 * c * (q * s))) * q⁻¹) :=
        (Real.exp_mul _ _).symm
    _ = Real.exp ((T : ℝ) * σT_sq / (q * c ^ 2) * (Real.exp (q * s * c) - 1 - q * s * c) +
          (T : ℝ) * q * σT_sq * ρ * s ^ 2 / (1 - ρ - 5 * q * c * s)) := by
        congr 1
        have hq_ne : q ≠ 0 := hq_pos.ne'
        have hc_ne : c ^ 2 ≠ 0 := pow_ne_zero 2 hc.ne'
        have hden_ne : 1 - ρ - 5 * q * c * s ≠ 0 := by linarith
        have hden_eq : 1 - ρ - 5 * c * (q * s) = 1 - ρ - 5 * q * c * s := by ring
        rw [hden_eq, show (q * s) * c = q * s * c by ring]
        field_simp

/-- **Non-stationary Jiang–Sun–Fan sub-gamma MGF bound**:
for `0 ≤ s` with `jiangAlpha2 ρ * holderConjReal p * c * s < 1`, `E_ν[exp(s * S_T)]` is bounded by
`rnDerivLpNorm ν π p * exp (T * α₁(ρ) * q * σ_T^2 * s^2 / (2 * (1 - α₂(ρ) * q * c * s)))`. -/
theorem mgf_sum_markovChainLaw_nonstationary_le {X : Type*} [MeasurableSpace X]
    (P : Kernel X X) [IsMarkovKernel P] {ν π : Measure X} [IsProbabilityMeasure ν]
    [IsProbabilityMeasure π] (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 < p) (hfin : eLpNorm (ν.rnDeriv π) p π < ∞)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {s : ℝ} (hs0 : 0 ≤ s)
    (hs_lt : jiangAlpha2 (markovSpectralRadius P hπ) * holderConjReal p * c * s < 1) :
    let ρ := markovSpectralRadius P hπ
    let q := holderConjReal p
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    ∫ ω, Real.exp (s * ∑ t ∈ Finset.range T, f t (ω t)) ∂(markovChainLaw ν P) ≤
      rnDerivLpNorm ν π p *
        Real.exp ((T : ℝ) * jiangAlpha1 ρ * q * σT_sq * s ^ 2 /
          (2 * (1 - jiangAlpha2 ρ * q * c * s))) := by
  intro ρ q σT_sq
  have hq_pos : 0 < q := holderConjReal_pos hp1
  let Spath : (ℕ → X) → ℝ := fun ω ↦ ∑ t ∈ Finset.range T, f t (ω t)
  have hS_meas : Measurable Spath :=
    Finset.measurable_sum _ fun t ht ↦
      (hf_meas t (Finset.mem_range.mp ht)).comp (measurable_pi_apply t)
  have hS_bdd : ∀ ω, |Spath ω| ≤ T * c := fun ω ↦ by
    calc |Spath ω| ≤ ∑ t ∈ Finset.range T, |f t (ω t)| := Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _ ∈ Finset.range T, c :=
          Finset.sum_le_sum fun t ht ↦ hf_bdd t (Finset.mem_range.mp ht) (ω t)
      _ = T * c := by simp
  have hbridge := mgf_markovChainLaw_le_rnDerivLpNorm_mul_stationary P hνπ hp1 hfin hS_meas
    hS_bdd hs0
  have hqs_lt : jiangAlpha2 ρ * c * (q * s) < 1 := by linarith
  have hstat := mgf_sum_markovChainLaw_stationary_le P hπ hgap hT hc hf_meas hf_mean hf_bdd
    (mul_nonneg hq_pos.le hs0) hqs_lt
  refine hbridge.trans ?_
  refine mul_le_mul_of_nonneg_left ?_ (rnDerivLpNorm_nonneg ν π p)
  calc (∫ ω, Real.exp ((q * s) * Spath ω) ∂(markovChainLaw π P)) ^ q⁻¹
      ≤ (Real.exp ((T : ℝ) * jiangAlpha1 ρ * σT_sq * (q * s) ^ 2 /
          (2 * (1 - jiangAlpha2 ρ * c * (q * s))))) ^ q⁻¹ :=
        Real.rpow_le_rpow (integral_nonneg fun _ ↦ (Real.exp_pos _).le) hstat
          (inv_nonneg.mpr hq_pos.le)
    _ = Real.exp (((T : ℝ) * jiangAlpha1 ρ * σT_sq * (q * s) ^ 2 /
          (2 * (1 - jiangAlpha2 ρ * c * (q * s)))) * q⁻¹) :=
        (Real.exp_mul _ _).symm
    _ = Real.exp ((T : ℝ) * jiangAlpha1 ρ * q * σT_sq * s ^ 2 /
          (2 * (1 - jiangAlpha2 ρ * q * c * s))) := by
        congr 1
        have hq_ne : q ≠ 0 := hq_pos.ne'
        have hden_eq : 1 - jiangAlpha2 ρ * c * (q * s) = 1 - jiangAlpha2 ρ * q * c * s := by ring
        rw [hden_eq]
        have hden_ne : 2 * (1 - jiangAlpha2 ρ * q * c * s) ≠ 0 := by linarith
        field_simp

/-- **Non-stationary Jiang–Sun–Fan Bernstein tail inequality**:
for any process `(Y_t)_{t ∈ ℕ}` with law `markovChainLaw ν P` on `(Ω, μ)`, `ν ≪ π` with `1 < p ≤ ∞`
and finite Radon–Nikodym $L^p(\pi)$ norm, and `q = holderConjReal p`, the upper tail at `u > 0` is
at most `rnDerivLpNorm ν π p * exp (-u^2 / (2 * T * α₁(ρ) * q * σ_T^2 + 2 * α₂(ρ) * q * c * u))`. -/
theorem measureReal_sum_ge_le_jiangBernstein_nonstationary {X Ω : Type*} [MeasurableSpace X]
    [MeasurableSpace Ω] (P : Kernel X X) [IsMarkovKernel P] {ν π : Measure X}
    [IsProbabilityMeasure ν] [IsProbabilityMeasure π] {μ : Measure Ω}
    {Y : ℕ → Ω → X} (hY : HasLaw (fun ω n ↦ Y n ω) (markovChainLaw ν P) μ)
    (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 < p) (hfin : eLpNorm (ν.rnDeriv π) p π < ∞)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {u : ℝ} (hu : 0 < u) :
    let ρ := markovSpectralRadius P hπ
    let q := holderConjReal p
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    μ.real {ω | u ≤ ∑ t ∈ Finset.range T, f t (Y t ω)} ≤
      rnDerivLpNorm ν π p *
        Real.exp (-u ^ 2 /
          (2 * (T : ℝ) * jiangAlpha1 ρ * q * σT_sq + 2 * jiangAlpha2 ρ * q * c * u)) := by
  intro ρ q σT_sq
  let Spath : (ℕ → X) → ℝ := fun η ↦ ∑ t ∈ Finset.range T, f t (η t)
  have hSpath_meas : Measurable Spath :=
    Finset.measurable_sum _ fun t ht ↦
      (hf_meas t (Finset.mem_range.mp ht)).comp (measurable_pi_apply t)
  have hprob_eq : μ.real {ω | u ≤ ∑ t ∈ Finset.range T, f t (Y t ω)} =
      (markovChainLaw ν P).real {η | u ≤ Spath η} := by
    have hset : {ω | u ≤ ∑ t ∈ Finset.range T, f t (Y t ω)} =
        (fun ω n ↦ Y n ω) ⁻¹' {η | u ≤ Spath η} := rfl
    have hm_ev : MeasurableSet {η | u ≤ Spath η} := measurableSet_Ici.preimage hSpath_meas
    rw [hset, measureReal_def, measureReal_def, ← hY.map_eq,
      Measure.map_apply_of_aemeasurable hY.aemeasurable hm_ev]
  rw [hprob_eq]
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  have hq_pos : 0 < q := holderConjReal_pos hp1
  have hV_nonneg : 0 ≤ (T : ℝ) * jiangAlpha1 ρ * q * σT_sq := by
    have hα1 : 0 < jiangAlpha1 ρ := jiangAlpha1_pos hρ0 hgap
    have hσ : 0 ≤ σT_sq :=
      div_nonneg (Finset.sum_nonneg fun t _ ↦ integral_nonneg fun x ↦ sq_nonneg _)
        (Nat.cast_nonneg T)
    positivity
  have hb_pos : 0 < jiangAlpha2 ρ * q * c := mul_pos (mul_pos (jiangAlpha2_pos hgap) hq_pos) hc
  have hbound := chernoff_subgamma_bound
    (P_tail := (markovChainLaw ν P).real {η | u ≤ Spath η})
    (C := rnDerivLpNorm ν π p) (u := u)
    (V := (T : ℝ) * jiangAlpha1 ρ * q * σT_sq)
    (b := jiangAlpha2 ρ * q * c)
    (rnDerivLpNorm_nonneg ν π p) hu hV_nonneg hb_pos
    (fun s hs0 hbs ↦ ?_)
  · simpa [mul_assoc] using hbound
  · have h_int : Integrable (fun η ↦ Real.exp (s * Spath η)) (markovChainLaw ν P) := by
      refine Integrable.of_bound (hSpath_meas.const_mul s).exp.aestronglyMeasurable
        (Real.exp (s * (T * c))) (ae_of_all _ fun η ↦ ?_)
      rw [Real.norm_eq_abs, abs_of_pos (Real.exp_pos _)]
      refine Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left ?_ hs0)
      calc Spath η ≤ |Spath η| := le_abs_self _
        _ ≤ ∑ t ∈ Finset.range T, |f t (η t)| := Finset.abs_sum_le_sum_abs _ _
        _ ≤ ∑ _ ∈ Finset.range T, c :=
            Finset.sum_le_sum fun t ht ↦ hf_bdd t (Finset.mem_range.mp ht) (η t)
        _ = T * c := by simp
    have hchern := measure_ge_le_exp_mul_mgf (μ := markovChainLaw ν P) (X := Spath) u hs0 h_int
    have hmgf_le := mgf_sum_markovChainLaw_nonstationary_le P hπ hgap hνπ hp1 hfin hT hc
      hf_meas hf_mean hf_bdd hs0 (by simpa [mul_assoc] using hbs)
    calc (markovChainLaw ν P).real {η | u ≤ Spath η}
        ≤ Real.exp (-s * u) * mgf Spath (markovChainLaw ν P) s := hchern
      _ ≤ Real.exp (-s * u) *
            (rnDerivLpNorm ν π p *
              Real.exp ((T : ℝ) * jiangAlpha1 ρ * q * σT_sq * s ^ 2 /
                (2 * (1 - jiangAlpha2 ρ * q * c * s)))) :=
          mul_le_mul_of_nonneg_left hmgf_le (Real.exp_pos _).le
      _ = rnDerivLpNorm ν π p *
            Real.exp (-s * u + ((T : ℝ) * jiangAlpha1 ρ * q * σT_sq) * s ^ 2 /
              (2 * (1 - (jiangAlpha2 ρ * q * c) * s))) := by
          rw [mul_left_comm, ← Real.exp_add]

/-- **Non-stationary Jiang–Sun–Fan Bernstein quantile inequality**:
for every `δ ∈ (0, 1)`, with `L = log(rnDerivLpNorm ν π p / δ)`,
`μ.real {ω | √(2 * T * α₁(ρ) * q * σ_T^2 * L) + 2 * α₂(ρ) * q * c * L < ∑ t < T, f t (Y t ω)}`
is at most `δ`. -/
theorem measureReal_sum_gt_quantile_le_jiangBernstein_nonstationary {X Ω : Type*}
    [MeasurableSpace X] [MeasurableSpace Ω] (P : Kernel X X) [IsMarkovKernel P]
    {ν π : Measure X} [IsProbabilityMeasure ν] [IsProbabilityMeasure π]
    {μ : Measure Ω} [IsProbabilityMeasure μ] {Y : ℕ → Ω → X}
    (hY : HasLaw (fun ω n ↦ Y n ω) (markovChainLaw ν P) μ)
    (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 < p) (hfin : eLpNorm (ν.rnDeriv π) p π < ∞)
    {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {δ : ℝ} (hδ0 : 0 < δ) (hδ1 : δ < 1) :
    let ρ := markovSpectralRadius P hπ
    let q := holderConjReal p
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    let L := Real.log (rnDerivLpNorm ν π p / δ)
    μ.real {ω | Real.sqrt (2 * (T : ℝ) * jiangAlpha1 ρ * q * σT_sq * L) +
        2 * jiangAlpha2 ρ * q * c * L < ∑ t ∈ Finset.range T, f t (Y t ω)} ≤ δ := by
  intro ρ q σT_sq L
  have hC1 : 1 ≤ rnDerivLpNorm ν π p := one_le_rnDerivLpNorm hνπ hp1.le hfin
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  have hq_pos : 0 < q := holderConjReal_pos hp1
  have hV_nonneg : 0 ≤ (T : ℝ) * jiangAlpha1 ρ * q * σT_sq := by
    have hα1 : 0 < jiangAlpha1 ρ := jiangAlpha1_pos hρ0 hgap
    have hσ : 0 ≤ σT_sq :=
      div_nonneg (Finset.sum_nonneg fun t _ ↦ integral_nonneg fun x ↦ sq_nonneg _)
        (Nat.cast_nonneg T)
    positivity
  have hb_pos : 0 < jiangAlpha2 ρ * q * c := mul_pos (mul_pos (jiangAlpha2_pos hgap) hq_pos) hc
  have hq := measureReal_gt_quantile_of_tail_bound_lt
    (μ := μ) (Z := fun ω ↦ ∑ t ∈ Finset.range T, f t (Y t ω))
    (C := rnDerivLpNorm ν π p) (V := (T : ℝ) * jiangAlpha1 ρ * q * σT_sq)
    (b := jiangAlpha2 ρ * q * c) (δ := δ) hV_nonneg hb_pos hδ0 (hδ1.trans_le hC1)
    (fun u' hu' ↦ by
      simpa [mul_assoc] using
        measureReal_sum_ge_le_jiangBernstein_nonstationary P hY hπ hgap hνπ hp1 hfin hT hc
          hf_meas hf_mean hf_bdd hu')
  simpa [mul_assoc] using hq

/-- **Burn-in Jiang–Sun–Fan Bernstein tail inequality**:
for a post-burn-in trajectory block `∑ t ∈ range T, f t (Y (t₀ + t) ω)` starting after `t₀` steps,
the prefactor contracts to `rnDerivLpNorm ((P ^ t₀) ∘ₘ ν) π p ≤ rnDerivLpNorm ν π p`. -/
theorem measureReal_sum_shift_ge_le_jiangBernstein_burnIn {X Ω : Type*}
    [MeasurableSpace X] [MeasurableSpace Ω] (P : Kernel X X) [IsMarkovKernel P]
    {ν π : Measure X} [IsProbabilityMeasure ν] [IsProbabilityMeasure π]
    {μ : Measure Ω} {Y : ℕ → Ω → X}
    (hY : HasLaw (fun ω n ↦ Y n ω) (markovChainLaw ν P) μ)
    (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 < p) (hfin : eLpNorm (ν.rnDeriv π) p π < ∞)
    (t₀ : ℕ) {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {u : ℝ} (hu : 0 < u) :
    let ρ := markovSpectralRadius P hπ
    let q := holderConjReal p
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    μ.real {ω | u ≤ ∑ t ∈ Finset.range T, f t (Y (t₀ + t) ω)} ≤
      rnDerivLpNorm ((P ^ t₀ : Kernel X X) ∘ₘ ν) π p *
        Real.exp (-u ^ 2 /
          (2 * (T : ℝ) * jiangAlpha1 ρ * q * σT_sq + 2 * jiangAlpha2 ρ * q * c * u)) ∧
      rnDerivLpNorm ((P ^ t₀ : Kernel X X) ∘ₘ ν) π p ≤ rnDerivLpNorm ν π p := by
  intro ρ q σT_sq
  obtain ⟨hν_t0_ac, hfin_t0, hnorm_le⟩ := rnDerivLpNorm_comp_pow_le P hπ hνπ hp1.le hfin t₀
  have hshift_law : HasLaw (fun ω n ↦ Y (t₀ + n) ω)
      (markovChainLaw ((P ^ t₀ : Kernel X X) ∘ₘ ν) P) μ := by
    have heq : (fun ω n ↦ Y (t₀ + n) ω) = (shift X)^[t₀] ∘ fun ω n ↦ Y n ω := by
      ext ω n; simp [Function.comp_apply, shift_iterate_apply, Nat.add_comm]
    rw [heq, ← Measure.markovChainLaw_map_shift_iterate]
    apply HasLaw.comp _ hY
    exact ⟨(measurable_shift_iterate t₀).aemeasurable, rfl⟩
  refine ⟨?_, hnorm_le⟩
  exact measureReal_sum_ge_le_jiangBernstein_nonstationary P hshift_law hπ hgap hν_t0_ac hp1
    hfin_t0 hT hc hf_meas hf_mean hf_bdd hu

/-- **Burn-in Jiang–Sun–Fan Bernstein quantile inequality**:
for every `δ ∈ (0, 1)`, the post-burn-in block `∑ t ∈ range T, f t (Y (t₀ + t) ω)` satisfies the
quantile bound with `L_{t₀} = log(rnDerivLpNorm ((P ^ t₀) ∘ₘ ν) π p / δ)`. -/
theorem measureReal_sum_shift_gt_quantile_le_jiangBernstein_burnIn {X Ω : Type*}
    [MeasurableSpace X] [MeasurableSpace Ω] (P : Kernel X X) [IsMarkovKernel P]
    {ν π : Measure X} [IsProbabilityMeasure ν] [IsProbabilityMeasure π]
    {μ : Measure Ω} [IsProbabilityMeasure μ] {Y : ℕ → Ω → X}
    (hY : HasLaw (fun ω n ↦ Y n ω) (markovChainLaw ν P) μ)
    (hπ : P.Invariant π) (hgap : markovSpectralRadius P hπ < 1)
    (hνπ : ν ≪ π) {p : ℝ≥0∞} (hp1 : 1 < p) (hfin : eLpNorm (ν.rnDeriv π) p π < ∞)
    (t₀ : ℕ) {T : ℕ} (hT : 1 ≤ T) {c : ℝ} (hc : 0 < c) {f : ℕ → X → ℝ}
    (hf_meas : ∀ t < T, Measurable (f t))
    (hf_mean : ∀ t < T, ∫ x, f t x ∂π = 0)
    (hf_bdd : ∀ t < T, ∀ x, |f t x| ≤ c)
    {δ : ℝ} (hδ0 : 0 < δ) (hδ1 : δ < 1) :
    let ρ := markovSpectralRadius P hπ
    let q := holderConjReal p
    let σT_sq := (∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π) / (T : ℝ)
    let L := Real.log (rnDerivLpNorm ((P ^ t₀ : Kernel X X) ∘ₘ ν) π p / δ)
    μ.real {ω | Real.sqrt (2 * (T : ℝ) * jiangAlpha1 ρ * q * σT_sq * L) +
        2 * jiangAlpha2 ρ * q * c * L < ∑ t ∈ Finset.range T, f t (Y (t₀ + t) ω)} ≤ δ := by
  intro ρ q σT_sq L
  obtain ⟨hν_t0_ac, hfin_t0, _⟩ := rnDerivLpNorm_comp_pow_le P hπ hνπ hp1.le hfin t₀
  have hshift_law : HasLaw (fun ω n ↦ Y (t₀ + n) ω)
      (markovChainLaw ((P ^ t₀ : Kernel X X) ∘ₘ ν) P) μ := by
    have heq : (fun ω n ↦ Y (t₀ + n) ω) = (shift X)^[t₀] ∘ fun ω n ↦ Y n ω := by
      ext ω n; simp [Function.comp_apply, shift_iterate_apply, Nat.add_comm]
    rw [heq, ← Measure.markovChainLaw_map_shift_iterate]
    apply HasLaw.comp _ hY
    exact ⟨(measurable_shift_iterate t₀).aemeasurable, rfl⟩
  exact measureReal_sum_gt_quantile_le_jiangBernstein_nonstationary P hshift_law hπ hgap hν_t0_ac
    hp1 hfin_t0 hT hc hf_meas hf_mean hf_bdd hδ0 hδ1

end NonstationaryAndBurnIn

/-! ### 4. Realizability and sharpness witnesses -/

section Witnesses

/-- Lazy directed 3-cycle transition kernel `P(x) = (1/2) δ_x + (1/2) δ_{x + 1}` on `Fin 3`. -/
private def lazyCycle3Kernel : Kernel (Fin 3) (Fin 3) :=
  ⟨fun x ↦ (2⁻¹ : ℝ≥0∞) • Measure.dirac x + (2⁻¹ : ℝ≥0∞) • Measure.dirac (x + 1),
    measurable_of_countable _⟩

private instance instIsMarkovKernelLazyCycle3Kernel : IsMarkovKernel lazyCycle3Kernel := by
  refine ⟨fun x ↦ ⟨?_⟩⟩
  simp only [lazyCycle3Kernel, Kernel.coe_mk, Measure.add_apply, Measure.smul_apply,
    Measure.dirac_apply' _ MeasurableSet.univ, Set.indicator_univ, Pi.one_apply, smul_eq_mul,
    mul_one]
  exact ENNReal.inv_two_add_inv_two

private lemma lazyCycle3_invariant_uniform :
    lazyCycle3Kernel.Invariant (ProbabilityTheory.uniformOn (Set.univ : Set (Fin 3))) := by
  set π := ProbabilityTheory.uniformOn (Set.univ : Set (Fin 3))
  rw [Kernel.Invariant, Measure.ext_iff_singleton]
  intro y
  rw [Measure.bind_apply (measurableSet_singleton y) lazyCycle3Kernel.aemeasurable,
    lintegral_fintype]
  have hunif : ∀ z : Fin 3, π {z} = (3 : ℝ≥0∞)⁻¹ := fun z ↦ by
    simp [π, ProbabilityTheory.uniformOn_univ]
  simp only [lazyCycle3Kernel, Kernel.coe_mk, Measure.add_apply, Measure.smul_apply, smul_eq_mul, hunif]
  fin_cases y <;>
    · rw [Fin.sum_univ_three]
      simp (config := { decide := true }) only [Measure.dirac_apply' _ (measurableSet_singleton _),
        Set.indicator_apply, Pi.one_apply, if_true, if_false]
      norm_num
      rw [← two_mul, ← mul_assoc, ENNReal.mul_inv_cancel (by norm_num) (by norm_num), one_mul]

/-- **Non-reversible realizability witness**:
the lazy directed 3-cycle on `Fin 3` with uniform stationary law `π` and initial law `ν = δ_0` is
strictly non-reversible (`¬ IsReversible lazyCycle3Kernel π`), satisfies
`markovSpectralRadius = 1 / 2` (`jiangAlpha1 = 3`, `jiangAlpha2 = 10`), and has
`rnDerivLpNorm (dirac 0) π ∞ = 3`. -/
theorem exists_nonReversible_markovChain_jiangBernstein :
    ∃ (P : Kernel (Fin 3) (Fin 3)) (_ : IsMarkovKernel P)
      (π ν : Measure (Fin 3)) (_ : IsProbabilityMeasure π) (_ : IsProbabilityMeasure ν)
      (hπ : P.Invariant π),
      ¬ P.IsReversible π ∧
      markovSpectralRadius P hπ = 1 / 2 ∧
      jiangAlpha1 (markovSpectralRadius P hπ) = 3 ∧
      jiangAlpha2 (markovSpectralRadius P hπ) = 10 ∧
      ν ≪ π ∧
      eLpNorm (ν.rnDeriv π) ∞ π < ∞ ∧
      rnDerivLpNorm ν π ∞ = 3 := by
  let π : Measure (Fin 3) := ProbabilityTheory.uniformOn (Set.univ : Set (Fin 3))
  let ν : Measure (Fin 3) := Measure.dirac 0
  have hπ_prob : IsProbabilityMeasure π :=
    ProbabilityTheory.isProbabilityMeasure_uniformOn Set.finite_univ Set.univ_nonempty
  have hν_prob : IsProbabilityMeasure ν := Measure.dirac.isProbabilityMeasure
  have hπ_inv : lazyCycle3Kernel.Invariant π := lazyCycle3_invariant_uniform
  have hae_eval : ∀ {f₁ f₂ : Fin 3 → ℝ}, f₁ =ᵐ[π] f₂ → ∀ x : Fin 3, f₁ x = f₂ x := by
    intro f₁ f₂ hae x
    by_contra hne
    have hx_pos : π {x} ≠ 0 := by simp [π, ProbabilityTheory.uniformOn_univ]
    exact hx_pos (measure_mono_null (Set.singleton_subset_iff.mpr hne) (ae_iff.mp hae))
  have hunif_real : ∀ x : Fin 3, π.real {x} = 1 / 3 := fun x ↦ by
    simp [Measure.real, π, ProbabilityTheory.uniformOn_univ]
  have hρ_eq : markovSpectralRadius lazyCycle3Kernel hπ_inv = 1 / 2 := by
    have h_cent_sum : ∀ g : Lp ℝ 2 π, g ∈ centeredL2 π →
        (g : Fin 3 → ℝ) 0 + (g : Fin 3 → ℝ) 1 + (g : Fin 3 → ℝ) 2 = 0 := by
      intro g hg
      have h0 : ∫ x, (g : Fin 3 → ℝ) x ∂π = 0 := mem_centeredL2_iff.mp hg
      rw [integral_fintype ((Lp.memLp g).integrable one_le_two), Fin.sum_univ_three] at h0
      simp only [hunif_real, smul_eq_mul] at h0
      linarith
    have h_norm_sq : ∀ h : Lp ℝ 2 π,
        ‖h‖ ^ 2 =
          ((h : Fin 3 → ℝ) 0 ^ 2 + (h : Fin 3 → ℝ) 1 ^ 2 + (h : Fin 3 → ℝ) 2 ^ 2) / 3 := by
      intro h
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      simp_rw [RCLike.inner_apply, conj_trivial, ← sq]
      rw [integral_fintype ((Lp.memLp h).integrable_sq), Fin.sum_univ_three]
      simp only [hunif_real, smul_eq_mul]
      ring
    have h_TP_val : ∀ (h : Lp ℝ 2 π) (x : Fin 3),
        (markovL2Op lazyCycle3Kernel hπ_inv h : Fin 3 → ℝ) x =
          ((h : Fin 3 → ℝ) x + (h : Fin 3 → ℝ) (x + 1)) / 2 := by
      intro h x
      rw [hae_eval (coeFn_markovL2Op lazyCycle3Kernel hπ_inv h) x, markovBochnerFun_apply,
        integral_fintype Integrable.of_finite]
      have hprob_sum : ∀ y : Fin 3,
          (lazyCycle3Kernel x).real {y} =
            (if y = x then (1 / 2 : ℝ) else 0) + (if y = x + 1 then (1 / 2 : ℝ) else 0) := by
        intro y
        have hne_step : x ≠ x + 1 := by fin_cases x <;> decide
        simp only [Measure.real, lazyCycle3Kernel, Kernel.coe_mk, Measure.add_apply, Measure.smul_apply,
          smul_eq_mul, Measure.dirac_apply' _ (measurableSet_singleton y), Set.indicator_apply,
          Set.mem_singleton_iff, Pi.one_apply]
        rw [ENNReal.toReal_add (by finiteness) (by finiteness)]
        by_cases hyx : y = x
        · subst hyx; simp [hne_step.symm]
        · by_cases hy1 : y = x + 1
          · subst hy1; simp [Ne.symm hyx]
          · simp [hyx, hy1, Ne.symm hyx, Ne.symm hy1]
      simp_rw [hprob_sum, smul_eq_mul, add_mul, Finset.sum_add_distrib]
      simp only [ite_mul, zero_mul, Finset.sum_ite_eq', Finset.mem_univ, ↓reduceIte]
      ring
    have h_op_norm_eq : ∀ g : centeredL2 π,
        ‖centeredMarkovL2Op lazyCycle3Kernel hπ_inv g‖ = (1 / 2 : ℝ) * ‖g‖ := by
      intro g
      have hsum0 := h_cent_sum g.1 g.2
      have hsq : ‖centeredMarkovL2Op lazyCycle3Kernel hπ_inv g‖ ^ 2 = ((1 / 2 : ℝ) * ‖g‖) ^ 2 := by
        have hg_coe : ‖centeredMarkovL2Op lazyCycle3Kernel hπ_inv g‖ =
            ‖(centeredMarkovL2Op lazyCycle3Kernel hπ_inv g).1‖ := (Submodule.norm_coe _).symm
        have hg_coe2 : ‖g‖ = ‖g.1‖ := (Submodule.norm_coe g).symm
        rw [hg_coe, hg_coe2, mul_pow,
          h_norm_sq ((centeredMarkovL2Op lazyCycle3Kernel hπ_inv g).1), h_norm_sq g.1]
        have h0 := h_TP_val g.1 0
        have h1 := h_TP_val g.1 1
        have h2 := h_TP_val g.1 2
        have h01 : (0 : Fin 3) + 1 = 1 := rfl
        have h11 : (1 : Fin 3) + 1 = 2 := rfl
        have h21 : (2 : Fin 3) + 1 = 0 := rfl
        rw [h01] at h0; rw [h11] at h1; rw [h21] at h2
        change ((markovL2Op lazyCycle3Kernel hπ_inv g.1 : Fin 3 → ℝ) 0 ^ 2 +
            (markovL2Op lazyCycle3Kernel hπ_inv g.1 : Fin 3 → ℝ) 1 ^ 2 +
            (markovL2Op lazyCycle3Kernel hπ_inv g.1 : Fin 3 → ℝ) 2 ^ 2) / 3 = _
        rw [h0, h1, h2]
        nlinarith
      exact (sq_eq_sq₀ (norm_nonneg _) (by positivity)).mp hsq
    let gFun : Fin 3 → ℝ := ![1, -1, 0]
    have hg_mem : MemLp gFun 2 π :=
      MemLp.of_bound (measurable_of_countable _).aestronglyMeasurable 1
        (ae_of_all _ fun x ↦ by fin_cases x <;> norm_num [gFun])
    let gLp : Lp ℝ 2 π := hg_mem.toLp gFun
    have hg_val : ∀ x : Fin 3, (gLp : Fin 3 → ℝ) x = gFun x :=
      hae_eval (MemLp.coeFn_toLp hg_mem)
    have hg_cent : gLp ∈ centeredL2 π := by
      rw [mem_centeredL2_iff, integral_fintype ((Lp.memLp gLp).integrable one_le_two),
        Fin.sum_univ_three]
      simp only [hg_val, hunif_real, smul_eq_mul, gFun, Matrix.cons_val_zero,
        Matrix.cons_val_one, Matrix.cons_val]
      norm_num
    let gSub : centeredL2 π := ⟨gLp, hg_cent⟩
    have hgSub_ne : ‖gSub‖ ≠ 0 := by
      intro h0
      have hsq := h_norm_sq gLp
      rw [show ‖gLp‖ = ‖gSub‖ from rfl, h0] at hsq
      simp only [hg_val, gFun, Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.cons_val] at hsq
      norm_num at hsq
    rw [markovSpectralRadius_def]
    refine le_antisymm
      (ContinuousLinearMap.opNorm_le_bound _ (by positivity) fun g ↦ (h_op_norm_eq g).le) ?_
    have hle := (centeredMarkovL2Op lazyCycle3Kernel hπ_inv).le_opNorm gSub
    rw [h_op_norm_eq gSub] at hle
    exact le_of_mul_le_mul_right hle (lt_of_le_of_ne (norm_nonneg _) hgSub_ne.symm)
  have hν_ac : ν ≪ π := by
    refine Measure.AbsolutelyContinuous.mk fun s _ hs ↦ ?_
    by_cases h0 : (0 : Fin 3) ∈ s
    · exfalso
      have hπ0 : π {0} ≠ 0 := by simp [π, ProbabilityTheory.uniformOn_univ]
      exact hπ0 (measure_mono_null (Set.singleton_subset_iff.mpr h0) hs)
    · simp [ν, h0]
  have hrn_val : ν.rnDeriv π = fun x ↦ if x = 0 then (3 : ℝ≥0∞) else 0 := by
    funext x
    have hset := Measure.setLIntegral_rnDeriv hν_ac ({x} : Set (Fin 3))
    rw [lintegral_singleton] at hset
    have hπx : π {x} = (3 : ℝ≥0∞)⁻¹ := by simp [π, ProbabilityTheory.uniformOn_univ]
    rw [hπx] at hset
    by_cases hx0 : x = 0
    · subst hx0
      have hν0 : ν {0} = 1 := by simp [ν]
      rw [hν0] at hset
      have hmul := congrArg (· * 3) hset
      change (∂ν/∂π) 0 * 3⁻¹ * 3 = 1 * 3 at hmul
      rw [mul_assoc, ENNReal.inv_mul_cancel (by norm_num) (by norm_num), mul_one, one_mul] at hmul
      simp [hmul]
    · have hνx : ν {x} = 0 := by simp [ν, hx0]
      rw [hνx] at hset
      have hmul := congrArg (· * 3) hset
      change (∂ν/∂π) x * 3⁻¹ * 3 = 0 * 3 at hmul
      rw [mul_assoc, ENNReal.inv_mul_cancel (by norm_num) (by norm_num), mul_one, zero_mul] at hmul
      simp [hx0, hmul]
  have heLp_eq : eLpNorm (ν.rnDeriv π) ∞ π = 3 := by
    rw [hrn_val, eLpNorm_exponent_top]
    refine le_antisymm ?_ ?_
    · refine essSup_le_of_ae_le 3 (ae_of_all _ fun x ↦ ?_)
      change ‖if x = (0 : Fin 3) then (3 : ℝ≥0∞) else 0‖ₑ ≤ 3
      by_cases hx0 : x = 0 <;> simp [hx0]
    · refine le_of_forall_lt fun b hb ↦ ?_
      by_contra hnot
      have h_le : eLpNormEssSup (fun x : Fin 3 ↦ if x = 0 then (3 : ℝ≥0∞) else 0) π ≤ b :=
        le_of_not_gt hnot
      have hae : ∀ᵐ x ∂π, ‖if x = (0 : Fin 3) then (3 : ℝ≥0∞) else 0‖ₑ ≤ b :=
        ae_le_eLpNormEssSup.mono fun x hx ↦ hx.trans h_le
      have hπ0 : π {0} ≠ 0 := by simp [π, ProbabilityTheory.uniformOn_univ]
      have h0_le : (3 : ℝ≥0∞) ≤ b := by
        by_contra hgt
        exact hπ0 (measure_mono_null (Set.singleton_subset_iff.mpr (by simpa using hgt))
          (ae_iff.mp hae))
      exact hb.not_ge h0_le
  refine ⟨lazyCycle3Kernel, inferInstance, π, ν, hπ_prob, hν_prob, hπ_inv, ?_, hρ_eq, ?_, ?_,
    hν_ac, ?_, ?_⟩
  · rw [Kernel.isReversible_iff_singleton]
    intro hrev
    have h01 := hrev 0 1
    have hπ0 : π {0} = (3 : ℝ≥0∞)⁻¹ := by simp [π, ProbabilityTheory.uniformOn_univ]
    have hπ1 : π {1} = (3 : ℝ≥0∞)⁻¹ := by simp [π, ProbabilityTheory.uniformOn_univ]
    have hP01 : lazyCycle3Kernel 0 {1} = (2 : ℝ≥0∞)⁻¹ := by
      simp [lazyCycle3Kernel, Measure.dirac_apply' _ (measurableSet_singleton _)]
    have hP10 : lazyCycle3Kernel 1 {0} = 0 := by
      simp [lazyCycle3Kernel, Measure.dirac_apply' _ (measurableSet_singleton _)]
    rw [hπ0, hπ1, hP01, hP10, mul_zero] at h01
    norm_num at h01
  · rw [hρ_eq, jiangAlpha1_def]; norm_num
  · rw [hρ_eq, jiangAlpha2_of_ne_zero (by norm_num)]; norm_num
  · rw [heLp_eq]; exact ENNReal.ofNat_lt_top
  · rw [rnDerivLpNorm_def, heLp_eq]; norm_num

/-- **Sharpness of `markovSpectralRadius P hπ < 1`**:
the two-state identity kernel `Kernel.id` on `Bool` with uniform stationary law `π` has
`markovSpectralRadius = 1`, and for the centered observable `f(true) = 1`, `f(false) = -1` bounded
by `1`, `(markovChainLaw π Kernel.id).real {ω | T ≤ ∑ t ∈ range T, f (ω t)} = 1 / 2` for every
`T ≥ 1`, violating exponential decay in `T`. -/
theorem exists_markovChain_spectralRadius_one_violating_concentration :
    ∃ (P : Kernel Bool Bool) (_ : IsMarkovKernel P)
      (π : Measure Bool) (_ : IsProbabilityMeasure π)
      (hπ : P.Invariant π) (f : Bool → ℝ),
      P.IsReversible π ∧
      markovSpectralRadius P hπ = 1 ∧
      Measurable f ∧
      ∫ x, f x ∂π = 0 ∧
      (∀ x, |f x| ≤ 1) ∧
      ∀ T : ℕ, 1 ≤ T →
        (markovChainLaw π P).real {ω | (T : ℝ) ≤ ∑ t ∈ Finset.range T, f (ω t)} = 1 / 2 := by
  let P : Kernel Bool Bool := Kernel.id
  let π : Measure Bool := ProbabilityTheory.uniformOn (Set.univ : Set Bool)
  have hπ_prob : IsProbabilityMeasure π :=
    ProbabilityTheory.isProbabilityMeasure_uniformOn Set.finite_univ Set.univ_nonempty
  have hπ_inv : P.Invariant π := by simp [P, Kernel.Invariant]
  let f : Bool → ℝ := fun b ↦ if b then 1 else -1
  have hunif : ∀ b : Bool, π {b} = (2 : ℝ≥0∞)⁻¹ := fun b ↦ by
    rw [show π = ProbabilityTheory.uniformOn Set.univ from rfl,
      ProbabilityTheory.uniformOn_univ]
    simp [Fintype.card_bool]
  have hunif_real : ∀ b : Bool, π.real {b} = 1 / 2 := fun b ↦ by
    rw [Measure.real, hunif b]; norm_num
  have hae_eval : ∀ {g₁ g₂ : Bool → ℝ}, g₁ =ᵐ[π] g₂ → ∀ b : Bool, g₁ b = g₂ b := by
    intro g₁ g₂ hae b
    by_contra hne
    have hb_pos : π {b} ≠ 0 := by rw [hunif b]; norm_num
    exact hb_pos (measure_mono_null (Set.singleton_subset_iff.mpr hne) (ae_iff.mp hae))
  refine ⟨P, inferInstance, π, hπ_prob, hπ_inv, f, ?_, ?_, measurable_of_countable _, ?_, ?_, ?_⟩
  · rw [Kernel.isReversible_iff_singleton]
    intro a b
    by_cases hab : a = b
    · subst hab; rfl
    · have h1 : P a {b} = 0 := by simp [P, Kernel.id_apply, hab]
      have h2 : P b {a} = 0 := by simp [P, Kernel.id_apply, Ne.symm hab]
      rw [h1, h2, mul_zero, mul_zero]
  · have hf_cent : ∫ x, f x ∂π = 0 := by
      rw [integral_fintype Integrable.of_finite]
      simp [f, hunif_real]
    have hf_mem : MemLp f 2 π :=
      MemLp.of_bound (measurable_of_countable _).aestronglyMeasurable 1
        (ae_of_all _ fun b ↦ by cases b <;> norm_num [f])
    let fLp : Lp ℝ 2 π := hf_mem.toLp f
    have hfLp_cent : fLp ∈ centeredL2 π := by
      rw [mem_centeredL2_iff]
      refine (integral_congr_ae (MemLp.coeFn_toLp hf_mem)).trans hf_cent
    have hfLp_norm : ‖fLp‖ = 1 := by
      have hsq : ‖fLp‖ ^ 2 = 1 ^ 2 := by
        rw [← real_inner_self_eq_norm_sq, L2.inner_def]
        simp_rw [RCLike.inner_apply, conj_trivial, ← sq]
        rw [integral_fintype ((Lp.memLp fLp).integrable_sq)]
        have hv : ∀ b : Bool, (fLp : Bool → ℝ) b = f b := hae_eval (MemLp.coeFn_toLp hf_mem)
        simp [hv, f, hunif_real]
      exact (sq_eq_sq₀ (norm_nonneg _) zero_le_one).mp hsq
    have hTP_id : centeredMarkovL2Op P hπ_inv = ContinuousLinearMap.id ℝ (centeredL2 π) := by
      ext1 g
      apply Subtype.ext
      ext1
      refine (coeFn_markovL2Op P hπ_inv g.1).trans (ae_of_all _ fun b ↦ ?_)
      rw [markovBochnerFun_apply]
      simp only [P, Kernel.id_apply]
      exact integral_dirac (fun y ↦ (g.1 : Bool → ℝ) y) b
    refine le_antisymm (markovSpectralRadius_le_one P hπ_inv) ?_
    rw [markovSpectralRadius_def, hTP_id]
    let gSub : centeredL2 π := ⟨fLp, hfLp_cent⟩
    have hle := (ContinuousLinearMap.id ℝ (centeredL2 π)).le_opNorm gSub
    have hg_norm : ‖gSub‖ = 1 := hfLp_norm
    simpa [hg_norm] using hle
  · rw [integral_fintype Integrable.of_finite]
    simp [f, hunif_real]
  · intro b; cases b <;> norm_num [f]
  · intro T hT
    have hconst_coord : ∀ (b : Bool) (t : ℕ),
        ∀ᵐ ω ∂(markovChainLaw (Measure.dirac b) P), ω t = b := by
      intro b t
      have hlaw : HasLaw (fun ω : ℕ → Bool ↦ ω t) (Measure.dirac b)
          (markovChainLaw (Measure.dirac b) P) := by
        have hpow : (P ^ t : Kernel Bool Bool) = Kernel.id := by
          induction t with
          | zero => rfl
          | succ n ihn =>
            have hP_id : P = Kernel.id := rfl
            rw [Kernel.pow_add, pow_one, ihn, hP_id, Kernel.id_comp]
        refine ⟨(measurable_pi_apply t).aemeasurable, ?_⟩
        rw [Measure.markovChainLaw_map_eval, hpow, Measure.id_comp]
      exact hlaw.ae_eq_of_dirac
    let ev : Set (ℕ → Bool) := {ω | (T : ℝ) ≤ ∑ t ∈ Finset.range T, f (ω t)}
    have hev_meas : MeasurableSet ev :=
      measurableSet_Ici.preimage
        (Finset.measurable_sum _ fun t _ ↦ (measurable_of_countable f).comp (measurable_pi_apply t))
    have htrue : markovChainLaw (Measure.dirac true) P ev = 1 := by
      have hae_all : ∀ᵐ ω ∂(markovChainLaw (Measure.dirac true) P),
          ∀ t ∈ Finset.range T, ω t = true := by
        have hfin : (Finset.range T : Set ℕ).Countable := Finset.countable_toSet _
        exact (ae_ball_iff hfin).mpr fun t _ ↦ hconst_coord true t
      have hae_mem : ∀ᵐ ω ∂(markovChainLaw (Measure.dirac true) P), ω ∈ ev := by
        filter_upwards [hae_all] with ω hω
        dsimp [ev]
        have hsum : (∑ t ∈ Finset.range T, f (ω t)) = (T : ℝ) := by
          calc (∑ t ∈ Finset.range T, f (ω t))
              = ∑ _ ∈ Finset.range T, (1 : ℝ) :=
                Finset.sum_congr rfl fun t ht ↦ by rw [hω t ht]; rfl
            _ = (T : ℝ) := by simp
        rw [hsum]
      rw [← measure_univ (μ := markovChainLaw (Measure.dirac true) P)]
      exact measure_congr (ae_eq_univ.mpr hae_mem)
    have hfalse : markovChainLaw (Measure.dirac false) P ev = 0 := by
      have hae_all : ∀ᵐ ω ∂(markovChainLaw (Measure.dirac false) P),
          ∀ t ∈ Finset.range T, ω t = false := by
        have hfin : (Finset.range T : Set ℕ).Countable := Finset.countable_toSet _
        exact (ae_ball_iff hfin).mpr fun t _ ↦ hconst_coord false t
      have hae_not : ∀ᵐ ω ∂(markovChainLaw (Measure.dirac false) P), ω ∉ ev := by
        filter_upwards [hae_all] with ω hω hmem
        dsimp [ev] at hmem
        have hsum : (∑ t ∈ Finset.range T, f (ω t)) = -(T : ℝ) := by
          calc (∑ t ∈ Finset.range T, f (ω t))
              = ∑ _ ∈ Finset.range T, (-1 : ℝ) :=
                Finset.sum_congr rfl fun t ht ↦ by rw [hω t ht]; rfl
            _ = -(T : ℝ) := by simp
        rw [hsum] at hmem
        have hT_pos : (0 : ℝ) < (T : ℝ) := by exact_mod_cast hT
        linarith
      exact (prob_compl_eq_one_iff hev_meas).mp (by
        rw [← measure_univ (μ := markovChainLaw (Measure.dirac false) P)]
        exact measure_congr (ae_eq_univ.mpr hae_not))
    have hbind : markovChainLaw π P ev = (2 : ℝ≥0∞)⁻¹ := by
      rw [Measure.markovChainLaw_eq_comp,
        Measure.bind_apply hev_meas P.markovChainKernel.aemeasurable, lintegral_fintype]
      simp [Kernel.markovChainKernel_apply, htrue, hfalse, hunif]
    change (markovChainLaw π P).real ev = 1 / 2
    rw [measureReal_def, hbind]
    norm_num

end Witnesses

end MeasureTheory
