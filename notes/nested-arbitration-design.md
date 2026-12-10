# nested-arbitration · design note only · 2026-10-19 · side session, Fable 5.1
File: docs/design/NESTED-arbitration.md (203 lines, uncommitted, no code, no SPEC edit). Waits for the user's answers (7 open questions).
- Recommendation: policy modifier `nestedScrollPolicy(_:)` / `ztronNestedScrollPolicy(_:)` (type `ZTronNestedScrollPolicy`:
  .automatic = S16 rules = UIScrollView, .innerWhenZoomed = the user's "outer iff zoom == 1", .inner, .outer, .independent, .custom),
  implemented over an INTERNAL `NestedScrollArbiter: ScrollArbiter` owned by the outer ZTronScrollView and injected into its
  content's environment (named CONTENT space, so inner frames stay cold while the outer scrolls). The policy acts inside the inner's
  `canFollow` (rule 5 only), so the same code drives ZTronPages (T2) unchanged; the frozen contract is untouched.
- Binding-driven shape rejected as the public surface (one-sided, no direction rule, hot-getter trap); covered by `.custom`.
- Key finding: the frozen rules already reproduce the user's rule in every case but "zoomed AND at the edge" (contract/UIKit page,
  literal rule rubber-bands) → open question 2.
- Gap found, not fixed: `ArbitrationParticipant.isZoomEnabled` hard-coded false (M3 placeholder, M4 done) → rule 2 never fires for a
  pager that asks first. Planned inside N-a.
- Note E (iOS ≤17 UIKit pan starvation) is irrelevant for ZTron-in-ZTron: both are SwiftUI gestures, the loser ignores its sequence.
- Split: N-a library (3–4 %), N-b demo NestedPagerScreen + UI tests (1.5–2 %), docs 0.5 %; after Orchestration step 3.
- 2026-10-21 (user asked directly in this session): §6 "Mixed topologies" appended to NESTED-arbitration.md (native ScrollView
  in/around ZTron, bridged UIScrollView in/around ZTron: full guarantees only where the UIKit side cooperates; a native
  ScrollView can never be frozen). User chose rows A + D → briefs in docs/design/NESTED-mixed.md (200 lines, UNCOMMITTED, plus
  the pointer line at the end of NESTED-arbitration.md): D1 shared plumbing (public `ZTronScrollArbitrationRegistration` +
  `ztronScrollArbitrationParticipant(_:)`, registrar refactor, lazy-sequence supersede in NestedScrollArbiter, ≈1–1.5 %),
  then A (`ztronNestedScrollRegion(_:zooms:)`, passive participant, 45° tolerance for regions, NestedNativeScreen + UI tests,
  ≈2–3 %) and D2 (spike target ArbitrationSpikeNested with a cooperating UIScrollView zoomer recipe, per-OS questions Q1–Q4,
  ≈2–2.5 % + runs) in parallel. Open for the user: D2's home (spike target vs relaxed UIKit rule), region default axes, 45°.
