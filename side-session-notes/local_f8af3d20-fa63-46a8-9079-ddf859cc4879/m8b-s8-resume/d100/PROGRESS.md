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
