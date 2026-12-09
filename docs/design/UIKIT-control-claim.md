# UIKIT-control-claim: a Slider or Switch in a ZTron view inside SwiftUI's `ScrollView`, iOS 15–25 (open item 47, option B)

Status: **accepted and built (D101).** The user chose "B2 with opt out" on 2026-11-16 (verbatim "Ok B2 with opt out"), which approves
§5 with its B2 clause; the opt-out is `ztronScrollUIKitPan(_:controlDrags:)` with `ZTronControlDrags.ancestorGestures` (S11). §5 is in
SPEC S2 with two clarifications made while building: the controls must be enabled (`isEnabled`, so a disabled control's drag stays
the page's, as native), and the gates line names the scope gate. Built per §4; §8 records what landed and what the lanes measured.
Before: design + measured spike rounds (2026-11-10, 2026-11-16; UIKITPAN-s5). The user chose option B on 2026-11-09 (verbatim "B"): a new, scoped S2 exception for the OSes
where D60's pan does not run, covering 17.5 AND 18.x; D60 keeps its approved "iOS 26+" wording. The spike lives on the local branch
`claude/uikitpan-claim-wip` (measurement only, never pushed or merged).

## 1. The defect, measured

A ZTron view sits in SwiftUI's vertical `ScrollView` (the demo's `UIKitControlsScreen`, topology `nativePage`); a horizontal
drag starts on a `Slider` inside it. On 17.5 and 18.5 the slider never moves (value 0) and the view does not scroll. Native target: a native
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

One `UIGestureRecognizer` subclass per opted-in view, installed on the window by a viewport-sized, non-interactive anchor in the
view's background, the same install pattern as D31's observer (`UIKitTouchAnchorView`).

- **Touch-down.** It fails unless the touch is the event's only one, lies inside the anchor's bounds (the ZTron viewport), and its
  hit view, or one of that view's first four superviews, `is UISlider || is UISwitch` (public UIKit control types, the ones D60's
  delegate checks). A slider's hit view is the `UISlider` itself; a `Toggle`'s is a plain `UIView` three levels inside the
  `UISwitch` (measured on 17.5 and 18.5), hence the short walk (§3.3), with one level of margin for the OSes not measured.
- **Direction, at 4 pt.** It stays possible until the touch has moved 4 pt from where it went down (window coordinates), then
  recognizes only if the move is mostly horizontal (|dx| > |dy|) and the view cannot scroll horizontally; otherwise it fails. A touch
  that ends or is cancelled first fails it. One decision per sequence. Recognizing at touch-down instead also claimed a 60° diagonal:
  on 17.5 that moved the slider (23) where native scrolls the nested view (y 120) and today's ZTron view does too (y 121), so the
  claim waits for the direction (D74).
