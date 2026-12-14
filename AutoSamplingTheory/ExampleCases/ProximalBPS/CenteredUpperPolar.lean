import AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralInterpolation
import AutoSamplingTheory.ExampleCases.ProximalBPS.PolarIsometry

/-! # The centered polar substitution in the proof of PBPS Proposition B.2 -/
namespace AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredUpperPolar
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped NNReal RealInnerProductSpace ContDiff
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


end
end AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredUpperPolar
