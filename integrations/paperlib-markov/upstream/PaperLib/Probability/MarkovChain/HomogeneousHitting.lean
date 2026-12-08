/-
Copyright (c) 2026 The PaperLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: The PaperLib contributors
-/
/- Lean 4.33 compatibility adaptation by Samplinglib of Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Expose membership of the two cylinder events at the deterministic start. -/
module

public import PaperLib.Probability.MarkovChain.UniformHitting
public import TauCeti.Probability.MarkovChain.Examples.Absorbing
public import TauCeti.Probability.Process.MarkovChain

import TauCeti.Probability.Kernel.IonescuTulcea.Traj

/-!
# Homogeneous Markov Chain Hitting and Sharpness Counterexamples

This module bridges time-homogeneous Markov chains (`TauCeti.Probability.markovChainLaw`) to
Ionescu–Tulcea step-kernel trajectory measures (`ProbabilityTheory.Kernel.trajMeasure`),
specializes the uniform step-reach hitting and countable transition-positivity theorems to
homogeneous chains and `ProbabilityTheory.HasLaw`, and establishes absorbing-chain hitting and
sharpness counterexamples for the hitting hypotheses, proved under standard Lean axioms (`propext`,
`Classical.choice`, `Quot.sound`).

## Main results

* `PaperLib.ProbabilityTheory.Kernel.markovChainLaw_eq_trajMeasure`: identification of
  `TauCeti.Probability.markovChainLaw` with `ProbabilityTheory.Kernel.trajMeasure` of a constant
  kernel sequence.
* `PaperLib.ProbabilityTheory.Kernel.ae_exists_mem_of_step_reach_markovChainLaw`,
  `PaperLib.ProbabilityTheory.Kernel.ae_exists_mem_of_step_reach_markovChainLaw_dirac`,
  `PaperLib.ProbabilityTheory.Kernel.ae_forall_transition_pos_of_countable_markovChainLaw`:
  homogeneous specializations of `ProbabilityTheory.Kernel.ae_exists_mem_of_step_reach` and
  `ProbabilityTheory.Kernel.ae_forall_transition_pos_of_countable`.
* `PaperLib.ProbabilityTheory.HasLaw.ae_exists_mem_of_step_reach_markovChainLaw`,
  `PaperLib.ProbabilityTheory.HasLaw.ae_forall_transition_pos_of_countable_markovChainLaw`:
  process-level transport along `ProbabilityTheory.HasLaw`.
* `PaperLib.ProbabilityTheory.Kernel.absorbingChain_ae_exists_mem_true`,
  `PaperLib.ProbabilityTheory.Kernel.not_ae_exists_mem_true_absorbingChain_one`,
  `PaperLib.ProbabilityTheory.Kernel.not_ae_exists_mem_of_not_isKernelInvariant`,
  `PaperLib.ProbabilityTheory.Kernel.not_ae_exists_mem_of_compl_ne_zero`: two-state absorbing
  chain hitting result and sharpness counterexamples for `0 < δ`, `IsKernelInvariant`, and
  `μ₀ A₂ᶜ = 0`.

## References

* R. Douc, É. Moulines, P. Priouret, and P. Soulier, *Markov Chains*, Springer, Cham, 2018,
  doi:10.1007/978-3-319-97704-1.
* M. Hairer and J. C. Mattingly, "Yet Another Look at Harris' Ergodic Theorem for Markov Chains",
  in *Seminar on Stochastic Analysis, Random Fields and Applications VI*, Springer, Basel, 2011,
  doi:10.1007/978-3-0348-0021-1_7.
* S. P. Meyn and R. L. Tweedie, *Markov Chains and Stochastic Stability*, 2nd ed., Cambridge
  University Press, 2009, doi:10.1017/cbo9780511626630.
* J. S. Rosenthal, "Minorization Conditions and Convergence Rates for Markov Chain Monte Carlo",
  *J. Amer. Statist. Assoc.* **90** (1995), 558–566, doi:10.1080/01621459.1995.10476548.

## Tags

Markov chain, hitting time, Ionescu–Tulcea, absorbing chain
-/

public section

open Filter Finset Function MeasureTheory Preorder ProbabilityTheory
open ProbabilityTheory.Kernel TauCeti.Probability
open scoped ENNReal Topology

