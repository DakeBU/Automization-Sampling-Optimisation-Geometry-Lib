module

public import Mathlib.Probability.Distributions.Gaussian.Real

/-!
# Two-State Gaussian Markov Regime-Switching Model and Hamilton Filter

This module develops the mathematical foundations of discrete-time two-state Gaussian Markov
regime-switching models and the associated Bayesian Hamilton filter on `Bool`:

- **Two-state Gaussian Markov regime-switching chain**:
  - `ProbabilityTheory.RegimeSwitchingChain`: a two-regime hidden Markov chain indexed by
    `Bool` (`false` and `true`) with common conditional mean $\mu \in \mathbb{R}$, positive
    regime standard deviations $\sigma_s > 0$, and diagonal persistence probabilities
    $p_{ss} \in [0, 1]$.
  - `ProbabilityTheory.transProb`: two-state Markov transition matrix $P_{ij}$ with nonnegativity
    and row-stochasticity (`ProbabilityTheory.sum_transProb_eq_one`).
  - `ProbabilityTheory.turbulentState`, `ProbabilityTheory.calmState`: variance-ordered regime
    identification selecting the higher-variance ("turbulent") and lower-variance ("calm")
    states.
  - `ProbabilityTheory.emissionDensity`, `ProbabilityTheory.emissionMeasure`: conditional
    Gaussian probability density $f(z \mid S = s)$ and probability measure
    $\mathcal{N}(\mu, \sigma_s^2)$ built on Mathlib's `ProbabilityTheory.gaussianPDFReal` and
    `ProbabilityTheory.gaussianReal`.
- **Hamilton filter recursion and predictive mixture moments**:
  - `ProbabilityTheory.hamiltonPredProb`, `ProbabilityTheory.hamiltonJointLik`,
    `ProbabilityTheory.hamiltonMarginalLik`, `ProbabilityTheory.hamiltonFilterStep`,
    `ProbabilityTheory.hamiltonFilteredProb`, `ProbabilityTheory.hamiltonLogLik`: one-step ahead
    state prediction, joint state-observation likelihood, marginal predictive observation density,
    Bayesian posterior state update, sequential $d$-step Hamilton filter recursion, and cumulative
    predictive log-likelihood.
  - Simplex preservation (`ProbabilityTheory.hamiltonPredProb_nonneg`,
    `ProbabilityTheory.sum_hamiltonPredProb_eq_one`, `ProbabilityTheory.hamiltonMarginalLik_pos`,
    `ProbabilityTheory.hamiltonFilterStep_nonneg`,
    `ProbabilityTheory.sum_hamiltonFilterStep_eq_one`,
    `ProbabilityTheory.hamiltonFilteredProb_nonneg`,
    `ProbabilityTheory.sum_hamiltonFilteredProb_eq_one`,
    `ProbabilityTheory.hamiltonFilteredProb_le_one`), strict prefix causality
    (`ProbabilityTheory.hamiltonFilteredProb_congr_prefix`), and predictive Gaussian-mixture
    normalization and moments (`ProbabilityTheory.integral_hamiltonMarginalLik_eq_one`,
    `ProbabilityTheory.integral_mul_hamiltonMarginalLik_eq_mean`,
    `ProbabilityTheory.integral_sq_sub_mean_hamiltonMarginalLik`).
- **Posterior odds and variance-ordering monotonicity**:
  - `ProbabilityTheory.emissionDensity_div_eq`,
    `ProbabilityTheory.emissionLikelihoodRatio_strictMono`,
    `ProbabilityTheory.hamiltonFilterStep_turbulent_div_calm`,
    `ProbabilityTheory.hamiltonFilterStep_turbulent_strictMono`,
    `ProbabilityTheory.hamiltonFilterStep_turbulent_mono`: exact likelihood-ratio and
    posterior-odds factorizations showing that when
    $\sigma_{\mathrm{calm}} < \sigma_{\mathrm{turb}}$, larger squared innovations $(z - \mu)^2$
    strictly increase both the turbulence-to-calm likelihood ratio and the filtered turbulence
    probability.
- **Ergodic stationary distribution and concrete witness**:
  - `ProbabilityTheory.stationaryDist`, `ProbabilityTheory.hamiltonPredProb_stationaryDist`,
    `ProbabilityTheory.eq_stationaryDist_of_hamiltonPredProb_eq`,
    `ProbabilityTheory.stationaryDist_detailed_balance`: closed-form invariant distribution
    when $p_{00} + p_{11} < 2$, uniqueness on the simplex, and detailed balance.
  - `ProbabilityTheory.benchmarkChain`,
    `ProbabilityTheory.exists_calm_to_turbulent_hamiltonFilter_witness`: explicit non-degenerate
    two-state witness demonstrating transition from a calm prior ($\xi_0(\mathrm{true}) \le 1/2$)
    to a turbulent posterior ($\hat{\xi}_1(\mathrm{true}) > 1/2$).

## Main declarations

- `ProbabilityTheory.RegimeSwitchingChain`, `ProbabilityTheory.transProb`,
  `ProbabilityTheory.turbulentState`, `ProbabilityTheory.calmState`,
  `ProbabilityTheory.emissionDensity`, `ProbabilityTheory.emissionMeasure`.
- `ProbabilityTheory.hamiltonPredProb`, `ProbabilityTheory.hamiltonJointLik`,
  `ProbabilityTheory.hamiltonMarginalLik`, `ProbabilityTheory.hamiltonFilterStep`,
  `ProbabilityTheory.hamiltonFilteredProb`, `ProbabilityTheory.hamiltonLogLik`.
- `ProbabilityTheory.hamiltonFilteredProb_nonneg`,
  `ProbabilityTheory.sum_hamiltonFilteredProb_eq_one`,
  `ProbabilityTheory.hamiltonFilteredProb_le_one`,
  `ProbabilityTheory.hamiltonFilteredProb_congr_prefix`.
- `ProbabilityTheory.emissionLikelihoodRatio_strictMono`,
  `ProbabilityTheory.hamiltonFilterStep_turbulent_div_calm`,
  `ProbabilityTheory.hamiltonFilterStep_turbulent_strictMono`,
  `ProbabilityTheory.hamiltonFilterStep_turbulent_mono`.
- `ProbabilityTheory.stationaryDist`, `ProbabilityTheory.hamiltonPredProb_stationaryDist`,
  `ProbabilityTheory.eq_stationaryDist_of_hamiltonPredProb_eq`,
  `ProbabilityTheory.stationaryDist_detailed_balance`.
- `ProbabilityTheory.benchmarkChain`,
  `ProbabilityTheory.exists_calm_to_turbulent_hamiltonFilter_witness`.
-/

@[expose] public section

noncomputable section

open Finset MeasureTheory ProbabilityTheory Real
open scoped ENNReal NNReal

namespace ProbabilityTheory

/-! ### 1. Two-State Gaussian Markov Regime-Switching Chain -/

/-- A two-state discrete-time Gaussian Markov regime-switching chain indexed by `Bool`, with
common conditional mean `mean`, strictly positive regime standard deviations `std s > 0`, and
diagonal regime persistence probabilities `stayProb s ∈ [0, 1]`. -/
@[ext]
structure RegimeSwitchingChain where
  /-- Common conditional mean $\mu \in \mathbb{R}$ across both regimes. -/
  mean : ℝ
  /-- Regime-dependent conditional standard deviation $\sigma_s > 0$ for $s \in \mathrm{Bool}$. -/
  std : Bool → ℝ
  /-- Strict positivity $\sigma_s > 0$ of each regime standard deviation. -/
  std_pos : ∀ s, 0 < std s
  /-- Diagonal regime persistence probability $p_{ss} \in [0, 1]$ for $s \in \mathrm{Bool}$. -/
  stayProb : Bool → ℝ
  /-- Nonnegativity $0 \le p_{ss}$ of each diagonal persistence probability. -/
  stayProb_nonneg : ∀ s, 0 ≤ stayProb s
  /-- Upper bound $p_{ss} \le 1$ on each diagonal persistence probability. -/
  stayProb_le_one : ∀ s, stayProb s ≤ 1

namespace RegimeSwitchingChain

/-- Each regime standard deviation is nonzero. -/
theorem std_ne_zero (m : RegimeSwitchingChain) (s : Bool) : m.std s ≠ 0 :=
  (m.std_pos s).ne'

/-- Each regime variance $\sigma_s^2$ is strictly positive. -/
theorem std_sq_pos (m : RegimeSwitchingChain) (s : Bool) : 0 < m.std s ^ 2 :=
  sq_pos_of_pos (m.std_pos s)

/-- Nonnegative real variance parameter $\sigma_s^2 \in \mathbb{R}_{\ge 0}$ for regime `s`. -/
def varNNReal (m : RegimeSwitchingChain) (s : Bool) : ℝ≥0 :=
  ⟨m.std s ^ 2, sq_nonneg (m.std s)⟩

/-- Definitional unfolding of `varNNReal`. -/
theorem varNNReal_def (m : RegimeSwitchingChain) (s : Bool) :
    m.varNNReal s = ⟨m.std s ^ 2, sq_nonneg (m.std s)⟩ := rfl

/-- Coercion of `varNNReal` to `ℝ` equals `m.std s ^ 2`. -/
@[simp, grind =]
theorem coe_varNNReal (m : RegimeSwitchingChain) (s : Bool) :
    (m.varNNReal s : ℝ) = m.std s ^ 2 := rfl

/-- `varNNReal` is nonzero for every regime `s`. -/
theorem varNNReal_ne_zero (m : RegimeSwitchingChain) (s : Bool) : m.varNNReal s ≠ 0 := by
  intro h
  have hcoe : (m.varNNReal s : ℝ) = 0 := congrArg NNReal.toReal h
  rw [m.coe_varNNReal] at hcoe
  exact (m.std_sq_pos s).ne' hcoe

end RegimeSwitchingChain

/-- One-step Markov transition probability $P_{ij} = \mathbb{P}(S_{t+1} = j \mid S_t = i)$ for
a two-state regime-switching chain `m`, equal to `m.stayProb i` if `i = j` and `1 - m.stayProb i`
otherwise. -/
def transProb (m : RegimeSwitchingChain) (i j : Bool) : ℝ :=
  if i = j then m.stayProb i else 1 - m.stayProb i

/-- Definitional unfolding of `transProb`. -/
theorem transProb_def (m : RegimeSwitchingChain) (i j : Bool) :
    transProb m i j = if i = j then m.stayProb i else 1 - m.stayProb i := rfl

/-- Diagonal transition probability `transProb m i i = m.stayProb i`. -/
@[simp, grind =]
theorem transProb_self (m : RegimeSwitchingChain) (i : Bool) :
    transProb m i i = m.stayProb i := by
  rw [transProb_def, ite_eq_left_iff]
  intro h
  exact (h rfl).elim

/-- Off-diagonal transition probability `transProb m i j = 1 - m.stayProb i` for `i ≠ j`. -/
@[simp, grind =]
theorem transProb_not_self (m : RegimeSwitchingChain) {i j : Bool} (hij : i ≠ j) :
    transProb m i j = 1 - m.stayProb i := by
  rw [transProb_def, ite_eq_right_iff]
  intro h
  exact (hij h).elim

/-- Off-diagonal transition probability from `false` to `true`. -/
@[simp]
theorem transProb_false_true (m : RegimeSwitchingChain) :
    transProb m false true = 1 - m.stayProb false := rfl

/-- Off-diagonal transition probability from `true` to `false`. -/
@[simp]
theorem transProb_true_false (m : RegimeSwitchingChain) :
    transProb m true false = 1 - m.stayProb true := rfl

/-- Every transition probability `transProb m i j` is nonnegative. -/
theorem transProb_nonneg (m : RegimeSwitchingChain) (i j : Bool) :
    0 ≤ transProb m i j := by
  rw [transProb_def]
  split_ifs
  · exact m.stayProb_nonneg i
  · linarith [m.stayProb_le_one i]

/-- Every transition probability `transProb m i j` is at most `1`. -/
theorem transProb_le_one (m : RegimeSwitchingChain) (i j : Bool) :
    transProb m i j ≤ 1 := by
  rw [transProb_def]
  split_ifs
  · exact m.stayProb_le_one i
  · linarith [m.stayProb_nonneg i]

/-- Row stochasticity: from every regime `i`, transition probabilities sum to `1`. -/
theorem sum_transProb_eq_one (m : RegimeSwitchingChain) (i : Bool) :
    (∑ j : Bool, transProb m i j) = 1 := by
  cases i <;> simp

/-- Explicit two-term row stochasticity `transProb m i true + transProb m i false = 1`. -/
@[simp]
theorem transProb_true_add_false (m : RegimeSwitchingChain) (i : Bool) :
    transProb m i true + transProb m i false = 1 := by
  cases i <;> simp

/-- Explicit two-term row stochasticity `transProb m i false + transProb m i true = 1`. -/
@[simp]
theorem transProb_false_add_true (m : RegimeSwitchingChain) (i : Bool) :
    transProb m i false + transProb m i true = 1 := by
  cases i <;> simp

/-- Turbulent (higher-variance) regime of `m`: `true` if `m.std false ^ 2 ≤ m.std true ^ 2`,
and `false` otherwise. -/
def turbulentState (m : RegimeSwitchingChain) : Bool :=
  if m.std false ^ 2 ≤ m.std true ^ 2 then true else false

/-- Calm (lower-variance) regime of `m`, defined as the Boolean negation `!turbulentState m`. -/
def calmState (m : RegimeSwitchingChain) : Bool :=
  !turbulentState m

/-- Definitional unfolding of `turbulentState`. -/
theorem turbulentState_def (m : RegimeSwitchingChain) :
    turbulentState m = if m.std false ^ 2 ≤ m.std true ^ 2 then true else false := rfl

/-- Definitional unfolding of `calmState`. -/
theorem calmState_def (m : RegimeSwitchingChain) :
    calmState m = !turbulentState m := rfl

/-- `turbulentState m = true` iff `m.std false ^ 2 ≤ m.std true ^ 2`. -/
@[simp, grind =]
theorem turbulentState_eq_true_iff (m : RegimeSwitchingChain) :
    turbulentState m = true ↔ m.std false ^ 2 ≤ m.std true ^ 2 := by
  rw [turbulentState_def]
  split_ifs with h <;> simp [h]

/-- `turbulentState m = false` iff `m.std true ^ 2 < m.std false ^ 2`. -/
@[simp, grind =]
theorem turbulentState_eq_false_iff (m : RegimeSwitchingChain) :
    turbulentState m = false ↔ m.std true ^ 2 < m.std false ^ 2 := by
  rw [turbulentState_def]
  split_ifs with h
  · simp [h]
  · simpa [h] using not_le.mp h

/-- `calmState m = true` iff `m.std true ^ 2 < m.std false ^ 2`. -/
@[simp, grind =]
theorem calmState_eq_true_iff (m : RegimeSwitchingChain) :
    calmState m = true ↔ m.std true ^ 2 < m.std false ^ 2 := by
  simp [calmState_def]

/-- `calmState m = false` iff `m.std false ^ 2 ≤ m.std true ^ 2`. -/
@[simp, grind =]
theorem calmState_eq_false_iff (m : RegimeSwitchingChain) :
    calmState m = false ↔ m.std false ^ 2 ≤ m.std true ^ 2 := by
  simp [calmState_def]

/-- The calm and turbulent regimes are always distinct. -/
@[simp]
theorem calmState_ne_turbulentState (m : RegimeSwitchingChain) :
    calmState m ≠ turbulentState m := by
  cases h : turbulentState m <;> simp [calmState_def, h]

/-- The turbulent and calm regimes are always distinct. -/
@[simp]
theorem turbulentState_ne_calmState (m : RegimeSwitchingChain) :
    turbulentState m ≠ calmState m :=
  (calmState_ne_turbulentState m).symm

/-- Negating `calmState m` recovers `turbulentState m`. -/
theorem not_calmState (m : RegimeSwitchingChain) :
    !calmState m = turbulentState m := by
  simp [calmState_def]

/-- The calm regime variance never exceeds the turbulent regime variance. -/
theorem std_sq_calmState_le_turbulentState (m : RegimeSwitchingChain) :
    m.std (calmState m) ^ 2 ≤ m.std (turbulentState m) ^ 2 := by
  by_cases h : m.std false ^ 2 ≤ m.std true ^ 2
  · have ht : turbulentState m = true := (turbulentState_eq_true_iff m).mpr h
    have hc : calmState m = false := (calmState_eq_false_iff m).mpr h
    simpa [ht, hc] using h
  · have hlt : m.std true ^ 2 < m.std false ^ 2 := lt_of_not_ge h
    have ht : turbulentState m = false := (turbulentState_eq_false_iff m).mpr hlt
    have hc : calmState m = true := (calmState_eq_true_iff m).mpr hlt
    simpa [ht, hc] using hlt.le

/-- The calm regime standard deviation never exceeds the turbulent regime standard deviation. -/
theorem std_calmState_le_turbulentState (m : RegimeSwitchingChain) :
    m.std (calmState m) ≤ m.std (turbulentState m) :=
  (sq_le_sq₀ (m.std_pos _).le (m.std_pos _).le).mp (std_sq_calmState_le_turbulentState m)

/-- When the two regime variances are distinct, the calm variance is strictly smaller than the
turbulent variance. -/
theorem std_sq_calmState_lt_turbulentState (m : RegimeSwitchingChain)
    (hne : m.std false ^ 2 ≠ m.std true ^ 2) :
    m.std (calmState m) ^ 2 < m.std (turbulentState m) ^ 2 := by
  refine lt_of_le_of_ne (std_sq_calmState_le_turbulentState m) ?_
  cases h : turbulentState m
  · have hc : calmState m = true := by simp [calmState_def, h]
    simpa [h, hc] using hne.symm
  · have hc : calmState m = false := by simp [calmState_def, h]
    simpa [h, hc] using hne

/-- When the two regime variances are distinct, the calm standard deviation is strictly smaller
than the turbulent standard deviation. -/
theorem std_calmState_lt_turbulentState (m : RegimeSwitchingChain)
    (hne : m.std false ^ 2 ≠ m.std true ^ 2) :
    m.std (calmState m) < m.std (turbulentState m) :=
  (sq_lt_sq₀ (m.std_pos _).le (m.std_pos _).le).mp (std_sq_calmState_lt_turbulentState m hne)

/-- The turbulent regime variance equals `max (m.std false ^ 2) (m.std true ^ 2)`. -/
theorem std_sq_turbulentState_eq_max (m : RegimeSwitchingChain) :
    m.std (turbulentState m) ^ 2 = max (m.std false ^ 2) (m.std true ^ 2) := by
  by_cases h : m.std false ^ 2 ≤ m.std true ^ 2
  · have ht : turbulentState m = true := (turbulentState_eq_true_iff m).mpr h
    rw [ht, max_eq_right h]
  · have hlt : m.std true ^ 2 < m.std false ^ 2 := lt_of_not_ge h
    have ht : turbulentState m = false := (turbulentState_eq_false_iff m).mpr hlt
    rw [ht, max_eq_left hlt.le]

/-- The calm regime variance equals `min (m.std false ^ 2) (m.std true ^ 2)`. -/
theorem std_sq_calmState_eq_min (m : RegimeSwitchingChain) :
    m.std (calmState m) ^ 2 = min (m.std false ^ 2) (m.std true ^ 2) := by
  by_cases h : m.std false ^ 2 ≤ m.std true ^ 2
  · have hc : calmState m = false := (calmState_eq_false_iff m).mpr h
    rw [hc, min_eq_left h]
  · have hlt : m.std true ^ 2 < m.std false ^ 2 := lt_of_not_ge h
    have hc : calmState m = true := (calmState_eq_true_iff m).mpr hlt
    rw [hc, min_eq_right hlt.le]

/-- Any sum over `Bool` splits into the turbulent-state term plus the calm-state term. -/
theorem sum_bool_eq_turbulent_add_calm (m : RegimeSwitchingChain) (f : Bool → ℝ) :
    (∑ s : Bool, f s) = f (turbulentState m) + f (calmState m) := by
  rw [Fintype.sum_bool]
  cases h : turbulentState m <;> simp [calmState_def, h, add_comm]

/-! ### 2. Conditional Gaussian Emission Densities and Measures -/

/-- Conditional Gaussian probability density function $f(z \mid S_t = s)$ of an observation
$z \in \mathbb{R}$ given regime $s \in \mathrm{Bool}$, defined via `gaussianPDFReal` with mean
`m.mean` and variance `m.std s ^ 2`. -/
def emissionDensity (m : RegimeSwitchingChain) (s : Bool) (z : ℝ) : ℝ :=
  gaussianPDFReal m.mean (m.varNNReal s) z

/-- Definitional unfolding of `emissionDensity`. -/
theorem emissionDensity_def (m : RegimeSwitchingChain) (s : Bool) (z : ℝ) :
    emissionDensity m s z = gaussianPDFReal m.mean (m.varNNReal s) z := rfl

/-- Explicit closed-form Gaussian density formula for `emissionDensity m s z`. -/
theorem emissionDensity_eq (m : RegimeSwitchingChain) (s : Bool) (z : ℝ) :
    emissionDensity m s z =
      (√(2 * π * m.std s ^ 2))⁻¹ * Real.exp (-(z - m.mean) ^ 2 / (2 * m.std s ^ 2)) := by
  rw [emissionDensity_def, gaussianPDFReal_def, m.coe_varNNReal]

