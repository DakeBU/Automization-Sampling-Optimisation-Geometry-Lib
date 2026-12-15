import AutoSamplingTheory.ExampleCases.ProximalBPS.CappedHalfTurn

open MeasureTheory ProbabilityTheory Module
open AutoSamplingTheory.ExampleCases.ProximalBPS
open scoped ENNReal NNReal RealInnerProductSpace

#print axioms CappedHalfTurn.capped_half_turn

namespace ProximalBPSCappedHalfTurnTest
noncomputable section

/-- Under a coupling, the probabilities of `f₁ ∈ A` and `f₂ ∈ A` differ by at most the
probability that `f₁ ≠ f₂`. -/
private theorem event_le {Ω₁ Ω₂ X : Type*} [MeasurableSpace Ω₁] [MeasurableSpace Ω₂] [MeasurableSpace X]
    {P₁ : Measure Ω₁} {P₂ : Measure Ω₂} {Γ : Measure (Ω₁ × Ω₂)} (h₁ : Γ.fst = P₁) (h₂ : Γ.snd = P₂)
    {f₁ : Ω₁ → X} {f₂ : Ω₂ → X} (hf₁ : Measurable f₁) (hf₂ : Measurable f₂) {A : Set X}
    (hA : MeasurableSet A) : P₁ {w | f₁ w ∈ A} ≤ P₂ {w | f₂ w ∈ A} + Γ {w | f₁ w.1 ≠ f₂ w.2} := by
  have e₁ : P₁ {w | f₁ w ∈ A} = Γ {w | f₁ w.1 ∈ A} := by rw [← h₁]; exact Measure.fst_apply (hf₁ hA)
  have e₂ : P₂ {w | f₂ w ∈ A} = Γ {w | f₂ w.2 ∈ A} := by rw [← h₂]; exact Measure.snd_apply (hf₂ hA)
  rw [e₁, e₂]
  refine (measure_mono fun w hw => ?_).trans (measure_union_le _ _)
  by_cases e : f₁ w.1 = f₂ w.2
  · exact Or.inl (show f₂ w.2 ∈ A from e ▸ hw)
  · exact Or.inr e

/-- Average a pointwise inequality over the momentum, the reference point and the start. -/
private theorem average {Z E : Type*} [MeasurableSpace Z] [MeasurableSpace E] {ν : Measure Z}
    (R : Kernel E E) [IsSFiniteKernel R] (γ : Measure E) [SFinite γ] {y : Z → E} (hy : Measurable y)
    {a b g : Z → E → E → ℝ≥0∞} (hb : Measurable fun s : (Z × E) × E => b s.1.1 s.1.2 s.2)
    (h : ∀ z r p, a z r p ≤ b z r p + g z r p) :
    ∫⁻ z, ∫⁻ r, ∫⁻ p, a z r p ∂γ ∂R (y z) ∂ν ≤
      (∫⁻ z, ∫⁻ r, ∫⁻ p, b z r p ∂γ ∂R (y z) ∂ν) + ∫⁻ z, ∫⁻ r, ∫⁻ p, g z r p ∂γ ∂R (y z) ∂ν := by
  have hb₁ : Measurable fun s : Z × E => ∫⁻ p, b s.1 s.2 p ∂γ := hb.lintegral_prod_right'
  have hb₂ : Measurable fun z => ∫⁻ r, ∫⁻ p, b z r p ∂γ ∂R (y z) :=
    hb₁.lintegral_kernel_prod_right' (κ := R.comap y hy)
  have hb₃ (z : Z) : Measurable fun r => ∫⁻ p, b z r p ∂γ :=
    hb₁.comp (measurable_const.prodMk measurable_id)
  have hb₄ (z : Z) (r : E) : Measurable fun p => b z r p :=
    hb.comp ((measurable_const (a := (z, r))).prodMk measurable_id)
  rw [← lintegral_add_left hb₂]
  refine lintegral_mono fun z => ?_
  rw [← lintegral_add_left (hb₃ z)]
  refine lintegral_mono fun r => ?_
  rw [← lintegral_add_left (hb₄ z r)]
  exact lintegral_mono fun p => h z r p

