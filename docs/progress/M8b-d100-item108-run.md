# M8b-d100-item108-run handoff · 2026-12-23 · Fable 5.1 (the M8b-d100-item106 session, branch `claude/d100-item106`)
Status: done — item 108's run against native is complete and answered: FAIL on every lane (27.0 preferred, 27.0 forced = the iOS 15-16 path, 17.5), for every config (`long`, `short`, `nh`) and both drag speeds, in 66 of 72 cells; the six passing cells are the fast drag's medians for `long` and `nh`, whose p95 and start rows fail. Documented in `docs/design/COST-item108.md` §5; reopened as a diagnosis item per the user's ruling of 2026-12-13 (does not block the fold by itself).
Changed:
- `docs/design/COST-item108.md` §5 — the run (date, Mac, commit, command), the verdict, the 18-cell table (pooled medians D vs NT: med / p95 / start row, both speeds, dropped frames), what the tables say (five facts), candidate causes (untested), what was not run (27f batch 1 lost to host load; 27f on one batch; 27p batch 1's foreign crash events and retries; the AX states; the lane wall clocks), the status.
- `scripts/cost/reference/nt-27p.txt`, `nt-27f.txt`, `nt-175.txt` (the three tables), `nt-runs.tsv.gz` (every kept run: `analyze.py` recomputes the tables from it), `nt-run-2026-12-23.log` (the run's progress and the six lanes' status lines).
- `Orchestration.md` — RESUME HERE 2026-12-22/23 (item 108 run done, FAIL, reopened; next = the fold, the user's call), item 108's line, session log; `docs/progress/STATE.md` — row `M8b-d100-item108-run`.
Decisions:
- The verdict is FAIL and stands on the two-batch lanes alone (27p, 175: 30-34 of 34 pairs per cell, p = 0.000); 27f's single batch (17 pairs per cell, 16-17 fail) agrees but does not meet the start row's two-batch form — recorded, not re-run tonight (about 50 min; the user did not ask for more than the one command).
- No diagnosis, bisection or profiling here (the user's ruling of 2026-12-13: a failure is documented and reopened later with a more capable model). The design doc lists the candidate causes as candidates only and ties item 107 (D against the tip) and item 108 (D against native) into one diagnosis: the gap is the library's standing per-frame cost on this page, present without the header, not something the D100 chain added.
- The reference tables keep the item 107 names apart (`vv-*`, `proof-*`, `runs.tsv.gz`) from item 108's (`nt-*`): the README's recompute recipe works for either set.
Open:
- Item 108 (reopened): the ZTron page's per-frame main-thread cost is about 2x native at the median of a normal drag, 1.3-2.7x at p95, 3-6x in the start row, with 1.1-1.5 dropped frames per drag on 27.0 (native 0); dearest in the band (`short`); the same without the header. Candidates in the design doc §5.
- 27f batch 1 not run (host load 379-756 from other sessions). `scripts/cost/run.sh -N -l 27f -c long,short,nh` completes the start row's two-batch form on 27f.
Next:
1. The fold of `claude/cool-stonebraker-0015c9` (ef9bf89) onto `claude/d100-item106` (a fast-forward: this branch descends from it) is the user's call; nothing is pushed.
2. Item 108's diagnosis (with item 107's) in a later session: profile one `short` n drag and one `long` n start row on 27.0 against the native page (`scripts/cost/run.sh -N -l 27p -c short,long --keep` keeps the scratch worktree and apps), then bisect the drag path's per-frame work.
3. Still open after the fold: items 78, 80, 83 (c) / 122, 109, 124, 126-127.
Tests: `scripts/cost/run.sh -N -l 27p:2,27f:2,175:2 -c long,short,nh` → rc 0 after 5 h 53 min (build D 23 s; lanes 92 / 51 / 22 (lost) / 79 / 30 / 30 min); 1020 runs kept over five batches (27p 408, 27f 204, 175 408), tables in `scripts/cost/reference/nt-*.txt`. No library or test code changed in this step.
Usage: not measured.
