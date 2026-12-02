import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock
import AutoSamplingTheory.ExampleCases.ProximalBPS.ReflectionIntertwining

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped ENNReal NNReal RealInnerProductSpace

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualUpdateComponents

noncomputable section

set_option maxHeartbeats 4000000

/-- Operator algebra for the two components after the actual witnesses have
been identified. All block identities are supplied by the checked parents. -/
private theorem compare_update_blocks {L M : Type*}
    [NormedAddCommGroup L] [InnerProductSpace ℝ L] [CompleteSpace L]
    [NormedAddCommGroup M] [InnerProductSpace ℝ M] [CompleteSpace M]
    (HP N : Submodule ℝ L) [CompleteSpace HP] [CompleteSpace N]
    (i0 : M →L[ℝ] HP) (P A C : L →L[ℝ] L) (U : L →ₗᵢ[ℝ] L) (ρ : ℝ)
    (Γ0 A0 : M →L[ℝ] M) (B0 W : M →L[ℝ] N) (R0 : L →L[ℝ] N)
    (hProj : P = HP.starProjection) (hUs : IsSelfAdjoint U.toContinuousLinearMap)
    (hPA : P ∘L A = P)
    (hD : (1 - P) ∘L A ∘L (1 - P) = A - P)
    (hBlock : C = U.toContinuousLinearMap ∘L (P + (1 - ρ) • ((1 - P) ∘L A ∘L (1 - P))))
    (hΓ0 : IsSelfAdjoint Γ0) (hFactor : B0 = W ∘L Γ0)
    (hR0 : ∀ v : L, (R0 v : L) = v - P v)
    (hNull : ∀ v : N, P (v : L) = 0)
    (hAmbient : ∀ v : L,
      ((((1 - P) * U.toContinuousLinearMap * P) ∘L HP.subtypeL).adjoint v) =
        i0 (B0.adjoint (R0 v)))
    (hIntertwine : ∀ v : N, W.adjoint (R0 (U v)) = -A0 (W.adjoint v))
    (f : L) :
    let Q : L →L[ℝ] L := 1 - P
    let D := Q ∘L A ∘L Q
    let g := U (P f - Q f)
    let fperp := R0 f
    let w := ρ • fperp + (1 - ρ) • (fperp + R0 (D fperp))
    let r := W.adjoint (fperp + R0 (D fperp))
    let rρ := W.adjoint w
    rρ = ρ • W.adjoint fperp + (1 - ρ) • r ∧
      C f - g = U (w : L) ∧
      P (C f) = P g + (HP.subtypeL ∘L i0) (Γ0 rρ) ∧
      W.adjoint (R0 (C f)) = W.adjoint (R0 g) - A0 rρ := by
  intro Q D g fperp w r rρ
  have hPself : IsSelfAdjoint P := hProj ▸ isSelfAdjoint_starProjection HP
  have hPP : P ∘L P = P := hProj ▸ HP.isIdempotentElem_starProjection
  have hP_D (v : L) : P (D v) = 0 := by
    have hDv : D v = A v - P v := DFunLike.congr_fun hD v
    have hPAv : P (A v) = P v := DFunLike.congr_fun hPA v
    have hPPv : P (P v) = P v := DFunLike.congr_fun hPP v
    rw [hDv, map_sub, hPAv, hPPv, sub_self]
  have hR_D (v : L) : (R0 (D v) : L) = D v := by
    rw [hR0, hP_D, sub_zero]
  have hRself (v : N) : R0 (v : L) = v := by
    apply Subtype.ext
    rw [hR0, hNull, sub_zero]
  let BB : HP →L[ℝ] L := (Q * U.toContinuousLinearMap * P) ∘L HP.subtypeL
  have hQAdj : Q.adjoint = Q := by
    change star (1 - P) = 1 - P
    rw [star_sub, star_one, hPself.star_eq]
  have hMacro (v : N) : P (U v) = (HP.subtypeL ∘L i0) (Γ0 (W.adjoint v)) := by
    have hQv : Q (v : L) = v := by
      change (v : L) - P v = v
      rw [hNull, sub_zero]
    have hBB : HP.subtypeL (BB.adjoint v) = P (U v) := by
      simp only [BB, ContinuousLinearMap.mul_def, ContinuousLinearMap.adjoint_comp,
        hPself.adjoint_eq, hUs.adjoint_eq, hQAdj, HP.adjoint_subtypeL,
        ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap, hQv]
      change HP.starProjection (P (U v)) = P (U v)
      rw [← hProj]
      exact DFunLike.congr_fun hPP (U v)
    have hLift : BB.adjoint v = i0 (B0.adjoint (R0 v)) := hAmbient v
    have hBAdj : B0.adjoint = Γ0 ∘L W.adjoint := by
      rw [hFactor, ContinuousLinearMap.adjoint_comp, hΓ0.adjoint_eq]
    rw [hLift, hRself, hBAdj] at hBB
    exact hBB.symm
  have hw : (w : L) = Q f + (1 - ρ) • D f := by
    have hDQ : D (Q f) = D f := by
      have hQQ : Q (Q f) = Q f := by
        change (f - P f) - P (f - P f) = f - P f
        rw [map_sub, show P (P f) = P f from DFunLike.congr_fun hPP f, sub_self, sub_zero]
      change Q (A (Q (Q f))) = Q (A (Q f))
      rw [hQQ]
    have hComplement (v : L) : (R0 v : L) = Q v := hR0 v
    simp only [w, fperp, Submodule.coe_add, Submodule.coe_smul, hR_D, hComplement, hDQ]
    module
  have hDiff : C f - g = U (w : L) := by
    have hCf : C f = U (P f + (1 - ρ) • D f) := DFunLike.congr_fun hBlock f
    rw [hCf, show g = U (P f - Q f) from rfl, ← map_sub, hw]
    congr 1
    abel
  refine ⟨by simp [rρ, w, r], hDiff, ?_, ?_⟩
  · have h := congrArg P hDiff
    rw [map_sub, hMacro] at h
    exact sub_eq_iff_eq_add'.mp h
  · have h := congrArg (fun u => W.adjoint (R0 u)) hDiff
    change W.adjoint (R0 (C f - g)) = W.adjoint (R0 (U w)) at h
    rw [map_sub, map_sub, hIntertwine] at h
    simpa only [sub_eq_add_neg] using sub_eq_iff_eq_add'.mp h

