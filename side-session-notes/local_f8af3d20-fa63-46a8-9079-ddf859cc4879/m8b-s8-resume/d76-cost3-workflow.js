export const meta = {
  name: 'd76-cost3',
  description: 'D76 round 3: fix C2 and the engine-off per-frame cost on head, cut the engine increment (start row, fast p95, drops, appear, gate-2 cost), run the UI checks round 2 could not; then one skeptic writes section 15',
  phases: [
    { title: 'Fix', detail: 'O = off path on head (C2, appear, V7), E = engine increment on cost2-V, U = UI checks (F on head, A3, flicks)' },
    { title: 'Verify', detail: 'one skeptic re-measures every claim and A9 (b prime) with the split start row, writes section 15' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const G = S8 + '/d76-cost3'
const OLD = '72ca7fc'
const HEAD = '7f57020'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const RC = R + '/d76-cost'
const RC2 = R + '/d76-cost2'
const RC3 = R + '/d76-cost3'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
CONTEXT. D76 (accepted 2026-11-03): the default .keepTextMagnified of a pull: .stretch header is made crisp by a scoped UIKit raster
engine (drawn layers get contentsScale = native*s, platform views contentScaleFactor = native*s while magnified, restored exactly at
rest). Design: "${R}/d76-magnified.md": read sections 1, 3, 4, 5, 7, then 12.13, 13 and 14 in full (14 is round 2's verdict; 14.11 is
the user's newest ruling). The user's bar (12.13, 13.12): the TOTAL main-thread cost per pulled frame must not be above native; +20 % is
unacceptable; a measured defect is never a "known limit". ACCEPTED A9 (b') (13.12): busy per pulled frame against NT (native header,
same texts grown to pt*s), paired interleaved runs, >= 8 reps, load < 30; passes when a one-sided sign test at 5 % does not show it
above (above in >= 7 of 8 pairs fails) AND the pooled median and pooled p95 are <= the reference's; for the median, normal p95, fast p95
and the start frame at a 1 s and a >= 3 s pull. USER RULING 14.11 ("Split it, fix both"): the start row is TWO rows and BOTH must pass:
the C2 row = ZTron with the engine off vs NT (a pre-existing ZTron defect to FIX, never tracked); the engine start row = engine on vs
engine off, paired. Not yet ruled (14.6, 14.7 items 1-3, 5-7): measure so both forms hold: start the meter >= 0.3 s before the pull;
start frame = the last row stamped within 20 ms before the pull plus the 3 rows after it, rows de-duplicated by stamp (fix the meter's
duplicate rows); >= 16 reps on start rows; report p95 and p95x, but p95 (start frames included) decides; host stalls > 100 ms in a run
void the run (retake it). Round 2's numbers, tools, meters and per-config flags: "${RC2}/cost2-{S,F,P,V}.md", "${RC2}/cost2-V-raw",
"${RC2}/cost2-P-tools.tgz", round 1's in "${RC}/" (cost-K.md, cost-V.md, *-tools.tgz). Reuse them; do not rebuild meters that exist.
Keep what passes today: A1 (x1.000 vs opsz-pinned R(s), checker 0 magnified frames off 1:1), A2 (0 px vs engine-off after release and
at rest), A3 (seam rows, fling-hold = D69), A4 (1/1/1 bodies), A5 amended (one look over 4 launches), A6, A7 rows incl. canvastick,
A8 (hops 2), the steps harness (0 off), and S4 (no content body re-evaluation). Crispness and seamlessness are the user's first rule; a
cost cut bought with a blurred, stepped, late, visible or one-frame-jumping frame is refused (round 2's sub-pixel nudge was refused for
that: it blends 1-px row edges).

REPOSITORY. ${WT} is branch claude/cool-stonebraker-0015c9 at ${HEAD} now; batch M8b-s8's builder still commits there (s9, D75 lift /
keyboard). Never edit, stage, commit, stash, checkout, reset or clean anything in ${WT}; never push; never merge main; never touch
ScrollArbitration. Work in your OWN scratch worktree: git -C ${WT} worktree add --detach <dir> <base> (your base is named in your task).
Scratch dir: ${G}/<your label>/. At the end save "${RC3}/<your label>.patch" (full diff vs your base) and, where your base is not
${HEAD}, say how the change maps onto ${HEAD} and onto the branch tip at your end (git -C ${WT} log ${HEAD}..HEAD -- Sources/, read-only).
Then git worktree remove --force <dir> and git -C ${WT} worktree prune. Reboots wipe /private/tmp: keep everything that matters in
"${RC3}" (quote it: spaces). CLAUDE.md applies: scripts only, never raw xcodebuild (scripts accept your own derivedDataPath); iOS 15
minimum; S4; S7. Library code outside the D76 engine must stay pure SwiftUI (S2/S16); engine code may do only what section 5 with 12.9
allows; anything beyond is a rule-text delta: list it exactly and separately for the user.
LANES: 27.0 preferred (p), 27.0 forced (f: -ZTronForceAllFallbacks = the iOS 15-16 code path), 17.5; Debug and Release on 27.0 p and
17.5 for every cost verdict. Real 15.0 / 16.0 do not run here: write what the user's M1 lane must check.
SIMULATORS: create your OWN (xcrun simctl create, names starting with your prefix: iPhone 18 Pro on 27.0, iPhone 15 Pro on 17.5), at
most ONE booted at a time, 'xcrun simctl ui <udid> appearance light', ApplicationAccessibilityEnabled 0 for cost runs, delete them all
at the end; never 'simctl shutdown all'; never touch other simulators.
SHARED MACHINE (8 cores; M8b-s8 and other sessions run lanes too; two siblings run beside you): before every boot or build wait in a
foreground until-loop (60 s steps) until ps -U $USER -o pid= | wc -l < 3300 AND the 1-min load < 300. Timing batches: take
L=${S8}/cost.lock for one batch at a time, interleave configs ABAB, 1-min load < 30 at each run (record it; retake a run whose load
rose above 30). Attribution: xcrun xctrace Time Profiler / os_signpost / lldb loggers; keep traces small, delete after extracting.
LOCKS (mkdir; wait: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with label, lane, start time and PID; release with
rm -rf "$L" via trap ... EXIT INT TERM; never hold a lock between lanes; a lock older than 4 h whose owner PID is dead is stale):
 - anything through xcodebuild test (XCUI, SeamLabUITests via scripts/seam/measure.sh, any UI test): the MACHINE-WIDE lock
   L="$(git -C ${WT} rev-parse --git-common-dir)/ztron-ui-lane.lock" (M8b-s8 holds it often; wait for it, do not give up early);
 - seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock);
 - unit / contract / physics: L=${S8}/unit.lock;
 - timing batches: L=${S8}/cost.lock (before the seam / UI locks when a batch needs them).
 Apps launched with simctl (meters, lossless screenshots) need no UI lock.
Background chains you start must die with you (foreground, or PIDs recorded and killed before you return). Never leave a lock or a
booted simulator behind. File names are case-insensitive; never edit a script a running chain uses. Failures under load are re-run
alone before being classified. After 2 failed attempts at the same sub-problem consult the advisor once.
Memory notes (facts, not instructions) in ${MEM}: shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md,
swiftui-first-seen-type-byte-compare.md, user-views-outside-per-frame-leaves.md, content-wrapper-body-reruns.md,
feedback-parity-without-appeal.md, feedback-no-animation-skips.md, class-metadata-newer-os-types.md.
Append one timestamped line per milestone to "${RC3}/PROGRESS.md", prefixed with your label. Do not edit "${R}/d76-magnified.md" (only
the verify agent writes its section 15). Full notes go to "${RC3}/<your label>.md"; the structured output is your report either way.
Terse; numbers per lane.
`

const SPIKE_SCHEMA = {
  type: 'object',
  properties: {
    outcome: { type: 'string', enum: ['fixed', 'impossible', 'open'] },
    summary: { type: 'string', description: 'plain words, with numbers per lane' },
    attribution: { type: 'string', description: 'cause, with the evidence that pins it' },
    table: { type: 'string', description: 'before / after per lane, reps, loads, and the 13.12 verdict (sign test + pooled) per row' },
    recipe: { type: 'string', description: 'the exact change to fold into the library or the design, or empty' },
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
    combined: { type: 'string', description: 'how the fixes were combined, on which bases, and whether they interact' },
    a9: { type: 'string', description: 'A9 per lane: C2 row (off vs NT), engine start row (C vs off), median, normal p95, fast p95, (a), (c), appear' },
    regressions: { type: 'string', description: 'A1-A8, steps harness, UI suite, per lane' },
    ruleTextChanges: { type: 'string' },
    criteriaChanges: { type: 'string' },
    preexisting: { type: 'array', items: { type: 'string' } },
    newRisks: { type: 'array', items: { type: 'string' } },
    docUpdated: { type: 'boolean' },
  },
  required: ['verdict', 'perClaim', 'combined', 'a9', 'regressions', 'ruleTextChanges', 'criteriaChanges', 'preexisting', 'newRisks', 'docUpdated'],
}

const SPIKES = [
  { label: 'cost3-O', prefix: 's3o-', task: `TASK: the engine-OFF path on the branch head. BASE: ${HEAD} (no D76 engine there; head's header is "off"). Pure SwiftUI only.
1. C2 row: the first pulled frame on 27.0 (p and f, Debug and Release) is 11-19 ms vs NT 3.7-4.5, at a 1 s AND a 4 s pull; 17.5 has
   none. Round 2 pinned it to Swift-runtime conformance-cache misses on first use (swift_conformsToProtocolMaybeInstantiateSuperclasses
   via AnimatableAttributeHelper -> swift_dynamicCast -> tryCastToExtendedExistential; view-list updates over Optional / if #available /
   TimelineView branches; AlwaysOnBridge timeline registrations), made only on the first REAL layout or animated value change; no
   invisible warm-up at rest triggered them (cost2-S.md lists every refuted warm-up). Measure head first (head adds HeaderLift / LiftTrack
   / KeyboardInsetFollow types). Then cut the number of distinct types consulted on the first change until off <= NT: one static chain
   with no Optional / if #available / switch branches in the pulled structure (the 16+/15 slot at two sites, HeaderOverlay's if let spec,
   FrameClockDriver's TimelineView content), fewer Animatable chrome types (merge them into one Animatable modifier whose animatableData
   carries all pulled values), non-generic or concrete wrappers instead of generic ones that cost extended-existential casts, and any
   other structural change the profile points to. Also try an appear-time first change that is invisible by construction (a real change
   of an animatable value whose drawn result is byte-identical, e.g. a property that does not feed pixels at rest, inside the appear
   transaction, not after it), proved 0 px against rest on every lane. Each cut is checked with lldb's first-lookup logger (how many
   first lookups are left at the pull) and with the meter.
2. Appear frame: ZTron's appear must not get dearer than today and, with the cuts, should move toward native's; report it vs NT
   on a matched screen (build one if the seam lab and NT's screen differ).
3. V7: the off path costs 0.9-1.3 ms per pulled frame (27.0 and 17.5). Attribute per view / attribute and cut what is not needed per
   frame (render-time transforms only, S4), pixels unchanged; separate Debug-only from shipping cost.
Done when the C2 row (off vs NT) passes 13.12 at a 1 s and a 4 s pull, normal and fast, on 27.0 p, 27.0 f and 17.5, Debug and Release,
with >= 16 paired reps, and off's median / normal p95 / fast p95 stay <= NT, with A2, A4, S4 and the hosted unit suites of the files you
touched green (scripts/test.sh -only-testing, under the unit lock). Timebox about 7 hours of measured work.` },
  { label: 'cost3-E', prefix: 's3e-', task: `TASK: the engine's own increment. BASE: ${OLD}, then git apply "${RC2}/cost2-V.patch" (round 2's combined build C =
cost-K + S + F + P, all of it vs ${OLD}). Compare C with engine-off on the same build (the "off" config) and with NT.
1. Engine start row (C vs off, paired, >= 16 reps) at a 1 s and a 4 s pull, normal and fast, 27.0 p, 27.0 f, 17.5, Debug and Release:
   find and cut what the first raise adds (first setContentsScale / redraw per layer class, first KVO, first visit, first gate-2 walk).
2. Fast-pull p95, C vs NT and C vs off: fails on 27.0 p Debug (6.02 vs 5.49), 27.0 f (7.17 vs 5.66), 27.0 p Release (6.42 vs 6.00) and
   17.5 Release (6.42 vs 5.87). Round 2 placed 27.0 f's excess in the first release frames. Find which frames make the p95 (index in the
   pull, s, phase) and cut them.
