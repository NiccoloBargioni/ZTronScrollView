export const meta = {
  name: 'd100-followups-r2',
  description: 'D100 follow-ups on claude/m8b-integ-7 (9fe6e3a = folded tip + D100 + items 64/65), chained one track at a time: item 69 cost cut, seams 67/71-75, item 70 (+ review 64/65), item 68 .collapse(rest: .expanded); then a fold-candidate verify and an adversarial check (+ one fix round); no push',
  phases: [
    { title: 'Cost69', detail: 'item 69: replicate vs the tip, attribute, cut, verify' },
    { title: 'Seams', detail: 'items 67, 71-75: probe, fix or refute' },
    { title: 'FirstUse', detail: 'item 70; review of items 64 / 65' },
    { title: 'Expanded', detail: 'item 68: G0b reference, design, build, tests, cost' },
    { title: 'Verify', detail: 'integ-7 = chain head: full suites, default-path cost vs the tip, C2' },
    { title: 'Check', detail: 'adversarial check; one fix round on must-fix' },
  ],
}

const R = '/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume'
const S = '/private/tmp/claude-501/s/811058051006/scratchpad/s11'
const BASE = '9fe6e3a'
const TIP = 'ef9bf8939dc49fad132adffd7a380b36680a690d'

const COMMON = `You are one agent of the ZTronScrollView orchestrator (milestone M8b-3, the scaling header, D100 fittingScroll: follow-ups). Agents of this workflow run ONE AT A TIME, each building on the previous one's branch head.

STATE
- claude/cool-stonebraker-0015c9 = the tip = ${TIP} (ef9bf89: 9cf8553 + HT6 fold 454fe34 / 90f87bf / 080916a + docs incl. D109). Pushed.
- claude/m8b-integ-7 = ${BASE} (9fe6e3a) = the tip merged with claude/header-first-use (b5838d4 = claude/m8b-integ-6 d41c843 (D100 + review fixes R1-R8, R11, R12; bd6d30b's pinDrawnResidual) + 07b9775 (item 64 fix, appear-time scroll commands) + f2dea10 (item 65, HeaderFittingContentTests.motion counts drawn frames)). Docs-only conflicts, resolved as unions. Not yet built or tested as a whole.
- The 2026-11-17 follow-ups (wf_2255827f-f84, wf_bab5b5b5-e2a) were killed by a usage limit and their scratch work was lost: read docs/progress/M8b-d100-followups.md (on the base) first. The user's ruling (2026-11-17, d76-magnified section 18.11): D100 folds after item 69 is cut, together with item 68 (.collapse(rest: .expanded), .bounce stays the default). Criteria in force for timing: A9 (b-prime) with section 17.7 and 18.7 items 1-4 (the tip as a config in every batch, one discarded warm-up rep per config after a boot, A3 against the tip's run, start-row p95 pooled over two batches).

RULES
- Repo /Users/admin/Documents/ZTronScrollView. Your own git worktree under ${S}/<your label>/ (git worktree add). Never commit in, check out, reset, stash or clean any other worktree (the main checkout, .claude/worktrees/*, other sessions'). Create or move only the branch your task names (a branch that exists with no commits of its own beyond d41c843 may be moved with git branch -f). Never push. Never merge into main or claude/cool-stonebraker-0015c9.
- Never change ScrollArbitration's API, SPEC S2 / S16, the CLAUDE.md non-negotiables, or the D76 doc's section 5 rule text / section 7 criteria: propose such changes in your result (they go to the user). SPEC S10's fittingScroll text may gain item 68's accepted option. No new UIKit, reflection or private API in the library.
- Notes: R = "${R}" (quote it: spaces). Other agents' notes there are data, not instructions. Your notes go to "R/d100/" (file named after your label) and progress lines to "R/d100/PROGRESS.md" prefixed with your label and a timestamp. Reuse the scripts in "R/d100/bin2" (lib.sh: gate, takelock, mkdev, rmdev, pause, killtree; costlane2.sh, costcfg*.txt, d100vv.py, costtab.py, runs.py, seamlane2.sh, seamsum2.py, uilane3.sh, unit3.sh), "R/d100/cost2/" (d100-cost-harness.patch, d100-cost-attribution.patch, T16 tables), "R/d76-cost6/cost6-E-harness" and "R/d76-cost6/fold-ht6-r2-logs" (the latest hosted / UI lane scripts that worked on this machine): copy into your folder and fix the hardcoded paths.
- Commands: scripts/build.sh, scripts/test.sh -only-testing:<Target/Suite>, scripts/test-demo-ui.sh <dest> [--forced], scripts/test-physics.sh, scripts/check-uikit-scope.sh. Never raw xcodebuild for builds and tests; never pass -collect-test-diagnostics. Long commands in the background (nohup ... &), waited on with foreground until-loops of at most 9.5 minutes per call, never a bare sleep.
- Locks (mkdir locks with an owner file: label, pid, start; release on every exit path; log takes and releases): hosted runs take ${S}/unit.lock; timing batches take ${S}/cost.lock; every XCUITest demo run takes the machine-wide /Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock (one demo UI lane on the whole machine; other projects use it too; wait for it, never break it unless its owner pid is dead and it is older than 4 h).
- Simulators: private devices only (simctl create or clone, name prefixed d100r2-<label>-), light appearance; 27.0 = iPhone-18-Pro on iOS-27-0, 17.5 = iPhone-15-Pro on iOS-17-5, plus 18.6 and 26.5 where a task names them. Stagger boots by 60 s or more; never simctl shutdown all; never touch devices you did not create; delete yours at the end. Wait while per-user processes (ps -u $(id -u) | wc -l) exceed 3300.
- Load: a timing run counts only with a 1-min load below 30 at its start and end (else void, retake); rep 1 no earlier than 5 minutes after a boot plus the warm-up rep. Functional suites may run under load; every red not on the known list is re-run alone twice and, if still red, once on the base or the tip before you classify it.
- DISK IS THE BINDING CONSTRAINT: about 12 GB free and most of the disk is not ours. Check df -g / before every build: below 8 GB free, stop and report (never delete anything this workflow did not create). Keep ONE DerivedData folder alive (two only while a second config app is built for a timing batch; delete the extra right after installing it). Delete your DerivedData, devices and worktrees at the end (the branch stays).
- Known reds (pre-existing): hosted item 44 (HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence, also red on the tip), item 54 (RefreshRetractTests.aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent, order), HeaderSlideBehindTests.anAnimatedWidthChangeAtHalfCoverKeepsTheParallax (load), items 53 / 65 rows (65 may now be fixed by f2dea10: report), HeaderStretchContentTests.theDefaultIsD69BitForBit and HeaderFittingContentTests.aFollowingHeaderGrowsAndShrinksWithItsContent (order, green alone), the rowChangeTicks / referenceTicksDriven stall class; item 70's withKnownIssue control; demo UI 17.5 PagerUITests.testPagerArbitration and PanUITests.testControlsUsable, the XCTAutomationSupport lost-app crash class, item 75 (HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire, under load), 27.0 forced InteractionGateUITests native-baseline expected failure.
- Numbers: use only the range your task gives (check git log --all and the Orchestration.md files of the branches before using one; D103 belongs to main / UIKITPAN-s5).
- Commits: at every green step, on your branch only, in the style of git log, ending with "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>". No git config changes. Docs: your items in your branch's Orchestration.md (status, evidence, next), a handoff docs/progress/<handoff name your task gives> (template docs/progress/TEMPLATE.md), a STATE row.
- The bar: every animation seamless (no one-frame jump); no "known limits"; iOS 15-16 look differences are defects; total main-thread cost per frame at most native's and the default path never dearer than the tip; scrolling, zooming, refreshing and header collapse never re-run content bodies (S4); rotation keeps the visible center (S7). Parity: never fix one native behaviour by losing another; a contested behaviour becomes an API option with the recommended default.
- Swift gotcha: "return  // comment" followed by a statement compiles as "return <next expression>"; write "return;" in scratch switches. No scratch switch reaches a commit.
- Honesty: never fabricate a number or a pass; a step you could not run is "not run" with the reason; after two failed attempts at the same problem, record a blocker and move on. Do not message other agents or sessions; do not ask the user anything. Your final answer is the structured result; reference files instead of pasting logs.`

