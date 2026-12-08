/-
Copyright (c) 2026 The PaperLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
/- Lean 4.33 compatibility adaptation by Samplinglib of Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Reduce the same known conditional branches with the pinned API. -/
module

public import PaperLib.Probability.MarkovChain.ConductanceDigraph

import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Ring

/-!
# Schur-Complement Single-Vertex Trace Reduction on Conductance Digraphs

Single-vertex Schur-complement trace reduction eliminating a vertex $x_0 \in V$ of a finite
non-reversible conductance digraph $G = (\Omega \cup \partial\Omega, c)$, corresponding
probabilistically to watching the embedded Markov chain on $V \setminus \{x_0\}$. When
$c_{\mathrm{out}}(x_0) > 0$, we establish exact outgoing-rate accounting (tracking eliminated
two-cycles $u \to x_0 \to u$), equivalence of positive-rate reachability, preservation of symmetric
support, and invariance of two-set exit probabilities; when $x_0 \in \Omega$ is an interior vertex,
we prove preservation of irreducibility, invariance of effective boundary capacities, and strict
outgoing-rate drop on a three-vertex network with a two-cycle.

## Main declarations

* `ProbabilityTheory.ConductanceDigraph.traceVertex`,
  `ProbabilityTheory.ConductanceDigraph.traceVertex_interior`,
  `ProbabilityTheory.ConductanceDigraph.traceVertex_boundary`,
  `ProbabilityTheory.ConductanceDigraph.traceVertex_rate_of_ne`: single-vertex Schur-complement
  trace digraph on `{v : V // v ≠ x₀}` and its structural accessors.
* `ProbabilityTheory.ConductanceDigraph.outRate_traceVertex_add_eq`,
  `ProbabilityTheory.ConductanceDigraph.outRate_traceVertex_eq_of_eq_zero`: exact outgoing-rate
  accounting under single-vertex elimination.
* `ProbabilityTheory.ConductanceDigraph.hasPosPath_traceVertex_iff`,
  `ProbabilityTheory.ConductanceDigraph.hasSymmetricSupport_traceVertex`,
  `ProbabilityTheory.ConductanceDigraph.isIrreducible_traceVertex`: invariance of positive-rate
  reachability and preservation of symmetric support and irreducibility.
* `ProbabilityTheory.ConductanceDigraph.exitProb_traceVertex_eq`,
  `ProbabilityTheory.ConductanceDigraph.effectiveCapacity_traceVertex_eq`: invariance of two-set
  exit probabilities and effective boundary capacities under trace reduction.
* `ProbabilityTheory.exists_three_vertex_traceVertex_strict_outRate`: three-vertex non-reversible
  witness where `outRate` strictly drops while `IsIrreducible` and `effectiveCapacity` persist.
-/

public section

open scoped ENNReal NNReal

namespace ProbabilityTheory

namespace ConductanceDigraph

section TraceReduction

variable {V : Type*} [Fintype V] [DecidableEq V]