/-- Factored Gaussian density formula separating `(√(2 * π))⁻¹` and `(m.std s)⁻¹`. -/
theorem emissionDensity_eq_inv_sqrt_two_pi (m : RegimeSwitchingChain) (s : Bool) (z : ℝ) :
    emissionDensity m s z =
      (√(2 * π))⁻¹ * (m.std s)⁻¹ * Real.exp (-(z - m.mean) ^ 2 / (2 * m.std s ^ 2)) := by
  rw [emissionDensity_eq]
  have hsqrt : √(2 * π * m.std s ^ 2) = √(2 * π) * m.std s := by
    rw [Real.sqrt_mul (by positivity), Real.sqrt_sq (m.std_pos s).le]
  rw [hsqrt, mul_inv]

/-- `emissionDensity m s z` is strictly positive for all regimes `s` and observations `z`. -/
theorem emissionDensity_pos (m : RegimeSwitchingChain) (s : Bool) (z : ℝ) :
    0 < emissionDensity m s z :=
  gaussianPDFReal_pos m.mean (m.varNNReal s) z (m.varNNReal_ne_zero s)

/-- `emissionDensity m s z` is nonnegative for all regimes `s` and observations `z`. -/
theorem emissionDensity_nonneg (m : RegimeSwitchingChain) (s : Bool) (z : ℝ) :
    0 ≤ emissionDensity m s z :=
  (emissionDensity_pos m s z).le

/-- Reflection symmetry of `emissionDensity m s` around `m.mean`. -/
theorem emissionDensity_symm (m : RegimeSwitchingChain) (s : Bool) (x : ℝ) :
    emissionDensity m s (m.mean - x) = emissionDensity m s (m.mean + x) := by
  simp only [emissionDensity_eq, sub_sub_cancel_left, add_sub_cancel_left, neg_sq]

/-- Measurability of `z ↦ emissionDensity m s z`. -/
@[fun_prop]
theorem measurable_emissionDensity (m : RegimeSwitchingChain) (s : Bool) :
    Measurable (emissionDensity m s) :=
  measurable_gaussianPDFReal m.mean (m.varNNReal s)

/-- Lebesgue integrability of `z ↦ emissionDensity m s z`. -/
@[fun_prop]
theorem integrable_emissionDensity (m : RegimeSwitchingChain) (s : Bool) :
    Integrable (emissionDensity m s) :=
  integrable_gaussianPDFReal m.mean (m.varNNReal s)

/-- Each conditional Gaussian emission density integrates to `1` over `ℝ`. -/
@[simp]
theorem integral_emissionDensity_eq_one (m : RegimeSwitchingChain) (s : Bool) :
    ∫ z, emissionDensity m s z = 1 :=
  integral_gaussianPDFReal_eq_one m.mean (m.varNNReal_ne_zero s)

/-- Conditional Gaussian probability measure $\mathcal{N}(\mu, \sigma_s^2)$ on `ℝ` for regime
`s`. -/
def emissionMeasure (m : RegimeSwitchingChain) (s : Bool) : Measure ℝ :=
  gaussianReal m.mean (m.varNNReal s)

/-- Definitional unfolding of `emissionMeasure`. -/
theorem emissionMeasure_def (m : RegimeSwitchingChain) (s : Bool) :
    emissionMeasure m s = gaussianReal m.mean (m.varNNReal s) := rfl

/-- Each conditional emission measure `emissionMeasure m s` is a probability measure. -/
instance instIsProbabilityMeasureEmissionMeasure (m : RegimeSwitchingChain) (s : Bool) :
    IsProbabilityMeasure (emissionMeasure m s) :=
  instIsProbabilityMeasureGaussianReal m.mean (m.varNNReal s)

/-- Expectation of the identity map under `emissionMeasure m s` equals `m.mean`. -/
@[simp]
theorem integral_id_emissionMeasure (m : RegimeSwitchingChain) (s : Bool) :
    ∫ z, z ∂(emissionMeasure m s) = m.mean := by
  rw [emissionMeasure_def, integral_id_gaussianReal]

/-- Evaluation of `emissionMeasure m s` on a set `A ⊆ ℝ` via the Lebesgue integral of
`emissionDensity m s`. -/
theorem emissionMeasure_apply_eq_integral (m : RegimeSwitchingChain) (s : Bool) (A : Set ℝ) :
    emissionMeasure m s A = ENNReal.ofReal (∫ z in A, emissionDensity m s z) :=
  gaussianReal_apply_eq_integral m.mean (m.varNNReal_ne_zero s) A

/-- Expectation with respect to `emissionMeasure m s` equals the Lebesgue integral against
`emissionDensity m s`. -/
theorem integral_emissionMeasure {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]
    (m : RegimeSwitchingChain) (s : Bool) (f : ℝ → E) :
    ∫ z, f z ∂(emissionMeasure m s) = ∫ z, emissionDensity m s z • f z :=
  integral_gaussianReal_eq_integral_smul (m.varNNReal_ne_zero s)

/-- First moment identity: $\int_{\mathbb{R}} z \, f(z \mid S = s)\,\mathrm{d}z = \mu$. -/
theorem integral_mul_emissionDensity_eq_mean (m : RegimeSwitchingChain) (s : Bool) :
    ∫ z, z * emissionDensity m s z = m.mean := by
  have h := integral_emissionMeasure m s (fun z : ℝ => z)
  rw [emissionMeasure_def, integral_id_gaussianReal] at h
  simpa [smul_eq_mul, mul_comm] using h.symm

/-- Second central moment identity:
$\int_{\mathbb{R}} (z - \mu)^2 \, f(z \mid S = s)\,\mathrm{d}z = \sigma_s^2$. -/
theorem integral_sq_sub_mean_emissionDensity (m : RegimeSwitchingChain) (s : Bool) :
    ∫ z, (z - m.mean) ^ 2 * emissionDensity m s z = m.std s ^ 2 := by
  have hvar : Var[fun x : ℝ => x; emissionMeasure m s] = m.std s ^ 2 := by
    rw [emissionMeasure_def, variance_fun_id_gaussianReal, m.coe_varNNReal]
  rw [variance_eq_integral measurable_id'.aemeasurable, emissionMeasure_def,
    integral_id_gaussianReal, ← emissionMeasure_def,
    integral_emissionMeasure m s (fun z : ℝ => (z - m.mean) ^ 2)] at hvar
  simpa [smul_eq_mul, mul_comm] using hvar

/-! ### 3. Hamilton Filter Recursion and Predictive Mixture Moments -/

