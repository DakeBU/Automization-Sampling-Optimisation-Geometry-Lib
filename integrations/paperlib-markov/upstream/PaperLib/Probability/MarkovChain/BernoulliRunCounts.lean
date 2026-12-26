module

public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Order.Interval.Finset.Nat

import Mathlib.Algebra.BigOperators.Fin
import Mathlib.Algebra.BigOperators.Intervals

/-!
# Maximal Success Runs, Run-Count Statistics, and Step-Block Partitions

This module develops the combinatorics of maximal contiguous `true`-runs in finite Boolean words
`List Bool` and `Fin n → Bool`, the run-count statistics `ProbabilityTheory.exactRunCount`
($E_{n,k}$) and `ProbabilityTheory.atLeastRunCount` ($G_{n,k}$), sharp capacity bounds, and the
exact correspondence with sequential step-block partitions induced by `M - 1` internal boundary
indicators across `M` steps.

## Main declarations

- `ProbabilityTheory.maximalRunLengths`, `ProbabilityTheory.trailingTrueRun`:
  ordered positive lengths of maximal contiguous `true`-runs separated by `false`, trailing
  `true`-suffix length, positivity, weight conservation `sum_maximalRunLengths`, separator packing
  `sum_map_succ_maximalRunLengths_le`, and right-append transition laws.
- `ProbabilityTheory.exactRunCount`, `ProbabilityTheory.atLeastRunCount`,
  `ProbabilityTheory.finExactRunCount`, `ProbabilityTheory.finAtLeastRunCount`:
  exact-$k$ and at-least-$k$ run counts on `List Bool` and `Fin n → Bool`, step decomposition
  `atLeastRunCount_eq_exactRunCount_add_succ`, antitonicity `atLeastRunCount_antitone`, sharp
  capacity bounds `atLeastRunCount_le_div` and `exactRunCount_le_div`, and simultaneous attainment
  `exists_exactRunCount_eq_div` for `1 ≤ k`.
- `ProbabilityTheory.stepBlockLengths`, `ProbabilityTheory.stepRunHistogram`,
  `ProbabilityTheory.stepBlockRep`:
  block-length partition of `M` sequential steps split by `M - 1` internal boundary indicators,
  integer-partition identity `sum_mul_stepRunHistogram`, exact bijections
  `stepRunHistogram_eq_exactRunCount` and `sum_stepRunHistogram_eq_atLeastRunCount` for `2 ≤ lam`,
  and the block-grouped sum identities `sum_succ_eq_sum_stepBlockLengths` and
  `sum_eq_sum_stepBlockLengths`.
-/

public section

namespace ProbabilityTheory

section MaximalRuns

private def maximalRunLengthsAux (cur : ℕ) : List Bool → List ℕ
  | [] => if cur = 0 then [] else [cur]
  | true :: bs => maximalRunLengthsAux (cur + 1) bs
  | false :: bs => if cur = 0 then maximalRunLengthsAux 0 bs else cur :: maximalRunLengthsAux 0 bs

/-- The ordered list of positive lengths (from left to right) of maximal contiguous `true`-runs in
`bs` separated by `false`. -/
def maximalRunLengths (bs : List Bool) : List ℕ :=
  maximalRunLengthsAux 0 bs

private lemma maximalRunLengthsAux_true_eq_takeWhile (cur : ℕ) (bs : List Bool) :
    maximalRunLengthsAux (cur + 1) bs =
      (cur + 1 + (bs.takeWhile (· == true)).length) ::
        maximalRunLengths (bs.dropWhile (· == true)) := by
  induction bs generalizing cur with
  | nil => simp [maximalRunLengths, maximalRunLengthsAux]
  | cons b bs ih =>
    cases b with
    | false => simp [maximalRunLengths, maximalRunLengthsAux]
    | true =>
      rw [maximalRunLengthsAux, ih (cur + 1), List.takeWhile_cons_of_pos (by simp),
        List.dropWhile_cons_of_pos (by simp), List.length_cons]
      congr 1; omega

