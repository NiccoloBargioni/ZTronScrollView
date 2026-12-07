---
name: swiftui-gesture-priority-facts
description: "Measured SwiftUI gesture-priority facts on 18.5 / 26.5 / 27.0 that decide how ZTronScrollView attaches its pan (.gesture vs .simultaneousGesture, observer placement)"
metadata:
  node_type: memory
  type: project
  originSessionId: e38f44ae-2249-4580-846c-96f5c5be9943
  modified: 2026-11-16T17:34:48.518Z
---

Measured in DBG-s5 (2026-10-21, D40, `docs/progress/DBG-s5.md`); the repo docs (SPEC S12, `design/M3-pan.md` §8) carry the numbers, this is the quick map.

- A **descendant UIKit recognizer** (wheel picker's scroll view) beats an ancestor's `.gesture` but not its `.simultaneousGesture`: that is why a wheel drag also scrolled the content (y = 50) with the old simultaneous pan.
- An **ancestor's `.gesture` is starved by any gesture of a view inside it**, simultaneous ones included (outer ZTronScrollView with an inner one: 7 of 13 NestedPager tests red). So arbiter participants and containers must keep `.simultaneousGesture`.
- A **separate simultaneous observer beside a `.gesture` pan** starves the pan of every touch the observer saw go down (catch on a decelerating view, then the drag: `pan.ev.drag` +0). The armed observer has to be inside the pan's own `.gesture`.
- `.gesture` on an **18.x** ZTron view also stops it from sharing a drag with a **native `ScrollView` around it** (carousel in a vertical page: page 50 → 0 pt); 26.x / 27.0 already block the page with either attach (why, and why nothing in pure SwiftUI fixes it: [[ztron-in-native-scrollview-26]]). 17.x: wheel moves the content 1 pt either way.
- Changing the attach (isEnabled / gesture type) under a finger cancels the drag: flip only when no touch is down.

**How to apply:** touching `GestureAttach` / `PanGestureAdapter` needs the WHOLE demo UI suite (the catch + drag bug showed only in `RefreshUITests.testLoadMoreAppendsRowsAtTheBottomEdge`), plus `PanUITests.testACatchThenDragFollowsTheFinger`, `NestedPagerUITests`, `UIKitControlsUITests` (wheel), `MixedTopologyUITests`. Compare a flaky test against a control run of the other attach (8–10 iterations each) before believing a red.

**Sheets (DBG-s7, 2026-10-21):** inside a `.sheet` on 18.0-18.6 a `.simultaneousGesture` drag is SHARED with the sheet's pan (the sheet moves/dismisses, the content gets ~0 translation), `.gesture` / `.highPriorityGesture` freeze the sheet; 17.5 / 26.0 / 26.5 / 27.0 freeze it for every kind. See [[sheet-drag-sharing-on-18x]].
- **Axis rule (D47, SHEET-s3):** the exclusive pan is selected from iOS 18 only for views with a vertical axis; the sheet's drag is vertical, a horizontal carousel in a native vertical page would lose the page scroll (50 → 0). Any exclusive pan also starves a native horizontal `TabView(.page)` pager under a horizontal swipe (18.5: tab 1 → 0; 26+ blocks it with either attach). A pure-SwiftUI gesture cannot be direction-aware, so this cost has no cheap mitigation; ZTronPages' arbiter is the supported pager topology.
- **Lane infrastructure (SHEET-s3):** `xcodebuild`'s raw log is written in bursts and a healthy run can sit 8+ minutes between "Test Case" lines at startup under load, so a log-mtime watchdog needs a 15-20 min threshold and must kill the `xcodebuild` process itself (`pgrep -f 'Xcode.app/.*/xcodebuild test .*-derivedDataPath <dd> '`), NOT the `run-filtered.sh` bash wrapper: killing the wrapper orphans xcodebuild and the lane then starts a second run on the same device. Under load `simctl clone` fails with "stuck in creation state" about every second time: retry 3x, then `simctl create` a fresh device of the same type and runtime (a fresh device can fail ProofUITests.testNoClockTicksAtRest).

- **26+ Buttons vs `.gesture` (INTEG-s2, 2026-11-03, D86):**
  - An ancestor's `.gesture` gets no touch while a child SwiftUI Button's press is alive, until the finger leaves its slop.
  - A drag that starts on a Button freezes the content for ~110 pt, then jumps.
  - Run off the screen edge, the Button fires and the content stays at 0 (native 474).
  - `.highPriorityGesture` keeps Buttons but breaks UIKit sliders and the wheel.
  - So no single attach keeps Button, slider and wheel together. D40 did not land as the 26+ default (D86); the wheel on 26+ is open item 39.

- **One SwiftUI recognizer per hosting view (UIKITPAN-s5, 2026-11-16):** SwiftUI carries every gesture of a hosting view on one UIKit recognizer (`UIKitGestureRecognizer` on 17.5, `UIKitResponderGestureRecognizer` on 18.5), so UIKit code cannot tell an app's ancestor `DragGesture` from ZTron's own pan. In a native `ScrollView` with an app `DragGesture` above it, native gives that gesture a drag that starts on a UIKit control and the control does not move (17.5 Slider / Toggle, 18.5 Slider). Measure this case before calling a control route parity (`UIKIT-control-claim.md` §3.6).
