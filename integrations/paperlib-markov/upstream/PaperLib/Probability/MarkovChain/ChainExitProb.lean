/-
Copyright (c) 2026 The PaperLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
/- Lean 4.33 compatibility adaptation by Samplinglib of Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Reduce the same known conditional branches with the pinned API. -/
module

public import PaperLib.Probability.MarkovChain.ConductanceDigraph

import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

/-!
# Exit Probabilities and Two-Segment Splitting on One-Dimensional Conductance Chains

Nearest-neighbor conductance chains $C_N(c_R, c_L)$ on $\{0, 1, \dots, N + 1\}$ with interior
$\{1, \dots, N\}$, boundary $\{0, N + 1\}$, rightward rates $c_R(i)$ ($i \to i + 1$), and leftward
rates $c_L(i)$ ($i + 1 \to i$). Using harmonic uniqueness from
`PaperLib.Probability.MarkovChain.ConductanceDigraph`, we establish closed-form resistance-sum
formulas for two-set exit probabilities, the homogeneous $1 / (N + 1)$ formula, first-return exit
distributions from an interior splitting vertex, and two-segment rational splitting identities.

## Main declarations

* `ProbabilityTheory.chainDigraph`, `ProbabilityTheory.chainDigraph_interior`,
  `ProbabilityTheory.chainDigraph_boundary`, `ProbabilityTheory.chainDigraph_rate`,
  `ProbabilityTheory.chainDigraph_outRate_interior`,
  `ProbabilityTheory.chainDigraph_hasNoBoundaryEdges`,
  `ProbabilityTheory.chainDigraph_isIrreducible`.
* `ProbabilityTheory.chainWeight`, `ProbabilityTheory.chainPrefixSum`,
  `ProbabilityTheory.chainDigraph_exitProb_eq`, `ProbabilityTheory.chainDigraph_exitProb_one_eq`,
  `ProbabilityTheory.chainDigraph_exitProb_one_const_eq`,
  `ProbabilityTheory.chainDigraph_exitProb_zero_last`.
* `ProbabilityTheory.chainDigraph_firstReturn_split`,
  `ProbabilityTheory.chainDigraph_exitProb_split`,
  `ProbabilityTheory.exists_empty_interior_isIrreducible`.
-/

public section

open scoped ENNReal NNReal

namespace ProbabilityTheory

section ChainSplitting

/-- One-dimensional nearest-neighbor conductance digraph on `Fin (N + 2)` with interior
`{1, ..., N}`, boundary `{0, N + 1}`, right rates `cR i` (`i → i + 1`), and left rates `cL i`
(`i + 1 → i`). -/
def chainDigraph (N : ℕ) (cR cL : ℕ → ℝ≥0) : ConductanceDigraph (Fin (N + 2)) where
  interior := Finset.univ.filter fun x : Fin (N + 2) ↦ 0 < x.1 ∧ x.1 < N + 1
  boundary := {0, Fin.last (N + 1)}
  disjoint := Finset.disjoint_left.mpr fun x hx_int hx_bd ↦ by
    simp only [Finset.mem_filter, Finset.mem_univ, true_and, Finset.mem_insert,
      Finset.mem_singleton] at hx_int hx_bd
    rcases hx_bd with rfl | rfl <;> simp_all [Fin.last]
  cover := Finset.ext fun x ↦ by
    simp only [Finset.mem_union, Finset.mem_filter, Finset.mem_univ, true_and,
      Finset.mem_insert, Finset.mem_singleton, iff_true, Fin.ext_iff, Fin.val_zero, Fin.val_last]
    omega
  rate x y := if y.1 = x.1 + 1 then cR x.1 else if x.1 = y.1 + 1 then cL y.1 else 0
  rate_diag x := by simp

/-- Interior finset of `chainDigraph N cR cL`. -/
theorem chainDigraph_interior (N : ℕ) (cR cL : ℕ → ℝ≥0) :
    (chainDigraph N cR cL).interior =
      Finset.univ.filter fun x : Fin (N + 2) ↦ 0 < x.1 ∧ x.1 < N + 1 := by rfl

@[simp, grind =] theorem mem_chainDigraph_interior (N : ℕ) (cR cL : ℕ → ℝ≥0) (x : Fin (N + 2)) :
    x ∈ (chainDigraph N cR cL).interior ↔ 0 < x.1 ∧ x.1 < N + 1 := by simp [chainDigraph]

/-- Boundary finset `{0, N + 1}` of `chainDigraph N cR cL`. -/
@[simp, grind =] theorem chainDigraph_boundary (N : ℕ) (cR cL : ℕ → ℝ≥0) :
    (chainDigraph N cR cL).boundary = {0, Fin.last (N + 1)} := by rfl

/-- Directed jump rate of `chainDigraph N cR cL`. -/
@[simp, grind =] theorem chainDigraph_rate (N : ℕ) (cR cL : ℕ → ℝ≥0) (x y : Fin (N + 2)) :
    (chainDigraph N cR cL).rate x y =
      if y.1 = x.1 + 1 then cR x.1 else if x.1 = y.1 + 1 then cL y.1 else 0 := by rfl

/-- When `0 < N`, the boundary endpoints `0` and `N + 1` of `chainDigraph N cR cL` have no direct
edge between them. -/
theorem chainDigraph_hasNoBoundaryEdges {N : ℕ} (hN : 0 < N) (cR cL : ℕ → ℝ≥0) :
    (chainDigraph N cR cL).HasNoBoundaryEdges := by
  rw [ConductanceDigraph.hasNoBoundaryEdges_iff]
  intro x hx y hy
  simp only [chainDigraph_boundary, Finset.mem_insert, Finset.mem_singleton] at hx hy
  rcases hx with rfl | rfl <;> rcases hy with rfl | rfl <;> simp [Fin.val_last] <;> omega

/-- Resistance step weight $w_i = \prod_{j=0}^{i-1} c_L(j) / c_R(j + 1)$ for a 1D chain. -/
noncomputable def chainWeight (cR cL : ℕ → ℝ≥0) : ℕ → ℝ≥0
  | 0 => 1
  | i + 1 => chainWeight cR cL i * cL i / cR (i + 1)

/-- Prefix sum $S_m = \sum_{i = 0}^{m - 1} w_i$ of resistance step weights. -/
noncomputable def chainPrefixSum (cR cL : ℕ → ℝ≥0) (m : ℕ) : ℝ≥0 :=
  ∑ i ∈ Finset.range m, chainWeight cR cL i

@[simp, grind =] theorem chainWeight_zero (cR cL : ℕ → ℝ≥0) : chainWeight cR cL 0 = 1 := by rfl

