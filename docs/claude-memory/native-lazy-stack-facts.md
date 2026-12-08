---
name: native-lazy-stack-facts
description: "Native LazyVStack/HStack/VGrid ignore explicit alignment guides and Text baselines (17.5 + 27.0); lazy-test traps (sync pump, probe trigger, D-number reservations)"
metadata:
  node_type: memory
  type: project
  originSessionId: 9a558676-7ec1-491d-8d30-408087501d87
  modified: 2026-11-03T12:33:14.109Z
---

Facts measured in M9-s1 (2026-11-03) on 17.5 and 27.0, recorded in docs/design/M9-virtualization.md §11 as D82:
- Native `LazyVStack`, `LazyHStack` and `LazyVGrid` ignore explicit alignment guides. A row's `.alignmentGuide` is ignored, and
  so are a `Text`'s baselines: `.firstTextBaseline` puts rows at the bottom. A custom `AlignmentID` uses its `defaultValue`.
  `VStack`, `ZStack` and frames do honour guides. Ours matches native through `LazyDefaultGuide`.
- Synchronous Swift Testing tests never run `Task {}` or `DispatchQueue.main.async` inside `pump()`. Schedule deferred work
  with `RunLoop.main.perform(inModes: [.common])`.
- A `ReaderProbe` whose output depends on a cold input that also arrives as `@State` (the container frame) fires its `onChange`
  twice in one frame. The result is SwiftUI's "action tried to update multiple times per frame" warning. Fix: keep the probe a
  hot-only trigger and compute the value in the body from `peekGeometry()`.
- The M8b-s8 plan on cool-stonebraker reserves D75–D81 and items 34–35, so M9-s1 took D82 / item 36. See
  [[decision-numbers-collide-across-sessions]].

**Why:** the M9 Q7 resolution assumed that native lazy stacks honour guides. Measuring showed they don't, so parity meant the
opposite of the premise.

**How to apply:** for any lazy-container alignment question, compare against these facts before building. For the window-probe
pattern, see [[content-wrapper-body-reruns]] and [[swiftui-first-seen-type-byte-compare]].
