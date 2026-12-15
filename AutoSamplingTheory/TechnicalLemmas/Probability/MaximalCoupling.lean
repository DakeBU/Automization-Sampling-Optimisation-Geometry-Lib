import Mathlib.Probability.Kernel.Composition.Prod
import Mathlib.Probability.Kernel.Disintegration.StandardBorel
import Mathlib.Probability.Kernel.RadonNikodym
import Mathlib.Tactic

/-!
# A maximal coupling of two simulations

Two probability laws can be coupled so that the two random variables differ with probability equal
to the total variation distance of the laws. Here the two laws are the output laws of two
simulations that depend on a common parameter `s`. The coupling is a Markov kernel in `s`, and it
couples the random inputs of the two simulations, not only their outputs.

The proof takes densities with respect to the sum of the two output laws. The common part
`min p q` moves both outputs together. The excess parts `p - min p q` and `q - min p q` have the
same mass and are drawn independently. The inputs are then drawn from their conditional laws given
the outputs.
-/

namespace AutoSamplingTheory.TechnicalLemmas.Probability.MaximalCoupling
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal
noncomputable section

variable {S X : Type*} [MeasurableSpace S] [MeasurableSpace X]

/-- A coupling of two Markov kernels on the same space which differs with probability at most
`κ₁ s A - κ₂ s A` for some measurable set `A` depending on `s`. -/
private theorem couple_outputs [MeasurableSpace.CountablyGenerated X] [MeasurableEq X]
    (κ₁ κ₂ : Kernel S X) [IsMarkovKernel κ₁] [IsMarkovKernel κ₂] :
    ∃ Γ : Kernel S (X × X), IsMarkovKernel Γ ∧ (∀ s C, MeasurableSet C → Γ s (C ×ˢ univ) = κ₁ s C) ∧
      (∀ s C, MeasurableSet C → Γ s (univ ×ˢ C) = κ₂ s C) ∧
      ∀ s, ∃ C, MeasurableSet C ∧ Γ s {p | p.1 ≠ p.2} ≤ κ₁ s C - κ₂ s C := by
  -- Densities with respect to the sum, their minimum and the two excess parts.
  let ρ : Kernel S X := κ₁ + κ₂
  let p := κ₁.rnDeriv ρ
  let q := κ₂.rnDeriv ρ
  have hp : Measurable (Function.uncurry p) := Kernel.measurable_rnDeriv _ _
  have hq : Measurable (Function.uncurry q) := Kernel.measurable_rnDeriv _ _
  let m : S → X → ℝ≥0∞ := fun s x => min (p s x) (q s x)
  have hm : Measurable (Function.uncurry m) := hp.min hq
  let M := ρ.withDensity m
  let A := ρ.withDensity fun s x => p s x - m s x
  let B := ρ.withDensity fun s x => q s x - m s x
  have hA : A + M = κ₁ := by
    refine (Kernel.withDensity_sub_add_cancel hp hm fun s => ae_of_all _ fun x => min_le_left _ _).trans ?_
    ext1 s
    exact Kernel.withDensity_rnDeriv_eq (Measure.absolutelyContinuous_of_le (Measure.le_add_right le_rfl))
  have hB : B + M = κ₂ := by
    refine (Kernel.withDensity_sub_add_cancel hq hm fun s => ae_of_all _ fun x => min_le_right _ _).trans ?_
    ext1 s
    exact Kernel.withDensity_rnDeriv_eq (Measure.absolutelyContinuous_of_le (Measure.le_add_left le_rfl))
  have hA' (s : S) (C : Set X) : A s C + M s C = κ₁ s C := by rw [← hA]; rfl
  have hB' (s : S) (C : Set X) : B s C + M s C = κ₂ s C := by rw [← hB]; rfl
  have hMfin (s : S) (C : Set X) : M s C ≠ ∞ :=
    ne_top_of_le_ne_top (measure_ne_top (κ₁ s) C) (hA' s C ▸ le_add_self)
  have hAfin (s : S) : A s univ ≠ ∞ :=
    ne_top_of_le_ne_top (measure_ne_top (κ₁ s) univ) (hA' s univ ▸ le_self_add)
  have hAB (s : S) : B s univ = A s univ := by
    refine (ENNReal.add_left_inj (hMfin s univ)).1 ?_
    rw [hA', hB', measure_univ, measure_univ]
  have : IsFiniteKernel A :=
    isFiniteKernel_of_le (ν := κ₁) fun s => Measure.le_iff'.2 fun C => hA' s C ▸ le_self_add
  have : IsFiniteKernel B :=
    isFiniteKernel_of_le (ν := κ₂) fun s => Measure.le_iff'.2 fun C => hB' s C ▸ le_self_add
  -- The common part moves together. The excess parts are drawn independently.
  let Γ : Kernel S (X × X) := M.map (fun x => (x, x)) + (A ×ₖ B).withDensity fun s _ => (A s univ)⁻¹
  have hdiag : Measurable fun x : X => (x, x) := measurable_id.prodMk measurable_id
  have hD : Measurable (Function.uncurry fun (s : S) (_ : X × X) => (A s univ)⁻¹) :=
    ((Kernel.measurable_coe A MeasurableSet.univ).comp measurable_fst).inv
  have hΓ (s : S) {W : Set (X × X)} (hW : MeasurableSet W) :
      Γ s W = M s {x | (x, x) ∈ W} + (A s univ)⁻¹ * ((A s).prod (B s)) W := by
    change (M.map (fun x => (x, x)) s + _ : Measure (X × X)) W = _
    rw [Measure.add_apply, Kernel.map_apply' _ hdiag _ hW, Kernel.withDensity_apply _ hD, withDensity_const,
      Measure.smul_apply, smul_eq_mul, Kernel.prod_apply]
    rfl
  have cancel (s : S) (C : Set X) : (A s univ)⁻¹ * (A s C * A s univ) = A s C := by
    rcases eq_or_ne (A s univ) 0 with h | h
    · rw [measure_mono_null (subset_univ C) h]; simp
    · rw [mul_left_comm, ENNReal.inv_mul_cancel h (hAfin s), mul_one]
  have cancel' (s : S) (C : Set X) : (A s univ)⁻¹ * (A s univ * B s C) = B s C := by
    rcases eq_or_ne (A s univ) 0 with h | h
    · rw [measure_mono_null (subset_univ C) ((hAB s).trans h)]; simp
    · rw [← mul_assoc, ENNReal.inv_mul_cancel h (hAfin s), one_mul]
  have hfst (s : S) (C : Set X) (hC : MeasurableSet C) : Γ s (C ×ˢ univ) = κ₁ s C := by
    rw [hΓ s (hC.prod MeasurableSet.univ), Measure.prod_prod, hAB, cancel, ← hA' s C, add_comm]
    simp
  have hsnd (s : S) (C : Set X) (hC : MeasurableSet C) : Γ s (univ ×ˢ C) = κ₂ s C := by
    rw [hΓ s (MeasurableSet.univ.prod hC), Measure.prod_prod, cancel', ← hB' s C, add_comm]
    simp
  refine ⟨Γ, ⟨fun s => ⟨?_⟩⟩, hfst, hsnd, fun s => ⟨{x | q s x < p s x}, ?_, ?_⟩⟩
  · rw [← univ_prod_univ, hfst s univ MeasurableSet.univ, measure_univ]
  · exact measurableSet_lt (hq.of_uncurry_left) (hp.of_uncurry_left)
  · have hC : MeasurableSet {x | q s x < p s x} := measurableSet_lt (hq.of_uncurry_left) (hp.of_uncurry_left)
    have hne : MeasurableSet {p : X × X | p.1 ≠ p.2} :=
      (measurableSet_eq_fun measurable_fst measurable_snd).compl
    have hA0 : A s {x | q s x < p s x}ᶜ = 0 := by
      rw [Kernel.withDensity_apply' _ (hp.sub hm)]
      refine (setLIntegral_congr_fun hC.compl (g := fun _ => 0) fun x hx => ?_).trans (by simp)
      have hx' : p s x ≤ q s x := not_lt.1 hx
      simp [m, min_eq_left hx']
    have hB0 : B s {x | q s x < p s x} = 0 := by
      rw [Kernel.withDensity_apply' _ (hq.sub hm)]
      refine (setLIntegral_congr_fun hC (g := fun _ => 0) fun x hx => ?_).trans (by simp)
      have hx' : q s x ≤ p s x := le_of_lt hx
      simp [m, min_eq_right hx']
    have e1 : A s {x | q s x < p s x} = A s univ := by
      rw [← measure_add_measure_compl hC, hA0, add_zero]
    rw [← hA' s, ← hB' s, hB0, zero_add, ENNReal.add_sub_cancel_right (hMfin s _), e1, hΓ s hne]
    simp only [ne_eq, mem_ofPred_eq, not_true_eq_false, ofPred_false, measure_empty, zero_add]
    calc _ ≤ (A s univ)⁻¹ * (A s univ * A s univ) := by
          gcongr
          refine (measure_mono (subset_univ _)).trans ?_
          rw [← univ_prod_univ, Measure.prod_prod, hAB]
      _ = _ := cancel s univ

/-- The law of the random input of a simulation, conditioned on the output. -/
private theorem condition_on_output {Ω : Type*} [MeasurableSpace Ω] [StandardBorelSpace Ω] [Nonempty Ω]
    [MeasurableSpace.CountablyGenerated X] (P : Kernel S Ω) [IsMarkovKernel P]
    {f : S × Ω → X} (hf : Measurable f) :
    ∃ C : Kernel (S × X) Ω, IsMarkovKernel C ∧ ∀ s, ∀ F : X × Ω → ℝ≥0∞, Measurable F →
      ∫⁻ x, ∫⁻ ω, F (x, ω) ∂C (s, x) ∂(P s).map (fun ω => f (s, ω)) = ∫⁻ ω, F (f (s, ω), ω) ∂P s := by
  have hg : Measurable fun a : S × Ω => (f a, a.2) := hf.prodMk measurable_snd
  let J : Kernel S (X × Ω) := (Kernel.id ×ₖ P).map fun a => (f a, a.2)
  have hJ (s : S) {F : X × Ω → ℝ≥0∞} (hF : Measurable F) : ∫⁻ a, F a ∂J s = ∫⁻ ω, F (f (s, ω), ω) ∂P s := by
    rw [Kernel.lintegral_map _ hg _ hF]
    exact Kernel.lintegral_id_prod (hF.comp hg) P s
  have : IsMarkovKernel J := Kernel.IsMarkovKernel.map _ hg
  refine ⟨J.condKernel, inferInstance, fun s F hF => ?_⟩
  have h : ∫⁻ a, F a ∂(J.fst ⊗ₖ J.condKernel) s = ∫⁻ a, F a ∂J s := by rw [J.disintegrate J.condKernel]
  rw [Kernel.lintegral_compProd _ _ _ hF, hJ s hF] at h
  rw [← h]
  congr 1
  ext A hA
  have hs : Measurable fun ω => f (s, ω) := hf.comp (measurable_const.prodMk measurable_id)
  rw [Measure.map_apply hs hA, Kernel.fst_apply' _ _ hA]
  have e := hJ s (F := (Prod.fst ⁻¹' A).indicator 1) (measurable_one.indicator (measurable_fst hA))
  rw [lintegral_indicator_one (measurable_fst hA)] at e
  change _ = J s (Prod.fst ⁻¹' A)
  rw [e, ← lintegral_indicator_one (hs hA)]
  rfl

/-- A maximal coupling of two simulations. For a fixed parameter `s`, the first simulation turns a
random input `ω₁` with law `P₁ s` into the output `f₁ (s, ω₁)`, and the second one turns `ω₂` with
law `P₂ s` into `f₂ (s, ω₂)`. The two inputs can be drawn together, measurably in `s`, so that the
outputs differ with probability equal to the total variation distance of their laws. No other coupling of
the inputs makes the outputs differ with a smaller probability. -/
theorem exists_maximal_coupling {S X Ω₁ Ω₂ : Type*} [MeasurableSpace S] [MeasurableSpace X]
    [MeasurableSpace Ω₁] [MeasurableSpace Ω₂] [StandardBorelSpace X] [StandardBorelSpace Ω₁]
    [StandardBorelSpace Ω₂] (P₁ : Kernel S Ω₁) [IsMarkovKernel P₁] (P₂ : Kernel S Ω₂) [IsMarkovKernel P₂]
    {f₁ : S × Ω₁ → X} {f₂ : S × Ω₂ → X} (hf₁ : Measurable f₁) (hf₂ : Measurable f₂) :
    ∃ Γ : Kernel S (Ω₁ × Ω₂), IsMarkovKernel Γ ∧ Γ.fst = P₁ ∧ Γ.snd = P₂ ∧ ∀ s,
      (Γ s {ω | f₁ (s, ω.1) ≠ f₂ (s, ω.2)} =
        ⨆ (A : Set X) (_ : MeasurableSet A), P₁ s {ω | f₁ (s, ω) ∈ A} - P₂ s {ω | f₂ (s, ω) ∈ A}) ∧
      ∀ ρ : Measure (Ω₁ × Ω₂), ρ.fst = P₁ s → ρ.snd = P₂ s →
        Γ s {ω | f₁ (s, ω.1) ≠ f₂ (s, ω.2)} ≤ ρ {ω | f₁ (s, ω.1) ≠ f₂ (s, ω.2)} := by
  rcases isEmpty_or_nonempty S with hS | ⟨⟨s₀⟩⟩
  · refine ⟨0, ⟨fun s => (hS.false s).elim⟩, ?_, ?_, fun s => (hS.false s).elim⟩ <;>
      exact Kernel.ext fun s => (hS.false s).elim
  have : Nonempty Ω₁ := (P₁ s₀).nonempty_of_neZero
  have : Nonempty Ω₂ := (P₂ s₀).nonempty_of_neZero
  have hs₁ (s : S) : Measurable fun ω => f₁ (s, ω) := hf₁.comp (measurable_const.prodMk measurable_id)
  have hs₂ (s : S) : Measurable fun ω => f₂ (s, ω) := hf₂.comp (measurable_const.prodMk measurable_id)
  -- Couple the outputs.
  let κ₁ : Kernel S X := (Kernel.id ×ₖ P₁).map f₁
  let κ₂ : Kernel S X := (Kernel.id ×ₖ P₂).map f₂
  have : IsMarkovKernel κ₁ := Kernel.IsMarkovKernel.map _ hf₁
  have : IsMarkovKernel κ₂ := Kernel.IsMarkovKernel.map _ hf₂
  have hκ₁ (s : S) : κ₁ s = (P₁ s).map fun ω => f₁ (s, ω) := by
    ext A hA
    rw [Kernel.map_apply' _ hf₁ _ hA, Kernel.id_prod_apply' _ _ (hf₁ hA), Measure.map_apply (hs₁ s) hA]
    rfl
  have hκ₂ (s : S) : κ₂ s = (P₂ s).map fun ω => f₂ (s, ω) := by
    ext A hA
    rw [Kernel.map_apply' _ hf₂ _ hA, Kernel.id_prod_apply' _ _ (hf₂ hA), Measure.map_apply (hs₂ s) hA]
    rfl
  obtain ⟨Γ₀, hΓ₀, h1, h2, h3⟩ := couple_outputs κ₁ κ₂
  -- Draw the two inputs given the outputs.
  obtain ⟨C₁, hC₁, d₁⟩ := condition_on_output P₁ hf₁
  obtain ⟨C₂, hC₂, d₂⟩ := condition_on_output P₂ hf₂
  have m₁ : Measurable fun a : S × X × X => (a.1, a.2.1) := by fun_prop
  have m₂ : Measurable fun a : S × X × X => (a.1, a.2.2) := by fun_prop
  let Γ : Kernel S (Ω₁ × Ω₂) := (Γ₀ ⊗ₖ (C₁.comap _ m₁ ×ₖ C₂.comap _ m₂)).snd
  have hΓ (s : S) {W : Set (Ω₁ × Ω₂)} (hW : MeasurableSet W) :
      Γ s W = ∫⁻ a, (C₁ (s, a.1)).prod (C₂ (s, a.2)) W ∂Γ₀ s := by
    rw [Kernel.snd_apply' _ _ hW, Kernel.compProd_apply (measurable_snd hW)]
    refine lintegral_congr fun a => ?_
    rw [Kernel.prod_apply]
    rfl
  have fst₀ (s : S) : (Γ₀ s).map Prod.fst = (P₁ s).map fun ω => f₁ (s, ω) := by
    rw [← hκ₁]
    ext A hA
    rw [Measure.map_apply measurable_fst hA, ← h1 s A hA, prod_univ]
  have snd₀ (s : S) : (Γ₀ s).map Prod.snd = (P₂ s).map fun ω => f₂ (s, ω) := by
    rw [← hκ₂]
    ext A hA
    rw [Measure.map_apply measurable_snd hA, ← h2 s A hA, univ_prod]
  have i₁ (s : S) {F : X × Ω₁ → ℝ≥0∞} (hF : Measurable F) :
      ∫⁻ a, ∫⁻ ω, F (a.1, ω) ∂C₁ (s, a.1) ∂Γ₀ s = ∫⁻ ω, F (f₁ (s, ω), ω) ∂P₁ s := by
    have hm : Measurable fun a : S × X => ∫⁻ ω, F (a.2, ω) ∂C₁ a :=
      (hF.comp ((measurable_snd.comp measurable_fst).prodMk measurable_snd)).lintegral_kernel_prod_right'
    have hm' : Measurable fun x => ∫⁻ ω, F (x, ω) ∂C₁ (s, x) :=
      hm.comp (measurable_const.prodMk measurable_id)
    rw [← d₁ s F hF, ← fst₀]
    exact (lintegral_map hm' measurable_fst).symm
  have i₂ (s : S) {F : X × Ω₂ → ℝ≥0∞} (hF : Measurable F) :
      ∫⁻ a, ∫⁻ ω, F (a.2, ω) ∂C₂ (s, a.2) ∂Γ₀ s = ∫⁻ ω, F (f₂ (s, ω), ω) ∂P₂ s := by
    have hm : Measurable fun a : S × X => ∫⁻ ω, F (a.2, ω) ∂C₂ a :=
      (hF.comp ((measurable_snd.comp measurable_fst).prodMk measurable_snd)).lintegral_kernel_prod_right'
    have hm' : Measurable fun x => ∫⁻ ω, F (x, ω) ∂C₂ (s, x) :=
      hm.comp (measurable_const.prodMk measurable_id)
    rw [← d₂ s F hF, ← snd₀]
    exact (lintegral_map hm' measurable_snd).symm
  have hfst : Γ.fst = P₁ := by
    ext s A hA
    have e := i₁ s (F := (Prod.snd ⁻¹' A).indicator 1) (measurable_one.indicator (measurable_snd hA))
    have e1 : ∫⁻ ω, (Prod.snd ⁻¹' A).indicator 1 (f₁ (s, ω), ω) ∂P₁ s = P₁ s A := lintegral_indicator_one hA
    rw [Kernel.fst_apply' _ _ hA, ← e1, ← e]
    refine (hΓ s (measurable_fst hA)).trans (lintegral_congr fun a => ?_)
    refine Eq.trans ?_ (lintegral_indicator_one hA).symm
    have e2 : (Prod.fst ⁻¹' A : Set (Ω₁ × Ω₂)) = A ×ˢ univ := prod_univ.symm
    rw [e2, Measure.prod_prod, measure_univ, mul_one]
  have hsnd : Γ.snd = P₂ := by
    ext s A hA
    have e := i₂ s (F := (Prod.snd ⁻¹' A).indicator 1) (measurable_one.indicator (measurable_snd hA))
    have e1 : ∫⁻ ω, (Prod.snd ⁻¹' A).indicator 1 (f₂ (s, ω), ω) ∂P₂ s = P₂ s A := lintegral_indicator_one hA
    rw [Kernel.snd_apply' _ _ hA, ← e1, ← e]
    refine (hΓ s (measurable_snd hA)).trans (lintegral_congr fun a => ?_)
    refine Eq.trans ?_ (lintegral_indicator_one hA).symm
    have e2 : (Prod.snd ⁻¹' A : Set (Ω₁ × Ω₂)) = univ ×ˢ A := univ_prod.symm
    rw [e2, Measure.prod_prod, measure_univ, one_mul]
  have hne (s : S) : MeasurableSet {ω : Ω₁ × Ω₂ | f₁ (s, ω.1) ≠ f₂ (s, ω.2)} :=
    (measurableSet_eq_fun ((hs₁ s).comp measurable_fst) ((hs₂ s).comp measurable_snd)).compl
  -- Every coupling of the inputs separates the outputs at least as often as the two laws differ.
  have lower (s : S) (ρ : Measure (Ω₁ × Ω₂)) (h₁ : ρ.fst = P₁ s) (h₂ : ρ.snd = P₂ s) :
      ⨆ (A : Set X) (_ : MeasurableSet A), P₁ s {ω | f₁ (s, ω) ∈ A} - P₂ s {ω | f₂ (s, ω) ∈ A} ≤
        ρ {ω | f₁ (s, ω.1) ≠ f₂ (s, ω.2)} := by
    refine iSup₂_le fun A hA => tsub_le_iff_left.2 ?_
    have e₁ : P₁ s {ω | f₁ (s, ω) ∈ A} = ρ {ω | f₁ (s, ω.1) ∈ A} := by
      rw [← h₁]
      exact Measure.fst_apply (hs₁ s hA)
    have e₂ : P₂ s {ω | f₂ (s, ω) ∈ A} = ρ {ω | f₂ (s, ω.2) ∈ A} := by
      rw [← h₂]
      exact Measure.snd_apply (hs₂ s hA)
    rw [e₁, e₂]
    refine (measure_mono fun ω hω => ?_).trans (measure_union_le _ _)
    by_cases h : f₁ (s, ω.1) = f₂ (s, ω.2)
    · exact Or.inl (show f₂ (s, ω.2) ∈ A from h ▸ hω)
    · exact Or.inr h
  have upper (s : S) : Γ s {ω | f₁ (s, ω.1) ≠ f₂ (s, ω.2)} ≤
      ⨆ (A : Set X) (_ : MeasurableSet A), P₁ s {ω | f₁ (s, ω) ∈ A} - P₂ s {ω | f₂ (s, ω) ∈ A} := by
    -- The outputs of the drawn inputs are the coupled outputs, up to a null set.
    have b₁ : MeasurableSet {a : X × Ω₁ | f₁ (s, a.2) ≠ a.1} :=
      (measurableSet_eq_fun ((hs₁ s).comp measurable_snd) measurable_fst).compl
    have b₂ : MeasurableSet {a : X × Ω₂ | f₂ (s, a.2) ≠ a.1} :=
      (measurableSet_eq_fun ((hs₂ s).comp measurable_snd) measurable_fst).compl
    have n₁ : ∫⁻ a, C₁ (s, a.1) {ω | f₁ (s, ω) ≠ a.1} ∂Γ₀ s = 0 := by
      have e := i₁ s (measurable_one.indicator b₁)
      refine (lintegral_congr fun a => ?_).trans (e.trans (by simp))
      exact (lintegral_indicator_one (b₁.preimage (measurable_const.prodMk measurable_id))).symm
    have n₂ : ∫⁻ a, C₂ (s, a.2) {ω | f₂ (s, ω) ≠ a.2} ∂Γ₀ s = 0 := by
      have e := i₂ s (measurable_one.indicator b₂)
      refine (lintegral_congr fun a => ?_).trans (e.trans (by simp))
      exact (lintegral_indicator_one (b₂.preimage (measurable_const.prodMk measurable_id))).symm
    have hd : MeasurableSet {a : X × X | a.1 ≠ a.2} :=
      (measurableSet_eq_fun measurable_fst measurable_snd).compl
    have hm₁ : Measurable fun a : X × X => C₁ (s, a.1) {ω | f₁ (s, ω) ≠ a.1} :=
      (Kernel.measurable_kernel_prodMk_left' (η := C₁) b₁ s).comp measurable_fst
    have hm₂ : Measurable fun a : X × X => C₂ (s, a.2) {ω | f₂ (s, ω) ≠ a.2} :=
      (Kernel.measurable_kernel_prodMk_left' (η := C₂) b₂ s).comp measurable_snd
    obtain ⟨A, hA, hA'⟩ := h3 s
    calc Γ s {ω | f₁ (s, ω.1) ≠ f₂ (s, ω.2)}
        ≤ ∫⁻ a, ({a : X × X | a.1 ≠ a.2}.indicator 1 a + (C₁ (s, a.1) {ω | f₁ (s, ω) ≠ a.1} +
            C₂ (s, a.2) {ω | f₂ (s, ω) ≠ a.2})) ∂Γ₀ s := by
          rw [hΓ s (hne s)]
          refine lintegral_mono fun a => ?_
          by_cases ha : a.1 = a.2
          · rw [indicator_of_notMem (by simpa using ha), zero_add]
            refine (measure_mono (t := {ω | f₁ (s, ω) ≠ a.1} ×ˢ univ ∪ univ ×ˢ {ω | f₂ (s, ω) ≠ a.2})
              fun ω hω => ?_).trans ((measure_union_le _ _).trans_eq ?_)
            · by_contra h
              simp only [mem_union, mem_prod, mem_univ, and_true, true_and, mem_ofPred_eq, not_or,
                not_not] at h
              exact hω (h.1.trans (ha.trans h.2.symm))
            · rw [Measure.prod_prod, Measure.prod_prod, measure_univ, measure_univ, mul_one, one_mul]
          · rw [indicator_of_mem (show a ∈ {a : X × X | a.1 ≠ a.2} from ha)]
            exact prob_le_one.trans le_self_add
      _ = Γ₀ s {a | a.1 ≠ a.2} := by
          rw [lintegral_add_left (measurable_one.indicator hd), lintegral_add_left hm₁, n₁, n₂,
            lintegral_indicator_one hd, add_zero, add_zero]
      _ ≤ κ₁ s A - κ₂ s A := hA'
      _ = P₁ s {ω | f₁ (s, ω) ∈ A} - P₂ s {ω | f₂ (s, ω) ∈ A} := by
          rw [hκ₁, hκ₂, Measure.map_apply (hs₁ s) hA, Measure.map_apply (hs₂ s) hA]
          rfl
      _ ≤ _ := le_iSup₂_of_le A hA le_rfl
  refine ⟨Γ, inferInstance, hfst, hsnd, fun s => ⟨le_antisymm (upper s) (lower s (Γ s) ?_ ?_),
    fun ρ h₁ h₂ => (upper s).trans (lower s ρ h₁ h₂)⟩⟩
  · rw [← hfst, Kernel.fst_apply]
    rfl
  · rw [← hsnd, Kernel.snd_apply]
    rfl

end
end AutoSamplingTheory.TechnicalLemmas.Probability.MaximalCoupling
