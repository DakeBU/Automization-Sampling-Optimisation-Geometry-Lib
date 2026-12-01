# Square integrability of the PBPS affine forcing

Fix an observation \(y\), a standardized reference \(r\), and a direction \(a\). Let \(q_y\) be the law of \((X-y)/\sqrt\eta\) given \(Y=y\) in the Gaussian augmentation. Let \(g(w)=\sqrt\eta\nabla V(y+\sqrt\eta w)\) and \(d(w)=g(w)-g(r)\). The signed bounce term in Lemma C.3 has magnitude bounded by
\[
2\|a\|\,\|p\|^2\,\|d(w)\|\le 2\beta\eta\|a\|\,\|p\|^2\,\|w-r\|.
\]
At equal gradients the quotient and bounce term vanish. The conditional second position moment and independent Gaussian fourth momentum moment make the right side square integrable. Adding the fixed drift gives square integrability of the forcing. The proof also establishes square integrability of the centered position and momentum observables for the same law and every fixed reference. The generator-domain justification and the time-dependent identity (C.12) remain open. [Original Lemma C.3](https://arxiv.org/html/2609.06905v1#A3.Thmtheorem3)

Run `lake build Tests.ProximalBPSAffineForcingL2` to replay the result and the equal-gradient specialization. [Lean source](../../../AutoSamplingTheory/ExampleCases/ProximalBPS/AffineForcingL2.lean) · [Test](../../../Tests/ProximalBPSAffineForcingL2.lean)
