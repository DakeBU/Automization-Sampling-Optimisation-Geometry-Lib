/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors' Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use propositional extensionality for the same path event and evaluate the integral of a constant under a Markov row. -/
module

public import TauCeti.Probability.MarkovChain.MarkovProperty

/-!
# Finite-Horizon Safety Probabilities and Stochastic Barrier Functions for Markov Chains

This module develops finite-horizon safety and failure probabilities for discrete-time homogeneous
Markov chains on arbitrary measurable spaces `(S, 𝒮)` together with backward dynamic programming
bounds via time-varying and time-invariant stochastic barrier functions (Laurenti–Lahijanian 2025;
Mazouz–Laurenti–Lahijanian 2026):

1. **Finite-horizon safety and failure probabilities**:
   `ProbabilityTheory.Kernel.finiteHorizonSafetyProb` and
   `ProbabilityTheory.Kernel.finiteHorizonFailureProb` over time-indexed safe sets
   `X_safe : ℕ → Set S`, complement duality
   `finiteHorizonSafetyProb_add_finiteHorizonFailureProb_eq_one`, measurability
   `measurable_finiteHorizonFailureProb`, and one-step Bellman recursion
   `finiteHorizonFailureProb_succ`.
2. **Time-varying stochastic barrier certificate bound**:
   `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_ge_of_timeVaryingBarrier`, proving by backward
   induction on remaining steps `i ∈ {0, …, H}` that a nonnegative family `B : ℕ → S → ℝ`
   satisfying `B i x ≥ 1` outside `X_safe (H - i)` and one-step drift
   `∫ y, B (i - 1) y ∂(κ x) ≤ B i x + β i` on `X_safe (H - i)` certifies
   `1 - min (B H x₀ + ∑ i ∈ Finset.Icc 1 H, β i) 1 ≤ κ.finiteHorizonSafetyProb X_safe H x₀`.
3. **Time-invariant stochastic barrier certificate bound**:
   `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_const_ge_of_barrier`, specializing the
   time-varying bound to a single barrier function `B : S → ℝ` and drift rate `β ≥ 0` over a static
   safe set `X_s`.
4. **Sharpness and base-case witnesses on `Bool`**:
   `ProbabilityTheory.exists_bool_finiteHorizonSafetyProb_eq_one_of_zero_barrier` and
   `ProbabilityTheory.exists_bool_not_finiteHorizonSafetyProb_ge_without_unsafe_bound`.

## Main declarations

* `ProbabilityTheory.Kernel.finiteHorizonSafetyProb`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_def`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_nonneg`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_le_one`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_const`.
* `ProbabilityTheory.Kernel.finiteHorizonFailureProb`,
  `ProbabilityTheory.Kernel.finiteHorizonFailureProb_def`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_add_finiteHorizonFailureProb_eq_one`,
  `ProbabilityTheory.Kernel.measurable_finiteHorizonFailureProb`,
  `ProbabilityTheory.Kernel.finiteHorizonFailureProb_zero`,
  `ProbabilityTheory.Kernel.finiteHorizonFailureProb_succ`.
* `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_ge_of_timeVaryingBarrier`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_ge_of_timeVaryingBarrier_sub`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_const_ge_of_barrier`,
  `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_const_ge_of_barrier_sub`.
* `ProbabilityTheory.exists_bool_finiteHorizonSafetyProb_eq_one_of_zero_barrier`,
  `ProbabilityTheory.exists_bool_not_finiteHorizonSafetyProb_ge_without_unsafe_bound`.
-/

public section

open Filter Finset MeasureTheory ProbabilityTheory Set TauCeti.Probability
open scoped ENNReal BigOperators

namespace ProbabilityTheory.Kernel

section FiniteHorizonSafety

variable {S : Type*} [MeasurableSpace S]

private lemma measurableSet_safeHorizonEvent {X_safe : ℕ → Set S} {H : ℕ}
    (hX : ∀ k ≤ H, MeasurableSet (X_safe k)) :
    MeasurableSet {ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_safe k} := by
  have heq : {ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_safe k} =
      ⋂ k ∈ Finset.range (H + 1), (fun ω : ℕ → S ↦ ω k) ⁻¹' X_safe k := by
    ext ω
    simp
  rw [heq]
  exact Finset.measurableSet_biInter _ fun k hk ↦
    (hX k (Nat.lt_succ_iff.mp (Finset.mem_range.mp hk))).preimage (measurable_pi_apply k)

private lemma measurableSet_failureHorizonEvent {X_safe : ℕ → Set S} {H : ℕ}
    (hX : ∀ k ≤ H, MeasurableSet (X_safe k)) :
    MeasurableSet {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe k} := by
  have hcompl : ({ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_safe k})ᶜ =
      {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe k} := by
    ext ω
    simp
  rw [← hcompl]
  exact (measurableSet_safeHorizonEvent hX).compl

/-- The finite-horizon safety probability `Pr^{x₀}[∀ k ≤ H, X_k ∈ X_safe k]` for a homogeneous
Markov kernel `κ` initialized at `x₀`. -/
@[expose] noncomputable def finiteHorizonSafetyProb (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) : ℝ :=
  (markovChainLaw (Measure.dirac x₀) κ).real {ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_safe k}

/-- Definitional formula for `ProbabilityTheory.Kernel.finiteHorizonSafetyProb`. -/
theorem finiteHorizonSafetyProb_def (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) :
    κ.finiteHorizonSafetyProb X_safe H x₀ =
      (markovChainLaw (Measure.dirac x₀) κ).real {ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_safe k} :=
  rfl

/-- `ProbabilityTheory.Kernel.finiteHorizonSafetyProb` is always nonnegative. -/
theorem finiteHorizonSafetyProb_nonneg (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) :
    0 ≤ κ.finiteHorizonSafetyProb X_safe H x₀ :=
  measureReal_nonneg

/-- `ProbabilityTheory.Kernel.finiteHorizonSafetyProb` is always at most `1`. -/
theorem finiteHorizonSafetyProb_le_one (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) :
    κ.finiteHorizonSafetyProb X_safe H x₀ ≤ 1 := by
  rw [finiteHorizonSafetyProb_def]
  calc
    (markovChainLaw (Measure.dirac x₀) κ).real {ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_safe k}
      ≤ (markovChainLaw (Measure.dirac x₀) κ).real Set.univ :=
        measureReal_mono (Set.subset_univ _)
    _ = 1 := by simp [Measure.real]

/-- Specializing `ProbabilityTheory.Kernel.finiteHorizonSafetyProb` to a static safe set `X_s`. -/
theorem finiteHorizonSafetyProb_const (κ : Kernel S S) [IsMarkovKernel κ]
    (X_s : Set S) (H : ℕ) (x₀ : S) :
    κ.finiteHorizonSafetyProb (fun _ ↦ X_s) H x₀ =
      (markovChainLaw (Measure.dirac x₀) κ).real {ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_s} :=
  rfl

/-- The finite-horizon failure probability `Pr^{x₀}[∃ k ≤ H, X_k ∉ X_safe k]` for a homogeneous
Markov kernel `κ` initialized at `x₀`. -/
@[expose] noncomputable def finiteHorizonFailureProb (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) : ℝ :=
  (markovChainLaw (Measure.dirac x₀) κ).real {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe k}

/-- Definitional formula for `ProbabilityTheory.Kernel.finiteHorizonFailureProb`. -/
theorem finiteHorizonFailureProb_def (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) :
    κ.finiteHorizonFailureProb X_safe H x₀ =
      (markovChainLaw (Measure.dirac x₀) κ).real {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe k} :=
  rfl

private lemma finiteHorizonFailureProb_nonneg (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) :
    0 ≤ κ.finiteHorizonFailureProb X_safe H x₀ :=
  measureReal_nonneg

private lemma finiteHorizonFailureProb_le_one (κ : Kernel S S) [IsMarkovKernel κ]
    (X_safe : ℕ → Set S) (H : ℕ) (x₀ : S) :
    κ.finiteHorizonFailureProb X_safe H x₀ ≤ 1 := by
  rw [finiteHorizonFailureProb_def]
  calc
    (markovChainLaw (Measure.dirac x₀) κ).real {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe k}
      ≤ (markovChainLaw (Measure.dirac x₀) κ).real Set.univ :=
        measureReal_mono (Set.subset_univ _)
    _ = 1 := by simp [Measure.real]

/-- For measurable safe sets `X_safe k` (`k ≤ H`), finite-horizon safety and failure probabilities
sum to `1`. -/
theorem finiteHorizonSafetyProb_add_finiteHorizonFailureProb_eq_one (κ : Kernel S S)
    [IsMarkovKernel κ] {X_safe : ℕ → Set S} {H : ℕ}
    (hX : ∀ k ≤ H, MeasurableSet (X_safe k)) (x₀ : S) :
    κ.finiteHorizonSafetyProb X_safe H x₀ + κ.finiteHorizonFailureProb X_safe H x₀ = 1 := by
  have hcompl : ({ω : ℕ → S | ∀ k ≤ H, ω k ∈ X_safe k})ᶜ =
      {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe k} := by
    ext ω
    simp
  rw [finiteHorizonSafetyProb_def, finiteHorizonFailureProb_def, ← hcompl,
    measureReal_compl (measurableSet_safeHorizonEvent hX)]
  simp [Measure.real]

/-- The finite-horizon failure probability `x₀ ↦ κ.finiteHorizonFailureProb X_safe H x₀` is
measurable in `x₀` whenever `X_safe k` is measurable for all `k ≤ H`. -/
theorem measurable_finiteHorizonFailureProb (κ : Kernel S S) [IsMarkovKernel κ]
    {X_safe : ℕ → Set S} {H : ℕ} (hX : ∀ k ≤ H, MeasurableSet (X_safe k)) :
    Measurable (κ.finiteHorizonFailureProb X_safe H) := by
  have heq : κ.finiteHorizonFailureProb X_safe H =
      fun x₀ ↦ (κ.markovChainKernel x₀ {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe k}).toReal := by
    ext x₀
    rw [finiteHorizonFailureProb_def, measureReal_def, Kernel.markovChainKernel_apply]
  rw [heq]
  exact ((κ.markovChainKernel.measurable_coe (measurableSet_failureHorizonEvent hX))).ennreal_toReal

/-- At horizon `0`, `κ.finiteHorizonFailureProb X_safe 0 x₀` equals `1` when `x₀ ∉ X_safe 0` and
`0` when `x₀ ∈ X_safe 0`. -/
theorem finiteHorizonFailureProb_zero (κ : Kernel S S) [IsMarkovKernel κ]
    {X_safe : ℕ → Set S} (hX0 : MeasurableSet (X_safe 0)) (x₀ : S) :
    κ.finiteHorizonFailureProb X_safe 0 x₀ =
      @ite ℝ (x₀ ∈ X_safe 0) (Classical.propDecidable _) 0 1 := by
  classical
  have hev : {ω : ℕ → S | ∃ k ≤ 0, ω k ∉ X_safe k} = (fun ω : ℕ → S ↦ ω 0) ⁻¹' (X_safe 0)ᶜ := by
    ext ω
    simp
  rw [finiteHorizonFailureProb_def, hev, measureReal_def,
    ← Measure.map_apply (measurable_pi_apply 0) hX0.compl,
    markovChainLaw_map_eval_zero, Measure.dirac_apply' _ hX0.compl]
  by_cases hx : x₀ ∈ X_safe 0 <;> simp [hx]

/-- One-step Bellman recursion for finite-horizon failure probability: when `x₀ ∈ X_safe 0`,
`κ.finiteHorizonFailureProb X_safe (H + 1) x₀` equals the one-step `κ`-expectation of
`κ.finiteHorizonFailureProb (fun k ↦ X_safe (k + 1)) H`. -/
theorem finiteHorizonFailureProb_succ (κ : Kernel S S) [IsMarkovKernel κ]
    {X_safe : ℕ → Set S} {H : ℕ} (hX : ∀ k ≤ H + 1, MeasurableSet (X_safe k))
    {x₀ : S} (hx₀ : x₀ ∈ X_safe 0) :
    κ.finiteHorizonFailureProb X_safe (H + 1) x₀ =
      ∫ y, κ.finiteHorizonFailureProb (fun k ↦ X_safe (k + 1)) H y ∂(κ x₀) := by
  set P := markovChainLaw (Measure.dirac x₀) κ
  set E_next : Set (ℕ → S) := {ω : ℕ → S | ∃ k ≤ H, ω k ∉ X_safe (k + 1)}
  have hE_next : MeasurableSet E_next :=
    measurableSet_failureHorizonEvent fun k hk ↦ hX (k + 1) (Nat.add_le_add_right hk 1)
  have hae0 : ∀ᵐ ω ∂P, ω 0 ∈ X_safe 0 := by
    rw [ae_iff]
    have hsub : {a : ℕ → S | a 0 ∉ X_safe 0} = (fun ω : ℕ → S ↦ ω 0) ⁻¹' (X_safe 0)ᶜ := rfl
    rw [hsub, ← Measure.map_apply (measurable_pi_apply 0) (hX 0 (Nat.zero_le _)).compl,
      markovChainLaw_map_eval_zero, Measure.dirac_apply' _ (hX 0 (Nat.zero_le _)).compl]
    simp [hx₀]
  have hae_eq : {ω : ℕ → S | ∃ k ≤ H + 1, ω k ∉ X_safe k} =ᵐ[P] (shift S) ⁻¹' E_next := by
    filter_upwards [hae0] with ω hω0
    apply propext
    change (∃ k ≤ H + 1, ω k ∉ X_safe k) ↔ (∃ k ≤ H, ω (k + 1) ∉ X_safe (k + 1))
    constructor
    · rintro ⟨k, hk, hnot⟩
      cases k with
      | zero => exact absurd hω0 hnot
      | succ m => exact ⟨m, Nat.le_of_succ_le_succ hk, hnot⟩
    · rintro ⟨m, hm, hnot⟩
      exact ⟨m + 1, Nat.add_le_add_right hm 1, hnot⟩
  have hshift : P.map (shift S) = κ.markovChainKernel ∘ₘ (κ x₀) := by
    rw [← Measure.markovChainLaw_eq_comp]
    have h1 := Measure.markovChainLaw_map_shift_iterate (Measure.dirac x₀) κ 1
    simpa [P, Function.iterate_one, pow_one, Measure.dirac_bind κ.measurable] using h1
  have hmeas_shift : Measurable (shift S) := by
    simpa [Function.iterate_one] using (measurable_shift_iterate (α := S) 1)
  have hprob : P.real {ω : ℕ → S | ∃ k ≤ H + 1, ω k ∉ X_safe k} =
      (κ.markovChainKernel ∘ₘ (κ x₀)).real E_next := by
    rw [measureReal_congr hae_eq, measureReal_def, ← Measure.map_apply hmeas_shift hE_next,
      hshift, measureReal_def]
  rw [finiteHorizonFailureProb_def, hprob, measureReal_def,
    Measure.bind_apply hE_next κ.markovChainKernel.aemeasurable]
  have htoReal : (∫⁻ y, κ.markovChainKernel y E_next ∂(κ x₀)).toReal =
      ∫ y, (κ.markovChainKernel y E_next).toReal ∂(κ x₀) := by
    refine (integral_toReal (κ.markovChainKernel.measurable_coe hE_next).aemeasurable ?_).symm
    exact Filter.Eventually.of_forall fun y ↦ measure_lt_top (κ.markovChainKernel y) E_next
  rw [htoReal]
  refine integral_congr_ae (Filter.Eventually.of_forall fun y ↦ ?_)
  dsimp only
  rw [finiteHorizonFailureProb_def, measureReal_def, Kernel.markovChainKernel_apply]

/-! ### Time-varying and time-invariant stochastic barrier bounds -/

private lemma finiteHorizonFailureProb_le_timeVaryingBarrier (κ : Kernel S S) [IsMarkovKernel κ]
    {X_safe : ℕ → Set S} {H : ℕ} (hX : ∀ k ≤ H, MeasurableSet (X_safe k))
    {B : ℕ → S → ℝ} (hB_nonneg : ∀ i ≤ H, ∀ x, 0 ≤ B i x)
    (hB_unsafe : ∀ i ≤ H, ∀ x, x ∉ X_safe (H - i) → 1 ≤ B i x)
    {β : ℕ → ℝ} (hβ_nonneg : ∀ i ∈ Finset.Icc 1 H, 0 ≤ β i)
    (hB_drift : ∀ i ∈ Finset.Icc 1 H, ∀ x ∈ X_safe (H - i),
      Integrable (B (i - 1)) (κ x) ∧ ∫ y, B (i - 1) y ∂(κ x) ≤ B i x + β i) :
    ∀ k ≤ H, ∀ x,
      κ.finiteHorizonFailureProb (fun s ↦ X_safe ((H - k) + s)) k x ≤
        B k x + ∑ i ∈ Finset.Icc 1 k, β i := by
  intro k
  induction k with
  | zero =>
    intro hk x
    simp only [Finset.Icc_eq_empty_of_lt (Nat.zero_lt_one), Finset.sum_empty, add_zero]
    rw [finiteHorizonFailureProb_zero κ (by simpa using hX (H - 0) (Nat.sub_le H 0)) x]
    split_ifs with hx
    · exact hB_nonneg 0 hk x
    · exact hB_unsafe 0 hk x (by simpa using hx)
  | succ k ih =>
    intro hk x
    have hk_le : k ≤ H := Nat.le_of_succ_le hk
    have hk1_mem : k + 1 ∈ Finset.Icc 1 H := Finset.mem_Icc.mpr ⟨Nat.le_add_left 1 k, hk⟩
    by_cases hx : x ∈ X_safe (H - (k + 1))
    · have hX_shift : ∀ s ≤ k + 1, MeasurableSet (X_safe ((H - (k + 1)) + s)) := fun s hs ↦
        hX _ (by omega)
      rw [finiteHorizonFailureProb_succ κ hX_shift hx]
      have hshift_eq : (fun m ↦ X_safe ((H - (k + 1)) + (m + 1))) =
          (fun m ↦ X_safe ((H - k) + m)) := by
        funext m
        congr 1
        omega
      rw [hshift_eq]
      obtain ⟨hint_B, hdrift⟩ := hB_drift (k + 1) hk1_mem x hx
      simp only [Nat.add_sub_cancel] at hint_B hdrift
      have hint_fail : Integrable
          (κ.finiteHorizonFailureProb (fun m ↦ X_safe ((H - k) + m)) k) (κ x) := by
        refine Integrable.of_bound
          (κ.measurable_finiteHorizonFailureProb fun m hm ↦ hX _ (by omega)).aestronglyMeasurable
          1 (Filter.Eventually.of_forall fun y ↦ ?_)
        rw [Real.norm_of_nonneg (finiteHorizonFailureProb_nonneg κ _ k y)]
        exact finiteHorizonFailureProb_le_one κ _ k y
      have hint_rhs : Integrable (fun y ↦ B k y + ∑ i ∈ Finset.Icc 1 k, β i) (κ x) :=
        hint_B.add (integrable_const _)
      have hmono : ∫ y, κ.finiteHorizonFailureProb (fun m ↦ X_safe ((H - k) + m)) k y ∂(κ x) ≤
          ∫ y, (B k y + ∑ i ∈ Finset.Icc 1 k, β i) ∂(κ x) :=
        integral_mono hint_fail hint_rhs fun y ↦ ih hk_le y
      rw [integral_add hint_B (integrable_const _)] at hmono
      have hc : (∫ _ : S, (∑ i ∈ Finset.Icc 1 k, β i) ∂(κ x)) =
          ∑ i ∈ Finset.Icc 1 k, β i := by simp
      rw [hc] at hmono
      have hsum : ∑ i ∈ Finset.Icc 1 (k + 1), β i = (∑ i ∈ Finset.Icc 1 k, β i) + β (k + 1) := by
        rw [Finset.sum_Icc_succ_top (Nat.le_add_left 1 k)]
      linarith
    · have hle1 : κ.finiteHorizonFailureProb (fun s ↦ X_safe ((H - (k + 1)) + s)) (k + 1) x ≤ 1 :=
        finiteHorizonFailureProb_le_one κ _ (k + 1) x
      have hB1 : 1 ≤ B (k + 1) x := hB_unsafe (k + 1) hk x hx
      have hsum_nn : 0 ≤ ∑ i ∈ Finset.Icc 1 (k + 1), β i :=
        Finset.sum_nonneg fun i hi ↦
          hβ_nonneg i (Finset.mem_Icc.mpr ⟨(Finset.mem_Icc.mp hi).1,
            (Finset.mem_Icc.mp hi).2.trans hk⟩)
      linarith

/-- **Time-varying stochastic barrier certificate bound**: if `B : ℕ → S → ℝ` is a nonnegative
family satisfying `1 ≤ B i x` outside `X_safe (H - i)` for `0 ≤ i ≤ H` and one-step expected
drift `∫ y, B (i - 1) y ∂(κ x) ≤ B i x + β i` on `X_safe (H - i)` for `1 ≤ i ≤ H` with
`0 ≤ β i`, then from every initial state `x₀`,
`1 - min (B H x₀ + ∑ i ∈ Finset.Icc 1 H, β i) 1 ≤ κ.finiteHorizonSafetyProb X_safe H x₀`. -/
theorem finiteHorizonSafetyProb_ge_of_timeVaryingBarrier (κ : Kernel S S) [IsMarkovKernel κ]
    {X_safe : ℕ → Set S} {H : ℕ} (hX : ∀ k ≤ H, MeasurableSet (X_safe k))
    {B : ℕ → S → ℝ} (hB_nonneg : ∀ i ≤ H, ∀ x, 0 ≤ B i x)
    (hB_unsafe : ∀ i ≤ H, ∀ x, x ∉ X_safe (H - i) → 1 ≤ B i x)
    {β : ℕ → ℝ} (hβ_nonneg : ∀ i ∈ Finset.Icc 1 H, 0 ≤ β i)
    (hB_drift : ∀ i ∈ Finset.Icc 1 H, ∀ x ∈ X_safe (H - i),
      Integrable (B (i - 1)) (κ x) ∧ ∫ y, B (i - 1) y ∂(κ x) ≤ B i x + β i)
    (x₀ : S) :
    1 - min (B H x₀ + ∑ i ∈ Finset.Icc 1 H, β i) 1 ≤ κ.finiteHorizonSafetyProb X_safe H x₀ := by
  have hfail := finiteHorizonFailureProb_le_timeVaryingBarrier κ hX hB_nonneg hB_unsafe
    hβ_nonneg hB_drift H le_rfl x₀
  simp only [Nat.sub_self, zero_add] at hfail
  have hsum_one := finiteHorizonSafetyProb_add_finiteHorizonFailureProb_eq_one κ hX x₀
  have hnonneg : 0 ≤ κ.finiteHorizonSafetyProb X_safe H x₀ :=
    finiteHorizonSafetyProb_nonneg κ _ H x₀
  by_cases hle : B H x₀ + ∑ i ∈ Finset.Icc 1 H, β i ≤ 1
  · rw [min_eq_left hle]
    linarith
  · push Not at hle
    rw [min_eq_right hle.le]
    linarith

/-- Unclipped form of `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_ge_of_timeVaryingBarrier`:
`1 - (B H x₀ + ∑ i ∈ Finset.Icc 1 H, β i) ≤ κ.finiteHorizonSafetyProb X_safe H x₀`. -/
theorem finiteHorizonSafetyProb_ge_of_timeVaryingBarrier_sub (κ : Kernel S S) [IsMarkovKernel κ]
    {X_safe : ℕ → Set S} {H : ℕ} (hX : ∀ k ≤ H, MeasurableSet (X_safe k))
    {B : ℕ → S → ℝ} (hB_nonneg : ∀ i ≤ H, ∀ x, 0 ≤ B i x)
    (hB_unsafe : ∀ i ≤ H, ∀ x, x ∉ X_safe (H - i) → 1 ≤ B i x)
    {β : ℕ → ℝ} (hβ_nonneg : ∀ i ∈ Finset.Icc 1 H, 0 ≤ β i)
    (hB_drift : ∀ i ∈ Finset.Icc 1 H, ∀ x ∈ X_safe (H - i),
      Integrable (B (i - 1)) (κ x) ∧ ∫ y, B (i - 1) y ∂(κ x) ≤ B i x + β i)
    (x₀ : S) :
    1 - (B H x₀ + ∑ i ∈ Finset.Icc 1 H, β i) ≤ κ.finiteHorizonSafetyProb X_safe H x₀ := by
  have h := finiteHorizonSafetyProb_ge_of_timeVaryingBarrier κ hX hB_nonneg hB_unsafe
    hβ_nonneg hB_drift x₀
  linarith [min_le_left (B H x₀ + ∑ i ∈ Finset.Icc 1 H, β i) 1]

/-- **Time-invariant stochastic barrier certificate bound**: if `B : S → ℝ` is nonnegative,
`1 ≤ B x` for `x ∉ X_s`, and `∫ y, B y ∂(κ x) ≤ B x + β` for `x ∈ X_s` with `0 ≤ β`,
then `1 - min (B x₀ + β * H) 1 ≤ κ.finiteHorizonSafetyProb (fun _ ↦ X_s) H x₀`. -/
theorem finiteHorizonSafetyProb_const_ge_of_barrier (κ : Kernel S S) [IsMarkovKernel κ]
    {X_s : Set S} (hX : MeasurableSet X_s) {B : S → ℝ}
    (hB_nonneg : ∀ x, 0 ≤ B x) (hB_unsafe : ∀ x, x ∉ X_s → 1 ≤ B x)
    {β : ℝ} (hβ_nonneg : 0 ≤ β)
    (hB_drift : ∀ x ∈ X_s, Integrable B (κ x) ∧ ∫ y, B y ∂(κ x) ≤ B x + β)
    (H : ℕ) (x₀ : S) :
    1 - min (B x₀ + β * H) 1 ≤ κ.finiteHorizonSafetyProb (fun _ ↦ X_s) H x₀ := by
  have h := finiteHorizonSafetyProb_ge_of_timeVaryingBarrier κ (H := H) (fun _ _ ↦ hX)
    (fun _ _ ↦ hB_nonneg) (fun _ _ ↦ hB_unsafe)
    (fun _ _ ↦ hβ_nonneg) (fun _ _ ↦ hB_drift) x₀
  simpa [Nat.card_Icc, mul_comm] using h

/-- Unclipped form of `ProbabilityTheory.Kernel.finiteHorizonSafetyProb_const_ge_of_barrier`:
`1 - (B x₀ + β * H) ≤ κ.finiteHorizonSafetyProb (fun _ ↦ X_s) H x₀`. -/
theorem finiteHorizonSafetyProb_const_ge_of_barrier_sub (κ : Kernel S S) [IsMarkovKernel κ]
    {X_s : Set S} (hX : MeasurableSet X_s) {B : S → ℝ}
    (hB_nonneg : ∀ x, 0 ≤ B x) (hB_unsafe : ∀ x, x ∉ X_s → 1 ≤ B x)
    {β : ℝ} (hβ_nonneg : 0 ≤ β)
    (hB_drift : ∀ x ∈ X_s, Integrable B (κ x) ∧ ∫ y, B y ∂(κ x) ≤ B x + β)
    (H : ℕ) (x₀ : S) :
    1 - (B x₀ + β * H) ≤ κ.finiteHorizonSafetyProb (fun _ ↦ X_s) H x₀ := by
  have h := finiteHorizonSafetyProb_const_ge_of_barrier κ hX hB_nonneg hB_unsafe
    hβ_nonneg hB_drift H x₀
  linarith [min_le_left (B x₀ + β * H) 1]

end FiniteHorizonSafety

end ProbabilityTheory.Kernel

namespace ProbabilityTheory

/-! ### Base-case and sharpness witnesses on `Bool` -/

private noncomputable def boolAbsorbingSafeKernel : Kernel Bool Bool :=
  Kernel.deterministic (fun b ↦ b) measurable_id

private instance instIsMarkovKernelBoolAbsorbingSafeKernel :
    IsMarkovKernel boolAbsorbingSafeKernel :=
  inferInstanceAs (IsMarkovKernel (Kernel.deterministic _ _))

/-- **Base-case witness on `Bool`**: for the identity Markov chain on `Bool` with safe set
`{true}`, the indicator barrier `B true = 0, B false = 1` with `β = 0` certifies safety
probability `1` over every finite horizon `H`. -/
theorem exists_bool_finiteHorizonSafetyProb_eq_one_of_zero_barrier (H : ℕ) :
    ∃ (κ : Kernel Bool Bool) (_ : IsMarkovKernel κ) (B : Bool → ℝ),
      (∀ x, 0 ≤ B x) ∧ (∀ x, x ∉ ({true} : Set Bool) → 1 ≤ B x) ∧
      (∀ x ∈ ({true} : Set Bool), Integrable B (κ x) ∧ ∫ y, B y ∂(κ x) ≤ B x + 0) ∧
      κ.finiteHorizonSafetyProb (fun _ ↦ ({true} : Set Bool)) H true = 1 := by
  let B : Bool → ℝ := fun b ↦ if b then 0 else 1
  refine ⟨boolAbsorbingSafeKernel, instIsMarkovKernelBoolAbsorbingSafeKernel, B,
    fun b ↦ by cases b <;> simp [B],
    fun b hb ↦ by cases b <;> simp [B] at hb ⊢, fun b hb ↦ ?_, ?_⟩
  · simp only [Set.mem_singleton_iff] at hb
    subst hb
    refine ⟨Integrable.of_finite, ?_⟩
    simp [boolAbsorbingSafeKernel, Kernel.deterministic_apply, B]
  · refine le_antisymm (Kernel.finiteHorizonSafetyProb_le_one _ _ H true) ?_
    have hge := Kernel.finiteHorizonSafetyProb_const_ge_of_barrier boolAbsorbingSafeKernel
      (measurableSet_singleton true) (B := B)
      (fun b ↦ by cases b <;> simp [B]) (fun b hb ↦ by cases b <;> simp [B] at hb ⊢)
      le_rfl (fun b hb ↦ by
        simp only [Set.mem_singleton_iff] at hb
        subst hb
        exact ⟨Integrable.of_finite, by
          simp [boolAbsorbingSafeKernel, Kernel.deterministic_apply, B]⟩)
      H true
    simpa [B] using hge

/-- **Sharpness witness on `Bool`**: dropping the unsafe-set lower bound `1 ≤ B x` for `x ∉ X_s`
invalidates the stochastic barrier safety bound, as `B ≡ 0` and `β = 0` satisfy every remaining
condition while the finite-horizon safety probability from `false` is `0`. -/
theorem exists_bool_not_finiteHorizonSafetyProb_ge_without_unsafe_bound (H : ℕ) :
    ∃ (κ : Kernel Bool Bool) (_ : IsMarkovKernel κ) (B : Bool → ℝ),
      (∀ x, 0 ≤ B x) ∧ B false ≤ 0 ∧
      (∀ x ∈ ({true} : Set Bool), Integrable B (κ x) ∧ ∫ y, B y ∂(κ x) ≤ B x + 0) ∧
      κ.finiteHorizonSafetyProb (fun _ ↦ ({true} : Set Bool)) H false = 0 := by
  refine ⟨boolAbsorbingSafeKernel, instIsMarkovKernelBoolAbsorbingSafeKernel, fun _ ↦ 0,
    fun _ ↦ le_rfl, le_rfl, fun _ _ ↦ ⟨integrable_zero _ _ _, by simp⟩, ?_⟩
  have hsum := Kernel.finiteHorizonSafetyProb_add_finiteHorizonFailureProb_eq_one
    boolAbsorbingSafeKernel (H := H) (fun _ _ ↦ measurableSet_singleton true) false
  have hfail_ge : 1 ≤ boolAbsorbingSafeKernel.finiteHorizonFailureProb
      (fun _ ↦ ({true} : Set Bool)) H false := by
    have h0 := boolAbsorbingSafeKernel.finiteHorizonFailureProb_zero
      (X_safe := fun _ ↦ ({true} : Set Bool)) (measurableSet_singleton true) false
    simp only [Set.mem_singleton_iff, Bool.false_eq_true, ↓reduceIte] at h0
    rw [← h0, Kernel.finiteHorizonFailureProb_def, Kernel.finiteHorizonFailureProb_def]
    refine measureReal_mono (fun ω hω ↦ ?_)
    simp only [Set.mem_ofPred_eq, Nat.le_zero] at hω ⊢
    obtain ⟨k, rfl, hk⟩ := hω
    exact ⟨0, Nat.zero_le H, hk⟩
  have hnn := Kernel.finiteHorizonSafetyProb_nonneg boolAbsorbingSafeKernel
    (fun _ ↦ ({true} : Set Bool)) H false
  linarith

end ProbabilityTheory
