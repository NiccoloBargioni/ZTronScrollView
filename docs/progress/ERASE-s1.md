# ERASE-s1 handoff · 2026-10-21 · Opus 5.5 side session (builder, from M6b-s1's open finding)
Status: done. Every user view the library stores in an `AnyView` is audited, tested over both OS paths, and fixed where it re-ran (D42).
Audit (`grep -rn AnyView Sources/`): two sites. (1) Content-integral overlay (`ContentOverlayDecl.view`): already cached in M6b,
covered by `ContentOverlayTests.parentReevaluationDoesNotRunInputFreeOverlayBodies` (input-free + `Equatable`, member + twin).
(2) Custom refresh indicator (`RefresherSpec.indicator`, from `refresher(refreshView:)` ×2 and `ztronRefresher(refreshView:)` ×2).
Measured before the fix (`ErasedUserViewTests`, 17.5 + 27.0, both paths):
- input-free view: 0 extra runs everywhere (SwiftUI's own diff of the same type).
- `Equatable` view holding a fresh reference: re-ran on every parent evaluation (both OS) and on every offset frame (17.5).
- view holding the binding (`{ MyLoader($0) }`): re-ran on every leaf frame (`Binding(get:set:)` is a new location each time).
- probe (scratch, not committed): on 27.0 preferred, views with `@State` or an object-backed `@Binding` built INSIDE the per-frame
  `ChromeLeaf` re-ran once per frame even when equal; `.constant` bindings and plain values did not.
Changed:
- `Sources/ZTronScrollView/Helpers/ErasedUserView.swift` (new): `ErasedUserView` (AnyView + `==` when `Equatable`),
  `ErasedViewEquality` (was `ContentOverlayEquality`), `ErasedViewCache` (was `ContentOverlayViewCache`, now keyed and shared).
- `ContentOverlay/ContentOverlayTypes.swift`, `ContentOverlayHost.swift`: use the shared types (`ErasedViewCache.stabilized(_:)`); same behaviour.
- `Refresh/RefreshCoordinator.swift`: `RefresherSpec.indicator` returns `ErasedUserView`; `indicatorViews` cache (key = edge, pruned in
  `setSpecs`); `subscript(indicatorState:)` (writes of `.refreshing` / `.notRefreshing` begin / end, as before) and `indicatorBinding(_:)`
  = `ObservedObject.Wrapper[dynamicMember:]` (object + key path location instead of closures).
- `Refresh/RefreshIndicators.swift`: `RefreshEdgeIndicator` builds the custom view once per evaluation (counter `refresh.indicator.body`)
  and the `ChromeLeaf` reuses that `AnyView` on every offset frame (counter `refresh.leaf`).
- `Refresh/RefreshAPI.swift`, `Modifiers/RefreshTwins.swift`: wrap with `ErasedUserView`; doc comment on the re-render rules.
- `Tests/ZTronScrollViewTests/ErasedUserViewTests.swift` (new): 3 tests, 28 cases (member / twin × plain / `Equatable` / binding × 2 paths).
- Docs: SPEC S4 reader row (custom refresh indicator), Orchestration State row + D42 + open item 11 + log, STATE row, this handoff.
Decisions: D42 (Orchestration). Build user views outside per-frame leaves and hand the leaf the same `AnyView`: that removes every
per-frame re-run whatever SwiftUI's diff does with dynamic properties. Test parent closures capture the parent's label without using it:
27.0 skips a child whose closures capture equal values, so capture-free closures never reach the indicator on 27.0.
Open:
- On 27.0's preferred path a binding holder still runs once per container evaluation (0 on 17.5 and 27.0 forced; never per frame). A key
  path cached per edge did not settle it (1 of 2 cases), reverted. The test bounds it (`<= 1`); workarounds on the API doc:
  `$0.wrappedValue` or an `Equatable` view. Orchestration open item 11.
- M8b-3 / M8-4 (header subviews reading collapse progress, sticky / parallax): never build a user view inside a per-frame leaf (D42).
- iOS 15/16 unmeasured (no runtime on macOS 27).
Next: 1. Apply D42 to the scaling header's user subviews when M8b-3 builds them. 2. If the 27.0 binding re-run matters to the user,
measure a `DynamicProperty`-free binding wrapper (e.g. pass a value + a write closure type). 3. Full unit suite at the next milestone.
Tests (private devices from `xcrun simctl create`, own `-derivedDataPath`, iPhone 18 Pro 27.0 + iPhone 15 Pro 17.5):
- `scripts/test.sh -only-testing:` ErasedUserViewTests, ContentOverlayTests, RefreshAPITests, RefreshHoldTests, RefreshIndicatorTests,
  RefreshEngineTests, RefreshResolverTests, RefreshRetractTests, RefreshLiftTests, RefreshSlowPullTests, ReachEdgeTests →
  27.0 128/128, 17.5 128/128 (xcresult totals match, 0 skipped), host load ~400–800.
- Before the fix: ErasedUserViewTests 27.0 12 issues, 17.5 16 issues (see Measured).
Usage: not measured.
