import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualUpdateComponents
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualCorrectorPerturbation
import AutoSamplingTheory.TechnicalLemmas.Measure.L2RealSquareRootUnique

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped ENNReal NNReal RealInnerProductSpace

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepCorrector

noncomputable section

set_option maxHeartbeats 16000000

/-- Identify centered positive roots by applying uniqueness on the original
real L² space to their zero extensions along the same isometry. -/
private theorem centered_roots_eq {Ω M : Type*} [MeasurableSpace Ω]
    [NormedAddCommGroup M] [InnerProductSpace ℝ M] [CompleteSpace M]
    (μ : Measure Ω) (ι : M →ₗᵢ[ℝ] Lp ℝ 2 μ)
    (G G' : M →L[ℝ] M) (hG : G.IsPositive) (hG' : G'.IsPositive)
    (hSq : G * G = G' * G') : G = G' := by
  let j := ι.toContinuousLinearMap
  have hj (x : M) : j.adjoint (j x) = x :=
    DFunLike.congr_fun ι.adjoint_comp_self x
  let lift (D : M →L[ℝ] M) := j ∘L D ∘L j.adjoint
  have hLiftSq : lift G * lift G = lift G' * lift G' := by
    apply ContinuousLinearMap.ext
    intro x
    change j (G (j.adjoint (j (G (j.adjoint x))))) =
      j (G' (j.adjoint (j (G' (j.adjoint x)))))
    rw [hj, hj]
    exact congrArg j (DFunLike.congr_fun hSq (j.adjoint x))
  have hLift := TechnicalLemmas.Measure.L2RealSquareRootUnique.positive_square_roots_unique
    μ (lift G) (lift G') (hG.conj_adjoint j) (hG'.conj_adjoint j) hLiftSq
  apply ContinuousLinearMap.ext
  intro x
  apply ι.injective
  change j (G x) = j (G' x)
  have hx := DFunLike.congr_fun hLift (j x)
  change j (G (j.adjoint (j x))) = j (G' (j.adjoint (j x))) at hx
  simpa only [hj] using hx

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

/-- Exact change of the centered corrector under the literal PBPS step,
arXiv:2609.06905v1, Appendix B.3, equation (B.28). -/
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
    actual_one_step_corrector_statement hα hαβ hV hH hη hβη ρ hρpos hρlt := by
  unfold actual_one_step_corrector_statement
  classical
  intro P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ J
  obtain ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, hUpdate⟩ :=
    ActualUpdateComponents.actual_update_components hα hαβ hV hH hη hβη ρ hρpos hρlt
  let _ : IsProbabilityMeasure J := hJ
  refine ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, ?_⟩
  intro F projY
  obtain ⟨U, hU, hUi, hUs, hProj, C, hCnorm, hC, hCpos, hCone, hCB, hBlocks⟩ := hUpdate
  refine ⟨U, hU, hUi, hUs, hProj, C, hCnorm, hC, hCpos, hCone, hCB, ?_⟩
  intro L mY HP Q D
  let _ : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  let _ : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  obtain ⟨e, he, oneY, honeY, A0, Γ0, hA0, hΓ0, hSquare, W, hW, hWΓ,
    R0, hR0, hShift⟩ := hBlocks
  refine ⟨e, he, oneY, honeY, ?_⟩
  let HP0 := (innerSL ℝ (e oneY)).ker
  let _ : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  let _ : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  let _ : CompleteSpace HP0 := (innerSL ℝ (e oneY)).isClosed_ker.completeSpace_coe
  let Hperp := projY.ker
  let _ : NormedAddCommGroup Hperp := Hperp.normedAddCommGroup
  let _ : InnerProductSpace ℝ Hperp := Hperp.innerProductSpace
  let _ : CompleteSpace Hperp := projY.isClosed_ker.completeSpace_coe
  let incl : HP0 →L[ℝ] L := HP.subtypeL ∘L HP0.subtypeL
  change HP0 →L[ℝ] HP0 at A0 Γ0
  change HP0 →L[ℝ] Hperp at W
  change L →L[ℝ] Hperp at R0

  -- Match the canonical pullbacks before comparing the centered blocks.
  have hCorrector := ActualCorrectorPerturbation.actual_corrector_perturbation
    (E := E) hα hαβ hV hH hη hβη
  obtain ⟨_, _, _, _, hPfix', S'', _, _, _, _, _, e'', he'', U'', hU'', _, _,
    T', _, _, _, _, _, _, Γ, _, _, _, _, _, _, _, q', hq', _, _, hCenterTail⟩ := hCorrector
  have heSame : e'' = e := by
    apply LinearIsometryEquiv.ext
    intro u
    exact Subtype.ext ((he'' u).trans (he u).symm)
  subst e''
  have hUSame : U'' = U := by
    apply LinearIsometry.ext
    intro f
    exact Lp.ext ((hU'' f).trans (hU f).symm)
  subst U''
  have hqSame : q' = oneY := Lp.ext (hq'.trans honeY.symm)
  subst q'
  obtain ⟨_, _, _, Γ', _, hΓ', _, _, Inv, hInvΓ, hΓInv, _, _,
    A', hA', _, _, hSquare', _, B', hB', W', _, hB'W', _, _, R', hR',
    _, _, _, hEnergy⟩ := hCenterTail
  change HP0 →L[ℝ] HP0 at A' Γ' Inv
  change HP0 →L[ℝ] Hperp at B' W'
  change L →L[ℝ] Hperp at R'
  have hR0Same : R' = R0 := by
    apply ContinuousLinearMap.ext
    intro f
    exact Subtype.ext ((hR' f).trans (hR0 f).symm)
  subst R'
  have hA0Same : A' = A0 := by
    apply ContinuousLinearMap.ext
    intro f
    exact Subtype.ext ((hA' f).trans (hA0 f).symm)
  subst A'
  have hΓSame : Γ' = Γ0 := by
    apply centered_roots_eq J.snd (e.symm.toLinearIsometry.comp HP0.subtypeₗᵢ)
      Γ' Γ0 hΓ' hΓ0
    exact add_left_cancel (hSquare'.trans hSquare.symm)
  subst Γ'
  have hW0Same : W' = W := by
    apply ContinuousLinearMap.ext
    intro u
    have hInvApply : Γ0 (Inv u) = u := DFunLike.congr_fun hΓInv u
    apply Subtype.ext
    rw [← hInvApply, ← show B' (Inv u) = W' (Γ0 (Inv u)) from
      DFunLike.congr_fun hB'W' (Inv u), hWΓ]
    have hPB : projY (incl (Inv u)) = incl (Inv u) := hPfix' (Inv u : HP)
    change (B' (Inv u) : L) = Q (U (incl (Inv u)))
    exact (hB' (Inv u)).trans (congrArg (fun x : L => Q (U x)) hPB)
  rw [hW0Same] at hEnergy

  -- Add the ideal change and the change from the one actual coordinate shift.
  refine ⟨A0, Γ0, hA0, hΓ0, hSquare, Inv, hInvΓ, hΓInv, W, hW, hWΓ, R0, hR0, ?_⟩
  intro f hf
  let g := U (projY f - Q f)
  let fperp := R0 f
  let fV := W.adjoint fperp
  let gV := W.adjoint (R0 g)
  let kV := W.adjoint (R0 (C f))
  let rρ := W.adjoint (ρ • fperp + (1 - ρ) • (fperp + R0 (D fperp)))
  let Fcorr : HP0 → HP0 → ℝ := fun u v =>
    (‖u‖ ^ 2 - ‖v‖ ^ 2) / 2 - inner ℝ (A0 (Inv u)) v
  obtain ⟨_, _, hMacro, hMicro⟩ := hShift f hf
  change projY (C f) = projY g + incl (Γ0 rρ) at hMacro
  change kV = gV - A0 rρ at hMicro
  obtain ⟨fP, hfP, _, _, _, _, _, gP, hgP, _, _, _, hIdeal, hPerturb⟩ := hEnergy f hf
  have hfIncl : incl fP = projY f := congrArg (fun u : HP => (u : L)) hfP
  have hgIncl : incl gP = projY g := congrArg (fun u : HP => (u : L)) hgP
  change Fcorr gP gV - Fcorr fP fV = -‖fP‖ ^ 2 + ‖fV‖ ^ 2 at hIdeal
  let kP := gP + Γ0 rρ
  have hkIncl : incl kP = projY (C f) := by
    simp only [kP, map_add, hgIncl, hMacro]
  have hError : Fcorr kP kV - Fcorr gP gV = inner ℝ gP (Inv rρ) + ‖rρ‖ ^ 2 / 2 := by
    rw [hMicro]
    exact hPerturb gP gV rρ
  refine ⟨fP, gP, kP, hfIncl, hgIncl, hkIncl, ?_⟩
  change Fcorr kP kV - Fcorr fP fV =
    -‖fP‖ ^ 2 + ‖fV‖ ^ 2 + inner ℝ gP (Inv rρ) + ‖rρ‖ ^ 2 / 2
  calc
    Fcorr kP kV - Fcorr fP fV =
        (Fcorr kP kV - Fcorr gP gV) + (Fcorr gP gV - Fcorr fP fV) := by ring
    _ = _ := by rw [hError, hIdeal]; ring

end

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepCorrector

#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepCorrector.actual_one_step_corrector
