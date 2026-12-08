/-
Copyright (c) 2026 The PaperLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: The PaperLib contributors
-/
/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use the 4.33 import path for the real numbers. -/
module

public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Algebra.Order.Archimedean.Real.Basic
public import Mathlib.Data.Real.Basic
public import Mathlib.Data.Fin.VecNotation
public import Mathlib.Data.Finset.Fold
public import Mathlib.Data.Fintype.BigOperators

import Mathlib.Algebra.BigOperators.Fin
import Mathlib.Algebra.BigOperators.Intervals
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Algebra.Order.BigOperators.Ring.Finset
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Order.Interval.Finset.Nat
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring

/-!
# Discrete Hardy Inequalities and Spectral-Gap Bounds for Birth-and-Death Chains

On the finite linearly ordered state space `Fin (n + 1)`, a reversible nearest-neighbor
birth-and-death chain is specified by state weights `p : Fin (n + 1) → ℝ` and edge conductances
`b : Fin n → ℝ`, where `b ℓ` represents the symmetric conductance across the undirected edge
`(ℓ, ℓ + 1)` (matching standard `1`-indexed edge rates `b̃_m = b ⟨m - 1, _⟩` on `(m - 1, m)` for
`1 ≤ m ≤ n` without boundary junk values).

This module proves Miclo's one-sided upper and lower discrete Hardy inequalities anchored at an
arbitrary reference state `i : Fin (n + 1)`, deduces the global Poincaré variance bound with
constant `4 * birthDeathHardyConst p b i`, constructs extremal series-resistance test functions
establishing complementary variational upper bounds, and derives two-sided bounds on the
variational spectral gap `birthDeathGap p b` (matching within a universal factor of `8` at any
median of `p`), all proved under standard Lean axioms.

## Main declarations

* `ProbabilityTheory.intervalMassIcc`: closed-interval weight sum `p([a, c])` on `Fin (n + 1)`.
* `ProbabilityTheory.birthDeathHardyPlus`, `ProbabilityTheory.birthDeathHardyMinus`,
  `ProbabilityTheory.birthDeathHardyConst`: upper, lower, and two-sided discrete Hardy constants
  anchored at `i : Fin (n + 1)`.
* `ProbabilityTheory.birthDeathDirichlet`, `ProbabilityTheory.birthDeathVar`,
  `ProbabilityTheory.birthDeathGap`: nearest-neighbor Dirichlet energy, `p`-variance, and
  variational Poincaré spectral gap.
* `ProbabilityTheory.birthDeath_upper_hardy_inequality`,
  `ProbabilityTheory.birthDeath_lower_hardy_inequality`: one-sided discrete Hardy inequalities
  with universal factor `4`.
* `ProbabilityTheory.birthDeathVar_le_four_mul_hardyConst_mul_dirichlet`: Poincaré variance
  inequality `birthDeathVar p f ≤ 4 * birthDeathHardyConst p b i * birthDeathDirichlet b f`.
* `ProbabilityTheory.exists_birthDeathDirichlet_mul_hardyPlus_le_var`,
  `ProbabilityTheory.exists_birthDeathDirichlet_mul_hardyMinus_le_var`: extremal resistance
  test-function upper bounds.
* `ProbabilityTheory.one_div_four_mul_hardyConst_le_birthDeathGap`,
  `ProbabilityTheory.birthDeath_poincareGap_bounds`,
  `ProbabilityTheory.birthDeath_poincareGap_median_bounds`,
  `ProbabilityTheory.exists_birthDeath_median`: two-sided spectral-gap bounds and universal
  factor-`8` median characterization.
* `ProbabilityTheory.birthDeathGap_fin_two`, `ProbabilityTheory.birthDeathGap_twoState_half`,
  `ProbabilityTheory.birthDeathGap_twoState_unit`,
  `ProbabilityTheory.birthDeath_threeState_interior_witness`: exact `Fin 2` formula, median
  upper-bound sharpness witnesses, and `Fin 3` interior witness.
-/

public section

open scoped BigOperators

namespace ProbabilityTheory

/-! ### 1. Interval masses and discrete Hardy constants -/

/-- Closed-interval state weight sum `p([a, c]) = ∑_{j : a ≤ j ≤ c} p j` on `Fin (n + 1)`. -/
def intervalMassIcc {n : ℕ} (p : Fin (n + 1) → ℝ) (a c : ℕ) : ℝ :=
  ∑ j : Fin (n + 1), if a ≤ j.1 ∧ j.1 ≤ c then p j else 0

theorem intervalMassIcc_def {n : ℕ} (p : Fin (n + 1) → ℝ) (a c : ℕ) :
    intervalMassIcc p a c = ∑ j : Fin (n + 1), if a ≤ j.1 ∧ j.1 ≤ c then p j else 0 := by
  rfl

theorem intervalMassIcc_zero_left {n : ℕ} (p : Fin (n + 1) → ℝ) (k : Fin (n + 1)) :
    intervalMassIcc p 0 k.1 = ∑ j : Fin (n + 1), if j ≤ k then p j else 0 := by
  simp [intervalMassIcc]

theorem intervalMassIcc_last_right {n : ℕ} (p : Fin (n + 1) → ℝ) (k : Fin (n + 1)) :
    intervalMassIcc p k.1 n = ∑ j : Fin (n + 1), if k ≤ j then p j else 0 := by
  rw [intervalMassIcc_def]
  refine Finset.sum_congr rfl fun j _ ↦ ?_
  have hj : j.1 ≤ n := Nat.lt_succ_iff.mp j.2
  simp [hj]

@[simp]
theorem intervalMassIcc_zero_last {n : ℕ} (p : Fin (n + 1) → ℝ) :
    intervalMassIcc p 0 n = ∑ j : Fin (n + 1), p j := by
  rw [intervalMassIcc_def]
  refine Finset.sum_congr rfl fun j _ ↦ ?_
  have hj : j.1 ≤ n := Nat.lt_succ_iff.mp j.2
  simp [hj]

@[simp]
theorem intervalMassIcc_self {n : ℕ} (p : Fin (n + 1) → ℝ) (k : Fin (n + 1)) :
    intervalMassIcc p k.1 k.1 = p k := by
  rw [intervalMassIcc_def, Finset.sum_eq_single k]
  · simp
  · intro j _ hjk
    have : j.1 ≠ k.1 := fun h ↦ hjk (Fin.ext h)
    split_ifs <;> [omega; rfl]
  · simp

theorem intervalMassIcc_eq_zero_of_gt {n : ℕ} (p : Fin (n + 1) → ℝ) {a c : ℕ} (h : c < a) :
    intervalMassIcc p a c = 0 := by
  rw [intervalMassIcc_def]
  refine Finset.sum_eq_zero fun j _ ↦ ?_
  split_ifs <;> [omega; rfl]

theorem intervalMassIcc_nonneg {n : ℕ} {p : Fin (n + 1) → ℝ} (hp : ∀ j, 0 ≤ p j) (a c : ℕ) :
    0 ≤ intervalMassIcc p a c := by
  rw [intervalMassIcc_def]
  exact Finset.sum_nonneg fun j _ ↦ by split_ifs <;> [exact hp j; exact le_rfl]

theorem intervalMassIcc_mono {n : ℕ} {p : Fin (n + 1) → ℝ} (hp : ∀ j, 0 ≤ p j)
    {a₁ c₁ a₂ c₂ : ℕ} (ha : a₂ ≤ a₁) (hc : c₁ ≤ c₂) :
    intervalMassIcc p a₁ c₁ ≤ intervalMassIcc p a₂ c₂ := by
  rw [intervalMassIcc_def, intervalMassIcc_def]
  refine Finset.sum_le_sum fun j _ ↦ ?_
  split_ifs <;> [exact le_rfl; omega; exact hp j; exact le_rfl]

/-- Upper discrete Hardy constant anchored at `i : Fin (n + 1)`, with `0`-indexed edge
conductances `b ℓ` on `(ℓ, ℓ + 1)` (`0 ≤ ℓ < n`), equal to `0` when `i.1 = n` and otherwise the
maximum over `k > i` of `p([k, n]) * ∑_{i ≤ ℓ < k} (b ℓ)⁻¹`. -/
noncomputable def birthDeathHardyPlus {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) : ℝ :=
  (Finset.univ.filter fun k : Fin (n + 1) ↦ i < k).fold max 0 fun k ↦
    (∑ j : Fin (n + 1), if k ≤ j then p j else 0) *
      (∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < k.1 then (b ℓ)⁻¹ else 0)

/-- Lower discrete Hardy constant anchored at `i : Fin (n + 1)`, equal to `0` when `i = 0` and
otherwise the maximum over `k < i` of `p([0, k]) * ∑_{k ≤ ℓ < i} (b ℓ)⁻¹`. -/
noncomputable def birthDeathHardyMinus {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) : ℝ :=
  (Finset.univ.filter fun k : Fin (n + 1) ↦ k < i).fold max 0 fun k ↦
    (∑ j : Fin (n + 1), if j ≤ k then p j else 0) *
      (∑ ℓ : Fin n, if k.1 ≤ ℓ.1 ∧ ℓ.1 < i.1 then (b ℓ)⁻¹ else 0)

/-- Two-sided discrete Hardy constant `max (B_+ i) (B_- i)` anchored at `i : Fin (n + 1)`. -/
noncomputable def birthDeathHardyConst {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) : ℝ :=
  max (birthDeathHardyPlus p b i) (birthDeathHardyMinus p b i)

theorem birthDeathHardyPlus_def {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) :
    birthDeathHardyPlus p b i =
      (Finset.univ.filter fun k : Fin (n + 1) ↦ i < k).fold max 0 fun k ↦
        (∑ j : Fin (n + 1), if k ≤ j then p j else 0) *
          (∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < k.1 then (b ℓ)⁻¹ else 0) := by
  rfl

theorem birthDeathHardyMinus_def {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) :
    birthDeathHardyMinus p b i =
      (Finset.univ.filter fun k : Fin (n + 1) ↦ k < i).fold max 0 fun k ↦
        (∑ j : Fin (n + 1), if j ≤ k then p j else 0) *
          (∑ ℓ : Fin n, if k.1 ≤ ℓ.1 ∧ ℓ.1 < i.1 then (b ℓ)⁻¹ else 0) := by
  rfl

theorem birthDeathHardyConst_def {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) :
    birthDeathHardyConst p b i =
      max (birthDeathHardyPlus p b i) (birthDeathHardyMinus p b i) := by
  rfl

theorem birthDeathHardyPlus_nonneg {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) : 0 ≤ birthDeathHardyPlus p b i := by
  rw [birthDeathHardyPlus_def]
  exact (Finset.le_fold_max 0).mpr (Or.inl le_rfl)

theorem birthDeathHardyMinus_nonneg {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) : 0 ≤ birthDeathHardyMinus p b i := by
  rw [birthDeathHardyMinus_def]
  exact (Finset.le_fold_max 0).mpr (Or.inl le_rfl)

theorem birthDeathHardyConst_nonneg {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) : 0 ≤ birthDeathHardyConst p b i := by
  rw [birthDeathHardyConst_def]
  exact le_max_of_le_left (birthDeathHardyPlus_nonneg p b i)

