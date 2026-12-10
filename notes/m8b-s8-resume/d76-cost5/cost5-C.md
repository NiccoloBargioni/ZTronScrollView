# cost5-C: D11 narrowing (ruling 16.11.1) + first pulled frame (r0) of F

Base: tip fa4278b + cost4-T.patch = HT5a c425858; HT5 = 4a0f47b (D11 narrowing); tests 5d21ce8; HT6 = fabb427 (drawn feed).
Patch: cost5-C.patch (full diff vs fa4278b; diag-only code excluded). Sims s5c-27 / s5c-175 (deleted at the end).

## 1. D11 narrowing (HT5, 4a0f47b)

- `ContentInteractionGate(blocked: storage.isDragging)` (Render/ContentTransform.swift, TransformHost.body);
  `HeaderInteractionGate` = `content.disabled(state.storage.isDragging)` (ScalingHeader/HeaderFrameModifier.swift).
- Hit-testing unchanged: `ContentHitGate(blocked:)` / `HeaderHitGate.blocked` = `(decelerating || animating) && !isTracking || isDragging`.

Tests (commit 5d21ce8):
- Tests/ZTronScrollViewTests/InteractionGateTests.swift (hosted, both OS paths):
  - `hitTestingBlocksMotionTheDisabledStateOnlyADrag`: truth table of hit gate vs disabled over animating / decelerating /
    finger down / drag / end.
  - `controlsStayEnabledDuringMotionAndAreDisabledOnlyWhileDragging`: `isEnabled` probes in content and header; no `false`
    through a withAnimation `scroll(to:)` (transaction path), an animated `setContentOffset` (clock path) and a deceleration;
    `false` only while dragging.
  - 27.0: HT5 2/2 tests (4 cases) pass. Sensitivity: the pre-narrowing build c425858 fails
    `controlsStayEnabledDuringMotion…` on both paths (line 95).
- Demo/ZTronScrollViewDemoUITests/InteractionGateUITests.swift (separate class, HeaderUITests stays 20), ztron + native rows:
  press begun before an app-animated scroll fires on lift (`-ZTronScrollOnPress 0.3 -ZTronScrollOnPressBy 8`, hook
  Demo/ZTronScrollViewDemo/PressScrollHook.swift), a catch never fires a Button, a drag starting on a Button cancels the
  press, the header Button press through an app-animated pull fires on lift. Native rows: `-ZTronPanNative 1` (a native
  ScrollView on the pan screen, the hook calls `UIScrollView.setContentOffset(animated:)`).

### Proposed SPEC / Orchestration delta (NOT applied in the repo)

docs/SPEC.md line 215:
```
-  - Implement this by disabling content hit-testing while the content moves without a finger, via a leaf modifier.
+  - Implement this by disabling content hit-testing while the content moves without a finger, via a leaf modifier.
+  - The content and the header take the disabled state (`.disabled`) only while a drag is recognized (a Button under the
+    finger is cancelled). A deceleration or an app-animated scroll never disables them: a press that began before an
+    app-animated `scroll(to:)` fires on lift, as in a UIScrollView (ruling 16.11.1, 2026-11-09).
```
Orchestration.md D11 (line 628):
```
-- D11 Content hit-testing gate = `allowsHitTesting(false)` **and** `.disabled(true)` while moving without a finger,
-  dragging or catch-locked (`allowsHitTesting` alone doesn't cancel an in-progress Button press).
+- D11 Content hit-testing gate = `allowsHitTesting(false)` while moving without a finger or dragging; `.disabled(true)`
+  only while dragging (it cancels the press under the finger; `allowsHitTesting` alone does not). Narrowed 2026-11-09
+  (ruling 16.11.1): native never disables content during a deceleration or a programmatic animation.
```
SPEC S4 table row "content-integral overlay host": the "(the content gate's `.disabled` flip at the start and end of a
motion …)" becomes "(the content gate's `.disabled` flip at the start and end of a drag …)".

## 2. r0 of F (27.0 p Debug, seam lab C2 pull) — attribution

Diag tree (never folded): `-ZT5Off <list>` toggles + cpu timers + a layer-op spy (`-ZT5Count 1`, demo only) + per-run-loop
iteration rows (ITER) + repeated pulls (`-ZT5Repeat N`). CPU time on the simulator varies about 2x run to run even at
load < 30, so only many-rep medians count.

- r0 is two main iterations in one vsync: it1 = the transaction's graph update (scrollTo, TransformHost body, header
  frame, FrameClockDriver body + TimelineView schedule change + an immediate tick), it2 = the render (52 sublayer
  inserts, the two hit-gate leaves). NT: 2.06 + 0.75 ms.
- `state.step` itself is ~0.03 ms; the r0 ticks deliver nothing (probe.pending is nil until the first drawn frame;
  the first `didScroll` is at r2 in HT5 and in HT6).
- Clock toggle (timeline stays paused), stL median per set, U = HT5 vs K = clock off:
  tog1 4.04/3.22, tog2 4.34/2.72, tog3 2.90/2.10, it2 4.93/3.22, it3 5.18/3.13, it5 6.40/4.25, it6 5.62/4.35
  (3-7 runs each, loads 6-480): the clock start is the one r0 item that is consistently ~1.3-1.8 ms. Repeats (warm):
  U 3.72 / K 2.43 ms per pull window.
- Content and header frozen together (`hfreeze,cfreeze`): r0 still 4.6 ms single run (noise); their per-frame work
  is the bulk of the warm repeats (cfreeze 2.17, hfreeze 2.91 vs U 5.98, load 250-400), not of the first frame.
- Hit gates (chit, hhit off): -0.2..1 ms of it2, inside noise; kept (semantics of 16.11.1).
- Rejected: an Animatable ticker view (first pull 10 ms: first-seen type; no tick at r1); a lazy clock start one frame
  later (`lazyclk`: the start cost reappears in r2, 2.22 -> 3.25 ms single run; moving work later).
- Catch arming (CatchArmingProbe / GatedGestureAttach) runs only where neither spatial events (18+) nor the UIKit
  observer (15/16, D31) are used: 17.x, and 27.0 f if forcing drops spatial events. Not in 27.0 p r0; unmeasured here.

## 3. HT6 (fabb427 + run-loop hop fix): transaction-only motions fed by their drawn frames

