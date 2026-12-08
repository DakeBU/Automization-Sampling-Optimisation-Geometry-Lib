import SamplinglibMarkov
import AutoSamplingTheory.TechnicalLemmas.Probability.RandomScanHeatBathReversibility

open MeasureTheory ProbabilityTheory SamplinglibIntake.AtomicReversal

-- A downstream proof with both stationary directions available in the same environment.
example {S : Type*} [MeasurableSpace S] [MeasurableSingletonClass S] [Countable S]
    {π : Measure S} [SigmaFinite π] {K : Kernel S S} [IsMarkovKernel K] (h : K.Invariant π) :
    IsMarkovKernel (backward K π) ∧ (backward K π).Invariant π :=
  ⟨markov h, invariant h⟩

-- Complement the survival bound. This is the specified killed recurrence,
-- not an assertion about the law of an unspecified random process.
open PaperLib.ProbabilityTheory in
example {d m : ℕ} {r : ℝ} (hd : 4 * Real.log 10 ≤ (d : ℝ))
    (hr : 0 ≤ r) (hstep : 2 * r ≤ 1)
    (ht : 2 * r * (m : ℝ) ≤ (d : ℝ) ^ 2 / (2 * Real.log 10)) :
    1 - symWalkSurv d r m 0 ≤ (1 / 5 : ℝ) := by
  linarith [symWalkSurv_lower_bound hd hr hstep ht]

-- The actual random-site heat bath, not an assumed reversible kernel:
-- at equilibrium its real L² operator is self-adjoint, even for targets
-- with null atoms. This does not give a positive spectral gap.
open AutoSamplingTheory.TechnicalLemmas.Probability.RandomScanHeatBath in
example {n : ℕ} (π : Measure (Fin (n + 1) → Bool)) [IsProbabilityMeasure π] :
    IsSelfAdjoint (markovL2Op (randomScan π) (randomScan_isReversible π).invariant) :=
  (isReversible_iff_isSelfAdjoint_markovL2Op _ _).mp (randomScan_isReversible π)
-- End of the random-site example.

-- A path-law tail estimate for an actual chain with no exceptional set.
example (x : ℝ) (n : ℕ) (r : ℝ) (hr : 0 < r) :
    let K : Kernel ℝ ℝ := Kernel.deterministic (fun z : ℝ => z / 2) (by fun_prop)
    (TauCeti.Probability.markovChainLaw (Measure.dirac x) K).real {w | r ≤ |w n|} ≤
      (1 / 2 : ℝ) ^ n * |x| / r := by
  intro K
  have drift : K.HasGeometricDrift (fun z : ℝ => |z|) ∅ (1 / 2) 0 := by
    refine ⟨abs_nonneg, by norm_num, by norm_num, le_rfl, ?_, ?_⟩
    · intro z _
      rw [show K z = Measure.dirac (z / 2) from Kernel.deterministic_apply _ _]
      exact ⟨integrable_dirac enorm_lt_top, by simp [abs_div]; linarith⟩
    · intro z hz
      exact (Set.notMem_empty z hz).elim
  simpa using drift.prob_ge_le (by fun_prop) n x hr
-- End of the halving-chain example.

-- A path event, not only a single marginal: the unit interval is safe up to any fixed H.
example (H : ℕ) :
    let K : Kernel ℝ ℝ := Kernel.deterministic (fun z : ℝ => z / 2) (by fun_prop)
    1 ≤ K.finiteHorizonSafetyProb (fun _ => {z | |z| ≤ 1}) H 0 := by
  intro K
  have h := K.finiteHorizonSafetyProb_const_ge_of_barrier
    (X_s := {z : ℝ | |z| ≤ 1}) (B := abs) (β := 0)
    (measurableSet_le measurable_abs measurable_const) abs_nonneg
    (fun _ hx => le_of_lt (lt_of_not_ge hx)) le_rfl (fun z _ => ?_) H 0
  · simpa using h
  · rw [show K z = Measure.dirac (z / 2) from Kernel.deterministic_apply _ _]
    exact ⟨integrable_dirac enorm_lt_top, by simp [abs_div]⟩
