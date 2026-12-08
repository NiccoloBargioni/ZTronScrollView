# M8b-cost6-ht6 handoff · 2026-11-17 · Opus 5.5 · workflow subagent (integ-close)
Status: folded. HT6 (round 6, `claude/d76-cost6-ht6`, rebased onto 9cf8553 by cost6-H2: 454fe34 HT6 + stall guard, 90f87bf
iOS 18 catch gate) is merged into `claude/m8b-integ-6` after D100 (b4b451d, no conflict). The C2 decision is NOT taken here: the
deciding C2 batches follow in the round-6 verify step (Orchestration item 60).
Changed:
- State (454fe34): a transaction-only motion (`withAnimation { scroll(to:) }`, an ambient `scrollTo`) is fed by its drawn
  frames. `PresentationBox`'s drawn sink schedules one main run-loop block per drawn frame (`CFRunLoopPerformBlock` + wake-up,
  coalesced) → `ZTronScrollState.drawnTick` publishes the drawn value as the presentation (the frame's didScroll) and starts
  the frame clock for the settle ticks once it is the target. `scroll(to:)` arms the feed and starts no clock when nothing
  else needs it; `cancelMotion` / `finishTransactionMotion` disarm it.
- The stall guard (454fe34): one main run-loop timer per state, pushed 0.1 s on by every drawn frame; when drawing stops
  before the target it hands the motion to the frame clock (the pre-HT6 path). An app draws every frame and never reaches it.
- Gesture (90f87bf): the catch observer is gated only below iOS 18, where `GestureAttach` honours the gate (its
  `including:` mask). From iOS 18 the observer attaches by name and only yields disable it, so arming there flipped nothing
  but re-ran GatedGestureAttach / GestureAttach / CatchArmingProbe at every motion's start and end. No change on a device
  (18+ uses spatial events, never gated; 17.x and 15–16 keep their paths).
- Tests: TargetPresentationTests follow the drawn feed, plus 2 guard tests (`aStalledDrawnFeedHandsTheMotionToTheClock`,
  `theStallGuardNeverFiresAfterTheMotionEnds`); ScrollToTests' ambient row runs app-less and driven, both in a 200 pt window.
Root cause of the red row (`ScrollToTests.hostedScrollToAnimatesOnlyInsideWithAnimationAndNeverRunsContentBodies`, red on
HT6V 4a6134c, 27.0 + 17.5), two causes, both fixed:
- (a) the test: cost5-C hosted it in the 402 × 874 driven window, where the column scrolls only 0…219 (17.5) / 0…222 (27.0),
  so `scrollTo(id: 6 / 8)` clamped and 600 / 800 were never reached.
- (b) the library, hidden by that rig: on 17.5 without an app (no AppFrameDriver) the renderer stops after the first drawn
  frame of a transaction-only motion unless something asks for a main-thread pass (before HT6 the clock asked every frame):
  the ambient scrollTo stayed at 20 pt and `.animating` forever, the LayoutHost idiom at −47 pt on both paths, ProxyTests'
  second scroll at 128. Native in the same host reaches 600 in about 0.3 s. The stall guard is the fix; its first form (a
  one-shot timer re-armed by SetNextFireDate) never fired for the second motion and was caught by the Proxy row.
iOS 18 catch-gate cut: the forced 27.0 lane's (spatial events off) app-animated pull paid ~1.2 ms in its first frame for the
arming flip (main-thread CPU of the pull's run-loop iteration, 10 interleaved runs at load < 30: 3.18 ms with the gate,
1.98 without, preferred 1.66). Real 15/16 never paid it (UIKit observer, D31).
Suites (cost6-H2, exact tree 90f87bf, own derived data): full hosted 935 / 91 on 17.5 (red: items 44, 54) and 27.0 (red:
items 44, 53, 54, the load-flaky half-cover row, three load hitches green alone twice on 90f87bf and once on 9cf8553);
targeted (ScrollTo, LayoutHost, Proxy, TargetPresentation, FirstUseWarm, InteractionGate) 54 / 54 on 27.0 and 17.5; with the
guard off the 17.5 app-less rows stall (sensitivity); demo HeaderUITests + InteractionGateUITests + PanUITests 27.0 and
27.0 f 33 + 1 expected failure, 17.5 the known PanUITests.testControlsUsable; A2 0 px on 27.0 p and f; S4 counters equal.
On the integrated tree (87e528e, `docs/progress/M8b-d100.md` Tests): full hosted 984 / 95 on 27.0 and 17.5 with
TargetPresentation (both guard tests), ScrollTo, LayoutHost, Proxy, FirstUseWarm and InteractionGate green on both; demo
UI full on 27.0, 17.5 and 27.0 f. One HT6 consequence the round had not run: ProofUITests `testWithAnimationScroll`
asserted the frame clock through a `withAnimation` `scroll(to:)` (`clock.tick >= 20`); since HT6 it ticks once (the settle)
while the drawn feed publishes didScroll every frame (59 / 60 / 59 on 27.0 / 17.5 / forced). The row counts didScroll now
(2bb3b91), green × 3 on the three lanes. No library change.
C2 so far (engine off F = 90f87bf vs NT, Debug, ms): pulled rows pass on every lane (median 1.07–1.42 vs 3.71–4.16; p95
1.86–3.37 vs 5.53–6.36). Start row: passes on 17.5 (n re-run alone 3.93 vs 7.00) and on 27.0 f once re-run alone (the one
fail at f is a 15 ms off-CPU run, CPU-corrected 5.05 vs 5.39); OPEN on 27.0 p D at speed M: p95 5.34 vs 5.16 alone (median
3.40 vs 4.54), the old head 1965a41 fails it alike, so it is not the rebase. Two batches agree; a third batch or the real
15/16 lane decides it.
Real iOS 15.0 / 16.0 (M1 lane, Xcode 26.x; `d76-cost6/cost6-H.md` §3, on the integrated tree): (1) the stall guard on a
device-less host (ScrollTo row app-less and driven, LayoutHost `withAnimationScrollSettlesAndEffectRunsPerFrame`, Proxy
`theAnimationOverloadReachesTheOwner`, TargetPresentation incl. the guard tests); (2) HT6 in an app: a withAnimation
`scroll(to:)` ends at its drawn target, `.idle`, didEndScrollingAnimation once, the guard never fires; (3) C2 at n / f / L / M;
(4) a catch during an app-animated pull (PanUITests --uikit); (5) FirstUseWarmTests both paths (F1 × HT6); (6)
InteractionGateTests / UITests (F3 × HT6); (7) A2 vs 9cf8553, 0 px expected.
Decisions: none (item 60: HT6 folded, the C2 decision pending the round-6 verify).
Open: item 60 (C2: the 27.0 p D M start-row p95), item 61, item 62; the real 15/16 checks above.
Next: 1. round-6 verify: the deciding C2 batches on the integrated tree (27.0 p D at M first). 2. the M1 lane's 15/16 checks.
Usage: n/a (workflow subagent).
