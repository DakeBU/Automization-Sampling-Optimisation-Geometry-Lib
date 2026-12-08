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
