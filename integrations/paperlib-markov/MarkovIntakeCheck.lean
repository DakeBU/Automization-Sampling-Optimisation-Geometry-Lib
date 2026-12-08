import SamplinglibMarkov
import Lean.Util.CollectAxioms

/-! Enforce the transitive trust boundary for the entire vendored slice and the
countable-state compatibility port, not just a grep of their source files. -/
open Lean in
run_cmd do
  let env ← getEnv
  let modules := #[`PaperLib.Probability.MarkovChain.BernoulliRunCounts,
    `PaperLib.Probability.MarkovChain.HamiltonFilter,
    `PaperLib.Probability.MarkovChain.RostShape,
    `PaperLib.Probability.MarkovChain.UniformHitting,
    `PaperLib.Probability.MarkovChain.BinomialDecay,
    `PaperLib.Probability.MarkovChain.BirthDeathHardy,
    `PaperLib.Probability.MarkovChain.GenerativeFlowNetwork,
    `PaperLib.Probability.MarkovChain.PolyaUrn.Basic,
    `PaperLib.Probability.MarkovChain.RunLengthEmbedding,
    `PaperLib.Probability.MarkovChain.DriftAnalysis.NegativeDriftMGF,
    `PaperLib.Probability.MarkovChain.DriftAnalysis.SymWalkSurvival,
    `PaperLib.Probability.MarkovChain.SpectralGapBernstein.MarkovL2,
    `PaperLib.Probability.MarkovChain.FosterLyapunovDrift,
    `PaperLib.Probability.MarkovChain.SmallStep.Defs,
    `PaperLib.Probability.MarkovChain.SmallStep.UniformReachability,
    `PaperLib.Probability.MarkovChain.StochasticBarrier,
    `PaperLib.Probability.MarkovChain.SmallStep.NormanVariance,
    `PaperLib.Probability.MarkovChain.SpectralGapBernstein.BlockMGF,
    `PaperLib.Probability.MarkovChain.SpectralGapBernstein.JiangBernstein,
    `PaperLib.Probability.MarkovChain.HomogeneousHitting,
    `PaperLib.Probability.MarkovChain.PotentialTheory,
    `PaperLib.Probability.MarkovChain.ConductanceDigraph,
    `PaperLib.Probability.MarkovChain.ChainExitProb,
    `PaperLib.Probability.MarkovChain.TraceReduction,
    `TauCeti.Probability.MarkovChain.Examples.Absorbing,
    `TauCeti.MeasureTheory.Measure.Typeclasses.Probability,
    `TauCeti.Probability.Kernel.PMF,
    `TauCeti.Probability.Kernel.Invariance,
    `TauCeti.Probability.Process.PathLaw.Shift,
    `TauCeti.Probability.Process.PathLaw.ProcessShift,
    `TauCeti.Probability.Process.PathLaw.Filtration,
    `TauCeti.Probability.MarkovChain.MarkovProperty,
    `TauCeti.Analysis.SpecialFunctions.Exp.QuadraticBound,
    `TauCeti.Probability.Kernel.Composition.Power,
    `TauCeti.Probability.Kernel.IonescuTulcea.Traj,
    `TauCeti.Probability.Kernel.Composition.MeasureCompProd,
    `TauCeti.Probability.Process.PathLaw.Basic,
    `TauCeti.Probability.Process.PathLaw.FiniteMarginals,
    `TauCeti.Probability.Process.MarkovChain, `AtomicReversal]
  let allowed := #[`propext, `Quot.sound, `Classical.choice]
  let mut selected := #[]
  for mod in modules do
    let some idx := env.getModuleIdx? mod | throwError "Missing intake module: {mod}"
    selected := selected.push idx
  let mut seen := #[]
  for (n, _) in env.constants.toList do
    if let some idx := env.getModuleIdxFor? n then
      if selected.contains idx then
        if !seen.contains idx then seen := seen.push idx
        for ax in (← collectAxioms n) do
          unless allowed.contains ax do throwError "Non-standard axiom {ax} in {n}"
  unless seen.size == modules.size do throwError "Empty intake module"
