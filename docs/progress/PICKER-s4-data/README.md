# PICKER-s4 data (2026-12-17)

Evidence and tools of `docs/progress/PICKER-s4.md`. Paths inside the scripts point at the session's scratchpad
(`/private/tmp/claude-501/s/817649778206/scratchpad/p4`), deleted at the end of the session: copy a script and change `S` / `D` before reuse.

- `r0/v2-<os>.txt`: R0's final hosted run (`PickerGateCauseTests`, `TEST_RUNNER_ZS_DIAG=1`), one `R0 os=… path=… test=… stage=… row=… date=…`
  line per stage. `row` is UIKit's selected row (2 = the drag's, 0 = the bound row), `date` the `DatePicker`'s. The handoff's triggers and
  non-triggers come from the `plain*` tests (`plainDisabled`, `plainEnvOnly` = `.tint`, `plainContentRerun`, `plainHitTesting`) and
  `zContentMovesAlone`; `plainSpin` / `zSpinCloseThenOpen` show "first update on 18.5+, every update on 17.5".
- `r0/r0-27.txt`, `r0/m1-27.txt`: earlier 27.0 runs in fresh processes where the hits flip did select the bound row (`zHitsOnly` row 0 in
  4 of 6 stages); `v2-27.txt` is a run where it did not: the 27.0 trigger is intermittent.
- `r0/x-185.txt`, `r0/x-27.txt`: the scratch probe (not in the repo) that measured the mask and the shield (`xPlainLevers-mask` / `-shield`),
  with the `xClosedMoving`, `xHitsOnly` and `xFinger` probes of the same session.
- `scripts/uilane.sh`: one demo UI lane under the machine-wide lock (`.git/ztron-ui-lane.lock`, owner line `session PICKER-s4`), on a
  private clone; `summ.sh <lane log>`: per-test summary of a lane from its full xcodebuild log.
- `scripts/chain-*.sh`: the stage chains (E0 / E1, S0, G, S1, S2, the attribution lanes), each with its flags and suites; `unitlane.sh`: a unit run.
- `lanes.txt`: every lane's commit, flags and result.
- `dbgfl/`: the debugger's attribution kit for the 26.5 feedback-loop guard (DBG-s9): `warn.py` / `warn2.py` group UIKit's
  "Object receiving repeated … invalidations" lines by object and owner, `targeted-args.txt` the suite list that reproduces the pile-up
  (base suites `SheetProxyPlacementTests` + `SheetProxyBindingTests`). It needs a temporary probe build; see the handoff's Decisions.
