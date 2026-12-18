import AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralInterpolation
import AutoSamplingTheory.ExampleCases.ProximalBPS.PolarIsometry

/-! # The centered polar substitution in the proof of PBPS Proposition B.2 -/
namespace AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredUpperPolar
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal RealInnerProductSpace ContDiff
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
open private commute_of_shift from AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralGradients
noncomputable section

/-- Coercivity on a closed invariant subspace makes the restriction onto.
The preimage there agrees with the inverse on the ambient Hilbert space. -/
private theorem inverse_mem_of_coercive {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (H : Submodule ℝ F) [CompleteSpace H] (R I : F →L[ℝ] F) (hleft : I * R = 1)
    (preserves : ∀ x ∈ H, R x ∈ H) {c : ℝ} (hc : 0 < c)
    (order : (R - c • (1 : F →L[ℝ] F)).IsPositive) (v : F) (hv : v ∈ H) : I v ∈ H := by
  let L := R.restrict preserves
  have unit : IsUnit L := by
    apply ContinuousLinearMap.isUnit_of_forall_le_norm_inner_map L (c := ⟨c, hc.le⟩) hc
    intro z
    rw [Real.norm_eq_abs]
    apply le_trans _ (le_abs_self _)
    change ‖(z : F)‖ ^ 2 * c ≤ inner ℝ (R z) (z : F)
    have hz := order.inner_nonneg_left (z : F)
    simp only [sub_apply, smul_apply,
      one_apply_eq_self, inner_sub_left, real_inner_smul_left,
      real_inner_self_eq_norm_sq] at hz
    linarith
  obtain ⟨z, hz⟩ := (ContinuousLinearMap.isUnit_iff_bijective.mp unit).surjective ⟨v, hv⟩
  have hRz : R (z : F) = v := congrArg Subtype.val hz
  have hIz : I v = (z : F) := by
    rw [← hRz]
    exact DFunLike.congr_fun hleft (z : F)
  exact hIz ▸ z.property

/-- Pull the interpolated residual through the inverse on the centered space. The
kernel of the spectral cutoff after lifting is closed; coercivity supplies its inverse. -/
private theorem substitute_on_upper_range
    {X Y F : Type*} [NormedAddCommGroup X] [InnerProductSpace ℝ X] [CompleteSpace X]
    [NormedAddCommGroup Y] [NormedSpace ℝ Y] [NormedAddCommGroup F]
    (j : X →L[ℝ] Y) (R I : X →L[ℝ] X) (Γ C : Y →L[ℝ] Y)
    (b : Y → F) (Z : X → F) (D : F → F) {γ : ℝ} (hγ : 0 < γ)
    (order : (R - γ • (1 : X →L[ℝ] X)).IsPositive)
    (leftInv : I * R = 1) (rightInv : R * I = 1) (comm : Commute C Γ)
    (normLift : ∀ x, ‖j x‖ = ‖x‖) (pull : ∀ x, j (R x) = Γ (j x))
    (polar : ∀ x, b (j (I x)) = Z x)
    (residual : ∀ w ∈ C.ker, ‖b w + D (b w)‖ ^ 2 ≤ 64 * ‖Γ w‖ * ‖Γ (Γ (Γ w))‖)
    (v : X) (hv : j v ∈ C.ker) : j (I v) ∈ C.ker ∧
      ‖Z v + D (Z v)‖ ^ 2 ≤ 64 * ‖v‖ * ‖R (R v)‖ := by
  let L := C ∘L j
  let : CompleteSpace L.ker := L.isClosed_ker.completeSpace_coe
  have invariant (u : X) (hu : u ∈ L.ker) : R u ∈ L.ker := by
    change C (j (R u)) = 0
    rw [pull]
    exact (DFunLike.congr_fun comm.eq (j u)).trans
      ((congrArg Γ (show C (j u) = 0 from hu)).trans (map_zero Γ))
  have kept := inverse_mem_of_coercive L.ker R I leftInv invariant hγ order v hv
  refine ⟨kept, ?_⟩
  have cancel : R (I v) = v := DFunLike.congr_fun rightInv v
  have first : Γ (j (I v)) = j v := (pull (I v)).symm.trans (congrArg j cancel)
  have third : Γ (Γ (Γ (j (I v)))) = j (R (R v)) :=
    (congrArg (fun y => Γ (Γ y)) first).trans
      ((congrArg Γ (pull v).symm).trans (pull (R v)).symm)
  have estimate := residual (j (I v)) kept
  rw [third, first, normLift, normLift, polar] at estimate
  exact estimate

set_option maxHeartbeats 5000000 in
set_option maxRecDepth 12000 in
/-- The chosen microscopic construction reflects every joint function by the same
position-preserving coordinate involution. -/
private theorem reflection_action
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
    let ops := halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ'
    ∀ g : Lp ℝ 2 J, (ops.2 g : E × E → ℝ) =ᵐ[J] g ∘
      (fun z : E × E => (z.1, (2 : ℝ) • z.1 - z.2)) := by
  intro μ J ops
  dsimp only [ops, halfTurnAndReflection, Prod.snd]
  let micro := ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
    (hsmall.trans (by norm_num)) ρ hρ hρ'
  let ret := micro.2.choose_spec.choose_spec.2.2.2.2.choose_spec.2.2.choose_spec
  let half := ret.2.2.2.2.2.2.choose_spec.2.2.2.choose_spec
  have action := half.2.2.2.choose_spec.2.2.2.2.2.choose_spec.1
  exact action

set_option maxHeartbeats 3300000 in
set_option maxRecDepth 12000 in
/-- The polar factor on centered inputs is the microscopic reflection applied after the
centered inverse root. Substitution in (C.14) gives the first upper-range bound in B.2. -/
theorem actual_centered_upper_polar_estimate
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
          ∀ v : HP0, e.symm (v : HP) ∈ (K - A).ker →
            e.symm (Inv v : HP) ∈ (K - A).ker ∧
            ‖Z v + D (Z v)‖ ^ (2 : ℕ) ≤ (64 : ℝ) * ‖v‖ * ‖R (R v)‖
 := by
  classical
  intro μ J ν S ops P Q D M mY HP
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  letI : NormedAddCommGroup HP := HP.normedAddCommGroup
  letI : InnerProductSpace ℝ HP := HP.innerProductSpace
  have polar := PolarIsometry.actual_centered_polar_isometry hα hαβ hV hH hη
    (hsmall.trans (by norm_num))
  obtain ⟨-, -, -, -, hPf, kernel, -, hk, -, -, -, e, he, U, hU, -, -, T, hsa, hT,
    -, -, -, -, Γ, hΓ, hs, -, -, -, q, -, -, hq, -, -, hγ, R, hR, -, horder,
    -, Inv, hleft, hright, -, B0, hB, V0, hV0, -, -, hnorm⟩ := polar
  have act (u : Lp ℝ 2 ν) : (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y := by
    apply (hT u).2.1.trans
    filter_upwards with y
    change (∫ x, u x ∂kernel y) = ∫ x, u x ∂S y
    rw [hk y]
  obtain ⟨K, hK, hsq, -, -, bound⟩ := UpperSpectralInterpolation.actual_upper_spectral_interpolation
    hα hαβ hV hH hη hsmall ρ hρ hρ' T act Γ hΓ hs
  refine ⟨e, T, Γ, K, he, act, hΓ, hs, ?_⟩
  intro A
  refine ⟨hK, hsq, e q, ?_, ?_⟩
  · intro f
    simpa only [e.inner_map_map, e.apply_symm_apply] using
      (e.inner_map_map q (e.symm f)).trans (hq (e.symm f))
  intro HP0 ΓP
  letI : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  letI : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  let : CompleteSpace HP0 := (innerSL ℝ (e q)).isClosed_ker.completeSpace_coe
  change HP0 →L[ℝ] HP0 at R Inv
  change HP0 →L[ℝ] P.ker at B0 V0
  change ∀ v : HP0, (R v : HP) = ΓP (v : HP) at hR
  change Inv * R = (1 : HP0 →L[ℝ] HP0) at hleft
  change R * Inv = (1 : HP0 →L[ℝ] HP0) at hright
  refine ⟨R, Inv, hR, hleft, hright, ?_⟩
  intro Z
  have sameU (g : Lp ℝ 2 J) : U g = ops.2 g := by
    exact Lp.ext ((hU g).trans ((reflection_action hα hαβ hV hH hη hsmall ρ hρ hρ') g).symm)
  constructor
  · intro v
    have hb := hB (Inv v)
    change (B0 (Inv v) : Lp ℝ 2 J) = Q (U (P ((Inv v : HP) : Lp ℝ 2 J))) at hb
    have projection := hPf (Inv v : HP)
    have hz : (V0 v : Lp ℝ 2 J) = Z v :=
      (congrArg (fun u : P.ker => (u : Lp ℝ 2 J)) (DFunLike.congr_fun hV0 v)).trans
        (hb.trans (congrArg Q ((congrArg U projection).trans (sameU _))))
    exact (congrArg norm hz.symm).trans (hnorm v)
  have hcomm : Commute Γ T := by
    apply commute_of_shift ν Γ T hΓ hsa (fun u => (hT u).1)
    rw [hs]
    show (1 - T * T) * T = T * (1 - T * T)
    noncomm_ring
  have hΓA : Commute Γ A := hcomm.sub_right ((Commute.one_right Γ).smul_right _)
  have hKΓ : Commute K Γ := TechnicalLemmas.Measure.L2RealSquareCommute.positive_square_commutation
    ν K Γ hK hΓ (hsq ▸ hΓA.symm.mul_left hΓA.symm)
  let Y : HP0 →L[ℝ] Lp ℝ 2 ν := e.symm.toLinearIsometry.toContinuousLinearMap ∘L HP0.subtypeL
  let b (w : Lp ℝ 2 ν) := Q (ops.2 (M w))
  have pull (u : HP0) : Y (R u) = Γ (Y u) :=
    (congrArg e.symm (hR u)).trans (e.symm_apply_apply _)
  have z_eq (u : HP0) : b (Y (Inv u)) = Z u :=
    congrArg (fun f : Lp ℝ 2 J => Q (ops.2 f))
      ((he (Y (Inv u))).symm.trans (congrArg Subtype.val (e.apply_symm_apply _)))
  intro v hv
  let γ : ℝ := 2 * Real.sqrt ((α : ℝ) * η) / (1 + (α : ℝ) * η)
  let shifted : HP0 →L[ℝ] HP0 := R - γ • (1 : HP0 →L[ℝ] HP0)
  have order : ContinuousLinearMap.IsPositive (𝕜 := ℝ) (E := HP0) shifted := horder
  have jnorm (x : HP0) : ‖Y x‖ = ‖x‖ := e.symm.norm_map (x : HP)
  have comm : Commute (K - A) Γ := hKΓ.sub_left hΓA.symm
  have interpolate (w : Lp ℝ 2 ν) (hw : w ∈ (K - A).ker) :
      ‖b w + D (b w)‖ ^ (2 : ℕ) ≤ (64 : ℝ) * ‖Γ w‖ * ‖Γ (Γ (Γ w))‖ := bound w hw
  have hmem : Y v ∈ (K - A).ker := hv
  have completed := substitute_on_upper_range (X := HP0) (Y := Lp ℝ 2 ν) (F := Lp ℝ 2 J)
    Y R Inv Γ (K - A) b Z (fun f : Lp ℝ 2 J => D f) (γ := γ) hγ order
    hleft hright comm jnorm pull z_eq interpolate v hmem
  exact completed

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredUpperPolar
