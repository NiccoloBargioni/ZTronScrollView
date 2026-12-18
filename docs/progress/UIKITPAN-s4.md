# UIKITPAN-s4 handoff · 2026-11-09 · Opus 5.5 (side session; build session U4 of docs/design/UIKIT-pan.md, scenario N only)
Status: U4 done on branch `claude/uikitpan-u3-u5-dcb75f` (17b44d2, d713170, 0d0feef, merge a6cb45c of SHEET's
`claude/sheetyield-first-use` 7524b9f). Open item 47 is the follow-up in this session (user 2026-11-09: not a limit, fix it).
Nothing was pushed or merged into main.

Changed:
- Demo: `MixedTopologyScreen` `-ZTronUIKitPanN` (page content opted in), `-ZTronMixedButtons`; `UIKitControlsScreen` topology
  `nativePage` (+ `-ZTronUIKitPanN`, `-ZTronPickersAbsorb`), the page offset read from UIKit.
- `UIKitPanUITests`: the N rows, Button drags and tap, carousel / list sweeps 10°–80° at 150 and 2500 pt/s (every cell prints),
  slider, wheel with and without absorb. The slider row is a strict expected failure below 26 (open item 47).
- `scripts/coverage-uikit.sh`: merges every profdata per derived-data dir; kind-0 regions and functions besides lines.
- **Late `.began` (26.5, measured):** UIKit sometimes enters `.began` one touch sample after `shouldBegin` returned true, with its
  translation restarted at 0 there; a fast 10° flick lost its first ≈ 58 pt and its fling (carousel cx = 0). UIKit's on-time
  `.began` translation is the per-axis displacement minus 10 pt, clamped at 0 (measured (-41.67, -7.33) → (-31.67, 0)).
  `UIKitPanCore.handleSamples` compares the `.began` translation with that value; a gap over the 10 pt hysteresis becomes a
  `translationCorrection` added to every later sample, and the recognition sample (location and time from `shouldBegin`) is
  replayed as a `.dragChanged` first. 12 / 12 repeats good on 26.5 (cx 435–1176), both sweeps pass. Unit-covered
  (`UIKitPanCoreTests` "Late begin").
- `UIKitPanShellTests.aSequenceBeginsOnlyWithoutAnotherLiveTouch` covers `UIKitTouchObserverRecognizer.beginsSequence`.

Decisions (implementation):
- The fast 10° list fling (ly ≈ 10, no fling) matches UIKit's per-axis 250 pt/s gate (vy ≈ 132): inferred native parity, not
  measured against a native list.
- The 18.5 slider row is not a D60 defect (the opt-in builds nothing below 26): it is open item 47.

Tests (private devices u3-27 / u3-265 / u3-185 / u3-175 and u3c-*; one UI lane machine-wide under the lock):
- Unit with coverage, 16 suites / 202 tests: green on 27.0, 18.5, 17.5; 26.5 14 suites / 194 tests green 3 / 3 after the
  SheetYield merge.
- Full demo UI suite (348 tests) at a6cb45c, preferred and `--forced`, plus the `--uikit` subset (45 tests):
  - 17.5: 0 failures in all three.
  - 27.0 / 26.5 / 18.5: `UIKitControlsUITests.testWheels{Plain,Nested,Pager}Picker` fail (pick stays 0) in every mode.
    **Pre-existing on main**: they fail identically at 426cb4d (main), 98ebadc (S2 merge) and 0efa652 (U3) (bisect on 27.0
    and 18.5); PICKER-s2's logs had them green, so something on main or in the runtime changed since. Not this branch's.
    **Corrected 2026-12-15 (PICKER-s3):** nothing changed. Those green logs ran with `--picker` (the modifier on); with it off the
    same 3 rows already failed on 2026-11-04. No bisect needed: `docs/design/PICKER-default-on.md` §1.
  - 18.5: `SheetUITests` Y1 / Y2 / Y3 / Y5 (+ Y4 preferred) fail; Y1 / Y5 **also fail at 426cb4d (main)**: pre-existing.
  - Singles, not reproduced: 27.0 preferred `ProofUITests.testNoClockTicksAtRest` (2 ticks), `ResizeUITests` "Zoom" tap;
    18.5 preferred `ObservationUITests.testDelegateModifiersAndPhasesShareOneOrder`.
  - `UIKitPanUITests` (14) green on 27.0 / 26.5; below 26 the expected failure holds.
- `scripts/coverage-uikit.sh` over the unit + 12 UI derived-data dirs: PASS (100 % lines, kind-0 regions, functions).

Open:
- Item 47 (Slider in a ZTron view in a native `ScrollView`, 17.5 / 18.5): being fixed in this session.
- The wheel `Picker` and 18.5 sheet Y rows above: pre-existing on main, need their own investigation.

Next:
1. Item 47 fix, then the whole demo UI suite on the four OSes (GestureAttach / attach changes).
2. U5: parity matrix, STATE, handoff UIKITPAN-s5 (SPEC / CLAUDE.md already applied at deddd74, user-accepted 2026-11-09).
