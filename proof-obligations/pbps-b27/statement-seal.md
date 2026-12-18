# PBPS actual update components statement seal v2

Chen–Chewi–Lu–Zhang, [arXiv:2609.06905v1, Appendix B.4](https://arxiv.org/html/2609.06905v1#A2.E27). The selected region is the actual-versus-ideal difference and residual split preceding (B.27), and both components in (B.27). The local identity uses the standing Hessian sandwich, η > 0, βη ≤ 1 for the centered polar construction, and 0 < ρ < 1 for the actual transition. This extends the algebraic identity from B.4's βη ≤ c₀ and B.3's ρ ≤ 1/2. No estimate of the later decay rate is inferred from these parameter ranges.

The observable C represents the literal simulated transition and H the actual conditional terminal kernel. The source uses U for common reflection and P for conditional projection. Lean's `projY`, `A`, `Q`, `D`, `R0` represent P, the half-turn operator, I−P, QHQ, and Q with microscopic codomain, respectively. The polar map W is the isometric factor of the off-diagonal block on centered macroscopic L². Its adjoint acts on the actual microscopic residual. Both projected comparisons use one W, one U and one law J. The first is read in ambient L² via `incl`, since both projected terms lie there. The ideal observable is the literal U(P−Q)f. The displayed results are identities of equivalence classes; pointwise representatives are used only to identify U and the kernel action.

Binder audit. `E`, Hilbert/finite-dimensional/Borel instances and real coefficients provide source and typing context. `hα`, `hαβ`, `hV`, `hH`, `hη`, `hβη`, `hρpos`, `hρlt` express the stated analytic and kernel ranges. The nested universal f and its zero integral give centered L², as in the source. The path, kernel, observable, spectral witnesses, and residual are all produced, never supplied. Endpoint, decay, warm starts, and expected work are outside the statement.

V1 failed the statement-only elaboration probe because implicit measurable-space inference selected the sub-sigma algebra for the ambient product. V2 pins the existing product instance, as in the centered projection parent. The mathematical statement is unchanged.

Signature SHA-256 (LF, including terminal newline) `7ed3fc01ce7ec968e941c0a867c5c6b7fb8952f0b5d947ec32d758bf0f125d93`.

```lean
theorem actual_update_components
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
                    ∃ W : HP0 →L[ℝ] Hperp,
                      W.adjoint ∘L W = 1 ∧
                      (∀ u : HP0, (W (Γ0 u) : L) = Q (U (incl u))) ∧
                      ∃ R0 : L →L[ℝ] Hperp,
                        (∀ u : L, (R0 u : L) = Q u) ∧
                        ∀ f : L, (∫ z, f z ∂J) = 0 →
                          let g := U (projY f - Q f)
                          let fperp := R0 f
                          let w := ρ • fperp + (1 - ρ) • (fperp + R0 (D fperp))
                          let r := W.adjoint (fperp + R0 (D fperp))
                          let rρ := W.adjoint w
                          rρ = ρ • W.adjoint fperp + (1 - ρ) • r ∧
                          C f - g = U (w : L) ∧
                          projY (C f) = projY g + incl (Γ0 rρ) ∧
                          W.adjoint (R0 (C f)) = W.adjoint (R0 g) - A0 rρ
```
