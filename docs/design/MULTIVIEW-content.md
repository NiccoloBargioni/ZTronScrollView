# MULTIVIEW · Content built from several views, and layout parity with SwiftUI's ScrollView (2026-10-21, Opus 5.5)

Scope: `ZTronScrollView { A; B }` (a tuple, a top-level `ForEach`, an `if` beside a view), and how big the scroll view is and where
small content sits. SPEC S4 (render contract), S5 (tree), S6 (defaults match SwiftUI's ScrollView), S8 "Creation", S16.
Builds on M2 §4 (layout host, R6) and M6b (content-integral overlay). Decisions: **D44** (implicit stack) and **D45**
(sizing and small-content placement). D42 and D43 were taken meanwhile by ERASE-s1/s2 on other branches (`git log --all`, 2026-10-21).

Status: **implemented** on branch `claude/unruffled-tesla-e0c4b5`. The user's direction (2026-10-21): fix the iOS 15 path to
behave exactly like SwiftUI's ScrollView, and settle the open questions by parity. §7 records how each was settled.

## 1. Measured before the change

Rig: 200 × 200 window; A = `Color` 120 × 300, B = `Color` 80 × 500; frame probes in `.global` and `"ztronScroll.content"`.
SwiftUI's `ScrollView` runs in the same rig. Runtimes 17.5, 18.0, 26.0, 26.5 and 27.0; `OSPath.preferred` and `.forcedFallback`
(the iOS 15 code). The 15.0 runtime is unavailable on macOS 27 (simctl: "not supported on hosts after macOS 14.99").

| | SwiftUI `ScrollView` (every runtime) | ZTron preferred (16+) | ZTron forced (iOS 15 path) |
|---|---|---|---|
| `{ A; B }` | **VStack**: B 8 pt below A, centres aligned, on `.vertical`, `.horizontal` and both axes | already a VStack (by accident, see below) | implicit **centred ZStack**: the views overlap |
| content size | — | 120 × 808 | 120 × 300 (one element only) |
| content-space frames | — | A (0, 0), B (20, 308) | both (0, 0): one content space per element |
| content-integral overlay host | — | one per element | one per element |
| container (viewport, transform, indicators, refresh, clock) | 1 | 1 | 1 |
| axis flip, content `@State` | kept | kept | kept |
| size on the axis it does not scroll | **the content's**, even past the proposal (v: 120 or 600 wide; h: 80 or 500 tall) | the proposal | the proposal |
| size on a scroll axis | the proposal | the proposal | the proposal |
| one-axis, small content | top / leading | top-leading | top-leading |
| two-axis, small content | **centred** on 17.5, 18.0, 26.0, 26.5; **top-leading** on 27.0 | top-leading | top-leading |
| empty content | the view stays, 0 wide (v) | the view stays | the view stays |

Why the 16+ path already stacked:
- A list stays a list through each modifier until the first unary one, and each of those modifiers applies once per element.
- On 16+, the first unary modifier is `onGeometryChange` (size measurement). SwiftUI wraps the list there in its default VStack.
- On 15, the first unary node is the fallback host's `Color.clear.overlay { … }`. SwiftUI makes multi-view overlay content an
  implicit centred ZStack, hence the overlap.
- The M6b overlay comes before both, so it was per element on every path.

## 2. D44: the implicit VStack

`ZTronScrollView.init` stores `ImplicitScrollStack(content: content())`, a tiny view whose body is `VStack { content }`, and
`ScrollContainer.body` starts its chain with it:
content (in the stack) → content overlays → size measurement → content spaces → layout host → TransformHost.
- **A VStack for every axis set**, with the defaults `alignment: .center, spacing: nil`. This is what SwiftUI measures: a
  `.horizontal` scroll view also stacks vertically, with adaptive spacing.
- **Always applied**, single-view content included. A one-child stack changes no size (8 shapes × 4 wrappers × 2 paths × 2
  runtimes), and SwiftUI also keeps its scroll view for empty content.
- **A wrapper view, built in the initializer.** Body counts on 17.5, measured as a stateful child whose sibling resizes, 4
  runs per variant:
  - built in `ScrollContainer.body`: the child's body re-ran on every resize;
  - stored as a bare `VStack`: 4 of 4 runs;
  - the wrapper: 1 of 4.

  `ScrollContainer.body` also re-runs on cold state changes (a content-size change) and hands its content on again. The wrapper
  is compared by its stored `content`, so SwiftUI keeps the child. For reference, SwiftUI's own `ScrollView` and a plain `VStack`
  in the same rig re-ran the child 1 of 4 on 27.0 (0 of 4 on 17.5): SwiftUI reports `@self changed` for a value whose fields are
  equal, at a low rate.
- Rejected:
  - A per-axis HStack or ZStack: not what SwiftUI does, and an axis-dependent type needs an `if` around the content (S4.2).
  - Applying the stack only to multi-view content: undecidable on 15–17 without `_VariadicView` (S16).

## 3. D45: size on the non-scrolling axis, and small-content placement

- **Sizing** (`ContentLayoutHost`, one frames composition on every OS path, no branch). The content gets `fixedSize` on the
  scroll axes, then a zero frame on those axes, then a flexible frame on them.
  - On a scroll axis the content takes its ideal size and overflows from the top-leading corner without counting, and the host
    takes the parent's proposal.
  - On an axis the view does not scroll, the content gets the proposal and the host takes the content's size, past the proposal
    when the content is bigger. This is SwiftUI's rule on every measured runtime.
  - The viewport is this frame, so the viewport, indicators, refresh and insets follow it.
  - **The 16+ `Layout` is removed.** To size itself from the content it had to call `subviews.first?.sizeThatFits`, and on 17.5
    that call re-ran content bodies on a sibling's resize: 2 of 4 runs, 0 of 4 with the call removed. The old `Layout` never
    measured its subview (it returned the proposal), and frames measure inside SwiftUI's own layout.
- **Placement** of content smaller than the viewport (`ZTronScrollState.nativeAlignment`):
  - zoom enabled: `.center` (SPEC S6);
  - an explicit `defaultScrollAnchor(_:for: .alignment)`: unchanged;
  - otherwise SwiftUI's default on the running OS: a two-axis view centres before iOS 27 and is top-leading from 27; a one-axis
    view is top-leading. It goes through the existing alignment padding, so it is a render-time transform, not layout.
  - The value depends on the running OS, not the code path, so the forced lane on 27.0 uses 27's default. For iOS 15–16 it
    assumes the 17.5–26.5 behaviour, which is not measured (§7).

## 4. Identity, `@State` and the S4 render contract

- **Structure.** `ImplicitScrollStack<Content>` is an unconditional, fixed type: no `AnyView`, no `if`, no `.id`. It never
  depends on the axes, the OS path or a runtime value. The layout host lost its branch, since it is the same frames on every path,
  so it is even more stable than R6 requires.
- **Bodies.** The wrapper's body, which is library code, runs when the caller's parent re-renders. The `VStack` is a primitive, and
  the caller's children run only when SwiftUI sees new inputs (§2 has the measured rates). Nothing new reads hot values.
- **Motion.** Offset, zoom and the alignment padding remain render-time transforms in `TransformHost`, outside the stack and the
  host. The proposal does not change during motion, so nothing is laid out again. `LayoutHostTests` and the multi-view suite
  assert 0 content bodies through motion.

## 5. Tests that gate it (`OSPath.allCases`)

- `ScrollLayoutParityTests` (new) is the SwiftUI parity gate. It runs 18 cases × {alone, in a VStack beside a flexible view}:
  - single content: narrow, wide, short and flexible, plus empty;
  - two-axis small content;
  - pairs on every axis set, a top-level `ForEach`, text pairs, and text beside a color.
  
  Each case hosts the same content in `ScrollView` and in `ZTronScrollView`. It asserts that the scroll view's size and each
  tagged view's frame relative to it agree within 0.5 pt. The comparison is relational, so the same test checks parity on an
  iOS 15 or 16 runtime (simctl: 15.0 needs macOS 14 or older; 15.5 and 16.0 run up to macOS 26).
- `MultiViewContentTests` (now assertions):
  - one content space, content size = the stack;
  - stacked `ForEach` rows;
  - one overlay host laid out over the whole content;
  - an empty content keeps the view;
  - `@State` survives an axis flip;
  - a one-child stack is layout-neutral;
  - no content body during motion or on a sibling's resize.
- `ParentReevaluationTests.siblingResizeKeepsContentIdentity`: adds the content-size growth (+100). The body count is asserted
  after the view settles, in `MultiViewContentTests`. Right after hosting, SwiftUI itself sometimes re-runs an unchanged child.
- Unchanged and green: `LayoutHostTests` (10) and `ContentOverlayTests`. The full unit suite and the demo UI smoke tests are listed
  in the handoff.

## 6. Migration risks for existing callers

1. **iOS 15 multi-view content.** It goes from overlapping to stacked. Content size, scroll range, anchors, `ztronScrollID` frames,
   `scrollTo` and visibility all change, and become correct. A caller who relied on the overlap writes `ZStack`.
2. **Multi-view content with content-integral overlays**, every OS: N overlays, each on its own element, become one overlay on the
   whole content.
3. **One-axis views hug the content on the other axis.**
   - A `.horizontal` carousel 120 pt tall no longer fills a 140 pt frame; it is 120 pt, centred by that frame, exactly as natively.
     The demo's horizontal refresh screen is the one in-repo case.
   - A vertical scroll view whose content is narrower or wider than the parent becomes that wide. Most content is flexible on the
     cross axis (rows, `maxWidth: .infinity`, text), so it sees no change.
   - Pinned axes with zoom on a one-axis view: the viewport is the content's width, so zoom bounds follow it.
4. **Two-axis views without zoom on iOS 15–26** now centre small content. On 27+ they stay top-leading.
5. **Spacing** is SwiftUI's adaptive spacing (8 pt between these colors). `VStack(spacing: 0)` gives none, as natively.
6. **A horizontal view with `{ A; B }` stacks vertically**, as SwiftUI's does. A row needs an explicit `HStack`.
7. **A top-level `ForEach` stays eager**, as SwiftUI's implicit VStack is. Virtualization is M9: `ZTronLazyVStack` must read its own
   frame in the content space rather than assume it sits at the origin.

## 7. Open questions, settled by parity (user, 2026-10-21)

- **Q1 · Axis.** A VStack on every axis set, as SwiftUI measures on 17.5–27.0.
- **Q2 · Scope.** Always applied, as SwiftUI's scroll view does: it keeps an empty content and treats one view like a one-child
  stack.
- **Q3 · Cross axis.** My first reading, that SwiftUI centres narrower content, was wrong. SwiftUI's scroll view takes the
  content's size on the axis it doesn't scroll, and its parent places it. D45 does the same, and also adopts SwiftUI's per-OS
  two-axis placement.
- **Q4 · Compatibility.** No opt-out switch; SwiftUI has none.
- **Still open:** the iOS 15.0, 15.5 and 16.0 runtimes are unmeasured. `ScrollLayoutParityTests` on those runtimes (15.0 needs
  macOS 14 or older; 15.5 and 16.0 run up to macOS 26) confirms or corrects the two-axis centring assumption below 17.5.
