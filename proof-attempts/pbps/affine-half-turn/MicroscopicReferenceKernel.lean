import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualMicroscopicBlock
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualHalfTurnReversibility

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.MicroscopicReferenceKernel

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal
noncomputable section
set_option maxRecDepth 12000
set_option maxHeartbeats 1800000

private theorem projection_integral_of_representative
    {E : Type*} [MeasurableSpace E] (J : Measure (E × E)) [IsProbabilityMeasure J]
    (R : Kernel E E) [IsMarkovKernel R] (cond : (J.map Prod.swap).IsCondKernel R)
    (f : E × E → ℝ) (hf : MemLp f 2 J) :
    ∀ᵐ z ∂J, (∫ x, (hf.toLp f) (x,z.2) ∂R z.2) = ∫ x, f (x,z.2) ∂R z.2 := by
  have disint : J.snd ⊗ₘ R = J.map Prod.swap := by
    simpa only [Measure.fst_map_swap] using cond.disintegrate
  have hswap : (fun z : E × E => (hf.toLp f) (z.2,z.1)) =ᵐ[J.snd ⊗ₘ R]
      (fun z => f (z.2,z.1)) := by
    rw [disint]
    change ∀ᵐ z ∂J.map (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E),
      (hf.toLp f) (z.2,z.1) = f (z.2,z.1)
    rw [← (MeasurableEquiv.prodComm : E × E ≃ᵐ E × E).map_ae]
    exact hf.coeFn_toLp
  have fibre := ae_of_ae_map measurable_snd.aemeasurable (Measure.ae_ae_of_ae_compProd hswap)
  filter_upwards [fibre] with z hz
  exact integral_congr_ae hz

/-- The genuine augmented position-observation law. -/
def augmentedLaw {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    (V : E → ℝ) (η : ℝ) : Measure (E × E) :=
  (((volume : Measure E).tilted (fun x => -V x)).prod (stdGaussian E)).map
    (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2))

section Selectors
variable
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hβη : (β : ℝ)*η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1)

/-- The returned-position half-turn used in the reference Jensen identity. -/
def referenceKernel : Kernel (E × E) E :=
  (ActualHalfTurnReversibility.actual_half_turn_reversible hα hαβ hV hH hη hβη
  ).choose_spec.2.2.2.2.choose_spec.2.2.choose

/-- The return kernel selected in the actual microscopic block. -/
def microReturnKernel : Kernel (E × E) E :=
  (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  ).2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose

/-- The physical conditional averaging operator selected in the microscopic block. -/
def blockOperator : Lp ℝ 2 (augmentedLaw V η) →L[ℝ] Lp ℝ 2 (augmentedLaw V η) :=
  (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  ).2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec.2.2.2.2.2.2.choose_spec.2.2.2.choose_spec.2.2.2.choose

end Selectors

/-- Read the return kernel and microscopic block directly from the original PBPS
construction. The reversible half-turn obtained independently at the trajectory
level gives the same return kernel for each initial position and observation. -/
theorem actual_microscopic_reference_kernel
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hβη : (β : ℝ)*η ≤ 1)
    (ρ : ℝ) (hρpos : 0 < ρ) (hρlt : ρ < 1) :
    let H := referenceKernel hα hαβ hV hH hη hβη
    let J := augmentedLaw V η
    letI : IsProbabilityMeasure J :=
      (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt).2.choose
    let Hmicro := microReturnKernel hα hαβ hV hH hη hβη ρ hρpos hρlt
    let A := blockOperator hα hαβ hV hH hη hβη ρ hρpos hρlt
    let projY : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - projY
    let D := Q ∘L A ∘L Q
    let μy := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    Hmicro = H ∧
      (∀ (f : E × E → ℝ) (hf : MemLp f 2 J),
        (∀ᵐ z ∂J, Integrable (fun x => f (x,z.2)) (H (z.2,z.1))) ∧
        (A (hf.toLp f) : E × E → ℝ) =ᵐ[J]
          (fun z => ∫ x, f (x,z.2) ∂H (z.2,z.1))) ∧
      (∀ (f : E × E → ℝ) (hf : MemLp f 2 J),
        (projY (hf.toLp f) : E × E → ℝ) =ᵐ[J]
          (fun z => ∫ x, f (x,z.2) ∂μy z.2)) ∧
      D = A - projY ∧ ∀ g : Lp ℝ 2 J, projY g = 0 → D g = A g := by
  classical
  intro H J Hmicro A projY Q D μy
  let actual := ActualHalfTurnReversibility.actual_half_turn_reversible hα hαβ hV hH hη hβη
  let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη hβη ρ hρpos hρlt
  let : IsProbabilityMeasure J := micro.2.choose
  let path := micro.2.choose_spec.choose_spec
  let rows := path.2.2.2.2.choose_spec
  let ret := rows.2.2.choose_spec
  let augmented := ret.2.2.2.2.2.2.choose_spec
  let half := augmented.2.2.2.choose_spec
  let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
  have identical : Hmicro = H := by
    apply Kernel.ext
    rintro ⟨y,x⟩
    refine (ret.2.2.1 y x).trans (Eq.trans ?_
      (actual.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec.2.2.1 y x).symm)
    apply Measure.map_congr
    filter_upwards [ret.2.2.2.2.1 y x] with w hw
    obtain ⟨n,v,hstart,hend,hrecord,_,_,harc⟩ := hw.2
    have hother := actual.choose_spec.2.1 y w.1.1 (x,w.1.2) w.2 πt n v hstart hend hrecord
    exact congrArg Prod.fst (harc.trans hother.symm)
  have aData := half.2.2.2.choose_spec
  have reflect := aData.2.2.2.2.2.choose_spec
  have stepData := reflect.2.2.2.2.choose_spec
  have result := stepData.2.2.2.2.2.2.2
  have hD : D = A - projY := result.2.2.1
  refine ⟨identical, ?_, ?_, hD, ?_⟩
  · intro f hf
    rw [← identical]
    exact aData.2.2.1 f hf
  · intro f hf
    let R := path.2.2.2.2.choose
    let : IsMarkovKernel R := rows.1
    have cond : (J.map Prod.swap).IsCondKernel R := ret.2.2.2.2.2.1
    let q := fun y : E => (volume : Measure E).tilted (fun x => -V x - ‖x-y‖^2/(2*η))
    have rq (y : E) : R y = q y := rows.2.1 y
    have eqy (y : E) : q y = μy y :=
      congrArg ((volume : Measure E).tilted)
        (funext fun x : E => by ring : (fun x => -V x - ‖x-y‖^2/(2*η)) =
          (fun x => -(V x + ‖x-y‖^2/(2*η))))
    have proj : (projY (hf.toLp f) : E × E → ℝ) =ᵐ[J]
        (fun z => ∫ x, (hf.toLp f) (x,z.2) ∂q z.2) := reflect.2.2.2.1 (hf.toLp f)
    filter_upwards [proj, projection_integral_of_representative J R cond f hf] with z hz hrep
    rw [rq, eqy] at hrep
    rw [eqy z.2] at hz
    exact hz.trans hrep
  · intro g hg
    rw [hD, sub_apply, hg, sub_zero]

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.MicroscopicReferenceKernel
