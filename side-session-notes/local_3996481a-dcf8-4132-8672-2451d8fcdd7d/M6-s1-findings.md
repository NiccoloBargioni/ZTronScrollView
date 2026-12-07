# M6 · session 1 · findings (builder, 2026-10-19/20)

Measured on this Mac (Xcode 27.0, iOS 27.0 / 17.5 simulators). Details and decisions: `docs/progress/M6-s1.md`.

## 1. SwiftUI's `ScrollTarget` space (iOS 27.0, hosted native `ScrollView` driven through the `UIScrollView` delegate)
- `ScrollTarget` and `ScrollTargetBehaviorContext` have NO public initializer: the only way to get one is to let SwiftUI call
  a behavior. `NativeBridgeTests` does that by calling `scrollViewWillBeginDragging` / `scrollViewWillEndDragging` on the hosted
  `UIScrollView.delegate` (public UIKit API). Writing back works in place (`ZTronScrollTarget.write(to:)`).
- Native target rect is in CONTENT coordinates: `rect.origin.y == contentOffset.y + adjustedContentInset.top` (a view at rest
  reports 0 under a 62 pt top inset); `rect.size == containerSize == bounds − adjusted insets` (the UNOBSCURED size).
  Native `.paging` pages are that unobscured size (a proposed 130 became 76 in the test: 130 + 62 = 192 rounds to the page at 138, minus the 62 pt inset).
- Our pipeline (design M6 §4, kept in session 1): `rect.origin == contentOffset`, `rect.size == containerSize == viewport`
  (full). With zero insets they coincide; with insets a behavior written for the native convention sees values shifted by the
  inset and a different container length. DECISION NEEDED before session 2 (ViewAligned): adopt the native convention in
  `ReleasePipeline.decideTarget` (origin += insets.start, container = unobscured, landing −= insets.start; one place), keeping
  `.paging`'s legacy numbers by converting inside it, or keep ours and document the gap.
- The native context's `velocity` is 0 when the release is injected through the delegate (SwiftUI reads its own pan
  recognizer, not the delegate argument), so R4 (units pt/s vs pt/ms) is NOT answered; it needs a real pan (XCUITest or device).

## 2. iOS 27.0 + all fallbacks forced: a parent re-evaluation builds a SECOND copy of the scroll view's content
- Probe (not in the repo): a parent view toggles the height of a sibling inside `ZTronScrollView { StatefulContent; Color }`;
  `StatefulContent` counts `@State` UUIDs and `onAppear`s. Under `OSPath.forcedFallback` on 27.0: `ids.count == 2`, `appears`
  grows; on 17.5 (both paths) and on 27.0 preferred: 1 and unchanged.
- Present at 39f09c8 (before N-a) and at 3e8ae26, so neither M6 nor N-a causes it. Real iOS 15/16 behavior is unverified (no
  runtime on this host). It is a test configuration on 27.0 only for now (forced fallbacks), but it is also the only
  fallback path that is ever exercised, so worth one debugging session: suspects are the fallback layout host
  (`Color.clear.overlay { content.fixedSize }`), `ContentSizeMeasure`/`ViewportObserver` preference pairs, the named space.
- Effect on M6: a registry fed by `onPreferenceChange` sees the discarded copy register, then disappear. The registry therefore
  keeps one report per live reporter (newest active wins, falls back to the older copy when the newest goes).

## 3. SwiftUI delivers `onAppear` of siblings in REVERSE tree order (27.0, VStack of two `ZTronScrollView`s)
- The design's "first scroll view in appear order wins" therefore means "the one that appeared first", which here is the lower
  one. `ProxyScope.members` keeps appear order; a stable tree order would need each container to report its frame in a
  reader-level space. Not done (open item).

## 4. `EnvironmentValues` is a persistent list
- `var copy = env; copy.key = nil` does NOT release what `env` held for that key (the old node stays reachable), so a
  "detached" copy still retains the state. The captured environment is therefore owned by the capture leaf (`@State` box) and
  the state references it weakly. A raw strong copy in the state is a retain cycle (checked with a negative control).
