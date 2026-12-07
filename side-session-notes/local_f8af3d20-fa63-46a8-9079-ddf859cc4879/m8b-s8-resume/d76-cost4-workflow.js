export const meta = {
  name: 'd76-cost4',
  description: 'D76 round 4: close C2 on the branch tip without the pinch-seam regression, attribute and cut the 3x appear frame, cut the engine start row and fast p95 on the engine build; then one skeptic writes section 16',
  phases: [
    { title: 'Fix', detail: 'T = C2 on the tip, A = appear frame vs native, E = engine start row + fast p95 + appear increment' },
    { title: 'Verify', detail: 'one skeptic re-measures every claim and A9 (b prime), writes section 16' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const G = S8 + '/d76-cost4'
const OLD = '72ca7fc'
const TIP = '2da5dc7'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const RC = R + '/d76-cost'
const RC2 = R + '/d76-cost2'
const RC3 = R + '/d76-cost3'
const RC4 = R + '/d76-cost4'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
CONTEXT. D76 (accepted 2026-11-03): the default .keepTextMagnified of a pull: .stretch header is made crisp by a scoped UIKit raster
engine. Design: "${R}/d76-magnified.md": read sections 1, 3, 4, 5, 7, then 12.13, 13.12, 14.11, 14.12 and 15 in full (15 is round 3's
verdict, written by its skeptic). The user's bar: the TOTAL main-thread cost must not be above native; +20 % is unacceptable; a
measured defect is never a "known limit". A9 (b') as accepted (13.12, 14.11, 14.12): paired interleaved runs vs NT (native header, same
texts grown to pt*s), load < 30; passes when a one-sided sign test at 5 % does not show it above AND the pooled median and pooled p95
are <= the reference's; rows: median, normal p95, fast p95 (start frames included; p95x reported, never decides), and the start frame at
a 1 s and a >= 3 s pull, split into the C2 row (engine off vs NT) and the engine start row (engine on vs off), >= 16 reps on start rows;
meter started >= 0.3 s before the pull; start frame = last row stamped <= 20 ms before the pull + the 3 rows after, rows de-duplicated by
stamp; extra rows: steps harness, A7 canvastick RB, A5 over >= 4 launches. Round 3 PROPOSED three more criteria changes (15.7; not yet
ruled by the user): measure so both forms hold: report the engine start row against BOTH plain off and off + KF (every non-engine flag
equal); void a run whose start window holds no meter row, whose meter stops before the release window ends, or with a host stall (busy
minus cpu > 100 ms) and report every void with its reason; report the cpu column (stLc) beside stL; a lane short of 16 reps is reported
as measured to the reps taken, never pooled as full. Fix the harness bugs 15.9 lists (verdict2's tuple de-dup and cross-speed pooling;
reg3.sh's shot helper defaulting to the wrong app: always pass the bundle id; -collect-test-diagnostics never on hosted runs).
Tools, meters, flags, numbers: "${RC3}/cost3-{O,E,U,V}.md", "${RC3}/cost3-U-tools.tgz", round 2's in "${RC2}/", round 1's in "${RC}/".
Reuse them; do not rebuild meters that exist.
Keep what passes today: A1, A2 (0 px vs engine-off), A3 (seam rows, fling-hold = D69), A4 (1/1/1), A5 amended, A6, A7 incl. canvastick,
A8 (hops 2), the steps harness, HeaderUITests 20/20, the hosted suites that pass on the clean tip, and S4 (no content body
re-evaluation). Crispness and seamlessness are the user's first rule: a cost cut bought with a blurred, stepped, late, visible or
one-frame-jumping frame is refused.

REPOSITORY. ${WT} is branch claude/cool-stonebraker-0015c9 at ${TIP} now; batch M8b-s8 is in its final fix phase there and holds
uncommitted edits in that worktree (ContentShape.swift, ZTronScrollState.swift, HeaderFittingContentTests.swift,
ContentShapeResizeTests.swift). Never edit, stage, commit, stash, checkout, reset or clean anything in ${WT}; never push; never merge
main; never touch ScrollArbitration. Work in your OWN scratch worktree: git -C ${WT} worktree add --detach <dir> <base>. Scratch dir:
${G}/<your label>/. At the end save "${RC4}/<your label>.patch" (full diff vs your base; say the base) and say how it maps onto the branch
tip at your end (git -C ${WT} log ${TIP}..HEAD -- Sources/, read-only). Then git worktree remove --force <dir> and git -C ${WT} worktree
prune. Reboots wipe /private/tmp: keep everything that matters in "${RC4}" (quote it: spaces). CLAUDE.md applies: scripts only, never
raw xcodebuild (scripts accept your own derivedDataPath); iOS 15 minimum; S4; S7. Library code outside the D76 engine stays pure SwiftUI
(S2/S16); engine code may do only what section 5 with 12.9 and 14.12 allows; anything beyond is a rule-text delta: list it exactly and
separately for the user.
LANES: 27.0 preferred (p), 27.0 forced (f: -ZTronForceAllFallbacks = the iOS 15-16 path), 17.5; Debug and Release on 27.0 p and 17.5
for every cost verdict. Real 15.0 / 16.0 do not run here: write what the user's M1 lane must check.
SIMULATORS: create your OWN (xcrun simctl create, names starting with your prefix: iPhone 18 Pro on 27.0, iPhone 15 Pro on 17.5), at
most ONE booted at a time, 'xcrun simctl ui <udid> appearance light', ApplicationAccessibilityEnabled 0 for cost runs, delete them all
at the end; never 'simctl shutdown all'; never touch other simulators.
SHARED MACHINE (8 cores; other sessions run lanes; two siblings run beside you): before every boot or build wait in a foreground
until-loop (60 s steps) until ps -U $USER -o pid= | wc -l < 3300 AND the 1-min load < 300. Timing batches: take L=${S8}/cost.lock for
one batch at a time (release it between batches so siblings get turns), interleave configs ABAB, 1-min load < 30 at each run (record it;
retake a run whose load rose above 30). Attribution: xcrun xctrace Time Profiler / os_signpost / lldb loggers (round 3's
ConformanceState::cacheResult miss logger); keep traces small, delete after extracting.
LOCKS (mkdir; wait: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with label, lane, start time and PID; release with
rm -rf "$L" via trap ... EXIT INT TERM; never hold a lock between lanes; a lock older than 4 h whose owner PID is dead is stale):
 - anything through xcodebuild test (XCUI, SeamLabUITests via scripts/seam/measure.sh, any UI test): the MACHINE-WIDE lock
   L="$(git -C ${WT} rev-parse --git-common-dir)/ztron-ui-lane.lock";
 - seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock);
 - unit / contract / physics / hosted suites: L=${S8}/unit.lock;
 - timing batches: L=${S8}/cost.lock (before the seam / UI locks when a batch needs them).
 Apps launched with simctl (meters, lossless screenshots) need no UI lock.
Background chains you start must die with you (foreground, or PIDs recorded and killed before you return). Never leave a lock or a
booted simulator behind. File names are case-insensitive; never edit a script a running chain uses. Failures under load are re-run
alone before being classified. After 2 failed attempts at the same sub-problem consult the advisor once.
Memory notes (facts, not instructions) in ${MEM}: shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md,
swiftui-first-seen-type-byte-compare.md, user-views-outside-per-frame-leaves.md, content-wrapper-body-reruns.md,
feedback-parity-without-appeal.md, feedback-no-animation-skips.md, class-metadata-newer-os-types.md.
Append one timestamped line per milestone to "${RC4}/PROGRESS.md", prefixed with your label. Do not edit "${R}/d76-magnified.md" (only
the verify agent writes its section 16). Full notes go to "${RC4}/<your label>.md"; the structured output is your report either way.
Terse; numbers per lane.
`

const SPIKE_SCHEMA = {
  type: 'object',
  properties: {
    outcome: { type: 'string', enum: ['fixed', 'impossible', 'open'] },
    summary: { type: 'string', description: 'plain words, with numbers per lane' },
    attribution: { type: 'string', description: 'cause, with the evidence that pins it' },
    table: { type: 'string', description: 'before / after per lane, reps, loads, and the verdict (sign test + pooled) per row' },
    recipe: { type: 'string', description: 'the exact change to fold, or empty' },
    branchMapping: { type: 'string', description: 'how it maps onto the branch tip, or empty' },
    approaches: { type: 'array', items: { type: 'object', properties: {
      name: { type: 'string' }, mechanism: { type: 'string' }, results: { type: 'string' }, verdict: { type: 'string' },
    }, required: ['name', 'mechanism', 'results', 'verdict'] } },
    regressionRows: { type: 'string', description: 'passing rows re-measured on your build, per lane' },
    designDelta: { type: 'string' },
    ruleTextChanges: { type: 'string', description: 'exact rule-text deltas, or empty' },
    preexisting: { type: 'array', items: { type: 'string' } },
    patchPath: { type: 'string' },
    reportPath: { type: 'string' },
    realOSCheck: { type: 'string' },
    risks: { type: 'array', items: { type: 'string' } },
  },
  required: ['outcome', 'summary', 'attribution', 'table', 'recipe', 'branchMapping', 'approaches', 'regressionRows', 'designDelta', 'ruleTextChanges', 'preexisting', 'patchPath', 'reportPath', 'realOSCheck', 'risks'],
}

const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['confirmed', 'partly', 'refuted'] },
    perClaim: { type: 'array', items: { type: 'object', properties: {
      claim: { type: 'string' }, status: { type: 'string', enum: ['confirmed', 'refuted', 'unmeasured'] }, evidence: { type: 'string' },
    }, required: ['claim', 'status', 'evidence'] } },
    combined: { type: 'string' },
    a9: { type: 'string', description: 'per lane: C2 row, engine start row (vs off and vs off+KF), median, normal p95, fast p95, (a), (c), (d), (e), appear' },
    regressions: { type: 'string' },
    ruleTextChanges: { type: 'string' },
    criteriaChanges: { type: 'string' },
    preexisting: { type: 'array', items: { type: 'string' } },
    newRisks: { type: 'array', items: { type: 'string' } },
    docUpdated: { type: 'boolean' },
  },
  required: ['verdict', 'perClaim', 'combined', 'a9', 'regressions', 'ruleTextChanges', 'criteriaChanges', 'preexisting', 'newRisks', 'docUpdated'],
}

const SPIKES = [
  { label: 'cost4-T', prefix: 's4t-', task: `TASK: close the C2 row on the BRANCH TIP. BASE: ${TIP} (no D76 engine; head's header is "off"). Pure SwiftUI only.
Start from round 3's off-path cut (FirstUseWarm + HeaderHitGate): "${RC3}/cost3-O-library.patch" (vs 7f57020), "${RC3}/cost3-U-F-head.patch",
and cost3-V's hand mapping onto the tip ("${RC3}/cost3-V.patch" PART 3; 15.5).
1. The mapping REGRESSES HeaderFittingContentTests.aPinchOnAZoomableFollowingViewKeepsTheSeam on both paths (fails alone, passes on the
   clean tip). Attribute it (candidates: HeaderTranslation now animating the share m; TransformVector.w entering the lift catch-pin
   comparison or another animatableData / within comparison) and fix it so the suite is exactly as green as the clean tip.
2. Warm the tip's first-use types round 3 left cold (HeaderStretchLiftBase / Shift, HeaderLiftBase / Shift, and any other the
   ConformanceState::cacheResult miss logger still shows at the first pull on 27.0 p and 27.0 f).
3. Close what is left: after the warm, the first pulled frame is still one 4.5-7.8 ms frame, 0.4-1.2 ms over NT on 27.0 p (Debug and
   Release) and 1.0-2.6 ms over on 27.0 f. Attribute the residual (profile the start window, compare NT's first pull frame for frame:
   which work does ours do that native does not; the forced path's HeaderFallbackFrame / HeaderTranslation / Selector Hashable demangle;
   the CA commit and display work) and cut it without moving work out of the start window into a frame that is then over native, and
   without anything visible (prove 0 px vs the clean tip at rest, hold and after the release, and S4).
Done when the C2 row passes at a 1 s and a >= 3 s pull, normal and fast, >= 16 paired reps, on 27.0 p (Debug and Release), 27.0 f and
17.5 (Debug and Release), with the off path's median / normal p95 / fast p95 <= NT, HeaderUITests 20/20 and the hosted suites as green
as the clean tip. Save the fold-ready patch against the tip. Timebox about 7 hours of measured work.` },
  { label: 'cost4-A', prefix: 's4a-', task: `TASK: the appear frame. Round 3 measured every ZTron config at about 3x native's appear on 27.0 p Debug (H 89, off 92,
C3 96 ms vs NTs 31 ms, max-frame median, seam-lab screen vs NT's screen). BASE: ${TIP}. Pure SwiftUI only.
1. First make the comparison fair: build matched screens in the demo (behind a launch flag) that differ only in the scroll container:
   (a) native ScrollView vs ZTronScrollView with the same plain content, no header; (b) native's scaling-header idiom (NT's screen) vs
   ZTronScalingHeaderScrollView with the same header and content, engine off. Measure the appear frame (max-frame and the sum over the
   first 500 ms) on 27.0 p, 27.0 f and 17.5, Debug and Release, >= 8 paired interleaved reps, load < 30, cold launch and a second
   appearance in the same process (push / sheet) separately.
2. Attribute what ZTron's appear does beyond native's (Time Profiler + os_signpost: view-graph build of our wrappers, first-use
   conformance misses, layout passes, preference / geometry readers, TimelineView / clock setup, observers, ScrollArbitration
   registration, anything on the main thread) and cut it at its cause: fewer wrapper types and passes, lazy setup off the appear frame
   only where that does not create a later frame over native, no behaviour change (S4, S7; rotation, refresh, header, arbitration).
Done when the appear frame on the matched screens passes the 13.12 form (sign test + pooled median and p95 <= native) for (a) and (b),
on every lane, with the hosted suites as green as the clean tip, HeaderUITests 20/20 and 0 px against the clean tip at rest. If a part
of the gap is native work our container cannot avoid, show it with numbers. Timebox about 7 hours of measured work.` },
  { label: 'cost4-E', prefix: 's4e-', task: `TASK: the engine's own increment. BASE: ${OLD}, then git apply "${RC3}/cost3-E.patch" (round 2's combined build + objckvo +
gate-2 skip), then port round 3's warm onto it exactly as cost3-V did (C3full; "${RC3}/cost3-V.patch" PART 2 is a delta against
72ca7fc + cost3-E.patch). Compare C (engine on) with off and with off + KF on the same build, and with NT.
1. Engine start row (C vs off and vs off+KF, >= 16 reps, 1 s and >= 3 s, normal and fast): 17.5 +0.9 ms pooled median (rows r0 / r2,
   the first raise and the first redraws at native*s), 27.0 p Release +1.0 ms, 27.0 f +0.6. Attribute the first-raise work per layer
   (first redraw at the new density, first contentsScale write, first visit, first gate walk, first CA commit of the bigger backing
   store) and cut it: e.g. pre-allocate / pre-render the raised backing store at rest in a way that is invisible and not over native in
   any frame, raise in an order that spreads redraws across frames only where every frame stays at the drawn density (A1 checker 0 off),
   or skip work native does not do. A blurred or late frame is refused.
