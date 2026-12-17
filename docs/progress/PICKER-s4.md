# PICKER-s4 handoff · 2026-12-17 · Opus 5.5 · xhigh (ultracode)
Status: partial. R0, E0, E1, S0, G, S1 and S2's lanes from `docs/design/PICKER-default-on.md` v2 are done on branch `claude/picker-s4`,
except the flip lane of six suites at the final head (Open).
- The branch sits on e29c02a: main (df708fb) plus the item 99 / UIKITPAN-s6 integration line, itself not in main. Nothing is merged, nothing pushed.
- G was measured and is not shipped (DEBUG knob only).
- S3, flipping the default, waits for the user. Items 37–39 stay open on the default path (modifier off) until then.
- Not run: E4 (cost: the kit is on `claude/d100-cost107-kit`), E5a / E5b, E6 (iPad), and E7 beyond the lanes below.

Request, user 2026-12-17: "From the .md file, implement the suggested fixes for the wheel picker fixes (items Y)". That means items 37–39, following PICKER-default-on v2's stages.
- I treated it as resuming runs for this work only.
- The D100 line (item 106, then the item 108 kit) is untouched and still waits for the user.

## Resume after a reset (do this first)
1. Nothing of this line should be running (all lanes ended and the session cleaned up, see "Scratch and cleanup"). Check anyway:
   `pgrep -fl "xcodebuild test"` (stop only processes under `.claude/worktrees/picker-s4` or a scratchpad of this line), `xcrun simctl list devices`
   (delete only this line's private clones), and leave `/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock` alone unless its `owner`
   file says `session PICKER-s4` (this line's `uilane.sh` wrote that line).
2. Read this file, then `docs/design/PICKER-default-on.md` (the as-built note and §6), then `Orchestration.md` D117 and items 37–39 and 128.
3. Ask the user: S3 (flip the default, D84 against D88) or not. Before a flip, run what "Next" lists.

## User rules for this line (all still in force)
- A failure a step causes is fixed in that step's fix round, whatever its severity (user, 2026-12-15). A changed oracle asserts native's value.
- Never trade one native behaviour for another (D74). No "known limits" for a visible jump or flash. Per-frame cost ≤ native.
- `Gesture/UIKit/` stays at 100 % coverage per file; the scope gate stays clean.
- One demo UI lane machine-wide, under the lock above; private simulator clones; never `simctl shutdown all`; never delete shared runtimes.
- Never push. Never merge into main without the user's explicit yes. D100 runs stay paused. Next free numbers: D118, item 129.

## Changed (commits on e29c02a)
- 1ab375f: the PICKER-s3 docs (`docs/progress/PICKER-s3.md`, `docs/design/PICKER-default-on.md` v2, `docs/design/PICKER-decline.md`,
  `docs/progress/UIKITPAN-s4.md`, `Orchestration.md`). Copied from the main checkout's uncommitted state, which stays as it was there: a later merge
  into main meets the same files uncommitted.
- 67f86e6 · R0: `Tests/ZTronScrollViewTests/PickerGateCauseTests.swift`, a hosted diagnostic, 14 test functions (several run per OS path).
  - Opt-in since 8973899: `ZS_DEST=… TEST_RUNNER_ZS_DIAG=1 scripts/test.sh -only-testing:ZTronScrollViewTests/PickerGateCauseTests`.
- 32d2679, a1dec01, 2baeaca · S0: honest wheel rows (`Demo/ZTronScrollViewDemoUITests/UIKitControlsUITests.swift`, `Demo/ZTronScrollViewDemo/UIKitControlsScreen.swift`).
  - `wheelPicker` prints its readouts before any assertion, and the pick must equal native's 2.
  - The date row asserts 2026-05-15.
  - `requiredFix` is keyed to the launch's modifier state (native, `--picker`, or `-ZTronPickersAbsorb`).
  - Nine `testWheels{Plain,Nested,Pager}{Picker,DatePicker,Slider}Absorbing` rows run in the default lane with the modifier on: eight are hard,
    and `testWheelsPagerSliderAbsorbing` is item 128's strict expected failure on the ZTron lanes, like `testWheelsPagerSlider`.
  - `testWheelsPagerSlider` is new, with item 128's per-OS native oracle (2baeaca).
- ed275f4 · G spike: DEBUG `-ZTronGatePulse [frames]`. `ContentGatePolicy.lock(..., disablePulseOver:)`, and a `GatePulseClock` on the state.
  - The host schedules one wake-up so the pulse ends while the finger is still.
  - Counter `gate.pulseOver`; tests in `ContentGatePulseTests` / `ContentGatePolicyTests`.
  - Release builds pass `false`; the clock, the knob and the wake-up are compiled out.
- 47e467c · S1a: three-state setting.
  - `PickerAbsorbSetting` (unset / on / off) in `Modifiers/ScrollEnvironment.swift`; the public modifier writes on / off.
  - `Gesture/PickerProbeMode.swift`: `PickerProbeMode` off / onNoAnchor / on, `PickerProbeDefault` with DEBUG `-ZTronPickerProbeDefault on`, and `fallback(enclosed:)`.
  - Constant structure in `UIKitObserverAttach` (in `PanGestureAdapter.swift`).
  - `SheetSceneWalk.candidateScenes(inExtension:inApp:)` reads `UIApplication.shared` only in an `.app`.
- 7e32e5f · S1b: one probe recognizer per window.
  - `Gesture/UIKit/PickerProbeRegistry.swift`: one entry per window, with a weak window, weak members and a lazy recognizer.
  - `PickerProbeRoute.swift` rewritten: the leaf route joins the registry, and the anchor only learns its window.
  - `UIKitTouchObserver.init(probeFor:)`.
  - `PickerProbeScope` (environment), written on the content, `HeaderOverlay` and `RefreshOverlay`. A view in a scaling header now joins.
  - `PanGestureAdapter`: the probe is `.off` for views with their own observer. Item 47's `outermost` rule is unchanged.
- 706bcbc: `scripts/coverage-uikit.sh --run` also runs the probe suites (Route, Mode, Registry, Scope, Tree, Decline).
- 8973899 · fix round (adversarial review):
  - An own-observer view's anchor tells its tree its window (`UIKitTouchAnchorView.probeScope`).
  - The registry's member is the route, which forwards to its coordinator. A stale route's leave no longer drops the live one.
  - R0 became opt-in.
- ae2733f · fix round: the demo applies the modifier only when asked (`PickersAbsorbIfAsked`).
  - An explicit `false` beats unset and the DEBUG flip, so it was hiding the flip.
  - The 18+ pick `requiredFix` is strict only without `ZS_PAN_MODE`.
- ff9e402 · fix round, tests only (4 unit-test files): fixes the 26.5 feedback-loop guard (DBG-s9).
  - `ScrollViewWindows.keep(_:)` / `keepWatchedScrollViews()` keep a `SceneRig` window and its sheet proxies allocated on 26+.
  - `HostWindowTests` covers the keep. The demo and the library are the same as at ae2733f, so the UI lanes at ae2733f stand for HEAD.
- The docs commit that holds this file: Orchestration (status line, line 13's numbering, items 37–39, 99's 18.5 gate-off note, 128, D117,
  session log), `docs/progress/STATE.md`, PICKER-decline §5 (cause corrected, old table cell and sentence marked), PICKER-default-on (as-built
  note, §1 pointer), `docs/progress/PICKER-s4-data/`, and a comment in `UIKitControlsUITests.swift` (the absorbing rows' item 128 exception).

## Results per stage
- **R0, the cause of P1** (hosted, 17.5 / 18.5 / 26.5 / 27.0, adversarially reviewed):
  - A SwiftUI update that reaches the `Picker(.wheel)` representable while UIKit's row differs from the binding selects the bound row again. On 18.5 and later the first such update does it; on 17.5 every one does.
  - Triggers: `.disabled`, `.tint`, content body re-runs (every OS).
  - Not triggers: `allowsHitTesting` alone and content motion on 17.5 / 18.5 / 26.5. On 27.0 the hits flip triggers it intermittently, in fresh
    processes (`zHitsOnly` row 0 in 4 of 6 stages in `PICKER-s4-data/r0/r0-27.txt` and `m1-27.txt`; none in the final `v2-27.txt`). The mask
    and the shield did not trigger it in a scratch probe on 18.5 and 27.0 (`r0/x-*.txt`; the probe is not in the repo; not run on 17.5 / 26.5).
  - A `DatePicker` keeps its date under `.disabled` and `.tint` on all four OSes. On 27.0 a content body re-run resets it to the bound date.
  - For P1 the harmful flip is the gate's open at the lift, during the wheel's snap.
  - So the cause in SPEC S12 and PICKER-decline §5 ("the wheel sees about 10 pt and snaps back") is wrong. PICKER-decline §5 is corrected; S12 waits for the user.
- **E0** (at 1ab375f, so the old rows: `pick > 0`, y = oy = 0; `--picker`, `UIKitControlsUITests` + `MixedTopologyUITests`, 18.5 / 26.5 / 27.0):
  28 / 28 on each. The readouts (`UICTL preferred`) show pick 2 for the three wheel `Picker` rows and 2026-05-15 for the date rows on each OS.
- **E1** (the same with `-ZTronClaimRoute sheetCheck`, the anchor-free route): 26.5 / 27.0 28 / 28; 18.5 27 / 28, the one failure a harness
  "Failed to terminate" in `testSegmentedPickerDragBetweenSegments`, which passed in a rerun of the two segmented rows (the rerun's launch
  arguments are not recorded). Readouts equal to E0. So the leaf route goes on 18+ too.
- **S0** (native lane `--native` at a1dec01, 4 OSes):
  - Native: pick 2, date 05-15, offsets 0.
  - Pager slider: native 0 on 17.5 / 18.5 and 71 on 26.5 / 27.0; ZTron 76 on 17.5 / 18.5 and 0 on 26.5 / 27.0, the page offset 0 in every
    row. So item 128 opens.
  - Default lane at a1dec01, before the per-OS oracle: green on 26.5 / 27.0; on 17.5 / 18.5 red only in the two pager slider rows.
  - After the oracle (lanes at 7a0f1fc, the pre-rebase twin of 2baeaca with the same demo diff): the three slider rows green on 4 OSes,
    native and default. The whole default suite after the oracle: s2d below.
  - Breaking the decline on purpose (a1dec01 plus a local sabotage, 18.5) turned the six absorbing picker / date rows red (pick 0, y 50).
    The lane's seventh red, the pager slider row, is item 128's, before its oracle.
- **G** (at ed275f4, modifier off, `-ZTronGatePulse`):
  - `PanUITests` + `ButtonDragUITests` 23 / 23 on 4 OSes: no Button fires.
  - Picks, plain / nested / pager: 17.5 2/2/2, 18.5 0/2/2, 26.5 0/2/2, 27.0 2/2/2.
  - Five repeats: 18.5 plain 4/5, nested 5/5; 26.5 plain 3/5, nested 5/5.
  - Hosted (`ContentGatePulseTests`, 27.0): 8 of 18 fresh-process cases still selected the bound row (0 of 16 when one process repeats the test).
  - By construction it also gives the content the disabled look for 2 frames.
  - Not shipped: partial, and a visible flash, which `feedback-no-animation-skips` forbids. The knob stays DEBUG-only until the user decides; delete it with S3.
- **S1 + S2** at ae2733f (HEAD ff9e402 changes unit tests only): see Tests. With the flip simulated, every wheel `Picker` and `DatePicker` row
  (plain, nested, pager) equals native on every OS; the pager slider rows are item 128.
  - E2 was measured in plain, nested and pager only: not the native page, nor a carousel or wheel in a header.
  - E3: the nine suites with the flip at 706bcbc (before the fix rounds); at ae2733f the three control suites with the flip, the nine
    suites with the modifier on (4 OSes) and off (27.0 / 17.5), and `SheetUITests` with it on (17.5 / 18.5).

## Decisions
- D117: S1's mechanism; text in `Orchestration.md`. The default is unchanged: unset = off, so D88 holds.
- G is not shipped (see above). The content gate itself is unchanged.
- Item 128's oracle is native's, per OS (user rule 2026-12-15: changed oracles must equal native).
- Test-only fix for the 26.5 guard (ff9e402).
  - At ae2733f the full 26.5 unit run passed 1237 / 1237 but printed 8 feedback-loop warnings (guard: must be 0); the base printed 0.
  - Cause, measured by the debugger with UIKit's logging knob and a temporary attribution probe: base suites `SheetProxyPlacementTests` and
    `SheetProxyBindingTests` free about 40 rig windows and proxies one after another. Their addresses are reused, so the counted invalidations pile up.
  - At threshold 1 a targeted run of the suspect suites gives 81 warnings at the base and 85 on this branch (84 in this branch's full run).
    This branch's new suites printed none themselves; that they only changed the order is the debugger's reading, not isolated by a run.
  - With the fix: 1 warning at threshold 1 (was 84), and 0 at the default threshold in 3 full 26.5 runs.

## Open
- **S3, the flip (the user's decision; D84 against D88).** Flipping means unset = on, `.onNoAnchor`: one passive recognizer per window in every app on 17+, and no UIKit view in the page.
  - It still needs E4 (cost; the kit), E5a / E5b, E6 and the full E7 matrix (`--forced`, `--uikit`, full suites). See PICKER-default-on §6.
  - If flipped, also: SPEC S2 / S3 / S11 / S12 / S14 and the `ZTronCapability` docs; explicit-off `PickerAbsorbModifierTests`; drop the `requiredFix` wrappers and the G knob; an explicit-off lane replaces `--picker`.
- **SPEC text proposed, not applied (needs the user's OK).** D117 makes S2's probe placement text out of date now; S12's cause is wrong now; the rest follows the flip.
  - S12, "Wheel and date pickers", the "Default (modifier off)" bullet (SPEC.md:1186–1188 on this branch). Replace "(the content follows the finger, the wheel sees about 10 pt and snaps back)" with:
    "(a SwiftUI update that reaches the picker while its UIKit row differs from the binding selects the bound row again: the content gate's
    `.disabled` open at the lift lands during the wheel's snap, PICKER-s4 R0; a `DatePicker` keeps its date under the gate)".
  - S2, the D88 amendment (SPEC.md:69–70 on this branch). Replace "The outermost `ZTronScrollView` of a tree installs the one probe (on 17.x without an anchor:
    D103); the views nested in it hear its report (a probe anchor inside a nested view broke that view's drags on 17.5 and 27.0, design §5.1).
    On 15–16 the D31 observer itself carries the report." with:
    "Every opted-in view joins one passive recognizer per window (`PickerProbeRegistry`) through the pure SwiftUI leaf route on 17+. Where the
    window cannot be told that way, only `true` falls back: to a zero-size anchor at the top of a tree, or, inside another ZTron view (content,
    scaling header, refresh overlay), to the window its tree found (`PickerProbeScope`; an anchor inside a nested view broke that view's drags,
    design §5.1). On 15–16 the D31 observer itself carries the report (D117)."
  - S2, D103's paragraph (SPEC.md:172–174): "On 17.x the probe-only recognizer … on the one window found. When several remain, the anchor, once."
    becomes "On 17+ the probe recognizer of `ztronScrollPickersAbsorbDrags` takes the same window … on the one window found, one recognizer per
    window (D117). When several remain, the anchor, once, and only for `true`."
  - S3's row (SPEC.md:233) stays as long as the default stays off; with the flip its "none: off (the default)" cell changes.
  - S11 (SPEC.md:888): "default false" becomes "three states: unset (= false, D88), true, false; an inner modifier overrides an outer one".
  - S14 "Wheel pickers" (SPEC.md:1319–1323): the `--picker` sentence stays; append "The probe suites `PickerProbeRouteTests`,
    `PickerProbeModeTests`, `PickerProbeRegistryTests`, `PickerProbeScopeTests` and `PickerProbeTreeTests` run in the coverage gate's `--run`,
    with `PickerProbeRuleTests` and `PickerDeclineTests`.
    The nine `testWheels…Absorbing` rows launch with `-ZTronPickersAbsorb` in every lane: eight are hard, the pager slider row is item 128's
    strict expected failure; the wheel `Picker` rows' `requiredFix` is strict on 18+ except under `ZS_PAN_MODE`."
- **Item 128** (new): a horizontal slider drag in a ZTron pager is the inverse of native on every OS, with the modifier on or off. Rows `testWheelsPagerSlider` / `…Absorbing`.
- **18.5 reds in the modifier-on lanes at ae2733f** (attribution lanes on the same 18.5 clone, same flags):
  - s2ps-185, `SheetUITests` Y1 (at Y1b), Y2, Y3, Y3c and Y4 (at C2): not this branch, and not the modifier. With D87's sheet proxy gate off
    (the shipped state until its step 11), base e29c02a with the modifier on is red in the same assertions (10 / 10, ×2), as is HEAD with it
    on (10 / 10) and without it (5 / 5); that identity is the evidence. The rows hold gate-off oracles (the sheet stays put, or the recipe sees
    the pull release: Y3's red is `pull` 0), and on 18.x the sheet takes part of the content's drag (D46's shared drag; no proxy, `sp.made=0`;
    `both > 0` shows in passing rows too). Item 99 recorded Y1 / Y4 gate off on 18.5; Y2, Y3 and Y3c had not been run that way. Owner: the UIKITPAN line (D87's
    gate), noted at item 99 in `Orchestration.md`. SPEC S14's `--picker` rule ("no failure beyond the default lane's") holds.
  - s2p-185, `testWheelsPagerFillerSwipePages`: a fast swipe on page 0's filler left ox 0; the probe saw no picker and declined nothing
    (`hit=0 miss=2 decl=0`). Not reproduced: at ae2733f on the same clone with `--picker`, the whole `UIKitControlsUITests` ×3 (93 / 93)
    and the row alone ×26 are green (the flip lane s2f-185 too); base e29c02a `--picker` 26 / 26. One red in 30 `--picker` runs at HEAD
    against 0 in 26 at the base does not tell a regression from a one-off; cause not found. Watch it in later 18.5 lanes.
- **Coverage, inherited from the base:** `coverage-uikit.sh --run` fails only in files this branch does not touch:
  - `ControlClaim.swift` 99.4 % (lines 126 / 128; regions 84, 125–128, 144, 145, 504);
  - `UIKitPanRecognizer.swift` 98.2 % (191–192).
  - UIKITPAN-s6 lists the same numbers at the base. Owner: that line.
  - Every gated (`Gesture/UIKit/`) file this branch touches is at 100 %; the other files it touches are outside that gate.
- **Flakes seen, all known:**
  - `ChromeLeafTests` counter (`chromeLeaf.body`): once each on 17.5, 18.5, 26.5 and 27.0, in different runs.
  - `AvailabilityTests.asyncOSPathScopesDoNotInterleave`: 2 of the 4 full 26.5 runs logged with the fix (one was the threshold-1 run), and
    once on 27.0 at S1a; the suite's 20 tests pass alone; K12's pair in ITEM99-s1.
- **`HeaderUITests` restart:** the s1p-27 lane (706bcbc, `--picker`) had one runner restart in `testBannerOnAHorizontalViewIsAFixedBannerAbove`.
  No demo crash report; host load 80–120. Not seen again: no restart in any s2p or s2d lane (27.0, 26.5, 18.5, 17.5).
- **27.0 `UIKitPanUITests.testCarouselSweep`**, "60° at 2500 pt/s is not the carousel's" (52 > 1): red once in the 706bcbc flip lane; green
  in s2f-27 at ae2733f, and at 706bcbc 3 / 3 with the flip and 3 / 3 without it (`-test-iterations 3`, 181–213 s each); also green in s1p-27,
  s2p-27 and s2d-27. One red in 11 runs on 27.0, not tied to the flip; not reproduced.
- **Flip lanes, coverage:** at ae2733f the simulated flip re-ran only the three control suites (s2f). The other six of the nine ran with the flip
  at 706bcbc, before the fix rounds. Those rounds touch own-observer views and the demo's explicit `false`, which those six do not use on 17+.
  To close it: the flip lane (`TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronPickerProbeDefault on"`) for MixedTopology, NestedPager, Pager, Pan,
  ButtonDrag and Header on 4 OSes at the final head.
- **Questions from the S1b builder:**
  - `ZTronWindowRootPolicy` in 18+ extensions.
  - No drag test inside a refresh overlay; the scope is written there.
  - Demo readouts for the new counters.
  - Design notes for the registry.
- **15.0 / 16.0** need the M1 lane (`m1-mac-ios15-16-lane`).
- **Bookkeeping:** `docs/parity-matrix.md` has no wheel / picker row; items 37–39 and 128 live in `Orchestration.md` and SPEC S12.
- **Environment notes are stale (not changed here):** `CLAUDE.md` and Orchestration's Environment describe the previous Mac. This one runs macOS 27.0 and
  Xcode 27.0, with 24 GB, and has the 17.5 / 18.5 / 18.6 / 26.5 / 27.0 runtimes. `ZS_DEST` in `.claude/settings.json` names a 26.4.1 device this
  Mac lacks (UIKITPAN-s6 flagged it too). The lanes used private clones.

## Next
1. The user decides S3, flip or not. Before a flip: E4 with the cost kit, E5a / E5b / E6 rows, full E7 (preferred, `--forced`, `--uikit`) on 4 OSes,
   and the flip lane of the six suites above at the final head.
2. A session for item 128 (base `claude/picker-s4`).
3. Merge order: this branch sits on e29c02a. Land it with or after that line (the user's yes), then re-run `UIKitControlsUITests` and
   `PanUITests` when the M8b line (its own gate) merges (design §5 S1). The G knob and `PickerGateCauseTests` stay until S3 is decided.

## Tests
- Unit, full scheme (`scripts/test.sh`, private clones):
  - ae2733f: 1237 / 1237 on 17.5, 18.5 and 27.0. 26.5: 1237 / 1237 with 8 loop warnings (guard red), then a run with the `ChromeLeafTests` flake.
  - The fix (working tree, committed as ff9e402): 26.5 1238 / 1238 twice with 0 warnings, a third run with only the Availability flake;
    27.0 1238 / 1238, 0 warnings. Base e29c02a on 26.5: 1186 / 1186, 0 warnings.
  - `PickerAbsorbModifierTests` at ae2733f: 7 / 7 on 27.0 and 17.5, one run each (`-test-iterations 5` does not repeat Swift Testing tests).
- Coverage (`coverage-uikit.sh --run`, 27.0 plus forced 17.5, ae2733f; the debugger's recheck at ff9e402 identical): probe files 100 %. FAIL only in the inherited lines above.
- Scope gate (`scripts/check-uikit-scope.sh`, ff9e402): 33 fixtures, 133 files, 0 violations.
- Demo UI at ae2733f (`scripts/test-demo-ui.sh`, one lane at a time under `ztron-ui-lane.lock`):
  - s2f, flip simulated (`-ZTronPickerProbeDefault on`; `UIKitControls`, `UIKitPan`, `ControlClaim`; 63 tests):
    - 17.5: 60 pass, 3 skip, 0 fail.
    - 18.5 57 / 3 skip / 3; 26.5 and 27.0 43 / 17 skip / 3. The 3 are the wheel `Picker` rows: their strict `requiredFix` saw pick 2 = native, the fix announcing itself.
    - Every wheel `Picker` / `DatePicker` row: pick 2, date 2026-05-15, y = ox = oy = 0. The pager slider rows show item 128's values.
  - s2p (`--picker`, nine suites: UIKitControls, MixedTopology, NestedPager, Pager, Pan, ButtonDrag, UIKitPan, Header, ControlClaim; 116 tests):
    27.0 99 pass / 17 skip; 26.5 99 / 17; 17.5 113 / 3; 18.5 112 / 3 / 1 (`testWheelsPagerFillerSwipePages`, ox 0; see Open).
  - s2ps (`--picker`, `SheetUITests`, 63 tests, sheet proxy gate off as by default): 17.5 63 / 63; 18.5 58 / 63, red Y1, Y2, Y3, Y3c, Y4 (see Open).
  - s2d (default, nine suites): 27.0 99 / 17 skip, 17.5 113 / 3 skip, 0 fail.
  - Attribution, 18.5 clone, gate off: Y1 / Y2 / Y3 / Y3c / Y4 red at base `--picker` (×2), HEAD `--picker` (×2) and HEAD default, the same
    assertions; `testWheelsPagerFillerSwipePages` ×6 green at HEAD `--picker` and at base `--picker`. Then at HEAD `--picker` the whole
    `UIKitControlsUITests` ×3: 93 / 93; the filler row ×20 at HEAD and ×20 at base: 20 / 20 each.
- Earlier, in stage order (lane commits: E0 / E1 1ab375f, S0 a1dec01 and 7a0f1fc, G ed275f4, S1 706bcbc):
  - E0 / E1 as above.
  - S0 native, default and sabotage lanes, 4 OSes (sabotage 18.5).
  - G lanes, 4 OSes.
  - S1 flip lanes at 706bcbc: 17.5 113 / 3 skip, 18.5 113 / 3 skip, 26.5 99 / 17 skip; 27.0 98 / 17 skip / 1 (the sweep cell). There the demo still wrote an explicit `false`, so UIKitControls ran with the probe off; ae2733f fixed that.
- Lane recipes (all under the lock, one at a time, a private clone per OS): `scripts/test-demo-ui.sh "platform=iOS Simulator,id=<clone>" [flags]
  -only-testing:ZTronScrollViewDemoUITests/<Suite>UITests … -derivedDataPath <dd> -collect-test-diagnostics never`, with launch arguments for every
  app the suite starts in `TEST_RUNNER_ZS_EXTRA_ARGS`:
  - E0: `--picker`, UIKitControls + MixedTopology. E1: the same with `TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronClaimRoute sheetCheck"`.
  - S0: `--native` (native lane), no flag (default lane), the `testWheels…` rows.
  - G: `TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronGatePulse"`; UIKitControls, then Pan + ButtonDrag.
  - Flip simulated (s1f, s2f): `TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronPickerProbeDefault on"`.
  - Modifier on: `--picker` (s2p nine suites, s2ps Sheet). Default: no flag (s2d).
  - The sheet proxy gate (item 99's "gate on"): `TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSheetProxy on"`; the s2 lanes ran it off.
  - Coverage: `scripts/coverage-uikit.sh --run --dest <27.0> --also-dest <17.5> --out <dir>`.

## Scratch and cleanup
- Kept in the repo: `docs/progress/PICKER-s4-data/` (README): R0's final hosted output per OS and the mask / shield probe (`r0/`), every
  lane's commit, flags and result (`lanes.txt`), the lane and chain scripts (`scripts/`), and the debugger's loop-guard kit (`dbgfl/`).
- Done 2026-12-17 22:49, nothing of this line is running: the eight private clones (`p4-*` unit, `p4u-*` UI) and their CoreSimulator logs,
  150 `ztronscroll-log.*` temp logs of this session (other sessions' logs kept), the eight detached worktrees `wt-*` (pruned) and the scratch
  (`/private/tmp/claude-501/s/817649778206/scratchpad/p4`, logs and derived data, 8.2 GB) are deleted; the UI lock is free. Shared runtimes and
  other sessions' devices untouched. The worktree `.claude/worktrees/picker-s4` (branch `claude/picker-s4`) stays.

Usage: not read this session.