theorem le_birthDeathHardyPlus {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    {i k : Fin (n + 1)} (hik : i < k) :
    (∑ j : Fin (n + 1), if k ≤ j then p j else 0) *
        (∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < k.1 then (b ℓ)⁻¹ else 0) ≤
      birthDeathHardyPlus p b i := by
  rw [birthDeathHardyPlus_def]
  exact (Finset.le_fold_max _).mpr
    (Or.inr ⟨k, Finset.mem_filter.mpr ⟨Finset.mem_univ k, hik⟩, le_rfl⟩)

theorem le_birthDeathHardyMinus {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    {i k : Fin (n + 1)} (hki : k < i) :
    (∑ j : Fin (n + 1), if j ≤ k then p j else 0) *
        (∑ ℓ : Fin n, if k.1 ≤ ℓ.1 ∧ ℓ.1 < i.1 then (b ℓ)⁻¹ else 0) ≤
      birthDeathHardyMinus p b i := by
  rw [birthDeathHardyMinus_def]
  exact (Finset.le_fold_max _).mpr
    (Or.inr ⟨k, Finset.mem_filter.mpr ⟨Finset.mem_univ k, hki⟩, le_rfl⟩)

theorem birthDeathHardyPlus_eq_zero_of_val_eq {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    {i : Fin (n + 1)} (hi : i.1 = n) : birthDeathHardyPlus p b i = 0 := by
  have hempty : (Finset.univ.filter fun k : Fin (n + 1) ↦ i < k) = ∅ := by
    rw [Finset.filter_eq_empty_iff]
    intro k _
    rw [Fin.lt_def]
    omega
  simp [birthDeathHardyPlus, hempty]

@[simp]
theorem birthDeathHardyPlus_last {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ) :
    birthDeathHardyPlus p b (Fin.last n) = 0 :=
  birthDeathHardyPlus_eq_zero_of_val_eq p b rfl

@[simp]
theorem birthDeathHardyMinus_zero {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ) :
    birthDeathHardyMinus p b 0 = 0 := by
  simp [birthDeathHardyMinus]

/-- Order-reversal duality identifying the lower Hardy constant at `i` with the upper Hardy
constant of the reversed chain `(p ∘ Fin.rev, b ∘ Fin.rev)` at `i.rev`. -/
theorem birthDeathHardyMinus_eq_hardyPlus_rev {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) :
    birthDeathHardyMinus p b i =
      birthDeathHardyPlus (fun j ↦ p j.rev) (fun ℓ ↦ b ℓ.rev) i.rev := by
  have hterm : ∀ k : Fin (n + 1),
      (∑ j : Fin (n + 1), if j ≤ k then p j else 0) *
          (∑ ℓ : Fin n, if k.1 ≤ ℓ.1 ∧ ℓ.1 < i.1 then (b ℓ)⁻¹ else 0) =
        (∑ j' : Fin (n + 1), if k.rev ≤ j' then p j'.rev else 0) *
          (∑ ℓ' : Fin n, if i.rev.1 ≤ ℓ'.1 ∧ ℓ'.1 < k.rev.1 then (b ℓ'.rev)⁻¹ else 0) := by
    intro k
    congr 1
    · refine Fintype.sum_equiv Fin.revPerm _ _ fun j ↦ ?_
      simp [Fin.revPerm_apply, Fin.rev_le_rev]
    · refine Fintype.sum_equiv Fin.revPerm _ _ fun ℓ ↦ ?_
      have hcond : (k.1 ≤ ℓ.1 ∧ ℓ.1 < i.1) ↔ (i.rev.1 ≤ ℓ.rev.1 ∧ ℓ.rev.1 < k.rev.1) := by
        have := ℓ.2; have := i.2; have := k.2
        simp only [Fin.val_rev]; omega
      simp [Fin.revPerm_apply, hcond]
  apply le_antisymm
  · rw [birthDeathHardyMinus_def]
    refine (Finset.fold_max_le _).mpr ⟨birthDeathHardyPlus_nonneg _ _ _, fun k hk ↦ ?_⟩
    rw [hterm k]
    exact le_birthDeathHardyPlus _ _ (Fin.rev_lt_rev.mpr (Finset.mem_filter.mp hk).2)
  · rw [birthDeathHardyPlus_def]
    refine (Finset.fold_max_le _).mpr ⟨birthDeathHardyMinus_nonneg _ _ _, fun k' hk' ↦ ?_⟩
    have hk : k'.rev < i := by
      simpa [Fin.rev_rev] using Fin.rev_lt_rev.mpr (Finset.mem_filter.mp hk').2
    have hEq := (hterm k'.rev).symm
    simp only [Fin.rev_rev] at hEq
    rw [hEq]
    exact le_birthDeathHardyMinus _ _ hk

theorem birthDeathHardyPlus_eq_hardyMinus_rev {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ)
    (i : Fin (n + 1)) :
    birthDeathHardyPlus p b i =
      birthDeathHardyMinus (fun j ↦ p j.rev) (fun ℓ ↦ b ℓ.rev) i.rev := by
  have hrevp : (fun j : Fin (n + 1) ↦ p j.rev.rev) = p := funext fun j ↦ by simp
  have hrevb : (fun ℓ : Fin n ↦ b ℓ.rev.rev) = b := funext fun ℓ ↦ by simp
  have h := (birthDeathHardyMinus_eq_hardyPlus_rev (fun j ↦ p j.rev) (fun ℓ ↦ b ℓ.rev) i.rev).symm
  rwa [hrevp, hrevb, Fin.rev_rev] at h

/-- Monotonicity of `birthDeathHardyPlus`: shifting the anchor `i` upward shrinks the upper
Hardy constant. -/
theorem birthDeathHardyPlus_anti_index {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 ≤ p j) (hb : ∀ ℓ, 0 < b ℓ) {i₁ i₂ : Fin (n + 1)} (hi : i₁ ≤ i₂) :
    birthDeathHardyPlus p b i₂ ≤ birthDeathHardyPlus p b i₁ := by
  rw [birthDeathHardyPlus_def]
  refine (Finset.fold_max_le _).mpr ⟨birthDeathHardyPlus_nonneg p b i₁, fun k hk ↦ ?_⟩
  refine le_trans ?_ (le_birthDeathHardyPlus p b (lt_of_le_of_lt hi (Finset.mem_filter.mp hk).2))
  refine mul_le_mul_of_nonneg_left ?_
    (Finset.sum_nonneg fun j _ ↦ by split_ifs <;> [exact hp j; exact le_rfl])
  refine Finset.sum_le_sum fun ℓ _ ↦ ?_
  have hi' : i₁.1 ≤ i₂.1 := Fin.le_def.mp hi
  split_ifs <;> [exact le_rfl; omega; exact inv_nonneg.mpr (hb ℓ).le; exact le_rfl]

/-- Monotonicity of `birthDeathHardyMinus`: shifting the anchor `i` upward enlarges the lower
Hardy constant. -/
theorem birthDeathHardyMinus_mono_index {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 ≤ p j) (hb : ∀ ℓ, 0 < b ℓ) {i₁ i₂ : Fin (n + 1)} (hi : i₁ ≤ i₂) :
    birthDeathHardyMinus p b i₁ ≤ birthDeathHardyMinus p b i₂ := by
  rw [birthDeathHardyMinus_eq_hardyPlus_rev p b i₁,
    birthDeathHardyMinus_eq_hardyPlus_rev p b i₂]
  exact birthDeathHardyPlus_anti_index (fun j ↦ hp j.rev) (fun ℓ ↦ hb ℓ.rev)
    (Fin.rev_le_rev.mpr hi)

/-- When `i.1 < n`, `p > 0`, and `b > 0`, `birthDeathHardyPlus p b i` is strictly positive. -/
theorem birthDeathHardyPlus_pos {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 < p j) (hb : ∀ ℓ, 0 < b ℓ) {i : Fin (n + 1)} (hi : i.1 < n) :
    0 < birthDeathHardyPlus p b i := by
  let k : Fin (n + 1) := ⟨i.1 + 1, by omega⟩
  have hik : i < k := by rw [Fin.lt_def]; simp [k]
  refine lt_of_lt_of_le (mul_pos ?_ ?_) (le_birthDeathHardyPlus p b hik)
  · refine lt_of_lt_of_le (hp k) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun j _ ↦ by split_ifs <;> [exact (hp j).le; exact le_rfl]) (Finset.mem_univ k))
    simp
  · let ℓ₀ : Fin n := ⟨i.1, hi⟩
    refine lt_of_lt_of_le (inv_pos.mpr (hb ℓ₀)) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun ℓ _ ↦ by split_ifs <;> [exact inv_nonneg.mpr (hb ℓ).le; exact le_rfl])
      (Finset.mem_univ ℓ₀))
    simp [ℓ₀, k]

/-- When `0 < i.1`, `p > 0`, and `b > 0`, `birthDeathHardyMinus p b i` is strictly positive. -/
theorem birthDeathHardyMinus_pos {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 < p j) (hb : ∀ ℓ, 0 < b ℓ) {i : Fin (n + 1)} (hi : 0 < i.1) :
    0 < birthDeathHardyMinus p b i := by
  rw [birthDeathHardyMinus_eq_hardyPlus_rev]
  refine birthDeathHardyPlus_pos (fun j ↦ hp j.rev) (fun ℓ ↦ hb ℓ.rev) ?_
  have := i.2; simp only [Fin.val_rev]; omega

/-- On any nontrivial chain (`1 ≤ n`) with `p > 0` and `b > 0`, the two-sided Hardy constant
`birthDeathHardyConst p b i` is strictly positive at every state `i : Fin (n + 1)`. -/
theorem birthDeathHardyConst_pos {n : ℕ} (hn : 1 ≤ n) {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 < p j) (hb : ∀ ℓ, 0 < b ℓ) (i : Fin (n + 1)) :
    0 < birthDeathHardyConst p b i := by
  rw [birthDeathHardyConst_def]
  by_cases hi : i.1 < n
  · exact lt_of_lt_of_le (birthDeathHardyPlus_pos hp hb hi) (le_max_left _ _)
  · have hi_pos : 0 < i.1 := by have := i.2; omega
    exact lt_of_lt_of_le (birthDeathHardyMinus_pos hp hb hi_pos) (le_max_right _ _)

/-- Attainment of `birthDeathHardyPlus p b i` at an index `k > i` when `i.1 < n`, `p ≥ 0`, and
`b > 0`. -/
theorem exists_eq_birthDeathHardyPlus {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 ≤ p j) (hb : ∀ ℓ, 0 < b ℓ) {i : Fin (n + 1)} (hi : i.1 < n) :
    ∃ k : Fin (n + 1), i < k ∧
      (∑ j : Fin (n + 1), if k ≤ j then p j else 0) *
        (∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < k.1 then (b ℓ)⁻¹ else 0) =
        birthDeathHardyPlus p b i := by
  let s := Finset.univ.filter fun k : Fin (n + 1) ↦ i < k
  let g : Fin (n + 1) → ℝ := fun k ↦
    (∑ j : Fin (n + 1), if k ≤ j then p j else 0) *
      (∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < k.1 then (b ℓ)⁻¹ else 0)
  have hs : s.Nonempty := ⟨⟨i.1 + 1, by omega⟩,
    Finset.mem_filter.mpr ⟨Finset.mem_univ _, by rw [Fin.lt_def]; simp⟩⟩
  obtain ⟨k, hks, hsup⟩ := Finset.exists_mem_eq_sup' hs g
  have hk0 : 0 ≤ g k := mul_nonneg
    (Finset.sum_nonneg fun j _ ↦ by split_ifs <;> [exact hp j; exact le_rfl])
    (Finset.sum_nonneg fun ℓ _ ↦ by split_ifs <;> [exact inv_nonneg.mpr (hb ℓ).le; exact le_rfl])
  have hle : birthDeathHardyPlus p b i ≤ g k := by
    rw [birthDeathHardyPlus_def]
    refine (Finset.fold_max_le _).mpr ⟨hk0, fun m hm ↦ ?_⟩
    rw [← hsup]
    exact Finset.le_sup' g hm
  have hik : i < k := (Finset.mem_filter.mp hks).2
  exact ⟨k, hik, le_antisymm (le_birthDeathHardyPlus p b hik) hle⟩

/-! ### 2. Birth-and-death Dirichlet energy and variance -/

/-- Nearest-neighbor birth-and-death Dirichlet energy
`∑ ℓ : Fin n, b ℓ * (f (ℓ + 1) - f ℓ)^2`. -/
def birthDeathDirichlet {n : ℕ} (b : Fin n → ℝ) (f : Fin (n + 1) → ℝ) : ℝ :=
  ∑ ℓ : Fin n, b ℓ * (f ⟨ℓ.1 + 1, by omega⟩ - f ⟨ℓ.1, by omega⟩) ^ 2

/-- Stationary variance `∑ j, p j * (f j - ∑ k, p k * f k)^2` on `Fin (n + 1)`. -/
def birthDeathVar {n : ℕ} (p : Fin (n + 1) → ℝ) (f : Fin (n + 1) → ℝ) : ℝ :=
  ∑ j : Fin (n + 1), p j * (f j - ∑ k : Fin (n + 1), p k * f k) ^ 2

theorem birthDeathDirichlet_def {n : ℕ} (b : Fin n → ℝ) (f : Fin (n + 1) → ℝ) :
    birthDeathDirichlet b f =
      ∑ ℓ : Fin n, b ℓ * (f ⟨ℓ.1 + 1, by omega⟩ - f ⟨ℓ.1, by omega⟩) ^ 2 := by
  rfl

theorem birthDeathVar_def {n : ℕ} (p : Fin (n + 1) → ℝ) (f : Fin (n + 1) → ℝ) :
    birthDeathVar p f = ∑ j : Fin (n + 1), p j * (f j - ∑ k : Fin (n + 1), p k * f k) ^ 2 := by
  rfl

theorem birthDeathDirichlet_nonneg {n : ℕ} {b : Fin n → ℝ} (hb : ∀ ℓ, 0 ≤ b ℓ)
    (f : Fin (n + 1) → ℝ) : 0 ≤ birthDeathDirichlet b f := by
  rw [birthDeathDirichlet_def]
  exact Finset.sum_nonneg fun ℓ _ ↦ mul_nonneg (hb ℓ) (sq_nonneg _)

theorem birthDeathVar_nonneg {n : ℕ} {p : Fin (n + 1) → ℝ} (hp : ∀ j, 0 ≤ p j)
    (f : Fin (n + 1) → ℝ) : 0 ≤ birthDeathVar p f := by
  rw [birthDeathVar_def]
  exact Finset.sum_nonneg fun j _ ↦ mul_nonneg (hp j) (sq_nonneg _)

@[simp]
theorem birthDeathDirichlet_const {n : ℕ} (b : Fin n → ℝ) (c : ℝ) :
    birthDeathDirichlet b (fun _ ↦ c) = 0 := by
  simp [birthDeathDirichlet]

@[simp]
theorem birthDeathDirichlet_sub_const {n : ℕ} (b : Fin n → ℝ) (f : Fin (n + 1) → ℝ) (c : ℝ) :
    birthDeathDirichlet b (fun j ↦ f j - c) = birthDeathDirichlet b f := by
  rw [birthDeathDirichlet_def, birthDeathDirichlet_def]
  refine Finset.sum_congr rfl fun ℓ _ ↦ ?_
  ring

theorem birthDeathDirichlet_rev {n : ℕ} (b : Fin n → ℝ) (f : Fin (n + 1) → ℝ) :
    birthDeathDirichlet (fun ℓ ↦ b ℓ.rev) (fun j ↦ f j.rev) = birthDeathDirichlet b f := by
  rw [birthDeathDirichlet_def, birthDeathDirichlet_def]
  refine (Fintype.sum_equiv Fin.revPerm _ _ fun ℓ' ↦ ?_).symm
  have hℓ' : ℓ'.1 < n := ℓ'.2
  have h₁ : (⟨(Fin.revPerm ℓ').1 + 1, by omega⟩ : Fin (n + 1)).rev = ⟨ℓ'.1, by omega⟩ := by
    ext; simp only [Fin.revPerm_apply, Fin.val_rev]; omega
  have h₀ : (⟨(Fin.revPerm ℓ').1, by omega⟩ : Fin (n + 1)).rev = ⟨ℓ'.1 + 1, by omega⟩ := by
    ext; simp only [Fin.revPerm_apply, Fin.val_rev]; omega
  rw [h₁, h₀]
  simp only [Fin.revPerm_apply, Fin.rev_rev]
  ring

theorem birthDeathVar_rev {n : ℕ} (p : Fin (n + 1) → ℝ) (f : Fin (n + 1) → ℝ) :
    birthDeathVar (fun j ↦ p j.rev) (fun j ↦ f j.rev) = birthDeathVar p f := by
  have hmean : (∑ k : Fin (n + 1), p k.rev * f k.rev) = ∑ k : Fin (n + 1), p k * f k :=
    Fintype.sum_equiv Fin.revPerm _ _ fun k ↦ by simp [Fin.revPerm_apply]
  rw [birthDeathVar_def, birthDeathVar_def, hmean]
  exact Fintype.sum_equiv Fin.revPerm _ _ fun j ↦ by simp [Fin.revPerm_apply]

/-- Bias-variance decomposition `∑ j, p j * (f j - c)^2 = Var_p(f) + (E_p[f] - c)^2` when
`∑ j, p j = 1`. -/
theorem sum_mul_sq_sub_eq_birthDeathVar_add {n : ℕ} {p : Fin (n + 1) → ℝ}
    (hsum : ∑ j : Fin (n + 1), p j = 1) (f : Fin (n + 1) → ℝ) (c : ℝ) :
    (∑ j : Fin (n + 1), p j * (f j - c) ^ 2) =
      birthDeathVar p f + (∑ k : Fin (n + 1), p k * f k - c) ^ 2 := by
  let μ := ∑ k : Fin (n + 1), p k * f k
  have hcent : ∑ j : Fin (n + 1), p j * (f j - μ) = 0 := by
    have : ∑ j : Fin (n + 1), p j * (f j - μ) =
        (∑ j : Fin (n + 1), p j * f j) - (∑ j : Fin (n + 1), p j) * μ := by
      simp [mul_sub, Finset.sum_sub_distrib, ← Finset.sum_mul]
    rw [this, hsum]; dsimp [μ]; ring
  calc
    (∑ j : Fin (n + 1), p j * (f j - c) ^ 2)
        = ∑ j : Fin (n + 1),
            (p j * (f j - μ) ^ 2 + 2 * (μ - c) * (p j * (f j - μ)) + (μ - c) ^ 2 * p j) :=
          Finset.sum_congr rfl fun j _ ↦ by ring
    _ = birthDeathVar p f + 2 * (μ - c) * (∑ j : Fin (n + 1), p j * (f j - μ)) +
          (μ - c) ^ 2 * ∑ j : Fin (n + 1), p j := by
          simp [birthDeathVar, μ, Finset.sum_add_distrib, ← Finset.mul_sum]
    _ = birthDeathVar p f + (μ - c) ^ 2 := by rw [hcent, hsum]; ring

/-- Variational characterization `birthDeathVar p f ≤ ∑ j, p j * (f j - c)^2` for any scalar
shift `c : ℝ` when `∑ j, p j = 1`. -/
theorem birthDeathVar_le_sum_sq_sub {n : ℕ} {p : Fin (n + 1) → ℝ}
    (hsum : ∑ j : Fin (n + 1), p j = 1) (f : Fin (n + 1) → ℝ) (c : ℝ) :
    birthDeathVar p f ≤ ∑ j : Fin (n + 1), p j * (f j - c) ^ 2 := by
  rw [sum_mul_sq_sub_eq_birthDeathVar_add hsum f c]
  linarith [sq_nonneg (∑ k : Fin (n + 1), p k * f k - c)]

/-- Pairwise square-difference representation
`birthDeathVar p f = (1 / 2) * ∑ j, ∑ k, p j * p k * (f j - f k)^2` when `∑ j, p j = 1`. -/
theorem birthDeathVar_eq_half_sum_sq_sub {n : ℕ} {p : Fin (n + 1) → ℝ}
    (hsum : ∑ j : Fin (n + 1), p j = 1) (f : Fin (n + 1) → ℝ) :
    birthDeathVar p f =
      (1 / 2 : ℝ) * ∑ j : Fin (n + 1), ∑ k : Fin (n + 1), p j * p k * (f j - f k) ^ 2 := by
  have hswap : (∑ j : Fin (n + 1), ∑ k : Fin (n + 1), p j * p k * (f j - f k) ^ 2) =
      ∑ j : Fin (n + 1), p j * ∑ k : Fin (n + 1), p k * (f k - f j) ^ 2 :=
    Finset.sum_congr rfl fun j _ ↦ by
      rw [Finset.mul_sum]; exact Finset.sum_congr rfl fun k _ ↦ by ring
  rw [hswap]
  simp only [fun j ↦ sum_mul_sq_sub_eq_birthDeathVar_add hsum f (f j),
    mul_add, Finset.sum_add_distrib, ← Finset.sum_mul]
  have hvar2 : (∑ j : Fin (n + 1), p j * (∑ r : Fin (n + 1), p r * f r - f j) ^ 2) =
      birthDeathVar p f := by
    rw [birthDeathVar_def]; exact Finset.sum_congr rfl fun j _ ↦ by ring
  rw [hsum, hvar2]; ring

/-! ### 3. One-sided and two-sided discrete Hardy inequalities -/

private lemma upperTailNat_sub_succ {n : ℕ} (p : Fin (n + 1) → ℝ) {m : ℕ} (hm : m ≤ n) :
    (∑ r : Fin (n + 1), if m ≤ r.1 then p r else 0) -
        (∑ r : Fin (n + 1), if m + 1 ≤ r.1 then p r else 0) =
      p ⟨m, by omega⟩ := by
  rw [← Finset.sum_sub_distrib, Finset.sum_eq_single ⟨m, by omega⟩]
  · simp
  · intro r _ hne
    have : r.1 ≠ m := fun h ↦ hne (Fin.ext h)
    split_ifs <;> [ring; omega; omega; ring]
  · simp

private lemma upperSumByParts {P S : ℕ → ℝ} (i₀ : ℕ) (hSi : S i₀ = 0) {k : ℕ} (hk : i₀ ≤ k) :
    (∑ m ∈ Finset.Ico i₀ k, Real.sqrt (P (m + 1)) * (S (m + 1) - S m)) =
      Real.sqrt (P k) * S k +
        ∑ m ∈ Finset.Ico (i₀ + 1) k, S m * (Real.sqrt (P m) - Real.sqrt (P (m + 1))) := by
  obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le hk
  induction d with
  | zero => simp [hSi]
  | succ d ih =>
    have hle : i₀ ≤ i₀ + d := Nat.le_add_right i₀ d
    rw [show i₀ + (d + 1) = (i₀ + d) + 1 by omega, Finset.sum_Ico_succ_top hle, ih hle]
    rcases eq_or_lt_of_le hle with hEq | hlt
    · rw [← hEq, hSi]; simp
    · rw [Finset.sum_Ico_succ_top (by omega : i₀ + 1 ≤ i₀ + d)]; ring

private lemma upperWeightSum_le {n : ℕ} {P S : ℕ → ℝ} {B : ℝ} {i₀ k : ℕ}
    (hB : 0 ≤ B) (hSi : S i₀ = 0) (hP_pos : ∀ {m}, m ≤ n → 0 < P m)
    (hP_anti : ∀ {m}, P (m + 1) ≤ P m) (hPS : ∀ {m}, i₀ < m → m ≤ n → P m * S m ≤ B)
    (hik : i₀ < k) (hkn : k ≤ n) :
    (∑ m ∈ Finset.Ico i₀ k, Real.sqrt (P (m + 1)) * (S (m + 1) - S m)) ≤
      2 * B / Real.sqrt (P k) := by
  rw [upperSumByParts i₀ hSi hik.le]
  have hPk_pos : 0 < P k := hP_pos hkn
  have hsqk_pos : 0 < Real.sqrt (P k) := Real.sqrt_pos.mpr hPk_pos
  have hterm1 : Real.sqrt (P k) * S k ≤ B / Real.sqrt (P k) := by
    rw [le_div_iff₀ hsqk_pos]
    calc
      Real.sqrt (P k) * S k * Real.sqrt (P k)
          = (Real.sqrt (P k) * Real.sqrt (P k)) * S k := by ring
      _ = P k * S k := by rw [Real.mul_self_sqrt hPk_pos.le]
      _ ≤ B := hPS hik hkn
  have hterm2 : (∑ m ∈ Finset.Ico (i₀ + 1) k,
      S m * (Real.sqrt (P m) - Real.sqrt (P (m + 1)))) ≤ B / Real.sqrt (P k) := by
    calc
      (∑ m ∈ Finset.Ico (i₀ + 1) k, S m * (Real.sqrt (P m) - Real.sqrt (P (m + 1))))
          ≤ ∑ m ∈ Finset.Ico (i₀ + 1) k,
              B * (1 / Real.sqrt (P (m + 1)) - 1 / Real.sqrt (P m)) := by
            refine Finset.sum_le_sum fun m hm ↦ ?_
            have hm1 : i₀ < m := by have := (Finset.mem_Ico.mp hm).1; omega
            have hm2 : m + 1 ≤ k := (Finset.mem_Ico.mp hm).2
            have hPm1_pos : 0 < P (m + 1) := hP_pos (le_trans hm2 hkn)
            have hPm_pos : 0 < P m := hP_pos (by omega)
            have hsq1_pos : 0 < Real.sqrt (P (m + 1)) := Real.sqrt_pos.mpr hPm1_pos
            have hsq_pos : 0 < Real.sqrt (P m) := Real.sqrt_pos.mpr hPm_pos
            have hsq_le : Real.sqrt (P (m + 1)) ≤ Real.sqrt (P m) := Real.sqrt_le_sqrt hP_anti
            have hdiff : 0 ≤ Real.sqrt (P m) - Real.sqrt (P (m + 1)) := sub_nonneg.mpr hsq_le
            have hSm : S m ≤ B / P m := (le_div_iff₀ hPm_pos).mpr (by
              rw [mul_comm]; exact hPS hm1 (by omega))
            have hprod : Real.sqrt (P m) * Real.sqrt (P (m + 1)) ≤ P m :=
              (mul_le_mul_of_nonneg_left hsq_le hsq_pos.le).trans_eq
                (Real.mul_self_sqrt hPm_pos.le)
            calc
              S m * (Real.sqrt (P m) - Real.sqrt (P (m + 1)))
                  ≤ B * (Real.sqrt (P m) - Real.sqrt (P (m + 1))) / P m := by
                    simpa [mul_div_right_comm] using mul_le_mul_of_nonneg_right hSm hdiff
              _ ≤ B * (Real.sqrt (P m) - Real.sqrt (P (m + 1))) /
                    (Real.sqrt (P m) * Real.sqrt (P (m + 1))) :=
                    div_le_div_of_nonneg_left (mul_nonneg hB hdiff)
                      (mul_pos hsq_pos hsq1_pos) hprod
              _ = B * (1 / Real.sqrt (P (m + 1)) - 1 / Real.sqrt (P m)) := by
                    have : Real.sqrt (P (m + 1)) ≠ 0 := hsq1_pos.ne'
                    have : Real.sqrt (P m) ≠ 0 := hsq_pos.ne'
                    field_simp
      _ = B * (1 / Real.sqrt (P k) - 1 / Real.sqrt (P (i₀ + 1))) := by
            rw [← Finset.mul_sum,
              Finset.sum_Ico_sub (fun m ↦ 1 / Real.sqrt (P m)) (by omega : i₀ + 1 ≤ k)]
      _ ≤ B / Real.sqrt (P k) := by
            have : 0 ≤ 1 / Real.sqrt (P (i₀ + 1)) := by positivity
            simpa [div_eq_mul_inv] using
              mul_le_mul_of_nonneg_left (sub_le_self (1 / Real.sqrt (P k)) this) hB
  have htwo : 2 * B / Real.sqrt (P k) = B / Real.sqrt (P k) + B / Real.sqrt (P k) := by ring
  linarith

private lemma upperTailIncrementSum_le {n : ℕ} {p : Fin (n + 1) → ℝ} (hp : ∀ j, 0 < p j)
    {m : ℕ} (hmn : m < n) :
    let P : ℕ → ℝ := fun r ↦ ∑ q : Fin (n + 1), if r ≤ q.1 then p q else 0
    (∑ j : Fin (n + 1) with m < j.1, p j / Real.sqrt (P j.1)) ≤ 2 * Real.sqrt (P (m + 1)) := by
  intro P
  have hP_nonneg : ∀ r, 0 ≤ P r := fun r ↦
    Finset.sum_nonneg fun q _ ↦ by split_ifs <;> [exact (hp q).le; exact le_rfl]
  have hP_pos : ∀ {r}, r ≤ n → 0 < P r := fun {r} hr ↦ by
    let q₀ : Fin (n + 1) := ⟨r, by omega⟩
    refine lt_of_lt_of_le (hp q₀) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun q _ ↦ by split_ifs <;> [exact (hp q).le; exact le_rfl]) (Finset.mem_univ q₀))
    simp [q₀]
  have hP_anti : ∀ r, P (r + 1) ≤ P r := fun r ↦ by
    refine Finset.sum_le_sum fun q _ ↦ ?_
    split_ifs <;> [exact le_rfl; omega; exact (hp q).le; exact le_rfl]
  have hP_top : P (n + 1) = 0 := Finset.sum_eq_zero fun q _ ↦ by
    have : ¬ n + 1 ≤ q.1 := by omega
    simp [this]
  have hreindex : (∑ j : Fin (n + 1) with m < j.1, p j / Real.sqrt (P j.1)) =
      ∑ r ∈ Finset.Ico (m + 1) (n + 1), (P r - P (r + 1)) / Real.sqrt (P r) := by
    refine Finset.sum_bij (fun j _ ↦ j.1)
      (fun j hj ↦ Finset.mem_Ico.mpr ⟨by have := (Finset.mem_filter.mp hj).2; omega, j.2⟩)
      (fun j₁ _ j₂ _ h ↦ Fin.ext h)
      (fun r hr ↦ ⟨⟨r, (Finset.mem_Ico.mp hr).2⟩,
        Finset.mem_filter.mpr ⟨Finset.mem_univ _, by
          dsimp; have := (Finset.mem_Ico.mp hr).1; omega⟩, rfl⟩)
      fun j _ ↦ ?_
    have hjn : j.1 ≤ n := Nat.lt_succ_iff.mp j.2
    have hsub := upperTailNat_sub_succ p hjn
    simp only [Fin.eta] at hsub
    dsimp [P]
    rw [hsub]
  rw [hreindex]
  calc
    (∑ r ∈ Finset.Ico (m + 1) (n + 1), (P r - P (r + 1)) / Real.sqrt (P r))
        ≤ ∑ r ∈ Finset.Ico (m + 1) (n + 1),
            (2 * Real.sqrt (P r) - 2 * Real.sqrt (P (r + 1))) := by
          refine Finset.sum_le_sum fun r hr ↦ ?_
          have hrn : r ≤ n := by have := (Finset.mem_Ico.mp hr).2; omega
          have hsq_pos : 0 < Real.sqrt (P r) := Real.sqrt_pos.mpr (hP_pos hrn)
          have hsq_le : Real.sqrt (P (r + 1)) ≤ Real.sqrt (P r) := Real.sqrt_le_sqrt (hP_anti r)
          rw [div_le_iff₀ hsq_pos]
          calc
            P r - P (r + 1)
                = Real.sqrt (P r) ^ 2 - Real.sqrt (P (r + 1)) ^ 2 := by
                    rw [Real.sq_sqrt (hP_nonneg r), Real.sq_sqrt (hP_nonneg (r + 1))]
            _ = (Real.sqrt (P r) - Real.sqrt (P (r + 1))) *
                  (Real.sqrt (P r) + Real.sqrt (P (r + 1))) := by ring
            _ ≤ (Real.sqrt (P r) - Real.sqrt (P (r + 1))) * (2 * Real.sqrt (P r)) :=
                  mul_le_mul_of_nonneg_left (by linarith) (sub_nonneg.mpr hsq_le)
            _ = (2 * Real.sqrt (P r) - 2 * Real.sqrt (P (r + 1))) * Real.sqrt (P r) := by ring
    _ = -∑ r ∈ Finset.Ico (m + 1) (n + 1),
          (2 * Real.sqrt (P (r + 1)) - 2 * Real.sqrt (P r)) := by
          rw [← Finset.sum_neg_distrib]
          exact Finset.sum_congr rfl fun r _ ↦ by ring
    _ = -(2 * Real.sqrt (P (n + 1)) - 2 * Real.sqrt (P (m + 1))) := by
          rw [Finset.sum_Ico_sub (fun r ↦ 2 * Real.sqrt (P r)) (by omega : m + 1 ≤ n + 1)]
    _ = 2 * Real.sqrt (P (m + 1)) := by rw [hP_top, Real.sqrt_zero]; ring

/-- One-sided upper discrete Hardy inequality on `Fin (n + 1)`: for positive weights `p` and
positive edge conductances `b`, every `g` vanishing at `i` satisfies
`∑_{j > i} p j * (g j)^2 ≤ 4 * birthDeathHardyPlus p b i * ∑_{ℓ ≥ i} b ℓ * (Δg ℓ)^2`. -/
theorem birthDeath_upper_hardy_inequality {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 < p j) (hb : ∀ ℓ, 0 < b ℓ) (i : Fin (n + 1)) {g : Fin (n + 1) → ℝ}
    (hg : g i = 0) :
    (∑ j : Fin (n + 1) with i < j, p j * g j ^ 2) ≤
      4 * birthDeathHardyPlus p b i *
        ∑ ℓ : Fin n with i.1 ≤ ℓ.1,
          b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2 := by
  let B := birthDeathHardyPlus p b i
  have hB : 0 ≤ B := birthDeathHardyPlus_nonneg p b i
  let P : ℕ → ℝ := fun m ↦ ∑ r : Fin (n + 1), if m ≤ r.1 then p r else 0
  let S : ℕ → ℝ := fun m ↦ ∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < m then (b ℓ)⁻¹ else 0
  let G : ℕ → ℝ := fun m ↦ if hm : m < n + 1 then g ⟨m, hm⟩ else 0
  let Bedge : ℕ → ℝ := fun m ↦ if hm : m < n then b ⟨m, hm⟩ else 1
  have hP_pos : ∀ {m}, m ≤ n → 0 < P m := fun {m} hm ↦ by
    let r₀ : Fin (n + 1) := ⟨m, by omega⟩
    refine lt_of_lt_of_le (hp r₀) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun r _ ↦ by split_ifs <;> [exact (hp r).le; exact le_rfl]) (Finset.mem_univ r₀))
    simp [r₀]
  have hP_anti : ∀ {m}, P (m + 1) ≤ P m := fun {m} ↦ by
    refine Finset.sum_le_sum fun r _ ↦ ?_
    split_ifs <;> [exact le_rfl; omega; exact (hp r).le; exact le_rfl]
  have hSi : S i.1 = 0 := Finset.sum_eq_zero fun ℓ _ ↦ by
    have : ¬ (i.1 ≤ ℓ.1 ∧ ℓ.1 < i.1) := by omega
    simp [this]
  have hS_step : ∀ {m}, i.1 ≤ m → (hm : m < n) → S (m + 1) - S m = (b ⟨m, hm⟩)⁻¹ := by
    intro m him hm
    dsimp [S]
    rw [← Finset.sum_sub_distrib, Finset.sum_eq_single ⟨m, hm⟩]
    · simp [him]
    · intro ℓ _ hne
      have : ℓ.1 ≠ m := fun h ↦ hne (Fin.ext h)
      split_ifs <;> [ring; omega; omega; ring]
    · simp
  have hPS : ∀ {m}, i.1 < m → m ≤ n → P m * S m ≤ B := by
    intro m him hmn
    let k : Fin (n + 1) := ⟨m, by omega⟩
    have hik : i < k := by rw [Fin.lt_def]; exact him
    have hPk : P m = ∑ r : Fin (n + 1), if k ≤ r then p r else 0 := by
      simp [P, k, Fin.le_def]
    simpa [B, S, k, hPk] using le_birthDeathHardyPlus p b hik
  have hj_bound : ∀ j : Fin (n + 1), i < j →
      p j * g j ^ 2 ≤
        2 * B * ∑ m ∈ Finset.Ico i.1 j.1,
          (Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1))) *
            (p j / Real.sqrt (P j.1)) := by
    intro j hij
    have hij_val : i.1 < j.1 := Fin.lt_def.mp hij
    have hjn : j.1 ≤ n := Nat.lt_succ_iff.mp j.2
    let u : ℕ → ℝ := fun m ↦ Real.sqrt (Bedge m / Real.sqrt (P (m + 1))) * (G (m + 1) - G m)
    let v : ℕ → ℝ := fun m ↦ Real.sqrt (Real.sqrt (P (m + 1)) / Bedge m)
    have hgj : g j = ∑ m ∈ Finset.Ico i.1 j.1, u m * v m := by
      rw [← show ∑ m ∈ Finset.Ico i.1 j.1, (G (m + 1) - G m) = g j by
        rw [Finset.sum_Ico_sub G hij_val.le]
        simp only [G, j.2, i.2, dite_true, Fin.eta, hg, sub_zero]]
      refine Finset.sum_congr rfl fun m hm ↦ ?_
      have hmn : m < n := lt_of_lt_of_le (Finset.mem_Ico.mp hm).2 hjn
      have hPm1 : 0 < Real.sqrt (P (m + 1)) := Real.sqrt_pos.mpr (hP_pos (by omega))
      have hbm : 0 < Bedge m := by simp [Bedge, hmn, hb ⟨m, hmn⟩]
      have hprod : Real.sqrt (Bedge m / Real.sqrt (P (m + 1))) *
          Real.sqrt (Real.sqrt (P (m + 1)) / Bedge m) = 1 := by
        rw [← Real.sqrt_mul (div_nonneg hbm.le hPm1.le)]
        have : Bedge m ≠ 0 := hbm.ne'
        have : Real.sqrt (P (m + 1)) ≠ 0 := hPm1.ne'
        have hd : (Bedge m / Real.sqrt (P (m + 1))) * (Real.sqrt (P (m + 1)) / Bedge m) = 1 := by
          field_simp
        rw [hd, Real.sqrt_one]
      dsimp [u, v]
      calc
        G (m + 1) - G m = (Real.sqrt (Bedge m / Real.sqrt (P (m + 1))) *
            Real.sqrt (Real.sqrt (P (m + 1)) / Bedge m)) * (G (m + 1) - G m) := by
          rw [hprod, one_mul]
        _ = (Real.sqrt (Bedge m / Real.sqrt (P (m + 1))) * (G (m + 1) - G m)) *
            Real.sqrt (Real.sqrt (P (m + 1)) / Bedge m) := by ring
    have hcs := Finset.sum_mul_sq_le_sq_mul_sq (Finset.Ico i.1 j.1) u v
    rw [← hgj] at hcs
    have hu2 : (∑ m ∈ Finset.Ico i.1 j.1, u m ^ 2) =
        ∑ m ∈ Finset.Ico i.1 j.1, Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1)) :=
      Finset.sum_congr rfl fun m hm ↦ by
        have hmn : m < n := lt_of_lt_of_le (Finset.mem_Ico.mp hm).2 hjn
        have hbm : 0 ≤ Bedge m := by simp [Bedge, hmn, (hb ⟨m, hmn⟩).le]
        dsimp [u]; rw [mul_pow, Real.sq_sqrt (div_nonneg hbm (Real.sqrt_nonneg _))]; ring
    have hv2 : (∑ m ∈ Finset.Ico i.1 j.1, v m ^ 2) =
        ∑ m ∈ Finset.Ico i.1 j.1, Real.sqrt (P (m + 1)) * (S (m + 1) - S m) :=
      Finset.sum_congr rfl fun m hm ↦ by
        have him : i.1 ≤ m := (Finset.mem_Ico.mp hm).1
        have hmn : m < n := lt_of_lt_of_le (Finset.mem_Ico.mp hm).2 hjn
        have hbm : 0 ≤ Bedge m := by simp [Bedge, hmn, (hb ⟨m, hmn⟩).le]
        dsimp [v]
        rw [Real.sq_sqrt (div_nonneg (Real.sqrt_nonneg _) hbm), hS_step him hmn]
        simp [Bedge, hmn, div_eq_mul_inv]
    rw [hu2, hv2] at hcs
    have hu_nonneg : 0 ≤ ∑ m ∈ Finset.Ico i.1 j.1,
        Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1)) :=
      Finset.sum_nonneg fun m hm ↦ by
        have hmn : m < n := lt_of_lt_of_le (Finset.mem_Ico.mp hm).2 hjn
        have hbm : 0 ≤ Bedge m := by simp [Bedge, hmn, (hb ⟨m, hmn⟩).le]
        exact div_nonneg (mul_nonneg hbm (sq_nonneg _)) (Real.sqrt_nonneg _)
    have hgj2 := hcs.trans (mul_le_mul_of_nonneg_left
      (upperWeightSum_le hB hSi hP_pos hP_anti hPS hij_val hjn) hu_nonneg)
    calc
      p j * g j ^ 2 ≤ p j * ((∑ m ∈ Finset.Ico i.1 j.1,
            Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1))) *
          (2 * B / Real.sqrt (P j.1))) := mul_le_mul_of_nonneg_left hgj2 (hp j).le
      _ = 2 * B * ∑ m ∈ Finset.Ico i.1 j.1,
            (Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1))) *
              (p j / Real.sqrt (P j.1)) := by rw [← Finset.sum_mul]; ring
  calc
    (∑ j : Fin (n + 1) with i < j, p j * g j ^ 2)
        ≤ 2 * B * ∑ j : Fin (n + 1) with i < j, ∑ m ∈ Finset.Ico i.1 j.1,
            (Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1))) *
              (p j / Real.sqrt (P j.1)) := by
          rw [Finset.mul_sum]
          exact Finset.sum_le_sum fun j hj ↦ hj_bound j (Finset.mem_filter.mp hj).2
    _ = 2 * B * ∑ m ∈ Finset.Ico i.1 n,
          (Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1))) *
            ∑ j : Fin (n + 1) with m < j.1, p j / Real.sqrt (P j.1) := by
          congr 1
          have h1 : (∑ j : Fin (n + 1) with i < j, ∑ m ∈ Finset.Ico i.1 j.1,
                (Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1))) *
                  (p j / Real.sqrt (P j.1))) =
              ∑ j : Fin (n + 1), ∑ m ∈ Finset.Ico i.1 n,
                if i.1 ≤ m ∧ m < j.1 then
                  (Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1))) *
                    (p j / Real.sqrt (P j.1))
                else 0 := by
            rw [Finset.sum_filter]
            refine Finset.sum_congr rfl fun j _ ↦ ?_
            have hjn : j.1 ≤ n := Nat.lt_succ_iff.mp j.2
            split_ifs with hij
            · rw [← Finset.sum_filter]
              refine Finset.sum_congr ?_ fun _ _ ↦ rfl
              ext m; simp only [Finset.mem_Ico, Finset.mem_filter]; omega
            · symm
              refine Finset.sum_eq_zero fun m _ ↦ ?_
              have hij' : ¬ i.1 < j.1 := by rwa [Fin.lt_def] at hij
              have : ¬ (i.1 ≤ m ∧ m < j.1) := by omega
              simp [this]
          rw [h1, Finset.sum_comm]
          refine Finset.sum_congr rfl fun m hm ↦ ?_
          have him : i.1 ≤ m := (Finset.mem_Ico.mp hm).1
          rw [Finset.mul_sum, Finset.sum_filter]
          exact Finset.sum_congr rfl fun j _ ↦ by simp [him]
    _ ≤ 2 * B * ∑ m ∈ Finset.Ico i.1 n, 2 * (Bedge m * (G (m + 1) - G m) ^ 2) := by
          refine mul_le_mul_of_nonneg_left (Finset.sum_le_sum fun m hm ↦ ?_) (by positivity)
          have hmn : m < n := (Finset.mem_Ico.mp hm).2
          have hbm : 0 ≤ Bedge m := by simp [Bedge, hmn, (hb ⟨m, hmn⟩).le]
          have hsq_pos : 0 < Real.sqrt (P (m + 1)) := Real.sqrt_pos.mpr (hP_pos (by omega))
          have hcoef : 0 ≤ Bedge m * (G (m + 1) - G m) ^ 2 / Real.sqrt (P (m + 1)) :=
            div_nonneg (mul_nonneg hbm (sq_nonneg _)) hsq_pos.le
          refine (mul_le_mul_of_nonneg_left (upperTailIncrementSum_le hp hmn) hcoef).trans_eq ?_
          have : Real.sqrt (P (m + 1)) ≠ 0 := hsq_pos.ne'
          field_simp; ring
    _ = 4 * B * ∑ ℓ : Fin n with i.1 ≤ ℓ.1,
          b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2 := by
          have hbij : (∑ m ∈ Finset.Ico i.1 n, 2 * (Bedge m * (G (m + 1) - G m) ^ 2)) =
              2 * ∑ ℓ : Fin n with i.1 ≤ ℓ.1,
                b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2 := by
            rw [Finset.mul_sum]
            refine Finset.sum_bij (fun m hm ↦ ⟨m, (Finset.mem_Ico.mp hm).2⟩)
              (fun m hm ↦ Finset.mem_filter.mpr ⟨Finset.mem_univ _, (Finset.mem_Ico.mp hm).1⟩)
              (fun m₁ _ m₂ _ h ↦ congrArg Fin.val h)
              (fun ℓ hℓ ↦ ⟨ℓ.1, Finset.mem_Ico.mpr ⟨(Finset.mem_filter.mp hℓ).2, ℓ.2⟩,
                Fin.ext rfl⟩)
              fun m hm ↦ ?_
            have hmn : m < n := (Finset.mem_Ico.mp hm).2
            have hm1 : m + 1 < n + 1 := by omega
            have hm0 : m < n + 1 := by omega
            simp only [Bedge, G, hmn, hm1, hm0, dite_true]
          rw [hbij]; ring

/-- One-sided lower discrete Hardy inequality on `Fin (n + 1)`, deduced from
`birthDeath_upper_hardy_inequality` via order-reversal symmetry `Fin.rev`. -/
theorem birthDeath_lower_hardy_inequality {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 < p j) (hb : ∀ ℓ, 0 < b ℓ) (i : Fin (n + 1)) {g : Fin (n + 1) → ℝ}
    (hg : g i = 0) :
    (∑ j : Fin (n + 1) with j < i, p j * g j ^ 2) ≤
      4 * birthDeathHardyMinus p b i *
        ∑ ℓ : Fin n with ℓ.1 < i.1,
          b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2 := by
  let p' : Fin (n + 1) → ℝ := fun j ↦ p j.rev
  let b' : Fin n → ℝ := fun ℓ ↦ b ℓ.rev
  let g' : Fin (n + 1) → ℝ := fun j ↦ g j.rev
  have hg' : g' i.rev = 0 := by simp [g', Fin.rev_rev, hg]
  have hup := birthDeath_upper_hardy_inequality (fun j ↦ hp j.rev) (fun ℓ ↦ hb ℓ.rev) i.rev hg'
  have hlhs : (∑ j : Fin (n + 1) with j < i, p j * g j ^ 2) =
      ∑ j' : Fin (n + 1) with i.rev < j', p' j' * g' j' ^ 2 := by
    rw [Finset.sum_filter, Finset.sum_filter]
    exact Fintype.sum_equiv Fin.revPerm _ _ fun j ↦ by
      simp [p', g', Fin.revPerm_apply, Fin.rev_lt_rev]
  have hrhs : (∑ ℓ' : Fin n with i.rev.1 ≤ ℓ'.1,
        b' ℓ' * (g' ⟨ℓ'.1 + 1, by omega⟩ - g' ⟨ℓ'.1, by omega⟩) ^ 2) =
      ∑ ℓ : Fin n with ℓ.1 < i.1,
        b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2 := by
    rw [Finset.sum_filter, Finset.sum_filter]
    refine Fintype.sum_equiv Fin.revPerm _ _ fun ℓ' ↦ ?_
    have hℓ' : ℓ'.1 < n := ℓ'.2
    have hi : i.1 ≤ n := Nat.lt_succ_iff.mp i.2
    have hcond : i.rev.1 ≤ ℓ'.1 ↔ (Fin.revPerm ℓ').1 < i.1 := by
      simp only [Fin.revPerm_apply, Fin.val_rev]; omega
    have h₁ : (⟨ℓ'.1 + 1, by omega⟩ : Fin (n + 1)).rev = ⟨(Fin.revPerm ℓ').1, by omega⟩ := by
      ext; simp only [Fin.revPerm_apply, Fin.val_rev]; omega
    have h₀ : (⟨ℓ'.1, by omega⟩ : Fin (n + 1)).rev = ⟨(Fin.revPerm ℓ').1 + 1, by omega⟩ := by
      ext; simp only [Fin.revPerm_apply, Fin.val_rev]; omega
    simp only [hcond]
    split_ifs
    · dsimp [b', g']; rw [h₁, h₀]; simp only [Fin.revPerm_apply]; ring
    · rfl
  rw [hlhs, birthDeathHardyMinus_eq_hardyPlus_rev, ← hrhs]
  exact hup

