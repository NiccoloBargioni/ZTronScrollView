# cost-K: D76 engine main-thread cost vs native SwiftUI (2026-11-07, session d65ceda0, label cost-K)

Outcome: **open**. The engine's total busy per pulled frame is at parity with native on 27.0 (preferred and forced),
within the run-to-run noise, but not ≤ native run for run; on 17.5 it stays above the paragraph-only native (N) by about
+10–20 % at P25 and is ≤ the both-texts native (NT). The pull-start frame and the drops on 27.0 are dominated by a
pre-existing engine-off defect (C2). The micro-cuts K2/K4/K5/K6 are real (profile) but below the busy meter's noise.

## 1. Setup

- Scratch worktree at 72ca7fc + gap-V.patch (the A+B+C engine = `ALL` = FIX2 + `-ZTronGapA repE -ZTronGapCRestoreNil 1
  -ZTronGapCWarm 2`), Debug build (forced lane needs DEBUG), own simulators k-27 (27.0, iPhone 18 Pro) and k-175 (17.5,
  iPhone 15 Pro), one booted at a time, ApplicationAccessibilityEnabled 0, appearance light.
- Busy meter: `GapCBusyMeter` (run-loop observers + display link), per frame t / dt / busy; windows = 1 s (normal) or
  0.3 s (fast) after pull start and release start. Drop = a frame interval > 25 ms in the windows.
- References (all interleaved run for run, ABAB, every run's 1-min load recorded, runs ≥ 30 discarded):
  - **N15 / N25** = `-ZTronGapCNativePara s`: native SwiftUI paragraph grown to 15·s inside the seam lab (the reference
    the gap lanes used; the title is not grown, so N draws one text per frame).
  - **NT15 / NT25** = `-ZTronScreen costnative -CKNS s -CKNWhat all`: a native SwiftUI header whose title (24·s bold) and
    paragraph (15·s) are both re-laid out per frame: the same two magnified texts the engine keeps crisp.
  - **NSV25** = the same native header inside a native `ScrollView`, header height 240·s.
  - **off** = engine absent (D69's rendering), same pull.
- Time Profiler attach (`xctrace record --attach`, 1 ms samples, main thread), time base = a 3 ms marker spin printed
  as COSTMARK; phases by symbol (attr.py): engine, display (blit / glyph / other), SwiftUI graph (s.graph), SwiftUI
  render, CA commit, UIKit, KVO, debug, meter.

## 2. Attribution (ms per pulled frame, profiled, normal pulls, pull at 6 s = after C2's window)

27.0 preferred (p27prof r1, load 9–28), window median busy / profiled ms and phases:

| run | busy med / p95 | display (blit+glyph+other) | s.graph | engine | kvo | ca.commit | debug | start |
|---|---|---|---|---|---|---|---|---|
| P25 all | 3.83 / 5.46 | 2.29 (1.19+0.57+0.53) | 0.64 | 0.25 | 0.10 | 0.17 | 0.06 | 2.9 |
| N25 | 4.38 / 5.96 | 1.74 (0.96+0.42+0.36) | 2.02 | – | – | 0.09 | – | 4.4 |
| NT25 | 4.13 / 5.82 | 1.46 (0.62+0.55+0.29) | 2.16 | – | – | 0.09 | – | 3.9 |
| P25 off | 1.29 / 1.48 | 0.02 | 0.49 | – | – | 0.03 | 0.12 | 1.2 |
| P15 all | 3.06 / 4.35 | 1.51 (0.64+0.51+0.36) | 0.51 | 0.33 | 0.10 | 0.12 | 0.08 | 2.4 |
| N15 | 3.56 / 5.39 | 1.27 (0.61+0.31+0.35) | 1.44 | – | – | 0.12 | – | – |
| P15 off | 1.46 / 2.28 | 0.03 | 0.74 | – | – | 0.13 | 0.18 | 1.6 |

17.5 (p175kprof, 2 reps pooled, load 7–14):

| run | busy med / p95 | display | s.graph | engine | kvo | ca.commit | debug | start |
|---|---|---|---|---|---|---|---|---|
| P15 all | 3.90 / 5.35 | 1.71 (0.81+0.38+0.52) | 0.76 | 0.41 | 0.19 | 0.33 | 0.13 | 5.5 |
| P15 K | 3.87 / 5.25 | 1.73 (0.80+0.35+0.58) | 0.63 | 0.42 | 0.18 | 0.28 | 0.04 | 5.4 |
| N15 | 3.29 / 5.39 | 1.30 (0.65+0.29+0.37) | 1.30 | – | 0.03 | 0.26 | – | 4.2 |
| P15 off | 1.62 / 2.69 | 0.01 | 0.76 | – | – | 0.26 | 0.10 | 3.1 |
| P25 all | 3.73 / 5.55 | 1.95 (1.12+0.40+0.43) | 0.61 | 0.35 | 0.15 | 0.18 | 0.03 | 5.5 |
| P25 K | 4.15 / 5.49 | 2.37 (1.36+0.47+0.54) | 0.57 | 0.36 | 0.18 | 0.21 | 0.03 | 4.6 |
| N25 | 4.16 / 5.75 | 1.79 (0.97+0.42+0.39) | 1.51 | – | 0.03 | 0.26 | – | 5.2 |
| P25 off | 1.61 / 2.86 | 0.01 | 0.80 | – | – | 0.23 | 0.05 | 3.4 |

Mid-pull buckets (s 1.25 / 1.5 / 2.5) carry the same split (display grows with s: 27.0 P25 s2.5 display 2.67 vs N 2.00;
the engine saves SwiftUI's text layout: s.graph 0.50 vs 2.25).

What the engine costs and saves, per frame:
- (i) **engine-off excess over native**: the off path itself is ≈1.3–1.6 ms (SwiftUI graph 0.5–0.8, the header chrome's
  per-frame bodies, render 0.1–0.25, DEBUG diagnostics 0.05–0.18, the meter 0.1–0.2) — every native reference carries
  its own graph cost too (N's s.graph 1.3–2.0 includes its text layout). **C2** (below) is the off path's big defect.
- (ii) **engine increment** over off: display of the two raised layers at native·s (both texts redrawn every frame:
  1.5–2.4 ms), the visit 0.12 ms (17.5), `setContentsScale` KVO will/did-change 0.18 (17.5) / 0.10 (27.0), the
  HeaderRasterTick effect + layout pass, minus nothing on the SwiftUI side (the stretch is a transform; no text layout).
- Native's equivalent work is a SwiftUI text re-layout (s.graph +1.0–1.5) plus the same display redraw of one (N) or two
  (NT) texts. N redraws only the paragraph: the engine's title redraw (≈0.3–0.6 ms at 17.5) is the main structural
  excess vs N; vs NT the display work is equal and the engine saves the layout.
- Engine visit detail (17.5, 4 runs): `setContentsScale` 51 of 114 ms (41 of it KVO will/did-change for the engine's own
  observer), `isDrawn` string compares 11, `isOneToOne` + `snapRect` 10, filters 11; `GapA.log` re-parsed the process
  arguments on every apply (0.08 ms/frame — a spike-harness artifact, fixed in K2).

### C2 — pre-existing pull-start spike (engine off too)

- 27.0 p/f: the first pull ≤ 2 s after the seam lab appears costs 12–25 ms on the pull-start frame with the engine **off**
  (and on: K 12.5–22.2, all 9.4–22.4, off 11.3–22.9 in this session's 1 s-pull runs) vs native N 2.4–5.8. At a pull 3 s
  or later after appear: off 1.3–1.4, engine K 1.7–4.7 vs N 2.6–3.9.
- Profiled: the frame is SwiftUI's first-change work for ZTron's attribute value types: `AnimatableAttributeHelper.update`
  → `swift_dynamicCast` / `getAssociatedTypeWitnessSlow` → `swift_conformsToProtocol` scans, `makeViewList` /
  `DynamicViewList` / `_forEachField`, and AttributeGraph layout descriptors built on a background thread
  (`TypeDescriptorCache::drain_queue`). `AG_ASYNC_LAYOUTS=0` makes it worse (17.5 19.6–23.1 ms).
- 17.5: off 4.5–5.4 at 1 s, 2.3–3.7 at 4 s; native 3.1–3.9.
- It causes the drops: 20 P25 normal pulls 1 s after appear, 27.0 p: K 5 drops (4 on the pull-start frame) vs N 0.

## 3. Cuts (all flags in the scratch worktree; same 1:1 per-frame mapping, no new UIKit API)

| cut | flag | mechanism |
|---|---|---|
| K1 | `-ZTronSpikeRasterPhase layout` | engine writes only in the layout pass (no tick-phase writes) |
| K2 | `-ZTronCostFast 1` | one `isOneToOne` per layer per pass (reused for the filter decision), store bytes counted only for cost/log runs, container lookup without the ancestor `Set`, `GapA.log` read once |
| K4 | `-ZTronCostLazyDebug 1` | DEBUG only: `ResizeJumpMonitor` keeps the inputs and computes the normalized centre and the description only for a jump test |
| K5 | `-ZTronCostNoFade 1` | a fade that draws nothing gets a constant `HeaderLiveInput`, so its Animatable modifier's body is not re-run per frame (overlay stays installed, empty) |
| K6 | with `-ZTronCostFast 1` | KVO on `contentsScale` with options `[]` (no old/new boxing on every write, ours included); the observer reads the layer's value |

K = K2+K4+K5+K6. KL = K + K1.

Measured (busy med per run, interleaved, load < 30):
- Profile (17.5, 2 reps): debug 0.13 → 0.04, s.graph 0.76 → 0.63 (P15), engine 0.41 → 0.42 (visit work moved below the
  1 ms sampling resolution), kvo 0.19 → 0.18. Net ≈ 0.1–0.2 ms/frame, below the busy meter's run-to-run spread (±0.4).
- 17.5 normal, two batches (p175cut, p175k2): K vs N med ratio P15 −11/+3/+5 %, −7/+68/+15 %; P25 +11/+6/+6 %,
  +22/+11/+12 %; all in the same batches P15 +6/−5/−8 %, −15/+24/+29 %; P25 +15/+6/−1 %, +16/0/+12 %. Not separable.
- 17.5 fast: K P15 3.34/3.42/3.43 vs all 4.19/3.99/3.93 (K better 3/3) vs N 2.85/3.26/2.54 (fail), NT 3.41/4.07/4.26
  (pass 3/3). P25: K 4.22/3.34/2.03 vs all 4.46/4.30/4.40, N 3.60/3.32/2.32, NT 3.90/4.25/4.33.
- K1 (layout-only) on 17.5: P25 +6..+11 % vs N (all +14..+18 %) in the baseline batch, −6..+14 % in the cut batch; its
  start frame is not better; it changes §4.5's timing (tick phase gone) and is not taken without the checker/seam rows
  on every lane — not recommended.

## 4. Cost table

Busy ms per pulled frame, ranges over 3 interleaved reps (load < 30 per run; `all` = engine before cuts, `K` = after
cuts, `off` = engine absent). Lanes: p175k2 = 17.5, p27k = 27.0 preferred, f27k = 27.0 forced, pull 1 s after launch
(inside C2's window); l27 = 27.0 preferred with the pull at 4 s (after C2's window). n = normal 1 s pull, f = fast 0.3 s.

```
## p175k2:n
P15 N   n3 med 2.50-3.49 p95 4.16-5.32 max 5.9 start 2.1-4.5 drops 0 load 9-15
P15 NT  n3 med 3.68-4.02 p95 4.78-5.05 max 9.9 start 6.1-9.9 drops 0 load 8-13
P15 off n3 med 0.98-1.32 p95 1.17-1.92 max 6.0 start 3.9-6.0 drops 0 load 8-14
P15 all n3 med 2.95-4.06 p95 3.58-5.64 max 6.9 start 4.6-5.6 drops 0 load 7-18
P15 K   n3 med 3.23-4.21 p95 4.33-5.33 max 7.6 start 4.9-7.6 drops 0 load 9-17
P25 N   n3 med 3.19-3.52 p95 4.97-5.30 max 9.2 start 2.8-4.9 drops 0 load 8-14
P25 NT  n3 med 4.23-4.24 p95 5.39-6.00 max 14.3 start 6.6-14.3 drops 0 load 7-18
P25 off n3 med 0.90-1.09 p95 1.16-1.40 max 5.1 start 4.3-5.0 drops 0 load 7-14
P25 all n3 med 3.51-3.77 p95 4.81-7.09 max 22.2 start 2.1-5.6 drops 0 load 8-11
P25 K   n3 med 3.75-3.91 p95 5.17-5.51 max 7.2 start 4.0-7.2 drops 0 load 8-11
## p175k2:f
P15 N   n3 med 2.54-3.26 p95 4.11-5.11 max 6.1 start 2.2-4.5 drops 0 load 12-15
P15 NT  n3 med 3.41-4.26 p95 5.25-7.31 max 8.4 start 6.6-8.4 drops 0 load 10-13
P15 off n3 med 1.24-1.38 p95 3.61-5.53 max 8.1 start 5.1-8.1 drops 0 load 11-15
P15 all n3 med 3.93-4.19 p95 4.89-5.38 max 8.3 start 4.4-8.3 drops 0 load 12-16
P15 K   n3 med 3.34-3.43 p95 4.76-5.80 max 6.2 start 5.3-6.2 drops 0 load 12-16
P25 N   n3 med 2.32-3.60 p95 4.84-6.51 max 6.6 start 2.4-3.7 drops 0 load 9-15
P25 NT  n3 med 3.90-4.33 p95 6.07-7.61 max 11.3 start 9.2-11.3 drops 0 load 13-16
P25 off n3 med 0.88-1.56 p95 2.88-5.83 max 6.3 start 5.2-6.3 drops 0 load 12-14
P25 all n3 med 4.30-4.46 p95 5.95-8.93 max 9.6 start 4.2-6.0 drops 0 load 9-16
P25 K   n3 med 2.03-4.22 p95 4.11-5.77 max 8.1 start 1.9-8.1 drops 0 load 9-16
## p27k:n
P15 N   n3 med 3.43-4.20 p95 5.16-5.93 max 6.6 start 3.9-4.1 drops 0 load 6-17
P15 NT  n3 med 3.84-4.31 p95 5.64-5.85 max 7.3 start 4.1-5.4 drops 0 load 6-15
P15 off n3 med 1.09-1.60 p95 2.20-2.45 max 38.8 start 12.9-21.5 drops 2 load 7-16
P15 all n3 med 3.45-4.04 p95 5.19-7.45 max 199.0 start 9.4-22.4 drops 4 load 6-20
P15 K   n3 med 3.50-3.86 p95 4.79-5.49 max 21.2 start 17.1-21.2 drops 0 load 6-19
P25 N   n3 med 3.88-4.39 p95 5.56-5.99 max 75.6 start 5.2-75.6 drops 2 load 6-27
P25 NT  n3 med 3.39-4.32 p95 5.35-6.13 max 7.2 start 4.1-4.8 drops 0 load 6-23
P25 NSV n3 med 4.37-4.60 p95 6.02-10.79 max 42.3 start 4.5-42.3 drops 2 load 6-14
P25 off n3 med 1.24-1.67 p95 2.16-2.25 max 20.6 start 12.1-20.6 drops 1 load 6-24
P25 all n2 med 3.56-4.05 p95 5.61-5.80 max 20.3 start 17.3-20.3 drops 1 load 6-13
P25 K   n3 med 3.64-3.89 p95 4.96-5.84 max 14.9 start 6.4-14.9 drops 0 load 6-29
## p27k:f
P15 N   n3 med 1.76-3.58 p95 4.25-5.16 max 5.2 start 1.8-4.7 drops 0 load 7-21
P15 NT  n3 med 3.68-4.88 p95 5.79-6.88 max 83.8 start 4.1-83.8 drops 1 load 7-17
P15 off n3 med 1.24-1.48 p95 3.36-4.09 max 14.9 start 12.7-14.9 drops 0 load 7-18
P15 all n3 med 3.27-4.38 p95 4.97-5.25 max 18.6 start 12.8-18.6 drops 1 load 7-25
P15 K   n3 med 2.96-3.71 p95 4.86-5.04 max 20.5 start 12.5-20.5 drops 0 load 7-22
P25 N   n3 med 2.45-4.36 p95 3.34-6.46 max 10.4 start 1.8-10.4 drops 0 load 7-28
P25 NT  n3 med 3.97-4.39 p95 5.75-10.67 max 14.7 start 4.1-14.7 drops 1 load 7-27
P25 off n2 med 1.55-1.56 p95 3.42-4.20 max 22.9 start 13.8-22.9 drops 0 load 7-12
P25 all n3 med 3.39-3.76 p95 6.02-16.34 max 21.7 start 14.1-21.7 drops 3 load 8-15
P25 K   n3 med 2.24-4.00 p95 5.26-9.05 max 12.5 start 3.7-12.5 drops 1 load 8-17
## f27k:n
P15 N   n3 med 3.80-4.16 p95 4.95-5.72 max 6.6 start 4.4-5.3 drops 0 load 5-7
P15 NT  n3 med 3.47-4.33 p95 5.66-5.90 max 8.2 start 3.3-4.0 drops 0 load 5-6
P15 off n3 med 1.11-1.52 p95 1.59-2.67 max 20.6 start 17.3-20.6 drops 1 load 5-6
P15 all n3 med 3.36-3.75 p95 4.94-5.62 max 21.4 start 5.9-21.4 drops 1 load 5-7
P15 K   n3 med 3.72-3.79 p95 4.71-5.50 max 22.7 start 6.4-22.7 drops 2 load 5-7
P25 N   n3 med 3.65-4.32 p95 5.29-5.96 max 8.2 start 3.6-4.8 drops 0 load 6-8
P25 NT  n3 med 3.94-4.22 p95 5.77-6.29 max 16.0 start 3.3-6.0 drops 1 load 5-7
P25 off n3 med 0.48-1.41 p95 1.91-2.13 max 15.4 start 11.3-15.4 drops 0 load 6-8
P25 all n3 med 3.46-3.88 p95 5.54-5.83 max 21.3 start 13.5-21.3 drops 0 load 6-8
P25 K   n3 med 3.52-4.02 p95 5.05-6.03 max 22.2 start 17.2-22.2 drops 3 load 6-8
## f27k:f
P15 N   n3 med 2.41-3.78 p95 5.41-6.37 max 6.6 start 3.8-5.1 drops 0 load 6-10
P15 NT  n3 med 3.40-3.93 p95 5.59-6.89 max 8.0 start 2.9-5.0 drops 0 load 8-11
P15 off n3 med 1.13-1.55 p95 2.23-4.14 max 12.9 start 1.8-12.9 drops 0 load 8-12
P15 all n3 med 3.06-4.12 p95 4.97-5.64 max 22.5 start 16.1-22.5 drops 2 load 6-10
P15 K   n3 med 3.00-3.70 p95 4.74-5.92 max 18.9 start 18.1-18.9 drops 1 load 6-10
P25 N   n3 med 3.61-3.85 p95 5.17-6.33 max 18.0 start 3.0-5.8 drops 1 load 5-11
P25 NT  n3 med 2.19-4.03 p95 5.59-8.40 max 16.9 start 3.0-3.9 drops 1 load 5-10
P25 off n3 med 0.73-1.50 p95 2.26-3.46 max 18.7 start 10.7-18.7 drops 2 load 5-10
P25 all n3 med 3.35-4.16 p95 7.47-11.22 max 17.2 start 10.9-392.5 drops 0 load 5-11
P25 K   n3 med 3.26-3.45 p95 6.30-8.11 max 19.1 start 14.1-19.1 drops 0 load 5-11
## l27:n
P15 N   n3 med 3.94-4.41 p95 5.61-6.16 max 7.8 start 2.6-3.6 drops 0 load 8-11
P15 NT  n3 med 3.14-4.16 p95 5.28-6.29 max 9.0 start 3.8-4.3 drops 0 load 7-10
P15 off n3 med 0.89-1.22 p95 1.60-1.89 max 3.5 start 1.2-1.4 drops 0 load 7-9
P15 all n3 med 3.21-4.45 p95 4.92-5.92 max 7.5 start 2.2-3.2 drops 0 load 7-10
P15 K   n3 med 4.02-4.35 p95 5.35-5.94 max 8.6 start 1.7-2.5 drops 0 load 8-12
P25 N   n3 med 3.68-4.46 p95 5.70-5.93 max 7.3 start 2.7-3.9 drops 0 load 7-9
P25 NT  n3 med 3.61-3.96 p95 5.51-5.94 max 20.1 start 2.9-4.5 drops 1 load 7-9
P25 off n3 med 1.22-1.23 p95 1.95-2.11 max 4.3 start 1.4-2.0 drops 0 load 8-9
P25 all n3 med 3.73-3.90 p95 5.50-7.04 max 59.3 start 3.1-3.7 drops 2 load 7-9
P25 K   n3 med 3.95-4.11 p95 5.51-6.04 max 7.0 start 2.0-4.7 drops 0 load 8-9
```

17.5 with the pull at 4 s (l175; C2 on 17.5 is small, the start excess here is the engine's first raise):

```
## l175:n
P15 N   n3 med 3.25-3.57 p95 4.15-5.26 max 6.2 start 3.5-4.6 drops 0 load 6-12
P15 NT  n3 med 3.51-4.27 p95 4.38-5.49 max 7.4 start 3.1-4.9 drops 0 load 5-29
P15 off n3 med 1.13-1.42 p95 1.40-2.25 max 5.6 start 2.4-3.4 drops 0 load 5-27
P15 all n3 med 2.98-4.08 p95 4.37-5.13 max 6.8 start 4.5-6.5 drops 0 load 6-11
P15 K   n3 med 3.17-3.71 p95 4.36-4.63 max 5.5 start 4.6-5.5 drops 0 load 6-14
P25 N   n3 med 3.27-4.00 p95 4.86-5.66 max 9.9 start 3.5-4.1 drops 0 load 7-24
P25 NT  n3 med 4.20-4.50 p95 5.65-5.85 max 7.3 start 1.9-4.9 drops 0 load 7-18
P25 off n3 med 1.14-1.26 p95 1.59-1.99 max 3.6 start 3.1-3.6 drops 0 load 7-16
P25 all n3 med 2.40-4.37 p95 5.06-5.78 max 9.3 start 4.4-9.3 drops 0 load 7-21
P25 K   n3 med 3.79-4.05 p95 5.30-5.49 max 8.8 start 3.2-4.4 drops 0 load 8-27
```

Drops (A9 (c), 27.0 p, P25 normal, 20 pulls per config, alternating):
- pull 1 s after appear (d27): K 5 drops (4 on the pull-start frame = C2), N 0; K med-of-med 3.82, start med 16.6 (max 21.4)
  vs N 4.15 / 3.9 (max 5.1); loads ≤ 27.
- pull 4 s after appear (dl27): K 0 drops, N 2 (one run with a native stall, start 32.4); K med-of-med 3.86, start med 3.0
  (max 7.2) vs N 4.15 / 3.6; loads ≤ 27.

Outliers kept in the table, not discarded (loads < 30): 27.0 p P15 all r2 max 199 ms (d3), 27.0 f P25 fast all r3 start
392.5 ms, 17.5 P15 KL r1 171 ms, N25 r3 75.6 ms, NSV25 42.3 ms: host stalls hitting engine and native runs alike.

## 5. Regression rows on the cut build (all+KF vs all; KF = K's flags)

KF = `-ZTronCostFast 1 -ZTronCostLazyDebug 1 -ZTronCostNoFade 1` (K2+K4+K5+K6). reg.sh / regsum.py, own sims, load < 175
per shot. Pixel comparisons exclude rows above 62 pt and, on 27.0, the home indicator rows (y ≥ 2560 px: the adaptive home
indicator differs between launches, also base vs base, as gap-V noted on 17.5).

| row | 17.5 | 27.0 p | 27.0 f |
|---|---|---|---|
| A1 twelve sizes (s 1.04–1.48 held), all vs all+KF | 12/12 0 px | 12/12 0 px | 12/12 0 px |
| A1 per-frame checker, fast + normal P15 + normal P25 pulls, ×2 | 0 of 788 magnified frames off 1:1 | 0 of 781 | 0 of 771 |
| A2 groups A–E after pull + release, off+KF vs all+KF | 0 px ×5 | 0 px ×5 | 0 px ×5 |
| A2 groups A–E at rest with probes vs off after | 0 px ×5 | 0 px ×5 | 0 px ×5 |
| A4 content.body / header.builder / header.content: rest, h60, pull, fast, end-of-hold, off+KF and all+KF | 1/1/1 all | 1/1/1 all | 1/1/1 all |
| A6 field / UILabel / draw view at holds 60 / 120, all vs all+KF | 0 px ×6 | 0 px ×6 | 0 px ×6 |
| A8 container lookups (GapA log, pull P15, pull P25, hold 120) | hops 2, 0 misses, 0 refusals | same | same |
| SwiftUI `contentsScale` resets re-applied by the K6 observer | none (17.5 has none) | 91, 0 frames off | 91, 0 frames off |
| A3 seam rows | not run: UI lock held by PICKER-s2 from 16:53 | see below | not run |

A1 / A2 / A6 being 0 px against the uncut engine means the gap-V rows carry over unchanged (the cuts change work, not
decisions). A3: see the end of this file.

## 6. Next experiments

1. C2: the pull-start frame is the dominant excess on 27.0 (12–25 ms vs native 3–6) and the cause of the drops.
   Prewarm the header chrome's attribute types at rest without a visual change (e.g. one off-screen evaluation of the
   same Animatable modifier chain at appear + idle), or merge HeaderFadeOverlay / HeaderStretchEffect / HeaderStretchClip
   / HeaderRasterTick into one modifier with one animatable value type, then re-measure the 1 s-after-appear pull.
2. Title redraw: the engine redraws both texts every frame at native·s (the native N redraws only the paragraph). No
   cut is acceptable that steps or delays the density (crispness first). The reference that draws the same visual
   (NT) is matched or beaten; the N comparison stays open by construction unless the user accepts NT as the reference.
3. KVO: the engine's own writes pay 0.1–0.18 ms/frame of Foundation will/did-change notifications. A cheaper
   equivalent (observe only while a reset is possible, or check-and-repair in the layout pass) changes §4.5's synchronous
   re-apply: needs the C13 resets (27.0 animation ends, text change, resize) re-proven 0 frames off.
4. Release build: the DEBUG diagnostics (ContentTransform's jump monitor, render counters) cost 0.05–0.18 ms/frame on the
   off path; the forced lane needs DEBUG, so p and 17.5 could be re-measured in Release for the shipping number.

## 7. A3 seam rows on the cut build (scenario token `kcut` = KF on top of gap-V's `gall`; seam + UI locks)

27.0 p (k-27, 18:42–18:47, load 5–30):

| scenario | result |
|---|---|
| fixed-rest-stretch-pull-text | PASS: seam 0.167 / 0.167, lateral 0, jumps 0.11 |
| fixed-rest-stretch-pull-text-ctext | PASS: 0.167 / 0.167, lateral 0, jumps 0.09 |
| fixed-rest-stretch-rotate-hold-text-hh120 | PASS: 0.167 / 0.103, lateral 0.416, jumps ≤ 0.11 |
| fixed-rest-stretch-width-hold-text-hh60 | PASS: 0.167 / 0.167, lateral 0.337, jumps 0.07 |
| aspect-rest-stretch-pull-refit-appbanner-text | PASS: 0.5 / 0.167, lateral 0, jumps 0.07 |
| aspect-rest-stretch-fling-hold-text | prints FAIL: overlap 78.2 pt = the documented geometry case (header holds its collapsed 64 pt while content scrolls under it; gap-V: 71.3 pt), jumps 0.24 / 0.24 / 0.07 < 0.5 → passes by the lab's own rule |

27.0 f: not run (locks re-taken by PICKER-s2 and the s7 builder within seconds of release).

## 8. What d76-magnified.md must change (proposal; d76-magnified.md itself not edited)

- §4.4 / §4.5 (mechanism): fold K2 + K6 into the engine as written behaviour, not flags: one `isOneToOne` per layer per
  pass reused for the filter decision; store-bytes accounting only in diagnostics; the container lookup without an
  ancestor set; every launch flag read once; KVO on `contentsScale` with no old/new values (the observer reads the
  layer's value; still synchronous, still ignores the engine's own flagged writes). K5 belongs to the header chrome
  (HeaderFrameModifier): a fade that draws nothing gets a constant input. K4 is DEBUG-only (ContentTransform).
- §4.10 (cost): replace the estimate with the measured split: engine increment over D69 = display of the raised texts
  (1.5–2.4 ms/frame, the same work as native's re-layout + redraw) + visit 0.1 + KVO 0.1–0.18; the engine removes
  SwiftUI's text layout (s.graph 0.5–0.8 vs native 1.3–2.2). Total vs native: 27.0 p / f at parity within ±10 %; 17.5
  +10–20 % vs the paragraph-only native, ≤ the both-texts native. Name C2 as a pre-existing, engine-independent cost.
- §5 (rule text): no change needed for K2/K4/K5/K6 (no new UIKit write, observation or API; KVO of `contentsScale`
  stays as written). K1 (layout-phase writes only) would change §4.5's timing; not proposed.
- §7 (acceptance) A9: name the native reference (NT = the same two texts re-laid out natively; N draws one text);
  measure the pull-start frame and drops with the pull ≥ 3 s after the screen appears, and C2 as its own row (first pull
  ≤ 2 s after appear, engine off vs native); the busy meter's run-to-run spread is ±10 %: require pooled medians over
  ≥ 5 interleaved reps (or profiled ms/frame) rather than strict run-for-run ≤.
- §8 (tests): a cost lane (plane.sh / late.sh / drops.sh, tools in cost-K-tools.tgz) per OS; the hosted KVO test (R6)
  must assert the observer fires with `options: []` and re-applies.
- §10 (real 15.0 / 16.0 checklist): add the cost rows (see realOSCheck below).

## 9. Real iOS 15.0 / 16.0 (M1 Mac lane) — what to check

1. Build the cut (cost-K.patch) and run plane.sh-equivalent interleaved busy runs (N, NT, off, all, K; P15/P25; normal
   and fast; ≥ 3 reps, load < 30): the 15–16 path draws the header through the fallback layout (HeaderFallbackFrame /
   HeaderTranslation): expect a different s.graph share; compare K vs NT and N per run.
2. C2 on 15/16: first pull 1 s vs 4 s after appear, engine off vs native N (start frame, drops).
3. Late-pull drops: 20 P25 normal pulls K vs N at 4 s.
4. Regression on the cut: reg.sh rows (A1 twelve sizes 0 px all vs all+KF, checker 0 frames off, A2 groups A–E 0 px,
   A4 1/1/1, A6 0 px, A8 hops/misses) and the A3 seam rows with `kcut`.
5. KVO with `options: []` on 15/16: the observer fires for the engine's writes and for any reset (count "RASTER kvo
   reset" lines; 17.5 has none, 27.0 has ~91 per lane run set).

17.5 A3: not run. The UI lock was held by PICKER-s2 (16:53–17:04, then 18:46 onward) and the seam lock by the s7 builder
(17:50 onward); the lane waited 18:52–19:40 and gave up at its deadline without holding either lock. 27.0 f A3 not run
either. Both stay for the next lane (scenario token `kcut` is in cost-K.patch's baseline.sh).

## 10. Files

- cost-K.patch: full diff vs 72ca7fc (gap-V + cost-K). cost-K-delta.patch: cost-K only, on top of gap-V.patch.
- cost-K-tools.tgz: env.sh and the lanes / meters (plane, costrun, prof, attr, callees, table, pool, dropsum, drops,
  late, reg, regsum, vseamK). cost-K-tables.tgz: every table quoted here.