set_option maxHeartbeats 800000 in
set_option maxRecDepth 12000 in
open Classical in
/-- The form needed for the error of one step of the implementable chain in Section 4.3. Averaged
over the start, the reference point and the momentum, the law of the ideal final position exceeds
the law of the output of the capped simulation by at most `ξ` on every measurable set. -/
theorem output_laws
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    [FiniteDimensional ℝ E] [MeasurableSpace E] [BorelSpace E]
    {V : E → ℝ} {α β : ℝ≥0} {η : ℝ}
    (hα : 0 < (α : ℝ)) (hαβ : α ≤ β) (hV : ContDiff ℝ 2 V)
    (hH : ∀ x v : E, (α : ℝ) * ‖v‖ ^ 2 ≤ fderiv ℝ (fderiv ℝ V) x v v ∧
      fderiv ℝ (fderiv ℝ V) x v v ≤ (β : ℝ) * ‖v‖ ^ 2)
    (hη : 0 < η) (hβη : (β : ℝ) * η ≤ 1)
    (hsmall : (β : ℝ) * η * Real.sqrt (finrank ℝ E) ≤ 1 / 7) :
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
    let tπ : ℝ≥0 := ⟨Real.pi, Real.pi_pos.le⟩
    let ideal : E → E → (E × E) → (ℕ → ℝ) → E × E := fun y xRef z₀ sample =>
      (record y xRef z₀ (ε sample)
        (sInf {n | (tπ : WithTop ℝ≥0) < eventTime y xRef z₀ (ε sample) (n + 1)})).elim
        (fun a => Φ y xRef (Real.pi - a.1) a.2) (fun _ => z₀)
    let pass : ℝ → E → E → ℝ × ℝ → ℝ × (E × E) × ℕ → ℝ × (E × E) × ℕ := fun L y xRef a s =>
      if s.1 < Real.pi then
        let u := min a.1 (Real.pi - s.1)
        let z := Φ y xRef u s.2.1
        if s.1 + u < Real.pi then
          (s.1 + u, if a.2 ≤ min 1 (rate xRef z / L) then S xRef z else z, s.2.2 + 1)
        else (s.1 + u, z, s.2.2)
      else s
    let loop : ℝ → E → E → (E × E) → (ℕ → ℝ × ℝ) → ℕ → ℝ × (E × E) × ℕ := fun L y xRef z₀ ω n =>
      Nat.rec (0, z₀, 0) (fun k s => pass L y xRef (ω k) s) n
    let capped : ℝ → E → E → (E × E) → (ℕ → ℝ × ℝ) → (E × E) × ℕ := fun L y xRef z₀ ω =>
      (loop L y xRef z₀ ω (sInf {n | Real.pi ≤ (loop L y xRef z₀ ω n).1})).2
    let Q : ℝ → Measure (ℕ → ℝ × ℝ) := fun L =>
      Measure.infinitePi fun _ : ℕ => (expMeasure L).prod (volume.restrict (Set.Icc 0 1))
    let q : E → Measure E := fun y =>
      (volume : Measure E).tilted (fun x => -V x - ‖x - y‖ ^ 2 / (2 * η))
    let γ : Measure E := stdGaussian E
    let μ : Measure E := (volume : Measure E).tilted (fun x => -V x)
    let π : Measure (E × E) := Measure.map
      (fun z : E × E => (z.1, z.1 + Real.sqrt η • z.2)) (μ.prod γ)
    let D₂ : Measure (E × E) → Measure (E × E) → EReal := fun ν ν' =>
      if ν ≪ ν' then ENNReal.log (∫⁻ z, ν.rnDeriv ν' z ^ 2 ∂ν') else ⊤
    let ℓ : ℝ → ℝ → ℝ := fun ξ Δ => 4 * (Δ + Real.log (1 / ξ))
    let cap : ℝ → ℝ → ℝ := fun ξ Δ =>
      4 * β * η * (Real.sqrt (finrank ℝ E * ℓ ξ Δ) + ℓ ξ Δ)
    ∀ ξ Δ : ℝ, 0 < ξ → ξ < 1 / 2 → 1 ≤ Δ →
      ∀ ν₀ : Measure (E × E), IsProbabilityMeasure ν₀ → D₂ ν₀ π ≤ (Δ : EReal) →
        ∀ A : Set E, MeasurableSet A →
          ∫⁻ z, ∫⁻ xRef, ∫⁻ p₀, P {w | (ideal z.2 xRef (z.1, p₀) w).1 ∈ A} ∂γ ∂q z.2 ∂ν₀ ≤
            (∫⁻ z, ∫⁻ xRef, ∫⁻ p₀, Q (cap ξ Δ) {ω | (capped (cap ξ Δ) z.2 xRef (z.1, p₀) ω).1.1 ∈ A}
              ∂γ ∂q z.2 ∂ν₀) + ENNReal.ofReal ξ := by
  intro P ε c Φ S rate Λ τ next record eventTime tπ ideal pass loop capped Q q γ μ π D₂ ℓ cap
    ξ Δ hξ hξ' hΔ ν₀ hν₀ hD A hA
  obtain ⟨-, -, hi, h₂, h₁⟩ := CappedHalfTurn.capped_half_turn hα hαβ hV hH hη hβη hsmall
  obtain ⟨hL, Γ, -, hΓ, h⟩ := h₁ ξ Δ (cap ξ Δ) hξ hξ' hΔ le_rfl
  obtain ⟨hQ, hm, -⟩ := h₂ (cap ξ Δ) hL
  obtain ⟨-, -, -, -, -, -, -, R, hR, hRq, -⟩ :=
    ActualOneStepDensity.actual_one_step_density hα hαβ hV hH hη hβη (1 / 2) (by norm_num) (by norm_num)
  have hRq' (y : E) : R y = q y := hRq y
  have hQ' : IsProbabilityMeasure (Q (cap ξ Δ)) := hQ
  have hi' : Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ) =>
    (ideal a.1.1.1 a.1.1.2 a.1.2 a.2).1 := hi.fst
  have hm' : Measurable fun a : ((E × E) × (E × E)) × (ℕ → ℝ × ℝ) =>
    (capped (cap ξ Δ) a.1.1.1 a.1.1.2 a.1.2 a.2).1.1 := hm.fst.fst
  have hb : Measurable fun s : ((E × E) × E) × E =>
      Q (cap ξ Δ) {ω | (capped (cap ξ Δ) s.1.1.2 s.1.2 (s.1.1.1, s.2) ω).1.1 ∈ A} := by
    have e : Measurable fun s : ((E × E) × E) × E => ((s.1.1.2, s.1.2), (s.1.1.1, s.2)) := by fun_prop
    exact (measurable_measure_prodMk_left (ν := Q (cap ξ Δ)) (hm' hA)).comp e
  have h' : ∫⁻ z, ∫⁻ r, ∫⁻ p, Γ ((z, r), p) {w | (ideal z.2 r (z.1, p) w.1).1 ≠
      (capped (cap ξ Δ) z.2 r (z.1, p) w.2).1.1} ∂γ ∂q z.2 ∂ν₀ ≤ ENNReal.ofReal ξ := h ν₀ hν₀ hD
  simp only [← hRq'] at h' ⊢
  refine (average R γ measurable_snd hb fun z r p => event_le (hΓ ((z, r), p)).1 (hΓ ((z, r), p)).2
    (hi'.comp ((measurable_const (a := ((z.2, r), (z.1, p)))).prodMk measurable_id))
    (hm'.comp ((measurable_const (a := ((z.2, r), (z.1, p)))).prodMk measurable_id)) hA).trans ?_
  exact add_le_add le_rfl h'

end
end ProximalBPSCappedHalfTurnTest
