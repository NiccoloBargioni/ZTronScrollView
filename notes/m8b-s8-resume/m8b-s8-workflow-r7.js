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
const injected = {"s3-refresh-33-catch": {"step": "M8b-s8 s3-refresh-33-catch (open item 33, the catch where the reset is drawn, D79; the 17.5 header residual; item 32 during a reset)", "commits": ["c1ec40f Seam lab: hreset<s> (the hold's SwiftUI reset), cinset<pt> and catchcheck.py (M8b-s8 s3, open item 33)", "9f12dbc Catch: a touch catches the SwiftUI-drawn refresh reset where it is drawn (D79, open item 33, M8b-s8 s3)", "c6bc013 Docs: D79, open item 33 fixed, open item 42, SPEC S9 / S10 (M8b-s8 s3)", "867884f Docs: the cinset40 row in the M8b-s8 s3 handoff (before / after / no-catch control per lane; item 42)"], "green": true, "blocked": false, "blockedReason": "", "measurements": "Seam lab, scenarios aspect-rest-{stretch|preserve}-fling-hold[-follow]-hsys60-hend1p5-hreset4-fdown, measured with scripts/seam/catchcheck.py. Before = c1ec40f, after = 9f12dbc. Load 5\u20139 on the after lanes. Each cell reads before \u2192 after.\n\nS (.stretch)\n| row | 27.0 preferred | 17.5 | 27.0 forced |\n|---|---|---|---|\n| fall beyond the reset (pt, \u2264 1) | 0.68 \u2192 \u22120.66 | 0.66 \u2192 0.67 | 2.0 \u2192 0.67 |\n| spinner drawn (pt, 20 on every frame) | 12\u201313.3 \u2192 20 | 16\u201320 \u2192 20 | 13.3\u201317.3 \u2192 20 |\n| spinner step vs centred \u2212(band step)/2 (pt, \u2264 1) | 4.67 \u2192 0.0 | 10.34 \u2192 0.67 | 4.0 \u2192 0.34 |\n| header seam, catch \u2192 rest (max pt; frames > 1 pt) | 0.5; 0 \u2192 0.5; 0 | 27.83; 131 \u2192 0.5; 0 | 0.5; 0 \u2192 0.5; 0 |\n| vanish | f323\u2013324 \u2192 none | none \u2192 none | none \u2192 none |\n\nP (.preserve)\n| row | 27.0 preferred | 17.5 | 27.0 forced |\n|---|---|---|---|\n| fall beyond the reset (pt) | 26.66 \u2192 0.67 | 20.0 \u2192 0.67 | 2.0 \u2192 1.33 (a) |\n| over frames | 0 \u2192 0 | 11 \u2192 0 | 0 \u2192 0 |\n| spinner (pt) | 12\u201312.7 \u2192 19.3\u201320 | 6\u201314.7 \u2192 20 | 8.7\u201314 \u2192 20 |\n| open-gap excess, after | 0.0 | 0.0 | 0.0 |\n\n(a) Forced P 1.33: two other runs read 0.67 and 0.68. The literal criterion holds: a 2.0 drop \u2264 the reset's own 1.0 + 1. It is the reset's own step, with a 25 ms recording gap.\n\nF (.preserve + follow)\n| row | 27.0 preferred | 17.5 | 27.0 forced |\n|---|---|---|---|\n| seam (max pt) | 0.17 \u2192 0.33 | 29.17 (114 frames > 1) \u2192 0.17 | 0.33 \u2192 0.33 |\n| vanish frames | 2 \u2192 0 | 2 \u2192 0 | 0 \u2192 0 |\n| open-gap excess, after | 0.33 | 0.17 | 0.33 |\n\nAll S, P and F after-runs: overFrames 0, jumps [], vanish [].\n\nDEBUG events (after): first drawn offset after the catch vs the caught one.\n- 27.0: \u2212317.33 vs \u2212317.4\n- 17.5: \u2212310.00 vs \u2212310.1\n- forced: \u2212315.33 vs \u2212315.3\n- All within 0.1 pt.\n\nPin lifetimes (after):\n- 27.0 and forced: the pins end at their first evaluation.\n- 17.5: the pins end at the next update. Before the 17+ CustomAnimation cut, the header stayed pinned for 2.7 s.\n\nCounters (hosted DrawnCatchTests): content bodies stay 0 across a catch and the 10 drag writes after it; transformHost.body runs once per write (10\u201312 for 10 writes).\n\ns1's key scenario, 17.5 rtrig40: residual / half / ramp / mixed = 2.0 / 0.67 / 0.21 / 11\u201312 after, the same as before (2 runs each). No regression.\n\ncinset40 (S; the app animates contentInset.top += 40 0.1 s after the catch). The one-frame step at the app's write, header/content in pt, before \u2192 after, then the no-catch control:\n- 27.0: \u221238.7/+0.8 \u2192 \u22123.3/+36.7; control 0/\u221237.3, then \u221229.1/+48.0.\n- 17.5: \u221241.0/\u221268.3 \u2192 +26.0/\u221267.3, then the app's curve; control +14.5/\u221253.2, then the curve.\n- forced: \u221240.0/0 \u2192 0/\u221252.0, then \u221242.0/+50.0; control 0/\u221252.7, then \u221239.2/+53.7.\n\nThe catch's own share is gone: before the cut, the 17.5 pin drew the header 41 pt in one frame; now the pins end at t121, before the app's write at t130. The step that remains is open item 42: pre-existing, and present on every lane without a catch.", "tests": "Unit, whole ZTronScrollViewTests (`scripts/test.sh -only-testing:ZTronScrollViewTests`, run on 9f12dbc's code):\n- 866 tests / 83 suites passed on 27.0 and on 17.5 (9 known issues).\n- DrawnCatchTests (14 tests \u00d7 2 paths, including the hosted body count) + AvailabilityTests: 33/33.\n\nDemo UI (`scripts/test-demo-ui.sh`: RefreshUITests, HeaderUITests, PanUITests, NestedPagerUITests, UIKitObserverUITests; 61 tests):\n- 27.0 forced: 61/61 (1 skipped).\n- 27.0 preferred: 1 failure, HeaderUITests.testAppBannerPullGrowsTheImage. Cause: that simulator was in dark appearance. Set to light, the test passes alone with both the after and the before code.\n- 17.5: 1 failure, PanUITests.testControlsUsable (\"no keyboard focus\" at typeText). It also fails alone at c1ec40f, so it is pre-existing (DBG-s6's 17.5 red).\n- Failures were re-run alone under the UI lock before being classified.\n\nSeam lab: S, P and F pass on all three lanes, per the measurements. 17.5 rtrig40 is unchanged.", "openIssues": ["Item 42 (pre-existing, every lane, with or without a catch): when the app animates a contentInset write during a pull or its retraction, it is drawn in one frame (txAnim:false), and it ends a carried retraction (item 32's spinner look) at once. The plan's cinset40 line ('no step >= 0.5') can only be met once item 42 is fixed; the catch-caused part is fixed. Queued as a fix, not a limit. Next: design carrying the app's transaction into the inset-only path for direct state writes, build it, and re-measure cinset40 on all lanes.", "Real 15/16 checks on the M1 lane (there, D79 is the pin alone, with no CustomAnimation): (1) the hreset4 S/P/F scenarios should show fall beyond the reset <= 1, spinner 20, seam <= 1 and no over; (2) the info events should show whether the pins end at their first evaluation; if they end later, cinset40 under the pin is a 15-16 difference to fix there; (3) a tap during the reset should spring back from where it was caught; (4) on the UIKit-observer path, the touch-down should be the catch.", "PanUITests.testControlsUsable fails on 17.5 (pre-existing: it fails at c1ec40f too; DBG-s6's 17.5 red).", "UI lanes on 27.0: a cloned simulator can boot in dark appearance, which fails HeaderUITests.testAppBannerPullGrowsTheImage. Lane scripts should set 'simctl ui <udid> appearance light' after cloning.", "Forced P read 1.33 beyond the reset in one run: the reset's own 2-pixel-row step, with a 25 ms recording gap. Two other runs read 0.67 and 0.68, and the literal criterion holds.", "17.5 rtrig40 (s1's key) reads residual 2.0 today with both the before and the after code; s1 read 0.67\u20130.92 on 2026-11-03. Likely machine state; re-measure on a quiet machine.", "Found and reverted: a touch-down at rest makes an unanimated 1/8 pt step (TransformHost's pixel-snap toggle). On 18+ that step cancels any SwiftUI animation of the content in flight. Harmless today, because nothing else animates the content under a finger.", "s2's uncommitted WIP (the LabSkip / stall bisect rig, base 848759a) was in the worktree when this step started. It was saved, not deleted, at scratchpad s8/s3/s2-wip/ (tracked.patch for git apply, plus untracked.tar and untracked.txt). s2 or the lead should restore it.", "Seam-lab recordings are kept at scratchpad s8/s3/rec (1.2 GB of movies and frames.csv); delete them when no longer needed."], "handoffForNext": "Branch claude/cool-stonebraker-0015c9 is at 867884f. Nothing was pushed or merged.\n\nWhere to read:\n- Handoff: docs/progress/M8b-s8-s3.md (Changed, Decisions, per-lane table including cinset40, Open, Next).\n- Orchestration.md: D79, item 33 FIXED (with per-lane numbers and the real 15/16 check notes), new item 42, and a session log row.\n- docs/SPEC.md: S9's reset catch sub-bullet and S10's amendment of 2026-11-04.\n\nNew code:\n- Sources/ZTronScrollView/Refresh/CatchableReset.swift: DrawnResetToken and CatchableResetAnimation, an iOS 17 CustomAnimation gated by ZTronCapability.customAnimation.\n- Sources/ZTronScrollView/Render/CatchPin.swift: per-effect pins (the 15\u201316 path's only mechanism).\n- Tests/ZTronScrollViewTests/DrawnCatchTests.swift.\n- The seam lab gained the hreset<s> and cinset<pt> extras and scripts/seam/catchcheck.py.\n\nD79 rule for future work: any new offset-animatable effect must read the catch pin, and any SwiftUI-drawn library motion must open the drawn-motion window and use state.catchable(_:).\n\nNext:\n1. Item 42 (design the transaction carry for app-animated inset writes, then build it and re-measure cinset40).\n2. The real 15/16 checks on the M1 lane.\n3. M8b-s8's remaining steps per docs/design/M8b-s8-plan.md.\n\nScratch (s8/):\n- PROGRESS.md and notes.md have the s3 lines and heading.\n- Cleanup is done: the 4 simulators were deleted by UDID, s3/wt-before and s3/dd-* were removed, and no lock is held.\n- s3/s2-wip holds s2's WIP; restore it, don't delete it."}, "s4-refresh-27-behind": {"step": "Item 27: the ungrouped headerless gap indicator drawn behind the content (D80); D66 retired", "commits": ["6b00454 Seam lab: instant and clearrow extras, holdgap.py --clear-row (M8b-s8 s4, item 27)", "5323f20 Refresh: the ungrouped headerless gap indicator is drawn behind the content (D80, open item 27; D66 retired, M8b-s8 s4)", "29857c0 Refresh: the look switch traced once and a catch-pin latch per slot (D80 follow-ups, M8b-s8 s4)", "24f07af Docs: D80, open item 27 fixed (rotation residual ruled, M8b-s9), D66 superseded, SPEC S9 / S10, handoff (M8b-s8 s4)"], "green": true, "blocked": false, "blockedReason": "", "measurements": "Seam lab, holdgap.py. Before = 6b00454, after = 5323f20 (the catch rows were measured at 29857c0). Full table: docs/progress/M8b-s8-s4.md.\n\nLANE 27.0 FORCED (-ZTronForceAllFallbacks, the 15-16 path), before -> after:\n- KEY fixed-rest-preserve-width-noheader-hold-height04-instant: 31/57 in place, 26 missing, 0 over/tint/ghost -> 57/57 in place, 0 missing, 0 over/tint/ghost.\n- instant-clearrow (--clear-row 80): 29 missing, 0 seen through -> 56/56, 0 missing, 0 seen through.\n- Top rotation (rotate-noheader-hold): missing after the rotation's end 10 -> 0; start 7 -> 7 (at most the spike's); return 5 -> 1; 0 over/off/ghost.\n- Leading rotation (rotatel ... hleading): after 11 -> 0; start 4+5 -> 4+4; return 4 -> 0. 3 frames off at the end (12.3/5.2/1.3 pt; the spike read 12.0/5.2/1.2). 0 over/ghost.\n- Trailing rotation: after 11 -> 0; start 4+4 -> 4+5; 3 frames off (11.9/4.6/1.4 pt); 0 over.\n- Bottom rotation (hbottom): after 10 -> 0; start 8 -> 8; return 3+8 -> 2+3. 3 frames off, 186-207 pt from the content's edge, which itself lags 180 pt and lands in one frame (pre-existing). 0 over.\n- Top rotation with clearrow: after 13 -> 0; return 4 -> 2; 0 seen through.\n- Leading rotation with clearrow: after 11 -> 0; 1 frame seen through (frame 240, the same moment as the off frames).\n- Overlay rows (--overlay): instant 63/63 drawn, step 0 -> 62/62, step 0. Rotate 99/99, largest step 0.100 of the travel -> 112/112, 0.101.\n- Regression rows:\n  - animated width 177/177 -> 179/179\n  - height 0.4 62/62 -> 62/62\n  - fling during a hold 26/26 -> 65/65\n  - header holds (probeover.py): 0 over -> 0 over; rotate-hold 83/83 -> 82/82\n  - headerless hold's reset caught (29857c0): 94/94 -> 94/94, 0 over/off\n- s3 key (catchcheck.py; columns: fall beyond the reset / spinner / step vs centred / header seam, frames >1): 0.67/20/0.34/0.5,0 -> 0.01/20/0.67/0.5,0. These are within one pixel (0.33 pt).\n\nLANE 27.0 PREFERRED, before -> after:\n- instant 56/56 -> 57/57; top 76/76 -> 72/72; leading 82/82 -> 78/78\n- overlays 61/61 (step 0) -> 62/62 (step 0); 114/114 (0.102) -> 79/79 (0.101)\n- 0 missing/over/off before and after.\n\nLANE 17.5, before -> after:\n- instant 55/55 -> 57/57; top 57/57 -> 55/55; leading 58/58 -> 58/58\n- overlays 61/61 (0) -> 61/61 (0); 83/83 (0.102) -> 82/82 (0.102)\n- 0 missing/over/off.\n- s3 key: 0.66/20/0.67/0.5,0 -> 0.67/20/0.67/0.5,0.\n- s1 key (handover.py; residual/half/ramp/mixed): 2.0/0.67/0.21-0.23/12 -> 2.0/0.67/0.19-0.21/12-13 (3 runs; one run read 2.33, a one-pixel difference).\n\nCOUNTERS (unit test anInstantResizeDrawsTheGapIndicatorAtOnce, both paths):\n- 0 content bodies across the instant resizes and a rotation's layout.\n- Forced path: the front and behind leaves are each evaluated once per update (|front - behind| <= 1). 17+: behind is 0.\n- Indicator body: once per drawing leaf frame.", "tests": "Unit, whole ZTronScrollViewTests (scripts/test.sh): 868 tests / 84 suites passed on 27.0 and on 17.5 at 5323f20. That includes the new RefreshLayerMathTests; the 9 known issues are as before (item 20's 8, plus HeaderReviewD16's 15-16 overflow-limited R). The touched suites passed on both OSes at 29857c0: the six Refresh* suites, DrawnCatchTests and TransformTests (82 tests, 8 known issues).\n\nDemo UI (RefreshUITests + HeaderUITests + ProofUITests + ResizeUITests, 52 tests, one lane at a time under the UI lock):\n- 27.0 preferred 52/52; 17.5 52/52.\n- 27.0 forced 51/52 at 5323f20: testABeginWhileThePullGoesBackSwitchesTheLookOnce read the switch trace from both slots. Fixed in 29857c0, after which forced RefreshUITests passed 17/17.\n- The other three forced suites were not rerun after 29857c0. That commit changes only a DEBUG trace and the behind slot's pin key, and the behind slot does not exist on 17+.\n\nSeam lab: every row in the measurements, on three lanes, before and after. The s1 and s3 key scenarios were rerun at the end with no regression.", "openIssues": ["Item 27's 15-16 rotation residual. The user ruled it under D77 on 2026-11-03 and it is scheduled for M8b-s9, so this step is not blocked. On the forced lane: from a rotation's first frame the indicator is gone (top 7 frames, leading/trailing 4+4-5, bottom 8); the top edge's return is drawn 1 frame late (2 with clearrow); leading/trailing follow the window's edge for 3 frames at the end (up to 12.3 pt); the leading clearrow row shows the probe through the clear row in 1 frame. 17+: 0.", "Pre-existing and not item 27's: on the forced path the headerless content itself lands in one frame (its edge 180 pt off) at a bottom-edge rotation's start and end. This was already noted under item 20. D66 hid the indicator through it; D80 draws the indicator at its final place for the 3 frames before the content lands. This is a 15-16 jump, so the orchestrator should confirm that M8b-s9's D77 groups cover the content too, or give it its own open item.", "Real iOS 15/16 checks on the M1 lane, listed in docs/progress/M8b-s8-s4.md: the instant row and its clearrow; the four rotations; whether the real headerless content also lands in one frame; testACustomIndicatorsBlendModeReachesWhatIsBehindIt; the VoiceOver reading order (a custom indicator's own elements now come before the content, because they are in the behind slot); the haptic firing once.", "Forced demo UI: only RefreshUITests was rerun after 29857c0 (17/17). HeaderUITests, ProofUITests and ResizeUITests passed at 5323f20."], "handoffForNext": "Done on branch claude/cool-stonebraker-0015c9 (not pushed, main not merged):\n- Code: 5323f20 and 29857c0. Lab: 6b00454. Docs: 24f07af.\n- Handoff: docs/progress/M8b-s8-s4.md.\n- Orchestration.md: D80, item 27 FIXED with its residual ruled, D66 marked SUPERSEDED, a note on item 20.\n- SPEC: S9 and S10.\n\nHow D80 works:\n- ScrollContainer owns one RefreshHolder.\n- When !state.usesGeometryGroup, a .behind RefreshOverlay sits in a .background after the transform host; the front overlay is unchanged.\n- RefreshGroupLatched draws the boxes only in the slot that RefreshLayerMath.draws(layer:kind:overlay:) picks.\n\nTwo-slot rule: on 15-16 there are two leaves per edge, so anything a leaf traces or latches must be per slot.\n- Only the front leaf traces the look switch.\n- The D79 pin uses CatchPin.Key.refreshBehind(edge) for the behind slot.\n\nTest trap: in a hosted unit test, GCD's main queue never runs inside pump(). The retraction heartbeat therefore never fires and a hold's retraction never ends. Use RefreshLayerMathTests.runLoopTimers(s), a run-loop Timer schedule.\n\nLab additions:\n- -ZTronSeamInstant 1 (extra: instant)\n- -ZTronSeamClearFirstRow 1 (extra: clearrow)\n- holdgap.py --clear-row 80\n- scratchpad/s8/s4/classify.py (start/return/after per rotation)\n\nNext:\n1. M8b-s9: D77's group for the custom headerless indicator closes the rotation-start residual. Re-measure the forced bottom rotation row, where the content lands in one frame.\n2. The real 15/16 checks on the M1 lane.\n\nCleanup is done: the s4 simulators are deleted by UDID, s4/wt-before is removed, s4/dd-* is deleted and no locks are held. The recordings are kept in scratchpad/s8/s4/rec as evidence."}}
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

const RETRY_R2 = `
RETRY NOTE (2026-11-09, orchestrator): your previous attempt at this round was killed at 17:40 when the machine's disk filled (ENOSPC).
Before that it had committed on the branch: 5a10e38 (R1-RC1-1/-2/-3: a resize's reflow moves ScrollMetrics.shapeBase, hosted test),
b1a4a13 (seam lab rtw<s> extra) and a3f190c (open item 47 / R1-RC1-4: keyed .animation(nil, value:) lift memo, hosted test), and had
measured seam-lab lanes fx2d-27a / 27b / 175 (scratch ${S8}/fix2, [fix2] lines in ${S8}/PROGRESS.md). Do not redo that work: check
git -C ${WT} log fa4278b..HEAD and git status first (the worktree should be clean; a diagnostics strip was in progress in ${S8}/fix2,
not in the repo), then finish what this round still owes: any remaining findings below not covered by those commits, the unit suites
you touched on 27.0 and 17.5, the demo UI suites (3 lanes, UI lock), docs/progress/M8b-s8.md, SPEC S9/S10, Orchestration.md; report
all commits of this round including the three above. DISK: about 6 GB free machine-wide. Before every build check df -h /private/tmp
and wait (until-loop) while it is under 8 GB; keep one derived-data dir at a time and delete it after each lane; delete recordings'
movies once their frames are extracted. Two D76 cost-round agents (cost5-A, cost5-E) share the machine and the locks.`
phase('Fix')
for (let round = 1; round <= 2 && (todo.length || lowTodo.length || newFails.length || (round === 1 && blockedBuilds.length)); round++) {
  const fx = await agent(`${COMMON}${RULES2}${RESUME_NOTE}
Fixer, round ${round}, batch M8b-s8.${round === 2 ? RETRY_R2 : ''} Confirmed findings (fix each: reproduce, smallest patch, regression test, re-measure on the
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
