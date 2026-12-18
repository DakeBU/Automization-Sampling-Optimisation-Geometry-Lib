import AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnSemigroup

/-!
# Check of Proposition A.1

The self-adjoint operators on the positions give detailed balance for the position kernel of the
half-turn process with a fixed reference point: starting from the conditional law, the events "start in
`A`, be in `B` at time `t`" and "start in `B`, be in `A` at time `t`" have the same probability.
-/

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped NNReal ENNReal

#print axioms HalfTurnSemigroup.half_turn_semigroup

namespace ProximalBPSHalfTurnSemigroupTest
noncomputable section

/-- A self-adjoint operator on `L²(q)` that acts through transition probabilities `k x B` is reversible. -/
private theorem reversible {X : Type*} [MeasurableSpace X] {q : Measure X} [IsFiniteMeasure q]
    {T : Lp ℝ 2 q →L[ℝ] Lp ℝ 2 q} (hT : T.adjoint = T) {k : X → Set X → ℝ}
    (hk : ∀ {B : Set X} (hB : MeasurableSet B),
      T (indicatorConstLp 2 hB (measure_ne_top q B) (1 : ℝ)) =ᵐ[q] fun x => k x B)
    {A B : Set X} (hA : MeasurableSet A) (hB : MeasurableSet B) :
    ∫ x in A, k x B ∂q = ∫ x in B, k x A ∂q := by
  have h {A B : Set X} (hA : MeasurableSet A) (hB : MeasurableSet B) :
      inner ℝ (indicatorConstLp 2 hA (measure_ne_top q A) (1 : ℝ))
        (T (indicatorConstLp 2 hB (measure_ne_top q B) (1 : ℝ))) = ∫ x in A, k x B ∂q := by
    rw [L2.inner_indicatorConstLp_one]
    exact integral_congr_ae (ae_restrict_of_ae (hk hB))
  rw [← h hA hB, ← h hB hA, ← ContinuousLinearMap.adjoint_inner_left, hT, real_inner_comm]

theorem detailed_balance
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1) :
    let P : Measure (ℕ → ℝ) := Measure.infinitePi (fun _ : ℕ => expMeasure (1 : ℝ))
    let ε : (ℕ → ℝ) → ℕ → ℝ≥0 := fun sample k => Real.toNNReal (sample k)
    let c : E → E → E := fun y xRef => y - η • gradient V xRef
    let Φ : E → E → ℝ → (E × E) → (E × E) := fun y xRef t z =>
      (c y xRef + Real.cos t • (z.1 - c y xRef) +
          (Real.sqrt η * Real.sin t) • z.2,
       (-Real.sin t / Real.sqrt η) • (z.1 - c y xRef) + Real.cos t • z.2)
    let S : E → (E × E) → (E × E) := fun xRef z =>
      (z.1, z.2 - (2 * inner ℝ z.2 (gradient V z.1 - gradient V xRef) /
        ‖gradient V z.1 - gradient V xRef‖ ^ 2) • (gradient V z.1 - gradient V xRef))
    let rate : E → (E × E) → ℝ := fun xRef z =>
      Real.sqrt η * max 0 (inner ℝ z.2 (gradient V z.1 - gradient V xRef))
    let Λ : E → E → (E × E) → ℝ≥0 → ℝ := fun y xRef z t =>
      ∫ s in (0 : ℝ)..(t : ℝ), rate xRef (Φ y xRef s z)
    let τ : E → E → (E × E) → ℝ≥0 → WithTop ℝ≥0 := fun y xRef z e =>
      MeasureTheory.hittingAfter
        (fun t : ℝ≥0 => fun a : (E × E) × (E × E) × ℝ≥0 =>
          Λ a.1.1 a.1.2 a.2.1 t - (a.2.2 : ℝ))
        (Set.Ici (0 : ℝ)) 0 ((y, xRef), z, e)
    let next : E → E → ℝ≥0 → ((ℝ≥0 × (E × E)) ⊕ Unit) →
        ((ℝ≥0 × (E × E)) ⊕ Unit) := fun y xRef e r =>
      match r with
      | Sum.inr _ => Sum.inr ()
      | Sum.inl a =>
        if τ y xRef a.2 e = ⊤ then Sum.inr () else
          Sum.inl (a.1 + (τ y xRef a.2 e).untopD 0,
            S xRef (Φ y xRef (((τ y xRef a.2 e).untopD 0 : ℝ≥0) : ℝ) a.2))
    let record : E → E → (E × E) → (ℕ → ℝ≥0) → ℕ →
        ((ℝ≥0 × (E × E)) ⊕ Unit) := fun y xRef z₀ e n =>
      Nat.rec (Sum.inl (0, z₀)) (fun k r => next y xRef (e k) r) n
    let eventTime : E → E → (E × E) → (ℕ → ℝ≥0) → ℕ → WithTop ℝ≥0 :=
      fun y xRef z₀ e n => (record y xRef z₀ e n).elim
        (fun a => (a.1 : WithTop ℝ≥0)) (fun _ => ⊤)
    let Z : E → E → (E × E) → ℝ≥0 → (ℕ → ℝ) → E × E := fun y xRef z₀ t sample =>
      (record y xRef z₀ (ε sample)
        (sInf {n | (t : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1)})).elim
        (fun a => Φ y xRef ((t : ℝ) - a.1) a.2) (fun _ => z₀)
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -(V x + ‖x - y‖ ^ 2 / (2 * η)))
    ∀ (y xRef : E) (t : ℝ≥0) {A B : Set E}, MeasurableSet A → MeasurableSet B →
      ∫ x in A, ∫ p, P.real {w | (Z y xRef (x, p) t w).1 ∈ B} ∂stdGaussian E ∂q y =
        ∫ x in B, ∫ p, P.real {w | (Z y xRef (x, p) t w).1 ∈ A} ∂stdGaussian E ∂q y := by
  intro P ε c Φ S rate Λ τ next record eventTime Z q y xRef t A B hA hB
  obtain ⟨hq, hpres, M, R, Mp, -, -, -, -, -, -, -, -, hpos⟩ :=
    HalfTurnSemigroup.half_turn_semigroup hα hαβ hV hH hη hβη y xRef
  have hP : IsProbabilityMeasure P :=
    AutoSamplingTheory.TechnicalLemmas.Probability.UnitExponentialProduct.unit_exponential_product_laws.1
  obtain ⟨hT, -, hreal, -, -⟩ := hpos t
  refine reversible hT (k := fun x B => ∫ p, P.real {w | (Z y xRef (x, p) t w).1 ∈ B} ∂stdGaussian E)
    (fun {B} hB => ?_) hA hB
  have h1 : ∀ᵐ a ∂((q y).prod (stdGaussian E)).prod P,
      (indicatorConstLp 2 hB (measure_ne_top (q y) B) (1 : ℝ) : E → ℝ) (Z y xRef a.1 t a.2).1 =
        B.indicator (fun _ => 1) (Z y xRef a.1 t a.2).1 :=
    (measurePreserving_fst.comp (hpres t)).quasiMeasurePreserving.ae indicatorConstLp_coeFn
  have hm : Measurable fun a : (E × E) × (ℕ → ℝ) => (Z y xRef a.1 t a.2).1 :=
    measurable_fst.comp (hpres t).measurable
  filter_upwards [hreal (indicatorConstLp 2 hB (measure_ne_top (q y) B) (1 : ℝ)),
    Measure.ae_ae_of_ae_prod (Measure.ae_ae_of_ae_prod h1)] with x hx h2
  rw [hx]
  refine integral_congr_ae (h2.mono fun p hp => ?_)
  have hs : MeasurableSet {w | (Z y xRef (x, p) t w).1 ∈ B} :=
    (hm.comp (measurable_const.prodMk measurable_id)) hB
  refine (integral_congr_ae hp).trans ?_
  exact integral_indicator_one hs

end
end ProximalBPSHalfTurnSemigroupTest
