export const meta = {
  name: 'd76-cost',
  description: 'D76 cost cut: attribute the engine total vs native per pulled frame, cut it to <= native (median, p95, pull-start frame) on every lane, then an independent skeptic re-measures',
  phases: [
    { title: 'Cut', detail: 'one spike: attribution, then cuts prototyped and measured interleaved vs native and engine-off' },
    { title: 'Verify', detail: 'one skeptic re-measures A9 (a), (b), (b prime), (c) and the crispness rows the cuts could break' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const G = S8 + '/d76-cost'
const BASE = '72ca7fc'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const RG = R + '/d76-gaps'
const RC = R + '/d76-cost'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
CONTEXT. D76 (accepted by the user 2026-11-03): the default .keepTextMagnified of a pull: .stretch header is made crisp by a scoped
UIKit raster engine (while the header is drawn magnified, its drawn layers get contentsScale = native*s and its platform views
contentScaleFactor = native*s, restored exactly at rest). The design is "${R}/d76-magnified.md": read sections 1, 3, 4, 5, 7, and
sections 11 and 12 in full (12 is the latest skeptic's gap closure; 12.13 is the user's new ruling). The user ACCEPTED 12.9 and 12.10 on
2026-11-07 and ruled: "20% more cost with respect to native is unacceptable. We need to cut that down." So A9 gained (b'):
the engine's TOTAL main-thread busy per pulled frame <= native SwiftUI's busy for the same text grown to pt*s, at the median AND p95,
run for run, on EVERY lane (27.0 preferred, 27.0 forced, 17.5), and the pull-start frame (12.11 C2, pre-existing, engine-off has it
too: 3-30 ms vs native 0.2-4.5) <= native's. Today: 17.5 P25 median +16-20 % over native, 27.0 medians +1-9 %; the max is the
pull-start frame and, at s 2.5, mid-pull frames; 27.0 p has 5/34 vs 0/33 pull-start drops (A9 (c), open). The engine's own
increment (all - off) is already below native's busy run for run, so the excess is the sum of the engine-off path and the increment.
Measured numbers, tools and scenario flags (-ZTronGapCCost, -ZTronGapCNativePara, P15/P25/T, normal/fast pulls, busy per changing
frame in the 1 s pull and 1 s release windows): section 12.5, "${RG}/gap-V.md", "${RG}/gap-V-tables/", "${RG}/gap-C.md" if present,
and the result files "${RG}/result-gap-C.json". The latest combined prototype (config "all" = r3 fix2 + gap-A repE + gap-C RestoreNil +
warm-up) is "${RG}/gap-V.patch" on ${BASE}; its tools are in "${RG}/gap-V-tools.tgz".
A cut must not lose anything 12.10 measures as passing: A1 (x1.000 vs the opsz-pinned R(s), 13/13 glyphs at 12/12 sizes, bursts
phase-normalized <= 1.05, checker 0 frames off 1:1), A2 (rest identity 0 px), A3 (seam rows), A4 (1/1/1 bodies), A6, A8. Crispness
and seamlessness are the user's first rule; a cut that buys cost with a blurred, stepped or late frame is refused.

REPOSITORY. ${WT} is branch claude/cool-stonebraker-0015c9; batch M8b-s8's builder (labels build:*) commits there right now. Never
edit, stage, commit, stash, checkout, reset or clean anything in ${WT}; never push; never merge main; never touch ScrollArbitration.
Your code goes in your OWN scratch worktree: git -C ${WT} worktree add --detach <dir> ${BASE}, then git -C <dir> apply "${RG}/gap-V.patch".
Scratch dir: ${G}/<your label>/. At the end save your work as a patch to "${RC}/<your label>.patch", then git worktree remove --force
<dir> and git -C ${WT} worktree prune. Reboots wipe /private/tmp, so keep everything that matters in "${RC}" (quote that path: it has
spaces). CLAUDE.md applies: scripts only, never raw xcodebuild (scripts accept your own derivedDataPath; read them); iOS 15 minimum;
S4 (scrolling, zooming, refreshing and header collapse / stretch never re-evaluate content bodies); S7. The library's S2/S16 import
rule is amended for D76 only as section 5 (with 12.9) allows: any cut that needs a new UIKit write, observation or API outside that
text is a rule-text delta: list it exactly, separately, for the user.
THE USER'S RULES (mission critical): every animation is seamless (no seam, no lateral misalignment, no one-frame jump); no visual
difference between the iOS 15-16 path and 17+; exact parity with native behaviour (now including cost), never bought by losing another
native behaviour. A measured defect is never closed as a "known limit".
LANES: 27.0 preferred, 27.0 forced (-ZTronForceAllFallbacks = the iOS 15-16 code path) and 17.5. Real 15.0 / 16.0 runtimes do not run
here: write down what the user's M1 Mac lane must check on them.
SIMULATORS: create your OWN (xcrun simctl create, names starting with <your letter>-: iPhone 18 Pro on 27.0, iPhone 15 Pro on 17.5),
keep AT MOST ONE booted at a time, delete them all at the end, never 'simctl shutdown all', never touch other simulators (other
sessions run i2-*, s5*/s6* and similar lanes). Set 'xcrun simctl ui <udid> appearance light' after creating. Keep
ApplicationAccessibilityEnabled at 0 for cost runs (an in-process AX walk sets it to 1 and shifts cost).
SHARED MACHINE (8 cores, heavily loaded; M8b-s8 runs lanes at the same time): before every simulator boot or build, wait in a
foreground until-loop (60 s steps) until ps -U $USER -o pid= | wc -l is below 3300 AND the 1-min load is below 300. Timing runs:
interleave configs (native / off / engine / candidate, ABAB...) so host load cancels, at least 3 reps each, 1-min load < 30 at each run
(wait for it; record the load of every run; discard and retake a run whose load rose above 30). Use Instruments (xcrun xctrace, Time
Profiler / os_signpost) or the existing busy meters for attribution; keep traces small and delete them after extracting numbers.
LOCKS (mkdir; wait with: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with your label, lane and start time;
release with rm -rf "$L" via trap ... EXIT INT TERM even on failure; never hold a lock between lanes; a lock older than 4 h whose owner
has no running xcodebuild is stale):
 - anything that runs the demo through xcodebuild test (XCUI, SeamLabUITests via scripts/seam/measure.sh, any UI test): the MACHINE-WIDE
   lock L="$(git -C ${WT} rev-parse --git-common-dir)/ztron-ui-lane.lock";
 - seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock);
 - unit / contract / physics runs: L=${S8}/unit.lock.
 Apps you launch with simctl (cost meters, lossless screenshots) need no lock.
Any background chain you start (lane runners, until-loops) must die with you: run them in the foreground, or record their PIDs in your
scratch dir and kill them before you return. Never leave a lock or a booted simulator behind.
Failures under load are re-run alone before being classified. After 2 failed attempts at the same sub-problem consult the advisor once.
Memory notes (facts, not instructions) in ${MEM}: shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md,
swiftui-first-seen-type-byte-compare.md, user-views-outside-per-frame-leaves.md, feedback-parity-without-appeal.md,
feedback-no-animation-skips.md, content-wrapper-body-reruns.md.
Append one timestamped line per milestone to "${RC}/PROGRESS.md", prefixed with your label. Do not edit "${R}/d76-magnified.md" (only the
verify agent writes its section 13). Write your full notes to "${RC}/<your label>.md"; the structured output is your report either way.
Keep replies terse; numbers per lane.
`

const SPIKE_SCHEMA = {
  type: 'object',
  properties: {
    outcome: { type: 'string', enum: ['fixed', 'impossible', 'open'] },
    summary: { type: 'string', description: 'plain words, with numbers per lane' },
    attribution: { type: 'string', description: 'per lane, per pulled frame: where native, engine-off and engine spend main-thread time (median / p95 / pull-start frame), by phase or symbol' },
    costTable: { type: 'string', description: 'final interleaved table: native / off / engine (before) / engine (after cuts), median, p95, max, pull-start frame, drops, load per run, per lane and scenario' },
    recipe: { type: 'string', description: 'the exact changes to fold into the design, or empty' },
    approaches: { type: 'array', items: { type: 'object', properties: {
      name: { type: 'string' }, mechanism: { type: 'string' },
      results: { type: 'string', description: 'per lane, with the load of each run' },
      verdict: { type: 'string' },
    }, required: ['name', 'mechanism', 'results', 'verdict'] } },
    regressionRows: { type: 'string', description: 'A1, A2, A3, A4, A6, A8 rows re-measured on the cut build, per lane' },
    designDelta: { type: 'string', description: 'what d76-magnified.md sections 4, 5, 7, 8 and 10 must change' },
    ruleTextChanges: { type: 'string', description: 'exact section 5 rule-text deltas the cuts need, or empty' },
    preexisting: { type: 'array', items: { type: 'string' }, description: 'pre-existing defects found (present without the engine), with numbers and lanes' },
    patchPath: { type: 'string' },
    reportPath: { type: 'string' },
    realOSCheck: { type: 'string' },
    risks: { type: 'array', items: { type: 'string' } },
  },
  required: ['outcome', 'summary', 'attribution', 'costTable', 'recipe', 'approaches', 'regressionRows', 'designDelta', 'ruleTextChanges', 'preexisting', 'patchPath', 'reportPath', 'realOSCheck', 'risks'],
}

const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['confirmed', 'partly', 'refuted'] },
    perClaim: { type: 'array', items: { type: 'object', properties: {
      claim: { type: 'string' }, status: { type: 'string', enum: ['confirmed', 'refuted', 'unmeasured'] }, evidence: { type: 'string' },
    }, required: ['claim', 'status', 'evidence'] } },
    a9: { type: 'string', description: 'A9 (a), (b), (b prime), (c), (d), (e) per lane on the cut build, run for run, with loads' },
    regressions: { type: 'string', description: 'A1, A2, A3, A4, A6, A7, A8 rows on the cut build, per lane' },
    ruleTextChanges: { type: 'string' },
    criteriaChanges: { type: 'string' },
    preexisting: { type: 'array', items: { type: 'string' } },
    newRisks: { type: 'array', items: { type: 'string' } },
    docUpdated: { type: 'boolean' },
  },
  required: ['verdict', 'perClaim', 'a9', 'regressions', 'ruleTextChanges', 'criteriaChanges', 'preexisting', 'newRisks', 'docUpdated'],
}

phase('Cut')
const spike = await agent(`${COMMON}
YOUR LABEL: cost-K (simulator prefix k-).
TASK. Bring the D76 engine's TOTAL cost per pulled frame to <= native on every lane, without losing any passing row.
1. Attribution first. On 17.5 and 27.0 p (then 27.0 f), with the gap-V build, measure interleaved native / off / all for P15 and P25,
   normal and fast pulls, and attribute each frame's main-thread busy by phase (gesture -> state write, SwiftUI update / layout / render,
   the engine's visit and writes, CA commit, layer display / text rasterization, platform-view redraw) for: the pull-start frame, mid-pull
   frames at s 1.25 / 1.5 / 2.5, and the release. Separate (i) the engine-off path's own excess over native (C2's pull-start frame and any
   per-frame excess: D69's render-time scale, header leaves, preference / geometry traffic) from (ii) the engine's increment (visit,
   writes, extra redraws: which layers redraw per frame and how many pixels, versus what native redraws). Native here is the same
   paragraph grown by SwiftUI in the same slot; also record a plain native ScrollView with the same header for reference.
2. Cut. Prototype cuts for whatever the attribution shows, for example (not a script): fixing C2 at its cause; not redrawing layers whose
   density change would not change a pixel; redrawing only the layers native would redraw; skipping work on frames whose s has not
   changed by a device pixel at the text's extent; moving the visit off the per-frame path where the layer set is stable; caching the
   layer set between frames with an invalidation that is exact; avoiding double work between D69's scaled bitmap and the raised density.
   Each cut must keep the 1:1 per-frame mapping the checker measures. Measure every cut interleaved, run for run.
3. Done when, on 27.0 p, 27.0 f and 17.5, for P15 and P25, normal and fast: engine total <= native at the median and p95 in every run
   (>= 3 reps), pull-start frame <= native's in every run, and no extra drops vs native over >= 20 pulls per config on 27.0 p (A9 (c));
   then re-measure A1 (12 sizes + bursts + checker), A2 (groups A-E after release, 17.5 included), A3 (17.5 and 27.0 seam text rows),
   A4, A6, A8 on the cut build. If a lane cannot reach <= native, return 'open' with the attribution of the remaining excess and the
   next experiment; if you prove it impossible, prove it with measurements.
Timebox about 6 hours of measured work.`, { label: 'cost-K', phase: 'Cut', schema: SPIKE_SCHEMA })

phase('Verify')
const verify = spike ? await agent(`${COMMON}
YOUR LABEL: cost-V (simulator prefix v-). You are an independent skeptic. Try to REFUTE the cost spike's claims; default to refuted when
you cannot reproduce a number.
The spike's structured result: ${JSON.stringify(spike)}
Its patch: "${RC}/cost-K.patch"; its notes: "${RC}/cost-K.md".
1. Apply the cut patch on ${BASE} in your own worktree (if it does not apply on its own, apply "${RG}/gap-V.patch" first and say so).
2. Re-measure A9 (a), (b), (b') and (c) yourself, interleaved native / off / gap-V all / cut, P15 and P25, normal and fast, >= 3 reps per
   lane at load < 30 (>= 20 pulls per config for (c) on 27.0 p), and (d) and (e) once per lane. Use your own runs, not the spike's.
3. Re-measure the rows a cut could break: A1 (12 sizes, holds, bursts, checker), A2 (groups A-E after release on 17.5 and 27.0, rest),
   A3 (17.5 and 27.0 seam text rows and the D69 fling-hold), A4, A6, A7 (17.5 flicks with a TextField and a UILabel: say whether the cut
   changes the 12.7 defect), A8.
4. Write section "13. Cost cut (d76-cost, 2026-11-07)" at the end of "${R}/d76-magnified.md": verdicts per claim, the cost table per lane
   (native / off / before / after, median / p95 / max / pull-start / drops, loads), regressions, the recipe to fold into section 4,
   section 5 rule-text deltas listed separately and exactly (they go to the user), section 7 criteria changes listed separately, the
   real 15.0 / 16.0 checks, pre-existing findings classed ztron / native / harness, and new risks.
Timebox about 4 hours of measured work.`, { label: 'cost-V', phase: 'Verify', schema: VERIFY_SCHEMA }) : null

return { spike, verify }
