export const meta = {
  name: 'd76-magnified-eval',
  description: 'D76: evaluate a crisp .keepTextMagnified stretch (pure SwiftUI first, then a scoped UIKit raster path): two spikes, the evaluated design, an adversarial re-measurement',
  phases: [
    { title: 'Spike', detail: 'pure-SwiftUI lens and scoped-UIKit lens in parallel, measured on three lanes' },
    { title: 'Design', detail: 'pick the approach, the D76 option API, the evaluated design doc' },
    { title: 'Verify', detail: 'independent re-measurement that tries to refute the design' },
  ],
}

const WT = '/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6'
const SP = '/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad'
const S8 = SP + '/s8'
const E = S8 + '/d76-eval'
const BASE = '72ca7fc'
const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const MEM = '/Users/admin/.claude/projects/-Users-admin-Documents-ZTronScrollView/memory'

const COMMON = `
Repository worktree: ${WT} (branch claude/cool-stonebraker-0015c9 at ${BASE}; code identical to 09226f4). This is an EVALUATION:
do not edit or commit anything in ${WT}, never push, never merge main, never touch ScrollArbitration. Spike code goes in your own
scratch worktree (git -C ${WT} worktree add <dir> ${BASE}; remove it with git worktree remove --force + prune at the end, after saving
what matters as a patch). Scratch dir: ${E}/<your label>. Reboots wipe /private/tmp: copy reports and patches you write to "${R}"
too (quote that path: it contains spaces). CLAUDE.md applies (scripts only, never raw xcodebuild; iOS 15 minimum; S4: scrolling,
zooming, refreshing, header collapse/stretch/fade never re-evaluate content bodies; S7: rotation keeps the visible centre).
THE USER'S RULES (mission critical, 2026-11-02): every animation is seamless (no seam, no lateral misalignment, no one-frame jump);
no visual difference between the 15-16 path and 17+; a blur, jump or look difference is never closed as a documented limit: it is
fixed, or proven impossible with measurements. Contested behaviour becomes an API option with a default.
Seam-lab PASS: |seam| <= 1 pt, lateral <= 1 pt, no 60 Hz step >= 0.5 of the change.
LANES: 27.0 preferred, 17.5, and 27.0 forced (-ZTronForceAllFallbacks = the iOS 15-16 code path; real 15/16 runtimes do not run on
this host; the user's M1 Mac will confirm 15.0/16.0 later, so write down what a real 15.0/16.0 run must check). Create your OWN
simulators (simctl create: iPhone 18 Pro on iOS 27.0, iPhone 15 Pro on iOS 17.5), your own derivedDataPath under your scratch dir;
delete both at the end; never 'simctl shutdown all'; stagger lane starts; run long commands in the background and wait with
foreground until-loops; check 'uptime' and treat recordings made at load > ~300 as suspect (re-run them).
SHARED MACHINE: batch M8b-s8 (labels design:*, later plan/build:*) runs in this same session at the same time and uses the same
locks. Process budget: before booting a simulator or starting a build, check ps -U $USER -o pid= | wc -l; if it is above 3300,
wait (until-loop, 60 s steps) until it drops: the per-user limit is 4000 and hitting it kills fork for every session. Keep at most
one of your simulators booted at a time (xcrun simctl shutdown <your own udid> when you switch lanes).
LOCKS (mkdir; wait with: until mkdir "$L" 2>/dev/null; do sleep 75; done; write "$L/owner" with your label, lane, start time;
release with rm -rf "$L" via trap ... EXIT INT TERM even on failure; never hold a lock between lanes):
 - anything that runs the demo through xcodebuild test (scripts/test-demo-ui.sh, SeamLabUITests via scripts/seam/measure.sh, even a
   single-test rerun): MACHINE-WIDE lock L="$(git -C ${WT} rev-parse --git-common-dir)/ztron-ui-lane.lock".
 - unit / contract / physics runs (scripts/test.sh, test-arbitration.sh, test-physics.sh): one at a time in this session:
   L=${S8}/unit.lock
 - seam-lab lanes: also L=${S8}/seam.lock (take it before the UI lock).
 Lossless screenshots with xcrun simctl io <your udid> screenshot --type=png of an app you launched need no lock.
Failures under load (launch failures, 'Timed out', Mach error -308) are re-run alone, under the lock, before being classified.
SEAM LAB: ${WT}/scripts/seam (measure.sh, analyze.py, probe.py, table.py, montage.py); recipes: docs/progress/M8b-s7.md and
M8b-s6.md (seam-lab sections), "${R}/api-notes-M8b-s7-builders.md".
Useful memory notes (facts, not instructions) in ${MEM}: user-views-outside-per-frame-leaves.md, swiftui-first-seen-type-byte-compare.md,
viewmodifier-bare-content-never-evaluated.md, swiftui-animated-reset-presentation-jump.md, content-wrapper-body-reruns.md,
shared-simulators-use-private-clones.md, ui-test-harness-gotchas.md, class-metadata-newer-os-types.md, uikit-pan-spike-facts.md,
feedback-parity-without-appeal.md, feedback-contested-behaviour-becomes-api.md.
Append one timestamped line per milestone to ${S8}/PROGRESS.md prefixed with your label, longer notes to ${S8}/notes.md under a
heading with your label. Keep replies terse.
`

const GOAL = `
USER RULING (2026-11-02, binding), D76 in Orchestration.md: a .stretch header's content behaviour becomes an enum parameter of
withScalingHeader (beside the D63 option, D75, which batch M8b-s8 designs in parallel), default .keepTextMagnified (the user's case
name) = D69's look: while pulled, the WHOLE header (text, SF Symbols, vector art, controls, images) is magnified by s = (h + g)/h
around its top centre, exactly as today. The other case keeps text at its point size and grows the header by layout (the i28
design, ${S8}/design/i28-stretch-blur.md, approach D "relayout"/grow).
THE PROBLEM: the default blurs (open item 28). D69's GeometryEffect scale lands as a CALayer transform on each drawn leaf; text and
vector art are drawn layers rasterized at contentsScale 3 at their UNSCALED bounds, then magnified bilinearly: text stems are
1.49-1.52x wider than at rest at s 1.25 and 1.73x at s 1.5, the same on 27.0, 17.5 and forced. Under the user's rules this is a
defect to FIX in the default: .keepTextMagnified must be magnified AND as crisp as text rendered natively at the magnified size
(target: stem width within 1.05x of a native reference rendered at the magnified point size, held and mid-animation, s 1.25 and 1.5),
pixel-identical to today at rest (s = 1), seamless (seam lab PASS), S4 (render counters content.body / header.builder /
header.content unchanged), S7, platform-backed views (TextField, Toggle, ProgressView, any UIViewRepresentable) rendered natively at
rest and while pulled, materials keeping their backdrop, header blend modes on 17+ unchanged, hit testing and accessibility as
with D69, and no 15-16 vs 17+ look difference.
ALREADY MEASURED by the i28 designer (extend it, do not repeat it): ${S8}/design/i28-stretch-blur.md sections 1-3. Method: lossless
simctl PNG screenshots of the seam lab with -ZTronSeamHeaderText 1 and a steady hold (-ZTronSeamHold 1 -ZTronSeamHoldHeight 60|120
-ZTronSeamHoldProbe 0 gives s 1.25 / 1.5), the stem meter ${S8}/i28-stretch-blur/edges.py, a layer dump (-ZTronSpikeDump <s>, scratch
Spike28Lab), render counters (-ZTronSpikeCounters). Approaches A1/A2 (group changes), B1-B3 (displayScale environment, also 3*s per
frame: contentsScale stays 3) and C1-C3 (drawingGroup) fail; C3 (drawingGroup around the scale, bounds extended) is crisp and
magnified but RenderBox draws platform views as placeholders, draws materials without their backdrop, isolates 17+ blend modes, and
must be permanent (a conditional group changes the content's identity and resets its @State): refused under D74's rule (never fix
one native behaviour by losing another). The i28 scratch harness is saved as ${E}/i28-spike.patch (a diff against 09226f4 = ${BASE}'s
code; apply it to your scratch worktree; copy also in "${R}/i28-spike.patch"); its tools: ${S8}/i28-stretch-blur/edges.py, shot.sh,
fadecmp.py (copies in "${R}").
POLICY (the user, 2026-11-02, ${MEM}/feedback-parity-without-appeal.md): pure SwiftUI first; if pure SwiftUI cannot, a path using
Introspect, reflection or UIKit is allowed ONLY scoped to the failing case (here: .stretch + .keepTextMagnified while pulled), at
100 % test coverage, behind a capability and a force flag, like D31 (Sources/ZTronScrollView/Gesture/UIKit, scripts/check-uikit-scope.sh,
scripts/coverage-uikit.sh, ZTronCapability). SPEC S2 / S16 and the CLAUDE.md non-negotiables change only after the USER accepts the
evaluated design. No private API: no private selectors or ivars, no behaviour keyed on private class names (if such a check looks
unavoidable, measure an alternative and list it as a risk).
`

const SPIKE_SCHEMA = {
  type: 'object',
  properties: {
    lens: { type: 'string' },
    viable: { type: 'boolean', description: 'true only if one approach meets EVERY requirement on every lane' },
    best: { type: 'string', description: 'the best approach found, with its numbers per lane' },
    approaches: { type: 'array', items: { type: 'object', properties: {
      name: { type: 'string' }, mechanism: { type: 'string' },
      results: { type: 'string', description: 'per lane: stem ratio held 60/120 and mid-animation, rest identity, platform views, counters, seam lab, cost' },
      verdict: { type: 'string' },
    }, required: ['name', 'mechanism', 'results', 'verdict'] } },
    reportPath: { type: 'string' },
    prototypePatch: { type: 'string', description: 'path of the prototype patch, or empty' },
    risks: { type: 'array', items: { type: 'string' } },
    realOSCheck: { type: 'string', description: 'what a real iOS 15.0 / 16.0 run must confirm' },
  },
  required: ['lens', 'viable', 'best', 'approaches', 'reportPath', 'prototypePatch', 'risks', 'realOSCheck'],
}

phase('Spike')
const spikes = await parallel([
  () => agent(`${COMMON}${GOAL}
You are spiker d76:swiftui. Lens: find a PURE-SwiftUI way to keep the magnified look crisp, or prove there is none, with evidence.
Scratch: ${E}/swiftui (worktree ${E}/swiftui/wt at ${BASE}, the i28 patch applied). Measure every lead on 27.0 first; take anything
that works there to forced and 17.5. For each: stem ratio held at s 1.25 / 1.5 and mid-animation, rest identity (lossless PNG diff
against the unpatched build at s = 1: 0 px), platform views (TextField, Toggle, ProgressView in the header), render counters, and how
much of a real header it covers (Text with fixed sizes, text styles, custom fonts, SF Symbols, Shapes, images, controls).
1. Search the SwiftUI and SwiftUICore .swiftinterface files of Xcode 27.0's iOS SDK for every public API that could change the
   rasterization density of a subtree or re-rasterize it under a transform (rasteriz, contentsScale, displayScale, resolution,
   drawingGroup, compositingGroup, geometryGroup, visualEffect, layerEffect, distortionEffect, colorEffect, Canvas, GraphicsContext,
   ImageRenderer, TextRenderer, contentTransition, allowedDynamicRange, Shader, ...). List each candidate with its availability.
2. iOS 18+ TextRenderer (.textRenderer) around the header: can text be drawn as vector glyphs at the magnified scale at the place the
   magnified layout puts it, while the rest is magnified by the effect? What would 15-17 need (the same look on every OS is required)?
3. Magnification as LAYOUT plus magnified leaves: the stack laid out at (W*s, h*s) with text magnified through environment-driven
   sizes (font, dynamicTypeSize, ...): coverage of real headers, body re-runs (S4: environment reads), and geometric exactness against
   D69's magnified look (positions and sizes within 0.5 pt).
4. Any configuration that makes Core Animation re-rasterize a drawn leaf at its on-screen scale (animatable font size, contentTransition,
   transformEffect / projectionEffect / zero-angle rotation3DEffect, a scale inside vs outside groups, ...). A wrapper around the user's
   Text leaves is out of reach of the library: say so if a lead needs it.
5. Anything else you find. Stop when every lead is measured or argued impossible with evidence.
Write ${E}/swiftui/REPORT.md (copy to "${R}/d76-swiftui-REPORT.md"): table approach x lane, a verdict per approach, the overall verdict
(is there a pure-SwiftUI path meeting EVERY requirement on every lane?). Remove your worktree and simulators at the end.`,
    { label: 'd76:swiftui', phase: 'Spike', schema: SPIKE_SCHEMA }),
  () => agent(`${COMMON}${GOAL}
You are spiker d76:uikit. Lens: a SCOPED UIKit / Core Animation path that keeps D69's magnification and makes Core Animation
re-rasterize the header's drawn leaves at their on-screen scale. Scratch: ${E}/uikit (worktree ${E}/uikit/wt at ${BASE}, the i28
patch applied). Prototype it, measure it, and answer each question with numbers on 27.0, forced and 17.5:
Q1 Reach. Put a probe (public API only, e.g. a zero-size UIViewRepresentable) inside the magnified header subtree. Dump where its
   layer sits in the window's layer tree on each lane and find a robust public-API way to identify exactly the header's layer
   subtree (e.g. the nearest ancestor carrying the stretch transform, or a dedicated group boundary the library adds). Does the probe
   change the header's rendering (layer splitting; lossless PNG at rest vs the unpatched build must differ by 0 px)?
Q2 Re-raster. Set contentsScale = screen scale * s (and setNeedsDisplay) on the drawn descendant layers: crisp (stem ratio vs a native
   reference rendered at the magnified size)? Which layers must be touched and how are they recognised WITHOUT private class names
   (public properties: contents, delegate, needsDisplayOnBoundsChange, ...)? Effects on images (contents = CGImage), shape layers,
   gradients, shadows, materials (backdrop), and platform views (their layers / contentScaleFactor: a UILabel inside a TextField,
   a Toggle): pixel differences vs D69 other than sharper edges.
Q3 Persistence and timing. Does SwiftUI reset contentsScale on its own updates (per frame during an animated pull, during a held
   refresh, when the header content changes mid-pull, rotation or an app-animated resize during a hold, trait changes)? Find the hook
   that keeps the density right on EVERY drawn frame, without CADisplayLink if possible (candidates: the render-time effect's
   per-frame evaluation calling a scoped helper, a CATransaction hook, the probe's layout callbacks, KVO on contentsScale). Prove
   per-frame correctness (a per-frame layer-state log and a PNG burst through an animated pull and the release: no frame drawn at a
   stale density), and the exact restore at rest (s = 1: native contentsScale, 0 px difference).
Q4 Cost. Frame pacing during a fast pull and release on 27.0 (120 Hz) and 17.5 (steps in the seam lab, hitches), CPU per frame of
   the re-rasterization, memory of the larger backing stores. Also measure the cheaper variant: one fixed higher density for the
   whole pull (e.g. screen scale * 2 from the first pulled frame to the last) and whether its switch on and off is visible (no
   one-frame look change at the start or end of a pull). Quantised density steps only if exact per-frame density is too costly,
   with their measured visual effect.
Q5 Seamless, S4, S7. Seam-lab rows for .stretch (hold 60 / 120, animated pull and release, rotation and an app-animated resize during
   a hold, the appbanner screen) PASS on the three lanes; render counters unchanged vs the unpatched build.
Q6 Alternative worth one measurement: the header hosted in a child UIHostingController whose trait collection overrides displayScale
   (setOverrideTraitCollection, iOS 15): does SwiftUI rasterize at the trait's scale, and what it would break (environment,
   transactions and animations across the boundary, preferences, focus, accessibility). Expected to be rejected; say why with evidence.
Q7 Scope and gating: where the code lives (a UIKit directory covered by scripts/check-uikit-scope.sh), how it is active ONLY for
   .stretch + .keepTextMagnified while pulled (zero UIKit work otherwise), the capability (ZTronCapability) and a force flag for
   tests, how 100 % line coverage is reached (scripts/coverage-uikit.sh), what happens on an OS whose layer tree differs (detection,
   DEBUG diagnostics, a test that fails on a supported OS when the structure is not found), and what a real 15.0 / 16.0 run must
   confirm.
Write ${E}/uikit/REPORT.md and the prototype as ${E}/uikit/prototype.patch against ${BASE} (copies: "${R}/d76-uikit-REPORT.md",
"${R}/d76-uikit-prototype.patch"). Remove your worktree and simulators at the end.`,
    { label: 'd76:uikit', phase: 'Spike', schema: SPIKE_SCHEMA }),
])
const okSpikes = spikes.filter(Boolean)
log(`spikes: ${okSpikes.length}/2; viable: ${okSpikes.filter(s => s.viable).map(s => s.lens).join(', ') || 'none'}`)

