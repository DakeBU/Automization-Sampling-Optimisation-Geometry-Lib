# The density after one reflected PBPS step

Take any starting probability law on the augmented state whose density $h$ is square-integrable under the invariant law $J$. If $C$ integrates observables against the ideal transition (3.11), the density after this transition is $C^*h$, where $C^*$ is its Hilbert adjoint. The new density is nonnegative almost everywhere and has integral one. [Definition D.2](https://arxiv.org/html/2609.06905v1#A4.Thmtheorem2)

The declaration `ActualOneStepDensity.actual_one_step_density` uses the reflected mixture and the observable operator from the same witness in `actual_one_step_observable`. For each measurable event, duality transfers its indicator to the observable side. Changing measure then identifies the integral with the event probability under the actual output law. Applying the result to $J$ also shows that $C^*1=1$. The rate in Theorem 3.5 remains open. [Lean source](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualOneStepDensity.lean)

Run `lake build Tests.ProximalBPSActualOneStepDensity` to check the density formula with the reversed operator product for the same kernel row. [Test](../../../Tests/ProximalBPSActualOneStepDensity.lean) · [Statement seal](../../paper-contributions/PBPS/actual-one-step-density-seal.json)
