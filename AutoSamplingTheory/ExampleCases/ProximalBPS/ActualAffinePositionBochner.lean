import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionExpectation
import Mathlib.MeasureTheory.Measure.SeparableMeasure

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionBochner
open MeasureTheory ProbabilityTheory
open scoped ENNReal NNReal Topology Interval
noncomputable section

set_option maxHeartbeats 2400000
set_option maxRecDepth 12000

private theorem section_integral
    {X : Type*} [MeasurableSpace X] (μ : Measure X) [IsFiniteMeasure μ]
    [SecondCountableTopology (Lp ℝ 2 μ)]
    (σ : Measure ℝ) [IsFiniteMeasure σ] (G : ℝ → Lp ℝ 2 μ) (g : ℝ → X → ℝ)
    (hg : Measurable g.uncurry) (hsec : ∀ t, ⇑(G t) =ᵐ[μ] g t)
    (C : ℝ) (hC : ∀ t, ‖G t‖ ≤ C)
    (hI : MemLp (fun x => ∫ t, g t x ∂σ) 2 μ) :
    Integrable G σ ∧ hI.toLp _ = ∫ t, G t ∂σ := by
  classical
  let H : Type _ := Lp ℝ 2 μ
  let : MeasurableSpace H := borel H
  let : BorelSpace H := ⟨rfl⟩
  have sq (t : ℝ) : (∫ x, (g t x) ^ 2 ∂μ) = ‖G t‖ ^ 2 := by
    rw [← real_inner_self_eq_norm_sq, L2.inner_def]
    apply integral_congr_ae
    filter_upwards [hsec t] with x hx
    simp [hx, Real.norm_eq_abs]
  have hdist (h : H) : Measurable (fun t => dist (G t) h) := by
    have hm : Measurable (fun u : ℝ × X => (g u.1 u.2 - h u.2) ^ 2) :=
      (hg.sub ((Lp.stronglyMeasurable h).measurable.comp measurable_snd)).pow_const 2
    have hd (t : ℝ) : (∫ x, (g t x - h x) ^ 2 ∂μ) = ‖G t - h‖ ^ 2 := by
      rw [← real_inner_self_eq_norm_sq, L2.inner_def]
      apply integral_congr_ae
      filter_upwards [Lp.coeFn_sub (G t) h, hsec t] with x hx hx'
      simp only [hx, Pi.sub_apply, hx', RCLike.inner_apply, conj_trivial, pow_two]
    have hh := Real.continuous_sqrt.measurable.comp (hm.stronglyMeasurable.integral_prod_right' (ν := μ)).measurable
    simpa only [Function.comp_def, hd, Real.sqrt_sq (norm_nonneg _), dist_eq_norm] using hh
  have hG : @Measurable ℝ H _ _ G := by
    apply measurable_of_isOpen
    intro s hs
    choose r hr hr' using fun x : s => Metric.isOpen_iff.mp hs x.1 x.2
    obtain ⟨J,hJ,he⟩ := TopologicalSpace.isOpen_iUnion_countable
      (fun x : s => Metric.ball x.1 (r x)) (fun _ => Metric.isOpen_ball)
    have hc : (⋃ x : s, Metric.ball x.1 (r x)) = s := by
      apply Set.Subset.antisymm (Set.iUnion_subset (fun x => hr' x))
      intro x hx
      exact Set.mem_iUnion.mpr ⟨⟨x,hx⟩, Metric.mem_ball_self (hr ⟨x,hx⟩)⟩
    rw [← hc, ← he, Set.preimage_iUnion₂]
    exact MeasurableSet.biUnion hJ (fun x _ => measurableSet_lt (hdist x.1) measurable_const)
  have hGi : Integrable G σ :=
    (integrable_const C).mono' hG.stronglyMeasurable.aestronglyMeasurable (.of_forall hC)
  have hgsq : Integrable (fun u : ℝ × X => (g u.1 u.2)^2) (σ.prod μ) := by
    have hm : Measurable (fun u : ℝ × X => (g u.1 u.2)^2) := hg.pow_const 2
    apply (integrable_prod_iff hm.aestronglyMeasurable).2
    constructor
    · apply Filter.Eventually.of_forall
      intro t
      have ht := (memLp_congr_ae (hsec t)).mp (Lp.memLp (G t))
      exact ht.integrable_sq
    · apply (integrable_const (C^2)).mono' hm.norm.stronglyMeasurable.integral_prod_right'.aestronglyMeasurable
      filter_upwards with t
      simp only [Real.norm_eq_abs, abs_pow, sq_abs, sq, abs_norm]
      exact pow_le_pow_left₀ (norm_nonneg _) (hC t) 2
  have hproduct : MemLp g.uncurry 2 (σ.prod μ) :=
    (memLp_two_iff_integrable_sq hg.aestronglyMeasurable).2 hgsq
  refine ⟨hGi, ext_inner_left ℝ fun h => ?_⟩
  have hmul : Integrable (fun u : ℝ × X => h u.2 * g u.1 u.2) (σ.prod μ) :=
    ((Lp.memLp h).comp_snd σ).integrable_mul hproduct
  rw [← integral_inner hGi h, L2.inner_def]
  calc
    _ = ∫ x, (∫ t, h x * g t x ∂σ) ∂μ := by
      apply integral_congr_ae
      filter_upwards [hI.coeFn_toLp] with x hx
      rw [integral_const_mul, hx]
      simp [RCLike.inner_apply, mul_comm]
    _ = ∫ t, (∫ x, h x * g t x ∂μ) ∂σ := (integral_integral_swap hmul).symm
    _ = _ := by
      apply integral_congr_ae
      apply Filter.Eventually.of_forall
      intro t
      change (∫ x, h x * g t x ∂μ) = inner ℝ h (G t)
      rw [L2.inner_def]
      apply integral_congr_ae
      filter_upwards [hsec t] with x hx
      simp [hx, RCLike.inner_apply, mul_comm]

/-- The first integrated position equation of Lemma C.3 as a genuine Bochner
integral, on the fixed physical fibre and in the normalized conditional coordinates. -/
theorem actual_affine_position_bochner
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
      let wbar := ∫ w, w ∂(μy.map (fun x => (Real.sqrt η)⁻¹ • (x - y)))
      let ℓ := fun z : E × E => inner ℝ a ((Real.sqrt η)⁻¹ • (z.1 - y) - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let νw := (μy.map normalize).prod (stdGaussian E)
      let ℓw := fun z : E × E => inner ℝ a (z.1 - wbar)
      ∃ hℓ : MemLp ℓ 2 ν, ∃ hv : MemLp v 2 ν,
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hℓw : MemLp ℓw 2 νw, ∃ hvw : MemLp v 2 νw,
          (∀ f, S (U f) = f) ∧ (∀ f, U (S f) = f) ∧
          U (hℓ.toLp ℓ) = hℓw.toLp ℓw ∧ U (hv.toLp v) = hvw.toLp v ∧
          ∀ T : ℝ≥0,
            IntervalIntegrable (fun s : ℝ => A s.toNNReal (hv.toLp v)) volume 0 (T : ℝ) ∧
            A T (hℓ.toLp ℓ) - hℓ.toLp ℓ =
              ∫ s in (0 : ℝ)..(T : ℝ), A s.toNNReal (hv.toLp v) ∧
            IntervalIntegrable (fun s : ℝ => B s.toNNReal (hvw.toLp v)) volume 0 (T : ℝ) ∧
            B T (hℓw.toLp ℓw) - hℓw.toLp ℓw =
              ∫ s in (0 : ℝ)..(T : ℝ), B s.toNNReal (hvw.toLp v) := by
  classical
  intro physical y wRef a xRef μy ν wbar ℓ v A normalize denormalize νw ℓw
  let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
  let Z := physical.choose
  let op := fun (f : E × E → ℝ) (t : ℝ≥0) (z : E × E) => ∫ w, f (Z y xRef z t w) ∂P
  have q := ActualAffinePositionExpectation.actual_affine_position_expectation
    hα hαβ hV hH hη hβη y wRef a
  obtain ⟨hℓ,hv,hq⟩ := q.2
  have : Fact ((2 : ℝ≥0∞) ≠ ⊤) := ⟨by norm_num⟩
  have : IsFiniteMeasure μy := by dsimp [μy]; infer_instance
  have : IsFiniteMeasure ν := by dsimp [ν]; infer_instance
  have : IsFiniteMeasure νw := by dsimp [νw]; infer_instance
  have : MeasurableSpace.CountablyGenerated (E × E) := inferInstance
  have : IsSeparable ν := isSeparable_of_sigmaFinite ν
  have : SecondCountableTopology (Lp ℝ 2 ν) := Lp.SecondCountableTopology
  have hvM : Measurable v := (innerSL ℝ a).continuous.measurable.comp measurable_snd
  have hop := (physical.choose_spec.2.2.2.2.2.1 v hvM).1
  let g := fun s : ℝ => op v s.toNNReal
  let G := fun s : ℝ => A s.toNNReal (hv.toLp v)
  have hg : Measurable g.uncurry :=
    hop.comp (show Measurable (fun u : ℝ × (E × E) => (((y,xRef),u.2),u.1.toNNReal)) by fun_prop)
  have hsec (s : ℝ) : ⇑(G s) =ᵐ[ν] g s := (hq s.toNNReal).1
  have hC (s : ℝ) : ‖G s‖ ≤ ‖hv.toLp v‖ := by
    have hA := ((physical.choose_spec.2.2.2.2.2.2 y xRef).choose_spec.2.2.1 s.toNNReal).1
    exact ((A s.toNNReal).le_opNorm _).trans ((mul_le_mul_of_nonneg_right hA (norm_nonneg _)).trans_eq (one_mul _))
  have evolution (T : ℝ≥0) : IntervalIntegrable G volume 0 (T : ℝ) ∧
      A T (hℓ.toLp ℓ) - hℓ.toLp ℓ = ∫ s in (0 : ℝ)..(T : ℝ), G s := by
    let σ := (volume : Measure ℝ).restrict (Set.Ioc (0 : ℝ) (T : ℝ))
    have : IsFiniteMeasure σ := by dsimp [σ]; infer_instance
    obtain ⟨hI,he⟩ := (hq T).2
    have hi : MemLp (fun x => ∫ s, g s x ∂σ) 2 ν := by
      simpa only [intervalIntegral.integral_of_le T.coe_nonneg] using hI
    obtain ⟨hiG,hiEq⟩ := section_integral ν σ G g hg hsec _ hC hi
    refine ⟨(intervalIntegrable_iff_integrableOn_Ioc_of_le T.coe_nonneg).2 hiG,?_⟩
    rw [intervalIntegral.integral_of_le T.coe_nonneg]
    refine he.trans ?_
    convert hiEq using 1
    apply Lp.ext
    filter_upwards [hI.coeFn_toLp,hi.coeFn_toLp] with x hx hx'
    simpa only [hx,hx',intervalIntegral.integral_of_le T.coe_nonneg]
  have hsqrt := (Real.sqrt_pos.mpr hη).ne'
  have left (x : E) : denormalize (normalize x) = x := by
    simp [denormalize,normalize,smul_smul,hsqrt]
  have right (w : E) : normalize (denormalize w) = w := by
    simp [denormalize,normalize,smul_smul,hsqrt]
  have hnm : Measurable normalize := by dsimp [normalize]; fun_prop
  have hdm : Measurable denormalize := by dsimp [denormalize]; fun_prop
  have hn' : MeasurePreserving normalize μy (μy.map normalize) := ⟨hnm,rfl⟩
  have hd' : MeasurePreserving denormalize (μy.map normalize) μy := by
    refine ⟨hdm,?_⟩
    rw [Measure.map_map hdm hnm, show denormalize ∘ normalize = id from funext left, Measure.map_id]
  let hn := hn'.prod (MeasurePreserving.id (stdGaussian E))
  let hd := hd'.prod (MeasurePreserving.id (stdGaussian E))
  refine ⟨hℓ,hv,hn,hd,?_⟩
  intro U S B
  have hsu (f : Lp ℝ 2 ν) : S (U f) = f := by
    change Lp.compMeasurePreserving _ hn (Lp.compMeasurePreserving _ hd f) = _
    rw [← Lp.compMeasurePreserving_comp_apply f hd hn]
    have h : Prod.map denormalize id ∘ Prod.map normalize id = (id : E × E → E × E) := by
      funext z
      exact Prod.ext (left z.1) rfl
    simp only [h, Lp.compMeasurePreserving_id]
    rfl
  have hus (f : Lp ℝ 2 νw) : U (S f) = f := by
    change Lp.compMeasurePreserving _ hd (Lp.compMeasurePreserving _ hn f) = _
    rw [← Lp.compMeasurePreserving_comp_apply f hn hd]
    have h : Prod.map normalize id ∘ Prod.map denormalize id = (id : E × E → E × E) := by
      funext z
      exact Prod.ext (right z.1) rfl
    simp only [h, Lp.compMeasurePreserving_id]
    rfl
  have hℓeq : ℓ ∘ Prod.map denormalize id = ℓw := by
    funext z
    change inner ℝ a (normalize (denormalize z.1) - wbar) = _
    rw [right]
  have hℓw : MemLp ℓw 2 νw := hℓeq ▸ hℓ.comp_measurePreserving hd
  have hvw : MemLp v 2 νw := hv.comp_measurePreserving (f := Prod.map denormalize id) hd
  have huℓ : U (hℓ.toLp ℓ) = hℓw.toLp ℓw := by
    apply Lp.ext
    filter_upwards [Lp.coeFn_compMeasurePreserving (hℓ.toLp ℓ) hd,
      hd.quasiMeasurePreserving.ae hℓ.coeFn_toLp,hℓw.coeFn_toLp] with z hz hz' hz''
    exact hz.trans (hz'.trans ((congrFun hℓeq z).trans hz''.symm))
  have huv : U (hv.toLp v) = hvw.toLp v := rfl
  refine ⟨hℓw,hvw,hsu,hus,huℓ,huv,?_⟩
  intro T
  obtain ⟨hgi,he⟩ := evolution T
  refine ⟨hgi,he,?_,?_⟩
  · apply (intervalIntegrable_iff_integrableOn_Ioc_of_le T.coe_nonneg).2
    rw [← huv]
    change IntegrableOn (fun s : ℝ => U (A s.toNNReal (S (U (hv.toLp v))))) _ _
    simp only [hsu]
    exact U.toContinuousLinearMap.integrable_comp hgi.1
  · rw [← huℓ, ← huv]
    change U (A T (S (U (hℓ.toLp ℓ)))) - U (hℓ.toLp ℓ) =
      ∫ s in (0 : ℝ)..(T : ℝ), U (A s.toNNReal (S (U (hv.toLp v))))
    simp only [hsu, ← map_sub, he, intervalIntegral.integral_of_le T.coe_nonneg]
    exact (U.integral_comp_comm G).symm

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffinePositionBochner
