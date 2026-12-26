import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedHalfTurnL2
import AutoSamplingTheory.ExampleCases.ProximalBPS.ReflectionL2

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepObservable

private theorem reflected_mixture_integral
    {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]
    [MeasurableSpace E] [BorelSpace E]
    (H : Kernel (E × E) E) (q : E → Measure E)
    (K : Kernel (E × E) (E × E)) (ρ : ℝ) (hρ : 0 ≤ ρ) (hρ' : 0 ≤ 1 - ρ)
    (law : ∀ z : E × E, K z =
      (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
        ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
        (Measure.dirac ((2 : ℝ) • z.1 - z.2)))
    [∀ y, SFinite (q y)] [IsMarkovKernel H]
    (z : E × E) (f : E × E → ℝ) (hint : Integrable f (K z)) :
    let y' := (2 : ℝ) • z.1 - z.2
    (∫ w, f w ∂K z) =
      ρ * (∫ x', f (x', y') ∂q y') + (1 - ρ) * (∫ x', f (x', y') ∂H (y', z.1)) := by
  intro y'
  rw [law, Measure.prod_dirac] at hint ⊢
  let embed := measurableEmbedding_prod_mk_right (β := E) y'
  obtain ⟨h₁, h₂⟩ := integrable_add_measure.mp (embed.integrable_map_iff.mp hint)
  change Integrable (fun u => f (u, y')) _ at h₁ h₂
  rw [embed.integral_map f, integral_add_measure h₁ h₂, integral_smul_measure,
    integral_smul_measure, ENNReal.toReal_ofReal hρ, ENNReal.toReal_ofReal hρ']
  rfl

/-- The first equality of (B.7) gives the reflected conditional mixture on observables.
Taking the Hilbert adjoint reverses the factors under the convention of Definition D.2. -/
theorem actual_one_step_observable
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
          A (Lp.const 2 J (1 : ℝ)) = Lp.const 2 J (1 : ℝ) ∧
          let F : E × E → E × E := fun z => (z.1, (2 : ℝ) • z.1 - z.2)
          let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
            (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
              ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
          ∃ U : Lp ℝ 2 J →ₗᵢ[ℝ] Lp ℝ 2 J,
            (∀ f, U f =ᵐ[J] f ∘ F) ∧ Function.Involutive U ∧ IsSelfAdjoint U.toContinuousLinearMap ∧
            (∀ f : Lp ℝ 2 J, (projY f : E × E → ℝ) =ᵐ[J]
              fun z => ∫ x', f (x', z.2) ∂q z.2) ∧
            ∃ C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J, ‖C‖ ≤ 1 ∧
              (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
                (∀ᵐ z ∂J, Integrable f (K z)) ∧
                (C (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z) ∧
              (∀ f : Lp ℝ 2 J, (∀ᵐ z ∂J, 0 ≤ f z) → ∀ᵐ z ∂J, 0 ≤ C f z) ∧
              C (Lp.const 2 J (1 : ℝ)) = Lp.const 2 J (1 : ℝ) ∧
              C = U.toContinuousLinearMap ∘L (ρ • projY + (1 - ρ) • A) ∧
              C.adjoint = (ρ • projY + (1 - ρ) • A) ∘L U.toContinuousLinearMap := by
  classical
  intro P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ J
  obtain ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone⟩ :=
    ActualAugmentedHalfTurnL2.actual_augmented_half_turn_l2 hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure μ := hμ
  let : IsProbabilityMeasure J := hJ
  let : IsMarkovKernel H := hHk
  let : IsMarkovKernel K := hK
  let : IsMarkovKernel R := hR
  have hrq (y : E) : R y = q y := hRq y
  let : ∀ y, SFinite (q y) := fun y => by rw [← hrq]; infer_instance
  refine ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, ?_⟩
  intro F projY
  obtain ⟨R₀, _, hR₀, U, hU, hUi, hUs, hProj, _⟩ :=
    ReflectionL2.actual_reflection_block_identities μ hη
  have hz := GibbsAugmentation.normalized_augmentation_density hα hV (fun x v => (hH x v).1) hη
  have hi : Integrable (fun x : E => Real.exp (-V x)) volume :=
    Integrable.of_integral_ne_zero hz.1.ne'
  have hR₀q (y : E) : R₀ y = q y := by
    rw [hR₀, show μ = (volume : Measure E).tilted (fun x => -V x) from rfl, tilted_tilted hi]
    congr 1
    funext x
    dsimp only [Pi.add_apply]
    ring
  have hProjq (f : Lp ℝ 2 J) : (projY f : E × E → ℝ) =ᵐ[J]
      fun z => ∫ u, f (u, z.2) ∂q z.2 := by
    simpa only [hR₀q] using hProj f
  obtain ⟨C, hnorm, hC, hpos, hone, _, _⟩ :=
    TechnicalLemmas.Probability.KernelL2.invariant_kernel_l2_operator J K hKinv
  refine ⟨U, hU, hUi, hUs, hProjq, C, hnorm, hC, hpos, hone, ?_⟩
  have hF : MeasurePreserving F J J :=
    ⟨by dsimp [F]; fun_prop, (GaussianReflection.reflection_preserves_augmentation μ η hη).2⟩
  let W := ρ • projY + (1 - ρ) • A
  have hCW : C = U.toContinuousLinearMap ∘L W := by
    ext f : 1
    apply Lp.ext
    have hCf := hC f (Lp.memLp f)
    have hAf := (hA f (Lp.memLp f)).2
    rw [Lp.toLp_coeFn] at hAf hCf
    have hw : (W f : E × E → ℝ) =ᵐ[J] fun z =>
        ρ * (∫ u, f (u, z.2) ∂q z.2) + (1 - ρ) * (∫ u, f (u, z.2) ∂H (z.2, z.1)) := by
      filter_upwards [Lp.coeFn_add (ρ • projY f) ((1 - ρ) • A f),
        Lp.coeFn_smul ρ (projY f), Lp.coeFn_smul (1 - ρ) (A f), hProjq f, hAf]
        with z hadd h₁ h₂ hp ha
      change (ρ • projY f + (1 - ρ) • A f : Lp ℝ 2 J) z = _
      rw [hadd]
      change (ρ • projY f : Lp ℝ 2 J) z + ((1 - ρ) • A f : Lp ℝ 2 J) z = _
      rw [h₁, h₂]
      change ρ * (projY f) z + (1 - ρ) * (A f) z = _
      rw [hp, ha]
    filter_upwards [hCf.1, hCf.2, hU (W f), hF.quasiMeasurePreserving.ae hw]
      with z hiK heC heU heW
    change C f z = U (W f) z
    rw [heC, heU]
    exact (reflected_mixture_integral H q K ρ hρpos.le (sub_nonneg.mpr hρlt.le)
      hKlaw z f hiK).trans heW.symm
  have hp : IsSelfAdjoint projY := by
    let m : MeasurableSpace (E × E) := MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)
    let _ : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    let : Fact (m ≤ Prod.instMeasurableSpace) := ⟨measurable_snd.comap_le⟩
    exact isSelfAdjoint_starProjection (lpMeas ℝ ℝ m 2 J)
  refine ⟨hCW, ?_⟩
  rw [hCW, ContinuousLinearMap.adjoint_comp]
  change star W ∘L star U.toContinuousLinearMap = W ∘L U.toContinuousLinearMap
  rw [hUs.star_eq]
  simp only [W, star_add, star_smul, star_trivial, hp.star_eq, hAself.star_eq]

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepObservable
