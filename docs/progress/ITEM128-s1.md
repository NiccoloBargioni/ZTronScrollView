# ITEM128-s1 handoff · 2026-12-17 · Opus 5.5 · max (side session of the PICKER-s4 coordinator)
Status: partial. Item 128 is diagnosed on 4 OSes, and a demo-only spike of a scoped UIKit route reproduces native on all four. The
library fix is **not built**: it needs a UIKit recognizer on 17+ by default, which SPEC S2 / CLAUDE.md forbid until the user accepts
the evaluated design (`docs/design/ITEM128-slider-route.md` §6: options A / B / C). The rows keep their strict `XCTExpectFailure`.
Branch `claude/clever-gates-ecddbc` = `claude/picker-s4` (08ab393, fast-forwarded) plus this session's docs commit. No library or
test change; nothing pushed or merged.

## Changed
- `docs/design/ITEM128-slider-route.md` (new): the measured mechanism per OS, why no pure-SwiftUI fix exists, the spike, the
  proposed route (D118 if accepted), options, open questions.
- `docs/progress/ITEM128-s1-data/` (new): `lanes.txt` (17 lanes), `readouts/` (per row, per lane), `spike-and-trace.patch` (demo only:
  the drag trace, the native pager's KVO sampler, `Probes/SliderSpike.swift`), `scripts/` (lane, summary, readout and chain scripts).
- `Orchestration.md`: status line, item 128 narrowed, new item 129, session log row.

## Results
- Native per OS: 17.5 / 18.5 the pager rubber-bands (x −97 / −99, read by UIKit KVO) and the slider is never touched; 26.5 / 27.0 the
  slider follows (71) and the pager never moves.
- ZTron today: below 26 the `UISlider` gets the touch at touch-down (no delayed content touches). Its tracking then stops SwiftUI's
  hosting-view recognizer: 17.5 delivers one sample to each pan and then cancels, 18.5 delivers none. Slider 76, no page drag.
  From 26 the pager's pan moves the page at its first sample, and the content gate's `.disabled` cancels the slider before the
  slider's own pan begins: slider 0, page −99.
- Not involved: item 47's claim, D60's pan, the D88 / D117 probe (on or off, the same).
- Spike (`-ZTronSliderSpike`):
  - Below 26 it holds the slider's touch back and discards it at 4 pt when the drag is mostly horizontal; SwiftUI's pan then begins
    and is not stopped. x −97 / −99 with the slider untouched: native.
  - From 26 the pager declines the sequence: slider ≥ 40, page 0: native.
  - Both rows' strict expected failures unexpectedly pass on 4 OSes. The other pager rows are unchanged.

## Decisions
- None taken. D118 stays free for the user's answer on the route (A: on by default, scoped to horizontally scrolling views;
  B: opt-in; C: decide with S3).

## Open
- **The user's decision** (design §6). If A or C: build per design §5 (pure core plus shell in `Gesture/UIKit/`, D117's per-window
  install, the 26+ decline in `PanCoordinator` beside the picker decline), drop the item 128 `XCTExpectFailure` in
  `UIKitControlsUITests.slider`, and run the gates the task asked for (rows on 4 OSes × default / `--picker` / `--forced` /
  `--uikit`, the nine suites against the base on the same clones, the full unit suite on 4 OSes, `coverage-uikit.sh --run`, scope).
- Item 129 (new): 27.0 `Slider.onEditingChanged` flips at every value change inside a ZTron view; 26.5 adds an end before the begin.
- Design §7: SDK linkage (an SDK older than 26 on a 26 runtime), vertical drags that start on a slider below 26, `Toggle` in a pager.

## Next
1. Ask the user design §6 (sent to the coordinator by this session).
2. On A or C: build, then run the gates above.
3. Item 129: diagnose with the same trace (the patch applies on 08ab393).

## Tests
- No unit or UI test changed. Lanes: `docs/progress/ITEM128-s1-data/lanes.txt` (one demo UI lane at a time, under the lock, on private
  clones i128-175 / -185 / -265 / -27, all deleted at the end).
- One harness error: sp-185 failed before any test ran, with "Failed to create a bundle instance"; the rerun sp2-185 was clean.

## Scratch and cleanup
- Done at the end of the session: the four clones and their CoreSimulator logs, the session's xcodebuild temp logs, the scratch
  worktree `wt-diag` and the scratchpad. The lock was released after every lane by `uilane.sh`'s trap.

Usage: not measured.
