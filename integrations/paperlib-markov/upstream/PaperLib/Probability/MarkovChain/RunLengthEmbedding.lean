/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use if_pos and if_neg for the known branches of conditionals. -/
module

public import PaperLib.Probability.MarkovChain.BernoulliRunCounts
public import Mathlib.Data.Matrix.Mul
public import Mathlib.Probability.Independence.Basic

import Mathlib.Algebra.BigOperators.Fin
import Mathlib.MeasureTheory.Measure.Real

/-!
# Finite Markov-Chain Embedding of Bernoulli Run-Length Statistics

This module constructs Fu & Koutras's (1994) exact finite Markov-chain embedding for the
at-least-`k` run-count statistic $G_{n,k}$ (`ProbabilityTheory.finAtLeastRunCount`) and the
exact-`k` run-count statistic $E_{n,k}$ (`ProbabilityTheory.finExactRunCount`) of binary sequences
of length `n` with threshold `1 ≤ k` and truncation capacity `(n + 1) / (k + 1) ≤ l`.

## Main declarations

- `ProbabilityTheory.atLeastRunDim`, `ProbabilityTheory.atLeastRunStep`,
  `ProbabilityTheory.atLeastRunMatrix`, `ProbabilityTheory.atLeastRunInit`,
  `ProbabilityTheory.atLeastRunObs`: automaton, transition matrix, initial vector, and observation
  vector for $G_{n,k}$ on `(l + 1) * (k + 1) - 1` states.
- `ProbabilityTheory.exactRunDim`, `ProbabilityTheory.exactRunStep`,
  `ProbabilityTheory.exactRunMatrix`, `ProbabilityTheory.exactRunInit`,
  `ProbabilityTheory.exactRunObs`: automaton, transition matrix, initial vector, and observation
  vector for $E_{n,k}$ on `(l + 1) * (k + 2) - 1` states.
- `ProbabilityTheory.atLeastRunObs_foldl_eq_ite`, `ProbabilityTheory.exactRunObs_foldl_eq_ite`,
  `ProbabilityTheory.dotProduct_atLeastRunObs_mulVec_pow`,
  `ProbabilityTheory.dotProduct_exactRunObs_mulVec_pow`: prefix tracking and Bernoulli sum formulas.
- `ProbabilityTheory.measureReal_finAtLeastRunCount_eq_dotProduct`,
  `ProbabilityTheory.measureReal_finExactRunCount_eq_dotProduct`,
  `ProbabilityTheory.measureReal_stepRunHistogram_eq_dotProduct`,
  `ProbabilityTheory.measureReal_sum_stepRunHistogram_eq_dotProduct`: probability mass formulas
  under `iIndepFun` `Bernoulli(p)` trials and step-histogram specializations.
- `ProbabilityTheory.atLeastRun_embedding_false_of_lt_capacity`,
  `ProbabilityTheory.exactRun_embedding_false_of_lt_capacity`,
  `ProbabilityTheory.dotProduct_atLeastRunObs_three_one_two`,
  `ProbabilityTheory.dotProduct_exactRunObs_three_one_one`: sharpness counterexamples and `n = 3`
  polynomial evaluations.
-/

public section

open MeasureTheory

namespace ProbabilityTheory

section AutomatonAlgebra

private lemma mul_pred_add {a m : ℕ} (ha : a ≠ 0) : a * m = (a - 1) * m + m := by
  obtain ⟨n, rfl⟩ := Nat.exists_eq_succ_of_ne_zero ha; simp [Nat.succ_mul]

private lemma sub_mod_eq {b m q r : ℕ} (hr : r < m) : (b + q * m + r - b) % m = r := by
  rw [show b + q * m + r - b = r + m * q by have := Nat.mul_comm q m; omega,
    Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hr]

private lemma sub_div_eq {b m q r : ℕ} (hm : 0 < m) (hr : r < m) :
    (b + q * m + r - b) / m = q := by
  rw [show b + q * m + r - b = r + m * q by have := Nat.mul_comm q m; omega,
    Nat.add_mul_div_left _ _ hm, Nat.div_eq_of_lt hr, Nat.zero_add]

private lemma q_mul_add_lt_dim {q l m s : ℕ} (hq : q < l) (hs : s + 1 < 2 * m) :
    q * m + s < (l + 1) * m - 1 := by
  have h1 : (q + 2) * m ≤ (l + 1) * m := Nat.mul_le_mul_right m (by omega)
  have h2 : (q + 2) * m = q * m + 2 * m := by ring
  omega

private def bernoulliStepMatrix {d : ℕ} (step : Bool → Fin d → Fin d) (p : ℝ) :
    Matrix (Fin d) (Fin d) ℝ :=
  Matrix.of fun i j ↦ (if i = step true j then p else 0) + (if i = step false j then 1 - p else 0)

private lemma bernoulliStepMatrix_nonneg {d : ℕ} (step : Bool → Fin d → Fin d) {p : ℝ}
    (hp0 : 0 ≤ p) (hp1 : p ≤ 1) (i j : Fin d) : 0 ≤ bernoulliStepMatrix step p i j := by
  simp only [bernoulliStepMatrix, Matrix.of_apply]; split_ifs <;> linarith

private lemma sum_col_bernoulliStepMatrix {d : ℕ} (step : Bool → Fin d → Fin d) (p : ℝ)
    (j : Fin d) : ∑ i : Fin d, bernoulliStepMatrix step p i j = 1 := by
  simp only [bernoulliStepMatrix, Matrix.of_apply, Finset.sum_add_distrib, Finset.sum_ite_eq',
    Finset.mem_univ, ↓reduceIte]; ring

private def boolConsEquiv (n : ℕ) : Bool × (Fin n → Bool) ≃ (Fin (n + 1) → Bool) where
  toFun q := Fin.cons q.1 q.2
  invFun x := (x 0, Fin.tail x)
  left_inv q := Prod.ext (by simp) (by ext j; simp [Fin.tail])
  right_inv x := Fin.cons_self_tail x

private lemma sum_fin_succ_bool {α : Type*} [AddCommMonoid α] (n : ℕ)
    (F : (Fin (n + 1) → Bool) → α) : (∑ x : Fin (n + 1) → Bool, F x) =
      (∑ x : Fin n → Bool, F (Fin.cons true x)) + (∑ x : Fin n → Bool, F (Fin.cons false x)) := by
  rw [← Equiv.sum_comp (boolConsEquiv n), Fintype.sum_prod_type, Fintype.sum_bool]; rfl

