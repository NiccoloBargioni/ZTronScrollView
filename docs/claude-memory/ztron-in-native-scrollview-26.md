---
name: ztron-in-native-scrollview-26
description: "A ZTron view in a native ScrollView never scrolls the page on iOS 26+ (26 SDK): the first recognizer to begin owns the touch, a tie goes to SwiftUI; no pure-SwiftUI fix; the harness and the supported nestings (DBG-s8, D47)"
metadata:
  node_type: memory
  type: project
  originSessionId: fa872122-d45a-4bd6-b99a-57425fc0baf5
  modified: 2026-10-21T23:19:16.328Z
---

Measured in DBG-s8 (2026-10-22, `docs/progress/DBG-s8.md`, NESTED-arbitration §6.1, SPEC S12): on 26.0.1 / 26.1 / 26.2 / 26.5 / 27.0 a drag that starts on a `ZTronScrollView` inside SwiftUI's own vertical `ScrollView` never scrolls the page, also for a horizontal carousel that cannot follow a vertical drag (17.5 / 18.5: the page scrolls 50 of 60 pt). It is not the library: any recognized SwiftUI `DragGesture` / `SpatialEventGesture` on any view in a native page does it; `Button`, `TapGesture`, `LongPressGesture`, `MagnifyGesture` and a masked (`.subviews`) gesture do not.

- Mechanism (KVO + call-stack probe `MixedUIKitProbe`): the page's `UIScrollViewPanGestureRecognizer` begins, SwiftUI's `UIKitResponderGestureRecognizer` (on the ROOT hosting view) begins in the same touch sample, UIKit's new `Gestures` framework coordinator puts the pan back to `.possible` with no state notification and drops it from the touch for good. The first recognizer to begin owns the touch, a tie goes to SwiftUI (a `DragGesture(minimumDistance: 12…55)` begins later and is blocked: page 50, 0 callbacks).
- Gated by the app's LINKED SDK: `vtool -set-build-version iossim 15.0 18.5 -replace` + `codesign -f -s -` on the built demo (own bundle id, `ZS_APP_IDS`) makes a 26.5 runtime behave like 18. `UIDesignRequiresCompatibility` changes nothing. Reported by others as FB18199844.
- No pure-SwiftUI remedy: `name:`, `including:`, high priority, cancelling after the begin, `SpatialEventGesture`, a per-axis host (`minimumDistance` is NOT measured in the gesture's coordinate space) all fail; a larger `minimumDistance` N only lets the page win while the first touch sample past 10 pt is shorter than N (flicks cross both thresholds in one sample). Deterministic only with a UIKit pan whose delegate allows simultaneous recognition and declines non-horizontal drags in `gestureRecognizerShouldBegin` (outside SPEC S2: the user's call).
- Supported nestings: a `ZTronScrollView` page (arbiter), a native horizontal `ScrollView` inner, drags starting outside. `ztronScrollDisabled(true)` still blocks the page on 26+ (open item 13 (b)).

**Why:** a future session that sees "page 0" on 26+ or builds a pager/carousel inside a native page must not re-derive this; and when iOS 28 / a 26.x / 27.x fix lands `MixedTopologyUITests.testVerticalDragOverTheCarousel` (strict `XCTExpectFailure`) goes red by itself.

**How to apply:** re-measure with `MixedProbeUITests` (`TEST_RUNNER_ZS_VARIANTS='plain,drag10-sim,drag16-sim~300,zt-h,uikit-pan-axis'`, `ZS_PROBE=1 ZS_PROBE_DIR=…` for the recognizer log); never read a velocity-dependent number from one run at host load > 300 (a plain band drag gave 16 instead of 50 once); XCUI drag samples: first sample past 10 pt is ~11 / 14 / 20 / 16 / 25 / 44 pt for `XCUIGestureVelocity` 150 / 300 / 600 / 1000 / 1500 / 2500. Related: [[swiftui-gesture-priority-facts]], [[sheet-drag-sharing-on-18x]] (the same "a recognized SwiftUI drag takes the touch" family), [[ui-test-harness-gotchas]].
