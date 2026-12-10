# M6b content-integral overlay · design note only · 2026-10-21 · side session, Fable 5.1
Files (UNCOMMITTED, orchestrator commits): docs/design/M6b-content-overlay.md (≈ 245 lines) + SPEC amendment 2026-10-21 (user) in
docs/SPEC.md: S4 tier row (l.116), S8 inventory "Content & insets", S11 signatures block after the nested-policy block, S14 demo /
unit-test / acceptance bullets. No code, no other file. Proposed decision number D34. The user's two refinements (relayed by the
orchestrator in this session) are folded in: `overlayAnchor: UnitPoint = .topLeading`, sizes `.relative(CGSize)` / `.absolute(CGSize)`,
`.fillMaxSize` as the default of `size:` (+ `.ideal` for the ideal size).
- Interpretation: an overlay INTEGRAL to the content — a child of the content node under the transform (inside "ztronScroll.content"),
  so it scrolls/zooms like a marker drawn on a map; the overlay's `overlayAnchor` point is pinned on the content point `anchor`; sized
  against the content size; re-laid out from the content's DRAWN size in every frame it changes → exact lockstep with the rotation
  transition by construction (no second interpolation to keep in step with ResizeCommit / ResizeMath.presented; D16/D18 timing
  irrelevant; nothing written to the state, cannot fight the commit).
- Mechanism: `content.overlay(alignment: .topLeading) { ContentOverlayHost(decls) }` as the FIRST modifier in ScrollContainer.body;
  16+ a `Layout` (`place(at: P, anchor: q, proposal: S)` = the one rule); 15/forced: GeometryReader + alignmentGuide (origin = P − q·v,
  no measurement pass). Reads no metrics/offset/zoom, no channel. Tiers: 0 everything during scroll/zoom/refresh/collapse; animated
  reflow = layout passes only (host.body once per frame on 15).
- Final API: `scrollContentIntegralOverlay<V: View>(anchor: ZTronContentOverlayAnchor = .center, overlayAnchor: UnitPoint = .topLeading,
  size: ZTronContentOverlaySize = .fillMaxSize, scaling: ZTronContentOverlayScaling = .withContent, @ViewBuilder content: () -> V) -> Self`
  + twin `ztronScrollContentIntegralOverlay` (env, every ZTronScrollView below, no native counterpart).
  Anchor: 9 named (sugar for .relative(UnitPoint.<same>)), .relative(UnitPoint), .absolute(CGPoint) — content points only.
  Size: .fillMaxSize (default; anchors ignored; = SwiftUI `.overlay`), .fillMaxWidth(_ aspect: CGFloat? = nil), .fillMaxHeight(_:),
  .relative(CGSize), .absolute(CGSize), .ideal. `.unitSize(CGPoint)` dropped (= .relative(CGSize)).
  origin = anchorPoint(content rect) − overlayAnchor × overlaySize for every case; .absolute(A) pins the overlayAnchor point at A.
  Scaling: .withContent default; .counterScaled = M8-chrome §6 helper around q (L1 builds it to spec if M8-4 has not started).
- Rejected: metrics-driven host (ChromeLeaf on .metrics + animatable frame/offset): lockstep only when curves match, one frame late on
  the 15 preference path, can lag a late measurement. Kept as the answer to Q3 (independent animation when the content snaps).
- Split: L1 library + unit 1.5–2 %; L2 demo ResizeScreen `-ZTronResizeOverlay` + ContentOverlayUITests (marker .relative(0.3,0.65)
  overlayAnchor .center .ideal must coincide with the existing GeometryReader `marker.detail` after every rotation; banner
  .fillMaxWidth(16/9) at .bottom; a .fillMaxSize tint = content rect) 1–1.5 % + 4 runs; clerk 0.3 %. After M7-s3 / M8-2 / M8b-3 commit
  (shared ScrollConfigTwins.swift, ZTronScrollView.swift), before M9. Risks: R1 AnyView body per container evaluation (measure;
  EquatableView), R2 15 GR closure per scroll frame (measure; ContentMarkers precedent says no), R3 per-frame sizeThatFits (cache),
  R4 LayoutHostTests gate, R5 device hits.
- RESOLVED by the user in this session (2026-10-21), recorded at the end of the design ("Open questions — resolved"): R1 `.withContent`
  default, `.counterScaled` stays an option; R2 hit-testable by default; R3 the overlay snaps with the content, no animation parameter;
  R4 "parity with SwiftUI's .overlay": `anchor:` defaults to `.center`, `.fillMaxWidth()` keeps the optional aspect, the ideal-size case
  is `.ideal` (builder note: sized overlay + no anchors = top-leading on the content centre, since `overlayAnchor` defaults to
  `.topLeading` per the user; `.center` is the one-word flip); R5 twin kept for API consistency. Nothing left open; ready for L1.
