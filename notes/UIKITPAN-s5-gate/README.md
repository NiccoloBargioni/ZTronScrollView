# UIKITPAN-s5 gate kit (item 47, D103): paused 2026-11-17, finished 2026-12-08

**Final state (2026-12-08):** D103's gate ran (`results/finalgate103.txt`): only known failures plus the 26+ filler row, a
D101 demo-layout bug (`results/bisect27.txt`), fixed. Residue 2 and the 11 coverage gaps: commit 5060209. Its delta gate
(`results/gate-r2.txt`): unit 257 / 257 on 3 OSes, 26.5 / 27.0 `UIKitPanUITests` 15 / 15, coverage 100 % in all 14 files,
scope 0. The sections below record the pause.

The user said "pause and persist what's needed for reuse". These are the scratch scripts and the small results of
UIKITPAN-s5. Handoff: `docs/progress/UIKITPAN-s5.md` on branch `claude/uikitpan-u3-u5-dcb75f`.

## State at the pause

- Commits, none pushed or merged: 3d394b3 (D103 code, tests, demo, SPEC), 67764d7 (D103 docs), 4431bc5 (residue 2 approved).
- D103's gate at 3d394b3:
  - The unit coverage lanes passed: 252 / 252 on 17.5, 18.5 and 27.0.
  - The UI lanes never started: another session's demo UI chain held the lock for about 3 h. The gate was stopped at the
    pause, and nothing of it is left running.
- Already measured, outside the gate: D103's unit suites 136 / 136 on 3 OSes; P2 on 17.5 by `simctl` 16 / 16 native
  (`results/w103-main.txt`, `results/w103.txt`); the Release build; the UI test target compiles.
- Pending:
  1. D103's XCUI rows: `route103.sh` on 17.5 and 18.5, and the `--picker` lane of `UIKitControlsUITests` on 17.5.
  2. The 4-OS matrix (`matrix103.sh`).
  3. The coverage and scope gates.
  4. Then residue 2's fix (the user: "Yes, after matrix"; handoff Next 3) and a delta gate for it.

## Resume

1. Copy every script of this folder into the new session's scratchpad. Outputs and derived data are written next to the
   scripts (several GB), so never run them from here.
2. Snapshot the commit to gate: `git worktree add --detach <scratch>/wt-d103 3d394b3`. Never edit a worktree that a lane
   builds.
3. Private clones on this Mac (all shut down): u5-175 `594890C8-E1BE-4113-8856-6C37372144D7`, u5-185
   `3C0C5B20-9428-48CF-B4BC-2C43A80110ED`, u5-265 `4B43FD9D-B62E-4ACE-97E0-B9B3E4C0E3C2`, u5-27
   `FA1AC2F8-3DEB-446A-B254-37FEA19467B5`. Check with `xcrun simctl list devices | grep u5-`. If one is gone, `simctl clone`
   a shut-down device of that runtime and update the IDs in `finalgate103.sh`, `matrix103.sh`, `unit103.sh` and `w103.sh`.
4. In the background: `<scratch>/finalgate103.sh <scratch>/wt-d103`. It writes `finalgate103.txt`.
   - Unit coverage lanes come first and take no lock.
   - Then the UI lanes, each under the machine-wide lock `/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock`
     (about 11 h of lanes once the lock is free).
   - Then `scripts/coverage-uikit.sh` over the fresh derived data only, and `scripts/check-uikit-scope.sh`.
5. Judge failures against the known ones: the wheel `Picker` rows of `UIKitControlsUITests` on 27.0, 26.5 and 18.5, and the
   18.5 `SheetUITests` Y1–Y5 rows.
6. Residue 2. Build it, then run the delta gate at its commit, in a new snapshot with new derived data names:
   - `unit3.sh` (3 OSes);
   - `route103.sh` on 17.5 and 18.5;
   - `ControlClaimUITests` on 17.5 and 18.5 via `uilane.sh`.

   Each changed file's coverage must come from those lanes alone.

   A cheaper order (residue 2 first, then one full gate at its commit) changes what the user agreed to: ask first.

## Scripts

| Script | What it does |
|---|---|
| `uilane.sh <wt> <name> <udid> [--forced\|--uikit\|--picker] [xcodebuild args]` | one demo UI run under the lock (mkdir; the trap removes it); boots the clone, shuts it down after |
| `unit103.sh <wt> <175\|185\|27> [coverage]` | D103's 12 unit suites on one clone, into `dd-unit-<os>` |
| `unit3.sh <wt>` | `unit103.sh` on 18.5, 17.5 and 27.0 in turn |
| `w103.sh <wt> [nobuild]` | P2 detents on 17.5 without XCUI or the lock: `simctl launch`, NSLog, `log show`; 8 rows × 2; single instance |
| `route103.sh <wt> <os> <udid>` | XCUI P2 / P1 with the claim, the picker, both, a key overlay window, `-ZTronClaimRoute anchor`, native; coverage |
| `matrix103.sh <wt>` | the whole demo UI suite (preferred, forced) and the `--uikit` subset on 4 OSes; derived data `dd-n*` |
| `finalgate103.sh <wt>` | all of the above in order, then the coverage and scope gates |
| `gate97.sh <wt>` | item 97 (1)–(3) gate: 20 UIKit unit suites with coverage on 27.0 / 18.5 / 17.5, `--uikit` on 17.5 / 18.5 under the lock, router2 on 17.5, coverage of the changed files, scope (2026-12-09; clone IDs inside are deleted) |
| `gate-r2.sh <wt>`, `router2.sh <wt> <os> <udid>` | residue 2's delta gate: unit ×3, `UIKitPanUITests` on 27.0 / 26.5, `--uikit` on 17.5 / 18.5, `--picker`, the sheet rows; each lane keeps its own coverage profile (`Build/ProfileData/keep-<lane>/`) |
| `bisect27.sh` | the 26+ filler row at three commits on 27.0 (worktrees `wt-bis-<sha>`) |
| `w1spike.sh`, `w1spike2.sh` | the W1 spike (`undoManager` per window) and D102's P2 baseline (69 / large with the picker) |
| older | `finalgate.sh` / `matrix.sh` (D102's gate), `routea*` / `routeb.sh` (D102 rows), `claimrows`, `pagerows`, `diag*`, `recheck*` (spikes); `pagerows` and `diag*` hardcode the old scratchpad path: change it before reuse |

The `*103` scripts, `uilane.sh` and the spikes find their folder from `$0`. Call them by absolute path from a folder without
spaces: this folder's path has one.

## Gotchas met

- xcodebuild writes one `Build/ProfileData/<udid>/Coverage.profdata` per run: `route103.sh`'s six lanes in one derived-data dir
  left only the last lane's profile, so D103's coverage gate missed lines those lanes ran. `router2.sh` copies each lane's.
- A demo row added above a filler moved the filler's centre below its view: a "drag that starts on X" row must assert its start
  lies inside X.

- Never edit a script while bash runs it: bash reads it as it goes.
- The coverage gate merges every profile of every derived-data dir passed. Use fresh dir names per commit, and never mix
  builds of two revisions of a changed file.
- `TEST_RUNNER_ZS_SP_VARIANT` and `TEST_RUNNER_ZS_SP_ARGS` pass the variant and the launch arguments to
  `SheetParityUITests`.
- Give every lane of a derived-data dir the same coverage flag: an uninstrumented rebuild leaves binaries without coverage
  mapping next to that dir's profiles.
- Unit suites that set the claim or probe hooks in `init()` need the `.claimHooks` trait. Swift Testing runs other suites'
  `init()` between a suite's `init()` and its body.
