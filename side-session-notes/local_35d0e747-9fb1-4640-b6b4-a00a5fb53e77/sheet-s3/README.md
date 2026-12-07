# SHEET-s3 notes (session "18.x: content-wins pan inside bottom sheets", 2026-10-22)

Deliverable: branch `claude/sweet-payne-efd027` (not pushed), handoff `docs/progress/SHEET-s3.md`, decision D47, `docs/design/SHEET-spike.md` section 8.
Result in one line: `PanGestureMode.adaptive` (DBG-s5's exclusive pan) is selected from iOS 18, for views with a vertical axis, so a ZTronScrollView in a sheet keeps the drag on 18.x like on 17.5/26/27.0; cost = a vertical ZTron list in a native horizontal `TabView` pager no longer turns the page (tab 1 -> 0); `isPresented` cannot detect a sheet (0 at a NavigationView root inside it).

## Lane scripts used (scratchpad copies; they hard-code the scratchpad path SP at the top, adjust it)
- `lane-v7.sh <label> <base-udid> <dd-name> <preferred|forced|uikit|forced+uikit> [UITests class[/test]]...` env `PAN=` (-> ZS_PAN_MODE + ZS_DEMO_PANMODE), `WT=<tree>`, `ITERS=n`, `KEEP=1`:
  private device per lane (clone x3 with 40 s pauses, else `simctl create` a fresh device of the base's type/runtime: `devinfo.py`), pre-boot + bootstatus, watchdog on the xcodebuild PROCESS (not the run-filtered.sh wrapper: killing the wrapper orphans xcodebuild and a second run then fights for the same device), device deleted on exit, START/DONE lines in results.txt.
- `queue7.sh <queue-file> [max=3] [stagger=170]`: starts lanes from a file, never more than `max` `lane-v7.sh` processes, 170 s between starts.
- `unit-v2.sh <label> <base-udid> <dd-name> [xcodebuild args]`: unit suite on a private device.
- `status.sh`: one line per running lane (log, tests done, failures).

## Lessons (also in memory `swiftui-gesture-priority-facts`)
- `simctl clone` fails ("Device was allocated but was stuck in creation state") about every second call at host load > 300: retry, then create fresh. A fresh device can fail ProofUITests.testNoClockTicksAtRest (none did in the 10 final lanes).
- A lane can idle 8+ minutes between build end and the first "Test Case" line under load; a log-mtime watchdog needs >= 15 min with no test line, >= 20 min mid-run. A hang right after `PruneExplicitPrecompiledModules` happened on ~1 of 3 starts when two lanes started within minutes of each other.
- XCUITest cannot pop a NavigationView with an edge swipe, even for a native ScrollView screen (back-swipe exposure of the exclusive pan stays unmeasured).
- `xcodebuild` on 17.5 sometimes loses the app: crash in `XCTAutomationSupport runtime_issue_os_log_fault_callback` (strcmp NULL) after "log quarantined due to high logging volume": re-run the test alone before blaming a change.
- Pre-existing reds, with control lanes on the unchanged base: `PanUITests.testControlsUsable` (17.5, 18.5, 18.6; DBG-s2 fix `e8c5674` on `claude/determined-lederberg-7907ea` cherry-picks cleanly, 31 lines), `ContentOverlayUITests.testBannerAndTintFollowTheContentRect` (18.5 preferred), `TargetsUITests.testNativeAndZTronTargetVelocityUnits` (18.0: SwiftUI reports native velocity 0).
