# ITEM99-s1 handoff · 2026-12-16 · Opus 5.5 (after Fable 5.2's diagnosis)
Status: in progress (checkpoints below; this file becomes the handoff when done)
Changed: see the checkpoints
Decisions: D48 confirmed by the user ("Yes, both fixes", 2026-12-16) and ported; D116 (new): a provisional scene walk waits for the presentation's end
Open: see the checkpoints
Next: see the last checkpoint
Tests: see the checkpoints
Usage: not measured

Branch `claude/item99-sheet-start` (worktree `.claude/worktrees/item99-sheet-start`), from 94e1f5d, the tip of `claude/uikitpan-u3-u5-dcb75f`.
Not in that branch's worktree: another session (S3 step 7) runs UI lanes from it, and they build whatever is on disk.

## Checkpoints (newest last)
- K1. aab4ec7: the diagnosis (moved here from the S3 worktree, where it was uncommitted; removed there). b89b1ae: D48 ported from c55cc75
  (conflicts: PositionDriver keeps `initialAnchorHeld` after `placeInitialOffset`, `firstLayoutRestarted` clears it; both property blocks
  in the state; the disabled-view UI row: gate off D48's centre form, gate on native from the top on every OS; docs marked confirmed).
- K2. Fix 2 written, uncommitted: `SheetDetector` (`sheetNodeIsBeingPresented`, `SheetAttribution.pendingPresentation`),
  `ControlClaimCore.sheetCheck(provisional:)`, `ControlClaimRoute.awaitPresentation` (coordinator completion, else at most 3 hops), tests in
  `SheetDetectorTests`, `ControlClaimCoreTests`, `ControlClaimRouteTests` (+ `FakeTransitionCoordinator`), `SheetProxyPlacementTests`;
  SPEC S2 and D116 written. Library builds; tests not compiled yet. A scratch run (worktree `scratchpad/wtp`, never merged) lists the unit
  tests that take D48's new path, to find rotation tests that silently became first-layout tests.
- K3. Scratch run (18.5, D48 + a stack print in `continueFirstLayout`): 1155 tests; D48's path ran only in `FirstLayoutTests` (28 direct calls)
  and in 5 hosted layouts driven by `ViewportObserver` (SwiftUI gave two sizes in one turn: D48's own case). No other unit test meets the
  path, so the integration plan's worry (HeaderResizeTests' make + rotate in one turn) does not happen on this tree. That run's only red was
  `AvailabilityTests.asyncOSPathScopesDoNotInterleave` (8 issues); watch it in the real runs.
