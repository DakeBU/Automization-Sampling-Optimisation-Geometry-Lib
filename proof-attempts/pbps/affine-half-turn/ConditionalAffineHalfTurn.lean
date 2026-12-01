import ReferenceJensen
import PhysicalAffinePhaseBound
import AffineForcingSecondMoment

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal
noncomputable section

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineHalfTurn

/-- Integrate an estimate over independent start and reference, interchanging their roles. -/
private theorem integrate_reference_bound
    {X P : Type*} [MeasurableSpace X] [MeasurableSpace P]
    {μ : Measure X} {γ : Measure P} [IsProbabilityMeasure μ] [IsProbabilityMeasure γ]
    (F : X × X × P → ℝ) (Fmeas : Measurable F) (Fpos : ∀ z, 0 ≤ F z)
    (K L : X → ℝ) (Kint : Integrable K μ) (Lmeas : Measurable L) (Lpos : ∀ x, 0 ≤ L x)
    (fixed : ∀ r, Integrable (fun z : X × P => F (r,z)) (μ.prod γ) ∧
      (∫ z : X × P, F (r,z) ∂μ.prod γ) ≤ K r)
    (start : ∀ᵐ x ∂μ, L x ≤ ∫ u : X × P, F (u.1,x,u.2) ∂μ.prod γ) :
    Integrable L μ ∧ (∫ x, L x ∂μ) ≤ ∫ r, K r ∂μ := by
  let joint := μ.prod (μ.prod γ)
  have rowI : Integrable (fun r => ∫ z : X × P, F (r,z) ∂μ.prod γ) μ := by
    apply Kint.mono_nonneg Fmeas.stronglyMeasurable.integral_prod_right'.aestronglyMeasurable
    · exact .of_forall fun _ => integral_nonneg (fun _ => Fpos _)
    · exact .of_forall fun r => (fixed r).2
  have allI : Integrable F joint := by
    apply (integrable_prod_iff Fmeas.aestronglyMeasurable).2
    refine ⟨.of_forall fun r => (fixed r).1, ?_⟩
    simpa only [Real.norm_eq_abs, abs_of_nonneg (Fpos _)] using rowI
  let s := fun z : X × X × P => (z.2.1,z.1,z.2.2)
  have ass := measurePreserving_prodAssoc μ μ γ
  have mp : MeasurePreserving s joint joint := ass.comp
    (((Measure.measurePreserving_swap (μ := μ) (ν := μ)).prod (MeasurePreserving.id γ)).comp
      (MeasurePreserving.symm MeasurableEquiv.prodAssoc ass))
  have swapI : Integrable (F ∘ s) joint := mp.integrable_comp_of_integrable allI
  have afterI : Integrable (fun x => ∫ u : X × P, F (u.1,x,u.2) ∂μ.prod γ) μ :=
    swapI.integral_prod_left
  have LI : Integrable L μ := afterI.mono_nonneg Lmeas.aestronglyMeasurable
    (.of_forall Lpos) start
  refine ⟨LI, ?_⟩
  calc
    _ ≤ ∫ x, ∫ u : X × P, F (u.1,x,u.2) ∂μ.prod γ ∂μ := integral_mono_ae LI afterI start
    _ = ∫ z, F (s z) ∂joint := (integral_prod _ swapI).symm
    _ = ∫ z, F z ∂joint := (integral_map mp.measurable.aemeasurable Fmeas.aestronglyMeasurable).symm.trans
      (congrArg (fun m : Measure (X × X × P) => ∫ z, F z ∂m) mp.map_eq)
    _ = ∫ r, ∫ z : X × P, F (r,z) ∂μ.prod γ ∂μ := integral_prod _ allI
    _ ≤ ∫ r, K r ∂μ := integral_mono rowI Kint (fun r => (fixed r).2)

