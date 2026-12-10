# Review of item 21 follow-ups (2026-11-01, branch claude/cool-stonebraker-0015c9, from a19ea0f)

Sims (own, deleted at the end): fu21-27 = iPhone 18 Pro 27.0, fu21-175 = iPhone 15 Pro 17.5. Lanes: s27 (27.0),
s175 (17.5), s27f (27.0 -ZTronForceAllFallbacks). Scenarios: scen.sh ROT RES NEW HDR (21 per lane).

## A (HIGH, verify a19ea0f)
Forced bottom overlay, height 0.4 and back (`height04-hbottom-hoverlay-forced`): 8f902f4 drawn 84/143, 59 missing, a
500 pt step -> a19ea0f 155/155, 0 missing, maxStep 42.5 (0.091 of 467) -> 18620ed 157/157, 0, 47.8 (0.103).
The 42-48 pt steps are the forced 27.0 recording: frames repeat 2-3 times with 1-58 ms timestamps (288:265.0
289-291:312.8 292-294:319.3); 27.0 preferred 11.3, 17.5 11.3 pt (regular 16.7 ms frames). VERIFIED.

## B (MEDIUM) D66's reveal drew a translucent indicator over the content
- holdgap.py: translucent probe test (white at 20-90 % over content, a filled probe-sized patch within 120 pt of the
  centre line across the axis; `tint`, tintOver / tintFrames) and a probe-shaped ring test (12-29 pt, <= 1.5 : 1,
  <= 420 pt^2: the battery icon 30 x 16 and a lab button 24 pt / 454 pt^2 were 'over').
- Re-analysed old lanes: forced leading rotation over 4 at a19ea0f (33-82 %), 7 at 8f902f4; forced bottom 3 -> 0 (the
  battery icon). Everything else unchanged.
- Mechanism (logged, exp1/e03/e06/e1d): the reveal transaction fires 1 ms after the resize opens; SwiftUI animates
  the values an Animatable modifier's body derives (the inner `.opacity`) with the same transaction animation, its
  delay included, so "0 for 85 % of 0.1 s" drew a 0.1 s fade from ~0.18 s into the 0.3 s rotation.
- Fix (18620ed): plain `.opacity(hide ? 0 : opacity)` with `RefreshResizeReveal.afterTransition =
  .linear(duration: 0.15).delay(0.3)` set by `.transaction`; `RefreshRevealFade` removed. Semantics of D66 kept
  (hidden while a resize that began with nothing visible is open; shown at once when drawn frame by frame; a resize
  that closes undrawn reveals with its own animation): only the reveal's curve and timing changed.
- Tried: 0.3 s fade from 0 (e03) no over, long missing; 0.6 s (e06); delay 0.4 (p40) missing 27/43/32/36.

## C (LOW) gate reads the latched group
`RefreshGroupLatched` hands the latched `RefreshIndicatorGroup.Kind` to the boxes; D66's gate is `kind == .none`.
Test `RefreshIndicatorLayerTests.theFifteenIndicatorGroupIsOnlyUnderAHeader` reads `notes["refresh.d66"]`; the
old live gate failed both forced cases.

## D lanes (holdgap: inPlace/judged, over, missing, off; overlay: drawn/judged, maxStep; probe1 for headers)
Recording validity: gaps3.py (gap > 0.1 s with > 0.5 % change inside a stimulus segment). Invalid, rerun: s175
height04-vbottom (233-234, 0.25 s), s27f height04-hbottom-forced (351-352), height04-vbottom-forced (289). Systematic
(also at a19ea0f / 8f902f4): 17.5 rotations' sparse frames, the height04-hbottom 0.3 s / 2 % pause at its first
segment's start, launch / teardown, the hbottom setup jump (62.6 %).
- 0 frames over (opaque or translucent) in every scenario of every lane. A wide translucent check (no 120 pt limit)
  on the 4 forced rotations: 0 probe frames (its one hit: the status bar over a magenta stripe, rotate-hbottom 175).
- Forced rotations (top / bottom / leading / trailing), a19ea0f -> now: over 0/0/4(tint)/0 -> 0/0/0/0; off 0/3/3/3
  (maxDev 0.5/205/12.4/13.2) -> 0 (maxDev <= 0.59); missing 7/15/10/9 -> 23/30/23/24 (hidden through the rotation
  back, opaque 0.17-0.18 s after it lands: reveal.py). Overlay rotation 115/115 -> 83/83, 0 missing, step 17.6.
- Everything else matches a19ea0f within run-to-run noise on all 3 lanes; pre-existing: the resize scenarios'
  missing / off (height04-hbottom 66 / 10, vbottom 58-60 / 10, width horizontal 75-79 / 18, maxDev ~8 pt: the gap
  beyond the shrinking view, item 21), header probe1 (hold miss 1-2 on .openGap / .stretch rotations, as before).
- 17.5 height04-hbottom-hoverlay: a19ea0f's run was invalid (4.7 s gap; step 420); now 149/149, step 11.3.

## E suites
17.5: 27 Refresh/Header/Indicator suites, 258 tests, green, 9 known issues. 27.0: full unit suite 795 tests / 77 suites green, 9 known issues, 0 feedback-loop warnings (covers the 27 area suites).

## Open
- iPad rotations last 0.4 s: the 0.3 s delay would start the fade 0.1 s before one lands (not measured, no iPad lane;
  0.4 s costs 4-14 more missing frames on iPhone).
- The resize scenarios' off 10 / 18 frames (~8 pt) at the window base are pre-existing (8f902f4, a19ea0f).