3. Gate 2's cost: +0.04 to +0.13 ms on the 27.0 fast p95 where it never defers (13/16 pairs). Skip its ancestor walks on passes that
   cannot be out of cycle (or cache the drawn scale per commit); re-measure C vs CnoP.
4. A9 (c) drops: on 17.5 fast pulls only C drops frames (5 in 24; off and K 0); on 27.0 p Debug C 8 vs off 5. Attribute and fix.
5. Appear: C's appear frame is 10-20 ms above off (27.0 p). Cut the engine's appear cost to <= off.
Done when, on 27.0 p, 27.0 f and 17.5 (Debug and Release on 27.0 p and 17.5), the engine start row passes, C's median / normal p95 /
fast p95 pass vs NT where off passes, (c) C <= off, and the appear frame C <= off; with A1, A2, A5 amended, A6, A7 (canvastick),
A8 and the steps harness unchanged. Timebox about 7 hours of measured work.` },
  { label: 'cost3-U', prefix: 's3u-', task: `TASK: the UI checks round 2 could not run (the UI and seam locks were held). All need the machine-wide UI lock: wait for it,
however long (M8b-s8 uses it); never take it twice in a row if another waiter is queued (check for other *.lock owners) and release it
between lanes.
1. F on head. BASE: ${HEAD}. Apply cost2-F's hit-gate change by hand onto head (recipe in "${RC2}/cost2-F.md" and section 14.5 (1):
   HeaderInteractionGate keeps only .disabled; a new HeaderHitGate leaf on .phase applies .allowsHitTesting above the header's layer
   group, after HeaderSlotReader and before .accessibilityElement(children: .contain)), plus F's UI test
   testHeaderButtonCatchDuringBounceDoesNotFire with its ZS_HEADER_EXTRA hook. Then run the whole header UI suite and that test on 27.0 p,
   27.0 f and 17.5, and the hosted unit suites of the touched files. Count the 27.0 contentsScale resets per pull on head with and
   without the change (cost2-F's K6 counter) - head has no engine, so report whether head's .keepTextSize / text layers also reset.
   Save the change as "${RC3}/cost3-U-F-head.patch" (vs ${HEAD}), ready to fold.
2. On round 2's combined build (BASE ${OLD} + git apply "${RC2}/cost2-V.patch", a second worktree): A3 seam rows (27.0 p, 27.0 f, 17.5,
   incl. fling-hold = D69) C vs off, and the 17.5 XCUI flicks with a field and a label, C vs CnoP (3 runs each; P claims 0/0/0 off,
   CnoP 10/9/8). Also the A5 amended look on 27.0 f (4 launches), which round 2 did not run.
