# Affine half-turn in the proof of Proposition C.2

These Lean proofs use the normalized conditional position and the physical gradient of the PBPS model. They can be replayed from the root of a full checkout at this revision with `bash proof-attempts/pbps/affine-half-turn/replay.sh`. The script builds its imports with the repository's pinned Lean toolchain.

| File | Checked conclusion |
| --- | --- |
| AffineForcingSecondMoment.lean | For every fixed observation and direction, the conditional momentum variance of the C.3 forcing is five times the squared directional gradient difference. Its square is integrable on the full reference–position–momentum product. Its integral is exactly eleven times the gradient variance and is at most twenty-two times the scaled covariance defect. |
| ForcingRegression.lean | For the scalar quadratic potential at observation 3 and step size 1/4, the forcing on the diagonal is −3/10, an off-diagonal conditional variance is 5/4, and the full second moment is 11/20. |
| FixedReferenceHalfTurn.lean | At a fixed reference, the actual normalized semigroup and the C.3 half-turn formula give the squared norm estimate with factor four. |
| AffineCovarianceDefect.lean | The normalized covariance defect in direction a is at least αη/(1+αη) times the squared norm of a. |

The first two files replay the forcing calculation in the [proof of Proposition C.2](https://arxiv.org/html/2609.06905v1#A3.SS2). The remaining operator and observation averages belong to the conditional and global assertions of C.2. The numbered proof and its publication are tracked in the [existing integration PR](https://github.com/DakeBU/Automization-Sampling-Optimisation-Geometry-Lib/pull/452).
