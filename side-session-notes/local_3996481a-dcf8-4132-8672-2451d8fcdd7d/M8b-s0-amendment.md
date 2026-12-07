# M8b-s0 · user amendment of the refresh + scaling-header design · 2026-10-19 · side session, Fable 5.1 (design only)
Result: SPEC S9/S10/S11/S14, docs/design/M8b-refresh-header.md §2–3 and docs/design/M8-chrome.md §7b/M8-8 amended and committed on main; D26 in Orchestration.md;
handoff docs/progress/M8b-s0.md. No library or demo code; no tests run.
- Refresh: single source = S9 `refresher` / `ztronRefresher` / `.refreshable` + `onZTronScrollReachEdge`; the header has no refresh or reach-edge API.
- Header: `ZTronScrollView.withScalingHeader(size: .fixed(min:max:) | .aspectRatio(_:min:) | .fit(min:), scalingBehavior: .preserve | .stretch, snap:, fade:) { header in … }`
  returning Self. Header precedes the content (resting height reserved in aci.top, drawn in the viewport overlay, top pinned; a fixed banner above a horizontal view).
  `.stretch` grows by the rubber-banded overscroll from the bottom edge; `.preserve` leaves a gap below; collapse shrinks from the bottom until min (0 = vanishes).
- Geometry pattern: NOT an ObservableObject. `ZTronHeaderProxy` (exposes nothing) + `ZTronHeaderGeometryReader(header, of:)` = the existing reader tier over
  `ZTronScrollGeometry.header`; frame leaf = TransformHost pattern on `.target` with animatable frame(height:) (lockstep, header body never re-evaluated). Alternatives A–G in §2.5.
- Delegate: 13 `onZTronScroll…` modifiers (member + twin), `viewForZooming` → zoomRange; delegate first then modifiers; `willEndDragging` target threaded; `shouldScrollToTop` ANDed.
  Task M8-8 in M8-chrome, on M7 s1's ObserverHub.
- For the user to veto (one line each): A1–A10 at the end of the M8b design (A1 gap under `.preserve`, A2 no slide-up mode, A3 `.stretch` doesn't force bounce, A4 dropped
  redundant modifiers, A5 one snap convention, A6 no ZTronScalingHeaderScrollView type / CLAUDE.md map stale, A7 horizontal = fixed banner, A8 AnyView-erased builder,
  A9 `.fit` = measured, A10 frame leaf on `.target`).
- Seen in the checkout, not mine: modified Sources/… (PanCoordinator, PanSession, ScrollEnvironment, new NestedScrollArbiter) — left untouched and uncommitted.
- CLOSED 2026-10-19: the user approved A1–A10 here. Constraints landed: refresher shapes `.refresher { }` / `.refresher(refreshView:)` guaranteed (S9 "Mandatory shapes"); no introspection (S10 reworded: the reference's technique, never ours). Builders may start when dependencies land.
- 2026-10-20 05:05 (as orchestrator): integrated HEAD f985f95 verified — unit 349/349 on 27.0 + 17.5; demo UI 55/55 on 27.0 both paths, 54/55 on 17.5 both paths (known Q3 pager case). D27 confirmed by the user; D29/D30 in; open item 6 resolved (DBG-s1). Fable at 79% weekly: run further verification/orchestration from Sonnet. Details: docs/progress/ORCH-s1.md addendum.
