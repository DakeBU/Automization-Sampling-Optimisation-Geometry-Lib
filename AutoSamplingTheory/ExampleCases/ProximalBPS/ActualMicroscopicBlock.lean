import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepDensity

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock

/-- The actual half-turn fixes the conditional projection and preserves its kernel.
Its compression gives the second equality in (B.7) and the microscopic norm bound. -/
theorem actual_microscopic_block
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
              let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
              let D := Q ∘L A ∘L Q
              A ∘L projY = projY ∧ projY ∘L A = projY ∧ D = A - projY ∧
                IsSelfAdjoint D ∧ C = U.toContinuousLinearMap ∘L (projY + (1 - ρ) • D) ∧
                (∀ f : Lp ℝ 2 J, projY f = 0 →
                  projY (A f) = 0 ∧ D f = A f ∧ ‖D f‖ ≤ ‖f‖ ∧
                    ‖C f‖ ≤ (1 - ρ) * ‖f‖) ∧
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
    hC, hCpos, hCone, hCB, hCadj, hCadjOne, hdensity⟩ :=
    ActualOneStepDensity.actual_one_step_density hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure J := hJ
  let : IsMarkovKernel H := hHk
  refine ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, ?_⟩
  intro F projY
  refine ⟨U, hU, hUi, hUs, hProj, C, hCnorm, hC, hCpos, hCone, hCB, hCadj, hCadjOne, ?_⟩
  intro Q D
  have hAP : A ∘L projY = projY := by
    ext f : 1
    let b : E × E → ℝ := fun z => ∫ u, f (u, z.2) ∂q z.2
    have hb : (projY f : E × E → ℝ) =ᵐ[J] b := hProj f
    have hm : MemLp b 2 J := (memLp_congr_ae hb).mp (Lp.memLp _)
    have he : hm.toLp b = projY f := Lp.ext (hm.coeFn_toLp.trans hb.symm)
    have ha := (hA b hm).2
    rw [he] at ha
    apply Lp.ext
    filter_upwards [ha, hb] with z hAz hPz
    change A (projY f) z = projY f z
    rw [hAz, hPz]
    simp [b, measureReal_def]
  have hp : IsSelfAdjoint projY ∧ projY ∘L projY = projY := by
    let m : MeasurableSpace (E × E) := MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)
    let _ : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    let : Fact (m ≤ Prod.instMeasurableSpace) := ⟨measurable_snd.comap_le⟩
    exact ⟨isSelfAdjoint_starProjection (lpMeas ℝ ℝ m 2 J),
      (lpMeas ℝ ℝ m 2 J).isIdempotentElem_starProjection⟩
  have hPA : projY ∘L A = projY := by
    have h := congrArg (fun L : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J => L.adjoint) hAP
    simpa only [ContinuousLinearMap.adjoint_comp, hp.1.adjoint_eq, hAself.adjoint_eq] using h
  have hD : D = A - projY := by
    change (1 - projY) * A * (1 - projY) = A - projY
    change A * projY = projY at hAP
    change projY * A = projY at hPA
    have hPP : projY * projY = projY := hp.2
    rw [sub_mul, one_mul, hPA, mul_sub, mul_one, sub_mul, hAP, hPP, sub_self, sub_zero]
  have hblock : C = U.toContinuousLinearMap ∘L (projY + (1 - ρ) • D) := by
    rw [hCB, hD]
    congr 1
    module
  refine ⟨hAP, hPA, hD, hD ▸ hAself.sub hp.1, hblock, ?_, hdensity⟩
  intro f hf
  have hclosed : projY (A f) = 0 := (congrArg (fun L : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J => L f) hPA).trans hf
  have hDf : D f = A f := by simp [hD, hf]
  have hn : ‖D f‖ ≤ ‖f‖ := by
    rw [hDf]
    exact (A.le_opNorm f).trans ((mul_le_mul_of_nonneg_right hAnorm (norm_nonneg f)).trans_eq (one_mul _))
  refine ⟨hclosed, hDf, hn, ?_⟩
  rw [hblock, ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    U.norm_map, add_apply, hf, zero_add, smul_apply,
    norm_smul, Real.norm_eq_abs, abs_of_nonneg (sub_nonneg.mpr hρlt.le)]
  exact mul_le_mul_of_nonneg_left hn (sub_nonneg.mpr hρlt.le)

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock
