import Tests.ProximalBPSActualAffineDuhamel
import Tests.ProximalBPSActualAffineHalfTurn
import Tests.ProximalBPSActualAugmentedHalfTurnL2
import Tests.ProximalBPSActualAugmentedKernelInvariance
import Tests.ProximalBPSActualHalfTurnReversibility
import Tests.ProximalBPSCappedHalfTurn
import Tests.ProximalBPSChiSquareConvergence
import Tests.ProximalBPSConditionalAffineApproximation
import Tests.ProximalBPSConditionalAffineEnergy
import Tests.ProximalBPSConditionalGradientCovariance
import Tests.ProximalBPSEventRateTail
import Tests.ProximalBPSGlobalHalfTurnBound
import Tests.ProximalBPSHalfTurnMarkov
import Tests.ProximalBPSHalfTurnSemigroup
import Tests.ProximalBPSImplementableSampler
import Tests.ProximalBPSJointLawGeometry
import Tests.ProximalBPSLyapunovDecay
import Tests.ProximalBPSMacroscopicCoercivity
import Tests.ProximalBPSMacroscopicDerivativeFormula
import Tests.ProximalBPSPositiveOperatorComparison
import Tests.ProximalBPSRestrictedGaussianOracle
import Tests.ProximalBPSSharpCorrectorEnergy
import Tests.ProximalBPSStationaryBounceCount
import Tests.ProximalBPSTwoSidedCovariance
import Tests.ProximalBPSUpperSpectralInterpolation

/-! # PBPS numbered results

A clean build of this module compiles the regressions for all 25 numbered results of
Chen, Chewi, Lu and Zhang (arXiv:2609.06905v1). Each group prints the axioms of the
paper conclusion. B.3 and C.6 also check the precise combined statements in the tests.
The regression for 4.4 uses the program of 4.3 and lives in the same test module.
-/

-- Proposition 2.1
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.JointLawGeometry.joint_law_geometry

-- Proposition 3.1
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnMarkov.half_turn_process

-- Proposition 3.2
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ActualHalfTurnReversibility.actual_half_turn_reversible

-- Proposition 3.3
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.StationaryBounceCount.stationary_bounce_count

-- Proposition 3.4
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedKernelInvariance.actual_augmented_kernel_invariant

-- Theorem 3.5
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ChiSquareConvergence.actual_chi_square_convergence

-- Theorem 4.1
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.RestrictedGaussianOracle.restricted_gaussian_oracle

-- Proposition 4.2
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.CappedHalfTurn.capped_half_turn

-- Theorem 4.3
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ImplementableSampler.implementable_proximal_bps

-- Corollary 4.4
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.OptimizedComplexity.optimized_gradient_complexity
#print axioms ProximalBPSImplementableSamplerTest.gaussian_target

-- Proposition A.1
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.HalfTurnSemigroup.half_turn_semigroup

-- Proposition A.2
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAugmentedHalfTurnL2.actual_augmented_half_turn_l2

-- Lemma A.3
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.EventRateTail.event_rate_tail

-- Lemma B.1
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicCoercivity.uniform_macroscopic_coercivity

-- Proposition B.2
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.GlobalHalfTurnBound.actual_global_half_turn_bound

-- Lemma B.3
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.SharpCorrectorEnergy.actual_sharp_corrector_bound
#print axioms Tests.ProximalBPSSharpCorrectorEnergy.genuine_actual_modified_energy_equivalence

-- Lemma B.4
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.LyapunovDecay.actual_lyapunov_decay

-- Lemma C.1
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.MacroscopicDerivativeFormula.actual_macroscopic_derivative_formula

-- Proposition C.2
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineHalfTurn.actual_affine_half_turn

-- Lemma C.3
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ActualAffineDuhamel.actual_affine_duhamel

-- Lemma C.4
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalGradientCovariance.conditional_gradient_covariance

-- Proposition C.5
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.UpperSpectralInterpolation.actual_upper_spectral_interpolation

-- Lemma C.6
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineEnergy.actual_conditional_affine_energy
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.ConditionalAffineApproximation.actual_conditional_affine_approximation
#print axioms ProximalBPSConditionalAffineEnergyTest.conditional_affine_approximation_and_energy

-- Lemma D.3
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.TwoSidedCovariance.two_sided_covariance

-- Lemma D.4
#print axioms AutoSamplingTheory.ExampleCases.ProximalBPS.PositiveOperatorComparison.positive_operator_comparison
