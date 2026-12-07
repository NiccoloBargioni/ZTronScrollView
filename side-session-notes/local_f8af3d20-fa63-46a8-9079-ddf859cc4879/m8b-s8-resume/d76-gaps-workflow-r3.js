export const meta = {
  name: 'd76-gaps',
  description: 'D76 (accepted): close the four open gaps of the crisp-header design before M8b-s9 (probe accessibility, the s 1.16 text phase, redraw cost, 17.5 rest identity), one spike at a time, then an adversarial re-measurement',
  phases: [
    { title: 'Spike', detail: 'A probe accessibility (D76 + D77′ + D31 anchor), B text phase, C redraw cost + 17.5 rest identity; strictly one at a time' },
    { title: 'Verify', detail: 'independent skeptic re-measures A-C and their combination, runs the rows section 11 skipped, writes section 12' },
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

const A = `${COMMON}
YOUR LABEL: gap-A (simulator prefix gA-). GAP A: THE PROBES MUST ADD NOTHING TO THE ACCESSIBILITY TREE (section 11.2 C10, 11.5 item 3).
Measured: with the engine on, the XCUI tree at a 60 pt hold gains two zero-size "Other" elements per header, the two probes' hosts
(27.0 preferred / forced at {-50.2, 62} and {0, 62}; 17.5 at {-49.1, 59} and {0, 59}); everything else is identical. These FAILED:
isAccessibilityElement = false and accessibilityElementsHidden = true on the probe UIView; SwiftUI .accessibilityHidden(true) on both
representables (-ZTronVerifyProbeA11yHidden 1); the library's idiom .accessibilityRepresentation { Color.clear.accessibilityHidden(true) }
+ .accessibilityHidden(true) (flag value 2: the elements stay, at {0,0,0,0}); the same flags on the probe's hosting superview (value 3).
REQUIRED: the XCUI tree (elements, types, identifiers, labels, frames, order) identical to the engine-off build in the same scenario,
at rest and at holds, on 27.0 preferred, 27.0 forced and 17.5 (plus one 18.x and one 26.x smoke); an app-side walk of the UIKit
accessibility hierarchy from the key window (accessibilityElements / accessibilityElementCount / accessibilityElement(at:), the
containers and their order) identical as well; AND the probes keep working: their layoutSubviews still runs in the frame's commit
(the r3 per-frame checker -ZTronVerifyFrames: 0 frames off 1:1 at holds and pulls), the clip lookup still finds the header clip
(hops 2, 0 misses, 0 boundary refusals), counters content.body / header.builder / header.content stay 1 / 1 / 1, hit testing in the
header unchanged, and rest screenshots 0 px against the engine-off build.
Untried leads (measure them, and anything better you find): isHidden = true on the probe's own UIView and/or its host view (does
SwiftUI reset it? does layoutSubviews still run? does the superlayer walk still work?); SwiftUI .hidden() or .opacity(0) on the
representable; .accessibilityElement(children: .ignore) + .accessibilityHidden(true) on a wrapper around the probe; the probe placed
inside a container SwiftUI already keeps out of the tree; accessibilityElements = [] or accessibilityContainerType on the host; a
UIViewControllerRepresentable; ONE probe instead of two (replace the outer boundary probe by another public check that refuses a clip
containing anything outside the header); a probe that exists only while the header is magnified (alone this is not a fix: the tree
still differs while pulled).
ALSO, same requirement, two other probes:
 (1) D77′'s NeutralGroupProbe (user ruling D77, 2026-11-03; design ${WT}/docs/design/M8b-s8-i29-blend-slidebehind.md sections 5.2 and
     5.6; spike "${R}/s8-spikes/i29-blend-slidebehind/spike/spike.diff", base in base.txt there; the code at ${BASE} is identical to that
     base unless base.txt says otherwise): a 0 x 0 UIViewRepresentable inside the iOS 15-16 content group (the forced lane here). If
     the spike diff does not apply beside the r3 patch, build the minimal equivalent placement yourself. Measure whether it adds
     elements and whether the winning recipe removes them.
 (2) The SHIPPED D31 anchor UIKitTouchObserverAnchor (${WT}/Sources/ZTronScrollView/Gesture/UIKit/UIKitTouchObserver.swift around
     line 94; active on iOS 15-16, and on this host with -ZTronForceUIKitObserver 1, with and without -ZTronForceAllFallbacks):
     compare the XCUI tree with the observer forced on versus off. If it adds elements, that is a pre-existing parity defect of
     shipped code: report it under preexisting with numbers, and say whether the same recipe fixes it.
If the recipe writes a property or uses an API that section 5.2 / 5.3 do not allow (for example isHidden), set ruleTextChanges and
give the exact rule-text delta: the user accepted section 5's text and must see any change. Write down what a real 15.0 / 16.0 run
and a VoiceOver check on a device must confirm.
`

const B = `${COMMON}
YOUR LABEL: gap-B (simulator prefix gB-). GAP B: THE TEXT PHASE OUTLIERS (section 11.2 C2 and C3, 11.5 item 4).
Measured: in the twelve-size table 11 of 12 sizes are within 1.05 of native, but s 1.16 is x1.293 horizontally (all-edge x1.107);
there the store is exactly 1:1 (store / on-screen 1.000000 in the layout phase, 0.998 in the tick phase), yet the stem edge is
1.458 px against native 1.128 px (the text at rest: 1.323 px), so it is not resampling and the planned 1:1 test cannot change it.
Native text itself moved by +-0.12 pt is more than 5 % off at 4 of 12 sizes (x0.932-1.064): A1's 1.05 bound lies inside native's own
phase spread. Worst mid-animation frame: 27.0 preferred, s 1.461, x1.05-1.06 against native at the neighbouring sizes (x1.04
against the widest native of +-0.12 pt). The meter measures 10-90 % edge widths ("${R}/edges.py").
FIND THE CAUSE AND FIX IT, or prove it cannot be fixed. Hypotheses to test with measurements (and any better one):
 (h1) sub-pixel PHASE: the store's on-screen origin sits at a fractional device pixel, so every glyph edge straddles pixels. Measure
      that fraction per size from the presentation tree, correlate it with the ratio across the twelve sizes and the bursts, and try
      snapping the drawn store to the device grid with the allowed properties only (contentsRect with nearest filtering, the existing
      tie bias widened, the store bounds rounding). Mind the user's seam rules: a snap that moves the drawn text frame to frame must
      not show as a lateral jitter (seam lab lateral <= 1 pt, no 60 Hz step >= 0.5 of the change) and must vanish at s = 1.
 (h2) OPTICAL SIZE: native text laid out at the magnified point size may use another optical size of the system font (SF switches
      design around 20 pt) and so other stems, while .keepTextMagnified by definition draws the resting glyph magnified. Then
      "native at the magnified size" is the wrong reference for this case. Measure a second reference that is the resting glyph
      magnified crisply (for example the same text drawn through drawingGroup at the magnified scale, i28's dg2, or an ImageRenderer
      at scale 3*s; use whichever is crisp by construction) and compare the engine with BOTH references at all twelve sizes.
 (h3) CoreText rasterization at a non-integral contentsScale (3*s) against native's integral 3x with a larger font.
DELIVER: the cause with evidence; the fix (or the proof); and the acceptance A1 rewritten precisely so that it is the user's bar
("as crisp as native", no blur accepted) yet measurable: for example every size and every burst frame inside native's own
+-0.12 pt envelope against the right reference. Run the twelve-size table and fast / normal pull and release bursts on 27.0
preferred, 27.0 forced and 17.5, before and after the fix, and check that the fix keeps rest identity (0 px against the engine-off
build) and the counters (1 / 1 / 1).
`

const C = `${COMMON}
YOUR LABEL: gap-C (simulator prefix gC-). GAP C: REDRAW COST, AND 17.5 REST IDENTITY (section 11.2 C15 and C4, 11.5 items 6-8).
(1) COST. Measured on the 27.0 simulator: visit + writes per pulled frame median 0.10-0.23 ms, p95 0.31-1.51, max 2.04 ms; the redraw
    the engine causes (D69 never redraws while pulled) adds 0.46 ms median / 0.94 max for a text header, and for a 12-sentence
    paragraph header 1.54 / 2.30 at s 1.5 and 2.00 / 5.38 at s 2.5; total at s 2.5 p95 3.83 ms, max 5.73 ms. Memory (phys_footprint,
    paragraph): +1.28 MB at s 1.5, +4.07 MB at s 2.5; after release 0.7 MB above rest (one sample). Pacing: DES 0 hitches in 3 fast
    pulls; DESL 1 hitch of 33-36 ms in 2 of 3; collapses 1 hitch in 3 with the probes against 0 in 3 unpatched (simulator noise level,
    not evidence either way).
    TARGET (A9, counting visit + writes + redraw): p95 <= 2 ms and max <= 4 ms per pulled frame on the paragraph at s 1.5 and 2.5 and
    the text header; no extra dropped frames (interleaved pacing runs against engine off); stores <= s^2 x rest + 5 %; memory back to
    rest after release. Without losing crispness: the result must still meet spike B's A1 (below) in every frame, including bursts.
    Lead (not measured): redraw only at DENSITY STEPS: quantize the density written during a continuous pull so that the bilinear
    resampling between two steps stays inside native text's own phase spread (spike B's envelope), with hysteresis so a held pull
    never toggles; count redraws per second and measure cost and crispness per step size. Other leads: skip layers that are clipped
    or off screen; skip layers whose density would change by less than the step. Also estimate how the cost scales to iOS 15 on old
    hardware (A11-A12 class) and what the real-device check must measure.
(2) 17.5 REST IDENTITY. Measured: group E of the seam-lab extras (a 12 degree rotationEffect Text and a scaleEffect(0.75) Text) after
    a release differs from the unpatched build by 2 px at 1/255 (pt x 165-171, y 81-82), 3 of 3 runs, still there 12 s later; D69
    against unpatched is 0 px. isOneToOne refuses those layers' filters, but their density is still raised and later restored, and
    the redraw after the restore probably lands 1/255 off (not isolated). Find the cause and fix it: for example leave the density of
    layers isOneToOne refuses alone (then measure how they look held, against D69 and against the references), or prove the
    restored redraw identical. Required: 0 px after release on 27.0 preferred, 27.0 forced and 17.5, every extras group, 3 runs each.
`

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
    preexisting: { type: 'array', items: { type: 'string' } },
    newRisks: { type: 'array', items: { type: 'string' } },
    docUpdated: { type: 'boolean' },
  },
  required: ['verdict', 'perGap', 'combination', 'skippedBefore', 'ruleTextChanges', 'preexisting', 'newRisks', 'docUpdated'],
}

const A_RETRY = `
RETRY NOTE (2026-11-04). Your first run (agent acf15cd5edaf611bb) died at 01:24 on a network drop (API server unreachable), not on
a finding. Reuse its work, do not repeat it. Its progress lines are the 'gap-A' lines of "${RG}/PROGRESS.md"; what it measured:
 - In-process AX walk on 27.0 preferred: SwiftUI resets accessibilityElementsHidden to 0, and the probes are the UIViews themselves in
   the header node's accessibilityElements. Candidate repE = .accessibilityRepresentation { EmptyView() } on both representables: the
   walk is identical to engine-off at rest / h60 / h120 and the engine still works (hops 2, 0 misses / refusals). .hidden() removes
   the probe from the window; ah / repC / igh / repEH / op0 / uihid / elems still add nodes.
 - XCUI on 27.0 preferred (13 configs) and 27.0 forced (17 configs): repE identical to off at rest / h60 / h120; DES +2 zero-size
   Other; the D31 anchor +1 Other (repE: identical); D77' group probe +2 Other AND the header container frame 778 -> 240 (repE:
   identical); hit testing identical in every config; PNGs 0 px.
 - 27.0 forced: per-frame checker 0 frames off 1:1 for fix2 and repE; counters 1 / 1 / 1; lookups hops 2, 0 misses.
 - It had just switched to 17.5 (gA-175 booted, AX pref set, demo installed).
Its scratch dir ${G}/gap-A/ still holds its worktree wt/ (72ca7fc + r3 + its variants, uncommitted), cfg-*.txt, env.sh, sims.env,
bin/, out/ and dd/ (derived data); its simulators gA-27 (shut down) and gA-175 (booted) still exist: reuse them if they work, else
delete and recreate them. LEFT TO DO: 17.5 (XCUI tree diffs at rest / h60 / h120 for DES, repE, the D31 anchor forced on and D77's
probe; the per-frame checker; counters; lookups; PNGs), the 18.x and 26.x smoke runs, the VoiceOver / real-OS checklist, whether
repE changes section 5's rule text (it is a SwiftUI modifier on the probes, not a UIKit write; say so either way), the D31 anchor as
a pre-existing defect with its numbers, then gap-A.md, gap-A.patch and cleanup (worktree, simulators).
`

phase('Spike')
log('r3: the calls keep their recorded order (cache keys chain on the calls before them): A, B, C replay; A is retried only if its replay is empty.')
const a0 = await agent(A, { label: 'gap-A:accessibility', phase: 'Spike', schema: SPIKE_SCHEMA })
const b = await agent(B, { label: 'gap-B:text-phase', phase: 'Spike', schema: SPIKE_SCHEMA })
const c = await agent(`${C}
SPIKE B's RESULT (its A1 definition and fix are your crispness bar; build on its patch if it fixed the phase):
${b ? JSON.stringify(b) : 'spike B returned nothing: use section 11.5 item 4 (inside native text +-0.12 pt envelope) as the bar.'}
`, { label: 'gap-C:cost-and-rest', phase: 'Spike', schema: SPIKE_SCHEMA })
const a = a0 || await agent(`${A}${A_RETRY}`, { label: 'gap-A:accessibility-retry', phase: 'Spike', schema: SPIKE_SCHEMA })

phase('Verify')
const results = { a, b, c }
const d = await agent(`${COMMON}
YOUR LABEL: gap-V (simulator prefix gV-). You are the independent SKEPTIC. Three spikes tried to close D76's open gaps; their
structured results are below (A probe accessibility, B text phase, C redraw cost and 17.5 rest identity; patches and notes in
"${RG}"). Try to REFUTE each claim: rebuild each recipe yourself from its patch in your own worktree, re-measure the decisive numbers
on 27.0 preferred, 27.0 forced and 17.5 (XCUI tree diffs under the UI lock for A; the twelve-size table against both references and
bursts for B; interleaved cost and pacing runs and the 3-run rest identity of every extras group for C), and default to 'refuted'
when the evidence is not reproducible. Then apply A + B + C TOGETHER in one build and run acceptance A1-A10 of section 7 as amended
by section 11.5 and by the spikes: crispness, rest identity, seam lab (with header and content text rows), counters, untouched
content, platform views, per-frame staleness, container lookup, cost, and what coverage needs. Also run what section 11 could not:
the 17.5 seam rows, the 17.5 flicks and the D69 fling-hold run (seam lock + UI lock). Finally write section "## 12. Gap closure
(d76-gaps, 2026-11-04)" at the end of "${R}/d76-magnified.md" and copy the file to ${S8}/design/d76-magnified.md: per gap the
outcome, the recipe, the measurements per lane, your verdict per claim, the deltas sections 4 / 7 / 8 / 10 need (write them as
deltas in section 12, do not rewrite those sections), and SEPARATELY the exact section 5 rule-text deltas, if any, which the user must
see because they accepted section 5's text. List pre-existing defects found (present with the engine off) with numbers.
SPIKE RESULTS:
${JSON.stringify(results)}
`, { label: 'verify:gaps', phase: 'Verify', schema: VERIFY_SCHEMA })

return { a, b, c, d }
