export const meta = {
  name: 'd76-cost5',
  description: 'D76 round 5: land the accepted D11 narrowing and cut the first pulled frame by design on the tip, fix and extend the appear cuts, cut the engine start row / fast p95 / appear increment without the rejected privwarm bounds write; then one skeptic writes section 17',
  phases: [
    { title: 'Fix', detail: 'C = D11 narrowing + first pulled frame on the tip, A = appear frame, E = engine increment' },
    { title: 'Verify', detail: 'one skeptic re-measures every claim and A9 (b prime) under the 16.11 criteria, writes section 17' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const G = S8 + '/d76-cost5'
const OLD = '72ca7fc'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const RC3 = R + '/d76-cost3'
const RC4 = R + '/d76-cost4'
const RC5 = R + '/d76-cost5'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
CONTEXT. D76 (accepted 2026-11-03): the default .keepTextMagnified of a pull: .stretch header is made crisp by a scoped UIKit raster
engine. Design: "${R}/d76-magnified.md": read sections 1, 3, 4, 5, 7, then 12.13, 13.12, 14.11, 14.12, 15.11 and 16 in full (16 is
round 4's verdict; 16.11 is the user's latest ruling). The user's bar: the TOTAL main-thread cost per frame must not be above native;
+20 % is unacceptable; a measured defect is never a "known limit".
A9 (b') as accepted (13.12, 14.11, 14.12, 15.11, 16.11): paired interleaved runs vs NT (native header, same texts grown to pt*s), load
< 30; a row passes when a one-sided sign test at 5 % does not show it above AND the pooled median and pooled p95 are <= the reference's;
rows: median, normal p95, fast p95 (start frames included; p95x reported, never decides), and the start frame at a 1 s and a >= 3 s
pull (speeds n, f, L, M), split into the C2 row (engine off vs NT) and the engine start row (engine on vs off + KF, every non-engine
flag equal; plain off reported). Start rows: >= 16 reps, decided on TWO independent 16-rep batches, each interleaved with its
reference, passing only when both pass (16.11). Meter started >= 0.3 s before the pull; start frame = last row stamped <= 20 ms before
the pull + the 3 rows after, de-duplicated by stamp; stLc (cpu) reported, never decides. Voids, each reported with its reason: no meter
row in the start window; meter stopped before the release window ends; a row in the start or release window with busy - cpu > 20 ms
and busy > 3x cpu (16.11; supersedes the 100 ms bar). A lane short of 16 reps is reported as measured to the reps taken, never as full.
(d) must be measured on the shipped path; an unmeasurable row is never a pass. Extra rows: steps harness, A7 canvastick RB, A5 over >= 4
launches.
Tools, meters, flags, numbers: round 4 in "${RC4}/" (cost4-{T,A,E,V}.md; harness in cost4-V-data.tgz bin/: vv4.py, costrun.sh,
lane.sh, a2.sh, shot.sh ...; cost4-T-data.tgz), round 3 in "${RC3}/". Reuse them; do not rebuild meters that exist. Fix the harness
bugs 16.9 lists (vv4.py's [FULL] label at MIN = 8; zsh 'set -- $r' does not split: run loops under bash; A2's home-indicator band:
mask it or compare like launches).
Keep what passes today: A1, A2 (0 px vs the reference), A3 (seam rows, fling-hold = D69), A4 (1/1/1), A5 amended, A6, A7 incl.
canvastick, A8 (hops 2), the steps harness, HeaderUITests 20/20, the hosted suites that pass on the clean tip (known failures on the
tip: aRuntimeOverflowChangeFollowsTheSameSequence, aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent,
anAnimatedWidthChangeAtHalfCoverKeepsTheParallax passes alone), and S4 (no content body re-evaluation). Crispness and seamlessness are
the user's first rule: a cost cut bought with a blurred, stepped, late, visible or one-frame-jumping frame is refused. Never fix one
native behaviour by losing another. Moving work to a later frame only to lower a maximum is refused unless every frame stays <= native
and nothing is late (a cancel one frame late is refused, 16.10).

THE USER'S RULING 16.11 (binding):
1. D11 '.disabled' narrows to isDragging, as a FIX (not an option): ContentInteractionGate and HeaderInteractionGate apply .disabled
   only while a drag is recognized; hit-testing (ContentHitGate, HeaderHitGate) keeps (decelerating || animating) && !isTracking ||
   isDragging. Controls do not take the disabled state during a deceleration or an app animation; a press that began before an
   app-animated scroll is not cancelled; a catch never reaches a Button; a recognized drag cancels the press under the finger.
2. privwarm's 'bounds' write on its private layer is REJECTED: sections 5.2 and 5.3 stay as written. privwarm ships only without it
   (re-measured) or is dropped.
3. The 16.7 criteria are adopted (above).

COMMON BASE "HT5" for the tip-line work = the branch tip at your start (read-only: git -C ${WT} rev-parse claude/cool-stonebraker-0015c9;
fa4278b at launch; batch M8b-s8 may commit more) + "${RC4}/cost4-T.patch" (base 2da5dc7; applies clean on fa4278b) + the D11 narrowing
(the two .disabled conditions -> isDragging; "${RC4}/cost4-V.patch" Part 3 shows it as a measurement variant against 8677faf: re-make it
by hand on HT5, identically in every agent). Say the exact tip SHA you used.

REPOSITORY. ${WT} is branch claude/cool-stonebraker-0015c9; batch M8b-s8 runs there and holds uncommitted edits in that worktree.
Never edit, stage, commit, stash, checkout, reset or clean anything in ${WT}; never push; never merge main; never touch
ScrollArbitration. Work in your OWN scratch worktree: git -C ${WT} worktree add --detach <dir> <base>. Scratch dir: ${G}/<your label>/.
At the end save "${RC5}/<your label>.patch" (full diff vs your base; say the base) and say how it maps onto the branch tip at your end
(git -C ${WT} log <tip you used>..claude/cool-stonebraker-0015c9 -- Sources/, read-only). Then git worktree remove --force <dir> and
git -C ${WT} worktree prune. Reboots wipe /private/tmp: keep everything that matters in "${RC5}" (quote it: spaces). CLAUDE.md applies:
scripts only, never raw xcodebuild (scripts accept your own derivedDataPath); iOS 15 minimum; S4; S7. Library code outside the D76
engine stays pure SwiftUI (S2/S16); engine code may do only what section 5 with 12.9 and 14.12 allows; anything beyond is a rule-text
delta: list it exactly and separately for the user (the 16.6 bounds delta is already refused: do not propose it again).
LANES: 27.0 preferred (p), 27.0 forced (f: -ZTronForceAllFallbacks = the iOS 15-16 path), 17.5; Debug and Release on 27.0 p and 17.5
for every cost verdict. Round 4 lost 27.0 f to host load: measure it as early as the load allows, and report any lane you could not
measure as unmeasured, never as passing. Real 15.0 / 16.0 do not run here: write what the user's M1 lane must check.
SIMULATORS: create your OWN (xcrun simctl create, names starting with your prefix: iPhone 18 Pro on 27.0, iPhone 15 Pro on 17.5), at
most ONE booted at a time, 'xcrun simctl ui <udid> appearance light', ApplicationAccessibilityEnabled 0 for cost runs, delete them all
at the end; never 'simctl shutdown all'; never touch other simulators.
SHARED MACHINE (8 cores; other sessions run lanes; two siblings run beside you): before every boot or build wait in a foreground
until-loop (60 s steps) until ps -U $USER -o pid= | wc -l < 3300 AND the 1-min load < 300. Timing batches: take L=${S8}/cost.lock for
one batch at a time (release it between batches so siblings get turns), interleave configs ABAB rotated, 1-min load < 30 at each run
(record it; retake a run whose load rose above 30). Attribution: toggles in a diag build (round 4's ZT4_OFF approach worked when
xctrace stalled), lldb loggers, os_signpost, xctrace only when the load is low; keep traces small, delete after extracting.
LOCKS (mkdir; wait: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with label, lane, start time and PID; release with
rm -rf "$L" via trap ... EXIT INT TERM; never hold a lock between lanes; a lock older than 4 h whose owner PID is dead is stale):
 - anything through xcodebuild test (XCUI, SeamLabUITests via scripts/seam/measure.sh, any UI test): the MACHINE-WIDE lock
   L="$(git -C ${WT} rev-parse --git-common-dir)/ztron-ui-lane.lock" (another session held it all of round 4: if you cannot get it
   within your timebox, report those rows as unmeasured);
 - seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock);
 - unit / contract / physics / hosted suites: L=${S8}/unit.lock;
 - timing batches: L=${S8}/cost.lock (before the seam / UI locks when a batch needs them).
 Apps launched with simctl (meters, lossless screenshots) need no UI lock.
Background chains you start must die with you (foreground, or PIDs recorded and killed before you return). Never leave a lock or a
booted simulator behind. File names are case-insensitive; never edit a script a running chain uses. Failures under load are re-run
alone before being classified. After 2 failed attempts at the same sub-problem consult the advisor once.
Memory notes (facts, not instructions) in ${MEM}: shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md,
swiftui-first-seen-type-byte-compare.md, user-views-outside-per-frame-leaves.md, content-wrapper-body-reruns.md,
feedback-parity-without-appeal.md, feedback-no-animation-skips.md, class-metadata-newer-os-types.md, workflow-resume-cache-facts.md.
Append one timestamped line per milestone to "${RC5}/PROGRESS.md", prefixed with your label. Do not edit "${R}/d76-magnified.md" (only
the verify agent writes its section 17). Full notes go to "${RC5}/<your label>.md"; the structured output is your report either way.
Terse; numbers per lane.
`

const SPIKE_SCHEMA = {
  type: 'object',
  properties: {
    outcome: { type: 'string', enum: ['fixed', 'impossible', 'open'] },
    summary: { type: 'string', description: 'plain words, with numbers per lane' },
    attribution: { type: 'string', description: 'cause, with the evidence that pins it' },
    table: { type: 'string', description: 'before / after per lane, reps, loads, batches, voids, and the verdict (sign test + pooled) per row' },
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
    a9: { type: 'string', description: 'per lane: C2 row, engine start row (vs off+KF; plain off reported), median, normal p95, fast p95, (a), (c), (d), (e), appear' },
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
  { label: 'cost5-C', prefix: 's5c-', task: `TASK: the first pulled frame (C2 row) on the tip line, by design. BASE: HT5 (above). Pure SwiftUI only.
1. Land ruling 16.11.1 properly on HT5: the D11 narrowing plus tests that pin its semantics (hosted where possible, HeaderUITests /
   demo UI rows under the UI lock): no disabled state during a deceleration or an app-animated scroll (a control that reads
   isEnabled shows enabled); a press begun before an app-animated scroll(to:) still fires on lift; a tap that catches a deceleration
   does not fire the Button; a recognized drag cancels the press under the finger; header controls the same. Compare each with native
   ScrollView / UIScrollView on 27.0 and 17.5 where a harness exists. Update the D11 text in docs/SPEC.md only as a proposed diff in
   your notes (do not edit the spec in the repo; the orchestrator lands it).
2. With the narrowing in, F's first pulled frame is still one 4.2-4.9 ms row (r0) on 27.0 p where NT puts 2.9-3.4 ms in r0 and 4.2-4.5
   in r2 (16.3, 16.9); 17.5 Release fails too; 17.5 Debug passes. Round 4 found no lever left inside the current design (16.10.1).
   Change the design so r0 does less work: attribute every remaining r0 item with toggles (phase / observer publications at the first
   change from idle, scroll-indicator show, hit-testing flips, header lift start, refresh overlay, chrome leaves, environment writes,
   transaction / animation setup of scroll(to:), CA commit) and remove work native does not do, or do it at rest before the pull where
   that is invisible and puts no frame over native (prove the at-rest frame stays <= NT's). Re-check total start-window work stays <=
   NT's.
Done when the C2 row passes on two independent 16-rep batches at n, f, L and M on 27.0 p (Debug and Release), 17.5 (Debug and Release)
and 27.0 f, with median / normal p95 / fast p95 <= NT, A2 0 px vs HT5 except the intended D11 look change (list the screens), S4,
HeaderUITests 20/20 and the hosted suites as green as the clean tip. Timebox about 7 hours of measured work.` },
  { label: 'cost5-A', prefix: 's5a-', task: `TASK: the appear frame on the tip line. BASE: HT5 + cost4-A's cuts 1, 2 and 4 (16.5 item 2; from "${RC4}/cost4-A.patch",
library hunks only; harness from cost4-A's AppearLab / applab screens).
1. Fix cut3 (16.4, 16.5 item 3): RefreshHostSlot's front() hooks (.onAppear / .onDisappear / .onChangeCompat: pan.refresh, announce,
   holder.apply(), holder.syncReach(state:)) move onto a leaf that always exists (e.g. a zero-size Color.clear background of the slot),
   so reach-edge watchers register and pan.refresh is set on a reach-only container and on one that gains a refresher later. Add a
   hosted test for each of those two cases. RefreshIndicatorTests must be as green as the clean tip; measure cut3's appear gain.
2. Run before claiming anything: the hosted suites on 27.0 p, 27.0 f and 17.5 (vs the clean tip), HeaderUITests 20/20, and cost4-A's
   hook-order probe (-ZTronScreen applab -APKind order -APSecond 0) on 27.0 p and 27.0 f: position, limits, sizing, anchor, each once.
3. The cold appear is still 1.6-2.0x native on every lane (16.3: 27.0 p D zt 66.8 vs 39.7, zth 76.6 vs 38.5; 17.5 D 49.9 vs 30.0, 57.6
   vs 36.4; sheet second appearance fails too), and A's cuts gave no gain on 17.5. Attribute what remains (A estimated it scales with
   about 100 distinct container types: count them, find which first-use type metadata / conformance / view-graph builds dominate per
   OS, and why 17.5 did not move) and cut at the cause: fewer distinct wrapper types on the appear path, merged modifiers, lazy setup
   off the appear frame only where no later frame goes over native, no behaviour change (S4, S7, rotation, refresh, header,
   arbitration).
Done when the appear frame on the matched screens (plain and header, cold and sheet) passes the 13.12 form vs native on every lane, with
the hosted suites as green as the clean tip, HeaderUITests 20/20, the order probe exact and 0 px vs HT5 at rest. If a part of the gap
is native work our container cannot avoid, show it with numbers. Timebox about 7 hours of measured work.` },
  { label: 'cost5-E', prefix: 's5e-', task: `TASK: the engine's own increment. BASE: ${OLD} + "${RC4}/cost4-V.patch" Part 2 (= cost4-E.patch + the ContentHitGate port,
"E + port"), then port the D11 narrowing (16.11.1) onto it so off / offK / E match the tip line's semantics; say exactly what ported.
1. privwarm (16.11.2): remove its 'bounds' write and re-measure; if the warm then misses the display path it exists for, find a warm
   inside sections 5.2 / 5.3 as written, or drop privwarm and re-measure. Prove with the 5.3 scope gate that nothing outside the rules
   remains.
2. Engine start row vs off + KF fails on every lane (16.3; E 27.0 p D n 4.77 vs 4.49, 17.5 D M 6.15 vs 4.61). Attribute the first-raise
   work per layer and per row (r0..r2) and cut it: pre-raise / pre-render at rest invisibly with no frame over native, skip work native
   does not do, or spread only where every frame stays at the drawn density (A1 checker 0 off) and nothing is late.
3. Fast-pull p95 fails by 0.01-0.40 ms (27.0 p D/R f and M, 17.5 D M, 17.5 R f and M): find the frames (index, s, phase) and cut them.
4. Appear increment E vs off: +0.2..2.2 ms median, p95 tail +4.7..31.5 ms (hosting the probes). Cut it to <= off.
5. Make (d) measurable: fill the GAPC store-bytes record on the fast and tickcache paths, then measure (d).
Done when on 27.0 p, 27.0 f and 17.5 (Debug and Release on 27.0 p and 17.5) the engine start row passes vs off + KF on two independent
16-rep batches, the fast p95 passes vs NT, (c) E <= off, (d) measured and passing, the appear frame E <= off; with A1, A2, A5, A6, A7
(canvastick), A8 and the steps harness unchanged. Timebox about 7 hours of measured work.` },
]

phase('Fix')
const results = await parallel(SPIKES.map(sp => () => agent(`${COMMON}
YOUR LABEL: ${sp.label} (simulator prefix ${sp.prefix}). Siblings running now: cost5-C (D11 narrowing + first pulled frame on the tip
line), cost5-A (appear frame on the tip line), cost5-E (engine increment on the engine build); each owns different rows; do not take
over their task.
${sp.task}`, { label: sp.label, phase: 'Fix', schema: SPIKE_SCHEMA })))

const done = SPIKES.map((sp, i) => ({ label: sp.label, result: results[i] }))
if (done.some(d => !d.result)) log(`missing spike results: ${done.filter(d => !d.result).map(d => d.label).join(', ')}`)

phase('Verify')
const verify = await agent(`${COMMON}
YOUR LABEL: cost5-V (simulator prefix s5v-). You are an independent skeptic. Try to REFUTE the spikes' claims; default to refuted when
you cannot reproduce a number.
The spikes' structured results: ${JSON.stringify(done)}
Their patches and notes: "${RC5}/cost5-*.patch", "${RC5}/cost5-*.md".
1. Tip line: build the branch tip at your start + cost5-C's patch + cost5-A's patch (combined "HT6"; resolve conflicts minimally and
   say how; if the two interact, measure each alone and combined). Check ruling 16.11.1's semantics with cost5-C's tests and by hand
   against native. Measure the C2 row (two 16-rep batches), median / normal / fast p95 vs NT, the appear frame on the matched screens
   (cold and sheet), on 27.0 p, 27.0 f and 17.5, Debug and Release; A2 vs HT5 (list intended D11 look changes), S4, HeaderUITests, the
   hosted suites on 27.0 p, 27.0 f and 17.5 vs the clean tip, the order probe, A3 seam rows on 27.0 p.
2. Engine: build cost5-E's candidate; port cost5-C's r0 cuts where they apply (say what ported); run the 5.3 scope gate (no bounds
   write); measure the engine start row (vs off + KF, two batches; plain off reported), median / normal / fast p95 vs NT, (a), (c) >= 20
   pulls, (d), (e), the appear increment; A1, A2, A5, A6, A7 incl. canvastick, A8, steps harness, the 17.5 XCUI flicks with a field and
   a label, and A3 seam rows (UI lock).
3. Write section "17. Cost round 5 (d76-cost5, <date>)" at the end of "${R}/d76-magnified.md": verdicts per claim; the A9 table per
   lane; regressions; the recipe to fold (what goes onto the tip now, what goes with the D76 engine in M8b-s9) with exact file mapping
   and the proposed SPEC D11 text; section 5 rule-text deltas separately and exactly; section 7 criteria changes separately; real 15.0 /
   16.0 checks; pre-existing findings classed ztron / native / harness; new risks.
Timebox about 6 hours of measured work.`, { label: 'cost5-V', phase: 'Verify', schema: VERIFY_SCHEMA })

return { spikes: done, verify }
