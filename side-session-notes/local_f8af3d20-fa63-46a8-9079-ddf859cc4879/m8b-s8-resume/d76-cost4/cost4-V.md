# cost4-V: independent skeptic of round 4 (cost4-T, cost4-A, cost4-E), 2026-11-09

Verdict: **partly**. Nothing in round 4 closes A9 (b') on any lane. Confirmed: T's 17.5 seam fix, A's ~8 ms cold-appear
cut on 27.0 p, E's (a) / (c) / (e), E's 17.5 Debug fast-f. Refuted: T's 27.0 M C2 pass, T's "D11 cut gives r0 < NT",
A's "no behaviour change" (hosted regression), E's 27.0 p fast-f pass, E's 17.5 fast-M pass, E's "only privwarm needs a
rule delta" (it also writes `bounds`).

## 0. Builds, lanes, harness

- HT4 = branch tip fa4278b + cost4-T.patch (07229fd) + cost4-A.patch (8677faf). Only conflict: Demo DemoApp.swift screen
  switch (T adds `costnative`, A adds `applab`): both cases kept, T's `CostScreenDelay` wrapper kept. CostLab.swift
  byte-identical in both. Library hunks applied clean. Apps .hd (Debug) / .hr (Release).
- T-only = fa4278b + cost4-T.patch (07229fd), app .td. HT4-d = HT4 + T's proposed D11 cut (`.disabled` on isDragging
  only, content + header; measurement variant 7c27f67, not to fold), app .hdd. Clean tip with harness: fa4278b + HT4's
  Demo dir, app .t0d.
- E = 72ca7fc + cost4-E.patch (c455eb6) + T's ContentHitGate ported (5e9d0f4: `.modifier(ContentHitGate(blocked:))` after
  CompletionObserver, ContentInteractionGate keeps `.disabled` only; HeaderHitGate already on that line). Apps .ed / .er.
  Configs as cost4-E: off, offK (+KF), E (ALL + KF + P2 + E3 + `-ZTronE4 fast,restskip,tickcache,bridgewarm,privwarm`).
  T's other residual cut (D11 `.disabled` narrowing) NOT ported: it is a semantic change (see 3).
