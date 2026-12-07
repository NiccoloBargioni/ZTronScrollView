---
name: sheet-first-viewport-per-os
description: "A SwiftUI sheet's first content viewport differs per OS (17.5 = 72 × 0 first); state recorded at a zero viewport must keep the start edge (D90)"
metadata:
  node_type: memory
  type: project
  originSessionId: 100841e8-eabd-4bb1-b826-324517f1f4b5
  modified: 2026-11-08T11:17:14.041Z
---

A `.sheet`'s content receives a different first viewport on each OS (FIRSTLAYOUT-s2, 2026-11-08, demo H1–H6 event logs):
- 17.5: **72 × 0** first (zero height, before any layout), then the real size (393 × 409.7 medium, 393 × 739.3 large) with a 34 pt bottom safe area.
- 18.5: the large size first (402 × 758.3), then medium (402 × 420.3); see [[sheet-drag-sharing-on-18x]] (D48).
- 27.0: the selected detent's real size first (402 × 426.0 medium, 402 × 768.3 large); no zero or large-first pass.

**Why:** the scaling header's 240 pt inset was recorded at 17.5's zero viewport, outside the first-layout start-edge rule. The header then opened collapsed (offset 0, height 64) until D90 moved the start edge in `applyViewport`'s pre-layout branch.

**How to apply:** for a first-layout bug that shows only in sheets on one OS, run the demo with `-ZTronSheetEvents` first; the readout carries the library's DEBUG event log (`ev0` / `ev`). Read the first `vp` events before forming a theory, then replay the measured `setViewport` / `setContentSize` / `headerSpecChanged` order in a unit test (`PreLayoutInsetTests`).
