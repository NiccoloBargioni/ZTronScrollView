---
name: swiftui-animated-reset-presentation-jump
description: "A SwiftUI-animated state change (the refresh hold clear, inset-only rule) jumps ZTronScrollState's presentation offset to the end at once; chrome cannot follow it by sampling, it needs an Animatable modifier in the same transaction and state.probe for the drawn offset"
metadata:
  type: project
---

`ZTronScrollState.writeBoth` sets target AND presentation in one call, so a `withAnimation { ... }` that goes through the inset-only rule (refresh `clearHold` with `resetAnimation: .swiftUI`, the default) makes `presentationOffset` jump to rest while SwiftUI draws the content back over ~0.3 s, starting 60-100 ms later. No clock tick, no `didScroll` flush, no `onFlush` during it (measured on 27.0 in USER-s6: pres 0 at +0 ms, drawn -60 -> 0 over 0.3 s, 61 samples before and after). Only `scroll(to:)` transactions (`transactionToken`) publish the drawn frames through `probeTick`.

**Why:** a chrome leaf or an engine that reads `presentationOffset` sees the end state at once (the refresh indicator vanished mid-slide until D39).

**How to apply:** (1) to move chrome WITH such a change, apply the effects inside the same `withAnimation` and draw through a `ViewModifier & Animatable` whose scalar is `animatableData` (Swift 6.4: `nonisolated struct` + `@MainActor func body`, else "conformance crosses into main actor-isolated code"); (2) to know where the content is DRAWN, read `state.probe.pending` (the content effect's last drawn offset/zoom, lock-protected, one frame behind) and sample it on your own timer, since the clock is idle. Related: [[shared-checkout-verify-in-worktree]] for testing it from `async` hosted tests.
