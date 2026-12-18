import AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredRootOrderInverse
import AutoSamplingTheory.ExampleCases.ProximalBPS.JointLawGeometry
import AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicLowerBound
import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.WeightedGradientDistribution
import AutoSamplingTheory.TechnicalLemmas.Measure.L2RealSquareRootUnique

/-!
# Uniform macroscopic coercivity

Lemma B.1 of arXiv:2609.06905v1 as one statement about the operators of Appendix B. The estimates come
from earlier modules: the gradient bound (B.13), the lower bound in (B.14) and the spectral gap (B.15).
This file identifies the conditional expectation (B.1) with integration against the conditional law of
Proposition 2.1, shows that the gradient in (B.13) is the weak gradient and a limit of gradients of
smooth compactly supported functions, and joins the parts for one family of operators.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicCoercivity

open MeasureTheory ProbabilityTheory InnerProductSpace Filter Topology
open scoped NNReal ENNReal ContDiff
noncomputable section

/-- The conditional expectation given the second coordinate is integration against the conditional law. -/
private theorem condExp_formula {X Y : Type*} [MeasurableSpace X] [StandardBorelSpace X] [Nonempty X]
    [MeasurableSpace Y] {m : Measure (X × Y)} [IsProbabilityMeasure m] {R : Kernel Y X} [IsMarkovKernel R]
    (hR : m.map Prod.swap = m.snd ⊗ₘ R) (g : Lp ℝ 2 m) :
    ((condExpL2 ℝ ℝ measurable_snd.comap_le g : lpMeas ℝ ℝ _ 2 m) : X × Y → ℝ) =ᵐ[m]
      fun z => ∫ x, g (x, z.2) ∂R z.2 := by
  have hg : Integrable g m := (Lp.memLp g).integrable (by norm_num)
  have h1 : ((condExpL2 ℝ ℝ measurable_snd.comap_le g : lpMeas ℝ ℝ _ 2 m) : X × Y → ℝ) =ᵐ[m]
      m[g | MeasurableSpace.comap Prod.snd inferInstance] := by
    have h := (Lp.memLp g).condExpL2_ae_eq_condExp (𝕜 := ℝ) measurable_snd.comap_le
    rwa [Lp.toLp_coeFn] at h
  have h2 := condExp_prod_ae_eq_integral_condDistrib (μ := m) (X := Prod.snd) (Y := Prod.fst)
    (f := fun p : Y × X => g (p.2, p.1)) measurable_snd measurable_fst.aemeasurable
    ((Lp.stronglyMeasurable g).comp_measurable measurable_swap) hg
  have h3 : condDistrib Prod.fst Prod.snd m =ᵐ[m.map Prod.snd] R :=
    condDistrib_ae_eq_of_measure_eq_compProd Prod.snd measurable_fst.aemeasurable hR
  filter_upwards [h1, h2, ae_of_ae_map measurable_snd.aemeasurable h3] with z h1 h2 h3
  rw [h1, h2, h3]