- `PresentationBox.setDrawnSink`: while armed, every `record` (the content effect's drawn value) schedules ONE main
  run-loop block (coalesced) -> `ZTronScrollState.drawnTick(token:)`: publishes the drawn value as presentation (the
  frame's didScroll, as `probeTick` did) and, when the drawn value is the target, starts the frame clock with
  `settleTicks = 1` (the 15-16 settle; on 17+ SwiftUI's completion usually ends the motion first).
- `scroll(to:)` arms the feed and does not start the clock when nothing else needs it (not tracking / zooming /
  resizing, clock off). `cancelMotion` and `finishTransactionMotion` disarm.
- Native parity: no work native does not do in r0 (no schedule change, no empty ticks); per frame one run-loop block
  instead of a TimelineView tick (graph update). Nothing moves later: the first presentation update is the frame
  after the first drawn change, as before (didScroll count per run identical: 120 vs 120).
- Diag check (27.0 Debug, -ZT5Count): HT6 r0 carries no clockBody/tick/step; whole run 2 clock ticks (HT5 127).
- The hop is a CFRunLoopPerformBlock on the main run loop (+ wake-up), not DispatchQueue.main.async: a main-queue
  hop never runs inside a test's `pump` (a run loop nested in a main-queue job), which stalled every hosted transaction.

## M1 lane (real iOS 15.0 / 16.0) must check

1. D11: InteractionGateUITests (ztron rows) and InteractionGateTests (hosted, preferred = the 15/16 path there):
   no `isEnabled == false` during a deceleration / app animation; a press held through an app-animated `scroll(to:)`
   fires on lift; a catch never fires a Button; a drag cancels the press; the header Button rows. 15/16 use the D31
   UIKit touch observer (no catch arming), so the catch row is the one that can differ.
2. HT6 drawn feed on 15/16: SwiftUI must evaluate the content `GeometryEffect` on every frame of a `withAnimation`
   `scroll(to:)` with no TimelineView running (no `addAnimationCompletion` there: the motion ends by the clock's
   settle ticks started from the drawn target). Check: phase reaches `.idle`, `didEndScrollingAnimation` fires once,
   `didScroll` once per drawn frame (count vs frames), presentation equals the drawn offset (TargetPresentationTests,
   ScrollToTests, LayoutHostTests, ProxyTests hosted on 15.0 / 16.0).
3. The CFRunLoopPerformBlock hop runs off-main records (async renderer) on the main run loop in UITracking mode too
   (a drag-free animation during a held finger elsewhere): common modes.
4. C2 r0 on 15/16 (seam lab pull) vs native. (Catch arming, `GatedGestureAttach`, runs only on 17.x: 15/16 use the
   UIKit observer, 18+ spatial events; 17.5 keeps one arming flip at the pull start.)

## 4. Verdict rows, A9 (b') via vv5.py (16.11 voids, FULL only at >= 16 pairs)

Lane 27.0 p Debug, one batch (v27pD-a), NT vs F5 (= HT5, app .c5c.hd) vs F6 (= HT6 fabb427, .c5c.h6d; the hop there is
DispatchQueue.main.async, HT6b's run-loop block is the same timing in the app), interleaved ABC rotated, load < 30.
Stopped at rep 7 (cost lock starved: ~1 rep per 13 min between 15:20 and 16:51, none 16:51-17:50). NOT a full row.

| speed | pairs | voids | window med F5/F6 vs NT | window p95 F5/F6 vs NT | stL med F5/F6 vs NT | stL p95 F5/F6 vs NT | verdict F5 / F6 |
|---|---|---|---|---|---|---|---|
| n | 5 | 2 (host stall, reps 1, 4) | 1.35/1.46 vs 4.17 | 2.28/2.37 vs 5.59 | 4.37/3.91 vs 3.94 | 16.90/4.82 vs 4.72 | FAIL / FAIL (p95 +0.10) |
| f | 7 | 0 | 1.34/1.34 vs 3.86 | 2.45/2.30 vs 5.57 | 4.43/4.76 vs 4.12 | 7.43/5.34 vs 4.97 | FAIL / FAIL |
| L | 7 | 0 | 1.26/1.25 vs 4.09 | 2.26/1.87 vs 5.67 | 4.64/3.54 vs 3.06 | 6.94/4.51 vs 6.74 | FAIL / FAIL (med) |
| M | 6 | 1 (no start row) | 1.30/1.23 vs 3.77 | 2.43/2.55 vs 6.24 | 4.98/4.79 vs 5.69 | 6.89/5.50 vs 8.90 | PASS / PASS |

Sign tests (stL, F6): n 2/5, f 3/7, L 4/7, M 2/6: none significant; the failures are the pooled median / p95 rule.
NT's stL is its r2 (text re-layout, 3.9-7.2 ms); F's stL is r0 (F6 r0 med 3.5-4.8 vs F5 4.4-4.8).
Unmeasured lanes: 27.0 p Release, 17.5 Debug / Release, 27.0 f (no cost-lock window; a second 27.0 p batch never ran).

## 5. Tests on the final tree (4a6134c)

- Hosted 27.0, full (HT6b a2933de): 928 tests / 90 suites, failing only the two known tip failures
  (aRuntimeOverflowChangeFollowsTheSameSequence, aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent) = clean tip.
  The first HT6 run (fabb427, main-queue hop) failed ~20 tests: every hosted transaction stalled (hop never ran in pump).
- Hosted 17.5, 10 transaction suites (InteractionGate, TargetPresentation, ScrollTo, LayoutHost, Proxy, Position,
  ScalingHeaderHosted, HeaderSlideBehind, TargetRegistry, DrawnCatch), 107 tests: 1 open failure,
  `ScrollToTests.hostedScrollToAnimatesOnlyInsideWithAnimationAndNeverRunsContentBodies` (both paths, also driven):
  the ambient `scrollTo(id:)` inside withAnimation does not end at 600 / idle on 17.5 (its later rows fail after it).
  OPEN: not reproduced in the app (17.5 seam lab, diag build: pull and release end; didScroll 120 = HT5; 2 clock ticks
  per run vs 125). Full 17.5 suite not run.
- Demo UI 27.0 (HT6b): HeaderUITests 20/20 (content.body / header.builder gates inside); InteractionGateUITests ztron
  4/4, native press-through and drag rows pass with the same readouts as ztron (press: fired 1, y 8, hook 1; drag:
  fired 0, y 140; tap at rest fires). Native catch row: XCUI taps after the native deceleration (app idle; fired 1 at a
  still y), so it is an expected failure, not a parity datum. 17.5 UI rows: unmeasured. PanUITests /
  ContentOverlayUITests: not run.
- S4: content bodies 0 in the hosted body-count suites and HeaderUITests; HT6 adds no body (presentation writes as
  before). A2: not run (unmeasured). Intended D11 look change: controls in the content and the header no longer render
  disabled during a deceleration or an app-animated scroll (pan rows, banner / profile header Buttons, any screen
  whose content holds a Button / Toggle while it moves without a finger).

## 6. Status, risks, next

Outcome open. HT5 (D11) is landed with tests; HT6 removes the r0 clock work (the only r0 item over noise) and
tightens stL p95, but 27.0 p Debug still fails n / f / L on stL at 5-7 pairs; Release, 17.5 and 27.0 f unmeasured.
Risks: HT6 changes when presentation updates on 15/16 (no completion: the settle ticks start from the drawn target;
a drawn value that never equals the target exactly would hang as in HT5); the 17.5 hosted ScrollTo row above;
the run-loop hop runs in common modes. Next: rerun ScrollToTests row on 17.5 with logs (is completion firing; does the
last drawn value equal the target), then a full 17.5 suite; then 16-rep batches per lane; then the remaining r0 item
(the two hit-gate `allowsHitTesting` flips, it2) via one shield leaf.
Mapping: `git log fa4278b..claude/cool-stonebraker-0015c9 -- Sources/` = 5a10e38 (R1-RC1 shape-base fix); its
Sources diff applies 3-way cleanly on this tree (git apply --check -3).
