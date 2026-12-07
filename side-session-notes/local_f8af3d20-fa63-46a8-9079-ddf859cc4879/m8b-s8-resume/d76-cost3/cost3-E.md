# cost3-E: the D76 engine's own increment

Outcome: OPEN. E (= C + `-ZTronE3 gate,objckvo`) passes, vs NT, the medians on every lane and the normal-pull p95 on every
lane; drops E <= off on every lane; the start row passes on 27.0 f and 27.0 p Release. Still failing: the fast-pull p95 by
0.05-0.53 ms (27.0 p Debug 5.83 vs 5.64, 27.0 f 5.96 vs 5.60, 27.0 p Release 6.10 vs 5.57, 17.5 Release 5.88 vs 5.83; none
significant on the sign test, all on the pooled p95); the start row on 17.5 (Debug med 5.19 vs 4.78, Release med 5.04 vs 4.82,
p95 7.61 vs 6.32) and, by 0.01 ms / one host-stall run, on 27.0 p Debug; appear E 88.6 vs off 81.5 (8 reps, noise-limited).
Both remaining costs are the engine's essential redraw (the text re-rasterised at native x s, d 1.3-4.1 ms per frame at s 2-2.5;
the first raise's redraw +1.1-2.1 ms on 17.5); no cut was found that keeps every frame crisp and on time.
Measurement time was bounded by the shared cost lock (cost3-O held it 14:38-16:04 and 16:50-17:05) and host load
(load 100-1000 from 11:30 to 15:30): final batches are 8 pairs per speed (16 per pull time for the start row), not 16 per speed.
# cost3-E: the D76 engine's own increment (notes)

Base 72ca7fc + cost2-V.patch (commit "C (cost2-V)" in the scratch worktree), then the cost3-E edits (uncommitted there, all in
`cost3-E.patch` = `git diff 72ca7fc`). Configs: C = ALL + KF + P2 (round 2); E = C + `-ZTronE3 gate,objckvo` (frozen 14:39; lean tried, dropped);
off = engine off on the same build; NT = native header, texts grown. Meter: BUSY rows (busy = wall time of the main thread's
work in the frame, as round 2) plus a new `cpu=` column (CLOCK_THREAD_CPUTIME_ID of the main thread, same window).
Simulator 27.0 runs at 60 Hz on this Mac (dt 16.67 ms).

## What the engine adds, by sub-task

### 1. Start row (first raise)
- The start window's maximum (stL) is the C2 row in every config, off included (row 1, 4-20 ms, bimodal): off med 13.96 vs
  NT 4.10 (fp1, f, 8 pairs). The engine does nothing in that row. C2 is cost3-O's (engine-off path); C vs off at the start
  row is noise around C2 until C2 is fixed (fp1 f: C above off 4/8, E above off 3/8, both FAIL only on pooled p95 18.9-20.4
  vs 17.9, i.e. on C2's tail).
- The engine's own first raise: the tick of the first pulled update (s 1.0008, row 3, ~+40 ms) finds 0 drawn layers (the
  text is not under the clip yet); the layout pass of the same update raises 2 layers, the SAME layer objects as at rest
  (moved, not new), needsDisplay already 1: no extra draw beyond the redraw at the new density.
- The one cut found: the first notified `contentsScale` write after the observation is installed cost 0.4-1.35 ms
  (CA::Layer::end_change -> NSKeyValueNotifyObserver -> Swift `NSKeyValueObservation.Helper._swizzle_me_observeValue`
  -> swift_dynamicCast; Time Profiler, 27.0 p Debug), in the tick or layout pass that writes second. `objckvo` (one
  NSObject observer per engine, `addObserver(_:forKeyPath:"contentsScale",options:[],context:<layer>)`): that write
  0.06-0.07 ms, every later handler 5-7 us -> 0.1-0.2 us. Tried and not adopted: `ndfirst` (needsDisplay before the
  write), `t2l` (the first raise in layout only), `kvowarm` (a same-value write during warm2: no notification is
  delivered for it, no gain), `kvowarmd` (a detached instance of the drawn layer's class: crashes, CGDrawingLayer has
  no init()).
- Once C2 is gone, the first-raise frame is C 2-4 ms vs off 1-2 ms on 27.0 p Debug: the engine redraws the text at the
  new density in that frame. That is the engine's essential work (a crisp raster at s); it cannot go below off.

### 2. Fast-pull p95
- fp1 (27.0 p Debug, f, 8 pairs, loads 6-15) vs NT p95 5.92: off 2.07; C 6.25 FAIL (p95x 5.91 PASS); CnoP 6.42; E(lean,
  gate,objckvo) 6.89 (p95x 6.19). Medians all pass vs NT (C 3.56, E 3.95 vs 4.08).
- Frames above NT's p95: the C2 start frame (P1, one per run, all configs but NT), pull frames at index 10-19 (s 2.0-2.5)
  and release frames at index 2-6 (s 2.49-2.26, the highest density).
- d8 (forced display per apply, E, 2 reps): the engine's redraw costs d 1.3-4.1 ms per frame at s 2.0-2.5 (backing store
  ~ s^2), visit 0.05-0.5 ms. That is what makes the high-s frames: the text redrawn at native x s every frame the scale
  changes. Cuts that keep every frame crisp and on time: none found. Skipping or quantising the density (fewer redraws)
  blurs or steps the text (refused: no animation skips / visual gaps); a nearest downscale on release aliases.
- E vs C in fp1 (release frames ~+1 ms): d9 (3 reps per token, f) shows the release cost is bimodal per RUN in every token
  (R2-19 busy sum: C 52-56, lean 22-68, objckvo 49-61, gate 41-56, all three 48-72); in a slow run everything is ~3x
  slower (visit 0.25 vs 0.08 ms) with identical apply / redraw counts (34 applies, 17 with changes, per window): host
  scheduling (performance vs efficiency cores under the shared host's load), not a token. fp1's C had 2 fast runs out of 8
  (R-sum 26.8, 45.5), E none. The cpu column does not remove it (CPU time scales the same way).

### 3. Gate 2's cost
- Measured per apply: tick 0.002-0.028 ms, layout 0.001-0.004 ms (27.0 p Debug). Round 2's C vs CnoP p95 delta
  (+0.04-0.13 ms) is not the walks; fp1 C vs CnoP: CnoP above C 5/8 on med, p95 6.42 vs 6.25: no measurable P2 cost.
- `gate` token: on a tick, skip the walks when no out-of-cycle pass was seen in the last 0.5 s (gate 2 then takes the
  adaptive branch anyway: same decisions, zero walks). Kept in E (sub-task 3 asked for it; it is decision-identical).

### 4. A9 (c) drops
- 27.0 p Debug fp1: 1 drop per config (C, CnoP, E, off), all at P1 = the C2 frame (dt 33-36 ms); NT 0. Not the engine.
- 17.5 round-2 data (cost2-V p175d / p175r, re-read with drops.py): C's 5 drops are 2 episodes in 2 of 24 C runs, both in
  the release: Debug rep 6, ONE frame busy 36.9 ms with commit 9.1 ms and 2 run-loop iterations at release +37 ms (the
  next interval 28 ms is the same frame's tail); Release rep 2, three frames busy 28-34 ms at release +163..245 ms, commit
  < 0.2 ms. p175ri (8 more C runs) 0 drops. Without a CPU column in round 2 the Release episode cannot be told from a host
  stall; the Debug one is a commit of 9 ms in an update with two run-loop passes (17.5's out-of-cycle update + gate 2's fix
  pass is the candidate).

### 5. Appear
- ap1 (27.0 p Debug, 6 reps, cpu column, appear frame = max in [appear - 20 ms, +250 ms]): C 86.0 vs off 85.3 (C above 3-4
  of 6), lean 88.0, lean+objckvo 83.6. Round 2's +10-20 ms is not reproduced; per-run noise is about +-15 ms. The engine
  adds about 3-7 ms over the 1.5 s window, mostly warm2 and the frames after it, not the appear frame.

## Final batches (E = C + `-ZTronE3 gate,objckvo`; 8 pairs per speed, loads 5-11, interleaved, 0 retakes)
Start row = stL (pre-pull row + 3 after), pooled over the two speeds at one pull time = 16 pairs; a run with a row whose
busy - cpu > 100 ms is void (13.12). p95 includes the start frames (decides); p95x without them. Debug unless noted.

| lane | E vs NT med | E vs NT p95 (p95x) | NT p95 | start row E vs off (16 pairs) | drops E / off / NT |
|---|---|---|---|---|---|
| 27.0 p n | 3.81 vs 4.29 PASS | 5.17 PASS | 5.91 | n+f: 9/16, med 10.08 vs 10.07 FAIL (+0.01), p95 17.2 vs 20.2 | 0/0/1 |
| 27.0 p f | 3.92 vs 4.02 PASS | 5.83 FAIL 6/8 (5.63 PASS) | 5.64 | (as above) | 0/1/0 |
| 27.0 p L | 3.88 vs 4.36 PASS | 5.21 PASS | 5.98 | L+M (off L2 void): 10/15, med 10.24 vs 10.38, p95 72.6 vs 17.0 FAIL; cpu: 18.3 vs 16.9 FAIL | 1 (host stall, cpu 6.7 of 72.6)/2 (one 366 ms stall)/0 |
| 27.0 p M | 4.04 vs 4.20 PASS | 5.51 PASS | 5.95 | (as above) | 0/1/1 |
| 27.0 f f | 3.52 vs 4.08 PASS | 5.96 FAIL 5/7 (5.79 FAIL) | 5.60 | f+n (E f2 void, 172 ms stall): 6/15, med 10.99 vs 11.31, p95 19.1 vs 19.8 PASS | 2 (P1 = C2 row)/0/0 |
| 27.0 f n | 3.90 vs 4.34 PASS | 5.22 PASS | 5.92 | (as above) | 0/1/0 |
| 27.0 p Rel f | 3.67 vs 3.70 PASS | 6.10 FAIL 5/8 (5.85 FAIL) | 5.57 | f+n: 6/16, med 11.34 vs 11.52, p95 17.1 vs 17.8 PASS | 1 (P1)/0/0 |
| 27.0 p Rel n | 3.79 vs 4.09 PASS | 5.26 PASS | 5.82 | (as above) | 0/1/0 |
| 17.5 f | 4.05 vs 4.13 PASS | 5.68 PASS (5.68 FAIL) | 5.75 | f+n: 8/16, med 5.19 vs 4.78 FAIL, p95 6.99 vs 7.38 | 0/0/0 |
| 17.5 n | 3.99 vs 4.27 PASS | 5.29 PASS | 5.66 | (as above) | 0/0/0 |
| 17.5 Rel f | 3.98 vs 4.21 PASS | 5.88 FAIL 6/8 (5.88 PASS) | 5.83 | f+n: 8/16, med 5.04 vs 4.82, p95 7.61 vs 6.32 FAIL | 0/0/0 |
| 17.5 Rel n | 3.95 vs 4.35 PASS | 5.47 PASS | 5.92 | (as above) | 0/0/0 |

off passes med and p95 vs NT in every row (off p95 1.5-3.5). Round 2 for the failing fast rows (C vs NT p95): 27.0 p Debug
6.02 vs 5.49, 27.0 f 7.17 vs 5.66, 27.0 p Release 6.42 vs 6.00, 17.5 Release 6.42 vs 5.87; now 5.83 vs 5.64, 5.96 vs 5.60,
6.10 vs 5.57, 17.5 Debug 5.68 vs 5.75 PASS.
17.5 Debug with C in the same batch: C vs NT med 3.97/4.00 PASS, p95 f 5.68 PASS, n 5.48 PASS; start row C vs off 11/16, med
5.20 vs 4.78 FAIL; drops C 0 in 16 runs (round 2's 5 in 24 not reproduced).

Start-row rows (median busy per row, pre-pull row first), 17.5 f: off 0.10 4.78 0.43 3.32 | E 0.09 4.57 0.41 4.44 | NT 0.09 7.02
0.20 3.68. Row 1 is the pull's first frame (C2 in off and E alike); row 3 is the engine's first raise: +1.1 ms (f) / +2.1 ms (n)
over off. In it (d10, 17.5, GapCCost): the tick finds 0 drawn layers (visit 0.26-0.62 ms), the layout pass raises 2 (visit
0.58-1.15 ms, kvo add 0.04-0.09 ms, snap 0.08-0.19 ms), and the commit redraws the text at density 3 x 1.009. On 27.0 the C2
row (~10 ms in off and E) is the maximum, so E = off within 0.01-0.2 ms there.

Appear (ap16, 27.0 p Debug, 8 reps, cpu): off 81.5, C 83.0 (5/8 above off), E 88.6 (6/8). E and C differ only in tokens that do
nothing before the first pull (gate acts in ticks; objckvo registers at the first raise), so the 5.6 ms E-C gap is noise of
this metric at 8 reps; E vs off FAILS the pooled-median test.

Regression rows, 27.0 p Debug (reg3; label C = E, K = round-2 C, same app): A1 12 held sizes 0 px; A1 checker fast / normal /
normal P25 x2: off 0, plat-off 0, rb-off 0; A7 appear, tick, ctick (canvastick: rb frames 202, rb-off 0), dark, rotate, width:
off 0; steps (60 / 120 Hz): off 0, deferrals/fixes 0/0. The tick row exercises the objc KVO re-apply (6 resets, off 0). A2,
A5, A6, A8 and the 27.0 f / 17.5 rows were not re-run (lock time; E changes no write and no decision of round 2's C, only the
KVO registration API and the skipped tick walks).

## Code (cost3-E delta on top of cost2-V, all in the D76 engine or the demo meter)
- `HeaderRasterDensity.swift`: `SpikeRaster.e3*` tokens; `HeaderRasterKVOObserver` (NSObject; `addObserver(_:forKeyPath:
  "contentsScale",options:[],context:<layer>)`; owns its registrations in a weak hash table and removes them in deinit);
  `kvoChanged(_:)` (the block handler's logic, costFast form); `observe` / `unobserve` / `unobserveAll` route through it
  when `objckvo`; the `gate` skip in `apply`; diagnostics (apply+ wr/set/snap/handler, foreignMiss, first-raise log).
- `HeaderFrameModifier.swift`: `lean` probe slots (`HeaderRasterLeanSlot`, one representable type); old chains kept as
  `HeaderRasterProbeSlotOld` / `HeaderRasterBoundarySlotOld`. Not in E.
- `VerifyLab.swift` (demo): meter de-dup by timestamp + `cpu=` column.
- Folding into the library: make objckvo the only KVO path (drop the block observation and its Swift helper) and make the
  gate skip unconditional for mode 2; delete lean, t2l, ndfirst, kvowarm, kvowarmd and the e3 diagnostics.

## Rule text
- No rule-text delta for E. `objckvo` changes only the KVO registration API (`addObserver(_:forKeyPath:options:context:)` /
  `removeObserver(_:forKeyPath:context:)` on the raised layers, an NSObject observer owned by the engine) instead of the block
  `observe(\.contentsScale)`: same observed key, same re-apply, public Foundation API. Listed as a clarification for §5 /
  12.9 if the rule names the block API. `gate` removes walks only (gate 2's decisions unchanged).
- Not adopted (would need a delta or are refused): a density threshold or quantisation near s = 1 or at high s (fewer
  redraws: steps or blurs the text), moving the first raise out of the start window (games the metric), detached-instance
  KVO warm (crashes).

## Mapping onto 7f57020 and the branch tip
`git log 7f57020..HEAD -- Sources/` is empty: the branch tip (ce73fa1) has the same Sources as 7f57020. cost3-E.patch
(= cost2-V + cost3-E vs 72ca7fc) applies to 7f57020 only 3-way, with conflicts in SeamLabScreen.swift, HeaderFrameModifier.swift,
HeaderHost.swift and scripts/seam/baseline.sh, all from cost2-V's hunks (the D75/D76/D78 header commits 72ca7fc..7f57020 touch
the same regions). The cost3-E delta itself (vs the cost2-V commit) is 3 files: HeaderRasterDensity.swift (a cost2-V file,
applies wherever cost2-V lands), the two probe-slot bodies in HeaderFrameModifier.swift (cost2-V's slots) and the demo meter.
The main checkout has uncommitted edits in HeaderFrameModifier.swift, HeaderLift.swift, HeaderMath.swift, HeaderTypes.swift,
CatchPin.swift, ZTronScrollGeometry.swift (another session's work): folding must wait for or merge with them.

## 15.0 / 16.0 (M1 lane, real runtimes)
- objckvo: the observer's `observeValue` arrives on the main thread for main-thread writes (MainActor.assumeIsolated traps
  otherwise): run the A7 tick row (SwiftUI resets contentsScale; expect `RASTER kvo reset` lines and checker off 0).
- KVO teardown: push / pop the header screen 20 times and rotate during a pull (engine deinit without restore must not crash;
  15.0 has the iOS 11+ automatic KVO unregistration on dealloc, and the observer removes itself in deinit).
- Gate skip: the 15-16 path's out-of-cycle updates (platform views in the header) must still set p2LastOOC through the layout
  pass, so the tick walks resume within 0.5 s: run the steps harness (60 / 120 Hz) and expect deferrals/fixes as round 2.
- Timing: the fast-pull p95 and start row vs NT/off on 15.0 / 16.0 were never measured.

## Pre-existing (not E)
- C2 row (the pull's first frame, 4-20 ms bimodal) in off and every engine config on 27.0: the start row's maximum there
  (cost3-O's).
- Host scheduling: whole runs ~3x slower (visit 0.25 vs 0.08 ms) at the same work; the cpu column does not remove it.
- 17.5 round-2 C drops: not reproduced (0 in 16 C and 16 E runs).
- warm2's Bundle(for:) class misses cost 1.2-8.3 ms in one frame ~0.5 s after appear (4 classes, 17.5 Debug), at rest.
