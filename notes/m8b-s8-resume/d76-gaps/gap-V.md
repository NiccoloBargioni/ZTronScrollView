# gap-V — D76 gaps skeptic (2026-11-04), working notes

Build: scratch worktree at 72ca7fc + gap-C.patch + gap-A-delta.patch (the lookup-counter hunk hand-merged into gap-C's
apply(), which also times the lookup) — gap-B has no engine change (its tools are in gap-C's tree). Scratch additions:
`-ZTronGVWarmScope 1` (where the gap-C warm-up walk goes; diagnostic only), `-ZTronScreen gvnative` (native counterparts for the
pre-existing triage). Configs: off = engine off (D69), des = FIX2 (r3 fix2), repE = FIX2 + -ZTronGapA repE, cfix = FIX2 +
-ZTronGapCRestoreNil 1, all = FIX2 + -ZTronGapA repE -ZTronGapCRestoreNil 1 -ZTronGapCWarm 2 (A + B + C together).
Lanes: 27.0 p (gV-27 iPhone 18 Pro), 27.0 f (same + -ZTronForceAllFallbacks), 17.5 (gV-175 iPhone 15 Pro).

## Gap A (probe accessibility)
- 27.0 p + f XCUI (32 configs, UI lock 09:06-09:13, load 14 -> 6, 1 test 0 failures): repE and all IDENTICAL to off at rest,
  h60, h120 and the truly hidden header (hid = app banner + StartY 600), both lanes; des +2 zero-size Other per tree
  ({0,62}/{0,62} rest, {-50.2,62}/{0,62} h60, {-100.5,62}/{0,62} h120, {0,116} x2 hid). In-process walk: repE/all IDENTICAL
  (elements 8/10/10/4); des adds AccessibilityNode + HeaderRasterBoundaryView. HIT lines (switch, button, field) equal to off
  in 16 of 16 pairs. Lookups at holds: hops {2:N} only, misses 0, refusals 0 (des/repE/all, h60 103-112, h120 124-127).

## Pre-existing triage (running notes)
- bcoll (-ZTronSeamAppBanner 1 -ZTronSeamStart collapsed), 27.0 p, engine off, in-process walk at 2.5 and 4.5 s (load 75-96):
  the banner is NOT left at rest: its image element is {154.7,116,92.7,52} and the text sits at y 127.7 (plain banner:
  {0,116,402,226}, text y 214.7) — the header shows 52 pt of 226. The banner's size is .aspectRatio(16/9, min: 0), so
  `.collapsed` means 0 pt; StartY 600 does hide it (4 el / 27 nodes). The queued `snapHeader(to: .collapsed, animated: false)`
  under-collapses by 52 pt on 27.0 (gap-A read "does not take"; on 18.6 it hid the header).

## Gap C part 2 + A2 (rest identity)
- 27.0 p, after a 120 pt pull + release, extras groups A-E x 3 runs: des, fix (RestoreNil) and all 45 of 45 0 px vs off
  (same run and vs off-1); off vs off 10 of 10 0 px including the home-indicator rows (no bottom cut). Shot loads 4-151.
- A2 at rest with the probes, extras A-E, all vs off: 0 px 5/5 on 27.0 p (load 16-99) and 5/5 on 27.0 f (load 7-15).

## Gap B (A1 reference) under A+B+C
- 27.0 p twelve sizes (all = A+B+C; dist loads 8-147, accepted shots < 175): vs R(s) (native 24·s pt, opsz pinned 24)
  x1.000 on stems and all edges h and v and 13/13 glyph components 0 px at 12/12 sizes; vs native auto opsz x0.945-x1.293
  (s 1.16 h x1.293 / all-edge x1.107, s 1.28 x0.945: C2's numbers again); phase-normalized x0.982-x1.021; D69 vs R(s)
  x1.28-x1.80. all = des 0 px at the 11 valid sizes (des-1.36's retake was a blank launch at load 150-361; all-1.36 valid).

## Pre-existing (cont.)
- B1 (27.0 engine-off hold at s 1.08 differs run to run): NOT reproduced. 27.0 p 5 launches (dist + 4) and 27.0 f 4
  launches: 0 px run to run, p = f 0 px in 4/4 pairs (loads 7-120); s 1.16 control 0 px in 5. gap-B saw 1 of 4.
- 27.0 p holds (load 16-40): s 1.25 / 1.5, all = des: vs R(s) x1.000 (stems + all edges, h v), glyphs 13/13 0 px; vs auto
  opsz x0.889/x0.990/x0.941/x1.012 and x1.039/x1.014/x1.036/x1.004; D69 vs R(s) x1.54-x1.86; per-frame checker 0 of 16-23.
- Harness note: vB/vC runs with -ZTronSpikeCounters 5.5 print nothing (the counter fires after the 6 s shot terminates the
  app); A4 is measured by vcnt.sh (2.5 s tail after the shot).

## Gap C part 1 (cost vs the native reference), run for run
- 27.0 p, 3 interleaved reps (P15-all, N15, P15-off, P25-all, N25, P25-off, T-all, T-off), loads 9-55 (rep 1's P15-off at
  123-161). Busy per changing frame, pull + release windows of 1 s, med / p95 / max (ms):
  - P15 all 2.08/4.61/17.34, 4.22/5.17/30.03, 3.77/4.94/31.06 | N15 3.24/5.25/14.34, 4.10/5.85/13.84, 3.85/5.90/13.11 |
    off 0.55/2.28/12.78, 1.42/2.19/19.90, 1.23/2.56/30.07. Total <= native: med 2/3, p95 3/3, max 0/3.
  - P25 all 3.85/5.79/16.88, 4.01/5.88/29.04, 3.92/5.98/25.31 | N25 4.18/5.83/11.13, 4.06/5.57/12.97, 3.99/5.86/6.50 |
    off 0.53/2.47/21.52, 1.73/2.59/27.24, 1.40/1.89/28.97. Total <= native: med 3/3, p95 1/3, max 0/3.
  - The max is the pull-start frame (pull+0.01-0.03 s: 17-31 ms engine, 20-30 ms off, a 33-42 ms dt in 2 of 3); without
    the first 2 frames of each window: P15 med 2/3 p95 3/3 max 3/3; P25 med 3/3 p95 2/3 max 1/3 (P25-all-3: 19.3 ms at
    release+0.985 s with a 36.4 ms dt; P25-all-1: 14.9 ms at pull+0.51 s). Engine-only spikes 8-15 ms mid-pull in 4 of 6.
  - Increment (all - off medians) 1.5-3.3 ms < native medians 3.2-4.2 in 6 of 6.
- 27.0 p bursts (load 5-7; simctl shots ~0.6 s apart, so 1 pulled frame per fast pull): all 36 sampled pulled frames
  (fast 4, normal 12, 3 s pull 20) worst phase-normalized x1.022; des 8 frames x1.010; D69 x1.42-x1.96 (calibrated).
  Per-frame checker (every frame): 0 off 1:1 of 74 / 71 (fast) and 158 / 156 (normal) magnified frames; D69 72 of 74.
- Harness: the nMag regex of gbholds.py matches inside "qminMag=" (a D69 frame at q 0.667 reads as unmagnified); engine
  counts are unaffected (q 1 parses as 1); vfsum.py uses " nMag=".
- 27.0 p fast pulls (0.3 s, 3 reps, load 5): busy med / p95 / max all P15 2.40-4.13 / 6.84-10.82 / 11.5-28.0, P25 3.24-4.02 /
  7.57-11.05 / 20.5-23.0, T 2.22-3.09 / 4.61-12.04 / 19.9-30.6; off P15 1.44-1.68 / 10.2-13.1, P25 1.16-1.35 / 6.6-13.0,
  T 0.40-1.82 / 11.6-15.7. Hitches (dt > 25 ms) all 6 in 9 runs, off 5 in 9, every one at the pull start.
- 27.0 f after release, A-E x3 (load 4-152): 42 of 45 engine shots 0 px vs off of the same run and vs off-1 (rows above the
  home indicator). Group A run 2 launched at load 136-152: its fix-2 shot caught the release (header rows differ: the pull
  started late), and off-2 differs from off-1 / off-3 by 14476 px (max 128/255, pt x 135-197, y 73-101: the toggle/button
  row) while des-2 = all-2 = off-1: an engine-off nondeterminism. Group A re-run x3 at load < 60 queued (post27c).
- PRE-EXISTING C1 confirmed (27.0 f, engine off): home-indicator rows y 861-866 pt differ between off runs, 6452 px max
  124/255 (groups A and B); 27.0 p showed none in its 15 off runs.
- 27.0 f twelve sizes + holds (load 6-138): the same table as 27.0 p, and every all-<s> PNG is 0 px from 27.0 p's (rows
  186-2579); holds x1.000 vs R(s), 13/13 glyphs; checker 0 of 61 frames off per hold; counters 1/1/1 (off, des, all).
- 27.0 f (AX runtime pref off), 3 reps, load 5-9: P15 all 3.52/4.99/20.03, 3.43/4.38/13.04, 3.61/4.52/13.65 | N15
  4.02/5.51/6.08, 4.08/5.64/6.21, 3.51/4.70/16.34 -> med 2/3, p95 3/3, max 1/3. P25 all 4.19/5.59/14.53, 4.29/5.26/5.98,
  3.92/5.35/12.58 | N25 4.27/9.62/29.02, 4.09/5.42/5.95, 4.23/5.15/5.81 -> med 2/3, p95 2/3, max 1/3. Without the first 2
  frames per window: P15 2/3, 3/3, 2/3; P25 2/3, 2/3, 2/3. Increment all - off 2.2-3.0 < native 3.5-4.3 in 6/6.
- 27.0 f bursts: 32 sampled pulled frames (fast 6, normal 6, 3 s 20) worst pn x1.015, des x1.006, D69 x1.86-x1.96; checker 0 off 1:1 of 75 / 72 (fast), 159 / 159 (normal); D69 73 of 75.

## A5 (held look of untouched kinds), 27.0 p, all vs off at 60 / 120 pt holds, extras groups A-E
- Every changed region lies inside the header: the extras row (pt y 72-116) and the header text (y 201-223 at h60,
  228-256 at h120); content rows 0 px in 10 of 10. Group D (mtk, matover, field): the material over the header text
  changes (14.7k-16.1k px, max 190-229) plus max-1/255 halos inside the material (x 80-153, y 197-261): §11.5 item 5's
  "materials over header text change by construction". Per-item attribution of the extras row is inherited from r3 C8 via
  all = des at holds (post27d).

### A4/A5 end-of-hold + after-fast (p27, load ≤ 18.8)
- endhold r1/r2 all vs off 0 px; off r2 vs r1 0 px. afterfast r1/r2 all vs off 0 px; off-off 0 px.
- counters (content.body/header.builder/header.content) 1/1/1 in all 8 logs (t=0.8/5.5/8.5) = off.

### A5 27.0 f (forced fallbacks), all vs off at 60 / 120 pt holds, groups A-E (load ≤ 13)
- Changed regions only inside the header: extras row (y ≤ 120 pt; 2.1k-12.2k px per pair) and header text / group D material
  (y 201-287 pt); below the header 0 px in 10/10 pairs; home-indicator rows (C1) in 3 of 10 pairs (6452 px, max 124). = 27.0 p.

### Pacing, 27.0 p (pace mode, 10 reps P15 normal all/off, AX pref off, load 9-179 with 1 all run skipped at load > 60)
- Pooled vpool (all dirs, maxload 60): P15 n all 1 drop (first 4 frames) in 9 runs vs off 0 in 10; natives N15/N25 0 in 3+3.
  Fast pulls: all 2/0/0 vs off 2/0/0 (P15), 1 vs 2 (P25), T 3 vs 1; normal P25 all 3/0/1 vs off 1/0/0; T n 3 vs 3+1.
- First pulled frame busy (pfirst.py): engine off P15n 9.8-12.5 ms (10 runs), P25n 21.5-29.0, Tn 21.7-28.3, Tf 22-29; all within
  the same ranges (P15n 4.6-20.7); native font-growth first frame N15 6.0-7.9, N25 3.5-12.0 (p27); f27 off 4.5-20.3 vs native
  1.0-4.4. The pull-start frame is pre-existing (off = all); its native counterpart (scaleEffect, no ZTron) is measured in cost2.
- 27.0 f end-of-hold / after-fast: all vs off 0 px (2+2 runs, home-indicator rows masked), off-off 0 px; counters 1/1/1 (8 logs).

## Warm-up scope (gap-C recipe 2), 27.0 p and f, all (A+B+C) + -ZTronGVWarmScope 1, 6 launches per lane
- 12/12: found at up=2 (n=8 text header / h60, n=29 extras), visit 0.31-1.42 ms + kvo 0.54-5.33 ms (f27 text-1 5.3 ms).
- The walk's root (2 ancestors above the probe's superlayer) is the PARENT of the hops-2 clip container: rootAboveContainer=true,
  rootFrame {0,62,402,778} (viewport-sized) vs container {0,62,402,240} (the header). The found text layer is NOT in the
  container (foundInContainer=false; the container holds 2 layers at rest: C11's "clip container exists only while pulled").
- The root does not hold the outer boundary probe (rootHoldsBoundary=false, -ZTronSpikeRasterBound outer installed).
- So: gap-C's bound "never to an ancestor that also contains the outer probe" holds in 12/12, but a walk confined to §4.2's
  header subtree (the clip container) finds nothing at rest on 27.0. Whether the viewport-sized root also reaches content rows
  is checked with a second diagnostic (GV warmscope2) in all3.
- A4 counters 27.0 p+f (vcnt, 2 runs per config: rest, h60, h120, pull, fast, endhold): content.body / header.builder / header.content = 1/1/1 in 24/24 all and 24/24 off logs per lane; other counters equal within run-to-run noise (chromeLeaf ±2, transform ±2).
- B1 native counterpart (27.0 p, gvnative scaled, plain SwiftUI `.scaleEffect(1.08)` of the 24 pt bold text, no ZTron): 4 launches
  0 px run to run (text present). With D69 itself 0 px in 9 launches here, B1 stays unreproduced -> unclassed.

## Pre-existing XCUI (xpre27, UI lock 10:50:55-10:54:36, load 9.8 -> 5.4, 16 configs, 0 failures; engine absent in every ZTron config)
- PA1 D31 anchor: p27-obs-rest and f27-obs-rest = rest-off + 1 `Other {0,62,0,0}`; p27-obsE-rest (anchor with
  `.accessibilityRepresentation { EmptyView() }`) = rest-off, 0 lines. Native: a plain SwiftUI header lists no such element
  -> ztron defect (fix reproduced on 27.0 p).
- PA2 background idiom: rest-off has `Other {0,0,0,0}` (no background), amb-off `Other {0,-11,402,313}` (ambient); ambE
  (empty representation) removes it (19 vs 20 lines). Native: plain `.background(Color.red)` header lists nothing; the same
  idiom on a native header (gvnative bgidiom) adds `Other {0,62,402,240}` -> ztron defect (ZTron's idiom; SwiftUI keeps an
  element for it natively too, so the fix is the empty representation, not a flag).
- PA3 header container frame: ZTron `.contain` header = `Other {0,62,402,778}` (viewport) at rest; native `.contain` header in
  a ScrollView = `Other {0,62,402,240}` (the header) -> ztron defect (VoiceOver impact still unmeasured).
- PA4 hidden header controls: ZTron hid-off (banner, StartY 600) p27 and f27: switch 1->1, Tap 0->0 (taps do nothing), all
  hittable=true at unclipped frames y 124-128. Native: header scrolled past (gvnative scrolled) -> hittable=false at its real
  off-screen frame y -450; zero-height clipped header (hidden0) -> controls absent -> ztron defect.
- bcoll (snap to collapsed at the first layout, banner): p27-bcoll-off taps work (switch 1->0) because the header stays 52 of
  226 pt visible (earlier walk: image el {154.7,116,92.7,52}); a native ScrollView started past the header shows 0 pt
  (gvnative scrolled) and snapHeader's doc says it is applied at the first layout -> ztron defect.
- p27 vs f27 rest-off trees identical; hid-off differ only by 0.3 pt in the button frame (forced path rounding).

## A6 platform views (vpv, 27.0 p load ≤ 6, 27.0 f ≤ 5; identical numbers on both lanes), all = A+B+C
- TextField: vs the opsz-pinned native field (17·s pt, opsz 17; refo125 / refo15) x1.00 / x1.00 stems and all edges, h / v,
  at s 1.25 and 1.5. vs automatic-opsz native: x1.12 / x1.05 stems (x1.09 / x1.03 all) at s 1.25, x0.96-1.05 at s 1.5.
  vs the resting field (A6 as written): stem x1.09 h at s 1.25 (fails 1.05), x0.99 / x1.03 at s 1.5. D69: x1.38-x1.82.
  Rest (base vs off, base vs all) and restore (after vs base) 0 px.
- UILabel: x1.07 / x1.01 stems vs automatic native at s 1.25 (x1.08 vs rest), x1.02 / x0.99 at s 1.5; draw(_:) view x1.06 /
  x1.00 at s 1.25, x1.02 at s 1.5; no pinned reference measured for them; rest / restore 0 px.

## A9 (a) engine visit + writes per pulled frame (costrec = all + -ZTronGapCCost 1, normal pulls, 3 reps x T / P15 / P25)
- 27.0 p (load ≤ 6): med 0.25-0.41 ms, p95 0.37-0.64, max 0.79-1.49, FIRST pulled frame 0.21-0.38 (warm-up on), 120 redraw
  frames per run (T 40 redraws/s, paragraph 78-80/s). Busy in the same runs med 1.6-3.6, p95 2.9-5.3, max 9.7-20.7 (P15-3: one
  33 ms interval). (a) holds.
- 27.0 f (load ≤ 7): med 0.27-0.36, p95 0.38-0.56, max 0.56-0.81, first 0.17-0.35; busy med 0.9-3.7, p95 2.9-5.4, max 9.4-23.3
  (P25-1: one 33 ms interval). (a) holds.
- Increment vs native (27.0 p, AX on): per-run (all - off) med 1.5-3.3 / p95 2.3-4.1 ms vs native med 3.2-4.2 / p95 5.3-5.9: the
  added busy is below native's own busy in 6/6 runs at med and p95 (gap-C's restated (b) holds); the TOTAL is not (see above).
- C3 (27.0 p, load 6-7, 2 interleaved reps): native paragraph font animation (N25) footprint 18.69/18.81 MB at 0.8 s ->
  21.19/21.25 MB at 6 s (+2.4-2.5 MB after it ends); ZTron engine-off pull P25 18.77 -> 18.60/18.64 (-0.1-0.2). Reproduced
  (gap-C said +2.8-3.4) -> native behaviour (a property of the native reference, no ZTron in it).

## A3 seam lab, A+B+C, seam + UI locks (p27 11:11-11:15 load 4-7; f27 to 11:18 load ≤ 7)
- pull, header text: PASS p27 |seam| 0.167 pt, lateral 0, jumps max 0.13; f27 PASS 0.167 / 0 / 0.07.
- pull, header + content text rows (ctext): PASS p27 0.167 / 0 / 0.04; f27 PASS 0.167 / 0 / 0.06.
- fling-hold (content runs under the collapsed header): summary FAIL on overlap 73.7 / 79.3 pt, as D69 (rxoff 79.3 / 72.0)
  -> §11.5 item 10(c) harness rule; judged by its jumps: all 0.19 (p27) / 0.30 (f27) < 0.5, D69 0.13 / 0.30: engine = D69.

## C part 1 re-run, 27.0 p with the AX runtime pref off (p27ax0, 4 interleaved reps, load 4-6)
- P15 all vs N15: med 4.30/4.04/3.76/4.26 vs 4.18/4.08/4.32/4.20, p95 5.17/5.09/4.89/5.12 vs 5.64/5.41/5.58/5.85, max
  11.1/12.2/18.7/14.6 vs 12.3/6.3/6.4/6.4 -> total <= native: med 2/4, p95 4/4, max 1/4; without the first 2 frames per window
  med 2/4, p95 4/4, max 4/4. Increment (all - off med) 2.11-2.79 < native med 4.08-4.32 (4/4).
- P25 all vs N25: med 4.20/4.41/3.88/4.11 vs 4.34/4.36/3.81/3.77, p95 5.88/5.79/5.68/5.91 vs 5.68/5.96/5.54/5.92, max
  13.2/19.0/11.5/19.3 vs 6.0/6.7/7.0/7.0 -> med 1/4, p95 2/4, max 0/4; skip-2 med 2/4, p95 2/4, max 0/4 (mid-pull max 6.74-7.57
  vs 5.95-7.01, +0-21 %). Increment 2.04-2.98 < native 3.77-4.36 (4/4).
- Verdict: gap-C's "native reference busy is equal to or above the engine's" is REFUTED run for run on 27.0 p (AX on and off)
  and 27.0 f: medians within +1-9 % but not run for run, p95 2/4-4/4, max 0/4-1/4 (the pull-start frame, pre-existing C2, and
  at s 2.5 also mid-pull frames). What holds run for run is the engine's ADDED busy (all - off) < native's busy, 8/8 here.
- C part 2, 27.0 f group A re-run x3 at load ≤ 24 (post27c): des / fix / all vs off 0 px 9/9, off vs off-1 0 px 2/2. With the
  earlier B-E runs: 27.0 f 45/45 engine shots 0 px (the run-2 anomalies were the late launch at load 136-152).
- A5 attribution (27.0 p, post27d, groups A-E at 60 / 120 pt): all (A+B+C) vs des (the verified r3 design) 0 px in 10/10 holds
  (home-indicator rows once). The held look of every untouched kind is r3's, so r3 C8's per-kind attribution carries over.
- Content reach (all3 GV warmscope2, 27.0 p and f, 12 launches): the walk's root holds 5 layers (text header, h60) or 26
  (extras), 0 of them below the header's bottom (y 302) and 0 drawn ones there; the found text layer is the 5th visited; the
  root's PARENT holds the outer boundary probe. So the root is exactly the largest ancestor of the inner probe that does not
  contain the outer probe: the warm-up stays in the header's own layers (gap-C's bound holds, 12/12), but it climbs one level
  above §4.2's clip container, so §5.2's "below the header's clip layer" does not describe it (rule-text delta needed).
- C2 native counterpart (all3 `-ZTronGVNativeScale`, 27.0 p, 3 interleaved reps, load 20-56): a plain SwiftUI `.scaleEffect`
  animated 1 -> s over 1 s in the same header slot (paragraph s 1.5 / 2.5, header-text copy s 1.5), no ZTron pull: first frame
  busy 2.6-2.8 / 0.2-4.1 / 2.0-4.5 ms (med 2.6 / 3.0 / 2.7), every interval 17 ms, 0 drops. ZTron engine-off pull in the same
  runs: P15 4.9-16.0 (med 14.2), P25 4.5-19.7 (12.9, one 36 ms interval), T 10.7-17.3 (16.4); earlier p27 off 9.8-29.0.
  -> ztron defect (native differs ~5x at the first frame). Caveat: the counterpart has no scroll-driven header growth.
- A9 (e) footprint, 27.0 p (2 interleaved reps, load 10-19): engine P25 (A+B+C) 18.94 / 18.88 MB at 0.8 s -> 19.63 / 19.64 at
  6 s (+0.69-0.76 MB after the release) vs native N25 18.63 / 18.58 -> 21.03 / 21.11 (+2.40-2.53): footprint <= native's.
  Heap by type (MallocStackLogging) not run.

## Warm-up with a header WITHOUT SwiftUI text (17.5, all3, -ZTronSeamHeaderText 0, 2 launches, load ~40-60)
- The scratch walk climbs to its cap: up=4, n=120, found=0, visit 3.06 / 3.49 ms. Its root {0,0,393,852} HOLDS the outer
  probe (rootHoldsBoundary=true) and 57 layers, 45 of them below the header (content); none passed isDrawn there, so nothing
  was observed, but the walk crossed gap-C's own bound ("never to an ancestor that also contains the outer probe").
- So the bound is right but the scratch recipe (fixed cap of 4 ancestors, < 400 layers) does not enforce it: the design must
  stop at the first ancestor that contains the outer probe (and skip the warm-up when nothing is found below it).
- HARNESS: vcost.sh's pace mode reused the labels P15-n-{all,off}-1..3 of the native mode in out/p27/cost, so the 27.0 p
  (AX on) P15 engine / off files were overwritten at 10:28-10:34, after their analysis above (numbers stand as recorded).
  p27ax0 is the clean re-run; 17.5 pace uses its own tag (p175pace).
- Increment (all - off) vs native, median AND p95, per run: 27.0 p AX off 8/8 (med 2.04-2.99 vs 3.77-4.36; p95 2.75-3.66 vs
  5.41-5.96), 27.0 f 6/6 (med 2.21-2.99 vs 3.51-4.27; p95 2.57-4.07 vs 4.70-9.62), 27.0 p AX on 6/6 (P15 p95 2.33-2.98 vs
  5.25-5.90 from the pre-overwrite numbers; P25 3.29-4.09 vs 5.57-5.86).

## 17.5 lane (gV-175, all3; from 11:36)
- C part 2 after release, groups A-E x3, home-indicator rows masked (load 5.98-213.77): all 15/15 and fix 15/15 0 px vs off of
  the same run; des (no RestoreNil) 12/15: group E 2 / 2 / 1 px at 1/255 (pt x 165-171, y 81-82) in 3/3 runs -> gap-C's
  cause and fix reproduced. CONFIRMED.
- A2 at rest with probes, groups A-E all vs off: 0 px 5/5 (load 6-9).
- Warm-up scope 17.5 (all3, 6 launches, load ~7-10): found at up=2 (n 8 text / h60, 27 extras); visit 0.74-7.76 ms (ext-2
  7.76), kvo 0.42-1.14; root holds 5 / 24 layers, 0 below the header; root's parent holds the outer probe = 27.0's topology.
- Gap A 17.5 XCUI (UI lock 11:50:36-11:57:52, load 6 -> 11, 44 configs incl. 12 pre-existing, 0 failures): p175 and f175
  (forced) repE and all IDENTICAL to off at rest / h60 / h120 / hid (16/16); des +2 zero-size Other {0,59} / {-49.1,59} /
  {-98.2,59}; in-process walks repE / all IDENTICAL (16/16), des +9 lines; HIT 24 pairs, 0 differ. CONFIRMED.
- Pre-existing 17.5 (q175, engine absent): PA1 obs +1 Other {0,59,0,0}, obsE = off; PA2 rest Other {0,0,0,0}, ambient
  {0,-9.3,393,308.3}, ambE removes it, native idiom +1 {0,59,393,240}; PA3 ZTron container {0,59,393,759} vs native
  {0,59,393,240}; PA4 hid: switch 1->1, Tap 0->0, hittable=true at y 67-72 vs native scrolled hittable=false at y -455,
  hidden0 absent; bcoll: the banner stays 90.7 pt tall (image {116,59,161,90.7}) after snapHeader(to: collapsed) before
  the first layout (27.0 p: 52 pt) -> all ztron defects, same as 27.0.
- Gap B 17.5 (load 6-10): twelve sizes vs R(s) x1.000 stems / all edges h v, 13/13 glyphs 0 px at 12/12; auto opsz
  x0.945-x1.293 (s 1.16 x1.293 / all-edge x1.106); pn x0.984-x1.023; D69/R(s) x1.28-x1.80. Holds s 1.25 / 1.5: x1.000,
  13/13 (all = des); auto x0.889 / x1.039; D69 x1.54-x1.83; counters 1/1/1 (off, des, all); checker 0 of 61 per hold.
- C part 1, 17.5 native reference (AX pref off, 3 interleaved reps, load 6-13): P15 all 3.49/4.43/5.27, 3.67/4.55/5.17,
  3.62/4.47/4.60 vs N15 3.31/4.28/5.03, 3.40/4.44/4.74, 3.51/4.53/4.93 -> total <= native med 0/3, p95 1/3, max 1/3 (skip-2
  0/3, 1/3, 2/3). P25 all 4.06/5.26/5.52, 4.16/5.15/5.38, 4.26/6.10/7.08 vs N25 3.38/4.90/5.41, 3.59/4.76/5.47, 3.55/4.49/5.41
  -> med 0/3 (+16-20 %), p95 0/3, max 1/3. REFUTED on 17.5 too (gap-C's own 17.5 numbers, native 3.6-4.0 vs engine 3.9-4.2,
  already said so). Increment (all - off) med 1.87-3.26 vs native 3.31-3.59, p95 2.07-3.87 vs 4.28-4.90: 6/6 below native.
- Gap B 17.5 bursts (load ≤ 39): all 39 sampled pulled frames (fast 7, normal 12, 3 s 20) worst phase-normalized x1.026
  (norm-all-3); des x1.008; D69 x1.949 (calibration ok). Checker: 0 off 1:1 of 75 / 75 (fast) and 159 / 159 (normal)
  magnified frames; D69 72 of 74. CONFIRMED on 17.5.
- A9 (a) 17.5 costrec (9 runs, load ≤ 14): visit + writes med 0.32-0.44 ms, p95 0.46-0.75, max 0.60-1.61, first pulled
  frame 0.50-1.24 (warm-up on); busy med 1.5-3.6, p95 2.5-5.2, max 6.9-8.6, 0 hitches. (a) holds.
- 17.5 first pulled frame (pfirst, native-mode runs): engine off P15 4.5-5.3 ms, P25 3.0-4.6, T 3.8-4.0; native font growth
  0.5-0.9 (C2 is milder on 17.5 than on 27.0's 10-30 ms).
- A5 17.5 holds A-E all vs off (load ≤ 10): changed regions only inside the header (extras row 2.0k-12.7k px; header text
  / group D material up to y 284 pt), 0 px below the header in 10/10 pairs, home indicator 0.
- 17.5 end of hold / after fast (2+2 runs, load 6-11): all vs off 0 px 4/4, off vs off 0 px. Counters 1/1/1 in all 4 engine
  logs; ENGINE-OFF off-endhold-2 shows header.builder=2 (one extra header builder run at the end of the hold, D69 path):
  pre-existing, checked against the cnt lane below.
- A4 17.5 vcnt (24 launches: rest, h60, h120, pull, fast, endhold x off/all x2; load ≤ 10): content.body 1 and header.content
  1 everywhere; header.builder = 2 in 3 launches (endhold-all-1, fast-all-2, rest-off-1), already at the first sample
  (t 0.8-2.0 s, before any pull) and unchanged after the pulls / holds; with the endhold lane's off-endhold-2: 4 of 32
  launches, engine on and off alike. Pulls, holds and releases add 0 evaluations in every launch -> A4 holds; the launch-time
  double header-builder run on 17.5 is pre-existing (C6, unclassed: no native counterpart measured; 0 of 48 on 27.0).
- A6 17.5 (vpv, load ≤ 6): TextField vs opsz-pinned field x1.00 / x1.00 stems and all edges at s 1.25 and 1.5; vs automatic
  native x1.12 / x1.05 (s 1.25), x0.96-1.05 (s 1.5); vs the resting field x1.09 / x1.02 (s 1.25), x0.99 / x1.03 (s 1.5) = 27.0.
  UILabel x1.07 / x1.01 vs automatic (s 1.25), draw(_:) view x1.05 / x1.00; rest / restore 0 px for all three.
- C2 17.5 (cost2, 3 interleaved reps, load 5-33): engine-off first pulled frame P15 3.8-5.4 ms (med 4.6), P25 4.4-8.0 (6.9),
  T 3.8-6.1 (5.1) vs native .scaleEffect 0.9-1.9 (med 0.9 / 1.3 / 0.9); 0 drops either -> ztron defect on 17.5 too (4-5x,
  milder than 27.0).
- C3 / A9 (e) 17.5 (2 interleaved reps, load 15-36): native N25 17.69 / 17.86 MB -> 26.88 / 26.50 at 13 s (+8.6-9.2 MB, gap-C
  +8.2-8.6) -> native behaviour, reproduced. Engine P25 (A+B+C) 18.13 / 17.99 -> 24.50 / 25.11 (+6.4-7.1 at 13 s; +7.2-7.6
  at 6 s); engine-off +0.9-1.0. Footprint <= native's in 2/2; the engine's own residue over off is +5.5-6.2 MB (glyph cache /
  allocator pages per gap-C; heap by type not run).
- A9 (c) 17.5 fast + normal (vcost, 3 interleaved reps x T / P15 / P25 x all / off / allc + native N15 / N25, load 5-38):
  0 drops in every run and config (dt 17 ms throughout). First pulled frame busy: fast all med 6.1 / 5.5 / 5.7 ms (P15 /
  P25 / T) vs off 5.7 / 4.9 / 5.7; normal all 4.5 / 4.9 / 7.0 vs off 4.9 / 3.7 / 3.9; native font growth 0.8 / 0.8. (One
  interleave gap: P15-f-all-3 12:33:32 -> P15-f-off-3 12:36:15 while the A7 lane held the device mutex; load 7.0 / 5.0.)
- A7 17.5 per-frame staleness (va7: hold 120 pt, header text + field + uilabel, -ZTronVerifyFrames 0.5,7.5; text tick 1 s,
  text appear 1 s, auto width change, rotation at 2 s and back at 5 s, dark mode at ~3 s and back at ~6 s; load 5-7):
  all (A+B+C) 0 blur / 0 over of 428-430 magnified frames per run, platform layers 0 / 0, in 10/10 runs (2 per scenario);
  off (D69) 424-428 of 426-431 at q 0.667 (the calibration). Third all round cut (lane stopped; it shared the device
  mutex with the cost lane and was stopped at 12:36 to keep that lane's interleave).
- A10 (scope gate) on the combined tree: check-uikit-scope.sh 5 violations, all D76 files (ScalingHeader/UIKit:
  GapAProbe.swift import + representable, HeaderRasterDensity.swift import + 2 representables): the gate still admits only
  Gesture/UIKit; §4.7 / §4.8's extension (F2 / F3) is not in the prototype (= §11 C17). Coverage not run.

## Retry, 2026-11-07 (same build all3 / dd, same simulators gV-27 / gV-175; scratch tools in gV2/, saved in gap-V-tools.tgz)
- 17.5 seam lane s175 (seam + UI locks 11:43-11:51, load 10-153), seamcheck: pull text all PASS 0.167 / 0 / jumps 0.14;
  pull text D69 PASS 0.167 (overlap 0.167) / 0 / 0.03; pull text + ctext PASS 0.167 / 0 / 0.03; rotate-hold hh120 PASS
  0.167 (overlap 0.087) / lateral 0.307 / 0.13; width-hold hh60 PASS 0.167 / 0.269 / 0.07; banner refit PASS 0.5 / 0 / 0.11;
  fling-hold all overlap 71.167, jumps 0.13/0.13/0.09 = D69 overlap 71.167, 0.13/0.13/0.07 (lab FAIL by construction).
  Flicks (checker q outside 0.98-1.02): all 0 of 267; off 230 of 267; all + field,uilabel 8 of 267; off + extras 230.
- Flick reproduction fl175 (seam + UI locks 12:00-12:27, load 4-285): all-x 7 / 11 / 13 of 287-289, des-x 6 / 9 / 9 of
  289-290. Every counted frame: platform layers (nPlat 2), q 1.07-1.21 over-dense, frames with drawn s 1.08 / 1.20 / 1.31 at
  each flick start; q*s = 1.20 / 1.31 / 1.40 = the next frame's s. Plus 18-38 frames at q 1.01-1.02. -> 17.5 defect of r3.
- 17.5 A5 re-run p175bc (B, C at h60 / h120, off / des / all interleaved x3, load 87-176, retakes above 175): off 0 px run
  to run; Canvas text (C, pt x 239-309) and drawingGroup text (B, x 292-352) bimodal with the engine: changed launches vs
  off (with the 2026-11-04 shots) des C60 2/4, C120 2/4, B60 2/4, B120 4/4; all 1/4, 3/4, 1/4, 3/4; changed = 1636-2752 px,
  up to 247/255, ink and mid-tone counts within 1-11 % of D69's (not crisper).
- 27.0 p A7 (va7, load 13-56, one off run at 96): all 0 of 404-432 magnified frames off 1:1 at |q-1| > 0.005 in 15/15
  runs, platform 0; off 119-432 (width-off-1 cut to 139 frames by a 3 min host stall). 27.0 f A7 (load 7-15): all 0 of
  428-432 in 15/15; off 422-430.
- PA5 pixels: 27.0 p engine off (load 11-15) collapsed start = red banner 52 pt (pt y 116-168) 2/2, StartY 600 = 0, rest
  226; 18.6 (gV-186, created and deleted, load 111-153) collapsed = 0 pt 2/2 (gap-A's 18.6 observation reproduced).
- HARNESS: a zsh launch with an unquoted "$A" passed all arguments as one (bcoll27, discarded); re-run with ${=A}.
