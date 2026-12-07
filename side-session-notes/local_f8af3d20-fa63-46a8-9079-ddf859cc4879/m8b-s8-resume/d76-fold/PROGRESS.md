2026-11-10 09:12:38 fold builder start; tree clean at 4e47af8
2026-11-10 09:14:44 clones fold-27 F56E4FDD-DEF1-4C76-88AF-85F49AEB5EDD, fold-175 F50D4307-ED2B-4CAB-B054-4151FB6321A8
2026-11-10 09:15:07 step1 applied (HT5V Sources+HeaderUITests+doc, D11 lines reverted); hosted s1 started
2026-11-10 09:55:44 s1 hosted: 27.0 only item 44; 17.5 item 44 + HeaderFallbackSlotTests.aFitContentChangeInTheBandMovesWithTheCommit forced q0.5 (1 issue) -> rerun alone
2026-11-10 10:00:11 step1 committed 0ce0213
2026-11-10 10:01:08 step2 applied (D11 lines + cost5-C comments + tests/hooks from 11e31f8 + SPEC/Orchestration); hosted s2 started
2026-11-10 10:32:09 step2 committed c4f4e3d; 17.5 77/77, 27.0 green after HeaderFittingContentTests rerun (2 curve rows at load 40+)
2026-11-10 10:32:27 step3 applied (git diff c19ea29 dc0e8fb -- Sources Tests)
2026-11-10 10:32:52 s3 hosted full ZTronScrollViewTests on 27.0 then 17.5 started; scope gate 0 violations
2026-11-10 11:09:55 s3 27.0 full hosted 932/90: only items 44, 54, load-flaky parallax
2026-11-10 11:45:43 s3 17.5 full hosted 932/90: only items 44, 54; step3 committed 0d796b1
2026-11-10 11:45:51 dd-host removed; UI lanes 27, 175, 27f starting (lock)
2026-11-10 11:58:01 ui1 27.0: 38 tests, 3 HeaderUITests pixel rows red (appbanner edge nil) -> fold-27 clone was in DARK mode (UserInterfaceStyleMode 2, cloned from shared device); set to light (1) for 27f and a 27.0 re-run
2026-11-10 12:17:05 ui1 17.5: 38 tests, 1 red PanUITests.testControlsUsable (text field value 'Text' after typeText 'a'); 27f lane running
2026-11-10 12:28:44 ui1 27f (light clone): 38/38. Re-runs: 27.0 HeaderUITests (light), 17.5 testControlsUsable x5
2026-11-10 13:02:16 ui2 27.0 HeaderUITests light 20/20 (dark-mode cause confirmed). ui3 17.5 testControlsUsable x5: 2 fail (typeText then 'App animations complete notification not received' 60 s; value stays 'Text'). Bisect: tip worktree
2026-11-10 13:15:19 bis-tip (4e47af8) 17.5 testControlsUsable 5/5 FAIL 'no keyboard focus' (known pre-existing, M8b-s7/s8 handoffs). Fold: focus reached, then app never idles 60 s after typeText (2/5 fail). Bisect 6dfc6f4 (step2) and 0ce0213 (step1), 3 iterations each
2026-11-10 13:41:43 bis 6dfc6f4 (steps 1+2, no step 3): 3/3 FAIL (1 value 'Text' after a 60 s non-idle, 2 'no keyboard focus'). => testControlsUsable 17.5 is the known pre-existing red (tip 5/5); step 3 is not involved; fold HEAD 3/5 pass. Not a regression.
2026-11-10 13:52:49 bis 0ce0213 (step 1): 3/3 'no keyboard focus' = tip. Classified: pre-existing 17.5 red, D11 narrowing (step 2) lets focus land sometimes. Cleanup: bisect worktree, dd-*, clones deleted; lock released. DONE
2026-11-10 13:58:19 reviewer: rev-wt detached at HEAD 0d796b1 for an appear-time ambient scroll(to:) probe (FirstUseWarm vs CompletionObserver)
2026-11-10 13:59:00 reviewer: clone rev-fold-27 1C0CB1F8-7F12-4C91-BBA8-66E635FA407B
2026-11-10 14:01:29 reviewer: HEAD probe: appear-time ambient scroll idle at 0.05 s on both paths; later scroll animating (control). Re-run on tip 4e47af8
2026-11-10 14:03:22 reviewer: tip probe PASS (animating through 0.6 s, both paths) => HEAD regression. Bisect 0ce0213
2026-11-10 14:15:10 reviewer: 0ce0213 probe FAIL (idle y=600 at 0.05 s) => step 1. Experiment: 0ce0213 minus TransformHost FirstUseWarm onAppear
2026-11-10 14:16:31 reviewer: 0ce0213 minus TransformHost warm: probe PASS (animating) => cause = FirstUseWarm zero-duration transaction at appear. Cleanup: rev-wt, clone, dd-rev removed; probe test kept as rev-ReviewAppearScrollTests.swift
2026-11-10 14:26:33 fixer: F1/F2 fix applied (ContentWarmLeaf in FrameClockDriver, HeaderWarmLeaf in HeaderFrameModifier); FirstUseWarmTests; clones fix-27 E91AF033-37A0-4055-8DA7-3DCBE06F2297 fix-175 Device was allocated but was stuck in creation state.  Check CoreSimulator.log for more information.
2026-11-10 14:29:28 fixer: 17.5 clone stuck in creation x3 -> private simctl create fix-175d 38946418 (iPhone 15 Pro 17.5)
2026-11-10 14:35:28 fixer: f1a 27.0: FirstUseWarmTests content rows pass, header row: appear-time scroll lost under a header (tops constant 302, idle); HeaderStretchScaleTests aStretchHold...keepTextSize preferred red (worst 90). Compare fix/HEAD/tip (wt-head, wt-tip)
2026-11-10 15:10:30 fixer: cmp 27.0: content row FAILS on HEAD 0d796b1 (idle y=600), PASSES on fix and tip. Header row: appear-time scroll dropped under a header on tip, HEAD and fix (pre-existing, new open item 64; row removed). HeaderStretchScaleTests.aStretchHold...keepTextSize: tip green; HEAD red p+f; fix red p (x2). Bisect 0ce0213 / 6dfc6f4
2026-11-10 15:33:05 fixer: f13 27.0+17.5 41 tests / 7 suites: only item 44. bis 0ce0213 + 6dfc6f4 HeaderStretchScaleTests green; aStretchHold green in f13 on fix too -> order/flaky, watch full runs. Committed F1 7a89524, F3 1f11bfb
2026-11-10 15:33:42 fixer: fix-27 clone set to light; FULL hosted (no -only-testing) at 1f11bfb on 27.0 then 17.5 started
2026-11-10 16:10:37 fixer: FULL hosted 27.0 at 1f11bfb: 933 tests / 91 suites, 34 issues (11 known): items 44 (p+f q0.5), 54 (forced), load-flaky parallax (bodies), ContentAnimationTickTests.rowChangeTicks preferred .slideBehind 4 cases stalled (uval 5/10; known pre-existing stall class, M8b-s8-s8.md:102). load 1.7 -> 50
2026-11-10 16:36:49 fixer: FULL hosted 17.5 at 1f11bfb: 933 / 91, 24 issues (8 known): items 44, 54 (p+f), rowChangeTicks preferred .slideBehind stall, NEW vs builder: HeaderStretchContentTests.aSwitchDuringAFingerPullKeepsTheSeam p, HeaderFittingContentTests.aStretchingHeaderFollowsRowChangesAcrossTheKink p keepTextSize. Comparing 4 suites on 17.5: fix vs 0d796b1
2026-11-10 16:57:27 fixer: 17.5 4-suite compare (HeaderStretchContent, HeaderFittingContent, ContentAnimationTick, HeaderStretchScale; 41 tests): fix 41/41, 0d796b1 41/41 -> the full-run extras are order/load flaky. UI lanes 27, 175, 27f (full demo UI) starting under lock
2026-11-10 17:55:23 fixer: UI full 27.0 at 1f11bfb (light clone): 207 tests, 5 skipped, 0 failures, 3335 s, load 22 at start
2026-11-10 18:48:30 fixer: UI full 17.5: 207 tests, 5 skipped, 2 failures = the 2 known (PagerUITests.testPagerArbitration, PanUITests.testControlsUsable 'Text'), 2562 s, load 17.5 at start
2026-11-10 19:39:06 fixer: UI full 27.0 forced: 207, 25 skipped, 0 failures. Docs committed 9cf8553. Cleanup: clones fix-27 / fix-175d deleted, dd-fix removed, wt-head / wt-tip removed, UI lock released. DONE