lemma maximalRunLengths_def (bs : List Bool) :
    maximalRunLengths bs = match bs with
      | [] => []
      | false :: bs' => maximalRunLengths bs'
      | true :: bs' =>
        ((true :: bs').takeWhile (· == true)).length ::
          maximalRunLengths ((true :: bs').dropWhile (· == true)) := by
  cases bs with
  | nil => rfl
  | cons b bs' =>
    cases b with
    | false => rfl
    | true =>
      simpa [maximalRunLengths, maximalRunLengthsAux, Nat.add_comm] using
        maximalRunLengthsAux_true_eq_takeWhile 0 bs'

@[simp, grind =] lemma maximalRunLengths_nil : maximalRunLengths [] = [] := by rfl

@[simp, grind =] lemma maximalRunLengths_false_cons (bs : List Bool) :
    maximalRunLengths (false :: bs) = maximalRunLengths bs := by rfl

lemma maximalRunLengths_singleton_false : maximalRunLengths [false] = [] := by rfl

@[simp, grind =] lemma maximalRunLengths_singleton_true : maximalRunLengths [true] = [1] := by rfl

@[simp, grind =] lemma maximalRunLengths_true_false_cons (bs : List Bool) :
    maximalRunLengths (true :: false :: bs) = 1 :: maximalRunLengths bs := by rfl

private lemma maximalRunLengthsAux_append_false_cons (cur : ℕ) (bs₁ bs₂ : List Bool) :
    maximalRunLengthsAux cur (bs₁ ++ false :: bs₂) =
      maximalRunLengthsAux cur bs₁ ++ maximalRunLengths bs₂ := by
  induction bs₁ generalizing cur with
  | nil => cases cur <;> simp [maximalRunLengths, maximalRunLengthsAux]
  | cons b bs₁ ih =>
    cases b with
    | false => cases cur <;> simp [maximalRunLengthsAux, ih 0]
    | true => exact ih (cur + 1)

/-- Splitting a Boolean word across an explicit `false` separator concatenates its maximal
`true`-run length lists. -/
lemma maximalRunLengths_append_false_cons (bs₁ bs₂ : List Bool) :
    maximalRunLengths (bs₁ ++ false :: bs₂) =
      maximalRunLengths bs₁ ++ maximalRunLengths bs₂ :=
  maximalRunLengthsAux_append_false_cons 0 bs₁ bs₂

@[simp, grind =] lemma maximalRunLengths_append_singleton_false (bs : List Bool) :
    maximalRunLengths (bs ++ [false]) = maximalRunLengths bs := by
  simpa using maximalRunLengths_append_false_cons bs []

@[simp, grind =] lemma maximalRunLengths_replicate_false (n : ℕ) :
    maximalRunLengths (List.replicate n false) = [] := by
  induction n with
  | zero => rfl
  | succ n ih => simp [List.replicate_succ, ih]

private lemma maximalRunLengths_append_replicate_false (bs : List Bool) (n : ℕ) :
    maximalRunLengths (bs ++ List.replicate n false) = maximalRunLengths bs := by
  cases n with
  | zero => simp
  | succ n =>
    change maximalRunLengths (bs ++ false :: List.replicate n false) = maximalRunLengths bs
    rw [maximalRunLengths_append_false_cons, maximalRunLengths_replicate_false, List.append_nil]

private lemma maximalRunLengthsAux_replicate_true (cur n : ℕ) :
    maximalRunLengthsAux cur (List.replicate n true) =
      if cur + n = 0 then [] else [cur + n] := by
  induction n generalizing cur with
  | zero => simp [maximalRunLengthsAux]
  | succ n ih =>
    simpa [List.replicate_succ, maximalRunLengthsAux, Nat.add_right_comm, Nat.add_assoc] using
      ih (cur + 1)

/-- A non-empty word of `n` `true`s has a single maximal `true`-run of length `n`. -/
lemma maximalRunLengths_replicate_true {n : ℕ} (hn : 1 ≤ n) :
    maximalRunLengths (List.replicate n true) = [n] := by
  simpa [maximalRunLengths, show n ≠ 0 by omega] using maximalRunLengthsAux_replicate_true 0 n

/-- A block of `n ≥ 1` `true`s followed by `false :: bs` prepends `n` to `maximalRunLengths bs`. -/
lemma maximalRunLengths_replicate_true_append_false_cons {n : ℕ} (hn : 1 ≤ n) (bs : List Bool) :
    maximalRunLengths (List.replicate n true ++ false :: bs) = n :: maximalRunLengths bs := by
  rw [maximalRunLengths_append_false_cons, maximalRunLengths_replicate_true hn,
    List.singleton_append]

/-- Example decomposition of a length-`13` Boolean word into maximal `true`-run lengths
`[2, 3, 4]`. -/
lemma maximalRunLengths_two_three_four :
    maximalRunLengths
        [false, true, true, false, true, true, true, false, true, true, true, true, false] =
      [2, 3, 4] := by rfl

private lemma one_le_of_mem_maximalRunLengthsAux (cur : ℕ) {r : ℕ} {bs : List Bool}
    (hr : r ∈ maximalRunLengthsAux cur bs) : 1 ≤ r := by
  induction bs generalizing cur with
  | nil =>
    by_cases h0 : cur = 0 <;> simp only [maximalRunLengthsAux, h0, ↓reduceIte] at hr
    · nomatch hr
    · simp only [List.mem_singleton] at hr; omega
  | cons b bs ih =>
    cases b with
    | false =>
      by_cases h0 : cur = 0 <;> simp only [maximalRunLengthsAux, h0, ↓reduceIte] at hr
      · exact ih 0 hr
      · exact (List.mem_cons.mp hr).elim (fun h ↦ by omega) (ih 0)
    | true => exact ih (cur + 1) hr

/-- Every maximal `true`-run recorded in `maximalRunLengths bs` has length at least `1`. -/
lemma one_le_of_mem_maximalRunLengths {r : ℕ} {bs : List Bool}
    (hr : r ∈ maximalRunLengths bs) : 1 ≤ r :=
  one_le_of_mem_maximalRunLengthsAux 0 hr

private lemma sum_maximalRunLengthsAux (cur : ℕ) (bs : List Bool) :
    (maximalRunLengthsAux cur bs).sum = cur + bs.count true := by
  induction bs generalizing cur with
  | nil => by_cases h0 : cur = 0 <;> simp [maximalRunLengthsAux, h0]
  | cons b bs ih =>
    cases b with
    | false => by_cases h0 : cur = 0 <;> simp [maximalRunLengthsAux, h0, ih 0]
    | true => simp only [maximalRunLengthsAux, ih (cur + 1), List.count_cons_self]; omega

/-- The sum of all maximal `true`-run lengths equals the total number of `true` entries in `bs`. -/
@[simp, grind =] lemma sum_maximalRunLengths (bs : List Bool) :
    (maximalRunLengths bs).sum = bs.count true := by
  simpa [maximalRunLengths] using sum_maximalRunLengthsAux 0 bs

private lemma length_maximalRunLengthsAux_le (cur : ℕ) (bs : List Bool) :
    (maximalRunLengthsAux cur bs).length ≤ bs.count false + 1 := by
  induction bs generalizing cur with
  | nil => by_cases h0 : cur = 0 <;> simp [maximalRunLengthsAux, h0]
  | cons b bs ih =>
    cases b with
    | false =>
      by_cases h0 : cur = 0
      · simp only [maximalRunLengthsAux, h0, ↓reduceIte, List.count_cons_self]
        exact (ih 0).trans (Nat.le_add_right _ 1)
      · simp only [maximalRunLengthsAux, h0, ↓reduceIte, List.length_cons, List.count_cons_self]
        have := ih 0; omega
    | true => simpa [maximalRunLengthsAux] using ih (cur + 1)

/-- The number of maximal `true`-runs in `bs` is at most `bs.count false + 1`. -/
lemma length_maximalRunLengths_le (bs : List Bool) :
    (maximalRunLengths bs).length ≤ bs.count false + 1 :=
  length_maximalRunLengthsAux_le 0 bs

private lemma sum_map_succ_maximalRunLengthsAux_le (cur : ℕ) (bs : List Bool) :
    ((maximalRunLengthsAux cur bs).map (· + 1)).sum ≤ cur + bs.length + 1 := by
  induction bs generalizing cur with
  | nil => by_cases h0 : cur = 0 <;> simp [maximalRunLengthsAux, h0]
  | cons b bs ih =>
    cases b with
    | false =>
      have := ih 0
      by_cases h0 : cur = 0 <;>
        simp only [maximalRunLengthsAux, h0, ↓reduceIte, List.map_cons, List.sum_cons,
          List.length_cons] <;> omega
    | true => simp only [maximalRunLengthsAux, List.length_cons]; have := ih (cur + 1); omega

/-- Separator-packing bound: adding `1` for each run's separating slot gives a sum at most
`bs.length + 1`. -/
lemma sum_map_succ_maximalRunLengths_le (bs : List Bool) :
    ((maximalRunLengths bs).map (· + 1)).sum ≤ bs.length + 1 := by
  simpa [maximalRunLengths] using sum_map_succ_maximalRunLengthsAux_le 0 bs

/-- The length of the maximal trailing `true`-suffix of `bs`. -/
def trailingTrueRun (bs : List Bool) : ℕ :=
  bs.foldl (fun c b ↦ if b then c + 1 else 0) 0

lemma trailingTrueRun_def (bs : List Bool) :
    trailingTrueRun bs = bs.foldl (fun c b ↦ if b then c + 1 else 0) 0 := by rfl

@[simp, grind =] lemma trailingTrueRun_nil : trailingTrueRun [] = 0 := by rfl

@[simp, grind =] lemma trailingTrueRun_append_false (bs : List Bool) :
    trailingTrueRun (bs ++ [false]) = 0 := by simp [trailingTrueRun]

@[simp, grind =] lemma trailingTrueRun_append_true (bs : List Bool) :
    trailingTrueRun (bs ++ [true]) = trailingTrueRun bs + 1 := by simp [trailingTrueRun]

private lemma foldl_trailing_aux (cur : ℕ) (bs : List Bool) :
    ∃ initRuns : List ℕ,
      let c := bs.foldl (fun c b ↦ if b then c + 1 else 0) cur
      maximalRunLengthsAux cur bs = (if c = 0 then initRuns else initRuns ++ [c]) ∧
      maximalRunLengthsAux cur (bs ++ [true]) = initRuns ++ [c + 1] := by
  induction bs generalizing cur with
  | nil => exact ⟨[], by simp [maximalRunLengthsAux]; rfl, by simp [maximalRunLengthsAux]⟩
  | cons x bs ih =>
    cases x with
    | false =>
      obtain ⟨initRuns, h1, h2⟩ := ih 0
      by_cases h0 : cur = 0
      · exact ⟨initRuns, by simpa [maximalRunLengthsAux, h0] using h1,
          by simpa [maximalRunLengthsAux, h0] using h2⟩
      · refine ⟨cur :: initRuns, ?_,
          by simpa [maximalRunLengthsAux, h0] using congrArg (cur :: ·) h2⟩
        simp only [List.foldl_cons, Bool.false_eq_true, ↓reduceIte, maximalRunLengthsAux, h0]
        split_ifs with hc <;> simp [h1, hc]
    | true =>
      obtain ⟨initRuns, h1, h2⟩ := ih (cur + 1)
      exact ⟨initRuns, by simpa [maximalRunLengthsAux] using h1,
        by simpa [maximalRunLengthsAux] using h2⟩

/-- Decomposition of `maximalRunLengths bs` into its completed runs and active trailing `true`-run
together with the effect of appending `true`. -/
lemma exists_completedRuns_maximalRunLengths (bs : List Bool) :
    ∃ initRuns : List ℕ,
      maximalRunLengths bs =
        (if trailingTrueRun bs = 0 then initRuns else initRuns ++ [trailingTrueRun bs]) ∧
      maximalRunLengths (bs ++ [true]) = initRuns ++ [trailingTrueRun bs + 1] :=
  foldl_trailing_aux 0 bs

end MaximalRuns

section RunCounts

/-- Number $E_{n,k}$ of maximal contiguous `true`-runs of exact length `k` in `bs`. -/
def exactRunCount (k : ℕ) (bs : List Bool) : ℕ :=
  (maximalRunLengths bs).count k

/-- Number $G_{n,k}$ of maximal contiguous `true`-runs of length at least `k` in `bs`. -/
def atLeastRunCount (k : ℕ) (bs : List Bool) : ℕ :=
  (maximalRunLengths bs).countP (fun r ↦ decide (k ≤ r))

/-- Number $E_{n,k}$ of maximal contiguous `true`-runs of exact length `k` in `x : Fin n → Bool`. -/
def finExactRunCount (n k : ℕ) (x : Fin n → Bool) : ℕ :=
  exactRunCount k (List.ofFn x)

/-- Number $G_{n,k}$ of maximal contiguous `true`-runs of length at least `k` in
`x : Fin n → Bool`. -/
def finAtLeastRunCount (n k : ℕ) (x : Fin n → Bool) : ℕ :=
  atLeastRunCount k (List.ofFn x)

lemma exactRunCount_def (k : ℕ) (bs : List Bool) :
    exactRunCount k bs = (maximalRunLengths bs).count k := by rfl

lemma atLeastRunCount_def (k : ℕ) (bs : List Bool) :
    atLeastRunCount k bs = (maximalRunLengths bs).countP (fun r ↦ decide (k ≤ r)) := by rfl

lemma finExactRunCount_def (n k : ℕ) (x : Fin n → Bool) :
    finExactRunCount n k x = exactRunCount k (List.ofFn x) := by rfl

lemma finAtLeastRunCount_def (n k : ℕ) (x : Fin n → Bool) :
    finAtLeastRunCount n k x = atLeastRunCount k (List.ofFn x) := by rfl

@[simp, grind =] lemma finExactRunCount_apply (n k : ℕ) (x : Fin n → Bool) :
    finExactRunCount n k x = exactRunCount k (List.ofFn x) := by rfl

@[simp, grind =] lemma finAtLeastRunCount_apply (n k : ℕ) (x : Fin n → Bool) :
    finAtLeastRunCount n k x = atLeastRunCount k (List.ofFn x) := by rfl

@[simp, grind =] lemma exactRunCount_nil (k : ℕ) : exactRunCount k [] = 0 := by rfl

@[simp, grind =] lemma atLeastRunCount_nil (k : ℕ) : atLeastRunCount k [] = 0 := by rfl

@[simp, grind =] lemma exactRunCount_false_cons (k : ℕ) (bs : List Bool) :
    exactRunCount k (false :: bs) = exactRunCount k bs := by rfl

@[simp, grind =] lemma atLeastRunCount_false_cons (k : ℕ) (bs : List Bool) :
    atLeastRunCount k (false :: bs) = atLeastRunCount k bs := by rfl

@[simp, grind =] lemma exactRunCount_append_false (k : ℕ) (bs : List Bool) :
    exactRunCount k (bs ++ [false]) = exactRunCount k bs := by simp [exactRunCount]

@[simp, grind =] lemma atLeastRunCount_append_false (k : ℕ) (bs : List Bool) :
    atLeastRunCount k (bs ++ [false]) = atLeastRunCount k bs := by simp [atLeastRunCount]

/-- No maximal `true`-run has length `0`, so `exactRunCount 0 bs = 0` for every word `bs`. -/
@[simp, grind =] lemma exactRunCount_zero (bs : List Bool) : exactRunCount 0 bs = 0 := by
  rw [exactRunCount, List.count_eq_zero]
  intro h0; have := one_le_of_mem_maximalRunLengths h0; omega

@[simp, grind =] lemma atLeastRunCount_zero (bs : List Bool) :
    atLeastRunCount 0 bs = (maximalRunLengths bs).length := by simp [atLeastRunCount]

lemma atLeastRunCount_one (bs : List Bool) :
    atLeastRunCount 1 bs = (maximalRunLengths bs).length := by
  rw [atLeastRunCount, List.countP_eq_length]
  intro r hr; simp [one_le_of_mem_maximalRunLengths hr]

private lemma countP_le_eq_count_add_countP_succ (k : ℕ) (ls : List ℕ) :
    ls.countP (fun r ↦ decide (k ≤ r)) =
      ls.count k + ls.countP (fun r ↦ decide (k + 1 ≤ r)) := by
  induction ls with
  | nil => rfl
  | cons r ls ih =>
    simp only [List.countP_cons, List.count_cons, ih]
    by_cases h1 : r = k
    · subst h1; simp only [le_refl, decide_true, ↓reduceIte, beq_self_eq_true,
        show ¬ (r + 1 ≤ r) by omega, decide_false, Bool.false_eq_true, Nat.add_zero]; omega
    · by_cases h2 : k ≤ r
      · simp only [h2, decide_true, ↓reduceIte, beq_iff_eq, h1, show k + 1 ≤ r by omega,
          Nat.add_zero]; omega
      · simp [beq_iff_eq, h1, h2, show ¬ (k + 1 ≤ r) by omega]

/-- Tail-difference relation $G_{n,k} = E_{n,k} + G_{n,k+1}$ between at-least-`k` and exact-`k`
run counts. -/
theorem atLeastRunCount_eq_exactRunCount_add_succ (k : ℕ) (bs : List Bool) :
    atLeastRunCount k bs = exactRunCount k bs + atLeastRunCount (k + 1) bs :=
  countP_le_eq_count_add_countP_succ k (maximalRunLengths bs)

/-- Every exact-`k` run is also a run of length at least `k`. -/
lemma exactRunCount_le_atLeastRunCount (k : ℕ) (bs : List Bool) :
    exactRunCount k bs ≤ atLeastRunCount k bs := by
  rw [atLeastRunCount_eq_exactRunCount_add_succ]; exact Nat.le_add_right _ _

/-- `atLeastRunCount k bs` is antitone in the threshold `k`. -/
theorem atLeastRunCount_antitone {k₁ k₂ : ℕ} (hk : k₁ ≤ k₂) (bs : List Bool) :
    atLeastRunCount k₂ bs ≤ atLeastRunCount k₁ bs :=
  List.countP_mono_left fun _ _ hr ↦ decide_eq_true (hk.trans (of_decide_eq_true hr))

private lemma mul_countP_le_sum_map_succ (k : ℕ) (ls : List ℕ) :
    (k + 1) * ls.countP (fun r ↦ decide (k ≤ r)) ≤ (ls.map (· + 1)).sum := by
  induction ls with
  | nil => simp
  | cons r ls ih =>
    simp only [List.countP_cons, List.map_cons, List.sum_cons]
    by_cases h : k ≤ r <;>
      simp only [h, decide_true, decide_false, Bool.false_eq_true, ↓reduceIte, Nat.mul_add,
        Nat.mul_one, Nat.add_zero] <;> omega

/-- Multiplicative packing bound `(k + 1) * atLeastRunCount k bs ≤ bs.length + 1`. -/
lemma mul_atLeastRunCount_le_length_succ (k : ℕ) (bs : List Bool) :
    (k + 1) * atLeastRunCount k bs ≤ bs.length + 1 :=
  (mul_countP_le_sum_map_succ k (maximalRunLengths bs)).trans
    (sum_map_succ_maximalRunLengths_le bs)

/-- Sharp capacity bound $G_{n,k} \le \lfloor (n + 1) / (k + 1) \rfloor$ on `List Bool`. -/
theorem atLeastRunCount_le_div (k : ℕ) (bs : List Bool) :
    atLeastRunCount k bs ≤ (bs.length + 1) / (k + 1) := by
  rw [Nat.le_div_iff_mul_le (Nat.succ_pos k), Nat.mul_comm]
  exact mul_atLeastRunCount_le_length_succ k bs

/-- Sharp capacity bound $E_{n,k} \le \lfloor (n + 1) / (k + 1) \rfloor$ on `List Bool`. -/
theorem exactRunCount_le_div (k : ℕ) (bs : List Bool) :
    exactRunCount k bs ≤ (bs.length + 1) / (k + 1) :=
  (exactRunCount_le_atLeastRunCount k bs).trans (atLeastRunCount_le_div k bs)

/-- Sharp capacity bound $G_{n,k} \le \lfloor (n + 1) / (k + 1) \rfloor$ on `Fin n → Bool`. -/
theorem finAtLeastRunCount_le_div (n k : ℕ) (x : Fin n → Bool) :
    finAtLeastRunCount n k x ≤ (n + 1) / (k + 1) := by
  simpa [finAtLeastRunCount] using atLeastRunCount_le_div k (List.ofFn x)

/-- Sharp capacity bound $E_{n,k} \le \lfloor (n + 1) / (k + 1) \rfloor$ on `Fin n → Bool`. -/
theorem finExactRunCount_le_div (n k : ℕ) (x : Fin n → Bool) :
    finExactRunCount n k x ≤ (n + 1) / (k + 1) := by
  simpa [finExactRunCount] using exactRunCount_le_div k (List.ofFn x)

private def packedRunsWord (k : ℕ) : ℕ → List Bool
  | 0 => []
  | 1 => List.replicate k true
  | q + 2 => List.replicate k true ++ false :: packedRunsWord k (q + 1)

private lemma length_packedRunsWord (k q : ℕ) (hq : 1 ≤ q) :
    (packedRunsWord k q).length = q * (k + 1) - 1 := by
  induction q with
  | zero => omega
  | succ q ih =>
    cases q with
    | zero => simp [packedRunsWord]
    | succ m =>
      simp only [packedRunsWord, List.length_append, List.length_replicate, List.length_cons,
        ih (by omega), Nat.succ_mul]
      have := Nat.mul_pos (Nat.succ_pos m) (Nat.succ_pos k); omega

private lemma maximalRunLengths_packedRunsWord {k : ℕ} (hk : 1 ≤ k) :
    ∀ q : ℕ, maximalRunLengths (packedRunsWord k q) = List.replicate q k
  | 0 => rfl
  | 1 => by simpa [packedRunsWord] using maximalRunLengths_replicate_true hk
  | q + 2 => by
    rw [packedRunsWord, maximalRunLengths_replicate_true_append_false_cons hk,
      maximalRunLengths_packedRunsWord hk (q + 1)]; rfl

/-- Simultaneous sharpness of the capacity bound `(n + 1) / (k + 1)` for `1 ≤ k`: for every word
length `n`, there exists a Boolean word of length `n` attaining both `exactRunCount k bs =
(n + 1) / (k + 1)` and `atLeastRunCount k bs = (n + 1) / (k + 1)`. -/
theorem exists_exactRunCount_eq_div {k : ℕ} (hk : 1 ≤ k) (n : ℕ) :
    ∃ bs : List Bool,
      bs.length = n ∧
      exactRunCount k bs = (n + 1) / (k + 1) ∧
      atLeastRunCount k bs = (n + 1) / (k + 1) := by
  set q := (n + 1) / (k + 1)
  set rem := (n + 1) % (k + 1)
  have hdiv : (k + 1) * q + rem = n + 1 := Nat.div_add_mod (n + 1) (k + 1)
  by_cases hq : q = 0
  · exact ⟨List.replicate n false, List.length_replicate, by simp [exactRunCount, hq],
      by simp [atLeastRunCount, hq]⟩
  · have hq1 : 1 ≤ q := Nat.pos_of_ne_zero hq
    let bs := packedRunsWord k q ++ List.replicate rem false
    have hruns : maximalRunLengths bs = List.replicate q k := by
      simp [bs, maximalRunLengths_append_replicate_false, maximalRunLengths_packedRunsWord hk]
    refine ⟨bs, ?_, by simp [exactRunCount, hruns],
      by simp [atLeastRunCount, hruns, List.countP_replicate]⟩
    simp only [bs, List.length_append, length_packedRunsWord k q hq1, List.length_replicate]
    rw [Nat.mul_comm q (k + 1)]
    have hpos : 1 ≤ (k + 1) * q := Nat.mul_pos (Nat.succ_pos k) hq1
    omega

/-- Right-append update law for `atLeastRunCount k (bs ++ [true])` when `1 ≤ k`. -/
lemma atLeastRunCount_append_true {k : ℕ} (hk : 1 ≤ k) (bs : List Bool) :
    atLeastRunCount k (bs ++ [true]) =
      atLeastRunCount k bs + if trailingTrueRun bs + 1 = k then 1 else 0 := by
  obtain ⟨initRuns, hcur, hnext⟩ := exists_completedRuns_maximalRunLengths bs
  rw [atLeastRunCount, atLeastRunCount, hcur, hnext]
  set c := trailingTrueRun bs
  by_cases hc : c = 0
  · simp only [hc, ↓reduceIte, Nat.zero_add, List.countP_append, List.countP_cons, List.countP_nil]
    by_cases hk1 : 1 = k
    · subst hk1; simp
    · simp [hk1, show ¬ (k ≤ 1) by omega]
  · simp only [hc, ↓reduceIte, List.countP_append, List.countP_cons, List.countP_nil]
    by_cases hck : c + 1 = k
    · simp [hck, show ¬ (k ≤ c) by omega]
    · by_cases hle : k ≤ c
      · simp [hck, hle, show k ≤ c + 1 by omega]
      · simp [hck, hle, show ¬ (k ≤ c + 1) by omega]

/-- When `k ≤ trailingTrueRun bs` and `1 ≤ k`, the trailing `true`-run contributes at least `1` to
`atLeastRunCount k bs`. -/
lemma one_le_atLeastRunCount_of_le_trailingTrueRun {k : ℕ} (hk : 1 ≤ k) {bs : List Bool}
    (hc : k ≤ trailingTrueRun bs) : 1 ≤ atLeastRunCount k bs := by
  obtain ⟨initRuns, hcur, -⟩ := exists_completedRuns_maximalRunLengths bs
  rw [atLeastRunCount, hcur]; simp [show trailingTrueRun bs ≠ 0 by omega, List.countP_append, hc]

/-- Right-append update law for `exactRunCount k (bs ++ [true])` when `1 ≤ k`. -/
lemma exactRunCount_append_true {k : ℕ} (hk : 1 ≤ k) (bs : List Bool) :
    exactRunCount k (bs ++ [true]) =
      if trailingTrueRun bs + 1 = k then exactRunCount k bs + 1
      else if trailingTrueRun bs = k then exactRunCount k bs - 1
      else exactRunCount k bs := by
  obtain ⟨initRuns, hcur, hnext⟩ := exists_completedRuns_maximalRunLengths bs
  rw [exactRunCount, exactRunCount, hcur, hnext]
  set c := trailingTrueRun bs
  by_cases hc : c = 0
  · simp only [hc, ↓reduceIte, Nat.zero_add, List.count_append, List.count_singleton]
    by_cases hk1 : 1 = k
    · subst hk1; simp
    · simp [hk1, show 0 ≠ k by omega, beq_iff_eq]
  · simp only [hc, ↓reduceIte, List.count_append, List.count_singleton]
    by_cases h1 : c + 1 = k
    · simp [h1, show c ≠ k by omega, beq_iff_eq]
    · by_cases h2 : c = k
      · subst h2; simp
      · simp [h1, h2, beq_iff_eq]

/-- When `trailingTrueRun bs = k` and `1 ≤ k`, `exactRunCount k bs` is at least `1`. -/
lemma one_le_exactRunCount_of_trailingTrueRun_eq {k : ℕ} (hk : 1 ≤ k) {bs : List Bool}
    (hc : trailingTrueRun bs = k) : 1 ≤ exactRunCount k bs := by
  obtain ⟨initRuns, hcur, -⟩ := exists_completedRuns_maximalRunLengths bs
  rw [exactRunCount, hcur]; simp [hc, show k ≠ 0 by omega]

end RunCounts

section StepBlocks

private def stepBlockLengthsAux (cur : ℕ) : List Bool → List ℕ
  | [] => [cur]
  | true :: bs => stepBlockLengthsAux (cur + 1) bs
  | false :: bs => cur :: stepBlockLengthsAux 1 bs

/-- Block lengths of a non-empty step sequence partitioned by internal boundary indicators `bs`
(`true` = stay in same block, `false` = start new block). -/
def stepBlockLengths (bs : List Bool) : List ℕ :=
  stepBlockLengthsAux 1 bs

private lemma stepBlockLengthsAux_succ_eq (cur : ℕ) (bs : List Bool) :
    stepBlockLengthsAux (cur + 1) bs = match stepBlockLengthsAux cur bs with
      | [] => []
      | r :: rs => (r + 1) :: rs := by
  induction bs generalizing cur with
  | nil => rfl
  | cons b bs ih => cases b with | false => rfl | true => exact ih (cur + 1)

lemma stepBlockLengths_def (bs : List Bool) :
    stepBlockLengths bs = match bs with
      | [] => [1]
      | false :: bs' => 1 :: stepBlockLengths bs'
      | true :: bs' => match stepBlockLengths bs' with
        | [] => []
        | r :: rs => (r + 1) :: rs := by
  cases bs with
  | nil => rfl
  | cons b bs' => cases b with | false => rfl | true => exact stepBlockLengthsAux_succ_eq 1 bs'

@[simp, grind =] lemma stepBlockLengths_nil : stepBlockLengths [] = [1] := by rfl

@[simp, grind =] lemma stepBlockLengths_false_cons (bs : List Bool) :
    stepBlockLengths (false :: bs) = 1 :: stepBlockLengths bs := by rfl

private lemma stepBlockLengthsAux_ne_nil (cur : ℕ) (bs : List Bool) :
    stepBlockLengthsAux cur bs ≠ [] := by
  induction bs generalizing cur with
  | nil => simp [stepBlockLengthsAux]
  | cons b bs ih => cases b <;> simp [stepBlockLengthsAux, ih]

/-- `stepBlockLengths bs` is always non-empty. -/
lemma stepBlockLengths_ne_nil (bs : List Bool) : stepBlockLengths bs ≠ [] :=
  stepBlockLengthsAux_ne_nil 1 bs

/-- Multiplicity of block length `lam` in the step-block partition induced by internal boundary
indicators `bs`, returning `0` when `M = 0`. Intended for use with `1 ≤ M` and
`bs.length = M - 1`, where `M` is the total number of steps. -/
def stepRunHistogram (M : ℕ) (bs : List Bool) (lam : ℕ) : ℕ :=
  if M = 0 then 0 else (stepBlockLengths bs).count lam

lemma stepRunHistogram_def (M : ℕ) (bs : List Bool) (lam : ℕ) :
    stepRunHistogram M bs lam = if M = 0 then 0 else (stepBlockLengths bs).count lam := by rfl

@[simp, grind =] lemma stepRunHistogram_zero (bs : List Bool) (lam : ℕ) :
    stepRunHistogram 0 bs lam = 0 := by rfl

lemma stepRunHistogram_of_pos {M : ℕ} (hM : 1 ≤ M) (bs : List Bool) (lam : ℕ) :
    stepRunHistogram M bs lam = (stepBlockLengths bs).count lam := by
  simp [stepRunHistogram, show M ≠ 0 by omega]

private lemma one_le_of_mem_stepBlockLengthsAux (cur : ℕ) (hcur : 1 ≤ cur) {r : ℕ} {bs : List Bool}
    (hr : r ∈ stepBlockLengthsAux cur bs) : 1 ≤ r := by
  induction bs generalizing cur with
  | nil => simp only [stepBlockLengthsAux, List.mem_singleton] at hr; omega
  | cons b bs ih =>
    cases b with
    | false => exact (List.mem_cons.mp hr).elim (fun h ↦ by omega) (ih 1 (Nat.le_refl 1))
    | true => exact ih (cur + 1) (by omega) hr

private lemma sum_stepBlockLengthsAux (cur : ℕ) (bs : List Bool) :
    (stepBlockLengthsAux cur bs).sum = cur + bs.length := by
  induction bs generalizing cur with
  | nil => simp [stepBlockLengthsAux]
  | cons b bs ih =>
    cases b with
    | false => simp only [stepBlockLengthsAux, List.sum_cons, ih 1, List.length_cons]; omega
    | true => simp only [stepBlockLengthsAux, ih (cur + 1), List.length_cons]; omega

private lemma length_stepBlockLengthsAux (cur : ℕ) (bs : List Bool) :
    (stepBlockLengthsAux cur bs).length = 1 + bs.count false := by
  induction bs generalizing cur with
  | nil => rfl
  | cons b bs ih =>
    cases b with
    | false =>
      simp only [stepBlockLengthsAux, List.length_cons, ih 1, List.count_cons_self]; omega
    | true => simpa [stepBlockLengthsAux] using ih (cur + 1)

/-- The sum of all block lengths in `stepBlockLengths bs` equals `bs.length + 1`. -/
@[simp, grind =] lemma sum_stepBlockLengths (bs : List Bool) :
    (stepBlockLengths bs).sum = bs.length + 1 := by
  simpa [stepBlockLengths, Nat.add_comm] using sum_stepBlockLengthsAux 1 bs

/-- For `1 ≤ M` and `bs.length = M - 1`, the block lengths in `stepBlockLengths bs` sum to `M`. -/
theorem sum_stepBlockLengths_eq {M : ℕ} (hM : 1 ≤ M) {bs : List Bool} (hbs : bs.length = M - 1) :
    (stepBlockLengths bs).sum = M := by rw [sum_stepBlockLengths]; omega

/-- The number of step blocks equals `1 + bs.count false`. -/
@[simp, grind =] lemma length_stepBlockLengths (bs : List Bool) :
    (stepBlockLengths bs).length = 1 + bs.count false :=
  length_stepBlockLengthsAux 1 bs

/-- For `1 ≤ M` and `bs.length = M - 1`, there are `1 + bs.count false ≤ M` step blocks. -/
theorem length_stepBlockLengths_le {M : ℕ} (hM : 1 ≤ M) {bs : List Bool}
    (hbs : bs.length = M - 1) :
    (stepBlockLengths bs).length ≤ M := by
  rw [length_stepBlockLengths]; have : bs.count false ≤ bs.length := List.count_le_length; omega

/-- Every block length in `stepBlockLengths bs` is at least `1`. -/
lemma one_le_of_mem_stepBlockLengths {r : ℕ} {bs : List Bool} (hr : r ∈ stepBlockLengths bs) :
    1 ≤ r :=
  one_le_of_mem_stepBlockLengthsAux 1 (Nat.le_refl 1) hr

private lemma le_sum_of_mem_nat {r : ℕ} {ls : List ℕ} (hr : r ∈ ls) : r ≤ ls.sum := by
  induction ls with
  | nil => nomatch hr
  | cons x ls ih =>
    rcases List.mem_cons.mp hr with rfl | hr'
    · exact Nat.le_add_right _ _
    · exact (ih hr').trans (Nat.le_add_left _ _)

/-- For `1 ≤ M` and `bs.length = M - 1`, every block length `r ∈ stepBlockLengths bs` satisfies
`1 ≤ r ∧ r ≤ M`. -/
theorem mem_stepBlockLengths_bounds {M r : ℕ} (hM : 1 ≤ M) {bs : List Bool}
    (hbs : bs.length = M - 1) (hr : r ∈ stepBlockLengths bs) :
    1 ≤ r ∧ r ≤ M :=
  ⟨one_le_of_mem_stepBlockLengths hr,
    (le_sum_of_mem_nat hr).trans_eq (sum_stepBlockLengths_eq hM hbs)⟩

private lemma sum_Icc_mul_count_eq_sum {M : ℕ} {ls : List ℕ}
    (hls : ∀ r ∈ ls, r ∈ Finset.Icc 1 M) :
    ∑ lam ∈ Finset.Icc 1 M, lam * ls.count lam = ls.sum := by
  induction ls with
  | nil => simp
  | cons r ls ih =>
    have hr : r ∈ Finset.Icc 1 M := hls r List.mem_cons_self
    have hterm : ∀ lam : ℕ, lam * (r :: ls).count lam =
        lam * ls.count lam + if lam = r then r else 0 := fun lam ↦ by
      rw [List.count_cons]
      by_cases h : r = lam
      · subst h; simp [Nat.mul_add]
      · simp [beq_iff_eq, h, Ne.symm h]
    simp_rw [hterm]
    rw [Finset.sum_add_distrib, ih (fun x hx ↦ hls x (List.mem_cons_of_mem r hx)),
      Finset.sum_ite_eq' (Finset.Icc 1 M) r (fun _ ↦ r)]
    simp [hr, Nat.add_comm]

/-- Partition constraint: for `1 ≤ M` and `bs.length = M - 1`,
`∑ lam ∈ Finset.Icc 1 M, lam * stepRunHistogram M bs lam = M`. -/
theorem sum_mul_stepRunHistogram {M : ℕ} (hM : 1 ≤ M) {bs : List Bool}
    (hbs : bs.length = M - 1) :
    ∑ lam ∈ Finset.Icc 1 M, lam * stepRunHistogram M bs lam = M := by
  simp_rw [stepRunHistogram_of_pos hM]
  rw [sum_Icc_mul_count_eq_sum fun r hr ↦
    Finset.mem_Icc.mpr (mem_stepBlockLengths_bounds hM hbs hr)]
  exact sum_stepBlockLengths_eq hM hbs

private lemma filter_two_le_stepBlockLengthsAux (cur : ℕ) (bs : List Bool) :
    (stepBlockLengthsAux (cur + 1) bs).filter (fun r ↦ decide (2 ≤ r)) =
      (maximalRunLengthsAux cur bs).map (· + 1) := by
  induction bs generalizing cur with
  | nil =>
    by_cases h0 : cur = 0
    · subst h0; rfl
    · simp [stepBlockLengthsAux, maximalRunLengthsAux, h0, show 2 ≤ cur + 1 by omega]
  | cons b bs ih =>
    cases b with
    | false =>
      by_cases h0 : cur = 0
      · subst h0; simpa [stepBlockLengthsAux, maximalRunLengthsAux] using ih 0
      · simp [stepBlockLengthsAux, maximalRunLengthsAux, h0, show 2 ≤ cur + 1 by omega, ih 0]
    | true => exact ih (cur + 1)

/-- Filtering out singleton blocks (`lam = 1`) from `stepBlockLengths bs` gives the maximal
`true`-run lengths of `bs` shifted by `+ 1`. -/
theorem filter_two_le_stepBlockLengths (bs : List Bool) :
    (stepBlockLengths bs).filter (fun r ↦ decide (2 ≤ r)) =
      (maximalRunLengths bs).map (· + 1) :=
  filter_two_le_stepBlockLengthsAux 0 bs

private lemma count_eq_count_filter_of_pred {α : Type*} [DecidableEq α] (p : α → Bool)
    (ls : List α) {x : α} (hx : p x = true) :
    ls.count x = (ls.filter p).count x := by
  induction ls with
  | nil => rfl
  | cons y ls ih =>
    by_cases hp : p y = true
    · simp [List.filter_cons_of_pos hp, List.count_cons, ih]
    · simp [List.filter_cons_of_neg hp, show y ≠ x from fun h ↦ hp (h ▸ hx), ih]

private lemma count_map_succ_eq {lam : ℕ} (hlam : 1 ≤ lam) (ls : List ℕ) :
    (ls.map (· + 1)).count lam = ls.count (lam - 1) := by
  induction ls with
  | nil => rfl
  | cons r ls ih =>
    simp only [List.map_cons, List.count_cons, ih, beq_iff_eq]
    by_cases h : r + 1 = lam
    · subst h; simp
    · simp [h, show r ≠ lam - 1 by omega]

/-- Exact bijection between step-run multiplicities and boundary exact run counts: for `1 ≤ M` and
`2 ≤ lam`, `stepRunHistogram M bs lam = exactRunCount (lam - 1) bs`. -/
theorem stepRunHistogram_eq_exactRunCount {M lam : ℕ} (hM : 1 ≤ M) (hlam : 2 ≤ lam)
    (bs : List Bool) :
    stepRunHistogram M bs lam = exactRunCount (lam - 1) bs := by
  rw [stepRunHistogram_of_pos hM,
    count_eq_count_filter_of_pred (fun r ↦ decide (2 ≤ r)) (stepBlockLengths bs)
      (decide_eq_true hlam),
    filter_two_le_stepBlockLengths, count_map_succ_eq (by omega), exactRunCount]

private lemma sum_Icc_count_eq_countP {lam M : ℕ} {ls : List ℕ} (hls : ∀ r ∈ ls, r ≤ M) :
    ∑ j ∈ Finset.Icc lam M, ls.count j = ls.countP (fun r ↦ decide (lam ≤ r)) := by
  induction ls with
  | nil => simp
  | cons r ls ih =>
    have hrM : r ≤ M := hls r List.mem_cons_self
    have hcons : ∀ j : ℕ, (r :: ls).count j = ls.count j + if j = r then 1 else 0 := fun j ↦ by
      rw [List.count_cons]; by_cases h : r = j <;> simp [beq_iff_eq, h, Ne.symm]
    simp_rw [hcons]
    rw [Finset.sum_add_distrib, ih (fun x hx ↦ hls x (List.mem_cons_of_mem r hx)),
      Finset.sum_ite_eq' (Finset.Icc lam M) r (fun _ ↦ 1)]
    by_cases hlam : lam ≤ r
    · simp [Finset.mem_Icc.mpr ⟨hlam, hrM⟩, hlam]
    · simp [Finset.mem_Icc, hlam]

/-- Exact tail bijection between step-run histograms and at-least boundary run counts: for `1 ≤ M`,
`bs.length = M - 1`, and `2 ≤ lam`,
`∑ j ∈ Finset.Icc lam M, stepRunHistogram M bs j = atLeastRunCount (lam - 1) bs`. -/
theorem sum_stepRunHistogram_eq_atLeastRunCount {M lam : ℕ} (hM : 1 ≤ M) (hlam : 2 ≤ lam)
    {bs : List Bool} (hbs : bs.length = M - 1) :
    ∑ j ∈ Finset.Icc lam M, stepRunHistogram M bs j = atLeastRunCount (lam - 1) bs := by
  simp_rw [stepRunHistogram_of_pos hM]
  rw [sum_Icc_count_eq_countP (fun r hr ↦ (mem_stepBlockLengths_bounds hM hbs hr).2)]
  have hflt : (stepBlockLengths bs).countP (fun r ↦ decide (lam ≤ r)) =
      ((stepBlockLengths bs).filter (fun r ↦ decide (2 ≤ r))).countP
        (fun r ↦ decide (lam ≤ r)) := by
    rw [List.countP_filter]
    refine List.countP_congr fun r _ ↦ ?_
    by_cases h : lam ≤ r <;> simp [h, show lam ≤ r → 2 ≤ r by omega]
  rw [hflt, filter_two_le_stepBlockLengths, List.countP_map, atLeastRunCount]
  refine List.countP_congr fun r _ ↦ ?_
  simp only [Function.comp_apply, decide_eq_true_eq]; omega

private lemma take_sum_lt_of_get {ls : List ℕ} (hpos : ∀ r ∈ ls, 1 ≤ r) (i : Fin ls.length) :
    (ls.take i.val).sum < ls.sum := by
  have hsplit : (ls.take i.val).sum + (ls.drop i.val).sum = ls.sum := by
    rw [← List.sum_append, List.take_append_drop]
  have hge : 1 ≤ ls[i.val] := hpos ls[i.val] (List.getElem_mem i.isLt)
  rw [List.drop_eq_getElem_cons i.isLt, List.sum_cons] at hsplit; omega

/-- Representative starting step index `ρ_i = ∑_{j < i} λ_j : Fin M` of the `i`-th step block in
`stepBlockLengths (List.ofFn b)`. -/
def stepBlockRep {M : ℕ} (hM : 1 ≤ M) (b : Fin (M - 1) → Bool)
    (i : Fin (stepBlockLengths (List.ofFn b)).length) : Fin M :=
  ⟨((stepBlockLengths (List.ofFn b)).take i.val).sum, by
    have hlt := take_sum_lt_of_get (fun _ hr ↦ one_le_of_mem_stepBlockLengths hr) i
    rwa [sum_stepBlockLengths_eq hM List.length_ofFn] at hlt⟩

lemma stepBlockRep_def {M : ℕ} (hM : 1 ≤ M) (b : Fin (M - 1) → Bool)
    (i : Fin (stepBlockLengths (List.ofFn b)).length) :
    (stepBlockRep hM b i).val = ((stepBlockLengths (List.ofFn b)).take i.val).sum := by rfl

@[simp, grind =] lemma val_stepBlockRep {M : ℕ} (hM : 1 ≤ M) (b : Fin (M - 1) → Bool)
    (i : Fin (stepBlockLengths (List.ofFn b)).length) :
    (stepBlockRep hM b i).val = ((stepBlockLengths (List.ofFn b)).take i.val).sum := by rfl

private lemma stepBlockLengths_true_cons_head (bs : List Bool) :
    ∃ r : ℕ, ∃ rs : List ℕ,
      stepBlockLengths bs = r :: rs ∧ stepBlockLengths (true :: bs) = (r + 1) :: rs := by
  cases h : stepBlockLengths bs with
  | nil => exact absurd h (stepBlockLengths_ne_nil bs)
  | cons r rs => exact ⟨r, rs, rfl, by rw [stepBlockLengths_def]; simp [h]⟩

private lemma apply_eq_on_stepBlock_nat {α : Type*} (bs : List Bool) (w : ℕ → α)
    (hw : ∀ t : ℕ, (ht : t < bs.length) → bs[t] = true → w (t + 1) = w t)
    {i m : ℕ} (hi : i < (stepBlockLengths bs).length)
    (hlo : ((stepBlockLengths bs).take i).sum ≤ m)
    (hhi : m < ((stepBlockLengths bs).take i).sum + (stepBlockLengths bs)[i]) :
    w m = w (((stepBlockLengths bs).take i).sum) := by
  induction bs generalizing w i m with
  | nil =>
    simp only [stepBlockLengths_nil, List.length_singleton] at hi
    obtain rfl : i = 0 := by omega
    simp only [stepBlockLengths_nil, List.take_zero, List.sum_nil, Nat.zero_add,
      List.getElem_cons_zero] at hhi
    obtain rfl : m = 0 := by omega
    rfl
  | cons x bs ih =>
    have hw' : ∀ t : ℕ, (ht : t < bs.length) → bs[t] = true → w (t + 1 + 1) = w (t + 1) :=
      fun t ht hbt ↦ hw (t + 1) (Nat.succ_lt_succ ht) hbt
    cases x with
    | false =>
      cases i with
      | zero =>
        simp only [stepBlockLengths_false_cons, List.take_zero, List.sum_nil, Nat.zero_add,
          List.getElem_cons_zero] at hhi
        obtain rfl : m = 0 := by omega
        rfl
      | succ j =>
        simp only [stepBlockLengths_false_cons, List.length_cons] at hi
        have hj : j < (stepBlockLengths bs).length := by omega
        simp only [stepBlockLengths_false_cons, List.take_succ_cons, List.sum_cons,
          List.getElem_cons_succ] at hlo hhi ⊢
        simpa [show m - 1 + 1 = m by omega, Nat.add_comm] using
          ih (m := m - 1) (fun k ↦ w (k + 1)) hw' hj (by omega) (by omega)
    | true =>
      have hw0 : w 1 = w 0 := hw 0 (Nat.succ_pos _) rfl
      obtain ⟨r, rs, hrs', hrs⟩ := stepBlockLengths_true_cons_head bs
      cases i with
      | zero =>
        simp only [List.take_zero, List.sum_nil]
        by_cases hm0 : m = 0
        · subst hm0; rfl
        · simp only [hrs, List.take_zero, List.sum_nil, Nat.zero_add,
            List.getElem_cons_zero] at hhi
          have hj : 0 < (stepBlockLengths bs).length := by simp [hrs']
          have hhi' : m - 1 < ((stepBlockLengths bs).take 0).sum + (stepBlockLengths bs)[0] := by
            simp only [hrs', List.take_zero, List.sum_nil, Nat.zero_add,
              List.getElem_cons_zero]; omega
          simpa [show m - 1 + 1 = m by omega, hw0] using
            ih (fun k ↦ w (k + 1)) hw' hj (Nat.zero_le _) hhi'
      | succ j =>
        have hj : j + 1 < (stepBlockLengths bs).length := by simp [hrs] at hi; simp [hrs']; omega
        have htake : ((stepBlockLengths (true :: bs)).take (j + 1)).sum =
            ((stepBlockLengths bs).take (j + 1)).sum + 1 := by
          simp only [hrs, hrs', List.take_succ_cons, List.sum_cons]; omega
        have hget : (stepBlockLengths (true :: bs))[j + 1] = (stepBlockLengths bs)[j + 1] := by
          simp [hrs, hrs']
        have hlo' : ((stepBlockLengths bs).take (j + 1)).sum ≤ m - 1 := by omega
        have hhi' : m - 1 < ((stepBlockLengths bs).take (j + 1)).sum +
            (stepBlockLengths bs)[j + 1] := by omega
        simpa [show m - 1 + 1 = m by omega, htake] using ih (fun k ↦ w (k + 1)) hw' hj hlo' hhi'

/-- If `v : Fin M → α` is constant across every `true` internal boundary, then `v m` agrees with
`v (stepBlockRep hM b i)` at every step index `m` inside block `i`. -/
theorem apply_eq_stepBlockRep_of_mem_block {M : ℕ} {α : Type*} (hM : 1 ≤ M)
    (b : Fin (M - 1) → Bool) (v : Fin M → α)
    (hv : ∀ m : Fin (M - 1), b m = true →
      v (Fin.cast (Nat.sub_add_cancel hM) m.succ) =
        v (Fin.cast (Nat.sub_add_cancel hM) m.castSucc))
    (i : Fin (stepBlockLengths (List.ofFn b)).length) (m : Fin M)
    (hlo : ((stepBlockLengths (List.ofFn b)).take i.val).sum ≤ m.val)
    (hhi : m.val < ((stepBlockLengths (List.ofFn b)).take i.val).sum +
      (stepBlockLengths (List.ofFn b)).get i) :
    v m = v (stepBlockRep hM b i) := by
  let w : ℕ → α := fun t ↦ if ht : t < M then v ⟨t, ht⟩ else v ⟨0, hM⟩
  have hw : ∀ t : ℕ, (ht : t < (List.ofFn b).length) → (List.ofFn b)[t] = true →
      w (t + 1) = w t := fun t ht hbt ↦ by
    have ht' : t < M - 1 := by simpa using ht
    simpa [w, show t + 1 < M by omega, show t < M by omega] using hv ⟨t, ht'⟩ (by simpa using hbt)
  have hres := apply_eq_on_stepBlock_nat (List.ofFn b) w hw i.isLt hlo
    (List.get_eq_getElem ▸ hhi)
  have hrep_lt : ((stepBlockLengths (List.ofFn b)).take i.val).sum < M := (stepBlockRep hM b i).isLt
  simpa [w, m.isLt, hrep_lt, stepBlockRep] using hres

private lemma sum_range_sum_eq_sum_range_Ico {α : Type*} [AddCommMonoid α]
    (ls : List ℕ) (w : ℕ → α) :
    ∑ m ∈ Finset.range ls.sum, w m =
      ∑ j ∈ Finset.range ls.length,
        ∑ t ∈ Finset.Ico ((ls.take j).sum) ((ls.take j).sum + ls.getD j 0), w t := by
  induction ls generalizing w with
  | nil => simp
  | cons r rs ih =>
    rw [List.sum_cons, Finset.sum_range_add, List.length_cons, Finset.sum_range_succ',
      add_comm (∑ k ∈ Finset.range rs.length, _)]
    congr 1
    · simp [Nat.Ico_zero_eq_range]
    · rw [ih (fun k ↦ w (r + k))]
      refine Finset.sum_congr rfl fun j _ ↦ ?_
      simp only [List.take_succ_cons, List.sum_cons, List.getD_cons_succ]
      rw [add_comm r ((rs.take j).sum), add_right_comm ((rs.take j).sum) r,
        ← Finset.sum_Ico_add' (fun k ↦ w k)]
      exact Finset.sum_congr rfl fun k _ ↦ congrArg w (add_comm r k)

private lemma sum_range_sum_eq_sum_Ico {α : Type*} [AddCommMonoid α] (ls : List ℕ) (w : ℕ → α) :
    ∑ m ∈ Finset.range ls.sum, w m =
      ∑ i : Fin ls.length,
        ∑ t ∈ Finset.Ico ((ls.take i.val).sum) ((ls.take i.val).sum + ls.get i), w t := by
  let g : ℕ → α := fun j ↦ ∑ t ∈ Finset.Ico ((ls.take j).sum) ((ls.take j).sum + ls.getD j 0), w t
  rw [sum_range_sum_eq_sum_range_Ico ls w, ← Fin.sum_univ_eq_sum_range g ls.length]
  refine Finset.sum_congr rfl fun i _ ↦ ?_
  simp [g, List.get_eq_getElem, List.getD_eq_getElem?_getD, i.isLt]

/-- Indexed block-grouping identity on `Fin M` (`1 ≤ M`): if `v : Fin M → α` (`[AddCommMonoid α]`)
is constant across every `true` internal boundary indicator, then `∑ m : Fin M, v m` equals the sum
over blocks `i` of `λ_i • v (stepBlockRep hM b i)`. -/
theorem sum_eq_sum_stepBlockLengths {M : ℕ} {α : Type*} [AddCommMonoid α]
    (hM : 1 ≤ M) (b : Fin (M - 1) → Bool) (v : Fin M → α)
    (hv : ∀ m : Fin (M - 1), b m = true →
      v (Fin.cast (Nat.sub_add_cancel hM) m.succ) =
        v (Fin.cast (Nat.sub_add_cancel hM) m.castSucc)) :
    ∑ m : Fin M, v m =
      ∑ i : Fin (stepBlockLengths (List.ofFn b)).length,
        (stepBlockLengths (List.ofFn b)).get i • v (stepBlockRep hM b i) := by
  let ls := stepBlockLengths (List.ofFn b)
  let w : ℕ → α := fun t ↦ if ht : t < M then v ⟨t, ht⟩ else 0
  have hsum : ls.sum = M := sum_stepBlockLengths_eq hM List.length_ofFn
  calc
    ∑ m : Fin M, v m = ∑ m : Fin M, w m.val :=
      Finset.sum_congr rfl fun m _ ↦ by simp [w, m.isLt]
    _ = ∑ m ∈ Finset.range M, w m := Fin.sum_univ_eq_sum_range w M
    _ = ∑ m ∈ Finset.range ls.sum, w m := by rw [hsum]
    _ = ∑ i : Fin ls.length,
          ∑ t ∈ Finset.Ico ((ls.take i.val).sum) ((ls.take i.val).sum + ls.get i), w t :=
        sum_range_sum_eq_sum_Ico ls w
    _ = ∑ i : Fin ls.length, ls.get i • v (stepBlockRep hM b i) := by
        refine Finset.sum_congr rfl fun i _ ↦ ?_
        have hconst : ∀ t ∈ Finset.Ico ((ls.take i.val).sum) ((ls.take i.val).sum + ls.get i),
            w t = v (stepBlockRep hM b i) := fun t ht ↦ by
          rw [Finset.mem_Ico] at ht
          have htM : t < M := by
            have hsplit : (ls.take i.val).sum + (ls.drop i.val).sum = ls.sum := by
              rw [← List.sum_append, List.take_append_drop]
            have hget : ls.get i = ls[i.val] := List.get_eq_getElem
            rw [List.drop_eq_getElem_cons i.isLt, List.sum_cons, hsum] at hsplit; omega
          simpa [w, htM] using apply_eq_stepBlockRep_of_mem_block hM b v hv i ⟨t, htM⟩ ht.1 ht.2
        rw [Finset.sum_congr rfl hconst, Finset.sum_const, Nat.card_Ico, add_tsub_cancel_left]

/-- Cast-free specialization of `sum_eq_sum_stepBlockLengths` on `Fin (N + 1)` with boundary
indicators `b : Fin N → Bool` (`∀ m : Fin N, b m = true → v m.succ = v m.castSucc`). -/
theorem sum_succ_eq_sum_stepBlockLengths {N : ℕ} {α : Type*} [AddCommMonoid α]
    (b : Fin N → Bool) (v : Fin (N + 1) → α)
    (hv : ∀ m : Fin N, b m = true → v m.succ = v m.castSucc) :
    ∑ m : Fin (N + 1), v m =
      ∑ i : Fin (stepBlockLengths (List.ofFn b)).length,
        (stepBlockLengths (List.ofFn b)).get i • v (stepBlockRep (Nat.succ_pos N) b i) :=
  sum_eq_sum_stepBlockLengths (Nat.succ_pos N) b v hv

/-- Concrete instantiation of `sum_succ_eq_sum_stepBlockLengths` on any nontrivial additive
commutative monoid `α`: a `4`-step sequence with boundary indicators `(true, false, true)`
partitions into two blocks of length `2`. -/
lemma exists_sum_eq_sum_stepBlockLengths_witness {α : Type*} [AddCommMonoid α] [Nontrivial α] :
    ∃ (b : Fin 3 → Bool) (v : Fin 4 → α),
      v 0 ≠ v 2 ∧
      (∀ m : Fin 3, b m = true → v m.succ = v m.castSucc) ∧
      stepBlockLengths (List.ofFn b) = [2, 2] ∧
      ∑ m : Fin 4, v m =
        ∑ i : Fin (stepBlockLengths (List.ofFn b)).length,
          (stepBlockLengths (List.ofFn b)).get i • v (stepBlockRep (by decide) b i) := by
  obtain ⟨a, c, hac⟩ := exists_pair_ne α
  let b : Fin 3 → Bool := fun m ↦ m.val ≠ 1
  let v : Fin 4 → α := fun m ↦ if m.val < 2 then a else c
  have hv : ∀ m : Fin 3, b m = true → v m.succ = v m.castSucc := fun ⟨m, hm⟩ hbm ↦ by
    simp only [b, ne_eq, decide_eq_true_eq] at hbm
    rcases (show m = 0 ∨ m = 2 by omega) with rfl | rfl <;> rfl
  exact ⟨b, v, hac, hv, by decide, sum_succ_eq_sum_stepBlockLengths b v hv⟩

end StepBlocks

end ProbabilityTheory
