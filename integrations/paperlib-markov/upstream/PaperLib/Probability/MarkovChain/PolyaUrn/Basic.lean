/- Lean 4.33 compatibility adaptation by Samplinglib of The PaperLib contributors'
   Google DeepMind formal-papers, e40841e338ca701766205118b02a9f4339ceef94 (Apache-2.0).
   Changes: Use the 4.33 finite-dimensional completeness theorem, measure evaluation lemmas and if_pos. -/
module

public import Mathlib.Analysis.CStarAlgebra.Matrix
public import Mathlib.Analysis.InnerProductSpace.Adjoint
public import Mathlib.Analysis.InnerProductSpace.PiL2
public import Mathlib.Analysis.InnerProductSpace.Projection.Basic
public import Mathlib.LinearAlgebra.Matrix.PosDef
public import Mathlib.Probability.Distributions.Gaussian.Multivariate
public import Mathlib.Probability.Kernel.Composition.IntegralCompProd
public import Mathlib.Probability.Kernel.IonescuTulcea.Traj
public import Mathlib.Probability.Martingale.Basic
public import Mathlib.Probability.Process.Filtration

/-!
# Balanced Multicolor Pólya Urn Processes, Zero-Sum Hyperplane Operators, and Trajectory Laws

This module develops the foundational operator-algebraic and measure-theoretic framework for
balanced multicolor Pólya urn schemes indexed by a finite color set `ι`:

1. **Zero-sum hyperplane and restricted urn operators**: the codimension-one zero-sum subspace
   `ProbabilityTheory.zeroSumSubmodule` of `EuclideanSpace ℝ ι`, its orthogonal projection
   `ProbabilityTheory.zeroSumProj`, the restricted transpose replacement operator
   `ProbabilityTheory.urnZeroSumCLM`, and the isometric correspondence
   (`ProbabilityTheory.zeroSumRestrictCLM`, `ProbabilityTheory.zeroSumLiftMatrix`) between
   continuous linear endomorphisms of `zeroSumSubmodule ι` and `ι × ι` real matrices with zero row
   and column sums, intertwining `A_W ∘L T + T ∘L A_W.adjoint` with `Aᵀ * Q + Q * A` and
   `A_W ∘L T ∘L A_W.adjoint` with `Aᵀ * Q * A`.
2. **Filtered balanced urn process interface and martingale decomposition**: the process predicate
   `ProbabilityTheory.IsBalancedPolyaUrnProcess`, deterministic linear growth of total urn weight
   (`ProbabilityTheory.IsBalancedPolyaUrnProcess.totalWeight_ae_eq`), uniform coordinate bounds and
   `L^p` integrability (`ProbabilityTheory.IsBalancedPolyaUrnProcess.memLp_coord`), and the
   stochastic-approximation decomposition of the centered composition vector
   `ProbabilityTheory.urnCenteredState` into linear drift plus the uniformly bounded zero-sum
   martingale difference `ProbabilityTheory.urnMartingaleDiff` with exact conditional covariance
   matrix (`ProbabilityTheory.IsBalancedPolyaUrnProcess.condExp_urnMartingaleDiff_mul_ae_eq`).
3. **Canonical Ionescu–Tulcea path law for tenable weighted urns**: the tenable balanced urn
   specification `ProbabilityTheory.BalancedPolyaUrn`, the one-step draw law
   `ProbabilityTheory.urnDrawMeasure`, the history-dependent Markov transition kernels
   `ProbabilityTheory.multicolorPolyaUrnKernel`, the trajectory probability measure
   `ProbabilityTheory.multicolorPolyaUrnMeasure` on `ℕ → ι`, and the theorem
   `ProbabilityTheory.isBalancedPolyaUrnProcess_multicolorPolyaUrnMeasure` certifying that the
   canonical trajectory process satisfies `IsBalancedPolyaUrnProcess`.

## Main declarations

* `ProbabilityTheory.zeroSumSubmodule`, `ProbabilityTheory.zeroSumProj`,
  `ProbabilityTheory.urnZeroSumCLM`, `ProbabilityTheory.zeroSumRestrictCLM`,
  `ProbabilityTheory.zeroSumLiftMatrix`, `ProbabilityTheory.zeroSumLiftMatrix_lyapunov`,
  `ProbabilityTheory.zeroSumLiftMatrix_conj`.
* `ProbabilityTheory.IsBalancedPolyaUrnProcess`, `ProbabilityTheory.urnTotalWeight`,
  `ProbabilityTheory.urnCenteredState`, `ProbabilityTheory.urnMartingaleDiff`,
  `ProbabilityTheory.IsBalancedPolyaUrnProcess.totalWeight_ae_eq`,
  `ProbabilityTheory.IsBalancedPolyaUrnProcess.urnCenteredState_succ_ae_eq`,
  `ProbabilityTheory.IsBalancedPolyaUrnProcess.condExp_urnMartingaleDiff_ae_eq_zero`,
  `ProbabilityTheory.IsBalancedPolyaUrnProcess.condExp_urnMartingaleDiff_mul_ae_eq`.
* `ProbabilityTheory.BalancedPolyaUrn`, `ProbabilityTheory.urnDrawMeasure`,
  `ProbabilityTheory.multicolorPolyaUrnKernel`, `ProbabilityTheory.multicolorPolyaUrnMeasure`,
  `ProbabilityTheory.isBalancedPolyaUrnProcess_multicolorPolyaUrnMeasure`.
-/

public section

open Filter Finset MeasureTheory Preorder ProbabilityTheory
open scoped ENNReal Matrix NNReal RealInnerProductSpace Topology

namespace ProbabilityTheory

/-! ### 1. Zero-Sum Hyperplane and Matrix–Operator Correspondence -/

/-- The zero-sum hyperplane `{u : EuclideanSpace ℝ ι | ∑ i, u i = 0}` as an `ℝ`-submodule. -/
def zeroSumSubmodule (ι : Type*) [Fintype ι] : Submodule ℝ (EuclideanSpace ℝ ι) where
  carrier := {u | ∑ i : ι, u i = 0}
  add_mem' {u v} hu hv := by
    have hu' : ∑ i : ι, u i = 0 := hu
    have hv' : ∑ i : ι, v i = 0 := hv
    change ∑ i : ι, (u + v) i = 0
    simp only [PiLp.add_apply, Finset.sum_add_distrib, hu', hv', add_zero]
  zero_mem' := by
    change ∑ i : ι, (0 : EuclideanSpace ℝ ι) i = 0
    simp
  smul_mem' c {u} hu := by
    have hu' : ∑ i : ι, u i = 0 := hu
    change ∑ i : ι, (c • u) i = 0
    simp only [PiLp.smul_apply, smul_eq_mul, ← Finset.mul_sum, hu', mul_zero]

section ZeroSumHyperplane

variable {ι : Type*} [Fintype ι]

@[simp, grind =]
theorem mem_zeroSumSubmodule_iff {u : EuclideanSpace ℝ ι} :
    u ∈ zeroSumSubmodule ι ↔ ∑ i : ι, u i = 0 :=
  Iff.rfl

private instance instCompleteSpaceZeroSumSubmodule : CompleteSpace (zeroSumSubmodule ι) :=
  FiniteDimensional.complete ℝ (zeroSumSubmodule ι)

private instance instHasOrthogonalProjectionZeroSumSubmodule :
    (zeroSumSubmodule ι).HasOrthogonalProjection :=
  inferInstance

variable (ι) in
/-- Orthogonal projection from `EuclideanSpace ℝ ι` onto `zeroSumSubmodule ι`. -/
noncomputable def zeroSumProj :
    EuclideanSpace ℝ ι →L[ℝ] zeroSumSubmodule ι :=
  (zeroSumSubmodule ι).orthogonalProjectionOnto

variable (ι) in
/-- Definitional unfolding of `ProbabilityTheory.zeroSumProj`. -/
theorem zeroSumProj_def :
    zeroSumProj ι = (zeroSumSubmodule ι).orthogonalProjectionOnto := by
  rfl

@[simp, grind =]
theorem zeroSumProj_coe (w : zeroSumSubmodule ι) :
    zeroSumProj ι (w : EuclideanSpace ℝ ι) = w :=
  Submodule.orthogonalProjectionOnto_mem_subspace_eq_self w

/-- Right inner-product adjointness of `zeroSumProj` with the submodule inclusion. -/
theorem inner_zeroSumProj_right (w : zeroSumSubmodule ι) (x : EuclideanSpace ℝ ι) :
    ⟪w, zeroSumProj ι x⟫ = ⟪(w : EuclideanSpace ℝ ι), x⟫ := by
  have horth : x - (zeroSumProj ι x : EuclideanSpace ℝ ι) ∈ (zeroSumSubmodule ι)ᗮ :=
    Submodule.sub_starProjection_mem_orthogonal x
  have h0 : ⟪x - (zeroSumProj ι x : EuclideanSpace ℝ ι), (w : EuclideanSpace ℝ ι)⟫ = 0 :=
    (Submodule.mem_orthogonal' _ _).mp horth w w.2
  rw [inner_sub_left, sub_eq_zero] at h0
  change ⟪(w : EuclideanSpace ℝ ι), (zeroSumProj ι x : EuclideanSpace ℝ ι)⟫ =
    ⟪(w : EuclideanSpace ℝ ι), x⟫
  rw [real_inner_comm, ← h0, real_inner_comm]

/-- Left inner-product adjointness of `zeroSumProj` with the submodule inclusion. -/
theorem inner_zeroSumProj_left (x : EuclideanSpace ℝ ι) (w : zeroSumSubmodule ι) :
    ⟪zeroSumProj ι x, w⟫ = ⟪x, (w : EuclideanSpace ℝ ι)⟫ := by
  rw [real_inner_comm, inner_zeroSumProj_right, real_inner_comm]

/-- Explicit coordinate formula for the orthogonal projection onto `zeroSumSubmodule ι`:
subtracting the uniform coordinate mean `(∑ j, x j) / Fintype.card ι`. -/
theorem coe_zeroSumProj_apply (x : EuclideanSpace ℝ ι) (i : ι) :
    (zeroSumProj ι x : EuclideanSpace ℝ ι) i =
      x i - (∑ j : ι, x j) / (Fintype.card ι : ℝ) := by
  by_cases hempty : IsEmpty ι
  · exact hempty.elim i
  · rw [not_isEmpty_iff] at hempty
    let c : ℝ := (∑ j : ι, x j) / (Fintype.card ι : ℝ)
    let y : EuclideanSpace ℝ ι := WithLp.toLp 2 (fun j ↦ x j - c)
    have hcard_ne : (Fintype.card ι : ℝ) ≠ 0 :=
      Nat.cast_ne_zero.mpr Fintype.card_ne_zero
    have hy_mem : y ∈ zeroSumSubmodule ι := by
      rw [mem_zeroSumSubmodule_iff]
      change ∑ j : ι, (x j - c) = 0
      simp only [Finset.sum_sub_distrib, Finset.sum_const, Finset.card_univ, nsmul_eq_mul, c]
      rw [mul_div_cancel₀ _ hcard_ne, sub_self]
    have heq : zeroSumProj ι x = ⟨y, hy_mem⟩ := by
      apply ext_inner_left ℝ
      intro w
      rw [inner_zeroSumProj_right]
      change ⟪(w : EuclideanSpace ℝ ι), x⟫ = ⟪(w : EuclideanSpace ℝ ι), y⟫
      rw [← sub_eq_zero, ← inner_sub_right, EuclideanSpace.inner_eq_star_dotProduct]
      simp only [y, dotProduct, star_trivial, PiLp.sub_apply, sub_sub_cancel]
      rw [← Finset.mul_sum, mem_zeroSumSubmodule_iff.mp w.2, mul_zero]
    rw [heq]

private lemma sum_transpose_mulVec_of_row_sum {A : Matrix ι ι ℝ} {θ : ℝ}
    (hrow : ∀ c, ∑ j : ι, A c j = θ) (u : ι → ℝ) :
    ∑ j : ι, (Aᵀ *ᵥ u) j = θ * ∑ c : ι, u c := by
  simp only [Matrix.mulVec, dotProduct, Matrix.transpose_apply]
  calc ∑ j : ι, ∑ c : ι, A c j * u c
      = ∑ c : ι, ∑ j : ι, A c j * u c := Finset.sum_comm
    _ = ∑ c : ι, (∑ j : ι, A c j) * u c := by
        refine Finset.sum_congr rfl fun c _ ↦ ?_
        rw [Finset.sum_mul]
    _ = ∑ c : ι, θ * u c := by
        refine Finset.sum_congr rfl fun c _ ↦ ?_
        rw [hrow c]
    _ = θ * ∑ c : ι, u c := (Finset.mul_sum _ _ _).symm

/-- For a balanced replacement matrix `A` with constant row sum `θ`, `Aᵀ` preserves the zero-sum
hyperplane `zeroSumSubmodule ι` and defines a continuous linear endomorphism. -/
noncomputable def urnZeroSumCLM (A : Matrix ι ι ℝ) (θ : ℝ)
    (hrow : ∀ c, ∑ j : ι, A c j = θ) :
    zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι :=
  LinearMap.toContinuousLinearMap
    { toFun := fun w ↦
        ⟨WithLp.toLp 2 (Aᵀ *ᵥ (w : EuclideanSpace ℝ ι).ofLp), by
          rw [mem_zeroSumSubmodule_iff]
          change ∑ j : ι, (Aᵀ *ᵥ (w : EuclideanSpace ℝ ι).ofLp) j = 0
          rw [sum_transpose_mulVec_of_row_sum hrow]
          have hw : ∑ c : ι, (w : EuclideanSpace ℝ ι) c = 0 := w.2
          rw [hw, mul_zero]⟩
      map_add' := fun u v ↦ by
        ext j
        simp [Matrix.mulVec_add]
      map_smul' := fun c u ↦ by
        ext j
        simp [Matrix.mulVec_smul] }

@[simp, grind =]
theorem coe_urnZeroSumCLM_apply (A : Matrix ι ι ℝ) (θ : ℝ)
    (hrow : ∀ c, ∑ j : ι, A c j = θ) (w : zeroSumSubmodule ι) (j : ι) :
    (urnZeroSumCLM A θ hrow w : EuclideanSpace ℝ ι) j =
      (Aᵀ *ᵥ (w : EuclideanSpace ℝ ι).ofLp) j := by
  rfl

/-- Coercion of `urnZeroSumCLM A θ hrow w` to `EuclideanSpace ℝ ι`. -/
theorem coe_urnZeroSumCLM (A : Matrix ι ι ℝ) (θ : ℝ)
    (hrow : ∀ c, ∑ j : ι, A c j = θ) (w : zeroSumSubmodule ι) :
    (urnZeroSumCLM A θ hrow w : EuclideanSpace ℝ ι) =
      WithLp.toLp 2 (Aᵀ *ᵥ (w : EuclideanSpace ℝ ι).ofLp) := by
  rfl

private lemma inner_toLp_mulVec (M : Matrix ι ι ℝ) (u v : EuclideanSpace ℝ ι) :
    ⟪WithLp.toLp 2 (M *ᵥ u.ofLp), v⟫ = ⟪u, WithLp.toLp 2 (Mᵀ *ᵥ v.ofLp)⟫ := by
  simp only [EuclideanSpace.inner_eq_star_dotProduct, star_trivial, dotProduct, Matrix.mulVec,
    Matrix.transpose_apply]
  calc ∑ i : ι, v i * ∑ j : ι, M i j * u j
      = ∑ j : ι, ∑ i : ι, M i j * v i * u j := by
        simp_rw [Finset.mul_sum]
        rw [Finset.sum_comm]
        exact Finset.sum_congr rfl fun j _ ↦ Finset.sum_congr rfl fun i _ ↦ by ring
    _ = ∑ j : ι, (∑ i : ι, M i j * v i) * u j :=
        Finset.sum_congr rfl fun j _ ↦ (Finset.sum_mul _ _ _).symm

/-- Intertwining identity `(urnZeroSumCLM A θ hrow).adjoint ∘ zeroSumProj = zeroSumProj ∘ A`. -/
theorem urnZeroSumCLM_adjoint_zeroSumProj (A : Matrix ι ι ℝ) (θ : ℝ)
    (hrow : ∀ c, ∑ j : ι, A c j = θ) (x : EuclideanSpace ℝ ι) :
    (urnZeroSumCLM A θ hrow).adjoint (zeroSumProj ι x) =
      zeroSumProj ι (WithLp.toLp 2 (A *ᵥ x.ofLp)) := by
  apply ext_inner_left ℝ
  intro w
  rw [ContinuousLinearMap.adjoint_inner_right, inner_zeroSumProj_right, coe_urnZeroSumCLM,
    inner_toLp_mulVec, Matrix.transpose_transpose, ← inner_zeroSumProj_right]

/-- Restriction `w ↦ zeroSumProj ι (Q *ᵥ w)` of a matrix `Q : Matrix ι ι ℝ` to a continuous linear
endomorphism of `zeroSumSubmodule ι`. -/
noncomputable def zeroSumRestrictCLM (Q : Matrix ι ι ℝ) :
    zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι :=
  LinearMap.toContinuousLinearMap
    { toFun := fun w ↦ zeroSumProj ι (WithLp.toLp 2 (Q *ᵥ (w : EuclideanSpace ℝ ι).ofLp))
      map_add' := fun u v ↦ by
        have h : WithLp.toLp 2 (Q *ᵥ ((u + v : zeroSumSubmodule ι) : EuclideanSpace ℝ ι).ofLp) =
            WithLp.toLp 2 (Q *ᵥ (u : EuclideanSpace ℝ ι).ofLp) +
              WithLp.toLp 2 (Q *ᵥ (v : EuclideanSpace ℝ ι).ofLp) := by
          ext j; simp [Matrix.mulVec_add]
        rw [h, map_add]
      map_smul' := fun c u ↦ by
        have h : WithLp.toLp 2 (Q *ᵥ ((c • u : zeroSumSubmodule ι) : EuclideanSpace ℝ ι).ofLp) =
            c • WithLp.toLp 2 (Q *ᵥ (u : EuclideanSpace ℝ ι).ofLp) := by
          ext j; simp [Matrix.mulVec_smul]
        rw [h, map_smul, RingHom.id_apply] }

/-- Evaluation of `ProbabilityTheory.zeroSumRestrictCLM`. -/
theorem zeroSumRestrictCLM_apply (Q : Matrix ι ι ℝ) (w : zeroSumSubmodule ι) :
    zeroSumRestrictCLM Q w =
      zeroSumProj ι (WithLp.toLp 2 (Q *ᵥ (w : EuclideanSpace ℝ ι).ofLp)) := by
  rfl

/-- Lift of a continuous linear operator `T` on `zeroSumSubmodule ι` to an `ι × ι` real matrix via
`ι_W ∘ T ∘ zeroSumProj`, characterized by `(zeroSumLiftMatrix T *ᵥ x)_i = (T (zeroSumProj x))_i`. -/
noncomputable def zeroSumLiftMatrix [DecidableEq ι]
    (T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι) : Matrix ι ι ℝ :=
  Matrix.of fun i j ↦
    (T (zeroSumProj ι (WithLp.toLp 2 (Pi.single j (1 : ℝ)))) : EuclideanSpace ℝ ι) i

/-- Matrix–vector product characterization of `ProbabilityTheory.zeroSumLiftMatrix`. -/
theorem zeroSumLiftMatrix_mulVec [DecidableEq ι]
    (T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι) (x : ι → ℝ) (i : ι) :
    (zeroSumLiftMatrix T *ᵥ x) i =
      (T (zeroSumProj ι (WithLp.toLp 2 x)) : EuclideanSpace ℝ ι) i := by
  have hx : WithLp.toLp 2 x = ∑ j : ι, x j • WithLp.toLp 2 (Pi.single j (1 : ℝ)) := by
    ext k
    change x k = (∑ j : ι, x j • WithLp.toLp 2 (Pi.single j (1 : ℝ))) k
    simp [Pi.single_apply]
  rw [hx, map_sum, map_sum]
  simp only [Matrix.mulVec, dotProduct, zeroSumLiftMatrix, Matrix.of_apply, map_smul]
  have hsum : (∑ j : ι, x j • T (zeroSumProj ι (WithLp.toLp 2 (Pi.single j 1))) :
      zeroSumSubmodule ι) =
      ⟨∑ j : ι, x j • (T (zeroSumProj ι (WithLp.toLp 2 (Pi.single j 1))) : EuclideanSpace ℝ ι),
        Submodule.sum_mem _ fun j _ ↦ Submodule.smul_mem _ _ (T _).2⟩ := by
    ext k; simp
  rw [hsum]
  simp [mul_comm]

/-- Every lifted operator `zeroSumLiftMatrix T` has zero row sums. -/
theorem zeroSumLiftMatrix_row_sum [DecidableEq ι]
    (T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι) (i : ι) :
    ∑ j : ι, zeroSumLiftMatrix T i j = 0 := by
  have hmul : ∑ j : ι, zeroSumLiftMatrix T i j = (zeroSumLiftMatrix T *ᵥ fun _ ↦ 1) i := by
    simp [Matrix.mulVec, dotProduct]
  rw [hmul, zeroSumLiftMatrix_mulVec]
  have hproj : zeroSumProj ι (WithLp.toLp 2 (fun _ : ι ↦ (1 : ℝ))) = 0 := by
    ext k
    rw [coe_zeroSumProj_apply]
    by_cases hempty : IsEmpty ι
    · exact hempty.elim k
    · rw [not_isEmpty_iff] at hempty
      have hne : (Fintype.card ι : ℝ) ≠ 0 := Nat.cast_ne_zero.mpr Fintype.card_ne_zero
      simp [hne]
  rw [hproj, map_zero]
  rfl

/-- Every lifted operator `zeroSumLiftMatrix T` has zero column sums. -/
theorem zeroSumLiftMatrix_col_sum [DecidableEq ι]
    (T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι) (j : ι) :
    ∑ i : ι, zeroSumLiftMatrix T i j = 0 :=
  (T (zeroSumProj ι (WithLp.toLp 2 (Pi.single j (1 : ℝ))))).2

/-- Restricting `zeroSumLiftMatrix T` back to `zeroSumSubmodule ι` recovers `T`. -/
@[simp]
theorem zeroSumRestrictCLM_zeroSumLiftMatrix [DecidableEq ι]
    (T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι) :
    zeroSumRestrictCLM (zeroSumLiftMatrix T) = T := by
  ext w i
  rw [zeroSumRestrictCLM_apply]
  have heq : WithLp.toLp 2 (zeroSumLiftMatrix T *ᵥ (w : EuclideanSpace ℝ ι).ofLp) =
      (T w : EuclideanSpace ℝ ι) := by
    ext k
    change (zeroSumLiftMatrix T *ᵥ (w : EuclideanSpace ℝ ι).ofLp) k = (T w : EuclideanSpace ℝ ι) k
    rw [zeroSumLiftMatrix_mulVec, WithLp.toLp_ofLp, zeroSumProj_coe]
  rw [heq, zeroSumProj_coe]

/-- Any matrix `Q` with zero row sums and zero column sums is uniquely recovered from its
restriction to `zeroSumSubmodule ι`. -/
theorem zeroSumLiftMatrix_zeroSumRestrictCLM [DecidableEq ι] (Q : Matrix ι ι ℝ)
    (hrow : ∀ i, ∑ j : ι, Q i j = 0) (hcol : ∀ j, ∑ i : ι, Q i j = 0) :
    zeroSumLiftMatrix (zeroSumRestrictCLM Q) = Q := by
  ext i j
  let ej : EuclideanSpace ℝ ι := WithLp.toLp 2 (Pi.single j (1 : ℝ))
  have hmul : Q i j = (Q *ᵥ ej.ofLp) i := by
    simp [ej, Matrix.mulVec, dotProduct, Pi.single_apply]
  rw [zeroSumLiftMatrix, Matrix.of_apply, zeroSumRestrictCLM_apply]
  have hQproj : Q *ᵥ (zeroSumProj ι ej : EuclideanSpace ℝ ι).ofLp = Q *ᵥ ej.ofLp := by
    ext r
    simp only [Matrix.mulVec, dotProduct]
    calc ∑ k : ι, Q r k * (zeroSumProj ι ej : EuclideanSpace ℝ ι) k
        = ∑ k : ι, Q r k * (ej k - (∑ m : ι, ej m) / (Fintype.card ι : ℝ)) := by
          refine Finset.sum_congr rfl fun k _ ↦ ?_
          rw [coe_zeroSumProj_apply]
      _ = ∑ k : ι, Q r k * ej k -
            (∑ k : ι, Q r k) * ((∑ m : ι, ej m) / (Fintype.card ι : ℝ)) := by
          simp_rw [mul_sub, Finset.sum_sub_distrib, Finset.sum_mul]
      _ = ∑ k : ι, Q r k * ej k := by rw [hrow r, zero_mul, sub_zero]
  have hQmem : WithLp.toLp 2 (Q *ᵥ ej.ofLp) ∈ zeroSumSubmodule ι := by
    rw [mem_zeroSumSubmodule_iff]
    change ∑ r : ι, (Q *ᵥ ej.ofLp) r = 0
    simp only [Matrix.mulVec, dotProduct]
    calc ∑ r : ι, ∑ k : ι, Q r k * ej k
        = ∑ k : ι, (∑ r : ι, Q r k) * ej k := by
          rw [Finset.sum_comm]
          exact Finset.sum_congr rfl fun k _ ↦ (Finset.sum_mul _ _ _).symm
      _ = 0 := by simp [hcol]
  change (zeroSumProj ι (WithLp.toLp 2 (Q *ᵥ (zeroSumProj ι ej : EuclideanSpace ℝ ι).ofLp)) :
      EuclideanSpace ℝ ι) i = Q i j
  rw [hQproj, show zeroSumProj ι (WithLp.toLp 2 (Q *ᵥ ej.ofLp)) =
    ⟨WithLp.toLp 2 (Q *ᵥ ej.ofLp), hQmem⟩ from zeroSumProj_coe ⟨_, hQmem⟩]
  exact hmul.symm

/-- Lifting a self-adjoint positive-semidefinite operator on `zeroSumSubmodule ι` produces a
positive-semidefinite real matrix. -/
theorem posSemidef_zeroSumLiftMatrix [DecidableEq ι]
    {T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι}
    (hsymm : T.adjoint = T) (hpos : ∀ w : zeroSumSubmodule ι, 0 ≤ ⟪w, T w⟫) :
    (zeroSumLiftMatrix T).PosSemidef := by
  have hHerm : (zeroSumLiftMatrix T).IsHermitian := by
    ext i j
    simp only [Matrix.conjTranspose_apply, star_trivial]
    let ei : EuclideanSpace ℝ ι := WithLp.toLp 2 (Pi.single i (1 : ℝ))
    let ej : EuclideanSpace ℝ ι := WithLp.toLp 2 (Pi.single j (1 : ℝ))
    have h1 : zeroSumLiftMatrix T j i = ⟪ej, (T (zeroSumProj ι ei) : EuclideanSpace ℝ ι)⟫ := by
      simp [zeroSumLiftMatrix, ei, ej, EuclideanSpace.inner_eq_star_dotProduct, dotProduct,
        Pi.single_apply]
    have h2 : zeroSumLiftMatrix T i j = ⟪ei, (T (zeroSumProj ι ej) : EuclideanSpace ℝ ι)⟫ := by
      simp [zeroSumLiftMatrix, ei, ej, EuclideanSpace.inner_eq_star_dotProduct, dotProduct,
        Pi.single_apply]
    rw [h1, h2, ← inner_zeroSumProj_left, ← ContinuousLinearMap.adjoint_inner_left, hsymm,
      real_inner_comm, inner_zeroSumProj_left]
  refine ⟨hHerm, fun x ↦ ?_⟩
  simp only [star_trivial]
  have hfsum : (x.sum fun i xi ↦ x.sum fun j xj ↦ xi * zeroSumLiftMatrix T i j * xj) =
      ∑ i : ι, ∑ j : ι, x i * zeroSumLiftMatrix T i j * x j := by
    rw [Finsupp.sum_fintype x _ (fun i ↦ by simp [Finsupp.sum])]
    exact Finset.sum_congr rfl fun i _ ↦ Finsupp.sum_fintype x _ (fun _ ↦ mul_zero _)
  rw [hfsum]
  have hdot : (∑ i : ι, ∑ j : ι, x i * zeroSumLiftMatrix T i j * x j) =
      ⟪zeroSumProj ι (WithLp.toLp 2 ⇑x), T (zeroSumProj ι (WithLp.toLp 2 ⇑x))⟫ := by
    rw [inner_zeroSumProj_left, EuclideanSpace.inner_eq_star_dotProduct]
    simp only [star_trivial, dotProduct]
    refine Finset.sum_congr rfl fun i _ ↦ ?_
    rw [← zeroSumLiftMatrix_mulVec]
    simp only [Matrix.mulVec, dotProduct, Finset.sum_mul]
    exact Finset.sum_congr rfl fun j _ ↦ by ring
  rw [hdot]
  exact hpos _

/-- **Continuous Lyapunov operator–matrix bridge**: for a balanced replacement matrix `A` with
row sum `θ`, lifting `A_W ∘L T + T ∘L A_W.adjoint` equals `Aᵀ * zeroSumLiftMatrix T +
zeroSumLiftMatrix T * A`. -/
theorem zeroSumLiftMatrix_lyapunov [DecidableEq ι] (A : Matrix ι ι ℝ) (θ : ℝ)
    (hrow : ∀ c, ∑ j : ι, A c j = θ) (T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι) :
    zeroSumLiftMatrix
        (urnZeroSumCLM A θ hrow ∘L T + T ∘L (urnZeroSumCLM A θ hrow).adjoint) =
      Aᵀ * zeroSumLiftMatrix T + zeroSumLiftMatrix T * A := by
  apply Matrix.ext_of_mulVec_single
  intro j
  ext i
  let x : ι → ℝ := Pi.single j 1
  change (zeroSumLiftMatrix
      (urnZeroSumCLM A θ hrow ∘L T + T ∘L (urnZeroSumCLM A θ hrow).adjoint) *ᵥ x) i =
    ((Aᵀ * zeroSumLiftMatrix T + zeroSumLiftMatrix T * A) *ᵥ x) i
  rw [zeroSumLiftMatrix_mulVec, Matrix.add_mulVec, Pi.add_apply]
  have hadd : (((urnZeroSumCLM A θ hrow ∘L T + T ∘L (urnZeroSumCLM A θ hrow).adjoint)
      (zeroSumProj ι (WithLp.toLp 2 x)) : zeroSumSubmodule ι) : EuclideanSpace ℝ ι) i =
      (urnZeroSumCLM A θ hrow (T (zeroSumProj ι (WithLp.toLp 2 x))) : EuclideanSpace ℝ ι) i +
        (T ((urnZeroSumCLM A θ hrow).adjoint (zeroSumProj ι (WithLp.toLp 2 x))) :
          EuclideanSpace ℝ ι) i := by
    rfl
  rw [hadd, coe_urnZeroSumCLM_apply]
  congr 1
  · rw [← Matrix.mulVec_mulVec]
    have hvec : (T (zeroSumProj ι (WithLp.toLp 2 x)) : EuclideanSpace ℝ ι).ofLp =
        zeroSumLiftMatrix T *ᵥ x := by
      ext k
      exact (zeroSumLiftMatrix_mulVec T x k).symm
    rw [hvec]
  · rw [urnZeroSumCLM_adjoint_zeroSumProj, ← Matrix.mulVec_mulVec]
    exact (zeroSumLiftMatrix_mulVec T (A *ᵥ x) i).symm

/-- **Discrete congruence operator–matrix bridge**: for a balanced replacement matrix `A` with
row sum `θ`, lifting `A_W ∘L T ∘L A_W.adjoint` equals `Aᵀ * zeroSumLiftMatrix T * A`. -/
theorem zeroSumLiftMatrix_conj [DecidableEq ι] (A : Matrix ι ι ℝ) (θ : ℝ)
    (hrow : ∀ c, ∑ j : ι, A c j = θ) (T : zeroSumSubmodule ι →L[ℝ] zeroSumSubmodule ι) :
    zeroSumLiftMatrix
        (urnZeroSumCLM A θ hrow ∘L T ∘L (urnZeroSumCLM A θ hrow).adjoint) =
      Aᵀ * zeroSumLiftMatrix T * A := by
  apply Matrix.ext_of_mulVec_single
  intro j
  ext i
  let x : ι → ℝ := Pi.single j 1
  change (zeroSumLiftMatrix
      (urnZeroSumCLM A θ hrow ∘L T ∘L (urnZeroSumCLM A θ hrow).adjoint) *ᵥ x) i =
    ((Aᵀ * zeroSumLiftMatrix T * A) *ᵥ x) i
  rw [zeroSumLiftMatrix_mulVec, ContinuousLinearMap.comp_apply, ContinuousLinearMap.comp_apply,
    coe_urnZeroSumCLM_apply, urnZeroSumCLM_adjoint_zeroSumProj, Matrix.mul_assoc,
    ← Matrix.mulVec_mulVec, ← Matrix.mulVec_mulVec]
  have hvec : (T (zeroSumProj ι (WithLp.toLp 2 (A *ᵥ x))) : EuclideanSpace ℝ ι).ofLp =
      zeroSumLiftMatrix T *ᵥ (A *ᵥ x) := by
    ext k
    exact (zeroSumLiftMatrix_mulVec T (A *ᵥ x) k).symm
  rw [hvec]

/-- If `A` has constant row sums `θ` and `Q` has zero row and column sums, then `Aᵀ * Q + Q * A`
also has zero row and column sums and restricts on `zeroSumSubmodule ι` to
`A_W ∘L Q_W + Q_W ∘L A_W.adjoint`. -/
theorem zeroSumRestrictCLM_lyapunov (A Q : Matrix ι ι ℝ) (θ : ℝ)
    (hrow : ∀ c, ∑ j : ι, A c j = θ)
    (hQrow : ∀ i, ∑ j : ι, Q i j = 0) (hQcol : ∀ j, ∑ i : ι, Q i j = 0) :
    (∀ i, ∑ j : ι, (Aᵀ * Q + Q * A) i j = 0) ∧
      (∀ j, ∑ i : ι, (Aᵀ * Q + Q * A) i j = 0) ∧
      zeroSumRestrictCLM (Aᵀ * Q + Q * A) =
        urnZeroSumCLM A θ hrow ∘L zeroSumRestrictCLM Q +
          zeroSumRestrictCLM Q ∘L (urnZeroSumCLM A θ hrow).adjoint := by
  classical
  have hQlift : zeroSumLiftMatrix (zeroSumRestrictCLM Q) = Q :=
    zeroSumLiftMatrix_zeroSumRestrictCLM Q hQrow hQcol
  have hmat : Aᵀ * Q + Q * A =
      zeroSumLiftMatrix
        (urnZeroSumCLM A θ hrow ∘L zeroSumRestrictCLM Q +
          zeroSumRestrictCLM Q ∘L (urnZeroSumCLM A θ hrow).adjoint) := by
    rw [zeroSumLiftMatrix_lyapunov, hQlift]
  rw [hmat]
  exact ⟨zeroSumLiftMatrix_row_sum _, zeroSumLiftMatrix_col_sum _,
    zeroSumRestrictCLM_zeroSumLiftMatrix _⟩

end ZeroSumHyperplane

/-! ### 2. Balanced Multicolor Pólya Urn Process and Martingale Decomposition -/

/-- Filtered process predicate for a balanced multicolor Pólya urn with replacement matrix
`A : Matrix ι ι ℝ` of constant positive row sum `θ > 0`, adapted composition vector `X` with
deterministic non-zero initial composition `x₀`, and `ℱ (n + 1)`-measurable drawn color `ξ n`
(equipped with the discrete σ-algebra `⊤`) selected proportionally to `X n`. -/
structure IsBalancedPolyaUrnProcess {ι Ω : Type*} [Fintype ι] [DecidableEq ι]
    [MeasurableSpace Ω] (A : Matrix ι ι ℝ) (θ : ℝ) (ℱ : Filtration ℕ ‹MeasurableSpace Ω›)
    (P : Measure Ω) (X : ℕ → Ω → (ι → ℝ)) (ξ : ℕ → Ω → ι) : Prop where
  /-- Every row of the replacement matrix `A` sums to the balance parameter `θ`. -/
  row_sum : ∀ c, ∑ j : ι, A c j = θ
  /-- Strictly positive total weight addition `θ > 0` per draw. -/
  balance_pos : 0 < θ
  /-- Deterministic non-negative initial composition `x₀` with positive total weight. -/
  init_exists : ∃ x₀ : ι → ℝ, (∀ c, 0 ≤ x₀ c) ∧ 0 < ∑ c : ι, x₀ c ∧ ∀ᵐ ω ∂P, X 0 ω = x₀
  /-- `X n` is `ℱ n`-measurable at each time `n`. -/
  adapted_X : ∀ n, Measurable[ℱ n] (X n)
  /-- The `n`-th drawn color `ξ n` is `ℱ (n + 1)`-measurable into `(ι, ⊤)`. -/
  measurable_ξ : ∀ n, @Measurable Ω ι (ℱ (n + 1)) ⊤ (ξ n)
  /-- Almost-sure tenability: all color weights remain non-negative at every step. -/
  nonneg_X : ∀ n, ∀ᵐ ω ∂P, ∀ c, 0 ≤ X n ω c
  /-- Replacement recursion `X_{n+1}(j) = X_n(j) + A(ξ_n, j)` almost surely. -/
  step_X : ∀ n, ∀ᵐ ω ∂P, ∀ j, X (n + 1) ω j = X n ω j + A (ξ n ω) j
  /-- Conditional draw law: given `ℱ n`, color `c` has probability `X_n(c) / ∑_j X_n(j)`. -/
  condProb_ξ : ∀ (n : ℕ) (c : ι),
    P[fun ω ↦ if ξ n ω = c then (1 : ℝ) else 0 | ℱ n] =ᵐ[P]
      fun ω ↦ X n ω c / ∑ j : ι, X n ω j

/-- Deterministic total urn weight `T₀ + n * θ` after `n` draws. -/
def urnTotalWeight (T₀ θ : ℝ) (n : ℕ) : ℝ :=
  T₀ + (n : ℝ) * θ

/-- Definitional unfolding of `ProbabilityTheory.urnTotalWeight`. -/
theorem urnTotalWeight_def (T₀ θ : ℝ) (n : ℕ) :
    urnTotalWeight T₀ θ n = T₀ + (n : ℝ) * θ := by
  rfl

@[simp, grind =]
theorem urnTotalWeight_zero (T₀ θ : ℝ) :
    urnTotalWeight T₀ θ 0 = T₀ := by
  simp [urnTotalWeight]

@[simp, grind =]
theorem urnTotalWeight_succ (T₀ θ : ℝ) (n : ℕ) :
    urnTotalWeight T₀ θ (n + 1) = urnTotalWeight T₀ θ n + θ := by
  simp only [urnTotalWeight, Nat.cast_add, Nat.cast_one]
  ring

/-- Strict positivity of `urnTotalWeight T₀ θ n` when `0 < T₀` and `0 < θ`. -/
theorem urnTotalWeight_pos {T₀ θ : ℝ} (hT₀ : 0 < T₀) (hθ : 0 < θ) (n : ℕ) :
    0 < urnTotalWeight T₀ θ n := by
  have hn : 0 ≤ (n : ℝ) * θ := mul_nonneg (Nat.cast_nonneg n) hθ.le
  linarith [urnTotalWeight_def T₀ θ n]

/-- Centered urn state `U_n(ω) = X_n(ω) - (T₀ + n * θ) • v₁` in `EuclideanSpace ℝ ι`. -/
noncomputable def urnCenteredState {ι Ω : Type*} (v₁ : ι → ℝ) (T₀ θ : ℝ)
    (X : ℕ → Ω → (ι → ℝ)) (n : ℕ) (ω : Ω) : EuclideanSpace ℝ ι :=
  WithLp.toLp 2 (fun j ↦ X n ω j - urnTotalWeight T₀ θ n * v₁ j)

@[simp, grind =]
theorem urnCenteredState_apply {ι Ω : Type*} (v₁ : ι → ℝ) (T₀ θ : ℝ)
    (X : ℕ → Ω → (ι → ℝ)) (n : ℕ) (ω : Ω) (j : ι) :
    urnCenteredState v₁ T₀ θ X n ω j = X n ω j - urnTotalWeight T₀ θ n * v₁ j := by
  rfl

/-- One-step urn martingale difference
`η_n(ω) = A(ξ_n(ω), ·) - (1 / (T₀ + n * θ)) • (Aᵀ *ᵥ X_n(ω))` in `EuclideanSpace ℝ ι`. -/
noncomputable def urnMartingaleDiff {ι Ω : Type*} [Fintype ι] (A : Matrix ι ι ℝ) (T₀ θ : ℝ)
    (X : ℕ → Ω → (ι → ℝ)) (ξ : ℕ → Ω → ι) (n : ℕ) (ω : Ω) : EuclideanSpace ℝ ι :=
  WithLp.toLp 2
    (fun j ↦ A (ξ n ω) j - (1 / urnTotalWeight T₀ θ n) * (Aᵀ *ᵥ X n ω) j)

@[simp, grind =]
theorem urnMartingaleDiff_apply {ι Ω : Type*} [Fintype ι] (A : Matrix ι ι ℝ) (T₀ θ : ℝ)
    (X : ℕ → Ω → (ι → ℝ)) (ξ : ℕ → Ω → ι) (n : ℕ) (ω : Ω) (j : ι) :
    urnMartingaleDiff A T₀ θ X ξ n ω j =
      A (ξ n ω) j - (1 / urnTotalWeight T₀ θ n) * (Aᵀ *ᵥ X n ω) j := by
  rfl

section ProcessProperties

variable {ι Ω : Type*} [Fintype ι] [DecidableEq ι] [MeasurableSpace Ω]
variable {A : Matrix ι ι ℝ} {θ : ℝ} {ℱ : Filtration ℕ ‹MeasurableSpace Ω›}
variable {P : Measure Ω} {X : ℕ → Ω → (ι → ℝ)} {ξ : ℕ → Ω → ι}

private lemma integrable_finset_sum_fun {α : Type*} (s : Finset α) {f : α → Ω → ℝ}
    (hf : ∀ a ∈ s, Integrable (f a) P) :
    Integrable (fun ω ↦ ∑ a ∈ s, f a ω) P := by
  classical
  induction s using Finset.induction_on with
  | empty => simp
  | insert a s ha ih =>
    simp_rw [Finset.sum_insert ha]
    exact (hf a (Finset.mem_insert_self a s)).add
      (ih fun b hb ↦ hf b (Finset.mem_insert_of_mem hb))

private lemma memLp_finset_sum_fun {α : Type*} (s : Finset α) {f : α → Ω → ℝ} {p : ℝ≥0∞}
    (hf : ∀ a ∈ s, MemLp (f a) p P) :
    MemLp (fun ω ↦ ∑ a ∈ s, f a ω) p P := by
  classical
  induction s using Finset.induction_on with
  | empty => simp
  | insert a s ha ih =>
    simp_rw [Finset.sum_insert ha]
    exact (hf a (Finset.mem_insert_self a s)).add
      (ih fun b hb ↦ hf b (Finset.mem_insert_of_mem hb))

private lemma condExp_finset_sum_fun {α : Type*} (s : Finset α) {f : α → Ω → ℝ}
    (n : ℕ) (hf : ∀ a ∈ s, Integrable (f a) P) :
    P[fun ω ↦ ∑ a ∈ s, f a ω | ℱ n] =ᵐ[P] fun ω ↦ ∑ a ∈ s, P[f a | ℱ n] ω := by
  classical
  induction s using Finset.induction_on with
  | empty =>
    change P[(0 : Ω → ℝ) | ℱ n] =ᵐ[P] (0 : Ω → ℝ)
    exact EventuallyEq.of_eq condExp_zero
  | insert a s ha ih =>
    have ha_int : Integrable (f a) P := hf a (Finset.mem_insert_self a s)
    have hs_int : Integrable (fun ω ↦ ∑ b ∈ s, f b ω) P :=
      integrable_finset_sum_fun s fun b hb ↦ hf b (Finset.mem_insert_of_mem hb)
    have hadd := condExp_add ha_int hs_int (ℱ n)
    have hih := ih fun b hb ↦ hf b (Finset.mem_insert_of_mem hb)
    filter_upwards [hadd, hih] with ω h1 h2
    simp only [Finset.sum_insert ha]
    change P[f a + fun ω' ↦ ∑ b ∈ s, f b ω' | ℱ n] ω = _
    rw [h1, Pi.add_apply, h2]

namespace IsBalancedPolyaUrnProcess

/-- Coordinate measurability of `X n` with respect to `ℱ n`. -/
theorem measurable_coord (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ) (n : ℕ) (c : ι) :
    Measurable[ℱ n] (fun ω ↦ X n ω c) :=
  (measurable_pi_apply c).comp (h.adapted_X n)

/-- Ambient measurability of `fun ω ↦ X n ω c`. -/
theorem measurable_coord_ambient (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ) (n : ℕ) (c : ι) :
    Measurable (fun ω ↦ X n ω c) :=
  (h.measurable_coord n c).mono (ℱ.le n) le_rfl

/-- Composition of `ξ n` with any map `g : ι → ℝ` is `ℱ (n + 1)`-measurable. -/
theorem measurable_comp_xi (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ) (n : ℕ) (g : ι → ℝ) :
    Measurable[ℱ (n + 1)] (fun ω ↦ g (ξ n ω)) :=
  @Measurable.comp Ω ι ℝ (ℱ (n + 1)) ⊤ _ g (ξ n) (fun _ _ ↦ trivial) (h.measurable_ξ n)

/-- Ambient measurability of `fun ω ↦ g (ξ n ω)`. -/
theorem measurable_comp_xi_ambient (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ) (n : ℕ)
    (g : ι → ℝ) : Measurable (fun ω ↦ g (ξ n ω)) :=
  (h.measurable_comp_xi n g).mono (ℱ.le (n + 1)) le_rfl

/-- **Deterministic total urn weight**: if `X 0 =ᵐ[P] x₀`, then at step `n` the total weight
`∑ j, X n ω j` equals `∑ c, x₀ c + n * θ` almost surely. -/
theorem totalWeight_ae_eq (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ : ι → ℝ} (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀) (n : ℕ) :
    ∀ᵐ ω ∂P, ∑ j : ι, X n ω j = urnTotalWeight (∑ c : ι, x₀ c) θ n := by
  induction n with
  | zero =>
    filter_upwards [hx₀] with ω hω
    simp [hω]
  | succ n ih =>
    filter_upwards [ih, h.step_X n] with ω hsum hstep
    calc ∑ j : ι, X (n + 1) ω j
        = ∑ j : ι, (X n ω j + A (ξ n ω) j) := Finset.sum_congr rfl fun j _ ↦ hstep j
      _ = ∑ j : ι, X n ω j + ∑ j : ι, A (ξ n ω) j := Finset.sum_add_distrib
      _ = urnTotalWeight (∑ c : ι, x₀ c) θ n + θ := by rw [hsum, h.row_sum (ξ n ω)]
      _ = urnTotalWeight (∑ c : ι, x₀ c) θ (n + 1) := (urnTotalWeight_succ _ _ _).symm

/-- **Uniform coordinate bounds**: `0 ≤ X n ω c ≤ T₀ + n * θ` almost surely for all `c : ι`. -/
theorem coord_bounds_ae (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ : ι → ℝ} (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀) (n : ℕ) :
    ∀ᵐ ω ∂P, ∀ c : ι,
      0 ≤ X n ω c ∧ X n ω c ≤ urnTotalWeight (∑ j : ι, x₀ j) θ n := by
  filter_upwards [h.nonneg_X n, h.totalWeight_ae_eq hx₀ n] with ω hnn hsum c
  refine ⟨hnn c, ?_⟩
  rw [← hsum]
  exact Finset.single_le_sum (fun j _ ↦ hnn j) (Finset.mem_univ c)

/-- Every coordinate `X n · c` belongs to `L^p(P)` for all `p : ℝ≥0∞` under any finite measure. -/
theorem memLp_coord [IsFiniteMeasure P] (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    (n : ℕ) (c : ι) (p : ℝ≥0∞) :
    MemLp (fun ω ↦ X n ω c) p P := by
  rcases h.init_exists with ⟨x₀, _, _, hx₀⟩
  refine MemLp.of_bound (h.measurable_coord_ambient n c).aestronglyMeasurable
    (urnTotalWeight (∑ j : ι, x₀ j) θ n) ?_
  filter_upwards [h.coord_bounds_ae hx₀ n] with ω hω
  rcases hω c with ⟨hlo, hhi⟩
  rw [Real.norm_eq_abs, abs_of_nonneg hlo]
  exact hhi

/-- Every coordinate `X n · c` is `P`-integrable under any finite measure. -/
theorem integrable_coord [IsFiniteMeasure P] (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    (n : ℕ) (c : ι) :
    Integrable (fun ω ↦ X n ω c) P :=
  memLp_one_iff_integrable.mp (h.memLp_coord n c 1)

/-- Conditional expectation of any real observable `f (ξ n ω)` given `ℱ n`. -/
theorem condExp_apply_xi_ae_eq [IsFiniteMeasure P] (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    (n : ℕ) (f : ι → ℝ) :
    P[fun ω ↦ f (ξ n ω) | ℱ n] =ᵐ[P]
      fun ω ↦ ∑ c : ι, (X n ω c / ∑ j : ι, X n ω j) * f c := by
  have hdecomp : (fun ω ↦ f (ξ n ω)) =
      fun ω ↦ ∑ c : ι, ((f c) • fun ω' ↦ if ξ n ω' = c then (1 : ℝ) else 0) ω := by
    ext ω
    simp [mul_ite]
  have hint_ind : ∀ c : ι, Integrable (fun ω ↦ if ξ n ω = c then (1 : ℝ) else 0) P := fun c ↦ by
    have hm : Measurable (fun ω ↦ if ξ n ω = c then (1 : ℝ) else 0) :=
      h.measurable_comp_xi_ambient n (fun y ↦ if y = c then (1 : ℝ) else 0)
    refine MemLp.integrable one_le_two (MemLp.of_bound hm.aestronglyMeasurable 1 ?_)
    exact Eventually.of_forall fun ω ↦ by by_cases hc : ξ n ω = c <;> simp [hc]
  have hint : ∀ c ∈ (Finset.univ : Finset ι),
      Integrable ((f c) • fun ω ↦ if ξ n ω = c then (1 : ℝ) else 0) P :=
    fun c _ ↦ (hint_ind c).smul (f c)
  rw [hdecomp]
  refine (condExp_finset_sum_fun Finset.univ n hint).trans ?_
  have hall : ∀ c : ι,
      P[(f c) • fun ω ↦ if ξ n ω = c then (1 : ℝ) else 0 | ℱ n] =ᵐ[P]
        fun ω ↦ (X n ω c / ∑ j : ι, X n ω j) * f c := fun c ↦ by
    filter_upwards [condExp_smul (f c) (fun ω ↦ if ξ n ω = c then (1 : ℝ) else 0) (ℱ n),
      h.condProb_ξ n c] with ω hsmul hprob
    rw [hsmul, Pi.smul_apply, smul_eq_mul, hprob, mul_comm]
  filter_upwards [eventually_all.mpr hall] with ω hω
  exact Finset.sum_congr rfl fun c _ ↦ hω c

/-- `urnCenteredState` is `ℱ n`-measurable at step `n`. -/
theorem stronglyMeasurable_urnCenteredState (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    (v₁ : ι → ℝ) (T₀ : ℝ) (n : ℕ) :
    StronglyMeasurable[ℱ n] (urnCenteredState v₁ T₀ θ X n) := by
  refine Measurable.stronglyMeasurable ?_
  have hm_pi : @Measurable Ω (ι → ℝ) (ℱ n) MeasurableSpace.pi
      (fun ω j ↦ X n ω j - urnTotalWeight T₀ θ n * v₁ j) :=
    (@measurable_pi_iff Ω ι (fun _ ↦ ℝ) (ℱ n) _ _).mpr fun j ↦
      (h.measurable_coord n j).sub measurable_const
  exact @Measurable.comp Ω (ι → ℝ) (EuclideanSpace ℝ ι) (ℱ n) MeasurableSpace.pi _
    (WithLp.toLp 2) _ (WithLp.measurable_toLp 2 (ι → ℝ)) hm_pi

/-- `urnMartingaleDiff` is `ℱ (n + 1)`-measurable at step `n`. -/
theorem stronglyMeasurable_urnMartingaleDiff (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    (T₀ : ℝ) (n : ℕ) :
    StronglyMeasurable[ℱ (n + 1)] (urnMartingaleDiff A T₀ θ X ξ n) := by
  refine Measurable.stronglyMeasurable ?_
  have hm_pi : @Measurable Ω (ι → ℝ) (ℱ (n + 1)) MeasurableSpace.pi
      (fun ω j ↦ A (ξ n ω) j - (1 / urnTotalWeight T₀ θ n) * (Aᵀ *ᵥ X n ω) j) := by
    refine (@measurable_pi_iff Ω ι (fun _ ↦ ℝ) (ℱ (n + 1)) _ _).mpr fun j ↦ ?_
    have hA : Measurable[ℱ (n + 1)] (fun ω ↦ A (ξ n ω) j) :=
      h.measurable_comp_xi n (fun c ↦ A c j)
    have hX : Measurable[ℱ (n + 1)] (fun ω ↦ (Aᵀ *ᵥ X n ω) j) := by
      simp only [Matrix.mulVec, dotProduct, Matrix.transpose_apply]
      refine Finset.measurable_sum Finset.univ fun c _ ↦ ?_
      exact measurable_const.mul ((h.measurable_coord n c).mono (ℱ.mono n.le_succ) le_rfl)
    exact hA.sub (measurable_const.mul hX)
  exact @Measurable.comp Ω (ι → ℝ) (EuclideanSpace ℝ ι) (ℱ (n + 1)) MeasurableSpace.pi _
    (WithLp.toLp 2) _ (WithLp.measurable_toLp 2 (ι → ℝ)) hm_pi

/-- Whenever `∑ j, v₁ j = 1`, the centered state `urnCenteredState` lies almost surely in
`zeroSumSubmodule ι`. -/
theorem urnCenteredState_mem_zeroSumSubmodule_ae (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ v₁ : ι → ℝ} (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀) (hv₁ : ∑ j : ι, v₁ j = 1) (n : ℕ) :
    ∀ᵐ ω ∂P, urnCenteredState v₁ (∑ c : ι, x₀ c) θ X n ω ∈ zeroSumSubmodule ι := by
  filter_upwards [h.totalWeight_ae_eq hx₀ n] with ω htot
  rw [mem_zeroSumSubmodule_iff]
  change ∑ j : ι, (X n ω j - urnTotalWeight (∑ c : ι, x₀ c) θ n * v₁ j) = 0
  simp only [Finset.sum_sub_distrib, ← Finset.mul_sum, hv₁, mul_one, htot, sub_self]

/-- The martingale difference `urnMartingaleDiff` lies almost surely in `zeroSumSubmodule ι`. -/
theorem urnMartingaleDiff_mem_zeroSumSubmodule_ae (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ : ι → ℝ} (hx₀_pos : 0 < ∑ c : ι, x₀ c) (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀) (n : ℕ) :
    ∀ᵐ ω ∂P, urnMartingaleDiff A (∑ c : ι, x₀ c) θ X ξ n ω ∈ zeroSumSubmodule ι := by
  have hTn_ne : urnTotalWeight (∑ c : ι, x₀ c) θ n ≠ 0 :=
    (urnTotalWeight_pos hx₀_pos h.balance_pos n).ne'
  filter_upwards [h.totalWeight_ae_eq hx₀ n] with ω htot
  rw [mem_zeroSumSubmodule_iff]
  change ∑ j : ι, (A (ξ n ω) j -
    1 / urnTotalWeight (∑ c : ι, x₀ c) θ n * (Aᵀ *ᵥ X n ω) j) = 0
  simp only [Finset.sum_sub_distrib, ← Finset.mul_sum]
  rw [h.row_sum (ξ n ω), sum_transpose_mulVec_of_row_sum h.row_sum, htot]
  field_simp [hTn_ne]
  ring

/-- **Uniform almost-sure bound on `urnMartingaleDiff`**: independent of `n`,
`‖urnMartingaleDiff ... n ω‖ ≤ 2 * ∑ c, ‖WithLp.toLp 2 (A c)‖` almost surely. -/
theorem norm_urnMartingaleDiff_le_ae (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ : ι → ℝ} (hx₀_pos : 0 < ∑ c : ι, x₀ c) (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀) (n : ℕ) :
    ∀ᵐ ω ∂P,
      ‖urnMartingaleDiff A (∑ c : ι, x₀ c) θ X ξ n ω‖ ≤
        2 * ∑ c : ι, ‖WithLp.toLp 2 (A c)‖ := by
  let T₀ := ∑ c : ι, x₀ c
  have hTn_pos : 0 < urnTotalWeight T₀ θ n := urnTotalWeight_pos hx₀_pos h.balance_pos n
  filter_upwards [h.coord_bounds_ae hx₀ n] with ω hbounds
  have heq : urnMartingaleDiff A T₀ θ X ξ n ω =
      WithLp.toLp 2 (A (ξ n ω)) -
        ∑ c : ι, (X n ω c / urnTotalWeight T₀ θ n) • WithLp.toLp 2 (A c) := by
    ext j
    let projJ : EuclideanSpace ℝ ι →L[ℝ] ℝ := PiLp.proj 2 (fun _ : ι ↦ ℝ) j
    have hsum_j : (∑ c : ι, (X n ω c / urnTotalWeight T₀ θ n) • WithLp.toLp 2 (A c)) j =
        ∑ c : ι, (X n ω c / urnTotalWeight T₀ θ n) * A c j :=
      map_sum projJ
        (fun c : ι ↦ (X n ω c / urnTotalWeight T₀ θ n) • WithLp.toLp 2 (A c)) Finset.univ
    rw [PiLp.sub_apply, hsum_j, urnMartingaleDiff_apply]
    simp only [Matrix.mulVec, dotProduct, Matrix.transpose_apply, Finset.mul_sum]
    congr 1
    exact Finset.sum_congr rfl fun c _ ↦ by ring
  rw [heq]
  have h1 : ‖WithLp.toLp 2 (A (ξ n ω))‖ ≤ ∑ c : ι, ‖WithLp.toLp 2 (A c)‖ :=
    Finset.single_le_sum (f := fun c : ι ↦ ‖WithLp.toLp 2 (A c)‖)
      (fun c _ ↦ norm_nonneg _) (Finset.mem_univ (ξ n ω))
  have h2 : ‖∑ c : ι, (X n ω c / urnTotalWeight T₀ θ n) • WithLp.toLp 2 (A c)‖ ≤
      ∑ c : ι, ‖WithLp.toLp 2 (A c)‖ := by
    calc ‖∑ c : ι, (X n ω c / urnTotalWeight T₀ θ n) • WithLp.toLp 2 (A c)‖
        ≤ ∑ c : ι, ‖(X n ω c / urnTotalWeight T₀ θ n) • WithLp.toLp 2 (A c)‖ := norm_sum_le _ _
      _ ≤ ∑ c : ι, ‖WithLp.toLp 2 (A c)‖ := by
          refine Finset.sum_le_sum fun c _ ↦ ?_
          rcases hbounds c with ⟨hlo, hhi⟩
          have hdiv_nn : 0 ≤ X n ω c / urnTotalWeight T₀ θ n := div_nonneg hlo hTn_pos.le
          have hdiv_le : X n ω c / urnTotalWeight T₀ θ n ≤ 1 :=
            (div_le_one hTn_pos).mpr hhi
          rw [norm_smul, Real.norm_eq_abs, abs_of_nonneg hdiv_nn]
          exact mul_le_of_le_one_left (norm_nonneg _) hdiv_le
  linarith [norm_sub_le (WithLp.toLp 2 (A (ξ n ω)))
    (∑ c : ι, (X n ω c / urnTotalWeight T₀ θ n) • WithLp.toLp 2 (A c))]

/-- `urnMartingaleDiff` belongs to `L^p(P)` for every `p : ℝ≥0∞` under any finite measure. -/
theorem memLp_urnMartingaleDiff [IsFiniteMeasure P] (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ : ι → ℝ} (hx₀_pos : 0 < ∑ c : ι, x₀ c) (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀)
    (n : ℕ) (p : ℝ≥0∞) :
    MemLp (urnMartingaleDiff A (∑ c : ι, x₀ c) θ X ξ n) p P := by
  have hm : Measurable (urnMartingaleDiff A (∑ c : ι, x₀ c) θ X ξ n) :=
    ((h.stronglyMeasurable_urnMartingaleDiff _ n).measurable).mono (ℱ.le (n + 1)) le_rfl
  exact MemLp.of_bound hm.aestronglyMeasurable (2 * ∑ c : ι, ‖WithLp.toLp 2 (A c)‖)
    (h.norm_urnMartingaleDiff_le_ae hx₀_pos hx₀ n)

/-- **Martingale difference property**: `P[urnMartingaleDiff ... n | ℱ n] =ᵐ[P] 0`. -/
theorem condExp_urnMartingaleDiff_ae_eq_zero [IsFiniteMeasure P]
    (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ : ι → ℝ} (hx₀_pos : 0 < ∑ c : ι, x₀ c) (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀) (n : ℕ) :
    P[urnMartingaleDiff A (∑ c : ι, x₀ c) θ X ξ n | ℱ n] =ᵐ[P] 0 := by
  let T₀ := ∑ c : ι, x₀ c
  let η := urnMartingaleDiff A T₀ θ X ξ n
  have hint_η : Integrable η P :=
    memLp_one_iff_integrable.mp (h.memLp_urnMartingaleDiff hx₀_pos hx₀ n 1)
  have hcoord : ∀ j : ι, P[fun ω ↦ η ω j | ℱ n] =ᵐ[P] 0 := fun j ↦ by
    let gA : Ω → ℝ := fun ω ↦ A (ξ n ω) j
    let gSub : Ω → ℝ := fun ω ↦ (1 / urnTotalWeight T₀ θ n) * (Aᵀ *ᵥ X n ω) j
    have hm_sub : StronglyMeasurable[ℱ n] gSub := by
      refine Measurable.stronglyMeasurable (measurable_const.mul ?_)
      simp only [Matrix.mulVec, dotProduct, Matrix.transpose_apply]
      exact Finset.measurable_sum Finset.univ fun c _ ↦
        measurable_const.mul (h.measurable_coord n c)
    have hint_A : Integrable gA P := by
      have hm : Measurable gA := h.measurable_comp_xi_ambient n (fun c ↦ A c j)
      refine MemLp.integrable one_le_two
        (MemLp.of_bound hm.aestronglyMeasurable (∑ c : ι, |A c j|)
          (Eventually.of_forall fun ω ↦ ?_))
      rw [Real.norm_eq_abs]
      exact Finset.single_le_sum (f := fun c : ι ↦ |A c j|)
        (fun c _ ↦ abs_nonneg _) (Finset.mem_univ (ξ n ω))
    have hint_sub : Integrable gSub P := by
      simp only [gSub, Matrix.mulVec, dotProduct, Matrix.transpose_apply]
      refine (integrable_finset_sum_fun Finset.univ fun c _ ↦ ?_).const_mul _
      exact (h.integrable_coord n c).const_mul _
    have hsub := condExp_sub hint_A hint_sub (ℱ n)
    have hconst_self := condExp_of_stronglyMeasurable (ℱ.le n) hm_sub hint_sub
    have heq_fn : (fun ω ↦ η ω j) = gA - gSub := by ext ω; rfl
    rw [heq_fn]
    filter_upwards [hsub, h.condExp_apply_xi_ae_eq n (fun c ↦ A c j),
      h.totalWeight_ae_eq hx₀ n] with ω h1 h2 htot
    rw [h1, Pi.sub_apply, h2, hconst_self, Pi.zero_apply]
    simp only [gSub, Matrix.mulVec, dotProduct, Matrix.transpose_apply, Finset.mul_sum]
    rw [htot, sub_eq_zero]
    exact Finset.sum_congr rfl fun c _ ↦ by ring
  have hproj : ∀ j : ι,
      (fun ω ↦ (P[η | ℱ n] ω) j) =ᵐ[P] P[fun ω ↦ η ω j | ℱ n] := fun j ↦ by
    let clm_j : EuclideanSpace ℝ ι →L[ℝ] ℝ := PiLp.proj 2 (fun _ : ι ↦ ℝ) j
    exact clm_j.comp_condExp_comm (m := ℱ n) hint_η
  have hall : ∀ j : ι, ∀ᵐ ω ∂P, (P[η | ℱ n] ω) j = 0 :=
    fun j ↦ (hproj j).trans (hcoord j)
  filter_upwards [eventually_all.mpr hall] with ω hω
  ext j
  exact hω j

/-- **Stochastic-approximation recursion for `urnCenteredState`**: when `Aᵀ *ᵥ v₁ = θ • v₁` and
`0 < T₀`, `U_{n+1} = U_n + (1 / T_n) • (Aᵀ *ᵥ U_n) + η_n` almost surely. -/
theorem urnCenteredState_succ_ae_eq (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {T₀ : ℝ} {v₁ : ι → ℝ} (hT₀ : 0 < T₀) (hv₁ : Aᵀ *ᵥ v₁ = θ • v₁) (n : ℕ) :
    ∀ᵐ ω ∂P,
      urnCenteredState v₁ T₀ θ X (n + 1) ω =
        urnCenteredState v₁ T₀ θ X n ω +
          (1 / urnTotalWeight T₀ θ n) •
            WithLp.toLp 2 (Aᵀ *ᵥ (urnCenteredState v₁ T₀ θ X n ω).ofLp) +
          urnMartingaleDiff A T₀ θ X ξ n ω := by
  have hTn_ne : urnTotalWeight T₀ θ n ≠ 0 :=
    (urnTotalWeight_pos hT₀ h.balance_pos n).ne'
  filter_upwards [h.step_X n] with ω hstep
  ext j
  have hv₁_j : (Aᵀ *ᵥ v₁) j = θ * v₁ j := congrFun hv₁ j
  have hlin : (Aᵀ *ᵥ (urnCenteredState v₁ T₀ θ X n ω).ofLp) j =
      (Aᵀ *ᵥ X n ω) j - urnTotalWeight T₀ θ n * (θ * v₁ j) := by
    have hsub : (urnCenteredState v₁ T₀ θ X n ω).ofLp =
        X n ω - urnTotalWeight T₀ θ n • v₁ := by ext k; simp
    rw [hsub, Matrix.mulVec_sub, Matrix.mulVec_smul, Pi.sub_apply, Pi.smul_apply, hv₁_j,
      smul_eq_mul]
  change X (n + 1) ω j - urnTotalWeight T₀ θ (n + 1) * v₁ j =
    (X n ω j - urnTotalWeight T₀ θ n * v₁ j) +
      (1 / urnTotalWeight T₀ θ n) * (Aᵀ *ᵥ (urnCenteredState v₁ T₀ θ X n ω).ofLp) j +
      (A (ξ n ω) j - (1 / urnTotalWeight T₀ θ n) * (Aᵀ *ᵥ X n ω) j)
  rw [hstep j, urnTotalWeight_succ, hlin]
  field_simp [hTn_ne]
  ring

/-- **Conditional covariance formula for `urnMartingaleDiff`**: for every pair of colors `a, b : ι`,
`P[η_n(a) * η_n(b) | ℱ n] =ᵐ[P] (Aᵀ * (diag(p_n) - p_n ⊗ p_n) * A) a b`, where
`p_n(ω, c) = X_n(ω, c) / (T₀ + n * θ)`. -/
theorem condExp_urnMartingaleDiff_mul_ae_eq [IsFiniteMeasure P]
    (h : IsBalancedPolyaUrnProcess A θ ℱ P X ξ)
    {x₀ : ι → ℝ} (hx₀ : ∀ᵐ ω ∂P, X 0 ω = x₀)
    (n : ℕ) (a b : ι) :
    P[fun ω ↦ urnMartingaleDiff A (∑ c : ι, x₀ c) θ X ξ n ω a *
        urnMartingaleDiff A (∑ c : ι, x₀ c) θ X ξ n ω b | ℱ n] =ᵐ[P]
      fun ω ↦
        let p : ι → ℝ := fun c ↦ X n ω c / urnTotalWeight (∑ c : ι, x₀ c) θ n
        (Aᵀ * (Matrix.diagonal p - Matrix.vecMulVec p p) * A) a b := by
  let T₀ := ∑ c : ι, x₀ c
  let Tn := urnTotalWeight T₀ θ n
  let μCol : ι → Ω → ℝ := fun j ω ↦ (1 / Tn) * (Aᵀ *ᵥ X n ω) j
  have hm_μ : ∀ j : ι, StronglyMeasurable[ℱ n] (μCol j) := fun j ↦ by
    refine Measurable.stronglyMeasurable (measurable_const.mul ?_)
    simp only [Matrix.mulVec, dotProduct, Matrix.transpose_apply]
    exact Finset.measurable_sum Finset.univ fun c _ ↦
      measurable_const.mul (h.measurable_coord n c)
  have hmem_μ : ∀ j : ι, MemLp (μCol j) 2 P := fun j ↦ by
    simp only [μCol, Matrix.mulVec, dotProduct, Matrix.transpose_apply]
    refine MemLp.const_mul ?_ _
    refine memLp_finset_sum_fun Finset.univ fun c _ ↦ ?_
    exact (h.memLp_coord n c 2).const_mul _
  have hmem_A : ∀ j : ι, MemLp (fun ω ↦ A (ξ n ω) j) 2 P := fun j ↦ by
    have hm : Measurable (fun ω ↦ A (ξ n ω) j) :=
      h.measurable_comp_xi_ambient n (fun c ↦ A c j)
    refine MemLp.of_bound hm.aestronglyMeasurable (∑ c : ι, |A c j|)
      (Eventually.of_forall fun ω ↦ ?_)
    rw [Real.norm_eq_abs]
    exact Finset.single_le_sum (f := fun c : ι ↦ |A c j|)
      (fun c _ ↦ abs_nonneg _) (Finset.mem_univ (ξ n ω))
  let f1 : Ω → ℝ := fun ω ↦ A (ξ n ω) a * A (ξ n ω) b
  let f2 : Ω → ℝ := (μCol b) * (fun ω ↦ A (ξ n ω) a)
  let f3 : Ω → ℝ := (μCol a) * (fun ω ↦ A (ξ n ω) b)
  let f4 : Ω → ℝ := (μCol a) * (μCol b)
  have hint1 : Integrable f1 P := (hmem_A a).integrable_mul (hmem_A b)
  have hint2 : Integrable f2 P := (hmem_μ b).integrable_mul (hmem_A a)
  have hint3 : Integrable f3 P := (hmem_μ a).integrable_mul (hmem_A b)
  have hint4 : Integrable f4 P := (hmem_μ a).integrable_mul (hmem_μ b)
  have hprod : (fun ω ↦ urnMartingaleDiff A T₀ θ X ξ n ω a *
      urnMartingaleDiff A T₀ θ X ξ n ω b) = f1 - f2 - f3 + f4 := by
    ext ω
    simp only [urnMartingaleDiff_apply, f1, f2, f3, f4, μCol, T₀, Tn, Pi.add_apply, Pi.sub_apply,
      Pi.mul_apply]
    ring
  rw [hprod]
  have hc1 := h.condExp_apply_xi_ae_eq n (fun c ↦ A c a * A c b)
  have hc2 : P[f2 | ℱ n] =ᵐ[P]
      fun ω ↦ μCol b ω * ∑ c : ι, (X n ω c / ∑ j : ι, X n ω j) * A c a := by
    have hp := condExp_mul_of_stronglyMeasurable_left (hm_μ b) hint2
      (memLp_one_iff_integrable.mp ((hmem_A a).mono_exponent one_le_two))
    filter_upwards [hp, h.condExp_apply_xi_ae_eq n (fun c ↦ A c a)] with ω hmul hxi
    change P[μCol b * fun ω' ↦ A (ξ n ω') a | ℱ n] ω = _
    rw [hmul, Pi.mul_apply, hxi]
  have hc3 : P[f3 | ℱ n] =ᵐ[P]
      fun ω ↦ μCol a ω * ∑ c : ι, (X n ω c / ∑ j : ι, X n ω j) * A c b := by
    have hp := condExp_mul_of_stronglyMeasurable_left (hm_μ a) hint3
      (memLp_one_iff_integrable.mp ((hmem_A b).mono_exponent one_le_two))
    filter_upwards [hp, h.condExp_apply_xi_ae_eq n (fun c ↦ A c b)] with ω hmul hxi
    change P[μCol a * fun ω' ↦ A (ξ n ω') b | ℱ n] ω = _
    rw [hmul, Pi.mul_apply, hxi]
  have hc4 : P[f4 | ℱ n] = f4 :=
    condExp_of_stronglyMeasurable (ℱ.le n) ((hm_μ a).mul (hm_μ b)) hint4
  have hlin : P[f1 - f2 - f3 + f4 | ℱ n] =ᵐ[P]
      P[f1 | ℱ n] - P[f2 | ℱ n] - P[f3 | ℱ n] + P[f4 | ℱ n] := by
    filter_upwards [condExp_add ((hint1.sub hint2).sub hint3) hint4 (ℱ n),
      condExp_sub (hint1.sub hint2) hint3 (ℱ n),
      condExp_sub hint1 hint2 (ℱ n)] with ω ha hs1 hs2
    simp only [Pi.add_apply, Pi.sub_apply] at ha hs1 hs2 ⊢
    rw [ha, hs1, hs2]
  filter_upwards [hlin, hc1, hc2, hc3, h.totalWeight_ae_eq hx₀ n] with
    ω hl h1 h2 h3 htot
  simp only [Pi.add_apply, Pi.sub_apply] at hl
  rw [hl, h1, h2, h3, hc4, htot]
  dsimp only [f4, Pi.mul_apply]
  let p : ι → ℝ := fun c ↦ X n ω c / Tn
  have hμa : μCol a ω = ∑ c : ι, p c * A c a := by
    simp only [μCol, p, Matrix.mulVec, dotProduct, Matrix.transpose_apply, Finset.mul_sum]
    exact Finset.sum_congr rfl fun c _ ↦ by ring
  have hμb : μCol b ω = ∑ c : ι, p c * A c b := by
    simp only [μCol, p, Matrix.mulVec, dotProduct, Matrix.transpose_apply, Finset.mul_sum]
    exact Finset.sum_congr rfl fun c _ ↦ by ring
  change (∑ c : ι, p c * (A c a * A c b)) - μCol b ω * (∑ c : ι, p c * A c a) -
      μCol a ω * (∑ c : ι, p c * A c b) + μCol a ω * μCol b ω =
    (Aᵀ * (Matrix.diagonal p - Matrix.vecMulVec p p) * A) a b
  rw [hμa, hμb]
  have halg : (∑ c : ι, p c * (A c a * A c b)) -
      (∑ c : ι, p c * A c b) * (∑ c : ι, p c * A c a) -
      (∑ c : ι, p c * A c a) * (∑ c : ι, p c * A c b) +
      (∑ c : ι, p c * A c a) * (∑ c : ι, p c * A c b) =
      (∑ c : ι, p c * (A c a * A c b)) -
        (∑ c : ι, p c * A c a) * (∑ d : ι, p d * A d b) := by ring
  rw [halg]
  have hmat1 : (Aᵀ * Matrix.diagonal p * A) a b = ∑ c : ι, p c * (A c a * A c b) := by
    simp only [Matrix.mul_apply, Matrix.transpose_apply, Matrix.diagonal_apply]
    refine Finset.sum_congr rfl fun c _ ↦ ?_
    simp only [mul_ite, mul_zero, Finset.sum_ite_eq', Finset.mem_univ, ↓reduceIte]
    ring
  have hmat2 : (Aᵀ * Matrix.vecMulVec p p * A) a b =
      (∑ c : ι, p c * A c a) * (∑ d : ι, p d * A d b) := by
    simp only [Matrix.mul_apply, Matrix.transpose_apply, Matrix.vecMulVec_apply]
    rw [Finset.mul_sum]
    refine Finset.sum_congr rfl fun d _ ↦ ?_
    rw [Finset.sum_mul, Finset.sum_mul]
    exact Finset.sum_congr rfl fun c _ ↦ by ring
  rw [Matrix.mul_sub, Matrix.sub_mul, Matrix.sub_apply, hmat1, hmat2]

end IsBalancedPolyaUrnProcess

end ProcessProperties

/-! ### 3. Canonical Ionescu–Tulcea Trajectory Law for Tenable Weighted Urns -/

/-- Specification of a tenable weighted integer balanced multicolor Pólya urn: each color `j : ι`
has unit ball weight `w j > 0`, integer replacement counts `AInt c j` satisfying `AInt c c ≥ -1`
and `AInt c j ≥ 0` for `c ≠ j` (allowing single-ball self-removal on draw), constant positive row
weight addition `θ > 0`, and non-empty initial ball counts `q₀ : ι → ℕ`. -/
structure BalancedPolyaUrn (ι : Type*) [Fintype ι] where
  /-- Positive unit ball weight for each color. -/
  w : ι → ℝ
  /-- Integer replacement matrix in ball units. -/
  AInt : Matrix ι ι ℤ
  /-- Initial integer ball counts for each color. -/
  q₀ : ι → ℕ
  /-- Constant total weight added per draw. -/
  θ : ℝ
  /-- Every color has strictly positive ball weight. -/
  weight_pos : ∀ j : ι, 0 < w j
  /-- Diagonal replacement removes at most the drawn ball (`-1 ≤ AInt c c`). -/
  diag_ge : ∀ c : ι, -1 ≤ AInt c c
  /-- Off-diagonal replacements never remove balls (`0 ≤ AInt c j` for `c ≠ j`). -/
  offDiag_nonneg : ∀ c j : ι, c ≠ j → 0 ≤ AInt c j
  /-- Balanced replacement: every row adds exact total weight `θ`. -/
  row_sum : ∀ c : ι, ∑ j : ι, (AInt c j : ℝ) * w j = θ
  /-- Strictly positive balance parameter `θ > 0`. -/
  balance_pos : 0 < θ
  /-- Strictly positive initial total urn weight. -/
  init_pos : 0 < ∑ j : ι, (q₀ j : ℝ) * w j

namespace BalancedPolyaUrn

variable {ι : Type*} [Fintype ι]

/-- Real replacement matrix `A c j = AInt c j * w j` of a `BalancedPolyaUrn`. -/
def replacementMatrix (U : BalancedPolyaUrn ι) : Matrix ι ι ℝ :=
  Matrix.of fun c j ↦ (U.AInt c j : ℝ) * U.w j

@[simp, grind =]
theorem replacementMatrix_apply (U : BalancedPolyaUrn ι) (c j : ι) :
    U.replacementMatrix c j = (U.AInt c j : ℝ) * U.w j := by
  rfl

/-- Balanced row-sum identity `∑ j, U.replacementMatrix c j = U.θ`. -/
theorem replacementMatrix_row_sum (U : BalancedPolyaUrn ι) (c : ι) :
    ∑ j : ι, U.replacementMatrix c j = U.θ := by
  simpa [replacementMatrix_apply] using U.row_sum c

/-- Initial real composition vector `x₀ j = q₀ j * w j` of a `BalancedPolyaUrn`. -/
def initComposition (U : BalancedPolyaUrn ι) : ι → ℝ :=
  fun j ↦ (U.q₀ j : ℝ) * U.w j

@[simp, grind =]
theorem initComposition_apply (U : BalancedPolyaUrn ι) (j : ι) :
    U.initComposition j = (U.q₀ j : ℝ) * U.w j := by
  rfl

/-- Non-emptiness of the color set `ι` implied by `init_pos`. -/
theorem nonempty_index (U : BalancedPolyaUrn ι) : Nonempty ι := by
  by_contra hempty
  rw [not_nonempty_iff] at hempty
  have h0 : ∑ j : ι, (U.q₀ j : ℝ) * U.w j = 0 := Finset.sum_of_isEmpty _
  linarith [U.init_pos]

end BalancedPolyaUrn

/-- Canonical `n`-th drawn color `ξ_n(ω) = ω (n + 1)` on `ℕ → ι`. -/
def urnTrajectoryDraw {ι : Type*} (n : ℕ) (ω : ℕ → ι) : ι :=
  ω (n + 1)

@[simp, grind =]
theorem urnTrajectoryDraw_apply {ι : Type*} (n : ℕ) (ω : ℕ → ι) :
    urnTrajectoryDraw n ω = ω (n + 1) := by
  rfl

/-- Canonical composition trajectory `X_n(ω)` on the draw-sequence sample space `ℕ → ι`, driven by
draws `ξ_k(ω) = ω (k + 1)` so that `X_0(ω) = U.initComposition` and `X_n` is `Filtration.piLE n`
measurable. -/
def urnTrajectoryState {ι : Type*} [Fintype ι] (U : BalancedPolyaUrn ι) :
    ℕ → (ℕ → ι) → (ι → ℝ)
  | 0, _ => U.initComposition
  | n + 1, ω => fun j ↦ urnTrajectoryState U n ω j + U.replacementMatrix (ω (n + 1)) j

@[simp, grind =]
theorem urnTrajectoryState_zero {ι : Type*} [Fintype ι] (U : BalancedPolyaUrn ι) (ω : ℕ → ι) :
    urnTrajectoryState U 0 ω = U.initComposition := by
  rfl

@[simp, grind =]
theorem urnTrajectoryState_succ {ι : Type*} [Fintype ι] (U : BalancedPolyaUrn ι) (n : ℕ)
    (ω : ℕ → ι) (j : ι) :
    urnTrajectoryState U (n + 1) ω j =
      urnTrajectoryState U n ω j + U.replacementMatrix (ω (n + 1)) j := by
  rfl

/-- Prefix composition `urnPrefixState U n u` on `Finset.Iic n → ι` matching
`urnTrajectoryState`. -/
def urnPrefixState {ι : Type*} [Fintype ι] (U : BalancedPolyaUrn ι) :
    (n : ℕ) → (Finset.Iic n → ι) → (ι → ℝ)
  | 0, _ => U.initComposition
  | n + 1, u =>
    fun j ↦
      urnPrefixState U n (frestrictLe₂ (π := fun _ : ℕ ↦ ι) n.le_succ u) j +
        U.replacementMatrix (u ⟨n + 1, Finset.mem_Iic.mpr le_rfl⟩) j

private lemma urnTrajectoryState_eq_prefix {ι : Type*} [Fintype ι] (U : BalancedPolyaUrn ι)
    (n : ℕ) (ω : ℕ → ι) :
    urnTrajectoryState U n ω = urnPrefixState U n (frestrictLe n ω) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    ext j
    simp only [urnTrajectoryState_succ, urnPrefixState]
    have hrestrict : frestrictLe₂ (π := fun _ : ℕ ↦ ι) n.le_succ (frestrictLe (n + 1) ω) =
        frestrictLe n ω := by
      ext k; rfl
    rw [ih, hrestrict]
    rfl

private lemma sum_urnTrajectoryState_eq {ι : Type*} [Fintype ι] (U : BalancedPolyaUrn ι)
    (n : ℕ) (ω : ℕ → ι) :
    ∑ j : ι, urnTrajectoryState U n ω j =
      urnTotalWeight (∑ c : ι, U.initComposition c) U.θ n := by
  induction n with
  | zero => simp [urnTotalWeight]
  | succ n ih =>
    simp only [urnTrajectoryState_succ, Finset.sum_add_distrib, ih, U.replacementMatrix_apply,
      U.row_sum (ω (n + 1)), urnTotalWeight_succ]

private lemma measure_finset_sum_apply {α β : Type*} [MeasurableSpace β] (s : Finset α)
    (μ : α → Measure β) (t : Set β) : (∑ a ∈ s, μ a) t = ∑ a ∈ s, μ a t := by
  classical
  induction s using Finset.induction_on with
  | empty => simp
  | insert a s ha ih =>
    rw [Finset.sum_insert ha, Measure.add_apply, ih, Finset.sum_insert ha]

section CanonicalTrajectory

variable {ι : Type*} [Fintype ι] [MeasurableSpace ι] [DiscreteMeasurableSpace ι]

/-- One-step categorical draw probability measure on `ι` associated with a weight vector `x`:
proportional to `x c / ∑ j, x j` when `x ≥ 0` and `∑ j, x j > 0`, and uniform on `ι` otherwise. -/
noncomputable def urnDrawMeasure (U : BalancedPolyaUrn ι) (x : ι → ℝ) : Measure ι :=
  let _ := U
  @ite (Measure ι) ((∀ c : ι, 0 ≤ x c) ∧ 0 < ∑ j : ι, x j) (Classical.propDecidable _)
    (∑ c : ι, ENNReal.ofReal (x c / ∑ j : ι, x j) • Measure.dirac c)
    ((Fintype.card ι : ℝ≥0∞)⁻¹ • ∑ c : ι, Measure.dirac c)

omit [DiscreteMeasurableSpace ι] in
private lemma isProbabilityMeasure_uniform (U : BalancedPolyaUrn ι) :
    IsProbabilityMeasure ((Fintype.card ι : ℝ≥0∞)⁻¹ • ∑ c : ι, Measure.dirac c) := by
  have _ := U.nonempty_index
  refine ⟨?_⟩
  rw [Measure.smul_apply, measure_finset_sum_apply, smul_eq_mul]
  have hsum : (∑ c : ι, (Measure.dirac c : Measure ι) Set.univ) = (Fintype.card ι : ℝ≥0∞) := by
    simp [Measure.dirac_apply' _ MeasurableSet.univ]
  rw [hsum]
  exact ENNReal.inv_mul_cancel (Nat.cast_ne_zero.mpr Fintype.card_ne_zero)
    (ENNReal.natCast_ne_top _)

omit [DiscreteMeasurableSpace ι] in
/-- Every one-step draw distribution `urnDrawMeasure U x` is a probability measure on `ι`. -/
instance instIsProbabilityMeasureUrnDrawMeasure (U : BalancedPolyaUrn ι) (x : ι → ℝ) :
    IsProbabilityMeasure (urnDrawMeasure U x) := by
  classical
  unfold urnDrawMeasure
  split_ifs with hx
  · rcases hx with ⟨hnn, hpos⟩
    refine ⟨?_⟩
    rw [measure_finset_sum_apply]
    have hterm : ∀ c : ι,
        (ENNReal.ofReal (x c / ∑ j : ι, x j) • Measure.dirac c) Set.univ =
          ENNReal.ofReal (x c / ∑ j : ι, x j) := fun c ↦ by
      rw [Measure.smul_apply, Measure.dirac_apply' _ MeasurableSet.univ, Set.indicator_univ,
        Pi.one_apply, smul_eq_mul, mul_one]
    simp_rw [hterm]
    rw [← ENNReal.ofReal_sum_of_nonneg fun c _ ↦ div_nonneg (hnn c) hpos.le,
      ← Finset.sum_div, div_self hpos.ne', ENNReal.ofReal_one]
  · exact isProbabilityMeasure_uniform U

private lemma urnDrawMeasure_singleton_of_valid (U : BalancedPolyaUrn ι) {x : ι → ℝ}
    (hnn : ∀ c : ι, 0 ≤ x c) (hpos : 0 < ∑ j : ι, x j) (c : ι) :
    urnDrawMeasure U x {c} = ENNReal.ofReal (x c / ∑ j : ι, x j) := by
  classical
  unfold urnDrawMeasure
  rw [if_pos ⟨hnn, hpos⟩, measure_finset_sum_apply]
  have hterm : ∀ d : ι,
      (ENNReal.ofReal (x d / ∑ j : ι, x j) • Measure.dirac d) {c} =
        if d = c then ENNReal.ofReal (x d / ∑ j : ι, x j) else 0 := fun d ↦ by
    rw [Measure.smul_apply, Measure.dirac_apply' _ (measurableSet_singleton c), smul_eq_mul]
    by_cases hdc : d = c <;> simp [hdc]
  simp_rw [hterm]
  simp

private lemma integral_indicator_urnDrawMeasure [DecidableEq ι] (U : BalancedPolyaUrn ι)
    {x : ι → ℝ} (hnn : ∀ c : ι, 0 ≤ x c) (hpos : 0 < ∑ j : ι, x j) (c : ι) :
    ∫ y : ι, (if y = c then (1 : ℝ) else 0) ∂(urnDrawMeasure U x) =
      x c / ∑ j : ι, x j := by
  have heq : (fun y : ι ↦ if y = c then (1 : ℝ) else 0) =
      Set.indicator ({c} : Set ι) (fun _ ↦ (1 : ℝ)) := by
    ext y; simp [Set.indicator_apply]
  rw [heq, integral_indicator_const _ (measurableSet_singleton c), smul_eq_mul, mul_one,
    Measure.real, urnDrawMeasure_singleton_of_valid U hnn hpos c,
    ENNReal.toReal_ofReal (div_nonneg (hnn c) hpos.le)]

/-- History-dependent Ionescu–Tulcea Markov kernel for step `n` of a `BalancedPolyaUrn`. -/
noncomputable def multicolorPolyaUrnKernel (U : BalancedPolyaUrn ι) (n : ℕ) :
    Kernel (Finset.Iic n → ι) ι where
  toFun u := urnDrawMeasure U (urnPrefixState U n u)
  measurable' := measurable_of_countable _

/-- Evaluation of `ProbabilityTheory.multicolorPolyaUrnKernel` at a prefix `u`. -/
theorem multicolorPolyaUrnKernel_apply (U : BalancedPolyaUrn ι) (n : ℕ)
    (u : Finset.Iic n → ι) :
    multicolorPolyaUrnKernel U n u = urnDrawMeasure U (urnPrefixState U n u) := by
  rfl

/-- Each `multicolorPolyaUrnKernel U n` is a Markov kernel. -/
instance instIsMarkovKernelMulticolorPolyaUrnKernel (U : BalancedPolyaUrn ι) (n : ℕ) :
    IsMarkovKernel (multicolorPolyaUrnKernel U n) :=
  ⟨fun u ↦ inferInstanceAs (IsProbabilityMeasure (urnDrawMeasure U (urnPrefixState U n u)))⟩

/-- Canonical Ionescu–Tulcea trajectory probability measure on `ℕ → ι` for a tenable weighted
`BalancedPolyaUrn`. -/
noncomputable def multicolorPolyaUrnMeasure (U : BalancedPolyaUrn ι) : Measure (ℕ → ι) :=
  Kernel.trajMeasure (X := fun _ : ℕ ↦ ι) (urnDrawMeasure U U.initComposition)
    (multicolorPolyaUrnKernel U)

/-- Definitional unfolding of `ProbabilityTheory.multicolorPolyaUrnMeasure`. -/
theorem multicolorPolyaUrnMeasure_def (U : BalancedPolyaUrn ι) :
    multicolorPolyaUrnMeasure U =
      Kernel.trajMeasure (X := fun _ : ℕ ↦ ι) (urnDrawMeasure U U.initComposition)
        (multicolorPolyaUrnKernel U) := by
  rfl

/-- `multicolorPolyaUrnMeasure U` is a probability measure on `ℕ → ι`. -/
instance instIsProbabilityMeasureMulticolorPolyaUrnMeasure (U : BalancedPolyaUrn ι) :
    IsProbabilityMeasure (multicolorPolyaUrnMeasure U) := by
  rw [multicolorPolyaUrnMeasure_def]
  infer_instance

private lemma measure_zero_draw_of_zero_weight (U : BalancedPolyaUrn ι) (n : ℕ) (c : ι) :
    multicolorPolyaUrnMeasure U
      {ω : ℕ → ι | (∀ j : ι, 0 ≤ urnTrajectoryState U n ω j) ∧
        urnTrajectoryState U n ω c = 0 ∧ ω (n + 1) = c} = 0 := by
  have hpos_n : 0 < urnTotalWeight (∑ j : ι, U.initComposition j) U.θ n :=
    urnTotalWeight_pos U.init_pos U.balance_pos n
  let S : Set (Finset.Iic n → ι) :=
    {u | (∀ j : ι, 0 ≤ urnPrefixState U n u j) ∧
      0 < ∑ j : ι, urnPrefixState U n u j ∧ urnPrefixState U n u c = 0}
  have hsub : {ω : ℕ → ι | (∀ j : ι, 0 ≤ urnTrajectoryState U n ω j) ∧
      urnTrajectoryState U n ω c = 0 ∧ ω (n + 1) = c} ⊆
      (fun ω : ℕ → ι ↦ (frestrictLe n ω, ω (n + 1))) ⁻¹' (S ×ˢ ({c} : Set ι)) := by
    intro ω ⟨hnn, hc0, hdraw⟩
    refine ⟨⟨?_, ?_, ?_⟩, hdraw⟩
    · intro j
      rw [← urnTrajectoryState_eq_prefix]
      exact hnn j
    · rw [← urnTrajectoryState_eq_prefix, sum_urnTrajectoryState_eq]
      exact hpos_n
    · rw [← urnTrajectoryState_eq_prefix]
      exact hc0
  refine measure_mono_null hsub ?_
  have hm_pair : Measurable (fun ω : ℕ → ι ↦ (frestrictLe n ω, ω (n + 1))) :=
    (measurable_frestrictLe n).prodMk (measurable_pi_apply (n + 1))
  have hm_prod : MeasurableSet (S ×ˢ ({c} : Set ι)) :=
    (DiscreteMeasurableSpace.forall_measurableSet S).prod (measurableSet_singleton c)
  rw [← Measure.map_apply hm_pair hm_prod, multicolorPolyaUrnMeasure_def,
    ← Kernel.map_frestrictLe_trajMeasure_compProd_eq_map_trajMeasure,
    Measure.compProd_apply hm_prod]
  refine (lintegral_eq_zero_iff (Kernel.measurable_kernel_prodMk_left hm_prod)).mpr ?_
  refine Eventually.of_forall fun u ↦ ?_
  change multicolorPolyaUrnKernel U n u (Prod.mk u ⁻¹' (S ×ˢ ({c} : Set ι))) = 0
  by_cases hu : u ∈ S
  · rcases hu with ⟨hnn, hpos, hc0⟩
    have hpre : Prod.mk u ⁻¹' (S ×ˢ ({c} : Set ι)) = ({c} : Set ι) := by
      ext y; simp [S, hnn, hpos, hc0]
    rw [hpre, multicolorPolyaUrnKernel_apply, urnDrawMeasure_singleton_of_valid U hnn hpos c,
      hc0, zero_div, ENNReal.ofReal_zero]
  · have hpre : Prod.mk u ⁻¹' (S ×ˢ ({c} : Set ι)) = ∅ := by
      ext y; simp [hu]
    simp [hpre]

private lemma ae_nat_counts_urnTrajectoryState (U : BalancedPolyaUrn ι) :
    ∀ n : ℕ, ∀ᵐ ω ∂multicolorPolyaUrnMeasure U,
      ∃ q : ι → ℕ, ∀ j : ι, urnTrajectoryState U n ω j = (q j : ℝ) * U.w j := by
  intro n
  induction n with
  | zero =>
    exact Eventually.of_forall fun ω ↦ ⟨U.q₀, fun j ↦ rfl⟩
  | succ n ih =>
    have hbad : ∀ c : ι, ∀ᵐ ω ∂multicolorPolyaUrnMeasure U,
        ¬ ((∀ j : ι, 0 ≤ urnTrajectoryState U n ω j) ∧
          urnTrajectoryState U n ω c = 0 ∧ ω (n + 1) = c) :=
      fun c ↦ compl_mem_ae_iff.mpr (measure_zero_draw_of_zero_weight U n c)
    filter_upwards [ih, eventually_all.mpr hbad] with ω ⟨q, hq⟩ hnotbad
    have hnn : ∀ j : ι, 0 ≤ urnTrajectoryState U n ω j := fun j ↦ by
      rw [hq j]; exact mul_nonneg (Nat.cast_nonneg _) (U.weight_pos j).le
    let c := ω (n + 1)
    have hqc_add_nn : ∀ j : ι, 0 ≤ (q j : ℤ) + U.AInt c j := fun j ↦ by
      by_cases hjc : c = j
      · subst hjc
        have hne0 : q c ≠ 0 := by
          intro hq0
          apply hnotbad c
          refine ⟨hnn, ?_, rfl⟩
          rw [hq c, hq0, Nat.cast_zero, zero_mul]
        have h1 : (1 : ℤ) ≤ (q c : ℤ) := Nat.one_le_cast.mpr (Nat.pos_of_ne_zero hne0)
        linarith [U.diag_ge c]
      · have h1 : 0 ≤ (q j : ℤ) := Nat.cast_nonneg _
        linarith [U.offDiag_nonneg c j hjc]
    refine ⟨fun j ↦ Int.toNat ((q j : ℤ) + U.AInt c j), fun j ↦ ?_⟩
    rw [urnTrajectoryState_succ, hq j, U.replacementMatrix_apply]
    have hcast : ((Int.toNat ((q j : ℤ) + U.AInt c j) : ℕ) : ℝ) =
        (q j : ℝ) + (U.AInt c j : ℝ) := by
      have hz : ((Int.toNat ((q j : ℤ) + U.AInt c j) : ℕ) : ℤ) = (q j : ℤ) + U.AInt c j :=
        Int.toNat_of_nonneg (hqc_add_nn j)
      exact_mod_cast hz
    rw [hcast]
    ring

/-- **Canonical balanced urn trajectory theorem**: for every tenable weighted `BalancedPolyaUrn`,
its Ionescu–Tulcea path measure `multicolorPolyaUrnMeasure U` on `(ℕ → ι, Filtration.piLE)`
satisfies `IsBalancedPolyaUrnProcess`. -/
theorem isBalancedPolyaUrnProcess_multicolorPolyaUrnMeasure [DecidableEq ι]
    (U : BalancedPolyaUrn ι) :
    IsBalancedPolyaUrnProcess U.replacementMatrix U.θ
      (Filtration.piLE (X := fun _ : ℕ ↦ ι)) (multicolorPolyaUrnMeasure U)
      (urnTrajectoryState U) urnTrajectoryDraw := by
  let P := multicolorPolyaUrnMeasure U
  let ℱ := Filtration.piLE (X := fun _ : ℕ ↦ ι)
  have hadapt : ∀ n : ℕ, Measurable[ℱ n] (urnTrajectoryState U n) := fun n ↦ by
    have hpref : Measurable (urnPrefixState U n) := measurable_of_countable _
    have h1 : Measurable[ℱ n] (frestrictLe (π := fun _ : ℕ ↦ ι) n) := by
      rw [Filtration.piLE_eq_comap_frestrictLe]
      exact comap_measurable _
    have heq : urnTrajectoryState U n = urnPrefixState U n ∘ frestrictLe n :=
      funext (urnTrajectoryState_eq_prefix U n)
    rw [heq]
    exact hpref.comp h1
  have hm_ξ_inst : ∀ n : ℕ, Measurable[ℱ (n + 1)] (urnTrajectoryDraw (ι := ι) n) := fun n ↦ by
    let idx : Finset.Iic (n + 1) := ⟨n + 1, Finset.mem_Iic.mpr le_rfl⟩
    rw [Filtration.piLE_eq_comap_frestrictLe]
    exact (measurable_pi_apply idx).comp (comap_measurable (frestrictLe (n + 1)))
  have hm_ξ : ∀ n : ℕ, @Measurable (ℕ → ι) ι (ℱ (n + 1)) ⊤ (urnTrajectoryDraw n) :=
    fun n s _ ↦ hm_ξ_inst n (DiscreteMeasurableSpace.forall_measurableSet s)
  have hnonneg : ∀ n : ℕ, ∀ᵐ ω ∂P, ∀ c : ι, 0 ≤ urnTrajectoryState U n ω c := fun n ↦ by
    filter_upwards [ae_nat_counts_urnTrajectoryState U n] with ω ⟨q, hq⟩ c
    rw [hq c]
    exact mul_nonneg (Nat.cast_nonneg _) (U.weight_pos c).le
  refine
    { row_sum := U.row_sum
      balance_pos := U.balance_pos
      init_exists := ⟨U.initComposition,
        fun c ↦ mul_nonneg (Nat.cast_nonneg _) (U.weight_pos c).le,
        U.init_pos, Eventually.of_forall fun _ ↦ rfl⟩
      adapted_X := hadapt
      measurable_ξ := hm_ξ
      nonneg_X := hnonneg
      step_X := fun n ↦ Eventually.of_forall fun ω j ↦ rfl
      condProb_ξ := fun n c ↦ ?_ }
  let f : (ℕ → ι) → ℝ := fun ω ↦ if urnTrajectoryDraw n ω = c then 1 else 0
  let g : (ℕ → ι) → ℝ := fun ω ↦
    urnTrajectoryState U n ω c / ∑ j : ι, urnTrajectoryState U n ω j
  have hf_int : Integrable f P := by
    have hm : Measurable f :=
      Measurable.ite ((hm_ξ_inst n).mono (ℱ.le (n + 1)) le_rfl (measurableSet_singleton c))
        measurable_const measurable_const
    refine MemLp.integrable one_le_two
      (MemLp.of_bound hm.aestronglyMeasurable 1 (Eventually.of_forall fun ω ↦ ?_))
    by_cases hc : ω (n + 1) = c <;> simp [f, urnTrajectoryDraw, hc]
  have hg_sm : StronglyMeasurable[ℱ n] g := by
    refine Measurable.stronglyMeasurable ?_
    exact ((measurable_pi_apply c).comp (hadapt n)).div
      (Finset.measurable_sum Finset.univ fun j _ ↦ (measurable_pi_apply j).comp (hadapt n))
  have hpos_n : 0 < urnTotalWeight (∑ j : ι, U.initComposition j) U.θ n :=
    urnTotalWeight_pos U.init_pos U.balance_pos n
  have hg_int : Integrable g P := by
    refine MemLp.integrable one_le_two
      (MemLp.of_bound (hg_sm.measurable.mono (ℱ.le n) le_rfl).aestronglyMeasurable 1 ?_)
    filter_upwards [hnonneg n] with ω hnn
    have hsum_eq := sum_urnTrajectoryState_eq U n ω
    have hlo : 0 ≤ g ω := div_nonneg (hnn c) (by linarith)
    have hhi : g ω ≤ 1 := (div_le_one (by linarith)).mpr
      (Finset.single_le_sum (fun j _ ↦ hnn j) (Finset.mem_univ c))
    rw [Real.norm_eq_abs, abs_of_nonneg hlo]
    exact hhi
  symm
  refine ae_eq_condExp_of_forall_setIntegral_eq (ℱ.le n) hf_int
    (fun s _ _ ↦ hg_int.integrableOn) ?_ hg_sm.aestronglyMeasurable
  intro s hs _
  rw [Filtration.piLE_eq_comap_frestrictLe] at hs
  rcases hs with ⟨t, ht, rfl⟩
  have hcomp : P.map (frestrictLe n) ⊗ₘ multicolorPolyaUrnKernel U n =
      P.map (fun ω : ℕ → ι ↦ (frestrictLe n ω, ω (n + 1))) := by
    rw [show P = multicolorPolyaUrnMeasure U from rfl, multicolorPolyaUrnMeasure_def]
    exact Kernel.map_frestrictLe_trajMeasure_compProd_eq_map_trajMeasure
  let indPair : (Finset.Iic n → ι) × ι → ℝ := fun p ↦ if p.2 = c then 1 else 0
  have hindPair_meas : Measurable indPair :=
    Measurable.ite (measurable_snd (measurableSet_singleton c)) measurable_const measurable_const
  have hindPair_int : Integrable indPair
      (P.map (frestrictLe n) ⊗ₘ multicolorPolyaUrnKernel U n) := by
    rw [hcomp, integrable_map_measure hindPair_meas.aestronglyMeasurable
      ((measurable_frestrictLe n).prodMk (measurable_pi_apply (n + 1))).aemeasurable]
    exact hf_int
  have hrhs : ∫ ω in frestrictLe n ⁻¹' t, f ω ∂P =
      ∫ p in t ×ˢ Set.univ, indPair p
        ∂(P.map (frestrictLe n) ⊗ₘ multicolorPolyaUrnKernel U n) := by
    have hpre : frestrictLe n ⁻¹' t =
        (fun ω : ℕ → ι ↦ (frestrictLe n ω, ω (n + 1))) ⁻¹' (t ×ˢ Set.univ) := by
      ext ω; simp
    rw [hcomp, setIntegral_map (ht.prod MeasurableSet.univ) hindPair_meas.aestronglyMeasurable
      ((measurable_frestrictLe n).prodMk (measurable_pi_apply (n + 1))).aemeasurable, ← hpre]
    rfl
  rw [hrhs, Measure.setIntegral_compProd ht MeasurableSet.univ hindPair_int.integrableOn]
  let gPref : (Finset.Iic n → ι) → ℝ := fun u ↦
    urnPrefixState U n u c / ∑ j : ι, urnPrefixState U n u j
  have hgPref_meas : Measurable gPref := measurable_of_countable _
  have hpref_valid : ∀ᵐ u ∂(P.map (frestrictLe n)),
      (∀ j : ι, 0 ≤ urnPrefixState U n u j) ∧ 0 < ∑ j : ι, urnPrefixState U n u j := by
    refine (ae_map_iff (measurable_frestrictLe (X := fun _ : ℕ ↦ ι) n).aemeasurable
      (DiscreteMeasurableSpace.forall_measurableSet _)).mpr ?_
    filter_upwards [hnonneg n] with ω hnn
    refine ⟨fun j ↦ ?_, ?_⟩
    · rw [← urnTrajectoryState_eq_prefix]
      exact hnn j
    · rw [← urnTrajectoryState_eq_prefix, sum_urnTrajectoryState_eq]
      exact hpos_n
  have hinner : ∀ᵐ u ∂(P.map (frestrictLe n)),
      gPref u = ∫ y : ι, indPair (u, y) ∂(multicolorPolyaUrnKernel U n u) := by
    filter_upwards [hpref_valid] with u ⟨hnn, hpos⟩
    rw [multicolorPolyaUrnKernel_apply]
    exact (integral_indicator_urnDrawMeasure U hnn hpos c).symm
  have hlhs : ∫ ω in frestrictLe n ⁻¹' t, g ω ∂P = ∫ u in t, gPref u ∂(P.map (frestrictLe n)) := by
    have heq : g = fun ω ↦ gPref (frestrictLe n ω) := by
      ext ω; simp [g, gPref, urnTrajectoryState_eq_prefix]
    rw [heq]
    exact (setIntegral_map ht hgPref_meas.aestronglyMeasurable
      (measurable_frestrictLe n).aemeasurable).symm
  rw [hlhs]
  refine setIntegral_congr_ae ht ?_
  filter_upwards [hinner] with u hu _
  simp only [Measure.restrict_univ]
  exact hu

end CanonicalTrajectory

end ProbabilityTheory
