# Can readers find the proof?

This is a local usability comparison, **not** a model task, a claim of
improvement or an invitation to publish individual data. It uses the two
existing [reader prompts and key](../PROOF_FINDING.md). The question is whether
readers can locate a call, explain its premise and avoid an invalid extension.
The comparison is of the whole guide, including worked text, not arrows alone.

## 1 · Allocate before anyone starts

From a clean checkout, Python 3.12, repository root:

~~~sh
python tools/sog_bench_readers.py prepare .astis/reader-pilot --blocks 1 --seconds 600
~~~

One block is four **different** readers, one per prompt × arm, shuffled in
advance. Pick the number of blocks and time limit before collecting answers.
Each reader must be new to both examples. Agree on participation, data use,
retention, accessibility and any required approvals first. Do not recruit
using the worked examples. Assign the next ZIP in order.txt without choosing
by size or topic. Send only that ZIP privately. Keep the plan and other
handouts private. Do not use a synthetic practice run for real readers.

Both arms get the same literal search, file view and line marking on the
tracked Lean files under AutoSamplingTheory/TechnicalLemmas. The guide arm
also gets the six proof-finder routes, their compiler-derived paths, folded
calculations, exact Lean and local source jumps. No live website, external
search, extra worked problems or model access. Compared with the wider
repository-search proposal, this fixes the search corpus and UI across arms.

## 2 · Give each reader the same instructions

> Extract the ZIP and open index.html in desktop Chrome. Start once. Use only
> the supplied materials. Mark the lines that justify the step, not just the
> theorem header. Explain your answer without names or interface details.
> Finish before the timer expires. Download and privately return the JSON
> even if time ran out. You may withdraw without providing an answer.

The timer starts on Start, including any navigation and explanation time.
Marks are append-only (up to 30); text is captured while time remains.
Timeout freezes partial work. An explicit withdrawal exports only the
ticket and empty fields. No upload, cookies or saved draft. This is an
honor-system first attempt, not proctoring: a reload loses progress, local
time and responses can be altered. Do not reassign failed tickets.

## 3 · Mask before independent review

Place one returned JSON per ticket in the private returns folder. Review
free text for identifying or arm-revealing details before sharing. If
masking fails, stop and resolve under the agreed protocol; do not edit the
originals or silently exclude unfavorable outcomes. Close collection first.

~~~sh
python tools/sog_bench_readers.py mask .astis/reader-pilot
~~~

Give only review.html and the facilitator key to a grader unaware of the
assignments. The grader sees random case IDs, questions, marked source lines
in order and raw explanations, not the treatment, ticket, times or status.
Accept equivalent arguments. Judge each mark independently: a relevant use
is the call establishing the local probability instances in A or the
positive-fibre conditional step in B. Do not credit a mere declaration header.
Score the **whole** response separately for location, reason and boundary
using the key. A single relevant mark need not give complete locations, and
correct written citations can count even without a timed mark. Record the
rationale, download judgments.json and return it privately. The browser
does not save drafts. The equivalent blind.json and blank.json support
manual review (replace every null with integer 0 or 1 and supply reasons).

## 4 · Report counts, not a leaderboard

~~~sh
python tools/sog_bench_readers.py report .astis/reader-pilot --judgments .astis/reader-pilot/judgments.json
~~~

Inspect summary.json by prompt and arm. Report assigned, outcome counts,
assessed (complete plus timeout), three separate met counts and the joint
count over assessed responses. Missing returns count as unavailable;
withdrawals and unavailable cases stay in assignment denominators, not
judgment denominators. The time statistic is the median elapsed seconds to
the first independently credited mark, only among readers with one, with
its own count. No such mark means no observed time, not zero. Report failures
alongside times. These small, public, answer-assisted tasks do not establish
causality or generalization. Keep all files local and respect consent; even
small aggregates can identify individuals. Never commit participant data.
