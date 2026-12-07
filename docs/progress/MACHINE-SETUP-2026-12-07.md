# MACHINE-SETUP handoff · 2026-12-07 · Fable 5.1 (first session on the new Mac, 14:00–18:30 CET)
Status: partial — see "What is left".
Changed:
- `.claude/settings.json`: `ZS_DEST` = `platform=iOS Simulator,name=iPhone 17 Pro,OS=26.4.1` (this Mac's 26.x device; see Destinations).
- `CLAUDE.md`: the Simulators line describes this Mac.
- `Orchestration.md`: Environment (this Mac), Last updated, session-log row. `docs/progress/STATE.md`: Current line.
  `docs/progress/MACHINE-MOVE-2026-12-07.md` §2: pointer here.
- On `claude/header-first-use` (worktree `.claude/worktrees/header-first-use`): the review of 07b9775 and f2dea10 and this
  Mac's runs of the hosted suites, written into `docs/progress/M8b-d100-followups.md` (its Next 1).
Decisions: none on the product.
- Process: **D3 holds on Xcode 26.4.1**, the first build with an Xcode 26.x ever (MACHINE-MOVE §2 said nobody had tried
  it): `scripts/build.sh` on `main` 6698a7c is clean (no error or warning in the filtered log), and `AvailabilityTests`
  20/20 on iOS 26.4.1, so `ZTronCapability.gestureInputKinds.isInBuildSDK` is false on this toolchain and
  `isAvailable(.gestureInputKinds)` is false even on a 26.4 runtime, as designed.

## This Mac
- macOS 26 (Darwin 25.5.0), Xcode 26.4.1 (17E202), Swift 6.3.1, 8 cores / **8 GB**: one booted simulator and one
  `xcodebuild` at a time; no parallel lanes. `jq`, `xcodegen`, `caffeinate` present; no `gh`, no tuist.
- Runtimes: **iOS 18.2** (22C150) and **iOS 26.4** (26.4.1, 23E254a) only. No 17.5, 18.5, 26.5 or 27.0: the lanes every
  handoff names ("27.0 and 17.5") cannot run here. No 15/16 either (the iOS 15.0 simulator needs macOS ≤ 14): this is not
  the planned M1 lane (memory `m1-mac-ios15-16-lane`).
- Devices (stock, not clones): iPhone 16 Pro `062C4764-78A9-4DE0-9ABC-8FE6E36451B5` (18.2), iPhone 17 Pro
  `7F0462D2-BD18-4C28-BABC-BC49ED5D9C2B` (26.4.1); also iPhone 16 / 16 Plus / 16 Pro Max / SE 3 (18.2) and iPhone 17 /
  17 Pro Max / 17e / Air (26.4.1). One session ran here, so no `ztron-ui-lane.lock` and no clones were needed.
- Destinations: xcodebuild reports the 26.4 runtime's devices as `OS:26.4.1`. `OS=26.4` matches nothing ("Unable to find a
  device matching the provided destination specifier"; the error's list shows the full version). Use `OS=26.4.1`, or
  `id=<udid>`. `OS=18.2` works as is.
- Every package-scheme `xcodebuild` (`-list`, build, test) logs "IDERunDestination: Supported platforms for the buildables
  in the current scheme is empty" once. Harmless: the build and the test runs worked.
- Toolchain nit (Swift 6.3.1, test target): `IndicatorMathTests`, the `#expect` macro expansion warns "result of call to
  'close' is unused" (one line, test-side). Not fixed here.
- Timings here (cold): library build 2 min; `AvailabilityTests` incl. the test target build 1 min.
- Git identity on this Mac is the user's (`NickTheFreak97`). The notes archive (`archive/notes-2026-12-07`) is on `origin`,
  not checked out here (`git worktree add ../ztron-notes archive/notes-2026-12-07` when needed).
