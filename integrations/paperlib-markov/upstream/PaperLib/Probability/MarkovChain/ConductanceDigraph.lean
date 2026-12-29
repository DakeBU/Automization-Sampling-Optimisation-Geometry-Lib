/-
Copyright (c) 2026 The PaperLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
/- Lean 4.33 compatibility adaptation by Samplinglib of Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Reduce the same known conditional branches with the pinned API. -/
module

public import Mathlib.Data.Sym.Sym2
public import Mathlib.Logic.Relation
public import PaperLib.Probability.MarkovChain.PotentialTheory
public import TauCeti.Probability.Kernel.PMF

import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

/-!
# Non-Reversible Conductance Digraphs, Exit Potentials, and Cutset Flux

Discrete potential theory, undirected bond summations, effective boundary capacities, and
divergence-free cutset flux conservation on finite non-reversible conductance digraphs
$(\Omega \cup \partial\Omega, c)$ with interior $\Omega$, boundary $\partial\Omega$, and directed
jump rates $c : V \times V \to \mathbb{R}_{\ge 0}$ vanishing on the diagonal.

## Main declarations

* `ProbabilityTheory.ConductanceDigraph`, `ProbabilityTheory.ConductanceDigraph.outRate`,
  `ProbabilityTheory.ConductanceDigraph.inRate`, `ProbabilityTheory.ConductanceDigraph.HasPosPath`,
  `ProbabilityTheory.ConductanceDigraph.IsIrreducible`,
  `ProbabilityTheory.ConductanceDigraph.HasSymmetricSupport`,
  `ProbabilityTheory.ConductanceDigraph.HasNoBoundaryEdges`,
  `ProbabilityTheory.ConductanceDigraph.undirectedNeighbors`,
  `ProbabilityTheory.ConductanceDigraph.undirectedEdges`,
  `ProbabilityTheory.ConductanceDigraph.two_mul_sum_undirectedEdges`.
* `ProbabilityTheory.ConductanceDigraph.stoppedKernel`,
  `ProbabilityTheory.ConductanceDigraph.exitProb`,
  `ProbabilityTheory.ConductanceDigraph.le_zero_of_subharmonic`,
  `ProbabilityTheory.ConductanceDigraph.eq_exitProb_of_harmonic`,
  `ProbabilityTheory.ConductanceDigraph.exitProb_add_swap_eq_one`.
* `ProbabilityTheory.ConductanceDigraph.firstReturnExitProb`,
  `ProbabilityTheory.ConductanceDigraph.effectiveCapacity`,
  `ProbabilityTheory.ConductanceDigraph.effectiveCapacity_eq_sum`,
  `ProbabilityTheory.ConductanceDigraph.effectiveCapacity_eq_sum_interior_of_hasNoBoundaryEdges`,
  `ProbabilityTheory.ConductanceDigraph.firstReturnExitProb_smul_left`.
* `ProbabilityTheory.IsAntisymm`, `ProbabilityTheory.IsDivFree`, `ProbabilityTheory.cutsetFlux`,
  `ProbabilityTheory.cutsetFlux_eq_of_isDivFree`,
  `ProbabilityTheory.cutsetFlux_eq_of_isDivFree_cutsets`.
-/

public section

open Filter Function MeasureTheory ProbabilityTheory Set
open scoped ENNReal NNReal

namespace ProbabilityTheory

/-! ### 1. Finite Conductance Digraphs and Undirected Bond Structure -/

/-- A finite directed conductance network $(\Omega \cup \partial\Omega, c)$ with disjoint interior
$\Omega$ and boundary $\partial\Omega$ covering `Finset.univ`, and nonnegative jump rates
`rate : V → V → ℝ≥0` vanishing on the diagonal. -/
@[ext] structure ConductanceDigraph (V : Type*) [Fintype V] [DecidableEq V] where
  /-- Interior vertex set $\Omega$. -/
  interior : Finset V
  /-- Boundary (reservoir) vertex set $\partial\Omega$. -/
  boundary : Finset V
  /-- Disjointness of interior and boundary vertex sets. -/
  disjoint : Disjoint interior boundary
  /-- Partition cover $\Omega \cup \partial\Omega = V$. -/
  cover : interior ∪ boundary = Finset.univ
  /-- Directed jump rate $c(x, y) \ge 0$ from $x$ to $y$. -/
  rate : V → V → ℝ≥0
  /-- Vanishing diagonal jump rates $c(x, x) = 0$. -/
  rate_diag : ∀ x : V, rate x x = 0

namespace ConductanceDigraph

section Structural

variable {V : Type*} [Fintype V] [DecidableEq V]

@[simp, grind =] theorem rate_self (G : ConductanceDigraph V) (x : V) : G.rate x x = 0 :=
  G.rate_diag x

@[simp, grind =] theorem mem_boundary_iff_notMem_interior (G : ConductanceDigraph V) {x : V} :
    x ∈ G.boundary ↔ x ∉ G.interior :=
  ⟨fun hx ↦ Finset.disjoint_right.mp G.disjoint hx,
    fun hx ↦ (Finset.mem_union.mp (G.cover ▸ Finset.mem_univ x)).resolve_left hx⟩

/-- A vertex belongs to the interior iff it does not belong to the boundary. -/
theorem mem_interior_iff_notMem_boundary (G : ConductanceDigraph V) {x : V} :
    x ∈ G.interior ↔ x ∉ G.boundary := by rw [G.mem_boundary_iff_notMem_interior, not_not]

/-- Every vertex lies in either the interior or the boundary. -/
theorem mem_interior_or_boundary (G : ConductanceDigraph V) (x : V) :
    x ∈ G.interior ∨ x ∈ G.boundary := by rw [G.mem_boundary_iff_notMem_interior]; exact em _

/-- Splitting a finite sum over `V` into interior and boundary sums. -/
theorem sum_interior_add_sum_boundary {M : Type*} [AddCommMonoid M]
    (G : ConductanceDigraph V) (f : V → M) :
    (∑ x ∈ G.interior, f x) + ∑ x ∈ G.boundary, f x = ∑ x : V, f x := by
  rw [← Finset.sum_union G.disjoint, G.cover]

/-- Total outgoing jump rate $\sum_{y \in V} c(x, y)$ from vertex `x`. -/
def outRate (G : ConductanceDigraph V) (x : V) : ℝ≥0 := ∑ y : V, G.rate x y

/-- Definitional unfolding of `ConductanceDigraph.outRate`. -/
theorem outRate_def (G : ConductanceDigraph V) (x : V) : G.outRate x = ∑ y : V, G.rate x y := by
  rfl

/-- Total incoming jump rate $\sum_{y \in V} c(y, x)$ into vertex `x`. -/
def inRate (G : ConductanceDigraph V) (x : V) : ℝ≥0 := ∑ y : V, G.rate y x

/-- Definitional unfolding of `ConductanceDigraph.inRate`. -/
theorem inRate_def (G : ConductanceDigraph V) (x : V) : G.inRate x = ∑ y : V, G.rate y x := by rfl

/-- Each edge rate is bounded above by the total outgoing rate from its tail. -/
theorem rate_le_outRate (G : ConductanceDigraph V) (x y : V) : G.rate x y ≤ G.outRate x :=
  Finset.single_le_sum (fun _ _ ↦ bot_le) (Finset.mem_univ y)

