# UIKITPAN-s6 handoff · 2026-12-15 → 2026-12-16 23:30 · Opus 5.5 (side session of local_f8af3d20…; D87 S3 steps 6–8)
Status: partial. S3 steps 6 and 7 are done with their fix rounds. Step 8 (the refresh bridge) is built, confirmed, reviewed and has had
its fix round (workflow wf_a6023601-3e3 finished 2026-12-17; no workflow or lane is running). ONE regression step 8 caused is still open,
so step 8 is NOT done: M12 (below). [2026-12-17, ITEM99-s1: M12 is closed by the merge of item 99 into this branch, see SHEET-parity
§14.3d Step 8 and `docs/progress/ITEM99-s1.md` K13; resume step 2 needs only a confirmation run.] Branch `claude/uikitpan-u3-u5-dcb75f`, worktree `.claude/worktrees/uikitpan-u3-u5-dcb75f`.
Nothing is pushed. Main stays at df708fb: the user has not approved a fast-forward.
Design and plan: `docs/design/SHEET-parity.md` §14 (steps §14.2, open rows §14.3, step notes §14.3a–§14.3d).

## Resume after a reset (do this first)
1. Nothing is running: no workflow, lane, private simulator or lock of this line (all cleaned 2026-12-17). Check anyway:
   `pgrep -fl "xcodebuild test"` (kill only processes under this worktree or `scratchpad/s8` / `s9`), `xcrun simctl list devices` (delete
   only this line's private simulators), and leave `/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock` alone unless you
   created it (the item-99 session, `claude/item99-sheet-start`, also takes it).
2. Close step 8's last regression, M12 (rule 1): 17.5 `RefreshRetractTests.aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent`
   fails in the whole 17.5 unit run (3 / 3 at HEAD; passed at 0b8d8dc) and in a 13-suite Sheet* group (5 / 5 → 1 issue after 8765ef1).
   Cause: test isolation. `SheetProxyBindingTests` calls `ZTronRenderCounters.reset()` while this test awaits, and step 8's async binding
   tests widened the interleaving; it passes alone. Fix direction: a per-test event log (task-local, like `SheetProxyGate.testOverride`), or
   a `.serialized` parent suite for the counter-reading suites. Proof: the whole 17.5 and 27.0 unit suites pass, 3 runs each.
3. Then record the user's decision "keep `ZTronCapability.sheetTouchMark` public" (2026-12-16) in SHEET-parity §14.3c and `Orchestration.md`,
   update `Orchestration.md`'s top line, and go to step 9 (nesting, `SheetNestLink.swift`; UI G1–G8 for nn, zz, nz and zn on 17.5, 18.5, 27.0).

## User rules for this line (all still in force)
- Every regression a step causes (it passed before and fails after, or it matched native before and doesn't after; gate on or off;
  any OS) is fixed in that step's fix round, whatever its severity label (user, 2026-12-15).
- A changed UI oracle asserts the native measurement: SwiftUI's own `ScrollView` / `.refreshable` in the same sheet.
- No "known limits". Never trade one native behaviour for another. Per-frame cost must be ≤ native.
- Coverage of `Gesture/UIKit/` stays at 100 % per file.
- Never push. Never merge into main without the user's explicit yes. Only one demo UI lane may run machine-wide (the lock above).
  Use private simulators.
- D100 runs stay paused. Next free D-number: D117 (D113 and D114 are on the d100 branches, D115 is here, D116 is on `claude/item99-sheet-start`).

## Done (commits since afc0f41)
- Step 6 close (b4c9577):
  - `syncSkipped` clears only after an applied write.
  - The ControlClaim join is asserted.
  - D115 is recorded in SPEC S7 and §14.3b. D115: a resize that a sheet drag causes keeps our offset, as a `UIScrollView` does.
- Step 6 regression: b113cb1 fixes an oracle in a regression row on 18.x gate on. The disabled view is top-anchored there,
  because the D46 (b) transient started it at 165.
- b0e8a51: item 99 is recorded as open; 18.x gate-on parity is not done.
- Step 6 leftovers (572a2f7): D115 is in Orchestration, and the kept offset clears at the next touch (a claim's sequence too), with a test.
- Step 7, the mark:
  - 94e1f5d: `SheetTouchMark.swift`, iOS 18 `UIGestureRecognizerRepresentable`. The proxy's pan needs a mark from its own viewport,
    so a drag that starts on an overlay is left alone.
  - 0c1f9a6: the mark source is latched per view, and the O rows assert `sp.made` / `mk.made` / `mark`.
  - 0b8d8dc: §14.3c.
  - Result: O1–O6, A1, B1, C1 and C4 equal native on 27.0; on 18.5 O1–O5 equal, O6 depends on the placement race (sp.made=0: the sheet
    dismisses where native stays; same at 0b8d8dc; D46 (b) / item 99).
- Step 7 fix round 2:
  - 62fcb9a, M3a / M3b: a touch is known by its time and window position. A second finger on the viewport scrolls, as native does.
    An overlay-only touch is still refused. Unit tests only, because XCUI cannot hold one finger and touch with a second.
  - 79ebc87, c0186a9, 5193f5f, 98c2b93: the proxy never goes into a hosting view. When the tip's responder parent is not a view,
    the proxy goes one level up. UIKit's "Adding 'SheetProxyView' as a subview of UIHostingController.view is not supported"
    warning went from 112 to 0 in the gate-on sheet lanes on 27.0, 18.5 and 17.5.
- Step 8, the refresh bridge (9dd38a4, docs cd71ad8 §14.3d):
  - `SheetRefreshHost.swift` installs a clear `UIRefreshControl` while a top refresher needs it.
  - On a pull: `valueChanged` → hop → `begin(.top, runAction: true)`, which fires at the lift.
  - Our refreshing state ends the control. The hold is read, never written.
  - Bug found and fixed: `closePushGate` restored an inset it had not written, and that wiped the control's 60 pt.
  - M7 was decided by measurement: no core change. The R1 / R2 trigger and the pull offset equal native within 2 pt on 27.0, 17.5 and 18.5.

## Step 8 Build results (the Confirm stage re-checks them)
- Unit tests (whole `ZTronScrollViewTests`):
  - 27.0: 1162 / 1162.
  - 17.5: 1162, with one known `RefreshRetractTests` flake under host load; it passes alone, 21 / 21.
- UI, gate on, 224 sheet / control / refresh tests per lane:
  - 27.0: 3 failed (the wheels).
  - 18.5: 6 failed (Y1, Y4, Y5 and the wheels).
  - 17.5: 0 failed.
  - 27.0 `RefreshUITests` gate off: 14 / 14.
- The 32 failures in the 16:14 full 27.0 run were "Critical process xctest crashed": another project's xctest crashed on this Mac.
  All of them passed on the re-run; they were not regressions.
- Coverage, 27.0 unit + UI union: 100 % lines, regions and functions for SheetProxyBinding, Core, Placement, View, SheetRefreshHost,
  SheetRefreshBridge, SheetSceneWalk and SheetTouchMark. On 17.5 SheetTouchMark is at 45.8 %, because it is 18-only.

## Open
- Step 8: M12 (resume step 2). Confirm found no other regression: 27.0 full gate on 375 / 54 / 4 (the 4th an external xctest crash, passes alone),
  18.5 full gate on 375 / 39 / 6 (known), 17.5 gate on 7 classes 220 / 5 / 0, 27.0 gate off 7 classes 220 / 22 / 3 (wheels). R rows equal native
  within 2 pt except 18.5 R1 (placement race). After the fix round only the sheet/control classes were re-run (no full 375 lane, no gate-off full lane).
- 17.5 O1 / O4 gate on: ours scrolls where native moves the sheet (no mark on ≤ 17, open row M3; `isLive` stays off on ≤ 17 until it is settled).
- New open rows: M3c (multi-touch variants), M11 (`mirroredHold` unused; a custom hold shifts the proxy top). §14.3d.
- 18.5: the proxy is never placed in some medium sheets (`sp.made=0`): R1 gate on dismisses where native stays, and the O6 readout
  was the same. It is the same at 0b8d8dc, so step 8 did not cause it.
  - Cause: the walk at appearance returns `.outside` while the sheet is still presenting, and the view settles outside.
  - Owner: the D46 (b) / item 99 step. An `.outside` verdict must not settle during a presentation transition.
- Item 99, the 18.x D46 (b) start offset (165–169 against native 0): 18.5 Y1, Y4 and Y5 fail, gate on and off.
  Another session is working on it on `claude/item99-sheet-start` (D116).
- The wheel-Picker rows (3) fail on 27.0 and 18.5, gate on and off. Pre-existing; they fail on main too.
- A2 after a flick-dismiss: our content offset is sometimes 18–102 where native is 0, gate on and off. Not caused by S3. No owner yet.
- Coverage: `coverage-uikit.sh --run` still exits 1 on untouched files: PickerProbeRoute 0 %, ControlClaim 99.4 %, UIKitPanRecognizer 98.2 %.
- Open rows from §14.3: M1, M2, M3 (the mark on ≤ 17; `isLive` on ≤ 17 waits for it), M4, M5, M6, M8 (M1-Mac lane), M9, M9b and M10.
- Waiting on the user: step 0's SPEC S2 / S12 / S14 and `CLAUDE.md` wording; item 98 (the extension flag); fast-forwarding main;
  §12 Q5 (15 / 16 unverified) at merge time; whether `sheetKeepsOffset` (D115) stays, or an app-level `defaultScrollAnchor` replaces it.
- Environment: `ZS_DEST` in `.claude/settings.json` names an iPhone 17 Pro on 26.4.1, which this Mac lacks. Lanes use private
  simulators instead; the user should fix the setting.

## Decisions (this session)
- D115 (3d0d315, recorded b4c9577 / 572a2f7): a resize a sheet drag causes keeps our offset. Sheets with a placed proxy only; rotation keeps S7.
- User, 2026-12-15: regressions go in the step's fix round, and oracles are native. Memory `feedback-regressions-in-fix-round.md`.
- User, 2026-12-16: keep `ZTronCapability.sheetTouchMark` public. Not yet written into §14.3c or Orchestration; do that after step 8.
- Placement rule: the proxy's host is never a hosting view. It goes to the responder parent's superview level (98c2b93).

## Next (in order)
1. Close M12 (resume step 2 above).
2. Record the "keep public" decision. Update `Orchestration.md` with step 8's result.
3. Step 9, nesting: `SheetNestLink.swift`, placement M5, zn M6, then the G rows.

## Tests
Scripts: `scripts/test.sh`, `scripts/test-demo-ui.sh`, `scripts/sheet-proxy-ui.sh`, `scripts/coverage-uikit.sh`, `scripts/sheet-parity-table.py`.
Gate on: `ZS_EXTRA_ARGS="-ZTronSheetProxy on"` and the same in `TEST_RUNNER_ZS_EXTRA_ARGS`.
Scratch logs: `/private/tmp/claude-501/s/246426363369/scratchpad/` (`s3ui`, `s3ui2`, `s7`, `s8`, `s9`). They may not survive a reboot.

## Step 8 fix round (2026-12-17)
- Code (b039561): the control is seeded with a refresh begun before it existed; `RefreshCoordinator.begin(_:runAction:decidedElsewhere:)` so only the
  bridge's begin fires at the lift (accessibility begins are as before step 8); a deferred decided begin that is dropped (`end`, `cancelAll`, a removed
  edge) reports `onRefreshingChanged(edge, false)` so the control lets go; stale comments fixed. Tests: RefreshLiftTests (2 new), SheetProxyBindingTests (1 new).
- Docs: SHEET-parity §14.3c (O6 on 18.5 corrected), §14.3d (B: warning claim limited to 27.0; M3a claim narrowed; new "§14.3d Step 8": fixes, M3c / M11 / M12 open rows,
  coverage, lanes). Line 51 above corrected.
- Open rows: M3c (multi-touch variants a / b / c, no code fix: a stamp-side ignore of unmarked touches is the direction), M11 (`mirroredHold` is tests-only;
  custom `holdOffset` / `indicatorHeight` shifts the proxy's top bound), M12 (17.5 RefreshRetractTests under the interleaved unit run: global event log),
  18.5 R1 + O6 (placement race, D46 (b) / item 99), 17.5 O1 / O4 (M3).
- Lanes: 27.0 gate on 224 / 22 skipped / 3 failed (wheels); 18.5 gate on 224 / 8 / 6 (Y1, Y4, Y5, wheels); 17.5 gate on 224 / 8 / 0; RefreshUITests 14 / 14 on 27.0 and 17.5.