/-- Global Poincaré variance inequality for birth-and-death chains: for every probability
distribution `p > 0`, edge conductances `b > 0`, reference state `i`, and observable `f`,
`birthDeathVar p f ≤ 4 * birthDeathHardyConst p b i * birthDeathDirichlet b f`. -/
theorem birthDeathVar_le_four_mul_hardyConst_mul_dirichlet {n : ℕ} {p : Fin (n + 1) → ℝ}
    {b : Fin n → ℝ} (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1)
    (hb : ∀ ℓ, 0 < b ℓ) (i : Fin (n + 1)) (f : Fin (n + 1) → ℝ) :
    birthDeathVar p f ≤ 4 * birthDeathHardyConst p b i * birthDeathDirichlet b f := by
  let g : Fin (n + 1) → ℝ := fun j ↦ f j - f i
  have hgi : g i = 0 := sub_self (f i)
  have hsplit_j : (∑ j : Fin (n + 1), p j * g j ^ 2) =
      (∑ j : Fin (n + 1) with j < i, p j * g j ^ 2) +
        (∑ j : Fin (n + 1) with i < j, p j * g j ^ 2) := by
    rw [Finset.sum_filter, Finset.sum_filter, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun j _ ↦ ?_
    rcases lt_trichotomy j i with hlt | rfl | hgt
    · simp [hlt, not_lt_of_gt hlt]
    · simp [hgi]
    · simp [hgt, not_lt_of_gt hgt]
  have hsplit_ℓ : birthDeathDirichlet b f =
      (∑ ℓ : Fin n with ℓ.1 < i.1, b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2) +
        (∑ ℓ : Fin n with i.1 ≤ ℓ.1, b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2) := by
    rw [birthDeathDirichlet_def, Finset.sum_filter, Finset.sum_filter, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun ℓ _ ↦ ?_
    have hdiff : g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩ =
        f ⟨ℓ.1 + 1, by omega⟩ - f ⟨ℓ.1, by omega⟩ := by simp [g]
    by_cases hℓ : ℓ.1 < i.1
    · have : ¬ i.1 ≤ ℓ.1 := by omega
      simp [hℓ, this, hdiff]
    · have : i.1 ≤ ℓ.1 := by omega
      simp [hℓ, this, hdiff]
  have hlow_nonneg : 0 ≤ ∑ ℓ : Fin n with ℓ.1 < i.1,
      b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2 :=
    Finset.sum_nonneg fun ℓ _ ↦ mul_nonneg (hb ℓ).le (sq_nonneg _)
  have hup_nonneg : 0 ≤ ∑ ℓ : Fin n with i.1 ≤ ℓ.1,
      b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2 :=
    Finset.sum_nonneg fun ℓ _ ↦ mul_nonneg (hb ℓ).le (sq_nonneg _)
  calc
    birthDeathVar p f ≤ ∑ j : Fin (n + 1), p j * g j ^ 2 :=
      birthDeathVar_le_sum_sq_sub hsum f (f i)
    _ = (∑ j : Fin (n + 1) with j < i, p j * g j ^ 2) +
          (∑ j : Fin (n + 1) with i < j, p j * g j ^ 2) := hsplit_j
    _ ≤ 4 * birthDeathHardyMinus p b i *
          (∑ ℓ : Fin n with ℓ.1 < i.1, b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2) +
        4 * birthDeathHardyPlus p b i *
          (∑ ℓ : Fin n with i.1 ≤ ℓ.1, b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2) :=
      add_le_add (birthDeath_lower_hardy_inequality hp hb i hgi)
        (birthDeath_upper_hardy_inequality hp hb i hgi)
    _ ≤ 4 * birthDeathHardyConst p b i *
          (∑ ℓ : Fin n with ℓ.1 < i.1, b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2) +
        4 * birthDeathHardyConst p b i *
          (∑ ℓ : Fin n with i.1 ≤ ℓ.1,
            b ℓ * (g ⟨ℓ.1 + 1, by omega⟩ - g ⟨ℓ.1, by omega⟩) ^ 2) := by
      rw [birthDeathHardyConst_def]
      exact add_le_add
        (mul_le_mul_of_nonneg_right
          (mul_le_mul_of_nonneg_left (le_max_right _ _) (by norm_num)) hlow_nonneg)
        (mul_le_mul_of_nonneg_right
          (mul_le_mul_of_nonneg_left (le_max_left _ _) (by norm_num)) hup_nonneg)
    _ = 4 * birthDeathHardyConst p b i * birthDeathDirichlet b f := by rw [hsplit_ℓ]; ring

/-! ### 4. Variational test-function bounds and spectral gap -/

/-- Extremal upper series-resistance test function: when `i.1 < n`, there exists a nonconstant
observable `f` (`0 < birthDeathVar p f`) satisfying
`birthDeathDirichlet b f * (p([0, i]) * birthDeathHardyPlus p b i) ≤ birthDeathVar p f`. -/
theorem exists_birthDeathDirichlet_mul_hardyPlus_le_var {n : ℕ} {p : Fin (n + 1) → ℝ}
    {b : Fin n → ℝ} (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1)
    (hb : ∀ ℓ, 0 < b ℓ) {i : Fin (n + 1)} (hi : i.1 < n) :
    ∃ f : Fin (n + 1) → ℝ, 0 < birthDeathVar p f ∧
      birthDeathDirichlet b f *
        ((∑ j : Fin (n + 1), if j ≤ i then p j else 0) * birthDeathHardyPlus p b i) ≤
        birthDeathVar p f := by
  obtain ⟨k, hik, hkEq⟩ := exists_eq_birthDeathHardyPlus (fun j ↦ (hp j).le) hb hi
  let Sk : ℝ := ∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < k.1 then (b ℓ)⁻¹ else 0
  let f : Fin (n + 1) → ℝ := fun j ↦
    ∑ ℓ : Fin n, if i.1 ≤ ℓ.1 ∧ ℓ.1 < min j.1 k.1 then (b ℓ)⁻¹ else 0
  have hSk_pos : 0 < Sk := by
    let ℓ₀ : Fin n := ⟨i.1, hi⟩
    have hik_val : i.1 < k.1 := Fin.lt_def.mp hik
    refine lt_of_lt_of_le (inv_pos.mpr (hb ℓ₀)) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun ℓ _ ↦ by split_ifs <;> [exact inv_nonneg.mpr (hb ℓ).le; exact le_rfl])
      (Finset.mem_univ ℓ₀))
    simp [ℓ₀, hik_val]
  have hdir : birthDeathDirichlet b f = Sk := by
    rw [birthDeathDirichlet_def]
    refine Finset.sum_congr rfl fun m _ ↦ ?_
    by_cases hm : i.1 ≤ m.1 ∧ m.1 < k.1
    · have hdiff : f ⟨m.1 + 1, by omega⟩ - f ⟨m.1, by omega⟩ = (b m)⁻¹ := by
        dsimp [f]
        have hmin1 : min (m.1 + 1) k.1 = m.1 + 1 := Nat.min_eq_left (by omega)
        have hmin0 : min m.1 k.1 = m.1 := Nat.min_eq_left hm.2.le
        simp only [hmin1, hmin0]
        rw [← Finset.sum_sub_distrib, Finset.sum_eq_single m]
        · simp [hm.1]
        · intro ℓ _ hℓm
          have : ℓ.1 ≠ m.1 := fun h ↦ hℓm (Fin.ext h)
          split_ifs <;> [ring; omega; omega; ring]
        · simp
      have hbm : b m ≠ 0 := (hb m).ne'
      rw [hdiff]; simp only [hm, and_self, ite_true]; field_simp
    · have hdiff : f ⟨m.1 + 1, by omega⟩ - f ⟨m.1, by omega⟩ = 0 := by
        dsimp [f]
        rw [← Finset.sum_sub_distrib]
        refine Finset.sum_eq_zero fun ℓ _ ↦ ?_
        by_cases hmi : m.1 < i.1
        · split_ifs <;> [ring; omega; omega; ring]
        · have hmk : k.1 ≤ m.1 := by omega
          rw [Nat.min_eq_right (by omega : k.1 ≤ m.1 + 1), Nat.min_eq_right hmk, sub_self]
      simp [hm, hdiff]
  have hf_le : ∀ {j}, j ≤ i → f j = 0 := fun {j} hji ↦
    Finset.sum_eq_zero fun ℓ _ ↦ by
      have : j.1 ≤ i.1 := Fin.le_def.mp hji
      split_ifs <;> [omega; rfl]
  have hf_ge : ∀ {r}, k ≤ r → f r = Sk := fun {r} hkr ↦ by
    have hr_val : k.1 ≤ r.1 := Fin.le_def.mp hkr
    dsimp [f, Sk]; simp only [Nat.min_eq_right hr_val]
  have hvar_ge : Sk * ((∑ j : Fin (n + 1), if j ≤ i then p j else 0) *
      birthDeathHardyPlus p b i) ≤ birthDeathVar p f := by
    rw [birthDeathVar_eq_half_sum_sq_sub hsum f, ← hkEq]
    have hlhs : 2 * (Sk * ((∑ j : Fin (n + 1), if j ≤ i then p j else 0) *
          ((∑ r : Fin (n + 1), if k ≤ r then p r else 0) * Sk))) =
        ∑ j : Fin (n + 1), ∑ r : Fin (n + 1),
          if (j ≤ i ∧ k ≤ r) ∨ (k ≤ j ∧ r ≤ i) then p j * p r * Sk ^ 2 else 0 := by
      have hsplit : ∀ j r : Fin (n + 1),
          (if (j ≤ i ∧ k ≤ r) ∨ (k ≤ j ∧ r ≤ i) then p j * p r * Sk ^ 2 else 0) =
            (if j ≤ i then p j else 0) * ((if k ≤ r then p r else 0) * Sk ^ 2) +
              (if k ≤ j then p j else 0) * ((if r ≤ i then p r else 0) * Sk ^ 2) := by
        intro j r
        by_cases hji : j ≤ i <;> by_cases hkr : k ≤ r <;>
          by_cases hkj : k ≤ j <;> by_cases hri : r ≤ i
        all_goals
          first
          | exact False.elim (not_le_of_gt hik (le_trans ‹k ≤ j› ‹j ≤ i›))
          | exact False.elim (not_le_of_gt hik (le_trans ‹k ≤ r› ‹r ≤ i›))
          | (simp only [hji, hkr, hkj, hri, and_self, and_true, and_false,
              or_true, or_false, ite_true, ite_false]; ring)
      simp_rw [hsplit, Finset.sum_add_distrib, ← Finset.mul_sum, ← Finset.sum_mul]
      ring
    have hdouble : 2 * (Sk * ((∑ j : Fin (n + 1), if j ≤ i then p j else 0) *
          ((∑ r : Fin (n + 1), if k ≤ r then p r else 0) * Sk))) ≤
        ∑ j : Fin (n + 1), ∑ r : Fin (n + 1), p j * p r * (f j - f r) ^ 2 := by
      rw [hlhs]
      refine Finset.sum_le_sum fun j _ ↦ Finset.sum_le_sum fun r _ ↦ ?_
      split_ifs with h
      · rcases h with ⟨hji, hkr⟩ | ⟨hkj, hri⟩
        · rw [hf_le hji, hf_ge hkr]
          linarith [show p j * p r * (0 - Sk) ^ 2 = p j * p r * Sk ^ 2 by ring]
        · rw [hf_ge hkj, hf_le hri]
          linarith [show p j * p r * (Sk - 0) ^ 2 = p j * p r * Sk ^ 2 by ring]
      · exact mul_nonneg (mul_nonneg (hp j).le (hp r).le) (sq_nonneg _)
    linarith
  have hmass_pos : 0 < ∑ j : Fin (n + 1), if j ≤ i then p j else 0 := by
    refine lt_of_lt_of_le (hp i) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun j _ ↦ by split_ifs <;> [exact (hp j).le; exact le_rfl]) (Finset.mem_univ i))
    simp
  refine ⟨f, lt_of_lt_of_le (mul_pos hSk_pos (mul_pos hmass_pos
    (birthDeathHardyPlus_pos hp hb hi))) hvar_ge, ?_⟩
  rwa [hdir]

