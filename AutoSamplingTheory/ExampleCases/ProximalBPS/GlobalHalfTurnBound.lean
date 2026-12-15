import AutoSamplingTheory.ExampleCases.ProximalBPS.ComplementaryPolar
import AutoSamplingTheory.ExampleCases.ProximalBPS.PositiveOperatorComparison
import Mathlib.Analysis.Complex.ExponentialBounds
import Mathlib.Analysis.Real.Pi.Bounds

/-!
# PBPS Proposition B.2: the global half-turn bound

Chen, Chewi, Lu and Zhang, arXiv:2609.06905v1, Appendices B.2, C.3 and D.3.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalHalfTurnBound
open MeasureTheory ProbabilityTheory InnerProductSpace ContinuousLinearMap
open scoped NNReal RealInnerProductSpace ContDiff
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
open private commute_of_shift from AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralGradients
noncomputable section


/-- Lemma D.4 for a bounded map into another Hilbert space. The source uses the positive operator
`(S* S)^{1/2}`. Testing `S v` against its own direction gives a positive rank-one operator `A`
with `‖A u‖ ≤ ‖S u‖` for every `u` and equality at `v`, and Lemma D.4 applies to it. -/
private theorem comparison_of_map {X F : Type*} [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [CompleteSpace X] [NormedAddCommGroup F] [InnerProductSpace ℝ F] [CompleteSpace F]
    (S : X →L[ℝ] F) (B : X →L[ℝ] X) {m M : ℝ} (hm : 0 < m) (hmM : m ≤ M)
    (hBm : m • (1 : X →L[ℝ] X) ≤ B) (hBM : B ≤ M • (1 : X →L[ℝ] X))
    (hdom : ∀ u : X, ‖S u‖ ^ 2 ≤ ‖u‖ * ‖B u‖) (v : X) :
    ‖S v‖ ^ 2 ≤ (1 + Real.log (M / m) / Real.pi) * ⟪B v, v⟫ := by
  have hL : 0 ≤ 1 + Real.log (M / m) / Real.pi :=
    add_nonneg zero_le_one
      (div_nonneg (Real.log_nonneg ((one_le_div hm).mpr hmM)) Real.pi_pos.le)
  have hB : 0 ≤ ⟪B v, v⟫ := by
    have h := (IsPositive.inner_nonneg_left hBm v)
    change 0 ≤ ⟪B v - m • v, v⟫ at h
    rw [inner_sub_left, real_inner_smul_left, real_inner_self_eq_norm_sq] at h
    nlinarith only [h, mul_nonneg hm.le (sq_nonneg ‖v‖)]
  by_cases hx : S v = 0
  · rw [hx, norm_zero]
    exact (zero_pow two_ne_zero).trans_le (mul_nonneg hL hB)
  have hx' : 0 < ‖S v‖ := norm_pos_iff.mpr hx
  let a := S.adjoint (S v)
  have ha (u : X) : ⟪a, u⟫ = ⟪S v, S u⟫ := adjoint_inner_left S u (S v)
  have hav : ⟪a, v⟫ = ‖S v‖ ^ 2 := (ha v).trans (real_inner_self_eq_norm_sq _)
  have ha' : 0 < ‖a‖ := by
    rw [norm_pos_iff]
    intro h
    rw [h, inner_zero_left] at hav
    exact (pow_pos hx' 2).ne hav
  let c : ℝ := (‖a‖ * ‖S v‖)⁻¹
  have hc : 0 ≤ c := by positivity
  let A : X →L[ℝ] X := c • InnerProductSpace.rankOne ℝ a a
  have hA : A.IsPositive := (InnerProductSpace.isPositive_rankOne_self a).smul_of_nonneg hc
  have hAu (u : X) : ‖A u‖ = |⟪a, u⟫| / ‖S v‖ := by
    change ‖c • (⟪a, u⟫ • a)‖ = _
    rw [norm_smul, norm_smul, Real.norm_of_nonneg hc, Real.norm_eq_abs]
    simp only [c]
    field_simp
  have hAS (u : X) : ‖A u‖ ≤ ‖S u‖ := by
    rw [hAu, ha, div_le_iff₀ hx', mul_comm]
    exact abs_real_inner_le_norm _ _
  have order := PositiveOperatorComparison.positive_operator_comparison A B hm hmM hA hBm hBM
    (fun u => (pow_le_pow_left₀ (norm_nonneg _) (hAS u) 2).trans (hdom u))
  have form := IsPositive.inner_nonneg_left order v
  change 0 ≤ ⟪(1 + Real.log (M / m) / Real.pi) • B v - (A ^ 2) v, v⟫ at form
  have square : ⟪(A ^ 2) v, v⟫ = ‖S v‖ ^ 2 := by
    rw [pow_two]
    change ⟪A (A v), v⟫ = _
    rw [hA.inner_left_eq_inner_right, real_inner_self_eq_norm_sq, hAu, hav, abs_pow, abs_norm]
    field_simp
  rw [inner_sub_left, real_inner_smul_left, square] at form
  exact sub_nonneg.mp form

/-- Combine the logarithmic comparison on a closed reducing subspace with a direct bound on its
orthogonal complement. -/
private theorem log_bound_of_split {X F : Type*} [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [CompleteSpace X] [NormedAddCommGroup F] [InnerProductSpace ℝ F] [CompleteSpace F]
    (S : X →L[ℝ] F) (R : X →L[ℝ] X) (H : Submodule ℝ X) [CompleteSpace H]
    {γ : ℝ} (hγ : 0 < γ) (hγ' : γ ≤ 1 / 4) (hR : R.IsPositive)
    (gap : ∀ u, γ * ‖u‖ ≤ ‖R u‖) (contraction : ∀ u, ‖R u‖ ≤ ‖u‖)
    (invariant : ∀ u ∈ H, R u ∈ H)
    (upper : ∀ u ∈ H, ‖S u‖ ^ 2 ≤ 64 * ‖u‖ * ‖R (R u)‖)
    (lower : ∀ u ∈ Hᗮ, ‖S u‖ ≤ 4 * ‖R u‖) (v : X) :
    ‖S v‖ ^ 2 ≤ 192 * Real.log (1 / γ) * ‖R v‖ ^ 2 := by
  -- Compare on the reducing subspace, with `B = R²` between `γ²` and one.
  let r : H →L[ℝ] H := R.restrict invariant
  have hr : r.IsPositive := ⟨fun x y => hR.isSymmetric (x : X) (y : X),
    fun x => hR.inner_nonneg_left (x : X)⟩
  let B : H →L[ℝ] H := r * r
  have formB (u : H) : ⟪B u, u⟫ = ‖R (u : X)‖ ^ 2 := by
    change ⟪r (r u), u⟫ = ‖r u‖ ^ 2
    rw [hr.inner_left_eq_inner_right, real_inner_self_eq_norm_sq]
  have selfB : IsSelfAdjoint B := by
    change IsSelfAdjoint (r * r)
    rw [← pow_two]
    exact hr.isSelfAdjoint.pow 2
  have low : (γ ^ 2) • (1 : H →L[ℝ] H) ≤ B := by
    refine isPositive_def'.mpr ⟨selfB.sub ((IsSelfAdjoint.all _).smul (IsSelfAdjoint.one _)), ?_⟩
    intro u
    change 0 ≤ ⟪B u - γ ^ 2 • u, u⟫
    rw [inner_sub_left, formB, real_inner_smul_left, real_inner_self_eq_norm_sq, ← mul_pow]
    exact sub_nonneg.mpr (pow_le_pow_left₀ (by positivity) (gap (u : X)) 2)
  have high : B ≤ (1 : ℝ) • (1 : H →L[ℝ] H) := by
    refine isPositive_def'.mpr ⟨((IsSelfAdjoint.all _).smul (IsSelfAdjoint.one _)).sub selfB, ?_⟩
    intro u
    change 0 ≤ ⟪(1 : ℝ) • u - B u, u⟫
    rw [one_smul, inner_sub_left, formB, real_inner_self_eq_norm_sq]
    exact sub_nonneg.mpr (pow_le_pow_left₀ (norm_nonneg _) (contraction (u : X)) 2)
  let s : H →L[ℝ] F := (1 / 8 : ℝ) • (S ∘L H.subtypeL)
  have scaled (u : H) : ‖s u‖ ^ 2 = 1 / 64 * ‖S (u : X)‖ ^ 2 := by
    change ‖(1 / 8 : ℝ) • S (u : X)‖ ^ 2 = _
    rw [norm_smul, mul_pow]
    norm_num
  have onH (u : X) (hu : u ∈ H) :
      ‖S u‖ ^ 2 ≤ 64 * (1 + 2 * Real.log (1 / γ) / Real.pi) * ‖R u‖ ^ 2 := by
    have h := comparison_of_map s B (pow_pos hγ 2) (pow_le_one₀ hγ.le (by linarith)) low high
      (fun w => by
        rw [scaled]
        have hw := upper (w : X) w.property
        change 1 / 64 * ‖S (w : X)‖ ^ 2 ≤ ‖(w : X)‖ * ‖R (R (w : X))‖
        linarith) ⟨u, hu⟩
    rw [scaled, formB, show (1 : ℝ) / γ ^ 2 = (1 / γ) ^ 2 by rw [one_div_pow], Real.log_pow] at h
    push_cast at h
    linarith
  -- The logarithm absorbs the constants once the gap is at most one quarter.
  have hlog : (6 / 5 : ℝ) ≤ Real.log (1 / γ) := by
    have h4 : (4 : ℝ) ≤ 1 / γ := by rw [le_div_iff₀ hγ]; linarith
    have h := Real.log_le_log (by norm_num) h4
    have h2 : Real.log 4 = 2 * Real.log 2 := by
      rw [show (4 : ℝ) = 2 ^ 2 by norm_num, Real.log_pow]; norm_num
    linarith [Real.log_two_gt_d9]
  have hpi : 2 * Real.log (1 / γ) / Real.pi ≤ 2 / 3 * Real.log (1 / γ) := by
    rw [div_le_iff₀ Real.pi_pos]
    nlinarith [Real.pi_gt_three]
  let p := H.starProjection v
  let q := v - p
  have hp : p ∈ H := H.starProjection_apply_mem v
  have hq : q ∈ Hᗮ := H.sub_starProjection_mem_orthogonal v
  have hv : v = p + q := (add_sub_cancel p v).symm
  have orth : ⟪R p, R q⟫ = 0 := by
    rw [← hR.inner_left_eq_inner_right]
    exact hq (R (R p)) (invariant _ (invariant _ hp))
  have energy : ‖R v‖ ^ 2 = ‖R p‖ ^ 2 + ‖R q‖ ^ 2 := by
    rw [hv, map_add, norm_add_sq_real, orth]
    ring
  have triangle : ‖S v‖ ^ 2 ≤ 2 * ‖S p‖ ^ 2 + 2 * ‖S q‖ ^ 2 := by
    rw [hv, map_add]
    have h := norm_add_le (S p) (S q)
    nlinarith [sq_nonneg (‖S p‖ - ‖S q‖), norm_nonneg (S p + S q), norm_nonneg (S p),
      norm_nonneg (S q)]
  have lowq : ‖S q‖ ^ 2 ≤ 16 * ‖R q‖ ^ 2 := by
    have h := pow_le_pow_left₀ (norm_nonneg _) (lower q hq) 2
    linarith [mul_pow 4 ‖R q‖ 2]
  have first : ‖S p‖ ^ 2 ≤ 96 * Real.log (1 / γ) * ‖R p‖ ^ 2 :=
    (onH p hp).trans (mul_le_mul_of_nonneg_right (by linarith) (sq_nonneg _))
  have second : ‖S q‖ ^ 2 ≤ 96 * Real.log (1 / γ) * ‖R q‖ ^ 2 :=
    lowq.trans (mul_le_mul_of_nonneg_right (by linarith) (sq_nonneg _))
  rw [energy]
  linarith


/-- Transport the two spectral estimates to the centered space. Constants lie in the kernel of the
cutoff, so a centered vector orthogonal to the centered upper range is orthogonal to the whole
upper range. -/
private theorem bound_on_centered_space {X Y F : Type*}
    [NormedAddCommGroup X] [InnerProductSpace ℝ X] [CompleteSpace X]
    [NormedAddCommGroup Y] [InnerProductSpace ℝ Y]
    [NormedAddCommGroup F] [InnerProductSpace ℝ F] [CompleteSpace F]
    (j : X →ₗᵢ[ℝ] Y) (R : X →L[ℝ] X) (Γ C : Y →L[ℝ] Y) (S : X →L[ℝ] F) (one : Y)
    {γ : ℝ} (hγ : 0 < γ) (hγ' : γ ≤ 1 / 4) (hR : R.IsPositive)
    (gap : ∀ u, γ * ‖u‖ ≤ ‖R u‖) (contraction : ∀ u, ‖R u‖ ≤ ‖u‖)
    (centered : ∀ y : Y, ⟪one, y⟫ = 0 → ∃ x, j x = y) (orth : ∀ x, ⟪one, j x⟫ = 0)
    (cut : C one = 0) (comm : Commute C Γ) (pull : ∀ x, j (R x) = Γ (j x))
    (upper : ∀ x, j x ∈ C.ker → ‖S x‖ ^ 2 ≤ 64 * ‖x‖ * ‖R (R x)‖)
    (lower : ∀ x, j x ∈ C.kerᗮ → ‖S x‖ ≤ 4 * ‖R x‖) (v : X) :
    ‖S v‖ ^ 2 ≤ 192 * Real.log (1 / γ) * ‖R v‖ ^ 2 := by
  let L : X →L[ℝ] Y := C ∘L j.toContinuousLinearMap
  let : CompleteSpace L.ker := L.isClosed_ker.completeSpace_coe
  refine log_bound_of_split S R L.ker hγ hγ' hR gap contraction ?_ (fun u hu => upper u hu) ?_ v
  · intro u hu
    change C (j (R u)) = 0
    rw [pull]
    exact (DFunLike.congr_fun comm.eq (j u)).trans
      ((congrArg Γ (show C (j u) = 0 from hu)).trans (map_zero Γ))
  · intro u hu
    refine lower u fun w hw => ?_
    let t : ℝ := ⟪one, w⟫ / ‖one‖ ^ 2
    have split : ⟪one, w - t • one⟫ = 0 := by
      rw [inner_sub_right, real_inner_smul_right, real_inner_self_eq_norm_sq]
      by_cases h : one = 0
      · simp [h]
      · rw [div_mul_cancel₀ _ (pow_ne_zero 2 (norm_ne_zero_iff.mpr h)), sub_self]
    obtain ⟨x, hx⟩ := centered _ split
    have hxker : x ∈ L.ker := by
      change C (j x) = 0
      rw [hx, map_sub, map_smul, cut, smul_zero, sub_zero]
      exact hw
    have h0 : ⟪j x, j u⟫ = 0 := (j.inner_map_map x u).trans (hu x hxker)
    rw [hx, inner_sub_left, real_inner_smul_left, orth, mul_zero, sub_zero] at h0
    exact h0

private theorem norm_lower_of_order {X : Type*} [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    (R : X →L[ℝ] X) {γ : ℝ} (order : (R - γ • (1 : X →L[ℝ] X)).IsPositive) (v : X) :
    γ * ‖v‖ ≤ ‖R v‖ := by
  by_cases hv : v = 0
  · simp [hv]
  have h := order.inner_nonneg_left v
  change 0 ≤ ⟪R v - γ • v, v⟫ at h
  rw [inner_sub_left, real_inner_smul_left, real_inner_self_eq_norm_sq] at h
  refine le_of_mul_le_mul_right ?_ (norm_pos_iff.mpr hv)
  nlinarith only [h, real_inner_le_norm (R v) v]

/-- A positive root of `A²` agrees with `A` on an eigenvector of `A` with positive eigenvalue. -/
private theorem root_on_eigenvector {X : Type*} [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    (K A : X →L[ℝ] X) (hK : K.IsPositive) (sq : K * K = A * A) {c : ℝ} (hc : 0 < c) {x : X}
    (hx : A x = c • x) : K x = c • x := by
  let z := K x - c • x
  have twice : K (K x) = (c * c) • x :=
    (DFunLike.congr_fun sq x).trans <| by
      change A (A x) = _
      rw [hx, map_smul, hx, smul_smul]
  have zero : K z + c • z = 0 := by
    simp only [z, map_sub, map_smul, twice, smul_sub, smul_smul]
    abel
  have h := congrArg (fun y => ⟪y, z⟫) zero
  simp only [inner_add_left, real_inner_smul_left, real_inner_self_eq_norm_sq, inner_zero_left] at h
  have hz : ‖z‖ ^ 2 = 0 := by
    nlinarith only [h, hK.inner_nonneg_left z, sq_nonneg ‖z‖, hc,
      mul_nonneg hc.le (sq_nonneg ‖z‖)]
  exact sub_eq_zero.mp (norm_eq_zero.mp (pow_eq_zero_iff two_ne_zero |>.mp hz))

private theorem root_contraction {X : Type*} [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [CompleteSpace X] (Γ T : X →L[ℝ] X) (hΓ : Γ.IsPositive) (hT : IsSelfAdjoint T)
    (sq : Γ * Γ = 1 - T * T) (w : X) : ‖Γ w‖ ≤ ‖w‖ := by
  have energy : ‖Γ w‖ ^ 2 = ‖w‖ ^ 2 - ‖T w‖ ^ 2 := by
    rw [← real_inner_self_eq_norm_sq (Γ w), ← hΓ.inner_left_eq_inner_right,
      show Γ (Γ w) = w - T (T w) from DFunLike.congr_fun sq w, inner_sub_left,
      real_inner_self_eq_norm_sq, hT.isSymmetric.apply_clm, real_inner_self_eq_norm_sq]
  exact le_of_sq_le_sq (by linarith [sq_nonneg ‖T w‖]) (norm_nonneg _)

/-- The gap constant of (B.12) is at most one quarter when `αη ≤ 1/64`. -/
private theorem gap_le_quarter {a η : ℝ} (ha : 0 ≤ a) (hη : 0 ≤ η) (h : a * η ≤ 1 / 64) :
    2 * Real.sqrt (a * η) / (1 + a * η) ≤ 1 / 4 := by
  have h0 : 0 ≤ a * η := mul_nonneg ha hη
  have hs : Real.sqrt (a * η) ≤ 1 / 8 := by
    rw [show (1 / 8 : ℝ) = Real.sqrt (1 / 64) by
      rw [show (1 / 64 : ℝ) = (1 / 8) ^ 2 by norm_num, Real.sqrt_sq (by norm_num)]]
    exact Real.sqrt_le_sqrt h
  rw [div_le_iff₀ (by linarith)]
  linarith

set_option maxHeartbeats 8000000 in
set_option maxRecDepth 12000 in
/-- The global half-turn bound, PBPS Proposition B.2 and inequality (B.17). On the whole centered
macroscopic space the actual half-turn acts on the polar directions of the reflection as minus the
identity, up to an error controlled by the defect root and the logarithm of its spectral gap. -/
theorem actual_global_half_turn_bound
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
    let γ : ℝ := 2 * Real.sqrt ((α : ℝ) * η) / (1 + (α : ℝ) * η)
    ∃ (e : Lp ℝ 2 ν ≃ₗᵢ[ℝ] HP) (T Γ : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν),
      (∀ u : Lp ℝ 2 ν, (e u : Lp ℝ 2 J) = M u) ∧
      (∀ u : Lp ℝ 2 ν, (T u : E → ℝ) =ᵐ[ν] fun y => ∫ x, u x ∂S y) ∧
      Γ.IsPositive ∧ Γ * Γ = 1 - T * T ∧
      ∃ qP : HP, (∀ f : HP, inner ℝ qP f = ∫ y, (e.symm f) y ∂ν) ∧
        let HP0 := (innerSL ℝ qP).ker
        let ΓP := e.conjStarAlgEquiv Γ
        ∃ (R Inv : HP0 →L[ℝ] HP0),
          (∀ v : HP0, (R v : HP) = ΓP (v : HP)) ∧ Inv * R = 1 ∧ R * Inv = 1 ∧
          (∀ v : HP0, γ * ‖v‖ ≤ ‖R v‖) ∧
          let Z := fun v : HP0 => Q (ops.2 ((Inv v : HP) : Lp ℝ 2 J))
          (∀ v : HP0, ‖Z v‖ = ‖v‖) ∧
          ∀ v : HP0, ‖Z v + D (Z v)‖ ^ (2 : ℕ) ≤
            (192 : ℝ) * Real.log (1 / γ) * ‖R v‖ ^ (2 : ℕ) := by
  classical
  intro μ J ν S ops P Q D M mY HP γ
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  let : NormedAddCommGroup HP := HP.normedAddCommGroup
  let : InnerProductSpace ℝ HP := HP.innerProductSpace
  have cap : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  -- The centered spectral gap (B.15) and the constant eigenfunction of the conditional reflection.
  obtain ⟨-, -, -, -, -, kernel, -, hkern, -, -, -, e, he, -, -, -, -, T, hsa, hT,
    -, -, -, -, Γ, hg, hs, -, -, -, q, -, hTq, hq, -, -, hγ, R, hr, hRpos, horder, -⟩ :=
    PolarIsometry.actual_centered_polar_isometry hα hαβ hV hH hη cap
  have ht (w : Lp ℝ 2 ν) : (T w : E → ℝ) =ᵐ[ν] fun y => ∫ x, w x ∂S y := by
    apply (hT w).2.1.trans
    filter_upwards with y
    change (∫ x, w x ∂kernel y) = ∫ x, w x ∂S y
    rw [hkern y]
  have riesz (f : HP) : inner ℝ (e q) f = ∫ y, (e.symm f) y ∂ν := by
    simpa only [e.inner_map_map, e.apply_symm_apply] using
      (e.inner_map_map q (e.symm f)).trans (hq (e.symm f))
  -- The two spectral estimates concern the same operators as the gap.
  obtain ⟨e₁, T₁, Γ₁, K, he₁, ht₁, hg₁, hs₁, hk, hks, q₁, hq₁, R₁, Inv, hr₁, hl, hi, hiso,
    upper⟩ := CenteredUpperPolar.actual_centered_upper_polar_estimate
      hα hαβ hV hH hη hsmall ρ hρ hρ'
  obtain rfl : e₁ = e := LinearIsometryEquiv.ext fun u => Subtype.ext ((he₁ u).trans (he u).symm)
  obtain rfl : T₁ = T := ContinuousLinearMap.ext fun w => Lp.ext ((ht₁ w).trans (ht w).symm)
  obtain rfl : Γ₁ = Γ := TechnicalLemmas.Measure.L2RealSquareRootUnique.positive_square_roots_unique
    ν Γ₁ Γ hg₁ hg (hs₁.trans hs.symm)
  obtain rfl : q₁ = e₁ q := ext_inner_right ℝ fun f => (hq₁ f).trans (riesz f).symm
  obtain ⟨e₂, T₂, Γ₂, K₂, he₂, ht₂, hg₂, hs₂, hk₂, hks₂, q₂, hq₂, R₂, Inv₂, hr₂, hl₂, hi₂, -,
    lower⟩ := ComplementaryPolar.actual_complementary_polar_estimate
      hα hαβ hV hH hη hsmall ρ hρ hρ'
  obtain rfl : e₂ = e₁ := LinearIsometryEquiv.ext fun u => Subtype.ext ((he₂ u).trans (he₁ u).symm)
  obtain rfl : T₂ = T₁ := ContinuousLinearMap.ext fun w => Lp.ext ((ht₂ w).trans (ht₁ w).symm)
  obtain rfl : Γ₂ = Γ₁ := TechnicalLemmas.Measure.L2RealSquareRootUnique.positive_square_roots_unique
    ν Γ₂ Γ₁ hg₂ hg (hs₂.trans hs.symm)
  obtain rfl : K₂ = K := TechnicalLemmas.Measure.L2RealSquareRootUnique.positive_square_roots_unique
    ν K₂ K hk₂ hk (hks₂.trans hks.symm)
  obtain rfl : q₂ = e₂ q := ext_inner_right ℝ fun f => (hq₂ f).trans (riesz f).symm
  refine ⟨e₂, T₂, Γ₂, he₂, ht₂, hg₂, hs₂, e₂ q, riesz, ?_⟩
  intro HP0 ΓP
  let : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  let : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  let : CompleteSpace HP0 := (innerSL ℝ (e₂ q)).isClosed_ker.completeSpace_coe
  change HP0 →L[ℝ] HP0 at R R₁ R₂ Inv Inv₂
  obtain rfl : R₁ = R := ContinuousLinearMap.ext fun v => Subtype.ext ((hr₁ v).trans (hr v).symm)
  obtain rfl : R₂ = R₁ := ContinuousLinearMap.ext fun v => Subtype.ext ((hr₂ v).trans (hr₁ v).symm)
  obtain rfl : Inv₂ = Inv := left_inv_eq_right_inv hl₂ hi
  have pos : ContinuousLinearMap.IsPositive (𝕜 := ℝ) (E := HP0) R₂ := hRpos
  have order : ContinuousLinearMap.IsPositive (𝕜 := ℝ) (E := HP0)
      (R₂ - γ • (1 : HP0 →L[ℝ] HP0)) := horder
  have gap (v : HP0) : γ * ‖v‖ ≤ ‖R₂ v‖ := norm_lower_of_order R₂ order v
  refine ⟨R₂, Inv₂, hr₂, hl, hi, gap, ?_⟩
  intro Z
  refine ⟨hiso, ?_⟩
  let j : HP0 →ₗᵢ[ℝ] Lp ℝ 2 ν := e₂.symm.toLinearIsometry.comp HP0.subtypeₗᵢ
  have pull (x : HP0) : j (R₂ x) = Γ₂ (j x) :=
    (congrArg e₂.symm (hr₂ x)).trans (e₂.symm_apply_apply _)
  have hcomm : Commute Γ₂ T₂ := by
    apply commute_of_shift ν Γ₂ T₂ hg₂ hsa (fun u => (hT u).1)
    rw [hs₂]
    show (1 - T₂ * T₂) * T₂ = T₂ * (1 - T₂ * T₂)
    noncomm_ring
  let A := T₂ - (1 / 2 : ℝ) • (1 : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 ν)
  have hΓA : Commute Γ₂ A := hcomm.sub_right ((Commute.one_right Γ₂).smul_right _)
  have hKΓ : Commute K₂ Γ₂ := TechnicalLemmas.Measure.L2RealSquareCommute.positive_square_commutation
    ν K₂ Γ₂ hk₂ hg₂ (hks₂ ▸ hΓA.symm.mul_left hΓA.symm)
  have cut : (K₂ - A) q = 0 := by
    have value : A q = (1 / 2 : ℝ) • q := by
      change T₂ q - (1 / 2 : ℝ) • q = _
      rw [hTq]
      module
    change K₂ q - A q = 0
    rw [value, root_on_eigenvector K₂ A hk₂ hks₂ (by norm_num) value, sub_self]
  let z : HP0 →L[ℝ] Lp ℝ 2 J :=
    Q ∘L ops.2.toContinuousLinearMap ∘L HP.subtypeL ∘L HP0.subtypeL ∘L Inv₂
  intro v
  have bound := bound_on_centered_space j R₂ Γ₂ (K₂ - A) (z + D ∘L z) q hγ ?_ pos gap ?_ ?_ ?_ cut
    (hKΓ.sub_left hΓA.symm) pull (fun x hx => (upper x hx).2)
    (fun x hx => (lower x hx).2.1.trans (lower x hx).2.2) v
  · exact bound
  · exact gap_le_quarter hα.le hη.le
      ((mul_le_mul_of_nonneg_right (by exact_mod_cast hαβ) hη.le).trans hsmall)
  · intro x
    rw [← j.norm_map (R₂ x), pull, ← j.norm_map x]
    exact root_contraction Γ₂ T₂ hg₂ hsa hs₂ (j x)
  · intro y hy
    refine ⟨⟨e₂ y, ?_⟩, e₂.symm_apply_apply y⟩
    change inner ℝ (e₂ q) (e₂ y) = 0
    rw [e₂.inner_map_map]
    exact hy
  · intro x
    have hx : inner ℝ (e₂ q) (x : HP) = 0 := x.property
    rw [← e₂.apply_symm_apply (x : HP), e₂.inner_map_map] at hx
    exact hx

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalHalfTurnBound
