# PBPS (B.28) Statement Seal v2

Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, [Appendix B.3, proof of Lemma B.4, (B.28)](https://arxiv.org/html/2609.06905v1#A2.E28). The exact source topology and surrounding proof anchors are in [source-topology.md](source-topology.md).

The declared observable `C f` is the literal reflected time-π PBPS update. The ideal reference is `g = U (projY f - Q f)`. The source's microscopic adjoint coordinates are `W.adjoint (R0 f)` and its analogues at g and Cf. The same centered positive root Γ0 and its two-sided inverse `Inv` define the scalar corrector before and after the update. The actual macroscopic components are identified by their inclusions equalling the projections of f, g and Cf, respectively. In particular the output is read from the actual chain. The residual is defined from W, f and the same literal half-turn block, and is not a caller input.

Binder audit. The finite-dimensional real inner-product Borel space supplies the source Euclidean geometry and its formal type data. Source standing assumptions are C² and the two-sided Hessian bounds with 0 < α ≤ β, η > 0 and centered f. The broader local algebraic ranges 0 < ρ < 1 and βη ≤ 1 are inherited from the two actual constructors, and the source (B.28) is the restriction to ρ ≤ 1/2 and βη ≤ c₀ ≤ 1/16. No estimates from the wider parameter range are asserted. The ambient product sigma algebra, closed subspaces, and probability instances expose formal data already determined by the model. Every kernel, projection, isometry, inverse and equation used as a proof ingredient is an internal witness or checked producer fact. No quantitative half-turn estimate or Lyapunov decay is asserted.

Version 1 passed the Π-type probe (SHA-256 `f73773aabad597f9f28fa51006b7c75cf4bd404082574c57423c32c3a2df4c1d`) but the direct theorem-header elaborator reported an unknown free variable, including before the first proof decomposition. Version 2 stores the same proposition in a private literal `Prop` definition. It adds explicit type annotations for the three polar expressions and removes an unused ideal polar abbreviation. The private definition exposes no theorem-shaped assumption and is unfolded in the proof. Lean 4.33.0 checked the complete proposition definition in the statement-only probe (SHA-256 `f314de912024f1565bd4546dd023b418d869a2e8a77f765690e3096e65541a98`). The exact version 2 definition and theorem signature (LF, terminal newline) have SHA-256 `37b37f64205ea6c52fe6f222a6f09f004364d19111e7f1143fbece6352014e57`.

```lean
private def actual_one_step_corrector_statement
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1)
    : Prop :=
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
              let L := Lp ℝ 2 J
              let mY := MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)
              letI : MeasurableSpace (E × E) := Prod.instMeasurableSpace
              letI : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) :=
                ⟨measurable_snd.comap_le⟩
              let HP := lpMeas ℝ ℝ mY 2 J
              let Q : L →L[ℝ] L := 1 - projY
              let D := Q ∘L A ∘L Q
              ∃ e : Lp ℝ 2 J.snd ≃ₗᵢ[ℝ] HP,
                (∀ u : Lp ℝ 2 J.snd, (e u : L) =
                  Lp.compMeasurePreservingₗᵢ ℝ Prod.snd
                    (show MeasurePreserving (Prod.snd : E × E → E) J J.snd from
                      ⟨measurable_snd, rfl⟩) u) ∧
                ∃ oneY : Lp ℝ 2 J.snd,
                  (oneY : E → ℝ) =ᵐ[J.snd] (fun _ => (1 : ℝ)) ∧
                  let HP0 := (innerSL ℝ (e oneY)).ker
                  letI : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
                  letI : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
                  letI : CompleteSpace HP0 := (innerSL ℝ (e oneY)).isClosed_ker.completeSpace_coe
                  let Hperp := projY.ker
                  letI : NormedAddCommGroup Hperp := Hperp.normedAddCommGroup
                  letI : InnerProductSpace ℝ Hperp := Hperp.innerProductSpace
                  letI : CompleteSpace Hperp := projY.isClosed_ker.completeSpace_coe
                  let incl : HP0 →L[ℝ] L := HP.subtypeL ∘L HP0.subtypeL
                  ∃ A0 Γ0 : HP0 →L[ℝ] HP0,
                    (∀ u : HP0, (A0 u : HP) =
                      HP.orthogonalProjectionOnto (U (incl u))) ∧
                    Γ0.IsPositive ∧ A0 * A0 + Γ0 * Γ0 = 1 ∧
                    ∃ Inv : HP0 →L[ℝ] HP0,
                      Inv * Γ0 = 1 ∧ Γ0 * Inv = 1 ∧
                    ∃ W : HP0 →L[ℝ] Hperp,
                      W.adjoint ∘L W = 1 ∧
                      (∀ u : HP0, (W (Γ0 u) : L) = Q (U (incl u))) ∧
                      ∃ R0 : L →L[ℝ] Hperp,
                        (∀ u : L, (R0 u : L) = Q u) ∧
                        ∀ f : L, (∫ z, f z ∂J) = 0 →
                          let fperp := R0 f
                          let fV : HP0 := W.adjoint fperp
                          let g := U (projY f - Q f)
                          let kV : HP0 := W.adjoint (R0 (C f))
                          let rρ : HP0 := W.adjoint
                            (ρ • fperp + (1 - ρ) • (fperp + R0 (D fperp)))
                          let corrector : HP0 → HP0 → ℝ := fun u v =>
                            (‖u‖ ^ 2 - ‖v‖ ^ 2) / 2 - inner ℝ (A0 (Inv u)) v
                          ∃ fP gP kP : HP0,
                            incl fP = projY f ∧ incl gP = projY g ∧ incl kP = projY (C f) ∧
                            corrector kP kV - corrector fP fV =
                              -‖fP‖ ^ 2 + ‖fV‖ ^ 2 + inner ℝ gP (Inv rρ) + ‖rρ‖ ^ 2 / 2

theorem actual_one_step_corrector
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    actual_one_step_corrector_statement hα hαβ hV hH hη hβη ρ hρpos hρlt
```
