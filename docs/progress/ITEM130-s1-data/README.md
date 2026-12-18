# ITEM130-s1 data (2026-12-18)

Evidence of `docs/progress/ITEM130-s1.md` and `docs/design/ITEM128-slider-route.md` §8. The scripts' paths point at the session's
scratchpad (`/private/tmp/claude-501/s/412111794035/scratchpad`), deleted at the end of the session: copy a script and change `S`
before reuse.

- `measure-probe.patch` (demo only, on e7b69ed; apply in a scratch worktree): ITEM128-s1's slider event probe and trace
  (`-ZTronSliderProbe`), plus:
  - `SliderTouchProbe`: for a touch in the slider's frame, the hit view (`hs` the slider, `hi` a view inside it, `ho` another),
    the touch's x in the slider (`tx`), the thumb rect (`th`), and each own recognizer's `numberOfTouches.state` at touch-down
    (`b0n<i>=…`) and at the first move (`m1n<i>=…`), the slider's `isTracking` (`trk`); `gc<i>` / `hc<i>` name the slider's own
    and its ancestors' recognizers;
  - the scratch rows `testM130…`: tags `vT` / `vM` (60 up from the thumb / the bare track), `hM` (100 right from the track), `dV` /
    `dH` (40 right 60 up / 60 right 40 up from the thumb), `fH` (60 right 40 up on a filler), `pT` / `pM` (a 0.4 s press, then 60
    up, thumb / track), `pH` (a 0.4 s press on the track, then a swipe left, pager).
- `readouts/`:
  - `mN-*` / `mZ-*`: native and ZTron with D118, 4 OSes, the m130 rows (tag topo slider edits y ox oy, then the trace);
  - `pN-*` / `pZ-*`: the touch probe and round 2 (tag line, then the trace's probe items);
  - `dZ-27` / `dZ-175`: the route's own scratch trace (`st=`: `hB` hold began, `D<h|v>` decision, `T<0|1>` the slider took the
    touch, `Y1` drop, `I` interval, `hF<state>` hold finished, `hR` / `bR` resets, `E1` drop undone): UIKit resets a recognizer
    about 1 ms after it ends or fails;
  - `vZ-27` / `vN-27`: the first verification (the drop undone early: the track press row failed);
  - `v2Z-*` / `v2N-*`: the verification of the built route, the 18 slider rows (`UICTL wheels` lines).
- `scripts/`: `uilane.sh` (one lane under the machine-wide lock, on a private simulator), `m130.sh` / `probe.sh` (readouts),
  `chain-m.sh`, `chain-p.sh`, `chain-v.sh` (the chains above), `unitlane.sh`.
- The gate (2026-12-18 afternoon):
  - `readouts/gd-nine-*` (the nine suites, default lane, 28a527d), `readouts/g{p,f,k}-ctl-*` (`UIKitControlsUITests` in the
    `--picker`, `--forced` and `--uikit` lanes), `readouts/nestedpager-reruns.txt` (the red row alone, fix and base),
    `readouts/unit-full.txt` (the full unit suite), `readouts/coverage-017ca6b.txt` (the UIKit coverage gate, per file),
    `readouts/picker-absorb-runs.txt` (item 133's runs, fix and base);
  - `trace-callbacks.patch` (demo only, on 28a527d): every ZTron drag callback of the controls' view and its outer (`i` / `o` +
    B / W / E / D / S) and native's iOS 18+ scroll phases (`ni` / `no` + T / I / D / A / Z) in the trace, the touch probe's
    lift (`tE`); `readouts/tZ-*` / `tN-*`: the 18 slider rows with those, 27.0 and 26.5 (the coordinator's build check).
