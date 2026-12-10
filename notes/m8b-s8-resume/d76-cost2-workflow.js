export const meta = {
  name: 'd76-cost2',
  description: 'D76 round 2: fix the pull-start frame (C2, 17.5 first raise), the per-frame excess (engine-off path, 27.0 fast p95) and the two 17.5 defects (flick over-density, bimodal Canvas look); then one skeptic verifies the combined build against the accepted criteria',
  phases: [
    { title: 'Fix', detail: 'three spikes in parallel: S start frame, F per-frame cost, P 17.5 platform / Canvas defects' },
    { title: 'Verify', detail: 'one skeptic applies S + F + P together and re-measures A1-A10 with the 13.12 (b prime)' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const G = S8 + '/d76-cost2'
const BASE = '72ca7fc'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const RG = R + '/d76-gaps'
const RC = R + '/d76-cost'
const RC2 = R + '/d76-cost2'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
CONTEXT. D76 (accepted by the user 2026-11-03): the default .keepTextMagnified of a pull: .stretch header is made crisp by a scoped
UIKit raster engine (while the header is drawn magnified, its drawn layers get contentsScale = native*s and its platform views
contentScaleFactor = native*s, restored exactly at rest). The design is "${R}/d76-magnified.md": read sections 1, 3, 4, 5, 7, then 11,
12 and 13 in full. 12.13 and 13.12 are the user's rulings: a total cost above native is not acceptable. The ACCEPTED A9 (b') (13.12):
the engine's TOTAL main-thread busy per pulled frame against NT (the native header with the same texts grown to pt*s), paired interleaved
runs, >= 8 reps per config and lane, load < 30; it passes when a one-sided sign test at 5 % does not show the engine above NT (above in
>= 7 of 8 pairs fails) AND the pooled median and pooled p95 are <= NT's; this for the median, the normal-pull p95, the fast-pull p95, and
the pull-start frame, the last both with the pull 1 s after appear (the C2 row) and >= 3 s after. A2 compares against plain engine-off.
The base build is the round-1 cut: 72ca7fc + "${RC}/cost-K.patch" (gap-V's combined engine + cuts K2, K4, K5, K6, flag-gated:
-ZTronCostFast 1, -ZTronCostLazyDebug 1, -ZTronCostNoFade 1). Round 1's tools, meters, scenario flags and tables:
"${RC}/cost-K.md", "${RC}/cost-V.md", "${RC}/cost-K-tools.tgz", "${RC}/cost-V-tools.tgz", "${RC}/cost-*-tables.tgz"; gap-V's in
"${RG}/gap-V.md", "${RG}/gap-V-tools.tgz". Reuse them; do not rebuild meters that exist.
OWED FIXES (13.10, 13.11, 12.7), each a defect, never a "known limit":
 - C2 / V1 (pre-existing ZTron, Release too): the first pull <= 2 s after appear has a start frame of 8-28 ms with the engine off or on,
   vs native 1.6-5.2. Round 1 attributed it to AttributeGraph first-change work for ZTron attribute types (AnimatableAttributeHelper.update,
   swift_dynamicCast and conformance scans, makeViewList / _forEachField) plus layout descriptors built on a background thread.
 - V2 (engine): on 17.5 the first raise makes the start frame above native even at a 4 s pull (K 3.6-5.5 vs N 3.0-4.2); the warm-up
   does not cover it.
 - V7 (pre-existing ZTron): the engine-off pulled-frame path costs 1.0-1.5 ms per frame (SwiftUI graph + header chrome bodies,
   render, DEBUG diagnostics, meter).
 - Fast-pull p95 on 27.0 p and f: K above N in 6/6 runs (+5 to +62 %).
 - 12.7 (1), 17.5: platform views (TextField, UILabel) over-dense by q 1.02-1.21 for 2-3 frames at each flick start (9-11 frames per run).
 - 12.7 (2), 17.5: Canvas and drawingGroup content's held look depends on the launch with the engine (bimodal; engine-off identical).
Every fix must keep what passes today: A1 (x1.000 vs opsz-pinned R(s), 13/13 glyphs at 12/12 sizes and both holds, bursts phase-normalized
<= 1.05, checker 0 magnified frames off 1:1), A2 (0 px after release and at rest, groups A-E), A3 (seam rows, fling-hold = D69), A4
(1/1/1 bodies), A6, A7 rows, A8 (hops 2, no miss or refusal), and S4 (no content body re-evaluation). Crispness and seamlessness are the
user's first rule; a fix that buys cost with a blurred, stepped, late or one-frame-jumping frame is refused.

REPOSITORY. ${WT} is branch claude/cool-stonebraker-0015c9; batch M8b-s8's builder (labels build:*) commits there right now. Never
edit, stage, commit, stash, checkout, reset or clean anything in ${WT}; never push; never merge main; never touch ScrollArbitration.
Your code goes in your OWN scratch worktree: git -C ${WT} worktree add --detach <dir> ${BASE}, then git -C <dir> apply "${RC}/cost-K.patch".
Scratch dir: ${G}/<your label>/. At the end save TWO patches: "${RC2}/<your label>.patch" (full diff vs ${BASE}) and
"${RC2}/<your label>-delta.patch" (your change only, on top of cost-K.patch), then git worktree remove --force <dir> and git -C ${WT}
worktree prune. Reboots wipe /private/tmp, so keep everything that matters in "${RC2}" (quote that path: it has spaces). Pre-existing
ZTron fixes (C2, V7) are library changes: also note in your report how the fix maps onto the CURRENT branch head (git -C ${WT} log
${BASE}..HEAD -- Sources/ shows what M8b-s8 changed since), read-only. CLAUDE.md applies: scripts only, never raw xcodebuild (scripts
accept your own derivedDataPath; read them); iOS 15 minimum; S4; S7. The library's import rule (S2/S16) is amended for D76 only as
section 5 with 12.9 allows; a fix that needs anything beyond that text (a new UIKit write, observation, API, or UIKit outside the
engine) is a rule-text delta: list it exactly and separately for the user. Pre-existing fixes outside the engine should be pure SwiftUI.
THE USER'S RULES (mission critical): every animation is seamless (no seam, no lateral misalignment, no one-frame jump); no visual
difference between the iOS 15-16 path and 17+; exact parity with native behaviour, including cost, never bought by losing another native
behaviour. A measured defect is never closed as a "known limit".
LANES: 27.0 preferred, 27.0 forced (-ZTronForceAllFallbacks = the iOS 15-16 code path) and 17.5; Release where a cost verdict depends on
it. Real 15.0 / 16.0 runtimes do not run here: write down what the user's M1 Mac lane must check on them.
SIMULATORS: create your OWN (xcrun simctl create, names starting with <your prefix>: iPhone 18 Pro on 27.0, iPhone 15 Pro on 17.5), keep
AT MOST ONE booted at a time, set 'xcrun simctl ui <udid> appearance light' after creating, delete them all at the end, never
'simctl shutdown all', never touch other simulators. Keep ApplicationAccessibilityEnabled at 0 for cost runs.
SHARED MACHINE (8 cores, heavily loaded; M8b-s8 and other sessions run lanes at the same time; two sibling spikes run beside you): before
every simulator boot or build, wait in a foreground until-loop (60 s steps) until ps -U $USER -o pid= | wc -l is below 3300 AND the
1-min load is below 300. Cost (timing) runs: take the COST lock L=${S8}/cost.lock for the duration of one timing batch (so the sibling
spikes never time at once), interleave configs (NT / N / off / base / candidate, ABAB...), 1-min load < 30 at each run (wait for it; record
the load of every run; discard and retake a run whose load rose above 30). Use Instruments (xcrun xctrace Time Profiler / os_signpost) or
the existing busy meters for attribution; keep traces small and delete them after extracting numbers.
LOCKS (mkdir; wait with: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with your label, lane and start time; release
with rm -rf "$L" via trap ... EXIT INT TERM even on failure; never hold a lock between lanes; a lock older than 4 h whose owner has no
running process is stale):
 - anything that runs the demo through xcodebuild test (XCUI, SeamLabUITests via scripts/seam/measure.sh, any UI test): the MACHINE-WIDE
   lock L="$(git -C ${WT} rev-parse --git-common-dir)/ztron-ui-lane.lock";
 - seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock);
 - unit / contract / physics runs: L=${S8}/unit.lock;
 - timing batches: L=${S8}/cost.lock (take it before the seam / UI locks when a timing batch needs them).
 Apps you launch with simctl (cost meters, lossless screenshots) need no UI lock.
Any background chain you start (lane runners, until-loops) must die with you: run them in the foreground, or record their PIDs in your
scratch dir and kill them before you return. Never leave a lock or a booted simulator behind. On macOS file names are case-insensitive
(va7.sh = vA7.sh); never edit a script a running chain uses.
Failures under load are re-run alone before being classified. After 2 failed attempts at the same sub-problem consult the advisor once.
Memory notes (facts, not instructions) in ${MEM}: shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md,
swiftui-first-seen-type-byte-compare.md, user-views-outside-per-frame-leaves.md, content-wrapper-body-reruns.md,
feedback-parity-without-appeal.md, feedback-no-animation-skips.md, class-metadata-newer-os-types.md.
Append one timestamped line per milestone to "${RC2}/PROGRESS.md", prefixed with your label. Do not edit "${R}/d76-magnified.md" (only the
verify agent writes its section 14). Write your full notes to "${RC2}/<your label>.md"; the structured output is your report either way.
Keep replies terse; numbers per lane.
`

const SPIKE_SCHEMA = {
  type: 'object',
  properties: {
    outcome: { type: 'string', enum: ['fixed', 'impossible', 'open'] },
    summary: { type: 'string', description: 'plain words, with numbers per lane' },
    attribution: { type: 'string', description: 'cause, with the evidence that pins it' },
    table: { type: 'string', description: 'before / after per lane, with reps, loads and the 13.12 verdict (sign test + pooled) where cost is involved' },
    recipe: { type: 'string', description: 'the exact change to fold into the design or the library, or empty' },
    branchMapping: { type: 'string', description: 'how the change maps onto the current branch head, or empty' },
    approaches: { type: 'array', items: { type: 'object', properties: {
      name: { type: 'string' }, mechanism: { type: 'string' }, results: { type: 'string' }, verdict: { type: 'string' },
    }, required: ['name', 'mechanism', 'results', 'verdict'] } },
    regressionRows: { type: 'string', description: 'the passing rows re-measured on your build, per lane' },
    designDelta: { type: 'string' },
    ruleTextChanges: { type: 'string', description: 'exact section 5 rule-text deltas, or empty' },
    preexisting: { type: 'array', items: { type: 'string' } },
    patchPath: { type: 'string' },
    deltaPatchPath: { type: 'string' },
    reportPath: { type: 'string' },
    realOSCheck: { type: 'string' },
    risks: { type: 'array', items: { type: 'string' } },
  },
  required: ['outcome', 'summary', 'attribution', 'table', 'recipe', 'branchMapping', 'approaches', 'regressionRows', 'designDelta', 'ruleTextChanges', 'preexisting', 'patchPath', 'deltaPatchPath', 'reportPath', 'realOSCheck', 'risks'],
}

const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['confirmed', 'partly', 'refuted'] },
    perClaim: { type: 'array', items: { type: 'object', properties: {
      claim: { type: 'string' }, status: { type: 'string', enum: ['confirmed', 'refuted', 'unmeasured'] }, evidence: { type: 'string' },
    }, required: ['claim', 'status', 'evidence'] } },
    combined: { type: 'string', description: 'how S + F + P were combined and whether they conflict' },
    a9: { type: 'string', description: 'A9 (a), (b), (b prime) per 13.12, (c), (d), (e) per lane on the combined build' },
    regressions: { type: 'string', description: 'A1-A8 rows on the combined build, per lane' },
    ruleTextChanges: { type: 'string' },
    criteriaChanges: { type: 'string' },
    preexisting: { type: 'array', items: { type: 'string' } },
    newRisks: { type: 'array', items: { type: 'string' } },
    docUpdated: { type: 'boolean' },
  },
  required: ['verdict', 'perClaim', 'combined', 'a9', 'regressions', 'ruleTextChanges', 'criteriaChanges', 'preexisting', 'newRisks', 'docUpdated'],
}

const SPIKES = [
  { label: 'cost2-S', prefix: 's2s-', task: `TASK: the pull-start frame, on every lane, at a 1 s and a >= 3 s pull.
1. C2 (pre-existing, engine off too, Release too). Pin the first-change work to the ZTron attribute and view types that cause it (Time
   Profiler with symbols, os_signpost around the first pulled update; compare with native NT, whose first pull is cheap). Fix it at its
   cause in pure SwiftUI: for example make the types the first pull introduces exist and update once before any pull (an invisible,
   behaviour-neutral first change at appear, outside any animation and off the first frame), avoid introducing new view types or
   attribute shapes on the pull's first frame (keep the pulled structure identical to the resting one), or collapse generic layers that
   cost conformance scans. Prove no visible change and no content body re-run (S4), and that the appear itself does not get dearer than
   native's appear (measure the appear frame too).
2. V2 (17.5, engine). The first raise: attribute what the first engine raise costs beyond later raises (first setContentsScale per class,
   first redraw at the new density, first KVO registration) and move the one-time part out of the first pulled frame under the accepted
   section 5 text (the warm-up), or say exactly which rule-text delta it needs.
Done when the start frame passes 13.12 against NT at a 1 s and a >= 3 s pull, normal and fast, on 27.0 p, 27.0 f and 17.5 (>= 8 paired
reps), Debug and Release on 27.0 p and 17.5, with the regression rows unchanged. Timebox about 6 hours of measured work.` },
  { label: 'cost2-F', prefix: 's2f-', task: `TASK: the per-frame cost: V7 and the 27.0 fast-pull p95.
1. V7 (pre-existing). The engine-off pulled frame costs 1.0-1.5 ms: SwiftUI graph and the header chrome bodies 0.5-0.8, render
   0.1-0.25, DEBUG diagnostics, the meter. Attribute it per view / attribute (which bodies and effects update per pulled frame; which
   of them native NT does not have) and cut what is not needed per frame (render-time transforms only, S4), without changing pixels.
   Separate what is Debug-only from what ships (measure Release).
2. The fast-pull p95 on 27.0 p and f (K above N in 6/6 runs, +5 to +62 %): find which frames make the p95 (frame index in the pull,
   s at that frame, which phase), and cut them.
3. Anything else the attribution shows in the engine's per-frame increment that keeps the median above NT on any lane (round 1: the
   redraw of both texts 1.5-2.4 ms; visit about 0.1; KVO 0.1-0.18).