namespace PaperLib.ProbabilityTheory.Kernel

section HomogeneousMarkovChain

private def iicEquivFin (α : Type*) [MeasurableSpace α] (n : ℕ) :
    ((_ : ↥(Finset.Iic n)) → α) ≃ᵐ (Fin (n + 1) → α) :=
  (MeasurableEquiv.piCongrLeft (fun _ : ↥(Finset.Iic n) ↦ α)
    ((Finset.Iic n).orderIsoOfFin (k := n + 1) (by simp))).symm

private theorem coe_orderIsoIic_apply (n : ℕ) (i : Fin (n + 1)) :
    (((Finset.Iic n).orderIsoOfFin (k := n + 1) (by simp) i : ↥(Finset.Iic n)) : ℕ) = i := by
  rw [Finset.coe_orderIsoOfFin_apply]
  symm
  exact congrFun (Finset.orderEmbOfFin_unique (by simp)
    (fun j ↦ Finset.mem_Iic.2 (Nat.le_of_lt_succ j.2)) Fin.val_strictMono) i

@[simp]
private theorem iicEquivFin_apply (n : ℕ) {α : Type*} [MeasurableSpace α]
    (u : (_ : ↥(Finset.Iic n)) → α) (i : Fin (n + 1)) :
    iicEquivFin α n u i = u ⟨i.1, Finset.mem_Iic.2 (Nat.lt_succ_iff.1 i.2)⟩ := by
  change u ((Finset.Iic n).orderIsoOfFin (k := n + 1) (by simp) i) = _
  congr 1
  ext
  exact coe_orderIsoIic_apply n i

/-- Identification of `TauCeti.Probability.markovChainLaw μ₀ κ` with the Ionescu–Tulcea
trajectory measure `ProbabilityTheory.Kernel.trajMeasure μ₀ (markovStepKernel (fun _ ↦ κ))`
for any finite initial measure `μ₀`. -/
theorem markovChainLaw_eq_trajMeasure {S : Type*} [MeasurableSpace S]
    (μ₀ : Measure S) [IsFiniteMeasure μ₀] (κ : Kernel S S) [IsMarkovKernel κ] :
    markovChainLaw μ₀ κ =
      trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel (fun _ ↦ κ)) := by
  let μ := trajMeasure (X := fun _ ↦ S) μ₀ (markovStepKernel (fun _ ↦ κ))
  refine (Measure.eq_markovChainLaw μ₀ κ
    (trajMeasure_map_eval_zero μ₀ (fun _ ↦ κ)) fun n ↦ ?_).symm
  have he : Measurable (iicEquivFin S n) := (iicEquivFin S n).measurable
  have hmap : Measurable (Prod.map (iicEquivFin S n) (id : S → S)) := he.prodMap measurable_id
  have hstep : markovStepKernel (fun _ ↦ κ) n =
      (κ.comap (fun w : Fin (n + 1) → S ↦ w (Fin.last n))
        (measurable_pi_apply (Fin.last n))).comap (iicEquivFin S n) he := by
    ext u s _
    simp [markovStepKernel_apply, ProbabilityTheory.Kernel.comap_apply, iicEquivFin_apply]
  calc μ.map (fun x : ℕ → S ↦ ((fun i : Fin (n + 1) ↦ x i.1), x (n + 1)))
      = (μ.map (fun x : ℕ → S ↦ (frestrictLe n x, x (n + 1)))).map
          (Prod.map (iicEquivFin S n) id) := by
        rw [Measure.map_map hmap (by fun_prop)]
        congr 1
        funext x
        apply Prod.ext
        · funext i
          simp [iicEquivFin_apply]
        · rfl
    _ = ((μ.map (frestrictLe (π := fun _ ↦ S) n)) ⊗ₘ
          markovStepKernel (fun _ ↦ κ) n).map (Prod.map (iicEquivFin S n) id) := by
        rw [map_frestrictLe_trajMeasure_compProd_eq_map_trajMeasure_of_sFinite]
    _ = (μ.map (frestrictLe (π := fun _ ↦ S) n)).map (iicEquivFin S n) ⊗ₘ
          κ.comap (fun w : Fin (n + 1) → S ↦ w (Fin.last n))
            (measurable_pi_apply (Fin.last n)) := by
        rw [hstep]
        exact Measure.map_prodMap_compProd_comap _ _ he
    _ = _ := by
        rw [Measure.map_map he (measurable_frestrictLe n)]
        congr 2
        funext x i
        exact iicEquivFin_apply n (frestrictLe n x) i

