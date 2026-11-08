# REFDELAY-s1 handoff · 2026-11-08 · Opus 5.5

**Status:** done: unit, hosted, demo UI and coverage green. The device feel on 15/16 is open. Branch `claude/distracted-hofstadter-30bf67`, based on `claude/cool-stonebraker-0015c9` @ ce73fa1. Main is
not merged in. Merge `claude/cool-stonebraker-0015c9` (never main) when M8b-s8 commits more.

**Decisions:**
- **D92 (user, 2026-11-08):** `refreshActionDelay: ZTronRefreshActionDelay = .immediate | .delayed(.milliseconds/.seconds, onRefreshCancelled:)`
  on all ten refresher calls.
  - **The user's change to the first brief: a lift while the timer runs cancels.** A timer that runs out under the finger
    is `.ready`, and the action runs at a lift at or past the trigger.
  - The state gains `mode .waiting / .ready`, `delayProgress` + `delayAnimation` (a target and its curve, interpolated at
    render time) and `actionCount`.
  - New modifiers: `refresherFeedback(haptics:accessibility:)` and `onRefresherEvent`, with twins.
  - Defaults accepted:
    - no `onRefreshCancelled` on disappear;
    - the accessibility action skips the delay;
    - no hysteresis;
    - the haptic table of design §5.1.
  - SPEC S9 text: 4b54b63.
- **D93 (user, 2026-11-08):** iOS 15–16 feedback through UIKit, only in `Sources/ZTronScrollView/Refresh/UIKit/`.
  - Contents: the feedback generators and `UIAccessibility.post`.
  - Gate: `!ZTronAvailability.isAvailable(.sensoryFeedback)`, which also covers its forced fallback, the demo's
    `-ZTronForceUIKitFeedback` / `-ZTronForceAllFallbacks`.
  - It closes the old 15–16 trigger-haptic and announcement gaps too. SPEC S2 text: 4b54b63.
- **Engine effects:**
  - `.announce` is typed (`refreshing / complete / ready / cancelled`).
  - A new `.crossed` effect marks every crossing in every mode (`thresholdCrossed`). Existing effect-list tests were
    updated by the insertion only.
  - The coordinator collects app callbacks and runs them after the transition (no re-entry).
- **`BuiltRefreshIndicator` reuse:** it now reuses the built custom view whenever its state is unchanged, outside a
  retraction. Before, it did so only while not drawn. A custom body no longer runs per frame during a hold's reveal or past
  the trigger. `RefreshIndicatorBodyTests` reveal expectation: ≤ 3 bodies.
- **Built-in look:** a timer arc, `RefreshDelayArc`, sits outside the glyph cross-fade's `.animation`. It is always in the
  tree, trimmed to nothing with `.immediate`.

**Changed:**
- `Refresh/RefreshFeedback.swift` (new public types)
- `RefreshTypes`, `RefreshEngine`, `RefreshCoordinator`, `RefreshAPI`, `RefreshResolver`, `RefreshAccessibility`
  (`RefreshFeedbackPlayer`)
- `RefreshIndicators` (holder trampolines, overlay feedback, haptic pulse, arc, reuse rule)
- `Refresh/UIKit/UIKitRefreshFeedback.swift`
- `Modifiers/{RefreshTwins,ScrollConfigTwins}.swift`, `ZTronScrollView.swift` (two overlay arguments)
- Scripts: `check-uikit-scope.sh`, `coverage-uikit.sh` (second directory)
- Demo: `RefreshDelayScreen.swift`, `RefreshScreen` routing, `DemoApp` flag
- Tests: `RefreshDelayTests`, `RefreshDelayIndicatorTests`, `UIKitRefreshFeedbackTests`, `RefreshDelayUITests`, `RefreshRig`
  `delays:`

**Open:**
- Haptic feel and announcements on a real iOS 15/16 device: the user's M1 lane, item 5.
- Simulators cannot verify haptic feel on any OS.

**Next:**
1. Merge into main together with or after `claude/cool-stonebraker-0015c9`.
2. Run the 15/16 device check.

**Tests:**
- Refresh unit and hosted suites (15 suites, 149 tests, incl. `RefreshDelayTests`, `RefreshDelayIndicatorTests`,
  `UIKitRefreshFeedbackTests`): green on 27.0 and 17.5 private clones, 8 known issues (pre-existing).
- Demo UI `RefreshDelayUITests` + `RefreshUITests`, both 20/20:
  - 17.5 preferred;
  - 27.0 preferred and forced (`RefreshUITests` 17/17 on both, then the 3 delay tests 3/3 on both after the two test
    fixes below).
- Test fixes in the first UI run:
  - The trigger part re-runs once for its own `flash` state, so its bound is 2 per trigger per D80 slot. Measured: 4 with
    no trigger, 6 with one.
  - With `.immediate`, the 600 ms action can end before the XCUI drag returns, so that test no longer polls
    `Refreshing`.
- Measured: `content.body` 0 everywhere, `delay.indicator.inits` 1, timer part 3 bodies per gesture.
- `coverage-uikit.sh --run --dest 27`: PASS, 100 % lines in both UIKit dirs. `check-uikit-scope.sh`: 116 files, 0
  violations.
- Not run: 18.x / 26.x demo UI lanes (unit level covers both OS paths).
