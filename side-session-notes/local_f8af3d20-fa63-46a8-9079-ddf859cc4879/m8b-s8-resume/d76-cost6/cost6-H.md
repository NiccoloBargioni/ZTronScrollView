# cost6-H: HT6 fold + the 15-16 path's start frame (round 6, 17.11 items 1-2)

Label cost6-H, sims s6h-27 (iPhone 18 Pro, 27.0) / s6h-175 (iPhone 15 Pro, 17.5), deleted at the end.
Branch claude/d76-cost6-ht6 (from 0d796b1): a126465 (HT6 + stall guard), 1965a41 (iOS 18 catch gate). Patch cost6-H.patch.
Rebased in cost6-H2 (section 4) onto 9cf8553: 454fe34 + 90f87bf; cost6-H.patch is now 9cf8553..90f87bf, the old one is
cost6-H-on-0d796b1.patch; the old head is kept as claude/d76-cost6-ht6-on-0d796b1 (1965a41).
Scratch /private/tmp/.../s8/d76-cost6/cost6-H (w = branch worktree; m = branch + demo cost harness [cost6-H-demo-cost.patch];
d = body-counter diag; t = toggle + per-iteration CPU diag; b0 = 0d796b1 + harness). Diag test file: cost6-H-HT6DiagTests.swift.txt.

## 1. HT6 red row: root cause (two, both fixed)

