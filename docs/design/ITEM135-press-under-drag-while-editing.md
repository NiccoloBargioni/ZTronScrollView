# Item 135 · On iOS 18+ a Button pressed before a drag fires on lift while a text input is edited (design, ITEM134-s0, 2026-12-19)

Status: design, not built; nothing was run for it. The gap is on `main` (parity row 69, SPEC S12 l.1038–1043, DBG-s3b Open 1, D72
(5)); it had no item number, so it is open item 135 here. Oracle: native (`ScrollView`, which is a `UIScrollView`). Next free decision
number at the time of writing: D123 (D122 is proposed for item 134 in `ITEM134-silent-lift.md`).

## 1. The gap, and why it is proven hard

While a text input is being edited, a pan that begins on a SwiftUI `Button` inside a `ZTronScrollView` scrolls the content and
still fires the Button on lift, on iOS 18.6, 26.5 and 27.0 (17.5 is right). Natively the Button never fires: `UIScrollView`'s pan
begins, `canCancelContentTouches` sends `touchesCancelled` to the content, the press ends, and the keyboard stays because nothing
resigned the field. `PanUITests.testPanStartingOnAButtonWhileATextInputIsEditedScrolls` pins it with an `XCTExpectFailure` on 18+.

DBG-s3b (2026-10-20, `docs/progress/DBG-s3b.md`) measured every pure-SwiftUI lever the content gate could use, in about 40 matrix
runs (GestureMask, shield, eater, hit-only, hold, split pan modes), with the editing-session count as the oracle:

| Lever on the content | Ends the press under the finger | Keeps the keyboard |
|---|---|---|
| `.disabled(true)` | yes, every OS | no: UIKit resigns the field at once, and it never comes back |
| `allowsHitTesting(false)` | no | no: resigned, then re-focused when hit-testing returns (the keyboard flickers) |
| GestureMask `.none` | 17.5 yes; 18.6 / 26.5 / 27.0 no | yes |
| overlay shield | no (new touches only) | yes |
| high-priority zero-distance drag, `.gesture(pan)` | no | — |

So the gate (`Render/ContentGate.swift`, `ContentGatePolicy`) uses `.disabled` for the press only while nothing is edited, and the
mask while something is: right on 17.5, a gap from 18. DBG-s3b's own conclusion was that only a UIKit-level touch cancel reaches
the press, and that the library could not use one. Since then the user's rule (D74, 2026-11-02, `docs/claude-memory/feedback-parity-without-appeal.md`)
settled that question: when pure SwiftUI cannot give parity, a UIKit route scoped to the one case, at 100 % coverage, is the fix,
and SPEC S2 already carries four such amendments (D31, D88, D60, D101–D103). This design is that route for this case.

Why no SwiftUI lever can work, from what is measured since: SwiftUI carries every gesture of a hosting view on one UIKit recognizer
(`docs/claude-memory/swiftui-gesture-priority-facts.md`, UIKITPAN-s5), so nothing outside SwiftUI can end the Button's press
without also ending ZTron's own `DragGesture`; inside SwiftUI only `isEnabled` ends a press on 18+, and it reaches the edited
field too. The only mechanism that ends the press, keeps the keyboard and keeps the drag is native's own: a UIKit recognizer that
owns the drag and cancels the view's touches when it begins.

## 2. What exists to build on

