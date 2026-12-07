# s3-C · criterion C (pinch release) · 2026-10-19 · side session, Fable 5.1
Result: Orchestration step 2 ticked. Commits: 755c872 (PanCoordinator fix + PinchPanTests), docs commit after it.
- Probe `ZoomUITests/testPinchInsideLimitsReleasesWithoutMotion` was GREEN on 27.0 pref+forced and 17.5 pref before any change:
  XCUITest lifts both fingers in one batch (counters 30→30 / 31→31, same scale and centre, no bounce). So (C) as the user sees it
  is the STAGGERED lift (one finger up, the other a few ms later), which XCUITest cannot express.
- Traced that path through PanCoordinator (18+ spatial observer) and reproduced four defects with unit tests before fixing:
  (1) synthesized pan never ended on touchesEnded → session stuck .dragging, isTracking true, clock running, next pan jumped;
  (2) a lift ≤ 20 ms after the hand-off flung at the finger's pinch-phase speed (tracker + DragGesture.Value.velocity);
  (3) hand-off during the release bounce fed a touch-down that caught = cancelled the bounce (zoom stayed past the limit);
  (4) a DragGesture appearing under a synthesized pan jumped by its pinch-phase travel; a stale dragEnded did too.
- Fix (PanCoordinator only, D20 in Orchestration): touchesEnded releases a synthesized pan (no gesture velocity, session idle);
  tracker reset at every hand-off + `panContinuedFromPinch` nulls fallbackVelocity; no restart while the bounce runs, the pan
  restarts where the finger is after the settle; late DragGesture rebases, stale dragEnded dropped.
- Tests: unit 166/166 on 27.0 + 17.5; ZoomUITests 7/7 on 27.0 pref, 27.0 forced, 17.5 pref. Not run: 17.5 forced, full demo suite.
- Pending (user): confirm (C) on ZTronTesting with natural lifts. If a small drift remains after a staggered lift, the knob is the
  hand-off release's rest rule (restDistance 1 pt / negligibleReleaseVelocity 20 pt/s), not the pinch.
- User follow-up raised in this session: `.ztronScrollBounceBehavior(.always, axes: .horizontal)` "does not work" in the 16:9
  image tree (GeometryReader + frame(width: proxy.size.width) + aspectRatio 16:9). Read-through found no defect from the
  environment key to the rubber band to the transform; diagnostic unit test added (FittingAxisBounceTests). See the session.
- Bounce follow-up (end of session): FittingAxisBounceTests committed (fd48b09) and green on 27.0, both OS paths: the coordinator
  path rubber-bands a fitting horizontal axis with .always AND .automatic (.basedOnSize does not). Remaining suspects are above it:
  (1) a ScrollArbiter (ZTronPages pager) in the user's tree → SPEC S12 l.610 makes canFollow false for a fitting axis, pager takes the
  swipe by contract; (2) standalone → SwiftUI layer, needs a demo repro (card proposed: "Horizontal .always bounce lost in the 16:9
  image tree"). Unrelated gap noticed, not fixed: ArbitrationParticipant.isZoomEnabled is hard-coded false ("arrives in M4").
- Bounce ROOT CAUSE (measured, D21): ContentTransform's fast path required the drawn size == committed viewport within 0.01 pt;
  SwiftUI gives the effect a pixel-rounded size (288.0 vs 288.125 for the 16:9 box + 62 pt bar) → every frame at rest took the
  resize path, which clamps → no rubber band/bounce drawable on any axis, any behavior; also the launch transaction never settled
  (phase .animating at rest, content not hit-testable). Fix: 1 pt tolerance on size and insets (`isPlainFrame`). Handoff
  docs/progress/USER-s2.md; demo flag -ZTronResizeBounceAlways; ResizeUITests testUserTree{Vertical,HorizontalAlways}…IsDrawn.
- Two more user reports fixed (USER-s2.md): D22 double tap "animates then snaps" = progress spring 0→1 settled with POINT thresholds
  (settled at ~50 %, then end values written at once) → thresholds scaled by the animation's screen travel (ZoomAnimationTests).
  D23 one-finger-lift "ugly snap" = offset out of bounds at the first lift started the zoom bounce under the remaining finger →
  only a scale past its limit bounces at a hand-off; the pan holds the overscroll (rubber band) until the last lift; non-bouncing
  axes clamped under a pinch; adapter makes magnify-end-with-one-finger the hand-off event (PinchPanTests section 7).
  Follow-ups: calibrate the programmatic zoom spring vs native (slower than native now); pinch overscroll linear vs native rubber band.
- Programmatic zoom calibrated (user asked to do the card here; USER-s3.md): spike `-zoomCal` UIScrollView screen (UIKit stays in the
  spike per CLAUDE.md) + ZoomCalibrationUITests + scripts/compare-zoom-calibration.py. Native = UIKit ease-in-out (0.42,0,0.58,1),
  fixed duration min(0.40, 0.125 + 0.19·(ratio − 1)), symmetric, same curve for scale and offset, model zoomScale jumps at once,
  didZoom once. Spring cannot fit (rms ≥ 0.09). New ZTronScrollPhysics.ZoomTiming (+ UnitBezier) replaces the progress spring in
  applyZoom; fixtures zoomSet2/zoomSet8/zoomBackFrom8/zoomRect8 reproduced within rms 0.012. Open: didZoom cadence per frame vs once.
- D24 done here (user asked): pinch offset past an edge rubber-banded per bouncing axis (pan's band), clamped otherwise; hand-off
  continuity exact; bouncesZoom = scale only. didZoom stays per frame by SPEC l.41 / M4 §6 (documented). Unit 176/176 both sims,
  ZoomUITests 7/7 both. Commits 02a9f0d + 998add8 (USER-s4.md). Side session s3-C total: all-models 10% → 18%, Fable 18% → 36%.
  Left for the orchestrator: step 3 (full demo UI re-run, both paths); user device checks of C, D20–D24.
- D25 (user video 12:52, 16:9 tree on 998add8): the REAL lift snap = one-frame jump 2x → 4x when one finger lifts. Cause: after the
  spatial observer's hand-off, SwiftUI still delivers the magnify gesture's last .changed (cumulative magnification); the inactive
  PinchSession treated it as "change without began" (15–17 fallback) and re-armed at the current scale with base 1 → scale × m.
  Fix: PinchSession.gestureEndPending (ignore .changed until the gesture's .ended); adapter always sends .ended after the hand-off.
  Tests in PinchSessionTests + PinchPanTests section 8. Video frames via ffmpeg (sheet in the session scratchpad).
- CLOSED 2026-10-19: the user confirmed on the device (main ≥ 1486752) criterion C, the 16:9 bounce (D21), the double tap (D22) and
  the lift snap (D25). Nothing of s3-C is pending on the user. Left for the orchestrator: step 3 (full demo UI re-run, both paths,
  now covering D20–D25), MC freeze decision. Final: all-models 10% → 20%, Fable 18% → 39%.
- D29 (2026-10-20, orchestrator-relayed user report "second finger again on screen during the one-finger continuation → snappy animation"):
  commit 46725ad. Cause: the observer re-arms the pinch at the re-touch, then the OLD magnify gesture (SwiftUI ends it only when all
  touches end) reports its cumulative magnification and PinchSession applied it with base 1 → scale × m in one frame. Fix in
  PinchSession only (observer-begun session: first .changed = base; .began resets base 1). Not XCUITest-expressible; unit-tested both
  paths; full suite 302/302 in a clean worktree on 17.5. Open: ordering "DragGesture ends at the second landing BEFORE the observer's
  count change" → pan flings a frame then catch; guard proposed (hold .dragEnded while panContinuedFromPinch until touchesEnded, drop at
  count ≥ 2) to implement in PanCoordinator when it is free (M8b-1 holds uncommitted edits there). USER-s4.md addendum D29.
- D29 guard committed 677dd60 (after M8b-1 landed): PanCoordinator.heldRelease — a release after a hand-off waits for touchesEnded
  (released from now) or is dropped at a second finger / .began; PinchPanTests section 10; full suite 349/349 in a clean worktree on 17.5.
  M8b chain: M8-1 proposed as a card (task_5de84078) → M8b-2 → M8b-3.
