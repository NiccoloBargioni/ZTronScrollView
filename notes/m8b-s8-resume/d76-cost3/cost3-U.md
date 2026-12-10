# cost3-U: the UI checks round 2 could not run (D76 cost round 3), 2026-11-08, session d65ceda0

Scratch: `$S = /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost3/cost3-U`
(removed with the worktrees at the end; nothing there is needed: every number is below).
Worktrees (scratch): `wtF` = 7f57020 + F (= `cost3-U-F-head.patch`) + a scratch KVO hook in the demo app only;
`wtH` = 7f57020 + the same scratch hook; `wtS` = 7f57020 + F with both gate halves forced open (test-sensitivity scratch);
`wtC` = 72ca7fc + `d76-cost2/cost2-V.patch` (round 2's combined build). Simulators s3u-27 (iPhone 18 Pro, 27.0) and s3u-175
(iPhone 15 Pro, 17.5), one booted at a time, light. Debug builds (UI rows), own derived data per tree.
Combined-build configs: C = ALL + KF + P2 (seam tokens `rxexact-rbouter-rfallviewsf-vdr-vfix2-gall-kcut-p2`), off = `rxoff`
(engine absent), CnoP = ALL + KF (S + F without P's flags).

## 1. F on head (base 7f57020)

### 1.1 The change (`cost3-U-F-head.patch`, full diff vs 7f57020, 5 files, +49 / -10)

- `HeaderFrameModifier.swift`: `HeaderInteractionGate` keeps only `.disabled(HeaderHitGate.blocked(state.storage))`. New
  `HeaderHitGate: ViewModifier` (own `@StateObject ChannelRelay` on `.phase`; `@MainActor static func blocked(_:)` = the old
  expression), body `content.allowsHitTesting(!Self.blocked(state.storage))`.
- `HeaderHost.swift`: `.modifier(HeaderHitGate(state: state))` right after `.modifier(HeaderSlotReader(...))`, before
  `.accessibilityElement(children: .contain)` (above the layer group on both paths; on 15 / forced above the slot's
  `GeometryReader` too).
- `ContentTransform.swift` (comment) and `docs/design/M8b-header-behaviors.md` (one line): D11 wording, two leaves.
- `HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire` (cost2-F's test, `ZS_HEADER_EXTRA` hook).
- Pure SwiftUI, no new API, no UIKit; S4: the new leaf reads `.phase` only (phase edges), no counter-visible body.
- Maps: applies with `git apply --check` on 7f57020 and on the branch tip at my end (f0e6d31; `7f57020..f0e6d31 -- Sources/` =
  a24ac2c, 8cbec47, f0e6d31, all D75 lift work in HeaderFrameModifier.swift; `HeaderInteractionGate` unchanged there, now at
  HeaderFrameModifier.swift:866-878; HeaderHost.swift:38-40 unchanged).

### 1.2 UI suite (whole `HeaderUITests` class, head + F, Debug)

| Lane | result | F's test (catch / rest taps) | load |
|---|---|---|---|
| 27.0 p | **20/20 pass** (367 s) | pass (0 / 1; pull hmax 367.7) | 6-26 |
| 27.0 f (forced) | **20/20 pass** (369 s) | pass (0 / 1) | 5-8 |
| 17.5 | **20/20 pass** (296 s) | pass (0 / 1; hmax 363.0) | 6-7 |

Sensitivity: the same test on `wtS` (both gate halves open), 27.0 p: **fails** its first assertion (catch taps 1, not 0).

### 1.3 Hosted unit suites of the touched files (27.0 p, head + F)

20 suites (every hosted suite that builds a `withScalingHeader` view + HeaderKeyboard / InsetConsumer / State), 138 tests:
one failing test, `HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence` (4 cases: preferred and forced at
progress 0.5; the drawn height animates 161 -> 145 pt instead of "at once"), 11 known issues. Re-run alone (load 9-14):
**head 7f57020 without F fails the same 4 cases** -> pre-existing on head, not F (for M8b-s8: a D75 / D78 interaction).

### 1.4 27.0 header text re-configuration per pull (head has no engine: scratch KVO hook instead of cost2-F's K6)

Seam lab, header text, `-ZTronSeamPullTo 120` (animated 120 pt pull, 3 s hold, animated release). The hook KVO-observes
`contentsScale` and `contents` of every drawn layer in the window and re-walks the tree 6-7 times per run (one header text
layer, `CGDrawingLayer`, never replaced). `contents` changes = redraws of the header text.

| per pull | head 7f57020 | head + F |
|---|---|---|
| 27.0 p `.keepTextMagnified` | 6 (6 runs) | **2** (5 runs; one 0) |
| 27.0 f `.keepTextMagnified` | 6 (6 runs) | **2** (6 runs) |
| 27.0 p `.keepTextSize` | **124 / 122** (every frame of the pull and the release; 6 runs) | **0** (6 runs) |
| 27.0 f `.keepTextSize` | 124 (5 runs; one 0) | **0** (6 runs) |
| 17.5 `.keepTextMagnified` | 2 (3 runs) | 2 (3 runs) |
| 17.5 `.keepTextSize` | 0 (3 runs) | 0 (3 runs) |
| `contentsScale` writes, any config | 0 (30 runs) | 0 (30 runs) |

Timeline (27.0 magnified): head redraws at the pull start x2, the pull end, the release start, the release end x2; F keeps
one at the pull start and one at the release end (s leaving / reaching 1: present on 17.5 too). So:
- yes, head's text layers re-configure at every phase edge on 27.0 without the engine (the 4 removed redraws are the 4
  `.allowsHitTesting` flips); no `contentsScale` reset is visible on head (nothing raised it, SwiftUI writes none);
- `.keepTextSize` on head **redraws the header text on every pulled frame on 27.0** (124 per pull), F removes all of it.
  Not a crispness need: pixels are identical (below). This is an engine-off per-frame cost (V7 / C2 territory: cost3-O).
- 17.5: F neutral (cost2-F's finding).

Pixels head vs head + F (lossless PNGs at the hold and after the release, both cases, 2 launches): 27.0 p + f 16/16 0 px
(rows 186-2580; the home indicator differs run to run), 17.5 8/8 0 px full frame.

## 2. Round 2's combined build (72ca7fc + cost2-V.patch)

### 2.1 A5 amended on 27.0 f (groups B and C, holds 60 / 120 pt, C 4 launches, off 2 launches, interleaved, load 43-160)

| hold | C launch 1 vs 2 / 3 / 4 | off 1 vs 2 | C vs off |
|---|---|---|---|
| B 60 | 0 / 0 / 0 px | 0 px | header only (17 252 px, y <= 670) |
| B 120 | 0 / 0 / 0 | 0 | header only (25 570, y <= 767) |
| C 60 | 0 / 0 / 0 | 0 | header only (18 461, y <= 670) |
| C 120 | 0 / 0 / 0 | 0 | header only (25 295, y <= 767) |

**PASS: one look over 4 launches** on 27.0 f.

### 2.2 A3 seam rows (seamcheck: PASS = |seam| <= 1 pt, lateral <= 1 pt, every 60 Hz jump fraction < 0.5)

(gap / overlap | lateral | max jump; C vs off)

| Row | 27.0 p C | 27.0 p off | 27.0 f C | 27.0 f off | 17.5 C | 17.5 off |
|---|---|---|---|---|---|---|
| pull, header text | PASS 0.167/0.167, 0, 0.12 | PASS 0.333/0, 0, 0.03 | PASS 0.167/0, 0, 0.13 | PASS 0.167/0, 0, 0.13 | PASS 0.167/0, 0, 0.03 | PASS 0.167/0.167, 0, 0.10 |
| pull, header + content text | PASS 0.167/0, 0, 0.06 | PASS 0.167/0, 0, 0.03 | PASS 0.167/0, 0, 0.07 | PASS 0.167/0, 0, 0.03 | PASS 0.167/0, 0, 0.06 | PASS 0.167/0, 0, 0.11 |
| rotate, 120 pt hold | PASS 0.167/0.167, 0.406, 0.12 | PASS 0.167/0.066, 0.112, 0.12 | PASS 0.167/0.083, 0.345, 0.12 | PASS 0.167/0.065, 0.379, 0.11 | PASS 0.167/0.167, 0.305, 0.13 | PASS 0.333/0.167, 0.262, 0.13 |
| width, 60 pt hold | PASS 0.167/0.167, 0.377, 0.09 | PASS 0.167/0, 0.384, 0.23 | PASS 0.167/0, 0.385, 0.07 | PASS 0.167/0, 0.383, 0.11 | PASS 0.167/0, 0.269, 0.07 | PASS 0.167/0.167, 0.269, 0.07 |
| app banner, refit pull | PASS 0.5/0.167, 0, 0.06 | PASS 0.5/0.167, 0, 0.11 | PASS 0.5/0, 0, 0.06 | PASS 0.5/0, 0, 0.03 | PASS 0.5/0, 0, 0.05 | PASS 0.5/0, 0, 0.08 |
| fling-hold (lab FAIL by construction; = D69?) | overlap 76.7 / 73.0, jumps 0.19 / 0.19 | 0 (84 of 272 frames, load 270-317) / 76.3, 0.13 | 78.7 / 78.0, jumps 2.46* / 0.30 | 75.0 / 77.3, jumps 0.19 / 2.46* | overlap 69.2, jumps 0.13 | overlap 75.8, jumps 0.13 |

Loads: 27.0 p 12-829 (first pass; fling-hold re-run alone at 16-36), 27.0 f 106-206 (re-run at 7-9), 17.5 5-9. * 2.46 = one 42.7 pt
first frame of the second XCUI fling after a 2.4-3.5 s static gap (the recorder writes no frames while the screen is
still); the same step appears once in C and once in off over two runs each: the harness, not the engine. Fling-hold =
D69 on both 27.0 lanes (overlap within 3 pt, jumps within the D69 range; gap-V: 0.19 vs 0.13 p, 0.30 = 0.30 f) and on
17.5 (jumps 0.13 = 0.13). **A3 PASS on all three lanes, C vs off: 15 of 15 seam rows PASS for C and for off; fling-hold = D69.**

### 2.3 17.5 XCUI flicks with a field and a label (`testVerifyFlicks`, checker q outside 0.98-1.02, interleaved, load 7-178)

| run | C (ALL + KF + P2) | CnoP (ALL + KF) |
|---|---|---|
| 1 | 0 of 288 magnified (platform q 1.000-1.000) | 12 of 289 (platform q up to 1.109) |
| 2 | 0 of 286 | 9 of 289 |
| 3 | 0 of 292 | 8 of 289 |

**P's claim confirmed** (cost2-P: K 10 / 9 / 8). Every CnoP off frame is a platform layer, over-dense (q 1.07-1.11).

## 3. Verdict per row

| Row | 27.0 p | 27.0 f | 17.5 |
|---|---|---|---|
| F: HeaderUITests (20 tests) on head + F | PASS 20/20 | PASS 20/20 | PASS 20/20 |
| F: testHeaderButtonCatchDuringBounceDoesNotFire | PASS (sensitive: fails with the gate open) | PASS | PASS |
| F: hosted unit suites (20 suites, 138 tests) | 1 test fails = head's own (pre-existing, same without F) | (forced cases inside the same run: same) | not run (time) |
| F: header text redraws per 120 pt pull, magnified | 6 -> 2 | 6 -> 2 | 2 -> 2 |
| F: same, `.keepTextSize` | 124 -> 0 | 124 -> 0 | 0 -> 0 |
| F: pixels head vs head + F | 0 px 8/8 | 0 px 8/8 | 0 px 8/8 |
| C: A3 seam rows (5 rows + fling-hold), C vs off | PASS; fling-hold = D69 | PASS; fling-hold = D69 | PASS; fling-hold = D69 |
| C: A5 amended (4 launches) | (cost2-V: PASS) | **PASS** one look | (cost2-V: PASS) |
| C: XCUI flicks, field + label, C vs CnoP | (cost2-P: 0/0/0) | (cost2-P: not run) | **PASS C 0/0/0; CnoP 12/9/8** |

No failing row is in F's change; nothing to fix there.

## 4. Pre-existing findings, classified

- ztron (head 7f57020, engine absent): `HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence` fails at
  progress 0.5 on both paths (27.0 hosted): the drawn height animates 161 -> 145 pt (and 113 -> 129) over the app
  animation instead of being laid out at the new R's live height at once. Same failure with and without F, alone at
  load 9-14. For M8b-s8 (D75 lift / D78); not attributed further here.
- ztron (head, 27.0 p and f, engine absent): the header text redraws at every phase edge (4 per pull from the
  `.allowsHitTesting` flip inside the layer group) and, under `.keepTextSize`, on every frame of a pull and a release
  (124 per 120 pt pull). F removes both (6 -> 2, 124 -> 0), pixels unchanged. Not on 17.5. Cost relevance: the
  engine-off per-frame path (cost3-O's rows) on head without F pays a full text redraw per pulled frame under
  `.keepTextSize`.
- harness: the seam recorder writes no frames while the screen is still, so the second XCUI fling of fling-hold can
  start with a 42.7 pt first frame (jump fraction 2.46) in C and in off alike (1 of 2 runs each on 27.0 f); and under
  host load the off run once measured only 84 of 272 frames (overlap 0). Judge fling-hold over >= 2 runs per config.
- harness: `xcodebuild test` of the package collects `simctl diagnose` for 10 min after a failing test unless
  `-collect-test-diagnostics never` is passed to `scripts/test.sh`.

## 5. Real iOS 15.0 / 16.0 (the M1 lane)

1. F: `HeaderUITests` (forced = `ZS_DEMO_FORCED=1` is the 15-16 code path but not the 15-16 SwiftUI) with
   `testHeaderButtonCatchDuringBounceDoesNotFire`, plus a drag that starts on a header button scrolls and a
   `.slideBehind` button is hittable only where uncovered (existing tests).
2. F: count the header text redraws per pull with and without F (a KVO on the text layer's `contents`, as here: the
   hook is in `cost3-U-tools.tgz`, `scratchsrc/CU3Kvo.swift`, `-CU3KVO 0.5,1.3,1.8,2.6,5.3,5.8,7.0` with
   `-ZTronSeamPullTo 120`): does an `.allowsHitTesting` flip inside the 15-16 `compositingGroup()` re-configure the text
   (27.0: yes, 17.5: no)? And does `.keepTextSize` redraw per frame on 15 / 16 without F?
3. F: pixels head vs head + F at a hold and after the release, both cases.
4. Combined build: the seam rows (5 + fling-hold, >= 2 fling-hold runs per config), the XCUI flicks with field + label
   C vs CnoP x3, A5 over 4 launches.

## 6. Risks

- F was measured on 7f57020; the tip (f0e6d31) changed HeaderFrameModifier.swift's stretch consumers (D75 lift) but not
  the gate or HeaderHost; the patch applies there cleanly, the UI suite was not re-run on the tip.
- The hosted unit suites ran on 27.0 only (17.5 not run in the timebox); the touched code is two `.phase` leaves.
- Fling-hold has 2 runs per config on 27.0 (1 on 17.5); second 27.0 reps were dropped for lock time.
- The KVO hook counts `contents` replacements of one layer; a redraw into the same backing store would not show
  (none expected for SwiftUI's drawing layers, and the 124 vs 0 pattern is per frame).

## 7. Files

- `d76-cost3/cost3-U-F-head.patch` = `d76-cost3/cost3-U.patch` (identical; full diff vs 7f57020; verified equal to the
  tested tree minus the demo-only scratch hook).
- `d76-cost3/cost3-U-tools.tgz`: `bin/` (lane.sh / lane2.sh lock-aware UI, seam, flick, unit lanes; kvo.sh; pix.sh;
  a5.sh; shot.sh; build.sh; pd.py), `env.sh`, `scratchsrc/CU3Kvo.swift`, `keep/` (seamcheck outputs, flick checker
  counts, KVO counts, test summaries, loads).
- `d76-cost3/cost3-U-sims.env`: the two simulators (deleted at the end).
