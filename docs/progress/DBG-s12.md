# DBG-s12 handoff · 2026-11-01 · Opus 5.5 (Debugger) — user request: the bottom-edge refresher mirrors the top one (no new API)
Status: done. Bottom/trailing measured against the mirrored top/leading in every scenario asked for. One unintended asymmetry was found and fixed: a hold on content shorter than the viewport. One residual is reported, not fixed (centred alignment, below). Branch `claude/dbg-refresh-reversal`, commit d3752fd on top of DBG-s10's 91ea62b; not merged, not pushed. Decision D71. No new API (`.loadMore`, `ZTronRefreshConfiguration(allowedEdges: [.bottom])` and `.refresher(edges:)` are unchanged; the 44 pt `loadMorePadding` stays and is kept out of the mirrored runs, which use one configuration on both edges).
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
- Tests:
  - `Tests/.../RefreshSymmetryTests.swift` (new, 8 tests × both OS paths × both pairs; the action is released until it has returned): the five mirrored scenarios above, plus the drawn shift of held short content (60 pt at both edges), the centred residual, and `resolve` during an animated reveal and reset.
  - `Packages/.../BoundsHoldTests.swift` (new, 4).
  - `Demo/.../RefreshUITests.swift`: `testAShortListHoldsTheIndicatorAtBothEdges`, which checks top, then bottom. The last refreshing leaf frame is the whole 60 pt; the clear starts with the pull at the hold; 1 action, 0 content bodies, back at rest.
  - `Demo/.../RefreshScreen.swift`: `-ZTronRefreshSection short` (4 rows in 360 pt, `.refresher(edges: [.top, .bottom])`), added after `native`.
Decisions: D71 — an end hold lengthens the range by the hold whether or not the content fits (the mirror of a start hold, MJRefresh's footer). Short content held at the bottom rests the hold away from rest, and its indicator shows at the viewport's bottom edge.
Residual asymmetry (reported, not fixed; user's call): centred alignment, i.e. zoom enabled at its minimum scale, or an explicit `.center` anchor, with content shorter than the viewport. The indicator is the same at both edges, but the drawn content moves 30 pt at the start edge and 90 pt at the end edge for a 60 pt hold. At the start, the range grows by H and the alignment padding shrinks by H/2. At the end, the range grows by H and the padding shrinks by H/2 in the same direction. No range rule gives both "content moves H/2" and "the end indicator shows" at the end edge; one would need an end pull that is not read from the offset. Pinned by `aHoldOnCentredShortContent`.
P1 / P2 (DBG-s11's proposals, D67 in the parity session): the user's requirement is that whatever is decided applies equally to bottom/trailing (`.loadMore`: H includes `loadMorePadding`). I sent this to the parity session to add to the proposal in `DBG-s11.md` (their branch; I did not edit it). Their uncommitted D67 sets `bandFree` for top/leading only, which I reported to them. Not implemented here.
Open:
- A rotation while a short list holds its bottom: `settleOffset` realises the centre intent, which clamps to rest, so the content drops to rest until the hold clears. The indicator then shows the pull. Not measured on a device.
- Not run: iOS 15/16 runtimes (not on this Mac), the `--uikit` lane, 18.x / 26.x, the full demo UI suite.
- Device feel not checked.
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
1. Merge `claude/dbg-refresh-reversal` (DBG-s10 + DBG-s12) into main. The parity branch already merged 91ea62b; their D67 band code reads the edge's hold, so re-run `RefreshSymmetryTests` after both land.
2. User: decide the centred residual (accept, or ask for an end pull that is not read from the offset).
3. Design docs: M8b §1.4 "Content shorter than viewport" gains the D71 sentence. Not edited here: the parity session has SPEC and M8b in flight.
Tests (private clones, own derived data, staggered lanes):
- Physics `scripts/test-physics.sh` → **115 tests in 19 suites passed** (4 new `BoundsHoldTests`).
- 27.0 iPhone 18 Pro clone and 17.5 iPhone 15 Pro clone, each running the unit Refresh* suites, ReachEdge, RefreshSymmetry, ResizeMath, ResizeState, HeaderResize, ContentOverlay and HeaderFit: **17.5: 181/181**. **27.0: 181, 1 red**: `aRefreshFromAPull` overlay, forced path, the top run still refreshing at frame 61. The rig's release came before the action's task reached its gate; that task runs on the cooperative pool, two lanes were loading the host, and `release()` is then a no-op. The suite now releases until the action has returned (`finishAction`); after that **8/8 three times on 27.0, 8/8 on 17.5**.
- 27.0 full unit suite → **730 tests in 66 suites passed**.
- `RefreshUITests` → **17/17** on 27.0 preferred, 17.5 preferred and 17.5 forced (16 + the new short-list test, 0 restarts). **27.0 forced: 16/17**. The red one, `testCustomIndicatorFollowsTheModes`, failed when XCUI lost the custom view between `exists` and `value`, under the same load; that screen has no end hold. Re-run alone with the short-list test on 27.0 forced: **2/2**.
- `HeaderUITests` on 17.5 preferred → **9/9**.
- Red before the fix (the bounds line reverted, 27.0): `RefreshSymmetryTests` 4 of 8 red (38 issues: short refresh, short begin/end, drawn shift, the centred pin, `resolve` while animating). `testAShortListHoldsTheIndicatorAtBothEdges` red on the bottom: refreshing frames `[60, 54, 47, … 0]`, the indicator retracting while the refresh still ran.
- Not run: iOS 15/16 runtimes (not on this Mac), the `--uikit` lane, 18.x / 26.x, the full demo UI suite.
Usage: not measured.
