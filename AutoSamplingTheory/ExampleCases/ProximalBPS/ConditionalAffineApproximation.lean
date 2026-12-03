import AutoSamplingTheory.ExampleCases.ProximalBPS.RoughMeanGradient
import AutoSamplingTheory.ExampleCases.ProximalBPS.CenteredDefectOperator
import AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalScoreDomain
import AutoSamplingTheory.ExampleCases.ProximalBPS.GaussianReflection
import AutoSamplingTheory.TechnicalLemmas.Analysis.Calculus.Gradient
import AutoSamplingTheory.TechnicalLemmas.Analysis.GibbsGradientMoment
import AutoSamplingTheory.TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare
import AutoSamplingTheory.TechnicalLemmas.Probability.KernelFibreSubsequence

/-!
# PBPS Lemma C.6, (C.15)–(C.17): the conditional affine approximation

Source: Chen–Chewi–Lu–Zhang, arXiv:2609.06905v1, Appendix C.3, Lemma C.6, first part.

Let `w` be in the domain of the closed gradient on `L²(π_η^Y)`. Conditionally on `Y₊ = y`, the
reflected value `w(Y₋)` minus its conditional mean is written as the linear function of `Y₋`
whose coefficient is the conditional mean `a_y` of `∇w(Y₋)`, plus an error. The error has
conditional mean zero, and its second moment is at most `4η` times
`𝓡 = ‖∇w‖² - ∫ ‖a_y‖² dπ_η^Y = E ‖∇w(Y₋) - a_{Y₊}‖²`.

The paper writes the decomposition in the rescaled coordinate `W = (Y₋ - Y₊) / (2√η)`. Here it
is written in the coordinate `Y₋` itself, under the joint law of `(Y₊, Y₋)`. For (C.15) the
block `U_⊥P = P^⊥ U P` is written with the reflection `U`, the conditional expectation `P` onto
functions of `Y₊` and the embedding of `L²(π_η^Y)`, each fixed by its almost-everywhere formula.
The energy estimate (C.18) is not part of this file.
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineApproximation
open MeasureTheory ProbabilityTheory InnerProductSpace Filter
open TechnicalLemmas.Probability.KernelFibreSubsequence
open scoped RealInnerProductSpace ContDiff NNReal ENNReal Topology
noncomputable section

section Convergence

variable {X : Type*} [MeasurableSpace X] {m : Measure X}
  {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]

/-- On a probability space, convergence in `L²` gives convergence of the Bochner integrals. -/
private theorem tendsto_integral_of_l2 [IsProbabilityMeasure m]
    (f : X → F) (fs : ℕ → X → F) (hf : MemLp f 2 m) (hfs : ∀ k, MemLp (fs k) 2 m)
    (h : Tendsto (fun k => eLpNorm (fun x => fs k x - f x) 2 m) atTop (𝓝 0)) :
    Tendsto (fun k => ∫ x, fs k x ∂m) atTop (𝓝 (∫ x, f x ∂m)) := by
  refine tendsto_integral_of_L1 _ hf.1
    (Eventually.of_forall fun k => (hfs k).integrable (by norm_num)) ?_
  refine tendsto_of_tendsto_of_tendsto_of_le_of_le tendsto_const_nhds h (fun _ => zero_le)
    fun k => ?_
  rw [← eLpNorm_one_eq_lintegral_enorm]
  exact eLpNorm_le_eLpNorm_of_exponent_le (by norm_num) ((hfs k).1.sub hf.1)

/-- The second moment of a square-integrable function is the squared norm of its class. -/
private theorem integral_sq_norm_eq (g : X → F) (hg : MemLp g 2 m) :
    ∫ x, ‖g x‖ ^ 2 ∂m = ‖hg.toLp g‖ ^ 2 := by
  rw [← real_inner_self_eq_norm_sq, L2.inner_def]
  refine integral_congr_ae ?_
  filter_upwards [hg.coeFn_toLp] with x hx
  rw [hx, real_inner_self_eq_norm_sq]

