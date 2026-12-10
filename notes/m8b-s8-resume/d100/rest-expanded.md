# rest-expanded: `.collapse(rest: .expanded)` (Orchestration item 68, D108) — agent d100-rest-expanded, 2026-12-10
Branch claude/d100-rest-expanded from f1c19fb. The lost attempt's draft is in rest-expanded.lost-draft.md (superseded: its
"overflow by less than the travel returns to the content's end" is contradicted by G0b below; the keepsBounce latch and the
resize resume of its section 2 were built).

## 1. G0b: UIKit's large title by content length (27.0 and 17.5, rex-g0b27.full.log / rex-g0b175.full.log / rex-e27b.full.log)
Page: `-ZTronShortHost uikit` (UITableViewController, large title), `-ZTronG0Overflow <pt>` = the content's own range after the first
layout, `CADisplayLink` curve per lift. Rows are the rest after each gesture (bar height / offset), lift = offset@velocity.
| content | gesture | rest 27.0 | rest 17.5 | settle (s) |
|---|---|---|---|---|
| fits (3 rows) | 300 held, 30 held, 50 lifted, fling, 26 held 1 s, slow 20, slow 40 | bar 106 / y -168 (expanded) | bar 96 / y -149.7 (expanded) | 0.565-0.657 (velocity lifts), 0.13-0.18 (slow) |
| N = 20 | the five fast gestures | bar 54 / y -116 (collapsed, 52 pt, beyond the content's end) | bar 44 / y -97.7 | 0.566-0.648 |
| N = 20 / 45 | slow 20 (lift at 20 pt, 36 pt/s) | expanded | expanded | 0.31-0.34 |
| N = 20 / 45 | slow 40 | collapsed | collapsed | 0.15-0.17 |
| N = 45 | the five fast gestures | collapsed | collapsed | 0.565-0.634 |
| long (40 rows) | fast gestures | scrolls on (y 50-367 after momentum), no snap | y 69-385 | 1.8-2.0 |
| long | slow 20 / slow 40 | expanded / collapsed | expanded / collapsed | 0.31-0.33 / 0.15-0.17 |
| plain UITableView (no large title) | slow 20 / 40 | n/a | n/a | 0.365 / 0.416 (27.0) |
Peak travel through the title's 52 pt range is 1:1; past it the S6 rubber band (a 300 pt held drag: lift at +2 pt on 27.0, +20 on 17.5).
Reading: fits -> always expanded; any overflow -> the nearer end, velocity-aware (a flick up collapses); long content scrolls and
the library's equivalent of the title's slow-lift snap is the header's `snap:` (item 94). The slow quick settle (0.13-0.18) is the
title's own snap: a plain table settles slow lifts in 0.37-0.42 s, like ours (item 93).

## 2. Design as built
`fingerHolds` (plain flag: set at a sequence's first event / `beginTracking`, cleared by `liftingFinger` (endDrag, endCaughtTouch),
`endTracking`, `endFingerHoldIfIdle` (pinch end, zoom-bounce settle, cancel)). `ZTronScrollState.motionReach` (the solver geometry's
reach): `HeaderMath.reach` unless `rest == .expanded`, not held, and the content's own range <= 0.5 pt at the presentation zoom.
Everything that draws or reports keeps `HeaderMath.reach` (so the picture is a function of `o'` alone across the lift). Lift:
`liftingFinger` re-reads `boundsY` with the drag's bounce flags, so `ReleaseSolver` rule 1 springs back from where the finger left
with the pan's last velocity. `snap`: `HeaderSnapBehavior` accepts `.expanded` like `.nearestEnd` (over 0 < N < E the nearer end,
velocity-aware; over fits the bounds are [0, 0]: rest). Commands / `snapHeader` clamp to rest over fits at rest, reach the travel
while held. `.headerFollows`, `.stretch`, a refresh hold (rest = the hold's), banner / no band (inert) covered by
HeaderRestExpandedTests. Switches: `.collapse <-> .expanded` need no latch (same drawn picture); `.bounce -> .collapse(...)` away from
rest keeps `.bounce`'s picture and range (`HeaderMetrics.keepsBounce`, ended by `releaseLiftLatch` at rest, at the next touch or
command); `.collapse -> .expanded` while collapsed opens on the change's curve (hosted row); a resize that stops the spring-back
resumes it (`latchedSwitchTarget`, `.expanded` and nothing holding).

## 3. Results
- Unhosted (HeaderRestExpandedTests, 12 rows x 2 paths) and hosted (HeaderRestExpandedHostedTests: release without a jump or a
  body, animated switches, viewport change mid spring-back) green on 27.0; hosted 17.5 green (one forced row load-voided once).
- Seam lab (scripts/seam, 27.0 and 17.5, drag and fling, `-ZTronSeamFittingScroll expanded`): the drag-up / release phases keep
  |gap| and |overlap| <= 0.5 pt (follows and follows+stretch); the larger gaps (134 / 70 pt) are the pull-down's open gap of
  `.preserve` (by design; `.collapse` has none only because it rests collapsed); `.topAligned` 58 pt overlap as `.collapse`'s.
  The header's largest 60 Hz step (42 pt) is the spring's first frame from a 400+ pt rubber band (0.07 of the change).
- UI (27.0): testExpandedMatchesTheLargeTitleOverContentThatFits green: collapse reached within 2.6 pt of UIKit, rest exact,
  settle within 0.03 s for the five velocity gestures (0.598 / 0.595 / 0.598 / 0.733 / 0.565 vs UIKit 0.616 / 0.584 / 0.584 / 0.7 /
  0.567); slow lifts 0.412 / 0.443 vs 0.133 / 0.183 (item 93, reported not asserted).
- 0 px: 12 PNGs of the scroller (bounce / collapse / anywhere x rest, drag 100, Bottom, Top) byte-identical against f1c19fb; content.body
  0 and header.builder identical; header.frame differs by timing (55 v 54, 23 v 18).
- Cost (27.0 p Debug, one batch set, 16 valid pairs per speed, loads <= 29.1; configs X `.expanded`, C `.collapse`, B `.bounce` on D;
  T `.bounce` on f1c19fb; short content, follows, 2 rows; rep 0 dropped): see rex-cost-verdict.txt. B vs T: frame median +14 % n
  (10/16, p .23) / +6 % f, p95 -0 % n / +1 % f (p .105), start row -1 % n / -1 % f ... no sign test below p .1, strict rule (pooled
  median <= ref) FAIL on the medians. X vs C: n median +23 % (13/16, p .011), p95 +4 %; f -6 % / -1 %. X vs B (same release motion):
  n +13 % median (p .40), p95 -2 %, start row -12 %; f 0 % / -9 %.

- Suites: see docs/progress/M8b-rest-expanded.md (hosted 27.0 / 17.5, UI 58/58 x3 lanes, 23/23 on 18.6 and 26.5).
