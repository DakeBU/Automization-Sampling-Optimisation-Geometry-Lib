/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use measure-specific scalar evaluation, the 4.33 interval and induction names, a scoped heartbeat allowance, and the one-dimensional Jacobian theorem for exp substitution. -/
module

public import Mathlib.Analysis.Calculus.ContDiff.Basic
public import Mathlib.Analysis.SpecialFunctions.Gamma.Basic
public import Mathlib.MeasureTheory.Constructions.Pi
public import Mathlib.MeasureTheory.Integral.IntervalIntegral.Basic
public import Mathlib.Probability.ConditionalProbability
public import Mathlib.Probability.Distributions.Geometric

import Mathlib.Analysis.Calculus.ContDiff.Deriv
import Mathlib.Analysis.Calculus.SmoothSeries
import Mathlib.Analysis.Fourier.AddCircle
import Mathlib.Analysis.Normed.Group.InfiniteSum
import Mathlib.Analysis.PSeries
import Mathlib.Analysis.SpecialFunctions.Gamma.Beta
import Mathlib.MeasureTheory.Integral.DominatedConvergence
import Mathlib.MeasureTheory.Integral.IntegralEqImproper

/-!
# Simple Binomial Decay Process, Hitting Probabilities, and Log-Periodic Oscillations

This module develops the simple binomial decay Markov chain `(Y_p)_{p ∈ ℕ}` starting at `Y_0 = n`
with transition law `Y_{p + 1} | Y_p = m ~ Binom(m, q)` for `q ∈ (0, 1)`, following B. Eisenberg,
G. Stengle, and G. Strang (*Amer. Math. Monthly* **100**(9) (1993), 859–865).

On `Fin n → ℕ` under `binomialDecayLaw q n = Measure.pi (fun _ ↦ geomLaw q)` of geometric
lifetimes `P(G_j = p) = (1 - q) q^p`, we set `binomialDecayChain n ω p = #{j | p ≤ ω j}` and prove
conditional `Binom` transitions, hitting and shifted-index recurrences, exact series and
geometric-tie duality, the interval visit bound `∑_{l=a}^b δ_l(n) ≤ (1 - b q / a)⁻¹`, locally
uniform log-periodic convergence to the smooth `1`-periodic profile `binomialDecayLimitFun q l`,
its Gamma–Fourier expansion, non-constancy, and non-convergence of `n ↦ δ_l(n)` as `n → ∞`.
-/

public section

open Filter Function MeasureTheory Set Topology TopologicalSpace
open scoped ENNReal

namespace ProbabilityTheory

/-! ### 1. Geometric Lifetime Law and Product Realization of Binomial Decay -/

/-- Geometric lifetime PMF on `ℕ` with survival parameter `q ∈ [0, 1)` and mass `(1 - q) q^p`
(corresponding to `geometricMeasure` with parameter `1 - q`). -/
noncomputable def geomPMF (q : ℝ) (hq0 : 0 ≤ q) (hq1 : q < 1) : PMF ℕ :=
  (geometricMeasure ⟨1 - q, ⟨sub_nonneg.mpr hq1.le, sub_le_self 1 hq0⟩⟩).toPMF
theorem geomPMF_def (q : ℝ) (hq0 : 0 ≤ q) (hq1 : q < 1) : geomPMF q hq0 hq1 =
    (geometricMeasure ⟨1 - q, ⟨sub_nonneg.mpr hq1.le, sub_le_self 1 hq0⟩⟩).toPMF := by rfl
@[simp, grind =] theorem geomPMF_apply (q : ℝ) (hq0 : 0 ≤ q) (hq1 : q < 1) (p : ℕ) :
    geomPMF q hq0 hq1 p = ENNReal.ofReal ((1 - q) * q ^ p) := by
  have hpne : (⟨1 - q, ⟨sub_nonneg.mpr hq1.le, sub_le_self 1 hq0⟩⟩ : unitInterval) ≠ 0 :=
    fun h0 ↦ by have : (1 : ℝ) - q = 0 := congrArg Subtype.val h0; linarith
  rw [geomPMF_def, Measure.toPMF_apply, geometricMeasure_singleton hpne p]
  exact congrArg ENNReal.ofReal (by ring)
/-- Geometric lifetime law on `ℕ` with survival parameter `q ∈ [0, 1)` (corresponding to
`geometricMeasure` with parameter `1 - q`, extended by `Measure.dirac 0` outside `[0, 1)`). -/
noncomputable def geomLaw (q : ℝ) : Measure ℕ :=
  if h : 0 ≤ q ∧ q < 1 then (geomPMF q h.1 h.2).toMeasure else Measure.dirac 0
theorem geomLaw_def (q : ℝ) : geomLaw q =
    if h : 0 ≤ q ∧ q < 1 then (geomPMF q h.1 h.2).toMeasure else Measure.dirac 0 := by rfl
theorem geomLaw_of_mem_Ico {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) :
    geomLaw q = (geomPMF q hq0 hq1).toMeasure := by simp [geomLaw_def, hq0, hq1]
/-- `geomLaw q` is a probability measure on `ℕ` for every `q : ℝ`. -/
instance instIsProbabilityMeasureGeomLaw (q : ℝ) : IsProbabilityMeasure (geomLaw q) := by
  rw [geomLaw_def]; split_ifs <;> infer_instance
theorem geomLaw_eq_geometricMeasure {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) :
    geomLaw q = geometricMeasure ⟨1 - q, ⟨sub_nonneg.mpr hq1.le, sub_le_self 1 hq0⟩⟩ := by
  rw [geomLaw_of_mem_Ico hq0 hq1, geomPMF_def, Measure.toPMF_toMeasure]
