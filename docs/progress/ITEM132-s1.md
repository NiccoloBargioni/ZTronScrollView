# ITEM132-s1 handoff · 2026-12-18 · Opus 5.5 · max (side session from the item 132 coordinator)
Status: done for item 132 (D121), gated on 17.5 / 18.5 / 26.5 / 27.0 (every diagonal row equals native; the nine suites and the
full unit suite show no regression). New open item 134. Branch `claude/item132-diagonal-offset` = `claude/clever-gates-ecddbc`
(849c4dc) + 37099d2 (the build) + 957065c (the review's fix round) + the docs commits. Not pushed by this session, not merged. (A push by another process at 16:27:08 created `origin/claude/item132-diagonal-offset` at 849c4dc,
before any commit of this session; see Open.)

The task (from the coordinator): bring open item 132 to native parity: make the drag's offset equal native's without changing when
or to whom a drag is given; measure native at several angles and speeds on 4 OSes, horizontal and nested views included; UI rows
asserting native's offsets; the slider rows' 45–55 back to 50; unit tests for the rule.

## What was measured (design `docs/design/ITEM132-diagonal-drags.md` §2)
Scratch rows `testM132…` (patch `docs/progress/ITEM132-s1-data/measure-rows.patch`), native and ZTron, 17.5 / 18.5 / 26.5 / 27.0;
new demo topologies `hplain`, `hnested`, `vnested`, `both` beside `plain`, `nested` and `pager`. Slow drags held 0.3 s before the
lift, plus 600 pt/s and a flick:
- a one-axis view begins when the travel along its axis reaches 10 pt and lags exactly 10 pt on it (V34: 30; H56: 30; V56: 50);
- a two-axis view begins when either axis reaches 10 pt; each axis lags its travel at that sample (B9 50 / 8, B34 50 / 32, B45
  40 / 40, B18 50 / 17);
- 27.0 fails a drag more than ~60° off a one-axis view's axis (scrolls at 56° and 60° vertical, fails at 60° horizontal and from
  62°); 17.5 / 18.5 / 26.5 scroll at every angle measured, to 80°;
- identical on the four OSes otherwise; ZTron before: +2 to +5 pt on every diagonal, 17 where 27.0 scrolls 0, 9 where all scroll 0;
- XCUI's fast drags held before the lift fling natively (D49's event-free pause): not usable for offsets.

## Changed
- `Sources/ZTronScrollView/Gesture/PanSession.swift`: `Drag.engagement` (waiting / engaged / failed) and `gap`; `follow` engages a
  waiting drag by `start(_:hysteresis:lock:cutoff:env:)`; `baseline(presentation:absorbing:)`; `offAxisCutoff(osMajor:)` (27+:
  60°, earlier: none); `PanEnvironment.offAxisCutoff`; a lift that never engaged releases with zero velocity; the UIKit path reads
  the finger's displacement by the same rule (F1 kept where UIKit's begin is the rule's, without a displacement, after a missed
  touch-down, and at hysteresis 0).
- `Sources/ZTronScrollView/Gesture/PanCoordinator.swift`: `peekEnvironment()` sets the cutoff; `restartPan` engages at once.
- Tests: `PanEngagementTests` (new, 15 tests), `PanSessionTests` (the diagonal credit), `UIKitPanShellTests` (a scripted translation
  made UIKit's).
- Demo: `UIKitControlsScreen` (`ColumnsContent`, `columnsView`, `NativeScrollProbe.nested()`); `UIKitControlsUITests`: 18
  `testDiagonal…` rows, `sliderMostlyVertical` asserts 50 below 26.
- `docs/SPEC.md`: S6 "Pan" amendment (D121); S14 "Sliders" and "Diagonal drags".
- `docs/design/ITEM132-diagonal-drags.md` (new); `docs/progress/ITEM132-s1-data/` (readouts, patch, scripts).
- `Orchestration.md`: item 132 fixed, item 134 new, D121, status line, session log.

## Decisions
- D121: see Orchestration. The recognition, the owner ask, the slider route, the pickers' decline and `.beginDragging` are
  unchanged; only when the content starts to follow and what it leaves behind.
- The cutoff is an OS behaviour of `UIScrollView` (27.0 only), keyed on the runtime OS as `UIKitPanCones`; 60° from the lone-view
  sweep (U1's N cone for 27.0 is 65°, the midpoint of a 10° sweep; the UIKit path's cones are unchanged).
- A drag that never starts releases with zero velocity (a shallow flick flung before); its drag callbacks still come at the lift,
  as for a horizontal drag on a vertical view today: open item 134, not changed here (callbacks are "when a drag is given").
- Regressions found by this step's own unit run and fixed in it: a pan restarted from a pinch's remaining finger waited for 10 pt
  again (`PinchPanTests`, `ZoomStateTests`); a scripted UIKit translation equal to the displacement (`UIKitPanShellTests`).

## Open
- Item 134 (new): drag callbacks of a drag that never moves the content.
- Item 131 (ITEM131-s1): `hnested` 40 left / 60 up goes to the outer natively, to the carousel in ZTron (the same rule-1 race);
  `pager` 60 right / 40 up to the pager natively, page 0 in ZTron. Recorded in the shared notes for that session.
- Not measured: the N context (a ZTron view in a native page) natively at > 45° (the UIKit path's change is derived from U1's
  per-axis translation and the lone-view rule); 15 / 16; real fingers; fast drags' offsets (XCUI flings after a hold).
- `origin/claude/item132-diagonal-offset` exists at 849c4dc (pushed by another process at 16:27:08, with every other branch and
  `main`); this session pushed nothing.

## Tests
Readouts in `docs/progress/ITEM132-s1-data/readouts/`. Private clones, one UI lane at a time under the lock (alternating with
ITEM131-s1's lanes), the UI gate and the unit suites at 957065c unless stated.
- **Verification on 27.0** (lane vZ-27, D121 at 37099d2's rule with the 60° cutoff): every m132 row of rounds 1 and 2, the
  `testDiagonal…` rows and the mostly vertical slider rows, 61 / 61; every offset equals native's where the same view takes the
  drag (all one-axis, nested, carousel, pager-page and two-axis rows, the cutoff rows, 600 pt/s, the flick); the two rows where
  another view takes the drag natively (C56, P34) are item 131's.
- **The nine suites** (UIKitControls, MixedTopology, NestedPager, Pager, Pan, ButtonDrag, UIKitPan, Header, ControlClaim), default
  lane, 146 tests each (the base's 128 + the 18 `testDiagonal…` rows): 27.0 129 / 0 / 17 (base 110 / 1 / 17), 17.5 143 / 0 / 3
  (base 125 / 0 / 3), 18.5 143 / 0 / 3 (base 124 / 1 / 3), 26.5 129 / 0 / 17 (base 111 / 0 / 17) (passed / failed / skipped; the
  base is ITEM130-s1's gate at 28a527d, its two reds the known `NestedPager` settle race). The 18 rows print the same offsets on all
  four OSes but the cutoff rows (65° / 72°: 0 on 27.0, 30 / 10 below).
- **Full unit suite** (1295 tests): 17.5, 18.5, 26.5 1295 / 1295; 27.0 1292 / 1295: `ContentGatePulseTests.thePulseDrops…`
  (forced path; it drives `ZTronScrollState` directly, no pan session: 1 of 3 red alone at 957065c, 1 of 3 at the base 849c4dc)
  and `PickerDeclineTests.switchingAtRunTime…(explicit: true)` (item 133's sibling: green alone 3 / 3 at 957065c and at the base).
  The run before the cutoff change and the fix round (37099d2's rule, 65°) was 1295 / 1295 on all four.
- **Touched suites** (`PanEngagementTests`, `PanSessionTests`, `UIKitPanSessionTests`, `PinchPanTests`, `ZoomStateTests`,
  `UIKitPanShellTests`): 87 / 87 on 27.0 after each change.
- **The new rows in the other lanes** (the 18 `testDiagonal…` and the 3 mostly vertical slider rows, 21 tests): native 27.0
  21 / 21 and native 17.5 21 / 21 (the two cutoff regimes; 18.5 / 26.5 natively are rounds 1 and 2, the same drags), `--uikit` 17.5
  21 / 21 (the 15–16 touch-observer path), `--forced` 27.0 21 / 21. The native lanes print the same offsets as the ZTron lanes.
- Coverage: no file under `Gesture/UIKit/` changed (the UIKit gate's files are untouched); `PanEngagementTests` covers every branch
  of the new rule (start's wait / fail / engage, the one-axis test, the lock, the UIKit gap and its fallbacks, the lift).
- Cost: no per-frame work (a few comparisons per drag sample while waiting, one `atan2` at a one-axis engagement); D100's cost runs
  stay paused.
