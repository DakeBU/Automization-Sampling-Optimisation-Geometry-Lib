/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0),
   PaperLib/Probability/MarkovChain/SpectralGapBernstein/MarkovL2.lean.
   Changes: adapt proof terms to the pinned Mathlib norm, measurability and sum APIs;
   no change to the upstream public statements or operator definitions. -/
module

public import Mathlib.Analysis.InnerProductSpace.Adjoint
public import Mathlib.MeasureTheory.Function.L2Space
public import TauCeti.Probability.Kernel.Composition.Power

import Mathlib.Analysis.InnerProductSpace.l2Space
import Mathlib.MeasureTheory.Function.SimpleFuncDenseLp
import Mathlib.Probability.Kernel.Composition.IntegralCompProd
import Mathlib.Probability.Kernel.Integral

/-!
# Bochner $L^2(\pi; H)$ Markov Operators, Centered Contraction Norm, and Bochner Gap Transfer

This module develops the operator-theoretic theory of discrete-time Markov transition kernels on
real scalar and Bochner $L^2$ spaces over an arbitrary measurable state space $(X, \mathcal{B}_X)$
without countability, standard-Borel, irreducibility, or reversibility assumptions:

1. **Pointwise Bochner Markov operator**: For a transition kernel `P : Kernel X X` and a map
   `f : X → H` into a real normed space `H`, `MeasureTheory.markovBochnerFun P f` evaluates the
   one-step Bochner expectation `x ↦ ∫ y, f y ∂(P x)`, preserving strong measurability and uniform
   norm bounds and intertwining kernel composition `Q ∘ₖ P` and powers `P ^ n` with operator
   iteration `(markovBochnerFun P)^[n]` on bounded strongly measurable maps.
2. **Contractive Bochner and scalar $L^2(\pi)$ Markov operators**: When `P` is a Markov kernel and
   `hπ : P.Invariant π`, conditional Cauchy–Schwarz on each probability fiber `P x` yields the
   contractive continuous linear operator `MeasureTheory.markovBochnerL2Op P hπ H` on `Lp H 2 π`
   and its scalar specialization `MeasureTheory.markovL2Op P hπ` on `Lp ℝ 2 π` (`‖·‖ = 1` for
   probability measures `π`), compatible with powers `(markovBochnerL2Op P hπ H) ^ n` and
   characterizing detailed balance via `P.IsReversible π ↔ IsSelfAdjoint (markovL2Op P hπ)`.
3. **Stationary mean projection and centered $L^2$ subspaces**: For a finite measure `π`,
   `MeasureTheory.centeredBochnerL2 H π` (`{f ∈ Lp H 2 π | ∫ x, f x ∂π = 0}`) and
   `MeasureTheory.centeredL2 π` form closed complete subspaces invariant under the Markov operator.
   For a probability measure `π`, `MeasureTheory.meanProjL2 π` (`g ↦ Lp.const 2 π (∫ x, g x ∂π)`)
   is a self-adjoint idempotent orthogonal projection with kernel `centeredL2 π` satisfying
   `meanProjL2 π ∘L markovL2Op P hπ = meanProjL2 π = markovL2Op P hπ ∘L meanProjL2 π`.
4. **Centered $L^2(\pi)$ contraction norm, relaxation time, and Bochner gap transfer**: The
   centered operator norm `MeasureTheory.markovSpectralRadius P hπ = ‖centeredMarkovL2Op P hπ‖`
   (which coincides with the centered spectral radius in the reversible/self-adjoint case and
   upper-bounds it in general) satisfies
   `markovSpectralRadius P hπ = ‖markovL2Op P hπ - meanProjL2 π‖ ∈ [0, 1]`, forces constant
   fixed points whenever `markovSpectralRadius P hπ < 1`, defines the relaxation time
   `MeasureTheory.markovRelaxationTime P hπ = (1 - markovSpectralRadius P hπ)⁻¹`, and transfers
   isometrically to every nontrivial complete real Hilbert space `H`:
   `‖centeredMarkovBochnerL2Op P hπ H‖ = markovSpectralRadius P hπ`.

## Main declarations

* `MeasureTheory.markovBochnerFun`, `MeasureTheory.StronglyMeasurable.markovBochnerFun`,
  `MeasureTheory.markovBochnerFun_comp`, `MeasureTheory.markovBochnerFun_pow`.
* `MeasureTheory.markovBochnerL2Op`, `MeasureTheory.markovL2Op`,
  `MeasureTheory.norm_markovBochnerL2Op_le_one`, `MeasureTheory.norm_markovL2Op`,
  `MeasureTheory.markovBochnerL2Op_pow`, `MeasureTheory.isReversible_iff_isSelfAdjoint_markovL2Op`.
* `MeasureTheory.centeredBochnerL2`, `MeasureTheory.centeredL2`, `MeasureTheory.meanProjL2`,
  `MeasureTheory.centeredMarkovBochnerL2Op`, `MeasureTheory.centeredMarkovL2Op`.
* `MeasureTheory.markovSpectralRadius`, `MeasureTheory.markovRelaxationTime`,
  `MeasureTheory.markovSpectralRadius_eq_norm_sub_meanProjL2`,
  `MeasureTheory.markovL2Op_eq_self_iff_eq_meanProjL2`.
* `MeasureTheory.norm_centeredMarkovBochnerL2Op_le`,
  `MeasureTheory.norm_centeredMarkovBochnerL2Op_eq`.
-/

@[expose] public section

noncomputable section

open ProbabilityTheory Filter Set
open scoped ENNReal NNReal InnerProductSpace Topology

namespace MeasureTheory

/-! ### 1. Pointwise Bochner Markov step -/

section MarkovBochnerFun

variable {X : Type*} [MeasurableSpace X] {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H]

/-- Pointwise Bochner Markov operator `(P f)(x) = ∫ y, f y ∂(P x)` associated with a transition
kernel `P : Kernel X X` and a vector-valued observable `f : X → H`. -/
def markovBochnerFun (P : Kernel X X) (f : X → H) (x : X) : H := ∫ y, f y ∂(P x)

theorem markovBochnerFun_def (P : Kernel X X) (f : X → H) :
    markovBochnerFun P f = fun x ↦ ∫ y, f y ∂(P x) := rfl

theorem markovBochnerFun_apply (P : Kernel X X) (f : X → H) (x : X) :
    markovBochnerFun P f x = ∫ y, f y ∂(P x) := rfl

@[simp, grind =]
theorem markovBochnerFun_zero (P : Kernel X X) : markovBochnerFun P (0 : X → H) = 0 := by
  ext x; simp [markovBochnerFun]

theorem markovBochnerFun_const [CompleteSpace H] (P : Kernel X X) [IsMarkovKernel P] (c : H) :
    markovBochnerFun P (fun _ ↦ c) = fun _ ↦ c := by
  ext x; rw [markovBochnerFun_apply, MeasureTheory.integral_const, probReal_univ, one_smul]

@[simp, grind =]
theorem markovBochnerFun_fun_const [CompleteSpace H] (P : Kernel X X) [IsMarkovKernel P] (c : H) :
    markovBochnerFun P (Function.const X c) = Function.const X c :=
  markovBochnerFun_const P c

/-- Pointwise Bochner integration against an s-finite kernel preserves `StronglyMeasurable`
via `StronglyMeasurable.integral_kernel_prod_right`. -/
theorem StronglyMeasurable.markovBochnerFun {P : Kernel X X} [IsSFiniteKernel P] {f : X → H}
    (hf : StronglyMeasurable f) :
    StronglyMeasurable (MeasureTheory.markovBochnerFun P f) := by
  have hprod : StronglyMeasurable (Function.uncurry fun (_ : X) (y : X) ↦ f y) :=
    hf.comp_measurable measurable_snd
  exact hprod.integral_kernel_prod_right

/-- A Markov kernel contracts uniform norm bounds pointwise. -/
theorem norm_markovBochnerFun_le_of_bound (P : Kernel X X) [IsMarkovKernel P] {f : X → H}
    {C : ℝ} (hC : 0 ≤ C) (hf : ∀ x, ‖f x‖ ≤ C) (x : X) :
    ‖markovBochnerFun P f x‖ ≤ C := by
  refine (norm_integral_le_integral_norm f).trans ?_
  by_cases hint : Integrable (fun y ↦ ‖f y‖) (P x)
  · simpa [probReal_univ] using integral_mono hint (integrable_const C) hf
  · rw [integral_undef hint]; exact hC

omit [NormedSpace ℝ H] in
private lemma integrable_of_stronglyMeasurable_of_bdd {μ : Measure X} [IsFiniteMeasure μ]
    {f : X → H} (hf : StronglyMeasurable f) (hbdd : ∃ C, ∀ x, ‖f x‖ ≤ C) :
    Integrable f μ := by
  obtain ⟨C, hC⟩ := hbdd
  exact Integrable.of_bound hf.aestronglyMeasurable C (ae_of_all μ hC)

/-- Kernel composition `Q ∘ₖ P` intertwines backwards with `markovBochnerFun` on bounded strongly
measurable maps: `((Q ∘ₖ P) f)(x) = (P (Q f))(x)`. -/
theorem markovBochnerFun_comp (Q P : Kernel X X) [IsMarkovKernel Q]
    [IsMarkovKernel P] {f : X → H} (hf : StronglyMeasurable f) (hbdd : ∃ C, ∀ x, ‖f x‖ ≤ C) :
    markovBochnerFun (Q ∘ₖ P) f = markovBochnerFun P (markovBochnerFun Q f) := by
  ext x
  exact Kernel.integral_comp (integrable_of_stronglyMeasurable_of_bdd hf hbdd)

/-- On bounded strongly measurable maps, `markovBochnerFun (P ^ n)` coincides with the `n`-fold
iterate `(markovBochnerFun P)^[n]`. -/
theorem markovBochnerFun_pow [CompleteSpace H] (P : Kernel X X) [IsMarkovKernel P] {f : X → H}
    (hf : StronglyMeasurable f) (hbdd : ∃ C, ∀ x, ‖f x‖ ≤ C) (n : ℕ) :
    markovBochnerFun (P ^ n) f = (markovBochnerFun P)^[n] f := by
  induction n with
  | zero =>
    ext x
    simp only [pow_zero, Kernel.one_def, Function.iterate_zero, id_eq, markovBochnerFun_apply,
      Kernel.id_apply]
    exact integral_dirac' f x hf
  | succ n ih =>
    have hpow : P ^ (n + 1) = (P ^ n) ∘ₖ P := by rw [pow_succ]; rfl
    rw [hpow, markovBochnerFun_comp (P ^ n) P hf hbdd, ih, Function.iterate_succ_apply']

end MarkovBochnerFun

/-! ### 2. Bounded Bochner and scalar $L^2(\pi)$ Markov operators -/

section MarkovL2Op

variable {X : Type*} [MeasurableSpace X]

private lemma enorm_markovBochnerFun_sq_le (P : Kernel X X) [IsMarkovKernel P]
    {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H] (f : X → H) (hf : StronglyMeasurable f)
    (x : X) :
    ‖markovBochnerFun P f x‖ₑ ^ (2 : ℝ) ≤ ∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P x) := by
  have h1 : ‖markovBochnerFun P f x‖ₑ ≤ ∫⁻ y, ‖f y‖ₑ ∂(P x) := enorm_integral_le_lintegral_enorm f
  have hholder := ENNReal.lintegral_mul_le_Lp_mul_Lq (P x) Real.HolderConjugate.two_two
    hf.enorm.aemeasurable aemeasurable_const (g := fun _ ↦ (1 : ℝ≥0∞))
  simp only [ENNReal.one_rpow, lintegral_const, measure_univ, one_div] at hholder
  have h2 : ∫⁻ y, ‖f y‖ₑ ∂(P x) ≤ (∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P x)) ^ (2 : ℝ)⁻¹ := by
    simpa using hholder
  calc ‖markovBochnerFun P f x‖ₑ ^ (2 : ℝ)
      ≤ ((∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P x)) ^ (2 : ℝ)⁻¹) ^ (2 : ℝ) :=
        ENNReal.rpow_le_rpow (h1.trans h2) zero_le_two
    _ = ∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P x) := by
        rw [← ENNReal.rpow_mul, inv_mul_cancel₀ two_ne_zero, ENNReal.rpow_one]

private lemma lintegral_enorm_sq_markovBochnerFun_le (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} (hπ : P.Invariant π)
    {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H] {f : X → H} (hf : StronglyMeasurable f) :
    ∫⁻ x, ‖markovBochnerFun P f x‖ₑ ^ (2 : ℝ) ∂π ≤ ∫⁻ x, ‖f x‖ₑ ^ (2 : ℝ) ∂π := by
  calc ∫⁻ x, ‖markovBochnerFun P f x‖ₑ ^ (2 : ℝ) ∂π
      ≤ ∫⁻ x, ∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P x) ∂π :=
        lintegral_mono (enorm_markovBochnerFun_sq_le P f hf)
    _ = ∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P ∘ₘ π) :=
        (Measure.lintegral_bind P.aemeasurable (hf.enorm.pow_const (2 : ℝ)).aemeasurable).symm
    _ = ∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂π := by rw [hπ.def]

lemma memLp_markovBochnerFun_of_lp (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} (hπ : P.Invariant π)
    {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H] (f : Lp H 2 π) :
    MemLp (markovBochnerFun P f) 2 π ∧
      eLpNorm (markovBochnerFun P f) 2 π ≤ eLpNorm f 2 π := by
  have hsm : StronglyMeasurable (markovBochnerFun P f) :=
    (Lp.stronglyMeasurable f).markovBochnerFun
  have hle : eLpNorm (markovBochnerFun P f) 2 π ≤ eLpNorm f 2 π := by
    rw [eLpNorm_eq_eLpNorm' two_ne_zero ENNReal.ofNat_ne_top (f := markovBochnerFun P f),
      eLpNorm_eq_eLpNorm' two_ne_zero ENNReal.ofNat_ne_top (f := f),
      eLpNorm', eLpNorm']
    simp only [ENNReal.toReal_ofNat, one_div]
    exact ENNReal.rpow_le_rpow
      (lintegral_enorm_sq_markovBochnerFun_le P hπ (Lp.stronglyMeasurable f)) (by positivity)
  exact ⟨⟨hsm.aestronglyMeasurable, hle.trans_lt (Lp.eLpNorm_lt_top f)⟩, hle⟩

private lemma ae_integrable_kernel_of_lp (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} (hπ : P.Invariant π)
    {H : Type*} [NormedAddCommGroup H] (f : Lp H 2 π) :
    ∀ᵐ x ∂π, Integrable f (P x) := by
  have hf_sm : StronglyMeasurable f := Lp.stronglyMeasurable f
  have hsq_lt : ∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂π < ∞ := by
    have hlt := Lp.eLpNorm_lt_top f
    rw [eLpNorm_eq_eLpNorm' two_ne_zero ENNReal.ofNat_ne_top (f := f),
      eLpNorm'] at hlt
    simp only [ENNReal.toReal_ofNat, one_div] at hlt
    have hpow := ENNReal.rpow_lt_top_of_nonneg zero_le_two hlt.ne
    rwa [← ENNReal.rpow_mul, inv_mul_cancel₀ two_ne_zero, ENNReal.rpow_one] at hpow
  have hbind : ∫⁻ x, (∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P x)) ∂π < ∞ := by
    rw [← Measure.lintegral_bind P.aemeasurable (hf_sm.enorm.pow_const (2 : ℝ)).aemeasurable,
      hπ.def]
    exact hsq_lt
  filter_upwards [ae_lt_top (hf_sm.enorm.pow_const (2 : ℝ)).lintegral_kernel hbind.ne] with x hx
  refine ⟨hf_sm.aestronglyMeasurable, ?_⟩
  rw [hasFiniteIntegral_iff_enorm]
  have hholder := ENNReal.lintegral_mul_le_Lp_mul_Lq (P x) Real.HolderConjugate.two_two
    hf_sm.enorm.aemeasurable aemeasurable_const (g := fun _ ↦ (1 : ℝ≥0∞))
  have h2 : ∫⁻ y, ‖f y‖ₑ ∂(P x) ≤ (∫⁻ y, ‖f y‖ₑ ^ (2 : ℝ) ∂(P x)) ^ (2 : ℝ)⁻¹ := by
    simpa [one_div] using hholder
  have hpos : (0 : ℝ) ≤ (2 : ℝ)⁻¹ := by positivity
  exact h2.trans_lt (ENNReal.rpow_lt_top_of_nonneg hpos hx.ne)

private lemma markovBochnerFun_congr_ae (P : Kernel X X) {π : Measure X} (hπ : P.Invariant π)
    {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H] {f g : X → H} (hfg : f =ᵐ[π] g) :
    markovBochnerFun P f =ᵐ[π] markovBochnerFun P g := by
  have hcomp : f =ᵐ[P ∘ₘ π] g := by rwa [hπ.def]
  filter_upwards [Measure.ae_ae_of_ae_comp hcomp] with x hx using integral_congr_ae hx

/-- The contractive Bochner $L^2(\pi; H)$ Markov operator `f ↦ (x ↦ ∫ y, f y ∂(P x))` induced by a
Markov kernel `P` preserving `π`. -/
def markovBochnerL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H] :
    Lp H 2 π →L[ℝ] Lp H 2 π :=
  LinearMap.mkContinuous
    { toFun := fun f ↦ (memLp_markovBochnerFun_of_lp P hπ f).1.toLp (markovBochnerFun P f)
      map_add' := fun f g ↦ by
        ext1
        filter_upwards [MemLp.coeFn_toLp (memLp_markovBochnerFun_of_lp P hπ (f + g)).1,
          Lp.coeFn_add ((memLp_markovBochnerFun_of_lp P hπ f).1.toLp _)
            ((memLp_markovBochnerFun_of_lp P hπ g).1.toLp _),
          MemLp.coeFn_toLp (memLp_markovBochnerFun_of_lp P hπ f).1,
          MemLp.coeFn_toLp (memLp_markovBochnerFun_of_lp P hπ g).1,
          markovBochnerFun_congr_ae P hπ (Lp.coeFn_add f g),
          ae_integrable_kernel_of_lp P hπ f,
          ae_integrable_kernel_of_lp P hπ g] with x h1 h2 h3 h4 h5 hintf hintg
        rw [h1, h5, h2, Pi.add_apply, h3, h4, markovBochnerFun_apply, markovBochnerFun_apply,
          markovBochnerFun_apply, ← integral_add hintf hintg]; rfl
      map_smul' := fun c f ↦ by
        dsimp only [RingHom.id_apply]
        ext1
        filter_upwards [MemLp.coeFn_toLp (memLp_markovBochnerFun_of_lp P hπ (c • f)).1,
          Lp.coeFn_smul c ((memLp_markovBochnerFun_of_lp P hπ f).1.toLp _),
          MemLp.coeFn_toLp (memLp_markovBochnerFun_of_lp P hπ f).1,
          markovBochnerFun_congr_ae P hπ (Lp.coeFn_smul c f)] with x h1 h2 h3 h4
        rw [h1, h4, h2, Pi.smul_apply, h3, markovBochnerFun_apply, markovBochnerFun_apply]
        exact integral_smul c f }
    1
    (fun f ↦ by
      dsimp only [LinearMap.coe_mk, AddHom.coe_mk]
      rw [one_mul, Lp.norm_toLp, Lp.norm_def]
      exact ENNReal.toReal_mono (Lp.eLpNorm_ne_top f) (memLp_markovBochnerFun_of_lp P hπ f).2)

/-- The scalar $L^2(\pi)$ Markov operator `f ↦ (x ↦ ∫ y, f y ∂(P x))` induced by a Markov kernel
`P` preserving `π`. -/
def markovL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} (hπ : P.Invariant π) :
    Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
  markovBochnerL2Op P hπ ℝ

theorem markovL2Op_def (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} (hπ : P.Invariant π) :
    markovL2Op P hπ = markovBochnerL2Op P hπ ℝ := rfl

