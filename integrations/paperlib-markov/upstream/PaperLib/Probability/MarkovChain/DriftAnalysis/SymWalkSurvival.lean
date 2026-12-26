/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use if_pos and explicit derivative congruences for four polynomial coefficients. -/
module

public import Mathlib.Analysis.SpecialFunctions.Log.Basic

import Mathlib.Analysis.Complex.ExponentialBounds
import Mathlib.Analysis.SpecialFunctions.Trigonometric.DerivHyp
import TauCeti.Analysis.SpecialFunctions.Exp.QuadraticBound

/-!
# Survival Concavity and Hyperbolic Cosine Barrier for Symmetric Lazy Walks

This module proves the deterministic finite-horizon survival estimates underlying the symmetric
jump-walk hitting-time lower bound in `PaperLib.Probability.MarkovChain.DriftAnalysis.JumpWalk`:

1. **Symmetric lazy walk survival function (`PaperLib.ProbabilityTheory.symWalkSurv`)**:
   finite-horizon survival probability `symWalkSurv d r t z` for a lazy symmetric nearest-neighbor
   walk on `ℤ` with step probability `r ∈ [0, 1 / 2]` to each neighbor `z ± 1` killed outside
   `(-d, d)`, satisfying symmetry `symWalkSurv d r t (-z) = symWalkSurv d r t z`, bounds in
   `[0, 1]`, nonpositivity of its discrete Laplacian `discLap`, and `ℕ`-antitonicity on non-negative
   starting positions.
2. **Hyperbolic cosine barrier (`PaperLib.ProbabilityTheory.symWalkSurv_ge_cosh_barrier`,
   `PaperLib.ProbabilityTheory.symWalkSurv_lower_bound`)**:
   comparing `symWalkSurv d r t z` against a tilted `cosh (θ z)` barrier gives
   `4 / 5 ≤ symWalkSurv d r m 0` whenever `4 * log 10 ≤ d`, `0 ≤ r`, `2 * r ≤ 1`, and
   `2 * r * m ≤ d ^ 2 / (2 * log 10)`.

## Main declarations

- `PaperLib.ProbabilityTheory.symWalkSurv`, `PaperLib.ProbabilityTheory.symWalkSurv_zero_time`,
  `PaperLib.ProbabilityTheory.symWalkSurv_succ_time`,
  `PaperLib.ProbabilityTheory.symWalkSurv_nonneg`,
  `PaperLib.ProbabilityTheory.symWalkSurv_le_one`,
  `PaperLib.ProbabilityTheory.symWalkSurv_eq_zero_of_ge`,
  `PaperLib.ProbabilityTheory.symWalkSurv_neg`.
- `PaperLib.ProbabilityTheory.discLap`, `PaperLib.ProbabilityTheory.discLap_def`,
  `PaperLib.ProbabilityTheory.discLap_neg`,
  `PaperLib.ProbabilityTheory.discLap_symWalkSurv_nonpos`,
  `PaperLib.ProbabilityTheory.symWalkSurv_antitone_nat`.
- `PaperLib.ProbabilityTheory.symWalkSurv_ge_cosh_barrier`,
  `PaperLib.ProbabilityTheory.symWalkSurv_lower_bound`.
-/

public section

open Real

namespace PaperLib.ProbabilityTheory

/-! ### 1. Symmetric Lazy Walk Survival Concavity and Monotonicity -/

section SurvivalConcavity

private lemma log_ten_lt_twelve_div_five : Real.log 10 < 12 / 5 := by
  have hexp : (10 : ℝ) ^ 5 < Real.exp 12 := by
    have hpow : (27 / 10 : ℝ) ^ 12 < (Real.exp 1) ^ 12 := by
      refine pow_lt_pow_left₀ ?_ (by norm_num) (by norm_num)
      exact lt_trans (by norm_num) Real.exp_one_gt_d9
    have hnum : (10 : ℝ) ^ 5 < (27 / 10 : ℝ) ^ 12 := by norm_num
    rw [← Real.exp_nat_mul, mul_one] at hpow
    exact hnum.trans hpow
  have hlog : Real.log ((10 : ℝ) ^ 5) < 12 := (Real.log_lt_iff_lt_exp (by norm_num)).2 hexp
  rw [Real.log_pow] at hlog
  norm_num at hlog
  linarith

private lemma ten_le_of_four_mul_log_ten_le {d : ℕ} (hd : 4 * Real.log 10 ≤ (d : ℝ)) : 10 ≤ d := by
  have hlt : (9 : ℝ) < 4 * Real.log 10 := by
    have hexp : Real.exp 9 < (10 : ℝ) ^ 4 := by
      have hpow : (Real.exp 1) ^ 9 < (272 / 100 : ℝ) ^ 9 := by
        refine pow_lt_pow_left₀ ?_ (Real.exp_pos 1).le (by norm_num)
        exact Real.exp_one_lt_d9.trans (by norm_num)
      have hnum : (272 / 100 : ℝ) ^ 9 < (10 : ℝ) ^ 4 := by norm_num
      rw [← Real.exp_nat_mul, mul_one] at hpow
      exact hpow.trans hnum
    have hlog : (9 : ℝ) < Real.log ((10 : ℝ) ^ 4) := (Real.lt_log_iff_exp_lt (by norm_num)).2 hexp
    rwa [Real.log_pow] at hlog
  exact_mod_cast (show (9 : ℕ) < d by exact_mod_cast hlt.trans_le hd)

/-- Symmetric lazy random walk survival probabilities on `ℤ ∩ (-d, d)`: `symWalkSurv d r t z` is
the probability that a lazy symmetric walk started at `z : ℤ` with step probability `r` to each
neighbor `z ± 1` stays strictly within `(-d, d)` for `t` steps. -/
def symWalkSurv (d : ℕ) (r : ℝ) : ℕ → ℤ → ℝ
  | 0, z => if Int.natAbs z < d then 1 else 0
  | t + 1, z =>
      if Int.natAbs z < d then
        r * symWalkSurv d r t (z - 1) + (1 - 2 * r) * symWalkSurv d r t z +
          r * symWalkSurv d r t (z + 1)
      else 0

/-- Definitional time-zero evaluation of `symWalkSurv`. -/
@[simp, grind =]
theorem symWalkSurv_zero_time (d : ℕ) (r : ℝ) (z : ℤ) :
    symWalkSurv d r 0 z = if Int.natAbs z < d then 1 else 0 := by
  rfl

/-- Definitional successor-time recurrence of `symWalkSurv`. -/
@[simp, grind =]
theorem symWalkSurv_succ_time (d : ℕ) (r : ℝ) (t : ℕ) (z : ℤ) :
    symWalkSurv d r (t + 1) z =
      if Int.natAbs z < d then
        r * symWalkSurv d r t (z - 1) + (1 - 2 * r) * symWalkSurv d r t z +
          r * symWalkSurv d r t (z + 1)
      else 0 := by
  rfl

/-- Nonnegativity of `symWalkSurv d r t z` for lazy symmetric step probabilities `0 ≤ r` with
`2 * r ≤ 1`. -/
theorem symWalkSurv_nonneg {d : ℕ} {r : ℝ} (hr0 : 0 ≤ r) (hr1 : 2 * r ≤ 1) :
    ∀ t z, 0 ≤ symWalkSurv d r t z
  | 0, z => by
    rw [symWalkSurv_zero_time]
    split_ifs <;> norm_num
  | t + 1, z => by
    rw [symWalkSurv_succ_time]
    split_ifs
    · have h1 := symWalkSurv_nonneg (d := d) hr0 hr1 t (z - 1)
      have h2 := symWalkSurv_nonneg (d := d) hr0 hr1 t z
      have h3 := symWalkSurv_nonneg (d := d) hr0 hr1 t (z + 1)
      have _h12r : 0 ≤ 1 - 2 * r := sub_nonneg.mpr hr1
      positivity
    · exact le_rfl

/-- Upper bound `symWalkSurv d r t z ≤ 1` for lazy symmetric step probabilities `0 ≤ r` with
`2 * r ≤ 1`. -/
theorem symWalkSurv_le_one {d : ℕ} {r : ℝ} (hr0 : 0 ≤ r) (hr1 : 2 * r ≤ 1) :
    ∀ t z, symWalkSurv d r t z ≤ 1
  | 0, z => by
    rw [symWalkSurv_zero_time]
    split_ifs <;> norm_num
  | t + 1, z => by
    rw [symWalkSurv_succ_time]
    split_ifs
    · have h1 := symWalkSurv_le_one (d := d) hr0 hr1 t (z - 1)
      have h2 := symWalkSurv_le_one (d := d) hr0 hr1 t z
      have h3 := symWalkSurv_le_one (d := d) hr0 hr1 t (z + 1)
      have _h12r : 0 ≤ 1 - 2 * r := sub_nonneg.mpr hr1
      nlinarith
    · exact zero_le_one

/-- Boundary vanishing: `symWalkSurv d r t z = 0` whenever `d ≤ Int.natAbs z`. -/
theorem symWalkSurv_eq_zero_of_ge {d : ℕ} {r : ℝ} :
    ∀ t z, d ≤ Int.natAbs z → symWalkSurv d r t z = 0
  | 0, z, hz => by simp [Nat.not_lt.mpr hz]
  | t + 1, z, hz => by simp [Nat.not_lt.mpr hz]

/-- Spatial reflection symmetry `symWalkSurv d r t (-z) = symWalkSurv d r t z`. -/
@[simp]
theorem symWalkSurv_neg {d : ℕ} {r : ℝ} :
    ∀ t z, symWalkSurv d r t (-z) = symWalkSurv d r t z
  | 0, z => by simp
  | t + 1, z => by
    rw [symWalkSurv_succ_time, symWalkSurv_succ_time, Int.natAbs_neg]
    split_ifs
    · have hm : -z - 1 = -(z + 1) := by ring
      have hp : -z + 1 = -(z - 1) := by ring
      rw [hm, hp, symWalkSurv_neg t (z + 1), symWalkSurv_neg t z, symWalkSurv_neg t (z - 1)]
      ring
    · rfl

/-- Discrete second-difference Laplacian `f (z + 1) - 2 * f z + f (z - 1)` on `ℤ`. -/
def discLap (f : ℤ → ℝ) (z : ℤ) : ℝ :=
  f (z + 1) - 2 * f z + f (z - 1)

/-- Definitional unfolding of `PaperLib.ProbabilityTheory.discLap`. -/
theorem discLap_def (f : ℤ → ℝ) (z : ℤ) :
    discLap f z = f (z + 1) - 2 * f z + f (z - 1) := by
  rfl

