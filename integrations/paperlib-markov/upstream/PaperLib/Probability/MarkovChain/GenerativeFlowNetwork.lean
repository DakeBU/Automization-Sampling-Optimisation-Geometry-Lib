/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use version-independent strong-induction case binders. -/
module

public import Mathlib.Algebra.BigOperators.Field
public import Mathlib.Analysis.SpecialFunctions.Log.Basic
public import Mathlib.Data.Fintype.BigOperators
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Data.Fintype.Card
import Mathlib.Data.Fintype.Sigma
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Ring

/-!
# Finite DAG Generative Flow Networks (GFlowNets)

This module develops the discrete probabilistic theory of finite directed acyclic graph (DAG)
Generative Flow Networks (GFlowNets) under standard Lean axioms. A GFlowNet equips a finite
topologically ordered state-action DAG with non-negative edge flows and terminal rewards satisfying
local flow conservation at every non-source state.

## Main declarations

- `ProbabilityTheory.DAGFlowNetwork`: a finite state-action DAG with a distinguished source state,
  a finite set of sink states, valid outgoing actions, transition map, and strict topological rank.
- `ProbabilityTheory.nodeFlow`, `ProbabilityTheory.inFlow`, `ProbabilityTheory.IsFlowConsistent`:
  total node flow, incoming edge flow, and local flow conservation.
- `ProbabilityTheory.nodeFlow_source_eq_sum_reward`: global flow conservation equating source flow
  with the total terminal reward.
- `ProbabilityTheory.forwardPolicy`, `ProbabilityTheory.backwardPolicy`,
  `ProbabilityTheory.visitProb`: flow-induced transition policies and state visitation probability
  defined by well-founded recursion on topological rank.
- `ProbabilityTheory.visitProb_mul_sourceFlow_eq_nodeFlow`,
  `ProbabilityTheory.visitProb_eq_nodeFlow_div_sourceFlow`,
  `ProbabilityTheory.visitProb_sink_eq_reward_div_sum`,
  `ProbabilityTheory.sum_visitProb_sinks_eq_one`: visitation-flow proportionality and terminal
  reward proportionality (Bengio et al., 2021).
- `ProbabilityTheory.CompleteTrajectory`, `ProbabilityTheory.trajForwardProb`,
  `ProbabilityTheory.trajBackwardProb`, `ProbabilityTheory.terminalProb`,
  `ProbabilityTheory.SatisfiesTrajectoryBalance`: complete source-to-sink trajectories and the
  trajectory balance condition (Malkin et al., 2022).
- `ProbabilityTheory.satisfiesTrajectoryBalance_of_isFlowConsistent`,
  `ProbabilityTheory.terminalProb_eq_reward_div_sum_of_trajBalance`: flow-induced trajectory
  balance and terminal reward proportionality from trajectory balance.
- `ProbabilityTheory.logTrajBalanceResidual`, `ProbabilityTheory.trajBalanceVarLoss`,
  `ProbabilityTheory.satisfiesTrajectoryBalance_iff_logTrajBalanceResidual_eq_log`,
  `ProbabilityTheory.trajBalanceVarLoss_eq_zero_iff`,
  `ProbabilityTheory.trajBalanceVarLoss_logResidual_eq_zero_iff`: logarithmic trajectory balance
  residual and variance-loss characterization.
- `ProbabilityTheory.diamondDAGFlowNetwork`: explicit non-bijective diamond DAG witness verifying
  flow consistency, visitation proportionality, and trajectory balance.
-/

open Finset

@[expose] public section

namespace ProbabilityTheory

universe u v

/-! ### Finite DAG Flow Networks -/

section Network

/-- A finite directed acyclic state-action flow network with a distinguished source state, a
finite set of sink states, valid outgoing actions at each state, a deterministic transition map,
and a topological `rank` strictly increasing along every valid transition. -/
structure DAGFlowNetwork (S : Type u) (A : Type v) [Fintype S] [DecidableEq S]
    [Fintype A] [DecidableEq A] where
  /-- The distinguished initial (source) state. -/
  source : S
  /-- The set of terminal (sink) states. -/
  sinks : Finset S
  /-- The finite set of valid actions available from each state. -/
  validActions : S → Finset A
  /-- The deterministic transition function induced by taking an action from a state. -/
  step : S → A → S
  /-- A topological ordering on states strictly increasing along valid transitions. -/
  rank : S → ℕ
  /-- Every valid transition strictly increases topological rank. -/
  rank_lt_step : ∀ s, ∀ a ∈ validActions s, rank s < rank (step s a)
  /-- No valid transition enters the source state. -/
  step_ne_source : ∀ s, ∀ a ∈ validActions s, step s a ≠ source
  /-- Sink states have no valid outgoing actions. -/
  validActions_sink : ∀ x ∈ sinks, validActions x = ∅

end Network

/-! ### Flow Assignments and Flow Conservation -/

section FlowConservation

variable {S : Type u} {A : Type v} [Fintype S] [DecidableEq S] [Fintype A] [DecidableEq A]

/-- The total outgoing flow at state `s`, given by its terminal reward plus the sum of edge flows
along all valid outgoing actions. -/
def nodeFlow (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) (s : S) : ℝ :=
  reward s + ∑ a ∈ G.validActions s, edgeFlow s a

/-- Unfolding lemma for `nodeFlow`. -/
theorem nodeFlow_def (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) :
    nodeFlow G edgeFlow reward = fun s => reward s + ∑ a ∈ G.validActions s, edgeFlow s a :=
  rfl

/-- Evaluation formula for `nodeFlow`. -/
@[simp]
theorem nodeFlow_apply (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) (s : S) :
    nodeFlow G edgeFlow reward s = reward s + ∑ a ∈ G.validActions s, edgeFlow s a :=
  rfl

