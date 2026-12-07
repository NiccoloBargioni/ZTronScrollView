# USER-s6 findings (refresh indicator retracts with the content) · 2026-10-21 · commit 7190525 on main

Full handoff: `docs/progress/USER-s6.md`; decision: Orchestration D39 (D34 / D37 live on the DBG-s5 branch, D36 SHEET, D38 DBG-s6).

Worth knowing for any session that makes chrome follow content:
- A SwiftUI-animated state change that goes through the inset-only rule (the refresh `clearHold` with the default `resetAnimation: .swiftUI(.easeOut(0.3))`) does NOT move `ZTronScrollState.presentationOffset` frame by frame: `writeBoth` jumps target AND presentation to the end in the call, while SwiftUI draws the content back over ~0.3 s starting 60–100 ms later, with `isClockRunning == false` and no `onFlush`. Measured on 27.0 (fast pull, `refresh.trace` probe): `pres=-0` at +0 ms, `drawn` (`state.probe.pending`, the content effect's last drawn offset) -60 until +50 ms, -49.3 at +100, -22.6 at +200, -0 at +400, 61 coordinator samples before and after (none during).
- Fix pattern used: apply the effects inside the same `withAnimation(resetAnimation)`, draw the chrome through a `ViewModifier & Animatable` whose scalar is `animatableData` (Swift 6.4 needs `nonisolated struct` + `@MainActor func body`), and let the engine read `max(state pull, last drawn pull)` on its own 30 Hz `DispatchQueue.main.asyncAfter` beat while the clock is idle.
- Unit tests: a synchronous `pump()` never runs `DispatchQueue.main.asyncAfter` (nor Tasks); the hosted test for the beat is `async` and waits with `Task.sleep`. Hosted unit tests do render and animate (the DEBUG `RefreshTrace` shows ~25 frames 60 → 0 on both OS paths), so they can assert drawn frames without a UI run.
- The test window in a hosted unit test has its own safe area (62 pt on the iPhone 18 Pro clone): rest is `-adjustedContentInset.top`, not 0.
- Simulators: the 27.0 iPhone 18 Pro and the 17.5 iPhone 15 Pro `simctl clone` both worked at 11:00 (sources shut down); clones deleted afterwards.
