import ConditionalAffineHalfTurn
import GlobalAffineMembership
import MicroscopicReferenceKernel

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalAffineHalfTurn
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal
noncomputable section

private theorem ae_rows {E : Type*} [MeasurableSpace E]
    {J : Measure (E × E)} [IsProbabilityMeasure J] {R : Kernel E E} [IsMarkovKernel R]
    (hswap : J.map Prod.swap = J.snd ⊗ₘ R) {p : E × E → Prop} (hp : ∀ᵐ z ∂J, p z) :
    ∀ᵐ y ∂J.snd, ∀ᵐ x ∂R y, p (x,y) := by
  apply Measure.ae_ae_of_ae_compProd (p := fun z => p z.swap)
  rw [← hswap]
  change ∀ᵐ z ∂J.map (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E), p z.swap
  rwa [← MeasurableEquiv.prodComm.map_ae]

/-- Integrate a fibre bound for any representative of a joint L² class. -/
private theorem norm_sq_of_fibre_bound {E : Type*} [MeasurableSpace E]
    {J : Measure (E × E)} [IsProbabilityMeasure J] {R : Kernel E E} [IsMarkovKernel R]
    (hswap : J.map Prod.swap = J.snd ⊗ₘ R)
    (F : Lp ℝ 2 J) (f : E × E → ℝ) (rep : ⇑F =ᵐ[J] f)
    {g : E → ℝ} (hg : Integrable g J.snd)
    (rows : ∀ y, (∫ x, (f (x,y))^2 ∂R y) ≤ g y) :
    ‖F‖^2 ≤ ∫ y, g y ∂J.snd := by
  let sq := fun z : E × E => (F z.swap)^2
  have hi : Integrable sq (J.snd ⊗ₘ R) := by
    rw [← hswap]
    change Integrable sq (J.map (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E))
    rw [integrable_map_equiv]
    exact (Lp.memLp F).integrable_sq
  have hrow := (Measure.integrable_compProd_iff hi.aestronglyMeasurable).1 hi
  have hs : Integrable (fun y => ∫ x, sq (y,x) ∂R y) J.snd := by
    simpa only [sq, Real.norm_eq_abs, abs_pow, sq_abs] using hrow.2
  calc
    ‖F‖^2 = ∫ z, (F z)^2 ∂J := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      simp only [real_inner_self_eq_norm_sq, Real.norm_eq_abs, sq_abs]
    _ = ∫ z, sq z ∂(J.snd ⊗ₘ R) := by
      rw [← hswap]
      exact (integral_map_equiv (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E) sq).symm
    _ = ∫ y, ∫ x, sq (y,x) ∂R y ∂J.snd := Measure.integral_compProd hi
    _ ≤ _ := by
      apply integral_mono_ae hs hg
      filter_upwards [ae_rows hswap rep] with y he
      exact (integral_congr_ae (he.mono fun x hx => congrArg (fun t : ℝ => t^2) hx)).le.trans (rows y)