/-- Outgoing rate from `x` is positive iff `x` has at least one positive-rate out-neighbor. -/
theorem outRate_pos_iff (G : ConductanceDigraph V) (x : V) :
    0 < G.outRate x ↔ ∃ y : V, 0 < G.rate x y := by rw [outRate_def, Finset.sum_pos_iff]; simp

/-- Existence of a directed path of positive-rate edges from `x` to `y`. -/
def HasPosPath (G : ConductanceDigraph V) (x y : V) : Prop :=
  Relation.ReflTransGen (fun u v ↦ 0 < G.rate u v) x y

/-- Definitional unfolding of `ConductanceDigraph.HasPosPath`. -/
theorem hasPosPath_def (G : ConductanceDigraph V) (x y : V) :
    G.HasPosPath x y ↔ Relation.ReflTransGen (fun u v ↦ 0 < G.rate u v) x y := by rfl

@[simp] theorem HasPosPath.refl (G : ConductanceDigraph V) (x : V) : G.HasPosPath x x :=
  Relation.ReflTransGen.refl

/-- Single positive-rate step implies positive-rate reachability. -/
theorem HasPosPath.single {G : ConductanceDigraph V} {x y : V} (h : 0 < G.rate x y) :
    G.HasPosPath x y := Relation.ReflTransGen.single h

/-- Transitivity of positive-rate reachability. -/
theorem HasPosPath.trans {G : ConductanceDigraph V} {x y z : V}
    (hxy : G.HasPosPath x y) (hyz : G.HasPosPath y z) : G.HasPosPath x z :=
  Relation.ReflTransGen.trans hxy hyz

/-- A positive-rate path between distinct vertices forces a positive outgoing rate at the start. -/
theorem HasPosPath.outRate_pos_of_ne {G : ConductanceDigraph V} {x y : V}
    (hxy : G.HasPosPath x y) (hne : x ≠ y) : 0 < G.outRate x := by
  induction hxy using Relation.ReflTransGen.head_induction_on with
  | refl => exact absurd rfl hne
  | head hxz _ _ => exact lt_of_lt_of_le hxz (G.rate_le_outRate _ _)

/-- Irreducibility of a conductance digraph: nonempty boundary, positive interior outgoing rates,
and positive-rate paths between boundary and interior/boundary vertices. -/
def IsIrreducible (G : ConductanceDigraph V) : Prop :=
  G.boundary.Nonempty ∧ (∀ y ∈ G.interior, 0 < G.outRate y) ∧
    (∀ x ∈ G.boundary, ∀ y ∈ G.interior, G.HasPosPath x y) ∧
    (∀ y ∈ G.interior, ∀ z ∈ G.boundary, G.HasPosPath y z) ∧
    (∀ x ∈ G.boundary, ∀ z ∈ G.boundary, G.HasPosPath x z)

/-- Definitional unfolding of `ConductanceDigraph.IsIrreducible`. -/
theorem isIrreducible_def (G : ConductanceDigraph V) :
    G.IsIrreducible ↔ G.boundary.Nonempty ∧ (∀ y ∈ G.interior, 0 < G.outRate y) ∧
      (∀ x ∈ G.boundary, ∀ y ∈ G.interior, G.HasPosPath x y) ∧
      (∀ y ∈ G.interior, ∀ z ∈ G.boundary, G.HasPosPath y z) ∧
      (∀ x ∈ G.boundary, ∀ z ∈ G.boundary, G.HasPosPath x z) := by rfl

/-- In an irreducible conductance digraph, every vertex reaches every boundary vertex. -/
theorem IsIrreducible.hasPosPath_of_mem_boundary {G : ConductanceDigraph V}
    (hG : G.IsIrreducible) (x : V) {z : V} (hz : z ∈ G.boundary) : G.HasPosPath x z := by
  rcases G.mem_interior_or_boundary x with hx | hx
  exacts [hG.2.2.2.1 x hx z hz, hG.2.2.2.2 x hx z hz]

/-- Every vertex outside `A ∪ B` has positive outgoing rate when `A` meets `G.boundary`. -/
theorem IsIrreducible.outRate_pos_of_notMem {G : ConductanceDigraph V}
    (hG : G.IsIrreducible) {A B : Set V} {a : V} (haA : a ∈ A) (ha_bd : a ∈ G.boundary)
    {y : V} (hy : y ∉ A ∪ B) : 0 < G.outRate y := by
  rcases G.mem_interior_or_boundary y with hy_int | hy_bd
  · exact hG.2.1 y hy_int
  · exact (hG.2.2.2.2 y hy_bd a ha_bd).outRate_pos_of_ne (fun h ↦ hy (Or.inl (h ▸ haA)))

/-- Bidirectional support condition: $c(x, y) > 0 \iff c(y, x) > 0$ for all $x, y \in V$. -/
def HasSymmetricSupport (G : ConductanceDigraph V) : Prop :=
  ∀ x y : V, 0 < G.rate x y ↔ 0 < G.rate y x

@[simp, grind =] theorem hasSymmetricSupport_iff {G : ConductanceDigraph V} :
    G.HasSymmetricSupport ↔ ∀ x y : V, 0 < G.rate x y ↔ 0 < G.rate y x := by rfl

/-- Absence of direct jump edges between boundary vertices: $c(x, y) = 0$ on $\partial\Omega$. -/
def HasNoBoundaryEdges (G : ConductanceDigraph V) : Prop :=
  ∀ x ∈ G.boundary, ∀ y ∈ G.boundary, G.rate x y = 0

@[simp, grind =] theorem hasNoBoundaryEdges_iff {G : ConductanceDigraph V} :
    G.HasNoBoundaryEdges ↔ ∀ x ∈ G.boundary, ∀ y ∈ G.boundary, G.rate x y = 0 := by rfl

/-- When `G.HasNoBoundaryEdges`, the outgoing rate from `x ∈ G.boundary` sums over `G.interior`. -/
theorem outRate_eq_sum_interior_of_hasNoBoundaryEdges {G : ConductanceDigraph V}
    (hG : G.HasNoBoundaryEdges) {x : V} (hx : x ∈ G.boundary) :
    G.outRate x = ∑ y ∈ G.interior, G.rate x y := by
  rw [outRate_def, ← G.sum_interior_add_sum_boundary,
    Finset.sum_eq_zero (s := G.boundary) (fun y hy ↦ hG x hx y hy), add_zero]

/-- Undirected neighborhood of `x`: vertices connected to `x` by positive rate in some direction. -/
noncomputable def undirectedNeighbors (G : ConductanceDigraph V) (x : V) : Finset V :=
  Finset.univ.filter fun y ↦ 0 < G.rate x y ∨ 0 < G.rate y x

/-- Definitional unfolding of `ConductanceDigraph.undirectedNeighbors`. -/
theorem undirectedNeighbors_def (G : ConductanceDigraph V) (x : V) :
    G.undirectedNeighbors x = Finset.univ.filter fun y ↦ 0 < G.rate x y ∨ 0 < G.rate y x := by rfl