/-- Homogeneous specialization of `ProbabilityTheory.Kernel.ae_exists_mem_of_step_reach` to
`TauCeti.Probability.markovChainLaw`. -/
theorem ae_exists_mem_of_step_reach_markovChainLaw {S : Type*} [MeasurableSpace S]
    [MeasurableSingletonClass S] (κ : Kernel S S) [IsMarkovKernel κ]
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : ∀ x ∈ A₂, κ x A₂ᶜ = 0) {tStar : ℕ} (htStar : 0 < tStar)
    {δ : ℝ≥0∞} (hδ : 0 < δ)
    (hreach : ∀ x ∈ A₂, x ∈ A₁ ∨
      ∃ k ≤ tStar, ∃ γ : Fin (k + 1) → S,
        γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ A₁ ∧
        ∀ j : Fin k, δ ≤ κ (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩})
    (μ₀ : Measure S) [IsProbabilityMeasure μ₀] (hμ₀ : μ₀ A₂ᶜ = 0) :
    ∀ᵐ ω ∂(markovChainLaw μ₀ κ), ∃ T : ℕ, ω T ∈ A₁ := by
  rw [markovChainLaw_eq_trajMeasure]
  exact ae_exists_mem_of_step_reach (fun _ ↦ κ) hA₁ hA₂
    (isKernelInvariant_iff.2 fun _ x hx ↦ hinv x hx) htStar hδ (fun _ x hx ↦ hreach x hx) μ₀ hμ₀

