# M8b-d100-expanded94 handoff · 2026-12-12 · Sonnet 5.5 workflow subagent
Status: done (branch `claude/d100-expanded94` from bc363f1; nothing pushed or merged). Item 94 built as D113 (the user's ruling "(B) .expanded snaps").
Changed:
- `ScalingHeader/HeaderSnap.swift`: `HeaderSnapBehavior` also applies for `rest: .expanded` + `snap: .disabled` over long content (no `binds` needed); `gated`, `judgedAtTheLift`, `gateVelocity` (250 pt/s).
- `Gesture/ReleasePipeline.swift` (`endDrag`): passes origin and velocity to the snap; a gated slow lift inside the band starts from rest (velocity 0 -> the plain spring).
- DocC of `Rest.expanded` and `withScalingHeader`'s `snap:`; SPEC S10.
- Demo/tests: G0c (`ShortCollapseUITests.testG0cUIKit…`, `testExpandedSettlesLikeTheLargeTitleOverLongContent`, `-ZTronG0Refresh`), `-ZTronShortNoHeader` and a "none" row in `D108DefaultPathUITests`; unhosted + hosted rows in `HeaderRestExpanded*Tests`; `HeaderFittingContentTests.Setup.snap`.
Decisions: D113 (ruling verbatim in Orchestration). Where UIKit differs from the wording, follow UIKit: a release gate of about 250 pt/s (G0c: 177 pt/s lift returns expanded, 284 pt/s scrolls on, a 244 pt/s lift at 50 pt snaps collapsed). First build projected a 60 pt/s lift past the middle (collapsed); a velocity-less retargeted decay crept 22 pt in 2.1 s; both fixed by the gate + a zero start velocity. A slow lift from outside the band keeps the projected rest (rest inside the band ended 4 pt short: fixed by judging at the lift only when the finger left inside the band).
## Reference (G0c, UIKit large title over 40 rows; 52 pt range; 27.0 bar 106 -> 54; 17.5 96 -> 44; with and without a UIRefreshControl: identical)
| gesture (lift offset @ velocity) | UIKit rest | UIKit settle (s) | ZTron rest | ZTron settle (s) |
|---|---|---|---|---|
| slow 10 / 20 / 26 pt (-52 / -36 / -36 pt/s) | expanded (26: 17.5 collapsed, tie) | 0.27 / 0.32 / 0.35 | expanded | 0.44 / 0.53 / 0.55 |
| slow 30 / 40 / 48 pt | collapsed (52) | 0.20 / 0.17 / 0.08 | collapsed (52) | 0.53 / 0.46 / 0.34 |
| 20 pt at 100 / 200 pt/s | expanded | 0.33 | expanded | 0.53 |
| 20 pt at 300 / 400 pt/s (lift -284 / -344) | scrolls on (off 175 / 226) | 1.65 / 1.82 | scrolls on (160 / 181) | 1.65 / 1.72 |
| fast flick up | scrolls on (958) | 2.43 | scrolls on (967) | 2.46 |
| flick up 600 pt/s | scrolls on (362) | 2.0 | (351) | 2.03 |
| flick up 300 pt/s (UIKit lift -244, under the gate) | collapsed 52 | 0.03 | scrolls on (187) | 1.65 (estimate difference, item 126) |
| flick down 500 pt/s from collapsed | expanded | 0.65 | expanded | 0.70 |
| slow down 20 / 40 from collapsed | collapsed | 0.0 / 0.20 | collapsed | 0.88 / 0.43 |
| rubber band: held 100, flick; pull to refresh; pull from inside the travel | expanded | 0.58 / 0.70 / 0.60 / 0.57 | expanded | 0.58 / 0.73 / 0.62 / 0.56 |
| held 26 / 40 (XCUI hold = event-free pause) | UIKit flings (collapsed, 220) | | rests (D49) | |
Same rests on 27.0, 27.0 forced, 17.5 (rows slow10-48 compare; slow26 and flickUp300 reported, held reported).
## Tests (commits 4e2355c, e714233 + docs)
- scripts/build.sh green; check-uikit-scope 0 violations.
- Hosted 27.0 and 17.5: 37 suites, 364 tests (Header*, HeaderFitting*, HeaderRestExpanded*, InteractionGate, Refresh*, ScrollTo, SeamProbe): only known reds (27.0: item 44 `aRuntimeOverflowChangeFollowsTheSameSequence`, `anAnimatedWidthChangeAtHalfCoverKeepsTheParallax`; 17.5: item 44 and the known `HeaderStretchContentTests.aSwitchDuringAFingerPullKeepsTheSeam`). SeamProbeTests green on 18.6 and 26.5.
- New rows: unhosted `longContentSettlesAtTheNearerEndAtASlowRelease` (7 points x 2 paths, with |step| <= half the change per frame), `longContentFlicksAreVelocityAware`, `theGateJudgesASlowLiftWhereItLeavesNotWhereItWouldCoast`, `aSlowLiftFromOutsideTheBandNeverRestsInsideIt`, `anExplicitSnapOverridesTheSettleOverLongContent`, `theOtherOptionsRestWhereReleasedOverLongContent`; hosted `aReleaseInsideTheTravelOverLongContentSettlesAtTheNearerEnd` (seam <= 1 pt, no step of half the change, content body 0, header.builder 0; seam measured -0.17...0.17, max 60 Hz step 0.09 of the change) and `anExplicitSnapAndTheOtherOptionsDecideOverLongContent`.
- Red without the change (scratch revert of the `.expanded` guard, uncommitted, reverted): unhosted 52 issues on 27.0 (settle rows 27, flicks 2, gate 2, outside-band 2, explicit snap 2) and hosted `aReleaseInside…` 4; the UI row fails at slow10 (`rests at the large title's end`). The `theOther…` and hosted explicit-snap rows pass either way by design (they pin unchanged behaviour).
- Demo UI 27.0, 27.0 forced, 17.5: ShortCollapseUITests + HeaderUITests (+ D108DefaultPathUITests on 27.0 both paths) green (46 / 46 on forced and preferred 27.0, 17.5 RC 0).
- A2: D108DefaultPathUITests PNGs (bounce / collapse / anywhere / no header; rest, drag 100, bottom, top) byte-identical against bc363f1 (+ the same demo files): 16 / 16 on 27.0 preferred and 16 / 16 forced.
Open: items 126 (differences from UIKit: settle times, outside-band tail, velocity estimate at the gate, tie, XCUI holds), 127 (not run / gate scope). Item 68's cost verdict waits for d100-cost78. Default-path timing belongs to d100-cost78.
Next: d100-cost78 (re-baseline against the tip), then the verify and fold.