/-- The total incoming edge flow into state `s` from all valid transitions entering `s`. -/
def inFlow (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (s : S) : ℝ :=
  ∑ s' : S, ∑ a ∈ G.validActions s', if G.step s' a = s then edgeFlow s' a else 0

/-- Unfolding lemma for `inFlow`. -/
theorem inFlow_def (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) :
    inFlow G edgeFlow = fun s =>
      ∑ s' : S, ∑ a ∈ G.validActions s', if G.step s' a = s then edgeFlow s' a else 0 :=
  rfl

/-- Evaluation formula for `inFlow`. -/
@[simp]
theorem inFlow_apply (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (s : S) :
    inFlow G edgeFlow s =
      ∑ s' : S, ∑ a ∈ G.validActions s', if G.step s' a = s then edgeFlow s' a else 0 :=
  rfl

/-- Local flow consistency for an edge-flow and reward assignment on `G`: all valid edge flows and
sink rewards are non-negative, non-sink rewards vanish, and incoming flow equals total outgoing node
flow at every non-source state. -/
def IsFlowConsistent (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) : Prop :=
  (∀ s, ∀ a ∈ G.validActions s, 0 ≤ edgeFlow s a) ∧
  (∀ x ∈ G.sinks, 0 ≤ reward x) ∧
  (∀ s, s ∉ G.sinks → reward s = 0) ∧
  (∀ s, s ≠ G.source → inFlow G edgeFlow s = nodeFlow G edgeFlow reward s)

/-- Unfolding lemma for `IsFlowConsistent`. -/
theorem isFlowConsistent_def (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) :
    IsFlowConsistent G edgeFlow reward =
      ((∀ s, ∀ a ∈ G.validActions s, 0 ≤ edgeFlow s a) ∧
       (∀ x ∈ G.sinks, 0 ≤ reward x) ∧
       (∀ s, s ∉ G.sinks → reward s = 0) ∧
       (∀ s, s ≠ G.source → inFlow G edgeFlow s = nodeFlow G edgeFlow reward s)) :=
  rfl

/-- Characterization of `IsFlowConsistent`. -/
@[simp]
theorem isFlowConsistent_iff {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} :
    IsFlowConsistent G edgeFlow reward ↔
      (∀ s, ∀ a ∈ G.validActions s, 0 ≤ edgeFlow s a) ∧
      (∀ x ∈ G.sinks, 0 ≤ reward x) ∧
      (∀ s, s ∉ G.sinks → reward s = 0) ∧
      (∀ s, s ≠ G.source → inFlow G edgeFlow s = nodeFlow G edgeFlow reward s) :=
  Iff.rfl

/-- The incoming flow at the source state is zero because no valid transition enters `G.source`. -/
theorem inFlow_source (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) :
    inFlow G edgeFlow G.source = 0 := by
  simp only [inFlow_apply]
  refine Finset.sum_eq_zero fun s' _ => Finset.sum_eq_zero fun a ha => ?_
  rw [ite_eq_right_iff.mpr fun h => (G.step_ne_source s' a ha h).elim]

/-- At any sink state `x ∈ G.sinks`, the total node flow equals the terminal reward `reward x`. -/
theorem nodeFlow_sink (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ)
    {x : S} (hx : x ∈ G.sinks) :
    nodeFlow G edgeFlow reward x = reward x := by
  simp [nodeFlow_apply, G.validActions_sink x hx]

/-- Under flow consistency, the reward function is non-negative at every state. -/
private theorem reward_nonneg_of_isFlowConsistent {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward) (s : S) :
    0 ≤ reward s := by
  by_cases hs : s ∈ G.sinks
  · exact h.2.1 s hs
  · rw [h.2.2.1 s hs]

/-- Under flow consistency, the total node flow is non-negative at every state. -/
theorem nodeFlow_nonneg_of_isFlowConsistent {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward) (s : S) :
    0 ≤ nodeFlow G edgeFlow reward s := by
  rw [nodeFlow_apply]
  exact add_nonneg (reward_nonneg_of_isFlowConsistent h s)
    (Finset.sum_nonneg fun a ha => h.1 s a ha)

/-- Under flow consistency, vanishing outgoing node flow at `s` forces every valid outgoing edge
flow from `s` to vanish. -/
private theorem edgeFlow_eq_zero_of_nodeFlow_eq_zero {G : DAGFlowNetwork S A}
    {edgeFlow : S → A → ℝ} {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward)
    {s : S} {a : A} (ha : a ∈ G.validActions s) (hs : nodeFlow G edgeFlow reward s = 0) :
    edgeFlow s a = 0 := by
  have hsum_nonneg : 0 ≤ ∑ b ∈ G.validActions s, edgeFlow s b :=
    Finset.sum_nonneg fun b hb => h.1 s b hb
  have hsum_zero : ∑ b ∈ G.validActions s, edgeFlow s b = 0 := by
    have hrew := reward_nonneg_of_isFlowConsistent h s
    rw [nodeFlow_apply] at hs
    linarith
  exact (Finset.sum_eq_zero_iff_of_nonneg (fun b hb => h.1 s b hb)).1 hsum_zero a ha

/-- Under flow consistency, vanishing node flow at `G.step s a` forces `edgeFlow s a = 0`. -/
private theorem edgeFlow_eq_zero_of_step_nodeFlow_eq_zero {G : DAGFlowNetwork S A}
    {edgeFlow : S → A → ℝ} {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward)
    {s : S} {a : A} (ha : a ∈ G.validActions s)
    (hstep : nodeFlow G edgeFlow reward (G.step s a) = 0) :
    edgeFlow s a = 0 := by
  have hin : inFlow G edgeFlow (G.step s a) = 0 := by
    rw [h.2.2.2 (G.step s a) (G.step_ne_source s a ha), hstep]
  rw [inFlow_apply] at hin
  have houter_nonneg : ∀ s' ∈ (Finset.univ : Finset S),
      0 ≤ ∑ b ∈ G.validActions s', if G.step s' b = G.step s a then edgeFlow s' b else 0 := by
    intro s' _
    refine Finset.sum_nonneg fun b hb => ?_
    split_ifs
    · exact h.1 s' b hb
    · exact le_rfl
  have hs_zero : (∑ b ∈ G.validActions s,
      if G.step s b = G.step s a then edgeFlow s b else 0) = 0 :=
    (Finset.sum_eq_zero_iff_of_nonneg houter_nonneg).1 hin s (Finset.mem_univ s)
  have hinner_nonneg : ∀ b ∈ G.validActions s,
      0 ≤ if G.step s b = G.step s a then edgeFlow s b else 0 := by
    intro b hb
    split_ifs
    · exact h.1 s b hb
    · exact le_rfl
  have ha_zero := (Finset.sum_eq_zero_iff_of_nonneg hinner_nonneg).1 hs_zero a ha
  simpa using ha_zero

/-- The sum of all incoming flows across the network equals the sum of all valid outgoing edge
flows. -/
private theorem sum_inFlow_eq_sum_edgeFlow (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) :
    ∑ t : S, inFlow G edgeFlow t = ∑ s' : S, ∑ a ∈ G.validActions s', edgeFlow s' a := by
  simp only [inFlow_apply]
  rw [Finset.sum_comm]
  refine Finset.sum_congr rfl fun s' _ => ?_
  rw [Finset.sum_comm]
  refine Finset.sum_congr rfl fun a _ => ?_
  simp

/-- **Global flow conservation**: under local flow consistency, the total flow leaving the source
state equals the sum of terminal rewards over all sink states. -/
theorem nodeFlow_source_eq_sum_reward {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward) :
    nodeFlow G edgeFlow reward G.source = ∑ x ∈ G.sinks, reward x := by
  have hsum_node :
      ∑ s : S, nodeFlow G edgeFlow reward s =
        (∑ s : S, reward s) + ∑ s : S, ∑ a ∈ G.validActions s, edgeFlow s a := by
    simp only [nodeFlow_apply]
    rw [Finset.sum_add_distrib]
  have hsum_in :
      ∑ t : S, inFlow G edgeFlow t =
        (∑ t : S, nodeFlow G edgeFlow reward t) - nodeFlow G edgeFlow reward G.source := by
    have hsplit_in := Finset.add_sum_erase Finset.univ (fun t => inFlow G edgeFlow t)
      (Finset.mem_univ G.source)
    have hsplit_node := Finset.add_sum_erase Finset.univ
      (fun t => nodeFlow G edgeFlow reward t) (Finset.mem_univ G.source)
    have herase :
        ∑ t ∈ Finset.univ.erase G.source, inFlow G edgeFlow t =
          ∑ t ∈ Finset.univ.erase G.source, nodeFlow G edgeFlow reward t := by
      refine Finset.sum_congr rfl fun t ht => ?_
      exact h.2.2.2 t (Finset.ne_of_mem_erase ht)
    rw [inFlow_source, zero_add] at hsplit_in
    linarith
  have hsum_rew : ∑ s : S, reward s = ∑ x ∈ G.sinks, reward x := by
    symm
    refine Finset.sum_subset (Finset.subset_univ G.sinks) fun s _ hs => ?_
    exact h.2.2.1 s hs
  have hswap := sum_inFlow_eq_sum_edgeFlow G edgeFlow
  linarith

end FlowConservation

/-! ### Forward Policy and State Visitation Probability -/

section ForwardPolicy

variable {S : Type u} {A : Type v} [Fintype S] [DecidableEq S] [Fintype A] [DecidableEq A]

/-- The forward transition policy induced by an edge flow and reward assignment:
`P_F(a | s) = edgeFlow s a / nodeFlow G edgeFlow reward s`. -/
noncomputable def forwardPolicy (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ)
    (s : S) (a : A) : ℝ :=
  edgeFlow s a / nodeFlow G edgeFlow reward s

/-- Unfolding lemma for `forwardPolicy`. -/
theorem forwardPolicy_def (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) :
    forwardPolicy G edgeFlow reward = fun s a =>
      edgeFlow s a / nodeFlow G edgeFlow reward s :=
  rfl

/-- Evaluation formula for `forwardPolicy`. -/
@[simp]
theorem forwardPolicy_apply (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ)
    (s : S) (a : A) :
    forwardPolicy G edgeFlow reward s a = edgeFlow s a / nodeFlow G edgeFlow reward s :=
  rfl

/-- The backward transition policy induced by an edge flow and reward assignment along edge
`(s, a)` entering `G.step s a`: `P_B(s, a | step s a) = edgeFlow s a / nodeFlow (step s a)`. -/
noncomputable def backwardPolicy (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ)
    (s : S) (a : A) : ℝ :=
  edgeFlow s a / nodeFlow G edgeFlow reward (G.step s a)

/-- Unfolding lemma for `backwardPolicy`. -/
theorem backwardPolicy_def (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) :
    backwardPolicy G edgeFlow reward = fun s a =>
      edgeFlow s a / nodeFlow G edgeFlow reward (G.step s a) :=
  rfl

/-- Evaluation formula for `backwardPolicy`. -/
@[simp]
theorem backwardPolicy_apply (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ)
    (s : S) (a : A) :
    backwardPolicy G edgeFlow reward s a =
      edgeFlow s a / nodeFlow G edgeFlow reward (G.step s a) :=
  rfl

/-- Under flow consistency, the forward policy is non-negative on every valid action. -/
theorem forwardPolicy_nonneg {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ} {reward : S → ℝ}
    (h : IsFlowConsistent G edgeFlow reward) {s : S} {a : A} (ha : a ∈ G.validActions s) :
    0 ≤ forwardPolicy G edgeFlow reward s a := by
  rw [forwardPolicy_apply]
  exact div_nonneg (h.1 s a ha) (nodeFlow_nonneg_of_isFlowConsistent h s)

/-- At any non-sink state with strictly positive node flow, the flow-induced forward policy sums
to `1` over all valid outgoing actions. -/
theorem sum_forwardPolicy_eq_one {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ} {reward : S → ℝ}
    (h : IsFlowConsistent G edgeFlow reward) {s : S} (hs : s ∉ G.sinks)
    (hpos : 0 < nodeFlow G edgeFlow reward s) :
    ∑ a ∈ G.validActions s, forwardPolicy G edgeFlow reward s a = 1 := by
  simp only [forwardPolicy_apply]
  rw [← Finset.sum_div]
  have hrew : reward s = 0 := h.2.2.1 s hs
  have hnf : nodeFlow G edgeFlow reward s = ∑ a ∈ G.validActions s, edgeFlow s a := by
    rw [nodeFlow_apply, hrew, zero_add]
  rw [← hnf, div_self (ne_of_gt hpos)]

/-- The state visitation probability under the flow-induced forward policy, defined by
well-founded recursion on topological rank `G.rank s`. -/
noncomputable def visitProb (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ)
    (s : S) : ℝ :=
  if s = G.source then 1
  else
    ∑ s' : S, ∑ a ∈ (G.validActions s').attach,
      if _h : G.step s' a.1 = s then
        forwardPolicy G edgeFlow reward s' a.1 * visitProb G edgeFlow reward s'
      else 0
termination_by G.rank s
decreasing_by
  have hlt := G.rank_lt_step s' a.1 a.2
  rw [_h] at hlt
  exact hlt

/-- The visitation probability of the source state is `1`. -/
@[simp]
theorem visitProb_source (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ) :
    visitProb G edgeFlow reward G.source = 1 := by
  rw [visitProb]
  simp

/-- Recursive characterization of `visitProb` at any non-source state `s ≠ G.source`. -/
theorem visitProb_of_ne_source (G : DAGFlowNetwork S A) (edgeFlow : S → A → ℝ) (reward : S → ℝ)
    {s : S} (hs : s ≠ G.source) :
    visitProb G edgeFlow reward s =
      ∑ s' : S, ∑ a ∈ G.validActions s',
        if G.step s' a = s then
          forwardPolicy G edgeFlow reward s' a * visitProb G edgeFlow reward s'
        else 0 := by
  rw [visitProb, ite_eq_right_iff.mpr fun h => (hs h).elim]
  refine Finset.sum_congr rfl fun s' _ => ?_
  have hattach := Finset.sum_attach (G.validActions s')
    (fun a => if G.step s' a = s then
      forwardPolicy G edgeFlow reward s' a * visitProb G edgeFlow reward s' else 0)
  simpa using hattach

/-- Under flow consistency, the state visitation probability is non-negative at every state. -/
theorem visitProb_nonneg {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ} {reward : S → ℝ}
    (h : IsFlowConsistent G edgeFlow reward) (s : S) :
    0 ≤ visitProb G edgeFlow reward s := by
  induction hn : G.rank s using Nat.strong_induction_on generalizing s with
  | _ n ih =>
    by_cases hs : s = G.source
    · rw [hs, visitProb_source]
      exact zero_le_one
    · rw [visitProb_of_ne_source G edgeFlow reward hs]
      refine Finset.sum_nonneg fun s' _ => Finset.sum_nonneg fun a ha => ?_
      split_ifs with hstep
      · refine mul_nonneg (forwardPolicy_nonneg h ha) ?_
        have hlt : G.rank s' < n := by
          rw [← hn, ← hstep]
          exact G.rank_lt_step s' a ha
        exact ih (G.rank s') hlt s' rfl
      · exact le_rfl

/-- **Visitation-flow proportionality (multiplicative form)**: under flow consistency, the product
of state visitation probability and total source flow equals the node flow at every state. -/
theorem visitProb_mul_sourceFlow_eq_nodeFlow {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward) (s : S) :
    visitProb G edgeFlow reward s * nodeFlow G edgeFlow reward G.source =
      nodeFlow G edgeFlow reward s := by
  induction hn : G.rank s using Nat.strong_induction_on generalizing s with
  | _ n ih =>
    by_cases hs : s = G.source
    · rw [hs, visitProb_source, one_mul]
    · rw [visitProb_of_ne_source G edgeFlow reward hs, Finset.sum_mul]
      have hterm :
          ∑ s' : S,
              (∑ a ∈ G.validActions s',
                if G.step s' a = s then
                  forwardPolicy G edgeFlow reward s' a * visitProb G edgeFlow reward s'
                else 0) * nodeFlow G edgeFlow reward G.source =
            inFlow G edgeFlow s := by
        rw [inFlow_apply]
        refine Finset.sum_congr rfl fun s' _ => ?_
        rw [Finset.sum_mul]
        refine Finset.sum_congr rfl fun a ha => ?_
        split_ifs with hstep
        · have hlt : G.rank s' < n := by
            rw [← hn, ← hstep]
            exact G.rank_lt_step s' a ha
          have ihs' := ih (G.rank s') hlt s' rfl
          rw [mul_assoc, ihs', forwardPolicy_apply]
          by_cases hnf : nodeFlow G edgeFlow reward s' = 0
          · have hef := edgeFlow_eq_zero_of_nodeFlow_eq_zero h ha hnf
            rw [hef, zero_div, zero_mul]
          · exact div_mul_cancel₀ _ hnf
        · rw [zero_mul]
      rw [hterm, h.2.2.2 s hs]

/-- **Visitation-flow proportionality**: under flow consistency and strictly positive source flow,
the state visitation probability equals the ratio of node flow to source flow. -/
theorem visitProb_eq_nodeFlow_div_sourceFlow {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward)
    (hpos : 0 < nodeFlow G edgeFlow reward G.source) (s : S) :
    visitProb G edgeFlow reward s =
      nodeFlow G edgeFlow reward s / nodeFlow G edgeFlow reward G.source := by
  rw [eq_div_iff (ne_of_gt hpos)]
  exact visitProb_mul_sourceFlow_eq_nodeFlow h s

/-- **Terminal reward proportionality (Bengio et al., 2021)**: under flow consistency and strictly
positive total terminal reward, the forward policy visits every sink `x ∈ G.sinks` with probability
proportional to its reward. -/
theorem visitProb_sink_eq_reward_div_sum {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward)
    (hpos : 0 < ∑ x' ∈ G.sinks, reward x') {x : S} (hx : x ∈ G.sinks) :
    visitProb G edgeFlow reward x = reward x / ∑ x' ∈ G.sinks, reward x' := by
  have hZ : nodeFlow G edgeFlow reward G.source = ∑ x' ∈ G.sinks, reward x' :=
    nodeFlow_source_eq_sum_reward h
  have hposZ : 0 < nodeFlow G edgeFlow reward G.source := by
    rw [hZ]
    exact hpos
  rw [visitProb_eq_nodeFlow_div_sourceFlow h hposZ x, nodeFlow_sink G edgeFlow reward hx, hZ]

/-- Under flow consistency and strictly positive total terminal reward, the visitation
probabilities over all sink states sum to `1`. -/
theorem sum_visitProb_sinks_eq_one {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward)
    (hpos : 0 < ∑ x' ∈ G.sinks, reward x') :
    ∑ x ∈ G.sinks, visitProb G edgeFlow reward x = 1 := by
  calc
    ∑ x ∈ G.sinks, visitProb G edgeFlow reward x
        = ∑ x ∈ G.sinks, reward x / ∑ x' ∈ G.sinks, reward x' :=
          Finset.sum_congr rfl fun x hx => visitProb_sink_eq_reward_div_sum h hpos hx
    _ = (∑ x ∈ G.sinks, reward x) / ∑ x' ∈ G.sinks, reward x' := by
          rw [← Finset.sum_div]
    _ = 1 := div_self (ne_of_gt hpos)

end ForwardPolicy

/-! ### Complete Trajectories and Trajectory Balance -/

section TrajectoryBalance

variable {S : Type u} {A : Type v} [Fintype S] [DecidableEq S] [Fintype A] [DecidableEq A]

/-- State reached by executing a list of actions sequentially starting from state `s`. -/
def followActions (G : DAGFlowNetwork S A) : S → List A → S
  | s, [] => s
  | s, a :: as => followActions G (G.step s a) as

/-- Evaluation of `followActions` on the empty action list. -/
@[simp]
theorem followActions_nil (G : DAGFlowNetwork S A) (s : S) :
    followActions G s [] = s :=
  rfl

/-- Evaluation of `followActions` on a non-empty action list. -/
@[simp]
theorem followActions_cons (G : DAGFlowNetwork S A) (s : S) (a : A) (as : List A) :
    followActions G s (a :: as) = followActions G (G.step s a) as :=
  rfl

/-- Predicate stating that every action in a list is valid from the current state along the
resulting path starting at `s`. -/
def AdmissiblePath (G : DAGFlowNetwork S A) : S → List A → Prop
  | _, [] => True
  | s, a :: as => a ∈ G.validActions s ∧ AdmissiblePath G (G.step s a) as

/-- Empty action lists are always admissible. -/
@[simp]
theorem admissiblePath_nil (G : DAGFlowNetwork S A) (s : S) :
    AdmissiblePath G s [] :=
  trivial

/-- Characterization of `AdmissiblePath` on a non-empty action list. -/
@[simp]
theorem admissiblePath_cons (G : DAGFlowNetwork S A) (s : S) (a : A) (as : List A) :
    AdmissiblePath G s (a :: as) ↔
      a ∈ G.validActions s ∧ AdmissiblePath G (G.step s a) as :=
  Iff.rfl

/-- Strict monotonicity of topological rank along prefixes of an admissible path. -/
private theorem rank_lt_rank_followActions_take {G : DAGFlowNetwork S A} {s : S} {as : List A}
    (hval : AdmissiblePath G s as) {i j : ℕ} (hij : i < j) (hj : j ≤ as.length) :
    G.rank (followActions G s (as.take i)) < G.rank (followActions G s (as.take j)) := by
  induction as generalizing s i j with
  | nil =>
    simp at hj
    omega
  | cons a as ih =>
    rcases hval with ⟨ha, hval'⟩
    cases i with
    | zero =>
      cases j with
      | zero => omega
      | succ j' =>
        simp only [List.take_zero, followActions_nil, List.take_succ_cons, followActions_cons]
        have hlt1 : G.rank s < G.rank (G.step s a) := G.rank_lt_step s a ha
        cases j' with
        | zero =>
          simpa using hlt1
        | succ j'' =>
          have hj'' : j'' + 1 ≤ as.length := by
            simp at hj
            omega
          have hlt2 := ih hval' (Nat.zero_lt_succ j'') hj''
          simp only [List.take_zero, followActions_nil] at hlt2
          exact lt_trans hlt1 hlt2
    | succ i' =>
      cases j with
      | zero => omega
      | succ j' =>
        simp only [List.take_succ_cons, followActions_cons]
        have hj' : j' ≤ as.length := by
          simp at hj
          omega
        exact ih hval' (Nat.lt_of_succ_lt_succ hij) hj'

/-- Every admissible action path in a finite DAG has length strictly less than `Fintype.card S`. -/
private theorem length_lt_card_of_admissiblePath {G : DAGFlowNetwork S A} {s : S} {as : List A}
    (hval : AdmissiblePath G s as) :
    as.length < Fintype.card S := by
  let visited : Fin (as.length + 1) → S := fun i => followActions G s (as.take i.1)
  have hinj : Function.Injective visited := by
    intro i j hij
    rcases lt_trichotomy i.1 j.1 with hlt | heq | hgt
    · have hr := rank_lt_rank_followActions_take hval hlt (Nat.le_of_lt_succ j.2)
      exact False.elim ((ne_of_lt hr) (congrArg G.rank hij))
    · exact Fin.ext heq
    · have hr := rank_lt_rank_followActions_take hval hgt (Nat.le_of_lt_succ i.2)
      exact False.elim ((ne_of_gt hr) (congrArg G.rank hij))
  have hcard : Fintype.card (Fin (as.length + 1)) ≤ Fintype.card S :=
    Fintype.card_le_of_injective visited hinj
  simpa using hcard

/-- A complete trajectory in `G` is an admissible action sequence starting at `G.source` and
terminating at a sink state in `G.sinks`. -/
@[ext]
structure CompleteTrajectory (G : DAGFlowNetwork S A) where
  /-- The sequence of actions taken along the trajectory. -/
  actions : List A
  /-- Every action in the sequence is valid from the current state. -/
  valid : AdmissiblePath G G.source actions
  /-- Executing the action sequence from `G.source` terminates in `G.sinks`. -/
  ends_in_sinks : followActions G G.source actions ∈ G.sinks

/-- The terminal sink state reached by a complete trajectory `τ`. -/
def CompleteTrajectory.sink {G : DAGFlowNetwork S A} (τ : CompleteTrajectory G) : S :=
  followActions G G.source τ.actions

/-- Unfolding lemma for `CompleteTrajectory.sink`. -/
theorem CompleteTrajectory.sink_def {G : DAGFlowNetwork S A} :
    (CompleteTrajectory.sink (G := G)) = fun τ => followActions G G.source τ.actions :=
  rfl

/-- Evaluation formula for `CompleteTrajectory.sink`. -/
@[simp]
theorem CompleteTrajectory.sink_apply {G : DAGFlowNetwork S A} (τ : CompleteTrajectory G) :
    τ.sink = followActions G G.source τ.actions :=
  rfl

/-- The terminal state of a complete trajectory belongs to `G.sinks`. -/
theorem CompleteTrajectory.sink_mem_sinks {G : DAGFlowNetwork S A} (τ : CompleteTrajectory G) :
    τ.sink ∈ G.sinks :=
  τ.ends_in_sinks

/-- The length of any complete trajectory is strictly smaller than the number of states. -/
theorem CompleteTrajectory.length_lt_card {G : DAGFlowNetwork S A} (τ : CompleteTrajectory G) :
    τ.actions.length < Fintype.card S :=
  length_lt_card_of_admissiblePath τ.valid

/-- Decidable equality on complete trajectories inherited from action lists. -/
instance instDecidableEqCompleteTrajectory (G : DAGFlowNetwork S A) :
    DecidableEq (CompleteTrajectory G) := fun τ₁ τ₂ =>
  decidable_of_iff (τ₁.actions = τ₂.actions)
    ⟨fun h => CompleteTrajectory.ext h, fun h => congrArg CompleteTrajectory.actions h⟩

/-- The type of complete trajectories in a finite DAG is finite. -/
noncomputable instance instFintypeCompleteTrajectory (G : DAGFlowNetwork S A) :
    Fintype (CompleteTrajectory G) := by
  let enc : CompleteTrajectory G → (Fin (Fintype.card S) → Option A) :=
    fun τ i => τ.actions[i.1]?
  have hinj : Function.Injective enc := by
    intro τ₁ τ₂ h
    have hget : ∀ n : ℕ, τ₁.actions[n]? = τ₂.actions[n]? := by
      intro n
      by_cases hn : n < Fintype.card S
      · exact congrFun h ⟨n, hn⟩
      · have h1 : τ₁.actions.length ≤ n :=
        le_of_lt (lt_of_lt_of_le τ₁.length_lt_card (not_lt.mp hn))
        have h2 : τ₂.actions.length ≤ n :=
          le_of_lt (lt_of_lt_of_le τ₂.length_lt_card (not_lt.mp hn))
        rw [List.getElem?_eq_none_iff.mpr h1, List.getElem?_eq_none_iff.mpr h2]
    exact CompleteTrajectory.ext (List.ext_getElem? hget)
  have : Finite (CompleteTrajectory G) := Finite.of_injective enc hinj
  exact Fintype.ofFinite (CompleteTrajectory G)

/-- Product of an edge weight function `w : S → A → ℝ` along an action sequence starting at `s`. -/
def pathProd (G : DAGFlowNetwork S A) (w : S → A → ℝ) : S → List A → ℝ
  | _, [] => 1
  | s, a :: as => w s a * pathProd G w (G.step s a) as

/-- Evaluation of `pathProd` on the empty action list. -/
@[simp]
theorem pathProd_nil (G : DAGFlowNetwork S A) (w : S → A → ℝ) (s : S) :
    pathProd G w s [] = 1 :=
  rfl

/-- Evaluation of `pathProd` on a non-empty action list. -/
@[simp]
theorem pathProd_cons (G : DAGFlowNetwork S A) (w : S → A → ℝ) (s : S) (a : A) (as : List A) :
    pathProd G w s (a :: as) = w s a * pathProd G w (G.step s a) as :=
  rfl

/-- Sum of logarithms of an edge weight function `w : S → A → ℝ` along an action sequence starting
at `s`. -/
noncomputable def pathLogSum (G : DAGFlowNetwork S A) (w : S → A → ℝ) : S → List A → ℝ
  | _, [] => 0
  | s, a :: as => Real.log (w s a) + pathLogSum G w (G.step s a) as

/-- Evaluation of `pathLogSum` on the empty action list. -/
@[simp]
theorem pathLogSum_nil (G : DAGFlowNetwork S A) (w : S → A → ℝ) (s : S) :
    pathLogSum G w s [] = 0 :=
  rfl

/-- Evaluation of `pathLogSum` on a non-empty action list. -/
@[simp]
theorem pathLogSum_cons (G : DAGFlowNetwork S A) (w : S → A → ℝ) (s : S) (a : A) (as : List A) :
    pathLogSum G w s (a :: as) = Real.log (w s a) + pathLogSum G w (G.step s a) as :=
  rfl

/-- Positivity of `pathProd` along an admissible path when `w` is positive on all valid edges. -/
private theorem pathProd_pos_of_pos {G : DAGFlowNetwork S A} {w : S → A → ℝ}
    (hw : ∀ s, ∀ a ∈ G.validActions s, 0 < w s a) {s : S} {as : List A}
    (hval : AdmissiblePath G s as) :
    0 < pathProd G w s as := by
  induction as generalizing s with
  | nil => exact zero_lt_one
  | cons a as ih =>
    rcases hval with ⟨ha, hval'⟩
    exact mul_pos (hw s a ha) (ih hval')

/-- Logarithm of `pathProd` equals `pathLogSum` for strictly positive edge weights on valid
transitions. -/
private theorem log_pathProd_eq_pathLogSum {G : DAGFlowNetwork S A} {w : S → A → ℝ}
    (hw : ∀ s, ∀ a ∈ G.validActions s, 0 < w s a) {s : S} {as : List A}
    (hval : AdmissiblePath G s as) :
    Real.log (pathProd G w s as) = pathLogSum G w s as := by
  induction as generalizing s with
  | nil => simp
  | cons a as ih =>
    rcases hval with ⟨ha, hval'⟩
    rw [pathProd_cons, pathLogSum_cons,
      Real.log_mul (ne_of_gt (hw s a ha)) (ne_of_gt (pathProd_pos_of_pos hw hval')), ih hval']

/-- Forward trajectory probability `P_F(τ) = ∏_{(s,a) ∈ τ} P_F(s, a)`. -/
def trajForwardProb (G : DAGFlowNetwork S A) (P_F : S → A → ℝ) (τ : CompleteTrajectory G) : ℝ :=
  pathProd G P_F G.source τ.actions

/-- Unfolding lemma for `trajForwardProb`. -/
theorem trajForwardProb_def (G : DAGFlowNetwork S A) (P_F : S → A → ℝ) :
    trajForwardProb G P_F = fun τ => pathProd G P_F G.source τ.actions :=
  rfl

/-- Evaluation formula for `trajForwardProb`. -/
@[simp]
theorem trajForwardProb_apply (G : DAGFlowNetwork S A) (P_F : S → A → ℝ)
    (τ : CompleteTrajectory G) :
    trajForwardProb G P_F τ = pathProd G P_F G.source τ.actions :=
  rfl

/-- Backward trajectory probability `P_B(τ | τ.sink) = ∏_{(s,a) ∈ τ} P_B(s, a)`. -/
def trajBackwardProb (G : DAGFlowNetwork S A) (P_B : S → A → ℝ) (τ : CompleteTrajectory G) : ℝ :=
  pathProd G P_B G.source τ.actions

/-- Unfolding lemma for `trajBackwardProb`. -/
theorem trajBackwardProb_def (G : DAGFlowNetwork S A) (P_B : S → A → ℝ) :
    trajBackwardProb G P_B = fun τ => pathProd G P_B G.source τ.actions :=
  rfl

/-- Evaluation formula for `trajBackwardProb`. -/
@[simp]
theorem trajBackwardProb_apply (G : DAGFlowNetwork S A) (P_B : S → A → ℝ)
    (τ : CompleteTrajectory G) :
    trajBackwardProb G P_B τ = pathProd G P_B G.source τ.actions :=
  rfl

/-- Sum of log forward transition probabilities along `τ`. -/
noncomputable def sumLogForward (G : DAGFlowNetwork S A) (P_F : S → A → ℝ)
    (τ : CompleteTrajectory G) : ℝ :=
  pathLogSum G P_F G.source τ.actions

/-- Unfolding lemma for `sumLogForward`. -/
theorem sumLogForward_def (G : DAGFlowNetwork S A) (P_F : S → A → ℝ) :
    sumLogForward G P_F = fun τ => pathLogSum G P_F G.source τ.actions :=
  rfl

/-- Evaluation formula for `sumLogForward`. -/
@[simp]
theorem sumLogForward_apply (G : DAGFlowNetwork S A) (P_F : S → A → ℝ)
    (τ : CompleteTrajectory G) :
    sumLogForward G P_F τ = pathLogSum G P_F G.source τ.actions :=
  rfl

/-- Sum of log backward transition probabilities along `τ`. -/
noncomputable def sumLogBackward (G : DAGFlowNetwork S A) (P_B : S → A → ℝ)
    (τ : CompleteTrajectory G) : ℝ :=
  pathLogSum G P_B G.source τ.actions

/-- Unfolding lemma for `sumLogBackward`. -/
theorem sumLogBackward_def (G : DAGFlowNetwork S A) (P_B : S → A → ℝ) :
    sumLogBackward G P_B = fun τ => pathLogSum G P_B G.source τ.actions :=
  rfl

/-- Evaluation formula for `sumLogBackward`. -/
@[simp]
theorem sumLogBackward_apply (G : DAGFlowNetwork S A) (P_B : S → A → ℝ)
    (τ : CompleteTrajectory G) :
    sumLogBackward G P_B τ = pathLogSum G P_B G.source τ.actions :=
  rfl

/-- Terminal sampling probability of state `x` under forward policy `P_F`, computed by summing
`trajForwardProb G P_F τ` over all complete trajectories terminating at `x`. -/
noncomputable def terminalProb (G : DAGFlowNetwork S A) (P_F : S → A → ℝ) (x : S) : ℝ :=
  ∑ τ : CompleteTrajectory G, if τ.sink = x then trajForwardProb G P_F τ else 0

/-- Unfolding lemma for `terminalProb`. -/
theorem terminalProb_def (G : DAGFlowNetwork S A) (P_F : S → A → ℝ) :
    terminalProb G P_F = fun x =>
      ∑ τ : CompleteTrajectory G, if τ.sink = x then trajForwardProb G P_F τ else 0 :=
  rfl

/-- Evaluation formula for `terminalProb`. -/
@[simp]
theorem terminalProb_apply (G : DAGFlowNetwork S A) (P_F : S → A → ℝ) (x : S) :
    terminalProb G P_F x =
      ∑ τ : CompleteTrajectory G, if τ.sink = x then trajForwardProb G P_F τ else 0 :=
  rfl

/-- The Trajectory Balance condition (Malkin et al., 2022): for every complete trajectory `τ`,
`Z * P_F(τ) = R(τ.sink) * P_B(τ)`. -/
def SatisfiesTrajectoryBalance (G : DAGFlowNetwork S A) (reward : S → ℝ) (Z : ℝ)
    (P_F P_B : S → A → ℝ) : Prop :=
  ∀ τ : CompleteTrajectory G,
    Z * trajForwardProb G P_F τ = reward τ.sink * trajBackwardProb G P_B τ

/-- Unfolding lemma for `SatisfiesTrajectoryBalance`. -/
theorem satisfiesTrajectoryBalance_def (G : DAGFlowNetwork S A) (reward : S → ℝ) (Z : ℝ)
    (P_F P_B : S → A → ℝ) :
    SatisfiesTrajectoryBalance G reward Z P_F P_B =
      (∀ τ : CompleteTrajectory G,
        Z * trajForwardProb G P_F τ = reward τ.sink * trajBackwardProb G P_B τ) :=
  rfl

/-- Characterization of `SatisfiesTrajectoryBalance`. -/
@[simp]
theorem satisfiesTrajectoryBalance_iff {G : DAGFlowNetwork S A} {reward : S → ℝ} {Z : ℝ}
    {P_F P_B : S → A → ℝ} :
    SatisfiesTrajectoryBalance G reward Z P_F P_B ↔
      ∀ τ : CompleteTrajectory G,
        Z * trajForwardProb G P_F τ = reward τ.sink * trajBackwardProb G P_B τ :=
  Iff.rfl

/-- Telescoping flow-balance identity along any admissible action sequence under flow
consistency. -/
private theorem nodeFlow_mul_pathProd_forward_eq {G : DAGFlowNetwork S A} {edgeFlow : S → A → ℝ}
    {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward) {s : S} {as : List A}
    (hval : AdmissiblePath G s as) :
    nodeFlow G edgeFlow reward s * pathProd G (forwardPolicy G edgeFlow reward) s as =
      nodeFlow G edgeFlow reward (followActions G s as) *
        pathProd G (backwardPolicy G edgeFlow reward) s as := by
  induction as generalizing s with
  | nil => simp
  | cons a as ih =>
    rcases hval with ⟨ha, hval'⟩
    simp only [pathProd_cons, followActions_cons]
    have hlhs :
        nodeFlow G edgeFlow reward s * forwardPolicy G edgeFlow reward s a = edgeFlow s a := by
      rw [forwardPolicy_apply]
      by_cases hnf : nodeFlow G edgeFlow reward s = 0
      · rw [edgeFlow_eq_zero_of_nodeFlow_eq_zero h ha hnf, zero_div, mul_zero]
      · exact mul_div_cancel₀ _ hnf
    have hrhs :
        backwardPolicy G edgeFlow reward s a * nodeFlow G edgeFlow reward (G.step s a) =
          edgeFlow s a := by
      rw [backwardPolicy_apply]
      by_cases hnf : nodeFlow G edgeFlow reward (G.step s a) = 0
      · rw [edgeFlow_eq_zero_of_step_nodeFlow_eq_zero h ha hnf, zero_div, zero_mul]
      · exact div_mul_cancel₀ _ hnf
    have ih' := ih hval'
    calc
      nodeFlow G edgeFlow reward s *
          (forwardPolicy G edgeFlow reward s a *
            pathProd G (forwardPolicy G edgeFlow reward) (G.step s a) as)
          = (nodeFlow G edgeFlow reward s * forwardPolicy G edgeFlow reward s a) *
              pathProd G (forwardPolicy G edgeFlow reward) (G.step s a) as := by ring
      _ = edgeFlow s a * pathProd G (forwardPolicy G edgeFlow reward) (G.step s a) as := by
            rw [hlhs]
      _ = (backwardPolicy G edgeFlow reward s a * nodeFlow G edgeFlow reward (G.step s a)) *
            pathProd G (forwardPolicy G edgeFlow reward) (G.step s a) as := by
            rw [hrhs]
      _ = backwardPolicy G edgeFlow reward s a *
            (nodeFlow G edgeFlow reward (G.step s a) *
              pathProd G (forwardPolicy G edgeFlow reward) (G.step s a) as) := by ring
      _ = backwardPolicy G edgeFlow reward s a *
            (nodeFlow G edgeFlow reward (followActions G (G.step s a) as) *
              pathProd G (backwardPolicy G edgeFlow reward) (G.step s a) as) := by
            rw [ih']
      _ = nodeFlow G edgeFlow reward (followActions G (G.step s a) as) *
            (backwardPolicy G edgeFlow reward s a *
              pathProd G (backwardPolicy G edgeFlow reward) (G.step s a) as) := by ring

/-- Every flow-consistent edge flow induces forward and backward policies satisfying Trajectory
Balance with partition function `Z = nodeFlow G edgeFlow reward G.source`. -/
theorem satisfiesTrajectoryBalance_of_isFlowConsistent {G : DAGFlowNetwork S A}
    {edgeFlow : S → A → ℝ} {reward : S → ℝ} (h : IsFlowConsistent G edgeFlow reward) :
    SatisfiesTrajectoryBalance G reward (nodeFlow G edgeFlow reward G.source)
      (forwardPolicy G edgeFlow reward) (backwardPolicy G edgeFlow reward) := by
  intro τ
  have htel := nodeFlow_mul_pathProd_forward_eq h τ.valid
  rw [trajForwardProb_apply, trajBackwardProb_apply, CompleteTrajectory.sink_apply,
    ← nodeFlow_sink G edgeFlow reward τ.ends_in_sinks]
  exact htel

/-- **Trajectory balance terminal marginal (fixed `Z`)**: if `Z > 0`, `P_B` defines a normalized
backward trajectory distribution at each sink, and `(Z, P_F, P_B)` satisfies trajectory balance,
then `terminalProb G P_F x = reward x / Z` for every sink `x ∈ G.sinks`. -/
theorem terminalProb_eq_reward_div_Z_of_trajBalance {G : DAGFlowNetwork S A} {reward : S → ℝ}
    {Z : ℝ} {P_F P_B : S → A → ℝ} (hZ : 0 < Z)
    (hPB_norm : ∀ x ∈ G.sinks,
      (∑ τ : CompleteTrajectory G, if τ.sink = x then trajBackwardProb G P_B τ else 0) = 1)
    (hTB : SatisfiesTrajectoryBalance G reward Z P_F P_B) {x : S} (hx : x ∈ G.sinks) :
    terminalProb G P_F x = reward x / Z := by
  rw [eq_div_iff (ne_of_gt hZ), mul_comm, terminalProb_apply, Finset.mul_sum]
  calc
    ∑ τ : CompleteTrajectory G,
        Z * (if τ.sink = x then trajForwardProb G P_F τ else 0)
        = ∑ τ : CompleteTrajectory G,
            if τ.sink = x then reward x * trajBackwardProb G P_B τ else 0 := by
          refine Finset.sum_congr rfl fun τ _ => ?_
          split_ifs with hsink
          · rw [hTB τ, hsink]
          · rw [mul_zero]
    _ = reward x *
          ∑ τ : CompleteTrajectory G, if τ.sink = x then trajBackwardProb G P_B τ else 0 := by
          rw [Finset.mul_sum]
          refine Finset.sum_congr rfl fun τ _ => ?_
          split_ifs <;> simp
    _ = reward x := by rw [hPB_norm x hx, mul_one]

/-- Under normalized forward and backward trajectory probabilities and trajectory balance with
`Z > 0`, the partition function `Z` equals the sum of terminal rewards over all sinks. -/
theorem partition_eq_sum_reward_of_trajBalance {G : DAGFlowNetwork S A} {reward : S → ℝ}
    {Z : ℝ} {P_F P_B : S → A → ℝ} (hZ : 0 < Z)
    (hPF_norm : ∑ τ : CompleteTrajectory G, trajForwardProb G P_F τ = 1)
    (hPB_norm : ∀ x ∈ G.sinks,
      (∑ τ : CompleteTrajectory G, if τ.sink = x then trajBackwardProb G P_B τ else 0) = 1)
    (hTB : SatisfiesTrajectoryBalance G reward Z P_F P_B) :
    Z = ∑ x ∈ G.sinks, reward x := by
  have hsum_term : ∑ x ∈ G.sinks, terminalProb G P_F x = 1 := by
    simp only [terminalProb_apply]
    rw [Finset.sum_comm]
    have hinner : ∀ τ : CompleteTrajectory G,
        (∑ x ∈ G.sinks, if τ.sink = x then trajForwardProb G P_F τ else 0) =
          trajForwardProb G P_F τ := fun τ => by
      rw [Finset.sum_ite_eq_of_mem _ _ _ τ.sink_mem_sinks]
    simp_rw [hinner]
    exact hPF_norm
  have hsum_rew : ∑ x ∈ G.sinks, terminalProb G P_F x = (∑ x ∈ G.sinks, reward x) / Z := by
    calc
      ∑ x ∈ G.sinks, terminalProb G P_F x
          = ∑ x ∈ G.sinks, reward x / Z :=
            Finset.sum_congr rfl fun x hx =>
              terminalProb_eq_reward_div_Z_of_trajBalance hZ hPB_norm hTB hx
      _ = (∑ x ∈ G.sinks, reward x) / Z := by rw [← Finset.sum_div]
  have hdiv : (∑ x ∈ G.sinks, reward x) / Z = 1 := by
    rw [← hsum_rew, hsum_term]
  exact ((div_eq_one_iff_eq (ne_of_gt hZ)).1 hdiv).symm

/-- **Trajectory balance proportionality (Malkin et al., 2022)**: under normalized forward and
backward trajectory probabilities and trajectory balance with `Z > 0`, the terminal distribution
satisfies `terminalProb G P_F x = reward x / ∑ x' ∈ G.sinks, reward x'` for every sink `x`. -/
theorem terminalProb_eq_reward_div_sum_of_trajBalance {G : DAGFlowNetwork S A} {reward : S → ℝ}
    {Z : ℝ} {P_F P_B : S → A → ℝ} (hZ : 0 < Z)
    (hPF_norm : ∑ τ : CompleteTrajectory G, trajForwardProb G P_F τ = 1)
    (hPB_norm : ∀ x ∈ G.sinks,
      (∑ τ : CompleteTrajectory G, if τ.sink = x then trajBackwardProb G P_B τ else 0) = 1)
    (hTB : SatisfiesTrajectoryBalance G reward Z P_F P_B) {x : S} (hx : x ∈ G.sinks) :
    terminalProb G P_F x = reward x / ∑ x' ∈ G.sinks, reward x' := by
  rw [terminalProb_eq_reward_div_Z_of_trajBalance hZ hPB_norm hTB hx,
    partition_eq_sum_reward_of_trajBalance hZ hPF_norm hPB_norm hTB]

/-! ### Log-Trajectory Balance Residual and Variance Loss -/

/-- The logarithmic trajectory balance residual
`log R(τ.sink) + ∑ log P_B - ∑ log P_F` along a complete trajectory `τ`. -/
noncomputable def logTrajBalanceResidual (G : DAGFlowNetwork S A) (reward : S → ℝ)
    (P_F P_B : S → A → ℝ) (τ : CompleteTrajectory G) : ℝ :=
  Real.log (reward τ.sink) + sumLogBackward G P_B τ - sumLogForward G P_F τ

/-- Unfolding lemma for `logTrajBalanceResidual`. -/
theorem logTrajBalanceResidual_def (G : DAGFlowNetwork S A) (reward : S → ℝ)
    (P_F P_B : S → A → ℝ) :
    logTrajBalanceResidual G reward P_F P_B = fun τ =>
      Real.log (reward τ.sink) + sumLogBackward G P_B τ - sumLogForward G P_F τ :=
  rfl

/-- Evaluation formula for `logTrajBalanceResidual`. -/
@[simp]
theorem logTrajBalanceResidual_apply (G : DAGFlowNetwork S A) (reward : S → ℝ)
    (P_F P_B : S → A → ℝ) (τ : CompleteTrajectory G) :
    logTrajBalanceResidual G reward P_F P_B τ =
      Real.log (reward τ.sink) + sumLogBackward G P_B τ - sumLogForward G P_F τ :=
  rfl

/-- Under strict positivity of `Z`, sink rewards, `P_F`, and `P_B`, trajectory balance holds if and
only if the logarithmic residual equals `Real.log Z` on every complete trajectory. -/
theorem satisfiesTrajectoryBalance_iff_logTrajBalanceResidual_eq_log {G : DAGFlowNetwork S A}
    {reward : S → ℝ} {Z : ℝ} {P_F P_B : S → A → ℝ} (hZ : 0 < Z)
    (hR : ∀ x ∈ G.sinks, 0 < reward x)
    (hPF : ∀ s, ∀ a ∈ G.validActions s, 0 < P_F s a)
    (hPB : ∀ s, ∀ a ∈ G.validActions s, 0 < P_B s a) :
    SatisfiesTrajectoryBalance G reward Z P_F P_B ↔
      ∀ τ : CompleteTrajectory G, logTrajBalanceResidual G reward P_F P_B τ = Real.log Z := by
  constructor
  · intro hTB τ
    have hPF_pos : 0 < trajForwardProb G P_F τ := pathProd_pos_of_pos hPF τ.valid
    have hPB_pos : 0 < trajBackwardProb G P_B τ := pathProd_pos_of_pos hPB τ.valid
    have hR_pos : 0 < reward τ.sink := hR τ.sink τ.sink_mem_sinks
    have hlog := congrArg Real.log (hTB τ)
    rw [Real.log_mul (ne_of_gt hZ) (ne_of_gt hPF_pos),
      Real.log_mul (ne_of_gt hR_pos) (ne_of_gt hPB_pos),
      trajForwardProb_apply, trajBackwardProb_apply,
      log_pathProd_eq_pathLogSum hPF τ.valid, log_pathProd_eq_pathLogSum hPB τ.valid] at hlog
    rw [logTrajBalanceResidual_apply, sumLogBackward_apply, sumLogForward_apply]
    linarith
  · intro hlog τ
    have hPF_pos : 0 < trajForwardProb G P_F τ := pathProd_pos_of_pos hPF τ.valid
    have hPB_pos : 0 < trajBackwardProb G P_B τ := pathProd_pos_of_pos hPB τ.valid
    have hR_pos : 0 < reward τ.sink := hR τ.sink τ.sink_mem_sinks
    have hres := hlog τ
    rw [logTrajBalanceResidual_apply, sumLogBackward_apply, sumLogForward_apply] at hres
    have heq_log :
        Real.log (Z * trajForwardProb G P_F τ) =
          Real.log (reward τ.sink * trajBackwardProb G P_B τ) := by
      rw [Real.log_mul (ne_of_gt hZ) (ne_of_gt hPF_pos),
        Real.log_mul (ne_of_gt hR_pos) (ne_of_gt hPB_pos),
        trajForwardProb_apply, trajBackwardProb_apply,
        log_pathProd_eq_pathLogSum hPF τ.valid, log_pathProd_eq_pathLogSum hPB τ.valid]
      linarith
    exact Real.log_injOn_pos (mul_pos hZ hPF_pos) (mul_pos hR_pos hPB_pos) heq_log

/-- Under strict positivity of `Z`, sink rewards, `P_F`, and `P_B`, trajectory balance implies that
the logarithmic trajectory balance residual is constantly `Real.log Z`. -/
theorem logTrajBalanceResidual_eq_log_of_trajBalance {G : DAGFlowNetwork S A}
    {reward : S → ℝ} {Z : ℝ} {P_F P_B : S → A → ℝ} (hZ : 0 < Z)
    (hR : ∀ x ∈ G.sinks, 0 < reward x)
    (hPF : ∀ s, ∀ a ∈ G.validActions s, 0 < P_F s a)
    (hPB : ∀ s, ∀ a ∈ G.validActions s, 0 < P_B s a)
    (hTB : SatisfiesTrajectoryBalance G reward Z P_F P_B) (τ : CompleteTrajectory G) :
    logTrajBalanceResidual G reward P_F P_B τ = Real.log Z :=
  (satisfiesTrajectoryBalance_iff_logTrajBalanceResidual_eq_log hZ hR hPF hPB).1 hTB τ

/-- The weighted variance loss `∑ τ, w τ * (L τ - ∑ τ', w τ' * L τ') ^ 2` of a real-valued
trajectory functional `L` with respect to weights `w`. -/
def trajBalanceVarLoss {ι : Type*} [Fintype ι] (w : ι → ℝ) (L : ι → ℝ) : ℝ :=
  ∑ τ : ι, w τ * (L τ - ∑ τ' : ι, w τ' * L τ') ^ 2

/-- Unfolding lemma for `trajBalanceVarLoss`. -/
theorem trajBalanceVarLoss_def {ι : Type*} [Fintype ι] (w : ι → ℝ) :
    trajBalanceVarLoss w = fun L => ∑ τ : ι, w τ * (L τ - ∑ τ' : ι, w τ' * L τ') ^ 2 :=
  rfl

/-- Evaluation formula for `trajBalanceVarLoss`. -/
@[simp]
theorem trajBalanceVarLoss_apply {ι : Type*} [Fintype ι] (w : ι → ℝ) (L : ι → ℝ) :
    trajBalanceVarLoss w L = ∑ τ : ι, w τ * (L τ - ∑ τ' : ι, w τ' * L τ') ^ 2 :=
  rfl

/-- For non-negative weights `w`, the variance loss `trajBalanceVarLoss w L` is non-negative. -/
theorem trajBalanceVarLoss_nonneg {ι : Type*} [Fintype ι] {w : ι → ℝ} (hw : ∀ τ, 0 ≤ w τ)
    (L : ι → ℝ) :
    0 ≤ trajBalanceVarLoss w L := by
  rw [trajBalanceVarLoss_apply]
  exact Finset.sum_nonneg fun τ _ => mul_nonneg (hw τ) (sq_nonneg _)

/-- For strictly positive probability weights `w`, the variance loss vanishes if and only if `L` is
constant across all trajectories. -/
theorem trajBalanceVarLoss_eq_zero_iff {ι : Type*} [Fintype ι] {w : ι → ℝ}
    (hw_pos : ∀ τ, 0 < w τ) (hw_sum : ∑ τ : ι, w τ = 1) (L : ι → ℝ) :
    trajBalanceVarLoss w L = 0 ↔ ∃ c : ℝ, ∀ τ : ι, L τ = c := by
  constructor
  · intro hzero
    refine ⟨∑ τ' : ι, w τ' * L τ', fun τ => ?_⟩
    rw [trajBalanceVarLoss_apply] at hzero
    have hterm : w τ * (L τ - ∑ τ' : ι, w τ' * L τ') ^ 2 = 0 :=
      (Finset.sum_eq_zero_iff_of_nonneg fun τ' _ =>
        mul_nonneg (le_of_lt (hw_pos τ')) (sq_nonneg _)).1 hzero τ (Finset.mem_univ τ)
    have hsq : (L τ - ∑ τ' : ι, w τ' * L τ') ^ 2 = 0 :=
      (mul_eq_zero.1 hterm).resolve_left (ne_of_gt (hw_pos τ))
    exact sub_eq_zero.1 (sq_eq_zero_iff.1 hsq)
  · rintro ⟨c, hc⟩
    rw [trajBalanceVarLoss_apply]
    have hmean : ∑ τ' : ι, w τ' * L τ' = c := by
      calc
        ∑ τ' : ι, w τ' * L τ' = ∑ τ' : ι, w τ' * c :=
          Finset.sum_congr rfl fun τ' _ => by rw [hc τ']
        _ = (∑ τ' : ι, w τ') * c := by rw [← Finset.sum_mul]
        _ = c := by rw [hw_sum, one_mul]
    rw [hmean]
    refine Finset.sum_eq_zero fun τ _ => ?_
    rw [hc τ, sub_self, zero_pow two_ne_zero, mul_zero]

/-- **Log-variance trajectory balance characterization**: for strictly positive sink rewards,
policies, and trajectory weights `w` summing to `1`, the variance loss of `logTrajBalanceResidual`
vanishes if and only if trajectory balance holds with partition function
`Z = Real.exp (∑ τ, w τ * logTrajBalanceResidual G reward P_F P_B τ)`. -/
theorem trajBalanceVarLoss_logResidual_eq_zero_iff {G : DAGFlowNetwork S A} {reward : S → ℝ}
    {P_F P_B : S → A → ℝ} (hR : ∀ x ∈ G.sinks, 0 < reward x)
    (hPF : ∀ s, ∀ a ∈ G.validActions s, 0 < P_F s a)
    (hPB : ∀ s, ∀ a ∈ G.validActions s, 0 < P_B s a)
    {w : CompleteTrajectory G → ℝ} (hw_pos : ∀ τ, 0 < w τ)
    (hw_sum : ∑ τ : CompleteTrajectory G, w τ = 1) :
    trajBalanceVarLoss w (logTrajBalanceResidual G reward P_F P_B) = 0 ↔
      SatisfiesTrajectoryBalance G reward
        (Real.exp (∑ τ : CompleteTrajectory G, w τ * logTrajBalanceResidual G reward P_F P_B τ))
        P_F P_B := by
  let L := logTrajBalanceResidual G reward P_F P_B
  let μ := ∑ τ : CompleteTrajectory G, w τ * L τ
  have hZ_pos : 0 < Real.exp μ := Real.exp_pos μ
  rw [satisfiesTrajectoryBalance_iff_logTrajBalanceResidual_eq_log hZ_pos hR hPF hPB,
    Real.log_exp]
  constructor
  · intro hzero
    rcases (trajBalanceVarLoss_eq_zero_iff hw_pos hw_sum L).1 hzero with ⟨c, hc⟩
    have hμ : μ = c := by
      dsimp only [μ]
      calc
        ∑ τ : CompleteTrajectory G, w τ * L τ = ∑ τ : CompleteTrajectory G, w τ * c :=
          Finset.sum_congr rfl fun τ _ => by rw [hc τ]
        _ = (∑ τ : CompleteTrajectory G, w τ) * c := by rw [← Finset.sum_mul]
        _ = c := by rw [hw_sum, one_mul]
    intro τ
    rw [hμ]
    exact hc τ
  · intro hconst
    exact (trajBalanceVarLoss_eq_zero_iff hw_pos hw_sum L).2 ⟨μ, hconst⟩

end TrajectoryBalance

/-! ### Non-Bijective Diamond DAG Witness -/

section DiamondWitness

/-- Explicit diamond DAG on `Fin 5` (`0 = s₀, 1 = s₁, 2 = s₂, 3 = x₁, 4 = x₂`) with actions
`Fin 3` and transitions `0 → 1 → 3`, `0 → 2 → 3`, and `0 → 4`, so sink `3` admits two distinct
complete trajectories from the source `0`. -/
def diamondDAGFlowNetwork : DAGFlowNetwork (Fin 5) (Fin 3) where
  source := 0
  sinks := {3, 4}
  validActions s :=
    match s with
    | ⟨0, _⟩ => {0, 1, 2}
    | ⟨1, _⟩ => {0}
    | ⟨2, _⟩ => {0}
    | ⟨3, _⟩ => ∅
    | ⟨4, _⟩ => ∅
  step s a :=
    match s, a with
    | ⟨0, _⟩, ⟨0, _⟩ => 1
    | ⟨0, _⟩, ⟨1, _⟩ => 2
    | ⟨0, _⟩, ⟨2, _⟩ => 4
    | ⟨1, _⟩, ⟨0, _⟩ => 3
    | ⟨2, _⟩, ⟨0, _⟩ => 3
    | _, _ => 4
  rank s :=
    match s with
    | ⟨0, _⟩ => 0
    | ⟨1, _⟩ => 1
    | ⟨2, _⟩ => 1
    | ⟨3, _⟩ => 2
    | ⟨4, _⟩ => 1
  rank_lt_step := by decide
  step_ne_source := by decide
  validActions_sink := by decide

@[simp]
private theorem diamondDAGFlowNetwork_source :
    diamondDAGFlowNetwork.source = 0 :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_sinks :
    diamondDAGFlowNetwork.sinks = ({3, 4} : Finset (Fin 5)) :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_validActions_zero :
    diamondDAGFlowNetwork.validActions 0 = {0, 1, 2} :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_validActions_one :
    diamondDAGFlowNetwork.validActions 1 = {0} :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_validActions_two :
    diamondDAGFlowNetwork.validActions 2 = {0} :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_validActions_three :
    diamondDAGFlowNetwork.validActions 3 = ∅ :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_validActions_four :
    diamondDAGFlowNetwork.validActions 4 = ∅ :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_step_0_0 :
    diamondDAGFlowNetwork.step 0 0 = 1 :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_step_0_1 :
    diamondDAGFlowNetwork.step 0 1 = 2 :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_step_0_2 :
    diamondDAGFlowNetwork.step 0 2 = 4 :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_step_1_0 :
    diamondDAGFlowNetwork.step 1 0 = 3 :=
  rfl

@[simp]
private theorem diamondDAGFlowNetwork_step_2_0 :
    diamondDAGFlowNetwork.step 2 0 = 3 :=
  rfl

/-- Explicit positive edge-flow assignment on `diamondDAGFlowNetwork`:
`F(0→1) = 2`, `F(0→2) = 1`, `F(0→4) = 1`, `F(1→3) = 2`, `F(2→3) = 1`. -/
def diamondEdgeFlow (s : Fin 5) (a : Fin 3) : ℝ :=
  match s, a with
  | ⟨0, _⟩, ⟨0, _⟩ => 2
  | ⟨0, _⟩, ⟨1, _⟩ => 1
  | ⟨0, _⟩, ⟨2, _⟩ => 1
  | ⟨1, _⟩, ⟨0, _⟩ => 2
  | ⟨2, _⟩, ⟨0, _⟩ => 1
  | _, _ => 0

@[simp]
private theorem diamondEdgeFlow_0_0 : diamondEdgeFlow 0 0 = 2 := rfl

@[simp]
private theorem diamondEdgeFlow_0_1 : diamondEdgeFlow 0 1 = 1 := rfl

@[simp]
private theorem diamondEdgeFlow_0_2 : diamondEdgeFlow 0 2 = 1 := rfl

@[simp]
private theorem diamondEdgeFlow_1_0 : diamondEdgeFlow 1 0 = 2 := rfl

@[simp]
private theorem diamondEdgeFlow_2_0 : diamondEdgeFlow 2 0 = 1 := rfl

/-- Explicit terminal reward assignment on `diamondDAGFlowNetwork` with `R(3) = 3` and
`R(4) = 1`. -/
def diamondReward (s : Fin 5) : ℝ :=
  match s with
  | ⟨3, _⟩ => 3
  | ⟨4, _⟩ => 1
  | _ => 0

@[simp]
private theorem diamondReward_0 : diamondReward 0 = 0 := rfl

@[simp]
private theorem diamondReward_1 : diamondReward 1 = 0 := rfl

@[simp]
private theorem diamondReward_2 : diamondReward 2 = 0 := rfl

@[simp]
private theorem diamondReward_3 : diamondReward 3 = 3 := rfl

@[simp]
private theorem diamondReward_4 : diamondReward 4 = 1 := rfl

/-- The diamond edge-flow and reward assignment satisfies local flow consistency. -/
theorem diamond_isFlowConsistent :
    IsFlowConsistent diamondDAGFlowNetwork diamondEdgeFlow diamondReward := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro s a ha
    fin_cases s <;> fin_cases a <;> simp at ha
    · change 0 ≤ diamondEdgeFlow 0 0; rw [diamondEdgeFlow_0_0]; norm_num
    · change 0 ≤ diamondEdgeFlow 0 1; rw [diamondEdgeFlow_0_1]; norm_num
    · change 0 ≤ diamondEdgeFlow 0 2; rw [diamondEdgeFlow_0_2]; norm_num
    · change 0 ≤ diamondEdgeFlow 1 0; rw [diamondEdgeFlow_1_0]; norm_num
    · change 0 ≤ diamondEdgeFlow 2 0; rw [diamondEdgeFlow_2_0]; norm_num
  · intro x hx
    fin_cases x <;> simp at hx
    · change 0 ≤ diamondReward 3; rw [diamondReward_3]; norm_num
    · change 0 ≤ diamondReward 4; rw [diamondReward_4]; norm_num
  · intro s hs
    fin_cases s <;> simp at hs ⊢
  · intro s hs
    fin_cases s <;> simp at hs
    · simp [inFlow_apply, nodeFlow_apply, Fin.sum_univ_five]
    · simp [inFlow_apply, nodeFlow_apply, Fin.sum_univ_five]
    · simp [inFlow_apply, nodeFlow_apply, Fin.sum_univ_five]; norm_num
    · simp [inFlow_apply, nodeFlow_apply, Fin.sum_univ_five]

/-- Non-bijectivity witness: sink `3` in `diamondDAGFlowNetwork` is reached by two distinct
complete trajectories (`0 → 1 → 3` and `0 → 2 → 3`). -/
theorem diamond_nonbijective_trajectories :
    ∃ τ₁ τ₂ : CompleteTrajectory diamondDAGFlowNetwork, τ₁ ≠ τ₂ ∧ τ₁.sink = τ₂.sink := by
  let τ₁ : CompleteTrajectory diamondDAGFlowNetwork :=
    ⟨[0, 0], by simp [AdmissiblePath], by simp [followActions]⟩
  let τ₂ : CompleteTrajectory diamondDAGFlowNetwork :=
    ⟨[1, 0], by simp [AdmissiblePath], by simp [followActions]⟩
  refine ⟨τ₁, τ₂, ?_, ?_⟩
  · intro h
    have hact := congrArg CompleteTrajectory.actions h
    simp [τ₁, τ₂] at hact
  · simp [CompleteTrajectory.sink_apply, followActions, τ₁, τ₂]

/-- Total terminal reward of `diamondDAGFlowNetwork` equals `4`. -/
private theorem diamond_sum_reward :
    ∑ x ∈ diamondDAGFlowNetwork.sinks, diamondReward x = 4 := by
  have hne : (3 : Fin 5) ≠ 4 := by decide
  rw [diamondDAGFlowNetwork_sinks, Finset.sum_pair hne]
  norm_num

/-- Sink `3` in `diamondDAGFlowNetwork` has visitation probability `3 / 4`. -/
theorem diamond_visitProb_sink_one :
    visitProb diamondDAGFlowNetwork diamondEdgeFlow diamondReward 3 = 3 / 4 := by
  have hpos : 0 < ∑ x' ∈ diamondDAGFlowNetwork.sinks, diamondReward x' := by
    rw [diamond_sum_reward]
    norm_num
  have hx : (3 : Fin 5) ∈ diamondDAGFlowNetwork.sinks := by decide
  rw [visitProb_sink_eq_reward_div_sum diamond_isFlowConsistent hpos hx, diamond_sum_reward]
  norm_num

/-- Sink `4` in `diamondDAGFlowNetwork` has visitation probability `1 / 4`. -/
theorem diamond_visitProb_sink_two :
    visitProb diamondDAGFlowNetwork diamondEdgeFlow diamondReward 4 = 1 / 4 := by
  have hpos : 0 < ∑ x' ∈ diamondDAGFlowNetwork.sinks, diamondReward x' := by
    rw [diamond_sum_reward]
    norm_num
  have hx : (4 : Fin 5) ∈ diamondDAGFlowNetwork.sinks := by decide
  rw [visitProb_sink_eq_reward_div_sum diamond_isFlowConsistent hpos hx, diamond_sum_reward]
  norm_num

/-- The flow-induced forward and backward policies on `diamondDAGFlowNetwork` satisfy Trajectory
Balance with partition function `Z = 4`. -/
theorem diamond_satisfiesTrajectoryBalance :
    SatisfiesTrajectoryBalance diamondDAGFlowNetwork diamondReward 4
      (forwardPolicy diamondDAGFlowNetwork diamondEdgeFlow diamondReward)
      (backwardPolicy diamondDAGFlowNetwork diamondEdgeFlow diamondReward) := by
  have hZ : nodeFlow diamondDAGFlowNetwork diamondEdgeFlow diamondReward
      diamondDAGFlowNetwork.source = 4 := by
    rw [nodeFlow_source_eq_sum_reward diamond_isFlowConsistent, diamond_sum_reward]
  rw [← hZ]
  exact satisfiesTrajectoryBalance_of_isFlowConsistent diamond_isFlowConsistent

end DiamondWitness

end ProbabilityTheory
