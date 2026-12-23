# M8b-d100-item108-kit handoff · 2026-12-22 · Fable 5.1 (the M8b-d100-item106 session, branch `claude/d100-item106`)
Status: partial (superseded 2026-12-23 by `M8b-d100-item108-run.md`: the run is done, FAIL on every lane) — the native-comparison kit is built and smoke-tested (the pipeline end to end on 27.0: one build, one batch, 16 runs, 8 kept, D vs NT tables for every cell, no voids); item 108's run against native is NOT done: it needs about 3 h of an idle Mac (1-min load below 30) and the user's go.
Changed:
- `scripts/cost/run.sh` — `-N`: the reference is NT (the D app's own native page) instead of T: `configs/cfg-nt.txt`, pairs `NT-<cfg>:D-<cfg>`, one worktree / build / installed app (`SIDES`, `REF`, `CFGSRC`, `BIDS`, `APPSIDES`); the usage text no longer prints four code lines (sed range 2-12 → 2-8).
- `scripts/cost/lane.sh` — installs `${APPSIDES:-D T}`.
- `scripts/cost/configs/cfg-nt.txt` (new) — `D-long` / `NT-long` / `D-short` / `NT-short` / `D-nh` / `NT-nh`, all on the D bundle.
- `scripts/cost/harness/D.patch` — the native page (`ShortNativeScrollScreen`) drops its 240 pt header view under `-ZTronShortNoHeader 1` (scratch worktrees only, as every harness edit).
- `scripts/cost/README.md` — "Item 108: the same run against native (`-N`)".
- `docs/design/COST-item108.md` (new) — what is compared and the known differences, the method, the pass rule (at or below native; the start row on two independent batches), the command, how to read a table, results (empty until the run).
Decisions:
- No port of cost6-E's `CostNative` screen (the item's wording): that screen is the seam lab's magnifying header, D76's scenario, not the D100 page; the current demo already has T16's baseline b (`-ZTronShortHost nativeScroll`), the matched native page of the short-content rows, so the kit measures against it. Baseline a (the large-title `List`) is left out: C2's rows compare a `ScrollView` scroll, and the List's transient collapse would add UIKit's own bar work to the reference.
- The D100 page keeps its chrome (as T16 and item 107 ran it); its shorter viewport, the refresher and the centre anchor are listed in the design doc as part of what is measured, not as noise.
- `-N` is an option of the one entry point, not a second kit: the gate, the lock, the device per batch, the rotation, the pooling and `analyze.py` are shared, so item 107's and item 108's tables read the same way.
Open:
- The run itself (design doc section 3): `scripts/cost/run.sh -N -l 27p:2,27f:2,175:2 -c long,short,nh`, about 3 h, idle Mac. The smoke's single pairs (no significance) put D above NT in most cells (27p long n: stL 3.98 vs 1.53 ms, med 1.20 vs 0.73; nh f med the other way): consistent with C2 being pre-existing (item 60; the candidate was measured against the tip in item 107), to be decided by the full run.
- The smoke's status file recorded a 1-min load of 332 at the lock (another session's work on this Mac at 22:41); the drags saw 6-10 and none was voided. The full run needs the machine to itself.
Next:
1. Run the command when the Mac is idle; copy the tables to `scripts/cost/reference/nt-<lane>.txt` and the run's `runs.tsv` into `reference/`; fill section 5 of the design doc and Orchestration item 108.
2. A failure: document it (cells, sizes, p, candidate causes, what was not run) and reopen later (user ruling 2026-12-13); it does not block the fold by itself.
3. Then the fold of `claude/cool-stonebraker-0015c9` onto this branch (a fast-forward) is the user's call.
Tests: `scripts/cost/run.sh -N -l 27p -r 2 -c long,nh --settle 20 --keep` → build D 20 s, lane 9 min, rc 0, 16 runs (8 kept), tables for D-long / NT-long and D-nh / NT-nh at n and f; no unit, hosted or UI suite touched (the kit is not compiled into anything).
Usage: not measured.
