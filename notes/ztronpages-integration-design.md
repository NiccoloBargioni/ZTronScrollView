# ztronpages-integration · design only · 2026-10-25 · side session PAGES-s0, Opus 5.5
File: docs/design/ZTRONPAGES-integration.md (239 lines), branch claude/upbeat-mendeleev-3a9d67 (committed), handoff docs/progress/PAGES-s0.md.
- Recommendation B: ZTronPages = a paging ZTronScrollView container on every OS (15–27). The nested arbiter (D28) already arbitrates
  pager and zoomer in one hosting view with SwiftUI gestures only, so note E (≤17) and D47 (26 SDK) cannot occur. This is D50's SwiftUI
  pan; physics, S7 re-snap, the catch and D31 come free; the frozen contract is untouched.
- The UIKit pager is a recipe only: an owned UIScrollView subclass (never UIPageViewController or TabView(.page): their pan delegate is
  private), names on 18+, Q3-s1 `cancel` rule on ≤17 (branch claude/spike-q3-descendant-simultaneous: 17.5 stand-in only), one
  ReferenceScrollArbiter per page.
- Key user question Q1: may ZTronPages depend on ZTronScrollView (amends S16's "only shared code" premise)? If not, option C: its own
  SwiftUI-pan pager, ~2x cost.
- Next builds: P-b demo stand-in PagesScreen + PagesUITests (A1–A12) and P-c three-level phase 2, in parallel; then P-a, the core.
