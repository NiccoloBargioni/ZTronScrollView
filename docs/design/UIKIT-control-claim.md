# UIKIT-control-claim: a Slider or Switch in a ZTron view inside SwiftUI's `ScrollView`, iOS 15–25 (open item 47, option B)

Status: design + measured spike, 2026-11-10 (UIKITPAN-s5). The S2 text in §5 waits for the user's approval; nothing in
`Sources/` lands before it. The user chose option B on 2026-11-09 (verbatim "B"): a new, scoped S2 exception for the OSes
where D60's pan does not run, covering 17.5 AND 18.x; D60 keeps its approved "iOS 26+" wording.

## 1. The defect, measured

A ZTron view sits in SwiftUI's vertical `ScrollView` (the demo's `UIKitControlsScreen`, topology `nativePage`); a horizontal
drag starts on a `Slider` inside it. On 17.5 and 18.5 the slider never moves (value 0), nothing scrolls. Native target: a native
`ScrollView` nested in the page gives the slider the drag (value 76, full travel). On 26+ D60's UIKit pan already passes.

Probes (`UIKITPAN-item47-probes.md` in the session notes; 17.5 = 18.5 in every row, short press 0.05 s):

| between the page and the slider | slider |
|---|---|
| nothing / any `DragGesture` (any minimum distance, simultaneous / gesture / high) | 0 |
| ZTron view (gesture enabled or disabled) | 0 |
| `ScrollView([])` or `.vertical` + `scrollDisabled(true)` | 76 |
| `ScrollView([])` + any `DragGesture` inside or around it, or a ZTron view inside or around it | 0 |
| native `ScrollView` (the baseline) | 76 |

Reading: the page's pan (with its delayed content touches) takes the sequence before the slider tracks, unless a UIKit scroll
view without a SwiftUI gesture sits on the path. No pure-SwiftUI attach fixes it: every measured one fails.

## 2. The route: a control claim

One `UIGestureRecognizer` subclass per opted-in view, installed on the window by a viewport-sized, non-interactive
anchor in the view's background, the same install pattern as D31's observer (`UIKitTouchAnchorView`):

- **At touch-down** (`touchesBegan`, first and only touch of the event): if the touch's hit view `is UISlider || is UISwitch`
  (public UIKit control types, the same check D60's delegate makes) and the touch lies inside the anchor's bounds (the ZTron
  viewport), the recognizer moves to `.began`; otherwise to `.failed`. It decides once, at touch-down, from public values.
- `.began` → `.changed` on moves → `.ended` / `.cancelled` with the touch. `cancelsTouchesInView = false`, no delays: the control
  keeps every touch. `canBePrevented(by:)` returns false; `canPrevent` keeps UIKit's default, so a claim prevents the page's
  pan, its delayed-touches recognizer and SwiftUI's gesture recognizers for that one sequence (the ZTron view does not scroll,
  as with a native nested scroll view: y = oy = 0 measured). Simultaneous with nothing.
- **Scope:** built only in a view whose latched `ztronScrollUIKitPan(_:)` set holds `.inNativeScrollView`, only where D60's N
  cannot run (`!ZTronDragPathSelector.nativePageSupported`: iOS 15–25, or any OS with an older SDK). Constant per view (the
  set is latched, the gate is static), so the structure never flips (S4). No detector: a ZTron view is a scroll view, and a
  native scroll view hands a touch-down on a slider or switch to the control in every container (page, sheet, pager, plain),
  so the rule is the native one wherever the view sits. To verify per row in §4.
- Pure part: the decision `ControlClaimCore.claims(hitIsControl:, inViewport:, touchCount:)` and the state mapping in a
  UIKit-free type, unit-tested on every OS; the UIKit shell is straight forwards (100 % gate as D31 / D60).
- Per-frame cost: none (touch-time only; nothing runs while scrolling or at rest).

## 3. Spike (diag worktree, not committed): measured 2026-11-10

`ControlClaimRecognizer` as above, wired after `UIKitObserverAttach` in `PanGestureAdapter` (`scenarios.contains(.inNativeScrollView)
&& osMajor < 26`), the slider row's strict expected failure removed.

| lane (preferred) | UIKitPanUITests (15) | MixedTopologyUITests (7) | UIKitControlsUITests (21) |
|---|---|---|---|
| 18.5 | 12 pass, 3 skipped (26+ only), **slider strict pass** | 7 / 7 | 18 / 21: only the 3 wheel `Picker` rows failing on main |
| 17.5 | 12 pass, 3 skipped, **slider strict pass** | 7 / 7 | 21 / 21 |

The rest of the demo UI suite opts in nowhere, so the claim is not built there; the whole suite on four OSes runs in the
implementation session anyway (§4).

## 4. Implementation plan (after approval)

1. `Gesture/UIKit/ControlClaim.swift` (recognizer, anchor) + `Gesture/ControlClaimCore.swift` (pure) + attach in `PanGestureAdapter`.
2. Unit: `ControlClaimCoreTests` (decision table, state mapping); a shell test like `UIKitPanShellTests` for the recognizer.
3. UI rows below 26 (strict, opted-in, `nativePage`): slider (exists), a `Toggle` (UISwitch) drag, a Button tap and drag (unchanged),
   a vertical drag from the slider's row outside the thumb track, a second finger on the slider (no claim: two touches), a
   slider in a ZTron view in a sheet and in a `TabView(.page)` (native baselines first, D74), forced and `--uikit` lanes.
4. Whole demo UI suite on 17.5 / 18.5 / 26.5 / 27.0 (preferred, forced, `--uikit`), `scripts/coverage-uikit.sh`,
   `scripts/check-uikit-scope.sh` widened to the new file.

Risks: 15.x / 16.x cannot be run on this Mac (M1 lane pending); `UISwitch` hit views on 15/16 and SwiftUI's `Slider` being a
`UISlider` there are assumed, not measured. The 17.5 large-only-sheet effect of a UIKit view in a pager page in a sheet
(memory) applies to any representable: row 3's sheet + pager case checks it.

## 5. SPEC S2 exception text (draft for the user; not applied)

> - **Amendment 2026-11-1x (user, open item 47, option B): the control claim below D60.** Design `docs/design/UIKIT-control-claim.md`.
>   - **Opt-in, same set as D60.** Only a view whose latched `ztronScrollUIKitPan(_:)` set holds `.inNativeScrollView` builds it,
>     and only where D60's N cannot run (iOS 15–25, or an app built with an SDK older than iOS 26). Constant per view.
>   - **Allowed in `Sources/ZTronScrollView/Gesture/UIKit/`:** one `UIGestureRecognizer` subclass per such view, installed on the
>     window by a non-interactive anchor `UIViewRepresentable` in the view's background (D31's pattern). At a sequence's first
>     touch-down it recognizes only when the touch's hit view `is UISlider` or `is UISwitch` and lies in the view's viewport, else
>     it fails. It cancels and delays no touches, cannot be prevented, and recognizes with no other recognizer; while it holds,
>     UIKit's default prevention keeps the page's pan and SwiftUI's gestures from the sequence, so the control tracks it.
>   - **Gates.** 100 % kind-0 regions, lines and functions (`scripts/coverage-uikit.sh`); the scope gate lists the file.
>   - **Still forbidden:** everything D60's amendment forbids (`UIScrollView`, `UIHostingController`, recognizer class or private
>     name matching, other superview / class walks, private API).
