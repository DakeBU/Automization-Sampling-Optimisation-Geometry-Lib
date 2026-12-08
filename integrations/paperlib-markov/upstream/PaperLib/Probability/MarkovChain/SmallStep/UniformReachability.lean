module

public import TauCeti.Probability.MarkovChain.MarkovProperty

/-!
# Uniform-Reachability Hitting and Infinite-Visits Theorems

This module proves general almost-sure hitting and infinitely-often visitation theorems for
homogeneous Markov chains on any measurable space $\alpha$:

* `ProbabilityTheory.markovChain_ae_mem_of_pres`: preservation of a measurable set $S$ under one
  transition step propagates to the $n$-step kernel $\kappa^n$ and the canonical chain law.
* `ProbabilityTheory.markovChain_ae_exists_mem_of_uniform_reach`: if $\kappa$ preserves $S$ and
  there exist $n_0 \in \mathbb{N}$ and $\eta > 0$ such that
  $\mathbb{P}_x(X_{n_0} \in U) \ge \eta$ for all $x \in S$, then $\mathbb{P}_{x_0}(\exists t,\,
  X_t \in U) = 1$ for every $x_0 \in S$.
* `ProbabilityTheory.markovChain_ae_frequently_mem_of_uniform_reach`: under the same uniform
  $n_0$-step reachability hypothesis, $\mathbb{P}_{x_0}(\forall m,\, \exists t \ge m,\,
  X_t \in U) = 1$ for every $x_0 \in S$.

## Main declarations

* `ProbabilityTheory.markovChain_ae_mem_of_pres`: $n$-step and sample-path preservation of a
  measurable invariant set.
* `ProbabilityTheory.markovChain_ae_exists_mem_of_uniform_reach`: almost-sure hitting from uniform
  $n_0$-step reachability.
* `ProbabilityTheory.markovChain_ae_frequently_mem_of_uniform_reach`: almost-sure infinitely-often
  visits from uniform $n_0$-step reachability.
-/

public section

noncomputable section

open Filter MeasureTheory ProbabilityTheory Set Topology
open scoped ENNReal

namespace ProbabilityTheory

section UniformReachability

/-- The $n$-step transition kernel $\kappa^n$ of a Markov kernel is again a Markov kernel. -/
theorem isMarkovKernel_pow {α : Type*} [MeasurableSpace α] (κ : Kernel α α)
    [IsMarkovKernel κ] (n : ℕ) : IsMarkovKernel (κ ^ n) := by
  induction n with
  | zero =>
    rw [pow_zero]
    exact inferInstanceAs (IsMarkovKernel Kernel.id)
  | succ n ih =>
    rw [add_comm, Kernel.pow_add, pow_one]
    infer_instance

/-- A Markov kernel preserving a measurable set $S$ keeps the $n$-step transitions and sample path
in $S$ almost surely. -/
theorem markovChain_ae_mem_of_pres {α : Type*} [MeasurableSpace α]
    (κ : Kernel α α) [IsMarkovKernel κ] {S : Set α} (hS : MeasurableSet S)
    (hpres : ∀ x ∈ S, ∀ᵐ y ∂(κ x), y ∈ S) {x : α} (hx : x ∈ S) :
    (∀ n : ℕ, ∀ᵐ y ∂((κ ^ n) x), y ∈ S) ∧
      (∀ n : ℕ, ∀ᵐ ω ∂(TauCeti.Probability.markovChainLaw (Measure.dirac x) κ), ω n ∈ S) := by
  have hpow : ∀ n : ℕ, ∀ᵐ y ∂((κ ^ n) x), y ∈ S := by
    intro n
    induction n with
    | zero =>
      rw [pow_zero]
      change ∀ᵐ y ∂(Kernel.id x), y ∈ S
      rw [Kernel.id_apply]
      exact (ae_dirac_iff hS).2 hx
    | succ n ih =>
      rw [add_comm, Kernel.pow_add, pow_one, Kernel.comp_apply]
      refine Measure.ae_comp_of_ae_ae (by simpa using hS) ?_
      filter_upwards [ih] with y hy
      exact hpres y hy
  refine ⟨hpow, fun n ↦ ?_⟩
  have hmap : (TauCeti.Probability.markovChainLaw (Measure.dirac x) κ).map (fun ω ↦ ω n) =
      (κ ^ n) x := by
    rw [Measure.markovChainLaw_map_eval, Measure.dirac_bind (Kernel.measurable _)]
  exact (ae_map_iff (measurable_pi_apply n).aemeasurable (by simpa using hS)).1 (hmap ▸ hpow n)

private theorem markovChain_ae_not_mem_after_eq_zero {α : Type*} [MeasurableSpace α]
    (κ : Kernel α α) [IsMarkovKernel κ] {S_sub U : Set α}
    (hS_meas : MeasurableSet S_sub) (hU_meas : MeasurableSet U)
    (hpres : ∀ x ∈ S_sub, ∀ᵐ y ∂(κ x), y ∈ S_sub)
    {n₀ : ℕ} {η : ℝ} (hη : 0 < η)
    (hreach : ∀ x ∈ S_sub,
      ENNReal.ofReal η ≤ TauCeti.Probability.markovChainLaw (Measure.dirac x) κ {ω | ω n₀ ∈ U})
    (ν : Measure α) [IsProbabilityMeasure ν] (hν : ∀ᵐ x ∂ν, x ∈ S_sub) :
    TauCeti.Probability.markovChainLaw ν κ {ω | ∀ t : ℕ, ω t ∉ U} = 0 := by
  let P := TauCeti.Probability.markovChainLaw ν κ
  let stride : ℕ := n₀ + 1
  let B : ℕ → Set (ℕ → α) :=
    fun k ↦ ⋂ j : Fin k, {ω : ℕ → α | ω (j.1 * stride + n₀) ∉ U}
  have hB_dec : ∀ k, P (B k) ≤ (1 - ENNReal.ofReal η) ^ k := by
    intro k
    induction k with
    | zero =>
      simp [B]
    | succ k ih =>
      let p : ℕ := k * stride
      have hidx : ∀ j : Fin k, j.1 * stride + n₀ < p + 1 := fun j ↦ by
        have h1 : j.1 * stride + n₀ < (j.1 + 1) * stride := by
          rw [Nat.add_one_mul]
          dsimp [stride]
          omega
        have h2 : (j.1 + 1) * stride ≤ k * stride := Nat.mul_le_mul_right stride j.2
        omega
      let A_k : Set (Fin (p + 1) → α) :=
        ⋂ j : Fin k, {w : Fin (p + 1) → α | w ⟨j.1 * stride + n₀, hidx j⟩ ∉ U}
      have hA_meas : MeasurableSet A_k :=
        MeasurableSet.iInter fun j ↦ ((measurable_pi_apply _) hU_meas).compl
      have hBk_eq : B k = (fun ω (i : Fin (p + 1)) ↦ ω i.1) ⁻¹' A_k := by
        ext ω
        simp [B, A_k]
      have hBsucc_eq : B (k + 1) =
          B k ∩ ((TauCeti.Probability.shift α)^[p] ⁻¹' {ω : ℕ → α | ω n₀ ∉ U}) := by
        ext ω
        simp only [B, Set.mem_iInter, Set.mem_inter_iff, Set.mem_preimage, Set.mem_ofPred_eq,
          TauCeti.Probability.shift_iterate_apply]
        constructor
        · intro h
          refine ⟨fun j ↦ h ⟨j.1, Nat.lt_succ_of_lt j.2⟩, ?_⟩
          have hp : n₀ + p = k * stride + n₀ := by dsimp [p]; ring
          simpa [hp] using h ⟨k, Nat.lt_succ_self k⟩
        · rintro ⟨h1, h2⟩ j
          rcases Nat.lt_succ_iff_lt_or_eq.1 j.2 with hlt | heq
          · exact h1 ⟨j.1, hlt⟩
          · have hp : n₀ + p = j.1 * stride + n₀ := by dsimp [p]; rw [heq]; ring
            simpa [hp] using h2
      have hshift_eq := Measure.markovChainLaw_restrict_map_shift_iterate ν κ p hA_meas
      rw [← hBk_eq] at hshift_eq
      set μ_k := (P.restrict (B k)).map (fun ω : ℕ → α ↦ ω p)
      have hU_ev_meas : MeasurableSet {ω : ℕ → α | ω n₀ ∉ U} :=
        ((measurable_pi_apply n₀) hU_meas).compl
      have hP_succ : P (B (k + 1)) =
          ∫⁻ z, (TauCeti.Probability.markovChainLaw (Measure.dirac z) κ)
            {ω | ω n₀ ∉ U} ∂μ_k := by
        calc
          P (B (k + 1)) = (P.restrict (B k))
              ((TauCeti.Probability.shift α)^[p] ⁻¹' {ω : ℕ → α | ω n₀ ∉ U}) := by
              rw [hBsucc_eq, inter_comm, Measure.restrict_apply
                (hU_ev_meas.preimage (TauCeti.Probability.measurable_shift_iterate p))]
          _ = ((P.restrict (B k)).map (TauCeti.Probability.shift α)^[p])
              {ω : ℕ → α | ω n₀ ∉ U} := by
              rw [Measure.map_apply (TauCeti.Probability.measurable_shift_iterate p) hU_ev_meas]
          _ = TauCeti.Probability.markovChainLaw μ_k κ {ω | ω n₀ ∉ U} := by
              rw [hshift_eq]
          _ = ∫⁻ z, (TauCeti.Probability.markovChainLaw (Measure.dirac z) κ)
              {ω | ω n₀ ∉ U} ∂μ_k := by
              rw [Measure.markovChainLaw_eq_comp,
                Measure.bind_apply hU_ev_meas (Kernel.aemeasurable _)]
              simp [Kernel.markovChainKernel_apply]
      have hae_νp : ∀ᵐ z ∂((κ ^ p) ∘ₘ ν), z ∈ S_sub := by
        refine Measure.ae_comp_of_ae_ae (by simpa using hS_meas) ?_
        filter_upwards [hν] with x hx
        exact (markovChain_ae_mem_of_pres κ hS_meas hpres hx).1 p
      have hae_μk : ∀ᵐ z ∂μ_k, z ∈ S_sub := by
        have hle : μ_k ≤ (κ ^ p) ∘ₘ ν := by
          rw [← Measure.markovChainLaw_map_eval ν κ p]
          exact Measure.map_mono Measure.restrict_le_self (measurable_pi_apply p)
        exact ae_mono hle hae_νp
      have hbd_ae : ∀ᵐ z ∂μ_k,
          (TauCeti.Probability.markovChainLaw (Measure.dirac z) κ) {ω | ω n₀ ∉ U} ≤
            1 - ENNReal.ofReal η := by
        filter_upwards [hae_μk] with z hz
        have hmeas_in : MeasurableSet {ω : ℕ → α | ω n₀ ∈ U} := (measurable_pi_apply n₀) hU_meas
        have hcompl : {ω : ℕ → α | ω n₀ ∉ U} = ({ω : ℕ → α | ω n₀ ∈ U})ᶜ := rfl
        rw [hcompl, measure_compl hmeas_in (measure_ne_top _ _), measure_univ]
        exact tsub_le_tsub_left (hreach z hz) 1
      have hμk_univ : μ_k Set.univ = P (B k) := by
        rw [Measure.map_apply (measurable_pi_apply p) MeasurableSet.univ, Set.preimage_univ,
          Measure.restrict_apply MeasurableSet.univ, Set.univ_inter]
      calc
        P (B (k + 1)) = ∫⁻ z, (TauCeti.Probability.markovChainLaw (Measure.dirac z) κ)
            {ω | ω n₀ ∉ U} ∂μ_k := hP_succ
        _ ≤ ∫⁻ _, (1 - ENNReal.ofReal η) ∂μ_k := lintegral_mono_ae hbd_ae
        _ = (1 - ENNReal.ofReal η) * μ_k Set.univ := by simp
        _ = (1 - ENNReal.ofReal η) * P (B k) := by rw [hμk_univ]
        _ ≤ (1 - ENNReal.ofReal η) * (1 - ENNReal.ofReal η) ^ k := by gcongr
        _ = (1 - ENNReal.ofReal η) ^ (k + 1) := by rw [pow_succ']
  have h_sub : {ω : ℕ → α | ∀ t : ℕ, ω t ∉ U} ⊆ ⋂ k : ℕ, B k := by
    intro ω hω
    rw [Set.mem_iInter]
    intro k
    rw [Set.mem_iInter]
    intro j
    exact hω (j.1 * stride + n₀)
  have hlt1 : 1 - ENNReal.ofReal η < 1 := by
    have hpos : 0 < ENNReal.ofReal η := ENNReal.ofReal_pos.2 hη
    exact ENNReal.sub_lt_self ENNReal.one_ne_top one_ne_zero hpos.ne'
  have htend : Tendsto (fun k : ℕ ↦ (1 - ENNReal.ofReal η) ^ k) atTop (𝓝 0) :=
    ENNReal.tendsto_pow_atTop_nhds_zero_of_lt_one hlt1
  have h_inter_zero : P (⋂ k : ℕ, B k) = 0 := by
    refine le_antisymm ?_ bot_le
    exact ge_of_tendsto htend
      (Eventually.of_forall fun k ↦ (measure_mono (Set.iInter_subset B k)).trans (hB_dec k))
  exact measure_mono_null h_sub h_inter_zero

/-- **Uniform-Reachability Hitting Theorem**: if a Markov kernel $\kappa$ preserves a measurable
set $S_{\mathrm{sub}}$ and reaches a measurable set $U$ in $n_0$ steps with probability at least
$\eta > 0$ uniformly over $S_{\mathrm{sub}}$, then starting from any $x_0 \in S_{\mathrm{sub}}$ the
chain hits $U$ almost surely. -/
theorem markovChain_ae_exists_mem_of_uniform_reach {α : Type*} [MeasurableSpace α]
    (κ : Kernel α α) [IsMarkovKernel κ] {S_sub U : Set α}
    (hS_meas : MeasurableSet S_sub) (hU_meas : MeasurableSet U)
    (hpres : ∀ x ∈ S_sub, ∀ᵐ y ∂(κ x), y ∈ S_sub)
    (hreach : ∃ n₀ : ℕ, ∃ η : ℝ, 0 < η ∧ ∀ x ∈ S_sub,
      ENNReal.ofReal η ≤ TauCeti.Probability.markovChainLaw (Measure.dirac x) κ {ω | ω n₀ ∈ U})
    {x₀ : α} (hx₀ : x₀ ∈ S_sub) :
    TauCeti.Probability.markovChainLaw (Measure.dirac x₀) κ {ω | ∃ t : ℕ, ω t ∈ U} = 1 := by
  obtain ⟨n₀, η, hη, hreach'⟩ := hreach
  have hν : ∀ᵐ x ∂(Measure.dirac x₀), x ∈ S_sub := (ae_dirac_iff hS_meas).2 hx₀
  have hnull : TauCeti.Probability.markovChainLaw (Measure.dirac x₀) κ
      {ω | ∀ t : ℕ, ω t ∉ U} = 0 :=
    markovChain_ae_not_mem_after_eq_zero κ hS_meas hU_meas hpres hη hreach' (Measure.dirac x₀) hν
  have hcompl : {ω : ℕ → α | ∃ t : ℕ, ω t ∈ U} = ({ω : ℕ → α | ∀ t : ℕ, ω t ∉ U})ᶜ := by
    ext ω
    simp
  have hmeas_null : MeasurableSet {ω : ℕ → α | ∀ t : ℕ, ω t ∉ U} := by
    have hset : {ω : ℕ → α | ∀ t : ℕ, ω t ∉ U} = ⋂ t : ℕ, {ω : ℕ → α | ω t ∉ U} := by
      ext ω
      simp
    rw [hset]
    exact MeasurableSet.iInter fun t ↦ ((measurable_pi_apply t) hU_meas).compl
  rw [hcompl, measure_compl hmeas_null (measure_ne_top _ _), measure_univ, hnull, tsub_zero]

/-- **Uniform-Reachability Infinite-Visits Theorem**: under the same uniform $n_0$-step
reachability hypothesis, starting from any $x_0 \in S_{\mathrm{sub}}$ the chain visits $U$
infinitely often almost surely. -/
theorem markovChain_ae_frequently_mem_of_uniform_reach {α : Type*} [MeasurableSpace α]
    (κ : Kernel α α) [IsMarkovKernel κ] {S_sub U : Set α}
    (hS_meas : MeasurableSet S_sub) (hU_meas : MeasurableSet U)
    (hpres : ∀ x ∈ S_sub, ∀ᵐ y ∂(κ x), y ∈ S_sub)
    (hreach : ∃ n₀ : ℕ, ∃ η : ℝ, 0 < η ∧ ∀ x ∈ S_sub,
      ENNReal.ofReal η ≤ TauCeti.Probability.markovChainLaw (Measure.dirac x) κ {ω | ω n₀ ∈ U})
    {x₀ : α} (hx₀ : x₀ ∈ S_sub) :
    TauCeti.Probability.markovChainLaw (Measure.dirac x₀) κ
      {ω | ∀ m : ℕ, ∃ t ≥ m, ω t ∈ U} = 1 := by
  obtain ⟨n₀, η, hη, hreach'⟩ := hreach
  let P := TauCeti.Probability.markovChainLaw (Measure.dirac x₀) κ
  let bad : ℕ → Set (ℕ → α) := fun m ↦ {ω : ℕ → α | ∀ t ≥ m, ω t ∉ U}
  have hbad_null : ∀ m : ℕ, P (bad m) = 0 := by
    intro m
    have hshift_law := Measure.markovChainLaw_map_shift_iterate (Measure.dirac x₀) κ m
    have hpre_eq : bad m =
        (TauCeti.Probability.shift α)^[m] ⁻¹' {ω : ℕ → α | ∀ t : ℕ, ω t ∉ U} := by
      ext ω
      simp only [bad, Set.mem_ofPred_eq, Set.mem_preimage, TauCeti.Probability.shift_iterate_apply]
      constructor
      · intro h t
        exact h (t + m) (Nat.le_add_left m t)
      · intro h t ht
        obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le' ht
        exact h k
    have hmeas_all : MeasurableSet {ω : ℕ → α | ∀ t : ℕ, ω t ∉ U} := by
      have hset : {ω : ℕ → α | ∀ t : ℕ, ω t ∉ U} = ⋂ t : ℕ, {ω : ℕ → α | ω t ∉ U} := by
        ext ω
        simp
      rw [hset]
      exact MeasurableSet.iInter fun t ↦ ((measurable_pi_apply t) hU_meas).compl
    have : IsMarkovKernel (κ ^ m) := isMarkovKernel_pow κ m
    have hae_m : ∀ᵐ y ∂((κ ^ m : Kernel α α) ∘ₘ Measure.dirac x₀), y ∈ S_sub := by
      rw [Measure.dirac_bind (Kernel.measurable _)]
      exact (markovChain_ae_mem_of_pres κ hS_meas hpres hx₀).1 m
    rw [hpre_eq, ← Measure.map_apply (TauCeti.Probability.measurable_shift_iterate m) hmeas_all,
      hshift_law]
    exact markovChain_ae_not_mem_after_eq_zero κ hS_meas hU_meas hpres hη hreach' _ hae_m
  have hcompl_eq : ({ω : ℕ → α | ∀ m : ℕ, ∃ t ≥ m, ω t ∈ U})ᶜ = ⋃ m : ℕ, bad m := by
    ext ω
    simp [bad]
  have hbad_meas : ∀ m, MeasurableSet (bad m) := by
    intro m
    have hset : bad m = ⋂ t : ℕ, ⋂ (_ : m ≤ t), {ω : ℕ → α | ω t ∉ U} := by
      ext ω
      simp [bad]
    rw [hset]
    exact MeasurableSet.iInter fun t ↦ MeasurableSet.iInter fun _ ↦
      ((measurable_pi_apply t) hU_meas).compl
  have hmeas_good : MeasurableSet {ω : ℕ → α | ∀ m : ℕ, ∃ t ≥ m, ω t ∈ U} := by
    rw [← compl_compl {ω : ℕ → α | ∀ m : ℕ, ∃ t ≥ m, ω t ∈ U}, hcompl_eq]
    exact (MeasurableSet.iUnion hbad_meas).compl
  have hnull_union : P ({ω : ℕ → α | ∀ m : ℕ, ∃ t ≥ m, ω t ∈ U})ᶜ = 0 := by
    rw [hcompl_eq]
    exact measure_iUnion_null hbad_null
  rw [← compl_compl {ω : ℕ → α | ∀ m : ℕ, ∃ t ≥ m, ω t ∈ U},
    measure_compl hmeas_good.compl (measure_ne_top _ _), measure_univ, hnull_union, tsub_zero]

end UniformReachability

end ProbabilityTheory
