# UIKITPAN-s5: SPEC / CLAUDE.md text for the user's review (D60 N, as built) · 2026-11-09

Nothing here is committed. U5 applies it only after the user approves (the user may edit). The text follows design §7, cut down to
N: D87 folds S into SHEET's proxy, which brings its own amendment.

## 1. SPEC S2: a new amendment after D88's (line ~79)

> - **Amendment 2026-11-09 (user, D60 as built for N; S moved to the sheet proxy, D87): the opt-in UIKit pan inside SwiftUI's
>   `ScrollView`.** Design `docs/design/UIKIT-pan.md`, handoffs UIKITPAN-s3 / -s4.
>   - **Replaces, for N only,** D31's "only on iOS 15.0–16.x", "never for … gesture recognition", "runs only under
>     `#unavailable(iOS 17)`" and "iOS 28+ keeps `SpatialEventGesture`".
>   - **Opt-in.** Only a view under `ztronScrollUIKitPan(_:)` whose set holds `.inNativeScrollView` builds any of this, on iOS 26+ in an
>     app built with the iOS 26 SDK or later, while the view sits in SwiftUI's vertical `ScrollView` (detected with
>     `bounds(of: .scrollView(axis: .vertical))` in `onGeometryChange`, which runs only when the answer flips). The set is latched per
>     view at its first body. On iOS 15–25, and for every other view, the structure stays pure SwiftUI.
>   - **Allowed in `Sources/ZTronScrollView/Gesture/UIKit/`:**
>     - one `UIPanGestureRecognizer` per opted-in view, installed through `UIGestureRecognizerRepresentable`. It takes one touch,
>       cancels and delays nothing, and is named `scrollArbitrationGestureName`. Its `isEnabled` follows the path and
>       `\.isEnabled`; `shouldBegin` is decided by the pure core;
>     - its delegate (D60 user allowance, 2026-10-28). These are checks against public UIKit control types, never against a
>       recognizer's class:
>       - simultaneous only with recognizers of that name;
>       - it requires the failure of a recognizer whose `view is UIControl`;
>       - it refuses touches whose `view is UISlider` or `is UISwitch`;
>     - the D31 observer, also named, on every OS while the path is active. It feeds the core (touch-down, count, lift) and D88's
>       picker probe.
>   - **While the path is active,** SwiftUI's pan and observer stay attached but disabled; the pinch only recognises. The release
>     velocity, the decline, the second finger and the per-OS cones (26.x 45° / 85°, 27+ 45° / 65°) follow design §2.
>   - **Flags.** None. `-ZTronForceAllFallbacks` leaves the path on.
>   - **Gates.** 100 % kind-0 regions, lines and functions over the lane union (`scripts/coverage-uikit.sh`), plus the widened scope
>     gate (`scripts/check-uikit-scope.sh`).
>   - **Still forbidden:**
>     - `UIScrollView` and `UIHostingController`;
>     - matching recognizers by their class or a private name, and matching any view by a private class name;
>     - superview and class walks other than D88's;
>     - private API.

## 2. SPEC S12, "Inside SwiftUI's own `ScrollView`" (line ~911): one sentence appended after "…is a strict expected failure."

> **Amendment 2026-11-09 (D60 N):** under `ztronScrollUIKitPan(.inNativeScrollView)` on iOS 26+, a UIKit pan replaces the SwiftUI
> pan of that view (S2), so the page scrolls under a drag that the view cannot follow. A drag within the view's cone (45° around
> the horizontal axis; 85° (26.x) / 65° (27+) around the vertical) is the view's, any other drag is the page's. Buttons, sliders,
> steppers and wheels keep their native behavior. `UIKitPanUITests` holds the matrix, strict on 26+. Without the modifier the
> paragraph above stands.

(Revised 2026-11-09: the user refused item 47 as a limit, "Sì, limite non accettato. Si corregge." The sentence recording the
17.5 / 18.5 Slider gap is gone; the fix lands in UIKITPAN-s4/s5.)

## 3. SPEC S12, "Gesture names (iOS 18+)" (line 944): one clause

> …using `scrollArbitrationGestureName`, so the pager's UIKit pan can run alongside them **(D60's opt-in UIKit pan carries the same
> name)**. On iOS 15–17…

S16 (line 1277) stays unchanged: its rule already covers a UIKit participant, and ScrollArbitration's text and API stay frozen.

## 4. CLAUDE.md, the non-negotiable's second sentence (design §9 Q6, accepted 2026-10-27)

> No AppKit, CADisplayLink, reflection or private API. UIKit and `*Representable` only in `Sources/ZTronScrollView/Gesture/UIKit/`
> under SPEC S2's exceptions (D31's touch observer, D88's picker probe, D60's opt-in pan), and in demo probes and samplers.
