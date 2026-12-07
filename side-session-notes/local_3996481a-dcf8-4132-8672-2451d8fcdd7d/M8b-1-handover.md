# M8b-1 · refresh engine · hand-over for M8b-2 (Sonnet 5.5 builder, 2026-10-20)
Committed on main: bd49cc2 (code + tests + docs), 8b20900 (handoff test results). Full handoff: `docs/progress/M8b-s1.md`.

What exists (internal unless stated): `Refresh/{RefreshTypes (public),RefreshEngine,RefreshCoordinator,ReachEdgeWatcher}.swift`;
`ZTronScrollState`: public `beginRefreshing(edge:)` / `endRefreshing(edge:)`, `ScrollMetrics.refreshHold` folded into `adjustedContentInset`,
`setRefreshHold(_:followsOffset:)`, `onFlush`, `add/removeReachEdgeWatcher`; `PanCoordinator.refresh` (nil = nothing changes).

What M8b-2 still has to do (nothing of this is wired; a `ZTronScrollView` behaves as before):
- container: `@StateObject RefreshCoordinator(state:)`, `panCoordinator.refresh = it`, `setSpecs(resolved)` from the cold body (`RefresherSpec(style:overlay:configuration:action:indicator:)`),
  `cancelAll()` in `onDisappear`, `announce` closure, `.sensoryFeedback(trigger: triggerSerial)` on the indicator leaf (17+).
- indicators observe `RefreshCoordinator` (`objectWillChange` fires before every `states[edge]` change; `modeAnimated` is written inside `withAnimation`);
  indicator placement reads `state.adjustedContentInset` / `refreshHoldInset` (the hold is already in the inset; `RefreshMath.pull` is measured against the bounds WITHOUT it).
- public API: completion overloads wrap `RefresherSpec.awaiting { done in … }` (DoneToken, any thread, first call wins); accessibility action → `coordinator.begin(edge, runAction: true)`.
- `onZTronScrollReachEdge`: a leaf that creates a `ReachEdgeWatcher(edge:threshold:perform:)`, `state.addReachEdgeWatcher` on appear, `removeReachEdgeWatcher` on disappear, updates `threshold` / `perform` in place.
- tests that need the action `Task` to run must be `async` and suspend (`await Task.yield()` ×N, see `RefreshRig.pumpTasks`): `pump()` cannot run Swift tasks (the test itself is a main-queue job).

Gotchas found: (1) other sessions edit the shared checkout while you build, so a full unit run there can fail in files that are not yours — verify in a clean `git worktree add --detach <scratch>/wt HEAD` + your patch;
(2) to commit only your hunks of a file others also changed, filter `git diff -U0` hunks and renumber the new-side starts before `git apply --cached --unidiff-zero` (git places zero-context hunks by the new-side number);
(3) `#expect(cgfloat == 2200 + 104)` compares against an Int literal sum and fails: write `let end: CGFloat = 2200 + 104`.