/-- Convergence in `L²` gives convergence of the second moments. -/
private theorem tendsto_integral_sq_norm_of_l2
    (f : X → F) (fs : ℕ → X → F) (hf : MemLp f 2 m) (hfs : ∀ k, MemLp (fs k) 2 m)
    (h : Tendsto (fun k => eLpNorm (fun x => fs k x - f x) 2 m) atTop (𝓝 0)) :
    Tendsto (fun k => ∫ x, ‖fs k x‖ ^ 2 ∂m) atTop (𝓝 (∫ x, ‖f x‖ ^ 2 ∂m)) := by
  have t : Tendsto (fun k => (hfs k).toLp (fs k)) atTop (𝓝 (hf.toLp f)) := by
    refine (Lp.tendsto_Lp_iff_tendsto_eLpNorm' _ _).mpr (h.congr fun k => eLpNorm_congr_ae ?_)
    filter_upwards [(hfs k).coeFn_toLp, hf.coeFn_toLp] with x h1 h2
    simp [h1, h2]
  simp_rw [integral_sq_norm_eq _ hf, fun k => integral_sq_norm_eq _ (hfs k)]
  exact t.norm.pow 2

/-- A variance bound by a second moment passes to limits in `L²`. -/
private theorem variance_le_of_l2_limit [IsProbabilityMeasure m] (C : ℝ)
    (h : X → ℝ) (hs : ℕ → X → ℝ) (G : X → F) (Gs : ℕ → X → F)
    (mh : MemLp h 2 m) (mhs : ∀ k, MemLp (hs k) 2 m)
    (mG : MemLp G 2 m) (mGs : ∀ k, MemLp (Gs k) 2 m)
    (th : Tendsto (fun k => eLpNorm (fun x => hs k x - h x) 2 m) atTop (𝓝 0))
    (tG : Tendsto (fun k => eLpNorm (fun x => Gs k x - G x) 2 m) atTop (𝓝 0))
    (ineq : ∀ k, ∫ x, (hs k x - ∫ t, hs k t ∂m) ^ 2 ∂m ≤ C * ∫ x, ‖Gs k x‖ ^ 2 ∂m) :
    ∫ x, (h x - ∫ t, h t ∂m) ^ 2 ∂m ≤ C * ∫ x, ‖G x‖ ^ 2 ∂m := by
  have var (g : X → ℝ) (hg : MemLp g 2 m) :
      ∫ x, (g x - ∫ t, g t ∂m) ^ 2 ∂m = (∫ x, ‖g x‖ ^ 2 ∂m) - (∫ x, g x ∂m) ^ 2 := by
    rw [← variance_eq_integral hg.aemeasurable, variance_eq_sub hg]
    simp [Real.norm_eq_abs, sq_abs]
  have t1 := tendsto_integral_sq_norm_of_l2 h hs mh mhs th
  have t2 := tendsto_integral_of_l2 h hs mh mhs th
  have t3 := tendsto_integral_sq_norm_of_l2 G Gs mG mGs tG
  have L : Tendsto (fun k => ∫ x, (hs k x - ∫ t, hs k t ∂m) ^ 2 ∂m) atTop
      (𝓝 (∫ x, (h x - ∫ t, h t ∂m) ^ 2 ∂m)) := by
    simp_rw [var _ mh, fun k => var _ (mhs k)]
    exact t1.sub (t2.pow 2)
  exact le_of_tendsto_of_tendsto' L (t3.const_mul C) ineq

end Convergence

section Fibre

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]

