# Affine Duhamel formula for the actual PBPS process

Fix an observation, a reference and a direction. Write \(B_s\) for the normalized stationary transition operator, \(\ell\) for the centered directional position and \(m\) for the directional momentum. Lemma C.3 solves the two stationary integral equations with the paper's square-integrable forcing \(k\). For every \(T\ge0\),
\[
B_T[\ell]=\cos T\,[\ell]+\sin T\,[m]+\int_0^T\sin(T-s)B_s[k]\,ds.
\]
The integral exists in the real conditional phase space. Taking \(T=\pi\) gives (C.12), the exact half-turn error needed in Proposition C.2. Bounding its norm also requires the conditional second moment of the forcing. [Original lemma](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSActualAffineDuhamel` to replay the proof and its tests. [Lean proof](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/ActualAffineDuhamel.lean) · [Tests](../../../Tests/ProximalBPSActualAffineDuhamel.lean)