/-- One-step ahead Hamilton predicted regime probability:
$\hat{\xi}_{t \mid t-1}(j) = \sum_{i \in \mathrm{Bool}} P_{ij}\,\hat{\xi}_{t-1 \mid t-1}(i)$. -/
def hamiltonPredProb (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (j : Bool) : ℝ :=
  ∑ i : Bool, transProb m i j * ξ i

/-- Definitional unfolding of `hamiltonPredProb`. -/
theorem hamiltonPredProb_def (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (j : Bool) :
    hamiltonPredProb m ξ j = ∑ i : Bool, transProb m i j * ξ i := rfl

/-- Explicit two-term expansion of `hamiltonPredProb m ξ false`. -/
@[simp]
theorem hamiltonPredProb_false (m : RegimeSwitchingChain) (ξ : Bool → ℝ) :
    hamiltonPredProb m ξ false =
      m.stayProb false * ξ false + (1 - m.stayProb true) * ξ true := by
  simp only [hamiltonPredProb_def, Fintype.sum_bool, transProb_self, transProb_true_false]
  ring

/-- Explicit two-term expansion of `hamiltonPredProb m ξ true`. -/
@[simp]
theorem hamiltonPredProb_true (m : RegimeSwitchingChain) (ξ : Bool → ℝ) :
    hamiltonPredProb m ξ true =
      (1 - m.stayProb false) * ξ false + m.stayProb true * ξ true := by
  simp only [hamiltonPredProb_def, Fintype.sum_bool, transProb_self, transProb_false_true]
  ring

/-- Nonnegativity of `hamiltonPredProb m ξ j` whenever `ξ` is pointwise nonnegative. -/
theorem hamiltonPredProb_nonneg (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (j : Bool) : 0 ≤ hamiltonPredProb m ξ j :=
  Finset.sum_nonneg fun i _ => mul_nonneg (transProb_nonneg m i j) (hξ i)

/-- Sum preservation: if `∑ i, ξ i = 1`, then `∑ j, hamiltonPredProb m ξ j = 1`. -/
theorem sum_hamiltonPredProb_eq_one (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hsum : (∑ i : Bool, ξ i) = 1) : (∑ j : Bool, hamiltonPredProb m ξ j) = 1 := by
  simp only [hamiltonPredProb_def]
  rw [Finset.sum_comm]
  simp_rw [← Finset.sum_mul, sum_transProb_eq_one, one_mul]
  exact hsum

/-- Upper bound `hamiltonPredProb m ξ j ≤ 1` on the probability simplex. -/
theorem hamiltonPredProb_le_one (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) (j : Bool) :
    hamiltonPredProb m ξ j ≤ 1 :=
  (Finset.single_le_sum (fun k _ => hamiltonPredProb_nonneg m hξ k)
    (Finset.mem_univ j)).trans_eq (sum_hamiltonPredProb_eq_one m hsum)

/-- Strict positivity of `hamiltonPredProb m ξ j` when `ξ` is strictly positive on both states and
column `j` of `transProb m` has at least one positive entry. -/
theorem hamiltonPredProb_pos_of_exists_transProb_pos (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 < ξ i) {j : Bool} (hreach : ∃ i : Bool, 0 < transProb m i j) :
    0 < hamiltonPredProb m ξ j := by
  obtain ⟨i₀, hi₀⟩ := hreach
  rw [hamiltonPredProb_def]
  refine Finset.sum_pos' (fun i _ => mul_nonneg (transProb_nonneg m i j) (hξ i).le)
    ⟨i₀, Finset.mem_univ i₀, mul_pos hi₀ (hξ i₀)⟩

/-- Strict positivity of `hamiltonPredProb m ξ j` for all `j` when `ξ` is strictly positive on
both states and every regime has strictly positive persistence `0 < m.stayProb s`. -/
theorem hamiltonPredProb_pos_of_stayProb_pos (m : RegimeSwitchingChain)
    (hstay : ∀ s, 0 < m.stayProb s) {ξ : Bool → ℝ} (hξ : ∀ i, 0 < ξ i) (j : Bool) :
    0 < hamiltonPredProb m ξ j :=
  hamiltonPredProb_pos_of_exists_transProb_pos m hξ ⟨j, by simpa using hstay j⟩

/-- One-step joint state-observation likelihood:
$f(z_t, S_t = j \mid \mathcal{F}_{t-1}) = f(z_t \mid S_t = j)\,\hat{\xi}_{t \mid t-1}(j)$. -/
def hamiltonJointLik (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (z : ℝ) (j : Bool) : ℝ :=
  emissionDensity m j z * hamiltonPredProb m ξ j

/-- Definitional unfolding of `hamiltonJointLik`. -/
theorem hamiltonJointLik_def (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (z : ℝ) (j : Bool) :
    hamiltonJointLik m ξ z j = emissionDensity m j z * hamiltonPredProb m ξ j := rfl

/-- Nonnegativity of `hamiltonJointLik m ξ z j` whenever `ξ` is pointwise nonnegative. -/
theorem hamiltonJointLik_nonneg (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (z : ℝ) (j : Bool) : 0 ≤ hamiltonJointLik m ξ z j :=
  mul_nonneg (emissionDensity_nonneg m j z) (hamiltonPredProb_nonneg m hξ j)

/-- Strict positivity of `hamiltonJointLik m ξ z j` whenever `0 < hamiltonPredProb m ξ j`. -/
theorem hamiltonJointLik_pos (m : RegimeSwitchingChain) {ξ : Bool → ℝ} {j : Bool}
    (hpred : 0 < hamiltonPredProb m ξ j) (z : ℝ) : 0 < hamiltonJointLik m ξ z j :=
  mul_pos (emissionDensity_pos m j z) hpred

/-- Evaluation of `hamiltonJointLik` at the zero prior. -/
@[simp]
theorem hamiltonJointLik_zero_prior (m : RegimeSwitchingChain) (z : ℝ) (j : Bool) :
    hamiltonJointLik m (fun _ => 0) z j = 0 := by
  cases j <;> simp [hamiltonJointLik_def]

/-- One-step marginal predictive observation likelihood:
$f(z_t \mid \mathcal{F}_{t-1}) = \sum_{j \in \mathrm{Bool}} f(z_t, S_t = j \mid \mathcal{F}_{t-1})$.
-/
def hamiltonMarginalLik (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (z : ℝ) : ℝ :=
  ∑ j : Bool, hamiltonJointLik m ξ z j

/-- Definitional unfolding of `hamiltonMarginalLik`. -/
theorem hamiltonMarginalLik_def (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (z : ℝ) :
    hamiltonMarginalLik m ξ z = ∑ j : Bool, hamiltonJointLik m ξ z j := rfl

/-- Two-term expansion of `hamiltonMarginalLik m ξ z`. -/
theorem hamiltonMarginalLik_eq_add (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (z : ℝ) :
    hamiltonMarginalLik m ξ z =
      hamiltonJointLik m ξ z false + hamiltonJointLik m ξ z true := by
  rw [hamiltonMarginalLik_def, Fintype.sum_bool, add_comm]

/-- Evaluation of `hamiltonMarginalLik` at the zero prior. -/
@[simp]
theorem hamiltonMarginalLik_zero_prior (m : RegimeSwitchingChain) (z : ℝ) :
    hamiltonMarginalLik m (fun _ => 0) z = 0 := by
  simp [hamiltonMarginalLik_eq_add]

/-- Turbulent-plus-calm expansion of `hamiltonMarginalLik m ξ z`. -/
theorem hamiltonMarginalLik_eq_turbulent_add_calm (m : RegimeSwitchingChain) (ξ : Bool → ℝ)
    (z : ℝ) :
    hamiltonMarginalLik m ξ z =
      hamiltonJointLik m ξ z (turbulentState m) + hamiltonJointLik m ξ z (calmState m) :=
  sum_bool_eq_turbulent_add_calm m (fun j => hamiltonJointLik m ξ z j)

/-- Nonnegativity of `hamiltonMarginalLik m ξ z` whenever `ξ` is pointwise nonnegative. -/
theorem hamiltonMarginalLik_nonneg (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (z : ℝ) : 0 ≤ hamiltonMarginalLik m ξ z :=
  Finset.sum_nonneg fun j _ => hamiltonJointLik_nonneg m hξ z j

/-- Strict positivity of the marginal predictive likelihood `hamiltonMarginalLik m ξ z` for every
simplex prior `ξ` and every real observation `z`. -/
theorem hamiltonMarginalLik_pos (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) (z : ℝ) :
    0 < hamiltonMarginalLik m ξ z := by
  have hpred_sum : hamiltonPredProb m ξ true + hamiltonPredProb m ξ false = 1 := by
    rw [← Fintype.sum_bool]
    exact sum_hamiltonPredProb_eq_one m hsum
  rw [hamiltonMarginalLik_def, Fintype.sum_bool]
  by_cases ht : 0 < hamiltonPredProb m ξ true
  · exact add_pos_of_pos_of_nonneg (hamiltonJointLik_pos m ht z)
      (hamiltonJointLik_nonneg m hξ z false)
  · have ht_le : hamiltonPredProb m ξ true ≤ 0 := le_of_not_gt ht
    have hf : 0 < hamiltonPredProb m ξ false := by linarith
    exact add_pos_of_nonneg_of_pos (hamiltonJointLik_nonneg m hξ z true)
      (hamiltonJointLik_pos m hf z)

/-- Integrability of `z ↦ hamiltonMarginalLik m ξ z` over `ℝ`. -/
@[fun_prop]
theorem integrable_hamiltonMarginalLik (m : RegimeSwitchingChain) (ξ : Bool → ℝ) :
    Integrable (hamiltonMarginalLik m ξ) := by
  have hfn : hamiltonMarginalLik m ξ = fun z =>
      hamiltonPredProb m ξ false * emissionDensity m false z +
        hamiltonPredProb m ξ true * emissionDensity m true z := by
    ext z
    simp only [hamiltonMarginalLik_eq_add, hamiltonJointLik_def]
    ring
  rw [hfn]
  exact ((integrable_emissionDensity m false).const_mul _).add
    ((integrable_emissionDensity m true).const_mul _)

/-- Reflection symmetry of `hamiltonMarginalLik m ξ` around `m.mean`. -/
@[simp]
theorem hamiltonMarginalLik_symm (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (x : ℝ) :
    hamiltonMarginalLik m ξ (m.mean - x) = hamiltonMarginalLik m ξ (m.mean + x) := by
  simp only [hamiltonMarginalLik_eq_add, hamiltonJointLik_def, emissionDensity_symm]

/-- The marginal predictive observation density `hamiltonMarginalLik m ξ` integrates to `1` over
`ℝ` whenever `∑ i, ξ i = 1`. -/
theorem integral_hamiltonMarginalLik_eq_one (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hsum : (∑ i : Bool, ξ i) = 1) :
    ∫ z, hamiltonMarginalLik m ξ z = 1 := by
  have hfn : hamiltonMarginalLik m ξ = fun z =>
      hamiltonPredProb m ξ false * emissionDensity m false z +
        hamiltonPredProb m ξ true * emissionDensity m true z := by
    ext z
    simp only [hamiltonMarginalLik_eq_add, hamiltonJointLik_def]
    ring
  rw [hfn, integral_add ((integrable_emissionDensity m false).const_mul _)
    ((integrable_emissionDensity m true).const_mul _), integral_const_mul, integral_const_mul,
    integral_emissionDensity_eq_one, integral_emissionDensity_eq_one, mul_one, mul_one]
  have hp := sum_hamiltonPredProb_eq_one m hsum
  rw [Fintype.sum_bool] at hp
  linarith

/-- One-step Hamilton filter Bayesian update:
$\hat{\xi}_{t \mid t}(j) = f(z_t, S_t = j \mid \mathcal{F}_{t-1}) / f(z_t \mid \mathcal{F}_{t-1})$.
-/
def hamiltonFilterStep (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (z : ℝ) (j : Bool) : ℝ :=
  hamiltonJointLik m ξ z j / hamiltonMarginalLik m ξ z

/-- Definitional unfolding of `hamiltonFilterStep`. -/
theorem hamiltonFilterStep_def (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (z : ℝ) (j : Bool) :
    hamiltonFilterStep m ξ z j = hamiltonJointLik m ξ z j / hamiltonMarginalLik m ξ z := rfl

/-- Evaluation of `hamiltonFilterStep` at the zero prior. -/
@[simp]
theorem hamiltonFilterStep_zero_prior (m : RegimeSwitchingChain) (z : ℝ) (j : Bool) :
    hamiltonFilterStep m (fun _ => 0) z j = 0 := by
  simp [hamiltonFilterStep_def]

/-- Nonnegativity of `hamiltonFilterStep m ξ z j` whenever `ξ` is pointwise nonnegative. -/
theorem hamiltonFilterStep_nonneg (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (z : ℝ) (j : Bool) : 0 ≤ hamiltonFilterStep m ξ z j :=
  div_nonneg (hamiltonJointLik_nonneg m hξ z j) (hamiltonMarginalLik_nonneg m hξ z)

/-- Sum preservation: for any simplex prior `ξ`, the filtered probabilities sum to `1`. -/
theorem sum_hamiltonFilterStep_eq_one (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) (z : ℝ) :
    (∑ j : Bool, hamiltonFilterStep m ξ z j) = 1 := by
  have hpos : 0 < hamiltonMarginalLik m ξ z := hamiltonMarginalLik_pos m hξ hsum z
  simp only [hamiltonFilterStep_def, ← Finset.sum_div, hamiltonMarginalLik_def]
  exact div_self hpos.ne'

/-- Upper bound `hamiltonFilterStep m ξ z j ≤ 1` for any simplex prior `ξ`. -/
theorem hamiltonFilterStep_le_one (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) (z : ℝ) (j : Bool) :
    hamiltonFilterStep m ξ z j ≤ 1 :=
  (Finset.single_le_sum (fun k _ => hamiltonFilterStep_nonneg m hξ z k)
    (Finset.mem_univ j)).trans_eq (sum_hamiltonFilterStep_eq_one m hξ hsum z)

/-- Strict positivity of `hamiltonFilterStep m ξ z j` when `ξ` is a simplex prior with
`0 < hamiltonPredProb m ξ j`. -/
theorem hamiltonFilterStep_pos (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) {j : Bool}
    (hpred : 0 < hamiltonPredProb m ξ j) (z : ℝ) :
    0 < hamiltonFilterStep m ξ z j :=
  div_pos (hamiltonJointLik_pos m hpred z) (hamiltonMarginalLik_pos m hξ hsum z)

/-- Sequential $d$-step Hamilton filter recursion starting from initial distribution `ξ₀` and
observation sequence `z : ℕ → ℝ`, updating at step `d + 1` with `z (d + 1)`. -/
def hamiltonFilteredProb (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ) :
    ℕ → Bool → ℝ
  | 0 => ξ₀
  | d + 1 => hamiltonFilterStep m (hamiltonFilteredProb m ξ₀ z d) (z (d + 1))

/-- Base case `d = 0` of `hamiltonFilteredProb`. -/
@[simp, grind =]
theorem hamiltonFilteredProb_zero (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ) :
    hamiltonFilteredProb m ξ₀ z 0 = ξ₀ := rfl

/-- Recursive step `d + 1` of `hamiltonFilteredProb`. -/
@[simp, grind =]
theorem hamiltonFilteredProb_succ (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ)
    (d : ℕ) :
    hamiltonFilteredProb m ξ₀ z (d + 1) =
      hamiltonFilterStep m (hamiltonFilteredProb m ξ₀ z d) (z (d + 1)) := rfl

/-- Definitional unfolding of `hamiltonFilteredProb`. -/
theorem hamiltonFilteredProb_def (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ) :
    hamiltonFilteredProb m ξ₀ z =
      Nat.rec ξ₀ (fun d prev => hamiltonFilterStep m prev (z (d + 1))) := by
  funext d
  induction d with
  | zero => rfl
  | succ d ih => rw [hamiltonFilteredProb_succ, ih]

/-- Pointwise nonnegativity of `hamiltonFilteredProb m ξ₀ z d` for all steps `d : ℕ`. -/
theorem hamiltonFilteredProb_nonneg (m : RegimeSwitchingChain) {ξ₀ : Bool → ℝ}
    (hξ₀ : ∀ i, 0 ≤ ξ₀ i) (z : ℕ → ℝ) (d : ℕ) (j : Bool) :
    0 ≤ hamiltonFilteredProb m ξ₀ z d j := by
  induction d generalizing j with
  | zero => exact hξ₀ j
  | succ d ih => exact hamiltonFilterStep_nonneg m ih (z (d + 1)) j

/-- Simplex normalization: `∑ j, hamiltonFilteredProb m ξ₀ z d j = 1` for all steps `d : ℕ`. -/
theorem sum_hamiltonFilteredProb_eq_one (m : RegimeSwitchingChain) {ξ₀ : Bool → ℝ}
    (hξ₀ : ∀ i, 0 ≤ ξ₀ i) (hsum : (∑ i : Bool, ξ₀ i) = 1) (z : ℕ → ℝ) (d : ℕ) :
    (∑ j : Bool, hamiltonFilteredProb m ξ₀ z d j) = 1 := by
  induction d with
  | zero => exact hsum
  | succ d ih =>
    exact sum_hamiltonFilterStep_eq_one m (hamiltonFilteredProb_nonneg m hξ₀ z d) ih (z (d + 1))

/-- Upper bound `hamiltonFilteredProb m ξ₀ z d j ≤ 1` for all steps `d : ℕ`. -/
theorem hamiltonFilteredProb_le_one (m : RegimeSwitchingChain) {ξ₀ : Bool → ℝ}
    (hξ₀ : ∀ i, 0 ≤ ξ₀ i) (hsum : (∑ i : Bool, ξ₀ i) = 1) (z : ℕ → ℝ) (d : ℕ) (j : Bool) :
    hamiltonFilteredProb m ξ₀ z d j ≤ 1 :=
  (Finset.single_le_sum (fun k _ => hamiltonFilteredProb_nonneg m hξ₀ z d k)
    (Finset.mem_univ j)).trans_eq (sum_hamiltonFilteredProb_eq_one m hξ₀ hsum z d)

/-- Strict causality of the Hamilton filter: `hamiltonFilteredProb m ξ₀ z d` depends only on
`ξ₀` and the prefix observations `z 1, ..., z d`. -/
theorem hamiltonFilteredProb_congr_prefix (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ)
    {z₁ z₂ : ℕ → ℝ} (d : ℕ) (hz : ∀ k : ℕ, 1 ≤ k → k ≤ d → z₁ k = z₂ k) :
    hamiltonFilteredProb m ξ₀ z₁ d = hamiltonFilteredProb m ξ₀ z₂ d := by
  induction d with
  | zero => rfl
  | succ d ih =>
    rw [hamiltonFilteredProb_succ, hamiltonFilteredProb_succ,
      ih (fun k hk1 hkd => hz k hk1 (Nat.le_succ_of_le hkd)),
      hz (d + 1) (Nat.succ_pos d) le_rfl]

/-- Cumulative Hamilton sample log-likelihood
$\ell_d = \sum_{k=1}^d \log f(z_k \mid z_1, \dots, z_{k-1})$ over horizon `d : ℕ`. -/
def hamiltonLogLik (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ) : ℕ → ℝ
  | 0 => 0
  | d + 1 =>
    hamiltonLogLik m ξ₀ z d +
      Real.log (hamiltonMarginalLik m (hamiltonFilteredProb m ξ₀ z d) (z (d + 1)))

/-- Base case `d = 0` of `hamiltonLogLik`. -/
@[simp, grind =]
theorem hamiltonLogLik_zero (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ) :
    hamiltonLogLik m ξ₀ z 0 = 0 := rfl

/-- Recursive step `d + 1` of `hamiltonLogLik`. -/
@[simp, grind =]
theorem hamiltonLogLik_succ (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ) (d : ℕ) :
    hamiltonLogLik m ξ₀ z (d + 1) =
      hamiltonLogLik m ξ₀ z d +
        Real.log (hamiltonMarginalLik m (hamiltonFilteredProb m ξ₀ z d) (z (d + 1))) := rfl

/-- Definitional unfolding of `hamiltonLogLik`. -/
theorem hamiltonLogLik_def (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℕ → ℝ) :
    hamiltonLogLik m ξ₀ z =
      Nat.rec 0 (fun d acc =>
        acc + Real.log (hamiltonMarginalLik m (hamiltonFilteredProb m ξ₀ z d) (z (d + 1)))) := by
  funext d
  induction d with
  | zero => rfl
  | succ d ih => rw [hamiltonLogLik_succ, ih]

/-- Strict causality of the cumulative sample log-likelihood `hamiltonLogLik m ξ₀ z d`. -/
theorem hamiltonLogLik_congr_prefix (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ)
    {z₁ z₂ : ℕ → ℝ} (d : ℕ) (hz : ∀ k : ℕ, 1 ≤ k → k ≤ d → z₁ k = z₂ k) :
    hamiltonLogLik m ξ₀ z₁ d = hamiltonLogLik m ξ₀ z₂ d := by
  induction d with
  | zero => rfl
  | succ d ih =>
    rw [hamiltonLogLik_succ, hamiltonLogLik_succ,
      ih (fun k hk1 hkd => hz k hk1 (Nat.le_succ_of_le hkd)),
      hamiltonFilteredProb_congr_prefix m ξ₀ d
        (fun k hk1 hkd => hz k hk1 (Nat.le_succ_of_le hkd)),
      hz (d + 1) (Nat.succ_pos d) le_rfl]

/-- Exponential of `hamiltonLogLik m ξ₀ z d` equals the product of the one-step predictive
marginal likelihoods over `k ∈ Finset.range d`. -/
theorem exp_hamiltonLogLik_eq_prod (m : RegimeSwitchingChain) {ξ₀ : Bool → ℝ}
    (hξ₀ : ∀ i, 0 ≤ ξ₀ i) (hsum : (∑ i : Bool, ξ₀ i) = 1) (z : ℕ → ℝ) (d : ℕ) :
    Real.exp (hamiltonLogLik m ξ₀ z d) =
      ∏ k ∈ Finset.range d,
        hamiltonMarginalLik m (hamiltonFilteredProb m ξ₀ z k) (z (k + 1)) := by
  induction d with
  | zero => simp
  | succ d ih =>
    have hpos : 0 < hamiltonMarginalLik m (hamiltonFilteredProb m ξ₀ z d) (z (d + 1)) :=
      hamiltonMarginalLik_pos m (hamiltonFilteredProb_nonneg m hξ₀ z d)
        (sum_hamiltonFilteredProb_eq_one m hξ₀ hsum z d) (z (d + 1))
    rw [hamiltonLogLik_succ, Real.exp_add, ih, Real.exp_log hpos, Finset.prod_range_succ]

/-! ### 4. Likelihood Ratio, Posterior Odds, and Variance-Ordering Monotonicity -/

/-- Closed-form Gaussian emission likelihood ratio between regimes `s₂` and `s₁`:
`emissionDensity m s₂ z / emissionDensity m s₁ z` equals
`(σ₁ / σ₂) * exp ((1/2) * (σ₁⁻² - σ₂⁻²) * (z - μ)²)`. -/
theorem emissionDensity_div_eq (m : RegimeSwitchingChain) (s₁ s₂ : Bool) (z : ℝ) :
    emissionDensity m s₂ z / emissionDensity m s₁ z =
      (m.std s₁ / m.std s₂) *
        Real.exp ((1 / 2 : ℝ) * ((m.std s₁ ^ 2)⁻¹ - (m.std s₂ ^ 2)⁻¹) * (z - m.mean) ^ 2) := by
  rw [emissionDensity_eq_inv_sqrt_two_pi m s₂ z, emissionDensity_eq_inv_sqrt_two_pi m s₁ z]
  have hpi : 0 < √(2 * π) := by positivity
  have hs₁ : 0 < m.std s₁ := m.std_pos s₁
  have hs₂ : 0 < m.std s₂ := m.std_pos s₂
  have hexp :
      Real.exp (-(z - m.mean) ^ 2 / (2 * m.std s₂ ^ 2)) /
          Real.exp (-(z - m.mean) ^ 2 / (2 * m.std s₁ ^ 2)) =
        Real.exp
          ((1 / 2 : ℝ) * ((m.std s₁ ^ 2)⁻¹ - (m.std s₂ ^ 2)⁻¹) * (z - m.mean) ^ 2) := by
    rw [← Real.exp_sub]
    congr 1
    ring
  rw [mul_div_mul_comm, hexp]
  congr 1
  field_simp [hpi.ne', hs₁.ne', hs₂.ne']

/-- Strict monotonicity of the turbulence-to-calm emission likelihood ratio with respect to
`(z - m.mean) ^ 2` whenever `m.std (calmState m) < m.std (turbulentState m)`. -/
theorem emissionLikelihoodRatio_strictMono (m : RegimeSwitchingChain)
    (hstd : m.std (calmState m) < m.std (turbulentState m)) {z₁ z₂ : ℝ}
    (hz : (z₁ - m.mean) ^ 2 < (z₂ - m.mean) ^ 2) :
    emissionDensity m (turbulentState m) z₁ / emissionDensity m (calmState m) z₁ <
      emissionDensity m (turbulentState m) z₂ / emissionDensity m (calmState m) z₂ := by
  rw [emissionDensity_div_eq m (calmState m) (turbulentState m) z₁,
    emissionDensity_div_eq m (calmState m) (turbulentState m) z₂]
  have hcs : 0 < m.std (calmState m) := m.std_pos (calmState m)
  have hts : 0 < m.std (turbulentState m) := m.std_pos (turbulentState m)
  have hsq : m.std (calmState m) ^ 2 < m.std (turbulentState m) ^ 2 :=
    sq_lt_sq' (by linarith) hstd
  have hinv : 0 < (m.std (calmState m) ^ 2)⁻¹ - (m.std (turbulentState m) ^ 2)⁻¹ :=
    sub_pos.mpr (inv_strictAnti₀ (m.std_sq_pos (calmState m)) hsq)
  refine mul_lt_mul_of_pos_left (Real.exp_lt_exp.mpr ?_) (div_pos hcs hts)
  exact mul_lt_mul_of_pos_left hz (mul_pos (by positivity) hinv)

/-- Weak monotonicity of the turbulence-to-calm emission likelihood ratio with respect to
`(z - m.mean) ^ 2`. -/
theorem emissionLikelihoodRatio_mono (m : RegimeSwitchingChain)
    {z₁ z₂ : ℝ} (hz : (z₁ - m.mean) ^ 2 ≤ (z₂ - m.mean) ^ 2) :
    emissionDensity m (turbulentState m) z₁ / emissionDensity m (calmState m) z₁ ≤
      emissionDensity m (turbulentState m) z₂ / emissionDensity m (calmState m) z₂ := by
  rcases eq_or_lt_of_le (std_calmState_le_turbulentState m) with heq | hlt
  · simp [emissionDensity_div_eq, heq]
  · rcases eq_or_lt_of_le hz with hzeq | hzlt
    · simp [emissionDensity_div_eq, hzeq]
    · exact (emissionLikelihoodRatio_strictMono m hlt hzlt).le

/-- Cross-product likelihood inequality: when `m.std (calmState m) < m.std (turbulentState m)` and
`(z₁ - m.mean) ^ 2 < (z₂ - m.mean) ^ 2`, we have
`L_turb(z₁) * L_calm(z₂) < L_turb(z₂) * L_calm(z₁)`. -/
theorem emissionDensity_turbulent_mul_calm_lt (m : RegimeSwitchingChain)
    (hstd : m.std (calmState m) < m.std (turbulentState m)) {z₁ z₂ : ℝ}
    (hz : (z₁ - m.mean) ^ 2 < (z₂ - m.mean) ^ 2) :
    emissionDensity m (turbulentState m) z₁ * emissionDensity m (calmState m) z₂ <
      emissionDensity m (turbulentState m) z₂ * emissionDensity m (calmState m) z₁ :=
  (div_lt_div_iff₀ (emissionDensity_pos m (calmState m) z₁)
    (emissionDensity_pos m (calmState m) z₂)).mp
    (emissionLikelihoodRatio_strictMono m hstd hz)

/-- Bayes posterior odds factorization for any vector `ξ` with nonzero marginal likelihood:
`hamiltonFilterStep m ξ z (turbulentState m) / hamiltonFilterStep m ξ z (calmState m)` equals the
emission likelihood ratio multiplied by the predictive prior odds. -/
theorem hamiltonFilterStep_turbulent_div_calm_of_marginalLik_ne_zero (m : RegimeSwitchingChain)
    (ξ : Bool → ℝ) {z : ℝ} (hm : hamiltonMarginalLik m ξ z ≠ 0) :
    hamiltonFilterStep m ξ z (turbulentState m) / hamiltonFilterStep m ξ z (calmState m) =
      (emissionDensity m (turbulentState m) z / emissionDensity m (calmState m) z) *
        (hamiltonPredProb m ξ (turbulentState m) / hamiltonPredProb m ξ (calmState m)) := by
  simp only [hamiltonFilterStep_def, hamiltonJointLik_def]
  rw [div_div_div_cancel_right₀ hm, mul_div_mul_comm]

/-- Bayes posterior odds factorization on the simplex: for any simplex prior `ξ`,
`hamiltonFilterStep m ξ z (turbulentState m) / hamiltonFilterStep m ξ z (calmState m)` equals the
emission likelihood ratio multiplied by the predictive prior odds. -/
theorem hamiltonFilterStep_turbulent_div_calm (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) (z : ℝ) :
    hamiltonFilterStep m ξ z (turbulentState m) / hamiltonFilterStep m ξ z (calmState m) =
      (emissionDensity m (turbulentState m) z / emissionDensity m (calmState m) z) *
        (hamiltonPredProb m ξ (turbulentState m) / hamiltonPredProb m ξ (calmState m)) :=
  hamiltonFilterStep_turbulent_div_calm_of_marginalLik_ne_zero m ξ
    (hamiltonMarginalLik_pos m hξ hsum z).ne'

/-- Closed-form difference of filtered turbulence probabilities between two observations `z₂` and
`z₁`. -/
theorem hamiltonFilterStep_turbulent_sub_eq (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) (z₁ z₂ : ℝ) :
    hamiltonFilterStep m ξ z₂ (turbulentState m) - hamiltonFilterStep m ξ z₁ (turbulentState m) =
      (hamiltonPredProb m ξ (turbulentState m) * hamiltonPredProb m ξ (calmState m) *
        (emissionDensity m (turbulentState m) z₂ * emissionDensity m (calmState m) z₁ -
          emissionDensity m (turbulentState m) z₁ * emissionDensity m (calmState m) z₂)) /
        (hamiltonMarginalLik m ξ z₂ * hamiltonMarginalLik m ξ z₁) := by
  have hm₁ : hamiltonMarginalLik m ξ z₁ ≠ 0 := (hamiltonMarginalLik_pos m hξ hsum z₁).ne'
  have hm₂ : hamiltonMarginalLik m ξ z₂ ≠ 0 := (hamiltonMarginalLik_pos m hξ hsum z₂).ne'
  rw [hamiltonFilterStep_def, hamiltonFilterStep_def, div_sub_div _ _ hm₂ hm₁]
  congr 1
  rw [hamiltonMarginalLik_eq_turbulent_add_calm m ξ z₁,
    hamiltonMarginalLik_eq_turbulent_add_calm m ξ z₂]
  simp only [hamiltonJointLik_def]
  ring

/-- Strict monotonicity of the filtered turbulence probability in `(z - m.mean) ^ 2` whenever
`m.std (calmState m) < m.std (turbulentState m)` and both one-step predicted regime probabilities
are strictly positive. -/
theorem hamiltonFilterStep_turbulent_strictMono_of_pred_pos (m : RegimeSwitchingChain)
    (hstd : m.std (calmState m) < m.std (turbulentState m)) {ξ : Bool → ℝ}
    (hpred : ∀ j : Bool, 0 < hamiltonPredProb m ξ j) {z₁ z₂ : ℝ}
    (hz : (z₁ - m.mean) ^ 2 < (z₂ - m.mean) ^ 2) :
    hamiltonFilterStep m ξ z₁ (turbulentState m) <
      hamiltonFilterStep m ξ z₂ (turbulentState m) := by
  have hL :
      emissionDensity m (turbulentState m) z₁ * emissionDensity m (calmState m) z₂ <
        emissionDensity m (turbulentState m) z₂ * emissionDensity m (calmState m) z₁ :=
    emissionDensity_turbulent_mul_calm_lt m hstd hz
  have hm₁ : 0 < hamiltonMarginalLik m ξ z₁ := by
    rw [hamiltonMarginalLik_eq_turbulent_add_calm]
    exact add_pos (hamiltonJointLik_pos m (hpred _) z₁) (hamiltonJointLik_pos m (hpred _) z₁)
  have hm₂ : 0 < hamiltonMarginalLik m ξ z₂ := by
    rw [hamiltonMarginalLik_eq_turbulent_add_calm]
    exact add_pos (hamiltonJointLik_pos m (hpred _) z₂) (hamiltonJointLik_pos m (hpred _) z₂)
  rw [hamiltonFilterStep_def, hamiltonFilterStep_def, div_lt_div_iff₀ hm₁ hm₂,
    hamiltonMarginalLik_eq_turbulent_add_calm m ξ z₁,
    hamiltonMarginalLik_eq_turbulent_add_calm m ξ z₂]
  simp only [hamiltonJointLik_def]
  have hp : 0 < hamiltonPredProb m ξ (turbulentState m) * hamiltonPredProb m ξ (calmState m) :=
    mul_pos (hpred _) (hpred _)
  nlinarith

/-- Strict monotonicity of the filtered turbulence probability in `(z - m.mean) ^ 2` for any
strictly positive prior `ξ` when every regime has at least one incoming positive transition
probability `∃ i, 0 < transProb m i j`. -/
theorem hamiltonFilterStep_turbulent_strictMono (m : RegimeSwitchingChain)
    (hstd : m.std (calmState m) < m.std (turbulentState m))
    (hreach : ∀ j : Bool, ∃ i : Bool, 0 < transProb m i j)
    {ξ : Bool → ℝ} (hξ : ∀ i, 0 < ξ i) {z₁ z₂ : ℝ}
    (hz : (z₁ - m.mean) ^ 2 < (z₂ - m.mean) ^ 2) :
    hamiltonFilterStep m ξ z₁ (turbulentState m) <
      hamiltonFilterStep m ξ z₂ (turbulentState m) :=
  hamiltonFilterStep_turbulent_strictMono_of_pred_pos m hstd
    (fun j => hamiltonPredProb_pos_of_exists_transProb_pos m hξ (hreach j)) hz

/-- Strict monotonicity of the filtered turbulence probability in `(z - m.mean) ^ 2` for any
strictly positive prior `ξ` when every regime has strictly positive persistence
`0 < m.stayProb s`. -/
theorem hamiltonFilterStep_turbulent_strictMono_of_stayProb_pos (m : RegimeSwitchingChain)
    (hstd : m.std (calmState m) < m.std (turbulentState m))
    (hstay : ∀ s, 0 < m.stayProb s) {ξ : Bool → ℝ} (hξ : ∀ i, 0 < ξ i) {z₁ z₂ : ℝ}
    (hz : (z₁ - m.mean) ^ 2 < (z₂ - m.mean) ^ 2) :
    hamiltonFilterStep m ξ z₁ (turbulentState m) <
      hamiltonFilterStep m ξ z₂ (turbulentState m) :=
  hamiltonFilterStep_turbulent_strictMono_of_pred_pos m hstd
    (hamiltonPredProb_pos_of_stayProb_pos m hstay hξ) hz

/-- Weak monotonicity of the filtered turbulence probability in `(z - m.mean) ^ 2` for every
simplex prior `ξ` without any extra transition assumptions. -/
theorem hamiltonFilterStep_turbulent_mono (m : RegimeSwitchingChain)
    {ξ : Bool → ℝ} (hξ : ∀ i, 0 ≤ ξ i) (hsum : (∑ i : Bool, ξ i) = 1) {z₁ z₂ : ℝ}
    (hz : (z₁ - m.mean) ^ 2 ≤ (z₂ - m.mean) ^ 2) :
    hamiltonFilterStep m ξ z₁ (turbulentState m) ≤
      hamiltonFilterStep m ξ z₂ (turbulentState m) := by
  rw [← sub_nonneg, hamiltonFilterStep_turbulent_sub_eq m hξ hsum z₁ z₂]
  have hm₁ : 0 < hamiltonMarginalLik m ξ z₁ := hamiltonMarginalLik_pos m hξ hsum z₁
  have hm₂ : 0 < hamiltonMarginalLik m ξ z₂ := hamiltonMarginalLik_pos m hξ hsum z₂
  have hlr :
      emissionDensity m (turbulentState m) z₁ * emissionDensity m (calmState m) z₂ ≤
        emissionDensity m (turbulentState m) z₂ * emissionDensity m (calmState m) z₁ :=
    (div_le_div_iff₀ (emissionDensity_pos m (calmState m) z₁)
      (emissionDensity_pos m (calmState m) z₂)).mp
      (emissionLikelihoodRatio_mono m hz)
  refine div_nonneg (mul_nonneg (mul_nonneg (hamiltonPredProb_nonneg m hξ _)
    (hamiltonPredProb_nonneg m hξ _)) (sub_nonneg.mpr hlr)) (mul_pos hm₂ hm₁).le

/-- Convenience form of `hamiltonFilterStep_turbulent_strictMono` expressed in terms of absolute
innovations `|z₁ - m.mean| < |z₂ - m.mean|`. -/
theorem hamiltonFilterStep_turbulent_lt_of_abs_lt (m : RegimeSwitchingChain)
    (hstd : m.std (calmState m) < m.std (turbulentState m))
    (hreach : ∀ j : Bool, ∃ i : Bool, 0 < transProb m i j)
    {ξ : Bool → ℝ} (hξ : ∀ i, 0 < ξ i) {z₁ z₂ : ℝ}
    (hz : |z₁ - m.mean| < |z₂ - m.mean|) :
    hamiltonFilterStep m ξ z₁ (turbulentState m) <
      hamiltonFilterStep m ξ z₂ (turbulentState m) :=
  hamiltonFilterStep_turbulent_strictMono m hstd hreach hξ
    (sq_lt_sq.mpr hz)

/-- Reflection symmetry of the one-step Hamilton filter around `m.mean`. -/
theorem hamiltonFilterStep_symm (m : RegimeSwitchingChain) (ξ : Bool → ℝ) (x : ℝ) (j : Bool) :
    hamiltonFilterStep m ξ (m.mean - x) j = hamiltonFilterStep m ξ (m.mean + x) j := by
  simp only [hamiltonFilterStep_def, hamiltonMarginalLik_eq_add, hamiltonJointLik_def,
    emissionDensity_symm]

/-! ### 5. Stationary Distribution, Uniqueness, Detailed Balance, and Mixture Moments -/

/-- Closed-form stationary distribution of the two-state regime-switching Markov chain:
`π false = (1 - p₁₁) / (2 - p₀₀ - p₁₁)` and `π true = (1 - p₀₀) / (2 - p₀₀ - p₁₁)`. -/
def stationaryDist (m : RegimeSwitchingChain) (j : Bool) : ℝ :=
  match j with
  | false => (1 - m.stayProb true) / (2 - m.stayProb false - m.stayProb true)
  | true => (1 - m.stayProb false) / (2 - m.stayProb false - m.stayProb true)

/-- Definitional unfolding of `stationaryDist`. -/
theorem stationaryDist_def (m : RegimeSwitchingChain) (j : Bool) :
    stationaryDist m j =
      match j with
      | false => (1 - m.stayProb true) / (2 - m.stayProb false - m.stayProb true)
      | true => (1 - m.stayProb false) / (2 - m.stayProb false - m.stayProb true) := rfl

/-- Stationary probability of state `false`. -/
@[simp, grind =]
theorem stationaryDist_false (m : RegimeSwitchingChain) :
    stationaryDist m false =
      (1 - m.stayProb true) / (2 - m.stayProb false - m.stayProb true) := rfl

/-- Stationary probability of state `true`. -/
@[simp, grind =]
theorem stationaryDist_true (m : RegimeSwitchingChain) :
    stationaryDist m true =
      (1 - m.stayProb false) / (2 - m.stayProb false - m.stayProb true) := rfl

/-- Pointwise nonnegativity of `stationaryDist m`. -/
theorem stationaryDist_nonneg (m : RegimeSwitchingChain) (j : Bool) :
    0 ≤ stationaryDist m j := by
  cases j
  · refine div_nonneg (sub_nonneg.mpr (m.stayProb_le_one true)) ?_
    linarith [m.stayProb_le_one false, m.stayProb_le_one true]
  · refine div_nonneg (sub_nonneg.mpr (m.stayProb_le_one false)) ?_
    linarith [m.stayProb_le_one false, m.stayProb_le_one true]

/-- Simplex normalization of `stationaryDist m` when `m.stayProb false + m.stayProb true < 2`. -/
theorem sum_stationaryDist_eq_one (m : RegimeSwitchingChain)
    (h : m.stayProb false + m.stayProb true < 2) :
    (∑ j : Bool, stationaryDist m j) = 1 := by
  have hpos : 0 < 2 - m.stayProb false - m.stayProb true := by linarith
  rw [Fintype.sum_bool, stationaryDist_true, stationaryDist_false]
  field_simp [hpos.ne']
  ring

/-- Upper bound `stationaryDist m j ≤ 1` whenever `m.stayProb false + m.stayProb true < 2`. -/
theorem stationaryDist_le_one (m : RegimeSwitchingChain)
    (h : m.stayProb false + m.stayProb true < 2) (j : Bool) :
    stationaryDist m j ≤ 1 :=
  (Finset.single_le_sum (fun k _ => stationaryDist_nonneg m k)
    (Finset.mem_univ j)).trans_eq (sum_stationaryDist_eq_one m h)

/-- Strict positivity of `stationaryDist m j` when both exit probabilities are positive
(`m.stayProb s < 1`). -/
theorem stationaryDist_pos (m : RegimeSwitchingChain)
    (h : ∀ s, m.stayProb s < 1) (j : Bool) :
    0 < stationaryDist m j := by
  have hdenom : 0 < 2 - m.stayProb false - m.stayProb true := by
    linarith [h false, h true]
  cases j
  · exact div_pos (sub_pos.mpr (h true)) hdenom
  · exact div_pos (sub_pos.mpr (h false)) hdenom

/-- Stationarity: `stationaryDist m` is invariant under the one-step Markov prediction operator
`hamiltonPredProb m` whenever `m.stayProb false + m.stayProb true < 2`. -/
theorem hamiltonPredProb_stationaryDist (m : RegimeSwitchingChain)
    (h : m.stayProb false + m.stayProb true < 2) :
    hamiltonPredProb m (stationaryDist m) = stationaryDist m := by
  have hpos : 0 < 2 - m.stayProb false - m.stayProb true := by linarith
  ext j
  cases j
  · rw [hamiltonPredProb_false, stationaryDist_false, stationaryDist_true]
    field_simp [hpos.ne']
    ring
  · rw [hamiltonPredProb_true, stationaryDist_false, stationaryDist_true]
    field_simp [hpos.ne']
    ring

/-- Uniqueness of the stationary distribution: when `m.stayProb false + m.stayProb true < 2`,
any unit-sum vector `stat` satisfying `hamiltonPredProb m stat = stat` equals `stationaryDist m`.
-/
theorem eq_stationaryDist_of_hamiltonPredProb_eq (m : RegimeSwitchingChain)
    (h : m.stayProb false + m.stayProb true < 2) {stat : Bool → ℝ}
    (hsum : (∑ j : Bool, stat j) = 1) (hstat : hamiltonPredProb m stat = stat) :
    stat = stationaryDist m := by
  have hpos : 0 < 2 - m.stayProb false - m.stayProb true := by linarith
  have hstat_sum : stat true + stat false = 1 := by rwa [← Fintype.sum_bool]
  have hstat_false :
      m.stayProb false * stat false + (1 - m.stayProb true) * stat true = stat false := by
    simpa [hamiltonPredProb_false] using congrFun hstat false
  have h_true_eq : stat true = 1 - stat false := by linarith
  have h_false_eq : stat false = 1 - stat true := by linarith
  ext j
  cases j
  · rw [stationaryDist_false, eq_div_iff hpos.ne']
    rw [h_true_eq] at hstat_false
    linear_combination -hstat_false
  · rw [stationaryDist_true, eq_div_iff hpos.ne']
    rw [h_false_eq] at hstat_false
    linear_combination hstat_false

/-- Detailed balance (time reversibility) of every two-state regime-switching chain with respect
to `stationaryDist m`. -/
theorem stationaryDist_detailed_balance (m : RegimeSwitchingChain)
    (h : m.stayProb false + m.stayProb true < 2) (i j : Bool) :
    stationaryDist m i * transProb m i j = stationaryDist m j * transProb m j i := by
  have hpos : 0 < 2 - m.stayProb false - m.stayProb true := by linarith
  cases i <;> cases j
  · rfl
  · simp only [stationaryDist_false, stationaryDist_true, transProb_false_true,
      transProb_true_false]
    field_simp [hpos.ne']
  · simp only [stationaryDist_false, stationaryDist_true, transProb_false_true,
      transProb_true_false]
    field_simp [hpos.ne']
  · rfl

private theorem integrable_mul_emissionDensity (m : RegimeSwitchingChain) (s : Bool) :
    Integrable (fun z : ℝ => z * emissionDensity m s z) := by
  have hmem : MemLp (fun z : ℝ => z) 2 (emissionMeasure m s) :=
    memLp_id_gaussianReal 2
  have hint : Integrable (fun z : ℝ => z) (emissionMeasure m s) :=
    hmem.integrable one_le_two
  rw [emissionMeasure_def, gaussianReal_of_var_ne_zero _ (m.varNNReal_ne_zero s),
    integrable_withDensity_iff (measurable_gaussianPDF _ _)
      (ae_of_all _ fun _ => gaussianPDF_lt_top)] at hint
  simpa [emissionDensity_def, smul_eq_mul, mul_comm] using hint

private theorem integrable_sq_sub_mean_emissionDensity (m : RegimeSwitchingChain) (s : Bool) :
    Integrable (fun z : ℝ => (z - m.mean) ^ 2 * emissionDensity m s z) := by
  have hmem : MemLp (fun z : ℝ => z) 2 (emissionMeasure m s) :=
    memLp_id_gaussianReal 2
  have hsub : MemLp (fun z : ℝ => z - m.mean) 2 (emissionMeasure m s) :=
    hmem.sub (memLp_const m.mean)
  have hsq : Integrable (fun z : ℝ => (z - m.mean) ^ 2) (emissionMeasure m s) :=
    (memLp_two_iff_integrable_sq hsub.aestronglyMeasurable).mp hsub
  rw [emissionMeasure_def, gaussianReal_of_var_ne_zero _ (m.varNNReal_ne_zero s),
    integrable_withDensity_iff (measurable_gaussianPDF _ _)
      (ae_of_all _ fun _ => gaussianPDF_lt_top)] at hsq
  simpa [emissionDensity_def, smul_eq_mul, mul_comm] using hsq

/-- First moment of the predictive Gaussian mixture density `hamiltonMarginalLik m ξ`:
$\int_{\mathbb{R}} z \, f(z \mid \xi)\,\mathrm{d}z = \mu$ for any unit-sum `ξ`. -/
theorem integral_mul_hamiltonMarginalLik_eq_mean (m : RegimeSwitchingChain) {ξ : Bool → ℝ}
    (hsum : (∑ i : Bool, ξ i) = 1) :
    ∫ z, z * hamiltonMarginalLik m ξ z = m.mean := by
  have hfn : (fun z => z * hamiltonMarginalLik m ξ z) = fun z =>
      hamiltonPredProb m ξ false * (z * emissionDensity m false z) +
        hamiltonPredProb m ξ true * (z * emissionDensity m true z) := by
    ext z
    simp only [hamiltonMarginalLik_eq_add, hamiltonJointLik_def]
    ring
  rw [hfn, integral_add ((integrable_mul_emissionDensity m false).const_mul _)
    ((integrable_mul_emissionDensity m true).const_mul _), integral_const_mul, integral_const_mul,
    integral_mul_emissionDensity_eq_mean m false, integral_mul_emissionDensity_eq_mean m true]
  have hp := sum_hamiltonPredProb_eq_one m hsum
  rw [Fintype.sum_bool] at hp
  calc
    hamiltonPredProb m ξ false * m.mean + hamiltonPredProb m ξ true * m.mean
        = (hamiltonPredProb m ξ true + hamiltonPredProb m ξ false) * m.mean := by ring
    _ = m.mean := by rw [hp, one_mul]

/-- Second central moment (predictive variance) of the Gaussian mixture density
`hamiltonMarginalLik m ξ`:
$\int_{\mathbb{R}} (z - \mu)^2 \, f(z \mid \xi)\,\mathrm{d}z = \sum_j \sigma_j^2 \hat{\xi}(j)$.
-/
theorem integral_sq_sub_mean_hamiltonMarginalLik (m : RegimeSwitchingChain) (ξ : Bool → ℝ) :
    ∫ z, (z - m.mean) ^ 2 * hamiltonMarginalLik m ξ z =
      ∑ j : Bool, m.std j ^ 2 * hamiltonPredProb m ξ j := by
  have hfn : (fun z => (z - m.mean) ^ 2 * hamiltonMarginalLik m ξ z) = fun z =>
      hamiltonPredProb m ξ false * ((z - m.mean) ^ 2 * emissionDensity m false z) +
        hamiltonPredProb m ξ true * ((z - m.mean) ^ 2 * emissionDensity m true z) := by
    ext z
    simp only [hamiltonMarginalLik_eq_add, hamiltonJointLik_def]
    ring
  rw [hfn, integral_add ((integrable_sq_sub_mean_emissionDensity m false).const_mul _)
    ((integrable_sq_sub_mean_emissionDensity m true).const_mul _), integral_const_mul,
    integral_const_mul, integral_sq_sub_mean_emissionDensity m false,
    integral_sq_sub_mean_emissionDensity m true, Fintype.sum_bool]
  ring

/-- Stationary second central moment of the unconditional Gaussian mixture density:
$\int_{\mathbb{R}} (z - \mu)^2 \, f(z \mid \pi)\,\mathrm{d}z = \sum_j \sigma_j^2 \pi_j$
whenever `m.stayProb false + m.stayProb true < 2`. -/
theorem integral_sq_sub_mean_hamiltonMarginalLik_stationaryDist (m : RegimeSwitchingChain)
    (h : m.stayProb false + m.stayProb true < 2) :
    ∫ z, (z - m.mean) ^ 2 * hamiltonMarginalLik m (stationaryDist m) z =
      ∑ j : Bool, m.std j ^ 2 * stationaryDist m j := by
  rw [integral_sq_sub_mean_hamiltonMarginalLik, hamiltonPredProb_stationaryDist m h]

/-! ### 6. Concrete Non-Degenerate Two-State Witness -/

/-- Benchmark non-degenerate two-state Gaussian regime-switching chain with mean `0`, calm
standard deviation `1 / 2` (`false`), turbulent standard deviation `2` (`true`), calm persistence
`9 / 10`, and turbulent persistence `4 / 5`. -/
def benchmarkChain : RegimeSwitchingChain where
  mean := 0
  std s := if s then 2 else 1 / 2
  std_pos s := by cases s <;> norm_num
  stayProb s := if s then 4 / 5 else 9 / 10
  stayProb_nonneg s := by cases s <;> norm_num
  stayProb_le_one s := by cases s <;> norm_num

/-- Definitional unfolding of `benchmarkChain`. -/
theorem benchmarkChain_def :
    benchmarkChain = {
      mean := 0
      std := fun s => if s then 2 else 1 / 2
      std_pos := fun s => by cases s <;> norm_num
      stayProb := fun s => if s then 4 / 5 else 9 / 10
      stayProb_nonneg := fun s => by cases s <;> norm_num
      stayProb_le_one := fun s => by cases s <;> norm_num
    } := rfl

/-- The turbulent state of `benchmarkChain` is `true`. -/
@[simp]
theorem turbulentState_benchmarkChain : turbulentState benchmarkChain = true := by
  rw [turbulentState_eq_true_iff]
  simp [benchmarkChain_def]
  norm_num

/-- The calm state of `benchmarkChain` is `false`. -/
@[simp]
theorem calmState_benchmarkChain : calmState benchmarkChain = false := by
  simp [calmState_def]

/-- Exact stationary distribution of `benchmarkChain`: `π false = 2 / 3` and `π true = 1 / 3`. -/
theorem benchmarkChain_stationaryDist :
    stationaryDist benchmarkChain false = 2 / 3 ∧
      stationaryDist benchmarkChain true = 1 / 3 := by
  simp only [stationaryDist_false, stationaryDist_true, benchmarkChain_def]
  norm_num

/-- Concrete calm-to-turbulent Hamilton filter transition witness: on `benchmarkChain`, starting
from the calm prior `ξ₀ false = 9 / 10`, `ξ₀ true = 1 / 10 ≤ 1 / 2`, a single large innovation
`z = 3` drives the filtered turbulence probability strictly above `1 / 2`. -/
theorem exists_calm_to_turbulent_hamiltonFilter_witness :
    ∃ (m : RegimeSwitchingChain) (ξ₀ : Bool → ℝ) (z : ℝ),
      (∀ s, 0 ≤ ξ₀ s) ∧ (∑ s : Bool, ξ₀ s) = 1 ∧
      ξ₀ (turbulentState m) ≤ 1 / 2 ∧
      1 / 2 < hamiltonFilterStep m ξ₀ z (turbulentState m) := by
  refine ⟨benchmarkChain, fun s => if s then 1 / 10 else 9 / 10, 3, ?_, ?_, ?_, ?_⟩
  · intro s
    cases s <;> norm_num
  · rw [Fintype.sum_bool]
    norm_num
  · rw [turbulentState_benchmarkChain]
    norm_num
  · rw [turbulentState_benchmarkChain]
    have hξ : ∀ s, 0 ≤ (fun s : Bool => if s then (1 / 10 : ℝ) else 9 / 10) s := by
      intro s
      cases s <;> norm_num
    have hsum :
        (∑ s : Bool, (fun s : Bool => if s then (1 / 10 : ℝ) else 9 / 10) s) = 1 := by
      rw [Fintype.sum_bool]
      norm_num
    have hm_pos :
        0 < hamiltonMarginalLik benchmarkChain (fun s => if s then 1 / 10 else 9 / 10) 3 :=
      hamiltonMarginalLik_pos benchmarkChain hξ hsum 3
    rw [hamiltonFilterStep_def, lt_div_iff₀ hm_pos, hamiltonMarginalLik_eq_add]
    suffices hlt :
        hamiltonJointLik benchmarkChain (fun s => if s then 1 / 10 else 9 / 10) 3 false <
          hamiltonJointLik benchmarkChain (fun s => if s then 1 / 10 else 9 / 10) 3 true by
      linarith
    have hp_false :
        hamiltonPredProb benchmarkChain (fun s => if s then 1 / 10 else 9 / 10) false =
          83 / 100 := by
      simp [benchmarkChain_def]
      norm_num
    have hp_true :
        hamiltonPredProb benchmarkChain (fun s => if s then 1 / 10 else 9 / 10) true =
          17 / 100 := by
      simp [benchmarkChain_def]
      norm_num
    have hd_false :
        emissionDensity benchmarkChain false 3 =
          (√(π / 2))⁻¹ * Real.exp (-18) := by
      rw [emissionDensity_eq]
      simp only [benchmarkChain_def, Bool.false_eq_true, ↓reduceIte, sub_zero]
      have hsq2 : (2 : ℝ) * π * (1 / 2 : ℝ) ^ 2 = π / 2 := by ring
      have hexp18 : -(3 : ℝ) ^ 2 / (2 * (1 / 2 : ℝ) ^ 2) = -18 := by norm_num
      rw [hsq2, hexp18]
    have hd_true :
        emissionDensity benchmarkChain true 3 =
          (1 / 4 : ℝ) * (√(π / 2))⁻¹ * Real.exp (-9 / 8) := by
      rw [emissionDensity_eq]
      simp only [benchmarkChain_def, ↓reduceIte, sub_zero]
      have hsq8 : √(2 * π * (2 : ℝ) ^ 2) = 4 * √(π / 2) := by
        have h16 : (2 : ℝ) * π * (2 : ℝ) ^ 2 = 4 ^ 2 * (π / 2) := by ring
        rw [h16, Real.sqrt_mul (by positivity), Real.sqrt_sq (by positivity)]
      rw [hsq8, mul_inv]
      ring_nf
    rw [hamiltonJointLik_def, hamiltonJointLik_def, hp_false, hp_true, hd_false, hd_true]
    have hsqrt_pos : 0 < (√(π / 2))⁻¹ := by positivity
    have hexp_neg_pos : 0 < Real.exp (-18) := Real.exp_pos _
    have hexp_half : (151 / 16 : ℝ) ≤ Real.exp (135 / 16) := by
      linarith [Real.add_one_le_exp (135 / 16 : ℝ)]
    have hexp_sq : (22801 / 256 : ℝ) ≤ Real.exp (135 / 8) := by
      have h135 : (135 / 8 : ℝ) = 135 / 16 + 135 / 16 := by ring
      rw [h135, Real.exp_add]
      nlinarith
    have hexp_rel :
        (83 / 100 : ℝ) * Real.exp (-18) < (17 / 400 : ℝ) * Real.exp (-9 / 8) := by
      have hmul :
          (83 / 100 : ℝ) * Real.exp (-18) <
            ((17 / 400 : ℝ) * Real.exp (135 / 8)) * Real.exp (-18) := by
        refine mul_lt_mul_of_pos_right ?_ hexp_neg_pos
        linarith
      have hcomb :
          ((17 / 400 : ℝ) * Real.exp (135 / 8)) * Real.exp (-18) =
            (17 / 400 : ℝ) * Real.exp (-9 / 8) := by
        rw [mul_assoc, ← Real.exp_add]
        norm_num
      exact hmul.trans_eq hcomb
    calc
      ((√(π / 2))⁻¹ * Real.exp (-18)) * (83 / 100 : ℝ)
          = (√(π / 2))⁻¹ * ((83 / 100 : ℝ) * Real.exp (-18)) := by ring
      _ < (√(π / 2))⁻¹ * ((17 / 400 : ℝ) * Real.exp (-9 / 8)) :=
        mul_lt_mul_of_pos_left hexp_rel hsqrt_pos
      _ = ((1 / 4 : ℝ) * (√(π / 2))⁻¹ * Real.exp (-9 / 8)) * (17 / 100 : ℝ) := by ring

end ProbabilityTheory
