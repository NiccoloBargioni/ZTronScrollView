---
name: simctl-launch-measurement-facts
description: "Measure demo behaviour (sheet detents, top, routes) without XCUI or the UI-lane lock - simctl launch with launch args, NSLog, log show - and the four traps that faked results (UIKITPAN-s5, 2026-11-17)"
metadata:
  node_type: memory
  type: project
  originSessionId: 34c1f1b4-8fac-4854-ba61-c95c1266c2b5
  modified: 2026-11-17T18:05:43.412Z
---

**The method.** It is used for P2-style rows: a pager in a medium sheet, then read the detents, the top and the route.

1. Build the demo once into its own derived data:
   `ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj -derivedDataPath <dd> ARCHS=arm64`.
2. Run `xcrun simctl install` on a private clone.
3. Run `xcrun simctl launch --terminate-running-process <udid> dev.ztron.ZTronScrollViewDemo -ZTronW1Probe <row flags>`. The probe
   presents the sheet itself and NSLogs lines prefixed `ZTRON-W1`.
4. Note the time `t0` before each launch, then read the lines back with
   `xcrun simctl spawn <udid> log show --start "$t0" --predicate 'eventMessage CONTAINS "ZTRON-W1"' --style compact`.
   Reading from `t0` keeps earlier launches' lines out.

No XCUI means accessibility stays off ([[cost-measurement-harness-facts]]) and the `ztron-ui-lane.lock` is not taken
([[shared-simulators-use-private-clones]]). Many launches fit in minutes: 16 launches for D103's P2 table. The scripts are
`w103.sh` and `w1spike.sh` in [[uikitpan-s5-gate-kit]].

**Traps that faked results:**
- A failed build (exit 65) leaves the previous products in the derived data, and the script then measured the old app. Stop at
  a non-zero build exit before installing.
- Two script instances on one simulator kill each other's launches, because `simctl launch` terminates the running copy. Make
  the script single-instance: an `mkdir` lock beside it, removed by an EXIT trap.
- Bash reads a script as it runs, so editing a running script corrupts it. Stop it first, or edit a copy.
- A probe that looks for the presented sheet only from the key window read "none" when a key overlay window existed. Search the
  key window first, then the scene's other windows (`SheetScene.presentedSheet()` in `Demo/ZTronScrollViewDemo/SheetS1Probes.swift`).

**Why:** XCUI lanes queue behind the machine-wide lock for hours, and a P2 cell needs only one log line per launch.

**How to apply:** use this method for launch-time measurements: detents, the route taken, window placement. Keep XCUI for drags
and for the gate's matrix rows.