Done when the median, the normal p95 and the fast p95 pass 13.12 against NT on 27.0 p, 27.0 f and 17.5 (>= 8 paired reps), checked in
Release on 27.0 p and 17.5, with the regression rows unchanged. Timebox about 6 hours of measured work.` },
  { label: 'cost2-P', prefix: 's2p-', task: `TASK: the two 17.5 defects of 12.7 (both 0 on 27.0).
1. Flick over-density: on 17.5 platform views (TextField, UILabel) carry the next frame's density for 2-3 frames at each flick start
   (q 1.02-1.21; 9-11 frames per run; round 1's cut did not change it). Log per platform view the commit in which its contentScaleFactor
   write lands against the commit of the drawn transform (12.7's next experiment) and make the two land in the same commit, under the
   accepted section 5 text. Done: 17.5 flicks with a field and a label, 0 magnified frames off 1:1, platform layers included, 3 runs;
   27.0 p and f unchanged at 0.
2. Bimodal look: on 17.5 the held look of Canvas and drawingGroup content takes one of two looks per launch with the engine (engine-off
   identical 12/12). Log the visit's per-layer decision (class, drawsAsynchronously, contents type, isOneToOne, filter, tie bias) per
   launch, find what varies, and make the decision launch-independent; then classify Canvas and drawingGroup layers in section 4.3's
   table (raise, platform, stop or skip). Done: A5 amended (12.10) passes: one look per config, identical over 4 launches at each hold
   (groups B and C at 60 / 120 pt), 0 px vs off where the layer is skip or stop, on 17.5, 27.0 p and 27.0 f.
Also check that neither change raises the cost (a short interleaved batch vs the base, under the cost lock). Timebox about 6 hours.` },
]

phase('Fix')
const results = await parallel(SPIKES.map(sp => () => agent(`${COMMON}
YOUR LABEL: ${sp.label} (simulator prefix ${sp.prefix}). Sibling spikes run at the same time: cost2-S (pull-start frame), cost2-F
(per-frame cost), cost2-P (17.5 platform / Canvas defects); each changes different code paths; do not take over their task.
${sp.task}`, { label: sp.label, phase: 'Fix', schema: SPIKE_SCHEMA })))

const done = SPIKES.map((sp, i) => ({ label: sp.label, result: results[i] }))
if (done.some(d => !d.result)) log(`missing spike results: ${done.filter(d => !d.result).map(d => d.label).join(', ')}`)

phase('Verify')
const verify = await agent(`${COMMON}
YOUR LABEL: cost2-V (simulator prefix s2v-). You are an independent skeptic. Try to REFUTE the spikes' claims; default to refuted when
you cannot reproduce a number.
The spikes' structured results: ${JSON.stringify(done)}
Their delta patches: "${RC2}/cost2-S-delta.patch", "${RC2}/cost2-F-delta.patch", "${RC2}/cost2-P-delta.patch" (each on top of cost-K.patch);
their notes: "${RC2}/cost2-*.md".
1. In your own worktree apply cost-K.patch, then each delta patch whose outcome is fixed or open-with-a-partial-fix. Resolve conflicts
   minimally and say how; if two fixes interact (one changes another's numbers), measure each alone and combined.
2. Re-measure A9 per 13.12 yourself on the combined build: (a); (b); (b') against NT, paired interleaved NT / N / off / base / combined,
   >= 8 reps per config and lane at load < 30, sign test + pooled median and p95, for the median, normal p95, fast p95, and the start
   frame at a 1 s and a >= 3 s pull; Release on 27.0 p and 17.5; (c) >= 20 pulls per config on 27.0 p; (d) and (e) once per lane.
3. Re-measure every row a fix could break: A1 (12 sizes, holds, bursts, checker), A2 (vs plain engine-off), A3 (17.5, 27.0 p, 27.0 f seam
   rows and fling-hold), A4, A5 amended, A6, A7 (rows and 17.5 flicks with a field and a label), A8, and the appear frame vs native.
4. Write section "14. Cost round 2 (d76-cost2, 2026-11-08)" at the end of "${R}/d76-magnified.md": verdicts per claim, the A9 table per
   lane, regressions, the recipe to fold into section 4 and into the library (with the branch mapping), section 5 rule-text deltas listed
   separately and exactly (they go to the user), section 7 criteria changes listed separately, the real 15.0 / 16.0 checks, pre-existing
   findings classed ztron / native / harness, and new risks.
Timebox about 5 hours of measured work.`, { label: 'cost2-V', phase: 'Verify', schema: VERIFY_SCHEMA })

return { spikes: done, verify }
