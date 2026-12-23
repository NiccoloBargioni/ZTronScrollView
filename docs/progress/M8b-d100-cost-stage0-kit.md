# M8b-d100-cost-stage0-kit handoff · 2026-12-23 · Fable 5.2
Status: partial — Stage 0's kit is built by Xcode, checked on a simulator, and has its first readings, in main-thread
  instructions (design §2.6). The verdict in milliseconds and Stage 0's exit wait for a calm Mac: the load was 400–1000 all
  day from other sessions. One run is armed for it (Next 1). No library, demo or test file changed.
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
- This commit: `calm` also needs 10 % of the CPUs idle (a reading that cannot wrap), `hostidle.py` samples the host beside
  each batch and `phases.py` files each run's lowest sample (`host.idle.min`; `COST_IDLEMIN` voids below it, off by default);
  a lane that waits for a calm Mac after an abort gives the UI lane lock back; `rel-NTs-nh` in `floor`; `attr` at 4000 Hz
  with B23; `phtab.py` (pair lines as a table in one unit); the two runs' rows in `scripts/cost/reference/s0-*`.
- Design: §2.6 (readings R1–R10), §1 "After the first readings", a "Read" note at Stages 1, 3, 4 and 6, §8's third column,
  notes at decisions 3, 4 and 7, §10's proposed order, appendix B's read column, §5.0.1 rewritten.
Decisions:
- Loaded runs are read in main-thread instructions only, per touch event on drag frames — the same cell agrees within a
  few percent between two batches at load 400–1000, while busy ms flips sign between pairs.
- The floor batch was stopped at 43 of 84 runs, and `attr` / `phases` were not started under load — one launch in five to
  twenty stalled, a resume added four runs in eight to ten minutes, and the lane holds the machine-wide UI lane lock.
- `COST_IDLEMIN` is off by default — no calm batch has shown what a clean run reads; set it from the first one.
- The main thread's counters come from `proc_pidinfo` with the flavor `PROC_PIDTHREADCOUNTS`, which no SDK header
  declares (kit's demo overlay only) — the process's count that decision 7 names carries other threads' work (22 M in an
  idle frame against 0.08 M). Beyond the letter of decision 7; the user accepted it on 2026-12-23 ("I accept it"), for
  the kit's scratch meter only (design §9).
Open:
- No millisecond verdict yet. Not run at all: lanes `175` and `27f`, suites `phases` (header pages, the band without a
  header, `rel-Dx`, `rel-Dc`, Debug), `size`, `attr` at 4000 Hz. `rel-NTs-nh` has one run.
- The floor reading that decides the most: a bare one-gesture page is 0.98–1.10x the full-screen native page per touch
  event and about 1.2–1.3x the native page of its own viewport (one run, two batches). If the calm run confirms it,
  finger frames cannot reach native in pure SwiftUI and design §5.6's gate is reached.
- Tested in isolation only, not in a lane run: the host sampler lines of `lane.sh`, the lock give-back, `TESTRC`. The
  resume whatever the exit code ran for real (4 resumes, 43 runs).
- Stopping a lane with TaskStop left its simulator behind (the trap did not finish): delete the device by its UDID from
  the status file (`CREATED <udid>`) and its `~/Library/Logs/CoreSimulator/<udid>`.
- One run's meter block was missing once (`rel-D-nhc`, a loaded launch): such a run is void, not explained.
Next:
1. The armed run, if this session is still alive when the Mac calms: `run.sh -S phases -l 27p:2 -r 9 --no-build --keep
   --tag ms -o /private/tmp/claude-501/s/518981355033/scratchpad/s0` (log `…/s0/arm-ms.log`). When it has ended:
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
  planted host log → as planted. No library suite run (no library change).
Usage: not measured