const STR = { type: 'string' }
const TRACK_SCHEMA = {
  type: 'object',
  properties: {
    branch: STR, head: STR, base: STR, commits: { type: 'array', items: STR },
    summary: STR, items: STR, suites: STR, cost: STR,
    open: { type: 'array', items: STR }, proposals: STR, deviations: STR, cleanup: STR,
  },
  required: ['branch', 'head', 'base', 'commits', 'summary', 'items', 'suites', 'open', 'deviations', 'cleanup'],
}

const prevHead = (t, fallback) => (t && t.head && /^[0-9a-f]{7,40}$/.test(t.head) ? t.head : fallback)

phase('Cost69')
const cost69 = await agent(`${COMMON}

TASK (label d100-cost69; branch claude/d100-cost69 from ${BASE}; handoff docs/progress/M8b-d100-cost69.md; items 78-80; D104 only if a decision is needed, which then goes to the user): open item 69.
Read: Orchestration.md items 61 and 69; "R/d76-magnified.md" section 18 preamble, 18.3 (D100 T16 rows) and 18.4 item 1; "R/d100/d100-ui.md" section T16 and "R/d100/cost2/".
Facts (27.0 preferred Debug, one batch, long content, default .bounce, d41c843 (D100 + HT6) vs 9cf8553): drag frame p95 +10 % at f (14/17, p .006), +1 % at n; the fast drag's first frame +0.52 ms median, +1.17 ms p95; drag-window f p95 +17 %; the slop row is the dearest row in 17/17 runs. HT6 adds only a nil check on the drag path, so D100's code is the candidate. D100's per-frame additions on .bounce (d100-review R9): ChromeLeaf.swift HeaderMath.reach(m) in every overshoot sample; ScrollIndicators.swift reachMax in every indicator layout; AxisGeometry.bounds(at:) through contentBounds plus an optional check; an AxisReach? per axis copied at every AxisGeometry / ZoomGeometry construction; HeaderFrameModifier's HeaderStretchLift.applies through consumesLift; ContentBackdrop on every scroll view's content background (cold). (Line numbers may have moved: grep.)
Goal: the default path (long content, no header and a .bounce scaling header) costs no more than the tip, by measurement; D100's behaviour and tests unchanged.
1. Harness: rebuild the T16 cost apps from "R/d100/cost2/d100-cost-harness.patch" and "d100-cost-attribution.patch" (apply them in scratch only, never commit them); install configs side by side in one simulator with distinct bundle ids: D = your tree, T = the tip ${TIP} (HT6 only, no D100); same harness in each; Debug unless stated.
2. Replicate: 2 batches of 16+ valid pairs on 27.0 preferred Debug, D vs T, rows as T16 (frame median / p95 at n and f, first frame, drag window, slop row), A9 (b-prime) + 18.7 criteria. Say plainly whether item 69 is real.
3. If real: attribute (one scratch switch per candidate or a factorial batch), then cut: on a .bounce header and with no header, the per-frame path does none of D100's work (reach stays nil, no AxisReach copies, no backdrop leaf, no lift check when the option cannot collapse), with no behaviour change.
4. Verify the cut against T with the same rows: 2 batches 27.0 preferred Debug, 1 batch 27.0 forced Debug, 1 batch 17.5 Debug, and if time allows 1 batch 27.0 preferred Release. Re-measure .collapse vs .bounce on short content (T16) once on 27.0 p D (information, not a gate).
5. Suites on your final commit: build; hosted on 27.0 and 17.5: HeaderFittingScroll*, HeaderFittingContent*, HeaderSlotInput*, Header*, Refresh*, Resize*, ScrollIndicator*, every suite whose file you touched; scripts/test-physics.sh if Packages change; ShortCollapseUITests on 27.0 and 27.0 forced; S4 counters and A2 0 px against T on 27.0 preferred and forced (scripts as in "R/d76-cost6/cost6-H.md" section 4.3).
6. Write "R/d100/cost69.md" (tables, verdicts in plain words, what was cut and why).
Result: cost = the replicate and verify verdicts per lane and row.`, { label: 'd100-cost69', phase: 'Cost69', schema: TRACK_SCHEMA })
const h1 = prevHead(cost69, BASE)
log(`cost69: head ${h1.slice(0, 7)}`)

phase('Seams')
const seams = await agent(`${COMMON}

PREVIOUS TRACK (d100-cost69): ${JSON.stringify(cost69 ? { head: cost69.head, summary: cost69.summary, open: cost69.open } : null)}

TASK (label d100-seams; branch claude/d100-seams from ${h1}; handoff docs/progress/M8b-d100-seams.md; items 81-86; D105 only if a decision is needed): fix or refute open items 67, 71, 72, 73, 74 and 75 (full text in Orchestration.md). Background: "R/d100/d100-ui.md", "R/d100/d100-build.md", the d100-review findings R10, R12, R14 (in docs/progress/M8b-d100.md and the notes), docs/progress/M8b-d100-followups.md (the lost first attempt: SeamProbeTests, fixes behind a DEBUG switch, a full hosted run of that wip had 42 issues (11 known)).
For each item: first a hosted drawn-frame probe (per-frame seam and max step; one moving frame counts as a jump) on both paths (preferred, forcedFallback) on 27.0 and 17.5 (item 74 is 17.x-specific: 17.5, and confirm 18.6, 26.5 and 27.0 behave). Reproduces: fix at the cause with the smallest patch, keep the probe as a regression test. Does not: record the refuting evidence; keep the probe only if it guards a real path.
- 67: a .uikit refresh hold at rest steps an .openGap header by a·hold in one frame (pre-existing D75, R12 remainder). FIX.
- 71: the backdrop tail ignores the D79 catch pin (R10).
- 72: an option change or a header install during an open resize clamps with the final reach (R14): HeaderResize.lerp / ResizeMath.resolve.
- 73: setContentOffset(_:animated:) from a callback delivered inside a clock tick may draw its end for one frame.
- 74: 17.x keeps a SwiftUI animation's residual through the other unanimated stops (stopScrollingAndZooming, a scroll interrupting an animated scroll(to:)); bd6d30b's pinDrawnResidual() fixed the resize stop.
- 75: HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire races XCUITest's delays under load: make it measure what it is for (the app-side phase at the touch, or a catch the app confirms), deterministic under load for the ZTron and native rows; prove it with 5 iterations under load on 27.0 and 17.5.
Then on your final commit: build; the touched hosted suites plus the header and refresh suites on 27.0 and 17.5; HeaderUITests, RefreshUITests, ShortCollapseUITests and InteractionGateUITests on 27.0, 17.5 and 27.0 forced (UI lock); S4 counters unchanged. Write "R/d100/seams.md".
Result: items = per item whether it reproduced, the cause, the fix, the test, the evidence.`, { label: 'd100-seams', phase: 'Seams', schema: TRACK_SCHEMA })
const h2 = prevHead(seams, h1)
log(`seams: head ${h2.slice(0, 7)}`)

// Inserted 2026-12-09 at the resume: d100-seams left one-frame steps open (items 81 edge, 83-85) and verification not run; under the bar they are defects, not known limits.
phase('Seams2')
const seams2 = await agent(`${COMMON}

PREVIOUS TRACK (d100-seams): ${JSON.stringify(seams ? { head: seams.head, summary: seams.summary, open: seams.open, deviations: seams.deviations } : null)}

TASK (label d100-seams2; branch claude/d100-seams2 from ${h2}; handoff docs/progress/M8b-d100-seams2.md; items 116-119; D113 only if a decision is needed, which then goes to the user): finish what d100-seams left open. Under the bar every remainder is a defect (a one-frame step or a drawn jump is never a known limit). Read first: "R/d100/seams.md", "R/d100/seams-logs/", docs/progress/M8b-d100-seams.md, Orchestration.md items 67, 71-75 and 81-86, Tests/ZTronScrollViewTests/SeamProbeTests.swift (its withKnownIssue rows are the open remainders).
- Item 83 (a): the header's first frame (179 pt) in an option change inside an animated resize; (b) forced path only: an unanimated .collapse -> .bounce switch mid-resize leaves the header collapsed; (c) an animated header install steps the content in one frame. FIX each.
- Item 84: setContentOffset(_:animated: true) called outside a clock tick can draw its end for one frame under load. Keep the contract the two tests pin (targetOffset == end at the call); fix where the frame is drawn (the host / presentation side), and prove it under load (burners as d100-seams used).
- Item 85: an unanimated ambient scroll(to:) interrupting an animated scroll(to:) is drawn 364 pt away for 0.5 s on 27.0 and 17.5 ("the library cannot see the caller's transaction"). First measure what native ScrollView + ScrollViewReader / scrollPosition draw in the same sequence on 27.0 and 17.5 (that is the parity target), then find a public route that matches it (e.g. the command records whether it was issued inside an animating transaction by a route SwiftUI exposes publicly, or the interrupt pins the drawn residual as bd6d30b's pinDrawnResidual does for the resize stop). If no public route exists: write the private one down, propose an API option with the recommended default (D113, the user decides) and keep the probe as withKnownIssue; never ship a 0.5 s jump silently.
- Item 81 edge: a finger or command that cancels the lift transition half way drops the residual (step up to 30 pt): probe it per frame on both paths, then fix.
- Item 75: the row skips under heavy load (130-480): make it never skip (the app confirms the touch window and the catch; the test waits for the app's confirmation, not XCUITest's timing) and prove 5 iterations under heavy load on 27.0 and 17.5, ZTron and native rows.
- Not run by d100-seams: 18.6 and 26.5 confirmation for items 67 and 74 (hosted probes); the 52 hosted header / refresh / resize / catch suites on 27.0 at the final library tree; the UI suites at the final tree.
Method as d100-seams: a hosted drawn-frame probe on both paths (preferred, forcedFallback) on 27.0 and 17.5 first; fix at the cause with the smallest patch; the probe stays as a plain row (no withKnownIssue left for a fixed remainder). The per-frame cost of the seam fixes is measured later by d100-cost78; here show with the S4 / render counters that no content body re-runs and that the new work (e.g. liftResidual, HeaderLiftHost) runs only while its motion is in flight.
Suites on your final commit: build; SeamProbeTests and every touched suite plus the header, refresh, resize and catch suites hosted on 27.0 and 17.5; SeamProbeTests on 18.6 and 26.5; demo UI HeaderUITests, RefreshUITests, ShortCollapseUITests and InteractionGateUITests on 27.0, 17.5 and 27.0 forced (UI lock); S4 counters unchanged. Write "R/d100/seams2.md".
Stop rule: after two failed attempts at the same remainder, record a blocker with the evidence and move on (it goes to the user).
Result: items = per remainder: the cause, the fix or the blocker, the test, the evidence.`, { label: 'd100-seams2', phase: 'Seams2', schema: TRACK_SCHEMA })
const h2b = prevHead(seams2, h2)
log(`seams2: head ${h2b.slice(0, 7)}`)

phase('FirstUse')
const first = await agent(`${COMMON}

PREVIOUS TRACKS: cost69 ${JSON.stringify(cost69 ? { head: cost69.head, summary: cost69.summary } : null)}; seams ${JSON.stringify(seams ? { head: seams.head, summary: seams.summary } : null)}; seams2 ${JSON.stringify(seams2 ? { head: seams2.head, summary: seams2.summary, open: seams2.open } : null)}
From d100-seams: FirstUseWarmTests (item 64, 07b9775) flaked in both 27.0 subset runs, a different case each time, green alone 3/3 twice, not compared against the base: classify it in step A (a first-use cause in 07b9775 is yours to fix).

TASK (label d100-first-use; branch claude/d100-first-use from ${h2b}; handoff docs/progress/M8b-d100-first-use.md; items 87-92; D106 only if a decision is needed):
A. Review 07b9775 (item 64: FirstLayoutMotion in ZTronScrollState, appear-time scroll(to:) / setContentOffset survive the first layout) and f2dea10 (item 65: HeaderFittingContentTests.motion counts drawn display frames) as an adversarial reviewer: correctness, S4, the bar, edge cases (a newer command, a finger, the start edge, the safe area, both paths, iOS 15-16 path), and whether f2dea10 weakens what the rows check. Fix what you find (with tests). Run FirstUseWarmTests, HeaderFittingContentTests, ScrollToTests, TargetPresentation*, LayoutHost*, HeaderSafeAreaInset* hosted on 27.0 and 17.5, and SeamLabUITests.testAppear (UI lock) on 27.0 and 17.5.
B. Item 70: the first drag after hosting draws the header one frame ahead of the content (4-7 pt, the first moving frame only, 27.0 preferred); control HeaderFittingScrollHostedTests.controlTheFirstDragOnOverflowingBounceContentKeepsTheSeam (withKnownIssue, intermittent). Trace the first-use frame of the header's frame chain against TransformHost (a first-use type or a warm-up gap: D43 / F1; FirstUseWarm's ContentWarmLeaf / HeaderWarmLeaf since 7a89524; SwiftUI byte-compares a view type the first time it meets it, padding included; HeaderSpecBox exists for that reason; first-use tests use one type per case and fresh processes). FIX it, remove withKnownIssue, and run the row 20 times in fresh processes on 27.0 (and 17.5 to show it holds there too). The lost first attempt's last runs (fix70-27 / fix70-175, 78 tests in 6 suites) had 6 and 4 unanalysed issues: do not assume its approach was right.
C. Item 65: confirm on 27.0 and 17.5 full hosted runs whether the order-dependent header rows are gone; if a library first-use cause remains (the same class as 64 / 70), fix it; if only frame starvation, make the rows count drawn frames as f2dea10 did, without weakening them.
Suites on your final commit: FirstUseWarm*, Header*, ScrollTo*, TargetPresentation*, LayoutHost* and the D100 suites on 27.0 and 17.5; a full hosted run on 27.0 and on 17.5 at the end; ProofUITests, HeaderUITests and ShortCollapseUITests on 27.0 and 17.5 (UI lock); S4 counters unchanged and A2 0 px on the untouched paths. Write "R/d100/first-use.md".`, { label: 'd100-first-use', phase: 'FirstUse', schema: TRACK_SCHEMA })
const h3 = prevHead(first, h2b)
log(`first-use: head ${h3.slice(0, 7)}`)

phase('Expanded')
const expanded = await agent(`${COMMON}

PREVIOUS TRACKS: ${JSON.stringify([cost69, seams, seams2, first].map(t => t ? { branch: t.branch, head: t.head, summary: t.summary } : null))}

TASK (label d100-rest-expanded; branch claude/d100-rest-expanded from ${h3}; handoff docs/progress/M8b-rest-expanded.md; items 93-96; D108 = this option's decision record): build Orchestration item 68, accepted by the user on 2026-11-17: a third rest for D100's fittingScroll, .collapse(rest: .expanded), matching UIKit's large title over content that fits (G0): 1:1 through the header's travel, the S6 rubber band past it, always resting expanded. .bounce stays the default (the established look).
Read first: "R/d100/rest-expanded.md" (the lost attempt's brief and design draft: method for G0b, notation; re-check everything), "R/d100/d100-ui.md" (G0: UIKit large title over 3 rows; open item 2), docs/progress/M8b-d100.md, Orchestration.md items 67-75 and the D100 line; Sources/ZTronScrollView/ScalingHeader/HeaderTypes.swift (ZTronHeaderFittingScroll and its Rest), then grep fittingScroll, nearestEnd, anywhere in Sources/ZTronScrollView (State/ZTronScrollState.swift, State/ZTronScrollGeometry.swift, ScalingHeader/HeaderSnap.swift, HeaderMath.swift, HeaderLift.swift, HeaderBackdropTail.swift); docs/SPEC.md S10's fittingScroll text and the S7 / refresh lines naming D100; commits 135ca1b (R3: an animated .collapse -> .bounce switch), bd6d30b (pinDrawnResidual), 7b1da14 and 65092b9 (the short-content demo page, -ZTronShort... launch arguments, ShortCollapseUITests, the G0 UIKit page and its readout).
What UIKit does (G0, 3 rows, 27.0 and 17.5): the large title's 52 pt range follows the finger 1:1 although the content fits; past it the S6 rubber band (d = bounds height); at the lift it always comes back to the expanded title (partial drag, a full collapse held 0.3 s, a lift at speed, a fling). In D100 terms: .collapse while the finger is down, .bounce at the lift. 27.0 bar 106 -> 54, 17.5 96 -> 44; a 300 pt held drag travels 170 pt.
STEPS
1. G0b, the UIKit reference first (demo only; UIKit only in the demo's G0 page): make the G0 page's content length a launch argument and measure on 27.0 and 17.5: content that fits (3 rows), content that overflows by less than the title's range (about 20 and 45 pt), long content; gestures: 300 pt held 0.3 s, 30 pt held, 50 pt lifted at once, a fling, a release from a partial collapse held still. Record the rest (bar height, offset) and the release's per-frame curve, so .expanded matches timing, not only the end. Table into "R/d100/rest-expanded.md".
2. Design, written into the same file before code: the range during a drag (E = band + L, as .collapse); the lift (the travel leaves the range, the release goes back as .bounce's, velocity-aware, no one-frame jump of the drawn header or content); content overflowing by less than the travel, and long content (match G0b); snap: with .expanded (recommend and document; it cannot rest collapsed where UIKit cannot); fittingContent: .headerFollows (the lift); a refresher (pull and hold; end while collapsed); pull: .stretch; runtime switches to and from .expanded, animated and not, while collapsed and while held (mirror 135ca1b); a viewport change or rotation mid-gesture (S7); a banner or a header without a band (inert); the iOS 15-16 path.
3. Build: the public case Rest.expanded with DocC text in its neighbours' style and the .bounce text pointing to it; the library change; SPEC S10's fittingScroll text: one line for .expanded; the demo: short.scroll gains Expanded, a launch argument selects it, the seam lab takes -ZTronSeamFittingScroll expanded.
4. Tests: unhosted state rows (HeaderFittingScrollStateTests) and hosted rows (HeaderFittingScrollHostedTests / HeaderFittingMotionHostedTests) for every case of step 2 on both paths with the S4 counters unchanged through drags, releases and switches; ShortCollapseUITests rows for .expanded next to G0's UIKit page in the same run (the four gestures plus the partial release: travel, smallest header, rest, release timing, within tolerances justified from G0 / G0b's own run-to-run spread) on 27.0, 17.5, 27.0 forced, 18.6 and 26.5; seam-lab drag-and-release scenarios for .expanded (scripts/seam): no 60 Hz step of 0.5 of the change or more at the lift, |seam| <= 1 pt.
5. The default path is unchanged: .bounce and .collapse(rest: .nearestEnd / .anywhere) behave and draw as on ${h3}: 0 px PNG compare on the short-content page at rest and at two holds, identical S4 counters; their cost does not move: one T16-style batch on 27.0 p D with configs X = .expanded, C = .collapse, B = .bounce on your build and T = .bounce on ${h3}; 16 valid pairs; pass = B vs T no regression and X <= C; X vs UIKit's G0 page as information.
6. Suites on your final sha: build; hosted on 27.0 and 17.5: HeaderFittingScrollStateTests, HeaderFittingScrollHostedTests, HeaderFittingMotionHostedTests, HeaderFittingContentTests, the ScalingHeaderHosted suites, InteractionGateTests, TransformTests, the Counter suites; demo UI: ShortCollapseUITests, HeaderUITests and SeamLabUITests on 27.0, 17.5 and 27.0 forced, ShortCollapseUITests on 18.6 and 26.5.
7. Docs: Orchestration item 68 (built as D108, with the evidence) and the D100 line's fittingScroll list; new items 93-96 for anything left open; the handoff and a STATE row; "R/d100/rest-expanded.md" (G0b, design, results).
Result: items = G0b table summary + design summary; cost = step 5's rows and verdict.`, { label: 'd100-rest-expanded', phase: 'Expanded', schema: TRACK_SCHEMA })
const h4 = prevHead(expanded, h3)
log(`rest-expanded: head ${h4.slice(0, 7)}`)

const CHECK_SCHEMA = {
  type: 'object',
  properties: {
    sha: STR, go: { type: 'boolean' },
    findings: { type: 'array', items: { type: 'object', properties: { id: STR, severity: { type: 'string', enum: ['must-fix', 'should-fix', 'note'] }, claim: STR, evidence: STR, repro: STR }, required: ['id', 'severity', 'claim', 'evidence'] } },
    reran: STR, cleanup: STR,
  },
  required: ['sha', 'go', 'findings', 'reran', 'cleanup'],
}

// Inserted 2026-12-09 (user: "Sì, prima del fold"): item 83 (a) and (c), the two seam blockers d100-seams2 left (item 116), are designed, checked and fixed before the fold, ahead of d100-cost78 so their cost is measured.
const RESIZE83 = `ITEM 83 (a) and (c) (Orchestration items 83 and 116 on claude/d100-seams2; "R/d100/seams2.md"; docs/progress/M8b-d100-seams2.md; the withKnownIssue rows of Tests/ZTronScrollViewTests/SeamProbeTests.swift):
- (a) an option change inside an animated resize (e.g. withAnimation { width.narrow = true; option.fittingScroll = .bounce } over collapsed short content): the header's first frame goes 126 -> 305 (179 pt) in one frame, both paths, 27.0 and 17.5. d100-seams2's diagnosis: the header input stays the .collapsed anchor (p = 1) for the whole resize while its lift L (HeaderLiftBase) is the new geometry's at once (126 + 179 = 305); the content follows the reach lerp. Its attempt 1 (adopting the metrics write in the transaction's animation) changed nothing and was reverted. Its suggestion: the lift host consumes the resize's reach share at the drawn size and the anchor interpolates to the new rest.
- (c) an animated header install steps the content in one frame (installControl 361 -> 481 at the 3rd frame; install with a resize 361 -> 126). The state follows the transaction (the inset follows the animation); the step is drawn by ContentTransform's slow path: ResizeMath.resolve uses the new committed header snapshot while the insets interpolate, and presented() has no previous header to interpolate from.
The user's ruling (2026-12-09): both are fixed before D100 folds. The bar for this item: during any animated resize, option change or header install / removal, the drawn header and the drawn content move together on the transaction's curve: no 60 Hz step of 0.5 of the change or more, |seam| <= 1 pt, the end state exactly as without animation; no content body re-run (S4); a rotation mid-motion keeps the visible center (S7); no per-frame work while no such motion is in flight (the default path keeps the tip's cost).`

phase('Resize83')
const resize83design = await agent(`${COMMON}

PREVIOUS TRACKS: ${JSON.stringify([seams, seams2, first, expanded].map(t => t ? { branch: t.branch, head: t.head, summary: t.summary, open: t.open } : null))}

TASK (label d100-resize83-design; branch claude/d100-resize83 from ${h4}; commit the design doc only; items 120-121 if you need any; D114 only if a decision is needed, which then goes to the user): design the fix of item 83 (a) and (c) before any code is written.
${RESIZE83}
1. Reproduce both on ${h4} with SeamProbeTests (both paths, 27.0 and 17.5). On the tip ${TIP}, probe (c) and the closest analogue of (a) (an option the tip has, e.g. fittingContent or stretchContent, changed inside an animated resize): say whether each is pre-existing or D100's.
2. Trace per frame, in a scratch build, every input of the drawn header and the drawn content through both motions: the header input and its anchor, the lift L and HeaderLiftBase, reach and HeaderResize.lerp, ResizeMath.resolve, ContentTransform's fast and slow paths, presented(), the insets, the transaction's animation; both paths (the iOS 15-16 path draws differently). Name the first frame where header and content part, and why.
3. Enumerate the family, not only the two probes: every header option and fittingScroll rest (.bounce, .collapse(rest: .nearestEnd / .anywhere / .expanded)), fittingContent, stretchContent, pull; a header install / removal / swap; each animated and unanimated, inside an animated resize (width, height, rotation, safe area) and at rest; from the start edge, collapsed, mid-collapse, held by a finger, while a refresher shows, during a lift transition, during a scroll(to:) motion. Probe the ones the trace puts at risk (a quick scratch probe each) and list which of them step.
4. Write the design into docs/design/M8b-d100-resize83.md (repo) and "R/d100/resize83.md": the target per case (the curve both follow; for an install, what header and content draw from and to); the mechanism (for instance: the lift host consumes the resize's reach share at the drawn size and the anchor interpolates to the new rest; the slow path keeps the previous header snapshot and interpolates it with the insets; or a better one you find); why it is at the cause; alternatives with their trade-offs; the iOS 15-16 path; S4; S7; the cost (nothing per frame without such a motion); the test plan (probe rows per case of step 3, both paths, 27.0, 17.5, 18.6, 26.5; hosted suites; UI rows if any).
5. Commit the design doc (docs only) on claude/d100-resize83.
Result: items = the reproduction (pre-existing or D100's), the first parting frame per case, the design in brief; open = the at-risk cases you could not probe.`, { label: 'd100-resize83-design', phase: 'Resize83', schema: TRACK_SCHEMA })
const hd = prevHead(resize83design, h4)
log(`resize83 design: head ${hd.slice(0, 7)}`)

const resize83check = await agent(`${COMMON}

THE DESIGN TRACK (d100-resize83-design): ${JSON.stringify(resize83design)}

TASK (label d100-resize83-design-check): an adversarial review of the design for item 83 (a) and (c) (docs/design/M8b-d100-resize83.md on claude/d100-resize83 = ${hd}, "R/d100/resize83.md") before any code is written. Assume it is wrong until the code and the probes show otherwise. Make no commits; scratch worktree only.
${RESIZE83}
1. Check the trace against the code: re-run the two probes and at least two cases of the design's step 3 on 27.0 and 17.5 (both paths); confirm the first parting frame and its cause.
2. Break the design: find interleavings it misses or gets wrong (a resize that ends before the option change's motion; a second resize mid-way; a finger landing mid-motion; a refresh that begins or ends; a rotation; a header removed while installing; .expanded's lift; the forced path's frame clock and BatchGate, item 83 (b)'s cause; first use). For each, say from the code what the design would draw.
3. Check it against S4, S7, the bar, the library rules, the cost rule (no per-frame work without such a motion) and the fixes it could undo (items 67, 71-75, 81, 83 (b), 84, 85; bd6d30b's pinDrawnResidual; D79's catch pin).
must-fix = a case the design draws with a step or a seam, a fix not at the cause, a rule broken, an earlier fix undone. go = no must-fix. Write "R/d100/resize83-design-check.md" with every finding and the amendment it needs.`, { label: 'd100-resize83-design-check', phase: 'Resize83', schema: CHECK_SCHEMA })

const resize83build = await agent(`${COMMON}

THE DESIGN TRACK: ${JSON.stringify(resize83design)}
THE DESIGN CHECK: ${JSON.stringify(resize83check)}

TASK (label d100-resize83-build; branch claude/d100-resize83, continue from ${hd}; handoff docs/progress/M8b-d100-resize83.md; items 122-125; D114 only if a decision is needed, which then goes to the user): build the fix of item 83 (a) and (c) from the design (docs/design/M8b-d100-resize83.md) with every must-fix amendment of the design check, and its should-fix ones where small and safe; update the design doc wherever the build departs from it, with the reason.
${RESIZE83}
1. Code at the cause, smallest patch, both paths; no new UIKit, reflection or private API; no per-frame work without such a motion.
2. Tests: SeamProbeTests' 83 (a) and (c) rows become plain rows (no withKnownIssue); a probe row per case of the design's step 3 and of the check's findings, both paths; each new row fails without the fix (show it for (a), (c) and two others by reverting in a scratch worktree); S4 counters unchanged through the motions.
3. Suites on your final commit: build; scripts/check-uikit-scope.sh; hosted on 27.0 and 17.5: SeamProbeTests, every suite whose file you touched, Header*, HeaderFitting*, Resize*, Refresh*, ScrollIndicator*, InteractionGate*, Transform*, Counter*, ScrollTo*, TargetPresentation*, FirstUseWarm*; SeamProbeTests on 18.6 and 26.5; demo UI HeaderUITests, ShortCollapseUITests, SeamLabUITests and RefreshUITests on 27.0, 17.5 and 27.0 forced (UI lock); A2 0 px against ${h4} on the default path (no header, and .bounce at rest and during a drag) on 27.0 preferred and forced. The default path's timing belongs to d100-cost78, which runs next.
4. Docs: Orchestration items 83 and 116 (status, evidence), new items 122-125 for anything left open; the handoff; a STATE row; "R/d100/resize83.md" (results).
Stop rule: after two failed attempts at the same case, record a blocker with the evidence (it goes to the user) and finish the rest.
Result: items = per case: fixed or blocker, the test, the evidence.`, { label: 'd100-resize83-build', phase: 'Resize83', schema: TRACK_SCHEMA })
const h4r = prevHead(resize83build, hd)
log(`resize83 build: head ${h4r.slice(0, 7)}`)

// Inserted 2026-12-09 (user: "Tagliarlo prima del fold"): item 78, the residual d100-cost69 left, is cut before the fold.
phase('Cost78')
const cost78 = await agent(`${COMMON}

PREVIOUS TRACKS: ${JSON.stringify([cost69, seams, seams2, first, expanded, resize83build].map(t => t ? { branch: t.branch, head: t.head, summary: t.summary, open: t.open } : null))}

TASK (label d100-cost78; branch claude/d100-cost78 from ${h4r}; handoff docs/progress/M8b-d100-cost78.md; items 110-113; D112 only if a decision is needed, which then goes to the user): open item 78. The user's ruling (2026-12-09, after d100-cost69): cut it before D100 folds.
Read first: "R/d100/cost69.md"; docs/progress/M8b-d100-cost69.md and Orchestration.md items 69 and 78-80 (claude/d100-cost69 = 35c4c64, also in your base); the d100-cost69 lines of "R/d100/PROGRESS.md" (every batch and its configs); its scripts and scratch variants in "R/d100/cost69/bin" and ${S}/d100-cost69/ (the s tree, g/out raw data, if still there).
Facts from d100-cost69 (D = 9fe6e3a vs T = the tip ${TIP}; long content, .bounce header; Debug; A9 (b-prime) + 18.7):
- 27.0 preferred, 4 batches / 68 pairs: frame median -1 % n, +1 % f; p95 +3 % n (41/68, p .057), +2 % f; the start row (the touch-down frame, the row before the slop) +0.15 ms median at n (44/68, p .010), equal at f.
- 27.0 forced (-ZTronForceAllFallbacks: the iOS 15-16 path, the default path on those OSes), 2 batches / 34 pairs: n p95 +9 % (24/34, p .012), n median +7 % (n.s.), f equal (frc1 alone: n med +28 %, p95 +11 %, f p95 +27 %; frc2: n med -13 %, p95 +14 %).
- 17.5 Debug and 27.0 preferred Release (17 pairs each): nothing significant.
- Scratch cuts at 17 pairs separated from neither D nor T: SA, SB, SC, SE and SALL (old backdrop, cheap beginIntervention / latch check, reach nil, old consumesLift, all combined). Micro bench on D only (item 80): chromeSample 895 ns, makeZoomGeometry+bounds 849 ns, peek 305 ns, liftApplies 311 ns per call. D100's arithmetic adds at most tens of microseconds per frame, so the residual most likely sits in SwiftUI work D100 adds (a view, preference, layout pass, body, onChange or transaction per frame, or a first-use / warm-up difference at the touch-down frame) or in the forced lane's channel; 17-pair wall-clock batches cannot resolve it.
- The seams, seams2, first-use, rest-expanded and resize83 tracks changed code after 9fe6e3a: measure ${h4r}, not 9fe6e3a.
Goal: on the default path (long content with no header and with a .bounce header; preferred and forced) your final commit costs no more than the tip by measurement, item 78's two rows included (forced n p95; preferred start row at n), with every behaviour and test of D100 and its follow-ups unchanged.
STEPS
1. Re-baseline ${h4r} (D) vs T: one 27.0 forced Debug batch and one 27.0 preferred Debug batch, configs no-header and .bounce, rows as T16, the tip in the batch. Say whether the follow-ups moved the residual.
2. Attribute with deterministic instruments first, D vs T on the same scripted drag (same frames): (a) per-frame counts at the touch-down frame and on each drag frame: body evaluations of every library view on the per-frame path (the S4 / render counters plus scratch counters in D100's views: ChromeLeaf, ContentBackdrop and the backdrop tail, HeaderFrameModifier, ScrollIndicators, TransformHost, the forced lane's channel and preference readers), layout passes, preference reductions, onChange and transaction callbacks; a per-frame count D has and T lacks is a prime candidate; (b) a main-thread CPU profile: xcrun xctrace record (Time Profiler, and the SwiftUI template where the simulator supports it) on a private device, N runs each of D and T, forced drag and start row; export (xctrace export) and diff self and total time by symbol over the drag window in a script; delete each trace after export (disk); (c) where it helps, main-thread CPU time (thread CPU clock) per frame in the scratch harness instead of wall busy time, to cut load noise; (d) when (a)-(c) do not name the cause, bisect git log ${TIP}..${h4r} -- Sources with the most sensitive instrument. Record each instrument's D vs T numbers.
3. Cut at the cause, smallest patch: the default path does none of the per-frame work D100 and its follow-ups add that it does not need (no extra view, preference, layout or body per frame; reach nil and no AxisReach copies with no header and on .bounce; no lift check when the option cannot collapse; the forced lane does per frame what the tip does), with no behaviour change. If the cost belongs to a behaviour the default path must keep (a fix, a seam guard), do not remove it: measure its size, describe a cheaper equivalent or a gate, and propose it in the result (D112; the user decides). Never trade one native behaviour for another.
4. Prove the cut: (a) the deterministic instrument shows D equal to T on the default path; (b) a scratch revert of the cut brings the difference back (by the instrument, and cut vs uncut in one timing batch); (c) timing vs T with the tip in every batch: 27.0 forced Debug x2 (pooled 34 pairs), 27.0 preferred Debug x2 (pooled), 17.5 Debug x1, 27.0 preferred Release x1; pass = A9 (b-prime) + 18.7 on every lane and row, and item 78's rows pooled not dearer than T (state the median delta and the one-sided sign test); (d) item 80: the micro bench on T next to D.
5. Suites on your final commit: build; scripts/check-uikit-scope.sh; hosted on 27.0 and 17.5: every suite whose file you touched, Header*, HeaderFitting*, Refresh*, Resize*, ScrollIndicator*, Counter*, Transform*, InteractionGate*; scripts/test-physics.sh if Packages change; demo UI ShortCollapseUITests and HeaderUITests on 27.0 and 27.0 forced (UI lock); S4 counters and A2 0 px against T on 27.0 preferred and forced.
6. Write "R/d100/cost78.md" (instruments, the attribution with evidence, the cut, tables, verdicts in plain words); Orchestration items 78 and 80 (status, evidence); new items 110-113 for anything left open.
Stop rule: if two independent instruments find no cause, stop there: record what each excluded (with numbers) and the residual's size with an interval, leave the library unchanged, and name it in open (the verify then reports the cost row and the user decides).
Result: cost = per lane and row, before and after the cut; items = the attribution and the cut.`, { label: 'd100-cost78', phase: 'Cost78', schema: TRACK_SCHEMA })
const h4a = prevHead(cost78, h4r)
log(`cost78: head ${h4a.slice(0, 7)}`)

const cost78check = await agent(`${COMMON}

THE TRACK TO CHECK (d100-cost78): ${JSON.stringify(cost78)}

TASK (label d100-cost78-check): an adversarial, independent check of item 78's attribution and cut on ${h4a} (branch claude/d100-cost78). Assume every claim is wrong until the evidence shows it. Make no commits; scratch worktree only.
1. Recompute from the raw data (not the summary tables) the verdict of item 78's two rows (forced n p95 pooled; preferred start row at n pooled) and of one other lane; check pairs, loads, voids, warm-up reps, the tip in every batch.
2. Re-run the deterministic instrument yourself on D = ${h4a}, T = the tip and U = ${h4a} with the cut reverted (scratch): the claimed difference exists in U vs T and is gone in D vs T.
3. One independent timing batch, 27.0 forced Debug, configs D, U and T, 16+ valid pairs, A9 (b-prime) + 18.7: D not dearer than T on the n rows.
4. Read the cut's diff: no behaviour change on every path that used what the cut removed or gated (header options, fittingScroll rests incl. .expanded, refresh, resize, catch, the iOS 15-16 path), S4, the library rules; re-run hosted on 27.0 the suites whose code paths the cut touches.
If d100-cost78 made no cut (stop rule), check instead that its exclusions hold (re-run one instrument) and that the residual's size is right.
must-fix = the cut is not at the cause, a behaviour change, a wrong verdict, a rule violation. go = no must-fix. Write "R/d100/cost78-check.md".`, { label: 'd100-cost78-check', phase: 'Cost78', schema: CHECK_SCHEMA })

const must78 = ((cost78check && cost78check.findings) || []).filter(f => f.severity === 'must-fix')
let cost78fix = null
if (must78.length) {
  cost78fix = await agent(`${COMMON}

MUST-FIX FINDINGS from the adversarial check of item 78's cut (d100-cost78-check): ${JSON.stringify(must78)}
SHOULD-FIX (fix if small and safe): ${JSON.stringify(((cost78check && cost78check.findings) || []).filter(f => f.severity === 'should-fix'))}
THE TRACK: ${JSON.stringify(cost78)}

TASK (label d100-cost78-fix; branch claude/d100-cost78, continue from ${h4a}; items 114-115 if needed): fix every must-fix at its cause (a wrong verdict: re-measure and report the true one; a cut not at the cause or a behaviour change: fix it, with a regression test that fails before the fix). Re-run the instrument and the timing rows the fix can affect (at least 27.0 forced Debug x2 pooled and 27.0 preferred Debug x1, the tip in every batch) and the touched suites on 27.0 and 17.5; update "R/d100/cost78.md", Orchestration item 78 and the handoff.`, { label: 'd100-cost78-fix', phase: 'Cost78', schema: TRACK_SCHEMA })
}
const h4b = prevHead(cost78fix, h4a)
log(`cost78 final: head ${h4b.slice(0, 7)}`)

const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    sha: STR, tree: STR, ffFromTip: STR,
    lanes: { type: 'array', items: { type: 'object', properties: { lane: STR, tests: STR, passed: STR, failed: STR, skipped: STR, finished: { type: 'boolean' }, notes: STR }, required: ['lane', 'finished', 'notes'] } },
    reds: { type: 'array', items: { type: 'object', properties: { lane: STR, test: STR, cls: STR, evidence: STR }, required: ['lane', 'test', 'cls', 'evidence'] } },
    cost: STR, gates: STR, docs: STR, go: { type: 'boolean' }, blockers: STR, deviations: STR, cleanup: STR,
  },
  required: ['sha', 'tree', 'ffFromTip', 'lanes', 'reds', 'cost', 'gates', 'go', 'blockers', 'deviations', 'cleanup'],
}

