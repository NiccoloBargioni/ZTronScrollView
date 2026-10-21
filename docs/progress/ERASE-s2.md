# ERASE-s2 handoff · 2026-10-21 · Opus 5.5 side session (builder, Orchestration open item 11)
Status: done. A custom refresh indicator that holds the binding (`{ MyLoader($0) }`) no longer runs its body on a parent evaluation
that leaves the refresh state unchanged (D43). The binding cases assert `== 0` on 27.0 and 17.5, both OS paths.
Measured (private devices, `ErasedUserViewTests` + scratch probes; counts = holder body runs on parent evaluations):
- The gap was intermittent, not "once per evaluation". With D42's binding (object + key path, new on every evaluation) the old test
  re-ran in a single-iteration run (4/4 binding cases) and in repetitions 1-2 of 5 of one case, then 0 in 15+ later iterations. It was
  first-use: a view type is new to SwiftUI once per test process. Tagging runs by host ruled out a late body from a previous case.
- One view type per case (`BindingIndicator<Tag>`, label changed right after the indicator's first frame): D42's binding re-ran on 27.0
  preferred 10/12, forced 2/12, 17.5 preferred 1/6 (ERASE-s1's "0 on 17.5" was luck).
- Fix A/B, `ErasedUserViewTests` per fresh test process on 27.0:
  - cached binding, padded `ZTronRefreshState` (18 bytes, 6 of padding): 11 of 14 red. The rate swung with unrelated rebuilds
    (3 of 4 green before a comment edit, 0 of 6 after).
  - old binding, padding-free state: 3 of 3 red.
  - cached binding + padding-free state (shipped): 23 of 24 green on 27.0, 8 of 8 on 17.5. The one red was a single run in
    `aLeafReevaluation…` (preferred twinBinding) during a 117 s run at load 925. The user's closure was not called, so no new view value
    was involved. It never showed in 30+ other processes.
- Rejected variants: a cached key path (ERASE-s1's try; still a new location); a binding on a weak `ObservableObject` proxy (the same as
  the cache once cached, plus a class); a binding cached forever (the holder never re-ran on a real state change).
- Inference, not proven: SwiftUI compares a view type it has only just met byte for byte, padding included, until its comparison layout
  is ready. Under that comparison a new location always differs, and a field-by-field copy leaves the padding bytes undefined.
Changed:
- `Refresh/RefreshCoordinator.swift`: `indicatorBinding(_:)` returns the cached `Binding` while `self[indicatorState: edge]` equals the
  state it was made at, else a new `Binding(get:set:)`. The closures hold the coordinator weakly. Write semantics unchanged: `.refreshing` /
  `.notRefreshing` begin / end, other fields read-only. `indicatorBindings` is dropped per edge in `remove`.
- `Refresh/RefreshTypes.swift`: `ZTronRefreshState` stores `dragPosition` first (12 bytes, no inner padding); init and API unchanged.
- `Tests/ZTronScrollViewTests/ErasedUserViewTests.swift`: `aParentReevaluationDoesNotRunTheCustomIndicatorBody` runs 3 evaluations and
  asserts `== 0` for every kind (the `<= 1` bound and `holdsBinding` are gone). New `aParentReevaluationDoesNotRunAFirstSeenBindingHolder`
  (2 paths × member/twin, one view type per case via `FirstSeenParent<Tag>`) is red on D42's code. 4 tests / 32 cases.
- `Refresh/RefreshAPI.swift` doc (the `$0.wrappedValue` workaround is gone), SPEC S4 reader row, Orchestration (State row, open 11
  resolved, D43, log), STATE row.
Decisions: D43 (Orchestration). `Binding(get:set:)` cached rather than an object + key path binding on a proxy: once cached they behave
the same, and this needs no extra class and makes no retain cycle.
Open:
- A user's own indicator with padding in its fields (e.g. a `Bool` before a `CGFloat`) can still re-run while its type is new to SwiftUI.
  That is SwiftUI's comparison, not the library's.
- The leaf-test blip above: watch for it under load; if it recurs, record the counters (`refresh.leaf`, `chromeLeaf.body`) for that case.
- Library rule for later sites (M8b-3 header subviews, M8-4): any value the library hands a user view should be the identical value
  while unchanged, and a padding-free type where the library defines it (D42, D43).
- iOS 15/16 unmeasured (no runtime on macOS 27).
Next: 1. Merge `claude/wonderful-clarke-c88ce4` (ERASE-s1 215c62b + this) into main. 2. Full unit suite at the next milestone.
Tests (private devices from `xcrun simctl create`: iPhone 18 Pro 27.0 ×2, iPhone 15 Pro 17.5; own `-derivedDataPath`):
- `scripts/test.sh -only-testing:` ErasedUserViewTests, ContentOverlayTests, RefreshAPITests, RefreshHoldTests, RefreshIndicatorTests,
  RefreshEngineTests, RefreshResolverTests, RefreshRetractTests, RefreshLiftTests, RefreshSlowPullTests, ReachEdgeTests →
  27.0 129/129, 17.5 129/129 (xcresult totals match, 0 skipped).
- ErasedUserViewTests alone on the final build: 27.0 4/4 and 17.5 3/3 fresh processes (5/5 and 4/4 one comment edit earlier).
  Host load 15–1000 (other sessions).
Usage: not measured.
