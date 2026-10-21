# MULTIVIEW-s1 handoff · 2026-10-21 · Opus 5.5 · side session (design, then the user's "fix the iOS 15 path, settle by parity")
Status: done on branch `claude/unruffled-tesla-e0c4b5` (not main). iOS 15.0 / 15.5 / 16.0 runtimes not measured (they don't run on
macOS 27).
Changed:
- `Sources/ZTronScrollView/ZTronScrollView.swift`: `ImplicitScrollStack` (body `VStack { content }`) stored by both inits (D44);
  `ScrollContainer.body` starts from it; `ContentLayoutHost(axes:)` (no `useLayout`).
- `Sources/ZTronScrollView/Render/ContentLayoutHost.swift`: `ScrollContentLayout` removed; one frames composition on every path:
  `fixedSize(scroll axes)` → zero frame on scroll axes → flexible frame on scroll axes (D45 sizing).
- `Sources/ZTronScrollView/State/ZTronScrollState.swift`: `contentAlignment` default = `nativeAlignment(scrollAxes)`: two-axis
  `.center` below iOS 27, `.topLeading` from 27; one-axis `.topLeading` (zoom still `.center`, an explicit alignment anchor wins).
- Tests: new `ScrollLayoutParityTests` (18 cases × alone / in a VStack, ZTron vs a hosted `ScrollView`, both paths);
  `MultiViewContentTests` rewritten as assertions (7 tests); `ParentReevaluationTests` asserts the body count and the +100 size;
  `SiblingResizeParent` is internal now.
- Docs:
  - `docs/design/MULTIVIEW-content.md`: measurements, D44/D45, the re-render findings, Q1–Q4 settled.
  - SPEC S8 "Creation" amendment (2026-10-21, user).
  - Parity-matrix row; Orchestration D44/D45.
Decisions:
- D44: SwiftUI ScrollView's implicit VStack, always, on every axis set. The measured native layout (17.5–27.0) is a VStack even
  for `.horizontal`.
- D45: size on a non-scrolling axis = the content's (native on every runtime); two-axis small content per OS (native: centred
  17.5–26.5, top-leading 27.0).
- No `Layout` in the content host: one that measures its subview re-ran content bodies on 17.5.
- The stack is a wrapper view built in `init`. Built in `ScrollContainer.body`, or stored as a bare `VStack`, a stateful child
  re-ran its body on a sibling's resize.
Open:
- iOS 15/16 parity is unmeasured. Run `ScrollLayoutParityTests` on 15.5/16.0 (macOS ≤ 26) and 15.0 (macOS ≤ 14). The two-axis
  centring is assumed from 17.5–26.5.
- SwiftUI itself sometimes reports `@self changed` for an unchanged child on a parent re-render. In the 4-run diagnostic, SwiftUI's
  own ScrollView and a plain VStack did it 1 of 4 on 27.0. ZTron with a bare `{ A; B }` did it 1 of 4 on 17.5.
  `ParentReevaluationTests`' new body assertion passed 16/16 on 17.5 + 27.0, but read a rare failure against that.
  (Diagnostic: `DiagBodiesTests.final.swift` in the session scratchpad and the notes folder.)
- `ContentOverlayLayout` (M6b, 16+) also calls `sizeThatFits` on subviews (`.ideal`, nil aspect). Check whether a stateful overlay
  child re-runs on a content resize on 17.5 (the effect found here).
- 17.5 full unit run: `ChromeLeafTests.aScriptedScrollAndZoom…` forced gave `chromeLeaf.body` 22 vs 20 at host load ~900. It was
  green 3/3 alone at load ~150.
Next:
1. Merge this branch; on the user's older machine run `ScrollLayoutParityTests` + `MultiViewContentTests` on iOS 15.0/15.5/16.0.
2. M9: `ZTronLazyVStack` reads its own content-space frame (content may sit below a header in the implicit stack).
3. The overlay-layout check above.
Tests (17.5 iPhone 15, 27.0 iPhone 18 Pro, own derived data):
- Touched suites, final code: Parity + MultiView + LayoutHost + ParentReevaluation + ContentOverlay green on both runtimes.
- Full `ZTronScrollViewTests` 645/645 on 27.0; 644/645 on 17.5 (the ChromeLeaf load flake above).
- Demo UI: see the lane results at the end of this file.
Usage: not measured.
