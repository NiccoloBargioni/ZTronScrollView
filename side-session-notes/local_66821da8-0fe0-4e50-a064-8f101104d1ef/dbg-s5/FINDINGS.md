# DBG-s5 — vertical drag on a wheel picker inside a ZTronScrollView (hand-over notes, 2026-10-21)

Result and numbers live in the repo, branch `claude/sharp-banach-dadf23`: `docs/progress/DBG-s5.md` (handoff), Orchestration D40 + open item 12, SPEC S12 (wheel bullet), `docs/design/M3-pan.md` §8.
This folder only holds what does not belong in the repo: the lane scripts, the throwaway probes, the run log.

One paragraph: a plain `.gesture` pan lets the wheel's UIKit recognizer win the drag (content y 50 -> 0 on 26.5 / 27.0); the pan must stay `.simultaneousGesture` for arbiter participants and for
views that hold a `ZTronScrollView` (latch), and the armed observer must sit INSIDE the pan's `.gesture` (beside it a catch + drag is never delivered: found by `RefreshUITests.testLoadMore…`).
Default `.adaptive` from iOS 26 only: on 18.5 `.gesture` would stop a ZTron view from sharing a drag with a native `ScrollView` around it. Not measured: 15-16 (no runtime on this Mac), 26.0 (clone hung), iOS 28.

Files:
- `lane.sh` one demo-UI lane on a private clone (`PAN=<mode>` -> `TEST_RUNNER_ZS_PAN_MODE`, `ITERS=n`, `WT=<tree>`; edit the hard-coded scratchpad path). `matrix.sh` preferred + forced of one OS in parallel (`DDP`/`DDF` derived-data names). `unit.sh` the unit suite on a clone.
  `sync-wt.sh` moves the experiment tree to a commit and re-applies the throwaway test patches (every UI test class reads `ZS_PAN_MODE` through `ZZPanMode.swift`).
- Probes (copy into `Demo/ZTronScrollViewDemoUITests/`, not committed): `ZZModeProbeUITests` (wheel per attach mode), `ZZLoadMoreProbeUITests` (load-more pull with the refresher trace), `ZZFlingProbeUITests` (two flings 1 s apart),
  `ZZCatchDragProbeUITests` (fling, catch, drag on the pan screen with `pan.ev.*` counters: the one that found the starved pan), `ZZMixedProbeUITests` (superseded by the committed `MixedTopologyUITests`).
  Env: `TEST_RUNNER_ZS_PROBE_MODES="simultaneous adaptive"`, `TEST_RUNNER_ZS_PROBE_RUNS=n`.
- `results-all.txt` the run log of the session (every lane; the matrix on the final code is the `h1-` … `h4-` rows).

Host: 8 cores, load 5-1000 from other sessions during the runs; every red was compared with a control run of the other attach (same load, interleaved or in parallel) before being believed.
