# UIKITPAN-s5 handoff · 2026-11-09 → 2026-11-17 · Opus 5.5 (side session; U5 of docs/design/UIKIT-pan.md + open item 47)
Status: partial. U5 docs done. Item 47 is built as option B2 with the opt-out (D101, user 2026-11-16, verbatim "Ok B2 with opt
out"), and its 17.5 rows are native. The claim's anchor made a 17.x pager sheet large-only. The user chose route A ("A now",
2026-11-17), then option 2 of design §9.2 ("Only in sheets", D102), then option 1 of design §10.6 for the anchor's last cases
("Option 1", D103). Both are built (design `docs/design/UIKIT-control-claim.md` §9.3 and §10.7, SPEC S2 amendments
2026-11-17, S11 `ztronScrollWindowRoot()`). On 17.5, P2 is native with the claim, the picker opt-in, both, and a key overlay
window. Paused by the user on 2026-11-17 ("pause and persist what's needed for reuse"). D103's gate (`finalgate103`) was
stopped after its unit coverage lanes, before any UI lane; nothing of it is left running. To resume, read Resume below.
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
- eb75b1f, 06d0121 (docs only): design §9.3's measurements; design §10 (the fix design for the anchor's last sheet cases,
  with the options for the user).
- 3d394b3 (D103):
  - `ControlClaimCore`: `Identity`, `Placement`, `SceneWindows`, `place`, `probePlacement`, and `sheetCheck` with
    `sheetBelow`; `SheetAttribution.sheetBelow`.
  - `SheetSceneWalk.candidateScenes` / `answers`, `ZTronWindowRegistry`; `ViewWindowFinder` and the route's placement in
    `ControlClaim.swift`.
  - New `PickerProbeRoute.swift` and `ZTronWindowRoot.swift` (`ztronScrollWindowRoot()`); the probe host in
    `PanGestureAdapter.swift`.
  - Tests: new `PickerProbeRouteTests`; the `.claimHooks` gate (`ClaimHooksTrait.swift`).
  - Demo: `WindowIdentityProbe.swift` (`-ZTronW1Probe`, `-ZTronOverlayWindow`, `-ZTronSheetAutoPresent`), `-ZTronPickersAbsorb`
    on the sheet screen, `-ZTronControlsCoverOnSheet`, two `ControlClaimUITests` rows.
  - SPEC S2 amendment and S11.
- 67764d7 (docs only): design §10.7, Orchestration item 47 / D103 / session log, STATE, this handoff.
- 4431bc5 (docs only): residue 2's fix, approved by the user to follow the matrix (Next 3).
- Then (this pause's commit, docs only): Resume below, Orchestration item 47 and the status line.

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
- D103's gate: `finalgate103`, on a snapshot of 3d394b3, with fresh derived data only. Paused; Resume says how to restart it.
  - Passed: unit tests with coverage on 17.5, 18.5 and 27.0, 252 / 252 in 20 suites.
  - Not run:
    - D103's P2 / P1 rows under XCUI on 17.5 and 18.5, and the `--picker` lane on 17.5;
    - the 4-OS matrix;
    - the coverage and scope gates.

  Its UI lanes never started: another session's demo UI chain held the machine-wide lock from 15:29 for about 3 h.
- D103's residues (design §10.7, Orchestration item 47):
  - An app controller with its own `undoManager` below the window, with two or more candidate windows. Fix: W2.
  - A check while no scene is in the foreground waits for the next report, and the probe gets no report other than its
    appearance. Fix: check again on `UIScene.didActivateNotification`.
  - Multi-scene and extensions are measured by unit fakes only.

  In sheets, route A costs one stored frame per frame of ancestor motion (2.1 µs in §9's harness).
- One native-like reading of the app-gesture cell on a first launch during the spike: 1 of 6 on 17.5, not seen since.
- Open item 66: a vertical drag that starts on a Slider's thumb (17.5, 18.5) or a Toggle (17.5) does not scroll a plain ZTron
  view (native scrolls; 150 ms content delay). Owner open.
- Pre-existing on main, not this branch's: the wheel `Picker` rows of `UIKitControlsUITests` on 27.0 / 26.5 / 18.5; the 18.5
  `SheetUITests` Y rows (open item 10).
- 15.x / 16.x do not run on this Mac (the M1 lane is pending).

Resume (paused 2026-11-17):
- The kit is in the shared notes folder, outside the repo: `side-session-notes/local_f8af3d20-…/UIKITPAN-s5-gate/`. Its
  `README.md` holds the steps, the script and result indexes, the clone UDIDs and the traps. It also holds every gate script
  (`finalgate103.sh`, `matrix103.sh`, `route103.sh`, `unit103.sh`, `unit3.sh`, `uilane.sh`, `w103.sh`) and the small results
  (`results/`).
- In short:
  1. Copy the scripts into the new session's scratchpad and run them there, never from the notes folder.
  2. `git worktree add --detach <scratch>/wt-d103 3d394b3`.
  3. Check the private clones u5-175, u5-185, u5-265 and u5-27.
  4. Run `finalgate103.sh <scratch>/wt-d103` in the background. Its UI lanes take the machine-wide lock one at a time,
     about 11 h of lanes.
  5. Then Next 2 and 3.
- The scratch worktrees, derived data and logs of this session are in a scratchpad that a reboot can clear. Nothing there is
  needed to resume.

Next:
1. Done: route A in sheets (969b38d, b41b327) and D103 (3d394b3).
2. Read `finalgate103.txt` (in the scratchpad it ran from). Judge failures against the known ones: the wheel `Picker` rows of
   `UIKitControlsUITests` on 27.0, 26.5 and 18.5, and the 18.5 `SheetUITests` Y rows. Then read the coverage and scope gates.
3. Residue 2's fix, approved by the user to follow the matrix (2026-11-17, "Yes, after matrix"):
   - A view whose check finds no foreground window scene observes `UIScene.didActivateNotification` once, then checks again
     (in `ViewWindowFinder`, with a pure `ControlClaimCore.waitsForScene`).
   - One sentence in D103's SPEC S2 amendment.
   - Unit tests (core and probe route) on 3 OSes; the claim and probe UI rows on 17.5 and 18.5 with coverage, to cover the
     changed files.
4. The final report to the parent.
5. Clean up:
   - the scratch worktrees `wt-route`, `wt-perf`, `wt-claim`, `wt-matrix`, `wt-spike` and `wt-d103`;
   - the clones u5-175, u5-185, u5-265 and u5-27;
   - the local branches `claude/uikitpan-claim-wip`, `claude/uikitpan-claim-route-wip` and `claude/uikitpan-claim-perf-wip`.

Tests:
- D103 (3d394b3):
  - Unit: 136 / 136 on 17.5, 18.5 and 27.0, 12 suites (claim, route, probe route, picker, sheet detector, shells, reader).
  - P2 on 17.5 by `simctl` (no XCUI): 399 with medium + large in 16 / 16 launches. Rows: plain, the claim, the picker opt-in,
    both, and each of those with a key overlay window. The claim took route A in the sheet; the probe went on the window.
  - The Release build is green. The UI test target compiles; its new rows run in `finalgate103`.
- The D102 matrix at 06d0121, stopped for D103's:
  - 17.5: preferred 364 tests with 0 failures; forced 0 failures; `--uikit` 86 tests with 0 failures.
  - 18.5 preferred: 364 tests with 8 failures, all known (`SheetUITests` Y1–Y5 and the three wheel `Picker` rows).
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
