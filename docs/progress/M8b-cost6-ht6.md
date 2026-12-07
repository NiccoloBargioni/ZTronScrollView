# M8b-cost6-ht6 handoff · 2026-11-17 · Opus 5.5 · workflow subagent (fold-ht6)
Status: folded, items open. HT6 (round 6, `claude/d76-cost6-ht6`, rebased onto 9cf8553 by cost6-H2) is folded alone, as option
(b) of d76-magnified §18.5. Branch `claude/m8b-fold-ht6` = 9cf8553 + 454fe34 (HT6 + stall guard) + 90f87bf (iOS 18 catch gate)
+ 080916a (2bb3b91 cherry-picked: ProofUITests counts HT6's drawn feed) + this docs commit. It is a fast-forward of
`claude/cool-stonebraker-0015c9`; not merged, not pushed. D100 (`fittingScroll:`) is NOT on this tree: it waits on
`claude/m8b-integ-6` until open item 69 is cut (its default-path drag cost, measured as a regression in d76-magnified §18.4
item 1). Sources, Tests and Packages are 90f87bf's; only Demo's ProofUITests.swift and docs differ from it.

Changed:
- State (454fe34): a transaction-only motion (`withAnimation { scroll(to:) }`, an ambient `scrollTo`) is fed by its drawn
  frames. `PresentationBox`'s drawn sink schedules one main run-loop block per drawn frame (`CFRunLoopPerformBlock` + wake-up,
  coalesced) → `ZTronScrollState.drawnTick` publishes the drawn value as the presentation (the frame's didScroll) and starts
  the frame clock for the settle ticks once it is the target. `scroll(to:)` arms the feed and starts no clock when nothing
  else needs it; `cancelMotion` / `finishTransactionMotion` disarm it.
- The stall guard (454fe34): one main run-loop timer per state, pushed 0.1 s on by every drawn frame; when drawing stops
  before the target it hands the motion to the frame clock (`drawnStalled`, the pre-HT6 path). Its first form (a one-shot
  timer re-armed by SetNextFireDate) never fired for a second motion; the Proxy row caught it, and a test pins the fix.
- Gesture (90f87bf): the catch observer is gated only below iOS 18, where `GestureAttach` honours the gate (its `including:`
  mask). From iOS 18 the observer attaches by name and only yields disable it, so arming there flipped nothing but re-ran
  GatedGestureAttach / GestureAttach / CatchArmingProbe at every motion's start and end: ~1.2 ms of the first frame of an
  app-animated pull on the forced 27.0 lane (main-thread CPU of the pull's run-loop iteration, 10 interleaved runs at load
  < 30: 3.18 ms with the gate, 1.98 without, preferred 1.66). No change on a device: 18+ uses spatial events (never gated),
  17.x keeps its gate, real 15/16 use the UIKit observer (D31) and never paid it.
- Tests (454fe34): TargetPresentationTests follow the drawn feed, plus two guard tests
  (`aStalledDrawnFeedHandsTheMotionToTheClock`, `theStallGuardNeverFiresAfterTheMotionEnds`); ScrollToTests' ambient row runs
  app-less and driven, both in a 200 pt window; LayoutHostTests / ProxyTests keep the tip's app-less rig.
- Demo UI test (080916a, from 2bb3b91): ProofUITests `testWithAnimationScroll` asserted the pre-HT6 clock (`clock.tick >= 20`
  through a `withAnimation` `scroll(to:)`). Since HT6 the clock ticks once (the settle) while the drawn feed publishes didScroll
  every frame, so the row counts didScroll (>= 20). No library change. Without it the row is red on every lane.
- Root cause of the red row (`ScrollToTests.hostedScrollToAnimatesOnlyInsideWithAnimationAndNeverRunsContentBodies`, red on
  HT6V 4a6134c, 27.0 + 17.5), two causes, both fixed:
  - (a) the test: cost5-C hosted it in the 402 × 874 driven window, where the column scrolls only 0…219 (17.5) / 0…222
    (27.0), so `scrollTo(id: 6 / 8)` clamped and 600 / 800 were never reached.
  - (b) the library, hidden by that rig: on 17.5 without an app (no AppFrameDriver) the renderer stops after the first drawn
    frame of a transaction-only motion unless something asks for a main-thread pass (before HT6 the clock asked every
    frame): the ambient scrollTo stayed at 20 pt and `.animating` forever, the LayoutHost idiom at −47 pt on both paths,
    ProxyTests' second scroll at 128. Native in the same host reaches 600 in about 0.3 s. The stall guard is the fix.
- The stall guard in 17.5's app-less host (hosted, preferred path; d76-magnified §18.4 item 2): it holds the published offset
  at its first drawn value for about 0.1 s, then hands the motion to the clock at the curve's time, which takes one catch-up
  step: 20, 20, 180, 240 … 600 pt at 50 ms samples, `.idle` at 0.56 s. Native in that host runs UIKit's own ~0.25 s curve.
  No app draws it: an app draws every frame, so there the guard fires only after a ≥ 0.1 s render stall, and the clock then
  resumes at the curve's time as the tip's clock did (integ-close, on 87e528e = 9cf8553 + D100 + HT6: ProofUITests counted
  clock.tick 1 and didScroll 59–60 per motion, the guard never fired). 27.0's app-less renderer can stall too (guard off:
  one trace 0, 40, 600). The step is not classified yet: open item 76.

Decisions: none. The C2 status of item 60 is recorded below; d76-magnified §18.7's criteria proposals (items 1–4, among them
the pooled p95) and §18.6's §5 rule-text deltas are not adopted and wait for the user.

Open:
- Item 60, C2 after the round-6 verify (d76-magnified §18.3; F = d41c843 = this tree's Sources + D100, engine off, Debug VDd /
  Release VDr with the cost harness, vs NT = native in the same app, the seam lab's 360 pt app-animated pull; A9 (b′):
  per batch the one-sided 5 % sign test, and the median and the p95 <= NT; p95 of 16–17 runs is the maximum; a start row
  passes on a lane only when both batches pass; values are the start row stL in ms, F vs NT). This tree itself (no D100) was
  not re-measured.

  | lane | B1 | B2 | start row |
  |---|---|---|---|
  | 27.0 p D | PASS n f L M | PASS n f L M | PASS |
  | 27.0 f D | FAIL n (p95 5.92 vs 5.15), L (median 5.32 vs 4.84), M (median 5.02 vs 4.91) | FAIL n (p95 5.72 vs 5.54), f (p95 7.35 vs 5.80), M (p95 7.93 vs 6.72) | FAIL |
  | 17.5 D | FAIL M (p95 13.74 vs 12.44: one run, 8.47 ms of it on CPU) | PASS n f L M | FAIL M |
  | 17.5 R | FAIL f (p95 10.32 vs 5.84: one run) | FAIL L (p95 7.79 vs 6.39: one run) | FAIL f, L |
  | 27.0 p R | PASS n f L M | FAIL n (p95 9.91 vs 6.31: one run, mostly off CPU), M (p95 6.67 vs 5.55: one run, on CPU) | FAIL n, M |

  - 27.0 f D (the 15–16 emulation) still fails at n: F's r0 is 3.8–5.3 ms (median per speed, on CPU, bimodal per run)
    against the tip's 5.7–6.4 in the same batch (T = 9cf8553 + the same harness: F's start row is below T's at every
    speed). So the fail is narrowed and pre-existing, not a regression.
  - The single-run p95 fails on 17.5 D, 17.5 R and 27.0 p R; each is one run, and the medians are below NT there (17.5 D by
    2.8–5.9 ms, 17.5 R by 0.1–2.0 ms).
  - Pulled frames (median, normal p95, fast p95) pass vs NT on every lane and batch: F's median is 25–42 % of NT's, its
    p95 31–62 %.
  - Pooled p95 (proposed, 18.7 item 4, not adopted): the two batches pooled (33–34 valid pairs, p95 = the second-largest
    value). 17.5 D PASS x4 (6.00 / 6.06 / 6.74 / 6.87 vs 11.51 / 14.27 / 13.46 / 12.44), 17.5 R PASS x4 (4.75 / 5.93 / 5.70 /
    5.00 vs 6.20 / 8.32 / 8.94 / 7.38), 27.0 p D PASS x4, 27.0 p R PASS x4 (5.09 / 4.74 / 5.22 / 5.13 vs 6.13 / 6.95 / 8.86 /
    14.30, cost6-V's pooled.py on its batch outputs). 27.0 f D still fails: pooled n p95 5.80 vs 5.33, and B1's L and M
    medians. Not applied to any verdict here.
  - On this tree's code, cost6-H2's C2 (90f87bf, Debug only, `d76-cost6/cost6-H.md` §4.5): pulled rows PASS on every lane.
    Start row: 17.5 D passed (n once re-run alone); 27.0 f D failed x4 in its first batch and, re-run alone, passed n, L,
    M (f failed on p95 through one 15 ms off-CPU run); 27.0 p D passed n, f, L and failed M on p95 only (5.34 vs 5.16
    alone), the old head alike.
- Item 76 (new): the stall guard's catch-up step is not classified against native.
- Items 70 and 73–75, pre-existing on 9cf8553, copied from `claude/m8b-integ-6`; D100 and items 67–69, 71, 72 stay there.
- The tip's other open items are unchanged.
- Real iOS 15.0 / 16.0 (the M1 lane, Xcode 26.x; `d76-cost6/cost6-H.md` §3, on this tree):
  1. The stall guard on a device-less host: hosted ScrollToTests (the row, app-less and driven), LayoutHostTests
     `withAnimationScrollSettlesAndEffectRunsPerFrame`, ProxyTests `theAnimationOverloadReachesTheOwner`,
     TargetPresentationTests (with both guard tests). Does 15/16's app-less renderer stall like 17.5's (the trace then holds
     ~0.1 s and the clock takes over) or draw every frame like 27.0's? Either way: target reached, `.idle`.
  2. HT6 in an app on 15/16 (no `addAnimationCompletion`): a `withAnimation` `scroll(to:)` ends by the drawn target + the
     settle tick: phase `.idle`, didEndScrollingAnimation once, didScroll once per drawn frame. The guard must not fire in
     an app: `clock.tick` stays at 1–2 per motion (a fired guard shows about one tick per frame from 0.1 s on).
  3. C2 at n, f, L, M (2 × 17 reps, F vs NT and vs the tip): real 15/16 never ran the catch-arming item (UIKit observer,
     D31), so their r0 decides item 60 there. The closest emulation here is `-ZTronForceAllFallbacks
     -ZTronForceUIKitObserver` (not measured). Read F's r0 bimodality and the 17.5 kind of dear r0 run there too.
  4. A catch during an app-animated pull on 15/16 (UIKit observer): a touch stops it (PanUITests `--uikit`).
  5. FirstUseWarmTests on 15.0 / 16.0, both paths (F1 × HT6). FrameClockDriver's warm tick runs the timeline once without
     `isClockRunning`, so an appear-time `withAnimation { scroll(to:) }` is fed by its drawn frames: it must run its full
     1.2 s and end at 600 / `.idle` (27.0: the drawn feed; 17.5 app-less: the guard hands it to the clock). In the demo on
     15/16: the appear-time motion animates (no first-frame jump) and the warm leaves add no content.body / header.content
     runs (`-ZTronSeamCounters`). Under a scaling header the appear-time `scroll(to:)` is dropped at 9cf8553 already
     (item 64): not a row here.
  6. InteractionGateTests (both paths) and InteractionGateUITests on 15.0 / 16.0 (F3 × HT6): a drawn-fed `scroll(to:)` (no
     clock running) still writes `.animating`: hit-testing blocked while it moves, controls not rendered disabled, a press
     begun before the app's animated `scroll(to:)` fires on lift (D11 narrowed, 6dfc6f4).
  7. A2 on 15/16: the seam lab's 360 pt app-animated pull (hold 3.0 s, after 7.5 s; topAligned / follows / stretch + text)
     and the 13 rest screens, this tree vs 9cf8553: 0 px expected (27.0 p and f: 0 px on 90f87bf, cost6-H2).

Next:
1. Done (the user, 2026-11-17 15:00, "Accetto tutte"; d76-magnified §18.11, recorded on 2026-12-07 in this branch's copy of
   `docs/design/M8b-s8-d76-magnified.md`, which now also holds §17 and §18): the fold is option (b), this branch; §18.7
   criteria 1–4 accepted; §18.6 item 1 accepted (`.screen` in §5.3's scope gate); §18.6 item 2 is a spike only (the engine
   on SwiftUI's asynchronous renderer, on a scratch branch, never folded); item 68 accepted (`.collapse(rest: .expanded)`,
   `.bounce` stays the default).
2. Before `claude/cool-stonebraker-0015c9` fast-forwards to this branch: run the 27.0 forced demo UI lane again and read
   its failures (Fold verification below), then fast-forward and push.
3. The M1 lane: the real 15/16 checklist above (it decides item 60 on 15/16).
4. D100: cut item 69 on `claude/m8b-integ-6`, then fold it onto this tip.

Fold verification (2026-11-17, on 90280dc, the sha before this note; copied on 2026-12-07 from the notes log
`m8b-s8-resume/d76-cost6/PROGRESS.md`, the lines starting `fold-ht6`, now on the branch `archive/notes-2026-12-07`):
- Hosted full, 935 tests in 91 suites. 27.0: 23 issues, 11 of them known (items 44, 53, 54, the parallax row,
  rowChangeTicks); the other red, `HeaderStretchContentTests.theDefaultIsD69BitForBit` (preferred `.fixed(64, 240)`, run at
  load ~880), passed alone 2 / 2. 17.5: 16 issues, 8 known (items 44, 54); the other red,
  `HeaderFittingContentTests.aFollowingHeaderGrowsAndShrinksWithItsContent` (preferred `.external` shrink, 19 moving frames
  vs >= 20), passed alone 2 / 2. Item 65's fix on `claude/header-first-use` (f2dea10) targets that check.
- Demo UI full, 207 tests. 27.0 preferred: 1 failure, `PanUITests.testControlsUsable`, which passed alone 2 / 2 here and
  once on 9cf8553. 17.5: 3 failures: the known `PagerUITests.testPagerArbitration` and `PanUITests.testControlsUsable`, and
  `HeaderUITests.testBannerStretchesWithThePullAndSpringsBack`, which lost the app to an XCTAutomationSupport crash (test
  infrastructure) and passed alone 2 / 2.
- 27.0 forced: not finished. The lane was aborted after 166 of 207 tests (140 passed, 23 skipped, 3 failed, item 75 among
  them) when `SheetUITests.testP4_plainHighPriority` met an app that hung while exiting. The rest of the lane (SheetUITests
  from P4, TargetsUITests, UIKitObserverUITests, ZoomUITests) re-ran as `ui27f-b` and ended rc 65; nobody read its failures.
  P4 and P5 passed alone 2 / 2 on 90280dc and once on 9cf8553.

Tests:
- On this tree's code (90f87bf; cost6-H2, own derived data): hosted full 935 tests / 91 suites on 17.5 (red: items 44, 54)
  and 27.0 (red: items 44, 53, 54, the load-flaky half-cover row, and three load hitches green alone twice on 90f87bf and
  once on 9cf8553); targeted (ScrollTo, LayoutHost, Proxy, TargetPresentation, FirstUseWarm, InteractionGate) 54 / 54 on
  27.0 and 17.5; guard off, the 17.5 app-less rows stall (sensitivity); demo HeaderUITests + InteractionGateUITests +
  PanUITests 34 per lane: 27.0 and 27.0 forced 33 + 1 expected failure, 17.5 the known PanUITests.testControlsUsable; A2 0 px
  on 27.0 p and f; S4 counters equal to 9cf8553's.
- Round-6 verify (cost6-V, d76-magnified §18) on d41c843 (this tree's Sources + D100): HT6's targeted suites 54 / 54 on 27.0
  and 17.5 (58 / 58 with HT6DiagTests); guard off, 19 issues in 5 suites on 17.5, on 27.0 only the guard's own test; C2 as
  above; A2 0 px and S4 counters equal on 27.0 p and f.
- ProofUITests (6 tests, `-test-iterations 3`) green on 27.0, 17.5 and 27.0 forced on 2bb3b91 (with D100), not on this tree.
- On the new Mac (2026-12-07 evening, Xcode 26.4.1 / Swift 6.3.1, on 7dac338 = this tree + two test-file fixes): HT6's targeted
  suites (ScrollTo, LayoutHost, Proxy, TargetPresentation, FirstUseWarm, InteractionGate) 54 / 54 on iOS 26.4.1 (iPhone 17 Pro,
  76 s) and on iOS 18.2 (iPhone 16 Pro, 89 s). Neither lane is 26.5 or 27.0: the 27.0 forced demo UI lane (Next 2) is still owed
  (`docs/progress/MACHINE-SETUP-2026-12-07.md` on `main`).
- On this exact sha, the full hosted suite (27.0, 17.5) and the full demo UI suite (27.0, 17.5, 27.0 forced) run after this
  commit (fold-ht6): their totals go with the fold, since a commit cannot hold the results of its own tests.
Usage: n/a (workflow subagent).
