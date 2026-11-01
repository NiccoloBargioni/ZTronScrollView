# DBG-s12 handoff · 2026-11-01 · Opus 5.5 (Debugger) — user request: the bottom-edge refresher mirrors the top one (no new API)
Status: done. Bottom/trailing measured against the mirrored top/leading in every scenario asked for. One unintended asymmetry was found and fixed: a hold on content shorter than the viewport. The centred-alignment residual found with it was then fixed at the user's request ("Fix it"; below). Branch `claude/dbg-refresh-reversal`, commits d3752fd and the centred fix on top of DBG-s10's 91ea62b; not merged, not pushed. Decision D71 (amended for centred content). No new API (`.loadMore`, `ZTronRefreshConfiguration(allowedEdges: [.bottom])` and `.refresher(edges:)` are unchanged; the 44 pt `loadMorePadding` stays and is kept out of the mirrored runs, which use one configuration on both edges).
Measured (`RefreshSymmetryTests`: each scenario runs on one edge and records every frame in that edge's own coordinates, then the frames of opposite edges are compared one by one. A frame holds pull, hold, progress, mode, engine phase, retraction look, mounted leaf, the `.default` frame and clip, the `.system` frame and opacity):
- Identical before the fix, top ↔ bottom and leading ↔ trailing, on both OS paths:
  - trigger and progress; rubber band of the pull (today's band; D67's P1 is not in this branch); indicator placement and progress;
  - the hold at the lift and the end of the refresh with its retraction, for `.whilePulling` (lift first, or the action returning under the finger) and `.onRelease`;
  - `beginRefreshing` / `endRefreshing`; `overlay: true`;
  - `disablesWhenZoomed` at zoom 2 (nothing pulls, no hold);
  - the DBG-s10 scenario mirrored (two touches, and a caught fling, then the pull).
- **Asymmetric before the fix: content shorter than the viewport** (300 pt in an 800 pt viewport, and the same on x):
  - a pull past the trigger sprang back to rest instead of to the hold (top 156.0 → hold 60, bottom 146.0 → 0);
  - `beginRefreshing` revealed nothing (bottom pull 0, empty frame while refreshing);
  - the real app (`-ZTronRefreshSection short`) showed the same: the bottom indicator shrank from 60 to 0 while the refresh was still running.
  - Cause: `AxisBounds.max = max(min, content + end − viewport)`. A start hold always moves `min = −start`; an end hold added to `end` moves `max` only when the content overflows. When the content fits, `max` stays clamped to `min`.
- Leading ↔ trailing (shared code): the same short-content asymmetry and nothing else. The fix is in the shared bounds, so trailing is fixed by the same lines. Keeping trailing out would take extra code (pass a zero trailing hold in `ResizeMath.axisInsets`); tell me if it should stay out.
- Not unintended / not ours: the bottom indicator of short content sits at the viewport's bottom edge (MJRefresh's back footer: `max(contentHeight, scrollHeight)`), not under the last row. That is the mirror of the top under top-leading alignment, and the suite's frames match.
Changed:
- `Packages/ZTronScrollPhysics/.../AxisGeometry.swift`: `AxisInsets.endHold` (default 0, clamped into `0…end`). `AxisBounds.max = max(min, content + end − endHold − viewport) + endHold`. Nothing changes without a hold, or when the content overflows. With a hold on content that fits, `max = min + hold`: the content rests the hold away from the end edge, as MJRefresh's footer does (inset `−deltaH`), and as a start hold does at the top.
- `Sources/ZTronScrollView/Render/ResizeMath.swift`: `axisInsets` / `geometry` take the hold. `resolve` lerps the hold with the insets (`plus(lerp(prev.hold, cur.hold), insetsAnimated, minus: cur.insets)`). It draws an end edge that fits without the hold from its own offset, because the centre rule (ZTronMapKit, verbatim) clamps it to rest. That would make the SwiftUI-animated reveal and reset jump by H. `presented` lerps the hold.
- `Render/ResizeCommit.swift`: `Snapshot.hold`. `State/ZTronScrollState.swift`: `makeZoomGeometry`, `settleOffset` and `syncCommit` pass `metrics.refreshHold`. `Chrome/ChromeLeaf.swift`: the chrome's overshoot uses the same bounds.
- Centred fix: `AxisGeometry.swift` (`startHold`, `alignmentPadding`, `bounds`); `Render/ContentTransform.swift` (`hold` animated beside `insets`); `ResizeMath.realize` / `intent` / `resolve(holdAnimated:)` pass the hold to the geometry; `ZTronScrollState` `settleOffset`'s realize and `alignedIDs` take it too.
- Tests:
  - `Tests/.../RefreshSymmetryTests.swift` (new, 8 tests × both OS paths × both pairs; the action is released until it has returned): the five mirrored scenarios above, plus the drawn shift of held short content (60 pt at both edges), the centred residual, and `resolve` during an animated reveal and reset.
  - `Packages/.../BoundsHoldTests.swift` (new, 6: 4 for D71, 2 for the centred rule).
  - `Demo/.../RefreshUITests.swift`: `testAShortListHoldsTheIndicatorAtBothEdges`, which checks top, then bottom. The last refreshing leaf frame is the whole 60 pt; the clear starts with the pull at the hold; 1 action, 0 content bodies, back at rest.
  - `Demo/.../RefreshUITests.swift`: `testCentredShortContentMovesByTheHoldAtBothEdges` (`shortCentred`): the last probe position before `clearHold(` is 60 ± 2 pt from the final rest, top and bottom.
  - `Demo/.../RefreshScreen.swift`: `-ZTronRefreshSection short` (4 rows in 360 pt, `.refresher(edges: [.top, .bottom])`), added after `native`. `shortCentred` (the same with `.defaultScrollAnchor(.center, for: .alignment)`, a 2.5 s action) and `nativeCentred` (SwiftUI's centred `ScrollView` + `.refreshable`), both read by `RefreshContentProbe` (`rf probe y=`).
  - `RefreshSymmetryTests`: a centred setup in the refresh, below-trigger and begin/end scenarios; a `moved` field (the drawn content's distance from rest); `aHoldOnCentredShortContent` now expects 60 pt at both edges.
Decisions: D71 — an end hold lengthens the range by the hold whether or not the content fits (the mirror of a start hold, MJRefresh's footer). Short content held at the bottom rests the hold away from rest, and its indicator shows at the viewport's bottom edge. Amended: holds do not narrow the alignment padding, so centred short content also moves by the hold at both edges (native SwiftUI, 60 pt); under a start hold the range fits the padded length.
Centred alignment (fixed after the first report, at the user's request): zoom enabled at its minimum scale, or an explicit `.center` anchor, with content shorter than the viewport.
- Before: the indicator was the same at both edges, but the drawn content moved 30 pt at the start edge and 90 pt at the end edge for a 60 pt hold. The hold, being part of the insets, narrowed the free space the content is centred in, so the padding shrank by H/2 at either edge: against the move at the start, with it at the end.
- Native (27.0, `-ZTronRefreshSection nativeCentred`: `ScrollView` + `defaultScrollAnchor(.center, for: .alignment)` + `.refreshable`, read by the `rf probe` content reader): SwiftUI moves centred content by the whole 60 pt refresh inset. Its readers lose the 60 pt while refreshing (`native-refresh-control-facts`): the probe read about 92 during the hold, 152.3 when it ended, then decayed to 92.
- Rule now (D71 amended): a hold moves short content by the hold at both edges, whatever the alignment. `AxisInsets.startHold` joins `endHold`; `alignmentPadding` leaves both holds out of `free`. Under a start hold, `AxisGeometry.bounds` fits the padded length `content·s + pad`. A start hold that pushes the far end of centred content past the end inset then scrolls the rest into view, as `UIScrollView` does with overflowing content (`pad = 0` is exactly UIKit). At the end edge the range is the hold (D71) and needs nothing more. A first attempt capped the padding at `free − startHold` instead; that moved leading content 45 pt and trailing 60 pt on the rig's x axis (90 pt free), so it was dropped.
- The tight case (a hold that does not fit beside centred content) was not measured natively.
- `ContentTransform` animates the hold as its own vector (`TransformVector.hold*`, `resolve(holdAnimated:)`), so a SwiftUI-animated reveal or reset lerps the padding with the hold instead of reading the hold from the animated insets.
P1 / P2 (DBG-s11's proposals, D67 in the parity session): the user's requirement is that whatever is decided applies equally to bottom/trailing (`.loadMore`: H includes `loadMorePadding`). I sent this to the parity session (their branch; I did not edit it). Their D67 is now committed with all four edges mirrored (`claude/unruffled-hopper-8214fb` 0e2c03d: `bandFree` returns the whole hold incl. `loadMorePadding` while an edge does not hold, 0 while it holds; the symmetry line is in their handoff, fd1b079). Their trial `git merge-tree` with 7fafb2e conflicts only in `Orchestration.md`. Not implemented here.
Open:
- A rotation while a short list holds its bottom: `settleOffset` realises the centre intent, which clamps to rest, so the content drops to rest until the hold clears. The indicator then shows the pull. Not measured on a device.
- Not run: iOS 15/16 runtimes (not on this Mac), the `--uikit` lane, 18.x / 26.x, the full demo UI suite.
- Device feel not checked.
Merge with main after INTEG-s1 wave 1 (71c9380; `git merge-tree` against 1c102c3, nothing merged): only `Orchestration.md` conflicts. It is append-only: keep both sides. INTEG-s1 used D72/D73 and items 24–26, so D71 and item 23 stay as they are. `ContentTransform.swift` and `ZTronScrollState.swift` merge cleanly. `RefreshSymmetryTests` hosts no views, so INTEG-s1's iOS 26+ hosting rule (`AnyView` + `HostingViews.track`, `Unhost.swift`) does not touch it. That rule is what fixes the intermittent DBG-s9 guard seen in the first 27.0 full run below.
Merge with the M8b-3 branch (`refs/heads/claude/cool-stonebraker-0015c9`, 18620ed; checked with `git merge-tree`, nothing merged):
- Textual conflicts: `ResizeMath.swift` (`presented`) and `Orchestration.md` (append-only: keep both). `ResizeCommit.swift`, `ZTronScrollState.swift`, `RefreshScreen.swift` and `RefreshUITests.swift` merge cleanly.
- Semantic follow-ups, in the same merge commit. Every `Snapshot(...)` the M8b-3 resize tracks build must carry `hold` the way it carries `insets`:
  - `presented`: `hold: lerp(prev.hold, cur.hold, t)`;
  - `moved(_:along:by:)`: `e.hold + (b.hold − a.hold)·k`;
  - `shifted`: `plus(s.hold, b.hold, minus: a.hold)`;
  - `bounded`: clamp like `insets`.
  `Snapshot` equality (and so `Tracks`) picks the field up by itself.
- Then run `RefreshSymmetryTests`, `ResizeMathTests`, `ResizeStateTests` and `HeaderResizeTests`, plus the M8b-3 seam lab's hold-during-resize scenarios (D66 reveal, `RefreshResizeEffect`).
  - Tools and README: shared notes folder `m8b3-hold-resize-lab/` (`scen.sh`: ROT 5, RES 8, NEW 5, HDR 3, `-forced` for the forced lane; `runlane.sh`; `an.sh` + `holdgap.py`; `gaps.py`; the PASS rule).
  - Run on 27.0, 17.5 and forced. D71 can move the bottom/trailing hold cases (`hbottom`, `htrailing`, `hoverlay`, `vbottom`).
  - References at 18620ed: `docs/progress/M8b-s6.md`, section "Review of item 21 follow-ups".
Next:
1. Merge `claude/dbg-refresh-reversal` (DBG-s10 + DBG-s12) into main. The parity branch already merged 91ea62b; their D67 band code reads the edge's hold, so re-run `RefreshSymmetryTests` after both land. D67 also moves the demo list's trigger to 75 pt (≈ 98 pt of travel) and resizes `RefreshUITests`, so re-run the two DBG-s12 UI tests (`testAShortListHoldsTheIndicatorAtBothEdges`, `testCentredShortContentMovesByTheHoldAtBothEdges`) there too.
2. If a device check of centred short content under a tight hold disagrees with the padded-length range, measure SwiftUI there (`nativeCentred` with taller rows).
3. Design docs: M8b §1.4 "Content shorter than viewport" gains the D71 sentence. Not edited here: the parity session has SPEC and M8b in flight.
Tests (private clones, own derived data, staggered lanes):
- Physics `scripts/test-physics.sh` → **115 tests in 19 suites passed** (4 new `BoundsHoldTests`).
- 27.0 iPhone 18 Pro clone and 17.5 iPhone 15 Pro clone, each running the unit Refresh* suites, ReachEdge, RefreshSymmetry, ResizeMath, ResizeState, HeaderResize, ContentOverlay and HeaderFit: **17.5: 181/181**. **27.0: 181, 1 red**: `aRefreshFromAPull` overlay, forced path, the top run still refreshing at frame 61. The rig's release came before the action's task reached its gate; that task runs on the cooperative pool, two lanes were loading the host, and `release()` is then a no-op. The suite now releases until the action has returned (`finishAction`); after that **8/8 three times on 27.0, 8/8 on 17.5**.
- 27.0 full unit suite → **730 tests in 66 suites passed**.
- `RefreshUITests` → **17/17** on 27.0 preferred, 17.5 preferred and 17.5 forced (16 + the new short-list test, 0 restarts). **27.0 forced: 16/17**. The red one, `testCustomIndicatorFollowsTheModes`, failed when XCUI lost the custom view between `exists` and `value`, under the same load; that screen has no end hold. Re-run alone with the short-list test on 27.0 forced: **2/2**.
- `HeaderUITests` on 17.5 preferred → **9/9**.
- Red before the fix (the bounds line reverted, 27.0): `RefreshSymmetryTests` 4 of 8 red (38 issues: short refresh, short begin/end, drawn shift, the centred pin, `resolve` while animating). `testAShortListHoldsTheIndicatorAtBothEdges` red on the bottom: refreshing frames `[60, 54, 47, … 0]`, the indicator retracting while the refresh still ran.
- Centred fix (7fafb2e, bda87cc), private clones, lanes staggered, host load averages 300–980:
  - Physics → **117 tests in 19 suites passed** (6 `BoundsHoldTests`).
  - First rule (padding capped at `free − startHold`): `RefreshSymmetryTests` red on the leading/trailing pair only (leading moved 45, trailing 60), so it was replaced by the padded-length range.
  - 27.0, eight suites (RefreshSymmetry, ResizeMath, ResizeState, HeaderResize, Transform, RefreshHold, RefreshRetract, ReachEdge) → **93/93**.
  - 27.0 full unit suite → **730 tests in 66 suites passed**, twice. The first run tripped the DBG-s9 guard with 15 feedback-loop warnings. All of them named one reused address (`StatefulContent` / `OverlaidContent` / `GrowingContent` hosting views); other branches' runs today show the same signature intermittently (13 and 19). The rerun had 0.
  - 17.5 unit Refresh*/Symmetry/Resize/Header/ContentOverlay/HeaderFit lane → **181/181**.
  - `RefreshUITests` (18, both new tests included):
    - 27.0 preferred **16/18**: `testOverlayPullSpinsAndRests` and `testRefreshableMapsToTheSystemRefresher` failed at "Failed to tap Reset" (launch under load); **2/2** alone.
    - 27.0 forced **18/18**.
    - 17.5 preferred **17/18**: DBG-s10's `testAPullAfterAScrollShowsTheIndicator` didn't reach Idle within 8 s on the long list, which has no padding; **passed** on rerun.
    - 17.5 forced **18/18**.
    - The two 17.5 runs first failed to start: 60 s simulator boot timeout; the clone was pre-booted, which took 12 min.
  - `HeaderUITests` 17.5 preferred **8/9**: `testProfileRefreshesInTheGapBelowTheHeader` failed at launch ("Failed to get launch progress"); **passed** alone.
- Not run: iOS 15/16 runtimes (not on this Mac), the `--uikit` lane, 18.x / 26.x, the full demo UI suite, the M8b-3 hold-resize lab.
Usage: not measured.
