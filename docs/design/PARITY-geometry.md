# PARITY-geometry · SwiftUI's ScrollGeometry and per-view visibility measured against ours (PARITY-s2, 2026-10-26)

Follow-up of PARITY-s1 (`PARITY-positions.md` §4, row 17). User rule (Orchestration Open item 9): every case is measured
against the native SwiftUI `ScrollView` in the same demo on the same OS; ours matches wherever native behaves correctly;
native defects and our choice are recorded (D57). Raw readouts: side-session notes `parity-s2/` (+ `ga.py`, the n / b / z
comparer).

## 1. Method

- Demo `-ZTronScreen positionParity -ZTronParity geometry` (`PositionParityScreen.swift`, `ParityGeometrySection`). Three
  150 pt panes, 44 pt rows: **n** = SwiftUI's `ScrollView` with `onScrollGeometryChange`, `defaultScrollAnchor` and a
  per-row `onScrollVisibilityChange(threshold: 0.5)`; **b** = SwiftUI's `ScrollView` under our twins
  (`onZTronScrollGeometryChange`, `ztronDefaultScrollAnchor`, `onZTronScrollVisibilityChange`); **z** = `ZTronScrollView`
  with the member `onScrollGeometryChange` and the per-row twin (**zt** = the twin above it). Commands: reader jumps
  (`toTop`, `to7` = row 7 at the top, `toBottom`), `Grow` / `Shrink` (± 3 rows), zoom 0.5 / 1 / 2 (ours). Options: a
  `safeAreaInset` (`-ZTronParityInset 50`), `contentMargins(.top, 50, for: .scrollContent)` on SwiftUI's panes and
  `contentInset.top = 50` on ours (`-ZTronParityMargin 50`), `safeAreaPadding(.top, 50)` (`-ZTronParityPadding 50`), the
  anchor, the row count, our zoom (`-ZTronParityZoom 1`, 0.5…4), uneven rows (`-ZTronParityVar 1`: 100, 20, 320, 44 pt in
  turn, also in the position / id sections for the write-back rule).
- Readouts (`Info`): every `ScrollGeometry` value per pane (`goy` offset, `git` / `gib` insets, `gch` content, `gkh`
  container, `gry` / `grh` visible rect, `gby` / `gbh` bounds, `gz` zoom), `pv` = the rows last reported visible, `pvn` =
  the number of visibility calls.
- OS / devices: 27.0 iPhone 18 Pro, 26.5 iPhone 17 Pro, 18.6 iPhone 16 Pro, 17.5 iPhone 15 Pro (fresh private simulators;
  17.5 has none of these SwiftUI APIs: ours only, held to the 18+ numbers).
- Assertions: `PositionParityUITests.testGeometryMatchesSwiftUI`; measurement passes `testDumpGeometry`,
  `testDumpGeometryInsets`, `testDumpUnevenSweep` (`ZS_PARITY_DUMP=1`). Unit: `ObservationHubTests` (PARITY-s2 section),
  `ObservationModifierTests`, `StateStorageTests`, `PositionTests.unevenRowsReportTheNearestAnchorShownOrNot`.

## 2. Parity table

✓ = ours equals native on that OS (asserted), ✗ = differs (deliberate, see the decision), — = native has no API there (ours
held to the 18+ numbers). SwiftUI measured the same values on 18.6, 26.5 and 27.0 in every row.

| # | API · case | Native (measured) | Ours before | Ours now | 17.5 | 18.6 | 26.5 | 27.0 | Verdict |
|---|---|---|---|---|---|---|---|---|---|
| 1 | geometry, long content, no inset | offset, insets 0, content 4400, container 150, `visibleRect` = `bounds` = (offset, 150) | same | same | — | ✓ | ✓ | ✓ | parity |
| 2 | fitted content (2 rows), no anchor | offset 0, insets 0, container 150 | same | same | — | ✓ | ✓ | ✓ | parity |
| 3 | fitted, `defaultScrollAnchor(.bottom / .center)` | the alignment is an inset on the leading edge: offset −62 / −31, `contentInsets.top` 62 / 31, bottom 0; container 150; `bounds` (−62 / −31, 150) | offset 0, insets 0 (drawn alike: alignment padding) | as native | — | ✓ | ✓ | ✓ | **fixed** (D56) |
| 4 | fitted, `visibleRect` | offset + container + insets: (−62, h 212) / (−31, h 181), taller than the 150 pt viewport | (0, 150) | (−62, 150): the viewport | — | ✗ | ✗ | ✗ | native defect (D57 a) |
| 5 | 50 pt `safeAreaInset` / `safeAreaPadding` | inset 50, offset −50 at rest; `containerSize` 100 and `bounds` (−50, 100): the insets are not part of the container; `visibleRect` (−50, 150) | container 150, bounds height 150 | as native | — | ✓ | ✓ | ✓ | **fixed** (D56) |
| 6 | fitted under the 50 pt inset (2 rows bottom / 1 row center) | −62 / 62 and −78 / 78, container 100, `visibleRect` 162 / 178 (row 4's rule) | −50 / 50, container 150 | as native (`visibleRect` 150) | — | ✓ | ✓ | ✓ | **fixed** |
| 7 | `contentMargins(.top, 50, for: .scrollContent)` (ours `contentInset.top`) | like the safe area: inset 50, container 100 | container 150 | 100 | — | ✓ | ✓ | ✓ | **fixed** (D56) |
| 8 | `contentMargins` + fitted content, bottom anchor | drawn at 112 (offset −112, inset 112): the alignment ignores the margin, the content ends 50 pt below the pane | drawn at 62 | drawn at 62 (offset −62, inset 62) | — | ✗ | ✗ | ✗ | native defect (D57 b) |
| 9 | the 18+ bridge (`onZTronScrollGeometryChange` on SwiftUI's view) | — (b must equal n) | `visibleRect` rebuilt from offset + container (100 under the inset, SwiftUI 150; 150 for fitted content, SwiftUI 212) | SwiftUI's rect carried | — | ✓ | ✓ | ✓ | **fixed** |
| 10 | value geometry `ZTronScrollGeometry(contentOffset:…)` / `.native` | SwiftUI's memberwise `ScrollGeometry` computes `visibleRect` = `bounds` = (offset, container) (unit test, 27.0) | same | same | — | ✓ | ✓ | ✓ | parity (the delivered native geometry differs from the memberwise one: rows 4–6) |
| 11 | our zoom (no native counterpart) | — | offsets / insets / bounds / container scaled, `contentSize` / `visibleRect` unscaled | same, documented; centered fitted content reports its padding as `contentInsets.leading` (zoom 0.5: offset −25, inset 25) | — | — | — | — | choice (D58) |
| 12 | per-view `onScrollVisibilityChange` under a 50 pt inset | the unobscured area: offset 258 → rows 7, 8 (row 6, inside the viewport behind the inset, not visible); after `Grow` of fitted content 3, 4 | the viewport: 6, 7, 8 / 2, 3, 4 | unobscured | — | ✓ | ✓ | ✓ | **fixed** |
| 13 | per-view, no inset; first call | rows 7, 8, 9 at 308; one call per row at the start (100 rows: 100 calls, the hidden ones `false`) | same | same | — | ✓ | ✓ | ✓ | parity |
| 14 | reported view, uneven rows, center anchor | the nearest center (offset 79: row 1, center 110 is 44 away; row 2 holding the center is 126 away) | nearest | nearest | — | ✓ | ✓ | ✓ | parity (PARITY-s1's "the row holding the center" was the uniform-row reading) |
| 15 | reported view, top anchor, a 320 pt row | the nearest top even when no view is half visible (118.7: row 2, 47 % visible) | same | same | — | ✓ | ✓ | ✓ | parity ("more than half visible" ruled out) |
| 16 | reported view, top anchor under a 50 pt inset, offset 267 | row 3 (top 440 is 123 from the unobscured top 317; the viewport ends at 417: not on screen) | row 2 (visible views only) | row 3 | — | ✓ | ✓ | ✓ | **fixed** (D53 refined) |
| 17 | `scrollPosition(id:)` on a `LazyVStack`, uneven rows | the same nearest-top rule, 17.5 included (110.7 → row 2, ours at 109.3 → row 1, both nearest; 17.5: the same ids as ours at the same offsets) | same | same | ✓ | ✓ | ✓ | ✓ | parity |
| 19 | content narrower than a vertical view (200 pt rows, 390 pt pane), the axis that does not scroll | SwiftUI's view hugs the content there: `containerSize` / `bounds` / `visibleRect` 200 wide, offset x 0, no inset; the parent centers the view (drawn at x 95) | container 390; with a `.bottom` anchor (x 0.5) offset x −95, inset 95 | no inset on that axis (offset x 0, inset 0); `visibleRect` maps the drawn content (x −95, 390 wide) | — | ✓ offset / insets, ✗ container (sizing) | — | — | **fixed** for insets; sizing: row 20 |
| 20 | the same, layout: where narrow content is drawn without an anchor | centered (x 95: the hugging view, centered by its parent) | at the leading edge (x 0: our view takes the whole width) | same | — | ✗ | — | — | Open: cross-axis sizing (follow-up) |
| 18 | sub-pixel: our viewport under a `safeAreaInset` | offset −50, inset 50 / 0 | −50.2, inset 50.2 / −0.2 (our viewport root sits 0.2 pt off the pane; drawn alike) | same | ✗ | ✗ | ✗ | ✗ | Open (sub-pixel) |

Harness note (17.5): in the id sweeps the middle pane (`b`) misses the same 4 of 18 short drags with our twin on and off
(`-ZTronParityTwinOff 1`, `testDumpTwinDrags`: SwiftUI's own modifier on both native panes): an XCUITest artifact, not the
twin; each pane's ids are read against its own offset.

## 3. Decisions (Orchestration D56–D58)

- **D56 · geometry in SwiftUI's terms.** `ZTronScrollGeometry` (what `onScrollGeometryChange`, `ZTronScrollReader`,
  `state.geometry` and the phase / nested contexts hand out) reports SwiftUI's values, measured: `contentInsets` =
  `adjustedContentInset` + the alignment padding of content that fits on its top / leading edge (scrolling axes only); `contentOffset` = UIKit's
  offset less that padding (`-contentInsets` at rest); `containerSize` and `bounds` leave out `adjustedContentInset`
  (safe area, developer inset = SwiftUI's `contentMargins`, refresh hold); `visibleRect` is the whole viewport. The UIKit
  side is unchanged (`state.contentOffset`, `adjustedContentInset`), and `ZTronScrollState.visibleSize` (UIKit's) gives the
  viewport. Behaviour-visible for code that read `geometry.containerSize` as the viewport (two demo screens moved to
  `visibleSize`). Getters of a live geometry now also read the metrics and zoom channels (the padding).
- **D57 · native defects not mirrored.** (a) `visibleRect` of fitted content is taller than the viewport by the alignment
  inset (212 pt in a 150 pt view) — ours is the viewport (content frames intersect both alike); (b) with
  `contentMargins(for: .scrollContent)`, SwiftUI aligns fitted content as if there were no margin and draws it past the
  viewport's end — ours aligns inside the unobscured area, as SwiftUI does for the safe area.
- **D58 · zoom spaces.** SwiftUI has no zoom. Ours: `contentOffset`, `contentInsets`, `bounds`, `containerSize` in scroll
  (scaled) space, `contentSize` and `visibleRect` in the unscaled content space (frames, `ztronScrollID` targets), so under
  zoom SwiftUI's "insets + content size = the scrollable space" reads `contentSize × zoomScale + contentInsets`. Kept as
  built (M7) rather than scaling `contentSize` (UIKit's), which would break code that divides by it (the resize demo).
  The user may ask for UIKit's scaled `contentSize` instead.

## 4. Open

- Row 18: the 0.2 pt split of the safe area under a `safeAreaInset` in this layout (SwiftUI's proxy reports 50.2 / −0.2 to
  our viewport root, 50 / 0 to SwiftUI's own view); sub-pixel, drawn alike. Seen in PARITY-s1's readouts too.
- Rows 19–20: SwiftUI's vertical `ScrollView` takes its content's width when the content is narrower (measured on 18.6:
  `containerSize.width` 200 in a 390 pt slot, the parent centers it); `ZTronScrollView` takes the whole proposed width
  and draws such content at its leading edge (top-leading alignment without zoom), so the drawn position differs.
  A layout / sizing follow-up (M2 render), not a geometry readout.
- An alignment that changes while nothing else does (a `defaultScrollAnchor(_:for: .alignment)` flip on fitted content)
  reaches geometry observers at the next storage write, not at once (the padding is derived, not stored).
- Not measured: `refreshable`'s inset while refreshing (ours counts the hold as an inset, so it leaves the container),
  horizontal and RTL insets, scroll transitions (not built yet).
