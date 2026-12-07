# M9-s0 · M9 design refresh (2026-11-01, architect, design only)
- Branch `claude/elastic-austin-482e46`, commit 95286ce. Not merged, not pushed. Handoff `docs/progress/M9-s0.md`; design `docs/design/M9-virtualization.md` → "Amendments (2026-11)".
- Findings that matter outside M9:
  - `ScrollMetrics.resizeGeneration` is written by the resize commit and read nowhere: the "M5 (b) PanCoordinator resize rebase" never landed (Orchestration next-step 4). A drag during a resize is not rebased today.
  - Since D17 `targetFrameDidChange` no longer re-anchors a resize; anything relying on "M5 §6 reflow via nearestTarget" is stale.
  - The scaling header's resting R is in `adjustedContentInset.top`: inset consumers must add `HeaderMath.obscuredDelta`, not `h`.
- Files M9 (a2) will edit (sequence merges around it): ZTronScrollState, ScrollStateTypes, PanCoordinator, PanSession, PinchSession, CenterGeometry, TargetRegistry, PositionDriver. (b) reads ContentTransform's TransformVector and HeaderMath without editing them.
- No D-number taken; next free D74.