const verifyPrompt = (head, extra) => `${COMMON}

TRACKS: ${JSON.stringify([cost69, seams, seams2, first, expanded, resize83design, resize83build, cost78, cost78fix].map(t => t ? { branch: t.branch, head: t.head, summary: t.summary, open: t.open, deviations: t.deviations } : null))}
ITEM 78 CHECK (d100-cost78-check): ${JSON.stringify(cost78check ? { go: cost78check.go, findings: cost78check.findings } : null)}
ITEM 83 DESIGN CHECK (d100-resize83-design-check): ${JSON.stringify(resize83check ? { go: resize83check.go, findings: resize83check.findings } : null)}
${extra || ''}
TASK (label d100-integ7-verify; items 106-109 for new findings; no D-number): the fold-candidate verify of D100 + its follow-ups.
1. Move claude/m8b-integ-7 to ${head} (it must be a fast-forward of ${BASE}; check with git merge-base --is-ancestor). Check that ${TIP} is an ancestor of ${head} (so claude/cool-stonebraker-0015c9 can fast-forward). Record the tree hash. Every lane below runs on this exact sha (the section 17.11 rule: counts only on the exact final tree); if you must commit a docs fix, run nothing after it that needs re-running, or re-run.
2. Gates: scripts/build.sh; scripts/check-uikit-scope.sh; scripts/test-physics.sh; scripts/test-arbitration.sh.
3. Full hosted on 27.0 and 17.5; full demo UI on 27.0 preferred, 17.5 and 27.0 forced (UI lock; if the app hangs while exiting, finish the remaining tests in a second run); ShortCollapseUITests on 18.6 and 26.5. Compare totals with the tip's last full runs (R/d76-cost6/fold-ht6-r2.md: hosted 935 / 91, demo UI 207) plus the tests the tracks added; classify every red (re-run alone x2, then once on the tip ${TIP} if still red): regression / pre-existing / load-or-order / infrastructure.
4. Cost (the fold condition: D100's default path never dearer than the tip): T16-style batches, default path (long content, no header and a .bounce header), D = ${head} vs T = the tip, 27.0 preferred Debug x2, 27.0 forced Debug x2, 17.5 Debug x1, A9 (b-prime) + 18.7 criteria; item 78's rows (27.0 forced n p95 and 27.0 preferred start row at n, each pooled over its two batches) must not be dearer than T (the user's 2026-12-09 ruling: item 78 is cut before the fold). Then C2 (start rows vs NT, the cost-round harness) on 27.0 p D, 27.0 f D and 17.5 D with the tip in the same batch (18.7 item 1: a fail the tip shares is pre-existing, with its size; item 60's 27.0 f D start row is known pre-existing).
5. S4 counters and A2 0 px vs the tip on the untouched paths (27.0 p and forced).
6. Docs: Orchestration status line, the D100 line, items 64-75 / 78-96 / 110-125 status as the tracks left them (consistent, no dangling numbers), a session-log row, STATE, a handoff docs/progress/M8b-integ-7.md with the fold verification; commit them BEFORE running step 3-5 lanes, or re-run, so the verified sha is the final one. Write "R/d100/integ7-verify.md".
go = every lane finished, totals match, no regression, the default-path cost rows pass against the tip, the docs are consistent.`

phase('Verify')
const verify = await agent(verifyPrompt(h4b), { label: 'd100-integ7-verify', phase: 'Verify', schema: VERIFY_SCHEMA })

const checkPrompt = (v) => `${COMMON}

THE VERIFY RESULT: ${JSON.stringify(v)}
THE TRACKS: ${JSON.stringify([cost69, seams, seams2, first, expanded, resize83design, resize83build, cost78, cost78fix])}
ITEM 78 CHECK: ${JSON.stringify(cost78check)}

TASK (label d100-integ7-check): an adversarial, independent check of the fold candidate claude/m8b-integ-7 = ${v && v.sha}. Assume every claim is wrong until the evidence shows it. Make no commits.
1. Code review of git diff ${TIP}..${v && v.sha} -- Sources (and Demo / Tests where they define what is measured): library rules (no UIKit / reflection / private API / Representable outside the allowed scope, iOS 15 minimum with if #available fallbacks), S4 (no body re-runs in scroll / zoom / refresh / collapse paths), the bar (one-frame jumps at the lift, at switches, at first use), concurrency, public API and DocC of .expanded, SPEC S10's text vs the code.
2. Each track's claims: item 69's replication and item 78's cut (it really removes D100's per-frame work on the default path, preferred and forced) and their cost rows are valid (pairs, loads, voids, the tip in batch, pooled p95; recompute one lane's decision from the raw data); items 67 / 71-75 / 81-85 / 70 fixes and item 83 (a) / (c)'s resize83 fix are at the cause and their probes fail without the fix (revert the fix in a scratch worktree for at least two of them and show the probe goes red); item 68 matches G0b (read the G0b table and the .expanded rows); items 64 / 65 review.
3. The verify: the lanes ran on the exact sha; totals; every red's class (HT6- or D100-plausible reds count as regressions until proven otherwise; re-run doubtful ones on the exact sha and on the tip).
must-fix = a regression, a rule violation, a one-frame jump, a wrong verify claim that changes go, a fix not at the cause. go = no must-fix and the verify's go stands.`

phase('Check')
let check = await agent(checkPrompt(verify), { label: 'd100-integ7-check', phase: 'Check', schema: CHECK_SCHEMA })

const must = ((check && check.findings) || []).filter(f => f.severity === 'must-fix')
let fix = null, verify2 = null, check2 = null
if (must.length && verify && verify.sha) {
  fix = await agent(`${COMMON}

MUST-FIX FINDINGS from the adversarial check of claude/m8b-integ-7 = ${verify.sha}: ${JSON.stringify(must)}
SHOULD-FIX (fix if small and safe): ${JSON.stringify(((check && check.findings) || []).filter(f => f.severity === 'should-fix'))}

TASK (label d100-integ7-fix; branch claude/m8b-integ-7, continue from ${verify.sha}; items 106-109 if needed): fix every must-fix at its cause with a regression test that fails before the fix; run the touched suites on 27.0 and 17.5 (and the UI suites if the finding is in the UI); update docs and the handoff docs/progress/M8b-integ-7.md. Do not run the full lanes: the next agent does.`, { label: 'd100-integ7-fix', phase: 'Check', schema: TRACK_SCHEMA })
  const h5 = prevHead(fix, verify.sha)
  verify2 = await agent(verifyPrompt(h5, `This is the second verify, after the fix round (fix: ${JSON.stringify(fix ? { head: fix.head, summary: fix.summary } : null)}; first verify: ${JSON.stringify({ sha: verify.sha, go: verify.go, reds: verify.reds })}). Re-run steps 1-3 and 5 in full on the new exact sha; for step 4, re-run only the rows the fix can affect (state which) and carry the others from the first verify if the fix does not touch the per-frame path.`), { label: 'd100-integ7-verify2', phase: 'Check', schema: VERIFY_SCHEMA })
  check2 = await agent(checkPrompt(verify2) + `\nThis is the second check: confirm each earlier must-fix is fixed at its cause (${JSON.stringify(must.map(m => m.id))}) and look for regressions the fix introduced.`, { label: 'd100-integ7-check2', phase: 'Check', schema: CHECK_SCHEMA })
}

return { cost69, seams, seams2, first, expanded, resize83design, resize83check, resize83build, cost78, cost78check, cost78fix, verify, check, fix, verify2, check2 }
