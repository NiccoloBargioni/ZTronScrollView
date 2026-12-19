# Wheel picker fixes: merge items 131 and 132, then item 134 · handoff · 2026-12-18

Status: **not started.** Items 131 and 132 are fixed, each on its own branch. This file covers joining them. The test numbers
below come from those sessions' handoffs and were not rerun.

## Branches

| Branch | Tip | Holds |
|---|---|---|
| `claude/clever-gates-ecddbc` (merge target) | 849c4dc | D118 / D119, the slider route (items 128–130), on top of `claude/picker-s4` |
| `claude/hungry-rosalind-94fcbd` | 68116f9 | D120, item 131: a diagonal swipe on a pager goes to the view native gives it to |
| `claude/item132-diagonal-offset` | b544e9c | D121, item 132: diagonal drags scroll exactly as far as native |

Both fix branches start at 849c4dc. `claude/clever-gates-ecddbc` is checked out in
`.claude/worktrees/distracted-hofstadter-30bf67`; work there. Do not merge into `main` or push without the user's explicit yes.

## Task

1. **Merge both fix branches into `claude/clever-gates-ecddbc`.** A trial merge conflicts only in `Orchestration.md` (status
   line, items 131–134, decisions, session log): keep both sides' entries. `PanCoordinator.swift`, `UIKitControlsUITests.swift` and
   `docs/SPEC.md` merge by themselves, but both branches changed them, so read the result.
2. **Make the 60° limit one constant.** Both return 60 from iOS 27 and 90 (no limit) before:
   - `OffAxisRule.innerCone(osMajor:)` in `Sources/ZTronScrollView/Gesture/NestedScrollArbiter.swift` (D120)
   - `PanSession.offAxisCutoff(osMajor:)` in `Sources/ZTronScrollView/Gesture/PanSession.swift` (D121)

   Keep one definition, and update the other's callers, tests and doc comments. Leave `UIKitPanCones` alone: it is the UIKit
   path's own set (65° for 27.0, from a coarser sweep).
3. **Fix the 27.0 fitted-page case.** On 27.0, a drag more than 60° off a pager's axis, on a page whose content fits, moves the
   pager; natively nothing moves. Expected: the merge alone fixes it, because the arbiter still gives the pager the drag and
   D121's cutoff then fails it. That is not verified. Add a row that asserts native's result (70° on the fitted page: nothing
   moves on 27.0, the pager moves on 17.5 / 18.5 / 26.5), beside `testDiagonalSlow50OnTheFittedZoomerPages` in
   `NestedPagerUITests`. If the pager still moves, fix it here.
4. **Rerun the full gate on the merged code:**
   - the nine suites (UIKitControls, MixedTopology, NestedPager, Pager, Pan, ButtonDrag, UIKitPan, Header, ControlClaim), default
     lane, on 17.5 / 18.5 / 26.5 / 27.0
   - the new diagonal and slider rows in the `--native`, `--uikit` and `--forced` lanes
   - the full unit suite on the same four OSes
   - `scripts/check-uikit-scope.sh` and `scripts/coverage-uikit.sh --run` (item 133 can abort the second; see below)

   This takes several hours. Run one UI lane at a time, under `.git/ztron-ui-lane.lock`, on private simulator clones.

## Reds already known before the merge

- `NestedPagerUITests.testAutomaticVerticalListScrollsAndHorizontalPages`: a settle race, seen on 18.5 and 27.0.
- Item 133: `PickerAbsorbModifierTests.switchingAtRunTime…` re-runs the content body on 27.0. A sibling in `PickerDeclineTests`
  went red once. It also stops `coverage-uikit.sh --run`.
  Design (ITEM134-s0, 2026-12-19): `docs/design/ITEM133-flip-reruns.md` (most likely D43's early-process window, not a library change;
  confirm with §4, then warm the type in the test as `SheetYieldTests` does).
- `ChromeLeafTests` (under load), `AvailabilityTests` (a race) and `ContentGatePulseTests.thePulseDrops…` (27.0, 1 run in 3 alone, on
  the base too).

Any other red counts as a regression from the merge and is fixed in the same round (user rule, 2026-12-15).

## Item 134 (open, found by the item 132 session)

**A drag that never moves the content still reports drag callbacks.** On the SwiftUI path, a drag that is recognized but never
moves anything calls `willBeginDragging`, `willEndDragging` and `didEndDragging` when the finger lifts, and the phase passes
through `.interacting`. Natively the pan never begins, so there should be no callbacks. That native claim comes from reading the
code; it has not been measured.

- **When it happens:** a horizontal drag on a vertical view; since D121, also a shallow diagonal that never travels 10 pt along the
  scroll axis, and on 27.0 a drag more than 60° off a one-axis view's axis.
- **Where:** `PanCoordinator.performRelease`: `pendingBegin` leads to `beginDragging`, then `endDrag`.
- **Likely fix:** a drag that never engaged settles without callbacks, as D60's `.settle` does.
- **First step:** measure native's callbacks with ITEM130-s1's `trace-callbacks.patch`.
- **Link to step 3:** the 27.0 fitted-page drag will probably report these callbacks once nothing moves.
- It is not part of the merge task above. Its entry is item 134 in `Orchestration.md` on `claude/item132-diagonal-offset`.
- **Design (ITEM134-s0, 2026-12-19): `docs/design/ITEM134-silent-lift.md`** (proposed D122: a drag that never engages ends without drag
  callbacks or `.interacting`; §3 lists the native rows to measure first, §4 the two-file change, §5 the tests). Build it after steps 1–3.

## Read for detail

On their own branches until merged:

- `docs/progress/ITEM131-s1.md` and `docs/design/NESTED-arbitration.md` §7 (`claude/hungry-rosalind-94fcbd`)
- `docs/progress/ITEM132-s1.md` and `docs/design/ITEM132-diagonal-drags.md` (`claude/item132-diagonal-offset`)
- `docs/progress/ITEM130-s1.md`: the gate to compare with (`claude/clever-gates-ecddbc`)

Still waiting for the user, separate from this: whether the wheel picker probe becomes on by default (S3, `docs/progress/PICKER-s4.md`
on `claude/picker-s4`).
