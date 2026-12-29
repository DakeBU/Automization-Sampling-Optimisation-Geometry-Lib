import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineHalfTurn
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineEnergy

/-!
# The gradient bound in the proof of PBPS Proposition C.5

Chen, Chewi, Lu and Zhang, arXiv:2609.06905v1, Appendix C.3, final display after (C.28).
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal RealInnerProductSpace ContDiff
noncomputable section

/-- Centering commutes with the coordinate change from the normalized displacement to
the reflected observation. The identity holds on every fibre, including exceptional
observations for which a version of a conditional expectation would be ambiguous. -/
private theorem reflected_mean {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1/2) (y : E) :
    let S := (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let R := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖ ^ 2 / (2*η)))
    let q := R.map (fun x => (Real.sqrt η)⁻¹ • (x-y))
    (∫ x, x ∂S) = y + (2 * Real.sqrt η) • ∫ t, t ∂q := by
  intro S R q
  let r := Real.sqrt η
  have hr : r ≠ 0 := (Real.sqrt_pos.mpr hη).ne'
  let μ := (volume : Measure E).tilted (fun x => -V x)
  have hI := Integrable.of_integral_ne_zero
    (GibbsAugmentation.normalized_augmentation_density hα hV (fun x v => (hH x v).1) hη).1.ne'
  have hR : μ.tilted (fun x => -‖x-y‖^2/(2*η)) = R := by
    rw [tilted_tilted hI]
    congr 1
    funext x
    simp only [Pi.add_apply]
    ring
  have law := (LiteralReflectedMean.reflected_gibbs_mean_c1 hα hV (fun x v => (hH x v).1)
    hη (f := fun _ : E => (0 : ℝ)) contDiff_const HasCompactSupport.zero).1 y
  change S = (μ.tilted _).map _ at law
  rw [hR] at law
  have reflected : S = q.map (fun t => y + (2*r) • t) := by
    rw [law, Measure.map_map (by fun_prop) (by fun_prop)]
    congr 1
    funext x
    change (2:ℝ) • x - y = y + (2*r) • (r⁻¹ • (x-y))
    rw [smul_smul, mul_assoc, mul_inv_cancel₀ hr, mul_one]
    module
  obtain ⟨hq, hid, -⟩ := ConditionalGradientCovariance.conditional_gradient_covariance
    hα (by exact_mod_cast hαβ) hV hH hη hsmall y
  let : IsProbabilityMeasure q := hq
  have iid : Integrable (fun t : E => t) q := hid.integrable (by norm_num)
  rw [reflected, integral_map (by fun_prop) (f := fun x : E => x) continuous_id.aestronglyMeasurable]
  change (∫ t, y + (2*r) • t ∂q) = _
  rw [integral_add (f := fun _ : E => y) (g := fun t : E => (2*r) • t)
    (integrable_const y) (iid.smul (2*r)), integral_const, integral_smul]
  simp [r]

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2400000 in
/-- The joint half-turn averaging operator and the reflection isometry selected by the
actual microscopic construction. Both act on the same Gaussian augmentation. -/
private def halfTurnAndReflection
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64)
    (ρ : ℝ) (hρ : 0 < ρ) (hρ' : ρ < 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    (Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J) × (Lp ℝ 2 J →ₗᵢ[ℝ] Lp ℝ 2 J) := by
  intro μ J
  let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
    (hsmall.trans (by norm_num)) ρ hρ hρ'
  let ret := micro.2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec
  let half := ret.2.2.2.2.2.2.choose_spec.2.2.2.choose_spec
  exact (half.2.2.2.choose, half.2.2.2.choose_spec.2.2.2.2.2.choose)

set_option maxRecDepth 12000 in
set_option maxHeartbeats 2400000 in
/-- Before spectral localization, the squared microscopic half-turn residual is controlled
by the gradients of the input and of its macroscopic defect. -/
theorem actual_half_turn_gradient_bound
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64)
    (ρ : ℝ) (hρ : 0 < ρ) (hρ' : ρ < 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    let ops := halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ'
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - P
    let D := Q ∘L ops.1 ∘L Q
    let M := Lp.compMeasurePreservingₗᵢ ℝ Prod.snd (show MeasurePreserving _ J ν from ⟨measurable_snd, rfl⟩)
    ∀ T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν,
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
        (∀ (f : Lp ℝ 2 ν) (g : Lp E 2 ν), (f, g) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧ f =ᵐ[ν] φ ∧ g =ᵐ[ν] gradient φ) →
        ∀ (w : Lp ℝ 2 ν) (v : Lp E 2 ν), (w, v) ∈ G.closure.graph →
          ∃ d : Lp E 2 ν, (w - T w, d) ∈ G.closure.graph ∧
            let b := Q (ops.2 (M w))
            ‖b + D b‖ ^ 2 ≤ 96 * η * ‖d‖ * ‖v‖ := by
  classical
  intro μ J ν S ops P Q D M T hT G hG w v hw
  let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
    (hsmall.trans (by norm_num)) ρ hρ hρ'
  let ret := micro.2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec
  let half := ret.2.2.2.2.2.2.choose_spec.2.2.2.choose_spec
  let A := ops.1
  let U := ops.2
  have hcap : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  have hhalf : (β : ℝ) * η ≤ 1/2 := hsmall.trans (by norm_num)
  obtain ⟨gradTw, hgradTw, -⟩ := MacroscopicDerivativeFormula.actual_macroscopic_derivative_formula
    hα hαβ hV hH hη hcap T hT G hG w v hw
  let d := v - gradTw
  have hd : (w - T w, d) ∈ G.closure.graph := G.closure.graph.sub_mem hw hgradTw
  refine ⟨d, hd, ?_⟩
  intro b
  let r := Real.sqrt η
  let F := fun p : E × E => (p.2, (2:ℝ) • p.1 - p.2)
  let Λ := J.map F
  let mp : MeasurePreserving F J Λ := ⟨by dsimp [F]; fun_prop, rfl⟩
  let R := fun y : E => (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
  let q := fun y : E => (R y).map (fun x => r⁻¹ • (x-y))
  let a := fun y : E => ∫ x, v x ∂S y
  let defect := fun y : E => ‖a y‖^2 - covarianceBilin (q y) (a y) (a y)
  let affine := fun p : E × E => inner ℝ (a p.1) (p.2 - ∫ x, x ∂S p.1)
  let e := fun p : E × E => w p.2 - (∫ x, w x ∂S p.1) - affine p
  let residual := ‖v‖^2 - ∫ y, ‖a y‖^2 ∂ν
  obtain ⟨_, _, he, split, _, _, hvariance, herr⟩ :=
    ConditionalAffineApproximation.actual_conditional_affine_approximation
      hα hαβ hV hH hη hcap G hG w v hw
  change MemLp e 2 Λ at he
  change ∫ x, e x ^ 2 ∂Λ ≤ 4 * η * residual at herr
  change (∫ p, ‖v p.2 - a p.1‖^2 ∂Λ) = residual at hvariance
  have hres : 0 ≤ residual := by
    rw [← hvariance]
    exact integral_nonneg fun p => sq_nonneg _
  obtain ⟨hpos, hint, henergy⟩ := ConditionalAffineEnergy.actual_conditional_affine_energy
    hα hαβ hV hH hη hsmall T hT G hG w v d hw hd
  change Integrable defect ν at hint
  change residual + ∫ y, defect y ∂ν ≤ 3 * ‖d‖ * ‖v‖ at henergy
  have hpos' : 0 ≤ ∫ y, defect y ∂ν := integral_nonneg hpos
  -- Use the conditional kernel to select a measurable version of the coefficient.
  obtain ⟨_, _, _, S₀, hS₀, hS, _⟩ := CenteredDefectOperator.actual_centered_selfadjoint_defect
    hα hαβ hV hH hη hcap
  let : IsMarkovKernel S₀ := hS₀
  have ha : Measurable a := by
    have eq : a = fun y => ∫ x, v x ∂S₀ y := funext fun y => by
      change (∫ x, v x ∂S y) = _
      rw [hS y]
    rw [eq]
    exact ((Lp.stronglyMeasurable v).comp_measurable measurable_snd
      |>.integral_kernel_prod_right' (κ := S₀)).measurable
  obtain ⟨H', A', _, law', act', _, global⟩ := ActualAffineHalfTurn.actual_affine_half_turn
    hα hαβ hV hH hη hhalf ρ hρ hρ'
  -- Equality on every starting pair identifies the returned-position kernel of C.2.
  let H := micro.2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose
  have row (y x : E) : H' (y,x) = H (y,x) := by
    have eqR : R y = (volume : Measure E).tilted (fun t => -V t - ‖t-y‖^2/(2*η)) :=
      have exponents (t : E) : -(V t + ‖t-y‖^2/(2*η)) = -V t - ‖t-y‖^2/(2*η) := by ring
      congrArg ((volume : Measure E).tilted) (funext exponents)
    have eqDraw := congrArg (fun m : Measure E => (m.prod (stdGaussian E)).prod
      (Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ)))) eqR
    let Z := micro.2.choose_spec.choose
    let endpoint := fun u : (E × E) × (ℕ → ℝ) =>
      (Z y u.1.1 (x, u.1.2) ⟨Real.pi, Real.pi_pos.le⟩ u.2).1
    exact (law' y x).trans ((congrArg (Measure.map endpoint) eqDraw).trans (ret.2.2.1 y x).symm)
  have sameOp : A' = A := by
    apply ContinuousLinearMap.ext
    intro g
    apply Lp.ext
    have h1 := act' (g : E × E → ℝ) (Lp.memLp g)
    have h2 := (half.2.2.2.choose_spec.2.2.1 (g : E × E → ℝ) (Lp.memLp g)).2
    change (A' _) =ᵐ[J] (fun z : E × E => ∫ t, g (t,z.2) ∂H' (z.2,z.1)) at h1
    change (A _) =ᵐ[J] (fun z : E × E => ∫ t, g (t,z.2) ∂H (z.2,z.1)) at h2
    rw [Lp.toLp_coeFn] at h1 h2
    refine h1.trans (Filter.EventuallyEq.trans ?_ h2.symm)
    filter_upwards with z
    exact congrArg (fun m : Measure E => ∫ t, g (t,z.2) ∂m) (row z.2 z.1)
  subst A'
  let f := fun z : E × E => inner ℝ (a z.2) (r⁻¹ • (z.1-z.2) - ∫ t, t ∂q z.2)
  obtain ⟨hf, _, hbound⟩ := global a ha hint
  change MemLp f 2 J at hf
  let L := hf.toLp f
  change ‖L + D L‖^2 ≤ 88 * (β : ℝ) * η * ∫ y, defect y ∂ν at hbound
  let err := (Lp.compMeasurePreservingₗᵢ ℝ F mp) (he.toLp e)
  have hcoord (p : E × E) : affine (F p) = (2*r) * f p := by
    have mean := reflected_mean hα hαβ hV hH hη hhalf p.2
    change (∫ x, x ∂S p.2) = p.2 + (2*r) • ∫ t, t ∂q p.2 at mean
    change inner ℝ (a p.2) ((2:ℝ) • p.1 - p.2 - ∫ x, x ∂S p.2) = _
    rw [mean]
    change _ = (2*r) * inner ℝ (a p.2) _
    rw [← real_inner_smul_right]
    congr 1
    rw [smul_sub, smul_smul, mul_assoc, mul_inv_cancel₀ (Real.sqrt_pos.mpr hη).ne', mul_one]
    module
  have hU := half.2.2.2.choose_spec.2.2.2.2.2.choose_spec.1
  have hsplit := split U.toContinuousLinearMap hU M.toContinuousLinearMap
    (fun g => Lp.coeFn_compMeasurePreserving g ⟨measurable_snd, rfl⟩)
  have heRep : ⇑err =ᵐ[J] fun z => e (F z) :=
    (Lp.coeFn_compMeasurePreserving _ mp).trans (mp.quasiMeasurePreserving.ae_eq_comp he.coeFn_toLp)
  have hb : b = (2*r) • L + err := by
    apply Lp.ext
    filter_upwards [hsplit, Lp.coeFn_add ((2*r) • L) err, Lp.coeFn_smul (2*r) L,
      hf.coeFn_toLp, heRep] with p hs hsum hsm hL her
    change b p = affine (F p) + e (F p) at hs
    change L p = f p at hL
    change b p = (((2*r) • L + err : Lp ℝ 2 J) : E × E → ℝ) p
    rw [hs, hsum, Pi.add_apply, hsm, Pi.smul_apply, hL, her, hcoord]
    rfl
  have en : ‖err‖^2 = ∫ p, e p ^ 2 ∂Λ := by
    rw [show ‖err‖ = ‖he.toLp e‖ from (Lp.compMeasurePreservingₗᵢ ℝ F mp).norm_map _,
      ← real_inner_self_eq_norm_sq, L2.inner_def]
    apply integral_congr_ae
    filter_upwards [he.coeFn_toLp] with x hx
    simp [hx, sq]
  let Y := lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J
  let : Fact (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E) ≤
      (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  have hQ (x : Lp ℝ 2 J) : ‖Q x‖ ≤ ‖x‖ := by
    change ‖((1 : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J) - Y.starProjection) x‖ ≤ ‖x‖
    rw [← Y.starProjection_orthogonal']
    exact Yᗮ.norm_starProjection_apply_le x
  have hA : ‖A‖ ≤ 1 := half.2.2.2.choose_spec.2.1
  have hD : ‖D err‖ ≤ ‖err‖ := (hQ _).trans <| (A.le_opNorm _).trans <|
    (mul_le_mul_of_nonneg_right hA (norm_nonneg _)).trans (by simpa using hQ err)
  have hErr := (norm_add_le err (D err)).trans (add_le_add le_rfl hD)
  have result : b + D b = (2*r) • (L + D L) + (err + D err) := by
    rw [hb, map_add, map_smul, smul_add]
    abel
  have htri := norm_add_le ((2*r) • (L + D L)) (err + D err)
  rw [← result, norm_smul, Real.norm_of_nonneg (by positivity : 0 ≤ 2*r)] at htri
  have hlin : ‖b + D b‖ ≤ (2*r)*‖L+D L‖ + 2*‖err‖ := by linarith only [htri, hErr]
  have hr2 : r^2 = η := Real.sq_sqrt hη.le
  have hsq := pow_le_pow_left₀ (norm_nonneg _) hlin 2
  have hsum : ‖b+D b‖^2 ≤ 8 * η * ‖L+D L‖^2 + 8 * ‖err‖^2 := by
    nlinarith only [hsq, sq_nonneg ((2*r)*‖L+D L‖ - 2*‖err‖),
      congrArg (fun z => z * ‖L+D L‖^2) hr2]
  rw [en] at hsum
  have hcoef : 8 * η * (88 * (β : ℝ) * η * ∫ y, defect y ∂ν) ≤ 32 * η * ∫ y, defect y ∂ν := by
    nlinarith only [mul_nonneg (mul_nonneg hη.le hpos') (sub_nonneg.mpr hsmall),
      mul_nonneg hη.le hpos']
  nlinarith only [hsum, mul_le_mul_of_nonneg_left hbound (show 0 ≤ 8*η by positivity),
    hcoef, herr, mul_le_mul_of_nonneg_left henergy (show 0 ≤ 32*η by positivity)]

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
