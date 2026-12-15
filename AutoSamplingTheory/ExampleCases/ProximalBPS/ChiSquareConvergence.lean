import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepDensity
import AutoSamplingTheory.ExampleCases.ProximalBPS.LyapunovDecay

/-!
# PBPS Theorem 3.5: `χ²` convergence of the ideal chain

Chen, Chewi, Lu and Zhang, arXiv:2609.06905v1, Section 3.3, (3.12)–(3.15); proof at the end of
Appendix B.3.

Lemma B.4 is iterated over a block of steps, transferred to the adjoint, which moves densities
(Appendix D.1), and read as a bound for the `χ²` divergence and for the position marginal.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence
open MeasureTheory ProbabilityTheory InnerProductSpace ContinuousLinearMap
open scoped ENNReal NNReal RealInnerProductSpace
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
open private gap_le_quarter from AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalHalfTurnBound
open private one_le_log_inv selected_operators same_average from
  AutoSamplingTheory.ExampleCases.ProximalBPS.LyapunovDecay
noncomputable section

/-- A function that decreases by a fixed factor along a map and is comparable with the squared norm
gives geometric decay of the squared norm. -/
private theorem norm_decay_of_one_step {F : Type*} [NormedAddCommGroup F] [NormedSpace ℝ F]
    (K : F →L[ℝ] F) (L : F → ℝ) (good : F → Prop) {t : ℝ} (ht : 0 ≤ t)
    (h : ∀ f, good f → good (K f) ∧ 1 / 2 * ‖f‖ ^ 2 ≤ L f ∧ L f ≤ 3 / 2 * ‖f‖ ^ 2 ∧ L (K f) ≤ t * L f)
    (f : F) (hf : good f) (n : ℕ) : ‖(K ^ n) f‖ ^ 2 ≤ 3 * t ^ n * ‖f‖ ^ 2 := by
  have key : good ((K ^ n) f) ∧ L ((K ^ n) f) ≤ t ^ n * L f := by
    induction n with
    | zero => exact ⟨hf, by simp⟩
    | succ n ih =>
      rw [pow_succ']
      change good (K ((K ^ n) f)) ∧ L (K ((K ^ n) f)) ≤ t ^ (n + 1) * L f
      refine ⟨(h _ ih.1).1, (h _ ih.1).2.2.2.trans ?_⟩
      calc
        t * L ((K ^ n) f) ≤ t * (t ^ n * L f) := mul_le_mul_of_nonneg_left ih.2 ht
        _ = t ^ (n + 1) * L f := by ring
  have h1 := (h _ key.1).2.1
  have h2 := mul_le_mul_of_nonneg_left (h f hf).2.2.1 (pow_nonneg ht n)
  linarith only [h1, h2, key.2]

/-- A fixed vector of `C` is fixed by every power of `C`. -/
private theorem pow_fixed {F : Type*} [NormedAddCommGroup F] [NormedSpace ℝ F] (C : F →L[ℝ] F) {x : F}
    (h : C x = x) (n : ℕ) : (C ^ n) x = x := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [pow_succ]
    change (C ^ n) (C x) = x
    rw [h, ih]

/-- The adjoint remark of Appendix D.1. If `N` steps of `C` contract the vectors orthogonal to a
fixed vector, then so do `N` steps of the adjoint, and `j` such blocks contract `j` times. -/
private theorem adjoint_block_decay {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    [CompleteSpace F] (C : F →L[ℝ] F) (one : F) (hone : C one = one) {N : ℕ} {t : ℝ} (ht : 0 ≤ t)
    (block : ∀ f, ⟪one, f⟫ = 0 → ‖(C ^ N) f‖ ^ 2 ≤ t * ‖f‖ ^ 2)
    (g : F) (hg : ⟪one, g⟫ = 0) (j : ℕ) :
    ‖(adjoint C ^ (j * N)) g‖ ^ 2 ≤ t ^ j * ‖g‖ ^ 2 := by
  have pairing (n : ℕ) (x y : F) : ⟪(adjoint C ^ n) x, y⟫ = ⟪x, (C ^ n) y⟫ := by
    induction n generalizing x y with
    | zero => rfl
    | succ n ih =>
      rw [pow_succ, pow_succ']
      change ⟪(adjoint C ^ n) (adjoint C x), y⟫ = ⟪x, C ((C ^ n) y)⟫
      rw [ih, adjoint_inner_left]
  have mean (n : ℕ) (x : F) (hx : ⟪one, x⟫ = 0) : ⟪one, (adjoint C ^ n) x⟫ = 0 := by
    rw [real_inner_comm, pairing, pow_fixed C hone, real_inner_comm, hx]
  have single (x : F) (hx : ⟪one, x⟫ = 0) : ‖(adjoint C ^ N) x‖ ^ 2 ≤ t * ‖x‖ ^ 2 := by
    have h1 : ‖(adjoint C ^ N) x‖ ^ 2 ≤ ‖x‖ * ‖(C ^ N) ((adjoint C ^ N) x)‖ := by
      rw [← real_inner_self_eq_norm_sq, pairing]
      exact real_inner_le_norm _ _
    have h2 := block _ (mean N x hx)
    generalize (adjoint C ^ N) x = w at h1 h2 ⊢
    rcases (sq_nonneg ‖w‖).eq_or_lt with h0 | h0
    · rw [← h0]
      positivity
    · refine le_of_mul_le_mul_right ?_ h0
      calc
        ‖w‖ ^ 2 * ‖w‖ ^ 2 ≤ (‖x‖ * ‖(C ^ N) w‖) * (‖x‖ * ‖(C ^ N) w‖) :=
          mul_self_le_mul_self h0.le h1
        _ = ‖x‖ ^ 2 * ‖(C ^ N) w‖ ^ 2 := by ring
        _ ≤ ‖x‖ ^ 2 * (t * ‖w‖ ^ 2) := mul_le_mul_of_nonneg_left h2 (sq_nonneg _)
        _ = t * ‖x‖ ^ 2 * ‖w‖ ^ 2 := by ring
  induction j with
  | zero => simp
  | succ j ih =>
    rw [Nat.succ_mul, add_comm, pow_add]
    change ‖(adjoint C ^ N) ((adjoint C ^ (j * N)) g)‖ ^ 2 ≤ _
    calc
      _ ≤ t * ‖(adjoint C ^ (j * N)) g‖ ^ 2 := single _ (mean _ g hg)
      _ ≤ t * (t ^ j * ‖g‖ ^ 2) := mul_le_mul_of_nonneg_left ih ht
      _ = t ^ (j + 1) * ‖g‖ ^ 2 := by ring

section density
variable {X : Type*} [MeasurableSpace X] (J : Measure X) [IsProbabilityMeasure J]

omit [IsProbabilityMeasure J] in
/-- Definition D.2, iterated: after `n` steps the density is the `n`-th power of the adjoint of the
observable operator, applied to the initial density. -/
private theorem density_after_steps (K : Kernel X X) [IsMarkovKernel K]
    (C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J)
    (step : ∀ ν : Measure X, IsProbabilityMeasure ν → ν ≪ J →
      ∀ hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J, K ∘ₘ ν ≪ J ∧
        (fun z => ((K ∘ₘ ν).rnDeriv J z).toReal) =ᵐ[J] adjoint C (hd.toLp _))
    (ν : Measure X) [IsProbabilityMeasure ν] (hac : ν ≪ J)
    (hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J) (n : ℕ) :
    IsProbabilityMeasure ((K ^ n : Kernel X X) ∘ₘ ν) ∧ (K ^ n : Kernel X X) ∘ₘ ν ≪ J ∧
      (fun z => (((K ^ n : Kernel X X) ∘ₘ ν).rnDeriv J z).toReal) =ᵐ[J]
        (adjoint C ^ n) (hd.toLp _) := by
  induction n with
  | zero =>
    have h : (K ^ 0 : Kernel X X) ∘ₘ ν = ν := Measure.id_comp
    rw [h]
    exact ⟨inferInstance, hac, hd.coeFn_toLp.symm⟩
  | succ n ih =>
    obtain ⟨hp, ha, hr⟩ := ih
    have h : (K ^ (n + 1) : Kernel X X) ∘ₘ ν = K ∘ₘ ((K ^ n : Kernel X X) ∘ₘ ν) := by
      rw [pow_succ', Measure.comp_assoc]
      rfl
    have hm : MemLp (fun z => (((K ^ n : Kernel X X) ∘ₘ ν).rnDeriv J z).toReal) 2 J :=
      (memLp_congr_ae hr).2 (Lp.memLp _)
    have hc : hm.toLp _ = (adjoint C ^ n) (hd.toLp _) := Lp.ext (hm.coeFn_toLp.trans hr)
    obtain ⟨h1, h2⟩ := step _ hp ha hm
    rw [h, pow_succ']
    refine ⟨inferInstance, h1, ?_⟩
    rw [hc] at h2
    exact h2

/-- (D.5): the `χ²` divergence is the squared norm of the density minus one. -/
private theorem chi_square_eq (ν : Measure X) [IsProbabilityMeasure ν] (hac : ν ≪ J)
    (hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J) :
    ⟪Lp.const 2 J (1 : ℝ), hd.toLp _ - Lp.const 2 J (1 : ℝ)⟫ = 0 ∧
    (∫⁻ z, ν.rnDeriv J z ^ 2 ∂J) - 1 = ENNReal.ofReal (‖hd.toLp _ - Lp.const 2 J (1 : ℝ)‖ ^ 2) := by
  have hone : ⟪Lp.const 2 J (1 : ℝ), Lp.const 2 J (1 : ℝ)⟫ = 1 := by
    rw [L2.inner_def, integral_congr_ae (g := fun _ => (1 : ℝ))]
    · simp
    · filter_upwards [Lp.coeFn_const (p := 2) (μ := J) (1 : ℝ)] with z hz
      simp
  have hmean : ⟪Lp.const 2 J (1 : ℝ), hd.toLp _⟫ = 1 := by
    rw [L2.inner_def, integral_congr_ae (g := fun z => (ν.rnDeriv J z).toReal)]
    · rw [Measure.integral_toReal_rnDeriv hac]
      simp
    · filter_upwards [Lp.coeFn_const (p := 2) (μ := J) (1 : ℝ), hd.coeFn_toLp] with z hz hh
      simp [hh]
  have hsq : ENNReal.ofReal (‖hd.toLp _‖ ^ 2) = ∫⁻ z, ν.rnDeriv J z ^ 2 ∂J := by
    rw [← real_inner_self_eq_norm_sq, L2.inner_def,
      integral_congr_ae (g := fun z => (ν.rnDeriv J z).toReal ^ 2),
      ofReal_integral_eq_lintegral_ofReal hd.integrable_sq (ae_of_all _ fun _ => sq_nonneg _)]
    · apply lintegral_congr_ae
      filter_upwards [ν.rnDeriv_lt_top J] with z hz
      rw [← ENNReal.toReal_pow, ENNReal.ofReal_toReal (ENNReal.pow_lt_top hz).ne]
    · filter_upwards [hd.coeFn_toLp] with z hh
      simp [hh, sq]
  refine ⟨by rw [inner_sub_right, hmean, hone, sub_self], ?_⟩
  have e : ‖hd.toLp _ - Lp.const 2 J (1 : ℝ)‖ ^ 2 = ‖hd.toLp _‖ ^ 2 - 1 := by
    rw [norm_sub_sq_real, real_inner_comm, hmean, ← real_inner_self_eq_norm_sq (Lp.const 2 J (1 : ℝ)),
      hone]
    ring
  rw [e, ENNReal.ofReal_sub _ zero_le_one, hsq, ENNReal.ofReal_one]

omit [IsProbabilityMeasure J] in
/-- A finite `χ²` divergence gives a square-integrable density. -/
private theorem memLp_density (ν : Measure X) [IsProbabilityMeasure ν]
    (h : (∫⁻ z, ν.rnDeriv J z ^ 2 ∂J) - 1 < ∞) :
    MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J := by
  have hfin : ∫⁻ z, ν.rnDeriv J z ^ 2 ∂J ≠ ∞ := fun e => by simp [e] at h
  rw [memLp_two_iff_integrable_sq (ν.measurable_rnDeriv J).ennreal_toReal.aestronglyMeasurable]
  simpa only [ENNReal.toReal_pow] using
    integrable_toReal_of_lintegral_ne_top ((ν.measurable_rnDeriv J).pow_const 2).aemeasurable hfin

/-- (2.17) on one event: the discrepancy is at most half the norm of the density minus one. -/
private theorem event_bound (ν : Measure X) [IsProbabilityMeasure ν] (hac : ν ≪ J)
    (hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J) (s : Set X) (hs : MeasurableSet s) :
    |ν.real s - J.real s| ≤ 1 / 2 * ‖hd.toLp _ - Lp.const 2 J (1 : ℝ)‖ := by
  have zero := (chi_square_eq J ν hac hd).1
  let one := Lp.const 2 J (1 : ℝ)
  let i := indicatorConstLp 2 hs (measure_ne_top J s) (1 : ℝ)
  have h1 : ⟪i, hd.toLp _⟫ = ν.real s := by
    rw [L2.inner_indicatorConstLp_one hs (measure_ne_top J s),
      setIntegral_congr_ae (g := fun z => (ν.rnDeriv J z).toReal) hs
        (hd.coeFn_toLp.mono fun z hz _ => hz), Measure.setIntegral_toReal_rnDeriv hac]
  have h2 : ⟪i, one⟫ = J.real s := by
    rw [L2.inner_indicatorConstLp_one hs (measure_ne_top J s),
      setIntegral_congr_ae (g := fun _ => (1 : ℝ)) hs
        ((Lp.coeFn_const (p := 2) (μ := J) (1 : ℝ)).mono fun z hz _ => hz)]
    simp
  have h3 : ⟪i, i⟫ = J.real s := by
    rw [L2.inner_indicatorConstLp_one hs (measure_ne_top J s),
      setIntegral_congr_ae (g := fun _ => (1 : ℝ)) hs
        ((indicatorConstLp_coeFn_mem (p := 2) (hs := hs) (hμs := measure_ne_top J s)
          (c := (1 : ℝ))).mono fun z hz hzs => hz hzs)]
    simp
  have h4 : ⟪one, one⟫ = 1 := by
    rw [L2.inner_def, integral_congr_ae (g := fun _ => (1 : ℝ))]
    · simp
    · filter_upwards [Lp.coeFn_const (p := 2) (μ := J) (1 : ℝ)] with z hz
      simp [one]
  have size : ‖i - (1 / 2 : ℝ) • one‖ = 1 / 2 := by
    rw [← abs_of_nonneg (norm_nonneg _), ← abs_of_pos (show (0 : ℝ) < 1 / 2 by norm_num),
      ← sq_eq_sq_iff_abs_eq_abs, ← real_inner_self_eq_norm_sq]
    simp only [inner_sub_left, inner_sub_right, real_inner_smul_left, real_inner_smul_right,
      real_inner_comm i one, h2, h3, h4]
    ring
  have pair : ν.real s - J.real s = ⟪i - (1 / 2 : ℝ) • one, hd.toLp _ - one⟫ := by
    rw [inner_sub_left, real_inner_smul_left, zero, inner_sub_right, h1, h2]
    ring
  rw [pair]
  exact (abs_real_inner_le_norm _ _).trans_eq (congrArg (· * _) size)

open Classical in
/-- The last paragraph of the proof of Theorem 3.5. An `L²` contraction of the observable operator
over `N` steps, (B.33), gives geometric decay of the `χ²` divergence over blocks of `N` steps, and
half of its square root bounds the discrepancy on every event. -/
private theorem convergence_of_block (K : Kernel X X) [IsMarkovKernel K]
    (C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J) (hone : C (Lp.const 2 J (1 : ℝ)) = Lp.const 2 J (1 : ℝ))
    (hadj : adjoint C (Lp.const 2 J (1 : ℝ)) = Lp.const 2 J (1 : ℝ))
    (step : ∀ ν : Measure X, IsProbabilityMeasure ν → ν ≪ J →
      ∀ hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J, K ∘ₘ ν ≪ J ∧
        (fun z => ((K ∘ₘ ν).rnDeriv J z).toReal) =ᵐ[J] adjoint C (hd.toLp _))
    {N : ℕ} (block : ∀ f : Lp ℝ 2 J, ⟪Lp.const 2 J (1 : ℝ), f⟫ = 0 →
      ‖(C ^ N) f‖ ^ 2 ≤ Real.exp (-1) * ‖f‖ ^ 2)
    (ν : Measure X) [IsProbabilityMeasure ν] (j : ℕ) :
    let chiSq : Measure X → Measure X → ℝ≥0∞ := fun P Q =>
      if P ≪ Q then (∫⁻ z, P.rnDeriv Q z ^ 2 ∂Q) - 1 else ∞
    chiSq ν J < ∞ →
      chiSq ((K ^ (j * N) : Kernel X X) ∘ₘ ν) J ≤
        ENNReal.ofReal (Real.exp (-(j : ℝ))) * chiSq ν J ∧
      ∀ s : Set X, MeasurableSet s → |((K ^ (j * N) : Kernel X X) ∘ₘ ν).real s - J.real s| ≤
        1 / 2 * Real.sqrt (chiSq ν J).toReal * Real.exp (-(j : ℝ) / 2) := by
  intro chiSq hν
  have hac : ν ≪ J := by
    by_contra h
    simp [chiSq, h] at hν
  have value (ν' : Measure X) (h : ν' ≪ J) : chiSq ν' J = (∫⁻ z, ν'.rnDeriv J z ^ 2 ∂J) - 1 :=
    if_pos h
  have hd := memLp_density J ν (value ν hac ▸ hν)
  let one := Lp.const 2 J (1 : ℝ)
  let h := hd.toLp _
  obtain ⟨hmean, hchi⟩ := chi_square_eq J ν hac hd
  obtain ⟨hp, ha, hr⟩ := density_after_steps J K C step ν hac hd (j * N)
  have hm : MemLp (fun z => (((K ^ (j * N) : Kernel X X) ∘ₘ ν).rnDeriv J z).toReal) 2 J :=
    (memLp_congr_ae hr).2 (Lp.memLp _)
  -- The constant density is fixed, so subtracting it commutes with the evolution.
  have hc : hm.toLp _ - one = (adjoint C ^ (j * N)) (h - one) := by
    rw [map_sub, pow_fixed (adjoint C) hadj]
    exact congrArg (· - one) (Lp.ext (hm.coeFn_toLp.trans hr))
  have decay : ‖hm.toLp _ - one‖ ^ 2 ≤ Real.exp (-(j : ℝ)) * ‖h - one‖ ^ 2 := by
    have e : Real.exp (-1) ^ j = Real.exp (-(j : ℝ)) := by
      rw [← Real.exp_nat_mul]
      ring_nf
    rw [hc, ← e]
    exact adjoint_block_decay C one hone (Real.exp_pos _).le block (h - one) hmean j
  have hstart : chiSq ν J = ENNReal.ofReal (‖h - one‖ ^ 2) := (value ν hac).trans hchi
  refine ⟨?_, fun s hs => ?_⟩
  · rw [hstart, value _ ha, (chi_square_eq J _ ha hm).2,
      ← ENNReal.ofReal_mul (Real.exp_pos _).le]
    exact ENNReal.ofReal_le_ofReal decay
  · refine (event_bound J _ ha hm s hs).trans ?_
    rw [hstart, ENNReal.toReal_ofReal (sq_nonneg _), Real.sqrt_sq (norm_nonneg _), mul_assoc]
    refine mul_le_mul_of_nonneg_left ?_ (by norm_num)
    refine abs_le_of_sq_le_sq' ?_ (by positivity) |>.2
    rw [mul_pow, ← Real.exp_nat_mul]
    calc
      _ ≤ Real.exp (-(j : ℝ)) * ‖h - one‖ ^ 2 := decay
      _ = ‖h - one‖ ^ 2 * Real.exp ((2 : ℕ) * (-(j : ℝ) / 2)) := by
        rw [mul_comm]
        congr 2
        push_cast
        ring

end density

/-- The choice of the resampling probability and of the block length in the proof of Theorem 3.5,
for `x = αη`. The first two claims are the display `0 < ρ ≤ ρ⋆ ≤ 1/2`; the last one is the final
step before (B.33). -/
private theorem block_constants {x : ℝ} (hx : 0 < x) (hx' : x ≤ 1 / 64) :
    let ℓ := Real.log (Real.exp 1 / x)
    let ρ := 1 / 2 * Real.sqrt (x * ℓ)
    let γ := 2 * Real.sqrt x / (1 + x)
    let Λ := Real.log (1 / γ) + (ρ / γ) ^ 2
    0 < ρ ∧ ρ ≤ 1 / 2 ∧ (1 ≤ Real.log (1 / γ) → ∀ N : ℕ, 5100 / Real.sqrt x * Real.sqrt ℓ ≤ N →
      0 ≤ 1 - 1 / 1600 * ρ / Λ ∧ 3 * (1 - 1 / 1600 * ρ / Λ) ^ N ≤ Real.exp (-1)) := by
  intro ℓ ρ γ Λ
  have hℓ : ℓ = 1 + Real.log (1 / x) := by
    change Real.log (Real.exp 1 / x) = _
    rw [div_eq_mul_one_div, Real.log_mul (Real.exp_pos 1).ne' (by positivity), Real.log_exp]
  have hlog : Real.log (1 / x) ≤ 1 / x - 1 := Real.log_le_sub_one_of_pos (by positivity)
  have hlog0 : 0 ≤ Real.log (1 / x) := Real.log_nonneg (by
    rw [le_div_iff₀ hx]
    linarith)
  have hℓ1 : 1 ≤ ℓ := by linarith only [hℓ, hlog0]
  have hℓ0 : 0 < ℓ := zero_lt_one.trans_le hℓ1
  -- `x log (e / x) ≤ 1`, the inequality used for `ρ ≤ 1/2`.
  have hcap : x * ℓ ≤ 1 := by
    calc
      x * ℓ ≤ x * (1 / x) := mul_le_mul_of_nonneg_left (by linarith only [hℓ, hlog]) hx.le
      _ = 1 := by field_simp
  have hρ : 0 < ρ := by positivity
  have hρ' : ρ ≤ 1 / 2 := by
    have h := Real.sqrt_le_one.mpr hcap
    change 1 / 2 * Real.sqrt (x * ℓ) ≤ 1 / 2
    linarith only [h]
  refine ⟨hρ, hρ', fun hgap N hN => ?_⟩
  let s := Real.sqrt x
  have hs : 0 < s := Real.sqrt_pos.mpr hx
  have hs2 : s ^ 2 = x := Real.sq_sqrt hx.le
  have hγ : 0 < γ := by positivity
  -- The gap is at least `√x`, and `Λ` is at most `3 ℓ / 4`.
  have hγs : s ≤ γ := by
    change s ≤ 2 * s / (1 + x)
    rw [le_div_iff₀ (by positivity)]
    nlinarith only [hs, hx']
  have hinv : 1 / γ ≤ 1 / s := one_div_le_one_div_of_le hs hγs
  have hhalf : Real.log (1 / γ) ≤ 1 / 2 * ℓ := by
    have h1 : Real.log (1 / γ) ≤ Real.log (1 / s) := Real.log_le_log (by positivity) hinv
    have h2 : Real.log (1 / x) = 2 * Real.log (1 / s) := by
      rw [← hs2, ← one_div_pow, Real.log_pow]
      norm_num
    linarith only [h1, h2, hℓ]
  have hsq : (ρ / γ) ^ 2 ≤ 1 / 4 * ℓ := by
    have h1 : ρ ^ 2 = 1 / 4 * (x * ℓ) := by
      change (1 / 2 * Real.sqrt (x * ℓ)) ^ 2 = _
      rw [mul_pow, Real.sq_sqrt (by positivity)]
      norm_num
    rw [div_pow, div_le_iff₀ (by positivity), h1]
    have h2 : x ≤ γ ^ 2 := hs2 ▸ pow_le_pow_left₀ hs.le hγs 2
    nlinarith only [mul_le_mul_of_nonneg_right h2 hℓ0.le]
  have hΛ : Λ ≤ 3 / 4 * ℓ := by
    change Real.log (1 / γ) + (ρ / γ) ^ 2 ≤ _
    linarith only [hhalf, hsq]
  have hΛ1 : 1 ≤ Λ := hgap.trans (le_add_of_nonneg_right (sq_nonneg _))
  have hΛ0 : 0 < Λ := zero_lt_one.trans_le hΛ1
  have hrate : 0 ≤ 1 - 1 / 1600 * ρ / Λ := by
    have h : 1 / 1600 * ρ / Λ ≤ 1 / 1600 * ρ := div_le_self (by positivity) hΛ1
    linarith only [h, hρ']
  refine ⟨hrate, ?_⟩
  -- The block length is at least a multiple of `Λ / ρ`, as in (B.32).
  have hblock : 3400 * Λ ≤ N * ρ := by
    have h1 : 5100 * Real.sqrt ℓ ≤ N * s := by
      rw [div_mul_eq_mul_div, div_le_iff₀ hs] at hN
      exact hN
    have h2 : ρ = 1 / 2 * (s * Real.sqrt ℓ) := by
      change 1 / 2 * Real.sqrt (x * ℓ) = _
      rw [Real.sqrt_mul hx.le]
    have h3 : Real.sqrt ℓ * Real.sqrt ℓ = ℓ := Real.mul_self_sqrt hℓ0.le
    rw [h2]
    nlinarith only [mul_le_mul_of_nonneg_right h1 (Real.sqrt_nonneg ℓ), h3, hΛ]
  have hexp : 17 / 8 ≤ N * (1 / 1600 * ρ / Λ) := by
    rw [← mul_div_assoc, le_div_iff₀ hΛ0]
    linarith only [hblock]
  have hthree : (3 : ℝ) ≤ Real.exp (9 / 8) := by
    have h1 : Real.exp (9 / 8) = Real.exp 1 * Real.exp (1 / 8) := by
      rw [← Real.exp_add]
      norm_num
    rw [h1]
    nlinarith only [Real.exp_one_gt_d9, Real.add_one_le_exp (1 / 8 : ℝ)]
  calc
    3 * (1 - 1 / 1600 * ρ / Λ) ^ N ≤ 3 * Real.exp (-(1 / 1600 * ρ / Λ)) ^ N :=
      mul_le_mul_of_nonneg_left
        (pow_le_pow_left₀ hrate (Real.one_sub_le_exp_neg _) N) (by norm_num)
    _ = 3 * Real.exp (-(N * (1 / 1600 * ρ / Λ))) := by
      rw [← Real.exp_nat_mul]
      ring_nf
    _ ≤ Real.exp (9 / 8) * Real.exp (-(17 / 8)) :=
      mul_le_mul hthree (Real.exp_le_exp.mpr (neg_le_neg hexp)) (Real.exp_pos _).le
        (Real.exp_pos _).le
    _ = Real.exp (-1) := by
      rw [← Real.exp_add]
      norm_num

open Classical in
set_option maxHeartbeats 2400000 in
set_option maxRecDepth 12000 in
/-- Theorem 3.5 with `c₀ = 1/64`, `ρ⋆ = 1/2` and `C = 5100`. The chain is the one of (3.11): it
reflects `y`, then either draws `x` from the conditional law or runs the ideal half-turn process. -/
theorem actual_chi_square_convergence
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64) :
    let ℓ : ℝ := Real.log (Real.exp 1 / ((α : ℝ) * η))
    let ρ : ℝ := 1 / 2 * Real.sqrt ((α : ℝ) * η * ℓ)
    let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let ε : (ℕ → ℝ) → ℕ → ℝ≥0 := fun sample k => Real.toNNReal (sample k)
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
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ : Measure E := stdGaussian E
    let M : E → Measure ((E × E) × (ℕ → ℝ)) := fun y => ((q y).prod γ).prod P
    let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let π : Measure (E × E) := Measure.map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    let chiSq : Measure (E × E) → Measure (E × E) → ℝ≥0∞ := fun ν ν' =>
      if ν ≪ ν' then (∫⁻ z, ν.rnDeriv ν' z ^ 2 ∂ν') - 1 else ∞
    (0 < ρ ∧ ρ ≤ 1 / 2) ∧ IsProbabilityMeasure μ ∧ IsProbabilityMeasure π ∧
    ∃ Z : E → E → (E × E) → ℝ≥0 → (ℕ → ℝ) → (E × E),
      Measurable (fun a : ((E × E) × (E × E)) × ℝ≥0 × (ℕ → ℝ) =>
        Z a.1.1.1 a.1.1.2 a.1.2 a.2.1 a.2.2) ∧
      (∀ y xRef : E, ∀ z₀ : E × E, ∀ sample : ℕ → ℝ, ∀ t : ℝ≥0,
        ∀ n : ℕ, ∀ a : ℝ≥0 × (E × E),
          eventTime y xRef z₀ (ε sample) n ≤ (t : WithTop ℝ≥0) →
          (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1) →
          record y xRef z₀ (ε sample) n = Sum.inl a →
          Z y xRef z₀ t sample = Φ y xRef ((t - a.1 : ℝ≥0) : ℝ) a.2) ∧
      (∀ y xRef : E, ∀ z₀ : E × E, ∀ sample : ℕ → ℝ, ∀ t : ℝ≥0,
        (¬ ∃ n : ℕ, eventTime y xRef z₀ (ε sample) n ≤ (t : WithTop ℝ≥0) ∧
          (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1)) →
          Z y xRef z₀ t sample = z₀) ∧
      (∀ y xRef : E, ∀ z₀ : E × E, ∀ᵐ sample ∂P,
        (∀ t : ℝ≥0, ∃ n : ℕ, ∃ a : ℝ≥0 × (E × E),
          eventTime y xRef z₀ (ε sample) n ≤ (t : WithTop ℝ≥0) ∧
          (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1) ∧
          record y xRef z₀ (ε sample) n = Sum.inl a ∧ a.1 ≤ t ∧
          ((t - a.1 : ℝ≥0) : WithTop ℝ≥0) < τ y xRef a.2 (ε sample n) ∧
          Z y xRef z₀ t sample = Φ y xRef ((t - a.1 : ℝ≥0) : ℝ) a.2) ∧
        Z y xRef z₀ 0 sample = z₀) ∧
      ∃ H : Kernel (E × E) E, IsMarkovKernel H ∧
      (∀ y x : E, H (y, x) = Measure.map
        (fun w : (E × E) × (ℕ → ℝ) => (Z y w.1.1 (x, w.1.2) tπ w.2).1) (M y)) ∧
      ∃ K : Kernel (E × E) (E × E), IsMarkovKernel K ∧
        (∀ z : E × E, K z =
          (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
            ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
          (Measure.dirac ((2 : ℝ) • z.1 - z.2))) ∧
        ∀ N : ℕ, 5100 / Real.sqrt ((α : ℝ) * η) * Real.sqrt ℓ ≤ N →
          ∀ ν₀ : Measure (E × E), IsProbabilityMeasure ν₀ → chiSq ν₀ π < ∞ → ∀ j : ℕ,
            chiSq ((K ^ (j * N) : Kernel (E × E) (E × E)) ∘ₘ ν₀) π ≤
              ENNReal.ofReal (Real.exp (-(j : ℝ))) * chiSq ν₀ π ∧
            ∀ s : Set E, MeasurableSet s →
              |((K ^ (j * N) : Kernel (E × E) (E × E)) ∘ₘ ν₀).fst.real s - μ.real s| ≤
                1 / 2 * Real.sqrt (chiSq ν₀ π).toReal * Real.exp (-(j : ℝ) / 2) := by
  intro ℓ ρ P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ π chiSq
  have cap : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  have hx : 0 < (α : ℝ) * η := mul_pos hα hη
  have hx' : (α : ℝ) * η ≤ 1 / 64 :=
    (mul_le_mul_of_nonneg_right (by exact_mod_cast hαβ) hη.le).trans hsmall
  obtain ⟨hρ, hρhalf, hblock⟩ := block_constants hx hx'
  have hρ' : ρ < 1 := hρhalf.trans_lt (by norm_num)
  obtain ⟨hμ, hπ, Z, hZm, hZa, hZf, hZgood, R, -, -, H, hHk, -, hHlaw, -, hHgood, -, K, hK, -, hKlaw,
    B, -, -, -, A, -, -, hA, -, -, U, hU, -, -, -, C, -, -, -, hCone, hCeq, -, hCadj, hdens⟩ :=
    ActualOneStepDensity.actual_one_step_density hα hαβ hV hH hη cap ρ hρ hρ'
  refine ⟨⟨hρ, hρhalf⟩, hμ, hπ, Z, hZm, hZa, hZf, hZgood, H, hHk, hHlaw, K, hK, hKlaw, ?_⟩
  intro N hN ν₀ hν₀ hfin j
  -- The half-turn average and the reflection of this chain are the ones used in Lemma B.4.
  let ops := halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ'
  obtain ⟨hU', H', hA', hlaw'⟩ := selected_operators hα hαβ hV hH hη hsmall ρ hρ hρ'
  have path := (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη cap ρ hρ
    hρ').2.choose_spec.choose_spec.2.1
  have row (y x : E) : H (y, x) = H' (y, x) := by
    refine (hHlaw y x).trans (Eq.trans ?_ (hlaw' y x).symm)
    apply Measure.map_congr
    filter_upwards [hHgood y x] with w hw
    obtain ⟨-, n, a, h1, h2, h3, -, -, h4⟩ := hw
    exact congrArg Prod.fst (h4.trans (path y w.1.1 (x, w.1.2) w.2 _ n a h1 h2 h3).symm)
  have sameU : U = ops.2 := LinearIsometry.ext fun f => Lp.ext ((hU f).trans (hU' f).symm)
  have sameA : A = ops.1 := same_average π H H' row A ops.1 (fun f hf => (hA f hf).2) hA'
  subst sameU sameA
  clear hHlaw hHgood path hlaw' hA' hU' hA hU row
  -- (B.33): one block of `N` steps contracts mean-zero functions by `exp (-1)`.
  let g : ℝ := 2 * Real.sqrt ((α : ℝ) * η) / (1 + (α : ℝ) * η)
  have hg : 0 < g := by positivity
  obtain ⟨hrate, hlen⟩ := hblock (one_le_log_inv hg (gap_le_quarter hα.le hη.le hx')) N hN
  have mean (f : Lp ℝ 2 π) : ⟪Lp.const 2 π (1 : ℝ), f⟫ = ∫ z, f z ∂π := by
    rw [L2.inner_def]
    apply integral_congr_ae
    filter_upwards [Lp.coeFn_const (p := 2) (μ := π) (1 : ℝ)] with z hz
    simp
  have block (f : Lp ℝ 2 π) (hf : ⟪Lp.const 2 π (1 : ℝ), f⟫ = 0) :
      ‖(C ^ N) f‖ ^ 2 ≤ Real.exp (-1) * ‖f‖ ^ 2 := by
    obtain ⟨_, -, _, _, _, _, _, _, -, -, -, -, -, -, -, -, -, decay⟩ :=
      LyapunovDecay.actual_lyapunov_decay hα hαβ hV hH hη hsmall ρ hρ hρ'
    rw [hCeq]
    exact (norm_decay_of_one_step _ _ (fun g => (∫ z, g z ∂π) = 0) hrate decay f
      ((mean f).symm.trans hf) N).trans (mul_le_mul_of_nonneg_right hlen (sq_nonneg _))
  have step (ν : Measure (E × E)) (hν : IsProbabilityMeasure ν) (hac : ν ≪ π)
      (hd : MemLp (fun z => (ν.rnDeriv π z).toReal) 2 π) : K ∘ₘ ν ≪ π ∧
        (fun z => ((K ∘ₘ ν).rnDeriv π z).toReal) =ᵐ[π] adjoint C (hd.toLp _) := by
    obtain ⟨-, -, h1, h2⟩ := hdens ν hν hac hd
    exact ⟨h1 ▸ withDensity_absolutelyContinuous _ _, h2⟩
  obtain ⟨hchi, hevent⟩ := convergence_of_block π K C hCone hCadj step block ν₀ j hfin
  refine ⟨hchi, fun s hs => ?_⟩
  -- The position marginal of `π` is `μ`, and a marginal only looks at fewer events.
  have hμs : μ.real s = π.real (Prod.fst ⁻¹' s) := by
    have h : π.fst = μ := by
      change Measure.map Prod.fst (Measure.map _ _) = μ
      rw [Measure.map_map measurable_fst (by fun_prop)]
      exact (measurePreserving_fst (μ := μ) (ν := γ)).map_eq
    rw [← h, measureReal_def, Measure.fst_apply hs, ← measureReal_def]
  rw [hμs, measureReal_def, Measure.fst_apply hs, ← measureReal_def]
  exact hevent _ (measurable_fst hs)
end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence
