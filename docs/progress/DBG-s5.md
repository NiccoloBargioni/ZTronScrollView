# DBG-s5 handoff · 2026-10-21 · Sonnet 5.5 (Debugger) — a vertical drag on a wheel picker inside a `ZTronScrollView` (DBG-s4 Open 3)
Status: done — **from iOS 26 a drag on `Picker(.wheel)` / `DatePicker(.wheel)` no longer scrolls the content** (D40, `PanGestureMode.adaptive`: the pan is a `.gesture` while the view shares its drags with no other
scroller). Below 26 nothing changes, on purpose (below). Buttons, Slider, Stepper hold, nested pagers, zoom, catch-then-drag and the arbiter cases are intact on 27.0 and 26.5 (matrix below). Branch `claude/sharp-banach-dadf23`
= `claude/competent-engelbart-ce0375` (DBG-s3 D34 + DBG-s4) + `main` (c19bb2e D38, 7190525 D39) + this work. Not merged anywhere, nothing pushed.

Merge notes (read before integrating):
- **DBG-s4's D36 is D37 here** (`db10891`): `main` took D36 for the sheets (f8ed310) while DBG-s4 was in flight; every `D36` on DBG-s4's lines became `D37` (main's D36 untouched; `main`'s D38 / D39 already say "D34 and D37 are on the DBG-s5 branch"). Mine is **D40**.
- `main` was merged in at 7190525 (`cd20a2f`, conflicts only in `Orchestration.md`, kept both sides); main has moved on (81711b6, D41 M6b, D42 on another branch): a dry-run merge conflicts only in `Orchestration.md` and `docs/progress/STATE.md` (adjacent decision / row additions), code and SPEC merge clean; the work after the main merge is one commit ("DBG-s5 (D40): …", the branch tip), the three `DBG-s5 wip` commits before it are the exploration. The `ztronScrollYieldsToSheet` session edits `GestureAttach` too: its `including: .subviews` mask has to go on every attachment of `.adaptive` (the
  `.gesture` of pan + armed observer and the two simultaneous ones of the shared case).

What was measured (27.0 unless said; every lane on a private `simctl clone`, own derived data, `-collect-test-diagnostics never`; host load 5–1000 from other sessions, so flakes are read against a control run):
1. **Mechanism.** Content y after a 60 pt slow drag / a 120 pt flick on the month wheel (`UIKitControlsUITests`, probe over `-ZTronPanGestureMode`):

   | pan attach | 27.0 | 26.5 | 18.5 | 17.5 |
   |---|---|---|---|---|
   | `.simultaneous` (before) | 50 / 110, wheel turns | 50 / 110 | 50 / 110 | 1 / 0 |
   | `gesture` (`.gesture(observer.simultaneously(with: pan))`, ungated) | 0 / 0 | 0 / 0 | 50 / 110, **wheel does not turn** | 50 / 110, **wheel does not turn** |
   | observer simultaneous + pan `.gesture` | 0 / 0 | 0 / 0 | 0 / 0 | 1 / 0 |
   | `adaptive` (final) | 0 (`UIKitControlsUITests`, strict, both paths) | 0 (same) | not selected below 26 | not selected below 26 |

   A plain `.gesture` defers to a recognizer of a view under the finger (the wheel's UIKit scroll view), a `.simultaneousGesture` does not: that is the whole fix. On 17.5 the wheel's recognizer takes the touch before the pan has used
   up its 10 pt hysteresis (1 pt either way): nothing to fix. `high` stops the wheel from turning (DBG-s4).
2. **Why `.gesture` cannot simply replace the pan.** SwiftUI starves an ancestor's `.gesture` pan while a view inside it has ZTron's gestures, simultaneous ones included: `NestedPagerUITests` 7 of 13 red with every pan a `.gesture`, the
   same 7 with only the inner simultaneous, 13/13 with the container latch. So `.adaptive` keeps the simultaneous pan and observer when the view (a) answers an arbiter (a pager's, an outer view's, also `.independent`) or (b) has had
   a `ZTronScrollView` appear in its content (`InnerScrollViews`, one-way latch fed by `NestedScrollArbiter.register` and the `.independent` inner's `onAppear`, applied only while no finger is down: changing the attach under a drag
   cancels it). `testIndependentLoneInnerStillLetsTheOuterPage` (new, `-ZTronNestedLone`) is red without the `.independent` presence (0 ≠ 1) and green with it.
3. **Where the observer goes (found by the full suite, not by the targeted ones).** With the armed observer as a separate simultaneous gesture BESIDE the `.gesture` pan, a touch that lands on a decelerating scroll view and drags on
   (the catch, then the drag) delivers no drag sample to the pan: `RefreshUITests.testLoadMoreAppendsRowsAtTheBottomEdge` (two flings 1 s apart, the second one is caught) failed 8 of 8 on 27.0 preferred and 7 of 8 forced
   (`.simultaneous`: 1/8 and 0/8; the two flings end at y = 440–461 instead of 520). Pan screen, catch + drag, `pan.ev.drag` for the second touch: `.simultaneous` +29…37, observer beside `.gesture` pan **+0** (3 of 4 runs), observer
   inside the pan's `.gesture` while armed (`gestureArmed`, `adaptiveArmed`) +32…37 (8 of 8). `.adaptive` is that last shape: the combined gesture while armed, the bare pan at rest (the swap happens when `CatchArming` flips, with no finger
   down). New regression test `PanUITests.testACatchThenDragFollowsTheFinger`: **red 4 of 4** (0 samples) with the observer beside the pan, green with the final shape. After the fix the load-more test is as flaky as before in both
   modes (27.0, 8 iterations each, load 400–800: preferred `adaptive` 0/8, `.simultaneous` 1/8; forced 2/8 and 1/8): its pull peaks near the 100 pt trigger (94 pt at the lift in passing runs), so any timing noise decides it.
4. **Why from iOS 26 and not 18** (ZTron inside a native `ScrollView`, `-ZTronScreen mixed`, `MixedTopologyUITests`, a characterization test, preferred path; `page` = how far the native page scrolled under a 60 pt vertical drag, the last two
   columns are `-ZTronPanGestureMode simultaneous` and `adaptive` = `.gesture`; below 26 `adaptive` is a DEBUG override that maps to `.simultaneous`):

   | drag | 17.5 | 18.5 `.simultaneous` | 18.5 `.gesture` | 26.5 and 27.0, either |
   |---|---|---|---|---|
   | vertical over a horizontal ZTron carousel | page 50, carousel 0 | **page 50**, carousel 0 | **page 0**, carousel 0 | page 0, carousel 0 |
   | horizontal over the carousel | page 0, carousel 58 | same | same | same |
   | vertical over a vertical ZTron list | page 50, list 1 | page 50, list 0 | page 0, list 50 | page 0, list 50 |
   | vertical over a native band | page 50 | page 50 | page 50 | page 50 |

   On 18.5 `.gesture` would stop the carousel from letting the page scroll under the finger (a common layout); on 26.5 / 27.0 both attaches already block it. Hence `PanGestureMode.current` = `.adaptive` from 26, `.simultaneous` below.
   (The 26.0 lane hung at 0 % CPU before any test, as DBG-s4 warned; 26.0 itself is not measured, 26.5 and 27.0 are.)
5. **Not changed on purpose:** iOS 28+ (`SpatialEventGesture` as the observer) and the UIKit-observer path of 15–16 (also `-ZTronForceUIKitObserver` on 26+) keep `.simultaneous` (`PanGestureMode.attached`, unit-tested) until measured
   inside a `.gesture`; 15–16 cannot run here (the attach is unchanged there).

Changed:
- `Sources/ZTronScrollView/Gesture/PanGestureAdapter.swift` — `PanGestureMode.adaptive` (default from 26, `attached(usesSpatialEvents:usesUIKitObserver:)`), `GestureAttach.sharesDrag`, the three always-present attachments with `isEnabled:`,
  `InnerScrollViews` latch (+ `appeared` / `settle`), `sharesDrag: arbiter != nil`; `NestedScrollArbiter.onInnerAppeared`; `ArbitrationRegistration` calls it for an `.independent` inner; `PanCoordinator.isTouchActive`.
- Tests: `PanAttachTests` (6), `PanUITests.testACatchThenDragFollowsTheFinger`, `NestedPagerUITests.testIndependentLoneInnerStillLetsTheOuterPage`, `UIKitControlsUITests` wheel assertion strict from 26 (expected failure below: y = 50 on 18.x,
  ≤ 1 pt on 17.5; `assertStayedAtTop` prints `UICTL offset …` and takes a tolerance), `MixedTopologyUITests`; demo: `NestedPagerScreen` `-ZTronNestedLone`, `MixedTopologyScreen` (`-ZTronScreen mixed`).
- Docs: SPEC S12 (wheel bullet), `design/M3-pan.md` §8, Orchestration D12 amended + D40 + open item 11 (d) + item 12 + log, STATE row, this note.

Decisions: D40 (Orchestration). The numbering (D36 → D37 for DBG-s4, D40 for this) is above.

Open (also Orchestration item 12; (b) and (c) are open items 38 and 37 since D84, required fixes):
1. A vertical drag that starts on a ZTron view inside a native `ScrollView` does not scroll the page on 26.5 / 27.0 with either attach (18.5: 50 pt): `NESTED-arbitration.md` §6 row B said the native outer scrolls whenever its pan begins. A follow-up card
   was proposed; `MixedTopologyUITests` is its harness (not measured on 26.0 / 26.1 / 26.2).
2. A wheel inside a nested inner, a pager page, or a scroll view that holds scroll views still scrolls the content (by design: the arbiter needs both recognizers).
3. Below 26 the wheel keeps scrolling the content on 18.x (y = 50). An axis rule (`.gesture` only for views with a vertical axis) would fix 18.x but changes a vertical ZTron list inside a native page (the list wins 0/50 instead of the page 50/0): the user's call.
4. iOS 28: re-measure `UIKitControlsUITests`, the catch tests and the wheel with the spatial observer inside a `.gesture`, then drop the exception in `attached(usesSpatialEvents:usesUIKitObserver:)`.
5. Known flakes seen in these lanes, none related to the attach (control runs): `ProofUITests.testNoClockTicksAtRest` on fresh clones (DBG-s1/s3), `PanUITests.testCatchDuringDecelerationDoesNotFireButton` and `UIKitObserverUITests.testTouchStopsDeceleration`
   (timing: the tap must land while the fling decelerates; 27.0 forced, 5 iterations, load 560–800: `.simultaneous` 2/5, `adaptive` 1/5), `RefreshUITests.testLoadMoreAppendsRowsAtTheBottomEdge` (above), `RefreshUITests.testCustomIndicatorFollowsTheModes`
   ("no matches" for the indicator that already left), `UIKitControlsUITests.testStepperPressAndHoldAutoRepeats` and `testColorPickerOpensAndReportsAColor` (element not found / picker slow; `testStepperPressAndHoldAutoRepeats` 0/10 red in both modes
   on 27.0 preferred), `ObservationUITests.testDelegateModifiersAndPhasesShareOneOrder` (0/10 red in both modes).

Next: 1. the user decides open items 3 (an axis rule for 18.x) and 1 (a follow-up for the native-outer page scroll); 2. a session for iOS 28 betas (item 4); 3. integrate: the `ztronScrollYieldsToSheet` mask (merge note).

Tests (library code under test = `5928124`; later commits only split `MixedTopologyUITests` and touch docs; every lane on a private `simctl clone`, own derived data, `-collect-test-diagnostics never`, host load 5–1000):
- Unit (`scripts/test.sh` on clones): **623 tests / 55 suites green on 27.0 (183 s) and on 17.5 (249 s)**. `scripts/check-uikit-scope.sh` 93 files, 0 violations; Release build clean; `Packages/ScrollArbitration` untouched.
- Demo UI, whole suite (`scripts/test-demo-ui.sh`, 167 executed per lane = 165 + 2 new; the second 27.0 sample 170 with `MixedTopologyUITests` split in four), red counts per lane (what each is is below):

  | OS (attach) | preferred | forced |
  |---|---|---|
  | 26.5 (`adaptive`) | **0** | 1 (`testTouchStopsDeceleration`) |
  | 27.0 (`adaptive`), sample 1 | 5 | 5 |
  | 27.0 (`adaptive`), sample 2 | 4 | 5 |
  | 18.5 (`simultaneous`) | 4 | 5 |
  | 17.5 (`simultaneous`) | 4 | 2 |

  The reds, all single-lane except the first three: **pre-existing on `main` 7190525, measured on its own tree on 18.5, preferred and forced:** `ScrollDisabledUITests.testSheetMediumScrollDisabledStopsTheView` (offset 165 ≠ 0: D38 was verified on
  27.0 + 17.5 only) and `SheetUITests.testD1_ours` ("sheet.reset" not found); DBG-s2's keyboard step `PanUITests.testControlsUsable` (18.5, 17.5, 27.0 forced); the fresh-clone flake `ProofUITests.testNoClockTicksAtRest`; the catch-timing
  `UIKitObserverUITests.testTouchStopsDeceleration` (441 / 449 / 488 vs 440 or a 1 pt drift; that test forces the UIKit observer, which keeps `.simultaneous`) and, in the first 27.0 sample, `PanUITests.testFlingThenRest` (didScroll 4 < 20) and
  `TargetsUITests.testNativeAndZTronTargetVelocityUnits` (`ours.vy` 0); launch / accessibility harness at load: "No matches found for … Button" right after `launch()` (`SheetUITests` ×6, `TargetsUITests` ×2, `ResizeUITests`,
  `UIKitControlsUITests` stepper tap / hold and the ColorPicker), "Failed to terminate" (17.5 / 18.5: `PanUITests.testRubberBandAtTopReturns`, `SheetUITests` ×2), a test runner that took 3 min to set up an automation session and restarted
  (27.0 preferred: the wheel test, which is green in every other lane), `NestedPagerUITests.testInnerWhenZoomedPinchZoomsInner` (173 s, 17.5 forced), `RefreshUITests.testOverlayPullSpinsAndRests` / `testCustomIndicatorFollowsTheModes` /
  `testLoadMoreAppendsRowsAtTheBottomEdge` (the pulls peak at 100.4 pt against a 100 pt trigger, so load decides them), `ObservationUITests.testDelegateModifiersAndPhasesShareOneOrder` (a `v:` report between two entries).
- **Controls, same load for both attaches (27.0):** whole `UIKitControlsUITests` ×3: `adaptive` 27/27 green on both paths, `.simultaneous` 24/27 on both paths with exactly the wheel test red 3 of 3 (the regression test's red / green);
  stepper hold ×10: 0 red in both modes; observation order ×10: 0 red in both; `testFlingThenRest` + `testNativeAndZTronTargetVelocityUnits` ×8: 16/16 in both; top-edge overlay pull ×10 per mode and path: 40/40 refreshed, peak 100.4 in both;
  `testLoadMoreAppendsRowsAtTheBottomEdge` ×8 (final structure): preferred `adaptive` 0, `.simultaneous` 1; forced 2 and 1; `testACatchThenDragFollowsTheFinger` red 4 of 4 with the observer beside the `.gesture` pan.
- Red / green evidence of the new tests: wheel (above), catch-then-drag (above), `testIndependentLoneInnerStillLetsTheOuterPage` red 0 ≠ 1 without the `.independent` presence on 27.0, `PanAttachTests` (6).
- Not run: 15 / 16 (no runtime on this Mac), 26.0 (the lane hung before any test; DBG-s4's warning), 26.1 / 26.2, iOS 28.
Usage: not measured.
