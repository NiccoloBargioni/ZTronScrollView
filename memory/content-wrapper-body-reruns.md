---
name: content-wrapper-body-reruns
description: "How library wrappers around the user's content can re-run content bodies on 17.5 (custom Layout measuring subviews, a VStack rebuilt in the container body), and SwiftUI's own low-rate \"@self changed\" noise"
metadata:
  node_type: memory
  type: project
  originSessionId: 1a90ee75-160d-4fc9-b6b5-fa417d3f6eef
  modified: 2026-10-21T17:58:21.330Z
---

Measured in MULTIVIEW-s1 (2026-10-21, D44/D45). The setup: a stateful child in `ZTronScrollView { A; B }` whose sibling resizes on
a parent re-render, 4 runs per variant, on 17.5 and 27.0.
- A custom `Layout` whose `sizeThatFits` calls `subviews.first?.sizeThatFits(...)` re-ran content bodies on 17.5: 2 of 4 runs,
  and 0 of 4 with the call removed. Plain frames (`fixedSize` → `frame(width: 0)` → `frame(maxWidth: .infinity)`) measure the
  content without that effect.
- The implicit `VStack`:
  - built inside `ScrollContainer.body`: a re-run on every resize;
  - stored as a bare `VStack` in `init`: 4 of 4 runs;
  - stored as a tiny wrapper `View` (`ImplicitScrollStack`, body `VStack { content }`) built in `init`: 1 of 4.
- SwiftUI's own `ScrollView` and a plain `VStack` in the same rig also re-ran the child 1 of 4 on 27.0 (`_printChanges`:
  `@self changed`), more often with `@State var id = UUID()` fixtures.

**Why:** body-count assertions on a parent re-render are noisy even natively, so a single red run is not proof of a regression.
The same wrapper choices, though, multiply the rate. That is how the D44 first draft regressed.

**How to apply:**
- Compare body counts against a native `ScrollView` / `VStack` in the same rig, over at least 4 iterations per variant
  (`-test-iterations 4`).
- Prefer constant `@State` initial values in fixtures.
- Never make a content host's `Layout` measure its subview. Store content wrappers as a `View` built in `init`.
- Related: `ContentOverlayLayout` (M6b) also measures subviews. The iOS 15.0 simulator needs macOS ≤ 14; 15.5 and 16.0 run up to
  macOS 26.
- See [[ui-test-harness-gotchas]] and [[shared-simulators-use-private-clones]].
