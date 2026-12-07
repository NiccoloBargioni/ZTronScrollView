---
name: native-refresh-control-facts
description: "Native ScrollView + .refreshable pull law, trigger law and the harness traps that faked a parity gap (DBG-s11)"
metadata:
  node_type: memory
  type: project
  originSessionId: 67041763-43a1-43e4-b352-a3c72ce3d1f8
  modified: 2026-11-01T11:03:53.556Z
---

Measured 2026-11-01 (DBG-s11, `docs/progress/DBG-s11.md`, 27.0 + 17.5):
- Native `.refreshable`: 1:1 for the first 60 pt past the 10 pt hysteresis, then UIKit's band on the rest; trigger at shown pull ≈ max(75, 0.2·viewport). With no refresh control the plain band applies, and ours matches it.
- Trap: once refreshing, `contentInsets.top` is +60 while `contentOffset` stays continuous. So `-(offset + inset)`, `onGeometryChange` global frames and XCUI accessibility frames all read 60 pt short. Read `contentOffset` alone.
- Trap: on 17.5, a `.simultaneousGesture(DragGesture(minimumDistance: 0))` on a native ScrollView stops it from scrolling at all (27.0 still scrolls).
- Trap: XCUI waits for the native refresh spinner to go idle, so a tap or a query during a native refresh lands after it ends.
- Since D67 (2026-11-01) ours follows the same law (a 1:1 hold run at every pushing refresher edge, automatic trigger). The demo's refresh list is 360 pt, so its trigger is 75, crossed after ≈ 98 pt of travel. Size UI-test pulls so the crossing comes late in the drag; otherwise the 0.6 s action ends before XCUI looks. A drag that runs past a `.loadMore` end also fires it.

**How to apply:** before calling a refresher parity gap, measure with `CalibrateUITests.testPulls*` + `scripts/compare-pull.py`. See [[native-position-harness-facts]] and [[ui-test-harness-gotchas]].
