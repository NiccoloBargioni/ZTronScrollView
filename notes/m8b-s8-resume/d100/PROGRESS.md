2026-11-10 13:55:50 d100-build: start, worktree created at 0d796b1
2026-11-10 13:57:15 d100-build: step 1 SPEC/Orchestration committed e4eefe1; D100 free (no D1xx in git log --all / refs md)
2026-11-10 13:59:21 d100-build: step 2 physics committed 7485edd, physics 123/123 (19 suites)
2026-11-10 15:13:04 d100-build: step 3 library committed 7fe2ea2 (HeaderFittingScrollStateTests 29 x 2 paths green on 27.0)
2026-11-10 15:13:04 d100-build: hosted suite HeaderFittingScrollHostedTests written; fixes found by it: slow-path intent lift at drawn insets, .uikit hold close travel write, backdrop tail offset, fittingScroll transaction ticket, keepsLiftConsumed latch
2026-11-10 17:39:32 d100-build: hosted commit a44c8b4, docs ef9ad8b; full hosted 970/92 27.0 + 17.5 (known reds; 27.0 order-dependent endRefreshing .followsUIKit, green alone); simulators and derived data deleted
2026-11-10 17:41:47 d100-ui: start; base ef9ad8b; lane lock held by d76-fold fixer; writing demo + ShortCollapseUITests
2026-11-10 19:39:31 d100-ui: r1-27 lane got the lock 19:39 (ShortCollapseUITests first run)
2026-11-10 20:00:10 d100-ui: demo + ShortCollapseUITests committed 7b1da14; 27.0 20/20 (r1 17/20, r2 fixes 7/7)
2026-11-10 20:15:28 d100-ui: ShortCollapseUITests 27.0 forced 20/20
2026-11-10 20:41:12 d100-ui: ShortCollapseUITests 17.5 18/20 (T8/T20 header.builder runs per parent rebuild, R7: assertions bounded per rebuild), 18.6 20/20
2026-11-10 20:57:32 d100-ui: 26.5 20/20; 17.5 T8/T20 rerun 2/2 -> all five lanes 20/20; seam lanes started
2026-11-10 21:31:41 d100-ui: FIX openHold keepTravel (hold begin while collapsed, .headerFollows, 30 pt step for the whole hold) 5d08847; hosted 27.0 151/9 suites green
2026-11-10 21:39:24 d100-ui: seam lab 14 scenarios x 27.0 / 27.0f / 17.5: seam <= 0.5 pt except by-design (pinned layout gap, openGap pull, past-E band), app-driven max vsync step <= 0.10 of the change; 27.0 hold pre-fix 30 pt (fixed 5d08847, 27f/17.5 0)
2026-11-16 11:31:28 d100-ui2: start (resume of d100-ui); branch 9035d46; deleted leftover d100-u-fix-175, d100-reg-27
2026-11-16 11:32:47 d100-ui2: step 1 chain started (pid 62171): ShortCollapseUITests s-27, s-27f, s-175, s-186, s-265 at 9035d46
2026-11-16 11:40:21 d100-ui2: step 1 chain restarted (pid 65376; the first start waited at the build gate with its own device counted: the build gate now excludes my booted lane device)
2026-11-16 11:56:07 d100-ui2: lane s-27 (rc 0 at 9035d46): Executed 21 tests, with 0 failures (0 unexpected) in 824.235 (824.269) seconds
2026-11-16 12:12:41 d100-ui2: lane s-27f (rc 65 at 9035d46): Executed 21 tests, with 1 failure (0 unexpected) in 827.922 (828.004) seconds
2026-11-16 12:26:02 d100-ui2: lane s-175 (rc 0 at 9035d46): Executed 21 tests, with 0 failures (0 unexpected) in 676.468 (676.485) seconds
2026-11-16 12:27:06 d100-ui2: started t10f-27 (pid 92330) and cost lane c27 (pid 92331)
2026-11-16 12:37:48 d100-ui2: T10 forced re-run alone x3: 1 of 3 red (compress/top this time, header.builder 1 at the rotation; load 5 -> 256 by the end, PerfPowerServices spike); diag lane diag-27f (pid 98891, scratch wt-diag: _printChanges in ZTronScrollView / ScrollContainer / HeaderOverlay / HeaderHost / ShortZTronScreen) queued
2026-11-16 12:43:08 d100-ui2: lane s-186 (rc 0 at 9035d46): Executed 21 tests, with 0 failures (0 unexpected) in 702.198 (702.222) seconds
2026-11-16 12:54:57 d100-ui2: cost lane c27 stopped before its first batch (no device, no lock held): the T10 fix will change HEAD; the cost lanes run at the final HEAD
2026-11-16 12:58:40 d100-ui2: T10 cause (diag): early environment changes re-ran the container (_envConfig changed), then both header slots (@self changed) and, in some processes, HeaderHost (@self changed: the inline HeaderSpec compared unequal in the byte-compare window, D43); fix in scratch wt-fix (HeaderSpecBox: the slots hold pointers only) + HeaderSlotInputTests; hosted fix-27 queued (pid 7812, 27 suites)
2026-11-16 13:02:44 d100-ui2: lane s-265 (rc 0 at 9035d46): Executed 21 tests, with 0 failures (0 unexpected) in 719.992 (720.011) seconds
2026-11-16 13:05:30 d100-ui2: chain1 done at 9035d46 (s-27 21/21, s-27f 20/21 T10, s-175 21/21, s-186 21/21, s-265 21/21); G0 65092b9 + fix c9ae40a committed on wt-fix (detached, tree a92d9af); chain3 started (pid 9974) from wt-fix: f-t10f (T10 x6 forced), f-27f, reg-27 (+ShortCollapse, G0), seam-27h, reg-175, f-186, f-265
2026-11-16 13:13:18 d100-ui2: lane f-t10f (rc 0 at c9ae40a tree a92d9af): Executed 6 tests, with 0 failures (0 unexpected) in 228.217 (228.236) seconds
2026-11-16 13:13:58 d100-ui2: f-t10f (T10 x6, 27.0 forced, c9ae40a tree a92d9af) 6/6, header.builder 0 in all 36 readouts; cost lanes c27 (pid 14104) and c175 (pid 14105) started from wt-cost2 (c9ae40a + cost scratch)
2026-11-16 13:30:16 d100-ui2: lane f-27f (rc 0 at c9ae40a tree a92d9af): Executed 21 tests, with 0 failures (0 unexpected) in 850.125 (850.196) seconds
2026-11-16 13:51:46 d100-ui2: hosted before-27 (wt-diag 9035d46+diag): ✔ Test run with 5 tests in 2 suites passed after 10.220 seconds.
2026-11-16 13:51:59 d100-ui2: fix-27 hosted (c9ae40a, 27.0, 27 suites, 253 tests, started at load 296, suites interleaved): 35 issues incl. 12 known; reds: my env-change test (12, double-tap flip changes structure: test corrected, uncommitted), items 44 / 65, load-flaky parallax, and three to re-run alone (endRefreshingWhileCollapsedMovesNothing preferred followsUIKit header +30 pt kept; theSeamHoldsThroughTheLiftKink preferred preserve max step 0.415; anAnimatedOptionChangeMovesTheContentOnly preferred 13 frames in 0.5 s): rerunchain pid 33993 after unitchain
2026-11-16 13:59:34 d100-ui2: cost lane c175 batch 1-4 rc 0 (106 runs)
2026-11-16 14:04:34 d100-ui2: hosted fix2-27 (wt-fix): ✘ Test run with 7 tests in 2 suites failed after 11.792 seconds with 5 issues.
2026-11-16 14:23:38 d100-ui2: hosted fix3a-27 (wt-fix + printing probe): ✘ Test run with 7 tests in 2 suites failed after 10.289 seconds with 1 issue.
2026-11-16 14:31:47 d100-ui2: lane reg-27 (rc 0 at c9ae40a tree a92d9af): Executed 69 tests, with 0 failures (0 unexpected) in 1807.997 (1808.119) seconds
2026-11-16 14:36:02 d100-ui2: hosted before3a-27 (wt-diag 9035d46 + inert diag + printing probe): ✘ Test run with 6 tests in 2 suites failed after 14.068 seconds with 11 issues.
2026-11-16 14:40:47 d100-ui2: hosted fix3b-27 (wt-fix + printing probe): ✔ Test run with 7 tests in 2 suites passed after 17.735 seconds.
2026-11-16 14:45:44 d100-ui2: hosted before3b-27 (wt-diag 9035d46 + inert diag + printing probe): ✘ Test run with 6 tests in 2 suites failed after 15.417 seconds with 3 issues.
2026-11-16 14:47:00 d100-ui2: fix amended 6f18e00 (tree f910f57; c9ae40a's library minus its DEBUG container counter; tests: HeaderSlotInputTests cold-round builder check + per-case warmed content types, HeaderPullBehaviorTests warm-up + builder counted in itself). Diagnosis: at 9035d46 fresh 2-suite processes ran the builder at 4 of 4 pull-twin changes (preferred, both modes) in 1 of 3 processes, layout guard red in 3 of 3; at the fix builder 0 in 3 of 3; content first-use re-runs at both (D43). fix3b green. W fast-forwarded to 6f18e00; hchain pid 69141 (rr1/rr2 27.0, fixs-175, fix-175, fix-27b)
2026-11-16 15:03:22 d100-ui2: hosted rr1-27 (wt-fix 6f18e00): ✘ Test run with 10 tests in 1 suite failed after 269.896 seconds with 3 issues (including 1 known issue). [LOCKED 14:47:43 load 25.32]
2026-11-16 15:10:44 d100-ui2: hosted rr2-27 (wt-fix 6f18e00): ✘ Test run with 28 tests in 1 suite failed after 335.077 seconds with 2 issues. [LOCKED 15:03:22 load 5.68]
2026-11-16 15:11:46 d100-ui2: hosted fixs-175 (wt-fix 6f18e00): ✔ Test run with 7 tests in 2 suites passed after 17.709 seconds. [LOCKED 15:10:44 load 13.93]
2026-11-16 15:23:03 d100-ui2: cost lane c27 batch 1-4 rc 143 ( runs)
2026-11-16 15:26:46 d100-ui2: c27 batch 1-4 timed out at 50 min under load bursts (103 of ~104 runs, kept: c27-b1.full.log saved from the temp log); both cost lanes restarted for reps 5-16 with BATCHMAX 4800 (c175 pid 88739, c27 pid 88928)
2026-11-16 15:51:08 d100-ui2: hosted fix-175 (wt-fix 6f18e00): ✘ Test run with 253 tests in 27 suites failed after 1577.319 seconds with 12 issues (including 8 known issues). [LOCKED 15:14:16 load 21.76]
2026-11-16 16:19:49 d100-ui2: hosted fix-27b (wt-fix 6f18e00): ✘ Test run with 253 tests in 27 suites failed after 1588.205 seconds with 20 issues (including 12 known issues). [LOCKED 15:51:08 load 5.96]
2026-11-16 16:23:45 d100-ui2: cost lane c27 batch 5-8 rc 0 (104 runs)
2026-11-16 16:29:02 d100-ui2: seam lane seam-27h: 1 scenario(s) (END hold-follows-collapsed rc 0 16:28:58 load 76.93 )
2026-11-16 16:59:43 d100-ui2: lane reg-175 (rc 0 at 6f18e00 tree f910f57): Executed 69 tests, with 0 failures (0 unexpected) in 1350.102 (1350.151) seconds
2026-11-16 17:15:05 d100-ui2: lane f-186 (rc 0 at 6f18e00 tree f910f57): Executed 21 tests, with 0 failures (0 unexpected) in 710.472 (710.496) seconds
2026-11-16 17:37:18 d100-ui2: lane f-265 (rc 0 at 6f18e00 tree f910f57): Executed 21 tests, with 0 failures (0 unexpected) in 745.531 (745.553) seconds
2026-11-16 18:02:48 d100-ui2: cost lane c27 batch 9-12 rc 0 (104 runs)
2026-11-16 18:09:34 d100-ui2: cost lanes restarted with bigger batches (fewer lock waits): c27 reps 13-19 (one batch of 7, top-up for the f rows short by the b1 timeout), c175 reps 5-17 (7 + 6); BATCHMAX 6000
2026-11-16 20:00:10 d100-ui2: cost lane c27 batch 13-19 rc 0 (182 runs)
2026-11-16 20:05:13 d100-ui2: c27 FULL (reps 1-19, 17-19 pairs per row); slide-c vs slide-b f above (p95 +11 %, sign 14/18 p=0.015; pull window med +8 % p=0.048, p95 +26 % p=0.015): attribution batch a27 queued (slide-c / slide-c without the tail leaf / slide-b, 18 reps, scratch wt-cost3)
2026-11-16 20:18:57 d100-ui2: a27 re-queued with a 4th config (slide-ck: the tail leaf re-runs, constant output) to split the leaf's run from the tail's layout; 18 reps x 2 speeds x 4 configs
2026-11-16 20:35:24 d100-ui2: cost lane c175 batch 5-11 rc 0 (182 runs)
2026-11-16 21:08:40 d100-ui2: cost lane a27 batch 1-18 rc 0 (144 runs)
2026-11-16 21:09:13 d100-ui2: a27 attribution (27.0, 18 pairs, fresh sample): slide-c vs slide-b f med +6 % (10/18 p=0.41), p95 -3 % (8/18); tail vs no tail f med -1 %, p95 -10 % (4/17): the c27 slide f p95 row (14/18 p=0.015) did not replicate: no measurable tail cost on 27.0
2026-11-16 21:32:08 d100-ui2: cost lane c175 batch 12-17 rc 0 (156 runs)
2026-11-16 21:32:56 d100-ui2: c175 FULL (17 reps). D100 rows above their reference on 17.5: slide-c vs slide-b f p95 +12 % (13/17 p=0.025), ctop-c vs ctop-b n start frame med 4.47 vs 3.58 (13/17 p=0.025). Replicate + attribution batch a175 queued (slide-c / slide-cnt / slide-b / ctop-c / ctop-b, 17 reps)
2026-11-16 22:00:30 d100-ui2: cost lane a175 batch 1-17 rc 0 (170 runs)
2026-11-16 22:01:20 d100-ui2: a175 (17.5, 17 pairs, fresh): start frame .collapse above .bounce again (slide f stL 3.54 vs 2.96, 14/17 p=0.006; without the tail 15/17 p=0.001; ctop n 4.25 vs 3.80 12/17 p=0.072): not the tail. Tail vs no tail: n med -0 %, p95 +6 %; f med +9 % (12/17 p=0.072), p95 +4 %. Hypothesis: the vertical indicator .collapse shows on fitting content (scrollable over E)
2026-11-16 22:01:58 d100-ui2: i175 queued (17.5: ctop-c / ctop-c indicators hidden / ctop-b / ctop-b hidden, 17 reps): attribution of the 17.5 start frame
2026-11-16 22:24:09 d100-ui2: cost lane i175 batch 1-17 rc 0 (136 runs)
2026-11-16 22:24:46 d100-ui2: i175 (17.5, 17 pairs): the start frame excess is the vertical indicator .collapse shows on fitting content: indicators on vs hidden under .collapse stL n 4.12 vs 3.56 (13/17 p=0.025), f 3.58 vs 3.03 (14/17 p=0.006); .collapse vs .bounce with indicators hidden: stL 3.56 vs 3.71 (6/17), 3.03 vs 3.06 (10/17), med -10 / -25 %, p95 -14 / -14 %: equal
2026-11-16 22:28:19 d100-ui2: done. Write-up d100-ui.md (HEAD 6f18e00, tree f910f57). No d100- simulators, locks, lanes, scratch worktrees or derived data left; table helpers costtab.py / runs.py copied to bin2/.
first-use 2026-11-17 13:18:41 start: branch claude/header-first-use at d41c843 (worktree S9/header-first-use/w); clones header-first-use-27 15324ECE-220D-488D-BE88-5C846494AC04 (from iPhone 18 Pro 27.0), header-first-use-175 476CF3A0-C10A-4144-AFB4-D9A6B4EF2541 (from iPhone 15 Pro 17.5)
first-use 2026-11-17 13:20:55 lock taken unit.lock (unit probe64-27) load 224.34
first-use 2026-11-17 13:23:32 hosted probe64-27 (d41c843): rc 0; ✔ Test run with 1 test in 1 suite passed after 7.163 seconds. [LOCKED 13:20:55 load 224.34 sha d41c843]
first-use 2026-11-17 13:23:32 lock released unit.lock
first-use 2026-11-17 13:27:02 lock taken unit.lock (unit probe64b-27) load 200.70
first-use 2026-11-17 13:28:35 hosted probe64b-27 (d41c843+wip): rc 0; ✔ Test run with 1 test in 1 suite passed after 7.235 seconds. [LOCKED 13:27:02 load 200.70 sha d41c843+]
first-use 2026-11-17 13:28:35 lock released unit.lock
2026-11-17 13:30:33 seams: start: worktree /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-m8-2-7-chrome-763730/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s9/d100-seams/w, branch claude/d100-seams at d41c843; probes for items 67, 71-74 written (SeamProbeTests, scratch)
2026-11-17 13:30:34 seams: took unit.lock (unit probe1-27 (27), load 394.11)
2026-11-17 13:49:15 seams: released unit.lock
first-use 2026-11-17 14:00:15 lock taken unit.lock (unit probe64c-27) load 9.46
2026-11-17 14:03:21 seams: probe lane re-queued as probe2-27: waits for procs < 3300 before the lock (13 booted simulators, 3600 procs); probes now run each case with the item 71-74 fixes off (base path) and on (DEBUG scratch switch SeamFixes, removed before the final commit)
first-use 2026-11-17 14:05:48 lock released unit.lock
first-use 2026-11-17 14:07:09 lock taken unit.lock (unit probe64d-27) load 40.41
first-use 2026-11-17 14:17:49 shut down my 17.5 clone (header-first-use-175) while only 27.0 runs; ps 3431
first-use 2026-11-17 14:21:36 hosted probe64d-27 (d41c843+wip): rc 65;  [LOCKED 14:07:09 load 40.41 sha d41c843+w]
first-use 2026-11-17 14:21:36 lock released unit.lock
first-use 2026-11-17 14:21:36 lock taken unit.lock (unit probe64d-175) load 112.91
first-use 2026-11-17 14:22:18 lock released unit.lock
2026-11-17 14:22:25 cost69: buildq: Cd built rc 0 (cut1: d41c843 + c69-cut1.patch + v patch + nohdr); Ad, Cd installed on d100-cost69-27
first-use 2026-11-17 14:41:23 requeue: probe64e chain (waiting, never locked) replaced by batch b1 (one unit-lock hold: fix64a-27/175, reg64a-27, probe64e-27/175, base64a-27)
first-use 2026-11-17 15:19:08 lock taken unit.lock (unit batch b1) load 50.07
2026-11-17 15:25:55 seams: probe lane requeued as one unit-lock hold (batch pb2: probe2-27, probe2-175, P74 on 18.6 and 26.5); library and probes type-check (build-for-testing, scratch derived data, removed)
first-use 2026-11-17 15:31:46 hosted fix64a-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 44.839 seconds with 9 issues.
first-use 2026-11-17 15:43:24 hosted fix64a-175 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 44.651 seconds with 10 issues.
first-use 2026-11-17 15:44:41 hosted reg64a-27 (d41c843+wip, batch b1): rc 65; 
first-use 2026-11-17 15:46:31 hosted probe64e-27 (d41c843+wip, batch b1): rc 65; 
first-use 2026-11-17 15:47:15 hosted probe64e-175 (d41c843+wip, batch b1): rc 65; 
first-use 2026-11-17 15:47:50 note: reg64a-27, probe64e-27/175 rc 65 = a test compile error of mine (FirstUseWarmTests: redeclared let m), fixed; requeued in b1 as reg64b-27 / probe64f-27/175. fix64a: the item-64 animated rows run from the resting top on 27.0 and 17.5, both paths (header); unanimated rows drawn one frame at rest (fix in the layout batch since); forced without header: the 60 pt marker is not drawn off-window (marker 1000 pt since); 17.5 insets 299/59 (expectation derived since); aStretchHold f keepTextSize red on 27.0 after the FirstUseWarm header rows (worst 90.48, lateral 80.5: the item-65 values)
first-use 2026-11-17 16:00:04 hosted base64a-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 44.642 seconds with 20 issues.
first-use 2026-11-17 16:08:20 hosted probe64f-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 3 tests in 3 suites passed after 410.263 seconds.
first-use 2026-11-17 16:20:52 hosted fix64b-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 44.566 seconds with 7 issues.
first-use 2026-11-17 16:31:50 hosted fix64b-175 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 44.104 seconds with 5 issues.
first-use 2026-11-17 16:33:57 fix64b (27.0 + 17.5): unanimated appear-time scroll(to:) still drawn one frame at the start edge on both paths: FirstUseWarm's zero-duration transaction reached the container hook after the app's call and was taken for its animation; W now ignores FirstUseWarm.animation in noteAnimatedTransaction, holds setContentOffset made before the first layout too (unanimated kept unclamped, animated spring re-planned from the re-based start), rows parametrized by command; forced no-header ambient row shows a one-frame step of 220-230 pt (1/3 of the change) on 27.0 and 17.5, Motion now reports where; 27.0 forced keepTextSize aStretchHold red again (90.48/80.5) after the FirstUseWarm rows, 17.5 green. Batch b1 remainder reordered: fix64c-27, probe70b-27, m65-27, reg64b-27, fix64c-175 (probe64f-175 dropped)
first-use 2026-11-17 16:34:30 hosted probe65b-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 44.508 seconds with 24 issues.
first-use 2026-11-17 16:46:27 hosted fix64c-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 57.659 seconds with 4 issues.
first-use 2026-11-17 16:46:50 hosted probe64x-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 1 test in 1 suite passed after 8.049 seconds.
first-use 2026-11-17 16:57:53 hosted probe65c-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 10 tests in 2 suites failed after 57.990 seconds with 4 issues.
first-use 2026-11-17 16:58:13 killed my stale unit.sh fix64a-27 (pid 68092, waiting for unit.lock since 15:47:29, held nothing)
first-use 2026-11-17 16:59:00 hosted probe65d-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 7 tests in 1 suite failed after 26.788 seconds with 3 issues.
first-use 2026-11-17 16:59:15 hosted probe64y-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 1 test in 1 suite passed after 9.256 seconds.
first-use 2026-11-17 17:04:53 hosted probe70b-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 1 test in 1 suite passed after 333.432 seconds.
first-use 2026-11-17 17:15:27 hosted b65A-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 2 tests in 2 suites failed after 14.905 seconds with 2 issues.
first-use 2026-11-17 17:17:33 batch b1: jobs after b65B-27 now pass -collect-test-diagnostics never (a failing run spent up to 10 min in simctl diagnose; killed my diagnose pid 71253)
first-use 2026-11-17 17:17:34 hosted b65B-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 2 tests in 2 suites failed after 19.845 seconds with 2 issues.
first-use 2026-11-17 17:18:09 hosted b65C-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 2 tests in 2 suites failed after 29.317 seconds with 3 issues.
first-use 2026-11-17 17:18:13 hosted probe70c-27 (d41c843+wip, batch b1): rc 65; 
first-use 2026-11-17 17:23:54 hosted m65-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 29 tests in 1 suite failed after 334.570 seconds with 1 issue.
first-use 2026-11-17 17:24:44 hosted reg64b-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 45 tests in 4 suites passed after 42.101 seconds.
first-use 2026-11-17 17:26:03 hosted fix64c-175 (d41c843+wip, batch b1): rc 0; ✔ Test run with 10 tests in 2 suites passed after 64.664 seconds.
first-use 2026-11-17 17:31:10 hosted p65L-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 2 tests in 2 suites passed after 15.716 seconds.
first-use 2026-11-17 17:35:25 hosted probe70c-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 1 test in 1 suite passed after 247.418 seconds.
first-use 2026-11-17 17:39:06 hosted rr65r-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 1 test in 1 suite passed after 94.435 seconds.
first-use 2026-11-17 17:39:31 hosted b65D-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 2 tests in 2 suites failed after 19.507 seconds with 2 issues.
first-use 2026-11-17 17:39:46 hosted b65E-27 (d41c843+wip, batch b1): rc 65; ✘ Test run with 1 test in 1 suite failed after 10.666 seconds with 2 issues.
first-use 2026-11-17 17:40:22 hosted fw64-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 3 tests in 1 suite passed after 31.541 seconds.
first-use 2026-11-17 17:44:41 hosted probe70d-27 (d41c843+wip, batch b1): rc 0; ✔ Test run with 1 test in 1 suite passed after 236.166 seconds.
first-use 2026-11-17 17:46:40 hosted b65G-27 (d41c843+wip, batch b1): rc 65; ✔ Test run with 1 test in 1 suite passed after 31.825 seconds.
first-use 2026-11-17 17:46:40 lock released unit.lock
2026-11-17 17:46:43 seams: took unit.lock (unit batch pb2, load 11.94)
2026-11-17 17:54:25 seams: hosted probe2-27 (27, d41c843+wip): ✘ Test run with 5 tests in 1 suite failed after 291.964 seconds with 19 issues.
2026-11-17 17:59:53 seams: hosted probe2-175 (175, d41c843+wip): ✘ Test run with 5 tests in 1 suite failed after 278.891 seconds with 15 issues.
2026-11-17 18:04:09 seams: hosted probe2-186 (186, d41c843+wip): ✘ Test run with 1 test in 1 suite failed after 165.845 seconds with 2 issues.
2026-11-17 18:06:21 seams: hosted probe2-265 (265, d41c843+wip): ✘ Test run with 1 test in 1 suite failed after 86.173 seconds with 2 issues.
first-use 2026-11-17 18:14:50 a2 build a2A (d41c843+wip) start load 10.38
first-use 2026-11-17 18:15:14 a2 build a2A done rc=0 load 18.19
first-use 2026-11-17 18:15:14 a2 build a2B (07b9775+wip) start load 18.19
first-use 2026-11-17 18:15:34 a2 build a2B done rc=0 load 22.23
2026-11-17 18:46:24 seams: hosted pre-27 (27, d41c843+wip): ✘ Test run with 989 tests in 96 suites failed after 2314.058 seconds with 42 issues (including 11 known issues).
2026-11-17 18:53:53 seams: hosted probe3-27 (27, d41c843+wip): ✘ Test run with 80 tests in 7 suites failed after 332.114 seconds with 17 issues.
2026-11-17 19:58:08 seams: hosted probe3-175 (175, d41c843+wip): ✘ Test run with 5 tests in 1 suite failed after 295.405 seconds with 12 issues.
2026-11-17 19:58:12 seams: released unit.lock
first-use 2026-11-17 20:48:53 lock taken unit.lock (unit batch b2) load 694.23
first-use 2026-11-17 20:54:56 hosted b65H-27 (07b9775+wip, batch b2): rc 65; ✔ Test run with 1 test in 1 suite passed after 33.484 seconds.
first-use 2026-11-17 21:01:35 hosted base70-27 (d41c843+wip, batch b2): rc 65; ✘ Test run with 2 tests in 1 suite failed after 44.990 seconds with 4 issues.
first-use 2026-11-17 21:08:34 hosted fix70-27 (07b9775+wip, batch b2): rc 65; ✘ Test run with 78 tests in 6 suites failed after 371.987 seconds with 6 issues.
first-use 2026-11-17 21:15:23 hosted fix70-175 (07b9775+wip, batch b2): rc 65; ✘ Test run with 78 tests in 6 suites failed after 367.145 seconds with 4 issues.
first-use 2026-11-17 22:22:57 hosted rep70-27 (07b9775+wip, batch b2): rc 0; ✔ Test run with 1 test in 1 suite passed after 174.129 seconds.
first-use 2026-11-17 22:22:57 lock released unit.lock
first-use 2026-11-17 22:46:58 lock taken unit.lock (unit base64a-27) load 318.10
first-use 2026-11-17 22:48:50 hosted base64a-27 (d41c843+wip): rc 65; ✘ Test run with 10 tests in 2 suites failed after 44.896 seconds with 20 issues. [LOCKED 22:46:58 load 318.10 sha d41c843+]
first-use 2026-11-17 22:48:50 lock released unit.lock
2026-11-18 00:49:47 cost69: hosted c1 (w at d41c843+wip): physics 0 error lines; 27.0 / 17.5 logs in out/u-c1
2026-12-09 01:04:36 d100-cost69: harness built (D = 9fe6e3a tree, T = ef9bf89, patch + @bid= test, Debug apps dev.ztron.cost.D / .T); replicate lane rep1 27.0 preferred queued (cfg D-long vs T-long, reps 0-17, rep 0 discarded)
2026-12-09 01:34:32 d100-cost69: cost lane 27p batch 0-17 rc 0 (72 runs)
2026-12-09 01:34:48 d100-cost69: rep1 batch (27.0 p Debug, D-long vs T-long, 17 pairs): n med +3 %, p95 +4 %; f med +2 % (13/17 p .025), p95 +2 %; start frame med +2-3 %; batch 2 starting
2026-12-09 01:40:26 d100-cost69: cost lane 27p batch 0-17 rc 70 (0 runs)
2026-12-09 01:58:21 d100-cost69: cost lane 27p batch 0-17 rc 0 (72 runs)
2026-12-09 01:59:04 d100-cost69: rep2 batch + pooled 34 pairs 27.0p Debug D vs T: frame med n -5 % / f +0 %, p95 n +4 % / f +1 % (not significant), slop row equal; residual: the row before the slop (touch-down frame) +0.2 ms median (n 24/34 p .012, f 21/34 p .115)
2026-12-09 02:01:06 d100-cost69: attribution batch att1 queued (27.0p n+f: D, T, SAB (scratch: old backdrop + cheap beginIntervention check), SA, SB); scratch tree s (never committed)
2026-12-09 02:38:05 d100-cost69: cost lane 27p batch 0-17 rc 0 (180 runs)
2026-12-09 02:39:49 d100-cost69: att1 result: D vs T n p95 +4 % again (3 of 3 batches), start row +0.1-0.2 ms median (pooled n 36/51 p~.003, f 31/51 p~.1); SA / SB / SAB (old backdrop, cheap beginIntervention check) do not remove it (noise-level); Release batch rel1 (DR vs TR) queued
2026-12-09 02:57:44 d100-cost69: cost lane 27p batch 0-17 rc 0 (72 runs)
2026-12-09 02:57:59 d100-cost69: rel1 (27.0 p Release, DR vs TR, 17 pairs): n med -8 %, p95 -1 %, start row +0.23 ms (10/17 p .315); f med -22 %, p95 +1 %, start row +0.07 (9/17); nothing significant; att2 queued (T, D, D0 = d41c843 + harness, SALL = scratch with every default-path guard cut: old backdrop, cheap latch check, reach nil, old consumesLift)
2026-12-09 03:29:18 d100-cost69: cost lane 27p batch 0-17 rc 0 (144 runs)
2026-12-09 03:29:55 d100-cost69: att2 (27.0 p Debug, T D D0 SALL, 17 pairs): D vs T n med +1 %, p95 -1 %, start row -0.15 ms; f p95 -12 %; D0 and SALL also equal to T: item 69 not reproduced; forced batch frc1 queued
2026-12-09 03:48:25 d100-cost69: cost lane 27p batch 0-17 rc 0 (72 runs)
2026-12-09 03:53:09 d100-cost69: frc1 (27.0 FORCED Debug, D vs T, 17 pairs, maxload 29.6): n med +28 % (13/17 p .025), p95 +11 % (15/17 p .001), f p95 +27 %; the forced (channel) path shows the D100 cost; frc2 queued (T D SALL SA SB SC SE, forced) to confirm and attribute
2026-12-09 04:10:27 d100-cost69: cost lane 27p batch 0-17 rc 0 (36 runs)
2026-12-09 05:16:49 d100-cost69: cost lane 27p batch 0-17 rc 0 (265 runs)
2026-12-09 05:18:30 d100-cost69: frc2 forced batch (T D SALL SA SB SC SE, load up to 29.8): D vs T n med -13 %, p95 +14 % (9/17), f med +16 %, p95 -26 %; pooled forced frc1+frc2 34 pairs: n med +7 %, p95 +9 % (24/34 p .012), f equal; pooled preferred 68 pairs (4 batches): n med -1 %, p95 +3 % (41/68 p .057), start row +0.15 ms (44/68 p .010); f med +1 %, p95 +2 %; no cut variant separates from D at 17 pairs; 17.5 batch next
2026-12-09 05:35:29 d100-cost69: cost lane 175 batch 0-17 rc 0 (74 runs)
2026-12-09 05:37:01 d100-cost69: 17.5 Debug (D vs T, 17 pairs, maxload 25.9): n med -5 %, p95 +3 % (9/17), start row +0.13 ms (11/17 p .17); f med +0.15 ms of 0.5 (7/17), p95 0 %, start row -0.11; nothing significant; info batch (collapse vs bounce short content, 27.0 p D) next
2026-12-09 06:15:47 d100-cost69: cost lane 27p batch 0-17 rc 0 (148 runs)
2026-12-09 06:17:19 d100-cost69: info batch (27.0 p D, short content, collapse vs bounce, 16-17 pairs, loads <= 28): top n med -5 %, p95 -3 %, start row +0.54 ms; follows n med -6 %, p95 -2 %, start row +0.18 ms; f: top med -25 %, p95 -22 %, follows med +1 %, p95 -7 %; start row f top -1.2 ms, follows +0.4
2026-12-09 06:19:04 d100-cost69: lock taken unit.lock (micro1-d) load 109.43
2026-12-09 06:21:07 d100-cost69: hosted micro1-d (rc 0): ✔ Test run with 1 test in 1 suite passed after 0.596 seconds.
2026-12-09 06:21:07 d100-cost69: lock released unit.lock (micro1-d)
2026-12-09 06:53:35 d100-seams: started; worktree /private/tmp/claude-501/s/811058051006/scratchpad/s11/d100-seams on claude/d100-seams = 35c4c64; scripts in d100/seams-bin
2026-12-09 07:30:21 d100-seams: probes p1-27 / p2-175 run; reproduced: 67 (27.0 + 17.5, openGap header steps 30 in 1 frame), 71 (17.5 resize: tail 104-209 pt low 26 frames), 72 (simultaneous option+width: 356 pt in 1 frame, 17.5), 73 (17.5 forced scrolled: end drawn 1 frame), 74 (17.5 stop/setOffset/scrollTo; 27.0 only raw scroll(to:)); fixes written, run f1-27
2026-12-09 08:08:23 d100-seams: probes after fixes on 27.0 (f1-27): 67/71/73 green, 72 content fixed (header step 'simultaneous' open), 74 stop/setOffset green, raw scroll(to:) open; item 75 test+demo counter written; queued h1-27 / h1-175 (probes + 52 header/refresh/resize/catch hosted suites)
2026-12-09 08:53:38 d100-seams: h1-27 (503 tests, tree 35c4c64+wip before the last edits): reds = known 44, parallax row, 4 indicator rows (HeaderFittingContentTests.aHoldInFollows..., openGap: my residual shifted the indicator: now header slots only), 73 control (end drawn also outside ticks under load: first sample now unconditional). h2-27 (subset) and h2-175 (all 52) queued
2026-12-09 08:54:04 d100-seams: chain-ui queued (waits for h2-27 / h2-175; then u75 x5 under 24 burners 27.0 + 17.5, then HeaderUITests RefreshUITests ShortCollapseUITests InteractionGateUITests on 27.0, 17.5, 27.0 forced)
2026-12-09 09:24:47 d100-seams: h2-27 (subset, tree with unconditional first sample): 67 red (the lift transition read the target after setContentOffset, now the sample wrote origin), ScrollToTests.uikitAnimationRunsOnTheClock and TargetPresentationTests.clockStepWritesBoth red (target = end at the call is the contract) => 73 fix back to ticks only; h3-27 / h3-175 / chain-ui re-queued
2026-12-09 09:56:46 d100-seams: h3-27: 67 green; indicator rows red with the header-only residual (offBase 30); back to residual on the indicator too + test criterion 'over' counted only once the gap fits the indicator; 73 back to ticks-only (contract tests pin target=end); h4-27 / h4-175 / chain queued
2026-12-09 11:15:03 d100-seams: h4-175 17.5 full: probes green (known 44 only); h4-27 subset green but one FirstUseWarmTests flake (alone x2 queued: fw1/fw2); u75-27 (1 iteration, load 700): row skipped after 6 attempts (touch after bounce each time); chain-u75b queued (5 iterations until failure: load 0 and 24 burners, 27.0 and 17.5); chain-ui regression lanes follow
2026-12-09 11:59:25 d100-seams: r-27 (HeaderUITests, RefreshUITests, ShortCollapseUITests, InteractionGateUITests, 27.0): 65 tests, 1 failure ShortCollapseUITests.testT10RotationWhileCollapsed (row 0 13 pt off after the rotation round trip); t10-27 (alone x3) queued
2026-12-09 13:48:30 d100-seams2: started; worktree s11/d100-seams2 from b4eebd7, baseline probes 27.0 launched
2026-12-09 15:39:25 d100-seams2: commits 3e0a3aa e0f714c; probes green 27.0 + 17.5 (p6); chain-final (hosted 52 suites 27.0/17.5, SeamProbe 18.6/26.5, 84 under load) and chain-ui (item 75 x5 under load, 4 UI classes x3 lanes) launched
2026-12-09 17:49:08 d100-first-use: started; worktree s11/d100-first-use on claude/d100-first-use = b8aafda; scripts in d100/fu-bin; baseline FirstUseWarm 27.0 queued
2026-12-09 18:12:46 d100-first-use: 07b9775 / f2dea10 reviewed (tests added: motion's excuse needs a starved sampler; newer appear-time command rows); item 70 control green 25/25 alone on 27.0 (no repro, withKnownIssue removed in wip), suite loop killed; loaded loop c70d running
2026-12-09 20:29:24 d100-first-use: commit 4985b95: items 87-90 fixes; full hosted 27.0 then 17.5 chain launched (full-27, full-175)
2026-12-09 23:26:51 d100-first-use: done, head f1c19fb; derived data, devices, worktree removed
2026-12-09 23:32:09 d100-rest-expanded: started; worktree s11/d100-rest-expanded/w on claude/d100-rest-expanded = f1c19fb; library core (Rest.expanded, fingerHolds) builds; first hosted run queued; scripts in d100/rex-bin
2026-12-09 23:38:34 d100-rest-expanded: library core committed; HeaderRestExpandedTests 10/10 on 27.0; G0b UI lane queued (g0b27, g0b175)
2026-12-09 23:55:59 d100-rest-expanded: G0b measured (27.0: 5 gestures; 17.5: 7 incl slow20/40): fits -> expanded always, 0<N<52 -> nearer end (slow20 expanded, slow40 + fast flicks collapsed), long -> scroll normally; library switched .expanded over N>0 to nearestEnd (11fe6b7); hosted rows pass 27.0
2026-12-10 01:17:36 d100-rest-expanded: seams (27.0/17.5 drag/fling x expanded) ok; UI e27b green (5 velocity gestures settle within .03 s of UIKit, slow lifts .41 vs .13); 0 px PNG compare 12/12 same; cost lane c27 started (X C B T, reps 0-16)
2026-12-10 01:39:58 d100-rest-expanded: cost lane c27 batch 0-3 rc 0 (34 runs)
2026-12-10 01:59:31 d100-rest-expanded: cost lane c27 batch 4-7 rc 0 (34 runs)
2026-12-10 02:12:28 d100-rest-expanded: cost lane c27 batch 8-11 rc 0 (33 runs)
2026-12-10 02:24:36 d100-rest-expanded: cost lane c27 batch 12-15 rc 0 (32 runs)
2026-12-10 02:32:38 d100-rest-expanded: cost lane c27 batch 16-16 rc 0 (8 runs)
2026-12-10 02:34:40 d100-rest-expanded: cost c27 done (16 pairs n,f; verdict in d100/rex-cost-verdict.txt); hosted 27.0 12 suites green but SeamProbe flake (green alone x2); chain-e started (hosted 17.5, UI 27.0 / 17.5 / 27.0f, 18.6, 26.5)
2026-12-12 01:46:03 d100-resize83-design: reproduced (a)/(c) on 27.0+17.5 both paths at 971c556; 100-case family probed (a27/a175), tip analogues (p27); causes traced; design doc drafted; waiting for t27b (c) writer trace and p175
2026-12-12 02:37:24 d100-resize83-design-check: NO-GO (F1 M-A1 alone = item 83(b) deferral, measured; F2-F6 must-fix); notes d100/resize83-design-check.md
2026-12-12 02:48:59 d100-resize83-build: (a) M-A1 adoptLatches committed, SeamProbeTests green 27.0 (7 tests)
2026-12-12 02:58:17 d100-resize83-build: (c) alone: attempt 1 (offset before metrics) and 2 (each publish in the follow animation) both left installControl 361->481 in one frame on 27.0 preferred+forced: blocker
2026-12-12 03:38:49 d100-resize83-build: 71986ac (c) folded install shift committed; 27.0 hosted list green except known reds (item 44, SlideBehind load); 17.5 list started
2026-12-12 05:19:17 d100-resize83-build: hosted 27.0/17.5/18.6/26.5 done; UI 27.0 preferred 75/75; UI forced + 17.5 queued
2026-12-12 06:32:57 d100-resize83-build: DONE; branch claude/d100-resize83 bc363f1; see d100/resize83-build.md
2026-12-12 06:35:33 d100-expanded94: started; worktree s12/d100-expanded94 on claude/d100-expanded94 (bc363f1); D113 code change in HeaderSnap.swift, tests written, first build running
2026-12-12 07:36:00 d100-expanded94: gate (250 pt/s) added to the implicit expanded settle after first UI run showed a 60 pt/s lift projected to collapsed; UI G0c run on 27.0 + unit r2 queued
2026-12-12 09:14:36 d100-expanded94: committed 4e2355c + e714233; final chains: UI (fin27, fin27f, fin175) and hosted (fin-27, -175, -186, -265) started
2026-12-12 12:23:04 d100-expanded94: DONE; head e714233; handoff docs/progress/M8b-d100-expanded94.md
2026-12-12 12:29:21 d100-cost78: started; worktrees s12/d100-cost78 (59fe225) and s12/d100-cost78-T (ef9bf89); counter instrument CostCountScratchTests; load gating timing batches
2026-12-12 13:41:54 d100-cost78: counters D==T on default path (CostCountScratchTests); CPU instrument: track() state-side +24..39us/frame with a .bounce header in D (6/6 both paths), cause candidate beginIntervention storage.snapshot() copy (D100 latch check); cut = storage.holdsLiftLatch Bool; 3-way T/cut/U loop running
2026-12-12 14:18:14 d100-cost78: 27.0 preferred cost lane 27p started (D-long T-long D-short T-short, reps 0-17, n+f); waits for load<30
2026-12-12 14:52:04 d100-cost78: cost lane 27p batch 0-17 rc 0 (144 runs)
2026-12-12 14:52:26 d100-cost78: 27p batch 1 (17 pairs, maxload 15): D vs T long n med +9% (11/17) p95 +2% stL +0.14ms; short(item68) n med 0% p95 +2% stL +0.10; f ns; chain 27p2, 27f, 27f2 started
2026-12-12 14:58:05 d100-cost78: cost lane 27p batch 18-35 rc 70 (0 runs)
2026-12-12 15:33:11 d100-cost78: cost lane 27f batch 0-17 rc 0 (144 runs)
2026-12-12 16:06:10 d100-cost78: cost lane 27f batch 18-35 rc 0 (144 runs)
2026-12-12 17:24:17 orchestrator: r4 started as wf_3f455291-761 on the first Mac (fresh weekly budget, 0%); script /private/tmp/claude-501/s/610825590339/scratchpad/d100/d100-remaining-r4.js (= pause2's r4 + a SAME MAC paragraph in the cost78 prompt: reuse the interrupted batches in s12/c78out read-only); scratch /private/tmp/claude-501/s/610825590339/scratchpad/s13; caffeinate pid 73088
2026-12-12 18:03:28 d100-cost78: cost lane 27p batch 18-35 rc 0 (145 runs)
2026-12-12 18:03:50 d100-cost78: done, no cut; pooled 35 pairs per lane, nothing significant but forced n start row +0.17ms
2026-12-12 18:57:03 d100-cost78-check: cost lane chk27f batch 0-17 rc 0 (74 runs)
2026-12-12 19:03:35 d100-integ7-verify: started; V=3ac6395 (afd417b + docs), tree f45a3601; ff of 9fe6e3a ok, tip ancestor ok; gates green (build, scope 117 files/0, physics 123, arbitration 39); hosted u27/u175 and UI ui27p/ui175/ui27f chains started; cost apps building (cD/cT scratch worktrees)
2026-12-13 00:05:02 d100-integ7-verify: hosted 27.0 1026/99 (7 unknown issues: FirstUseWarm, HeaderSafeAreaInset, item44 x4... see notes), 17.5 1026/99; ui27p 235/6 skip/0 fail; ui175 235 3 fails (2 known + HeaderUITests.testAHeaderButtonWorksAtPartialHeightAndHidesAtZero, rerun queued); ui27f 235/26 skip/0 fail; S4 counters D==T both OS both paths; cost chain started
2026-12-13 02:24:40 d100-integ7-verify: cost lane 27p1 batch 0-17 rc 0 (219 runs)
2026-12-13 03:22:11 d100-integ7-verify: cost lane 27p2 batch 0-17 rc 0 (216 runs)
2026-12-13 04:06:18 d100-integ7-verify: cost lane 27f1 batch 0-17 rc 0 (216 runs)
2026-12-13 04:50:35 d100-integ7-verify: cost lane 27f2 batch 0-17 rc 0 (216 runs)
2026-12-13 05:26:12 d100-integ7-verify: cost lane 175a batch 0-17 rc 0 (216 runs)
2026-12-13 05:29:05 d100-integ7-verify: done; V=3ac6395, final c90382f (docs only); go=false (item 107 strict A9, item 108 C2 not run); notes R/d100/integ7-verify.md
2026-12-13 05:43:38 orchestrator: r4 (wf_3f455291-761) ended: d100-cost78 no cut (afd417b docs), cost78-check go, integ7-verify go=false (c90382f; strict A9 cost rule, C2 not run), integ7-check go=false with no must-fix, so no fix round; the fold waits for the user (items 107, 108, D114; item 106 test first). integ7-check.md written from its result
2026-12-13 12:48:43 d100-cost107-kit: kit committed (873d4d8: analyze.py reproduces vv-27p/27f/175 exactly from the raw logs and from reference/runs.tsv.gz; both harness sides git apply --check ok); smoke run 27p x1 batch, 4 reps, long, started
2026-12-13 12:59:44 d100-cost107-kit: smoke ok (27p, 4 reps, long: builds, install, drags, logs, table; 16 runs, 12 kept, devices/worktrees/lock cleaned; ~19 s per drag); proof run 27f:2,175:1 -c long,nh -D c573c1b started
2026-12-13 14:30:32 d100-cost107-kit: done: proof run 27f x2 + 175 x1 (long,nh) did NOT reproduce the forced long n slop row (17/33, p .50); doc, kit, docs committed on claude/d100-cost107-kit (af86d08); cleaned up
14:50:00 d100-cost107-check: analysis diff empty (raw + extract, 3 lanes); forced batch ran OK 14:31-14:49; writing notes
14:50 d100-cost107-fix: doc wall clock + voids fixed, docs only
2026-12-13 15:00:15 d100-cost107-check2: go; analysis identical, smoke batch ran ok, 3 non-blocking doc notes
2026-12-13 15:04:09 orchestrator (Opus 5.5): kit run wf_9d00b9ea-aa5 done (check2 go at 5aaf371); verified scope + numbers; doc fixes (six D < T cells, reading, bisect 40 min, proof times) = ed83dc9 on claude/d100-cost107-kit; claude/m8b-integ-7 fast-forwarded to ed83dc9; nothing pushed
