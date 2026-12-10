# i28: `.stretch` without blurred text, the pull grows the header by layout (D76, proposed)

Designer `i28-stretch-blur`, batch M8b-s8, 2026-11-02. Base 09226f4 on `claude/cool-stonebraker-0015c9`. Open item 28 (the
user's ruling of 2026-11-02: FIX, no limit). The spike code is in the scratch worktree `s8/i28-stretch-blur/wt`. It is never
committed and is removed at the end of the session. No library code was committed.

## 0. Summary

- **Root cause.** D69 draws the pull with `HeaderStretchEffect`, a `GeometryEffect`. SwiftUI's Core Animation renderer turns
  its scale into a `CALayer.transform` on each leaf layer of the header. Text, and any vector art drawn as layer content, is
  a drawn layer: a `CGDrawingLayer`, `contentsScale` 3, rasterized at its UNSCALED bounds. Core Animation then magnifies that
  3x bitmap by `s` with bilinear filtering. At `s` 1.25 the text's edges (the 10–90 % width of straight stems) are
  1.49–1.52x wider than at rest, and at `s` 1.5 they are 1.73x wider. This is the same on 27.0, 17.5 and forced. No pure-SwiftUI input re-rasterizes a CA-drawn leaf at a
  higher density: `\.displayScale` changes only layout rounding, never `contentsScale`.
- **Why 17.5 seemed to blur less.** The two lanes render the same, pixel for pixel. The old "1.25x on 17.5 against 1.8x on
  27.0" came from the measurement. On iPhone 15 Pro, `recordVideo` (h264, even width) writes the 1179 px screen 1178 px wide,
  a horizontal resample. That blurred 17.5's rest reference: stems 2.06 px in the video against 1.32 px in a lossless PNG.
  Held frames measure about 2.3 px on both lanes, so the ratio came out smaller on 17.5.
- **Fix (recommended, proposed D76).** `.stretch` grows the header by LAYOUT instead of a transform. The stack is laid out
  at `(W·s, h_L·s)` with `s = (h_L + g)/h_L`, top-centred, and clipped to `W × (h_L + g)`. Results:
  - Text stays as crisp as at rest: 1.00x on every lane, at rest, held at 60 and 120 pt, and in an animated 120 pt pull.
  - The user's aspect-fit image grows pixel-identically to D69: 3 lanes, same rows.
  - Platform views render natively.
  - Nothing runs a body, header builder or content: per frame there is layout only, as during the collapse today.
  - The live input is the same one D69 uses, so it stays bit-stable.
- **What changes for users.** Text, symbols and fixed-size views keep their point size while pulled; D69 magnified them.
  A multi-line text whose width follows the header's width can re-wrap while pulled. A title meant to grow can grow crisply
  from `ZTronHeaderGeometryReader`'s `height`.
- **Rejected.** A crisp *magnified* look exists only through RenderBox (`drawingGroup`). Under it, platform-backed views
  (`TextField`, `Toggle`, `ProgressView`, ...) render as placeholders and materials lose their backdrop. That would trade
  native behaviour for the look, which is refused by D74's rule. Every other pure-SwiftUI lever was measured and changes
  nothing (§2).

## 1. Evidence

### 1.1 Method (lossless, reproducible)

- **Screenshots.** The scratch demo shows the seam lab with `-ZTronSeamHeaderText 1`: black 24 pt text, centred in a pure-red
  fixed 240 pt header. A steady programmatic refresh hold uses `-ZTronSeamHold 1 -ZTronSeamHoldHeight 60|120
  -ZTronSeamHoldProbe 0`, which gives `s` 1.25 and 1.5. Screenshots are taken with `xcrun simctl io <udid> screenshot
  --type=png`: lossless, no UI lock, no XCUI.
- **Meter.** `s8/i28-stretch-blur/edges.py` measures the 10–90 % red-channel distance of every red-to-black transition inside
  the text's box. "all" counts every transition. "stem" keeps only straight edges: the crossing moves less than 0.35 px
  between neighbouring scanlines. `h` is horizontal edges, `v` vertical edges. Ratios are against the same lane's rest
  screenshot.
- **Layer dump.** `-ZTronSpikeDump <s>` (scratch `Spike28Lab`, demo only) prints the key window's layer tree: class,
  delegate, frame, bounds, transform, `contentsScale`.
- **Counters.** `-ZTronSpikeCounters t1,t2,…` prints `ZTronRenderCounters`: `content.body`, `header.builder`,
  `header.content` and `header.frame` (leaf runs).
- **Devices.** iPhone 18 Pro (27.0, 402 × 874 pt), iPhone 15 Pro (17.5, 393 × 852 pt), forced = 27.0 with
  `-ZTronForceAllFallbacks` (the 15–16 code path).

### 1.2 Base (D69) numbers: identical on every lane

| lane | rest stem h / v (px) | held 60 pt (s 1.25) stem h / v | held 120 pt (s 1.5) stem h / v | "all" h at 1.25 / 1.5 |
|---|---|---|---|---|
| 27.0 | 1.323 / 1.319 | 1.969 / 1.998 (×1.49 / ×1.52) | 2.289 / 2.282 (×1.73 / ×1.73) | ×1.54 / ×1.83 |
| 17.5 | 1.323 / 1.314 | 1.965 / 1.993 (×1.49 / ×1.52) | 2.229 / 2.279 (×1.69 / ×1.73) | ×1.54 / ×1.76 |
| forced | 1.323 / 1.319 | 1.969 / 1.998 (×1.49 / ×1.52) | 2.289 / 2.282 (×1.73 / ×1.73) | ×1.54 / ×1.83 |

The text box grows from 541 × 59 px to 675 × 72 (×1.248) and 809 × 85 (×1.495). An animated 120 pt pull
(`withAnimation(.easeInOut(duration: 1))`) is the same as a hold: ×1.73 on 27.0, ×1.69 on 17.5, ×1.72 on forced.

### 1.3 Root cause (layer dump, 27.0, s 1.25; 17.5 and forced the same)

```
CALayer        d=_SwiftUILayerDelegate fr=(-50.25,62.00,502.50,300.00) b=(402.00,240.00) T=(a 1.25 d 1.25) cs=3.00 bg=red
CGDrawingLayer d=_SwiftUILayerDelegate fr=(88.08,194.08,226.25,35.83) b=(181.00,28.67)  T=(a 1.25 d 1.25) cs=3.00
```

The effect's scale is pushed down onto every leaf layer. On 17.5 the delegate is `CGDrawingView`. The text is drawn into a
181 × 28.67 pt bitmap at 3x, and Core Animation scales that bitmap by 1.25. Image layers are magnified the same way. That is
expected for an image and does not show as an edge problem.

### 1.4 What is not the cause (measured)

- **The layer group.** With no group (`nogroup`), and with `compositingGroup()` on 17+ instead of `geometryGroup()` (`cg`),
  the stems are bit-identical to base: ×1.49 / ×1.73.
- **Density.** `.environment(\.displayScale, 3·k)` was tried three ways: static ×2 (`ss`); on a `drawingGroup` inside the
  scale (`ssdg`); and per frame at 3·s (`dyn`, Animatable on `o′`). Stems stayed at ×1.49–1.50 and ×1.71–1.73. The dump shows
  `contentsScale` stays 3.00. The environment only moves layout rounding (text width 181.00 → 180.83 pt, header 402.13 pt), a
  side effect.

## 2. Spikes (three lanes, lossless PNG; seam lab in §2.2)

### 2.1 Approaches

The stem ratios in each lane cell are held 60 pt / held 120 pt, against the same lane's rest.

| approach | mechanism | 27.0 | 17.5 | forced | platform views | verdict |
|---|---|---|---|---|---|---|
| A1 `nogroup` / A2 `cg` | layer group removed / changed | ×1.49 / ×1.73 | — | — | native | no effect |
| B1 `ss`, B2 `ssdg`, B3 `dyn` | `\.displayScale` ×2 / on a DG / 3·s per frame | ×1.49–1.50 / ×1.71–1.73 | — | — | native | no effect + rounding side effects |
| C1 `dgout` | `drawingGroup()` inside the scale (its texture scaled) | ×1.50 / blur | — | — | placeholders | blurred |
| C2 `dgin` | `drawingGroup()` around the scaled stack | ×0.97 / ×1.04 | ×0.97 / ×1.04 | ×0.97 / ×1.04 | placeholders | crisp, but the texture ends at the layout frame: the stretched band is not drawn (red 59–299 pt, content at 359: a 60 pt hole) |
| C3 `dg2` | C2 with the drawing group's frame extended by `g + 2` pt below (Animatable on `o′`) | ×0.97 / ×1.04 | ×0.97 / ×1.04 | ×0.97 / ×1.04 | **placeholders** (TextField, Toggle, ProgressView: yellow ⊘ on 17.5 and 27.0); a header material is drawn by RenderBox (mean R 218.7 against 223.4, ≤ 10/255); isolates blend modes on 17+ too | crisp, magnified; red reaches the content top exactly (27.0 62–362 / 62–422, 17.5 59–359 / 59–419) |
| **D `relayout` ("grow")** | stack laid out at `(W·s, h_L·s)`, top-centred; no transform | **×1.00 / ×1.00** | **×1.00 / ×1.00** | **×1.00 / ×1.00** | **native** (they keep their size) | crisp; text keeps its size; width-following multi-line text re-wraps |
| E per-OS mix | different approaches per OS | — | — | — | — | not needed: the rendering is identical on every lane |

The animated 120 pt pull, sampled mid-pull at `s` ≈ 1.5:

| lane | base | C3 | D |
|---|---|---|---|
| 27.0 | ×1.73 | ×1.04 | ×1.00 |
| 17.5 | ×1.69 | ×1.04 | ×1.00 |
| forced | ×1.72 | ×1.04 | ×1.00 |

**The user's setup.** The demo `appbanner` is `NavigationView` + `GeometryReader`, `.aspectRatio(16/9, min: 0)`, `.refit`, and a
red `Image` with `.aspectRatio(16/9, contentMode: .fit)` and `maxWidth: .infinity`. Held at 60 pt, the red rows are the same
for base, C3 and D on each lane: 116–402 pt on 27.0 and forced, 59–340 pt on 17.5 (`R + 60`: 226 + 60, 221 + 60). The image grows from its top centre, with
its bottom on the content's top, exactly as with D69.

**Render counters.** Each of the 3 lanes was run with base, C3 and D, through a held 120 pt refresh and an animated 120 pt
pull and return:

- `content.body`, `header.builder` and `header.content` stay at 1 (the install).
- `header.frame` goes 4 → 43–45 over the hold and 4 → 5 → 6 over the animated pull.
- `transform.effect` goes 6 → 84–87 over the hold and 6 → 129 → 251–253 over the animated pull.

The numbers are the same across approaches. Grow adds no body run (S4).

**Multi-line text** (`-ZTronSeamTextLong 1`, a centred 2-line text with 16 pt padding, 17.5):

- D re-wraps it at `s` 1.25 and at 1.5, to longer lines cut at the sides.
- C3 keeps the line breaks, magnified, also cut at the sides.
- Both cut at the sides, as D69 did.

Montage: `s8/i28-stretch-blur/shots/e9/long-montage.png`.

**Platform views** (`-ZTronSeamHeaderExtra field,toggle,spinner`, held 60 pt; 27.0 Layout path and forced). The count is
the yellow placeholder pixels in the header region:

| variant | yellow px | rendering |
|---|---|---|
| base | 0 | native controls, magnified and blurred |
| D, Layout path | 0 | native controls at their own size |
| D, forced | 0 | native controls at their own size |
| C3 | 39,947 | three ⊘ placeholders |

Montage: `s8/i28-stretch-blur/shots/e14/x-montage.png`. 17.5 showed the same: C2 and C3 gave placeholders, D gave native
controls.

**Fade under grow.** Tested on 17.5, Layout path and forced path, with `-ZTronSeamFade split`: the rest fade from 0.5, no
pull fade, so the pull crossfades it out by `min(1, g/(R/2))`. Measurement: `fadecmp.py`, the green channel = the white's
opacity, column 40 px.

- **Without the fix,** D was off by up to 26/255 at 60 pt and 85/255 at 120 pt: the weight was taken against `R + g`.
- **With the fix** (`R = layoutHeight − g`, flag `-ZTronSpike28FadeFix 1`), the pixels were bit-identical to D69 (max |dG| 0)
  at 60 and 120 pt.
- **Forced** with the fix was bit-identical to D69 and to the Layout path.

**`.fit` under grow.** Tested on 17.5 with `-ZTronHeaderSize fit`, text, and holds of 60 and 120 pt. The 15-path plan was
modified: `fitRest` off while `g > 0`, so the frame is `R + g`, plus the side pad.

- Crisp: ×1.00, text box 541 × 59 px, against base ×1.50 at 60 pt and ×1.77 at 120 pt.
- The Layout and forced paths were pixel-identical at 60 pt. At 120 pt the only difference was the status-bar clock.
- The header's last red row and the content's first row were adjacent (seam 0) on both paths.

**`.slideBehind` under grow.** Tested on 17.5 Layout and forced paths: an `.aspectRatio` header (R 221 pt), text, held at
60 pt.

- D measured ×1.00. Base measured ×1.50, at `s` = 1.27.
- The red rows were identical on both paths, 177–1019 px, for both base and D.
- The content's first row is the next row on both paths, so the seam is 0.

### 2.2 Seam lab (`scripts/seam/baseline.sh` + `analyze.py`; thresholds |seam| ≤ 1 pt, lateral ≤ 1 pt, no 60 Hz step ≥ 0.5 of the change)

SEAM-TABLE (filled from the lane runs, see §2.3)

### 2.3 Seam-lab notes

SEAM-NOTES

## 3. Decision

### 3.1 Proposed D76 (number to confirm against main and `git log --all`; next free was D76)

`pull: .stretch` grows the header by layout: while pulled by `g`, the header stack is laid out at `(W·s, h_L·s)`,
`s = (h_L + g)/h_L`, top-centred on the slot. It is clipped to `W × (h_L + g)`: sides cut, bottom edge on the content's top.
Replaces D69's render-time scale, so text and vector art stay as sharp as at rest (open item 28).

These parts of D69 are unchanged:

- The content's layout never includes the stretch: its proposal, inset and top are D69's. Only the header stack is laid
  out larger.
- `s` is computed from this layout pass's own `h_L` (16+) or from the plan's live height (15).
- `ZTronHeaderGeometry` is unchanged: `height` `R − c + g`, `stretch` `g`.

A reader inside the header is no longer scaled: a title sized from `height` grows once, crisply.

### 3.2 What D69 gave, and how D76 keeps it

| D69 property | D76 |
|---|---|
| The user's aspect-fit image (maxWidth .infinity) grows from its top centre, bottom on the content's start | Same pixels on 3 lanes (§2.1). It grows because it is proposed `W·s` wide (the pre-D69 relayout proposed `W`, so it stayed `W × W/r`). |
| No content body or header builder per frame (S4) | Counters unchanged (§2.1). Per frame the header stack is laid out, as in `.compress` today. Header bodies never run. |
| Bit-stable live input across the unanimated commit | The same `HeaderLiveInput`. 16+: `s` from the pass's own `h_L` (as the effect took it from its size). 15: aspect pad `g·r/2` is W-free. |
| Seamless rotation / resize during a hold | Grown size affine in `W` for `.aspectRatio` (`W + g·r`, `W/r + g`) and `.fixed` (`W·s`, `h + g`), so SwiftUI's interpolation of the two layouts is exact. Seam lab: §2.2. |
| `background:` fills the drawn rect; the fade stretches with the header | The background and the fade are laid out in the grown frame: same rect, same gradient positions (`start·h·s … h·s`). |
| Refresh hold `H` "scales" the header by `(R + H)/R`; indicator over the band | The header is laid out `H` taller; the band `[top0 + R, top0 + R + g]` and every indicator rule are unchanged. |

### 3.3 Visible change (for the SPEC and the API doc)

- **Fixed-size content keeps its size while pulled.** This covers text, SF Symbols, controls, padding and fixed frames. D69
  magnified them. Grow is the convention of UIKit stretchy headers and of Exyte (the SPEC's reference): the image grows, the
  labels do not. A magnified title is one reader away, and it is crisp:
  `ZTronHeaderGeometryReader(header, of: \.height) { h in Text(…).font(.system(size: 17 + 0.1 * h)) }`.
  This is what the SPEC's own call-site sketch does.
- **Width-following text re-wraps.** A text whose width follows the header's width, such as a multi-line paragraph, is
  proposed `W·s` while pulled and can re-wrap. To keep the line breaks, give it the resting width from the same reader:
  `ZTronHeaderGeometryReader(header, of: \.width) { w in Text(…).frame(width: w − 32) }`.
- **Hit testing and accessibility.** Header buttons keep their size and move with the layout. Hit-testing and accessibility
  frames are natural: D69 scaled them.

### 3.4 Rejected, with the measured reason

- **C3 (`drawingGroup` around the scale, bounds extended).** Crisp and magnified. But RenderBox cannot draw platform-backed
  views: `TextField`, `Toggle`, `ProgressView`, `Map`, any `UIViewRepresentable` render as ⊘ placeholders at rest too. The
  drawing group is permanent, because a conditional one changes the content's identity and resets its `@State`. RenderBox
  also draws materials without their backdrop, and isolates the header's blend modes on 17+, which conflicts with i29. It
  costs native behaviour in another topology, which D74 refuses, even as an opt-in. Not offered.
- **A1 / A2 (group changes) and B1–B3 (`displayScale`).** No effect: the contents scale stays 3.
- **C1 (`drawingGroup` inside the scale).** Its texture is scaled, so it blurs.
- **C2 (`drawingGroup` at the layout frame).** The band below is not drawn: a 60 pt hole, a seam.
- **Pre-D69 relayout `(W, R + g)`.** The user's fit image does not grow. This is what D69 was for.
- **A UIKit/introspection path** that raises `contentsScale` on the header's drawn layers per frame. It would only be needed
  for a magnified look. D76's grow fixes item 28 in pure SwiftUI, so it is not needed.

## 4. Design

### 4.1 Math, `HeaderMath` (pure, tested)

- `stretchScale(layoutHeight:stretch:)` stays as is: `(h + g)/h`, identity at `g = 0` or `h = 0`, guarded for non-finite
  values.
- **New:** `grownSize(width:layoutHeight:stretch:) -> CGSize` returns `(W·s, h·s)`, or `(W, h)` when `s == 1`.
- **New:** `grownClip(in rect: CGRect, stretch g:) -> CGRect`. The centred `W × rect.height`, with
  `W = rect.width · (rect.height − g) / rect.height`. It is the rect itself when `g ≤ 0` or `rect.height − g ≤ 0`.
  - It is exact for `.aspectRatio` and `.fixed` under any linear interpolation of the frame: (`W(t) + g·r`)·(`W(t)/r`)/(`W(t)/r + g`) = `W(t)`.
- **New:** `grownSidePad(width:layoutHeight:stretch:) -> CGFloat` returns `(s − 1)·W/2`.
  - For an unlimited `.aspectRatio(r)` it is `g·r/2`, which does not depend on `W`.

### 4.2 16+ path: `HeaderSlotLayout.placeSubviews` (`HeaderFrameModifier.swift`)

`let h = height(at:…)` as today, then
`subviews.first?.place(at: (bounds.midX, y), anchor: .top, proposal: HeaderMath.grownSize(width: bounds.width, layoutHeight: h, stretch: live.stretch))`.

- `sizeThatFits` is unchanged: the slot keeps its own size, and the subview overflows below by `g` and at the sides by
  `(s−1)W/2`.
- The `.fit` measurement stays at `bounds.width`: `first.sizeThatFits(width: w, height: nil)`. `R` never sees `W·s`.
- `HeaderHost`'s `.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)` makes the stack fill the grown
  proposal, so the clip can derive `W` from its rect.

### 4.3 Clip: `HeaderStretchClip` (same type, new rect)

`rect(in:stretch:)` returns `HeaderMath.grownClip(in: rect, stretch: g)`. It is still a `Shape` (a `Path(rect)`, no mask
layer, so no offscreen pass, as in `offscreenOffenders`), still before `HeaderLayerGroup`.

### 4.4 `HeaderStretchEffect`: deleted

It is removed from `chrome` and from the code. Its unit tests become the grow tests (§6). The deprecated `scalingBehavior:`
overload is unaffected: same enum, same path.

### 4.5 Fade: `HeaderFadeOverlay` / `HeaderFadeGradient`

- The pull weight's `R` is `layoutHeight − live.stretch`, clamped at ≥ 0. Today it is `layoutHeight`: under grow the frame is
  `R + g`.
- `layoutHeight` stays the GeometryReader's height, Animatable for app-animated resizes.
- The gradient's unit points are unchanged: they span the grown frame, which equals D69's scaled gradient.
- Risk R3 (§7): per-frame layout-height changes inside a transaction-driven pull.

### 4.6 iOS 15 path (and forced): `HeaderFallbackPlan` / `HeaderFallbackFrame` / `HeaderMeasuringPass`

`HeaderFallbackPlan` gets `g = live.stretch` (finite, ≥ 0) and a new `sidePad`.

**`.aspectRatio` unlimited, band case.**

- A pull means `p = 0`, so the aspect box is `W × W/r`.
- The chain gets `.padding(.horizontal, −g·r/2)` before the final `fixedSize(vertical:)`. The box is then proposed
  `W + g·r` and is `W/r + g` tall.
- This does not depend on `W`, so it is exact through a rotation and an app-animated width change.

**`.fit` unlimited, `c < 0.5`.**

- At `g > 0`, `fitRest = false`. The frame becomes `min = max = R + g`, with `R` the committed resting height, which equals
  the ideal height when unlimited. `sidePad = g·W/(2R)`.
- The rest reporter (`HeaderRestNaturalKey`) is off while pulled and resumes at `g = 0`.
- A header content change while pulled cannot be measured at `W` on this path. It is adopted when the pull ends, with header
  and inset animated together: R7, §7.

**`.fixed`, limited `R`, banner, band positions.**

- `min = max = h + g`, `sidePad = g·W/(2h)`.

**`W` on this path.**

- `W` is the committed width: `metrics.width`, as the plan already uses for `unlimited`.
- A rotation commits in its own update, so both endpoint layouts agree and the interpolation is exact (forced seam lab, §2.2).
- An app-animated width change of a `.fixed` / limited header follows i15b's item-15(b) fix, which owns that plan/frame code.
  Grow then takes `W` from the same source: see §8.

**`HeaderMeasuringPass` (`.fit`, a width or Dynamic Type change).**

- It must measure at `W`, not `W·s`. While `pass` is on it applies `.frame(width: W)` to the content, the committed width it
  already reads, a cold channel. `nil` otherwise, so outside a pass the proposal is unchanged.
- At `g = 0` this is today's behaviour, because `W·s = W`.
- Risk R2 (§7): whether the pass layout is visible for a frame in a rotation during a hold.

### 4.7 Unchanged

- `ContentTransform` and `GroupLatch`, so S7 is untouched.
- `RefreshIndicators`: the band geometry is the same.
- `HeaderLayerGroup`: still `geometryGroup()` on 17+ and `compositingGroup()` on 15–16. i29 owns it.
- `HeaderTranslation`: `.slideBehind` has `p = 0` while pulled.
- `HeaderBackgroundView`: the ambient copy is laid out in the grown frame, like the stack.
- `ZTronHeaderGeometry` values.

### 4.8 Public API: none added

- `ZTronHeaderScalingBehavior.stretch` keeps its name. Only its doc changes (`HeaderTypes.swift`: "the header grows by
  layout to `R + g`…; text keeps its size").
- The `withScalingHeader` parameter docs change in `ScalingHeaderAPI.swift`.
- The `ZTronHeaderGeometry.height` comment changes to "under `.stretch` the laid-out height".
- No enum or option is added: the only magnified alternative costs native behaviour (§3.4).
- If the user still wants one, see §10 Q1.

### 4.9 iOS availability

Nothing new:

- 16+ already uses the `Layout` protocol behind the existing `usesLayoutProtocol` / `#available(iOS 16, *)` branch.
- 15 uses `padding`/`frame`, available since iOS 13.
- No new `if #available`. The iOS 15 fallback (forced lane) has the same API and the same pixels: ×1.00, image rows equal,
  `.fit` and `.slideBehind` pixel-identical to the Layout path.

### 4.10 S4 / S7

- **S4.** Unchanged: no content or header body per frame (counters). Layout is not a body run, and `.compress` already lays
  the header out per frame.
- **S7.** Untouched: content transform, inset and `top0` are unchanged. The rotation-in-hold scenarios are in §2.2 and §6.

## 5. Build steps (each one a green commit; library code by the builder, not this designer)

1. **Math.** Add `HeaderMath.grownSize` / `grownClip` / `grownSidePad` and pure unit tests in `HeaderStretchScaleTests`:
   identities, aspect W-free pad, affine-in-W interpolation of the clip, non-finite guards.
   - Run `scripts/test.sh -only-testing:ZTronScrollViewTests/HeaderStretchScaleTests` on 27.0 and 17.5. Commit.
2. **16+ grow.** Change the `HeaderSlotLayout` proposal, the `HeaderStretchClip` rect and the fade's `R`. `HeaderStretchEffect`
   stays only on the fallback path for this step: `chrome(…, scale: !usesLayoutProtocol)`.
   - Rewrite `aPullIsARenderTimeScaleOfTheRestingLayout` → `aPullGrowsTheLayout` for `.layoutProtocol`:
     - the reader box is `(402·s, R + g)`, and a text marker keeps its size;
     - the marker frame and the seam are as today;
     - no offscreen offenders;
     - counters as today.
   - Same for `aStretchHoldKeepsTheScaleAcrossAnAnimatedWidthChange`, `aStretchHoldIsBitStableAcrossTheUnanimatedCommit` and
     `theUsersAspectFitImageGrowsWithThePull` (16+ arm).
   - Run `HeaderStretchScaleTests`, `HeaderFadeHostedTests`, `HeaderLayoutFrameTests` and `HeaderReviewD16Tests` on 27.0 and
     17.5. Commit.
3. **15 grow.** Change `HeaderFallbackPlan` / `HeaderFallbackFrame` (aspect pad, `.fit` pull plan, `.fixed` pad) and
   `HeaderMeasuringPass` (`.frame(width:)` while a pass runs). Delete `HeaderStretchEffect`.
   - Fallback arms of the step-2 tests.
   - New `aFitHeaderRotatedDuringAHoldMeasuresAtTheRestingWidth`: `.fallback`; `R` after the commit equals the natural height
     at `W1`.
   - New `aFitContentChangeDuringAPullIsAdoptedAtRelease`.
   - Same suites as step 2, plus `HeaderSlideBehindTests`. Commit.
4. **Demo + seam lab.**
   - Port the scratch lab flags into the demo: `-ZTronSeamHoldHeight`, `-ZTronSeamHoldProbe 0`, `-ZTronSeamTextLong`,
     `-ZTronSeamHeaderExtra field,toggle,spinner`.
   - Port `edges.py` → `scripts/seam/edges.py`, with a threshold mode. Port the `baseline.sh` extras `text`, `hh<pt>`,
     `long`, `extra<list>`.
   - Add a `shot.sh`-style lossless capture script: `scripts/seam/shot.sh`.
   - Add `scripts/seam/rulerx.py`: the per-frame x of the `ruler` marks, for the R2 gate. `analyze.py` does not track them.
   - `HeaderUITests`:
     - `testAppBannerPullGrowsTheImage`: also asserts the title's frame height is constant while pulled.
     - New `testStretchKeepsHeaderTextCrisp`: an `XCUIScreen` PNG of a held 60 pt pull, edge ratio ≤ 1.10, or the seam-lab
       check if XCUI capture is lossy on a lane.
   - Run the Header demo UI suite on 3 lanes under the UI lock. Commit.
5. **Docs.**
   - SPEC S10: replace the D69 paragraph's "drawn with a GeometryEffect … Known limits: text … open item 28" with the D76 text
     (§3.1, §3.3). Amend the API comments at SPEC lines ~479, 527, 561 and the D69 bullet in "Header behaviors from the same
     live input".
   - Orchestration: record D76, close item 28 ("fixed by D76, measured ×1.00 on 3 lanes"), update the D69 row.
   - Handoff. Commit.

## 6. Acceptance

- **Crispness (lossless PNG, every lane: 27.0, 17.5, forced).** `text` held 60 pt and 120 pt, and an animated 120 pt pull:
  `edges.py` stem and "all" ratios against rest ≤ 1.10, both directions (measured 1.00). Text box size equal to rest
  (541 × 59 px on 27.0).
- **The user's setup** (`appbanner`, `refit`, held 60 pt and a finger pull). The image's red rows equal D69's: 116–402 pt
  (27.0 / forced), 59–340 pt (17.5), ±⅓ pt. `HeaderUITests.testAppBannerPullGrowsTheImage` stays green on 3 lanes: bottom
  `R + g`, width `s·W` within 0.5 pt.
- **Seam lab (per lane; |seam| ≤ 1 pt, lateral ≤ 1 pt, no 60 Hz step ≥ 0.5 of the change; refresh indicator 0 frames over
  the content):**
  - `fixed-rest-stretch-pull-text`
  - `aspect-rest-stretch-rotate-uncapped-hold`
  - `aspect-rest-stretch-width-hold`
  - `aspect-rest-stretch-pull-refit-appbanner`
  - `fixed-rest-stretch-rotate-hold-text`
  - **new:**
    - `fit-rest-stretch-rotate-hold-text`
    - `fit-rest-stretch-rotate-hold-ruler`: R2; forced is the gate
    - `fit-rest-stretch-width-hold-grow`: R7; forced is the gate
    - `fixed-rest-stretch-width-hold-text`: needs i15b
    - `aspect-rest-stretch-pull-fade`: the fade under grow, read with the fade tracker
    - `aspect-rest-stretch-pull-longpull`
  - The D69 baselines of these scenarios (b2 wave 1) are the reference: no scenario may get worse by > 0.1 pt.
- **Unit tests** (`scripts/test.sh -only-testing:ZTronScrollViewTests/<Suite>`, 27.0 + 17.5):
  - `HeaderStretchScaleTests`: rewritten, both `OSPath`s, all three sizes.
  - `HeaderFadeHostedTests`: the pull weight with `R = layoutHeight − g`.
  - `HeaderLayoutFrameTests`, `HeaderReviewD16Tests`, `HeaderSlideBehindTests`.
  - The full unit suite at the end of the milestone.
- **UI tests:** the demo `HeaderUITests` + `RefreshUITests` + the Proof suite on 3 lanes: the 38 targeted + the full 182 at
  milestone end.
- **Render counters:** through a hold, an animated pull and a finger pull, `content.body`, `header.builder` and
  `header.content` stay at their install value. `header.frame` increments per step.
- **Platform views** (`-ZTronSeamHeaderExtra field,toggle,spinner`, held 60 pt, 3 lanes): no ⊘. Check that no yellow ⊘ pixels
  are present.

## 7. Risks

- **R1. Re-wrap (visible).** A width-following multi-line text re-wraps while pulled: a word moves between lines in one
  frame. This is inherent in growing a fit image without magnifying everything.
  - Mitigation: SPEC/API doc + the reader recipe (§3.3) + a demo case.
  - If the user calls it a jump, Q2 (§10) adds an option that grows height only. That option is a 1-line proposal change; the
    fit image then does not grow.
- **R2. iOS 15 path only (`HeaderFallbackFrame`; 16.x uses the Layout path), `.fit` + width change during a hold.** iOS 15
  has no way to measure a view without laying it out: the `Layout` protocol and `ViewThatFits` are 16+. So the measuring pass
  lays the content out at `W` (instead of `W·s`) for its update.
  - If the follow-up update (`measuring = false`) is rendered separately, for instance outside a rotation's animation block
    as the onChange-armed pass once was (98 pt), the content shows at `W` for a frame, then `W·s`.
  - Gate: forced lane `fit-rest-stretch-rotate-hold-ruler`. The ruler extra makes the content width-dependent; with plain red
    or centred text a `W`/`W·s` flash is invisible. Pass criteria: |seam| ≤ 1, lateral ≤ 1, and no 60 Hz step ≥ 0.5 in the
    ruler marks' x.
  - The spike's `fit-rest-stretch-rotate-hold-text` (§2.2) checks seam and lateral only.
  - Fallback: end the pass inside the resize's transaction (`withTransaction(state.resizeTransaction)`).
- **R3. Fade weight.** In a transaction-driven pull the grown frame changes per frame, so the fade's Animatable `layoutHeight`
  could animate towards each new value.
  - Mitigation: derive `R` from `layoutHeight − g` in the same leaf run.
  - Gate: `aspect-rest-stretch-pull-fade` with the fade tracker. The crossfade must be monotone with no step.
- **R4. Layout cost.** The header is laid out per frame during a pull. That is the cost class of `.compress`, which already
  does this. There is no new per-frame body.
  - Check on the M1 15.0 device-class sim: no dropped frames in a hold with a complex header (the demo profile header).
- **R5. Inset scroll views.** The clip derives `W` from the grown rect, with an error ≤ ⅓ pt from pixel rounding. A
  full-width view hides it.
  - Check an inset scroll view in the seam lab (`-ZTronSeamInset 40`, if added): lateral ≤ 1 pt.
- **R6. A `GeometryReader` inside the user's header sees the grown size per frame.** Its closure re-runs per frame, as it does
  during collapse. That is the user's own reader, allowed by S4 ("reader content runs").
- **R7. iOS 15 path only, `.fit` + header content change while pulled.** D69's 15 path kept `fitRest` during a pull: the
  stack stayed at `W`, so its ideal height was the frame, reported in the same update. Grow lays it out at `W·s × (R + g)`,
  so its ideal height at `W` cannot be observed until the pull ends.
  - Plan:
    - When `HeaderHost.body` runs during a pull (the builder's inputs changed; cold, not per frame), arm the measuring pass.
      This has the same render question as R2.
    - A change internal to the header (an `AsyncImage` load) is adopted at the release with a short animation of header and
      inset together: no seam, no step, but later than 16+.
  - Gate: forced `fit-rest-stretch-width-hold-grow` (the `grow` extra animates the header content 16:9 ↔ 4:3 inside the
    hold).
  - If neither mechanism passes, this corner is the one place where pure SwiftUI on iOS 15 cannot match 16+. It would need
    the user's ruling, or a scoped measuring path, which S16 forbids today.

## 8. Interactions with the other M8b-s8 designers (shared files)

- **i15b-15path-resize** (HeaderFallbackFrame / HeaderFallbackPlan, 15-path animated width).
  - Grow's 15-path `sidePad` for `.fixed` / `.fit` / limited `R` needs the per-frame `W` that i15b's fix provides. Land i15b
    first; step 3 rebases on it and takes `W` from i15b's source. The aspect pad is W-free and independent.
  - The `HeaderMeasuringPass` change (`.frame(width:)` during a pass) touches the file i15b may touch for item 15(c).
- **d75-short-content** (D75, a `withScalingHeader` parameter).
  - D76 adds no parameter, so there is no signature conflict.
  - Where D75's alternative needs `.stretch` "to grow by `pad` at rest" (SPEC ~653), grow does it crisply: the effective
    stretch is `g + pad` in `grownSize`. D69's scale would blur the header permanently at rest. The two should share
    `grownSize`.
- **i29-blend-slidebehind** (`HeaderLayerGroup` / `ContentLayerGroup`).
  - D76 does not touch the groups, and it rejected the drawing group partly because that isolates blend modes on 17+.
  - The grown frame is wider than `W` inside the header's group. If i29 changes the 15–16 group, check that the clip still
    cuts the sides (unit `offscreenOffenders` + seam).
- **refresh-27-31-32-33** (`RefreshIndicators`, `HeaderHost`).
  - No change to the band, the indicators or the `.system` spinner.
  - D76's per-frame header layout does not move anything outside the header. Rerun `RefreshUITests` + `hsys` scenarios at
    step 4.
- **`ContentTransform` / `GroupLatch`:** not touched.

## 9. Real iOS 15.0 / 16.0 checks (the user's M1 Mac)

- **15.0** (the 15 path natively, not forced):
  - Lossless `simctl io screenshot` of `text` held 60 / 120 pt: stem ratio ≤ 1.10, and text box = rest.
  - `appbanner` refit held 60 pt: image rows equal to forced 27.0, scaled to the device.
  - `fixed-rest-stretch-rotate-hold-text` and `fit-rest-stretch-rotate-hold-text`: seam ≤ 1 pt, no step. On real 15 the
    rotation is UIKit's.
  - The R2 / R7 gates on the real 15.0 path: `fit-rest-stretch-rotate-hold-ruler` and `fit-rest-stretch-width-hold-grow`.
    Check that the ruler marks do not jump and that the header follows its content change during the hold.
  - `-ZTronSeamHeaderExtra field,toggle,spinner` while held: native controls, keeping their size.
  - The fade crossfade in a pull: no step.
- **16.0** (`Layout` path + `compositingGroup()` header group):
  - The grown subview (wider than `W`) is clipped by `HeaderStretchClip` inside the compositing group: no side bleed in an
    inset scroll view, seam ≤ 1 pt in `aspect-rest-stretch-rotate-uncapped-hold`.
  - Text ×1.00.
  - Counters through a hold.
- **Both:** `HeaderStretchScaleTests` + `HeaderUITests` on the M1 lane (read-only verification lane).

## 10. User questions (taste only; defaults chosen)

- **Q1. Look.** `.stretch` now keeps text and fixed-size views at their size while pulled: the header re-lays out and a fit
  image still grows. D69 magnified them, blurred.
  - Default: this is THE `.stretch` look, with no magnified opt-in. A crisp magnified opt-in would need a drawing group,
    under which platform views render as placeholders.
- **Q2. Re-wrap.** Multi-line text that follows the header's width re-wraps while pulled.
  - Default: keep the behaviour, document it, and give the reader recipe that pins the width. No option.
  - Alternative: an option on the D65 pattern, a member modifier plus an environment twin (an associated value on `.stretch`
    would break the enum's source). It would choose whether the width grows (`W·s`, the default) or stays `W`. With `W`
    there is no re-wrap, but a fit image does not grow.