- Port of T's cuts onto E: only ContentHitGate applies (E has no cost4-T Demo / CostLab changes; those are harness).
- Simulators s4v-27 (iPhone 18 Pro, 27.0), s4v-175 (iPhone 15 Pro, 17.5), one booted at a time, light, AX 0.
- Harness: vv4.py (rows de-duplicated by stamp, verdict per speed only, voids with reason, stLc beside stL); meter lead
  0.6 s (n, f) / 3.3 s (L, M) so the meter starts >= 0.3 s before every pull (fixes T's L/M lead voids); bundle id on
  every launch; no diagnostics collection on hosted runs; ABAB rotated; cost lock per batch; every run 1-min load < 30
  (retaken otherwise).
- Data: out/<TAG> under the scratch root, copied as cost4-V-data.tgz in this folder.

## 1. A9 (b') per lane (16 reps unless noted; stL = start frame, pooled med / p95; "pairs" = runs above the reference)

C2 row = engine-off path vs NT. HT4 (F) on the tip line; off on the E line.
| lane | C2 F vs NT (n / f / L / M) | C2 off (E app) vs NT | verdict |
|---|---|---|---|
| 27.0 p D (C27pD) | 4.62/4.56 p95 6.80/5.79 (10/16); 5.66/4.65 (12/16 p .038); 5.01/4.26 (13/16 p .011); 5.05/4.58 p95 7.91/5.88 | FAIL x4 (L 14/16 p .002) | FAIL x4 |
| 27.0 p R (T27pR) | 4.68/4.44 p95 6.72/5.71; 4.73/4.51 p95 7.82/5.12; 5.47/4.54 (p95 54.9: 2 host drops, unvoided); 5.50/5.53 p95 8.38/6.46 | FAIL n, L; f p95; M p95 | FAIL x4 |
| 17.5 D (T175D) | 5.97/7.14; 4.56/7.94; 5.38/7.72; 5.73/7.34 (2-4/16) | PASS x4 | PASS x4 |
| 17.5 R (T175R, measured to 8) | 5.14/4.80 (6/8); p95 7.13/5.53; p95 5.89/5.87; p95 6.07/5.89 | FAIL n f L, M PASS | FAIL x4 |
| 27.0 f D (T27fD) | unmeasured: stopped at 1 rep (host load 160-670 from 12:02, timebox) | unmeasured | - |

Pulled frames (median, normal p95, fast p95) of F / off vs NT: PASS on every lane and speed (med 1.2-1.6 vs 3.7-4.5).

Engine (E app):
| lane | E vs NT med (n f L M) | normal p95 n / L | fast p95 f / M | start row vs offK (deciding) | vs off (reported) |
|---|---|---|---|---|---|
| 27.0 p D | PASS x4 (3.76-3.94 vs 3.94-4.21) | 5.46/5.79, 5.39/5.71 PASS | 6.04/5.67 FAIL (8/16); 5.90/5.83 FAIL | n FAIL 4.77/4.49; f FAIL p95 7.14/6.58; L PASS; M PASS on stL (offK p95 41.5 = unvoided host hitch), stLc FAIL | n FAIL, f PASS, L FAIL, M FAIL |
| 27.0 p R | PASS x4 (3.74-3.89 vs 3.87-4.26) | 5.40/5.71, 5.40/5.85 PASS | 6.20/5.82 FAIL (11/16); 5.93/5.92 FAIL | n FAIL (15 reps: 1 void no row); f PASS; L FAIL 6.07/5.70; M FAIL 5.92/5.41 | n PASS, f FAIL, L FAIL, M FAIL |
| 17.5 D | PASS x4 | 5.63/5.88, 5.59/5.85 PASS | 6.23/6.28 PASS; 6.81/6.45 FAIL (12/16 p .038) | FAIL x4 (n 5.44/4.99; f p95 7.66/7.29; L p95 8.15/7.69; M 6.15/4.61) | n FAIL, f PASS, L PASS, M FAIL |
| 17.5 R (8) | PASS x4 | 5.45/5.75, 5.45/5.79 PASS | 6.18/5.78 FAIL; 6.11/6.07 FAIL | f PASS; n, L, M FAIL | f PASS; n, L, M FAIL |

A9 (a) (27.0 p D, GapCCost): visit + writes per pulled frame med 0.11-0.18 ms, p95 0.28-0.39, max 0.33-0.80, first
0.19-0.43: PASS. (c) dropped frames (dt > 25 ms) E vs off over 64 pulls per lane: 27.0 p D 1 vs 0 (E n-2: busy 16.5 at
cpu 4.1, host), 27.0 p R 0 vs 0, 17.5 D 0 vs 0: PASS. (d) UNMEASURABLE on E: the fast / tickcache GAPC records carry
bytes=0 (vstores.py: no applies). (e) footprint 6 s after release E 19.27 / 19.50 vs off 18.53 / 18.56 vs N25 21.11 /
21.17 MB: PASS (held at 2.5 s: E 22.91 / 27.05 vs N25 22.85 / 22.74, reported).

Appear (cold max in [mark - 20 ms, + 500 ms], 8 reps):
| lane | applab zt (HT4) vs nat | zth vs nath | HT4 vs clean tip (A's cuts) | seam lab E vs off / offK |
|---|---|---|---|---|
| 27.0 p D | 66.8/39.7 FAIL; sheet 46.4/44.8 FAIL (p95) | 76.6/38.5 FAIL; sheet 52.2/51.0 FAIL | zt 66.8/73.6 (3/8), zth 76.6/84.6 (1/8): lower | not run on D |
| 27.0 p R | 63.6/39.3 FAIL; sheet 54.3/49.2 FAIL (7) | 76.0/38.7 FAIL; sheet 56.8/50.2 FAIL | not run (no R clean-tip app) | 90.5/88.3 p95 128/96.5 FAIL; 90.5/90.4 p95 128/102 FAIL |
| 17.5 D | 49.9/30.0 FAIL; sheet 48.2/27.4 FAIL | 57.6/36.4 FAIL; sheet 51.9/28.3 FAIL | cold zt 49.9/51.1 (3/8), zth 57.6/58.1 p95 75.2/62.5; sheet zt 48.2/40.3: no gain | 60.5/60.3 p95 66.8/62.1 FAIL; 60.5/59.2 FAIL |

## 2. Claims

cost4-T
- T1 ContentHitGate fixes HeaderFittingContentTests.aPinch...KeepsTheSeam on 17.5: CONFIRMED (HT4, 17.5, suite 26/26).
- T2 C2 M passes on 27.0 p D: REFUTED (C27pD M 10/16, p95 7.91 vs 5.88; T27pR M p95 8.38 vs 6.46).
- T3 C2 fails n / f / L on 27.0 p: CONFIRMED (D and R). 17.5 D passes: CONFIRMED. New: 17.5 R fails (8 reps).
- T4 the `.disabled`-on-isDragging cut brings r0 to ~3.6-3.8 < NT: REFUTED (D27pD, 8 reps: r0 4.2-4.9, stL still FAIL x4
  vs NT, p95 6.5-7.3 vs 5.9-6.3). The direction is real (lower than F at n / f / L, 6/8 runs), the parity claim is not.
- T5 the residual is the two `.disabled` flips in the pull's first frame: CONFIRMED as a share (D27pD), not as the whole.
- Row profile (27.0 p D): F r0 4.6-5.7 / r1 0.7 / r2 1.5; NT r0 2.9-3.4 / r2 4.2-4.5. F's r0 per run spans 0.7-9.2 ms and
  its median shifted 1-2 ms between batches (C27pD vs D27pD): a single 16-rep batch is near its resolution.

cost4-A
- A1 cuts take ~9 ms off the cold appear frame (27.0 p D): CONFIRMED on 27.0 p D (-6.8 / -8.0 ms, p95 -8 / -12).
  NOT reproduced on 17.5 D (-1.2 / -0.5 ms, n.s.; sheet zt +7.9 ms median). 27.0 R / f base not measured.
- A2 cold appear still fails vs native everywhere: CONFIRMED (27.0 p D / R, 17.5 D; 1.6-2x native).
- A3 no behaviour change: REFUTED. RefreshIndicatorTests.reachEdgeTwinsRegisterWatchersAndUpdateInPlace fails alone on
  HT4 (27.0, both paths: reachEdgeWatchers empty), passes on the clean tip and on T-only. Cause (code read): cut3 moved
  RefreshOverlay.front()'s `.onAppear { pan.refresh = ...; announce; holder.apply(); holder.syncReach(state:) }` onto
  RefreshHostSlot, whose body is empty without specs, so the onAppear never fires and reach-edge watchers never register
  (and `pan.refresh` is never set on a container without a refresher). T-only passes the test (27.0).
- A4 0 px at rest vs base + S4: CONFIRMED (27.0 p D, 13 screens 0 px; content.body = 1 on 6 launches; header.builder HT4
  1/1/1 vs tip 2/1/2: A's "3 once" not seen in 3 launches).
- A5 order probe kept on 27.0 / 17.5: UNMEASURED by me.

cost4-E
- E1 regression rows unchanged on E: CONFIRMED on 27.0 p D (E + port, K = C3): A1 12 sizes 0 px, checkers 0 off x6; A2 0 px
  x5 / x5; A4 1/1/1 every row; A5 one look; A6 0 px x6; A7 0 off incl. canvastick (rb frames 236, rb-off 0); A8 hops 2
  holds 0 x3; steps 60 / 120 Hz 0 off, 0 deferrals. 17.5 / 27.0 f not re-run.
- E2 fast-pull p95 passes vs NT on 27.0 p f: REFUTED (D 6.04/5.67, R 6.20/5.82).
- E3 17.5 fast p95 passes at every speed: REFUTED for M (D 6.81/6.45, 12/16 p .038); f CONFIRMED on D, fails on R (8).
- E4 start row vs off / offK not met: CONFIRMED (fails on every lane; 27.0 p D L / M pass vs offK only).
- E5 appear increment E vs off fails: CONFIRMED (27.0 p R +2.2 med, p95 +31.5; 17.5 D +0.2, p95 +4.7).
- E6 (a) and (e) pass: CONFIRMED. (d): UNMEASURABLE (bytes=0 on fast / tickcache records).
- E7 only privwarm needs a §5 delta: REFUTED. privwarm (HeaderRasterDensity.swift ~232-253) also assigns
  `l.bounds = CGRect(x: 0, y: 0, width: 10, height: 10)` on its private layer: not in E's proposed text, and §5.3's
  scope-gate assignment allow-list forbids `bounds`. tickcache also calls `rec.view.setNeedsDisplay()` on platform views
  (allowed by the current text).

Combined (HT4 = T + A): T and A do not interact on the C2 row (HT4 vs T-only n.s.: f 5.66 vs 4.83, L 5.01 vs 4.53,
both FAIL vs NT). A acts on the appear frame only; the hosted regression comes from A (T-only passes).

## 3. Regressions
- HT4: reachEdgeTwinsRegisterWatchersAndUpdateInPlace (A cut3), both paths, 27.0. Must be fixed before folding cut3.
- Full 27.0 hosted on HT4 (926 tests, load ~5): 19 issues / 11 known. Besides reachEdge: slideBehind parallax
  (passes alone: order/load dependent, as on the tip's handoff), aRuntimeOverflow (pre-existing), aReset (pre-existing).
- None on A2 / S4 (27.0 p D).

## 4. Not measured (locks / timebox)
HeaderUITests 20/20, A3 seam rows, 17.5 XCUI flicks (UI lock held by UIKITPAN-s4 all session, seam lock by recheck1
since 03:00), A's order probe, hosted 17.5 / 27.0 f full suites on HT4, 27.0 f appear, E rows on 17.5 / 27.0 f.

## 5. Fold recipe, rule text, criteria, M1 lane, pre-existing, risks
Written as section 16 of d76-magnified.md (16.5-16.10); not repeated here.

## 6. Hygiene
- Incident (mine, 09:11): killing chain2 in its sleep orphaned lane.sh / plane.sh, which took the cost lock for 1-2 runs;
  killed, their pid-checked trap released the lock, partial out/T27pR deleted and re-run from scratch.
- chain4 replaced by chain5 at 10:13 (timebox order); chain5 stopped at 12:32 (27fD at 1 rep under host load 160-670).
- Locks: none of mine left. Simulators s4v-27 / s4v-175 deleted at the end; scratch worktrees removed and pruned.
