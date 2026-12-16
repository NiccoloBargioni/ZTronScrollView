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
- K4. e453d05: D116 + tests (touched suites 158 / 158 on 18.5; scope gate clean; coverage of the unit run: every new UIKit line covered, the
  only misses are the app-only scene source, covered by the UI lanes in the full gate). Full suite on 18.5: 1161 tests, 3 red
  (`AvailabilityTests.asyncOSPathScopesDoNotInterleave`, `.asyncOSPathHelperIsBalanced`, `RefreshRetractTests.aResetThatSwiftUIAnimates...`);
  base 94e1f5d once: 1140 / 1140. Both are global-state races (a hosted test pumping the run loop inside a plain `withOSPath` scope; a test
  resetting `ZTronRenderCounters` while another reads the event log). The new route tests now read counter deltas instead of resetting.
  Running: branch and base twice each, alternating (`scratchpad/cmp.sh`), to tell a regression from a race. Docs drafted with a
  `UIRESULTS` placeholder (SHEET-parity §14.3d, Orchestration item 99); the UI chain (`scratchpad/ui/chain-fix.sh`) waits for the lock.
- K5. Base vs branch, full suite on 18.5 (load 10-960 from other sessions' 26.5 lanes): base 94e1f5d 4 / 4 green; branch: one green, and
  `RefreshRetractTests.aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent` red in 2 of 3. Its values (0 spinner frames; a first frame
  that is not whole) mean the shared event log was reset mid-test by another suite (`ZTronRenderCounters.reset()` clears it; 23 test files
  call it). Old race; the branch changes the schedule and adds one resetting test. Fixed in the test harness: a DEBUG `RefreshTrace.tap`
  gives the test its own copy of the trace, and the test no longer resets the shared log or changes its capacity either. The new route
  tests read counter deltas. Refresh + route suites 3 iterations green; two more full runs started.
