import FixedReferenceHalfTurn

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.PhysicalAffinePhaseBound

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal
noncomputable section

private theorem square_integral_rep {X : Type*} [MeasurableSpace X] {μ : Measure X}
    (F : Lp ℝ 2 μ) {f : X → ℝ} (hf : ⇑F =ᵐ[μ] f) :
    (∫ x, (f x)^2 ∂μ) = ‖F‖^2 := by
  rw [← real_inner_self_eq_norm_sq, L2.inner_def]
  apply integral_congr_ae
  filter_upwards [hf] with x hx
  simp [hx, Real.norm_eq_abs]

/-- At fixed normalized reference, integrate the actual clock-averaged physical
phase, and control its squared deviation by the normalized forcing second moment. -/
theorem actual_physical_affine_phase_bound
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity hα hαβ hV hH hη hβη
    let Z := physical.choose
    let P := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    ∀ y wRef a : E,
      let xRef := y + Real.sqrt η • wRef
      let μy := (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
      let ν := μy.prod (stdGaussian E)
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x - y)
      let denormalize := fun w : E => y + Real.sqrt η • w
      let q := μy.map normalize
      let νw := q.prod (stdGaussian E)
      let wbar := ∫ w, w ∂q
      let f := fun x : E => inner ℝ a (normalize x - wbar)
      let T := fun z : E × E => ∫ e, f (Z y xRef z πt e).1 ∂P
      let g := fun w : E => Real.sqrt η • gradient V (denormalize w)
      let d := fun w : E => g w - g wRef
      let k := fun z : E × E => -inner ℝ a (wbar + g wRef) -
        2 * (max (inner ℝ z.2 (d z.1)) 0)^2 * (inner ℝ a (d z.1) / ‖d z.1‖^2)
      MemLp (fun z : E × E => f z.1 + T z) 2 ν ∧
        (∫ z : E × E, (f z.1 + T z)^2 ∂ν) ≤ 4 * ∫ z, (k z)^2 ∂νw := by
  classical
  intro physical Z P πt y wRef a xRef μy ν normalize denormalize q νw wbar f T g d k
  let ℓ := fun z : E × E => inner ℝ a (z.1 - wbar)
  let F := fun z : E × E => f z.1
  let A := (physical.choose_spec.2.2.2.2.2.2 y xRef).choose
  obtain ⟨hn, hd, hℓ, hk, bound⟩ :=
    FixedReferenceHalfTurn.actual_fixed_reference_half_turn hα hαβ hV hH hη hβη y wRef a
  let U := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map denormalize id) hd (p := 2) (E := ℝ)
  let S := Lp.compMeasurePreservingₗᵢ ℝ (Prod.map normalize id) hn (p := 2) (E := ℝ)
  let L := hℓ.toLp ℓ
  let K := hk.toLp k
  change ‖L + U (A πt (S L))‖^2 ≤ 4 * ‖K‖^2 at bound
  obtain ⟨_, _, _, _, _, _, hsu, _⟩ :=
    ActualAffinePositionBochner.actual_affine_position_bochner hα hαβ hV hH hη hβη y wRef a
  change ∀ z : Lp ℝ 2 ν, S (U z) = z at hsu
  have hF : MemLp F 2 ν := hℓ.comp_measurePreserving hn
  have hSL : S L = hF.toLp F := rfl
  have hA := ((physical.choose_spec.2.2.2.2.2.2 y xRef).choose_spec.2.2.1 πt).2
  obtain ⟨hT, hAT⟩ := (hA F hF).2.1
  change A πt (hF.toLp F) = hT.toLp T at hAT
  have hsum : MemLp (fun z : E × E => f z.1 + T z) 2 ν := hF.add hT
  refine ⟨hsum, ?_⟩
  have image : S (L + U (A πt (S L))) = hsum.toLp _ := by
    rw [map_add, hsu, hSL, hAT]
    exact (hF.toLp_add hT).symm
  have norms : ‖L + U (A πt (S L))‖ = ‖hsum.toLp _‖ :=
    (S.norm_map _).symm.trans (congrArg (fun v : Lp ℝ 2 ν => ‖v‖) image)
  rw [square_integral_rep (hsum.toLp _) hsum.coeFn_toLp,
    square_integral_rep K hk.coeFn_toLp, ← norms]
  exact bound

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.PhysicalAffinePhaseBound
