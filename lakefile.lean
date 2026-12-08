import Lake
open Lake DSL

package auto_sampling_theory where
  version := v!"0.1.0"

require mathlib from git
  "https://github.com/leanprover-community/mathlib4.git" @ "v4.33.0"

@[default_target]
lean_lib AutoSamplingTheory

lean_lib Tests

-- Optional third-party modules, replayed on the same 4.33 pin. No global
-- dependency on upstream PaperLib or its 4.36 toolchain is introduced.
lean_lib PaperLib where
  srcDir := "integrations/paperlib-markov/upstream"

-- Importable compatibility proof; admission as a blue ASTIS node is separate.
lean_lib AtomicReversal where
  srcDir := "proof-attempts/paperlib-markov"
