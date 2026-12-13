# d100-cost78 (item 78), result: no cause found, library unchanged

Code: 59fe225 (D, uncut + harness) vs the tip ef9bf89 (T + harness), 27.0 Debug, long content (30 rows) and short (2 rows), .bounce header.
Batches pooled (all one app build, c78g/apps D.app/T.app, T in every batch): 27p reps 0-17 (first Mac run of 12-12, UI lock) + 27p reps 18-35 (this run, 17:25-18:03); 27f reps 0-17 and 18-35 (the earlier run). Built 14:15-14:17 from 59fe225 Sources (restored 14:14:38).
Not run: no-header config (cfg has .bounce only), 17.5 Debug, 27.0 Release, forced short batch beyond the above, hosted suites (library unchanged).

## Pooled paired results (D vs T, 35 pairs each, one-sided sign test)
| lane/row | med | p95 | start row (stL) med |
| 27p n long | +17 % (18/35, p .50) | +1 % (p .37) | 4.62 vs 4.25 ms (20/35, p .25) |
| 27p f long | -2 % | +2 % (p .75) | 4.69 vs 4.52 (p .37) |
| 27p n short (item 68) | +11 % (p .25) | +1 % (p .25) | 3.95 vs 3.85 (p .25) |
| 27p f short (item 68) | +3 % | +4 % (22/35, p .088) | 4.12 vs 4.12 |
| 27f n long | +12 % (p .50) | +0 % (p .63) | 4.34 vs 4.17 (23/35, p .045) |
| 27f f long | -14 % | +4 % (p .99) | 7.44 vs 7.46 |
| 27f n short | -11 % | +1 % | 3.88 vs 3.71 (p .20) |
| 27f f short | -2 % | +1 % | 6.94 vs 6.86 |
Only one row below p .05 (27f n start row, +0.17 ms). The earlier +9 % forced n p95 and +0.15 ms preferred start row of item 69 are not reproduced at 59fe225 (p95 +0 %, preferred start row p .25). The follow-ups did not move the residual measurably.
Item 68 cost (short content, .bounce): no row significant; the largest is f p95 +4 % (p .088).

## Instruments
(a) Counters (CostCountScratchTests, scripted 300-frame drag, no header and .bounce, both paths): every library body/effect counter identical D vs T (chromeLeaf.body, transformHost.body, header.frame, transform.fast/effect, didScroll; content bodies 0).
(b) Thread CPU per frame (CostCpuScratchTests, CLOCK_THREAD_CPUTIME_ID, 5 interleaved rounds of T/cut/U): earlier reads showed track() +24..39 us with a .bounce header in D (cause candidate: beginIntervention's storage.snapshot() copy for the D100 latch check; candidate cut storage.holdsLiftLatch Bool). In the interleaved 3-way (medians of 5): track med 76/76/78 us (cut/U/T, preferred bounce), 102/93/108 (forced bounce); frame CPU med 1.2-1.3 ms equal within the load noise (loads 5-93). The candidate is worth at most tens of us per frame (<1 % of a 4-5 ms frame) and is not separable from noise.
Two independent instruments (counters, CPU) and the pooled timing find no cause; per the stop rule nothing was cut. Residual: median deltas range -14..+17 % with sign tests 0.25-0.99 at 35 pairs; the one p<.05 row is +0.17 ms (about 4 %) on one start row. Item 80 (micro bench on T): not run.