@[simp, grind =] theorem chainWeight_succ (cR cL : ℕ → ℝ≥0) (i : ℕ) :
    chainWeight cR cL (i + 1) = chainWeight cR cL i * cL i / cR (i + 1) := by rfl

theorem chainPrefixSum_def (cR cL : ℕ → ℝ≥0) (m : ℕ) :
    chainPrefixSum cR cL m = ∑ i ∈ Finset.range m, chainWeight cR cL i := by rfl

@[simp, grind =] theorem chainPrefixSum_zero (cR cL : ℕ → ℝ≥0) :
    chainPrefixSum cR cL 0 = 0 := by simp [chainPrefixSum]

theorem chainPrefixSum_succ (cR cL : ℕ → ℝ≥0) (m : ℕ) :
    chainPrefixSum cR cL (m + 1) = chainPrefixSum cR cL m + chainWeight cR cL m :=
  Finset.sum_range_succ (chainWeight cR cL) m

private lemma chainWeight_pos (cR cL : ℕ → ℝ≥0) (m : ℕ)
    (hcR : ∀ i, 1 ≤ i → i ≤ m → 0 < cR i) (hcL : ∀ i, i < m → 0 < cL i) :
    0 < chainWeight cR cL m := by
  induction m with
  | zero => simp
  | succ m ih =>
    rw [chainWeight_succ]
    exact div_pos (mul_pos (ih (fun i h1 h2 ↦ hcR i h1 (by omega)) (fun i hi ↦ hcL i (by omega)))
      (hcL m (by omega))) (hcR (m + 1) (by omega) (by omega))

