# M8b-d100-cost-stage0-kit handoff · 2026-12-23 · Fable 5.2
Status: partial — Stage 0's kit is built and committed (299b621, review fixes 749d933 and 8b26750); nothing is built by Xcode
  or measured yet: the Mac's
  1-minute load stayed at 530–740 from other sessions (`ps` and `simctl list` took over a minute). The build step is armed
  and waits for the load to fall below 150; the smoke run and the measurement runs follow it (Next).
Changed (branch `claude/d100-item106`, not pushed; kit and docs only, no library, demo or test file):
- The user accepted decisions 1, 2 and 7 of `docs/design/COST-native-parity.md` §9 ("Accept. We will run when the machine
  load drops"): the per-phase pass rule, Release carries the verdict, the instruction counter in the kit only (55ae767).
- `scripts/cost/phases.py` (new): the runs read per phase of each gesture (start, early, late, late95, hold, lift, after,
  decel, decel95, clock, clock95, idle); a verdict per (pair, program, gesture, phase) in busy ms and instructions per frame;
  `--cells`, `--profile`, `--cadence`, `--rows` / `--from` (every frame row kept, re-readable).
- `scripts/cost/harness/overlay/…/D100CostMeter.swift`: rows kept as numbers; `ev` (touch events), `ins` / `cyc` (the
  process's instructions and cycles, `proc_pid_rusage` by name) per frame; every gesture of a launch stamped; `NOTE` lines;
  signposts at down / slop / up.
- `…/ShortCostUITests.swift`: programs instead of one drag (`n`, `f`, `n3`, `n2`, `fl`, `t`); the load limit from the
  environment.
- `…/CostFloorScreens.swift` (new): floor pages B1, B2, B3, B23, B4, B5, B6 and the flush probe BP. `…/CostRows.swift` (new):
  rows with controls. `harness/D.patch`: routes `-ZTronShortHost floor*` and `-ZTronCostRowControls 1`.
- `scripts/cost/run.sh -S <suites>` (`configs/cells-s0.txt`: `phases`, `floor`, `size`, `smoke`), `--build-only`,
  `--minpairs`; `build-app.sh` takes a configuration (a Release app `dev.ztron.cost.R` beside the Debug one) and builds the UI
  tests with the Debug app; `lane.sh` cells mode and `COST_LOADMAX`; `pool.py` takes any program name and renumbers the
  runner's `COSTRUN` lines (before, a second batch lost its runner load readings).
- `scripts/cost/README.md` "Stage 0"; design §5.0.1 (what each Stage 0 item became) and appendix B (B23, BP).
Decisions:
- Phases are a separate script and not an option of `analyze.py` — item 107's and 108's tables stay reproducible unchanged.
- One launch runs a gesture program — the second drag, the held finger and the fling need more than one gesture per launch;
  the single-pull programs `n` / `f` are item 108's run unchanged.
- `n3` holds 0.6 s and its steps are 2 s apart — a hold window of half a second, and the native page's fling after the
  hold (about 1.7 s from 300 pt/s) is over before the next press.
- The ZTron page without its refresher is its own cell (`rel-Dx-*`) — every D config carries a `.system` refresher the
  native page lacks; its share becomes a measured row.
- The kit's own check may run on a busy Mac (`COST_LOADMAX`), a verdict never.
Open:
- Reading the kit again before any build found one bug that a run would have hidden for a batch: the meter stopped 1.4 s after
  the first lift while a program's gestures are 2 s apart (749d933: the meter is told the gesture count). Expect more of this
  kind in the smoke run: the kit's Swift has never executed.
- Not built by Xcode yet. Checked without a simulator: the overlay type-checks against the iOS simulator SDK in Swift 6 mode
  (stubs for the demo's two helpers); pooling and analysis read back synthetic logs of every program. Unknown until the
  build: whether the demo compiles in Release (its `ZTronRenderCounters` uses are all inside `#if DEBUG`), whether a
  simulator process may call `proc_pid_rusage`, whether the floor pages behave as written.
- Stage 0 item 7 (the attribution profile) is not built: it needs a live simulator to write. `didScroll` calls per frame
  (item 5) are not counted; touch events per frame are.
- `pool.py` before this change did not renumber the runner's lines: in item 108's two-batch pools the second batch's void
  rule used the app's own two load readings only. Not re-run; the app's readings bracket each run.
- With exactly two configs (`-c nh` alone) the legacy plan never alternates the pair's order (rotation cancels the
  reversal). Stage 0's suites have 10 to 18 cells and alternate.
Next:
1. The armed build (`GATE_LOAD=150 run.sh -S smoke,phases,floor,size --build-only -o <scratch>/s0`, at 8b26750): read
   `build-D.log` / `build-R.log`, fix what does not compile.
2. Smoke: `COST_LOADMAX=100000 scripts/cost/run.sh -S smoke -l 27p -r 2 --minpairs 1 --settle 30 --no-build --keep -o <scratch>/s0`;
   check every program's marks, `ins=`, the NOTE lines, the Release pages.
3. On an idle Mac (load < 30): `-S phases -l 27p,175,27f -r 13`, then `-S floor -l 27p,175`, then `-S size -l 27p`; tables
   into the design (§2 beside the saved numbers, a bound for each estimate), then the attribution profile.
Tests: none run by Xcode (host load). `swiftc -typecheck` of the overlay: 0 errors; `phases.py` on the saved rex-cost27 logs
  (136 runs) and on synthetic logs of every program: reads back the planted values.
Usage: not measured
