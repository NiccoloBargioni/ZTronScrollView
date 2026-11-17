# UIKITPAN-s5 handoff · 2026-11-09 → 2026-11-17 · Opus 5.5 (side session; U5 of docs/design/UIKIT-pan.md + open item 47)
Status: partial. U5 docs done. Item 47 is built as option B2 with the opt-out (D101, user 2026-11-16, verbatim "Ok B2 with opt
out"), and its 17.5 rows are native. The claim's anchor made a 17.x pager sheet large-only. The user chose route A ("A now",
2026-11-17), then option 2 of design §9.2 ("Only in sheets", D102). Route A in sheets is built (design
`docs/design/UIKIT-control-claim.md` §9.3, SPEC S2 amendment 2026-11-17). On 17.5 the claim rows and P2 are native. Running: the
4-OS demo UI matrix and the coverage gate.
Branch `claude/uikitpan-u3-u5-dcb75f`; nothing pushed or merged into main.

Changed:
- deddd74: SPEC S2 / S12 and CLAUDE.md text for D60 N (user-accepted 2026-11-09, "approvato").
- fbce9da: U5 docs: parity row 64 (26+ opt-in), STATE rows, NESTED §6.1, ZTRONPAGES §5 items 3–4, SHEET-spike, Orchestration
  items 13 (a) / 14 / 47, the D47 note (SHEET-s3's branch-local "D47" is a different, refused proposal; nothing renumbered).
- ca8b44a: demo `NativeScrollProbe.page()`: in `nativePage` the old reader returned the page offset as 0 by construction (the page
  holds the wheel picker, so it was taken for the inner scroll view); U4's "the page does not scroll" checks held regardless. New
  sanity row `UIKitPanUITests.testPageDragScrollsThePage`.
- 7586821, 61a34cc: `docs/design/UIKIT-control-claim.md` (item 47 option B: route, measurements, S2 draft, options).
- Orchestration: item 47 state, new open item 66 (below).
- 7407ea1: D101 built (`ControlClaimCore`, `ControlClaim`: recognizer, anchor, representable; `ControlClaimAttach`,
  `ZTronDragPathSelector.claimsControls`, the opt-out `ztronScrollUIKitPan(_:controlDrags:)` / `ZTronControlDrags`), the nested
  axis walk (`PanCoordinator.scrollsHorizontally(under:)`, `NestedScrollArbiter.inner(at:)`), SPEC S2 / S3 / S11 / S12.
- Then (this pause's commit): the drop rule. The claim reports to a weak `ControlClaimOwner` (the coordinator). At 4 pt the
  owner and the views nested under the touch-down point drop the sequence's drag samples (D88's rule); the flag clears at
  `.dragEnded` or at the claim's reset. A claimed 30° drag moved the view 2–4 pt on 17.5, native 0. Also:
  - `ControlClaimDeclineTests`, and the shell tests moved to the owner. UIKit 26+ leaves a recognizer fed scripted touches in
    `.possible`, so the state checks run below 26.
  - The demo flags `-ZTronSheetUIKitPanN` and `-ZTronSheetPageControl slider|toggle` (P2 measurements), and the `sD30` row.
  - Design §8, Orchestration item 47 and D101, NESTED §6.1, parity row 64, STATE.
- ad45462: the claim's two render counters only in DEBUG. A Release build failed: `ZTronRenderCounters` is DEBUG-only.
- 969b38d (D102, route A in sheets): `ControlClaimCore` (route, `isResolvable`, `sheetCheck`, `locate`, `visiblePart`,
  `keyFirst`; `tracks` takes `hasTip`), `ControlClaim.swift` (`ControlClaimPlace`, `ControlClaimRoute` with the run-loop hop
  and the sheet check, the leaf, `ControlClaimSheetHost`, `ControlClaimHost`, `ControlClaimRoutePolicy`), new
  `Gesture/UIKit/SheetSceneWalk.swift` (`UIViewController: SheetPresentationNode`, the scene source, D89's hit-test
  attribution), `SheetPresentationKind(sheet:popover:compactWidth:)`, `ControlClaimBackground` in `PanGestureAdapter.swift` (the
  iOS 15 fallback outside the coverage-gated folder). New suite `ControlClaimRouteTests`; `host(_:in:)` takes a window. The
  scope gate adds `UIApplication`, `UIScene`, `UIWindowScene`, `UIPopoverPresentationController`; the coverage gate lists the
  new suite. SPEC S2 amendment 2026-11-17, design §9.3, Orchestration D102.
- b41b327: demo `-ZTronControlsInSheet` and the `rs` / `ra` / `rw` counters; `ControlClaimUITests` asserts the route per OS and
  adds two sheet rows.
- 65872c3 (docs only): design §9 with the S2 draft and the options, Orchestration item 47, STATE. The spike code
  is on the local spike branches `claude/uikitpan-claim-route-wip` (19eb3dd) and `claude/uikitpan-claim-perf-wip`, never landed:
  - `ControlClaimRoute`: the frame store, the window install, `ControlClaimPlace`;
  - the leaf and the host;
  - demo counters, `-ZTronSheetPageNative`, the ancestor-cells test;
  - `RouteAFrameCostTests`.

Decisions (measured in the design; the user chose B2 + the opt-out on 2026-11-16, D101):
- Claim after 4 pt of mostly horizontal travel, not at touch-down: touch-down also took a 60° diagonal (17.5: slider 23 where
  native and today scroll, y 120 / 121).
- Prevent only recognizers on vertical-only `UIScrollView`s: preventing everything stops the switch's own pan / long press
  (17.5 slow Toggle drag T 0); the page-pan wait (`shouldBeRequiredToFail(by:)`) changed nothing.
- Walk up to four superviews for `UISwitch` (the hit view is three levels inside it on 17.5 and 18.5).
- Host stop (B2): the 17.5 fast Toggle flick fails because SwiftUI's hosting-view recognizer begins before the switch's pan;
  stopping it for claimed switch drags fixes it (2 / 2).
- Trade-off: with an app drag gesture above the page, native gives that gesture the drag and the control does not move; the claim
  does the reverse. One SwiftUI recognizer per hosting view carries every gesture, so no measured rule keeps both setups native.
  Chosen: B2 + the opt-out `ZTronControlDrags.ancestorGestures` (S11).
- Built (D101): the axis walk is read once at touch-down from the views' own state (17.5 carousel row). The drop rule is internal,
  so S2 is unchanged.

Open:
- The 4-OS demo UI matrix and the coverage gate over it (running; results below when done).
- The anchor's last cases in sheets on 17.x (design §10): a view that first appears while a cover or popover above its sheet
  covers its centre, several foreground window scenes, a key overlay window whose root hit-tests the centre (new), and app
  extensions still take the anchor (the pager-sheet limit). Fix designed in §10 (10.1 rule; W1 `\.undoManager` or W2 bridged trait
  token for the window; extensions E1 / E2 / E3; D88's probe on 17 has the same defect), awaiting the user; spike after the matrix.
  In sheets route A costs one stored frame per frame of ancestor motion (2.1 µs in §9's harness).
- One native-like reading of the app-gesture cell on a first launch during the spike: 1 of 6 on 17.5, not seen since.
- Open item 66: a vertical drag that starts on a Slider's thumb (17.5, 18.5) or a Toggle (17.5) does not scroll a plain ZTron
  view (native scrolls; 150 ms content delay). Owner open.
- Pre-existing on main, not this branch's: the wheel `Picker` rows of `UIKitControlsUITests` on 27.0 / 26.5 / 18.5; the 18.5
  `SheetUITests` Y rows (open item 10).
- 15.x / 16.x do not run on this Mac (the M1 lane is pending).

Next:
1. Done: route A in sheets (969b38d, b41b327).
2. The 4-OS matrix (scratch `matrix.sh`: the whole demo UI suite, preferred / forced / `--uikit`, on 17.5 / 18.5 / 26.5 / 27.0),
   then `scripts/coverage-uikit.sh` over the unit and UI derived data.
3. The user's choice on design §10 (10.6), then its spike (10.5) after the matrix.
4. The session-log row, then the final report to the parent.
5. Clean up: the scratch worktrees (`wt-route`, `wt-perf`, `wt-claim`), clones u5-175 / 185 / 265 / 27, and the local
   branches `claude/uikitpan-claim-wip`, `claude/uikitpan-claim-route-wip`, `claude/uikitpan-claim-perf-wip`.

Tests:
- D102, 17.5 (b41b327): `ControlClaimUITests` 15 / 15 (root rows `ra` 1, sheet rows `rs` 1); P2 with the opt-in top 399 medium
  = native 399 medium, with `-ZTronClaimRoute anchor` 69 large. Unit 62 / 62 (`ControlClaimCoreTests`, `ControlClaimShellTests`,
  `ControlClaimRouteTests`, `SheetDetectorTests`). Release build green.
- Unit, 2026-11-17, after the drop rule: `ControlClaimCoreTests`, `ControlClaimShellTests`, `ControlClaimDeclineTests` and
  `PickerDeclineTests` pass 45 / 45 on 17.5 and on 27.0.
- UI on 17.5 before the drop rule: every layout native except `sD30` (y 2–4). The A/B without the axis-walk call gave the same
  slip.
- UI after the drop rule (25b337c): `ControlClaimUITests` passes 13 / 13 on 17.5 and on 18.5, and `sD30` reads y 0 in 4 / 4 runs
  on each (native 0). The P2 tables are in design §8.
- `UIKitPanUITests` controls rows + sanity row (5) at ca8b44a: 5 / 5 on 17.5, 18.5, 26.5, 27.0 (preferred).
- Spike rounds (`ClaimDiagUITests` on the WIP branch, 17.5 + 18.5): 121 cells / OS (rules), Toggle walk, fast flick, page wait,
  recognizer-state probe, host stop, page cells with the fixed reader, app-gesture cells; tables in design §3.
- Route A spike, 17.5 (2026-11-17):
  - `ControlClaimUITests` 12 / 13 at first; the miss was the app-gesture cell on a first launch, S 0 a e.
  - Then 13 / 13 in 4 fresh-install runs (2 per route), and the ancestor cells 3 / 3 equal per route.
  - P2 with and without a native page; `RouteAFrameCostTests` (50-row amplified probe).
- Route A spike, 18.5 (2026-11-17): route A forced 14 / 14.
- Release build: green after ad45462.
- Private clones u5-175, u5-185, u5-265, u5-27; one demo UI lane machine-wide under the lock.

Usage: not tracked this session.
