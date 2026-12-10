# cost2-P: the two 17.5 defects of d76 §12.7 (flick over-density, bimodal Canvas / drawingGroup look)

Base: 72ca7fc + cost-K.patch (K = ALL + `-ZTronCostFast 1 -ZTronCostLazyDebug 1 -ZTronCostNoFade 1`).
**Recommended candidate c2** = K + `-ZTronP2Gate 2 -ZTronP2RB raise` (scratch flags in `HeaderRasterDensity.swift`).
Also measured: c = K + `-ZTronP2Gate 1 -ZTronP2RB raise` (strict gate), g (gate 1 only), L (`-ZTronSpikeRasterPhase layout`).
Lanes: 17.5 (s2p-175, iPhone 15 Pro), 27.0 p and 27.0 f (`-ZTronForceAllFallbacks`) (s2p-27, iPhone 18 Pro). Debug.
Patches: `cost2-P.patch` (full vs 72ca7fc), `cost2-P-delta.patch` (on top of cost-K; both checked with `git apply --check`).
Diagnostics (`-ZTronP2Log`, `-ZTronP2Dec`, `-ZTronP2Plat`, the `P2` enum, the after-commit observer) are scratch
only and must not ship (`P2` uses `String(describing: type(of:` and a `CFRunLoopObserver`, both outside §5).

## 1. Defect 1: flick over-density (17.5)

### Attribution
Per commit (`-ZTronP2Log 1`: a `CFRunLoopObserver` at `beforeWaiting`, order 2 100 000, after CA's commit observer,
printing each platform view's committed `contentScaleFactor` and the largest SwiftUI drawn layer's committed
`contentsScale` against the committed on-screen scale; plus each write with its origin and the model-tree scale):

- On 17.5, with a platform view (TextField, UILabel) in the header, SwiftUI runs some updates **outside the display
  cycle** (touch / timer delivery) and renders them only in the next display cycle. The tick (update phase) and the
  probe's layout pass of that run-loop turn commit the density for the new `s` in a commit whose model tree still
  carries the **old** transform. The transform only moves in the next commit.
- So the defect is not platform-only. In those intermediate commits both kinds of layer are over-dense (q > 1):
  - SwiftUI's drawn layers: committed density 1.0625 / 1.1250 × native.
  - Platform layers: the same.
- The XCUI checker reported only the platform layers. In our harness the SwiftUI layers were over-dense too.
- No over-density in these cases:
  - Header text only (no platform view): 0 frames. SwiftUI stays in the display cycle.
  - Animated pulls: 0 frames.
  - 27.0, p and f: 0 frames.
- Reproduced without XCUI with `-ZTronP2Steps "<pt>,<steps>,<interval>[,<cycles>]"`:
  - Setup: seam lab; unanimated `state.scroll(to:)` steps from a Timer at 60 and 120 Hz; hold 0.3 s; animated
    release; 3 cycles; with `-ZTronSeamHeaderExtra field,uilabel`.
  - K: 33 over-dense frames at 60 Hz and 18 at 120 Hz, q up to 1.12.
  - This matches §12.7's XCUI flicks (q 1.02–1.21, 9–11 frames per run).

### Approaches
| Approach | Mechanism | Result | Verdict |
|---|---|---|---|
| `-ZTronP2Plat layout` | platform writes only in the layout pass | platform still over (the layout pass of the same commit has no transform either) | rejected |
| `-ZTronP2Plat model` | platform density = native × the view's model-tree on-screen scale | platform 0 over; SwiftUI layers still over (18 / 33) | rejected |
| gate 1 (`-ZTronP2Gate 1`, c) | write only in a pass whose model tree carries `s`: `max(drawnScale(probe.layer, in: container), 1) == max(s, 1)` within 1e-3 relative; otherwise defer, without a visit | all lanes 0 off (§3); every tick defers (it runs before the render), so it is layout-only writes everywhere: 17.5 deferrals 36–249 per run, 27.0 too | works; cost question (§4) |
| **gate 2 (`-ZTronP2Gate 2`, c2)** | the tick still writes `s` before the render (the prototype's timing: one display per frame) **unless** a later pass saw the model tree without its update's transform in the last 0.5 s. Any non-tick pass that finds the model tree without `s` (a) marks that time, and (b) if a tick of this update already wrote `s`, re-applies the density of the transform the model tree carries (`apply(scale: m)`, origin "fix") in the same commit | all lanes 0 off (§3); 27.0 p / f: 0 deferrals, 0 fixes (identical to K's timing); 17.5 pulls: 0 deferrals; 17.5 steps: 141–156 deferrals + 18 in-commit fixes per run | **kept** |

Why gate 2 holds:
- An update inside the display cycle commits the tick write and the render together, as K does.
- An update outside the display cycle:
  - Its first tick may write `s`.
  - Its layout pass then puts back the committed transform's density in the layout phase. That is before the
    display phase, so only the corrected density is drawn and committed.
  - The next 0.5 s of ticks defer.
  - The render commit's layout pass writes `s`, now that the model tree carries `s`.
- The KVO re-apply (§4.5 Resets) re-applies the recorded density. With the gate, that density always belongs to
  the committed transform.

## 2. Defect 2: bimodal Canvas / drawingGroup look (17.5)

### Attribution
The per-launch decision log (`-ZTronP2Dec 1`) shows how Canvas and drawingGroup are drawn:
- 17.5: an `RBDrawingView`. Its `RenderBoxLayer` has `contents == nil` and one delegate-less `RBSurfaceContentsLayer`
  child that holds an `IOSurface`.
- 27.0: an `RBDrawingLayer` with an `RBSurfaceContents` child.

The §4.3 table classifies the parent only by the needs-display rule: contents nil **and** `needsDisplay()`. Whether
`needsDisplay` is set at the engine's first visit depends on launch timing.
- So per launch, the layer is either raised or skipped.
  - Raised: crisp, and kept by the per-frame redraw.
  - Skipped: stays at native density.
- On 17.5 that gives two looks over 4 launches at B/C × 60/120.
- On 27.0, K already raises the layer at holds (needsDisplay is set later), so 27.0 has a single, raised look.
- K's pulls on both OSes have stale surfaces: the layer is raised by some frames' needs-display and not by others.
  - 17.5: 112 of 203 frames blurred, 5 over.
  - 27.0 p normal: 52 blurred and 48 over, of 217 frames.

### Approaches
| Approach | Mechanism | Result | Verdict |
|---|---|---|---|
| skip (`-ZTronP2RB skip`) | a contents-less layer with sublayers is never raised | one look (= off) at holds; but an RB layer inserted mid-hold is still raised for its first frame by the needs-display rule (a one-frame jump); and 27.0's established look is raise (Canvas mid / ink sharpness: raise 0.187, off 0.263) | rejected |
| **raise** (`-ZTronP2RB raise`) | a delegate layer whose delegate-less sublayer holds non-`CGImage` contents is drawn: always raise | see the bullets after this table | **kept** |
| raisef | raise + nearest filters / tie bias on the surface child | = raise in pixels (child bounds 0: filters do not apply) | not needed |

Raise results:
- 17.5 A5: 4 of 4 launches identical. It is also crisper (mid / ink sharpness, lower is crisper):
  - Canvas: 0.25 → 0.16 and 0.27 → 0.14.
  - drawingGroup: 0.20 → 0.17 and 0.20 → 0.14.
- 27.0: identical to K (0 px).
- RB surfaces per frame: 0 off in pulls and in the canvastick row (Canvas and drawingGroup inserted every 1 s).

### §4.3 classification: new row, above `platform subtree`
| Layer | Action |
|---|---|
| delegate set, `contents == nil`, with a delegate-less sublayer whose contents are not a `CGImage`. This is SwiftUI's `Canvas` and `drawingGroup()`: on 17.5 an `RBDrawingView` / `RenderBoxLayer` with an `RBSurfaceContentsLayer` child; on 27.0 an `RBDrawingLayer` with an `RBSurfaceContents` child | **raise** the parent: record it, set `contentsScale = original·s`, and apply filters and tie bias by the 1:1 test. The surface child gets no write. The needs-display rule does not decide this layer |

How Canvas and drawingGroup layers are classified:
- The drawing layer: **raise**, by the row above.
- Its surface child: **skip**.
- A `drawsAsynchronously` or `CAMetalLayer` variant: **stop**, by the existing row. Not seen on 17.5 or 27.0.

## 3. Results per lane (VerifyLab per-frame checker, 1:1 = q in 0.98–1.02, "off" = magnified frames outside)

| Check | 17.5 K | 17.5 c | 17.5 c2 | 27.0 p K | 27.0 p c / c2 | 27.0 f c / c2 |
|---|---|---|---|---|---|---|
| XCUI flicks, field + label, 3 runs | off 10 / 9 / 8 (platform) | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 · 0 / 0 / 0 | 0 / 0 / 0 · not run (UI lock held); c2 f = K timing (0 deferrals) |
| steps 60 / 120 Hz, field + label | over 33 / 18 (q ≤ 1.12) | 0 (2 reps) | 0 (2 reps) | 0 | 0 · 0 | 0 · 0 |
| pulls 0.15 / 1.0 s, field, label, canvas, dgtext | RB 112 / 203 blurred + 5 over | 0 | 0 | RB 52 blurred + 48 over (1.0 s) | 0 · 0 | 0 · 0 |
| A7 rows at 120 pt (tick, appear, width, rotate, dark, canvastick) | RB off 56 per canvastick run | 0 in 12 / 12 | 0 in 6 / 6 | — | 0 in 6 / 6 · 0 in 6 / 6 | 0 in 6 / 6 · 0 in 6 / 6 |
| A5: B, C × 60 / 120, 4 launches | two looks | one look, = kraise 0 px | one look over 2 launches, = c 0 px | one look | one look, c = K 0 px · c2 = c 0 px | one look, p = f 0 px · c2f = cf 0 px |
| A2 after release, B / C × 2 | — | 0 px vs off (to 835 pt) | (gate: n/a at rest) | — | — | — |

Loads: the checker runs were taken at 1-min loads of 10–400. The off counts do not depend on load (K reproduces at
every load; c and c2 are 0 at every load).

## 4. Cost (A9 b′ style: interleaved, 1-min load < 30 at each run, busy ms per pulled frame; sign = runs with cfg ≤ K)

Batches (each config interleaved per rep, ABBA order, NT25 = native text reference; loads per run in out/*/runs.txt):

| Lane / batch | Scenario | pooled med / p95 / start (ms): K | cfg | cfg ≤ K: med / p95 / start |
|---|---|---|---|---|
| 17.5 #1 (4 reps, load 9–27) | P25 n | 3.67 / 5.60 / 5.80 | c 3.52 / 5.21 / 4.33 | 2/4 · 2/4 · 3/4 |
| | P25X n | 3.90 / 5.68 / 9.01 | c 4.00 / 5.53 / 6.16 | 2/4 · 3/4 · 3/4 |
| | P25X f | 4.42 / 7.76 / 8.04 | c 4.06 / 7.99 / 8.49 | 4/4 · 2/4 · 3/4 |
| 17.5 #1+#2 (12 reps, load 9–27) | P25 f | 3.84 / 6.25 / 3.87 | c 3.76 / 6.42 / 5.22 | 5/12 · 5/12 · **2/12** |
| | P25 n | 3.66 / 5.43 / 5.43 | c 3.45 / 5.13 / 4.06 | 8/12 · 7/12 · 7/12 |
| 17.5 #3 (6 reps, load 9–29) | P25 f | 4.20 / 6.46 / 6.86 | c 3.83 / 6.24 / 4.52 · g 4.12 / 6.87 / 5.79 · L 4.05 / 6.46 / 3.86 | c 5/6 · 3/6 · 4/6; g 4/6 · 2/6 · 4/6; L 5/6 · 4/6 · 5/6 |
| | P25X f | 4.26 / 7.47 / 7.92 | c 4.15 / 7.50 / 7.65 · g 3.93 / 7.35 / 6.98 · L 4.19 / 8.28 / 8.73 | c 4/6 · 3/6 · 3/6; g 4/6 · 4/6 · 4/6; L 4/6 · 2/6 · 3/6 |
| 17.5 #4 (6 reps, load 10–27) | P25 f | 4.09 / 6.55 / 6.85 | c2 4.12 / 6.06 / 4.56 | 3/6 · 3/6 · 5/6 |
| | P25 n | 3.80 / 5.02 / 4.98 | c2 3.67 / 5.46 / 6.66 | 3/6 · 1/6 · 3/6 |
| | P25X f | 4.01 / 6.23 / 6.20 | c2 4.16 / 6.55 / 8.71 | 1/6 · 2/6 · 3/6 |
| 27.0 p #1 (6 reps, load 9–13) | P25 f | 3.95 / 7.58 / 13.65 | c 3.84 / 7.25 / 18.88 · g 3.90 / 5.82 / 13.82 · L 4.02 / 7.03 / 12.88 | c 4/6 · 4/6 · 3/6; g 3/6 · 5/6 · 3/6; L 4/6 · 4/6 · 3/6 |
| | P25 n | 3.38 / 5.18 / 12.38 | c 3.79 / 5.51 / 11.98 · g 3.74 / 5.67 / 16.81 · L 3.65 / 5.51 / 12.55 | c **2/6 · 2/6** · 3/6; g 2/6 · **0/6** · 3/6; L **1/6 · 1/6** · 4/6 |
| 27.0 p #2 (6 reps, load 8–11) | P25 f | 3.41 / 6.87 / 11.47 | c2 3.59 / 5.82 / 10.74 | 3/6 · 4/6 · 4/6 |
| | P25 n | 3.64 / 5.49 / 18.27 | c2 3.48 / 4.97 / 15.68 | 5/6 · 4/6 · 4/6 |

Reading:
- Batch-to-batch noise is large. The 17.5 #1+#2 P25 f start (c ≤ K 2/12) did not replicate in #3 (4/6), and
  c2 ≤ K on 17.5 #4 was 1/6 on P25X f median, for a config that runs K's timing in animated pulls (0 deferrals).
- The one pattern that repeats is on 27.0 P25 normal: layout-only writes (g, L, c) were above K on median / p95 in
  4–6 of 6 runs. Gate 2 removes it. On 27.0 it never defers (K's timing): c2 ≤ K 5/6 median, 4/6 p95.
- So neither change raises the cost measurably:
  - The RB raise adds only a sublayer scan in `isDrawn`. P25 has no RB layer.
  - Gate 2 adds two ancestor walks per apply, and work only on 17.5 updates that run outside the display cycle.
- Every config stays below NT25 at start (NT pooled start 7.2–8.5 ms on 17.5).


## 5. Design deltas (§4, §7, §8, §10)
- **§4.3**: the new row in §2. The needs-display rule no longer decides a surface-backed layer.
- **§4.5 Write**, replacing "M3 starts with layout-only writes…". The engine writes `s` only in a pass whose model
  tree can carry `s` in the same commit:
  - The tick writes `s` (it runs before SwiftUI's render in the same transaction). The exception is when a later pass
    found, within the last 0.5 s, a model tree without its update's transform: an update outside the display cycle.
  - Every other pass (layout, sublayers) compares `max(drawnScale(innerProbe.layer, in: container), 1)` with
    `max(s, 1)` (1e-3 relative).
    - On a mismatch it marks the time.
    - If a tick already wrote `s`, it re-applies the density of the scale the model tree carries. That is a restore
      when that scale is 1.
    - It writes nothing else.
  - Restore at rest goes through the same check, so the rest identity is reached in the commit where the transform
    reaches 1.
- **§4.7 Failure detection**: a transform between the probe and the container (none today: the library places the
  probe under the stretch effect) would make `m ≠ s` forever. Gate 2 then keeps the density of the probe's own
  on-screen scale. That is a density choice, never a wrong geometry. The unit tests cover it.
- **§7 acceptance**:
  - A3 / A7 gain the canvastick row: Canvas and drawingGroup inserted every 1 s in a hold, 0 RB surfaces off.
  - A1 / A3 gain the steps harness: field + label at 60 / 120 Hz, 0 off.
  - The per-frame checker gains the RB-surface rule: the q of the surface child against its parent's on-screen
    scale.
- **§8 tests**: unit tests of the raster core for:
  - the surface-backed row (raise the parent; the child is untouched);
  - the gate predicate (equal, unequal, rest, collapse < 1, the 0.5 s window, a fix only when a tick wrote).
  - The steps harness and canvastick rows become demo UI or seam rows.
- **§10**: §7 of this file.

## 6. §5 rule-text deltas
Neither change needs anything new from §5.2 or §5.3.
- The gate only reads `transform` on the inner probe's ancestors up to the header's clip layer. That is inside "a
  walk of the header's own layer subtree".
- The fix re-applies the same recorded properties.
- The RB parent is a layer drawn in that subtree (its drawing is its surface child). Only `contentsScale` and the
  filters / `contentsRect` are written.
- The surface child is only read (`delegate`, `contents` type via `CFGetTypeID`).
- No class names are used.

One clarifying delta, because §5.4 lists the core's policy cases verbatim:

**§5.4 (SPEC S14 §3, header raster core)**: replace
> the layer policy table (drawn, needs-display, image, `.resize`, asynchronous, platform subtree, `CAMetalLayer`);

with
> the layer policy table (drawn, needs-display, surface-backed (a contents-less layer whose delegate-less sublayer
> holds non-`CGImage` contents), image, `.resize`, asynchronous, platform subtree, `CAMetalLayer`); the commit gate
> (the tick writes unless an update outside the display cycle was seen in the last 0.5 s; any other pass writes only
> when the model tree's drawn scale equals `max(s, 1)` and otherwise puts back that scale's density);

## 7. M1 lane (real 15.0 / 16.0, Xcode 26.x)
1. XCUI flicks (`testVerifyFlicks`) with field + label: K against c2, 3 runs each. Expect 0 magnified frames off 1:1,
   including platform layers and RB surfaces.
2. Steps harness: `-ZTronP2Steps 15,12,0.0167` and `15,12,0.0083` with field + label and `-ZTronP2Log 1`.
   - Expect 0 over / blurred frames.
   - Record the deferral and fix counts. On 15 / 16, SwiftUI may run more updates outside the display cycle;
     expect more fixes, never an off frame.
3. Canvas and drawingGroup layer shapes on 15 / 16 (`-ZTronP2Dec 1`): is it the same contents-less delegate layer
   with a delegate-less surface child?
   - If 15 / 16 draws them into the layer's own backing store, the existing raise row covers it.
   - If `drawsAsynchronously`, stop.
4. A5 over 4 launches, groups B and C at 60 / 120 pt: c2 against off. Expect one look per config.
5. The canvastick A7 row at 120 pt: expect 0 RB surfaces off.
6. A10 group E (`rot`, `scaled`) under c2: the gate with an extra transform. Expect 0 px against c and no off frame.
7. Cost: the same interleaved K / c2 batch (P25 normal / fast, P25X fast, 6 reps, load < 30).

## 8. Risks
- **The 0.5 s window and in-commit fix (mode 2).**
  - The first update outside the display cycle after a quiet period does one extra visit: the fix, 18 per steps run
    on 17.5.
  - Its correctness rests on the layout pass running in the same commit as the tick. The tick always calls
    `setNeedsLayout` on the probe.
  - If UIKit ever committed without that layout pass (the probe off-window, an OS change), that one commit would be
    over-dense. This is why M1 step 2 matters.
- **Gate tolerance (1e-3 relative) and the container.**
  - `drawnScale` multiplies `m11` up to `container(of:)`; the shipped engine should use the container it accepted
    (`containerChecked` / `containerFast`).
  - The probe is placed by the library directly under the stretch effect, so user transforms (group E's
    `scaleEffect` / rotation) are on siblings, not on the probe's ancestors, and `m == s`.
  - If a transform ever sits between the probe and the clip, `m ≠ s` forever. Gate 2 then writes the density of `m`
    (the probe's own on-screen scale), not `s`, and adds one visit per frame.
  - Not measured. Fold in by comparing ratios (`m / m_last == s / s_last`) if A10 E or a library refactor moves the
    probe.
- **RB raise cost.** A raised Canvas / drawingGroup redraws at s² the pixels each frame while magnified. That is 27.0's
  established look; on 17.5 it now happens every launch instead of in some launches.
- **`isDrawn` precedence.** With `-ZTronP2RB raise`, a delegate layer that has sublayers is decided only by the
  surface rule, before the needs-display rule. A future SwiftUI layer type that draws itself **and** has non-surface
  children would no longer be raised by the needs-display rule.
  - The A7 appear rows show 0 off today.
  - Keep the needs-display rule for layers whose sublayers are all delegate-backed if M3 meets one.
- **Unexplained difference.** One 343 px difference in kraisef C h60 r2, in the uilabel region (x 12–88) against the
  other launches; raise was 0 px.
- **Groups A, D, E were not rerun** for A5 under c / c2. Both changes are inert at a hold for those groups (no RB
  layer, `m == s`), but this was not measured here.
- **Layout-only writes (gate 1 / design §4.5).** On 27.0, P25 normal median and p95 were higher for g, L and c than
  for K in 4–5 of 6 runs. This suggests SwiftUI draws in its render, before the probe's layout pass, so a layout-phase
  density write draws twice. Gate 2 avoids it on 27.0 (0 deferrals). The design's "M3 starts with layout-only writes"
  should not be adopted as is.