/-- Detailed-balance recurrence $c_R(i + 1)\, w_{i+1} = c_L(i)\, w_i$ for resistance weights. -/
theorem cR_mul_chainWeight_succ (cR cL : ℕ → ℝ≥0) {i : ℕ} (hcR : 0 < cR (i + 1)) :
    cR (i + 1) * chainWeight cR cL (i + 1) = cL i * chainWeight cR cL i := by
  rw [chainWeight_succ, mul_comm (chainWeight cR cL i), mul_div_cancel₀ _ hcR.ne']

private lemma chainPrefixSum_pos (cR cL : ℕ → ℝ≥0) (m : ℕ) :
    0 < chainPrefixSum cR cL (m + 1) :=
  lt_of_lt_of_le zero_lt_one <| by
    rw [chainPrefixSum, ← chainWeight_zero cR cL]
    exact Finset.single_le_sum (fun _ _ ↦ bot_le) (Finset.mem_range.mpr (Nat.zero_lt_succ m))

private lemma chainPrefixSum_step_real (fR fL : ℕ → ℝ≥0) {m : ℕ} (hfR : 0 < fR (m + 1)) :
    (fR (m + 1) : ℝ) * (chainPrefixSum fR fL (m + 2) : ℝ) +
      (fL m : ℝ) * (chainPrefixSum fR fL m : ℝ) =
    ((fR (m + 1) : ℝ) + (fL m : ℝ)) * (chainPrefixSum fR fL (m + 1) : ℝ) := by
  have h1 := chainPrefixSum_succ fR fL (m + 1)
  have h0 := chainPrefixSum_succ fR fL m
  have hw := cR_mul_chainWeight_succ fR fL hfR
  exact_mod_cast (by
    calc fR (m + 1) * chainPrefixSum fR fL (m + 2) + fL m * chainPrefixSum fR fL m
        = fR (m + 1) * (chainPrefixSum fR fL (m + 1) + chainWeight fR fL (m + 1)) +
            fL m * chainPrefixSum fR fL m := by rw [h1]
      _ = fR (m + 1) * chainPrefixSum fR fL (m + 1) +
            fL m * (chainPrefixSum fR fL m + chainWeight fR fL m) := by
          rw [mul_add, add_assoc, hw, add_comm (fL m * chainWeight fR fL m), ← mul_add]
      _ = (fR (m + 1) + fL m) * chainPrefixSum fR fL (m + 1) := by rw [← h0, add_mul])

private lemma chainDigraph_sum_interior {M : Type*} [AddCommMonoid M]
    (N : ℕ) (cR cL : ℕ → ℝ≥0) {x : Fin (N + 2)} (hx0 : 0 < x.1) (hxN : x.1 < N + 1)
    (g : Fin (N + 2) → ℝ≥0 → M) (hg0 : ∀ y, g y 0 = 0) :
    (∑ y : Fin (N + 2), g y ((chainDigraph N cR cL).rate x y)) =
      g ⟨x.1 + 1, by omega⟩ (cR x.1) + g ⟨x.1 - 1, by omega⟩ (cL (x.1 - 1)) := by
  let xR : Fin (N + 2) := ⟨x.1 + 1, by omega⟩; let xL : Fin (N + 2) := ⟨x.1 - 1, by omega⟩
  have hxR_val : xR.1 = x.1 + 1 := rfl; have hxL_val : xL.1 = x.1 - 1 := rfl
  have hterm : ∀ y : Fin (N + 2), g y ((chainDigraph N cR cL).rate x y) =
      (if y = xR then g xR (cR x.1) else 0) + (if y = xL then g xL (cL (x.1 - 1)) else 0) := by
    intro y
    by_cases hyR : y = xR
    · subst hyR; have hne : xR ≠ xL := Fin.ne_of_val_ne (by omega)
      rw [chainDigraph_rate, if_pos hxR_val, if_pos rfl, if_neg hne, add_zero]
    · by_cases hyL : y = xL
      · subst hyL
        rw [chainDigraph_rate, if_neg (by omega), if_pos (by omega),
          if_neg hyR, if_pos rfl, zero_add]
      · have hyR' : ¬ y.1 = x.1 + 1 := fun h ↦ hyR (Fin.ext h)
        have hyL' : ¬ x.1 = y.1 + 1 := fun h ↦ hyL (Fin.ext (by omega))
        rw [chainDigraph_rate, if_neg hyR', if_neg hyL', hg0,
          if_neg hyR, if_neg hyL, add_zero]
  simp_rw [hterm]; rw [Finset.sum_add_distrib, Finset.sum_ite_eq', Finset.sum_ite_eq']
  simp only [Finset.mem_univ, ↓reduceIte]; rfl

/-- Total outgoing rate `cR x + cL (x - 1)` at any interior vertex `0 < x < N + 1` of
`chainDigraph N cR cL`. -/
theorem chainDigraph_outRate_interior (N : ℕ) (cR cL : ℕ → ℝ≥0)
    {x : Fin (N + 2)} (hx0 : 0 < x.1) (hxN : x.1 < N + 1) :
    (chainDigraph N cR cL).outRate x = cR x.1 + cL (x.1 - 1) := by
  rw [ConductanceDigraph.outRate_def]
  exact chainDigraph_sum_interior N cR cL hx0 hxN (fun _ r ↦ r) (fun _ ↦ rfl)

private lemma chainDigraph_hasPosPath_last (N : ℕ) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N → 0 < cR i) :
    ∀ (d : ℕ) (x : Fin (N + 2)), 0 < x.1 → x.1 + d = N + 1 →
      (chainDigraph N cR cL).HasPosPath x (Fin.last (N + 1)) := by
  intro d; induction d with
  | zero =>
    intro x _ hxd; rw [show x = Fin.last (N + 1) from Fin.ext (by rw [Fin.val_last]; omega)]
    exact ConductanceDigraph.HasPosPath.refl _ _
  | succ d ih =>
    intro x hx0 hxd; let x' : Fin (N + 2) := ⟨x.1 + 1, by omega⟩
    exact (ConductanceDigraph.HasPosPath.single (by simp [x', hcR x.1 hx0 (by omega)])).trans
      (ih x' (by simp [x']) (by simp [x']; omega))

private lemma chainDigraph_hasPosPath_down (N : ℕ) (cR cL : ℕ → ℝ≥0)
    (hcL : ∀ i, i < N → 0 < cL i) :
    ∀ (d : ℕ) (w y : Fin (N + 2)), y.1 + d = w.1 → w.1 ≤ N →
      (chainDigraph N cR cL).HasPosPath w y := by
  intro d; induction d with
  | zero =>
    intro w y hdw _; rw [show w = y from Fin.ext (by omega)]
    exact ConductanceDigraph.HasPosPath.refl _ _
  | succ d ih =>
    intro w y hdw hwN; let w' : Fin (N + 2) := ⟨w.1 - 1, by omega⟩
    have hstep : 0 < (chainDigraph N cR cL).rate w w' := by
      rw [chainDigraph_rate, if_neg (by simp [w']), if_pos (by simp [w']; omega)]
      exact hcL (w.1 - 1) (by omega)
    exact (ConductanceDigraph.HasPosPath.single hstep).trans
      (ih w' y (by simp [w']; omega) (by simp [w']; omega))

private lemma chainDigraph_reach_of_mem (N : ℕ) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N → 0 < cR i) {S : Set (Fin (N + 2))}
    (h0 : (0 : Fin (N + 2)) ∈ S) (hN : Fin.last (N + 1) ∈ S) :
    ∀ y ∉ S, 0 < (chainDigraph N cR cL).outRate y ∧
      ∃ z ∈ S, (chainDigraph N cR cL).HasPosPath y z := by
  intro y hy
  have hy0 : 0 < y.1 := Fin.pos_iff_ne_zero.mpr (fun h ↦ hy (h ▸ h0))
  have hyN : y.1 < N + 1 := Fin.lt_last_iff_ne_last.mpr (fun h ↦ hy (h ▸ hN))
  have hout : 0 < (chainDigraph N cR cL).outRate y := by
    rw [chainDigraph_outRate_interior N cR cL hy0 hyN]
    exact lt_of_lt_of_le (hcR y.1 hy0 (by omega)) le_self_add
  exact ⟨hout, Fin.last (N + 1), hN,
    chainDigraph_hasPosPath_last N cR cL hcR (N + 1 - y.1) y hy0 (by omega)⟩

/-- Irreducibility of `chainDigraph N cR cL` whenever all edge rates `cR i` and `cL i` (`i ≤ N`)
are positive. -/
theorem chainDigraph_isIrreducible (N : ℕ) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i ≤ N, 0 < cR i) (hcL : ∀ i ≤ N, 0 < cL i) :
    (chainDigraph N cR cL).IsIrreducible := by
  rw [ConductanceDigraph.isIrreducible_def]
  let G := chainDigraph N cR cL
  have hbd : ∀ x ∈ G.boundary, x = 0 ∨ x = Fin.last (N + 1) :=
    fun x hx ↦ by simpa [G] using hx
  have hint : ∀ y ∈ G.interior, 0 < y.1 ∧ y.1 < N + 1 :=
    fun y hy ↦ by simpa [G] using hy
  have h0_last : G.HasPosPath 0 (Fin.last (N + 1)) := by
    let x1 : Fin (N + 2) := ⟨1, by omega⟩
    exact (ConductanceDigraph.HasPosPath.single (by simp [G, x1, hcR 0 (Nat.zero_le N)])).trans
      (chainDigraph_hasPosPath_last N cR cL (fun i _ hi ↦ hcR i hi) N x1 (by simp [x1])
        (by simp [x1]; omega))
  have hlast_down : ∀ y : Fin (N + 2), y.1 ≤ N → G.HasPosPath (Fin.last (N + 1)) y := by
    intro y hyN; let xN : Fin (N + 2) := ⟨N, by omega⟩
    have hs : 0 < G.rate (Fin.last (N + 1)) xN := by
      rw [chainDigraph_rate, if_neg (by simp [xN]; omega), if_pos (by simp [xN])]
      exact hcL N le_rfl
    exact (ConductanceDigraph.HasPosPath.single hs).trans
      (chainDigraph_hasPosPath_down N cR cL (fun i hi ↦ hcL i hi.le) (N - y.1) xN y
        (by simp [xN]; omega) (by simp [xN]))
  refine ⟨⟨0, by simp⟩, fun y hy ↦ ?_, fun x hx y hy ↦ ?_,
    fun y hy z hz ↦ ?_, fun x hx z hz ↦ ?_⟩
  · obtain ⟨hy0, hyN⟩ := hint y hy; rw [chainDigraph_outRate_interior N cR cL hy0 hyN]
    exact lt_of_lt_of_le (hcR y.1 (by omega)) le_self_add
  · obtain ⟨_, hyN⟩ := hint y hy
    rcases hbd x hx with rfl | rfl
    · exact h0_last.trans (hlast_down y (by omega))
    · exact hlast_down y (by omega)
  · obtain ⟨hy0, hyN⟩ := hint y hy
    have hy_last := chainDigraph_hasPosPath_last N cR cL (fun i _ hi ↦ hcR i hi)
      (N + 1 - y.1) y hy0 (by omega)
    rcases hbd z hz with rfl | rfl
    · exact hy_last.trans (hlast_down 0 (Nat.zero_le N))
    · exact hy_last
  · rcases hbd x hx with rfl | rfl <;> rcases hbd z hz with rfl | rfl
    · exact ConductanceDigraph.HasPosPath.refl G 0
    · exact h0_last
    · exact hlast_down 0 (Nat.zero_le N)
    · exact ConductanceDigraph.HasPosPath.refl G (Fin.last (N + 1))

/-- Closed-form resistance formula for two-set exit probabilities on `chainDigraph N cR cL`. -/
theorem chainDigraph_exitProb_eq (N : ℕ) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N → 0 < cR i) (x : Fin (N + 2)) :
    (chainDigraph N cR cL).exitProb {Fin.last (N + 1)} {0} x =
      ((chainPrefixSum cR cL x.1 / chainPrefixSum cR cL (N + 1) : ℝ≥0) : ℝ≥0∞) := by
  let G := chainDigraph N cR cL; let S : ℝ≥0 := chainPrefixSum cR cL (N + 1)
  have hS_pos : 0 < S := chainPrefixSum_pos cR cL N
  let u : Fin (N + 2) → ℝ≥0 := fun z ↦ chainPrefixSum cR cL z.1 / S
  have hdisj : Disjoint ({Fin.last (N + 1)} : Set (Fin (N + 2))) {0} :=
    Set.disjoint_singleton.mpr (fun h ↦ by simp [Fin.ext_iff] at h)
  have huharm : ∀ y ∉ ({Fin.last (N + 1)} ∪ {0} : Set (Fin (N + 2))),
      (G.outRate y : ℝ) * u y = ∑ z : Fin (N + 2), (G.rate y z : ℝ) * u z := by
    intro y hy
    have hy0 : 0 < y.1 := Fin.pos_iff_ne_zero.mpr (fun h ↦ hy (Or.inr h))
    have hyN : y.1 < N + 1 := Fin.lt_last_iff_ne_last.mpr (fun h ↦ hy (Or.inl h))
    obtain ⟨m, hm, hym⟩ : ∃ m < N, y.1 = m + 1 := ⟨y.1 - 1, by omega, by omega⟩
    have hsum_y : ∑ z : Fin (N + 2), (G.rate y z : ℝ) * u z =
        (cR (m + 1) : ℝ) * u ⟨y.1 + 1, by omega⟩ + (cL m : ℝ) * u ⟨y.1 - 1, by omega⟩ := by
      simpa [G, hym] using chainDigraph_sum_interior N cR cL hy0 hyN
        (fun z r ↦ (r : ℝ) * u z) (fun _ ↦ by simp)
    have hout_y : (G.outRate y : ℝ) = (cR (m + 1) : ℝ) + (cL m : ℝ) := by
      simpa [G, hym] using congrArg (fun r : ℝ≥0 ↦ (r : ℝ))
        (chainDigraph_outRate_interior N cR cL hy0 hyN)
    have hstep := chainPrefixSum_step_real cR cL (hcR (m + 1) (by omega) (by omega))
    rw [hsum_y, hout_y]
    simp only [u, hym, show m + 1 + 1 = m + 2 by rfl, show m + 1 - 1 = m by rfl]; push_cast
    have hS_ne : (S : ℝ) ≠ 0 := (NNReal.coe_pos.mpr hS_pos).ne'
    field_simp; linarith
  exact (G.eq_exitProb_of_harmonic hdisj
    (chainDigraph_reach_of_mem N cR cL hcR (Or.inr rfl) (Or.inl rfl))
    (by rintro y rfl; simp [u, S, div_self hS_pos.ne'])
    (by rintro y rfl; simp [u]) huharm x).symm

/-- Closed-form resistance exit probability from vertex `1` on `chainDigraph N cR cL`. -/
theorem chainDigraph_exitProb_one_eq (N : ℕ) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N → 0 < cR i) :
    (chainDigraph N cR cL).exitProb {Fin.last (N + 1)} {0} ⟨1, by omega⟩ =
      ((1 / ∑ i ∈ Finset.range (N + 1), chainWeight cR cL i : ℝ≥0) : ℝ≥0∞) := by
  rw [chainDigraph_exitProb_eq N cR cL hcR ⟨1, by omega⟩]; simp [chainPrefixSum]

/-- Homogeneous unit-rate specialization: on `chainDigraph N 1 1`, the exit probability from `1`
to `N + 1` before `0` equals `1 / (N + 1)`. -/
theorem chainDigraph_exitProb_one_const_eq (N : ℕ) :
    (chainDigraph N (fun _ ↦ 1) (fun _ ↦ 1)).exitProb {Fin.last (N + 1)} {0} ⟨1, by omega⟩ =
      ((1 / ((N + 1 : ℕ) : ℝ≥0) : ℝ≥0) : ℝ≥0∞) := by
  rw [chainDigraph_exitProb_one_eq N _ _ (fun _ _ _ ↦ zero_lt_one)]
  have hw : ∀ i, chainWeight (fun _ ↦ (1 : ℝ≥0)) (fun _ ↦ (1 : ℝ≥0)) i = 1 := fun i ↦ by
    induction i with | zero => rfl | succ i ih => simp [ih]
  simp [hw]

/-- Closed-form exit probability of hitting `0` before `M + 1` starting from `M` on
`chainDigraph M fR fL`. -/
theorem chainDigraph_exitProb_zero_last (M : ℕ) (fR fL : ℕ → ℝ≥0)
    (hfR : ∀ i, 1 ≤ i → i ≤ M → 0 < fR i) :
    (chainDigraph M fR fL).exitProb {0} {Fin.last (M + 1)} ⟨M, by omega⟩ =
      ((chainWeight fR fL M / chainPrefixSum fR fL (M + 1) : ℝ≥0) : ℝ≥0∞) := by
  let GM := chainDigraph M fR fL
  have hdisjM : Disjoint ({Fin.last (M + 1)} : Set (Fin (M + 2))) {0} :=
    Set.disjoint_singleton.mpr (fun h ↦ by simp [Fin.ext_iff] at h)
  have hadd := GM.exitProb_add_swap_eq_one hdisjM
    (chainDigraph_reach_of_mem M fR fL hfR (Or.inr rfl) (Or.inl rfl)) ⟨M, by omega⟩
  have hf := chainDigraph_exitProb_eq M fR fL hfR ⟨M, by omega⟩
  have hSM_pos : 0 < chainPrefixSum fR fL (M + 1) := chainPrefixSum_pos fR fL M
  have hsum_rel : chainWeight fR fL M / chainPrefixSum fR fL (M + 1) +
      chainPrefixSum fR fL M / chainPrefixSum fR fL (M + 1) = 1 := by
    rw [← add_div, add_comm, ← chainPrefixSum_succ, div_self hSM_pos.ne']
  have hadd_coe : ((chainWeight fR fL M / chainPrefixSum fR fL (M + 1) : ℝ≥0) : ℝ≥0∞) +
      ((chainPrefixSum fR fL M / chainPrefixSum fR fL (M + 1) : ℝ≥0) : ℝ≥0∞) = 1 := by
    rw [← ENNReal.coe_add, hsum_rel, ENNReal.coe_one]
  rw [hf, add_comm] at hadd
  exact (ENNReal.add_left_inj ENNReal.coe_ne_top).mp (hadd.trans hadd_coe.symm)

private lemma chainWeight_shift (cR cL : ℕ → ℝ≥0) (k m : ℕ) :
    chainWeight (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i)) m * chainWeight cR cL (k + 1) =
      chainWeight cR cL (k + 1 + m) := by
  induction m with
  | zero => simp
  | succ m ih =>
    rw [chainWeight_succ, div_mul_eq_mul_div, mul_right_comm, ih,
      show k + 1 + (m + 1) = (k + 1 + m) + 1 by omega, chainWeight_succ]

private lemma chainPrefixSum_shift (cR cL : ℕ → ℝ≥0) (k M : ℕ) :
    chainPrefixSum (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i)) M *
        chainWeight cR cL (k + 1) + chainPrefixSum cR cL (k + 1) =
      chainPrefixSum cR cL (k + 1 + M) := by
  simp only [chainPrefixSum, Finset.sum_mul, chainWeight_shift]
  rw [add_comm, ← Finset.sum_range_add]

private lemma chainDigraph_exitProb_split_right (N k : ℕ) (hk : k ≤ N) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N + 1 → 0 < cR i) :
    let x₀ : Fin (N + 3) := ⟨k + 1, by omega⟩
    (chainDigraph (N + 1) cR cL).exitProb {Fin.last (N + 2)} {0, x₀} ⟨k + 2, by omega⟩ =
      ((1 / chainPrefixSum (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i)) (N - k + 1) :
        ℝ≥0) : ℝ≥0∞) ∧
    (chainDigraph (N + 1) cR cL).exitProb {Fin.last (N + 2)} {0, x₀} ⟨k, by omega⟩ = 0 := by
  intro x₀; let G := chainDigraph (N + 1) cR cL
  let cR' : ℕ → ℝ≥0 := fun i ↦ cR (k + 1 + i); let cL' : ℕ → ℝ≥0 := fun i ↦ cL (k + 1 + i)
  let S' : ℝ≥0 := chainPrefixSum cR' cL' (N - k + 1)
  have hS' : 0 < S' := chainPrefixSum_pos cR' cL' (N - k)
  let u : Fin (N + 3) → ℝ≥0 :=
    fun y ↦ if k + 1 ≤ y.1 then chainPrefixSum cR' cL' (y.1 - (k + 1)) / S' else 0
  have hdisj : Disjoint ({Fin.last (N + 2)} : Set (Fin (N + 3))) {0, x₀} :=
    Set.disjoint_singleton_left.mpr (by simp [x₀, Fin.ext_iff]; omega)
  have huharm : ∀ y ∉ ({Fin.last (N + 2)} ∪ {0, x₀} : Set (Fin (N + 3))),
      (G.outRate y : ℝ) * u y = ∑ z : Fin (N + 3), (G.rate y z : ℝ) * u z := by
    intro y hy
    have hy0 : 0 < y.1 := Fin.pos_iff_ne_zero.mpr (fun h ↦ hy (Or.inr (Or.inl h)))
    have hyN : y.1 < N + 2 := Fin.lt_last_iff_ne_last.mpr (fun h ↦ hy (Or.inl h))
    have hyk : y.1 ≠ k + 1 := fun h ↦ hy (Or.inr (Or.inr (Fin.ext h)))
    have hsum_y := chainDigraph_sum_interior (N + 1) cR cL hy0 hyN
      (fun z r ↦ (r : ℝ) * u z) (fun _ ↦ by simp)
    have hout_y := congrArg (fun r : ℝ≥0 ↦ (r : ℝ))
      (chainDigraph_outRate_interior (N + 1) cR cL hy0 hyN)
    by_cases hlt : y.1 < k + 1
    · have hu0 : u y = 0 := by dsimp only [u]; exact if_neg (by omega)
      have huL : u ⟨y.1 - 1, by omega⟩ = 0 := by
        dsimp only [u]; exact if_neg (show ¬ k + 1 ≤ y.1 - 1 by omega)
      have huR : u ⟨y.1 + 1, by omega⟩ = 0 := by
        dsimp only [u]
        by_cases h1 : y.1 + 1 = k + 1
        · rw [if_pos (show k + 1 ≤ y.1 + 1 by omega),
            show (⟨y.1 + 1, by omega⟩ : Fin (N + 3)).1 - (k + 1) = 0 from
              show y.1 + 1 - (k + 1) = 0 by omega]; simp
        · exact if_neg (show ¬ k + 1 ≤ y.1 + 1 by omega)
      rw [hsum_y, hu0, huR, huL]; simp
    · obtain ⟨m, hm, hym⟩ : ∃ m < N - k, y.1 = k + 1 + (m + 1) :=
        ⟨y.1 - (k + 2), by omega, by omega⟩
      have hu_at : ∀ a ha t, k + 1 ≤ a → a - (k + 1) = t →
          u ⟨a, ha⟩ = chainPrefixSum cR' cL' t / S' :=
        fun a ha t h1 h2 ↦ by dsimp only [u]; rw [if_pos h1, h2]
      have hu_eq := hu_at y.1 y.2 (m + 1) (by omega) (by omega)
      have huR_eq := hu_at (y.1 + 1) (by omega) (m + 2) (by omega) (by omega)
      have huL_eq := hu_at (y.1 - 1) (by omega) m (by omega) (by omega)
      have hcR_eq : cR y.1 = cR' (m + 1) := by simp [cR', hym]
      have hcL_eq : cL (y.1 - 1) = cL' m := by simp [cL', show y.1 - 1 = k + 1 + m by omega]
      have hstep := chainPrefixSum_step_real cR' cL' (hcR (k + 1 + (m + 1)) (by omega) (by omega))
      rw [hsum_y, hout_y, hu_eq, huR_eq, huL_eq, hcR_eq, hcL_eq]; push_cast
      have hS_ne : (S' : ℝ) ≠ 0 := (NNReal.coe_pos.mpr hS').ne'
      field_simp; linarith
  have hexit := G.eq_exitProb_of_harmonic hdisj
    (chainDigraph_reach_of_mem (N + 1) cR cL hcR (Or.inr (Or.inl rfl)) (Or.inl rfl))
    (by
      rintro y rfl; dsimp only [u]
      rw [if_pos (by simp only [Fin.val_last]; omega),
        show (Fin.last (N + 2)).1 - (k + 1) = N - k + 1 by simp only [Fin.val_last]; omega]
      exact div_self hS'.ne')
    (by
      rintro y (rfl | rfl) <;> dsimp only [u]
      · exact if_neg (by simp only [Fin.val_zero]; omega)
      · rw [if_pos (show k + 1 ≤ k + 1 by omega)]; dsimp only [x₀]; simp)
    huharm
  refine ⟨?_, ?_⟩
  · rw [← hexit ⟨k + 2, by omega⟩]; dsimp only [u]
    rw [if_pos (show k + 1 ≤ k + 2 by omega),
      show (⟨k + 2, by omega⟩ : Fin (N + 3)).1 - (k + 1) = 1 from show k + 2 - (k + 1) = 1 by omega]
    simp only [chainPrefixSum, Finset.sum_range_one, chainWeight_zero]; rfl
  · rw [← hexit ⟨k, by omega⟩,
      show u ⟨k, by omega⟩ = 0 from if_neg (show ¬ k + 1 ≤ k by omega), ENNReal.coe_zero]

