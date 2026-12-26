import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionEvolution
import AutoSamplingTheory.ExampleCases.ProximalBPS.AffineForcingL2
import Mathlib.MeasureTheory.Integral.Prod

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionExpectation
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 2200000
set_option maxRecDepth 12000

/-- For every initial phase, exchange the actual clock expectation and time integral.
The scalar time integral represents the actual position increment in stationary L². -/
theorem actual_affine_position_expectation
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    let Z := physical.choose
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let ν := μy.prod (stdGaussian E)
      let wbar := ∫ w, w ∂(μy.map (fun x => (Real.sqrt η)⁻¹ • (x - y)))
      let ℓ := fun z : E × E => inner ℝ a ((Real.sqrt η)⁻¹ • (z.1 - y) - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let op := fun (f : E × E → ℝ) (t : ℝ≥0) (z : E × E) =>
        ∫ w, f (Z y xRef z t w) ∂P
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      (∀ z : E × E, ∀ T : ℝ≥0,
        Integrable (fun b : ℝ × (ℕ → ℝ) => v (Z y xRef z b.1.toNNReal b.2))
          ((volume.restrict (Set.Ioc (0 : ℝ) (T : ℝ))).prod P) ∧
        Integrable (fun w => ℓ (Z y xRef z T w)) P ∧
        IntervalIntegrable (fun s : ℝ => op v s.toNNReal z) volume 0 (T : ℝ) ∧
        op ℓ T z - ℓ z = ∫ s in (0 : ℝ)..(T : ℝ), op v s.toNNReal z) ∧
      ∃ hℓ : MemLp ℓ 2 ν, ∃ hv : MemLp v 2 ν, ∀ T : ℝ≥0,
        (⇑(A T (hv.toLp v)) =ᵐ[ν] op v T) ∧
        ∃ hI : MemLp (fun z => ∫ s in (0 : ℝ)..(T : ℝ), op v s.toNNReal z) 2 ν,
          A T (hℓ.toLp ℓ) - hℓ.toLp ℓ =
            hI.toLp (fun z => ∫ s in (0 : ℝ)..(T : ℝ), op v s.toNNReal z) := by
  classical
  intro P physical Z y wRef a xRef μy ν wbar ℓ v op A
  have : IsProbabilityMeasure P := TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  have hZM := physical.choose_spec.1
  have hArc := physical.choose_spec.2.1
  obtain ⟨_, _, _, _, _, _, _, hrecord, _⟩ :=
    ActualFiniteJumpRecursion.actual_fixed_reference_finite_jump_recursion hα hαβ hV hH hη hβη
  obtain ⟨_, _, _, _, _, _, _, _, _, hlayer⟩ :=
    ActualBounceRate.actual_bounce_rate_energy_laws hα hαβ hV hH hη hβη
  let c := y - η • gradient V xRef
  let H := fun z : E × E => (η⁻¹ * ‖z.1 - c‖ ^ 2 + ‖z.2‖ ^ 2) / 2
  have velocity_bound (z : E × E) : ∀ᵐ w ∂P, ∀ s : ℝ≥0,
      ‖(Z y xRef z s w).2‖ ≤ Real.sqrt (2 * H z) := by
    filter_upwards [ActualPhysicalTimeCover.actual_fixed_reference_physical_time_cover
      hα hαβ hV hH hη hβη y xRef z] with w hw
    intro s
    obtain ⟨n,hn,_⟩ := hw.1 s
    obtain ⟨b,⟨hr,_,hwait⟩,_⟩ := hw.2 s n hn.1 hn.2
    have ha := hArc y xRef z w s n b hn hr
    have he := ((hrecord y xRef z (fun k => (w k).toNNReal) n b hr).2 (s-b.1) hwait).1
    rw [show Z = physical.choose from rfl, ha]
    exact ((hlayer y xRef z).2 _ he).1
  have pointwise (z : E × E) (T : ℝ≥0) :
      Integrable (fun b : ℝ × (ℕ → ℝ) => v (Z y xRef z b.1.toNNReal b.2))
        ((volume.restrict (Set.Ioc (0 : ℝ) (T : ℝ))).prod P) ∧
      Integrable (fun w => ℓ (Z y xRef z T w)) P ∧
      IntervalIntegrable (fun s : ℝ => op v s.toNNReal z) volume 0 (T : ℝ) ∧
      op ℓ T z - ℓ z = ∫ s in (0 : ℝ)..(T : ℝ), op v s.toNNReal z := by
    let σ := (volume : Measure ℝ).restrict (Set.Ioc (0 : ℝ) (T : ℝ))
    have : IsFiniteMeasure σ := by dsimp [σ]; infer_instance
    let f := fun s : ℝ => fun w : ℕ → ℝ => v (Z y xRef z s.toNNReal w)
    have hm : Measurable (fun b : ℝ × (ℕ → ℝ) => Z y xRef z b.1.toNNReal b.2) :=
      hZM.comp (show Measurable (fun b : ℝ × (ℕ → ℝ) => (((y,xRef),z),b.1.toNNReal,b.2)) by fun_prop)
    have hm' : Measurable f.uncurry := (innerSL ℝ a).continuous.measurable.comp hm.snd
    have hj : Integrable f.uncurry (σ.prod P) := by
      apply (integrable_const (‖a‖ * Real.sqrt (2 * H z))).mono' hm'.aestronglyMeasurable
      filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := σ) (ν := P)).ae (velocity_bound z)] with b hb
      exact (abs_real_inner_le_norm a _).trans (mul_le_mul_of_nonneg_left (hb b.1.toNNReal) (norm_nonneg a))
    have hpath : ∀ᵐ w ∂P, ℓ (Z y xRef z T w) - ℓ z = ∫ s in (0 : ℝ)..(T : ℝ), f s w := by
      filter_upwards [ActualAffinePositionEvolution.actual_affine_position_evolution
        hα hαβ hV hH hη hβη y wRef z] with w hw
      obtain ⟨_,_,_,_,_,_,hg⟩ := hw T
      simpa only [Real.toNNReal_coe] using (hg a).2
    have hinner : Integrable (fun w => ∫ s in (0 : ℝ)..(T : ℝ), f s w) P := by
      simp only [intervalIntegral.integral_of_le T.coe_nonneg]
      exact hj.integral_prod_right
    have hp : Integrable (fun w => ℓ (Z y xRef z T w)) P := by
      apply (hinner.add (integrable_const (ℓ z))).congr
      filter_upwards [hpath] with w hw
      change (∫ s in (0 : ℝ)..(T : ℝ), f s w) + ℓ z = _
      rw [← hw, sub_add_cancel]
    refine ⟨hj,hp,(intervalIntegrable_iff_integrableOn_Ioc_of_le T.coe_nonneg).2 hj.integral_prod_left,?_⟩
    have hs := integral_congr_ae hpath
    rw [integral_sub hp (integrable_const (ℓ z)), integral_const, probReal_univ, one_smul] at hs
    refine hs.trans (intervalIntegral_integral_swap ?_).symm
    rwa [Set.uIoc_of_le T.coe_nonneg]
  refine ⟨pointwise, ?_⟩
  obtain ⟨R,hR,_,hrow,hm⟩ := AffineForcingL2.affine_forcing_l2
    (α := (α : ℝ)) (β := (β : ℝ)) hα hαβ hV hH hη
  have : IsMarkovKernel R := hR
  have hb := (GibbsAugmentation.normalized_augmentation_density hα hV (fun x v => (hH x v).1) hη).1
  have hi : Integrable (fun x => Real.exp (-V x)) (volume : Measure E) := Integrable.of_integral_ne_zero hb.ne'
  have hRy : R y = μy := by
    rw [hrow y, tilted_tilted hi]
    congr 1
    funext x
    dsimp [μy]
    ring
  let normPos := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
  have hnorm : MeasurePreserving normPos μy (μy.map normPos) := ⟨by dsimp [normPos]; fun_prop,rfl⟩
  have : IsProbabilityMeasure μy := hRy ▸ inferInstanceAs (IsProbabilityMeasure (R y))
  have hprod := hnorm.prod (MeasurePreserving.id (stdGaussian E))
  obtain ⟨hℓn,hvn⟩ := (hm y wRef a).2.2
  rw [hRy] at hℓn hvn
  have hℓ : MemLp ℓ 2 ν := hℓn.comp_measurePreserving hprod
  have hv : MemLp v 2 ν := hvn.comp_measurePreserving (f := Prod.map normPos id) hprod
  refine ⟨hℓ,hv,?_⟩
  intro T
  have hA := ((physical.choose_spec.2.2.2.2.2.2 y xRef).choose_spec.2.2.1 T).2
  obtain ⟨hvT,heV⟩ := (hA v hv).2.1
  obtain ⟨hℓT,heℓ⟩ := (hA ℓ hℓ).2.1
  change A T (hv.toLp v) = hvT.toLp (op v T) at heV
  change A T (hℓ.toLp ℓ) = hℓT.toLp (op ℓ T) at heℓ
  refine ⟨heV ▸ hvT.coeFn_toLp, ?_⟩
  have heq : op ℓ T - ℓ = fun z => ∫ s in (0 : ℝ)..(T : ℝ), op v s.toNNReal z :=
    funext fun z => (pointwise z T).2.2.2
  have hI := hℓT.sub hℓ
  change MemLp (op ℓ T - ℓ) 2 ν at hI
  rw [← heq]
  exact ⟨hI,heℓ ▸ (hℓT.toLp_sub hℓ).symm⟩

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionExpectation
