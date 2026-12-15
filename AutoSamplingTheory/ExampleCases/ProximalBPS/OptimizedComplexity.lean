import AutoSamplingTheory.ExampleCases.ProximalBPS.ImplementableSampler
import Mathlib.Analysis.Complex.ExponentialBounds
import Mathlib.Analysis.SpecialFunctions.Pow.Real

/-!
# The optimized gradient complexity of Proximal BPS (Corollary 4.4)

Theorem 4.3 holds for every step size `η ≤ 1/β` with `β η (√(d ℓ) + ℓ) ≤ c`. The level `ℓ` depends on `η`
only through a logarithm. So the step size (4.19), which is proportional to `1 / (β (√(d L) + L))`, satisfies
this condition, and the bound (4.12) becomes (4.20). For `Δ = O(1)` the expected number of gradient queries is at
most `√κ d^(1/4)`, up to a constant and logarithmic factors in `d`, `κ` and `1/ε`.

The file contains the arithmetic of (4.21)-(4.23). Everything about the algorithm comes from Theorem 4.3.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.OptimizedComplexity

open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal
noncomputable section

/-- Numerical bounds for three exponentials. -/
private theorem exp_bounds : Real.exp 1 ≤ 3 ∧ Real.exp 40 ≤ 10 ^ 20 ∧ (3 * 10 ^ 5 : ℝ) ≤ Real.exp 13 := by
  have h1 : Real.exp 1 < 2.72 := lt_trans Real.exp_one_lt_d9 (by norm_num)
  have h2 : 2.7 < Real.exp 1 := lt_trans (by norm_num) Real.exp_one_gt_d9
  refine ⟨by linarith, ?_, ?_⟩
  · rw [show (40 : ℝ) = ((40 : ℕ) : ℝ) * 1 by norm_num, Real.exp_nat_mul]
    exact (pow_le_pow_left₀ (Real.exp_pos 1).le h1.le 40).trans (by norm_num)
  · rw [show (13 : ℝ) = ((13 : ℕ) : ℝ) * 1 by norm_num, Real.exp_nat_mul]
    exact le_trans (by norm_num) (pow_le_pow_left₀ (by norm_num) h2.le 13)

/-- The logarithm in (4.19) is large. -/
private theorem level_bounds {X Δ : ℝ} (hX : 1 ≤ X) (hΔ : 1 ≤ Δ) :
    40 ≤ Real.log (10 ^ 20 * X) ∧ 41 ≤ Δ + Real.log (10 ^ 20 * X) := by
  have h : 40 ≤ Real.log (10 ^ 20 * X) := by
    rw [Real.le_log_iff_exp_le (by positivity)]
    calc Real.exp 40 ≤ 10 ^ 20 * 1 := by rw [mul_one]; exact exp_bounds.2.1
      _ ≤ _ := by gcongr
  exact ⟨h, by linarith⟩

/-- The sum `√(d L) + L`, against `L`, `d L` and the fourth root in (4.23). -/
private theorem scale_bounds {d L : ℝ} (hd : 1 ≤ d) (hL : 1 ≤ L) :
    L ≤ √(d * L) + L ∧ √(d * L) + L ≤ 2 * (d * L) ∧
      √(√(d * L) + L) ≤ 2 * ((d + L) ^ (1 / 4 : ℝ) * L ^ (1 / 4 : ℝ)) := by
  have hd0 : 0 < d := by linarith
  have hL0 : 0 < L := by linarith
  have hdL : 1 ≤ d * L := one_le_mul_of_one_le_of_one_le hd hL
  have h1 : √(d * L) ≤ d * L := Real.sqrt_le_iff.2 ⟨by linarith, by nlinarith⟩
  have h2 : L ≤ d * L := le_mul_of_one_le_left hL0.le hd
  refine ⟨le_add_of_nonneg_left (Real.sqrt_nonneg _), by linarith, ?_⟩
  have h3 : (√(d * L) + L) ^ 2 ≤ 2 * (L * (d + L)) := by
    have h := Real.sq_sqrt (by positivity : 0 ≤ d * L)
    nlinarith [sq_nonneg (√(d * L) - L)]
  have h4 : √(√(d * L) + L) ≤ (2 * (L * (d + L))) ^ (1 / 4 : ℝ) := by
    have e : √(√(d * L) + L) = ((√(d * L) + L) ^ 2) ^ (1 / 4 : ℝ) := by
      rw [Real.sqrt_eq_rpow, ← Real.rpow_natCast, ← Real.rpow_mul (by positivity)]
      norm_num
    rw [e]
    gcongr
  refine h4.trans ?_
  rw [Real.mul_rpow (by norm_num) (by positivity), Real.mul_rpow hL0.le (by positivity)]
  have h5 : (2 : ℝ) ^ (1 / 4 : ℝ) ≤ 2 := by
    calc (2 : ℝ) ^ (1 / 4 : ℝ) ≤ 2 ^ (1 : ℝ) :=
          Real.rpow_le_rpow_of_exponent_le (by norm_num) (by norm_num)
      _ = 2 := Real.rpow_one 2
  calc _ ≤ 2 * (L ^ (1 / 4 : ℝ) * (d + L) ^ (1 / 4 : ℝ)) := by gcongr
    _ = _ := by ring