@[simp, grind =] theorem mem_undirectedNeighbors_iff {G : ConductanceDigraph V} {x y : V} :
    y ∈ G.undirectedNeighbors x ↔ 0 < G.rate x y ∨ 0 < G.rate y x := by simp [undirectedNeighbors]

/-- Symmetry of undirected adjacency. -/
theorem mem_undirectedNeighbors_comm {G : ConductanceDigraph V} {x y : V} :
    y ∈ G.undirectedNeighbors x ↔ x ∈ G.undirectedNeighbors y := by simp [or_comm]

/-- Irreflexivity of undirected adjacency. -/
theorem notMem_undirectedNeighbors_self (G : ConductanceDigraph V) (x : V) :
    x ∉ G.undirectedNeighbors x := by simp

/-- Unordered bond set $\mathcal{E}_G$ of pairs $\{x, y\}$ carrying positive jump rate. -/
noncomputable def undirectedEdges (G : ConductanceDigraph V) : Finset (Sym2 V) :=
  ((Finset.univ ×ˢ Finset.univ).filter fun p : V × V ↦ 0 < G.rate p.1 p.2 ∨ 0 < G.rate p.2 p.1)
    |>.image Sym2.mk.uncurry

/-- Definitional unfolding of `ConductanceDigraph.undirectedEdges`. -/
theorem undirectedEdges_def (G : ConductanceDigraph V) :
    G.undirectedEdges = ((Finset.univ ×ˢ Finset.univ).filter fun p : V × V ↦
      0 < G.rate p.1 p.2 ∨ 0 < G.rate p.2 p.1).image Sym2.mk.uncurry := by rfl

@[simp, grind =] theorem mem_undirectedEdges_iff {G : ConductanceDigraph V} {x y : V} :
    s(x, y) ∈ G.undirectedEdges ↔ 0 < G.rate x y ∨ 0 < G.rate y x := by
  simp only [undirectedEdges, Finset.mem_image, Finset.mem_filter, Finset.mem_product,
    Finset.mem_univ, true_and, Prod.exists, uncurry, Sym2.eq_iff]
  refine ⟨?_, fun h ↦ ⟨x, y, h, Or.inl ⟨rfl, rfl⟩⟩⟩
  rintro ⟨a, b, hab, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩; exacts [hab, hab.symm]

/-- Every unordered bond in `G.undirectedEdges` connects two distinct vertices. -/
theorem not_isDiag_of_mem_undirectedEdges {G : ConductanceDigraph V} {e : Sym2 V}
    (he : e ∈ G.undirectedEdges) : ¬ e.IsDiag := by
  induction e using Sym2.inductionOn with
  | hf x y => rw [mem_undirectedEdges_iff] at he; rw [Sym2.mk_isDiag_iff]; rintro rfl; simp at he

/-- Double-counting identity between unordered bond sums over `G.undirectedEdges` and ordered sums
over `G.undirectedNeighbors` in any additive commutative monoid. -/
theorem two_nsmul_sum_undirectedEdges {M : Type*} [AddCommMonoid M] (G : ConductanceDigraph V)
    (f : V → V → M) (hf : ∀ x y, f x y = f y x) :
    2 • (∑ e ∈ G.undirectedEdges, Sym2.lift ⟨f, hf⟩ e) =
      ∑ x : V, ∑ y ∈ G.undirectedNeighbors x, f x y := by
  let P : Finset (V × V) :=
    (Finset.univ ×ˢ Finset.univ).filter fun p ↦ 0 < G.rate p.1 p.2 ∨ 0 < G.rate p.2 p.1
  have hmaps : ∀ p ∈ P, Sym2.mk.uncurry p ∈ G.undirectedEdges :=
    fun p hp ↦ Finset.mem_image_of_mem _ hp
  have hprod : ∑ p ∈ P, f p.1 p.2 = ∑ x : V, ∑ y ∈ G.undirectedNeighbors x, f x y := by
    simp only [P, undirectedNeighbors, Finset.sum_filter, Finset.univ_product_univ,
      Fintype.sum_prod_type]
  rw [← hprod, ← Finset.sum_fiberwise_of_maps_to hmaps, Finset.smul_sum]
  refine Finset.sum_congr rfl fun e he ↦ ?_
  have hnd : ¬ e.IsDiag := G.not_isDiag_of_mem_undirectedEdges he
  induction e using Sym2.inductionOn with
  | hf a b =>
    have hab : a ≠ b := by simpa [Sym2.mk_isDiag_iff] using hnd
    have he_mem : 0 < G.rate a b ∨ 0 < G.rate b a := G.mem_undirectedEdges_iff.mp he
    have hfib : P.filter (fun p ↦ Sym2.mk.uncurry p = s(a, b)) = {(a, b), (b, a)} := by
      ext ⟨u, v⟩; simp only [P, Finset.mem_filter, Finset.mem_product, Finset.mem_univ, true_and,
        uncurry, Sym2.eq_iff, Finset.mem_insert, Finset.mem_singleton, Prod.mk.injEq]
      exact ⟨fun h ↦ h.2, fun h ↦ h.elim (fun ⟨h1, h2⟩ ↦ ⟨h1 ▸ h2 ▸ he_mem, Or.inl ⟨h1, h2⟩⟩)
        (fun ⟨h1, h2⟩ ↦ ⟨h1 ▸ h2 ▸ he_mem.symm, Or.inr ⟨h1, h2⟩⟩)⟩
    rw [hfib, Finset.sum_pair (fun h ↦ hab (Prod.mk.inj h).1), two_nsmul, Sym2.lift_mk, hf b a]

/-- Semiring double-counting identity (`ℝ`, `ℝ≥0`, `ℝ≥0∞`, etc.) over `G.undirectedEdges`. -/
theorem two_mul_sum_undirectedEdges {R : Type*} [Semiring R] (G : ConductanceDigraph V)
    (f : V → V → R) (hf : ∀ x y, f x y = f y x) :
    2 * (∑ e ∈ G.undirectedEdges, Sym2.lift ⟨f, hf⟩ e) =
      ∑ x : V, ∑ y ∈ G.undirectedNeighbors x, f x y := by
  rw [two_mul, ← two_nsmul, G.two_nsmul_sum_undirectedEdges f hf]

/-- Semiring double-counting identity over `V × V` when `f` vanishes off `undirectedNeighbors`. -/
theorem two_mul_sum_undirectedEdges_eq_sum_univ {R : Type*} [Semiring R]
    (G : ConductanceDigraph V) (f : V → V → R) (hf : ∀ x y, f x y = f y x)
    (h0 : ∀ x y, y ∉ G.undirectedNeighbors x → f x y = 0) :
    2 * (∑ e ∈ G.undirectedEdges, Sym2.lift ⟨f, hf⟩ e) = ∑ x : V, ∑ y : V, f x y := by
  rw [G.two_mul_sum_undirectedEdges f hf]
  exact Finset.sum_congr rfl fun x _ ↦ Finset.sum_subset (Finset.subset_univ _) (fun y _ ↦ h0 x y)

end Structural

/-! ### 2. Embedded Stopped Markov Kernel and Exit Probabilities -/

section ExitProb

