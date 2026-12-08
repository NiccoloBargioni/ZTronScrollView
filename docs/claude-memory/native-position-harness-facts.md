---
name: native-position-harness-facts
description: "Measuring SwiftUI's scroll-position / geometry APIs against ours: harness traps that made native look wrong (PARITY-s1, s2), and where the measured native semantics live"
metadata:
  node_type: memory
  type: project
  originSessionId: bf4d2b6d-d578-4ead-b884-246ab44b9290
  modified: 2026-11-16T17:34:51.211Z
---

Measured 2026-10-25 (PARITY-s1, demo `-ZTronScreen positionParity`, report `docs/design/PARITY-positions.md`, raw logs in the side-session notes `parity-s1/`). Each trap below first made SwiftUI look defective:

- A `GeometryReader` in a `.background` **around** the `.scrollTargetLayout()` container makes SwiftUI's `scrollPosition(id:)` answer `nil` after a user scroll (27.0). Put offset probes inside the first row instead.
- `ScrollPosition()` has id type `Never`: SwiftUI then never writes a `viewID` (only `isPositionedByUser`). Use `ScrollPosition(idType: Int.self)` (the docs' example does).
- Setting a binding to the value it already holds is a no-op, so a harness "Reset" that sets `id = 0` / `ScrollPosition(edge: .top)` does not scroll SwiftUI back when the binding was never written — reset through a `ScrollViewReader` too. This plus 17.5's defect (no `scrollPosition(id:)` writes for a non-lazy stack) was M6-s3's "SwiftUI reports 0".
- A lazy stack drops the probed first row once it scrolls out: the probe goes stale. On 18+ read `onScrollGeometryChange` instead; compare ids on lazy stacks.
- `.alwaysByOne` with a drag that ends on a cell boundary flips between cells with touch slop; drag to mid-cell.
- The xcodebuild UI logs contain binary bytes: `grep` silently matches nothing, use `grep -a`.
- PARITY-s2 (2026-10-26, geometry section `-ZTronParity geometry`, report `docs/design/PARITY-geometry.md`): SwiftUI's
  memberwise `ScrollGeometry(...)` computes `visibleRect` = offset + container, while the one SwiftUI delivers spans
  container + insets — never rebuild a native geometry from its fields to compare. Rows removed by `Shrink` keep their
  last visibility value unless dropped on disappear (the last call differs per OS). On 17.5 the middle pane misses the same
  short drags with or without our twin (`-ZTronParityTwinOff 1` control): XCUITest, not the library. At an exact
  nearest-anchor tie SwiftUI keeps the row it had. A vertical `ScrollView` hugs narrower content (container 200 in 390).

- PICKER-s1 (2026-11-04): `UIKitControlsScreen`'s native offset reader (a `GeometryReader` preference in the `ScrollView`'s content
  background + `onPreferenceChange`) stayed at 0 while the native `ScrollView` scrolled on 27.0, so every native "y = 0" baseline
  built on it (DBG-s4's) was vacuous. Read native offsets from UIKit in the demo (`NativeScrollProbe`: the window's non-table
  `UIScrollView`s, `contentOffset + adjustedContentInset`) and pin the reader with a sanity drag that must move it.
- UIKITPAN-s5 (2026-11-16): in topology `nativePage` the page itself holds the wheel picker, so `NativeScrollProbe.read()` took it
  for the inner scroll view and reported the page offset as 0 by construction; U4's "the page does not scroll" rows passed
  vacuously. `NativeScrollProbe.page()` reads the outermost `UIScrollView`; `UIKitPanUITests.testPageDragScrollsThePage` is the
  sanity row. Every "stays 0" row needs a sibling row that moves the same reader.

**Why:** the user's rule (Orchestration Open item 9) makes behavioural parity with native mission-critical; a harness error reads as a native defect and gets documented instead of fixed.

**How to apply:** before calling a native behaviour a defect, check these traps; the measured native semantics (content-space points, continuous write-back, nearest-anchor rule, content-size rule, OS differences D55, defects D54) are in the report — read it rather than re-measuring. See [[ui-test-harness-gotchas]], [[shared-simulators-use-private-clones]].
