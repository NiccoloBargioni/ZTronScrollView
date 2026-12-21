# Item 136 · `scrollDismissesKeyboard` is missing; `.interactively` (the keyboard follows the finger) has no pure-SwiftUI route (design, ITEM134-s0, 2026-12-21)

Status: design, not built; nothing was run for it. The modifier is in SPEC's inventory (S8 strategy 1, l.401; S8 behaviour list, l.461)
and was designed in `docs/design/M8-chrome.md` §4 (l.108–123), but the M8-3 step that owned it (`Chrome/DismissKeyboard.swift`,
`ScrollInput.swift`, `KeyboardScrolling.swift`, `Accessibility.swift`; work table l.236) was never started: of M8 only M8-1 and M8-8
landed (Orchestration l.63, l.69). No symbol of it exists in `Sources/`, `ChromeConfig` has no field for it, and the parity matrix has no
row. Oracle: SwiftUI's `ScrollView` with the same text input inside its content. Next free decision number at the time of writing: D125
(D122–D124 are proposed for items 134, 135 and 11).

## 1. The gap, and why it is hard

Native `ScrollView` takes `scrollDismissesKeyboard(_:)` with `ScrollDismissesKeyboardMode` (iOS 16; the environment key
`scrollDismissesKeyboardMode` is public):

| Mode | UIKit (`UIScrollView.keyboardDismissMode`) | What the user sees |
|---|---|---|
| `.never` | `.none` | the keyboard stays through every scroll (ours already: D72, DBG-s3b) |
| `.immediately` | `.onDrag` | the keyboard goes as soon as the scroll view's pan begins |
| `.interactively` | `.interactive` | once the finger moves below the keyboard's top edge the keyboard moves with it; a lift low enough dismisses it, moving back up restores it; the content scrolls meanwhile |
| `.automatic` | the system's choice | to be measured (§3 N1): Apple's documentation describes a `TextEditor` as interactive and other scrollable content as dismissing on scroll when linked against 16+, while this repo's native reference (`PanUITests.testNativeScrollViewKeepsFocusedTextFieldOnDrag`, 17.5 and 27.0) keeps the session through an upward 60 pt drag |

A `ZTronScrollView` offers none of this: a form's keyboard can be dismissed only by the app's own `@FocusState`. M8-chrome §4 proposed a
pure-SwiftUI `.immediately` (a private `@FocusState` on the viewport root, `.focusable(true, interactions: .activate)`, 17+) and wrote the
two gaps down: `.interactively` "cannot track the keyboard frame without UIKit → behaves as `.immediately`", and below 17 "no public way
to resign focus → no-op". The first is the hard part and the reason this item is here: nothing public moves the keyboard. A SwiftUI view
can only end editing (the keyboard animates away on its own). The follow is UIKit's machinery inside `UIScrollView`, driven by the scroll
view's own pan recognizer and the touch's position against the keyboard's frame. The one object in this library that is a real
`UIScrollView` tracking the touch is D87's proxy (`docs/design/SHEET-parity.md` §5), built for sheets. This design makes it the drag
source while a text input is edited and the mode is interactive, and builds the rest of M8-3's keyboard part around it.

## 2. What exists

- Nothing for the mode itself. Pieces to build on:
  - `Render/TextEditingMonitor.swift`: whether a text input is being edited, from UIKit's editing notifications by name; it keeps the
    editing objects weakly (`editors`, l.22) and `isEditing` (l.56–60). The content gate reads it per body (`ContentTransform.swift:202-203`).
  - The drag's begin: `PanCoordinator.swift:497-502` (`pendingBegin` → `state.beginDragging()` at the first real movement; with D121 that is
    the content's engagement, which is also UIKit's pan begin, the `.onDrag` moment).
  - D87's proxy, on `claude/clever-gates-ecddbc` / `claude/uikitpan-u3-u5-dcb75f`, not on `main`: `Gesture/UIKit/SheetProxyView.swift`
    (`SheetProxyView: UIScrollView` l.15, `.never` inset adjustment l.49, `scrollsToTop = false` l.50, `touchesShouldCancel` l.96, its pan moved
    to the host view l.226–229, the 18+ per-touch mark `SheetTouchStamp` l.247, `SheetProxyShell: UIScrollViewDelegate` l.316, `sync` l.375),
    the pure core `SheetProxyCore.swift` on `main` (`SheetPathSelector`, `SheetProxyMirror`, `SheetProxySync`, `SheetTouchGate`), the hit
    route and the scene walk (`SheetSceneWalk.swift`, D102 / D103), `SheetProxyGate.isLive` (`SheetProxyCore.swift:37` on the branch) off by default. UIKITPAN-s6 (2026-12-16,
    `docs/progress/UIKITPAN-s6.md` on that branch): S3 steps 6–8 built, open rows M1–M12, the ≤ 17 mark (M3) open, `isLive` off on ≤ 17.
    The detector returns `.outside` for a view in no sheet, so today no proxy exists outside sheets.
  - `ZTronCapability.keyboardScrolling` (`Availability/ZTronCapability.swift:45`: `focusable` + `onKeyPress`, 17; fallback hidden buttons).
  - The M8 resolution pattern: member + twin + ours-env + native-env + default (`Chrome/ScrollIndicators.swift:29`,
    `Modifiers/ScrollEnvironment.swift:75`; `IndicatorVisibilityTests` for the order).
  - Keyboard avoidance is a viewport resize for us (DBG-s2, `docs/progress/DBG-s2.md:7-8`: `applyViewport`, the resize watch's
    `.animating` with a wrapper); D115 (sheets) keeps our offset through a resize a sheet drag causes.
- Demo: `ControlsScreen` (the TextField `ctl.text` inside the content, `-ZTronControlsWrap native` swaps in a `ScrollView`, the `edit=<begun>/<ended>`
  readout, `PanUITests.focusTextField` / `controlsInfo` / `assertSessionNeverEnded`); `PanScreen -ZTronPanField` (the field outside the
  scroller, the editing-path gate rows).

## 3. Measure first (S1): native's four modes, then the two routes

Native `ScrollView` twin with the TextField inside, keyboard up, on 18.2 and 26.4.1 (17.5 when a lane exists), 3 repeats. Readouts: `edit=`
(did the session end, and in which frame relative to the offset's first change), the content offset, and a demo-only UIKit sampler that
records the keyboard window's frame once per display frame during the gesture (`kb.top` series → `kb.follow` = frames in which the
keyboard's top tracked the finger within 2 pt, `kb.min` = the lowest top): notifications cannot observe the follow (UIKit posts a frame
change only when the tracking ends), and XCUI cannot read mid-gesture.

- **N1 `.automatic`.** Up 60 pt (away from the keyboard; the existing reference), down 200 pt into the keyboard area, a slow drag that stops
  over the keyboard and holds, a flick down. The same four with each explicit mode on the twin. Also a `TextEditor` row (Apple's text names
  it). Whatever `.automatic` turns out to be per OS, ours follows it: parity, not the documentation.
- **N2 `.immediately` timing.** The frame at which the session ends against the pan's begin (10 pt) and the first offset change; does a
  drag that never engages (D121's never-started drag, item 134) dismiss?
- **N3 `.interactively` details.** Where the follow starts (the finger's y crossing the keyboard's top, or earlier), what a lift decides
  (the keyboard's displacement, the finger's position, the velocity), whether moving back up restores it, and that the content scrolls
  while the keyboard follows.
- **N4 avoidance mid-drag.** When the keyboard goes during a drag the safe area grows by the keyboard's height: does native keep the
  content offset (the content stays, the viewport extends under it) or the visible content? Ours resizes with S7 (visible centre) unless
  told otherwise (D115's shape for a keyboard-caused resize).
- **N5 the press under the finger.** A drag from a Button with `.immediately`: editing ends mid-drag and the gate's `.disabled` becomes
  available; the Button must not fire (the DBG-s3b row with the mode on).
- **P1 the proxy and the keyboard (18+), the decisive spike.** A ZTron view in a plain screen with the proxy placed by the hit route
  (the scene walk extended: no sheet → the window's root controller's view), `keyboardDismissMode = .interactive`, our pan disabled as on
  the sheet path: does UIKit move the keyboard with the proxy's pan, with the proxy inserted with hit-testing off at index 0? Rows: N3's
  on ours; the same in a sheet (the existing route) and inside a `NavigationStack`. If UIKit tracks only for a scroll view in the touch's
  hit chain, the fallback is the SHEET-s4 representable route (the anchor's own view chain, 18+), measured the same way.
- **P2 the pure `.immediately` route** (M8-chrome): the viewport root `.focusable(true, interactions: .activate)` with a private
  `@FocusState` set at `beginDragging`: does it resign the field on 17.5 / 18.2 / 26.4.1, does the viewport then hold focus in a way the user
  can see (hardware-keyboard arrows now scroll: `keyboardScrolling` already uses `.focusable`), and does the write cost a content body (S4)?
- **P3 the scoped `.immediately` route**: `resignFirstResponder()` on the monitor's editing object (a `UITextField` / `UITextView` is a
  `UIResponder`), one call in `Gesture/UIKit/`, every OS: equals native's N2 timing?

## 4. The rule (proposed D125)

### 4.1 API and resolution (M8-chrome §4, unchanged)
`ZTronScrollDismissesKeyboardMode { automatic, immediately, interactively, never }` (⇄ SwiftUI's 16+ type through the gated bridge, as the
indicators), member `ZTronScrollView.scrollDismissesKeyboard(_:)`, twin `View.ztronScrollDismissesKeyboard(_:)`, resolution member ?? ours
env ?? native `scrollDismissesKeyboardMode` (16+) ?? `.automatic`; `.automatic` resolves to N1's native answer (per OS if the OSes differ).
A pure `KeyboardDismissPolicy.decide(mode:isEditing:event:) -> .nothing | .endEditing | .proxyRoute` carries the table; the action runs
where the event happens, never in a body.

### 4.2 `.immediately`
At `state.beginDragging()` while `TextEditingMonitor.shared.isEditing`: end editing, by P2's pure route where it resigns the field and
costs nothing, otherwise and below 17 by P3's scoped one-liner (`Gesture/UIKit/KeyboardDismiss.swift`, `#if canImport(UIKit) && os(iOS)`,
100 % coverage gate). The content gate sees `isEditing == false` at its next body and falls back to its non-editing levers, which is right:
nothing is left to resign. The keyboard-caused resize keeps our offset or the visible content as N4 measures (a `ResizeReason.keyboard`
beside D115's sheet rule).

### 4.3 `.interactively`
While a text input is edited and the resolved mode is `.interactively` (or `.automatic`, if N1 says so), the drag source is D87's proxy
with `keyboardDismissMode = .interactive`: the hit route places it for a view in no sheet too (the window's root controller's view as the
host; the same "deepest view whose bounds hold the viewport" rule), the 18+ mark arms it per touch, our pan and observer are disabled on
the path, UIKit owns the offset while the finger is down, the release is R2, the idle sync follows SHEET-parity §5 item 6. UIKit then moves
the keyboard as it does for a native `ScrollView`, and the content scrolls under it. The arming is per sequence (decided at touch-down,
item 135's latch rule), and it has its own flag (`SheetProxyGate.keyboardLive`), on by default once P1 passes, independent of the sheet
gate. Below 18 the mark is the sheet line's open row M3 (no SwiftUI gesture can mark the touch, SHEET-parity §5 item 9); until M3 is
settled `.interactively` on 17.x ends editing when the finger crosses the keyboard's top edge (the end state of native's gesture without
the follow), read from §4.4: an interim with an open row, not an accepted limit (D74).

### 4.4 The keyboard frame without UIKit
`KeyboardFrameMonitor` beside `TextEditingMonitor`: `UIKeyboardWillChangeFrameNotification` / `…WillHide…` by name, the end frame from
`userInfo["UIKeyboardFrameEndUserInfoKey"]` through `NSValue.getValue(_:size:)` (Foundation; `cgRectValue` is UIKit's). It serves §4.3's
17.x interim and the tests' threshold rows; it cannot see the follow.

### 4.5 One UIKit drag source while editing (with item 135)
Item 135 (D123) proposes a custom recognizer as the drag source while editing on 18+; this design proposes the proxy for the interactive
mode. Two UIKit sources must not coexist in one view: when the mode is interactive the proxy takes the sequence and D123's recognizer
stays idle; otherwise D123's. Both face the same open question for a SwiftUI `Button` under the finger: SHEET-parity §5 item 8, K13 (27.0):
with the proxy as the drag source a drag from a Button fired it and scrolled 118 pt against 250, "the press is SwiftUI's, not a
`UIControl`'s", with `shouldBeRequiredToFailBy` ordering as the candidate. Item 135's spike row (a) measures it for both objects.

### 4.6 SPEC and docs
S8 strategy 1 (l.401): reading the environment key is not the modifier; the action moves to S12's editing section (the four modes, the
proxy route, the 17.x interim). S11: the member and twin. Parity matrix: a new row. `M8-chrome.md` §4: superseded by this file for the
keyboard part. Orchestration item 136, D125.

## 5. Tests (build)

- Unit: `DismissKeyboardTests` over `OSPath.allCases` (resolution order as `IndicatorVisibilityTests`; the native⇄ours round trip 16+),
  `KeyboardDismissPolicyTests` (the mode × editing × event table), `KeyboardFrameMonitorTests` (synthetic notifications, the frame
  decode, weak sources), `SheetPathSelectorTests` rows for the keyboard flag, the proxy shell's `keyboardDismissMode` per route; the
  scoped file at 100 % in `coverage-uikit.sh`.
- UI (`ControlsScreen`, native twin, 18.2 / 26.4.1; `-ZTronControlsDismiss <mode>` applied to both): `.immediately` ends the session at the
  pan's begin and the offset moves (`edit=1/1`); `.never` keeps it (the DBG-s3b rows); `.interactively`: down into the keyboard → `kb.follow > 0`
  and `edit=1/1` after a low lift, down then back up → `edit=1/0`, up 60 pt → `edit=1/0`; `.automatic` = N1's native row; N4's offset =
  native; N5's Button does not fire; `content.body = 0` in every row; `PanUITests` editing rows and `UIKitControlsUITests` stay green.
- The whole demo UI suite on both OSes (a gesture-attach change), `SheetProxyUITests` with the keyboard flag on and off.

## 6. Cost, risk, scope

- Cost: nothing per frame. `isEditing` is already read per body; the policy runs at a drag's begin; the proxy's sync follows the sheet rules.
- Risk: P1. UIKit's interactive dismissal may need the scroll view in the touch's hit chain (fallback: the representable route) or may
  not track a scroll view that is not the first responder's ancestor (then `.interactively` is recorded as impossible without private API,
  D77's pattern, with the 17.x interim as the behaviour and the mechanism documented). The proxy is not on `main` (merge first). The scene
  walk uses `UIApplication.shared` (item 98: extension builds). P2 may hold focus on the viewport after the drag.
- Scope: 15–16 unverified (M1 lane); the 17.x follow waits for M3; a `TextEditor` inside the content gets its own N1 row.

## 7. Decision for the user

1. D125: D87's proxy becomes the drag source outside sheets too, for the interactive mode while editing (default on where it is live).
2. The 17.x interim (end editing at the keyboard's top edge) until M3, or `.immediately`'s behaviour there as M8-chrome proposed.
3. Whether `.automatic` follows native per OS when the OSes differ (parity says yes).

## 8. Order

0. The wheel picker handoff's steps 1–3 (the proxy code reaches `main`). 1. §3 N1–N5 and P2 / P3 (one UI lane). 2. Build §4.1, §4.2, §4.4
and the `.never` / `.automatic` rows (M8-3's keyboard part, pure SwiftUI plus the one scoped call). 3. P1 (demo + a flag on the proxy
shell). 4. The user's answers to §7. 5. §4.3 on the proxy with §5's rows. 6. Docs. Independent of item 11; after item 135's spike row (a).
