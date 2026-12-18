# ITEM132-s1 data (2026-12-18)

Evidence of `docs/progress/ITEM132-s1.md` and `docs/design/ITEM132-diagonal-drags.md`. The scripts' paths point at the session's
scratchpad (`/private/tmp/claude-501/s/856592541423/scratchpad`), deleted at the end of the session: copy a script and change `S`
before reuse. Simulators were private clones `i132-<os>` (UI lanes) and `i132-u<os>` (unit lanes) of iPhone 15 Pro (17.5),
16 Pro (18.5), 17 Pro (26.5) and 18 Pro (27.0), deleted at the end.

- `measure-rows.patch` (on 849c4dc; apply in a scratch worktree): the demo topologies (`hplain`, `hnested`, `vnested`, `both`, as
  committed in 37099d2) plus the scratch rows `testM132…` in `UIKitControlsUITests`: a drag from an element's centre by (dx, dy)
  at XCUI's `.slow` velocity (or 600 / 2500 pt/s), held 0.3 s before the lift, read 0.8 s later (`UICTL m132 tag=… y= x= ox= oy=`).
  Tags: `V*` vertical (`plain`, from `Filler 1`), `H*` / `G*` horizontal (`hplain`, `Cell 0.4`), `N*` the nested topology's outer,
  `P*` the pager's page 0, `C*` the carousel in a vertical view (`hnested`, `Cell 0.2`), `VN*` the vertical inner (`vnested`,
  `Cell 0.2`), `B*` two axes (`both`, `Cell 0.6`), `W*` vertical at 60°–80° off-axis; suffix `m` 600 pt/s, `f` 2500 pt/s (held:
  they fling natively, not used), `V9flick` 2500 pt/s lifted at speed.
- `readouts/`:
  - `mN-*` / `mZ-*`: round 1, native and ZTron before D121, 4 OSes; `round1-table.txt` the same as one table (`scripts/table.py`);
  - `m2N-*`: round 2 natively (the cutoff, the vertical inner, two axes at 600 pt/s, the flick);
  - `vZ-27` and `table-27.txt`: ZTron with D121 (37099d2's rule) on 27.0 against every m132 row, the `testDiagonal…` rows and the
    mostly vertical slider rows (`UICTL diagonal` / `UICTL wheels` lines);
  - the gate (see the handoff's Tests): `gd-*` (the nine suites, default lane), `gn-27` / `gn-175` / `gk-175` / `gf-27` (the diagonal and mostly
    vertical slider rows natively on 27.0 and 17.5, in `--uikit` on 17.5 and `--forced` on 27.0), `unit-*` (the full unit suite), `flaky-*` (two 27.0 unit
    suites alone at the fix and at the base).
- `scripts/`: `uilane*.sh` (one UI lane under the machine-wide lock; `uilane3.sh` takes the lock with `getlock.py`'s 2 ms poll and
  the chain pauses 60 s after each lane, so it alternates with another session's back-to-back chain), `unitlane.sh`, the chains,
  `m132.sh` / `table.py` / `summ.sh` (readouts).