private lemma entranceProb_congr_kernel {V : Type*} [MeasurableSpace V]
    {κ₁ κ₂ : Kernel V V} [IsMarkovKernel κ₁] [IsMarkovKernel κ₂]
    (h : κ₁ = κ₂) (A : Set V) (y : V) : κ₁.entranceProb A y = κ₂.entranceProb A y := by
  subst h; rfl

variable {V : Type*} [Fintype V] [DecidableEq V]

/-- **Discrete maximum principle on conductance digraphs.** Any function `w : V → ℝ` nonpositive on
`S` and subharmonic outside `S` is nonpositive on `V` under positive-rate reachability to `S`. -/
theorem le_zero_of_subharmonic (G : ConductanceDigraph V) (S : Set V)
    (hreach : ∀ y ∉ S, 0 < G.outRate y ∧ ∃ z ∈ S, G.HasPosPath y z)
    {w : V → ℝ} (hwS : ∀ y ∈ S, w y ≤ 0)
    (hwsub : ∀ y ∉ S, (G.outRate y : ℝ) * w y ≤ ∑ z : V, (G.rate y z : ℝ) * w z)
    (y : V) : w y ≤ 0 := by
  by_contra! hy_pos
  obtain ⟨y₀, _, hy₀_max⟩ := Finset.exists_max_image Finset.univ w ⟨y, Finset.mem_univ y⟩
  set M : ℝ := w y₀
  have hM_pos : 0 < M := lt_of_lt_of_le hy_pos (hy₀_max y (Finset.mem_univ y))
  have hprop : ∀ {a b : V}, G.HasPosPath a b → w a = M → w b = M := by
    intro a b hab
    induction hab using Relation.ReflTransGen.head_induction_on with
    | refl => exact fun h ↦ h
    | @head a c hac _ ih =>
      intro haM
      have ha_notS : a ∉ S := fun haS ↦ absurd (haM ▸ hwS a haS) (not_le.mpr hM_pos)
      have hout_eq : (G.outRate a : ℝ) * M = ∑ z : V, (G.rate a z : ℝ) * M := by
        rw [outRate_def, NNReal.coe_sum, Finset.sum_mul]
      have hdiff_nonneg : ∀ z ∈ Finset.univ, 0 ≤ (G.rate a z : ℝ) * (M - w z) := fun z _ ↦
        mul_nonneg (G.rate a z).coe_nonneg (sub_nonneg.mpr (hy₀_max z (Finset.mem_univ z)))
      have hdiff_sum : ∑ z : V, (G.rate a z : ℝ) * (M - w z) = 0 := by
        refine le_antisymm ?_ (Finset.sum_nonneg hdiff_nonneg)
        simp_rw [mul_sub, Finset.sum_sub_distrib, ← hout_eq]; linarith [haM ▸ hwsub a ha_notS]
      have hc_term :=
        (Finset.sum_eq_zero_iff_of_nonneg hdiff_nonneg).mp hdiff_sum c (Finset.mem_univ c)
      rcases mul_eq_zero.mp hc_term with h0 | h0
      · exact absurd h0 (NNReal.coe_pos.mpr hac).ne'
      · exact ih (by linarith)
  obtain ⟨z, hzS, hy₀z⟩ := (hreach y₀ (fun h ↦ absurd (hwS y₀ h) (not_le.mpr hM_pos))).2
  exact absurd (hprop hy₀z rfl ▸ hwS z hzS) (not_le.mpr hM_pos)

/-- Single-step transition probability mass function of `G` from vertex `x`. -/
noncomputable def stepPMF (G : ConductanceDigraph V) (x : V) : PMF V :=
  if hx : G.outRate x = 0 then PMF.pure x
  else ⟨fun y ↦ ((G.rate x y / G.outRate x : ℝ≥0) : ℝ≥0∞), by
    have h1 : (∑ y : V, ((G.rate x y / G.outRate x : ℝ≥0) : ℝ≥0∞)) = 1 := by
      exact_mod_cast (by rw [← Finset.sum_div, ← outRate_def, div_self hx] :
        (∑ y : V, G.rate x y / G.outRate x) = 1)
    exact h1 ▸ hasSum_fintype _⟩

/-- Evaluation of `stepPMF` when `G.outRate x = 0`. -/
theorem stepPMF_of_outRate_eq_zero (G : ConductanceDigraph V) {x : V} (hx : G.outRate x = 0) :
    G.stepPMF x = PMF.pure x := by exact dif_pos hx

/-- Evaluation of `stepPMF` when `G.outRate x ≠ 0`. -/
theorem stepPMF_apply_of_outRate_ne_zero (G : ConductanceDigraph V) {x : V}
    (hx : G.outRate x ≠ 0) (y : V) :
    G.stepPMF x y = ((G.rate x y / G.outRate x : ℝ≥0) : ℝ≥0∞) := by
  exact congrArg (fun p : PMF V ↦ p y) (dif_neg hx)

/-- Stopped transition probability mass function of `G` absorbed on `S : Set V`. -/
noncomputable def stoppedPMF (G : ConductanceDigraph V) (S : Set V)
    [DecidablePred (· ∈ S)] (x : V) : PMF V := if x ∈ S then PMF.pure x else G.stepPMF x

/-- Evaluation of `stoppedPMF` inside `S`. -/
theorem stoppedPMF_of_mem (G : ConductanceDigraph V) {S : Set V} [DecidablePred (· ∈ S)]
    {x : V} (hx : x ∈ S) : G.stoppedPMF S x = PMF.pure x := by exact if_pos hx

/-- Evaluation of `stoppedPMF` outside `S`. -/
theorem stoppedPMF_of_notMem (G : ConductanceDigraph V) {S : Set V} [DecidablePred (· ∈ S)]
    {x : V} (hx : x ∉ S) : G.stoppedPMF S x = G.stepPMF x := by exact if_neg hx

variable [MeasurableSpace V] [DiscreteMeasurableSpace V]

/-- Embedded Markov transition kernel of `G` stopped (absorbed) on `S : Set V`. -/
noncomputable def stoppedKernel (G : ConductanceDigraph V) (S : Set V)
    [DecidablePred (· ∈ S)] : Kernel V V := Kernel.ofPMF (G.stoppedPMF S)

/-- Definitional unfolding of `ConductanceDigraph.stoppedKernel`. -/
theorem stoppedKernel_def (G : ConductanceDigraph V) (S : Set V) [DecidablePred (· ∈ S)] :
    G.stoppedKernel S = Kernel.ofPMF (G.stoppedPMF S) := by rfl

/-- `G.stoppedKernel S` is a Markov transition kernel. -/
instance instIsMarkovKernelStoppedKernel (G : ConductanceDigraph V) (S : Set V)
    [DecidablePred (· ∈ S)] : IsMarkovKernel (G.stoppedKernel S) := by
  rw [stoppedKernel_def]; infer_instance

@[simp, grind =] theorem stoppedKernel_apply_singleton (G : ConductanceDigraph V) (S : Set V)
    [DecidablePred (· ∈ S)] (x y : V) : G.stoppedKernel S x {y} = G.stoppedPMF S x y := by
  rw [stoppedKernel_def, Kernel.ofPMF_apply_singleton]

private lemma stoppedKernel_transitionOp_of_notMem (G : ConductanceDigraph V) {S : Set V}
    [DecidablePred (· ∈ S)] (u : V → ℝ≥0∞) {x : V} (hx : x ∉ S) (hout : G.outRate x ≠ 0) :
    (G.stoppedKernel S).transitionOp u x =
      ∑ y : V, ((G.rate x y / G.outRate x : ℝ≥0) : ℝ≥0∞) * u y := by
  rw [Kernel.transitionOp_apply, lintegral_fintype]
  exact Finset.sum_congr rfl fun y _ ↦ by
    rw [stoppedKernel_apply_singleton, G.stoppedPMF_of_notMem hx,
      G.stepPMF_apply_of_outRate_ne_zero hout, mul_comm]

/-- Probability of hitting `A` before `B` for the embedded random walk starting at `y`. -/
noncomputable def exitProb (G : ConductanceDigraph V) (A B : Set V)
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] (y : V) : ℝ≥0∞ :=
  (G.stoppedKernel (A ∪ B)).entranceProb A y

/-- Definitional unfolding of `ConductanceDigraph.exitProb`. -/
theorem exitProb_def (G : ConductanceDigraph V) (A B : Set V)
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] (y : V) :
    G.exitProb A B y = (G.stoppedKernel (A ∪ B)).entranceProb A y := by rfl

/-- `G.exitProb A B y` depends only on `A` and `B`, independently of `DecidablePred` instances. -/
theorem exitProb_congr (G : ConductanceDigraph V) {A₁ A₂ B₁ B₂ : Set V}
    [instA₁ : DecidablePred (· ∈ A₁)] [instB₁ : DecidablePred (· ∈ B₁)]
    [instA₂ : DecidablePred (· ∈ A₂)] [instB₂ : DecidablePred (· ∈ B₂)]
    (hA : A₁ = A₂) (hB : B₁ = B₂) (y : V) : G.exitProb A₁ B₁ y = G.exitProb A₂ B₂ y := by
  subst hA hB; cases Subsingleton.elim instA₁ instA₂; cases Subsingleton.elim instB₁ instB₂; rfl

/-- Every two-set exit probability is bounded above by `1`. -/
theorem exitProb_le_one (G : ConductanceDigraph V) (A B : Set V)
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] (y : V) : G.exitProb A B y ≤ 1 :=
  (G.stoppedKernel (A ∪ B)).entranceProb_le_one A y

/-- Starting inside `A` gives exit probability `1`. -/
theorem exitProb_eq_one_of_mem (G : ConductanceDigraph V) {A B : Set V}
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] {y : V} (hy : y ∈ A) :
    G.exitProb A B y = 1 :=
  (G.stoppedKernel (A ∪ B)).entranceProb_eq_one_of_mem .of_discrete hy

/-- Starting inside `B` (disjoint from `A`) gives exit probability `0`. -/
theorem exitProb_eq_zero_of_mem (G : ConductanceDigraph V) {A B : Set V}
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] (hAB : Disjoint A B)
    {y : V} (hy : y ∈ B) : G.exitProb A B y = 0 := by
  let v : V → ℝ≥0∞ := fun x ↦ if x ∈ B then 0 else 1
  have hle : G.exitProb A B y ≤ v y := by
    refine (G.stoppedKernel (A ∪ B)).entranceProb_le_of_exterior_dirichlet .of_discrete
      (fun x hxA ↦ by simp [v, Set.disjoint_left.mp hAB hxA]) (fun x _ ↦ ?_) y
    by_cases hxB : x ∈ B
    · rw [Kernel.transitionOp_apply, lintegral_fintype]
      simp [stoppedKernel_apply_singleton, stoppedPMF, v, hxB]
    · calc (G.stoppedKernel (A ∪ B)).transitionOp v x
          ≤ (G.stoppedKernel (A ∪ B)).transitionOp (fun _ ↦ 1) x :=
            (G.stoppedKernel (A ∪ B)).transitionOp_mono
              (fun z ↦ by by_cases hz : z ∈ B <;> simp [v, hz]) x
        _ = v x := by simp [v, hxB]
  simpa [v, hy] using hle

/-- First-step harmonic recursion for `G.exitProb A B` outside `A ∪ B` when `0 < G.outRate y`. -/
theorem exitProb_eq_sum_of_notMem (G : ConductanceDigraph V) {A B : Set V}
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] {y : V}
    (hyA : y ∉ A) (hyB : y ∉ B) (hout : 0 < G.outRate y) :
    G.exitProb A B y =
      ∑ z : V, ((G.rate y z / G.outRate y : ℝ≥0) : ℝ≥0∞) * G.exitProb A B z := by
  rw [exitProb_def,
    (G.stoppedKernel (A ∪ B)).entranceProb_eq_transitionOp_of_notMem .of_discrete hyA]
  exact stoppedKernel_transitionOp_of_notMem G _ (fun h ↦ h.elim hyA hyB) hout.ne'

