# M8b-d100-cost-stage0-kit handoff · 2026-12-23 · Fable 5.2
Status: partial — Stage 0's kit is built by Xcode, checked on a simulator, and has its first readings, in main-thread
  instructions (design §2.6). The verdict in milliseconds and Stage 0's exit wait for a calm Mac: other sessions kept the
  load at 400–1000 all of 2026-12-23 and into the night. One run is armed for it (Next 1; armed again on 2026-12-24 after
  a false start). 2026-12-24: the user will not pause the other sessions now or soon, so that half has no date.
  No library, demo or test file changed.
Changed (branch `claude/d100-item106`, not pushed; `scripts/cost/` and docs only):
- The user accepted decisions 1, 2 and 7 of `docs/design/COST-native-parity.md` §9 ("Accept. We will run when the machine
  load drops"): the per-phase pass rule, Release carries the verdict, the instruction counter in the kit only (55ae767).
- 299b621 to 8b26750: `phases.py` (a verdict per phase of each gesture; `--cells`, `--profile`, `--cadence`, `--rows` /
  `--from`), gesture programs in `ShortCostUITests` (`n`, `f`, `n3`, `n2`, `fl`, `t`), the meter's `ev` / `ins` / `cyc`, the
  floor pages B1–B6, B23 and the flush probe BP, `run.sh -S <suites>` with a Release app beside the Debug one.
- d5453d5, b8d5c6e, 01c63fd: both apps and the UI tests build (`run.sh --build-only`). The meter reads the main thread's own
  instructions (`mi` / `mc`; `Mmain` per frame, `Mev` per touch event). Attribution is the kit's own stack sampler in the
  app (`CostSampler.swift`, `attribute.py`, `dsc-extract.sh` for iOS 27.0's frameworks). The lane resumes a test run that
  ended early whatever its exit code, copies the meter's log after every test run, keeps a device it could not read.
  Viewports like for like (`-ZTronCostNoChrome`, `rel-NTs-nh`, `rel-Dc-nh`).
- 0de8160: `calm` also needs 10 % of the CPUs idle (a reading that cannot wrap), `hostidle.py` samples the host beside
  each batch and `phases.py` files each run's lowest sample (`host.idle.min`; `COST_IDLEMIN` voids below it, off by default);
  a lane that waits for a calm Mac after an abort gives the UI lane lock back; `rel-NTs-nh` in `floor`; `attr` at 4000 Hz
  with B23; `phtab.py` (pair lines as a table in one unit); the two runs' rows in `scripts/cost/reference/s0-*`.
- Design: §2.6 (readings R1–R10), §1 "After the first readings", a "Read" note at Stages 1, 3, 4 and 6, §8's third column,
  notes at decisions 3, 4 and 7, §10's proposed order, appendix B's read column, §5.0.1 rewritten.
- 72d72ba: the user's acceptance of the per-thread counter recorded (design §9).
- This commit (2026-12-24): a batch opens only on a Mac that stays calm. `steady` in `lib.sh` (calm at every reading
  through `CALM_HOLD` = 300 s), `CALM_IDLE` 40 (was 10); `lane.sh` reads the Mac again after the settle and once the UI lane
  lock is held, and where it is loaded again runs no test, gives the lock back, deletes its device and waits with twice
  the hold (`FALSESTART`); the wait after a `COSTABORT` uses `steady` and takes no lock at the deadline; a waiting lane
  writes its readings to the progress log about every 30 min. `dryrun-lane.sh`: that gating against a scripted host.
Decisions:
- Loaded runs are read in main-thread instructions only, per touch event on drag frames — the same cell agrees within a
  few percent between two batches at load 400–1000, while busy ms flips sign between pairs.
- The floor batch was stopped at 43 of 84 runs, and `attr` / `phases` were not started under load — one launch in five to
  twenty stalled, a resume added four runs in eight to ten minutes, and the lane holds the machine-wide UI lane lock.
- `COST_IDLEMIN` is off by default — no calm batch has shown what a clean run reads; set it from the first one.
- The first armed run was stopped and armed again with the new gate — it had started on 2026-12-23 at 21:32 in a lull of
  less than six minutes (load 17, 16 % idle), taken the UI lane lock at load 183 and held it 22 min for one warm-up run;
  from 21:39 to midnight not one of 4,089 host samples had 10 % idle. Its first batch would have ended at its deadline
  with nothing, leaving 8 pairs where a verdict needs 10.
- `CALM_IDLE` 40 and `CALM_HOLD` 300 are first settings — no calm Mac has been read since the gate exists. Both are
  environment variables; the waiting lines in the progress log show how far from them the Mac is.
- The main thread's counters come from `proc_pidinfo` with the flavor `PROC_PIDTHREADCOUNTS`, which no SDK header
  declares (kit's demo overlay only) — the process's count that decision 7 names carries other threads' work (22 M in an
  idle frame against 0.08 M). Beyond the letter of decision 7; the user accepted it on 2026-12-23 ("I accept it"), for
  the kit's scratch meter only (design §9).
- 2026-12-24, the user, asked to pause the other sessions for about three hours: "Not now, and won't soon" — the
  millisecond half of design §4 has no date. The armed run stays armed; do not ask for the pause again.
Open:
- Asked on 2026-12-24, not answered when this was written: Stage 0's instruction half on the loaded Mac
  (`COST_LOADMAX=100000`, one suite and one batch at a time: `attr` at 4000 Hz, `phases` on 27p, `floor`, `size`, `phases`
  on 175 and 27f; about 350 runs, six batches of up to an hour at the 2026-12-23 rate of 32–47 s a run). It needs the
  armed run stopped first (one `out/` per scratch dir, and its own simulator would keep the calm gate shut), and it
  shares the Mac and the UI lane with the other sessions, which is why it was asked. Design §10 lets nothing start
  before Stage 0's exit, and the exit includes the millisecond run: stages starting on instructions alone is a further
  decision for the user.
- The armed run waited from 00:17 to 10:50 on 2026-12-24 and started nothing: 24 readings in its progress log, 23 with
  0 % of the CPUs idle (loads 40–970); 10:42 read load 28 / 43 % idle, 10:50 load 160 / 0 %. Since 10:53 a host log with
  one line every 10 s runs beside it (`…/s0/hostwatch.log`: time, idle %, load; it ends with the armed run).
- No millisecond verdict yet. Not run at all: lanes `175` and `27f`, suites `phases` (header pages, the band without a
  header, `rel-Dx`, `rel-Dc`, Debug), `size`, `attr` at 4000 Hz. `rel-NTs-nh` has one run.
- The floor reading that decides the most: a bare one-gesture page is 0.98–1.10x the full-screen native page per touch
  event and about 1.2–1.3x the native page of its own viewport (one run, two batches). If the calm run confirms it,
  finger frames cannot reach native in pure SwiftUI and design §5.6's gate is reached.
- Not yet seen in a real lane run: the lasting-calm gate (`steady`, `FALSESTART`) and `TESTRC`; `dryrun-lane.sh` covers
  them against a scripted host. Seen for real: the resume whatever the exit code (4 resumes, 43 runs), the lock given
  back after an abort and the host sampler (2026-12-23 night).
- The UI test itself reads only the load average (two readings 6 s apart, which a wrap can pass) and holds the lock
  through three waits of 300 s before `COSTABORT`. Changing it needs a rebuild of the UI tests; until then the lane's
  gate and each run's `host.idle.min` are the guard.
- Stopping a lane with TaskStop left its simulator behind (the trap did not finish): delete the device by its UDID from
  the status file (the last `CREATED <udid>`) and its `~/Library/Logs/CoreSimulator/<udid>`. A TERM to `run.sh`'s own pid
  lets the traps finish (2026-12-24: device deleted, `EXIT` written 45 s later).
- One run's meter block was missing once (`rel-D-nhc`, a loaded launch): such a run is void, not explained.
Next:
1. The armed run (armed again 2026-12-24; it dies with this session): `run.sh -S phases -l 27p:2 -r 9 --no-build --keep
   --tag ms -o /private/tmp/claude-501/s/518981355033/scratchpad/s0` (log `…/s0/arm-ms.log`). While it waits it holds
   neither a device nor the lock; `…/s0/out/progress.log` has its readings, `FALSESTART` in `out/raw/ms27p*.status` what it
   met. When it has ended:
   `out/phases-ms27p.txt` (the verdict per phase; `phtab.py` for one unit), `HOSTIDLE` in `out/raw/ms27p*.status` (then
   choose `COST_IDLEMIN`), `out/rows-ms27p.tsv.gz` into `scripts/cost/reference/`. No such file = it never ran: start it.
2. Then one suite at a time: `-S floor -l 27p -r 9`, `-S attr -l 27p -r 5` (coverage at 4000 Hz first; then the lift and
   start tables, design R5 / R6), `-S phases -l 175` and `-l 27f`, `-S size -l 27p -r 9`.
3. Milliseconds beside the instructions in design §2.6, a bound for each estimate, Stage 0's exit. Then Stage 4's
   attribution and Stage 2 (design §10, proposed order), after the user's word on it.
If the scratchpad is gone: `run.sh -S smoke,phases,floor,size,attr --build-only -o <dir>`, then
  `scripts/cost/dsc-extract.sh` for the 27.0 frameworks (3.4 GB, about 25 s).
Tests: `run.sh --build-only` → rc 0 (Debug + UI tests, Release). Kit check on a private 27.0 device (`-S smoke`, load limit
  raised) → 36 of 36 runs, 17 of 18 kept runs valid. `-S floor` → stopped at 43 of 84, 31 kept runs, 29 valid.
  `phases.py` on the saved logs before and after this commit → identical. `calm 30` with a load mocked to 5 on the
  saturated Mac → refused (0 % idle). `hostidle.py` → samples, ends with its parent. Per-run idle note and void with a
  planted host log → as planted. 2026-12-24: `scripts/cost/dryrun-lane.sh` → 24 of 24 checks (two false starts, an abort
  with the lock free during the wait, the deadline, a complete plan that exits 65); the same script against the previous
  `lane.sh` / `lib.sh` → 15 of 24 (it fails where the old lane starts at once and retakes the lock at the deadline).
  No library suite run (no library change).
Usage: not measured
