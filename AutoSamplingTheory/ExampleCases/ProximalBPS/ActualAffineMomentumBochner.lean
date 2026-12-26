import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumExpectation
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionBochner
import Batteries.Tactic.OpenPrivate

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumBochner

open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
open private section_integral from AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionBochner

noncomputable section
set_option maxHeartbeats 2400000
set_option maxRecDepth 12000

/-- The integrated momentum equation of Lemma C.3 on the normalized stationary fibre. -/
theorem actual_affine_momentum_bochner
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let ν := μy.prod (stdGaussian E)
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x - y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let q := μy.map normalize
      let νw := q.prod (stdGaussian E)
      let wbar := ∫ w, w ∂q
      let ℓ := fun w : E => inner ℝ a (w - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun w p : E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ p (d w)) 0)^2 * (inner ℝ a (d w) / ‖d w‖^2)
      let F := fun z : E × E => -ℓ z.1 + k z.1 z.2
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hv : MemLp v 2 νw, ∃ hF : MemLp F 2 νw,
          ∀ T : ℝ≥0,
            IntervalIntegrable (fun s : ℝ => B s.toNNReal (hF.toLp F)) volume 0 (T : ℝ) ∧
            B T (hv.toLp v) - hv.toLp v =
              ∫ s in (0 : ℝ)..(T : ℝ), B s.toNNReal (hF.toLp F) := by
  classical
  intro physical y wRef a xRef μy ν normalize denormalize q νw wbar ℓ v g d k F A
  obtain ⟨_, hvp, hn, hd, coordinate⟩ :=
    ActualAffinePositionBochner.actual_affine_position_bochner hα hαβ hV hH hη hβη y wRef a
  refine ⟨hn, hd, ?_⟩
  intro U S B
  obtain ⟨hℓ, hvw, hsu, _, _, huv, _⟩ := coordinate
  change ∀ f : Lp ℝ 2 ν, S (U f) = f at hsu
  obtain ⟨R, _, _, hrow, hforce⟩ := AffineForcingL2.affine_forcing_l2
    (α := (α : ℝ)) (β := (β : ℝ)) hα hαβ hV hH hη
  have hZ := (GibbsAugmentation.normalized_augmentation_density
    hα hV (fun x v => (hH x v).1) hη).1
  have hi : Integrable (fun x => Real.exp (-V x)) (volume : Measure E) :=
    Integrable.of_integral_ne_zero hZ.ne'
  have hRy : R y = μy := by
    rw [hrow y, tilted_tilted hi]
    congr 1
    funext x
    dsimp [μy]
    ring
  have hk := (hforce y wRef a).2.1
  rw [hRy] at hk
  change MemLp (fun z : E × E => k z.1 z.2) 2 νw at hk
  have hFw : MemLp F 2 νw := hℓ.neg.add hk
  refine ⟨hvw, hFw, ?_⟩
  let fp := F ∘ Prod.map normalize id
  have hFp : MemLp fp 2 ν := hFw.comp_measurePreserving hn
  have hclass : S (hFw.toLp F) = hFp.toLp fp := rfl
  have hgrad : Continuous (gradient V) :=
    TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one
      (hV.of_le (by norm_num))
  have hFM : Measurable F := by
    dsimp [F, ℓ, k, d, g, denormalize]
    fun_prop
  have hfpM : Measurable fp := hFM.comp hn.measurable
  have hvM : Measurable v := (innerSL ℝ a).continuous.measurable.comp measurable_snd
  let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
  let Z := physical.choose
  let op := fun (f : E × E → ℝ) (t : ℝ≥0) (z : E × E) => ∫ w, f (Z y xRef z t w) ∂P
  let scalar := fun s : ℝ => op fp s.toNNReal
  let G := fun s : ℝ => A s.toNNReal (hFp.toLp fp)
  have hop := (physical.choose_spec.2.2.2.2.2.1 fp hfpM).1
  have hm : Measurable scalar.uncurry :=
    hop.comp (show Measurable (fun u : ℝ × (E × E) => (((y,xRef),u.2),u.1.toNNReal)) by fun_prop)
  have hA := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose_spec.2.2.1
  have hsec (s : ℝ) : ⇑(G s) =ᵐ[ν] scalar s := by
    obtain ⟨hf, he⟩ := ((hA s.toNNReal).2 fp hFp).2.1
    change G s = hf.toLp (scalar s) at he
    exact he ▸ hf.coeFn_toLp
  have hC (s : ℝ) : ‖G s‖ ≤ ‖hFp.toLp fp‖ := by
    exact ((A s.toNNReal).le_opNorm _).trans
      ((mul_le_mul_of_nonneg_right (hA s.toNNReal).1 (norm_nonneg _)).trans_eq (one_mul _))
  have row (f : E × E → ℝ) (hf : Measurable f) (t : ℝ≥0) (z : E × E) :
      (∫ u, f u ∂P.map (Z y xRef z t)) = op f t z := by
    have hz : Measurable (Z y xRef z t) := physical.choose_spec.1.comp
      (show Measurable (fun w : ℕ → ℝ => (((y,xRef),z),t,w)) by fun_prop)
    exact integral_map hz.aemeasurable hf.aestronglyMeasurable
  have pointwise (T : ℝ≥0) (z : E × E) :
      op v T z - v z = ∫ s in (0 : ℝ)..(T : ℝ), scalar s z := by
    have eqn := (ActualAffineMomentumExpectation.actual_affine_momentum_expectation
      hα hαβ hV hH hη hβη y wRef a z T).2.2.2.2.2.2.2.2.2
    change (∫ u, v u ∂P.map (Z y xRef z T)) - v z =
      ∫ s in (0 : ℝ)..(T : ℝ), ∫ u, fp u ∂P.map (Z y xRef z s.toNNReal) at eqn
    simpa only [row v hvM, row fp hfpM] using eqn
  have : Fact ((2 : ℝ≥0∞) ≠ ⊤) := ⟨by norm_num⟩
  have : IsFiniteMeasure μy := by dsimp [μy]; infer_instance
  have : IsFiniteMeasure ν := by dsimp [ν]; infer_instance
  have : MeasurableSpace.CountablyGenerated (E × E) := inferInstance
  have : IsSeparable ν := isSeparable_of_sigmaFinite ν
  have : SecondCountableTopology (Lp ℝ 2 ν) := Lp.SecondCountableTopology
  intro T
  let σ := (volume : Measure ℝ).restrict (Set.Ioc (0 : ℝ) (T : ℝ))
  have : IsFiniteMeasure σ := by dsimp [σ]; infer_instance
  have heq : op v T - v = fun z => ∫ s, scalar s z ∂σ := by
    funext z
    simpa only [σ, Pi.sub_apply, intervalIntegral.integral_of_le T.coe_nonneg] using pointwise T z
  obtain ⟨hvT, hvEq⟩ := ((hA T).2 v hvp).2.1
  change A T (hvp.toLp v) = hvT.toLp (op v T) at hvEq
  have hI : MemLp (fun z => ∫ s, scalar s z ∂σ) 2 ν := heq ▸ hvT.sub hvp
  have endpoint : A T (hvp.toLp v) - hvp.toLp v = hI.toLp _ := by
    rw [hvEq, ← hvT.toLp_sub hvp]
    apply Lp.ext
    filter_upwards [(hvT.sub hvp).coeFn_toLp, hI.coeFn_toLp] with z hz hz'
    exact hz.trans ((congrFun heq z).trans hz'.symm)
  obtain ⟨hiG, hiEq⟩ := section_integral ν σ G scalar hm hsec _ hC hI
  have he : A T (hvp.toLp v) - hvp.toLp v = ∫ s, G s ∂σ := endpoint.trans hiEq
  refine ⟨?_, ?_⟩
  · apply (intervalIntegrable_iff_integrableOn_Ioc_of_le T.coe_nonneg).2
    change IntegrableOn (fun s : ℝ => U (A s.toNNReal (S (hFw.toLp F)))) _ _
    simp only [hclass]
    exact U.toContinuousLinearMap.integrable_comp hiG
  · rw [← huv]
    change U (A T (S (U (hvp.toLp v)))) - U (hvp.toLp v) =
      ∫ s in (0 : ℝ)..(T : ℝ), U (A s.toNNReal (S (hFw.toLp F)))
    simp only [hsu, hclass, ← map_sub, he, intervalIntegral.integral_of_le T.coe_nonneg]
    exact (U.integral_comp_comm G).symm

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumBochner
