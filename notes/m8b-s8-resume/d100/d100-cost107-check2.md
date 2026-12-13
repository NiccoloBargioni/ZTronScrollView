# d100-cost107-check2 (second check of 5aaf371): go

1. Scope: git diff --name-only c573c1b..5aaf371 lists only Orchestration.md, docs/, scripts/cost/. Nothing under Sources/Packages/Tests/Demo. Package.swift has no scripts/ path. No machine path in scripts/cost (grep /private/tmp, /Users/, session ids: none; ${TMPDIR:-/tmp} only). reference/ 264 KB. bash -n and py ast ok.
2. Analysis: pool.py + analyze.py on the verify's raw logs (27p1+27p2, 27f1+27f2, 175a): empty diff against reference/vv-27p/27f/175.txt (and the verify's own vv-27f). --extract from runs.tsv.gz: empty diff, 3 lanes. Hand recompute (own script, runs.tsv.gz, 27f long n slop, last-try, void '-'): 34 pairs, k=27, p=0.00041 (table 27/34 p=0.000).
3. Run: scripts/cost/run.sh -D c573c1b -l 27f:1 -r 4 -c long (smoke size, run.sh unchanged since af86d08). Worked as documented: builds 15 s each, device boot, 240 s settle, 16 runs, 12 kept, 3 pairs per cell, table printed and written, worktrees/DerivedData/device/lock cleaned. 3 pairs: slop n 2/3 (1.70 vs 1.70), too few to say anything.
4. Doc: all numbers in COST-item107.md sections 1 and 7 and Orchestration item 107 match vv-*.txt and proof-*.txt. Method, exclusions, not-run, ruling ok; no cause claimed. F1 (wall clock) fixed: 11 s/drag, ~30 min/batch matches proof batches (30, 32, 25 min).
Non-blocking:
- Doc s7 says run 12:49 to 14:29 and smoke 12:48-12:56; PROGRESS says smoke 12:48:43-12:59:44 and proof started 12:59:44 (first batch 13:00).
- Doc s6 bisect "about 30 minutes" for -l 27f:2 -c long vs README "about 40 min" (two batches).
- s1 Reading says the same rows repeat in both paths and OSes; the preferred long n start/slop rows are D<T (14/34), listed as n.s. in the same section.