/-- A pair in the closed graph of the gradient on smooth compactly supported functions consists of a
function and its weak gradient. Both are limits in `L²` of smooth functions and their gradients. -/
private theorem weak_gradient {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E] {W : E → ℝ} (hW : ContDiff ℝ 1 W)
    (hI : Integrable fun x => Real.exp (-W x)) {ν : Measure E}
    (hν : ν = (volume : Measure E).tilted fun x => -W x) {D : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν}
    (hD : D.IsClosable) (hgraph : ∀ (u : Lp ℝ 2 ν) (G : Lp E 2 ν), (u, G) ∈ D.graph ↔
      ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧ u =ᵐ[ν] φ ∧ G =ᵐ[ν] gradient φ)
    {u : Lp ℝ 2 ν} {G : Lp E 2 ν} (h : (u, G) ∈ D.closure.graph) :
    (LocallyIntegrable u ∧ LocallyIntegrable G ∧
      ∀ ψ : E → ℝ, ContDiff ℝ 1 ψ → HasCompactSupport ψ → ∀ v : E,
        ∫ y, ψ y * inner ℝ (G y) v = -∫ y, u y * fderiv ℝ ψ y v) ∧
    ∃ φ : ℕ → E → ℝ, (∀ n, ContDiff ℝ ∞ (φ n) ∧ HasCompactSupport (φ n)) ∧
      Tendsto (fun n => eLpNorm (fun y => φ n y - u y) 2 ν) atTop (𝓝 0) ∧
      Tendsto (fun n => eLpNorm (fun y => gradient (φ n) y - G y) 2 ν) atTop (𝓝 0) := by
  constructor
  · subst hν
    obtain ⟨h1, h2, h3⟩ := TechnicalLemmas.FunctionalInequalities.WeightedGradientDistribution.closed_gradient_distributional
      W hW hI D hD hgraph u G h
    exact ⟨h1, h2, fun ψ hψ hc v => (h3 ψ hψ hc v).2.2⟩
  · have hs : (u, G) ∈ closure (D.graph : Set (Lp ℝ 2 ν × Lp E 2 ν)) := by
      have h' := h
      rw [← hD.graph_closure_eq_closure_graph] at h'
      exact h'
    obtain ⟨p, hp, hlim⟩ := mem_closure_iff_seq_limit.1 hs
    have hp' (n : ℕ) : ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
        (p n).1 =ᵐ[ν] φ ∧ (p n).2 =ᵐ[ν] gradient φ := (hgraph (p n).1 (p n).2).1 (hp n)
    choose φ hφ hc h1 h2 using hp'
    have hl1 : Tendsto (fun n => (p n).1) atTop (𝓝 u) := (continuous_fst.tendsto _).comp hlim
    have hl2 : Tendsto (fun n => (p n).2) atTop (𝓝 G) := (continuous_snd.tendsto _).comp hlim
    refine ⟨φ, fun n => ⟨hφ n, hc n⟩, ?_, ?_⟩
    · refine ((Lp.tendsto_Lp_iff_tendsto_eLpNorm' _ _).1 hl1).congr fun n => eLpNorm_congr_ae ?_
      filter_upwards [h1 n] with y hy
      rw [Pi.sub_apply, hy]
    · refine ((Lp.tendsto_Lp_iff_tendsto_eLpNorm' _ _).1 hl2).congr fun n => eLpNorm_congr_ae ?_
      filter_upwards [h2 n] with y hy
      rw [Pi.sub_apply, hy]

/-- A lower bound for an operator on a subspace, transported by an isometry. -/
private theorem lower_bound_of_restriction {X Y : Type*} [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [NormedAddCommGroup Y] [InnerProductSpace ℝ Y] (e : X ≃ₗᵢ[ℝ] Y) (Γ : X →L[ℝ] X) (H : Submodule ℝ Y)
    {Γ₀ : H →L[ℝ] H} {γ : ℝ} (h : ∀ f : H, (Γ₀ f : Y) = e (Γ (e.symm f)))
    (pos : (Γ₀ - γ • (1 : H →L[ℝ] H)).IsPositive) {f : X} (hf : e f ∈ H) :
    γ * ‖f‖ ^ 2 ≤ inner ℝ f (Γ f) := by
  have h1 := pos.inner_nonneg_left ⟨e f, hf⟩
  rw [sub_apply, inner_sub_left, smul_apply, real_inner_smul_left, one_apply_eq_self, Submodule.coe_inner,
    Submodule.coe_inner, h, e.symm_apply_apply, e.inner_map_map, e.inner_map_map, real_inner_self_eq_norm_sq,
    real_inner_comm] at h1
  linarith

set_option maxHeartbeats 1600000 in
set_option maxRecDepth 12000 in
/-- Lemma B.1. `joint` is the law of `(X, Y)` and `ν` the law of `Y`. The map `I` identifies `L²(ν)` with
the functions of `y` in `L²(joint)`, `P` is the conditional expectation (B.1), `U` the reflection (B.4),
`T` the operator `U_PP` and `Γ` the square root (B.10). The conclusions are the remark on `γ` after
(B.12); part (1), where `G` is the weak gradient of `T f` and the last equality is for `U_⊥P f`; and
part (2) with its consequence (B.15) on functions with mean zero. -/
theorem uniform_macroscopic_coercivity
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let joint : Measure (E × E) := Measure.map (fun z => (z.1, z.1 + Real.sqrt η • z.2))
      (((volume : Measure E).tilted fun x => -V x).prod (stdGaussian E))
    let ν : Measure E := joint.snd
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η))
    let ρ : ℝ := (1 - α * η) / (1 + α * η)
    let γ : ℝ := Real.sqrt (1 - ρ ^ 2)
    γ = 2 * Real.sqrt (α * η) / (1 + α * η) ∧ 1 / 2 * Real.sqrt (α * η) ≤ γ ∧
    ∃ (I : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 joint) (P U : Lp ℝ 2 joint →L[ℝ] Lp ℝ 2 joint)
      (T Γ : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν),
      (∀ f : Lp ℝ 2 ν, I f =ᵐ[joint] fun z => f z.2) ∧
      (∀ g : Lp ℝ 2 joint, P g =ᵐ[joint] fun z => ∫ x, g (x, z.2) ∂q z.2) ∧
      (∀ g : Lp ℝ 2 joint, U g =ᵐ[joint] fun z => g (z.1, (2 : ℝ) • z.1 - z.2)) ∧
      I ∘L T = P ∘L U ∘L P ∘L I ∧ Γ.IsPositive ∧ Γ ∘L Γ = 1 - T ∘L T ∧
      (∀ f : Lp ℝ 2 ν, ∃ G : Lp E 2 ν,
        (LocallyIntegrable (T f) ∧ LocallyIntegrable G ∧
          ∀ ψ : E → ℝ, ContDiff ℝ 1 ψ → HasCompactSupport ψ → ∀ v : E,
            ∫ y, ψ y * inner ℝ (G y) v = -∫ y, T f y * fderiv ℝ ψ y v) ∧
        (∃ φ : ℕ → E → ℝ, (∀ n, ContDiff ℝ ∞ (φ n) ∧ HasCompactSupport (φ n)) ∧
          Tendsto (fun n => eLpNorm (fun y => φ n y - T f y) 2 ν) atTop (𝓝 0) ∧
          Tendsto (fun n => eLpNorm (fun y => gradient (φ n) y - G y) 2 ν) atTop (𝓝 0)) ∧
        4 * η * ‖G‖ ^ 2 ≤ ‖f‖ ^ 2 - ‖T f‖ ^ 2 ∧ ‖f‖ ^ 2 - ‖T f‖ ^ 2 = ‖Γ f‖ ^ 2 ∧
        ‖Γ f‖ ^ 2 = ‖((1 - P) ∘L U ∘L P ∘L I) f‖ ^ 2) ∧
      ∀ f : Lp ℝ 2 ν, ∫ y, f y ∂ν = 0 →
        ∫ y, T f y ∂ν = 0 ∧ ∫ y, Γ f y ∂ν = 0 ∧ ‖T f‖ ≤ ρ * ‖f‖ ∧
        -(1 / 2) * ‖f‖ ^ 2 ≤ inner ℝ f (T f) ∧ γ * ‖f‖ ^ 2 ≤ inner ℝ f (Γ f) := by
  intro joint ν q ρ γ
  have ha : 0 < (α : ℝ) * η := mul_pos hα hη
  have ha1 : (α : ℝ) * η ≤ 1 :=
    (mul_le_mul_of_nonneg_right (by exact_mod_cast hαβ) hη.le).trans hβη
  have hd : 0 < 1 + (α : ℝ) * η := by positivity
  have hρ : 0 ≤ ρ := div_nonneg (sub_nonneg.2 ha1) hd.le
  have hγ : γ = 2 * Real.sqrt (α * η) / (1 + α * η) := by
    refine (Real.sqrt_eq_iff_eq_sq ?_ (by positivity)).2 ?_
    · rw [sub_nonneg]
      exact pow_le_one₀ hρ ((div_le_one hd).2 (by linarith))
    · simp only [ρ, div_pow, mul_pow, Real.sq_sqrt ha.le]
      field_simp
      ring
  have hγ' : 1 / 2 * Real.sqrt (α * η) ≤ γ := by
    rw [hγ, le_div_iff₀ hd]
    nlinarith [Real.sqrt_nonneg ((α : ℝ) * η)]
  refine ⟨hγ, hγ', ?_⟩
  obtain ⟨-, hj, ⟨R, hR, hRq, hdis⟩, -, -, -, hsnd, hUc, -, -, -⟩ :=
    JointLawGeometry.joint_law_geometry hα hαβ hV hH hη hβη
  rw [hj] at hdis hsnd
  obtain ⟨-, hJ, hν, S, -, hS, -, -, -, U, hU, -, -, I, hI, T, hT⟩ :=
    L2MacroscopicMean.actual_macroscopic_l2_mean hα hαβ hV hH hη hβη
  obtain ⟨-, D, -, hD, -, hDg, T', K, hK⟩ := RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hβη
  have hlow := MacroscopicLowerBound.actual_macroscopic_lower_bound hα hαβ hV hH hη hβη
  obtain ⟨-, -, -, -, -, S₁, -, hS₁, -, -, -, e, he, -, -, -, -, T₁, hT₁s, hT₁, -, -, -, -, Γ, hΓ, hΓ2, -, -, -,
    o, ho, hTo, hoi, hcen, hΓo, -, Γ₀, hΓ₀, -, horder, -⟩ :=
    CenteredRootOrderInverse.actual_centered_root_order_inverse hα hαβ hV hH hη hβη
  have hJ' : IsProbabilityMeasure joint := hJ
  have hν' : IsProbabilityMeasure ν := hν
  let P : Lp ℝ 2 joint →L[ℝ] Lp ℝ 2 joint :=
    (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 joint).subtypeL ∘L
      condExpL2 ℝ ℝ measurable_snd.comap_le
  -- The facts on the operators, in the form of the statement.
  have hT' : ∀ f : Lp ℝ 2 ν, P (I f) = I f ∧ I (T f) = P (U (P (I f))) ∧
      T f =ᵐ[ν] (fun y => ∫ x, f x ∂S y) ∧
      ‖U (P (I f)) - P (U (P (I f)))‖ ^ 2 = ‖f‖ ^ 2 - ‖T f‖ ^ 2 := fun f => by
    obtain ⟨h1, h2, -, h4, -, -, -, h8⟩ := hT f
    exact ⟨h1, h2, h4, h8⟩
  have eS : ∀ y, S y = S₁ y := fun y => (hS y).trans (hS₁ y).symm
  have eT : T' = T := ContinuousLinearMap.ext fun f => Lp.ext <|
    (hK f).2.2.1.trans (((hT' f).2.2.1.trans (ae_of_all _ fun y => by simp only [hS])).symm)
  have eT₁ : T₁ = T := ContinuousLinearMap.ext fun f => Lp.ext <|
    (hT₁ f).2.1.trans (((hT' f).2.2.1.trans (ae_of_all _ fun y => by simp only [eS])).symm)
  subst eT eT₁
  have hΓ2' : ∀ f : Lp ℝ 2 ν, Γ (Γ f) = f - T₁ (T₁ f) := fun f =>
    congrArg (fun A : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν => A f) hΓ2
  have hΓn : ∀ f : Lp ℝ 2 ν, ‖Γ f‖ ^ 2 = ‖f‖ ^ 2 - ‖T₁ f‖ ^ 2 := fun f => by
    have h1 : inner ℝ (Γ f) (Γ f) = inner ℝ (Γ (Γ f)) f := (hΓ.isSymmetric (Γ f) f).symm
    have h2 : inner ℝ (T₁ (T₁ f)) f = inner ℝ (T₁ f) (T₁ f) := hT₁s.isSymmetric (T₁ f) f
    rw [← real_inner_self_eq_norm_sq, h1, hΓ2', inner_sub_left, h2, real_inner_self_eq_norm_sq,
      real_inner_self_eq_norm_sq]
  have hoΓ : Γ o = 0 := by
    have h : e (Γ (e.symm (e o))) = 0 := hΓo
    rw [e.symm_apply_apply] at h
    exact (map_eq_zero_iff e e.injective).1 h
  have hmT : ∀ f : Lp ℝ 2 ν, ∫ y, T₁ f y ∂ν = ∫ y, f y ∂ν := fun f => (hT₁ f).2.2
  have hmΓ : ∀ f : Lp ℝ 2 ν, ∫ y, Γ f y ∂ν = 0 := fun f => by
    have h : inner ℝ (Γ o) f = inner ℝ o (Γ f) := hΓ.isSymmetric o f
    rw [← hoi, ← h, hoΓ, inner_zero_left]
  have hgap : ∀ f : Lp ℝ 2 ν, ∫ y, f y ∂ν = 0 → γ * ‖f‖ ^ 2 ≤ inner ℝ f (Γ f) := fun f hf => by
    rw [hγ]
    exact lower_bound_of_restriction e Γ _ hΓ₀ horder ((hcen (e f)).2 (by rw [e.symm_apply_apply]; exact hf))
  have hcontr : ∀ f : Lp ℝ 2 ν, ∫ y, f y ∂ν = 0 → ‖T₁ f‖ ≤ ρ * ‖f‖ := fun f hf => by
    have h1 : γ * ‖f‖ ^ 2 ≤ ‖f‖ * ‖Γ f‖ := (hgap f hf).trans (real_inner_le_norm _ _)
    have h2 : γ * ‖f‖ ≤ ‖Γ f‖ := by
      rcases (norm_nonneg f).eq_or_lt with h | h
      · rw [← h, mul_zero]; exact norm_nonneg _
      · refine le_of_mul_le_mul_left ?_ h
        linarith
    have h3 : (γ * ‖f‖) ^ 2 ≤ ‖Γ f‖ ^ 2 := pow_le_pow_left₀ (by positivity) h2 2
    have h4 : γ ^ 2 = 1 - ρ ^ 2 := Real.sq_sqrt (by
      rw [sub_nonneg]; exact pow_le_one₀ hρ ((div_le_one hd).2 (by linarith)))
    rw [hΓn, mul_pow, h4] at h3
    refine abs_le_of_sq_le_sq' ?_ (by positivity) |>.2
    nlinarith
  let W : E → ℝ := fun y => -Real.log (∫ x, Real.exp (-(V x + ‖x - y‖ ^ 2 / (2 * η))))
  have hνW : ν = (volume : Measure E).tilted fun y => -W y := hsnd
  have hWi : Integrable fun y => Real.exp (-W y) := by
    by_contra h
    exact IsProbabilityMeasure.ne_zero ν (hνW.trans (tilted_of_not_integrable h))
  have hP : ∀ g : Lp ℝ 2 joint, P g =ᵐ[joint] fun z => ∫ x, g (x, z.2) ∂q z.2 := fun g =>
    (condExp_formula hdis g).trans (ae_of_all _ fun z => by simp only [hRq]; rfl)
  have hlow' : ∀ f : Lp ℝ 2 ν, -(1 / 2) * ‖f‖ ^ 2 ≤ inner ℝ f (T₁ f) :=
    (hlow T₁ fun u => (hT' u).2.2.1.trans (ae_of_all _ fun y => by simp only [hS])).2
  refine ⟨I.toContinuousLinearMap, P, U.toContinuousLinearMap, T₁, Γ, hI, hP, hU,
    ContinuousLinearMap.ext fun f => (hT' f).2.1, hΓ, hΓ2, fun f => ?_, fun f hf =>
      ⟨(hmT f).trans hf, hmΓ f, hcontr f hf, hlow' f, hgap f hf⟩⟩
  obtain ⟨hgr, -, -, -, -, hb⟩ := hK f
  obtain ⟨h1, h2⟩ := weak_gradient (hUc.of_le (by norm_num)) hWi hνW hD hDg hgr
  exact ⟨K f, h1, h2, hb, (hΓn f).symm, (hΓn f).trans (hT' f).2.2.2.symm⟩

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicCoercivity
