module

public import Mathlib.Probability.HasLaw
public import Mathlib.Probability.Kernel.IonescuTulcea.Traj

import Mathlib.Analysis.SpecificLimits.Basic

/-!
# Uniform Hitting Times and Countable Transition Positivity for Markov Chains

This module develops almost-sure hitting criteria from uniform multi-step reachability bounds on
invariant sets for discrete-time time-inhomogeneous Markov chains, together with almost-sure
positivity of realized transitions on countable state spaces and transport along
`ProbabilityTheory.HasLaw`.

Given a time-indexed family of Markov kernels `K : ℕ → Kernel S S`, we lift each one-step kernel
to `Kernel.markovStepKernel K n : Kernel (Π _ : Finset.Iic n, S) S` by reading off the coordinate
at time `n`. If `A₂ : Set S` is measurable and `K`-invariant (`Kernel.IsKernelInvariant K A₂`),
`μ₀ A₂ᶜ = 0`, and from every trajectory prefix ending in `A₂` at time `t₀` the chain enters a
measurable target `A₁` within `tStar > 0` steps with probability at least `ε > 0`, then dividing
the timeline into blocks of length `tStar` yields geometric survival decay `(1 - ε) ^ m` and
almost-sure hitting of `A₁`. Specializing to finite step-by-step positive-mass paths of length
`k ≤ tStar` (`δ > 0`) and transporting along `ProbabilityTheory.HasLaw` yields hitting criteria for
arbitrary stochastic processes.

## Main declarations

* `ProbabilityTheory.Kernel.markovStepKernel`, `ProbabilityTheory.Kernel.markovStepKernel_def`,
  `ProbabilityTheory.Kernel.markovStepKernel_apply`: step kernel lifting `K : ℕ → Kernel S S` to
  Ionescu–Tulcea trajectory prefixes.
* `ProbabilityTheory.Kernel.IsKernelInvariant`, `ProbabilityTheory.Kernel.isKernelInvariant_def`,
  `ProbabilityTheory.Kernel.isKernelInvariant_iff`: forward invariance of a state set under a
  time-indexed family of Markov kernels.
* `ProbabilityTheory.Kernel.ae_forall_mem_of_isKernelInvariant`: almost-sure invariance of a
  measurable `K`-invariant set `A₂` under `trajMeasure μ₀ (markovStepKernel K)`.
* `ProbabilityTheory.Kernel.ae_exists_mem_of_partialTraj_reach`: almost-sure hitting of `A₁` from
  a uniform `tStar`-step `partialTraj` lower bound on a `K`-invariant set `A₂`.
* `ProbabilityTheory.Kernel.markovStepKernel_prod_le_partialTraj`: multi-step transition mass
  lower bound along a finite state path for `partialTraj (markovStepKernel K)`.
* `ProbabilityTheory.Kernel.ae_exists_mem_of_step_reach`,
  `ProbabilityTheory.Kernel.ae_exists_mem_of_step_reach_dirac`: almost-sure hitting of `A₁` from
  bounded-length positive-mass transition paths on `A₂`.
* `ProbabilityTheory.Kernel.ae_forall_transition_pos_of_countable`: on a countable state space with
  measurable singletons, every realized transition along a trajectory has strictly positive kernel
  singleton mass almost surely.
* `ProbabilityTheory.HasLaw.ae_exists_mem_of_partialTraj_reach`,
  `ProbabilityTheory.HasLaw.ae_exists_mem_of_step_reach`,
  `ProbabilityTheory.HasLaw.ae_forall_transition_pos_of_countable`: process-level transport along
  `HasLaw`.
-/

public section

open Filter Finset Function MeasureTheory Preorder ProbabilityTheory
open scoped ENNReal Topology

namespace ProbabilityTheory.Kernel

section StepKernelAndInvariance

variable {S : Type*} [MeasurableSpace S]

/-- Lift a time-indexed family of transition kernels `K : ℕ → Kernel S S` to a step kernel
`Kernel (Π _ : Finset.Iic n, S) S` for the Ionescu–Tulcea construction by reading the state at
time `n`. -/
noncomputable def markovStepKernel (K : ℕ → Kernel S S) (n : ℕ) :
    Kernel (Π _ : Finset.Iic n, S) S :=
  (K n).comap (fun h ↦ h ⟨n, Finset.mem_Iic.2 le_rfl⟩) (measurable_pi_apply _)

/-- Definitional unfolding of `ProbabilityTheory.Kernel.markovStepKernel`. -/
theorem markovStepKernel_def (K : ℕ → Kernel S S) (n : ℕ) :
    markovStepKernel K n =
      (K n).comap (fun h ↦ h ⟨n, Finset.mem_Iic.2 le_rfl⟩) (measurable_pi_apply _) := by
  rfl

/-- Evaluating `markovStepKernel K n` on a prefix `h` applies `K n` to the coordinate at time
`n`. -/
@[simp, grind =]
theorem markovStepKernel_apply (K : ℕ → Kernel S S) (n : ℕ) (h : Π _ : Finset.Iic n, S) :
    markovStepKernel K n h = K n (h ⟨n, Finset.mem_Iic.2 le_rfl⟩) := by
  rfl

instance instIsMarkovKernelMarkovStepKernel (K : ℕ → Kernel S S) [∀ n, IsMarkovKernel (K n)]
    (n : ℕ) : IsMarkovKernel (markovStepKernel K n) :=
  inferInstanceAs (IsMarkovKernel ((K n).comap _ _))

/-- A set `A : Set S` is invariant for a time-indexed family of transition kernels
`K : ℕ → Kernel S S` if every transition starting in `A` assigns zero mass to `Aᶜ`. -/
def IsKernelInvariant (K : ℕ → Kernel S S) (A : Set S) : Prop :=
  ∀ n x, x ∈ A → (K n) x Aᶜ = 0

/-- Definitional unfolding of `ProbabilityTheory.Kernel.IsKernelInvariant`. -/
theorem isKernelInvariant_def (K : ℕ → Kernel S S) (A : Set S) :
    IsKernelInvariant K A ↔ ∀ n x, x ∈ A → (K n) x Aᶜ = 0 := by
  rfl

/-- Characterization of `ProbabilityTheory.Kernel.IsKernelInvariant`. -/
theorem isKernelInvariant_iff {K : ℕ → Kernel S S} {A : Set S} :
    IsKernelInvariant K A ↔ ∀ n x, x ∈ A → (K n) x Aᶜ = 0 := by
  rfl

/-- The time-zero marginal of `trajMeasure μ₀ (markovStepKernel K)` is `μ₀`. -/
theorem trajMeasure_map_eval_zero (μ₀ : Measure S) (K : ℕ → Kernel S S)
    [∀ n, IsMarkovKernel (K n)] :
    (trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)).map (fun ω : ℕ → S ↦ ω 0) = μ₀ := by
  have hcomp : (fun ω : ℕ → S ↦ ω 0) =
      (fun u : (Π _ : Finset.Iic (0 : ℕ), S) ↦ u ⟨0, Finset.mem_Iic.2 le_rfl⟩) ∘
        frestrictLe (π := fun _ ↦ S) 0 :=
    rfl
  have hid : (fun u : (Π _ : Finset.Iic (0 : ℕ), S) ↦ u ⟨0, Finset.mem_Iic.2 le_rfl⟩) ∘
      (MeasurableEquiv.piUnique fun _ : Finset.Iic (0 : ℕ) ↦ S).symm = id := by
    funext x
    simp [MeasurableEquiv.piUnique, Equiv.piUnique, uniqueElim_const]
  have hmap0 : (trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)).map
      (frestrictLe (π := fun _ ↦ S) 0) =
      μ₀.map (MeasurableEquiv.piUnique fun _ : Finset.Iic (0 : ℕ) ↦ S).symm := by
    rw [trajMeasure, Measure.map_comp _ _ (measurable_frestrictLe 0), traj_map_frestrictLe,
      partialTraj_self, Measure.id_comp]
  calc (trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)).map (fun ω : ℕ → S ↦ ω 0)
      = ((trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)).map
          (frestrictLe (π := fun _ ↦ S) 0)).map
          (fun u : (Π _ : Finset.Iic (0 : ℕ), S) ↦ u ⟨0, Finset.mem_Iic.2 le_rfl⟩) := by
        rw [Measure.map_map (by fun_prop) (measurable_frestrictLe (X := fun _ ↦ S) 0), hcomp]
    _ = μ₀ := by
        rw [hmap0, Measure.map_map (by fun_prop) (MeasurableEquiv.measurable _), hid,
          Measure.map_id]

/-- If `A₂` is measurable and `K`-invariant and `μ₀ A₂ᶜ = 0`, then almost every trajectory under
`trajMeasure μ₀ (markovStepKernel K)` remains in `A₂` at all times. -/
theorem ae_forall_mem_of_isKernelInvariant (K : ℕ → Kernel S S) [∀ n, IsMarkovKernel (K n)]
    {A₂ : Set S} (hA₂ : MeasurableSet A₂) (hinv : IsKernelInvariant K A₂)
    (μ₀ : Measure S) [IsProbabilityMeasure μ₀] (hμ₀ : μ₀ A₂ᶜ = 0) :
    ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)), ∀ t : ℕ, ω t ∈ A₂ := by
  let P := trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)
  refine ae_all_iff.2 fun t ↦ ?_
  induction t with
  | zero =>
    rw [ae_iff]
    have hpre : {ω : ℕ → S | ¬ ω 0 ∈ A₂} = (fun ω : ℕ → S ↦ ω 0) ⁻¹' A₂ᶜ := rfl
    rw [hpre, ← Measure.map_apply (measurable_pi_apply 0) hA₂.compl,
      trajMeasure_map_eval_zero μ₀ K, hμ₀]
  | succ t ih =>
    rw [ae_iff]
    have hpre : {ω : ℕ → S | ¬ ω (t + 1) ∈ A₂} =
        (fun ω : ℕ → S ↦ (frestrictLe t ω, ω (t + 1))) ⁻¹' (Set.univ ×ˢ A₂ᶜ) := by
      ext ω
      simp
    have hmeas : Measurable (fun ω : ℕ → S ↦ (frestrictLe t ω, ω (t + 1))) :=
      (measurable_frestrictLe t).prodMk (measurable_pi_apply (t + 1))
    rw [hpre, ← Measure.map_apply hmeas (MeasurableSet.univ.prod hA₂.compl),
      ← map_frestrictLe_trajMeasure_compProd_eq_map_trajMeasure,
      Measure.compProd_apply_prod MeasurableSet.univ hA₂.compl, setLIntegral_univ,
      MeasureTheory.lintegral_map ((markovStepKernel K t).measurable_coe hA₂.compl)
        (measurable_frestrictLe t)]
    have hae : (fun ω : ℕ → S ↦ markovStepKernel K t (frestrictLe t ω) A₂ᶜ) =ᵐ[P] 0 := by
      filter_upwards [ih] with ω hω
      simp [markovStepKernel_apply, hinv t (ω t) hω]
    rw [lintegral_congr_ae hae]
    simp

end StepKernelAndInvariance

section UniformHitting

variable {S : Type*} [MeasurableSpace S]

private def avoidSet (A₁ : Set S) (n : ℕ) : Set (Π _ : Finset.Iic n, S) :=
  {z | ∀ i : Finset.Iic n, z i ∉ A₁}

private lemma measurableSet_avoidSet {A₁ : Set S} (hA₁ : MeasurableSet A₁) (n : ℕ) :
    MeasurableSet (avoidSet A₁ n) := by
  have heq : avoidSet A₁ n = ⋂ i : Finset.Iic n, (fun z : Π _ : Finset.Iic n, S ↦ z i) ⁻¹' A₁ᶜ := by
    ext z
    simp [avoidSet]
  rw [heq]
  exact MeasurableSet.iInter fun i ↦ (measurable_pi_apply i) hA₁.compl

