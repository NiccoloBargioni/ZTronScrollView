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
  measured (N1 15°: 75° off the list's axis); 27.0 from 30.2° above the axis (N1) and not at 29.9° (P): a 60° cone;
- the fitted page never moves natively: the pager takes every angle its own cone holds, slow and fast (to 70° on 17.5 / 18.5 /
  26.5; to 60° on 27.0, where nothing moves at 70°);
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
  gains four diagonal rows (its native lane runs only those); `UIKitControlsUITests` gains four pager diagonal rows.
- Docs: SPEC S12 amendment (off-axis swipes), `docs/design/NESTED-arbitration.md` §7, `docs/design/UIKIT-pan.md` (the container's
  45°), Orchestration (D120, item 131), this handoff and its data folder.

## Decisions
- D120: see Orchestration. The rule is UIKit's own mechanism, not a fitted angle: predicted from each row's samples it names
  native's mover on every measured row but the fitted page at 70° on 27.0 (D121's cutoff), and the asserted rows sit away from
  the race's edges (45°, the cone's, 600 pt/s).
- The cone is the same native fact as D121's `PanSession.offAxisCutoff` (ITEM132-s1, lone views): the two should share one
  constant when the branches meet.
- The ask's timing is unchanged (ZTron's recognition at 10 pt along the drag; D121 keeps it too).
- A drag both pans' cones refuse (from 27, more than 60° off the pager's axis on a fitted page) still gets an owner (the pager),
  which D121's cutoff then fails where that branch is merged.

## Open
- On 27.0 a fitted page under a drag more than 60° off the pager's axis: natively nothing moves (both cones refuse), here the pager
  follows it; D121's cutoff (ITEM132-s1's branch) fails it once both branches meet.
- Exactly 45° at 150 pt/s and drags at 600 pt/s near 34–40° are races in XCUI's sample grid (natively and here); not asserted.
- Not measured: the mirror (a horizontal carousel in a vertical ZTron outer) natively (ITEM132-s1's `hnested` row agrees), a
  ZTronPages pager (its own arbiter, 30°), 15 / 16, a real device's samples (the race's edges move with them).
- Observation, not this item: after a slow drag held 0.2 s ZTron's pager reads 354–359 at the readout where native reads 377–386
  (XCUI's hold is event-free: native flings, ZTron rests, D49); the rows assert ox > 100.
- Cost kit not run (D100 paused); the rule runs once per touch sequence (two environment reads at the decision).

## Tests
Commits: 7bda3a6 … d1e3f5f (the rule, its fix rounds), 4cdec56 / 15d6202 / 686311d (rows), docs. Readouts in
`docs/progress/ITEM131-s1-data/readouts/`.
- **Native measurement** (mN-27 P rows, mN2-27 nested rows, mN-175, mN-185, mN-265; 71 rows each but 27.0's split): every row's
  mover and touch samples. `predict.py` (D120 at ZTron's decision sample, the first past 10 pt) equals native on 27.0 68 / 70
  (the two misses: the fitted page at 70°, nobody natively: D121's cutoff), 17.5 70 / 70, 18.5 70 / 70, 26.5 70 / 70.
- **ZTron before** (849c4dc, mZ-27): the page from 34° slow and medium (item 131), the zoomer on the fitted page from 34°.
- **ZTron after** (the probe sweep with D120): 18.5 (mF-185) 68 / 70 equal to native, both misses at exactly 45° slow (a sub-point
  race); 27.0 (mF-27) 68 / 70, both misses the fitted page at 70° (native: nothing moves; here the pager follows; D121's
  cutoff). Before D120 (mZ-27) 50 / 70.
- **The new rows** (final: four in `UIKitControlsUITests`, four in `NestedPagerUITests`): native 4 / 4 OSes (vN-*: every kept row
  passes; native's per-OS outcome: the fast 25° scrolls below 27, pages from 27); ZTron 4 / 4 OSes (vZ-27, vZ-175 and the nine
  suites' lanes). Two 600 pt/s rows were dropped as races (40°: native 27.0 paged in a 330 pt drag, scrolled in a 200 pt one;
  34°: ZTron 18.5 scrolled once in six runs while its full sweep equals native there).
- **The nine suites** (UIKitControls, MixedTopology, NestedPager, Pager, Pan, ButtonDrag, UIKitPan, Header, ControlClaim; default
  lane) against ITEM130-s1's gate (28a527d: 27.0 110 / 1 / 17, 17.5 125 / 0 / 3, 18.5 124 / 1 / 3, 26.5 111 / 0 / 17, the reds
  `NestedPagerUITests.testAutomaticVerticalListScrollsAndHorizontalPages`'s settle race): 27.0 119 / 1 / 17 (that same red;
  alone ×3 at 15d6202: 3 / 3, list 144 as at the base), 17.5 134 / 0 / 3, 18.5 133 / 1 / 3 (the dropped 34° / 600 pt/s row),
  26.5 119 / 0 / 17 (686311d, the final rows). No regression.
- **Full unit suite** (1292 tests, d1e3f5f; the later commits change UI rows only): 17.5 1292 / 1292, 26.5 1292 / 1292, 18.5
  1291 (item 133's `PickerAbsorbModifierTests`, 7 / 7 alone), 27.0 1289 (`ChromeLeafTests`' load flake and `AvailabilityTests`'
  OS-path scope race, both known; 3 / 3 alone). 0 feedback-loop warnings. At 4cdec56 the suite found the step's one regression,
  `UIKitPanDeclineTests` (its rig relied on the 30° rule), fixed in 0c01d14.
- **Touched suites** (NestedArbitration, UIKitPanPath, UIKitPanDecline: 60 tests) green on 27.0 at d1e3f5f.