/-- The conditional law of `Y₋` given `Y₊ = y` is a probability measure with finite second
moment, and it satisfies the Poincaré inequality with constant `4η` on `C¹` functions. -/
private theorem conditional_poincare {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) (y : E) :
    let S := (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    IsProbabilityMeasure S ∧ MemLp (id : E → E) 2 S ∧
      ∀ f : E → ℝ, ContDiff ℝ 1 f → MemLp f 2 S → MemLp (gradient f) 2 S →
        ∫ x, (f x - ∫ t, f t ∂S) ^ 2 ∂S ≤ 4 * η * ∫ x, ‖gradient f x‖ ^ 2 ∂S := by
  intro S
  let W := fun x : E => V ((1 / 2 : ℝ) • (y + x)) + ‖y - x‖ ^ 2 / (8 * η)
  have hWC : ContDiff ℝ 2 W :=
    (hV.comp (by fun_prop)).add (((contDiff_const.sub contDiff_id).norm_sq (𝕜 := ℝ)).div_const _)
  obtain ⟨R, S', -, -, -, -, hfib⟩ :=
    ConditionalScoreDomain.conditional_curvature_and_score_domain
      hα hαβ hV hH hη hβη
  obtain ⟨-, -, -, hess, hlow, -, -⟩ := hfib y
  have eW : (fun u : E => V ((1 / 2 : ℝ) • (y + u)) + ‖u - y‖ ^ 2 / (8 * η)) = W := by
    funext u
    simp only [W, norm_sub_rev]
  have hess' (u v : E) : fderiv ℝ (fderiv ℝ W) u v v =
      (1 / 4 : ℝ) * fderiv ℝ (fderiv ℝ V) ((1 / 2 : ℝ) • (y + u)) v v +
        (1 / (4 * η)) * inner ℝ v v := by
    rw [← eW]
    exact (hess u v v).1
  have hlow' (u v : E) : (((α : ℝ) + 1 / η) / 4) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ W) u v v := by
    rw [← eW]
    exact hlow u v
  let a' : ℝ≥0 := ⟨((α : ℝ) + 1 / η) / 4, by positivity⟩
  let b' : ℝ≥0 := ⟨((β : ℝ) + 1 / η) / 4, by positivity⟩
  have ha' : 0 < a' := by
    change (0 : ℝ) < ((α : ℝ) + 1 / η) / 4
    positivity
  have hab : a' ≤ b' := by
    change ((α : ℝ) + 1 / η) / 4 ≤ ((β : ℝ) + 1 / η) / 4
    have : (α : ℝ) ≤ β := hαβ
    linarith
  have hH' (x v : E) : (a' : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ W) x v v ∧
      fderiv ℝ (fderiv ℝ W) x v v ≤ (b' : ℝ) * ‖v‖ ^ 2 := by
    refine ⟨hlow' x v, ?_⟩
    rw [hess' x v, real_inner_self_eq_norm_sq]
    have := (hH ((1 / 2 : ℝ) • (y + x)) v).2
    have e1 : (((β : ℝ) + 1 / η) / 4) * ‖v‖ ^ 2 =
        (1 / 4 : ℝ) * ((β : ℝ) * ‖v‖ ^ 2) + 1 / (4 * η) * ‖v‖ ^ 2 := by
      field_simp
    change _ ≤ (((β : ℝ) + 1 / η) / 4) * ‖v‖ ^ 2
    rw [e1]
    linarith
  have eS : S = (volume : Measure E).tilted (fun x => -W x) := by
    dsimp only [S, W]
    congr 1
    funext x
    ring
  obtain ⟨hprob, hid, -⟩ :=
    TechnicalLemmas.Analysis.GibbsGradientMoment.gibbs_covariance_lower
      ha' hab hWC hH'
  rw [← eS] at hprob hid
  have hI : Integrable (fun x => Real.exp (-W x)) (volume : Measure E) := by
    by_contra hn
    have h0 : S = 0 := by
      rw [eS]
      exact tilted_of_not_integrable hn
    exact (IsProbabilityMeasure.ne_zero S) h0
  have pi := TechnicalLemmas.FunctionalInequalities.GibbsC1Poincare.gibbs_c1_variance_poincare
    W hWC hI (integral_exp_pos hI) (a' : ℝ) (b' : ℝ) ha' hab
    (fun x v => (hH' x v).1) (fun x v => (hH' x v).2)
  rw [← eS] at pi
  refine ⟨hprob, hid, fun f hf m1 m2 => ?_⟩
  obtain ⟨-, hp⟩ := pi f hf m1 m2
  change ((α : ℝ) + 1 / η) / 4 * (∫ x, (f x - ∫ t, f t ∂S) ^ 2 ∂S) ≤
    ∫ x, ‖gradient f x‖ ^ 2 ∂S at hp
  have v0 : 0 ≤ ∫ x, (f x - ∫ t, f t ∂S) ^ 2 ∂S := integral_nonneg fun x => sq_nonneg _
  have c1 : 1 / (4 * η) ≤ ((α : ℝ) + 1 / η) / 4 := by
    have : (0 : ℝ) ≤ α := α.2
    have e : 1 / (4 * η) = (1 / η) / 4 := by field_simp
    rw [e]
    linarith
  have h1 : 1 / (4 * η) * (∫ x, (f x - ∫ t, f t ∂S) ^ 2 ∂S) ≤ ∫ x, ‖gradient f x‖ ^ 2 ∂S :=
    (mul_le_mul_of_nonneg_right c1 v0).trans hp
  have h2 := mul_le_mul_of_nonneg_left h1 (by positivity : (0 : ℝ) ≤ 4 * η)
  have e : 4 * η * (1 / (4 * η) * ∫ x, (f x - ∫ t, f t ∂S) ^ 2 ∂S) =
      ∫ x, (f x - ∫ t, f t ∂S) ^ 2 ∂S := by
    field_simp
  rw [e] at h2
  exact h2

end Fibre

/-- **PBPS Lemma C.6, (C.15)–(C.17).** Let `G` be the gradient on smooth compactly supported
functions in `L²(π_η^Y)` and let `u` be in the domain of its closure, with gradient `v`. Write
`a y = E[v(Y₋) | Y₊ = y]`, `m y = E[Y₋ | Y₊ = y]`, `ℓ(y, x) = ⟪a y, x - m y⟫` and
`e(y, x) = u(x) - E[u(Y₋) | Y₊ = y] - ℓ(y, x)`, and let `Λ` be the joint law of `(Y₊, Y₋)`.
Then `a ∈ L²(π_η^Y)`, `ℓ` and `e` are in `L²(Λ)`, the block `P^⊥ U P` of the reflection
applied to `u` is represented by `ℓ(Y₊, Y₋) + e(Y₊, Y₋)`, `e(y, ·)` has conditional mean zero
for almost every `y`, `E ‖v(Y₋) - a(Y₊)‖² = ‖v‖² - ∫ ‖a‖² dπ_η^Y`, and
`E e(Y₊, Y₋)² ≤ 4η (‖v‖² - ∫ ‖a‖² dπ_η^Y)`. -/
theorem actual_conditional_affine_approximation
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E,
      (α : ℝ) * ‖v‖ ^ 2 ≤ (fderiv ℝ (fderiv ℝ V) x v) v ∧
      (fderiv ℝ (fderiv ℝ V) x v) v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let ν := J.snd
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E))
        2 J).subtypeL ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Λ := J.map (fun p : E × E => (p.2, (2 : ℝ) • p.1 - p.2))
    let S := fun y : E => (volume : Measure E).tilted
      (fun x => -V ((1 / 2 : ℝ) • (y + x)) - ‖y - x‖ ^ 2 / (8 * η))
    ∀ G : Lp ℝ 2 ν →ₗ.[ℝ] Lp E 2 ν,
      (∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.graph ↔
        ∃ φ : E → ℝ, ContDiff ℝ ∞ φ ∧ HasCompactSupport φ ∧
          u =ᵐ[ν] φ ∧ v =ᵐ[ν] gradient φ) →
      ∀ (u : Lp ℝ 2 ν) (v : Lp E 2 ν), (u, v) ∈ G.closure.graph →
        let a := fun y : E => ∫ x, v x ∂S y
        let m := fun y : E => ∫ x, x ∂S y
        let ℓ := fun p : E × E => inner ℝ (a p.1) (p.2 - m p.1)
        let e := fun p : E × E => u p.2 - (∫ x, u x ∂S p.1) - ℓ p
        MemLp a 2 ν ∧ MemLp ℓ 2 Λ ∧ MemLp e 2 Λ ∧
        (∀ U : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J,
          (∀ g : Lp ℝ 2 J, (U g : E × E → ℝ) =ᵐ[J] fun p => g (p.1, (2 : ℝ) • p.1 - p.2)) →
          ∀ M : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 J,
            (∀ f : Lp ℝ 2 ν, (M f : E × E → ℝ) =ᵐ[J] fun p => f p.2) →
            ((U (M u) - P (U (M u)) : Lp ℝ 2 J) : E × E → ℝ) =ᵐ[J]
              fun p => ℓ (p.2, (2 : ℝ) • p.1 - p.2) + e (p.2, (2 : ℝ) • p.1 - p.2)) ∧
        (∀ᵐ y ∂ν, Integrable (fun x => e (y, x)) (S y) ∧ ∫ x, e (y, x) ∂S y = 0) ∧
        MemLp (fun p : E × E => v p.2 - a p.1) 2 Λ ∧
        ∫ p, ‖v p.2 - a p.1‖ ^ 2 ∂Λ = ‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν ∧
        ∫ p, e p ^ 2 ∂Λ ≤ 4 * η * (‖v‖ ^ 2 - ∫ y, ‖a y‖ ^ 2 ∂ν) := by
  classical
  intro μ J ν P Λ S G hG u v huv a m ℓ e
  obtain ⟨hμ, hJ, hν, S₀, hS₀, hSd, hSc, hSf, hSs, U₀, hU₀, -, -, M₀, hM₀, T₀, -, hT₀, -⟩ :=
    CenteredDefectOperator.actual_centered_selfadjoint_defect
      hα hαβ hV hH hη hβη
  obtain ⟨-, G₀, -, hClosable, -, hG₀, -⟩ :=
    RoughMeanGradient.actual_rough_mean_gradient
      hα hαβ hV hH hη hβη
  let : IsProbabilityMeasure ν := hν
  let : IsMarkovKernel S₀ := hS₀
  let : Λ.IsCondKernel S₀ := hSc
  have eG₀ : G = G₀ := LinearPMap.eq_of_eq_graph (by
    ext ⟨a, b⟩
    rw [hG, hG₀])
  subst eG₀
  have hSy (y : E) : S y = S₀ y := (hSd y).symm
  have hcomp : ν ⊗ₘ S₀ = Λ := by
    calc
      ν ⊗ₘ S₀ = Λ.fst ⊗ₘ S₀ := by rw [hSf]
      _ = Λ := Measure.disintegrate Λ S₀
  -- the reflected conditional law leaves `ν` invariant
  have hinv : S₀.Invariant ν := by
    have h := Measure.snd_compProd ν S₀
    rw [hcomp, hSs] at h
    exact h.symm
  -- approximating smooth functions
  have hcl := huv
  rw [← hClosable.graph_closure_eq_closure_graph] at hcl
  obtain ⟨z, hz, hzlim⟩ := mem_closure_iff_seq_limit.mp
    (show (u, v) ∈ closure (G.graph : Set (Lp ℝ 2 ν × Lp E 2 ν)) from hcl)
  choose φ hφ hφc hφu hφv using fun n => (hG (z n).1 (z n).2).mp (hz n)
  have memφ (m : Measure E) [IsFiniteMeasure m] (n : ℕ) :
      MemLp (φ n) 2 m ∧ MemLp (gradient (φ n)) 2 m := by
    have hφ1 : ContDiff ℝ 1 (φ n) := (hφ n).of_le (by norm_num)
    have cg := TechnicalLemmas.Analysis.Calculus.Gradient.continuous_gradient_of_contDiff_one hφ1
    have hcg : HasCompactSupport (gradient (φ n)) :=
      ((hφc n).fderiv ℝ).comp_left (g := (toDual ℝ E).symm) (map_zero _)
    exact ⟨(hφ n).continuous.memLp_of_hasCompactSupport (hφc n),
      cg.memLp_of_hasCompactSupport hcg⟩
  have tz1 : Tendsto (fun n => (z n).1) atTop (𝓝 u) := (continuous_fst.tendsto _).comp hzlim
  have tz2 : Tendsto (fun n => (z n).2) atTop (𝓝 v) := (continuous_snd.tendsto _).comp hzlim
  have cA : Tendsto (fun n => eLpNorm (fun x => φ n x - u x) 2 ν) atTop (𝓝 0) := by
    refine ((Lp.tendsto_Lp_iff_tendsto_eLpNorm' _ _).mp tz1).congr fun n => eLpNorm_congr_ae ?_
    filter_upwards [hφu n] with x hx
    simp [hx]
  have cB : Tendsto (fun n => eLpNorm (fun x => gradient (φ n) x - v x) 2 ν) atTop (𝓝 0) := by
    refine ((Lp.tendsto_Lp_iff_tendsto_eLpNorm' _ _).mp tz2).congr fun n => eLpNorm_congr_ae ?_
    filter_upwards [hφv n] with x hx
    simp [hx]
  obtain ⟨n₁, hn₁, f₁⟩ := invariant_kernel_fibre_subsequence hinv (by norm_num) (by norm_num)
    φ (u : E → ℝ) (fun n => (memφ ν n).1) (Lp.memLp u) cA
  obtain ⟨n₂, hn₂, f₂⟩ := invariant_kernel_fibre_subsequence hinv (by norm_num) (by norm_num)
    (fun n => gradient (φ (n₁ n))) (v : E → E) (fun n => (memφ ν _).2) (Lp.memLp v)
    (cB.comp hn₁.tendsto_atTop)
  let ms : ℕ → ℕ := fun k => n₁ (n₂ k)
  -- the Poincaré inequality on almost every fibre, for the function minus any linear function
  have fibre : ∀ᵐ y ∂ν, IsProbabilityMeasure (S₀ y) ∧ MemLp (id : E → E) 2 (S₀ y) ∧
      MemLp (u : E → ℝ) 2 (S₀ y) ∧ MemLp (v : E → E) 2 (S₀ y) ∧
      ∀ b : E, ∫ x, ((u x - inner ℝ b x) - ∫ t, (u t - inner ℝ b t) ∂S₀ y) ^ 2 ∂S₀ y ≤
        4 * η * ∫ x, ‖v x - b‖ ^ 2 ∂S₀ y := by
    filter_upwards [f₁, f₂] with y h1 h2
    obtain ⟨-, mu', tA⟩ := h1
    obtain ⟨-, mv', tB⟩ := h2
    obtain ⟨hp, hid, poin⟩ := conditional_poincare hα hαβ hV hH hη hβη y
    rw [← hSd y] at hp hid poin
    let : IsProbabilityMeasure (S₀ y) := hp
    refine ⟨hp, hid, mu', mv', fun b => ?_⟩
    have lin : MemLp (fun x : E => inner ℝ b x) 2 (S₀ y) := hid.const_inner b
    refine variance_le_of_l2_limit (m := S₀ y) (4 * η)
      (fun x => u x - inner ℝ b x) (fun k x => φ (ms k) x - inner ℝ b x)
      (fun x => v x - b) (fun k x => gradient (φ (ms k)) x - b)
      (mu'.sub lin) (fun k => ((memφ (S₀ y) _).1).sub lin)
      (mv'.sub (memLp_const b)) (fun k => ((memφ (S₀ y) _).2).sub (memLp_const b))
      ?_ ?_ ?_
    · refine (tA.comp hn₂.tendsto_atTop).congr fun k =>
        eLpNorm_congr_ae (Eventually.of_forall fun x => ?_)
      simp [ms]
    · refine tB.congr fun k => eLpNorm_congr_ae (Eventually.of_forall fun x => ?_)
      simp [ms]
    · intro k
      have hφ1 : ContDiff ℝ 1 (φ (ms k)) := (hφ (ms k)).of_le (by norm_num)
      have hc : ContDiff ℝ 1 (fun x => φ (ms k) x - inner ℝ b x) :=
        hφ1.sub (contDiff_const.inner ℝ contDiff_id)
      have hg : gradient (fun x => φ (ms k) x - inner ℝ b x) =
          fun x => gradient (φ (ms k)) x - b := by
        funext x
        apply ext_inner_right ℝ
        intro c
        have hd : HasFDerivAt (fun x => φ (ms k) x - inner ℝ b x)
            (fderiv ℝ (φ (ms k)) x - innerSL ℝ b) x :=
          ((hφ1.differentiable (by norm_num)) x).hasFDerivAt.sub (innerSL ℝ b).hasFDerivAt
        rw [inner_gradient_left, hd.fderiv, inner_sub_left, inner_gradient_left]
        simp
      have h := poin _ hc (((memφ (S₀ y) _).1).sub lin)
        (by rw [hg]; exact ((memφ (S₀ y) _).2).sub (memLp_const b))
      rw [hg] at h
      exact h
  -- the conditional means, written with the kernel
  let a₀ : E → E := fun y => ∫ x, v x ∂S₀ y
  let m₀ : E → E := fun y => ∫ x, x ∂S₀ y
  let c₀ : E → ℝ := fun y => ∫ x, u x ∂S₀ y
  let ℓ₀ : E × E → ℝ := fun p => inner ℝ (a₀ p.1) (p.2 - m₀ p.1)
  let e₀ : E × E → ℝ := fun p => u p.2 - c₀ p.1 - ℓ₀ p
  have ea : a = a₀ := funext fun y => by
    change (∫ x, v x ∂S y) = ∫ x, v x ∂S₀ y
    rw [hSy y]
  have em : m = m₀ := funext fun y => by
    change (∫ x, x ∂S y) = ∫ x, x ∂S₀ y
    rw [hSy y]
  have eℓ : ℓ = ℓ₀ := by
    funext p
    change inner ℝ (a p.1) (p.2 - m p.1) = inner ℝ (a₀ p.1) (p.2 - m₀ p.1)
    rw [ea, em]
  have ee : e = e₀ := by
    funext p
    change u p.2 - (∫ x, u x ∂S p.1) - ℓ p = u p.2 - (∫ x, u x ∂S₀ p.1) - ℓ₀ p
    rw [hSy p.1, eℓ]
  -- measurability
  have su : StronglyMeasurable (u : E → ℝ) := Lp.stronglyMeasurable u
  have sv : StronglyMeasurable (v : E → E) := Lp.stronglyMeasurable v
  have sa : StronglyMeasurable a₀ :=
    (sv.comp_measurable measurable_snd).integral_kernel_prod_right' (κ := S₀)
  have sm : StronglyMeasurable m₀ :=
    (measurable_snd (α := E) (β := E)).stronglyMeasurable.integral_kernel_prod_right' (κ := S₀)
  have sc : StronglyMeasurable c₀ :=
    (su.comp_measurable measurable_snd).integral_kernel_prod_right' (κ := S₀)
  have sℓ : StronglyMeasurable ℓ₀ :=
    (sa.comp_measurable measurable_fst).inner
      (measurable_snd.stronglyMeasurable.sub (sm.comp_measurable measurable_fst))
  have se : StronglyMeasurable e₀ :=
    ((su.comp_measurable measurable_snd).sub (sc.comp_measurable measurable_fst)).sub sℓ
  -- the estimates on almost every fibre
  have fib2 : ∀ᵐ y ∂ν,
      (∫ x, ‖v x - a₀ y‖ ^ 2 ∂S₀ y) = (∫ x, ‖v x‖ ^ 2 ∂S₀ y) - ‖a₀ y‖ ^ 2 ∧
      Integrable (fun x => ℓ₀ (y, x) ^ 2) (S₀ y) ∧
      (∫ x, ℓ₀ (y, x) ^ 2 ∂S₀ y) ≤ 4 * η * ‖a₀ y‖ ^ 2 ∧
      Integrable (fun x => e₀ (y, x)) (S₀ y) ∧ (∫ x, e₀ (y, x) ∂S₀ y) = 0 ∧
      Integrable (fun x => e₀ (y, x) ^ 2) (S₀ y) ∧
      (∫ x, e₀ (y, x) ^ 2 ∂S₀ y) ≤ 4 * η * ∫ x, ‖v x - a₀ y‖ ^ 2 ∂S₀ y := by
    filter_upwards [fibre] with y ⟨hp, hid, mu', mv', hb⟩
    let : IsProbabilityMeasure (S₀ y) := hp
    obtain ⟨-, -, poin⟩ := conditional_poincare hα hαβ hV hH hη hβη y
    rw [← hSd y] at poin
    have lin : MemLp (fun x : E => inner ℝ (a₀ y) x) 2 (S₀ y) := hid.const_inner (a₀ y)
    have iid : Integrable (fun x : E => x) (S₀ y) := hid.integrable (by norm_num)
    have iv : Integrable (v : E → E) (S₀ y) := mv'.integrable (by norm_num)
    have iu : Integrable (u : E → ℝ) (S₀ y) := mu'.integrable (by norm_num)
    have mean_lin : ∫ x, inner ℝ (a₀ y) x ∂S₀ y = inner ℝ (a₀ y) (m₀ y) :=
      integral_inner iid (a₀ y)
    have i2 : Integrable (fun x => ‖v x‖ ^ 2) (S₀ y) :=
      (memLp_two_iff_integrable_sq_norm mv'.1).mp mv'
    -- the conditional variance of the gradient
    have e1 : (∫ x, ‖v x - a₀ y‖ ^ 2 ∂S₀ y) = (∫ x, ‖v x‖ ^ 2 ∂S₀ y) - ‖a₀ y‖ ^ 2 := by
      have hpt (x : E) : ‖v x - a₀ y‖ ^ 2 =
          ‖v x‖ ^ 2 - 2 * inner ℝ (a₀ y) (v x) + ‖a₀ y‖ ^ 2 := by
        rw [norm_sub_sq_real, real_inner_comm]
      have h3 : ∫ x, inner ℝ (a₀ y) (v x) ∂S₀ y = ‖a₀ y‖ ^ 2 := by
        rw [integral_inner iv (a₀ y)]
        exact real_inner_self_eq_norm_sq (a₀ y)
      have ic : Integrable (fun x => 2 * inner ℝ (a₀ y) (v x)) (S₀ y) :=
        (iv.const_inner (a₀ y)).const_mul 2
      have i3 : Integrable (fun x => ‖v x‖ ^ 2 - 2 * inner ℝ (a₀ y) (v x)) (S₀ y) := i2.sub ic
      calc (∫ x, ‖v x - a₀ y‖ ^ 2 ∂S₀ y)
          = ∫ x, (‖v x‖ ^ 2 - 2 * inner ℝ (a₀ y) (v x) + ‖a₀ y‖ ^ 2) ∂S₀ y :=
            integral_congr_ae (Eventually.of_forall hpt)
        _ = (∫ x, ‖v x‖ ^ 2 ∂S₀ y) - 2 * (∫ x, inner ℝ (a₀ y) (v x) ∂S₀ y) + ‖a₀ y‖ ^ 2 := by
            rw [integral_add i3 (integrable_const _), integral_sub i2 ic,
              integral_const_mul, integral_const]
            simp
        _ = _ := by rw [h3]; ring
    -- the linear part
    have gl : gradient (fun x : E => inner ℝ (a₀ y) x) = fun _ => a₀ y := by
      funext x
      apply ext_inner_right ℝ
      intro c
      have hd : HasFDerivAt (fun x : E => inner ℝ (a₀ y) x) (innerSL ℝ (a₀ y)) x :=
        (innerSL ℝ (a₀ y)).hasFDerivAt
      rw [inner_gradient_left, hd.fderiv]
      simp
    have pl := poin (fun x : E => inner ℝ (a₀ y) x) (contDiff_const.inner ℝ contDiff_id) lin
      (by rw [gl]; exact memLp_const _)
    rw [gl, mean_lin] at pl
    have el (x : E) : ℓ₀ (y, x) = inner ℝ (a₀ y) x - inner ℝ (a₀ y) (m₀ y) :=
      inner_sub_right _ _ _
    have mℓy : MemLp (fun x => ℓ₀ (y, x)) 2 (S₀ y) := by
      simp_rw [el]
      exact lin.sub (memLp_const _)
    have bℓ : (∫ x, ℓ₀ (y, x) ^ 2 ∂S₀ y) ≤ 4 * η * ‖a₀ y‖ ^ 2 := by
      simp_rw [el]
      simpa using pl
    -- the error term
    have mean_h : ∫ t, (u t - inner ℝ (a₀ y) t) ∂S₀ y = c₀ y - inner ℝ (a₀ y) (m₀ y) := by
      rw [integral_sub iu (lin.integrable (by norm_num)), mean_lin]
    have ee' (x : E) : e₀ (y, x) =
        (u x - inner ℝ (a₀ y) x) - ∫ t, (u t - inner ℝ (a₀ y) t) ∂S₀ y := by
      rw [mean_h]
      change u x - c₀ y - ℓ₀ (y, x) = _
      rw [el x]
      ring
    have mey : MemLp (fun x => e₀ (y, x)) 2 (S₀ y) := by
      simp_rw [ee']
      exact (mu'.sub lin).sub (memLp_const _)
    have be := hb (a₀ y)
    simp_rw [← ee'] at be
    have i0 : (∫ x, e₀ (y, x) ∂S₀ y) = 0 := by
      have ih : Integrable (fun x => u x - inner ℝ (a₀ y) x) (S₀ y) :=
        iu.sub (lin.integrable (by norm_num))
      simp_rw [ee']
      rw [integral_sub ih (integrable_const _), integral_const]
      simp
    exact ⟨e1, mℓy.integrable_sq, bℓ, mey.integrable (by norm_num), i0, mey.integrable_sq, be⟩
  -- integrals over the joint law of `(Y₊, Y₋)`
  have fibint {f : E × E → ℝ} (hf : Integrable f (ν ⊗ₘ S₀)) (h0 : ∀ p, 0 ≤ f p) :
      Integrable (fun y => ∫ x, f (y, x) ∂S₀ y) ν := by
    refine ((Measure.integrable_compProd_iff hf.aestronglyMeasurable).mp hf).2.congr
      (Eventually.of_forall fun y => integral_congr_ae (Eventually.of_forall fun x => ?_))
    exact Real.norm_of_nonneg (h0 _)
  have mv2 : MemLp (fun p : E × E => v p.2) 2 Λ := by
    have h : MemLp (v : E → E) 2 Λ.snd := by
      rw [hSs]
      exact Lp.memLp v
    exact h.comp_of_map measurable_snd.aemeasurable
  have iv2 : Integrable (fun p : E × E => ‖v p.2‖ ^ 2) (ν ⊗ₘ S₀) := by
    rw [hcomp]
    exact (memLp_two_iff_integrable_sq_norm mv2.1).mp mv2
  have iv2' : Integrable (fun y => ∫ x, ‖v x‖ ^ 2 ∂S₀ y) ν :=
    fibint iv2 fun p => sq_nonneg _
  have ia2 : Integrable (fun y => ‖a₀ y‖ ^ 2) ν := by
    refine Integrable.mono' iv2' (sa.norm.pow 2).aestronglyMeasurable (fib2.mono fun y h => ?_)
    have h0 : 0 ≤ ∫ x, ‖v x - a₀ y‖ ^ 2 ∂S₀ y := integral_nonneg fun x => sq_nonneg _
    rw [h.1] at h0
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    linarith
  have ma : MemLp a₀ 2 ν := (memLp_two_iff_integrable_sq_norm sa.aestronglyMeasurable).mpr ia2
  have ma1 : MemLp (fun p : E × E => a₀ p.1) 2 Λ := by
    have h : MemLp a₀ 2 Λ.fst := by
      rw [hSf]
      exact ma
    exact h.comp_of_map measurable_fst.aemeasurable
  have mdiff : MemLp (fun p : E × E => v p.2 - a₀ p.1) 2 Λ := mv2.sub ma1
  have idiff : Integrable (fun p : E × E => ‖v p.2 - a₀ p.1‖ ^ 2) (ν ⊗ₘ S₀) := by
    rw [hcomp]
    exact (memLp_two_iff_integrable_sq_norm mdiff.1).mp mdiff
  have nv : ∫ p, ‖v p.2‖ ^ 2 ∂(ν ⊗ₘ S₀) = ‖v‖ ^ 2 := by
    rw [hcomp]
    have h1 : ∫ p, ‖v p.2‖ ^ 2 ∂Λ = ∫ x, ‖v x‖ ^ 2 ∂Λ.snd :=
      (integral_map measurable_snd.aemeasurable (sv.norm.pow 2).aestronglyMeasurable).symm
    rw [h1, hSs, integral_sq_norm_eq (v : E → E) (Lp.memLp v), Lp.toLp_coeFn]
  -- (C.16)
  have C16 : ∫ p, ‖v p.2 - a₀ p.1‖ ^ 2 ∂Λ = ‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν := by
    rw [← hcomp, Measure.integral_compProd idiff, integral_congr_ae (fib2.mono fun y h => h.1),
      integral_sub iv2' ia2, ← Measure.integral_compProd iv2, nv]
  -- the linear part and the error are square integrable
  have iℓ : Integrable (fun p => ℓ₀ p ^ 2) (ν ⊗ₘ S₀) := by
    have s2 : StronglyMeasurable (fun p => ℓ₀ p ^ 2) := sℓ.pow 2
    rw [Measure.integrable_compProd_iff s2.aestronglyMeasurable]
    refine ⟨fib2.mono fun y h => h.2.1, ?_⟩
    refine Integrable.mono' (ia2.const_mul (4 * η))
      (s2.norm.integral_kernel_prod_right' (κ := S₀)).aestronglyMeasurable
      (fib2.mono fun y h => ?_)
    rw [Real.norm_of_nonneg (integral_nonneg fun x => norm_nonneg _)]
    have : (∫ x, ‖ℓ₀ (y, x) ^ 2‖ ∂S₀ y) = ∫ x, ℓ₀ (y, x) ^ 2 ∂S₀ y :=
      integral_congr_ae (Eventually.of_forall fun x => Real.norm_of_nonneg (sq_nonneg _))
    rw [this]
    exact h.2.2.1
  have ie : Integrable (fun p => e₀ p ^ 2) (ν ⊗ₘ S₀) := by
    have s2 : StronglyMeasurable (fun p => e₀ p ^ 2) := se.pow 2
    rw [Measure.integrable_compProd_iff s2.aestronglyMeasurable]
    refine ⟨fib2.mono fun y h => h.2.2.2.2.2.1, ?_⟩
    refine Integrable.mono' ((fibint idiff fun p => sq_nonneg _).const_mul (4 * η))
      (s2.norm.integral_kernel_prod_right' (κ := S₀)).aestronglyMeasurable
      (fib2.mono fun y h => ?_)
    rw [Real.norm_of_nonneg (integral_nonneg fun x => norm_nonneg _)]
    have : (∫ x, ‖e₀ (y, x) ^ 2‖ ∂S₀ y) = ∫ x, e₀ (y, x) ^ 2 ∂S₀ y :=
      integral_congr_ae (Eventually.of_forall fun x => Real.norm_of_nonneg (sq_nonneg _))
    rw [this]
    exact h.2.2.2.2.2.2
  have mℓ : MemLp ℓ₀ 2 Λ := by
    rw [← hcomp]
    exact (memLp_two_iff_integrable_sq sℓ.aestronglyMeasurable).mpr iℓ
  have me : MemLp e₀ 2 Λ := by
    rw [← hcomp]
    exact (memLp_two_iff_integrable_sq se.aestronglyMeasurable).mpr ie
  -- (C.17)
  have C17 : ∫ p, e₀ p ^ 2 ∂Λ ≤ 4 * η * (‖v‖ ^ 2 - ∫ y, ‖a₀ y‖ ^ 2 ∂ν) := by
    rw [← C16, ← hcomp, Measure.integral_compProd ie, Measure.integral_compProd idiff,
      ← integral_const_mul]
    exact integral_mono_ae (fibint ie fun p => sq_nonneg _)
      ((fibint idiff fun p => sq_nonneg _).const_mul (4 * η))
      (fib2.mono fun y h => h.2.2.2.2.2.2)
  -- (C.15): the block `P^⊥ U P` applied to `u` is `u(Y₋) - (U_PP u)(Y₊)`
  have C15 : ∀ U : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J,
      (∀ g : Lp ℝ 2 J, (U g : E × E → ℝ) =ᵐ[J] fun p => g (p.1, (2 : ℝ) • p.1 - p.2)) →
      ∀ M : Lp ℝ 2 ν →L[ℝ] Lp ℝ 2 J,
        (∀ f : Lp ℝ 2 ν, (M f : E × E → ℝ) =ᵐ[J] fun p => f p.2) →
        ((U (M u) - P (U (M u)) : Lp ℝ 2 J) : E × E → ℝ) =ᵐ[J]
          fun p => ℓ₀ (p.2, (2 : ℝ) • p.1 - p.2) + e₀ (p.2, (2 : ℝ) • p.1 - p.2) := by
    intro U hU M hM
    let : IsProbabilityMeasure μ := hμ
    obtain ⟨-, hFJ⟩ := GaussianReflection.reflection_preserves_augmentation μ η hη
    let F : E × E → E × E := fun p => (p.1, (2 : ℝ) • p.1 - p.2)
    have hF : Measurable F := by fun_prop
    have qF : Measure.QuasiMeasurePreserving F J J := ⟨hF, by rw [show J.map F = J from hFJ]⟩
    have qs : Measure.QuasiMeasurePreserving (Prod.snd : E × E → E) J ν :=
      ⟨measurable_snd, Measure.AbsolutelyContinuous.rfl⟩
    have eU : U = U₀.toContinuousLinearMap :=
      ContinuousLinearMap.ext fun g => Lp.ext ((hU g).trans (hU₀ g).symm)
    have eM : M = M₀.toContinuousLinearMap :=
      ContinuousLinearMap.ext fun f => Lp.ext ((hM f).trans (hM₀ f).symm)
    have h1 : P (U (M u)) = M (T₀ u) := by
      rw [eU, eM]
      have h := (hT₀ u).2.1
      have hP := (hT₀ u).1
      change P (U₀ (M₀ u)) = M₀ (T₀ u)
      rw [h]
      change P (U₀ (M₀ u)) = P (U₀ (P (M₀ u)))
      rw [hP]
    have hMT : (P (U (M u)) : E × E → ℝ) =ᵐ[J] fun p => (T₀ u) p.2 := by
      rw [h1]
      exact hM (T₀ u)
    filter_upwards [Lp.coeFn_sub (U (M u)) (P (U (M u))), hU (M u), qF.ae_eq_comp (hM u), hMT,
      qs.ae_eq_comp (hT₀ u).2.2.2.1] with p h_sub h_U h_MF h_MT h_T
    have h2 : (M u) (p.1, (2 : ℝ) • p.1 - p.2) = u ((2 : ℝ) • p.1 - p.2) := h_MF
    have h3 : (T₀ u) p.2 = ∫ x, u x ∂S₀ p.2 := h_T
    rw [h_sub, Pi.sub_apply, h_U, h_MT, h2, h3]
    simp only [e₀, ℓ₀, c₀]
    ring
  rw [ea, eℓ, ee]
  refine ⟨ma, mℓ, me, C15, ?_, mdiff, C16, C17⟩
  filter_upwards [fib2] with y h
  rw [hSy y]
  exact ⟨h.2.2.2.1, h.2.2.2.2.1⟩

end

end AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineApproximation
