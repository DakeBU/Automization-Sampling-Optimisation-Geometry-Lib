import AutoSamplingTheory.ExampleCases.ProximalBPS.RoughMeanGradient
import AutoSamplingTheory.ExampleCases.ProximalBPS.RealDefectRootUnique
import AutoSamplingTheory.TechnicalLemmas.Measure.L2RealSquareCommute

/-! # The two gradient estimates on the upper spectral subspace in PBPS (C.28) -/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralGradients

open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal RealInnerProductSpace ContDiff
noncomputable section

private theorem commute_of_shift {Ω : Type*} [MeasurableSpace Ω] (ν : Measure Ω)
    (K T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (hK : K.IsPositive) (hT : IsSelfAdjoint T)
    (hn : ∀ x, ‖T x‖ ≤ ‖x‖) (hc : Commute (K * K) T) : Commute K T := by
  have hpos : ((1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) + T).IsPositive := by
    refine ⟨((IsSelfAdjoint.one _).add hT).isSymmetric, ?_⟩
    intro x
    change 0 ≤ inner ℝ (x + T x) x
    rw [inner_add_left, real_inner_self_eq_norm_sq]
    have bound := (abs_le.mp (abs_real_inner_le_norm (T x) x)).1
    nlinarith only [bound, hn x, norm_nonneg x]
  have h := (TechnicalLemmas.Measure.L2RealSquareCommute.positive_square_commutation
    ν K (1 + T) hK hpos ((Commute.one_right _).add_right hc)).eq
  simp only [mul_add, add_mul, mul_one, one_mul] at h
  exact add_left_cancel h

/-- The two signs of the shifted reflection on the kernel of its negative part
and its orthogonal complement. The kernel includes every threshold eigenvector. -/
private theorem upper_split {Ω : Type*} [MeasurableSpace Ω] (ν : Measure Ω)
    (T Γ : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (hT : IsSelfAdjoint T)
    (hn : ∀ x, ‖T x‖ ≤ ‖x‖) (hΓ : Γ.IsPositive) (hc : Commute Γ T) :
    let A := T - (1 / 2 : ℝ) • (1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
    ∃ K : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν, K.IsPositive ∧ K * K = A * A ∧
      let H := (K - A).ker
      (∀ w ∈ Hᗮ, A w = -K w) ∧ (∀ w : Lp ℝ 2 ν, A w = 0 → w ∈ H) ∧
      (∀ w ∈ H, T w ∈ H) ∧ (∀ w ∈ H, Γ w ∈ H) ∧
      ∀ w ∈ H, ‖w‖ ^ 2 * (1 / 2 : ℝ) ≤ inner ℝ (T w) w := by
  intro A
  have hA : IsSelfAdjoint A := hT.sub ((IsSelfAdjoint.all (1/2 : ℝ)).smul (IsSelfAdjoint.one _))
  have hAsq : (A * A).IsPositive := by
    simpa only [ContinuousLinearMap.mul_def, hA.adjoint_eq] using ContinuousLinearMap.isPositive_adjoint_comp_self A
  obtain ⟨K, hK, hKs, hnorm⟩ := TechnicalLemmas.Measure.L2RealSquareRoot.exists_positive_real_square_root ν (A * A) hAsq
  have hTA : Commute T A := (Commute.refl T).sub_right ((Commute.one_right T).smul_right _)
  have hΓA : Commute Γ A := hc.sub_right ((Commute.one_right Γ).smul_right _)
  have hKT : Commute K T := commute_of_shift ν K T hK hT hn (hKs ▸ hTA.symm.mul_left hTA.symm)
  have hKA : Commute K A := hKT.sub_right ((Commute.one_right K).smul_right _)
  have hKΓ : Commute K Γ := TechnicalLemmas.Measure.L2RealSquareCommute.positive_square_commutation
    ν K Γ hK hΓ (hKs ▸ hΓA.symm.mul_left hΓA.symm)
  let H := (K - A).ker
  have invariant (B : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν) (hB : Commute (K - A) B)
      (w : Lp ℝ 2 ν) (hw : w ∈ H) : B w ∈ H := by
    change (K - A) (B w) = 0
    have eqw := DFunLike.congr_fun hB.eq w
    change (K - A) (B w) = B ((K - A) w) at eqw
    rw [eqw, show (K - A) w = 0 from hw, map_zero]
  refine ⟨K, hK, hKs, ?_⟩
  intro H'
  refine ⟨?_, ?_, invariant T (hKT.sub_left hTA.symm), invariant Γ (hKΓ.sub_left hΓA.symm), ?_⟩
  · have annihilates : (A + K) * (K - A) = 0 := by
      rw [add_mul, mul_sub A K A, mul_sub K K A, hKs, hKA.eq]; abel
    have hRange : (K - A).range ≤ (A + K).ker := by
      rintro _ ⟨x, rfl⟩
      exact DFunLike.congr_fun annihilates x
    have incl : H'ᗮ ≤ (A + K).ker := by
      rw [show H'ᗮ = (K - A).range.topologicalClosure by
        rw [ContinuousLinearMap.orthogonal_ker, (hK.isSelfAdjoint.sub hA).adjoint_eq]]
      exact Submodule.topologicalClosure_minimal _ hRange (A + K).isClosed_ker
    intro w hw
    exact eq_neg_of_add_eq_zero_left (show A w + K w = 0 from incl hw)
  · intro w hw
    have zero : K w = 0 := by
      have h := hnorm w
      change ‖K w‖ ^ 2 = inner ℝ (A (A w)) w at h
      rw [hw, map_zero, inner_zero_left] at h
      exact norm_eq_zero.mp (by nlinarith [sq_nonneg ‖K w‖])
    change K w - A w = 0
    rw [zero, hw, sub_zero]
  · intro w hw
    have eqw := sub_eq_zero.mp (show K w - A w = 0 from hw)
    have hpos := hK.re_inner_nonneg_left w
    change 0 ≤ inner ℝ (K w) w at hpos
    rw [eqw] at hpos
    change 0 ≤ inner ℝ (T w - (1/2 : ℝ) • w) w at hpos
    simpa [inner_sub_left, real_inner_smul_left, real_inner_self_eq_norm_sq, mul_comm,
      sub_nonneg] using hpos

/-- Coercivity makes the endomorphism of the closed upper subspace surjective. -/
private theorem upper_preimage {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (H : Submodule ℝ F) [CompleteSpace H] (T : F →L[ℝ] F)
    (hT : ∀ w ∈ H, T w ∈ H)
    (hlower : ∀ w ∈ H, ‖w‖ ^ 2 * (1 / 2 : ℝ) ≤ inner ℝ (T w) w)
    {w : F} (hw : w ∈ H) : ∃ z ∈ H, T z = w := by
  let R : H →L[ℝ] H := T.restrict hT
  have coercive (z : H) : ‖z‖ ^ 2 * ((1 / 2 : ℝ≥0) : ℝ) ≤ ‖inner ℝ (R z) z‖ := by
    rw [Real.norm_eq_abs]
    apply le_trans _ (le_abs_self _)
    change ‖(z : F)‖ ^ 2 * ((1 / 2 : ℝ≥0) : ℝ) ≤ inner ℝ (T z) (z : F)
    simpa using hlower z z.property
  have unit := ContinuousLinearMap.isUnit_of_forall_le_norm_inner_map R
    (c := (1 / 2 : ℝ≥0)) (by norm_num) coercive
  obtain ⟨z, hz⟩ := (ContinuousLinearMap.isUnit_iff_bijective.mp unit).surjective ⟨w, hw⟩
  exact ⟨z, z.property, congrArg Subtype.val hz⟩

private theorem bound_from_form {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    {c : ℝ} {x y : F} (h : ‖x‖^2 * c ≤ inner ℝ y x) : c * ‖x‖ ≤ ‖y‖ := by
  by_cases hx : x = 0
  · simp [hx]
  apply le_of_mul_le_mul_right _ (norm_pos_iff.mpr hx)
  calc
    c * ‖x‖ * ‖x‖ = ‖x‖^2 * c := by ring
    _ ≤ inner ℝ y x := h
    _ ≤ ‖y‖ * ‖x‖ := real_inner_le_norm _ _

/-- Use the physical (B.13) energy inequality at the two inverse images in H.
For the second, (I+T)Tz = Γ²w identifies the numerator after one more Γ. -/
private theorem two_estimates
    {F B : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    [NormedAddCommGroup B] [NormedSpace ℝ B] {η : ℝ} (hη : 0 < η)
    (T Γ : F →L[ℝ] F) (G : F →ₗ.[ℝ] B) (D : F →L[ℝ] B)
    (hgraph : ∀ u, (T u, D u) ∈ G.closure.graph)
    (henergy : ∀ u, 4 * η * ‖D u‖^2 ≤ ‖Γ u‖^2)
    (hcomm : Commute Γ T) (hsq : Γ * Γ = 1 - T * T)
    (H : Submodule ℝ F) [CompleteSpace H]
    (hT : ∀ w ∈ H, T w ∈ H) (hΓ : ∀ w ∈ H, Γ w ∈ H)
    (hlower : ∀ w ∈ H, ‖w‖^2 * (1 / 2 : ℝ) ≤ inner ℝ (T w) w)
    {w : F} (hw : w ∈ H) :
    ∃ v d : B, (w, v) ∈ G.closure.graph ∧ (w - T w, d) ∈ G.closure.graph ∧
      Real.sqrt η * ‖v‖ ≤ ‖Γ w‖ ∧
      Real.sqrt η * ‖d‖ ≤ (2 / 3 : ℝ) * ‖Γ (Γ (Γ w))‖ := by
  obtain ⟨x, hx, hTx⟩ := upper_preimage H T hT hlower hw
  obtain ⟨y, hy, hTy⟩ := upper_preimage H T hT hlower (H.sub_mem hw (hT _ hw))
  refine ⟨D x, D y, hTx ▸ hgraph x, hTy ▸ hgraph y, ?_⟩
  have rough (z : F) : 2 * Real.sqrt η * ‖D z‖ ≤ ‖Γ z‖ := by
    apply le_of_sq_le_sq _ (norm_nonneg _)
    calc
      (2 * Real.sqrt η * ‖D z‖)^2 = 4 * η * ‖D z‖^2 := by
        rw [mul_pow, mul_pow, Real.sq_sqrt hη.le]; ring
      _ ≤ _ := henergy z
  have commute (z : F) : Γ (T z) = T (Γ z) := DFunLike.congr_fun hcomm.eq z
  have lower (z : F) (hz : z ∈ H) : (1/2 : ℝ) * ‖z‖ ≤ ‖T z‖ :=
    bound_from_form (hlower z hz)
  constructor
  · have h := lower (Γ x) (hΓ _ hx)
    rw [← commute, hTx] at h
    linarith only [rough x, h]
  · have second (z : F) (hz : z ∈ H) : (3/2 : ℝ) * ‖z‖ ≤ ‖z + T z‖ := by
      apply bound_from_form
      rw [inner_add_left, real_inner_self_eq_norm_sq]
      linarith only [hlower z hz]
    have numerator : Γ (Γ w) = T y + T (T y) := by
      have eqw : Γ (Γ w) = w - T (T w) := DFunLike.congr_fun hsq w
      rw [eqw, hTy, map_sub]; abel
    have hn : Γ (Γ (Γ w)) = T (Γ y) + T (T (Γ y)) := by
      calc
        Γ (Γ (Γ w)) = Γ (T y + T (T y)) := congrArg Γ numerator
        _ = _ := by rw [map_add, commute, commute, commute]
    have lo := lower (Γ y) (hΓ _ hy)
    have hi := second (T (Γ y)) (hT _ (hΓ _ hy))
    rw [← hn] at hi
    linarith only [rough y, lo, hi]

/-- Both inequalities in (C.28) on the closed upper spectral range of the actual conditional mean. -/
theorem actual_upper_spectral_gradient_bounds
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∀ (T : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν),
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) →
      ∀ (G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν),
        (∀ (f : Lp ℝ 2 ν) (g : Lp E 2 ν), (f, g) ∈ G.graph ↔
          ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧ f =ᵐ[ν] φ ∧ g =ᵐ[ν] gradient φ) →
        ∀ (Γ : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν), Γ.IsPositive → Γ * Γ = 1 - T * T →
          let A := T - (1 / 2 : ℝ) • (1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
          ∃ K : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν, K.IsPositive ∧ K * K = A * A ∧
            let H := (K - A).ker
            (∀ w ∈ Hᗮ, A w = -K w) ∧
            (∀ w : Lp ℝ 2 ν, A w = 0 → w ∈ H) ∧
            ∀ w ∈ H, ∃ v d : Lp E 2 ν, (w, v) ∈ G.closure.graph ∧
              (w - T w, d) ∈ G.closure.graph ∧
              Real.sqrt η * ‖v‖ ≤ ‖Γ w‖ ∧
              Real.sqrt η * ‖d‖ ≤ (2 / 3 : ℝ) * ‖Γ (Γ (Γ w))‖ := by
  classical
  intro μ J ν S T hT G hG Γ hΓ hsq A
  have hscale : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  obtain ⟨-, -, -, kernel, -, hkernel, -, -, -, T₀, hsa, haction, -, root, -, -,
      hnorm, unique⟩ := RealDefectRootUnique.actual_unique_positive_real_defect_root
        hα hαβ hV hH hη hscale
  have eqT : T₀ = T := by
    ext u : 1
    apply Lp.ext
    apply (haction u).2.1.trans
    filter_upwards [hT u] with y hy
    rw [hy, hkernel y]
  subst T₀
  have eqRoot : Γ = root := unique Γ hΓ hsq
  subst root
  obtain ⟨-, G₀, -, -, -, hcore, T', D, hD⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient hα hαβ hV hH hη hscale
  have eqT' : T' = T := ContinuousLinearMap.ext fun u =>
    Lp.ext ((hD u).2.2.1.trans (hT u).symm)
  subst T'
  have eqG : G = G₀ := LinearPMap.eq_of_eq_graph (by ext ⟨a, b⟩; rw [hG, hcore])
  subst G₀
  have hc : Commute Γ T := by
    apply commute_of_shift ν Γ T hΓ hsa (fun x => (haction x).1)
    rw [hsq]
    show (1 - T*T)*T = T*(1 - T*T)
    noncomm_ring
  obtain ⟨K, hK, hKs, hminus, hthreshold, hTH, hΓH, hlower⟩ :=
    upper_split ν T Γ hsa (fun x => (haction x).1) hΓ hc
  refine ⟨K, hK, hKs, ?_⟩
  intro H
  have : CompleteSpace H := (K - A).isClosed_ker.completeSpace_coe
  refine ⟨hminus, hthreshold, ?_⟩
  intro w hw
  exact two_estimates hη T Γ G D (fun u => (hD u).1)
    (fun u => (hnorm u).symm ▸ (hD u).2.2.2.2.2) hc hsq H hTH hΓH hlower hw


end
end AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralGradients
