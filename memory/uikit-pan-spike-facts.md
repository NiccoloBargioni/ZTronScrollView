---
name: uikit-pan-spike-facts
description: "UIKit-pan facts measured in spike U1 (UIKITPAN-s1) that U2/U3 rely on: hysteresis-free translation, reset .cancelled timing per OS, isDescendant hit-view trap on 17.5, lift order, OS-dependent native nested boundary, .disabled not cutting a representable; item 47 control-claim facts (UISwitch internals, prevention set, 4 pt rule, SwiftUI host recognizer)"
metadata:
  node_type: memory
  type: project
  originSessionId: 382f67b4-6bfc-4203-8edc-412b6d1591ef
  modified: 2026-11-16T17:34:45.303Z
---

Measured 2026-10-27 on 17.5 / 18.0 / 18.5 / 18.6 / 26.0.1 / 26.1 / 26.2 / 26.5 / 27.0 (docs/progress/UIKITPAN-s1.md, demo probes in `Demo/ZTronScrollViewDemo/Probes/`, harness `UIKitPanProbeUITests` with `TEST_RUNNER_ZS_UKP=1`, tables by `scripts/uikitpan-table.py`).

- `UIPanGestureRecognizer` begins after ~10 pt of finger travel, and its `translation` at the first `shouldBegin` / `.began` EXCLUDES that hysteresis (0.3 pt at 150 pt/s): decide the axis from velocity below 8 pt.
- A reset (`isEnabled` off/on) of an active pan yields exactly one `.cancelled`: synchronous inside `isEnabled = false` on 17.5 / 18.x, asynchronous (before the next main-queue turn) on 26+. A reset in `.possible` yields none. Arm the swallow on reset.
- A window observer's `touchesEnded` arrives before the pan's `.ended` action in the same event (every OS).
- Window route on 17.5: `touch.view` is a SwiftUI drawing subview (`CGDrawingView`, `_UIGraphicsView`) beside the anchor, so `anchor.isDescendant(of: touch.view)` rejects the view's own drags; "same view-controller root view" works and still rejects a covering sheet.
- `.disabled` does not disable a `UIGestureRecognizerRepresentable` or a window recognizer: read `\.isEnabled` yourself.
- V that works: simultaneous only with `scrollArbitrationGestureName`, require failure of recognizers on a `UIControl` (UISlider has its own pan on 26+), refuse touches on UISlider/UISwitch (17.5's UISlider has none). "Always simultaneous" double-moves the native page and Slider/wheel.
- UIKit's own nested-scroll boundary is OS- and speed-dependent: on 26.x a vertical inner list takes every angle ≥ 10°, on 27.0 a vertical scroller needs ≥ 30° from horizontal; a horizontal inner takes ≤ 40° slow, up to 50° (27.0) / 70° (26.x) fast.
- `.scrollView(axis:)` is visible inside a ZTron viewport only under SwiftUI's own `ScrollView` (not List, Form, TabView(.page), sheet, ZTron outer).

**U2 (UIKITPAN-s2, 2026-10-28, e516704 on `claude/keen-lichterman-cfa1e6`):** the pure core, decline / settle / F1 / revival and `NestedScrollArbiter.participantDeclined` are in; the shell contract for U3 is in `docs/progress/UIKITPAN-s2.md`. Two traps: F1's "credit the whole first sample" means building `PanSession.baseline` from a ZERO translation (hysteresis 0 makes the recognition sample move nothing); `NestedScrollArbiter.containerOwner` begins a lazy sequence and caches its decision, so two probes in one test need `endSequence()` between them.

**Item 47 control claim (UIKITPAN-s5, 2026-11-16, 17.5 / 18.5, tables in `docs/design/UIKIT-control-claim.md` §3):** a `UISwitch`'s hit view is a plain `UIView` three levels inside it (walk four superviews). The switch has its own `UIPanGestureRecognizer` + `UILongPressGestureRecognizer` (on `UISwitchModernVisualElement`), so a claim that prevents every recognizer breaks it (slow Toggle drag T 0): prevent only the recognizers of `UIScrollView`s that cannot scroll x. Claiming at touch-down also steals a 60° diagonal from the page: decide at 4 pt, horizontal-dominant. Making the claim wait for the page's pan (`shouldBeRequiredToFail(by:)`) changes nothing. The 17.5 fast Toggle flick fails because SwiftUI's hosting-view recognizer begins before the switch's pan; preventing that recognizer for claimed switch drags (B2) fixes it.

**Why:** U2/U3 implement the UIKit path from these; re-deriving them costs a 9-lane run.

**How to apply:** fold into the design's corrections C1–C7 (handoff); re-measure with the harness on a new OS. Related: [[ztron-in-native-scrollview-26]], [[sheet-drag-sharing-on-18x]], [[shared-simulators-use-private-clones]], [[ui-test-harness-gotchas]].

**Shell tests on 26+ (UIKITPAN-s5, 2026-11-17):** UIKit 26+ ignores `state = …` on a recognizer that a test feeds scripted touches
outside its gesture environment (it stays `.possible`; 17.5 moves). Gate state checks with `if #available(iOS 26, *)` and assert
the side effects (owner calls, counters) everywhere. `reset()` called by the test still runs.
**xcodebuild after a failing unit run** spends up to 600 s in `simctl diagnose` unless `-collect-test-diagnostics never` is passed
(the demo UI runner passes it; `scripts/test.sh` does not): add it to scripts/test.sh runs.
