/- Lean 4.33 compatibility adaptation by Samplinglib of Google DeepMind formal-papers,
   e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use the ENNReal summability and branch-reduction APIs, explicit path
   predicates for measure congruence, and the evaluated singleton indicator. -/
module

public import Mathlib.Probability.Kernel.WithDensity
public import TauCeti.Probability.Kernel.Composition.Power
public import TauCeti.Probability.MarkovChain.MarkovProperty

import TauCeti.Probability.MarkovChain.Examples.Absorbing

/-!
# Discrete Potential Theory, Riesz Decomposition, and Doob $h$-Transforms

Discrete potential theory for transition kernels on measurable state spaces $(S, \mathcal{S})$,
developing extended transition operators, Green potentials, Riesz charges and harmonic tails, the
discrete Riesz decomposition, hitting-probability Dirichlet problems, and Doob $h$-transforms.

## Main declarations

* `ProbabilityTheory.Kernel.transitionOp`, `ProbabilityTheory.Kernel.IsHarmonic`,
  `ProbabilityTheory.Kernel.IsSuperharmonic`, `ProbabilityTheory.Kernel.IsSubharmonic`,
  `ProbabilityTheory.Kernel.greenPotential`, `ProbabilityTheory.Kernel.rieszCharge`,
  `ProbabilityTheory.Kernel.harmonicTail`, `ProbabilityTheory.Kernel.riesz_decomposition`,
  `ProbabilityTheory.Kernel.eq_rieszCharge_and_harmonicTail`.
* `ProbabilityTheory.Kernel.entranceProb`, `ProbabilityTheory.Kernel.isLeast_entranceProb`,
  `ProbabilityTheory.Kernel.doobTransform`, `ProbabilityTheory.Kernel.lintegral_doobTransform_pow`,
  `ProbabilityTheory.Kernel.isHarmonic_doobTransform_iff`,
  `ProbabilityTheory.Kernel.isSuperharmonic_doobTransform_iff`,
  `ProbabilityTheory.Kernel.markovChainLaw_doobTransform_map_prefix_apply_singleton`.
-/

@[expose] public section

open Filter Function MeasureTheory ProbabilityTheory Set TauCeti.Probability
open scoped ENNReal NNReal Topology

namespace ProbabilityTheory.Kernel

/-! ### 1. Extended transition operator, harmonicity, Green potential, charge, and harmonic tail -/

section Definitions

variable {S : Type*} [MeasurableSpace S]

/-- **Extended transition expectation** `(P_κ u)(x) = ∫⁻ y, u y ∂(κ x)` of `u` under `κ`. -/
noncomputable def transitionOp (κ : Kernel S S) (u : S → ℝ≥0∞) (x : S) : ℝ≥0∞ := ∫⁻ y, u y ∂(κ x)

/-- Pointwise evaluation of `ProbabilityTheory.Kernel.transitionOp`. -/
@[simp, grind =] theorem transitionOp_apply (κ : Kernel S S) (u : S → ℝ≥0∞) (x : S) :
    κ.transitionOp u x = ∫⁻ y, u y ∂(κ x) := rfl

/-- Pointwise monotonicity of `ProbabilityTheory.Kernel.transitionOp`. -/
theorem transitionOp_mono (κ : Kernel S S) {u v : S → ℝ≥0∞} (h : u ≤ v) :
    κ.transitionOp u ≤ κ.transitionOp v := fun _ ↦ lintegral_mono h

