# FIRSTLAYOUT-s2 handoff · 2026-11-08 · Opus 5.5 · max
Status: done. The 17.5 sheet's collapsed scaling header (SHEET-s5's follow-up outside D87) is fixed in the library (D90), on branch
`claude/practical-maxwell-f7f562` (SHEET-s5 merged in at 7b6717e and 9c32495). Not pushed, not merged.

Root cause: on iOS 17.5 a `.sheet` delivers its content's first viewport as **72 × 0** (zero height), before the real one
(393 × 409.7 medium, 393 × 739.3 large, each with a 34 pt bottom safe area). `applyViewport` sends a viewport with a zero dimension
down its pre-layout branch, which stored the new metrics. Since the scaling header's resting height resolves without a viewport
(`.fixed`), that branch recorded `adjustedContentInset.top` = 240 but left the offset at 0. At the first real layout the start-edge
rule then compared offset 0 with the recorded start edge −240, found the content "not at the start edge" and kept 0. o′ = 240 is
past the 176 pt band, so the header opened collapsed (offset 0, height 64; rest is −240). 18.5 and 27.0 deliver the real size first
(18.5: 402 × 758.3, large-first per D48; 27.0: the selected detent, 402 × 426.0 medium or 402 × 768.3 large). There the inset changes
at the first layout, and the rule places −240. The same hole affected every inset input recorded before the first layout: a
`contentInset` set before the view appears, the header's `onAppear` before the first viewport, and a safe area seen at a zero-height
first viewport. All of these left the content at 0 instead of −`adjustedContentInset.top`.

Evidence:
- The DEBUG event log of the 17.5 H1–H6 runs, with the fix: `vp pre-layout 0.0x0.0->72.0x0.0 insets [0,0,0,0]->[240,0,0,0]
  (0,0)->(0,-240)`, then `vp first 72.0x0.0->393.0x409.7 insets [240,0,0,0]->[240,0,34,0]`.
- 18.5 and 27.0 log `vp first 0.0x0.0->402.0x…` instead.
- The state tests of `PreLayoutInsetTests` fail on the pre-D90 tree, with every first-layout scenario at 0 (Tests, below).

Changed:
- `Sources/ZTronScrollView/State/ZTronScrollState.swift`: in `applyViewport`'s pre-layout branch, the recorded inset change now keeps the
  start edge (`ResizeMath.startEdge`, written unanimated as the first layout does). New DEBUG event `vp pre-layout`.
- `Sources/ZTronScrollView/Render/ResizeMath.swift`: `startEdge(offset:scale:old:new:)`. An axis at the start edge follows; any other
  offset is kept, with no clamp, because nothing has been laid out yet.
- `Tests/ZTronScrollViewTests/PreLayoutInsetTests.swift`: 6 tests on both OS paths. They cover the measured 17.5 sequence, every
  first-layout order (zero viewport, `onAppear`, content first), a `contentInset` before layout, a safe area at zero height, an
  explicit offset kept, and the pure rule.
- `Demo/ZTronScrollViewDemoUITests/SheetParityUITests.swift`: strict H5 (medium) and H6 (large). Our header opens at rest (offset −240,
  `hdr` 240); both skip on native.
- `Demo/ZTronScrollViewDemo/SheetScreen.swift`, `SheetS1Probes.swift`: DEBUG `-ZTronSheetEvents`. The readout carries the library's event
  log (`ev0` = before the first probe reset, `ev` = now; capacity 400 from the Present tap).

Decisions: D90. An inset recorded before the first layout keeps the start edge (S7's first-layout rule, applied where the inset is
recorded). Why there and not at the first layout: the pre-layout branch is the only place that knows the offset and the insets it
was placed against. The rule is start-edge only (no clamp, no `.sizeChanges` anchor), because nothing has been laid out or drawn.
D48's `continueFirstLayout` (unmerged) touches the neighbouring branch only and composes with this.
S4: the fix writes the offset only. H1–H4 report `c.content.body=0` from the probe reset through the gesture; H5 and H6 count 1, the
content's first build, because they take no reset after the presentation. S7: the resize path is untouched.

Open:
- Ours without the proxy still differs from native in sheets where the drag belongs to the sheet: H1 and H3 stretch the header on 17.5
  and 27.0 (native dismisses or moves the sheet), and H3 and H4 share the drag on 18.5 (D46). Those are D87's rows, and the proxy fixes them
  (table below). Not a first-layout issue.