/-- Reflection symmetry of `discLap` for even functions on `ℤ`. -/
theorem discLap_neg {f : ℤ → ℝ} (heven : ∀ x, f (-x) = f x) (z : ℤ) :
    discLap f (-z) = discLap f z := by
  rw [discLap_def, discLap_def,
    show -z + 1 = -(z - 1) by ring, show -z - 1 = -(z + 1) by ring, heven, heven, heven]
  ring

/-- **Discrete concavity of symmetric walk survival**: for `2 ≤ d`, `0 ≤ r`, `2 * r ≤ 1`, and
`Int.natAbs z < d`, the discrete Laplacian of `symWalkSurv d r t` at `z` is nonpositive. -/
theorem discLap_symWalkSurv_nonpos {d : ℕ} (hd : 2 ≤ d) {r : ℝ} (hr0 : 0 ≤ r)
    (hr1 : 2 * r ≤ 1) :
    ∀ t z, Int.natAbs z < d → discLap (symWalkSurv d r t) z ≤ 0
  | 0, z, hz => by
    rw [discLap_def]
    have h0 : symWalkSurv d r 0 z = 1 := by simp [hz]
    have h1 := symWalkSurv_le_one (d := d) hr0 hr1 0 (z + 1)
    have h2 := symWalkSurv_le_one (d := d) hr0 hr1 0 (z - 1)
    linarith
  | t + 1, z, hz => by
    have hih : ∀ y : ℤ, Int.natAbs y < d → discLap (symWalkSurv d r t) y ≤ 0 :=
      discLap_symWalkSurv_nonpos hd hr0 hr1 t
    suffices hnonneg : ∀ y : ℤ, 0 ≤ y → Int.natAbs y < d →
        discLap (symWalkSurv d r (t + 1)) y ≤ 0 by
      rcases le_total 0 z with hz0 | hz0
      · exact hnonneg z hz0 hz
      · rw [← discLap_neg (symWalkSurv_neg (d := d) (r := r) (t + 1)) z]
        exact hnonneg (-z) (neg_nonneg.mpr hz0) (by simpa using hz)
    intro y hy0 hyd
    obtain ⟨s, rfl⟩ := Int.eq_ofNat_of_zero_le hy0
    have hsd : s < d := by simpa using hyd
    have _h12r : 0 ≤ 1 - 2 * r := sub_nonneg.mpr hr1
    by_cases hs_edge : s + 1 < d
    · have hy_p : Int.natAbs ((s : ℤ) + 1) < d := by
        rw [show (s : ℤ) + 1 = ((s + 1 : ℕ) : ℤ) by omega, Int.natAbs_natCast]
        exact hs_edge
      have hy_m : Int.natAbs ((s : ℤ) - 1) < d := by omega
      have hsucc_eq : ∀ x : ℤ, Int.natAbs x < d →
          symWalkSurv d r (t + 1) x = symWalkSurv d r t x + r * discLap (symWalkSurv d r t) x :=
        fun x hx ↦ by
          rw [symWalkSurv_succ_time, if_pos hx, discLap_def]
          ring
      rw [discLap_def, hsucc_eq ((s : ℤ) + 1) hy_p, hsucc_eq (s : ℤ) hyd,
        hsucc_eq ((s : ℤ) - 1) hy_m]
      have hcomb :
          (symWalkSurv d r t ((s : ℤ) + 1) + r * discLap (symWalkSurv d r t) ((s : ℤ) + 1)) -
              2 * (symWalkSurv d r t s + r * discLap (symWalkSurv d r t) s) +
              (symWalkSurv d r t ((s : ℤ) - 1) + r * discLap (symWalkSurv d r t) ((s : ℤ) - 1)) =
            (1 - 2 * r) * discLap (symWalkSurv d r t) s +
              r * discLap (symWalkSurv d r t) ((s : ℤ) + 1) +
              r * discLap (symWalkSurv d r t) ((s : ℤ) - 1) := by
        rw [discLap_def, discLap_def, discLap_def]
        ring
      rw [hcomb]
      have d1 := hih s hyd
      have d2 := hih ((s : ℤ) + 1) hy_p
      have d3 := hih ((s : ℤ) - 1) hy_m
      nlinarith
    · have _hs_eq : s + 1 = d := by omega
      have hsucc_d : symWalkSurv d r (t + 1) ((s : ℤ) + 1) = 0 :=
        symWalkSurv_eq_zero_of_ge (t + 1) ((s : ℤ) + 1) (by omega)
      have ht_d : symWalkSurv d r t ((s : ℤ) + 1) = 0 :=
        symWalkSurv_eq_zero_of_ge t ((s : ℤ) + 1) (by omega)
      have hy_m : Int.natAbs ((s : ℤ) - 1) < d := by omega
      have hsucc_s : symWalkSurv d r (t + 1) (s : ℤ) =
          symWalkSurv d r t (s : ℤ) + r * discLap (symWalkSurv d r t) (s : ℤ) := by
        rw [symWalkSurv_succ_time, if_pos hyd, discLap_def]
        ring
      have hsucc_m : symWalkSurv d r (t + 1) ((s : ℤ) - 1) =
          symWalkSurv d r t ((s : ℤ) - 1) + r * discLap (symWalkSurv d r t) ((s : ℤ) - 1) := by
        rw [symWalkSurv_succ_time, if_pos hy_m, discLap_def]
        ring
      rw [discLap_def, hsucc_d, hsucc_s, hsucc_m]
      have hcomb :
          0 - 2 * (symWalkSurv d r t s + r * discLap (symWalkSurv d r t) s) +
              (symWalkSurv d r t ((s : ℤ) - 1) + r * discLap (symWalkSurv d r t) ((s : ℤ) - 1)) =
            (1 - 2 * r) * discLap (symWalkSurv d r t) s +
              r * discLap (symWalkSurv d r t) ((s : ℤ) - 1) := by
        rw [discLap_def, discLap_def, ht_d]
        ring
      rw [hcomb]
      have d1 := hih s hyd
      have d3 := hih ((s : ℤ) - 1) hy_m
      nlinarith

/-- **Spatial antitonicity of symmetric walk survival on `ℕ`**: for `2 ≤ d`, `0 ≤ r`,
`2 * r ≤ 1`, and any `t s : ℕ`, `symWalkSurv d r t (s + 1) ≤ symWalkSurv d r t s`. -/
theorem symWalkSurv_antitone_nat {d : ℕ} (hd : 2 ≤ d) {r : ℝ} (hr0 : 0 ≤ r)
    (hr1 : 2 * r ≤ 1) (t s : ℕ) :
    symWalkSurv d r t ((s + 1 : ℕ) : ℤ) ≤ symWalkSurv d r t (s : ℤ) := by
  cases s with
  | zero =>
    have h0 := discLap_symWalkSurv_nonpos hd hr0 hr1 t 0 (by omega)
    rw [discLap_def, show (0 : ℤ) - 1 = -(1 : ℤ) by ring, symWalkSurv_neg t (1 : ℤ)] at h0
    have hp : (0 : ℤ) + 1 = ((0 + 1 : ℕ) : ℤ) := by omega
    rw [hp] at h0
    simp only [Nat.cast_zero, zero_add, Nat.cast_one] at h0 ⊢
    linarith
  | succ s =>
    by_cases hs : s + 2 ≤ d
    · have hlt : Int.natAbs ((s + 1 : ℕ) : ℤ) < d := by
        rw [Int.natAbs_natCast]
        omega
      have hlap := discLap_symWalkSurv_nonpos hd hr0 hr1 t ((s + 1 : ℕ) : ℤ) hlt
      rw [discLap_def] at hlap
      have hp : ((s + 1 : ℕ) : ℤ) + 1 = ((s + 1 + 1 : ℕ) : ℤ) := by omega
      have hm : ((s + 1 : ℕ) : ℤ) - 1 = (s : ℤ) := by omega
      rw [hp, hm] at hlap
      have ih := symWalkSurv_antitone_nat hd hr0 hr1 t s
      linarith
    · have hzero : symWalkSurv d r t ((s + 1 + 1 : ℕ) : ℤ) = 0 :=
        symWalkSurv_eq_zero_of_ge t ((s + 1 + 1 : ℕ) : ℤ) (by omega)
      rw [hzero]
      exact symWalkSurv_nonneg hr0 hr1 t _

end SurvivalConcavity

/-! ### 2. Hyperbolic Cosine Barrier Estimate -/

section CoshBarrier

private lemma cosh_half_le_six_div_five : Real.cosh (1 / 2 : ℝ) ≤ 6 / 5 := by
  have hexp_pos : Real.exp (1 / 2 : ℝ) < 7 / 4 := by
    have hsq : Real.exp (1 / 2 : ℝ) ^ 2 < (7 / 4 : ℝ) ^ 2 := by
      rw [sq, ← Real.exp_add, show (1 / 2 : ℝ) + 1 / 2 = 1 by norm_num]
      exact lt_trans Real.exp_one_lt_d9 (by norm_num)
    nlinarith [Real.exp_pos (1 / 2 : ℝ)]
  have hexp_neg : Real.exp (-(1 / 2 : ℝ)) ≤ 5 / 8 := by
    have h := Real.exp_le_one_add_add_sq_div_two_of_nonpos (x := -(1 / 2 : ℝ)) (by norm_num)
    linarith
  rw [Real.cosh_eq]
  linarith

private lemma cosh_sub_one_le_poly {x : ℝ} (hx0 : 0 ≤ x) (hx1 : x ≤ 1 / 2) :
    Real.cosh x - 1 ≤ x ^ 2 / 2 + x ^ 4 / 20 := by
  let f3 : ℝ → ℝ := fun t ↦ 6 / 5 * t - Real.sinh t
  let f2 : ℝ → ℝ := fun t ↦ 1 + 3 / 5 * t ^ 2 - Real.cosh t
  let f1 : ℝ → ℝ := fun t ↦ t + t ^ 3 / 5 - Real.sinh t
  let f0 : ℝ → ℝ := fun t ↦ 1 + t ^ 2 / 2 + t ^ 4 / 20 - Real.cosh t
  have hf3_deriv : ∀ t : ℝ, HasDerivAt f3 (6 / 5 - Real.cosh t) t := fun t ↦ by
    change HasDerivAt (fun y ↦ 6 / 5 * y - Real.sinh y) (6 / 5 - Real.cosh t) t
    have h1 : HasDerivAt (fun y : ℝ ↦ 6 / 5 * y) (6 / 5) t := by
      simpa using (hasDerivAt_id t).const_mul (6 / 5 : ℝ)
    exact h1.fun_sub (Real.hasDerivAt_sinh t)
  have hf2_deriv : ∀ t : ℝ, HasDerivAt f2 (f3 t) t := fun t ↦ by
    have hpow : HasDerivAt (fun y : ℝ ↦ 3 / 5 * y ^ 2) (6 / 5 * t) t := by
      have h := ((hasDerivAt_pow 2 t).const_mul (3 / 5 : ℝ))
      exact h.congr_deriv (by norm_num; ring)
    have h1 := (hasDerivAt_const t (1 : ℝ)).fun_add hpow
    simpa [f2, f3] using h1.fun_sub (Real.hasDerivAt_cosh t)
  have hf1_deriv : ∀ t : ℝ, HasDerivAt f1 (f2 t) t := fun t ↦ by
    have hpow : HasDerivAt (fun y : ℝ ↦ y ^ 3 / 5) (3 / 5 * t ^ 2) t := by
      have h := (hasDerivAt_pow 3 t).div_const (5 : ℝ)
      exact h.congr_deriv (by norm_num; ring)
    have h1 := (hasDerivAt_id t).fun_add hpow
    simpa [f1, f2] using h1.fun_sub (Real.hasDerivAt_sinh t)
  have hf0_deriv : ∀ t : ℝ, HasDerivAt f0 (f1 t) t := fun t ↦ by
    have hpow2 : HasDerivAt (fun y : ℝ ↦ y ^ 2 / 2) t t := by
      have h := (hasDerivAt_pow 2 t).div_const (2 : ℝ)
      exact h.congr_deriv (by norm_num)
    have hpow4 : HasDerivAt (fun y : ℝ ↦ y ^ 4 / 20) (t ^ 3 / 5) t := by
      have h := (hasDerivAt_pow 4 t).div_const (20 : ℝ)
      exact h.congr_deriv (by norm_num; ring)
    have h1 := ((hasDerivAt_const t (1 : ℝ)).fun_add hpow2).fun_add hpow4
    simpa [f0, f1] using h1.fun_sub (Real.hasDerivAt_cosh t)
  have hf3_nn : ∀ t ∈ Set.Icc (0 : ℝ) (1 / 2), 0 ≤ f3 t := fun t ht ↦ by
    have hmono : MonotoneOn f3 (Set.Icc 0 (1 / 2)) := by
      refine monotoneOn_of_deriv_nonneg (convex_Icc 0 (1 / 2))
        (fun y _ ↦ (hf3_deriv y).continuousAt.continuousWithinAt)
        (fun y _ ↦ (hf3_deriv y).differentiableAt.differentiableWithinAt) ?_
      intro y hy
      rw [interior_Icc] at hy
      rw [(hf3_deriv y).deriv]
      have hy_abs : |y| ≤ |1 / 2| := by
        rw [abs_of_pos hy.1, abs_of_pos (by norm_num)]
        exact hy.2.le
      have hcosh : Real.cosh y ≤ Real.cosh (1 / 2) := Real.cosh_le_cosh.mpr hy_abs
      linarith [cosh_half_le_six_div_five]
    have h0 : f3 0 = 0 := by simp [f3]
    exact h0 ▸ hmono ⟨le_rfl, by norm_num⟩ ht ht.1
  have hf2_nn : ∀ t ∈ Set.Icc (0 : ℝ) (1 / 2), 0 ≤ f2 t := fun t ht ↦ by
    have hmono : MonotoneOn f2 (Set.Icc 0 (1 / 2)) := by
      refine monotoneOn_of_deriv_nonneg (convex_Icc 0 (1 / 2))
        (fun y _ ↦ (hf2_deriv y).continuousAt.continuousWithinAt)
        (fun y _ ↦ (hf2_deriv y).differentiableAt.differentiableWithinAt) ?_
      intro y hy
      rw [interior_Icc] at hy
      rw [(hf2_deriv y).deriv]
      exact hf3_nn y ⟨hy.1.le, hy.2.le⟩
    have h0 : f2 0 = 0 := by simp [f2]
    exact h0 ▸ hmono ⟨le_rfl, by norm_num⟩ ht ht.1
  have hf1_nn : ∀ t ∈ Set.Icc (0 : ℝ) (1 / 2), 0 ≤ f1 t := fun t ht ↦ by
    have hmono : MonotoneOn f1 (Set.Icc 0 (1 / 2)) := by
      refine monotoneOn_of_deriv_nonneg (convex_Icc 0 (1 / 2))
        (fun y _ ↦ (hf1_deriv y).continuousAt.continuousWithinAt)
        (fun y _ ↦ (hf1_deriv y).differentiableAt.differentiableWithinAt) ?_
      intro y hy
      rw [interior_Icc] at hy
      rw [(hf1_deriv y).deriv]
      exact hf2_nn y ⟨hy.1.le, hy.2.le⟩
    have h0 : f1 0 = 0 := by simp [f1]
    exact h0 ▸ hmono ⟨le_rfl, by norm_num⟩ ht ht.1
  have hf0_nn : 0 ≤ f0 x := by
    have hmono : MonotoneOn f0 (Set.Icc 0 (1 / 2)) := by
      refine monotoneOn_of_deriv_nonneg (convex_Icc 0 (1 / 2))
        (fun y _ ↦ (hf0_deriv y).continuousAt.continuousWithinAt)
        (fun y _ ↦ (hf0_deriv y).differentiableAt.differentiableWithinAt) ?_
      intro y hy
      rw [interior_Icc] at hy
      rw [(hf0_deriv y).deriv]
      exact hf1_nn y ⟨hy.1.le, hy.2.le⟩
    have h0 : f0 0 = 0 := by simp [f0]
    exact h0 ▸ hmono ⟨le_rfl, by norm_num⟩ ⟨hx0, hx1⟩ hx0
  dsimp only [f0] at hf0_nn
  linarith

private lemma cosh_rec_identity (θ r : ℝ) (z : ℤ) :
    r * Real.cosh (θ * ((z - 1 : ℤ) : ℝ)) + (1 - 2 * r) * Real.cosh (θ * (z : ℝ)) +
        r * Real.cosh (θ * ((z + 1 : ℤ) : ℝ)) =
      (1 + 2 * r * (Real.cosh θ - 1)) * Real.cosh (θ * (z : ℝ)) := by
  have h1 : Real.cosh (θ * ((z - 1 : ℤ) : ℝ)) + Real.cosh (θ * ((z + 1 : ℤ) : ℝ)) =
      2 * Real.cosh θ * Real.cosh (θ * (z : ℝ)) := by
    simp only [Int.cast_sub, Int.cast_add, Int.cast_one, mul_sub, mul_add, mul_one]
    rw [Real.cosh_eq, Real.cosh_eq, Real.cosh_eq, Real.cosh_eq]
    have e1 : Real.exp (θ * (z : ℝ) - θ) = Real.exp (θ * (z : ℝ)) * Real.exp (-θ) := by
      rw [sub_eq_add_neg, Real.exp_add]
    have e2 : Real.exp (-(θ * (z : ℝ) - θ)) = Real.exp (-(θ * (z : ℝ))) * Real.exp θ := by
      rw [show -(θ * (z : ℝ) - θ) = -(θ * (z : ℝ)) + θ by ring, Real.exp_add]
    have e3 : Real.exp (θ * (z : ℝ) + θ) = Real.exp (θ * (z : ℝ)) * Real.exp θ :=
      Real.exp_add _ _
    have e4 : Real.exp (-(θ * (z : ℝ) + θ)) = Real.exp (-(θ * (z : ℝ))) * Real.exp (-θ) := by
      rw [show -(θ * (z : ℝ) + θ) = -(θ * (z : ℝ)) + -θ by ring, Real.exp_add]
    rw [e1, e2, e3, e4]
    ring
  linear_combination r * h1

