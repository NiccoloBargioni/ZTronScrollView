# gap-C: D76 GAP C, the engine's cost and 17.5's rest identity (d76-magnified.md §11.2 C15 / C4, §11.5 items 6–8)

Session gap-C, 2026-11-04 03:28–07:05 CET. Worktree at 72ca7fc + `gap-B.patch` (r3 + gap-B flags) + this
session's diagnostic flags and the one engine change (`gap-C.patch` beside this note applies to 72ca7fc like gap-B's;
it contains r3 + gap-B + gap-C). Lanes: 27.0 preferred (27.0 p), 27.0 `-ZTronForceAllFallbacks` (27.0 f), 17.5. Own
simulators only (gC-27 / gC-27b iPhone 18 Pro 27.0, gC-175 / gC-175b iPhone 15 Pro 17.5; one booted at a time; all deleted).
Pixel checks are lossless `simctl io` PNGs at a 1-min load below 175 (retaken automatically above it). Timing runs are
interleaved (off / on / candidate per repetition) with the load of every run in each lane's `runs.txt` (tables
directory beside this note). The simulator runs at 60 Hz (dt 16.67 ms); "hitch" = a frame interval > 25 ms.

Configs: **off** = unpatched rendering (D69, engine flags absent); **des** = verify r3's repaired design config `fix2`
(`-ZTronSpikeRaster exact -ZTronSpikeRasterBound outer -ZTronSpikeRasterForeign allviewsf -ZTronVerifyDesignRules 1
-ZTronVerifyDesignGravity 0 -ZTronVerifyPlatWatch 2 -ZTronVerifyPlatNeedsDisplay 1 -ZTronVerifyPlatSkipImageCSF 1`);
**fix** = des + `-ZTronGapCRestoreNil 1` (this gap's change). Scenarios: **T** = the seam-lab text header, 120 pt pull
(s 1.5); **P15 / P25** = the 12-sentence paragraph header (`-ZTronVerifyPara 1`), 120 / 360 pt pull (s 1.5 / 2.5);
**N15 / N25** = native reference: the same paragraph in pure SwiftUI with its font animated 15 → 15·s pt (and frame
360 → 360·s) over 1 s, held 1 s, back over 1 s (`-ZTronGapCNativePara`): the cost of crisp text at the magnified size
without the engine. Normal pull = 1 s pull, 1 s hold, 1 s release; fast = 0.3 s.

## 1. Answer

**Outcome: part 2 (17.5 rest identity) fixed on every lane; part 1 (cost) impossible as A9 states it for the
paragraph (proven: the per-frame redraw is crisp text's own cost, which native SwiftUI pays too), met for the text
header and for the engine's own work everywhere once a one-time warm-up at rest takes the first raise's one-time work
out of the first pulled frame (without it 17.5's first pulled frame costs 1.1–12.8 ms); open: a pull-start dropped frame on 27.0 p for the s 1.5 paragraph
that the engine's main-thread work does not explain, and memory after release that is system caches, not engine
retention.** Details per part below; what the design must change is in §6.

### 1.1 Part 2: 17.5 rest identity — fixed

- **Cause.** Not the redraw and not the geometry: the backing store Core Animation reuses after the density excursion.
  A layer `isOneToOne` refuses (the 12° `rotationEffect` text; the `scaleEffect(0.75)` one is refused too) is raised
  3 → 3·s and restored to 3 with `setNeedsDisplay`. The redrawn store composites 1/255 off in 2 pixels of the rotated
  word on 17.5 (bilinear sampling of a non-1:1 layer); a fresh store composites identically.
  - Reproduced: design vs unpatched after release 2 px, 1/255, pt x 165–171, y 81–82, 3/3 at load 130–170 and 3/3 at
    load 7–10; unpatched base vs base 0 px.
  - Geometry at rest identical (the rotated layer's transform cos / sin 12° to 4 decimals; its window frame equal once
    the raise's `s` 1.00026 is divided out).
  - A second redraw at rest 0.1 s after the restore (same scale): 2, 2, 1 px (3 runs) — any later redraw keeps it.
  - A redraw **without** a density change (the refused layer redrawn at its own density at its first raise and at the
    restore): 0 px, 3/3 — so a redraw is identical; the density excursion is what changes the store.
  - Leaving refused layers alone (no density write): 0 px, 3/3 — but see the held look below.
  - `contents = nil` immediately before the restore's `setNeedsDisplay`, refused layers only: 0 px, 3/3.
- **Fix (one rule).** At the restore, a recorded layer that `isOneToOne` refused at its first raise gets
  `contents = nil` right before its `setNeedsDisplay`, in the same transaction (a fresh store at the original density,
  drawn in that commit's display phase). Nothing else changes: the raise, the hold, the filters, every other layer.
- **Verified, after release, 0 px vs unpatched, groups A–E, 3 runs each:**

  | Lane | design (`des`) | fix | base vs base | load |
  |---|---|---|---|---|
  | 17.5 | A–D 0 px; **E 2 px 1/255 in 3/3** | **0 px in 15/15** | 0 px | 5.8–12.3 |
  | 27.0 p | 0 px in 15/15 | 0 px in 15/15 | 0 px | 5.4–167 (one retake at 188) |
  | 27.0 f | 0 px in 15/15 | 0 px in 15/15 | 0 px | 4.0–171 (one shot retaken twice, 398 / 510) |

  27.0 f excludes rows ≥ 860 pt: the home indicator (861–866 pt) differed base vs base in group D (6452 px, 124/255,
  unpatched run 2 vs run 1), pre-existing and unrelated; 17.5 excludes 839–844 pt as in verify.
- **No blank or stale frame at the restore.** Screen video of the release (h264, every frame extracted, ~60 fps in the
  release), the two group-E words' dark-pixel counts per frame: present in every frame, and the fix's frames equal
  the design's (last 12 frames identical counts) on 27.0 p (2 runs), 27.0 f (2) and 17.5 (2), render-free checks at
  load 9.5–50. 17.5's commit check: the refused layers read `contents` nil + `needsDisplay` right after the writes,
  and `contents` set, `needsDisplay` clear right after that commit (+0.6–2.6 ms). On 27.0 SwiftUI's drawing layers
  read `contents == nil` after every commit, design included, so the frame check there is the video. (Runs with
  `-ZTronGapCRefLog 1` are not evidence: its `render(in:)` displays the layer itself.)
- **Held look, the reason not to leave refused layers alone.** Blur index of each group-E word = anti-aliased pixels /
  core pixels (lower = crisper), held at s 1.25 / 1.5 on 17.5, vs native references (`Text` at 18·s / 24·s pt with the
  optical size pinned to the resting size, rotated 12° / `scaleEffect(0.75)`):

  | | rotated s 1.25 | scaled s 1.25 | rotated s 1.5 | scaled s 1.5 |
  |---|---|---|---|---|
  | design (raised) | 0.288 | 0.208 | 0.228 | 0.166 |
  | native reference | 0.288 | 0.203 | 0.226 | 0.184 |
  | left alone (= D69) | 0.361 | 0.265 | 0.363 | 0.281 |

  Raised refused layers match native text at the magnified size (rotated core / partial pixels 5191 / 1497 vs
  reference 5191 / 1495 at s 1.25); left alone they are D69's blur (×1.25–×1.61). The fix keeps the raised look.

### 1.2 Part 1: cost — the paragraph budget is impossible as stated; the text header meets it (with the warm-up on 17.5)

Per pulled frame, the engine's work is the visit + writes (its own code) plus the redraw it causes (SwiftUI's own text
drawing at density 3·s, one per frame because every frame has a new `s`).

| Lane, scenario | visit + writes + forced redraw, per pulled frame: median / p95 / max (ms) | A9 (p95 ≤ 2, max ≤ 4) |
|---|---|---|
| 27.0 p T | 0.69–0.87 / 1.42–1.60 / 2.15–2.46 (3 reps, load 5–18) | met |
| 27.0 p P15 | 2.32 / 3.13–3.60 / 3.68 (one host stall 10.9) | p95 missed |
| 27.0 p P25 | 2.76–2.83 / 4.07–4.67 / 5.49–5.71 | missed |
| 17.5 T | 0.93 / 1.30–1.40 / 4.30–9.41 (the max is the first raise) | p95 met, max = first raise |
| 17.5 P15 | 2.51 / 3.19–3.24 / 4.75–5.33 (2 reps, load 6–7) | missed |
| 17.5 P25 | 2.80 / 3.99–4.17 / 5.97–6.23 | missed |
| 27.0 f T | 1.20 / 1.58–1.70 / 1.88–2.44 (2 reps, load 5–12) | met |
| 27.0 f P15 | 2.59 / 3.40–3.45 / 3.83–3.92 | p95 missed |
| 27.0 f P25 | 2.74 / 3.84–4.08 / 5.16–5.61 | missed |

The same with the class-specific KVO warm-up (`-ZTronGapCWarm 2`, below), interleaved with the design, 3 reps each
per lane (`p175-warmD.txt`, `p175-warmD2.txt`, `p27-warmD.txt`, `p27f-warmD.txt`; first pulled frame = first raise):

| Lane, scenario | design: median / p95 / max (first raise) | design + warm-up: median / p95 / max (first raise) | A9 with warm-up |
|---|---|---|---|
| 17.5 T (load 8–16) | 0.85 / 1.03–1.09 / 3.25–7.57 (2.9–7.2) | 0.97 / 1.08–1.50 / 1.19–1.76 (0.79–0.83) | **met** |
| 17.5 T (load 30–149) | 0.50 / 0.34–1.40 / 2.23–4.98 (2.0–4.4) | 0.34 / 0.40–1.09 / 0.55–1.63 (0.29–1.00) | met |
| 17.5 P15 (load 8–13) | 2.46 / 3.21–3.31 / 3.93–5.08 (1.1–3.7) | 2.41 / 3.14–3.42 / 3.40–3.70 (0.72–1.17) | max met, p95 missed |
| 17.5 P25 (load 7–11) | 3.08 / 4.11–4.28 / 4.72–6.63 (3.3–4.3) | 3.02 / 4.18–4.22 / 4.43–4.75 (0.69–0.78) | missed |
| 27.0 p T (load 8–16) | 1.14 / 1.65–1.88 / 2.45–3.09 (1.2–1.7) | 0.95 / 1.36–1.67 / 1.88–2.64 (0.16–0.38) | met |
| 27.0 p P15 / P25 | 2.56 / 3.55–3.77 / 4.09–6.13; 2.98 / 4.07–4.38 / 5.48–6.62 | 2.05 / 1.16–3.72 / 1.43–4.22; 2.78 / 4.16–4.33 / 4.71–5.81 | missed |
| 27.0 f T (load 5–65) | 0.85 / 1.30–1.65 / 1.91–2.92 (0.85–2.2) | 0.80 / 0.84–1.83 / 1.08–2.28 (0.17–0.25) | met |
| 27.0 f P15 / P25 (load 5–212) | 2.19 / 2.73–3.38 / 3.91–6.05; 2.71 / 3.96–4.17 / 4.16–5.67 | 2.09 / 2.79–3.98 / 3.71–5.54; 2.74 / 4.09–4.41 / 4.66–8.10 | missed |

**So the text header meets A9 on 17.5 only with the warm-up**: without it the first pulled frame (the first raise)
costs 2.0–7.6 ms there (4.3–9.4 in the earlier lane).

- **The visit + writes alone meet A9's p95 everywhere** (median 0.22–0.35 ms, p95 0.44–0.62 ms in normal pulls on every
  lane and scenario; fast pulls 0.79–1.02, the first raise weighing more in fewer frames); after the first pulled frame
  the max is ≤ 3.1 ms on 17.5 (54 runs), ≤ 1.5 on 27.0 f (24) and ≤ 2.5 in 177 of 179 complete 27.0 p runs (two
  isolated 5.2–5.5 ms visits, load 9–40). **The first pulled frame (the first raise) is the exception**: 27.0 p median 1.7 ms, 0.4–2.4 to the
  90th percentile (> 4 ms in 8 of 189 runs: KVO outliers up to 16 ms), 27.0 f 0.7–3.6 (median 1.0, 15 runs), **17.5
  1.1–12.8 ms (median 3.8; > 4 ms in 15 of 33 runs)**. On 17.5 it is mostly one-time first-walk work, not the writes: the
  first tick visits with nothing to change and still takes 6 ms (`changed=0 drawn=0`), then the KVO registration
  1.1–1.2 ms. With the class-specific warm-up (below) the first raise is 0.16–0.54 ms (27.0 p, 14 runs; one 17.6 ms
  inside a host stall at load 150), 0.17–0.29 (27.0 f, 9), 0.29–1.25 (17.5, 21).
- **The redraw is the cost, and it is the cost of crisp text itself.** The native reference (pure SwiftUI drawing the
  same paragraph at 15·s pt every frame) costs as much or more main-thread time per frame than the engine:

  | busy per animated frame, median / p95 (ms) | 27.0 p (3 reps, load 5–6) | 17.5 (2 reps, load 5–7) |
  |---|---|---|
  | off (D69, blurred) P15 / P25 | 1.44 / 2.37, 1.30 / 2.34 | 1.74–1.79 / 2.31–2.33, 1.66–1.81 / 2.19–2.22 |
  | engine P15 / P25 | 3.78 / 4.98, 4.02 / 6.29 | 4.00–4.05 / 4.95–5.07, 3.94–4.17 / 5.41–5.82 |
  | native N15 / N25 | 4.03–4.05 / 5.58–5.61, 4.19–4.23 / 5.46–5.61 | 3.57–3.64 / 4.64–4.87, 3.91–3.99 / 5.01–5.28 |
  | text header T: off / engine | — | 1.40–1.71 / 2.06–2.14 vs 2.45–2.49 / 3.33–3.40 |

  A redraw at an unchanged density costs 0.44–0.57 of a density-changing one for the paragraph (0.21–0.26 for the text
  header): the rest is the new store plus rasterizing every glyph at a new size, which is exactly what crispness at a
  new `s` means.
- **Every lead that lowers the redraw breaks crispness or does not lower p95** (27.0 p, interleaved, load 5–21):
  - *Quantized density with hysteresis* (keep the written density while the exact one is within q): redraw frames per
    normal pull + release 120 → 105–113 (q 0.25 %), 95–109 (0.5 %), 65–97 (1 %), 37–73 (2 %); p95 unchanged or worse
    (P25 4.24 exact vs 4.20 / 4.21 / 4.55 / 5.00; P15 3.66 vs 3.91 / 3.32 / 3.54 / 3.55; T 1.42 vs 1.41 / 1.40 / 1.51
    / 1.44), max unchanged (P25 4.5–6.4): p95 is a redraw frame, and some frame still redraws. Crispness: a held
    density off by even 0.25 % gives 0 of 13 glyphs identical to the exact one (re-rasterized at another size); with
    the nearest filter the stems measure ×0.973–1.037 (0.25 %, s 1.25), ×0.956–1.071 (0.5 %), ×0.90–1.11 (1–2 %);
    with the linear filter ×1.14–1.46 at every step. Refuted (A1 fails in every skipped frame).
  - *Skip layers whose density change is below a step*: the same mechanism as quantization, same result.
  - *Asynchronous drawing* (`drawsAsynchronously` on raised layers): the forced display is not cheaper (P25 median
    2.25 vs 3.00 ms), busy per pulled frame worse (P25 6.1–6.5 vs 4.0–4.2, T 3.3–3.6 vs 2.5–2.8), 1–3 hitches per run
    vs 0, memory after release +2.3–3.0 MB. Refuted (also outside the §5 rule text).
  - *Skip clipped / off-screen layers* (`-ZTronGapCCull 1`, P25, 2 reps, load 122–171): `culled=0` in 486 applies —
    every raised layer of these headers is inside the clip; visit + writes 0.19 vs 0.24 ms median, busy within noise.
    It can only help a header whose text lies outside its own clip; it does nothing for the visible text's redraw.
- **Dropped frames** (hitch = interval 25–100 ms; ≥ 100 ms counted apart as host stalls; tables
  `*-dropped-frames-pooled.txt`):
  - 17.5: 0 in every run (18 engine, 12 off; T, P15, P25, load 5–7).
  - 27.0 f: first-4-frame drops engine 2 of 8 runs vs off 2 of 4 (P15 / P25); T 0 / 0.
  - 27.0 p: T 0 of 9 engine vs 1 of 6 off; P25 normal 2 of 32 vs 1 of 17; fast pulls 0 (one later drop in 6 engine
    P15 runs). **P15 normal: a drop in the first 4 frames in 9 of 72 engine runs (design without diagnostics: 4 of 25)
    vs 0 of 23 off and 0 of 6 probe-only.** Every one of the design's drops is the pull-start frame itself
    (+0.018–0.022 s, busy 18–21 ms), the transaction that starts SwiftUI's animation, one or two frames **before**
    the engine's first raise (which lands at +0.035–0.05 s, busy 3–4 ms, never dropped). That frame's main-thread busy
    is the same with and without the engine (median 12.6 des / 10.6 with warm-up / 13.7 on vs 13.7 off; > 17 ms in
    5 of 16 des and 3 of 23 off). Not explained by any engine code on the main thread; unresolved (render-server side
    or chance: Fisher p ≈ 0.05–0.1) → **open**, next experiment in §5.
  - Engine-attributable drops (the engine's own code inside the dropped interval, `p27-hitch-attribution.txt`): 3 of
    66 hitches in 174 engine runs. One is the **first raise's KVO registration** (creation of the KVO subclass of
    SwiftUI's drawing-layer class): 0.39–1.9 ms (median 0.95, 106 processes) but 5.1–15.2 ms in 4 of 114 processes,
    15.2 ms dropping a frame; the other two sit inside host stalls (load spikes). A warm-up on a throwaway `CALayer`
    (0.07–0.28 ms) does not help (median 0.74 vs 0.74, n 8 each). A **class-specific warm-up** does: 0.5 s after the
    probe reaches its window, the first SwiftUI drawn layer found within 4 ancestors above the probe (found 2 levels up,
    8–9 layers, on 27.0 p, 27.0 f — the 15–16 layer structure — and 17.5, found in 60 of 60 runs) is observed once and
    the observation invalidated: one-time at rest walk + observe 1.3–4.3 ms (27.0 p), 1.1–8.6 (27.0 f, one 8.0 ms
    KVO), 1.4–4.2 (17.5), and the first raise's KVO falls from median 0.67 (0.53–1.04) to 0.04 ms (0.03–0.06) on
    27.0 and from 0.85 (0.63–1.18) to 0.07 (0.06–0.10) on 17.5; the whole first raise falls as in the table above
    (the walk warms the same one-time runtime work as the engine's first visit). It does not change the pull-start
    drops (1 of 8 with, 1–2 of 8 without; 0 of 3 vs 2 of 3 in `p27-warmD.txt`), which are not the raise.
- **Restore frame**: design without diagnostics 3.2–5.2 ms busy vs off 3.6–5.3 (17.5); the 8–12 ms seen with the cost
  records was their own printing.
- **Stores**: raised bytes = s² × rest −1.3 % … −0.1 % (T 0.987, P15 0.998, P25 0.999 of s²): ≤ s² × rest + 5 % met.
- **Memory while pulled** (phys_footprint): 27.0 P15 +1.3–3.4 MB, P25 +3.9–4.6, T +0.8–1.1; 17.5 P15 +5.4–6.0,
  P25 +12.0–13.1, T +2.4–2.6 (native N25 +4.3–4.4 / +9.7–9.9).
- **Memory after release** — not engine retention:
  - 27.0 f: +0.25 (T), +0.39–0.47 (P15), +0.69–0.72 MB (P25).
  - 27.0 p: +0.4–0.9 MB footprint (P25; T −0.1…+0.2); live heap by type (heap + MallocStackLogging) grows +1.1 MB, all
    CoreGraphics' glyph bitmap cache (`CGGlyphBitmapCreate` 739 KB / 517 nodes, `CGGlyphBuilderLockBitmaps` 351 KB /
    137 nodes); no engine-owned object, store or layer survives the restore; engine off: 0.
  - 17.5: +2.3–2.6 MB (T), +4.1–5.1 (P15), +6.0–7.3 (P25) footprint, flat for 30 s; off +0.3–1.0. Live heap +1.09 MB,
    again only the glyph cache; `malloc_zone_pressure_relief` (what memory pressure does) returns 2.6–3.0 MB (P25) /
    0.2–0.9 (T): freed but still dirty allocator pages from rasterizing at large sizes.
  - Native reference after its animation: +2.8–3.4 MB (27.0), +8.2–8.6 MB (17.5): crisp text at many sizes leaves the
    same caches, more of them.
  - The glyph cache is CoreGraphics' own (bounded LRU, shared with every text draw); there is no public purge and no
    allowed write that avoids it short of not rasterizing at the new size, i.e. losing crispness.

### 1.3 A11–A12 estimate (iOS 15 hardware)

The host is an 8-core Apple-silicon Mac (4 performance cores); simulator code runs natively, so per-frame CPU time on
an A11 is roughly 2.5–3× the numbers above and on an A12 about 2×. Expected per pulled frame: visit + writes p95
~1.2–1.8 ms (A9 met); text-header redraw ~1.5–2.5 ms median (frame total ~5–8 ms: fine at 60 Hz); paragraph at
s 2.5: redraw ~6–9 ms median, p95 ~10–14 ms, plus SwiftUI's own ~3–5 ms: p95 frames near or over 16.7 ms, i.e.
occasional dropped frames for a large text header at a deep pull — the same as native SwiftUI animating that text's
font. Without the warm-up the first raise (17.5 1.1–12.8 ms here, ~3–38 ms there) and the KVO outliers make a
dropped frame at the start of the first pull likely on old devices; with it the first raise is ~0.5–4 ms there and
the one-time 1.1–8.6 ms at rest grows likewise (~3–25 ms) and must not land inside an animation (§5). Stores: P25 raises 2.7 → 17.1 MB of backing store while pulled.

## 2. Approaches (all measured; per-run loads in the tables)

| # | Approach | Result | Verdict |
|---|---|---|---|
| 1 | Baseline cost (cost0, off / on / onD × T, P15, P25 × normal / fast × 3, 27.0 p) | §1.2 table | text header meets A9; paragraph misses |
| 2 | `drawsAsynchronously` on raised layers | busy worse, hitches, memory | refuted |
| 3 | Quantized density + hysteresis (q 0.25–2 %) | p95 unchanged, crispness lost | refuted |
| 4 | Static density bias (look of a quantized frame) | 0/13 glyphs identical at any bias | refuted |
| 5 | Same-density redisplay (`-ZTronGapCDispTwice`) | 0.44–0.57 of a redraw | explains the cost |
| 6 | Native reference N15 / N25 | as costly or more | the floor of crisp text |
| 7 | Memory: vmmap, heap, MallocStackLogging, pressure relief | glyph cache + allocator pages | no engine retention |
| 8 | Generic KVO warm-up | no change | refuted |
| 9 | Class-specific KVO warm-up at rest | first raise 17.5 1.1–7.2 → 0.29–1.25 ms, 27.0 p 0.86–1.97 → 0.16–0.54, 27.0 f 0.74–3.61 → 0.17–0.29 (KVO 0.67 → 0.04, 0.85 → 0.07); one-time 1.1–8.6 ms at rest | **needed** (17.5 T meets A9 only with it); needs a §5 rule |
| 10 | Cull clipped layers | culled 0 of 486 | nothing to skip |
| 10b | Probe-only (probes + tick, engine inactive) | pull-start drops 0/6, busy +0.5 ms per pulled frame | the probes do not cause the drops |
| 11 | 17.5 restore: reassert (second redraw) | 2, 2, 1 px | refuted |
| 12 | 17.5 restore: redraw without density change | 0 px 3/3 | diagnostic (cause) |
| 13 | 17.5: leave refused layers alone | 0 px 3/3, held look = D69 (×1.25–1.61 blur) | refuted |
| 14 | 17.5 restore: fresh store (`contents = nil` + `setNeedsDisplay`, refused only) | 0 px, A–E × 3 × 3 lanes | **fix** |

## 3. Pre-existing (present without the engine)

- 27.0 f, group D (Metal view + material overlay + field): the home indicator rows 861–866 pt differ unpatched vs
  unpatched (6452 px, 124/255) — adaptive home-indicator luminance; excluded like 17.5's 839–844 pt.
- First pulled frame of the seam lab: 10–21 ms main-thread busy with the engine off (27.0 p); with the engine's first
  raise on top it is the frame most likely to drop.
- Memory: a native font animation of the paragraph leaves +2.8–3.4 MB (27.0) / +8.2–8.6 MB (17.5) after it ends
  (CoreGraphics glyph cache, allocator pages).

## 4. Diagnostic flags added (scratch, in `gap-C.patch`; none is part of the design)

Engine (`HeaderRasterDensity.swift`, all `-ZTronGapC…`): `Cost 0|1|2` (per-apply records, forced display timing),
`FlushAt`, `Quant`, `Bias`, `Filter`, `Cull` (+`CullMargin`), `Async`, `LeaveRefused`, `RefLog`, `RedrawAt`,
`ScaleAt`, `ScaleOnly`, `RestoreMode redraw|keep|reassert`, `DispTwice`, `Warm 1|2`, `RefusedMode redraw1`,
`RestoreNil` (the fix), `NilCheck`. Demo: `-ZTronGapCBusy` (CFRunLoop + display-link busy meter, `tmp/busy.log`),
`-ZTronGapCNativePara`, `-ZTronGapCPullRepeat/PullGap/MemAfter`, `-ZTronGapCRelief`, rotref/scaledref extras.
Tools (`gap-C-tools.tgz`): costlane / xlane / vidrel / memlane / qlane scripts; gcsum, gcfirst, gccost, gcbusy,
gckvo, gcx (A–E identity), gcrot (blur index), gcvid (video frames), gcq, gcmem.

## 5. Open items and their next experiments

1. **27.0 p pull-start drop, P15 normal pulls** (design 4 of 25 runs vs off 0 of 23, probe-only 0 of 6; the dropped
   interval precedes the engine's first raise; same main-thread busy). Next: ≥ 40 interleaved pulls per config
   (off / probe-only / des / des + warm-up) at load < 10, with the render-server side timed too (a nested
   `CATransaction` completion stamp per frame, and `simctl io recordVideo` frame intervals), to tell a commit or
   render-server stall from main-thread work; then the same on the real 15.0 / 16.0 lane and a device.
2. **Memory after release** (27.0 +0.25–0.9 MB, 17.5 +2.3–7.3 MB footprint; engine-owned live allocations 0): the
   rest is CoreGraphics' glyph cache (+1.1 MB live) and allocator pages (2.6–3.0 MB returned by a pressure relief on
   17.5). No allowed write avoids it short of not rasterizing at the new size. Next (to close or to restate A9):
   the same numbers with a simulated memory warning, and on a real 15.0 / 16.0 runtime (§7).
3. **The paragraph budget** cannot be met while every frame is crisp (A1): restate A9 (§6).
4. **Where the warm-up runs.** Measured: 0.5 s after the inner probe reaches its window, a climb of ≤ 4 ancestors
   from it (found 2 levels up). Its one-time 1.1–8.6 ms must not land in an appearance animation (a push, a sheet):
   next, run it from the first idle run-loop pass after the header's first layout (or the engine's first tick at rest
   with `s == 1`), and as a dry run of the design's own container search and walk (no writes) so that it stays inside
   the header's own subtree like every other walk; measure its cost and the first raise again, and a push transition's
   frame pacing with it.

## 6. What the design must change (for the final verify agent; this note does not edit d76-magnified.md)

**§4 Mechanism.**
- §4.4: keep raising refused layers (an extra user transform keeps its filters, its density is raised). Add the
  measured reason: raised refused text equals native text at the magnified size (blur index 0.288 vs 0.288 at s 1.25,
  0.228 vs 0.226 at s 1.5, rotated), left alone it is D69's blur (0.361 / 0.363).
- §4.6 Restore at rest: add "A recorded layer that the 1:1 test refused at its first raise gets `contents = nil`
  immediately before its `setNeedsDisplay`, in the same transaction: a fresh store drawn in that commit's display
  phase. (The store Core Animation reuses after the 3·s excursion composites 1/255 off under a rotation on 17.5:
  2 px, 3 of 3; with a fresh store 0 px in groups A–E × 3 runs on 27.0 p, 27.0 f and 17.5; no blank frame, video and
  commit check.)" Applies to every restore path (rest, dismantle, window removal, capability off).
- §4.5 add **Warm-up (required)**: "Once per process, at rest, after the first inner probe reaches a window and
  outside any animation, the engine walks up from the inner probe within the header's own subtree (never to an
  ancestor that also contains the outer probe), observes the `contentsScale` of the first SwiftUI drawn layer it finds
  and invalidates the observation at once, writing nothing. The first walk's one-time runtime work and the KVO
  subclass of SwiftUI's drawing-layer class then exist before the first pull." Measured (scratch `-ZTronGapCWarm 2`:
  0.5 s after the window, ≤ 4 ancestors, found 2 levels up within 8–9 layers in 60 of 60 runs on 27.0 p, 27.0 f and
  17.5): first raise 17.5 1.1–12.8 ms (median 3.8, > 4 ms in 15 of 33) → 0.29–1.25 (21 runs); 27.0 p median 1.66
  (> 4 ms in 8 of 189, KVO outliers to 16 ms) → 0.16–0.54 (14 runs, one 17.6 in a host stall); 27.0 f 0.74–3.61 →
  0.17–0.29; one-time 1.4–4.2 ms (17.5), 1.3–4.3 (27.0 p), 1.1–8.6 (27.0 f) at rest. Without it the 17.5 text header
  misses A9's max (first pulled frame 2.0–9.4 ms); with it it meets A9 (max 0.55–1.76).
- §4.10 Cost: replace with the measured split: the engine's own visit + writes median 0.2–0.35 ms, p95 ≤ 0.62 ms,
  max ≤ 3.1 ms after the first raise (first raise with the warm-up 0.16–1.25 ms, without it up to 12.8 ms on 17.5); the redraw it causes = SwiftUI's own text drawing at
  3·s, text header ~0.5–0.9 ms, paragraph 1.5–2.8 ms median, total per pulled frame p95 3.1–4.7 ms for the paragraph,
  1.3–1.7 ms for the text header; native SwiftUI drawing the same crisp text (font animated) costs as much or more
  main-thread time per frame (busy median 3.6–4.2 vs engine 3.6–4.2 ms, p95 4.6–5.6 vs 4.9–6.3); stores = s² × rest
  (−1.3 … −0.1 %); memory while pulled grows with s² (paragraph s 2.5: +3.9–4.6 MB on 27.0, +12–13 MB on 17.5);
  after release no engine-owned allocation survives; footprint keeps CoreGraphics' glyph cache (+1.1 MB live) and
  allocator pages (27.0 +0.25–0.9 MB, 17.5 +2.3–7.3 MB; native animation of the same text leaves +2.8–3.4 / +8.2–8.6).
- §4.8: `scripts/check-uikit-scope.sh` allow-list adds `contents` with `nil` as the only accepted right-hand side
  (regex `\.contents\s*=\s*nil\b`; any other `.contents =` fails).

**§5 rule text (must change).**
- 5.2: the "Allowed there" sentence adds, after `setNeedsDisplay`: "and, at the restore of a layer the 1:1 test
  refused, `contents = nil` immediately before its `setNeedsDisplay` (a fresh backing store)". For the warm-up: "a
  one-time read-only walk at rest from the inner probe within the header's own subtree and one key-value observation
  of `contentsScale`, immediately invalidated, on one SwiftUI drawn layer it finds" (today's text allows observation
  only on the layers the engine changed).
- 5.3: the scope gate's property list adds "`contents = nil`" (and only that value).
- A9 (via §7) restated: see below.

**§7 Acceptance.**
- A2: add explicitly "17.5 group E (12° `rotationEffect` and `scaleEffect(0.75)` text) after release: 0 px", and
  "the release video shows no frame without the header's text at the restore".
- A9 restated: (a) the engine's own visit + writes p95 ≤ 2 ms, max ≤ 4 ms per pulled frame, the first pulled frame included (needs the warm-up on 17.5);
  (b) the redraw it causes ≤ native SwiftUI's main-thread cost for the same text at pt × s (a native-reference lane:
  `-ZTronGapCNativePara 1.5 / 2.5`), measured as busy per animated frame, interleaved, ≥ 3 repetitions, load < 30;
  (c) no extra dropped frames vs off in fast and normal pulls at load < 30 with ≥ 20 pulls per config (attributing
  each drop to the interval it occurs in); (d) stores ≤ s² × rest + 5 %; (e) after release no engine-owned live
  allocation (heap by type with MallocStackLogging) and footprint ≤ the native reference's after its animation.
  As written today A9's "visit + writes" is met everywhere; with the redraw included it is impossible for the
  paragraph at s 1.5 (p95 3.1–3.6 ms) and 2.5 (p95 3.8–4.7, max 5.2–6.2) while A1 holds every frame.

**§8 Tests.**
- Hosted: a 12°-rotated `Text` and a `scaleEffect(0.75)` `Text` in the header: at a hold their layers are raised with
  linear filters; at the release their `contents` is nil with `needsDisplay` right after the restore and non-nil
  after the next commit; a 1:1 text layer keeps its `contents` object through the restore (no nil).
- Hosted (warm-up): one observation made and invalidated at rest, none left; no write at rest; the walk never reaches
  an ancestor of the outer probe; skipped while an animation runs.
- Scope gate fixture: `.contents = nil` passes, `.contents = image` fails.

**§10 Real iOS 15.0 / 16.0 checklist: add**
- Group E after release, design and fix vs engine off: 0 px with the fix (and whether 15 / 16 show the 1/255 at all
  with the design); A–E × 3 runs.
- The release video (every frame): the rotated / scaled words present in every frame at the restore.
- Cost lane T / P15 / P25 / N15 / N25 interleaved: per pulled frame visit + writes, forced redraw, busy, dropped
  frames, the first raise and its KVO (with and without the warm-up), the warm-up's one-time cost, memory after release with heap by type.

## 7. Risks

- `contents = nil` on a layer whose contents its owner set would blank it until the owner sets it again: limited to
  layers the 1:1 test refused that draw through `display` (delegate set, a backing store or needs-display), in the
  same transaction as their `setNeedsDisplay`; the release videos show no blank frame on 27.0 p, 27.0 f and 17.5.
- Core Animation's store reuse is undocumented; a future OS may change it either way (the fresh store stays correct).
- The warm-up runs once at rest: 1.1–8.6 ms here, ~3–25 ms on an A11, which drops a frame if it lands in an
  appearance animation (a push, a sheet); its walk must stay inside the header's own subtree (§5 item 4).
- Paragraph headers on A11 / A12 at deep pulls: frames near or over 16.7 ms, as native SwiftUI animating that text.
- The 27.0 p pull-start drop (P15 normal) is unresolved; it precedes the engine's first raise.
- Memory after release stays until memory pressure (17.5 up to +7.3 MB footprint for the paragraph at s 2.5).
- The restore frame redraws every raised layer at once (17.5 3.2–5.2 ms busy, as the engine-off frame); a long
  paragraph on an A11 may drop that frame.
