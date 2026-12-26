import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedKernelInvariance
import AutoSamplingTheory.TechnicalLemmas.Probability.KernelRetainedReversibility
import AutoSamplingTheory.TechnicalLemmas.Probability.KernelL2

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedHalfTurnL2

private theorem reversible_coordinate_change {X Y : Type*}
    [MeasurableSpace X] [MeasurableSpace Y]
    (e : X ≃ᵐ Y) {L : Kernel X X} {ν : Measure X} (hL : L.IsReversible ν) :
    ((L.comap e.symm e.symm.measurable).map e).IsReversible (ν.map e) := by
  let B := (L.comap e.symm e.symm.measurable).map e
  have law (x : X) (s : Set Y) (hs : MeasurableSet s) :
      B (e x) s = L x (e ⁻¹' s) := by
    simp [B, Kernel.map_apply' _ e.measurable _ hs, Kernel.comap_apply]
  intro s t hs ht
  change (∫⁻ y in s, B y t ∂ν.map e) = ∫⁻ y in t, B y s ∂ν.map e
  rw [setLIntegral_map hs (B.measurable_coe ht) e.measurable,
    setLIntegral_map ht (B.measurable_coe hs) e.measurable]
  simpa only [law _ _ ht, law _ _ hs] using hL (e.measurable hs) (e.measurable ht)

/-- The actual half-turn fixes the auxiliary coordinate and acts by (A.9) on joint real L².
The same path and conditional transition also witness the reflected one-step law (3.11). -/
theorem actual_augmented_half_turn_l2
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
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
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ : Measure E := stdGaussian E
    let M : E → Measure ((E × E) × (ℕ → ℝ)) := fun y => ((q y).prod γ).prod P
    let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let J : Measure (E × E) := Measure.map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    IsProbabilityMeasure μ ∧ ∃ jointProbability : IsProbabilityMeasure J,
    letI := jointProbability
    ∃ Z : E → E → (E × E) → ℝ≥0 → (ℕ → ℝ) → (E × E),
      Measurable (fun a : ((E × E) × (E × E)) × ℝ≥0 × (ℕ → ℝ) =>
        Z a.1.1.1 a.1.1.2 a.1.2 a.2.1 a.2.2) ∧
      (∀ y xRef : E, ∀ z₀ : E × E, ∀ sample : ℕ → ℝ, ∀ t : ℝ≥0,
        ∀ n : ℕ, ∀ a : ℝ≥0 × (E × E),
          eventTime y xRef z₀ (ε sample) n ≤ (t : WithTop ℝ≥0) →
          (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1) →
          record y xRef z₀ (ε sample) n = Sum.inl a →
          Z y xRef z₀ t sample = Φ y xRef ((t - a.1 : ℝ≥0) : ℝ) a.2) ∧
      (∀ y xRef : E, ∀ z₀ : E × E, ∀ sample : ℕ → ℝ, ∀ t : ℝ≥0,
        (¬ ∃ n : ℕ, eventTime y xRef z₀ (ε sample) n ≤ (t : WithTop ℝ≥0) ∧
          (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1)) →
          Z y xRef z₀ t sample = z₀) ∧
      (∀ y xRef : E, ∀ z₀ : E × E, ∀ᵐ sample ∂P,
        (∀ t : ℝ≥0, ∃ n : ℕ, ∃ a : ℝ≥0 × (E × E),
          eventTime y xRef z₀ (ε sample) n ≤ (t : WithTop ℝ≥0) ∧
          (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1) ∧
          record y xRef z₀ (ε sample) n = Sum.inl a ∧ a.1 ≤ t ∧
          ((t - a.1 : ℝ≥0) : WithTop ℝ≥0) < τ y xRef a.2 (ε sample n) ∧
          Z y xRef z₀ t sample = Φ y xRef ((t - a.1 : ℝ≥0) : ℝ) a.2) ∧
        Z y xRef z₀ 0 sample = z₀) ∧
      ∃ R : Kernel E E, IsMarkovKernel R ∧ (∀ y : E, R y = q y) ∧
      ∃ H : Kernel (E × E) E, IsMarkovKernel H ∧
      (∀ y : E, (H.comap (fun x : E => (y, x)) (by fun_prop)).IsReversible (q y)) ∧
      (∀ y x : E, H (y, x) = Measure.map
        (fun w : (E × E) × (ℕ → ℝ) => (Z y w.1.1 (x, w.1.2) tπ w.2).1)
        (M y)) ∧
      (∀ y x : E, Measure.map
        (fun w : (E × E) × (ℕ → ℝ) => Z y w.1.1 (x, w.1.2) 0 w.2)
        (M y) = (Measure.dirac x).prod γ) ∧
      (∀ y x : E, ∀ᵐ w ∂M y,
        Z y w.1.1 (x, w.1.2) 0 w.2 = (x, w.1.2) ∧
        ∃ n : ℕ, ∃ a : ℝ≥0 × (E × E),
          eventTime y w.1.1 (x, w.1.2) (ε w.2) n ≤ (tπ : WithTop ℝ≥0) ∧
          (tπ : WithTop ℝ≥0) < eventTime y w.1.1 (x, w.1.2) (ε w.2) (n + 1) ∧
          record y w.1.1 (x, w.1.2) (ε w.2) n = Sum.inl a ∧ a.1 ≤ tπ ∧
          ((tπ - a.1 : ℝ≥0) : WithTop ℝ≥0) < τ y w.1.1 a.2 (ε w.2 n) ∧
          Z y w.1.1 (x, w.1.2) tπ w.2 = Φ y w.1.1 ((tπ - a.1 : ℝ≥0) : ℝ) a.2) ∧
      (J.map Prod.swap).IsCondKernel R ∧
      ∃ K : Kernel (E × E) (E × E), IsMarkovKernel K ∧ K.Invariant J ∧
        (∀ z : E × E, K z =
          (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
            ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
          (Measure.dirac ((2 : ℝ) • z.1 - z.2))) ∧
      ∃ B : Kernel (E × E) (E × E), IsMarkovKernel B ∧
        (∀ z : E × E, B z = (H (z.2, z.1)).prod (Measure.dirac z.2)) ∧
        B.IsReversible J ∧
        ∃ A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J, IsSelfAdjoint A ∧ ‖A‖ ≤ 1 ∧
          (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
            (∀ᵐ z ∂J, Integrable (fun x' => f (x', z.2)) (H (z.2, z.1))) ∧
            (A (hf.toLp f) : E × E → ℝ) =ᵐ[J]
              fun z => ∫ x', f (x', z.2) ∂H (z.2, z.1)) ∧
          (∀ f : Lp ℝ 2 J, (∀ᵐ z ∂J, 0 ≤ f z) → ∀ᵐ z ∂J, 0 ≤ A f z) ∧
          A (Lp.const 2 J (1 : ℝ)) = Lp.const 2 J (1 : ℝ) := by
  classical
  intro P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ J
  obtain ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw⟩ :=
    ActualAugmentedKernelInvariance.actual_augmented_kernel_invariant
      hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure J := hJ
  let : IsMarkovKernel R := hR
  let : IsMarkovKernel H := hHk
  refine ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, ?_⟩
  let ν := J.map Prod.swap
  let : IsProbabilityMeasure ν := Measure.isProbabilityMeasure_map measurable_swap.aemeasurable
  let : ν.IsCondKernel R := hcond
  let L := (Kernel.deterministic Prod.fst measurable_fst) ×ₖ H
  have hL : L.IsReversible ν := by
    have hfibre : ∀ y, (H.comap (fun x => (y, x)) (by fun_prop)).IsReversible (R y) :=
      fun y => hRq y ▸ hHrev y
    have hlift := TechnicalLemmas.Probability.KernelRetainedReversibility.retained_coordinate_isReversible
      ν.fst R H (Filter.Eventually.of_forall hfibre)
    rwa [ν.disintegrate R] at hlift
  let B := (L.comap Prod.swap measurable_swap).map Prod.swap
  let : IsMarkovKernel B := Kernel.IsMarkovKernel.map _ measurable_swap
  have hrev : B.IsReversible J := by
    have he := reversible_coordinate_change (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E) hL
    change B.IsReversible ((J.map Prod.swap).map Prod.swap) at he
    simpa only [Measure.map_map measurable_swap measurable_swap, Prod.swap_swap_eq,
      Measure.map_id] using he
  have hB (z : E × E) : B z = (H (z.2, z.1)).prod (Measure.dirac z.2) := by
    rw [show B z = (L z.swap).map Prod.swap by
      rw [Kernel.map_apply _ measurable_swap, Kernel.comap_apply]]
    rw [show L z.swap = (Measure.dirac z.2).prod (H (z.2, z.1)) by
      rw [Kernel.prod_apply, Kernel.deterministic_apply]; rfl, Measure.prod_swap]
  obtain ⟨A, hnorm, hrep, hpos, hone, _, hself⟩ :=
    TechnicalLemmas.Probability.KernelL2.invariant_kernel_l2_operator J B hrev.invariant
  refine ⟨B, inferInstance, hB, hrev, A, hself hrev, hnorm, ?_, hpos, hone⟩
  intro f hf
  obtain ⟨hint, hae⟩ := hrep f hf
  constructor
  · filter_upwards [hint] with z hz
    rw [hB, Measure.prod_dirac] at hz
    exact (measurableEmbedding_prod_mk_right (β := E) z.2).integrable_map_iff.mp hz
  · filter_upwards [hae] with z hz
    rw [hz, hB, Measure.prod_dirac]
    exact (measurableEmbedding_prod_mk_right (β := E) z.2).integral_map f

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedHalfTurnL2
