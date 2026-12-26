import AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.BaselineShell

open MeasureTheory ProbabilityTheory
open AutoSamplingTheory.ExampleCases.SlcLsiQueryComplexity.BaselineShell

noncomputable section

-- Exercise the exact measure, event, and constants, not a surrogate tail.
example (n : ℕ+) (h : ℕ) :
    let X := Fin (h + 1) → EuclideanSpace ℝ (Fin n.val)
    let γ : Measure X := Measure.pi fun _ : Fin (h + 1) ↦
      (Measure.pi (fun _ : Fin n.val ↦ gaussianReal 0 (2 / 3))).map (WithLp.toLp 2)
    let R : Set X := {x | ∀ j : Fin (h + 1),
      ‖x j‖ / Real.sqrt (n.val : ℝ) ∈ Set.Icc (3 / 4 : ℝ) (9 / 10)}
    γ.real Rᶜ ≤ 2 * ((h : ℝ) + 1) * Real.exp (-(n.val : ℝ) / 150) :=
  baselineGaussian_measureReal_compl_shell_le n h

#print axioms baselineGaussian_measureReal_compl_shell_le