private def hitWindowSet (A₁ : Set S) (t₀ t₁ : ℕ) : Set (Π _ : Finset.Iic t₁, S) :=
  {z | ∃ i : Finset.Iic t₁, t₀ ≤ i.1 ∧ z i ∈ A₁}

private lemma measurableSet_hitWindowSet {A₁ : Set S} (hA₁ : MeasurableSet A₁) (t₀ t₁ : ℕ) :
    MeasurableSet (hitWindowSet A₁ t₀ t₁) := by
  have heq : hitWindowSet A₁ t₀ t₁ =
      ⋃ i : {i : Finset.Iic t₁ // t₀ ≤ i.1},
        (fun z : Π _ : Finset.Iic t₁, S ↦ z i.1) ⁻¹' A₁ := by
    ext z
    simp [hitWindowSet]
  rw [heq]
  exact MeasurableSet.iUnion fun i ↦ (measurable_pi_apply i.1) hA₁

private lemma partialTraj_avoidSet_eq_zero_of_notMem (K : ℕ → Kernel S S)
    [∀ n, IsMarkovKernel (K n)] {A₁ : Set S} (hA₁ : MeasurableSet A₁)
    {t₀ t₁ : ℕ} (ht : t₀ ≤ t₁) {u : Π _ : Finset.Iic t₀, S} (hu : u ∉ avoidSet A₁ t₀) :
    partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ t₁ u (avoidSet A₁ t₁) = 0 := by
  simp only [avoidSet, Set.mem_ofPred_eq, not_forall, not_not] at hu
  obtain ⟨j, hj⟩ := hu
  let S₀ : Set (Π _ : Finset.Iic t₀, S) := {y | y j ∉ A₁}
  have hS₀ : MeasurableSet S₀ := hA₁.compl.preimage (measurable_pi_apply j)
  have huS₀ : u ∉ S₀ := by simpa [S₀] using hj
  have hsub : avoidSet A₁ t₁ ⊆ (frestrictLe₂ (π := fun _ ↦ S) ht) ⁻¹' S₀ := by
    intro z hz
    have hj' : j.1 ∈ Finset.Iic t₁ := Finset.mem_Iic.2 ((Finset.mem_Iic.1 j.2).trans ht)
    exact hz ⟨j.1, hj'⟩
  apply le_antisymm _ bot_le
  calc partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ t₁ u (avoidSet A₁ t₁)
      ≤ partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ t₁ u
          ((frestrictLe₂ (π := fun _ ↦ S) ht) ⁻¹' S₀) :=
        measure_mono hsub
    _ = ((partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ t₁ u).map
          (frestrictLe₂ (π := fun _ ↦ S) ht)) S₀ :=
        (Measure.map_apply (measurable_frestrictLe₂ (X := fun _ ↦ S) ht) hS₀).symm
    _ = (Measure.dirac u) S₀ := by
        rw [partialTraj_map_frestrictLe₂_apply (X := fun _ ↦ S) u ht,
          partialTraj_self, Kernel.id_apply]
    _ = 0 := by
        rw [Measure.dirac_apply' _ hS₀, Set.indicator_of_notMem huS₀]

/-- If `A₂` is measurable and `K`-invariant, `μ₀ A₂ᶜ = 0`, and from every prefix ending in `A₂` at
time `t₀` the chain hits `A₁` within `tStar > 0` steps with probability at least `ε > 0`, then
almost every trajectory under `trajMeasure μ₀ (markovStepKernel K)` visits `A₁` at some finite
time. -/
theorem ae_exists_mem_of_partialTraj_reach (K : ℕ → Kernel S S) [∀ n, IsMarkovKernel (K n)]
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : IsKernelInvariant K A₂) {tStar : ℕ} (htStar : 0 < tStar)
    {ε : ℝ≥0∞} (hε : 0 < ε)
    (hreach : ∀ (t₀ : ℕ) (x : Π _ : Finset.Iic t₀, S),
      x ⟨t₀, Finset.mem_Iic.2 le_rfl⟩ ∈ A₂ →
      ε ≤ (partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ (t₀ + tStar) x)
        {z | ∃ i : Finset.Iic (t₀ + tStar), t₀ ≤ i.1 ∧ z i ∈ A₁})
    (μ₀ : Measure S) [IsProbabilityMeasure μ₀] (hμ₀ : μ₀ A₂ᶜ = 0) :
    ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)), ∃ T : ℕ, ω T ∈ A₁ := by
  let κ := markovStepKernel K
  let P := trajMeasure (X := fun _ ↦ S) μ₀ κ
  let ν₀ : Measure (Π _ : Finset.Iic (0 : ℕ), S) :=
    μ₀.map (MeasurableEquiv.piUnique fun _ : Finset.Iic (0 : ℕ) ↦ S).symm
  have hP_map (n : ℕ) :
      P.map (frestrictLe (π := fun _ ↦ S) n) = (partialTraj (X := fun _ ↦ S) κ 0 n) ∘ₘ ν₀ := by
    dsimp [P]
    rw [trajMeasure, Measure.map_comp _ _ (measurable_frestrictLe (X := fun _ ↦ S) n),
      traj_map_frestrictLe]
  have hA₂_ae : ∀ᵐ ω ∂P, ∀ t : ℕ, ω t ∈ A₂ :=
    ae_forall_mem_of_isKernelInvariant K hA₂ hinv μ₀ hμ₀
  have hstep_decay : ∀ t₀ : ℕ,
      (P.map (frestrictLe (π := fun _ ↦ S) (t₀ + tStar))) (avoidSet A₁ (t₀ + tStar)) ≤
        (1 - ε) * (P.map (frestrictLe (π := fun _ ↦ S) t₀)) (avoidSet A₁ t₀) := by
    intro t₀
    have hcomp : P.map (frestrictLe (π := fun _ ↦ S) (t₀ + tStar)) =
        (partialTraj (X := fun _ ↦ S) κ t₀ (t₀ + tStar)) ∘ₘ
          (P.map (frestrictLe (π := fun _ ↦ S) t₀)) := by
      rw [hP_map (t₀ + tStar), hP_map t₀, Measure.comp_assoc,
        partialTraj_comp_partialTraj zero_le le_self_add]
    rw [hcomp, Measure.bind_apply (measurableSet_avoidSet hA₁ (t₀ + tStar))
      (Kernel.aemeasurable _)]
    let i₀ : Finset.Iic t₀ := ⟨t₀, Finset.mem_Iic.2 le_rfl⟩
    have hcoord_meas : MeasurableSet
        {u : Π _ : Finset.Iic t₀, S | u i₀ ∈ A₂} :=
      hA₂.preimage (measurable_pi_apply i₀)
    have hu_ae : ∀ᵐ u : (Π _ : Finset.Iic t₀, S) ∂(P.map (frestrictLe (π := fun _ ↦ S) t₀)),
        u i₀ ∈ A₂ := by
      rw [ae_map_iff (measurable_frestrictLe (X := fun _ ↦ S) t₀).aemeasurable hcoord_meas]
      exact hA₂_ae.mono fun ω hω ↦ hω t₀
    have hmono : ∀ᵐ u : (Π _ : Finset.Iic t₀, S) ∂(P.map (frestrictLe (π := fun _ ↦ S) t₀)),
        partialTraj (X := fun _ ↦ S) κ t₀ (t₀ + tStar) u (avoidSet A₁ (t₀ + tStar)) ≤
          (avoidSet A₁ t₀).indicator (fun _ ↦ (1 - ε : ℝ≥0∞)) u := by
      filter_upwards [hu_ae] with u huA₂
      by_cases hu : u ∈ avoidSet A₁ t₀
      · rw [Set.indicator_of_mem hu]
        have hsub : avoidSet A₁ (t₀ + tStar) ⊆ (hitWindowSet A₁ t₀ (t₀ + tStar))ᶜ := by
          intro z hz ⟨i, _, hi⟩
          exact hz i hi
        calc partialTraj (X := fun _ ↦ S) κ t₀ (t₀ + tStar) u (avoidSet A₁ (t₀ + tStar))
            ≤ partialTraj (X := fun _ ↦ S) κ t₀ (t₀ + tStar) u
                (hitWindowSet A₁ t₀ (t₀ + tStar))ᶜ :=
              measure_mono hsub
          _ = 1 - partialTraj (X := fun _ ↦ S) κ t₀ (t₀ + tStar) u
                (hitWindowSet A₁ t₀ (t₀ + tStar)) :=
              prob_compl_eq_one_sub (measurableSet_hitWindowSet hA₁ t₀ (t₀ + tStar))
          _ ≤ 1 - ε := tsub_le_tsub_left (hreach t₀ u huA₂) 1
      · rw [Set.indicator_of_notMem hu,
          partialTraj_avoidSet_eq_zero_of_notMem K hA₁ le_self_add hu]
    calc ∫⁻ u, partialTraj (X := fun _ ↦ S) κ t₀ (t₀ + tStar) u (avoidSet A₁ (t₀ + tStar))
            ∂(P.map (frestrictLe (π := fun _ ↦ S) t₀))
        ≤ ∫⁻ u, (avoidSet A₁ t₀).indicator (fun _ ↦ (1 - ε : ℝ≥0∞)) u
            ∂(P.map (frestrictLe (π := fun _ ↦ S) t₀)) := lintegral_mono_ae hmono
      _ = (1 - ε) * (P.map (frestrictLe (π := fun _ ↦ S) t₀)) (avoidSet A₁ t₀) := by
          rw [lintegral_indicator (measurableSet_avoidSet hA₁ t₀), MeasureTheory.setLIntegral_const,
            mul_comm]
  have hpow : ∀ m : ℕ,
      (P.map (frestrictLe (π := fun _ ↦ S) (m * tStar))) (avoidSet A₁ (m * tStar)) ≤
        (1 - ε) ^ m := by
    intro m
    induction m with
    | zero =>
      simp only [pow_zero]
      exact prob_le_one
    | succ m ih =>
      rw [Nat.succ_mul, pow_succ']
      calc (P.map (frestrictLe (π := fun _ ↦ S) (m * tStar + tStar)))
            (avoidSet A₁ (m * tStar + tStar))
          ≤ (1 - ε) * (P.map (frestrictLe (π := fun _ ↦ S) (m * tStar)))
              (avoidSet A₁ (m * tStar)) :=
            hstep_decay (m * tStar)
        _ ≤ (1 - ε) * (1 - ε) ^ m := by gcongr
  have hinter : {ω : ℕ → S | ∀ T : ℕ, ω T ∉ A₁} =
      ⋂ m : ℕ, frestrictLe (π := fun _ ↦ S) (m * tStar) ⁻¹' avoidSet A₁ (m * tStar) := by
    ext ω
    simp only [Set.mem_ofPred_eq, Set.mem_iInter, Set.mem_preimage, avoidSet]
    refine ⟨fun h m i ↦ h i.1, fun h T ↦ ?_⟩
    have hT : T ≤ T * tStar := Nat.le_mul_of_pos_right T htStar
    exact h T ⟨T, Finset.mem_Iic.2 hT⟩
  have hnull : P {ω : ℕ → S | ∀ T : ℕ, ω T ∉ A₁} = 0 := by
    have hle_pow : ∀ m : ℕ, P {ω : ℕ → S | ∀ T : ℕ, ω T ∉ A₁} ≤ (1 - ε) ^ m := by
      intro m
      calc P {ω : ℕ → S | ∀ T : ℕ, ω T ∉ A₁}
          = P (⋂ k : ℕ, frestrictLe (π := fun _ ↦ S) (k * tStar) ⁻¹'
              avoidSet A₁ (k * tStar)) := by rw [hinter]
        _ ≤ P (frestrictLe (π := fun _ ↦ S) (m * tStar) ⁻¹' avoidSet A₁ (m * tStar)) :=
            measure_mono (Set.iInter_subset _ m)
        _ = (P.map (frestrictLe (π := fun _ ↦ S) (m * tStar))) (avoidSet A₁ (m * tStar)) :=
            (Measure.map_apply (measurable_frestrictLe (X := fun _ ↦ S) (m * tStar))
              (measurableSet_avoidSet hA₁ (m * tStar))).symm
        _ ≤ (1 - ε) ^ m := hpow m
    have hlt : (1 - ε : ℝ≥0∞) < 1 := ENNReal.sub_lt_self ENNReal.one_ne_top one_ne_zero hε.ne'
    have htend : Tendsto (fun m : ℕ ↦ (1 - ε : ℝ≥0∞) ^ m) atTop (𝓝 0) :=
      ENNReal.tendsto_pow_atTop_nhds_zero_of_lt_one hlt
    exact le_bot_iff.1 (le_of_tendsto_of_tendsto tendsto_const_nhds htend
      (Eventually.of_forall hle_pow))
  rw [ae_iff]
  simpa only [not_exists] using hnull

/-- Multi-step transition mass lower bound along a finite state path `γ : Fin (k + 1) → S` for
`partialTraj (markovStepKernel K) t₀ (t₀ + k)`. -/
theorem markovStepKernel_prod_le_partialTraj [MeasurableSingletonClass S]
    (K : ℕ → Kernel S S) [∀ n, IsMarkovKernel (K n)] (t₀ k : ℕ)
    (u : Π _ : Finset.Iic t₀, S) (γ : Fin (k + 1) → S)
    (h₀ : u ⟨t₀, Finset.mem_Iic.2 le_rfl⟩ = γ 0) :
    (∏ j : Fin k, K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
        {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩}) ≤
      (partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ (t₀ + k) u)
        {z | z ⟨t₀ + k, Finset.mem_Iic.2 le_rfl⟩ = γ ⟨k, Nat.lt_succ_self k⟩} := by
  let κ := markovStepKernel K
  induction k with
  | zero =>
    simp only [Finset.univ_eq_empty, Finset.prod_empty]
    change 1 ≤ partialTraj (X := fun _ ↦ S) κ t₀ t₀ u
      {z : Π _ : Finset.Iic t₀, S | z ⟨t₀, Finset.mem_Iic.2 le_rfl⟩ = γ ⟨0, Nat.lt_succ_self 0⟩}
    rw [partialTraj_self, Kernel.id_apply]
    let i₀ : Finset.Iic t₀ := ⟨t₀, Finset.mem_Iic.2 le_rfl⟩
    let E₀ : Set (Π _ : Finset.Iic t₀, S) := {z | z i₀ = γ ⟨0, Nat.lt_succ_self 0⟩}
    have hE₀ : MeasurableSet E₀ :=
      (measurableSet_singleton _).preimage (measurable_pi_apply i₀)
    have hmem : u ∈ E₀ := h₀
    rw [Measure.dirac_apply' _ hE₀, Set.indicator_of_mem hmem, Pi.one_apply]
  | succ k ih =>
    let γ' : Fin (k + 1) → S := fun j ↦ γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩
    have ih' := ih γ' h₀
    let t₁ := t₀ + k
    have ht₁ : t₀ ≤ t₁ := le_self_add
    let i_k : Finset.Iic t₁ := ⟨t₁, Finset.mem_Iic.2 le_rfl⟩
    let i_k1 : Finset.Iic (t₁ + 1) := ⟨t₁ + 1, Finset.mem_Iic.2 le_rfl⟩
    let E_k : Set (Π _ : Finset.Iic t₁, S) :=
      {y | y i_k = γ ⟨k, Nat.lt_succ_of_lt (Nat.lt_succ_self k)⟩}
    let E_k1 : Set (Π _ : Finset.Iic (t₁ + 1), S) :=
      {z | z i_k1 = γ ⟨k + 1, Nat.lt_succ_self (k + 1)⟩}
    have hE_k : MeasurableSet E_k :=
      (measurableSet_singleton _).preimage (measurable_pi_apply i_k)
    have hE_k1 : MeasurableSet E_k1 :=
      (measurableSet_singleton _).preimage (measurable_pi_apply i_k1)
    have hcomp : partialTraj (X := fun _ ↦ S) κ t₀ (t₁ + 1) u =
        (partialTraj (X := fun _ ↦ S) κ t₁ (t₁ + 1)) ∘ₘ
          (partialTraj (X := fun _ ↦ S) κ t₀ t₁ u) := by
      rw [partialTraj_succ_eq_comp ht₁, Kernel.comp_apply]
    have hstep (y : Π _ : Finset.Iic t₁, S) :
        partialTraj (X := fun _ ↦ S) κ t₁ (t₁ + 1) y E_k1 =
          K t₁ (y i_k) {γ ⟨k + 1, Nat.lt_succ_self (k + 1)⟩} := by
      have hpre : E_k1 = (fun z : Π _ : Finset.Iic (t₁ + 1), S ↦ z i_k1) ⁻¹'
          {γ ⟨k + 1, Nat.lt_succ_self (k + 1)⟩} :=
        rfl
      rw [hpre, ← Measure.map_apply (measurable_pi_apply i_k1) (measurableSet_singleton _),
        ← Kernel.map_apply _ (measurable_pi_apply i_k1), map_partialTraj_succ_self t₁,
        markovStepKernel_apply]
    have hprod_eq : (∏ j : Fin (k + 1), K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩}) =
        (∏ j : Fin k, K (t₀ + j.1) (γ' ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ' ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩}) *
          K t₁ (γ ⟨k, Nat.lt_succ_of_lt (Nat.lt_succ_self k)⟩)
            {γ ⟨k + 1, Nat.lt_succ_self (k + 1)⟩} := by
      rw [Fin.prod_univ_castSucc]
      rfl
    rw [hprod_eq]
    calc (∏ j : Fin k, K (t₀ + j.1) (γ' ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
            {γ' ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩}) *
          K t₁ (γ ⟨k, Nat.lt_succ_of_lt (Nat.lt_succ_self k)⟩)
            {γ ⟨k + 1, Nat.lt_succ_self (k + 1)⟩}
        ≤ partialTraj (X := fun _ ↦ S) κ t₀ t₁ u E_k *
            K t₁ (γ ⟨k, Nat.lt_succ_of_lt (Nat.lt_succ_self k)⟩)
              {γ ⟨k + 1, Nat.lt_succ_self (k + 1)⟩} := by gcongr
      _ = ∫⁻ y in E_k, partialTraj (X := fun _ ↦ S) κ t₁ (t₁ + 1) y E_k1
            ∂(partialTraj (X := fun _ ↦ S) κ t₀ t₁ u) := by
          rw [mul_comm, ← MeasureTheory.setLIntegral_const E_k
            (K t₁ (γ ⟨k, Nat.lt_succ_of_lt (Nat.lt_succ_self k)⟩)
              {γ ⟨k + 1, Nat.lt_succ_self (k + 1)⟩})]
          refine setLIntegral_congr_fun hE_k fun y hy ↦ ?_
          rw [hstep y, hy]
      _ ≤ ∫⁻ y, partialTraj (X := fun _ ↦ S) κ t₁ (t₁ + 1) y E_k1
            ∂(partialTraj (X := fun _ ↦ S) κ t₀ t₁ u) :=
          setLIntegral_le_lintegral E_k _
      _ = partialTraj (X := fun _ ↦ S) κ t₀ (t₁ + 1) u E_k1 := by
          rw [hcomp, Measure.bind_apply hE_k1 (Kernel.aemeasurable _)]

/-- If `A₂` is measurable and `K`-invariant, `μ₀ A₂ᶜ = 0`, and from every state `x ∈ A₂` at time
`t₀` either `x ∈ A₁` or there exists a path of length `k ≤ tStar` into `A₁` with every transition
having mass at least `δ > 0`, then almost every trajectory under
`trajMeasure μ₀ (markovStepKernel K)` visits `A₁` at some finite time. -/
theorem ae_exists_mem_of_step_reach (K : ℕ → Kernel S S) [∀ n, IsMarkovKernel (K n)]
    [MeasurableSingletonClass S]
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : IsKernelInvariant K A₂) {tStar : ℕ} (htStar : 0 < tStar)
    {δ : ℝ≥0∞} (hδ : 0 < δ)
    (hreach : ∀ (t₀ : ℕ) (x : S), x ∈ A₂ → x ∈ A₁ ∨
      ∃ k ≤ tStar, ∃ γ : Fin (k + 1) → S,
        γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ A₁ ∧
        ∀ j : Fin k, δ ≤ K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩})
    (μ₀ : Measure S) [IsProbabilityMeasure μ₀] (hμ₀ : μ₀ A₂ᶜ = 0) :
    ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)), ∃ T : ℕ, ω T ∈ A₁ := by
  let δ' : ℝ≥0∞ := min δ 1
  have hδ'_pos : 0 < δ' := lt_min hδ zero_lt_one
  have hδ'_le_one : δ' ≤ 1 := min_le_right δ 1
  have hδ'_le : δ' ≤ δ := min_le_left δ 1
  let ε : ℝ≥0∞ := δ' ^ tStar
  have hε : 0 < ε := ENNReal.pow_pos hδ'_pos tStar
  refine ae_exists_mem_of_partialTraj_reach K hA₁ hA₂ hinv htStar hε ?_ μ₀ hμ₀
  intro t₀ u huA₂
  let x := u ⟨t₀, Finset.mem_Iic.2 le_rfl⟩
  have hpath : ∃ k ≤ tStar, ∃ γ : Fin (k + 1) → S,
      γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ A₁ ∧
      ∀ j : Fin k, δ ≤ K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
        {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩} := by
    rcases hreach t₀ x huA₂ with hxA₁ | hstep
    · exact ⟨0, Nat.zero_le tStar, fun _ ↦ x, rfl, hxA₁, fun j ↦ Fin.elim0 j⟩
    · exact hstep
  obtain ⟨k, hk, γ, hγ₀, hγk, hγstep⟩ := hpath
  have hε_le_k : ε ≤ δ' ^ k := pow_right_anti₀ (zero_le : 0 ≤ δ') hδ'_le_one hk
  have hk_le_prod : δ' ^ k ≤
      ∏ j : Fin k, K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
        {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩} := by
    calc δ' ^ k
        = ∏ _j : Fin k, δ' := by simp
      _ ≤ ∏ j : Fin k, K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
            {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩} := by
          gcongr with j
          exact hδ'_le.trans (hγstep j)
  have hk_le_pt := markovStepKernel_prod_le_partialTraj K t₀ k u γ hγ₀.symm
  have htk : t₀ + k ≤ t₀ + tStar := Nat.add_le_add_left hk t₀
  let ik : Finset.Iic (t₀ + k) := ⟨t₀ + k, Finset.mem_Iic.2 le_rfl⟩
  let S_k : Set (Π _ : Finset.Iic (t₀ + k), S) := {y | y ik ∈ A₁}
  have hS_k : MeasurableSet S_k := hA₁.preimage (measurable_pi_apply ik)
  have hsub1 : {y : Π _ : Finset.Iic (t₀ + k), S |
      y ik = γ ⟨k, Nat.lt_succ_self k⟩} ⊆ S_k := by
    intro y hy
    change y ik ∈ A₁
    rw [hy]
    exact hγk
  have hsub2 : (frestrictLe₂ (π := fun _ ↦ S) htk) ⁻¹' S_k ⊆
      hitWindowSet A₁ t₀ (t₀ + tStar) := by
    intro z hz
    exact ⟨⟨t₀ + k, Finset.mem_Iic.2 htk⟩, le_self_add, hz⟩
  calc ε ≤ δ' ^ k := hε_le_k
    _ ≤ ∏ j : Fin k, K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩} := hk_le_prod
    _ ≤ partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ (t₀ + k) u
          {y | y ik = γ ⟨k, Nat.lt_succ_self k⟩} := hk_le_pt
    _ ≤ partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ (t₀ + k) u S_k :=
          measure_mono hsub1
    _ = ((partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ (t₀ + tStar) u).map
          (frestrictLe₂ (π := fun _ ↦ S) htk)) S_k := by
        rw [partialTraj_map_frestrictLe₂_apply (X := fun _ ↦ S) u htk]
    _ = partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ (t₀ + tStar) u
          ((frestrictLe₂ (π := fun _ ↦ S) htk) ⁻¹' S_k) :=
        Measure.map_apply (measurable_frestrictLe₂ (X := fun _ ↦ S) htk) hS_k
    _ ≤ partialTraj (X := fun _ ↦ S) (markovStepKernel K) t₀ (t₀ + tStar) u
          (hitWindowSet A₁ t₀ (t₀ + tStar)) := measure_mono hsub2

/-- Specialization of `ae_exists_mem_of_step_reach` to a Dirac initial distribution at
`x₀ ∈ A₂`. -/
theorem ae_exists_mem_of_step_reach_dirac (K : ℕ → Kernel S S) [∀ n, IsMarkovKernel (K n)]
    [MeasurableSingletonClass S]
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : IsKernelInvariant K A₂) {tStar : ℕ} (htStar : 0 < tStar)
    {δ : ℝ≥0∞} (hδ : 0 < δ)
    (hreach : ∀ (t₀ : ℕ) (x : S), x ∈ A₂ → x ∈ A₁ ∨
      ∃ k ≤ tStar, ∃ γ : Fin (k + 1) → S,
        γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ A₁ ∧
        ∀ j : Fin k, δ ≤ K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩})
    {x₀ : S} (hx₀ : x₀ ∈ A₂) :
    ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ S) (Measure.dirac x₀) (markovStepKernel K)),
      ∃ T : ℕ, ω T ∈ A₁ :=
  ae_exists_mem_of_step_reach K hA₁ hA₂ hinv htStar hδ hreach (Measure.dirac x₀) (by
    rw [Measure.dirac_apply' _ hA₂.compl, Set.indicator_of_notMem (Set.notMem_compl_iff.2 hx₀)])

end UniformHitting

section CountableTransitionPos

variable {S : Type*} [MeasurableSpace S]

/-- On a countable state space with measurable singletons, almost every trajectory under
`trajMeasure μ₀ (markovStepKernel K)` takes only steps of strictly positive transition mass. -/
theorem ae_forall_transition_pos_of_countable [Countable S] [MeasurableSingletonClass S]
    (K : ℕ → Kernel S S) [∀ n, IsMarkovKernel (K n)]
    (μ₀ : Measure S) [IsProbabilityMeasure μ₀] :
    ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel K)),
      ∀ t : ℕ, 0 < (K t) (ω t) {ω (t + 1)} := by
  let κ := markovStepKernel K
  let P := trajMeasure (X := fun _ ↦ S) μ₀ κ
  let bad : Set (ℕ → S) := ⋃ (t : ℕ) (s : S) (s' : S),
    if (K t) s {s'} = 0 then {ω | ω t = s ∧ ω (t + 1) = s'} else ∅
  have hsub : {ω : ℕ → S | ¬ ∀ t : ℕ, 0 < (K t) (ω t) {ω (t + 1)}} ⊆ bad := by
    intro ω hω
    push Not at hω
    obtain ⟨t, ht⟩ := hω
    have ht0 : (K t) (ω t) {ω (t + 1)} = 0 := nonpos_iff_eq_zero.1 ht
    refine Set.mem_iUnion.2 ⟨t, Set.mem_iUnion.2 ⟨ω t, Set.mem_iUnion.2 ⟨ω (t + 1), ?_⟩⟩⟩
    split_ifs
    exact ⟨rfl, rfl⟩
  have hbad : P bad = 0 := by
    refine measure_iUnion_null fun t ↦ measure_iUnion_null fun s ↦ measure_iUnion_null fun s' ↦ ?_
    split_ifs with h0
    · let it : Finset.Iic t := ⟨t, Finset.mem_Iic.2 le_rfl⟩
      let U : Set (Π _ : Finset.Iic t, S) := {u | u it = s}
      let V : Set S := {s'}
      have hU : MeasurableSet U :=
        (measurableSet_singleton s).preimage (measurable_pi_apply it)
      have hV : MeasurableSet V := measurableSet_singleton s'
      have hpre : {ω : ℕ → S | ω t = s ∧ ω (t + 1) = s'} =
          (fun ω : ℕ → S ↦ (frestrictLe t ω, ω (t + 1))) ⁻¹' (U ×ˢ V) := by
        ext ω
        simp [U, V, it]
      have hmeas : Measurable (fun ω : ℕ → S ↦ (frestrictLe t ω, ω (t + 1))) :=
        (measurable_frestrictLe t).prodMk (measurable_pi_apply (t + 1))
      rw [hpre, ← Measure.map_apply hmeas (hU.prod hV),
        ← map_frestrictLe_trajMeasure_compProd_eq_map_trajMeasure,
        Measure.compProd_apply_prod hU hV]
      have hzero : Set.EqOn (fun u : Π _ : Finset.Iic t, S ↦ κ t u V) 0 U := by
        intro u hu
        simp only [κ, markovStepKernel_apply, V, Pi.zero_apply]
        change K t (u it) {s'} = 0
        rw [hu, h0]
      rw [setLIntegral_congr_fun hU hzero]
      simp
    · exact measure_empty
  rw [ae_iff]
  exact measure_mono_null hsub hbad

end CountableTransitionPos

end ProbabilityTheory.Kernel

namespace ProbabilityTheory.HasLaw

section Transport

variable {S Ω : Type*} [MeasurableSpace S] [MeasurableSpace Ω]

/-- Transport `ae_exists_mem_of_partialTraj_reach` along `HasLaw` to an arbitrary stochastic
process `X : ℕ → Ω → S`. -/
theorem ae_exists_mem_of_partialTraj_reach {K : ℕ → Kernel S S} [∀ n, IsMarkovKernel (K n)]
    {μ₀ : Measure S} [IsProbabilityMeasure μ₀] {P : Measure Ω} {X : ℕ → Ω → S}
    (hX : HasLaw (fun ω n ↦ X n ω)
      (Kernel.trajMeasure (X := fun _ ↦ S) μ₀ (Kernel.markovStepKernel K)) P)
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : Kernel.IsKernelInvariant K A₂) {tStar : ℕ} (htStar : 0 < tStar)
    {ε : ℝ≥0∞} (hε : 0 < ε)
    (hreach : ∀ (t₀ : ℕ) (x : Π _ : Finset.Iic t₀, S),
      x ⟨t₀, Finset.mem_Iic.2 le_rfl⟩ ∈ A₂ →
      ε ≤ (Kernel.partialTraj (X := fun _ ↦ S) (Kernel.markovStepKernel K) t₀ (t₀ + tStar) x)
        {z | ∃ i : Finset.Iic (t₀ + tStar), t₀ ≤ i.1 ∧ z i ∈ A₁})
    (hμ₀ : μ₀ A₂ᶜ = 0) :
    ∀ᵐ ω ∂P, ∃ T : ℕ, X T ω ∈ A₁ := by
  have hm : MeasurableSet {w : ℕ → S | ∃ T : ℕ, w T ∈ A₁} := by
    convert MeasurableSet.iUnion fun T : ℕ ↦ (measurable_pi_apply T) hA₁ using 1
    ext w
    simp
  exact (hX.ae_iff (measurableSet_setOfPred.1 hm)).2
    (Kernel.ae_exists_mem_of_partialTraj_reach K hA₁ hA₂ hinv htStar hε hreach μ₀ hμ₀)

/-- Transport `ae_exists_mem_of_step_reach` along `HasLaw` to an arbitrary stochastic process
`X : ℕ → Ω → S`. -/
theorem ae_exists_mem_of_step_reach [MeasurableSingletonClass S]
    {K : ℕ → Kernel S S} [∀ n, IsMarkovKernel (K n)]
    {μ₀ : Measure S} [IsProbabilityMeasure μ₀] {P : Measure Ω} {X : ℕ → Ω → S}
    (hX : HasLaw (fun ω n ↦ X n ω)
      (Kernel.trajMeasure (X := fun _ ↦ S) μ₀ (Kernel.markovStepKernel K)) P)
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : Kernel.IsKernelInvariant K A₂) {tStar : ℕ} (htStar : 0 < tStar)
    {δ : ℝ≥0∞} (hδ : 0 < δ)
    (hreach : ∀ (t₀ : ℕ) (x : S), x ∈ A₂ → x ∈ A₁ ∨
      ∃ k ≤ tStar, ∃ γ : Fin (k + 1) → S,
        γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ A₁ ∧
        ∀ j : Fin k, δ ≤ K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩})
    (hμ₀ : μ₀ A₂ᶜ = 0) :
    ∀ᵐ ω ∂P, ∃ T : ℕ, X T ω ∈ A₁ := by
  have hm : MeasurableSet {w : ℕ → S | ∃ T : ℕ, w T ∈ A₁} := by
    convert MeasurableSet.iUnion fun T : ℕ ↦ (measurable_pi_apply T) hA₁ using 1
    ext w
    simp
  exact (hX.ae_iff (measurableSet_setOfPred.1 hm)).2
    (Kernel.ae_exists_mem_of_step_reach K hA₁ hA₂ hinv htStar hδ hreach μ₀ hμ₀)

/-- Transport `ae_forall_transition_pos_of_countable` along `HasLaw` to an arbitrary stochastic
process `X : ℕ → Ω → S`. -/
theorem ae_forall_transition_pos_of_countable [Countable S] [MeasurableSingletonClass S]
    {K : ℕ → Kernel S S} [∀ n, IsMarkovKernel (K n)]
    {μ₀ : Measure S} [IsProbabilityMeasure μ₀] {P : Measure Ω} {X : ℕ → Ω → S}
    (hX : HasLaw (fun ω n ↦ X n ω)
      (Kernel.trajMeasure (X := fun _ ↦ S) μ₀ (Kernel.markovStepKernel K)) P) :
    ∀ᵐ ω ∂P, ∀ t : ℕ, 0 < (K t) (X t ω) {X (t + 1) ω} := by
  have hm : MeasurableSet {w : ℕ → S | ∀ t : ℕ, 0 < (K t) (w t) {w (t + 1)}} := by
    have heq : {w : ℕ → S | ∀ t : ℕ, 0 < (K t) (w t) {w (t + 1)}} =
        ⋂ t : ℕ, (fun w : ℕ → S ↦ (w t, w (t + 1))) ⁻¹'
          {q : S × S | 0 < (K t) q.1 {q.2}} := by
      ext w
      simp
    rw [heq]
    refine MeasurableSet.iInter fun t ↦ ?_
    have hpair : Measurable (fun w : ℕ → S ↦ (w t, w (t + 1))) :=
      (measurable_pi_apply t).prodMk (measurable_pi_apply (t + 1))
    have hG : MeasurableSet {q : S × S | 0 < (K t) q.1 {q.2}} := by
      rw [← Set.biUnion_of_singleton {q : S × S | 0 < (K t) q.1 {q.2}}]
      exact MeasurableSet.biUnion (Set.to_countable _) fun q _ ↦ measurableSet_singleton q
    exact hpair hG
  exact (hX.ae_iff (measurableSet_setOfPred.1 hm)).2
    (Kernel.ae_forall_transition_pos_of_countable K μ₀)

end Transport

end ProbabilityTheory.HasLaw