/-- Almost-everywhere pointwise formula for `markovBochnerL2Op`. -/
theorem coeFn_markovBochnerL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    (hπ : P.Invariant π) (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    (f : Lp H 2 π) :
    (markovBochnerL2Op P hπ H f : X → H) =ᵐ[π] markovBochnerFun P f :=
  MemLp.coeFn_toLp (memLp_markovBochnerFun_of_lp P hπ f).1

/-- Almost-everywhere pointwise formula for `markovL2Op`. -/
theorem coeFn_markovL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} (hπ : P.Invariant π)
    (f : Lp ℝ 2 π) :
    (markovL2Op P hπ f : X → ℝ) =ᵐ[π] markovBochnerFun P f :=
  coeFn_markovBochnerL2Op P hπ ℝ f

/-- The Bochner $L^2(\pi; H)$ Markov operator is non-expansive
(`‖markovBochnerL2Op P hπ H‖ ≤ 1`). -/
theorem norm_markovBochnerL2Op_le_one (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    (hπ : P.Invariant π) (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H] :
    ‖markovBochnerL2Op P hπ H‖ ≤ 1 :=
  LinearMap.mkContinuous_norm_le _ zero_le_one _

/-- The scalar $L^2(\pi)$ Markov operator is non-expansive (`‖markovL2Op P hπ‖ ≤ 1`). -/
theorem norm_markovL2Op_le_one (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    (hπ : P.Invariant π) :
    ‖markovL2Op P hπ‖ ≤ 1 :=
  norm_markovBochnerL2Op_le_one P hπ ℝ

@[simp, grind =]
theorem markovBochnerL2Op_const (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    [CompleteSpace H] (c : H) :
    markovBochnerL2Op P hπ H (Lp.const 2 π c) = Lp.const 2 π c := by
  ext1
  refine (coeFn_markovBochnerL2Op P hπ H (Lp.const 2 π c)).trans ?_
  refine (markovBochnerFun_congr_ae P hπ (Lp.coeFn_const 2 π c)).trans ?_
  rw [markovBochnerFun_fun_const]
  exact (Lp.coeFn_const 2 π c).symm

@[simp, grind =]
theorem markovL2Op_const (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsFiniteMeasure π]
    (hπ : P.Invariant π) (c : ℝ) :
    markovL2Op P hπ (Lp.const 2 π c) = Lp.const 2 π c :=
  markovBochnerL2Op_const P hπ ℝ c

/-- On a probability space `(X, π)`, the scalar $L^2(\pi)$ Markov operator has operator norm `1`. -/
@[simp, grind =]
theorem norm_markovL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsProbabilityMeasure π] (hπ : P.Invariant π) :
    ‖markovL2Op P hπ‖ = 1 := by
  refine le_antisymm (norm_markovL2Op_le_one P hπ) ?_
  have h1 : ‖Lp.const 2 π (1 : ℝ)‖ = 1 := by
    rw [Lp.norm_const' (2 : ℝ≥0∞) π (1 : ℝ) two_ne_zero ENNReal.ofNat_ne_top]
    simp [probReal_univ]
  have hle := (markovL2Op P hπ).le_opNorm (Lp.const 2 π (1 : ℝ))
  rwa [markovL2Op_const, h1, mul_one] at hle

@[simp, grind =]
theorem markovBochnerL2Op_id (π : Measure X) (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    [CompleteSpace H] :
    markovBochnerL2Op (Kernel.id : Kernel X X) Measure.id_comp H =
      ContinuousLinearMap.id ℝ (Lp H 2 π) := by
  ext1 f; ext1
  filter_upwards [coeFn_markovBochnerL2Op (Kernel.id : Kernel X X) Measure.id_comp H f] with x hx
  rw [hx, ContinuousLinearMap.id_apply, markovBochnerFun_apply, Kernel.id_apply,
    integral_dirac' f x (Lp.stronglyMeasurable f)]

/-- Contravariant composition law on $L^2(\pi; H)$:
`markovBochnerL2Op (Q ∘ₖ P) (hQ.comp hP) H = markovBochnerL2Op P hP H ∘L markovBochnerL2Op Q hQ H`.
-/
theorem markovBochnerL2Op_comp (Q P : Kernel X X) [IsMarkovKernel Q] [IsMarkovKernel P]
    {π : Measure X} (hQ : Q.Invariant π) (hP : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H] :
    markovBochnerL2Op (Q ∘ₖ P) (hQ.comp hP) H =
      markovBochnerL2Op P hP H ∘L markovBochnerL2Op Q hQ H := by
  refine ContinuousLinearMap.ext fun f ↦ ?_
  refine Lp.induction (p := 2) ENNReal.ofNat_ne_top
    (motive := fun g ↦ markovBochnerL2Op (Q ∘ₖ P) (hQ.comp hP) H g =
      (markovBochnerL2Op P hP H ∘L markovBochnerL2Op Q hQ H) g) ?_ ?_ ?_ f
  · intro c s hs hπs
    ext1
    have hsm : StronglyMeasurable (s.indicator fun _ : X ↦ c) :=
      stronglyMeasurable_const.indicator hs
    have hbdd : ∃ C, ∀ x, ‖(s.indicator fun _ : X ↦ c) x‖ ≤ C :=
      ⟨‖c‖, fun x ↦ norm_indicator_le_norm_self (fun _ ↦ c) x⟩
    have hc_coe : (Lp.simpleFunc.indicatorConst 2 hs hπs.ne c : Lp H 2 π) =ᵐ[π]
        s.indicator (fun _ ↦ c) := by
      simpa using indicatorConstLp_coeFn (p := 2) (hs := hs) (hμs := hπs.ne) (c := c)
    have hLHS := (coeFn_markovBochnerL2Op (Q ∘ₖ P) (hQ.comp hP) H _).trans
      (markovBochnerFun_congr_ae (Q ∘ₖ P) (hQ.comp hP) hc_coe)
    have hQ_coe := (coeFn_markovBochnerL2Op Q hQ H _).trans (markovBochnerFun_congr_ae Q hQ hc_coe)
    have hRHS := (coeFn_markovBochnerL2Op P hP H _).trans (markovBochnerFun_congr_ae P hP hQ_coe)
    exact hLHS.trans ((EventuallyEq.of_eq (markovBochnerFun_comp Q P hsm hbdd)).trans hRHS.symm)
  · intro g₁ g₂ _ _ _ ih₁ ih₂; rw [map_add, map_add, ih₁, ih₂]
  · exact isClosed_eq (markovBochnerL2Op (Q ∘ₖ P) (hQ.comp hP) H).continuous
      (markovBochnerL2Op P hP H ∘L markovBochnerL2Op Q hQ H).continuous

/-- Power law for the Bochner $L^2(\pi; H)$ Markov operator:
`(markovBochnerL2Op P hπ H) ^ n = markovBochnerL2Op (P ^ n) (hπ.pow n) H`. -/
theorem markovBochnerL2Op_pow (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    (hπ : P.Invariant π) (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H] [CompleteSpace H]
    (n : ℕ) :
    (markovBochnerL2Op P hπ H) ^ n = markovBochnerL2Op (P ^ n) (hπ.pow n) H := by
  induction n with
  | zero => simp [Kernel.one_def, ContinuousLinearMap.one_def]
  | succ n ih =>
    have hpow : P ^ (n + 1) = (P ^ n) ∘ₖ P := by rw [pow_succ]; rfl
    have hmul : (markovBochnerL2Op P hπ H) ^ (n + 1) =
        markovBochnerL2Op P hπ H ∘L (markovBochnerL2Op P hπ H) ^ n := by rw [pow_succ']; rfl
    rw [hmul, ih, ← markovBochnerL2Op_comp (P ^ n) P (hπ.pow n) hπ H]
    simp_rw [← hpow]

/-- Power law for the scalar $L^2(\pi)$ Markov operator. -/
theorem markovL2Op_pow (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} (hπ : P.Invariant π)
    (n : ℕ) :
    (markovL2Op P hπ) ^ n = markovL2Op (P ^ n) (hπ.pow n) :=
  markovBochnerL2Op_pow P hπ ℝ n

/-- Stationarity of the Bochner integral under `markovBochnerL2Op`: for a finite `P`-invariant
measure `π`, `∫ x, (markovBochnerL2Op P hπ H f) x ∂π = ∫ x, f x ∂π`. -/
theorem integral_markovBochnerL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    (f : Lp H 2 π) :
    ∫ x, (markovBochnerL2Op P hπ H f : X → H) x ∂π = ∫ x, (f : X → H) x ∂π := by
  have hint_comp : Integrable f ((P ∘ₖ Kernel.const Unit π) ()) := by
    rw [← Measure.comp_eq_comp_const_apply, hπ.def]; exact (Lp.memLp f).integrable one_le_two
  calc ∫ x, (markovBochnerL2Op P hπ H f : X → H) x ∂π
      = ∫ x, ∫ y, f y ∂(P x) ∂π := integral_congr_ae (coeFn_markovBochnerL2Op P hπ H f)
    _ = ∫ z, f z ∂((P ∘ₖ Kernel.const Unit π) ()) := (Kernel.integral_comp hint_comp).symm
    _ = ∫ x, f x ∂π := by rw [← Measure.comp_eq_comp_const_apply, hπ.def]

/-- Stationarity of the scalar integral under `markovL2Op`. -/
theorem integral_markovL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) (f : Lp ℝ 2 π) :
    ∫ x, (markovL2Op P hπ f : X → ℝ) x ∂π = ∫ x, (f : X → ℝ) x ∂π :=
  integral_markovBochnerL2Op P hπ ℝ f

private lemma inner_indicatorConstLp_markovL2Op_indicatorConstLp
    (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} (hπ : P.Invariant π)
    {A B : Set X} (hA : MeasurableSet A) (hB : MeasurableSet B) (hπA : π A ≠ ∞) (hπB : π B ≠ ∞) :
    ⟪indicatorConstLp 2 hA hπA (1 : ℝ),
      markovL2Op P hπ (indicatorConstLp 2 hB hπB (1 : ℝ))⟫_ℝ =
      (∫⁻ x in A, P x B ∂π).toReal := by
  rw [L2.inner_indicatorConstLp_one hA hπA]
  have hB_coe : (indicatorConstLp 2 hB hπB (1 : ℝ) : X → ℝ) =ᵐ[π] B.indicator (fun _ ↦ (1 : ℝ)) :=
    indicatorConstLp_coeFn
  have hTB : (markovL2Op P hπ (indicatorConstLp 2 hB hπB (1 : ℝ)) : X → ℝ) =ᵐ[π]
      fun x ↦ (P x B).toReal := by
    refine (coeFn_markovL2Op P hπ _).trans
      ((markovBochnerFun_congr_ae P hπ hB_coe).trans (ae_of_all π fun x ↦ ?_))
    rw [markovBochnerFun_apply, integral_indicator_const _ hB, Measure.real, smul_eq_mul, mul_one]
  rw [setIntegral_congr_ae hA (hTB.mono fun x hx _ ↦ hx),
    integral_toReal (P.measurable_coe hB).aemeasurable (ae_of_all _ fun x ↦ measure_lt_top (P x) B)]

private lemma indicatorConst_eq_smul_one {π : Measure X} {s : Set X} (hs : MeasurableSet s)
    (hπs : π s ≠ ∞) (c : ℝ) :
    (Lp.simpleFunc.indicatorConst 2 hs hπs c : Lp ℝ 2 π) =
      c • indicatorConstLp 2 hs hπs (1 : ℝ) := by
  ext1
  filter_upwards [indicatorConstLp_coeFn (p := 2) (hs := hs) (hμs := hπs) (c := c),
    Lp.coeFn_smul c (indicatorConstLp 2 hs hπs (1 : ℝ)),
    indicatorConstLp_coeFn (p := 2) (hs := hs) (hμs := hπs) (c := (1 : ℝ))] with x h1 h2 h3
  have h1' : (Lp.simpleFunc.indicatorConst 2 hs hπs c : Lp ℝ 2 π) x =
      s.indicator (fun _ ↦ c) x := h1
  rw [h1', h2, Pi.smul_apply, h3]
  by_cases hx : x ∈ s <;> simp [hx]

/-- Detailed balance (`P.IsReversible π`) implies self-adjointness of `markovL2Op P hrev.invariant`
on $L^2(\pi)$. -/
theorem isSelfAdjoint_markovL2Op_of_isReversible {P : Kernel X X} [IsMarkovKernel P]
    {π : Measure X} (hrev : P.IsReversible π) :
    IsSelfAdjoint (markovL2Op P hrev.invariant) := by
  set T := markovL2Op P hrev.invariant
  rw [ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric]
  intro f g
  refine Lp.induction (p := 2) ENNReal.ofNat_ne_top
    (motive := fun u ↦ ⟪T u, g⟫_ℝ = ⟪u, T g⟫_ℝ) ?_ ?_ ?_ f
  · intro cA A hA hπA
    rw [indicatorConst_eq_smul_one hA hπA.ne cA, map_smul, real_inner_smul_left,
      real_inner_smul_left]
    congr 1
    refine Lp.induction (p := 2) ENNReal.ofNat_ne_top
      (motive := fun v ↦
        ⟪T (indicatorConstLp 2 hA hπA.ne (1 : ℝ)), v⟫_ℝ =
          ⟪indicatorConstLp 2 hA hπA.ne (1 : ℝ), T v⟫_ℝ) ?_ ?_ ?_ g
    · intro cB B hB hπB
      rw [indicatorConst_eq_smul_one hB hπB.ne cB, map_smul, real_inner_smul_right,
        real_inner_smul_right]
      congr 1
      rw [real_inner_comm,
        inner_indicatorConstLp_markovL2Op_indicatorConstLp P hrev.invariant hB hA hπB.ne hπA.ne,
        inner_indicatorConstLp_markovL2Op_indicatorConstLp P hrev.invariant hA hB hπA.ne hπB.ne,
        hrev hB hA]
    · intro _ _ _ _ _ ih₁ ih₂; rw [map_add, inner_add_right, inner_add_right, ih₁, ih₂]
    · exact isClosed_eq (continuous_const.inner continuous_id) (continuous_const.inner T.continuous)
  · intro _ _ _ _ _ ih₁ ih₂; rw [map_add, inner_add_left, inner_add_left, ih₁, ih₂]
  · exact isClosed_eq (T.continuous.inner continuous_const) (continuous_id.inner continuous_const)

/-- Operator characterization of Markov reversibility: for a finite `P`-invariant measure `π`, `P`
is `π`-reversible if and only if `markovL2Op P hπ` is self-adjoint on $L^2(\pi)$. -/
theorem isReversible_iff_isSelfAdjoint_markovL2Op (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} [IsFiniteMeasure π] (hπ : P.Invariant π) :
    P.IsReversible π ↔ IsSelfAdjoint (markovL2Op P hπ) := by
  refine ⟨isSelfAdjoint_markovL2Op_of_isReversible, fun hsa A B hA hB ↦ ?_⟩
  have hsymm := ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric.mp hsa
  have hπA : π A ≠ ∞ := measure_ne_top π A
  have hπB : π B ≠ ∞ := measure_ne_top π B
  have heq := hsymm (indicatorConstLp 2 hA hπA (1 : ℝ)) (indicatorConstLp 2 hB hπB (1 : ℝ))
  simp only [ContinuousLinearMap.coe_coe] at heq
  rw [real_inner_comm (indicatorConstLp 2 hB hπB (1 : ℝ)) (markovL2Op P hπ _),
    inner_indicatorConstLp_markovL2Op_indicatorConstLp P hπ hB hA hπB hπA,
    inner_indicatorConstLp_markovL2Op_indicatorConstLp P hπ hA hB hπA hπB] at heq
  have hfin : ∀ (S T : Set X), π S ≠ ∞ → ∫⁻ x in S, P x T ∂π ≠ ∞ := fun S T hS ↦
    ne_top_of_le_ne_top hS ((lintegral_mono fun _ ↦ prob_le_one).trans_eq (by simp))
  exact (ENNReal.toReal_eq_toReal_iff' (hfin A B hπA) (hfin B A hπB)).mp heq.symm

end MarkovL2Op

/-! ### 3. Stationary mean projection and centered $L^2$ subspaces -/

section CenteredSubspaces

variable {X : Type*} [MeasurableSpace X]

/-- Continuous linear Bochner integral functional `f ↦ ∫ x, f x ∂π` on `Lp H 2 π` for a finite
measure `π`. -/
def bochnerIntegralL2 (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    (π : Measure X) [IsFiniteMeasure π] :
    Lp H 2 π →L[ℝ] H :=
  LinearMap.mkContinuous
    { toFun := fun f ↦ ∫ x, (f : X → H) x ∂π
      map_add' := fun f g ↦
        (integral_congr_ae (Lp.coeFn_add f g)).trans
          (integral_add ((Lp.memLp f).integrable one_le_two) ((Lp.memLp g).integrable one_le_two))
      map_smul' := fun c f ↦ by
        dsimp only [RingHom.id_apply]
        exact (integral_congr_ae (Lp.coeFn_smul c f)).trans (integral_smul c (f : X → H)) }
    (π.real Set.univ ^ (2 : ℝ)⁻¹)
    (fun f ↦ by
      have hf_sm : StronglyMeasurable f := Lp.stronglyMeasurable f
      have h1 : ‖∫ x, (f : X → H) x ∂π‖ₑ ≤ ∫⁻ x, ‖f x‖ₑ ∂π := enorm_integral_le_lintegral_enorm f
      have hholder := ENNReal.lintegral_mul_le_Lp_mul_Lq π Real.HolderConjugate.two_two
        hf_sm.enorm.aemeasurable aemeasurable_const (g := fun _ ↦ (1 : ℝ≥0∞))
      simp only [ENNReal.one_rpow, lintegral_const, one_div] at hholder
      have h2 : ∫⁻ x, ‖f x‖ₑ ∂π ≤
          (∫⁻ x, ‖f x‖ₑ ^ (2 : ℝ) ∂π) ^ (2 : ℝ)⁻¹ * (π Set.univ) ^ (2 : ℝ)⁻¹ := by
        simpa using hholder
      have hle : ‖∫ x, (f : X → H) x ∂π‖ₑ ≤ (π Set.univ) ^ (2 : ℝ)⁻¹ * eLpNorm f 2 π := by
        rw [eLpNorm_eq_eLpNorm' two_ne_zero ENNReal.ofNat_ne_top (f := f),
          eLpNorm']
        simp only [ENNReal.toReal_ofNat, one_div]
        exact h1.trans (h2.trans_eq (mul_comm _ _))
      have hfin : (π Set.univ) ^ (2 : ℝ)⁻¹ * eLpNorm f 2 π ≠ ∞ :=
        ENNReal.mul_ne_top (ENNReal.rpow_ne_top_of_nonneg (by positivity) (measure_ne_top π _))
          (Lp.eLpNorm_ne_top f)
      have hreal := ENNReal.toReal_mono hfin hle
      rwa [toReal_enorm, ENNReal.toReal_mul, ← ENNReal.toReal_rpow, ← Measure.real,
        ← Lp.norm_def] at hreal)

/-- The closed `π`-centered Bochner subspace `L_0^2(π; H) = {f ∈ Lp H 2 π | ∫ x, f x ∂π = 0}`. -/
def centeredBochnerL2 (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    (π : Measure X) [IsFiniteMeasure π] : Submodule ℝ (Lp H 2 π) :=
  LinearMap.ker (bochnerIntegralL2 H π : Lp H 2 π →ₗ[ℝ] H)

@[simp, grind =]
theorem mem_centeredBochnerL2_iff {H : Type*} [NormedAddCommGroup H] [NormedSpace ℝ H]
    {π : Measure X} [IsFiniteMeasure π] {f : Lp H 2 π} :
    f ∈ centeredBochnerL2 H π ↔ ∫ x, (f : X → H) x ∂π = 0 := Iff.rfl

/-- `centeredBochnerL2 H π` is a closed linear subspace of `Lp H 2 π`. -/
theorem isClosed_centeredBochnerL2 (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    (π : Measure X) [IsFiniteMeasure π] :
    IsClosed (centeredBochnerL2 H π : Set (Lp H 2 π)) :=
  ContinuousLinearMap.isClosed_ker (bochnerIntegralL2 H π)

/-- The centered Bochner subspace `centeredBochnerL2 H π` is complete whenever `H` is complete. -/
instance instCompleteSpaceCenteredBochnerL2 (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    [CompleteSpace H] (π : Measure X) [IsFiniteMeasure π] :
    CompleteSpace (centeredBochnerL2 H π) :=
  (isClosed_centeredBochnerL2 H π).completeSpace_coe

/-- The closed `π`-centered scalar subspace `L_0^2(π) = {f ∈ Lp ℝ 2 π | ∫ x, f x ∂π = 0}`. -/
def centeredL2 (π : Measure X) [IsFiniteMeasure π] : Submodule ℝ (Lp ℝ 2 π) :=
  centeredBochnerL2 ℝ π

theorem centeredL2_def (π : Measure X) [IsFiniteMeasure π] :
    centeredL2 π = centeredBochnerL2 ℝ π := rfl

@[simp, grind =]
theorem mem_centeredL2_iff {π : Measure X} [IsFiniteMeasure π] {f : Lp ℝ 2 π} :
    f ∈ centeredL2 π ↔ ∫ x, (f : X → ℝ) x ∂π = 0 := Iff.rfl

/-- The stationary mean projection `Π_π : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π` sending `g` to the constant
function `Lp.const 2 π (∫ x, g x ∂π)`. -/
def meanProjL2 (π : Measure X) [IsProbabilityMeasure π] : Lp ℝ 2 π →L[ℝ] Lp ℝ 2 π :=
  LinearMap.mkContinuous
    { toFun := fun g ↦ Lp.const 2 π (∫ x, (g : X → ℝ) x ∂π)
      map_add' := fun f g ↦ by
        change Lp.const 2 π (bochnerIntegralL2 ℝ π (f + g)) =
          Lp.const 2 π (bochnerIntegralL2 ℝ π f) + Lp.const 2 π (bochnerIntegralL2 ℝ π g)
        rw [map_add, map_add]
      map_smul' := fun c g ↦ by
        dsimp only [RingHom.id_apply]
        change Lp.const 2 π (bochnerIntegralL2 ℝ π (c • g)) = _
        rw [map_smul]; rfl }
    1
    (fun g ↦ by
      rw [one_mul]
      refine (Lp.norm_const_le 2 π _).trans ?_
      simp only [probReal_univ, Real.one_rpow, mul_one]
      have hnorm : ‖bochnerIntegralL2 ℝ π‖ ≤ 1 :=
        (LinearMap.mkContinuous_norm_le _ (by positivity) _).trans_eq (by simp [probReal_univ])
      exact ((bochnerIntegralL2 ℝ π).le_opNorm g).trans
        (mul_le_of_le_one_left (norm_nonneg _) hnorm))

@[simp, grind =]
theorem meanProjL2_apply (π : Measure X) [IsProbabilityMeasure π] (g : Lp ℝ 2 π) :
    meanProjL2 π g = Lp.const 2 π (∫ x, (g : X → ℝ) x ∂π) := rfl

theorem coeFn_meanProjL2 (π : Measure X) [IsProbabilityMeasure π] (g : Lp ℝ 2 π) :
    (meanProjL2 π g : X → ℝ) =ᵐ[π] Function.const X (∫ x, (g : X → ℝ) x ∂π) :=
  Lp.coeFn_const 2 π (∫ x, (g : X → ℝ) x ∂π)

@[grind =]
theorem meanProjL2_const (π : Measure X) [IsProbabilityMeasure π] (c : ℝ) :
    meanProjL2 π (Lp.const 2 π c) = Lp.const 2 π c := by
  rw [meanProjL2_apply, integral_congr_ae (Lp.coeFn_const 2 π c)]
  simp [probReal_univ]

/-- `meanProjL2 π` is idempotent (`Π_π ∘L Π_π = Π_π`). -/
@[simp, grind =]
theorem meanProjL2_comp_self (π : Measure X) [IsProbabilityMeasure π] :
    meanProjL2 π ∘L meanProjL2 π = meanProjL2 π := by
  ext1 g; simp

@[grind =]
theorem meanProjL2_idem (π : Measure X) [IsProbabilityMeasure π] (g : Lp ℝ 2 π) :
    meanProjL2 π (meanProjL2 π g) = meanProjL2 π g := by simp

/-- `meanProjL2 π` is self-adjoint on $L^2(\pi)$. -/
theorem isSelfAdjoint_meanProjL2 (π : Measure X) [IsProbabilityMeasure π] :
    IsSelfAdjoint (meanProjL2 π) := by
  rw [ContinuousLinearMap.isSelfAdjoint_iff_isSymmetric]
  have hpair : ∀ u v : Lp ℝ 2 π,
      ⟪meanProjL2 π u, v⟫_ℝ = (∫ x, (u : X → ℝ) x ∂π) * (∫ x, (v : X → ℝ) x ∂π) := fun u v ↦ by
    rw [L2.inner_def]
    have hcongr : (fun x ↦ ⟪(meanProjL2 π u : X → ℝ) x, (v : X → ℝ) x⟫_ℝ) =ᵐ[π]
        fun x ↦ (∫ y, (u : X → ℝ) y ∂π) * (v : X → ℝ) x := by
      filter_upwards [coeFn_meanProjL2 π u] with x hx
      rw [hx]; simp [mul_comm]
    rw [integral_congr_ae hcongr, integral_const_mul]
  intro f g
  simp only [ContinuousLinearMap.coe_coe]
  rw [hpair f g, real_inner_comm (meanProjL2 π g) f, hpair g f, mul_comm]

/-- The kernel of `meanProjL2 π` is `centeredL2 π`. -/
@[simp, grind =]
theorem ker_meanProjL2 (π : Measure X) [IsProbabilityMeasure π] :
    LinearMap.ker (meanProjL2 π : Lp ℝ 2 π →ₗ[ℝ] Lp ℝ 2 π) = centeredL2 π := by
  ext g
  simp only [LinearMap.mem_ker, ContinuousLinearMap.coe_coe, meanProjL2_apply, mem_centeredL2_iff]
  refine ⟨fun h ↦ ?_, fun h ↦ by simp [h]⟩
  have hn := congrArg norm h
  rw [Lp.norm_const' (2 : ℝ≥0∞) π _ two_ne_zero ENNReal.ofNat_ne_top, norm_zero] at hn
  simpa [probReal_univ] using hn

theorem meanProjL2_eq_zero_iff {π : Measure X} [IsProbabilityMeasure π] {g : Lp ℝ 2 π} :
    meanProjL2 π g = 0 ↔ g ∈ centeredL2 π := by
  rw [← ker_meanProjL2 π]; rfl

theorem sub_meanProjL2_mem_centeredL2 (π : Measure X) [IsProbabilityMeasure π] (g : Lp ℝ 2 π) :
    g - meanProjL2 π g ∈ centeredL2 π := by
  rw [← meanProjL2_eq_zero_iff, map_sub, meanProjL2_idem, sub_self]

/-- Every constant function in `Lp ℝ 2 π` is orthogonal to `centeredL2 π`. -/
theorem inner_const_of_mem_centeredL2 {π : Measure X} [IsProbabilityMeasure π] (c : ℝ)
    {f : Lp ℝ 2 π} (hf : f ∈ centeredL2 π) :
    ⟪Lp.const 2 π c, f⟫_ℝ = 0 := by
  rw [L2.inner_def]
  have hcongr : (fun x ↦ ⟪(Lp.const 2 π c : X → ℝ) x, (f : X → ℝ) x⟫_ℝ) =ᵐ[π]
      fun x ↦ c * (f : X → ℝ) x := by
    filter_upwards [Lp.coeFn_const 2 π c] with x hx
    rw [hx]; simp [mul_comm]
  rw [integral_congr_ae hcongr, integral_const_mul, mem_centeredL2_iff.mp hf, mul_zero]

/-- `meanProjL2 π f` and `g - meanProjL2 π g` are orthogonal in $L^2(\pi)$. -/
theorem inner_meanProjL2_sub_self (π : Measure X) [IsProbabilityMeasure π] (f g : Lp ℝ 2 π) :
    ⟪meanProjL2 π f, g - meanProjL2 π g⟫_ℝ = 0 :=
  inner_const_of_mem_centeredL2 _ (sub_meanProjL2_mem_centeredL2 π g)

/-- Pythagorean decomposition `‖g‖² = ‖Π_π g‖² + ‖g - Π_π g‖²` in $L^2(\pi)$. -/
theorem norm_sq_eq_norm_sq_meanProjL2_add_sub (π : Measure X) [IsProbabilityMeasure π]
    (g : Lp ℝ 2 π) :
    ‖g‖ ^ 2 = ‖meanProjL2 π g‖ ^ 2 + ‖g - meanProjL2 π g‖ ^ 2 := by
  conv_lhs => rw [← add_sub_cancel (meanProjL2 π g) g]
  rw [norm_add_sq_real, inner_meanProjL2_sub_self]; ring

theorem norm_sub_meanProjL2_le (π : Measure X) [IsProbabilityMeasure π] (g : Lp ℝ 2 π) :
    ‖g - meanProjL2 π g‖ ≤ ‖g‖ := by
  have h := norm_sq_eq_norm_sq_meanProjL2_add_sub π g
  nlinarith [sq_nonneg ‖meanProjL2 π g‖, norm_nonneg (g - meanProjL2 π g), norm_nonneg g]

/-- Stationarity intertwining `Π_π ∘L T_P = Π_π`. -/
@[simp, grind =]
theorem meanProjL2_comp_markovL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsProbabilityMeasure π] (hπ : P.Invariant π) :
    meanProjL2 π ∘L markovL2Op P hπ = meanProjL2 π := by
  ext1 g; simp [integral_markovL2Op P hπ g]

/-- Constant-preservation intertwining `T_P ∘L Π_π = Π_π`. -/
@[simp, grind =]
theorem markovL2Op_comp_meanProjL2 (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsProbabilityMeasure π] (hπ : P.Invariant π) :
    markovL2Op P hπ ∘L meanProjL2 π = meanProjL2 π := by
  ext1 g; simp

/-- `markovBochnerL2Op P hπ H` leaves the centered subspace `centeredBochnerL2 H π` invariant. -/
theorem markovBochnerL2Op_mem_centeredBochnerL2 (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} [IsFiniteMeasure π] (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    {f : Lp H 2 π} (hf : f ∈ centeredBochnerL2 H π) :
    markovBochnerL2Op P hπ H f ∈ centeredBochnerL2 H π := by
  rw [mem_centeredBochnerL2_iff, integral_markovBochnerL2Op P hπ H f]
  exact mem_centeredBochnerL2_iff.mp hf

/-- Restriction of `markovBochnerL2Op P hπ H` to `centeredBochnerL2 H π`. -/
def centeredMarkovBochnerL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H] :
    centeredBochnerL2 H π →L[ℝ] centeredBochnerL2 H π :=
  ((markovBochnerL2Op P hπ H).comp (centeredBochnerL2 H π).subtypeL).codRestrict
    (centeredBochnerL2 H π) fun f ↦ markovBochnerL2Op_mem_centeredBochnerL2 P hπ H f.2

/-- Restriction of `markovL2Op P hπ` to `centeredL2 π`. -/
def centeredMarkovL2Op (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsFiniteMeasure π]
    (hπ : P.Invariant π) :
    centeredL2 π →L[ℝ] centeredL2 π :=
  centeredMarkovBochnerL2Op P hπ ℝ

theorem centeredMarkovL2Op_def (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) :
    centeredMarkovL2Op P hπ = centeredMarkovBochnerL2Op P hπ ℝ := rfl

@[simp, grind =]
theorem coe_centeredMarkovBochnerL2Op_apply (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H]
    (f : centeredBochnerL2 H π) :
    ((centeredMarkovBochnerL2Op P hπ H f : centeredBochnerL2 H π) : Lp H 2 π) =
      markovBochnerL2Op P hπ H f.1 := rfl

@[simp, grind =]
theorem coe_centeredMarkovL2Op_apply (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) (f : centeredL2 π) :
    ((centeredMarkovL2Op P hπ f : centeredL2 π) : Lp ℝ 2 π) = markovL2Op P hπ f.1 := rfl

theorem centeredMarkovBochnerL2Op_pow (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H] [CompleteSpace H] (n : ℕ) :
    (centeredMarkovBochnerL2Op P hπ H) ^ n = centeredMarkovBochnerL2Op (P ^ n) (hπ.pow n) H := by
  induction n with
  | zero =>
    ext1 f; apply Subtype.ext; simp [Kernel.one_def, ContinuousLinearMap.one_def]
  | succ n ih =>
    ext1 f; apply Subtype.ext
    have hmul : (centeredMarkovBochnerL2Op P hπ H) ^ (n + 1) =
        centeredMarkovBochnerL2Op P hπ H ∘L (centeredMarkovBochnerL2Op P hπ H) ^ n := by
      rw [pow_succ']; rfl
    have hmul' : (markovBochnerL2Op P hπ H) ^ (n + 1) =
        markovBochnerL2Op P hπ H ∘L (markovBochnerL2Op P hπ H) ^ n := by
      rw [pow_succ']; rfl
    rw [hmul, ContinuousLinearMap.comp_apply, ih, coe_centeredMarkovBochnerL2Op_apply,
      coe_centeredMarkovBochnerL2Op_apply, ← markovBochnerL2Op_pow P hπ H n,
      coe_centeredMarkovBochnerL2Op_apply, ← markovBochnerL2Op_pow P hπ H (n + 1), hmul']
    rfl

end CenteredSubspaces

/-! ### 4. Centered $L^2(\pi)$ contraction norm, relaxation time, and fixed points -/

section SpectralRadius

variable {X : Type*} [MeasurableSpace X]

/-- The centered $L^2(\pi)$ contraction (operator) norm `ρ = ‖P|_{L_0^2(π)}‖` of a Markov kernel
`P` on `centeredL2 π`. For reversible (self-adjoint) kernels this coincides with the centered
spectral radius, so `1 - markovSpectralRadius P hπ` is the absolute $L^2(\pi)$ spectral gap; for
non-reversible kernels it is the centered operator norm (which may strictly exceed the spectral
radius). -/
def markovSpectralRadius (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsFiniteMeasure π]
    (hπ : P.Invariant π) : ℝ :=
  ‖centeredMarkovL2Op P hπ‖

theorem markovSpectralRadius_def (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) :
    markovSpectralRadius P hπ = ‖centeredMarkovL2Op P hπ‖ := rfl

theorem markovSpectralRadius_nonneg (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) :
    0 ≤ markovSpectralRadius P hπ := norm_nonneg (centeredMarkovL2Op P hπ)

theorem norm_centeredMarkovBochnerL2Op_le_one (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [NormedSpace ℝ H] :
    ‖centeredMarkovBochnerL2Op P hπ H‖ ≤ 1 := by
  refine ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun f ↦ ?_
  rw [one_mul, ← Submodule.norm_coe, coe_centeredMarkovBochnerL2Op_apply]
  exact ((markovBochnerL2Op P hπ H).le_opNorm f.1).trans
    (mul_le_of_le_one_left (norm_nonneg _) (norm_markovBochnerL2Op_le_one P hπ H))

theorem markovSpectralRadius_le_one (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) :
    markovSpectralRadius P hπ ≤ 1 :=
  norm_centeredMarkovBochnerL2Op_le_one P hπ ℝ

/-- On a probability space `(X, π)`, `markovSpectralRadius P hπ` coincides with the operator norm
`‖markovL2Op P hπ - meanProjL2 π‖` on the full space `Lp ℝ 2 π`. -/
theorem markovSpectralRadius_eq_norm_sub_meanProjL2 (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} [IsProbabilityMeasure π] (hπ : P.Invariant π) :
    markovSpectralRadius P hπ = ‖markovL2Op P hπ - meanProjL2 π‖ := by
  refine le_antisymm ?_ ?_
  · refine ContinuousLinearMap.opNorm_le_bound _ (norm_nonneg _) fun g ↦ ?_
    have hmean : meanProjL2 π g.1 = 0 := meanProjL2_eq_zero_iff.mpr g.2
    have happly : (markovL2Op P hπ - meanProjL2 π) g.1 = markovL2Op P hπ g.1 := by
      rw [sub_apply, hmean, sub_zero]
    rw [← Submodule.norm_coe, coe_centeredMarkovL2Op_apply, ← happly]
    exact (markovL2Op P hπ - meanProjL2 π).le_opNorm g.1
  · refine ContinuousLinearMap.opNorm_le_bound _ (markovSpectralRadius_nonneg P hπ) fun f ↦ ?_
    let g : centeredL2 π := ⟨f - meanProjL2 π f, sub_meanProjL2_mem_centeredL2 π f⟩
    have happly : (markovL2Op P hπ - meanProjL2 π) f = (centeredMarkovL2Op P hπ g).1 := by
      rw [coe_centeredMarkovL2Op_apply, sub_apply, map_sub,
        ← ContinuousLinearMap.comp_apply, markovL2Op_comp_meanProjL2]
    rw [happly, Submodule.norm_coe]
    calc ‖centeredMarkovL2Op P hπ g‖
        ≤ markovSpectralRadius P hπ * ‖g‖ := (centeredMarkovL2Op P hπ).le_opNorm g
      _ ≤ markovSpectralRadius P hπ * ‖f‖ :=
          mul_le_mul_of_nonneg_left (norm_sub_meanProjL2_le π f) (markovSpectralRadius_nonneg P hπ)

/-- Geometric $L^2(\pi)$ decay on centered observables:
`‖(markovL2Op P hπ ^ n) f‖ ≤ (markovSpectralRadius P hπ) ^ n * ‖f‖` for `f ∈ centeredL2 π`. -/
theorem norm_markovL2Op_pow_le_of_mem_centeredL2 (P : Kernel X X) [IsMarkovKernel P]
    {π : Measure X} [IsFiniteMeasure π] (hπ : P.Invariant π) (n : ℕ) {f : Lp ℝ 2 π}
    (hf : f ∈ centeredL2 π) :
    ‖((markovL2Op P hπ) ^ n) f‖ ≤ markovSpectralRadius P hπ ^ n * ‖f‖ := by
  induction n generalizing f with
  | zero => simp
  | succ n ih =>
    have hpow : (markovL2Op P hπ) ^ (n + 1) = ((markovL2Op P hπ) ^ n) ∘L markovL2Op P hπ := by
      rw [pow_succ]; rfl
    have hmem : markovL2Op P hπ f ∈ centeredL2 π :=
      markovBochnerL2Op_mem_centeredBochnerL2 P hπ ℝ hf
    let g : centeredL2 π := ⟨f, hf⟩
    have hstep : ‖markovL2Op P hπ f‖ ≤ markovSpectralRadius P hπ * ‖f‖ := by
      simpa [markovSpectralRadius_def] using (centeredMarkovL2Op P hπ).le_opNorm g
    calc ‖((markovL2Op P hπ) ^ (n + 1)) f‖
        = ‖((markovL2Op P hπ) ^ n) (markovL2Op P hπ f)‖ := by
          rw [hpow, ContinuousLinearMap.comp_apply]
      _ ≤ markovSpectralRadius P hπ ^ n * ‖markovL2Op P hπ f‖ := ih hmem
      _ ≤ markovSpectralRadius P hπ ^ n * (markovSpectralRadius P hπ * ‖f‖) :=
          mul_le_mul_of_nonneg_left hstep (pow_nonneg (markovSpectralRadius_nonneg P hπ) n)
      _ = markovSpectralRadius P hπ ^ (n + 1) * ‖f‖ := by rw [pow_succ, mul_assoc]

/-- The Markov relaxation time `τ_rel = (1 - markovSpectralRadius P hπ)⁻¹`. -/
def markovRelaxationTime (P : Kernel X X) [IsMarkovKernel P] {π : Measure X} [IsFiniteMeasure π]
    (hπ : P.Invariant π) : ℝ :=
  (1 - markovSpectralRadius P hπ)⁻¹

theorem markovRelaxationTime_def (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π) :
    markovRelaxationTime P hπ = (1 - markovSpectralRadius P hπ)⁻¹ := rfl

theorem markovRelaxationTime_pos {P : Kernel X X} [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] {hπ : P.Invariant π} (hgap : markovSpectralRadius P hπ < 1) :
    0 < markovRelaxationTime P hπ :=
  inv_pos.mpr (sub_pos.mpr hgap)

theorem one_le_markovRelaxationTime {P : Kernel X X} [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] {hπ : P.Invariant π} (hgap : markovSpectralRadius P hπ < 1) :
    1 ≤ markovRelaxationTime P hπ := by
  rw [markovRelaxationTime_def, one_le_inv₀ (sub_pos.mpr hgap)]
  linarith [markovSpectralRadius_nonneg P hπ]

/-- When `P` is a strict contraction on `centeredL2 π` (`markovSpectralRadius P hπ < 1`),
the fixed-point space of `markovL2Op P hπ` reduces to the range of `meanProjL2 π` (almost-surely
constant functions). -/
theorem markovL2Op_eq_self_iff_eq_meanProjL2 {P : Kernel X X} [IsMarkovKernel P] {π : Measure X}
    [IsProbabilityMeasure π] {hπ : P.Invariant π} (hgap : markovSpectralRadius P hπ < 1)
    (f : Lp ℝ 2 π) :
    markovL2Op P hπ f = f ↔ f = meanProjL2 π f := by
  refine ⟨fun hfix ↦ ?_, fun hconst ↦ ?_⟩
  · let g : centeredL2 π := ⟨f - meanProjL2 π f, sub_meanProjL2_mem_centeredL2 π f⟩
    have hg_fix : centeredMarkovL2Op P hπ g = g := by
      apply Subtype.ext
      rw [coe_centeredMarkovL2Op_apply, map_sub, hfix,
        ← ContinuousLinearMap.comp_apply, markovL2Op_comp_meanProjL2]
    have hle : ‖g‖ ≤ markovSpectralRadius P hπ * ‖g‖ := by
      calc ‖g‖ = ‖centeredMarkovL2Op P hπ g‖ := by rw [hg_fix]
        _ ≤ markovSpectralRadius P hπ * ‖g‖ := (centeredMarkovL2Op P hπ).le_opNorm g
    have hg0 : ‖g‖ = 0 := by nlinarith [norm_nonneg g]
    exact sub_eq_zero.mp (norm_eq_zero.mp hg0)
  · rw [hconst, ← ContinuousLinearMap.comp_apply, markovL2Op_comp_meanProjL2]

end SpectralRadius

/-! ### 5. Spectral-gap transfer to Bochner $L_0^2(\pi; H)$ -/

section BochnerGapTransfer

variable {X : Type*} [MeasurableSpace X]

private lemma ofReal_norm_sq_lp_eq_lintegral {E : Type*} [NormedAddCommGroup E]
    {π : Measure X} (h : Lp E 2 π) :
    ENNReal.ofReal (‖h‖ ^ 2) = ∫⁻ x, ENNReal.ofReal (‖(h : X → E) x‖ ^ 2) ∂π := by
  rw [Lp.norm_def, ← ENNReal.toReal_pow,
    ENNReal.ofReal_toReal (ENNReal.pow_ne_top (Lp.eLpNorm_ne_top h)),
    eLpNorm_eq_eLpNorm' two_ne_zero ENNReal.ofNat_ne_top (f := h), eLpNorm']
  simp only [ENNReal.toReal_ofNat, one_div]
  rw [← ENNReal.rpow_natCast, Nat.cast_two, ← ENNReal.rpow_mul,
    inv_mul_cancel₀ two_ne_zero, ENNReal.rpow_one]
  refine lintegral_congr fun x ↦ ?_
  rw [← Real.rpow_natCast _ 2, Nat.cast_two,
    ← ENNReal.ofReal_rpow_of_nonneg (norm_nonneg _) zero_le_two, ofReal_norm]

private lemma innerSL_compLp_mem_centeredL2 {H : Type*} [NormedAddCommGroup H]
    [InnerProductSpace ℝ H] [CompleteSpace H] {π : Measure X} [IsFiniteMeasure π]
    (v : H) {f : Lp H 2 π} (hf : f ∈ centeredBochnerL2 H π) :
    (innerSL ℝ v).compLp f ∈ centeredL2 π := by
  rw [mem_centeredL2_iff, integral_congr_ae ((innerSL ℝ v).coeFn_compLp f)]
  exact ((innerSL ℝ v).integral_comp_comm ((Lp.memLp f).integrable one_le_two)).trans
    (by rw [mem_centeredBochnerL2_iff.mp hf, map_zero])

private lemma markovL2Op_innerSL_compLp (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    (hπ : P.Invariant π) {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℝ H]
    [CompleteSpace H] (v : H) (f : Lp H 2 π) :
    markovL2Op P hπ ((innerSL ℝ v).compLp f) =
      (innerSL ℝ v).compLp (markovBochnerL2Op P hπ H f) := by
  ext1
  have hcomp_f : ((innerSL ℝ v).compLp f : X → ℝ) =ᵐ[P ∘ₘ π] fun y ↦ ⟪v, f y⟫_ℝ := by
    rw [hπ.def]; exact (innerSL ℝ v).coeFn_compLp f
  filter_upwards [coeFn_markovL2Op P hπ ((innerSL ℝ v).compLp f),
    (innerSL ℝ v).coeFn_compLp (markovBochnerL2Op P hπ H f),
    coeFn_markovBochnerL2Op P hπ H f,
    Measure.ae_ae_of_ae_comp hcomp_f,
    ae_integrable_kernel_of_lp P hπ f] with x h1 h2 h3 h4 hint
  rw [h1, markovBochnerFun_apply, integral_congr_ae h4, h2, innerSL_apply_apply, h3,
    markovBochnerFun_apply]
  exact (innerSL ℝ v).integral_comp_comm hint

/-- **Bochner centered contraction upper bound** (unconditional on `H`, requiring neither
separability nor nontriviality): for every complete real Hilbert space `H`,
`‖centeredMarkovBochnerL2Op P hπ H‖ ≤ markovSpectralRadius P hπ`. -/
theorem norm_centeredMarkovBochnerL2Op_le (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [InnerProductSpace ℝ H] [CompleteSpace H] :
    ‖centeredMarkovBochnerL2Op P hπ H‖ ≤ markovSpectralRadius P hπ := by
  set ρ := markovSpectralRadius P hπ
  have hρ0 : 0 ≤ ρ := markovSpectralRadius_nonneg P hπ
  refine ContinuousLinearMap.opNorm_le_bound _ hρ0 fun f ↦ ?_
  set g : Lp H 2 π := (centeredMarkovBochnerL2Op P hπ H f).1
  obtain ⟨w, b, _⟩ := exists_hilbertBasis ℝ H
  obtain ⟨D, hD_cnt, hD_dense⟩ := (Lp.stronglyMeasurable g).isSeparable_range
  let J : Set w := ⋃ d : D, {i : w | ⟪b i, (d : H)⟫_ℝ ≠ 0}
  have hJ_cnt : J.Countable := by
    have : Countable D := hD_cnt.to_subtype
    refine Set.countable_iUnion fun d ↦ ?_
    have hsum : Summable fun i : w ↦ ⟪b i, (d : H)⟫_ℝ ^ 2 := by
      simpa [sq, real_inner_comm] using b.summable_inner_mul_inner (d : H) (d : H)
    have hsub : {i : w | ⟪b i, (d : H)⟫_ℝ ≠ 0} ⊆
        Function.support (fun i : w ↦ ⟪b i, (d : H)⟫_ℝ ^ 2) :=
      fun i hi hsq ↦ hi (sq_eq_zero_iff.mp hsq)
    exact Set.Countable.mono hsub hsum.countable_support
  have : Countable J := hJ_cnt.to_subtype
  have hg_zero_off_J : ∀ (x : X) (i : w), i ∉ J → ⟪b i, g x⟫_ℝ = 0 := fun x i hi ↦ by
    have hD0 : D ⊆ {z : H | ⟪b i, z⟫_ℝ = 0} := fun z hz ↦ by
      by_contra hne; exact hi (Set.mem_iUnion.mpr ⟨⟨z, hz⟩, hne⟩)
    exact closure_minimal hD0 (isClosed_eq (innerSL ℝ (b i)).continuous continuous_const)
      (hD_dense ⟨x, rfl⟩)
  have hparseval : ∀ v : H, ‖v‖ ^ 2 = ∑' i : w, ⟪b i, v⟫_ℝ ^ 2 ∧
      Summable (fun i : w ↦ ⟪b i, v⟫_ℝ ^ 2) := fun v ↦ by
    have htsum := b.tsum_inner_mul_inner v v
    have hsum := b.summable_inner_mul_inner v v
    simp_rw [real_inner_comm (b _) v, ← sq] at htsum hsum
    rw [real_inner_self_eq_norm_sq] at htsum
    exact ⟨htsum.symm, hsum⟩
  have hg_norm_J : ∀ x : X,
      ENNReal.ofReal (‖g x‖ ^ 2) = ∑' j : J, ENNReal.ofReal (⟪b j.1, g x⟫_ℝ ^ 2) := fun x ↦ by
    have hp := hparseval (g x)
    have hsub : Function.support (fun i : w ↦ ⟪b i, g x⟫_ℝ ^ 2) ⊆ J := fun i hi ↦ by
      by_contra hnotJ; exact hi (by simp [hg_zero_off_J x i hnotJ])
    rw [hp.1, ← tsum_subtype_eq_of_support_subset hsub,
      ENNReal.ofReal_tsum_of_nonneg (fun j ↦ sq_nonneg _)
        (hp.2.comp_injective Subtype.val_injective)]
  have hf_norm_J : ∀ x : X,
      ∑' j : J, ENNReal.ofReal (⟪b j.1, f.1 x⟫_ℝ ^ 2) ≤ ENNReal.ofReal (‖f.1 x‖ ^ 2) := fun x ↦ by
    have hp := hparseval (f.1 x)
    rw [hp.1, ENNReal.ofReal_tsum_of_nonneg (fun i ↦ sq_nonneg _) hp.2]
    exact ENNReal.tsum_comp_le_tsum_of_injective Subtype.val_injective
      (fun i : w ↦ ENNReal.ofReal (⟪b i, f.1 x⟫_ℝ ^ 2))
  have hcoord : ∀ j : J,
      ∫⁻ x, ENNReal.ofReal (⟪b j.1, g x⟫_ℝ ^ 2) ∂π ≤
        ENNReal.ofReal (ρ ^ 2) * ∫⁻ x, ENNReal.ofReal (⟪b j.1, f.1 x⟫_ℝ ^ 2) ∂π := fun j ↦ by
    let φ : centeredL2 π := ⟨(innerSL ℝ (b j.1)).compLp f.1, innerSL_compLp_mem_centeredL2 _ f.2⟩
    have hle_φ : ‖centeredMarkovL2Op P hπ φ‖ ^ 2 ≤ ρ ^ 2 * ‖φ‖ ^ 2 :=
      (pow_le_pow_left₀ (norm_nonneg _) ((centeredMarkovL2Op P hπ).le_opNorm φ) 2).trans_eq
        (mul_pow _ _ 2)
    have hLHS_eq : ∫⁻ x, ENNReal.ofReal (⟪b j.1, g x⟫_ℝ ^ 2) ∂π =
        ENNReal.ofReal (‖centeredMarkovL2Op P hπ φ‖ ^ 2) := by
      have hg_def : markovBochnerL2Op P hπ H f.1 = g := rfl
      rw [← Submodule.norm_coe, coe_centeredMarkovL2Op_apply,
        show φ.1 = (innerSL ℝ (b j.1)).compLp f.1 from rfl,
        markovL2Op_innerSL_compLp P hπ (b j.1) f.1, hg_def, ofReal_norm_sq_lp_eq_lintegral]
      refine lintegral_congr_ae ?_
      filter_upwards [(innerSL ℝ (b j.1)).coeFn_compLp g] with x hx
      rw [hx, innerSL_apply_apply, Real.norm_eq_abs, sq_abs]
    have hRHS_eq : ∫⁻ x, ENNReal.ofReal (⟪b j.1, f.1 x⟫_ℝ ^ 2) ∂π =
        ENNReal.ofReal (‖φ‖ ^ 2) := by
      rw [← Submodule.norm_coe, ofReal_norm_sq_lp_eq_lintegral]
      refine lintegral_congr_ae ?_
      filter_upwards [(innerSL ℝ (b j.1)).coeFn_compLp f.1] with x hx
      rw [hx, innerSL_apply_apply, Real.norm_eq_abs, sq_abs]
    rw [hLHS_eq, hRHS_eq, ← ENNReal.ofReal_mul (sq_nonneg ρ)]
    exact ENNReal.ofReal_le_ofReal hle_φ
  have hmeas_g : ∀ j : J, AEMeasurable (fun x ↦ ENNReal.ofReal (⟪b j.1, g x⟫_ℝ ^ 2)) π :=
    fun j ↦ (((innerSL ℝ (b j.1)).continuous.comp_stronglyMeasurable
      (Lp.stronglyMeasurable g)).measurable.pow_const 2).ennreal_ofReal.aemeasurable
  have hmeas_f : ∀ j : J, AEMeasurable (fun x ↦ ENNReal.ofReal (⟪b j.1, f.1 x⟫_ℝ ^ 2)) π :=
    fun j ↦ (((innerSL ℝ (b j.1)).continuous.comp_stronglyMeasurable
      (Lp.stronglyMeasurable f.1)).measurable.pow_const 2).ennreal_ofReal.aemeasurable
  have htot : ENNReal.ofReal (‖g‖ ^ 2) ≤ ENNReal.ofReal ((ρ * ‖f‖) ^ 2) := by
    rw [ofReal_norm_sq_lp_eq_lintegral g, mul_pow, ENNReal.ofReal_mul (sq_nonneg ρ),
      ← Submodule.norm_coe, ofReal_norm_sq_lp_eq_lintegral f.1]
    calc ∫⁻ x, ENNReal.ofReal (‖g x‖ ^ 2) ∂π
        = ∫⁻ x, ∑' j : J, ENNReal.ofReal (⟪b j.1, g x⟫_ℝ ^ 2) ∂π := lintegral_congr hg_norm_J
      _ = ∑' j : J, ∫⁻ x, ENNReal.ofReal (⟪b j.1, g x⟫_ℝ ^ 2) ∂π := lintegral_tsum hmeas_g
      _ ≤ ∑' j : J, ENNReal.ofReal (ρ ^ 2) * ∫⁻ x, ENNReal.ofReal (⟪b j.1, f.1 x⟫_ℝ ^ 2) ∂π :=
          ENNReal.tsum_le_tsum hcoord
      _ = ENNReal.ofReal (ρ ^ 2) * ∫⁻ x, ∑' j : J, ENNReal.ofReal (⟪b j.1, f.1 x⟫_ℝ ^ 2) ∂π := by
          rw [ENNReal.tsum_mul_left, lintegral_tsum hmeas_f]
      _ ≤ ENNReal.ofReal (ρ ^ 2) * ∫⁻ x, ENNReal.ofReal (‖f.1 x‖ ^ 2) ∂π :=
          mul_le_mul_right (lintegral_mono hf_norm_J) _
  have hsq : ‖g‖ ^ 2 ≤ (ρ * ‖f‖) ^ 2 :=
    (ENNReal.ofReal_le_ofReal_iff (sq_nonneg (ρ * ‖f‖))).mp htot
  rw [← Submodule.norm_coe]
  exact le_of_sq_le_sq hsq (mul_nonneg hρ0 (norm_nonneg f))

/-- **Bochner spectral-gap transfer**: for every nontrivial
complete real Hilbert space `H`, the centered Markov operator on $L_0^2(\pi; H)$ has the exact same
operator norm as the scalar centered Markov operator on $L_0^2(\pi)$:
`‖centeredMarkovBochnerL2Op P hπ H‖ = markovSpectralRadius P hπ`. -/
theorem norm_centeredMarkovBochnerL2Op_eq (P : Kernel X X) [IsMarkovKernel P] {π : Measure X}
    [IsFiniteMeasure π] (hπ : P.Invariant π)
    (H : Type*) [NormedAddCommGroup H] [InnerProductSpace ℝ H] [CompleteSpace H] [Nontrivial H] :
    ‖centeredMarkovBochnerL2Op P hπ H‖ = markovSpectralRadius P hπ := by
  refine le_antisymm (norm_centeredMarkovBochnerL2Op_le P hπ H) ?_
  obtain ⟨v₀, hv₀⟩ := exists_ne (0 : H)
  have hv₀_norm : ‖v₀‖ ≠ 0 := norm_ne_zero_iff.mpr hv₀
  let e : H := ‖v₀‖⁻¹ • v₀
  have he_norm : ‖e‖ = 1 := by simp [e, norm_smul, hv₀_norm]
  let L : ℝ →L[ℝ] H := ContinuousLinearMap.toSpanSingleton ℝ e
  have hL_norm : ∀ u : Lp ℝ 2 π, ‖L.compLp u‖ = ‖u‖ := fun u ↦ by
    rw [Lp.norm_def, Lp.norm_def]
    congr 1
    refine eLpNorm_congr_norm_ae ?_
    filter_upwards [L.coeFn_compLp u] with x hx
    rw [hx, ContinuousLinearMap.toSpanSingleton_apply, norm_smul, he_norm, mul_one]
  refine ContinuousLinearMap.opNorm_le_bound _ (norm_nonneg (centeredMarkovBochnerL2Op P hπ H))
    fun φ ↦ ?_
  have hΦ_mem : L.compLp φ.1 ∈ centeredBochnerL2 H π := by
    rw [mem_centeredBochnerL2_iff, integral_congr_ae (L.coeFn_compLp φ.1)]
    exact (L.integral_comp_comm ((Lp.memLp φ.1).integrable one_le_two)).trans
      (by rw [mem_centeredL2_iff.mp φ.2, map_zero])
  let Φ : centeredBochnerL2 H π := ⟨L.compLp φ.1, hΦ_mem⟩
  have hΦ_norm : ‖Φ‖ = ‖φ‖ := by
    rw [← Submodule.norm_coe, ← Submodule.norm_coe]
    exact hL_norm φ.1
  have hTΦ : markovBochnerL2Op P hπ H Φ.1 = L.compLp (markovL2Op P hπ φ.1) := by
    ext1
    have hcomp_φ : (L.compLp φ.1 : X → H) =ᵐ[P ∘ₘ π] fun y ↦ L (φ.1 y) := by
      rw [hπ.def]; exact L.coeFn_compLp φ.1
    filter_upwards [coeFn_markovBochnerL2Op P hπ H Φ.1,
      L.coeFn_compLp (markovL2Op P hπ φ.1),
      coeFn_markovL2Op P hπ φ.1,
      Measure.ae_ae_of_ae_comp hcomp_φ,
      ae_integrable_kernel_of_lp P hπ φ.1] with x h1 h2 h3 h4 hint
    rw [h1, markovBochnerFun_apply, integral_congr_ae h4, h2, h3, markovBochnerFun_apply]
    exact L.integral_comp_comm hint
  calc ‖centeredMarkovL2Op P hπ φ‖
      = ‖markovL2Op P hπ φ.1‖ := rfl
    _ = ‖L.compLp (markovL2Op P hπ φ.1)‖ := (hL_norm _).symm
    _ = ‖centeredMarkovBochnerL2Op P hπ H Φ‖ := by
        rw [← Submodule.norm_coe, coe_centeredMarkovBochnerL2Op_apply, hTΦ]
    _ ≤ ‖centeredMarkovBochnerL2Op P hπ H‖ * ‖Φ‖ := (centeredMarkovBochnerL2Op P hπ H).le_opNorm Φ
    _ = ‖centeredMarkovBochnerL2Op P hπ H‖ * ‖φ‖ := by rw [hΦ_norm]

end BochnerGapTransfer

end MeasureTheory
