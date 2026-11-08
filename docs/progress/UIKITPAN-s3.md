# UIKITPAN-s3 handoff · 2026-11-08 · Opus 5.5 (side session; build session U3 of docs/design/UIKIT-pan.md, scenario N only)
Status: done. This is the shell and the wiring for D60's N on branch `claude/uikitpan-u3-u5-dcb75f`: `claude/sheet-s2-core` (e7c060e) was
merged in at 98ebadc and U3 was committed at 0efa652. The S rows were dropped because D87 folds S into SHEET's proxy. Nothing was
pushed or merged into main.

Decision D95 (agreed with SHEET-s4 on 2026-11-08; user-accepted 2026-11-08, with the 26.5 SheetYield failure to be fixed first by SHEET-s4):
- U3 builds on `claude/sheet-s2-core` and writes the generic shell: the per-view latch, the path selection, the detector, the
  representable attach, the D31 anchor form, the coordinator's per-sequence latch and `PanEvent.direction`. `.inNativeScrollView` is
  `1 << 0` beside S2's `.inSheet`, and `.standard = [.inSheet]` is unchanged.
- The path selection runs S2's `SheetPathSelector` first (yield → opt-out → sheet → today). It is the only sheet decision, and the
  N arm comes after it.
- SHEET S3 adds only the sheet-specific wiring on top of U3. `ZTronDragPath.sheetProxy(route)` is a stub that keeps today's
  SwiftUI path exactly; the attribution stays `.unresolved` until S3 resolves it, so no sheet changes behaviour.
- One writer at a time on `PanGestureAdapter` / `PanCoordinator` / `PinchGestureAdapter` / `ZTronUIKitPanOptIn`. The hand-over
  note is in the side-session notes folder (`UIKITPAN-s3-handover.md`).

Changed:
- `Gesture/UIKit/UIKitPanPath.swift` (new, pure):
  - `ZTronDragPath` and `ZTronDragPathSelector`: `select`, `nativePageHolds`, `cones` (26.x 45/85, 27+ 45/65), and the
    `nativePageSupported` SDK/OS gate (`#if compiler(>=6.2)` + `#available(iOS 26, *)`);
  - `ZTronDragPathState`: the latch box (first set wins, one DEBUG log `uikitpan.latchIgnored`), the detector flag that publishes
    only on a flip, and the opaque shell slot.
- `Gesture/UIKit/UIKitPanRecognizer.swift` (new, UIKit):
  - `UIKitPanShell`: the V ctl delegate, U2's observer contract, the second-finger reset with the swallow, and the action. The
    viewport space comes from the D31 anchor. Before the core decides, it asks the picker rule (D88).
  - `UIKitPanGesture` (`UIGestureRecognizerRepresentable`) and the `NativePageDetector` leaf.
  - `UIKitPanAttach`: passes through unless the view latched N where N can run.
- `ZTronUIKitPanOptIn.swift`: `.inNativeScrollView`, with D91's warning in its doc comment.
- `UIKitPanCore.swift`: `.dragChanged` carries `direction` = location − start.
- `UIKitTouchObserver.swift`: `panShell` sees every output before the coordinator; the anchor hands the shell its view.
- `PanSession.swift`: `.dragChanged(…, direction: CGSize? = nil)`; `Pending.heading` drives `.askOwner` and the directional lock.
- `PanCoordinator.swift`:
  - `dragPath`, and `sequenceUsesUIKitPan` latched at the touch-down;
  - F1 as `env.translationExcludesHysteresis = dragPath.usesUIKitPan`;
  - `uikitPanInput(cones:isEnvironmentEnabled:)` with the container: a nested one-axis outer at 30°, or a `ReferenceScrollArbiter`'s
    own axis and tolerance;
  - `pickerAbsorbsUIKitPan(direction:)`.
- `PinchGestureAdapter.swift`: recognition only while the sequence is on the UIKit pan.
- `PanGestureAdapter.swift`:
  - it latches and selects the path, and disables the SwiftUI pan and observer on the UIKit path (`GestureAttach.uikitPan`, 18+ arm);
  - the D31 observer feeds the core on the UIKit path, in the anchor form (`.id(feedsCore)`) for N-latched views only. Every
    other view keeps the old if/else form;
  - a view on the UIKit path reports pickers through its own recognizer.
- `scripts/check-uikit-scope.sh`: UIKit type names are now scoped (11 new fixtures). `scripts/coverage-uikit.sh` lists the new suites.
- Tests: `UIKitPanPathTests` (13) and `UIKitPanShellTests` (14, on a real `UIWindow`); `UIKitPanCoreTests` expects the direction.

Decisions (implementation):
- **No `ZTronCapability.uikitPan`.** N's gate is `ZTronDragPathSelector.nativePageSupported`, so `forceAllFallbacks` cannot reach
  it. This differs from the design §5 list, but the behaviour is the same and the public enum gets no new case. The unit test pins
  the gate to the runtime.
- **No window route, no `receives(hitView:…)`, no `controllerRoot`:** they were S-only (15–17). On 15–25 an N-opted view builds
  today's code.
- **Picker absorb on the UIKit path:** the shell declines before the core when the sequence began on a wheel under
  `ztronScrollPickersAbsorbDrags(true)` and the direction is y-dominant. This is the same rule as `pickerAbsorbs`; without it, the
  UIKit pan would take the touch from the wheel's scroll view (they are not simultaneous).
- **Measured on 27.0:** SwiftUI makes a `UIGestureRecognizerRepresentable`'s recognizer only when a touch hit-tests it, not at
  attach. So make / update / action are covered by the UI lanes (U4), and the unit test asserts only the detector.

Open:
- Pre-existing on 26.5 (not U3, measured at 98ebadc): `SheetYieldTests.flippingTheFlagCostsTheContentNothingBeyondAnyEnvironmentKey`
  (preferred) reports more content bodies for the yield flag than for an unrelated environment key.
- Not measured yet (U4): everything on a device or simulator under touch. That covers the N matrix and the cone sweep against
  native, Buttons / Slider / Stepper / wheel on the UIKit path, pinch on the path, the detector flip with `content.body` 0, and
  M-3 (the first drag after appear).
- C2 rows not reachable by XCUI are unit-covered: the reset with the swallow, the dangling cancel, the velocity fallback, and the
  delegate answers.

Next:
1. U4: the N demo (drafted, uncommitted: `MixedTopologyScreen` `-ZTronUIKitPanN`, `UIKitControlsScreen` topology
   `nativePage`), then `UIKitPanUITests`.
2. U4: rewrite the coverage gate per §6 (regions, merge every profdata, multi-lane), then the matrix and the full UI suite on
   17.5 / 18.5 / 26.5 / 27.0 under the lane lock.
3. U5: the docs.

Tests (private devices `u3-27` / `u3-265` / `u3-185` / `u3-175`, `simctl create`; host load 5–25):
- `scripts/test.sh` with 14 suites (UIKitPanPath, UIKitPanShell, UIKitPanCore, UIKitPanSession, UIKitPanDecline, PanSession,
  PickerDecline, UIKitObserverShell, PinchSession, PinchPan, NestedArbitration, SheetPath, SheetYield, DelegateOrder):
  188 tests passed on 27.0, 17.5 and 18.5.
- 26.5: 187 of 188 passed. `SheetYieldTests.flippingTheFlagCostsTheContentNothingBeyondAnyEnvironmentKey(path: preferred)` fails
  every time (4 of 4 runs). It fails identically at 98ebadc (main + S2, before any U3 code), so it is pre-existing on 26.5 and not
  U3's. It is listed as open for SHEET-s2 / the yield owners; 27.0, 18.5 and 17.5 pass it.
- `scripts/check-uikit-scope.sh`: 25 fixtures, 0 violations. `scripts/build.sh`: green.
