
## b1-api-math (design §6 steps 1 + 2), 2026-11-01

Commits: e35cc02 design doc; 859f58b step 1 (API/types); step 2 (HeaderMath + fade math) below.

Step 1 facts
- `withScalingHeader(size:collapse:pull:snap:fade:background:overflow:header:)`; deprecated overload
  `withScalingHeader(size:scalingBehavior:...)` has NO default for scalingBehavior and forwards to pull:.
  `renamed:` lists the new member WITHOUT `collapse:` ("withScalingHeader(size:pull:snap:fade:background:overflow:header:)")
  so the positional fix-it maps scalingBehavior: -> pull: (with collapse: in the list it would map onto collapse:).
- ZTronHeaderCollapseBehavior { kind: Kind (.compress / .slideBehind(parallax:)), backdrop: Color?, requestedParallax (DEBUG
  note input, excluded from ==) }. Kind.clamp: 0...1, NaN -> 0.5; Kind.parallax re-clamps (the case can be written directly).
- HeaderSpec.collapse = full behavior (backdrop for step 4); HeaderSizing.collapse = full behavior (a backdrop change is a cold
  spec change -> headerSpecChanged; resolve() returns equal metrics, so `guard next != m.header` stops it);
  HeaderMetrics.collapse = Kind only (memberwise default .compress, so old `HeaderMetrics(min:resting:behavior:width:)` compile).
- ZTronHeaderFade { rest, collapse, pull: Gradient? }, Gradient { color, start (clamped at construction, NaN 0.5: reflexive ==) }.
  The cold `HeaderFade` view still draws `fade.rest` (identical to today for `.linear`); step 5 replaces it.
- Demo: HeaderScreens banner keeps the deprecated call under `#if DEBUG` (else pull:). Demo build shows exactly one
  deprecation warning (HeaderScreens.swift:262). Compile check of the user's call shape: Tests/.../ScalingHeaderAPITests.swift
  (UserBannerScreen; NavigationView + GeometryReader, stand-in Color(source:value:) and Image).
- Unit (11 suites: API, Math, ReviewD16, Hosted, RefreshIndicatorLayer, Fit, LayoutFrame, State, Resize, PullBehavior,
  HeightResize): 84 tests passed, 9 known issues, on 27.0 (456 s) and 17.5 (436 s). Load 18-124 during the runs.

Step 2 facts / deviations from the design (read these, next builders)
- `HeaderMetrics.band` = slideBehind ? R : max(0, R - min); `collapsedHeight` = slideBehind ? 0 : min(min, R) (offset(for:.height)).
- `HeaderMath.metrics(collapse: .slideBehind)` resolves `min = 0` (min ignored; the `min >= R` rule then never fires).
  Consequence for the interim (before step 4): a .slideBehind header still DRAWS like .compress with min 0 (liveHeight =
  (1-p)R + p*0 + stretch, band R) -> header bottom stays on the content top: no seam, just no slide yet.
- `visibleHeight(o:m:)` = max(0, R - c + stretch): the design's h_v = R - c omits `+ stretch`; with it obscuredDelta =
  h_v + t_g - R stays bit-identical to today's (+g under a .stretch pull). `headerHeight(at:)` now reads visibleHeight.
- `geometry` height: compress R - c + stretch (unchanged), slideBehind R + stretch; progress c/band; minHeight = m.min (0 when
  resolved under slideBehind).
- New pure helpers (not wired yet): layoutHeight(o:m:) (h_L: R - c / R, no stretch), collapseTranslation(o:m:) (-k c),
  collapseTranslation(progress:parallax:layoutHeight:) (-k p h, for the 16+ slot / 15 effect in step 4), stretchScale(layoutHeight:
  stretch:) and stretchScale(o:m:) (step 3's effect: s = (h+g)/h, 1 for h <= 0 / non-finite).
- HeaderFadeMath.swift: weight(progress:pull:resting:) -> (partner .collapse/.pull, t); alpha(gradient, at:) (start 1 or nil -> 0
  everywhere: `from: 1` draws nothing, today's zero-length LinearGradient is unspecified); layers(fade:progress:pull:resting:) ->
  HeaderFadeLayers { bottom, top? } with HeaderFadeLayer { color, stops[(location, alpha)], gradientStops, alpha(at:) };
  bandEnd(collapse:progress:layoutHeight:) (compress h, slideBehind h(1-(1-k)p)); endPoint(bandEnd:frameHeight:) (y >= 0.001).
- Two-colour layers: the design's 6 UNIFORM interior stops give 2.6 % coverage error (t 0.95, starts 0.4); 8 COSINE-spaced
  interior stops per segment give <= 0.75 % (random search 6000 cases incl. t -> 1). `interiorStops = 8`.
- Structure stability for step 5: `top` is non-nil iff twoLayers(fade) (rest and some partner set with different colours),
  fixed per fade value; clear when the current partner is same-colour or nil. Same-colour/nil partner: ONE layer, stops only
  at {0, s_A, s_B, 1}, exact.
- Step 5 needs the pull g under .preserve too (live.stretch is 0 there): HeaderLiveInput has no g field for .openGap yet.

## b2-stretch-scale (design §6 step 3, D69), 2026-11-01

Commits: 9a3ebf5 step 3 (effect + clip, stretch out of the layout, tests).
Sims (own, deleted at the end): b2-stretch-27 A761CD69 (iPhone 18 Pro 27.0), b2-stretch-17 C76797C9 (iPhone 15 Pro 17.5).
Code facts
- Chrome order: framed -> HeaderStretchEffect (GeometryEffect, animatableData o', s from the effect's own `size` =
  the stack's layout frame; pixel-rounded by SwiftUI) -> clipShape(HeaderStretchClip) (W x h*s in the unscaled frame;
  Path(rect), no mask layer: checked in the layer tree on both paths) -> HeaderLayerGroup -> gates.
- HeaderLiveInput.stateHeight = R - p*band (no stretch); new computed `visibleHeight` = R - p*band + stretch (gate).
- HeaderFallbackPlan: extra = p*min, .fit fitRest at c < 0.5 regardless of g (outerPad = -c).
- GeometryReader.frame(in: .global) INCLUDES the effect's scale (unit test print: reader global == layer frame); its
  size is the layout size. Use it in tests for the drawn frame.
- Unit-test drawn frames: marker-coloured layers (`layer.convert(bounds, to: window.layer)`; presented tree mid-animation).
- No HostingViews helper on this branch (INTEG-s1 hosting rule): new hosted tests use UIHostingController directly (merge note).
Commits: 3ce5000 the user's-setup unit test + seam lab -ZTronSeamHeaderText 1 (risk 7).
Unit: 17 header suites (HeaderStretchScale, LayoutFrame, ReviewD16, Math, HeightResize, PullBehavior, Fit, ScalingHeaderHosted,
RefreshIndicatorLayer, Resize, State, InsetConsumer, Keyboard, RefreshResizeEffect, SafeAreaInset, ScalingHeaderAPI,
FadeMath): 123 tests green on 27.0 (462 s) and 17.5 (458 s), 9 known issues (as b1). HeaderStretchScaleTests 5/5 both lanes.

### Seam lab, wave 1 (code 9a3ebf5), lanes 27.0 / 17.5 / forced; cell = max|seam| / max lateral / max jump fraction, measured frames
Recordings valid (fu gaps3.py: no motion gap inside a stimulus; @pre / @after-teardown gaps only). Load 9-53 throughout.
| scenario | 27.0 | 17.5 | forced |
|---|---|---|---|
| aspect-rest-stretch-kbrotate-kbreal-hold | 0.50/-/0.07 86 | 0.50/-/0.07 82 | 0.50/-/0.13 105 |
| aspect-rest-stretch-pull-refit | 0.50/-/0.03 96 | 0.50/-/0.10 106 | 0.50/-/0.08 92 |
| aspect-rest-stretch-pull-refresh (pull, refresh hold 2.5 s, its end) | 0.50/-/0.14 147 | 0.50/-/0.05 169 | 0.50/-/0.14 158 |
| aspect-rest-stretch-rotate-capped-hold | 0.50/0.42/0.10 170 | 0.50/0.17/0.10 158 | 0.50/0.24/0.10 135 |
| aspect-rest-stretch-rotate-refit-hold | 0.50/0.12/0.19 170 | 0.50/0.09/0.20 152 | 0.50/0.12/0.19 152 |
| aspect-rest-stretch-rotate-uncapped-hold | 0.50/0.11/0.24 169 | 0.50/0.13/0.25 143 | 0.50/0.12/0.24 137 |
| aspect-rest-stretch-width-hold | 0.50/0.34/0.07 208 | 0.50/0.28/0.09 219 | 0.50/0.34/0.10 205 |
| aspect-rest-stretch-width-kbreal-hold | 0.50/-/0.07 118 | 0.50/-/0.07 139 | 0.50/-/0.07 103 |
| fit-rest-stretch-pull | 0.50/-/0.13 93 | 0.50/-/0.06 103 | 0.50/-/0.07 98 |
| fit-rest-stretch-rotate-hold | 0.50/0.13/0.24 172 | 0.50/0.11/0.26 152 | 0.50/0.14/0.23 146 |
| fixed-rest-stretch-pull (finger pull, 1.5 s finger hold, release) | 0.33/-/0.12 91 | 0.17/-/0.12 105 | 0.17/-/0.06 87 |
| fixed-rest-stretch-width-hold-height04 (AnimateHeight in a hold) | 0.17/-/0.07 209 | 0.17/-/0.07 208 | 0.17/-/0.18 198 |
All PASS (|seam| <= 1, lateral <= 1, no step >= 0.5 of the change; rotations' 0.19-0.26 = the baseline's 0.24-0.26).
17.5 kbrotate / width-kbreal "lat >= 83.7" (f208) = the lab's text field / buttons while the keyboard leaves (no header edge
in those frames), not a header edge.
Before (fu baselines at 18620ed, relayout growth) vs after, transition frames, dist.py:
- 27.0 aspect width-hold: mean seam +0.057 -> +0.094, max 0.33 -> 0.50 (13 frames at 0.5 of 159); rotate-uncapped-hold
  max 0.32 -> 0.50 (2 frames); fixed height04 identical (0.17). 17.5: aspect width-hold mean -0.011 -> +0.036, max 0.5 both.
- Cause (accepted): SwiftUI hands the effect a pixel-ROUNDED size (R 226.125 -> 226.0 at 3x), so the drawn bottom is
  226.0 + g while the moving content's top is 226.125 + g (+0.125 pt bias in motion; at rest / steady hold the content is
  pixel-snapped too and both read 286.0, seam 0). Integer R (.fixed 200 / 240) shows no change. Considered and rejected:
  feeding the unrounded state height into s (exact in motion but -0.125 at every steady state, and a sub-pixel change at
  the resize close).
