# d100-cost107-check (adversarial check of af86d08, branch claude/d100-cost107-kit)

Verdict: GO = false by the strict definition only because of one doc timing claim (must-fix, minor); the kit runs as documented, the
analysis reproduces exactly, scope is clean.

1. Scope: git diff --name-only c573c1b af86d08 lists Orchestration.md, docs/design/COST-item107.md, docs/progress/{M8b-d100-cost107-kit,M8b-d100-r4,STATE}.md
   and scripts/cost/ only; nothing under Sources/ Packages/ Tests/ Demo/. Package.swift does not name scripts/; the Demo pbxproj synchronized groups
   cover Demo/ folders only. grep for /private/tmp, /Users/, /var/folders, session ids in scripts/cost (runs.tsv.gz decompressed included),
   the doc and the handoff: none. scripts/cost = 352 KB, reference/ 264 KB (< 1 MB).
2. Analysis: pool.py + analyze.py on copies of s13/out/c raw logs (pools 27p1+27p2, 27f1+27f2, 175a): diff against reference/vv-27p, vv-27f, vv-175
   EMPTY (also identical to s13's own vv-*.txt); analyze.py --extract on reference/runs.tsv.gz: EMPTY x3. Own recompute (last try per
   cfg/speed/batch/rep, void '-', slop column) of 27f D-long vs T-long n: 34 pairs, k = 27, one-sided binomial p = 0.00041, medians 1.8595 vs 1.6735.
3. Run (README literally): scripts/cost/run.sh -D c573c1b -l 27f:1 -c long -o <scratch>, from a fresh worktree. Builds 15 s each, boot 14:32:30,
   RC 0 at 14:49:32 (72 runs, 17.5 min incl. 4 min settle), no void, maxload 9.7/10.2; worktrees, DerivedData, device, lock all cleaned (0 left).
   Table (one batch, 17 pairs):
   lane 27f: 68 runs kept
   AX states seen: [('start=3', 'end=70', 'vo=0')]
   D-long vs T-long n: 17 pairs [FULL] maxload 9.7 void - drops 20 vs 21
      med  12/17 p=0.072 0.98 vs 0.96 (+2 %) FAIL
      p95  13/17 p=0.025 5.37 vs 5.14 (+4 %) FAIL
      stL   7/17 p=0.834 med 4.33 vs 4.34 p95 5.58 vs 5.32 FAIL
      slop  9/17 p=0.500 med 1.76 vs 1.73 p95 2.81 vs 2.50 FAIL
   D-long vs T-long f: 17 pairs [FULL] maxload 10.2 void - drops 22 vs 21
      med   6/17 p=0.928 1.30 vs 1.43 (-9 %) PASS
      p95   9/17 p=0.500 5.73 vs 5.45 (+5 %) FAIL
      stL  10/17 p=0.315 med 7.01 vs 7.05 p95 8.44 vs 9.12 PASS
      slop 13/17 p=0.025 med 1.94 vs 1.79 p95 5.33 vs 5.43 FAIL

   Reading: forced long n slop row 9/17 p .50 (1.76 vs 1.73) = not reproduced, as in the builder's proof run; forced long n p95 13/17 p .025 (+4 %),
   again D > T by 4-5 % (verify 22/34 .061; proof 22/33 .040); f slop 13/17 p .025 (chance level among 8 cells). One batch: no verdict.
   Not run: nh config (T's reconstructed -ZTronShortNoHeader switch only compiled, not exercised), 27p, 175.
4. Doc: all cells of sections 1 and 7 of COST-item107.md and of the Orchestration item 107 text match vv-27p/27f/175 and proof-2026-12-13-27f/175
   (checked cell by cell); the A2 byte-identical (8/8 + 8/8), 39 counters, track() 0-3 us, +24..39 us retraction claims match integ7-verify.md / cost78-check
   notes; method, exclusions, not-run, untested candidates, ruling are stated correctly; no cause is claimed.
   Findings:
   - MUST-FIX (minor): doc section 6 "about 19 s per drag, about 55 min per batch of 18 reps with long + nh" contradicts the README (144 drags in 24-30 min),
     the doc's own section 7 (27f1 13:00-13:30, 144 runs) and this check (72 runs in 17.5 min with settle: ~11 s per drag). Correct to about 11 s and 30 min.
   - should-fix: section 7 "one pair voided at load 33": the table shows three different cells each lost one pair (long n rep 14 load 33, nh n rep 12 load 34,
     long f rep 14 load 32), i.e. 3 pairs voided in different cells.
   - note: doc section 6 "-l 27f:2 -c long about 30 minutes" per candidate vs README "about 40 min" (this check: 2 batches ~ 37 min).
   - note: the verify's tables came from V = 3ac6395, the doc says D = c573c1b (same tree per the task); not checkable here beyond tree equality claim.
