# ITEM131-s1 handoff · 2026-12-18 · Opus 5.5 · max (side session, from the ITEM128 coordinator)
Status: done for item 131 (D120, the nested arbiter's rule 1 follows UIKit's race between the two pans), gated on 17.5 / 18.5 /
26.5 / 27.0. Branch `claude/hungry-rosalind-94fcbd` = `claude/clever-gates-ecddbc` (849c4dc) + the D120 commits and the gate
record. Not pushed, not merged.

The coordinator's task: "Bring open item 131 to native parity".

## What was measured (design `docs/design/NESTED-arbitration.md` §7)
Scratch rows `testM131…` with a touch recorder (the first six move samples of every drag) and the outer / page offset ranges
(`docs/progress/ITEM131-s1-data/measure-probe.patch`, on 849c4dc): straight drags 15–70° above the pager's axis toward the next
page at 150 / 600 / 2500 pt/s, in `UIKitControlsUITests`' pager topology (P) and on `NestedPagerUITests`' screen (N1: the list
page; N0: a fitted page, natively a two-axis `ScrollView` with `.basedOnSize` bounces, i.e. a `UIScrollView` zoomer at its
minimum scale), native on 17.5 / 18.5 / 26.5 / 27.0 and ZTron at 849c4dc on 27.0:
- slow (≈ 2 pt per 16.7 ms sample): the pager to 40°, the page from 45°, every OS, every topology with a page that scrolls;
- medium (≈ 8.5 pt): the pager to 34°, the page from 40° (40°'s second sample crosses both pans' 10 pt: a tie, the page's);
- fast (≈ 38 pt first sample): a tie from 15°: the page's when its cone holds the drag: 17.5 / 18.5 / 26.5 every tie
  measured (N1 15°: 75° off the list's axis), 27.0 from 34° (30° = 60.1° off the list's axis went to the pager);
- the fitted page never moves natively: the pager takes every angle, slow and fast (17.5 / 18.5 / …);
- ZTron at 849c4dc (D28's 30° rule): the page from 34° slow / medium (item 131), the zoomer (rubber band) on N0 from 34°.

## Changed
- `Sources/ZTronScrollView/Gesture/NestedScrollArbiter.swift`: `OffAxisRule` (rule 1's tolerance per decision: 90 when the inner
  cannot move across the outer's axis; `90 − innerCone` once the ask's translation is 10 pt across; else 45° with 45° itself
  off-axis; `innerCone(osMajor:)` 60 from 27, 90 before; a two-axis inner 90); `prepare` reads the asking or resolved
  participant (`resolvedParticipant(at:)`, the reference's own resolution) and whether the heading is the finger's translation.
- `Sources/ZTronScrollView/Gesture/PanCoordinator.swift`: `sequenceAsksWithTranslation` (latched at touch-down and at the sheet
  proxy's begin), `canMoveForArbitration(along:)` (D60's `AxisInput.canMove` plus scrolling enabled, plus the `.automatic`
  bounce of a declared axis on a view that cannot zoom), `axisInput(_:_:)` shared with `uikitPanInput`, D60's nested container
  at 45°.
- Tests: `NestedArbitrationTests` (slow / fast / cone / fitted / mirror / same axis / two-axis / UIKit heading / resolution /
  short list / predicate / table; the zoomed-outer row updated), `UIKitPanPathTests` (the container's 45°), `UIKitPanDeclineTests`
  (the rig's inner is a list; a fitted zoomer's steep swipe is the pager's at once).
- Demo: `NestedPagerScreen` gains the native baseline (`-ZTronNativeScroll`) and `-ZTronNestedStartPage`; `NestedPagerUITests`
  gains four diagonal rows (its native lane runs only those); `UIKitControlsUITests` gains six pager diagonal rows.
- Docs: SPEC S12 amendment (off-axis swipes), `docs/design/NESTED-arbitration.md` §7, `docs/design/UIKIT-pan.md` (the container's
  45°), Orchestration (D120, item 131), this handoff and its data folder.

## Decisions
- D120: see Orchestration. The rule is UIKit's own mechanism, not a fitted angle: it equals native on every measured row when
  predicted from the row's samples, and the asserted rows sit away from the race's edges (45° and the cone's).
- The cone is the same native fact as D121's `PanSession.offAxisCutoff` (ITEM132-s1, lone views): the two should share one
  constant when the branches meet.
- The ask's timing is unchanged (ZTron's recognition at 10 pt along the drag; D121 keeps it too).
- A drag both pans' cones refuse (from 27, more than 60° off the pager's axis on a fitted page) still gets an owner (the pager),
  which D121's cutoff then fails where that branch is merged.

## Open
- Not measured: the mirror (a horizontal carousel in a vertical ZTron outer) natively, a ZTronPages pager (its own arbiter, 30°),
  15 / 16, a real device's samples (the race's edges move with them).
- Cost kit not run (D100 paused); the rule runs once per touch sequence (two environment reads at the decision).

## Tests
TBD
