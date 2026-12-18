import AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnMarkov

/-!
# Check of Proposition 3.1

The Markov property of the theorem determines the joint law of the process at two times: it is the law
at the first time followed by the transition kernel for the elapsed time. The check also starts the
process from its stationary law and reads off the law of the state at time `π`.
-/

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal ENNReal

#print axioms HalfTurnMarkov.half_turn_process

namespace ProximalBPSHalfTurnMarkovTest
noncomputable section

/-- A jointly measurable process with the Markov property of the theorem has the two-time laws
`K s z ⊗ₘ K t`. -/
private theorem two_times {X Ω : Type*} [MeasurableSpace X] [MeasurableSpace Ω] {P : Measure Ω}
    [IsProbabilityMeasure P] {Z : X → ℝ≥0 → Ω → X} (hZ : ∀ z t, Measurable (Z z t))
    (K : ℝ≥0 → Kernel X X) [∀ t, IsMarkovKernel (K t)] (hK : ∀ t z, K t z = P.map (Z z t))
    (hM : ∀ (z : X) (s t : ℝ≥0) (A : Set Ω) (B : Set X),
      MeasurableSet[⨆ r ∈ Set.Iic s, MeasurableSpace.comap (Z z r) inferInstance] A → MeasurableSet B →
      P (A ∩ Z z (s + t) ⁻¹' B) = ∫⁻ w in A, K t (Z z s w) B ∂P) (z : X) (s t : ℝ≥0) :
    P.map (fun w => (Z z s w, Z z (s + t) w)) = (K s z) ⊗ₘ (K t) := by
  have hm : Measurable fun w => (Z z s w, Z z (s + t) w) := (hZ z s).prodMk (hZ z _)
  have : IsProbabilityMeasure (P.map fun w => (Z z s w, Z z (s + t) w)) :=
    Measure.isProbabilityMeasure_map hm.aemeasurable
  refine Measure.ext_prod fun {A B} hA hB => ?_
  rw [Measure.map_apply hm (hA.prod hB), Measure.compProd_apply_prod hA hB, hK s,
    setLIntegral_map hA (Kernel.measurable_coe _ hB) (hZ z s)]
  refine Eq.trans ?_ (hM z s t (Z z s ⁻¹' A) B ?_ hB)
  · rfl
  · exact (le_iSup₂ (f := fun r (_ : r ∈ Set.Iic s) => MeasurableSpace.comap (Z z r) inferInstance) s
      (Set.mem_Iic.2 le_rfl)) _ ⟨A, hA, rfl⟩

/-- For every potential with `α I ≼ D²V ≼ β I` and every reference point there are a probability space, a
jointly measurable process and Markov kernels with the two-time laws of a time-homogeneous Markov process,
and the phase space law is preserved at time `π`. -/
theorem two_time_laws
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) (y xRef : E) :
    let ν : Measure (E × E) :=
      ((volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))).prod (stdGaussian E)
    ∃ (P : Measure (ℕ → ℝ)) (Z : E × E → ℝ≥0 → (ℕ → ℝ) → E × E) (K : ℝ≥0 → Kernel (E × E) (E × E)),
      IsProbabilityMeasure P ∧ (∀ t, IsMarkovKernel (K t)) ∧
      (∀ z s t, P.map (fun w => (Z z s w, Z z (s + t) w)) = (K s z) ⊗ₘ (K t)) ∧
      (ν.prod P).map (fun a => Z a.1 ⟨Real.pi, Real.pi_pos.le⟩ a.2) = ν := by
  intro ν
  obtain ⟨-, -, hZ, K, hK, -, -, hM, hν, hinv⟩ :=
    HalfTurnMarkov.half_turn_process hα hαβ hV hH hη hβη y xRef
  have hP : IsProbabilityMeasure (Measure.infinitePi fun _ : ℕ => expMeasure (1 : ℝ)) :=
    AutoSamplingTheory.TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  have hKm (t : ℝ≥0) : IsMarkovKernel (K t) := (hK t).1
  have hZt (t : ℝ≥0) := hZ.comp (f := fun a : (E × E) × (ℕ → ℝ) => (a.1, t, a.2))
    (measurable_fst.prodMk (measurable_const.prodMk measurable_snd))
  have hZz (z : E × E) (t : ℝ≥0) :=
    (hZt t).comp (f := fun w : ℕ → ℝ => (z, w)) (measurable_const.prodMk measurable_id)
  refine ⟨_, _, K, hP, hKm, two_times hZz K (fun t z => (hK t).2 z) hM, ?_⟩
  set T : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
  refine Measure.ext fun B hB => ?_
  refine (Measure.map_apply (hZt T) hB).trans ?_
  rw [Measure.prod_apply ((hZt T) hB)]
  have h := congrArg (fun m : Measure (E × E) => m B) (hinv T)
  refine Eq.trans ?_ h
  change _ = (ν.bind (K T)) B
  rw [Measure.bind_apply hB (K T).aemeasurable]
  refine lintegral_congr fun z => ?_
  rw [(hK T).2 z]
  exact (Measure.map_apply (hZz z T) hB).symm

end
end ProximalBPSHalfTurnMarkovTest