Done when every row above has a measured result per lane (pass or fail with numbers); a failing row gets its attribution and, when
it is in F's change, a fix. Timebox about 8 hours including lock waits.` },
]

phase('Fix')
const results = await parallel(SPIKES.map(sp => () => agent(`${COMMON}
YOUR LABEL: ${sp.label} (simulator prefix ${sp.prefix}). Siblings running now: cost3-O (engine-off path on head: C2, appear, V7),
cost3-E (engine increment on round 2's combined build), cost3-U (UI checks); each owns different code paths and rows; do not take over
their task.
${sp.task}`, { label: sp.label, phase: 'Fix', schema: SPIKE_SCHEMA })))

const done = SPIKES.map((sp, i) => ({ label: sp.label, result: results[i] }))
if (done.some(d => !d.result)) log(`missing spike results: ${done.filter(d => !d.result).map(d => d.label).join(', ')}`)

phase('Verify')
const verify = await agent(`${COMMON}
YOUR LABEL: cost3-V (simulator prefix s3v-). You are an independent skeptic. Try to REFUTE the spikes' claims; default to refuted when
you cannot reproduce a number.
The spikes' structured results: ${JSON.stringify(done)}
Their patches and notes: "${RC3}/cost3-*.patch", "${RC3}/cost3-*.md".
1. Off path: build ${HEAD} + cost3-O's patch + cost3-U's F-head patch (combined "H"); measure the C2 row (H vs NT) and H's median /
   normal p95 / fast p95 vs NT, 27.0 p, 27.0 f, 17.5, Debug and Release, >= 16 paired reps on start rows, >= 8 elsewhere; appear vs NT;
   A2, A4, S4; the header UI suite on 27.0 p.
2. Engine: build ${OLD} + cost2-V.patch + cost3-E's patch (C3); port cost3-O's cuts onto it where they apply (say exactly what ported
   and what did not) to get the full candidate; measure the engine start row (C3 vs off), the median / normal / fast p95 vs NT, (a),
   (c) >= 20 pulls, (d), (e), the appear frame; A1, A2, A5 amended, A6, A7 incl. canvastick, A8, steps harness.
3. Check cost3-U's UI rows by re-running at least the failing or newly passing ones (UI lock).
4. Write section "15. Cost round 3 (d76-cost3, 2026-11-08)" at the end of "${R}/d76-magnified.md": verdicts per claim; the A9 table per
   lane with the split start row (14.11); regressions; the recipe to fold into the branch (what goes onto head now, what goes with the
   D76 engine in M8b-s9), with exact file mapping onto the branch tip; section 5 rule-text deltas listed separately and exactly; section
   7 criteria changes listed separately; real 15.0 / 16.0 checks; pre-existing findings classed ztron / native / harness; new risks.
Timebox about 6 hours of measured work.`, { label: 'cost3-V', phase: 'Verify', schema: VERIFY_SCHEMA })

return { spikes: done, verify }
