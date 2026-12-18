# Item 132 · Diagonal drags scrolled 2–4 pt more than native (design, ITEM132-s1, 2026-12-18)

Status: **built (D121)**. From the item 132 coordinator ("Bring open item 132 of `Orchestration.md` to native parity …
make the drag's offset equal native's without changing when or to whom a drag is given"). §1 is the item, §2 native's
measurements on 17.5 / 18.5 / 26.5 / 27.0, §3 ZTron before, §4 the rule as built (SPEC S6 amendment 2026-12-18, D121), §5 the
UIKit pan's path, §6 what does not change, §7 what stays open. Evidence: `docs/progress/ITEM132-s1-data/` (readouts, the
measurement patch, the lane scripts). Handoff: `docs/progress/ITEM132-s1.md`.

## 1. The item

ITEM130-s1 found that a slow drag of 60 pt right and 40 pt up on the fillers of a vertical view scrolled 30 natively and 34 in
ZTron on all four OSes, and 40 right / 60 up from a slider below 26 scrolled 50 against 52; pure vertical drags matched (50). The
cause it suspected: ZTron's pan recognizes after 10 pt along the drag (`DragGesture(minimumDistance: 10)`) and
`PanSession.baseline` credited the recognition sample beyond 10 pt **along the drag** (`t₀ · min(1, 10/|t₀|)`), while UIKit's
starts on the axis.

## 2. Native, measured

Harness: `UIKitControlsUITests` scratch rows `testM132…` (patch `ITEM132-s1-data/measure-rows.patch`) on
`-ZTronControlsWheels -ZTronControlsTopology <topo>`, native (`--native`, offsets read from UIKit: `NativeScrollProbe`) and ZTron
(default lane). A drag from an element's centre (`Filler 1`, or `Cell c.r` of the new `ColumnsContent`) by (dx, dy) points at
XCUI's `.slow` velocity (or 600 pt/s), held 0.3 s before the lift so nothing flings; the offset is read 0.8 s later. Topologies
(the demo gained `hplain`, `hnested`, `vnested` and `both`):

- `plain`: one vertical view; `hplain`: one horizontal view;
- `nested`: a vertical view 520 pt tall in a vertical outer (the `Filler 1` anchor lies below the inner's viewport, so these rows
  measure the outer: `oy`); `vnested`: a vertical inner 300 pt tall in a vertical outer (`y` the inner, `oy` the outer);
- `pager`: page 0 (vertical) of a horizontal paging view; `hnested`: a horizontal carousel 300 pt tall in a vertical outer;
- `both`: one two-axis view.

### 2.1 Round 1 (lanes mN-* / mZ-*): identical on 17.5, 18.5, 26.5 and 27.0 but one cell

| row | topo | drag (dx, dy) | native | ZTron before (17.5 / 18.5 / 26.5 / 27.0) |
|---|---|---|---|---|
| V90 | plain | 0, −60 | y 50 | 50 |
| V56 | plain | 40, −60 | y 50 | 52 |
| V45 | plain | 50, −50 | y 40 | 43 |
| V34 | plain | 60, −40 | y 30 | 34 / 35 / 34 / 34 |
| V34m | plain, 600 pt/s | 60, −40 | y 30 | 34 / 35 / 34 / 34 |
| V18 | plain | 60, −20 | y 10; **27.0: 0** | 17 |
| V9 | plain | 60, −10 | y 0 | 9 |
| H0 | hplain | −60, 0 | x 50 | 50 |
| H34 | hplain | −60, −40 | x 50 | 52 |
| H56 | hplain | −40, −60 | x 30 | 35 / 34 / 35 / 35 |
| H72 | hplain | −20, −60 | x 10; **27.0: 0** | 17 |
| N56 / N34 | nested (outer) | 40, −60 / 60, −40 | oy 50 / 30 | 52 / 34–35 |
| P56 | pager | 40, −60 | page 0 y 50 | 52 |
| P34 | pager | 60, −40 | the pager takes it (page 0 y 0) | page 0 y 34–35 (open item 131) |
| C34 | hnested | −60, −40 | carousel x 50 | 52 |
| C56 | hnested | −40, −60 | the outer takes it (oy 50, carousel 0) | the carousel, x 34–35 (item 131's family) |
| B45 | both | −50, −50 | x 40, y 40 | 43, 43 |
| B34 | both | −60, −40 | x 50, y 32 | 52, 34–35 |
| B18 | both | −60, −20 | x 50, y 17 | 50, 17 |
| B9 | both | −60, −10 | x 50, y 8 | 50, 9 |

Rows at 2500 pt/s held 0.3 s (V34f, V56f, V18f, H34f, H56f, C34f, B34f, B18f) fling natively after the hold, as D49 records
for XCUI's event-free pauses: their resting offsets measure the fling, not the drag, and are not used.

### 2.2 Round 2 (lanes m2N-*): the off-axis cutoff, a vertical inner, two axes at 600 pt/s, a flick

Native, slow, held (lanes m2N-*). "off" is the angle off the view's axis; one-axis rows scroll `axis travel − 10` when they scroll.

| row | topo | drag (dx, dy) | off | 27.0 | 26.5 | 17.5 | 18.5 |
|---|---|---|---|---|---|---|---|
| W60 | plain | 69.3, −40 | 60° | y 30 | 30 | 30 | 30 |
| W62 | plain | 75.2, −40 | 62° | 0 | 30 | 30 | 30 |
| W65 / W65m (600 pt/s) | plain | 85.8, −40 | 65° | 0 / 0 | 30 / 30 | 30 / 30 | 30 / 30 |
| W67 | plain | 94.2, −40 | 67° | 0 | 30 | 30 | 30 |
| W70 | plain | 109.9, −40 | 70° | 0 | 30 | 30 | 30 |
| W75 | plain | 112, −30 | 75° | 0 | 20 | 20 | 20 |
| W80 | plain | 170.1, −30 | 80° | 0 | 20 | 20 | 20 |
| G60 | hplain | −40, −69.3 | 60° | **0** | x 30 | x 30 | x 30 |
| G62 … G70 | hplain | −40, −75.2 … −109.9 | 62°–70° | 0 | x 30 | x 30 | x 30 |
| VN34 / VN56 / VN18 | vnested (inner) | 60, −40 / 40, −60 / 60, −20 | 56° / 34° / 72° | y 30 / 50 / 0 (oy 0) | y 30 / 50 / 10 | y 30 / 50 / 10 | y 30 / 50 / 10 |
| V9flick | plain, 2500 pt/s, lifted at speed | 60, −10 | 80.5° | 0 | 0 | 0 | 0 |
| B18m / B34m | both, 600 pt/s | −60, −20 / −60, −40 | | fling after the hold | | | |

27.0's boundary: a vertical view scrolled at 60° and failed at 62°, a horizontal one failed at 60° and scrolled at 56° (round 1):
60° itself splits (the decision sample's angle varies by a degree or so with XCUI's sampling), so the cutoff is 60°.

### 2.3 What decides, natively

- **One axis.** A `UIScrollView` that scrolls along one axis begins its pan when the finger's travel **along that axis** reaches
  10 pt; from then on the content lags the finger by exactly 10 pt along it, whatever the angle (V56, V45, V34, H34, H56: the
  axis travel minus 10). A drag whose axis travel never reaches 10 pt never scrolls (V9).
- **Two axes.** A two-axis `UIScrollView` begins when **either** axis reaches 10 pt; at that sample each axis has left behind its
  travel up to 10 pt (B9: x reached 10 with y at about 2: x 50, y 8; B45: both together: 40 / 40; B34: y about 8: 50 / 32). This
  is UIPanGestureRecognizer's own per-axis translation (U1 Q5: "the displacement minus the hysteresis on each axis"), with the
  begin counting only the axes the view scrolls.
- **The cutoff.** On 27.0 a one-axis view fails a drag more than about 60° off its axis (nothing scrolls), as U1's N sweep found
  for a native list in a native page (27.0: 20° above horizontal nothing, 30° the list). 17.5 / 18.5 / 26.5 scroll at every angle
  measured, to 80° (axis travel − 10 there too).
- **Nesting.** Who takes a diagonal in a nested pair is UIKit's race (the first pan to begin wins: P34, C56), which ZTron's nested
  arbiter does not follow (open item 131, ITEM131-s1). The distance a view scrolls once it takes a drag follows the rules above
  (N34 / N56 for an outer, P56 and C34 for an inner).

## 3. ZTron before

`PanSession.beginDrag` built the baseline from the recognition sample `t₀` scaled to 10 pt along the drag, so the content moved
`|t₀| − 10` along `t₀` at recognition and followed the translation after: a diagonal lost 10 pt along the drag, split between the
axes (8.3 / 5.5 for 60 / 40), instead of 10 pt along a one-axis view's axis. V34: 40 − 5.5 = 34.5. V18 (60 / 20): 20 − 3.2 = 17,
where native scrolls 10 (0 on 27.0). V9: 10 − 1.6 = 8–9, where native never scrolls. Two axes: B45 43 / 43 against 40 / 40.

## 4. The rule as built (D121; SPEC S6 amendment 2026-12-18)

`PanSession` (pure):
- A drag that becomes this view's (recognition, an owner decision, a revival) starts **waiting**: `.beginDragging` and
  `.setOffset(presentation)` as before; the content does not move.
- `start(t, hysteresis: 10, lock:, cutoff:, env:)` on each sample of a waiting drag, `t` the finger's travel since the touch-down:
  `.wait` until the travel along an axis the content can move on (enabled, the lock's side, scrollable or bouncing) reaches 10;
  then `.engage(absorbed: clamp(t, −10, 10) per axis)`, or `.fail` on a one-axis view whose drag is more than `cutoff` off the axis
  at that sample.
- Engaged: the baseline absorbs `absorbed` (`baseline(presentation:absorbing:)`, the inverse rubber band as before), and the content
  follows `baseline − t`, never accumulated. Failed: it never moves for the rest of the drag.
- A lift that finds the drag waiting or failed releases from where the content is with zero velocity (`zeroVelocity`): no fling,
  as natively the pan never began; the lift's own translation never engages it (UIKit's pan does not begin on a lift; found by
  the review, fixed in 957065c). The release still runs (paging snaps, a caught bounce settles) with the drag callbacks at the
  lift, as for a drag that moves nothing today (a horizontal drag on a vertical view: open item 134). A refresher reads such a
  lift as cancelled (`zeroVelocity`), so a pull it holds past its trigger would not fire there; unreachable in practice (a pull past
  the trigger fires at its own lift), and natively no drag ended.
- `rebase` (a pinch's remaining finger) engages the drag at once, absorbing the live translation (unchanged).
- Hysteresis 0 (tests): engaged at the recognition, absorbing the whole sample (unchanged).

`PanEnvironment.offAxisCutoff` = `PanSession.offAxisCutoff(osMajor:)`, set by `PanCoordinator.peekEnvironment()`: 60° from 27
(later OSes take 27.0's until a newer runtime is swept), none (90°) below 27 (17.5 / 18.5 / 26.5 scroll at every angle measured;
15 / 16 unmeasured, as 17.5).

No per-frame work: a few comparisons per drag sample while waiting, one `atan2` at the engagement of a one-axis view.

## 5. The UIKit pan's path (D60)

UIKit's `translation(in:)` already lags per axis from UIKit's own begin, which counts **both** axes (the opt-in recognizer is a
plain `UIPanGestureRecognizer`). F1 credited it whole. That equals a `UIScrollView` wherever UIKit's begin is the rule's begin: on
a two-axis view, and on a one-axis view for drags within 45° of its axis (its axis reaches 10 first). On a one-axis view whose
cone accepts drags further off the axis (N from 26: 85° on 26.x, 65° on 27.0), UIKit began on the cross axis with less than 10 pt
of travel along the view's axis, so the content lagged less than 10 pt there (a 10° drag of 100 pt in N on 26.x: 15.6 instead of
7.4).

The session now reads the finger's displacement (`direction`, UIKitPanCore's location minus the observer's touch-down) by the same
`start` rule, with no cutoff (the cones decided), and absorbs in UIKit's translation only what UIKit did not: `absorbed − (d − t)`.
Where UIKit's begin is the rule's, that is zero (F1 unchanged). The gap `d − t` is kept from the latest sample that carried both,
so the lift (UIKit's `.ended` carries no displacement) lands where the last sample did. Without a displacement the path moves by
its whole translation, as before. The sheet proxy's offsets are its `UIScrollView`'s own: unchanged.

## 6. What does not change

- When ZTron's pan recognizes (`DragGesture(minimumDistance: 10)`), the nested owner ask's moment, start and translation (S12),
  `decided` / `revive`, the slider route (D118 / D119), the pickers' decline (D84 / D88 / D117), the control claim, the UIKit pan's
  cones and `shouldBegin`: they all read the same start as before.
- `.beginDragging` at the recognition; `willBeginDragging` and the content gate still wait for the first real movement, which is
  now the engagement.
- Pure vertical and horizontal drags, and rebase after a pinch.

## 7. Left out, and open

- **Who takes a diagonal in a nested pair** (P34, C56) is item 131's (ITEM131-s1, the race between the two pans).
- **Drag callbacks of a drag that never moves**: willBeginDragging / willEndDragging / didEndDragging fire at the lift (as before
  for a horizontal drag on a vertical view); natively the pan never began and none fire. Not measured here; a new open item.
- Fast drags: XCUI's held fast drags fling natively (D49), so their drag offsets were not measured; the rule absorbs the travel of
  the sample where the pan begins, as UIKit does, at any speed (unit-tested). 15 / 16: no runtime.