- **D60's UIKit pan path** (`Gesture/UIKit/UIKitPanRecognizer.swift`, `UIKitPanCore.swift`, `UIKitPanPath.swift`, design
  `UIKIT-pan.md`): a `UIPanGestureRecognizer` per opted-in view, installed through `UIGestureRecognizerRepresentable` (API iOS 18,
  used from 26 for N) with `cancelsTouchesInView = false` ("D11's `.disabled` still guards content controls"), the V ctl delegate
  (simultaneous only with `scrollArbitrationGestureName` recognizers; `UIControl` recognizers must fail first; touches on a
  `UISlider` / `UISwitch` refused), the pure core (cones, direction, raw states, F1, second finger, swallow, decline), the D31
  observer feeding it while the path is active, and the SwiftUI pan and observer attached but disabled meanwhile
  (`GatedGestureAttach`'s `uikitPan`). `ZTronDragPathSelector.select` picks the path per body; `UIKitPanAttach` builds the
  gesture only for a view that latched `.inNativeScrollView` (`shell` non-nil, constant per view, S4). The user's D60 answer
  (2026-10-27, Orchestration item 14): opt-in, "a view without it builds no UIKit object".
- **D121's engagement rule** (`PanSession.start`, item 132; on `claude/item132-diagonal-offset`, not on `main` yet: the wheel picker handoff's steps 1–3 merge it first): the content starts to follow at the first sample whose travel along an
  axis it can move on reaches 10 pt, failing on 27.0 beyond 60° off a one-axis view's axis. `PanCoordinator` calls
  `state.beginDragging()` (and so the gate's `.disabled`) at that first real movement, not at the recognition. That is also
  `UIScrollView`'s pan begin, hence the moment native cancels the press.
- **Two custom `UIGestureRecognizer` subclasses already in scope**: `UIKitTouchObserverRecognizer` (D31 / D88) and
  `ControlClaimRecognizer` (D101–D103), both touch observers with their own state machines. `UIGestureRecognizerRepresentable`'s
  `Context.converter` gives SwiftUI-space locations, so a recognizer attached through it needs no anchor view.
- **`TextEditingMonitor`** (`Render/TextEditingMonitor.swift`): whether a text input is being edited, from UIKit's public
  notifications by name, polled per evaluation.

## 3. The rule (proposed D123)

### 3.1 Statement

On iOS 18 and later, while a text input is being edited, a `ZTronScrollView` whose drags are on the SwiftUI path and whose zoom
is disabled (limits 1…1, the default) carries its drags on a UIKit recognizer of its own that cancels the view's touches when the
content starts to follow the finger (D121's engagement). The press that began under the finger ends there, as under
`canCancelContentTouches`; the keyboard stays, because no field is disabled or hit-test-blocked; the drag goes on. Everything else
about the drag is the UIKit path's as built (D60): recognition, the nested owner ask (S12), the slider route and the control
claim (their recognizers run first), the pickers' decline, D121's offsets, the release. When nothing is edited, or on 17.x, the
gate's levers are unchanged (`.disabled` ends the press on 17+ when nothing is edited; the mask on 17.5 while editing).

### 3.2 The recognizer

One custom `UIGestureRecognizer` subclass (`Gesture/UIKit/EditingPanRecognizer.swift`, working name), attached on 18+ through
`UIGestureRecognizerRepresentable` in `.gesture(_:)` on the viewport, as `UIKitPanGesture` is:

- It observes its touches itself: `touchesBegan` is the core's touch-down (location, count, time), `touchesEnded` / `Cancelled`
  the sequence's end. No separate D31 observer and no anchor `UIViewRepresentable` for this route (PICKER-default-on §3 item 1: a
  representable view in an animated subtree turns the off-main renderer off, +0.4–0.6 ms a frame).
- Its translation is the finger's displacement from the touch-down, so the core reads `direction` and `translation` as one value:
  F1's hysteresis correction is zero on this route (the shell's `firstTranslation` is for `UIPanGestureRecognizer`'s bent value).
- **Its `.began` is the engagement.** It stays `.possible` while the session waits (the samples still reach the core and the
  session through the shell, as today's UIKit path does, so a shallow diagonal engages when its axis reaches 10 pt), goes to
  `.began` in the `touchesMoved` whose sample engaged the drag (read back from the coordinator after the sample is handled), to
  `.changed` after, to `.ended` at the lift, to `.failed` when D121's cutoff fails the drag or the owner ask gives it away, and to
  `.cancelled` with the touch. `cancelsTouchesInView = true`: UIKit cancels the hosting view's touches at `.began`, which is the
  only thing in the design that ends the press. A plain `UIPanGestureRecognizer` cannot do this: it begins 10 pt along the drag
  whatever the angle (a horizontal drag on a vertical view would cancel a press native never cancels, and a 50° drag would be
  cancelled before native does), and `gestureRecognizerShouldBegin` can refuse only once, so a drag refused at 50° could never
  begin when its axis reaches 10 pt as native's does.
- `maximumNumberOfTouches` 1; a second finger ends the sequence as the core says today (`touchCountChanged`); `delaysTouchesBegan`
  false; `name = scrollArbitrationGestureName`; the shell's V ctl delegate unchanged (so a drag that starts on a `UISlider` /
  `UISwitch` is theirs, and the slider route and control claim keep their order).
- Nothing per frame: one state write per touch sample while a drag is in flight, as today's UIKit path.

### 3.3 Selection, latching, scope

- `ZTronDragPathInput` gains `editingText` (from `TextEditingMonitor.shared.isEditing`) and `zoomEnabled`; `select` returns
  `.uikitPan` (editing route) when `osMajor >= 18`, `editingText`, `!zoomEnabled`, the view is on the SwiftUI path otherwise (not
  yielding, not the sheet proxy, not inside a native vertical `ScrollView` below 26: see scope), and the sheet detector sees no
  sheet. A view already on D60's N path keeps it and sets `cancelsTouchesInView` on its `UIPanGestureRecognizer` per sequence to
  `editingText && !zoomEnabled` (read at touch-down), so the press ends there too while editing.
- **Latched per sequence.** UIKit cancels a recognizer whose `isEnabled` flips while it tracks a touch, and SwiftUI cancels a
  drag whose attach flips under a finger. The route is decided at a sequence's first touch-down and held to its end
  (`ZTronDragPathState` keeps `editingRoute` until `sequenceFinished`); a change of `isEditing` while a touch is down applies at
  the next touch-down. Editing ending mid-drag (an app that dismisses the keyboard on scroll) therefore keeps the UIKit route for
  that drag; editing beginning mid-drag cannot happen (the field is focused by a touch that has ended).
- **Who tells the adapter.** The monitor is polled today. It gets one subscriber list: each `ZTronDragPathState` registers at its
  first body and is told on begin / end (when nothing of its view is tracked), and publishes once, as it does for the N detector.
- **Structure constant per view (S4).** `UIKitPanAttach` builds the gesture when the view is eligible at its first body (18+, zoom
  disabled, not opted into N), not only when it latched N; `isEnabled` follows the path. The `if let shell` branch never flips,
  the content keeps its identity, no content body runs.
- **Scope, and what stays as today (documented, each with its reason):**
  - 15–17: no `UIGestureRecognizerRepresentable`. 17.5 is right through the mask; 15 / 16 unverified (DBG-s3b Open 3, M1 lane).
  - A zoomable view while editing: `cancelsTouchesInView` cancels the first finger for the view at `.began`, so SwiftUI's
    `MagnificationGesture` would never see a pinch that starts by adding a finger to a drag (D29's hand-off). Native zooms there.
    The gap stays for zoomable views while editing, until a UIKit pinch on this route is designed; most forms and lists are not
    zoomable.
  - Inside SwiftUI's own vertical `ScrollView`: a UIKit pan there competes with the page's `UIScrollView` where the SwiftUI path
    today shares (18.x–25, D46 / D47) or takes (26+, `docs/claude-memory/ztron-in-native-scrollview-26.md`) the drag. The route
    stays off there on every OS; the detector (`bounds(of: .scrollView(axis:))`, API 17+) runs on 18+ for this. A view opted into
    N carries the flag on N's pan (§3.3 first bullet).
  - In a sheet: the proxy path (D87, gate off today) and the yield own the drag; the route stays off while the sheet detector
    reports a sheet. The proxy's `UIScrollView` is native and cancels content touches itself when the gate is on.
  - Nested ZTron views: each eligible view carries its own recognizer; both are named, so they recognize together and the nested
    arbiter decides as on the N path. Measured in the spike (§4) before the scope is final.

### 3.4 The gate while editing

`ContentGatePolicy` is unchanged in shape: while editing it keeps the shield for new touches (a catching touch, a touch during a
deceleration) and the mask for the press (17.5). On the editing route the press is ended by the recognizer, so the mask's `.none`
is redundant there and harmless; it stays, so 17.5 and a view outside the route behave as today.

### 3.5 SPEC and docs

- SPEC S2: a fourth D60 scenario, written as the N amendment is: "the editing route (D123): on iOS 18+, while a text input is
  being edited, a view on the SwiftUI path with zoom disabled carries its drags on one custom `UIGestureRecognizer`, installed
  through `UIGestureRecognizerRepresentable`, that cancels the view's touches at the content's first movement; default on; built
  at the view's first body on 18+; no `UIView`, no class walk". The D60 sentence "a view without it builds no UIKit object"
  becomes "…builds no UIKit view; on 18+ every eligible view builds one recognizer object".
- SPEC S12 l.1039–1043: the gap sentence becomes the rule, with the three residual cases listed. Parity row 69: "full on 18+ for
  non-zoomable views; 17.5 full; residuals listed". `UIKIT-pan.md` gets a §12 for the route. `Orchestration.md`: item 135, D123.

## 4. Spike first (S1, one UI lane, 18.5 / 26.5 / 27.0 ZTron and native, 17.5 for the mask baseline)

Demo-only probe behind a launch argument (`-ZTronEditingProbe`), on `PanScreen` with `-ZTronPanField` (the field outside the
scroller) and a variant with the field inside the content; the Info line's `edit=` and `button.fired` are the oracles, plus the
D121 offsets:

| Row | Drag while editing | Native | Expected with the route |
|---|---|---|---|
| E1 | 150 pt up from a Button | scrolls, no fire, `edit=1/0` | the same |
| E2 | 60 pt right from a Button (vertical list) | no scroll; fires if the lift is inside the Button; `edit=1/0` | the same (no `.began`) |
| E3 | 60 right / 40 up from a Button | scrolls 30 (D121), no fire | the same, `.began` at y = 10 |
| E4 | a catch of a fling, then 150 up from a Button | no fire, keeps the keyboard | the same |
| E5 | 150 up from a `Toggle` / `Slider` thumb (plain view) | 18.5: scrolls / the control's (D119 numbers) | unchanged by the route |
| E6 | nested: a horizontal swipe from a Button in a carousel page, the list edited | pages, no fire | the same |
| E7 | a drag while a second finger lands (non-zoomable view) | the drag ends as today | the same |
| E8 | the same rows on a zoomable view | scrolls, no fire, pinch works | the gap stays (scoped out); record the pinch |

Decisive questions: (a) does `cancelsTouchesInView` on a representable recognizer end the Button's press (E1), and does it keep
the keyboard; (b) does the disabled SwiftUI pan stay out of the way (no cancel of ours); (c) does E2 keep native's "no begin";
(d) cost: `scripts/cost` kit's drag rows for a non-zoomable list, editing on and off, against the tip and against native: total
≤ native (user rule 2026-11-07), and the first-body allocation once per view. If (a) fails on the representable route, the
fallback is the window route (D60's 15–17 shape with the hit route's `receives(hitView:location:anchor:)`), whose covered-by-bars
limitation then applies; if both fail, item 135 is recorded as impossible without private API, with the spike's evidence, per D77's
pattern.

## 5. Tests (build)

- Unit, host-run where possible: the recognizer's state machine on a real `UIWindow` (D33 precedent, `EditingPanRecognizerTests`):
  `.possible` through waiting samples, `.began` at the engaging sample, `.failed` on the 27.0 cutoff and on an owner ask lost,
  `.cancelled`, the second finger; the shell's per-sequence `cancelsTouchesInView` for N views; `ZTronDragPathSelector` rows for
  every scope line of §3.3 (editing × zoom × OS × nesting × sheet × native page); the latch (`isEditing` flips while a touch is
  down apply at the next touch-down); the monitor's subscribers. `scripts/coverage-uikit.sh` lists the new file: 100 %.
- UI (`PanUITests`, 18.5 / 26.5 / 27.0, and 17.5 for "unchanged"): `testPanStartingOnAButtonWhileATextInputIsEditedScrolls` loses
  its `XCTExpectFailure` and asserts `button.fired == 0` and `edit=1/0` on every OS; new rows E2–E7 as `PanUITests` or
  `UIKitControlsUITests` rows with native twins on `ControlsScreen`'s `-ZTronControlsWrap native` (Button, Toggle, TextField; give
  its Button a `button.fired` counter if it has none); the existing editing rows
  (`testDragKeepsFocusedTextField`, `testFlingKeepsFocusedTextField`, `testAnimatedScrollKeepsFocusedTextField`, the wrappers) stay
  green: the route adds nothing while no finger drags.
- The whole demo UI suite (the memory rule for any `GestureAttach` / `PanGestureAdapter` change), default lane, 17.5 / 18.5 /
  26.5 / 27.0; `UIKitPanUITests` on 26.5 / 27.0 (the N flag); `scripts/check-uikit-scope.sh`.

## 6. Risks

- SwiftUI may treat a representable recognizer's `cancelsTouchesInView` specially (§4 (a)): the fallback is the window route.
- Evidence against (a), to weigh in the spike: SHEET-parity §5 item 8, K13 (27.0): with D87's proxy `UIScrollView` as the drag source a
  drag from a SwiftUI Button fired it and scrolled 118 pt against 250 ("the press is SwiftUI's, not a `UIControl`'s"); the candidate
  there is ordering the hosting view's recognizers after the pan (`shouldBeRequiredToFailBy`). The spike measures that candidate too.
- The `.began`-at-engagement read-back couples the recognizer to the coordinator's synchronous handling of a sample; the shell
  already forwards every sample synchronously, so the engagement is known before `touchesMoved` returns.
- An app whose Button starts a drag and relies on the press firing while a field is edited: that is the gap, not a feature.
- Cost: one recognizer object per eligible view on 18+ at its first body; UIKit calls a disabled recognizer for no touch.

## 7. Decision for the user

1. Extend D60's exception to this default-on route on 18+ (§3.5's S2 text), amending "a view without it builds no UIKit object".
   The alternative is an opt-in (`ztronScrollUIKitPan(.whileEditingText)`), which leaves the default at the gap: the user's rule
   argues against it, so it is offered only as the fallback if §4 (d) fails on cost.
2. Accept the three residual cases of §3.3 as documented (zoomable views while editing; a native vertical page on 18.x–25; a sheet)
   or open each as its own item.

## 8. Order

0. The wheel picker handoff's steps 1–3 (items 131 / 132 merged: the route's `.began` is D121's engagement). 1. §4's spike (one
lane, demo only; it can run on the item 132 branch before step 0). 2. The user's answers to §7. 3. Build §3 with §5's unit rows and
the 100 % gate. 4. UI rows and the full suites. 5. SPEC S2 / S12, parity row 69, `UIKIT-pan.md` §12, Orchestration (item 135 fixed,
D123), handoff.
