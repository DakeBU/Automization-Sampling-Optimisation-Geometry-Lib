import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualHalfTurnReversibility
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualL2StrongContinuity
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance
import Mathlib.Probability.Kernel.Composition.IntegralCompProd

open MeasureTheory ProbabilityTheory
open scoped NNReal ENNReal
noncomputable section

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ReferenceJensen

private theorem sq_integral_le_integral_sq {X : Type*} [MeasurableSpace X]
    {μ : Measure X} [IsProbabilityMeasure μ] {f : X → ℝ} (hf : MemLp f 2 μ) :
    (∫ x, f x ∂μ)^2 ≤ ∫ x, (f x)^2 ∂μ := by
  have h := variance_nonneg f μ
  rw [variance_eq_sub hf] at h
  exact sub_nonneg.mp h

private theorem integral_row_L2 {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    {μ : Measure X} {ν : Measure Y} [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
    {F : X × Y → ℝ} (hF : Measurable F) (h2 : MemLp F 2 (μ.prod ν)) :
    MemLp (fun x => ∫ y, F (x,y) ∂ν) 2 μ := by
  have hm := hF.stronglyMeasurable.integral_prod_right' (ν := ν)
  refine (memLp_two_iff_integrable_sq hm.aestronglyMeasurable).2 ?_
  apply h2.integrable_sq.integral_prod_left.mono_nonneg (hm.pow 2).aestronglyMeasurable
    (.of_forall fun _ => sq_nonneg _)
  filter_upwards [h2.integrable_sq.prod_right_ae] with x hx
  exact sq_integral_le_integral_sq ((memLp_two_iff_integrable_sq
    (hF.comp measurable_prodMk_left).aestronglyMeasurable).2 hx)

set_option maxRecDepth 12000 in
set_option maxHeartbeats 1600000 in
/-- Jensen in the independent reference and momentum, after averaging the real threshold path.
The kernel is the actual returned half-turn. The phase path is the same witness used in C.3. -/
theorem actual_affine_reference_jensen
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ)*‖v‖^2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ)*‖v‖^2)
    (hη : 0 < η) (hsmall : (β : ℝ)*η ≤ 1/2) :
    let actual := ActualHalfTurnReversibility.actual_half_turn_reversible
      hα hαβ hV hH hη (show (β : ℝ)*η ≤ 1 by linarith)
    let physical := ActualL2StrongContinuity.actual_l2_strong_continuity
      hα hαβ hV hH hη (show (β : ℝ)*η ≤ 1 by linarith)
    let Z := physical.choose
    let H := actual.choose_spec.2.2.2.2.choose_spec.2.2.choose
    let P := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let πt : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    ∀ y a : E,
      let μ := (volume : Measure E).tilted (fun x => -(V x + ‖x-y‖^2/(2*η)))
      let normalize := fun x : E => (Real.sqrt η)⁻¹ • (x-y)
      let q := μ.map normalize
      let wbar := ∫ w, w ∂q
      let f := fun x : E => inner ℝ a (normalize x - wbar)
      let draws := μ.prod (stdGaussian E)
      ∀ᵐ x ∂μ,
        let F := fun u : (E × E) × (ℕ → ℝ) => f (Z y u.1.1 (x, u.1.2) πt u.2).1
        let G := fun u : E × E => ∫ e, F (u,e) ∂P
        MemLp F 2 (draws.prod P) ∧ MemLp G 2 draws ∧
        (∫ x', f x' ∂H (y,x)) = ∫ u, G u ∂draws ∧
        (f x + ∫ x', f x' ∂H (y,x))^2 ≤ ∫ u, (f x + G u)^2 ∂draws := by
  classical
  intro actual physical Z H P πt y a μ normalize q wbar f draws
  have normM : Measurable normalize := by dsimp [normalize]; fun_prop
  have fM : Measurable f := by dsimp [f]; fun_prop
  obtain ⟨hq, hw, _⟩ :=
    ConditionalGradientCovariance.conditional_gradient_covariance hα (by exact_mod_cast hαβ)
      hV hH hη hsmall y
  have hFq : MemLp (fun w : E => inner ℝ a (w-wbar)) 2 q :=
    (hw.sub (memLp_const wbar)).const_inner a
  have hf : MemLp f 2 μ := (memLp_map_measure_iff
    (by fun_prop : AEStronglyMeasurable (fun w : E => inner ℝ a (w-wbar)) (μ.map normalize))
    normM.aemeasurable).mp hFq
  have hr := actual.choose_spec.2.2.2.2.choose_spec
  have hrow (c : E) := hr.2.1 c
  let Mph := fun c : E => (volume : Measure E).tilted (fun x => -V x - ‖x-c‖^2/(2*η))
  have he : Mph y = μ := by
    apply congrArg (fun L : E → ℝ => (volume : Measure E).tilted L)
    funext x
    ring
  let R := actual.choose_spec.2.2.2.2.choose
  let : IsMarkovKernel R := hr.1
  let : IsProbabilityMeasure μ := by
    have hrm : R y = Mph y := hrow y
    rw [← he, ← hrm]
    exact inferInstanceAs (IsProbabilityMeasure (R y))
  let : IsProbabilityMeasure P :=
    TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  let : IsProbabilityMeasure draws := inferInstanceAs (IsProbabilityMeasure (μ.prod (stdGaussian E)))
  have hkernel := hr.2.2.choose_spec
  let : IsMarkovKernel H := hkernel.1
  let κ : Kernel E E := H.comap (fun x : E => (y,x)) (by fun_prop)
  have hinv : κ.Invariant μ := by rw [← he]; exact (hkernel.2.1 y).invariant
  have hfi : Integrable (fun x => (f x)^2) (κ ∘ₘ μ) := by
    simpa only [hinv.def] using hf.integrable_sq
  filter_upwards [Measure.ae_integrable_of_integrable_comp hfi] with x hx
  intro F G
  let T := fun u : (E × E) × (ℕ → ℝ) => (Z y u.1.1 (x, u.1.2) πt u.2).1
  have tm : Measurable T := (physical.choose_spec.1.comp
    (((measurable_const.prodMk measurable_fst.fst).prodMk (measurable_const.prodMk measurable_fst.snd)).prodMk
      (measurable_const.prodMk measurable_snd))).fst
  have law : H (y,x) = (draws.prod P).map T := by
    let D := fun u : (E × E) × (ℕ → ℝ) => (actual.choose y u.1.1 (x, u.1.2) πt u.2).1
    have dm : Measurable D := (actual.choose_spec.1.comp
      (((measurable_const.prodMk measurable_fst.fst).prodMk (measurable_const.prodMk measurable_fst.snd)).prodMk
        (measurable_const.prodMk measurable_snd))).fst
    have hlaw := hkernel.2.2.1 y x
    change H (y,x) = (((Mph y).prod (stdGaussian E)).prod P).map D at hlaw
    rw [he] at hlaw
    apply hlaw.trans
    apply Measure.map_congr
    apply (Measure.ae_prod_iff_ae_ae (measurableSet_eq_fun dm tm)).2
    refine .of_forall fun u => ?_
    filter_upwards [actual.choose_spec.2.2.2.1 y u.1 (x,u.2)] with e hcovered
    obtain ⟨n, v, hstart, hfinish, hrecord, _⟩ := hcovered.1 πt
    have hA := actual.choose_spec.2.1 y u.1 (x,u.2) e πt n v hstart hfinish hrecord
    have hB := physical.choose_spec.2.1 y u.1 (x,u.2) e πt n v ⟨hstart,hfinish⟩ hrecord
    exact congrArg Prod.fst (hA.trans hB.symm)
  have hfx : MemLp f 2 (H (y,x)) :=
    (memLp_two_iff_integrable_sq fM.aestronglyMeasurable).2 hx
  rw [law] at hfx
  have hF : MemLp F 2 (draws.prod P) :=
    (memLp_map_measure_iff fM.aestronglyMeasurable tm.aemeasurable).mp hfx
  have hG : MemLp G 2 draws := integral_row_L2 (fM.comp tm) hF
  have hrep : (∫ x', f x' ∂H (y,x)) = ∫ u, G u ∂draws := by
    rw [law, integral_map tm.aemeasurable fM.aestronglyMeasurable]
    exact integral_prod F (hF.integrable (by norm_num))
  refine ⟨hF, hG, hrep, ?_⟩
  rw [hrep]
  have hs := sq_integral_le_integral_sq ((memLp_const (f x)).add hG)
  simpa [Pi.add_apply, integral_add (integrable_const _) (hG.integrable (by norm_num))] using hs

end AutoSamplingTheory.ExampleCases.ProximalBPS.ReferenceJensen
