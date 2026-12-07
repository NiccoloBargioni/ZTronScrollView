# M8-1 findings (2026-10-20, Sonnet 5.5 builder) — for the orchestrator and the M6 s3 / M8-2 owners

## 1. (FIXED by its owner in 17fc47a while I was verifying; kept as a rule of thumb) At HEAD 8ad77c2 (M6 s3) the whole `ZTronScrollViewTests` bundle crashed on iOS 17.5 at bootstrap
- Symptom: `xcodebuild test` on iOS 17.5 prints `xctest (...) encountered an error (Early unexpected exit, operation never finished bootstrapping ... crashed while
  preparing to run tests: xctest at static xctest.main())` and then waits 600 s for diagnostics ("Failure collecting diagnostics from simulator: Timed out after 600.0
  seconds"). Not a test failure: no test starts. Reproduced twice (10:44 and 11:01) at 8ad77c2 + M8-1; the same tree minus M6 s3 (e650494 + M8-1) ran 453/453 on 17.5.
- Crash report (`~/Library/Logs/DiagnosticReports/xctest-2026-10-20-110100.ips`): EXC_BAD_ACCESS at 0x0 in
  `type metadata completion function for NativePositionBridge.Cache` ← `swift_getSingletonMetadata` ← `realizeClassMaybeSwiftMaybeRelock` ← `objc_copyClassList` ←
  `+[XCTestCase allSubclasses]` (XCTest realizes EVERY class in the bundle, so a class whose layout needs a type that does not exist on the running OS dies there).
- Cause: `Sources/ZTronScrollView/Position/ScrollPositionModifiers.swift` — `@available(iOS 18, *) private struct NativePositionBridge` has a nested `final class Cache`
  with the stored property `var native = ScrollPosition()` (`ScrollPosition` is iOS 18). On 17.5 the class metadata needs `ScrollPosition`'s metadata (null) → segfault.
- Verified workaround (worktree only, NOT committed by me; M6 s3 owns the file): keep the iOS 18 type out of the class layout, e.g. `var native: Any = ScrollPosition()` and
  `return (cache.native as? ScrollPosition) ?? ScrollPosition()` in the binding getter (or make `Cache` generic-free and hold the value in a `@State` struct). The same trap
  applies to any class with a stored property of a newer-OS type (check `Position/`, `Observation/`, `Targets/NativeBridges.swift` for others).
- App impact: classes are realized lazily in an app, so only a class-list enumeration (XCTest, some debuggers) trips it; the unit bundle on iOS 17.5 (and 15/16 on the
  user's machines) is blocked until it is fixed. M6 s3 only ran its suites on 27.0.

## 2. `showsIndicators:` vs `scrollIndicators(_:)` (design M8 §2 / §10 had it backwards) — measured
Hosted native `ScrollView` + `UIScrollView.showsVerticalScrollIndicator`, identical on iOS 17.5 and 27.0:
`showsIndicators: false` alone → hidden; + `.scrollIndicators(.visible)` (on the view OR on a parent) → VISIBLE; + `.automatic` → hidden; true + `.hidden` / `.never` → hidden;
per axis: `.visible` on the horizontal axis with `showsIndicators: false` → horizontal visible, vertical hidden. So the flag only decides what `.automatic` means.
Kept as a test: `NativeIndicatorFixtureTests`; design addendum in `docs/design/M8-chrome.md`.

## 3. Facts the M8 slice can rely on (all tested)
- Overlay placement: `.overlay(...)` right after the named viewport space and BEFORE `.ignoresSafeArea(.all, edges:)` is laid out at exactly the viewport size
  (`theOverlayIsLaidOutAtTheViewportSize`, adjustment `.never` / `.automatic` / `.always`); after `.ignoresSafeArea` it would be the safe-area-respecting frame.
  The named space `ztronScroll.viewport` is NOT visible from inside that overlay (it is declared on the sibling subtree) — chrome leaves use `ScrollMetrics`.
- `ChromeLeaf` with `channels: []` never wakes; a leaf on `.phase` does not wake per frame; one leaf body per distinct sample on its channels (17.5 + 27.0, both OS paths).
- SDK (iOS 27 interface): `scrollIndicators(_:axes:)`, `horizontal/verticalScrollIndicatorVisibility` 16.0; `ScrollIndicatorVisibility: Equatable` 16.4; `scrollIndicatorsFlash` 17.0.
- Test window facts: the 200 × 200 hosting window has bars: viewport 200 × 141 on 17.5 (sizes differ per device) — write hosted geometry tests against `state.peek.metrics`,
  never against literal sizes (my first zoom test assumed 200 and clamped to the 36 pt minimum).

## 4. Process notes
- The shared checkout had in-flight hunks from M7 s1 and M6 s3 in `ZTronScrollView.swift` / `ZTronScrollState.swift` the whole time; HEAD moved three times during this task
  (89bbe55 → e650494 → 8ad77c2). I developed in a clean worktree (`git worktree add --detach`), re-applied my 3-file patch after each move (`git apply` was clean each time) and
  staged only my hunks in main with `git apply --cached`.
- Simulator contention: at most two of the three iOS 27.0/17.5 devices were free; a second 27.0 device (iPhone 17, C937B8D9-…) worked for verification without touching the others.

## 5. Final verification
Committed tree 5b9a6f7 (17fc47a + M8-1): `ZTronScrollViewTests` 477/477 on iOS 27.0 (iPhone 17) and on iOS 17.5; the six new suites 79 tests; ZoomUITests 7/7 on 27.0 (iPhone 17, at e650494 + M8-1).