/-- Monotonicity of every `n`-fold iterate of `ProbabilityTheory.Kernel.transitionOp`. -/
theorem transitionOp_iterate_mono (κ : Kernel S S) (n : ℕ) {u v : S → ℝ≥0∞} (h : u ≤ v) :
    κ.transitionOp^[n] u ≤ κ.transitionOp^[n] v := by
  induction n with
  | zero => exact h
  | succ n ih => exact fun x ↦ by rw [iterate_succ']; exact κ.transitionOp_mono ih x

/-- `ProbabilityTheory.Kernel.transitionOp` maps the zero function to zero. -/
@[simp, grind =]
theorem transitionOp_zero (κ : Kernel S S) : κ.transitionOp 0 = 0 := by ext; simp

/-- Transition expectation of a constant function against an arbitrary transition kernel. -/
theorem transitionOp_const_apply (κ : Kernel S S) (c : ℝ≥0∞) (x : S) :
    κ.transitionOp (fun _ ↦ c) x = c * κ x Set.univ := by simp [transitionOp_apply]

/-- For a Markov kernel `κ`, `ProbabilityTheory.Kernel.transitionOp` preserves constants. -/
@[simp] theorem transitionOp_const (κ : Kernel S S) [IsMarkovKernel κ] (c : ℝ≥0∞) :
    κ.transitionOp (fun _ ↦ c) = fun _ ↦ c := by ext x; simp [transitionOp_apply]

/-- Additivity of `ProbabilityTheory.Kernel.transitionOp` when the left summand is measurable. -/
theorem transitionOp_add (κ : Kernel S S) {u v : S → ℝ≥0∞} (hu : Measurable u) :
    κ.transitionOp (u + v) = κ.transitionOp u + κ.transitionOp v :=
  funext fun _ ↦ lintegral_add_left hu v

/-- Scalar-multiplication linearity of `ProbabilityTheory.Kernel.transitionOp` on measurable `u`. -/
theorem transitionOp_smul (κ : Kernel S S) (c : ℝ≥0∞) {u : S → ℝ≥0∞} (hu : Measurable u) :
    κ.transitionOp (c • u) = c • κ.transitionOp u := funext fun _ ↦ lintegral_const_mul c hu

/-- Measurability of `κ.transitionOp u` for any transition kernel `κ` and measurable `u`. -/
@[fun_prop] theorem measurable_transitionOp (κ : Kernel S S) {u : S → ℝ≥0∞} (hu : Measurable u) :
    Measurable (κ.transitionOp u) := hu.lintegral_kernel

/-- Measurability of every iterate `κ.transitionOp^[n] u` for measurable `u`. -/
theorem measurable_transitionOp_iterate (κ : Kernel S S) {u : S → ℝ≥0∞} (hu : Measurable u)
    (n : ℕ) : Measurable (κ.transitionOp^[n] u) := by
  induction n with
  | zero => exact hu
  | succ n ih => rw [iterate_succ', Function.comp_def]; exact κ.measurable_transitionOp ih

/-- Additivity of `n`-fold iterates `κ.transitionOp^[n]` when the left summand is measurable. -/
theorem transitionOp_iterate_add (κ : Kernel S S) {u v : S → ℝ≥0∞} (hu : Measurable u) (n : ℕ) :
    κ.transitionOp^[n] (u + v) = κ.transitionOp^[n] u + κ.transitionOp^[n] v := by
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [iterate_succ', Function.comp_apply, ih,
      κ.transitionOp_add (κ.measurable_transitionOp_iterate hu n)]; rfl

/-- **Semigroup iterate identity.** For any transition kernel `κ` and measurable `u : S → ℝ≥0∞`,
`(κ.transitionOp^[n] u) x = ∫⁻ y, u y ∂((κ ^ n) x)` (in particular for all s-finite kernels). -/
theorem transitionOp_iterate_eq_lintegral_pow (κ : Kernel S S) {u : S → ℝ≥0∞} (hu : Measurable u)
    (n : ℕ) (x : S) : (κ.transitionOp^[n] u) x = ∫⁻ y, u y ∂((κ ^ n) x) := by
  induction n generalizing x with
  | zero =>
    rw [iterate_zero, id_eq, pow_zero, Kernel.one_def, Kernel.id_apply, lintegral_dirac' _ hu]
  | succ n ih =>
    rw [iterate_succ', Function.comp_apply, transitionOp_apply]
    simp_rw [ih]; rw [Kernel.pow_add, pow_one, Kernel.lintegral_comp _ _ _ hu]

/-- `u : S → ℝ≥0∞` is **`κ`-harmonic** if `Measurable u` and `∀ x, κ.transitionOp u x = u x`. -/
def IsHarmonic (κ : Kernel S S) (u : S → ℝ≥0∞) : Prop :=
  Measurable u ∧ ∀ x, κ.transitionOp u x = u x

/-- `u : S → ℝ≥0∞` is **`κ`-superharmonic** if `Measurable u` and `κ.transitionOp u ≤ u`. -/
def IsSuperharmonic (κ : Kernel S S) (u : S → ℝ≥0∞) : Prop :=
  Measurable u ∧ ∀ x, κ.transitionOp u x ≤ u x

/-- `u : S → ℝ≥0∞` is **`κ`-subharmonic** if `Measurable u` and `∀ x, u x ≤ κ.transitionOp u x`. -/
def IsSubharmonic (κ : Kernel S S) (u : S → ℝ≥0∞) : Prop :=
  Measurable u ∧ ∀ x, u x ≤ κ.transitionOp u x

/-- Definitional unfolding of `ProbabilityTheory.Kernel.IsHarmonic`. -/
@[simp, grind =] theorem isHarmonic_iff {κ : Kernel S S} {u : S → ℝ≥0∞} :
    κ.IsHarmonic u ↔ Measurable u ∧ ∀ x, κ.transitionOp u x = u x := Iff.rfl

/-- Definitional unfolding of `ProbabilityTheory.Kernel.IsSuperharmonic`. -/
@[simp, grind =] theorem isSuperharmonic_iff {κ : Kernel S S} {u : S → ℝ≥0∞} :
    κ.IsSuperharmonic u ↔ Measurable u ∧ ∀ x, κ.transitionOp u x ≤ u x := Iff.rfl

/-- Definitional unfolding of `ProbabilityTheory.Kernel.IsSubharmonic`. -/
@[simp, grind =] theorem isSubharmonic_iff {κ : Kernel S S} {u : S → ℝ≥0∞} :
    κ.IsSubharmonic u ↔ Measurable u ∧ ∀ x, u x ≤ κ.transitionOp u x := Iff.rfl

/-- Every `κ`-harmonic function is fixed by all `n`-fold iterates of `κ.transitionOp`. -/
theorem IsHarmonic.transitionOp_iterate_eq {κ : Kernel S S} {u : S → ℝ≥0∞} (hu : κ.IsHarmonic u)
    (n : ℕ) (x : S) : (κ.transitionOp^[n] u) x = u x := by
  induction n with
  | zero => rfl
  | succ n ih => rw [iterate_succ, Function.comp_apply, funext hu.2, ih]

/-- Every `κ`-harmonic function is `κ`-superharmonic. -/
theorem IsHarmonic.isSuperharmonic {κ : Kernel S S} {u : S → ℝ≥0∞} (hu : κ.IsHarmonic u) :
    κ.IsSuperharmonic u := ⟨hu.1, fun x ↦ (hu.2 x).le⟩

/-- Every `κ`-harmonic function is `κ`-subharmonic. -/
theorem IsHarmonic.isSubharmonic {κ : Kernel S S} {u : S → ℝ≥0∞} (hu : κ.IsHarmonic u) :
    κ.IsSubharmonic u := ⟨hu.1, fun x ↦ (hu.2 x).ge⟩

/-- `u : S → ℝ≥0∞` is `κ`-harmonic iff it is both `κ`-superharmonic and `κ`-subharmonic. -/
theorem isHarmonic_iff_isSuperharmonic_and_isSubharmonic {κ : Kernel S S} {u : S → ℝ≥0∞} :
    κ.IsHarmonic u ↔ κ.IsSuperharmonic u ∧ κ.IsSubharmonic u :=
  ⟨fun h ↦ ⟨h.isSuperharmonic, h.isSubharmonic⟩,
    fun ⟨hsup, hsub⟩ ↦ ⟨hsup.1, fun x ↦ le_antisymm (hsup.2 x) (hsub.2 x)⟩⟩

/-- The zero function is `κ`-harmonic for every transition kernel `κ`. -/
theorem isHarmonic_zero (κ : Kernel S S) : κ.IsHarmonic 0 := ⟨measurable_zero, fun _ ↦ by simp⟩

/-- Every constant function is `κ`-harmonic for a Markov kernel `κ`. -/
theorem isHarmonic_const (κ : Kernel S S) [IsMarkovKernel κ] (c : ℝ≥0∞) :
    κ.IsHarmonic (fun _ ↦ c) := ⟨measurable_const, fun _ ↦ by simp⟩

/-- Every constant function is `κ`-superharmonic for a Markov kernel `κ`. -/
theorem isSuperharmonic_const (κ : Kernel S S) [IsMarkovKernel κ] (c : ℝ≥0∞) :
    κ.IsSuperharmonic (fun _ ↦ c) := (κ.isHarmonic_const c).isSuperharmonic

/-- Pointwise sum of two `κ`-harmonic functions is `κ`-harmonic. -/
theorem IsHarmonic.add {κ : Kernel S S} {u v : S → ℝ≥0∞} (hu : κ.IsHarmonic u)
    (hv : κ.IsHarmonic v) : κ.IsHarmonic (u + v) :=
  ⟨hu.1.add hv.1, fun x ↦ by
    rw [Pi.add_apply, κ.transitionOp_add hu.1, Pi.add_apply, hu.2 x, hv.2 x]⟩

/-- Scalar multiple of a `κ`-harmonic function is `κ`-harmonic. -/
theorem IsHarmonic.smul {κ : Kernel S S} {u : S → ℝ≥0∞} (hu : κ.IsHarmonic u) (c : ℝ≥0∞) :
    κ.IsHarmonic (c • u) :=
  ⟨hu.1.const_smul c, fun x ↦ by
    rw [Pi.smul_apply, κ.transitionOp_smul c hu.1, Pi.smul_apply, hu.2 x]⟩

/-- Pointwise sum of two `κ`-superharmonic functions is `κ`-superharmonic. -/
theorem IsSuperharmonic.add {κ : Kernel S S} {u v : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u)
    (hv : κ.IsSuperharmonic v) : κ.IsSuperharmonic (u + v) :=
  ⟨hu.1.add hv.1, fun x ↦ (κ.transitionOp_add hu.1 ▸ add_le_add (hu.2 x) (hv.2 x))⟩

/-- Scalar multiple of a `κ`-superharmonic function is `κ`-superharmonic. -/
theorem IsSuperharmonic.smul {κ : Kernel S S} {u : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u)
    (c : ℝ≥0∞) : κ.IsSuperharmonic (c • u) :=
  ⟨hu.1.const_smul c, fun x ↦ κ.transitionOp_smul c hu.1 ▸ mul_le_mul_right (hu.2 x) c⟩

/-- Pointwise minimum of two `κ`-superharmonic functions is `κ`-superharmonic. -/
theorem IsSuperharmonic.min {κ : Kernel S S} {u v : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u)
    (hv : κ.IsSuperharmonic v) : κ.IsSuperharmonic (fun x ↦ min (u x) (v x)) :=
  ⟨hu.1.min hv.1, fun x ↦ le_min
    ((κ.transitionOp_mono (fun y ↦ min_le_left (u y) (v y)) x).trans (hu.2 x))
    ((κ.transitionOp_mono (fun y ↦ min_le_right (u y) (v y)) x).trans (hv.2 x))⟩

/-- Pointwise sum of two `κ`-subharmonic functions is `κ`-subharmonic. -/
theorem IsSubharmonic.add {κ : Kernel S S} {u v : S → ℝ≥0∞} (hu : κ.IsSubharmonic u)
    (hv : κ.IsSubharmonic v) : κ.IsSubharmonic (u + v) :=
  ⟨hu.1.add hv.1, fun x ↦ κ.transitionOp_add hu.1 ▸ add_le_add (hu.2 x) (hv.2 x)⟩

/-- Scalar multiple of a `κ`-subharmonic function is `κ`-subharmonic. -/
theorem IsSubharmonic.smul {κ : Kernel S S} {u : S → ℝ≥0∞} (hu : κ.IsSubharmonic u) (c : ℝ≥0∞) :
    κ.IsSubharmonic (c • u) :=
  ⟨hu.1.const_smul c, fun x ↦ κ.transitionOp_smul c hu.1 ▸ mul_le_mul_right (hu.2 x) c⟩

/-- The **Green potential** `(G_κ f)(x) = ∑' n : ℕ, ∫⁻ y, f y ∂((κ ^ n) x)` of `f : S → ℝ≥0∞`. -/
noncomputable def greenPotential (κ : Kernel S S) (f : S → ℝ≥0∞) (x : S) : ℝ≥0∞ :=
  ∑' n : ℕ, ∫⁻ y, f y ∂((κ ^ n) x)

/-- Pointwise evaluation of `ProbabilityTheory.Kernel.greenPotential`. -/
@[simp, grind =] theorem greenPotential_apply (κ : Kernel S S) (f : S → ℝ≥0∞) (x : S) :
    κ.greenPotential f x = ∑' n : ℕ, ∫⁻ y, f y ∂((κ ^ n) x) := rfl

/-- For measurable `f`, `κ.greenPotential f x = ∑' n : ℕ, (κ.transitionOp^[n] f) x`. -/
theorem greenPotential_eq_tsum_transitionOp_iterate (κ : Kernel S S) {f : S → ℝ≥0∞}
    (hf : Measurable f) (x : S) :
    κ.greenPotential f x = ∑' n : ℕ, (κ.transitionOp^[n] f) x := by
  simp_rw [κ.transitionOp_iterate_eq_lintegral_pow hf]; rfl

/-- The **Riesz charge** (Poisson excess) `c_κ(u)(x) = u(x) - (P_κ u)(x)` of `u : S → ℝ≥0∞`. -/
noncomputable def rieszCharge (κ : Kernel S S) (u : S → ℝ≥0∞) (x : S) : ℝ≥0∞ :=
  u x - κ.transitionOp u x

/-- Pointwise evaluation of `ProbabilityTheory.Kernel.rieszCharge`. -/
@[simp, grind =] theorem rieszCharge_apply (κ : Kernel S S) (u : S → ℝ≥0∞) (x : S) :
    κ.rieszCharge u x = u x - κ.transitionOp u x := rfl

/-- The **harmonic tail** `h_κ(u)(x) = ⨅ n : ℕ, (κ.transitionOp^[n] u) x` of `u : S → ℝ≥0∞`. -/
noncomputable def harmonicTail (κ : Kernel S S) (u : S → ℝ≥0∞) (x : S) : ℝ≥0∞ :=
  ⨅ n : ℕ, (κ.transitionOp^[n] u) x

/-- Pointwise evaluation of `ProbabilityTheory.Kernel.harmonicTail`. -/
@[simp, grind =] theorem harmonicTail_apply (κ : Kernel S S) (u : S → ℝ≥0∞) (x : S) :
    κ.harmonicTail u x = ⨅ n : ℕ, (κ.transitionOp^[n] u) x := rfl

/-- For measurable `u`, `κ.harmonicTail u x = ⨅ n : ℕ, ∫⁻ y, u y ∂((κ ^ n) x)`. -/
theorem harmonicTail_eq_iInf_lintegral_pow (κ : Kernel S S) {u : S → ℝ≥0∞} (hu : Measurable u)
    (x : S) : κ.harmonicTail u x = ⨅ n : ℕ, ∫⁻ y, u y ∂((κ ^ n) x) := by
  simp_rw [harmonicTail_apply, κ.transitionOp_iterate_eq_lintegral_pow hu]

end Definitions

/-! ### 2. Fundamental potential equation and discrete Riesz decomposition -/

section RieszDecomposition

variable {S : Type*} [MeasurableSpace S] (κ : Kernel S S)

/-- Measurability of `κ.greenPotential f` for measurable `f : S → ℝ≥0∞`. -/
@[fun_prop] theorem measurable_greenPotential {f : S → ℝ≥0∞} (hf : Measurable f) :
    Measurable (κ.greenPotential f) :=
  Measurable.tsum fun n ↦ (κ ^ n).measurable_transitionOp hf

/-- **Poisson potential equation**: `(G_κ f)(x) = f(x) + (P_κ(G_κ f))(x)` for measurable `f`. -/
theorem greenPotential_eq_add_transitionOp {f : S → ℝ≥0∞} (hf : Measurable f) (x : S) :
    κ.greenPotential f x = f x + κ.transitionOp (κ.greenPotential f) x := by
  rw [greenPotential_apply, tsum_eq_zero_add' ENNReal.summable,
    show ∫⁻ y, f y ∂((κ ^ 0) x) = f x by
      rw [pow_zero, Kernel.one_def, Kernel.id_apply, lintegral_dirac' _ hf]]
  congr 1
  simp_rw [show ∀ n : ℕ, ∫⁻ y, f y ∂((κ ^ (n + 1)) x) = ∫⁻ z, (∫⁻ y, f y ∂((κ ^ n) z)) ∂(κ x) from
    fun n ↦ by rw [Kernel.pow_add, pow_one, Kernel.lintegral_comp _ _ _ hf]]
  rw [← lintegral_tsum fun _ ↦ hf.lintegral_kernel.aemeasurable]; rfl

/-- For any transition kernel `κ` and measurable `f`, `κ.greenPotential f` is `κ`-superharmonic. -/
theorem isSuperharmonic_greenPotential {f : S → ℝ≥0∞} (hf : Measurable f) :
    κ.IsSuperharmonic (κ.greenPotential f) :=
  ⟨κ.measurable_greenPotential hf, fun x ↦ by
    rw [κ.greenPotential_eq_add_transitionOp hf x]; exact le_add_self⟩

/-- For any measurable `f : S → ℝ≥0∞`, the Green potential dominates `f` pointwise. -/
theorem le_greenPotential {f : S → ℝ≥0∞} (hf : Measurable f) (x : S) :
    f x ≤ κ.greenPotential f x := by
  rw [κ.greenPotential_eq_add_transitionOp hf x]; exact le_self_add

/-- **Minimal dominance**: `Measurable f` and `f + P_κ v ≤ v` imply `κ.greenPotential f ≤ v`. -/
theorem greenPotential_le_of_add_transitionOp_le {f v : S → ℝ≥0∞} (hf : Measurable f)
    (hle : ∀ x, f x + κ.transitionOp v x ≤ v x) (x : S) :
    κ.greenPotential f x ≤ v x := by
  have hbound : ∀ N y,
      (∑ k ∈ Finset.range N, (κ.transitionOp^[k] f) y) + (κ.transitionOp^[N] v) y ≤ v y := by
    intro N; induction N with
    | zero => intro y; simp
    | succ N ih =>
      intro y
      have hstep : (κ.transitionOp^[N] (f + κ.transitionOp v)) y ≤ (κ.transitionOp^[N] v) y :=
        κ.transitionOp_iterate_mono N hle y
      rw [κ.transitionOp_iterate_add hf N, Pi.add_apply,
        show (κ.transitionOp^[N] (κ.transitionOp v)) y = (κ.transitionOp^[N + 1] v) y by
          rw [iterate_succ, Function.comp_apply]] at hstep
      exact (by rw [Finset.sum_range_succ, add_assoc] :
        (∑ k ∈ Finset.range (N + 1), (κ.transitionOp^[k] f) y) + (κ.transitionOp^[N + 1] v) y =
          (∑ k ∈ Finset.range N, (κ.transitionOp^[k] f) y) +
            ((κ.transitionOp^[N] f) y + (κ.transitionOp^[N + 1] v) y)).le.trans
        ((add_le_add_right hstep _).trans (ih y))
  rw [κ.greenPotential_eq_tsum_transitionOp_iterate hf x]
  exact ENNReal.tsum_le_of_sum_range_le fun N ↦ le_self_add.trans (hbound N x)

/-- `κ.greenPotential f` is the least `κ`-superharmonic `v` with `f + κ.transitionOp v ≤ v`. -/
theorem isLeast_greenPotential {f : S → ℝ≥0∞} (hf : Measurable f) :
    IsLeast {v : S → ℝ≥0∞ | κ.IsSuperharmonic v ∧ ∀ x, f x + κ.transitionOp v x ≤ v x}
      (κ.greenPotential f) :=
  ⟨⟨κ.isSuperharmonic_greenPotential hf, fun x ↦ (κ.greenPotential_eq_add_transitionOp hf x).ge⟩,
    fun _ hv ↦ κ.greenPotential_le_of_add_transitionOp_le hf hv.2⟩

private lemma iterate_telescoping {u f : S → ℝ≥0∞} (hf : Measurable f)
    (heq : u = f + κ.transitionOp u) (N : ℕ) (x : S) :
    u x = (∑ k ∈ Finset.range N, (κ.transitionOp^[k] f) x) + (κ.transitionOp^[N] u) x := by
  induction N with
  | zero => simp
  | succ N ih =>
    have hN : (κ.transitionOp^[N] u) x =
        (κ.transitionOp^[N] f) x + (κ.transitionOp^[N + 1] u) x := by
      conv_lhs => rw [heq]
      rw [κ.transitionOp_iterate_add hf N, Pi.add_apply, iterate_succ]; rfl
    rw [ih, hN, Finset.sum_range_succ, add_assoc]

/-- Whenever `κ.greenPotential f x < ∞`, `(κ.transitionOp^[n] (κ.greenPotential f)) x → 0`. -/
theorem tendsto_transitionOp_iterate_greenPotential_zero {f : S → ℝ≥0∞} (hf : Measurable f)
    {x : S} (hfin : κ.greenPotential f x < ∞) :
    Tendsto (fun n : ℕ ↦ (κ.transitionOp^[n] (κ.greenPotential f)) x) atTop (𝓝 0) := by
  have hsum := (κ.greenPotential_eq_tsum_transitionOp_iterate hf x).symm
  have hsub : ∀ n : ℕ, (κ.transitionOp^[n] (κ.greenPotential f)) x =
      κ.greenPotential f x - ∑ k ∈ Finset.range n, (κ.transitionOp^[k] f) x := fun n ↦ by
    have heq := κ.iterate_telescoping hf (funext (κ.greenPotential_eq_add_transitionOp hf)) n x
    exact ENNReal.eq_sub_of_add_eq (ne_top_of_le_ne_top hfin.ne (heq ▸ le_self_add))
      ((add_comm _ _).trans heq.symm)
  simp_rw [hsub]
  have ht := ENNReal.Tendsto.sub (tendsto_const_nhds (x := κ.greenPotential f x))
    (hsum ▸ ENNReal.tendsto_nat_tsum fun k ↦ (κ.transitionOp^[k] f) x) (.inl hfin.ne)
  simpa [tsub_self] using ht

/-- Kernel-power integral form of `tendsto_transitionOp_iterate_greenPotential_zero`. -/
theorem tendsto_lintegral_pow_greenPotential_zero {f : S → ℝ≥0∞} (hf : Measurable f) {x : S}
    (hfin : κ.greenPotential f x < ∞) :
    Tendsto (fun n : ℕ ↦ ∫⁻ y, κ.greenPotential f y ∂((κ ^ n) x)) atTop (𝓝 0) := by
  simp_rw [← κ.transitionOp_iterate_eq_lintegral_pow (κ.measurable_greenPotential hf)]
  exact κ.tendsto_transitionOp_iterate_greenPotential_zero hf hfin

/-- `≠ ∞`-spelled form of `tendsto_lintegral_pow_greenPotential_zero`. -/
theorem tendsto_lintegral_pow_greenPotential_zero_of_ne_top {f : S → ℝ≥0∞} (hf : Measurable f)
    {x : S} (hfin : κ.greenPotential f x ≠ ∞) :
    Tendsto (fun n : ℕ ↦ ∫⁻ y, κ.greenPotential f y ∂((κ ^ n) x)) atTop (𝓝 0) :=
  κ.tendsto_lintegral_pow_greenPotential_zero hf hfin.lt_top

/-- For any `κ`-superharmonic `u`, `n ↦ (κ.transitionOp^[n] u) x` is antitone at every `x : S`. -/
theorem antitone_transitionOp_iterate_of_isSuperharmonic {u : S → ℝ≥0∞}
    (hu : κ.IsSuperharmonic u) (x : S) : Antitone fun n : ℕ ↦ (κ.transitionOp^[n] u) x :=
  antitone_nat_of_succ_le fun n ↦ by
    rw [iterate_succ, Function.comp_apply]; exact κ.transitionOp_iterate_mono n hu.2 x

/-- For any `κ`-superharmonic `u`, `(κ.transitionOp^[n] u) x` converges to `κ.harmonicTail u x`. -/
theorem tendsto_transitionOp_iterate_harmonicTail {u : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u)
    (x : S) : Tendsto (fun n : ℕ ↦ (κ.transitionOp^[n] u) x) atTop (𝓝 (κ.harmonicTail u x)) :=
  tendsto_atTop_iInf (κ.antitone_transitionOp_iterate_of_isSuperharmonic hu x)

/-- Whenever `κ.greenPotential f x < ∞`, `κ.harmonicTail (κ.greenPotential f) x = 0`. -/
theorem harmonicTail_greenPotential_eq_zero {f : S → ℝ≥0∞} (hf : Measurable f) {x : S}
    (hfin : κ.greenPotential f x < ∞) : κ.harmonicTail (κ.greenPotential f) x = 0 :=
  tendsto_nhds_unique
    (κ.tendsto_transitionOp_iterate_harmonicTail (κ.isSuperharmonic_greenPotential hf) x)
    (κ.tendsto_transitionOp_iterate_greenPotential_zero hf hfin)

/-- Whenever `u x < ∞`, the harmonic tail `κ.harmonicTail u x` is finite. -/
theorem harmonicTail_lt_top {u : S → ℝ≥0∞} {x : S} (hfin : u x < ∞) : κ.harmonicTail u x < ∞ :=
  (iInf_le (fun n : ℕ ↦ (κ.transitionOp^[n] u) x) 0).trans_lt hfin

/-- For finite-valued `κ`-superharmonic `u`, `κ.harmonicTail u` is `κ`-harmonic. -/
theorem isHarmonic_harmonicTail {u : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u)
    (hfin : ∀ x, u x < ∞) : κ.IsHarmonic (κ.harmonicTail u) := by
  refine ⟨Measurable.iInf fun n ↦ κ.measurable_transitionOp_iterate hu.1 n, fun x ↦ ?_⟩
  have htend := κ.tendsto_transitionOp_iterate_harmonicTail hu
  have hlim := lintegral_tendsto_of_tendsto_of_antitone
    (fun n ↦ (κ.measurable_transitionOp_iterate hu.1 n).aemeasurable)
    (Eventually.of_forall (κ.antitone_transitionOp_iterate_of_isSuperharmonic hu))
    (((hu.2 x).trans_lt (hfin x)).ne) (Eventually.of_forall htend)
  rw [show (fun n : ℕ ↦ ∫⁻ y, (κ.transitionOp^[n] u) y ∂(κ x)) =
      fun n : ℕ ↦ (κ.transitionOp^[n + 1] u) x from
    funext fun n ↦ by rw [iterate_succ', Function.comp_apply, transitionOp_apply]] at hlim
  exact tendsto_nhds_unique hlim ((tendsto_add_atTop_iff_nat 1).mpr (htend x))

/-- For any transition kernel `κ` and measurable `u`, `κ.rieszCharge u` is measurable. -/
@[fun_prop] theorem measurable_rieszCharge {u : S → ℝ≥0∞} (hu : Measurable u) :
    Measurable (κ.rieszCharge u) := hu.sub (κ.measurable_transitionOp hu)

/-- Whenever `u x < ∞`, the Riesz charge `κ.rieszCharge u x` is finite. -/
theorem rieszCharge_lt_top {u : S → ℝ≥0∞} {x : S} (hfin : u x < ∞) : κ.rieszCharge u x < ∞ :=
  tsub_le_self.trans_lt hfin

/-- **Discrete Riesz decomposition**: `u x = κ.greenPotential (κ.rieszCharge u) x +
κ.harmonicTail u x` for every `κ`-superharmonic `u : S → ℝ≥0∞`. -/
theorem riesz_decomposition {u : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u) (x : S) :
    u x = κ.greenPotential (κ.rieszCharge u) x + κ.harmonicTail u x := by
  have hc_meas := κ.measurable_rieszCharge hu.1
  have htel := κ.iterate_telescoping hc_meas
    (funext fun y ↦ (tsub_add_cancel_of_le (hu.2 y)).symm)
  have hsum_lim : Tendsto
      (fun N : ℕ ↦ ∑ k ∈ Finset.range N, (κ.transitionOp^[k] (κ.rieszCharge u)) x)
      atTop (𝓝 (κ.greenPotential (κ.rieszCharge u) x)) :=
    (κ.greenPotential_eq_tsum_transitionOp_iterate hc_meas x) ▸ ENNReal.tendsto_nat_tsum _
  have hadd_lim := hsum_lim.add (κ.tendsto_transitionOp_iterate_harmonicTail hu x)
  simp_rw [← fun N ↦ htel N x] at hadd_lim
  exact tendsto_nhds_unique tendsto_const_nhds hadd_lim

/-- Finite-valued Riesz decomposition (`∀ x, u x < ∞`) with harmonicity and finiteness bounds. -/
theorem riesz_decomposition_of_lt_top {u : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u)
    (hfin : ∀ x, u x < ∞) :
    κ.IsHarmonic (κ.harmonicTail u) ∧ (∀ x, κ.rieszCharge u x < ∞) ∧
      (∀ x, κ.harmonicTail u x < ∞) ∧
      ∀ x, u x = κ.greenPotential (κ.rieszCharge u) x + κ.harmonicTail u x :=
  ⟨κ.isHarmonic_harmonicTail hu hfin, fun x ↦ κ.rieszCharge_lt_top (hfin x),
    fun x ↦ κ.harmonicTail_lt_top (hfin x), κ.riesz_decomposition hu⟩

/-- `≠ ∞`-spelled finite-valued Riesz decomposition. -/
theorem riesz_decomposition_of_ne_top {u : S → ℝ≥0∞} (hu : κ.IsSuperharmonic u)
    (hfin : ∀ x, u x ≠ ∞) :
    κ.IsHarmonic (κ.harmonicTail u) ∧ (∀ x, κ.rieszCharge u x < ∞) ∧
      (∀ x, κ.harmonicTail u x < ∞) ∧
      ∀ x, u x = κ.greenPotential (κ.rieszCharge u) x + κ.harmonicTail u x :=
  κ.riesz_decomposition_of_lt_top hu fun x ↦ (hfin x).lt_top

/-- **Uniqueness of the discrete Riesz decomposition**: if `∀ x, u x < ∞` and
`u = κ.greenPotential f + h` with `Measurable f` and `κ.IsHarmonic h`, then `f = κ.rieszCharge u`
and `h = κ.harmonicTail u`. -/
theorem eq_rieszCharge_and_harmonicTail {u f h : S → ℝ≥0∞} (hfin : ∀ x, u x < ∞)
    (hf : Measurable f) (hh : κ.IsHarmonic h) (hrep : ∀ x, u x = κ.greenPotential f x + h x) :
    f = κ.rieszCharge u ∧ h = κ.harmonicTail u := by
  have hu_eq : u = κ.greenPotential f + h := funext hrep
  have hu_sup : κ.IsSuperharmonic u :=
    hu_eq ▸ (κ.isSuperharmonic_greenPotential hf).add hh.isSuperharmonic
  have hf_eq : f = κ.rieszCharge u := funext fun x ↦ by
    have hPu : κ.transitionOp u x = κ.transitionOp (κ.greenPotential f) x + h x := by
      rw [hu_eq, κ.transitionOp_add (κ.measurable_greenPotential hf), Pi.add_apply, hh.2 x]
    have hux : u x = f x + κ.transitionOp u x := by
      rw [hrep x, κ.greenPotential_eq_add_transitionOp hf x, add_assoc, ← hPu]
    exact ENNReal.eq_sub_of_add_eq (((hu_sup.2 x).trans_lt (hfin x)).ne) hux.symm
  refine ⟨hf_eq, funext fun x ↦ (ENNReal.add_right_inj
    (hf_eq ▸ le_self_add.trans_lt (hrep x ▸ hfin x)).ne).mp ?_⟩
  rw [← hf_eq, ← hrep x, κ.riesz_decomposition hu_sup x, hf_eq]

/-- `ℝ≥0`-valued specialization of `eq_rieszCharge_and_harmonicTail`. -/
theorem eq_rieszCharge_and_harmonicTail_coe {u : S → ℝ≥0} {f h : S → ℝ≥0∞} (hf : Measurable f)
    (hh : κ.IsHarmonic h) (hrep : ∀ x, (u x : ℝ≥0∞) = κ.greenPotential f x + h x) :
    f = κ.rieszCharge (fun x ↦ (u x : ℝ≥0∞)) ∧ h = κ.harmonicTail (fun x ↦ (u x : ℝ≥0∞)) :=
  κ.eq_rieszCharge_and_harmonicTail (fun _ ↦ ENNReal.coe_lt_top) hf hh hrep

end RieszDecomposition

/-! ### 3. Hitting probabilities, exterior Dirichlet problem, and Doob $h$-transforms -/

section HittingAndDoob

variable {S : Type*} [MeasurableSpace S]

/-- The **entrance hitting probability** `p_A(x) = ℙ_x(H_A < ∞)` of `A : Set S` from `x : S`. -/
noncomputable def entranceProb (κ : Kernel S S) [IsMarkovKernel κ] (A : Set S) (x : S) : ℝ≥0∞ :=
  markovChainLaw (Measure.dirac x) κ {ω | hittingAfter (fun n ω ↦ ω n) A 0 ω ≠ ⊤}

/-- Definitional unfolding of `ProbabilityTheory.Kernel.entranceProb`. -/
theorem entranceProb_def (κ : Kernel S S) [IsMarkovKernel κ] (A : Set S) (x : S) :
    κ.entranceProb A x =
      markovChainLaw (Measure.dirac x) κ {ω | hittingAfter (fun n ω ↦ ω n) A 0 ω ≠ ⊤} := rfl

/-- Every entrance hitting probability is bounded above by `1`. -/
theorem entranceProb_le_one (κ : Kernel S S) [IsMarkovKernel κ] (A : Set S) (x : S) :
    κ.entranceProb A x ≤ 1 := prob_le_one

/-- The entrance hitting probability of the empty set is zero. -/
@[simp, grind =] theorem entranceProb_empty (κ : Kernel S S) [IsMarkovKernel κ] (x : S) :
    κ.entranceProb ∅ x = 0 := by simp [entranceProb_def]

/-- The entrance hitting probability of the whole state space is one. -/
@[simp, grind =] theorem entranceProb_univ (κ : Kernel S S) [IsMarkovKernel κ] (x : S) :
    κ.entranceProb Set.univ x = 1 := by simp [entranceProb_def]

/-- Measurability of `{x : S | 0 < h x ∧ h x < ∞ ∧ κ.transitionOp h x = h x}` for measurable `h`. -/
theorem measurableSet_doobLocus (κ : Kernel S S) {h : S → ℝ≥0∞} (hh : Measurable h) :
    MeasurableSet {x : S | 0 < h x ∧ h x < ∞ ∧ κ.transitionOp h x = h x} :=
  (hh measurableSet_Ioi).inter
    ((hh measurableSet_Iio).inter (measurableSet_eq_fun (κ.measurable_transitionOp hh) hh))

/-- The **Doob $h$-transform** `κ^h` of an s-finite transition kernel `κ : Kernel S S` along
`h : S → ℝ≥0∞`: on `{x | 0 < h x ∧ h x < ∞ ∧ κ.transitionOp h x = h x}` (when `h` is measurable),
`(κ^h)(x, B) = (h x)⁻¹ * ∫⁻ y in B, h y ∂(κ x)`; otherwise `(κ^h)(x, ·) = Measure.dirac x`. -/
noncomputable def doobTransform (κ : Kernel S S) [IsSFiniteKernel κ] (h : S → ℝ≥0∞) :
    Kernel S S := by
  classical
  exact if hh : Measurable h then
    Kernel.piecewise (κ.measurableSet_doobLocus hh)
      (Kernel.withDensity κ fun x y ↦ (h x)⁻¹ * h y) Kernel.id
  else Kernel.id

/-- Definitional unfolding of `ProbabilityTheory.Kernel.doobTransform`. -/
theorem doobTransform_def (κ : Kernel S S) [IsSFiniteKernel κ] (h : S → ℝ≥0∞)
    [Decidable (Measurable h)] :
    κ.doobTransform h = if hh : Measurable h then
      Kernel.piecewise (κ.measurableSet_doobLocus hh)
        (Kernel.withDensity κ fun x y ↦ (h x)⁻¹ * h y) Kernel.id
    else Kernel.id := by
  change @dite _ (Measurable h) (Classical.propDecidable _)
    (fun hh ↦ Kernel.piecewise (κ.measurableSet_doobLocus hh)
      (Kernel.withDensity κ fun x y ↦ (h x)⁻¹ * h y) Kernel.id) (fun _ ↦ Kernel.id) = _
  congr

/-- Evaluation of `κ.doobTransform h` on the positive finite harmonic locus of measurable `h`. -/
theorem doobTransform_apply_of_mem (κ : Kernel S S) [IsSFiniteKernel κ] {h : S → ℝ≥0∞}
    (hh : Measurable h) {x : S} (hx : 0 < h x ∧ h x < ∞ ∧ κ.transitionOp h x = h x) {B : Set S}
    (hB : MeasurableSet B) :
    (κ.doobTransform h) x B = (h x)⁻¹ * ∫⁻ y in B, h y ∂(κ x) := by
  classical
  have hmeas : Measurable (uncurry fun a b : S ↦ (h a)⁻¹ * h b) :=
    (hh.comp measurable_fst).inv.mul (hh.comp measurable_snd)
  have hx_mem : x ∈ {z : S | 0 < h z ∧ h z < ∞ ∧ κ.transitionOp h z = h z} := hx
  rw [doobTransform_def, dif_pos hh, Kernel.piecewise_apply', if_pos hx_mem,
    Kernel.withDensity_apply _ hmeas, withDensity_apply _ hB, lintegral_const_mul _ hh]

/-- Fallback `(κ.doobTransform h) x = Measure.dirac x` outside the harmonic locus. -/
theorem doobTransform_eq_dirac_of_not_mem (κ : Kernel S S) [IsSFiniteKernel κ] {h : S → ℝ≥0∞}
    {x : S} (hx : ¬ (0 < h x ∧ h x < ∞ ∧ κ.transitionOp h x = h x)) :
    (κ.doobTransform h) x = Measure.dirac x := by
  classical
  rw [doobTransform_def]; split_ifs with hh
  · have hx_not : x ∉ {z : S | 0 < h z ∧ h z < ∞ ∧ κ.transitionOp h z = h z} := hx
    rw [Kernel.piecewise_apply, if_neg hx_not, Kernel.id_apply]
  · exact Kernel.id_apply x

/-- `κ.doobTransform h` is unconditionally a Markov transition kernel. -/
instance instIsMarkovKernelDoobTransform (κ : Kernel S S) [IsSFiniteKernel κ] (h : S → ℝ≥0∞) :
    IsMarkovKernel (κ.doobTransform h) := by
  refine ⟨fun x ↦ ⟨?_⟩⟩
  by_cases hh : Measurable h
  · by_cases hx : 0 < h x ∧ h x < ∞ ∧ κ.transitionOp h x = h x
    · rw [κ.doobTransform_apply_of_mem hh hx .univ, Measure.restrict_univ]
      change (h x)⁻¹ * κ.transitionOp h x = 1
      rw [hx.2.2, ENNReal.inv_mul_cancel hx.1.ne' hx.2.1.ne]
    · rw [κ.doobTransform_eq_dirac_of_not_mem hx, measure_univ]
  · classical rw [doobTransform_def, dif_neg hh, Kernel.id_apply, measure_univ]

/-! #### Exterior Dirichlet characterization of `entranceProb` -/

private lemma ae_eval_zero_mem (κ : Kernel S S) [IsMarkovKernel κ] {A : Set S}
    (hA : MeasurableSet A) {x : S} (hx : x ∈ A) :
    ∀ᵐ ω ∂markovChainLaw (Measure.dirac x) κ, ω 0 ∈ A :=
  (ae_map_iff (f := fun ω : ℕ → S => ω 0) (p := fun y : S => y ∈ A)
    (measurable_pi_apply 0).aemeasurable hA).mp
    (by rw [markovChainLaw_map_eval_zero]; exact (mem_ae_dirac_iff hA).mpr hx)

private lemma markovChainLaw_shift_one_apply (κ : Kernel S S) [IsMarkovKernel κ] {E : Set (ℕ → S)}
    (hE : MeasurableSet E) (x : S) :
    markovChainLaw (Measure.dirac x) κ ((shift S)^[1] ⁻¹' E) =
      κ.transitionOp (fun y ↦ markovChainLaw (Measure.dirac y) κ E) x := by
  rw [← Measure.map_apply (measurable_shift_iterate 1) hE,
    Measure.markovChainLaw_map_shift_iterate, pow_one, Measure.dirac_bind κ.measurable,
    Measure.markovChainLaw_eq_comp, Measure.bind_apply hE κ.markovChainKernel.aemeasurable]
  simp_rw [markovChainKernel_apply]; rfl

/-- For a Markov kernel `κ` and measurable target set `A`, `κ.entranceProb A` is measurable. -/
@[fun_prop]
theorem measurable_entranceProb (κ : Kernel S S) [IsMarkovKernel κ] {A : Set S}
    (hA : MeasurableSet A) : Measurable (κ.entranceProb A) := by
  have heq : κ.entranceProb A = fun x ↦
      κ.markovChainKernel x {ω | hittingAfter (fun n ω ↦ ω n) A 0 ω ≠ ⊤} :=
    funext fun x ↦ by rw [entranceProb_def, markovChainKernel_apply]
  exact heq ▸ κ.markovChainKernel.measurable_coe (measurableSet_hittingAfter_coord_ne_top hA 0)

/-- **Dirichlet boundary condition.** For `x ∈ A` (`MeasurableSet A`), `κ.entranceProb A x = 1`. -/
theorem entranceProb_eq_one_of_mem (κ : Kernel S S) [IsMarkovKernel κ] {A : Set S}
    (hA : MeasurableSet A) {x : S} (hx : x ∈ A) : κ.entranceProb A x = 1 := by
  refine (prob_compl_eq_zero_iff (measurableSet_hittingAfter_coord_ne_top hA 0)).mp
    (measure_eq_zero_iff_ae_notMem.mpr ?_)
  filter_upwards [κ.ae_eval_zero_mem hA hx] with ω hω hnot
  exact hnot (ne_top_of_le_ne_top WithTop.coe_ne_top (hittingAfter_le_of_mem le_rfl hω))

/-- **Exterior harmonicity**: for `x ∉ A` (`MeasurableSet A`),
`κ.entranceProb A x = κ.transitionOp (κ.entranceProb A) x`. -/
theorem entranceProb_eq_transitionOp_of_notMem (κ : Kernel S S) [IsMarkovKernel κ] {A : Set S}
    (hA : MeasurableSet A) {x : S} (hx : x ∉ A) :
    κ.entranceProb A x = κ.transitionOp (κ.entranceProb A) x := by
  have hcongr : markovChainLaw (Measure.dirac x) κ
      {ω | hittingAfter (fun n ω ↦ ω n) A 0 ω ≠ ⊤} =
      markovChainLaw (Measure.dirac x) κ
        ((shift S)^[1] ⁻¹' {ω | hittingAfter (fun n ω ↦ ω n) A 0 ω ≠ ⊤}) := by
    refine measure_congr ?_
    filter_upwards [κ.ae_eval_zero_mem hA.compl hx] with ω hω
    apply propext
    change (hittingAfter (fun n ω ↦ ω n) A 0 ω ≠ ⊤) ↔
      (hittingAfter (fun n ω ↦ ω n) A 0 (shift S ω) ≠ ⊤)
    simp only [ne_eq,
      hittingAfter_eq_top_iff, not_forall, not_not, zero_le]
    exact ⟨fun ⟨j, _, hjA⟩ ↦ if hj0 : j = 0 then absurd (hj0 ▸ hjA) hω
      else ⟨j - 1, trivial,
        by simpa [shift_apply, Nat.sub_add_cancel (Nat.pos_of_ne_zero hj0)] using hjA⟩,
      fun ⟨j, _, hjA⟩ ↦ ⟨j + 1, trivial, by simpa [shift_apply] using hjA⟩⟩
  rw [entranceProb_def, hcongr,
    κ.markovChainLaw_shift_one_apply (measurableSet_hittingAfter_coord_ne_top hA 0) x]; rfl

/-- For a Markov kernel `κ` and measurable `A`, `κ.entranceProb A` is `κ`-superharmonic. -/
theorem isSuperharmonic_entranceProb (κ : Kernel S S) [IsMarkovKernel κ] {A : Set S}
    (hA : MeasurableSet A) : κ.IsSuperharmonic (κ.entranceProb A) := by
  refine ⟨κ.measurable_entranceProb hA, fun x ↦ ?_⟩
  by_cases hx : x ∈ A
  · rw [κ.entranceProb_eq_one_of_mem hA hx]
    exact (κ.transitionOp_mono (κ.entranceProb_le_one A) x).trans_eq (by simp)
  · exact (κ.entranceProb_eq_transitionOp_of_notMem hA hx).symm.le

/-- **Minimal exterior Dirichlet property**: if `1 ≤ v` on `A` (`MeasurableSet A`) and
`κ.transitionOp v ≤ v` on `S \ A`, then `κ.entranceProb A ≤ v`. -/
theorem entranceProb_le_of_exterior_dirichlet (κ : Kernel S S) [IsMarkovKernel κ] {A : Set S}
    (hA : MeasurableSet A) {v : S → ℝ≥0∞}
    (hA_le : ∀ x ∈ A, 1 ≤ v x) (hsub : ∀ x ∉ A, κ.transitionOp v x ≤ v x) (x : S) :
    κ.entranceProb A x ≤ v x := by
  let E : ℕ → Set (ℕ → S) := fun N ↦ {ω | hittingAfter (fun n ω ↦ ω n) A 0 ω ≤ (N : WithTop ℕ)}
  have hE_meas : ∀ N, MeasurableSet (E N) := fun N ↦
    Filtration.le _ N _ ((Filtration.adapted_piLE.isStoppingTime_hittingAfter (n := 0) hA) N)
  have hE_mono : Monotone E := fun m n hmn ω hω ↦ hω.trans (WithTop.coe_le_coe.mpr hmn)
  have hE_iUnion : (⋃ N : ℕ, E N) = {ω | hittingAfter (fun n ω ↦ ω n) A 0 ω ≠ ⊤} := by
    ext ω; simp only [mem_iUnion, E, mem_ofPred_eq, ne_eq]
    exact ⟨fun ⟨N, hN⟩ ↦ ne_top_of_le_ne_top WithTop.coe_ne_top hN,
      fun hne ↦ let ⟨N, hN⟩ := WithTop.ne_top_iff_exists.mp hne; ⟨N, hN.symm.le⟩⟩
  let p : ℕ → S → ℝ≥0∞ := fun N y ↦ markovChainLaw (Measure.dirac y) κ (E N)
  have hp_le : ∀ N y, p N y ≤ v y := fun N ↦ by
    induction N with
    | zero =>
      intro y; by_cases hy : y ∈ A
      · exact prob_le_one.trans (hA_le y hy)
      · refine (le_of_eq (a := p 0 y) (b := 0) ?_).trans bot_le
        rw [measure_eq_zero_iff_ae_notMem]
        filter_upwards [κ.ae_eval_zero_mem hA.compl hy] with ω hω hmem
        obtain ⟨j, hj0, hjA⟩ := (hittingAfter_bot_le_iff (i := 0) (ω := ω)).mp hmem
        exact hω (Nat.eq_zero_of_le_zero hj0 ▸ hjA)
    | succ N ih =>
      intro y; by_cases hy : y ∈ A
      · exact prob_le_one.trans (hA_le y hy)
      · have hcongr : p (N + 1) y =
            markovChainLaw (Measure.dirac y) κ ((shift S)^[1] ⁻¹' E N) := by
          refine measure_congr ?_
          filter_upwards [κ.ae_eval_zero_mem hA.compl hy] with ω hω
          apply propext
          change (hittingAfter (fun n ω ↦ ω n) A ⊥ ω ≤ WithTop.some (N + 1)) ↔
            (hittingAfter (fun n ω ↦ ω n) A ⊥ (shift S ω) ≤ WithTop.some N)
          rw [hittingAfter_bot_le_iff, hittingAfter_bot_le_iff]
          exact ⟨fun ⟨j, _, hjA⟩ ↦ if hj0 : j = 0 then absurd (hj0 ▸ hjA) hω
            else ⟨j - 1, by omega,
              by simpa [shift_apply, Nat.sub_add_cancel (Nat.pos_of_ne_zero hj0)] using hjA⟩,
            fun ⟨j, _, hjA⟩ ↦ ⟨j + 1, by omega, by simpa [shift_apply] using hjA⟩⟩
        rw [hcongr, κ.markovChainLaw_shift_one_apply (hE_meas N) y]
        exact (lintegral_mono ih).trans (hsub y hy)
  rw [entranceProb_def, ← hE_iUnion, hE_mono.measure_iUnion]
  exact iSup_le fun N ↦ hp_le N x

/-- `κ.entranceProb A` is the least measurable exterior Dirichlet supersolution for `A`. -/
theorem isLeast_entranceProb (κ : Kernel S S) [IsMarkovKernel κ] {A : Set S}
    (hA : MeasurableSet A) :
    IsLeast {v : S → ℝ≥0∞ | Measurable v ∧ (∀ x ∈ A, 1 ≤ v x) ∧
      ∀ x ∉ A, κ.transitionOp v x ≤ v x} (κ.entranceProb A) :=
  ⟨⟨κ.measurable_entranceProb hA,
      fun _ hx ↦ (κ.entranceProb_eq_one_of_mem hA hx).ge,
      fun _ hx ↦ (κ.entranceProb_eq_transitionOp_of_notMem hA hx).symm.le⟩,
    fun _ hv ↦ κ.entranceProb_le_of_exterior_dirichlet hA hv.2.1 hv.2.2⟩

/-! #### Doob $h$-transform semigroup powers, harmonic conjugation, and path tilting -/

/-- **Doob $h$-transform semigroup power identity** for positive finite `κ`-harmonic `h` and
measurable `g : S → ℝ≥0∞`. -/
theorem lintegral_doobTransform_pow (κ : Kernel S S) [IsSFiniteKernel κ] {h : S → ℝ≥0∞}
    (hh : κ.IsHarmonic h) (hpos : ∀ x, 0 < h x) (hfin : ∀ x, h x < ∞)
    {g : S → ℝ≥0∞} (hg : Measurable g) (n : ℕ) (x : S) :
    ∫⁻ y, g y ∂((κ.doobTransform h ^ n) x) = (h x)⁻¹ * ∫⁻ y, g y * h y ∂((κ ^ n) x) := by
  have hmeas_dens : Measurable (uncurry fun a b : S ↦ (h a)⁻¹ * h b) :=
    (hh.1.comp measurable_fst).inv.mul (hh.1.comp measurable_snd)
  have hd_eq : ∀ z, (κ.doobTransform h) z =
      Kernel.withDensity κ (fun a b ↦ (h a)⁻¹ * h b) z := fun z ↦ by
    classical
    have hz : z ∈ {w : S | 0 < h w ∧ h w < ∞ ∧ κ.transitionOp h w = h w} := ⟨hpos z, hfin z, hh.2 z⟩
    rw [doobTransform_def, dif_pos hh.1, Kernel.piecewise_apply, if_pos hz]
  induction n generalizing x with
  | zero =>
    rw [pow_zero, pow_zero, Kernel.one_def, Kernel.id_apply, lintegral_dirac' _ hg,
      lintegral_dirac' (f := fun y ↦ g y * h y) _ (hg.mul hh.1), mul_comm (g x), ← mul_assoc,
      ENNReal.inv_mul_cancel (hpos x).ne' (hfin x).ne, one_mul]
  | succ n ih =>
    rw [Kernel.pow_add, pow_one, Kernel.lintegral_comp _ _ _ hg]; simp_rw [ih]
    have hm_int : Measurable (fun b ↦ ∫⁻ y, g y * h y ∂((κ ^ n) b)) :=
      (κ ^ n).measurable_transitionOp (hg.mul hh.1)
    have hm_inner : Measurable (fun b ↦ (h b)⁻¹ * ∫⁻ y, g y * h y ∂((κ ^ n) b)) :=
      hh.1.inv.mul hm_int
    rw [hd_eq x, Kernel.lintegral_withDensity κ hmeas_dens x hm_inner]
    simp_rw [show ∀ y, ((h x)⁻¹ * h y) * ((h y)⁻¹ * ∫⁻ z, g z * h z ∂((κ ^ n) y)) =
        (h x)⁻¹ * ∫⁻ z, g z * h z ∂((κ ^ n) y) from fun y ↦ by
      rw [mul_assoc, ← mul_assoc (h y), ENNReal.mul_inv_cancel (hpos y).ne' (hfin y).ne, one_mul]]
    rw [lintegral_const_mul _ hm_int,
      ← Kernel.lintegral_comp (g := fun y ↦ g y * h y) (κ ^ n) κ x (hg.mul hh.1),
      Kernel.pow_add, pow_one]

/-- Single-step transition operator conjugation under `κ.doobTransform h`. -/
theorem transitionOp_doobTransform (κ : Kernel S S) [IsSFiniteKernel κ] {h : S → ℝ≥0∞}
    (hh : κ.IsHarmonic h) (hpos : ∀ x, 0 < h x) (hfin : ∀ x, h x < ∞)
    {u : S → ℝ≥0∞} (hu : Measurable u) (x : S) :
    (κ.doobTransform h).transitionOp u x = (h x)⁻¹ * κ.transitionOp (fun y ↦ h y * u y) x := by
  simpa only [pow_one, transitionOp_apply, mul_comm (u _)] using
    κ.lintegral_doobTransform_pow hh hpos hfin hu 1 x

/-- **Doob $h$-transform harmonicity conjugation.** For a strictly positive finite `κ`-harmonic `h`,
measurable `u : S → ℝ≥0∞` is `(κ.doobTransform h)`-harmonic iff `x ↦ h x * u x` is `κ`-harmonic. -/
theorem isHarmonic_doobTransform_iff (κ : Kernel S S) [IsSFiniteKernel κ] {h : S → ℝ≥0∞}
    (hh : κ.IsHarmonic h) (hpos : ∀ x, 0 < h x) (hfin : ∀ x, h x < ∞)
    {u : S → ℝ≥0∞} (hu : Measurable u) :
    (κ.doobTransform h).IsHarmonic u ↔ κ.IsHarmonic (fun x ↦ h x * u x) := by
  rw [isHarmonic_iff, isHarmonic_iff]
  refine ⟨fun ⟨_, heq⟩ ↦ ⟨hh.1.mul hu, fun x ↦ ?_⟩, fun ⟨_, heq⟩ ↦ ⟨hu, fun x ↦ ?_⟩⟩
  · have hx := heq x; rw [κ.transitionOp_doobTransform hh hpos hfin hu x] at hx
    calc κ.transitionOp (fun y ↦ h y * u y) x
        = h x * ((h x)⁻¹ * κ.transitionOp (fun y ↦ h y * u y) x) := by
          rw [← mul_assoc, ENNReal.mul_inv_cancel (hpos x).ne' (hfin x).ne, one_mul]
      _ = h x * u x := by rw [hx]
  · rw [κ.transitionOp_doobTransform hh hpos hfin hu x, heq x, ← mul_assoc,
      ENNReal.inv_mul_cancel (hpos x).ne' (hfin x).ne, one_mul]

/-- **Doob $h$-transform superharmonicity conjugation** for positive finite `κ`-harmonic `h`. -/
theorem isSuperharmonic_doobTransform_iff (κ : Kernel S S) [IsSFiniteKernel κ] {h : S → ℝ≥0∞}
    (hh : κ.IsHarmonic h) (hpos : ∀ x, 0 < h x) (hfin : ∀ x, h x < ∞)
    {u : S → ℝ≥0∞} (hu : Measurable u) :
    (κ.doobTransform h).IsSuperharmonic u ↔ κ.IsSuperharmonic (fun x ↦ h x * u x) := by
  rw [isSuperharmonic_iff, isSuperharmonic_iff]
  refine ⟨fun ⟨_, hle⟩ ↦ ⟨hh.1.mul hu, fun x ↦ ?_⟩, fun ⟨_, hle⟩ ↦ ⟨hu, fun x ↦ ?_⟩⟩
  · have hx := hle x; rw [κ.transitionOp_doobTransform hh hpos hfin hu x] at hx
    calc κ.transitionOp (fun y ↦ h y * u y) x
        = h x * ((h x)⁻¹ * κ.transitionOp (fun y ↦ h y * u y) x) := by
          rw [← mul_assoc, ENNReal.mul_inv_cancel (hpos x).ne' (hfin x).ne, one_mul]
      _ ≤ h x * u x := mul_le_mul_right hx (h x)
  · rw [κ.transitionOp_doobTransform hh hpos hfin hu x]
    exact (mul_le_mul_right (hle x) (h x)⁻¹).trans_eq
      (by rw [← mul_assoc, ENNReal.inv_mul_cancel (hpos x).ne' (hfin x).ne, one_mul])

/-- **Finite-trajectory cylinder tilting under `doobTransform`**: on a space with measurable
singletons, the `(N + 1)`-step cylinder probability of `w` from `x₀` under `κ.doobTransform h`
equals `(h (w (Fin.last N)) / h x₀)` times that under `κ`. -/
theorem markovChainLaw_doobTransform_map_prefix_apply_singleton
    (κ : Kernel S S) [IsMarkovKernel κ] [MeasurableSingletonClass S]
    {h : S → ℝ≥0∞} (hh : κ.IsHarmonic h) (hpos : ∀ x, 0 < h x) (hfin : ∀ x, h x < ∞)
    (N : ℕ) (x₀ : S) (w : Fin (N + 1) → S) :
    ((markovChainLaw (Measure.dirac x₀) (κ.doobTransform h)).map fun ω (i : Fin (N + 1)) ↦ ω i.1)
        {w} = (h (w (Fin.last N)) / h x₀) *
      ((markovChainLaw (Measure.dirac x₀) κ).map fun ω (i : Fin (N + 1)) ↦ ω i.1) {w} := by
  rw [markovChainLaw_map_prefix_apply_singleton, markovChainLaw_map_prefix_apply_singleton]
  have hd_sing : ∀ a b : S, (κ.doobTransform h) a {b} = (h b / h a) * κ a {b} := fun a b ↦ by
    rw [κ.doobTransform_apply_of_mem hh.1 ⟨hpos a, hfin a, hh.2 a⟩ (measurableSet_singleton b),
      ← lintegral_indicator (measurableSet_singleton b),
      show ({b} : Set S).indicator h = ({b} : Set S).indicator (fun _ ↦ h b) by
        ext y; by_cases hy : y = b <;> simp [hy],
      lintegral_indicator (measurableSet_singleton b), MeasureTheory.setLIntegral_const,
      div_eq_mul_inv]; ring
  by_cases hw0 : w 0 = x₀
  · subst hw0
    simp only [Measure.dirac_apply' _ (measurableSet_singleton _), mem_singleton_iff,
      indicator_of_mem, Pi.one_apply, one_mul]
    simp_rw [hd_sing, Finset.prod_mul_distrib]; congr 1
    have hprod : ∀ (m : ℕ) (v : Fin (m + 1) → S),
        (∏ i : Fin m, h (v i.succ) / h (v i.castSucc)) = h (v (Fin.last m)) / h (v 0) := fun m ↦ by
      induction m with
      | zero =>
        intro v; rw [Finset.univ_eq_empty, Finset.prod_empty, Fin.last_zero,
          ENNReal.div_self (hpos (v 0)).ne' (hfin (v 0)).ne]
      | succ m ihm =>
        intro v
        have hi := ihm (Fin.init v); simp only [Fin.init, Fin.castSucc_zero] at hi
        have hinit : ∏ i : Fin m, h (v i.castSucc.succ) / h (v i.castSucc.castSucc) =
            h (v (Fin.last m).castSucc) / h (v 0) :=
          (Finset.prod_congr rfl fun i _ ↦ by rw [Fin.castSucc_succ]).trans hi
        rw [Fin.prod_univ_castSucc, hinit, Fin.succ_last m]
        set a := h (v 0); set b := h (v (Fin.last m).castSucc); set c := h (v (Fin.last (m + 1)))
        rw [div_eq_mul_inv, div_eq_mul_inv, div_eq_mul_inv, mul_comm b a⁻¹,
          mul_assoc a⁻¹ b (c * b⁻¹), mul_comm c b⁻¹, ← mul_assoc b b⁻¹ c,
          ENNReal.mul_inv_cancel (hpos _).ne' (hfin _).ne, one_mul, mul_comm]
    exact hprod N w
  · have hnot : x₀ ∉ ({w 0} : Set S) := Ne.symm hw0
    simp only [Measure.dirac_apply' _ (measurableSet_singleton _),
      indicator_of_notMem hnot, zero_mul, mul_zero]

end HittingAndDoob

/-! ### 4. Non-vacuity and separation witnesses -/

section Witnesses

private lemma half_absorbingChain_transitionOp :
    let κ := absorbingChain ⟨(2 : ℝ)⁻¹, by norm_num⟩
    κ.transitionOp (fun b ↦ if b then 1 else 3) false = 2 ∧
      κ.transitionOp (fun b ↦ if b then 1 else 3) true = 1 ∧
      κ.transitionOp (fun b ↦ if b then 3 else 1) false = 2 := by
  let p : unitInterval := ⟨(2 : ℝ)⁻¹, by norm_num⟩
  let κ := absorbingChain p
  have hp_f : κ false {false} = 2⁻¹ := by
    have hp : ((unitInterval.toNNReal p : ℝ≥0) : ℝ≥0∞) = 2⁻¹ := by
      rw [← ENNReal.ofReal_coe_nnreal]; change ENNReal.ofReal (2 : ℝ)⁻¹ = 2⁻¹
      rw [ENNReal.ofReal_inv_of_pos (by norm_num), ENNReal.ofReal_ofNat]
    have h1 := absorbingChain_pow_false_false p 1; rwa [pow_one, pow_one, hp] at h1
  have hp_t : κ false {true} = 2⁻¹ := by
    rw [show ({true} : Set Bool) = ({false} : Set Bool)ᶜ by ext b; cases b <;> simp,
      measure_compl (measurableSet_singleton _) (measure_ne_top _ _), measure_univ, hp_f,
      ← ENNReal.inv_two_add_inv_two, ENNReal.add_sub_cancel_left (by simp)]
  have h2 : (2 : ℝ≥0∞)⁻¹ + 3 * 2⁻¹ = 2 := by
    rw [show (2 : ℝ≥0∞)⁻¹ + 3 * 2⁻¹ = 2 * 2⁻¹ + 2 * 2⁻¹ by ring,
      ENNReal.mul_inv_cancel (by norm_num) (by simp)]; norm_num
  refine ⟨?_, ?_, ?_⟩
  · rw [transitionOp_apply, lintegral_fintype, Fintype.sum_bool, hp_f, hp_t]; simpa using h2
  · rw [transitionOp_apply, show κ true = Measure.dirac true from absorbingChain_true p]; simp
  · rw [transitionOp_apply, lintegral_fintype, Fintype.sum_bool, hp_f, hp_t]
    simpa [add_comm] using h2

/-- Positive and negative witnesses on `Bool` for `IsHarmonic` and `IsSuperharmonic`: under
`absorbingChain (1/2)`, a harmonic function, a strictly superharmonic function, and a
non-superharmonic function exist. -/
theorem exists_bool_isHarmonic_and_not_isHarmonic :
    ∃ (κ : Kernel Bool Bool) (h u v : Bool → ℝ≥0∞), IsMarkovKernel κ ∧
      κ.IsHarmonic h ∧ ¬ κ.IsHarmonic u ∧ κ.IsSuperharmonic u ∧ ¬ κ.IsSuperharmonic v := by
  let κ : Kernel Bool Bool := absorbingChain ⟨(2 : ℝ)⁻¹, by norm_num⟩
  let u : Bool → ℝ≥0∞ := fun b ↦ if b then 1 else 3
  obtain ⟨hPu_false, hPu_true, hPv_false⟩ := half_absorbingChain_transitionOp
  refine ⟨κ, fun _ ↦ 1, u, fun b ↦ if b then 3 else 1, inferInstance, κ.isHarmonic_const 1,
    fun hhu ↦ ?_, ⟨.of_discrete, fun b ↦ ?_⟩, fun hsv ↦ ?_⟩
  · have heq := hhu.2 false; rw [hPu_false] at heq; simp [u] at heq
  · cases b
    · rw [hPu_false]; simp only [u, Bool.false_eq_true, ↓reduceIte]; norm_num
    · rw [hPu_true]; simp [u]
  · have hle := hsv.2 false; rw [hPv_false] at hle; simp at hle

/-- Positive and negative witnesses on `Bool` for `IsSubharmonic`: under `absorbingChain (1/2)`,
a strictly subharmonic function (`v false = 1`, `v true = 3`) and a non-subharmonic function
(`u false = 3`, `u true = 1`) exist. -/
theorem exists_bool_isSubharmonic_and_not_isSubharmonic :
    Nontrivial Bool ∧
      ∃ (κ : Kernel Bool Bool) (u v : Bool → ℝ≥0∞), IsMarkovKernel κ ∧
        κ.IsSubharmonic v ∧ ¬ κ.IsHarmonic v ∧ ¬ κ.IsSubharmonic u := by
  let p : unitInterval := ⟨(2 : ℝ)⁻¹, by norm_num⟩
  let κ : Kernel Bool Bool := absorbingChain p
  let u : Bool → ℝ≥0∞ := fun b ↦ if b then 1 else 3
  let v : Bool → ℝ≥0∞ := fun b ↦ if b then 3 else 1
  obtain ⟨hPu_false, _, hPv_false⟩ := half_absorbingChain_transitionOp
  have hPv_true : κ.transitionOp v true = 3 := by
    rw [transitionOp_apply, show κ true = Measure.dirac true from absorbingChain_true p]
    simp [v]
  refine ⟨inferInstance, κ, u, v, inferInstance, ⟨.of_discrete, fun b ↦ ?_⟩, fun hhv ↦ ?_,
    fun hsu ↦ ?_⟩
  · cases b
    · rw [hPv_false]; simp only [v, Bool.false_eq_true, ↓reduceIte]; norm_num
    · rw [hPv_true]; simp [v]
  · have heq := hhv.2 false; rw [hPv_false] at heq; simp [v] at heq
  · have hle := hsu.2 false
    rw [hPu_false] at hle
    simp only [u, Bool.false_eq_true, ↓reduceIte] at hle
    norm_num at hle

/-- Non-vacuity witness for the discrete Riesz decomposition on `Bool`: under
`absorbingChain (1/2)`, `u(false) = 3`, `u(true) = 1` is finite strictly `κ`-superharmonic with
`κ.rieszCharge u ≠ 0` and `κ.harmonicTail u ≠ 0`. -/
theorem exists_bool_strict_isSuperharmonic_riesz :
    ∃ (κ : Kernel Bool Bool) (u : Bool → ℝ≥0∞), IsMarkovKernel κ ∧
      (∀ b, u b < ∞) ∧ κ.IsSuperharmonic u ∧ ¬ κ.IsHarmonic u ∧
        κ.rieszCharge u ≠ 0 ∧ κ.harmonicTail u ≠ 0 := by
  let p : unitInterval := ⟨(2 : ℝ)⁻¹, by norm_num⟩
  let κ : Kernel Bool Bool := absorbingChain p
  let u : Bool → ℝ≥0∞ := fun b ↦ if b then 1 else 3
  obtain ⟨hPu_false, hPu_true, -⟩ := half_absorbingChain_transitionOp
  refine ⟨κ, u, inferInstance, fun b ↦ by cases b <;> simp [u],
    ⟨.of_discrete, fun b ↦ ?_⟩, fun hh ↦ ?_, fun hc ↦ ?_, fun ht ↦ ?_⟩
  · cases b
    · rw [hPu_false]; simp only [u, Bool.false_eq_true, ↓reduceIte]; norm_num
    · rw [hPu_true]; simp [u]
  · have h := hh.2 false; rw [hPu_false] at h; simp [u] at h
  · have h0 := congrFun hc false
    rw [rieszCharge_apply, show κ.transitionOp u false = 2 from hPu_false] at h0
    simp only [u, Bool.false_eq_true, ↓reduceIte] at h0
    rw [show (3 : ℝ≥0∞) = 1 + 2 by norm_num, ENNReal.add_sub_cancel_right (by simp)] at h0
    exact one_ne_zero h0
  · have h0 := congrFun ht true
    have hiter : ∀ n, (κ.transitionOp^[n] u) true = 1 := fun n ↦ by
      induction n with
      | zero => simp [u]
      | succ n ih =>
        rw [iterate_succ', Function.comp_apply, transitionOp_apply,
          show κ true = Measure.dirac true from absorbingChain_true p, lintegral_dirac, ih]
    simp only [harmonicTail_apply, hiter, ciInf_const] at h0; exact one_ne_zero h0

/-- Non-vacuity witness on `Bool` for `doobTransform`: a finite s-finite kernel `κ` on `Bool` and a
non-constant strictly positive finite `κ`-harmonic `h` with `κ.doobTransform h ≠ κ`. -/
theorem exists_bool_doobTransform_ne :
    ∃ (κ : Kernel Bool Bool) (_ : IsFiniteKernel κ) (h : Bool → ℝ≥0∞),
      κ.IsHarmonic h ∧ (∀ b, 0 < h b) ∧ (∀ b, h b < ∞) ∧ h false ≠ h true ∧
        κ.doobTransform h ≠ κ := by
  let κ := Kernel.boolKernel ((2 : ℝ≥0∞)⁻¹ • Measure.dirac true) (Measure.dirac true)
  have hfin_k : IsFiniteKernel κ := ⟨⟨1, ENNReal.one_lt_top, fun b ↦ by
    cases b <;> simp [κ, ENNReal.inv_le_one]⟩⟩
  let h : Bool → ℝ≥0∞ := fun b ↦ if b then 2 else 1
  have hh : κ.IsHarmonic h := ⟨.of_discrete, fun b ↦ by
    cases b <;> simp [transitionOp_apply, κ, h, ENNReal.inv_mul_cancel]⟩
  refine ⟨κ, hfin_k, h, hh, fun b ↦ by cases b <;> simp [h], fun b ↦ by cases b <;> simp [h],
    by simp [h], fun heq ↦ ?_⟩
  have hval := DFunLike.congr_fun (DFunLike.congr_fun heq false) Set.univ
  rw [κ.doobTransform_apply_of_mem hh.1 ⟨by simp [h], by simp [h], hh.2 false⟩ .univ,
    Measure.restrict_univ, show ∫⁻ y, h y ∂(κ false) = h false from hh.2 false,
    ENNReal.inv_mul_cancel (by simp [h]) (by simp [h]),
    show κ false Set.univ = 2⁻¹ by simp [κ]] at hval
  have hmul := congrArg (2 * ·) hval
  rw [mul_one, ENNReal.mul_inv_cancel (by norm_num) (by simp)] at hmul; norm_num at hmul

/-- Non-vacuity witness on `Fin 3` for Markov Doob $h$-transforms: a Markov transition kernel `κ`
and non-constant strictly positive finite `κ`-harmonic `h = ![1, 2, 3]` with
`κ.doobTransform h ≠ κ`. -/
theorem exists_finThree_markov_doobTransform_ne :
    ∃ (κ : Kernel (Fin 3) (Fin 3)) (_ : IsMarkovKernel κ) (h : Fin 3 → ℝ≥0∞),
      κ.IsHarmonic h ∧ (∀ x, 0 < h x) ∧ (∀ x, h x < ∞) ∧ h 0 ≠ h 2 ∧
        κ.doobTransform h ≠ κ := by
  let μ₁ : Measure (Fin 3) := (2 : ℝ≥0∞)⁻¹ • Measure.dirac 0 + (2 : ℝ≥0∞)⁻¹ • Measure.dirac 2
  have hprob₁ : IsProbabilityMeasure μ₁ := ⟨by simp [μ₁, ENNReal.inv_two_add_inv_two]⟩
  let f : Fin 3 → Measure (Fin 3) := ![Measure.dirac 0, μ₁, Measure.dirac 2]
  let κ : Kernel (Fin 3) (Fin 3) := ⟨f, .of_discrete⟩
  have hκ : ∀ i, κ i = f i := fun _ ↦ rfl
  have hmarkov : IsMarkovKernel κ := ⟨fun i ↦ by
    rw [hκ]; fin_cases i
    · change IsProbabilityMeasure (Measure.dirac 0); infer_instance
    · exact hprob₁
    · change IsProbabilityMeasure (Measure.dirac 2); infer_instance⟩
  let h : Fin 3 → ℝ≥0∞ := ![1, 2, 3]
  have hh : κ.IsHarmonic h := ⟨.of_discrete, fun i ↦ by
    rw [transitionOp_apply, hκ]; fin_cases i
    · simp [f, h]
    · change ∫⁻ y, h y ∂μ₁ = 2
      simp only [μ₁, lintegral_add_measure, lintegral_smul_measure, lintegral_dirac, smul_eq_mul]
      rw [show h 0 = 1 from rfl, show h 2 = 3 from rfl,
        show (2 : ℝ≥0∞)⁻¹ * 1 + 2⁻¹ * 3 = 2⁻¹ * 2 + 2⁻¹ * 2 by ring,
        ENNReal.inv_mul_cancel (by norm_num) (by simp)]; norm_num
    · simp [f, h]⟩
  refine ⟨κ, hmarkov, h, hh, fun i ↦ by fin_cases i <;> simp [h],
    fun i ↦ by fin_cases i <;> simp [h], by simp [h], fun heq ↦ ?_⟩
  have hval := DFunLike.congr_fun (DFunLike.congr_fun heq 1) {0}
  rw [κ.doobTransform_apply_of_mem hh.1 ⟨by simp [h], by simp [h], hh.2 1⟩
      (measurableSet_singleton 0), hκ,
    show ∫⁻ y in ({0} : Set (Fin 3)), h y ∂(f 1) = 2⁻¹ by
      rw [show f 1 = μ₁ from rfl, ← lintegral_indicator (measurableSet_singleton 0)]; simp [μ₁, h],
    show (h 1)⁻¹ = 2⁻¹ from rfl, show f 1 {0} = 2⁻¹ by change μ₁ {0} = 2⁻¹; simp [μ₁]] at hval
  have hmul := congrArg (4 * ·) hval
  rw [show (4 : ℝ≥0∞) * (2⁻¹ * 2⁻¹) = (2 * 2⁻¹) * (2 * 2⁻¹) by ring,
    show (4 : ℝ≥0∞) * 2⁻¹ = 2 * (2 * 2⁻¹) by ring,
    ENNReal.mul_inv_cancel (by norm_num) (by simp)] at hmul
  norm_num at hmul

end Witnesses

end ProbabilityTheory.Kernel