/-- Conditional expectation given the observation in the actual joint law. -/
def observationProjection
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α η : ℝ} (hα : 0 < α) (hV : ContDiff ℝ 2 V)
    (hlower : ∀ x v : E, α*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v) (hη : 0 < η) :
    Lp ℝ 2 (MicroscopicReferenceKernel.augmentedLaw V η) →L[ℝ]
      Lp ℝ 2 (MicroscopicReferenceKernel.augmentedLaw V η) := by
  let J := MicroscopicReferenceKernel.augmentedLaw V η
  let : IsProbabilityMeasure J :=
    (GibbsAugmentation.normalized_augmentation_density hα hV hlower hη).2.1
  exact (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
    ∘L condExpL2 ℝ ℝ measurable_snd.comap_le

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2500000 in
/-- The global assertion of Proposition C.2 for the microscopic block of the
actual PBPS half-turn. Every admissible refresh parameter gives this estimate. -/
def global_affine_half_turn_statement
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) : Prop :=
    let J := MicroscopicReferenceKernel.augmentedLaw V η
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := observationProjection hα hV (fun x v => (hH x v).1) hη
    let μy := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let n := fun y x : E => (Real.sqrt η)⁻¹ • (x-y)
    let q := fun y => (μy y).map (n y)
    let wbar := fun y => ∫ w, w ∂q y
    ∀ a : E → E, Measurable a →
      let f := fun z : E × E => inner ℝ (a z.2) (n z.2 z.1 - wbar z.2)
      let defect := fun y => ‖a y‖^2 - covarianceBilin (q y) (a y) (a y)
      Integrable defect J.snd →
      ∃ hf : MemLp f 2 J, ∀ (ρ : ℝ) (hρ : 0 < ρ) (hρ' : ρ < 1),
        let A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := MicroscopicReferenceKernel.blockOperator hα hαβ hV hH hη
          (hsmall.trans (by norm_num : (1 : ℝ)/2 ≤ 1)) ρ hρ hρ'
        let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
        let D := Q ∘L A ∘L Q
        let L := hf.toLp f
        projY L = 0 ∧ ‖L + D L‖^2 ≤ 88 * (β : ℝ) * η * ∫ y, defect y ∂J.snd

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2500000 in
theorem global_affine_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) : global_affine_half_turn_statement hα hαβ hV hH hη hsmall := by
  unfold global_affine_half_turn_statement
  classical
  intro J projY μy n q wbar a ha f defect hdef
  let : IsProbabilityMeasure J :=
    (GibbsAugmentation.normalized_augmentation_density hα hV (fun x v => (hH x v).1) hη).2.1
  obtain ⟨_, hf, centered, _, R, hR, hRy, hswap⟩ :=
    GlobalAffineMembership.actual_global_affine_membership hα hαβ hV hH hη a ha hdef
  refine ⟨hf, ?_⟩
  intro ρ hρ hρ' A Q D L
  let : IsMarkovKernel R := hR
  have hcap : (β : ℝ)*η ≤ 1 := hsmall.trans (by norm_num)
  let H := MicroscopicReferenceKernel.referenceKernel hα hαβ hV hH hη hcap
  obtain ⟨_, action, mean, _, restrict⟩ :=
    MicroscopicReferenceKernel.actual_microscopic_reference_kernel hα hαβ hV hH hη hcap ρ hρ hρ'
  have zero : projY L = 0 := by
    apply Lp.ext
    have mp := mean f hf
    change ⇑(projY L) =ᵐ[J] (fun z => ∫ x, f (x,z.2) ∂μy z.2) at mp
    exact (mp.trans (.of_forall fun z => centered z.2)).trans
      (Lp.coeFn_zero (E := ℝ) (p := 2) (μ := J)).symm
  refine ⟨zero, ?_⟩
  have same : D L = A L := restrict L zero
  rw [same]
  let residual := fun z : E × E => f z + ∫ x, f (x,z.2) ∂H (z.2,z.1)
  have repA := (action f hf).2
  change (A L : E × E → ℝ) =ᵐ[J] (fun z => ∫ x, f (x,z.2) ∂H (z.2,z.1)) at repA
  have rep : ⇑(L + A L) =ᵐ[J] residual :=
    (Lp.coeFn_add L (A L)).trans (hf.coeFn_toLp.add repA)
  have row (y : E) : (∫ x, (residual (x,y))^2 ∂R y) ≤ 88 * (β : ℝ) * η * defect y := by
    have est := ConditionalAffineHalfTurn.conditional_affine_half_turn hα hαβ hV hH hη hsmall y (a y)
    rw [hRy]
    exact est.2.2.1.le.trans est.2.2.2
  rw [← integral_const_mul]
  exact norm_sq_of_fibre_bound (J := J) (R := R) hswap (L + A L) residual rep (hdef.const_mul _) row

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalAffineHalfTurn
