import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepObservable
import Mathlib.MeasureTheory.Measure.Decomposition.RadonNikodym

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal InnerProductSpace

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepDensity

private theorem adjoint_density
    {X : Type*} [MeasurableSpace X] (J : Measure X) [IsProbabilityMeasure J]
    (K : Kernel X X) [IsMarkovKernel K] (C : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J)
    (hC : ∀ f : X → ℝ, ∀ hf : MemLp f 2 J,
      (C (hf.toLp f) : X → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z)
    (ν : Measure X) [IsProbabilityMeasure ν] (hac : ν ≪ J)
    (hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J) :
    let g := C.adjoint (hd.toLp (fun z => (ν.rnDeriv J z).toReal))
    (∀ᵐ z ∂J, 0 ≤ g z) ∧ (∫ z, g z ∂J) = 1 ∧
      K ∘ₘ ν = J.withDensity (fun z => ENNReal.ofReal (g z)) ∧
      (fun z => ((K ∘ₘ ν).rnDeriv J z).toReal) =ᵐ[J] g := by
  classical
  intro g
  have hset (s : Set X) (hs : MeasurableSet s) :
      (∫ z in s, g z ∂J) = (K ∘ₘ ν).real s := by
    let i := indicatorConstLp 2 hs (measure_ne_top J s) (1 : ℝ)
    have hrow : (C i : X → ℝ) =ᵐ[J] fun z => (K z).real s := by
      exact (hC (s.indicator fun _ => (1 : ℝ))
        (memLp_indicator_const 2 hs 1 (Or.inr (measure_ne_top J s)))).trans
        (ae_of_all _ fun z => integral_indicator_one hs)
    calc
      (∫ z in s, g z ∂J) = ⟪i, g⟫_ℝ :=
        (L2.inner_indicatorConstLp_one hs (measure_ne_top J s) g).symm
      _ = ∫ z, (ν.rnDeriv J z).toReal * (K z).real s ∂J := by
        rw [show g = C.adjoint (hd.toLp _) from rfl,
          ContinuousLinearMap.adjoint_inner_right, L2.inner_def]
        apply integral_congr_ae
        filter_upwards [hrow, hd.coeFn_toLp] with z hr hh
        simp only [RCLike.inner_apply, conj_trivial, hr, hh]
      _ = ∫ z, (K z).real s ∂ν := integral_toReal_rnDeriv_mul hac
      _ = (K ∘ₘ ν).real s := by
        rw [measureReal_def, Measure.bind_apply hs K.aemeasurable]
        exact integral_toReal (K.measurable_coe hs).aemeasurable
          (ae_of_all _ fun z => measure_lt_top (K z) s)
  have hi : Integrable (g : X → ℝ) J := (Lp.memLp g).integrable (by norm_num)
  have hn : 0 ≤ᵐ[J] (g : X → ℝ) :=
    ae_nonneg_of_forall_setIntegral_nonneg hi fun s hs _ => (hset s hs).symm ▸ ENNReal.toReal_nonneg
  have he : K ∘ₘ ν = J.withDensity (fun z => ENNReal.ofReal (g z)) := by
    ext s hs
    rw [withDensity_apply _ hs, ← ofReal_integral_eq_lintegral_ofReal hi.integrableOn
      (ae_restrict_of_ae hn), hset s hs, measureReal_def,
      ENNReal.ofReal_toReal (measure_ne_top _ _)]
  refine ⟨hn, ?_, he, ?_⟩
  · simpa [measureReal_def] using hset Set.univ MeasurableSet.univ
  · have hr := Measure.rnDeriv_withDensity₀ J (Lp.aestronglyMeasurable g).aemeasurable.ennreal_ofReal
    rw [he]
    filter_upwards [hr, hn] with z hz hpos
    exact (congrArg ENNReal.toReal hz).trans (ENNReal.toReal_ofReal hpos)

/-- The adjoint of the actual one-step observable operator transports every probability
with square-integrable density under (3.11), as in Definition D.2. -/
theorem actual_one_step_density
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
              C.adjoint = (ρ • projY + (1 - ρ) • A) ∘L U.toContinuousLinearMap ∧
              C.adjoint (Lp.const 2 J (1 : ℝ)) = Lp.const 2 J (1 : ℝ) ∧
              ∀ ν : Measure (E × E), IsProbabilityMeasure ν → ν ≪ J →
                ∀ hd : MemLp (fun z => (ν.rnDeriv J z).toReal) 2 J,
                let g := C.adjoint (hd.toLp (fun z => (ν.rnDeriv J z).toReal))
                (∀ᵐ z ∂J, 0 ≤ g z) ∧ (∫ z, g z ∂J) = 1 ∧
                  K ∘ₘ ν = J.withDensity (fun z => ENNReal.ofReal (g z)) ∧
                  (fun z => ((K ∘ₘ ν).rnDeriv J z).toReal) =ᵐ[J] g := by
  classical
  intro P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ J
  obtain ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, U, hU, hUi, hUs, hProj, C, hCnorm,
    hC, hCpos, hCone, hCB, hCadj⟩ :=
    ActualOneStepObservable.actual_one_step_observable hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure J := hJ
  let : IsMarkovKernel K := hK
  refine ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, ?_⟩
  intro F projY
  refine ⟨U, hU, hUi, hUs, hProj, C, hCnorm, hC, hCpos, hCone, hCB, hCadj, ?_, ?_⟩
  · have hself : (fun z => (J.rnDeriv J z).toReal) =ᵐ[J] fun _ => (1 : ℝ) := by
      filter_upwards [J.rnDeriv_self] with z hz
      simp [hz]
    have hd := (memLp_congr_ae hself).2 (memLp_const (μ := J) (p := 2) (1 : ℝ))
    have hclass : hd.toLp _ = Lp.const 2 J (1 : ℝ) := by
      apply Lp.ext
      exact hd.coeFn_toLp.trans (hself.trans (Lp.coeFn_const (p := 2) (μ := J) (c := (1 : ℝ))).symm)
    have hr := (adjoint_density J K C (fun f hf => (hC f hf).2) J
      Measure.AbsolutelyContinuous.rfl hd).2.2.2
    rw [show K ∘ₘ J = J from hKinv.def, hclass] at hr
    exact Lp.ext (hr.symm.trans (hself.trans (Lp.coeFn_const (p := 2) (μ := J) (c := (1 : ℝ))).symm))
  · intro ν hν hac hd
    let : IsProbabilityMeasure ν := hν
    exact adjoint_density J K C (fun f hf => (hC f hf).2) ν hac hd

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepDensity
