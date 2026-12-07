# Touch-based UIKit controls under the always-on SpatialEventGesture observer, 26.0 / 26.5 / 27.0 (DBG-s4, 2026-10-21)

Commits on branch `claude/competent-engelbart-ce0375` (worktree `/Users/admin/Documents/ZTronScrollView/.claude/worktrees/competent-engelbart-ce0375`), on top of
DBG-s3's tip `f9558bd` (the user confirmed D34 on 2026-10-21): `0f31184` (fix D36 + demo screen + 9 tests), then `958cacb` (handoff `docs/progress/DBG-s4.md`, Orchestration D36 / item 11
(b) closed + (d), SPEC S2/S3/S12, design rows, STATE row). The decision is D36 because D35 is USER-s5's on `main`; D34 also names the content-gate decision on `claude/ecstatic-ramanujan-bd7af2`.

## One paragraph
With the observer's `SpatialEventGesture` attached (preferred path on 26+), a SwiftUI `Stepper` (tap, hold), `Picker(.segmented)` (tap), compact `DatePicker` and `ColorPicker`
inside a `ZTronScrollView` never react on 26.0 / 26.5 / 27.0: the observer's recognizer (`UIKitResponderGestureRecognizer`, `cancelsTouchesInView`) begins at the touch-down and
UIKit withdraws the touch (probe: `hitView=UIStepper` at touch began, no `touchDown`, `hitView=nil` at touch ended). Recognizer-based controls (Slider, Toggle, Menu, TextField,
Button) are fine; with the observer detached (`--forced`) and on 17.5 / 18.5 (armed fallback) everything works. Fix D36: `spatialEvents` + `liveMagnifyCentroid` `minimumOS` 28.0.
The user confirmed D36 on 2026-10-21 (D34 had kept `SpatialEventGesture` from 26, confirmed the same day, before this was measured). Alternatives in the handoff: observer only for zoomable views; the D31 UIKit observer on 26+ (18/18 on 27.0).

## Files here
- `DiagProbe.swift.txt`, `diag-hooks.md`: the temporary UIKit probe (UIControl events + `UITouch.gestureRecognizers`), how it is hooked in (scratch copy of the tree, never committed).
- `diag-stepper-270-preferred.log` (observer attached: no touchDown, hitView=nil), `diag-stepper-270-forced.log` / `diag-stepper-270-fixed-preferred.log` (works), `diag-segdrag-270-forced.log`
  (the pan's recognizer begins at the second move and takes the touch from the UISegmentedControl), `diag-color-175-forced.log` (17.5: the touch missed the colour well: activation point).
- `lane.sh` (one OS lane on a private clone), `lane2.sh` (+ `uikit` / `forced+uikit` modes), `lane-diag.sh` (probe tree), `lane-exp.sh` (experiment tree), `matrix.sh` (pairs per OS),
  `after.sh`, `full.sh` (whole demo UI suite), `unit.sh` (unit suite on a clone). All use `scripts/test-demo-ui.sh` / `scripts/test.sh`; edit the hard-coded scratchpad / worktree paths.
- `results-all.txt`: the run log of the session (every lane, before and after). `ZZExploreUITests.swift.txt`: the throwaway exploration test (hierarchy dumps; not committed).

## Numbers (UIKitControlsUITests, 9 tests)
- before (D34 tree): 27.0 preferred 5 red (stepper tap + hold, segmented tap, compact date, color); 26.0 / 26.5 preferred the same 5 (+ 2 pan limitations counted red in the first test version);
  forced / 18.5 / 17.5: only the 2 pan limitations (segmented drag, wheel offset).
- after: 27.0, 26.5, 26.0, 18.5, 17.5 × preferred, forced: 9/9. Full demo UI suite preferred: 27.0 95 executed 5 skipped 0 failures; 26.5 95 / 4 skipped / 0. Unit 588/588 on 27.0 and 17.5.

## Side findings worth a sibling's attention
- Wheel pickers: a vertical drag on `Picker(.wheel)` / `DatePicker(.wheel)` also scrolls a ZTronScrollView (y = 50 on 18.5 / 26.x / 27.0, 1 on 17.5; native ScrollView 0). Unnamed gestures: still 50.
  `-ZTronPanGestureMode gesture`: y = 0, `PanUITests` 9/9 on 27.0, but that branch ignores the arming gate (Stepper hold fails: 8/9 of UIKitControlsUITests). `high`: the wheel does not turn.
- A drag across a segmented control is cancelled by the pan on every OS (taps work): inherent to a SwiftUI `DragGesture` ancestor.
- Two clones of the 26.0 device booted together hung `xcodebuild test` at 0 % CPU twice; run 26.0 lanes alone. `simctl clone` of the iPhone 15 Pro 17.5 once got "stuck in creation" (iPhone 15 cloned fine).
- A lane in `--uikit` mode lost two taps at host load 700-950 and was 18/18 when calm: read UI failures against `uptime`.
- Editing a lane script while a lane runs it breaks the lane at its post-processing (bash reads scripts incrementally): copy, do not edit in place.
