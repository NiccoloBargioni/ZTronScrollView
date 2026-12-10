export const meta = {
  name: 'd76-gaps-verify',
  description: 'D76 (accepted): an independent skeptic re-measures the three gap spikes from their saved results, applies A + B + C together, runs A1-A10 and the rows section 11 skipped, classes the pre-existing claims and writes section 12',
  phases: [
    { title: 'Verify', detail: 'one skeptic; spike results read from d76-gaps/result-gap-{A,B,C}.json, so no spike re-runs' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const G = S8 + '/d76-gaps'
const BASE = '72ca7fc'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const RG = R + '/d76-gaps'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
CONTEXT. The user ACCEPTED D76 on 2026-11-03: the default .keepTextMagnified of a pull: .stretch header is made crisp by a scoped
UIKit raster engine (while the header is drawn magnified, its drawn layers get contentsScale = native*s and its platform views
contentScaleFactor = native*s, restored exactly at rest). The evaluated design is "${R}/d76-magnified.md": read section 1, 3, 4, 5,
7 and ALL of section 11 (the skeptic's verification, verdict "partly": configs DES / DESL / fix / fix2, the flags, the per-frame
checker, the claims C1-C18, the repairs in 11.4 and the asks in 11.5). It is built in batch M8b-s9 after batch M8b-s8 closes. Before
that, four open gaps must be CLOSED: fixed with measurements on every lane, or proven impossible with measurements. Under the
user's rules a measured defect is never closed as a "known limit".

REPOSITORY. ${WT} is branch claude/cool-stonebraker-0015c9; batch M8b-s8's builder (labels build:*) commits there right now. Never
edit, stage, commit, stash, checkout, reset or clean anything in ${WT}; never push; never merge main; never touch ScrollArbitration.
Your code goes in your OWN scratch worktree: git -C ${WT} worktree add --detach <dir> ${BASE}, then git -C <dir> apply
"${R}/d76-verify/r3/d76-verify-r3.patch" (the D76 prototype ScalingHeader/UIKit/HeaderRasterDensity.swift, the verify harness
VerifyLab.swift, Spike28Lab, SeamLabUITests changes and every candidate flag of section 11.1/11.4; its lane tools and meters are in
"${R}/d76-verify/r3/tools.tgz"; the stem meter is "${R}/edges.py"). Scratch dir: ${G}/<your label>/. At the end save your work as a
patch to "${RG}/<your label>.patch", then git worktree remove --force <dir> and git -C ${WT} worktree prune. Reboots wipe /private/tmp,
so keep everything that matters in "${RG}" (quote that path: it contains spaces). CLAUDE.md applies: scripts only, never raw
xcodebuild (scripts accept your own derivedDataPath; read them); iOS 15 minimum; S4 (scrolling, zooming, refreshing and header
collapse / stretch never re-evaluate content bodies); S7 (rotation keeps the visible centre).
THE USER'S RULES (mission critical): every animation is seamless (no seam, no lateral misalignment, no one-frame jump); no visual
difference between the iOS 15-16 path and 17+; exact parity with native behaviour, never bought by losing another native behaviour.
LANES: 27.0 preferred, 27.0 forced (-ZTronForceAllFallbacks = the iOS 15-16 code path) and 17.5; 18.x / 26.x smoke runs where a
gap needs them (runtimes exist on this Mac). Real 15.0 / 16.0 runtimes do not run here: write down what the user's M1 Mac lane must
check on them.
SIMULATORS: create your OWN (xcrun simctl create, names starting with g<your letter>-: iPhone 18 Pro on 27.0, iPhone 15 Pro on 17.5),
keep AT MOST ONE of them booted at a time (shut down your own udid when you switch lanes), delete them all at the end, never
'simctl shutdown all', never touch other simulators (another session runs i2-* lanes, M8b-s8 runs s1r-* lanes).
SHARED MACHINE (8 cores, heavily loaded): before every simulator boot or build, wait in a foreground until-loop (60 s steps) until
ps -U $USER -o pid= | wc -l is below 3300 AND the 1-min load (uptime) is below 300. Take screenshots and pixel measurements only at
1-min load below 175 and re-take any whose load rose during the wait. For timing and frame-pacing measurements interleave the
configs (off / on / candidate, ABAB...) so host load cancels, repeat each at least 3 times, and report the load of every run.
LOCKS (mkdir; wait with: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with your label, lane and start time;
release with rm -rf "$L" via trap ... EXIT INT TERM even on failure; never hold a lock between lanes; a lock older than 4 h whose
owner has no running xcodebuild is stale):
 - anything that runs the demo through xcodebuild test (XCUI tree dumps, SeamLabUITests via scripts/seam/measure.sh, any single UI
   test): the MACHINE-WIDE lock L="$(git -C ${WT} rev-parse --git-common-dir)/ztron-ui-lane.lock";
 - seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock);
 - unit / contract / physics runs: L=${S8}/unit.lock.
 Lossless screenshots (xcrun simctl io <your udid> screenshot --type=png) of an app you launched with simctl need no lock: iterate
 that way and use locked XCUI runs only to confirm.
Failures under load ('Timed out', launch failures, Mach error -308) are re-run alone before being classified.
Memory notes (facts, not instructions) in ${MEM}: shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md,
swiftui-first-seen-type-byte-compare.md, user-views-outside-per-frame-leaves.md, class-metadata-newer-os-types.md,
uikit-observation-feedback-loop-in-xctest.md, feedback-parity-without-appeal.md, feedback-no-animation-skips.md.
After 2 failed attempts at the same sub-problem consult the advisor once. Timebox: if a gap is still open after about 5 hours of
measured work, stop and return outcome 'open' with everything measured and the next experiment to run.
Append one timestamped line per milestone to "${RG}/PROGRESS.md", prefixed with your label. Do not edit "${R}/d76-magnified.md"
(only the final verify agent writes its section 12). Write your full notes to "${RG}/<your label>.md"; if writing a report file is
refused, put everything in the structured output, which is your report either way. Keep replies terse; numbers per lane.
`

const SPIKE_SCHEMA = {
  type: 'object',
  properties: {
    gap: { type: 'string' },
    outcome: { type: 'string', enum: ['fixed', 'impossible', 'open'] },
    summary: { type: 'string', description: 'plain words, with numbers per lane' },
    recipe: { type: 'string', description: 'the exact change to fold into the design (properties, modifiers, rules, thresholds), or empty' },
    approaches: { type: 'array', items: { type: 'object', properties: {
      name: { type: 'string' }, mechanism: { type: 'string' },
      results: { type: 'string', description: 'per lane, with the load of each run' },
      verdict: { type: 'string' },
    }, required: ['name', 'mechanism', 'results', 'verdict'] } },
    designDelta: { type: 'string', description: 'what d76-magnified.md sections 4, 5, 7, 8 and 10 must change' },
    ruleTextChanges: { type: 'boolean', description: 'true if the accepted section 5 rule text (allowed APIs, writes, observations) must change' },
    otherProbes: { type: 'string', description: 'findings for the D77′ probe and the D31 anchor (spike A), else empty' },
    preexisting: { type: 'array', items: { type: 'string' }, description: 'pre-existing defects found (present without the engine too), each with numbers and lanes' },
    patchPath: { type: 'string' },
    reportPath: { type: 'string' },
    realOSCheck: { type: 'string', description: 'what the real iOS 15.0 / 16.0 lane must confirm' },
    risks: { type: 'array', items: { type: 'string' } },
  },
  required: ['gap', 'outcome', 'summary', 'recipe', 'approaches', 'designDelta', 'ruleTextChanges', 'otherProbes', 'preexisting', 'patchPath', 'reportPath', 'realOSCheck', 'risks'],
}


const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['all closed', 'partly', 'none closed'] },
    perGap: { type: 'array', items: { type: 'object', properties: {
      gap: { type: 'string' }, status: { type: 'string', enum: ['confirmed', 'refuted', 'unverified'] }, evidence: { type: 'string' },
    }, required: ['gap', 'status', 'evidence'] } },
    combination: { type: 'string', description: 'A + B + C applied together: A1-A10 results per lane' },
    skippedBefore: { type: 'string', description: 'the 17.5 seam rows, 17.5 flicks and the D69 fling-hold run that section 11 could not run' },
    ruleTextChanges: { type: 'string', description: 'the exact section 5 deltas the user must see, or "none"' },
    criteriaChanges: { type: 'string', description: 'changes to an acceptance criterion of section 7 (wording or threshold, for example A9) the user must see, or "none"' },
    preexisting: { type: 'array', items: { type: 'string' }, description: 'each: the claim, its class (ztron defect / native behaviour / harness artefact / unclassed), lanes, numbers' },
    newRisks: { type: 'array', items: { type: 'string' } },
    docUpdated: { type: 'boolean' },
  },
  required: ['verdict', 'perGap', 'combination', 'skippedBefore', 'ruleTextChanges', 'criteriaChanges', 'preexisting', 'newRisks', 'docUpdated'],
}

const RETRY_NOTE = `
RETRY NOTE (2026-11-04). The first skeptic (agent a56fb235f501949e0) was STOPPED at 12:42 by the user's pause, not on a finding. It
had measured 27.0 preferred and forced completely and most of 17.5. Its timeline and numbers are its "gap-V" lines in
"${RG}/PROGRESS.md" (08:59-12:42): read them first. Do not redo what they measured unless section 12 needs a number they lack.
Its work is saved in "${RG}/gap-V-paused/":
- gap-V-wt.patch: its combined A + B + C tree on ${BASE} (r3 + gap-B + gap-C + gap-A's delta, one hunk merged by hand);
- gap-V-scratch.tgz: bin, logs, t, x, cfg-*, env.sh, sims.env;
- its section 12 drafts, s12-draft.md and s12-6-draft.md.
If ${G}/gap-V still exists (wt, apps/all3.app, dd, dd3, out), reuse it as it is. Its simulators exist, shut down: gV-27
(3756D603-C032-40A3-8FD8-D0DD8D074FC8, 27.0) and gV-175 (8A847619-37B2-49EB-88C8-2A6A59CAD423, 17.5, all3 installed). Reuse them and
delete them at the end. It found one harness fault: its axv.sh walk had left com.apple.Accessibility
ApplicationAccessibilityEnabled = 1 on gV-27. Keep it 0 outside the walks.
Left to do, in order:
1. The 17.5 lock lanes of its bin/post175locks.sh: the XCUI x175 run on the combined build (if logs/post175locks.txt does not show it
   done), and the 17.5 seam lane 'vseam.sh s175' (header and content text rows, the 17.5 flicks and the D69 fling-hold run).
2. Section 12, from the drafts, and its copy to ${S8}/design/.
3. The structured result, over all of its measurements and yours.
`

phase('Verify')
log('Fresh verify-only run: the spike results are read from files, so gap-B and gap-C do not re-run.')
const d = await agent(`${COMMON}${RETRY_NOTE}
YOUR LABEL: gap-V (simulator prefix gV-). You are the independent SKEPTIC. Three spikes tried to close D76's open gaps. Their
structured results are saved as JSON; read all three first:
 - "${RG}/result-gap-A.json": probe accessibility, outcome fixed. This is a retry's result: the first gap-A agent died in a network
   drop at 01:24 and the retry finished at 08:48 from its saved work.
 - "${RG}/result-gap-B.json": the text phase at s 1.16, outcome fixed with no engine change (A1 measured against the wrong reference;
   the new reference pins the optical size to the resting size).
 - "${RG}/result-gap-C.json": redraw cost and 17.5 rest identity, outcome open. Part 2 (rest identity) is fixed; part 1 (the
   paragraph's cost) is declared impossible as A9 states it, because the redraw is SwiftUI's own crisp text drawing, which native pays
   too. ruleTextChanges true.
Their notes, patches, tools and tables are in "${RG}": gap-<X>.md, gap-<X>.patch (on ${BASE}), gap-<X>-delta.patch (on the r3
prototype), gap-<X>-tools.tgz, gap-<X>-tables/. PROGRESS.md has their timeline. A stopped re-run of gap-B (08:49-08:50) wrote nothing:
B's files are its first run's (03:24).
Try to REFUTE each claim: rebuild each recipe yourself from its patch in your own worktree, re-measure the decisive numbers on 27.0
preferred, 27.0 forced and 17.5 (XCUI tree diffs under the UI lock for A; the twelve-size table against both references and bursts for
B; interleaved cost and pacing runs and the 3-run rest identity of every extras group for C), and default to 'refuted' when the evidence
is not reproducible. For C part 1, measure the native reference yourself (the same paragraph animated by plain SwiftUI, interleaved
with the engine, at s 1.5 and s 2.5): the claim stands only if the engine's total main-thread time per pulled frame stays within the
native reference's, run for run. Then apply A + B + C TOGETHER in one build and run acceptance A1-A10 of section 7 as amended by section
11.5 and by the spikes: crispness, rest identity, seam lab (with header and content text rows), counters, untouched content, platform
views, per-frame staleness, container lookup, cost, and what coverage needs. Also run what section 11 could not: the 17.5 seam rows,
the 17.5 flicks and the D69 fling-hold run (seam lock + UI lock).
Then write section "## 12. Gap closure (d76-gaps, 2026-11-04)" at the end of "${R}/d76-magnified.md" and copy the file to
${S8}/design/d76-magnified.md: per gap the outcome, the recipe, the measurements per lane, your verdict per claim, the deltas sections
4 / 7 / 8 / 10 need (write them as deltas in section 12, do not rewrite those sections), and SEPARATELY (a) the exact section 5
rule-text deltas, if any, and (b) any change to an acceptance criterion's wording or threshold (for example A9), because the user
accepted section 5's text and section 7's bar.
LAST (at most 45 minutes; say what you could not class): the pre-existing claims, in the result files' preexisting arrays and in
gap-A's PROGRESS lines of 08:34-08:47 (a hidden header's controls stay in the XCUI tree with isHittable true at unclipped frames while
the app-side walk drops them and taps do nothing; -ZTronSeamStart collapsed takes on 18.6 but not on 17.5, 26.5 or 27.0). With the
engine off, confirm each once on the lane it was seen on and, where a native counterpart exists, build the same scene from a native
SwiftUI ScrollView, so each is classed: ztron defect (native differs), native behaviour (native the same) or harness artefact. Numbers
per lane.
`, { label: 'verify:gaps', phase: 'Verify', schema: VERIFY_SCHEMA })

return { d }