- **What it stops.** `cancelsTouchesInView = false`, no delays: the control keeps every touch. `canBePrevented(by:)` is false.
  `canPrevent(_:)` is true only for a recognizer whose `view` is a `UIScrollView` that cannot scroll horizontally
  (`contentSize.width <= bounds.width + 0.5 && !alwaysBounceHorizontal`, public properties). Measured, those are the page's
  `UIScrollViewPanGestureRecognizer` and `UIScrollViewDelayedTouchesBeganGestureRecognizer`: the page's pan stops taking the drag,
  and its delayed touches reach the control at once. SwiftUI's recognizers (`UIKitGestureRecognizer` on 17.5,
  `UIKitResponderGestureRecognizer` on 18.5), the window's system gates and every horizontally scrollable scroll view (a pager, a
  carousel) are never stopped: they run as without the claim. Preventing everything (UIKit's default) gave the same slider cells
  (§3.2), but it would also stop the switch's own recognizers (§3.3), SwiftUI's recognizers and the system gates for the sequence;
  the narrow set is the one proposed. No simultaneity is declared; with `canPrevent` this narrow, every other recognizer proceeds
  as today. Option B2 (§7) adds one stop for a claimed switch only: SwiftUI's recognizer on the hosting view (§3.4).
- **Scope.** Built only in a view whose latched `ztronScrollUIKitPan(_:)` set holds `.inNativeScrollView`, only where D60's N
  cannot run (`!ZTronDragPathSelector.nativePageSupported`: iOS 15–25, or any OS with an older SDK), and only in the outermost
  `ZTronScrollView` of its tree (`outerProbeHub == nil`, like the picker probe: an anchor inside a nested ZTron view broke that
  view's drags, PICKER-s2 §5.1). The opt-in is an environment value (`\.ztronUIKitPan`), so applied at or above the outermost view
  it reaches that view; applied to a nested view only, no claim is built (the docs say where to apply it, as for the picker
  modifier; row 3 of §4 measures it). Constant per view (the set is latched, the gates are static, the tree position is fixed per
  identity), so the structure never flips (S4). No detector: outside a native vertical scroll view no scroll view it may stop
  holds the touch, and every plain-topology cell measured identical to today (§3.2, §3.4).
- **Pure part.** `Gesture/UIKit/ControlClaimCore.swift`, UIKit-free like `UIKitPanPath.swift` and `TouchObserverCore.swift`: the
  touch-down rule (touch count, in viewport, control depth), the direction rule (dx, dy, can scroll x) and the prevention rule (is a
  scroll view, content and bounds widths, horizontal bounce), unit-tested on every OS. The UIKit shell forwards public values to it
  (100 % gate as D31 / D60).
- **Per-frame cost:** none. Touch-time only: a walk of at most four steps at touch-down and one comparison per move until the
  decision; nothing runs while scrolling or at rest.

## 3. Measured

### 3.1 First spike: claim at touch-down, everything prevented (2026-11-10)

Wired after `UIKitObserverAttach` in `PanGestureAdapter` (`scenarios.contains(.inNativeScrollView) && osMajor < 26`), the slider
row's strict expected failure removed. Preferred lanes: `UIKitPanUITests` 12 pass + 3 skipped (26+ only), slider strict pass, on
17.5 and 18.5; `MixedTopologyUITests` 7 / 7; `UIKitControlsUITests` 21 / 21 on 17.5, 18 / 21 on 18.5 (the 3 wheel `Picker` rows that
fail on main too).

### 3.2 Rules compared (2026-11-16, `ClaimDiagUITests`, preferred lane, 17.5 and 18.5)

One launch per cell, 121 cells per OS. S = slider value moved (76 = full drag), T = 1 when the switch ends on, y = the inner view's
offset. The page's offset is not in these tables: in this layout the demo's reader returned 0 by construction (it took the page,
which holds the wheel picker, for the inner scroll view), so it is remeasured with the fixed reader in §3.5. Drags start on the slider's thumb (0.1 of its width) or on the switch, after a 0.05 s
press unless "hold" (0.5 s), slow unless "fast". Native = a native `ScrollView` nested in the native page; today = the ZTron view in
the page, claim off. Where the two OSes differ, the cell gives 18.5 / 17.5.

| cell | native | today | claim at touch-down | claim at 4 pt (proposed) |
|---|---|---|---|---|
| sH: 0.1 → 0.8 of the width | S 76 | **S 0** | S 76 | S 76 |
| sHfast: 220 pt | S 66 / 67 | **S 0** | S 66 / 67 | S 66 / 67 |
| sHhold: 220 pt | S 66 / 67 | S 66 / 67 | same | same |
| sD30: 130 × 75 pt | S 39 / 40 | **S 0, y 5 / 70** | S 39 / 40 | S 39 / 40 |
| sD60: 75 × 130 pt | S 0, y 120 | S 0, y 1 / 121 | **S 22 / 23** | as today |
| sV: 150 pt up | S 0, y 140 | S 0, y 0 | as today | as today |
| sVfast | S 0, y 480 | S 0, y 0 | as today | as today |
| sVhold | S 0, y 0 | S 0, y 0 | same | same |
| tTap | T 1 | T 1 | same | same |
| tH: 60 pt | T 1 | T 1 / **T 0** | as today (never claimed) | as today (never claimed) |
| tV: 150 pt up | T 1, y 140 | T 0 / T 1, y 0 | as today | as today |

- The claim at 4 pt moves only the bold "today" cells, each to its native value, and no other cell, on both OSes.
- Both prevention sets, everything or vertical-only scroll views (`-ZTronClaimScope uiscroll`), gave identical cells for both rules.
- The plain topology (no page) is identical to today under every rule and set, on both OSes.
- The switch was never claimed: its hit view is a plain `UIView` whose superview is a plain `UIView` (claim log), so `is UISwitch`
  failed on the hit view. §3.3 measures the walk.

### 3.3 The switch walk (2026-11-16)

The `UISwitch` is the hit view's third superview on 17.5 and 18.5 (claim log `walk depth=3`). The switch tracks with its own
`UIPanGestureRecognizer` and `UILongPressGestureRecognizer`, on its private visual element: UIKit asked the claim whether it prevents
them, and the narrow set answered no. UIKit's default (prevent everything) would have stopped the switch's own recognizers, which is
the second reason for the narrow set. `testToggleWalkCells`, 4 pt rule, narrow set, walk; 18.5 / 17.5:

| cell | native | today | claim |
|---|---|---|---|
| tTap | T 1 | T 1 | T 1 |
| tH: 60 pt slow | T 1 | T 1 / **T 0** | T 1 |
| tHfast: 60 pt fast | T 1 | T 1 / **T 0** | T 1 / **T 0** |
| tV: 150 pt up | T 1, y 140 | T 0 / T 1, y 0 | as today |

The plain topology is identical to today on both OSes. The walk fixes the slow drag on 17.5 and changes nothing on 18.5; a fast
flick on 17.5 stays off (§3.4).

### 3.4 The 17.5 fast flick on a switch (2026-11-16, `testToggleFastCells`, 17.5 only)

- Repeats: tHfast is T 0 twice with the claim (narrow set), T 0 today, T 1 native nested, T 1 in a plain ZTron view.
- Preventing everything with the walk: tTap T 1, **tH T 0** (the slow drag the narrow set fixes breaks: the claim stopped the
  switch's own pan and long press, log `canPrevent … UISwitchModernVisualElement -> 1`), tHfast T 0, tV T 1. Confirms the narrow set.
- Making the page's own `panGestureRecognizer` wait for the claim (`shouldBeRequiredToFail(by:)`) changed no cell on 17.5 or
  18.5 (12 control cells each, identical to the claim without it): the page's pan is not the cause. Dropped.
- Mechanism (`testFlickStateCells`, the states of every recognizer on the touch, logged at the claim and each move): in the page,
  SwiftUI's recognizer on the hosting view (`UIKitGestureRecognizer`) begins at the second touch sample of the fast flick, while
  the switch's own pan is still possible (the first sample, 11.3 pt, recognized only the switch's long press), and the switch's
  recognizers drop out: T 0. In the slow drag the switch's pan begins in the same sample as SwiftUI's recognizer and survives: T 1.
  In a plain ZTron view SwiftUI's recognizer is not on the touch at all, and the switch's pan begins at the first sample: T 1.
- Candidate "host stop" (`testHostStopCells`): for a claimed switch only, also prevent the recognizers whose view is an ancestor
  of the anchor and is neither a `UIScrollView` nor the window, that is SwiftUI's recognizer for the hosting view
  (`UIKitGestureRecognizer` on 17.5, `UIKitResponderGestureRecognizer` on 18.5), never the switch's own. Page: tTap T 1, tH T 1,
  **tHfast T 1 twice on 17.5** and on 18.5, tV as before (T 1 / T 0, the page scrolls oy 140 with the fixed reader). Plain: every
  cell as before. Its cost: while a claimed switch drag runs, the app's own SwiftUI gestures in that hosting view get nothing
  (they all ride that recognizer); §3.6 compares an ancestor `.simultaneousGesture` drag with native.

### 3.5 The page, with the fixed reader (2026-11-16, `testPageCells`; claim = 4 pt rule, narrow set, walk)

oy = the page's offset (`NativeScrollProbe.page()`, §6 item 2). 18.5 / 17.5 where they differ; native as in §3.2 (its page stayed at
0 in every cell: there the reader was right, the inner scroll view is a separate candidate).

| cell | native | today | claim |
|---|---|---|---|
| sH / sHfast / sD30 | S 76 / 66–67 / 39–40, oy 0 | **S 0** (sD30: y 5, oy 65 / y 70, oy 0) | S 76 / 66–67 / 39–40, oy 0 |
| sHhold, sVhold, tTap | as today | as native | same |
| sV / sVfast | S 0, y 140 / 480 (the inner view) | S 0, oy 140 / 480 (the page) | same |
| sD60 | S 0, y 120 | S 0, y 1 oy 120 / y 121 oy 0 | same |
| tV | T 1, y 140 | T 0 / T 1, oy 140 | same |
| page drag from a filler (pV / pVfast) | — | oy 140 / ≈ 480 | same |

The claim moves the three bold cells to native and no other cell. Vertical drags that start on a control scroll the page, as parity
row 64 says for every drag that starts on the view below 26 (native scrolls the inner view): unchanged, outside item 47.

### 3.6 An app drag gesture above the page (2026-11-16, `testAncestorCells`)

`-ZTronControlsAncestorDrag` puts an app gesture, `.simultaneousGesture(DragGesture(minimumDistance: 10))`, on the container of the
page (attached only under the flag). a = its `onChanged` fired, e = its `onEnded` fired.

| cell | native | today | claim | claim + host stop |
|---|---|---|---|---|
| sH, 17.5 | S 0, a e | S 0, a e | **S 76, a** | **S 76, a** |
| sH, 18.5 | S 0, a e | S 0, a e | **S 76, —** | **S 76, —** |
| tH, 17.5 | T 0, a e | T 0, a e | **T 1, a** | **T 1, —** |
| tH, 18.5 | T 1, a e | T 1, a e | T 1, a e | T 1, a e |
| tHfast, 17.5 | T 0, a e | T 0, a e | T 0, a e | **T 1, a** |
| tHfast, 18.5 | T 0, a e | **T 1**, a e | T 1, a e | T 1, a e |
| page drag from a filler | a e | a e | a e | a e |

With an app drag gesture above, native gives the drag to the app's gesture and the control does not move; today's ZTron matches
it (18.5's fast flick aside). The claim reverses that: the control moves, and the app's gesture is cancelled after its first changes
(17.5) or never fires (18.5 slider). UIKit sees one SwiftUI recognizer per hosting view, whatever gestures ride it, so the claim
cannot tell the app's gesture from the ZTron view's own: no rule measured keeps both setups native (§7).

## 4. Implementation plan (after approval)

1. `Gesture/UIKit/ControlClaimCore.swift` (pure), `Gesture/UIKit/ControlClaim.swift` (recognizer, anchor view, representable,
   attach), wired in `PanGestureAdapter` beside `UIKitObserverAttach` for the outermost opted-in view below N.
2. Unit: `ControlClaimCoreTests` (the three rule tables); a shell test like `UIKitPanShellTests` for the recognizer's states and
   `canPrevent`.
3. UI rows below 26, strict, opted in, native baselines first (D74): the §3.2 / §3.3 cells in the page (the slider row exists: its
   strict expected failure becomes a pass), a Button tap and drag (unchanged), a second finger on the slider (never claimed), a slider
   in a horizontal ZTron carousel in the page and in a ZTron view nested in a ZTron view in the page (outermost-only install), a slider
   in a page in a sheet and in a `TabView(.page)`; forced and `--uikit` lanes.
4. The §3.6 cells as UI rows (an app drag gesture above the page, native baselines first): with the opt-out (§7) they must equal
   native; without it they are the documented divergence.
5. The whole demo UI suite on 17.5 / 18.5 / 26.5 / 27.0 (preferred, forced, `--uikit`), `scripts/coverage-uikit.sh`,
   `scripts/check-uikit-scope.sh` widened to the new files. Parity row 64 and SPEC S12 (and S11 for the opt-out) gain the
   below-26 text.

Risks:

- 15.x / 16.x cannot run on this Mac (M1 lane pending): the switch's hit depth and SwiftUI's `Slider` being a `UISlider` there are
  assumed, not measured. On 15–16 the D31 observer is the view's own window recognizer; the claim sits beside it.
- A horizontal ZTron view nested in the outermost one: the claim reads the outermost view's axes, so a horizontal drag on a slider in
  an inner carousel is claimed. Only the page's pan stops; the carousel and the slider then arbitrate as in a ZTron-only nesting.
  Row 3 measures it against native (a native carousel in a native page takes the drag: slider 0). If they differ, the nested views
  report their axes through the hub, as the picker probe's members do.
- The 17.5 large-only-sheet effect of a UIKit view in a pager page in a sheet (memory) applies to any representable: row 3's sheet
  and pager cases check it.
- D87's sheet proxy (unmerged: an invisible `UIScrollView` per view in a sheet) is a vertical-only scroll view for a vertical view,
  so a claimed drag also stops the proxy's pan. A native vertical pan does not begin on a mostly horizontal drag anyway, so this
  should change nothing; row 3's sheet case runs again once D87 lands.

## 5. SPEC S2 exception text (draft for the user; not applied)

> - **Amendment 2026-11-xx (user, open item 47, option B): the control claim below D60.** Design `docs/design/UIKIT-control-claim.md`.
>   - **Opt-in, same set as D60.** Only a view whose latched `ztronScrollUIKitPan(_:)` set holds `.inNativeScrollView` builds it, only
>     where D60's N cannot run (iOS 15–25, or an app built with an SDK older than iOS 26), and only when no `ZTronScrollView` encloses
>     it. Constant per view.
>   - **Allowed in `Sources/ZTronScrollView/Gesture/UIKit/`:** one `UIGestureRecognizer` subclass per such view, installed on the
>     window by a non-interactive anchor `UIViewRepresentable` in the view's background (D31's pattern):
>     - at a sequence's touch-down it fails unless the touch is the only one, lies in the view's viewport, and its hit view or one of
>       that view's first four superviews `is UISlider` or `is UISwitch` (a superview walk allowed for this check only);
>     - after 4 pt of travel it recognizes only if the travel is mostly horizontal and the view cannot scroll horizontally, else it
>       fails;
>     - it cancels and delays no touches and cannot be prevented. It prevents only recognizers whose `view` is a `UIScrollView` that
>       cannot scroll horizontally (its public `contentSize`, `bounds` and `alwaysBounceHorizontal`, read for this check only): the
>       page's pan and its delayed-touches recognizer. SwiftUI's recognizers and every other one run as without it;
>     - [B2 only] when the claimed control is a `UISwitch`, it also prevents the recognizers whose `view` contains the anchor
>       (`anchor.isDescendant(of:)`, allowed for this check only) and is neither a `UIScrollView` nor the window: SwiftUI's
>       recognizer for the hosting view, never the switch's own.
>   - **Gates.** 100 % kind-0 regions, lines and functions (`scripts/coverage-uikit.sh`); the scope gate lists the files.
>   - **Still forbidden:** everything D60's amendment forbids (`UIHostingController`, matching recognizers by class or private name,
>     other superview or class walks, private API), and `UIScrollView` beyond the read above.

## 6. Found while measuring (not item 47; the claim changes none of them)

1. **A vertical drag that starts on a control does not scroll a plain ZTron view.** On a `Slider`'s thumb (17.5, 18.5): y 0 where
   native scrolls (y 140 slow, 480 fast), and a 60° diagonal from the thumb moves the slider (22 / 23; native scrolls, y 120). On a
   `Toggle` (17.5 only; 18.5 scrolls, y 140): y 0 where native scrolls (y 140). Native gives its scroll view 150 ms
   (`delaysContentTouches`) before the control tracks; after a 0.5 s press native does not scroll either, which matches. Not
   measured on 26+. A new open item (66 is the lowest number free on every branch today).
2. **The page offset reader of `UIKitControlsScreen` read 0 in `nativePage`** (U4's harness): the page holds the wheel picker, so
   `NativeScrollProbe.read()` took it for the inner scroll view and reported the outer as zero. `UIKitPanUITests`' "the page does
   not scroll" checks in that layout (slider, wheel, filler rows) held by construction. Fixed on the main branch with
   `NativeScrollProbe.page()` and a sanity row (`testPageDragScrollsThePage`), commit ca8b44a: the five controls rows pass on
   17.5 / 18.5 / 26.5 / 27.0, the page drag reads oy 140 on each, and the 26+ rows keep oy 0 with a reader that moves. Below 26 the
   filler drag scrolls the page (oy 190), as row 64 says.
3. **17.5: a horizontal drag on a `Toggle` in the page does not switch it** (native and 18.5 do). The walk fixes the slow drag
   (§3.3); the fast flick needs the host stop (§3.4).
4. **With an app drag gesture above it, native's nested `ScrollView` does not move a `Slider` (17.5, 18.5) or a `Toggle` (17.5)**:
   SwiftUI's recognizer takes the drag for the app's gesture (§3.6). Native behaviour, recorded for the parity matrix.

## 7. Options for the user (no rule measured keeps every setup native)

- **B: the claim as drafted in §5 without the host stop.** No app drag gesture above the view (the usual case): every measured
  cell native on 17.5 and 18.5 except the 17.5 fast flick on a `Toggle` (stays off, as today; native switches it). With an app drag
  gesture above the view: the Slider (and the 17.5 Toggle's slow drag) takes the drag where native gives it to the app's gesture.
- **B2: B plus the host stop (§5, marked).** Also fixes the 17.5 fast flick (2 / 2), so every measured cell of the usual case is
  native. With an app drag gesture above the view, the switch's fast flick on 17.5 also goes to the switch (native: the app's).
- **Either, plus an opt-out for apps with a drag gesture above the view** (a `ZTronUIKitPan` member or a parameter of
  `ztronScrollUIKitPan(_:)`, name to be decided, SPEC S11): such an app keeps today's behaviour, which equals native there, so both
  setups can be native. One public API member more; the docs say when to use it.
- Not proposed: preventing every recognizer (breaks the switch, §3.4), claiming at touch-down (breaks the 60° diagonal, §3.2), the
  page-pan wait (no effect, §3.4).

Recommendation: B2 with the opt-out (the "contested behaviour → API option" rule: the default suits the usual case, the option
restores native for the other).

## 8. Built (UIKITPAN-s5, 2026-11-16 / 17)

**Code.** `Gesture/UIKit/ControlClaimCore.swift` (the rules), `Gesture/UIKit/ControlClaim.swift` (the recognizer, the anchor view
and its representable, the `ControlClaimOwner` the recognizer reports to), `ControlClaimAttach` in `PanGestureAdapter.swift` beside
`UIKitObserverAttach`, `ZTronDragPathSelector.claimsControls` (the outermost opted-in view below N, not under
`.ancestorGestures`), the opt-out `ztronScrollUIKitPan(_:controlDrags:)` with `ZTronControlDrags` (S11).

**Three clarifications of §5, made while building (in SPEC S2).** The controls must be enabled (`isEnabled`). The gates line names
the scope gate. "The view cannot scroll horizontally" includes a `ZTronScrollView` nested in it under the touch-down point: on 17.5
a slider in a horizontal ZTron carousel inside the outermost vertical view was claimed (slider 76, x 0; native: the carousel takes
the drag, slider 0, x 190). `PanCoordinator.scrollsHorizontally(under:)` now walks `NestedScrollArbiter.inner(at:)` once at
touch-down, from the views' own state, and the carousel keeps the drag (x 190, slider 0, as native).

**The drop rule (internal; S2 unchanged).** At 4 pt the claim tells its owner (`controlClaimed(under:)`). The owner and the views
nested in it under the touch-down point then drop the sequence's drag samples: D88's picker rule, where a caught motion settles and
a nested container passes over the inner view, and a pan that recognized in the same move ends like a cancelled touch. The flag
clears at `.dragEnded` or at the claim's reset (`controlClaimEnded()`): a pan that never recognized has no `.dragEnded`. Without the
rule, a claimed 30° drag moved the view 2–4 pt on 17.5 (native 0). In the page, SwiftUI's recognizer is on the touch (§3.4), and the
view's pan got its first samples before the slider's tracking ended them. With or without the axis walk's call the slip was the
same (A/B on 17.5: 2, 0, 0 without it; 2, 2, 2 with it).

**Tests.** `ControlClaimCoreTests`, `ControlClaimShellTests` (UIKit 26+ leaves a recognizer fed scripted touches in `.possible`,
so the state checks run below 26), `ControlClaimDeclineTests` (the drop rule on real coordinators and the nested arbiter),
`ControlClaimUITests` (native baselines first; layouts `plain`, `nativePage`, `nativePageNested`, `nativePageCarousel`; the §3.6
rows with and without the opt-out).

**Measured on 17.5, preferred.** After the drop rule (25b337c, 2026-11-17) `ControlClaimUITests` passes 13 / 13 on 17.5 and 18.5,
and 18.5 reads the same cells (S 39 / 66 where 17.5 reads 40 / 67). Key: S = slider, T = toggle, y = the ZTron view (native: the
inner `ScrollView`), x = the carousel, oy = the page, claimed = the claim began.

| row | native | claim |
|---|---|---|
| page sH / sHfast | S 76 / 67, y 0, oy 0 | S 76 / 67, y 0, oy 0, claimed |
| page sD30 | S 40, y 0 | S 40, y 2–4 before the drop rule, **y 0** with it (4 / 4 runs on 17.5 and on 18.5), claimed |
| page sD60 / sV | S 0, y 121 / oy 140 | same, not claimed |
| page tTap / tH / tHfast | T 1 | T 1 (tH, tHfast claimed) |
| plain sH / tHfast | S 76 / T 1 | same, claimed |
| nested sH / tH | S 76 / T 1 | same, claimed |
| carousel cH / sH | x 190 / S 0, x 0 | same, not claimed (the axis walk) |
| app drag gesture above the page, sH | S 0, the app's gesture began and ended | S 76, the app's gesture began, never ended (§3.6) |
| the same with `.ancestorGestures` | — | as native |

**Open: 17.x pager sheets (needs the user, S2 text).** The anchor is a platform view in the view's background. On 17.x, SwiftUI
makes a sheet large-only once a `TabView(.page)` page holds one (memory "SwiftUI 17.5 pager sheet large-only"; `SHEET-parity.md`
§5 item 10). `SheetParityUITests.testP2_pagerInSheetMediumTopUp` (pager of ZTron views in a medium sheet, drag up 250):

| 17.5 | top | UIKit detents |
|---|---|---|
| ours | 399 | large, medium |
| ours + `-ZTronSheetUIKitPanN` (the claim's opt-in) | **69**, selection still "medium" | **large** |
| native | 399 | medium, large |
| native + a SwiftUI `Slider` or `Toggle` in the page | 69 | large |

18.5 keeps both detents with the claim. Its P2 expansion to large happens without the opt-in too (top 72): the 18.x sheet sharing,
`SHEET-parity.md` P2, not the claim. On 15–16, D31's anchor is in every ZTron view already. A page with a Slider or Toggle is
large-only natively on 17.x, so the divergence is a page with the opt-in and no UIKit-backed control.

- **B (narrow):** build the anchor only while the view sits in SwiftUI's vertical `ScrollView`, on 17+. This is D60's own detector,
  `bounds(of: .scrollView(axis: .vertical))` in `onGeometryChange`, which runs only when the answer flips; it reads nothing in a
  `TabView` page, a `List`, a `Form` or a sheet. P2 becomes native. Two things are left:
  - the residual: a native vertical `ScrollView` inside a pager page in a sheet, holding an opted-in view, with no UIKit-backed
    control in the page;
  - an unmeasured case: the claim is no longer built in a `List` or a `Form`, where item 47 was never measured.
- **A (the hit-route host, full parity):** on 17.x no platform view in SwiftUI's content. A scene walk finds the window, and the
  anchor goes into the UIKit view under the viewport, outside SwiftUI's content (S1's route, D89). It needs a design and measurement
  round: the frame in `.scrollView` space against the `UIScrollView`'s coordinates, and the one-hop timing. The sheet proxy's shell
  that would host it is not on this branch.
- **C:** document it. This loses a native behaviour (D74).

**The user chose A (2026-11-17, "A now").** Designed and measured in §9.

## 9. Route A: no UIKit view in SwiftUI's content on 17.x (UIKITPAN-s5, 2026-11-17; the user chose "A now")

**The problem (§8, "Open").** The anchor is a platform view in the view's background. On 17.x SwiftUI makes a sheet large-only
once a `TabView(.page)` page holds one, so P2 with the claim's opt-in is large-only (top 69) where native keeps both detents.

**The route (A2: no anchor at all).** The claim needs a view in the hierarchy for two things only: to reach the window (the
recognizer lives there) and to give B2's host stop its ancestors. Neither needs a view inside SwiftUI's content:

- **The frame.** A pure SwiftUI leaf in the viewport's background, `onGeometryChange(for: CGRect)` of `.global`, stores the
  viewport's frame in a reference box. SwiftUI's `.global` is window space (S1 measured it in sheets, `SHEET-parity.md` §5
  item 3). No state, so no body runs; the action stores one `CGRect`.
- **The window.** One main-queue hop after the leaf appears, the recognizer goes on the key window of
  `UIApplication.shared.connectedScenes` (the first window if none is key). It leaves the window when the leaf disappears.
- **Touch-down.** The viewport test and the touch-down point come from the stored frame (window point minus the frame's origin).
- **B2's tip.** The host stop tests the recognizers whose `view` contains the tip: the deepest superview of the touch's hit view
  whose bounds hold the viewport's visible part. This is S1's walk, started from the touch instead of a hit test, so nothing is
  hit-tested and no view is inserted.
- Everything else is §8's code: the core, the 4 pt decision, the narrow prevention, the drop rule.

A1 (S1's hit route with the anchor view inserted into the hit host) was the first idea. It was dropped before measuring. It needs
a hit test one hop out of SwiftUI's update, an anchor frame kept in the host's space, and re-validation when the host leaves the
window. A2 needs none of them.

**Measured (17.5, preferred, spike `claude/uikitpan-claim-route-wip` 19eb3dd).**

P2 (`testP2_pagerInSheetMediumTopUp`, with the opt-in `-ZTronSheetUIKitPanN`):

| 17.5 | top | UIKit detents |
|---|---|---|
| the representable (§8) | 69 | large |
| route A | **399** | medium, large |
| route A, each page's view in a native vertical `ScrollView` (`-ZTronSheetPageNative`) | **399** | large, medium |
| the representable, same pages | 69 | large |
| native (§8) | 399 | medium, large |

The claim rows (`ControlClaimUITests`): every §8 cell reads the same under route A (S 76 / 67, sD30 S 40 y 0, sD60 y 121,
T 1, sV oy 140, nested 76 / 1, carousel x 190 / S 0, plain 76 / 1). §3.6's cells with an app drag above the page, three runs each
way: route A = the representable (sH S 76 a; tH T 1 —; tHfast T 1 a), so the opt-out still matters. Once, on the first test
after an install, route A read sH S 0 a e (the native outcome) and `testAncestorGestureWithoutTheOptOutGoesToTheControl` failed.
It did not come back: four more full-suite runs from fresh installs, two per route, pass 13 / 13 with S 76 a first. On 17.5 that is 1 of 6
route-A readings of that cell, against 0 of at least 7 with the representable.

The tip: every claimed touch found one, and it was never a `UIScrollView` (`claim.tip.view` 1 per claim). The switch rows pass
with it, so B2's host stop reaches SwiftUI's recognizer as before.

Per frame: in the sV row the page moved in 31 frames and the leaf ran 32 actions after the first motion. So the cost is one
transform and one stored `CGRect` per frame in which an ancestor moves (a page scroll, a pager swipe, a detent drag). The view's own
scrolling adds none, because the leaf sits in the viewport's background (sD60, y 121: 1 action, the first frame). The
representable runs nothing per frame.

The time (spike `RouteAFrameCostTests`, 17.5 simulator). 50 rows in SwiftUI's vertical `ScrollView`, each with one observer in its
background. 500 page steps of 1 pt, each a layout and a run-loop turn, 8 rounds in alternating order, paired medians against plain
backgrounds:

| observer per row | per row per page step | actions per step |
|---|---|---|
| route A's leaf (`.global` `CGRect`, stored) | 2.1 µs | 1 |
| a `Bool` from `.global`, never changing (the shape of D60's detector on 26+) | 1.6 µs | 0 |
| a `CGRect` in `.scrollView` space | 2.5 µs | 1 (the space moves with the scroll: no cheaper variant there) |
| `size` only (the shape of the view's own viewport observer) | 0.36 µs | 0 |

Most of the cost is SwiftUI keeping a position-dependent geometry read current, not the stored action. Route A has one leaf per
opted-in tree (the outermost view), so it adds about 2 µs per frame in which an ancestor moves. A page step of this harness costs
50–80 µs (3–4 %). D60's detector, accepted on 26+, is the same kind of read. The representable adds nothing. Nothing cheaper keeps
the frame current: the view's own observer reads `size` and the safe area only, so there is no position to reuse.

**18.5, route A forced (`-ZTronClaimRouteA`).** `ControlClaimUITests` 14 / 14, every cell as with the representable (S 39 / 66,
sD60 oy 120, T 1, the §3.6 cells sH S 76 —, tH and tHfast T 1 a e). So route A does not depend on 17.x, but 18+ has no pager-sheet
limit and the representable runs nothing per frame there.

**Which window.** The representable's anchor knows its window. Route A has to pick one, and a window scene's key window is right
only while one scene is in the foreground. With two scenes (iPad multitasking), the view may appear in the scene that is not key,
and its claim would then sit on the other scene's window: it misses its own drags and could claim a drag on a control there.
Rule: at the hop, exactly one foreground window scene, and in it the key window (or its only window), takes the recognizer.
Otherwise the view falls back to the representable, decided once at its first appearance. App extensions have no
`UIApplication.shared`, so they keep the representable too. Neither fallback is worse than today's code: both keep the claim, and
only the 17.x pager-sheet limit remains there.

**`.global` is window space.** This holds for SwiftUI-hosted roots and for sheets (S1; the rows above pass on it). A
`UIHostingController` embedded at an offset in a UIKit window would shift `.global` against the window. Landing adds a check: the
tip must exist (the hit view has a superview holding the viewport's visible part) and the touch must lie in that tip. When either
fails, the claim fails at touch-down: no claim, today's behaviour for that touch.

### 9.1 SPEC S2 text (draft for the user; not applied)

Appended to the D101 amendment's "Allowed" list:

- **Amendment 2026-11-17 (user, item 47 route A; D102): no UIKit view in SwiftUI's content on iOS 17.x.** Design
  `docs/design/UIKIT-control-claim.md` §9. On 17.x a UIKit view in a `TabView(.page)` page in a sheet makes the sheet large-only.
  There the claim builds no anchor:
  - a pure SwiftUI leaf in the view's background (`onGeometryChange`) stores the viewport's frame in SwiftUI's `.global` space.
    It holds no state, and does one transform and one stored frame per frame in which an ancestor moves;
  - one main-queue hop after the leaf appears, the recognizer goes on the key window (or the only window) of the one foreground
    window scene of `UIApplication.shared.connectedScenes`. It reads `connectedScenes`, `activationState`, `windows` and
    `isKeyWindow` only, and the recognizer leaves the window when the leaf disappears;
  - with several foreground window scenes, or in an app extension (an `.appex` main bundle), the view keeps the anchor
    representable, decided once at its first appearance;
  - at touch-down the viewport test and the touch-down point come from the stored frame;
  - B2's host stop tests the recognizers whose `view` contains the tip instead of the anchor. The tip is the deepest superview of
    the touch's hit view whose bounds hold the viewport's visible part (`convert(_:to:)`, a superview walk allowed for this check
    only). With no tip the claim fails.
  - The scope gate's pattern adds `UIApplication` and `UIWindowScene`. 15–16 (D31's anchor is in every view already) and 18+
    keep the representable.

### 9.2 Options for the user

1. **Route A on 17.x, as in §9.1 (recommended).** No UIKit view in SwiftUI's content on 17.x, as the user asked ("A now"). P2 is
   native, every claim cell is unchanged, and it costs about 2 µs per frame in which an ancestor moves, per opted-in tree.
2. **Route A only in sheets.** One hop after the leaf appears, D89's attribution decides: the scene walk to the topmost presented
   sheet, then a hit test of the viewport's centre into the sheet's root view. A view in a sheet keeps route A; any other view
   switches once to the representable, which drops the per-frame read outside sheets. The cost is more code: the attribution, and
   a one-time switch of the background host (the content's body does not run).

After the choice: build it with tests (`ControlClaimCore` gets the pure parts: the route, `locate`, the visible part, the tip
index, the window choice), run the full 4-OS demo UI matrix and the coverage gate, then report.

**The user chose option 2 (2026-11-17, "Only in sheets"; D102).** Built in §9.3. The SPEC S2 text is §9.1 with the attribution
and the anchor outside sheets (SPEC S2, amendment 2026-11-17).

### 9.3 Built: route A in sheets only (UIKITPAN-s5, 2026-11-17; D102)

**Where.** 17.x in an app (`ControlClaimCore.route(osMajor:isAppExtension:)`, decided per process; DEBUG `-ZTronClaimRoute
anchor|sheetCheck` forces one). Everywhere else the anchor of §8, as before. `ControlClaimBackground` (`PanGestureAdapter.swift`)
holds the iOS 15 fallback outside `Gesture/UIKit/`, whose coverage gate cannot run iOS 15.

**The check** (`ControlClaimRoute.check()`, one run-loop hop (`RunLoop.main.perform` in the common modes) after the leaf appears, and after each frame report while the view
is not placed; never inside SwiftUI's update):
- the scene source: each foreground window scene's windows (`SheetSceneWalk.foregroundSceneWindows()`, D91's app source). Two or
  more scenes make the window ambiguous: the anchor. None: wait;
- the stored frame must be resolvable (`isResolvable`): not empty, its centre in the key window. An off-screen pager page and
  17.5's first 72 × 0 sheet frame wait for a later report;
- D89's attribution (`SheetDetector.attribute`, through `SheetSceneWalk.attribute`): each window's presentation chain top down,
  the first controller whose root view hit-tests the viewport's centre decides. `.sheet`: the recognizer goes on the sheet's
  window. `.outside`: `usesAnchor` switches the host to the anchor once (only the host's body runs again, never the content's:
  `theSwitchToTheAnchorNeverRunsTheContentsBody`). `.dismissing`, `.unresolved`: wait;
- each appearance checks again (a pager page that comes back). The anchor, once chosen, stays.

**Asymmetry.** A view in doubt keeps route A, which puts no UIKit view in the content. A wrong `.sheet` costs one stored frame
per frame of ancestor motion (§9's 2.1 µs); a wrong `.anchor` in a 17.x pager sheet would cost its detents. The one known wrong
`.anchor`: a view that first appears while a popover or a cover presented from its sheet covers the viewport's centre.

**The adapter** (`SheetSceneWalk.swift`; public UIKit only, meant for D87's S3 too). `UIViewController: SheetPresentationNode`:
`presentedViewController`, `parent`, `isBeingDismissed`; a controller with a `presentingViewController` is presented, and only
then is its `presentationController` read (UIKit creates one on a first read before a presentation):
`UISheetPresentationController` → sheet, `UIPopoverPresentationController` → popover, adapted while its window is horizontally
compact (UIKit's default adaptation; a popover an app keeps in a compact width reads as adapted, which only routes it as a sheet),
anything else → other (`SheetPresentationKind(sheet:popover:compactWidth:)`, pure). `hitTests` converts the point into the
controller's root view and asks `hitTest(_:with:)`.

**Cost.** Outside sheets: one hop and one attribution per appearance, then the anchor, which runs nothing per frame. In sheets:
route A, one transform and one stored frame per frame in which an ancestor moves (2.1 µs per frame in §9's harness), per
opted-in tree. An unplaced view re-checked at each frame report until item 97's review (§10.8): one whose frame stays empty
or off screen now only stores it.

**Counters (DEBUG).** `claim.route.sheet`, `claim.route.anchor`, `claim.route.wait` (the check's outcomes), `claim.route.action`
(frame reports); `claim.made` stays one per view (a switched anchor does not count again). The demo shows them as `rs`, `ra`,
`rw` (`-ZTronControlsInSheet` puts the controls screen in a sheet).

**Measured (17.5, preferred, b41b327).**
- `ControlClaimUITests` 15 / 15. Every root-content row switched to the anchor once (`ra` 1, `rs` 0, `rw` 0) and reads §8's cells:
  S 76 / 67, sD30 S 40 y 0, sD60 y 121, T 1, sV oy 140, nested 76 / 1, carousel x 190 / S 0, plain 76 / 1; the app-gesture
  cell S 76 a.
- The two new sheet rows (`-ZTronControlsInSheet`): native S 76 and T 1; the claim S 76 and T 1, placed in the sheet (`rs` 1,
  `ra` 0) after one wait (`rw` 1, 17.5's first zero-height sheet frame). B2's host stop finds the tip in a sheet (the flick, T 1).
- P2 with the opt-in (`-ZTronSheetUIKitPanN`): top 399 with the medium detent kept, as native (399, medium). With
  `-ZTronClaimRoute anchor` (§8's anchor): 69, large. P1 69 in all three (the swipe case is large natively too).
- Unit (`ControlClaimCoreTests`, `ControlClaimShellTests`, `ControlClaimRouteTests`, `SheetDetectorTests`): 62 / 62. The route's
  hop is a `RunLoop.main.perform`: a synchronous test's pump never runs `DispatchQueue.main.async` (the spike's hop).
- Release build: green.

## 10. The anchor's last cases in sheets on 17.x: fix design (UIKITPAN-s5, 2026-11-17; the user: "Let's design a fix")

**Where D102 still builds the anchor for a view in a sheet.** In a `TabView(.page)` page each one makes the 17.x sheet large-only
(P2: top 69, detents `[large]`):
- (a) **Covered at the check.** A cover or a popover presented above the view's sheet holds the viewport's centre, so D89
  attributes the view to that controller (`.outside`).
- (b) **Two or more foreground window scenes**: iPad multitasking, and today also an iPhone app with an external-display scene.
- (c) **Another window decides.** A key window above the view's own whose root view hit-tests the centre (a pass-through
  overlay window made key) attributes the view to its root (`.outside`). Missing from §9.3's limits; found while writing this.
- (d) **App extensions**: no `UIApplication.shared`, so no scene walk.

(a) needs a better rule; (b) and (c) need the view's own window, which route A cannot read today; (d) needs a window at all.

### 10.1 (a): a sheet in the deciding chain keeps route A

The check also asks whether the deciding controller, or a presenter below it in its chain, is a sheet (the twin of D89's
dismissing rule). If one is, the view takes route A on that window. A view that lives in the cover or popover itself takes route
A too: §9's 2 µs per frame of ancestor motion, no detents lost. A view outside every sheet still takes the anchor. Pure
(`ControlClaimCore.sheetCheck` gets one more input); `SheetDetector`'s outcome stays as it is for S3.

### 10.2 (b) and (c): the view's own window

A pure SwiftUI leaf knows only what SwiftUI hands it. Two public channels carry something per window:
- **W1, read only: `@Environment(\.undoManager)`.** UIKit answers `undoManager` at the window (`UIResponder.undoManager`), so an
  app's windows have distinct undo managers unless the app shares one. If SwiftUI's value is that object (or one a controller in
  the window answers), the leaf reads it and the check compares it (`===`) with each candidate window's and each presented
  controller's. Nothing is written on either side. Unmeasured, and it may fail: the value may be SwiftUI's own, nil until a later
  update (reported for cold starts), or shared by the app across windows.
- **W2, one write per window: a bridged custom trait** (`UITraitDefinition` with `UITraitBridgedEnvironmentKey`, iOS 17). When
  a check finds more than one candidate window, it writes a distinct token into each candidate's `traitOverrides`. SwiftUI
  bridges it into the environment, so the leaf reads the token of the window it is in: sound by construction. To measure: the
  token reaching a sheet and a pager page; the one trait change per window (the leaf's body runs once, content bodies never
  (S4), UIKit calls the app's legacy `traitCollectionDidChange` once). It writes to the app's windows, which needs S2 text.

With either, the view's window is known and §9.3's attribution runs in that window only. With one candidate window (the usual
single-window app) nothing changes: no token, no extra read. Candidates are the windows of the interactive foreground scenes
(`session.role == .windowApplication`, so an external-display scene no longer counts).

Rejected:
- the key window or the scene touched last: a guess (timers, state restoration, two scenes showing the same screen);
- confirming the window per touch: no touch-down mark exists on ≤ 17 (`SHEET-parity.md` §5 item 9: SwiftUI gestures claim the
  touch);
- geometry or trait fingerprints (the frame inside the window, size classes): equal across split scenes;
- an accessibility identifier on the leaf: an extra VoiceOver element. Scene storage or a user activity: the app's channels;
- Introspect-style lookups: they start from a representable, which is the defect.

### 10.3 (d): app extensions

No extension-safe API lists windows. D91's source (the window `UIWindow.didBecomeKeyNotification` reports) is probably missed at
first appearance: SwiftUI evaluates the first ZTron body at the first layout, after the extension's window became key
(unmeasured: the demo has no extension target). The library can keep a registry of the windows it learns (D91's notifications,
its own anchors outside pager sheets), with W1 or W2 picking the view's own.

The residue: the first library view of an extension process sits in a pager page in a sheet and no window is known yet. One fact
narrows it. The claim acts only on drags that start on a `UISlider` or `UISwitch` in the content, and a page that holds one
already makes the native sheet large-only on 17.5 (§8). So the anchor costs detents only in pages where the claim has nothing to
claim. Options for the residue:
- E1 (today): the anchor. The claim works; a page without such a control loses its detents.
- E2: wait. Detents kept; until a window is known, a drag that starts on a control acts as without the claim (item 47's defect).
- E3: E1, plus a public modifier for extensions (for example `ztronScrollWindowRoot()` on the extension's root view): its
  representable sits at the root, outside every pager (harmless on 17.5, SHEET-s4), and registers the window. Complete when the
  app adds it (S11 API).

### 10.4 The library's other UIKit views on ≤ 17 (same defect)

- D88's picker probe (17+, opt-in `ztronScrollPickersAbsorbDrags`): a representable in the outermost view's background, so in a
  pager page in a sheet it should make the 17.x sheet large-only too (unmeasured). It is a window recognizer filtered to the
  viewport that asks about the hit view at touch-down, so route A's leaf, `locate` and this section's window serve it as they
  serve the claim.
- D31's observer (15–16, every view): 16 has SwiftUI detents; whether 16 shows the large-only sheet is unmeasured (the M1
  lane). If it does, the observer needs the same placement, with W1 only (custom traits need 17).
- D60's pan shell (26+) and S3's proxy (the hit route) are not affected.

### 10.5 Spike before building (17.5 unless noted; one demo UI lane, after the running matrix)

1. W1, unit (17.5 / 18.5 / 27.0): a leaf's `\.undoManager` against its window's and its hosting controller's, two windows; then
   the demo: a sheet, a pager page in a sheet, a pushed screen.
2. W2, unit: the token reaches a hosted leaf; content bodies 0 (`ZTronRenderCounters`); legacy `traitCollectionDidChange` calls
   counted in a probe controller; then the demo: a sheet, a pager page in a sheet.
3. Rows: P2 with the window found by W1 or W2 (DEBUG switch) = native (399, medium); a key pass-through overlay window
   (`-ZTronOverlayWindow`, new) with P2 and the claim rows; a view that appears under a cover presented from its sheet (10.1);
   P2 with the picker opt-in (`-ZTronPickersAbsorb`, 10.4).
4. Multi-scene: unit fakes for the role filter and the candidates. A real two-scene run needs an iPad with Stage Manager
   (unmeasured here).

### 10.6 Options for the user

1. **Recommended:** 10.1 now; W1 if the spike passes, else W2; extensions E1 by default with E3 as their opt-in; D88's probe
   through the same placement.
2. As 1, without E3: extensions keep today's anchor (the residue stays).
3. As 1, with E2 in extensions: detents always kept, the claim waits there.

Then: SPEC S2 text for what is chosen (W1 reads `undoManager`; W2 writes `traitOverrides` with a library-private trait; E3 a
representable at an app-marked root plus S11's modifier), the build with tests, and the 4-OS matrix.

### 10.7 Built: option 1 (UIKITPAN-s5, 2026-11-17; D103; the user: "Option 1")

**W1, measured (17.5, the demo launched by `simctl` with `-ZTronW1Probe`, NSLog read back; no XCUI).**
- SwiftUI's `undoManager` is the window's own `NSUndoManager`. It differs between the main window, a pass-through overlay
  window and UIKit's own level-10 window. It is the same object in a sheet, a pager page in it, a cover presented from it and
  a pushed screen.
- A sheet's root content reads nil at its appearance and at the hop; the window's value arrives in a change 5 to 12 ms later.
  Pager pages and covers read it at appearance.
- `EnvironmentValues.undoManager` is get-only, so an app cannot replace it from SwiftUI. W2 is not built: no trait is written.

**10.4, measured.** P2 with `-ZTronPickersAbsorb` under D102: top 69, `[large]`. D88's anchor alone makes the sheet
large-only.

**The rules (pure: `ControlClaimCore.place`, `.probePlacement`, `.sheetCheck`; every OS).**
- Candidates: every foreground window scene, each scene's windows key window first. In an app extension: the registry.
- One window in all: it, with no identity.
- A known identity: the windows that answer it. One scene: those windows; several scenes: the anchor; none answers: D102's
  rule.
- A pending identity: wait, with one 0.5 s `Timer`. After it the identity is unavailable: D102's rule (the one interactive
  scene's windows, else the anchor).
- An app extension with no window known: the anchor (E1).
- §10.1: D89's `.outside` with a sheet below the deciding node counts as `.sheet`.
- The probe: exactly one window, else the anchor. No frame, no attribution, nothing per frame.

**One change from §10.2.** Candidates span every foreground scene, so an external display's window is found by its identity.
`session.role` counts only in D102's rule, the fallback.

**Shell.**
- `ViewWindowFinder` holds the identity, the timer and the scene source, for both routes.
- `ControlClaimRoute.check` runs the attribution in the placed windows.
- `PickerProbeRoute` installs D88's probe-only recognizer on the one window; `PickerProbeHost` switches to D88's anchor once.
- `ZTronWindowRegistry` is a weak list fed by `ControlClaimAnchorView`, `UIKitTouchAnchorView` and `ZTronWindowRootView`
  (E3's `ztronScrollWindowRoot()`, S11). It is read only in app extensions.

**Measured, the fix (17.5, 3d394b3).** The demo launched by `simctl` (`-ZTronScreen sheet -ZTronSheetAutoPresent
-ZTronSheetContent pager`), the sheet read 2 s after it appears, 2 launches per row:

| Row | Top | Detents | Claim | Probe |
|---|---|---|---|---|
| plain | 399 | medium + large | — | — |
| `-ZTronSheetUIKitPanN` (the claim) | 399 | medium + large | route A in the sheet | — |
| `-ZTronPickersAbsorb` (the probe) | 399 | medium + large | — | on the window |
| both | 399 | medium + large | route A in the sheet | on the window |
| each of the four with `-ZTronOverlayWindow` | 399 | medium + large | as above | as above |

All 16 launches equal native. Under D102 the probe rows read 69 / large. "Route A in the sheet" is `claim.route.sheet` 1 with
no anchor; "on the window" is `probe.route.window` 1 with no anchor. The demo's `SheetScene.presentedSheet()` now also
searches the scene's other windows, because the overlay window is key.

**Tests.**
- Unit, green on 17.5, 18.5 and 27.0 (136 tests in 12 suites each; the route forced on 18.5 and 27.0):
  - `ControlClaimCoreTests`: place, probePlacement, the sheetCheck with a sheet below;
  - `SheetDetectorTests`: sheetBelow;
  - `ControlClaimRouteTests`: two scenes, a key overlay window, a cover from the sheet, the extension's registry, the finder's
    one wait;
  - `PickerProbeRouteTests`, `PickerAbsorbModifierTests`.
- The `.claimHooks` suite trait (`Tests/ZTronScrollViewTests/ClaimHooksTrait.swift`). Four suites set the route override
  and the scene source in `init()`, and Swift Testing suspends between a suite's `init()` and its test body. On 18.5,
  `ControlClaimRouteTests`' `init()` ran in that gap of `ControlClaimShellTests` and flipped `.anchor` to `.sheetCheck`
  (a D102-era hazard). The trait runs those suites one at a time and restores the hooks after each one.
- Demo:
  - `ControlClaimUITests` gains two rows: a key overlay window, and a cover presented from the sheet;
  - flags `-ZTronOverlayWindow`, `-ZTronControlsCoverOnSheet`, `-ZTronPickersAbsorb` (sheet screen) and `-ZTronW1Probe`.

**Residues (queued: Orchestration item 47).**
1. An app controller that overrides `undoManager` below the window, with two or more candidate windows. No window answers, so
   D102's rule applies (the anchor with two scenes). If it shows: W2 (§10.2), sound by construction.
2. A view that checks while no window scene is in the foreground waits for its next appearance, frame report or identity
   change, as in D102. The probe has no frame reports, so it stays unplaced until the view appears again. Fixed (user "Yes,
   after matrix", 2026-11-17; built 2026-12-08): when no foreground window scene holds a window
   (`ControlClaimCore.waitsForScene`), `ViewWindowFinder` observes `UIScene.didActivateNotification` once and its owner
   checks again (`onRecheck`, which the identity wait's timeout also calls). The observation ends with the finder.
3. Multi-scene and app extensions are measured by unit fakes only. A real run needs an iPad with Stage Manager, and the demo
   has no extension target.

### 10.8 The integration review's fixes (UIKITPAN-s5, 2026-12-09; Orchestration open item 97 (1)–(3); the user: "Yes, fix them")

1. **Re-checks of an off-screen view.** `ControlClaimRoute.note` scheduled a check at each frame report while the view was
   unplaced, and each check walked the scenes before testing the frame. An off-screen pager page in a sheet therefore walked
   them in every frame of pager or detent motion. Now `check()` keeps the window in which it found the frame unresolvable
   (weak), and a report re-checks only once the frame is resolvable in that window's current bounds
   (`ControlClaimCore.rechecks`). Other waits (no scene, a pending identity, a dismissing presentation) still re-check at each
   report: they end on their own triggers or within a transition.
2. **Touch-down.** The tip's superview walk ran before `tracks` rejected the touch. It now runs for a tracked touch only (one
   touch, in the viewport, on a control); `tracks` lost its `hasTip` argument.
3. **Removal mid-claim.** The views a claim marked cleared their mark only at the recognizer's `reset()` or a `.dragEnded`.
   `install(on:)` now ends a claimed sequence when the recognizer moves or is removed (the view disappeared mid-claim),
   whether or not UIKit resets it then; `reset()` reports nothing twice.

Gate (fresh devices and derived data): unit, 20 UIKit suites with coverage, 261 / 261 on 17.5, 18.5 and 27.0; `--uikit`
subset 17.5 88 tests 0 failures, 18.5 only the 3 known wheel `Picker` rows; P2 / P1 on 17.5 as at 5060209 (the claim, the
picker, both, a key overlay window: P2 top 399 medium = native; `-ZTronClaimRoute anchor` 69); `ControlClaim.swift` and
`ControlClaimCore.swift` 100 % lines, regions and functions; scope 0 violations. Items (4) and (5) stay open (item 97).