private lemma chainDigraph_exitProb_split_left (N k : ℕ) (hk : k ≤ N) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N + 1 → 0 < cR i) :
    let x₀ : Fin (N + 3) := ⟨k + 1, by omega⟩
    (chainDigraph (N + 1) cR cL).exitProb {0} {x₀, Fin.last (N + 2)} ⟨k, by omega⟩ =
      ((chainWeight cR cL k / chainPrefixSum cR cL (k + 1) : ℝ≥0) : ℝ≥0∞) ∧
    (chainDigraph (N + 1) cR cL).exitProb {0} {x₀, Fin.last (N + 2)} ⟨k + 2, by omega⟩ = 0 := by
  intro x₀; let G := chainDigraph (N + 1) cR cL; let S : ℝ≥0 := chainPrefixSum cR cL (k + 1)
  have hS : 0 < S := chainPrefixSum_pos cR cL k
  let v : Fin (N + 3) → ℝ≥0 :=
    fun y ↦ if y.1 ≤ k + 1 then (S - chainPrefixSum cR cL y.1) / S else 0
  have hS_mono : ∀ {m : ℕ}, m ≤ k + 1 → chainPrefixSum cR cL m ≤ S := fun hm ↦
    Finset.sum_le_sum_of_subset_of_nonneg (Finset.range_mono hm) (fun _ _ _ ↦ bot_le)
  have hdisj : Disjoint ({0} : Set (Fin (N + 3))) {x₀, Fin.last (N + 2)} :=
    Set.disjoint_singleton_left.mpr (by simp [x₀, Fin.ext_iff])
  have hvharm : ∀ y ∉ ({0} ∪ {x₀, Fin.last (N + 2)} : Set (Fin (N + 3))),
      (G.outRate y : ℝ) * v y = ∑ z : Fin (N + 3), (G.rate y z : ℝ) * v z := by
    intro y hy
    have hy0 : 0 < y.1 := Fin.pos_iff_ne_zero.mpr (fun h ↦ hy (Or.inl h))
    have hyN : y.1 < N + 2 := Fin.lt_last_iff_ne_last.mpr (fun h ↦ hy (Or.inr (Or.inr h)))
    have hyk : y.1 ≠ k + 1 := fun h ↦ hy (Or.inr (Or.inl (Fin.ext h)))
    have hsum_y := chainDigraph_sum_interior (N + 1) cR cL hy0 hyN
      (fun z r ↦ (r : ℝ) * v z) (fun _ ↦ by simp)
    have hout_y := congrArg (fun r : ℝ≥0 ↦ (r : ℝ))
      (chainDigraph_outRate_interior (N + 1) cR cL hy0 hyN)
    by_cases hgt : k + 1 < y.1
    · have hv0 : v y = 0 := by dsimp only [v]; exact if_neg (by omega)
      have hvR : v ⟨y.1 + 1, by omega⟩ = 0 := by
        dsimp only [v]; exact if_neg (show ¬ y.1 + 1 ≤ k + 1 by omega)
      have hvL : v ⟨y.1 - 1, by omega⟩ = 0 := by
        dsimp only [v]
        by_cases h1 : y.1 - 1 = k + 1
        · rw [if_pos (show y.1 - 1 ≤ k + 1 by omega), h1, tsub_self, zero_div]
        · exact if_neg (show ¬ y.1 - 1 ≤ k + 1 by omega)
      rw [hsum_y, hv0, hvR, hvL]; simp
    · obtain ⟨m, hm, hym⟩ : ∃ m < k, y.1 = m + 1 := ⟨y.1 - 1, by omega, by omega⟩
      have hv_at : ∀ a ha t, a ≤ k + 1 → a = t →
          (v ⟨a, ha⟩ : ℝ) = ((S : ℝ) - (chainPrefixSum cR cL t : ℝ)) / (S : ℝ) :=
        fun a ha t h1 h2 ↦ by
          dsimp only [v]
          rw [if_pos h1, h2, NNReal.coe_div, NNReal.coe_sub (hS_mono (h2 ▸ h1))]
      have hv_real := hv_at y.1 y.2 (m + 1) (by omega) hym
      have hvR_real := hv_at (y.1 + 1) (by omega) (m + 2) (by omega) (by omega)
      have hvL_real := hv_at (y.1 - 1) (by omega) m (by omega) (by omega)
      have hstep := chainPrefixSum_step_real cR cL (hcR (m + 1) (by omega) (by omega))
      rw [hsum_y, hout_y, hv_real, hvR_real, hvL_real]
      simp only [hym, show m + 1 - 1 = m by rfl, NNReal.coe_add]
      have hS_ne : (S : ℝ) ≠ 0 := (NNReal.coe_pos.mpr hS).ne'
      field_simp; linarith
  have hexit := G.eq_exitProb_of_harmonic hdisj
    (chainDigraph_reach_of_mem (N + 1) cR cL hcR (Or.inl rfl) (Or.inr (Or.inr rfl)))
    (by
      rintro y rfl; dsimp only [v]; rw [if_pos (by simp only [Fin.val_zero]; omega)]
      simp [div_self hS.ne'])
    (by
      rintro y (rfl | rfl) <;> dsimp only [v]
      · rw [if_pos (show k + 1 ≤ k + 1 by omega)]; dsimp only [x₀]; rw [tsub_self, zero_div]
      · exact if_neg (by simp only [Fin.val_last]; omega)) hvharm
  refine ⟨?_, ?_⟩
  · rw [← hexit ⟨k, by omega⟩]; dsimp only [v]
    rw [if_pos (show k ≤ k + 1 by omega),
      show S - chainPrefixSum cR cL k = chainWeight cR cL k from by
        rw [show S = chainPrefixSum cR cL k + chainWeight cR cL k from
          chainPrefixSum_succ cR cL k, add_tsub_cancel_left]]
  · rw [← hexit ⟨k + 2, by omega⟩,
      show v ⟨k + 2, by omega⟩ = 0 from if_neg (show ¬ k + 2 ≤ k + 1 by omega),
      ENNReal.coe_zero]

/-- First-return exit probabilities from an interior splitting vertex `k + 1` to `{0, k + 1, N + 2}`
on `chainDigraph (N + 1) cR cL`. -/
theorem chainDigraph_firstReturn_split (N k : ℕ) (hk : k ≤ N) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N + 1 → 0 < cR i) :
    let x₀ : Fin (N + 3) := ⟨k + 1, by omega⟩
    (chainDigraph (N + 1) cR cL).firstReturnExitProb {0, x₀} {Fin.last (N + 2)} x₀ =
      ((cR (k + 1) : ℝ≥0∞) *
        (chainDigraph (N - k) (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i))).exitProb
          {Fin.last (N - k + 1)} {0} ⟨1, by omega⟩) /
      ((cR (k + 1) : ℝ≥0∞) + (cL k : ℝ≥0∞)) ∧
    (chainDigraph (N + 1) cR cL).firstReturnExitProb {x₀, Fin.last (N + 2)} {0} x₀ =
      ((cL k : ℝ≥0∞) *
        (chainDigraph k cR cL).exitProb {0} {Fin.last (k + 1)} ⟨k, by omega⟩) /
      ((cR (k + 1) : ℝ≥0∞) + (cL k : ℝ≥0∞)) := by
  intro x₀; let G := chainDigraph (N + 1) cR cL
  let cR' : ℕ → ℝ≥0 := fun i ↦ cR (k + 1 + i); let cL' : ℕ → ℝ≥0 := fun i ↦ cL (k + 1 + i)
  have hcRL : ∀ i, 1 ≤ i → i ≤ k → 0 < cR i := fun i h1 h2 ↦ hcR i h1 (by omega)
  have hcRR : ∀ i, 1 ≤ i → i ≤ N - k → 0 < cR' i :=
    fun i h1 h2 ↦ hcR (k + 1 + i) (by omega) (by omega)
  have hx0_pos : 0 < x₀.1 := by dsimp only [x₀]; omega
  have hx0_lt : x₀.1 < N + 2 := by dsimp only [x₀]; omega
  have hout : G.outRate x₀ = cR (k + 1) + cL k := by
    simpa [G, x₀] using chainDigraph_outRate_interior (N + 1) cR cL hx0_pos hx0_lt
  have hden_pos : 0 < cR (k + 1) + cL k :=
    lt_of_lt_of_le (hcR (k + 1) (by omega) (by omega)) le_self_add
  have hout_pos : 0 < G.outRate x₀ := hout ▸ hden_pos
  have hidx1 : (⟨x₀.1 + 1, by dsimp only [x₀]; omega⟩ : Fin (N + 3)) = ⟨k + 2, by omega⟩ := rfl
  have hidx0 : (⟨x₀.1 - 1, by dsimp only [x₀]; omega⟩ : Fin (N + 3)) = ⟨k, by omega⟩ := rfl
  obtain ⟨hR1, hR0⟩ := chainDigraph_exitProb_split_right N k hk cR cL hcR
  obtain ⟨hL1, hL0⟩ := chainDigraph_exitProb_split_left N k hk cR cL hcR
  refine ⟨?_, ?_⟩
  · rw [G.firstReturnExitProb_def, if_neg hout_pos.ne']
    have hsum := chainDigraph_sum_interior (N + 1) cR cL hx0_pos hx0_lt
      (fun y r ↦ ((r / G.outRate x₀ : ℝ≥0) : ℝ≥0∞) * G.exitProb {Fin.last (N + 2)} {0, x₀} y)
      (fun _ ↦ by simp)
    rw [hidx1, hidx0] at hsum; have hrR : cR x₀.1 = cR (k + 1) := rfl
    rw [hsum, hrR, hR1, hR0, mul_zero, add_zero, hout,
      chainDigraph_exitProb_one_eq (N - k) cR' cL' hcRR, ENNReal.coe_div hden_pos.ne',
      ENNReal.coe_add, div_eq_mul_inv, mul_right_comm, ← div_eq_mul_inv]; rfl
  · rw [G.firstReturnExitProb_def, if_neg hout_pos.ne']
    have hsum := chainDigraph_sum_interior (N + 1) cR cL hx0_pos hx0_lt
      (fun y r ↦ ((r / G.outRate x₀ : ℝ≥0) : ℝ≥0∞) * G.exitProb {0} {x₀, Fin.last (N + 2)} y)
      (fun _ ↦ by simp)
    rw [hidx1, hidx0] at hsum; have hrL : cL (x₀.1 - 1) = cL k := rfl
    rw [hsum, hrL, hL0, hL1, mul_zero, zero_add, hout,
      chainDigraph_exitProb_zero_last k cR cL hcRL, ENNReal.coe_div hden_pos.ne',
      ENNReal.coe_add, div_eq_mul_inv, mul_right_comm, ← div_eq_mul_inv]

/-- **Two-segment rational splitting identities for 1D chains.** On `Fin (N + 3)`, for any
interior splitting vertex `k + 1 ∈ {1, ..., N + 1}` (`k ≤ N`), the end-to-end exit probabilities
`p₁(N + 2, 0)` and `p_{N + 1}(0, N + 2)` factor rationally through the left subchain
`{0, ..., k + 1}` and right subchain `{k + 1, ..., N + 2}`. -/
theorem chainDigraph_exitProb_split (N k : ℕ) (hk : k ≤ N) (cR cL : ℕ → ℝ≥0)
    (hcR : ∀ i, 1 ≤ i → i ≤ N + 1 → 0 < cR i) (hcL : ∀ i, i ≤ N → 0 < cL i) :
    (chainDigraph (N + 1) cR cL).exitProb {Fin.last (N + 2)} {0} ⟨1, by omega⟩ =
      ((chainDigraph k cR cL).exitProb {Fin.last (k + 1)} {0} ⟨1, by omega⟩ *
        (cR (k + 1) : ℝ≥0∞) *
        (chainDigraph (N - k) (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i))).exitProb
          {Fin.last (N - k + 1)} {0} ⟨1, by omega⟩) /
      ((cR (k + 1) : ℝ≥0∞) *
        (chainDigraph (N - k) (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i))).exitProb
          {Fin.last (N - k + 1)} {0} ⟨1, by omega⟩ +
        (cL k : ℝ≥0∞) *
          (chainDigraph k cR cL).exitProb {0} {Fin.last (k + 1)} ⟨k, by omega⟩) ∧
    (chainDigraph (N + 1) cR cL).exitProb {0} {Fin.last (N + 2)} ⟨N + 1, by omega⟩ =
      ((chainDigraph (N - k) (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i))).exitProb
          {0} {Fin.last (N - k + 1)} ⟨N - k, by omega⟩ *
        (cL k : ℝ≥0∞) *
        (chainDigraph k cR cL).exitProb {0} {Fin.last (k + 1)} ⟨k, by omega⟩) /
      ((cR (k + 1) : ℝ≥0∞) *
        (chainDigraph (N - k) (fun i ↦ cR (k + 1 + i)) (fun i ↦ cL (k + 1 + i))).exitProb
          {Fin.last (N - k + 1)} {0} ⟨1, by omega⟩ +
        (cL k : ℝ≥0∞) *
          (chainDigraph k cR cL).exitProb {0} {Fin.last (k + 1)} ⟨k, by omega⟩) := by
  let cR' : ℕ → ℝ≥0 := fun i ↦ cR (k + 1 + i); let cL' : ℕ → ℝ≥0 := fun i ↦ cL (k + 1 + i)
  have hcRL : ∀ i, 1 ≤ i → i ≤ k → 0 < cR i := fun i h1 h2 ↦ hcR i h1 (by omega)
  have hcRR : ∀ i, 1 ≤ i → i ≤ N - k → 0 < cR' i :=
    fun i h1 h2 ↦ hcR (k + 1 + i) (by omega) (by omega)
  let w := chainWeight cR cL; let S := chainPrefixSum cR cL
  let w' := chainWeight cR' cL'; let S' := chainPrefixSum cR' cL'
  have hwk1 : 0 < w (k + 1) :=
    chainWeight_pos cR cL (k + 1) (fun i h1 h2 ↦ hcR i h1 (by omega)) (fun i hi ↦ hcL i (by omega))
  have hSk1 : 0 < S (k + 1) := chainPrefixSum_pos cR cL k
  have hSN2 : 0 < S (N + 2) := chainPrefixSum_pos cR cL (N + 1)
  have hS' : 0 < S' (N - k + 1) := chainPrefixSum_pos cR' cL' (N - k)
  have hMk : cR (k + 1) * w (k + 1) = cL k * w k :=
    cR_mul_chainWeight_succ cR cL (hcR (k + 1) (by omega) (by omega))
  have hS_split : S' (N - k + 1) * w (k + 1) + S (k + 1) = S (N + 2) := by
    have hs := chainPrefixSum_shift cR cL k (N - k + 1)
    rwa [show k + 1 + (N - k + 1) = N + 2 by omega] at hs
  have hw'_last : w' (N - k) * w (k + 1) = w (N + 1) := by
    have hw := chainWeight_shift cR cL k (N - k)
    rwa [show k + 1 + (N - k) = N + 1 by omega] at hw
  rw [chainDigraph_exitProb_one_eq (N + 1) cR cL hcR,
    chainDigraph_exitProb_zero_last (N + 1) cR cL hcR, chainDigraph_exitProb_one_eq k cR cL hcRL,
    chainDigraph_exitProb_one_eq (N - k) cR' cL' hcRR,
    chainDigraph_exitProb_zero_last (N - k) cR' cL' hcRR,
    chainDigraph_exitProb_zero_last k cR cL hcRL]
  change ((1 / S (N + 2) : ℝ≥0) : ℝ≥0∞) = _ ∧ ((w (N + 1) / S (N + 2) : ℝ≥0) : ℝ≥0∞) = _
  have hden_pos : 0 < cR (k + 1) * (1 / S' (N - k + 1)) + cL k * (w k / S (k + 1)) :=
    add_pos_of_pos_of_nonneg (mul_pos (hcR (k + 1) (by omega) (by omega)) (div_pos zero_lt_one hS'))
      bot_le
  have hMkR : (cL k : ℝ) * w k = cR (k + 1) * w (k + 1) := by exact_mod_cast hMk.symm
  have hSR : (S (N + 2) : ℝ) = (S' (N - k + 1) : ℝ) * (w (k + 1) : ℝ) + (S (k + 1) : ℝ) := by
    exact_mod_cast hS_split.symm
  have hwR : (w (N + 1) : ℝ) = (w' (N - k) : ℝ) * (w (k + 1) : ℝ) := by exact_mod_cast hw'_last.symm
  have h1 : (S (N + 2) : ℝ) ≠ 0 := (NNReal.coe_pos.mpr hSN2).ne'
  have h2 : (S (k + 1) : ℝ) ≠ 0 := (NNReal.coe_pos.mpr hSk1).ne'
  have h3 : (S' (N - k + 1) : ℝ) ≠ 0 := (NNReal.coe_pos.mpr hS').ne'
  have h4 : (cR (k + 1) : ℝ) ≠ 0 := (NNReal.coe_pos.mpr (hcR (k + 1) (by omega) (by omega))).ne'
  have h5 : (w (k + 1) : ℝ) ≠ 0 := (NNReal.coe_pos.mpr hwk1).ne'
  have alg1 : 1 / S (N + 2) = ((1 / S (k + 1)) * cR (k + 1) * (1 / S' (N - k + 1))) /
      (cR (k + 1) * (1 / S' (N - k + 1)) + cL k * (w k / S (k + 1))) := by
    apply NNReal.coe_injective; push_cast; dsimp only [S, S', w, w'] at hMkR hSR h1 h2 h3 h4 h5 ⊢
    field_simp; rw [hSR, mul_assoc (chainPrefixSum cR' cL' (N - k + 1) : ℝ), hMkR]; ring
  have alg2 : w (N + 1) / S (N + 2) = ((w' (N - k) / S' (N - k + 1)) * cL k * (w k / S (k + 1))) /
      (cR (k + 1) * (1 / S' (N - k + 1)) + cL k * (w k / S (k + 1))) := by
    apply NNReal.coe_injective; push_cast
    dsimp only [S, S', w, w'] at hMkR hSR hwR h1 h2 h3 h4 h5 ⊢
    field_simp; rw [hwR, hSR]; simp_rw [mul_assoc, hMkR]; ring
  refine ⟨?_, ?_⟩
  · rw [alg1, ENNReal.coe_div hden_pos.ne']; push_cast; rfl
  · rw [alg2, ENNReal.coe_div hden_pos.ne']; push_cast; rfl

/-- Non-vacuity witness on `Fin 2` (`interior = ∅`): the two-vertex unit-rate chain
`chainDigraph 0 1 1` is irreducible despite having an empty interior. -/
theorem exists_empty_interior_isIrreducible :
    ∃ G : ConductanceDigraph (Fin 2), G.interior = ∅ ∧ G.IsIrreducible := by
  let G := chainDigraph 0 (fun _ ↦ 1) (fun _ ↦ 1)
  refine ⟨G, ?_, chainDigraph_isIrreducible 0 _ _ (fun _ _ ↦ zero_lt_one) (fun _ _ ↦ zero_lt_one)⟩
  ext x; fin_cases x <;> simp [G]

end ChainSplitting

end ProbabilityTheory