`ScrollToTests.hostedScrollToAnimatesOnlyInsideWithAnimationAndNeverRunsContentBodies` (red on HT6V / 4a6134c, 27.0 + 17.5).
- (a) TEST: b5fc769 moved it to `hostDriven(...)`, whose window is 402 x 874 (the tip's `host()` is 200 x 200). The 10 x 100 pt
  column then scrolls 0...219 (17.5) / 0...222 (27.0): `scrollTo(id: 6)` / `(id: 8)` clamp to 219-222, so 600 / 800 are never
  reached. Diag (HT6DiagTests, 4 rigs x 2 paths): driven874 reaches its clamped target and idle on 27.0 and 17.5; host200,
  driven200, undriven200 reach 600 and idle on 27.0 (both paths).
- (b) LIBRARY (real defect, hidden by the driven rig): on 17.5 in the app-less host (no AppFrameDriver) HT6 stalls a
  transaction-only motion after its first drawn frame: preferred ambient scrollTo stuck at 20 pt, `.animating` forever (effect
  evaluations 2); LayoutHost-style `withAnimation { scroll(to:) }` stuck at -47 pt on BOTH paths; ProxyTests' second ambient
  scroll stuck at 128. Cause: 17.x's app-less renderer stops after one frame unless something asks for a main-thread pass;
  before HT6 the library clock (TimelineView ticks) asked every frame. Native in the same app-less 17.5 host: a
  `ScrollViewReader.scrollTo` inside withAnimation reaches 600 in ~0.3 s (UIScrollView animates on the main thread). So a
  scroll started in an ambient withAnimation must still animate to its target and reach idle there.
- Fix (a126465): stall guard. `PresentationBox.armStallWatch`: one main run-loop CFRunLoopTimer per box (made at the first arm,
  re-made only after it fired), pushed 0.1 s on at `scroll(to:)` and at every delivered drawn frame; disarmed with the feed.
  When it fires (no drawn frame for 0.1 s before the target) `ZTronScrollState.drawnStalled` starts the frame clock: the
  pre-HT6 path (probeTick publishes and settles). An app draws every frame: it never fires there (a >100 ms hitch would only
  hand the motion to the clock, the tip's behaviour). Per drawn frame: one CFRunLoopTimerSetNextFireDate (no allocation).
  First version used a one-shot timer re-armed by SetNextFireDate: a fired one-shot timer is invalid, so the second motion's
  guard never fired (Proxy row, 17.5): caught by the test, fixed (IsValid check), pinned by a test.
- Tests: ScrollTo row now `(path, driven)`: app-less `host()` (the tip's rig: pins the guard) and driven, both 200 pt;
  LayoutHostTests / ProxyTests back to the tip's app-less rig; TargetPresentationTests keep HT6's rewrites + 2 new
  (`aStalledDrawnFeedHandsTheMotionToTheClock` incl. the re-made guard, `theStallGuardNeverFiresAfterTheMotionEnds`).
  Sensitivity: without the guard the app-less rows stall on 17.5 (diag175a, effect 1-2, `.animating` forever).
- 4 suites (ScrollTo, LayoutHost, Proxy, TargetPresentation): 27.0 51/51, 17.5 54/54 (with diag) green.

## 2. 15-16 path start frame (27.0 f): attribution and cut

Body census in r0 (diag d, counters reset at the pull, cumulative at the next display-link ticks), 27.0:
- p: ContentHitGate, HeaderFrameModifier, HeaderHitGate, HeaderStretchLift x2, TransformHost (+ effects).
- f adds: CatchArmingProbe -> ReaderProbe x2 -> GatedGestureAttach -> GestureAttach (the catch arming flip),
  FrameClockDriver, HeaderInteractionGate (whole phase channel on ChannelStorage).
Per-iteration main-thread CPU of the pull (diag t, PullCPU: afterWaiting..beforeWaiting CPU of the iterations after
`withAnimation { scroll(to:) }`), 27.0 Debug, 10 interleaved runs per cfg, load < 30, medians, it1 / iterations < 16 ms:
| cfg | it1 | < 16 ms |
|---|---|---|
| U forced, nothing off | 3.18 | 4.26 |
| A forced, arming off (= the cut) | 1.98 | 2.47 |
| C forced, clock-driver subscription off | 3.00 | 4.22 |
| G forced, HeaderInteractionGate subscription off | 2.44 | 3.33 |
| H forced, HeaderHitGate subscription off | 2.99 | 3.87 |
| X forced, all four off | 1.87 | 2.68 |
| P preferred | 1.66 | 2.60 |
The arming flip is the fallback path's r0 excess (~1.2 ms it1, ~1.8 ms in the first 16 ms); the rest is noise-level.
(The busy-row stL is bimodal by where the two r0 iterations fall against the vsync: 1.5-5.7 ms for one config; the CPU per
iteration is the attribution metric, stL stays the verdict metric.)
Why it is waste: `GestureAttach`'s iOS 18 branch attaches the observer by name and ignores `observerEnabled`; only the
iOS < 18 branch uses the gate (the observer's `including:` mask). On 18+ devices spatial events are on, so nothing is
gated; with spatial events forced off on 18+ (DEBUG lanes only) the arming flipped nothing but re-ran the attachment at
every motion's start and end. Cut (1965a41): `gated` only below iOS 18. No behaviour change anywhere: 18+ never armed on
a device; 17.x keeps its gate; 15-16 use the UIKit observer (never gated).
Consequence for the M1 lane: real 15/16 never paid this item (UIKit observer path: no CatchArmingProbe); their r0 is
unmeasured here. The closer emulation is `-ZTronForceAllFallbacks -ZTronForceUIKitObserver`.

## 3. Real iOS 15.0 / 16.0 (the user's M1 lane, Xcode 26.x) must check (on the rebased branch, 90f87bf)
1. Stall guard on a device-less host: hosted ScrollToTests (the row, app-less AND driven), LayoutHostTests
   `withAnimationScrollSettlesAndEffectRunsPerFrame`, ProxyTests `theAnimationOverloadReachesTheOwner`, TargetPresentationTests
   (incl. the two guard tests) on 15.0 / 16.0. Does 15/16's app-less renderer stall like 17.5's (then the guard hands over:
   ~0.1 s stall in the trace, then clock ticks), or draw every frame like 27.0? Either way: target reached, `.idle`.
2. HT6 in an app on 15/16 (no `addAnimationCompletion`): a withAnimation `scroll(to:)` ends by the drawn target + settle tick;
   phase `.idle`, didEndScrollingAnimation once, didScroll once per drawn frame; the guard must NOT fire in an app
   (instrument: `clock.tick` counter stays at 1-2 per motion; a fired guard shows ~one tick per frame from 0.1 s on).
3. C2 at n, f, L, M (2 x 17 reps, H7 vs NT) on real 15 / 16: the 27.0 f lane no longer carries the arming item, which real
   15/16 never ran (UIKit observer, D31); their r0 is what decides. Emulation closest to it here:
   `-ZTronForceAllFallbacks -ZTronForceUIKitObserver` (not measured this round unless listed in section 4).
   cost6-H2: measure on 90f87bf (F1's warm leaves sit in FrameClockDriver's and the header frame leaf's backgrounds), and
   read the M start row's p95 there too (open on 27.0 p D, section 4.6: F's r0 top 5.34 vs NT's max 5.16, old head alike).
4. Catch during an app-animated pull on 15/16 (UIKit observer): a touch stops it (PanUITests --uikit on the M1 lane).
5. New with the rebase (F1 x HT6): FirstUseWarmTests on 15.0 / 16.0, both paths. FrameClockDriver's warm tick runs the
   timeline once without `isClockRunning`, so an appear-time `withAnimation { scroll(to:) }` is fed by its drawn frames: it
   must run the full 1.2 s and end at 600 / `.idle` (27.0: drawn feed; 17.5 app-less: the stall guard hands it to the
   clock). In the demo on 15/16: the appear-time motion animates (no first-frame jump) and the warm leaves add no
   content.body / header.content runs (S4 counters, `-ZTronSeamCounters`). Under a scaling header the appear-time
   `scroll(to:)` is dropped at 9cf8553 already (open item 64): not a row of this branch.
6. New with the rebase (F3 x HT6): InteractionGateTests (both paths) and InteractionGateUITests on 15.0 / 16.0. A drawn-fed
   `scroll(to:)` (no clock running) still writes `.animating`: hit-testing blocked while it moves, controls not rendered
   disabled, a press begun before the app's animated `scroll(to:)` fires on lift (D11 narrowed, 6dfc6f4).
7. A2 on 15/16: the seam lab's 360 pt app-animated pull (hold 3.0 s, after 7.5 s; topAligned / follows / stretch+text)
   and the 13 rest screens, 90f87bf vs 9cf8553: 0 px expected (27.0 p and f: 0 px, section 4.3).

## 4. cost6-H2 (2026-11-16): HT6 rebased onto the folded tip 9cf8553

Label cost6-H2, sims s6h-27 (iPhone 18 Pro, 27.0) / s6h-175 (iPhone 15 Pro, 17.5) reused, deleted at the end.
Scratch .../s9/cost6-H2 (w = branch worktree; m = w + demo cost harness [cost6-H-demo-cost.patch]; b = 9cf8553 + the
same harness [A2 reference]; ng = w with the stall guard off [sensitivity]; h7 = 1965a41 + the harness [the old head beside
the C2 re-runs]; bin = cost6-E's round-6 harness with every path repointed, plus ui.sh [UI lock wait + stale rule], a2.sh
[+ in-range scroll(to:) counters], sum.py, stl.py [start rows per run], offcpu.py [busy - cpu per window row]).
Patches: cost6-H.patch = `git diff 9cf8553..90f87bf` (5 files, +178 -12, the same +/- lines as before the rebase);
cost6-H-on-0d796b1.patch = the previous cost6-H.patch (0d796b1..1965a41).

### 4.1 Rebase
- Old head kept: `claude/d76-cost6-ht6-on-0d796b1` = 1965a41.
- `claude/d76-cost6-ht6` rebased onto 9cf8553: a126465 -> 454fe34 (HT6 + stall guard), 1965a41 -> 90f87bf (iOS 18 catch gate).
  **No textual conflict**: HT6 touches PanGestureAdapter, ScrollStateTypes, ZTronScrollState, ScrollToTests,
  TargetPresentationTests; F1 / F3 touch ContentTransform, FirstUseWarm, FrameClockDriver, HeaderFrameModifier,
  FirstUseWarmTests, InteractionGateTests (and docs). No file in common.
- Semantic resolutions (each checked in the source; no code change needed):
  1. HT6's drawn feed vs F1's warm leaves. The drawn sink fires only from `PresentationBox.record`, and the only
     `ContentTransform` built with `probe: state.probe` is TransformHost's. `ContentWarmLeaf`'s instance comes from
     `HeaderLift.transform` (`probe: nil`) and `warmOnly` returns the identity before `record`; `HeaderWarmLeaf` has no
     content transform. So the warm's zero-duration transaction can neither publish a drawn frame nor arm, feed or
     disarm the feed, and it no longer re-runs TransformHost (F1's intent) — so it cannot draw an appear-time
     `scroll(to:)` either.
  2. HT6's `scroll(to:)` takes the drawn feed when the clock is off. FrameClockDriver's warm tick runs its timeline once
     without setting `isClockRunning`, so an appear-time `withAnimation { scroll(to:) }` (FirstUseWarmTests) is fed by
     its drawn frames (27.0) or handed to the clock by the stall guard (17.5 app-less host): both run the full 1.2 s and
     end at 600 / `.idle` (F1's row green on both OSes, both paths).
  3. F3: `InteractionGate.hitBlocked` / `.disabled` read phase / isTracking / isDragging. HT6 still writes `.animating`
     through `startAnimating` (only the clock start is deferred), so the four gate leaves see the same phases.
- Build: `scripts/build.sh` (library) green; demo apps H2d (m), B9d (b) and, for the C2 re-runs, H7d (h7) built Debug.

### 4.2 Hosted suites on the rebased tree (90f87bf, own derived data, no diagnostics)
| run | 27.0 | 17.5 |
|---|---|---|
| targeted: ScrollTo (the formerly red row, app-less + driven, both paths = 4 cases), LayoutHost, Proxy, TargetPresentation (incl. `aStalledDrawnFeedHandsTheMotionToTheClock`, `theStallGuardNeverFiresAfterTheMotionEnds`), FirstUseWarm, InteractionGate | 54 / 6 suites green (load 41-142) | 54 / 6 suites green (load 72-127) |
| sensitivity, guard off (ng: `armDrawnStallWatch` returns at once) | - | 51 / 4 suites: red = ScrollTo app-less preferred (transform.effect 2, never 600), LayoutHost `withAnimationScrollSettlesAndEffectRunsPerFrame` both paths (stuck at -47.03, `.animating`), Proxy `theAnimationOverloadReachesTheOwner` both paths, TargetPresentation `aStalledDrawnFeed...` both paths (the guard's own test); driven rows and FirstUseWarm-free rows green |
| hosted FULL (exact final tree 90f87bf) | 935 tests / 91 suites, 24 issues (11 known), load 181 at the start: red = items 44 (both paths), 54 (f), 53 (f, sameTurnLater), `anAnimatedWidthChangeAtHalfCover` (p, load-flaky) + three not on the known list, all load-hitch shaped: `aKeyboardMovesFittingContentInTheKeyboardsCurve` (f, headerFollows: one 82.9 pt step = 0.49 of the change, 22 moving frames in 0.5 s), `anAnimatedResizeMovesTheIndicatorWithTheGap` (p: 2.5 pt moved at mid animation), `referenceTicksDriven` (p, insert: the plain-SwiftUI reference rig itself drew 1 frame); re-run alone: see 4.2.1 | 935 tests / 91 suites, 14 issues (8 known), load 5-7: red = items 44 (both paths) and 54 (both paths) only |

#### 4.2.1 The 27.0 full run's three unknown reds, alone (loads recorded)
- 90f87bf alone x2 (`-only-testing` the three functions = 10 cases: aKeyboardMoves... 4, anAnimatedResizeMoves... 2,
  referenceTicksDriven 4): 10 / 10 pass at load 112 and at load 183.
- 9cf8553 alone x1 (worktree b): 10 / 10 pass at load 8.8.
- Classified as load hitches of the full run (the third one is the plain-SwiftUI reference rig itself drawing 1 frame).
  The 17.5 full run (load 5-7) had none of them.

### 4.3 A2 (27.0 p and 27.0 f; H2d = 90f87bf + harness vs B9d = 9cf8553 + harness; lossless PNGs)
- 13 screens at rest (proof, refresh, profile, banner, appbanner, zoom, targets, controls, shortContent, seamlab stretch+text,
  seamlab, applab zt, applab zth) + the seam lab's 360 pt app-animated pull at hold (3.0 s) and after release (7.5 s) for
  topAligned / follows / stretch+text x 2 launches: **0 px on both lanes** (27.0 f: 25 / 25 comparisons 0 px). One full-frame
  difference, p only: pfol rep 1 (hold and after) 6449 px, all in a 432 x 15 px box at the bottom centre = the system home
  indicator drawn in A's launch and absent in B's (B's pixel = the content's blue); band-masked 0 px; rep 2 0 px.
- S4 counters (`-ZTronSeamCounters 0.8,6`, 3 launches per build and lane) through (a) the 360 pt pull (an app-animated
  `scroll(to:)` past the top and back) and (b) an in-range app-animated `scroll(to:)` 300 pt into the content (the header
  collapses) and back: content.body 1 -> 1, header.content 1 -> 1, header.builder constant within each launch (1, 2 or 3
  at launch on both builds: the known launch variance), header.frame +2 (one run per transaction); identical on both builds,
  both lanes.

### 4.4 Demo UI on the rebased tree (HeaderUITests + InteractionGateUITests + PanUITests, UI lock, one lane at a time)
| lane | tests | result | load |
|---|---|---|---|
| 27.0 | 34 | 33 passed + 1 expected failure (InteractionGateUITests `testNativeCatchDuringDecelerationDoesNotFireButton`, the native baseline row's XCTExpectFailure), 0 failed | 6.5-6.7 |
| 27.0 f (`--forced`) | 34 | 33 passed + 1 expected failure (same row), 0 failed | 6.7-7.0 |
| 17.5 | 34 | 32 passed + 1 expected failure (same row) + 1 failed = PanUITests `testControlsUsable` ("text field takes input": the known 17.5 red) | 6.6-10.2 |
(The full demo UI suite, 207 per lane at 9cf8553, was not re-run: the task names these three classes.)

### 4.5 C2: engine off vs NT (90f87bf, cost apps rebuilt from m = rebased tree + cost6-H-demo-cost.patch)
cost6-E harness: plane.sh (cfgs interleaved per rep, order rotated, 17 reps + top-up to 16 valid pairs, a run whose 1-min
load is >= 30 at its start or end retaken), vv5 A9 (b') rules (stL = max busy of the start rows r-1..r2; p95 of 16-17
values = the max; voids: load >= 30, lead, nostart, short, host stall busy - cpu > 20 ms and busy > 3 cpu). F = H2d
(rebased), NT = costnative (same app), T = H7d (old head 1965a41, only in the re-runs). Values ms, F vs NT.
| lane | batch | NT r0 n/f/L/M | start row stL (med, p95) | pulled med | normal p95 n/L | fast p95 f/M |
|---|---|---|---|---|---|---|
| 27.0 p D | C1 (F NT, loads <= 26) | 3.08/3.29/4.04/3.83 | PASS n f L (3.45/3.36/3.73 vs 3.85/4.45/4.82); M FAIL on p95 only (med 3.64 vs 4.72, p95 5.89 [rep 1, load 26.2] vs 5.11) | 1.16-1.33 vs 3.71-4.09 | 1.96/1.96 vs 5.62/5.67 | 2.30/2.38 vs 5.53/5.74 |
| 27.0 p D | M alone (F T NT, loads <= 7.3) | -/-/-/3.25 | M FAIL on p95 only: med 3.40 vs 4.54 (4/17), p95 5.34 vs 5.16 (stLc 5.32 vs 5.05) | 1.07 vs 4.16 | - | 1.86 (M) vs 5.79 |
| 27.0 f D | C1 (F NT, loads <= 29) | 2.93/3.46/3.63/3.50 | FAIL x4: n med 3.48 vs 3.24 (10/16, p95 5.44 vs 4.85), f p95 5.34 vs 5.14, L p95 5.38 vs 5.32, M p95 11.64 vs 6.14 (one run) | 1.17-1.29 vs 3.78-4.09 | 2.00/2.08 vs 5.69/5.52 | 2.08/2.33 vs 5.58/5.64 |
| 27.0 f D | x4 alone (F T NT, loads <= 29) | 4.01/3.38/3.17/4.02 | PASS n L M (4.17/3.57/4.37 vs 4.59/4.32/4.54; p95 5.08/4.84/5.99 vs 6.36/5.45/6.78); f FAIL on p95 only (med 3.96 vs 4.47, p95 18.62 vs 5.55: rep 5 r2 busy 18.62 cpu 3.46, 15 ms off-CPU; stLc 5.05 vs 5.39 PASS) | 1.36/1.42/1.36/1.42 vs 4.06/4.10/4.04/4.03 | 2.15/2.12 vs 5.57/5.59 | 2.40/2.24 vs 5.69/5.75 |
| 17.5 D | C1 (F NT, loads < 30) | 7.46/7.85/7.73/7.97 | PASS f L M (3.80/3.92/4.45 vs 7.85/7.73/7.97); n FAIL on p95 only (med 3.39 vs 7.46, p95 9.70 vs 9.65: rep 8 r1 busy 9.70 cpu 1.58, 8 ms off-CPU; stLc 5.71 vs 9.59 PASS) | 1.22-1.39 vs 4.16-4.31 | 1.86/1.98 vs 5.63/5.76 | 3.06/3.37 vs 6.12/6.36 |
| 17.5 D | n alone (F T NT) | 7.00/-/-/- | n PASS: med 3.93 vs 7.00 (0/17), p95 5.54 vs 10.18 (loads <= 7) | 1.50 vs 4.25 | 2.17 (n) vs 5.74 | - |
Old head beside the re-runs (T vs NT, same batches): 27.0 f D FAIL n (stLc p95 5.83 vs 5.71) and L (p95 5.91 vs 5.45),
PASS f M; 27.0 p D M FAIL (stL p95 16.74 = one host stall; stLc 5.20 vs 5.05); 17.5 D n PASS (stL med 4.04, p95 4.78 vs 10.18). F vs T start row:
27.0 f D PASS n L, f only through the same stall (stLc PASS), M med 4.37 vs 4.07 (8/17, p .685); pooled 1 s / 4 s PASS
(4.08 vs 4.21, 3.79 vs 4.00); 27.0 p D M med 3.40 vs 3.73 PASS (stLc p95 5.32 vs 5.20); 17.5 D n med 3.93 vs 4.04, p95 5.54 vs 4.78.
Pulled rows (med, normal p95, fast p95) PASS on every lane and batch, F at 26-53 % of NT.

### 4.6 Open after cost6-H2
- 27.0 p D M start row, p95 rule: FAIL in both batches (C1: one run at load 26; alone at load <= 7.3: F's reps 16 and 5 at
  5.34 / 5.27, on CPU, both the pull's r0; NT's max is its r2, 5.16). Medians 3.40 vs 4.54. The old head fails the same row
  in the same batch (stLc 5.20 vs 5.05), so it is not from the rebase; cost6-H's 0d796b1 batches passed M because NT's
  start row was dearer then (4.67 / 5.21 medians). A third batch or the 15/16 lane decides whether r0's top (+0.18 ms,
  3.5 %) is real; the r0 attribution of section 2 (diag t, CPU per iteration) is the tool.
- 27.0 f D f: p95 through one 15 ms off-CPU run (void rule is 20 ms); cpu-corrected PASS.
- 17.5 D n: closed: alone at load <= 7 PASS (C1's p95 FAIL was one 8 ms off-CPU run).
- Pulled frames, F vs the old head (attribution only, not a gate): F dearer by 0.05-0.17 ms on 27.0 f D (med n 1.36 vs
  1.28, f 1.46 vs 1.29 [13/16, p .011], L 1.36 vs 1.33, M 1.42 vs 1.30) and 17.5 D n (1.50 vs 1.41, 13/17, p .025), cheaper
  by 0.30 ms on 27.0 p D M (1.07 vs 1.37, 5/17). The only code between them is the fold 0d796b1..9cf8553 (F1's warm leaves,
  F3's predicates); not attributed further here. Every pulled row stays at 26-53 % of NT.

### 4.7 Cleanup
Chains stopped (chain5 ended 20:06), no lock of mine left (unit, cost, UI), s6h-27 / s6h-175 deleted, derived data and
the apps deleted, worktrees w / m / b / ng / h7 removed after the patch was saved. Branches left: claude/d76-cost6-ht6 =
90f87bf, claude/d76-cost6-ht6-on-0d796b1 = 1965a41. Logs and vv5 outputs stay in the scratch out/ folder.
