# cost2-V: independent skeptic of cost2-S / cost2-F / cost2-P (D76 cost round 2), 2026-11-08

(Final. Tables §3-§4e, claims §5, recipe §6, rule text §7, criteria §8, M1 §9, findings §10, risks §11.)

## 1. Setup

- Worktree `cost2-V/wt` (scratch, removed at the end) = 72ca7fc + cost-K.patch (local commit `costK`) + cost2-S-delta + cost2-F-delta
  (both clean) + cost2-P-delta (3-way; one conflict in `Demo/.../SeamLabScreen.swift`: S's `-ZTronS2Nudge` block and P's
  `-ZTronP2Steps` block were inserted at the same spot; resolved by keeping both blocks in sequence, demo-only).
  Two more scratch-only edits: S's `-ZTronS2Counters` hook in `VerifyLab.swift` wrapped in `#if DEBUG` (it reads
  `ZTronRenderCounters`, DEBUG-only: the S delta does not build in Release as shipped), and a `p2` token in
  `scripts/seam/baseline.sh` (= `-ZTronP2Gate 2 -ZTronP2RB raise`). Library code: exactly the three deltas.
- Two apps per configuration, both installed side by side: **C** (combined) = `dev.ztron.ZTronScrollViewDemo`, and **K**
  (base, the cost-K tree from a second scratch worktree `wtK`) re-signed ad hoc as `dev.ztron.ZTronScrollViewDemo.base`.
  Debug and Release of each. So K is the real round-1 build, not a flag-off approximation.
- Configs per run (interleaved, rotated per rep): **NT** (costnative, title + paragraph grown, the 13.12 reference), **N**
  (native paragraph in the seam lab), **off** (combined app, no engine flags = plain engine-off), **K** (base app,
  ALL + KF), **C** (combined app, ALL + KF + `-ZTronP2Gate 2 -ZTronP2RB raise`). Interaction batches add **CnoP**
  (combined app, ALL + KF: S + F without P's flags).
- Own simulators s2v-27 (iPhone 18 Pro, 27.0) and s2v-175 (iPhone 15 Pro, 17.5), one booted at a time, appearance light,
  `ApplicationAccessibilityEnabled` 0.
- Meter: gap-C's `GapCBusyMeter` (busy per display-link frame). Windows 1 s (n, L) / 0.3 s (f) after pull and release
  start (+20 ms). Scenario P25 (pull 360 pt, s 2.5). Speeds: n = 1 s pull at 1 s, f = 0.3 s pull at 1 s, L = 1 s pull at 4 s.
- Statistic (13.12): paired by rep, one-sided sign test (cfg above NT in >= 7 of 8 fails), pooled median / pooled p95.
  med / p95 over every window frame (start frames included); p95x = without the pull's first 3 frames (reference only);
  start: `st3` (round-1: max of the first 3 rows stamped >= pull) and `stL` (lag-aware, corrected: the last row stamped
  within 20 ms before the pull + the 3 after). Every kept run had a 1-min load < 30 at start and end (retakes logged).

## 2. Harness defects found (they change earlier verdicts)

1. **The 4 s ("late") pull was never metered from its start** (cost-V's `vrun.sh`, reused by every round-2 spike):
   `-ZTronGapCBusy 3.9,…` starts the meter 18-43 ms AFTER a `-ZTronSpikePullDelay 4` pull, in every run (my 40 runs; round 1's
   `l27` / `l175`, 33 runs each: +18 … +38 ms). The pull's first 1-2 frames were outside the data. Round 1's "late" start
   frames (13.3 / 13.4: 27.0 p late off 1.0-5.2, K 1.8-7.2; 17.5 late K 3.6-5.5) and V2 rest on that. With the meter from
   0.4 s before the pull (T0 3.6): see §3 — the 4 s pull pays the same first-change frame as the 1 s pull.
2. **cost2-S's lag-aware start window drops a post-pull frame**: "first 4 rows stamped >= pull - 20 ms" holds two pre-pull
   rows whenever the pull lands < 3.3 ms after a vsync stamp (60 Hz), and then only 2 post-pull frames. Seen on NT (27.0 p n
   rep 1: 1.74 instead of 3.97), so it understated NT and overstated the engine's excess. Corrected metric above.
3. cost2-F's `pair.py` excludes the 3 start frames from med / p95; 13.12 does not. I report both (p95 / p95x).
4. The round-1 "start" metric (`st3`) did NOT generally miss the pull's first frame (cost2-S's claim): the row stamped
   before the pull holds more work than the 3 after it in 0-2 of 24 runs per config (27.0 p and f, all configs). cost2-S's
   own window understated NT / N in 4-6 of 24 runs (§2 item 2).

## 3. A9 (b') on the combined build, 27.0 (P25, 8 pairs per config, load < 30 every run; raw: cost2-V-raw/*-verdicts.txt)

Cells: C (combined) vs NT: pairs above / pooled C vs NT -> verdict. K = base (cost-K) for comparison.

| Lane | metric | C vs NT | K vs NT | off vs NT | C vs K (paired) |
|---|---|---|---|---|---|
| 27.0 p Debug n | median | 0/8, 3.56 vs 4.18 PASS | 0/8, 3.49 PASS | 0/8, 0.90 PASS | 4/8, 3.56 vs 3.49 |
| | p95 (normal) | 1/8, 5.40 vs 5.78 PASS | 3/8, 5.44 PASS | PASS | 3/8, 5.40 vs 5.44 |
| | start 1 s | **8/8 (p .004), med 15.5 vs 4.0, p95 19.5 vs 4.5 FAIL** | 8/8 (stL) 12.7 FAIL | 8/8 11.0 FAIL | 5/8, 15.5 vs 12.7 |
| 27.0 p Debug f | median | 3/8, 3.72 vs 3.91 PASS | 1/8, 3.55 PASS | PASS | **5/8, 3.72 vs 3.55** |
| | p95 (fast) | **6/8, 6.02 vs 5.49 FAIL** (p95x 5/8, 5.74 vs 5.55 FAIL) | 6/8, 7.65 FAIL | PASS | 4/8, 6.02 vs 7.65 |
| | start 1 s | **7/8 (p .035), 11.6 vs 4.5 FAIL** | 8/8 12.0 FAIL | 7/8 11.1 FAIL | 5/8 |
| 27.0 p Debug L (4 s) | median / p95 | PASS (0/8 3.68 vs 4.17; 3/8 5.51 vs 5.83) | PASS | PASS | 1/8 / 5/8 |
| | start 4 s | **7/8 (p .035), 12.4 vs 3.8, p95 20.6 vs 14.3 FAIL** | 8/8 15.7 FAIL | 8/8 15.6 FAIL | 3/8, 12.4 vs 15.7 |
| 27.0 f Debug n | median / p95 | PASS (0/8 3.25 vs 4.04; 0/8 4.97 vs 5.75) | PASS | PASS | 0/8 / 1/8 (C lower) |
| | start 1 s | **7/8, 11.6 vs 3.9 FAIL** | 8/8 20.9 FAIL | 7/8 17.9 FAIL | 3/8, 11.6 vs 20.9 |
| 27.0 f Debug f | median | 0/8, 3.36 vs 3.99 PASS | 0/8 2.90 PASS | PASS | **6/8, 3.36 vs 2.90** |
| | p95 (fast) | **6/8, 7.17 vs 5.66 FAIL** (p95x 6/8 5.98 vs 5.69 FAIL) | 5/8 6.15 FAIL (p95x PASS 5.62) | PASS | **p95x 7/8 (p .035) 5.98 vs 5.62: C worse than K** |
| | start 1 s | **8/8, 14.0 vs 3.8 FAIL** | 8/8 14.0 FAIL | 8/8 19.4 FAIL | 3/8 |
| 27.0 f Debug L | median / p95 | PASS (1/8 3.49 vs 4.13; 0/8 5.10 vs 5.73) | PASS | PASS | 6/8 / 5/8 (C above K, n.s.) |
| | start 4 s | **8/8, 13.0 vs 3.7 FAIL** | 8/8 14.2 FAIL | 8/8 14.4 FAIL | 3/8 |

SwiftUI `contentsScale` resets re-applied by K6 (`RASTER kvo reset`), per run: K 4 in every run (27.0 p and f, n / f / L,
48 runs), C 0 in every run (48 runs): cost2-F's cause and fix reproduce in the combined build.
Engine-off path (V7) pooled per-frame median: 27.0 p 0.90 / 1.08 / 1.30 ms (n / f / L), 27.0 f 1.15 / 1.14 / 1.08 ms:
not cut by any delta (V7 open; cost2-F's 0.79-0.90 is at the low end).
Appear frame (27.0 p, busy meter from a 1 s white screen, S2APPEAR + 250 ms, 4 reps, load 9-12; one C run at load 37
dropped): C 105-109 ms (median 109), off 86-98 (one 297), NT (costnative, another screen) 27-33. Not the same screen, so
only C vs off is a like-for-like reading: the engine and its chrome add ~10-20 ms to the appear frame.

## 4. Regression rows on the combined build (C = ALL + KF + P2; K = base app; off = plain engine-off)

| Row | 27.0 p | 27.0 f |
|---|---|---|
| A1 twelve held sizes 1.04-1.48, K vs C | 12/12 0 px | 12/12 0 px |
| A1 checker (fast, normal P15, normal P25, x2) | 0 off 1:1 of 71-160 magnified per run (6 runs) | 0 of 72-160 (6 runs) |
| A2 groups A-E after a 120 pt pull + release, off vs C; at rest | 0 px x5; 0 px x5 | 0 px x5; 0 px x5 |
| A4 rest / h60 / pull / fast / endhold, off and C | 1/1/1 every sample | 1/1/1 |
| A5 amended: groups B and C at 60 / 120 pt, 4 launches of C | one look (0 px between launches, 4/4 per hold), C = K 0 px | not run (p = f in cost2-P) |
| A6 field / uilabel / uidraw at 60 / 120 pt, K vs C; checker | 0 px x6; 0 off (61 frames each) | 0 px x6; 0 off |
| A7 rows at 120 pt with field + label (tick, appear, width, rotate, dark, canvastick), C | 0 off (mag, plat, RB) in 6/6, 398-432 magnified | 0 off in 6/6 |
| A7 canvastick calibration (CnoP = S + F without P) | RB surfaces off in 58 of 239 frames | 57 of 238 |
| steps harness (field + label, 60 / 120 Hz), C and CnoP | 0 off (27.0 shows no out-of-cycle defect) | 0 off; C with -ZTronP2Log: 0 deferrals |
| A8 lookups (pull 120, pull 360, hold 120) | hops 2, no miss / refusal | same |

### 4b. 17.5 (iPhone 15 Pro), Debug, P25, 8 pairs, load 5-30 (raw: cost2-V-raw/p175d-verdicts.txt, reg-175.txt, x175.txt)

| metric | C vs NT | K vs NT | off vs NT | C vs K |
|---|---|---|---|---|
| n median / p95 | 1/8 3.86 vs 4.21 PASS; 3/8 5.25 vs 5.45 PASS | 3/8 4.10 PASS; 4/8 5.39 PASS | PASS (1.25 / 2.09) | n.s. |
| n start 1 s (stL = st3) | 2/8 above, med 4.84 vs 6.80, **pooled p95 8.55 vs 7.72 FAIL** (one rep 8.5) | 2/8, p95 8.92 vs 7.72 FAIL | PASS (4.66 / 7.04) | n.s. |
| f median / p95 | 2/8 4.07 vs 4.35 PASS; 4/8 5.93 vs 6.09 PASS (p95x 5/8 5.96 vs 5.59 FAIL) | p95 6.12 vs 6.09 FAIL | PASS | n.s.; C drops 2 vs NT 0 |
| f start 1 s | 0/8, 5.31 vs 7.73, p95 5.99 vs 9.90 PASS | 2/8 PASS | PASS | |
| L (4 s) median / p95 | 4/8 4.07 vs 4.20 PASS; 3/8 5.11 vs 5.39 PASS | PASS | PASS | median 7/8 above (+0.04 ms, n.s. in size) |
| L start 4 s | 2/8, 4.86 vs 7.33, p95 6.25 vs 15.29 PASS | 0/8 PASS | 2/8 PASS | |

17.5 has no C2: NT's own first-change frame (6.8-7.7 ms) is larger than ours (off 4.3-4.7, C 4.8-5.3). The one start FAIL is
a pooled p95 of 8 values (one 8.5 ms rep for C, one 8.9 for K). V2 (round 1's late 17.5 first raise) does not reproduce with
the meter started before the pull. Resets re-applied by K6: 0 for every config on 17.5 (the 27.0-only cause, as cost2-F says).

17.5 (a) / (d) / (e) (x175, load 5-12): first-raise visit 0.79 / 1.32 / 1.27 / 1.36 ms (C15n / C25L / C25f / C25n), visit p95
0.40-1.14, max 1.36 (< 4 ms); dispatch 0. Stores: ratio to s^2 * rest 0.9975-1.0008 (17.13 MB at s 2.5, 6.17 MB at s 1.5).
Footprint t=6 s: C 26.00 / 23.75 MB, K 26.88 / 25.55, N25 25.69 / 26.71, off 18.74 / 18.78 (2 runs each; t=13 s within 0.15 MB
of t=6 s, nothing grows). C is within N25's range (+5-7 MB over off for both, = the s^2 stores). (e) PASS.

| Row (17.5, C = ALL + KF + P2) | result |
|---|---|
| A1 twelve sizes K vs C | 12/12 0 px |
| A1 checker x6 | 0 off of 74-159 magnified |
| A2 after / rest | 0 px x5 / 0 px x5 |
| A4 rest / h60 / pull / fast / endhold | 1/1/1 every sample, off and C |
| A5 amended (B and C groups, 60 / 120 pt, 4 launches) | C: one look (0 px between launches). K: two looks (1777-3002 px between K launches). C vs K 1582-2619 px = P's crisper RB raise, as cost2-P reports |
| A6 field / uilabel / uidraw at 60 / 120 | 0 px x6; checker 0 off (61 frames each) |
| A7 rows tick / appear / width / rotate / dark / canvastick | 0 off (mag, plat, RB) 6/6, 424-431 magnified; canvastick 237 RB frames 0 off |
| A7 canvastick, CnoP (calibration) | RB off in 58 of 239 frames: P's RB raise is what fixes it |
| steps harness field + label (120 / 60 Hz) | C 0 off; CnoP 18 / 33 off (all platform layers); C + P2Log 141 / 156 deferrals, 18 fixes each (P's numbers) |
| A8 lookups | hops 2 x3, no miss / refusal |

### 4c. Interaction batches (27.0, fast pulls, 8 pairs; NT / K / CnoP / C interleaved; raw p27i / f27i)

| | 27.0 p | 27.0 f |
|---|---|---|
| CnoP (S + F) vs K: median; p95; p95x | 3/8 3.73 vs 3.78; 2/8 5.54 vs 6.04; 2/8 5.33 vs 5.90 | 6/8 3.73 vs 3.68; 2/8 5.54 vs 5.87; 0/8 5.42 vs 5.70 |
| C vs CnoP (= P alone on top): p95; p95x | 6/8 5.67 vs 5.54; 5/8 5.43 vs 5.33 | **7/8 (p .035) 5.66 vs 5.54; 7/8 5.46 vs 5.42** |
| C vs NT: median; p95; p95x; start | 4/8 PASS; 6/8 5.67 vs 5.33 FAIL; 5.43 vs 5.35 FAIL; 8/8 FAIL | 2/8 PASS; 5/8 5.66 vs 5.50 FAIL; 5.46 vs 5.50 PASS; 8/8 FAIL |
| CnoP vs NT: p95; p95x | 6/8 5.54 vs 5.33 FAIL; 5.33 vs 5.35 PASS | 4/8 5.54 vs 5.50 FAIL; 1/8 5.42 vs 5.50 PASS |

Reading: F's gain (K -> S + F) reproduces on the fast p95 (CnoP above K in 4 of 16 pairs on p95, 2 of 16 on p95x), not on the median (9 of 16). P's gate on
top raises the fast p95 again: C above CnoP in 13 of 16 pairs (sign test p .011), +0.04 to +0.13 ms pooled. Neither delta
makes the fast p95 pass against NT with the start frames included (13.12). The two fixes do not conflict in pixels (every
A row is 0 px / 0 off on C) but they do in cost: P's gate takes back part of F's p95 gain on 27.0, where P never defers.

### 4d. 17.5 Release (p175r, NT / N / off / K / C, n and f, 8 pairs, load 6-30) and interaction (p175ri, f, NT / K / CnoP / C, load 5-9)

| metric | C vs NT | K vs NT | C vs K |
|---|---|---|---|
| n median / p95 | 1/8 3.97 vs 4.23 PASS; 3/8 5.36 vs 5.73 PASS | PASS; PASS | 2/8; 5/8 (5.36 = 5.36) |
| n start 1 s | 4/8, 4.37 vs 4.52, p95 6.13 vs 8.53 PASS | **7/8 (p .035) 5.15 vs 4.52 FAIL** | 2/8 |
| f median | 1/8 3.94 vs 4.42 PASS | 2/8 PASS | 5/8 |
| f p95 | **6/8, 6.42 vs 5.87 FAIL** (one rep 28.9; C drops 3 vs 0) | 3/8 5.83 PASS | 6/8 6.42 vs 5.83 |
| f start 1 s | 5/8, 4.89 vs 4.57, p95 7.47 vs 6.13 FAIL | 6/8 FAIL | 4/8 |
| p175ri f p95 | 6/8, 6.00 vs 5.87 FAIL; drops 0 | 6/8, 5.87 vs 5.87 FAIL (pooled above by < 0.01 ms) | 5/8 6.00 vs 5.87 |
| p175ri f p95, CnoP | 6/8 5.94 vs 5.87 FAIL | | C vs CnoP 5/8, 6.00 vs 5.94 |
| p175ri f start | 5/8 4.75 vs 4.35 FAIL (pooled) | 4/8 4.70 FAIL (pooled) | C vs CnoP 2/8 PASS |

Reading: on 17.5 Release the fast-pull p95 sits at NT's for every engine config (K, CnoP and C within 0.13 ms of NT in
p175ri); C's pooled value fails by 0.13-0.55 ms. The start frame pooled median is 0.3-0.6 ms above NT in Release (it was
below NT in Debug: NT's own first change is cheaper in Release). Drops on 17.5 fast pulls: C 2 + 3 + 0 in three batches
(24 runs), K 0 / 24, CnoP 0 / 8, NT 0: an unattributed C-only pattern (new risk).

### 4e. A3 seam rows and XCUI flicks: unmeasured

The seam lock and the machine-wide UI lock were held by other sessions (s9-d75-lift, SHEET-s5) for most of the session;
seam 27p gave up after its 5-min deadline and seam 175 was still waiting at the end of the timebox (UI suites of
s9-d75-lift on 17.5 from 11:01). A3 and P's flick claim (0 / 0 / 0) stay unmeasured on every lane here; the steps harness
(§4b) is the only out-of-cycle evidence.

## 5. Claim verdicts

| Spike | Claim | Verdict | Evidence |
|---|---|---|---|
| S | C2 (27.0 first-change frame) is SwiftUI first-use work, not fixed by any kept change | confirmed | 27.0 start FAIL for C, K and off at 1 s and 4 s, both lanes, Debug and Release (§3) |
| S | lean chrome (one static chain) renders identically (0 px) | confirmed | A1 12/12, A2 x10, A6 x6 0 px on 27.0 p, 27.0 f and 17.5 |
| S | the round-1 start metric missed the pull's first frame | refuted (mostly) | the pre-pull row holds more than the 3 after it in 0-2 of 24 runs; S's own window drops a post-pull frame (§2) |
| S | lean-chrome C2 nudge is visible / measurable | unmeasured | not re-run (time) |
| F | 27.0 contentsScale resets come from `.allowsHitTesting` flipping inside the layer group; HeaderHitGate removes them | confirmed | K6 re-applies: K 4 per run in 48/48 runs, C 0 in 48/48; 17.5 0 for all |
| F | 27.0 p fast p95 passes after the fix | refuted | C 6/8, 6.02 vs 5.49 (p27d); C 5.67 vs 5.33 (p27i). S + F alone passes only on p95x (5.33 vs 5.35), i.e. without start frames |
| F | the fix lowers K's median, 8/8, -0.9 ms | refuted | CnoP vs K median 3/8 and 6/8 above (3.73 vs 3.78; 3.73 vs 3.68) |
| F | 27.0 f fast p95 still fails | confirmed | 6/8, 7.17 vs 5.66 |
| F | Release fast p95 fails by ~1 % | partly | p27r pooled 6.42 vs 6.00 (+7 %) with start frames; p95x passes (5.88 vs 6.01) |
| F | 17.5 passes; fix neutral there | confirmed (one pooled start p95 FAIL from a single rep) | §4b |
| F | V7 (engine-off path) 0.79-0.90 ms per frame | partly | 0.90-1.30 (27.0), 1.19-1.25 (17.5) |
| F | `testHeaderButtonCatchDuringBounceDoesNotFire` passes | unmeasured | UI lock held by other sessions all day |
| P | commit gate fixes 17.5 out-of-cycle over-density (steps harness) | confirmed | C 0 off vs CnoP 18 / 33; 141 / 156 deferrals, 18 fixes |
| P | RB raise fixes the canvastick RB defect | confirmed | CnoP 58 RB-off frames -> C 0, 27.0 and 17.5 |
| P | A5: one look across launches | confirmed | 4 launches 0 px on 27.0 p and 17.5 (K: two looks on 17.5) |
| P | 27.0 never defers | confirmed | Clog 0 deferrals on 27.0 f |
| P | neither change raises the cost measurably | refuted (small) | C above CnoP fast p95 in 13/16 pairs on 27.0 (p .011), +0.04-0.13 ms |
| P | XCUI flicks 0 / 0 / 0 off | unmeasured | UI / seam locks held by other sessions (§4e) |

Overall: **partly**.

## 6. Recipe to fold into §4 and the library (branch head 9ebe1bd, read-only; `git log 72ca7fc..HEAD -- Sources/` >= 22 commits)

1. **F (now, independent of the engine, pure SwiftUI).** `HeaderInteractionGate` (head HeaderFrameModifier.swift:804-816)
   keeps only `.disabled(blocked)`; new `HeaderHitGate` leaf (own relay on `.phase`) applies `.allowsHitTesting(!blocked)`;
   in `HeaderHost.body` it goes right after `.modifier(HeaderSlotReader(...))` (head HeaderHost.swift:38), before
   `.accessibilityElement(children: .contain)`. Gate: the whole UI suite plus F's
   `testHeaderButtonCatchDuringBounceDoesNotFire` on 27.0 p, 27.0 f, 17.5 (not run here). SPEC / D11 wording per cost2-F §6.
2. **S (already the head's structure).** Head's chrome is one static chain (HeaderFrameModifier.swift:157); when the engine
   lands, the probe and tick are slots in that chain, no variant switch. S's demo hooks (`-ZTronS2Nudge`, S2VecLab,
   `-ZTronS2Counters`) are measurement tools; if kept, `-ZTronS2Counters` must sit under `#if DEBUG` (it does not build in
   Release as shipped).
3. **P (with the D76 engine in M8b-s9, ScalingHeader/UIKit/HeaderRasterDensity.swift).** The surface-backed policy row (RB
   raise) and commit gate 2 become the engine's defaults (no flags). The P2 diagnostics (`-ZTronP2Log`'s CFRunLoopObserver,
   `String(describing: type(of:))`) stay out of the library. Before folding, cut gate 2's two ancestor walks per apply on
   passes that cannot be out of cycle (27.0 never defers, yet pays +0.04-0.13 ms fast p95), then re-measure C vs CnoP.
4. cost-K's ALL + KF stay as 13.6 says (hygiene).
Head moved (HeaderLift / LiftTrack, new first-use view types): the combined recipe was measured on 72ca7fc only; C2 must be
re-measured on head after folding.

## 7. §5 rule-text deltas (for the user; exact)

- S: none. F: none (pure SwiftUI; SPEC / D11 doc wording only, cost2-F §6).
- P, one clarifying delta: **§5.4 (SPEC S14 §3, header raster core)**: replace
  > the layer policy table (drawn, needs-display, image, `.resize`, asynchronous, platform subtree, `CAMetalLayer`);

  with
  > the layer policy table (drawn, needs-display, surface-backed (a contents-less layer whose delegate-less sublayer
  > holds non-`CGImage` contents), image, `.resize`, asynchronous, platform subtree, `CAMetalLayer`); the commit gate
  > (the tick writes unless an update outside the display cycle was seen in the last 0.5 s; any other pass writes only
  > when the model tree's drawn scale equals `max(s, 1)` and otherwise puts back that scale's density);

## 8. §7 criteria changes (for the user; none adopted here)

1. A9 (b′) late pull: the meter starts >= 0.3 s before the pull (`-ZTronGapCBusy` T0 <= delay - 0.3); round 1's 3.9 for a 4 s
   pull started after it.
2. Start frame = the last row stamped within 20 ms before the pull + the 3 rows after (replaces round 1's `st3` and
   cost2-S's "first 4 rows >= pull - 20 ms"); meter rows de-duplicated by stamp.
3. Say explicitly that med / p95 include the start frames (13.12 as written); p95x is reported, never a verdict.
4. Split the start row: (i) C2 row = off vs NT (SwiftUI first use, pre-existing), (ii) engine start row = C vs off, paired
   sign test. Until C2 has a fix, (i) cannot pass on 27.0 and (b′) cannot be met; the user decides whether (i) is a
   tracked pre-existing excess.
5. A9 (a) first raise over >= 5 runs per config (x27 had one 5.8 ms first-raise visit > the 4 ms bound in 4 runs).
6. Start pooled p95 over 8 values is one rep: require >= 16 reps for the start row, or the sign test alone.
7. Add rows from cost2-P: steps harness (field + label, 60 / 120 Hz, 0 off), A7 canvastick RB check (0 RB off), A5 over
   >= 4 launches (one look).

## 9. Real iOS 15.0 / 16.0 (M1 lane)

1. A9 (b′) C vs NT n / f / L, 8 pairs, T0 = pull - 0.4 s, corrected start; off vs NT for the C2 row.
2. K6 reset count at phase edges with and without HeaderHitGate in the 15-16 compositingGroup layer group.
3. `-ZTronP2Log 1` deferrals on 15.0 / 16.0 (out-of-cycle updates like 17.5?), steps harness and XCUI flicks C vs CnoP.
4. A5 over 4 launches, A7 canvastick RB, A1 twelve sizes K vs C 0 px.
5. F's UI test and the header button catch tests; appear frame C vs off.

## 10. Pre-existing findings, classified

- harness: the 4 s pull was metered from 18-43 ms after its start since round 1 (§2.1).
- harness: cost2-S's lag-aware start window drops a post-pull frame at 60 Hz (§2.2); the meter logs duplicate rows.
- harness: cost2-S's `-ZTronS2Counters` demo hook does not compile in Release (DEBUG-only `ZTronRenderCounters`).
- harness: host stalls (one 274 ms K L run in Release) survive the load < 30 gate; pooled p95 over 8 runs is sensitive to it.
- ztron: C2 on 27.0 (off 11-19 ms vs NT 3.7-4.5 at the first change, at 1 s and at 4 s); not on 17.5.
- ztron: V7, engine-off path 0.9-1.3 ms per frame.
- ztron: appear frame on 27.0 p, C 105-118 ms vs off 86-98 (engine + chrome +10-20 ms).
- ztron: one 5.8 ms first-raise visit on 27.0 p (x27, P15 n), not repeated.
- native: NT's own first-change frame on 17.5 is 6.8-7.7 ms (larger than ours); N dropped 1 frame once on 17.5 n.

## 11. New risks

1. P's gate costs +0.04-0.13 ms fast p95 on 27.0 where it never defers (13/16 pairs): fold only with the walks skipped there.
2. F moves hit-testing above the layer group: hit area and catch semantics need the whole UI suite (not run, UI lock).
3. C2 makes the start row of (b′) unmeetable on 27.0 with every ZTron change measured: a user decision (§8 item 4).
4. The combined recipe was measured on 72ca7fc; head adds HeaderLift types (more first-use types in the first change).
5. 27.0 fast p95 still fails on both lanes in Debug and on the pooled value in Release.
6. 17.5 C fast pulls dropped frames in 2 of 3 batches (2 + 3 + 0 of 24 runs; K 0 / 24, CnoP 0 / 8): unattributed; the gate of P is the only C-only path that acts on 17.5.
7. 17.5 Release: fast p95 and start pooled values sit 0.1-0.6 ms above NT for every engine config.

## 12. A9 (c), dropped frames (interval > 25 ms in the windows), summed over 8 pulls per speed, C vs off (K, NT)

27.0 p Debug C 8 vs off 5 (n 1/2, f 1/0, L 6/3; K 6; NT 0); 27.0 p Release C 2 vs off 0; 27.0 f Debug C 5 vs off 8
(n 3/0, f 2/1, L 0/7); 17.5 Debug C 2 vs off 0 (f); 17.5 Release C 3 vs off 0 (f), p175ri C 0. (c) not met on 17.5 (fast)
and on 27.0 p f / L; noisy on 27.0 (off drops too). K had 0 on 17.5 in 24 fast pulls.
