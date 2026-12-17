# ITEM128-s1 data (2026-12-17)

Evidence of `docs/progress/ITEM128-s1.md` and `docs/design/ITEM128-slider-route.md`. The scripts' paths point at the session's
scratchpad (`/private/tmp/claude-501/s/412111794035/scratchpad`), deleted at the end of the session: copy a script and change
`S` / `D` before reuse.

- `spike-and-trace.patch`: demo-only changes on 08ab393 (apply with `git apply` in a scratch worktree, never on a lane's worktree
  while it runs). The drag trace in `UIKitControlsScreen` (`PagerTrace`: the slider's `onEditingChanged` as `s+` / `s-`, its first
  value change `sv`, the pager's `willBeginDragging` `oB` / `willBeginDecelerating` `oD`, the inner's `iB`, the pager's x range `xr`;
  the `Info` line also prints `gd` = `gate.disabled` evaluations and `ev` = the `pan.ev` counters down.drag.dragEnd.up.cancel.declined
  of all coordinators) and `Probes/SliderSpike.swift`, the spike route, installed only with `-ZTronSliderSpike` in the ZTron pager.
- `readouts/<lane>.txt`: each row's `UICTL info` / `UICTL wheels` lines and its result, per lane (`lanes.txt`).
- `scripts/`: `uilane.sh` (one lane under the machine-wide lock, on a private clone), `summ.sh` (per-test summary), `uictl.sh` (the
  readouts), `chain-diag.sh` (native and default, 4 OSes), `chain-spike.sh` (the spike, 4 OSes).