/-- Homogeneous Dirac specialization of `ae_exists_mem_of_step_reach_markovChainLaw` starting at
`x₀ ∈ A₂`. -/
theorem ae_exists_mem_of_step_reach_markovChainLaw_dirac {S : Type*} [MeasurableSpace S]
    [MeasurableSingletonClass S] (κ : Kernel S S) [IsMarkovKernel κ]
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : ∀ x ∈ A₂, κ x A₂ᶜ = 0) {tStar : ℕ} (htStar : 0 < tStar)
    {δ : ℝ≥0∞} (hδ : 0 < δ)
    (hreach : ∀ x ∈ A₂, x ∈ A₁ ∨
      ∃ k ≤ tStar, ∃ γ : Fin (k + 1) → S,
        γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ A₁ ∧
        ∀ j : Fin k, δ ≤ κ (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩})
    {x₀ : S} (hx₀ : x₀ ∈ A₂) :
    ∀ᵐ ω ∂(markovChainLaw (Measure.dirac x₀) κ), ∃ T : ℕ, ω T ∈ A₁ :=
  ae_exists_mem_of_step_reach_markovChainLaw κ hA₁ hA₂ hinv htStar hδ hreach (Measure.dirac x₀) (by
    rw [Measure.dirac_apply' _ hA₂.compl, Set.indicator_of_notMem (Set.notMem_compl_iff.2 hx₀)])

/-- Homogeneous specialization of `ProbabilityTheory.Kernel.ae_forall_transition_pos_of_countable`
to `TauCeti.Probability.markovChainLaw`. -/
theorem ae_forall_transition_pos_of_countable_markovChainLaw {S : Type*} [MeasurableSpace S]
    [Countable S] [MeasurableSingletonClass S] (κ : Kernel S S) [IsMarkovKernel κ]
    (μ₀ : Measure S) [IsProbabilityMeasure μ₀] :
    ∀ᵐ ω ∂(markovChainLaw μ₀ κ), ∀ t : ℕ, 0 < κ (ω t) {ω (t + 1)} := by
  rw [markovChainLaw_eq_trajMeasure]
  exact ae_forall_transition_pos_of_countable (fun _ ↦ κ) μ₀

end HomogeneousMarkovChain

end PaperLib.ProbabilityTheory.Kernel

namespace PaperLib.ProbabilityTheory.HasLaw

open TauCeti.Probability

section HomogeneousTransport

variable {S Ω : Type*} [MeasurableSpace S] [MeasurableSpace Ω]

/-- Transport `PaperLib.ProbabilityTheory.Kernel.ae_exists_mem_of_step_reach_markovChainLaw` along
`ProbabilityTheory.HasLaw`. -/
theorem ae_exists_mem_of_step_reach_markovChainLaw [MeasurableSingletonClass S]
    {κ : Kernel S S} [IsMarkovKernel κ] {μ₀ : Measure S} [IsProbabilityMeasure μ₀]
    {P : Measure Ω} {X : ℕ → Ω → S}
    (hX : HasLaw (fun ω n ↦ X n ω) (markovChainLaw μ₀ κ) P)
    {A₁ A₂ : Set S} (hA₁ : MeasurableSet A₁) (hA₂ : MeasurableSet A₂)
    (hinv : ∀ x ∈ A₂, κ x A₂ᶜ = 0) {tStar : ℕ} (htStar : 0 < tStar)
    {δ : ℝ≥0∞} (hδ : 0 < δ)
    (hreach : ∀ x ∈ A₂, x ∈ A₁ ∨
      ∃ k ≤ tStar, ∃ γ : Fin (k + 1) → S,
        γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ A₁ ∧
        ∀ j : Fin k, δ ≤ κ (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩})
    (hμ₀ : μ₀ A₂ᶜ = 0) :
    ∀ᵐ ω ∂P, ∃ T : ℕ, X T ω ∈ A₁ := by
  rw [PaperLib.ProbabilityTheory.Kernel.markovChainLaw_eq_trajMeasure] at hX
  exact hX.ae_exists_mem_of_step_reach hA₁ hA₂
    (ProbabilityTheory.Kernel.isKernelInvariant_iff.2 fun _ x hx ↦ hinv x hx) htStar hδ
    (fun _ x hx ↦ hreach x hx) hμ₀

/-- Transport
`PaperLib.ProbabilityTheory.Kernel.ae_forall_transition_pos_of_countable_markovChainLaw` along
`ProbabilityTheory.HasLaw`. -/
theorem ae_forall_transition_pos_of_countable_markovChainLaw [Countable S]
    [MeasurableSingletonClass S] {κ : Kernel S S} [IsMarkovKernel κ]
    {μ₀ : Measure S} [IsProbabilityMeasure μ₀] {P : Measure Ω} {X : ℕ → Ω → S}
    (hX : HasLaw (fun ω n ↦ X n ω) (markovChainLaw μ₀ κ) P) :
    ∀ᵐ ω ∂P, ∀ t : ℕ, 0 < κ (X t ω) {X (t + 1) ω} := by
  rw [PaperLib.ProbabilityTheory.Kernel.markovChainLaw_eq_trajMeasure] at hX
  exact hX.ae_forall_transition_pos_of_countable

end HomogeneousTransport

end PaperLib.ProbabilityTheory.HasLaw

namespace PaperLib.ProbabilityTheory.Kernel

section WitnessesAndSharpness

/-- For any `p < 1`, the two-state absorbing chain `absorbingChain p` hits the absorbing state
`true` almost surely from every initial probability measure `μ₀`. -/
theorem absorbingChain_ae_exists_mem_true (p : unitInterval) (hp : p < 1)
    (μ₀ : Measure Bool) [IsProbabilityMeasure μ₀] :
    ∀ᵐ ω ∂(markovChainLaw μ₀ (absorbingChain p)), ∃ T : ℕ, ω T = true := by
  let δ : ℝ≥0∞ := 1 - (unitInterval.toNNReal p : ℝ≥0∞)
  have hδ : 0 < δ := tsub_pos_of_lt (by exact_mod_cast hp)
  have hfalse_true : (absorbingChain p false) {true} = δ := by
    have hc : ({false} : Set Bool)ᶜ = {true} := by ext b; cases b <;> simp
    rw [← hc, measure_compl (measurableSet_singleton false) (measure_ne_top _ _),
      measure_univ, absorbingChain_false]
    simp [δ]
  have hreach : ∀ x ∈ (Set.univ : Set Bool), x ∈ ({true} : Set Bool) ∨
      ∃ k ≤ 1, ∃ γ : Fin (k + 1) → Bool,
        γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ ({true} : Set Bool) ∧
        ∀ j : Fin k, δ ≤ absorbingChain p (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
          {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩} := by
    intro x _
    cases x with
    | true => exact Or.inl rfl
    | false =>
      refine Or.inr ⟨1, le_rfl, ![false, true], rfl, rfl, fun j ↦ ?_⟩
      fin_cases j
      exact hfalse_true.ge
  simpa only [Set.mem_singleton_iff] using
    ae_exists_mem_of_step_reach_markovChainLaw (absorbingChain p)
      (measurableSet_singleton true) MeasurableSet.univ
      (fun _ _ ↦ by rw [Set.compl_univ, measure_empty])
      Nat.one_pos hδ hreach μ₀ (by rw [Set.compl_univ, measure_empty])

/-- Sharpness counterexample for `0 < δ`: when `p = 1`, `absorbingChain 1` reaches `{true}` from
`false` in one step with probability `δ = 0`, and almost-sure hitting of `{true}` fails starting
from `false`. -/
theorem not_ae_exists_mem_true_absorbingChain_one :
    ¬ ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ Bool) (Measure.dirac false)
        (markovStepKernel (fun _ ↦ absorbingChain 1))),
      ∃ T : ℕ, ω T = true := by
  rw [← markovChainLaw_eq_trajMeasure]
  have hae : ∀ᵐ ω ∂(markovChainLaw (Measure.dirac false) (absorbingChain 1)),
      ∀ T : ℕ, ω T = false := by
    refine ae_all_iff.2 fun T ↦ ?_
    have heval : Measurable (fun ω : ℕ → Bool ↦ ω T) := measurable_pi_apply T
    rw [← ae_map_iff heval.aemeasurable (p := fun b : Bool ↦ b = false)
      (measurableSet_singleton false), Measure.markovChainLaw_map_eval,
      Measure.dirac_bind (absorbingChain 1 ^ T).measurable, absorbingChain_pow_false]
    simp
  intro hhit
  have hbot : ∀ᵐ _ω ∂(markovChainLaw (Measure.dirac false) (absorbingChain 1)), False := by
    filter_upwards [hae, hhit] with ω hω ⟨T, hT⟩
    exact Bool.false_ne_true ((hω T).symm.trans hT)
  exact absurd (ae_iff.1 hbot) (by simp)

private noncomputable def trapChain : Kernel (Fin 3) (Fin 3) :=
  Kernel.ofFunOfCountable fun x ↦ match x with
    | 0 => bernoulliMeasure (1 : Fin 3) 2 ⟨1 / 2, by norm_num, by norm_num⟩
    | 1 => Measure.dirac 1
    | 2 => Measure.dirac 2

private theorem trapChain_zero :
    trapChain 0 = bernoulliMeasure (1 : Fin 3) 2 ⟨1 / 2, by norm_num, by norm_num⟩ :=
  rfl

private theorem trapChain_one : trapChain 1 = Measure.dirac 1 :=
  rfl

private theorem trapChain_two : trapChain 2 = Measure.dirac 2 :=
  rfl

private instance instIsMarkovKernelTrapChain : IsMarkovKernel trapChain := by
  refine ⟨fun x ↦ ?_⟩
  fin_cases x
  · change IsProbabilityMeasure (trapChain 0); rw [trapChain_zero]; infer_instance
  · change IsProbabilityMeasure (trapChain 1); rw [trapChain_one]; infer_instance
  · change IsProbabilityMeasure (trapChain 2); rw [trapChain_two]; infer_instance

/-- Sharpness counterexample for `IsKernelInvariant K A₂`: on `Fin 3`, state `0` transitions to
`1` and `2` with equal probability `1 / 2`, while `1` and `2` are absorbing. Taking `A₁ = {1}` and
`A₂ = {0}`, every state in `A₂` reaches `A₁` in `1` step with probability `1 / 2 > 0`, yet `A₂` is
not invariant and hitting `A₁` from `0` fails with probability `1 / 2`. -/
theorem not_ae_exists_mem_of_not_isKernelInvariant :
    ∃ (K : ℕ → Kernel (Fin 3) (Fin 3)) (_ : ∀ n, IsMarkovKernel (K n)),
      (¬ IsKernelInvariant K ({0} : Set (Fin 3))) ∧
      (∀ (t₀ : ℕ) (x : Fin 3), x ∈ ({0} : Set (Fin 3)) →
        x ∈ ({1} : Set (Fin 3)) ∨
          ∃ k ≤ 1, ∃ γ : Fin (k + 1) → Fin 3,
            γ 0 = x ∧ γ ⟨k, Nat.lt_succ_self k⟩ ∈ ({1} : Set (Fin 3)) ∧
            ∀ j : Fin k, (1 / 2 : ℝ≥0∞) ≤ K (t₀ + j.1) (γ ⟨j.1, Nat.lt_succ_of_lt j.2⟩)
              {γ ⟨j.1 + 1, Nat.add_lt_add_right j.2 1⟩}) ∧
      ¬ ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ Fin 3) (Measure.dirac (0 : Fin 3))
          (markovStepKernel K)),
        ∃ T : ℕ, ω T ∈ ({1} : Set (Fin 3)) := by
  have h01 : trapChain 0 {1} = (1 / 2 : ℝ≥0∞) := by
    rw [trapChain_zero, bernoulliMeasure_apply _ (measurableSet_singleton 1)]
    simp only [Set.mem_singleton_iff, Fin.isValue, ↓reduceIte, Fin.reduceEq]
    rw [← ENNReal.coe_one, ← ENNReal.coe_ofNat, ← ENNReal.coe_div (by norm_num),
      ENNReal.coe_inj, ← NNReal.coe_inj]
    simp
  have h02 : trapChain 0 {2} = (1 / 2 : ℝ≥0∞) := by
    rw [trapChain_zero, bernoulliMeasure_apply _ (measurableSet_singleton 2)]
    simp only [Set.mem_singleton_iff, Fin.isValue, ↓reduceIte, Fin.reduceEq]
    rw [← ENNReal.coe_one, ← ENNReal.coe_ofNat, ← ENNReal.coe_div (by norm_num),
      ENNReal.coe_inj, ← NNReal.coe_inj]
    simp only [NNReal.coe_div, NNReal.coe_one, NNReal.coe_ofNat]
    norm_num
  refine ⟨fun _ ↦ trapChain, fun _ ↦ inferInstance, ?_, ?_, ?_⟩
  · intro hinv
    have hcomp := isKernelInvariant_iff.1 hinv 0 0 rfl
    have hsub : ({1} : Set (Fin 3)) ⊆ ({0} : Set (Fin 3))ᶜ := fun x hx h0 ↦ by simp_all
    have hpos : (0 : ℝ≥0∞) < trapChain 0 ({0} : Set (Fin 3))ᶜ := by
      calc (0 : ℝ≥0∞) < 1 / 2 := by norm_num
        _ = trapChain 0 {1} := h01.symm
        _ ≤ trapChain 0 ({0} : Set (Fin 3))ᶜ := measure_mono hsub
    exact hpos.ne' hcomp
  · intro _ x hx
    rw [Set.mem_singleton_iff.1 hx]
    refine Or.inr ⟨1, le_rfl, ![0, 1], rfl, rfl, fun j ↦ ?_⟩
    fin_cases j
    exact h01.ge
  · rw [← markovChainLaw_eq_trajMeasure]
    let P := markovChainLaw (Measure.dirac (0 : Fin 3)) trapChain
    have hstay : ∀ n : ℕ, ∀ᵐ ω ∂P, ω (n + 1) = 2 → ω (n + 2) = 2 := by
      intro n
      have hpair : Measurable (fun ω : ℕ → Fin 3 ↦ (ω (n + 1), ω (n + 2))) := by fun_prop
      rw [← ae_map_iff hpair.aemeasurable
        (p := fun q : Fin 3 × Fin 3 ↦ q.1 = 2 → q.2 = 2) (Set.toFinite _).measurableSet,
        markovChainLaw_map_pair_succ]
      refine (Measure.ae_compProd_iff (Set.toFinite _).measurableSet).2
        (ae_of_all _ fun q : Fin 3 ↦ ?_)
      fin_cases q
      · exact ae_of_all _ fun _ h ↦ False.elim (by cases h)
      · exact ae_of_all _ fun _ h ↦ False.elim (by cases h)
      · change ∀ᵐ (b : Fin 3) ∂trapChain 2, (2 : Fin 3) = 2 → b = 2
        rw [trapChain_two, ae_iff, Measure.dirac_apply' _ (Set.toFinite _).measurableSet]
        simp
    have htrap : ∀ᵐ ω ∂P, ω 1 = 2 → ∀ T : ℕ, ω T ≠ 1 := by
      filter_upwards [markovChainLaw_dirac_ae_apply_zero trapChain (0 : Fin 3),
        ae_all_iff.2 hstay] with ω h0 hω h1 T
      have h2 : ∀ k : ℕ, ω (k + 1) = 2 := by
        intro k
        induction k with
        | zero => exact h1
        | succ k ih => exact hω k ih
      cases T with
      | zero =>
        rw [h0]
        decide
      | succ k =>
        rw [h2 k]
        decide
    have hcyl : P {ω : ℕ → Fin 3 | ω 1 = 2} = (1 / 2 : ℝ≥0∞) := by
      have hsub_eq : {ω : ℕ → Fin 3 | ω 1 = 2} =ᵐ[P]
          {ω : ℕ → Fin 3 | ω 0 = 0 ∧ ω 1 = 2} := by
        filter_upwards [markovChainLaw_dirac_ae_apply_zero trapChain (0 : Fin 3)] with ω h0
        apply propext
        change (ω 1 = 2) ↔ (ω 0 = 0 ∧ ω 1 = 2)
        simp [h0]
      rw [measure_congr hsub_eq]
      let w : Fin 2 → Fin 3 := ![0, 2]
      have hpre : (fun (ω : ℕ → Fin 3) (i : Fin 2) ↦ ω i.1) ⁻¹' {w} =
          {ω : ℕ → Fin 3 | ω 0 = 0 ∧ ω 1 = 2} := by
        ext ω
        simp only [Set.mem_preimage, Set.mem_singleton_iff, funext_iff, Fin.forall_fin_two, w]
        rfl
      rw [← hpre, ← Measure.map_apply (by fun_prop) (measurableSet_singleton w),
        markovChainLaw_map_prefix_apply_singleton, Fin.prod_univ_one]
      change (Measure.dirac (0 : Fin 3)) {0} * trapChain 0 {2} = 1 / 2
      rw [Measure.dirac_apply' _ (measurableSet_singleton 0), h02]
      simp
    intro hhit
    have hnull : P {ω : ℕ → Fin 3 |
        ¬ ((ω 1 = 2 → ∀ T : ℕ, ω T ≠ 1) ∧ (∃ T : ℕ, ω T ∈ ({1} : Set (Fin 3))))} = 0 := by
      rw [← ae_iff]
      filter_upwards [htrap, hhit] with ω h1 h2
      exact ⟨h1, h2⟩
    have hle : P {ω : ℕ → Fin 3 | ω 1 = 2} ≤ 0 := by
      refine le_of_eq (measure_mono_null (fun ω hω1 ↦ ?_) hnull)
      rintro ⟨h1, ⟨T, hT⟩⟩
      exact h1 hω1 T hT
    rw [hcyl] at hle
    exact absurd hle (by norm_num)

/-- Sharpness counterexample for `μ₀ A₂ᶜ = 0`: for `absorbingChain 1`, `A₂ = {true}` is invariant
and every state in `A₂` belongs to `A₁ = {true}`, yet starting at `μ₀ = Measure.dirac false`
(where `μ₀ A₂ᶜ = 1 ≠ 0`) fails to hit `{true}`. -/
theorem not_ae_exists_mem_of_compl_ne_zero :
    IsKernelInvariant (fun _ ↦ absorbingChain 1) ({true} : Set Bool) ∧
    (Measure.dirac false) ({true} : Set Bool)ᶜ ≠ 0 ∧
    ¬ ∀ᵐ ω ∂(trajMeasure (X := fun _ ↦ Bool) (Measure.dirac false)
        (markovStepKernel (fun _ ↦ absorbingChain 1))),
      ∃ T : ℕ, ω T ∈ ({true} : Set Bool) := by
  refine ⟨isKernelInvariant_iff.2 fun _ x hx ↦ ?_, by simp, ?_⟩
  · rw [Set.mem_singleton_iff.1 hx]
    simp
  · simpa using not_ae_exists_mem_true_absorbingChain_one

end WitnessesAndSharpness

end PaperLib.ProbabilityTheory.Kernel
