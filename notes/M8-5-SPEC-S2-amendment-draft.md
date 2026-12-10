# DRAFT: SPEC S2 amendment for the M8-5 scroll-pocket mirror (D98). Not applied; needs the user's approval.

Source: user's reply 2026-11-09 "Approva (c) UIKit", relayed by the orchestrator. D-number D98 checked against main and
`git log --all` (highest elsewhere: D96 on this branch; D97 = this branch's edge-effect decision).

## Text to append under SPEC S2 "Not allowed", after the 2026-11-08 amendment

  - **Amendment 2026-11-09 (user, D98) — the iOS 26+ scroll-pocket mirror.** One more library exception: UIKit may be used
    **only on iOS 26+** and **only to let UIKit draw its scroll edge effect** (the "scroll pocket") over a `ZTronScrollView`'s
    viewport. The effect is drawn with a private UIKit filter, so pure SwiftUI cannot draw the same pixels. A native SwiftUI
    `ScrollView` used as a mirror drew it exactly, but the native `onScrollGeometryChange` / `onScrollPhaseChange` written above
    the container observed that mirror (measured, 27.0, M8-s5). Rules:
    - The code lives **only** in `Sources/ZTronScrollView/Chrome/UIKit/EdgePocketMirror.swift`, wrapped in
      `#if canImport(UIKit) && os(iOS)`, with every type `@available(iOS 26, *)`. It is built only when an edge of a scrolling
      axis is not hidden (`scrollEdgeEffectHidden`). Below iOS 26 no UIKit object is created, and the explicit-style emulation
      stays pure SwiftUI.
    - Allowed there: one `UIScrollView` subclass with no behaviour of its own; one plain `UIView` that holds it; and the
      `UIViewRepresentable` that puts them in the viewport overlay. The scroll view is empty, `isScrollEnabled = false`,
      `isUserInteractionEnabled = false`, takes no hit-test, is hidden from accessibility and has no delegate. The library
      sets only public properties (`contentInset`, `contentSize`, `contentOffset`, the scroll indicators, `scrollsToTop`,
      `top/left/bottom/rightEdgeEffect.style` / `.isHidden`) and reads only `safeAreaInsets` / `adjustedContentInset` of its
      own views and `window.safeAreaInsets`. Still forbidden: `UIHostingController`, introspection,
      superview / class walks, reflection, private API.
    - It never scrolls, renders, lays out or recognizes anything for the container. It follows our offset only near each
      edge (capped at (inset − window safe area) + 2 pt) and is written only when that capped distance changes; it is fed by
      the state's observer hub, outside SwiftUI's update cycle. Its per-step share is measured (`EdgeEffectCostTests`).
    - Same coverage and scope gates as `Gesture/UIKit/` (S14 §5). `scripts/check-uikit-scope.sh` allows the directory, plus
      `UIScrollView` in that one file. `scripts/coverage-uikit.sh` covers it at 100 % lines over the lane union.

## The CLAUDE.md non-negotiable, replacement sentence

Current: "No UIKit/AppKit, *Representable, CADisplayLink, reflection or private API; UIKit appears only in the MC spike app."
Proposed: "No UIKit/AppKit, *Representable, CADisplayLink, reflection or private API outside the SPEC S2 amendments (the
iOS 15–16 touch observer and picker probe in `Gesture/UIKit/`, D31 / D88; the D60 UIKit pan; the iOS 26+ scroll-pocket mirror in
`Chrome/UIKit/`, D98), each at 100 % coverage; otherwise UIKit appears only in the MC spike app."

## D98 entry (Orchestration.md, to add with the commit; marked "awaiting SPEC approval")

- D98 (M8-s5, 2026-11-09, user) SPEC S2 exception for the iOS 26+ scroll-pocket mirror: option (c) of M8-5. It is an empty,
  disabled `UIScrollView` in `Chrome/UIKit/EdgePocketMirror.swift`, kept at our clamped edge distances so UIKit draws its own
  pocket. Rejected: (a) a SwiftUI `ScrollView` mirror, which native scroll observers above our view saw, failing 7 tests;
  (b) material emulation, which is not UIKit's look; (d) (a) with only our own twins fixed. 100 % coverage (92/92 lines, 27.0 + 26.5 union); scope gate widened.
  SPEC / CLAUDE.md text: the draft in the notes folder, applied after the user approves it.
