import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepCorrector
import AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepEnergy
import AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalHalfTurnBound
import AutoSamplingTheory.ExampleCases.ProximalBPS.SharpCorrectorEnergy

/-!
# PBPS Lemma B.4: one-step decay of the Lyapunov function

Chen, Chewi, Lu and Zhang, arXiv:2609.06905v1, Appendix B.3, (B.25)–(B.31).

The proof combines four earlier results for the same operators: the energy loss (B.18), the exact
change (B.28) of the corrector, the half-turn bound (B.17) of Proposition B.2 and the size (B.23) of
the corrector. Andi Han formalized (B.28), building on work of Ji Cheng, who also formalized (B.23).
-/

namespace AutoSamplingTheory.ExampleCases.ProximalBPS.LyapunovDecay
open MeasureTheory ProbabilityTheory InnerProductSpace ContinuousLinearMap
open scoped NNReal RealInnerProductSpace
open private halfTurnAndReflection from AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnGradientBound
open private centered_roots_eq from AutoSamplingTheory.ExampleCases.ProximalBPS.ActualOneStepCorrector
open private gap_le_quarter from AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalHalfTurnBound
noncomputable section

/-- The logarithm in (B.25) is at least one when the gap is at most one quarter. -/
private theorem one_le_log_inv {γ : ℝ} (hγ : 0 < γ) (hγ' : γ ≤ 1 / 4) : 1 ≤ Real.log (1 / γ) := by
  rw [Real.le_log_iff_exp_le (by positivity)]
  have h4 : (4 : ℝ) ≤ 1 / γ := by
    rw [le_div_iff₀ hγ]
    linarith
  linarith [Real.exp_one_lt_d9]

/-- A map paired with an isometry is a contraction. -/
private theorem norm_le_of_pairing {X F : Type*}
    [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (W : X →L[ℝ] F) (N : F →L[ℝ] X) (hN : ∀ p u, ⟪N p, u⟫ = ⟪p, W u⟫)
    (hW : ∀ u, ‖W u‖ = ‖u‖) (p : F) : ‖N p‖ ≤ ‖p‖ := by
  have h : ‖N p‖ * ‖N p‖ ≤ ‖p‖ * ‖N p‖ := by
    rw [← real_inner_self_eq_norm_mul_norm, hN, ← hW (N p)]
    exact real_inner_le_norm _ _
  rcases (norm_nonneg (N p)).eq_or_lt with h0 | h0
  · rw [← h0]
    exact norm_nonneg p
  · exact le_of_mul_le_mul_right h h0

/-- (B.29) by duality: a bound for `(1 + D) W` against `Γ` is a bound for `Γ⁻¹ W* (1 + D)`. -/
private theorem inverse_residual_bound {X F : Type*}
    [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (Γ Inv : X →L[ℝ] X) (W : X →L[ℝ] F) (N : F →L[ℝ] X) (D : F →L[ℝ] F) {M : ℝ} (hM : 0 ≤ M)
    (hN : ∀ p u, ⟪N p, u⟫ = ⟪p, W u⟫)
    (hΓ : ∀ x y, ⟪Γ x, y⟫ = ⟪x, Γ y⟫) (right : ∀ x, Γ (Inv x) = x)
    (hD : ∀ x y, ⟪D x, y⟫ = ⟪x, D y⟫)
    (bound : ∀ v, ‖W v + D (W v)‖ ^ 2 ≤ M * ‖Γ v‖ ^ 2) (p : F) :
    ‖Inv (N (p + D p))‖ ^ 2 ≤ M * ‖p‖ ^ 2 := by
  let w := Inv (N (p + D p))
  change ‖w‖ ^ 2 ≤ _
  have pairing : ‖w‖ ^ 2 = ⟪p, W (Inv w) + D (W (Inv w))⟫ := by
    calc
      ‖w‖ ^ 2 = ⟪w, Γ (Inv w)⟫ := by rw [right, real_inner_self_eq_norm_sq]
      _ = ⟪N (p + D p), Inv w⟫ := by rw [← hΓ, right]
      _ = _ := by rw [hN, inner_add_left, hD, ← inner_add_right]
  have key := bound (Inv w)
  rw [right] at key
  have sq : (‖w‖ ^ 2) ^ 2 ≤ (M * ‖p‖ ^ 2) * ‖w‖ ^ 2 := by
    calc
      (‖w‖ ^ 2) ^ 2 ≤ (‖p‖ * ‖W (Inv w) + D (W (Inv w))‖) ^ 2 :=
        pow_le_pow_left₀ (sq_nonneg _) (pairing ▸ real_inner_le_norm _ _) 2
      _ = ‖p‖ ^ 2 * ‖W (Inv w) + D (W (Inv w))‖ ^ 2 := mul_pow _ _ _
      _ ≤ ‖p‖ ^ 2 * (M * ‖w‖ ^ 2) := mul_le_mul_of_nonneg_left key (sq_nonneg _)
      _ = _ := by ring
  rcases (sq_nonneg ‖w‖).eq_or_lt with h | h
  · rw [← h]
    exact mul_nonneg hM (sq_nonneg _)
  · rw [pow_two (‖w‖ ^ 2)] at sq
    exact le_of_mul_le_mul_right sq h

/-- (B.30) and (B.31): the change of the corrector after inserting the half-turn bound. -/
private theorem corrector_change_bound {X F : Type*}
    [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (Γ Inv : X →L[ℝ] X) (W : X →L[ℝ] F) (N : F →L[ℝ] X) (D : F →L[ℝ] F) {γ ρ : ℝ}
    (hγ : 0 < γ) (hγ' : γ ≤ 1 / 4) (hρ : 0 < ρ) (hρ' : ρ < 1)
    (hΓ : ∀ x y, ⟪Γ x, y⟫ = ⟪x, Γ y⟫) (right : ∀ x, Γ (Inv x) = x)
    (hInv : ∀ x, ‖Inv x‖ ≤ 1 / γ * ‖x‖) (hN : ∀ p u, ⟪N p, u⟫ = ⟪p, W u⟫)
    (hW : ∀ u, ‖W u‖ = ‖u‖)
    (hD : ∀ x y, ⟪D x, y⟫ = ⟪x, D y⟫) (hD' : ∀ p, ‖D p‖ ≤ ‖p‖)
    (bound : ∀ v, ‖W v + D (W v)‖ ^ 2 ≤ 192 * Real.log (1 / γ) * ‖Γ v‖ ^ 2)
    (fP gP : X) (p : F) (hg : ‖gP‖ ^ 2 ≤ ‖fP‖ ^ 2 + ‖p‖ ^ 2)
    (r : X) (hr : r = N (ρ • p + (1 - ρ) • (p + D p))) :
    -‖fP‖ ^ 2 + ‖N p‖ ^ 2 + ⟪gP, Inv r⟫ + ‖r‖ ^ 2 / 2 ≤
      -(3 / 4) * ‖fP‖ ^ 2 + 388 * (Real.log (1 / γ) + (ρ / γ) ^ 2) * ‖p‖ ^ 2 := by
  have hl := one_le_log_inv hγ hγ'
  have hρ1 : 0 ≤ 1 - ρ := by linarith
  have hNp := fun p => norm_le_of_pairing W N hN hW p
  have hr : r = ρ • N p + (1 - ρ) • N (p + D p) := by
    simp only [hr, map_add, map_smul]
  have hVp := hNp p
  -- The weighted residual (B.30).
  have h29 := inverse_residual_bound Γ Inv W N D (by positivity) hN hΓ right hD bound p
  have hfirst : ‖Inv (N p)‖ ≤ 1 / γ * ‖p‖ :=
    (hInv _).trans (mul_le_mul_of_nonneg_left hVp (by positivity))
  have hInvr : ‖Inv r‖ ≤ ρ * (1 / γ * ‖p‖) + ‖Inv (N (p + D p))‖ := by
    rw [hr, map_add, map_smul, map_smul]
    refine (norm_add_le _ _).trans (add_le_add ?_ ?_)
    · rw [norm_smul, Real.norm_of_nonneg hρ.le]
      exact mul_le_mul_of_nonneg_left hfirst hρ.le
    · rw [norm_smul, Real.norm_of_nonneg hρ1]
      exact mul_le_of_le_one_left (norm_nonneg _) (by linarith)
  have h30 : ‖Inv r‖ ^ 2 ≤ 384 * (Real.log (1 / γ) + (ρ / γ) ^ 2) * ‖p‖ ^ 2 := by
    have h := pow_le_pow_left₀ (norm_nonneg _) hInvr 2
    have e : ρ * (1 / γ * ‖p‖) = ρ / γ * ‖p‖ := by ring
    rw [e] at h
    nlinarith [sq_nonneg (ρ / γ * ‖p‖ - ‖Inv (N (p + D p))‖), sq_nonneg (ρ / γ * ‖p‖)]
  -- The unweighted residual.
  have hrn : ‖r‖ ≤ 2 * ‖p‖ := by
    have h2 : ‖N (p + D p)‖ ≤ 2 * ‖p‖ :=
      (hNp _).trans ((norm_add_le _ _).trans (by linarith [hD' p]))
    rw [hr]
    refine (norm_add_le _ _).trans ?_
    rw [norm_smul, norm_smul, Real.norm_of_nonneg hρ.le, Real.norm_of_nonneg hρ1]
    nlinarith [norm_nonneg p]
  have hrn2 := pow_le_pow_left₀ (norm_nonneg _) hrn 2
  have hV2 := pow_le_pow_left₀ (norm_nonneg _) hVp 2
  have young : ⟪gP, Inv r⟫ ≤ ‖gP‖ ^ 2 / 4 + ‖Inv r‖ ^ 2 := by
    have h := real_inner_le_norm gP (Inv r)
    nlinarith [sq_nonneg (‖gP‖ / 2 - ‖Inv r‖)]
  nlinarith [sq_nonneg ‖p‖, mul_nonneg (sub_nonneg.mpr hl) (sq_nonneg ‖p‖),
    mul_nonneg (sq_nonneg (ρ / γ)) (sq_nonneg ‖p‖)]

/-- The scalar end of Lemma B.4: energy loss plus corrector change, at the weight (B.25). -/
private theorem weighted_decay {γ ρ : ℝ} (hγ : 0 < γ) (hγ' : γ ≤ 1 / 4) (hρ : 0 < ρ)
    {a b N N' c c' : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) (hN : N = a + b)
    (energy : N' - N ≤ -ρ * b) (size : |c| ≤ N / (2 * γ))
    (change : c' - c ≤ -(3 / 4) * a + 388 * (Real.log (1 / γ) + (ρ / γ) ^ 2) * b) :
    let Λ := Real.log (1 / γ) + (ρ / γ) ^ 2
    let ω := 1 / 800 * ρ / Λ
    1 / 2 * N ≤ N + ω * c ∧ N + ω * c ≤ 3 / 2 * N ∧
      N' + ω * c' ≤ (1 - 1 / 1600 * ρ / Λ) * (N + ω * c) := by
  intro Λ ω
  have hl := one_le_log_inv hγ hγ'
  have hΛ : 1 + (ρ / γ) ^ 2 ≤ Λ := by
    change _ ≤ Real.log (1 / γ) + (ρ / γ) ^ 2
    linarith
  have hΛ1 : 1 ≤ Λ := by nlinarith [sq_nonneg (ρ / γ)]
  have hΛ0 : 0 < Λ := by linarith
  -- The weight does not exceed the gap.
  have hωγ : ω ≤ γ := by
    have h1 : ρ ≤ γ * Λ := by
      have h2 : ρ = γ * (ρ / γ) := by field_simp
      have h3 : ρ / γ ≤ Λ := by nlinarith [sq_nonneg (ρ / γ - 1)]
      calc
        ρ = γ * (ρ / γ) := h2
        _ ≤ γ * Λ := mul_le_mul_of_nonneg_left h3 hγ.le
    change 1 / 800 * ρ / Λ ≤ γ
    rw [div_le_iff₀ hΛ0]
    linarith
  have hω0 : 0 ≤ ω := by positivity
  have hN0 : 0 ≤ N := by rw [hN]; positivity
  have hcorr : |ω * c| ≤ N / 2 := by
    rw [abs_mul, abs_of_nonneg hω0]
    calc
      ω * |c| ≤ γ * (N / (2 * γ)) := mul_le_mul hωγ size (abs_nonneg _) hγ.le
      _ = N / 2 := by field_simp
  obtain ⟨hlow, hupp⟩ := abs_le.mp hcorr
  refine ⟨by linarith, by linarith, ?_⟩
  have hωΛ : ω * Λ = ρ / 800 := by
    change 1 / 800 * ρ / Λ * Λ = _
    field_simp
  set t := ρ / Λ with ht
  have ht0 : 0 ≤ t := by positivity
  have htρ : t ≤ ρ := div_le_self hρ.le hΛ1
  have hωt : ω = t / 800 := by
    change 1 / 800 * ρ / Λ = ρ / Λ / 800
    ring
  have hrate : 1 / 1600 * ρ / Λ = t / 1600 := by rw [ht]; ring
  have hstep : ω * (c' - c) ≤ -(3 / 3200) * (t * a) + 388 / 800 * (ρ * b) := by
    calc
      ω * (c' - c) ≤ ω * (-(3 / 4) * a + 388 * Λ * b) := mul_le_mul_of_nonneg_left change hω0
      _ = -(3 / 4) * (ω * a) + 388 * (ω * Λ) * b := by ring
      _ = _ := by rw [hωΛ, hωt]; ring
  rw [hrate]
  nlinarith [mul_le_mul_of_nonneg_right htρ hb, mul_nonneg ht0 ha, mul_nonneg ht0 hb,
    mul_le_mul_of_nonneg_left hupp ht0]

/-- The decay estimate from its three ingredients, in an abstract Hilbert space. `P` is the
macroscopic projection, `A` the half-turn average and `U` the reflection. -/
private theorem decay_of_ingredients {X F : Type*}
    [NormedAddCommGroup X] [InnerProductSpace ℝ X]
    [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    (P Q A K : F →L[ℝ] F) (U : F →ₗᵢ[ℝ] F) (hQ : Q = 1 - P)
    (Psym : ∀ x y, ⟪P x, y⟫ = ⟪x, P y⟫) (PP : ∀ x, P (P x) = P x)
    (Asym : ∀ x y, ⟪A x, y⟫ = ⟪x, A y⟫) (Anorm : ∀ x, ‖A x‖ ≤ ‖x‖)
    (T Γ Inv : X →L[ℝ] X) (W : X →L[ℝ] F) (M N : F →L[ℝ] X) {γ ρ : ℝ}
    (hγ : 0 < γ) (hγ' : γ ≤ 1 / 4) (hρ : 0 < ρ) (hρ' : ρ < 1)
    (hΓ : ∀ u v, ⟪Γ u, v⟫ = ⟪u, Γ v⟫) (right : ∀ u, Γ (Inv u) = u)
    (hInv : ∀ u, ‖Inv u‖ ≤ 1 / γ * ‖u‖)
    (size : ∀ u v, |(‖u‖ ^ 2 - ‖v‖ ^ 2) / 2 - ⟪T (Inv u), v⟫| ≤ (‖u‖ ^ 2 + ‖v‖ ^ 2) / (2 * γ))
    (hN : ∀ p u, ⟪N p, u⟫ = ⟪p, W u⟫) (hW : ∀ u, ‖W u‖ = ‖u‖) (micro : ∀ u, P (W u) = 0)
    (half : ∀ u, ‖W u + (Q ∘L A ∘L Q) (W u)‖ ^ 2 ≤ 192 * Real.log (1 / γ) * ‖Γ u‖ ^ 2)
    (f : F) (hM : ‖M f‖ = ‖P f‖) (g : X) (hg : ‖g‖ = ‖P (U (P f - Q f))‖)
    (energy : ‖K f‖ ^ 2 - ‖f‖ ^ 2 ≤ -ρ * ‖Q f‖ ^ 2)
    (change : let r := N (ρ • Q f + (1 - ρ) • (Q f + (Q ∘L A ∘L Q) (Q f)))
      (‖M (K f)‖ ^ 2 - ‖N (K f)‖ ^ 2) / 2 - ⟪T (Inv (M (K f))), N (K f)⟫ -
          ((‖M f‖ ^ 2 - ‖N f‖ ^ 2) / 2 - ⟪T (Inv (M f)), N f⟫) =
        (‖N f‖ ^ 2 - ‖M f‖ ^ 2) + (⟪g, Inv r⟫ + ‖r‖ ^ 2 / 2)) :
    let Λ := Real.log (1 / γ) + (ρ / γ) ^ 2
    let ω := 1 / 800 * ρ / Λ
    let L := fun h : F => ‖h‖ ^ 2 +
      ω * ((‖M h‖ ^ 2 - ‖N h‖ ^ 2) / 2 - ⟪T (Inv (M h)), N h⟫)
    1 / 2 * ‖f‖ ^ 2 ≤ L f ∧ L f ≤ 3 / 2 * ‖f‖ ^ 2 ∧
      L (K f) ≤ (1 - 1 / 1600 * ρ / Λ) * L f := by
  intro Λ ω L
  -- Orthogonal splitting into the macroscopic and microscopic parts.
  have Qapply (x : F) : Q x = x - P x := by rw [hQ]; rfl
  have PQ (x : F) : P (Q x) = 0 := by rw [Qapply, map_sub, PP, sub_self]
  have Qsym (x y : F) : ⟪Q x, y⟫ = ⟪x, Q y⟫ := by
    rw [Qapply, Qapply, inner_sub_left, inner_sub_right, Psym]
  have orth (x y : F) : ⟪P x, Q y⟫ = 0 := by rw [Psym, PQ, inner_zero_right]
  have split (x : F) : ‖x‖ ^ 2 = ‖P x‖ ^ 2 + ‖Q x‖ ^ 2 := by
    have h := norm_add_sq_real (P x) (Q x)
    rwa [orth, mul_zero, add_zero, show P x + Q x = x by rw [Qapply, add_sub_cancel]] at h
  have Pnorm (x : F) : ‖P x‖ ≤ ‖x‖ :=
    le_of_sq_le_sq (by linarith only [split x, sq_nonneg ‖Q x‖]) (norm_nonneg x)
  have Qnorm (x : F) : ‖Q x‖ ≤ ‖x‖ :=
    le_of_sq_le_sq (by linarith only [split x, sq_nonneg ‖P x‖]) (norm_nonneg x)
  let D := Q ∘L A ∘L Q
  have Dsym (x y : F) : ⟪D x, y⟫ = ⟪x, D y⟫ :=
    (Qsym _ _).trans ((Asym (Q x) (Q y)).trans (Qsym _ _))
  have Dnorm (x : F) : ‖D x‖ ≤ ‖x‖ := (Qnorm _).trans ((Anorm _).trans (Qnorm x))
  -- The polar isometry takes values in the microscopic space, so `N f` depends on `Q f` only.
  have NQ : N (Q f) = N f := ext_inner_right ℝ fun u => by
    rw [hN, hN, Qsym, Qapply (W u), micro, sub_zero]
  have hgn : ‖g‖ ^ 2 ≤ ‖M f‖ ^ 2 + ‖Q f‖ ^ 2 := by
    have h1 : ‖g‖ ≤ ‖P f - Q f‖ := hg.trans_le ((Pnorm _).trans (U.norm_map _).le)
    have h2 := norm_sub_sq_real (P f) (Q f)
    rw [orth, mul_zero, sub_zero] at h2
    rw [hM, ← h2]
    exact pow_le_pow_left₀ (norm_nonneg _) h1 2
  have hNf : ‖N f‖ ≤ ‖Q f‖ := by
    rw [← NQ]
    exact norm_le_of_pairing W N hN hW (Q f)
  -- Insert these bounds into the exact change of the corrector and add the energy loss.
  have bound := corrector_change_bound Γ Inv W N D hγ hγ' hρ hρ' hΓ right hInv hN hW Dsym
    Dnorm half (M f) g (Q f) hgn _ rfl
  rw [NQ] at bound
  have hsize := (size (M f) (N f)).trans (div_le_div_of_nonneg_right
    (show ‖M f‖ ^ 2 + ‖N f‖ ^ 2 ≤ ‖f‖ ^ 2 by
      rw [split f, hM]
      exact add_le_add le_rfl (pow_le_pow_left₀ (norm_nonneg _) hNf 2))
    (by positivity : (0 : ℝ) ≤ 2 * γ))
  exact weighted_decay hγ hγ' hρ (sq_nonneg ‖M f‖) (sq_nonneg ‖Q f‖)
    (by rw [split f, hM]) energy hsize (change.trans_le (by linarith only [bound]))

/-- The norm of an element of a nested subspace is the norm of its value. -/
private theorem norm_eq_of_coe_eq {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    {S : Submodule ℝ F} {S₀ : Submodule ℝ S} (u : S₀) {x : F} (h : ((u : S) : F) = x) :
    ‖u‖ = ‖x‖ := by
  rw [← h]
  rfl

/-- A contraction that fixes a vector preserves the inner product with it. -/
private theorem inner_of_fixed {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]
    [CompleteSpace F] (C : F →L[ℝ] F) (hC : ‖C‖ ≤ 1) {x : F} (hx : C x = x) (f : F) :
    ⟪x, C f⟫ = ⟪x, f⟫ := by
  have h : ‖C.adjoint x - x‖ ^ 2 ≤ 0 := by
    rw [norm_sub_sq_real, adjoint_inner_left, hx, real_inner_self_eq_norm_sq]
    have h1 : ‖C.adjoint x‖ ≤ ‖x‖ := (C.adjoint.le_opNorm x).trans
      (mul_le_of_le_one_left (norm_nonneg x) ((LinearIsometryEquiv.norm_map _ C).trans_le hC))
    have h2 := pow_le_pow_left₀ (norm_nonneg _) h1 2
    linarith only [h2]
  have h3 : C.adjoint x = x :=
    sub_eq_zero.mp (norm_eq_zero.mp (pow_eq_zero_iff two_ne_zero |>.mp (h.antisymm (sq_nonneg _))))
  rw [← adjoint_inner_left, h3]

/-- The first property of a chosen witness. -/
private theorem choose_first {α : Sort*} {p q : α → Prop} (h : ∃ a, p a ∧ q a) : p h.choose :=
  h.choose_spec.1

/-- The third property of a chosen witness, for a property that depends on a parameter. -/
private theorem choose_third {α β : Sort*} {p q s : α → Prop} {r : β → α → Prop} {b : β}
    (h : ∃ a, p a ∧ q a ∧ r b a ∧ s a) : r b h.choose := h.choose_spec.2.2.1

set_option maxHeartbeats 8000000 in
set_option maxRecDepth 12000 in
/-- The two operators selected from the actual construction, described by what they do: the
reflection composes with `(x, y) ↦ (x, 2x - y)`, and the half-turn average integrates against the
law of the position at time `π`. -/
private theorem selected_operators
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
    let Z := (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
      (hsmall.trans (by norm_num)) ρ hρ hρ').2.choose_spec.choose
    let M := fun y : E => (((volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))).prod
      (stdGaussian E)).prod (Measure.infinitePi fun _ : ℕ => expMeasure (1 : ℝ))
    (∀ f : Lp ℝ 2 J, ((halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ').2 f : E × E → ℝ) =ᵐ[J]
      f ∘ fun z : E × E => (z.1, (2 : ℝ) • z.1 - z.2)) ∧
    ∃ H : Kernel (E × E) E,
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        ((halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ').1 (hf.toLp f) : E × E → ℝ) =ᵐ[J]
          fun z => ∫ x, f (x, z.2) ∂H (z.2, z.1)) ∧
      (∀ y x : E, H (y, x) = (M y).map fun w : (E × E) × (ℕ → ℝ) =>
        (Z y w.1.1 (x, w.1.2) ⟨Real.pi, Real.pi_pos.le⟩ w.2).1) := by
  intro μ J Z M
  delta halfTurnAndReflection
  with_reducible
    refine ⟨choose_first (p := fun U : Lp ℝ 2 J →ₗᵢ[ℝ] Lp ℝ 2 J =>
      ∀ f : Lp ℝ 2 J, (U f : E × E → ℝ) =ᵐ[J] f ∘ fun z : E × E => (z.1, (2 : ℝ) • z.1 - z.2)) _,
      _, fun f hf => (choose_third (r := fun (H : Kernel (E × E) E) (A : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J) =>
      ∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (∀ᵐ z ∂J, Integrable (fun x' => f (x', z.2)) (H (z.2, z.1))) ∧
        (A (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ x', f (x', z.2) ∂H (z.2, z.1)) _ f hf).2, ?_⟩
  exact choose_third (b := ()) (r := fun _ (H : Kernel (E × E) E) => ∀ y x : E,
    H (y, x) = (M y).map fun w : (E × E) × (ℕ → ℝ) =>
      (Z y w.1.1 (x, w.1.2) ⟨Real.pi, Real.pi_pos.le⟩ w.2).1) _

/-- Two bounded operators with the same conditional half-turn averages are equal. -/
private theorem same_average {E : Type*} [NormedAddCommGroup E] [MeasurableSpace E]
    (J : Measure (E × E)) (H H' : Kernel (E × E) E) (h : ∀ y x : E, H (y, x) = H' (y, x))
    (A A' : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J)
    (hA : ∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
      (A (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ x, f (x, z.2) ∂H (z.2, z.1))
    (hA' : ∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
      (A' (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ x, f (x, z.2) ∂H' (z.2, z.1)) : A = A' := by
  ext1 g
  apply Lp.ext
  have h1 := hA g (Lp.memLp g)
  have h2 := hA' g (Lp.memLp g)
  rw [Lp.toLp_coeFn] at h1 h2
  refine h1.trans (Filter.EventuallyEq.trans ?_ h2.symm)
  filter_upwards with z
  rw [h]

/-- Two chains with the same resampling law and the same half-turn kernel have the same one-step
operator. -/
private theorem same_step {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [MeasurableSpace E] (J : Measure (E × E)) (q : E → Measure E) (ρ : ℝ)
    (H H' : Kernel (E × E) E) (h : ∀ y x : E, H (y, x) = H' (y, x))
    (K K' : Kernel (E × E) (E × E))
    (hK : ∀ z : E × E, K z = (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
      ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
        (Measure.dirac ((2 : ℝ) • z.1 - z.2)))
    (hK' : ∀ z : E × E, K' z = (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
      ENNReal.ofReal (1 - ρ) • H' ((2 : ℝ) • z.1 - z.2, z.1)).prod
        (Measure.dirac ((2 : ℝ) • z.1 - z.2)))
    (C C' : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J)
    (hC : ∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
      (C (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K z)
    (hC' : ∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
      (C' (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂K' z) : C = C' := by
  ext1 g
  apply Lp.ext
  have h1 := hC g (Lp.memLp g)
  have h2 := hC' g (Lp.memLp g)
  rw [Lp.toLp_coeFn] at h1 h2
  refine h1.trans (Filter.EventuallyEq.trans ?_ h2.symm)
  filter_upwards with z
  rw [hK, hK', h]

set_option maxHeartbeats 8000000 in
set_option maxRecDepth 12000 in
/-- The energy loss (B.18) for every bounded operator that integrates against the one-step kernel. -/
private theorem energy_of_step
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
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - P
    let Z := (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη
      (hsmall.trans (by norm_num)) ρ hρ hρ').2.choose_spec.choose
    let q := fun y : E => (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    ∀ (H : Kernel (E × E) E) (R : Kernel (E × E) (E × E)) (K : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J),
      (∀ y x : E, H (y, x) = (((q y).prod (stdGaussian E)).prod
        (Measure.infinitePi fun _ : ℕ => expMeasure (1 : ℝ))).map
          fun w : (E × E) × (ℕ → ℝ) => (Z y w.1.1 (x, w.1.2) ⟨Real.pi, Real.pi_pos.le⟩ w.2).1) →
      (∀ z : E × E, R z = (ENNReal.ofReal ρ • q ((2 : ℝ) • z.1 - z.2) +
        ENNReal.ofReal (1 - ρ) • H ((2 : ℝ) • z.1 - z.2, z.1)).prod
          (Measure.dirac ((2 : ℝ) • z.1 - z.2))) →
      (∀ f : E × E → ℝ, ∀ hf : MemLp f 2 J,
        (K (hf.toLp f) : E × E → ℝ) =ᵐ[J] fun z => ∫ w, f w ∂R z) →
      ∀ f : Lp ℝ 2 J, ‖K f‖ ^ 2 - ‖f‖ ^ 2 ≤ -ρ * ‖Q f‖ ^ 2 := by
  intro μ J P Q Z q H R K hlaw hR hK f
  obtain ⟨H₁, R₁, A₁, K₁, -, -, -, hlaw₁, hR₁, -, hK₁, h⟩ :=
    ActualOneStepEnergy.actual_one_step_energy hα hαβ hV hH hη (hsmall.trans (by norm_num)) ρ hρ hρ'
  obtain ⟨-, h1, h2⟩ := h f
  have same : K₁ = K := same_step J q ρ H₁ H (fun y x => (hlaw₁ y x).trans (hlaw y x).symm)
    R₁ R hR₁ hR K₁ K hK₁ hK
  rw [same] at h1
  exact h1.trans h2

/-- The integral of a function of the observation is its integral under the observation law. -/
private theorem integral_of_pullback {E : Type*} [MeasurableSpace E] (J : Measure (E × E))
    [IsProbabilityMeasure J] (u : Lp ℝ 2 J.snd) :
    (∫ z, (Lp.compMeasurePreservingₗᵢ ℝ Prod.snd
      (show MeasurePreserving (Prod.snd : E × E → E) J J.snd from ⟨measurable_snd, rfl⟩) u :
        Lp ℝ 2 J) z ∂J) = ∫ y, u y ∂J.snd := by
  let mp : MeasurePreserving (Prod.snd : E × E → E) J J.snd := ⟨measurable_snd, rfl⟩
  have h : (Lp.compMeasurePreservingₗᵢ ℝ Prod.snd mp u : E × E → ℝ) =ᵐ[J] fun z => u z.2 :=
    Lp.coeFn_compMeasurePreserving u mp
  rw [integral_congr_ae h]
  exact (integral_map measurable_snd.aemeasurable (Lp.aestronglyMeasurable u)).symm

set_option maxHeartbeats 8000000 in
set_option maxRecDepth 12000 in
/-- The size of the corrector, (B.23), for any operators that satisfy the defining equations. -/
private theorem corrector_size
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hsmall : (β : ℝ) * η ≤ 1 / 64) :
    let μ := (volume : Measure E).tilted (fun x => -V x)
    let J := (μ.prod (stdGaussian E)).map (fun p : E × E => (p.1, p.1 + Real.sqrt η • p.2))
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let mY := MeasurableSpace.comap (Prod.snd : E × E → E) (inferInstance : MeasurableSpace E)
    letI : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    letI : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
    let HP := lpMeas ℝ ℝ mY 2 J
    let γ : ℝ := 2 * Real.sqrt ((α : ℝ) * η) / (1 + (α : ℝ) * η)
    ∀ U : Lp ℝ 2 J →ₗᵢ[ℝ] Lp ℝ 2 J,
      (∀ f : Lp ℝ 2 J, (U f : E × E → ℝ) =ᵐ[J] f ∘ fun z : E × E => (z.1, (2 : ℝ) • z.1 - z.2)) →
    ∀ qP : HP, (∀ f : HP, inner ℝ qP f = ∫ z, (f : Lp ℝ 2 J) z ∂J) →
      let HP0 := (innerSL ℝ qP).ker
      ∀ T Γ Inv : HP0 →L[ℝ] HP0,
        (∀ u : HP0, ((T u : HP) : Lp ℝ 2 J) = P (U ((u : HP) : Lp ℝ 2 J))) →
        (∀ u v : HP0, inner ℝ (Γ u) v = inner ℝ u (Γ v)) → (∀ u : HP0, 0 ≤ inner ℝ (Γ u) u) →
        T * T + Γ * Γ = 1 → Γ * Inv = 1 →
        0 < γ ∧ (∀ u : HP0, ‖Inv u‖ ≤ 1 / γ * ‖u‖) ∧
        ∀ u v : HP0, |(‖u‖ ^ (2 : ℕ) - ‖v‖ ^ (2 : ℕ)) / (2 : ℝ) - inner ℝ (T (Inv u)) v| ≤
          (‖u‖ ^ (2 : ℕ) + ‖v‖ ^ (2 : ℕ)) / (2 * γ) := by
  classical
  intro μ J P mY
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  intro HP γ U hU qP hqP
  let : NormedAddCommGroup HP := HP.normedAddCommGroup
  let : InnerProductSpace ℝ HP := HP.innerProductSpace
  have s := SharpCorrectorEnergy.actual_sharp_corrector_bound hα hαβ hV hH hη
    (hsmall.trans (by norm_num))
  have hJ : IsProbabilityMeasure J := s.2.1
  replace s := s.2.2.2.2.2
  obtain ⟨_, s⟩ := s
  replace s := s.2.2.2.2.2
  obtain ⟨e, s⟩ := s
  have he : ∀ u : Lp ℝ 2 J.snd, (e u : Lp ℝ 2 J) = Lp.compMeasurePreservingₗᵢ ℝ Prod.snd
      (show MeasurePreserving (Prod.snd : E × E → E) J J.snd from ⟨measurable_snd, rfl⟩) u := s.1
  replace s := s.2
  obtain ⟨U₁, s⟩ := s
  have hU₁ : ∀ f : Lp ℝ 2 J,
      (U₁ f : E × E → ℝ) =ᵐ[J] f ∘ fun z : E × E => (z.1, (2 : ℝ) • z.1 - z.2) := s.1
  obtain rfl : U₁ = U := LinearIsometry.ext fun f => Lp.ext ((hU₁ f).trans (hU f).symm)
  replace s := s.2.2.2
  obtain ⟨_, s⟩ := s
  replace s := s.2.2.2.2.2.2
  obtain ⟨_, s⟩ := s
  replace s := s.2.2.2.2.2.2.2
  obtain ⟨q, s⟩ := s
  have hq : ∀ u : Lp ℝ 2 J.snd, inner ℝ q u = ∫ y, u y ∂J.snd := s.2.2.1
  replace s := s.2.2.2.2.2
  have hγ : 0 < γ := s.1
  obtain rfl : e q = qP := ext_inner_right ℝ fun f => by
    have h := (e.inner_map_map q (e.symm f)).trans (hq (e.symm f))
    rw [e.apply_symm_apply, ← integral_of_pullback J (e.symm f), ← he, e.apply_symm_apply] at h
    exact h.trans (hqP f).symm
  intro HP0
  let : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  let : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  let : CompleteSpace HP0 := (innerSL ℝ (e q)).isClosed_ker.completeSpace_coe
  intro T Γ Inv hT hsym hpos hsq hi
  replace s := s.2
  obtain ⟨Γ₂, s⟩ := s
  have hpos₂ : Γ₂.IsPositive := s.2.1
  replace s := s.2.2.2.2
  obtain ⟨Inv₂, s⟩ := s
  have hl₂ : Inv₂ * Γ₂ = 1 := s.1
  have hInv₂ : ‖Inv₂‖ ≤ 1 / γ := s.2.2.1
  replace s := s.2.2.2.2
  obtain ⟨T₂, s⟩ := s
  have hT₂ : ∀ u : HP0, (T₂ u : HP) = HP.orthogonalProjectionOnto (U₁ ((u : HP) : Lp ℝ 2 J)) := s.1
  have hsq₂ : T₂ * T₂ + Γ₂ * Γ₂ = 1 := s.2.2.2.1
  have size : ∀ u v : HP0, |(1 / 2 : ℝ) * (‖u‖ ^ 2 - ‖v‖ ^ 2) - inner ℝ ((T₂ * Inv₂) u) v| ≤
      (‖u‖ ^ 2 + ‖v‖ ^ 2) / (2 * γ) := s.2.2.2.2.2.2.2.1
  clear s
  have sameT : T₂ = T := by
    apply ContinuousLinearMap.ext
    intro u
    apply Subtype.ext
    apply Subtype.ext
    exact (congrArg (fun x : HP => (x : Lp ℝ 2 J)) (hT₂ u)).trans (hT u).symm
  subst sameT
  have posΓ : ContinuousLinearMap.IsPositive (𝕜 := ℝ) (E := HP0) Γ := ⟨hsym, hpos⟩
  have sameΓ : Γ₂ = Γ := centered_roots_eq J (HP.subtypeₗᵢ.comp HP0.subtypeₗᵢ) Γ₂ Γ hpos₂ posΓ
    (add_left_cancel (hsq₂.trans hsq.symm))
  subst sameΓ
  have sameInv : Inv₂ = Inv := left_inv_eq_right_inv hl₂ hi
  subst sameInv
  refine ⟨hγ, fun u => (Inv₂.le_opNorm u).trans (mul_le_mul_of_nonneg_right hInv₂ (norm_nonneg u)),
    fun u v => ?_⟩
  have h := size u v
  rw [one_div_mul_eq_div] at h
  exact h

set_option maxHeartbeats 8000000 in
set_option maxRecDepth 12000 in
/-- Proposition B.2 for every symmetric `Γ` on the centered space with `‖Γ u‖ = ‖P⊥ U u‖`. -/
private theorem selected_half_turn_bound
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
    let ops := halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ'
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - P
    let D := Q ∘L ops.1 ∘L Q
    let mY := MeasurableSpace.comap (Prod.snd : E × E → E) (inferInstance : MeasurableSpace E)
    letI : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    letI : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
    let HP := lpMeas ℝ ℝ mY 2 J
    let γ : ℝ := 2 * Real.sqrt ((α : ℝ) * η) / (1 + (α : ℝ) * η)
    ∀ qP : HP, (∀ f : HP, inner ℝ qP f = ∫ z, (f : Lp ℝ 2 J) z ∂J) →
      let HP0 := (innerSL ℝ qP).ker
      ∀ Γ : HP0 →L[ℝ] HP0, (∀ u v : HP0, inner ℝ (Γ u) v = inner ℝ u (Γ v)) →
        (∀ u : HP0, ‖Γ u‖ = ‖Q (ops.2 ((u : HP) : Lp ℝ 2 J))‖) →
        ∀ u : HP0,
          ‖Q (ops.2 ((u : HP) : Lp ℝ 2 J)) + D (Q (ops.2 ((u : HP) : Lp ℝ 2 J)))‖ ^ (2 : ℕ) ≤
            (192 : ℝ) * Real.log (1 / γ) * ‖Γ (Γ u)‖ ^ (2 : ℕ) := by
  classical
  intro μ J ops P Q D mY
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  intro HP γ qP hqP
  let : NormedAddCommGroup HP := HP.normedAddCommGroup
  let : InnerProductSpace ℝ HP := HP.innerProductSpace
  have hJ : IsProbabilityMeasure J := by
    have cap : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
    exact (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη cap ρ hρ hρ').2.choose
  obtain ⟨e, T, Γ₂, he, -, hg, -, q, hq, R, Inv, hr, hl, -, -, hiso, bound⟩ :=
    GlobalHalfTurnBound.actual_global_half_turn_bound hα hαβ hV hH hη hsmall ρ hρ hρ'
  obtain rfl : q = qP := ext_inner_right ℝ fun f => by
    rw [hq f, hqP f, ← integral_of_pullback J (e.symm f), ← he (e.symm f), e.apply_symm_apply]
  intro HP0
  let : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  let : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  change HP0 →L[ℝ] HP0 at R Inv
  intro Γ hΓ hnorm u
  let j : HP0 →ₗᵢ[ℝ] Lp ℝ 2 J.snd := e.symm.toLinearIsometry.comp HP0.subtypeₗᵢ
  have pull (x : HP0) : j (R x) = Γ₂ (j x) :=
    (congrArg e.symm (hr x)).trans (e.symm_apply_apply _)
  have back (x : HP0) : Inv (R x) = x := DFunLike.congr_fun hl x
  have same (x : HP0) : ‖R x‖ = ‖Γ x‖ := by
    have h := hiso (R x)
    change ‖Q (ops.2 ((Inv (R x) : HP) : Lp ℝ 2 J))‖ = ‖R x‖ at h
    rw [back] at h
    exact h.symm.trans (hnorm x).symm
  have sym (x y : HP0) : inner ℝ (R x) y = inner ℝ x (R y) := by
    rw [← j.inner_map_map, ← j.inner_map_map, pull, pull]
    exact hg.inner_left_eq_inner_right (j x) (j y)
  have polar (x y : HP0) : inner ℝ (R x) (R y) = inner ℝ (Γ x) (Γ y) := by
    rw [real_inner_eq_norm_add_mul_self_sub_norm_mul_self_sub_norm_mul_self_div_two,
      real_inner_eq_norm_add_mul_self_sub_norm_mul_self_sub_norm_mul_self_div_two,
      ← map_add, ← map_add, same, same, same]
  have twice : R (R u) = Γ (Γ u) := ext_inner_right ℝ fun y => by
    rw [sym, polar, ← hΓ]
  have h := bound (R u)
  change ‖Q (ops.2 ((Inv (R u) : HP) : Lp ℝ 2 J)) +
    D (Q (ops.2 ((Inv (R u) : HP) : Lp ℝ 2 J)))‖ ^ (2 : ℕ) ≤ _ at h
  rw [back, twice] at h
  exact h

set_option maxHeartbeats 8000000 in
set_option maxRecDepth 12000 in
/-- One-step decay of the Lyapunov function, PBPS Lemma B.4, with explicit constants: `βη ≤ 1/64`,
weight `ω = ρ / (800 Λ)` and rate `ρ / (1600 Λ)`. Here `K` is one step of the chain on observables
(B.7), `M f` and `N f` are the macroscopic components `f_P` and `f_V`, and `L` is the modified energy
(B.19) with the corrector (B.20). The norm equivalence (B.22) and the preservation of mean-zero
functions are part of the conclusion because Theorem 3.5 iterates the estimate. -/
theorem actual_lyapunov_decay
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
    let ops := halfTurnAndReflection hα hαβ hV hH hη hsmall ρ hρ hρ'
    let P : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      (lpMeas ℝ ℝ (MeasurableSpace.comap Prod.snd (inferInstance : MeasurableSpace E)) 2 J).subtypeL
        ∘L condExpL2 ℝ ℝ measurable_snd.comap_le
    let Q : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J := 1 - P
    let K : Lp ℝ 2 J →L[ℝ] Lp ℝ 2 J :=
      ops.2.toContinuousLinearMap ∘L (ρ • P + (1 - ρ) • ops.1)
    let mY := MeasurableSpace.comap (Prod.snd : E × E → E) (inferInstance : MeasurableSpace E)
    letI : MeasurableSpace (E × E) := Prod.instMeasurableSpace
    letI : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
    let HP := lpMeas ℝ ℝ mY 2 J
    let γ : ℝ := 2 * Real.sqrt ((α : ℝ) * η) / (1 + (α : ℝ) * η)
    let Λ : ℝ := Real.log (1 / γ) + (ρ / γ) ^ 2
    let ω : ℝ := 1 / 800 * ρ / Λ
    ∃ qP : HP, (∀ f : HP, inner ℝ qP f = ∫ z, (f : Lp ℝ 2 J) z ∂J) ∧
      let HP0 := (innerSL ℝ qP).ker
      ∃ (T Γ Inv : HP0 →L[ℝ] HP0) (W : HP0 →L[ℝ] Lp ℝ 2 J) (M N : Lp ℝ 2 J →L[ℝ] HP0),
        (∀ u : HP0, ((T u : HP) : Lp ℝ 2 J) = P (ops.2 ((u : HP) : Lp ℝ 2 J))) ∧
        (∀ u v : HP0, inner ℝ (Γ u) v = inner ℝ u (Γ v)) ∧ (∀ u : HP0, 0 ≤ inner ℝ (Γ u) u) ∧
        T * T + Γ * Γ = 1 ∧ Inv * Γ = 1 ∧ Γ * Inv = 1 ∧
        (∀ u : HP0, W (Γ u) = Q (ops.2 ((u : HP) : Lp ℝ 2 J))) ∧
        (∀ f : Lp ℝ 2 J, (∫ z, f z ∂J) = 0 → ((M f : HP) : Lp ℝ 2 J) = P f) ∧
        (∀ (f : Lp ℝ 2 J) (u : HP0), inner ℝ (N f) u = inner ℝ f (W u)) ∧
        let L : Lp ℝ 2 J → ℝ := fun f => ‖f‖ ^ (2 : ℕ) +
          ω * ((‖M f‖ ^ (2 : ℕ) - ‖N f‖ ^ (2 : ℕ)) / (2 : ℝ) - inner ℝ (T (Inv (M f))) (N f))
        ∀ f : Lp ℝ 2 J, (∫ z, f z ∂J) = 0 → (∫ z, K f z ∂J) = 0 ∧
          (1 / 2 : ℝ) * ‖f‖ ^ (2 : ℕ) ≤ L f ∧ L f ≤ (3 / 2 : ℝ) * ‖f‖ ^ (2 : ℕ) ∧
            L (K f) ≤ (1 - (1 / 1600 : ℝ) * ρ / Λ) * L f := by
  classical
  intro μ J ops P Q K mY
  let : MeasurableSpace (E × E) := Prod.instMeasurableSpace
  have : Fact (mY ≤ (inferInstance : MeasurableSpace (E × E))) := ⟨measurable_snd.comap_le⟩
  intro HP γ Λ ω
  let : NormedAddCommGroup HP := HP.normedAddCommGroup
  let : InnerProductSpace ℝ HP := HP.innerProductSpace
  have cap : (β : ℝ) * η ≤ 1 := hsmall.trans (by norm_num)
  obtain ⟨hU, H, hA, hlaw⟩ := selected_operators hα hαβ hV hH hη hsmall ρ hρ hρ'
  have path := (ActualMicroscopicBlock.actual_microscopic_block hα hαβ hV hH hη cap ρ hρ
    hρ').2.choose_spec.choose_spec.2.1
  have s := ActualOneStepCorrector.actual_one_step_corrector hα hαβ hV hH hη cap ρ hρ hρ'
  replace s := s.2
  obtain ⟨hJ, s⟩ := s
  obtain ⟨Z₁, s⟩ := s
  replace s := s.2.2.2.2
  obtain ⟨R₁, s⟩ := s
  replace s := s.2.2
  obtain ⟨H₁, s⟩ := s
  have hlaw₁ := s.2.2.1
  have hgood₁ := s.2.2.2.2.1
  replace s := s.2.2.2.2.2.2
  obtain ⟨K₁, s⟩ := s
  have hK₁ := s.2.2.1
  replace s := s.2.2.2
  obtain ⟨B₁, s⟩ := s
  replace s := s.2.2.2
  obtain ⟨A₁, s⟩ := s
  have hAself := s.1
  have hAnorm := s.2.1
  have hact₁ := s.2.2.1
  replace s := s.2.2.2.2.2
  obtain ⟨U₁, s⟩ := s
  have hU₁ := s.1
  replace s := s.2.2.2.2
  obtain ⟨C₁, s⟩ := s
  have hCnorm := s.1
  have hCact := s.2.1
  have hCone := s.2.2.2.1
  have hCeq := s.2.2.2.2.1
  replace s := s.2.2.2.2.2
  -- Both constructions return the same position at time `π`, so the averages are the same.
  have row (y x : E) : H₁ (y, x) = H (y, x) := by
    refine (hlaw₁ y x).trans (Eq.trans ?_ (hlaw y x).symm)
    apply Measure.map_congr
    filter_upwards [hgood₁ y x] with w hw
    obtain ⟨-, n, a, h1, h2, h3, -, -, h4⟩ := hw
    exact congrArg Prod.fst (h4.trans (path y w.1.1 (x, w.1.2) w.2 _ n a h1 h2 h3).symm)
  have energy := energy_of_step hα hαβ hV hH hη hsmall ρ hρ hρ' H₁ K₁ C₁
    (fun y x => (row y x).trans (hlaw y x)) hK₁ (fun f hf => (hCact f hf).2)
  obtain rfl : U₁ = ops.2 := LinearIsometry.ext fun f => Lp.ext ((hU₁ f).trans (hU f).symm)
  obtain rfl : A₁ = ops.1 := same_average J H₁ H row A₁ ops.1 (fun f hf => (hact₁ f hf).2) hA
  obtain rfl : C₁ = K := hCeq
  clear hlaw₁ hgood₁ hact₁ hU₁ path hlaw hA row hCact hK₁
  obtain ⟨e, s⟩ := s
  have he := s.1
  replace s := s.2
  obtain ⟨oneY, s⟩ := s
  have honeY := s.1
  replace s := s.2
  have riesz (f : HP) : inner ℝ (e oneY) f = ∫ z, (f : Lp ℝ 2 J) z ∂J := by
    have h1 : inner ℝ oneY (e.symm f) = ∫ y, e.symm f y ∂J.snd := by
      rw [L2.inner_def]
      apply integral_congr_ae
      filter_upwards [honeY] with y hy
      simp [hy]
    have h := (e.inner_map_map oneY (e.symm f)).trans h1
    rw [e.apply_symm_apply, ← integral_of_pullback J (e.symm f), ← he, e.apply_symm_apply] at h
    exact h
  let HP0 := (innerSL ℝ (e oneY)).ker
  let : NormedAddCommGroup HP0 := HP0.normedAddCommGroup
  let : InnerProductSpace ℝ HP0 := HP0.innerProductSpace
  let : CompleteSpace HP0 := (innerSL ℝ (e oneY)).isClosed_ker.completeSpace_coe
  let Hperp := P.ker
  let : NormedAddCommGroup Hperp := Hperp.normedAddCommGroup
  let : InnerProductSpace ℝ Hperp := Hperp.innerProductSpace
  let : CompleteSpace Hperp := P.isClosed_ker.completeSpace_coe
  let incl : HP0 →L[ℝ] Lp ℝ 2 J := HP.subtypeL ∘L HP0.subtypeL
  obtain ⟨T, s⟩ := s
  obtain ⟨Γ, s⟩ := s
  have hT : ∀ u : HP0, (T u : HP) = HP.orthogonalProjectionOnto (ops.2 (incl u)) := s.1
  have hΓ : Γ.IsPositive := s.2.1
  have hsq : T * T + Γ * Γ = 1 := s.2.2.1
  replace s := s.2.2.2
  obtain ⟨Inv, s⟩ := s
  have hl : Inv * Γ = 1 := s.1
  have hi : Γ * Inv = 1 := s.2.1
  replace s := s.2.2
  obtain ⟨W₀, s⟩ := s
  have hW : W₀.adjoint ∘L W₀ = 1 := s.1
  have hWΓ : ∀ u : HP0, (W₀ (Γ u) : Lp ℝ 2 J) = Q (ops.2 (incl u)) := s.2.1
  replace s := s.2.2
  obtain ⟨R0, s⟩ := s
  have hR0 : ∀ u : Lp ℝ 2 J, (R0 u : Lp ℝ 2 J) = Q u := s.1
  replace s := s.2
  have Psym (x y : Lp ℝ 2 J) : inner ℝ (P x) y = inner ℝ x (P y) :=
    (isSelfAdjoint_starProjection HP).isSymmetric x y
  have Pfix (u : HP) : P (u : Lp ℝ 2 J) = u := HP.starProjection_eq_self_iff.mpr u.property
  have PP (x : Lp ℝ 2 J) : P (P x) = P x :=
    HP.starProjection_eq_self_iff.mpr (HP.starProjection_apply_mem x)
  have PQ (x : Lp ℝ 2 J) : P (Q x) = 0 := by
    change P (x - P x) = 0
    rw [map_sub, PP, sub_self]
  let W : HP0 →L[ℝ] Lp ℝ 2 J := Hperp.subtypeL ∘L W₀
  let M : Lp ℝ 2 J →L[ℝ] HP0 := incl.adjoint
  let N : Lp ℝ 2 J →L[ℝ] HP0 := W₀.adjoint ∘L R0
  have micro (u : HP0) : P (W u) = 0 := (W₀ u).property
  have onMean (x : Lp ℝ 2 J) (xP : HP0) (hx : incl xP = P x) : M x = xP :=
    ext_inner_right ℝ fun u => (adjoint_inner_left incl u x).trans
      (((congrArg (inner ℝ x) (Pfix (u : HP))).symm.trans (Psym x (incl u)).symm).trans
        (congrArg (fun y => inner ℝ y (incl u)) hx.symm))
  have hM (f : Lp ℝ 2 J) (hf : (∫ z, f z ∂J) = 0) : ((M f : HP) : Lp ℝ 2 J) = P f := by
    obtain ⟨fP, -, -, hfP, -⟩ := s f hf
    rw [onMean f fP hfP]
    exact hfP
  have cut (x y : Lp ℝ 2 J) (hy : P y = 0) : inner ℝ (Q x) y = inner ℝ x y := by
    change inner ℝ (x - P x) y = _
    rw [inner_sub_left, Psym, hy, inner_zero_right, sub_zero]
  have hN (f : Lp ℝ 2 J) (u : HP0) : inner ℝ (N f) u = inner ℝ f (W u) :=
    (adjoint_inner_left W₀ u (R0 f)).trans
      ((congrArg (fun x => inner ℝ x (W u)) (hR0 f)).trans (cut f (W u) (micro u)))
  have hiso (u : HP0) : ‖W u‖ = ‖u‖ :=
    (norm_map_iff_adjoint_comp_self W₀).mpr hW u
  have hsym (u v : HP0) : inner ℝ (Γ u) v = inner ℝ u (Γ v) := hΓ.inner_left_eq_inner_right u v
  have hpos (u : HP0) : 0 ≤ inner ℝ (Γ u) u := hΓ.inner_nonneg_left u
  have right (u : HP0) : Γ (Inv u) = u := DFunLike.congr_fun hi u
  refine ⟨e oneY, riesz, T, Γ, Inv, W, M, N, fun u => congrArg Subtype.val (hT u), hsym, hpos, hsq,
    hl, hi, hWΓ, hM, hN, ?_⟩
  intro L f hf
  have mean : (∫ z, K f z ∂J) = 0 := by
    have const (g : Lp ℝ 2 J) : inner ℝ (Lp.const 2 J (1 : ℝ)) g = ∫ z, g z ∂J := by
      rw [L2.inner_def]
      apply integral_congr_ae
      filter_upwards [Lp.coeFn_const (p := 2) (μ := J) (1 : ℝ)] with z hz
      simp
    exact ((const (K f)).symm.trans (inner_of_fixed K hCnorm hCone f)).trans ((const f).trans hf)
  obtain ⟨hγ, hInv, size⟩ := corrector_size hα hαβ hV hH hη hsmall ops.2 hU (e oneY) riesz T Γ Inv
    (fun u => congrArg Subtype.val (hT u)) hsym hpos hsq hi
  have hγ' : γ ≤ 1 / 4 := gap_le_quarter hα.le hη.le
    ((mul_le_mul_of_nonneg_right (by exact_mod_cast hαβ) hη.le).trans hsmall)
  have half (v : HP0) :
      ‖W v + (Q ∘L ops.1 ∘L Q) (W v)‖ ^ 2 ≤ 192 * Real.log (1 / γ) * ‖Γ v‖ ^ 2 := by
    have h := selected_half_turn_bound hα hαβ hV hH hη hsmall ρ hρ hρ' (e oneY) riesz Γ hsym
      (fun u => (hiso (Γ u)).symm.trans (congrArg norm (hWΓ u))) (Inv v)
    have e1 : Q (ops.2 (incl (Inv v))) = W v := (hWΓ (Inv v)).symm.trans (congrArg W (right v))
    have e2 : Γ (Γ (Inv v)) = Γ v := congrArg Γ (right v)
    exact (congrArg (fun x => ‖x + (Q ∘L ops.1 ∘L Q) x‖ ^ 2) e1).symm.trans_le
      (h.trans_eq (congrArg (fun x : HP0 => 192 * Real.log (1 / γ) * ‖x‖ ^ 2) e2))
  obtain ⟨fP, gP, kP, hfP, hgP, hkP, change⟩ := s f hf
  have hQ : R0 (Q f) = R0 f := Subtype.ext <| by
    rw [hR0, hR0]
    change Q f - P (Q f) = Q f
    rw [PQ, sub_zero]
  have e1 : R0 (ρ • Q f + (1 - ρ) • (Q f + (Q ∘L ops.1 ∘L Q) (Q f))) =
      ρ • R0 f + (1 - ρ) • (R0 f + R0 ((Q ∘L ops.1 ∘L Q) ((R0 f : Hperp) : Lp ℝ 2 J))) := by
    rw [R0.map_add, R0.map_smul, R0.map_smul, R0.map_add, hQ, hR0 f]
  obtain rfl : M f = fP := onMean f fP hfP
  obtain rfl : M (K f) = kP := onMean (K f) kP hkP
  have hMf : ‖M f‖ = ‖P f‖ := norm_eq_of_coe_eq (M f) (hM f hf)
  have hg : ‖gP‖ = ‖P (ops.2 (P f - Q f))‖ := norm_eq_of_coe_eq gP hgP
  refine ⟨mean, decay_of_ingredients P Q ops.1 K ops.2 rfl Psym PP
    (fun x y => hAself.isSymmetric x y)
    (fun x => (ops.1.le_opNorm x).trans (mul_le_of_le_one_left (norm_nonneg x) hAnorm))
    T Γ Inv W M N hγ hγ' hρ hρ' hsym right hInv size hN hiso micro half
    f hMf gP hg (energy f) ?_⟩
  intro r
  have hr : W₀.adjoint (ρ • R0 f + (1 - ρ) • (R0 f +
      R0 ((Q ∘L ops.1 ∘L Q) ((R0 f : Hperp) : Lp ℝ 2 J)))) = r := (congrArg W₀.adjoint e1).symm
  have e2 := change.trans (congrArg (fun x : HP0 =>
    -‖M f‖ ^ 2 + ‖N f‖ ^ 2 + inner ℝ gP (Inv x) + ‖x‖ ^ 2 / 2) hr)
  exact e2.trans (by ring)

end
end AutoSamplingTheory.ExampleCases.ProximalBPS.LyapunovDecay