/-- Real-valued exterior harmonicity of `y ↦ (G.exitProb A B y).toReal` outside `A ∪ B`. -/
theorem exitProb_real_harmonic (G : ConductanceDigraph V) {A B : Set V}
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] {y : V}
    (hyA : y ∉ A) (hyB : y ∉ B) (hout : 0 < G.outRate y) :
    (G.outRate y : ℝ) * (G.exitProb A B y).toReal =
      ∑ z : V, (G.rate y z : ℝ) * (G.exitProb A B z).toReal := by
  have hne_top : ∀ z ∈ Finset.univ,
      ((G.rate y z / G.outRate y : ℝ≥0) : ℝ≥0∞) * G.exitProb A B z ≠ ⊤ := fun z _ ↦
    ENNReal.mul_ne_top ENNReal.coe_ne_top
      (ne_top_of_le_ne_top ENNReal.one_ne_top (G.exitProb_le_one A B z))
  have hreal : (G.exitProb A B y).toReal =
      ∑ z : V, ((G.rate y z : ℝ) / (G.outRate y : ℝ)) * (G.exitProb A B z).toReal := by
    rw [G.exitProb_eq_sum_of_notMem hyA hyB hout, ENNReal.toReal_sum hne_top]
    exact Finset.sum_congr rfl fun z _ ↦ by
      rw [ENNReal.toReal_mul, ENNReal.coe_toReal, NNReal.coe_div]
  rw [hreal, Finset.mul_sum]
  exact Finset.sum_congr rfl fun z _ ↦ by
    rw [← mul_assoc, mul_div_cancel₀ _ (NNReal.coe_pos.mpr hout).ne']

/-- **Harmonic uniqueness for two-set exit probabilities.** If `A` and `B` are disjoint, every
vertex outside `A ∪ B` has positive outgoing rate and reaches `A ∪ B`, and `u : V → ℝ≥0` equals `1`
on `A`, `0` on `B`, and is harmonic outside `A ∪ B`, then `(u y : ℝ≥0∞) = G.exitProb A B y`. -/
theorem eq_exitProb_of_harmonic (G : ConductanceDigraph V) {A B : Set V}
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] (hAB : Disjoint A B)
    (hreach : ∀ y ∉ A ∪ B, 0 < G.outRate y ∧ ∃ z ∈ A ∪ B, G.HasPosPath y z)
    {u : V → ℝ≥0} (huA : ∀ y ∈ A, u y = 1) (huB : ∀ y ∈ B, u y = 0)
    (huharm : ∀ y ∉ A ∪ B, (G.outRate y : ℝ) * u y = ∑ z : V, (G.rate y z : ℝ) * u z)
    (y : V) : (u y : ℝ≥0∞) = G.exitProb A B y := by
  let h : V → ℝ := fun z ↦ (G.exitProb A B z).toReal
  have hS : ∀ z ∈ A ∪ B, (u z : ℝ) = h z := by
    rintro z (hzA | hzB)
    · simp [h, huA z hzA, G.exitProb_eq_one_of_mem hzA]
    · simp [h, huB z hzB, G.exitProb_eq_zero_of_mem hAB hzB]
  have hdiff : ∀ z ∉ A ∪ B,
      (G.outRate z : ℝ) * ((u z : ℝ) - h z) = ∑ v : V, (G.rate z v : ℝ) * ((u v : ℝ) - h v) := by
    intro z hz
    have h2 := G.exitProb_real_harmonic (fun hA ↦ hz (Or.inl hA)) (fun hB ↦ hz (Or.inr hB))
      (hreach z hz).1
    simp only [h]; rw [mul_sub, huharm z hz, h2, ← Finset.sum_sub_distrib]
    exact Finset.sum_congr rfl fun v _ ↦ by ring
  have hle1 := G.le_zero_of_subharmonic (A ∪ B) hreach
    (fun z hz ↦ by rw [hS z hz, sub_self]) (fun z hz ↦ (hdiff z hz).le) y
  have hle2 := G.le_zero_of_subharmonic (A ∪ B) hreach (w := fun z ↦ h z - u z)
    (fun z hz ↦ by rw [hS z hz, sub_self]) (fun z hz ↦ by
      have hz' := hdiff z hz
      simp_rw [show ∀ v, h v - (u v : ℝ) = -((u v : ℝ) - h v) from fun _ ↦ by ring,
        mul_neg, Finset.sum_neg_distrib, hz']; exact le_rfl) y
  rw [← ENNReal.ofReal_coe_nnreal, show (u y : ℝ) = (G.exitProb A B y).toReal by linarith,
    ENNReal.ofReal_toReal (ne_top_of_le_ne_top ENNReal.one_ne_top (G.exitProb_le_one A B y))]

/-- Complementarity of exit probabilities: `G.exitProb A B y + G.exitProb B A y = 1`. -/
theorem exitProb_add_swap_eq_one (G : ConductanceDigraph V) {A B : Set V}
    [DecidablePred (· ∈ A)] [DecidablePred (· ∈ B)] (hAB : Disjoint A B)
    (hreach : ∀ y ∉ A ∪ B, 0 < G.outRate y ∧ ∃ z ∈ A ∪ B, G.HasPosPath y z) (y : V) :
    G.exitProb A B y + G.exitProb B A y = 1 := by
  have hne1 : ∀ z, G.exitProb A B z ≠ ⊤ :=
    fun z ↦ ne_top_of_le_ne_top ENNReal.one_ne_top (G.exitProb_le_one A B z)
  have hne2 : ∀ z, G.exitProb B A z ≠ ⊤ :=
    fun z ↦ ne_top_of_le_ne_top ENNReal.one_ne_top (G.exitProb_le_one B A z)
  let u : V → ℝ≥0 := fun z ↦ (G.exitProb A B z + G.exitProb B A z).toNNReal
  have hu_coe : ∀ z, (u z : ℝ≥0∞) = G.exitProb A B z + G.exitProb B A z :=
    fun z ↦ ENNReal.coe_toNNReal (ENNReal.add_ne_top.mpr ⟨hne1 z, hne2 z⟩)
  have hu_real : ∀ z, (u z : ℝ) = (G.exitProb A B z).toReal + (G.exitProb B A z).toReal :=
    fun z ↦ by rw [← ENNReal.toReal_add (hne1 z) (hne2 z), ← hu_coe z, ENNReal.coe_toReal]
  have huAB : ∀ z ∈ A ∪ B, u z = 1 := by
    rintro z (hzA | hzB) <;> rw [← ENNReal.coe_inj, hu_coe z, ENNReal.coe_one]
    · rw [G.exitProb_eq_one_of_mem hzA, G.exitProb_eq_zero_of_mem hAB.symm hzA, add_zero]
    · rw [G.exitProb_eq_zero_of_mem hAB hzB, G.exitProb_eq_one_of_mem hzB, zero_add]
  have huharm : ∀ z ∉ (A ∪ B) ∪ ∅,
      (G.outRate z : ℝ) * u z = ∑ v : V, (G.rate z v : ℝ) * u v := by
    intro z hz; rw [union_empty] at hz; have hout := (hreach z hz).1
    simp_rw [hu_real, mul_add, Finset.sum_add_distrib,
      G.exitProb_real_harmonic (fun h ↦ hz (Or.inl h)) (fun h ↦ hz (Or.inr h)) hout,
      G.exitProb_real_harmonic (fun h ↦ hz (Or.inr h)) (fun h ↦ hz (Or.inl h)) hout]
  have hreach' : ∀ z ∉ (A ∪ B) ∪ ∅,
      0 < G.outRate z ∧ ∃ w ∈ (A ∪ B) ∪ ∅, G.HasPosPath z w := by
    simp only [union_empty]; exact hreach
  have hu_eq := G.eq_exitProb_of_harmonic (Set.disjoint_empty (A ∪ B))
    hreach' huAB (fun _ h ↦ absurd h (notMem_empty _)) huharm y
  have h1_eq := G.eq_exitProb_of_harmonic (Set.disjoint_empty (A ∪ B))
    hreach' (u := fun _ ↦ 1) (fun _ _ ↦ rfl) (fun _ h ↦ absurd h (notMem_empty _))
    (fun z _ ↦ by rw [outRate_def, NNReal.coe_sum, Finset.sum_mul]) y
  rw [← hu_coe y, hu_eq, ← h1_eq, ENNReal.coe_one]

end ExitProb

/-! ### 3. First-Return Exit Probabilities and Effective Capacities -/

section EffectiveCapacity

variable {V : Type*} [Fintype V] [DecidableEq V] [MeasurableSpace V] [DiscreteMeasurableSpace V]

/-- First-return exit probability $p^+_x(R, L)$ of reaching `R` before returning to `L`. -/
noncomputable def firstReturnExitProb (G : ConductanceDigraph V) (L R : Set V)
    [DecidablePred (· ∈ L)] [DecidablePred (· ∈ R)] (x : V) : ℝ≥0∞ :=
  if G.outRate x = 0 then 0
  else ∑ y : V, ((G.rate x y / G.outRate x : ℝ≥0) : ℝ≥0∞) * G.exitProb R L y

/-- Definitional unfolding of `ConductanceDigraph.firstReturnExitProb`. -/
theorem firstReturnExitProb_def (G : ConductanceDigraph V) (L R : Set V)
    [DecidablePred (· ∈ L)] [DecidablePred (· ∈ R)] (x : V) :
    G.firstReturnExitProb L R x =
      if G.outRate x = 0 then 0
      else ∑ y : V, ((G.rate x y / G.outRate x : ℝ≥0) : ℝ≥0∞) * G.exitProb R L y := by rfl

/-- Effective boundary capacity $\lambda(x)\, c_{\mathrm{out}}(x)\, p^+_x(R, L)$ at `x`. -/
noncomputable def effectiveCapacity (G : ConductanceDigraph V) (lam : V → ℝ≥0) (L R : Set V)
    [DecidablePred (· ∈ L)] [DecidablePred (· ∈ R)] (x : V) : ℝ≥0∞ :=
  (lam x : ℝ≥0∞) * (G.outRate x : ℝ≥0∞) * G.firstReturnExitProb L R x

/-- Definitional unfolding of `ConductanceDigraph.effectiveCapacity`. -/
theorem effectiveCapacity_def (G : ConductanceDigraph V) (lam : V → ℝ≥0) (L R : Set V)
    [DecidablePred (· ∈ L)] [DecidablePred (· ∈ R)] (x : V) :
    G.effectiveCapacity lam L R x =
      (lam x : ℝ≥0∞) * (G.outRate x : ℝ≥0∞) * G.firstReturnExitProb L R x := by rfl

/-- Sum expansion of effective capacity: `G.effectiveCapacity lam L R x` equals
`(lam x : ℝ≥0∞) * ∑ y : V, (G.rate x y : ℝ≥0∞) * G.exitProb R L y`. -/
theorem effectiveCapacity_eq_sum (G : ConductanceDigraph V) (lam : V → ℝ≥0) (L R : Set V)
    [DecidablePred (· ∈ L)] [DecidablePred (· ∈ R)] (x : V) :
    G.effectiveCapacity lam L R x =
      (lam x : ℝ≥0∞) * ∑ y : V, (G.rate x y : ℝ≥0∞) * G.exitProb R L y := by
  rw [effectiveCapacity_def, firstReturnExitProb_def]
  by_cases hx : G.outRate x = 0
  · have hrate0 : ∀ y ∈ Finset.univ, G.rate x y = 0 :=
      Finset.sum_eq_zero_iff.mp (G.outRate_def x ▸ hx)
    rw [if_pos hx, Finset.sum_eq_zero (fun y hy ↦ by simp [hrate0 y hy]), mul_zero, mul_zero]
  · rw [if_neg hx, mul_assoc]; congr 1; rw [Finset.mul_sum]
    exact Finset.sum_congr rfl fun y _ ↦ by
      rw [← mul_assoc, ← ENNReal.coe_mul, mul_div_cancel₀ _ hx]

/-- When `G.HasNoBoundaryEdges`, the effective capacity at `x ∈ G.boundary` factors through
`∑ y ∈ G.interior, (G.rate x y : ℝ≥0∞)` and `G.firstReturnExitProb L R x`. -/
theorem effectiveCapacity_eq_sum_interior_of_hasNoBoundaryEdges {G : ConductanceDigraph V}
    (hG : G.HasNoBoundaryEdges) (lam : V → ℝ≥0) (L R : Set V)
    [DecidablePred (· ∈ L)] [DecidablePred (· ∈ R)] {x : V} (hx : x ∈ G.boundary) :
    G.effectiveCapacity lam L R x =
      (lam x : ℝ≥0∞) * (∑ y ∈ G.interior, (G.rate x y : ℝ≥0∞)) * G.firstReturnExitProb L R x := by
  rw [effectiveCapacity_def, G.outRate_eq_sum_interior_of_hasNoBoundaryEdges hG hx]; push_cast; rfl

/-- When `G.HasNoBoundaryEdges`, the weighted exit-probability sum for `G.effectiveCapacity` at
`x ∈ G.boundary` restricts to `G.interior`. -/
theorem effectiveCapacity_eq_sum_interior_exitProb_of_hasNoBoundaryEdges {G : ConductanceDigraph V}
    (hG : G.HasNoBoundaryEdges) (lam : V → ℝ≥0) (L R : Set V)
    [DecidablePred (· ∈ L)] [DecidablePred (· ∈ R)] {x : V} (hx : x ∈ G.boundary) :
    G.effectiveCapacity lam L R x =
      (lam x : ℝ≥0∞) * ∑ y ∈ G.interior, (G.rate x y : ℝ≥0∞) * G.exitProb R L y := by
  rw [G.effectiveCapacity_eq_sum,
    ← G.sum_interior_add_sum_boundary (fun y ↦ (G.rate x y : ℝ≥0∞) * G.exitProb R L y),
    Finset.sum_eq_zero (s := G.boundary) (fun y hy ↦ by simp [hG x hx y hy]), add_zero]

/-- Scaling outgoing rates from `L` by `α > 0` and modifying rates at `R` preserves
`firstReturnExitProb {L} {R} L`. -/
theorem firstReturnExitProb_smul_left {G₁ G₂ : ConductanceDigraph V} {L R : V} {α : ℝ≥0}
    (hα : 0 < α) (hL : ∀ y, G₂.rate L y = α * G₁.rate L y)
    (hrest : ∀ x, x ≠ L → x ≠ R → ∀ y, G₂.rate x y = G₁.rate x y) :
    G₂.firstReturnExitProb {L} {R} L = G₁.firstReturnExitProb {L} {R} L := by
  have hstep_eq : ∀ x, x ≠ L → x ≠ R → G₂.stepPMF x = G₁.stepPMF x := by
    intro x hxL hxR
    have hout : G₂.outRate x = G₁.outRate x := by simp_rw [outRate_def, hrest x hxL hxR]
    ext y
    by_cases h0 : G₁.outRate x = 0
    · simp [stepPMF, h0, hout.trans h0]
    · rw [stepPMF_apply_of_outRate_ne_zero G₂ (hout ▸ h0),
        stepPMF_apply_of_outRate_ne_zero G₁ h0, hout, hrest x hxL hxR y]
  have hker : G₂.stoppedKernel ({R} ∪ {L}) = G₁.stoppedKernel ({R} ∪ {L}) := by
    rw [stoppedKernel_def, stoppedKernel_def]; congr 1; ext x y
    by_cases hx : x = L ∨ x = R
    · simp [stoppedPMF, hx]
    · simp [stoppedPMF, hx, hstep_eq x (fun h ↦ hx (Or.inl h)) (fun h ↦ hx (Or.inr h))]
  have houtL : G₂.outRate L = α * G₁.outRate L := by simp_rw [outRate_def, hL, Finset.mul_sum]
  rw [firstReturnExitProb_def, firstReturnExitProb_def]
  by_cases h0 : G₁.outRate L = 0
  · simp [h0, houtL]
  · rw [if_neg (by simp [houtL, hα.ne', h0]), if_neg h0]
    exact Finset.sum_congr rfl fun y _ ↦ by
      rw [houtL, hL y, mul_div_mul_left _ _ hα.ne', exitProb_def, exitProb_def,
        entranceProb_congr_kernel hker]

end EffectiveCapacity

end ConductanceDigraph

/-! ### 4. Discrete Vector Fields, Divergence, and Gauss--Green Cutset Flux -/

section CutsetFlux

/-- Antisymmetry of a discrete edge function $j(x, y) = -j(y, x)$. -/
def IsAntisymm {V : Type*} (j : V → V → ℝ) : Prop := ∀ x y : V, j x y = -j y x

/-- Definitional unfolding of `ProbabilityTheory.IsAntisymm`. -/
theorem isAntisymm_def {V : Type*} (j : V → V → ℝ) :
    IsAntisymm j ↔ ∀ x y : V, j x y = -j y x := by rfl

/-- Directed cutset flux $\sum_{x \in V_L} \sum_{y \in V_R} j(x, y)$ across `(VL, VR)`. -/
def cutsetFlux {V : Type*} (j : V → V → ℝ) (VL VR : Finset V) : ℝ :=
  ∑ x ∈ VL, ∑ y ∈ VR, j x y

/-- Definitional unfolding of `ProbabilityTheory.cutsetFlux`. -/
theorem cutsetFlux_def {V : Type*} (j : V → V → ℝ) (VL VR : Finset V) :
    cutsetFlux j VL VR = ∑ x ∈ VL, ∑ y ∈ VR, j x y := by rfl

private lemma sum_sum_self_eq_zero_of_isAntisymm {V : Type*} {j : V → V → ℝ} (hj : IsAntisymm j)
    (S : Finset V) : ∑ x ∈ S, ∑ y ∈ S, j x y = 0 := by
  have hswap : ∑ x ∈ S, ∑ y ∈ S, j x y = -(∑ x ∈ S, ∑ y ∈ S, j x y) := by
    calc ∑ x ∈ S, ∑ y ∈ S, j x y = ∑ b ∈ S, ∑ a ∈ S, j a b := Finset.sum_comm
      _ = ∑ b ∈ S, ∑ a ∈ S, -j b a :=
          Finset.sum_congr rfl fun b _ ↦ Finset.sum_congr rfl fun a _ ↦ hj a b
      _ = -(∑ b ∈ S, ∑ a ∈ S, j b a) := by simp only [Finset.sum_neg_distrib]
  linarith

variable {V : Type*} [Fintype V] [DecidableEq V]

/-- An antisymmetric discrete vector field $j$ is divergence-free on `G` if
$\sum_{y \in V} j(x, y) = 0$ at every interior vertex $x \in G.\mathrm{interior}$. -/
def IsDivFree (G : ConductanceDigraph V) (j : V → V → ℝ) : Prop :=
  IsAntisymm j ∧ ∀ x ∈ G.interior, ∑ y : V, j x y = 0

/-- Definitional unfolding of `ProbabilityTheory.IsDivFree`. -/
theorem isDivFree_def (G : ConductanceDigraph V) (j : V → V → ℝ) :
    IsDivFree G j ↔ IsAntisymm j ∧ ∀ x ∈ G.interior, ∑ y : V, j x y = 0 := by rfl

/-- **Discrete Gauss--Green cutset flux theorem.** For any divergence-free current `j` on `G` and
partition `(VL, VR)` of `Finset.univ` with `L ⊆ VL` and `VL \ L ⊆ G.interior`, `cutsetFlux j VL VR`
equals `∑ x ∈ L, ∑ y : V, j x y`. -/
theorem cutsetFlux_eq_of_isDivFree (G : ConductanceDigraph V) {j : V → V → ℝ}
    (hj : IsDivFree G j) {VL VR L : Finset V} (hdisj : Disjoint VL VR)
    (hcov : VL ∪ VR = Finset.univ) (hL : L ⊆ VL) (hint : VL \ L ⊆ G.interior) :
    cutsetFlux j VL VR = ∑ x ∈ L, ∑ y : V, j x y := by
  have hpart : ∑ x ∈ VL, ∑ y : V, j x y = cutsetFlux j VL VR := by
    have hinner : ∀ x : V, ∑ y : V, j x y = (∑ y ∈ VL, j x y) + ∑ y ∈ VR, j x y := fun x ↦ by
      rw [← Finset.sum_union hdisj, hcov]
    simp_rw [hinner, Finset.sum_add_distrib, sum_sum_self_eq_zero_of_isAntisymm hj.1 VL, zero_add]
    rfl
  conv_lhs =>
    rw [← hpart, ← Finset.union_sdiff_of_subset hL, Finset.sum_union Finset.disjoint_sdiff]
  rw [Finset.sum_eq_zero (fun x hx ↦ hj.2 x (hint hx)), add_zero]

/-- Invariance of `cutsetFlux` across two partitions `(VL₁, VR₁)` and `(VL₂, VR₂)`. -/
theorem cutsetFlux_eq_of_isDivFree_cutsets (G : ConductanceDigraph V) {j : V → V → ℝ}
    (hj : IsDivFree G j) {VL₁ VR₁ VL₂ VR₂ L : Finset V}
    (hdisj₁ : Disjoint VL₁ VR₁) (hcov₁ : VL₁ ∪ VR₁ = Finset.univ)
    (hL₁ : L ⊆ VL₁) (hint₁ : VL₁ \ L ⊆ G.interior)
    (hdisj₂ : Disjoint VL₂ VR₂) (hcov₂ : VL₂ ∪ VR₂ = Finset.univ)
    (hL₂ : L ⊆ VL₂) (hint₂ : VL₂ \ L ⊆ G.interior) :
    cutsetFlux j VL₁ VR₁ = cutsetFlux j VL₂ VR₂ := by
  rw [cutsetFlux_eq_of_isDivFree G hj hdisj₁ hcov₁ hL₁ hint₁,
    cutsetFlux_eq_of_isDivFree G hj hdisj₂ hcov₂ hL₂ hint₂]

/-- Non-vacuity witness on `Fin 2`: a two-vertex unit-rate conductance digraph with empty interior
is irreducible, has symmetric support, and has a single undirected bond. -/
theorem exists_two_vertex_conductanceDigraph :
    ∃ G : ConductanceDigraph (Fin 2),
      G.interior = ∅ ∧ G.IsIrreducible ∧ G.HasSymmetricSupport ∧ G.undirectedEdges.card = 1 := by
  let G : ConductanceDigraph (Fin 2) :=
    ⟨∅, Finset.univ, Finset.disjoint_empty_left _, Finset.empty_union _,
      fun x y ↦ if x = y then 0 else 1, fun x ↦ if_pos rfl⟩
  refine ⟨G, rfl, ?_, fun x y ↦ by fin_cases x <;> fin_cases y <;> simp [G], ?_⟩
  · refine ⟨⟨0, Finset.mem_univ 0⟩, fun _ hy ↦ absurd hy (Finset.notMem_empty _),
      fun _ _ _ hy ↦ absurd hy (Finset.notMem_empty _),
      fun _ hy _ _ ↦ absurd hy (Finset.notMem_empty _), fun x _ z _ ↦ ?_⟩
    fin_cases x <;> fin_cases z
    exacts [ConductanceDigraph.HasPosPath.refl G 0,
      ConductanceDigraph.HasPosPath.single (by simp [G]),
      ConductanceDigraph.HasPosPath.single (by simp [G]),
      ConductanceDigraph.HasPosPath.refl G 1]
  · rw [show G.undirectedEdges = {s(0, 1)} by
      ext e; induction e using Sym2.inductionOn with
      | hf x y => fin_cases x <;> fin_cases y <;> simp [G], Finset.card_singleton]

end CutsetFlux

end ProbabilityTheory