/-- Compare the actual reflected update with the ideal update on one joint L². -/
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
                          W.adjoint (R0 (C f)) = W.adjoint (R0 g) - A0 rρ := by
  classical
  intro P ε c Φ S rate Λ τ next record eventTime q γ M tπ μ J
  obtain ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, U, hU, hUi, hUs, hProj, C, hCnorm,
    hC, hCpos, hCone, hCB, _hCadj, _hCadjOne, _hAP, hPA, hD, _hDself, hBlock, _⟩ :=
    ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure J := hJ
  refine ⟨hμ, hJ, Z, hZm, hZa, hZf, hZgood, R, hR, hRq, H, hHk, hHrev,
    hHlaw, hHinit, hHgood, hcond, K, hK, hKinv, hKlaw, B, hB, hBlaw, hBrev,
    A, hAself, hAnorm, hA, hApos, hAone, ?_⟩
  intro F projY
  refine ⟨U, hU, hUi, hUs, hProj, C, hCnorm, hC, hCpos, hCone, hCB, ?_⟩
  intro L mY HP Q D
  let _ : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  let _ : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  have hReflection := ReflectionIntertwining.actual_reflection_intertwining
    (E := E) hα hαβ hV hH hη hβη
  have parentSlice0 := hReflection
  have parentSlice1 := parentSlice0.2
  have parentSlice2 := parentSlice1.2
  have parentSlice3 := parentSlice2.2
  have parentSlice4 := parentSlice3.2
  have hPf := parentSlice4.1
  have parentSlice5 := parentSlice4.2
  obtain ⟨_S, parentSlice6⟩ := parentSlice5
  have parentSlice7 := parentSlice6.2
  have parentSlice8 := parentSlice7.2
  have parentSlice9 := parentSlice8.2
  have parentSlice10 := parentSlice9.2
  have parentSlice11 := parentSlice10.2
  obtain ⟨e, parentSlice12⟩ := parentSlice11
  have he := parentSlice12.1
  have parentSlice13 := parentSlice12.2
  obtain ⟨U', parentSlice14⟩ := parentSlice13
  have hU' := parentSlice14.1
  have parentSlice15 := parentSlice14.2
  have parentSlice16 := parentSlice15.2
  have parentSlice17 := parentSlice16.2
  obtain ⟨_T, parentSlice18⟩ := parentSlice17
  have parentSlice19 := parentSlice18.2
  have parentSlice20 := parentSlice19.2
  have parentSlice21 := parentSlice20.2
  have parentSlice22 := parentSlice21.2
  have parentSlice23 := parentSlice22.2
  have parentSlice24 := parentSlice23.2
  obtain ⟨_Γ, parentSlice25⟩ := parentSlice24
  have parentSlice26 := parentSlice25.2
  have parentSlice27 := parentSlice26.2
  have parentSlice28 := parentSlice27.2
  have parentSlice29 := parentSlice28.2
  have parentSlice30 := parentSlice29.2
  have parentSlice31 := parentSlice30.2
  have parentSlice32 := parentSlice31.2
  obtain ⟨oneY, parentSlice33⟩ := parentSlice32
  have hqa := parentSlice33.1
  have parentSlice34 := parentSlice33.2
  have parentSlice35 := parentSlice34.2
  have parentSlice36 := parentSlice35.2
  have parentSlice37 := parentSlice36.2
  have parentSlice38 := parentSlice37.2
  have parentSlice39 := parentSlice38.2
  obtain ⟨Γ0, parentSlice40⟩ := parentSlice39
  have parentSlice41 := parentSlice40.2
  have hPos0 := parentSlice41.1
  have parentSlice42 := parentSlice41.2
  have parentSlice43 := parentSlice42.2
  have parentSlice44 := parentSlice43.2
  obtain ⟨_Inv, parentSlice45⟩ := parentSlice44
  have parentSlice46 := parentSlice45.2
  have parentSlice47 := parentSlice46.2
  have parentSlice48 := parentSlice47.2
  have parentSlice49 := parentSlice48.2
  obtain ⟨A0, parentSlice50⟩ := parentSlice49
  have hA0 := parentSlice50.1
  have parentSlice51 := parentSlice50.2
  have parentSlice52 := parentSlice51.2
  have parentSlice53 := parentSlice52.2
  have hSquare0 := parentSlice53.1
  have parentSlice54 := parentSlice53.2
  have parentSlice55 := parentSlice54.2
  obtain ⟨B0, parentSlice56⟩ := parentSlice55
  have hB0 := parentSlice56.1
  have parentSlice57 := parentSlice56.2
  obtain ⟨W, parentSlice58⟩ := parentSlice57
  have parentSlice59 := parentSlice58.2
  have hFactor := parentSlice59.1
  have parentSlice60 := parentSlice59.2
  have hVadj := parentSlice60.1
  have parentSlice61 := parentSlice60.2
  have parentSlice62 := parentSlice61.2
  obtain ⟨R0, parentSlice63⟩ := parentSlice62
  have hR0 := parentSlice63.1
  have parentSlice64 := parentSlice63.2
  have hAmbient := parentSlice64.1
  have parentSlice65 := parentSlice64.2
  have hIntertwine := parentSlice65.2.1
  clear hReflection parentSlice65 parentSlice64 parentSlice63 parentSlice61 parentSlice60 parentSlice59 parentSlice58
  clear parentSlice56 parentSlice54 parentSlice53 parentSlice52 parentSlice51 parentSlice50
  clear parentSlice48 parentSlice47 parentSlice46 parentSlice45 parentSlice43 parentSlice42 parentSlice41 parentSlice40
  clear parentSlice38 parentSlice37 parentSlice36 parentSlice35 parentSlice34 parentSlice33 parentSlice31
  clear parentSlice30 parentSlice29 parentSlice28 parentSlice27 parentSlice26 parentSlice25 parentSlice23 parentSlice22
  clear parentSlice21 parentSlice20 parentSlice19 parentSlice18 parentSlice16 parentSlice15 parentSlice14
  clear parentSlice12 parentSlice10 parentSlice9 parentSlice8 parentSlice7 parentSlice6 parentSlice4
  clear parentSlice3 parentSlice2 parentSlice1 parentSlice0
  have hSameReflection : U' = U := by
    apply LinearIsometry.ext
    intro f
    exact Lp.ext ((hU' f).trans (hU f).symm)
  subst U'
  refine ⟨e, he, oneY, hqa, ?_⟩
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
  change HP0 →L[ℝ] Hperp at W B0
  change L →L[ℝ] Hperp at R0
  change Γ0.IsPositive at hPos0
  change B0 = W ∘L Γ0 at hFactor
  change ∀ v : HP0, (B0 v : L) = Q (U (projY (incl v))) at hB0
  change ∀ v : HP, projY (v : L) = v at hPf
  have hComplement (v : L) : (R0 v : L) = Q v := hR0 v
  have hFactorApply (v : HP0) : (W (Γ0 v) : L) = Q (U (incl v)) := by
    have hv := DFunLike.congr_fun hFactor v
    change B0 v = W (Γ0 v) at hv
    rw [← hv]
    have hPu : projY (incl v) = incl v := hPf (v : HP)
    exact (hB0 v).trans (congrArg (fun u : L => Q (U u)) hPu)
  refine ⟨A0, Γ0, hA0, hPos0, hSquare0, W, hVadj, hFactorApply, R0, hComplement, ?_⟩
  have hΓself : IsSelfAdjoint Γ0 := hPos0.isSelfAdjoint
  have hPolar (v : Hperp) : W.adjoint (R0 (U v)) = -A0 (W.adjoint v) :=
    DFunLike.congr_fun hIntertwine v
  intro f _hf
  exact compare_update_blocks HP Hperp HP0.subtypeL projY A C U ρ Γ0 A0 B0 W R0
    rfl hUs hPA hD hBlock hΓself hFactor hR0 (fun v => v.property) hAmbient hPolar f

end

end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualUpdateComponents
