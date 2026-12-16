# Item 99 diagnosis · 2026-12-15 · 18.x medium sheets: two defects, not one

**Fixed 2026-12-16** (D48 confirmed and ported, D116 new): `docs/progress/ITEM99-s1.md`.

Question: why does a ZTron view in a medium sheet start at 165-169 pt on 18.x where SwiftUI's own `ScrollView` starts at 0, and is that why
Y1, Y4 and Y5 fail? Diagnosis only: no library source changed. Tree: `claude/uikitpan-u3-u5-dcb75f` at 94e1f5d (S3 step 7).
Measured on 18.5 and 18.6 (private clones, `simctl launch`, no XCUI). 18.0-18.4 are not installed here; DBG-s7 / FIRSTLAYOUT-s1 measured defect 1 on 18.0-18.6.

## Conclusion
**Defect 1, the start offset (item 99). Cause confirmed, fix exists.** On 18.x SwiftUI lays a medium sheet out at the LARGE size first and at the
medium size about 20 ms later, in the same run-loop pass, before anything is drawn. `ZTronScrollState.applyViewport` (State/ZTronScrollState.swift:771)
exempts only the first viewport from S7's centre rule, so the second counts as a resize of a visible view: the offset goes 0 -> (758.3 - 420.3) / 2 = 169
(165 on the iPhone 15 size). A `UIScrollView` keeps its offset, so native stays at 0. Not caused by the proxy: `main` has the same code, gate or no
gate, so shipping behaviour has it. Fix: D48 (c55cc75, `claude/dreamy-gagarin-5b45a9`), written 2026-10-22, never merged because it waits for the
user's confirmation. Its premise (same pass) still holds and its source applies to today's tree with two small conflicts: start offset 0 on 18.5 and 18.6.

**Defect 2, hidden behind it: on 18.x the proxy is never placed in a sheet that opens at medium.** Independent of the offset. After the double layout the
sheet's hosting view refuses hit tests for 50-100 ms although the point is inside it. `ControlClaimRoute.check()` (Gesture/UIKit/ControlClaim.swift:409)
looks once, about 10 ms after the layout: the sheet does not answer, the presenter behind it does, so `SheetDetector.attribute` says `.outside`, and
`settledOutside` makes that final until the next appearance, also after the sheet expands to large. The view then keeps the old SwiftUI pan. New in
S3 step 6 (d59a0e9), behind the gate, so not in shipping behaviour. 17.5 and 27.0 place the proxy on the same rows.

## Which row fails for which reason (18.5)
| Row | Gate off | Gate on |
|---|---|---|
| Y1a, Y4 C1, Y5a | defect 1 | defect 1 |
| Y1b (sheet stretches 9 pt), Y4 C2 (`.scrolls`: the sheet takes the drag) | the shared drag of 18.x (D46 a; pure-SwiftUI fix refused, D74) | defect 2: the proxy that should prevent it is not there |

So "Y1, Y4 and Y5 fail because of the start offset" is true for Y5 and for the FIRST failing assertion of Y1 and Y4 only. With the offset suppressed
(`-ZTronSheetAnchorTop`, lanes m4 / m5 of 2026-12-15) Y5 passes and Y1 / Y4 still fail, at Y1b and C2. Item 99 and SHEET-parity 14.3b attribute those two to
the offset; that is wrong.
**Why the 18.5 gate-on lane looked almost green:** A1, A2, C1-C3, E1, M1, M2, S1, V1-V8 all ran on the old path there (readouts = gate off), but most of these
rows only print their readout (`evidence`), they do not compare it with native.

## Evidence (one launch per cell, gate on, medium start)
| | offset | proxy placed |
|---|---|---|
| today | 169 | no |
| Fix1 = D48 | 0 | no |
| Fix2 = check again when the presentation ends | 169 | yes, at +0.5 s |
| both | 0 | yes, at +0.5 s |
18.6: today and both = the same. Large start: placed at the first check, offset 0, with and without the experiments.

Unit suite with both experiments on plus D48's own tests, 18.6: 1155 tests in 93 suites, 1 failure (`ChromeLeafTests.aScriptedScrollAndZoomRun…`, 54 leaf
bodies vs 20), which passed when re-run alone (13 / 13): the load flake already on record. `FirstLayoutTests`, `ResizeStateTests`, `HeaderResizeTests`,
`ScalingHeaderHostedTests`, `PreLayoutInsetTests`, `PositionTests` and `SheetYieldTests` all passed.

## Fix direction
1. D48: merge its source and tests. Needs the user's yes (it narrows S7 to "every size change after the first layout's run-loop turn"). Merge risks are in
   `docs/design/INTEGRATION-plan.md` (D48 entry): header progress, `initialAnchorHeld`, one more end-of-turn hop per view.
2. Placement: an `.outside` verdict must not settle while a controller in the window's presentation chain `isBeingPresented`; ask for a new check when its
   `transitionCoordinator` completes (public UIKit). UIKit's drop-shadow view takes no touch until then, so no user drag should miss the proxy.
   A DEBUG counter for "in a sheet, not placed" plus strict native comparisons on the medium rows would have caught it.
3. Then correct item 99 and 14.3b, drop the 18.x branch of `testSheetMediumDisabledViewFollowsTheViewportNotTheFinger` and the expected failure of
   `testSheetMediumStartsAtTheTop`.

## Not verified
- No finger drag has run with both experiments: that Y1, Y4 and Y5 go green is expected, not shown. The lane was cancelled (the UI lock was held by
  `full27on` for another hour or more); `ITEM99-data/uilane99.sh` runs it.
- 18.0-18.4; iOS 15 / 16 (no runtime here); other sheet shapes (NavigationStack, pager, scaling header) for defect 2.
- Why SwiftUI's hit testing lags is inferred from timing (nil at +0, +20, +50 ms, answers by +100 ms, only after a double layout); the mechanism is Apple's.

## Reproduce
`docs/progress/ITEM99-data/`: `experiments.patch` (log lines + both experiments behind `-ZT99Fix1` / `-ZT99Fix2`, on 94e1f5d; never merge), `run99.sh`
(one launch, prints `ZT99` lines), `uilane99.sh` (Y1 Y4 Y5 C2 M2 under the UI lock), `tab.py` (path per row from a lane log), `launch-logs.txt`.

## Checkpoints (newest last)
- C0. Item 99 = the open half of D46 (b) (`docs/design/SHEET-parity.md` 14.3b, line 623 and 984). Same numbers with the proxy gate
  off and on, so S3 step 6 is not the cause. Known so far from DBG-s7 (2026-10-21): 18.x lays a sheet's content out at the LARGE size
  first, then at the detent size. A fix candidate exists unmerged: D48 on `claude/dreamy-gagarin-5b45a9`.
  Another session's 18.5 UI lane is running from this worktree: no source edits here.
- C1. Prior art read: D46 (DBG-s7) names the cause (large-first layout + S7 centre rule); D48 (c55cc75, FIRSTLAYOUT-s1, 2026-10-22,
  integration plan row 17) is a complete fix with 15 unit tests, green on 17.5 / 18.0-18.6 / 26.x / 27.0 on ITS tree. Never merged: it
  waits on the user's confirmation of D48. To verify on today's tree: (1) mechanism still in `applyViewport`; (2) both 18.x viewports still
  arrive in one run-loop turn; (3) whether Y1 / Y1b / Y4 / Y5 fail BECAUSE of the start offset (D48 predates those rows' merge: never run
  together); (4) what D48 must be reconciled with (header, D90, D115).
- C2. Mechanism confirmed by reading 94e1f5d: `ZTronScrollState.applyViewport` (State/ZTronScrollState.swift:771) exempts only the FIRST
  viewport from the centre rule; the second size (line ~892, "A viewport size change: the center rule") captures the intent with focus
  `effectiveSizeChangesAnchor ?? .center` at offset 0 and moves to (large - medium) / 2. `sheetKeepsOffset` (D115) is set only by a proxy
  drag, so it cannot help at presentation. No `isInFirstLayoutTurn` in this tree: D48 is absent.
- C3. Evidence from the step 6 lanes of 2026-12-15 (scratch of session 246426363369, `s3ui2/full-*.log`, 18.5):
  - no anchor, gate off (l5) and on (l6): Y1 stops at Y1a (offMax 165, native 0), Y4 at C1 (165 vs 0), Y5 at Y5a (off 165, Button 0 fires).
  - with the `.top` size-change anchor (m4 "gate on", m5 gate off): Y1a, Y4 C1, Y5a, Y5b pass. So those three reds ARE the start offset.
  - BUT Y1 and Y4 are still red with the anchor, at later assertions the first failure had hidden: Y1b (sheet top 60..69 while the content
    scrolls 231) and Y4 C2 (`.scrolls`: native keeps the sheet at 399 and scrolls 240; ours expands it to 69, content 7).
    => Y1b and Y4 C2 are NOT item 99. m4 and m5 readouts are nearly identical: checking that m4 really ran with the proxy on.
- C4. SECOND 18.x DEFECT, hidden behind item 99. Discriminator: when the proxy owns a drag, our SwiftUI pan reports nothing
  (`c.pan.ev.drag=0`, e.g. Y2c, Y3). In the full gate-on 18.5 lane (`full-l6-185on.log`):
  - large-start rows (A3 A4 B1 B2 D1 D2 E2 M3 V4 Y2 Y3 Y3c): proxy drives, numbers = native;
  - medium-start rows (A1 A2 C1 C2 C3 E1 M1 M2 S1 V1-V8, and the later drag at large in V1b / V2b / V6b): `c.pan.ev.drag` 40-57 = the OLD
    SwiftUI path, same numbers as gate off. So on 18.5 the proxy does not engage when the sheet opens at medium.
  - Same with the `.top` anchor (m4: Y1b, Y4 C2), so removing the 165 start offset alone will not turn those rows green.
  Next: do 27.0 / 17.5 gate-on lanes engage the proxy on the medium rows? Then: why not on 18.x (placement vs large-first layout?).
- C5. Controls done: gate on, 17.5 (l4) and 27.0 (l3) drive EVERY medium-start row through the proxy (swDrag 0, numbers = native);
  only 18.5 (l6) falls back. So the record in item 99 / SHEET-parity 14.3b ("Y1b, Y4 C2 red the same way" = the start offset) is wrong for
  those two: they are defect 2, "18.x: the proxy does not engage when the sheet opens at medium". Reading the placement code for the cause.
- C6. Defect 2, hypothesis from reading (to be measured): `ControlClaimRoute.check()` (Gesture/UIKit/ControlClaim.swift:409) runs ONE hop
  after the leaf appears. If the stored `.global` frame and the sheet's real place disagree at that hop (18.x only: large-first), the walk
  answers `.outside`, `settledOutside` latches (line ~415) and `note()` returns early for good: no re-check even after the sheet expands,
  which fits V1b / V6b (old path at large too). `.unresolved` / off-screen / no host would have been re-checked at the next frame report.
  Method next: scratch worktree at 94e1f5d + NSLog in note / check / update / applyViewport, `simctl launch` on a private 18.5 clone (no XCUI,
  no UI lock). Nothing in this worktree is edited but this file.
- C7. Instrumented build ready: scratch worktree `777179534631/scratchpad/wt99` (94e1f5d + `patch99.py`, log lines only), products in `dd99`,
  private clone `zt99-185` (3AD052FE, 18.5 iPhone 16 Pro). Runner `run99.sh <udid> <tag> <flags>`. Delete all four at the end.
- C8. MEASURED on 18.5 at 94e1f5d (simctl launch, gate on, medium start; `log99-m-on.txt`), all in ONE run-loop pass (L2):
  +66 ms `vp first` 402x758.3 (large) -> +87 ms `vp size` 402x420.3 (medium) -> centre rule 0 -> 169.0 = (758.3 - 420.3) / 2, no animation,
  closed on the first tick. D48's premise (same turn) still holds on today's tree. Large start: one viewport, offset 0.
  Defect 2: +97 ms CHECK: frame y 453..840, centre 646, the sheet's root view at 410..874 in the window (positions AGREE, so C6's mismatch
  guess was wrong), `isBeingPresented`, but its hitTest at the centre returns nil while the presenter's hits -> `.outside`, settledOutside
  latches, the proxy is never placed. Large start, same hop: hit = true -> `.sheet`, placed.
- C9. Controls: (a) medium + `.top` anchor: offset stays 0, CHECK still `.outside`, not placed => the two defects are INDEPENDENT; fixing
  the offset alone leaves the proxy off. (b) medium, then detent -> large at +3 s: frame report y 115..840 arrives with settledOutside = true, no
  CHECK follows => the latch is permanent until the next appearance (V1b / V6b explained). Next: timed hit-test probe (when does the sheet's
  hitTest start to answer, and which view refuses).
- C10. Defect 2 cause MEASURED (`log99-m-hit.txt` vs `log99-l-hit.txt`, 18.5). Medium start: the sheet's `_UIHostingView` has the point inside
  (`point(inside:)` true, alpha 1, interaction on) but its `hitTest` returns nil at the check, one hop later, +20 ms and +50 ms; it answers at the
  +100 ms probe (still `isBeingPresented`) and after. Large start (one layout): it answers at the check. So after the double layout SwiftUI
  18.5's hit testing lags 50-100 ms behind the geometry; the presenter's root (full window) claims the point, `SheetDetector.attribute` says
  `.outside`, and `check()` makes that final. UIKit's own `UIDropShadowView` takes no touch until the presentation ends (~500 ms), so a placement
  at the end of the transition would lose no user touch.
  Next (scratch only): apply D48's source diff + "no `.outside` settle while a presentation is running; check again at its end" and look at the launch.
- C11. Scratch build with both experiments behind launch flags compiles (branchless commits 47ddc0f, 1e6f78b in `wt99`): `-ZT99Fix1` = D48's source diff on
  today's tree (2 small conflicts: keep `initialAnchorHeld = true` after `placeInitialOffset`; keep both property blocks), `-ZT99Fix2` = an
  `.outside` verdict does not settle while a controller in the chain `isBeingPresented`; its `transitionCoordinator` completion asks for a new check.
- C12. 2 x 2 on 18.5, gate on, medium start, one launch each (offset at +5 s / proxy placed): today 169 / no; Fix1 (D48) 0 / no; Fix2 (check again at
  the end of the presentation, +0.5 s) 169 / YES; both 0 / YES. Large start with both: 0 / yes, unchanged. Two causes, two independent fixes.
  (The first five runs of this batch had the gate off by a shell-quoting slip; kept as `*-GATEOFF`: there Fix1 also gives 0 and today 169.)
  Queued: UI lane on 18.5 with both flags, gate on: SheetUITests Y1 Y4 Y5 C2 M2 (waits for the machine-wide UI lock). Meanwhile 18.6 launches.
- C13. 18.6 (private clone `zt99-186`): identical to 18.5. Today 169 / not placed (hitTest nil at +0, +20, +50 ms, answers at the +100 ms probe); both experiments
  0 / placed at +0.5 s; large start placed at once. The UI lane is queued: another session's `full27on` lane holds the lock.
- C14. Unit suite with both experiments on (18.6): green but for one known load flake, green alone. UI lane cancelled before it took the lock. Docs corrected
  (item 99, SHEET-parity 14.3b), memory updated. Scratch worktrees, simulator clones and derived data removed. Nothing committed.
  NEXT: the user's yes on D48; then port D48 (source + tests + docs), add the placement re-check with a unit test, run `uilane99.sh`'s rows and the full 18.5 gate-on lane.