theorem geomLaw_singleton {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (p : ℕ) :
    geomLaw q {p} = ENNReal.ofReal ((1 - q) * q ^ p) := by
  rw [geomLaw_of_mem_Ico hq0 hq1, PMF.toMeasure_apply_singleton _ _ (measurableSet_singleton p),
    geomPMF_apply]
theorem geomLaw_real_singleton {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (p : ℕ) :
    (geomLaw q).real {p} = (1 - q) * q ^ p := by
  rw [Measure.real, geomLaw_singleton hq0 hq1 p,
    ENNReal.toReal_ofReal (mul_nonneg (sub_nonneg.mpr hq1.le) (pow_nonneg hq0 p))]
theorem geomLaw_Iio {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (p : ℕ) :
    geomLaw q (Set.Iio p) = ENNReal.ofReal (1 - q ^ p) := by
  have hsum : ∑ k ∈ Finset.range p, (1 - q) * q ^ k = 1 - q ^ p := by
    induction p with | zero => simp | succ p ih => rw [Finset.sum_range_succ, ih]; ring
  rw [show (Set.Iio p : Set ℕ) = (Finset.range p : Set ℕ) by ext k; simp,
    geomLaw_of_mem_Ico hq0 hq1, PMF.toMeasure_apply_finset]; simp only [geomPMF_apply]
  rw [← ENNReal.ofReal_sum_of_nonneg (fun k _ ↦
    mul_nonneg (sub_nonneg.mpr hq1.le) (pow_nonneg hq0 k)), hsum]
theorem geomLaw_real_Iio {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (p : ℕ) :
    (geomLaw q).real (Set.Iio p) = 1 - q ^ p := by
  rw [Measure.real, geomLaw_Iio hq0 hq1 p,
    ENNReal.toReal_ofReal (sub_nonneg.mpr (pow_le_one₀ hq0 hq1.le))]
theorem geomLaw_real_Ici {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (p : ℕ) :
    (geomLaw q).real (Set.Ici p) = q ^ p := by
  have huniv : (geomLaw q).real (Set.Iio p ∪ (Set.Iio p)ᶜ) = 1 := by simp
  rw [measureReal_union disjoint_compl_right MeasurableSet.of_discrete,
    geomLaw_real_Iio hq0 hq1 p] at huniv
  rw [show (Set.Ici p : Set ℕ) = (Set.Iio p)ᶜ by ext k; simp]; linarith
theorem geomLaw_Ici {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (p : ℕ) :
    geomLaw q (Set.Ici p) = ENNReal.ofReal (q ^ p) := by
  rw [← ofReal_measureReal (measure_lt_top (geomLaw q) _).ne, geomLaw_real_Ici hq0 hq1 p]
/-- Product probability measure on `Fin n → ℕ` driving `n`-particle binomial decay. -/
noncomputable def binomialDecayLaw (q : ℝ) (n : ℕ) : Measure (Fin n → ℕ) :=
  Measure.pi (fun _ : Fin n ↦ geomLaw q)
theorem binomialDecayLaw_def (q : ℝ) (n : ℕ) :
    binomialDecayLaw q n = Measure.pi (fun _ : Fin n ↦ geomLaw q) := by rfl
/-- `binomialDecayLaw q n` is a probability measure on `Fin n → ℕ`. -/
instance instIsProbabilityMeasureBinomialDecayLaw (q : ℝ) (n : ℕ) :
    IsProbabilityMeasure (binomialDecayLaw q n) := by rw [binomialDecayLaw_def]; infer_instance
theorem binomialDecayLaw_pi (q : ℝ) (n : ℕ) (A : Fin n → Set ℕ) :
    binomialDecayLaw q n (Set.pi Set.univ A) = ∏ j : Fin n, geomLaw q (A j) := by
  rw [binomialDecayLaw_def, Measure.pi_pi]
theorem binomialDecayLaw_real_pi (q : ℝ) (n : ℕ) (A : Fin n → Set ℕ) :
    (binomialDecayLaw q n).real (Set.pi Set.univ A) = ∏ j : Fin n, (geomLaw q).real (A j) := by
  rw [Measure.real, binomialDecayLaw_pi, ENNReal.toReal_prod]; rfl
/-- The set of surviving particles `{j : Fin n | p ≤ ω j}` at discrete step `p`. -/
def binomialDecaySurvivors (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) : Finset (Fin n) :=
  Finset.univ.filter fun j : Fin n ↦ p ≤ ω j
theorem binomialDecaySurvivors_def (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) :
    binomialDecaySurvivors n ω p = Finset.univ.filter fun j : Fin n ↦ p ≤ ω j := by rfl
@[simp, grind =] theorem mem_binomialDecaySurvivors {n : ℕ} {ω : Fin n → ℕ} {p : ℕ} {j : Fin n} :
    j ∈ binomialDecaySurvivors n ω p ↔ p ≤ ω j := by simp [binomialDecaySurvivors_def]
@[simp] theorem binomialDecaySurvivors_zero (n : ℕ) (ω : Fin n → ℕ) :
    binomialDecaySurvivors n ω 0 = Finset.univ := by ext j; simp
theorem binomialDecaySurvivors_succ_subset (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) :
    binomialDecaySurvivors n ω (p + 1) ⊆ binomialDecaySurvivors n ω p :=
  fun _ hj ↦ mem_binomialDecaySurvivors.mpr (by have := mem_binomialDecaySurvivors.mp hj; omega)
/-- The simple binomial decay chain `Y_p(ω) = #{j : Fin n | p ≤ ω j}` on `Fin n → ℕ`. -/
def binomialDecayChain (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) : ℕ :=
  (Finset.univ.filter fun j : Fin n ↦ p ≤ ω j).card
theorem binomialDecayChain_def (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) :
    binomialDecayChain n ω p = (Finset.univ.filter fun j : Fin n ↦ p ≤ ω j).card := by rfl
theorem card_binomialDecaySurvivors (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) :
    (binomialDecaySurvivors n ω p).card = binomialDecayChain n ω p := by rfl
@[simp] theorem binomialDecayChain_zero (n : ℕ) (ω : Fin n → ℕ) :
    binomialDecayChain n ω 0 = n := by simp [binomialDecayChain_def]
theorem binomialDecayChain_le (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) : binomialDecayChain n ω p ≤ n := by
  simpa [binomialDecayChain_def] using Finset.card_filter_le Finset.univ (fun j ↦ p ≤ ω j)
theorem binomialDecayChain_succ_le (n : ℕ) (ω : Fin n → ℕ) (p : ℕ) :
    binomialDecayChain n ω (p + 1) ≤ binomialDecayChain n ω p :=
  Finset.card_le_card (binomialDecaySurvivors_succ_subset n ω p)
theorem antitone_binomialDecayChain (n : ℕ) (ω : Fin n → ℕ) : Antitone (binomialDecayChain n ω) :=
  antitone_nat_of_succ_le (binomialDecayChain_succ_le n ω)
theorem eventually_binomialDecayChain_eq_zero (n : ℕ) (ω : Fin n → ℕ) :
    ∀ᶠ p in atTop, binomialDecayChain n ω p = 0 :=
  eventually_atTop.mpr ⟨Finset.univ.sup ω + 1, fun p hp ↦ by
    rw [binomialDecayChain_def, Finset.card_eq_zero, Finset.filter_eq_empty_iff]
    intro j hj; have := Finset.le_sup (f := ω) hj; omega⟩
theorem tendsto_binomialDecayChain_atTop (n : ℕ) (ω : Fin n → ℕ) :
    Tendsto (binomialDecayChain n ω) atTop (𝓝 0) :=
  tendsto_const_nhds.congr' ((eventually_binomialDecayChain_eq_zero n ω).mono fun _ h ↦ h.symm)
theorem ae_tendsto_binomialDecayChain_atTop (q : ℝ) (n : ℕ) :
    ∀ᵐ ω ∂binomialDecayLaw q n, Tendsto (binomialDecayChain n ω) atTop (𝓝 0) :=
  Filter.Eventually.of_forall (tendsto_binomialDecayChain_atTop n)

private lemma measureReal_biUnion_powersetCard_const {α β : Type*} [MeasurableSpace β]
    [DiscreteMeasurableSpace β] (μ : Measure β) [IsFiniteMeasure μ] (U : Finset α) (k : ℕ)
    (E : Finset α → Set β) (v : ℝ) (hdisj : Set.PairwiseDisjoint ↑(U.powersetCard k) E)
    (hv : ∀ S ∈ U.powersetCard k, μ.real (E S) = v) :
    μ.real (⋃ S ∈ U.powersetCard k, E S) = (U.card.choose k : ℝ) * v := by
  rw [measureReal_biUnion_finset hdisj (fun _ _ ↦ MeasurableSet.of_discrete),
    Finset.sum_congr rfl hv, Finset.sum_const, Finset.card_powersetCard, nsmul_eq_mul]

theorem binomialDecayLaw_real_survivors_eq {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) {n : ℕ}
    (p : ℕ) (S : Finset (Fin n)) :
    (binomialDecayLaw q n).real {ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} =
      (q ^ p) ^ S.card * (1 - q ^ p) ^ (n - S.card) := by
  classical
  rw [show ({ω : Fin n → ℕ | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} : Set _) =
        Set.pi Set.univ (fun j : Fin n ↦ if j ∈ S then Set.Ici p else Set.Iio p) by
      ext ω; simp only [Set.mem_ofPred_eq, Set.mem_univ_pi]
      exact forall_congr' fun j ↦ by by_cases hj : j ∈ S <;> simp [hj],
    binomialDecayLaw_real_pi, ← Finset.prod_sdiff (Finset.subset_univ S),
    Finset.prod_eq_pow_card (b := 1 - q ^ p) (fun j hj ↦ by
      simp [(Finset.mem_sdiff.mp hj).2, geomLaw_real_Iio hq0 hq1]),
    Finset.prod_eq_pow_card (b := q ^ p) (fun j hj ↦ by simp [hj, geomLaw_real_Ici hq0 hq1]),
    Finset.card_sdiff_of_subset (Finset.subset_univ S), Finset.card_univ, Fintype.card_fin,
    mul_comm]
private lemma binomialDecayLaw_real_survivors_step_eq {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) {n : ℕ}
    (p : ℕ) {S T : Finset (Fin n)} (hTS : T ⊆ S) :
    (binomialDecayLaw q n).real
        {ω | binomialDecaySurvivors n ω p = S ∧ binomialDecaySurvivors n ω (p + 1) = T} =
      (q ^ p) ^ S.card * (1 - q ^ p) ^ (n - S.card) *
        (q ^ T.card * (1 - q) ^ (S.card - T.card)) := by
  classical
  let A : Fin n → Set ℕ := fun j ↦
    if j ∈ T then Set.Ici (p + 1) else if j ∈ S then {p} else Set.Iio p
  have hset : ({ω : Fin n → ℕ |
      binomialDecaySurvivors n ω p = S ∧ binomialDecaySurvivors n ω (p + 1) = T}) =
      Set.pi Set.univ A := by
    ext ω; simp only [Set.mem_ofPred_eq, Finset.ext_iff, mem_binomialDecaySurvivors,
      Set.mem_univ_pi, ← forall_and, A]; refine forall_congr' fun j ↦ ?_
    by_cases hjT : j ∈ T <;> by_cases hjS : j ∈ S
    · simp only [hjT, hjS, ↓reduceIte, iff_true, Set.mem_Ici]; omega
    · exact absurd (hTS hjT) hjS
    · simp only [hjT, hjS, ↓reduceIte, iff_true, iff_false, Set.mem_singleton_iff]; omega
    · simp only [hjT, hjS, ↓reduceIte, iff_false, Set.mem_Iio]; omega
  rw [hset, binomialDecayLaw_real_pi, ← Finset.prod_sdiff (Finset.subset_univ S),
    ← Finset.prod_sdiff hTS,
    Finset.prod_eq_pow_card (b := 1 - q ^ p) (fun j hj ↦ by
      have hjS : j ∉ S := (Finset.mem_sdiff.mp hj).2
      simp [A, hjS, show j ∉ T from fun h ↦ hjS (hTS h), geomLaw_real_Iio hq0 hq1]),
    Finset.prod_eq_pow_card (b := (1 - q) * q ^ p) (fun j hj ↦ by
      rcases Finset.mem_sdiff.mp hj with ⟨hjS, hjT⟩
      simp [A, hjS, hjT, geomLaw_real_singleton hq0 hq1]),
    Finset.prod_eq_pow_card (b := q ^ (p + 1)) (fun j hj ↦ by
      simp [A, hj, geomLaw_real_Ici hq0 hq1]),
    Finset.card_sdiff_of_subset hTS, Finset.card_sdiff_of_subset (Finset.subset_univ S),
    Finset.card_univ, Fintype.card_fin, pow_succ, mul_pow, mul_pow,
    show (1 - q ^ p) ^ (n - S.card) * (((1 - q) ^ (S.card - T.card) *
        (q ^ p) ^ (S.card - T.card)) * ((q ^ p) ^ T.card * q ^ T.card)) =
      ((q ^ p) ^ T.card * (q ^ p) ^ (S.card - T.card)) * (1 - q ^ p) ^ (n - S.card) *
        (q ^ T.card * (1 - q) ^ (S.card - T.card)) by ring,
    ← pow_add, Nat.add_sub_of_le (Finset.card_le_card hTS)]
theorem binomialDecayLaw_real_survivors_inter_chain_succ_eq {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {n : ℕ} (p : ℕ) (S : Finset (Fin n)) (k : ℕ) : (binomialDecayLaw q n).real
      ({ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} ∩ {ω | binomialDecayChain n ω (p + 1) = k}) =
      (q ^ p) ^ S.card * (1 - q ^ p) ^ (n - S.card) *
        ((S.card.choose k : ℝ) * q ^ k * (1 - q) ^ (S.card - k)) := by
  classical
  rw [show ({ω : Fin n → ℕ | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} ∩
        {ω | binomialDecayChain n ω (p + 1) = k}) = ⋃ T ∈ S.powersetCard k,
          {ω | binomialDecaySurvivors n ω p = S ∧ binomialDecaySurvivors n ω (p + 1) = T} by
      ext ω; simp only [Set.mem_inter_iff, Set.mem_ofPred_eq, Set.mem_iUnion,
        Finset.mem_powersetCard, ← card_binomialDecaySurvivors]
      refine ⟨fun ⟨hS, hk⟩ ↦ ?_, fun ⟨T, ⟨_, hk⟩, hSe, hTe⟩ ↦
        ⟨fun j ↦ by simpa [Finset.ext_iff] using congrArg (j ∈ ·) hSe, by rw [hTe, hk]⟩⟩
      have hSe : binomialDecaySurvivors n ω p = S := by ext j; simpa using hS j
      exact ⟨binomialDecaySurvivors n ω (p + 1),
        ⟨by simpa [hSe] using binomialDecaySurvivors_succ_subset n ω p, hk⟩, hSe, rfl⟩,
    measureReal_biUnion_powersetCard_const _ S k
      (fun T ↦ {ω | binomialDecaySurvivors n ω p = S ∧ binomialDecaySurvivors n ω (p + 1) = T})
      ((q ^ p) ^ S.card * (1 - q ^ p) ^ (n - S.card) * (q ^ k * (1 - q) ^ (S.card - k)))
      (fun _ _ _ _ hne ↦ Set.disjoint_left.mpr fun _ h1 h2 ↦ hne (h1.2.symm.trans h2.2))
      (fun T hT ↦ by
        rcases Finset.mem_powersetCard.mp hT with ⟨hTS, hk⟩
        rw [binomialDecayLaw_real_survivors_step_eq hq0 hq1 p hTS, hk])]; ring
theorem cond_binomialDecayChain_succ_given_survivors {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {n p : ℕ} {S : Finset (Fin n)} (hpS : p = 0 → S = Finset.univ) (k : ℕ) :
    ((binomialDecayLaw q n)[|{ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S}]).real
        {ω | binomialDecayChain n ω (p + 1) = k} =
      (S.card.choose k : ℝ) * q ^ k * (1 - q) ^ (S.card - k) := by
  have hposA : 0 < (q ^ p) ^ S.card * (1 - q ^ p) ^ (n - S.card) := by
    rcases eq_or_ne p 0 with rfl | hp0
    · rw [hpS rfl, Finset.card_univ, Fintype.card_fin, Nat.sub_self]; positivity
    · have := sub_pos.mpr (pow_lt_one₀ hq0.le hq1 hp0); positivity
  rw [Measure.real, cond_apply MeasurableSet.of_discrete, ENNReal.toReal_mul, ENNReal.toReal_inv,
    ← Measure.real, ← Measure.real,
    binomialDecayLaw_real_survivors_inter_chain_succ_eq hq0.le hq1 p S k,
    binomialDecayLaw_real_survivors_eq hq0.le hq1 p S, inv_mul_cancel_left₀ hposA.ne']
theorem binomialDecayLaw_real_chain_one_eq {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (n k : ℕ) :
    (binomialDecayLaw q n).real {ω | binomialDecayChain n ω 1 = k} =
      (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k) := by
  rw [show ({ω : Fin n → ℕ | binomialDecayChain n ω 1 = k} : Set _) =
      {ω | ∀ j : Fin n, 0 ≤ ω j ↔ j ∈ (Finset.univ : Finset (Fin n))} ∩
        {ω | binomialDecayChain n ω 1 = k} by ext ω; simp,
    binomialDecayLaw_real_survivors_inter_chain_succ_eq hq0 hq1 0 Finset.univ k]; simp
theorem cond_binomialDecayChain_one_given_zero {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) (n k : ℕ) :
    ((binomialDecayLaw q n)[|{ω | binomialDecayChain n ω 0 = n}]).real
        {ω | binomialDecayChain n ω 1 = k} =
      (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k) := by
  rw [show ({ω : Fin n → ℕ | binomialDecayChain n ω 0 = n} : Set _) = Set.univ by ext ω; simp,
    cond_univ, binomialDecayLaw_real_chain_one_eq hq0 hq1 n k]

theorem cond_binomialDecayChain_succ_given_chain {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {n p m : ℕ} (hmn : m ≤ n) (hp0 : p = 0 → m = n) (k : ℕ) :
    ((binomialDecayLaw q n)[|{ω | binomialDecayChain n ω p = m}]).real
        {ω | binomialDecayChain n ω (p + 1) = k} =
      (m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k) := by
  classical
  let C : Set (Fin n → ℕ) := {ω | binomialDecayChain n ω p = m}
  let B : Set (Fin n → ℕ) := {ω | binomialDecayChain n ω (p + 1) = k}
  have hpartC : C = ⋃ S ∈ (Finset.univ : Finset (Fin n)).powersetCard m,
      {ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} := by
    ext ω; simp only [C, Set.mem_ofPred_eq, Set.mem_iUnion, Finset.mem_powersetCard,
      Finset.subset_univ, true_and, ← card_binomialDecaySurvivors]
    exact ⟨fun hm ↦ ⟨binomialDecaySurvivors n ω p, hm, fun _ ↦ mem_binomialDecaySurvivors.symm⟩,
      fun ⟨S, hc, hS⟩ ↦ by rw [show binomialDecaySurvivors n ω p = S by ext j; simpa using hS j,
        hc]⟩
  have hdisj : Set.PairwiseDisjoint ↑((Finset.univ : Finset (Fin n)).powersetCard m)
      (fun S : Finset (Fin n) ↦ ({ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} : Set (Fin n → ℕ))) :=
    fun _ _ _ _ hne ↦ Set.disjoint_left.mpr fun _ h1 h2 ↦
      hne (Finset.ext fun j ↦ (h1 j).symm.trans (h2 j))
  have hprobC : (binomialDecayLaw q n).real C =
      (n.choose m : ℝ) * ((q ^ p) ^ m * (1 - q ^ p) ^ (n - m)) := by
    rw [hpartC, measureReal_biUnion_powersetCard_const (binomialDecayLaw q n) Finset.univ m
      (fun S ↦ {ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S}) ((q ^ p) ^ m * (1 - q ^ p) ^ (n - m)) hdisj
      (fun S hS ↦ by rw [binomialDecayLaw_real_survivors_eq hq0.le hq1 p S,
        (Finset.mem_powersetCard.mp hS).2]), Finset.card_univ, Fintype.card_fin]
  have hprobCB : (binomialDecayLaw q n).real (C ∩ B) =
      ((n.choose m : ℝ) * ((q ^ p) ^ m * (1 - q ^ p) ^ (n - m))) *
        ((m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k)) := by
    rw [show C ∩ B = ⋃ S ∈ (Finset.univ : Finset (Fin n)).powersetCard m,
          ({ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} ∩ B) by rw [hpartC, Set.iUnion₂_inter],
      measureReal_biUnion_powersetCard_const _ Finset.univ m
        (fun S ↦ {ω | ∀ j : Fin n, p ≤ ω j ↔ j ∈ S} ∩ B)
        ((q ^ p) ^ m * (1 - q ^ p) ^ (n - m) * ((m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k)))
        (fun _ h1 _ h2 hne ↦ (hdisj h1 h2 hne).mono Set.inter_subset_left Set.inter_subset_left)
        fun S hS ↦ by
          rw [binomialDecayLaw_real_survivors_inter_chain_succ_eq hq0.le hq1 p S k,
            (Finset.mem_powersetCard.mp hS).2], Finset.card_univ, Fintype.card_fin]; ring
  have hpos : 0 < (n.choose m : ℝ) * ((q ^ p) ^ m * (1 - q ^ p) ^ (n - m)) := by
    refine mul_pos (Nat.cast_pos.mpr (Nat.choose_pos hmn)) ?_
    rcases eq_or_ne p 0 with rfl | hpne
    · rw [hp0 rfl, Nat.sub_self]; positivity
    · have := sub_pos.mpr (pow_lt_one₀ hq0.le hq1 hpne); positivity
  rw [Measure.real, cond_apply (MeasurableSet.of_discrete : MeasurableSet C), ENNReal.toReal_mul,
    ENNReal.toReal_inv, ← Measure.real, ← Measure.real, hprobCB, hprobC,
    inv_mul_cancel_left₀ hpos.ne']

/-! ### 2. Hitting & Tie Probabilities, Recurrence, Closed-Form Series, and Visit Bound -/

/-- Hitting probability `δ_l(n)` that the `n`-particle binomial decay chain ever visits `l`. -/
noncomputable def binomialDecayHitProb (q : ℝ) (l n : ℕ) : ℝ :=
  (binomialDecayLaw q n).real {ω | ∃ p : ℕ, binomialDecayChain n ω p = l}
theorem binomialDecayHitProb_def (q : ℝ) (l n : ℕ) : binomialDecayHitProb q l n =
    (binomialDecayLaw q n).real {ω | ∃ p : ℕ, binomialDecayChain n ω p = l} := by rfl
theorem binomialDecayHitProb_nonneg (q : ℝ) (l n : ℕ) : 0 ≤ binomialDecayHitProb q l n :=
  measureReal_nonneg
theorem binomialDecayHitProb_le_one (q : ℝ) (l n : ℕ) : binomialDecayHitProb q l n ≤ 1 :=
  ENNReal.toReal_le_of_le_ofReal zero_le_one (by simpa using prob_le_one)
@[simp] theorem binomialDecayHitProb_zero_left (q : ℝ) (n : ℕ) :
    binomialDecayHitProb q 0 n = 1 := by
  rw [binomialDecayHitProb_def, Set.eq_univ_of_forall
    (s := {ω | ∃ p, binomialDecayChain n ω p = 0})
    fun ω ↦ (eventually_binomialDecayChain_eq_zero n ω).exists, probReal_univ]
theorem binomialDecayHitProb_of_lt (q : ℝ) {l n : ℕ} (h : n < l) :
    binomialDecayHitProb q l n = 0 := by
  rw [binomialDecayHitProb_def, Set.eq_empty_of_forall_notMem
    (s := {ω | ∃ p, binomialDecayChain n ω p = l})
    fun ω ⟨p, hp⟩ ↦ by have := binomialDecayChain_le n ω p; omega, measureReal_empty]
@[simp] theorem binomialDecayHitProb_self (q : ℝ) (l : ℕ) : binomialDecayHitProb q l l = 1 := by
  rw [binomialDecayHitProb_def, Set.eq_univ_of_forall
    (s := {ω | ∃ p, binomialDecayChain l ω p = l})
    fun ω ↦ ⟨0, binomialDecayChain_zero l ω⟩, probReal_univ]
/-- Geometric-maximum tie probability `δ̃_l(n)` that `∃ p, Y_p = l ∧ Y_{p + 1} = 0`. -/
noncomputable def geomMaxTieProb (q : ℝ) (l n : ℕ) : ℝ := (binomialDecayLaw q n).real
  {ω | ∃ p : ℕ, binomialDecayChain n ω p = l ∧ binomialDecayChain n ω (p + 1) = 0}
theorem geomMaxTieProb_def (q : ℝ) (l n : ℕ) : geomMaxTieProb q l n = (binomialDecayLaw q n).real
    {ω | ∃ p : ℕ, binomialDecayChain n ω p = l ∧ binomialDecayChain n ω (p + 1) = 0} := by rfl
theorem geomMaxTieProb_of_lt (q : ℝ) {l n : ℕ} (h : n < l) : geomMaxTieProb q l n = 0 := by
  rw [geomMaxTieProb_def, Set.eq_empty_of_forall_notMem
    (s := {ω | ∃ p, binomialDecayChain n ω p = l ∧ binomialDecayChain n ω (p + 1) = 0})
    fun ω ⟨p, hp, _⟩ ↦ by have := binomialDecayChain_le n ω p; omega, measureReal_empty]
private def projSurvivors {n : ℕ} (S : Finset (Fin n)) (e : Fin S.card ≃ S)
    (ω : Fin n → ℕ) : Fin S.card → ℕ := fun i ↦ ω (e i) - 1
private def embedSurvivors {n : ℕ} [DecidableEq (Fin n)] (S : Finset (Fin n))
    (e : Fin S.card ≃ S) (ω' : Fin S.card → ℕ) : Fin n → ℕ :=
  fun j ↦ if hj : j ∈ S then ω' (e.symm ⟨j, hj⟩) + 1 else 0
private lemma embedSurvivors_projSurvivors {n : ℕ} [DecidableEq (Fin n)] (S : Finset (Fin n))
    (e : Fin S.card ≃ S) {ω : Fin n → ℕ} (hS : binomialDecaySurvivors n ω 1 = S) :
    embedSurvivors S e (projSurvivors S e ω) = ω := by
  funext j; dsimp only [embedSurvivors, projSurvivors]; split_ifs with hjS
  · have := mem_binomialDecaySurvivors.mp ((Finset.ext_iff.mp hS j).mpr hjS)
    simp only [Equiv.apply_symm_apply]; omega
  · have : ¬ 1 ≤ ω j :=
      fun h ↦ hjS ((Finset.ext_iff.mp hS j).mp (mem_binomialDecaySurvivors.mpr h))
    omega
private lemma binomialDecayChain_embedSurvivors {n : ℕ} (S : Finset (Fin n))
    (e : Fin S.card ≃ S) (ω' : Fin S.card → ℕ) (p : ℕ) :
    binomialDecayChain n (embedSurvivors S e ω') (p + 1) = binomialDecayChain S.card ω' p := by
  symm; simp only [binomialDecayChain_def]
  refine Finset.card_bij (fun i _ ↦ (e i : Fin n)) (fun i hi ↦ ?_)
    (fun _ _ _ _ h ↦ e.injective (Subtype.ext h)) (fun j hj ↦ ?_)
  · simp only [Finset.mem_filter, Finset.mem_univ, true_and] at hi ⊢
    have hj : (e i : Fin n) ∈ S := (e i).2; simp only [embedSurvivors, hj, ↓reduceDIte]
    rw [show e.symm ⟨(e i : Fin n), hj⟩ = i from e.symm_apply_apply i]; omega
  · simp only [Finset.mem_filter, Finset.mem_univ, true_and] at hj
    by_cases hjS : j ∈ S <;> simp only [embedSurvivors, hjS, ↓reduceDIte] at hj
    · exact ⟨e.symm ⟨j, hjS⟩, by simp; omega, by simp⟩
    · omega
private lemma map_restrict_survivors_one {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) {n : ℕ}
    (S : Finset (Fin n)) (e : Fin S.card ≃ S) :
    ((binomialDecayLaw q n).restrict {ω | binomialDecaySurvivors n ω 1 = S}).map
        (projSurvivors S e) =
      ENNReal.ofReal (q ^ S.card * (1 - q) ^ (n - S.card)) • binomialDecayLaw q S.card := by
  apply Measure.ext_of_singleton; intro ω'
  rw [Measure.map_apply Measurable.of_discrete (measurableSet_singleton ω'),
    Measure.restrict_apply (Measurable.of_discrete (measurableSet_singleton ω')),
    Measure.smul_apply, smul_eq_mul]
  have hsing : ∀ {m : ℕ} (x : Fin m → ℕ),
      binomialDecayLaw q m {x} = ∏ j : Fin m, geomLaw q {x j} := fun x ↦ by
    rw [show ({x} : Set _) = Set.pi Set.univ (fun j ↦ {x j}) by ext y; simp [funext_iff],
      binomialDecayLaw_pi]
  have hS_prod : ∏ x ∈ S, geomLaw q {embedSurvivors S e ω' x} =
      ENNReal.ofReal (q ^ S.card) * ∏ i : Fin S.card, geomLaw q {ω' i} := by
    rw [Finset.prod_bij (s := S) (t := Finset.univ) (g := fun i ↦ geomLaw q {ω' i + 1})
        (fun j hj ↦ e.symm ⟨j, hj⟩) (fun _ _ ↦ Finset.mem_univ _)
        (fun _ _ _ _ h ↦ by simpa using congrArg Subtype.val (e.symm.injective h))
        (fun i _ ↦ ⟨(e i).1, (e i).2, e.symm_apply_apply i⟩)
        (fun j hj ↦ by simp [embedSurvivors, hj]),
      Finset.prod_congr rfl (g := fun i ↦ ENNReal.ofReal q * geomLaw q {ω' i}) (fun i _ ↦ by
        rw [geomLaw_singleton hq0 hq1 (ω' i + 1), geomLaw_singleton hq0 hq1 (ω' i),
          ← ENNReal.ofReal_mul hq0]; exact congrArg ENNReal.ofReal (by ring)),
      Finset.prod_mul_distrib, Finset.prod_const, Finset.card_univ, Fintype.card_fin,
      ← ENNReal.ofReal_pow hq0]
  have hSc_prod : ∏ x ∈ Finset.univ \ S, geomLaw q {embedSurvivors S e ω' x} =
      ENNReal.ofReal ((1 - q) ^ (n - S.card)) := by
    rw [Finset.prod_eq_pow_card (b := ENNReal.ofReal (1 - q)) (fun j hj ↦ by
        simp [embedSurvivors, (Finset.mem_sdiff.mp hj).2, geomLaw_singleton hq0 hq1 0]),
      Finset.card_sdiff_of_subset (Finset.subset_univ S), Finset.card_univ, Fintype.card_fin,
      ← ENNReal.ofReal_pow (sub_nonneg.mpr hq1.le)]
  rw [show projSurvivors S e ⁻¹' {ω'} ∩ {ω | binomialDecaySurvivors n ω 1 = S} =
        {embedSurvivors S e ω'} by
      ext ω; simp only [Set.mem_inter_iff, Set.mem_preimage, Set.mem_singleton_iff,
        Set.mem_ofPred_eq]
      refine ⟨fun ⟨rfl, hS⟩ ↦ (embedSurvivors_projSurvivors S e hS).symm, fun h ↦ ?_⟩
      subst h; refine ⟨by funext i; simp [projSurvivors, embedSurvivors], ?_⟩
      ext j; simp only [mem_binomialDecaySurvivors, embedSurvivors]
      by_cases hj : j ∈ S <;> simp [hj],
    hsing, hsing, ← Finset.prod_sdiff (Finset.subset_univ S), hSc_prod, hS_prod, ← mul_assoc,
    mul_comm (ENNReal.ofReal ((1 - q) ^ (n - S.card))), ← ENNReal.ofReal_mul (pow_nonneg hq0 _)]
theorem binomialDecayHitProb_rec {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) {l n : ℕ} (hln : l < n) :
    binomialDecayHitProb q l n = ∑ k ∈ Finset.range (n + 1),
        (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k) * binomialDecayHitProb q l k := by
  classical
  let H : Set (Fin n → ℕ) := {ω | ∃ p : ℕ, binomialDecayChain n ω p = l}
  have hH_shift : H = {ω | ∃ p : ℕ, binomialDecayChain n ω (p + 1) = l} := by
    ext ω; simp only [H, Set.mem_ofPred_eq]
    refine ⟨fun ⟨p, hp⟩ ↦ ?_, fun ⟨p, hp⟩ ↦ ⟨p + 1, hp⟩⟩
    rcases p with _ | p; · rw [binomialDecayChain_zero] at hp; omega
    · exact ⟨p, hp⟩
  have hS_meas : ∀ S : Finset (Fin n),
      (binomialDecayLaw q n).real ({ω | binomialDecaySurvivors n ω 1 = S} ∩ H) =
        q ^ S.card * (1 - q) ^ (n - S.card) * binomialDecayHitProb q l S.card := fun S ↦ by
    let e : Fin S.card ≃ S := S.equivFin.symm
    let Hk : Set (Fin S.card → ℕ) := {ω' | ∃ p : ℕ, binomialDecayChain S.card ω' p = l}
    have hpre : {ω | binomialDecaySurvivors n ω 1 = S} ∩ H =
        projSurvivors S e ⁻¹' Hk ∩ {ω | binomialDecaySurvivors n ω 1 = S} := by
      rw [hH_shift]; ext ω; simp only [Set.mem_inter_iff, Set.mem_ofPred_eq, Set.mem_preimage, Hk]
      refine ⟨fun ⟨hS, p, hp⟩ ↦ ⟨⟨p, ?_⟩, hS⟩, fun ⟨⟨p, hp⟩, hS⟩ ↦ ⟨hS, p, ?_⟩⟩
      · rwa [← binomialDecayChain_embedSurvivors S e, embedSurvivors_projSurvivors S e hS]
      · rwa [← embedSurvivors_projSurvivors S e hS, binomialDecayChain_embedSurvivors S e]
    have hmap := congrArg (fun μ : Measure (Fin S.card → ℕ) ↦ μ.real Hk)
      (map_restrict_survivors_one hq0 hq1 S e)
    rw [Measure.real, Measure.map_apply Measurable.of_discrete MeasurableSet.of_discrete,
      Measure.restrict_apply (Measurable.of_discrete MeasurableSet.of_discrete), ← hpre,
      Measure.real, Measure.smul_apply, smul_eq_mul, ENNReal.toReal_mul,
      ENNReal.toReal_ofReal (mul_nonneg (pow_nonneg hq0 _)
        (pow_nonneg (sub_nonneg.mpr hq1.le) _))] at hmap
    simpa [Measure.real, binomialDecayHitProb_def, Hk] using hmap
  rw [binomialDecayHitProb_def]; change (binomialDecayLaw q n).real H = _
  rw [show H = ⋃ S : Finset (Fin n), ({ω | binomialDecaySurvivors n ω 1 = S} ∩ H) by ext ω; simp,
    measureReal_iUnion_fintype
      (f := fun S : Finset (Fin n) ↦ {ω | binomialDecaySurvivors n ω 1 = S} ∩ H)
      (fun _ _ hne ↦ Set.disjoint_left.mpr fun _ h1 h2 ↦ hne (h1.1.symm.trans h2.1))
      (fun _ ↦ MeasurableSet.of_discrete)]
  simp_rw [hS_meas]; rw [← Finset.sum_fiberwise_of_maps_to (g := Finset.card)
    (t := Finset.range (n + 1)) (fun S _ ↦ Finset.mem_range.mpr (Nat.lt_succ_of_le
      (S.card_le_univ.trans_eq (Fintype.card_fin n))))]
  refine Finset.sum_congr rfl fun k _ ↦ ?_
  rw [show (Finset.univ.filter fun S : Finset (Fin n) ↦ S.card = k) =
        (Finset.univ : Finset (Fin n)).powersetCard k by ext S; simp [Finset.mem_powersetCard],
    Finset.sum_congr rfl (g := fun _ ↦ q ^ k * (1 - q) ^ (n - k) * binomialDecayHitProb q l k)
      (fun S hS ↦ by rw [(Finset.mem_powersetCard.mp hS).2]),
    Finset.sum_const, Finset.card_powersetCard, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
  ring
theorem one_sub_pow_mul_binomialDecayHitProb {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {l n : ℕ} (hln : l < n) : (1 - q ^ n) * binomialDecayHitProb q l n =
      ∑ k ∈ Finset.range n, (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k) *
        binomialDecayHitProb q l k := by
  have hrec := binomialDecayHitProb_rec hq0 hq1 hln
  rw [Finset.sum_range_succ, Nat.choose_self, Nat.cast_one, Nat.sub_self, pow_zero] at hrec
  linarith
theorem eq_binomialDecayHitProb_of_rec {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) {l : ℕ} (hl : 1 ≤ l)
    {f : ℕ → ℝ} (hlt : ∀ m < l, f m = 0) (hself : f l = 1)
    (hrec : ∀ m > l, (1 - q ^ m) * f m =
      ∑ k ∈ Finset.range m, (m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k) * f k) (n : ℕ) :
    f n = binomialDecayHitProb q l n := by
  induction n using Nat.strong_induction_on with | _ n ih =>
  rcases lt_trichotomy n l with hnl | rfl | hln
  · rw [hlt n hnl, binomialDecayHitProb_of_lt q hnl]
  · rw [hself, binomialDecayHitProb_self]
  · apply mul_left_cancel₀ (a := 1 - q ^ n) (sub_pos.mpr (pow_lt_one₀ hq0 hq1 (by omega))).ne'
    rw [hrec n hln, one_sub_pow_mul_binomialDecayHitProb hq0 hq1 hln]
    exact Finset.sum_congr rfl fun k hk ↦ by rw [ih k (Finset.mem_range.mp hk)]
theorem eq_binomialDecayHitProb_sub_one_of_rec {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {l : ℕ} (hl : 2 ≤ l) {β : ℕ → ℝ} (hlt : ∀ n, 1 ≤ n → n < l → β n = 0) (hself : β l = 1)
    (hrec : ∀ n, l < n → (1 - q ^ (n - 1)) * β n = ∑ k ∈ Finset.Ico 1 n,
      ((n - 1).choose (k - 1) : ℝ) * q ^ (k - 1) * (1 - q) ^ (n - k) * β k)
    {n : ℕ} (hn : 1 ≤ n) : β n = binomialDecayHitProb q (l - 1) (n - 1) := by
  have hmain := eq_binomialDecayHitProb_of_rec hq0 hq1 (l := l - 1) (by omega)
    (f := fun m ↦ β (m + 1)) (fun m hm ↦ hlt (m + 1) (by omega) (by omega))
    (by rw [show l - 1 + 1 = l by omega, hself])
    (fun m hm ↦ by
      have hstep := hrec (m + 1) (by omega)
      simp only [Nat.add_sub_cancel] at hstep; rw [hstep]
      refine Finset.sum_nbij' (· - 1) (· + 1)
        (fun k hk ↦ Finset.mem_range.mpr (by have := Finset.mem_Ico.mp hk; omega))
        (fun j hj ↦ Finset.mem_Ico.mpr ⟨by omega, by have := Finset.mem_range.mp hj; omega⟩)
        (fun k hk ↦ by have := Finset.mem_Ico.mp hk; omega) (fun _ _ ↦ by omega) fun k hk ↦ ?_
      have := (Finset.mem_Ico.mp hk).1
      rw [show m + 1 - k = m - (k - 1) by omega, show k - 1 + 1 = k by omega]) (n - 1)
  rwa [show n - 1 + 1 = n by omega] at hmain
theorem eq_binomialDecayHitProb_sub_one {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) {β : ℕ → ℕ → ℝ}
    (hone : ∀ n, 1 ≤ n → β 1 n = 1) (hlt : ∀ l n, 1 ≤ n → n < l → β l n = 0)
    (hself : ∀ l, 2 ≤ l → β l l = 1)
    (hrec : ∀ l n, 2 ≤ l → l < n → (1 - q ^ (n - 1)) * β l n = ∑ k ∈ Finset.Ico 1 n,
      ((n - 1).choose (k - 1) : ℝ) * q ^ (k - 1) * (1 - q) ^ (n - k) * β l k)
    {l n : ℕ} (hl : 1 ≤ l) (hn : 1 ≤ n) : β l n = binomialDecayHitProb q (l - 1) (n - 1) := by
  rcases eq_or_lt_of_le hl with rfl | hl2
  · rw [hone n hn, Nat.sub_self, binomialDecayHitProb_zero_left]
  · exact eq_binomialDecayHitProb_sub_one_of_rec
      hq0 hq1 hl2 (hlt l) (hself l hl2) (hrec l · hl2) hn
theorem summable_pow_mul_one_sub_pow {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (m : ℕ) : Summable (fun p : ℕ ↦ (q ^ l) ^ p * (1 - q ^ p) ^ m) :=
  Summable.of_nonneg_of_le
    (fun p ↦ mul_nonneg (pow_nonneg (pow_nonneg hq0 l) p)
      (pow_nonneg (sub_nonneg.mpr (pow_le_one₀ hq0 hq1.le)) m))
    (fun p ↦ mul_le_of_le_one_right (pow_nonneg (pow_nonneg hq0 l) p)
      (pow_le_one₀ (sub_nonneg.mpr (pow_le_one₀ hq0 hq1.le)) (sub_le_self 1 (pow_nonneg hq0 p))))
    (summable_geometric_of_lt_one (pow_nonneg hq0 l) (pow_lt_one₀ hq0 hq1 (by omega)))
theorem geomMaxTieProb_eq {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1) {l : ℕ} (hl : 1 ≤ l) (n : ℕ) :
    geomMaxTieProb q l n =
      (n.choose l : ℝ) * (1 - q) ^ l * ∑' p : ℕ, (q ^ l) ^ p * (1 - q ^ p) ^ (n - l) := by
  classical
  rcases lt_or_ge n l with hnl | hln
  · rw [geomMaxTieProb_of_lt q hnl, Nat.choose_eq_zero_of_lt hnl]; simp
  let E : ℕ → Set (Fin n → ℕ) :=
    fun p ↦ {ω | binomialDecayChain n ω p = l ∧ binomialDecayChain n ω (p + 1) = 0}
  have hdisjE : Pairwise (Function.onFun Disjoint E) := fun p₁ p₂ hne ↦
    Set.disjoint_left.mpr fun ω h1 h2 ↦ hne <| by
      rcases lt_trichotomy p₁ p₂ with hlt | heq | hgt
      · have := antitone_binomialDecayChain n ω (by omega : p₁ + 1 ≤ p₂); rw [h1.2, h2.1] at this
        omega
      · exact heq
      · have := antitone_binomialDecayChain n ω (by omega : p₂ + 1 ≤ p₁); rw [h2.2, h1.1] at this
        omega
  have hp_prob : ∀ p : ℕ, ((binomialDecayLaw q n) (E p)).toReal =
      (n.choose l : ℝ) * (1 - q) ^ l * ((q ^ l) ^ p * (1 - q ^ p) ^ (n - l)) := fun p ↦ by
    change (binomialDecayLaw q n).real (E p) = _
    rw [show E p = ⋃ S ∈ (Finset.univ : Finset (Fin n)).powersetCard l,
          {ω | binomialDecaySurvivors n ω p = S ∧ binomialDecaySurvivors n ω (p + 1) = ∅} by
        ext ω; simp only [E, Set.mem_ofPred_eq, Set.mem_iUnion, Finset.mem_powersetCard,
          Finset.subset_univ, true_and, ← card_binomialDecaySurvivors, Finset.card_eq_zero]
        exact ⟨fun ⟨hlp, h0⟩ ↦ ⟨binomialDecaySurvivors n ω p, hlp, rfl, h0⟩,
          fun ⟨_, hlp, rfl, h0⟩ ↦ ⟨hlp, h0⟩⟩,
      measureReal_biUnion_powersetCard_const _ Finset.univ l
        (fun S ↦ {ω | binomialDecaySurvivors n ω p = S ∧ binomialDecaySurvivors n ω (p + 1) = ∅})
        ((q ^ p) ^ l * (1 - q ^ p) ^ (n - l) * (1 * (1 - q) ^ l))
        (fun _ _ _ _ hne ↦ Set.disjoint_left.mpr fun _ h1 h2 ↦ hne (h1.1.symm.trans h2.1))
        (fun S hS ↦ by simpa [(Finset.mem_powersetCard.mp hS).2] using
          binomialDecayLaw_real_survivors_step_eq hq0 hq1 p (Finset.empty_subset S)),
      Finset.card_univ, Fintype.card_fin, pow_right_comm q p l]; ring
  rw [geomMaxTieProb_def, show ({ω : Fin n → ℕ | ∃ p : ℕ, binomialDecayChain n ω p = l ∧
        binomialDecayChain n ω (p + 1) = 0}) = ⋃ p : ℕ, E p by ext ω; simp [E],
    Measure.real, measure_iUnion hdisjE (fun _ ↦ MeasurableSet.of_discrete),
    ENNReal.tsum_toReal_eq (fun _ ↦ (measure_lt_top _ _).ne)]; simp_rw [hp_prob, tsum_mul_left]
private lemma sum_choose_binomial_step (q : ℝ) {l n : ℕ} (hln : l ≤ n) (p : ℕ) :
    (∑ k ∈ Finset.range (n + 1), (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k) *
        ((k.choose l : ℝ) * (1 - q ^ p) ^ (k - l))) =
      (n.choose l : ℝ) * q ^ l * (1 - q ^ (p + 1)) ^ (n - l) := by
  rw [(Finset.sum_subset (s₁ := Finset.Ico l (n + 1))
      (fun k hk ↦ Finset.mem_range.mpr (Finset.mem_Ico.mp hk).2) fun k hk hnot ↦ by
        have := Finset.mem_range.mp hk; simp only [Finset.mem_Ico, not_and_or, not_le] at hnot
        simp [Nat.choose_eq_zero_of_lt (by omega : k < l)]).symm,
    show (1 - q ^ (p + 1)) ^ (n - l) = (q * (1 - q ^ p) + (1 - q)) ^ (n - l) by
      rw [pow_succ]; ring, add_pow, Finset.mul_sum]
  refine Finset.sum_nbij' (· - l) (· + l)
    (fun k hk ↦ Finset.mem_range.mpr (by have := Finset.mem_Ico.mp hk; omega))
    (fun m hm ↦ Finset.mem_Ico.mpr ⟨by omega, by have := Finset.mem_range.mp hm; omega⟩)
    (fun k hk ↦ by have := Finset.mem_Ico.mp hk; omega) (fun _ _ ↦ by omega) fun k hk ↦ ?_
  have hcmul : (n.choose k : ℝ) * (k.choose l : ℝ) =
      (n.choose l : ℝ) * ((n - l).choose (k - l) : ℝ) := by
    exact_mod_cast Nat.choose_mul (Finset.mem_Ico.mp hk).1
  have hlk := (Finset.mem_Ico.mp hk).1; set m := k - l
  rw [show n - k = n - l - m by omega, mul_pow,
    show q ^ k = q ^ (l + m) from congrArg (q ^ ·) (by omega), pow_add]
  linear_combination q ^ l * q ^ m * (1 - q) ^ (n - l - m) * (1 - q ^ p) ^ m * hcmul
theorem binomialDecayHitProb_eq_tsum {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (n : ℕ) :
    binomialDecayHitProb q l n =
      (1 - q ^ l) * (n.choose l : ℝ) * ∑' p : ℕ, (q ^ l) ^ p * (1 - q ^ p) ^ (n - l) := by
  symm; refine eq_binomialDecayHitProb_of_rec hq0 hq1 hl (f := fun m ↦ (1 - q ^ l) *
    (m.choose l : ℝ) * ∑' p : ℕ, (q ^ l) ^ p * (1 - q ^ p) ^ (m - l))
    (fun m hm ↦ by simp [Nat.choose_eq_zero_of_lt hm]) ?_ (fun m hm ↦ ?_) n
  · have hql1 : q ^ l < 1 := pow_lt_one₀ hq0 hq1 (by omega)
    simp only [Nat.choose_self, Nat.cast_one, mul_one, Nat.sub_self, pow_zero]
    rw [tsum_geometric_of_lt_one (pow_nonneg hq0 l) hql1, mul_inv_cancel₀ (sub_pos.mpr hql1).ne']
  · suffices hfull : (1 - q ^ l) * (m.choose l : ℝ) *
          (∑' p : ℕ, (q ^ l) ^ p * (1 - q ^ p) ^ (m - l)) =
        ∑ k ∈ Finset.range (m + 1), (m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k) *
          ((1 - q ^ l) * (k.choose l : ℝ) * ∑' p : ℕ, (q ^ l) ^ p * (1 - q ^ p) ^ (k - l)) by
      rw [Finset.sum_range_succ, Nat.choose_self, Nat.cast_one, Nat.sub_self, pow_zero] at hfull
      linarith
    rw [Finset.sum_congr rfl (g := fun k ↦ ∑' p : ℕ, (1 - q ^ l) * (q ^ l) ^ p *
          ((m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k) * ((k.choose l : ℝ) *
            (1 - q ^ p) ^ (k - l)))) (fun k _ ↦ by
        rw [← mul_assoc ((m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k)), ← tsum_mul_left]
        congr 1; funext p; ring),
      ← Summable.tsum_finsetSum (fun k _ ↦
        ((summable_pow_mul_one_sub_pow hq0 hq1 hl (k - l)).mul_left
          ((1 - q ^ l) * ((m.choose k : ℝ) * q ^ k * (1 - q) ^ (m - k) *
            (k.choose l : ℝ)))).congr (fun p ↦ by ring))]
    simp_rw [← Finset.mul_sum, sum_choose_binomial_step q hm.le]
    rw [show (∑' p : ℕ, (1 - q ^ l) * (q ^ l) ^ p *
          ((m.choose l : ℝ) * q ^ l * (1 - q ^ (p + 1)) ^ (m - l))) =
        (1 - q ^ l) * (m.choose l : ℝ) * ∑' p : ℕ, (q ^ l) ^ (p + 1) *
          (1 - q ^ (p + 1)) ^ (m - l) by
      rw [← tsum_mul_left]; congr 1; funext p; rw [pow_succ]; ring]
    congr 1; rw [(summable_pow_mul_one_sub_pow hq0 hq1 hl (m - l)).tsum_eq_zero_add]
    simp [zero_pow (by omega : m - l ≠ 0)]
theorem geomMaxTieProb_eq_mul_hitProb {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (n : ℕ) :
    geomMaxTieProb q l n = ((1 - q) ^ l / (1 - q ^ l)) * binomialDecayHitProb q l n := by
  have hne : 1 - q ^ l ≠ 0 := (sub_pos.mpr (pow_lt_one₀ hq0 hq1 (by omega))).ne'
  rw [geomMaxTieProb_eq hq0 hq1 hl n, binomialDecayHitProb_eq_tsum hq0 hq1 hl n]; field_simp [hne]

private lemma sum_binomial_tail_le_markov {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {a n : ℕ} (ha : 1 ≤ a) :
    ∑ k ∈ Finset.Ico a (n + 1), (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k) ≤
      (n : ℝ) * q / (a : ℝ) := by
  have hmean : ∑ k ∈ Finset.range (n + 1),
      (k : ℝ) * ((n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k)) = (n : ℝ) * q := by
    rcases n with _ | n; · simp
    · rw [Finset.sum_range_succ']; simp only [Nat.cast_zero, zero_mul, add_zero]
      rw [Finset.sum_congr rfl (g := fun j ↦
            ((n + 1 : ℕ) : ℝ) * q * (q ^ j * (1 - q) ^ (n - j) * (n.choose j : ℝ))) (fun j _ ↦ by
          have hc : (((n + 1).choose (j + 1) : ℝ) * ((j + 1 : ℕ) : ℝ)) =
              ((n + 1 : ℕ) : ℝ) * (n.choose j : ℝ) := by
            exact_mod_cast (Nat.add_one_mul_choose_eq n j).symm
          rw [Nat.add_sub_add_right, pow_succ]
          linear_combination q * q ^ j * (1 - q) ^ (n - j) * hc),
        ← Finset.mul_sum, ← add_pow, show q + (1 - q) = 1 by ring, one_pow, mul_one]
  have h1q : 0 ≤ 1 - q := sub_nonneg.mpr hq1.le
  rw [le_div_iff₀ (Nat.cast_pos.mpr (by omega : 0 < a)), Finset.sum_mul, ← hmean]
  refine (Finset.sum_le_sum fun k hk ↦ ?_).trans (Finset.sum_le_sum_of_subset_of_nonneg
    (fun k hk ↦ Finset.mem_range.mpr (Finset.mem_Ico.mp hk).2) fun _ _ _ ↦ by positivity)
  have hka : (a : ℝ) ≤ k := Nat.cast_le.mpr (Finset.mem_Ico.mp hk).1
  have hnn : 0 ≤ (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k) := by positivity
  nlinarith
theorem sum_binomialDecayHitProb_Icc_le {q : ℝ} (hq0 : 0 ≤ q) (hq1 : q < 1)
    {a b : ℕ} (ha : 1 ≤ a) (hbq : (b : ℝ) * q < (a : ℝ)) (n : ℕ) :
    ∑ l ∈ Finset.Icc a b, binomialDecayHitProb q l n ≤ (1 - (b : ℝ) * q / (a : ℝ))⁻¹ := by
  let r : ℝ := (b : ℝ) * q / (a : ℝ); let C : ℝ := (1 - r)⁻¹
  change ∑ l ∈ Finset.Icc a b, binomialDecayHitProb q l n ≤ C
  have h1mr : 0 < 1 - r := sub_pos.mpr ((div_lt_one (Nat.cast_pos.mpr (by omega))).mpr hbq)
  have hCpos : 0 < C := inv_pos.mpr h1mr; have hCr : (1 - r) * C = 1 := mul_inv_cancel₀ h1mr.ne'
  induction n using Nat.strong_induction_on with | _ n ih =>
  by_cases hna : n < a
  · rw [Finset.sum_eq_zero fun l hl ↦
      binomialDecayHitProb_of_lt q (lt_of_lt_of_le hna (Finset.mem_Icc.mp hl).1)]; exact hCpos.le
  push Not at hna; have h1qn : 0 < 1 - q ^ n := sub_pos.mpr (pow_lt_one₀ hq0 hq1 (by omega))
  let P : ℕ → ℝ := fun k ↦ (n.choose k : ℝ) * q ^ k * (1 - q) ^ (n - k)
  have hPnn : ∀ k, 0 ≤ P k := fun k ↦ by
    have : 0 ≤ 1 - q := sub_nonneg.mpr hq1.le; dsimp only [P]; positivity
  by_cases hbn : b < n
  · have hPsum : ∑ k ∈ Finset.range n, P k = 1 - q ^ n := by
      have h1 : ∑ k ∈ Finset.range (n + 1), P k = 1 := by
        rw [show (1 : ℝ) = (q + (1 - q)) ^ n by rw [add_sub_cancel, one_pow], add_pow]
        exact Finset.sum_congr rfl fun _ _ ↦ by dsimp only [P]; ring
      rw [Finset.sum_range_succ, show P n = q ^ n by simp [P]] at h1; linarith
    refine le_of_mul_le_mul_left ?_ h1qn
    rw [Finset.mul_sum, Finset.sum_congr rfl (fun l hl ↦ one_sub_pow_mul_binomialDecayHitProb
        hq0 hq1 (lt_of_le_of_lt (Finset.mem_Icc.mp hl).2 hbn)),
      Finset.sum_comm, ← hPsum, Finset.sum_mul]
    exact Finset.sum_le_sum fun k hk ↦ by
      rw [← Finset.mul_sum]
      exact mul_le_mul_of_nonneg_left (ih k (Finset.mem_range.mp hk)) (hPnn k)
  · push Not at hbn
    have hsplit : ∑ l ∈ Finset.Icc a b, binomialDecayHitProb q l n =
        1 + ∑ l ∈ Finset.Ico a n, binomialDecayHitProb q l n := by
      rw [(Finset.sum_subset (s₁ := Finset.Icc a n) (fun l hl ↦ Finset.mem_Icc.mpr
          ⟨(Finset.mem_Icc.mp hl).1, (Finset.mem_Icc.mp hl).2.trans hbn⟩) fun l hl hnot ↦ by
          have := (Finset.mem_Icc.mp hl).1; simp only [Finset.mem_Icc, not_and_or, not_le] at hnot
          exact binomialDecayHitProb_of_lt q (by omega)).symm,
        ← Finset.Ico_insert_right hna, Finset.sum_insert Finset.right_notMem_Ico,
        binomialDecayHitProb_self]
    have hT_rec : (1 - q ^ n) * (∑ l ∈ Finset.Ico a n, binomialDecayHitProb q l n) ≤
        (∑ k ∈ Finset.Ico a n, P k) * C := by
      rw [Finset.mul_sum, Finset.sum_congr rfl (fun l hl ↦
          one_sub_pow_mul_binomialDecayHitProb hq0 hq1 (Finset.mem_Ico.mp hl).2),
        Finset.sum_comm, (Finset.sum_subset (s₁ := Finset.Ico a n)
          (fun k hk ↦ Finset.mem_range.mpr (Finset.mem_Ico.mp hk).2)
          fun k hk hnot ↦ Finset.sum_eq_zero fun l hl ↦ by
            have := Finset.mem_range.mp hk; simp only [Finset.mem_Ico, not_and_or, not_le] at hnot
            rw [binomialDecayHitProb_of_lt q
              (lt_of_lt_of_le (by omega : k < a) (Finset.mem_Ico.mp hl).1), mul_zero]).symm,
        Finset.sum_mul]
      refine Finset.sum_le_sum fun k hk ↦ by
        rw [← Finset.mul_sum]
        exact mul_le_mul_of_nonneg_left ((Finset.sum_le_sum_of_subset_of_nonneg
          (fun l hl ↦ Finset.mem_Icc.mpr ⟨(Finset.mem_Ico.mp hl).1,
            (Finset.mem_Ico.mp hl).2.le.trans hbn⟩)
          (fun _ _ _ ↦ binomialDecayHitProb_nonneg q _ k)).trans
          (ih k (Finset.mem_Ico.mp hk).2)) (hPnn k)
    have hmarkov : q ^ n + ∑ k ∈ Finset.Ico a n, P k ≤ r := by
      rw [show q ^ n + ∑ k ∈ Finset.Ico a n, P k = ∑ k ∈ Finset.Ico a (n + 1), P k by
        rw [show Finset.Ico a (n + 1) = insert n (Finset.Ico a n) by
            ext k; simp only [Finset.mem_Ico, Finset.mem_insert]; omega,
          Finset.sum_insert Finset.right_notMem_Ico, show P n = q ^ n by simp [P]]]
      exact (sum_binomial_tail_le_markov hq0 hq1 ha).trans (by dsimp only [r]; gcongr)
    have hqn0 : 0 ≤ q ^ n := pow_nonneg hq0 n
    refine le_of_mul_le_mul_left ?_ h1qn; rw [hsplit, mul_add, mul_one]; nlinarith
/-! ### 3. Smooth Log-Periodic Limit Profile and Gamma–Fourier Series -/
/-- Smooth `1`-periodic limit `((1 - q^l)/l!) ∑' j : ℤ, (q⁻¹)^{l(x-j)} exp(-(q⁻¹)^{x-j})`. -/
noncomputable def binomialDecayLimitFun (q : ℝ) (l : ℕ) (x : ℝ) : ℝ :=
  ((1 - q ^ l) / (l.factorial : ℝ)) *
    ∑' j : ℤ, (q⁻¹) ^ ((l : ℝ) * (x - (j : ℝ))) * Real.exp (-(q⁻¹) ^ (x - (j : ℝ)))
theorem binomialDecayLimitFun_def (q : ℝ) (l : ℕ) (x : ℝ) : binomialDecayLimitFun q l x =
    ((1 - q ^ l) / (l.factorial : ℝ)) *
      ∑' j : ℤ, (q⁻¹) ^ ((l : ℝ) * (x - (j : ℝ))) * Real.exp (-(q⁻¹) ^ (x - (j : ℝ))) := by rfl
private noncomputable def limitKernel (c : ℝ) (m : ℕ) (u : ℝ) : ℝ :=
  Real.exp ((m : ℝ) * c * u) * Real.exp (-Real.exp (c * u))
private lemma limitKernel_eq {q : ℝ} (hq0 : 0 < q) (m : ℕ) (u : ℝ) :
    (q⁻¹) ^ ((m : ℝ) * u) * Real.exp (-(q⁻¹) ^ u) = limitKernel (-Real.log q) m u := by
  rw [limitKernel, Real.rpow_def_of_pos (inv_pos.mpr hq0), Real.rpow_def_of_pos (inv_pos.mpr hq0),
    Real.log_inv]; congr 2; ring
private noncomputable def limitDominator (c A B : ℝ) (m : ℕ) (j : ℤ) : ℝ :=
  if 0 ≤ j then Real.exp ((m : ℝ) * c * B) * (Real.exp (-(m : ℝ) * c)) ^ j.toNat
  else ((m + 1).factorial : ℝ) * Real.exp (-c * A) * (Real.exp (-c)) ^ (-j).toNat
private lemma limitDominator_nonneg (c A B : ℝ) (m : ℕ) (j : ℤ) :
    0 ≤ limitDominator c A B m j := by dsimp only [limitDominator]; split_ifs <;> positivity
private lemma limitKernel_nonneg (c : ℝ) (m : ℕ) (u : ℝ) : 0 ≤ limitKernel c m u := by
  dsimp only [limitKernel]; positivity
private lemma limitKernel_le_dominator {c A B : ℝ} (hc : 0 < c) {m : ℕ} {x : ℝ}
    (hx : x ∈ Set.Icc A B) (j : ℤ) :
    limitKernel c m (x - (j : ℝ)) ≤ limitDominator c A B m j := by
  rcases hx with ⟨hAx, hxB⟩; dsimp only [limitDominator]; split_ifs with hj
  · have hj_eq : (j : ℝ) = (j.toNat : ℝ) := by exact_mod_cast (Int.toNat_of_nonneg hj).symm
    refine (mul_le_of_le_one_right (Real.exp_pos _).le
      (Real.exp_le_one_iff.mpr (neg_nonpos.mpr (Real.exp_pos _).le))).trans ?_
    rw [← Real.exp_nat_mul, ← Real.exp_add, hj_eq]
    have hmc : 0 ≤ (m : ℝ) * c := by positivity
    exact Real.exp_le_exp.mpr (by nlinarith)
  · push Not at hj
    have hj_eq : -(j : ℝ) = ((-j).toNat : ℝ) := by
      simpa using (show ((-j : ℤ) : ℝ) = ((-j).toNat : ℝ) by
        exact_mod_cast (Int.toNat_of_nonneg (by omega)).symm)
    set t := Real.exp (c * (x - (j : ℝ))); have ht : 0 < t := Real.exp_pos _
    have hpow : t ^ m * Real.exp (-t) ≤ ((m + 1).factorial : ℝ) * t⁻¹ := by
      have h3 := mul_le_mul_of_nonneg_right
        ((div_le_iff₀ (Nat.cast_pos.mpr (Nat.factorial_pos _))).mp
          (Real.pow_div_factorial_le_exp (x := t) ht.le (m + 1)))
        (by positivity : 0 ≤ Real.exp (-t) * t⁻¹)
      rw [show t ^ (m + 1) * (Real.exp (-t) * t⁻¹) = t ^ m * Real.exp (-t) by
            rw [pow_succ]; field_simp [ht.ne'],
          show Real.exp t * ((m + 1).factorial : ℝ) * (Real.exp (-t) * t⁻¹) =
            (Real.exp t * Real.exp (-t)) * (((m + 1).factorial : ℝ) * t⁻¹) by ring,
          ← Real.exp_add, add_neg_cancel, Real.exp_zero, one_mul] at h3
      exact h3
    have htinv : t⁻¹ ≤ Real.exp (-c * A) * (Real.exp (-c)) ^ (-j).toNat := by
      dsimp only [t]; rw [← Real.exp_neg, ← Real.exp_nat_mul, ← Real.exp_add]
      refine Real.exp_le_exp.mpr ?_
      rw [show -(c * (x - (j : ℝ))) = -c * x + (-j).toNat * (-c) by rw [← hj_eq]; ring]; nlinarith
    rw [limitKernel, show Real.exp ((m : ℝ) * c * (x - (j : ℝ))) = t ^ m by
      dsimp only [t]; rw [← Real.exp_nat_mul]; congr 1; ring]
    exact hpow.trans ((mul_le_mul_of_nonneg_left htinv (by positivity)).trans_eq (by ring))
private lemma summable_limitDominator {c : ℝ} (hc : 0 < c) (A B : ℝ) {m : ℕ} (hm : 1 ≤ m) :
    Summable (limitDominator c A B m) := by
  have hmpos : (0 : ℝ) < m := Nat.cast_pos.mpr (by omega)
  rw [summable_int_iff_summable_nat_and_neg]
  refine ⟨((summable_geometric_of_lt_one (r := Real.exp (-(m : ℝ) * c)) (Real.exp_pos _).le
      (Real.exp_lt_one_iff.mpr (by nlinarith))).mul_left
      (Real.exp ((m : ℝ) * c * B))).congr fun k ↦ by simp [limitDominator], ?_⟩
  rw [← summable_nat_add_iff 1]
  refine (((summable_geometric_of_lt_one (r := Real.exp (-c)) (Real.exp_pos _).le
      (Real.exp_lt_one_iff.mpr (by linarith))).comp_injective (add_left_injective 1)).mul_left
      (((m + 1).factorial : ℝ) * Real.exp (-c * A))).congr fun k ↦ ?_
  dsimp only [Function.comp_apply, limitDominator]
  rw [ite_eq_right_iff.mpr (fun h ↦ by omega), show (-(-(k + 1 : ℕ) : ℤ)).toNat = k + 1 by omega,
    pow_succ', mul_assoc]
theorem summable_binomialDecayLimitTerm {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (x : ℝ) : Summable (fun j : ℤ ↦
      (q⁻¹) ^ ((l : ℝ) * (x - (j : ℝ))) * Real.exp (-(q⁻¹) ^ (x - (j : ℝ)))) := by
  have hc : 0 < -Real.log q := neg_pos.mpr (Real.log_neg hq0 hq1); simp_rw [limitKernel_eq hq0 l]
  exact Summable.of_nonneg_of_le (fun j ↦ limitKernel_nonneg _ l _)
    (fun j ↦ limitKernel_le_dominator hc ⟨le_refl x, le_refl x⟩ j)
    (summable_limitDominator hc x x hl)
theorem periodic_binomialDecayLimitFun (q : ℝ) (l : ℕ) :
    Function.Periodic (binomialDecayLimitFun q l) (1 : ℝ) := fun x ↦ by
  simp only [binomialDecayLimitFun_def]; congr 1; rw [← (Equiv.addRight (1 : ℤ)).tsum_eq]
  refine tsum_congr fun j ↦ ?_
  have hsub : x + 1 - ((j + 1 : ℤ) : ℝ) = x - (j : ℝ) := by push_cast; ring
  change (q⁻¹) ^ ((l : ℝ) * (x + 1 - ((j + 1 : ℤ) : ℝ))) *
      Real.exp (-(q⁻¹) ^ (x + 1 - ((j + 1 : ℤ) : ℝ))) = _; rw [hsub]
@[simp] theorem binomialDecayLimitFun_add_one (q : ℝ) (l : ℕ) (x : ℝ) :
    binomialDecayLimitFun q l (x + 1) = binomialDecayLimitFun q l x :=
  periodic_binomialDecayLimitFun q l x
theorem binomialDecayLimitFun_add_int (q : ℝ) (l : ℕ) (x : ℝ) (k : ℤ) :
    binomialDecayLimitFun q l (x + (k : ℝ)) = binomialDecayLimitFun q l x := by
  simpa using (periodic_binomialDecayLimitFun q l).int_mul k x
private lemma hasDerivAt_limitKernel (c : ℝ) (m : ℕ) (x : ℝ) (j : ℤ) :
    HasDerivAt (fun y : ℝ ↦ limitKernel c m (y - (j : ℝ)))
      ((m : ℝ) * c * limitKernel c m (x - (j : ℝ)) -
        c * limitKernel c (m + 1) (x - (j : ℝ))) x := by
  have hsub : HasDerivAt (fun y : ℝ ↦ y - (j : ℝ)) 1 x := (hasDerivAt_id' x).sub_const (j : ℝ)
  have h1 := ((hsub.const_mul ((m : ℝ) * c)).exp).congr_deriv
    (show Real.exp _ * ((m : ℝ) * c * 1) = (m : ℝ) * c * Real.exp ((m : ℝ) * c * (x - (j : ℝ)))
      by ring)
  have h1n : HasDerivAt (fun y : ℝ ↦ -Real.exp (c * (y - (j : ℝ))))
      (-(Real.exp (c * (x - (j : ℝ))) * (c * 1))) x := (hsub.const_mul c).exp.neg
  have h2 := h1n.exp.congr_deriv (show Real.exp _ * -(Real.exp _ * (c * 1)) =
    -(c * Real.exp (c * (x - (j : ℝ)))) * Real.exp (-Real.exp (c * (x - (j : ℝ)))) by ring)
  refine (h1.mul h2).congr_deriv ?_
  have hexp : Real.exp ((m : ℝ) * c * (x - (j : ℝ))) * Real.exp (c * (x - (j : ℝ))) =
      Real.exp (((m + 1 : ℕ) : ℝ) * c * (x - (j : ℝ))) := by
    rw [← Real.exp_add]; congr 1; push_cast; ring
  dsimp only [limitKernel]
  linear_combination -c * Real.exp (-Real.exp (c * (x - (j : ℝ)))) * hexp
private lemma hasDerivAt_tsum_limitKernel {c : ℝ} (hc : 0 < c) {m : ℕ} (hm : 1 ≤ m) (x : ℝ) :
    HasDerivAt (fun y : ℝ ↦ ∑' j : ℤ, limitKernel c m (y - (j : ℝ)))
      ((m : ℝ) * c * (∑' j : ℤ, limitKernel c m (x - (j : ℝ))) -
        c * (∑' j : ℤ, limitKernel c (m + 1) (x - (j : ℝ)))) x := by
  have hsm : ∀ {k : ℕ}, 1 ≤ k → Summable (fun j : ℤ ↦ limitKernel c k (x - (j : ℝ))) :=
    fun hk ↦ Summable.of_nonneg_of_le (fun _ ↦ limitKernel_nonneg _ _ _)
      (fun j ↦ limitKernel_le_dominator hc ⟨by linarith, by linarith⟩ j)
      (summable_limitDominator hc (x - 1) (x + 1) hk)
  let u : ℤ → ℝ := fun j ↦ (m : ℝ) * c * limitDominator c (x - 1) (x + 1) m j +
    c * limitDominator c (x - 1) (x + 1) (m + 1) j
  have hu : Summable u := ((summable_limitDominator hc (x - 1) (x + 1) hm).mul_left _).add
    ((summable_limitDominator hc (x - 1) (x + 1) (by omega)).mul_left c)
  refine (hasDerivAt_tsum_of_isPreconnected hu isOpen_Ioo isPreconnected_Ioo
    (fun j y _ ↦ hasDerivAt_limitKernel c m y j)
    (fun j y hy ↦ by
      have hyc := Set.Ioo_subset_Icc_self hy
      have hb1 := limitKernel_le_dominator hc (m := m) hyc j
      have hb2 := limitKernel_le_dominator hc (m := m + 1) hyc j
      have hnn1 := limitKernel_nonneg c m (y - j)
      have hnn2 := limitKernel_nonneg c (m + 1) (y - j)
      have hmc : 0 ≤ (m : ℝ) * c := by positivity
      rw [Real.norm_eq_abs]; dsimp only [u]; exact abs_le.mpr ⟨by nlinarith, by nlinarith⟩)
    (show x ∈ Set.Ioo (x - 1) (x + 1) by constructor <;> linarith) (hsm hm)
    (show x ∈ Set.Ioo (x - 1) (x + 1) by constructor <;> linarith)).congr_deriv ?_
  rw [Summable.tsum_sub ((hsm hm).mul_left _) ((hsm (by omega)).mul_left c),
    tsum_mul_left, tsum_mul_left]
open scoped ContDiff in
private lemma contDiff_nat_tsum_limitKernel {c : ℝ} (hc : 0 < c) (k : ℕ) :
    ∀ {m : ℕ}, 1 ≤ m →
      ContDiff ℝ (k : ℕ∞ω) (fun x : ℝ ↦ ∑' j : ℤ, limitKernel c m (x - (j : ℝ))) := by
  induction k with
  | zero => intro m hm; exact contDiff_zero.mpr (Differentiable.continuous fun x ↦
      (hasDerivAt_tsum_limitKernel hc hm x).differentiableAt)
  | succ k ih =>
    intro m hm; rw [show ((k + 1 : ℕ) : ℕ∞ω) = (k : ℕ∞ω) + 1 from rfl, contDiff_succ_iff_deriv]
    refine ⟨fun x ↦ (hasDerivAt_tsum_limitKernel hc hm x).differentiableAt,
      fun hω : (k : ℕ∞ω) = (⊤ : ℕ∞ω) ↦ absurd hω (by simp), ?_⟩
    rw [show deriv (fun x : ℝ ↦ ∑' j : ℤ, limitKernel c m (x - (j : ℝ))) = fun x : ℝ ↦
        (m : ℝ) * c * (∑' j : ℤ, limitKernel c m (x - (j : ℝ))) -
          c * (∑' j : ℤ, limitKernel c (m + 1) (x - (j : ℝ))) from
      funext fun x ↦ (hasDerivAt_tsum_limitKernel hc hm x).deriv]
    exact ((ih hm).const_smul ((m : ℝ) * c)).sub ((ih (by omega)).const_smul c)
theorem contDiff_binomialDecayLimitFun {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1) {l : ℕ} (hl : 1 ≤ l) :
    ContDiff ℝ (⊤ : ℕ∞) (binomialDecayLimitFun q l) := by
  have hc : 0 < -Real.log q := neg_pos.mpr (Real.log_neg hq0 hq1)
  rw [show binomialDecayLimitFun q l = fun x : ℝ ↦
      ((1 - q ^ l) / (l.factorial : ℝ)) * ∑' j : ℤ, limitKernel (-Real.log q) l (x - (j : ℝ)) by
    funext x; simp only [binomialDecayLimitFun_def, limitKernel_eq hq0 l]]
  exact contDiff_const.mul (contDiff_infty.mpr fun k ↦ contDiff_nat_tsum_limitKernel hc k hl)
theorem continuous_binomialDecayLimitFun {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) : Continuous (binomialDecayLimitFun q l) :=
  (contDiff_binomialDecayLimitFun hq0 hq1 hl).continuous
private lemma abs_exp_sub_exp_le_of_nonpos {a b : ℝ} (ha : a ≤ 0) (hb : b ≤ 0) :
    |Real.exp a - Real.exp b| ≤ |a - b| := by
  wlog hab : a ≤ b generalizing a b
  · rw [abs_sub_comm (Real.exp a), abs_sub_comm a]; exact this hb ha (le_of_not_ge hab)
  rw [abs_of_nonpos (sub_nonpos.mpr (Real.exp_le_exp.mpr hab)),
    abs_of_nonpos (sub_nonpos.mpr hab), neg_sub, neg_sub,
    show Real.exp b - Real.exp a = Real.exp b * (1 - Real.exp (a - b)) by
      rw [mul_sub, mul_one, ← Real.exp_add, show b + (a - b) = a by ring]]
  have h1 : 1 - Real.exp (a - b) ≤ b - a := by
    have := Real.one_sub_le_exp_neg (b - a); rw [neg_sub] at this; linarith
  exact (mul_le_mul (Real.exp_le_one_iff.mpr hb) h1
    (sub_nonneg.mpr (Real.exp_le_one_iff.mpr (by linarith))) zero_le_one).trans_eq (one_mul _)
set_option maxHeartbeats 1000000 in
private lemma tendstoUniformlyOn_tsum_of_dominated {ι α : Type*} {f : ℕ → α → ι → ℝ}
    {g : α → ι → ℝ} {M : ι → ℝ} {S : Set α} (hM : Summable M)
    (hdom_f : ∀ᶠ m in atTop, ∀ x ∈ S, ∀ i, |f m x i| ≤ M i)
    (hdom_g : ∀ x ∈ S, ∀ i, |g x i| ≤ M i)
    (hpt : ∀ i, TendstoUniformlyOn (fun m x ↦ f m x i) (fun x ↦ g x i) atTop S) :
    TendstoUniformlyOn (fun m x ↦ ∑' i, f m x i) (fun x ↦ ∑' i, g x i) atTop S := by
  classical
  rcases S.eq_empty_or_nonempty with rfl | ⟨_, _⟩; · exact tendstoUniformlyOn_empty
  rw [Metric.tendstoUniformlyOn_iff]; intro ε hε
  obtain ⟨F, hF⟩ :=
    ((tendsto_order.1 (tendsto_tsum_compl_atTop_zero M)).2 (ε / 4) (by positivity)).exists
  have hfin : ∀ᶠ m in atTop, ∀ x ∈ S, |∑ i ∈ F, f m x i - ∑ i ∈ F, g x i| < ε / 2 := by
    by_cases hFe : F.Nonempty
    · have hcpos : (0 : ℝ) < F.card := Nat.cast_pos.mpr hFe.card_pos
      have hall : ∀ᶠ m in atTop, ∀ i ∈ F, ∀ x ∈ S, |f m x i - g x i| < (ε / 2) / F.card :=
        (Filter.eventually_all_finset F).mpr fun i _ ↦ by
          filter_upwards [Metric.tendstoUniformlyOn_iff.mp (hpt i) ((ε / 2) / F.card)
            (by positivity)] with m hm x hx
          simpa [Real.dist_eq, abs_sub_comm] using hm x hx
      filter_upwards [hall] with m hm x hx; rw [← Finset.sum_sub_distrib]
      exact (Finset.abs_sum_le_sum_abs _ _).trans_lt <| (Finset.sum_lt_sum_of_nonempty hFe
        fun i hi ↦ hm i hi x hx).trans_eq (by rw [Finset.sum_const, nsmul_eq_mul,
          mul_div_cancel₀ _ hcpos.ne'])
    · rw [Finset.not_nonempty_iff_eq_empty.mp hFe]
      exact Filter.Eventually.of_forall fun _ _ _ ↦ by simp [half_pos hε]
  filter_upwards [hdom_f, hfin] with m hmf hmF x hx
  have hsf : Summable (fun i ↦ |f m x i|) := .of_nonneg_of_le (fun _ ↦ abs_nonneg _) (hmf x hx) hM
  have hsg : Summable (fun i ↦ |g x i|) :=
    .of_nonneg_of_le (fun _ ↦ abs_nonneg _) (hdom_g x hx) hM
  have htf : |∑' i : {i // i ∉ F}, f m x i| ≤ ∑' i : {i // i ∉ F}, M i :=
    (Real.norm_eq_abs _ ▸ norm_tsum_le_tsum_norm (hsf.subtype _)).trans
      ((hsf.subtype _).tsum_le_tsum (fun i ↦ hmf x hx i) (hM.subtype _))
  have htg : |∑' i : {i // i ∉ F}, g x i| ≤ ∑' i : {i // i ∉ F}, M i :=
    (Real.norm_eq_abs _ ▸ norm_tsum_le_tsum_norm (hsg.subtype _)).trans
      ((hsg.subtype _).tsum_le_tsum (fun i ↦ hdom_g x hx i) (hM.subtype _))
  rw [Real.dist_eq, ← hsf.of_abs.sum_add_tsum_subtype_compl F,
    ← hsg.of_abs.sum_add_tsum_subtype_compl F,
    show (∑ i ∈ F, g x i + ∑' i : {i // i ∉ F}, g x i) -
        (∑ i ∈ F, f m x i + ∑' i : {i // i ∉ F}, f m x i) =
      (∑ i ∈ F, g x i - ∑ i ∈ F, f m x i) +
        (∑' i : {i // i ∉ F}, g x i - ∑' i : {i // i ∉ F}, f m x i) by ring]
  have h1 := abs_add_le (∑ i ∈ F, g x i - ∑ i ∈ F, f m x i)
    (∑' i : {i // i ∉ F}, g x i - ∑' i : {i // i ∉ F}, f m x i)
  have h2 := abs_sub (∑' i : {i // i ∉ F}, g x i) (∑' i : {i // i ∉ F}, f m x i)
  rw [abs_sub_comm (∑ i ∈ F, g x i)] at h1; linarith [hmF x hx]
private lemma choose_mul_factorial_le_pow (n l : ℕ) :
    (n.choose l : ℝ) * (l.factorial : ℝ) ≤ (n : ℝ) ^ l := by
  exact_mod_cast (show n.choose l * l.factorial ≤ n ^ l by
    rw [mul_comm, ← Nat.descFactorial_eq_factorial_mul_choose]
    exact Nat.descFactorial_le_pow n l)
private lemma pow_sub_le_mul_factorial_choose {n l : ℕ} (hln : l ≤ n) :
    ((n - l : ℕ) : ℝ) ^ l ≤ (n.choose l : ℝ) * (l.factorial : ℝ) := by
  exact_mod_cast (show (n - l) ^ l ≤ n.choose l * l.factorial by
    rw [mul_comm, ← Nat.descFactorial_eq_factorial_mul_choose]
    exact (Nat.pow_le_pow_left (by omega) l).trans (Nat.pow_sub_le_descFactorial n l))
private lemma log_one_sub_ge_neg_sub_sq {t : ℝ} (ht0 : 0 ≤ t) (ht : t ≤ 1 / 2) :
    -t - t ^ 2 ≤ Real.log (1 - t) := by
  refine Real.exp_le_exp.mp ?_
  rw [Real.exp_log (by linarith), show -t - t ^ 2 = -(t + t ^ 2) by ring, Real.exp_neg]
  have hq := Real.quadratic_le_exp_of_nonneg (x := t + t ^ 2) (by positivity)
  exact (inv_le_iff_one_le_mul₀ (Real.exp_pos _)).mpr (by nlinarith [sq_nonneg t])
private lemma abs_neg_mul_sub_log_le {N n_r l_r t L : ℝ} (ht0 : 0 ≤ t) (hnN : n_r ≤ N)
    (hNlt : N < n_r + 1) (hln : l_r ≤ n_r) (hl0 : 0 ≤ l_r) (hL1 : L ≤ -t)
    (hL2 : -t - t ^ 2 ≤ L) : |-(N * t) - (n_r - l_r) * L| ≤ (l_r + 1 + N * t) * t := by
  have hnn : 0 ≤ n_r - l_r := sub_nonneg.mpr hln
  have h1 := mul_le_mul_of_nonneg_left hL1 hnn; have h2 := mul_le_mul_of_nonneg_left hL2 hnn
  exact abs_le.mpr ⟨by nlinarith, by nlinarith⟩
private noncomputable def approxTerm (q : ℝ) (l m : ℕ) (x : ℝ) (j : ℤ) : ℝ :=
  if 0 ≤ (m : ℤ) + j then
    let p : ℕ := ((m : ℤ) + j).toNat; let n : ℕ := ⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊
    (n.choose l : ℝ) * (q ^ l) ^ p * (1 - q ^ p) ^ (n - l)
  else 0
private lemma tsum_approxTerm_eq {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1) {l : ℕ} (hl : 1 ≤ l)
    (m : ℕ) (x : ℝ) : ((1 - q ^ l) : ℝ) * (∑' j : ℤ, approxTerm q l m x j) =
      binomialDecayHitProb q l ⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊ := by
  set n : ℕ := ⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊
  rw [binomialDecayHitProb_eq_tsum hq0.le hq1 hl n, mul_assoc]; congr 1
  let g : ℕ → ℤ := fun p ↦ (p : ℤ) - (m : ℤ)
  have hg_inj : Function.Injective g := fun p₁ p₂ h ↦ by dsimp only [g] at h; omega
  rw [← tsum_mul_left, ← hg_inj.tsum_eq]
  · refine tsum_congr fun p ↦ ?_
    have hnn : 0 ≤ (m : ℤ) + g p := by dsimp only [g]; omega
    have hto : ((m : ℤ) + g p).toNat = p := by dsimp only [g]; omega
    simp only [approxTerm, hnn, ↓reduceIte, hto]; ring
  · intro j hj
    have hnn : 0 ≤ (m : ℤ) + j := by
      by_contra hlt
      exact hj (by dsimp only [approxTerm]; exact ite_eq_right_iff.mpr fun h ↦ absurd h hlt)
    exact ⟨((m : ℤ) + j).toNat, by dsimp only [g]; omega⟩
private lemma half_exp_kernel_le_dominator {c A B : ℝ} (hc : 0 < c) {l : ℕ} {x : ℝ}
    (hx : x ∈ Set.Icc A B) (j : ℤ) :
    (l.factorial : ℝ)⁻¹ * (Real.exp ((l : ℝ) * c * (x - (j : ℝ))) *
        Real.exp (-(1 / 2) * Real.exp (c * (x - (j : ℝ))))) ≤
      ((l.factorial : ℝ)⁻¹ * (2 : ℝ) ^ l) *
        limitDominator c (A - Real.log 2 / c) (B - Real.log 2 / c) l j := by
  set s : ℝ := Real.log 2 / c; have hcs : c * s = Real.log 2 := mul_div_cancel₀ _ hc.ne'
  have h1 : Real.exp (c * (x - s - (j : ℝ))) = (1 / 2) * Real.exp (c * (x - (j : ℝ))) := by
    rw [show c * (x - s - (j : ℝ)) = c * (x - (j : ℝ)) - Real.log 2 by linarith,
      Real.exp_sub, Real.exp_log (by norm_num : (0 : ℝ) < 2)]; ring
  have h2 : (2 : ℝ) ^ l * Real.exp ((l : ℝ) * c * (x - s - (j : ℝ))) =
      Real.exp ((l : ℝ) * c * (x - (j : ℝ))) := by
    rw [show (2 : ℝ) ^ l = Real.exp ((l : ℝ) * Real.log 2) by
      rw [Real.exp_nat_mul, Real.exp_log (by norm_num)], ← Real.exp_add]; congr 1; nlinarith
  rw [show (l.factorial : ℝ)⁻¹ * (Real.exp ((l : ℝ) * c * (x - (j : ℝ))) *
        Real.exp (-(1 / 2) * Real.exp (c * (x - (j : ℝ))))) =
      ((l.factorial : ℝ)⁻¹ * (2 : ℝ) ^ l) * limitKernel c l (x - s - (j : ℝ)) by
    rw [limitKernel, h1, ← h2, neg_mul]; ring]
  exact mul_le_mul_of_nonneg_left
    (limitKernel_le_dominator hc ⟨sub_le_sub_right hx.1 s, sub_le_sub_right hx.2 s⟩ j)
    (by positivity)
private lemma floor_inv_rpow_identities {q : ℝ} (hq0 : 0 < q) (m : ℕ) (x : ℝ) (j : ℤ)
    (hmj : 0 ≤ (m : ℤ) + j) :
    (q⁻¹) ^ (x + (m : ℝ)) = Real.exp ((-Real.log q) * (x + (m : ℝ))) ∧
      q ^ ((m : ℤ) + j).toNat = Real.exp (-(-Real.log q) * ((m : ℝ) + (j : ℝ))) ∧
      (q⁻¹) ^ (x + (m : ℝ)) * q ^ ((m : ℤ) + j).toNat =
        Real.exp ((-Real.log q) * (x - (j : ℝ))) := by
  have hp : (((m : ℤ) + j).toNat : ℝ) = (m : ℝ) + (j : ℝ) := by
    exact_mod_cast Int.toNat_of_nonneg hmj
  have hN : (q⁻¹) ^ (x + (m : ℝ)) = Real.exp ((-Real.log q) * (x + (m : ℝ))) := by
    rw [Real.rpow_def_of_pos (inv_pos.mpr hq0), Real.log_inv]
  have hqp : q ^ ((m : ℤ) + j).toNat = Real.exp (-(-Real.log q) * ((m : ℝ) + (j : ℝ))) := by
    conv_lhs => rw [← Real.exp_log hq0, ← Real.exp_nat_mul]
    rw [hp]; congr 1; ring
  exact ⟨hN, hqp, by rw [hN, hqp, ← Real.exp_add]; congr 1; ring⟩
private lemma choose_mul_qpow_le {q : ℝ} (hq0 : 0 < q) (l m : ℕ) (x : ℝ) (j : ℤ)
    (hmj : 0 ≤ (m : ℤ) + j) :
    (⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊.choose l : ℝ) * (q ^ l) ^ ((m : ℤ) + j).toNat ≤
      (l.factorial : ℝ)⁻¹ * Real.exp ((l : ℝ) * (-Real.log q) * (x - (j : ℝ))) := by
  have hfac : (0 : ℝ) < l.factorial := Nat.cast_pos.mpr (Nat.factorial_pos l)
  have hNpos : 0 < (q⁻¹) ^ (x + (m : ℝ)) := Real.rpow_pos_of_pos (inv_pos.mpr hq0) _
  have hc1 : (⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊.choose l : ℝ) ≤
      (l.factorial : ℝ)⁻¹ * ((q⁻¹) ^ (x + (m : ℝ))) ^ l := by
    rw [inv_mul_eq_div, le_div_iff₀ hfac]
    exact (choose_mul_factorial_le_pow _ l).trans (pow_le_pow_left₀ (Nat.cast_nonneg _)
      (Nat.floor_le hNpos.le) l)
  refine (mul_le_mul_of_nonneg_right hc1 (by positivity)).trans_eq ?_
  rw [mul_assoc, ← pow_right_comm q _ l, ← mul_pow, (floor_inv_rpow_identities hq0 m x j hmj).2.2,
    ← Real.exp_nat_mul]; congr 2; ring
private lemma approxTerm_le_dominator {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1) (l : ℕ) (A B : ℝ) :
    ∃ M₀ : ℕ, ∀ m ≥ M₀, ∀ x ∈ Set.Icc A B, ∀ j : ℤ,
      |approxTerm q l m x j| ≤ ((l.factorial : ℝ)⁻¹ * (2 : ℝ) ^ l) *
        limitDominator (-Real.log q) (A - Real.log 2 / (-Real.log q))
          (B - Real.log 2 / (-Real.log q)) l j := by
  set c : ℝ := -Real.log q; have hc : 0 < c := neg_pos.mpr (Real.log_neg hq0 hq1)
  obtain ⟨M₀, hM₀⟩ := ((Real.tendsto_exp_atTop.comp
    ((Filter.tendsto_atTop_add_const_left _ A tendsto_natCast_atTop_atTop).const_mul_atTop
      hc)).eventually_ge_atTop (2 * ((l : ℝ) + 1))).exists
  refine ⟨M₀, fun m hm x hx j ↦ ?_⟩; dsimp only [approxTerm]; split_ifs with hmj
  · set p : ℕ := ((m : ℤ) + j).toNat; set N : ℝ := (q⁻¹) ^ (x + (m : ℝ)); set n : ℕ := ⌊N⌋₊
    rcases floor_inv_rpow_identities hq0 m x j hmj with ⟨hN_exp, _, hNqp⟩
    have hxm_ge : 2 * ((l : ℝ) + 1) ≤ N := by
      rw [show N = Real.exp (c * (x + (m : ℝ))) from hN_exp]
      exact hM₀.trans (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left
        (add_le_add hx.1 (Nat.cast_le.mpr hm)) hc.le))
    have hN_lt : N < (n : ℝ) + 1 := Nat.lt_floor_add_one N
    have hl_le_n : l ≤ n := by
      have : l < n + 1 := by exact_mod_cast (show (l : ℝ) < (n : ℝ) + 1 by linarith)
      omega
    have hqp_le1 : q ^ p ≤ 1 := pow_le_one₀ hq0.le hq1.le
    rw [abs_of_nonneg (mul_nonneg (mul_nonneg (Nat.cast_nonneg _)
      (pow_nonneg (pow_nonneg hq0.le l) p)) (pow_nonneg (sub_nonneg.mpr hqp_le1) _))]
    have hpow_exp : (1 - q ^ p) ^ (n - l) ≤
        Real.exp (-(1 / 2) * Real.exp (c * (x - (j : ℝ)))) := by
      refine ((pow_le_pow_left₀ (sub_nonneg.mpr hqp_le1) (Real.one_sub_le_exp_neg _) _).trans_eq
        (Real.exp_nat_mul _ _).symm).trans (Real.exp_le_exp.mpr ?_)
      rw [Nat.cast_sub hl_le_n, ← hNqp]; have : 0 ≤ q ^ p := pow_nonneg hq0.le p; nlinarith
    exact ((mul_le_mul (choose_mul_qpow_le hq0 l m x j hmj) hpow_exp
      (pow_nonneg (sub_nonneg.mpr hqp_le1) _) (by positivity)).trans_eq (mul_assoc _ _ _)).trans
      (half_exp_kernel_le_dominator hc hx j)
  · rw [abs_zero]; exact mul_nonneg (by positivity) (limitDominator_nonneg _ _ _ _ _)
private lemma tendstoUniformlyOn_approxTerm {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    (l : ℕ) (A B : ℝ) (j : ℤ) :
    TendstoUniformlyOn (fun m x ↦ approxTerm q l m x j)
      (fun x ↦ (l.factorial : ℝ)⁻¹ *
        ((q⁻¹) ^ ((l : ℝ) * (x - (j : ℝ))) * Real.exp (-(q⁻¹) ^ (x - (j : ℝ)))))
      atTop (Set.Icc A B) := by
  set c : ℝ := -Real.log q; have hc : 0 < c := neg_pos.mpr (Real.log_neg hq0 hq1)
  have hfac : (0 : ℝ) < l.factorial := Nat.cast_pos.mpr (Nat.factorial_pos l)
  set G₁ : ℝ := (l.factorial : ℝ)⁻¹ * Real.exp ((l : ℝ) * c * (B - (j : ℝ))) + 1
  have hG₁_pos : 0 < G₁ := by dsimp only [G₁]; positivity
  let g₁ : ℝ → ℝ := fun x ↦ (l.factorial : ℝ)⁻¹ * Real.exp ((l : ℝ) * c * (x - (j : ℝ)))
  let g₂ : ℝ → ℝ := fun x ↦ Real.exp (-Real.exp (c * (x - (j : ℝ))))
  rw [show (fun x : ℝ ↦ (l.factorial : ℝ)⁻¹ *
        ((q⁻¹) ^ ((l : ℝ) * (x - (j : ℝ))) * Real.exp (-(q⁻¹) ^ (x - (j : ℝ))))) =
      fun x ↦ g₁ x * g₂ x by
    funext x; rw [limitKernel_eq hq0 l, limitKernel]; dsimp only [g₁, g₂, c]; ring,
    Metric.tendstoUniformlyOn_iff]; intro ε hε
  have hbase1 : Tendsto (fun m : ℕ ↦ Real.exp (-c * (A + (m : ℝ)))) atTop (𝓝 0) :=
    Real.tendsto_exp_atBot.comp ((Filter.tendsto_atTop_add_const_left _ A
      tendsto_natCast_atTop_atTop).const_mul_atTop_of_neg (neg_lt_zero.mpr hc))
  have hbase2 : Tendsto (fun m : ℕ ↦ Real.exp (-c * ((m : ℝ) + (j : ℝ)))) atTop (𝓝 0) :=
    Real.tendsto_exp_atBot.comp ((Filter.tendsto_atTop_add_const_right _ (j : ℝ)
      tendsto_natCast_atTop_atTop).const_mul_atTop_of_neg (neg_lt_zero.mpr hc))
  have ht1 : Tendsto (fun m : ℕ ↦
      G₁ * ((l : ℝ) * ((l + 1 : ℝ) * Real.exp (-c * (A + (m : ℝ)))))) atTop (𝓝 0) := by
    simpa [mul_zero] using ((hbase1.const_mul (l + 1 : ℝ)).const_mul (l : ℝ)).const_mul G₁
  have ht2 : Tendsto (fun m : ℕ ↦ G₁ * (((l + 1 : ℝ) + Real.exp (c * (B - (j : ℝ)))) *
      Real.exp (-c * ((m : ℝ) + (j : ℝ))))) atTop (𝓝 0) := by
    simpa [mul_zero] using
      (hbase2.const_mul ((l + 1 : ℝ) + Real.exp (c * (B - (j : ℝ))))).const_mul G₁
  filter_upwards [(tendsto_order.1 ht1).2 (ε / 2) (half_pos hε),
    (tendsto_order.1 ht2).2 (ε / 2) (half_pos hε),
    ((tendsto_order.1 hbase2).2 (1 / 2) (by norm_num)).mono fun _ h ↦ h.le,
    (Real.tendsto_exp_atTop.comp ((Filter.tendsto_atTop_add_const_left _ A
      tendsto_natCast_atTop_atTop).const_mul_atTop hc)).eventually_ge_atTop (l + 1 : ℝ),
    Filter.eventually_ge_atTop (-j).toNat] with m hm1 hm2 hm_sm hm_lg hm_j x hx
  have hmj : 0 ≤ (m : ℤ) + j := by omega
  set p : ℕ := ((m : ℤ) + j).toNat; set N : ℝ := (q⁻¹) ^ (x + (m : ℝ)); set n : ℕ := ⌊N⌋₊
  rcases floor_inv_rpow_identities hq0 m x j hmj with ⟨hN_exp, hqp_exp, hNqp⟩
  have hN_ge : (l + 1 : ℝ) ≤ N := by
    rw [show N = Real.exp (c * (x + (m : ℝ))) from hN_exp]
    exact hm_lg.trans (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left (by linarith [hx.1]) hc.le))
  have hNpos : 0 < N := by linarith
  have hn_le_N : (n : ℝ) ≤ N := Nat.floor_le hNpos.le
  have hN_lt : N < (n : ℝ) + 1 := Nat.lt_floor_add_one N
  have hl_le_n : l ≤ n := by
    have : l < n + 1 := by exact_mod_cast (show (l : ℝ) < (n : ℝ) + 1 by linarith)
    omega
  have hqp0 : 0 ≤ q ^ p := pow_nonneg hq0.le p; have hqp1 : q ^ p ≤ 1 := pow_le_one₀ hq0.le hq1.le
  have hqp_half : q ^ p ≤ 1 / 2 := by
    rw [show q ^ p = Real.exp (-c * ((m : ℝ) + (j : ℝ))) from hqp_exp]; exact hm_sm
  have h1qp_pos : 0 < 1 - q ^ p := by linarith
  have hNl_eq : N ^ l * (q ^ l) ^ p = Real.exp ((l : ℝ) * c * (x - (j : ℝ))) := by
    rw [← pow_right_comm q p l, ← mul_pow, hNqp, ← Real.exp_nat_mul]; congr 1; ring
  set f₁ : ℝ := (n.choose l : ℝ) * (q ^ l) ^ p; set f₂ : ℝ := (1 - q ^ p) ^ (n - l)
  have hg1_le : g₁ x ≤ G₁ := by
    dsimp only [g₁, G₁]
    have hexp := Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left
      (sub_le_sub_right hx.2 (j : ℝ)) (by positivity : 0 ≤ (l : ℝ) * c))
    linarith [mul_le_mul_of_nonneg_left hexp (inv_nonneg.mpr hfac.le)]
  have hf1_le : f₁ ≤ g₁ x := choose_mul_qpow_le hq0 l m x j hmj
  set u : ℝ := (l + 1 : ℝ) / N; have hu1 : u ≤ 1 := (div_le_one hNpos).mpr hN_ge
  have hchoose_ge : (l.factorial : ℝ)⁻¹ * (N ^ l * (1 - u) ^ l) ≤ (n.choose l : ℝ) := by
    rw [inv_mul_eq_div, div_le_iff₀ hfac, ← mul_pow]
    refine (pow_le_pow_left₀ (mul_nonneg hNpos.le (sub_nonneg.mpr hu1)) ?_ l).trans
      (pow_sub_le_mul_factorial_choose hl_le_n)
    rw [show N * (1 - u) = N - (l + 1 : ℝ) by
      dsimp only [u]; rw [mul_sub, mul_one, mul_div_cancel₀ _ hNpos.ne'], Nat.cast_sub hl_le_n]
    linarith
  have hlow : g₁ x * (1 - u) ^ l ≤ f₁ := by
    rw [show g₁ x * (1 - u) ^ l = ((l.factorial : ℝ)⁻¹ * (N ^ l * (1 - u) ^ l)) * (q ^ l) ^ p by
      dsimp only [g₁]; rw [← hNl_eq]; ring]
    exact mul_le_mul_of_nonneg_right hchoose_ge (by positivity)
  have hbern := one_add_mul_sub_le_pow (a := 1 - u) (by linarith : -1 ≤ 1 - u) l
  have hu_le : u ≤ (l + 1 : ℝ) * Real.exp (-c * (A + (m : ℝ))) := by
    dsimp only [u]; rw [div_eq_mul_inv, show N = Real.exp (c * (x + (m : ℝ))) from hN_exp,
      ← Real.exp_neg]
    exact mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr
      (by have := mul_le_mul_of_nonneg_left (by linarith [hx.1] : A + m ≤ x + m) hc.le; linarith))
      (by positivity)
  have hd1 : |g₁ x - f₁| ≤ G₁ * ((l : ℝ) * ((l + 1 : ℝ) * Real.exp (-c * (A + (m : ℝ))))) := by
    rw [abs_of_nonneg (sub_nonneg.mpr hf1_le)]
    have : g₁ x * (1 - (1 - u) ^ l) ≤ g₁ x * ((l : ℝ) * u) :=
      mul_le_mul_of_nonneg_left (by linarith) (by dsimp only [g₁]; positivity)
    exact (by linarith : g₁ x - f₁ ≤ g₁ x * ((l : ℝ) * u)).trans
      (mul_le_mul hg1_le (mul_le_mul_of_nonneg_left hu_le (Nat.cast_nonneg l))
        (by positivity) hG₁_pos.le)
  have hlog_le : Real.log (1 - q ^ p) ≤ -(q ^ p) :=
    (Real.log_le_iff_le_exp h1qp_pos).mpr (Real.one_sub_le_exp_neg (q ^ p))
  have hd2 : |g₂ x - f₂| ≤
      ((l + 1 : ℝ) + Real.exp (c * (B - (j : ℝ)))) * Real.exp (-c * ((m : ℝ) + (j : ℝ))) := by
    rw [show f₂ = Real.exp (((n - l : ℕ) : ℝ) * Real.log (1 - q ^ p)) by
      dsimp only [f₂]; rw [← Real.exp_log (pow_pos h1qp_pos (n - l)), Real.log_pow]]
    refine (abs_exp_sub_exp_le_of_nonpos (neg_nonpos.mpr (Real.exp_pos _).le)
      (mul_nonpos_of_nonneg_of_nonpos (Nat.cast_nonneg _) (hlog_le.trans (by linarith)))).trans ?_
    rw [← hNqp, Nat.cast_sub hl_le_n]
    have hdiff := abs_neg_mul_sub_log_le hqp0 hn_le_N hN_lt (Nat.cast_le.mpr hl_le_n)
      (Nat.cast_nonneg l) hlog_le (log_one_sub_ge_neg_sub_sq hqp0 hqp_half)
    have hNqp_le : N * q ^ p ≤ Real.exp (c * (B - (j : ℝ))) := by
      rw [hNqp]
      exact Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left (sub_le_sub_right hx.2 _) hc.le)
    exact hdiff.trans ((mul_le_mul_of_nonneg_right
      (by linarith [hNqp_le] : (l : ℝ) + 1 + N * q ^ p ≤ (l + 1 : ℝ) + Real.exp (c * (B - j)))
      hqp0).trans_eq (by rw [show q ^ p = Real.exp (-c * ((m : ℝ) + (j : ℝ))) from hqp_exp]))
  have hf2_bdd : |f₂| ≤ 1 := by
    dsimp only [f₂]; rw [abs_of_nonneg (pow_nonneg (sub_nonneg.mpr hqp1) _)]
    exact pow_le_one₀ (sub_nonneg.mpr hqp1) (sub_le_self 1 hqp0)
  rw [Real.dist_eq, show approxTerm q l m x j = f₁ * f₂ by
      simp only [approxTerm, f₁, f₂, p, N, n, hmj, ↓reduceIte],
    show g₁ x * g₂ x - f₁ * f₂ = g₁ x * (g₂ x - f₂) + (g₁ x - f₁) * f₂ by ring]
  have htri : |g₁ x * (g₂ x - f₂) + (g₁ x - f₁) * f₂| ≤
      |g₁ x| * |g₂ x - f₂| + |g₁ x - f₁| * |f₂| := by
    simpa [abs_mul] using abs_add_le (g₁ x * (g₂ x - f₂)) ((g₁ x - f₁) * f₂)
  have hle : |g₁ x| * |g₂ x - f₂| + |g₁ x - f₁| * |f₂| ≤ G₁ * |g₂ x - f₂| + |g₁ x - f₁| * 1 :=
    add_le_add (mul_le_mul ((abs_of_nonneg (by dsimp only [g₁]; positivity)).trans_le hg1_le)
      (le_refl _) (abs_nonneg _) hG₁_pos.le) (mul_le_mul_of_nonneg_left hf2_bdd (abs_nonneg _))
  exact (htri.trans hle).trans_lt ((add_lt_add
    ((mul_le_mul_of_nonneg_left hd2 hG₁_pos.le).trans_lt hm2)
    (by rw [mul_one]; exact hd1.trans_lt hm1)).trans_eq (add_halves ε))

theorem tendstoUniformlyOn_binomialDecayHitProb {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) {K : Set ℝ} (hK : IsCompact K) :
    TendstoUniformlyOn (fun (m : ℕ) (x : ℝ) ↦ binomialDecayHitProb q l ⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊)
      (binomialDecayLimitFun q l) atTop K := by
  obtain ⟨R, hKR⟩ := hK.isBounded.subset_closedBall 0
  refine TendstoUniformlyOn.mono (s := Set.Icc (-R) R) ?_ fun x hx ↦
    abs_le.mp (by simpa [Metric.mem_closedBall, Real.dist_eq] using hKR hx)
  set c : ℝ := -Real.log q; have hc : 0 < c := neg_pos.mpr (Real.log_neg hq0 hq1)
  let C₀ : ℝ := (l.factorial : ℝ)⁻¹ * (2 : ℝ) ^ l
  let M : ℤ → ℝ := fun j ↦ C₀ * limitDominator c (-R - Real.log 2 / c) (R - Real.log 2 / c) l j
  obtain ⟨M₀, hM₀⟩ := approxTerm_le_dominator hq0 hq1 l (-R) R
  have htsum := tendstoUniformlyOn_tsum_of_dominated
    ((summable_limitDominator hc _ _ hl).mul_left C₀)
    (by filter_upwards [(Filter.eventually_ge_atTop M₀ : ∀ᶠ m : ℕ in atTop, _)] with m hm x hx j
        simpa [M, C₀, c] using hM₀ m hm x hx j)
    (fun x hx j ↦ by
      rw [limitKernel_eq hq0 l, abs_of_nonneg
        (mul_nonneg (by positivity) (limitKernel_nonneg c l _)), limitKernel]
      exact (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left
        (Real.exp_le_exp.mpr (by have := Real.exp_pos (c * (x - j)); linarith))
        (Real.exp_pos _).le) (by positivity)).trans (half_exp_kernel_le_dominator hc hx j))
    (tendstoUniformlyOn_approxTerm hq0 hq1 l (-R) R)
  rw [Metric.tendstoUniformlyOn_iff]; intro ε hε
  have h1ql : 0 < 1 - q ^ l := sub_pos.mpr (pow_lt_one₀ hq0.le hq1 (by omega))
  filter_upwards [Metric.tendstoUniformlyOn_iff.mp htsum (ε / (1 - q ^ l)) (div_pos hε h1ql)]
    with m hm x hx
  rw [Real.dist_eq, ← tsum_approxTerm_eq hq0 hq1 hl m x,
    show binomialDecayLimitFun q l x = (1 - q ^ l) * (∑' j : ℤ, (l.factorial : ℝ)⁻¹ *
        ((q⁻¹) ^ ((l : ℝ) * (x - (j : ℝ))) * Real.exp (-(q⁻¹) ^ (x - (j : ℝ))))) by
      rw [tsum_mul_left, binomialDecayLimitFun_def, div_eq_mul_inv, mul_assoc],
    ← mul_sub, abs_mul, abs_of_pos h1ql]
  exact (lt_div_iff₀' h1ql).mp (by simpa [Real.dist_eq] using hm x hx)
theorem tendsto_binomialDecayHitProb_floor {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (x : ℝ) :
    Tendsto (fun m : ℕ ↦ binomialDecayHitProb q l ⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊)
      atTop (𝓝 (binomialDecayLimitFun q l x)) :=
  (tendstoUniformlyOn_binomialDecayHitProb hq0 hq1 hl (isCompact_singleton (x := x))).tendsto_at
    (Set.mem_singleton x)
/-- The `r`-th Fourier coefficient `((1 - q^l) / (l! * |log q|)) * Γ(l + 2π i r / log q)`. -/
noncomputable def binomialDecayFourierCoeff (q : ℝ) (l : ℕ) (r : ℤ) : ℂ :=
  (((1 - q ^ l) / ((l.factorial : ℝ) * |Real.log q|) : ℝ) : ℂ) *
    Complex.Gamma ((l : ℂ) + 2 * Real.pi * Complex.I * (r : ℂ) / (Real.log q : ℂ))
theorem binomialDecayFourierCoeff_def (q : ℝ) (l : ℕ) (r : ℤ) : binomialDecayFourierCoeff q l r =
    (((1 - q ^ l) / ((l.factorial : ℝ) * |Real.log q|) : ℝ) : ℂ) *
      Complex.Gamma ((l : ℂ) + 2 * Real.pi * Complex.I * (r : ℂ) / (Real.log q : ℂ)) := by rfl
-- Mathlib 4.33 has the Jacobian theorem; use it on all of ℝ, whose image is Ioi 0.
private lemma integrable_exp_substitution_433 (g : ℝ → ℝ) :
    Integrable (fun y : ℝ ↦ Real.exp y • g (Real.exp y)) ↔ IntegrableOn g (Ioi 0) := by
  symm
  simpa [Set.image_univ, Real.range_exp, abs_of_pos (Real.exp_pos _)] using
    integrableOn_image_iff_integrableOn_abs_deriv_smul (MeasurableSet.univ : MeasurableSet (Set.univ : Set ℝ))
      (fun x _ ↦ (Real.hasDerivAt_exp x).hasDerivWithinAt) Real.exp_injective.injOn g

private lemma integral_exp_substitution_433 (g : ℝ → ℂ) :
    (∫ y : ℝ, Real.exp y • g (Real.exp y)) = ∫ t in Ioi (0 : ℝ), g t := by
  symm
  simpa [Set.image_univ, Real.range_exp, abs_of_pos (Real.exp_pos _)] using
    integral_image_eq_integral_abs_deriv_smul (MeasurableSet.univ : MeasurableSet (Set.univ : Set ℝ))
      (fun x _ ↦ (Real.hasDerivAt_exp x).hasDerivWithinAt) Real.exp_injective.injOn g

private lemma integrable_limitKernel_real {c : ℝ} (hc : 0 < c) {l : ℕ} (hl : 1 ≤ l) :
    Integrable (fun u : ℝ ↦ limitKernel c l u) := by
  have hint_oi : IntegrableOn (fun t : ℝ ↦ Real.exp (-t) * t ^ (l - 1 : ℕ)) (Set.Ioi 0) :=
    (Real.GammaIntegral_convergent (by positivity : (0 : ℝ) < l)).congr_fun (fun t _ ↦ by
      dsimp only; rw [show (l : ℝ) - 1 = ((l - 1 : ℕ) : ℝ) by
        have h : (((l - 1 : ℕ) : ℝ) + 1) = (l : ℝ) := by exact_mod_cast Nat.sub_add_cancel hl
        linarith, Real.rpow_natCast]) measurableSet_Ioi
  have hcomp_exp : Integrable
      (fun y : ℝ ↦ Real.exp y * (Real.exp (-Real.exp y) * (Real.exp y) ^ (l - 1))) :=
    ((integrable_exp_substitution_433 (fun t : ℝ ↦ Real.exp (-t) * t ^ (l - 1))).mpr
      hint_oi).congr (Filter.Eventually.of_forall fun _ ↦ by simp [smul_eq_mul])
  refine (hcomp_exp.comp_mul_left' hc.ne').congr (Filter.Eventually.of_forall fun u ↦ ?_)
  dsimp only [Function.comp_apply, limitKernel]
  have hpow : (Real.exp (c * u)) ^ (l - 1) * Real.exp (c * u) = Real.exp ((l : ℝ) * c * u) := by
    rw [← pow_succ, show l - 1 + 1 = l by omega, ← Real.exp_nat_mul]; congr 1; ring
  linear_combination Real.exp (-Real.exp (c * u)) * hpow
theorem integral_binomialDecayLimitFun_mul_exp {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (r : ℤ) :
    ∫ x in (0 : ℝ)..1, (binomialDecayLimitFun q l x : ℂ) *
        Complex.exp (-2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ)) =
      binomialDecayFourierCoeff q l r := by
  set c : ℝ := -Real.log q; have hlog_neg : Real.log q < 0 := Real.log_neg hq0 hq1
  have hc : 0 < c := neg_pos.mpr hlog_neg
  let g : ℝ → ℂ := fun u ↦
    (limitKernel c l u : ℂ) * Complex.exp (-2 * Real.pi * Complex.I * (r : ℂ) * (u : ℂ))
  have hg_norm : ∀ u : ℝ, ‖g u‖ = limitKernel c l u := fun u ↦ by
    dsimp only [g]
    rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (limitKernel_nonneg c l u),
      show -2 * Real.pi * Complex.I * (r : ℂ) * (u : ℂ) =
        ((-2 * Real.pi * (r : ℝ) * u : ℝ) : ℂ) * Complex.I by push_cast; ring,
      Complex.norm_exp_ofReal_mul_I, mul_one]
  have hg_cont : Continuous g := (Complex.continuous_ofReal.comp
      ((Real.continuous_exp.comp (continuous_const.mul continuous_id)).mul
        (Real.continuous_exp.comp
          (Real.continuous_exp.comp (continuous_const.mul continuous_id)).neg))).mul
      (continuous_const.mul Complex.continuous_ofReal).cexp
  have hg_int : Integrable g := (integrable_norm_iff hg_cont.aestronglyMeasurable).mp
    (by simpa [hg_norm] using integrable_limitKernel_real hc hl)
  let G : ℤ → C(ℝ, ℂ) := fun j ↦
    ⟨fun x ↦ g (x - (j : ℝ)), hg_cont.comp (continuous_id.sub continuous_const)⟩
  let K01 : Compacts ℝ := ⟨Set.uIcc 0 1, isCompact_uIcc⟩
  have hdom_G : Summable (fun j : ℤ ↦ ‖(G j).restrict K01‖) :=
    Summable.of_nonneg_of_le (fun _ ↦ norm_nonneg _) (fun j ↦
      (ContinuousMap.norm_le _ (limitDominator_nonneg c 0 1 l j)).mpr fun ⟨x, hx⟩ ↦ by
        rw [ContinuousMap.restrict_apply, ContinuousMap.coe_mk]; dsimp only [G]; rw [hg_norm]
        exact limitKernel_le_dominator hc (by simpa [K01, Set.uIcc_of_le zero_le_one] using hx) j)
      (summable_limitDominator hc 0 1 hl)
  have hlim_eq : ∀ x : ℝ, (binomialDecayLimitFun q l x : ℂ) *
        Complex.exp (-2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ)) =
      (((1 - q ^ l) / (l.factorial : ℝ) : ℝ) : ℂ) * (∑' j : ℤ, G j x) := fun x ↦ by
    have hsum_real : Summable (fun j : ℤ ↦ limitKernel c l (x - (j : ℝ))) := by
      simpa [limitKernel_eq hq0 l] using summable_binomialDecayLimitTerm hq0 hq1 hl x
    have hG_sum : (∑' j : ℤ, G j x) = (∑' j : ℤ, (limitKernel c l (x - (j : ℝ)) : ℂ)) *
        Complex.exp (-2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ)) := by
      rw [← (Complex.summable_ofReal.mpr hsum_real).tsum_mul_right]; refine tsum_congr fun j ↦ ?_
      change (limitKernel c l (x - (j : ℝ)) : ℂ) *
        Complex.exp (-2 * Real.pi * Complex.I * (r : ℂ) * ((x - (j : ℝ) : ℝ) : ℂ)) = _
      congr 1; rw [show ((-2 : ℂ) * Real.pi * Complex.I * (r : ℂ) * ((x - (j : ℝ) : ℝ) : ℂ)) =
          (-2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ)) +
            ((r * j : ℤ) : ℂ) * (2 * Real.pi * Complex.I) by push_cast; ring,
        Complex.exp_add, Complex.exp_int_mul_two_pi_mul_I, mul_one]
    rw [hG_sum, ← Complex.ofReal_tsum, binomialDecayLimitFun_def]
    simp_rw [limitKernel_eq hq0 l]; push_cast; ring
  have hI_eq : ∫ x in (0 : ℝ)..1, (binomialDecayLimitFun q l x : ℂ) *
        Complex.exp (-2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ)) =
      (((1 - q ^ l) / (l.factorial : ℝ) : ℝ) : ℂ) * ∫ u : ℝ, g u := by
    simp_rw [hlim_eq]; rw [intervalIntegral.integral_const_mul,
      ← (intervalIntegral.hasSum_intervalIntegral_of_summable_norm hdom_G).tsum_eq,
      (((Equiv.neg ℤ).hasSum_iff.mpr (hg_int.hasSum_intervalIntegral 0)).congr_fun fun j ↦ by
        change (∫ x in (0 : ℝ)..1, g (x - (j : ℝ))) = _
        rw [intervalIntegral.integral_comp_sub_right g (j : ℝ)]
        simp only [Equiv.neg_apply]; congr 1 <;> push_cast <;> ring).tsum_eq]
  set s : ℂ := (l : ℂ) + 2 * Real.pi * Complex.I * (r : ℂ) / (Real.log q : ℂ)
  have hs_re : 0 < s.re := by
    dsimp only [s]; rw [show 2 * Real.pi * Complex.I * (r : ℂ) / (Real.log q : ℂ) =
        Complex.I * ((2 * Real.pi * (r : ℝ) / Real.log q : ℝ) : ℂ) by push_cast; ring,
      Complex.add_re, Complex.natCast_re, Complex.I_mul_re, Complex.ofReal_im, neg_zero, add_zero]
    exact_mod_cast hl
  have hcomp_y : ∫ y : ℝ, Real.exp y • ((Real.exp y : ℂ) ^ (s - 1) *
        Complex.exp (-(Real.exp y : ℂ))) = Complex.Gamma s := by
    rw [integral_exp_substitution_433 (fun t : ℝ ↦ (t : ℂ) ^ (s - 1) * Complex.exp (-(t : ℂ))),
      Complex.Gamma_eq_integral hs_re, Complex.GammaIntegral]
    exact setIntegral_congr_fun measurableSet_Ioi fun _ _ ↦ by
      rw [Complex.ofReal_exp, Complex.ofReal_neg]; ring
  have hscale := Measure.integral_comp_mul_left (fun y : ℝ ↦
    Real.exp y • ((Real.exp y : ℂ) ^ (s - 1) * Complex.exp (-(Real.exp y : ℂ)))) c
  rw [abs_of_pos (inv_pos.mpr hc), Complex.real_smul, hcomp_y] at hscale
  have hint_eq : ∫ u : ℝ, Real.exp (c * u) • ((Real.exp (c * u) : ℂ) ^ (s - 1) *
        Complex.exp (-(Real.exp (c * u) : ℂ))) = ∫ u : ℝ, g u := by
    refine integral_congr_ae (Filter.Eventually.of_forall fun u ↦ ?_)
    have hlogq : (Real.log q : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hlog_neg.ne
    have hcexp : (Real.exp (c * u) : ℂ) ^ (s - 1) =
        Complex.exp ((c : ℂ) * (u : ℂ) * ((l : ℂ) - 1)) *
          Complex.exp (-2 * Real.pi * Complex.I * (r : ℂ) * (u : ℂ)) := by
      rw [Complex.cpow_def_of_ne_zero (Complex.ofReal_ne_zero.mpr (Real.exp_pos _).ne'),
        ← Complex.ofReal_log (Real.exp_pos _).le, Real.log_exp, ← Complex.exp_add]
      congr 1; dsimp only [s, c]; push_cast; field_simp [hlogq]; ring
    have hre_exp : ((Real.exp (c * u) : ℝ) : ℂ) *
        Complex.exp ((c : ℂ) * (u : ℂ) * ((l : ℂ) - 1)) =
        (Real.exp ((l : ℝ) * c * u) : ℂ) := by
      rw [Complex.ofReal_exp, ← Complex.exp_add, Complex.ofReal_exp]; congr 1; push_cast; ring
    dsimp only [g, limitKernel]
    rw [Complex.real_smul, hcexp, ← Complex.ofReal_neg (Real.exp (c * u)),
      ← Complex.ofReal_exp (-Real.exp (c * u)), Complex.ofReal_mul, ← mul_assoc, ← mul_assoc,
      hre_exp, mul_right_comm, ← Complex.ofReal_mul]
  rw [hI_eq, ← hint_eq, hscale, binomialDecayFourierCoeff_def, abs_of_neg hlog_neg]
  dsimp only [s, c]; push_cast; ring
private lemma fourierCoeff_lift_binomialDecayLimitFun {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (r : ℤ) :
    fourierCoeff
        (AddCircle.liftIco (1 : ℝ) 0 (fun x : ℝ ↦ (binomialDecayLimitFun q l x : ℂ))) r =
      binomialDecayFourierCoeff q l r := by
  have : Fact ((0 : ℝ) < 1) := ⟨zero_lt_one⟩
  rw [fourierCoeff_liftIco_eq (T := (1 : ℝ)) (a := 0), fourierCoeffOn_eq_integral,
    show (1 / (0 + 1 - 0 : ℝ)) = 1 by norm_num, one_smul, show (0 + 1 - 0 : ℝ) = 1 by ring,
    zero_add, ← integral_binomialDecayLimitFun_mul_exp hq0 hq1 hl r]
  refine intervalIntegral.integral_congr fun x _ ↦ ?_
  rw [smul_eq_mul, fourier_coe_apply, mul_comm]; congr 2; push_cast; ring
theorem summable_norm_binomialDecayFourierCoeff {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) : Summable (fun r : ℤ ↦ ‖binomialDecayFourierCoeff q l r‖) := by
  have : Fact ((0 : ℝ) < 1) := ⟨zero_lt_one⟩
  let g : ℝ → ℂ := fun x ↦ (binomialDecayLimitFun q l x : ℂ)
  have hg_smooth : ContDiff ℝ (⊤ : ℕ∞) g :=
    Complex.ofRealCLM.contDiff.comp (contDiff_binomialDecayLimitFun hq0 hq1 hl)
  have hg_deriv : Differentiable ℝ g := (contDiff_infty_iff_deriv.mp hg_smooth).1
  have hg'_smooth : ContDiff ℝ (⊤ : ℕ∞) (deriv g) := (contDiff_infty_iff_deriv.mp hg_smooth).2
  have hg'_deriv : Differentiable ℝ (deriv g) := (contDiff_infty_iff_deriv.mp hg'_smooth).1
  have hg''_cont : Continuous (deriv (deriv g)) :=
    (contDiff_infty_iff_deriv.mp hg'_smooth).2.continuous
  have hg_per : g 1 = g 0 :=
    congrArg Complex.ofReal (by simpa using binomialDecayLimitFun_add_one q l 0)
  have hg'_per : deriv g 1 = deriv g 0 := by
    have h2 : HasDerivAt (fun x : ℝ ↦ g (x + 1)) (deriv g 1) (0 : ℝ) := by
      simpa [Function.comp_def] using HasDerivAt.scomp (𝕜 := ℝ) (0 : ℝ)
        (by simpa using (hg_deriv 1).hasDerivAt) ((hasDerivAt_id' (0 : ℝ)).add_const (1 : ℝ))
    rw [show (fun x : ℝ ↦ g (x + 1)) = g from funext fun x ↦
      congrArg Complex.ofReal (binomialDecayLimitFun_add_one q l x)] at h2
    exact h2.unique (hg_deriv 0).hasDerivAt
  obtain ⟨B, hB⟩ := isCompact_Icc.bddAbove_image (hg''_cont.norm.continuousOn); set M := max B 1
  have hM : ∀ x ∈ Set.Icc (0 : ℝ) 1, ‖deriv (deriv g) x‖ ≤ M := fun x hx ↦
    (hB (Set.mem_image_of_mem _ hx)).trans (le_max_left _ _)
  let C : ℝ := M / (4 * Real.pi ^ 2); have hC_nn : 0 ≤ C := by dsimp only [C, M]; positivity
  have hibp : ∀ (h : ℝ → ℂ) (r : ℤ), r ≠ 0 → Differentiable ℝ h → Continuous (deriv h) →
      h 1 = h 0 → fourierCoeffOn (zero_lt_one' ℝ) h r = -((r : ℂ)⁻¹ *
        (Complex.I * ((Real.pi : ℂ)⁻¹ * 2⁻¹)) * fourierCoeffOn (zero_lt_one' ℝ) (deriv h) r) :=
    fun h r hr hd hc hper ↦ by
      simpa [hper] using fourierCoeffOn_of_hasDerivAt (a := (0 : ℝ)) (b := 1) zero_lt_one hr
        (fun x _ ↦ (hd x).hasDerivAt) (hc.intervalIntegrable 0 1)
  have hbound : ∀ r : ℤ, r ≠ 0 → ‖binomialDecayFourierCoeff q l r‖ ≤ C / (r : ℝ) ^ 2 := by
    intro r hr; have hfc := fourierCoeff_lift_binomialDecayLimitFun hq0 hq1 hl r
    rw [fourierCoeff_liftIco_eq (T := (1 : ℝ)) (a := 0)] at hfc
    have hcoeff_eq : binomialDecayFourierCoeff q l r =
        ((r : ℂ)⁻¹ * (Complex.I * ((Real.pi : ℂ)⁻¹ * 2⁻¹))) ^ 2 *
          fourierCoeffOn (zero_lt_one' ℝ) (deriv (deriv g)) r := by
      rw [← show fourierCoeffOn (zero_lt_one' ℝ) g r = binomialDecayFourierCoeff q l r by
        simpa [zero_add] using hfc, hibp g r hr hg_deriv hg'_smooth.continuous hg_per,
        hibp (deriv g) r hr hg'_deriv hg''_cont hg'_per]; ring
    have hnorm_fac : ‖((r : ℂ)⁻¹ * (Complex.I * ((Real.pi : ℂ)⁻¹ * 2⁻¹))) ^ 2‖ =
        (4 * Real.pi ^ 2 * (r : ℝ) ^ 2)⁻¹ := by
      rw [norm_pow, norm_mul, norm_inv, Complex.norm_intCast, norm_mul, Complex.norm_I, one_mul,
        norm_mul, norm_inv, Complex.norm_real, Real.norm_of_nonneg Real.pi_pos.le, norm_inv,
        Complex.norm_ofNat, mul_pow, mul_pow, inv_pow, inv_pow, inv_pow, sq_abs]; ring
    have hnorm_int : ‖fourierCoeffOn (zero_lt_one' ℝ) (deriv (deriv g)) r‖ ≤ M := by
      rw [fourierCoeffOn_eq_integral, sub_zero, div_one, one_smul]
      simpa [abs_of_pos zero_lt_one] using
        intervalIntegral.norm_integral_le_of_norm_le_const (a := (0 : ℝ)) (b := 1) (C := M)
          (f := fun x : ℝ ↦ fourier (-r) (x : AddCircle (1 : ℝ)) • deriv (deriv g) x)
          fun x hx ↦ by
            rw [smul_eq_mul, norm_mul, fourier_coe_apply,
              show (2 * Real.pi * Complex.I * ((-r : ℤ) : ℂ) * (x : ℂ) / ((1 : ℝ) : ℂ)) =
                ((-2 * Real.pi * (r : ℝ) * x : ℝ) : ℂ) * Complex.I by push_cast; ring,
              Complex.norm_exp_ofReal_mul_I, one_mul]
            exact hM x (by simpa [Set.uIoc_of_le zero_le_one] using Set.Ioc_subset_Icc_self hx)
    rw [hcoeff_eq, norm_mul, hnorm_fac]
    exact (mul_le_mul_of_nonneg_left hnorm_int (by positivity)).trans_eq (by dsimp only [C]; ring)
  have hsum_nz : Summable (fun r : ℤ ↦
      if r = 0 then (0 : ℝ) else ‖binomialDecayFourierCoeff q l r‖) :=
    Summable.of_nonneg_of_le (f := fun r : ℤ ↦ C / (r : ℝ) ^ 2)
      (fun _ ↦ by split_ifs <;> positivity)
      (fun r ↦ if hr : r = 0 then by simp [hr] else by simp [hr, hbound r hr])
      (by simpa [div_eq_mul_inv] using
        (Real.summable_one_div_int_pow.mpr (by norm_num : 1 < 2)).mul_left C)
  have hdiff : Summable (fun r : ℤ ↦ if r = 0 then ‖binomialDecayFourierCoeff q l 0‖ else 0) :=
    summable_of_ne_finset_zero (s := {0}) fun r hr ↦
      ite_eq_right_iff.mpr fun h0 ↦ absurd (Finset.mem_singleton.mpr h0) hr
  exact (hsum_nz.add hdiff).congr fun r ↦ by by_cases hr : r = 0 <;> simp [hr]
theorem hasSum_fourier_binomialDecayLimitFun {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (x : ℝ) : HasSum (fun r : ℤ ↦ binomialDecayFourierCoeff q l r *
      Complex.exp (2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ)))
      (binomialDecayLimitFun q l x : ℂ) := by
  have : Fact ((0 : ℝ) < 1) := ⟨zero_lt_one⟩
  let g : ℝ → ℂ := fun y ↦ (binomialDecayLimitFun q l y : ℂ)
  let F : C(AddCircle (1 : ℝ), ℂ) := ⟨AddCircle.liftIco (1 : ℝ) 0 g,
    AddCircle.liftIco_zero_continuous
      (congrArg Complex.ofReal (by simpa using (binomialDecayLimitFun_add_one q l 0).symm))
      (Complex.continuous_ofReal.comp (continuous_binomialDecayLimitFun hq0 hq1 hl)).continuousOn⟩
  have hfc_eq : ∀ r : ℤ, fourierCoeff F r = binomialDecayFourierCoeff q l r :=
    fourierCoeff_lift_binomialDecayLimitFun hq0 hq1 hl
  have hsum_fc : Summable (fourierCoeff F) := Summable.of_norm
    (by simpa only [hfc_eq] using summable_norm_binomialDecayFourierCoeff hq0 hq1 hl)
  let k : ℤ := ⌊x⌋; let x₀ : ℝ := x - (k : ℝ)
  have hx₀_mem : x₀ ∈ Set.Ico (0 : ℝ) 1 := ⟨sub_nonneg.mpr (Int.floor_le x), by
    have := Int.lt_floor_add_one x; dsimp only [x₀]; linarith⟩
  have hpt := has_pointwise_sum_fourier_series_of_summable hsum_fc (x₀ : AddCircle (1 : ℝ))
  have hval : F (x₀ : AddCircle (1 : ℝ)) = (binomialDecayLimitFun q l x : ℂ) := by
    change AddCircle.liftIco (1 : ℝ) 0 g (x₀ : AddCircle (1 : ℝ)) = _
    rw [AddCircle.liftIco_zero_coe_apply hx₀_mem]; dsimp only [g, x₀]
    rw [show x - (k : ℝ) = x + ((-k : ℤ) : ℝ) by push_cast; ring, binomialDecayLimitFun_add_int]
  rw [hval] at hpt; refine hpt.congr_fun fun r ↦ ?_
  rw [hfc_eq r, smul_eq_mul, fourier_coe_apply]; congr 1
  rw [show 2 * Real.pi * Complex.I * (r : ℂ) * (x₀ : ℂ) / ((1 : ℝ) : ℂ) =
      2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ) +
        (-(r * k : ℤ) : ℤ) * (2 * Real.pi * Complex.I) by dsimp only [x₀]; push_cast; ring,
    Complex.exp_add, Complex.exp_int_mul_two_pi_mul_I, mul_one]
theorem binomialDecayLimitFun_eq_tsum_fourier {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) (x : ℝ) :
    (binomialDecayLimitFun q l x : ℂ) = ∑' r : ℤ, binomialDecayFourierCoeff q l r *
        Complex.exp (2 * Real.pi * Complex.I * (r : ℂ) * (x : ℂ)) :=
  (hasSum_fourier_binomialDecayLimitFun hq0 hq1 hl x).tsum_eq.symm
theorem not_const_binomialDecayLimitFun {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) : ¬ ∃ c : ℝ, ∀ x : ℝ, binomialDecayLimitFun q l x = c := by
  rintro ⟨c₀, hc₀⟩
  have hc1_ne : binomialDecayFourierCoeff q l 1 ≠ 0 := by
    rw [binomialDecayFourierCoeff_def]
    have h1ql : 0 < 1 - q ^ l := sub_pos.mpr (pow_lt_one₀ hq0.le hq1 (by omega))
    have hpre : (((1 - q ^ l) / ((l.factorial : ℝ) * |Real.log q|) : ℝ) : ℂ) ≠ 0 :=
      Complex.ofReal_ne_zero.mpr (div_ne_zero h1ql.ne'
        (mul_ne_zero (Nat.cast_ne_zero.mpr (Nat.factorial_ne_zero l))
          (abs_ne_zero.mpr (Real.log_neg hq0 hq1).ne)))
    have hre : 0 < ((l : ℂ) + 2 * Real.pi * Complex.I * ((1 : ℤ) : ℂ) / (Real.log q : ℂ)).re := by
      rw [show (2 * Real.pi * Complex.I * ((1 : ℤ) : ℂ) / (Real.log q : ℂ)) =
          Complex.I * ((2 * Real.pi / Real.log q : ℝ) : ℂ) by push_cast; ring,
        Complex.add_re, Complex.natCast_re, Complex.I_mul_re, Complex.ofReal_im,
        neg_zero, add_zero]
      exact_mod_cast hl
    exact mul_ne_zero hpre (Complex.Gamma_ne_zero_of_re_pos hre)
  refine hc1_ne ?_; rw [← integral_binomialDecayLimitFun_mul_exp hq0 hq1 hl 1]
  simp_rw [hc₀, show ∀ x : ℝ, -2 * Real.pi * Complex.I * ((1 : ℤ) : ℂ) * (x : ℂ) =
    (-2 * Real.pi * Complex.I) * (x : ℂ) from fun _ ↦ by push_cast; ring]
  rw [intervalIntegral.integral_const_mul,
    integral_exp_mul_complex (by simp [Real.pi_pos.ne', Complex.I_ne_zero] :
      (-2 * Real.pi * Complex.I : ℂ) ≠ 0),
    show (-2 * Real.pi * Complex.I) * ((1 : ℝ) : ℂ) =
      ((-1 : ℤ) : ℂ) * (2 * Real.pi * Complex.I) by push_cast; ring,
    Complex.exp_int_mul_two_pi_mul_I]; simp
theorem not_tendsto_binomialDecayHitProb {q : ℝ} (hq0 : 0 < q) (hq1 : q < 1)
    {l : ℕ} (hl : 1 ≤ l) : ¬ ∃ L : ℝ, Tendsto (binomialDecayHitProb q l) atTop (𝓝 L) := by
  rintro ⟨L, hL⟩; refine not_const_binomialDecayLimitFun hq0 hq1 hl ⟨L, fun x ↦ ?_⟩
  have hfloor : Tendsto (fun m : ℕ ↦ ⌊(q⁻¹) ^ (x + (m : ℝ))⌋₊) atTop atTop :=
    tendsto_nat_floor_atTop.comp <| (Real.tendsto_exp_atTop.comp
      ((Filter.tendsto_atTop_add_const_left _ x tendsto_natCast_atTop_atTop).const_mul_atTop
        (neg_pos.mpr (Real.log_neg hq0 hq1)))).congr fun _ ↦ by
          dsimp only [Function.comp_apply]
          rw [Real.rpow_def_of_pos (inv_pos.mpr hq0), Real.log_inv]
  exact tendsto_nhds_unique (tendsto_binomialDecayHitProb_floor hq0 hq1 hl x) (hL.comp hfloor)
end ProbabilityTheory