Indicator (probe.py --edge bottom --window=-80,6, hold scenarios): same as the baselines (missing = frames before the hold
begins, maxDevN 26 = the hold opening, rotation maxStepU 165 = the rotation's own frame). holdgap.py does not apply to
header scenarios (its content edge is the header's: 190 "over" in the OLD baseline too).
UI (machine-wide lock): HeaderUITests 11 + RefreshUITests 16: 17.5 27/27, 27.0 27/27.
UI (cont.): 27.0 forced 27/27 too (HeaderUITests 11 + RefreshUITests 16, all three lanes green).
Render counters (ca2a6a9, `aStretchHoldKeepsTheScaleAcrossAnAnimatedWidthChange`, both OS paths): install = 1 header.builder
run; the refresh hold's stretch (pull 60 pt, 0.6 s) = 0 content bodies, 0 builder runs, header.frame > 0 (the leaf drew it);
the app's animated width change = <= 1 builder run (the parent rebuild, R7), 0 content bodies. 27.0 x5 (one run + 4
iterations) and 17.5 x1 green. One earlier 27.0 run at load ~50 counted 2 builder runs for install + hold together
(the check then lumped them); rerun alone 5x: always install 1 / hold 0, so classified as a load first-use flake.
Risk 3 (clipShape inside a compositingGroup during the rotation of a stretch hold; forced lane = 15-16 path):
forced aspect rotate-{capped,refit,uncapped}-hold + fit rotate-hold: |seam| <= 0.5, lateral <= 0.24, jumps 0.10-0.24
(= preferred); fixed rotate hold with text (b27f): gap 0.167, overlap 0.082, lateral 0.246, jumps 0.08-0.10. No mask
layer in the layer tree (Path(rect) clip) on either path. RESULT: no artefact measured; risk closed for 17+ hardware paths
(real 15-16 devices still unmeasured: no runtime on macOS 27).
Risk 7 (scaled-text blur), seam lab `-ZTronSeamHeaderText 1` (24 pt bold black text on the red header), fixed 240 +
60 pt stretch hold (s = 1.25), blur.py = mean edge width (px) of the text, rest vs held, portrait frames:
| lane | rest edge px | held edge px | text scale | edge ratio |
|---|---|---|---|---|
| 17.5 (b175, f172 vs f227/f290) | 1.55 | 1.93 | 1.250 | 1.25 |
| 27.0 (b27, f150 vs f195/f280/f300) | 1.25 | 2.05-2.08 | 1.245 | 1.64-1.67 |
| 27.0 forced (b27f, f140 vs f185/f270/f290) | 1.17 | 2.05-2.10 | 1.222 | 1.76-1.79 |
A re-rendered text keeps ratio ~1; a bitmap scaled by s widens edges to >= s. RESULT: on every lane measured (not only
15-16) the pulled header is the layer's bitmap scaled (Core Animation transform), so text and vector art in a `.stretch`
header blur by up to s while pulled / held; images are unaffected in kind (upscaled either way). Transient (pull and
refresh hold only); no pure-SwiftUI re-raster without re-running the header body (S4). Documented limit -> open item 28.
Blur recordings as seam data (fixed-rest-stretch-rotate-hold + text): 27.0 gap 0.167 / overlap 0.07 / lat 0.21 / jumps
0.09-0.10, 168 frames; 17.5 0.167 / 0.135 / 0.167 / 0.07-0.10, 145 frames; forced as above. 17.5's landscape held rest
(f247-268, 22 frames) reads seam -8.167 = analyzer greenclip frames (ctopAmb 1, out of the maxima, summary
maxOverlapAmbiguous 8.167): only the green row is visible there (71.7 pt between the header and the viewport's clip), so
the content top is not derivable; pixels: red/green adjacent on every row (px 278 blend, 279 dark AA, 280 red). Not a seam.
### Regression lane (27.0, code ca2a6a9 = 9a3ebf5 + tests/docs; 22:44-22:51, load 3-6), earlier steps' key scenarios
| scenario | rest | gap | ovl | lat | hJ / cJ | vs fu baseline (18620ed) |
|---|---|---|---|---|---|---|
| aspect-rest-preserve-rotate-uncapped-hold-opengap | 0.00 | 60.0 (hold gap, D65) | 0.0 | 0.1 | 0.12 / 0.12 | same (0.00 / 60.0 / 0.0 / 0.1 / 0.12 / 0.11) |
| aspect-rest-preserve-rotate-uncapped-hold-follow | 0.00 | 0.2 | 0.2 | 0.1 | 0.25 / 0.14 | same |
| fixed-rest-preserve-width-hold-height04-opengap | 0.00 | 60.0 (hold gap) | 0.0 | - | - / 0.07 | same |
| fixed-rest-preserve-width-hold-height04-follow | 0.00 | 0.2 | 0.2 | - | - / 0.07 | same (0.3 / 0.2) |
| fixed-rest-preserve-width-noheader-hold | - | 0.0 | 0.0 | - | - / 0.07 | same |
| aspect-half-preserve-rotate | 0.00 | 0.2 | 0.2 | 0.3 | 0.10 / 0.10 | no baseline; PASS |
| aspect-half-preserve-width | 0.00 | 0.2 | 0.5 | 0.2 | 0.03 / 0.03 | no baseline; PASS |
| fixed-rest-preserve-scroll | 0.00 | 0.2 | 76.0* | - | 0.08 / 0.06 | *after the collapse (hdr 64 from f169, seam -0.33 there): content under the collapsed header = geometry; PASS |
| fixed-rest-preserve-snap | 0.00 | 0.3 | 0.3 | - | 0.07 / 0.07 | no baseline; PASS |
| aspect-rest-preserve-pull-opengap | 0.00 | 102.3 (the open gap, D65) | 0.0 | - | - / 0.11 | no baseline; PASS |
No regression from step 3 on the .preserve / collapse paths.
Commits: ca2a6a9 render counters through a stretch hold; b7940ab docs (design §7 risks 3/7 measured, Orchestration open item 28).
Open: item 28 (text blur while pulled, all lanes); the +0.125 pt motion bias at non-integer R (accepted, |seam| <= 0.5);
SPEC S10 amendment for D69 (design §4) not written in this step.
Merge notes: main's 250 pt/s release gate; BTN open item 11; the iOS 26+ hosting rule (`HostingViews.track`, absent
here: HeaderStretchScaleTests hosts UIHostingController directly, wire it through the helper at merge); this branch's
Orchestration item 24 = 27 on main; item 28 added here.
Cleanup: sims A761CD69 / C76797C9 deleted, derived data dd / sdd27 / sdd175 / udd27 / udd175 removed. Recordings kept in
scratchpad/api/b2/{seam,blur}.

## b3-slide-behind (design §6 step 4, D68), 2026-11-01

Sims (own, deleted at the end): b3-slide-27 2E97F30A (iPhone 18 Pro 27.0), b3-slide-17 1F4128AC (iPhone 15 Pro 17.5).
Code facts
- HeaderMath.liveHeight: `.slideBehind` -> R(W, H) (layoutResting) at every p; `.compress` unchanged.
- HeaderLiveInput.parallax (computed: metrics.collapse.parallax ?? 0); static layoutHeight(m, progress:) = R (slide) or
  R - p band; stateHeight uses it (liveInput + at(offset:)).
- 16+ HeaderSlotLayout.placeSubviews: y = minY + HeaderTranslation.translation(live, layoutHeight: h) = t_g - k p h, h the
  pass's own height. 15/forced: HeaderTranslation is now a GeometryEffect (same formula from `size.height` = the fallback
  frame's R(W)); was `.offset(y:)`.
- HeaderFallbackPlan: p := 0 under slideBehind (the resting plan: aspect box r, `.fit` fitRest, `.fixed` R).
- Container: `.background(alignment: .top) { HeaderOverlay(behind: true) }` + the existing overlay (`behind: false`), both
  always attached, same ignoresSafeArea pair; HeaderOverlay shows the host iff spec.collapse.kind.isSlideBehind == behind
  (cold, from the spec). Backdrop: `content.background { header?.collapse.backdrop ?? Color.clear }` at the content root in
  ZTronScrollView.swift (inside the transform, below the content-integral overlays). ContentTransform.swift NOT touched.
- State fix (ZTronScrollState inset path): a header change that keeps the adjusted insets but changes the band (collapse
  switch R-min <-> R, or a `min` change) now keeps the progress (keepProgress) — before, `guard insetsChanged` returned
  first, so a compress -> slideBehind switch at half kept o' (p 0.5 -> 0.37, unit test caught it).
- Lab fact (decision 3): the seam lab's scroll view frame is the safe-area rect; the container's `.clipped()` clips there,
  so a .slideBehind header moving up is clipped at the safe-area top in the lab exactly like the content (compress lab
  frames: content never drawn in the status-bar region either). Nothing draws outside the scroll view's frame; unit test
  `theHeaderIsClippedAtTheScrollViewsFrame` (scroll view below a 200 pt spacer, k 1 half: no header pixel above it,
  CPU `layer.render(in:)`; `drawHierarchy` fails in xctest: no render server).
- Consequence for the lab: the header's top cannot be read from the red's top (clipped) -> `-ZTronSeamRuler 1` (white bars
  at header y 20 + 40 i, 2 + 2 i pt) + scratchpad/api/b3/ruler.py.

### Seam lab 17.5 (b3-slide-17), code = staged step 4 (before the ruler), 23:21-23:42, load 5-22
Cell = max gap / max ovl / max lat / hJ / cJ (scripts/seam/table.py). All PASS (|seam| <= 1, lat <= 1, jumps < 0.5).
| scenario | 17.5 |
|---|---|
| fixed-rest-preserve-scroll-band-slide (k .5) | 0.3 / 0.0 / - / 0.03 / 0.03 |
| fixed-rest-preserve-scroll-band-slide0 | 0.3 / 0.0 / - / 0.03 / 0.03 |
| fixed-rest-preserve-scroll-band-slide1 | 0.3 / 0.0 / - / 0.03 / 0.03 |
| fixed-rest-preserve-scroll-slide (fling) | 0.2 / 0.0 / - / 0.07* / 0.05* (amb 77, split 55: fling frames) |
| fixed-rest-preserve-snap-slide1 | 0.2 / 0.3 / - / - / 0.07 |
| aspect-half-preserve-width-slide | 0.2 / 0.0 / 0.3 / 0.03 / 0.03 |
| aspect-half-preserve-width-slide1 | 0.2 / 0.0 / 0.3 / 0.03 / 0.03 |
| aspect-half-preserve-width-height04-slide | 0.2 / 0.0 / - / - / - (0 transition frames, as the compress baseline) |
| aspect-half-preserve-width-height06-vbottom-slide1 | 0.2 / 0.3 / - / - / 0.02 |
| aspect-half-preserve-width-vspring-slide | 0.2 / 0.0 / 0.3 / 0.12 / 0.12 |
| aspect-half-preserve-width-vretarget-slide | 0.2 / 0.0 / 0.3 / - / - |
| fixed-half-preserve-rotate-slide1 | 0.2 / 0.2 / 0.2 / - / 0.10 |
| aspect-half-preserve-rotate-slide | 0.2 / 0.1 / 0.2 / 0.10 / 0.10 |
| aspect-half-preserve-rotate-slide1 | 0.2 / 0.3 / 0.2 / 0.10 / 0.10 |
| aspect-rest-stretch-pull-slide | 0.5 / 0.3 / - / 0.12 [0.05] / 0.12 [0.05] |
| aspect-rest-stretch-pull-refresh-slide | 0.5 / 0.3 / - / 0.09 / 0.09 |
| aspect-rest-stretch-rotate-hold-slide | 0.5 / 0.0 / 0.1 / 0.26 / 0.14* ; off 21.0 (34), amb 3 (ovl 51.4) |
stretch-rotate-hold "off 21.0 (34)": frames (f230) where the landscape header (aspect R > the viewport) fills the scroll
view and the content is below it, off screen: the 21 pt blue run is the landscape bottom safe area (home indicator), outside
the scroll view's frame, not a seam. "amb 3 (ovl 51.4)" = mid-rotation frames (f224, the system's rotation snapshot).
jumps 0.26 / 0.14 = the rotations' baseline (0.24-0.26). Compress counterpart queued on the 27.0 lane for comparison.

### Parallax (ruler) lane 17.5 r175 (code + `-ZTronSeamRuler 1`), 23:47-23:53, load 5-11
ruler.py (sub-pixel: bar mass + centroid over blended rows, band runs split by 4:2:0 chroma rows merged, content top
by linear unmixing of the two transition rows). err = drawn header top - (htop0 - k c) [scroll] or top0 - k (ctop - top0)
[half, p 0.5 kept through the resize]; step = worst one-frame |d htop| / its range.
| scenario | k | frames | worst err pt | htop range pt | worst step pt (ratio) |
|---|---|---|---|---|---|
| fixed-rest-preserve-scroll-band-slide-ruler | 0.5 | 170 | 0.33 | 60.0 | 1.74 (0.029) |
| fixed-rest-preserve-scroll-band-slide0-ruler | 0 | 175 | 0.11 | 0.11 | 0.11 (still) |
| fixed-rest-preserve-scroll-band-slide1-ruler | 1 | 172 | 0.44 | 120.0 | 3.09 (0.026) |
| fixed-rest-preserve-scroll-slide-ruler (fling) | 0.5 | 80 | 0.34 | 95.1 | 7.08 (0.075) |
| fixed-rest-preserve-snap-slide-ruler | 0.5 | 83 | 0.33 | 96.4 | 8.01 (0.083) |
| aspect-half-preserve-width-slide-ruler | 0.5 | 165 | 0.27 | 22.3 | 0.58 (0.026) |
| aspect-half-preserve-width-vspring-slide-ruler | 0.5 | 261 | 0.30 | 29.5 | 2.84 (0.096) |
| aspect-half-preserve-width-vretarget-slide-ruler | 0.5 | 228 | 0.26 | 15.1 | 0.56 (0.037) |
top0 (half) = 59.17-59.18 = the safe-area top in every half scenario: the header's top follows -k p h_L through the
animated resize (p kept). nobar frames (1-17) = no whole bar visible (most covered): expected.
UI 27.0 h27 (HeaderUITests + RefreshUITests): 27 of 29 passed; the 2 new slide tests failed on test bugs: the Info
readout above the scroll view wraps onto a second line when filled and moves the viewport down 12.33 pt between reads
(memory "readout growth resizes the viewport"). Fixed: frames read relative to the scroller's frame read at the same time;
the tap spot recomputed from the live button frame; "covers the button" = content top < button midY - 5 (the 12 pt band
leaves the button's top 2 pt uncovered). s27 rerun: tap test passes (taps: half 1, covered 1 = the content's, uncovered 2;
content.body 0, header.builder 0). The overflow check needed a bigger overflow: at half the 60 pt overflow ends 0.7 pt
below the chrome's buttons -> moved to the Cover state (12 of 240 pt, overflow 114 pt over the chrome).

### Seam lab 27.0 (b3-slide-27), commit e4f85eb (+ ruler), w27 00:08-00:29, load 3-145 (another session's spike at the start)
All PASS. Cell = max gap / max ovl / max lat / hJ / cJ.
| scenario | 27.0 |
|---|---|
| fixed-rest-preserve-scroll-band-slide / slide0 / slide1 | 0.2 / 0.0 / - / 0.03 / 0.03 (all three) |
| fixed-rest-preserve-scroll-slide (fling) | 0.3 / 0.0 / - / 0.07* / 0.05* (amb 78, split 54: fling frames, as 17.5) |
| fixed-rest-preserve-snap-slide1 | 0.2 / 0.3 / - / - / 0.10 |
| aspect-half-preserve-width-slide / slide1 | 0.2 / 0.0 / 0.2 / 0.03 / 0.03 |
| aspect-half-preserve-width-height04-slide | 0.2 / 0.0 / - / - / - |
| aspect-half-preserve-width-height06-vbottom-slide1 | 0.2 / 0.0 / - / - / 0.03 |
| aspect-half-preserve-width-vspring-slide | 0.3 / 0.0 / 0.2 / 0.11 / 0.12 |
| aspect-half-preserve-width-vretarget-slide | 0.2 / 0.0 / 0.2 / - / - |
| fixed-half-preserve-rotate-slide1 | 0.3 / 0.0 / 0.2 / - / 0.10 |
| aspect-half-preserve-rotate-slide / slide1 | 0.2 / 0.2 / 0.2 / 0.10 / 0.10 |
| aspect-rest-stretch-pull-slide | 0.5 / 0.2 / - / 0.14 [0.04] / 0.14 [0.04] |
| aspect-rest-stretch-pull-refresh-slide | 0.5 / 0.0 / - / 0.14 / 0.14 |
| aspect-rest-stretch-rotate-hold-slide | 0.5 / 0.0 / 0.1 / 0.24 / 0.14* ; off 20.0 (47), amb 4 (77.4) |
| aspect-rest-stretch-rotate-hold (COMPRESS, same code) | 0.5 / 0.1 / 0.2 / 0.23 / 0.16* ; off 20.0 (50), amb 4 (58.0) |
=> the "off" / "amb" flags belong to the scenario (landscape bottom safe area below a header taller than the viewport;
mid-rotation snapshots), not to .slideBehind.
Ruler (27.0): scroll-band k .5 / 0 / 1: worst err 0.34 / 0.02 / 0.27 pt, step ratio 0.029 / still / 0.026; fling 0.34
(0.076); snap 0.34 (0.081); width half 0.17 (0.026); vspring 0.22 (0.097); vretarget 0.21 (0.036); top0 62.02 (safe-area
top) in every half scenario.
UI 17.5 h175 (commit e4f85eb): HeaderUITests 13 + RefreshUITests 16 = 29/29.
Unit: 17.5 full 828 / 81 suites green (9 known issues, as 27.0). HeaderResizeTests +2 (slideBehind rotation: covered
fraction kept with R = W / r in the commit, offset restored; fully covered keeps the visible centre) 17.5 8/8, 81bcc34.

### Regression lane 17.5 g175 (commit 81bcc34 = step 4 code), 00:30-00:40, load 3-20: earlier steps' key scenarios
Compared with b2's 17.5 wave (stretch, s175) and b2's 27.0 regression lane (preserve, r27, flags included):
| scenario | g175 (step 4) | baseline |
|---|---|---|
| fixed-rest-stretch-pull | 0.2 / 0.0 / - / 0.06 / 0.06 | s175 0.2 / 0.0 / - / 0.12 [0.04] |
| aspect-rest-stretch-pull-refresh | 0.5 / 0.3 / - / 0.08 / 0.08 | s175 0.5 / 0.0 / - / 0.05 |
| aspect-rest-stretch-rotate-uncapped-hold | 0.5 / 0.1 / 0.1 / 0.26 / 0.14*, off 21.0 (34), amb 3 | s175 0.5 / 0.2 / 0.1 / 0.25 / 0.14*, off 21.0 (34), amb 3 |
| aspect-rest-stretch-width-hold | 0.5 / 0.5 / 0.3 / 0.07 / 0.07 | s175 0.5 / 0.5 / 0.3 / 0.09 |
| aspect-rest-stretch-kbrotate-kbreal-hold | 0.5 / 0.3 / lab text field / 0.07 | s175 0.5 / 0.0 / same / 0.07 |
| aspect-rest-preserve-rotate-uncapped-hold-opengap | 60.0 hold gap / 0.0 / 0.2 / 0.12 / 0.13*, off 21 | r27 60.0 / 0.0 / 0.1 / 0.12 / 0.12*, off 20 |
| aspect-rest-preserve-rotate-uncapped-hold-follow | rest -0.33; 0.2 / 0.3 / 0.1 / 0.26 / 0.14*, amb 3 | r27 0.2 / 0.2 / 0.1 / 0.25 / 0.14*, amb 2 |
| fixed-rest-preserve-width-hold-height04-opengap | 59.8 hold gap / 0.0, split 43 | r27 60.0 / 0.0, split 40 |
| fixed-rest-preserve-width-hold-height04-follow | 0.2 / 0.2 / - / 0.07, amb 43 | r27 0.2 / 0.2, amb 43 |
| fixed-rest-preserve-width-noheader-hold | 0.0 / 0.0 / 0.07 | r27 same |
| aspect-half-preserve-rotate | 0.2 / 0.2 / 0.2 / 0.10 | r27 0.2 / 0.2 / 0.3 / 0.10 |
| aspect-half-preserve-width | 0.2 / 0.5 / 0.3 / 0.03 | r27 0.2 / 0.5 / 0.2 / 0.03 |
| fixed-rest-preserve-scroll | 0.2 / 74.8* amb 85 (content under the collapsed header) | r27 0.2 / 76.0* amb 85 |
| fixed-rest-preserve-snap | 0.2 / 0.2 / 0.07 | r27 0.3 / 0.3 / 0.07 |
| aspect-rest-preserve-pull-opengap | 101.8 open gap (D65) / 0.07 | r27 102.3 / 0.11 |
No regression (cross-OS values for the r27 set: same pattern and flags).
UI 27.0 forced h27f: 29/29. Unit 27.0 rot-27: HeaderResizeTests + HeaderSlideBehindTests 15/15.

### Seam lab 27.0 forced (b3-slide-27, -ZTronForceAllFallbacks), f27 00:40-01:00, load 2-13
All PASS: ScrollBand k .5 / 0 / 1 0.2 / 0.0 / 0.03; fling 0.2 / 0.0 / 0.07* (amb 78 split 54, as preferred); snap-slide1
0.2 / 0.3 / 0.10; width slide / slide1 0.2-0.3 / 0.0 / lat 0.3 / 0.03; height04 0.2 (0 tr); height06-vbottom 0.2 / 0.0 /
0.03; vspring 0.3 / 0.0 / 0.2 / 0.12; vretarget 0.2 / 0.0 / 0.2; rotate slide / slide1 0.2 / 0.2 / 0.3 / 0.10; fixed
rotate slide1 0.3 / 0.0 / 0.2 / 0.10; stretch pull 0.5 / 0.0 / 0.07; pull-refresh 0.5 / 0.0 / 0.10; stretch rotate-hold
0.5 / 0.2 / 0.1 / 0.23 / 0.16*, off 20.0 (51), amb 4 (52.6) = the scenario's flags (compress the same on 27.0).
Ruler forced: scroll-band k .5 / 0 / 1 worst err 0.20 / 0.02 / 0.33 pt, step ratio 0.025 / still / 0.024; fling 0.18
(0.075); snap 0.19 (0.123); width half 0.19 (0.026); vspring 0.18 (0.097); vretarget 0.17 (0.037); top0 62.15.
UI 27.0 h27b (final code): HeaderUITests 13/13. Docs commit f33f0f7: design §7 risks 1, 2, 5, 6 + mode switch measured;
Orchestration open item 29 (15-16 content blend modes do not reach a .slideBehind header; from the code).

### b3 summary / handoff for b4 (step 5, D70 fade)
Commits: e4f85eb (step 4), 81bcc34 (rotation unit tests), f33f0f7 (docs).
- New: `HeaderLiveInput.parallax`, `HeaderLiveInput.layoutHeight(_:progress:)` (R under slideBehind, R - p band otherwise);
  `HeaderTranslation` is a GeometryEffect on 15/forced (`translation(live, layoutHeight:)` shared with the 16+ layout);
  `HeaderOverlay(behind:)` (two always-present slots: `.background(alignment: .top)` for slideBehind, `.overlay` for
  compress, attached after `.ignoresSafeArea`, same safe-area pair); backdrop at the content root
  (`header?.collapse.backdrop ?? Color.clear`, ZTronScrollView.swift; ContentTransform.swift untouched).
- State: the inset path runs `keepProgress` when only the band changes (collapse switch, or a `min` change with the same R:
  behaviour change, now keeps progress instead of o').
- Fade (step 5): the fade overlay goes in the chrome before the translation effect (it moves with the header); for
  slideBehind the fade's y_end = R - (1 - k) c (the visible part's bottom in header space); the header is drawn behind the
  content, so the fade under the content's top is hidden by the content anyway.
- Demo: `-ZTronHeaderCollapse compress|slide|slide0|slide1`, `-ZTronHeaderBackdrop on|off`, a "Cover" chrome button
  (`header.cover`, snap `.height(12)`) when sliding, `vo.header` (VoiceOverTree ids, filled on Info). Lab:
  `-ZTronSeamCollapse compress|slideBehind[:k]`, `-ZTronSeamRuler 1` (white bars at header y 20 + 40 i, 2 + 2 i pt; baseline.sh
  extras slide / slide0 / slide1 / ruler); scratchpad/api/b3/ruler.py + rulerall.sh read the header's top sub-pixel.
- Trap: the demo's Info readout wraps onto more lines as it fills and moves the scroll view down (12.33 pt): read UI-test
  frames relative to `header.scroller`'s frame at the same moment.
- Merge: the iOS 26+ hosting rule (`HostingViews.track`, absent here): HeaderSlideBehindTests hosts UIHostingController
  directly like HeaderStretchScaleTests; wire both through the helper at merge. Main's 250 pt/s release gate, BTN item 11.
- Not done here: SPEC S10 amendment (step 6); a real navigation bar over a slideBehind header (step 6 appbanner).
Cleanup: sims 2E97F30A / 1F4128AC deleted, derived data bdd / dd / sdd27 / sdd175 / udd27 / udd175 removed; recordings kept
in scratchpad/api/b3/seam.

## b4-fade (design §6 step 5, D70), 2026-11-02

### Code (commit adc93e9)
- `HeaderFadeOverlay` (ViewModifier, Animatable on o′ like the slot) in the chrome after `framed`, before
  `HeaderStretchEffect` (so it is inside the .stretch scale and the clip); host's cold `.overlay(HeaderFade)` removed.
- `HeaderLiveInput.pull/tracksPull/geometry`: the pull distance rides the live input only when `fade.pull != fade.rest`
  (`HeaderFadeMath.tracksPull`); layout consumers get `live.geometry` (pull stripped) so an .openGap pull still does not
  relayout the slot. `HeaderMath.pullDistance(o:)`.
- Demo `-ZTronHeaderFade single|split|split2|none` (+ `-ZTronHeaderPlain 1`: white header bg for pixel tests); lab
  `-ZTronSeamFade single|split|split2` (white fade), lab `-ZTronSeamPullDrag <pt>`; baseline.sh extras fade/fade1/fade2/longpull.

### Unit (adc93e9)
- 19 header suites 139/139 on 27.0 (539 s) and 17.5 (537 s), 9 known issues (pre-existing).
- HeaderFadeHostedTests (CPU render at scale 1, column x=300, red header, black split): worst opacity error 0.017 on both
  paths, 106 frames; header builder install 1 / after 1, content body 0.

### Seam lab lane f27 (27.0 preferred, adc93e9, 01:46-01:52, load 5-25); fade.py = column alpha vs model at the drawn geometry
| scenario | seam (analyze.py) | fade err | lag | max step/vsync (model) |
|---|---|---|---|---|
| scroll-fade (withAnimation scrollTo through band) | gap 0 ovl 0 | 0.019 | 0.026 | 0.076 (0.076) |
| snap-fade | gap 0 ovl 0 | 0.0175 | 0.026 | 0.070 |
| scroll-fade2 (2 colours, black->white) | gap 0 | coverage 0.083, b 0.024 | - | 0.081 |
| pull-longpull-fade (.openGap, finger 450 pt) | gap 0 | 0.017 | 0.014 | 0.023 / 0.147 release (0.15) |
| stretch-pull-longpull-fade | gap 0.167 | 0.019 | 0.013 | 0.025 / 0.138 (= model) |
| scroll-slide-fade (k 0.5) | gap 0 | 0.0165 | 0.082 | 0.060 (0.069) |
| pull-longpull-slide-fade | gap 0 | 0.016 | 0.014 | 0.044 / 0.133 (= model) |
| width-hold-fade (aspect, refresh hold g 60) | lat 0.167 (hold gap 59.8 = the open gap) | FAIL: tfit 0.54->0.90 in ONE frame at the animated width change (f161->162), back at f240 | | |
- Risk §7.4 (implicit animation of gradient stops under a transaction scroll): no lag on 27.0, tfit tracks the same frame.
- width-hold FAIL cause: the pull weight t = min(1, g/(R/2)) used the committed `metrics.resting`, which steps to the new
  width's R at the start of the app-animated resize while the drawn frame animates 226 -> 136 over 1.2 s.
- Fix (attempt 1): the weight's R is the framed stack's own layout height (= R(W,H) whenever g > 0, p = 0, both modes,
  before the .stretch scale) via a GeometryReader in the overlay; `HeaderFadeGradient` Animatable on that height.
- fade.py fixes (analysis, not code): split2 coverage = 1 - R + G exactly (the G/R clamp at R < 0.08 read 1 for 0.92:
  the f27 "0.083" was the analyser) -> f27 scroll-fade2 err 0.021, bErr 0.024, steps 0.078/0.081 (model 0.076);
  `--hold` models only the plateau (|C - top0 - R - G| <= 1 px), the hold's entry is an ordinary pull.
- Fix verified, lane wh27 (27.0, fix uncommitted then, 02:00-02:04, load 2-4): width-hold-fade err 0.019 (was 0.365),
  entry stepFrac 0.098 (model 0.101), resize segments 0.032 / 0.033 (model 0.030 / 0.032), tfit - tm +0.015 constant
  (H.264 bias); seam lat 0.292, hold gap 59.8-60.3 (= the open gap), jumps 0.026-0.028. pull-longpull-fade err 0.017,
  lag 0.014, steps 0.044 (0.045) / 0.132 (0.138). PASS.
- Unit: HeaderFadeMathTests + HeaderFadeHostedTests 14/14 on 27.0 with the fix (+ thePullWeightIsTheGivenLayoutHeight).
- UI pixel test testSplitFadeCrossfadesByScrollDirection, 27.0 preferred (sim b4-fade-27u): worst opacity error rest 0.0058,
  half 0.0054, collapsed 0.0052, hold g 60 (t 0.5) 0.0051, split2 half 0.0079 (red share 0.0094), slide half 0.0054;
  content.body 0, header.builder 0 after launch in all three launches. PASS (38 s; load 128 from a concurrent build).
- Lag vs bias (fade.py biasRising / biasFalling = mean tfit - tm while t rises / falls; a one-frame lag reads -step / +step,
  a codec/colour bias the same sign both ways). f27: scroll -0.022 / -0.021, snap -0.021 / -0.022, slide -0.022 / -0.022,
  scroll2 +0.007 / +0.007, pulls +0.009..+0.0095 / +0.0096..+0.010 (pull partner nil: the sign flips with d) -> NO lag on
  27.0 (risk §7.4); old width-hold (bug) +0.015 / -0.23. fade.py "lagFrames" 9-13 on scroll/snap/slide = this bias.
  slide lag 0.08 at frames with < 100 visible rows (mostly covered: the fit is ill-conditioned), err there 0.014.

### Commit c0a3342 (fix + pixel UI test). Unit 19 header suites 140/140 on 27.0 (543 s) and 17.5 (539 s), 9 known issues.
UI (HeaderUITests 14 + RefreshUITests 16): 27.0 forced u27f 30/30, 27.0 preferred u27 30/30 (sim b4-fade-27u). Pixel test
values identical on both 27.0 paths (rest 0.0058, half 0.0054, collapsed 0.0052, hold 0.0051, split2 0.0079 / share 0.0094,
slide 0.0054); counters content.body 0, header.builder 0.

### Seam lab fade lanes (code = c0a3342), fade.py via b4/an.py; cell = err / steps per segment fit(model) / bias rise, fall
fade.py: tfit metrics only from frames with >= 20 pt of rows (17.5 slide f177: 7 rows, tfit 0.63 for 0.98 at err 0.013);
aspect R per device (iPhone 15 Pro 393 -> R 221.06; the first 17.5 width-hold read "err 0.49" with the 402 pt R).
| scenario | 27.0 f27 (adc93e9; wh27 for width-hold) | 17.5 f175 | 27.0 forced f27f |
|---|---|---|---|
| scroll-fade | 0.019 / .076(.076) .077(.076) / -.022,-.021 | 0.016 / .079(.079) .080(.079) / -.021,-.021 | 0.017 / .077(.076) .076(.076) / -.022,-.021 |
| scroll-fade2 (2 colours) | 0.021 bErr .024 / .078 .081 (.076) / +.007,+.007 | 0.023 bErr .024 / .079 .081 (.080) / +.009,+.009 | 0.020 bErr .021 / .076 .077 (.077) / +.007,+.007 |
| snap-fade | 0.018 / .068 .070 (.069) / -.021,-.022 | 0.016 / .069 .071 (.068) / -.020,-.021 | 0.017 / .069 .093 (.072 .098) / -.022,-.022 |
| pull-longpull-fade (.openGap) | 0.017 / .023 .147 (.023 .150) / +.010,+.010 | 0.018 / .024 .146 (.023 .149) / +.010,+.010 | 0.016 / .046 .138 (.047 .139) / +.009,+.010 |
| stretch-pull-longpull-fade | 0.019 / .026 .138 (.024 .139) / +.009,+.010 | 0.017 / .024 .147 (.027 .150) / +.012,+.012 | 0.016 / .025 .137 (.024 .139) / +.009,+.010 |
| scroll-slide-fade (k .5) | 0.017 / .064 .064 (.072 .071) / -.022,-.022 | 0.019 / .067 .069 (.072) / -.023,-.022 | 0.016 / .062 .059 (.069) / -.022,-.022 |
| pull-longpull-slide-fade | 0.016 / .047 .133 (.048 .138) / +.010,+.010 | 0.017 / .023 .145 (.023 .145) / +.010,+.010 | 0.016 / .023 .139 (.023 .138) / +.009,+.010 |
| width-hold-fade (hold g 60) | 0.019 / .098 .032 .033 (.101 .030 .032) / +.015 hold | 0.021 / .069 .032 .032 (.067 .031 .032) / +.009,+.016 | 0.020 / .068 .032 .033 (.068 .030 .031) / +.009,+.014 |
Seam (analyze.py) on all 24: gap 0 / ovl 0 in compress scroll/snap; stretch longpull gap 0.167 ovl <= 0.167; width-hold lat
<= 0.29, hold gap 59.8-60.3 (= the open gap, D65); jumps <= 0.10 per vsync (17.5 stretch longpull hJ 0.263 = a 27.5 pt step
across a recording pause, 0.025 per vsync). All PASS: err <= 0.023 (codec), every step = the model's within 0.01, no lag
(bias same sign rising and falling on every lane: risk §7.4 closed on 27.0, 17.5 and the 15-16 path).
UI 17.5 u175 (c0a3342): HeaderUITests 14 + RefreshUITests 16 = 30/30 (load up to 32). Pixel test: rest 0.0070, half 0.0069,
collapsed 0.0079, hold g 60 0.0060, split2 half 0.0107 (share 0.0133), slide half 0.0074; counters 0 / 0.

### Regression lane g27 (27.0, c0a3342, 02:32-02:43, load 5-32: the 17.5 UI lane ran beside it), earlier steps' key scenarios
Cell = max gap / max ovl / max lat / hJ / cJ (scripts/seam/table.py). All PASS; all = the b2/b3 baselines:
| scenario | g27 (step 5) | baseline |
|---|---|---|
| fixed-rest-stretch-pull | 0.2 / 0.0 / - / 0.09 [0.03] / 0.09 | wave1 27.0 0.33 / - / 0.12 |
| aspect-rest-stretch-pull-refresh | 0.5 / 0.0 / - / 0.13 / 0.13 | wave1 27.0 0.50 / - / 0.14 |
| aspect-rest-stretch-rotate-uncapped-hold | 0.5 / 0.1 / 0.1 / 0.25 / 0.14*, off 20 (51), amb 2 | wave1 0.50 / 0.11 / 0.24 |
| aspect-rest-stretch-width-hold | 0.5 / 0.0 / 0.4 / 0.16 / 0.16 -> rerun g27b (quiet, load 3): 0.5 / 0.2 / 0.3 / 0.07 / 0.07 | wave1 0.50 / 0.34 / 0.07 |
| aspect-rest-preserve-rotate-uncapped-hold-opengap | 60.0 hold gap / 0.0 / 0.1 / 0.12 / 0.12*, off 20 (49), split 3 | r27 60.0 / 0.0 / 0.1 / 0.12 / 0.12*, off 20 |
| fixed-rest-preserve-width-hold-height04-opengap | 60.0 hold gap / 0.0 / - / - / 0.11, split 40 | r27 60.0 / 0.0, split 40 |
| aspect-half-preserve-rotate | 0.2 / 0.2 / 0.3 / 0.10 / 0.10 | r27 0.2 / 0.2 / 0.3 / 0.10 |
| aspect-half-preserve-width | 0.2 / 0.3 / 0.3 / 0.03 / 0.03 | r27 0.2 / 0.5 / 0.2 / 0.03 |
| fixed-rest-preserve-snap | 0.2 / 0.3 / - / 0.07 / 0.07 | r27 0.3 / 0.3 / 0.07 |
| fixed-rest-preserve-scroll-band-slide | 0.2 / 0.0 / - / 0.03 / 0.03 | b3 w27 0.2 / 0.0 / - / 0.03 |
| aspect-half-preserve-width-slide | 0.2 / 0.0 / 0.2 / 0.03 / 0.03 | b3 w27 same |
| aspect-rest-stretch-rotate-hold-slide | 0.5 / 0.0 / 0.1 / 0.25 / 0.14*, off 20 (52), amb 2 | b3 w27 0.5 / 0.0 / 0.1 / 0.24 / 0.14*, off 20 (47), amb 4 |
| fixed-rest-preserve-snap-slide1 | 0.2 / 0.3 / - / - / 0.07 | b3 w27 0.2 / 0.3 / - / - / 0.10 |
- stretch width-hold 0.16 in g27 = the hold entry's first frames (6.0 + 9.3 pt, then 4.0: a dropped app frame while the
  17.5 UI lane ran); quiet rerun 0.07 = baseline. Not the fade (no fade there: no reader, empty overlay).
- New: aspect-rest-preserve-rotate-capped-hold-fade (rotation during a held refresh, split fade): 60.4 hold gap / 0.0 /
  0.4 / 0.07* / 0.10. Fade: portrait before/after t 0.529 (fit 0.537 / 0.5415, err 0.015); landscape (b4/landfade.py, frames
  199-235 read along the buffer rows) R 191 (capped), g 59.7, t 0.625, fit 0.640 (bias +0.015 as portrait), err 0.017. The
  rotation frames themselves are the system's rotation snapshot (not measurable by a column; seam jumps 0.07/0.10).
- aspect-rest-stretch-width-hold-fade (g27b): seam 0.5 / 0.0 / 0.3 / 0.03* / 0.07; fade (--hold --pull stretch) err 0.022,
  steps 0.082 (0.086) / 0.028 (0.030) / 0.028 (0.030), bias +0.010 / +0.017. PASS.

### b4 handoff (for step 6)
- Commits: adc93e9 (overlay + live pull + demo/lab switches + unit/hosted tests), c0a3342 (pull weight R = animated
  layout height; pixel UI test), 5cc71bc (design doc §3.3 as built, §7 risk 4 measured). No new D-number, no open item.
- Types: HeaderFadeOverlay (ViewModifier, Animatable on o′; static drawing(_:_:resting:) and drawing(_:_:) = committed R),
  HeaderFadeDrawing (layers + end), HeaderFadeGradient (View, Animatable on layoutHeight), HeaderLiveInput.pull /
  tracksPull / geometry, HeaderMath.pullDistance(o:), HeaderFadeMath.tracksPull / draws.
- Invariant: geometry consumers take `live.geometry` (pull stripped), never `live`, or an .openGap pull relayouts the slot.
- S10 amendment items: `.linear(to:from:)` = same gradient in all states (start 1 = no visible fade); pull weight
  min(1, g / (R/2)) with R = the header's drawn layout height (follows an animated resize); two colours = over-operator pair.
- Lab/demo args: demo `-ZTronHeaderFade single|split|split2|none`, `-ZTronHeaderPlain 1`; lab `-ZTronSeamFade
  single|split|split2`, `-ZTronSeamPullDrag <pt>`; baseline.sh extras fade, fade1, fade2, longpull.
- Tools: b4/fade.py (column tracker; --hold [--pull stretch]), b4/an.py (lane table; aspect R per device), b4/landfade.py.
  Traps: even crop width/x (4:2:0), skip the launch crossfade, aspect R depends on the device width (393 vs 402), split2
  coverage = 1 - R + G, bias vs lag = sign rising vs falling, few-row frames make tfit ill-conditioned, zsh needs ${=VAR}.
- Merge notes: HeaderFadeHostedTests host UIHostingController directly (no HostingViews.track on this branch: INTEG-s1
  hosting rule); main's 250 pt/s release gate, BTN open item 11, our item "24" = 27 on main.

## b5-appbanner-docs (design §6 step 6: the user's setup, docs), 2026-11-02

### Code
- 5ad0919: demo `-ZTronScreen appbanner` (AppBannerScreen: NavigationView + GeometryReader, "About us" inline title,
  `.aspectRatio(16/9, min: 0)`, `pull: .stretch`, `fade: .linear(to: AppBannerTheme.appBackground)`, `overflow: .refit`,
  aspect-fit `Image("app.global.about.us.snapshot")` + `.frame(maxWidth: .infinity)`; `-ZTronAppBannerCall deprecated` =
  the deprecated `scalingBehavior:` call; buttons appbanner.pull (setContentOffset to -aci.top - 60, a held pull) and
  appbanner.rest (Reset's snapHeader(.expanded) does not unpull, S10 Snapping); AppBannerImageProbe (GeometryReader in the
  image's overlay, max drawn maxY / width -> readout bmax / wmax), lab `-ZTronSeamAppBanner 1` (16:9 aspect, NavigationView,
  a pure red 16x9 CGImage aspect-fit + maxWidth .infinity), baseline.sh extra `appbanner`.
- 9ebc73b: `-ZTronAppBannerCollapse compress|slide|slide0|slide1` (collapse: on the current call), UI test
  `testAppBannerSlideBehindStaysBelowTheBar` (risk 5 under a real bar), lab bar title U+00A0 (27.0 shows no bar for "").

### UI (HeaderUITests.testAppBannerPullGrowsTheImage + testAppBannerSlideBehindStaysBelowTheBar; machine-wide UI lock)
- 27.0 preferred ab27c 2/2 (load 163 at the end), 27.0 forced ab27fc 2/2 (load 149), 17.5 ab175 2/2 (load 16).
- 27.0 rest image (0,116,402,226), row0 342; finger pull (0.3 -> 0.6 of the window, hold 0.6 s) smax 100.7, bmax 442.73 (=
  342 + 100.7), wmax 580.85 (W (R+g)/R = 581.0); held 60: frame (-53.36,116,508.73,286), row0 402, pixel grid lines within
  0.14 pt of W/2 + (x - W/2) s, light edge 402.00; back at rest exact. Deprecated call identical (bmax 402.00, wmax 508.44).
  Forced identical. 17.5: rest (0,97.67,393,221), held 60 (-53.35,97.67,499.70,281), lines within 0.49 pt, edge +0.27 pt.
- slide1 (slideBehind parallax 1) below the "About us" bar: band [top-40, top-2] at rest vs half / covered worst diff 0.0 on
  all three lanes (27.0 image top 3 / -110, 17.5 -13 / -123.3: the image's own frame moves up, drawn clipped at 116 / 97.67).
- Counters every phase: content.body 0, header.builder 0 (header.frame = the leaf's per-frame draws).

### Seam lab (cell: rest / gap / ovl / lat / off / hJ / cJ; table.py; gaps3 = motion gaps only @pre/@after/@end: valid)
- s27 (27.0, 5ad0919, no bar: "" title, load 40-428): superseded by s27b.
- s27b (27.0 preferred, 9ebc73b, with the glass bar, 03:39-03:43, load 148 -> 5 (1-min avg, under the 300 rule)):
  pull 0.00/0.5/0.0/-/-/0.14[0.04]/0.14[0.04]; refresh 0.00/0.5/0.2/-/-/0.10/0.10; rotate 0.00/0.2/0.3/103.0/20 (38)/0.10/
  0.10*; rotate-hold 0.00/0.5/0.1/33.3/20 (49)/1.08/0.13* amb 2; fade1 -/0.0/0.0/-/-/-/0.17; slide1 0.00/0.5/0.0/-/-/0.07*/
  0.06* amb 82 split 46 (the slide's covered band, as b3).
  - lat in landscape = the aspect-fit image's letterbox inside the full-width refit frame (by design, the user's content):
    image 538 pt of 744 -> (744-538)/2 = 103 with the bar (R 302.7), 33 for the held pull (scaled); not an edge misalignment.
  - rotate-hold hJ 1.08 = net-change normalisation: header height 286 -> 352 (rotation's own peak, f193) -> 304, net 18 pt,
    max step 19.4 pt (0.29 of the 66 pt excursion), smooth; its bottom edge 0.12, content 0.13.
  - barcheck (risk 5, app frames only): slide1 0 of 132 frames with red above the scroll view's top (348 px); pull / fade1 0.
    (The first barcheck counted the home screen's red icon in the pre-launch / post-quit frames: fixed by frames.csv app.)
  - fade1 (single: one gradient, tfit undefined): b4/fade.py err worst 0.0167 over 63 pull frames (collapse 0.0147).
  - probe (hold, window -80,40): steady bot_rel -20.3 (in the band); the hold's OPENING (programmatic beginRefreshing
    0.8 s after launch, inset 0 -> 60 animated) draws the 20 pt square at its final place while the content slides down
    under it: 15 frames with its bottom below the header's bottom (max 39.8 pt) = over the content. PRE-EXISTING: fu/s27
    (before D68) 14 frames max 35.7, b4/g27 14 / 37.6, fu/s175 15 / 39.7. The default window (-80,6) hid it as "missing".
    -> open item 30.
- s175 (17.5, 9ebc73b, 03:44-03:48, load 16 -> 8): NO bar in the lab on 17.5 (U+00A0 inline title: none drawn; the lab
  starts at the safe-area top 59.3 pt, top0 178 px); risk 5 on 17.5 = the UI test's real bar.
  pull 0.00/0.5/0.0/-/-/0.03/0.03; refresh 0.00/0.5/0.3/-/-/0.05/0.05; rotate 0.00/0.0/0.1/35.5 (letterbox)/21.3 (23)/0.10/
  0.10*; rotate-hold 0.00/0.5/0.2/0.1/21.0 (32)/0.20/0.14* amb 4; fade1 -/0.0/0.0/-/-/-/0.25[0.09]; slide1 0.00/0.5/0.3/-/-/
  0.07*/0.06* amb 78 split 52. barcheck slide1 0/178 (vs the status bar bottom). fade1 err 0.0155 (73 pull frames).
  probe hold opening: 17 frames below the header's bottom, max 39.9 (open item 30).
- s27f (27.0 forced, 9ebc73b, glass bar, 03:48-03:54, load 8 -> 22): pull -0.33 (1 first-rest frame; median 0.00 over 21)/
  0.5/0.3/-/-/0.07/0.07; refresh 0.00/0.5/0.0/-/-/0.09/0.09; rotate 0.00/0.0/0.1/101.9 (letterbox)/20 (39)/0.10/0.10*;
  rotate-hold 0.00/0.5/0.2/34.7/20 (49)/1.10 (normalisation, as s27b)/0.18 amb 2; fade1 -/0.0/0.0/-/-/-/0.09; slide1 0.00/
  0.3/0.0/-/-/0.07*/0.06* amb 82 split 46. barcheck slide1 0/130. fade1 err 0.0168 (75 pull frames). Hold opening: 13
  frames below the header's bottom, max 39.9 (open item 30).
- g27 regression (27.0, 9ebc73b, 03:54-04:03, load 22-64), vs b4/g27 (c0a3342): fixed-rest-stretch-pull 0.2/0.0/0.13 (b4
  0.2/0.0/0.09); aspect-rest-stretch-pull-refresh 0.5/0.2/0.13; aspect-rest-stretch-rotate-uncapped-hold 0.5/0.1/0.1/off 20
  (51)/0.24/0.16* (b4 0.5/0.1/0.1/0.25/0.14*); aspect-half-preserve-width 0.2/0.5/0.3/0.03; -slide 0.3/0.0/0.2/0.03;
  fixed-rest-preserve-scroll-band-slide 0.2/0.0/0.03 (= b4); scroll-fade err 0.0169 steps .078 .077 (model .076) bias
  -.022/-.022 (= b4); stretch longpull fade err 0.0172 steps .047 .135 (model .047 .144) bias +.009/+.010, seam 0.33/0.0/
  0.22*. gaps3: only @pre/@after. Unchanged: PASS.
- UI full HeaderUITests on 3 lanes queued (chain2): the readout gained bmax / wmax (parser is key-prefixed; the readout's
  length moves the scroll view, tests read frames relative to header.scroller).
- UI full HeaderUITests (9ebc73b): 27.0 preferred 16/16 (load ~350), 27.0 forced 16/16 (load ~306-364), 17.5 16/16 (load 89).
- Docs: SPEC S10 appbanner results + bar-clip wording; design §7 risk 5 "Measured (step 6)"; Orchestration State row, open item
  30, Next step 6, session-log row; STATE.md row; docs/progress/M8b-s7.md (all five steps, risk checklist, merge notes).

## rev-correctness (2026-11-02, reviewer, code read of 54f8650..9170ca3)
- No runs (load 335 at start; nothing needed a measurement). Checked by reading: 16+ HeaderSlotLayout vs 15 HeaderFallbackFrame/HeaderTranslation
  derive t_c = -k*p*h from the same (k, p) and the layout's own h; stretch s and clip from the effect's size; fade bandEnd as a fraction
  and the pull weight's R from the overlay's GeometryReader: all bit-stable across the unanimated commit (anchor p/g, committed k).
  at(offset:) re-derives progress/stretch/translation/stateHeight/pull exactly as liveInput's follow branch.
- Hit-testing: the slideBehind slot is a .background after the content chain (ContentInteractionGate's .disabled stays inside the
  content); backdrop is the closure form .background { Color } (no safe-area extension), covers the content rect only.
- API: deprecated overload forwards (collapse .compress); renamed: maps scalingBehavior: -> pull: positionally; mock typecheck
  (rev-correctness/optinit.swift) confirms `fade: .init(rest:collapse:pull:)` and `.slideBehind` / `.slideBehind()` /
  `.slideBehind(parallax:)` resolve in Optional / plain contexts.
- Fade 2-colour coverage (rev-correctness/fadecheck.py, 6000 cases x 401 u): worst 0.754 % (SPEC says <= 0.75 %, code comment 0.73 %).
- LOW findings: withScalingHeader doc (ScalingHeaderAPI.swift:9, :22) states top pinned / bottom on the content's top in collapse,
  false under .slideBehind; SPEC:708 banner "c = 0" ignores D15 zoomed pan; HeaderMath.warning (HeaderMath.swift:201) says min > max
  gives a fixed header of height min, but .slideBehind resolves R = max.

## Skeptic S-RS-1 (2026-11-02 08:52:57)
Not refuted. Focused unit test /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/api/skeptic-rs1/SkepticRS1Tests.swift (RefreshIndicatorMath.base + placement, refreshing, hold 60, R 240, safe top 62,
HeaderMathTests.metrics), rows in /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/api/skeptic-rs1/logs/rows.txt: .stretch (system and default) indicator frame stays [302, 362] for every o'
from -60 (hold rest, content top 362 = header bottom) to 300; over the content 20 pt at o' -40, 40 at -20, 60 from o' 0 on (content
top 302 -> 2). .preserve .openGap: 0 pt over at every o' (gap clip). Cause: HeaderMath.refreshTop .stretch -> (top0 + R, overlay
true); placement's overlay branch centre = L/2 while refreshing, independent of pull. SPEC S10 only says "floats over the stretched
band"; it does not cover a scrolled hold. Native UIRefreshControl scrolls with the content. Severity HIGH (user bar: 0 frames over).

## Fixer round 1 (2026-11-02, HEAD before 9170ca3)
- S-RS-1 + item 30 fixed (2c6bba8): RefreshIndicatorMath.inStretchBand -> placement(band:): overlay look (centre min(s,L)-L/2,
  opacity p/L | 1), clip [0, max(0,s)], gap box/region, resize box follows the drawn content edge; retraction / base follow /
  baseFollowsInset unchanged; overlay: refreshers under .stretch unchanged (no hold).
- Seam (fixer1/seam/f27, f175, f27f): probeover 0 frames over in every stretch hold scenario on 3 lanes (before 168/170/168-275);
  opening probe 20.3-20.8 pt inside the band, 0 below the header bottom; seams unchanged (table.py); no motion gaps in stimuli.
- C-RC-1 / C-RC-3 fixed (fbdc743), C-RC-2 + S-RS-2 docs (469f301); testFling in the repo (9ead301), scripts/seam/probeover.py.
- unit 839/82 green 27.0 + 17.5 (9 known); UI Refresh/Header/Proof 38/38 on 27.0 / 17.5 / forced. Sims + dd deleted.

## recheck1 (re-check after fixer round 1, HEAD 469f301, 2026-11-02 10:13-)
- Own sims rc1-27 (iPhone 18 Pro 27.0) / rc1-175 (iPhone 15 Pro 17.5); lanes r27 (11), r175 (9), r27f (10), x27/x175/x27f (scroll-hold,
  scroll-hold-slide1, snap-hold, rotatel-uncapped-hold); analyses an-*.txt, probe-*.txt, opening-*.txt in recheck1/.
- S-RS-1 confirmed fixed: probeover 0 frames over on every .stretch hold scenario, 3 lanes (fling-hold compress / slide1 / k.25 /
  appbanner / fdown, rotate(l)-hold, width-hold, height04, scroll-hold, snap-hold). Opening (item 30): 0 below the header's bottom,
  bot_rel -20.0..-21.0 on 3 lanes. hoverlay (overlay: refresher) 179 frames over = by design (unchanged path).
- Seams unchanged vs fixer / reviewer: gap <= 0.5; lat <= 0.3 (appbanner landscape 34 = letterbox); ovl 63-77 pt in compress fling/scroll
  rows = analyzer artefact (green stripe sliding under the red top; same 75-77 at 9170ca3 in w5a/w5c/w5f; frame f504 viewed: no cover).
  fdown hJ=cJ 1.00 [0.21-0.54]: segment-boundary artefact (the 2.7 s still before the fling up, @pre), header+content step together.
  rotate probe steps 47-60 pt / lateral 161 pt = the rotation itself, same at b2/b5 pre-fix.
- S-RS-2 re-measured forced: 29.3 gap / 159.3 lat / hJ 1.00 = documented (not fixed, item 15 (b)).
- C-RC-3: HeaderMathTests + RefreshIndicatorTests 44/2 suites green on 27.0. C-RC-1 / C-RC-2 read: fixed in doc / SPEC.
- NEW (math, recheck1/math: host-compiled placement() of 9170ca3 and HEAD): .stretch + .system + holdOffset H < 40 (L 60): the band
  bottom-glues the frame ([s-L, s]) so the 20 pt spinner is clipped at the band's top: H 30 -> 10/20 drawn, 25 -> 5/20, <= 20 -> 0/20
  (invisible for the whole refresh). .preserve gap .system centres it (20/20 down to H 20). Before the fix: whole, but 10-20 pt over
  the content. .default style: band == gap (pre-existing clipping). Screen check queued (hs27, scratch src with -ZTronSeamHoldSystem).
- Screen check hs27 (27.0, scratch src = HEAD + lab arg -ZTronSeamHoldSystem <H>: built-in .system refresher, indicatorHeight 60,
  holdOffset H, held from 0.8 s): hold rest crops in recheck1/px/hs-strip.png: .stretch H 20 -> no spinner drawn (band 20 pt, red);
  .preserve H 20 -> whole spinner in the 20 pt gap; .stretch H 30 -> lower half of the spinner, cut at the band's top; .preserve H 30
  -> whole, centred. Confirms the math. Reported LOW (non-default holdOffset < L - 20).
- Cleanup: sims rc1-27 / rc1-175 deleted, dd27 / dd175 / dd27src / ddu27 removed; no locks held. Worktree untouched (clean).

## Fixer round 2 (2026-11-02 11:08-, HEAD before 469f301)
- R1-RC1-1 fixed (e0d2a8b): band + .system + refreshing -> centre min(s,L)/2 (s>0), s - min(H - min(H,L)/2, -s/2) (s<=0: the gap's
  rule generalised so the far-away place in the box equals the rest's also for H > L). Leaf: RefreshIndicatorMath.holdsPlacement =
  mode == .refreshing || (retract == .spinner && (!overlay || (band && style == .system))): the band (overlay true) had no spinner
  retraction, so the end would have jumped (L-H)/2 and stepped opacity 1 -> H/L. Pull look untouched (overlay's), .default untouched.
- Host check fixer2/math (part-old = HEAD 469f301, part-new = fix): A rest drawn 20 for H 20..100; B scroll-away max step 0.75/0.5
  (1.5x), 0 over, rigid tail; C end 0 jump; D trigger below L jumps (L-g)/2 (old 0) -> open item 31; E pull look 0 diff.
- Seam: lab hsys<H> (built-in .system L 60 holdOffset H), hend<s> (endRefreshing from the lab task: beginRefreshing runs no action, so
  my first hend via the action's sleep never ended the hold: s27 *-hend5p5 rows are plain holds), spinner.py (centre column vs
  reference columns +-70 pt, threshold 20; validated on recheck1 hs27: 0 / 10 / 20 / 20). s27 (7), s27b (4), s175 (5), s27f (5): rest 20
  pt centred everywhere, 0 over / jumps / vanish; hend1p5 retraction 30 -> 0 in 0.28 s centred. table.py seams = recheck1.
- zsh trap again: T="-only-testing:a -only-testing:b" passed as ONE word to ui.sh; use an array "${T[@]}" (or ${=T}). First ui27 try
  stopped after 9 s (rc 143), lock released.

## recheck2 (re-check after fixer round 2, R1-RC1-1), 2026-11-02
- Host math (recheck2/math: HEAD vs 469f301 placement extracted): .stretch band .system refreshing at rest H 10..100: drawn 10/15/20/20/20... centred min(H,L)/2 = gap's for H <= L (469f301: 0/0/0/5/10/15 for H 10-35). Scrolled away: |dc/ds| <= 1.5, 0 pt over, rigid tail. End of refresh (.system): no centre/opacity step. Pull look, .default, gap: identical to 469f301.
- NEW (from the fix's holdsPlacement): a re-grab during the .system band's spinner retraction (retract .spinner -> nil, mode -> .pulling) switches the placement from centred/opaque to the pull look (far end, opacity s/L) in one frame: centre step (L - s)/2 (s 30: 15 pt, s 20: 20 pt), opacity 1 -> s/L, drawn 20 -> 0..10 pt. 469f301: 0 step (retraction already had the pull look). Gap (.preserve): 0 step (its .system pull look is centred too).
- Seam lab on a scratch copy of HEAD (recheck2/src, lab arg -ZTronSeamHoldReset <s> = the hold's resetAnimation easeOut <s>; scenario extra hreset<s>), 27.0, hsys60 hend1p5 hreset4 fdown: spinner 20 pt drawn centred at band 29.3, next frame 0 pt (band 28.7), 4 frames nothing, then an arrow at the band's top; spinner.py vanish [[450,451]]. Same with fling up (285->286, band 30->28.7) and hend1 (299->300, band 21.3->20.7). .preserve control: 0 vanish, the arrow in place.
- recheck2 17.5 re-grab (g175, scratch lab): .stretch band at re-grab: spinner centre 14 -> 6.7 pt in the band while the content moves +7.3 (a 14.7 pt step against the content), drawn 20 -> 13.3 pt (no vanish: the first drag sample came with the content already 7 pt further). .preserve control on 17.5 (pre-existing, gap code unchanged by the fix): after the re-grab's lift the pull-look arrow is drawn over the content during the spring back, frames 334-341 by 1.3 -> 10 pt (crops recheck2/px/pres175.png); 27.0 control 0 frames. Not from this diff; to triage separately.
- spinner.py's "over" frames in rotation recordings are an artefact (b4 aspect-half-preserve-rotate with no indicator: 74 over frames); rotation checked with analyze.py seams only.

## Closer (2026-11-02)
- Commit 55c1881 (docs only). Main checked at ec5179b: open items 1-11, 24-26; next free 28; nothing on main or other branches uses 28+. D74 used on main (SHEET-s3 refused) -> next free D75.
- New items: 32 = RC2-1 (re-grab during .stretch .system retraction), 33 = 17.5 .preserve re-catch arrow (recheck2 note 2, triage). SPEC S10: retraction at default holdOffset also changed (recheck2 note 4) + item 32 limit.
- Cleanup: every UDID recorded under api/ checked against simctl: none of the workflow sims exist; derived data dirs: none left. Nothing deleted.
