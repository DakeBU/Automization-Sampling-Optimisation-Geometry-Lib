# Ordinary one-step energy for the reflected PBPS kernel

Let \(P\) be conditional expectation given the retained coordinate, \(Q=I-P\), \(D=QHQ\) the microscopic half-turn, and \(C\) the observable operator of the actual reflected transition. The proof takes the difference of the Pythagorean identities for the input and for the mixture before reflection. Reflection preserves the latter norm. This gives

\[
\|Cf\|^2-\|f\|^2=(1-\rho)^2\|D(Qf)\|^2-\|Qf\|^2
\leq-\rho(2-\rho)\|Qf\|^2\leq-\rho\|Qf\|^2.
\]

The identity holds on real \(L^2\) for \(0<\rho<1\). The source uses it on centered inputs with \(0<\rho\le1/2\) in the proof of Lemma B.4. For \(Pf=f\), the same identity gives norm preservation. The subsequent quantitative decay requires the corrector and the action of the half-turn on the reflected macroscopic component. [Equation (B.18)](https://arxiv.org/html/2609.06905v1#A2.E18)

Run `lake build Tests.ProximalBPSActualOneStepEnergy` to check the identity, inequalities and equality on macroscopic inputs. [Lean source](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualOneStepEnergy.lean) · [Test](../../../Tests/ProximalBPSActualOneStepEnergy.lean)
