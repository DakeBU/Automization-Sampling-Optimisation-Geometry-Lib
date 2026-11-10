import AutoSamplingTheory.TechnicalLemmas.Analysis.CountedOracleMeasurability

open MeasureTheory
open AutoSamplingTheory.TechnicalLemmas.Analysis
open AutoSamplingTheory.TechnicalLemmas.Analysis.CountedOracleMeasurability

/-- The literal recursion, including its no-output exhaustion tag, gives
both joint measurability and the pointwise count bound. -/
example :
∀ {Θ S Q A X : Type*}
    [MeasurableSpace Θ] [MeasurableSpace S] [MeasurableSpace Q]
    [MeasurableSpace A] [MeasurableSpace X]
    (next : S → X ⊕ Q) (update : S → Q → A → S) (reply : Θ → Q → A)
    (_hnext : Measurable next)
    (_hupdate : Measurable (fun z : S × Q × A ↦ update z.1 z.2.1 z.2.2))
    (_hreply : Measurable (fun z : Θ × Q ↦ reply z.1 z.2))
    (fuel : ℕ),
    let exec (θ : Θ) : ℕ → S → (S × Option X) × ℕ :=
      Nat.rec
        (fun s ↦ match next s with
          | .inl x => ((s, some x), 0)
          | .inr _ => ((s, none), 0))
        (fun _ tail s ↦ match next s with
          | .inl x => ((s, some x), 0)
          | .inr q =>
            let r := tail (update s q (reply θ q))
            (r.1, r.2 + 1))
    let obs := fun z : Θ × S ↦
      let r := exec z.1 fuel z.2
      ((r.1.1, (Equiv.optionEquivSumPUnit X r.1.2 : X ⊕ PUnit)), r.2)
    Measurable obs ∧ ∀ z, (obs z).2 ≤ fuel := by
  intro Θ S Q A X _ _ _ _ _ next update reply hnext hupdate hreply fuel exec obs
  have hExec (θ : Θ) (k : ℕ) (s : S) :
      exec θ k s = QuadraticRegularizationOracle.run next update (reply θ) k s := by
    induction k generalizing s with
    | zero =>
      rw [QuadraticRegularizationOracle.run]
      change (match next s with
        | .inl x => ((s, some x), 0)
        | .inr _ => ((s, none), 0)) = _
      cases next s <;> rfl
    | succ k ih =>
      rw [QuadraticRegularizationOracle.run]
      change (match next s with
        | .inl x => ((s, some x), 0)
        | .inr q =>
          let r := exec θ k (update s q (reply θ q))
          (r.1, r.2 + 1)) = _
      cases next s with
      | inl x => rfl
      | inr q =>
        exact congrArg (fun r : (S × Option X) × ℕ ↦ (r.1, r.2 + 1))
          (ih (update s q (reply θ q)))
  have hObs : obs = (fun z : Θ × S ↦
      let r := QuadraticRegularizationOracle.run next update (reply z.1) fuel z.2
      ((r.1.1, (Equiv.optionEquivSumPUnit X r.1.2 : X ⊕ PUnit)), r.2)) := by
    funext z
    simp only [obs, hExec]
  rw [hObs]
  exact measurable_run_with_parameter_and_count_le next update reply hnext hupdate hreply fuel

#print axioms measurable_run_with_parameter_and_count_le
