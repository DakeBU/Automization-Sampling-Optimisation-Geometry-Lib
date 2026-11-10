import AutoSamplingTheory.TechnicalLemmas.Probability.StdGaussianQuadraticMGF
import Mathlib.Analysis.SpecialFunctions.Log.Deriv
import Mathlib.Probability.Moments.Basic

/-! The baseline Gaussian shell bound in Zhou–Suzuki, arXiv:2611.05813v1,
§6.2, Eq. (53). This is a statement about the unweighted product baseline,
not the target or the tilted reference marginal. -/

namespace AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.BaselineShell

open MeasureTheory ProbabilityTheory Set
open AutoSamplingTheory.TechnicalLemmas.Probability.StdGaussianQuadraticMGF

noncomputable section

private theorem block_eq_scaled_stdGaussian (n : ℕ) :
    (Measure.pi (fun _ : Fin n ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2) =
      (stdGaussian (EuclideanSpace ℝ (Fin n))).map
        (fun z ↦ Real.sqrt (2 / 3) • z) := by
  let T : (Fin n → ℝ) → (Fin n → ℝ) := fun x i ↦ Real.sqrt (2 / 3) * x i
  have hs : (gaussianReal 0 1).map (fun t : ℝ ↦ Real.sqrt (2 / 3) * t) =
      gaussianReal 0 (2 / 3) := by
    rw [gaussianReal_map_const_mul]
    congr 1
    · simp
    · apply NNReal.eq
      change (Real.sqrt (2 / 3)) ^ 2 * 1 = 2 / 3
      rw [mul_one, Real.sq_sqrt (by norm_num)]
  have hp : (Measure.pi (fun _ : Fin n ↦ gaussianReal 0 1)).map T =
      Measure.pi (fun _ : Fin n ↦ gaussianReal 0 (2 / 3)) := by
    rw [Measure.pi_map_pi (fun _ ↦ by fun_prop)]
    simp_rw [hs]
  have hpack : Measurable (WithLp.toLp 2 : (Fin n → ℝ) → EuclideanSpace ℝ (Fin n)) :=
    (MeasurableEquiv.toLp 2 (Fin n → ℝ)).measurable
  rw [← hp, ← map_pi_eq_stdGaussian,
    Measure.map_map hpack (by fun_prop : Measurable T),
    Measure.map_map (by fun_prop) hpack]
  rfl

private theorem stdGaussian_tilt_at (n : ℕ) {a : ℝ} (ha : 0 < a) :
    let E := EuclideanSpace ℝ (Fin n)
    let t := (a - 1) / (2 * a)
    Integrable (fun x : E ↦ Real.exp (t * ‖x‖ ^ 2)) (stdGaussian E) ∧
      Real.exp (-t * (a * n)) * mgf (fun x : E ↦ ‖x‖ ^ 2) (stdGaussian E) t =
        Real.exp (-(n : ℝ) * ((a - 1 - Real.log a) / 2)) := by
  let E := EuclideanSpace ℝ (Fin n)
  let t := (a - 1) / (2 * a)
  have ht : t < 1 / 2 := by
    dsimp [t]
    rw [div_lt_iff₀ (by positivity : 0 < 2 * a)]
    linarith
  obtain ⟨hi, hm⟩ := integrable_exp_mul_norm_sq_and_integral_stdGaussian (E := E) t ht
  refine ⟨hi, ?_⟩
  change Real.exp (-t * (a * n)) * mgf (fun x : E ↦ ‖x‖ ^ 2) (stdGaussian E) t = _
  have hb : 1 - 2 * t = a⁻¹ := by
    dsimp [t]
    field_simp
    ring
  have hd : Module.finrank ℝ E = n := by simp [E]
  have hta : t * a = (a - 1) / 2 := by
    dsimp [t]
    field_simp
  rw [mgf, hm, hb, Real.sqrt_inv, inv_inv, hd,
    ← Real.exp_log (Real.sqrt_pos.2 ha), ← Real.exp_nat_mul, Real.log_sqrt ha.le,
    ← Real.exp_add]
  congr 1
  rw [neg_mul, ← mul_assoc, hta]
  ring

private theorem lower_rate :
    (1 / 150 : ℝ) ≤ (27 / 32 - 1 - Real.log (27 / 32)) / 2 := by
  have h := Real.sum_range_le_log_div (x := (5 / 59 : ℝ)) (by norm_num) (by norm_num) 2
  rw [show (1 + (5 / 59 : ℝ)) / (1 - 5 / 59) = (27 / 32)⁻¹ by norm_num,
    Real.log_inv] at h
  norm_num [Finset.sum_range_succ] at h
  linarith

private theorem upper_rate :
    (1 / 150 : ℝ) ≤ (243 / 200 - 1 - Real.log (243 / 200)) / 2 := by
  have h := Real.log_div_le_sum_range_add (x := (43 / 443 : ℝ)) (by norm_num) (by norm_num) 2
  rw [show (1 + (43 / 443 : ℝ)) / (1 - 43 / 443) = 243 / 200 by norm_num] at h
  norm_num [Finset.sum_range_succ] at h
  linarith

private theorem block_measureReal_bad_le (n : ℕ+) :
    let E := EuclideanSpace ℝ (Fin n.val)
    let ν : Measure E := (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map
      (WithLp.toLp 2)
    ν.real {z | ¬ ‖z‖ / Real.sqrt (n.val : ℝ) ∈ Icc (3 / 4 : ℝ) (9 / 10)} ≤
      2 * Real.exp (-(n.val : ℝ) / 150) := by
  let E := EuclideanSpace ℝ (Fin n.val)
  let μ := stdGaussian E
  let T : E → E := fun z ↦ Real.sqrt (2 / 3) • z
  let r := Real.sqrt (n.val : ℝ)
  let B : Set E := {z | ¬ ‖z‖ / r ∈ Icc (3 / 4 : ℝ) (9 / 10)}
  let ALo : Set E := {z | ‖z‖ ^ 2 ≤ (27 / 32 : ℝ) * n.val}
  let AHi : Set E := {z | (243 / 200 : ℝ) * n.val ≤ ‖z‖ ^ 2}
  have hr0 : 0 < r := by dsimp [r]; positivity
  have hr2 : r ^ 2 = (n.val : ℝ) := Real.sq_sqrt (by positivity)
  have hB : MeasurableSet B :=
    (measurableSet_Icc.preimage (by fun_prop : Measurable (fun z : E ↦ ‖z‖ / r))).compl
  have hsub : T ⁻¹' B ⊆ ALo ∪ AHi := by
    intro z hz
    change ¬ ‖T z‖ / r ∈ Icc (3 / 4 : ℝ) (9 / 10) at hz
    rw [show ‖T z‖ = Real.sqrt (2 / 3) * ‖z‖ by
      dsimp [T]
      rw [norm_smul, Real.norm_eq_abs, abs_of_nonneg (Real.sqrt_nonneg _)]] at hz
    rcases not_and_or.mp hz with hlo | hhi
    · left
      have hl : Real.sqrt (2 / 3) * ‖z‖ ≤ (3 / 4) * r :=
        (div_le_iff₀ hr0).mp (le_of_not_ge hlo)
      have hs := pow_le_pow_left₀ (by positivity : 0 ≤ Real.sqrt (2 / 3) * ‖z‖) hl 2
      rw [mul_pow, mul_pow, Real.sq_sqrt (by norm_num : 0 ≤ (2 / 3 : ℝ)), hr2] at hs
      change ‖z‖ ^ 2 ≤ (27 / 32 : ℝ) * n.val
      linarith
    · right
      have hu : (9 / 10) * r ≤ Real.sqrt (2 / 3) * ‖z‖ :=
        (le_div_iff₀ hr0).mp (le_of_not_ge hhi)
      have hs := pow_le_pow_left₀ (by positivity : 0 ≤ (9 / 10) * r) hu 2
      rw [mul_pow, mul_pow, hr2, Real.sq_sqrt (by norm_num : 0 ≤ (2 / 3 : ℝ))] at hs
      change (243 / 200 : ℝ) * n.val ≤ ‖z‖ ^ 2
      linarith
  have hlo : μ.real ALo ≤ Real.exp (-(n.val : ℝ) / 150) := by
    obtain ⟨hi, he⟩ := stdGaussian_tilt_at n.val (a := 27 / 32) (by norm_num)
    have htail := measure_le_le_exp_mul_mgf ((27 / 32 : ℝ) * n.val)
      (by norm_num : ((27 / 32 : ℝ) - 1) / (2 * (27 / 32)) ≤ 0) hi
    rw [he] at htail
    refine htail.trans (Real.exp_le_exp.mpr ?_)
    have h := mul_le_mul_of_nonneg_left lower_rate (show 0 ≤ (n.val : ℝ) by positivity)
    linarith
  have hhi : μ.real AHi ≤ Real.exp (-(n.val : ℝ) / 150) := by
    obtain ⟨hi, he⟩ := stdGaussian_tilt_at n.val (a := 243 / 200) (by norm_num)
    have htail := measure_ge_le_exp_mul_mgf ((243 / 200 : ℝ) * n.val)
      (by norm_num : 0 ≤ ((243 / 200 : ℝ) - 1) / (2 * (243 / 200))) hi
    rw [he] at htail
    refine htail.trans (Real.exp_le_exp.mpr ?_)
    have h := mul_le_mul_of_nonneg_left upper_rate (show 0 ≤ (n.val : ℝ) by positivity)
    linarith
  change ((Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map
    (WithLp.toLp 2)).real B ≤ _
  rw [block_eq_scaled_stdGaussian, Measure.real, Measure.map_apply (by fun_prop : Measurable T) hB]
  change μ.real (T ⁻¹' B) ≤ _
  calc
    μ.real (T ⁻¹' B) ≤ μ.real (ALo ∪ AHi) := measureReal_mono hsub
    _ ≤ μ.real ALo + μ.real AHi := measureReal_union_le _ _
    _ ≤ _ := by linarith

/-- The baseline Gaussian probability of leaving the closed block shell is
bounded by the source constant in Eq. (53). -/
theorem baselineGaussian_measureReal_compl_shell_le (n : ℕ+) (h : ℕ) :
    let X := Fin (h + 1) → EuclideanSpace ℝ (Fin n.val)
    let γ : Measure X := Measure.pi fun _ : Fin (h + 1) ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let R : Set X := {x | ∀ j : Fin (h + 1),
      ‖x j‖ / Real.sqrt (n.val : ℝ) ∈ Set.Icc (3 / 4 : ℝ) (9 / 10)}
    γ.real Rᶜ ≤ 2 * ((h : ℝ) + 1) * Real.exp (-(n.val : ℝ) / 150) := by
  let E := EuclideanSpace ℝ (Fin n.val)
  let X := Fin (h + 1) → E
  let ν : Measure E := (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map
    (WithLp.toLp 2)
  let γ : Measure X := Measure.pi (fun _ : Fin (h + 1) ↦ ν)
  let r := Real.sqrt (n.val : ℝ)
  let B : Set E := {z | ¬ ‖z‖ / r ∈ Icc (3 / 4 : ℝ) (9 / 10)}
  let R : Set X := {x | ∀ j : Fin (h + 1), ‖x j‖ / r ∈ Icc (3 / 4 : ℝ) (9 / 10)}
  have hB : MeasurableSet B :=
    (measurableSet_Icc.preimage (by fun_prop : Measurable (fun z : E ↦ ‖z‖ / r))).compl
  have : IsProbabilityMeasure ν := Measure.isProbabilityMeasure_map
    ((MeasurableEquiv.toLp 2 (Fin n.val → ℝ)).measurable.aemeasurable)
  have : IsProbabilityMeasure γ := show IsProbabilityMeasure (Measure.pi fun _ : Fin (h + 1) ↦ ν)
    from inferInstance
  have heq : Rᶜ = ⋃ j : Fin (h + 1), (fun x : X ↦ x j) ⁻¹' B := by
    ext x
    simp [R, B]
  have hm (j : Fin (h + 1)) : γ.real ((fun x : X ↦ x j) ⁻¹' B) = ν.real B := by
    have hp := measurePreserving_eval (fun _ : Fin (h + 1) ↦ ν) j
    change (γ ((fun x : X ↦ x j) ⁻¹' B)).toReal = (ν B).toReal
    rw [← Measure.map_apply hp.measurable hB, hp.map_eq]
  have hb : ν.real B ≤ 2 * Real.exp (-(n.val : ℝ) / 150) := block_measureReal_bad_le n
  change γ.real Rᶜ ≤ _
  rw [heq]
  calc
    γ.real (⋃ j : Fin (h + 1), (fun x : X ↦ x j) ⁻¹' B) ≤
        ∑ j : Fin (h + 1), γ.real ((fun x : X ↦ x j) ⁻¹' B) :=
      measureReal_iUnion_fintype_le _
    _ ≤ ∑ _j : Fin (h + 1), 2 * Real.exp (-(n.val : ℝ) / 150) :=
      Finset.sum_le_sum fun j _ ↦ (hm j).trans_le hb
    _ = _ := by simp; ring

end

end AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.BaselineShell
