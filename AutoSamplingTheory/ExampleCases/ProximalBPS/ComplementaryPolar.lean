import AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredUpperPolar
import Mathlib.Analysis.InnerProductSpace.Rayleigh

/-! # The complementary spectral interval in the proof of PBPS Proposition B.2 -/
namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ComplementaryPolar
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal RealInnerProductSpace ContDiff
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
open private upper_split from AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralGradients
noncomputable section

/-- Restrict the same conditional operator to the complementary reducing subspace.
The Rayleigh formula applies also when the subspace is zero. -/
private theorem complementary_norm {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (T : F →L[ℝ] F) (symm : T.IsSymmetric) (H : Submodule ℝ F)
    (inv : ∀ u ∈ H, T u ∈ H)
    (low : ∀ u : F, -(1 / 2 : ℝ) * ‖u‖ ^ 2 ≤ inner ℝ u (T u))
    (high : ∀ u ∈ Hᗮ, inner ℝ (T u) u ≤ (1 / 2 : ℝ) * ‖u‖ ^ 2)
    (u : F) (hu : u ∈ Hᗮ) : ‖T u‖ ≤ (1 / 2 : ℝ) * ‖u‖ := by
  have preserves (x : F) (hx : x ∈ Hᗮ) : T x ∈ Hᗮ := by
    intro y hy
    exact (symm y x).symm.trans (hx (T y) (inv y hy))
  let L := T.restrict preserves
  have hL : L.IsSymmetric := fun x y => symm (x : F) (y : F)
  have op : ‖L‖ ≤ (1 / 2 : ℝ) := by
    rw [L.norm_eq_iSup_rayleighQuotient hL]
    apply ciSup_le
    intro x
    change |inner ℝ (T (x : F)) (x : F) / ‖(x : F)‖ ^ 2| ≤ (1 / 2 : ℝ)
    by_cases hx : (x : F) = 0
    · simp [hx]
    rw [abs_div, abs_pow, abs_norm]
    apply (div_le_iff₀ (sq_pos_of_pos (norm_pos_iff.mpr hx))).mpr
    apply abs_le.mpr
    have lower := low (x : F)
    rw [real_inner_comm] at lower
    exact ⟨by linarith, high x x.property⟩
  exact (L.le_opNorm ⟨u, hu⟩).trans (mul_le_mul_of_nonneg_right op (norm_nonneg _))

/-- The positive shifted square root selects the same subspace for every choice of
witness. Its negative sign there and the physical lower form bound both endpoints. -/
private theorem complementary_energy {Ω : Type*} [MeasurableSpace Ω] (ν : Measure Ω)
    (T Γ K : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (hsa : IsSelfAdjoint T)
    (hn : ∀ w, ‖T w‖ ≤ ‖w‖)
    (hlo : ∀ w, -(1 / 2 : ℝ) * ‖w‖ ^ 2 ≤ inner ℝ w (T w))
    (energy : ∀ w, ‖Γ w‖ ^ 2 = ‖w‖ ^ 2 - ‖T w‖ ^ 2)
    (hK : K.IsPositive) :
    let A := T - (1 / 2 : ℝ) • (1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
    K * K = A * A → ∀ w ∈ (K - A).kerᗮ, (3 / 4 : ℝ) * ‖w‖ ^ 2 ≤ ‖Γ w‖ ^ 2 := by
  intro A hsq
  obtain ⟨K', hp, hs, hminus, -, hinv, -, -⟩ :=
    upper_split ν T 1 hsa hn ContinuousLinearMap.isPositive_one (Commute.one_left T)
  have same := TechnicalLemmas.Measure.L2RealSquareRootUnique.positive_square_roots_unique
    ν K K' hK hp (hsq.trans hs.symm)
  subst K'
  intro w hw
  have high (u : Lp ℝ 2 ν) (hu : u ∈ (K - A).kerᗮ) :
      inner ℝ (T u) u ≤ (1 / 2 : ℝ) * ‖u‖ ^ 2 := by
    have sign := congrArg (fun y : Lp ℝ 2 ν => inner ℝ y u) (hminus u hu)
    change inner ℝ (T u - (1 / 2 : ℝ) • u) u = inner ℝ (-(K u)) u at sign
    rw [inner_sub_left, real_inner_smul_left, real_inner_self_eq_norm_sq, inner_neg_left] at sign
    linarith [hK.inner_nonneg_left u]
  have bound := complementary_norm T hsa.isSymmetric (K - A).ker hinv hlo high w hw
  rw [energy]
  nlinarith [sq_le_sq' (by linarith [norm_nonneg (T w), norm_nonneg w] :
    -(1 / 2 * ‖w‖) ≤ ‖T w‖) bound]

set_option maxHeartbeats 2400000 in
set_option maxRecDepth 12000 in
/-- On the complementary interval of the centered macroscopic operator, the squared
defect controls three quarters of the input energy and the polar residual satisfies A3.Ex52. -/
theorem actual_complementary_polar_estimate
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
    let mY := MeasurableSpace.comap (Prod.snd : E × E → E) (inferInstance : MeasurableSpace E)
    letI : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    letI : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
    let HP := lpMeas ℝ ℝ mY 2 J
    ∃ (e : Lp ℝ 2 ν ≃ₗᵢ[ℝ] HP) (T Γ K : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν),
      (∀ u : Lp ℝ 2 ν, (e u : Lp ℝ 2 J) = M u) ∧
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      Γ.IsPositive ∧ Γ * Γ = 1 - T * T ∧
      let A := T - (1 / 2 : ℝ) • (1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
      K.IsPositive ∧ K * K = A * A ∧
      ∃ qP : HP, (∀ f : HP, inner ℝ qP f = ∫ y, (e.symm f) y ∂ν) ∧
        let HP0 := (innerSL ℝ qP).ker
        let ΓP := e.conjStarAlgEquiv Γ
        ∃ (R Inv : HP0 →L[ℝ] HP0),
          (∀ v : HP0, (R v : HP) = ΓP (v : HP)) ∧ Inv * R = 1 ∧ R * Inv = 1 ∧
          let Z := fun v : HP0 => Q (ops.2 ((Inv v : HP) : Lp ℝ 2 J))
          (∀ v : HP0, ‖Z v‖ = ‖v‖) ∧
          ∀ v : HP0, e.symm (v : HP) ∈ (K - A).kerᗮ →
            (3 / 4 : ℝ) * ‖v‖ ^ (2 : ℕ) ≤ ‖R v‖ ^ (2 : ℕ) ∧
            ‖Z v + D (Z v)‖ ≤ (2 : ℝ) * ‖v‖ ∧
            (2 : ℝ) * ‖v‖ ≤ (4 : ℝ) * ‖R v‖
 := by
  classical
  intro μ J ν S ops P Q D M mY HP
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  letI : NormedAddCommGroup HP := HP.normedAddCommGroup
  letI : InnerProductSpace ℝ HP := HP.innerProductSpace
  obtain ⟨e, T, Γ, K, he, ht, hg, hs, hk, hks, q, hq, R, Inv, hr, hl, hi, hiso, -⟩ :=
    CenteredUpperPolar.actual_centered_upper_polar_estimate hα hαβ hV hH hη hsmall ρ hρ hρ'
  have cap : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  obtain ⟨-, -, -, kernel, -, hkern, -, -, -, T₀, hsa, action, -, root, -, -, energy, unique⟩ :=
    RealDefectRootUnique.actual_unique_positive_real_defect_root hα hαβ hV hH hη cap
  have same : T₀ = T := ContinuousLinearMap.ext fun w => Lp.ext <| by
    apply (action w).2.1.trans
    filter_upwards [ht w] with y hy
    rw [hy, hkern y]
  subst T₀
  have sameRoot := unique Γ hg hs
  subst root
  have lower := (MacroscopicLowerBound.actual_macroscopic_lower_bound hα hαβ hV hH hη cap T ht).2
  have qnorm (x : Lp ℝ 2 J) : ‖Q x‖ ≤ ‖x‖ := by
    change ‖((1 : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J) - HP.starProjection) x‖ ≤ ‖x‖
    rw [← HP.starProjection_orthogonal']
    exact HPᗮ.norm_starProjection_apply_le x
  have halfNorm : ‖ops.1‖ ≤ 1 := by
    dsimp only [ops, halfTurnAndReflection, Prod.fst]
    let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
      (hsmall.trans (by norm_num)) ρ hρ hρ'
    let ret := micro.2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec
    let half := ret.2.2.2.2.2.2.choose_spec.2.2.2.choose_spec
    exact half.2.2.2.choose_spec.2.1
  have contraction (x : Lp ℝ 2 J) : ‖D x‖ ≤ ‖x‖ :=
    (qnorm _).trans <| (ops.1.le_opNorm _).trans <|
      (mul_le_mul_of_nonneg_right halfNorm (norm_nonneg _)).trans (by simpa using qnorm x)
  refine ⟨e, T, Γ, K, he, ht, hg, hs, ?_⟩
  intro A
  refine ⟨hk, hks, q, hq, ?_⟩
  intro HP0 ΓP
  letI : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  letI : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  change HP0 →L[ℝ] HP0 at R Inv
  refine ⟨R, Inv, hr, hl, hi, ?_⟩
  intro Z
  refine ⟨hiso, ?_⟩
  intro v hv
  let w := e.symm (v : HP)
  have nw : ‖w‖ = ‖v‖ := e.symm.norm_map (v : HP)
  have pull : e.symm (R v : HP) = Γ w :=
    (congrArg e.symm (hr v)).trans (e.symm_apply_apply _)
  have nr : ‖Γ w‖ = ‖R v‖ := (congrArg norm pull.symm).trans (e.symm.norm_map _)
  have gap := complementary_energy ν T Γ K hsa (fun u => (action u).1) lower energy hk hks w hv
  rw [nw, nr] at gap
  have triangle := (norm_add_le (Z v) (D (Z v))).trans (add_le_add le_rfl (contraction (Z v)))
  rw [hiso v] at triangle
  refine ⟨gap, by linarith, ?_⟩
  nlinarith [sq_nonneg ‖v‖, norm_nonneg v, norm_nonneg (R v)]

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ComplementaryPolar
