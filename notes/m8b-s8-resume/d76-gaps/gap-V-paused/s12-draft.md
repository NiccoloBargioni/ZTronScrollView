
## 12. Gap closure (d76-gaps, 2026-11-04)

An independent skeptic (gap-V) re-measured the three gap reports in `d76-gaps/` (`gap-A.md`, `gap-B.md`, `gap-C.md`, their
patches and `result-gap-*.json`) and ran A + B + C together. Notes, tables and tools: `d76-gaps/gap-V.md`, `gap-V.patch`.

**Method.**
- Scratch worktree at 72ca7fc + `gap-C.patch` (r3 + gap-B + gap-C) + gap-A's lookup-counter hunk; the A-only files are
  byte-identical to `gap-A.patch`'s tree. One build carries every recipe behind its scratch flag, plus gap-V's diagnostics
  (warm-up scope, native counterparts) behind their own flags.
- Configs: **off** = engine absent (D69); **des** = the verified r3 design (FIX2); **all** = des + gap-A `repE` + gap-C
  `RestoreNil` + gap-C warm-up (`-ZTronGapCWarm 2`) = A + B + C.
- Lanes: 27.0 preferred (**p**), 27.0 `-ZTronForceAllFallbacks` (**f**), 17.5; one private simulator per lane, one booted at
  a time. PNGs lossless at 1-min load < 175 (home-indicator rows masked, see 12.10 C1). Timing interleaved, ≥ 3 reps, every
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
   - 27.0 f: fast all 1 vs off 1 (of 9), normal 0 vs 0. 17.5 ⟨C175pace⟩
   - No config reaches gap-C's ≥ 20 pulls per scenario and speed except 27.0 p P15 normal (with gap-C's runs).
6. **Memory (A9 (e)).** Footprint after the release, 27.0 p: engine +0.69–0.76 MB vs native +2.40–2.53 (2 reps, load
   10–19); 17.5 engine +6.4–7.6 MB vs native +8.6–9.2 (2 reps, load 15–36; engine-off +0.9–1.0). Footprint ≤ native in
   4/4; the engine's residue over engine-off on 17.5 is 5.5–6.2 MB. Heap by type was not run.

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
- **§7.** As 12.10.
- **§8.** Add to gap-C's hosted warm-up test: a header with no SwiftUI text (the walk stops below the outer probe's
  ancestors, observes nothing, writes nothing). Add the native counterparts used here as demo scenes: the opsz-pinned
  `TextField` reference (A6), the native paragraph and the native `.scaleEffect` reference (A9, pre-existing C2).
- **§10.** Add: the warm-up scope on 15 / 16 for a text header and a header without text (root, layer count, outer probe);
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

No change to A3–A5, A7, A8, A10.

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
| PA5 | `snapHeader(to:)` collapsed before the first layout leaves the banner partly shown (gap-A, PROGRESS 08:47) | ztron defect | 27.0 p, 17.5 | the banner stays 52 pt (27.0) / 90.7 pt (17.5) tall and its controls act; a native scroll view started past the header shows 0 pt; the API doc says it is applied at the first layout. gap-A saw 18.6 hide it fully (not run here) |
| B1 | D69's bitmap at s 1.08 differs between launches (gap-B 1) | unclassed | 27.0 p, f | not reproduced: 0 px in 5 + 4 launches (load 5–20); native `.scaleEffect(1.08)` 0 px in 4/4 |
| C1 | Home-indicator rows differ between runs (gap-C 1) | harness artefact | 27.0 f, 27.0 p, 17.5 | 6 452 px, max 124/255, pt y 861–866 (27.0 f; 27.0 p in 1 of 10 hold pairs); 17.5 rows 839–844; a system overlay's adaptive luminance, never app rows; masked |
| C2 | The engine-off pull-start frame is expensive (gap-C 2) | ztron defect | 27.0 p, f, 17.5 | first pulled frame busy, engine off: 27.0 p 9.8–29.0 ms (16 runs), 27.0 f 4.5–20.3; a native `.scaleEffect` magnification in the same slot, same interleaved runs: 0.2–4.5 (median 2.6–3.0), 0 drops; native font growth 1.0–12.0. 17.5: off 3.0–8.0 ms vs native `.scaleEffect` 0.9–1.9 and font growth 0.5–0.9 |
| C3 | A native paragraph animation leaves footprint (gap-C 3) | native behaviour | 27.0 p, 17.5 | native +2.40–2.53 MB after it ends (2 + 2 runs); engine-off −0.1 to −0.2; engine +0.69–0.76. 17.5: native +8.6–9.2 MB, engine-off +0.9–1.0, engine +6.4–7.6 |
| C4 | Host stalls of 100–700 ms during load spikes (gap-C 4) | harness artefact | all | 1-min load reached 211 (10:30) and 214 (11:37) from other sessions; cost runs gated at < 60 and one 27.0 p run skipped; screenshots re-taken above 175 |
| C5 | (new) 27.0 f, extras group A, one engine-off run differs from the other two by 14 476 px at the toggle row (gap-V) | harness artefact | 27.0 f | the launch ran at load 136–152 and the shot caught the toggle row mid-animation; re-run × 3 at load ≤ 24: off vs off 0 px |

Queue PA1–PA5 and C2 as fixes outside D76 (the user's rule: a measured difference is fixed or proven impossible).

### 12.12 New risks

1. **The warm-up's bound is not in the scratch recipe.** It climbs a fixed 4 ancestors; with a header without SwiftUI
   text it crosses the outer probe and walks 45 content layers (17.5, 3.1–3.5 ms). The design must stop at the outer probe
   (12.8, 12.9), and §8's hosted test must include a text-less header.
2. **Warm-up cost on 17.5** was 0.7–7.8 ms visit + 0.4–1.1 ms KVO in one launch each (ext-2: 8.9 ms): it must stay out of
   appearance animations (gap-C's risk, now measured on the slow end).
3. **A9 (c) is open:** pull-start drops 27.0 p P15 5/34 vs 0/33 pooled with gap-C ⟨17.5⟩.
4. **The total busy is above native at the pull start** because of C2; D76 inherits it until C2 is fixed.
5. **UIKit platform text other than `TextField`** (`UILabel` ×1.07–1.08, a `draw(_:)` view ×1.06 at s 1.25 against native
   with automatic optical size) has no pinned reference yet; A6 covers only the field.
6. **Harness:** an in-process accessibility walk leaves the app's AX runtime on in that simulator and shifts cost numbers;
   cost lanes must reset `ApplicationAccessibilityEnabled` first. `vcost.sh`'s pace mode reused another mode's labels.

