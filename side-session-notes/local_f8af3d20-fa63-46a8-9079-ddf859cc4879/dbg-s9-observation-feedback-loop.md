# DBG-s9 — "Observation tracking feedback loop detected" (Open item 7) · 2026-10-25

Branch `claude/sleepy-wilson-47ba53`, commit 4b0d3c8 (not merged). Handoff: `docs/progress/DBG-s9.md`.

- Cause: test environment, not the library. iOS 26+ UIKit counts Observation-tracking invalidations per object address
  (threshold 40) and clears them through `UIApp`, which is nil in the package `xctest` process → counts never clear.
  Native SwiftUI `ScrollView` windows (scroll-pocket collector registration: 2 counted on the window, 1 on the scroll
  view) at a recycled address push it past 40; then every window at that address warns once (203 in the 27.0 run at 80e2e08).
- Fix: `ScrollViewWindows` (Tests/…/Support/Unhost.swift) keeps scroll-view windows + scroll views allocated, retired
  (hidden, content dropped) by `unhost` or the next test's `host()`; iOS 26+ only.
- Guard (D52): `scripts/run-filtered.sh` exits 1 with an `error:` line when the full log contains the warning. Any session
  whose new test hosts a native scroll view outside `host()` and never unhosts it will see that error: call
  `ScrollViewWindows.keepIfScrolling(window)`.
- Unit 676/676, 0 warnings on 27.0 ×2 and 17.5.
