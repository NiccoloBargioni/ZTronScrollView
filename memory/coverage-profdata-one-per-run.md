---
name: coverage-profdata-one-per-run
description: "xcodebuild keeps one Build/ProfileData/<udid>/Coverage.profdata per derived-data dir and device: a later lane overwrites the earlier one's coverage; and compiler-made functions the gate counts (UIKITPAN-s5, 2026-12-08)"
metadata:
  type: project
---

**One profile per run.** Each `xcodebuild test -enableCodeCoverage YES` writes `Build/ProfileData/<device udid>/Coverage.profdata`, and the next run with the same derived data and device replaces it. D103's `route103.sh` ran six lanes into one dd per OS, so `scripts/coverage-uikit.sh` saw only the last lane (the native rows). The anchor row's forced-route branch and the probe leaf's identity change showed as uncovered, though those lanes had run them. The fix (`router2.sh` in [[uikitpan-s5-gate-kit]]): after each lane, copy the profile to `Build/ProfileData/keep-<lane>/Coverage.profdata`. The script merges every `Build/ProfileData/*/Coverage.profdata`. Alternatively, give each lane its own derived data.

**Functions the compiler makes.** The gate counts kind-0 regions and functions, not just lines:
- A `@StateObject private var x = T()` in a struct with a memberwise init emits a "variable initialization expression" function that is never called. Use an explicit `init` with `_x = StateObject(wrappedValue: T())`, as `PickerProbeHost` does.
- A `??` or `&&` right side that real runs never evaluate (an always non-nil `allTouches`, `isAppExtension`) is an uncovered autoclosure. Pass the optional or both values into a pure function that the unit tests call.

**Why:** D103's gate failed coverage on 11 such items after 12 h of lanes.

**How to apply:** before a long gate, give each lane its own profile. Write new SwiftUI hosts and launch-time statics so that unit tests reach every region.
