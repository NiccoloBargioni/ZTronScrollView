---
name: uikit-observation-feedback-loop-in-xctest
description: "iOS 26+ \"Observation tracking feedback loop detected\" in package unit tests = UIKit counts never cleared (UIApp nil) + address reuse by native-ScrollView windows; knobs and how to read UIKit"
metadata:
  node_type: memory
  type: project
  originSessionId: f87e515c-4f5f-4106-9e66-4f6a57cdf3d0
  modified: 2026-10-25T14:56:52.786Z
---

In the package unit tests (`xctest`, no `UIApplicationMain`, `UIApplication.shared` is nil, no scenes) iOS 26+ UIKit's
Observation-tracking feedback-loop detector counts invalidations per object ADDRESS and clears them via
`[UIApp _performBlockAfterCATransactionCommits:]`, so the counts never clear; threshold 40. Each native SwiftUI `ScrollView`
(HostingScrollView registering with the window's `ScrollPocketCollectorModel`) costs its window 2 and itself 1; test windows
reuse the freed address, so after ~20 such windows every later window there warned once (203 in the 27.0 full run at
80e2e08; none on 17.5, none per suite). ZTron-only windows record none. Fixed in DBG-s9 (D52, branch
claude/sleepy-wilson-47ba53): `ScrollViewWindows` keeps scroll-view windows + their scroll views allocated, retired by the next
test's `host()`; `scripts/run-filtered.sh` fails any run that prints the warning.

**Why:** it looked like a library body-writes-what-it-reads bug; it was the test environment.

**How to apply:** if the warning comes back, check the object named in it and whether a new test hosts native scroll views
outside `host()`. Diagnostics: `xcrun simctl spawn <clone> defaults write -g UIObservationTrackingLoggingEnabled -bool YES`
(logs each counted invalidation with key path and object), `UIObservationTrackingFeedbackLoopThreshold -int N`; a probe
that logs window addresses in `host()` attributes them. To read UIKit itself: extract the sim runtime's dyld shared cache
with Xcode's `Platforms/iPhoneOS.platform/usr/lib/dsc_extractor.bundle` (`dyld_shared_cache_extract_dylibs_progress`,
tiny clang -fblocks driver) and `otool -tV -p <symbol>` on UIKitCore. A real app (demo UI tests) has UIApp, so there the
counts clear per commit and a warning means a real loop. See [[shared-simulators-use-private-clones]].

**Hosting views too (INTEG-s1, 2026-11-01, D52 extension, c7172be):** with D34/D37 (armed observer on 18–27) the guard went red in
~1 of 3 27.0 unit runs on reused `_UIHostingView` addresses. Fix, test-only: `HostingViews` (Support/Unhost.swift) keeps every test
`UIHostingController<AnyView>` alive on 26+, root emptied at retirement; a new hosted test must use `AnyView(view)` + `HostingViews.track(window)`.
Proving "no loop in the app": the logging knob on a demo clone + `simctl spawn <id> log show --predicate 'eventMessage CONTAINS
"performing invalidation"'` filtered to ` ZTronScrollViewDemo[` (the demo had 0; Spotlight lines prove the knob is on), and an
NSLog-instrumented scratch worktree (never committed) to count flips / bodies per gesture against the `didScroll` frames.