- `didChangeAdjustedContentInset` is still not sent for an inset recorded before the first layout, and the first layout does not resend
  it (unchanged by D90, pre-existing). Check against UIKit if a client needs it.
- iOS 15/16 not run (no runtime on this Mac). The pre-layout branch is OS-independent state code, covered on both OS paths by the unit
  suite.

Next:
1. Merge with D87's S2 work (`claude/silly-poitras-7287e7` line), or into main on its own. Only the two library files and the new test
   file touch code; the demo changes ride on SHEET-s5's files.
2. When D48 merges, re-run H1–H6 with `ZS_SP_ANCHOR=0` on 18.x: the medium sheet should open at rest without the anchor.
3. Optional: assert `didChangeAdjustedContentInset` parity before the first layout (Open 2).

Tests:
- Unit, full suite (`scripts/test.sh` on private `simctl create` devices, before the 17.5-sequence test was added):
  - 17.5: 828/828 in 74 suites.
  - 27.0: 827/828 at host load ~800. The red was `ChromeLeafTests.aScriptedScrollAndZoomRunNoContentBodyAndOneLeafBodyPerFrame`
    (preferred path, 63 leaf bodies for 20 frames). Re-run alone with `PreLayoutInsetTests` it passed 19/19. The test sets no inset
    (`.never`), so D90's branch does nothing there.
- New and touched suites (PreLayoutInset, HeaderFit, HeaderInsetConsumer, HeaderState, HeaderResize, ScalingHeaderHosted, ResizeMath,
  ResizeState, DefaultScrollAnchor, Position): 95/95 on 17.5.
- `PreLayoutInsetTests` with the 17.5-sequence test: 6/6 on 17.5 and on 27.0.
- Pre-fix check: the five state tests of `PreLayoutInsetTests` (the pure-rule test needs `startEdge`) on a `git archive` of 2674033
  (before D90) on 17.5. Four fail on both paths, with 24 issues: offset 0 and the header collapsed, a `contentInset` and a safe area left
  at 0. `anOffsetSetBeforeTheFirstLayoutIsKept` passes, as it must, because the rule leaves an explicit offset alone.
- Demo UI, `SheetRowsUITests` H1–H6, one lane at a time behind `ztron-ui-lane.lock`, `ZS_SP_ANCHOR` default (1). Each OS ran ours with
  `-ZTronSheetEvents`, then proxy, then native: 17.5 6/6 + 6/6 + 4/4, 18.5 6/6 + 6/6 + 4/4, 27.0 6/6 + 6/6 + 4/4. Cells as
  `scripts/sheet-parity-table.py`; `=` means as native within max(15 pt, 10 %); H2 and H4 are compared by movement, because our header
  shifts the absolute offsets.

| case | native 17.5 | proxy 17.5 (S5 → now) | ours 17.5 (S5 → now) | proxy 18.5 | ours 18.5 | proxy 27.0 | ours 27.0 |
|---|---|---|---|---|---|---|---|
| H1 | D | C 0..−240 → **=** | C 0..−240 → C −340..−240 (stretch) | = | = | = | C −344..−240 (stretch) |
| H2 | C 0..237 | = (from 0) → C −240..0 (240 moved, =) | = (from 0) → C −240..0 (=) | C −240..0 (=) | C −240..−9 (231, =) | C −240..0 (=) | C −240..0 (=) |
| H3 | S 69..148 l | C 0..−240 → **=** | C 0..−240 → C −352..−240 (stretch) | = | S 72..152 l + C −319..−240 | = | C −353..−240 (stretch) |
| H4 | C 900..760 | C 660..520 (=) | C 660..520 (=) | C 660..520 (=) | S 72..212 l (D46) | C 660..520 (=) | C 660..520 (=) |
| H5/H6 at rest | – | −240 / 240 | −240 / 240 | −240 / 240 | −240 / 240 | −240 / 240 | −240 / 240 |

Native on 18.5 and 27.0 matches the 17.5 column within the tolerance: H1 D, H2 C 0..240, H3 S 72..152 / 62..142 l, H4 C 900..760.
The 18.5 and 27.0 cells compare with their own OS's native row.

Data: the SHEETP lines are in `docs/progress/FIRSTLAYOUT-s2-sheetp.txt`, and the lane script is in the session's scratchpad (`lane.sh`, which
took the lock per config, recorded an owner file, released in a trap, and treated the lock as stale after 4 h).
Usage: not read this session.
