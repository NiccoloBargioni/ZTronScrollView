# Item 136 · `scrollDismissesKeyboard`: built only on the unmerged chrome branch, and `.interactively` (the keyboard follows the finger) has no pure-SwiftUI route (design, ITEM134-s0, 2026-12-21; corrected the same day)

Status: design, not built; nothing was run for it. **Correction (2026-12-21, same session):** the first version of this file said M8-3
was never started. It was: M8-s3 (Opus 5.5, 2026-11-09) built the API, the resolution and the dismissal lever on
`claude/m8-2-7-chrome-763730` (`Chrome/DismissKeyboard.swift`, parity row 37, `BehaviorChromeTests`; the branch forked from `main` at
426cb4d, last activity 2026-11-09, never merged: `docs/progress/MACHINE-MOVE-2026-12-07.md` §3.3). On `main` nothing of it exists: no
symbol in `Sources/`, no `ChromeConfig` field, no parity row. What M8-s3 left open is this item's subject (its handoff, Open 2):
"`.interactively`: UIKit lets the keyboard follow the finger; pure SwiftUI cannot move the keyboard. Ours currently resigns at the drag
start (as `.immediately`). Options: (a) that; (b) resign when the finger crosses the keyboard's top edge (keyboard safe-area frame);
(c) a scoped UIKit route (needs the user). Not picked." Open 1 there: the drag dismissal was never measured beside native (UI lane).
Oracle: SwiftUI's `ScrollView` with the same text input inside its content. Next free decision number at the time of writing: D125
(D122–D124 are proposed for items 134, 135 and 11).

## 1. The gap, and why it is hard

Native `ScrollView` takes `scrollDismissesKeyboard(_:)` with `ScrollDismissesKeyboardMode` (iOS 16; the environment key
`scrollDismissesKeyboardMode` is public). M8-s3 measured what SwiftUI writes on the hosted `UIScrollView` (17.5, 27.0):

| Mode | `UIScrollView.keyboardDismissMode` (measured) | What the user sees | Ours (the branch) |
|---|---|---|---|
| `.automatic`, `.never`, no modifier | `.none` | the keyboard stays through every scroll | equal (D72: the shield and mask keep the focus) |
| `.immediately` | `.onDragWithAccessory` | the keyboard goes as the scroll view's pan begins | a recognized drag takes the gate's `.disabled` pair, UIKit resigns the field (timing beside native unmeasured) |
| `.interactively` | `.interactiveWithAccessory` | once the finger moves below the keyboard's top edge the keyboard moves with it; a lift low enough dismisses it, moving back up restores it; the content scrolls meanwhile | **= `.immediately`: the gap** |

So `.automatic` is `.none` natively, which the repo's native reference confirms (`PanUITests.testNativeScrollViewKeepsFocusedTextFieldOnDrag`,
17.5 and 27.0: an upward 60 pt drag keeps the session). The hard half is the follow. A SwiftUI view can only end editing, and the keyboard
then animates away on its own; the follow is UIKit's machinery inside `UIScrollView`, driven by the scroll view's own pan recognizer and
the touch's position against the keyboard's frame. The one object in this library that is a real `UIScrollView` tracking the touch is
D87's proxy (`docs/design/SHEET-parity.md` §5), built for sheets. This design makes it the drag source while a text input is edited and
the mode is interactive: M8-s3's option (c), with (b) as the interim where the proxy cannot run.

## 2. What exists

- On `claude/m8-2-7-chrome-763730` (not on `main`):
  - `Chrome/DismissKeyboard.swift`: `ZTronScrollDismissesKeyboardMode { automatic, immediately, interactively, never }` with
    `resignsOnDrag` (l.12–23), member `scrollDismissesKeyboard(_:)` (first call wins, l.29), twin `ztronScrollDismissesKeyboard(_:)`
    (environment, and SwiftUI's own modifier on 16+, l.40), `DismissKeyboardReader` (a leaf in a background: member ?? twin ?? SwiftUI's
    `scrollDismissesKeyboardMode` from 18.2, where the type is `Equatable` ?? `.automatic` → `state.keyboardDismissMode`, l.53–70).
    The mirror conversions sit in `NativeChromeBridges.swift`.
  - The lever: `ContentGatePolicy.lock(phase:isTracking:isDragging:isEditingText:resignsTextOnDrag:)` (`Render/ContentGate.swift`
    l.33–43 there): while editing and not (`resignsTextOnDrag && isDragging`) the shield and mask keep the focus (D72); otherwise the
    `.disabled` pair, which makes UIKit resign the field (DBG-s3b). Pure SwiftUI, every OS; M8-chrome §4's `focusable` focus-steal was not
    needed. Flings, animations and resizes keep the focus as before.
  - Parity row 37 (open cell: "drag beside native not yet measured (UI lane), a field outside the content, `.interactively` cannot move
    the keyboard"); Orchestration rows M8 (3) partial / M8 (7) done there.
- On `main`: `Render/TextEditingMonitor.swift` (editing notifications by name, the editor objects weakly in `editors` l.22, `isEditing`
  l.56–60; read per body at `ContentTransform.swift:202-203`); the drag's begin `PanCoordinator.swift:497-502` (`pendingBegin` →
  `state.beginDragging()` at the first real movement; with D121 that is the content's engagement); `ZTronCapability.keyboardScrolling`
  (`Availability/ZTronCapability.swift:45`); keyboard avoidance as a viewport resize (DBG-s2, `docs/progress/DBG-s2.md:7-8`).
- D87's proxy, on `claude/clever-gates-ecddbc` / `claude/uikitpan-u3-u5-dcb75f`: `Gesture/UIKit/SheetProxyView.swift` (`SheetProxyView:
  UIScrollView` l.15, `.never` inset adjustment l.49, `scrollsToTop = false` l.50, `touchesShouldCancel` l.96, its pan moved to the host view
  l.226–229, the 18+ per-touch mark `SheetTouchStamp` l.247, `SheetProxyShell: UIScrollViewDelegate` l.316, `sync` l.375); the pure core
  `SheetProxyCore.swift` on `main` (`SheetPathSelector`, `SheetProxyMirror`, `SheetProxySync`, `SheetTouchGate`); the hit route and the
  scene walk (`SheetSceneWalk.swift`, D102 / D103); `SheetProxyGate.isLive` (`SheetProxyCore.swift:37` on the branch) off by default.
  UIKITPAN-s6 (2026-12-16, `docs/progress/UIKITPAN-s6.md` there): S3 steps 6–8 built, open rows M1–M12, the ≤ 17 mark (M3) open. The
  detector returns `.outside` for a view in no sheet, so today no proxy exists outside sheets. D115 (`state.sheetKeepsOffset`,
  `SheetProxyBinding.swift` there) keeps our offset through a resize a sheet drag causes.
- Demo: `ControlsScreen` (the TextField `ctl.text` inside the content, `-ZTronControlsWrap native` swaps in a `ScrollView`, the
  `edit=<begun>/<ended>` readout, `PanUITests.focusTextField` / `controlsInfo` / `assertSessionNeverEnded`); `PanScreen -ZTronPanField`
  (the field outside the scroller).

## 3. Measure first (S1): the built modes beside native, then the two routes

Native `ScrollView` twin with the TextField inside, keyboard up, on 18.2 and 26.4.1 (17.5 when a lane exists), 3 repeats. Readouts:
`edit=` (did the session end, and in which frame relative to the offset's first change), the content offset, and a demo-only UIKit
sampler that records the keyboard window's frame once per display frame during the gesture (`kb.top` series → `kb.follow` = frames in
which the keyboard's top tracked the finger within 2 pt, `kb.min` = the lowest top): notifications cannot observe the follow (UIKit posts
a frame change only when the tracking ends), and XCUI cannot read mid-gesture.

- **N1 the table above, re-checked** on 18.2 / 26.4.1 (M8-s3 measured 17.5 and 27.0): `.automatic` with a TextField and with a
  `TextEditor` (Apple's text names the editor), the twin's write on the hosted scroll view.
- **N2 `.immediately` timing** (M8-s3 Open 1): the frame at which the session ends against the pan's begin (10 pt) and the first offset
  change; ours resigns at `beginDragging`, which with D121 is the engagement; does a drag that never engages (item 134) dismiss natively?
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
- **P2 the lever beside native** (the branch's `.immediately`): N2's frames on ours; the field outside the content (row 37's open cell);
  `content.body = 0` (S4).

## 4. The rule (proposed D125)

### 4.1 API and resolution: as built (M8-s3)
`ZTronScrollDismissesKeyboardMode`, member, twin, `DismissKeyboardReader`. One difference from M8-chrome §4: the native environment is
read from 18.2 (where `ScrollDismissesKeyboardMode` is `Equatable`), not 16; the twin still applies SwiftUI's modifier from 16. Kept.
`.automatic` = `.never` (N1; parity with the measured `.none`).

### 4.2 `.immediately`: as built, timed by N2
The gate's `.disabled` pair at `beginDragging`. If N2 shows native dismissing at the pan's begin (10 pt) rather than at the engagement,
the resign moves to `pendingBegin`'s first sample (`PanCoordinator.swift:497`), which is also where D122 (item 134) ends a drag that never
engaged. The content gate then sees `isEditing == false` at its next body and falls back to its non-editing levers, which is right. The
keyboard-caused resize keeps our offset or the visible content as N4 measures (a flag beside D115's `sheetKeepsOffset`).

### 4.3 `.interactively`: the proxy as the drag source (M8-s3's option (c))
While a text input is edited and the resolved mode is `.interactively`, the drag source is D87's proxy with `keyboardDismissMode =
.interactive`: the hit route places it for a view in no sheet too (the window's root controller's view as the host; the same "deepest view
whose bounds hold the viewport" rule), the 18+ mark arms it per touch, our pan and observer are disabled on the path, UIKit owns the
offset while the finger is down, the release is R2, the idle sync follows SHEET-parity §5 item 6. UIKit then moves the keyboard as it does
for a native `ScrollView`, and the content scrolls under it. The arming is per sequence (decided at touch-down, item 135's latch rule), and
it has its own flag (`SheetProxyGate.keyboardLive`), on by default once P1 passes, independent of the sheet gate. Below 18 the mark is the
sheet line's open row M3 (no SwiftUI gesture can mark the touch, SHEET-parity §5 item 9); until M3 is settled `.interactively` on 17.x
ends editing when the finger crosses the keyboard's top edge (M8-s3's option (b): the end state of native's gesture without the follow),
read from §4.4: an interim with an open row, not an accepted limit (D74).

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
S8 strategy 1 (l.401): reading the environment key is not the modifier; the modes' behaviour moves to S12's editing section (the proxy
route, the 17.x interim). Parity row 37 (on the branch): the open cell closes with N2 / P1. M8-s3 Open 2: closed by D125. `M8-chrome.md`
§4: superseded by this file for the keyboard part. Orchestration item 136, D125.

## 5. Tests (build)

- Unit: `BehaviorChromeTests` (the branch: resolution order, the twin's native write) stay; add `KeyboardFrameMonitorTests` (synthetic
  notifications, the frame decode, weak sources), `SheetPathSelectorTests` rows for the keyboard flag, the proxy shell's
  `keyboardDismissMode` per route; `ContentGatePolicy` rows for `resignsTextOnDrag` at the begin moment N2 picks.
- UI (`ControlsScreen`, native twin, 18.2 / 26.4.1; `-ZTronControlsDismiss <mode>` applied to both): `.immediately` ends the session at the
  same frame as native and the offset moves (`edit=1/1`); `.never` and `.automatic` keep it (the DBG-s3b rows); `.interactively`: down into
  the keyboard → `kb.follow > 0` and `edit=1/1` after a low lift, down then back up → `edit=1/0`, up 60 pt → `edit=1/0`; N4's offset =
  native; N5's Button does not fire; `content.body = 0` in every row; `PanUITests` editing rows and `UIKitControlsUITests` stay green.
- The whole demo UI suite on both OSes (a gesture-attach change), `SheetProxyUITests` with the keyboard flag on and off.

## 6. Cost, risk, scope

- Cost: nothing per frame. `isEditing` is already read per body; the policy runs at a drag's begin; the proxy's sync follows the sheet rules.
- Risk: P1. UIKit's interactive dismissal may need the scroll view in the touch's hit chain (fallback: the representable route) or may
  not track a scroll view that is not the first responder's ancestor (then `.interactively` is recorded as impossible without private API,
  D77's pattern, with the 17.x interim as the behaviour and the mechanism documented). Neither branch is on `main`: the chrome branch is
  six weeks behind it (forked at 426cb4d, D100–D124 since) and its merge is a fix round of its own. The scene walk uses
  `UIApplication.shared` (item 98: extension builds).
- Scope: 15–16 unverified (M1 lane); the 17.x follow waits for M3; a `TextEditor` inside the content gets its own N1 row.

## 7. Decision for the user

1. D125 = M8-s3's option (c): D87's proxy becomes the drag source outside sheets too, for the interactive mode while editing (default on
   where it is live); against (a) keep `.interactively` = `.immediately`, or (b) alone.
2. The 17.x interim: option (b) (end editing at the keyboard's top edge) until M3, or `.immediately`'s behaviour there.
3. The merge of `claude/m8-2-7-chrome-763730` (M8-s2…s7, waiting since 2026-11-09): this item's step 0, shared with item 137.

## 8. Order

0. `claude/m8-2-7-chrome-763730` reaches `main` (its own fix round), then the proxy branch (the wheel picker handoff's steps 1–3).
1. §3 N1–N5 and P2 (one UI lane). 2. P1 (demo + a flag on the proxy shell). 3. The user's answers to §7. 4. §4.3 and §4.4 with §5's rows.
5. Docs. Independent of item 11; after item 135's spike row (a); step 0 shared with item 137.