-- End of the safety example.

-- A real sampler: one random-site heat-bath update cannot increase the density p-norm.
open scoped ENNReal in
open AutoSamplingTheory.TechnicalLemmas.Probability.RandomScanHeatBath in
example {n : ℕ} (π ν : Measure (Fin (n + 1) → Bool))
    [IsProbabilityMeasure π] [IsFiniteMeasure ν] (hν : ν ≪ π) {p : ℝ≥0∞} (hp : 1 ≤ p) :
    eLpNorm (((randomScan π) ∘ₘ ν).rnDeriv π) p π ≤ eLpNorm (ν.rnDeriv π) p π :=
  eLpNorm_rnDeriv_comp_le (randomScan π) (randomScan_isReversible π).invariant hν hp
-- End of the density example.

-- The nonreversible three-state witness + the stationary concentration theorem.
-- The statement is on the actual trajectory law; V is the sum of marginal variances.
example : ∃ (P : Kernel (Fin 3) (Fin 3)) (_ : IsMarkovKernel P)
    (π : Measure (Fin 3)) (_ : IsProbabilityMeasure π), ¬ P.IsReversible π ∧
    ∀ {T : ℕ}, 1 ≤ T → ∀ {c u : ℝ}, 0 < c → 0 < u → ∀ (f : ℕ → Fin 3 → ℝ),
      (∀ t < T, Measurable (f t)) → (∀ t < T, ∫ x, f t x ∂π = 0) →
      (∀ t < T, ∀ x, |f t x| ≤ c) →
      let V := ∑ t ∈ Finset.range T, ∫ x, f t x ^ 2 ∂π
      (TauCeti.Probability.markovChainLaw π P).real
          {w | u ≤ ∑ t ∈ Finset.range T, f t (w t)} ≤
        Real.exp (-u ^ 2 / (6 * V + 20 * c * u)) := by
  obtain ⟨P, hP, π, ν, hπp, _hνp, hπ, hnr, hρ, hα₁, hα₂, _⟩ :=
    exists_nonReversible_markovChain_jiangBernstein
  let := hP
  let := hπp
  refine ⟨P, hP, π, hπp, hnr, ?_⟩
  intro T hT c u hc hu f hm hz hb
  have hlaw : HasLaw (fun w : ℕ → Fin 3 => fun t => w t)
      (TauCeti.Probability.markovChainLaw π P) (TauCeti.Probability.markovChainLaw π P) :=
    ⟨measurable_id.aemeasurable, Measure.map_id⟩
  have h := measureReal_sum_ge_le_jiangBernstein_stationary P hlaw hπ (by rw [hρ]; norm_num)
    hT hc hm hz hb hu
  dsimp only at h ⊢
  rw [hα₁, hα₂] at h
  convert h using 1
  congr 2
  field_simp [show (T : ℝ) ≠ 0 by exact_mod_cast Nat.ne_of_gt hT]
  ring
-- End of the three-state concentration example.

-- A gambler's ruin calculation from every starting site, not just site one.
open scoped ENNReal NNReal in
example (N : ℕ) (x : Fin (N + 2)) :
    (chainDigraph N (fun _ ↦ 1) (fun _ ↦ 1)).exitProb {Fin.last (N + 1)} {0} x =
      ((x.val / ((N + 1 : ℕ) : ℝ≥0) : ℝ≥0) : ℝ≥0∞) := by
  rw [chainDigraph_exitProb_eq N _ _ (fun _ _ _ ↦ zero_lt_one)]
  have hw (i : ℕ) : chainWeight (fun _ ↦ (1 : ℝ≥0)) (fun _ ↦ 1) i = 1 := by
    induction i with
    | zero => rfl
    | succ i ih => simp [ih]
  simp [chainPrefixSum, hw]
-- End of the gambler's ruin example.
