# scripts/cost: the item 107 A/B frame-timing kit

Item 107 (Orchestration.md; design doc `docs/design/COST-item107.md`): a small default-path cost residual of the D100
fold candidate (D, `claude/m8b-integ-7` = c573c1b) against the tip (T, ef9bf89). The deterministic instruments (S4 / render
counters, thread CPU of `track()`) show no difference, so the proof is the A/B frame-timing run itself. This folder packages it so
that one command reproduces it. The diagnosis is deferred (user, 2026-12-13): the kit measures; it does not explain.

## The one command

    scripts/cost/run.sh -D c573c1b -l 27f:2 -c long,nh        # the strongest cell: 27.0 forced, long + no-header, 2 batches

The proof run of 2026-12-13 was `scripts/cost/run.sh -D c573c1b -l 27f:2,175:1 -c long,nh`. Defaults: D = HEAD, T = ef9bf89,
lane 27p, 1 batch, 18 reps per batch (rep 0 is the discarded warm-up: 17 pairs per cell and batch), configs long, short, nh.
Run `scripts/cost/run.sh -h` for every option. Wall clock (measured): a batch of 18 reps with long + nh (D and T each, 2 speeds) is 144 drags and took 24-30 min including the boot, the 4 min settle and the UI-test build;
a 90 s gap sits between batches; three configs about 40 min; the two builds add 1-20 min (a warm build took 15 s each, a cold
one much longer). The machine must be idle: nothing else may load it (the run waits for a 1-min load below 30 and voids
a drag at 30 or more).

## What it does

1. Detached scratch worktrees of D and T under the scratch dir (`-o dir`, default `${TMPDIR:-/tmp}/ztron-cost-<pid>`); the harness is
   applied to each (`git apply --check` first; if it does not apply, the run stops and names the file to refresh).
2. Builds the two demo apps with the repo's `scripts/build.sh` (Debug, arm64 simulator), re-bundle-ids them
   (`dev.ztron.cost.D` / `.T`) and ad-hoc codesigns them (`build-app.sh`). One DerivedData folder per side.
3. Per batch (`lane.sh`): waits for load < 30, creates a private device `ztron-c107-<pid>-<lane><k>` (light appearance,
   accessibility off, read back), boots it, installs both apps, waits the settle time, takes the machine-wide demo UI lane lock
   (`<git common dir>/ztron-ui-lane.lock`; waits for a live owner, removes a lock only when older than 4 h with a dead owner pid),
   runs `scripts/test-demo-ui.sh -only-testing:ZTronScrollViewDemoUITests/ShortCostUITests/testCost` (`--forced` for 27f), copies
   the apps' `tmp/busy.log`, deletes the device, releases the lock. Boots are staggered by 90 s.
4. Pools the batches of a lane (`pool.py`: rep 0 of each boot dropped, reps renumbered +100 per batch), runs `analyze.py`, prints
   the table, writes `out/table-<lane>.txt` / `.md`, the raw logs `out/raw/`, and `out/runs.tsv` (per-run values, same format as
   `reference/runs.tsv.gz`).
5. Deletes the worktrees, DerivedData, apps and devices it made (`--keep` keeps them).

## Files

| file | what |
|---|---|
| `run.sh` | entry point (options above) |
| `lane.sh` | one batch: device, install, settle, lock, test run, log collection |
| `lib.sh` | gate (processes < 3300, load, >= 8 GB free), `calm` (the load read three times: it wraps at about 1000; for a timing limit also the idle CPU share, which cannot wrap: `cpuidle`), `steady` (calm at every reading through a hold: what a batch waits for), `simgate` (a CoreSimulator service that answers), mkdir locks with owner files, killtree, pause |
| `build-app.sh` | build + re-bundle-id + codesign of one side (Debug, or the configuration given: Stage 0's Release app) |
| `analyze.py` | the statistics (T16's `d100vv.py`, unchanged): windows, void rules, one-sided sign tests, pooled medians; `--dump` / `--extract` |
| `pool.py` | pools batches (T16's `prep.py`); since Stage 0 any program name, and the runner's `COSTRUN` lines are renumbered with the meter's (before, a second batch lost its runner load readings) |
| `phases.py` | Stage 0: the runs read per phase of each gesture; verdicts per (pair, program, gesture, phase), `--cells`, `--profile`, `--cadence`, `--rows` / `--from` |
| `attribute.py` | Stage 0: where a phase's main-thread time goes. Reads the stack samples of `CostSampler.swift` (cells run with `-ZTronCostSample <hz>`), cuts them by the same frame rows as `phases.py`, names them with `atos`; per cell and phase: by run-loop root, by owner of the leaf (system image, or library / physics / demo inside the app), by outermost library function, inclusive tables; `--pairs` = the difference between two cells; `--folded` = collapsed stacks |
| `roots.py` | Stage 0: a phase's main-thread instructions by run-loop root (event, CoreAnimation's commit, display link, another observer), by what is on the stack (a graph update, UIKit's recognizers, the scroll view, conformance lookups) and by the leaf's image: the reading for a runtime whose SwiftUI names are stripped (iOS 17.5; design 2.12). Needs only a sampled run's raw files and its names file |
| `hostidle.py` | Stage 0: the host's idle CPU share every 2 s beside a batch (`<lane>-b0.host.log`), on the clock of the meter's rows; it cannot wrap as the load average does |
| `dryrun-lane.sh` | `lane.sh`'s gating against a scripted host, about five minutes: no simulator, no Xcode, no real UI lane lock (`simctl`, the load, the idle share and the UI test are stubs). Run it after any change to `lane.sh` or to `lib.sh`'s gates; it can run on a loaded Mac |
| `phtab.py` | Stage 0: the pair lines of a `phases-<lane>.txt` as a compact table in one unit (`Mmain`, `Mev`, `Mins`, `busy`), one row per pair and gesture |
| `cellcmp.py` | Stage 0: the cell medians of two `phases-<lane>.txt` side by side in one unit, per cell, gesture and phase (a run by hand against the same cells under XCUI) |
| `handrun/hold.sh`, `handrun/noax.sh`, `handrun/points.py` | Stage 0: a run driven by hand without an accessibility client (below, "A run without an accessibility client"): the UI lane lock held for it, the device, launches with a cell's arguments, collection in a lane's layout, and the touch paths of `n3` for the desktop app's simulator tool |
| `dsc-extract.sh` | the images of a simulator runtime's dyld shared cache as files (iOS 27.0 keeps SwiftUI, UIKitCore, QuartzCore and CoreFoundation only in the cache), so that `atos` can name them; run once per runtime by `attribute.py --dsc` |
| `configs/cells-s0.txt` | Stage 0's suites (`phases`, `floor`, `size`, `attr`, `smoke`; since 2026-12-27 `floor2` = the second set of floor pages, sampled, and `fling2` = two flings in one launch; `size` also has the bare pages B1 and B23 at 30 and 300 rows and the bare clock pages B4, B5, B6 at 60 rows; `floor3` = the third set of floor pages at 30 and 300 rows, `floor3s` = the same cells sampled; `floor2` also has the library, the native page and the gates' flip at 300 rows; `floor4` = the fourth set, sampled: the library's static wrappers piece by piece and by mask (`-ZTronCostChainMask`, floor page B23M: a further bisect is a new cell, no build), D11's flip half by half at 300 rows, the leaf-level transaction under a clock, the library and the native page at 3000 rows with three drags; `floor5` = the library itself in the floor pages' frame, its optional parts by mask (`-ZTronCostZMask`: 1 indicators, 2 default scroll anchor, 4 refresher, 16 rows whose background does not read the safe area; floor page Z, `CostLibraryScreens.swift`), against the bare structure, the demo's page and native at 30 and 300 rows, sampled; and floor page BN, the rows in a native `ScrollView` with scrolling off moved through a scroll reader, against B1 and native; `edge` = 12 of `floor4`'s cells as a short lane of their own: the native and the library page and the gates' flip whole and by halves at 300 rows, on plain rows and on rows with controls, sampled, three drags, which names the start and the lift that grow with the content; `edge2` = the sixth set, sampled, three drags: the flip page and the library page with the rows hidden from accessibility (BFa, BF3a, Za), the flip under two and three gesture modifiers (BF2, BF3) and three gestures without a flip (BW3g) at 300 rows, the same at 3000 rows, and the native and the library page on rows with controls; `rowsbg` = the seventh set, sampled, three drags (design 2.18): the bare page with rows whose background does not read the safe area (B1e), with every safe-area edge consumed above the effect (B1j), with its rows inside a native `ScrollView` that cannot scroll (B1y), with such a scroll view moved whole by the effect (B1w; B1z = that inside a second one) and with the effect ignored by layout (B1b, a bound) at 300 and 3000 rows, against the bare page, native and the two bounds for rows that UIKit moves (BN, B1u); at 300 rows also B1i, B1x and the library with both kinds of row and with its viewport consuming every safe-area edge (`-ZTronCostZMask` 96 against 64); the new pages say where their rows are drawn after each lift (`NOTE floor.drawn.y<lift>`); `rowsbg18` = two cells for the 27.0 lanes only, run in the same lane (`-S rowsbg,rowsbg18`): BNs, BN's rows driven by a `ScrollPosition` binding (iOS 18 and later) in place of a scroll reader, at 300 and 3000 rows; `ins3k` = six cells for the same lane (`-S rowsbg,rowsbg18,ins3k`): the third set's structure variants of the bare page at 3000 rows (B1n, B1c, B1g, B1k, B1o, B1x), for the re-insertion of the rows' layers on 27.0 (design 2.19, R88); `rowsbg3` with its references `rowsbg3r` (one lane: `-S rowsbg3,rowsbg3r`) = the eighth set (design 2.20), after a build of its own: `rel-B1wm*` (B1w with the scroller's frame given to the test by a clear element), `rel-B1bc*` (the layout-blind move committed as a layout offset at the lift), `rel-Zs-*` / `rel-Zn-*` (the library through its public API with its content inside a scroll view that cannot scroll, alone and inside a second one; `Zsa`, `Zna`: rows hidden from accessibility), `rel-B1zb*` / `rel-B1zc*` (B1z's scroll view moved by an effect that layout ignores; that move made a layout offset at the lift), `rel-B1ue*` / `rel-B1ul*` (rows that UIKit moves: with rows that do not read the safe area; moved through the layer, so SwiftUI is told nothing), `rel-B1ne*` and `rel-B1n300` (no geometry group, with rows that do not read the safe area and with the demo's), and two cells run for their notes only with `-ZTronCostDrawn 1` (any page then says where its rows are drawn after each touch, and `tall <height>x<count>` when a row's background is taller than the row)): cells `suite\|label\|program\|args` and their pairs (a suite may have several `pairs` lines) |
| `mdtable.py` | the markdown tables of an `analyze.py` output |
| `configs/cfg-i7.txt` | the six configs: `D-long`, `T-long` (30 rows, `.bounce` header), `D-short`, `T-short` (2 rows), `D-nh`, `T-nh` (30 rows, no header) |
| `harness/D.patch`, `harness/T.patch` | demo edits per side: `DemoApp.swift` installs `D100BusyMeter` under `-ZTronD100Busy`; `ShortContentScreen.swift` drops `HeaderProbe` under `-ZTronCostNoProbe 1`; T also gets D's `-ZTronShortNoHeader` switch |
| `harness/overlay/Demo/...` | `D100CostMeter.swift` (per-frame main-thread busy meter; Stage 0: touch events, instructions and cycles per frame, `NOTE` lines), `ShortCostUITests.swift` (the scripted gestures: programs), `CostFloorScreens.swift` (Stage 0's floor pages) and `CostRows.swift` (rows with controls), copied into the worktrees at run time |
| `harness/instruments/` | the deterministic instruments that found no difference (`CostCountScratchTests`: 39 render / S4 counters; `CostCpuScratchTests`: thread CPU of `track()`); copy into `Tests/ZTronScrollViewTests/` of a scratch worktree to run them with `scripts/test.sh -only-testing:`; not used by `run.sh` |
| `reference/vv-27p.txt`, `vv-27f.txt`, `vv-175.txt` | the 2026-12-12/13 verify's tables (27.0 preferred, 27.0 forced, 17.5) |
| `reference/runs.tsv.gz` | one line per kept run of those lanes: lane, batch, config, speed, rep, try, void, start row, slop row, drops, load, AX, the window frames |
| `reference/proof-*` | tables of later proof runs |
| `reference/s0-smoke-2026-12-23-rows.tsv.gz`, `s0-floor-2026-12-23-rows.tsv.gz`, `s0-smoke-2026-12-23-attr.txt` | Stage 0's first runs, taken on a saturated Mac and read in main-thread instructions only (design 2.6): every frame row of the kit check (18 cells, one kept run each) and of the floor suite (12 cells, 2 or 3 kept runs each), and the check's attribution table. "The first readings" below recomputes them |

Nothing in this folder is compiled into the library, the demo or the tests: the harness files are copied into scratch worktrees only.

## Item 108: the same run against native (`-N`)

    scripts/cost/run.sh -N -l 27p:2,27f:2,175:2 -c long,short,nh     # item 108's run: D against its native match, two batches per lane

`-N` replaces the reference T by NT, the D app's own native page: `-ZTronShortHost nativeScroll` (T16 baseline b: a SwiftUI
`ScrollView` with a 240 pt header view above the same `HeaderRow`s, `short.scroller`, no chrome), with `-ZTronShortNoHeader 1` for
the no-header config (added to the native page by `harness/D.patch`). Configs `configs/cfg-nt.txt` (`D-<cfg>` as cfg-i7.txt,
`NT-<cfg>` on the same bundle), pairs `NT-<cfg>:D-<cfg>`; one worktree, one build, one app installed. Everything else (gate, lock,
device per batch, rotation, rep 0, pooling, `analyze.py`'s rows and void rules) is the item 107 run. Reading: a cell is at or below
native when the sign test does not fail and the pooled median (p95) is at or below NT's; the start row (`stL`) is decided on two
independent batches (A9 (b'), 16.11 (3)). Design doc: `docs/design/COST-item108.md`.

## Stage 0: per phase, Release, against native (`-S`)

Stage 0 of `docs/design/COST-native-parity.md` (its sections 4 and 5.0; decisions 1, 2 and 7 accepted on 2026-12-23): the
instrument is repaired before anything in the library changes. Nothing here touches the library.

    scripts/cost/run.sh -S phases -l 27p,175,27f -r 13 --keep -o <dir>     # the per-phase verdict (20 cells x 13 reps a lane: one to two and a half hours, not yet timed on a calm Mac; `-l 27p:2 -r 9` = two boots, 16 pairs)
    scripts/cost/run.sh -S floor  -l 27p,175 -r 13 --no-build -o <dir>     # the floor experiment, same builds
    scripts/cost/run.sh -S size   -l 27p -r 9 --no-build -o <dir>          # the size sweep
    scripts/cost/run.sh -S attr   -l 27p,175 -r 7 --no-build -o <dir>      # attribution: where each phase's time goes
    COST_LOADMAX=100000 scripts/cost/run.sh -S smoke -l 27p -r 2 --minpairs 1 --settle 30 --keep -o <dir>   # a check of the kit

- **Suites** (`configs/cells-s0.txt`): a suite is a list of cells `label|program|args` and its pairs `ref:candidate`. `phases` =
  the Release verdict cells (`rel-`: long, nh, short, snh = the band without a header, the flings at 60 rows, `rel-Dx-*` = the
  ZTron page without its refresher) and the Debug subset (`dbg-`); `floor` = the floor pages B1 to B6 and the flush probe with
  their references in the same batch; `size` = 30 / 300 / 3000 rows and rows with controls; `attr` = the verdict pairs run with
  the stack sampler; `smoke` = every program and page once, and one sampled pair. Every ZTron cell runs with
  `-ZTronCostNoChrome 1`: without the demo's buttons, pickers and readout above the scroller, which the native page does not
  have (with them the ZTron viewport is 520 pt of an iPhone 18 Pro's screen, the native page's 874). `rel-Dc-nh` keeps the
  chrome: the page item 108 measured, the bridge to the saved numbers. Without the chrome the ZTron page and the floor
  pages fill the safe area (778 pt); the native `ScrollView` extends under the status bar and the home indicator (874 pt).
  `rel-NTs-nh` is the native page kept inside the safe area (`-ZTronCostNativeSafe 1`, 776 pt): what those 96 pt cost, and
  the like-for-like reference of the floor pages and of the ZTron page (in `phases`, `floor` and `smoke`).
  The calibration lines (`COSTCAL <args> frame`) record every cell's frame.
- **Programs** (`ShortCostUITests.swift`): the gesture script of one launch. `n` / `f` = item 108's single pull; `n3` = pull, the
  same drag back, pull again (the first and the second drag of a launch; each held 0.6 s, so a held finger is a phase); `n2` =
  two pulls (pages whose pull is the rubber band); `fl` = 310 pt at 1000 pt/s lifted without a hold (both pages decelerate); `fl2` = that fling twice in one launch, the second 3.5 s after the first one's lift (needs UI tests built on 2026-12-27 or later);
  `t` = a tap (the floor pages B4 to B6 start their spring at its lift). Steps are 2 s apart.
- **Builds**: one worktree, two apps: `D` = Debug (`dev.ztron.cost.D`) and `R` = Release (`dev.ztron.cost.R`), which carries
  the verdict. The Debug build also builds the UI tests (`COST_BUILD_TESTS`), so a broken test file fails before a lane starts.
  `--build-only` stops after the builds and keeps them; `--no-build -o <dir>` reuses them.
- **The meter's rows**: `BUSY t= dt= busy= cpu= ev= [ins= cyc=] [mi= mc=]`. `ev` = touch events delivered in the frame
  (`sendEvent`); `ins` / `cyc` = millions of instructions and cycles the WHOLE PROCESS retired in the frame
  (`proc_pid_rusage`, looked up by name; absent where the call fails); `mi` / `mc` = the MAIN THREAD's own (`proc_pidinfo`,
  PROC_PIDTHREADCOUNTS): the work the busy time is spent on. Instructions do not move with the host's load, busy ms does (the
  same loop on a loaded host, twice: 181.0 M and 180.9 M); an idle app's process retires up to 22 M instructions in a frame
  on other threads while its main thread retires 0.08 M, so `Mmain` is the unit to read beside the busy time. `Mev` (phases
  `early` and `late`) = the main thread's instructions per touch event of the phase. On a calm Mac one event arrives per
  display frame and `Mev` = `Mmain`; on a loaded one XCUI delivers fewer events, some frames get none and the work of one
  event spreads over two frames (2026-12-23: per-frame medians of 2.5 M and 4.3 M for the same page in one launch, 4.2 to
  4.6 M per event throughout). `Mev` is the one number of this kit that can be read on a loaded Mac; busy ms cannot. `NOTE k=v ...` = what a floor
  page counted. The touches also post Points of Interest signposts (`cost.down`, `cost.slop`, `cost.up`, subsystem
  `dev.ztron.cost`) for a time profile recorded over a run.
- **Output**: `out/phases-<lane>.txt` = verdict lines per (pair, program, gesture, phase) in busy ms, Mins and Mmain (millions of
  instructions: the process, the main thread), then every cell by itself (`cell ...`), per-frame profiles of the first gesture, the touch-event cadence and the
  NOTE values. `out/rows-<lane>.tsv.gz` = one line per run with every frame row (lane, batch, cfg, program, rep, try, void,
  loads, AX, notes, touches, rows `t:dt:busy:cpu:ev:ins:cyc:mi:mc`, times from the first touch-down): `phases.py --from` re-reads it,
  so a later question needs no new run.
- **Phases** (`phases.py`, its header): down, start, early, late, late95, hold, lift, after, decel, decel95, clock, clock95, idle.
  PASS = the one-sided 5 % sign test does not fail and the median and the 95th percentile of the per-run values are at or below
  the reference's (the strict rule of item 108, per phase). Fewer than `--minpairs` (10) valid pairs: SHORT.
  **A mark's own frame lies before the mark** (measured 2026-12-27, 27.0 at 60 Hz, 320 runs): the meter stamps a row with the
  display link's timestamp, which on the simulators is one frame older than the tick that closes the row, and a touch mark with
  the clock at `sendEvent`. The row that counts an event marked at M has t = M - 17 to 18 ms (the frame that HANDLES it) and the
  next one, t = M - 1 ms, RENDERS it. `down`, `start` and `lift` therefore take the rows from `LAG` (26 ms) before their mark.
  Until that day `start` and `lift` began at the last row before the mark and missed the handling frame on both pages: the
  native page's dearest frame of a first drag (18 M instructions, 6 ms) and half of the ZTron page's lift. Tables written
  before it (design 2.6 of 2026-12-23, `out-*` of that week) carry the old cut in those two rows; `phases.py --from <rows>`
  re-reads any saved rows file with the new one, and every other phase is unchanged byte for byte. `analyze.py`'s `stL`
  (item 108's table) keeps the old cut, so that the saved tables reproduce. `down` = the dearest row around the touch-down:
  the first touch of a launch pays first-use costs there (ZTron 104 M instructions and a dropped frame, native 25 M).
- **Floor pages** (`CostFloorScreens.swift`, `-ZTronShortHost floorB1` ...): B1 = one effect, one gesture, one observable value;
  B2 = + a second observer gesture; B3 = + a ticking clock; B23 = both; B4 = a spring stepped by the clock's action (today's clock
  frame); B5 = the same spring sampled in the clock's closure (variant C); B6 = sampled by the effect under one SwiftUI animation
  (variant A; `floor.effect.off` > 0 = evaluated off the main thread); BP = B1 with the flush probe: `flush.<marks>=<frames>`,
  marks of one display frame in order: G gesture wrote, P the block performed on the run loop ran and wrote, A a block
  dispatched to the main queue ran, B the leaf's body, E the content's effect, Z the performed write's effect. `GPBEZ` in one
  frame = a flush performed from the gesture is drawn with the move (Stage 1's question). Read on 27.0 preferred
  (2026-12-23, three runs): `BEEZPAG` in 58 of 62 frames, that is G, then the update (B E E Z), then P: the performed
  block runs after SwiftUI's update of the frame and no second pass follows, so its write is drawn one frame behind the move.
- **Attribution** (`attr`, `attribute.py`, design 5.0 item 7): `-ZTronCostSample <hz>` starts `CostSampler` with the meter: a
  second thread stops the main thread <hz> times a second, copies its frame-pointer chain and lets it run (1000 in `smoke`,
  the only rate run so far; 4000 in `attr`, because a lift or a start is one frame of 1 to 3 ms: check the coverage column
  of its first run). A tick that finds
  the run loop asleep records nothing, and every sample carries the index of the meter row it falls in, so the samples are
  the meter's busy time, cut by the very rows the verdict reads; no clock is compared and nothing is attached from outside.
  `lane.sh` copies `<tmp>/samples/*.zsmp` out of the device; `run.sh` then writes `out/attr-<lane>.txt` (per cell and phase,
  ms per frame = the meter's mean x the share of the samples: `roots` by run-loop activity, `self` by owner of the leaf,
  `under` by outermost library function, `library` and `all` inclusive; then every pair's difference) and
  `out/folded-<lane>/` (collapsed stacks, one file per cell, gesture and phase). The app's frames are named from the copies
  `build-app.sh` keeps (`apps/R.app` and `R.app.dSYM`); their owner is the Swift module in the mangled name (`library` =
  ZTronScrollView, `physics`, `demo page + kit`, `generic code of <module>` = another module's generic code compiled into
  the app, `folded functions` = identical code the linker merged). System frames: the runtime's files; on 27.0 a copy
  extracted from the shared cache (`dsc-extract.sh`, `COST_DSC` or `<dir>/dsc`). `coverage` = the samples' time over the
  meter's: near 1 on a calm Mac, low when the sampler thread is starved. A sampled run is never a verdict (the main thread
  is stopped a few microseconds per sample).
- **A calm Mac**: the kit waits for a 1-min load below 30 (`COST_LOADMAX`), read three times 10 s apart (`calm`). One reading
  is not enough: the load average is a 32-bit fixed-point number that wraps at about 1000, so a Mac with 1850 runnable
  threads reads 10 to 60 for a few seconds every 45 s (2026-12-23: every single-reading gate opened within minutes). The UI
  test reads twice 6 s apart before a run, retakes a run whose load was high at its start or end, and ends the batch after
  three waits of 300 s that ran out (`COSTABORT loaded`). `simgate` waits for a CoreSimulator service that answers.
  **A reading that cannot wrap**: the host's idle CPU share, from the kernel's CPU ticks. For a timing limit (100 or less)
  `calm` also needs it at or above `CALM_IDLE` percent (40; 0 = off) on each of its three readings: a saturated Mac is at
  0 % whatever its load average shows.
  **A calm that lasts**: `calm` looks at 20 s, a batch needs hours and its boot six minutes. A batch therefore opens only
  when `calm` held at every check through `CALM_HOLD` seconds (300; `steady`), and the Mac is read again after the device
  has settled and once more when the UI lane lock is held. Not calm at either, the lane runs no test: it gives
  the lock back, deletes its device and waits again with twice the hold, up to 30 min (`FALSESTART` in the status file,
  with the reason), so a lane that waits holds neither the lock nor a simulator. It writes its readings to the progress
  log when a wait begins and about every 30 min.
  **The boot loads the Mac by itself**, so the reading after the settle waits for the calm, `SETTLEMAX` seconds at most
  (300; `SETTLED <time> after <s> s` in the status file = how long). One fresh iOS 27.0 device booted on a calm Mac with
  no other simulator (2026-12-27, the lane's own steps): 0 % of the CPUs idle for 1 min 45 s, the 1-min load at 202
  after 80 s, the idle share back after 2 min 50 s, the load below 30 only 3 min 12 s after the boot had ended, which
  is 54 s inside the settle of 240 s. With three simulators of other sessions booted (2026-12-24) the same boot took the
  load to 554, and the single reading the lane then took refused the start at load 112 with 52 % of the CPUs idle: the
  load average falls by a factor e a minute, whatever the CPUs do.
  Why the hold: on 2026-12-23 a Mac that other sessions kept saturated for fourteen hours read load
  17 with 16 % of its CPUs idle for less than six minutes; the armed batch started in it, took the lock at load 183 and
  held it for 22 min of launches and waits, for one warm-up run, and in the two hours after not one of 4,089 samples had
  10 % idle. `dryrun-lane.sh` checks this gating without a simulator.
  `hostidle.py` samples the idle share every 2 s beside the whole batch (`<lane>-b0.host.log`;
  `HOSTIDLE samples / below10 / min / median` in the status file), and `phases.py` files each run's lowest sample as the
  note `host.idle.min`. `COST_IDLEMIN=<percent>` voids the runs below it; it is off by default, because no calm batch has
  yet shown what a clean run reads: set it from the first one.
- **Launches that time out** (2026-12-23, a saturated Mac: one launch in five to twenty; the stalled process sat in
  `dyld_sim`'s `mapSplitCachePrivate` -> `mmap`, the mapping of the runtime's shared cache, which every simulator process
  of that runtime maps). XCTest ends the test at such a launch, also where its failure is declared expected (tried with
  `XCTExpectFailure`: the test ends at the same place, as passed). `lane.sh` therefore runs what is left of the plan
  whatever the test's exit code (`RESUME` in the status file): `RESUMEMAX` times at most (12), not after three resumed
  runs in a row that added no run (`GIVEUP`), within `BATCHMAX`. A resumed run gets the frames already calibrated
  (`ZS_COST_FRAMES`), so it launches nothing twice. After a `COSTABORT` the lane waits for a Mac that stays calm
  (`steady`) before it resumes, and gives the machine-wide UI lane lock back for the wait (`UILOCK again` when it has it
  back on a Mac that is still calm; `DEADLINE` where the batch's time ran out meanwhile: the lock is then not taken
  again). The test itself holds the lock through its three waits of 300 s before it gives up.
  A test that ran its whole plan and failed all the same is complete (`TESTRC` in the status file): XCTest counts the
  crash reports of any process named `xctest`, other sessions' included, as failures of the running test.
- **The meter's log leaves the device after every test run** (`collect`), read from the device's own directory
  (`data/Containers/Data/Application/<id>/tmp`, the container found by its bundle id) and from `simctl get_app_container`
  only where that finds nothing: a saturated CoreSimulator service answered nothing, the copy was empty and the device was
  deleted with 11 runs in it. A lane that ran and copied no meter row keeps its device shut down (`KEPT` in the status
  file, with the command that deletes it).
- **One label, one cell.** `attr`'s sampled cells carry `phases`' labels: build the suites together, run them apart
  (`run.sh` refuses a batch in which a label names two cells).
- **Traps**: the native page flings after a hold (XCUI sends no moves while it holds) and the ZTron page rests (D49), so `after`
  compares a deceleration with a rest: read `fl` for decelerations. The ZTron pages carry a refresher and a controls strip the
  native page lacks (`rel-Dx-*` drops the refresher). A `COST_LOADMAX` above 30 is for checking the kit, never for a verdict.

## The first readings (2026-12-23, a saturated Mac: main-thread instructions only)

    K=scripts/cost; pairs() { grep "^pairs|$1|" $K/configs/cells-s0.txt | cut -d'|' -f3-; }
    COST_LOADMAX=100000 python3 $K/phases.py --from $K/reference/s0-floor-2026-12-23-rows.tsv.gz --cells --cadence x ldfloor27p "$(pairs floor)" 2 > /tmp/floor.txt
    COST_LOADMAX=100000 python3 $K/phases.py --from $K/reference/s0-smoke-2026-12-23-rows.tsv.gz --cells --cadence x smk27p "$(pairs smoke)" 1 > /tmp/smoke.txt
    python3 $K/phtab.py /tmp/floor.txt Mev; python3 $K/phtab.py /tmp/floor.txt Mmain; grep '^note\|^cadence' /tmp/floor.txt

Read `Mmain` and `Mev` only: the busy ms of these runs were taken at a load of 400 to 1000 and mean nothing (`COST_LOADMAX`
is raised only so that the analysis keeps the runs). Design 2.6 has the reading.

## The calm run on 27.0 preferred (2026-12-27): milliseconds and instructions

    K=scripts/cost; pairs() { grep "^pairs|$1|" $K/configs/cells-s0.txt | cut -d'|' -f3-; }
    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-phases-27p-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^phases|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x ms27p "$(pairs phases)" 10 > /tmp/ms27p.txt
    python3 $K/phtab.py /tmp/ms27p.txt busy; python3 $K/phtab.py /tmp/ms27p.txt Mmain; grep '^profile' -A 6 /tmp/ms27p.txt

`run.sh -S phases -l 27p:2 -r 9`, two batches on fresh devices, 320 kept runs, 16 pairs a comparison; design 2.7 has the
reading. `COST_IDLEMIN=20` voids the one run in flight when another session booted a simulator (0 % of the CPUs idle;
every other run's lowest 2 s sample is 29 to 66 %). The profile lines (`busy`, `Mmain`, `Mmcyc` per frame of the first
pull) are where the cost rise a few frames into a motion shows as cycles and not as instructions (design 2.7, R11).
The file is 3.4 MB: one lane's every frame. It sits in a commit of its own, so that a fold can leave it out.

The floor pages of the same night (`run.sh -S floor -l 27p -r 11`, one batch, 10 pairs; design 2.8), 1.2 MB, also a commit
of its own:

    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-floor-27p-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^floor|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x fl27p "$(pairs floor)" 10 > /tmp/fl27p.txt
    python3 $K/phtab.py /tmp/fl27p.txt busy; python3 $K/phtab.py /tmp/fl27p.txt Mmain; grep '^note rel-BP flush' /tmp/fl27p.txt

One B23 run is void by the host's idle share (18 %), so B23's pairs are 9 and their letters read SHORT.

The same suites on iOS 17.5 that morning (design 2.10 and 2.11; each file a commit of its own): the verdict cells
(`run.sh -S phases -l 175:2 -r 9`, 320 kept runs, 16 pairs, 3.5 MB) and the floor pages (`run.sh -S floor -l 175 -r 11`,
130 kept runs, 10 pairs, none void, 1.1 MB). The same commands with the 17.5 files and lanes:

    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-phases-175-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^phases|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x ms175 "$(pairs phases)" 10 > /tmp/ms175.txt
    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-floor-175-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^floor|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x fl175 "$(pairs floor)" 10 > /tmp/fl175.txt
    python3 $K/phtab.py /tmp/fl175.txt Ecyc; grep '^note rel-BP flush\|^note rel-B6 floor.effect' /tmp/fl175.txt

On 17.5 both pages run their late, held and lift frames on efficiency cores, so the equal-core column there is `Ecyc`
(`Pcyc` has only the touch-down, the start and the early frames).

The size sweep on 17.5 (`run.sh -S size -l 175 -r 11`, 187 runs, 10 pairs, 0.7 MB, a commit of its own; design 2.13).
Its program is `n`, one drag a launch, so its touch-down, start and lift rows are a launch's first:

    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-size-175-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^size|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x sz175 "$(pairs size)" 10 > /tmp/sz175.txt
    python3 $K/phtab.py /tmp/sz175.txt Mmain; python3 $K/phtab.py /tmp/sz175.txt Pcyc; grep '^profile rel-D-nh3000' -A 6 /tmp/sz175.txt

At 300 rows every page's finger frames run on performance cores, so `Pcyc` compares them there. The profile of the
library page at 3000 rows is the reading to look at first: one frame of 3.6 s holds the whole pull.

The size sweep on 27.0 (`run.sh -S size -l 27p -r 11`, 187 runs, 10 pairs, 0.9 MB, a commit of its own; design
2.15), the same cells and program:

    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-size-27p-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^size|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x sz27p "$(pairs size)" 10 > /tmp/sz27p.txt
    python3 $K/phtab.py /tmp/sz27p.txt Mmain; grep '^cell rel-NT-nh300 \|^cell rel-B1r300 \|^cell rel-D-nh300 ' -A 5 /tmp/sz27p.txt | grep 'early\|late'

On 27.0 the late finger frames of the native page run on efficiency cores at 300 rows and the heavier pages' mostly
do not, so their busy milliseconds read equal while the instructions differ by 2.1 to 2.7 times: the early frames,
which every page runs on performance cores, are the ones to compare in `Pcyc` and milliseconds. The profile of
`rel-D-nh3000` shows the start and the lift as one frame of a second each.

The suite `edge` on 27.0 (`run.sh -S edge -l 27p -r 5 --minpairs 4`, 60 runs, 12 pairs, 0.4 MB of rows; design
2.16): the start and the lift of three drags at 300 rows, with their attribution. The rows recompute the phase
table; the raw files of the seven plain-row cells (`s0-edge-27p-2026-12-27.tar.gz`, 5.1 MB, samples included)
recompute the attribution. The five cells with controls have their rows here and their samples nowhere durable. The
recomputed phase table differs from the lane's own in one last digit of 873 lines.

    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-edge-27p-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^edge|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x ed27p "$(pairs edge)" 4 > /tmp/ed27p.txt
    python3 $K/phtab.py /tmp/ed27p.txt Mmain; grep '^cell rel-D-nh300 \|^cell rel-BF300 \|^cell rel-BW0r300 ' -A 30 /tmp/ed27p.txt | grep ' start \| lift '
    mkdir /tmp/ed && tar -xzf $K/reference/s0-edge-27p-2026-12-27.tar.gz -C /tmp/ed
    for ph in start lift; do python3 $K/attrw.py $K /tmp/ed/s0-edge-27p-2026-12-27 ed27p $ph 2,3 rel-NTs-nh300,rel-BW0r300,rel-BFh300,rel-BF300,rel-D-nh300; done

Read the row `accessibility attachments` first: it is two thirds of the library page's start and lift, half of the
flip page's and nothing on the other pages, and it exists only because XCUI is an accessibility client. `attrw.py`
sums a phase's frames per occurrence; `phases.py` gives the phase's dearest frame, so a start reads larger in the
first than in the second (about four ordinary finger frames more).

### A run without an accessibility client (2026-12-27, driven by hand; design 2.17)

XCUI is an accessibility client, and with one attached SwiftUI does work that it otherwise does not (the row above).
No lane can therefore say what a drag's start and lift cost a user without an assistive technology. `handrun/` holds
what a run without XCUI needs; the touches come from the desktop app's simulator tool, so it is driven by a session,
not by a script:

1. `COST_HAND_STATE=<dir> bash handrun/hold.sh 2400` in the background, or as a step of whatever runs the lanes one
   after another. It takes the UI lane lock and keeps it until `noax.sh end` or its time is up, then deletes the
   run's device and gives the lock back.
2. `noax.sh prep` once the lock is held: a private simulator made as a lane's (light appearance, accessibility off),
   `R.app` installed. 17.5: `COST_HAND_RUNTIME=iOS-17-5 COST_HAND_DEVTYPE=iPhone-15-Pro`.
3. The tool's `attach` with the device's udid, then one `screenshot` (it states the tap space, and the app's own
   checks want one before any input). `handrun/points.py <tap w> <tap h> [<pt w> <pt h> <frame x y w h>]` prints the
   two point lists of `n3` (pull, back) for `touch_path`. The scroller's frame comes from a lane's log (`COSTCAL
   <args> frame ...`); never ask the app, `inspect` and `read_screen` read the accessibility tree.
4. Per run: `noax.sh run <suite> <cell> <rep>` (or `launch <label> <args> -ZTronCostSample 4000` for a sampled one),
   then pull, back, pull as three `touch_path` calls. The first run of a device is a warm-up (rep 0, dropped by
   `pool.py`). The meter's window is 75 s; three calls take about 45 s.
5. `noax.sh log` after each run: nine touch marks, and `AX start=1 end=1`. Any other AX line means that something
   attached to the accessibility runtime, and the run does not count.
6. `noax.sh collect <dir> nx`, `noax.sh end`, then `noax.sh table <dir> nx "<pairs>"` and `attribute.py` / `attrw.py`
   on `<dir>` as on a lane's output.

What to know when reading it. The tool's hold before the lift is a pause without events, after which UIKit's scroll
view decelerates and the library rests: native's `lift` and `after` rows are fling frames (4.75 M each for 1.4 s at
300 rows), so the library's lift is set against native's lift under XCUI. Each drag is a tool call, so 14 to 16 s
pass between drags. With two runs a cell the instructions repeat within 1 %; the milliseconds are not a verdict.
`cellcmp.py <unit> <phases A> <phases B> <cells>` prints two tables' cell medians side by side (by hand against
under XCUI).

The run of 2026-12-27 on 27.0 (15 runs: native, BW0, BF and the library page at 300 rows, native and the library
page at 3000 rows, the library page sampled at both sizes): `reference/s0-noax-27-2026-12-27-rows.tsv.gz` recomputes
the table, identical to the run's own, and `s0-noax-27-2026-12-27.tar.gz` (1.1 MB: the raw log, the two sample
files, the resolved names) recomputes the attribution:

    python3 $K/phases.py --from $K/reference/s0-noax-27-2026-12-27-rows.tsv.gz --cells --cadence x nx "rel-NTs-nh300:rel-D-nh300 rel-BW0r300:rel-BF300 rel-BF300:rel-D-nh300 rel-NTs-nh300:rel-BW0r300 rel-NTs-nh3000:rel-D-nh3000" 1 > /tmp/nx.txt
    python3 $K/cellcmp.py Mmain /tmp/nx.txt /tmp/ed27p.txt rel-NTs-nh300,rel-BW0r300,rel-BF300,rel-D-nh300
    mkdir /tmp/nx && tar -xzf $K/reference/s0-noax-27-2026-12-27.tar.gz -C /tmp/nx
    for ph in start lift late; do python3 $K/attrw.py $K /tmp/nx/s0-noax-27-2026-12-27 nx $ph 2,3 rel-D-nh300s,rel-D-nh3000s; done
    python3 $K/attrw.py $K /tmp/nx/s0-noax-27-2026-12-27 nx late 2,3 rel-D-nh300s,rel-D-nh3000s mi insert_sublayer

It reads: the library's start 22.6–24.5 M and lift 33.1 M in their dearest frame at 300 rows (220 and 232 M under
XCUI), no row `accessibility attachments`, the finger frame unchanged (16.9 M); at 3000 rows a finger frame of
258.5 M with `CA::Layer::insert_sublayer` at 75 M of it (the last command).

Every lane of this kit is driven by XCUI, so no lane measures a page without an accessibility client. The meter's
`AX start=<n> end=<n>` line says whether one attached: on 27.0 it reads 3 at the window's start and 70 at its end
under XCUI (the accessibility bundles load at the first touch).

The third set of floor pages on 17.5 (`run.sh -S floor3 -l 175 -r 11`, 286 runs, 10 pairs, 3.2 MB, a commit of its
own; design 2.14): ways of moving the same rows at 30 and 300 rows, three drags a launch, and the library page at
300 rows.

    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-floor3-175-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^floor3|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x v3175 "$(pairs floor3)" 10 > /tmp/v3175.txt
    python3 $K/phtab.py /tmp/v3175.txt Mmain rel-D-nh300 rel-B1u; python3 $K/phtab.py /tmp/v3175.txt Pcyc 300

The saved rows carry rounded times, so the recomputed table can differ from the lane's own in a last digit (here
in 5 lines of 2206: a held frame's `Ecyc` 0.33 for 0.32, a "moved" range 0.99 for 0.98). `rel-D-nh300`'s start and
lift rows of the second and third drag are the reading to look at first (every drag pays them).

The fifth set of floor pages on 17.5 (`run.sh -S floor5 -l 175 -r 7 --minpairs 6`, 189 runs, 6 pairs, 2.1 MB;
design 2.18): the two bounds for rows that UIKit moves (BN through a scroll reader, B1u by a layer) and the library
by mask (Z; mask 16 = rows whose background does not read the safe area) against the bare page and native at 30
and 300 rows, three drags a launch, sampled. The pack (`s0-floor5-175-2026-12-27.tar.gz`, 4.5 MB) holds the samples
and the frame log of the six 300-row cells of the design's table by run-loop root.

    COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-floor5-175-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^floor5|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x v5175 "$(pairs floor5)" 6 > /tmp/v5175.txt
    python3 $K/phtab.py /tmp/v5175.txt Mmain "vs rel-NTs-nh300" "rel-Z-16 vs"; python3 $K/phtab.py /tmp/v5175.txt busy "vs rel-NTs-nh300"
    mkdir /tmp/f5 && tar -xzf $K/reference/s0-floor5-175-2026-12-27.tar.gz -C /tmp/f5
    python3 $K/roots.py $K /tmp/f5/s0-floor5-175-2026-12-27 v5175 late 2,3 rel-NTs-nh300,rel-B1u300,rel-BNr300,rel-Z-16r300,rel-B1r300,rel-Z-0r300

Read first: the `late` column of the second drag (a finger frame). `rel-Z-16r300` against `rel-Z-0r300` is what
the rows' background costs the library; `rel-B0e300` against `rel-NTs-nh300` and `rel-BNer300` against `rel-BNr300`
say that a scroll view pays nothing for it. The page's own notes (`grep '^note rel-BN' /tmp/v5175.txt`) say where
BN's content stood at each lift.

The sixth set on 27.0 (`run.sh -S edge2 -l 27p -r 5 --minpairs 4`, 105 runs, 4 pairs, 1.2 MB; design 2.19; XCUI
sessions, so every run has an accessibility client): the gates' flip under one, two and three gesture modifiers
(BF, BF2, BF3), three modifiers without a flip (BW3g), the flip and the library with the rows hidden from
accessibility (BFa, BF3a, Za), the bare page, the flip page and the library at 3000 rows, and rows with controls.
The pack (`s0-edge2-27p-2026-12-27.tar.gz`, 5.3 MB) holds the samples and the frame log of the eight 300-row cells
of the design's table (4 kept runs each) and of the bare page at 3000 rows (2 runs).

    COST_PARTIAL=1 COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-edge2-27p-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^edge2|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x e227p "$(pairs edge2)" 4 > /tmp/e227p.txt
    python3 $K/phtab.py /tmp/e227p.txt Mmain "vs rel-BF300" "rel-D-nh300 vs rel-BF3r300" "vs rel-Z-0r300"; python3 $K/phtab.py /tmp/e227p.txt Mev "vs rel-NTs-nh3000"
    mkdir /tmp/e2 && tar -xzf $K/reference/s0-edge2-27p-2026-12-27.tar.gz -C /tmp/e2
    python3 $K/attrw.py $K /tmp/e2/s0-edge2-27p-2026-12-27 e227p start 2,3 rel-BW0r300,rel-BF300,rel-BF2r300,rel-BF3r300,rel-BFa300,rel-BF3a300,rel-D-nh300,rel-Za-0r300
    python3 $K/attrw.py $K /tmp/e2/s0-edge2-27p-2026-12-27 e227p late 2,3 rel-BW0r300,rel-BW0r3000

Read first: the `start` and `lift` columns of the second and third drag against `rel-BF300` (61 M more per gesture
modifier), and the per-event unit (`Mev`) at 3000 rows, where a display frame of the bare page holds two updates.
`attrw.py` needs the 27.0 frameworks' symbols for names it has not met (`dsc-extract.sh`); the pack's
`names-e227p.json` holds every name these tables use.

The seventh set on 17.5 (`env COST_PARTIAL=1 run.sh -S rowsbg -l 175 -r 5 --minpairs 4`, 150 runs, 4 pairs, 1.6 MB;
design 2.20): what ends the rows' safe-area chain (a scroll view; nothing else) and what moves the rows as one layer
(a scroll view that cannot scroll, moved whole: B1z; an effect ignored by layout: B1b, a bound), at 300 and 3000
rows against the bare page, native and both bounds for rows that UIKit moves. The pack
(`s0-rowsbg-175-2026-12-27.tar.gz`, 2.7 MB) holds the samples and the frame log of the seven 300-row cells of the
design's table by run-loop root.

    COST_PARTIAL=1 COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-rowsbg-175-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^rowsbg|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x rb175 "$(pairs rowsbg)" 4 > /tmp/rb175.txt
    grep '^note' /tmp/rb175.txt | grep 'floor\.drawn\|floor\.scroll\.y'; grep '^cell' /tmp/rb175.txt
    python3 $K/phtab.py /tmp/rb175.txt Mmain "vs rel-NTs-nh300" "vs rel-NTs-nh3000" "vs rel-Z-64r300"; python3 $K/phtab.py /tmp/rb175.txt busy "vs rel-NTs-nh300" "vs rel-NTs-nh3000"
    mkdir /tmp/rb && tar -xzf $K/reference/s0-rowsbg-175-2026-12-27.tar.gz -C /tmp/rb
    python3 $K/roots.py $K /tmp/rb/s0-rowsbg-175-2026-12-27 rb175 late 2,3 rel-NTs-nh300,rel-B1r300,rel-B1e300,rel-B1y300,rel-B1z300,rel-B1b300,rel-B1u300

Read the notes first: `floor.drawn.y<lift>` says where a page's rows were drawn after each lift (−251, 59, −251 where
they moved as meant). `rel-B1w300` and `rel-B1w3000` are void on this lane (`nomark`): the test pressed and released
at one point, because XCUI reports the frame of a page that holds a scroll view taller than the screen as that
scroll view's (`COSTCAL ... floorB1w ... frame (6.0, 0.0, 381.0, 15059.0)`); the eighth set's `rel-B1wm*` cells give
the test the frame through an element of the page's size. The recomputed table equals the lane's own but for seven
rows of the `after` and `idle` phases (six in whole-process instructions, one in efficiency-core cycles) whose
values tie at the rows file's precision: a ratio or a sign count moves by one step, no verdict changes.

The seventh set on 27.0 (`env COST_PARTIAL=1 run.sh -S rowsbg,rowsbg18,ins3k -l 27p -r 5 --minpairs 4`, 190 runs, 4
pairs, 2.2 MB; design 2.20, R95 to R98): the scroll view moved whole holds there (B1z 1.20x native's instructions at 300
rows, 1.28x at 3000), the effect ignored by layout does not (B1b 3.56x at 3000 rows), the page without its geometry
group costs 90 M an event at 3000 rows where the bare page has 216 M (B1n), rows that UIKit moves are below native. The
pack (`s0-rowsbg-27p-2026-12-27.tar.gz`, 4.3 MB) is lean: one kept run of six 3000-row cells, two of four 300-row cells.

    COST_PARTIAL=1 COST_IDLEMIN=20 python3 $K/phases.py --from $K/reference/s0-rowsbg-27p-2026-12-27-rows.tsv.gz --cells --cadence --profile "$(grep '^rowsbg|\|^rowsbg18|\|^ins3k|' $K/configs/cells-s0.txt | cut -d'|' -f2 | paste -sd, -)" x rb27p "$(pairs rowsbg) $(pairs rowsbg18) $(pairs ins3k)" 4 > /tmp/rb27p.txt
    python3 $K/phtab.py /tmp/rb27p.txt Mmain "vs rel-NTs-nh300"; python3 $K/phtab.py /tmp/rb27p.txt Mev "vs rel-NTs-nh3000"; python3 $K/phtab.py /tmp/rb27p.txt busy "vs rel-NTs-nh3000"
    mkdir /tmp/rb27 && tar -xzf $K/reference/s0-rowsbg-27p-2026-12-27.tar.gz -C /tmp/rb27
    COST_PARTIAL=1 python3 $K/roots.py $K /tmp/rb27/s0-rowsbg-27p-2026-12-27 rb27p late 2 rel-NTs-nh3000,rel-B1r3000,rel-B1n3000,rel-B1b3000,rel-B1z3000,rel-B1u3000

At 3000 rows read `Mev` (per touch event): a meter row of the slow pages holds two events. `roots.py` prints means over a
phase's meter rows, the tables medians. The recomputed table equals the lane's own but for 13 rows of the `idle` phase
whose values tie at the rows file's precision (a ratio or a sign count moves by one step, no verdict changes).

`chain/` holds copies of the scratch scripts that ran these suites one after another, and the queue as it stood at the
pause (`chain/README.md`).

**Runs that end before their last gesture (`COST_PARTIAL=1`).** The meter's window is 24 s. Under XCUI the native
page at 3000 rows gets its touch-downs about 10 s apart, so only two of a three-drag program's gestures fall inside
the window and `phases.py` voids such a run as `nomark`. With `COST_PARTIAL=1` a run with at least two complete
gestures, whose log ends before the next touch-down could have come, is read for the gestures it has; the pair's
header then says `partial <candidate> vs <reference>` and the `cell` line lists `run:gestures`. Without the switch
nothing changes (the tool reproduces this lane's own table line for line). Use it for suites with 3000-row cells.

### The attribution run (2026-12-27): the core each frame ran on, and attribution in instructions

`run.sh -S attr -l 27p -r 5` with the meter that writes each frame's work per kind of core (design 2.9). Its raw files
(the meter's log, the stack samples, the names `attribute.py` resolved) are `reference/s0-attr-27p-2026-12-27.tar.gz`,
4.7 MB, a commit of its own:

    mkdir -p /tmp/at && tar -xzf $K/reference/s0-attr-27p-2026-12-27.tar.gz -C /tmp/at; A=/tmp/at/s0-attr-27p-2026-12-27
    python3 $K/cores.py $K $A/raw at27p rel-NT-nh,rel-B1,rel-B23,rel-D-nh,rel-D-long,rel-NT-long
    python3 $K/attrw.py $K $A at27p late 2,3 rel-NT-nh,rel-B1,rel-B23,rel-D-nh,rel-Dx-nh,rel-D-long,rel-NT-long
    python3 $K/attrw.py $K $A at27p lift 2,3 rel-NT-nh,rel-B1,rel-B23,rel-D-nh,rel-D-long    # also: start, down, hold; "down 1" = the first touch
    python3 $K/attrw.py $K $A at27p decel 1 rel-NT-nh60,rel-D-nh60

- **`cores.py`** reads the split from the raw logs (`BUSY ... l0i= l0c= l0t= l1t=`: the main thread's instructions and
  cycles on core type 0, its CPU ms on types 0 and 1; `NOTE perf.levels`). Per cell, gesture and phase: the share of
  the instructions on type 0, the clock and the cycles per instruction on each type, and `Mcyc`, the cycles of a frame
  that ran wholly on one type. On this M3 type 0 is the performance cores. An instruction costs 5-6x the cycles on an
  efficiency core, the host moves the thread there about 0.3 s after a touch, and a heavier page is kept on the fast
  cores longer: busy ms compare pages at different kinds of core. `Mcyc` on type 0 is the time unit that compares.
  Logs of an older meter have none and `cores.py` says so. `phases.py` reads the split since 2026-12-27 (04:54, in
  place for the lanes that ended after it): its rows files keep it (thirteen fields a row; nine for a row without it,
  so an older file is rewritten byte for byte) and every pair and cell line gains `Pcyc` and `Ecyc`, the main thread's
  M cycles over the phase's frames that ran wholly on a performance core and wholly on an efficiency core, with the
  same sign test and letter as the other units (`phtab.py <file> Pcyc` tabulates them). Checked: the floor's saved
  rows give the same 660 lines and the same rows file as before; the attribution run, called as `run.sh` calls it,
  gives its own table once the two columns are cut, and recomputes identically from its new rows file.
- **`attrw.py`** is `attribute.py`'s question asked in instructions: a sample is weighted by the instructions of the
  frame it was taken in and goes to one category of work. An eighth argument `A<B` adds the weight of the samples in
  which a frame named A was called from a frame named B: `... lift 2,3 rel-D-nh mi 'flushTransactions<.setter'` is
  the graph update SwiftUI runs inside an observable write when one event's writes carry different transactions
  (design 2.9, R30). Use it to compare pages; `attribute.py`'s time shares compare
  them only when they ran on the same kind of core. It needs no apps and no extracted frameworks, only the names file
  of the run.
- **The sampler moves the host's choice of core**, so a sampled run's ms are not an unsampled run's. Instructions do
  not move.
- **XCUI switches accessibility on, and two things in every run are its doing:** a block of about 70 M instructions
  on the main queue 0.3 s after the first slop of a launch (`AXBinaryMonitor`, on every page), and the accessibility
  attachments SwiftUI updates when a page changes them (on the ZTron page 17 % of a lift). `attrw.py`'s
  "accessibility attachments" row is the second; the first sits in "UIKit update, events" of the phase it lands in.
- **The first touch of a launch** is 71-75 % conformance lookups of the Swift runtime on every page with a SwiftUI
  gesture (`attrw.py ... down 1`), none on the native page, whose rows have no gesture.

### The attribution run on 17.5 (2026-12-27): by run-loop root

`run.sh -S attr -l 175 -r 5`. Raw files: `reference/s0-attr-175-2026-12-27.tar.gz`, 3.5 MB, a commit of its own.
The iOS 17.5 simulator runtime ships SwiftUI with its local symbols redacted (`<redacted function N>`): `attribute.py`
prints those frames as `SwiftUI+0x<page>`, and `attrw.py`'s categories, which match SwiftUI's names, put them under
its generic rows. **`roots.py`** reads what is still named there (design 2.12):

    mkdir -p /tmp/at && tar -xzf $K/reference/s0-attr-175-2026-12-27.tar.gz -C /tmp/at; A=/tmp/at/s0-attr-175-2026-12-27
    python3 $K/roots.py $K $A at175 late 2,3 rel-NT-nh,rel-B1,rel-B23,rel-D-nh,rel-Dx-nh,rel-NT-long,rel-D-long
    python3 $K/roots.py $K $A at175 late 1 rel-NT-nh,rel-D-nh,rel-NT-nh60,rel-D-nh60 22 observer 1,3   # 30 against 60 rows, what grows
    python3 $K/roots.py $K $A at175 decel 1 rel-NT-nh60,rel-D-nh60
    python3 $K/roots.py $K $A at175 lift 2,3 rel-NT-nh,rel-B1,rel-B23,rel-D-nh,rel-Dx-nh    # also: start, down, hold; "lift 1" = the first lift

- Units: M instructions per frame (per occurrence for a touch-down, a start, a lift: ALL the frames `phases.py`
  selects for the edge, where its own tables give the largest frame, so the two do not read alike).
- `has ax` leaves out `-[UIApplicationAccessibility sendEvent:]`: once XCUI is attached every event is dispatched
  through it, so it marks no accessibility work.
- The frames above `main` (the process's start) carry the last symbol of the app's image
  (`swift_Concurrency_fatalError`): the sampler lists no image for them. They are every stack's root, not a call.
- The edge phases have 4 or 8 occurrences of some tens of samples each: read them to about 0.5 M.
- It reads 27.0's run as well (`cycle` = the rest of UIKit's update cycle, where 26 and later run SwiftUI's update
  outside a display link); there `attrw.py` says more.

## Recomputing the reference tables without the raw frames

    for l in 27p 27f 175; do
      python3 scripts/cost/analyze.py --extract scripts/cost/reference/runs.tsv.gz x $l "T-long:D-long T-short:D-short T-nh:D-nh" \
        | diff - scripts/cost/reference/vv-$l.txt && echo "$l same"
    done

(The same output comes from the raw logs of the verify via `pool.py` + `analyze.py`; the diff is empty.)

## Reading a table

`D-long vs T-long n: 34 pairs [FULL] ...`: pairs = the (batch, rep) pairs where both runs are valid. Rows: `med` / `p95` = median / 95th
percentile of the frame busy times (ms) in the pull and release windows (pooled over the pairs; the sign count k/n is over the
per-run values, one-sided: D > T); `stL` = the start frame (the last row before the first move plus the 3 after it); `slop` = the
first frame after the first move of 10 pt (the "slop row"). `p=` is the one-sided sign-test probability that D is not slower. The
strict rule (T16 / A9 b-prime) passes a cell only when the sign test does not fail (p >= .05) and the pooled median (p95) is at or
below T's. Void runs (load >= 30 at start or end, no markers, host stall, ...) are listed in the `void` field.
About 100 cells are tested in the verify (3 configs x 2 speeds x 4 rows x 5 lanes or so): at p < .05 about 5 would pass by chance,
at p < .01 about 1; the residual is the rows that are repeatedly extreme in the same direction across lanes (slop and start row at n; not in every
lane, and some cells go the other way: the doc's section 1).

## Bisecting later

`-D <sha>` takes any commit whose demo `harness/D.patch` applies to (it needs `ShortContentScreen.swift` with the
`HeaderProbe(header: header)` line, `-ZTronShortNoHeader` and `-ZTronShortScroll` support in the page, and `DemoApp.init`). For a
bisect run the strongest cell only: `run.sh -D <sha> -l 27f:2 -c long` (about 40 min), read the `D-long vs T-long n` `slop` row.
Compare against T in the same batch always; absolute times drift between boots.

## Refreshing the harness

If `git apply --check` fails: make a worktree of the sha, redo the three small edits by hand (see `harness/D.patch`), `git diff` into
the patch file. The overlay files are plain Swift sources; if the demo's helper API changed (`HeaderDemo.argument`), adjust them.
