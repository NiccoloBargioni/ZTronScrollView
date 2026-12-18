# ITEM131-s1 data (2026-12-18)

Evidence of `docs/progress/ITEM131-s1.md` and `docs/design/NESTED-arbitration.md` §7. The scripts' paths point at the session's
scratchpad (`/private/tmp/claude-501/s/640982767942/scratchpad`), deleted at the end of the session: copy a script and change `S`
before reuse.

- `measure-probe.patch` (demo + a DEBUG note in `NestedScrollArbiter`, on 849c4dc; apply in a scratch worktree): `DiagProbe131.swift`
  (`DiagTrace`: the outer's x range `xr`, the page's / list's y range `yr`, the fitted page's `zr`; `DiagTouchRecorder`: the first six
  move samples of the first touch, `ts=ms:dx,dy`; `DiagNativeKVO`: native ranges from UIKit's offsets), the NestedPager native
  baseline and start page in their scratch form, the scratch rows `testM131P<deg>v<speed>` (pager topology, 200 pt toward page 1)
  and `testM131N<page>a<deg>v<speed>` (NestedPager page 0 fitted / page 1 list, 150 pt), and `ask=` (the arbiter's first decision:
  `p`/`c` = asked by the participant / container, the translation, `>I` / `>O`).
- `readouts/`:
  - `mN-27` (pager rows) + `mN2-27` (nested rows), `mN-175`, `mN-185`, `mN-265`: native, per row the mover (O pager, I page, - none),
    the readout and the samples (`m131.py`);
  - `mZ-27`: ZTron at 849c4dc (D28's 30°); `mF-185`, `mF-27`: ZTron with D120 and the probe;
  - `predict-*`: D120's owner at ZTron's decision sample (the first past 10 pt) from each native row's samples (`predict.py <OS major>`);
  - `rows-*`: the eight new rows (and the two dropped 600 pt/s ones in the 27.0 / 17.5 native lanes), native (`n`) and ZTron (`z`);
  - `g9-*`: the nine suites per OS (`summ.sh`); `flake-alone-27`: the NestedPager settle race alone ×3;
  - `unit-final`: the full unit suite per OS at d1e3f5f and the flaky suites alone.
- `scripts/`: `uilane.sh` (one lane under the machine-wide lock, on a private simulator), `unitlane.sh` (niced unit lane), the chains
  (`chain-m*`: measurement; `chain-v*`: verification; `chain-unit2`: unit; `chain-r`: the flake alone), `m131.py`, `predict.py`,
  `rows.sh`, `summ.sh`.
