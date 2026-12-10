# engine-base (M8b-s9 engine base for the D76 spike) · 2026-12-08

Branch `claude/d76-engine-s9` = c842d8b (3 commits on 9dae514 after the cherry-picked E history ad57fca, 8cdbfd4, 8dbc5a7 (as 8d09075,
74dbe71, 9b05b03); 4c59f99 dropped). Not pushed, not folded. Handoff in the branch: `docs/progress/M8b-s9-engine-base.md`;
Orchestration item 97. Scripts and summaries: `engine-base-logs/` (lane scripts `lib.sh runtest.sh uirun.sh`, `union.py`).

## What the branch is
- E's path only. ALL + KF + P2 + E3 gate,objckvo + E4 fast,restskip,tickcache,bridgewarm are plain code in
  `ScalingHeader/UIKit/HeaderRasterEngine.swift` (553 lines; was 1661) and `HeaderRasterCore.swift` (pure). Deleted: fwarm, kvowarm,
  kvowarmd, drywarm, noset, nosnd, all -ZTronSpikeRaster* / -ZTronGapC* / -ZTronP2* / -ZTronE3/E4/E6* flags, the diagnostics, the A/B
  visit path, quant / cull / bias / round variants, E6Slots, the demo's E6StaticProbe, `ZTronSpikeDebug.primeFlags`.
  Kept plain: warm2 + bridgewarm (read-only, 0.5 s after the first probe reaches a window), restoreNil (the 1:1-refused layer's
  `contents = nil` at restore: allowed by the gate as 12.9's rule), outer boundary refusal, platform sublayer watch (mode 2).
- Capability `.headerRasterDensity` + `forceHeaderRasterDensityOff` / `-ZTronForceRasterDensityOff` (section 4.8). Engine installed
  for vertical `.stretch` headers only. Old cost harness flags (ALL/KF/P2/E3/E4/-ZTronSpikeRaster) no longer exist: "E" = default,
  "off" = `-ZTronForceRasterDensityOff 1`. KF's `-ZTronCostLazyDebug` (lazy resize-jump centre, DEBUG) and `-ZTronCostNoFade` (a fade that
  draws nothing gets a constant input) are plain code.
- Native scale = probe `traitCollection.displayScale` (step 3). `scripts/check-uikit-scope.sh` covers both dirs with `.screen`
  (it reports 5 hits on 8dbc5a7's `HeaderRasterDensity.swift`: 4 live sites + the P2 diagnostic; 0 on the branch; `--self-test` 20/20).

## Two findings that cost time
1. An extra `GeometryEffect` modifier in the header chrome (E's `HeaderRasterTick`) turned `HeaderFallbackSlotTests.aFitHeaderPulledMeasuresAtTheSlotWidth`
   (forced, `.fit(min: 300)`) red: state natural 226.125 vs the floored 300. Green on 9dae514; red alone x2 on the branch; red with
   the tick doing nothing (`tickempty`), with inner / boundary probe removed; green with no tick modifier (`notick`), and green when
   the tick call lives in `HeaderStretchEffect.effectValue` (the shipped fix). The 15 path's measuring order is sensitive to the modifier
   count (pre-existing sensitivity, exposed). Spike code that adds modifiers around the header chrome should re-run that test.
2. SwiftUI (27.0, hosted) makes a second inner representable view for the same slot and discards it; `engine.probe` held the dead one,
   so nothing raised. The probes now attach at `didMoveToWindow`; dismantle restores only for the engine's own probe.

## Results
| lane | tests | result |
|---|---|---|
| build (`scripts/build.sh`) | | ok |
| scope gate | 118 files | 0 violations; self-test 20/20 |
| hosted 27.0 (full) | 966 / 93 suites | 17 issues incl 11 known = the tip's (item 44 x4 + known issues, item 54 `aResetThatSwiftUIAnimates...`, HeaderSlideBehind parallax load row) |
| hosted 17.5 (full) | 966 / 93 | 14 issues incl 8 known = the tip's (item 44 x4, item 54 x2) |
| demo UI 27.0 preferred (Header, Proof, InteractionGate, SeamLab) | 46 | 0 failures |
| demo UI 17.5 preferred (same) | 46 | 0 failures |
| UIKitObserverUITests 27.0 preferred / forced (coverage runs) | 8 / 8 | 0 failures (1 skipped preferred) |
| coverage gate | both UIKit dirs | PASS: 0 lines uncovered in every run; header dir 366/366 + 18/18 from the hosted unit run alone |
First 27.0 full run (before the tick merge and the D69 switch): 12 `theDefaultIsD69BitForBit` issues (the probes add layers: the test now runs with the DEBUG switch on,
D69's reference is the pure-SwiftUI tree), 5 `aFitHeaderPulledMeasuresAtTheSlotWidth` (finding 1), `aStretchingHeaderFollowsRowChangesAcrossTheKink` (17 frames in 0.5 s,
load row; green alone x2 and in the second full run).

## Not run
UI 27.0 forced for the header suites; Release lanes; A1-A10, the start row / fast p95 batches, real 15/16 (all E's step 5, not this task).
Cleanup: devices d76sp-engine-base-27 / -175, derived data dd1 dd2, tip worktree and w removed; locks released by the scripts.