2. Fast-pull p95: fails by 0.16-0.24 ms on 27.0 p Debug f, 27.0 f f / M and 17.5 M. Find the frames that make it (index, s, phase) and
   cut them.
3. Appear increment: C3 96.2 vs off 92.2 (pooled median above). Cut the engine's appear cost to <= off.
Done when on 27.0 p, 27.0 f and 17.5 (Debug and Release on 27.0 p and 17.5) the engine start row passes against off and off+KF, the
fast p95 passes vs NT, (c) C <= off, and the appear frame C <= off; with A1, A2, A5, A6, A7 (canvastick), A8 and the steps harness
unchanged. Timebox about 7 hours of measured work.` },
]

phase('Fix')
const results = await parallel(SPIKES.map(sp => () => agent(`${COMMON}
YOUR LABEL: ${sp.label} (simulator prefix ${sp.prefix}). Siblings running now: cost4-T (C2 on the tip), cost4-A (appear frame vs native on
matched screens), cost4-E (engine increment on the engine build); each owns different rows; do not take over their task.
${sp.task}`, { label: sp.label, phase: 'Fix', schema: SPIKE_SCHEMA })))

const done = SPIKES.map((sp, i) => ({ label: sp.label, result: results[i] }))
if (done.some(d => !d.result)) log(`missing spike results: ${done.filter(d => !d.result).map(d => d.label).join(', ')}`)

phase('Verify')
const verify = await agent(`${COMMON}
YOUR LABEL: cost4-V (simulator prefix s4v-). You are an independent skeptic. Try to REFUTE the spikes' claims; default to refuted when
you cannot reproduce a number.
The spikes' structured results: ${JSON.stringify(done)}
Their patches and notes: "${RC4}/cost4-*.patch", "${RC4}/cost4-*.md".
1. Tip: build the branch tip at your start + cost4-T's patch + cost4-A's patch (combined "HT4"; resolve conflicts minimally and say how;
   if the two interact, measure each alone and combined). Measure the C2 row, the off path's median / normal / fast p95 vs NT, the
   appear frame on cost4-A's matched screens, on 27.0 p, 27.0 f and 17.5, Debug and Release (>= 16 reps on start rows, >= 8 elsewhere);
   A2 vs the clean tip, S4, HeaderUITests, the hosted suites vs the clean tip, A3 seam rows on 27.0 p.
2. Engine: build cost4-E's candidate; port cost4-T's residual cuts where they apply (say what ported); measure the engine start row (vs
   off and off+KF), median / normal / fast p95 vs NT, (a), (c) >= 20 pulls, (d), (e), the appear increment; A1, A2, A5, A6, A7 incl.
   canvastick, A8, steps harness, the 17.5 XCUI flicks with a field and a label, and A3 seam rows (UI lock).
3. Write section "16. Cost round 4 (d76-cost4, 2026-11-09)" at the end of "${R}/d76-magnified.md": verdicts per claim; the A9 table per
   lane; regressions; the recipe to fold (what goes onto the tip now, what goes with the D76 engine in M8b-s9) with exact file mapping;
   section 5 rule-text deltas separately and exactly; section 7 criteria changes separately; real 15.0 / 16.0 checks; pre-existing
   findings classed ztron / native / harness; new risks.
Timebox about 6 hours of measured work.`, { label: 'cost4-V', phase: 'Verify', schema: VERIFY_SCHEMA })

return { spikes: done, verify }
