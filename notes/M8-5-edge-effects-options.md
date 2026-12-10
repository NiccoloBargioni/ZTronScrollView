# M8-5 edge effects: decision needed (2026-11-09, branch claude/m8-2-7-chrome-763730, uncommitted)

M8-2 (a8aa81a), M8-3 (e4d4225), M8-4 (fed3356) are committed. M8-5 is built but not committed.

## What native does (measured 26.5 / 27.0)
- UIKit's scroll pocket: a `variableBlur` backdrop over the inset region + 40 pt (62 pt inset → 0..102; nav bar 116 → 0..156).
- Hidden at rest. It shows from 1 pt of scroll, or, under a `safeAreaBar` of height h, from h + 1 pt (30 → 32, 60 → 62).
- `.hard` uses a gaussian blur plus a 10 % black hairline. Once a top hard pocket has been shown, it stays on after scrolling back.
- None of this exists below 26.
- The blur filter is private, so pure SwiftUI cannot draw the same pixels. Pixels can't be read in xctest either (`drawHierarchy` renders black).

## Options (not picked)
(a) **Native mirror.** This is what is built now. The overlay holds an empty, disabled `ScrollView`, and its `ScrollPosition` follows our offset within inset + 40 pt of each edge.
- Gain: the pocket equals a native one (frame, alpha at every offset, styles) in 8 configurations on 26.5 / 27.0: plain, nav, top and bottom `safeAreaBar`, twin hard and hidden, member hard and hidden.
- Cost, measured on 27.0: native scroll observers applied ABOVE our view also fire for the mirror. That covers `onScrollGeometryChange` and `onScrollPhaseChange`, including the native half of our own `onZTronScroll…` twins, which then get spurious calls ("a-62","a0","a-62"; "idle>idle"). 7 tests fail in ObservationModifierTests and ObservationPhaseTests.
- Resetting the environment (`.environment(\.self, EnvironmentValues())`) does NOT isolate the mirror.

(b) **Pure-SwiftUI emulation.** A material plus a gradient mask, shown by the measured thresholds.
- Gain: no leak.
- Cost: the look is not UIKit's variable blur. The difference can only be measured by a screenshot diff in the UI lane.

(c) **Scoped UIKit mirror.** A `UIScrollView` hosted through `UIViewRepresentable`.
- Gain: the same native pocket, and SwiftUI's scroll observers never see a UIKit scroll view, so nothing leaks.
- Cost: needs your approval for UIKit, at 100 % coverage.

(d) **Mirror (a), with our twins' native half skipping ZTron.**
- Gain: fixes our own APIs.
- Cost: a native `onScrollGeometryChange` the user writes above our view still gets the mirror's geometry.