/-- **Global hyperbolic cosine barrier for `symWalkSurv`**: for `1 ≤ d`, `0 ≤ r`, `2 * r ≤ 1`,
`0 < θ`, and all `(t : ℕ) (z : ℤ)`,
`1 - ((1 + 2 * r * (cosh θ - 1)) ^ t * cosh (θ * z) - 1) / (cosh (θ * d) - 1) ≤`
`symWalkSurv d r t z`. -/
theorem symWalkSurv_ge_cosh_barrier {d : ℕ} (hd : 1 ≤ d) {r : ℝ} (hr0 : 0 ≤ r)
    (hr1 : 2 * r ≤ 1) {θ : ℝ} (hθ : 0 < θ) :
    ∀ (t : ℕ) (z : ℤ),
      1 - ((1 + 2 * r * (Real.cosh θ - 1)) ^ t * Real.cosh (θ * (z : ℝ)) - 1) /
          (Real.cosh (θ * (d : ℝ)) - 1) ≤
        symWalkSurv d r t z := by
  have hden : 0 < Real.cosh (θ * (d : ℝ)) - 1 := by
    refine sub_pos.mpr (Real.one_lt_cosh.mpr ?_)
    have hd_pos : (0 : ℝ) < (d : ℝ) := by exact_mod_cast hd
    exact mul_ne_zero hθ.ne' hd_pos.ne'
  have hc_ge : 1 ≤ 1 + 2 * r * (Real.cosh θ - 1) := by
    have := Real.one_le_cosh θ
    nlinarith
  intro t
  induction t with
  | zero =>
    intro z
    simp only [pow_zero, one_mul, symWalkSurv_zero_time]
    split_ifs with hz
    · have hge1 : 1 ≤ Real.cosh (θ * (z : ℝ)) := Real.one_le_cosh _
      have hdiv : 0 ≤ (Real.cosh (θ * (z : ℝ)) - 1) / (Real.cosh (θ * (d : ℝ)) - 1) :=
        div_nonneg (sub_nonneg.mpr hge1) hden.le
      linarith
    · have hdz : (d : ℝ) ≤ |(z : ℝ)| := by
        have h1 : (d : ℤ) ≤ (Int.natAbs z : ℤ) := by exact_mod_cast Nat.not_lt.mp hz
        rw [← Int.abs_eq_natAbs] at h1
        have h2 : (d : ℝ) ≤ ((|z| : ℤ) : ℝ) := by exact_mod_cast h1
        rwa [Int.cast_abs] at h2
      have habs : |θ * (d : ℝ)| ≤ |θ * (z : ℝ)| := by
        rw [abs_mul, abs_mul, abs_of_pos hθ, abs_of_nonneg (Nat.cast_nonneg d)]
        exact mul_le_mul_of_nonneg_left hdz hθ.le
      have hcosh : Real.cosh (θ * (d : ℝ)) ≤ Real.cosh (θ * (z : ℝ)) :=
        Real.cosh_le_cosh.mpr habs
      have hdiv : 1 ≤ (Real.cosh (θ * (z : ℝ)) - 1) / (Real.cosh (θ * (d : ℝ)) - 1) :=
        (one_le_div hden).mpr (by linarith)
      linarith
  | succ t ih =>
    intro z
    rw [symWalkSurv_succ_time]
    split_ifs with hz
    · have h12r : 0 ≤ 1 - 2 * r := sub_nonneg.mpr hr1
      have hstep := add_le_add (add_le_add
        (mul_le_mul_of_nonneg_left (ih (z - 1)) hr0)
        (mul_le_mul_of_nonneg_left (ih z) h12r))
        (mul_le_mul_of_nonneg_left (ih (z + 1)) hr0)
      have hlin :
          r * (1 - ((1 + 2 * r * (Real.cosh θ - 1)) ^ t * Real.cosh (θ * ((z - 1 : ℤ) : ℝ)) - 1) /
              (Real.cosh (θ * (d : ℝ)) - 1)) +
            (1 - 2 * r) * (1 - ((1 + 2 * r * (Real.cosh θ - 1)) ^ t * Real.cosh (θ * (z : ℝ)) - 1) /
              (Real.cosh (θ * (d : ℝ)) - 1)) +
            r * (1 - ((1 + 2 * r * (Real.cosh θ - 1)) ^ t * Real.cosh (θ * ((z + 1 : ℤ) : ℝ)) - 1) /
              (Real.cosh (θ * (d : ℝ)) - 1)) =
            1 - ((1 + 2 * r * (Real.cosh θ - 1)) ^ (t + 1) * Real.cosh (θ * (z : ℝ)) - 1) /
              (Real.cosh (θ * (d : ℝ)) - 1) := by
        have hcosh := cosh_rec_identity θ r z
        rw [pow_succ']
        field_simp [hden.ne']
        linear_combination -(1 + 2 * r * (Real.cosh θ - 1)) ^ t * hcosh
      exact hlin ▸ hstep
    · have hdz : (d : ℝ) ≤ |(z : ℝ)| := by
        have h1 : (d : ℤ) ≤ (Int.natAbs z : ℤ) := by exact_mod_cast Nat.not_lt.mp hz
        rw [← Int.abs_eq_natAbs] at h1
        have h2 : (d : ℝ) ≤ ((|z| : ℤ) : ℝ) := by exact_mod_cast h1
        rwa [Int.cast_abs] at h2
      have habs : |θ * (d : ℝ)| ≤ |θ * (z : ℝ)| := by
        rw [abs_mul, abs_mul, abs_of_pos hθ, abs_of_nonneg (Nat.cast_nonneg d)]
        exact mul_le_mul_of_nonneg_left hdz hθ.le
      have hcosh : Real.cosh (θ * (d : ℝ)) ≤ Real.cosh (θ * (z : ℝ)) :=
        Real.cosh_le_cosh.mpr habs
      have hpow : 1 ≤ (1 + 2 * r * (Real.cosh θ - 1)) ^ (t + 1) := one_le_pow₀ hc_ge
      have hprod : Real.cosh (θ * (d : ℝ)) ≤
          (1 + 2 * r * (Real.cosh θ - 1)) ^ (t + 1) * Real.cosh (θ * (z : ℝ)) := by
        calc
          Real.cosh (θ * (d : ℝ)) ≤ Real.cosh (θ * (z : ℝ)) := hcosh
          _ = 1 * Real.cosh (θ * (z : ℝ)) := (one_mul _).symm
          _ ≤ (1 + 2 * r * (Real.cosh θ - 1)) ^ (t + 1) * Real.cosh (θ * (z : ℝ)) :=
              mul_le_mul_of_nonneg_right hpow (Real.cosh_pos _).le
      have hdiv : 1 ≤ ((1 + 2 * r * (Real.cosh θ - 1)) ^ (t + 1) * Real.cosh (θ * (z : ℝ)) - 1) /
          (Real.cosh (θ * (d : ℝ)) - 1) :=
        (one_le_div hden).mpr (by linarith)
      linarith

/-- **Hyperbolic cosine survival lower bound at the origin**: whenever `4 * Real.log 10 ≤ (d : ℝ)`
(which for `d : ℕ` implies `10 ≤ d`), `0 ≤ r`, `2 * r ≤ 1`, and
`2 * r * m ≤ d ^ 2 / (2 * Real.log 10)`, one has `(4 / 5 : ℝ) ≤ symWalkSurv d r m 0`. -/
theorem symWalkSurv_lower_bound {d m : ℕ} (hd : 4 * Real.log 10 ≤ (d : ℝ)) {r : ℝ}
    (hr0 : 0 ≤ r) (hr1 : 2 * r ≤ 1)
    (hm : 2 * r * (m : ℝ) ≤ (d : ℝ) ^ 2 / (2 * Real.log 10)) :
    (4 / 5 : ℝ) ≤ symWalkSurv d r m 0 := by
  have hd10 : 10 ≤ d := ten_le_of_four_mul_log_ten_le hd
  have hd_pos : (0 : ℝ) < (d : ℝ) := by exact_mod_cast (by omega : 0 < d)
  have hd10_r : (10 : ℝ) ≤ (d : ℝ) := by exact_mod_cast hd10
  have hlog_pos : 0 < Real.log 10 := Real.log_pos (by norm_num)
  set θ : ℝ := 2 * Real.log 10 / (d : ℝ)
  have hθ_pos : 0 < θ := div_pos (by positivity) hd_pos
  have hθ_le : θ ≤ 1 / 2 := by
    dsimp only [θ]
    rw [div_le_iff₀ hd_pos]
    linarith
  have hbarr := symWalkSurv_ge_cosh_barrier (by omega : 1 ≤ d) hr0 hr1 hθ_pos m 0
  simp only [Int.cast_zero, mul_zero, Real.cosh_zero, mul_one] at hbarr
  have hch_poly : Real.cosh θ - 1 ≤ θ ^ 2 / 2 + θ ^ 4 / 20 :=
    cosh_sub_one_le_poly hθ_pos.le hθ_le
  have hch_nn : 0 ≤ Real.cosh θ - 1 := sub_nonneg.mpr (Real.one_le_cosh θ)
  have hpow_le : (1 + 2 * r * (Real.cosh θ - 1)) ^ m ≤
      Real.exp (2 * r * (m : ℝ) * (Real.cosh θ - 1)) := by
    have h1 := pow_le_pow_left₀ (by positivity)
      (Real.add_one_le_exp (2 * r * (Real.cosh θ - 1))) m
    rw [← Real.exp_nat_mul] at h1
    have harg_eq : (m : ℝ) * (2 * r * (Real.cosh θ - 1)) =
        2 * r * (m : ℝ) * (Real.cosh θ - 1) := by ring
    calc
      (1 + 2 * r * (Real.cosh θ - 1)) ^ m = (2 * r * (Real.cosh θ - 1) + 1) ^ m := by
        rw [add_comm 1 _]
      _ ≤ Real.exp ((m : ℝ) * (2 * r * (Real.cosh θ - 1))) := h1
      _ = Real.exp (2 * r * (m : ℝ) * (Real.cosh θ - 1)) := by rw [harg_eq]
  have hexp_bound : Real.exp (2 * r * (m : ℝ) * (Real.cosh θ - 1)) ≤ 107 / 10 := by
    set V : ℝ := (d : ℝ) ^ 2 / (2 * Real.log 10)
    have hV_nonneg : 0 ≤ V := by positivity
    have harg1 : 2 * r * (m : ℝ) * (Real.cosh θ - 1) ≤ V * (θ ^ 2 / 2 + θ ^ 4 / 20) :=
      mul_le_mul hm hch_poly hch_nn hV_nonneg
    have hV_sq : V * (θ ^ 2 / 2) = Real.log 10 := by
      dsimp only [V, θ]
      field_simp [hlog_pos.ne', hd_pos.ne']
    have hV_four : V * (θ ^ 4 / 20) = 8 * (Real.log 10) ^ 3 / (20 * (d : ℝ) ^ 2) := by
      dsimp only [V, θ]
      field_simp [hlog_pos.ne', hd_pos.ne']
      ring
    have hrem_le : V * (θ ^ 4 / 20) ≤ 1 / 18 := by
      rw [hV_four]
      have hlog3 : (Real.log 10) ^ 3 < (12 / 5 : ℝ) ^ 3 :=
        pow_lt_pow_left₀ log_ten_lt_twelve_div_five hlog_pos.le (by norm_num)
      have hd2 : (100 : ℝ) ≤ (d : ℝ) ^ 2 := by nlinarith
      calc
        8 * (Real.log 10) ^ 3 / (20 * (d : ℝ) ^ 2) ≤ 8 * (12 / 5 : ℝ) ^ 3 / (20 * 100) := by
          gcongr
        _ ≤ 1 / 18 := by norm_num
    have hexp_rem : Real.exp (1 / 18 : ℝ) ≤ 107 / 100 := by
      have h := Real.exp_le_one_add_add_sq_div_of_le (x := (1 / 18 : ℝ)) (c := (1 / 2 : ℝ))
        (by norm_num) (by norm_num) (by norm_num)
      linarith
    calc
      Real.exp (2 * r * (m : ℝ) * (Real.cosh θ - 1))
          ≤ Real.exp (Real.log 10 + 1 / 18) := by
            refine Real.exp_le_exp.mpr ?_
            linarith [harg1, hV_sq, hrem_le, show V * (θ ^ 2 / 2 + θ ^ 4 / 20) =
              V * (θ ^ 2 / 2) + V * (θ ^ 4 / 20) by ring]
      _ = 10 * Real.exp (1 / 18) := by
            rw [Real.exp_add, Real.exp_log (by norm_num)]
      _ ≤ 10 * (107 / 100) := mul_le_mul_of_nonneg_left hexp_rem (by norm_num)
      _ = 107 / 10 := by norm_num
  have hcosh_d : Real.cosh (θ * (d : ℝ)) - 1 = 9801 / 200 := by
    have hθd : θ * (d : ℝ) = 2 * Real.log 10 := by
      dsimp only [θ]
      field_simp [hd_pos.ne']
    rw [hθd, Real.cosh_eq, show (2 * Real.log 10 : ℝ) = Real.log ((10 : ℝ) ^ 2) by
      rw [Real.log_pow]; ring]
    rw [Real.exp_neg, Real.exp_log (by norm_num)]
    norm_num
  have hfinal : ((1 + 2 * r * (Real.cosh θ - 1)) ^ m - 1) / (Real.cosh (θ * (d : ℝ)) - 1) ≤
      1 / 5 := by
    have hnum : (1 + 2 * r * (Real.cosh θ - 1)) ^ m - 1 ≤ 107 / 10 - 1 :=
      sub_le_sub_right (hpow_le.trans hexp_bound) 1
    calc
      ((1 + 2 * r * (Real.cosh θ - 1)) ^ m - 1) / (Real.cosh (θ * (d : ℝ)) - 1)
          ≤ (107 / 10 - 1) / (9801 / 200) := by
            rw [hcosh_d]
            exact div_le_div_of_nonneg_right hnum (by norm_num)
      _ ≤ 1 / 5 := by norm_num
  linarith

end CoshBarrier

end PaperLib.ProbabilityTheory
