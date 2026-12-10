
## 12. Gap closure (d76-gaps, 2026-11-04)

An independent skeptic (gap-V) re-measured the three gap reports in `d76-gaps/` (`gap-A.md`, `gap-B.md`, `gap-C.md`, their
patches and `result-gap-*.json`) and ran A + B + C together. 27.0 and most of 17.5 ran 2026-11-04 (stopped at 12:42 by the user's pause, not on a finding);
the 17.5 lock lanes, two 17.5 re-checks, 27.0 A7 and the 18.6 check ran 2026-11-07 on the same build and simulators.
Notes, tables and tools: `d76-gaps/gap-V.md`, `gap-V.patch`, `gap-V-tables/`.

**Method.**
- Scratch worktree at 72ca7fc + `gap-C.patch` (r3 + gap-B + gap-C) + gap-A's lookup-counter hunk; the A-only files are
  byte-identical to `gap-A.patch`'s tree. One build carries every recipe behind its scratch flag, plus gap-V's diagnostics
  (warm-up scope, native counterparts) behind their own flags.
- Configs: **off** = engine absent (D69); **des** = the verified r3 design (FIX2); **all** = des + gap-A `repE` + gap-C
  `RestoreNil` + gap-C warm-up (`-ZTronGapCWarm 2`) = A + B + C.
- Lanes: 27.0 preferred (**p**), 27.0 `-ZTronForceAllFallbacks` (**f**), 17.5; one private simulator per lane, one booted at
  a time. PNGs lossless at 1-min load < 175 (home-indicator rows masked, see 12.11 C1). Timing interleaved, ≥ 3 reps, every
  run's load kept; cost runs only at load < 60. XCUI under the UI lock, the seam lab under the seam + UI locks.
- Harness slip, corrected: an in-process accessibility walk left the app's AX runtime on in the 27.0 p simulator for 30 min;
  the 27.0 p cost comparison was re-run with it off (4 reps) and both are reported.

### 12.1 Verdicts

| Gap | The report says | gap-V finds | Verdict |
|---|---|---|---|
| A — probes in the accessibility tree | fixed by `.accessibilityRepresentation { EmptyView() }` on each probe | XCUI tree and app walk identical to off, probes alive, on every lane | **confirmed** |
| B — A1's phase outliers | A1's reference was wrong (optical size); the engine equals native text of the resting design | ×1.000 and 13/13 identical glyphs vs R(s) at 12/12 sizes and both holds; bursts ≤ ×1.05 phase-normalized; checker 0 | **confirmed** |
| C part 2 — 17.5 rest identity | fixed by `contents = nil` before `setNeedsDisplay` on refused layers | 17.5 all and fix 15/15 0 px, des group E 1–2 px in 3/3; 27.0 p and f 45/45 | **confirmed** |
| C part 1 — cost | A9 impossible for the paragraph as written; native busy ≥ the engine's; warm-up in the header's subtree | visit + writes and warm-up confirmed; "native ≥ engine" refuted run for run; A9 (c) not shown | **partly refuted** |
| A + B + C together (A1–A10) | — | A1, A2, A4, A6, A8 pass on every lane; A3 passes on every lane (17.5 now run); A7 passes on 27.0 p / f and fails on 17.5 in flicks with platform views; A5 fails on 17.5 (launch-dependent look of Canvas and `drawingGroup` text); A9 (c) open on 27.0 p; A10 not built | **partly** |

**Overall: partly closed.** A, B and C part 2 are closed on every lane. C part 1 stays open (A9 (c) on 27.0 p; the
restated (b) holds). The combined run found two 17.5 defects of r3's design that A + B + C neither causes nor fixes (12.7):
platform layers one frame over-dense at flick starts, and a launch-dependent held look of Canvas and `drawingGroup` text.
Both must be fixed before M8b-s9 builds D76 (the user's rule: no measured defect is closed as a known limit).

### 12.2 Gap A — the probes and the accessibility tree

- **Recipe (gap-A's, unchanged).** `.accessibilityRepresentation { EmptyView() }` on each zero-size probe representable
  (an iOS 15.0 API). Never `.accessibilityHidden`, `.accessibilityElement(children: .ignore)` or `.hidden()` on the probe
  or on a probe-only wrapper.
- **27.0 p and f.** XCUI, 32 configs (UI lock 09:06–09:13, load 14 → 6, 0 failures). `repE` and all are identical to off,
  0 lines, at rest, at 60 / 120 pt holds and with a hidden header. des (r3's UIKit flags only) has 2 extra zero-size `Other`
  per tree, which reproduces §11 C10. The app-side walk is identical too. Hit tests equal off in 16/16 pairs. Clip lookups
  are hops 2 only (103–127 per run), with 0 misses and 0 refusals.
- **17.5.** XCUI, 32 configs, preferred and forced (UI lock 11:50–11:58, load 6 → 11, 0 failures): `repE` and all identical
  to off at rest, 60 / 120 pt and with a hidden header (16/16); des +2 zero-size `Other`. App walks identical (16/16).
  Hit tests equal off in 24/24 pairs.
- **The probes stay alive** in the same builds: checker 0 frames off 1:1 (12.3), counters 1/1/1 (12.6 A4).
- **Verdicts.** "Fixed": confirmed on every lane. "No rule text change": confirmed (§5.2 already requires probes that add
  nothing; the orchestrator note's untried leads are moot). The same modifier also removes the D31 anchor's element
  (12.11 PA1, confirmed on 27.0 p).

### 12.3 Gap B — A1's reference

- **Recipe (gap-B's).** No engine change. A1's reference R(s) is the same `Text` laid out natively at resting pt × s with
  `kCTFontOpticalSizeAttribute` = resting pt (demo `-ZTronGapBOpsz`).
- **Twelve sizes 1.04–1.48 and holds at s 1.25 / 1.5**, all vs R(s):
  - 27.0 p (load 5–127) and 27.0 f (6–138): ×1.000 on stems and all edges, h and v; 13/13 glyph components
    pixel-identical at 12/12 sizes and at both holds. Every 27.0 f PNG is 0 px from 27.0 p's.
  - Against native with automatic optical size: ×0.945–×1.293 (the s 1.16 outlier); phase-normalized ×0.982–×1.021.
    D69 vs R(s): ×1.28–×1.80.
  - 17.5 (load 6–10): the same table — ×1.000 and 13/13 at 12/12 and both holds; automatic ×0.945–×1.293;
    phase-normalized ×0.984–×1.023; D69 ×1.28–×1.83.
- **Bursts** (fast 0.3 s, normal 1 s, a 3 s pull; every sampled pulled frame, phase-normalized vs the lane's native curve):
  27.0 p 36 frames, worst ×1.022 (des ×1.010); 27.0 f 32 frames, ×1.015 (des ×1.006); 17.5 39 frames, ×1.026 (des ×1.008). D69 ×1.42–×1.96 (the
  lane calibration holds). Per-frame checker: 0 of 71–159 magnified frames per run off 1:1 (D69: 72–73 of 74–75); 17.5: 0 of 75–159 (D69: 72 of 74).
- **Verdict.** Confirmed on every lane. gap-B's side note on A6 is confirmed too (12.6 A6).

### 12.4 Gap C part 2 — rest identity after the density excursion

- **Recipe (gap-C's).** At every restore path, a layer the 1:1 test refused at its first raise gets `contents = nil`
  immediately before `setNeedsDisplay`, in the same transaction; 1:1 layers keep their contents object.
- **After a 120 pt pull and release**, extras groups A–E × 3 runs × off / des / fix / all (fix = des + `RestoreNil`):
  - 27.0 p: 45/45 engine shots 0 px vs off (load 4–151).
  - 27.0 f: 45/45 (one group-A run launched at load 136–152 caught the release and its engine-off shot differed from the
    other off runs by 14 476 px at the toggle row; re-run × 3 at load ≤ 24: 9/9 0 px, off vs off 0 px).
  - 17.5: all 15/15 and fix 15/15 0 px; des 12/15: group E differs by 1–2 px at 1/255 (pt x 165–171, y 81–82) in 3/3
    runs, which reproduces gap-C's cause; load 6–119 at launch (one shot ended at 214, result 0 px).
- **At rest with the probes installed** (A2), groups A–E, all vs off: 0 px on 27.0 p (load 16–99) and 27.0 f (7–15);
  17.5 (6–9).
- **End of a 120 pt hold and after a fast pull** (2 + 2 runs): all vs off 0 px, off vs off 0 px, counters 1/1/1, on 27.0 p
  and f, and on 17.5 (4/4).
- **Not re-measured:** the release video (gap-C's every-frame check).
- **Verdict.** Confirmed on every lane: the fix is needed on 17.5 (des group E 3/3) and changes nothing elsewhere.

### 12.5 Gap C part 1 — cost, the native reference and the warm-up

Native reference = the same 12-sentence paragraph grown by SwiftUI from 15 to 15·s pt in the same header slot (gap-C's
`-ZTronGapCNativePara`), interleaved with the engine (all) and off runs; busy per changing frame in the 1 s pull and 1 s
release windows.

1. **"Visit + writes meet A9; the first raise is 0.16–1.25 ms with the warm-up."** Confirmed. `-ZTronGapCCost`, normal pulls,
   T / P15 / P25 × 3: 27.0 p median 0.25–0.41 ms, p95 0.37–0.64, max 0.79–1.49, first pulled frame 0.21–0.38 (load ≤ 6);
   27.0 f p95 0.38–0.56, max 0.56–0.81, first 0.17–0.35 (≤ 7); 17.5 median 0.32–0.44, p95 0.46–0.75, max 0.60–1.61, first 0.50–1.24 (≤ 14).
2. **"Native SwiftUI costs as much main-thread time; the native reference's busy is equal to or above the engine's."**
   Refuted run for run (engine total ≤ native, per run and statistic):
   - 27.0 p, AX runtime off, 4 reps, load 4–6: P15 median 2/4, p95 4/4, max 1/4; P25 median 1/4, p95 2/4, max 0/4.
     Without each window's first 2 frames: P15 max 4/4; P25 max 0/4 (mid-pull 6.7–7.6 ms vs native 6.0–7.0).
   - 27.0 p, AX runtime on, 3 reps, load 9–55: P15 2/3, 3/3, 0/3; P25 3/3, 1/3, 0/3.
   - 27.0 f, 3 reps, load 5–9: P15 2/3, 3/3, 1/3; P25 2/3, 2/3, 1/3.
   - 17.5, 3 reps, load 6–13: P15 median 0/3, p95 1/3, max 1/3; P25 median 0/3 (+16–20 %), p95 0/3, max 1/3. gap-C's
     own 17.5 numbers (native 3.6–4.0 vs engine 3.9–4.2) already showed this.
   - On 27.0 the medians are within +1–9 %, on 17.5 +3–20 %. The max is the pull-start frame (11–31 ms; engine-off has it too, 12.11 C2) and, at
     s 2.5, mid-pull frames.
   - What does hold run for run: the engine's **added** busy (all − off) is below native's busy for the same text.
     27.0 p 8/8 (AX off) and 6/6 (AX on), 27.0 f 6/6: medians 1.5–3.3 ms vs native 3.2–4.4; p95 increments 2.3–4.1 vs native
     p95 5.3–5.9. 17.5 6/6: medians 1.87–3.26 vs 3.31–3.59, p95 2.07–3.87 vs 4.28–4.90. That is gap-C's restated A9 (b), and it holds.
3. **"A9 as written (redraw included) is impossible for the paragraph."** Confirmed: native itself runs at p95 4.7–9.6 ms
   for the same text (27.0 p, f).
4. **"Warm-up: found 2 levels up within 8–9 layers; the walk stays in the header's own subtree and never reaches an
   ancestor that contains the outer probe."** Confirmed with one correction:
   - 27.0 p and f, 12/12 launches: found at up = 2 (n 8 for a text header, 29 with extras); visit 0.31–1.42 ms, KVO
     0.54–5.33 ms. The walk's root holds 5 / 26 layers, none below the header and none drawn there; the root's parent holds
     the outer probe. 17.5, 6/6: the same topology (up = 2, root 5 / 24 layers, 0 below the header, parent holds the outer probe); visit
     0.74–7.76 ms, KVO 0.42–1.14.
   - Correction: that root is the parent of §4.2's clip container. At rest the clip container holds 2 layers (it exists only
     while pulled, §11 C11), so the text the warm-up must reach is outside it. §5.2's "a walk of the header's own layer
     subtree only (below the header's clip layer …)" does not cover the warm-up: rule-text delta in 12.9.
5. **"No extra dropped frames vs off"** (gap-C's restated A9 (c); gap-C left it OPEN). Not shown; stays OPEN.
   - 27.0 p, P15 normal × 10 (load 9–179, one run skipped at load > 60): all 1 drop in 9 runs vs off 0 in 10. With gap-C's
     4/25 vs 0/23, pooled 5/34 vs 0/33 (Fisher two-sided p ≈ 0.05); every drop is in the first 4 frames of the pull.
   - 27.0 p fast pulls: runs with a hitch all 6/9 vs off 5/9, all at the pull start. Pooled over every 27.0 p scenario:
     runs with a drop all 11/34 vs off 7/35.
   - 27.0 f: fast all 1 vs off 1 (of 9), normal 0 vs 0. 17.5 (load 5–38): 0 drops in every run and config, P15 normal
     0/13 vs 0/13, fast 0/3 vs 0/3, P25 and T 0/3 vs 0/3 at each speed.
   - No config reaches gap-C's ≥ 20 pulls per scenario and speed except 27.0 p P15 normal (with gap-C's runs).
6. **Memory (A9 (e)).** Footprint after the release, 27.0 p: engine +0.69–0.76 MB vs native +2.40–2.53 (2 reps, load
   10–19); 17.5 engine +6.4–7.6 MB vs native +8.6–9.2 (2 reps, load 15–36; engine-off +0.9–1.0). Footprint ≤ native in
   4/4; the engine's residue over engine-off on 17.5 is 5.5–6.2 MB. Heap by type was not run.

### 12.6 A + B + C in one build: A1–A10 per lane

Config all against engine-off (D69) of the same build, same lane. A1, A2, A6 and A9 are judged on the wording of 12.10;
the result on today's wording is given where it differs. Loads are 1-min averages at the runs.

| # | 27.0 p | 27.0 f | 17.5 |
|---|---|---|---|
| A1 | **pass**: ×1.000, 13/13 glyphs at 12/12 sizes and both holds; 36 burst frames, phase-normalized ≤ ×1.022; checker 0 off 1:1 | **pass**: the same; 32 frames ≤ ×1.015 | **pass**: the same; 39 frames ≤ ×1.026 |
| A2 | **pass** on the rows run: at rest with the probes 5/5 groups, after release 15/15, end of a refresh hold 2/2, after a fast pull 2/2, all 0 px | **pass**: the same rows (release group A re-run at load ≤ 24) | **pass**: the same rows, plus after a rotation at a 120 pt hold 2/2 0 px (off vs off 0 px, counters equal) |
| A3 | **pass**: pull with header text and with content text rows, \|seam\| 0.167 pt, lateral 0, steps ≤ 0.13; fling-hold = D69 (steps 0.19 vs 0.13, overlap as D69) | **pass**: 0.167 / 0 / ≤ 0.07; fling-hold steps 0.30 = D69 0.30 | **pass** (12.7): 6 rows PASS, \|seam\| ≤ 0.5, lateral ≤ 0.31, steps ≤ 0.14; fling-hold = D69 (overlap 71.2 both, steps 0.13 both) |
| A4 | **pass**: 1 / 1 / 1 in 24/24 engine and 24/24 off logs | **pass**: the same | **pass**: `content.body` and `header.content` 1 in 32/32; pulls, holds, releases and a rotation add 0; `header.builder` 2 at launch in 4/32, engine on and off alike (12.11 C6) |
| A5 | **pass**: changes only inside the header (extras row, header text, group D's material over the text), 0 px below it 10/10; all = des 10/10 (per-item: §11 C8) | **pass**: the same, 10/10 | **fails** on the amended A5 (12.10; as written it names neither kind): 0 px below the header 10/10, but the Canvas and `drawingGroup` text take one of two looks per launch with the engine (D69's or another raster, 1.6k–2.8k px, ≤ 247/255), des 2–4 of 4 and all 1–3 of 4 launches per hold; engine-off 12/12 identical (12.7) |
| A6 | **pass**: field ×1.00 / ×1.00 vs the pinned field at `s` 1.25 / 1.5 (today's wording: ×1.09 at 1.25, fails on its reference); rest and restore 0 px; switch / button / field hits equal 16/16; XCUI and app walk identical | **pass**: the same | **pass**: the same; hits 24/24 |
| A7 | **pass** on the rows run: 0 of 404–432 magnified frames off 1:1 (even at \|q − 1\| > 0.005), platform layers 0, 15/15 runs (text every second, text appearing, width change, rotation, dark mode, at a 120 pt hold with a field and a label; load 13–56); engine-off 119–432 of 119–434 at q 0.667. Flicks with field + label: not re-run on the combined build (UI lock contention) | **pass**: the same rows, 0 of 428–432 in 15/15 (load 7–15); engine-off 422–430. Flicks with field + label: §11: 0 of 262–266 (r3) | **fails in flicks**: 8, 7, 11, 13 frames per run (of 267–290) with a platform layer over-dense (q 1.07–1.21) at each flick start (r3's des 6, 9, 9), 12.7; **pass** on the rows run: 0 stale of 428–430 magnified frames per run, platform layers too, 10/10 runs (text every second, text appearing / disappearing, width change, rotation, dark mode, at a 120 pt hold with a field and a label); engine-off 424–428 of 426–431 (q 0.667, calibration) |
| A8 | **pass**: hops 2 only (103–127 per run), 0 misses, 0 refusals | **pass**: the same | **pass**: hops 2 only (120–136), 0 / 0 in 32 logs |
| A9 | (a) **pass**; (b) increment **pass** 8/8 (AX off) + 6/6, total **fails**; (c) **open**: P15 normal 5/34 vs 0/33 pooled with gap-C, every drop in the first 4 frames; (d) not re-measured; (e) footprint **pass** 2/2, heap by type not run | (a) **pass**; (b) increment **pass** 6/6, total **fails**; (c) 9 + 9 runs: fast 1 vs 1, normal 0 vs 0; (d), (e) not run | (a) **pass**; (b) increment **pass** 6/6, total **fails**; (c) 0 drops in every run: P15 normal 0/13 vs 0/13, fast 0/3 vs 0/3, P25 and T 0/3 vs 0/3 at each speed; (e) footprint **pass** 2/2 |
| A10 | **not met by the prototype**: the scope gate admits only `Gesture/UIKit` (5 hits, every one a D76 file); §5.3's extension and the coverage run are not built (§11 C17) | the same | the same |

A7's 17.5 rows run: 2 of 3 rounds (the third was cut on 2026-11-04 to keep the cost lane's interleave).
Not run on any lane: A2 after a morph and A7's morph rows (no morph in 72ca7fc, §11 C18), the release video (A2 gap-C row),
A9 (d) and heap by type.

### 12.7 What §11 could not run: the 17.5 seam rows, the 17.5 flicks and the D69 fling-hold (A + B + C)

Run 2026-11-07 on gV-175 (17.5, iPhone 15 Pro), seam + UI locks, the combined build (all = A + B + C). 1-min load at the
runs: 10–153 for the seam rows, 4–285 for the flick repeats (loads per run in `gap-V.md`). Judged by `seamcheck.py`
(PASS = |seam| ≤ 1 pt, lateral ≤ 1 pt, every 60 Hz jump fraction < 0.5) and the per-frame checker (`-ZTronVerifyFrames`,
a magnified layer is off 1:1 when q < 0.98 or q > 1.02).

| Row (17.5) | all (A + B + C) | D69 (engine off) | Verdict |
|---|---|---|---|
| pull, header text | PASS: \|seam\| 0.167, lateral 0, jumps 0.14 | PASS: 0.167 (overlap 0.167), 0, 0.03 | pass |
| pull, header + content text rows | PASS: 0.167, 0, 0.03 | — | pass |
| rotation at a 120 pt hold | PASS: 0.167 (overlap 0.087), lateral 0.307, jumps ≤ 0.13 | — | pass |
| app-animated width at a 60 pt hold | PASS: 0.167, lateral 0.269, jumps 0.07 | — | pass |
| app banner, refit pull | PASS: 0.5, 0, 0.11 | — | pass |
| fling-hold (the D69 run §11 lacked) | overlap 71.167 pt, gap 0.5, lateral 0, jumps 0.13 / 0.13 / 0.09 | overlap 71.167, 0.5, 0, 0.13 / 0.13 / 0.07 | = D69 (the lab's FAIL is the collapsed header over scrolling content, judged by its jumps, as on 27.0: all 0.19 / 0.30 vs D69 0.13 / 0.30 on 27.0 p / f) |
| flicks, header text | 0 of 267 magnified frames off 1:1 | 230 of 267 (q 0.64–0.77, the calibration) | pass |
| flicks, header text + `TextField` + `UILabel` | **8, 7, 11, 13 off 1:1 per run** (4 runs, 267–290 magnified frames each) | 230 of 267 | **fails** |

**The new 17.5 defect (flicks with platform views).** Every counted frame is a platform layer (the field's or the label's),
**over**-dense, q 1.07–1.21, in the three steepest frames of each flick's start (drawn `s` 1.08 → 1.20 → 1.31, while the
layer's density already equals the next frame's `s`: q·s = 1.20, 1.31, 1.40), 2–3 frames per flick, 3–4 flicks per run.
Another 18–38 frames per run sit at q 1.01–1.02 (platform layers, inside the checker's tolerance). r3's design (des = fix2)
does the same: 6, 9, 9 of 289–290, so A + B + C neither causes nor fixes it. Without platform views 0; on 27.0 p and f
§11 measured the same flicks with a field and a label at 0 of 262–266 (r3's design); they were not re-run on the combined
build (the UI lock stayed with other sessions from 13:25 to 15:06), but the combined build's 27.0 A7 rows show platform
layers 0 off in 30/30 runs. Not load: the first repeat ran at load 4–9 (all 7, des 6). Visual effect not measured in
pixels (a one-frame minification by 0.83–0.93 of the platform text; with the nearest filter it can alias). Under the user's
rules this is a one-frame look difference to fix, not a known limit. Next experiment: log, per platform view, the commit in
which its `contentScaleFactor` write lands against the commit of the drawn transform (`HeaderRasterTick`'s `s` vs the
presentation scale) on 17.5; candidate fixes: write platform views at the layout pass of the frame whose transform is
committed (the 27.0 order), or hold the platform density at min(s_prev, s) on a rising ramp.

**The new 17.5 nondeterminism (A5, held look).** At 60 / 120 pt holds, groups B and C, interleaved off / des / all × 3
(load 87–176, re-taken above 175) plus the 2026-11-04 shots: engine off is identical launch to launch (12/12, 0 px).
With the engine, the Canvas text (group C, pt x 239–309) and the `drawingGroup` text (group B, x 292–352) take one of two
looks per launch: D69's (0 px vs off) or another raster (1 636–2 752 px, up to 247/255, same ink and edge counts, so not
crisper). Changed launches: des 2/4, 2/4, 2/4, 4/4 and all 1/4, 3/4, 1/4, 3/4 (C 60, C 120, B 60, B 120). So "all = des"
cannot be stated on 17.5, and A5's 0 px vs D69 fails for these two kinds there; on 27.0 p all = des 10/10 and both are
deterministic. Not caused by A + B + C (des does it). The shots' logs carry no per-layer decisions, so the cause is not
attributed. Next experiment: per launch, log the visit's decision for those two layers (class, `drawsAsynchronously`,
contents type, `isOneToOne`, filter, tie bias) and find the one that flips.

### 12.8 Design deltas (§4, §7, §8, §10)

Adopt the three reports' design deltas (`result-gap-A.json`, `-B.json`, `-C.json` → `designDelta`) with these changes:

- **§4.5 warm-up (gap-C).** Replace "walk up from the inner probe within the header's own subtree, never to an ancestor
  that also contains the outer probe" with: start at the inner probe's host layer and climb one ancestor at a time; **stop
  before the first ancestor that contains the outer probe's layer** (this is the bound, not a fixed number of ancestors);
  visit that subtree, skipping the probes; observe `contentsScale` on the first non-foreign layer that passes the visit's
  drawn-layer test and invalidate the observation at once; if none is found, do nothing (no retry, no further climb).
  Measured topology: on 27.0 p / f the bound is the clip container's parent (root of 5–26 layers, all inside the header);
  the scratch recipe's cap of 4 ancestors crosses it when the header has no SwiftUI text (17.5: root = the window's
  content, 45 content layers, 3.1–3.5 ms).
- **§4.6 (gap-C).** Keep `contents = nil` on refused layers as gap-C wrote it (reproduced: 17.5 group E, 3/3 without,
  0/3 with).
- **§4.10 (gap-C).** Keep gap-C's split, but replace "Native reference busy is equal to or above the engine's" with: "The
  engine's added busy (engine − engine-off, same scenario) is below native SwiftUI's busy for the same text, run for run
  (27.0 p 8/8 and 6/6, 27.0 f 6/6, 17.5 6/6). The total is not: medians within +1–9 % of native on 27.0 and +3–20 % on 17.5, the max above native in
  most runs (the pull-start frame, pre-existing, and mid-pull frames at s 2.5)."
- **§4.3 / §4.5 (new, 17.5).** Two defects to fix before the build, each with its measured next experiment in 12.7:
  (1) a platform view's `contentScaleFactor` must not run ahead of its drawn transform: on 17.5 the platform layers carry
  the next frame's density for 2–3 frames at each flick's start (q 1.07–1.21); (2) the visit's decision for Canvas and
  `drawingGroup` layers must not depend on the launch: on 17.5 their held look is bimodal (des and all alike).
  §4.3's table must say where Canvas and `drawingGroup` content fall (raise, platform, stop or skip), with the 17.5 layer
  classes measured.
- **§7.** As 12.10.
- **§8.** Add the 17.5 flick run with a `TextField` and a `UILabel` in the header to the per-frame checker lane (0 frames
  off 1:1, platform layers included), and a launch-to-launch identity test of the held look (4 launches per config, groups
  B and C at 60 / 120 pt). Add to gap-C's hosted warm-up test: a header with no SwiftUI text (the walk stops below the outer probe's
  ancestors, observes nothing, writes nothing). Add the native counterparts used here as demo scenes: the opsz-pinned
  `TextField` reference (A6), the native paragraph and the native `.scaleEffect` reference (A9, pre-existing C2).
- **§10 (the M1 Mac's 15.0 / 16.0 lane).** Add: flicks with a field and a label in the header through the per-frame
  checker (17.5 fails there, 12.7; 15 / 16 run the same fallback path); the held look of groups B and C over 4 launches
  per config (bimodal on 17.5); `-ZTronSeamStart collapsed` with the app banner (18.6 hides it, 17.5 / 27.0 leave 52–91 pt,
  12.11 PA5); the probes' masked XCUI diff (gap-A); the twelve-size table against R(s) (gap-B); 17.5 group E after release
  without and with `contents = nil` (gap-C); the warm-up scope on 15 / 16 for a text header and a header without text (root, layer count, outer probe);
  the A6 field against the opsz-pinned field; A9 (b) as an increment, run for run.

### 12.9 (a) §5 rule-text deltas (exact)

1. **§5.2, `Allowed there` bullet** — replace
   > a walk of the header's own layer subtree only (below the header's clip layer, found from the inner probe and refused
   > when it also contains the outer probe);

   with
   > a walk of the header's own layer subtree only (below the header's clip layer, found from the inner probe and refused
   > when it also contains the outer probe), and once per process, at rest and outside any animation, a read-only walk of
   > the subtree of the highest ancestor of the inner probe that does not contain the outer probe;
2. **§5.2, same bullet** — replace
   > and `setNeedsDisplay`;

   with
   > and `setNeedsDisplay`; `contents = nil` immediately before that `setNeedsDisplay`, in the same transaction, when a
   > layer whose store did not map 1:1 is restored;
3. **§5.2, same bullet** — replace
   > key-value observation of `contentsScale` on the layers it changed

   with
   > key-value observation of `contentsScale` on the layers it changed and, once per process from the read-only walk, on
   > one SwiftUI-drawn layer, invalidated at once
4. **§5.3, scope gate** — replace
   > no assignment to a layer or view property other than `contentsScale`, `magnificationFilter`, `minificationFilter`,
   > `contentsRect`,

   with
   > no assignment to a layer or view property other than `contentsScale`, `magnificationFilter`, `minificationFilter`,
   > `contentsRect`, `contents` (only as `contents = nil`),
5. **§5 orchestrator note, third bullet** (not rule text): "Untried leads: `isHidden` on the probe's host view, and SwiftUI's
   `.hidden()`" → "Resolved by gap-A: `.accessibilityRepresentation { EmptyView() }` on the probe; `isHidden` leaves both
   nodes and is not an allowed write; `.hidden()` stops the engine."

No other rule text changes: gap-A's recipe and gap-B's reference are inside the current text.

### 12.10 (b) Acceptance criteria to change (§7)

- **A1** — replace with gap-B's text (reference R(s) = native text at resting pt × s with its optical size pinned to the
  resting pt; (a) every glyph component pixel-identical to R(s) after whole-pixel alignment, n of n, at the 12 sizes and both
  holds; (b) every pulled frame of fast, normal and 3 s pulls and their releases phase-normalized ≤ 1.05 on stems and all
  edges, h and v, with the lane calibration (native ×0.96–×1.04, D69 ≥ ×1.25) and 0 checker frames off 1:1; (c) the raw
  ratio against automatic optical size reported, not judged). Measured passing on 27.0 p, 27.0 f and 17.5.
- **A2** — add gap-C's rows: "17.5 group E (rotated 12° and 0.75-scaled text) after release: 0 px" and "the release video
  shows the header's text in every frame of the restore". The video row was not re-measured here.
- **A6** — replace "`TextField` text ≤ 1.05 at `s` 1.25 and 1.5 (vs the resting field)" with "`TextField` text vs a native
  field at 17·s pt with its optical size pinned to 17 (the R(s) of platform text): every stem and all-edge ratio ≤ 1.05,
  h and v, at `s` 1.25 and 1.5". Measured ×1.00 / ×1.00 on 27.0 p, 27.0 f and 17.5; against the resting field the same pixels
  are ×1.09 at `s` 1.25, so A6 as written fails on the reference, not on the engine. Replace "accessibility tree identical"
  with gap-A's masked XCUI diff (0 lines vs `-ZTronForceRasterDensityOff 1` at rest, 60 / 120 pt holds, a banner hold and a
  hidden header; preferred, forced and observer-forced) plus the in-process walk, with the probes alive in the same runs.
- **A9** — replace with:
  > (a) engine visit + writes ≤ 2 ms p95 and ≤ 4 ms max per pulled frame, the first pulled frame included (warm-up on);
  > (b) the engine's added main-thread busy per pulled frame (engine − engine-off, same scenario, interleaved, ≥ 3 reps,
  > load < 30) ≤ native SwiftUI's busy for the same text grown to pt·s, at the median and p95, run for run (the max is
  > bounded by (a) and (c): the pull-start frame varies 10–30 ms between engine-off runs, so differences of maxima are noise);
  > (c) no extra dropped frames vs engine-off, ≥ 20 pulls per config, fast and normal, load < 30, each drop attributed to
  > its interval; (d) stores ≤ s² × rest + 5 %; (e) after the release, no engine-owned live allocation (heap by type) and a
  > footprint ≤ the native reference's after its animation.

  This is gap-C's (a)–(e) with (b) stated as the increment it measures. Do not state (b) as "total ≤ native": the total
  fails run for run (12.5 item 2) because of the engine-off pull path (12.11 C2). (c) is not met yet (12.5 item 5).

- **A5** — add: "Canvas and `drawingGroup` content: one look per config, identical over 4 launches at each hold (groups B and
  C at 60 / 120 pt), and 0 px vs off where §4.3 classes the layer *skip* or *stop*". As written, A5 names neither kind, so
  17.5's launch-dependent look (12.7) slips through it; on the amended A5 it fails on 17.5 and passes on 27.0 p.
- **A7** — add the row "finger flicks (3 × 3000 pt/s, then a slow pull held 1 s) with a `TextField` and a `UILabel` in the
  header: 0 magnified frames off 1:1 (q outside 0.98–1.02), platform layers included". §11 ran it as an attack only; it
  fails on 17.5 (12.7).

No change to A3, A4, A8, A10.

### 12.11 Pre-existing findings, classified (engine absent, on the lane where each was seen, against a native counterpart)

Classes: **ztron defect** (native differs), **native behaviour** (native does the same), **harness artefact**, **unclassed**.
Native counterparts are demo scenes without ZTronScrollView (`-ZTronScreen gvnative`, `-ZTronGVNativeScale`, gap-C's native
paragraph).

| # | Claim (source) | Class | Lanes | Numbers |
|---|---|---|---|---|
| PA1 | The D31 anchor adds a zero-size element (gap-A 1) | ztron defect | 27.0 p, f, 17.5 | +1 `Other {0,62,0,0}` (27.0), `{0,59,0,0}` (17.5) with `-ZTronForceUIKitObserver`; a native header lists none. The empty representation on the anchor removes it: 0 lines (27.0 p, 17.5) |
| PA2 | The header background's accessibility idiom leaves an unlabelled element (gap-A 2) | ztron defect | 27.0 p, f, 17.5 | `Other {0,0,0,0}` without a background, `{0,-11,402,313}` / `{0,-9.3,393,308.3}` with the ambient one; a native header with a plain background lists none; the same idiom in plain SwiftUI adds `{0,62,402,240}` / `{0,59,393,240}`; an empty representation removes it |
| PA3 | The header's `.contain` container spans the viewport at rest (gap-A 3) | ztron defect | 27.0 p, 17.5 | `{0,62,402,778}` / `{0,59,393,759}` vs a native `.contain` header `{0,62,402,240}` / `{0,59,393,240}`; VoiceOver impact unmeasured |
| PA4 | A hidden header's controls stay in the XCUI tree, hittable, and taps do nothing (gap-A 4) | ztron defect | 27.0 p, f, 17.5 | switch 1→1, button Tap 0→0, hittable = true at unclipped frames y 124–128 (27.0) / 67–72 (17.5); a native header scrolled past: hittable = false at its real frame (y −450 / −455); a native zero-height clipped header: absent |
| PA5 | `snapHeader(to:)` collapsed before the first layout leaves the banner partly shown (gap-A, PROGRESS 08:47) | ztron defect (OS-dependent) | 27.0 p, 17.5, 18.6 | the banner stays 52 pt (27.0; pixels 2026-11-07: red image pt y 116–168, 2/2 launches, load 11–15) / 90.7 pt (17.5, walk) tall and its controls act; on 18.6 it is hidden fully (0 red rows, 2/2 launches, load 111–153), which reproduces gap-A; a native scroll view started past the header shows 0 pt; the API doc says it is applied at the first layout. gap-A's "does not take" is an under-collapse, not a no-op |
| B1 | D69's bitmap at s 1.08 differs between launches (gap-B 1) | unclassed | 27.0 p, f | not reproduced: 0 px in 5 + 4 launches (load 5–20); native `.scaleEffect(1.08)` 0 px in 4/4 |
| C1 | Home-indicator rows differ between runs (gap-C 1) | harness artefact | 27.0 f, 27.0 p, 17.5 | 6 452 px, max 124/255, pt y 861–866 (27.0 f; 27.0 p in 1 of 10 hold pairs); 17.5 rows 839–844; a system overlay's adaptive luminance, never app rows; masked |
| C2 | The engine-off pull-start frame is expensive (gap-C 2) | ztron defect | 27.0 p, f, 17.5 | first pulled frame busy, engine off: 27.0 p 9.8–29.0 ms (16 runs), 27.0 f 4.5–20.3; a native `.scaleEffect` magnification in the same slot, same interleaved runs: 0.2–4.5 (median 2.6–3.0), 0 drops; native font growth 1.0–12.0. 17.5: off 3.0–8.0 ms vs native `.scaleEffect` 0.9–1.9 and font growth 0.5–0.9 |
| C3 | A native paragraph animation leaves footprint (gap-C 3) | native behaviour | 27.0 p, 17.5 | native +2.40–2.53 MB after it ends (2 + 2 runs); engine-off −0.1 to −0.2; engine +0.69–0.76. 17.5: native +8.6–9.2 MB, engine-off +0.9–1.0, engine +6.4–7.6 |
| C4 | Host stalls of 100–700 ms during load spikes (gap-C 4) | harness artefact | all | 1-min load reached 211 (10:30) and 214 (11:37) from other sessions; cost runs gated at < 60 and one 27.0 p run skipped; screenshots re-taken above 175 |
| C6 | (new) 17.5: `header.builder` runs twice at launch in 4 of 32 launches, engine on and off alike (gap-V, A4) | unclassed | 17.5 | 0 of 48 launches on 27.0; already 2 at the first sample (t 0.8–2.0 s, before any pull), unchanged by pulls, holds and releases. No native counterpart exists for the builder closure; the next check is a native `ScrollView` with the same header view counting its body runs at launch over 32 launches |
| C5 | (new) 27.0 f, extras group A, one engine-off run differs from the other two by 14 476 px at the toggle row (gap-V) | harness artefact | 27.0 f | the launch ran at load 136–152 and the shot caught the toggle row mid-animation; re-run × 3 at load ≤ 24: off vs off 0 px |

Queue PA1–PA5 and C2 as fixes outside D76 (the user's rule: a measured difference is fixed or proven impossible).

### 12.12 New risks

1. **The warm-up's bound is not in the scratch recipe.** It climbs a fixed 4 ancestors; with a header without SwiftUI
   text it crosses the outer probe and walks 45 content layers (17.5, 3.1–3.5 ms). The design must stop at the outer probe
   (12.8, 12.9), and §8's hosted test must include a text-less header.
2. **Warm-up cost on 17.5** was 0.7–7.8 ms visit + 0.4–1.1 ms KVO in one launch each (ext-2: 8.9 ms): it must stay out of
   appearance animations (gap-C's risk, now measured on the slow end).
3. **A9 (c) is open:** pull-start drops 27.0 p P15 5/34 vs 0/33 pooled with gap-C; 27.0 f and 17.5 show no extra drops
   (fast 1 vs 1 of 9; 17.5 0 in every run), but no lane reaches 20 pulls per config and speed except 27.0 p P15 normal.
4. **The total busy is above native at the pull start** because of C2; D76 inherits it until C2 is fixed.
5. **UIKit platform text other than `TextField`** (`UILabel` ×1.07–1.08, a `draw(_:)` view ×1.06 at s 1.25 against native
   with automatic optical size) has no pinned reference yet; A6 covers only the field.
6. **Harness:** an in-process accessibility walk leaves the app's AX runtime on in that simulator and shifts cost numbers;
   cost lanes must reset `ApplicationAccessibilityEnabled` first. `vcost.sh`'s pace mode reused another mode's labels.
7. **17.5 platform views at flick starts** (12.7): 2–3 frames per flick over-dense by 7–21 %, r3's design included; the
   pixel effect is unmeasured and 15 / 16 run the same path.
8. **17.5 held look of Canvas and `drawingGroup` text depends on the launch** (12.7); the cause is not attributed.
9. **Harness:** zsh does not split an unquoted argument string, so a launch with `$A` passes one argument; use `${=A}` or
   an array (one discarded 27.0 run).