/-- Extremal lower series-resistance test function: when `0 < i.1`, there exists a nonconstant
observable `f` (`0 < birthDeathVar p f`) satisfying
`birthDeathDirichlet b f * (p([i, n]) * birthDeathHardyMinus p b i) ≤ birthDeathVar p f`. -/
theorem exists_birthDeathDirichlet_mul_hardyMinus_le_var {n : ℕ} {p : Fin (n + 1) → ℝ}
    {b : Fin n → ℝ} (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1)
    (hb : ∀ ℓ, 0 < b ℓ) {i : Fin (n + 1)} (hi : 0 < i.1) :
    ∃ f : Fin (n + 1) → ℝ, 0 < birthDeathVar p f ∧
      birthDeathDirichlet b f *
        ((∑ j : Fin (n + 1), if i ≤ j then p j else 0) * birthDeathHardyMinus p b i) ≤
        birthDeathVar p f := by
  have hi_rev : i.rev.1 < n := by have := i.2; simp only [Fin.val_rev]; omega
  have hsum_rev : (∑ j : Fin (n + 1), p j.rev) = 1 := by
    rw [← hsum]; exact Fintype.sum_equiv Fin.revPerm _ _ fun j ↦ by simp [Fin.revPerm_apply]
  obtain ⟨g, hg_pos, hg_le⟩ :=
    exists_birthDeathDirichlet_mul_hardyPlus_le_var (fun j ↦ hp j.rev) hsum_rev
      (fun ℓ ↦ hb ℓ.rev) hi_rev
  have hrevp : (fun j : Fin (n + 1) ↦ p j.rev.rev) = p := funext fun j ↦ by simp
  have hrevb : (fun ℓ : Fin n ↦ b ℓ.rev.rev) = b := funext fun ℓ ↦ by simp
  have hdir : birthDeathDirichlet b (fun j ↦ g j.rev) =
      birthDeathDirichlet (fun ℓ ↦ b ℓ.rev) g := by
    have h := birthDeathDirichlet_rev (fun ℓ ↦ b ℓ.rev) g
    rwa [hrevb] at h
  have hvar : birthDeathVar p (fun j ↦ g j.rev) = birthDeathVar (fun j ↦ p j.rev) g := by
    have h := birthDeathVar_rev (fun j ↦ p j.rev) g
    rwa [hrevp] at h
  refine ⟨fun j ↦ g j.rev, by rwa [hvar], ?_⟩
  have hmass : (∑ j : Fin (n + 1), if i ≤ j then p j else 0) =
      ∑ j' : Fin (n + 1), if j' ≤ i.rev then p j'.rev else 0 :=
    Fintype.sum_equiv Fin.revPerm _ _ fun j ↦ by simp [Fin.revPerm_apply, Fin.rev_le_rev]
  rw [hdir, hvar, hmass, birthDeathHardyMinus_eq_hardyPlus_rev]
  exact hg_le

/-- Variational Poincaré spectral gap
`inf {birthDeathDirichlet b f / birthDeathVar p f | 0 < birthDeathVar p f}` on `Fin (n + 1)`. -/
noncomputable def birthDeathGap {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ) : ℝ :=
  sInf {r : ℝ | ∃ f : Fin (n + 1) → ℝ,
    0 < birthDeathVar p f ∧ birthDeathDirichlet b f / birthDeathVar p f = r}

theorem birthDeathGap_def {n : ℕ} (p : Fin (n + 1) → ℝ) (b : Fin n → ℝ) :
    birthDeathGap p b = sInf {r : ℝ | ∃ f : Fin (n + 1) → ℝ,
      0 < birthDeathVar p f ∧ birthDeathDirichlet b f / birthDeathVar p f = r} := by
  rfl

private lemma bddBelow_birthDeathGapSet {n : ℕ} (p : Fin (n + 1) → ℝ) {b : Fin n → ℝ}
    (hb : ∀ ℓ, 0 < b ℓ) :
    BddBelow {r : ℝ | ∃ f : Fin (n + 1) → ℝ,
      0 < birthDeathVar p f ∧ birthDeathDirichlet b f / birthDeathVar p f = r} := by
  refine ⟨0, ?_⟩
  rintro r ⟨f, hf, rfl⟩
  exact div_nonneg (birthDeathDirichlet_nonneg (fun ℓ ↦ (hb ℓ).le) f) hf.le

