# ITEM99-s1 handoff · 2026-12-16 · Opus 5.5 (after Fable 5.2's diagnosis, `docs/progress/ITEM99-diagnosis.md`)
Status: done; merged into `claude/uikitpan-u3-u5-dcb75f` on 2026-12-17 (user: "Sì, fai il merge"; branch `claude/item99-merge`, K11-K13)
Changed:
- b89b1ae D48 ported (S7 "First layout": a size change in the first viewport's run-loop turn is the first layout again) with its
  `FirstLayoutTests`, the strict `testSheetMediumStartsAtTheTop`, the disabled-view row without its 18.x anchor; SPEC S7, parity rows, D48.
- e453d05 D116: `SheetDetector` (`sheetNodeIsBeingPresented`, `pendingPresentation`), `ControlClaimCore.sheetCheck(provisional:)`,
  `ControlClaimRoute.awaitPresentation`; tests in four suites (+ `FakeTransitionCoordinator`); SPEC S2.
- 55f9a35 `RefreshTrace.tap` (DEBUG) and the refresh retract test on it; the D116 route tests read counter deltas.
- 2811cad D48's content-after-final-viewport test follows D55 (a) on 27+; design note S7-first-layout §4.
- docs: SHEET-parity §14.3e (+ the 14.3b item marked fixed), Orchestration (status line, item 99, D116, log), STATE, this file, data in
  `ITEM99-data/` (diagnosis kit, `ui/` lane tables).
Decisions: D48 confirmed by the user ("Yes, both fixes"); D116 new: a scene walk made while a presentation above the view is in flight
  settles nothing and checks again at the presentation's end (coordinator completion; else at most 3 hops per appearance). Next free D117.
Open:
- (closed 2026-12-16) Merged into `claude/uikitpan-u3-u5-dcb75f` (K12).
- The parity suite still adds `-ZTronSheetAnchorTop` to its non-native variants (§11, `ZS_SP_ANCHOR`). D48 makes it unneeded for the start,
  but it also pins every later resize: dropping it changes other rows. FIRSTLAYOUT-s2's H1-H6 with `ZS_SP_ANCHOR=0` on 18.x: not run.
- Not run with the fix: `SheetParityUITests`, `SheetRowsUITests`, the demo's full UI suite, the full coverage gate (UI lanes included);
  18.0-18.4 (no runtime here); iOS 15 / 16 (M1 lane).
- `AvailabilityTests`' async-gate tests failed in 2 early branch runs (a plain `withOSPath` scope pumping the run loop lets an async scope
  see its set); not in the 6 later branch runs or 4 base runs. Old race, left as is.
Next:
1. Done: merged into `claude/uikitpan-u3-u5-dcb75f` (K12).
2. Decide the parity suite's anchor (Open, second item).
3. With the gate's contract rows (S3 step 11): 18.5 is in again, Y1 / Y4 / Y5 now green gate on.
Tests:
- Unit, full suite: 18.5 1161 / 1161 (twice, 55f9a35), 17.5 1161 / 1161 (55f9a35), 27.0 1161 / 1161 (2811cad). Base 94e1f5d on 18.5: 1140 / 1140 x4.
- UI (private clones, one lock hold, 2811cad): 18.5 gate on `SheetUITests` + `ScrollDisabledUITests` 79 / 79; 18.5 gate off 19 run, red =
  Y1 (at Y1b) and Y4 (at C2), D46's shared drag; 18.5 forced `ScrollDisabledUITests` 16 run, 3 skipped, 0 red; 27.0 / 17.5 gate off 16 / 16,
  gate on 11 / 11. Baseline: the S3 session's full 18.5 gate-on lane at 94e1f5d, 336 cases, red = Y1, Y4, Y5 + 3 known wheel Picker rows.
- UIKit scope gate clean; unit coverage: every new UIKit line covered.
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
  `UIRESULTS` placeholder (SHEET-parity §14.3e, Orchestration item 99); the UI chain (`scratchpad/ui/chain-fix.sh`) waits for the lock.
- K5. Base vs branch, full suite on 18.5 (load 10-960 from other sessions' 26.5 lanes): base 94e1f5d 4 / 4 green; branch: one green, and
  `RefreshRetractTests.aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent` red in 2 of 3. Its values (0 spinner frames; a first frame
  that is not whole) mean the shared event log was reset mid-test by another suite (`ZTronRenderCounters.reset()` clears it; 23 test files
  call it). Old race; the branch changes the schedule and adds one resetting test. Fixed in the test harness: a DEBUG `RefreshTrace.tap`
  gives the test its own copy of the trace, and the test no longer resets the shared log or changes its capacity either. The new route
  tests read counter deltas. Refresh + route suites 3 iterations green; two more full runs started.
- K6. 55f9a35 (harness fix, branch 18.5 full 1161 / 1161 twice), 2811cad (D48's content-after-final-viewport test follows D55 (a) on 27+:
  FIRSTLAYOUT-s1 wrote it before D55; the code is right). Full unit suite: 17.5 1161 / 1161; 27.0 red only in that test before the fix, its
  suites 49 / 49 after; a full 27.0 rerun is running. UI chain still waits for the lock (the S3 session's `full185on`, started ~01:40).
  Do not edit sources in this worktree until the chain has built the demo (it builds from disk).
- K7. Unit, full suite at 2811cad: 27.0 1161 / 1161 (17.5 and 18.5 green at 55f9a35, no source change since). UI chain took the lock at
  03:02. Lane on185 (18.5, gate on, `SheetUITests` + `ScrollDisabledUITests`, clone of iPhone 16 Pro): **79 / 79**. Every medium-start row
  runs on the proxy (`c.pan.ev.drag` 0), starts at 0 and equals native (C2 / Y4 C2: content 240, sheet still at 410; M2, C1, Y1a: the sheet
  expands, content 0); table `ITEM99-data/ui/on185-rows.txt`. Baseline, the S3 session's full 18.5 gate-on lane at 94e1f5d (same night):
  336 cases, red = Y1, Y4, Y5 + the 3 known wheel Picker rows.
- K8. UI chain done 03:52 (all seven lanes, see Tests above; tables in `ITEM99-data/ui/`). Docs filled. Scratch clones, worktrees and
  derived data removed.
- K9. 2026-12-16 11:05, user: "Sì, fai il merge" (into `claude/uikitpan-u3-u5-dcb75f`, once the S3 session is done with its worktree).
  At 11:05 that session ([UIKITPAN U3-U5], `local_9b0114bd-…`) was working: step 7 fix round uncommitted in its worktree (mark source
  latched: SheetTouchMark / SheetProxyBinding / SheetProxyPlacement / PanGestureAdapter, SheetTouchMarkTests, SheetParityUITests,
  SheetScreen, coverage-uikit.sh, Orchestration line 13, SHEET-parity §14.3c-fix) and a unit run building from it. Its branch tip was still
  94e1f5d. Plan: `scratchpad/wait-s3.sh` waits until that worktree is clean with nothing building from it for 5 minutes; then, if the session
  is not working: merge this branch into its new tip in a scratch worktree (conflicts expected in Orchestration.md and SHEET-parity.md, both
  insert before §14.4), build, unit suite on 18.5 / 27.0 / 17.5, 18.5 gate-on `SheetUITests` + `ScrollDisabledUITests` + `SheetRowsUITests`
  under the UI lock, then fast-forward its branch in its worktree to the merge commit. No code overlap: D116 is in ControlClaim /
  ControlClaimCore / SheetDetector / SheetSceneWalk; its fix round is in the mark and placement files.
- K10. 2026-12-16, user: "delete all simulators, runtimes, and temp data that you used in this session". Deleted: the leftovers of the
  session's 9 simulator clones (zt99-185, zt99-186, zt99u-185 / -27 / -175 and its stuck first attempt, zt99ui-185 / -175 / -27; the
  devices were already gone, 8 CoreSimulator log folders were not, 1.6 MB), 28 `ztronscroll-log.*` test logs in $TMPDIR (11.2 MB), the
  scratchpad except `wait-s3.sh` (the merge watcher, still running). No derived data or scratch worktree was left. NOT deleted: the
  runtimes used (iOS 17.5 / 18.5 / 18.6 / 27.0, 33 GB): shared, the S3 session's three simulators and ZTronDSP's `ztdsp-27` were booted on
  them, 62 devices depend on them, and the merge's verification needs them; kept at the user's word ("No, tienili"). The base devices the clones came from were
  never booted and are not this session's. The scripts the merge needs are in `ITEM99-data/` (`tab.py`, `ui/chain-fix.sh`).
- K11. 21:07: the watcher stopped after 10 h with no 5 quiet minutes: the S3 session worked all day (9 commits since 94e1f5d: step 7 fix
  rounds 1-2, step 8's refresh bridge and docs, tip cd71ad8) and runs lanes back to back. Its notes already listed this item's defect 2 as
  an open row (SHEET-parity "R1 on 18.5, gate on": no proxy in a refreshable medium sheet, "an `.outside` verdict while the sheet's
  presentation is still in transition must not settle"). So the merge is prepared and tested apart: branch `claude/item99-merge`
  (scratch worktree `scratchpad/wtm`), merge commit 014ff3f = cd71ad8 + this branch; one conflict, SHEET-parity (both inserted before
  §14.4): S3's 14.3c-fix and 14.3d kept, this item's section renumbered §14.3e, S3's R1 note marked as addressed by D116. Running: unit
  suite 18.5 / 27.0 / 17.5 (`scratchpad/mu.txt`) and a UI chain under the lock (`scratchpad/um/chain-merge.sh`: 18.5 gate on SheetUITests,
  ScrollDisabledUITests, SheetParityUITests, SheetRowsUITests, ControlClaimUITests; 18.5 gate off; 17.5 off / on with ControlClaimUITests;
  27.0 on with R1). Devices zt99mu-* / zt99mi-* (two 18.5 clones got stuck in creation: EC304192, 824A62DE; created fresh instead).
  Then: at the S3 session's next pause, fast-forward `claude/uikitpan-u3-u5-dcb75f` in its worktree to `claude/item99-merge`, and
  `claude/item99-sheet-start` too; then delete the devices, their CoreSimulator log folders, the temp logs and the scratch worktree.
- K12. Merged tree (014ff3f + K11) verified 2026-12-16: unit 18.5 1183 / 1183, 27.0 1183 / 1183; 17.5 first run 2 known flakes at load 116
  (`AvailabilityTests.asyncOSPathScopesDoNotInterleave` 11 issues, `ChromeLeafTests` 1; both suites 3 / 3 alone), full rerun 1183 / 1183.
  UI chain (lock 21:59-23:09): 18.5 gate on SheetUITests + ScrollDisabledUITests + SheetParityUITests + SheetRowsUITests + ControlClaimUITests
  186 run, 5 skipped, 0 red (S3 at cd71ad8: Y1, Y4, Y5 red, R1 open); R1 now `sp.made=1`, pull -139, sheet still at 410, not dismissed;
  18.5 gate off 19 run, red Y1 (Y1b) and Y4 (C2): D46's shared drag, as on this branch; 17.5 gate off (ControlClaimUITests +
  ScrollDisabledUITests) 33 / 33, gate on 28 / 28; 27.0 gate on 12 / 12. Landing: fast-forward of `claude/uikitpan-u3-u5-dcb75f` in its
  worktree to `claude/item99-merge` at the S3 session's next pause, then `claude/item99-sheet-start` to the same commit.
- K13. 2026-12-17: the S3 session kept working until 09:01 (4 more commits: step 8's fix round b039561 / 8765ef1, docs 46371db, handoff
  c6a5087), then went idle ("unread", its handoff: nothing running). Merged into `claude/item99-merge` (2970931): conflicts in Orchestration
  (status line), SHEET-parity (R1 / O6 notes, sections) and RefreshRetractTests, where both branches had fixed the same shared-log race; kept
  the tap (S3's polling left its M12 open), so M12 is closed. Verified: 17.5 13-suite group + RefreshRetractTests 3 / 3 (S3: 5 / 5 red);
  unit 1186 / 1186 on 17.5, 18.5, 27.0; 18.5 gate on SheetParityUITests + SheetRowsUITests + Y and medium rows 97 run, 0 red (R1 / R2 as
  native, O6 still dismisses: open, S3's). Landed by fast-forward of `claude/uikitpan-u3-u5-dcb75f` in its worktree while that session was
  idle; `claude/item99-sheet-start` moved to the same commit.
