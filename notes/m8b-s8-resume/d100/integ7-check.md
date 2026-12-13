# d100-integ7-check (adversarial check of the fold candidate), 2026-12-13

Written by the orchestrator from the step's structured result (run wf_3f455291-761, agent a4e8226c6b1d49b6e, Sonnet 5.5): the step returned its result but wrote no notes file. Verbatim below.

- sha: c90382f3492c370da484978a1695f0a5445b8181
- go: False

## F1 (should-fix)

Claim: The verify's go=false stands. Its two blockers are the unmet strict A9 (b-prime) cost rule and C2 not run. No must-fix defect was found.

Evidence: I read the verify result. Its sha deviation is fine: git diff --name-only 3ac6395 c90382f and afd417b c90382f both list only Orchestration.md, docs/progress/M8b-integ-7.md and STATE.md. Library scope grep on c90382f found no UIKit, AppKit, CADisplayLink, NSClassFromString or perform(Selector) outside Gesture/UIKit. The added Sources lines show no new reflection or private API. I did not run scripts/check-uikit-scope.sh myself.

## F2 (should-fix)

Claim: The task's premise that item 78's cut removes D100's per-frame work is wrong. No cut exists on this branch.

Evidence: The d100-cost78 handoff says no cause was found and the library is unchanged. holdsLiftLatch was never applied. The ITEM 78 CHECK (F2) found a track() delta of only 0-3 us, so the snapshot()-copy candidate is unsupported. I recomputed no lane's decision from raw data. I relied on the check's recomputation (n start row D>T in 83/139 pooled pairs, one-sided p .0135). The cost verdict should say 'small residual of about +0.1 to +0.4 ms at the start frame at n, cause unattributed', not 'not reproduced'.

## F3 (should-fix)

Claim: FirstUseWarmTests.anAppearTimeAnimatedScrollWithTheSafeAreaRunsFromTheRestingTop is unstable on the fold candidate. The verify's 'flaky test' class (item 106) is plausible but unproven, and it is not a pure bound-at-peak problem.

Evidence: I ran FirstUseWarmTests alone on 27.0 at c90382f (worktree, private device, 6 tests). The suite failed with 5 issues in 3 of 8 cases, all with a header: preferred header setContentOffset, forced header scrollTo (twice, plus a seam-count issue) and forced header setContentOffset. Host load rose to 34-69 during the run. The preferred case shows a sampler stall of 19 frames with 35 samples, so it is load starvation. The forced scrollTo case had only 28 samples (xs.count > 40 failed) and a 16-frame interval. The forced setContentOffset case shows max step 0.100 of the change with a longest interval of 2 frames, which sits on the bound at the spring's peak. A failure rate this high at this load cannot gate a fold. The row exists only in this chain (item 64's fix, 07b9775), so no tip run is possible. I did not isolate whether any single step is a real double step. The test's frame-counting and bound need hardening, or the row needs a load guard.

## F4 (note)

Claim: Revert demonstration for item 83 (a): the probe goes red without the fix.

Evidence: In a scratch worktree at c90382f I reverted the Sources part of c8d6c61 (adoptLatches) and ran SeamProbeTests on 27.0. aChangeInsideAnOpenResizeClampsNoFrameEarly .simultaneous failed on both paths with 4 issues: header step (hd.maxStepFraction > 0.25) and seamsWithin on preferred and forced. This is at the cause. I did not revert any second fix. Item 74 (pinDrawnResidual) reproduces only on 17.5, and I did not run it.

## F5 (note)

Claim: SeamProbeTests.aCommandMadeInsideATickDrawsNoEnd (item 84's tick fix) went red once in my reverted-83 run, so it is a load flake.

Evidence: preferred .endAnimation, early < 150 + 0.2*(700-150) + 20 failed at SeamProbeTests.swift:83. My revert did not touch that code (it was the 83 (a) revert only). I did not re-run it on the unreverted tree or the tip. The verify did not report this row red. Treat it as a flaky row under load, to be confirmed.

## F6 (note)

Claim: D113 / item 94 code review.

Evidence: HeaderSnap.swift and ReleasePipeline.swift implement SPEC S10's .expanded text. snap: .disabled with rest == .expanded snaps to [0,1] over long content. A release below 250 pt/s inside the open band is judged at the lift and starts from velocity 0. Cost is one check per lift, and the default path (.bounce, no header) returns nil before it. SPEC S10 (docs/SPEC.md lines 574, 755-778) mentions .expanded. I did not re-read the G0b / G0c tables against the code, and I ran no .expanded rows.

## F7 (note)

Claim: Not done in this check.

Evidence: I did not re-run the full hosted lanes, the demo UI lanes, the cost batches on the exact sha or 17.5. I did not re-run the doubtful reds (HeaderSafeAreaInset, HeaderUITests item 109) on the tip. I did not review the DocC text or S4 by reading code beyond the counters the verify reports. I did not run items 64 / 65 beyond FirstUseWarm.

## Reran

On the exact sha c90382f in a scratch worktree with a private 27.0 device: (1) FirstUseWarmTests alone, which failed with 5 issues in 3 of 8 cases under host load 34-69. (2) SeamProbeTests with c8d6c61's Sources reverted, which showed the item 83 (a) probe red on both paths. No other lanes were run.

## Cleanup

Deleted my simulator (d100r2-ichk7-27), my DerivedData folder and the scratch worktree s13/ichk7. Nothing was committed, pushed or merged. git status is clean.