/-- The estimates (4.21): `log (e / (α η)) ≤ 2 L` and `ℓ ≤ 3 · 10⁵ L`. Here `X = d κ / ε`,
`A = √(d L) + L`, and `α η = 10⁻¹² / (κ A)`. -/
private theorem logarithms {d κ ε Δ L A : ℝ} (hd : 1 ≤ d) (hκ : 1 ≤ κ) (hε : 0 < ε) (hε' : ε < 1 / 4)
    (hΔ : 1 ≤ Δ) (hL : L = Δ + Real.log (10 ^ 20 * (d * κ / ε))) (hL1 : 1 ≤ L) (hA : L ≤ A)
    (hA' : A ≤ 2 * (d * L)) :
    Real.log (Real.exp 1 * (κ * A * 10 ^ 12)) ≤ 2 * L ∧
      0 ≤ Real.log (10 ^ 5 * d * κ / ε * (κ * A * 10 ^ 12)) ∧
      Δ + Real.log (10 ^ 5 * d * κ / ε * (κ * A * 10 ^ 12)) ≤ 3 * L := by
  have hd0 : 0 < d := by linarith
  have hκ0 : 0 < κ := by linarith
  have hL0 : 0 < L := by linarith
  have hA0 : 0 < A := by linarith
  have hloglin : Real.log L ≤ L := (Real.log_le_sub_one_of_pos hL0).trans (by linarith)
  have hX : 0 < 10 ^ 20 * (d * κ / ε) := by positivity
  have hinv : 1 ≤ 1 / ε := (one_le_div₀ hε).2 (by linarith)
  refine ⟨?_, Real.log_nonneg ?_, ?_⟩
  · calc Real.log (Real.exp 1 * (κ * A * 10 ^ 12))
        ≤ Real.log (10 ^ 20 * (d * κ / ε) * L) := by
          refine Real.log_le_log (by positivity) ?_
          calc Real.exp 1 * (κ * A * 10 ^ 12) ≤ 3 * (κ * (2 * (d * L)) * 10 ^ 12) := by
                gcongr; exact exp_bounds.1
            _ = 6 * 10 ^ 12 * (d * κ * 1) * L := by ring
            _ ≤ 10 ^ 20 * (d * κ * (1 / ε)) * L := by gcongr; norm_num
            _ = _ := by ring
      _ = Real.log (10 ^ 20 * (d * κ / ε)) + Real.log L := Real.log_mul hX.ne' hL0.ne'
      _ ≤ 2 * L := by linarith
  · have h1 : 1 ≤ κ * A * 10 ^ 12 := by
      have : 1 ≤ κ * A := one_le_mul_of_one_le_of_one_le hκ (hL1.trans hA)
      linarith
    have h2 : 1 ≤ 10 ^ 5 * d * κ / ε := by
      have h3 : 1 ≤ d * κ := one_le_mul_of_one_le_of_one_le hd hκ
      rw [one_le_div₀ hε]
      calc ε ≤ 1 := by linarith
        _ ≤ 10 ^ 5 * (d * κ) := by linarith
        _ = _ := by ring
    exact one_le_mul_of_one_le_of_one_le h2 h1
  · have h1 : Real.log (10 ^ 5 * d * κ / ε * (κ * A * 10 ^ 12)) ≤
        Real.log ((10 ^ 20 * (d * κ / ε)) ^ 2 * L) := by
      refine Real.log_le_log (by positivity) ?_
      calc 10 ^ 5 * d * κ / ε * (κ * A * 10 ^ 12)
          ≤ 10 ^ 5 * d * κ / ε * (κ * (2 * (d * L)) * 10 ^ 12) := by gcongr
        _ = 2 * 10 ^ 17 * (d * κ) ^ 2 * (1 / ε * 1) * L := by field_simp
        _ ≤ 10 ^ 40 * (d * κ) ^ 2 * (1 / ε * (1 / ε)) * L := by gcongr; norm_num
        _ = _ := by field_simp
    rw [Real.log_mul (by positivity) hL0.ne', Real.log_pow] at h1
    push_cast at h1
    linarith

/-- The whole comparison for the tuned step size: (4.10), and the passage from (4.12) to (4.20). -/
private theorem tuned_parameters {α β d Δ ε : ℝ} (hα : 0 < α) (hαβ : α ≤ β) (hd : 1 ≤ d)
    (hΔ : 1 ≤ Δ) (hε : 0 < ε) (hε' : ε < 1 / 4) :
    let K : ℝ := 10 ^ 5
    let κ : ℝ := β / α
    let L : ℝ := Δ + Real.log (10 ^ 20 * d * κ / ε)
    let η : ℝ := 1 / 10 ^ 12 / (β * (√(d * L) + L))
    let ℓ : ℝ := K * (Δ + Real.log (K * d * κ / (ε * α * η)))
    let Q : ℕ := ⌈K * Real.log (κ * ℓ)⌉₊
    0 < η ∧ β * η ≤ 1 ∧ β * η * (√(d * ℓ) + ℓ) ≤ 1 / 10 ^ 6 ∧
    K / √(α * η) * √(Real.log (Real.exp 1 / (α * η))) * (Δ + Real.log (4 / ε)) *
        (Q + β * η * (√(d * ℓ) + ℓ)) ≤
      10 ^ 20 * √κ * (d + L) ^ (1 / 4 : ℝ) * L ^ (3 / 4 : ℝ) * (Δ + Real.log (4 / ε)) *
        Real.log (κ * L) ∧
    10 ^ 20 * √κ * (d + L) ^ (1 / 4 : ℝ) * L ^ (3 / 4 : ℝ) * (Δ + Real.log (4 / ε)) *
        Real.log (κ * L) ≤
      2 * 10 ^ 20 * (√κ * d ^ (1 / 4 : ℝ)) * (L * (Δ + Real.log (4 / ε)) * Real.log (κ * L)) := by
  intro K κ L η ℓ Q
  have hβ : 0 < β := hα.trans_le hαβ
  have hd0 : 0 < d := by linarith
  have hκ : 1 ≤ κ := (one_le_div₀ hα).2 hαβ
  have hκ0 : 0 < κ := by linarith
  have hX : 1 ≤ d * κ / ε := by
    rw [one_le_div₀ hε]
    exact le_trans (by linarith) (one_le_mul_of_one_le_of_one_le hd hκ)
  have hLdef : L = Δ + Real.log (10 ^ 20 * (d * κ / ε)) := by
    dsimp only [L]; congr 2; ring
  obtain ⟨-, hL41⟩ := level_bounds hX hΔ
  rw [← hLdef] at hL41
  have hL1 : 1 ≤ L := by linarith
  have hL0 : 0 < L := by linarith
  obtain ⟨hA, hA', hAroot⟩ := scale_bounds hd hL1
  let A : ℝ := √(d * L) + L
  have hA0 : 0 < A := by linarith [hA]
  -- The step size in terms of `A`.
  have hβη : β * η = 1 / 10 ^ 12 / A := by dsimp only [η, A]; field_simp
  have hη : 0 < η := by positivity
  have hαη : α * η = 1 / (κ * A * 10 ^ 12) := by
    have : α * η = β * η / κ := by dsimp only [κ]; field_simp
    rw [this, hβη]; field_simp
  have hαη0 : 0 < α * η := by positivity
  obtain ⟨hlog₁, hlog₂, hlog₃⟩ := logarithms hd hκ hε hε' hΔ hLdef hL1 hA hA'
  have e₁ : Real.exp 1 / (α * η) = Real.exp 1 * (κ * A * 10 ^ 12) := by
    rw [hαη, div_div_eq_mul_div, div_one]
  have e₂ : K * d * κ / (ε * α * η) = 10 ^ 5 * d * κ / ε * (κ * A * 10 ^ 12) := by
    rw [mul_assoc ε, hαη]; dsimp only [K]; field_simp
  have hℓ₁ : ℓ ≤ 3 * 10 ^ 5 * L := by
    dsimp only [ℓ]; rw [e₂]
    calc K * (Δ + Real.log (10 ^ 5 * d * κ / ε * (κ * A * 10 ^ 12))) ≤ 10 ^ 5 * (3 * L) := by
          dsimp only [K]; gcongr
      _ = _ := by ring
  have hℓ₀ : 10 ^ 5 ≤ ℓ := by
    dsimp only [ℓ]; rw [e₂]
    calc (10 ^ 5 : ℝ) = 10 ^ 5 * 1 := by ring
      _ ≤ K * (Δ + Real.log (10 ^ 5 * d * κ / ε * (κ * A * 10 ^ 12))) := by
          dsimp only [K]; gcongr; exact le_add_of_le_of_nonneg hΔ hlog₂
  -- (4.22)
  have hsum : √(d * ℓ) + ℓ ≤ 3 * 10 ^ 5 * A := by
    have h1 : √(d * ℓ) ≤ 3 * 10 ^ 5 * √(d * L) := by
      calc √(d * ℓ) ≤ √((3 * 10 ^ 5) ^ 2 * (d * L)) := by
            refine Real.sqrt_le_sqrt ?_
            calc d * ℓ ≤ d * (3 * 10 ^ 5 * L) := by gcongr
              _ = 3 * 10 ^ 5 * (d * L) := by ring
              _ ≤ (3 * 10 ^ 5) ^ 2 * (d * L) := by gcongr; norm_num
        _ = 3 * 10 ^ 5 * √(d * L) := by
            rw [Real.sqrt_mul (by positivity), Real.sqrt_sq (by positivity)]
    calc _ ≤ 3 * 10 ^ 5 * √(d * L) + 3 * 10 ^ 5 * L := add_le_add h1 hℓ₁
      _ = _ := by dsimp only [A]; ring
  have hsmall : β * η * (√(d * ℓ) + ℓ) ≤ 3 / 10 ^ 7 := by
    rw [hβη]
    calc 1 / 10 ^ 12 / A * (√(d * ℓ) + ℓ) ≤ 1 / 10 ^ 12 / A * (3 * 10 ^ 5 * A) := by gcongr
      _ = _ := by field_simp
  -- The three factors of (4.12).
  have hG : 0 < Δ + Real.log (4 / ε) := by
    have : 0 ≤ Real.log (4 / ε) := Real.log_nonneg (by rw [one_le_div₀ hε]; linarith)
    linarith
  have hlogκL : 3 ≤ Real.log (κ * L) := by
    rw [Real.le_log_iff_exp_le (by positivity)]
    have h3 : Real.exp 3 ≤ 41 := by
      rw [show (3 : ℝ) = ((3 : ℕ) : ℝ) * 1 by norm_num, Real.exp_nat_mul]
      exact (pow_le_pow_left₀ (Real.exp_pos 1).le exp_bounds.1 3).trans (by norm_num)
    calc Real.exp 3 ≤ 1 * 41 := by linarith
      _ ≤ κ * L := by gcongr
  have hroot : 1 / √(α * η) ≤ 10 ^ 6 * √κ * (2 * ((d + L) ^ (1 / 4 : ℝ) * L ^ (1 / 4 : ℝ))) := by
    have e : 1 / √(α * η) = 10 ^ 6 * √κ * √A := by
      rw [hαη, Real.sqrt_div zero_le_one, Real.sqrt_one, one_div_one_div,
        Real.sqrt_mul (by positivity), Real.sqrt_mul hκ0.le,
        show (10 : ℝ) ^ 12 = (10 ^ 6) ^ 2 by norm_num, Real.sqrt_sq (by norm_num)]
      ring
    rw [e]
    gcongr
  have hsqrtlog : √(Real.log (Real.exp 1 / (α * η))) ≤ 2 * L ^ (1 / 2 : ℝ) := by
    rw [e₁]
    calc √(Real.log (Real.exp 1 * (κ * A * 10 ^ 12))) ≤ √(2 ^ 2 * L) :=
          Real.sqrt_le_sqrt (hlog₁.trans (by linarith))
      _ = 2 * L ^ (1 / 2 : ℝ) := by
          rw [Real.sqrt_mul (by norm_num), Real.sqrt_sq (by norm_num), Real.sqrt_eq_rpow L]
  have hQ : (Q : ℝ) + β * η * (√(d * ℓ) + ℓ) ≤ 8 * 10 ^ 5 * Real.log (κ * L) := by
    have h1 : Real.log (κ * ℓ) ≤ 13 + Real.log (κ * L) := by
      calc Real.log (κ * ℓ) ≤ Real.log (3 * 10 ^ 5 * (κ * L)) := by
            refine Real.log_le_log (by positivity) ?_
            calc κ * ℓ ≤ κ * (3 * 10 ^ 5 * L) := by gcongr
              _ = _ := by ring
        _ = Real.log (3 * 10 ^ 5) + Real.log (κ * L) := Real.log_mul (by norm_num) (by positivity)
        _ ≤ _ := by
            gcongr
            exact (Real.log_le_iff_le_exp (by norm_num)).2 exp_bounds.2.2
    have h0 : 0 ≤ K * Real.log (κ * ℓ) := by
      refine mul_nonneg (by norm_num) (Real.log_nonneg ?_)
      exact one_le_mul_of_one_le_of_one_le hκ (by linarith)
    have h2 : (Q : ℝ) ≤ K * Real.log (κ * ℓ) + 1 := (Nat.ceil_lt_add_one h0).le
    have h3 : K * Real.log (κ * ℓ) ≤ 10 ^ 5 * (13 + Real.log (κ * L)) := by
      dsimp only [K]; gcongr
    linarith
  have hpow : L ^ (1 / 4 : ℝ) * L ^ (1 / 2 : ℝ) = L ^ (3 / 4 : ℝ) := by
    rw [← Real.rpow_add hL0]; norm_num
  have hbr : 0 ≤ (Q : ℝ) + β * η * (√(d * ℓ) + ℓ) := by positivity
  refine ⟨hη, ?_, hsmall.trans (by norm_num), ?_, ?_⟩
  · rw [hβη, div_le_one hA0]
    linarith [hA]
  · calc K / √(α * η) * √(Real.log (Real.exp 1 / (α * η))) * (Δ + Real.log (4 / ε)) *
          (Q + β * η * (√(d * ℓ) + ℓ))
        = 10 ^ 5 * (1 / √(α * η)) * √(Real.log (Real.exp 1 / (α * η))) * (Δ + Real.log (4 / ε)) *
          (Q + β * η * (√(d * ℓ) + ℓ)) := by dsimp only [K]; ring
      _ ≤ 10 ^ 5 * (10 ^ 6 * √κ * (2 * ((d + L) ^ (1 / 4 : ℝ) * L ^ (1 / 4 : ℝ)))) *
          (2 * L ^ (1 / 2 : ℝ)) * (Δ + Real.log (4 / ε)) * (8 * 10 ^ 5 * Real.log (κ * L)) := by
          gcongr
      _ = 32 * 10 ^ 16 * (√κ * (d + L) ^ (1 / 4 : ℝ) * (L ^ (1 / 4 : ℝ) * L ^ (1 / 2 : ℝ)) *
          (Δ + Real.log (4 / ε)) * Real.log (κ * L)) := by ring
      _ ≤ 10 ^ 20 * (√κ * (d + L) ^ (1 / 4 : ℝ) * (L ^ (1 / 4 : ℝ) * L ^ (1 / 2 : ℝ)) *
          (Δ + Real.log (4 / ε)) * Real.log (κ * L)) := by
          gcongr
          norm_num
      _ = _ := by rw [hpow]; ring
  · have h1 : (d + L) ^ (1 / 4 : ℝ) ≤ 2 * (d ^ (1 / 4 : ℝ) * L ^ (1 / 4 : ℝ)) := by
      have h2 : d + L ≤ 2 * (d * L) := by
        have h3 : d ≤ d * L := le_mul_of_one_le_right hd0.le hL1
        have h4 : L ≤ d * L := le_mul_of_one_le_left hL0.le hd
        linarith
      calc (d + L) ^ (1 / 4 : ℝ) ≤ (2 * (d * L)) ^ (1 / 4 : ℝ) := by gcongr
        _ = 2 ^ (1 / 4 : ℝ) * (d ^ (1 / 4 : ℝ) * L ^ (1 / 4 : ℝ)) := by
            rw [Real.mul_rpow (by norm_num) (by positivity), Real.mul_rpow hd0.le hL0.le]
        _ ≤ 2 ^ (1 : ℝ) * (d ^ (1 / 4 : ℝ) * L ^ (1 / 4 : ℝ)) := by
            gcongr <;> norm_num
        _ = _ := by rw [Real.rpow_one]
    have hone : L ^ (1 / 4 : ℝ) * L ^ (3 / 4 : ℝ) = L := by
      rw [← Real.rpow_add hL0]; norm_num
    calc _ ≤ 10 ^ 20 * √κ * (2 * (d ^ (1 / 4 : ℝ) * L ^ (1 / 4 : ℝ))) * L ^ (3 / 4 : ℝ) *
          (Δ + Real.log (4 / ε)) * Real.log (κ * L) := by gcongr
      _ = 2 * 10 ^ 20 * (√κ * d ^ (1 / 4 : ℝ)) * ((L ^ (1 / 4 : ℝ) * L ^ (3 / 4 : ℝ)) *
          (Δ + Real.log (4 / ε)) * Real.log (κ * L)) := by ring
      _ = _ := by rw [hone]

set_option maxHeartbeats 800000 in
set_option maxRecDepth 12000 in
open Classical in
/-- **Corollary 4.4 of arXiv:2609.06905v1**, with `c_opt = 10⁻¹²` and `K_opt = 10²⁰`. The numbers `L` and `η` are
(4.19). The program is the one of Theorem 4.3 with this step size and with `K = 10⁵`. `bound` is the right-hand
side of (4.20). The last conclusion bounds it by a constant times `√κ d^(1/4)` and three logarithmic factors. -/
theorem optimized_gradient_complexity
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] [Nontrivial E]
    {V : E → ℝ} {α β : ℝ≥0} {Δ ε : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hΔ : 1 ≤ Δ) (hε : 0 < ε) (hε' : ε < 1 / 4) (μ₀ : Measure E) [IsProbabilityMeasure μ₀] :
    -- Constants and the step size.
    let K_opt : ℝ := 10 ^ 20
    let c_opt : ℝ := 1 / 10 ^ 12
    let d : ℝ := finrank ℝ E
    let κ : ℝ := β / α
    let L : ℝ := Δ + Real.log (K_opt * d * κ / ε)
    let η : ℝ := c_opt / (β * (Real.sqrt (d * L) + L))
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let γ : Measure E := stdGaussian E
    let D₂ : Measure E → Measure E → EReal := fun ν ν' =>
      if ν ≪ ν' then ENNReal.log (∫⁻ x, ν.rnDeriv ν' x ^ 2 ∂ν') else ⊤
    -- Parameters of the program.
    let K : ℝ := 10 ^ 5
    let ℓ : ℝ := K * (Δ + Real.log (K * d * κ / (ε * α * η)))
    let cap : ℝ := K * β * η * (Real.sqrt (d * ℓ) + ℓ)
    let ρ : ℝ := 1 / 2 * Real.sqrt (α * η * Real.log (Real.exp 1 / (α * η)))
    let N : ℕ := ⌈5100 / Real.sqrt (α * η) * Real.sqrt (Real.log (Real.exp 1 / (α * η)))⌉₊
    let T : ℕ := ⌈K * (Δ + Real.log (4 / ε))⌉₊ * N
    let Qprox : ℕ := ⌈K * Real.log (κ * ℓ)⌉₊
    -- A gradient iteration with a residual test and a budget of `Qprox` evaluations.
    let centre : E → E → E := fun y r => y - η • gradient V r
    let residual : E → E → ℝ := fun y x => ‖centre y x - x‖
    let descent : E → E → E := fun y x =>
      x - (2 / ((α : ℝ) + β + 2 / η)) • (gradient V x + η⁻¹ • (x - y))
    let fails : E → E → Prop := fun y x =>
      ∀ n < Qprox, Real.sqrt (d * η) < residual y ((descent y)^[n] x)
    let stop : E → E → ℕ := fun y x => sInf {n | residual y ((descent y)^[n] x) ≤ Real.sqrt (d * η)}
    let prox : E → E → E := fun y x => (descent y)^[stop y x] x
    -- A rejection sampler. Each attempt has a random number of factors.
    let attempt : Measure (E × ℕ × (ℕ → ℝ × E) × ℝ) :=
      γ.prod ((poissonMeasure 2).prod
        ((Measure.infinitePi (fun _ : ℕ => (volume.restrict (Set.Ioc (0 : ℝ) 1)).prod γ)).prod
          (volume.restrict (Set.Icc (0 : ℝ) 1))))
    let arc : E → E → E → ℝ × E → E := fun y xh z w =>
      centre y xh + (Real.sqrt η * Real.sin (Real.pi / 2 * w.1)) • z +
        (Real.sqrt η * Real.cos (Real.pi / 2 * w.1)) • w.2
    let velocity : E → ℝ × E → E := fun z w => (Real.sqrt η * (Real.pi / 2)) •
      (Real.cos (Real.pi / 2 * w.1) • z - Real.sin (Real.pi / 2 * w.1) • w.2)
    let factor : E → E → E → ℝ × E → ℝ := fun y xh z w =>
      (1 + min 1 (max (-1) (inner ℝ (velocity z w)
        (gradient V xh - gradient V (arc y xh z w))))) / 2
    let accept : E → E → E × ℕ × (ℕ → ℝ × E) × ℝ → Prop := fun y xh a =>
      a.2.2.2 ≤ ∏ i ∈ Finset.range a.2.1, factor y xh a.1 (a.2.2.1 i)
    let first : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → ℕ := fun y xh ω =>
      sInf {n | accept y xh (ω n)}
    let draw : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → E := fun y xh ω =>
      centre y xh + Real.sqrt η • (ω (first y xh ω)).1
    let drawCost : E → E → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) → ℕ := fun y xh ω =>
      1 + ∑ n ∈ Finset.range (first y xh ω + 1), (ω n).2.1
    -- A motion with random reflections up to time `π`. Candidate times arrive at the rate `cap`.
    let Φ : E → E → ℝ → (E × E) → (E × E) := fun y r t z =>
      (centre y r + Real.cos t • (z.1 - centre y r) + (Real.sqrt η * Real.sin t) • z.2,
       (-Real.sin t / Real.sqrt η) • (z.1 - centre y r) + Real.cos t • z.2)
    let S : E → (E × E) → (E × E) := fun r z =>
      (z.1, z.2 - (2 * inner ℝ z.2 (gradient V z.1 - gradient V r) /
        ‖gradient V z.1 - gradient V r‖ ^ 2) • (gradient V z.1 - gradient V r))
    let rate : E → (E × E) → ℝ := fun r z =>
      Real.sqrt η * max 0 (inner ℝ z.2 (gradient V z.1 - gradient V r))
    let pass : E → E → ℝ × ℝ → ℝ × (E × E) × ℕ → ℝ × (E × E) × ℕ := fun y r a s =>
      if s.1 < Real.pi then
        let u := min a.1 (Real.pi - s.1)
        let z := Φ y r u s.2.1
        if s.1 + u < Real.pi then
          (s.1 + u, if a.2 ≤ min 1 (rate r z / cap) then S r z else z, s.2.2 + 1)
        else (s.1 + u, z, s.2.2)
      else s
    let loop : E → E → (E × E) → (ℕ → ℝ × ℝ) → ℕ → ℝ × (E × E) × ℕ := fun y r z₀ ω n =>
      Nat.rec (0, z₀, 0) (fun k s => pass y r (ω k) s) n
    let halfTurn : E → E → (E × E) → (ℕ → ℝ × ℝ) → (E × E) × ℕ := fun y r z₀ ω =>
      (loop y r z₀ ω (sInf {n | Real.pi ≤ (loop y r z₀ ω n).1})).2
    -- One transition, its number of gradient evaluations, and the law of its random input.
    let step : E × E × Bool → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ) →
        E × E × Bool := fun s w =>
      let y := (2 : ℝ) • s.1 - s.2.1
      if s.2.2 = false ∨ fails y s.1 then (s.1, s.2.1, false) else
        let xt := draw y (prox y s.1) w.1
        if w.2.1 ≤ ρ then (xt, y, true) else ((halfTurn y xt (s.1, w.2.2.1) w.2.2.2).1.1, y, true)
    let cost : E × E × Bool → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ) → ℕ := fun s w =>
      let y := (2 : ℝ) • s.1 - s.2.1
      if s.2.2 = false then 0 else if fails y s.1 then Qprox else
        let xt := draw y (prox y s.1) w.1
        stop y s.1 + 1 + drawCost y (prox y s.1) w.1 +
          if w.2.1 ≤ ρ then 0 else 1 + (halfTurn y xt (s.1, w.2.2.1) w.2.2.2).2
    let R : Measure (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) := Measure.infinitePi (fun _ : ℕ => attempt)
    let Q : Measure (ℕ → ℝ × ℝ) :=
      Measure.infinitePi fun _ : ℕ => (expMeasure cap).prod (volume.restrict (Set.Icc 0 1))
    let noise : Measure ((ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) :=
      R.prod ((volume.restrict (Set.Icc (0 : ℝ) 1)).prod (γ.prod Q))
    -- The whole run, its output and its total number of gradient evaluations.
    let P := (μ₀.prod γ).prod (Measure.infinitePi (fun _ : ℕ => noise))
    let state : (E × E) × (ℕ → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) → ℕ →
        E × E × Bool := fun ω k =>
      Nat.rec (ω.1.1, ω.1.1 + Real.sqrt η • ω.1.2, true) (fun i s => step s (ω.2 i)) k
    let output : (E × E) × (ℕ → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) → E :=
      fun ω => (state ω T).1
    let queries : (E × E) × (ℕ → (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) × ℝ × E × (ℕ → ℝ × ℝ)) → ℕ :=
      fun ω => ∑ k ∈ Finset.range T, cost (state ω k) (ω.2 k)
    let bound : ℝ := K_opt * Real.sqrt κ * (d + L) ^ (1 / 4 : ℝ) * L ^ (3 / 4 : ℝ) *
      (Δ + Real.log (4 / ε)) * Real.log (κ * L)
    D₂ μ₀ μ ≤ (Δ : EReal) →
    (0 < η ∧ β * η ≤ 1) ∧
    IsProbabilityMeasure μ ∧ IsProbabilityMeasure P ∧ Measurable output ∧ Measurable queries ∧
    (∀ y xh : E, ∀ᵐ ω ∂R, ∃ n : ℕ, accept y xh (ω n)) ∧
    (∀ y r : E, ∀ z₀ : E × E, ∀ᵐ ω ∂Q, ∃ n : ℕ, (loop y r z₀ ω n).1 = Real.pi) ∧
    (∀ A : Set E, MeasurableSet A → |P.real (output ⁻¹' A) - μ.real A| ≤ ε) ∧
    ∫⁻ ω, (queries ω : ℝ≥0∞) ∂P ≤ ENNReal.ofReal bound ∧
    bound ≤ 2 * K_opt * (Real.sqrt κ * d ^ (1 / 4 : ℝ)) *
      (L * (Δ + Real.log (4 / ε)) * Real.log (κ * L)) := by
  intro K_opt c_opt d κ L η μ γ D₂ K ℓ cap ρ N T Qprox centre residual descent fails
    stop prox attempt arc velocity factor accept first draw drawCost Φ S rate pass
    loop halfTurn step cost R Q noise P state output queries bound hwarm
  have hαβ' : (α : ℝ) ≤ β := by exact_mod_cast hαβ
  have hd1 : (1 : ℝ) ≤ d := by
    have h : 1 ≤ finrank ℝ E := finrank_pos
    change (1 : ℝ) ≤ (finrank ℝ E : ℝ)
    exact_mod_cast h
  obtain ⟨hη, hβη, hsmall, hbound, hsimple⟩ :
      0 < η ∧ β * η ≤ 1 ∧ β * η * (Real.sqrt (d * ℓ) + ℓ) ≤ 1 / 10 ^ 6 ∧
      K / Real.sqrt (α * η) * Real.sqrt (Real.log (Real.exp 1 / (α * η))) * (Δ + Real.log (4 / ε)) *
        (Qprox + β * η * (Real.sqrt (d * ℓ) + ℓ)) ≤ bound ∧
      bound ≤ 2 * K_opt * (Real.sqrt κ * d ^ (1 / 4 : ℝ)) *
        (L * (Δ + Real.log (4 / ε)) * Real.log (κ * L)) :=
    tuned_parameters hα hαβ' hd1 hΔ hε hε'
  clear_value bound η
  -- Theorem 4.3 for this step size, written with the same local definitions.
  have h := ImplementableSampler.implementable_proximal_bps (η := η) hα hαβ hV hH hη hβη hΔ hε hε' μ₀
  extract_lets at h
  obtain ⟨h1, h2, h3, h4, h5, h6, h7, h8⟩ := h hwarm hsmall
  exact ⟨⟨hη, hβη⟩, h1, h2, h3, h4, h5, h6, h7, h8.trans (ENNReal.ofReal_le_ofReal hbound), hsimple⟩

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.OptimizedComplexity
