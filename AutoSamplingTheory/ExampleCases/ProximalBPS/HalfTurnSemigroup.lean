import AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnMarkov
import AutoSamplingTheory.ExampleCases.ProximalBPS.JointLawGeometry

/-!
# The half-turn semigroup on square-integrable functions

Proposition A.1 of arXiv:2609.06905v1. The transition operators of the conditional half-turn process
act on `L²(ν)`. Their adjoints are obtained by reversing the momentum before and after the transition.
The operators form a strongly continuous contraction semigroup, and after averaging over the momentum
they give self-adjoint Markov operators on the positions.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnSemigroup

open MeasureTheory ProbabilityTheory InnerProductSpace Filter Topology
open scoped NNReal ENNReal
noncomputable section

/-- Operators on `L²(ν)` given by a family of invariant Markov kernels inherit the semigroup law of
the kernels. -/
private theorem comp_of_kernel {X : Type*} [MeasurableSpace X] {ν : Measure X}
    (K : ℝ≥0 → Kernel X X) [∀ t, IsMarkovKernel (K t)] (hinv : ∀ t, (K t).Invariant ν)
    (hadd : ∀ s t, K (s + t) = K t ∘ₖ K s) (A : ℝ≥0 → Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
    (hA : ∀ t (f : Lp ℝ 2 ν), (∀ᵐ z ∂ν, Integrable f (K t z)) ∧
      A t f =ᵐ[ν] fun z => ∫ z', f z' ∂K t z) (s t : ℝ≥0) : A (s + t) = (A s).comp (A t) := by
  refine ContinuousLinearMap.ext fun f => Lp.ext ?_
  have h : ∀ᵐ z ∂ν, ∀ᵐ x ∂K s z, A t f x = ∫ x', f x' ∂K t x := by
    have h1 : ∀ᵐ x ∂ν.bind (K s), A t f x = ∫ x', f x' ∂K t x := by
      rw [show ν.bind (K s) = ν from hinv s]; exact (hA t f).2
    exact Measure.ae_ae_of_ae_bind (K s).aemeasurable h1
  filter_upwards [(hA (s + t) f).1, (hA (s + t) f).2, (hA s (A t f)).2, h] with z h1 h2 h3 h4
  rw [h2, ContinuousLinearMap.comp_apply, h3, integral_congr_ae h4, hadd,
    Kernel.integral_comp (hadd s t ▸ h1)]

/-- The orbits of a contraction semigroup that is continuous at zero are continuous. -/
private theorem continuous_orbit {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H]
    (A : ℝ≥0 → H →L[ℝ] H) (hadd : ∀ s t, A (s + t) = (A s).comp (A t)) (hn : ∀ t, ‖A t‖ ≤ 1)
    {f : H} (h0 : Tendsto (fun t => A t f) (𝓝 0) (𝓝 f)) : Continuous fun t => A t f := by
  have key (s u : ℝ≥0) : dist (A s f) (A (s + u) f) ≤ dist (A u f) f := by
    rw [hadd, ContinuousLinearMap.comp_apply, dist_eq_norm, ← map_sub, dist_comm, dist_eq_norm]
    exact ((A s).le_opNorm _).trans (mul_le_of_le_one_left (norm_nonneg _) (hn s))
  refine Metric.continuous_iff.2 fun t ε hε => ?_
  obtain ⟨δ, hδ, h⟩ := Metric.tendsto_nhds_nhds.1 h0 ε hε
  refine ⟨δ, hδ, fun s hs => ?_⟩
  rcases le_total s t with hst | hts
  · obtain ⟨u, rfl⟩ := exists_add_of_le hst
    refine (key s u).trans_lt (h ?_)
    rwa [dist_comm, NNReal.dist_eq, NNReal.coe_add, add_sub_cancel_left, ← sub_zero (u : ℝ),
      ← NNReal.coe_zero, ← NNReal.dist_eq] at hs
  · obtain ⟨u, rfl⟩ := exists_add_of_le hts
    rw [dist_comm]
    refine (key t u).trans_lt (h ?_)
    rwa [NNReal.dist_eq, NNReal.coe_add, add_sub_cancel_left, ← sub_zero (u : ℝ),
      ← NNReal.coe_zero, ← NNReal.dist_eq] at hs

/-- If a random map realizes an invariant kernel, then it preserves the invariant measure. -/
private theorem preserving_of_invariant {X Ω : Type*} [MeasurableSpace X] [MeasurableSpace Ω]
    {ν : Measure X} {P : Measure Ω} [SFinite P] {K : Kernel X X} (hK : K.Invariant ν)
    {f : X × Ω → X} (hf : Measurable f) (h : ∀ z, K z = P.map fun w => f (z, w)) :
    MeasurePreserving f (ν.prod P) ν := by
  refine ⟨hf, Measure.ext fun B hB => ?_⟩
  rw [Measure.map_apply hf hB, Measure.prod_apply (hf hB)]
  conv_rhs => rw [← show ν.bind K = ν from hK, Measure.bind_apply hB K.aemeasurable]
  refine lintegral_congr fun z => ?_
  have hz : Measurable fun w => f (z, w) := hf.comp (measurable_const.prodMk measurable_id)
  rw [h z, Measure.map_apply hz hB]
  rfl

set_option maxHeartbeats 1600000 in
set_option maxRecDepth 12000 in
/-- Proposition A.1. `Z y xRef z t` is the process of Proposition 3.1 and `A t` its transition operator on
`L²(ν y)`. `R` reverses the momentum and `M` averages over the Gaussian momentum. The conclusions are:
invariance of `ν y`; the action of the three operators; the reversal identity (A.3); the strongly
continuous contraction semigroup; and the self-adjoint Markov operators on the positions. -/
theorem half_turn_semigroup
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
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
    let Z : E → E → (E × E) → ℝ≥0 → (ℕ → ℝ) → E × E := fun y xRef z₀ t sample =>
      (record y xRef z₀ (ε sample)
        (sInf {n | (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1)})).elim
        (fun a => Φ y xRef ((t : ℝ) - a.1) a.2) (fun _ => z₀)
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
    let ν : E → Measure (E × E) := fun y => (q y).prod (stdGaussian E)
    ∀ y xRef : E, IsProbabilityMeasure (q y) ∧
      (∀ t : ℝ≥0, MeasurePreserving (fun a : (E × E) × (ℕ → ℝ) => Z y xRef a.1 t a.2)
        ((ν y).prod P) (ν y)) ∧
      ∃ (A : ℝ≥0 → Lp ℝ 2 (ν y) →L[ℝ] Lp ℝ 2 (ν y)) (R : Lp ℝ 2 (ν y) →L[ℝ] Lp ℝ 2 (ν y))
        (M : Lp ℝ 2 (ν y) →L[ℝ] Lp ℝ 2 (q y)),
        (∀ (t : ℝ≥0) (f : Lp ℝ 2 (ν y)),
          (∀ᵐ z ∂ν y, Integrable (fun sample => f (Z y xRef z t sample)) P) ∧
          A t f =ᵐ[ν y] fun z => ∫ sample, f (Z y xRef z t sample) ∂P) ∧
        (∀ f : Lp ℝ 2 (ν y), R f =ᵐ[ν y] fun z => f (z.1, -z.2)) ∧
        (∀ f : Lp ℝ 2 (ν y), M f =ᵐ[q y] fun x => ∫ p, f (x, p) ∂stdGaussian E) ∧
        (∀ t, (A t).adjoint = R.comp ((A t).comp R)) ∧
        A 0 = ContinuousLinearMap.id ℝ (Lp ℝ 2 (ν y)) ∧ (∀ s t, A (s + t) = (A s).comp (A t)) ∧
        (∀ t, ‖A t‖ ≤ 1) ∧ (∀ f : Lp ℝ 2 (ν y), Continuous fun t => A t f) ∧
        ∀ t : ℝ≥0, let T : Lp ℝ 2 (q y) →L[ℝ] Lp ℝ 2 (q y) := M.comp ((A t).comp M.adjoint)
          T.adjoint = T ∧ ‖T‖ ≤ 1 ∧
          (∀ f : Lp ℝ 2 (q y), T f =ᵐ[q y] fun x =>
            ∫ p, ∫ sample, f (Z y xRef (x, p) t sample).1 ∂P ∂stdGaussian E) ∧
          (∀ f : Lp ℝ 2 (q y), (∀ᵐ x ∂q y, 0 ≤ f x) → ∀ᵐ x ∂q y, 0 ≤ T f x) ∧
          ∀ f : Lp ℝ 2 (q y), f =ᵐ[q y] (fun _ => 1) → T f =ᵐ[q y] fun _ => 1 := by
  intro P ε c Φ S rate Λ τ next record eventTime Z q ν y xRef
  have hq : IsProbabilityMeasure (q y) :=
    ((JointLawGeometry.joint_law_geometry hα hαβ hV hH hη hβη).2.2.2.1 y).1
  have hP : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  have hold := ActualKernelL2Realization.actual_kernel_l2_realization hα hαβ hV hH hη hβη
  obtain ⟨Z', hZ'm, hZ', -, hstart, hpres, -, Kphase, -, hKphase, hinv, hop⟩ := hold
  obtain ⟨A, hA0, hAcont, hAker, hApos, hAconst, hAreal, hR, hJ, hJJ, hAadj, hfst, hB, hBn, hMn, hMB, hM,
    hJB, hMJ, hKpos0, hKpos⟩ := hop y xRef
  obtain ⟨-, hpath, hZm, K, hK, hK0, hKadd, -, -, -⟩ :=
    HalfTurnMarkov.half_turn_process hα hαβ hV hH hη hβη y xRef
  -- The facts on the path, for the fixed pair `(y, xRef)`.
  have old : ∀ (z : E × E) (w : ℕ → ℝ) (t : ℝ≥0) (n : ℕ) (a : ℝ≥0 × (E × E)),
      eventTime y xRef z (ε w) n ≤ t → (t : WithTop ℝ≥0) < eventTime y xRef z (ε w) (n + 1) →
      record y xRef z (ε w) n = Sum.inl a → Z' y xRef z t w = Φ y xRef ((t - a.1 : ℝ≥0) : ℝ) a.2 :=
    fun z w t n a h1 h2 h3 => hZ' y xRef z w t n a ⟨h1, h2⟩ h3
  have timeOf : ∀ (z : E × E) (w : ℕ → ℝ) (n : ℕ) (a : ℝ≥0 × (E × E)),
      record y xRef z (ε w) n = Sum.inl a → eventTime y xRef z (ε w) n = (a.1 : WithTop ℝ≥0) :=
    fun z w n a h => by change (record y xRef z (ε w) n).elim _ _ = _; rw [h]; rfl
  have unique : ∀ z : E × E, ∀ᵐ w ∂P, ∀ ζ : ℝ≥0 → E × E,
      (∀ (n : ℕ) (a : ℝ≥0 × (E × E)) (t : ℝ≥0), record y xRef z (ε w) n = Sum.inl a → a.1 ≤ t →
        (t : WithTop ℝ≥0) < eventTime y xRef z (ε w) (n + 1) → ζ t = Φ y xRef ((t : ℝ) - a.1) a.2) →
      ∀ t, ζ t = Z y xRef z t w := fun z => (hpath z).mono fun w h ζ => (h.2 ζ).1
  have Zmeas : Measurable fun a : (E × E) × ℝ≥0 × (ℕ → ℝ) => Z y xRef a.1 a.2.1 a.2.2 := hZm
  have Kmap : ∀ (t : ℝ≥0) (z : E × E), K t z = P.map (Z y xRef z t) := fun t => (hK t).2
  have Kold : ∀ (z : E × E) (t : ℝ≥0), Kphase (((y, xRef), z), t) = P.map (Z' y xRef z t) := hKphase y xRef
  have invOld : ∀ t : ℝ≥0,
      (Kphase.comap (fun z : E × E => (((y, xRef), z), t)) (by fun_prop)).Invariant (ν y) := hinv y xRef
  -- The facts on the operators.
  have An : ∀ t : ℝ≥0, ‖A t‖ ≤ 1 := fun t => (hAreal t).1
  have Areal : ∀ (t : ℝ≥0) (f : Lp ℝ 2 (ν y)),
      (∀ᵐ z ∂ν y, Integrable (fun w => f (Z' y xRef z t w)) P) ∧
      A t f =ᵐ[ν y] fun z => ∫ w, f (Z' y xRef z t w) ∂P := fun t f => by
    obtain ⟨h1, ⟨h2, h3⟩, -⟩ := (hAreal t).2 f (Lp.memLp f)
    refine ⟨h1, ?_⟩
    rw [Lp.toLp_coeFn] at h3
    rw [h3]; exact h2.coeFn_toLp
  have Aker : ∀ (t : ℝ≥0) (f : Lp ℝ 2 (ν y)),
      (∀ᵐ z ∂ν y, Integrable f (Kphase (((y, xRef), z), t))) ∧
      A t f =ᵐ[ν y] fun z => ∫ z', f z' ∂Kphase (((y, xRef), z), t) := hAker
  have Acont : ∀ f : Lp ℝ 2 (ν y), Tendsto (fun t : ℝ≥0 => A t f) (𝓝 0) (𝓝 f) := hAcont
  have fst_pres : MeasurePreserving Prod.fst (ν y) (q y) := hfst
  let J : Lp ℝ 2 (ν y) →L[ℝ] Lp ℝ 2 (ν y) :=
    (Lp.compMeasurePreservingₗᵢ ℝ (fun z : E × E => (z.1, -z.2)) hR).toContinuousLinearMap
  let B : Lp ℝ 2 (q y) →L[ℝ] Lp ℝ 2 (ν y) :=
    (Lp.compMeasurePreservingₗᵢ ℝ Prod.fst fst_pres).toContinuousLinearMap
  have Jreal : ∀ f : Lp ℝ 2 (ν y), J f =ᵐ[ν y] fun z => f (z.1, -z.2) := hJ
  have Aadj : ∀ t, (A t).adjoint = J.comp ((A t).comp J) := hAadj
  have Mreal : ∀ f : Lp ℝ 2 (ν y), B.adjoint f =ᵐ[q y] fun x => ∫ p, f (x, p) ∂stdGaussian E := fun f => by
    obtain ⟨-, h2, h3⟩ := hM f (Lp.memLp f)
    rw [Lp.toLp_coeFn] at h3
    have h3' : B.adjoint f = h2.toLp _ := h3
    rw [h3']; exact h2.coeFn_toLp
  have pos : ∀ t : ℝ≥0, (B.adjoint.comp ((A t).comp B)).adjoint = B.adjoint.comp ((A t).comp B) ∧
      ‖B.adjoint.comp ((A t).comp B)‖ ≤ 1 ∧ ∀ f : Lp ℝ 2 (q y),
        B.adjoint.comp ((A t).comp B) f =ᵐ[q y] fun x =>
          ∫ p, ∫ w, f (Z' y xRef (x, p) t w).1 ∂P ∂stdGaussian E := fun t => by
    obtain ⟨h1, h2, h3⟩ := hKpos t
    refine ⟨h1, h2, fun f => ?_⟩
    obtain ⟨-, -, h4, h5⟩ := h3 f (Lp.memLp f)
    rw [Lp.toLp_coeFn] at h5
    have h5' : B.adjoint.comp ((A t).comp B) f = h4.toLp _ := h5
    rw [h5']; exact h4.coeFn_toLp
  clear hZ' hpath hZm hKphase hinv hop hstart hpres hZ'm hAreal hAker hAcont hAadj hJ hM hKpos hKpos0 hApos hAconst
    hMJ hJB hMB hMn hBn hB hJJ
  clear_value Z eventTime record next τ Λ rate S Φ c ε
  have same : ∀ z : E × E, ∀ᵐ w ∂P, ∀ t : ℝ≥0, Z' y xRef z t w = Z y xRef z t w := fun z => by
    filter_upwards [unique z] with w hw
    refine hw (fun t => Z' y xRef z t w) fun n a t ha hat ht => ?_
    rw [old z w t n a ((timeOf z w n a ha).trans_le (WithTop.coe_le_coe.2 hat)) ht ha, NNReal.coe_sub hat]
  have kernel_eq : ∀ (z : E × E) (t : ℝ≥0), Kphase (((y, xRef), z), t) = K t z := fun z t => by
    rw [Kmap, Kold]; exact Measure.map_congr ((same z).mono fun w h => h t)
  have Kmarkov : ∀ t, IsMarkovKernel (K t) := fun t => (hK t).1
  have Kinv : ∀ t, (K t).Invariant (ν y) := fun t => by
    have e : K t = Kphase.comap (fun z : E × E => (((y, xRef), z), t)) (by fun_prop) := by
      ext z : 1
      rw [Kernel.comap_apply, kernel_eq]
    rw [e]; exact invOld t
  have Zt : ∀ t : ℝ≥0, Measurable fun a : (E × E) × (ℕ → ℝ) => Z y xRef a.1 t a.2 := fun t =>
    Zmeas.comp (measurable_fst.prodMk (measurable_const.prodMk measurable_snd))
  have pres : ∀ t : ℝ≥0, MeasurePreserving (fun a : (E × E) × (ℕ → ℝ) => Z y xRef a.1 t a.2)
      ((ν y).prod P) (ν y) := fun t => preserving_of_invariant (Kinv t) (Zt t) (Kmap t)
  have Aadd : ∀ s t, A (s + t) = (A s).comp (A t) := comp_of_kernel K Kinv hKadd A fun t f => by
    obtain ⟨h1, h2⟩ := Aker t f
    exact ⟨h1.mono fun z h => kernel_eq z t ▸ h, h2.trans (ae_of_all _ fun z => by simp only [kernel_eq])⟩
  -- The operators on the positions.
  have posZ : ∀ (t : ℝ≥0) (f : Lp ℝ 2 (q y)), B.adjoint.comp ((A t).comp B) f =ᵐ[q y] fun x =>
      ∫ p, ∫ w, f (Z y xRef (x, p) t w).1 ∂P ∂stdGaussian E := fun t f =>
    ((pos t).2.2 f).trans (ae_of_all _ fun x => integral_congr_ae (ae_of_all _ fun p =>
      integral_congr_ae ((same (x, p)).mono fun w h => by simp only [h t])))
  have transfer : ∀ (t : ℝ≥0) {r : E → Prop}, (∀ᵐ x ∂q y, r x) →
      ∀ᵐ x ∂q y, ∀ᵐ p ∂stdGaussian E, ∀ᵐ w ∂P, r (Z y xRef (x, p) t w).1 := fun t r h => by
    have h1 : ∀ᵐ a ∂(ν y).prod P, r (Z y xRef a.1 t a.2).1 :=
      (fst_pres.comp (pres t)).quasiMeasurePreserving.ae h
    exact Measure.ae_ae_of_ae_prod (Measure.ae_ae_of_ae_prod h1)
  refine ⟨hq, pres, A, J, B.adjoint, fun t f => ⟨?_, ?_⟩, Jreal, Mreal, Aadj, hA0, Aadd, An,
    fun f => continuous_orbit A Aadd An (Acont f), fun t => ?_⟩
  · filter_upwards [(Areal t f).1] with z hz
    exact hz.congr ((same z).mono fun w h => by simp only [h t])
  · exact (Areal t f).2.trans (ae_of_all _ fun z => integral_congr_ae ((same z).mono fun w h => by
      simp only [h t]))
  · intro T
    have hT : T = B.adjoint.comp ((A t).comp B) := by
      change B.adjoint.comp ((A t).comp B.adjoint.adjoint) = _
      rw [ContinuousLinearMap.adjoint_adjoint]
    rw [hT]
    refine ⟨(pos t).1, (pos t).2.1, posZ t, fun f hf => ?_, fun f hf => ?_⟩
    · filter_upwards [posZ t f, transfer t hf] with x hx h
      rw [hx]
      exact integral_nonneg_of_ae (h.mono fun p hp => integral_nonneg_of_ae hp)
    · filter_upwards [posZ t f, transfer t hf] with x hx h
      rw [hx, integral_congr_ae (g := fun _ => (1 : ℝ)) (h.mono fun p hp => by
        rw [integral_congr_ae hp]; simp)]
      simp

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnSemigroup
