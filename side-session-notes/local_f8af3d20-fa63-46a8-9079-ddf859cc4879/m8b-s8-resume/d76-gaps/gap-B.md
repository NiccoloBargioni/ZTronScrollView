# gap-B: D76 GAP B, the text phase outliers (d76-magnified.md §11.2 C2 / C3, §11.5 item 4)

Session gap-B, 2026-11-04 01:32–03:35 CET. Worktree at 72ca7fc + `d76-verify/r3/d76-verify-r3.patch` + this session's
diagnostic flags (`gap-B.patch` beside this note applies to 72ca7fc like r3's; `gap-B-delta.patch` is the part on top
of r3). Lanes: 27.0 preferred (27.0 p), 27.0 `-ZTronForceAllFallbacks` (27.0 f) and 17.5, all in full; 18.6 and 26.5
as a smoke. Own simulators only (gB-…, deleted at the end). Every shot is a lossless `simctl io` PNG taken at a 1-min
load below 175, retaken automatically otherwise (no retake was needed). The engine measured is r3's `fix2` config,
unchanged: no engine change came out of this gap, so "before" and "after" are the same build; the comparisons are
engine against engine-off (D69) and against native references.

## 1. Answer

**Outcome: fixed. The engine needs no change. The outliers come from A1's reference, not from the raster.**

- **Cause: SF's automatic optical size.** The system font (`.SFUI-Bold`) is a variable font with an optical-size axis
  (`opsz` 17–96 on 17.5, 18.6, 26.5 and 27.0). CoreText sets optical size = point size. The engine magnifies the
  resting 24 pt text, so it draws the opsz-24 design at 3·s px/pt. "Native text at the magnified size" (24·s pt) is
  the opsz-24·s design: other stem positions, side bearings and spacing. In 24 pt units, the line is 180.745 pt wide at
  opsz 24 and 181.409 pt at opsz 27.84; glyph 8 moves 0.52 px at s 1.16. At s 1.16 the opsz-27.84 design puts the stems
  of "Stretch" near pixel boundaries (phase d 0.18, stem 1.128 px). The opsz-24 design, at the same 83.52 px/em, puts
  them near pixel centres (d 0.38, stem 1.458 px). Same px/em, same rasterizer, different outlines: hence ×1.293.
- **Evidence (the same on every lane).**
  - Engine at s 1.16 = native text at 27.84 pt with `kCTFontOpticalSizeAttribute` = 24: identical meters (stems
    h / v 1.458 / 1.272 on 27.0 and 1.458 / 1.269 on 17.5, all-edge 1.553 / 1.491). 13 of 13 glyphs are pixel-identical
    (0 px, each glyph after its own whole-pixel alignment).
  - Engine with the header text pinned to opsz 27.84 = native 27.84 pt auto (1.128 / 1.304, all 1.403 / 1.523).
  - Twelve sizes (27.0 p, 27.0 f, 17.5): against native at the resting optical size, ×1.000 on stems and all edges,
    h and v, 12 of 12, and 13 of 13 glyphs identical at every size. Against native auto, ×0.945–×1.293.
  - Holds s 1.25 / 1.5: engine = native 30 / 36 pt at opsz 24, 13 of 13 glyphs (vs auto ×0.889 / ×1.039).
  - A third route draws the resting glyph magnified crisply with no UIKit (`-ZTronSpike28 dg2`, a drawingGroup at
    density 3·s). It is pixel-identical to the engine at 12 of 12 sizes on 27.0 and on 17.5.
  - **Static-font control:** fonts without variation axes (Georgia-Bold, HelveticaNeue-Bold: 0 axes, linear metrics).
    The engine at s 1.16 / 1.28 equals native text at 27.84 / 30.72 pt: ×1.000 on all four measures and 13 of 13
    glyph components identical, on 27.0 and on 17.5. D69 is ×1.30–×1.51.
  - **Verify's C3 frame.** At exactly s 1.461 the engine hold = native 35.064 pt at opsz 24 (13 of 13, ×1.000), and it
    is ×1.110 stem h against native auto. Verify r2's own burst frame (`bslow-des-004`, s 1.461) has phase-normalized
    ratios ×0.997 / ×0.997 / ×0.998 / ×0.989. 17.5's C3 size, s 1.235: = native opsz 24 (13 of 13), ×1.096 vs auto.
    Same on 27.0 f and 17.5.
- **h1 refuted (sub-pixel phase of the store origin).** SwiftUI / CoreText snap glyph origins to whole store pixels.
  The 1:1 store under nearest filters maps store pixels by an integer shift. So no allowed property can change a glyph
  image. Measured at s 1.16 on 27.0 p, 27.0 f and 17.5:
  - These leave all 13 of 13 glyphs identical to the design (whole-pixel moves only): a thin-space lead with
    kerning 0–0.5 pt, `displayScale` 3·s in the environment, the tie bias widened to 0.5 px, `contentsRect` shifted by
    ¼ and ½ px, no tie bias, and the full-snap nearest variant.
  - Store-bounds rounding (density 3.48066) changes pixels (27.0: 2285 px at ≤ 5 / 255; 17.5: 2314 px, max
    233 / 255) and moves no edge measure by more than 0.006 px.
  - The linear variants blur (stems up to 1.98–2.01 px h and 1.65–1.89 px v).
  - 17.5 gives the same stems as 27.0 although its on-screen origin fractions differ (fx 0.56 vs 0.64 at s 1.16;
    .14–.98 across the table). The raw ratio does not correlate with fx (r = 0.12, n = 12). At the two table sizes
    inside the tie window (27.0 s 1.12, fx 0.48; 17.5 s 1.44, fx 0.54) the glyphs are identical to the reference.
- **h3 refuted (CoreText at a non-integral `contentsScale`).** A store at density 3.48 renders the same glyph images as
  a native 3x context at 27.84 pt with the same design. Phase-normalized ratios are ≤ ×1.023 at every size.
- **Proof that no engine lever exists, and that none is needed.**
  - The glyph images on screen are a function of (design, px/em) only: origins snap to whole store pixels, and the
    store maps 1:1 by integer shifts.
  - px/em is set exactly by the density (3·s). The design is chosen by SwiftUI's font resolution of the resting text.
  - Drawing the opsz-24·s design would need a different font in the header on every frame:
    - a body re-evaluation (S4);
    - glyph shapes that change while pulling, and spacing that drifts against the magnified header geometry: the
      opsz-27.84 line is 0.37 % wider, 2.3 px at the end of the 180 pt line at s 1.16 (the seamless / no-lateral rule);
    - no allowed property (§5);
    - and it would no longer be `.keepTextMagnified` (the resting header magnified), but `.keepTextSize`'s re-layout.
  - What the engine draws is exactly "the resting glyph magnified crisply": the same pixels as native CoreText at that
    density, and as SwiftUI's own drawingGroup route. D69, today's look, also shows the resting design, only blurred.
    The remaining spread against native auto is the font's optical design, not blur.

## 2. Numbers per lane

### 2.1 Twelve sizes (holds 240·(s − 1) pt, header text 24 pt bold, black on red)

27.0 p (load ≤ 124) and 27.0 f (load 6–11) print the same table to the third decimal, and their PNGs are 0 px apart
below the status bar (engine, references, rest). 17.5 (load ≤ 34) matches to ±0.002, with different on-screen origin
fractions: its worst engine/auto is ×1.293, pn ≤ ×1.023, D69 ≥ ×1.284.

| s | engine / native auto: stem h v, all h v | engine / native opsz 24 | glyphs | pn engine (stem h v, all h v) | native ±0.12 pt vs native | D69 / opsz 24 |
|---|---|---|---|---|---|---|
| 1.04 | ×1.004 ×1.001 ×1.001 ×1.002 | ×1.000 (all four) | 13/13 | ×1.006 ×0.999 ×1.000 ×0.996 | ×1.022 ×1.013 | ×1.309 ×1.431 |
| 1.08 | ×1.036 ×0.983 ×1.001 ×1.006 | ×1.000 | 13/13 | ×1.002 ×1.001 ×0.981 ×0.995 | ×0.991 ×1.037 | ×1.350 ×1.320 |
| 1.12 | ×1.019 ×1.006 ×1.000 ×0.999 | ×1.000 | 13/13 | ×0.998 ×1.000 ×0.983 ×0.996 | ×0.986 ×1.035 | ×1.352 ×1.426 |
| 1.16 | **×1.293** ×0.976 ×1.107 ×0.979 | ×1.000 | 13/13 | ×1.001 ×1.002 ×0.999 ×1.000 | ×1.044 ×1.064 | ×1.276 ×1.481 |
| 1.20 | ×0.987 ×1.018 ×0.997 ×1.021 | ×1.000 | 13/13 | ×1.003 ×0.996 ×1.021 ×1.007 | ×0.977 ×1.019 | ×1.435 ×1.476 |
| 1.24 | ×1.010 ×0.988 ×0.987 ×0.999 | ×1.000 | 13/13 | ×1.001 ×0.999 ×0.998 ×0.996 | ×0.932 ×1.012 | ×1.410 ×1.563 |
| 1.28 | ×0.945 ×1.038 ×0.955 ×1.017 | ×1.000 | 13/13 | ×0.995 ×0.999 ×0.989 ×1.000 | ×0.989 ×0.957 | ×1.536 ×1.583 |
| 1.32 | ×1.000 ×0.967 ×1.007 ×0.982 | ×1.000 | 13/13 | ×1.000 ×1.001 ×1.004 ×1.005 | ×0.979 ×0.985 | ×1.492 ×1.669 |
| 1.36 | ×1.049 ×1.013 ×1.008 ×1.005 | ×1.000 | 13/13 | ×0.998 ×1.000 ×1.000 ×1.013 | ×0.990 ×0.988 | ×1.492 ×1.632 |
| 1.40 | ×0.989 ×0.977 ×1.004 ×0.996 | ×1.000 | 13/13 | ×1.002 ×1.002 ×1.003 ×1.007 | ×1.012 ×1.002 | ×1.628 ×1.804 |
| 1.44 | ×1.016 ×1.040 ×1.002 ×1.007 | ×1.000 | 13/13 | ×1.001 ×1.000 ×0.999 ×0.995 | ×1.021 ×1.015 | ×1.592 ×1.714 |
| 1.48 | ×0.984 ×0.972 ×0.992 ×0.984 | ×1.000 | 13/13 | ×1.001 ×1.000 ×0.994 ×0.998 | ×0.975 ×1.014 | ×1.685 ×1.766 |

- **Spacing.** Glyph spacing engine vs reference differs by 0 or +1 px per glyph (pen rounding), and is fully identical
  at s 1.08 and 1.28.
- **pn** = phase-normalized width: Σ edge widths / Σ native w(d) at each edge's own phase d. The curve comes from the
  lane's 49 native shots. It detects blur (two or more intermediate pixels across an edge). A dropped or doubled column
  is the per-frame checker's job.
  - Calibration on each lane: native shots pn stems 0.995–1.006, all edges 0.973–1.032. D69 holds pn ≥ 1.300.
- **dg2** (drawingGroup at 3·s) vs native opsz 24: ×1.000 and 13 of 13 at all twelve sizes, 27.0 p and 17.5.

### 2.2 Holds s 1.25 / 1.5

| Lane | engine stems h v, all h v (h60 / h120) | / native auto | / native opsz 24 | glyphs | D69 / opsz 24 | counters | checker |
|---|---|---|---|---|---|---|---|
| 27.0 p | 1.282 1.296 1.483 1.527 / 1.378 1.295 1.530 1.505 | ×0.889 ×0.990 ×0.941 ×1.012 / ×1.039 ×1.014 ×1.036 ×1.004 | ×1.000 / ×1.000 | 13/13, 13/13 | ×1.54–1.57 / ×1.66–1.86 | 1/1/1 | 61/61 frames 1:1 per hold |
| 27.0 f | same to the third decimal | same | ×1.000 / ×1.000 | 13/13, 13/13 | same | 1/1/1 | 61/61 per hold |
| 17.5 | 1.283 1.295 1.487 1.526 / 1.378 1.297 1.530 1.506 | ×0.889 ×0.989 ×0.943 ×1.012 / ×1.039 ×1.014 ×1.036 ×1.004 | ×1.000 / ×1.000 | 13/13, 13/13 | ×1.54–1.57 / ×1.59–1.83 | 1/1/1 | 61/61 per hold |

### 2.3 Bursts (pn per pulled frame; engine-off for calibration) and the per-frame checker

| Lane | fast 0.3 s (6 runs) | normal 1 s (4 runs) | slow 3 s (2 runs) | worst engine pn | D69 pn | checker: fast ×2 / normal ×2 |
|---|---|---|---|---|---|---|
| 27.0 p (load 5–6) | 12 frames, s 1.012–1.500 | 16 frames, s 1.028–1.500 | 19 frames, s 1.028–1.500 | ×1.015 | ×1.957 | 72, 73 / 159, 159 magnified frames, 0 off 1:1 (engine off: 70 of 74 at q 0.667) |
| 27.0 f (load 5–10) | 13 frames, s 1.012–1.500 | 16 frames, s 1.047–1.500 | 20 frames, s 1.021–1.500 | ×1.016 | ×1.957 | 72, 74 / 156, 158, 0 off (off: 70 of 74) |
| 17.5 (load ~5) | 12 frames, s 1.079–1.500 | 17 frames, s 1.012–1.500 | 20 frames, s 1.014–1.500 | ×1.022 | ×1.947 | 74, 74 / 159, 159, 0 off (off: 70 of 74) |

- **Raw ratios cannot judge a burst frame.** Against the native shots nearest in s (±0.04), raw ratios reach
  ×1.05–×1.075 on every lane. That includes frames at s 1.500 that are pixel-identical to the h120 hold. Comparing
  different s is the phase lottery.
- **Verify r2's 3 s pull frames:** pn ≤ ×1.014 (C3's frame ×0.997).

### 2.4 Rest identity and counters (engine-off vs engine, same build)

| Lane | rest ×3 | after a 1 s pull + release | after a 0.3 s pull + release | end of hold | counters |
|---|---|---|---|---|---|
| 27.0 p (load 5–8) | 0 px | 0 px | 0 px | 0 px | 1/1/1 in all 18 launches (14 rest-section + 4 holds) |
| 27.0 f (load 5–8) | 0 px | 0 px | 0 px | 0 px | 1/1/1 in all 18 launches |
| 17.5 (load 5–6) | 0 px | 0 px | 0 px | 0 px | 1/1/1 in all 18 launches |

0 px = below the status bar and above the home indicator. The whole-frame differences are the status bar's clock.

### 2.5 Smoke 18.6 (iPhone 16 Pro) and 26.5 (iPhone 17 Pro)

Both lanes give identical numbers:
- SF has the same axes (`opsz` 17–96), and the opsz-27.84 line is 181.409 vs 180.745 (in 24 pt units).
- Engine vs native opsz 24 at s 1.16 / 1.28: ×1.000 and 13 of 13. Against auto: ×1.293 / ×0.945 stem h. D69 ×1.28–×1.60.
- Rest 0 px; counters 1/1/1.
- Checker over a fast pull: 75 / 74 magnified frames, 0 off 1:1.
- Loads: shots at 1-min load 53–172 (the fresh simulators' first boot); the two rest shots taken at 199 / 187 were
  retaken automatically at 167 / 149.

## 3. A1, rewritten

| # | Check | Pass |
|---|---|---|
| A1 | Crispness of SwiftUI header text while magnified: as crisp as native, no blur. **Reference R(s)**: the same `Text` laid out natively at the magnified size (resting pt × s), with its optical size held at the resting size (`kCTFontOpticalSizeAttribute` = resting pt; demo flag `-ZTronGapBOpsz`; a font without an optical-size axis needs no pin). Same lane, same load rules. (a) Holds at `s` 1.25 and 1.5, and the twelve-size table (`s` 1.04–1.48 in 0.04 steps, holds 240·(`s` − 1) pt). (b) Bursts: fast (0.3 s) and normal (1 s) animated pulls with their releases, and one 3 s pull, ≥ 2 runs each with jittered shot starts; the per-frame checker over one fast and one normal pull. (c) Reported, not judged: the raw ratio against native text with the automatic optical size, and native's ±0.12 pt spread. | (a) Every glyph (8-connected ink component) is pixel-identical to R(s) after its own whole-pixel alignment, n of n, at 14 of 14 sizes. So stems and all edges are ×1.000, h and v. Glyph spacing may differ by ≤ 1 px (pen rounding). (b) Every pulled frame has a phase-normalized width ≤ 1.05 on stems and all edges, h and v. It uses the lane's native curve from its own reference shots, with calibration on the lane: native shots within ×0.96–×1.04, D69 holds ≥ ×1.25. And the checker shows 0 magnified frames off 1:1. |

**Why this is "as crisp as native" and measurable.**
- (a) is pixel identity with native CoreText drawing the same glyph design at the same px/em, so no blur can hide in it.
- (b) compares every edge with what native text produces at that edge's own sub-pixel phase. A frame passes only if no
  edge is wider than native's would be.
- The checker proves that the frames between shots were drawn 1:1.
- The old bound "≤ 1.05 vs native at the magnified size" compared two different glyph designs (C2) and different `s`
  (C3), and native itself misses it at ±0.12 pt (×0.932–×1.064).

Measured against this A1, all three lanes pass:
- (a) 14 of 14 sizes, 13 of 13 glyphs.
- (b) worst pn ×1.015 / ×1.016 / ×1.022 for 27.0 p / 27.0 f / 17.5.
- Checker: 0 frames off out of 72–159 magnified frames per pull.
- Calibration: native 0.973–1.032, D69 ≥ 1.300.

## 4. Design delta

- **§1 item 3:** replace "edges ×0.89–1.04 of native text" with "drawn exactly as native text of the same font at the
  zoomed size (pixel-identical glyphs at 14 of 14 tested sizes). Text laid out at the zoomed size uses another
  optical-size design of the system font and differs by ×0.89–×1.29."
- **§1 item 9:** replace with "Measured: every tested size is drawn as sharp as native text of the same design
  (pixel-identical glyphs). The ×1.29 size was the system font's optical size, not blur."
- **§4.4:** add after the density bullet:
  > Density is the only lever on SwiftUI text. Glyph origins snap to whole store pixels, and a 1:1 store under
  > nearest filters maps them by integer shifts. So the glyph images are those of the resting font design at
  > original·`s` px/pt (gap-B: identical to native text at the resting optical size at 14 sizes, and to a drawingGroup
  > at the same density). Sub-pixel phase, `contentsRect` shifts, the tie window and store-bounds rounding move glyphs
  > by whole pixels only. The tie bias stays as specified: it is harmless (identical glyphs at the sizes inside its
  > window) and it protects the nearest sampler at an exact ½-px tie.

  No formula changes.
- **§5:** no change. The rule text (allowed APIs, writes, observations) already covers everything used. The reference
  flag lives in the demo.
- **§7 A1:** replace with §3 above.
  - A6's `TextField` bound ("≤ 1.05 vs the resting field") has the same reference problem (C9: "the C2 phase effect
    again"). Use R(s) for the field's text, or the phase-normalized bound. Not measured here.
- **§8 Tests, UI (demo):** add the A1 lanes:
  - seam lab flags: `-ZTronGapBOpsz <rest pt>` (native reference at the resting optical size),
    `-ZTronGapBFontName <PostScript name>` (static-font control), `-ZTronGapBFontInfo 1` (axes and positions);
  - tools: `glyphcc.py` (glyph identity), `pn.py` / `gbburst.py` (phase-normalized bursts with the lane's curve),
    `gbdist.py` (the twelve-size table against both references);
  - the per-frame checker over the same pulls.
- **§9 R2:** replace with "R2 (resolved by gap-B): the outliers were SF's optical size (the reference), not the store.
  No engine change; A1 uses the resting-design reference."
- **§10:** item 1 becomes A1 as rewritten; add the M1 checks of §5 below.
- **§11.2 C2 / C3, §11.5 item 4:** answered by this note (d76-magnified.md is not edited here).

## 5. What the real iOS 15.0 / 16.0 lane (M1) must confirm

1. **Font axes.** With `-ZTronGapBFontInfo 1`: does 15.0 / 16.0's system font have the `opsz` axis? (iOS 13 had
   separate Text / Display cuts that switched at 20 pt.) Does `kCTFontOpticalSizeAttribute` pin it, i.e. does the opsz
   value in `vars` follow the pin, and does the 27.84 pt line width change with the pin?
2. **Twelve sizes.** On 15.0 and on 16.0, engine vs R(s): glyph identity n of n at every size (gbdist.py); the raw
   table against auto, report only. If 15 / 16 have no optical sizes, auto = R(s).
3. **Glyph-origin snapping.** At s 1.16: a lead sweep (`-ZTronGapBLead 0 / 0.1 / 0.25 / 0.5`, thin space) and
   `-ZTronSpikeRasterEnv 1`. The glyphs must be identical to the sweep's first shot (whole-pixel moves only), so that
   15 / 16's renderer also snaps glyph origins to whole store pixels. If it does not, rerun the h1 set there before
   accepting A1: `-ZTronGapBTie 0.5`, `-ZTronGapBShift 0.25 / 0.5`, notie, `-ZTronGapBRound 1`.
4. **Static-font control.** `-ZTronGapBFontName HelveticaNeue-Bold`, s 1.16 and 1.28: engine = native at 27.84 /
   30.72 pt, 13 of 13 components.
5. **Bursts.** Phase-normalized ≤ 1.05 per pulled frame (fast 0.3 s, normal 1 s, 3 s pull, and the releases), with D69
   ≥ ×1.25 for calibration; checker 0 frames off 1:1.
6. **Rest.** Identity 0 px engine-off vs engine (rest, after release, end of hold); counters 1 / 1 / 1.

## 6. Pre-existing (present with the engine off)

- **D69 run-to-run variation (27.0).** A D69 (engine off) hold at s 1.08 differs between launches by 282 px at 1 / 255,
  in the text row (pt y 183–201, x 139–267). It happened in 1 of 4 launches, preferred and forced alike
  (p1 ≠ p2 = f1 = f2); s 1.16 was 0 px in 4 launches. The magnified bitmap varies run to run; this is not a
  forced-vs-preferred difference. Seen in the twelve-size table as f27 vs p27 `off-1.08`.
- Nothing else found: 17.5 and the smoke lanes showed no engine-off anomaly in these scenarios.

## 7. Risks

- **The pin.** The reference relies on CoreText honouring `kCTFontOpticalSizeAttribute` for the system font. If a
  future OS ignores it, R(s) = auto and A1 (a) fails loudly. Then use the drawingGroup route `dg2` as the second
  reference (measured pixel-identical to the engine).
- **15 / 16 are unmeasured.** If their renderer positions glyphs at sub-pixel offsets in the store, (a) can fail on
  anti-aliasing without any blur. Then judge by (b) and rerun the h1 set (§5 item 3).
- **The look.** Users who expect magnified SF text to look like text set at the larger size will see the smaller
  optical design enlarged: slightly looser stems and spacing than the larger design, as in D69 today and at rest. That
  is magnification by definition; the re-layout look is `.keepTextSize`.
- **Meter blind spot.** The phase-normalized meter cannot see a dropped or doubled column at single-intermediate-pixel
  edges, so it must always run with the per-frame checker (q = 1).
- **Glyph positions.** While s changes, glyph positions step by whole pixels, like any pixel-snapped motion. A3's
  lateral ≤ 1 pt bound covers this (verify C6: ≤ 0.41 pt).

## 8. Files (beside this note)

- **`gap-B.patch`:** r3 + the gap-B flags; applies to 72ca7fc (`git apply --check` passed). **`gap-B-delta.patch`:**
  only the gap-B part, on top of r3 (`patch -p1`). The changes:
  - Demo: `GapBFont` (opsz pin, named font, font info), the thin-space lead, and VF origin columns in `VerifyLab`.
  - Library scratch flags in `HeaderRasterDensity.swift` (default off, behaviour unchanged): `-ZTronGapBTie`,
    `-ZTronGapBShift`, `-ZTronGapBRound`, the ratio log with on-screen fractions, and a per-layer target in the KVO
    re-apply.
- **`gap-B-tools.tgz`:**
  - lane scripts: `lane.sh`, `chain.sh`, `extra.sh`, `font.sh`, `smoke.sh`, `smokes.sh`, `d69ab.sh`, `shot.sh`,
    `burst.sh`, `build.sh`, `env.sh`;
  - meters: `pn.py`, `glyphs.py`, `glyphcc.py`, `gbdist.py`, `gbholds.py`, `gbrest.py`, `gbburst.py`, `gbextra.py`,
    `gbfont.py`, `gbsmoke.py`, `gbh1.py`, plus the earlier probes.
  - Paths inside point at the session scratchpad: set `G` in `env.sh`.
- **`gap-B-tables/`:** per-lane tables (twelve sizes, bursts) as printed by those meters.
