# M8b-d100-cost107-kit handoff · 2026-12-13 · Sonnet 5.5 workflow subagent
Status: done. Item 107 is documented, the diagnosis is deferred by the user's ruling (2026-12-13); no library, test or demo file changed.
Changed:
- `scripts/cost/` (new) — the A/B frame-timing kit: `run.sh` (entry), `lane.sh`, `lib.sh`, `build-app.sh`, `analyze.py` (T16's `d100vv.py`, statistics unchanged, plus `--dump` / `--extract`), `pool.py`, `mdtable.py`, `configs/cfg-i7.txt`, `harness/` (D.patch, T.patch, the overlay `D100CostMeter.swift` / `ShortCostUITests.swift`, the deterministic instruments), `reference/` (the verify's three tables, `runs.tsv.gz` = the per-run values of the verify and the proof run, `proof-2026-12-13-*.txt`; 276 KB), `README.md`.
- `docs/design/COST-item107.md` (new) — the residual, the method, what was excluded, not run, untested candidate causes, the kit, the proof run.
- `Orchestration.md` item 107 + RESUME HERE bullet + session-log row, `docs/progress/STATE.md`, `docs/progress/M8b-d100-r4.md` Next.
Decisions:
- One device boot per batch, one `lane.sh` per batch, batches pooled by `pool.py` (the verify's way) — keeps the verify's statistics and lets `analyze.py` reproduce its tables exactly.
- The harness lives in the kit and is copied into scratch worktrees at run time: the Demo project's synchronized groups would compile any .swift under Demo/.
- T's `-ZTronShortNoHeader` switch is a reconstruction (the verify's T edit was not saved): same behaviour as D's e714233 edit, written as `view = view.withScalingHeader(...)` inside an `if`.
- One DerivedData per side; the UI tests run from D's worktree and reuse D's DerivedData.
Open:
- The proof run did NOT reproduce the forced long n slop row (17/33, p .50; verify 27/34, p < .001). The residual is unconfirmed at the verify's size; the diagnosis starts with a larger sample.
- Not run / the kit cannot: C2 against native (item 108), Release builds, real iOS 15/16 devices or runtimes (the forced path on 27.0 stands in), profiling, bisecting, another Mac's runtimes (the lane presets name iOS-27-0 / iPhone-18-Pro and iOS-17-5 / iPhone-15-Pro; `COST_RUNTIME` / `COST_DEVTYPE` override them).
Next: 1. the user rules on item 108 and D114; 2. a later model diagnoses item 107 with `scripts/cost/run.sh -l 27f:4 -c long` as the first instrument; 3. fold only after items 106-108 are settled.
Tests: kit checks: `bash -n` on the shell files, `python3 -m py_compile` on the Python files, `analyze.py` reproduces `reference/vv-27p.txt`, `vv-27f.txt`, `vv-175.txt` with an empty diff from the verify's raw logs (via `pool.py`) and from `reference/runs.tsv.gz`; `git apply --check` of D.patch on c573c1b and T.patch on ef9bf89 ok. Smoke run (27.0 preferred, 1 batch, 4 reps, long): ok, 16 runs. Proof run: `scripts/cost/run.sh -D c573c1b -l 27f:2,175:1 -c long,nh` 2026-12-13 12:59-14:29, three batches (144 / 147 / 144 runs), no batch voided; tables in `scripts/cost/reference/proof-2026-12-13-*.txt`.
Usage: weekly (all models) 25 % → 32 % for the whole kit run (4 Sonnet 5.5 agents, about 440 k tokens) and the orchestrator's pass.

Fix pass (d100-cost107-fix): doc section 6 wall clock corrected to about 11 s per drag, about 30 min per batch (long + nh, 18 reps); section 7 now says three cells each lost one pair (load 32-34). Docs only; kit scripts unchanged, so no smoke run or reproduction re-run was needed.

Orchestrator pass (Opus 5.5, 2026-12-13): check2 (go at 5aaf371) left three doc notes, fixed here, plus one more: the doc now lists the six cells where D is significantly cheaper than T (27.0 forced no-header f median -13 %, D > T in 4/34; forced short f and no-header n medians; 27.0 preferred short f start row and p95; one cell in the proof run); the reading no longer says the D > T sign holds in every lane (27.0 preferred long n start and slop rows 14/34); the bisect run is about 40 minutes; the proof run's times are 12:59-14:29, after the smoke run (12:48-12:59). The README's line on the residual matches. `claude/m8b-integ-7` was fast-forwarded to this branch (docs and `scripts/cost/` only). Nothing is pushed or merged.
