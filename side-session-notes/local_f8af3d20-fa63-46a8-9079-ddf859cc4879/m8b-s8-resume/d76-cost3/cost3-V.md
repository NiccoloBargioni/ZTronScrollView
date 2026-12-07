# cost3-V: independent skeptic of cost3-O / cost3-E / cost3-U (D76 cost round 3), 2026-11-08 (running notes; final at the end)

## Builds (own simulators s3v-27 iPhone 18 Pro 27.0, s3v-175 iPhone 15 Pro 17.5; light; AX 0; one booted at a time)
- H  = 7f57020 + cost3-O.patch (library + demo meter) + cost3-U F-head (HeaderUITests test, docs, ContentTransform comment; its
  HeaderHitGate hunks duplicate O's, same placement) + a `cpu=` column in O's meter (CLOCK_THREAD_CPUTIME_ID per row). Scratch commit d5b6623.
- h0 = 7f57020 library + H's demo (the "before"). HT = branch tip 80f5ad9 + H's library hand-mapped (O-library does not apply there) + demo.
  t0 = tip library + demo.
- C3full = 72ca7fc + cost3-E.patch (= cost2-V + E) + cost3-O's warm ported (ContentTransform spare scalar, FrameClock warm tick,
  header leaves (6 + HeaderRasterTick) carry a spare `warm` scalar next to o' instead of the out-of-range share: 72ca7fc has no
  layoutShare); HeaderHitGate is already in cost2-V. E = cost3-E's own Debug/Release app (pre-port), bundle .c3e.
- Configs: NT (H app costnative, texts grown), H, h0, off (C3full, no flags), offK (C3full + KF: the non-engine cost flags
  LazyDebug / NoFade / CostFast), C3 (C3full + ALL + KF + P2 + E3 gate,objckvo), E (E app, same flags), NTc (C3 app costnative).
- Meter: O's GapCBusyMeter (rows unique by stamp) + cpu column; start >= 0.4 s before the pull; start frame stL = last row within
  20 ms before the pull + 3 after; med / p95 include start rows; void: load >= 30, lead < 0.3 s, a row with busy - cpu > 100 ms
  or dt > 100 ms with cpu < dt/2. 16 paired interleaved reps per speed (n 1 s pull at 1 s, f 0.3 s at 1 s, L 1 s at 4 s, M 0.3 s at 4 s).

## 27.0 p Debug, A27pD (16 reps x n f L M, NT H h0 off offK C3 interleaved and rotated, loads <= 30; verdicts: out/A27pD/verdicts.txt)
C2 row (off path, H vs NT; stL med / p95; pairs above):
| speed | H | NT | above | verdict | h0 (before) |
|---|---|---|---|---|---|
| n | 5.24 / 7.71 | 4.42 / 5.28 | 10/15 | FAIL | 12.32, 15/15 |
| f | 4.75 / 7.22 | 4.73 / 10.41 | 9/16 | FAIL (med +0.02) | 12.07, 14/16 |
| L | 5.12 / 9.26 | 4.54 / 6.64 | 12/16 (p .038) | FAIL (sign) | 32/32 pooled |
| M | 4.61 / 12.58 | 4.72 / 8.56 | 8/16 | FAIL (p95) | |
| pooled 1 s | 4.92 / 7.22 | 4.52 / 6.37 | 19/31 | FAIL | 12.32 / 21.0 |
| pooled 4 s | 4.98 / 9.26 | 4.58 / 6.83 | 20/32 | FAIL | 11.38 / 21.8 |
cpu column (stLc) agrees: pooled 1 s 21/31 p .035, 4 s 22/32 p .025 (significant). The cut is real (12 -> 5 ms) but the start
frame stays 0.4-0.6 ms over NT's: O's "f and L PASS" (16 pairs) is not reproduced (f fails on the median by 0.02, L on the sign test).
Engine-off on the C3full app (O warm ported) vs NT: pooled 1 s 17/31 med 4.49 vs 4.52, p95 7.27 vs 6.37 FAIL; 4 s 15/29 4.67 vs 4.59 FAIL.
offK (off + KF) vs NT: 1 s 10/31 med 4.10 vs 4.52, p95 6.74 vs 6.37 FAIL (p95 only); 4 s 15/31 4.15 vs 4.59, p95 6.55 vs 6.83 PASS.
offK vs off: pooled 1 s 11/32, 4 s 12/28, med -0.35 / -0.37 ms: KF's Debug cuts (LazyDebug, NoFade, CostFast) lower the start frame.
Engine start row (C3 vs off; C3 vs offK):
| speed | C3 vs off | C3 vs offK |
|---|---|---|
| n | 8/16 med 4.36 vs 5.14, p95 16.96 vs 7.61 FAIL | 10/16 4.36 vs 4.51, 16.96 vs 7.21 FAIL |
| f | 9/16 4.32 vs 4.28 FAIL (med) | 9/16 4.32 vs 4.22 FAIL |
| L | 5/12 (2 void: host stalls) 5.08 vs 5.39 PASS | 8/14 4.51 vs 4.10 FAIL |
| M | 10/15 (1 void) 4.33 vs 4.19 FAIL | 9/15 4.33 vs 4.30 FAIL |
| pooled 1 s | 17/32 4.35 vs 4.57, p95 7.53 vs 7.27 FAIL | 19/32 4.35 vs 4.22, 7.53 vs 6.74 FAIL |
| pooled 4 s | 15/27 4.59 vs 4.67, p95 7.50 vs 7.42 FAIL | 17/29 4.33 vs 4.15, 7.50 vs 6.55 FAIL |
No sign test is significant; fails are pooled tails / medians within 0.1-0.4 ms (offK) - the engine's first raise sits in rows
2-3 of the window (E's attribution) and is not removed.
Pulled frames (incl. start rows): H vs NT med 1.28-1.47 vs 4.00-4.29, p95 2.15-2.81 vs 5.64-5.86 PASS all. C3 vs NT med PASS all
(3.61-3.97 vs 4.00-4.29); normal p95 n 5.33 vs 5.76 PASS, L 5.25 vs 5.85 PASS; fast p95 f 5.88 vs 5.64 FAIL (6/16, pooled), M 5.84 vs 5.84 PASS.
Drops: C3 n 5 (A) vs off 0 / NT 0; frames busy 13-30 ms with cpu 2-6 ms (host). Re-run A2: C3 0 in 16. Not reproduced.

## A2 (27.0 p Debug, n, 16 reps: C3 E off NT NTc)
C3 (port) vs E (cost3-E's app, no warm) start 4.64 vs 11.99, 1/14 above: the port removes C2 in the engine build.
C3 vs off start 7/15 med 5.01 vs 4.93 FAIL (+0.08). E vs off start 12.34 vs 4.93 FAIL. NTc (C3 app's NT) = NT (4.03 vs 4.07).

## Tip 80f5ad9 (T27pD, 27.0 p Debug, 8 reps: NT HT t0)
t0 (tip as is) stL 9.8-12.5 vs NT 4.2-4.6, 7-8/8 FAIL: C2 is on the branch tip. HT (tip + H mapped) n 4.28 vs 4.54 PASS, f 4.03 vs
4.46 PASS, L 4.47 vs 4.21 FAIL (5/8), M 4.62 vs 4.63 PASS; HT vs t0 0/8 above at every speed; pulled med 1.24 vs 4.0-4.4 PASS.

## Off-path rows H vs h0 (hreg-27p) and engine rows (reg-27p, C3full vs E app, both ALL + KF + P2 + E3)
- A2 (H vs h0): 0 px at rest / 360 pt hold / after release, 2 launches; S4 counters equal (content.body 1, header.builder 2,
  header.content 1) except header.frame +1 for H (the warm's one re-evaluation; O's claim confirmed).
- reg-27p: A1 12/12 0 px, checker x6 0 off; A2 0 px x5 after / x5 rest; A4 1/1/1; A5 4 launches one look, C vs K 0 px; A6 0 px x6,
  0 off; A7 appear / tick / dark / rotate / width / ctick (rb frames 230, rb-off 0) 0 off; steps 60 / 120 Hz 0 off, 0 deferrals;
  A8 lookups hops 2, holds 0 in 3 logs (no misses / refusals lines). (A first run was INVALID: shot.sh defaulted to the H app for
  the C shots; re-run with the bundle fixed.)
- UI: HeaderUITests on H 20/20 incl. testHeaderButtonCatchDuringBounceDoesNotFire (27.0 p, load 116 -> 24).

## Appear (AP27pD, 27.0 p Debug, 12 reps, max frame in [appear - 20 ms, +250 ms], med)
NTs 31.2 | h0 92.1 | H 89.3 (vs h0 3/12 above) | off 92.2 | offK 91.3 | C3 96.2 (vs off 5/12, med +4.0: FAIL pooled med; vs offK 8/12).
Every ZTron config is ~3x NTs (pre-existing, outside C2). O's warm costs nothing measurable at appear (H <= h0).

## A9 (a) / (d) / (e) (X27p, 27.0 p Debug, C3, P25 s 2.5)
(a) visit + writes per pulled frame, first frame included, 5 runs n + 5 runs f: med 0.19-0.26, p95 0.33-0.58, max 0.41-0.97 ms
(first 0.21-0.97) PASS (<= 2 / <= 4). (d) stores / (s^2 x rest) 0.9984-1.0008 PASS. (e) footprint at 6 s (after release):
C3 19.66 / 19.56 MB, off 18.53 / 18.60, N25 22.66 / 22.67: C3 +1.0 MB over off, N25 +4.1: PASS (heap by type not run).

## 27.0 p Release, A27pR (16 reps x n L, NT H off C3, loads <= 16; out/A27pR/verdicts.txt)
| row | n | L |
|---|---|---|
| C2 row H vs NT (stL) | 12/16 p .038, 5.83 / 7.33 vs 4.77 / 5.69 FAIL | 8/16, 5.44 / 8.09 vs 5.07 / 6.37 FAIL |
| C2 row off (C3 app, 72ca7fc + port) vs NT | 6/16, 4.47 / 6.17 vs 4.77 / 5.69 FAIL (p95) | 7/16, 3.94 / 7.00 vs 5.07 / 6.37 FAIL (p95) |
| engine start C3 vs off | 10/16, 5.45 / 6.98 vs 4.47 / 6.17 FAIL | 8/16, 4.26 / 7.93 vs 3.94 / 7.00 FAIL |
| pulled C3 vs NT med / p95 | 3.84 vs 4.21, 5.26 vs 5.75 PASS | 3.87 vs 4.12, 5.31 vs 5.75 PASS |
| pulled H vs NT med / p95 | 1.30 vs 4.21, 1.77 vs 5.75 PASS | 1.28 vs 4.12, 1.75 vs 5.75 PASS |
Start-row profile (median busy per row; r0 = first pulled frame): n NT 3.11 / 0.25 / 4.62 / 3.39; H 5.83 / 0.61 / 1.48 / 0.39;
off 4.47 / 0.59 / 1.65; C3 5.45 / 1.18 / 2.18 / 1.78. H's first pulled frame alone exceeds NT's costliest start row: H (7f57020,
with D75's HeaderLift / LiftTrack types) is worse than the 72ca7fc engine build's off by ~1.4 ms at r0 (14.5 (5) risk, measured).
O's "Release n and L PASS" (12 and 14 pairs) is refuted at 16 pairs.

## 27.0 f (forced fallbacks) Debug, A27fD (8 reps x n f L M; pooled start rows = 16 pairs; loads <= 27)
| row | pooled 1 s (n+f) | pooled 4 s (L+M) |
|---|---|---|
| C2 row H vs NT | 13/16 p .011, 6.76 / 8.49 vs 4.80 / 6.46 FAIL | 9/16, 6.11 / 8.72 vs 5.16 / 7.50 FAIL |
| C2 row off (C3 app) vs NT | 12/16 p .038, 5.34 / 8.57 FAIL | 12/16 p .038, 6.67 / 8.65 FAIL |
| engine start C3 vs off | 7/16, 5.99 / 8.79 vs 5.34 / 8.57 FAIL | 7/16, 5.33 / 12.72 vs 6.67 / 8.65 FAIL (p95) |
Pulled C3 vs NT: med PASS n f L M (2.90-3.92 vs 3.98-4.19); normal p95 n 5.14 vs 5.68, L 5.43 vs 5.59 PASS; fast p95 f 5.79 vs 5.79
(4/8) FAIL (tie, not below), M 5.93 vs 5.77 FAIL. H vs NT pulled med 1.09-1.35, p95 2.04-2.60 PASS. Drops: C3 L 2 (one with a
busy - cpu gap: host) vs off 0, NT 0. Start-row profile n: NT 3.12 / 0.27 / 3.91 / 2.54; H 7.78 / 0.54 / 1.24; off 4.97; C3 6.19 / 1.12 / 2.20.
O's forced FAIL confirmed (O: 5.9-7.0 vs 4.5-4.9; here 5.8-7.8 vs 3.9-5.5).

## 17.5 Debug, A175D (cut at 7 reps x n f L M by the timebox: host load 100-600 stalled it 21:45-22:40; loads <= 27)
| row | pooled 1 s (n+f) | pooled 4 s (L+M) |
|---|---|---|
| C2 row H vs NT | 0/15, 4.87 / 7.61 vs 8.21 / 10.32 PASS | 2/14, 4.84 / 6.45 vs 7.64 / 12.45 PASS |
| C2 row off (C3 app) vs NT | 2/14, 4.77 / 8.33 PASS | 3/14, 4.84 / 6.86 PASS |
| engine start C3 vs off | 8/14, 5.69 / 8.42 vs 4.77 / 8.33 FAIL | 8/14, 5.07 / 6.85 vs 4.84 / 6.86 FAIL (med) |
Per speed engine start: n 6/7 (p .062) 6.48 vs 4.35; f 2/7 5.20 vs 6.03; L 2/7 4.41 vs 5.25 PASS; M 6/7 (p .062) 5.10 vs 4.12.
Profile n (rows r0..r3 med): NT 7.94 / 0.24 / 4.52 / 4.47; H 5.08 / 1.62 / 2.74 / 1.08; off 3.93 / 1.21 / 2.15 / 0.98;
C3 6.48 / 2.31 / 4.49 / 3.33: the engine adds ~2.5 ms at r0 and ~2.3 at r2 (its first raise and first redraws at density, E's
attribution). On 17.5 native's own first change (7.9-8.6 ms) is costlier than ZTron's, so the C2 row passes here.
Pulled C3 vs NT: med n 4.11 vs 4.18, f 4.19 = 4.19, L 3.86 vs 4.20, M 4.12 vs 4.16 PASS (3-4/7 above); normal p95 n 5.70 vs
5.79, L 5.36 vs 5.83 PASS; fast p95 f 6.07 vs 6.16 PASS, M 6.02 vs 5.81 FAIL (4/7). Drops 0 in every config.
H vs NT pulled med 1.25-1.42, p95 2.03-4.38 PASS. h0 not in this batch.

## 17.5 regression rows (reg-175, hreg-175) and hosted unit suites (17.5)
- hreg 175: A2 H vs h0 0 px x6, H1 vs H2 0 px; S4 equal, header.frame +1.
- reg 175 (a1 a2 a7 st): A1 checker x4 0 off; A1 12 sizes INVALID (the K app, .c3e, was not installed on s3v-175: K shots are
  the home screen; my harness error, unmeasured); A2 after / rest 0 px x5 / x5; A7 appear / tick / dark / rotate / width 0 off,
  canvastick rb frames 238 rb-off 0; steps 60 / 120 Hz 0 off, deferrals / fixes 137 / 18, 156 / 18.
- Units (17.5, s3v-175): C3full 19 suites 137/137 pass (9 known issues). Tip mapping (wT = HT + ee0eaed's test commit, 24
  suites, 190 tests): HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence 4 cases (also on the clean tip:
  pre-existing); HeaderFittingContentTests.aPinchOnAZoomableFollowingViewKeepsTheSeam preferred + forced FAILS again alone
  (load 74-272) and PASSES on the clean tip ee0eaed (wT0): a regression of the mapping, not attributed. Load flakes (pass
  alone): optionChangesIntoAndOutOfFollowsAnimate (forced), aStretchingHeaderFollowsRowChangesAcrossTheKink; clean tip
  flake: aKeyboardMovesFittingContentInTheKeyboardsCurve.
- Not run (timebox; host load 100-800 from 21:45): 17.5 Release, 17.5 (a) / (d) / (e), 17.5 XCUI flicks on C3full, A3 seam rows,
  27.0 f engine rows, 27.0 p Release fast pulls.

## Mapping
- onto 7f57020: PART 1 of cost3-V.patch (= cost3-O.patch + U's test / docs / comment + the cpu meter column).
- engine (72ca7fc + cost3-E.patch): PART 2 (the warm ported: 6 header leaves + HeaderRasterTick carry a spare `warm` scalar,
  HeaderLiveInput.warm, FrameClock warm tick, ContentTransform w; HeaderStretchScaleTests pairs).
- branch tip 80f5ad9 / ee0eaed: PART 3 (applies clean on ee0eaed): O-library mapped by hand (HeaderFrameModifier onAppear on
  the HeaderStretchLiftBase return, share warmed in wake(), HeaderTranslation = effectData) + U's HitGate. Fails
  aPinchOnAZoomableFollowingViewKeepsTheSeam: must be fixed before folding.
Section 15 written to d76-magnified.md.
