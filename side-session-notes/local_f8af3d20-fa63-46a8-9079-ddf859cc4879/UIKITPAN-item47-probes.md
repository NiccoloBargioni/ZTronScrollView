# Item 47 probes (UIKITPAN-s4/s5, 2026-11-09)

Harness: `UIKitControlsScreen` topology `nativeProbe` (a vertical native `ScrollView` page) in a diagnostic worktree at a6cb45c
(not committed). One horizontal slider drag (0.1 → 0.8 of its width) after a press of `hold` seconds. 17.5 and 18.5 give the
same numbers in every row. slider = value moved (76 = full drag, 0 = never moved); the page and the view never moved (y = oy = 0).

| probe (what sits between the page and the slider) | hold 0.05 | hold 0.5 |
|---|---|---|
| nothing (plain) | 0 | 0 (also 0 at 1.0) |
| a `DragGesture` (min 10 / 0 / 30; simultaneous / gesture / high) | 0 | 0 |
| ZTron view | 0 | 76 |
| ZTron view, gesture disabled | 0 | 76 |
| `ScrollView([])` (no axes) / `.vertical` + `scrollDisabled(true)` | 76 | 76 |
| `ScrollView(.horizontal)` | 0 | – |
| `ScrollView([])` + a `DragGesture` inside or around it | 0 | – |
| ZTron view inside `ScrollView([])` / `ScrollView([])` inside ZTron | 0 | 76 |
| **native baseline: native `ScrollView` nested in the page** | **76** | – |

Reading: the native target is the nested row (76 at a short press). A pure-SwiftUI non-scrolling `ScrollView` frees the slider
only when no SwiftUI gesture sits on the path: any `DragGesture`, enabled or not, brings the page's steal back. So no pure-SwiftUI
attach route fixes it. Next measured option: D60's UIKit pan widened to 18+ (UIGestureRecognizerRepresentable is 18.0+; 17.5 has
no public recognizer route), run in the diag worktree on 18.5.

## Option measured: D60 N widened to iOS 18+ (diag worktree only, 18.5, preferred)

Change: `nativePageSupported` → `#available(iOS 18)`; `NativePageDetector` and the attach → 18.0 (26.x cones 45° / 85°);
the UI tests' N gate → 18. Result on 18.5: `UIKitPanUITests` 15 / 15 pass, **slider row included** (strict, no XFAIL), and every
N row (Button drags/tap, carousel and list sweeps 10°–80° at 150 / 2500 pt/s, wheel absorb). `MixedTopologyUITests` 7 / 7.
`UIKitControlsUITests` 18 / 21: only the 3 wheel `Picker` rows that fail on main too.

Not measured yet: forced / `--uikit` lanes, the full 348-test suite, coverage on 18.5, and whether 18.5's *native* nested
behaviour matches the N rows that change below 26 (e.g. a vertical drag on the inner list: today the page takes it on 18.5;
under N the list takes it). Those need a native 18.5 baseline before it can be called parity (D74).

## Options for the user (no trade-off picked)

1. **Widen N to 18+** (above). Fixes 18.5 as measured. Needs: the approved S2 / S12 text changed from "iOS 26+" to "iOS 18+",
   18.x cones measured against native, the full suite on four OSes. Does NOT cover 17.5.
2. **17.5:** no public route found. SwiftUI's `UIGestureRecognizerRepresentable` is 18.0+; on 17.5 a UIKit recognizer would need
   a `UIViewRepresentable`-hosted view (a new S2 exception, design work, the 17.5 large-only-sheet risk of memory
   `swiftui-175-pager-sheet-large-only`). Every pure-SwiftUI attach measured fails (table above).
3. Leave below-26 as today (the strict XFAIL stays): already refused by the user ("limite non accettato").
