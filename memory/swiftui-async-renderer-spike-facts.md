---
name: swiftui-async-renderer-spike-facts
description: "D76 engine on SwiftUI's AsyncRenderer was dropped (D109, 2026-12-09): probe flip rebuilds layers, effect-only writer misses new/reset layers; where the renderer never runs"
metadata:
  node_type: memory
  type: project
  originSessionId: d65ceda0-af75-476a-a14f-6da695c85c10
  modified: 2026-12-08T23:43:00.848Z
---

The user dropped the async-renderer lead for the D76 raster engine on 2026-12-09 (D109: "Abbandona, tieni E, ma documenta…"). E, the main-thread engine, stays. The alternative is documented for a reopening in d76-magnified §19.8 / §19.9 (master doc in the side-session notes, copied in the repo's docs/design/M8b-s8-d76-magnified.md) and as a patch in docs/design/spikes/. The scratch branch is claude/spike-async-engine 426f6a6, based on the engine base claude/d76-engine-s9 c842d8b. Both are local only.

SwiftUI facts the spike measured (27.0 preferred and 17.5):
- Removing a UIViewRepresentable from an animated subtree needs `.transition(.identity)`. Otherwise it stays in the tree for the whole transaction and the renderer stays on main.
- When the probes leave, SwiftUI rebuilds the header's layers. UIView-backed layers become plain ones, so a weak list of layers recorded at rest is dead by the first magnified frame.
- A GeometryEffect's `effectValue` runs on the AsyncRenderer thread in animated pulls, releases, refreshes and morphs. That holds only when no platform view is in the subtree.
- The effect runs on main with unanimated state steps (finger-like input; about half of evaluations), with a TimelineView in the header, and always on the `-ZTronForceAllFallbacks` lane, where the touch observer's UIKit view keeps the main renderer.
- An effect-only writer cannot see layers SwiftUI creates or resets mid-pull, so it shows hundreds of stale frames when header text appears or changes.
- TSan and the Main Thread Checker do not cover CALayer writes.

**Why:** the lead would have cut the pull's main-thread busy time from about 43 % to about 5 % (engine-off level), but it can't meet A7 or the user's no-skip rule ([[feedback-no-animation-skips]]).

**How to apply:** don't re-propose the async-renderer engine unless a §19.9 reopening condition holds. Read §19.9 first. Related: [[cost-measurement-harness-facts]].