/-- Single-vertex Schur-complement trace reduction of `G` eliminating vertex `x₀`: interior becomes
`G.interior.subtype (· ≠ x₀)`, boundary becomes `G.boundary.subtype (· ≠ x₀)`, diagonal rates
vanish, and off-diagonal rates are `G.rate u.1 v.1 + G.rate u.1 x₀ * G.rate x₀ v.1 / G.outRate x₀`.
When `x₀ ∈ G.interior`, `x₀` is removed from the interior while the boundary is preserved. -/
noncomputable def traceVertex (G : ConductanceDigraph V) (x₀ : V) :
    ConductanceDigraph {v : V // v ≠ x₀} where
  interior := G.interior.subtype (· ≠ x₀)
  boundary := G.boundary.subtype (· ≠ x₀)
  disjoint := Finset.disjoint_left.mpr fun _ hu_int hu_bd ↦
    Finset.disjoint_left.mp G.disjoint (Finset.mem_subtype.mp hu_int) (Finset.mem_subtype.mp hu_bd)
  cover := Finset.ext fun u ↦ by
    simp only [Finset.mem_union, Finset.mem_subtype, Finset.mem_univ, iff_true]
    exact G.mem_interior_or_boundary u.1
  rate u v :=
    if u = v then 0 else G.rate u.1 v.1 + G.rate u.1 x₀ * G.rate x₀ v.1 / G.outRate x₀
  rate_diag u := if_pos rfl

/-- Interior finset of `G.traceVertex x₀`. -/
theorem traceVertex_interior (G : ConductanceDigraph V) (x₀ : V) :
    (G.traceVertex x₀).interior = G.interior.subtype (· ≠ x₀) := by rfl

/-- Boundary finset of `G.traceVertex x₀`. -/
theorem traceVertex_boundary (G : ConductanceDigraph V) (x₀ : V) :
    (G.traceVertex x₀).boundary = G.boundary.subtype (· ≠ x₀) := by rfl

@[simp, grind =] theorem mem_traceVertex_interior (G : ConductanceDigraph V) (x₀ : V)
    (u : {v : V // v ≠ x₀}) :
    u ∈ (G.traceVertex x₀).interior ↔ u.1 ∈ G.interior := by simp [traceVertex]

/-- Membership in the boundary of `G.traceVertex x₀`. -/
@[grind =] theorem mem_traceVertex_boundary (G : ConductanceDigraph V) (x₀ : V)
    (u : {v : V // v ≠ x₀}) :
    u ∈ (G.traceVertex x₀).boundary ↔ u.1 ∈ G.boundary := by simp [traceVertex]

/-- Jump rate formula of `G.traceVertex x₀`. -/
theorem traceVertex_rate (G : ConductanceDigraph V) (x₀ : V) (u v : {w : V // w ≠ x₀}) :
    (G.traceVertex x₀).rate u v =
      if u = v then 0 else G.rate u.1 v.1 + G.rate u.1 x₀ * G.rate x₀ v.1 / G.outRate x₀ := by rfl

@[simp, grind =] theorem traceVertex_rate_of_ne (G : ConductanceDigraph V) (x₀ : V)
    {u v : {w : V // w ≠ x₀}} (huv : u ≠ v) :
    (G.traceVertex x₀).rate u v =
      G.rate u.1 v.1 + G.rate u.1 x₀ * G.rate x₀ v.1 / G.outRate x₀ := by exact if_neg huv

private lemma sum_subtype_ne {M : Type*} [AddCommMonoid M] (x₀ : V) (f : V → M) :
    (∑ v : {w : V // w ≠ x₀}, f v.1) = ∑ w ∈ Finset.univ.erase x₀, f w :=
  (Finset.sum_subtype (Finset.univ.erase x₀) (fun _ ↦ by simp) f).symm

/-- Exact outgoing rate relation under single-vertex trace reduction:
`(G.traceVertex x₀).outRate u + G.rate u.1 x₀ * G.rate x₀ u.1 / G.outRate x₀ = G.outRate u.1`. -/
theorem outRate_traceVertex_add_eq (G : ConductanceDigraph V) (x₀ : V)
    (hx₀_pos : 0 < G.outRate x₀) (u : {v : V // v ≠ x₀}) :
    (G.traceVertex x₀).outRate u + G.rate u.1 x₀ * G.rate x₀ u.1 / G.outRate x₀ =
      G.outRate u.1 := by
  let G' := G.traceVertex x₀
  let f : V → ℝ≥0 := fun w ↦ G.rate u.1 w + G.rate u.1 x₀ * G.rate x₀ w / G.outRate x₀
  have hsum_full : ∑ w : V, f w = G.outRate u.1 + G.rate u.1 x₀ := by
    simp only [f, Finset.sum_add_distrib, ← outRate_def]; congr 1
    simp_rw [show ∀ w : V, G.rate u.1 x₀ * G.rate x₀ w / G.outRate x₀ =
        (G.rate u.1 x₀ / G.outRate x₀) * G.rate x₀ w from fun _ ↦ by ring,
      ← Finset.mul_sum, ← outRate_def]
    exact div_mul_cancel₀ _ hx₀_pos.ne'
  have hsub_u : (∑ v : {w : V // w ≠ x₀}, f v.1) =
      G.rate u.1 x₀ * G.rate x₀ u.1 / G.outRate x₀ + G'.outRate u := by
    rw [← Finset.add_sum_erase Finset.univ (fun v ↦ f v.1) (Finset.mem_univ u)]
    have hfu : f u.1 = G.rate u.1 x₀ * G.rate x₀ u.1 / G.outRate x₀ := by simp [f]
    rw [hfu, G'.outRate_def u,
      ← Finset.add_sum_erase Finset.univ (fun v ↦ G'.rate u v) (Finset.mem_univ u),
      G'.rate_self u, zero_add]
    exact congrArg _ (Finset.sum_congr rfl fun v hv ↦
      (traceVertex_rate_of_ne G x₀ (Finset.ne_of_mem_erase hv).symm).symm)
  have hsplit : ∑ w : V, f w =
      G.rate u.1 x₀ + (G.rate u.1 x₀ * G.rate x₀ u.1 / G.outRate x₀ + G'.outRate u) := by
    rw [← Finset.add_sum_erase Finset.univ f (Finset.mem_univ x₀), ← sum_subtype_ne x₀ f, hsub_u]
    simp [f]
  exact add_right_cancel (by rw [← hsum_full, hsplit]; ring)

/-- Outgoing rate under `traceVertex` equals `G.outRate u.1` whenever there is no 2-cycle
`u.1 → x₀ → u.1`. -/
theorem outRate_traceVertex_eq_of_eq_zero (G : ConductanceDigraph V) (x₀ : V)
    (hx₀_pos : 0 < G.outRate x₀) (u : {v : V // v ≠ x₀})
    (h0 : G.rate u.1 x₀ = 0 ∨ G.rate x₀ u.1 = 0) :
    (G.traceVertex x₀).outRate u = G.outRate u.1 := by
  have h := G.outRate_traceVertex_add_eq x₀ hx₀_pos u
  rcases h0 with h1 | h2 <;> [simpa [h1] using h; simpa [h2] using h]

private lemma hasPosPath_traceVertex_aux (G : ConductanceDigraph V) (x₀ : V)
    (hx₀_pos : 0 < G.outRate x₀) {y : V} (hy : y ≠ x₀) :
    ∀ {x : V}, G.HasPosPath x y →
      (∀ hx : x ≠ x₀, (G.traceVertex x₀).HasPosPath ⟨x, hx⟩ ⟨y, hy⟩) ∧
        (x = x₀ → ∀ (a : V) (ha : a ≠ x₀), 0 < G.rate a x₀ →
          (G.traceVertex x₀).HasPosPath ⟨a, ha⟩ ⟨y, hy⟩) := by
  intro x hxy; rw [hasPosPath_def] at hxy
  induction hxy using Relation.ReflTransGen.head_induction_on with
  | refl => exact ⟨fun _ ↦ HasPosPath.refl _ _, fun h ↦ absurd h hy⟩
  | @head u v huv _ ih =>
    refine ⟨fun hu ↦ ?_, fun hux₀ a ha hax ↦ ?_⟩
    · by_cases hv : v = x₀
      · rw [hv] at huv; exact ih.2 hv u hu huv
      · have hne : (⟨u, hu⟩ : {w : V // w ≠ x₀}) ≠ ⟨v, hv⟩ := fun h ↦ by
          cases h; exact absurd huv (by simp)
        have hrate : 0 < (G.traceVertex x₀).rate ⟨u, hu⟩ ⟨v, hv⟩ := by
          rw [traceVertex_rate_of_ne G x₀ hne]; exact lt_of_lt_of_le huv le_self_add
        exact (HasPosPath.single hrate).trans (ih.1 hv)
    · rw [hux₀] at huv
      have hv : v ≠ x₀ := fun h ↦ by rw [h] at huv; exact absurd huv (by simp)
      by_cases hav : a = v
      · rcases hav with rfl; exact ih.1 hv
      · have hne : (⟨a, ha⟩ : {w : V // w ≠ x₀}) ≠ ⟨v, hv⟩ := fun h ↦ hav (congrArg Subtype.val h)
        have hrate : 0 < (G.traceVertex x₀).rate ⟨a, ha⟩ ⟨v, hv⟩ := by
          rw [traceVertex_rate_of_ne G x₀ hne]
          exact lt_of_lt_of_le (div_pos (mul_pos hax huv) hx₀_pos) le_add_self
        exact (HasPosPath.single hrate).trans (ih.1 hv)

/-- Positive-rate reachability on `G.traceVertex x₀` coincides with positive-rate reachability on
`G` when `0 < G.outRate x₀`. -/
theorem hasPosPath_traceVertex_iff (G : ConductanceDigraph V) (x₀ : V)
    (hx₀_pos : 0 < G.outRate x₀) (u v : {w : V // w ≠ x₀}) :
    (G.traceVertex x₀).HasPosPath u v ↔ G.HasPosPath u.1 v.1 := by
  refine ⟨fun huv ↦ ?_, fun huv ↦ (G.hasPosPath_traceVertex_aux x₀ hx₀_pos v.2 huv).1 u.2⟩
  rw [hasPosPath_def] at huv
  induction huv using Relation.ReflTransGen.head_induction_on with
  | refl => exact HasPosPath.refl G _
  | @head a b hab _ ih =>
    have hne : a ≠ b := fun h ↦ by rcases h with rfl; simp at hab
    rw [traceVertex_rate_of_ne G x₀ hne] at hab
    by_cases h1 : 0 < G.rate a.1 b.1
    · exact (HasPosPath.single h1).trans ih
    · have h1' : G.rate a.1 b.1 = 0 := le_antisymm (not_lt.mp h1) bot_le
      have h2 : 0 < G.rate a.1 x₀ * G.rate x₀ b.1 / G.outRate x₀ := by simpa [h1'] using hab
      have hprod : G.rate a.1 x₀ * G.rate x₀ b.1 ≠ 0 := fun h ↦ by simp [h] at h2
      exact ((HasPosPath.single (pos_iff_ne_zero.mpr (left_ne_zero_of_mul hprod))).trans
        (HasPosPath.single (pos_iff_ne_zero.mpr (right_ne_zero_of_mul hprod)))).trans ih

/-- Single-vertex Schur-complement trace reduction preserves symmetric support when
`0 < G.outRate x₀`. -/
theorem hasSymmetricSupport_traceVertex {G : ConductanceDigraph V} (x₀ : V)
    (hx₀_pos : 0 < G.outRate x₀) (hsym : G.HasSymmetricSupport) :
    (G.traceVertex x₀).HasSymmetricSupport := by
  rw [hasSymmetricSupport_iff] at hsym ⊢
  have hstep : ∀ {u v : {w : V // w ≠ x₀}}, u ≠ v →
      0 < (G.traceVertex x₀).rate u v → 0 < (G.traceVertex x₀).rate v u := by
    intro u v huv hpos
    rw [traceVertex_rate_of_ne G x₀ huv] at hpos
    rw [traceVertex_rate_of_ne G x₀ huv.symm]
    by_cases h1 : 0 < G.rate u.1 v.1
    · exact lt_of_lt_of_le ((hsym u.1 v.1).mp h1) le_self_add
    · have h1' : G.rate u.1 v.1 = 0 := le_antisymm (not_lt.mp h1) bot_le
      have h2 : 0 < G.rate u.1 x₀ * G.rate x₀ v.1 / G.outRate x₀ := by simpa [h1'] using hpos
      have hprod : G.rate u.1 x₀ * G.rate x₀ v.1 ≠ 0 := fun h ↦ by simp [h] at h2
      have ha : 0 < G.rate x₀ u.1 :=
        (hsym u.1 x₀).mp (pos_iff_ne_zero.mpr (left_ne_zero_of_mul hprod))
      have hb : 0 < G.rate v.1 x₀ :=
        (hsym x₀ v.1).mp (pos_iff_ne_zero.mpr (right_ne_zero_of_mul hprod))
      exact lt_of_lt_of_le (div_pos (mul_pos hb ha) hx₀_pos) le_add_self
  intro u v
  by_cases huv : u = v
  · subst huv; simp
  · exact ⟨hstep huv, hstep (Ne.symm huv)⟩

/-- Eliminating an interior vertex `x₀ ∈ G.interior` preserves irreducibility. -/
theorem isIrreducible_traceVertex (G : ConductanceDigraph V) (x₀ : V) (hx₀ : x₀ ∈ G.interior)
    (hG : G.IsIrreducible) : (G.traceVertex x₀).IsIrreducible := by
  rw [isIrreducible_def] at hG ⊢
  have hx₀_pos : 0 < G.outRate x₀ := hG.2.1 x₀ hx₀
  let G' := G.traceVertex x₀
  obtain ⟨z₀, hz₀⟩ := hG.1
  have hz₀_ne : z₀ ≠ x₀ := fun h ↦ Finset.disjoint_right.mp G.disjoint hz₀ (h ▸ hx₀)
  have hp := hasPosPath_traceVertex_iff G x₀ hx₀_pos
  have hpath_int_bd : ∀ u ∈ G'.interior, ∀ v ∈ G'.boundary, G'.HasPosPath u v := fun u hu v hv ↦
    (hp u v).mpr (hG.2.2.2.1 u.1 ((mem_traceVertex_interior G x₀ u).mp hu)
      v.1 ((mem_traceVertex_boundary G x₀ v).mp hv))
  refine ⟨⟨⟨z₀, hz₀_ne⟩, (mem_traceVertex_boundary G x₀ _).mpr hz₀⟩,
    fun u hu ↦ (hpath_int_bd u hu ⟨z₀, hz₀_ne⟩
      ((mem_traceVertex_boundary G x₀ _).mpr hz₀)).outRate_pos_of_ne
      (fun h ↦ Finset.disjoint_left.mp G'.disjoint hu
        (h ▸ (mem_traceVertex_boundary G x₀ _).mpr hz₀)),
    fun u hu v hv ↦ (hp u v).mpr (hG.2.2.1 u.1 ((mem_traceVertex_boundary G x₀ u).mp hu)
      v.1 ((mem_traceVertex_interior G x₀ v).mp hv)),
    hpath_int_bd,
    fun u hu v hv ↦ (hp u v).mpr (hG.2.2.2.2 u.1 ((mem_traceVertex_boundary G x₀ u).mp hu)
      v.1 ((mem_traceVertex_boundary G x₀ v).mp hv))⟩

section TraceProb

variable [MeasurableSpace V] [DiscreteMeasurableSpace V]

/-- Single-vertex Schur-complement trace reduction preserves two-set exit probabilities. -/
theorem exitProb_traceVertex_eq (G : ConductanceDigraph V) (x₀ : V)
    (hx₀_pos : 0 < G.outRate x₀) {A B : Set {v : V // v ≠ x₀}}
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)]
    [DecidablePred (· ∈ Subtype.val '' A)] [DecidablePred (· ∈ Subtype.val '' B)]
    (hAB : Disjoint A B)
    (hreach : ∀ y ∉ (Subtype.val '' A) ∪ (Subtype.val '' B),
      0 < G.outRate y ∧ ∃ z ∈ (Subtype.val '' A) ∪ (Subtype.val '' B), G.HasPosPath y z)
    (u : {v : V // v ≠ x₀}) :
    (G.traceVertex x₀).exitProb A B u =
      G.exitProb (Subtype.val '' A) (Subtype.val '' B) u.1 := by
  let G' := G.traceVertex x₀
  let A' : Set V := Subtype.val '' A; let B' : Set V := Subtype.val '' B
  have hA'B' : Disjoint A' B' := Set.disjoint_image_of_injective Subtype.val_injective hAB
  have hx₀_not : x₀ ∉ A' ∪ B' := by rintro (⟨v, _, hv⟩ | ⟨v, _, hv⟩) <;> exact v.2 hv
  have hnot_mem : ∀ {v : {w : V // w ≠ x₀}}, v ∉ A ∪ B → v.1 ∉ A' ∪ B' := by
    rintro v hv (⟨w, hw, hvw⟩ | ⟨w, hw, hvw⟩)
    · exact hv (Or.inl (Subtype.val_injective hvw ▸ hw))
    · exact hv (Or.inr (Subtype.val_injective hvw ▸ hw))
  have hreach' : ∀ v ∉ A ∪ B, 0 < G'.outRate v ∧ ∃ z ∈ A ∪ B, G'.HasPosPath v z := by
    intro v hv; obtain ⟨z₁, hz₁, hvz₁⟩ := (hreach v.1 (hnot_mem hv)).2
    rcases hz₁ with ⟨z, hz, rfl⟩ | ⟨z, hz, rfl⟩
    · have hp := (G.hasPosPath_traceVertex_iff x₀ hx₀_pos v z).mpr hvz₁
      exact ⟨hp.outRate_pos_of_ne (fun h ↦ hv (Or.inl (h ▸ hz))), z, Or.inl hz, hp⟩
    · have hp := (G.hasPosPath_traceVertex_iff x₀ hx₀_pos v z).mpr hvz₁
      exact ⟨hp.outRate_pos_of_ne (fun h ↦ hv (Or.inr (h ▸ hz))), z, Or.inr hz, hp⟩
  let uFun : {v : V // v ≠ x₀} → ℝ≥0 := fun v ↦ (G.exitProb A' B' v.1).toNNReal
  have hu_coe : ∀ v, (uFun v : ℝ≥0∞) = G.exitProb A' B' v.1 := fun v ↦
    ENNReal.coe_toNNReal (ne_top_of_le_ne_top ENNReal.one_ne_top (G.exitProb_le_one A' B' v.1))
  have hu_real : ∀ v, (uFun v : ℝ) = (G.exitProb A' B' v.1).toReal :=
    fun v ↦ by rw [← hu_coe v, ENNReal.coe_toReal]
  have huharm : ∀ v ∉ A ∪ B,
      (G'.outRate v : ℝ) * uFun v = ∑ w : {z : V // z ≠ x₀}, (G'.rate v w : ℝ) * uFun w := by
    intro v hv; let h : V → ℝ := fun z ↦ (G.exitProb A' B' z).toReal
    have hx₀_harm : (G.outRate x₀ : ℝ) * h x₀ =
        ∑ w : {z : V // z ≠ x₀}, (G.rate x₀ w.1 : ℝ) * h w.1 := by
      rw [G.exitProb_real_harmonic (fun h1 ↦ hx₀_not (Or.inl h1))
        (fun h2 ↦ hx₀_not (Or.inr h2)) hx₀_pos, ← Finset.add_sum_erase Finset.univ
        (fun z ↦ (G.rate x₀ z : ℝ) * h z) (Finset.mem_univ x₀),
        G.rate_self x₀, NNReal.coe_zero, zero_mul, zero_add,
        ← sum_subtype_ne x₀ (fun z ↦ (G.rate x₀ z : ℝ) * h z)]
    have hx₀_val : h x₀ =
        (∑ w : {z : V // z ≠ x₀}, (G.rate x₀ w.1 : ℝ) * h w.1) / (G.outRate x₀ : ℝ) := by
      rw [← hx₀_harm, mul_comm, mul_div_cancel_right₀ _ (NNReal.coe_pos.mpr hx₀_pos).ne']
    have hv_harm : (G.outRate v.1 : ℝ) * h v.1 =
        (G.rate v.1 x₀ : ℝ) * h x₀ +
          ∑ w : {z : V // z ≠ x₀}, (G.rate v.1 w.1 : ℝ) * h w.1 := by
      have hv' := hnot_mem hv
      rw [G.exitProb_real_harmonic (fun h1 ↦ hv' (Or.inl h1))
        (fun h2 ↦ hv' (Or.inr h2)) (hreach v.1 hv').1, ← Finset.add_sum_erase Finset.univ
        (fun z ↦ (G.rate v.1 z : ℝ) * h z) (Finset.mem_univ x₀),
        ← sum_subtype_ne x₀ (fun z ↦ (G.rate v.1 z : ℝ) * h z)]
    have hcomb : (G.outRate v.1 : ℝ) * h v.1 =
        ((G.rate v.1 x₀ : ℝ) * (G.rate x₀ v.1 : ℝ) / (G.outRate x₀ : ℝ)) * h v.1 +
          ∑ w : {z : V // z ≠ x₀}, (G'.rate v w : ℝ) * h w.1 := by
      rw [hv_harm, hx₀_val, mul_div_assoc', Finset.mul_sum, Finset.sum_div]
      simp_rw [← Finset.sum_add_distrib]
      have hsplit_v : (∑ w : {z : V // z ≠ x₀},
          ((G.rate v.1 x₀ : ℝ) * ((G.rate x₀ w.1 : ℝ) * h w.1) / (G.outRate x₀ : ℝ) +
            (G.rate v.1 w.1 : ℝ) * h w.1)) =
          ((G.rate v.1 x₀ : ℝ) * (G.rate x₀ v.1 : ℝ) / (G.outRate x₀ : ℝ)) * h v.1 +
            ∑ w ∈ Finset.univ.erase v, (G'.rate v w : ℝ) * h w.1 := by
        rw [← Finset.add_sum_erase Finset.univ _ (Finset.mem_univ v)]
        refine congrArg₂ (· + ·) (by simp; ring) (Finset.sum_congr rfl fun w hw ↦ by
          rw [traceVertex_rate_of_ne G x₀ (Finset.ne_of_mem_erase hw).symm]; push_cast; ring)
      rw [hsplit_v]; congr 1
      rw [← Finset.add_sum_erase Finset.univ (fun w ↦ (G'.rate v w : ℝ) * h w.1)
        (Finset.mem_univ v), G'.rate_self v, NNReal.coe_zero, zero_mul, zero_add]
    have hout_real : (G'.outRate v : ℝ) +
        (G.rate v.1 x₀ : ℝ) * (G.rate x₀ v.1 : ℝ) / (G.outRate x₀ : ℝ) = (G.outRate v.1 : ℝ) := by
      have h0 := congrArg (fun r : ℝ≥0 ↦ (r : ℝ)) (G.outRate_traceVertex_add_eq x₀ hx₀_pos v)
      push_cast at h0; exact h0
    have hsub_mul : (G.outRate v.1 : ℝ) * h v.1 = (G'.outRate v : ℝ) * h v.1 +
        ((G.rate v.1 x₀ : ℝ) * (G.rate x₀ v.1 : ℝ) / (G.outRate x₀ : ℝ)) * h v.1 := by
      rw [← hout_real, add_mul]
    simp_rw [hu_real]; change (G'.outRate v : ℝ) * h v.1 = ∑ w, (G'.rate v w : ℝ) * h w.1; linarith
  rw [← hu_coe u]
  refine (G'.eq_exitProb_of_harmonic hAB hreach' (fun v hv ↦ ?_) (fun v hv ↦ ?_) huharm u).symm
  · rw [← ENNReal.coe_inj, hu_coe v, ENNReal.coe_one]
    exact G.exitProb_eq_one_of_mem (Set.mem_image_of_mem Subtype.val hv)
  · rw [← ENNReal.coe_inj, hu_coe v, ENNReal.coe_zero]
    exact G.exitProb_eq_zero_of_mem hA'B' (Set.mem_image_of_mem Subtype.val hv)

/-- Eliminating an interior vertex `x₀ ∈ G.interior` preserves effective boundary capacities between
distinct boundary terminals `L, R ∈ G.boundary` for irreducible conductance digraphs. -/
theorem effectiveCapacity_traceVertex_eq (G : ConductanceDigraph V) (lam : V → ℝ≥0)
    (x₀ : V) (hx₀ : x₀ ∈ G.interior) {L R : V}
    (hL_bd : L ∈ G.boundary) (hR_bd : R ∈ G.boundary) (hLR : L ≠ R) (hG : G.IsIrreducible) :
    (G.traceVertex x₀).effectiveCapacity (fun u ↦ lam u.1)
        {⟨L, fun h ↦ Finset.disjoint_right.mp G.disjoint hL_bd (h ▸ hx₀)⟩}
        {⟨R, fun h ↦ Finset.disjoint_right.mp G.disjoint hR_bd (h ▸ hx₀)⟩}
        ⟨L, fun h ↦ Finset.disjoint_right.mp G.disjoint hL_bd (h ▸ hx₀)⟩ =
      G.effectiveCapacity lam {L} {R} L := by
  classical
  have hx₀_pos : 0 < G.outRate x₀ := (G.isIrreducible_def.mp hG).2.1 x₀ hx₀
  have hL : L ≠ x₀ := fun h ↦ Finset.disjoint_right.mp G.disjoint hL_bd (h ▸ hx₀)
  have hR : R ≠ x₀ := fun h ↦ Finset.disjoint_right.mp G.disjoint hR_bd (h ▸ hx₀)
  let G' := G.traceVertex x₀; let uL : {v : V // v ≠ x₀} := ⟨L, hL⟩
  let uR : {v : V // v ≠ x₀} := ⟨R, hR⟩
  have himgR : Subtype.val '' ({uR} : Set {v : V // v ≠ x₀}) = {R} := by ext y; simp [uR]
  have himgL : Subtype.val '' ({uL} : Set {v : V // v ≠ x₀}) = {L} := by ext y; simp [uL]
  have hdisj : Disjoint ({uR} : Set {v : V // v ≠ x₀}) {uL} :=
    Set.disjoint_singleton.mpr fun h ↦ hLR (congrArg Subtype.val h).symm
  have hreach : ∀ y ∉ (Subtype.val '' ({uR} : Set {v : V // v ≠ x₀})) ∪
      (Subtype.val '' ({uL} : Set {v : V // v ≠ x₀})),
      0 < G.outRate y ∧ ∃ z ∈ (Subtype.val '' ({uR} : Set {v : V // v ≠ x₀})) ∪
        (Subtype.val '' ({uL} : Set {v : V // v ≠ x₀})), G.HasPosPath y z := by
    intro y hy; rw [himgR, himgL] at hy ⊢
    exact ⟨hG.outRate_pos_of_notMem (Set.mem_singleton R) hR_bd hy,
      R, Or.inl rfl, hG.hasPosPath_of_mem_boundary y hR_bd⟩
  have hexit : ∀ v : {w : V // w ≠ x₀}, G'.exitProb {uR} {uL} v = G.exitProb {R} {L} v.1 :=
    fun v ↦ (G.exitProb_traceVertex_eq x₀ hx₀_pos hdisj hreach v).trans
      (G.exitProb_congr himgR himgL v.1)
  have hL_zero : G.exitProb {R} {L} L = 0 :=
    G.exitProb_eq_zero_of_mem (Set.disjoint_singleton.mpr hLR.symm) rfl
  have hx₀_sum : G.exitProb {R} {L} x₀ = ∑ v : {w : V // w ≠ x₀},
      ((G.rate x₀ v.1 / G.outRate x₀ : ℝ≥0) : ℝ≥0∞) * G.exitProb {R} {L} v.1 := by
    rw [G.exitProb_eq_sum_of_notMem (fun h ↦ hR (Set.mem_singleton_iff.mp h).symm)
        (fun h ↦ hL (Set.mem_singleton_iff.mp h).symm) hx₀_pos, ← Finset.add_sum_erase Finset.univ
        (fun y ↦ ((G.rate x₀ y / G.outRate x₀ : ℝ≥0) : ℝ≥0∞) * G.exitProb {R} {L} y)
        (Finset.mem_univ x₀)]
    simp only [G.rate_self x₀, zero_div, ENNReal.coe_zero, zero_mul, zero_add]
    rw [← sum_subtype_ne x₀]
  rw [G'.effectiveCapacity_eq_sum, G.effectiveCapacity_eq_sum]; congr 1
  have hterm : ∀ v : {w : V // w ≠ x₀},
      (G'.rate uL v : ℝ≥0∞) * G'.exitProb {uR} {uL} v =
        (G.rate L v.1 : ℝ≥0∞) * G.exitProb {R} {L} v.1 + (G.rate L x₀ : ℝ≥0∞) *
          (((G.rate x₀ v.1 / G.outRate x₀ : ℝ≥0) : ℝ≥0∞) * G.exitProb {R} {L} v.1) := by
    intro v; rw [hexit v]
    by_cases hv : uL = v
    · rcases hv with rfl; rw [G'.rate_self uL, ENNReal.coe_zero, zero_mul]; simp [uL, hL_zero]
    · dsimp only [uL]
      rw [traceVertex_rate_of_ne G x₀ hv, mul_div_assoc, ENNReal.coe_add, add_mul,
        ENNReal.coe_mul, mul_assoc]
  rw [Finset.sum_congr rfl fun v _ ↦ hterm v, Finset.sum_add_distrib, ← Finset.mul_sum,
    ← hx₀_sum, sum_subtype_ne x₀ (fun y ↦ (G.rate L y : ℝ≥0∞) * G.exitProb {R} {L} y), add_comm,
    Finset.add_sum_erase Finset.univ (fun y ↦ (G.rate L y : ℝ≥0∞) * G.exitProb {R} {L} y)
      (Finset.mem_univ x₀)]

end TraceProb

end TraceReduction

end ConductanceDigraph

/-- Non-vacuity and sharpness witness on `Fin 3`: an asymmetric three-vertex conductance digraph
where single-vertex trace reduction strictly decreases `outRate` at `0` (due to the eliminated
2-cycle `0 → 1 → 0`) while preserving `IsIrreducible` and `effectiveCapacity`. -/
theorem exists_three_vertex_traceVertex_strict_outRate :
    ∃ G : ConductanceDigraph (Fin 3),
      (1 : Fin 3) ∈ G.interior ∧ (0 : Fin 3) ∈ G.boundary ∧ (2 : Fin 3) ∈ G.boundary ∧
      G.IsIrreducible ∧ (G.traceVertex 1).outRate ⟨0, by decide⟩ < G.outRate 0 ∧
      (G.traceVertex 1).effectiveCapacity (fun u ↦ u.1.1 + 1)
        {⟨0, by decide⟩} {⟨2, by decide⟩} ⟨0, by decide⟩ =
        G.effectiveCapacity (fun v ↦ v.1 + 1) {0} {2} 0 := by
  let G : ConductanceDigraph (Fin 3) :=
    { interior := {1}, boundary := {0, 2}, disjoint := by decide, cover := by decide,
      rate := fun x y ↦ if x = 0 ∧ y = 1 then 2 else if x = 1 ∧ y = 0 then 1
        else if x = 1 ∧ y = 2 then 3 else if x = 2 ∧ y = 1 then 1 else 0,
      rate_diag := fun x ↦ by fin_cases x <;> rfl }
  have hx₀ : (1 : Fin 3) ∈ G.interior := by simp [G]
  have hL : (0 : Fin 3) ∈ G.boundary := by simp [G]
  have hR : (2 : Fin 3) ∈ G.boundary := by simp [G]
  have hout0 : G.outRate 0 = 2 := by
    rw [ConductanceDigraph.outRate_def, Fin.sum_univ_three]; simp [G]
  have hout1 : G.outRate 1 = 4 := by
    rw [ConductanceDigraph.outRate_def, Fin.sum_univ_three]; simp [G]; norm_num
  have h01 : G.HasPosPath 0 1 := ConductanceDigraph.HasPosPath.single (by simp [G])
  have h10 : G.HasPosPath 1 0 := ConductanceDigraph.HasPosPath.single (by simp [G])
  have h12 : G.HasPosPath 1 2 := ConductanceDigraph.HasPosPath.single (by simp [G])
  have h21 : G.HasPosPath 2 1 := ConductanceDigraph.HasPosPath.single (by simp [G])
  have hG : G.IsIrreducible := by
    rw [ConductanceDigraph.isIrreducible_def]
    refine ⟨⟨0, hL⟩, fun y hy ↦ ?_, fun x hx y hy ↦ ?_, fun y hy z hz ↦ ?_, fun x hx z hz ↦ ?_⟩
    · simp only [G, Finset.mem_singleton] at hy; subst hy; rw [hout1]; norm_num
    · simp only [G, Finset.mem_insert, Finset.mem_singleton] at hx hy
      subst hy; rcases hx with rfl | rfl; exacts [h01, h21]
    · simp only [G, Finset.mem_insert, Finset.mem_singleton] at hy hz
      subst hy; rcases hz with rfl | rfl; exacts [h10, h12]
    · simp only [G, Finset.mem_insert, Finset.mem_singleton] at hx hz
      rcases hx with rfl | rfl <;> rcases hz with rfl | rfl
      exacts [ConductanceDigraph.HasPosPath.refl G 0, h01.trans h12, h21.trans h10,
        ConductanceDigraph.HasPosPath.refl G 2]
  have htrace_out : (G.traceVertex 1).outRate ⟨0, by decide⟩ = 3 / 2 := by
    have hadd := G.outRate_traceVertex_add_eq 1 (by rw [hout1]; norm_num) ⟨0, by decide⟩
    have hr01 : G.rate 0 1 = 2 := by simp [G]
    have hr10 : G.rate 1 0 = 1 := by simp [G]
    rw [hout0, hout1, hr01, hr10] at hadd; apply NNReal.coe_injective
    have hsub := eq_tsub_of_add_eq hadd
    rw [hsub, NNReal.coe_sub (NNReal.coe_le_coe.mp (by norm_num))]; push_cast; norm_num
  refine ⟨G, hx₀, hL, hR, hG, ?_, ?_⟩
  · rw [htrace_out, hout0]; norm_num
  · exact G.effectiveCapacity_traceVertex_eq (fun v ↦ v.1 + 1) 1 hx₀ hL hR (by decide) hG

end ProbabilityTheory
