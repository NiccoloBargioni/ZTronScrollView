# ITEM128-s1 handoff · 2026-12-17 / 18 · Opus 5.5 · max (side session of the PICKER-s4 coordinator)
Status: done for items 128 and 129 (D118, the slider route); new open item 130. Branch `claude/clever-gates-ecddbc` =
`claude/picker-s4` (08ab393, fast-forwarded) + this session's commits. Not pushed, not merged.

Timeline:
- 2026-12-17: diagnosis of item 128 and a demo-only spike (eb4101c). The library route needed UIKit on 17+ by default, so the
  question went to the coordinator.
- 2026-12-18: the user, in this session: "if no pure swiftui fix is able to give native parity, I accept UIKit import with the usual
  100% test cases coverage criteria. Open Item 129 must be brought to parity" (D118). Then item 129 was diagnosed, spikes v2–v4 were
  measured, and the route was built (70bd764) and gated.

## Changed
- `Sources/ZTronScrollView/Gesture/UIKit/SliderRouteCore.swift` (new, pure) and `SliderRoute.swift` (new, UIKit shell). They hold:
  - the per-window registry of outermost views;
  - the hold and block recognizers;
  - the shared per-touch sequence;
  - the member's window route;
  - the leaves (`onGeometryChange`, and a preference reader for 15 and forced fallbacks) and the host.
- `Sources/ZTronScrollView/Gesture/PanGestureAdapter.swift`: `SliderRouteAttach` (constant per view; the outermost view of a tree)
  and `SliderRouteBackground` (the availability branch, outside the gated directory).
- `Sources/ZTronScrollView/Gesture/UIKit/ZTronUIKitPanOptIn.swift`: the `ZTronControlDrags` docs (from 26 `.control` / `.ancestorGestures`
  also decide the route's block); no API change.
- Tests:
  - `SliderRouteCoreTests` and `SliderRouteShellTests` (new, 34 tests);
  - `ClaimHooksTrait.restore()` also resets the slider registry;
  - `scripts/coverage-uikit.sh --run` runs both new suites.
- Demo:
  - `UIKitControlsScreen` counts the wheels slider's `onEditingChanged` begins / ends (readout `edits=b.e`).
  - `UIKitControlsUITests.slider` asserts native's per-OS value and the edit counts in every lane: none where the pager takes the
    drag below 26, one begin and one end elsewhere. It settles 0.8 s first. The item 128 `XCTExpectFailure` is gone, and `record`
    prints slider and edits.
- `docs/SPEC.md`: the S2 amendment 2026-12-18 (D118), the S11 `ZTronControlDrags` line, an S12 bullet, an S14 "Sliders" row.
- `docs/design/ITEM128-slider-route.md`: as built (§2b item 129's mechanism, §4 spikes v1–v4, §5 the route, §7 open).
- `docs/progress/ITEM128-s1-data/`:
  - `lanes.txt` and `readouts/`;
  - `spike-and-trace.patch` (2026-12-17) and `spike-item129.patch` (the slider event probe, spike v4, the scratch vertical row);
  - `scripts/`.
- `Orchestration.md`: status line, D118, items 128 / 129 closed, item 130 new, session log.

## Decisions
- **D118 (user 2026-12-18):** UIKit where no pure-SwiftUI route reaches parity, at 100 % coverage. It is built as a scoped,
  default-on route: only touches that start on an enabled `UISlider` inside an outermost ZTron viewport ever meet its recognizers.
- **The per-touch mode keys on the slider, not on the OS.** A slider with no recognizer of its own (17.5, 18.5) gets
  `.discard`, only where the tree scrolls x. A slider with its own recognizers (26.5, 27.0: its pan) gets `.hold`. An app built
  with an older SDK thus gets whichever slider its runtime gives it.
- **From 26 the block, not a coordinator decline.** The decline alone leaves SwiftUI's recognizer recognizing, which flips
  `onEditingChanged` on 27.0. Native does the same under an app ancestor gesture (probe e4), hence the opt-out: under
  `.ancestorGestures` the app's gesture keeps the drag, and the ZTron views still drop it (item 47's `controlClaimed`).
- **Vertical drags that start on a slider are out of scope (item 130).** The route keeps today's behaviour there.
- **Per-frame cost.** One stored frame per frame in which an outermost viewport moves in its window (D102's measured leaf: about
  2 µs). Nothing else runs per frame. The cost kit was not run (D100 runs stay paused).

## Open
- **Item 130 (new):** a vertical drag that starts on a slider (design §7). Native 17.5 / 18.5 scroll 50 and native 26.5 / 27.0
  scroll 0, while ZTron gives 1 / 0 / 50 / 50, with or without the route.
- **The SDK-linkage case** (an SDK older than 26 on a 26 runtime), **15.0 / 16.0** (the M1 lane) and **`Toggle` in a pager:** not measured.
- **`.ancestorGestures`:** covered by unit tests only.
- **Inherited coverage gaps** in `ControlClaim.swift` (99.4 %) and `UIKitPanRecognizer.swift` (98.2 %), files this branch does not touch,
  the same as at the base (owner: the UIKITPAN line). The move-between-windows test of `SliderRouteShellTests` shows how to cover
  `ControlClaimRouteLeaf`'s identity closure (`ControlClaim.swift:504`).
- **Item 129's 27.0 flip in a plain ZTron view under an app's own ancestor `DragGesture`:** native flips too (e4). That is parity, not a defect.

## Next
1. The coordinator / user: merge order with `claude/picker-s4` (this branch sits on it).
2. Item 130: measure native away from the thumb, then extend the hold (below 26) and the block (26+) to vertical drags.
3. When D100 runs resume: the cost kit on a ZTron view inside a native page (the leaf's per-frame store).

## Tests
All lanes are on private clones (i128-175 / -185 / -265 / -27, unit lanes on i128u-*), one demo UI lane at a time under the
machine-wide lock. The record is in `docs/progress/ITEM128-s1-data/lanes.txt` and `readouts/`.

- **The rows, at 70bd764.** `UIKitControlsUITests` 31 / 31 in:
  - the default lane on 17.5, 18.5 and 26.5 (27.0: 30 / 31 in b1d-27, before the last test-only edit; its one red is below);
  - `--picker`, `--forced` and `--uikit` on 27.0, 17.5, 18.5 and 26.5 (12 lanes).

  Every slider row equals native's lane on the same clone:
  - 17.5 / 18.5: plain and nested 76 with `edits=1.1`; pager 0 with `edits=0.0`, the pager rubber-banding;
  - 26.5 / 27.0: 71 with `edits=1.1` in plain, nested and pager, the page still.

  The native slider rows (`--native`) pass on 4 OSes with the new oracle (b1n-27, b1n-175, gn-sl-265, gn-sl-185).
- **The nine suites, default lane, 70bd764** (UIKitControls, MixedTopology, NestedPager, Pager, Pan, ButtonDrag, UIKitPan, Header,
  ControlClaim):

  | OS | passed / failed / skipped | base |
  |---|---|---|
  | 27.0 | 99 / 0 / 17 | PICKER-s4 s2d-27: 99 / 0 / 17 |
  | 17.5 | 113 / 0 / 3 | s2d-175: 113 / 0 / 3 |
  | 18.5 | 113 / 0 / 3 | — |
  | 26.5 | 99 / 0 / 17 | — |

  No row is red, so no base rerun was needed.
- **One red, not reproduced.** `testStepperTapIncrementsAndDecrements` on 27.0 (b1d-27): the stepper's buttons were missing from
  XCUI's tree, while the hold row passed in the same run. It passed in the four later 27.0 runs (`--picker`, `--forced`, `--uikit`,
  the nine suites). The route's recognizers never receive a stepper touch.
- **Unit, 70bd764, beside the UI lanes.**
  - 17.5 and 18.5: 1272 / 1272.
  - 26.5 and 27.0: 1271 / 1272. The one red is the known `ChromeLeafTests.aScriptedScrollAndZoomRunNoContentBodyAndOneLeafBodyPerFrame`
    flake (`chromeLeaf.body` 28 for 20).
  - `ChromeLeafTests` alone, branch and base interleaved, 3 runs each on 27.0 and 26.5: 13 / 13 in all 12.
  - 0 feedback-loop warnings (DBG-s9).
  - The new suites: 34 / 34 on 27.0 and 17.5.
- **Coverage gate** (`coverage-uikit.sh --run`, 27.0 + 17.5): `SliderRoute.swift` 100 % (333 / 333 lines, 219 / 219 regions, 108 / 108
  functions), `SliderRouteCore.swift` 100 %, `ZTronUIKitPanOptIn.swift` 100 %. The gate's FAIL comes from the inherited gaps
  (`ControlClaim.swift` 99.4 %, `UIKitPanRecognizer.swift` 98.2 %), unchanged from the base.
- **Scope gate:** 0 violations (135 files).

## Scratch and cleanup
Done at the end of the session: the clones i128-* and i128u-*, their CoreSimulator logs, the temp xcodebuild logs, the scratch
worktrees (wt-diag, wt-sp2, wt-base) and the scratchpad. The lock was released after every lane.

Usage: not measured.