const DESIGN_SCHEMA = {
  type: 'object',
  properties: {
    docPath: { type: 'string' },
    chosen: { type: 'string' },
    blocked: { type: 'boolean', description: 'true if no approach meets the requirements; the evidence is in the doc' },
    needsUserAcceptance: { type: 'boolean', description: 'true if the design uses UIKit, introspection or reflection' },
    api: { type: 'string', description: 'the D76 enum: type name, cases, parameter label and position, one-line doc per case' },
    userSummary: { type: 'string', description: 'at most 10 plain-language lines for the user' },
    amendments: { type: 'string', description: 'verbatim SPEC S2/S16 and CLAUDE.md amendment text the user must accept, or none' },
    buildSteps: { type: 'array', items: { type: 'string' } },
    acceptance: { type: 'string' },
    risks: { type: 'array', items: { type: 'string' } },
  },
  required: ['docPath', 'chosen', 'blocked', 'needsUserAcceptance', 'api', 'userSummary', 'amendments', 'buildSteps', 'acceptance', 'risks'],
}

phase('Design')
const design = await agent(`${COMMON}${GOAL}
You are the D76 designer. Inputs: the two spike results ${JSON.stringify(okSpikes)}; read their reports (${E}/swiftui/REPORT.md,
${E}/uikit/REPORT.md), the i28 design (${S8}/design/i28-stretch-blur.md: the grow case, with its fade fix and multi-line notes), and,
for naming and parameter placement, batch M8b-s8's D75 design if it exists (${S8}/design/d75-short-content.md; otherwise its notes in
${S8}/notes.md) and the current withScalingHeader signature in ${WT}/Sources. Choose the approach for a crisp .keepTextMagnified: a
pure-SwiftUI path only if it meets every requirement on every lane, otherwise the scoped UIKit path; if neither works, set
blocked=true and give the evidence. Do not edit or commit anything in ${WT}.
Write ${S8}/design/d76-magnified.md (copy it to "${R}/d76-magnified.md"):
1. A plain-language summary for the user (at most 10 lines): what each case looks like, what the default does, what accepting the
   design changes in the library's rules.
2. API: the enum's type name, its two cases (.keepTextMagnified is the default: keep the user's name; propose the other case's name),
   doc comments, the parameter label and its position in withScalingHeader (beside D75's), deprecation impact (none expected), the
   behaviour for pull values other than .stretch, a runtime change of the option (seamless, or applied at the next rest: backed by
   a measurement or a precise argument), interplay with fade (D70), collapse (D68) and refresh under .stretch.
3. The crisp-magnification mechanism: files and types, scope and gating (capability, force flag, check-uikit-scope.sh, coverage at
   100 %), the per-frame timing hook, the restore at rest, failure detection, iOS 15 availability, S4 / S7 impact, cost numbers.
4. If it uses UIKit, introspection or reflection: the exact proposed amendments to SPEC S2 / S16 and to the CLAUDE.md non-negotiables
   (verbatim text), scoped like D31's, that the user must accept before anything is built.
5. Build steps (each one green commit; written for the M8b-s8 architect or a follow-up batch; the grow case's steps come from the i28
   design and are not repeated), acceptance per lane (crispness <= 1.05x vs native at s 1.25 / 1.5 held and mid-animation, rest
   identity 0 px, the seam-lab rows, counters, platform views, materials, blend modes, cost), tests (unit, UI, coverage), risks, and
   the real 15.0 / 16.0 checklist.
Return the summary.`, { label: 'd76:design', phase: 'Design', schema: DESIGN_SCHEMA })

const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['confirmed', 'partly', 'refuted'] },
    claims: { type: 'array', items: { type: 'object', properties: {
      claim: { type: 'string' }, status: { type: 'string', enum: ['confirmed', 'refuted', 'unverified'] }, evidence: { type: 'string' },
    }, required: ['claim', 'status', 'evidence'] } },
    newRisks: { type: 'array', items: { type: 'string' } },
    docUpdated: { type: 'boolean' },
  },
  required: ['verdict', 'claims', 'newRisks', 'docUpdated'],
}

phase('Verify')
let verify = null
if (design && !design.blocked) {
  verify = await agent(`${COMMON}${GOAL}
You are the D76 skeptic. Try to REFUTE the evaluated design ${S8}/design/d76-magnified.md and its spike evidence (designer's result:
${JSON.stringify(design)}). Rebuild the chosen prototype yourself in a fresh scratch worktree (${E}/verify/wt at ${BASE}) from the
doc and its patch, and re-measure independently the claims that decide acceptance, on 27.0 and forced (17.5 for whatever can differ
by OS): crispness held and mid-animation at s 1.25 / 1.5 vs a native reference; rest identity vs the unpatched build; every drawn
frame of an animated pull and of the release at the right density (no blurred or stale frame); seam-lab PASS for the .stretch rows;
render counters (S4); platform views, materials, blend modes; cost. Then attack it: a header whose content changes mid-pull (a
timer-driven Text), rotation and an app-animated resize during a hold, dark mode and dynamic type changes mid-hold, background and
foreground mid-pull, two scaling headers on screen, a header containing a UIViewRepresentable, fast flick pulls, memory. For every
claim: confirmed / refuted / unverified, with numbers. Append a "Verification" section to ${S8}/design/d76-magnified.md and to the copy
in "${R}". Do not edit or commit anything in ${WT}. Remove your worktree and simulators at the end.
RESUME NOTE (lead, 2026-11-03 12:10): a first verify run was interrupted at 11:35 by a session restart. Its unfinished work (the
prototype applied at 72ca7fc plus its Spike28Lab / VerifyLab additions, 9 files) is saved as
"${R}/interrupted-2026-11-03/d76-verify-wip.patch": you may apply it in your scratch worktree to save time, but re-measure every
claim yourself. Its worktree and simulators (d76verify-27 / -175) were removed. The machine slept 2026-11-02 18:30 to 11-03 10:12,
so host-load figures from that window are unreliable.`,
    { label: 'd76:verify', phase: 'Verify', schema: VERIFY_SCHEMA })
} else {
  log('design blocked or missing: verification skipped')
}

return { spikes, design, verify }