set_option maxRecDepth 12000 in
set_option maxHeartbeats 1800000 in
/-- The conditional conclusion (C.11) of PBPS Proposition C.2 for the actual returned half-turn.
The square is integrable and has the same integral in physical and normalized coordinates. -/
theorem conditional_affine_half_turn
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) (y a : E) :
    let actual := ActualHalfTurnReversibility.actual_half_turn_reversible
      hα hαβ hV hH hη (show (β : ℝ)*η ≤ 1 by linarith)
    let H := actual.choose_spec.2.2.2.2.choose_spec.2.2.choose
    let μ := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
    let n := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
    let d := fun w : E => y + Real.sqrt η • w
    let q := μ.map n
    let wbar := ∫ w, w ∂q
    let ℓ := fun w : E => inner ℝ a (w - wbar)
    let Hℓ := fun x => ∫ t, ℓ (n t) ∂H (y,x)
    let D := fun x => (ℓ (n x) + Hℓ x)^2
    Integrable D μ ∧ Integrable (fun w => (ℓ w + Hℓ (d w))^2) q ∧
      (∫ x, D x ∂μ) = (∫ w, (ℓ w + Hℓ (d w))^2 ∂q) ∧
      (∫ w, (ℓ w + Hℓ (d w))^2 ∂q) ≤ 88 * (β : ℝ)*η*(‖a‖^2 - covarianceBilin q a a) := by
  classical
  intro actual H μ n d q wbar ℓ Hℓ D
  let γ := stdGaussian E
  let P := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
  let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
  have hcap : (β : ℝ)*η ≤ 1 := by linarith
  let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hcap
  let Z := physical.choose
  let f := fun x => ℓ (n x)
  let T := fun (r : E) (z : E × E) => ∫ e, f (Z y r z πt e).1 ∂P
  let A := fun z : E × E × E => (f z.2.1 + T z.1 z.2)^2
  let g := fun w : E => Real.sqrt η • gradient V (d w)
  let k := fun (r w p : E) => -inner ℝ a (wbar + g r) -
    2 * (max (inner ℝ p (g w - g r)) 0)^2 * (inner ℝ a (g w - g r) / ‖g w - g r‖^2)
  let B := fun z : E × E × E => (k z.1 z.2.1 z.2.2)^2
  let Bmean := fun r => ∫ z : E × E, B (r,z) ∂q.prod γ
  let K := fun r => 4 * Bmean (n r)
  have nr : Measurable n := by dsimp [n]; fun_prop
  have dr : Measurable d := by dsimp [d]; fun_prop
  have nz := (Real.sqrt_pos.mpr hη).ne'
  have dn (x : E) : d (n x) = x := by simp [d,n,smul_smul,nz]
  have nm : MeasurePreserving n μ q := ⟨nr,rfl⟩
  obtain ⟨hprob, _, _⟩ := ConditionalGradientCovariance.conditional_gradient_covariance
    hα (by exact_mod_cast hαβ) hV hH hη hsmall y
  let : IsProbabilityMeasure q := hprob
  let : IsProbabilityMeasure μ := Measure.isProbabilityMeasure_of_map n
  let : IsProbabilityMeasure γ := inferInstanceAs (IsProbabilityMeasure (stdGaussian E))
  let : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  let : IsMarkovKernel H := actual.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec.1
  have fM : Measurable f := by dsimp [f,ℓ]; fun_prop
  have tm : Measurable (fun z : E × E × E => T z.1 z.2) := by
    let obs : E × E → ℝ := fun z => f z.1
    have obsM : Measurable obs := fM.comp measurable_fst
    have m := (physical.choose_spec.2.2.2.2.2.1 obs obsM).1
    exact m.comp (((measurable_const.prodMk measurable_fst).prodMk measurable_snd).prodMk measurable_const)
  have am : Measurable A := ((fM.comp measurable_snd.fst).add tm).pow_const 2
  have Gcont : Continuous g := by
    have hgrad := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num : (1 : WithTop ℕ∞) ≤ 2))
    dsimp [g,d]
    fun_prop
  have bm : Measurable B := by dsimp only [B,k]; fun_prop
  have bi := AffineForcingSecondMoment.affine_forcing_second_moment hα
    (by exact_mod_cast hαβ) hV hH hη hsmall y a
  obtain ⟨_, bInt, _, bBound⟩ := bi
  change Integrable B (q.prod (q.prod γ)) at bInt
  change (∫ z, B z ∂q.prod (q.prod γ)) ≤ 22*(β : ℝ)*η*(‖a‖^2-covarianceBilin q a a) at bBound
  have mInt : Integrable Bmean q := bInt.integral_prod_left
  have mm : Measurable Bmean := bm.stronglyMeasurable.integral_prod_right'.measurable
  have Kint : Integrable K μ := (nm.integrable_comp_of_integrable mInt).const_mul 4
  have fKernel : Measurable Hℓ := by
    exact fM.stronglyMeasurable.integral_kernel.measurable.comp (measurable_const.prodMk measurable_id)
  have dm : Measurable D := (fM.add fKernel).pow_const 2
  have fixed (r : E) : Integrable (fun z : E × E => A (r,z)) (μ.prod γ) ∧
      (∫ z : E × E, A (r,z) ∂μ.prod γ) ≤ K r := by
    obtain ⟨hL, bound⟩ := PhysicalAffinePhaseBound.actual_physical_affine_phase_bound
      hα hαβ hV hH hη hcap y (n r) a
    change MemLp (fun z : E × E => f z.1 + T (d (n r)) z) 2 (μ.prod γ) at hL
    change (∫ z : E × E, (f z.1 + T (d (n r)) z)^2 ∂μ.prod γ) ≤ K r at bound
    rw [dn] at hL bound
    exact ⟨hL.integrable_sq, bound⟩
  have start : ∀ᵐ x ∂μ, D x ≤ ∫ u : E × E, A (u.1,x,u.2) ∂μ.prod γ := by
    filter_upwards [ReferenceJensen.actual_affine_reference_jensen hα hαβ hV hH hη hsmall y a]
      with x hx using hx.2.2.2
  obtain ⟨DI, estimate⟩ := integrate_reference_bound A am (fun _ => sq_nonneg _)
    K D Kint dm (fun _ => sq_nonneg _) fixed start
  let R := fun w => (ℓ w + Hℓ (d w))^2
  have rm : Measurable R := by dsimp [R,ℓ]; fun_prop
  have rep : R ∘ n = D := by ext x; dsimp [R,D,Function.comp_def]; rw [dn]
  have rI : Integrable R q := (integrable_map_measure rm.aestronglyMeasurable nr.aemeasurable).2
    (rep ▸ DI : Integrable (R ∘ n) μ)
  have rEq : (∫ w, R w ∂q) = ∫ x, D x ∂μ := by
    change (∫ w, R w ∂μ.map n) = _
    rw [integral_map nr.aemeasurable rm.aestronglyMeasurable]
    exact integral_congr_ae (.of_forall (congrFun rep))
  refine ⟨DI, rI, rEq.symm, rEq.trans_le (estimate.trans ?_)⟩
  calc
    (∫ r, K r ∂μ) = 4 * ∫ r, Bmean r ∂q := by
      dsimp only [K]
      rw [integral_const_mul]
      congr 1
      exact (integral_map nr.aemeasurable mm.aestronglyMeasurable).symm
    _ = 4 * ∫ z, B z ∂q.prod (q.prod γ) := by rw [integral_prod _ bInt]
    _ ≤ _ := by linarith

end AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineHalfTurn
