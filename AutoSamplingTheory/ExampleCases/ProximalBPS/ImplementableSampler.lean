import AutoSamplingTheory.ExampleCases.ProximalBPS.CappedHalfTurn
import AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence
import AutoSamplingTheory.ExampleCases.ProximalBPS.FirstOrderProx
import AutoSamplingTheory.ExampleCases.ProximalBPS.GaussianReflection
import AutoSamplingTheory.ExampleCases.ProximalBPS.RestrictedGaussianOracle
import AutoSamplingTheory.TechnicalLemmas.Analysis.HessianStrongConvexity
import AutoSamplingTheory.TechnicalLemmas.Analysis.StrongConvexMinimizer
import AutoSamplingTheory.TechnicalLemmas.Probability.OrderTwoDataProcessing
import AutoSamplingTheory.TechnicalLemmas.Probability.RandomizedProgram
import AutoSamplingTheory.TechnicalLemmas.Probability.StrongLogConcaveNormTail
import Mathlib.Analysis.Real.Pi.Bounds
import Mathlib.MeasureTheory.Integral.Layercake

/-!
# The implementable Proximal BPS and its gradient complexity (Theorem 4.3)

The algorithm of Section 4.3 of arXiv:2609.06905v1 uses only gradients of `V`. One transition reflects the
auxiliary point, solves the proximal problem by gradient descent with a fixed budget, draws an approximate
sample of the conditional law, and either moves to it or simulates the half-turn process with a capped
event rate. Started from a law `μ₀` with `D₂(μ₀ ‖ μ) ≤ Δ`, the output is within `ε` of `μ` in total
variation, and the expected number of gradient queries satisfies (4.12).

Every random input of one transition is an independent copy of one law, which is fixed in advance. So the run is
a measurable function of the start and of an i.i.d. sequence. The proof compares it with the ideal chain of
Theorem 3.5:

* `parameters` checks all inequalities between the parameters (4.8)-(4.14) for `K = 10⁵` and `c = 10⁻⁶`;
* `residual_tail` is (4.16): the proximal solver rarely exceeds its budget;
* `ideal_chain` writes Theorem 3.5 and Proposition 4.2 for one and the same ideal process;
* `one_step_error` adds the three errors of one transition, and `program_run` sums them over the run.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ImplementableSampler

open MeasureTheory ProbabilityTheory Module
open scoped ENNReal NNReal
open private ideal_volume_law from
  AutoSamplingTheory.ExampleCases.SmoothedPicardHMC.IdealRGOIdentification
open private uniform_split uniform_prob from
  AutoSamplingTheory.TechnicalLemmas.Probability.PoissonThinning
open private memLp_density chi_square_eq event_bound from
  AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence
open private change_start from AutoSamplingTheory.ExampleCases.ProximalBPS.CappedHalfTurn
noncomputable section

/-! ### The parameters -/

/-- (4.13): the number of steps `T = j N`, with `x = α η` and `S = Δ + log (4 / ε)`. -/
private theorem steps_bound {x S : ℝ} (hx : 0 < x) (hx1 : x ≤ 1) (hS : 3 ≤ S) :
    let G : ℝ := 1 / √x * √(Real.log (Real.exp 1 / x))
    let N : ℕ := ⌈5100 / √x * √(Real.log (Real.exp 1 / x))⌉₊
    let j : ℕ := ⌈10 ^ 5 * S⌉₊
    1 ≤ G ∧ 1 / √x ≤ G ∧ G ≤ 1 / x ∧ 10 ^ 5 * S * (5100 * G) ≤ ((j * N : ℕ) : ℝ) ∧
      ((j * N : ℕ) : ℝ) ≤ 5102 * (10 ^ 5 * S * G) := by
  intro G N j
  have hs : 0 < √x := Real.sqrt_pos.2 hx
  have hL : Real.log (Real.exp 1 / x) = 1 + Real.log (1 / x) := by
    rw [Real.log_div (Real.exp_pos 1).ne' hx.ne', Real.log_exp, one_div, Real.log_inv]; ring
  have hlog : 0 ≤ Real.log (1 / x) := Real.log_nonneg (by rw [le_div_iff₀ hx]; linarith)
  have hlog' : Real.log (1 / x) ≤ 1 / x - 1 := Real.log_le_sub_one_of_pos (by positivity)
  have h1 : 1 ≤ √(Real.log (Real.exp 1 / x)) := by
    rw [hL]; exact Real.one_le_sqrt.2 (by linarith)
  have h2 : √(Real.log (Real.exp 1 / x)) ≤ 1 / √x := by
    rw [hL, ← Real.sqrt_one, ← Real.sqrt_div zero_le_one]
    exact Real.sqrt_le_sqrt (by rw [Real.sqrt_one]; linarith)
  have h3 : 1 ≤ 1 / √x := by
    rw [le_div_iff₀ hs, one_mul]
    exact Real.sqrt_le_one.2 hx1
  have hG1 : 1 / √x ≤ G := le_mul_of_one_le_right (by positivity) h1
  have hG2 : G ≤ 1 / x := by
    calc G ≤ 1 / √x * (1 / √x) := mul_le_mul_of_nonneg_left h2 (by positivity)
      _ = 1 / x := by rw [div_mul_div_comm, one_mul, Real.mul_self_sqrt hx.le]
  have hG0 : 1 ≤ G := h3.trans hG1
  have hN : 5100 / √x * √(Real.log (Real.exp 1 / x)) = 5100 * G := by dsimp only [G]; ring
  have hN1 : 5100 * G ≤ N := by rw [← hN]; exact Nat.le_ceil _
  have hN2 : (N : ℝ) ≤ 5101 * G := by
    have h : (N : ℝ) ≤ 5100 / √x * √(Real.log (Real.exp 1 / x)) + 1 :=
      (Nat.ceil_lt_add_one (by positivity)).le
    linarith
  have hj1 : 10 ^ 5 * S ≤ j := Nat.le_ceil _
  have hj2 : (j : ℝ) ≤ (10 ^ 5 + 1) * S := by
    have h : (j : ℝ) ≤ 10 ^ 5 * S + 1 := (Nat.ceil_lt_add_one (by positivity)).le
    linarith
  refine ⟨hG0, hG1, hG2, ?_, ?_⟩
  · push_cast
    exact mul_le_mul hj1 hN1 (by positivity) (by positivity)
  · push_cast
    calc (j : ℝ) * N ≤ ((10 ^ 5 + 1) * S) * (5101 * G) :=
          mul_le_mul hj2 hN2 (by positivity) (by positivity)
      _ ≤ _ := by nlinarith [mul_pos (show 0 < S by linarith) (show 0 < G by linarith)]

/-- (4.14): the logarithm of `1 / a` with `a = ε / (6 T)`, for any `T` with the upper bound of
`steps_bound`. Here `B = Δ + log (K d κ / (ε x))`. -/
private theorem log_accuracy {x Δ ε d κ T G : ℝ} (hx : 0 < x) (hx1 : x ≤ 1) (hΔ : 1 ≤ Δ) (hε : 0 < ε)
    (hε' : ε < 1 / 4) (hd : 1 ≤ d) (hκ : 1 ≤ κ) (hG0 : 1 ≤ G) (hG : G ≤ 1 / x) (hT : 1 ≤ T)
    (hT' : T ≤ 5102 * (10 ^ 5 * (Δ + Real.log (4 / ε)) * G)) :
    let B : ℝ := Δ + Real.log (10 ^ 5 * d * κ / (ε * x))
    13 ≤ B ∧ Δ ≤ B ∧ 0 ≤ Real.log (1 / (ε / (6 * T))) ∧ Real.log (1 / (ε / (6 * T))) ≤ 2 * B := by
  intro B
  have he1 : (2.7 : ℝ) < Real.exp 1 := lt_trans (by norm_num) Real.exp_one_gt_d9
  have he2 : Real.exp 1 < 2.72 := lt_trans Real.exp_one_lt_d9 (by norm_num)
  have hdκ : 1 ≤ d * κ := one_le_mul_of_one_le_of_one_le hd hκ
  have hεx : 0 < ε * x := by positivity
  have hεx' : ε * x ≤ 1 / 4 := by nlinarith
  have hW0 : 0 < 10 ^ 5 * d * κ / (ε * x) := by positivity
  have hlarge : 4 * 10 ^ 5 ≤ 10 ^ 5 * d * κ / (ε * x) := by
    rw [le_div_iff₀ hεx]; nlinarith
  have hlog12 : 12 ≤ Real.log (10 ^ 5 * d * κ / (ε * x)) := by
    rw [Real.le_log_iff_exp_le hW0]
    refine le_trans ?_ hlarge
    calc Real.exp 12 = Real.exp 1 ^ 12 := by rw [← Real.exp_nat_mul]; norm_num
      _ ≤ 2.72 ^ 12 := pow_le_pow_left₀ (Real.exp_pos 1).le he2.le 12
      _ ≤ 4 * 10 ^ 5 := by norm_num
  have hB : 13 ≤ B := by dsimp only [B]; linarith
  have hT0 : 0 < T := by linarith
  have e : 1 / (ε / (6 * T)) = 6 * T / ε := one_div_div _ _
  have hone : 1 ≤ 6 * T / ε := by rw [le_div_iff₀ hε]; linarith
  refine ⟨hB, by dsimp only [B]; linarith, by rw [e]; exact Real.log_nonneg hone, ?_⟩
  rw [e, Real.log_le_iff_le_exp (by positivity)]
  have hexpB : Real.exp B = Real.exp Δ * (10 ^ 5 * d * κ / (ε * x)) := by
    dsimp only [B]; rw [Real.exp_add, Real.exp_log hW0]
  have hS : Δ + Real.log (4 / ε) ≤ Real.exp Δ * (4 / ε) := by
    have h := Real.add_one_le_exp (Δ + Real.log (4 / ε))
    rw [Real.exp_add, Real.exp_log (by positivity)] at h
    linarith
  have hS0 : 0 < Δ + Real.log (4 / ε) := by
    have : 0 ≤ Real.log (4 / ε) := Real.log_nonneg (by rw [le_div_iff₀ hε]; linarith)
    linarith
  have hΔe : 2.7 ≤ Real.exp Δ := he1.le.trans (Real.exp_le_exp.2 hΔ)
  have hlow : Real.exp Δ * (10 ^ 5 / (ε * x)) ≤ Real.exp B := by
    rw [hexpB]
    gcongr
    nlinarith
  calc 6 * T / ε ≤ 6 * (5102 * (10 ^ 5 * (Real.exp Δ * (4 / ε)) * (1 / x))) / ε := by
        gcongr
        exact hT'.trans (by gcongr)
    _ = 122448 * (Real.exp Δ * 10 ^ 5 / (ε ^ 2 * x)) := by field_simp; ring
    _ ≤ (2.7 * 10 ^ 5) * (Real.exp Δ * 10 ^ 5 / (ε ^ 2 * x)) := by gcongr; norm_num
    _ ≤ (Real.exp Δ * 10 ^ 5 / x) * (Real.exp Δ * 10 ^ 5 / (ε ^ 2 * x)) := by
        gcongr
        rw [le_div_iff₀ hx]
        nlinarith [Real.exp_pos Δ]
    _ = (Real.exp Δ * (10 ^ 5 / (ε * x))) ^ 2 := by field_simp
    _ ≤ Real.exp B ^ 2 := pow_le_pow_left₀ (by positivity) hlow 2
    _ = Real.exp (2 * B) := by rw [← Real.exp_nat_mul]; norm_num

/-- The budget of the proximal solver: for `u ≤ ℓ / 10 ^ 4`, the bound (4.4) at the residual of (4.16) is
at most `2 + log (κ ℓ)`. -/
private theorem solver_budget {κ ℓ u d : ℝ} (hκ : 1 ≤ κ) (hℓ : 10 ^ 6 ≤ ℓ) (hd : 1 ≤ d) (hu : 0 ≤ u)
    (hu' : u ≤ ℓ / 10 ^ 4) :
    2 * (1 + Real.log (1 + 2 * √κ * (1 + √(2 * u / d)))) ≤ 2 + Real.log (κ * ℓ) ∧
      10 ≤ Real.log (κ * ℓ) := by
  have he2 : Real.exp 1 < 2.72 := lt_trans Real.exp_one_lt_d9 (by norm_num)
  have hℓ0 : 0 < ℓ := by linarith
  have hκ0 : 0 < κ := by linarith
  have hκs : 1 ≤ √κ := Real.one_le_sqrt.2 hκ
  have hℓs : 10 ^ 3 ≤ √ℓ := Real.le_sqrt_of_sq_le (by linarith)
  have h1 : √(2 * u / d) ≤ √ℓ / 70 := by
    rw [show √ℓ / 70 = √(ℓ / 70 ^ 2) by rw [Real.sqrt_div hℓ0.le, Real.sqrt_sq (by norm_num)]]
    refine Real.sqrt_le_sqrt ?_
    calc 2 * u / d ≤ 2 * u := div_le_self (by linarith) hd
      _ ≤ _ := by linarith
  have h2 : 1 + 2 * √κ * (1 + √(2 * u / d)) ≤ √κ * √ℓ := by
    have h3 : 2 * √κ * (1 + √(2 * u / d)) ≤ 2 * √κ * (1 + √ℓ / 70) := by gcongr
    nlinarith
  have h0 : 0 < 1 + 2 * √κ * (1 + √(2 * u / d)) := by positivity
  have h4 := Real.log_le_log h0 h2
  rw [← Real.sqrt_mul hκ0.le, Real.log_sqrt (by positivity)] at h4
  refine ⟨by linarith, ?_⟩
  rw [Real.le_log_iff_exp_le (by positivity)]
  calc Real.exp 10 = Real.exp 1 ^ 10 := by rw [← Real.exp_nat_mul]; norm_num
    _ ≤ 2.72 ^ 10 := pow_le_pow_left₀ (Real.exp_pos 1).le he2.le 10
    _ ≤ 1 * 10 ^ 6 := by norm_num
    _ ≤ κ * ℓ := by gcongr

/-- The arithmetic of (4.18): the cost of `T` steps against the bound (4.12). -/
private theorem cost_arithmetic {ε T Q Λ W G b s p : ℝ} (hε : 0 < ε) (hε' : ε < 1 / 4) (hT0 : 1 ≤ T)
    (hQT : Q ≤ T) (hΛ : 10 ≤ Λ) (hs : s ≤ 2 + Λ) (hp : p ≤ 0.315) (hQ1 : 10 ^ 5 * Λ ≤ Q) (hb : 0 ≤ b)
    (hW : 0 < W) (hG : 0 < G) (hT : T ≤ 5102 * (10 ^ 5 * W * G)) :
    T * (s + (1 + 2 * Real.exp 2) + (1 + p) + Q * ((ε / (6 * T)) ^ 2 * (1 + 3 * T))) ≤
      10 ^ 5 * W * G * (Q + b) := by
  have hT1 : 0 < T := by linarith
  have hQ0 : 0 ≤ Q := by linarith
  have hextra : Q * ((ε / (6 * T)) ^ 2 * (1 + 3 * T)) ≤ 1 := by
    have h1 : (ε / (6 * T)) ^ 2 * (1 + 3 * T) ≤ 1 / T := by
      have h2 : (ε / (6 * T)) ^ 2 * (1 + 3 * T) ≤ (ε / (6 * T)) ^ 2 * (4 * T) := by gcongr; linarith
      have h3 : (ε / (6 * T)) ^ 2 * (4 * T) = ε ^ 2 / 9 * (1 / T) := by field_simp; ring
      rw [h3] at h2
      refine h2.trans ?_
      have : ε ^ 2 / 9 ≤ 1 := by nlinarith
      exact mul_le_of_le_one_left (by positivity) this
    calc Q * ((ε / (6 * T)) ^ 2 * (1 + 3 * T)) ≤ T * (1 / T) := by gcongr
      _ = 1 := by field_simp
  have he2 : Real.exp 1 < 2.72 := lt_trans Real.exp_one_lt_d9 (by norm_num)
  have hexp2 : Real.exp 2 ≤ 7.4 := by
    have : Real.exp 2 = Real.exp 1 ^ 2 := by rw [← Real.exp_nat_mul]; norm_num
    rw [this]
    exact (pow_le_pow_left₀ (Real.exp_pos 1).le he2.le 2).trans (by norm_num)
  have hpos : 0 < 10 ^ 5 * W * G := by positivity
  calc _ ≤ T * (4 * Λ) := by gcongr; linarith
    _ ≤ 5102 * (10 ^ 5 * W * G) * (4 * Λ) := by gcongr
    _ = 10 ^ 5 * W * G * (20408 * Λ) := by ring
    _ ≤ 10 ^ 5 * W * G * (Q + b) := by gcongr; linarith

set_option maxHeartbeats 800000 in
/-- All inequalities between the parameters (3.12), (3.13), (4.8) and (4.9) that the proof of Theorem
4.3 uses, for `K = 10 ^ 5` and `c = 10 ^ (-6)`. The proof allows an error of `a ^ 2` in each part of a
step, where the paper allows `a`. Then failures of the solver add at most one query per step on average, and
(4.12) holds with the same constant `K` as in (4.8) and (4.9). -/
private theorem parameters {α β η d Δ ε : ℝ} (hα : 0 < α) (hαβ : α ≤ β) (hη : 0 < η) (hβη : β * η ≤ 1)
    (hd : 1 ≤ d) (hΔ : 1 ≤ Δ) (hε : 0 < ε) (hε' : ε < 1 / 4) :
    let K : ℝ := 10 ^ 5
    let κ : ℝ := β / α
    let ℓ : ℝ := K * (Δ + Real.log (K * d * κ / (ε * α * η)))
    let N : ℕ := ⌈5100 / √(α * η) * √(Real.log (Real.exp 1 / (α * η)))⌉₊
    let j : ℕ := ⌈K * (Δ + Real.log (4 / ε))⌉₊
    let T : ℕ := j * N
    let Q : ℕ := ⌈K * Real.log (κ * ℓ)⌉₊
    let a : ℝ := ε / (6 * T)
    let u : ℝ := Δ + 4 * Real.log (1 / a) + Real.log 2
    let r : ℝ := 2 * √κ * (1 + √(2 * u / d))
    β * η * (√(d * ℓ) + ℓ) ≤ 1 / 10 ^ 6 →
    (β * η ≤ 1 / 64 ∧ β * η * √d ≤ 1 / 7) ∧ (0 < a ∧ a ^ 2 < 1 / 2) ∧ 0 ≤ u ∧ 1 ≤ ℓ ∧
    256 * β * (√(d * Real.log (1 / a ^ 2)) + Real.log (1 / a ^ 2)) ≤ η⁻¹ ∧
    4 * β * η * (√(d * (4 * (Δ + Real.log (1 / a ^ 2)))) + 4 * (Δ + Real.log (1 / a ^ 2))) ≤
      K * β * η * (√(d * ℓ) + ℓ) ∧
    2 * (1 + Real.log (1 + r)) ≤ Q ∧
    T * (3 * a ^ 2) + 1 / 2 * Real.exp (Δ / 2) * Real.exp (-(j : ℝ) / 2) ≤ ε ∧
    T * (2 * (1 + Real.log (1 + r)) + (1 + 2 * Real.exp 2) +
        (1 + Real.pi * (K * β * η * (√(d * ℓ) + ℓ))) + Q * (a ^ 2 * (1 + 3 * T))) ≤
      K / √(α * η) * √(Real.log (Real.exp 1 / (α * η))) * (Δ + Real.log (4 / ε)) *
        (Q + β * η * (√(d * ℓ) + ℓ)) := by
  intro K κ ℓ N j T Q a u r hsmall
  have he2 : Real.exp 1 < 2.72 := lt_trans Real.exp_one_lt_d9 (by norm_num)
  have hβ : 0 < β := hα.trans_le hαβ
  have hκ : 1 ≤ κ := (one_le_div₀ hα).2 hαβ
  have hx : 0 < α * η := by positivity
  have hx1 : α * η ≤ 1 := (mul_le_mul_of_nonneg_right hαβ hη.le).trans hβη
  have hlogε : 2 ≤ Real.log (4 / ε) := by
    rw [Real.le_log_iff_exp_le (by positivity), le_div_iff₀ hε]
    have : Real.exp 2 = Real.exp 1 ^ 2 := by rw [← Real.exp_nat_mul]; norm_num
    have h2 : Real.exp 2 ≤ 7.4 := by
      rw [this]
      exact (pow_le_pow_left₀ (Real.exp_pos 1).le he2.le 2).trans (by norm_num)
    calc Real.exp 2 * ε ≤ 7.4 * (1 / 4) := by gcongr
      _ ≤ 4 := by norm_num
  have hS : 3 ≤ Δ + Real.log (4 / ε) := by linarith
  obtain ⟨hG0, hG1, hG2, hT1, hT2⟩ := steps_bound hx hx1 hS
  set G : ℝ := 1 / √(α * η) * √(Real.log (Real.exp 1 / (α * η))) with hG
  set W : ℝ := Δ + Real.log (4 / ε) with hW
  change 10 ^ 5 * W * (5100 * G) ≤ (T : ℝ) at hT1
  change (T : ℝ) ≤ 5102 * (10 ^ 5 * W * G) at hT2
  have hT0 : 1 ≤ (T : ℝ) := by
    refine le_trans ?_ hT1
    calc (1 : ℝ) ≤ 10 ^ 5 * 3 * (5100 * 1) := by norm_num
      _ ≤ 10 ^ 5 * W * (5100 * G) := by gcongr
  obtain ⟨hB, hΔB, hA0, hA⟩ := log_accuracy hx hx1 hΔ hε hε' hd hκ hG0 hG2 hT0 hT2
  set B : ℝ := Δ + Real.log (10 ^ 5 * d * κ / (ε * (α * η))) with hBdef
  have hℓB : ℓ = 10 ^ 5 * B := by dsimp only [ℓ, K]; rw [hBdef, mul_assoc ε α η]
  set A : ℝ := Real.log (1 / a) with hAdef
  change 0 ≤ A at hA0
  change A ≤ 2 * B at hA
  have hℓ : 10 ^ 6 ≤ ℓ := by rw [hℓB]; linarith
  have hℓ0 : 0 < ℓ := by linarith
  have ha0 : 0 < a := by positivity
  have ha1 : a ≤ 1 / 24 := by
    rw [div_le_iff₀ (by positivity)]; linarith
  have hloga : Real.log (1 / a ^ 2) = 2 * A := by
    rw [hAdef, one_div, one_div, Real.log_inv, Real.log_inv, Real.log_pow]; push_cast; ring
  have hsq0 : 0 ≤ √(d * ℓ) := Real.sqrt_nonneg _
  have hβη0 : 0 < β * η := by positivity
  set b : ℝ := β * η * (√(d * ℓ) + ℓ) with hb
  have hb0 : 0 ≤ b := by positivity
  have hβηℓ : β * η * ℓ ≤ 1 / 10 ^ 6 :=
    (mul_le_mul_of_nonneg_left (le_add_of_nonneg_left hsq0) hβη0.le).trans hsmall
  have hmono {t : ℝ} (ht : t ≤ ℓ) : √(d * t) + t ≤ √(d * ℓ) + ℓ := by gcongr
  have hlog2 : Real.log 2 ≤ 1 := by
    have := Real.log_two_lt_d9; linarith
  have hlog2' : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
  have hu0 : 0 ≤ u := by dsimp only [u]; positivity
  have hu1 : u ≤ ℓ / 10 ^ 4 := by
    rw [hℓB]; dsimp only [u]
    linarith
  obtain ⟨hr, hΛ⟩ := solver_budget hκ hℓ hd hu0 hu1
  change 2 * (1 + Real.log (1 + r)) ≤ _ at hr
  set Λ : ℝ := Real.log (κ * ℓ) with hΛdef
  have hQ1 : 10 ^ 5 * Λ ≤ Q := Nat.le_ceil _
  have hQ2 : (Q : ℝ) ≤ 10 ^ 5 * Λ + 1 := (Nat.ceil_lt_add_one (by positivity)).le
  have hj1 : 10 ^ 5 * W ≤ j := Nat.le_ceil _
  have ha2 : a ^ 2 < 1 / 2 :=
    (pow_le_pow_left₀ ha0.le ha1 2).trans_lt (by norm_num)
  refine ⟨⟨?_, ?_⟩, ⟨ha0, ha2⟩, hu0, by linarith, ?_, ?_, by linarith, ?_, ?_⟩
  · have : β * η * 1 ≤ β * η * ℓ := by gcongr; linarith
    linarith
  · have h1 : √d ≤ √(d * ℓ) :=
      Real.sqrt_le_sqrt (le_mul_of_one_le_right (by linarith) (by linarith))
    have h2 : β * η * √d ≤ b := by rw [hb]; gcongr; linarith
    linarith
  · rw [hloga]
    have h1 : √(d * (2 * A)) + 2 * A ≤ √(d * ℓ) + ℓ := hmono (by rw [hℓB]; linarith)
    rw [← one_div, le_div_iff₀ hη]
    calc 256 * β * (√(d * (2 * A)) + 2 * A) * η ≤ 256 * β * (√(d * ℓ) + ℓ) * η := by gcongr
      _ = 256 * b := by rw [hb]; ring
      _ ≤ 1 := by linarith
  · rw [hloga]
    have h1 : √(d * (4 * (Δ + 2 * A))) + 4 * (Δ + 2 * A) ≤ √(d * ℓ) + ℓ :=
      hmono (by rw [hℓB]; linarith)
    calc 4 * β * η * (√(d * (4 * (Δ + 2 * A))) + 4 * (Δ + 2 * A))
        ≤ 4 * β * η * (√(d * ℓ) + ℓ) := by gcongr
      _ ≤ K * β * η * (√(d * ℓ) + ℓ) := by gcongr; norm_num [K]
  · have h1 : (T : ℝ) * (3 * a ^ 2) ≤ ε / 2 := by
      have e : (T : ℝ) * (3 * a ^ 2) = ε * a / 2 := by
        dsimp only [a]; field_simp; ring
      rw [e]
      have : ε * a ≤ ε * 1 := by gcongr; linarith
      linarith
    have h2 : 1 / 2 * Real.exp (Δ / 2) * Real.exp (-(j : ℝ) / 2) ≤ ε / 2 := by
      have h3 : Δ / 2 + -(j : ℝ) / 2 ≤ -Real.log (4 / ε) := by
        have : 10 ^ 5 * W ≤ (j : ℝ) := hj1
        rw [hW] at this
        linarith
      rw [mul_assoc, ← Real.exp_add]
      have h4 := Real.exp_le_exp.2 h3
      rw [Real.exp_neg, Real.exp_log (by positivity), inv_div] at h4
      linarith
    linarith
  · -- The cost.
    have hxκ : κ * ℓ ≤ 1 / (α * η) := by
      rw [le_div_iff₀ hx]
      have e : κ * ℓ * (α * η) = β * η * ℓ := by dsimp only [κ]; field_simp
      rw [e]; linarith
    have hκℓ : 0 < κ * ℓ := by positivity
    have hGΛ : Λ ≤ 2 * G := by
      have h1 : √(κ * ℓ) ≤ 1 / √(α * η) := by
        rw [← Real.sqrt_one, ← Real.sqrt_div zero_le_one]
        exact Real.sqrt_le_sqrt hxκ
      have h2 : Real.log √(κ * ℓ) ≤ √(κ * ℓ) - 1 := Real.log_le_sub_one_of_pos (Real.sqrt_pos.2 hκℓ)
      rw [Real.log_sqrt hκℓ.le] at h2
      linarith
    have hQT : (Q : ℝ) ≤ T := by
      refine hQ2.trans (le_trans ?_ hT1)
      calc 10 ^ 5 * Λ + 1 ≤ 10 ^ 5 * 3 * (5100 * G) := by linarith
        _ ≤ 10 ^ 5 * W * (5100 * G) := by gcongr
    have hp : Real.pi * (K * β * η * (√(d * ℓ) + ℓ)) ≤ 0.315 := by
      have e : K * β * η * (√(d * ℓ) + ℓ) = 10 ^ 5 * b := by rw [hb]; dsimp only [K]; ring
      have h1 : 10 ^ 5 * b ≤ 0.1 := by linarith
      rw [e]
      calc Real.pi * (10 ^ 5 * b) ≤ 3.15 * 0.1 := by
            gcongr
            exact Real.pi_lt_d2.le
        _ ≤ _ := by norm_num
    have hfinal : K / √(α * η) * √(Real.log (Real.exp 1 / (α * η))) * W = 10 ^ 5 * W * G := by
      rw [hG]; dsimp only [K]; ring
    rw [hfinal]
    exact cost_arithmetic hε hε' hT0 hQT hΛ hr hp hQ1 hb0 (by linarith) (by linarith) hT2

/-! ### The residual of the proximal problem -/

section
variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The Gaussian norm tail in (4.16). -/
private theorem gaussian_norm_tail {u : ℝ} (hu : 0 ≤ u) :
    (stdGaussian E).real {z | √(finrank ℝ E) + √(2 * u) < ‖z‖} ≤ Real.exp (-u) := by
  have hlaw : stdGaussian E = (volume : Measure E).tilted (fun x => -(‖x‖ ^ 2 / 2)) := by
    have hg0 : gradient (fun _ : E => (0 : ℝ)) = fun _ => 0 := by funext x; simp [gradient]
    have h := ideal_volume_law (fun _ : E => (0 : ℝ)) (differentiable_const 0) 0
      (by rw [hg0]; exact LipschitzWith.const 0) 1 one_pos (by simp) (0 : E)
    simpa [tilted_const, Measure.tilted] using h
  have hg (x : E) : HasGradientAt (fun x : E => ‖x‖ ^ 2 / 2) x x := by
    rw [hasGradientAt_iff_hasFDerivAt]
    have h := (hasFDerivAt_id x).norm_sq.const_mul (1 / 2 : ℝ)
    refine (h.congr_fderiv ?_).congr_of_eventuallyEq (Filter.Eventually.of_forall fun y => ?_)
    · ext v; simp
    · simp only [id]; ring
  have hsc : StrongConvexOn Set.univ 1 fun x : E => ‖x‖ ^ 2 / 2 := by
    rw [strongConvexOn_iff_convex]
    refine (convexOn_const 0 convex_univ).congr fun x _ => ?_
    ring
  have h := (TechnicalLemmas.Probability.StrongLogConcaveNormTail.distance_to_critical_point one_pos
    (fun x => (hg x).differentiableAt) hsc (hg 0).gradient).2.2 u hu
  simpa only [← hlaw, div_one, sub_zero] using h

/-- (4.15) and (4.16): under `π_η` the residual of the proximal problem at the start of the solver is
at most `√(d η) · 2√κ (1 + √(2u/d))`, outside an event of probability `2 exp (-u)`. -/
private theorem residual_tail [Nontrivial E] {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) {u : ℝ} (hu : 0 ≤ u) :
    Measure.map (fun z : E × E => (z.1, z.1 + √η • z.2))
        (((volume : Measure E).tilted (fun x => -V x)).prod (stdGaussian E))
      {z | √(finrank ℝ E * η) * (2 * √((β : ℝ) / α) * (1 + √(2 * u / finrank ℝ E))) <
        ‖z.2 - η • gradient V z.1 - z.1‖} ≤ ENNReal.ofReal (2 * Real.exp (-u)) := by
  have hβ : 0 < (β : ℝ) := hα.trans_le (by exact_mod_cast hαβ)
  have hd : 0 < (finrank ℝ E : ℝ) := Nat.cast_pos.2 finrank_pos
  have hsc := TechnicalLemmas.Analysis.HessianStrongConvexity.strongConvexOn_univ_of_fderiv2_lower hV
    fun x v => (hH x v).1
  have hVd : Differentiable ℝ V := hV.differentiable (by norm_num)
  obtain ⟨p, -, hp⟩ :=
    TechnicalLemmas.Analysis.StrongConvexMinimizer.exists_isMinOn_and_gradient_eq_zero hα hVd hsc
  have hlip : LipschitzWith β (gradient V) := by
    have h := (TechnicalLemmas.Analysis.QuadraticRegularization.strongConvexOn_and_lipschitzWith_gradient_add_quadratic
      (r := 0) hV hH (0 : E)).2
    simpa using h
  obtain ⟨hμ, -, htail⟩ :=
    TechnicalLemmas.Probability.StrongLogConcaveNormTail.distance_to_critical_point hα hVd hsc hp
  let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
  have hμ' : IsProbabilityMeasure μ := hμ
  let B₁ : Set E := {x | √(finrank ℝ E / α) + √(2 * u / α) < ‖x - p‖}
  let B₂ : Set E := {z | √(finrank ℝ E) + √(2 * u) < ‖z‖}
  have hgm : Measurable (gradient V) := hlip.continuous.measurable
  have hm : Measurable fun z : E × E => (z.1, z.1 + √η • z.2) := by fun_prop
  have hS : MeasurableSet {z : E × E | √(finrank ℝ E * η) * (2 * √((β : ℝ) / α) *
      (1 + √(2 * u / finrank ℝ E))) < ‖z.2 - η • gradient V z.1 - z.1‖} :=
    measurableSet_lt measurable_const (by fun_prop)
  -- Outside the two tail events the residual is small.
  have hsub : (fun z : E × E => (z.1, z.1 + √η • z.2)) ⁻¹' {z : E × E | √(finrank ℝ E * η) *
      (2 * √((β : ℝ) / α) * (1 + √(2 * u / finrank ℝ E))) < ‖z.2 - η • gradient V z.1 - z.1‖} ⊆
        (B₁ ×ˢ Set.univ) ∪ (Set.univ ×ˢ B₂) := by
    intro z hz
    by_contra hcon
    simp only [Set.mem_union, Set.mem_prod, Set.mem_univ, and_true, true_and, not_or] at hcon
    have h₁ : ‖z.1 - p‖ ≤ √(finrank ℝ E / α) + √(2 * u / α) := not_lt.1 hcon.1
    have h₂ : ‖z.2‖ ≤ √(finrank ℝ E) + √(2 * u) := not_lt.1 hcon.2
    have h₃ : ‖gradient V z.1‖ ≤ β * ‖z.1 - p‖ := by
      have h := hlip.dist_le_mul z.1 p
      rwa [hp, dist_zero_right, dist_eq_norm] at h
    have hz' : √(finrank ℝ E * η) * (2 * √((β : ℝ) / α) * (1 + √(2 * u / finrank ℝ E))) <
        ‖√η • z.2 - η • gradient V z.1‖ := by
      have e : z.1 + √η • z.2 - η • gradient V z.1 - z.1 = √η • z.2 - η • gradient V z.1 := by abel
      rw [← e]; exact hz
    refine absurd hz' (not_lt.2 ?_)
    have hsα : 0 < √(α : ℝ) := Real.sqrt_pos.2 hα
    have hsη : 0 < √η := Real.sqrt_pos.2 hη
    have hκ : 1 ≤ √((β : ℝ) / α) := Real.one_le_sqrt.2 ((one_le_div₀ hα).2 (by exact_mod_cast hαβ))
    have hmix : η * β / √(α : ℝ) ≤ √η * √((β : ℝ) / α) := by
      rw [Real.sqrt_div hβ.le, ← mul_div_assoc]
      refine div_le_div_of_nonneg_right ?_ hsα.le
      have h1 : √η * √(β : ℝ) ≤ 1 := by
        rw [← Real.sqrt_mul hη.le]; exact Real.sqrt_le_one.2 (by linarith)
      calc η * β = (√η * √(β : ℝ)) * (√η * √(β : ℝ)) := by
            rw [mul_mul_mul_comm, Real.mul_self_sqrt hη.le, Real.mul_self_sqrt hβ.le]
        _ ≤ 1 * (√η * √(β : ℝ)) := by gcongr
        _ = _ := one_mul _
    calc ‖√η • z.2 - η • gradient V z.1‖ ≤ √η * ‖z.2‖ + η * ‖gradient V z.1‖ := by
          refine (norm_sub_le _ _).trans_eq ?_
          rw [norm_smul, norm_smul, Real.norm_of_nonneg hsη.le, Real.norm_of_nonneg hη.le]
      _ ≤ √η * (√(finrank ℝ E) + √(2 * u)) +
            η * (β * (√(finrank ℝ E / α) + √(2 * u / α))) := by
          gcongr
          exact h₃.trans (by gcongr)
      _ = (√η + η * β / √(α : ℝ)) * (√(finrank ℝ E) + √(2 * u)) := by
          rw [Real.sqrt_div hd.le, Real.sqrt_div (by positivity : 0 ≤ 2 * u)]; ring
      _ ≤ (√η * √((β : ℝ) / α) + √η * √((β : ℝ) / α)) * (√(finrank ℝ E) + √(2 * u)) := by
          gcongr
          exact le_mul_of_one_le_right hsη.le hκ
      _ = _ := by
          rw [Real.sqrt_mul hd.le, Real.sqrt_div (by positivity : 0 ≤ 2 * u)]
          field_simp
          ring
  rw [Measure.map_apply hm hS]
  have hB₁ : μ B₁ ≤ ENNReal.ofReal (Real.exp (-u)) := by
    rw [← ofReal_measureReal]; exact ENNReal.ofReal_le_ofReal (htail u hu)
  have hB₂ : stdGaussian E B₂ ≤ ENNReal.ofReal (Real.exp (-u)) := by
    rw [← ofReal_measureReal]; exact ENNReal.ofReal_le_ofReal (gaussian_norm_tail hu)
  calc _ ≤ (μ.prod (stdGaussian E)) ((B₁ ×ˢ Set.univ) ∪ (Set.univ ×ˢ B₂)) := measure_mono hsub
    _ ≤ (μ.prod (stdGaussian E)) (B₁ ×ˢ Set.univ) + (μ.prod (stdGaussian E)) (Set.univ ×ˢ B₂) :=
        measure_union_le _ _
    _ = μ B₁ + stdGaussian E B₂ := by simp [Measure.prod_prod]
    _ ≤ ENNReal.ofReal (Real.exp (-u)) + ENNReal.ofReal (Real.exp (-u)) := add_le_add hB₁ hB₂
    _ = _ := by rw [← ENNReal.ofReal_add (Real.exp_pos _).le (Real.exp_pos _).le, ← two_mul]

end

/-! ### The error of one transition -/

/-- The expected value of a test function after a half-turn is measurable in the start and in the
reference point. -/
private theorem measurable_turn {E Ω : Type*} [MeasurableSpace E] [MeasurableSpace Ω] (γ : Measure E)
    [SFinite γ] (R : Measure Ω) [SFinite R] {flip : E × E → E} (hflip : Measurable flip)
    {G : E → E → E × E → Ω → E}
    (hG : Measurable fun a : ((E × E) × (E × E)) × Ω => G a.1.1.1 a.1.1.2 a.1.2 a.2)
    {f : E × E → ℝ≥0∞} (hf : Measurable f) :
    Measurable fun a : (E × E) × E => ∫⁻ p, ∫⁻ ω, f (G (flip a.1) a.2 (a.1.1, p) ω, flip a.1) ∂R ∂γ := by
  have h1 : Measurable fun b : (((E × E) × E) × E) × Ω =>
      f (G (flip b.1.1.1) b.1.1.2 (b.1.1.1.1, b.1.2) b.2, flip b.1.1.1) :=
    hf.comp ((hG.comp (by fun_prop : Measurable fun b : (((E × E) × E) × E) × Ω =>
      (((flip b.1.1.1, b.1.1.2), (b.1.1.1.1, b.1.2)), b.2))).prodMk (by fun_prop))
  exact h1.lintegral_prod_right'.lintegral_prod_right'

/-- The error of one step of the implementable chain, for a start law `ν` of the state `z = (x, y)`.
Outside a set `bad` the program draws a reference point from an approximation of `q (flip z)`. Then it
moves to this point with probability `ρ`, and otherwise it runs the capped half-turn. -/
private theorem one_step_error {E Ω₁ Ω₂ Ω₃ : Type*} [MeasurableSpace E] [MeasurableSpace Ω₁]
    [MeasurableSpace Ω₂] [MeasurableSpace Ω₃] (R₁ : Measure Ω₁) [IsProbabilityMeasure R₁]
    (γ : Measure E) [IsProbabilityMeasure γ] (R₂ : Measure Ω₂) [IsProbabilityMeasure R₂]
    (P : Measure Ω₃) [IsProbabilityMeasure P] (q : Kernel E E) [IsMarkovKernel q]
    {flip : E × E → E} (hflip : Measurable flip)
    {cap : E → E → E × E → Ω₂ → E}
    (hcap : Measurable fun a : ((E × E) × (E × E)) × Ω₂ => cap a.1.1.1 a.1.1.2 a.1.2 a.2)
    {ideal : E → E → E × E → Ω₃ → E}
    (hideal : Measurable fun a : ((E × E) × (E × E)) × Ω₃ => ideal a.1.1.1 a.1.1.2 a.1.2 a.2)
    {ρ : ℝ} (hρ0 : 0 ≤ ρ) (hρ1 : ρ ≤ 1) {bad : Set (E × E)} (hbad : MeasurableSet bad)
    {draw : E × E → Ω₁ → E}
    {F : E × E × Bool → Ω₁ × ℝ × E × Ω₂ → E × E × Bool}
    (hF : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) => F a.1 a.2)
    (hF₁ : ∀ z ∉ bad, ∀ w, w.2.1 ≤ ρ → F (z.1, z.2, true) w = (draw z w.1, flip z, true))
    (hF₂ : ∀ z ∉ bad, ∀ w, ρ < w.2.1 → F (z.1, z.2, true) w =
      (cap (flip z) (draw z w.1) (z.1, w.2.2.1) w.2.2.2, flip z, true))
    {δ₀ δ₁ ξ : ℝ≥0∞} (hδ₁ : ∀ z ∉ bad, ∀ g : E → ℝ≥0∞, Measurable g → (∀ x, g x ≤ 1) →
      ∫⁻ ω, g (draw z ω) ∂R₁ ≤ (∫⁻ x, g x ∂q (flip z)) + δ₁)
    (H : Kernel (E × E) E) (hH : ∀ y x : E, H (y, x) = Measure.map
      (fun w : (E × E) × Ω₃ => ideal y w.1.1 (x, w.1.2) w.2) (((q y).prod γ).prod P))
    (K : Kernel (E × E) (E × E)) (hK : ∀ z : E × E, K z =
      (ENNReal.ofReal ρ • q (flip z) + ENNReal.ofReal (1 - ρ) • H (flip z, z.1)).prod
        (Measure.dirac (flip z)))
    (ν : Measure (E × E)) [IsProbabilityMeasure ν] (hν : ν bad ≤ δ₀)
    (hξ : ∀ g : E × E → ℝ≥0∞, Measurable g → (∀ a, g a ≤ 1) →
      ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ ω, g (cap (flip z) r (z.1, p) ω, flip z) ∂R₂ ∂γ ∂q (flip z) ∂ν ≤
        (∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, g (ideal (flip z) r (z.1, p) w, flip z) ∂P ∂γ ∂q (flip z) ∂ν) + ξ)
    {g : E × E × Bool → ℝ≥0∞} (hg : Measurable g) (hg1 : ∀ s, g s ≤ 1) :
    ∫⁻ z, ∫⁻ w, g (F (z.1, z.2, true) w)
        ∂(R₁.prod ((volume.restrict (Set.Icc (0 : ℝ) 1)).prod (γ.prod R₂))) ∂ν ≤
      (∫⁻ z, g (z.1, z.2, true) ∂(K ∘ₘ ν)) + (δ₀ + δ₁ + ξ) := by
  have hU : IsProbabilityMeasure (volume.restrict (Set.Icc (0 : ℝ) 1)) := uniform_prob
  -- The test function on positions, with the second component and the flag fixed.
  let f : E × E → ℝ≥0∞ := fun a => g (a.1, a.2, true)
  have hf : Measurable f := hg.comp (by fun_prop)
  have hf1 (a : E × E) : f a ≤ 1 := hg1 _
  -- The expected value after the half-turn, for a given reference point.
  let turn : (E × E) × E → ℝ≥0∞ := fun a =>
    ∫⁻ p, ∫⁻ ω, f (cap (flip a.1) a.2 (a.1.1, p) ω, flip a.1) ∂R₂ ∂γ
  have hturn : Measurable turn := measurable_turn γ R₂ hflip hcap hf
  have hturn1 (a : (E × E) × E) : turn a ≤ 1 :=
    (lintegral_mono (g := fun _ => 1) fun p =>
      (lintegral_mono (g := fun _ => 1) fun ω => hf1 _).trans_eq (by simp)).trans_eq (by simp)
  let ψ : (E × E) × E → ℝ≥0∞ := fun a =>
    ENNReal.ofReal ρ * f (a.2, flip a.1) + ENNReal.ofReal (1 - ρ) * turn a
  have hψ : Measurable ψ :=
    ((hf.comp (by fun_prop)).const_mul _).add (hturn.const_mul _)
  have hψ1 (a : (E × E) × E) : ψ a ≤ 1 := by
    calc ψ a ≤ ENNReal.ofReal ρ * 1 + ENNReal.ofReal (1 - ρ) * 1 := by
          dsimp only [ψ]; gcongr; exacts [hf1 _, hturn1 a]
      _ = 1 := by
          rw [mul_one, mul_one, ← ENNReal.ofReal_add hρ0 (by linarith), add_sub_cancel,
            ENNReal.ofReal_one]
  -- The exact value of one step outside the bad set.
  have hgood (z : E × E) (hz : z ∉ bad) : ∫⁻ w, g (F (z.1, z.2, true) w)
      ∂(R₁.prod ((volume.restrict (Set.Icc (0 : ℝ) 1)).prod (γ.prod R₂))) =
        ∫⁻ ω, ψ (z, draw z ω) ∂R₁ := by
    have hm : Measurable fun w => g (F (z.1, z.2, true) w) :=
      hg.comp (hF.comp (measurable_const.prodMk measurable_id))
    rw [lintegral_prod _ hm.aemeasurable]
    refine lintegral_congr fun ω => ?_
    have hm' : Measurable fun b => g (F (z.1, z.2, true) (ω, b)) :=
      hm.comp (measurable_const.prodMk measurable_id)
    rw [lintegral_prod _ hm'.aemeasurable]
    refine Eq.trans (lintegral_congr fun u => ?_)
      (uniform_split hρ0 hρ1 (f (draw z ω, flip z)) (turn (z, draw z ω)))
    split_ifs with hu
    · calc _ = ∫⁻ _, f (draw z ω, flip z) ∂(γ.prod R₂) :=
            lintegral_congr fun b => by rw [hF₁ z hz _ hu]
        _ = _ := by simp
    · have h1 : Measurable fun b : E × Ω₂ => f (cap (flip z) (draw z ω) (z.1, b.1) b.2, flip z) :=
        hf.comp ((hcap.comp (by fun_prop : Measurable fun b : E × Ω₂ =>
          (((flip z, draw z ω), (z.1, b.1)), b.2))).prodMk measurable_const)
      calc _ = ∫⁻ b, f (cap (flip z) (draw z ω) (z.1, b.1) b.2, flip z) ∂(γ.prod R₂) :=
            lintegral_congr fun b => by rw [hF₂ z hz _ (not_le.1 hu)]
        _ = _ := lintegral_prod _ h1.aemeasurable
  -- Pointwise bound, including the bad set.
  have hpoint (z : E × E) : ∫⁻ w, g (F (z.1, z.2, true) w)
      ∂(R₁.prod ((volume.restrict (Set.Icc (0 : ℝ) 1)).prod (γ.prod R₂))) ≤
        bad.indicator 1 z + ((∫⁻ r, ψ (z, r) ∂q (flip z)) + δ₁) := by
    by_cases hz : z ∈ bad
    · rw [Set.indicator_of_mem hz, Pi.one_apply]
      exact ((lintegral_mono (g := fun _ => 1) fun w => hg1 _).trans_eq (by simp)).trans le_self_add
    · rw [Set.indicator_of_notMem hz, zero_add, hgood z hz]
      exact hδ₁ z hz (fun r => ψ (z, r)) (hψ.comp (measurable_const.prodMk measurable_id)) fun r => hψ1 _
  have hcomap : Measurable fun z : E × E => ∫⁻ r, ψ (z, r) ∂q (flip z) :=
    hψ.lintegral_kernel_prod_right' (κ := q.comap flip hflip)
  -- The half-turn branch, averaged over the start, is compared with the ideal process.
  have hfirst : Measurable fun a : (E × E) × E => f (a.2, flip a.1) := hf.comp (by fun_prop)
  have hfirst' : Measurable fun z : E × E => ∫⁻ r, f (r, flip z) ∂q (flip z) :=
    hfirst.lintegral_kernel_prod_right' (κ := q.comap flip hflip)
  have hψint (z : E × E) : ∫⁻ r, ψ (z, r) ∂q (flip z) =
      ENNReal.ofReal ρ * (∫⁻ r, f (r, flip z) ∂q (flip z)) +
        ENNReal.ofReal (1 - ρ) * ∫⁻ r, turn (z, r) ∂q (flip z) := by
    have h1 : Measurable fun r => f (r, flip z) := hf.comp (by fun_prop)
    have h2 : Measurable fun r => turn (z, r) := hturn.comp (by fun_prop)
    dsimp only [ψ]
    rw [lintegral_add_left (h1.const_mul _), lintegral_const_mul _ h1, lintegral_const_mul _ h2]
  have hidealstep (z : E × E) : ∫⁻ a, f a ∂K z =
      ENNReal.ofReal ρ * (∫⁻ r, f (r, flip z) ∂q (flip z)) + ENNReal.ofReal (1 - ρ) *
        ∫⁻ r, ∫⁻ p, ∫⁻ w, f (ideal (flip z) r (z.1, p) w, flip z) ∂P ∂γ ∂q (flip z) := by
    have h1 : Measurable fun r => f (r, flip z) := hf.comp (by fun_prop)
    have h2 : Measurable fun w : (E × E) × Ω₃ => ideal (flip z) w.1.1 (z.1, w.1.2) w.2 :=
      hideal.comp (by fun_prop : Measurable fun w : (E × E) × Ω₃ =>
        (((flip z, w.1.1), (z.1, w.1.2)), w.2))
    have h3 : Measurable fun w : (E × E) × Ω₃ =>
        f (ideal (flip z) w.1.1 (z.1, w.1.2) w.2, flip z) := h1.comp h2
    have h0 (x : E) : ∫⁻ y, f (x, y) ∂Measure.dirac (flip z) = f (x, flip z) :=
      lintegral_dirac' _ (hf.comp (by fun_prop))
    rw [hK, lintegral_prod _ hf.aemeasurable]
    simp only [h0]
    rw [lintegral_add_measure, lintegral_smul_measure, lintegral_smul_measure, hH,
      lintegral_map h1 h2, lintegral_prod _ h3.aemeasurable,
      lintegral_prod _ h3.lintegral_prod_right'.aemeasurable, smul_eq_mul, smul_eq_mul]
  have hB : Measurable fun z : E × E => ∫⁻ r, turn (z, r) ∂q (flip z) :=
    hturn.lintegral_kernel_prod_right' (κ := q.comap flip hflip)
  have hC : Measurable fun z : E × E =>
      ∫⁻ r, ∫⁻ p, ∫⁻ w, f (ideal (flip z) r (z.1, p) w, flip z) ∂P ∂γ ∂q (flip z) :=
    (measurable_turn γ P hflip hideal hf).lintegral_kernel_prod_right' (κ := q.comap flip hflip)
  have hcompare := hξ f hf hf1
  have hindicator : ∫⁻ z, bad.indicator 1 z ∂ν = ν bad := lintegral_indicator_one hbad
  set A := ∫⁻ z, ∫⁻ r, f (r, flip z) ∂q (flip z) ∂ν with hA
  set B := ∫⁻ z, ∫⁻ r, turn (z, r) ∂q (flip z) ∂ν with hBdef
  set C := ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, f (ideal (flip z) r (z.1, p) w, flip z) ∂P ∂γ ∂q (flip z) ∂ν with hCdef
  have hideal' : ∫⁻ a, f a ∂(K ∘ₘ ν) = ENNReal.ofReal ρ * A + ENNReal.ofReal (1 - ρ) * C := by
    rw [Measure.lintegral_bind K.aemeasurable hf.aemeasurable, lintegral_congr hidealstep,
      lintegral_add_left (hfirst'.const_mul _), lintegral_const_mul _ hfirst', lintegral_const_mul _ hC]
  have hψtotal : ∫⁻ z, ∫⁻ r, ψ (z, r) ∂q (flip z) ∂ν =
      ENNReal.ofReal ρ * A + ENNReal.ofReal (1 - ρ) * B := by
    rw [lintegral_congr hψint, lintegral_add_left (hfirst'.const_mul _), lintegral_const_mul _ hfirst',
      lintegral_const_mul _ hB]
  calc _ ≤ ∫⁻ z, bad.indicator 1 z + ((∫⁻ r, ψ (z, r) ∂q (flip z)) + δ₁) ∂ν := lintegral_mono hpoint
    _ = ν bad + ((ENNReal.ofReal ρ * A + ENNReal.ofReal (1 - ρ) * B) + δ₁) := by
        rw [lintegral_add_left (measurable_one.indicator hbad), hindicator, lintegral_add_left hcomap,
          hψtotal]
        simp
    _ ≤ δ₀ + ((ENNReal.ofReal ρ * A + ENNReal.ofReal (1 - ρ) * (C + ξ)) + δ₁) := by
        gcongr
    _ = (ENNReal.ofReal ρ * A + ENNReal.ofReal (1 - ρ) * C) +
          (δ₀ + δ₁ + ENNReal.ofReal (1 - ρ) * ξ) := by ring
    _ ≤ (ENNReal.ofReal ρ * A + ENNReal.ofReal (1 - ρ) * C) + (δ₀ + δ₁ + ξ) := by
        gcongr
        exact mul_le_of_le_one_left (by simp) (by
          rw [← ENNReal.ofReal_one]; exact ENNReal.ofReal_le_ofReal (by linarith))
    _ = _ := by rw [← hideal']

/-! ### The ideal chain -/

/-- Powers of a Markov kernel are Markov kernels. -/
private theorem isMarkovKernel_pow {X : Type*} [MeasurableSpace X] (K : Kernel X X) [IsMarkovKernel K]
    (n : ℕ) : IsMarkovKernel (K ^ n) := by
  induction n with
  | zero => exact inferInstanceAs (IsMarkovKernel (Kernel.id : Kernel X X))
  | succ n ih => rw [pow_succ']; exact inferInstanceAs (IsMarkovKernel (K ∘ₖ (K ^ n)))

/-- If the `χ²` divergence of `K ^ n ∘ π` from `π` vanishes for all large `n`, then `π` is invariant. -/
private theorem invariant_of_chi_square {X : Type*} [MeasurableSpace X] (π : Measure X)
    [IsProbabilityMeasure π] (K : Kernel X X) [IsMarkovKernel K] {N : ℕ}
    (h : ∀ n : ℕ, N ≤ n → (K ^ n : Kernel X X) ∘ₘ π ≪ π ∧
      (∫⁻ z, ((K ^ n : Kernel X X) ∘ₘ π).rnDeriv π z ^ 2 ∂π) - 1 = 0) : K ∘ₘ π = π := by
  have key (n : ℕ) (hn : N ≤ n) : (K ^ n : Kernel X X) ∘ₘ π = π := by
    obtain ⟨hac, h0⟩ := h n hn
    have hK := isMarkovKernel_pow K n
    have hd := memLp_density π ((K ^ n : Kernel X X) ∘ₘ π) (by rw [h0]; exact ENNReal.zero_lt_top)
    have h1 := (chi_square_eq π _ hac hd).2
    rw [h0] at h1
    have h2 : ‖hd.toLp _ - Lp.const 2 π (1 : ℝ)‖ = 0 :=
      (pow_eq_zero_iff two_ne_zero).1 (le_antisymm (ENNReal.ofReal_eq_zero.1 h1.symm) (sq_nonneg _))
    ext s hs
    have h3 := event_bound π _ hac hd s hs
    rw [h2, mul_zero] at h3
    have h4 := sub_eq_zero.1 (abs_nonpos_iff.1 h3)
    rwa [Measure.real, Measure.real, ENNReal.toReal_eq_toReal_iff' (measure_ne_top _ _)
      (measure_ne_top _ _)] at h4
  have h1 : (K ^ (N + 1) : Kernel X X) ∘ₘ π = K ∘ₘ ((K ^ N : Kernel X X) ∘ₘ π) := by
    rw [pow_succ', Measure.comp_assoc]
    rfl
  rw [key N le_rfl, key (N + 1) N.le_succ] at h1
  exact h1.symm

/-- Under a coupling `Γ`, the two expected values of a test function with values in `[0, 1]` differ by
at most the probability that the coupled outputs differ. -/
private theorem coupled_le {Ω₁ Ω₂ X : Type*} [MeasurableSpace Ω₁] [MeasurableSpace Ω₂]
    [MeasurableSpace X] {P₁ : Measure Ω₁} {P₂ : Measure Ω₂} {Γ : Measure (Ω₁ × Ω₂)}
    (h₁ : Γ.fst = P₁) (h₂ : Γ.snd = P₂) {f₁ : Ω₁ → X} {f₂ : Ω₂ → X} (hf₁ : Measurable f₁)
    (hf₂ : Measurable f₂) {g : X → ℝ≥0∞} (hg : Measurable g) (hg1 : ∀ x, g x ≤ 1) :
    ∫⁻ ω, g (f₂ ω) ∂P₂ ≤ (∫⁻ w, g (f₁ w) ∂P₁) + Γ {w | f₁ w.1 ≠ f₂ w.2} := by
  have e₁ : ∫⁻ w, g (f₁ w) ∂P₁ = ∫⁻ w, g (f₁ w.1) ∂Γ := by
    rw [← h₁]; exact lintegral_map (hg.comp hf₁) measurable_fst
  have e₂ : ∫⁻ w, g (f₂ w) ∂P₂ = ∫⁻ w, g (f₂ w.2) ∂Γ := by
    rw [← h₂]; exact lintegral_map (hg.comp hf₂) measurable_snd
  rw [e₁, e₂]
  calc _ ≤ ∫⁻ w, g (f₁ w.1) + {w : Ω₁ × Ω₂ | f₁ w.1 ≠ f₂ w.2}.indicator 1 w ∂Γ := by
        refine lintegral_mono fun w => ?_
        by_cases e : f₁ w.1 = f₂ w.2
        · rw [e]; exact le_self_add
        · rw [Set.indicator_of_mem (show w ∈ {w : Ω₁ × Ω₂ | f₁ w.1 ≠ f₂ w.2} from e)]
          exact (hg1 _).trans le_add_self
    _ = (∫⁻ w, g (f₁ w.1) ∂Γ) + ∫⁻ w, {w : Ω₁ × Ω₂ | f₁ w.1 ≠ f₂ w.2}.indicator 1 w ∂Γ :=
        lintegral_add_left (hg.comp (hf₁.comp measurable_fst)) _
    _ ≤ _ := by gcongr; exact lintegral_indicator_one_le _

/-- Average a pointwise inequality over the momentum, the reference point and the start. -/
private theorem average {Z E : Type*} [MeasurableSpace Z] [MeasurableSpace E] {ν : Measure Z}
    (R : Kernel E E) [IsSFiniteKernel R] (γ : Measure E) [SFinite γ] {y : Z → E} (hy : Measurable y)
    {a b g : Z → E → E → ℝ≥0∞} (hb : Measurable fun s : (Z × E) × E => b s.1.1 s.1.2 s.2)
    (h : ∀ z r p, a z r p ≤ b z r p + g z r p) :
    ∫⁻ z, ∫⁻ r, ∫⁻ p, a z r p ∂γ ∂R (y z) ∂ν ≤
      (∫⁻ z, ∫⁻ r, ∫⁻ p, b z r p ∂γ ∂R (y z) ∂ν) + ∫⁻ z, ∫⁻ r, ∫⁻ p, g z r p ∂γ ∂R (y z) ∂ν := by
  have hb₁ : Measurable fun s : Z × E => ∫⁻ p, b s.1 s.2 p ∂γ := hb.lintegral_prod_right'
  have hb₂ : Measurable fun z => ∫⁻ r, ∫⁻ p, b z r p ∂γ ∂R (y z) :=
    hb₁.lintegral_kernel_prod_right' (κ := R.comap y hy)
  have hb₃ (z : Z) : Measurable fun r => ∫⁻ p, b z r p ∂γ :=
    hb₁.comp (measurable_const.prodMk measurable_id)
  have hb₄ (z : Z) (r : E) : Measurable fun p => b z r p :=
    hb.comp ((measurable_const (a := (z, r))).prodMk measurable_id)
  rw [← lintegral_add_left hb₂]
  refine lintegral_mono fun z => ?_
  rw [← lintegral_add_left (hb₃ z)]
  refine lintegral_mono fun r => ?_
  rw [← lintegral_add_left (hb₄ z r)]
  exact lintegral_mono fun p => h z r p

set_option maxHeartbeats 1600000 in
set_option maxRecDepth 12000 in
open Classical in
/-- The chain of Theorem 3.5 and the coupling of Proposition 4.2, written for one and the same ideal
half-turn process. `ideal y r (x, p) w` is the position at time `π` of the process with the reference
point `r`, started at `x` with the momentum `p`, for the clocks `w`. -/
private theorem ideal_chain
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64)
    (hsmall' : (β : ℝ) * η * Real.sqrt (finrank ℝ E) ≤ 1 / 7) :
    let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let c : E → E → E := fun y xRef => y - η • gradient V xRef
    let Φ : E → E → ℝ → (E × E) → (E × E) := fun y xRef t z =>
      (c y xRef + Real.cos t • (z.1 - c y xRef) +
          (Real.sqrt η * Real.sin t) • z.2,
       (-Real.sin t / Real.sqrt η) • (z.1 - c y xRef) + Real.cos t • z.2)
    let S : E → (E × E) → (E × E) := fun xRef z =>
      (z.1, z.2 - (2 * inner ℝ z.2 (gradient V z.1 - gradient V xRef) /
        ‖gradient V z.1 - gradient V xRef‖ ^ 2) • (gradient V z.1 - gradient V xRef))
    let rate : E → (E × E) → ℝ := fun xRef z =>
      Real.sqrt η * max 0 (inner ℝ z.2 (gradient V z.1 - gradient V xRef))
    let pass : ℝ → E → E → ℝ × ℝ → ℝ × (E × E) × ℕ → ℝ × (E × E) × ℕ := fun L y xRef a s =>
      if s.1 < Real.pi then
        let u := min a.1 (Real.pi - s.1)
        let z := Φ y xRef u s.2.1
        if s.1 + u < Real.pi then
          (s.1 + u, if a.2 ≤ min 1 (rate xRef z / L) then S xRef z else z, s.2.2 + 1)
        else (s.1 + u, z, s.2.2)
      else s
    let loop : ℝ → E → E → (E × E) → (ℕ → ℝ × ℝ) → ℕ → ℝ × (E × E) × ℕ := fun L y xRef z₀ ω n =>
      Nat.rec (0, z₀, 0) (fun k s => pass L y xRef (ω k) s) n
    let capped : ℝ → E → E → (E × E) → (ℕ → ℝ × ℝ) → (E × E) × ℕ := fun L y xRef z₀ ω =>
      (loop L y xRef z₀ ω (sInf {n | Real.pi ≤ (loop L y xRef z₀ ω n).1})).2
    let Q : ℝ → Measure (ℕ → ℝ × ℝ) := fun L =>
      Measure.infinitePi fun _ : ℕ => (expMeasure L).prod (volume.restrict (Set.Icc 0 1))
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ : Measure E := stdGaussian E
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let π : Measure (E × E) := Measure.map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    let ρ : ℝ := 1 / 2 * Real.sqrt ((α : ℝ) * η * Real.log (Real.exp 1 / ((α : ℝ) * η)))
    (0 < ρ ∧ ρ ≤ 1 / 2) ∧ IsProbabilityMeasure μ ∧ IsProbabilityMeasure π ∧
    ∃ (ideal : E → E → E × E → (ℕ → ℝ) → E) (R : Kernel E E) (H : Kernel (E × E) E)
      (Kc : Kernel (E × E) (E × E)),
      IsMarkovKernel R ∧ IsMarkovKernel Kc ∧ (∀ y : E, R y = q y) ∧
      Measurable (fun a : ((E × E) × (E × E)) × (ℕ → ℝ) => ideal a.1.1.1 a.1.1.2 a.1.2 a.2) ∧
      (∀ y x : E, H (y, x) = Measure.map
        (fun w : (E × E) × (ℕ → ℝ) => ideal y w.1.1 (x, w.1.2) w.2) (((R y).prod γ).prod P)) ∧
      (∀ z : E × E, Kc z = (ENNReal.ofReal ρ • R ((2 : ℝ) • z.1 - z.2) +
        ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
          (Measure.dirac ((2 : ℝ) • z.1 - z.2))) ∧
      Kc ∘ₘ π = π ∧
      (∀ N : ℕ, 5100 / Real.sqrt ((α : ℝ) * η) *
          Real.sqrt (Real.log (Real.exp 1 / ((α : ℝ) * η))) ≤ N →
        ∀ ν : Measure (E × E), IsProbabilityMeasure ν → ν ≪ π → ∀ C : ℝ, 0 ≤ C →
          ∫⁻ z, ν.rnDeriv π z ^ 2 ∂π ≤ ENNReal.ofReal C → ∀ (j : ℕ) (s : Set E), MeasurableSet s →
            |((Kc ^ (j * N) : Kernel (E × E) (E × E)) ∘ₘ ν).fst.real s - μ.real s| ≤
              1 / 2 * Real.sqrt C * Real.exp (-(j : ℝ) / 2)) ∧
      ∀ ξ Δ L : ℝ, 0 < ξ → ξ < 1 / 2 → 1 ≤ Δ →
        4 * β * η * (Real.sqrt (finrank ℝ E * (4 * (Δ + Real.log (1 / ξ)))) +
          4 * (Δ + Real.log (1 / ξ))) ≤ L →
        0 < L ∧ IsProbabilityMeasure (Q L) ∧
        Measurable (fun a : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) =>
          capped L a.1.1.1 a.1.1.2 a.1.2 a.2) ∧
        (∀ y r : E, ∀ z₀ : E × E,
          ∫⁻ ω, ((capped L y r z₀ ω).2 : ℝ≥0∞) ∂Q L = ENNReal.ofReal (Real.pi * L)) ∧
        ∀ ν : Measure (E × E), IsProbabilityMeasure ν → ν ≪ π →
          ∫⁻ z, ν.rnDeriv π z ^ 2 ∂π ≤ ENNReal.ofReal (Real.exp Δ) →
          ∀ g : E × E → ℝ≥0∞, Measurable g → (∀ a, g a ≤ 1) →
            ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ ω, g ((capped L z.2 r (z.1, p) ω).1.1, z.2) ∂Q L ∂γ ∂R z.2 ∂ν ≤
              (∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, g (ideal z.2 r (z.1, p) w, z.2) ∂P ∂γ ∂R z.2 ∂ν) +
                ENNReal.ofReal ξ := by
  have hβη : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  intro P c Φ S rate pass loop capped Q q γ μ π ρ
  let ε : (ℕ → ℝ) → ℕ → ℝ≥0 := fun sample k => Real.toNNReal (sample k)
  let Λ : E → E → (E × E) → ℝ≥0 → ℝ := fun y xRef z t =>
    ∫ s in (0 : ℝ)..(t : ℝ), rate xRef (Φ y xRef s z)
  let τ : E → E → (E × E) → ℝ≥0 → WithTop ℝ≥0 := fun y xRef z e =>
    MeasureTheory.hittingAfter
      (fun t : ℝ≥0 => fun a : (E × E) × (E × E) × ℝ≥0 =>
        Λ a.1.1 a.1.2 a.2.1 t - (a.2.2 : ℝ))
      (Set.Ici (0 : ℝ)) 0 ((y, xRef), z, e)
  let next : E → E → ℝ≥0 → ((ℝ≥0 × (E × E)) ⊕ Unit) →
      ((ℝ≥0 × (E × E)) ⊕ Unit) := fun y xRef e r =>
    match r with
    | Sum.inr _ => Sum.inr ()
    | Sum.inl a =>
      if τ y xRef a.2 e = ⊤ then Sum.inr () else
        Sum.inl (a.1 + (τ y xRef a.2 e).untopD 0,
          S xRef (Φ y xRef (((τ y xRef a.2 e).untopD 0 : ℝ≥0) : ℝ) a.2))
  let record : E → E → (E × E) → (ℕ → ℝ≥0) → ℕ →
      ((ℝ≥0 × (E × E)) ⊕ Unit) := fun y xRef z₀ e n =>
    Nat.rec (Sum.inl (0, z₀)) (fun k r => next y xRef (e k) r) n
  let eventTime : E → E → (E × E) → (ℕ → ℝ≥0) → ℕ → WithTop ℝ≥0 :=
    fun y xRef z₀ e n => (record y xRef z₀ e n).elim
      (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤)
  let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
  let ideal : E → E → (E × E) → (ℕ → ℝ) → E × E := fun y xRef z₀ sample =>
    (record y xRef z₀ (ε sample)
      (sInf {n | (tπ : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1)})).elim
      (fun a => Φ y xRef (Real.pi - a.1) a.2) (fun _ => z₀)
  obtain ⟨hρ, hμ, hπ, Z, hZm, -, -, hZae, H, hHm, hHeq, Kc, hKm, hKeq, hdecay⟩ :=
    ChiSquareConvergence.actual_chi_square_convergence hα hαβ hV hH hη hsmall
  obtain ⟨-, hqprob, hidealm, hcapped, hcouple⟩ :=
    CappedHalfTurn.capped_half_turn hα hαβ hV hH hη hβη hsmall'
  obtain ⟨-, -, -, -, -, -, -, R, hR, hRq, -⟩ :=
    ActualOneStepDensity.actual_one_step_density hα hαβ hV hH hη hβη (1 / 2)
      (by norm_num) (by norm_num)
  obtain ⟨-, -, -, -, -, hmono, -⟩ :=
    ActualFiniteJumpRecursion.actual_fixed_reference_finite_jump_recursion hα hαβ hV hH hη hβη
  have hRq' (y : E) : R y = q y := hRq y
  have hP : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  have hidealM : Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ) =>
      (ideal a.1.1.1 a.1.1.2 a.1.2 a.2).1 := measurable_fst.comp hidealm
  -- The path of Theorem 3.5 at time `π` is the final state of Proposition 4.2.
  have hsame (y r : E) (z₀ : E × E) : ∀ᵐ w ∂P, Z y r z₀ tπ w = ideal y r z₀ w := by
    filter_upwards [hZae y r z₀] with w hw
    obtain ⟨n, a, h1, h2, h3, h4, -, h5⟩ := hw.1 tπ
    have hn : sInf {m | (tπ : WithTop ℝ≥0) < eventTime y r z₀ (ε w) (m + 1)} = n := by
      refine le_antisymm (Nat.sInf_le h2) (not_lt.1 fun hlt => ?_)
      have h6 := Nat.sInf_mem
        (s := {m | (tπ : WithTop ℝ≥0) < eventTime y r z₀ (ε w) (m + 1)}) ⟨n, h2⟩
      exact absurd (h6.trans_le ((hmono y r z₀ (ε w)).2 hlt)) (not_lt.2 h1)
    rw [h5]
    dsimp only [ideal]
    rw [hn]
    have h7 : record y r z₀ (ε w) n = Sum.inl a := h3
    rw [h7, NNReal.coe_sub h4]
    rfl
  refine ⟨hρ, hμ, hπ, fun y r z₀ w => (ideal y r z₀ w).1, R, H, Kc, hR, hKm, hRq', hidealM,
    fun y x => ?_, fun z => ?_, ?_, ?_, ?_⟩
  · refine (hHeq y x).trans ?_
    rw [hRq' y]
    refine Measure.map_congr ?_
    have hqy : IsProbabilityMeasure (q y) := hqprob y
    have hms : MeasurableSet {w : (E × E) × (ℕ → ℝ) |
        (Z y w.1.1 (x, w.1.2) tπ w.2).1 = (ideal y w.1.1 (x, w.1.2) w.2).1} :=
      measurableSet_eq_fun
        (measurable_fst.comp (hZm.comp (by fun_prop : Measurable fun w : (E × E) × (ℕ → ℝ) =>
          (((y, w.1.1), (x, w.1.2)), (tπ, w.2)))))
        (hidealM.comp (by fun_prop : Measurable fun w : (E × E) × (ℕ → ℝ) =>
          (((y, w.1.1), (x, w.1.2)), w.2)))
    refine (Measure.ae_prod_iff_ae_ae hms).2 (ae_of_all _ fun w => ?_)
    filter_upwards [hsame y w.1 (x, w.2)] with v hv
    rw [hv]
  · rw [hKeq z, hRq']
  · obtain ⟨N, hN⟩ := exists_nat_ge (5100 / Real.sqrt ((α : ℝ) * η) *
      Real.sqrt (Real.log (Real.exp 1 / ((α : ℝ) * η))))
    refine invariant_of_chi_square π Kc (N := N) fun n hn => ?_
    have h0 : (if π ≪ π then (∫⁻ z, π.rnDeriv π z ^ 2 ∂π) - 1 else ∞) = 0 := by
      rw [if_pos Measure.AbsolutelyContinuous.rfl]
      have h1 : ∫⁻ z, π.rnDeriv π z ^ 2 ∂π = 1 := by
        rw [lintegral_congr_ae (g := fun _ => 1)]
        · simp
        · filter_upwards [Measure.rnDeriv_self π] with z hz
          rw [hz, one_pow]
      rw [h1, tsub_self]
    have h := (hdecay n (hN.trans (by exact_mod_cast hn)) π hπ
      (by change (if π ≪ π then (∫⁻ z, π.rnDeriv π z ^ 2 ∂π) - 1 else ∞) < ∞
          rw [h0]; exact ENNReal.zero_lt_top) 1).1
    have h' : (if (Kc ^ n : Kernel (E × E) (E × E)) ∘ₘ π ≪ π then
        (∫⁻ z, ((Kc ^ n : Kernel (E × E) (E × E)) ∘ₘ π).rnDeriv π z ^ 2 ∂π) - 1 else ∞) ≤ 0 := by
      rw [one_mul] at h
      refine h.trans_eq ?_
      change _ * (if π ≪ π then (∫⁻ z, π.rnDeriv π z ^ 2 ∂π) - 1 else ∞) = 0
      rw [h0, mul_zero]
    split_ifs at h' with hac
    · exact ⟨hac, le_antisymm h' zero_le⟩
    · exact absurd h' (not_le.2 ENNReal.zero_lt_top)
  · intro N hN ν hν hac C hC hsq j s hs
    have hchi : (if ν ≪ π then (∫⁻ z, ν.rnDeriv π z ^ 2 ∂π) - 1 else ∞) ≤ ENNReal.ofReal C := by
      rw [if_pos hac]; exact tsub_le_self.trans hsq
    have h := (hdecay N hN ν hν (hchi.trans_lt ENNReal.ofReal_lt_top) j).2 s hs
    refine h.trans ?_
    have h1 : (if ν ≪ π then (∫⁻ z, ν.rnDeriv π z ^ 2 ∂π) - 1 else ∞).toReal ≤ C :=
      ENNReal.toReal_le_of_le_ofReal hC hchi
    have h2 := Real.sqrt_le_sqrt h1
    gcongr
  · intro ξ Δ L hξ hξ' hΔ hL
    obtain ⟨hL0, Γ, hΓm, hΓ, hclose⟩ := hcouple ξ Δ L hξ hξ' hΔ hL
    obtain ⟨hQ, hcm, hcost⟩ := hcapped L hL0
    refine ⟨hL0, hQ, hcm, fun y r z₀ => (hcost y r z₀).2, fun ν hν hac hsq g hg hg1 => ?_⟩
    have hD : (if ν ≪ π then ENNReal.log (∫⁻ z, ν.rnDeriv π z ^ 2 ∂π) else ⊤) ≤ (Δ : EReal) := by
      rw [if_pos hac]
      refine (ENNReal.log_monotone hsq).trans_eq ?_
      rw [ENNReal.log_ofReal_of_pos (Real.exp_pos _), Real.log_exp]
    have h := hclose ν hν hD
    have hcM : Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) =>
        (capped L a.1.1.1 a.1.1.2 a.1.2 a.2).1.1 := measurable_fst.comp (measurable_fst.comp hcm)
    have hpt (z : E × E) (r p : E) : ∫⁻ ω, g ((capped L z.2 r (z.1, p) ω).1.1, z.2) ∂Q L ≤
        (∫⁻ w, g ((ideal z.2 r (z.1, p) w).1, z.2) ∂P) +
          Γ ((z, r), p) {w | (ideal z.2 r (z.1, p) w.1).1 ≠ (capped L z.2 r (z.1, p) w.2).1.1} :=
      coupled_le (hΓ ((z, r), p)).1 (hΓ ((z, r), p)).2
        (hidealM.comp (by fun_prop : Measurable fun w : ℕ → ℝ => (((z.2, r), (z.1, p)), w)))
        (hcM.comp (by fun_prop : Measurable fun w : ℕ → ℝ × ℝ => (((z.2, r), (z.1, p)), w)))
        (g := fun x => g (x, z.2)) (hg.comp (by fun_prop)) fun x => hg1 _
    have hb : Measurable fun s : ((E × E) × E) × E =>
        ∫⁻ w, g ((ideal s.1.1.2 s.1.2 (s.1.1.1, s.2) w).1, s.1.1.2) ∂P := by
      have h1 : Measurable fun b : (((E × E) × E) × E) × (ℕ → ℝ) =>
          g ((ideal b.1.1.1.2 b.1.1.2 (b.1.1.1.1, b.1.2) b.2).1, b.1.1.1.2) :=
        hg.comp ((hidealM.comp (by fun_prop : Measurable fun b : (((E × E) × E) × E) × (ℕ → ℝ) =>
          (((b.1.1.1.2, b.1.1.2), (b.1.1.1.1, b.1.2)), b.2))).prodMk (by fun_prop))
      exact h1.lintegral_prod_right'
    refine (average R γ measurable_snd hb hpt).trans ?_
    gcongr
    simp only [hRq']
    exact h

/-! ### Data processing and test functions -/

/-- Data processing along a chain with the invariant law `π`: the second moment of the density does
not increase. -/
private theorem warm_steps {X : Type*} [MeasurableSpace X] {π : Measure X} [IsProbabilityMeasure π]
    (K : Kernel X X) [IsMarkovKernel K] (hK : K ∘ₘ π = π) {ν : Measure X} [IsProbabilityMeasure ν]
    {C : ℝ≥0∞} (hac : ν ≪ π) (hsq : ∫⁻ z, ν.rnDeriv π z ^ 2 ∂π ≤ C) (k : ℕ) :
    (K ^ k : Kernel X X) ∘ₘ ν ≪ π ∧
      ∫⁻ z, ((K ^ k : Kernel X X) ∘ₘ ν).rnDeriv π z ^ 2 ∂π ≤ C := by
  induction k with
  | zero =>
    rw [show (K ^ 0 : Kernel X X) ∘ₘ ν = ν from Measure.id_comp]
    exact ⟨hac, hsq⟩
  | succ k ih =>
    have hm := isMarkovKernel_pow K k
    have h : (K ^ (k + 1) : Kernel X X) ∘ₘ ν = K ∘ₘ ((K ^ k : Kernel X X) ∘ₘ ν) := by
      rw [pow_succ', Measure.comp_assoc]
      rfl
    obtain ⟨h1, h2⟩ :=
      (TechnicalLemmas.Probability.OrderTwoDataProcessing.order_two_data_processing
        ((K ^ k : Kernel X X) ∘ₘ ν) π K).1 ih.1
    rw [hK] at h1 h2
    rw [h]
    exact ⟨h1, h2.trans ih.2⟩

/-- Data processing for a measurable map. -/
private theorem warm_map {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y] {ν π : Measure X}
    [IsProbabilityMeasure ν] [IsProbabilityMeasure π] {C : ℝ≥0∞} (hac : ν ≪ π)
    (hsq : ∫⁻ z, ν.rnDeriv π z ^ 2 ∂π ≤ C) {f : X → Y} (hf : Measurable f) :
    ν.map f ≪ π.map f ∧ ∫⁻ y, (ν.map f).rnDeriv (π.map f) y ^ 2 ∂(π.map f) ≤ C := by
  obtain ⟨h1, h2⟩ := (TechnicalLemmas.Probability.OrderTwoDataProcessing.order_two_data_processing
    ν π (Kernel.deterministic f hf)).1 hac
  rw [Measure.deterministic_comp_eq_map, Measure.deterministic_comp_eq_map] at h1 h2
  exact ⟨h1, h2.trans hsq⟩

/-- (2.18), the direction used here: an independent factor does not change the warm-start bound. -/
private theorem warm_prod {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y] {ν π : Measure X}
    [IsProbabilityMeasure ν] [IsProbabilityMeasure π] (γ : Measure Y) [IsProbabilityMeasure γ]
    {C : ℝ≥0∞} (hac : ν ≪ π) (hsq : ∫⁻ z, ν.rnDeriv π z ^ 2 ∂π ≤ C) :
    ν.prod γ ≪ π.prod γ ∧
      ∫⁻ y, (ν.prod γ).rnDeriv (π.prod γ) y ^ 2 ∂(π.prod γ) ≤ C := by
  have e (ρ : Measure X) [IsProbabilityMeasure ρ] :
      (Kernel.id ×ₖ Kernel.const X γ) ∘ₘ ρ = ρ.prod γ := by
    rw [← Measure.compProd_eq_comp_prod, Measure.compProd_const]
  obtain ⟨h1, h2⟩ := (TechnicalLemmas.Probability.OrderTwoDataProcessing.order_two_data_processing
    ν π (Kernel.id ×ₖ Kernel.const X γ)).1 hac
  rw [e ν, e π] at h1 h2
  exact ⟨h1, h2.trans hsq⟩

/-- A bound on all events gives the same bound for test functions with values in `[0, 1]`. -/
private theorem test_le_of_event_le {X : Type*} [MeasurableSpace X] {ν J : Measure X}
    {δ : ℝ≥0∞} (h : ∀ s, MeasurableSet s → ν s ≤ J s + δ) {g : X → ℝ≥0∞} (hg : Measurable g)
    (hg1 : ∀ x, g x ≤ 1) : ∫⁻ x, g x ∂ν ≤ (∫⁻ x, g x ∂J) + δ := by
  have layer (ρ : Measure X) : ∫⁻ x, g x ∂ρ =
      ∫⁻ t in Set.Ioo (0 : ℝ) 1, ρ {x | t < (g x).toReal} := by
    have h1 := lintegral_eq_lintegral_meas_lt ρ (f := fun x => (g x).toReal)
      (ae_of_all _ fun x => ENNReal.toReal_nonneg) hg.ennreal_toReal.aemeasurable
    have h2 (x : X) : ENNReal.ofReal (g x).toReal = g x :=
      ENNReal.ofReal_toReal ((hg1 x).trans_lt ENNReal.one_lt_top).ne
    simp only [h2] at h1
    rw [h1, ← Set.Ioo_union_Ici_eq_Ioi (zero_lt_one' ℝ),
      lintegral_union measurableSet_Ici (Set.disjoint_left.2 fun t ht ht' => not_le.2 ht.2 ht')]
    have h3 : ∫⁻ t in Set.Ici (1 : ℝ), ρ {x | t < (g x).toReal} = 0 := by
      rw [setLIntegral_congr_fun (g := fun _ => 0) measurableSet_Ici]
      · simp
      · intro t ht
        have : {x | t < (g x).toReal} = ∅ := by
          ext x
          simp only [Set.mem_ofPred_eq, Set.mem_empty_iff_false, iff_false, not_lt]
          exact (ENNReal.toReal_mono ENNReal.one_ne_top (hg1 x)).trans (by simpa using ht)
        change ρ {x | t < (g x).toReal} = 0
        rw [this, measure_empty]
    rw [h3, add_zero]
  rw [layer ν, layer J]
  calc _ ≤ ∫⁻ t in Set.Ioo (0 : ℝ) 1, (J {x | t < (g x).toReal} + δ) :=
        lintegral_mono fun t => h _ (measurableSet_lt measurable_const hg.ennreal_toReal)
    _ = _ := by
        rw [lintegral_add_right _ measurable_const]
        simp

/-- A `χ²` divergence of at most `δ²` gives an error of at most `δ` on every event, by (2.17). -/
private theorem event_le_of_chi_square {X : Type*} [MeasurableSpace X] {ν J : Measure X}
    [IsProbabilityMeasure ν] [IsProbabilityMeasure J] {δ : ℝ} (hδ : 0 ≤ δ) (hac : ν ≪ J)
    (h : (∫⁻ x, ν.rnDeriv J x ^ 2 ∂J) - 1 ≤ ENNReal.ofReal (δ ^ 2)) (s : Set X)
    (hs : MeasurableSet s) : ν s ≤ J s + ENNReal.ofReal δ := by
  have hd := memLp_density J ν (h.trans_lt ENNReal.ofReal_lt_top)
  have h1 := (chi_square_eq J ν hac hd).2
  rw [h1] at h
  have h2 : ‖hd.toLp _ - Lp.const 2 J (1 : ℝ)‖ ≤ δ :=
    abs_le_of_sq_le_sq' ((ENNReal.ofReal_le_ofReal_iff (sq_nonneg δ)).1 h) hδ |>.2
  have h3 := (abs_le.1 (event_bound J ν hac hd s hs)).2
  have h4 : ν.real s ≤ J.real s + δ := by linarith
  rw [← ofReal_measureReal (μ := ν), ← ofReal_measureReal (μ := J),
    ← ENNReal.ofReal_add measureReal_nonneg hδ]
  exact ENNReal.ofReal_le_ofReal h4

/-- The comparison of the capped and the ideal half-turn, written for the start law before the
reflection. -/
private theorem reflect_start {E Ω₂ Ω₃ : Type*} [MeasurableSpace E] [MeasurableSpace Ω₂]
    [MeasurableSpace Ω₃] (R : Kernel E E) [IsMarkovKernel R] (γ : Measure E) [IsProbabilityMeasure γ]
    (Q : Measure Ω₂) [IsProbabilityMeasure Q] (P : Measure Ω₃) [IsProbabilityMeasure P]
    {flip : E × E → E} (hflip : Measurable flip) {cap : E → E → E × E → Ω₂ → E}
    (hcap : Measurable fun a : ((E × E) × (E × E)) × Ω₂ => cap a.1.1.1 a.1.1.2 a.1.2 a.2)
    {ideal : E → E → E × E → Ω₃ → E}
    (hideal : Measurable fun a : ((E × E) × (E × E)) × Ω₃ => ideal a.1.1.1 a.1.1.2 a.1.2 a.2)
    {ν : Measure (E × E)} {ξ : ℝ≥0∞} {g : E × E → ℝ≥0∞} (hg : Measurable g)
    (h : ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ ω, g (cap z.2 r (z.1, p) ω, z.2) ∂Q ∂γ ∂R z.2
        ∂(ν.map fun z => (z.1, flip z)) ≤
      (∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, g (ideal z.2 r (z.1, p) w, z.2) ∂P ∂γ ∂R z.2
        ∂(ν.map fun z => (z.1, flip z))) + ξ) :
    ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ ω, g (cap (flip z) r (z.1, p) ω, flip z) ∂Q ∂γ ∂R (flip z) ∂ν ≤
      (∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, g (ideal (flip z) r (z.1, p) w, flip z) ∂P ∂γ ∂R (flip z) ∂ν) + ξ := by
  have hm : Measurable fun z : E × E => (z.1, flip z) := measurable_fst.prodMk hflip
  have h1 : Measurable fun z : E × E =>
      ∫⁻ r, ∫⁻ p, ∫⁻ ω, g (cap z.2 r (z.1, p) ω, z.2) ∂Q ∂γ ∂R z.2 :=
    (measurable_turn γ Q measurable_snd hcap hg).lintegral_kernel_prod_right'
      (κ := R.comap Prod.snd measurable_snd)
  have h2 : Measurable fun z : E × E =>
      ∫⁻ r, ∫⁻ p, ∫⁻ ω, g (ideal z.2 r (z.1, p) ω, z.2) ∂P ∂γ ∂R z.2 :=
    (measurable_turn γ P measurable_snd hideal hg).lintegral_kernel_prod_right'
      (κ := R.comap Prod.snd measurable_snd)
  rw [lintegral_map h1 hm, lintegral_map h2 hm] at h
  exact h

/-! ### The whole run -/

/-- The implementable chain with abstract subroutines. A state is `(x, y, running)`. The prox solver,
called at `(flip (x, y), x)`, either fails or returns `hat`; it uses `index + 1` queries, or `Qp` queries
on failure. The approximate RGO returns `draw` and uses `rq` queries. The capped half-turn returns a
phase point and a number of queries. The bounds compare the program with the ideal chain `K`. -/
private theorem program_bounds {E Ω₁ Ω₂ Ω₃ : Type*} [MeasurableSpace E] [MeasurableSpace Ω₁]
    [MeasurableSpace Ω₂] [MeasurableSpace Ω₃] (R₁ : Measure Ω₁) [IsProbabilityMeasure R₁]
    (γ : Measure E) [IsProbabilityMeasure γ] (R₂ : Measure Ω₂) [IsProbabilityMeasure R₂]
    (P : Measure Ω₃) [IsProbabilityMeasure P] (q : Kernel E E) [IsMarkovKernel q]
    {flip : E × E → E} (hflip : Measurable flip)
    {draw : E → E → Ω₁ → E} (hdraw : Measurable fun a : (E × E) × Ω₁ => draw a.1.1 a.1.2 a.2)
    {rq : E → E → Ω₁ → ℕ} (hrq : Measurable fun a : (E × E) × Ω₁ => rq a.1.1 a.1.2 a.2)
    {cR : ℝ≥0∞} (hcR : ∀ y xh, ∫⁻ ω, (rq y xh ω : ℝ≥0∞) ∂R₁ ≤ cR)
    {capped : E → E → E × E → Ω₂ → (E × E) × ℕ}
    (hcapped : Measurable fun a : ((E × E) × (E × E)) × Ω₂ => capped a.1.1.1 a.1.1.2 a.1.2 a.2)
    {cC : ℝ≥0∞} (hcC : ∀ y r z₀, ∫⁻ ω, ((capped y r z₀ ω).2 : ℝ≥0∞) ∂R₂ ≤ cC)
    {ideal : E → E → E × E → Ω₃ → E}
    (hideal : Measurable fun a : ((E × E) × (E × E)) × Ω₃ => ideal a.1.1.1 a.1.1.2 a.1.2 a.2)
    {fails : E → E → Prop} [∀ y x, Decidable (fails y x)] (hfails : MeasurableSet {a : E × E | fails a.1 a.2})
    {hat : E → E → E} (hhat : Measurable fun a : E × E => hat a.1 a.2)
    {index : E → E → ℕ} (hindex : Measurable fun a : E × E => index a.1 a.2)
    {Qp : ℕ} (hQp : ∀ y x, ¬ fails y x → index y x + 1 ≤ Qp)
    {bad : Set (E × E)} (hbad : MeasurableSet bad) {q₀ : ℝ≥0∞}
    (hgood : ∀ z ∉ bad, ¬ fails (flip z) z.1 ∧ ((index (flip z) z.1 + 1 : ℕ) : ℝ≥0∞) ≤ q₀)
    {ρ : ℝ} (hρ0 : 0 ≤ ρ) (hρ1 : ρ ≤ 1) {δ₀ δ₁ ξ : ℝ≥0∞}
    (hδ₁ : ∀ z ∉ bad, ∀ g : E → ℝ≥0∞, Measurable g → (∀ x, g x ≤ 1) →
      ∫⁻ ω, g (draw (flip z) (hat (flip z) z.1) ω) ∂R₁ ≤ (∫⁻ x, g x ∂q (flip z)) + δ₁)
    (H : Kernel (E × E) E) (hH : ∀ y x : E, H (y, x) = Measure.map
      (fun w : (E × E) × Ω₃ => ideal y w.1.1 (x, w.1.2) w.2) (((q y).prod γ).prod P))
    (K : Kernel (E × E) (E × E)) [IsMarkovKernel K] (hK : ∀ z : E × E, K z =
      (ENNReal.ofReal ρ • q (flip z) + ENNReal.ofReal (1 - ρ) • H (flip z, z.1)).prod
        (Measure.dirac (flip z)))
    (ν : Measure (E × E)) [IsProbabilityMeasure ν] (T : ℕ)
    (hν : ∀ k < T, ((K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν) bad ≤ δ₀)
    (hξ : ∀ k < T, ∀ g : E × E → ℝ≥0∞, Measurable g → (∀ a, g a ≤ 1) →
      ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ ω, g ((capped (flip z) r (z.1, p) ω).1.1, flip z) ∂R₂ ∂γ ∂q (flip z)
          ∂((K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν) ≤
        (∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, g (ideal (flip z) r (z.1, p) w, flip z) ∂P ∂γ ∂q (flip z)
          ∂((K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν)) + ξ) :
    let step : E × E × Bool → Ω₁ × ℝ × E × Ω₂ → E × E × Bool := fun s w =>
      let y := flip (s.1, s.2.1)
      if s.2.2 = false ∨ fails y s.1 then (s.1, s.2.1, false) else
        let xt := draw y (hat y s.1) w.1
        if w.2.1 ≤ ρ then (xt, y, true) else ((capped y xt (s.1, w.2.2.1) w.2.2.2).1.1, y, true)
    let cost : E × E × Bool → Ω₁ × ℝ × E × Ω₂ → ℕ := fun s w =>
      let y := flip (s.1, s.2.1)
      if s.2.2 = false then 0 else if fails y s.1 then Qp else
        let xt := draw y (hat y s.1) w.1
        index y s.1 + 1 + rq y (hat y s.1) w.1 +
          if w.2.1 ≤ ρ then 0 else 1 + (capped y xt (s.1, w.2.2.1) w.2.2.2).2
    let noise : Measure (Ω₁ × ℝ × E × Ω₂) :=
      R₁.prod ((volume.restrict (Set.Icc (0 : ℝ) 1)).prod (γ.prod R₂))
    let state : E × E × Bool → (ℕ → Ω₁ × ℝ × E × Ω₂) → ℕ → E × E × Bool := fun s ω k =>
      Nat.rec s (fun i z => step z (ω i)) k
    IsProbabilityMeasure noise ∧
    (∀ k : ℕ, Measurable fun a : (E × E × Bool) × (ℕ → Ω₁ × ℝ × E × Ω₂) => state a.1 a.2 k) ∧
    Measurable (fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) => cost a.1 a.2) ∧
    (∀ g : E → ℝ≥0∞, Measurable g → (∀ x, g x ≤ 1) →
      ∫⁻ z, ∫⁻ ω, g (state (z.1, z.2, true) ω T).1 ∂Measure.infinitePi (fun _ : ℕ => noise) ∂ν ≤
        (∫⁻ z, g z.1 ∂((K ^ T : Kernel (E × E) (E × E)) ∘ₘ ν)) + T * (δ₀ + δ₁ + ξ)) ∧
    ∫⁻ z, ∫⁻ ω, ∑ k ∈ Finset.range T, (cost (state (z.1, z.2, true) ω k) (ω k) : ℝ≥0∞)
        ∂Measure.infinitePi (fun _ : ℕ => noise) ∂ν ≤
      T * ((q₀ + cR + (1 + cC)) + Qp * (δ₀ + T * (δ₀ + δ₁ + ξ))) := by
  intro step cost noise state
  have hU : IsProbabilityMeasure (volume.restrict (Set.Icc (0 : ℝ) 1)) := uniform_prob
  have hnoise : IsProbabilityMeasure noise := by dsimp only [noise]; infer_instance
  -- Measurability of the step and of the cost.
  have hy : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) => flip (a.1.1, a.1.2.1) :=
    hflip.comp (by fun_prop)
  have hyx : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) =>
      (flip (a.1.1, a.1.2.1), a.1.1) := hy.prodMk (by fun_prop)
  have hstop : MeasurableSet {a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) | a.1.2.2 = false} :=
    measurableSet_eq_fun (by fun_prop) measurable_const
  have hfail : MeasurableSet {a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) |
      fails (flip (a.1.1, a.1.2.1)) a.1.1} := hyx hfails
  have hcoin : MeasurableSet {a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) | a.2.2.1 ≤ ρ} :=
    measurableSet_le (by fun_prop) measurable_const
  have hhat' : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) =>
      ((flip (a.1.1, a.1.2.1), hat (flip (a.1.1, a.1.2.1)) a.1.1), a.2.1) :=
    (hy.prodMk (hhat.comp hyx)).prodMk (by fun_prop)
  have hxt : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) =>
      draw (flip (a.1.1, a.1.2.1)) (hat (flip (a.1.1, a.1.2.1)) a.1.1) a.2.1 := hdraw.comp hhat'
  have hturn : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) =>
      capped (flip (a.1.1, a.1.2.1))
        (draw (flip (a.1.1, a.1.2.1)) (hat (flip (a.1.1, a.1.2.1)) a.1.1) a.2.1)
        (a.1.1, a.2.2.2.1) a.2.2.2.2 :=
    hcapped.comp (((hy.prodMk hxt).prodMk (by fun_prop)).prodMk (by fun_prop))
  have hstep : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) => step a.1 a.2 :=
    Measurable.ite (hstop.union hfail) (by fun_prop) (Measurable.ite hcoin
      (hxt.prodMk (hy.prodMk measurable_const))
      ((measurable_fst.comp (measurable_fst.comp hturn)).prodMk (hy.prodMk measurable_const)))
  have hcost : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) => cost a.1 a.2 :=
    Measurable.ite hstop measurable_const (Measurable.ite hfail measurable_const
      ((((hindex.comp hyx).add_const 1).add (hrq.comp hhat')).add
        (Measurable.ite hcoin measurable_const ((measurable_snd.comp hturn).const_add 1))))
  have hcostE : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) => (cost a.1 a.2 : ℝ≥0∞) :=
    (measurable_of_countable fun n : ℕ => (n : ℝ≥0∞)).comp hcost
  let e : E × E → E × E × Bool := fun z => (z.1, z.2, true)
  have he : Measurable e := by fun_prop
  have hprob (k : ℕ) : IsProbabilityMeasure ((K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν) := by
    have := isMarkovKernel_pow K k
    infer_instance
  have hsucc (k : ℕ) : (K ^ (k + 1) : Kernel (E × E) (E × E)) ∘ₘ ν =
      K ∘ₘ ((K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν) := by
    rw [pow_succ', Measure.comp_assoc]
    rfl
  have hzero : (K ^ 0 : Kernel (E × E) (E × E)) ∘ₘ ν = ν := Measure.id_comp
  -- The error of one step.
  have hone (k : ℕ) (hk : k < T) (g : E × E × Bool → ℝ≥0∞) (hg : Measurable g) (hg1 : ∀ s, g s ≤ 1) :
      ∫⁻ z, ∫⁻ w, g (step (e z) w) ∂noise ∂((K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν) ≤
        (∫⁻ z, g (e z) ∂((K ^ (k + 1) : Kernel (E × E) (E × E)) ∘ₘ ν)) + (δ₀ + δ₁ + ξ) := by
    rw [hsucc k]
    have hk' := hprob k
    exact one_step_error R₁ γ R₂ P q hflip (cap := fun y r z₀ ω => (capped y r z₀ ω).1.1)
      (measurable_fst.comp (measurable_fst.comp hcapped)) hideal hρ0 hρ1 hbad
      (draw := fun z ω => draw (flip z) (hat (flip z) z.1) ω) (F := step) hstep
      (fun z hz w hw => by
        dsimp only [step]
        rw [if_neg (by simpa using (hgood z hz).1), if_pos hw])
      (fun z hz w hw => by
        dsimp only [step]
        rw [if_neg (by simpa using (hgood z hz).1), if_neg (not_le.2 hw)])
      hδ₁ H hH K hK _ (hν k hk) (hξ k hk) hg hg1
  -- The expected cost of one step, from an arbitrary state.
  have hmeanbound (s : E × E × Bool) : ∫⁻ w, (cost s w : ℝ≥0∞) ∂noise ≤
      (q₀ + cR + (1 + cC)) + Qp * bad.indicator 1 (s.1, s.2.1) := by
    by_cases hs : s.2.2 = false
    · have h0 (w : Ω₁ × ℝ × E × Ω₂) : cost s w = 0 := by dsimp only [cost]; rw [if_pos hs]
      simp [h0]
    by_cases hf : fails (flip (s.1, s.2.1)) s.1
    · have h0 (w : Ω₁ × ℝ × E × Ω₂) : cost s w = Qp := by
        dsimp only [cost]; rw [if_neg hs, if_pos hf]
      have hb : (s.1, s.2.1) ∈ bad := by
        by_contra h
        exact (hgood _ h).1 hf
      rw [Set.indicator_of_mem hb, Pi.one_apply, mul_one]
      simp only [h0, lintegral_const, measure_univ, mul_one]
      exact le_add_self
    · have h0 (w : Ω₁ × ℝ × E × Ω₂) : (cost s w : ℝ≥0∞) ≤
          ((index (flip (s.1, s.2.1)) s.1 + 1 : ℕ) : ℝ≥0∞) +
            (rq (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1 +
            (1 + ((capped (flip (s.1, s.2.1))
              (draw (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1)
                (s.1, w.2.2.1) w.2.2.2).2 : ℝ≥0∞))) := by
        dsimp only [cost]
        rw [if_neg hs, if_neg hf]
        split_ifs
        · push_cast
          rw [add_zero, ← add_assoc]
          exact le_self_add
        · push_cast
          exact (by ring : _ = _).le
      have hi : ((index (flip (s.1, s.2.1)) s.1 + 1 : ℕ) : ℝ≥0∞) ≤
          q₀ + Qp * bad.indicator 1 (s.1, s.2.1) := by
        by_cases hb : (s.1, s.2.1) ∈ bad
        · rw [Set.indicator_of_mem hb, Pi.one_apply, mul_one]
          exact le_trans (by exact_mod_cast hQp _ _ hf) le_add_self
        · exact (hgood _ hb).2.trans le_self_add
      have hm₁ : Measurable fun w : Ω₁ × ℝ × E × Ω₂ =>
          (rq (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1 : ℝ≥0∞) :=
        (measurable_of_countable fun n : ℕ => (n : ℝ≥0∞)).comp
          (hrq.comp (measurable_const.prodMk measurable_fst : Measurable fun w : Ω₁ × ℝ × E × Ω₂ =>
            ((flip (s.1, s.2.1), hat (flip (s.1, s.2.1)) s.1), w.1)))
      have hm₂ : Measurable fun w : Ω₁ × ℝ × E × Ω₂ => ((capped (flip (s.1, s.2.1))
              (draw (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1)
                (s.1, w.2.2.1) w.2.2.2).2 : ℝ≥0∞) :=
        (measurable_of_countable fun n : ℕ => (n : ℝ≥0∞)).comp
          (measurable_snd.comp (hturn.comp (measurable_const.prodMk measurable_id :
            Measurable fun w : Ω₁ × ℝ × E × Ω₂ => (s, w))))
      have h1 : ∫⁻ w, (rq (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1 : ℝ≥0∞) ∂noise ≤ cR := by
        dsimp only [noise]
        rw [lintegral_prod _ hm₁.aemeasurable]
        refine (lintegral_congr fun ω => ?_).trans_le (hcR (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1))
        simp
      have h2 : ∫⁻ w, ((capped (flip (s.1, s.2.1))
              (draw (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1)
                (s.1, w.2.2.1) w.2.2.2).2 : ℝ≥0∞) ∂noise ≤ cC := by
        dsimp only [noise]
        rw [lintegral_prod _ hm₂.aemeasurable]
        refine (lintegral_mono (g := fun _ => cC) fun ω => ?_).trans_eq (by simp)
        have hm₃ := hm₂.comp (measurable_const (a := ω) |>.prodMk measurable_id :
          Measurable fun b : ℝ × E × Ω₂ => (ω, b))
        refine (lintegral_prod _ hm₃.aemeasurable).trans_le ?_
        refine (lintegral_mono (g := fun _ => cC) fun u => ?_).trans_eq (by simp)
        have hm₄ := hm₃.comp (measurable_const (a := u) |>.prodMk measurable_id :
          Measurable fun b : E × Ω₂ => (u, b))
        refine (lintegral_prod _ hm₄.aemeasurable).trans_le ?_
        refine (lintegral_mono (g := fun _ => cC) fun p => ?_).trans_eq (by simp)
        exact hcC (flip (s.1, s.2.1)) (draw (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) ω) (s.1, p)
      calc _ ≤ _ := lintegral_mono h0
        _ = ((index (flip (s.1, s.2.1)) s.1 + 1 : ℕ) : ℝ≥0∞) +
            (∫⁻ w, (rq (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1 : ℝ≥0∞) ∂noise +
            (1 + ∫⁻ w, ((capped (flip (s.1, s.2.1))
              (draw (flip (s.1, s.2.1)) (hat (flip (s.1, s.2.1)) s.1) w.1)
                (s.1, w.2.2.1) w.2.2.2).2 : ℝ≥0∞) ∂noise)) := by
            rw [lintegral_add_left measurable_const, lintegral_add_left hm₁,
              lintegral_add_left measurable_const]
            simp
        _ ≤ (q₀ + Qp * bad.indicator 1 (s.1, s.2.1)) + (cR + (1 + cC)) := by gcongr
        _ = _ := by ring
  have hν0 : IsProbabilityMeasure ((fun k : ℕ => (K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν) 0) := hprob 0
  obtain ⟨hstate, herr, hmean⟩ :=
    TechnicalLemmas.Probability.RandomizedProgram.randomized_program_comparison noise hstep
      (cost := fun s w => (cost s w : ℝ≥0∞)) hcostE he
      (fun k : ℕ => (K ^ k : Kernel (E × E) (E × E)) ∘ₘ ν) (δ₀ + δ₁ + ξ) T hone
  refine ⟨hnoise, hstate, hcost, fun g hg hg1 => ?_, ?_⟩
  · have h := herr T le_rfl (fun s => g s.1) (hg.comp measurable_fst) fun s => hg1 _
    simp only [hzero] at h
    exact h
  · have hbm : Measurable fun s : E × E × Bool => bad.indicator (1 : E × E → ℝ≥0∞) (s.1, s.2.1) :=
      (measurable_one.indicator hbad).comp (by fun_prop)
    have h := hmean (q₀ + cR + (1 + cC)) Qp (fun s => bad.indicator 1 (s.1, s.2.1)) hbm
      (fun s => Set.indicator_le_self' (fun _ _ => zero_le) _) hmeanbound
    simp only [hzero] at h
    refine h.trans ?_
    calc _ ≤ ∑ _k ∈ Finset.range T,
          ((q₀ + cR + (1 + cC)) + Qp * (δ₀ + T * (δ₀ + δ₁ + ξ))) := by
          refine Finset.sum_le_sum fun k hk => ?_
          have hk' := Finset.mem_range.1 hk
          gcongr
          · exact (lintegral_indicator_one hbad).trans_le (hν k hk')
      _ = _ := by rw [Finset.sum_const, Finset.card_range, nsmul_eq_mul]

/-- A one-sided bound for all test functions gives a two-sided bound for events. -/
private theorem two_sided {Ω E : Type*} [MeasurableSpace Ω] [MeasurableSpace E] {P : Measure Ω}
    [IsProbabilityMeasure P] {ν : Measure E} [IsProbabilityMeasure ν] {X : Ω → E} (hX : Measurable X)
    {δ : ℝ} (hδ : 0 ≤ δ)
    (h : ∀ g : E → ℝ≥0∞, Measurable g → (∀ x, g x ≤ 1) →
      ∫⁻ ω, g (X ω) ∂P ≤ (∫⁻ x, g x ∂ν) + ENNReal.ofReal δ)
    {A : Set E} (hA : MeasurableSet A) : |P.real (X ⁻¹' A) - ν.real A| ≤ δ := by
  have key {B : Set E} (hB : MeasurableSet B) : P.real (X ⁻¹' B) ≤ ν.real B + δ := by
    have h1 := h (B.indicator 1) (measurable_one.indicator hB)
      (fun x => Set.indicator_le_self' (fun _ _ => zero_le) x)
    rw [lintegral_indicator_one hB, show (fun ω => B.indicator (1 : E → ℝ≥0∞) (X ω)) =
      (X ⁻¹' B).indicator 1 from rfl, lintegral_indicator_one (hX hB), ← ofReal_measureReal (μ := P),
      ← ofReal_measureReal (μ := ν), ← ENNReal.ofReal_add measureReal_nonneg hδ] at h1
    exact (ENNReal.ofReal_le_ofReal_iff (by positivity)).1 h1
  have h1 := key hA
  have h2 := key hA.compl
  rw [Set.preimage_compl, probReal_compl_eq_one_sub (hX hA), probReal_compl_eq_one_sub hA] at h2
  rw [abs_le]
  constructor <;> linarith

/-- Integrate over the start and the random inputs of a run. -/
private theorem run_lintegral {E W : Type*} [MeasurableSpace E] [MeasurableSpace W]
    (ζ : Measure (E × E)) [SFinite ζ] (I : Measure W) [SFinite I] {Ψ : E × E → E × E}
    (hΨ : Measurable Ψ) {f : (E × E × Bool) × W → ℝ≥0∞} (hf : Measurable f) :
    ∫⁻ ω, f (((Ψ ω.1).1, (Ψ ω.1).2, true), ω.2) ∂ζ.prod I =
      ∫⁻ z, ∫⁻ w, f ((z.1, z.2, true), w) ∂I ∂ζ.map Ψ := by
  have h1 : Measurable fun b : (E × E) × W => f ((b.1.1, b.1.2, true), b.2) := hf.comp (by fun_prop)
  rw [lintegral_map h1.lintegral_prod_right' hΨ]
  exact lintegral_prod _ (h1.comp ((hΨ.comp measurable_fst).prodMk measurable_snd)).aemeasurable

/-- The whole run with abstract subroutines: the law of the output and the expected number of queries. The
start is `(x₀, x₀ + √η z₀)`, and the reflected auxiliary point is `2 x - y`. -/
private theorem program_run {E Ω₁ Ω₂ Ω₃ : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] [MeasurableSpace Ω₁]
    [MeasurableSpace Ω₂] [MeasurableSpace Ω₃] (R : Measure Ω₁) [IsProbabilityMeasure R]
    (γ : Measure E) [IsProbabilityMeasure γ] (Q : Measure Ω₂) [IsProbabilityMeasure Q]
    (P₃ : Measure Ω₃) [IsProbabilityMeasure P₃] (q : Kernel E E) [IsMarkovKernel q] (η : ℝ)
    {draw : E → E → Ω₁ → E} (hdraw : Measurable fun a : (E × E) × Ω₁ => draw a.1.1 a.1.2 a.2)
    {drawCost : E → E → Ω₁ → ℕ}
    (hdrawCost : Measurable fun a : (E × E) × Ω₁ => drawCost a.1.1 a.1.2 a.2)
    {cR : ℝ≥0∞} (hcR : ∀ y xh, ∫⁻ ω, (drawCost y xh ω : ℝ≥0∞) ∂R ≤ cR)
    {halfTurn : E → E → E × E → Ω₂ → (E × E) × ℕ}
    (hhalf : Measurable fun a : ((E × E) × (E × E)) × Ω₂ => halfTurn a.1.1.1 a.1.1.2 a.1.2 a.2)
    {cC : ℝ≥0∞} (hcC : ∀ y r z₀, ∫⁻ ω, ((halfTurn y r z₀ ω).2 : ℝ≥0∞) ∂Q ≤ cC)
    {ideal : E → E → E × E → Ω₃ → E}
    (hideal : Measurable fun a : ((E × E) × (E × E)) × Ω₃ => ideal a.1.1.1 a.1.1.2 a.1.2 a.2)
    {fails : E → E → Prop} [∀ y x, Decidable (fails y x)]
    (hfails : MeasurableSet {a : E × E | fails a.1 a.2})
    {prox : E → E → E} (hprox : Measurable fun a : E × E => prox a.1 a.2)
    {stop : E → E → ℕ} (hstop : Measurable fun a : E × E => stop a.1 a.2)
    {Qprox : ℕ} (hbudget : ∀ y x, ¬ fails y x → stop y x + 1 ≤ Qprox)
    {bad : Set (E × E)} (hbad : MeasurableSet bad) {q₀ : ℝ≥0∞}
    (hgood : ∀ z ∉ bad, ¬ fails ((2 : ℝ) • z.1 - z.2) z.1 ∧
      ((stop ((2 : ℝ) • z.1 - z.2) z.1 + 1 : ℕ) : ℝ≥0∞) ≤ q₀)
    {ρ : ℝ} (hρ0 : 0 ≤ ρ) (hρ1 : ρ ≤ 1) {δ e : ℝ} (hδ : 0 ≤ δ)
    (horacle : ∀ z ∉ bad, ∀ g : E → ℝ≥0∞, Measurable g → (∀ x, g x ≤ 1) →
      ∫⁻ ω, g (draw ((2 : ℝ) • z.1 - z.2) (prox ((2 : ℝ) • z.1 - z.2) z.1) ω) ∂R ≤
        (∫⁻ x, g x ∂q ((2 : ℝ) • z.1 - z.2)) + ENNReal.ofReal δ)
    (H : Kernel (E × E) E) (hH : ∀ y x : E, H (y, x) = Measure.map
      (fun w : (E × E) × Ω₃ => ideal y w.1.1 (x, w.1.2) w.2) (((q y).prod γ).prod P₃))
    (K : Kernel (E × E) (E × E)) [IsMarkovKernel K] (hK : ∀ z : E × E, K z =
      (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
        ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
          (Measure.dirac ((2 : ℝ) • z.1 - z.2)))
    (μ₀ μ : Measure E) [IsProbabilityMeasure μ₀] (T : ℕ)
    (hν : ∀ k < T, ((K ^ k : Kernel (E × E) (E × E)) ∘ₘ
      (μ₀.prod γ).map fun z => (z.1, z.1 + Real.sqrt η • z.2)) bad ≤ ENNReal.ofReal δ)
    (hξ : ∀ k < T, ∀ g : E × E → ℝ≥0∞, Measurable g → (∀ a, g a ≤ 1) →
      ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ ω, g ((halfTurn ((2 : ℝ) • z.1 - z.2) r (z.1, p) ω).1.1,
            (2 : ℝ) • z.1 - z.2) ∂Q ∂γ ∂q ((2 : ℝ) • z.1 - z.2)
          ∂((K ^ k : Kernel (E × E) (E × E)) ∘ₘ
            (μ₀.prod γ).map fun z => (z.1, z.1 + Real.sqrt η • z.2)) ≤
        (∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, g (ideal ((2 : ℝ) • z.1 - z.2) r (z.1, p) w,
            (2 : ℝ) • z.1 - z.2) ∂P₃ ∂γ ∂q ((2 : ℝ) • z.1 - z.2)
          ∂((K ^ k : Kernel (E × E) (E × E)) ∘ₘ
            (μ₀.prod γ).map fun z => (z.1, z.1 + Real.sqrt η • z.2))) + ENNReal.ofReal δ)
    (hdecay : ∀ A : Set E, MeasurableSet A → |((K ^ T : Kernel (E × E) (E × E)) ∘ₘ
      (μ₀.prod γ).map fun z => (z.1, z.1 + Real.sqrt η • z.2)).fst.real A - μ.real A| ≤ e) :
    let step : E × E × Bool → Ω₁ × ℝ × E × Ω₂ → E × E × Bool := fun s w =>
      let y := (2 : ℝ) • s.1 - s.2.1
      if s.2.2 = false ∨ fails y s.1 then (s.1, s.2.1, false) else
        let xt := draw y (prox y s.1) w.1
        if w.2.1 ≤ ρ then (xt, y, true) else ((halfTurn y xt (s.1, w.2.2.1) w.2.2.2).1.1, y, true)
    let cost : E × E × Bool → Ω₁ × ℝ × E × Ω₂ → ℕ := fun s w =>
      let y := (2 : ℝ) • s.1 - s.2.1
      if s.2.2 = false then 0 else if fails y s.1 then Qprox else
        let xt := draw y (prox y s.1) w.1
        stop y s.1 + 1 + drawCost y (prox y s.1) w.1 +
          if w.2.1 ≤ ρ then 0 else 1 + (halfTurn y xt (s.1, w.2.2.1) w.2.2.2).2
    let noise : Measure (Ω₁ × ℝ × E × Ω₂) :=
      R.prod ((volume.restrict (Set.Icc (0 : ℝ) 1)).prod (γ.prod Q))
    let P := (μ₀.prod γ).prod (Measure.infinitePi (fun _ : ℕ => noise))
    let state : (E × E) × (ℕ → Ω₁ × ℝ × E × Ω₂) → ℕ → E × E × Bool := fun ω k =>
      Nat.rec (ω.1.1, ω.1.1 + Real.sqrt η • ω.1.2, true) (fun i s => step s (ω.2 i)) k
    let output : (E × E) × (ℕ → Ω₁ × ℝ × E × Ω₂) → E := fun ω => (state ω T).1
    let queries : (E × E) × (ℕ → Ω₁ × ℝ × E × Ω₂) → ℕ :=
      fun ω => ∑ k ∈ Finset.range T, cost (state ω k) (ω.2 k)
    IsProbabilityMeasure P ∧ Measurable output ∧ Measurable queries ∧
    (∀ A : Set E, MeasurableSet A → |P.real (output ⁻¹' A) - μ.real A| ≤ T * (3 * δ) + e) ∧
    ∫⁻ ω, (queries ω : ℝ≥0∞) ∂P ≤ T * ((q₀ + cR + (1 + cC)) + Qprox * (ENNReal.ofReal δ +
      T * (ENNReal.ofReal δ + ENNReal.ofReal δ + ENNReal.ofReal δ))) := by
  intro step cost noise P state output queries
  let flip : E × E → E := fun z => (2 : ℝ) • z.1 - z.2
  have hflip : Measurable flip := by fun_prop
  let Ψ : E × E → E × E := fun z => (z.1, z.1 + Real.sqrt η • z.2)
  have hΨ : Measurable Ψ := by fun_prop
  have hν₀ : IsProbabilityMeasure ((μ₀.prod γ).map Ψ) := Measure.isProbabilityMeasure_map hΨ.aemeasurable
  obtain ⟨hnoise, hstateM, hcostM, hlaw, hmean⟩ :=
    program_bounds R γ Q P₃ q hflip hdraw hdrawCost hcR hhalf hcC hideal hfails hprox hstop hbudget hbad
      hgood hρ0 hρ1 horacle H hH K hK ((μ₀.prod γ).map Ψ) T hν hξ
  have hnoise' : IsProbabilityMeasure noise := hnoise
  have hP : IsProbabilityMeasure P := by dsimp only [P]; infer_instance
  -- The state after `k` steps, as a function of the start and of the inputs.
  let run : (E × E × Bool) × (ℕ → Ω₁ × ℝ × E × Ω₂) → ℕ → E × E × Bool := fun b k =>
    Nat.rec b.1 (fun i s => step s (b.2 i)) k
  have hrunM (k : ℕ) : Measurable fun b => run b k := hstateM k
  have hcostM' : Measurable fun a : (E × E × Bool) × (Ω₁ × ℝ × E × Ω₂) => cost a.1 a.2 := hcostM
  have hstart : Measurable fun ω : (E × E) × (ℕ → Ω₁ × ℝ × E × Ω₂) =>
      ((((Ψ ω.1).1, (Ψ ω.1).2, true), ω.2) : (E × E × Bool) × (ℕ → Ω₁ × ℝ × E × Ω₂)) := by fun_prop
  have hstate (ω : (E × E) × (ℕ → Ω₁ × ℝ × E × Ω₂)) (k : ℕ) :
      state ω k = run (((Ψ ω.1).1, (Ψ ω.1).2, true), ω.2) k := rfl
  have hstateM' (k : ℕ) : Measurable fun ω => state ω k := (hrunM k).comp hstart
  have hout : Measurable output := measurable_fst.comp (hstateM' T)
  have hque : Measurable queries := Finset.measurable_fun_sum (Finset.range T) fun k _ =>
    hcostM'.comp ((hstateM' k).prodMk ((measurable_pi_apply k).comp measurable_snd))
  refine ⟨hP, hout, hque, fun A hA => ?_, ?_⟩
  · -- The output of the program against the output of the ideal chain.
    have hT : IsProbabilityMeasure ((K ^ T : Kernel (E × E) (E × E)) ∘ₘ (μ₀.prod γ).map Ψ) := by
      have := isMarkovKernel_pow K T
      infer_instance
    have hδ' : (0 : ℝ) ≤ T * (3 * δ) := by positivity
    have hcast : (T : ℝ≥0∞) * (ENNReal.ofReal δ + ENNReal.ofReal δ + ENNReal.ofReal δ) =
        ENNReal.ofReal (T * (3 * δ)) := by
      rw [ENNReal.ofReal_mul (Nat.cast_nonneg T), ENNReal.ofReal_natCast,
        ← ENNReal.ofReal_add hδ hδ, ← ENNReal.ofReal_add (by positivity) hδ]
      congr 2
      ring
    have hupper (g : E → ℝ≥0∞) (hg : Measurable g) (hg1 : ∀ x, g x ≤ 1) :
        ∫⁻ ω, g (output ω) ∂P ≤
          (∫⁻ x, g x ∂((K ^ T : Kernel (E × E) (E × E)) ∘ₘ (μ₀.prod γ).map Ψ).fst) +
            ENNReal.ofReal (T * (3 * δ)) := by
      have h1 : Measurable fun b => g (run b T).1 := hg.comp (measurable_fst.comp (hrunM T))
      have h2 : ∫⁻ z, g z.1 ∂((K ^ T : Kernel (E × E) (E × E)) ∘ₘ (μ₀.prod γ).map Ψ) =
          ∫⁻ x, g x ∂((K ^ T : Kernel (E × E) (E × E)) ∘ₘ (μ₀.prod γ).map Ψ).fst :=
        (lintegral_map hg measurable_fst).symm
      rw [← hcast, ← h2]
      exact (run_lintegral (μ₀.prod γ) (Measure.infinitePi (fun _ : ℕ => noise)) hΨ h1).trans_le
        (hlaw g hg hg1)
    have h1 := two_sided hout hδ' hupper hA
    calc _ = |(P.real (output ⁻¹' A) -
            ((K ^ T : Kernel (E × E) (E × E)) ∘ₘ (μ₀.prod γ).map Ψ).fst.real A) +
          (((K ^ T : Kernel (E × E) (E × E)) ∘ₘ (μ₀.prod γ).map Ψ).fst.real A - μ.real A)| := by
          rw [sub_add_sub_cancel]
      _ ≤ _ := (abs_add_le _ _).trans (add_le_add h1 (hdecay A hA))
  · have h1 : Measurable fun b : (E × E × Bool) × (ℕ → Ω₁ × ℝ × E × Ω₂) =>
        ∑ k ∈ Finset.range T, (cost (run b k) (b.2 k) : ℝ≥0∞) :=
      Finset.measurable_fun_sum (Finset.range T) fun k _ =>
        (measurable_of_countable fun n : ℕ => (n : ℝ≥0∞)).comp
          (hcostM'.comp ((hrunM k).prodMk ((measurable_pi_apply k).comp measurable_snd)))
    have h2 (ω : (E × E) × (ℕ → Ω₁ × ℝ × E × Ω₂)) : (queries ω : ℝ≥0∞) =
        ∑ k ∈ Finset.range T, (cost (run (((Ψ ω.1).1, (Ψ ω.1).2, true), ω.2) k) (ω.2 k) : ℝ≥0∞) :=
      Nat.cast_sum _ _
    rw [lintegral_congr h2]
    exact (run_lintegral (μ₀.prod γ) (Measure.infinitePi (fun _ : ℕ => noise)) hΨ h1).trans_le hmean

/-- The level `u` of (4.16) makes the failure probability at most `a²` after a change of measure. -/
private theorem failure_level {Δ a : ℝ} (ha : 0 < a) :
    (ENNReal.ofReal (Real.exp Δ) *
      ENNReal.ofReal (2 * Real.exp (-(Δ + 4 * Real.log (1 / a) + Real.log 2)))) ^ (1 / 2 : ℝ) =
        ENNReal.ofReal (a ^ 2) := by
  have h4 : Real.exp (4 * Real.log a) = a ^ 4 := by
    rw [show (4 : ℝ) * Real.log a = Real.log (a ^ 4) by rw [Real.log_pow]; norm_num,
      Real.exp_log (by positivity)]
  have h : Real.exp Δ * (2 * Real.exp (-(Δ + 4 * Real.log (1 / a) + Real.log 2))) = (a ^ 2) ^ 2 := by
    rw [one_div, Real.log_inv,
      show -(Δ + 4 * -Real.log a + Real.log 2) = -Δ + 4 * Real.log a + -Real.log 2 by ring,
      Real.exp_add, Real.exp_add, h4, Real.exp_neg, Real.exp_neg, Real.exp_log two_pos]
    field_simp
  rw [← ENNReal.ofReal_mul (Real.exp_pos _).le, h,
    ENNReal.ofReal_rpow_of_nonneg (by positivity) (by norm_num), ← Real.sqrt_eq_rpow,
    Real.sqrt_sq (by positivity)]

/-- The total cost of `T` steps, as a real number. -/
private theorem cost_cast (T Q : ℕ) {A B C D : ℝ} (hA : 0 ≤ A) (hB : 0 ≤ B) (hC : 0 ≤ C) (hD : 0 ≤ D) :
    (T : ℝ≥0∞) * ((ENNReal.ofReal A + ENNReal.ofReal B + (1 + ENNReal.ofReal C)) +
      Q * (ENNReal.ofReal D + T * (ENNReal.ofReal D + ENNReal.ofReal D + ENNReal.ofReal D))) =
        ENNReal.ofReal (T * (A + B + (1 + C) + Q * (D * (1 + 3 * T)))) := by
  rw [show D * (1 + 3 * (T : ℝ)) = D + T * (D + D + D) by ring,
    ENNReal.ofReal_mul (Nat.cast_nonneg T), ENNReal.ofReal_natCast,
    ENNReal.ofReal_add (by positivity) (by positivity), ENNReal.ofReal_add (by positivity) (by positivity),
    ENNReal.ofReal_add hA hB, ENNReal.ofReal_add zero_le_one hC, ENNReal.ofReal_one,
    ENNReal.ofReal_mul (Nat.cast_nonneg Q), ENNReal.ofReal_natCast,
    ENNReal.ofReal_add hD (by positivity), ENNReal.ofReal_mul (Nat.cast_nonneg T), ENNReal.ofReal_natCast,
    ENNReal.ofReal_add (by positivity) hD, ENNReal.ofReal_add hD hD]

set_option maxHeartbeats 3200000 in
set_option maxRecDepth 12000 in
open Classical in
/-- **Theorem 4.3 of arXiv:2609.06905v1.** The universal constants are `K = 10⁵` and `c = 10⁻⁶`.

The program is the algorithm "Implementable Proximal BPS". The numbers `ℓ` and `cap` are (4.8), `ρ` is
(3.12), `N` is the smallest integer in (3.13), and `T` and `Qprox` are (4.9). `prox` and `fails` describe the
call `FirstOrderProx(x, y, Qprox)`, `draw` is the sampler of Theorem 4.1, and `halfTurn` is the capped
half-turn of Section 4.2. A state is `(x, y, running)`; a failure of the proximal solver freezes the
position. The run starts from `X₀ ~ μ₀` and `Y₀ = X₀ + √η Z₀`. -/
theorem implementable_proximal_bps
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] [Nontrivial E]
    {V : E → ℝ} {α β : ℝ≥0} {η Δ ε : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) (hΔ : 1 ≤ Δ) (hε : 0 < ε) (hε' : ε < 1 / 4)
    (μ₀ : Measure E) [IsProbabilityMeasure μ₀] :
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let γ : Measure E := stdGaussian E
    let D₂ : Measure E → Measure E → EReal := fun ν ν' =>
      if ν ≪ ν' then ENNReal.log (∫⁻ x, ν.rnDeriv ν' x ^ 2 ∂ν') else ⊤
    -- Constants and parameters.
    let K : ℝ := 10 ^ 5
    let c : ℝ := 1 / 10 ^ 6
    let d : ℝ := finrank ℝ E
    let κ : ℝ := β / α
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
    D₂ μ₀ μ ≤ (Δ : EReal) → β * η * (Real.sqrt (d * ℓ) + ℓ) ≤ c →
    IsProbabilityMeasure μ ∧ IsProbabilityMeasure P ∧ Measurable output ∧ Measurable queries ∧
    (∀ y xh : E, ∀ᵐ ω ∂R, ∃ n : ℕ, accept y xh (ω n)) ∧
    (∀ y r : E, ∀ z₀ : E × E, ∀ᵐ ω ∂Q, ∃ n : ℕ, (loop y r z₀ ω n).1 = Real.pi) ∧
    (∀ A : Set E, MeasurableSet A → |P.real (output ⁻¹' A) - μ.real A| ≤ ε) ∧
    ∫⁻ ω, (queries ω : ℝ≥0∞) ∂P ≤ ENNReal.ofReal (K / Real.sqrt (α * η) *
      Real.sqrt (Real.log (Real.exp 1 / (α * η))) * (Δ + Real.log (4 / ε)) *
        (Qprox + β * η * (Real.sqrt (d * ℓ) + ℓ))) := by
  intro μ γ D₂ K c d κ ℓ cap ρ N T Qprox centre residual descent fails stop prox attempt arc velocity
    factor accept first draw drawCost Φ S rate pass loop halfTurn step cost R Q noise P state output
    queries hwarm hsmall
  have hαβ' : (α : ℝ) ≤ β := by exact_mod_cast hαβ
  have hd1 : (1 : ℝ) ≤ d := by
    have h : 1 ≤ finrank ℝ E := finrank_pos
    change (1 : ℝ) ≤ (finrank ℝ E : ℝ)
    exact_mod_cast h
  -- The inequalities between the parameters.
  let j : ℕ := ⌈K * (Δ + Real.log (4 / ε))⌉₊
  let a : ℝ := ε / (6 * T)
  let u : ℝ := Δ + 4 * Real.log (1 / a) + Real.log 2
  let r : ℝ := 2 * Real.sqrt κ * (1 + Real.sqrt (2 * u / d))
  obtain ⟨⟨hβη', hβηd⟩, ⟨ha0, ha2⟩, hu0, -, hRGO, hcap, hQ, herror, hcosts⟩ :
      (β * η ≤ 1 / 64 ∧ β * η * Real.sqrt d ≤ 1 / 7) ∧ (0 < a ∧ a ^ 2 < 1 / 2) ∧ 0 ≤ u ∧ 1 ≤ ℓ ∧
      256 * β * (Real.sqrt (d * Real.log (1 / a ^ 2)) + Real.log (1 / a ^ 2)) ≤ η⁻¹ ∧
      4 * β * η * (Real.sqrt (d * (4 * (Δ + Real.log (1 / a ^ 2)))) +
        4 * (Δ + Real.log (1 / a ^ 2))) ≤ cap ∧
      2 * (1 + Real.log (1 + r)) ≤ Qprox ∧
      T * (3 * a ^ 2) + 1 / 2 * Real.exp (Δ / 2) * Real.exp (-(j : ℝ) / 2) ≤ ε ∧
      T * (2 * (1 + Real.log (1 + r)) + (1 + 2 * Real.exp 2) + (1 + Real.pi * cap) +
        Qprox * (a ^ 2 * (1 + 3 * T))) ≤ K / Real.sqrt (α * η) *
          Real.sqrt (Real.log (Real.exp 1 / (α * η))) * (Δ + Real.log (4 / ε)) *
            (Qprox + β * η * (Real.sqrt (d * ℓ) + ℓ)) :=
    parameters hα hαβ' hη hβη hd1 hΔ hε hε' hsmall
  have ha2' : 0 < a ^ 2 := by positivity
  -- The ideal chain of Theorem 3.5, the subroutines, and the failure probability.
  obtain ⟨hρ, hμ, hπ, ideal, Rk, H, Kc, hRk, hKc, hRq, hideal, hHeq, hKeq, hinv, hdecay, hchain⟩ :=
    ideal_chain hα hαβ hV hH hη hβη' hβηd
  obtain ⟨hcap0, hQprob, hturnM, hturnCost, hclose⟩ := hchain (a ^ 2) Δ cap ha2' ha2 hΔ hcap
  obtain ⟨-, -, -, hloops, -⟩ := CappedHalfTurn.capped_half_turn hα hαβ hV hH hη hβη hβηd
  obtain ⟨hRprob, hdrawM, hdrawCostM, hdrawCost, hdrawLaw⟩ :=
    RestrictedGaussianOracle.restricted_gaussian_oracle hα hαβ hV hH hη
  obtain ⟨-, -, hstop, hstopM, hproxM⟩ := FirstOrderProx.first_order_prox hα hαβ hV hH hη hβη
  have hstop₁ (y x : E) : residual y ((descent y)^[stop y x] x) ≤ Real.sqrt (d * η) := (hstop y x).1
  have hstop₂ (y x : E) : (stop y x : ℝ) + 1 ≤
      2 * (1 + Real.log (1 + residual y x / Real.sqrt (d * η))) := (hstop y x).2
  let flip : E × E → E := fun z => (2 : ℝ) • z.1 - z.2
  have hflip : Measurable flip := by fun_prop
  let refl : E × E → E × E := fun z => (z.1, flip z)
  have hrefl : Measurable refl := measurable_fst.prodMk hflip
  have hgrad : Measurable (gradient V) :=
    (TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))).measurable
  -- The start law, and the warm-start bound along the ideal chain.
  let Ψ : E × E → E × E := fun z => (z.1, z.1 + Real.sqrt η • z.2)
  have hΨ : Measurable Ψ := by fun_prop
  let π : Measure (E × E) := (μ.prod γ).map Ψ
  let ν₀ : Measure (E × E) := (μ₀.prod γ).map Ψ
  have hν₀ : IsProbabilityMeasure ν₀ := Measure.isProbabilityMeasure_map hΨ.aemeasurable
  have hwarm' : μ₀ ≪ μ ∧ ∫⁻ x, μ₀.rnDeriv μ x ^ 2 ∂μ ≤ ENNReal.ofReal (Real.exp Δ) := by
    dsimp only [D₂] at hwarm
    split_ifs at hwarm with h
    · refine ⟨h, ?_⟩
      rw [← EReal.exp_coe, ← ENNReal.exp_log (∫⁻ x, μ₀.rnDeriv μ x ^ 2 ∂μ)]
      exact EReal.exp_monotone hwarm
    · exact absurd hwarm (not_le.2 (EReal.coe_lt_top Δ))
  obtain ⟨hac₁, hsq₁⟩ := warm_prod γ hwarm'.1 hwarm'.2
  obtain ⟨hac₀, hsq₀⟩ : ν₀ ≪ π ∧ ∫⁻ z, ν₀.rnDeriv π z ^ 2 ∂π ≤ ENNReal.ofReal (Real.exp Δ) :=
    warm_map hac₁ hsq₁ hΨ
  have hreflπ : π.map refl = π := (GaussianReflection.reflection_preserves_augmentation μ η hη).2
  have hprobk (k : ℕ) : IsProbabilityMeasure ((Kc ^ k : Kernel (E × E) (E × E)) ∘ₘ ν₀) := by
    have := isMarkovKernel_pow Kc k
    infer_instance
  have hplus (k : ℕ) : ((Kc ^ k : Kernel (E × E) (E × E)) ∘ₘ ν₀).map refl ≪ π ∧
      ∫⁻ z, (((Kc ^ k : Kernel (E × E) (E × E)) ∘ₘ ν₀).map refl).rnDeriv π z ^ 2 ∂π ≤
        ENNReal.ofReal (Real.exp Δ) := by
    obtain ⟨h1, h2⟩ := warm_steps Kc hinv hac₀ hsq₀ k
    have h := warm_map h1 h2 hrefl
    rwa [hreflπ] at h
  have hplusProb (k : ℕ) : IsProbabilityMeasure (((Kc ^ k : Kernel (E × E) (E × E)) ∘ₘ ν₀).map refl) :=
    Measure.isProbabilityMeasure_map hrefl.aemeasurable
  let bad' : Set (E × E) :=
    {z | Real.sqrt (d * η) * r < ‖z.2 - η • gradient V z.1 - z.1‖}
  have hbad' : MeasurableSet bad' := measurableSet_lt measurable_const (by fun_prop)
  let bad : Set (E × E) := refl ⁻¹' bad'
  have hbad : MeasurableSet bad := hrefl hbad'
  have htail : π bad' ≤ ENNReal.ofReal (2 * Real.exp (-u)) :=
    residual_tail hα hαβ hV hH hη hβη hu0
  have hbadk (k : ℕ) : ((Kc ^ k : Kernel (E × E) (E × E)) ∘ₘ ν₀) bad ≤ ENNReal.ofReal (a ^ 2) := by
    have h1 := hplusProb k
    have h := change_start (hplus k).1 (measurable_one.indicator hbad')
      (fun z => Set.indicator_le_self' (fun _ _ => zero_le) z) (hplus k).2
      ((lintegral_indicator_one hbad').trans_le htail)
    rw [lintegral_indicator_one hbad', Measure.map_apply hrefl hbad'] at h
    exact h.trans_eq (failure_level ha0)
  -- The proximal solver fails exactly if its stopping index reaches the budget.
  have hfails_iff (y x : E) : fails y x ↔ Qprox ≤ stop y x := by
    constructor
    · intro h
      by_contra hlt
      exact absurd (hstop₁ y x) (not_le.2 (h _ (not_le.1 hlt)))
    · intro h n hn
      exact not_le.1 (Nat.notMem_of_lt_sInf (hn.trans_le h))
  have hstopM' : Measurable fun a : E × E => stop a.1 a.2 := hstopM
  have hfailsM : MeasurableSet {a : E × E | fails a.1 a.2} := by
    simp only [hfails_iff]
    exact measurableSet_le measurable_const hstopM'
  have hbudget (y x : E) (h : ¬ fails y x) : stop y x + 1 ≤ Qprox := by
    rw [hfails_iff, not_le] at h
    exact h
  have hsη : 0 < Real.sqrt (d * η) := Real.sqrt_pos.2 (by positivity)
  have hr0 : 0 ≤ r := by positivity
  have hgood : ∀ z ∉ bad, ¬ fails (flip z) z.1 ∧ ((stop (flip z) z.1 + 1 : ℕ) : ℝ≥0∞) ≤
      ENNReal.ofReal (2 * (1 + Real.log (1 + r))) := by
    intro z hz
    have h1 : residual (flip z) z.1 ≤ Real.sqrt (d * η) * r := not_lt.1 hz
    have h2 : residual (flip z) z.1 / Real.sqrt (d * η) ≤ r := (div_le_iff₀' hsη).2 h1
    have h3 : 0 ≤ residual (flip z) z.1 / Real.sqrt (d * η) := div_nonneg (norm_nonneg _) hsη.le
    have h4 : (stop (flip z) z.1 : ℝ) + 1 ≤ 2 * (1 + Real.log (1 + r)) :=
      (hstop₂ (flip z) z.1).trans (by gcongr)
    constructor
    · rw [hfails_iff, not_le]
      have h5 := h4.trans hQ
      exact_mod_cast h5
    · rw [← ENNReal.ofReal_natCast]
      exact ENNReal.ofReal_le_ofReal (by push_cast; exact h4)
  -- The error of the approximate oracle, for every test function.
  have hdrawM' : Measurable fun b : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) => draw b.1.1 b.1.2 b.2 :=
    hdrawM
  have horacle : ∀ z ∉ bad, ∀ g : E → ℝ≥0∞, Measurable g → (∀ x, g x ≤ 1) →
      ∫⁻ ω, g (draw (flip z) (prox (flip z) z.1) ω) ∂R ≤
        (∫⁻ x, g x ∂Rk (flip z)) + ENNReal.ofReal (a ^ 2) := by
    intro z _ g hg hg1
    obtain ⟨hq, hRdraw, -, hchi⟩ :=
      hdrawLaw (a ^ 2) ha2' ha2 hRGO (flip z) (prox (flip z) z.1) (hstop₁ (flip z) z.1)
    have hm : Measurable (draw (flip z) (prox (flip z) z.1)) :=
      hdrawM'.comp (measurable_const.prodMk measurable_id :
        Measurable fun ω : ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ => ((flip z, prox (flip z) z.1), ω))
    rw [hRq (flip z)]
    have hchi' : (if R.map (draw (flip z) (prox (flip z) z.1)) ≪
        (volume : Measure E).tilted (fun x => -V x - ‖x - flip z‖ ^ 2 / (2 * η)) then
          (∫⁻ x, (R.map (draw (flip z) (prox (flip z) z.1))).rnDeriv
            ((volume : Measure E).tilted (fun x => -V x - ‖x - flip z‖ ^ 2 / (2 * η))) x ^ 2
              ∂(volume : Measure E).tilted (fun x => -V x - ‖x - flip z‖ ^ 2 / (2 * η))) - 1
        else ∞) ≤ ENNReal.ofReal ((a ^ 2) ^ 2) := hchi
    split_ifs at hchi' with hac
    · rw [← lintegral_map hg hm]
      exact test_le_of_event_le (event_le_of_chi_square ha2'.le hac hchi') hg hg1
    · exact absurd hchi' (not_le.2 ENNReal.ofReal_lt_top)
  -- The error of the capped rate, at every step of the ideal chain.
  have hturnM' : Measurable fun b : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) =>
      halfTurn b.1.1.1 b.1.1.2 b.1.2 b.2 := hturnM
  have hcapStep : ∀ k < T, ∀ g : E × E → ℝ≥0∞, Measurable g → (∀ b, g b ≤ 1) →
      ∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ ω, g ((halfTurn (flip z) r (z.1, p) ω).1.1, flip z) ∂Q ∂γ ∂Rk (flip z)
          ∂((Kc ^ k : Kernel (E × E) (E × E)) ∘ₘ ν₀) ≤
        (∫⁻ z, ∫⁻ r, ∫⁻ p, ∫⁻ w, g (ideal (flip z) r (z.1, p) w, flip z)
          ∂(Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))) ∂γ ∂Rk (flip z)
          ∂((Kc ^ k : Kernel (E × E) (E × E)) ∘ₘ ν₀)) + ENNReal.ofReal (a ^ 2) := by
    intro k _ g hg hg1
    have hclocks : IsProbabilityMeasure (Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))) :=
      TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
    have hQprob' : IsProbabilityMeasure Q := hQprob
    have h := hclose _ (hplusProb k) (hplus k).1 (hplus k).2 g hg hg1
    exact reflect_start Rk γ Q _ hflip (cap := fun y r z₀ ω => (halfTurn y r z₀ ω).1.1)
      (measurable_fst.comp (measurable_fst.comp hturnM')) hideal hg h
  have hclocks : IsProbabilityMeasure (Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))) :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  have hQprob' : IsProbabilityMeasure Q := hQprob
  have hRprob' : IsProbabilityMeasure R := hRprob
  have hdrawCostM' : Measurable fun b : (E × E) × (ℕ → E × ℕ × (ℕ → ℝ × E) × ℝ) =>
      drawCost b.1.1 b.1.2 b.2 := hdrawCostM
  have hρ1 : ρ ≤ 1 := hρ.2.trans (by norm_num)
  have hfinal : ∀ A : Set E, MeasurableSet A →
      |((Kc ^ T : Kernel (E × E) (E × E)) ∘ₘ ν₀).fst.real A - μ.real A| ≤
        1 / 2 * Real.exp (Δ / 2) * Real.exp (-(j : ℝ) / 2) := by
    intro A hA
    have h := hdecay N (Nat.le_ceil _) ν₀ hν₀ hac₀ (Real.exp Δ) (Real.exp_pos Δ).le hsq₀ j A hA
    rw [← Real.exp_half] at h
    exact h
  obtain ⟨hP, hout, hque, hlaw, hmean⟩ :=
    program_run R γ Q (Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))) Rk η hdrawM' hdrawCostM'
      (fun y xh => (hdrawCost y xh).2) hturnM' (fun y r z₀ => (hturnCost y r z₀).le) hideal hfailsM
      hproxM hstopM' hbudget hbad hgood hρ.1.le hρ1 ha2'.le horacle H hHeq Kc hKeq μ₀ μ T
      (fun k _ => hbadk k) hcapStep hfinal
  refine ⟨hμ, hP, hout, hque, fun y xh => (hdrawCost y xh).1,
    fun y r z₀ => ((hloops cap hcap0).2.2 y r z₀).1, fun A hA => (hlaw A hA).trans herror, ?_⟩
  refine hmean.trans ?_
  have hlog : 0 ≤ Real.log (1 + r) := Real.log_nonneg (by linarith)
  rw [cost_cast T Qprox (by positivity) (by positivity) (mul_nonneg Real.pi_pos.le hcap0.le) ha2'.le]
  exact ENNReal.ofReal_le_ofReal hcosts

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ImplementableSampler