private lemma mulVec_bernoulliStepMatrix_ind {d : ℕ} (step : Bool → Fin d → Fin d) (p : ℝ)
    (q₀ : Fin d) : (bernoulliStepMatrix step p).mulVec (fun r ↦ if r = q₀ then 1 else 0) =
      fun i ↦ p * (if i = step true q₀ then 1 else 0) +
        (1 - p) * (if i = step false q₀ then 1 else 0) := by
  ext i; simp only [Matrix.mulVec, dotProduct, bernoulliStepMatrix, Matrix.of_apply, mul_ite,
    mul_one, mul_zero, Finset.sum_ite_eq', Finset.mem_univ, ↓reduceIte]

private lemma pow_mulVec_bernoulliStepMatrix_ind {d : ℕ} (step : Bool → Fin d → Fin d) (p : ℝ)
    (n : ℕ) (q₀ i : Fin d) :
    ((bernoulliStepMatrix step p ^ n).mulVec (fun r ↦ if r = q₀ then 1 else 0)) i =
      ∑ x : Fin n → Bool, (∏ t : Fin n, if x t then p else 1 - p) *
        (if (List.ofFn x).foldl (fun q b ↦ step b q) q₀ = i then 1 else 0) := by
  induction n generalizing q₀ with
  | zero =>
    simp only [pow_zero, Matrix.one_mulVec, Finset.univ_unique, Finset.sum_singleton,
      List.ofFn_zero, List.foldl_nil]
    by_cases h : q₀ = i
    · subst h; simp
    · simp [h, Ne.symm h]
  | succ n ih =>
    rw [pow_succ, ← Matrix.mulVec_mulVec, mulVec_bernoulliStepMatrix_ind]
    have hsplit : (fun r ↦ p * (if r = step true q₀ then (1 : ℝ) else 0) +
        (1 - p) * (if r = step false q₀ then 1 else 0)) =
        p • (fun r ↦ if r = step true q₀ then (1 : ℝ) else 0) +
          (1 - p) • (fun r ↦ if r = step false q₀ then (1 : ℝ) else 0) := by
      ext r; simp [Pi.add_apply, Pi.smul_apply]
    rw [hsplit, Matrix.mulVec_add, Matrix.mulVec_smul, Matrix.mulVec_smul, Pi.add_apply,
      Pi.smul_apply, Pi.smul_apply, smul_eq_mul, smul_eq_mul, ih (step true q₀),
      ih (step false q₀), Finset.mul_sum, Finset.mul_sum, sum_fin_succ_bool]
    congr 1
    · refine Finset.sum_congr rfl fun x _ ↦ ?_
      have hof : List.ofFn (Fin.cons true x) = true :: List.ofFn x := by rw [List.ofFn_succ]; rfl
      rw [Fin.prod_univ_succ]
      simp only [Fin.cons_zero, Fin.cons_succ, ↓reduceIte, hof, List.foldl_cons]; ring
    · refine Finset.sum_congr rfl fun x _ ↦ ?_
      have hof : List.ofFn (Fin.cons false x) = false :: List.ofFn x := by rw [List.ofFn_succ]; rfl
      rw [Fin.prod_univ_succ]
      simp only [Fin.cons_zero, Fin.cons_succ, Bool.false_eq_true, ↓reduceIte, hof, List.foldl_cons]
      ring

private lemma dotProduct_pow_mulVec_bernoulliStepMatrix {d : ℕ} (step : Bool → Fin d → Fin d)
    (p : ℝ) (obs : Fin d → ℝ) (n : ℕ) (q₀ : Fin d) :
    dotProduct obs ((bernoulliStepMatrix step p ^ n).mulVec (fun r ↦ if r = q₀ then 1 else 0)) =
      ∑ x : Fin n → Bool, (∏ t : Fin n, if x t then p else 1 - p) *
        obs ((List.ofFn x).foldl (fun q b ↦ step b q) q₀) := by
  simp only [dotProduct, pow_mulVec_bernoulliStepMatrix_ind, Finset.mul_sum]
  rw [Finset.sum_comm]; refine Finset.sum_congr rfl fun x _ ↦ ?_
  have hterm : ∀ i : Fin d, obs i * ((∏ t : Fin n, if x t then p else 1 - p) *
      if (List.ofFn x).foldl (fun q b ↦ step b q) q₀ = i then 1 else 0) =
      if (List.ofFn x).foldl (fun q b ↦ step b q) q₀ = i then
        (∏ t : Fin n, if x t then p else 1 - p) * obs i else 0 := fun i ↦ by split_ifs <;> ring
  simp_rw [hterm]; simp

private lemma measureReal_bernoulli_indicator {Ω : Type*} [MeasurableSpace Ω] {μ : Measure Ω}
    [IsProbabilityMeasure μ] {n : ℕ} {X : Fin n → Ω → Bool} (hmeas : ∀ i, Measurable (X i))
    (hindep : iIndepFun X μ) {p : ℝ} (hp : ∀ i, μ.real {a | X i a = true} = p)
    (P : (Fin n → Bool) → Prop) [DecidablePred P] :
    μ.real {a | P (fun i ↦ X i a)} =
      ∑ x : Fin n → Bool, (∏ i : Fin n, if x i then p else 1 - p) * (if P x then 1 else 0) := by
  let cyl : (Fin n → Bool) → Set Ω := fun x ↦ ⋂ i : Fin n, {a | X i a = x i}
  let f : (Fin n → Bool) → Set Ω := fun x ↦ if P x then cyl x else ∅
  have hbit_meas : ∀ (i : Fin n) (b : Bool), MeasurableSet {a | X i a = b} := fun i b ↦ by
    change MeasurableSet (X i ⁻¹' {b}); exact hmeas i trivial
  have hbit_comap : ∀ (i : Fin n) (b : Bool),
      MeasurableSet[(MeasurableSpace.comap (X i) inferInstance)] {a | X i a = b} :=
    fun i b ↦ ⟨{b}, trivial, rfl⟩
  have hbit_prob : ∀ (i : Fin n) (b : Bool),
      μ.real {a | X i a = b} = if b then p else 1 - p := fun i b ↦ by
    cases b with
    | true => simpa using hp i
    | false =>
      have hcompl : {a | X i a = false} = {a | X i a = true}ᶜ := by ext a; simp
      have hadd := measureReal_add_measureReal_compl (μ := μ) (hbit_meas i true)
      rw [probReal_univ, ← hcompl, hp i] at hadd
      simp only [Bool.false_eq_true, ↓reduceIte]; linarith
  have hcyl_prob : ∀ x : Fin n → Bool,
      μ.real (cyl x) = ∏ i : Fin n, if x i then p else 1 - p := fun x ↦ by
    rw [measureReal_def, hindep.meas_iInter (fun i ↦ hbit_comap i (x i)), ENNReal.toReal_prod]
    exact Finset.prod_congr rfl fun i _ ↦ hbit_prob i (x i)
  have hunion : {a | P (fun i ↦ X i a)} = ⋃ x : Fin n → Bool, f x := by
    ext a; simp only [Set.mem_ofPred, Set.mem_iUnion, f, cyl]
    refine ⟨fun ha ↦ ⟨fun i ↦ X i a, by simp [ha]⟩, fun ⟨x, hx⟩ ↦ ?_⟩
    by_cases hPx : P x
    · simp only [hPx, ↓reduceIte, Set.mem_iInter, Set.mem_ofPred] at hx
      rwa [show (fun i ↦ X i a) = x from funext hx]
    · simp [hPx] at hx
  have hdisj : Pairwise (Function.onFun Disjoint f) := fun x y hxy ↦ by
    rw [Function.onFun, Set.disjoint_left]; intro a hax hay
    by_cases hPx : P x <;> by_cases hPy : P y
    · simp only [f, hPx, hPy, ↓reduceIte, cyl, Set.mem_iInter, Set.mem_ofPred] at hax hay
      exact hxy (funext fun i ↦ (hax i).symm.trans (hay i))
    · simp [f, hPy] at hay
    · simp [f, hPx] at hax
    · simp [f, hPx] at hax
  have hmeas_f : ∀ x : Fin n → Bool, MeasurableSet (f x) := fun x ↦ by
    by_cases hPx : P x
    · simp only [f, hPx, ↓reduceIte, cyl]; exact MeasurableSet.iInter fun i ↦ hbit_meas i (x i)
    · simp [f, hPx]
  rw [hunion, measureReal_iUnion_fintype hdisj hmeas_f]
  exact Finset.sum_congr rfl fun x _ ↦ by by_cases hPx : P x <;> simp [f, hPx, hcyl_prob x]

end AutomatonAlgebra

section AtLeastRunEmbedding

/-- State-space dimension `(l + 1) * (k + 1) - 1` of Fu & Koutras's Markov-chain embedding for
$G_{n,k}$ with capacity `l`. -/
def atLeastRunDim (k l : ℕ) : ℕ := (l + 1) * (k + 1) - 1

lemma atLeastRunDim_def (k l : ℕ) : atLeastRunDim k l = (l + 1) * (k + 1) - 1 := by rfl

@[simp, grind =] lemma atLeastRunDim_zero_right (k : ℕ) : atLeastRunDim k 0 = k := by
  simp [atLeastRunDim]

lemma pos_atLeastRunDim {k : ℕ} (hk : 1 ≤ k) (l : ℕ) : 0 < atLeastRunDim k l := by
  have h1 : 1 * (k + 1) ≤ (l + 1) * (k + 1) := Nat.mul_le_mul_right (k + 1) (by omega)
  dsimp [atLeastRunDim]; omega

private def atLeastRunStepVal (k l : ℕ) (b : Bool) (v : ℕ) : ℕ :=
  if k = 0 then v
  else if v < k then
    if b then if v + 1 < atLeastRunDim k l then v + 1 else v else 0
  else if b then
    if (v - k) % (k + 1) = 0 then v
    else if v + 1 < atLeastRunDim k l then v + 1 else v
  else k + ((v - k) / (k + 1)) * (k + 1) + 1

private lemma atLeastRunStepVal_lt (k l : ℕ) (b : Bool) (s : Fin (atLeastRunDim k l)) :
    atLeastRunStepVal k l b s.val < atLeastRunDim k l := by
  have hslt : s.val < atLeastRunDim k l := s.isLt
  dsimp [atLeastRunStepVal]
  by_cases hk : k = 0
  · subst hk; simp only [↓reduceIte]; exact hslt
  · by_cases hs : s.val < k
    · cases b
      · simp only [hk, hs, Bool.false_eq_true, ↓reduceIte]; omega
      · by_cases hn : s.val + 1 < atLeastRunDim k l
        · simp only [hk, hs, hn, ↓reduceIte]
        · simp only [hk, hs, hn, ↓reduceIte]; exact hslt
    · cases b
      · simp only [hk, hs, Bool.false_eq_true, ↓reduceIte]
        set w0 := (s.val - k) / (k + 1)
        have hw_lt : w0 < l := by
          by_contra hge
          have hdiv : (k + 1) * w0 + (s.val - k) % (k + 1) = s.val - k :=
            Nat.div_add_mod (s.val - k) (k + 1)
          have h1 : (k + 1) * l ≤ (k + 1) * w0 := Nat.mul_le_mul_left (k + 1) (by omega)
          have h2 : (l + 1) * (k + 1) = (k + 1) * l + (k + 1) := by ring
          dsimp [atLeastRunDim] at hslt; omega
        have := q_mul_add_lt_dim (m := k + 1) (s := k + 1) hw_lt (by omega)
        dsimp [atLeastRunDim]; omega
      · by_cases hr : (s.val - k) % (k + 1) = 0
        · simp only [hk, hs, hr, ↓reduceIte]; exact hslt
        · by_cases hn : s.val + 1 < atLeastRunDim k l
          · simp only [hk, hs, hr, hn, ↓reduceIte]
          · simp only [hk, hs, hr, hn, ↓reduceIte]; exact hslt

/-- Deterministic one-step state transition for Fu & Koutras's $G_{n,k}$ automaton on
`Fin (atLeastRunDim k l)`. -/
def atLeastRunStep (k l : ℕ) (b : Bool) (s : Fin (atLeastRunDim k l)) : Fin (atLeastRunDim k l) :=
  ⟨atLeastRunStepVal k l b s.val, atLeastRunStepVal_lt k l b s⟩

lemma atLeastRunStep_def (k l : ℕ) (b : Bool) (s : Fin (atLeastRunDim k l)) :
    (atLeastRunStep k l b s).val =
      if k = 0 then s.val
      else if s.val < k then
        if b then if s.val + 1 < atLeastRunDim k l then s.val + 1 else s.val else 0
      else if b then
        if (s.val - k) % (k + 1) = 0 then s.val
        else if s.val + 1 < atLeastRunDim k l then s.val + 1 else s.val
      else k + ((s.val - k) / (k + 1)) * (k + 1) + 1 := by rfl

/-- Column-stochastic transition matrix of Fu & Koutras's finite Markov-chain embedding for
$G_{n,k}$. -/
def atLeastRunMatrix (k l : ℕ) (p : ℝ) :
    Matrix (Fin (atLeastRunDim k l)) (Fin (atLeastRunDim k l)) ℝ :=
  bernoulliStepMatrix (atLeastRunStep k l) p

lemma atLeastRunMatrix_def (k l : ℕ) (p : ℝ) :
    atLeastRunMatrix k l p = Matrix.of fun i j ↦
      (if i = atLeastRunStep k l true j then p else 0) +
        (if i = atLeastRunStep k l false j then 1 - p else 0) := by rfl

@[simp, grind =] lemma atLeastRunMatrix_apply (k l : ℕ) (p : ℝ)
    (i j : Fin (atLeastRunDim k l)) : atLeastRunMatrix k l p i j =
      (if i = atLeastRunStep k l true j then p else 0) +
        (if i = atLeastRunStep k l false j then 1 - p else 0) := by rfl

/-- Initial state vector `e_0` for the $G_{n,k}$ Markov-chain embedding. -/
def atLeastRunInit (k l : ℕ) (i : Fin (atLeastRunDim k l)) : ℝ := if i.val = 0 then 1 else 0

lemma atLeastRunInit_def (k l : ℕ) :
    atLeastRunInit k l = fun i ↦ if i.val = 0 then 1 else 0 := by rfl

@[simp, grind =] lemma atLeastRunInit_apply (k l : ℕ) (i : Fin (atLeastRunDim k l)) :
    atLeastRunInit k l i = if i.val = 0 then 1 else 0 := by rfl

/-- Observation indicator vector on the `ω`-th count block for the $G_{n,k}$ embedding. -/
def atLeastRunObs (k l ω : ℕ) (i : Fin (atLeastRunDim k l)) : ℝ :=
  if ω = 0 then if i.val < k then 1 else 0
  else if ω ≤ l ∧ ω * (k + 1) - 1 ≤ i.val ∧ i.val < (ω + 1) * (k + 1) - 1 then 1 else 0

lemma atLeastRunObs_def (k l ω : ℕ) : atLeastRunObs k l ω = fun i ↦
    if ω = 0 then if i.val < k then 1 else 0
    else if ω ≤ l ∧ ω * (k + 1) - 1 ≤ i.val ∧ i.val < (ω + 1) * (k + 1) - 1 then 1 else 0 := by rfl

@[simp, grind =] lemma atLeastRunObs_apply (k l ω : ℕ) (i : Fin (atLeastRunDim k l)) :
    atLeastRunObs k l ω i = if ω = 0 then if i.val < k then 1 else 0
      else if ω ≤ l ∧ ω * (k + 1) - 1 ≤ i.val ∧ i.val < (ω + 1) * (k + 1) - 1 then 1 else 0 := by
  rfl

/-- Every entry of `atLeastRunMatrix k l p` is nonnegative when `0 ≤ p ≤ 1`. -/
theorem atLeastRunMatrix_nonneg (k l : ℕ) {p : ℝ} (hp0 : 0 ≤ p) (hp1 : p ≤ 1)
    (i j : Fin (atLeastRunDim k l)) : 0 ≤ atLeastRunMatrix k l p i j :=
  bernoulliStepMatrix_nonneg (atLeastRunStep k l) hp0 hp1 i j

/-- Every column of `atLeastRunMatrix k l p` sums to `1`. -/
theorem sum_col_atLeastRunMatrix (k l : ℕ) (p : ℝ) (j : Fin (atLeastRunDim k l)) :
    ∑ i : Fin (atLeastRunDim k l), atLeastRunMatrix k l p i j = 1 :=
  sum_col_bernoulliStepMatrix (atLeastRunStep k l) p j

private def encodeAtLeastVal (k g c : ℕ) : ℕ :=
  if c < k then if g = 0 then c else k + (g - 1) * (k + 1) + (1 + c) else k + (g - 1) * (k + 1)

private lemma encodeAtLeastVal_bounds_pos {k g c : ℕ} (hk : 1 ≤ k) (hg1 : 1 ≤ g) :
    g * (k + 1) - 1 ≤ encodeAtLeastVal k g c ∧
      encodeAtLeastVal k g c < (g + 1) * (k + 1) - 1 := by
  have hg0 : g ≠ 0 := by omega
  have hg_eq : g * (k + 1) = (g - 1) * (k + 1) + (k + 1) := mul_pred_add hg0
  have hg_succ : (g + 1) * (k + 1) = (g - 1) * (k + 1) + 2 * (k + 1) := by
    rw [Nat.succ_mul, hg_eq]; ring
  dsimp [encodeAtLeastVal]; by_cases hck : c < k <;> simp only [hck, hg0, ↓reduceIte] <;> omega

private lemma atLeastRunObs_of_val_eq {k l ω g c : ℕ} (hk : 1 ≤ k) (hω : ω ≤ l)
    (hpos : k ≤ c → 1 ≤ g) {s : Fin (atLeastRunDim k l)} (hs : s.val = encodeAtLeastVal k g c) :
    atLeastRunObs k l ω s = if g = ω then 1 else 0 := by
  rw [atLeastRunObs_apply, hs]
  by_cases hg0 : g = 0
  · subst hg0
    have hck : c < k := by by_contra hge; have := hpos (Nat.le_of_not_lt hge); omega
    rw [show encodeAtLeastVal k 0 c = c by simp [encodeAtLeastVal, hck]]
    by_cases hω0 : ω = 0
    · simp [hω0, hck]
    · have h1 : 1 * (k + 1) ≤ ω * (k + 1) := Nat.mul_le_mul_right (k + 1) (by omega)
      simp only [hω0, Ne.symm hω0, ↓reduceIte, ite_eq_right_iff]; rintro ⟨_, hlo, _⟩; omega
  · have hg1 : 1 ≤ g := Nat.pos_of_ne_zero hg0
    obtain ⟨hlo, hhi⟩ := encodeAtLeastVal_bounds_pos (c := c) hk hg1
    set v := encodeAtLeastVal k g c
    have hgek : k ≤ v := by
      have h1 : 1 * (k + 1) ≤ g * (k + 1) := Nat.mul_le_mul_right (k + 1) hg1; omega
    by_cases hω0 : ω = 0
    · simp only [hω0, hg0, ↓reduceIte]; exact if_neg (by omega)
    · simp only [hω0, ↓reduceIte, hω, true_and]
      by_cases hgω : g = ω
      · subst hgω; simp only [↓reduceIte]; exact if_pos ⟨hlo, hhi⟩
      · simp only [hgω, ↓reduceIte, ite_eq_right_iff, one_ne_zero, imp_false, not_and_or, not_lt,
          not_le]
        rcases Nat.lt_or_gt_of_ne hgω with hlt | hgt
        · left; have : (g + 1) * (k + 1) ≤ ω * (k + 1) := Nat.mul_le_mul_right _ hlt; omega
        · right; have : (ω + 1) * (k + 1) ≤ g * (k + 1) := Nat.mul_le_mul_right _ hgt; omega

private lemma atLeastRunStepVal_encodeAtLeastVal_false {k l g c : ℕ} (hk : 1 ≤ k)
    (hpos : k ≤ c → 1 ≤ g) :
    atLeastRunStepVal k l false (encodeAtLeastVal k g c) = encodeAtLeastVal k g 0 := by
  have hk0 : k ≠ 0 := by omega
  have h0k : 0 < k := by omega
  by_cases hg0 : g = 0
  · have hck : c < k := by by_contra hge; have := hpos (Nat.le_of_not_lt hge); omega
    rw [show encodeAtLeastVal k g c = c by simp [encodeAtLeastVal, hck, hg0]]
    simp [atLeastRunStepVal, encodeAtLeastVal, hk0, hck, hg0, h0k]
  · obtain ⟨rem, hrem_lt, hval⟩ : ∃ rem < k + 1,
        encodeAtLeastVal k g c = k + (g - 1) * (k + 1) + rem := by
      dsimp [encodeAtLeastVal]
      by_cases hck : c < k
      · exact ⟨1 + c, by omega, by simp [hck, hg0]⟩
      · exact ⟨0, by omega, by simp [hck]⟩
    rw [hval]
    have hdiv := sub_div_eq (b := k) (m := k + 1) (q := g - 1) (Nat.succ_pos k) hrem_lt
    simp [atLeastRunStepVal, encodeAtLeastVal, hk0,
      show ¬ (k + (g - 1) * (k + 1) + rem < k) by omega, hdiv, h0k, hg0]

private lemma atLeastRunStepVal_encodeAtLeastVal_true {k l g c : ℕ} (hk : 1 ≤ k) (hg : g ≤ l)
    (hg' : g + (if c + 1 = k then 1 else 0) ≤ l) :
    atLeastRunStepVal k l true (encodeAtLeastVal k g c) =
      encodeAtLeastVal k (g + if c + 1 = k then 1 else 0) (c + 1) := by
  have hk0 : k ≠ 0 := by omega
  by_cases hlt : c + 1 < k
  · have hck : c < k := by omega
    have hne : c + 1 ≠ k := by omega
    by_cases hg0 : g = 0
    · have hdim : c + 1 < atLeastRunDim k l := by
        have h1 : 1 * (k + 1) ≤ (l + 1) * (k + 1) := Nat.mul_le_mul_right (k + 1) (by omega)
        dsimp [atLeastRunDim]; omega
      rw [show encodeAtLeastVal k g c = c by simp [encodeAtLeastVal, hck, hg0]]
      simp [atLeastRunStepVal, encodeAtLeastVal, hk0, hck, hlt, hne, hg0, hdim]
    · rw [show encodeAtLeastVal k g c = k + (g - 1) * (k + 1) + (1 + c) by
        simp [encodeAtLeastVal, hck, hg0]]
      set v := k + (g - 1) * (k + 1) + (1 + c)
      have hmod : (v - k) % (k + 1) ≠ 0 := by
        rw [sub_mod_eq (b := k) (m := k + 1) (q := g - 1) (r := 1 + c) (by omega)]; omega
      have hdim : v + 1 < atLeastRunDim k l := by
        have := q_mul_add_lt_dim (q := g - 1) (l := l) (m := k + 1) (s := k + c + 2)
          (by omega) (by omega)
        dsimp [v, atLeastRunDim]; omega
      rw [show atLeastRunStepVal k l true v = v + 1 by
        simp [atLeastRunStepVal, hk0, show ¬ (v < k) by omega, hmod, hdim]]
      simp only [encodeAtLeastVal, hlt, hne, hg0, ↓reduceIte, Nat.add_zero]; dsimp [v]; omega
  · by_cases heq : c + 1 = k
    · have hck : c < k := by omega
      have hgl : g + 1 ≤ l := by simpa [heq] using hg'
      by_cases hg0 : g = 0
      · have hdim : c + 1 < atLeastRunDim k l := by
          have := q_mul_add_lt_dim (q := 0) (l := l) (m := k + 1) (s := c + 1) (by omega) (by omega)
          dsimp [atLeastRunDim]; omega
        rw [show encodeAtLeastVal k g c = c by simp [encodeAtLeastVal, hck, hg0],
          show atLeastRunStepVal k l true c = c + 1 by simp [atLeastRunStepVal, hk0, hck, hdim]]
        simp only [encodeAtLeastVal, heq, lt_irrefl, hg0, ↓reduceIte]; omega
      · rw [show encodeAtLeastVal k g c = k + (g - 1) * (k + 1) + (1 + c) by
          simp [encodeAtLeastVal, hck, hg0]]
        set v := k + (g - 1) * (k + 1) + (1 + c)
        have hmod : (v - k) % (k + 1) ≠ 0 := by
          rw [sub_mod_eq (b := k) (m := k + 1) (q := g - 1) (r := 1 + c) (by omega)]; omega
        have hmul_g := mul_pred_add (m := k + 1) hg0
        have hdim : v + 1 < atLeastRunDim k l := by
          have := q_mul_add_lt_dim (q := g) (l := l) (m := k + 1) (s := k) (by omega) (by omega)
          dsimp [v, atLeastRunDim]; omega
        rw [show atLeastRunStepVal k l true v = v + 1 by
          simp [atLeastRunStepVal, hk0, show ¬ (v < k) by omega, hmod, hdim]]
        simp only [encodeAtLeastVal, heq, lt_irrefl, ↓reduceIte, Nat.add_sub_cancel]
        dsimp [v]; omega
    · have hnck : ¬ (c < k) := by omega
      have hnck' : ¬ (c + 1 < k) := by omega
      rw [show encodeAtLeastVal k g c = k + (g - 1) * (k + 1) by simp [encodeAtLeastVal, hnck]]
      set v := k + (g - 1) * (k + 1)
      have hmod : (v - k) % (k + 1) = 0 := by
        have := sub_mod_eq (b := k) (m := k + 1) (q := g - 1) (r := 0) (by omega)
        dsimp [v]; exact this
      rw [show atLeastRunStepVal k l true v = v by
        simp [atLeastRunStepVal, hk0, show ¬ (v < k) by omega, hmod]]
      simp [encodeAtLeastVal, heq, hnck', v]

private lemma foldl_atLeastRunStep_val {k l : ℕ} (hk : 1 ≤ k) (bs : List Bool)
    (hl : (bs.length + 1) / (k + 1) ≤ l) :
    (bs.foldl (fun q b ↦ atLeastRunStep k l b q) ⟨0, pos_atLeastRunDim hk l⟩).val =
      encodeAtLeastVal k (atLeastRunCount k bs) (trailingTrueRun bs) := by
  induction bs using List.reverseRecOn with
  | nil => simp [encodeAtLeastVal, show 0 < k by omega]
  | append_singleton bs b ih =>
    have hl_prev : (bs.length + 1) / (k + 1) ≤ l := (Nat.div_le_div_right (by simp)).trans hl
    rw [List.foldl_append, List.foldl_cons, List.foldl_nil]
    change atLeastRunStepVal k l b
      (bs.foldl (fun q b ↦ atLeastRunStep k l b q) ⟨0, pos_atLeastRunDim hk l⟩).val = _
    rw [ih hl_prev]
    cases b with
    | false =>
      rw [atLeastRunStepVal_encodeAtLeastVal_false hk
        (one_le_atLeastRunCount_of_le_trailingTrueRun hk)]; simp
    | true =>
      have hg' : atLeastRunCount k bs + (if trailingTrueRun bs + 1 = k then 1 else 0) ≤ l := by
        rw [← atLeastRunCount_append_true hk bs]
        exact (atLeastRunCount_le_div k (bs ++ [true])).trans hl
      rw [atLeastRunStepVal_encodeAtLeastVal_true hk
        ((atLeastRunCount_le_div k bs).trans hl_prev) hg', atLeastRunCount_append_true hk bs]
      simp

/-- Deterministic prefix-tracking theorem for $G_{n,k}$: when `1 ≤ k`, `(bs.length + 1) / (k + 1)
≤ l`, and `ω ≤ l`, iterating `atLeastRunStep k l` from state `0` lands in the `ω`-observation
block (`1`) if `atLeastRunCount k bs = ω` and outside (`0`) otherwise. -/
theorem atLeastRunObs_foldl_eq_ite {k l ω : ℕ} (hk : 1 ≤ k) (hω : ω ≤ l) (bs : List Bool)
    (hl : (bs.length + 1) / (k + 1) ≤ l) :
    atLeastRunObs k l ω
        (bs.foldl (fun q b ↦ atLeastRunStep k l b q) ⟨0, pos_atLeastRunDim hk l⟩) =
      if atLeastRunCount k bs = ω then 1 else 0 :=
  atLeastRunObs_of_val_eq hk hω (one_le_atLeastRunCount_of_le_trailingTrueRun hk)
    (foldl_atLeastRunStep_val hk bs hl)

/-- Logical equivalence form of deterministic tracking for $G_{n,k}$. -/
theorem atLeastRunObs_foldl_eq_one_iff {k l ω : ℕ} (hk : 1 ≤ k) (hω : ω ≤ l) (bs : List Bool)
    (hl : (bs.length + 1) / (k + 1) ≤ l) :
    atLeastRunObs k l ω
        (bs.foldl (fun q b ↦ atLeastRunStep k l b q) ⟨0, pos_atLeastRunDim hk l⟩) = 1 ↔
      atLeastRunCount k bs = ω := by
  rw [atLeastRunObs_foldl_eq_ite hk hω bs hl]; split_ifs with h <;> simp [h]

/-- Fu & Koutras's finite Bernoulli sum theorem for $G_{n,k}$. -/
theorem dotProduct_atLeastRunObs_mulVec_pow {n k l ω : ℕ} (hk : 1 ≤ k)
    (hl : (n + 1) / (k + 1) ≤ l) (hω : ω ≤ l) (p : ℝ) :
    dotProduct (atLeastRunObs k l ω) (((atLeastRunMatrix k l p) ^ n).mulVec (atLeastRunInit k l)) =
      ∑ x : Fin n → Bool,
        (∏ i : Fin n, if x i then p else 1 - p) *
          (if finAtLeastRunCount n k x = ω then 1 else 0) := by
  let q₀ : Fin (atLeastRunDim k l) := ⟨0, pos_atLeastRunDim hk l⟩
  have hinit : atLeastRunInit k l = fun r ↦ if r = q₀ then 1 else 0 := by
    ext r; simp [atLeastRunInit, q₀, Fin.ext_iff]
  rw [hinit, atLeastRunMatrix, dotProduct_pow_mulVec_bernoulliStepMatrix]
  refine Finset.sum_congr rfl fun x _ ↦ ?_
  rw [atLeastRunObs_foldl_eq_ite hk hω (List.ofFn x) (by simpa using hl), finAtLeastRunCount_apply]

/-- Measure-theoretic probability mass formula for $G_{n,k}$ under mutually independent
`Bernoulli(p)` trials. -/
theorem measureReal_finAtLeastRunCount_eq_dotProduct {Ω : Type*} [MeasurableSpace Ω]
    {μ : Measure Ω} [IsProbabilityMeasure μ] {n k l ω : ℕ} (hk : 1 ≤ k)
    (hl : (n + 1) / (k + 1) ≤ l) (hω : ω ≤ l) {X : Fin n → Ω → Bool}
    (hmeas : ∀ i, Measurable (X i)) (hindep : iIndepFun X μ) {p : ℝ}
    (hp : ∀ i, μ.real {a | X i a = true} = p) :
    μ.real {a | finAtLeastRunCount n k (fun i ↦ X i a) = ω} =
      dotProduct (atLeastRunObs k l ω)
        (((atLeastRunMatrix k l p) ^ n).mulVec (atLeastRunInit k l)) := by
  rw [measureReal_bernoulli_indicator hmeas hindep hp (fun x ↦ finAtLeastRunCount n k x = ω),
    dotProduct_atLeastRunObs_mulVec_pow hk hl hω p]

end AtLeastRunEmbedding

section ExactRunEmbedding

/-- State-space dimension `(l + 1) * (k + 2) - 1` of Fu & Koutras's Markov-chain embedding for
$E_{n,k}$ with capacity `l`. -/
def exactRunDim (k l : ℕ) : ℕ := (l + 1) * (k + 2) - 1

lemma exactRunDim_def (k l : ℕ) : exactRunDim k l = (l + 1) * (k + 2) - 1 := by rfl

@[simp, grind =] lemma exactRunDim_zero_right (k : ℕ) : exactRunDim k 0 = k + 1 := by
  simp [exactRunDim]

lemma one_lt_exactRunDim {k : ℕ} (hk : 1 ≤ k) (l : ℕ) : 1 < exactRunDim k l := by
  have h1 : 1 * (k + 2) ≤ (l + 1) * (k + 2) := Nat.mul_le_mul_right (k + 2) (by omega)
  dsimp [exactRunDim]; omega

private def exactRunStepVal (k l : ℕ) (b : Bool) (v : ℕ) : ℕ :=
  if k = 0 then v
  else if v < k + 1 then
    if b then if v = 0 then v else if v + 1 < exactRunDim k l then v + 1 else 0 else 1
  else if b then
    if (v - (k + 1)) % (k + 2) = 0 then ((v - (k + 1)) / (k + 2)) * (k + 2)
    else if (v - (k + 1)) % (k + 2) = 1 then v
    else if v + 1 < exactRunDim k l then v + 1 else v
  else (k + 1) + ((v - (k + 1)) / (k + 2)) * (k + 2) + 2

private lemma exactRunStepVal_lt (k l : ℕ) (b : Bool) (s : Fin (exactRunDim k l)) :
    exactRunStepVal k l b s.val < exactRunDim k l := by
  have hslt : s.val < exactRunDim k l := s.isLt
  dsimp [exactRunStepVal]
  by_cases hk : k = 0
  · subst hk; simp only [↓reduceIte]; exact hslt
  · have hdim_base : k + 1 ≤ exactRunDim k l := by
      have h1 : 1 * (k + 2) ≤ (l + 1) * (k + 2) := Nat.mul_le_mul_right (k + 2) (by omega)
      dsimp [exactRunDim]; omega
    by_cases hs : s.val < k + 1
    · simp only [hk, hs, ↓reduceIte]
      cases b
      · simp only [Bool.false_eq_true, ↓reduceIte]; omega
      · by_cases hs0 : s.val = 0
        · simp only [hs0, ↓reduceIte]; omega
        · by_cases hn : s.val + 1 < exactRunDim k l
          · simp only [hs0, hn, ↓reduceIte]
          · simp only [hs0, hn, ↓reduceIte]; omega
    · simp only [hk, hs, ↓reduceIte]
      set w0 := (s.val - (k + 1)) / (k + 2)
      set rem := (s.val - (k + 1)) % (k + 2)
      have hdiv : (k + 2) * w0 + rem = s.val - (k + 1) := Nat.div_add_mod (s.val - (k + 1)) (k + 2)
      have hmul : w0 * (k + 2) = (k + 2) * w0 := Nat.mul_comm _ _
      cases b
      · simp only [Bool.false_eq_true, ↓reduceIte]
        have hw_lt : w0 < l := by
          by_contra hge
          have h1 : (k + 2) * l ≤ (k + 2) * w0 := Nat.mul_le_mul_left (k + 2) (by omega)
          have h2 : (l + 1) * (k + 2) = (k + 2) * l + (k + 2) := by ring
          dsimp [exactRunDim] at hslt; omega
        have := q_mul_add_lt_dim (m := k + 2) (s := k + 3) hw_lt (by omega)
        dsimp [exactRunDim]; omega
      · by_cases hr0 : rem = 0
        · simp only [hr0, ↓reduceIte]; dsimp [exactRunDim] at hslt ⊢; omega
        · by_cases hr1 : rem = 1
          · simp only [hr1, ↓reduceIte]; exact hslt
          · by_cases hn : s.val + 1 < exactRunDim k l
            · simp only [hr0, hr1, hn, ↓reduceIte]
            · simp only [hr0, hr1, hn, ↓reduceIte]; exact hslt

/-- Deterministic one-step state transition for Fu & Koutras's $E_{n,k}$ automaton on
`Fin (exactRunDim k l)`. -/
def exactRunStep (k l : ℕ) (b : Bool) (s : Fin (exactRunDim k l)) : Fin (exactRunDim k l) :=
  ⟨exactRunStepVal k l b s.val, exactRunStepVal_lt k l b s⟩

lemma exactRunStep_def (k l : ℕ) (b : Bool) (s : Fin (exactRunDim k l)) :
    (exactRunStep k l b s).val =
      if k = 0 then s.val
      else if s.val < k + 1 then
        if b then if s.val = 0 then s.val else if s.val + 1 < exactRunDim k l then s.val + 1 else 0
        else 1
      else if b then
        if (s.val - (k + 1)) % (k + 2) = 0 then ((s.val - (k + 1)) / (k + 2)) * (k + 2)
        else if (s.val - (k + 1)) % (k + 2) = 1 then s.val
        else if s.val + 1 < exactRunDim k l then s.val + 1 else s.val
      else (k + 1) + ((s.val - (k + 1)) / (k + 2)) * (k + 2) + 2 := by rfl

/-- Column-stochastic transition matrix of Fu & Koutras's finite Markov-chain embedding for
$E_{n,k}$. -/
def exactRunMatrix (k l : ℕ) (p : ℝ) :
    Matrix (Fin (exactRunDim k l)) (Fin (exactRunDim k l)) ℝ :=
  bernoulliStepMatrix (exactRunStep k l) p

lemma exactRunMatrix_def (k l : ℕ) (p : ℝ) :
    exactRunMatrix k l p = Matrix.of fun i j ↦
      (if i = exactRunStep k l true j then p else 0) +
        (if i = exactRunStep k l false j then 1 - p else 0) := by rfl

@[simp, grind =] lemma exactRunMatrix_apply (k l : ℕ) (p : ℝ)
    (i j : Fin (exactRunDim k l)) : exactRunMatrix k l p i j =
      (if i = exactRunStep k l true j then p else 0) +
        (if i = exactRunStep k l false j then 1 - p else 0) := by rfl

/-- Initial state vector `e_1` (`run_{0, 0}`) for the $E_{n,k}$ Markov-chain embedding. -/
def exactRunInit (k l : ℕ) (i : Fin (exactRunDim k l)) : ℝ := if i.val = 1 then 1 else 0

lemma exactRunInit_def (k l : ℕ) :
    exactRunInit k l = fun i ↦ if i.val = 1 then 1 else 0 := by rfl

@[simp, grind =] lemma exactRunInit_apply (k l : ℕ) (i : Fin (exactRunDim k l)) :
    exactRunInit k l i = if i.val = 1 then 1 else 0 := by rfl

/-- Observation indicator vector on the `ω`-th count block for the $E_{n,k}$ embedding. -/
def exactRunObs (k l ω : ℕ) (i : Fin (exactRunDim k l)) : ℝ :=
  if ω = 0 then if i.val < k + 1 then 1 else 0
  else if ω ≤ l ∧ (k + 2) * ω - 1 ≤ i.val ∧ i.val < (k + 2) * (ω + 1) - 1 then 1 else 0

lemma exactRunObs_def (k l ω : ℕ) : exactRunObs k l ω = fun i ↦
    if ω = 0 then if i.val < k + 1 then 1 else 0
    else if ω ≤ l ∧ (k + 2) * ω - 1 ≤ i.val ∧ i.val < (k + 2) * (ω + 1) - 1 then 1 else 0 := by rfl

@[simp, grind =] lemma exactRunObs_apply (k l ω : ℕ) (i : Fin (exactRunDim k l)) :
    exactRunObs k l ω i = if ω = 0 then if i.val < k + 1 then 1 else 0
      else if ω ≤ l ∧ (k + 2) * ω - 1 ≤ i.val ∧ i.val < (k + 2) * (ω + 1) - 1 then 1 else 0 := by
  rfl

/-- Every entry of `exactRunMatrix k l p` is nonnegative when `0 ≤ p ≤ 1`. -/
theorem exactRunMatrix_nonneg (k l : ℕ) {p : ℝ} (hp0 : 0 ≤ p) (hp1 : p ≤ 1)
    (i j : Fin (exactRunDim k l)) : 0 ≤ exactRunMatrix k l p i j :=
  bernoulliStepMatrix_nonneg (exactRunStep k l) hp0 hp1 i j

/-- Every column of `exactRunMatrix k l p` sums to `1`. -/
theorem sum_col_exactRunMatrix (k l : ℕ) (p : ℝ) (j : Fin (exactRunDim k l)) :
    ∑ i : Fin (exactRunDim k l), exactRunMatrix k l p i j = 1 :=
  sum_col_bernoulliStepMatrix (exactRunStep k l) p j

private def encodeExactVal (k e c : ℕ) : ℕ :=
  if c < k then if e = 0 then 1 + c else (k + 1) + (e - 1) * (k + 2) + (2 + c)
  else if c = k then (k + 1) + (e - 1) * (k + 2)
  else if e = 0 then 0 else (k + 1) + (e - 1) * (k + 2) + 1

private lemma encodeExactVal_bounds_pos {k e c : ℕ} (hk : 1 ≤ k) (he1 : 1 ≤ e) :
    (k + 2) * e - 1 ≤ encodeExactVal k e c ∧
      encodeExactVal k e c < (k + 2) * (e + 1) - 1 := by
  have he0 : e ≠ 0 := by omega
  have he_eq : (k + 2) * e = (e - 1) * (k + 2) + (k + 2) := by
    rw [Nat.mul_comm, mul_pred_add he0]
  have he_succ : (k + 2) * (e + 1) = (e - 1) * (k + 2) + 2 * (k + 2) := by
    rw [Nat.mul_succ, he_eq]; ring
  dsimp [encodeExactVal]
  by_cases hck : c < k
  · simp only [hck, he0, ↓reduceIte]; omega
  · by_cases hce : c = k
    · subst hce; simp only [lt_irrefl, ↓reduceIte]; omega
    · simp only [hck, hce, he0, ↓reduceIte]; omega

private lemma exactRunObs_of_val_eq {k l ω e c : ℕ} (hk : 1 ≤ k) (hω : ω ≤ l)
    (heq : c = k → 1 ≤ e) {s : Fin (exactRunDim k l)} (hs : s.val = encodeExactVal k e c) :
    exactRunObs k l ω s = if e = ω then 1 else 0 := by
  rw [exactRunObs_apply, hs]
  by_cases he0 : e = 0
  · subst he0
    have hcne : c ≠ k := fun h ↦ by have := heq h; omega
    set v := encodeExactVal k 0 c
    have hval_lt : v < k + 1 := by
      dsimp [v, encodeExactVal]
      by_cases hck : c < k <;> simp only [hck, hcne, ↓reduceIte] <;> omega
    by_cases hω0 : ω = 0
    · simp only [hω0, ↓reduceIte]; exact if_pos hval_lt
    · have h1 : (k + 2) * 1 ≤ (k + 2) * ω := Nat.mul_le_mul_left (k + 2) (by omega)
      simp only [hω0, Ne.symm hω0, ↓reduceIte, ite_eq_right_iff]; rintro ⟨_, hlo, _⟩; omega
  · have he1 : 1 ≤ e := Nat.pos_of_ne_zero he0
    obtain ⟨hlo, hhi⟩ := encodeExactVal_bounds_pos (c := c) hk he1
    set v := encodeExactVal k e c
    have hgek : k + 1 ≤ v := by
      have h1 : (k + 2) * 1 ≤ (k + 2) * e := Nat.mul_le_mul_left (k + 2) he1; omega
    by_cases hω0 : ω = 0
    · simp only [hω0, he0, ↓reduceIte]; exact if_neg (by omega)
    · simp only [hω0, ↓reduceIte, hω, true_and]
      by_cases heω : e = ω
      · subst heω; simp only [↓reduceIte]; exact if_pos ⟨hlo, hhi⟩
      · simp only [heω, ↓reduceIte, ite_eq_right_iff, one_ne_zero, imp_false, not_and_or, not_lt,
          not_le]
        rcases Nat.lt_or_gt_of_ne heω with hlt | hgt
        · left; have : (k + 2) * (e + 1) ≤ (k + 2) * ω := Nat.mul_le_mul_left _ hlt; omega
        · right; have : (k + 2) * (ω + 1) ≤ (k + 2) * e := Nat.mul_le_mul_left _ hgt; omega

private lemma exactRunStepVal_encodeExactVal_false {k l e c : ℕ} (hk : 1 ≤ k)
    (heq : c = k → 1 ≤ e) :
    exactRunStepVal k l false (encodeExactVal k e c) = encodeExactVal k e 0 := by
  have hk0 : k ≠ 0 := by omega
  have h0k : 0 < k := by omega
  by_cases he0 : e = 0
  · subst he0
    have hcne : c ≠ k := fun h ↦ by have := heq h; omega
    set v := encodeExactVal k 0 c
    have hlt : v < k + 1 := by
      dsimp [v, encodeExactVal]
      by_cases hck : c < k <;> simp only [hck, hcne, ↓reduceIte] <;> omega
    simp [exactRunStepVal, encodeExactVal, hk0, hlt, h0k]
  · obtain ⟨rem, hrem_lt, hval⟩ : ∃ rem < k + 2,
        encodeExactVal k e c = (k + 1) + (e - 1) * (k + 2) + rem := by
      dsimp [encodeExactVal]
      by_cases hck : c < k
      · exact ⟨2 + c, by omega, by simp [hck, he0]⟩
      · by_cases hce : c = k
        · subst hce; exact ⟨0, by omega, by simp⟩
        · exact ⟨1, by omega, by simp [hck, hce, he0]⟩
    rw [hval]
    have hdiv := sub_div_eq (b := k + 1) (m := k + 2) (q := e - 1) (by omega) hrem_lt
    simp [exactRunStepVal, encodeExactVal, hk0,
      show ¬ ((k + 1) + (e - 1) * (k + 2) + rem < k + 1) by omega, hdiv, h0k, he0]

private lemma exactRunStepVal_encodeExactVal_true {k l e c : ℕ} (hk : 1 ≤ k) (he : e ≤ l)
    (heq : c = k → 1 ≤ e)
    (he' : (if c + 1 = k then e + 1 else if c = k then e - 1 else e) ≤ l) :
    exactRunStepVal k l true (encodeExactVal k e c) =
      encodeExactVal k (if c + 1 = k then e + 1 else if c = k then e - 1 else e) (c + 1) := by
  have hk0 : k ≠ 0 := by omega
  by_cases hlt : c + 1 < k
  · have hck : c < k := by omega
    have hne1 : c + 1 ≠ k := by omega
    have hne0 : c ≠ k := by omega
    by_cases he0 : e = 0
    · have hdim : 1 + (c + 1) < exactRunDim k l := by
        have h1 : 1 * (k + 2) ≤ (l + 1) * (k + 2) := Nat.mul_le_mul_right (k + 2) (by omega)
        dsimp [exactRunDim]; omega
      rw [show encodeExactVal k e c = 1 + c by simp [encodeExactVal, hck, he0]]
      simp [exactRunStepVal, encodeExactVal, hk0, show 1 + c < k + 1 by omega, hdim, hlt, hne1,
        hne0, he0, Nat.add_assoc]
    · rw [show encodeExactVal k e c = (k + 1) + (e - 1) * (k + 2) + (2 + c) by
        simp [encodeExactVal, hck, he0]]
      set v := (k + 1) + (e - 1) * (k + 2) + (2 + c)
      have hrem := sub_mod_eq (b := k + 1) (m := k + 2) (q := e - 1) (r := 2 + c) (by omega)
      have hdim : v + 1 < exactRunDim k l := by
        have := q_mul_add_lt_dim (q := e - 1) (l := l) (m := k + 2) (s := k + c + 4)
          (by omega) (by omega)
        dsimp [v, exactRunDim]; omega
      rw [show exactRunStepVal k l true v = v + 1 by
        simp [exactRunStepVal, hk0, show ¬ (v < k + 1) by omega,
          show (v - (k + 1)) % (k + 2) ≠ 0 by rw [hrem]; omega,
          show (v - (k + 1)) % (k + 2) ≠ 1 by rw [hrem]; omega, hdim]]
      simp only [encodeExactVal, hlt, hne1, hne0, he0, ↓reduceIte]; dsimp [v]; omega
  · by_cases hc1 : c + 1 = k
    · have hck : c < k := by omega
      have hel : e + 1 ≤ l := by simpa [hc1] using he'
      by_cases he0 : e = 0
      · set v := 1 + c
        have hdim : v + 1 < exactRunDim k l := by
          have := q_mul_add_lt_dim (q := 0) (l := l) (m := k + 2) (s := v + 1)
            (by omega) (by omega)
          dsimp [exactRunDim]; omega
        rw [show encodeExactVal k e c = v by simp [encodeExactVal, hck, he0, v],
          show exactRunStepVal k l true v = v + 1 by
            simp [exactRunStepVal, hk0, show v < k + 1 by omega, show v ≠ 0 by omega, hdim]]
        simp only [encodeExactVal, hc1, lt_irrefl, he0, ↓reduceIte]; dsimp [v]; omega
      · rw [show encodeExactVal k e c = (k + 1) + (e - 1) * (k + 2) + (2 + c) by
          simp [encodeExactVal, hck, he0]]
        set v := (k + 1) + (e - 1) * (k + 2) + (2 + c)
        have hrem := sub_mod_eq (b := k + 1) (m := k + 2) (q := e - 1) (r := 2 + c) (by omega)
        have hmul_e := mul_pred_add (m := k + 2) he0
        have hdim : v + 1 < exactRunDim k l := by
          have := q_mul_add_lt_dim (q := e) (l := l) (m := k + 2) (s := k + 1)
            (by omega) (by omega)
          dsimp [v, exactRunDim]; omega
        rw [show exactRunStepVal k l true v = v + 1 by
          simp [exactRunStepVal, hk0, show ¬ (v < k + 1) by omega,
            show (v - (k + 1)) % (k + 2) ≠ 0 by rw [hrem]; omega,
            show (v - (k + 1)) % (k + 2) ≠ 1 by rw [hrem]; omega, hdim]]
        simp only [encodeExactVal, hc1, lt_irrefl, ↓reduceIte, Nat.add_sub_cancel]
        dsimp [v]; omega
    · by_cases hce : c = k
      · subst c
        have he1 : 1 ≤ e := heq rfl
        have hnlt : ¬ (k + 1 < k) := by omega
        rw [show encodeExactVal k e k = (k + 1) + (e - 1) * (k + 2) by simp [encodeExactVal]]
        set v := (k + 1) + (e - 1) * (k + 2)
        have hdiv : (v - (k + 1)) / (k + 2) = e - 1 :=
          sub_div_eq (b := k + 1) (m := k + 2) (q := e - 1) (r := 0) (by omega) (by omega)
        have hmod : (v - (k + 1)) % (k + 2) = 0 :=
          sub_mod_eq (b := k + 1) (m := k + 2) (q := e - 1) (r := 0) (by omega)
        rw [show exactRunStepVal k l true v = (e - 1) * (k + 2) by
          simp [exactRunStepVal, hk0, show ¬ (v < k + 1) by omega, hdiv, hmod]]
        by_cases he_one : e = 1
        · subst he_one; simp [encodeExactVal, hnlt]
        · have he2 : e - 1 ≠ 0 := by omega
          have := mul_pred_add (m := k + 2) he2
          simp only [encodeExactVal, hnlt, show k + 1 ≠ k by omega, he2, ↓reduceIte]; omega
      · have hnck : ¬ (c < k) := by omega
        have hnlt : ¬ (c + 1 < k) := by omega
        by_cases he0 : e = 0
        · rw [show encodeExactVal k e c = 0 by simp [encodeExactVal, hnck, hce, he0]]
          simp [exactRunStepVal, encodeExactVal, hk0, hnlt, hc1, hce, he0]
        · rw [show encodeExactVal k e c = (k + 1) + (e - 1) * (k + 2) + 1 by
            simp [encodeExactVal, hnck, hce, he0]]
          set v := (k + 1) + (e - 1) * (k + 2) + 1
          have hmod1 : (v - (k + 1)) % (k + 2) = 1 :=
            sub_mod_eq (b := k + 1) (m := k + 2) (q := e - 1) (r := 1) (by omega)
          rw [show exactRunStepVal k l true v = v by
            simp [exactRunStepVal, hk0, show ¬ (v < k + 1) by omega, hmod1]]
          simp [encodeExactVal, hc1, hce, hnlt, he0, v]

private lemma foldl_exactRunStep_val {k l : ℕ} (hk : 1 ≤ k) (bs : List Bool)
    (hl : (bs.length + 1) / (k + 1) ≤ l) :
    (bs.foldl (fun q b ↦ exactRunStep k l b q) ⟨1, one_lt_exactRunDim hk l⟩).val =
      encodeExactVal k (exactRunCount k bs) (trailingTrueRun bs) := by
  induction bs using List.reverseRecOn with
  | nil => simp [encodeExactVal, show 0 < k by omega]
  | append_singleton bs b ih =>
    have hl_prev : (bs.length + 1) / (k + 1) ≤ l := (Nat.div_le_div_right (by simp)).trans hl
    rw [List.foldl_append, List.foldl_cons, List.foldl_nil]
    change exactRunStepVal k l b
      (bs.foldl (fun q b ↦ exactRunStep k l b q) ⟨1, one_lt_exactRunDim hk l⟩).val = _
    rw [ih hl_prev]
    cases b with
    | false =>
      rw [exactRunStepVal_encodeExactVal_false hk
        (one_le_exactRunCount_of_trailingTrueRun_eq hk)]; simp
    | true =>
      have he' : (if trailingTrueRun bs + 1 = k then exactRunCount k bs + 1
          else if trailingTrueRun bs = k then exactRunCount k bs - 1
          else exactRunCount k bs) ≤ l := by
        rw [← exactRunCount_append_true hk bs]
        exact (exactRunCount_le_div k (bs ++ [true])).trans hl
      rw [exactRunStepVal_encodeExactVal_true hk ((exactRunCount_le_div k bs).trans hl_prev)
        (one_le_exactRunCount_of_trailingTrueRun_eq hk) he', exactRunCount_append_true hk bs]
      simp

/-- Deterministic prefix-tracking theorem for $E_{n,k}$: when `1 ≤ k`, `(bs.length + 1) / (k + 1)
≤ l`, and `ω ≤ l`, iterating `exactRunStep k l` from state `1` lands in the `ω`-observation block
(`1`) if `exactRunCount k bs = ω` and outside (`0`) otherwise. -/
theorem exactRunObs_foldl_eq_ite {k l ω : ℕ} (hk : 1 ≤ k) (hω : ω ≤ l) (bs : List Bool)
    (hl : (bs.length + 1) / (k + 1) ≤ l) :
    exactRunObs k l ω
        (bs.foldl (fun q b ↦ exactRunStep k l b q) ⟨1, one_lt_exactRunDim hk l⟩) =
      if exactRunCount k bs = ω then 1 else 0 :=
  exactRunObs_of_val_eq hk hω (one_le_exactRunCount_of_trailingTrueRun_eq hk)
    (foldl_exactRunStep_val hk bs hl)

/-- Logical equivalence form of deterministic tracking for $E_{n,k}$. -/
theorem exactRunObs_foldl_eq_one_iff {k l ω : ℕ} (hk : 1 ≤ k) (hω : ω ≤ l) (bs : List Bool)
    (hl : (bs.length + 1) / (k + 1) ≤ l) :
    exactRunObs k l ω
        (bs.foldl (fun q b ↦ exactRunStep k l b q) ⟨1, one_lt_exactRunDim hk l⟩) = 1 ↔
      exactRunCount k bs = ω := by
  rw [exactRunObs_foldl_eq_ite hk hω bs hl]; split_ifs with h <;> simp [h]

/-- Fu & Koutras's finite Bernoulli sum theorem for $E_{n,k}$. -/
theorem dotProduct_exactRunObs_mulVec_pow {n k l ω : ℕ} (hk : 1 ≤ k)
    (hl : (n + 1) / (k + 1) ≤ l) (hω : ω ≤ l) (p : ℝ) :
    dotProduct (exactRunObs k l ω) (((exactRunMatrix k l p) ^ n).mulVec (exactRunInit k l)) =
      ∑ x : Fin n → Bool,
        (∏ i : Fin n, if x i then p else 1 - p) *
          (if finExactRunCount n k x = ω then 1 else 0) := by
  let q₁ : Fin (exactRunDim k l) := ⟨1, one_lt_exactRunDim hk l⟩
  have hinit : exactRunInit k l = fun r ↦ if r = q₁ then 1 else 0 := by
    ext r; simp [exactRunInit, q₁, Fin.ext_iff]
  rw [hinit, exactRunMatrix, dotProduct_pow_mulVec_bernoulliStepMatrix]
  refine Finset.sum_congr rfl fun x _ ↦ ?_
  rw [exactRunObs_foldl_eq_ite hk hω (List.ofFn x) (by simpa using hl), finExactRunCount_apply]

/-- Measure-theoretic probability mass formula for $E_{n,k}$ under mutually independent
`Bernoulli(p)` trials. -/
theorem measureReal_finExactRunCount_eq_dotProduct {Ω : Type*} [MeasurableSpace Ω]
    {μ : Measure Ω} [IsProbabilityMeasure μ] {n k l ω : ℕ} (hk : 1 ≤ k)
    (hl : (n + 1) / (k + 1) ≤ l) (hω : ω ≤ l) {X : Fin n → Ω → Bool}
    (hmeas : ∀ i, Measurable (X i)) (hindep : iIndepFun X μ) {p : ℝ}
    (hp : ∀ i, μ.real {a | X i a = true} = p) :
    μ.real {a | finExactRunCount n k (fun i ↦ X i a) = ω} =
      dotProduct (exactRunObs k l ω)
        (((exactRunMatrix k l p) ^ n).mulVec (exactRunInit k l)) := by
  rw [measureReal_bernoulli_indicator hmeas hindep hp (fun x ↦ finExactRunCount n k x = ω),
    dotProduct_exactRunObs_mulVec_pow hk hl hω p]

end ExactRunEmbedding

section StepHistogramCorollaries

/-- Exact Markov-chain embedding of `stepRunHistogram M (List.ofFn (X · a)) lam` for `1 ≤ M` and
`2 ≤ lam` under mutually independent `Bernoulli(p)` internal boundary indicators. -/
theorem measureReal_stepRunHistogram_eq_dotProduct {Ω : Type*} [MeasurableSpace Ω]
    {μ : Measure Ω} [IsProbabilityMeasure μ] {M lam l ω : ℕ} (hM : 1 ≤ M) (hlam : 2 ≤ lam)
    (hl : M / lam ≤ l) (hω : ω ≤ l) {X : Fin (M - 1) → Ω → Bool}
    (hmeas : ∀ i, Measurable (X i)) (hindep : iIndepFun X μ) {p : ℝ}
    (hp : ∀ i, μ.real {a | X i a = true} = p) :
    μ.real {a | stepRunHistogram M (List.ofFn fun i ↦ X i a) lam = ω} =
      dotProduct (exactRunObs (lam - 1) l ω)
        (((exactRunMatrix (lam - 1) l p) ^ (M - 1)).mulVec (exactRunInit (lam - 1) l)) := by
  rw [show {a | stepRunHistogram M (List.ofFn fun i ↦ X i a) lam = ω} =
      {a | finExactRunCount (M - 1) (lam - 1) (fun i ↦ X i a) = ω} by
    ext a; simp [stepRunHistogram_eq_exactRunCount hM hlam]]
  exact measureReal_finExactRunCount_eq_dotProduct (by omega)
    (by rwa [show M - 1 + 1 = M by omega, show lam - 1 + 1 = lam by omega]) hω hmeas hindep hp

/-- Exact Markov-chain embedding of the tail step-block histogram
`∑ j ∈ Finset.Icc lam M, stepRunHistogram M (List.ofFn (X · a)) j` for `1 ≤ M` and `2 ≤ lam`. -/
theorem measureReal_sum_stepRunHistogram_eq_dotProduct {Ω : Type*} [MeasurableSpace Ω]
    {μ : Measure Ω} [IsProbabilityMeasure μ] {M lam l ω : ℕ} (hM : 1 ≤ M) (hlam : 2 ≤ lam)
    (hl : M / lam ≤ l) (hω : ω ≤ l) {X : Fin (M - 1) → Ω → Bool}
    (hmeas : ∀ i, Measurable (X i)) (hindep : iIndepFun X μ) {p : ℝ}
    (hp : ∀ i, μ.real {a | X i a = true} = p) :
    μ.real {a | ∑ j ∈ Finset.Icc lam M, stepRunHistogram M (List.ofFn fun i ↦ X i a) j = ω} =
      dotProduct (atLeastRunObs (lam - 1) l ω)
        (((atLeastRunMatrix (lam - 1) l p) ^ (M - 1)).mulVec (atLeastRunInit (lam - 1) l)) := by
  rw [show {a | ∑ j ∈ Finset.Icc lam M, stepRunHistogram M (List.ofFn fun i ↦ X i a) j = ω} =
      {a | finAtLeastRunCount (M - 1) (lam - 1) (fun i ↦ X i a) = ω} by
    ext a; simp [sum_stepRunHistogram_eq_atLeastRunCount hM hlam List.length_ofFn]]
  exact measureReal_finAtLeastRunCount_eq_dotProduct (by omega)
    (by rwa [show M - 1 + 1 = M by omega, show lam - 1 + 1 = lam by omega]) hω hmeas hindep hp

end StepHistogramCorollaries

section SharpnessAndWitnesses

/-- Hypothesis-sharpness counterexample for $G_{n,k}$: when `n = 1, k = 1, l = 0, ω = 0, p = 1`,
`(n + 1) / (k + 1) = 1 > 0 = l` fails, and `dotProduct (atLeastRunObs 1 0 0) ... = 1 ≠ 0`. -/
theorem atLeastRun_embedding_false_of_lt_capacity :
    dotProduct (atLeastRunObs 1 0 0) (((atLeastRunMatrix 1 0 1) ^ 1).mulVec (atLeastRunInit 1 0)) =
      1 ∧ (∑ x : Fin 1 → Bool, (∏ i : Fin 1, if x i then (1 : ℝ) else 1 - 1) *
        (if finAtLeastRunCount 1 1 x = 0 then 1 else 0)) = 0 := by
  refine ⟨?_, by rw [sum_fin_succ_bool]; simp [Finset.univ_unique, List.ofFn_succ,
    atLeastRunCount_def]⟩
  rw [show atLeastRunInit 1 0 =
      fun r ↦ if r = ⟨0, pos_atLeastRunDim (by decide) 0⟩ then 1 else 0 by
    ext r; simp [atLeastRunInit, Fin.ext_iff], atLeastRunMatrix,
    dotProduct_pow_mulVec_bernoulliStepMatrix, sum_fin_succ_bool]
  simp [Finset.univ_unique, List.ofFn_succ, atLeastRunObs, atLeastRunStep, atLeastRunStepVal,
    atLeastRunDim]

/-- Hypothesis-sharpness counterexample for $E_{n,k}$: when `n = 1, k = 1, l = 0, ω = 0, p = 1`,
`(n + 1) / (k + 1) = 1 > 0 = l` fails, and `dotProduct (exactRunObs 1 0 0) ... = 1 ≠ 0`. -/
theorem exactRun_embedding_false_of_lt_capacity :
    dotProduct (exactRunObs 1 0 0) (((exactRunMatrix 1 0 1) ^ 1).mulVec (exactRunInit 1 0)) = 1 ∧
      (∑ x : Fin 1 → Bool, (∏ i : Fin 1, if x i then (1 : ℝ) else 1 - 1) *
        (if finExactRunCount 1 1 x = 0 then 1 else 0)) = 0 := by
  refine ⟨?_, by rw [sum_fin_succ_bool]; simp [Finset.univ_unique, List.ofFn_succ,
    exactRunCount_def]⟩
  rw [show exactRunInit 1 0 =
      fun r ↦ if r = ⟨1, one_lt_exactRunDim (by decide) 0⟩ then 1 else 0 by
    ext r; simp [exactRunInit, Fin.ext_iff], exactRunMatrix,
    dotProduct_pow_mulVec_bernoulliStepMatrix, sum_fin_succ_bool]
  simp [Finset.univ_unique, List.ofFn_succ, exactRunObs, exactRunStep, exactRunStepVal, exactRunDim]

private lemma sum_bernoulli_three (p : ℝ) (g : List ℕ → ℝ) :
    (∑ x : Fin 3 → Bool,
      (∏ i : Fin 3, if x i then p else 1 - p) * g (maximalRunLengths (List.ofFn x))) =
      (1 - p) ^ 3 * g [] + 3 * p * (1 - p) ^ 2 * g [1] + 2 * p ^ 2 * (1 - p) * g [2] +
        p ^ 2 * (1 - p) * g [1, 1] + p ^ 3 * g [3] := by
  rw [sum_fin_succ_bool, sum_fin_succ_bool, sum_fin_succ_bool,
    sum_fin_succ_bool, sum_fin_succ_bool, sum_fin_succ_bool, sum_fin_succ_bool]
  simp only [Finset.univ_unique, Finset.sum_singleton, Fin.prod_univ_three,
    show (1 : Fin 3) = Fin.succ 0 from rfl, show (2 : Fin 3) = Fin.succ (Fin.succ 0) from rfl,
    List.ofFn_succ, List.ofFn_zero, Fin.cons_zero, Fin.cons_succ, ↓reduceIte, Bool.false_eq_true]
  have h110 : maximalRunLengths [true, true, false] = [2] := by
    simpa using maximalRunLengths_replicate_true_append_false_cons (n := 2) (by decide) []
  have h011 : maximalRunLengths [true, true] = [2] :=
    maximalRunLengths_replicate_true (n := 2) (by decide)
  have h111 : maximalRunLengths [true, true, true] = [3] :=
    maximalRunLengths_replicate_true (n := 3) (by decide)
  simp only [maximalRunLengths_false_cons, maximalRunLengths_nil,
    maximalRunLengths_singleton_true, maximalRunLengths_true_false_cons, h110, h011, h111]; ring

/-- Explicit evaluation $\mathbb{P}(G_{3,1} = 2) = p^2 (1 - p)$ via `atLeastRunMatrix 1 2 p`. -/
theorem dotProduct_atLeastRunObs_three_one_two (p : ℝ) :
    dotProduct (atLeastRunObs 1 2 2) (((atLeastRunMatrix 1 2 p) ^ 3).mulVec (atLeastRunInit 1 2)) =
      p ^ 2 * (1 - p) := by
  rw [dotProduct_atLeastRunObs_mulVec_pow (by decide) (by decide) (by decide) p]
  simp only [finAtLeastRunCount_apply, atLeastRunCount_def]
  rw [sum_bernoulli_three p (fun rs ↦ if rs.countP (· ≥ 1) = 2 then 1 else 0)]; norm_num

/-- Explicit evaluation $\mathbb{P}(E_{3,1} = 2) = p^2 (1 - p)$ via `exactRunMatrix 1 2 p`. -/
theorem dotProduct_exactRunObs_three_one_two (p : ℝ) :
    dotProduct (exactRunObs 1 2 2) (((exactRunMatrix 1 2 p) ^ 3).mulVec (exactRunInit 1 2)) =
      p ^ 2 * (1 - p) := by
  rw [dotProduct_exactRunObs_mulVec_pow (by decide) (by decide) (by decide) p]
  simp only [finExactRunCount_apply, exactRunCount_def]
  rw [sum_bernoulli_three p (fun rs ↦ if rs.count 1 = 2 then 1 else 0)]; norm_num

/-- Explicit evaluation $\mathbb{P}(G_{3,1} = 1) = 3 p (1 - p)^2 + 2 p^2 (1 - p) + p^3$. -/
theorem dotProduct_atLeastRunObs_three_one_one (p : ℝ) :
    dotProduct (atLeastRunObs 1 2 1) (((atLeastRunMatrix 1 2 p) ^ 3).mulVec (atLeastRunInit 1 2)) =
      3 * p * (1 - p) ^ 2 + 2 * p ^ 2 * (1 - p) + p ^ 3 := by
  rw [dotProduct_atLeastRunObs_mulVec_pow (by decide) (by decide) (by decide) p]
  simp only [finAtLeastRunCount_apply, atLeastRunCount_def]
  rw [sum_bernoulli_three p (fun rs ↦ if rs.countP (· ≥ 1) = 1 then 1 else 0)]; norm_num

/-- Explicit evaluation $\mathbb{P}(E_{3,1} = 1) = 3 p (1 - p)^2$, strictly separating $E_{3,1}$
from $G_{3,1}$ whenever `p ∉ {0, 1}`. -/
theorem dotProduct_exactRunObs_three_one_one (p : ℝ) :
    dotProduct (exactRunObs 1 2 1) (((exactRunMatrix 1 2 p) ^ 3).mulVec (exactRunInit 1 2)) =
      3 * p * (1 - p) ^ 2 := by
  rw [dotProduct_exactRunObs_mulVec_pow (by decide) (by decide) (by decide) p]
  simp only [finExactRunCount_apply, exactRunCount_def]
  rw [sum_bernoulli_three p (fun rs ↦ if rs.count 1 = 1 then 1 else 0)]; norm_num

end SharpnessAndWitnesses
end ProbabilityTheory
