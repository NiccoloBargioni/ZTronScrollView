# UIKITPAN-s5 handoff · 2026-11-09 → 2026-12-14 · Opus 5.5 (side session; U5 of docs/design/UIKIT-pan.md + open item 47)
Status: done, landed on main 2026-12-08. U5 docs done. Item 47 is built as option B2 with the opt-out (D101, user
2026-11-16, verbatim "Ok B2 with opt out"), and its 17.5 rows are native. The claim's anchor made a 17.x pager sheet large-only. The user chose route A ("A now",
2026-11-17), then option 2 of design §9.2 ("Only in sheets", D102), then option 1 of design §10.6 for the anchor's last cases
("Option 1", D103). Both are built (design `docs/design/UIKIT-control-claim.md` §9.3 and §10.7, SPEC S2 amendments
2026-11-17, S11 `ztronScrollWindowRoot()`). On 17.5, P2 is native with the claim, the picker opt-in, both, and a key overlay
window. Paused by the user on 2026-11-17 ("pause and persist what's needed for reuse"), resumed 2026-12-08 ("ok resume").
D103's full gate ran: only known failures, plus a 26+ row that was a demo-layout bug from D101 (fixed). Residue 2 is built
(5060209, user "Yes, after matrix"), with the fixes for the 11 coverage gaps D103's gate found. Its delta gate is green,
coverage 100 % in all 14 files of `Gesture/UIKit/`. Item 47 is built and gated. Integration review done 2026-12-08 (user "Ok
with integration review and merge"): no rule violation and no confirmed bug; five minor findings are open item 97. The branch
`claude/uikitpan-u3-u5-dcb75f` landed on main by fast-forward at 69e0eab. Item 97 (1)–(3) fixed and gated on 2026-12-09 (user
"Yes, fix them", beed937; main fast-forwarded to df708fb that day). Item 97 (4) and (5) fixed and gated on 2026-12-14 (user
"Item 97 (4)+(5) here", fc9007c), on the branch only. Item 97 is closed. Nothing pushed.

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
- 175a409 (docs only, the pause): Resume below, Orchestration item 47 and the status line.
- 5060209:
  - Residue 2: `ControlClaimCore.waitsForScene`; `ViewWindowFinder` observes `UIScene.didActivateNotification` once while no
    foreground window scene holds a window, then its owner checks again (`onRecheck`; `onTimeout` renamed, the identity
    wait's timeout calls it too). SPEC S2 D103 amendment (one sentence), design §10.7 residue 2.
  - D103 gate's 11 coverage gaps: `tracks` takes `allTouches`' optional count; `ControlClaimRoutePolicy.forcedRoute(arguments:)`;
    `ControlClaimSheetHost`'s explicit init (the memberwise init skipped the `@StateObject` initializer expression);
    `ZTronWindowRootPolicy.isNeeded(inExtension:route:)`; tests for a non-control in the walk, the probe's double hop and its
    leaf's identity change (the view moved to another window).
  - `UIKitPanUITests.testFillerDragScrollsTheZTronView`: drags from a filler whose centre lies inside the ZTron view.
- 07c22c8 (docs only): this handoff, Orchestration item 47 / status line / session log, STATE.
- 1b6ce6b: main (04618ec) merged into the branch (user, 2026-12-08: "Yes, merge main in"). Main brought the machine-move and
  new-Mac docs and a Swift 6 fix in `ScrollObservers.swift` and `ViewportSpaces.swift`; the one conflict was `Orchestration.md`
  (status line and session log, both sides kept).
- f0e7da5 (docs only): the merge in this handoff and STATE.
- 69e0eab (docs only): the integration review (open item 97), this handoff, Orchestration status line / item 47 / item 97 /
  session log, STATE. Main fast-forwarded to it.
- beed937: item 97 (1)–(3) (design §10.8): `ControlClaimCore.rechecks` and `ControlClaimRoute`'s weak `offscreenWindow`;
  `tracks` without `hasTip` and the tip walk after it; `install(on:)` ends a claimed sequence. Tests: core `rechecks`, shell
  `onlyATrackedTouchDownLooksForTheTip` and `aRemovalMidClaimEndsTheClaimOnce`, route `aDismissingSheetChecksAgainAtEachReport`
  and the off-screen reports in `anUnresolvableFrameWaitsForTheNextReport`. SPEC S2 wording (a report of a frame that stays
  off screen only stores it).
- df708fb (docs only): this handoff, Orchestration status line / item 97 / session log, STATE.
- fc9007c: item 97 (4) `UIKitPanCore.handleSamples` zeroes `translationCorrection` at every `.began`, then recomputes it when
  the touch-down was seen; `sequenceEnded` keeps it, because the observer's lift precedes the pan's own `.ended`. Item 97 (5)
  `NestedScrollArbiter` numbers registrations (`WeakParticipant.order`); `inner(at:)` keys on (area, −order), so on equal areas
  the latest registered (topmost) wins. Tests: three in `UIKitPanCoreTests`, four in `ControlClaimShellTests`.
- Then (this commit, docs only): this handoff, Orchestration status line / item 97 / session log, STATE.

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
- D103's residues still queued (design §10.7, Orchestration item 47):
  - An app controller with its own `undoManager` below the window, with two or more candidate windows. Fix if it shows: W2.
  - Multi-scene and extensions are measured by unit fakes only (a real run needs an iPad with Stage Manager, and the demo has
    no extension target).

  In sheets, route A costs one stored frame per frame of ancestor motion (2.1 µs in §9's harness).
- One native-like reading of the app-gesture cell on a first launch during the spike: 1 of 6 on 17.5, not seen since.
- Open item 66: a vertical drag that starts on a Slider's thumb (17.5, 18.5) or a Toggle (17.5) does not scroll a plain ZTron
  view (native scrolls; 150 ms content delay). Owner open.
- Pre-existing on main, not this branch's: the wheel `Picker` rows of `UIKitControlsUITests` on 27.0 / 26.5 / 18.5; the 18.5
  `SheetUITests` Y rows (open item 10).
- 15.x / 16.x do not run on this Mac (the M1 lane is pending).

Resume (paused 2026-11-17, resumed and finished 2026-12-08): the kit in the shared notes folder
(`side-session-notes/local_f8af3d20-…/UIKITPAN-s5-gate/README.md`) holds the gate scripts for reuse. `router2.sh` and
`gate-r2.sh` (in this session's scratchpad, copied to the kit) keep each lane's coverage profile: xcodebuild writes one
`Build/ProfileData/<udid>/Coverage.profdata` per run, so lanes sharing a derived-data dir and device overwrite each other's.

Next:
1. Done: route A in sheets (969b38d, b41b327), D103 (3d394b3), D103's gate, residue 2 and the coverage fixes (5060209).
2. Done 2026-12-08: integration review and the fast-forward of main (user "Ok with integration review and merge"). Not pushed:
   the new Mac reads `origin`, so push main when the user says so.
3. Kept on purpose: the local spike branches `claude/uikitpan-claim-wip`, `claude/uikitpan-claim-route-wip` (19eb3dd, cited in
   design §9) and `claude/uikitpan-claim-perf-wip`. Delete them when the design no longer needs the citation.
4. Done 2026-12-09: item 97 (1)–(3) (beed937). Main does not have it yet: fast-forwarding main to the branch needs the user.
5. Done 2026-12-14: item 97 (4) and (5) (fc9007c). Main does not have it: fast-forwarding main needs the user.

Tests:
- Item 97 (4)+(5), gate `gate97b` (2026-12-14, fresh devices and derived data): unit, 23 suites with coverage (the 20 UIKit
  ones plus `NestedArbitrationTests`, `ArbitrationRegistrationTests`, `UIKitPanDeclineTests`), 313 / 313 on 27.0, 18.5, 17.5;
  `--uikit` 17.5 88 tests 0 failures, 18.5 and 27.0 the 3 known wheel `Picker` rows; `UIKitPanUITests` 15 / 15 on 26.5;
  coverage-uikit PASS, 100 % lines, regions and functions in every file; scope 0.
- Item 97 (1)–(3), gate `gate97` (2026-12-09, fresh clones and derived data, scripts in the kit): unit, 20 UIKit suites with
  coverage, 261 / 261 on 27.0, 18.5 and 17.5; `--uikit` 17.5 88 tests 0 failures, 18.5 88 with the 3 known wheel `Picker`
  rows; P2 / P1 on 17.5 with the claim, the picker, both, a key overlay window: P2 top 399 medium, as native; `-ZTronClaimRoute
  anchor` 69 (the §8 baseline). Coverage: `ControlClaim.swift` 281 / 281 lines, 161 / 161 regions, 71 / 71 functions;
  `ControlClaimCore.swift` 81 / 81, 83 / 83, 32 / 32 (`UIKitPanRecognizer.swift`, unchanged, needs the 26+ lanes this gate did
  not run). Scope 0 violations.
- Integration (2026-12-08): demo UI full suite on 27.0 at f0e7da5 (fresh iPhone 17 Pro, own derived data, under the lock):
  366 tests, 49 skipped, 3 failures, the known wheel `Picker` rows (items 37–39); the filler row passes. Physics 119 / 119,
  arbitration 39 / 39, scope gate 0 violations. The 26+ lane is the one main's Swift 6 change (`onGeometryChange` paths) reaches
  that the branch's gates had not run; the unit suite covers it on 17.5 / 18.5 / 27.0 (1b6ce6b).
- The merge 1b6ce6b, full unit suite on fresh devices: 985 / 985 in 84 suites on 17.5 and 27.0. 18.5: 985 with 1 issue,
  `ChromeLeafTests.aScriptedScrollAndZoomRun…` (the known global-render-counter load flake, host load about 230), then
  `ChromeLeafTests` alone 13 / 13 three times. Physics and arbitration packages are unchanged on both sides.
- Delta gate `gate-r2` at 5060209 (2026-12-08, fresh derived data, each lane its own profile):
  - Unit with coverage, 20 suites: 257 / 257 on 17.5, 18.5 and 27.0.
  - `UIKitPanUITests` 15 / 15 on 27.0 and on 26.5 (the filler row fixed).
  - `--uikit` subset: 17.5 88 tests, 0 failures; 18.5 88 tests, 3 failures, the known wheel `Picker` rows.
  - `--picker` `UIKitControlsUITests` on 17.5: 21 / 21.
  - Sheet rows on 17.5: P2 top 399 with medium + large for the claim, the picker opt-in, both, and with a key overlay window;
    native 399 the same; `-ZTronClaimRoute anchor` 69 / large (the §8 baseline).
  - coverage-uikit: PASS, 100 % lines, kind-0 regions and functions in all 14 files. Scope gate: 0 violations.
- D103's gate `finalgate103` at 3d394b3 (2026-12-08, about 12 h):
  - Unit with coverage: 252 / 252 on 17.5, 18.5 and 27.0. The `--picker` lane on 17.5: 21 / 21. P2 / P1 rows on 17.5 native as
    above; on 18.5 P2 expands to large in every variant, the 18.x sheet sharing that design §9 records before the claim.
  - Matrix (366 tests preferred and forced, 88 `--uikit`): 17.5 0 failures in all three lanes; 18.5 the known `SheetUITests`
    Y1–Y5 (Y4 passed in the forced lane) and the three wheel `Picker` rows; 26.5 and 27.0 the three wheel `Picker` rows plus
    `UIKitPanUITests.testFillerDragScrollsTheZTronView`, bisected on 27.0 (ca8b44a green 6 / 6, 7407ea1 and 969b38d red 3 / 3)
    to D101's switch row in the wheels content: "Filler 1"'s centre moved to about 557 pt, below the 520 pt view, so the drag
    started on the page. Fixed in the test (5060209).
  - coverage-uikit: FAIL, 11 items in `ControlClaim.swift`, `PickerProbeRoute.swift` and `ZTronWindowRoot.swift` (fixed in
    5060209). Scope gate: 0 violations.
- Unit at 5060209 before the gate, 12 touched suites: 141 / 141 on 17.5, 18.5 and 27.0.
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
