# UIKITPAN-s5 · D103 (item 47, user "Option 1") · 2026-11-17

Branch `claude/uikitpan-u3-u5-dcb75f` (nothing pushed or merged):
- 3d394b3: code, tests, demo and SPEC (S2 amendment, S11 `ztronScrollWindowRoot()`).
- 67764d7: docs (design `docs/design/UIKIT-control-claim.md` §10.7, Orchestration item 47 / D103, STATE, handoff
  `docs/progress/UIKITPAN-s5.md`).

What it does, on 17.x:
- Route A finds the view's own window by SwiftUI's `undoManager`. W1 was measured on 17.5; W2 is not built.
- A cover presented from a sheet keeps route A.
- D88's picker probe goes on the window, with no anchor.
- App extensions: E1, plus the opt-in `ztronScrollWindowRoot()` (E3).

Verified:
- Unit tests: 136 / 136 on 17.5, 18.5 and 27.0.
- P2 on 17.5, launched by `simctl`: 399 with medium + large in 16 / 16 launches. Rows: plain, the claim, the picker opt-in,
  both, and each of those with a key overlay window. Under D102 the picker rows read 69 / large.
- The Release build is green, and the UI test target compiles.

Found on the way: Swift Testing suspends between a suite's `init()` and its body. On 18.5, another suite's `init()` flipped the
route override in that gap. Fixed in the tests with the `.claimHooks` gate (`ClaimHooksTrait.swift`).

Paused by the user on 2026-11-17 ("pause and persist what's needed for reuse"). Commit 175a409 records the pause in the
handoff's Resume section, Orchestration item 47 and STATE.

`finalgate103` was stopped after step 1. Its steps, on the snapshot of 3d394b3:
1. unit tests with coverage on 3 OSes: passed, 252 / 252;
2. D103's P2 / P1 rows under XCUI and the `--picker` lane: not run;
3. the 4-OS matrix: not run;
4. the coverage and scope gates: not run.

The UI lanes never started: another session's chain held the machine-wide lock from 15:29. The kit to resume is beside this
note: `UIKITPAN-s5-gate/README.md`, with the scripts, the results, the clone UDIDs and the steps.

The D102 matrix at 06d0121 was stopped earlier, for D103's. Its 17.5 lanes were green, and 18.5 preferred showed only the 8
known failures.

Residues queued in Orchestration item 47:
- an app's own `undoManager` below the window with two or more windows (fix: W2);
- a check made while no scene is in the foreground (fix: check again on scene activation);
- multi-scene and extensions measured by unit fakes only.

## Resumed and finished, 2026-12-08 (user "ok resume")

- D103's full gate at 3d394b3: unit 252 / 252; 17.5 matrix 0 failures; 18.5 only the known Y rows and wheel `Picker` rows;
  26.5 / 27.0 the wheel `Picker` rows plus `UIKitPanUITests.testFillerDragScrollsTheZTronView`. That row was a harness bug
  from D101's demo (a switch row pushed "Filler 1" below the 520 pt view), bisected on 27.0 and fixed. Coverage failed on 11
  items in D102 / D103 code.
- 5060209: residue 2 (`UIScene.didActivateNotification` recheck in `ViewWindowFinder`) and the 11 coverage fixes.
- The delta gate at 5060209 is green: unit 257 / 257 on 3 OSes; `UIKitPanUITests` 15 / 15 on 26.5 and 27.0; 17.5 `--uikit`
  0 failures; 18.5 only the 3 known `Picker` rows; the sheet rows are native; coverage 100 % in all 14 files; scope 0.
- Next: the orchestrator's integration review. Nothing is pushed or merged.

## Landed (2026-12-08)
Integration review done (user "Ok with integration review and merge"): main fast-forwarded to 69e0eab, not pushed.
Review: no rule violation, no confirmed bug; five minor findings = Orchestration open item 97.
27.0 demo UI full suite at f0e7da5: 366 tests, only the 3 known wheel Picker rows (results/integ27-summary.txt).
