# PARITY-s2 handoff · 2026-10-26 · Opus 5.5 (side session, Open item 9: geometry and per-view visibility against native)
Status: done on branch `claude/laughing-archimedes-87d9f9` (on top of PARITY-s1's `claude/elastic-kirch-23bf73`; not merged)
— two user confirmations pending (D56, D58).
Report: `docs/design/PARITY-geometry.md` (method, the 20-row parity table per API × OS, decisions, open). Raw readouts and the
n / b / z comparer `ga.py`: side-session notes `parity-s2/`.
Changed:
- `ZTronScrollGeometry`: SwiftUI's terms (D56) — the alignment padding of fitted content is a top / leading `contentInsets`
  on the scrolling axes and leaves `contentOffset` (−inset at rest), `containerSize` / `bounds` leave out `adjustedContentInset`, `visibleRect`
  = the viewport (D57 a), `unobscuredRect` from the raw metrics; live geometries carry the state's `contentAlignment`
  (value geometries `nil`: reads return what was given, rects as SwiftUI's memberwise `ScrollGeometry`); the getters of a
  live geometry read the offset / zoom / metrics channels. `ZTronScrollGeometry(native)` carries SwiftUI's `visibleRect`.
- `ZTronScrollState.visibleSize` (UIKit's, the viewport); `frozenGeometry()` for the hub. Demo `ResizeScreen` /
  `NestedPagerScreen` read `visibleSize` where they meant the viewport.
- `onZTronScrollVisibilityChange` measures the unobscured area (ObserverHub `VisibilityObserverBox`).
- `PositionDriver.reportedView`: nearest anchor among all the binding's views (no on-screen filter).
- Demo `PositionParityScreen`: `geometry` section (n / b / z / zt full geometry + per-row visibility), options
  `-ZTronParityVar` (uneven rows, every section), `-ZTronParityZoom`, `-ZTronParityMargin`, `-ZTronParityPadding`.
- `PositionParityUITests`: `testGeometryMatchesSwiftUI` (assertions), `testDumpGeometry`, `testDumpGeometryInsets`,
  `testDumpUnevenSweep` (`ZS_PARITY_DUMP=1`). Unit: `ObservationHubTests` (fitted alignment, safe area / developer inset,
  zoom spaces, value rects vs SwiftUI's memberwise ones, per-view visibility under an inset), `ObservationModifierTests`
  (hosted visibility now leaves out the safe area), `StateStorageTests` (channels), `PositionTests` (uneven rows).
- Docs: SPEC S8 Observation amendments, parity-matrix rows (`ScrollPosition`, `onScrollGeometryChange`,
  `onScrollVisibilityChange`), PARITY-positions rows 11 / 17 + Open, M7 design notes, Orchestration item 9 + D56–D58,
  STATE row.
Decisions: D56 geometry in SwiftUI's terms (+ D53's reported view refined); D57 native defects not mirrored (a fitted
`visibleRect` taller than the viewport, b `contentMargins` ignored by the fitted alignment); D58 zoom spaces kept (M7).
Open:
- User: confirm D56 (behaviour-visible: `containerSize` without the insets, fitted content's offset / inset) and D58
  (or ask for UIKit's scaled `contentSize`).
- Sub-pixel: under a `safeAreaInset` our viewport root gets a 50.2 / −0.2 safe area where SwiftUI's view gets 50 / 0
  (drawn alike; PARITY-geometry row 18).
- An alignment change with no storage write reaches geometry observers at the next write. Not measured: refresh inset,
  horizontal / RTL insets.
Next: 1. User answers D56 / D58 (and PARITY-s1's D53 / D54 a / D55 b). 2. Merge PARITY-s1 then this branch (docs rows touch
shared files: parity-matrix, Orchestration, STATE, SPEC). 3. Sub-pixel safe-area split (row 18) if it matters.
Tests (private fresh simulators, own derived data):
- Unit `scripts/test.sh -only-testing:ZTronScrollViewTests` → 687/687 (57 suites) on 27.0 and 17.5 at 694d257; the
  observation / storage / position suites (73) again at ba89a03 (scrolling-axes rule) on 27.0.
- `PositionParityUITests` assertions (`testGeometryMatchesSwiftUI` + PARITY-s1's 4): 26.5 6/6 at 8c11e35; 17.5 6/6 at
  8c11e35; 27.0 and 18.6 green except the removed-row readout artifact (fixed in 8c11e35) and, on 18.6, one exact-tie
  write-back on SwiftUI's bridge pane (assertion now accepts both rows within 0.5 pt of a tie). Final re-run at 443e31d (host load ~2): 27.0 and 18.6 `testGeometryMatchesSwiftUI` + `testPositionUserScrollWritesLikeSwiftUI` green.
- Full demo UI suite (preferred path): 27.0 at 8c11e35 → 177 executed, 163 passed + 13 skipped + 1 failed
  (`ObservationUITests.testNativeScrollViewPhasesMatchOurs`: SwiftUI's own view skipped `interacting` at host load ~600;
  green alone at 443e31d with the rest of `ObservationUITests`, 3/3); 17.5 at 01958c1 → 179 executed, 162 passed + 15 skipped + 2 failed, both known and not this change
  (`PagerUITests.testPagerArbitration` = Q3 / D50, `PanUITests.testControlsUsable` = the unmerged DBG-s2 fix). No runner
  restarts. The scrolling-axes refinement (ba89a03) postdates both suites: covered by unit tests and the final re-run.
Usage: not read; one session, ~16 UI lanes + 2 full suites on four private simulators (+ two unit devices) at host load 2–660.
