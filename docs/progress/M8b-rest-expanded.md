# M8b-rest-expanded handoff · 2026-12-10 · Opus 5.5 workflow subagent
Status: done for the library, the unhosted / hosted / UI / seam / 0 px evidence; partial — see "Tests" for the cost batch and the full suites on the final sha
Changed:
- `ScalingHeader/HeaderTypes.swift`: `ZTronHeaderFittingScroll.Rest.expanded` (DocC), `.bounce`'s text points to it, `HeaderMetrics.keepsBounce`.
- `State/ZTronScrollState.swift`: `fingerHolds` (plain flag), `motionReach` (the solver geometry's reach), `liftingFinger(_:)`, `latchedSwitchTarget` resumes an `.expanded` release a resize stopped, `releaseLiftLatch` ends both latches.
- `Gesture/ReleasePipeline.swift` (`endDrag`, `endCaughtTouch` lift the finger first), `Gesture/PanCoordinator.swift` (flag at a sequence's first event, tap / cancel / pinch end / zoom-bounce settle: `endFingerHoldIfIdle`).
- `ScalingHeader/HeaderHost.swift` (`keepsBounce` on `.bounce → .collapse(…)` away from rest), `HeaderLift.swift`, `HeaderMath.swift`, `HeaderBackdropTail.swift` (`keepsBounce` = no lift consumed, no travel), `HeaderSnap.swift` (`.expanded` is `.nearestEnd` over 0 < N < E).
- docs: SPEC S10, Orchestration item 68 / D108 / items 93-96 / STATE row.
- Demo: `short.scroll` Expanded, `-ZTronShortScroll expanded`, `-ZTronSeamFittingScroll expanded`, G0b (`-ZTronG0Overflow`, `-ZTronG0Large 0`, per-lift curve), `-ZTronShortCurve 1`.
Decisions: the rule is "`.collapse` while a finger holds, `.bounce` at the lift" with a plain flag, so the lift writes nothing and the drawn picture is a function of `o′` alone; G0b showed UIKit snaps the title to its nearer end when the content overflows at all (20 / 45 pt), so `.expanded` is `.nearestEnd` there and only content that fits is "always expanded" (the lost design draft's "return to the content's end" was wrong).
Open: items 93 (slow short release 0.41 s vs 0.13-0.18 s), 94 (long content snap = header `snap:`), 95 (not run), 96 (non-default change).
Next: item 93's faster spring under the 250 pt/s gate; decide item 94; real iOS 15 / 16 devices.
Tests: see "R/d100/rest-expanded.md" and the lists below.
