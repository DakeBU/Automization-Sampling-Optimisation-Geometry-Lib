import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineMomentumBochner
import Mathlib.MeasureTheory.Integral.IntervalIntegral.AbsolutelyContinuousFun
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Deriv

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel

open MeasureTheory ProbabilityTheory Set
open scoped ENNReal NNReal Topology Interval
noncomputable section
set_option maxHeartbeats 2400000
set_option maxRecDepth 12000

/-- The rotating scalar observable for two absolutely continuous primitives. -/
private theorem rotating_primitives (T x y : ℝ) (v f k : ℝ → ℝ)
    (hv : IntervalIntegrable v volume 0 T) (hf : IntervalIntegrable f volume 0 T)
    (hy : ∀ s ∈ [[0, T]], y + (∫ u in (0 : ℝ)..s, f u) = v s)
    (hk : ∀ s ∈ [[0, T]], (x + ∫ u in (0 : ℝ)..s, v u) + f s = k s) :
    x + (∫ s in (0 : ℝ)..T, v s) =
      Real.cos T * x + Real.sin T * y + ∫ s in (0 : ℝ)..T, Real.sin (T-s) * k s := by
  let X := fun s : ℝ => x + ∫ u in (0 : ℝ)..s, v u
  let Y := fun s : ℝ => y + ∫ u in (0 : ℝ)..s, f u
  let C := fun s : ℝ => Real.cos (T-s)
  let S := fun s : ℝ => Real.sin (T-s)
  let H := fun s : ℝ => C s * X s + S s * Y s
  have constant (z : ℝ) : AbsolutelyContinuousOnInterval (fun _ : ℝ => z) 0 T :=
    (show ContDiff ℝ 1 (fun _ : ℝ => z) from contDiff_const).contDiffOn.absolutelyContinuousOnInterval
  have hX : AbsolutelyContinuousOnInterval X 0 T :=
    (constant x).fun_add
      (hv.absolutelyContinuousOnInterval_intervalIntegral left_mem_uIcc)
  have hY : AbsolutelyContinuousOnInterval Y 0 T :=
    (constant y).fun_add
      (hf.absolutelyContinuousOnInterval_intervalIntegral left_mem_uIcc)
  have hC : ContDiff ℝ 1 C := by dsimp [C]; fun_prop
  have hS : ContDiff ℝ 1 S := by dsimp [S]; fun_prop
  have hH : AbsolutelyContinuousOnInterval H 0 T :=
    (hC.contDiffOn.absolutelyContinuousOnInterval.fun_mul hX).fun_add
      (hS.contDiffOn.absolutelyContinuousOnInterval.fun_mul hY)
  have derivC (s : ℝ) : HasDerivAt C (S s) s := by
    simpa [C,S] using ((hasDerivAt_id s).const_sub T).cos
  have derivS (s : ℝ) : HasDerivAt S (-C s) s := by
    simpa [C,S] using ((hasDerivAt_id s).const_sub T).sin
  have integral : (∫ s in (0 : ℝ)..T, S s * k s) = H T - H 0 := by
    rw [← hH.integral_deriv_eq_sub]
    apply intervalIntegral.integral_congr_ae
    filter_upwards [hv.ae_hasDerivAt_integral, hf.ae_hasDerivAt_integral] with s ds es hs
    have hs' := uIoc_subset_uIcc hs
    have dx : HasDerivAt X (v s) s := (ds hs' 0 left_mem_uIcc).const_add x
    have dy : HasDerivAt Y (f s) s := (es hs' 0 left_mem_uIcc).const_add y
    have derivative := (((derivC s).mul dx).add ((derivS s).mul dy)).deriv
    change S s * k s = deriv H s
    rw [show deriv H s = _ from derivative, ← hk s hs', ← hy s hs']
    dsimp only [X,Y]
    ring
  change x + (∫ s in (0 : ℝ)..T, v s) =
    Real.cos T * x + Real.sin T * y + ∫ s in (0 : ℝ)..T, S s * k s
  rw [integral]
  simp [H, C, S, X, Y]

/-- Test the two integral equations against every Hilbert-space vector. -/
private theorem hilbert_rotation {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℝ H]
    [CompleteSpace H] (B : ℝ≥0 → H →L[ℝ] H) (L M F : H)
    (hx : ∀ t : ℝ≥0,
      IntervalIntegrable (fun s : ℝ => B s.toNNReal M) volume 0 (t : ℝ) ∧
      B t L - L = ∫ s in (0 : ℝ)..(t : ℝ), B s.toNNReal M)
    (hy : ∀ t : ℝ≥0,
      IntervalIntegrable (fun s : ℝ => B s.toNNReal F) volume 0 (t : ℝ) ∧
      B t M - M = ∫ s in (0 : ℝ)..(t : ℝ), B s.toNNReal F)
    (T : ℝ≥0) :
    IntervalIntegrable (fun s : ℝ => Real.sin ((T : ℝ)-s) • B s.toNNReal (F+L))
      volume 0 (T : ℝ) ∧
    B T L = Real.cos (T : ℝ) • L + Real.sin (T : ℝ) • M +
      ∫ s in (0 : ℝ)..(T : ℝ), Real.sin ((T : ℝ)-s) • B s.toNNReal (F+L) := by
  have x (s : ℝ) (hs : 0 ≤ s) :
      L + (∫ u in (0 : ℝ)..s, B u.toNNReal M) = B s.toNNReal L := by
    have h := (hx s.toNNReal).2
    rw [Real.coe_toNNReal s hs] at h
    rw [← h]
    abel
  have y (s : ℝ) (hs : 0 ≤ s) :
      M + (∫ u in (0 : ℝ)..s, B u.toNNReal F) = B s.toNNReal M := by
    have h := (hy s.toNNReal).2
    rw [Real.coe_toNNReal s hs] at h
    rw [← h]
    abel
  have hpos (s : ℝ) (hs : s ∈ [[(0 : ℝ), (T : ℝ)]]) : 0 ≤ s := by
    rw [uIcc_of_le T.coe_nonneg] at hs
    exact hs.1
  have hX : ContinuousOn (fun s : ℝ => B s.toNNReal L) [[(0 : ℝ), (T : ℝ)]] :=
    (continuousOn_const.add
      (intervalIntegral.continuousOn_primitive_interval' (hx T).1 left_mem_uIcc)).congr
      (fun s hs => (x s (hpos s hs)).symm)
  have hK : IntervalIntegrable (fun s : ℝ => B s.toNNReal (F+L)) volume 0 (T : ℝ) := by
    simpa only [map_add] using ((hy T).1.add hX.intervalIntegrable)
  have weighted := hK.continuousOn_smul
    (show ContinuousOn (fun s : ℝ => Real.sin ((T : ℝ)-s)) [[(0 : ℝ), (T : ℝ)]] by fun_prop)
  refine ⟨weighted, ext_inner_left ℝ fun w => ?_⟩
  let J := innerSL ℝ w
  change J (B T L) = J _
  have hJ (f : ℝ → H) (t : ℝ≥0) (ht : IntervalIntegrable f volume 0 (t : ℝ)) :
      IntervalIntegrable (fun s => J (f s)) volume 0 (t : ℝ) :=
    ⟨J.integrable_comp ht.1, J.integrable_comp ht.2⟩
  have img (h : H) (t : ℝ≥0) (ht : IntervalIntegrable (fun s : ℝ => B s.toNNReal h)
      volume 0 (t : ℝ)) :
      (∫ s in (0 : ℝ)..(t : ℝ), J (B s.toNNReal h)) =
        J (∫ s in (0 : ℝ)..(t : ℝ), B s.toNNReal h) := J.intervalIntegral_comp_comm ht
  have X (s : ℝ) (hs : 0 ≤ s) :
      J L + (∫ u in (0 : ℝ)..s, J (B u.toNNReal M)) = J (B s.toNNReal L) := by
    have h := img M s.toNNReal (hx s.toNNReal).1
    rw [Real.coe_toNNReal s hs] at h
    rw [h, ← map_add, x s hs]
  have Y (s : ℝ) (hs : 0 ≤ s) :
      J M + (∫ u in (0 : ℝ)..s, J (B u.toNNReal F)) = J (B s.toNNReal M) := by
    have h := img F s.toNNReal (hy s.toNNReal).1
    rw [Real.coe_toNNReal s hs] at h
    rw [h, ← map_add, y s hs]
  have eqn := rotating_primitives (T : ℝ) (J L) (J M)
    (fun s : ℝ => J (B s.toNNReal M)) (fun s : ℝ => J (B s.toNNReal F))
    (fun s : ℝ => J (B s.toNNReal (F+L))) (hJ _ T (hx T).1) (hJ _ T (hy T).1)
    (fun s hs => Y s (hpos s hs)) (fun s hs => by
      rw [X s (hpos s hs), map_add, map_add, add_comm])
  rw [X (T : ℝ) T.coe_nonneg, Real.toNNReal_coe] at eqn
  rw [map_add, map_add, map_smul, map_smul, ← J.intervalIntegral_comp_comm weighted]
  simpa only [map_smul, smul_eq_mul] using eqn

/-- Fixed-reference normalized affine Duhamel formula, including the half turn (C.12). -/
theorem actual_affine_duhamel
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
      let ℓ := fun z : E × E => inner ℝ a (z.1 - wbar)
      let v := fun z : E × E => inner ℝ a z.2
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun z : E × E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ z.2 (d z.1)) 0)^2 * (inner ℝ a (d z.1) / ‖d z.1‖^2)
      let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
      ∃ hn : MeasurePreserving (Prod.map normalize id) ν νw,
      ∃ hd : MeasurePreserving (Prod.map denormalize id) νw ν,
        let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
        let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
        let B := fun t : ℝ≥0 => U.toContinuousLinearMap.comp ((A t).comp S.toContinuousLinearMap)
        ∃ hℓ : MemLp ℓ 2 νw, ∃ hv : MemLp v 2 νw, ∃ hk : MemLp k 2 νw,
          let L := hℓ.toLp ℓ
          let M := hv.toLp v
          let K := hk.toLp k
          (∀ T : ℝ≥0,
            IntervalIntegrable (fun s : ℝ => Real.sin ((T : ℝ) - s) • B s.toNNReal K)
              volume 0 (T : ℝ) ∧
            B T L = Real.cos (T : ℝ) • L + Real.sin (T : ℝ) • M +
              ∫ s in (0 : ℝ)..(T : ℝ), Real.sin ((T : ℝ) - s) • B s.toNNReal K) ∧
          L + B ⟨Real.pi, Real.pi_pos.le⟩ L =
            ∫ s in (0 : ℝ)..Real.pi, Real.sin s • B s.toNNReal K := by
  classical
  intro physical y wRef a xRef μy ν normalize denormalize q νw wbar ℓ v g d k A
  obtain ⟨_, _, hn, hd, position⟩ :=
    ActualAffinePositionBochner.actual_affine_position_bochner hα hαβ hV hH hη hβη y wRef a
  obtain ⟨_, _, momentum⟩ :=
    ActualAffineMomentumBochner.actual_affine_momentum_bochner hα hαβ hV hH hη hβη y wRef a
  refine ⟨hn, hd, ?_⟩
  intro U S B
  obtain ⟨hℓ, hv, _, _, _, _, hpos⟩ := position
  obtain ⟨_, hF, hmom⟩ := momentum
  let F := fun z : E × E => -ℓ z + k z
  change MemLp F 2 νw at hF
  have decompose : F + ℓ = k := by
    funext z
    change (-ℓ z + k z) + ℓ z = k z
    abel
  have hk : MemLp k 2 νw := decompose ▸ hF.add hℓ
  refine ⟨hℓ, hv, hk, ?_⟩
  intro L M K
  have forcing : hF.toLp F + L = K := by
    rw [← hF.toLp_add hℓ]
    apply Lp.ext
    filter_upwards [(hF.add hℓ).coeFn_toLp, hk.coeFn_toLp] with z hz hz'
    exact hz.trans ((congrFun decompose z).trans hz'.symm)
  have x (t : ℝ≥0) :
      IntervalIntegrable (fun s : ℝ => B s.toNNReal M) volume 0 (t : ℝ) ∧
      B t L - L = ∫ s in (0 : ℝ)..(t : ℝ), B s.toNNReal M := (hpos t).2.2
  have y' (t : ℝ≥0) :
      IntervalIntegrable (fun s : ℝ => B s.toNNReal (hF.toLp F)) volume 0 (t : ℝ) ∧
      B t M - M = ∫ s in (0 : ℝ)..(t : ℝ), B s.toNNReal (hF.toLp F) := hmom t
  have allTimes := hilbert_rotation B L M (hF.toLp F) x y'
  rw [forcing] at allTimes
  refine ⟨allTimes, ?_⟩
  have atPi := (allTimes ⟨Real.pi, Real.pi_pos.le⟩).2
  change B ⟨Real.pi, Real.pi_pos.le⟩ L = Real.cos Real.pi • L + Real.sin Real.pi • M +
    ∫ s in (0 : ℝ)..Real.pi, Real.sin (Real.pi-s) • B s.toNNReal K at atPi
  simp only [Real.cos_pi, Real.sin_pi, neg_one_smul, zero_smul, add_zero, Real.sin_pi_sub] at atPi
  rw [atPi]
  abel

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel
