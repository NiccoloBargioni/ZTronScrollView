# MULTIVIEW · Content built from several views — design, no code (2026-10-21, Architect, Opus 5.5)

Scope: `ZTronScrollView { A; B }`: a tuple, a top-level `ForEach`, an `if` beside a view. SPEC S4 (render contract), S5 (tree),
S8 "Creation" row, S16 (allowed API). Builds on M2 §4 (layout host, R6) and M6b (content-integral overlay). Evidence:
`Tests/ZTronScrollViewTests/MultiViewContentTests.swift` (this session, measurement only). Proposed decision: **D42** (free on main
and in `git log --all` on 2026-10-21).

## 1. Measured today

Rig: 200 × 200 window, A = `Color` 120 × 300, B = `Color` 80 × 500, frame probes in `.global` and `"ztronScroll.content"`, SwiftUI's
`ScrollView` in the same rig. iOS 27.0 (iPhone 18 Pro) and 17.5 (iPhone 15), `OSPath.preferred` and `.forcedFallback` (the iOS 15
code; the 15 runtime itself does not run on macOS 27). 9/9 green on both runtimes. The two runtimes print the same table, apart from
safe-area offsets.

| | SwiftUI `ScrollView` | ZTron preferred (16+) | ZTron forced (iOS 15 path) |
|---|---|---|---|
| A, B layout | **VStack**: B 8 pt below A, centres aligned, on `.vertical`, `.horizontal` **and** both axes | same as native (B−A: dy 308, dMidX 0) | implicit **ZStack (centre)**: overlap, A drawn 100 pt below B's top |
| content size | — | 120 × 808 (the union) | 120 × 300 (A only) |
| frames in the content space | — | A (0, 0), B (20, 308) | A (0, 0), B (0, 0): one content space per element |
| container (viewport, TransformHost, indicators, refresh, clock) | 1 | 1 (host-body counts equal to the one-root rig, `clock.dupTick` 0) | 1 (same) |
| content-integral overlay host (`.fillMaxSize`) | — | **2**: one per element, sized to it | **2** |
| top-level `ForEach` (3 rows) | VStack, 48 pt step | (as the tuple) | (as the tuple) |
| axis flip `.vertical` ↔ `.horizontal`, content `@State` | kept | kept | kept |

Interpretation:
- A list stays a list through every modifier until the first unary one. Up to that point each modifier applies once per element.
  - `.overlay { ContentOverlayHost }` is per element on every path.
  - On 15, so are `ContentSizeMeasure` (`.background` + preference) and both `NamedSpaceModifier`s.
  - On 16+, the first unary node is `onGeometryChange` in `ContentSizeMeasure`. SwiftUI wraps the list there in its default implicit
    VStack. This is inferred: the overlay in front of it is per element, while the size it measures is the union.
  - On 15, the first unary node is the fallback layout host's `Color.clear.overlay { content.fixedSize }`. SwiftUI makes the
    multi-view content of an overlay an implicit centred ZStack.
- This corrects the open item in M6b-s1. The elements overlap only on the 15 path, and the container (TransformHost and everything
  outside it) is never instantiated per element. What is per element on every path is the overlay host.
- A finding outside this item's scope: SwiftUI centres content that is narrower than the viewport on the cross axis (A at x = 40).
  ZTron draws it at x = 0, for every content shape. Native 17.5 also centres in the two-axis case, while 27.0 does not (Q3).

## 2. Proposal (D42): one implicit VStack, always, at the head of the chain

```swift
// ScrollContainer.body: the only change
return VStack { content }   // implicit stack (D42): SwiftUI ScrollView's, every axis set; one unary content node for the chain
    .overlay(alignment: .topLeading) { ContentOverlayHost(state: state, decls: …) }
    .environment(\.ztronTargetRegistry, state.targets)        // … the rest unchanged
```

- **VStack for every axis set**, with the defaults `alignment: .center, spacing: nil`: that is the measured native behaviour. SwiftUI
  stacks vertically in a `.horizontal` scroll view too, with adaptive spacing. No per-axis HStack or ZStack, for three reasons:
  - native doesn't use one;
  - a stack type that depends on the axes needs an `if` around the content (15) or `AnyLayout` (16+) to survive an axis flip, which
    native survives because its type is fixed;
  - S4.2 forbids conditionals around the content.
- **Always applied**, single-view content included:
  - (a) a one-child VStack is layout-neutral. Measured: 8 single-view shapes × {none, VStack, HStack, ZStack} × 2 paths × 2 runtimes
    gave identical content sizes. The shapes: a flexible `Color` under a nil proposal, a fixed height, a fixed width on `.horizontal`,
    `maxHeight: .infinity`, wrapping `Text`, `GeometryReader`, `LazyVStack`, and a two-axis rect.
  - (b) "only for several views" cannot be decided on 15–17 without `_VariadicView`, an underscored API excluded by S16 and
    CLAUDE.md. On 18+, `Group(subviews:)` would need a conditional that changes the content's identity whenever an `if` sibling
    appears or disappears (1 ↔ 2 children).
  - (c) on 16+ the same VStack already exists one modifier later, so frames there do not move.
- **In `ScrollContainer`, not in `ZTronScrollView.init`:** the public `ZTronScrollView<Content>` keeps the caller's type, and both
  inits go through one place. The spec's pipeline becomes: content → **implicit VStack** → overlay host → size measurement → content
  spaces → layout host → TransformHost (M2 §4, S5 tree comment).
- Rejected:
  - Making `ScrollContentLayout` stack its subviews. It exists on 16+ only, and the overlay and the 15 measurement run before it and
    would stay per element.
  - Documenting "use a single root". The result is silently wrong on 15, and native accepts lists.

## 3. Identity, `@State` and the S4 render contract

- **Structure (S4.2, M2 R6).** `VStack<Content>` is an unconditional, fixed type: no `AnyView`, no `if`, no `.id`. It does not
  depend on the axes, the OS path or any runtime value. The content gains one structural level once, at compile time; nothing changes
  it at runtime. An axis flip changes no type: content `@State` survives it today (measured), and the VStack keeps it that way.
- **Bodies.** A VStack is a primitive with no body of its own. Its children's bodies run only when their own inputs change: a
  sibling resize is a stack layout pass, not a body of the other children. Nothing new reads hot values, and the container body reads
  none (S4.3).
- **Motion (S4.1).** Offset and zoom stay render-time transforms in `TransformHost`, outside the stack. The stack's proposal does
  not change while scrolling, zooming, refreshing or collapsing a header, so the stack is not even re-laid out.
- **Measured** with the stack written out in the content (`wrappedMultiViewKeepsTheRenderContract`: both paths, both runtimes):
  - 0 content bodies over 10 scroll/zoom frames, and 0 bodies of the stateful child when its sibling resizes;
  - 1 `@State` id and 1 `onAppear`;
  - content size 1108 → 1208, so a sibling's resize now reaches the content size on 15 as well;
  - the M6b host: one instance, laid out over the union (`contentOverlay.host.body` 1 instead of 2; overlay 120 × 800 at (0, 0)).

## 4. Tests that gate it (17.5 + 27.0, `OSPath.allCases`)

- **LayoutHostTests**, all 10, unchanged. Their content is single-view, so they are the neutrality proof in the library's own terms:
  - a nil proposal on the scroll axes and the viewport length on the cross axis;
  - sizes measured unscaled, and nested measurements isolated;
  - no content body and one `@State` through motion;
  - presentation writes don't wake the host, and content-space frames are stable;
  - clock pauses, and `withAnimation` settles.
- **ParentReevaluationTests.siblingResizeKeepsContentIdentity**, unchanged. Its content **is** `{ StatefulContent; sibling }`. Today
  on 15 the sibling's resize does not even reach the measured size; afterwards it is a real content-size change on both paths. Add
  two expectations: `counts.bodies` unchanged by the resize, and `contentSize.height` grows by 100.
- **ContentOverlayTests**, the hosted ones unchanged (single-root content: formula, reflow without bodies, no body during motion or
  refresh, identity). Add `multiViewContentHasOneOverlayHost`: `{ A; B }` with `.fillMaxSize` gives one host and a frame equal to the
  union.
- **MultiViewContentTests** becomes the parity gate:
  - for each axis set and path, ZTron's B−A relation equals native's;
  - content size = union on both paths, and content-space frames are stacked;
  - `ForEach` rows are stacked, and the root is a single view.
- Then the full unit suite (milestone end), and `ProofUITests` + `ContentOverlayUITests` as a single-root smoke test.

## 5. Migration risks for existing callers

1. **iOS 15 with multi-view content.** Also the forced DEBUG lane on 16+. The layout goes from overlapping (centred ZStack) to
   stacked. The content size, scroll range, initial and size-change anchors, `ztronScrollID` frames, `proxy.scrollTo` and visibility
   callbacks all change, and become correct. A caller who relied on the overlap must write `ZStack`.
2. **16+ with multi-view content and content-integral overlays.** N overlays, each anchored on its own element, become one overlay
   anchored on the union. Twins behave the same way. Frames of the content itself do not move on 16+.
3. **Spacing** is adaptive system spacing: 8 pt between these `Color`s, and it depends on the views. Callers who want none write
   `VStack(spacing: 0)`, exactly as with native.
4. **A horizontal scroll view with `{ A; B }` stacks vertically** (native parity). Callers who expected a row need an explicit
   `HStack`, as they do natively.
5. **A top-level `ForEach` over large data stays eager**: it already is on 16+, and so is native's implicit VStack. Virtualization is
   M9's `ZTronLazyVStack`. M9 must read the lazy stack's own frame in the content space rather than assume it sits at the origin
   (`{ Header(); ZTronLazyVStack { … } }`).
6. **One more layout node per scroll view.** It has no body and costs one stack pass per content layout, never during motion
   (measured: `transformHost.body` and `clock.tick` unchanged between the wrapped and unwrapped rigs).
7. **This repo.** A scan of Sources, Tests and Demo found one multi-view caller: `ParentReevaluationTests`. The demo and UI tests
   use single roots.

## 6. Plan

One builder session, about 0.5–1 % of the budget:
- `ScrollContainer.body`: one line plus a comment, and the pipeline comment above it.
- The test additions in §4: touched suites on 17.5 + 27.0, both paths, then the full unit suite.

Clerk:
- SPEC S8 "Creation" row: the implicit VStack.
- A parity-matrix row.
- Correct the M6b-s1 open item and the overlay wording in M6b §1 (per element today, one host afterwards).
- Record D42 in Orchestration.

Order: before M9, so `ZTronLazyVStack` is designed against a stacked content root.

## 7. Open questions for the user

- **Q1 · Axis.** Strict parity, i.e. a VStack for `.horizontal` too, as measured natively? Or an HStack for horizontal? The HStack
  is more intuitive, but it breaks parity and needs `AnyLayout` on 16+ and an identity reset on an axis flip on 15. *Recommended:
  strict parity.*
- **Q2 · Scope.** Always applied, or only when the content has several views? The second cannot be detected on 15–17 within S16.
  *Recommended: always.*
- **Q3 · Cross-axis centring.** SwiftUI centres narrower content and ZTron draws it at the leading edge, for every content shape.
  This interacts with zoom padding and `defaultScrollAnchor(for: .alignment)`. Native also differs between 17.5 and 27.0 in the
  two-axis case. *Recommended: its own parity item, not part of D42.*
- **Q4 · Compatibility.** Ship as a behaviour change for iOS 15 multi-view callers, with no opt-out switch? *Recommended: yes, with
  a release note.*
