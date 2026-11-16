# UIKITPAN-s5 handoff · 2026-11-09 → 2026-11-17 · Opus 5.5 (side session; U5 of docs/design/UIKIT-pan.md + open item 47)
Status: partial. U5 docs done. Item 47 is built as option B2 with the opt-out (D101, user 2026-11-16, verbatim "Ok B2 with opt
out"), and its 17.5 rows are native. **Paused for the user:** the claim's anchor makes a 17.x pager sheet large-only (design
`docs/design/UIKIT-control-claim.md` §8 "Open", routes B / A / C). The 4-OS matrix and the coverage gate wait for that answer.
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
- Item 47, 17.x pager sheets: the user's route (design §8). B builds the anchor only inside SwiftUI's vertical `ScrollView` (D60's
  detector); A is S1's hit-route host on 17.x; C documents it (against D74). Recommended: B now, with A queued for B's residual
  (a native page inside a pager page in a sheet, with no UIKit-backed control).
- Design §4 step 3's sheet rows are not built yet: a control in a sheet, and a pager in a sheet (= P2, measured with
  `SheetParityUITests` plus the flag).
- Open item 66: a vertical drag that starts on a Slider's thumb (17.5, 18.5) or a Toggle (17.5) does not scroll a plain ZTron
  view (native scrolls; 150 ms content delay). Owner open.
- Pre-existing on main, not this branch's: the wheel `Picker` rows of `UIKitControlsUITests` on 27.0 / 26.5 / 18.5; the 18.5
  `SheetUITests` Y rows (open item 10).
- 15.x / 16.x do not run on this Mac (the M1 lane is pending).

Next:
1. The user's answer. B: the detector beside `ControlClaimAttach`, the S2 text, P2 on 17.5 again. A: a design round first.
2. The 4-OS matrix (scratch `matrix.sh`: the whole demo UI suite, preferred / forced / `--uikit`, on 17.5 / 18.5 / 26.5 / 27.0),
   then `scripts/coverage-uikit.sh` over the unit and UI derived data.
3. The session-log row, then the final report to the parent.
4. Clean up: the scratch A/B worktree, clones u5-175 / 185 / 265 / 27, and the local `claude/uikitpan-claim-wip`.

Tests:
- Unit, 2026-11-17, after the drop rule: `ControlClaimCoreTests`, `ControlClaimShellTests`, `ControlClaimDeclineTests` and
  `PickerDeclineTests` pass 45 / 45 on 17.5 and on 27.0.
- UI on 17.5 before the drop rule: every layout native except `sD30` (y 2–4). The A/B without the axis-walk call gave the same
  slip.
- UI after the drop rule (25b337c): `ControlClaimUITests` passes 13 / 13 on 17.5 and on 18.5, and `sD30` reads y 0 in 4 / 4 runs
  on each (native 0). The P2 tables are in design §8.
- `UIKitPanUITests` controls rows + sanity row (5) at ca8b44a: 5 / 5 on 17.5, 18.5, 26.5, 27.0 (preferred).
- Spike rounds (`ClaimDiagUITests` on the WIP branch, 17.5 + 18.5): 121 cells / OS (rules), Toggle walk, fast flick, page wait,
  recognizer-state probe, host stop, page cells with the fixed reader, app-gesture cells; tables in design §3.
- Private clones u5-175, u5-185, u5-265, u5-27; one demo UI lane machine-wide under the lock.

Usage: not tracked this session.
