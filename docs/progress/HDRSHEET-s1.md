# HDRSHEET-s1 handoff · 2026-11-08 · Opus 5.5 · max
Status: done for the core, the API and the measured mechanism. The library's live path in a sheet arrives with D87's S3 (the shell),
which wires the core types below. Branch `claude/practical-maxwell-f7f562` (FIRSTLAYOUT-s2's D90, then S2 core merged in at e918626).
Not pushed, not merged.

Request (user, 2026-11-08, in the FIRSTLAYOUT-s2 session): "Let's try to make it a viewmodifier: default header swallows the drag. Must be
consistent across all devices." Context: without the proxy our header stretched in H1 / H3 where native lets the sheet take the drag, and on
18.5 H3 / H4 shared the drag with the sheet (D46).

Amendment (user, 2026-11-08, after the first build kept every push in the content): "I would say if the header is collapsed then pushing
up expands sheet". It is built as the push gate below, and D94 covers both parts.

Changed:
- `Sources/ZTronScrollView/Modifiers/ScrollEnvironment.swift`: public `View.ztronScrollHeaderSwallowsSheetDrag(_ swallows: Bool = true)` and
  `EnvironmentValues.ztronHeaderSwallowsSheetDrag` (default `true`).
- `Sources/ZTronScrollView/Gesture/UIKit/SheetProxyCore.swift`:
  - `SheetMirrorInput.headerRoom`: the proxy's top inset grows by `SheetHeaderRoom.length` (10 000 pt);
  - `SheetHeaderRoom`: `applies(…)`, plus `ours(fromProxy:)` and `proxy(fromOurs:)`, which map the offset through our pan's rubber band
    past our top edge;
  - `SheetProxySync.ourOffset(fromProxy:room:)` and `write(…, room:)`;
  - the push gate: `SheetHeaderRoom.collapsed` (`collapseDistance` in `init`), `opensPushGate(proxyY:translation:sheetCanExpand:)` and
    `pushGateTopInset(proxyY:)`.
- `Tests/ZTronScrollViewTests/SheetHeaderRoomTests.swift` (new, 12 tests: 9 for the room, 3 for the push gate). `scripts/coverage-uikit.sh` gates it.
- Demo, the stand-in for S3's shell:
  - `SheetProxyProbe.room` applies the same room. R2 is forced on with the room: under R1 UIKit would decelerate inside the room;
  - `-ZTronSheetHeaderSwallow 0` gives the sheet's way, and `SheetOurList` applies the modifier from the flag;
  - the readout has `px.room`;
  - `SheetProxyProbe.gatePush`, called from `SheetProxyScrollView.gestureRecognizerShouldBegin`, opens the gate, and `tick` brings the room
    back at rest. The readout counts the gates opened as `px.pg`.
- `SheetRowsUITests`: H7 (medium, push up) and strict W1–W3 (proxy variant: W1 medium pull, W2 large-only pull, W3 medium push up), each
  asserting the swallow or the sheet's way from `ZS_SP_ARGS`. `evidence(…)` returns the readout. After the amendment, two more rows:
  W4 (the header collapsed by a first push, then a push up: the sheet expands) and W5 (collapsed, then a pull: the sheet stays).
  `headerDrag(…, first:)` drags once before the measured drag.
- Docs:
  - `docs/design/SHEET-parity.md`: §13 (API, mechanism, "For S3", the SPEC text for S5, open), with pointers in §5 item 2 and §10;
  - `Orchestration.md`: D94, the session paragraph, a State row, the status line.

Decisions: D94.
- **Renumbered from D92.** REFDELAY-s1 (branch `claude/distracted-hofstadter-30bf67`) took D92 and D93 at 13:41–13:44, before
  3107636 (13:52). The messages of 3107636 and 50b78de still say D92; read them as D94.
- **Semantics.** `true` (the default): a drag that starts on the content of a view with a scaling header never moves the sheet down or
  dismisses it. The pull stretches the header as outside a sheet, and a push up collapses the header first. A push up that starts with
  the header collapsed expands a sheet that can still expand (the amendment). `false`: the sheet takes the drag as with `ScrollView`.
- **It runs on (d) only.** Today's path cannot be the same on every OS. 18.x shares the drag (D46), and the pure-SwiftUI fix was refused
  (D74). D87 turns (d) on in every sheet, so the shipping configuration is consistent. An opted-out view keeps D36 and D46.
- **The room, not a new decision path.** UIKit leaves a drag to a scroll view that is not at its top edge on every OS; that is H4's rule,
  already native under (d). A room no finger can cross makes that the rule at the top too. The stretch then equals our own pan's,
  because the band is mapped.
- **The push gate (the amendment).** In the pan's `gestureRecognizerShouldBegin`, the proxy's top edge moves to where the proxy stands.
  The direction is known there, and UIKit's sheet reads the edge only after it (W4, measured on 17.5, 18.5 and 27.0). The gate opens only for a pan that
  begins upward, with the header collapsed, while the sheet can still expand (not at its largest detent).
  - A header that cannot collapse counts as collapsed, so its push from rest expands the sheet, as native.
  - Past the collapse point the header stays collapsed, so the push expands the sheet there too. A `ScrollView` scrolled away from its
    top would scroll instead, because UIKit expands a sheet only from the scroll view's top edge. The user's rule decides here.

Open:
- S3 must wire it (design §13 "For S3"). Until then the library's own path is unchanged, and the demo proxy is the only place it runs.
- A header with a refresher: the control owns the pull (no room), which is unmeasured with a header.
- Not measured under the gate (design §13 Open):
  - a push that expands the sheet and then scrolls, in one drag;
  - a push that opens the gate and then reverses;
  - `prefersScrollingExpandsWhenScrolledToEdge == false`.
- 18.0, 18.6, 26.x: not run. 15/16: the M1 lane.
- Flaky, not from this work: `SheetYieldTests.flippingTheFlagCostsTheContentNothingBeyondAnyEnvironmentKey` on 17.5 (PICKER-s2 item 4). It
  failed 2 of 3 times alone here; it passes in full-suite runs.

Next:
1. S3 wires `SheetHeaderRoom` and the push gate into the shell (design §13 "For S3"); S4 adds W1–W5 to the matrix on 6 runtimes.
2. S5 applies §13's SPEC text (S12, plus a pointer in S10).

Tests:
- Unit (27.0): the sheet suites 95/95. `scripts/coverage-uikit.sh`: 143 tests in 12 suites, `SheetProxyCore.swift` 100 % (171/171),
  `SheetDetector`, `SheetRefreshBridge`, `TouchObserverCore`, `UIKitPanCore`, `ZTronUIKitPanOptIn` 100 % (`UIKitTouchObserver` reads
  94.6 % in a unit-only run because the full gate covers it with the UI bundles; not touched here).
- UI: `SheetRowsUITests` on private `simctl create` devices under the machine-wide lane lock. SHEETP lines are in
  `docs/progress/HDRSHEET-s1-sheetp.txt` (`scripts/sheet-parity-table.py`).

  | OS | swallow (default, proxy) | sheet's way (`-ZTronSheetHeaderSwallow 0`, proxy) | native | ours (no proxy) |
  |---|---|---|---|---|
  | 17.5 | 10/10 | 8/8 | 5/5 | 5/5 |
  | 18.5 | 10/10 (W2 failed once in the set on "Failed to terminate" with no readout, then passed alone) | 8/8 | 5/5 | 5/5 |
  | 27.0 | 10/10 | 8/8 | 5/5 | 5/5 |

- What the rows show (17.5 / 18.5 / 27.0; the header rests at 240 and collapses to 64):
  - **Swallow:**
    - H1 / W1 (medium, pull 250): the sheet top stays at 399 / 410 / 415, the header stretches to 339 / 340 / 343, and the sheet
      never dismisses.
    - H3 / W2 (large-only, pull): the top stays at 69 / 72 / 62 and the header stretches to 352.
    - H7 / W3 (medium, push 250): the sheet stays medium and the header collapses to 64. The offset ends at 0, or at 10 on 27.0.
    - H2 and H4 match native by movement: the header goes 240 → 64; the content goes 660 → 520, where native goes 900 → 760.
    - H5 / H6 open at rest.
  - **Sheet's way:** equals native on every row and OS.
    - H1 / W1 dismiss.
    - H3 / W2 move the sheet 69..148 / 72..152 / 62..142 with no stretch.
    - H7 / W3 expand the sheet to large.
    - H2 and H4 match native by movement.
  - **Ours without the proxy:** 17.5 and 27.0 already give the swallow rows (D36). 18.5 shares the drag (D46):
    - H3: the sheet moves 72..152 while the header stretches to 319;
    - H4: the sheet moves 72..212 while the content scrolls 9 pt;
    - H7: the sheet expands while the header gives 9 pt;
    - H1: the sheet dismisses.

    That is why D94 runs on (d) only.

Tests after the amendment (the push gate), the same build on every lane:
- Unit (27.0): `SheetHeaderRoomTests` 12/12. The gate's unit suites (`coverage-uikit.sh`'s list) ran 146 tests in 12 suites, with
  `SheetProxyCore.swift` at 100 % (177/177) and the other cores at 100 %. `UIKitTouchObserver` is as before: the UI bundles cover it.
- UI: `SheetRowsUITests` with the demo proxy.

  | OS | swallow, H1–H7 + W1–W5 | sheet's way, W4–W5 |
  |---|---|---|
  | 17.5 | 12/12 | 2/2 |
  | 18.5 | 12/12 | 2/2 |
  | 27.0 | 12/12 (H7 and W1–W5 in one run, H1–H6 in another) | 2/2 |

- What the new rows show (17.5 / 18.5 / 27.0):
  - **Swallow W4:** the second push expands the sheet from 399 / 410 / 415 to large (69 / 72 / 62). The content holds at 0 / 0 / 10,
    the header stays at 64, and the gate opens once (`px.pg=1`).
  - **Swallow W5:** the pull leaves the sheet at 399 / 410 / 415. The content comes back to -240 and the header to 240 (`px.pg=0`).
  - H1–H7 and W1–W3 give the same numbers as before the gate.
  - **The sheet's way, W4:** the first push already expanded the sheet, so the second scrolls the content (header 240 → 64).
  - **The sheet's way, W5:** the pull takes the sheet from large back to medium, as native.

Usage: not read this session.