private lemma nonempty_birthDeathGapSet {n : ℕ} (hn : 1 ≤ n) {p : Fin (n + 1) → ℝ}
    {b : Fin n → ℝ} (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1)
    (hb : ∀ ℓ, 0 < b ℓ) :
    {r : ℝ | ∃ f : Fin (n + 1) → ℝ,
      0 < birthDeathVar p f ∧ birthDeathDirichlet b f / birthDeathVar p f = r}.Nonempty := by
  have hi0 : (0 : Fin (n + 1)).1 < n := by simp; omega
  obtain ⟨f, hf, _⟩ := exists_birthDeathDirichlet_mul_hardyPlus_le_var hp hsum hb hi0
  exact ⟨birthDeathDirichlet b f / birthDeathVar p f, f, hf, rfl⟩

/-- Global discrete Hardy lower bound on `birthDeathGap`: for `1 ≤ n`, `p > 0`, `∑ p = 1`,
`b > 0`, and every reference state `i : Fin (n + 1)`,
`1 / (4 * birthDeathHardyConst p b i) ≤ birthDeathGap p b`. -/
theorem one_div_four_mul_hardyConst_le_birthDeathGap {n : ℕ} (hn : 1 ≤ n)
    {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ} (hp : ∀ j, 0 < p j)
    (hsum : ∑ j : Fin (n + 1), p j = 1) (hb : ∀ ℓ, 0 < b ℓ) (i : Fin (n + 1)) :
    1 / (4 * birthDeathHardyConst p b i) ≤ birthDeathGap p b := by
  rw [birthDeathGap_def]
  refine le_csInf (nonempty_birthDeathGapSet hn hp hsum hb) ?_
  rintro r ⟨f, hf_pos, rfl⟩
  have hB_pos : 0 < birthDeathHardyConst p b i := birthDeathHardyConst_pos hn hp hb i
  have hpoinc := birthDeathVar_le_four_mul_hardyConst_mul_dirichlet hp hsum hb i f
  rw [div_le_div_iff₀ (by positivity) hf_pos]
  linarith

/-- Upper variational bound on `birthDeathGap` from the upper Hardy constant when `i.1 < n`. -/
theorem birthDeathGap_le_one_div_mass_mul_hardyPlus {n : ℕ} {p : Fin (n + 1) → ℝ}
    {b : Fin n → ℝ} (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1)
    (hb : ∀ ℓ, 0 < b ℓ) {i : Fin (n + 1)} (hi : i.1 < n) :
    birthDeathGap p b ≤
      1 / ((∑ j : Fin (n + 1), if j ≤ i then p j else 0) * birthDeathHardyPlus p b i) := by
  rw [birthDeathGap_def]
  obtain ⟨f, hf_pos, hf_le⟩ := exists_birthDeathDirichlet_mul_hardyPlus_le_var hp hsum hb hi
  have hmass_pos : 0 < ∑ j : Fin (n + 1), if j ≤ i then p j else 0 := by
    refine lt_of_lt_of_le (hp i) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun j _ ↦ by split_ifs <;> [exact (hp j).le; exact le_rfl]) (Finset.mem_univ i))
    simp
  have hB_pos : 0 < birthDeathHardyPlus p b i := birthDeathHardyPlus_pos hp hb hi
  refine le_trans (csInf_le (bddBelow_birthDeathGapSet p hb) ⟨f, hf_pos, rfl⟩) ?_
  rw [div_le_div_iff₀ hf_pos (mul_pos hmass_pos hB_pos)]
  linarith

/-- Upper variational bound on `birthDeathGap` from the lower Hardy constant when `0 < i.1`. -/
theorem birthDeathGap_le_one_div_mass_mul_hardyMinus {n : ℕ} {p : Fin (n + 1) → ℝ}
    {b : Fin n → ℝ} (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1)
    (hb : ∀ ℓ, 0 < b ℓ) {i : Fin (n + 1)} (hi : 0 < i.1) :
    birthDeathGap p b ≤
      1 / ((∑ j : Fin (n + 1), if i ≤ j then p j else 0) * birthDeathHardyMinus p b i) := by
  rw [birthDeathGap_def]
  obtain ⟨f, hf_pos, hf_le⟩ := exists_birthDeathDirichlet_mul_hardyMinus_le_var hp hsum hb hi
  have hmass_pos : 0 < ∑ j : Fin (n + 1), if i ≤ j then p j else 0 := by
    refine lt_of_lt_of_le (hp i) ?_
    refine le_trans ?_ (Finset.single_le_sum
      (fun j _ ↦ by split_ifs <;> [exact (hp j).le; exact le_rfl]) (Finset.mem_univ i))
    simp
  have hB_pos : 0 < birthDeathHardyMinus p b i := birthDeathHardyMinus_pos hp hb hi
  refine le_trans (csInf_le (bddBelow_birthDeathGapSet p hb) ⟨f, hf_pos, rfl⟩) ?_
  rw [div_le_div_iff₀ hf_pos (mul_pos hmass_pos hB_pos)]
  linarith

/-- Two-sided discrete Hardy spectral-gap bounds at any interior reference state `0 < i.1 < n`. -/
theorem birthDeath_poincareGap_bounds {n : ℕ} {p : Fin (n + 1) → ℝ} {b : Fin n → ℝ}
    (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1) (hb : ∀ ℓ, 0 < b ℓ)
    {i : Fin (n + 1)} (hi₀ : 0 < i.1) (hin : i.1 < n) :
    (1 / 4 : ℝ) * min (1 / birthDeathHardyPlus p b i) (1 / birthDeathHardyMinus p b i) ≤
        birthDeathGap p b ∧
      birthDeathGap p b ≤
        min (1 / ((∑ j : Fin (n + 1), if j ≤ i then p j else 0) * birthDeathHardyPlus p b i))
          (1 / ((∑ j : Fin (n + 1), if i ≤ j then p j else 0) *
            birthDeathHardyMinus p b i)) := by
  have hn : 1 ≤ n := by omega
  have hBp : 0 < birthDeathHardyPlus p b i := birthDeathHardyPlus_pos hp hb hin
  have hBm : 0 < birthDeathHardyMinus p b i := birthDeathHardyMinus_pos hp hb hi₀
  constructor
  · refine le_trans ?_ (one_div_four_mul_hardyConst_le_birthDeathGap hn hp hsum hb i)
    rw [birthDeathHardyConst_def]
    rcases le_total (birthDeathHardyPlus p b i) (birthDeathHardyMinus p b i) with hle | hle
    · rw [max_eq_right hle, min_eq_right (one_div_le_one_div_of_le hBp hle)]
      exact le_of_eq (by ring)
    · rw [max_eq_left hle, min_eq_left (one_div_le_one_div_of_le hBm hle)]
      exact le_of_eq (by ring)
  · exact le_min (birthDeathGap_le_one_div_mass_mul_hardyPlus hp hsum hb hin)
      (birthDeathGap_le_one_div_mass_mul_hardyMinus hp hsum hb hi₀)

