# d100-cost107-kit (2026-12-13): item 107 documented, kit built and run
Branch claude/d100-cost107-kit (from c573c1b), commits 873d4d8 (kit), 5e00ab9 (smoke + doc draft), af86d08 (proof, docs). Kit: scripts/cost/; doc: docs/design/COST-item107.md; handoff docs/progress/M8b-d100-cost107-kit.md.
Reproduction check (empty diffs): pool.py + analyze.py on s13/out/c raw logs (27p1+27p2, 27f1+27f2, 175a) vs vv-27p/27f/175.txt; analyze.py --extract reference/runs.tsv.gz vs the same tables.
Smoke: run.sh -l 27p -r 4 -c long --settle 60: 16 runs, 12 kept, ok. Proof: run.sh -D c573c1b -l 27f:2,175:1 -c long,nh (12:49-14:29): forced long n slop 1.75 vs 1.77, 17/33, p .50 (NOT reproduced); forced long n p95 5.27 vs 5.00, 22/33, p .040; 17.5 nh n start/slop 13/17 p .025; 17.5 medians not reproduced. Loads in drags up to 28.2 (forced), batch start/end 2-15. Tables in scripts/cost/reference/proof-2026-12-13-*.txt.
T-side -ZTronShortNoHeader switch reconstructed (harness/T.patch).
