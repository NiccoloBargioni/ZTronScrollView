export const meta = {
  name: 'm8b-s8-header-fixes',
  description: 'M8b-s8: D63 and D76 as withScalingHeader options (D75, D76) and fixes for items 15(b), 27, 28, 29, 31, 32, 33; designs, plan, builds, review, suites, fixes',
  phases: [
    { title: 'Design', detail: 'one designer per problem, spikes allowed' },
    { title: 'Plan', detail: 'integrate the designs into one ordered build plan' },
    { title: 'Build', detail: 'sequential builders, green commit each' },
    { title: 'Check', detail: 'correctness review + seamless hunt + full suites' },
    { title: 'Verify', detail: 'a skeptic per HIGH/MEDIUM finding' },
    { title: 'Fix', detail: 'fix + re-check, max 2 rounds' },
    { title: 'Close', detail: 'handoff M8b-s8, Orchestration, STATE' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const BASE = '09226f4'
const NOTESDIR = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b3-hold-resize-lab'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
Repository worktree: ${WT} (branch claude/cool-stonebraker-0015c9, pushed to origin by the lead only). Work only here; never merge
main, never push, never touch ScrollArbitration's public API. Base of this batch: ${BASE}. Scratch dir: ${S8} (create it; one subdir
per agent). CLAUDE.md applies: scripts only, never raw xcodebuild; iOS 15 minimum, every newer API behind if #available with a fallback
of the same API and behaviour; S4 (scrolling, zooming, refreshing, header collapse/stretch/fade never re-evaluate content bodies;
render-time transforms only); S7 (rotation keeps the visible centre); commit at every green state, commit messages end with
"Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>".
THE USER'S RULES (mission critical, 2026-11-02): every animation is seamless: no seam, no lateral misalignment, no one-frame jump, no
visual difference between the 15-16 path and 17+ ("Animations skip are not acceptable"). A jump or a 15-16 look difference is NEVER
closed as a documented limit or "accept": it is fixed. If something truly cannot be fixed in pure SwiftUI, prove it with
measurements and set blocked=true with the evidence; do not write a SPEC "Known limit". When behaviour is a matter of taste (no answer
suits every app), expose it as an API option with the recommended default (the user's D63 ruling).
Seam-lab PASS: |seam| <= 1 pt, lateral <= 1 pt, no 60 Hz step >= 0.5 of the change; a refresh indicator drawn 0 frames over the
content (translucent counts).
LANES: 27.0 preferred, 17.5, and 27.0 forced (-ZTronForceAllFallbacks: the iOS 15-16 path; real 15/16 runtimes do not run on this
host; the user's M1 Mac will confirm 15.0/16.0 later, so write down per fix what a real-15/16 check should look at). Create your OWN
simulators (simctl create: iPhone 18 Pro on iOS 27.0, iPhone 15 Pro on iOS 17.5), your own derivedDataPath under ${S8}, delete both
at the end; never 'simctl shutdown all'; stagger lane starts; run long commands in the background and wait with foreground
until-loops; the post-run diagnostics step of a test run can take 10 minutes; check 'uptime' and treat recordings or UI runs made at
load > ~300 as suspect (re-run them).
LOCKS (mkdir; wait with: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with your label, lane, start time; release
with rm -rf "$L" via trap ... EXIT INT TERM even on failure; never hold a lock between lanes):
 - Demo UI suites and anything that runs the demo through xcodebuild test (scripts/test-demo-ui.sh, SeamLabUITests via
   scripts/seam/measure.sh, even a single-test rerun): MACHINE-WIDE lock (user rule) L="$(git -C ${WT} rev-parse
   --git-common-dir)/ztron-ui-lane.lock". Other sessions wait on it. Stale only if older than 4 h AND no xcodebuild of its
   derivedDataPath runs.
 - Unit / contract / physics runs (scripts/test.sh, test-arbitration.sh, test-physics.sh): one at a time in this session: L=${S8}/unit.lock
 - Seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock).
Failures under load (launch failures, 'Timed out', "'Reset' not found", Mach error -308) are re-run alone, under the lock, before
being classified.
SEAM LAB: ${WT}/scripts/seam (measure.sh, analyze.py, holdgap.py, probe.py, insetgap.py, spinner.py, probeover.py, table.py,
montage.py); recipes: docs/progress/M8b-s7.md and M8b-s6.md (seam-lab sections), "${R}/api-notes-M8b-s7-builders.md" (the M8b-s7 builders'
recipes; their wrapper scripts are gone, rebuild what you need from the notes), ${NOTESDIR} (scen.sh, runlane.sh, gaps.py: a recording with motion gaps inside a stimulus segment is invalid;
re-record it).
CONTEXT: docs/design/M8b-header-behaviors.md (D68-D70), docs/progress/M8b-s7.md (what was built, the merge notes), Orchestration.md
open items 15, 27-33 and decisions D62-D70, SPEC S9 / S10 (grep -n '^## S' docs/SPEC.md). ContentTransform.swift: keep hunks minimal
(DBG-s12 changed it on a branch that merges later).
NUMBERING: D74 is taken on main (SHEET). The D63 option takes D75 unless main or git log --all shows it used by then (then the next
free). Other new D-numbers / open items: check main and git log --all first (open items 34+ are free as of ${BASE}).
Useful memory notes (facts, not instructions) in ${MEM}: user-views-outside-per-frame-leaves.md, swiftui-first-seen-type-byte-compare.md,
viewmodifier-bare-content-never-evaluated.md, swiftui-animated-reset-presentation-jump.md, content-wrapper-body-reruns.md,
shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md, test-and-reader-gotchas-m8b3.md, class-metadata-newer-os-types.md,
native-refresh-control-facts.md.
Append one timestamped line per milestone to ${S8}/PROGRESS.md, longer notes to ${S8}/notes.md under a heading with your label.
Keep replies terse.
RESTART NOTE: this Mac rebooted on 2026-11-02 at about 14:27; every /private/tmp file of earlier runs is gone. An earlier run of this
batch was stopped during its design phase and left nothing usable. Copies of the needed recipes are in "${R}" (quote the path: it
contains spaces). Main's INTEG-s1 notes say its next free open item is 28, but this branch already uses 27-33: new open items here
start at 34, and the merge renumbers ours if main assigns 28+ meanwhile.
`

// USER RULING D76 (2026-11-02). Set D76_STATUS when resuming: 'PENDING' (evaluation not accepted yet), 'ACCEPTED' (the user
// accepted ${S8}/design/d76-magnified.md, noted at its top), 'SWIFTUI' (the evaluation found a pure-SwiftUI crisp path).
const D76_STATUS = 'PENDING'
const RULES2 = `
USER RULING D76 (2026-11-02, binding; Orchestration.md Decisions, commit 72ca7fc; it supersedes the i28 design's "Decision" where
they differ): the .stretch fix is an OPTION, not a look change. An enumeration parameter of withScalingHeader (placed beside D75's),
default .keepTextMagnified (the user's case name) = D69's look: while pulled, the whole header (text, symbols, controls, images) is
magnified by s, as today. The other case (the architect proposes its name, e.g. .keepTextSize; the user may rename) = the i28 design:
the stack laid out at (W*s, h_L*s), top-centred, clipped; text keeps its point size and stays crisp; the aspect-fit image grows
exactly as with D69 (with the i28 fade fix). Doc comments for both cases; a runtime change of the option must be seamless.
The default's blur (item 28 for .keepTextMagnified) is NOT closed by the grow case: workflow d76-magnified-eval evaluates a crisp
magnification separately; its design is ${S8}/design/d76-magnified.md (copy "${R}/d76-magnified.md").
${D76_STATUS === 'PENDING'
  ? 'Status: NOT ACCEPTED YET by the user. In this batch build the enum, the parameter, the grow case and .keepTextMagnified exactly as today\'s D69 rendering, structured so the crisp path can be added later without changing the API. Do not build any UIKit / introspection / reflection path. The crisp magnification is a follow-up batch (M8b-s9). Reviewers, hunters and skeptics do not report the text blur of .keepTextMagnified as a finding of this batch (it is scheduled); every other look difference or jump in either case is a finding. The closer records D76 as built and item 28 as: grow case fixed; .keepTextMagnified crisp path in M8b-s9.'
  : D76_STATUS === 'ACCEPTED'
  ? 'Status: ACCEPTED by the user (noted at the top of the design doc). Plan its build steps after the enum and the grow case, with its SPEC S2 / S16 and CLAUDE.md amendments exactly as accepted and its acceptance per lane; item 28 is fixed in both cases by the end of the batch.'
  : 'Status: the evaluation found a PURE-SwiftUI crisp path (no acceptance needed). Plan its build steps after the enum and the grow case; item 28 is fixed in both cases by the end of the batch.'}
Copy the D76 evaluation doc into the repo as docs/design/M8b-s8-d76-magnified.md with the other design docs. New D-numbers in this
batch start at D77 (D75 = the D63 option, D76 = this option); new open items start at 34.
`

const RESUME_NOTE = `
RESUME NOTE (lead, 2026-11-03 12:10). This run was interrupted at 11:35 when the lead's session restarted (the Mac had also
slept 2026-11-02 18:30 to 11-03 10:12, so host-load figures from that window are unreliable). It was resumed from the same run
ID: every completed agent is cached; the s1 builder and everything after it run now.
- Builder s1-refresh-31-32 restarts. Commits 61c7e21, 8e0f364 and fb4c52e on the branch are the interrupted s1 builder's own
  work: check them, keep what is green, do not redo it. The uncommitted edit to scripts/seam/handover.py in the worktree is that
  builder's WIP (also saved as "${R}/interrupted-2026-11-03/s1-handover-wip.patch"): finish it or revert it. Its scratch
  worktrees were removed after saving their diffs in the same folder (s1-wt-before.patch on 61c7e21, s1-wt-dbg.patch on
  fb4c52e); its simulators s1rf-27 / s1rf-175 were deleted.
- D77 is RULED by the user (Orchestration.md, 88828d7): item 29 takes the public route (G + a probe turning off the public
  allowsGroupOpacity) and route P is documented, not built; both are built in batch M8b-s9 after this one. Do not build them
  here, and do not record item 29 or item 27's 15-16 rotation-start residual as blocked on the user: record them as ruled,
  scheduled in M8b-s9.
- The plan's other user questions (plan section 9, questions 2-5) went unanswered: build the plan's defaults (no fallbackLayer;
  today's slide-in band pull look; fittingContent: with .topAligned / .headerFollows / .headerPinned; stretchContent: with
  .keepTextMagnified (default) / .keepTextSize).
`
const PROBLEMS = [
  { key: 'd75-short-content', text: `D63 becomes an option (user ruling 2026-11-02): an enumeration parameter of withScalingHeader
(the behaviour only concerns views with a header), default = D63's behaviour (content that fits starts at the header's bottom edge,
top-aligned vertically, horizontal alignment kept). Other cases: at least item 15 (a)'s alternative (the content keeps its own
alignment, e.g. centred, and the header follows it: a gap above the header; .stretch grows by that pad at rest); evaluate the
pre-D63 look (header pinned, centred content, a gap between) too, and recommend the case set and names (doc comments for each).
Today one computed ZTronScrollState.contentAlignment feeds ContentTransform, ResizeMath and RefreshMath (D63 entry in Orchestration).
Design every transition to be seamless: content growing from fitting to overflowing and back (rows added/removed, animated and not),
rotation (S7), resize, keyboard, refresh holds (gap, overlay, .stretch band), both collapse modes, .stretch, .fixed/.fit/.capped/
.refit, zoomed content, a runtime change of the option. API: placement in the parameter list, deprecation impact (none expected).` },
  { key: 'i15b-15path-resize', text: `Open item 15 (b): on the 15-16 path only (forced lane), an overflow-limited R (.capped /
.refit) lands in one frame at the commit of an app-driven animated resize (forced: 70 / 35 / 31 pt, 84 pt .fixed, 115 pt landscape;
a width change lands the width too: .capped(0.25) half covered, 402 -> 241 pt, seam 29.3 pt and lateral 159.3 pt in one frame, closing
over 1.1 s, .compress and .slideBehind(1) alike, S-RS-2), and a .fit header inside the band steps on app-driven resizes; rotations are
already seamless. Known lead: a cold slot-level reader (resizes only) around the 15-path header frame (HeaderFallbackFrame), which
restructures the 15 header host. Also cover item 15 (c) if the same mechanism explains it (a scroll command during an open animated
resize, 'combo', snaps the content) and the forced lane's known F6 rows (docs/progress/M8b-s4.md / s5 / s6). Reproduce first on the
forced lane with the seam lab (aspect-half-preserve-width-capped25-slide1-forced and the F6 rows).` },
  { key: 'i28-stretch-blur', text: `Open item 28: D69's .stretch is a render-time scale, so the header's bitmap is scaled: a 24 pt
text's edge width grows 1.25x (17.5) to 1.8x (27.0, forced) at s = 1.25 (seam lab -ZTronSeamHeaderText 1, all lanes). It must be
fixed on every lane while keeping everything D69 gives: the user's aspect-fit image with maxWidth .infinity visibly grows from its
top centre with its bottom pinned to the content's start, no content body or header builder runs per frame (S4), bit-stable live
input across the unanimated commit, seamless rotation/resize during a hold. SPIKE at least three approaches and measure each on the
three lanes (edge width at s = 1.25 and 1.5, seam, lateral, steps, render counters). Candidates to consider (not exhaustive): avoid
flattening the header into one bitmap during a stretch (which groups rasterise: geometryGroup 17+, compositingGroup 15-16 latched
by GroupLatch, drawingGroup), relayout of the header at the stretched size for the height combined with a scale only where layout
cannot grow the view, supersampling (laying the header out larger and scaling it down at rest; check layout side effects), a
per-OS choice. Find out WHY 17.5 blurs less than 27.0.` },
  { key: 'i29-blend-slidebehind', text: `Open item 29: on the 15-16 path (forced), a content child's blend mode does not reach a
.slideBehind header (the content's compositingGroup / layer isolation), while on 17+ it does. Make 15-16 match 17+ without breaking
what the groups exist for (rigid groups, GroupLatch, D62's seamless edges, the refresh indicator groups of D65/D66, item 20) and
without per-frame body evaluation. Reproduce on the forced lane and 17.5/27.0 first (pixel comparison).` },
  { key: 'refresh-27-31-32-33', text: `Refresh-indicator items, all one-frame or look defects:
- 32 (default configuration): re-grabbing the content during a .stretch .system spinner's retraction steps the spinner (L - s)/2 and
  its opacity 1 -> s/L in one frame (re-check 2 measured it, RC2-1). The reviewer's proposed fix: centre the .system pull look in the
  band (min(s, L)/2, as the .preserve gap does), which also removes 31.
- 31: a .stretch pull with triggerDistance < indicatorHeight moves the .system spinner (L - g)/2 at the trigger.
- 33: on 17.5 with .preserve, after a re-catch the spring back draws the pull-look arrow over the content by 1.3 to 10 pt (pre-existing;
  triage: ours or SwiftUI's? then fix if ours; if SwiftUI's, find a pure-SwiftUI way to avoid it).
- 27: on the 15-16 path, D66's reveal (0.3 s delay then a 0.15 s fade) also follows an instant, unanimated resize, so the indicator
  is missing for ~0.3 s after an instant resize. The fixer said SwiftUI cannot tell an instant resize from a system rotation (both
  close "never animated") and an orientation test would bring item 20's symptom back for single-axis iPad resizes. Find a way:
  e.g. other signals that distinguish a system rotation (transaction properties, size change shape, timing of the commit vs the
  drawn size), or a reveal design that needs no distinction. Item 20 must stay fixed (0 frames over the content).
Check every placement change keeps the pull look continuous with the hold, the retraction, the gap's rule, both collapse modes.` },
]

const DESIGN_SCHEMA = {
  type: 'object',
  properties: {
    key: { type: 'string' },
    docPath: { type: 'string' },
    rootCause: { type: 'string' },
    approach: { type: 'string' },
    spikeResults: { type: 'string' },
    filesTouched: { type: 'array', items: { type: 'string' } },
    buildSteps: { type: 'array', items: { type: 'string' } },
    acceptance: { type: 'string', description: 'seam-lab scenarios and thresholds per lane, unit/UI tests' },
    realOSCheck: { type: 'string', description: 'what a real iOS 15.0/16.0 run on the M1 should confirm' },
    userQuestions: { type: 'array', items: { type: 'string' }, description: 'only naming/taste choices; you pick a default anyway' },
    blocked: { type: 'boolean' },
    blockedEvidence: { type: 'string' },
  },
  required: ['key', 'docPath', 'rootCause', 'approach', 'spikeResults', 'filesTouched', 'buildSteps', 'acceptance', 'realOSCheck', 'userQuestions', 'blocked', 'blockedEvidence'],
}

phase('Design')
const designs = await parallel(PROBLEMS.map(pr => () => agent(`${COMMON}
You are designer ${pr.key}. Do not commit library code. You may write spike code in a scratch copy (git worktree add under
${S8}/${pr.key}/wt from HEAD; remove it at the end) and measure it. Problem:
${pr.text}
Read the relevant code and history first (git log -S / blame for the mechanism). Reproduce the defect with numbers. Find the root cause.
Then write a design doc at ${S8}/design/${pr.key}.md: root cause with evidence, the chosen approach and why (alternatives measured or
rejected with reasons), exact files/types to change, iOS 15 availability, S4/S7 impact, build steps (each one green commit), acceptance
(seam-lab scenarios per lane with thresholds, unit and UI tests, render counters), risks, and what a real 15.0/16.0 run should confirm.
Other designers work in parallel on: ${PROBLEMS.filter(o => o.key !== pr.key).map(o => o.key).join(', ')}; name any interaction
with their areas (shared files: HeaderHost, HeaderFrameModifier, HeaderSlotLayout/HeaderFallbackFrame, GroupLatch, ContentTransform,
RefreshIndicators).`, { label: `design:${pr.key}`, phase: 'Design', schema: DESIGN_SCHEMA })))

const okDesigns = designs.filter(Boolean)
log(`designs: ${okDesigns.length}/${PROBLEMS.length}; blocked: ${okDesigns.filter(d => d.blocked).map(d => d.key).join(', ') || 'none'}`)

const PLAN_SCHEMA = {
  type: 'object',
  properties: {
    planPath: { type: 'string' },
    commit: { type: 'string' },
    steps: { type: 'array', items: { type: 'object', properties: {
      key: { type: 'string' }, title: { type: 'string' }, designs: { type: 'array', items: { type: 'string' } },
      brief: { type: 'string', description: 'self-contained builder brief: what to change, tests, seam-lab acceptance per lane' },
    }, required: ['key', 'title', 'designs', 'brief'] } },
    conflictsResolved: { type: 'string' },
    userQuestions: { type: 'array', items: { type: 'string' } },
  },
  required: ['planPath', 'commit', 'steps', 'conflictsResolved', 'userQuestions'],
}

phase('Plan')
const plan = await agent(`${COMMON}${RULES2}
You are the batch architect. Five designs were written in parallel (JSON): ${JSON.stringify(okDesigns)}
Read each design doc. Integrate them into ONE ordered build plan: resolve conflicts between designs that touch the same files or
mechanisms (e.g. a 15-path header host restructure vs layer-group changes for blend modes vs stretch rendering), pick an order where
each step is a green commit and later steps build on earlier ones (small refresh fixes first is fine), and split big designs into
steps of a size one builder can finish (max 10 steps in total). A blocked design: if its evidence is convincing, keep it out of the
build and say so; otherwise give it a step that tries the most promising alternative. Commit the design docs into the repo
(docs/design/M8b-s8-<key>.md for each, plus docs/design/M8b-s8-plan.md with the plan) and return the steps with self-contained
builder briefs (each names the design doc sections to read, the acceptance per lane, and the tests).`, { label: 'plan', phase: 'Plan', schema: PLAN_SCHEMA })

const BUILD_SCHEMA = {
  type: 'object',
  properties: {
    step: { type: 'string' },
    commits: { type: 'array', items: { type: 'string' } },
    green: { type: 'boolean' },
    blocked: { type: 'boolean' },
    blockedReason: { type: 'string' },
    measurements: { type: 'string', description: 'per-lane before/after table for the defect and the acceptance scenarios' },
    tests: { type: 'string' },
    openIssues: { type: 'array', items: { type: 'string' } },
    handoffForNext: { type: 'string' },
  },
  required: ['step', 'commits', 'green', 'blocked', 'blockedReason', 'measurements', 'tests', 'openIssues', 'handoffForNext'],
}

phase('Build')
const builds = []
let prevNotes = ''
const steps = plan ? plan.steps.slice(0, 10) : []
if (plan && plan.steps.length > 10) log(`plan had ${plan.steps.length} steps; building the first 10`)
// r5 (2026-11-04): the first s2 builder (agent a3945ba849545cd48) died at 01:24 on a network drop, and the run went on with s3
// and s4. Resume keys chain on the calls before them, and a recorded failure re-runs where it stood, so: s1 replays from the
// cache, s2 is retried here with a retry note, and s3 / s4 are not called again: their recorded results come in through
// args.injected (taken from the journal).
const RETRY_KEY = 's2-content-anim-stall'
const injected = (typeof args === 'object' && args && args.injected) || {}
const landed = Object.entries(injected).map(([k, v]) => `[${k}] commits ${v.commits.join('; ')}. ${v.handoffForNext} Open: ${v.openIssues.join(' | ')}`).join('\n')
const RETRY_NOTE = `
RETRY NOTE (2026-11-04). This step's first builder (agent a3945ba849545cd48) died at 01:24 on a network drop (API server
unreachable), not on a finding, after about 80 minutes. It had built a stall-bisect rig that was never committed. The s3 builder found
that work in ${WT} and saved it (base 848759a) in "${R}/interrupted-2026-11-04/s2-wip/": tracked.patch (git apply), untracked.tar
and untracked.txt (Sources/ZTronScrollView/Diagnostics/StallLab.swift, Tests/ZTronScrollViewTests/ContentAnimationTickTests.swift,
StallBisectTests.swift, StallRefTests.swift, Support/AppFrameDriver.swift, scripts/seam/rows.py). Its 'before' worktree ${S8}/s2/wt-before
(848759a) may still exist: reuse it, or remove it (git worktree remove --force + prune). Its last notes: it was turning the rig's
switches into small modifiers, fixing an S4 row check (only insert keeps the rows' inputs), and bisecting the header group
(header-group switch and pure-SwiftUI group variants on 27.0). Restore what is useful onto HEAD and continue. Steps s3 and s4 ran
while this step was down and are committed on the branch, so re-measure item 34 at HEAD first. Their builders' notes:
${landed || '(none)'}
`
// r6 (2026-11-04 12:42): the user paused the batch ("pause, we will continue after next reset"). s5's builder was stopped with
// its code committed and its close-out uncommitted; s5 alone gets a second retry note, so its key changes and it re-runs live.
const RETRY5_KEY = 's5-i15b-d78'
const RETRY5_NOTE = `
RETRY NOTE 2 (2026-11-04). This step's builder (agent a84fd7e0c274f58c3) was STOPPED at 12:42 by the user's pause, not on a
finding. Its code is done and committed: 432f2fe, fec83e3, 71cc6d1, d89c745, 106c216 (HEAD 106c216). Its close-out is NOT
committed: its edits to Orchestration.md and docs/SPEC.md and its handoff docs/progress/M8b-s8-s5.md are uncommitted in ${WT}
(copies in "${R}/interrupted-2026-11-04b/": s5-docs-wip.patch, M8b-s8-s5.md.wip; its scratch logs s5-scratch.tgz; its progress
lines s8-PROGRESS.md). Before the stop it had measured green: lanes a27f3, a175f3, a27f4, a27p4, a175f4; UI lanes u27p, u175 and
u27f rc=0; unit full5-27 rc=0. Killed mid-run: unit full5-175 (the full unit suite on 17.5). Not yet run: the earlier steps' key
scenarios s1key-a and s1key-b on 17.5 (see ${S8}/s5/ui-all.sh and lane.sh if ${S8}/s5 still exists, else s5-scratch.tgz). Its
simulators s5-27, s5-175, s5u-27 and s5u-175 exist, shut down: reuse them and delete them at the end. Do only what is left:
1. Check that HEAD is still 106c216 plus those uncommitted files (restore them from the copies if they are gone).
2. Run the full unit suite on 17.5 and the two s1 key scenarios.
3. Fix what they show.
4. Review and commit the docs and the handoff.
Do not redo the measured lanes. Your structured result lists the five code commits above plus your own.
`
for (const st of steps) {
  if (injected[st.key]) {
    const v = injected[st.key]
    builds.push(v)
    prevNotes += v.green
      ? `\n[${st.key}] commits ${v.commits.join('; ')}. ${v.handoffForNext} Open: ${v.openIssues.join(' | ')}`
      : `\n[${st.key}] NOT GREEN/BLOCKED: ${v.blockedReason}. Commits: ${v.commits.join('; ')}`
    log(`${st.key}: recorded result of the earlier run (${v.commits.length} commits)`)
    continue
  }
  const r = await agent(`${COMMON}${RULES2}${RESUME_NOTE}${st.key === RETRY_KEY ? RETRY_NOTE : ''}${st.key === RETRY5_KEY ? RETRY5_NOTE : ''}
You are builder ${st.key} of batch M8b-s8 (plan: ${plan.planPath}). Your step: ${st.title}
${st.brief}
Earlier builders' notes: ${prevNotes || '(none)'}
Work in green steps: edit -> scripts/build.sh -> the unit suites you touched (27.0, then 17.5) -> commit; then measure the defect
before (at the commit before your first one) and after, and the acceptance scenarios, on the three lanes; then the demo UI suites
for the areas you touched (three lanes, one at a time, UI lock); fix what they show; commit. Rerun one key scenario of each earlier
step on one lane at the end to confirm nothing regressed. After 2 failed attempts at the same problem, write down what you tried and
try a fresh approach; if still stuck, commit only green states, set blocked=true and give the evidence.`, { label: `build:${st.key}`, phase: 'Build', schema: BUILD_SCHEMA })
  builds.push(r)
  if (!r || !r.green) {
    log(`${st.key}: ${r ? (r.blocked ? 'blocked: ' + r.blockedReason : 'not green') : 'no result'}; continuing with the next step only if it does not depend on this one`)
    prevNotes += `\n[${st.key}] NOT GREEN/BLOCKED: ${r ? r.blockedReason : 'no result'}. Commits: ${r ? r.commits.join('; ') : ''}`
    continue
  }
  prevNotes += `\n[${st.key}] commits ${r.commits.join('; ')}. ${r.handoffForNext} Open: ${r.openIssues.join(' | ')}`
  log(`${st.key} green: ${r.commits.length} commits`)
}

const FINDING = {
  type: 'object',
  properties: {
    id: { type: 'string' }, severity: { type: 'string', enum: ['HIGH', 'MEDIUM', 'LOW'] },
    file: { type: 'string' }, line: { type: 'integer' }, measured: { type: 'boolean' },
    visual: { type: 'boolean', description: 'true for any drawn defect: jump, seam, lateral, over-content, look difference' },
    summary: { type: 'string' }, failure_scenario: { type: 'string' },
  },
  required: ['id', 'severity', 'file', 'line', 'measured', 'visual', 'summary', 'failure_scenario'],
}
const REVIEW_SCHEMA = { type: 'object', properties: { findings: { type: 'array', items: FINDING }, verdict: { type: 'string' } }, required: ['findings', 'verdict'] }
const SUITES_SCHEMA = {
  type: 'object',
  properties: {
    head: { type: 'string' },
    lanes: { type: 'array', items: { type: 'object', properties: {
      lane: { type: 'string' }, executed: { type: 'integer' }, failures: { type: 'integer' },
      newFailures: { type: 'array', items: { type: 'string' } }, note: { type: 'string' },
    }, required: ['lane', 'executed', 'failures', 'newFailures', 'note'] } },
    verdict: { type: 'string', enum: ['green', 'new-failures'] },
  },
  required: ['head', 'lanes', 'verdict'],
}
const buildSummary = builds.filter(Boolean).map(b => `[${b.step}] green=${b.green} ${b.commits.join('; ')} | measured: ${b.measurements} | open: ${b.openIssues.join(' | ')}`).join('\n')

phase('Check')
const [revC, revS, suites] = await parallel([
  () => agent(`${COMMON}${RULES2}${RESUME_NOTE}
Independent reviewer (correctness) of batch M8b-s8, ${BASE}..HEAD (git diff ${BASE}..HEAD -- Sources Tests Demo docs/SPEC.md). Plan:
${plan ? plan.planPath : '(none)'}. Builders reported: ${buildSummary}
Do not take their word. Hunt: wrong geometry on the 15-16 path vs 16+ vs 17+; the D75 option's cases under every transition
(fit <-> overflow, rotation, keyboard, holds, both collapse modes, .stretch, zoom, runtime change); the restructured 15 header host
(S4: any body evaluated per frame, structural branches that flip, ViewModifiers returning bare content); bit-stability across the
unanimated commit; layer-group changes (GroupLatch, rigid groups, refresh indicator groups, item 20); the stretch rendering change
(S4, readers, hit-testing, accessibility); refresh placement continuity (pull -> hold -> retraction -> re-grab); iOS 15 availability;
doc comments and SPEC S9/S10 vs code. Measure when a finding needs proof (seam lock / unit lock). Do not run the full suites. Do not
edit or commit library code.`, { label: 'review:correctness', phase: 'Check', schema: REVIEW_SCHEMA }),
  () => agent(`${COMMON}${RULES2}${RESUME_NOTE}
Independent adversarial reviewer (seamless) of batch M8b-s8, ${BASE}..HEAD. Builders reported: ${buildSummary}
Do not reuse the builders' scenarios as your only evidence. Design new seam-lab stimuli on 27.0, 17.5 and forced for: every item the
batch claims fixed (15 (b) incl. width changes and the F6 rows, 27, 28 text sharpness at s 1.25/1.5 plus the image growth of the
appbanner screen, 29 blend pixels, 31, 32, 33), the D75 option's cases through fit <-> overflow (animated and not), rotation,
keyboard, holds, both collapse modes and .stretch; and regressions of M8b-s7's D68-D70 (slideBehind flings with k in {0, .5, 1},
split fade crossfades, .stretch holds with the indicator). Per frame: seam, lateral, steps >= 0.5 of the change, indicator frames
over the content, look differences between lanes. Report only real defects with numbers. Do not run the full suites. Do not edit or
commit library code.`, { label: 'review:seamless', phase: 'Check', schema: REVIEW_SCHEMA }),
  () => agent(`${COMMON}${RULES2}${RESUME_NOTE}
Run the full suites at the current HEAD of ${WT} (record the sha; do not edit or commit code). Lanes: unit on 27.0 and 17.5 (one at a
time, unit lock); demo UI on 27.0 preferred, 17.5 and 27.0 forced, ONE AT A TIME under the machine-wide UI lock (recipes:
"${R}/step.sh" (copy it and re-point its paths), "${R}/fu-notes.md", docs/progress/M8b-s7.md). Expected at ${BASE}: unit ~839 tests, 9 known issues;
UI ~182+ per lane; known pre-existing on 17.5: Pager arbitration + Pan controls (2); UIKitObserverUITests.testTouchStopsDeceleration
is a load flake (fails only when the tap lands >= 1.07 s after the drag). Any other failure: re-run it alone twice under the lock; if
it still fails, check it on a base worktree at ${BASE} (git worktree add under ${S8}/suites, remove it at the end).`, { label: 'suites:HEAD', phase: 'Check', schema: SUITES_SCHEMA }),
])

const VERDICT = {
  type: 'object',
  properties: { refuted: { type: 'boolean' }, severity: { type: 'string', enum: ['HIGH', 'MEDIUM', 'LOW'] }, reason: { type: 'string' }, evidence: { type: 'string' } },
  required: ['refuted', 'severity', 'reason', 'evidence'],
}
const allFindings = [revC, revS].filter(Boolean).flatMap((r, i) => r.findings.map(f => ({ ...f, id: `${i ? 'S' : 'C'}-${f.id}` })))
const toVerify = allFindings.filter(f => f.severity !== 'LOW' || f.visual)
const lowsOther = allFindings.filter(f => f.severity === 'LOW' && !f.visual)
log(`review: ${allFindings.length} findings (${toVerify.length} to verify); suites: ${suites ? suites.verdict : 'none'}`)

phase('Verify')
const verified = await parallel(toVerify.map(f => () => agent(`${COMMON}${RULES2}${RESUME_NOTE}
Skeptic. Try to REFUTE this review finding about ${WT} HEAD. Read the code yourself; reproduce it (focused unit test under the unit
lock, or a seam-lab recording under the seam + UI locks) or show why it cannot happen. Refuted only with evidence. A real visual jump
is never refuted by "minor" or "acceptable": only by showing it does not happen. Finding: ${JSON.stringify(f)}`,
  { label: `verify:${f.id}`, phase: 'Verify', schema: VERDICT }).then(v => ({ ...f, verdict: v }))))
const confirmed = verified.filter(Boolean).filter(f => f.verdict && !f.verdict.refuted)
log(`verify: ${confirmed.length}/${toVerify.length} confirmed`)

const FIX_SCHEMA = {
  type: 'object',
  properties: {
    commits: { type: 'array', items: { type: 'string' } }, fixed: { type: 'array', items: { type: 'string' } },
    notFixed: { type: 'array', items: { type: 'string' } }, measurements: { type: 'string' }, tests: { type: 'string' },
    openIssues: { type: 'array', items: { type: 'string' } },
  },
  required: ['commits', 'fixed', 'notFixed', 'measurements', 'tests', 'openIssues'],
}
const RECHECK_SCHEMA = {
  type: 'object',
  properties: { clean: { type: 'boolean' }, confirmedFixed: { type: 'array', items: { type: 'string' } }, newFindings: { type: 'array', items: FINDING }, notes: { type: 'string' } },
  required: ['clean', 'confirmedFixed', 'newFindings', 'notes'],
}
let todo = confirmed
let lowTodo = lowsOther
let newFails = (suites ? suites.lanes : []).flatMap(l => l.newFailures)
const blockedBuilds = builds.filter(b => b && !b.green)
const fixes = [], rechecks = []
phase('Fix')
for (let round = 1; round <= 2 && (todo.length || lowTodo.length || newFails.length || (round === 1 && blockedBuilds.length)); round++) {
  const fx = await agent(`${COMMON}${RULES2}${RESUME_NOTE}
Fixer, round ${round}, batch M8b-s8. Confirmed findings (fix each: reproduce, smallest patch, regression test, re-measure on the
lanes concerned, commit; a visual defect is fixed, never documented as a limit): ${JSON.stringify(todo)}
New suite failures (root-cause and fix, or prove pre-existing): ${JSON.stringify(newFails)}
Non-visual LOW findings (fix if cheap and safe, else record as open items): ${JSON.stringify(lowTodo)}
${round === 1 && blockedBuilds.length ? 'Build steps that did not finish green (try once more with a fresh approach, or give the evidence): ' + JSON.stringify(blockedBuilds) : ''}
Run the unit suites you touched on 27.0 and 17.5 and the demo UI suites for the areas you touched (3 lanes, UI lock). Update
docs/progress/M8b-s8.md (create it from docs/progress/TEMPLATE.md if missing), SPEC S9/S10 if behaviour changed, Orchestration.md.`,
    { label: `fix:r${round}`, phase: 'Fix', schema: FIX_SCHEMA })
  fixes.push(fx)
  if (!fx || !fx.commits.length) break
  const rc = await agent(`${COMMON}${RULES2}${RESUME_NOTE}
Re-check after fix round ${round} of batch M8b-s8. The fixer reported: ${JSON.stringify(fx)}
Findings it was given: ${JSON.stringify(todo.concat(lowTodo).map(f => ({ id: f.id, summary: f.summary, failure_scenario: f.failure_scenario })))}
Confirm each fix by re-measuring the failure scenario yourself; then review the fixer's diff for regressions (seamless bar, S4, S7,
iOS 15) and re-run the key seam scenarios of the touched area on the 3 lanes. Report only real new defects with numbers.`,
    { label: `recheck:r${round}`, phase: 'Fix', schema: RECHECK_SCHEMA })
  rechecks.push(rc)
  if (!rc || rc.clean) break
  todo = rc.newFindings.filter(f => f.severity !== 'LOW' || f.visual).map(f => ({ ...f, id: `R${round}-${f.id}` }))
  lowTodo = rc.newFindings.filter(f => f.severity === 'LOW' && !f.visual).map(f => ({ ...f, id: `R${round}-${f.id}` }))
  newFails = []
}

phase('Close')
const close = await agent(`${COMMON}${RULES2}${RESUME_NOTE}
Closer of batch M8b-s8. Bring the docs to the final state at ${WT} HEAD and commit: docs/progress/M8b-s8.md (from TEMPLATE.md:
designs, plan, build steps, review findings and their fate, suites per lane, per-item before/after numbers per lane, what a real
15.0/16.0 run on the user's M1 should check, merge notes carried from M8b-s7), Orchestration.md (D75 row, open items 15/27-33 marked
FIXED with numbers or still open with evidence, new items, a session-log row, Next step 6 updated), SPEC S9/S10, docs/progress/STATE.md,
docs/parity-matrix.md rows that apply. Data: designs ${JSON.stringify(okDesigns.map(d => ({ key: d.key, approach: d.approach, blocked: d.blocked, realOSCheck: d.realOSCheck, userQuestions: d.userQuestions })))};
plan ${JSON.stringify(plan ? { planPath: plan.planPath, steps: plan.steps.map(s => s.key), userQuestions: plan.userQuestions } : null)};
builds ${JSON.stringify(builds.filter(Boolean).map(b => ({ step: b.step, green: b.green, commits: b.commits, openIssues: b.openIssues })))};
findings ${JSON.stringify(allFindings.map(f => ({ id: f.id, severity: f.severity, visual: f.visual, summary: f.summary })))};
verification ${JSON.stringify(verified.filter(Boolean).map(f => ({ id: f.id, refuted: f.verdict ? f.verdict.refuted : null })))};
suites ${JSON.stringify(suites)}; fixes ${JSON.stringify(fixes)}; rechecks ${JSON.stringify(rechecks)}.
Delete leftover simulators / derived data created by this workflow (recorded under ${S8}). Return 8 lines max: commit range, what
was fixed per item (with the key number), what is still open and why, suites, the D75 API as built (signature + cases), naming
questions for the user, the real-15/16 checklist location.`, { label: 'close', phase: 'Close' })

return { designs, plan, builds, review: [revC, revS], verified, suites, fixes, rechecks, close }
