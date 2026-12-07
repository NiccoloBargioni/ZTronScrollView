# MACHINE-SETUP handoff · 2026-12-07 · Fable 5.1 (first session on the new Mac, 14:00–18:30 CET)
Status: partial — the environment is verified (`main` fully green here: unit 822/822), M8b-d100-followups Next 1 is done and
every work-line head builds on Xcode 26.4.1; the rest of the queue in
`MACHINE-MOVE-2026-12-07.md` §3 is untouched (section "What is left").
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

## Results on `main` (6698a7c → 4bff281, docs only)
- `scripts/build.sh`: clean (2 min cold).
- `scripts/test.sh -only-testing:ZTronScrollViewTests/AvailabilityTests` on iOS 26.4.1: 20/20 (the unit target compiles under
  Swift 6.3.1; one toolchain warning, above).
- `scripts/test-demo-ui.sh "platform=iOS Simulator,name=iPhone 17 Pro,OS=26.4.1" -only-testing:ZTronScrollViewDemoUITests/ObservationUITests`:
  3/3 (the demo project builds on this toolchain; its UI test target prints about 1200 XCUITest main-actor isolation
  warnings under the 26.4 SDK, noise on every demo lane here).
- Host: `scripts/test-physics.sh` 119/119, `scripts/test-arbitration.sh` 39/39.
- **Full unit suite** (`scripts/test.sh`, the one full run of this session, as the toolchain's baseline): **822 tests in 73 suites
  passed** in 262 s on iOS 26.4.1, 0 Observation feedback-loop warnings (the same 822 the State table records at PICKER-s2 on
  the old Mac). Run at 15:20 with nothing else on the host.
- Not run (user rule: full suites at a bare minimum): the full demo UI suite. Its reds would need classifying against the
  known lists, which exist for 27.0 / 17.5 / 18.5 / 26.5, not for 26.4.1 or 18.2.

## `claude/header-first-use` (worktree `.claude/worktrees/header-first-use`, commits 47b2c65 and 7a5f716, **not pushed**)
- M8b-d100-followups Next 1 done: the review of 07b9775 (item 64) and f2dea10 (item 65), no blocking defect; the seven
  hosted suites (the handoff's six + HeaderFittingScrollHostedTests, which inherits item 65's judge) 88/88 on iOS 26.4.1
  and on 18.2; `SeamLabUITests.testAppear` green on 26.4.1. Details and findings: that branch's `M8b-d100-followups.md`.
- Swift 6.3.1 rejected two test files that Swift 6.4 accepted (`HeaderFadeMathTests.swift:305` type-check timeout on an
  array literal inside `#expect`; `ContentAnimationTickTests.swift:148` a closure capturing a property shadowed later by
  `let probe = probe`); fixed test-side in 47b2c65. Expect the same class of break on other branches (the sweep below).
- The 27.0 / 17.5 lanes the handoff asked for do not exist on this Mac: still owed.

## Disk
The data volume was at **100 % (815 MB free)** when the demo built; this session's `Packages/*/.build` (341 MB) were
deleted, leaving 1.1 GB. Candidates the user may free: `~/Library/Developer/CoreSimulator/Devices` (13 GB),
`~/Library/Developer/Xcode/DerivedData/ModuleCache.noindex` (1.4 GB) and the other DerivedData folders (this session's:
`ztronscrollview-*`, `header-first-use-*`, `ZTronScrollViewDemo-*`). A full unit or demo UI run needs a few GB of headroom.
At 18:15 the volume had 2.3 GB free with nothing of the user's deleted by this session; the fold's scratch derived data
(281 MB, in the session scratchpad) was removed after its runs. At 18:30 the volume had **444 MB free**: the simulators'
device folders grew with the day's boots (`~/Library/Developer/CoreSimulator/Devices/`: the 26.4.1 iPhone 17 Pro 4.5 GB, the
18.2 iPhone 16 Pro 2.0 GB, another session's iPhone 17 4.1 GB; DerivedData is 2.8 GB in all, 1.4 of it the module cache).
Nothing of the user's was deleted. Freeing them is the user's call: `xcrun simctl erase <udid>` on a shut-down device wipes
its data, which these tests never need; the next boot takes a little longer.

## What is left (the queue of `MACHINE-MOVE-2026-12-07.md` §3, unchanged except as noted)
1. Push `claude/header-first-use` (two commits) and `main` (this session's docs) when the user wants them on `origin`.
2. M8b line (§3.1): step 1 (the 27.0 forced lane of the HT6 fold) needs a 27.0 simulator; steps 2–3 (the lost d100 tracks:
   item 69 first, then d100-seams, item 70, item 68) are builder sessions with measurements; the fix batch (items 49–52,
   46, 48, 42, 43, 45, 15 (c), 35) needs 17.5 and full lanes. None was started here.
3. UIKITPAN (§3.2): D103's gate is 11 h of UI lanes on 17.5 / 18.5 / 26.5 / 27.0; not possible here.
4. M8-2…7 (§3.3) waits for the user's decision; wave 3 (§3.4) is integration with full-suite verification.
5. On this Mac first: free disk, then decide which lanes 18.2 / 26.4.1 stand in for (the handoffs' numbers are per OS;
   a 26.4.1 run is neither 26.5 nor 27.0).

## D3 sweep of the other work-line heads (Xcode 26.4.1, library + unit target + AvailabilityTests on iOS 26.4.1)
Run 15:02 CET, one detached worktree checked out head by head, `scripts/test.sh -only-testing:ZTronScrollViewTests/AvailabilityTests`
with one scratchpad derived data (about 1 min per head after the first). 10 of 12 heads pass; 2 do not compile:

| Branch | Tip | Result |
|---|---|---|
| `claude/uikitpan-u3-u5-dcb75f` | 175a409 | 20/20 |
| `claude/m8-2-7-chrome-763730` | a5761e5 | 20/20 |
| `claude/m8b-fold-ht6` | 9dae514 | **test target does not compile** (see below) |
| `claude/practical-maxwell-f7f562` | 68e0822 | 20/20 |
| `claude/distracted-hofstadter-30bf67` | 59ea02c | **test target does not compile**: `RefreshDelayTests.swift:240` uses `Duration.milliseconds` / `Task.sleep(for:)` (iOS 16+) without a guard (iOS 15 minimum; Swift 6.4 let it through) |
| `claude/dbg-refresh-reversal` | 4f33cdc | 19/19 |
| `claude/unruffled-hopper-8214fb` | fd1b079 | 19/19 |
| `claude/wonderful-clarke-c88ce4` | 7ee65a1 | 19/19 |
| `claude/unruffled-tesla-e0c4b5` | cf693ae | 19/19 |
| `claude/dreamy-gagarin-5b45a9` | c55cc75 | 19/19 |
| `claude/laughing-archimedes-87d9f9` | 18d6e6d | 19/19 |
| `claude/m9-a1-lazy-layout-315971` | bf6f816 | 20/20 |

(19 or 20: the suite's size on that branch.) Every head prints the 3–9 warnings main's 9110936 and the toolchain nits
explain. The two failures are test-side and were fixed in this session, on their branches (worktrees under
`.claude/worktrees/`, **not pushed**):
- `claude/m8b-fold-ht6` 7dac338: the same two fixes as header-first-use 47b2c65 (`HeaderFadeMathTests.swift:305` typed
  array, `ContentAnimationTickTests.swift:148` `self.probe`); AvailabilityTests + HeaderFadeMathTests +
  ContentAnimationTickTests on 26.4.1: 33 tests in 3 suites passed. Evening (18:15–18:30): HT6's six targeted hosted suites
  (ScrollTo, LayoutHost, Proxy, TargetPresentation, FirstUseWarm, InteractionGate; the fold handoff's 54-test set) **54 / 54 on
  26.4.1** (76 s) and **54 / 54 on 18.2** (89 s), the 27.0 / 17.5 count. The fold's 27.0 forced demo UI lane (queue step 1) still needs a 27.0 simulator.
- `claude/distracted-hofstadter-30bf67` (REFDELAY-s1) 1592675: the iOS 16 `Duration` row of `RefreshDelayTests.swift:240` inside
  `if #available(iOS 16, *)` (the library's initializer is iOS 16+), plus the same two fixes; AvailabilityTests + RefreshDelayTests +
  HeaderFadeMathTests + ContentAnimationTickTests on 26.4.1: 50 tests in 4 suites passed (193 s).
- Trap met on the way (this Mac's Bash tool runs **zsh**): an unquoted `$var` holding several `-only-testing:` flags is one
  word in zsh, so xcodebuild got one unmatched filter, ran **0 tests** and still printed `** TEST SUCCEEDED **`. Spell the
  flags inline, or check the `Test run with N tests` line, never the verdict alone.
- So every branch of the sweep now compiles on Xcode 26.4.1. Two heads keep the old test files on purpose (checked 2026-12-07
  evening): `claude/cool-stonebraker-0015c9` (9cf8553) is the base that queue step 1 fast-forwards to the fold, and
  `claude/m8b-integ-6` (d41c843, the same commit as the three empty `d100-*` tracks) is the base `claude/header-first-use`
  sits on. A commit on either base would break that fast-forward, and the descendant that gets built already carries the
  fix (fold 7dac338, header-first-use 47b2c65). A session that builds one of those bases here, or `claude/d76-cost6-engine`
  (8dbc5a7) or a reference branch (90f87bf, 1965a41, bd6d30b), starts its working branch with `git cherry-pick 7dac338`
  (the two test files only; `git merge-tree` says it applies cleanly to all six). 47b2c65 also carries docs and conflicts there.

Tests: listed above per branch; the full suites were not run (user rule).
Usage: not measured.