/-- Every normalized weight function (`∑ j, p j = 1`) on `Fin (n + 1)` admits a median state `m`
with both lower and upper cumulative masses at least `1 / 2`. -/
theorem exists_birthDeath_median {n : ℕ} {p : Fin (n + 1) → ℝ}
    (hsum : ∑ j : Fin (n + 1), p j = 1) :
    ∃ m : Fin (n + 1),
      (1 / 2 : ℝ) ≤ (∑ j : Fin (n + 1), if j ≤ m then p j else 0) ∧
      (1 / 2 : ℝ) ≤ (∑ j : Fin (n + 1), if m ≤ j then p j else 0) := by
  let S := Finset.univ.filter fun k : Fin (n + 1) ↦
    (1 / 2 : ℝ) ≤ ∑ j : Fin (n + 1), if j ≤ k then p j else 0
  have hlast : Fin.last n ∈ S := by
    refine Finset.mem_filter.mpr ⟨Finset.mem_univ _, ?_⟩
    have hEq : (∑ j : Fin (n + 1), if j ≤ Fin.last n then p j else 0) = 1 := by
      rw [← hsum]
      exact Finset.sum_congr rfl fun j _ ↦ by simp [Fin.le_last j]
    linarith
  let m := S.min' ⟨Fin.last n, hlast⟩
  refine ⟨m, (Finset.mem_filter.mp (Finset.min'_mem S ⟨Fin.last n, hlast⟩)).2, ?_⟩
  by_cases hm0 : m.1 = 0
  · have hm_eq : m = 0 := Fin.ext (by simpa using hm0)
    rw [hm_eq]
    have hEq : (∑ j : Fin (n + 1), if (0 : Fin (n + 1)) ≤ j then p j else 0) = 1 := by
      rw [← hsum]
      exact Finset.sum_congr rfl fun j _ ↦ by simp [Fin.zero_le j]
    linarith
  · let m' : Fin (n + 1) := ⟨m.1 - 1, by omega⟩
    have hm'_lt : m' < m := by rw [Fin.lt_def]; simp only [m']; omega
    have hm'_not : m' ∉ S := fun hm'S ↦ not_le_of_gt hm'_lt (Finset.min'_le S m' hm'S)
    have hlt_half : (∑ j : Fin (n + 1), if j ≤ m' then p j else 0) < 1 / 2 := by
      simpa [S] using hm'_not
    have hpart : (∑ j : Fin (n + 1), if j ≤ m' then p j else 0) +
        (∑ j : Fin (n + 1), if m ≤ j then p j else 0) = 1 := by
      rw [← Finset.sum_add_distrib, ← hsum]
      refine Finset.sum_congr rfl fun j _ ↦ ?_
      by_cases hjm : m ≤ j
      · have : ¬ j ≤ m' := by rw [Fin.le_def] at hjm ⊢; simp only [m']; omega
        simp [hjm, this]
      · have : j ≤ m' := by rw [Fin.le_def] at hjm ⊢; simp only [m']; omega
        simp [hjm, this]
    linarith

/-- Universal factor-`8` spectral-gap characterization at any median `m : Fin (n + 1)` (including
boundary medians `m = 0` or `m = Fin.last n`):
`(4 * birthDeathHardyConst p b m)⁻¹ ≤ birthDeathGap p b ≤ 2 / birthDeathHardyConst p b m`. -/
theorem birthDeath_poincareGap_median_bounds {n : ℕ} (hn : 1 ≤ n) {p : Fin (n + 1) → ℝ}
    {b : Fin n → ℝ} (hp : ∀ j, 0 < p j) (hsum : ∑ j : Fin (n + 1), p j = 1)
    (hb : ∀ ℓ, 0 < b ℓ) {m : Fin (n + 1)}
    (hm_le : (1 / 2 : ℝ) ≤ ∑ j : Fin (n + 1), if j ≤ m then p j else 0)
    (hm_ge : (1 / 2 : ℝ) ≤ ∑ j : Fin (n + 1), if m ≤ j then p j else 0) :
    (4 * birthDeathHardyConst p b m)⁻¹ ≤ birthDeathGap p b ∧
      birthDeathGap p b ≤ 2 / birthDeathHardyConst p b m := by
  have hB_pos : 0 < birthDeathHardyConst p b m := birthDeathHardyConst_pos hn hp hb m
  refine ⟨by simpa [one_div] using
    one_div_four_mul_hardyConst_le_birthDeathGap hn hp hsum hb m, ?_⟩
  rcases max_choice (birthDeathHardyPlus p b m) (birthDeathHardyMinus p b m) with hmax | hmax
  · have hBp_pos : 0 < birthDeathHardyPlus p b m := by
      simpa [birthDeathHardyConst_def, hmax] using hB_pos
    have hmn : m.1 < n := by
      by_contra h
      have hmeq : m.1 = n := by have := m.2; omega
      linarith [birthDeathHardyPlus_eq_zero_of_val_eq p b hmeq]
    refine le_trans (birthDeathGap_le_one_div_mass_mul_hardyPlus hp hsum hb hmn) ?_
    rw [birthDeathHardyConst_def, hmax, div_le_div_iff₀
      (mul_pos (by linarith) hBp_pos) hBp_pos]
    nlinarith
  · have hBm_pos : 0 < birthDeathHardyMinus p b m := by
      simpa [birthDeathHardyConst_def, hmax] using hB_pos
    have hm0 : 0 < m.1 := by
      by_contra h
      have hmeq : m = 0 := by ext; simp only [Fin.val_zero]; omega
      subst hmeq; linarith [birthDeathHardyMinus_zero p b]
    refine le_trans (birthDeathGap_le_one_div_mass_mul_hardyMinus hp hsum hb hm0) ?_
    rw [birthDeathHardyConst_def, hmax, div_le_div_iff₀
      (mul_pos (by linarith) hBm_pos) hBm_pos]
    nlinarith

/-! ### 5. Exact `Fin 2` formula, sharpness witnesses, and `Fin 3` interior witness -/

/-- Exact spectral gap on `Fin 2` (`n = 1`): for `p = ![p₀, p₁]` with `p₀, p₁ > 0`,
`p₀ + p₁ = 1`, and `b = ![b₀]` with `b₀ > 0`,
`birthDeathGap (![p₀, p₁]) (![b₀]) = b₀ / (p₀ * p₁)`. -/
theorem birthDeathGap_fin_two {p₀ p₁ b₀ : ℝ} (hp₀ : 0 < p₀) (hp₁ : 0 < p₁)
    (hsum : p₀ + p₁ = 1) (hb₀ : 0 < b₀) :
    birthDeathGap ![p₀, p₁] ![b₀] = b₀ / (p₀ * p₁) := by
  let p : Fin 2 → ℝ := ![p₀, p₁]
  let b : Fin 1 → ℝ := ![b₀]
  have hp : ∀ j, 0 < p j := fun j ↦ by fin_cases j <;> simp [p, hp₀, hp₁]
  have hb : ∀ ℓ, 0 < b ℓ := fun ℓ ↦ by fin_cases ℓ; simp [b, hb₀]
  have hpsum : ∑ j : Fin 2, p j = 1 := by simp [Fin.sum_univ_two, p, hsum]
  have hvar_eq : ∀ f : Fin 2 → ℝ, birthDeathVar p f = p₀ * p₁ * (f 1 - f 0) ^ 2 := fun f ↦ by
    rw [birthDeathVar_eq_half_sum_sq_sub hpsum f]
    simp [Fin.sum_univ_two, p]; ring
  have hdir_eq : ∀ f : Fin 2 → ℝ, birthDeathDirichlet b f = b₀ * (f 1 - f 0) ^ 2 := fun f ↦ by
    rw [birthDeathDirichlet_def]; simp [b]
  rw [birthDeathGap_def]
  apply le_antisymm
  · let f₀ : Fin 2 → ℝ := ![0, 1]
    have hf₀_eq : birthDeathVar p f₀ = p₀ * p₁ := by rw [hvar_eq f₀]; simp [f₀]
    have hf₀_pos : 0 < birthDeathVar p f₀ := hf₀_eq ▸ mul_pos hp₀ hp₁
    refine le_trans (csInf_le (bddBelow_birthDeathGapSet p hb) ⟨f₀, hf₀_pos, rfl⟩) ?_
    rw [hdir_eq f₀, hf₀_eq]; simp [f₀]
  · refine le_csInf (nonempty_birthDeathGapSet le_rfl hp hpsum hb) ?_
    rintro r ⟨f, hf_pos, rfl⟩
    rw [hvar_eq f] at hf_pos ⊢
    rw [hdir_eq f]
    have hsq_ne : (f 1 - f 0) ^ 2 ≠ 0 :=
      (by nlinarith [mul_pos hp₀ hp₁] : 0 < (f 1 - f 0) ^ 2).ne'
    have hd_ne : f 1 - f 0 ≠ 0 := fun h ↦ hsq_ne (by rw [h]; ring)
    have hp_ne : p₀ * p₁ ≠ 0 := (mul_pos hp₀ hp₁).ne'
    exact (by field_simp : b₀ * (f 1 - f 0) ^ 2 / (p₀ * p₁ * (f 1 - f 0) ^ 2) = b₀ / (p₀ * p₁)).ge

/-- Symmetric two-state chain with unit jump-rate conductance (`p = ![1/2, 1/2]`, `b = ![1/2]`):
`birthDeathGap p b = 2`, attaining the median upper bound `2 / birthDeathHardyConst p b 0 = 2`. -/
theorem birthDeathGap_twoState_half :
    birthDeathGap ![(1 / 2 : ℝ), 1 / 2] ![(1 / 2 : ℝ)] = 2 ∧
      birthDeathHardyConst ![(1 / 2 : ℝ), 1 / 2] ![(1 / 2 : ℝ)] 0 = 1 := by
  constructor
  · rw [birthDeathGap_fin_two (by norm_num) (by norm_num) (by norm_num) (by norm_num)]
    norm_num
  · have hplus : birthDeathHardyPlus ![(1 / 2 : ℝ), 1 / 2] ![(1 / 2 : ℝ)] 0 = 1 := by
      have hfilter : (Finset.univ.filter fun k : Fin 2 ↦ (0 : Fin 2) < k) = {1} := by decide
      rw [birthDeathHardyPlus_def, hfilter]
      simp [Fin.sum_univ_two]
    rw [birthDeathHardyConst_def, hplus, birthDeathHardyMinus_zero]
    norm_num

/-- Symmetric two-state chain with unit edge conductance (`p = ![1/2, 1/2]`, `b = ![1]`):
`birthDeathGap p b = 4`, attaining the median upper bound `2 / birthDeathHardyConst p b 0 = 4`. -/
theorem birthDeathGap_twoState_unit :
    birthDeathGap ![(1 / 2 : ℝ), 1 / 2] ![(1 : ℝ)] = 4 ∧
      birthDeathHardyConst ![(1 / 2 : ℝ), 1 / 2] ![(1 : ℝ)] 0 = 1 / 2 := by
  constructor
  · rw [birthDeathGap_fin_two (by norm_num) (by norm_num) (by norm_num) (by norm_num)]
    norm_num
  · have hplus : birthDeathHardyPlus ![(1 / 2 : ℝ), 1 / 2] ![(1 : ℝ)] 0 = 1 / 2 := by
      have hfilter : (Finset.univ.filter fun k : Fin 2 ↦ (0 : Fin 2) < k) = {1} := by decide
      rw [birthDeathHardyPlus_def, hfilter]
      simp [Fin.sum_univ_two]
    rw [birthDeathHardyConst_def, hplus, birthDeathHardyMinus_zero]
    norm_num

/-- Concrete three-state (`Fin 3`) witness at the interior median `i = 1`, exercising both active
sides of `birthDeath_poincareGap_bounds` with `3 / 4 ≤ birthDeathGap p b ≤ 9 / 2`. -/
theorem birthDeath_threeState_interior_witness :
    let p : Fin 3 → ℝ := ![(1 / 3 : ℝ), 1 / 3, 1 / 3]
    let b : Fin 2 → ℝ := ![(1 : ℝ), 1]
    birthDeathHardyPlus p b 1 = 1 / 3 ∧
      birthDeathHardyMinus p b 1 = 1 / 3 ∧
      (3 / 4 : ℝ) ≤ birthDeathGap p b ∧
      birthDeathGap p b ≤ 9 / 2 := by
  intro p b
  have hp : ∀ j, 0 < p j := fun j ↦ by fin_cases j <;> norm_num [p]
  have hsum : ∑ j : Fin 3, p j = 1 := by simp [Fin.sum_univ_three, p]; norm_num
  have hb : ∀ ℓ, 0 < b ℓ := fun ℓ ↦ by fin_cases ℓ <;> simp [b]
  have hplus : birthDeathHardyPlus p b 1 = 1 / 3 := by
    have hfilter : (Finset.univ.filter fun k : Fin 3 ↦ (1 : Fin 3) < k) = {2} := by decide
    rw [birthDeathHardyPlus_def, hfilter]
    simp [Fin.sum_univ_three, Fin.sum_univ_two, p, b]
  have hminus : birthDeathHardyMinus p b 1 = 1 / 3 := by
    have hfilter : (Finset.univ.filter fun k : Fin 3 ↦ k < (1 : Fin 3)) = {0} := by decide
    rw [birthDeathHardyMinus_def, hfilter]
    simp [Fin.sum_univ_three, Fin.sum_univ_two, p, b]
  have hbounds := birthDeath_poincareGap_bounds hp hsum hb (i := 1) (by decide) (by decide)
  refine ⟨hplus, hminus, ?_, ?_⟩
  · have h1 := hbounds.1
    rw [hplus, hminus] at h1
    norm_num at h1 ⊢; exact h1
  · have h2 := hbounds.2
    have hmassL : (∑ j : Fin 3, if j ≤ (1 : Fin 3) then p j else 0) = 2 / 3 := by
      simp [Fin.sum_univ_three, p]; norm_num
    have hmassR : (∑ j : Fin 3, if (1 : Fin 3) ≤ j then p j else 0) = 2 / 3 := by
      simp [Fin.sum_univ_three, p]; norm_num
    rw [hplus, hminus, hmassL, hmassR] at h2
    norm_num at h2 ⊢; exact h2

end ProbabilityTheory
