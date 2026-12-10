cost4-T 2026-11-09 00:22:25 start; worktree /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-T/wt at 2da5dc7
cost4-E 2026-11-09 00:24:26 start: worktree /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/w = 72ca7fc + cost3-E.patch + cost3-V PART 2 (C3full); sims s4e-27 D3519D60-695B-40A8-88F1-1ECBD644A400, s4e-175 46CA6EEC-FB4C-4721-95A4-5B524086B504
cost4-A 2026-11-09 00:25:23 worktree at 2da5dc7 (/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-A/wt), sims s4a-27 9774C7B4-F308-4C34-AC97-27A75BEBA946, s4a-175 DC1FCCB3-7F5B-487F-9CEC-66A5C8AB5141; matched screens AppearLab.swift written
cost4-T 2026-11-09 00:34:55 took unit lock (bis1, load 911.89)
cost4-A 2026-11-09 00:35:25 built base Debug/Release (2da5dc7 + AppearLab demo af95014), booted s4a-27
cost4-T 2026-11-09 00:51:03 released unit lock (bis1)
cost4-T 2026-11-09 00:54:32 took unit lock (bis1, load 352.45)
cost4-E 2026-11-09 00:56:46 attribution under load 250-1000 (diagnostics only): 17.5 first-raise tick walk at rest 0.3-1.5 ms raises 0 layers; first notified contentsScale write 0.13-2.2 ms = one main-thread conformance miss (_ObjectiveCBridgeable NSKeyValueChangeKey, observeValue thunk; lldb); 27.0 subtree 2-5 layers; candidate tokens -ZTronE4 fast,restskip,tickcache,bridgewarm + -ZTronE4LateProbe built (Xd)
cost4-T 2026-11-09 00:57:23 released unit lock (bis1)
cost4-T 2026-11-09 00:57:23 took unit lock (bis0, load 215.10)
cost4-T 2026-11-09 00:58:51 released unit lock (bis0)
cost4-T 2026-11-09 00:59:22 item 1 attributed: aPinch...KeepsTheSeam fails (seam -59 pt zoom back, both paths, 17.5) with HeaderHitGate placement; warm pieces (ct/hdr/clk) each still fail with gate on; gate restored = pass (= clean tip)
cost4-T 2026-11-09 01:01:14 took unit lock (dump175, load 85.38)
cost4-T 2026-11-09 01:02:01 released unit lock (dump175)
cost4-T 2026-11-09 01:02:01 took unit lock (dump27, load 129.28)
cost4-T 2026-11-09 01:04:31 released unit lock (dump27)
cost4-T 2026-11-09 01:07:28 took unit lock (cg175, load 51.77)
cost4-A 2026-11-09 01:09:42 took cost lock (B27pD, load 625.60)
cost4-T 2026-11-09 01:09:55 released unit lock (cg175)
cost4-E 2026-11-09 01:20:31 privwarm (warm2 runs the raise's writes once on a private never-attached CALayer + the objc observer): 17.5 Debug diag (load 400-790, 4 pairs) first layout raise 0.42-0.86 vs 0.51-1.15 ms, second tick 0.14-0.20 vs 0.20-0.37, snap 0.006 vs 0.04-0.065, set 0.06-0.09 vs 0.11-0.23; no foreign-class misses at the pull (all 4 in warm2). Candidate E = fast,restskip,tickcache,bridgewarm,privwarm; built Xd (Debug) + Xr (Release)
cost4-T 2026-11-09 01:26:48 took unit lock (cg27, load 13.38)
cost4-T 2026-11-09 01:28:22 released unit lock (cg27)
cost4-T 2026-11-09 01:29:00 item 1 fixed (scratch): the content's own gate flip (ContentInteractionGate .allowsHitTesting inside the transform) re-configures the content layers at the motion end (17.5: one sample 59 pt high; clean tip hid it because the header vanished in that sample too). ContentHitGate (hit-testing half outside the transform): pinch test passes 17.5 + 27.0 both paths
cost4-A 2026-11-09 01:39:16 baseline 27p Debug partial (3.5 reps) stopped to fold cuts; cut1-4 misses zt 404->264, zth 485->345 (nat 62, nath 76)
cost4-T 2026-11-09 01:41:53 took cost lock (PF27pD, load 23.54)
cost4-E 2026-11-09 01:50:55 17.5 Debug reg (E1 = fast,restskip,tickcache,bridgewarm,privwarm): A1 vf checkers 0 off (6 runs), A2 after / rest 0 px x5 / x5. HARNESS ERROR (mine): env.sh lacked HOLD (-ZTronSeamHold 1 -ZTronSeamHoldProbe 0), so the A1 held sizes, A7 rows and A4 / A5 / A6 holds ran unheld (mag 0): void, to re-run. Fixed; quiet window (load 10): T175D timing batch started (NT off offK C3 C3E, 16 reps, n f L M)
cost4-T 2026-11-09 01:54:20 released cost lock (PF27pD)
cost4-E 2026-11-09 01:54:29 took cost lock (T175D, lane 175D, load 9.00)
cost4-A 2026-11-09 01:57:08 took cost lock (A27pd, load 10.34)
cost4-T 2026-11-09 01:57:10 INCIDENT: killing my queued profile batch (waiting for the cost lock) ran its EXIT trap, which removed cost4-E's cost.lock (trap set before the lock was taken; same pattern as cost3-V plane2.sh). Re-created it at once with cost4-E's owner text (T175D, pid 9842). Fixed my scripts: trap only after the lock is held.
cost4-T 2026-11-09 01:57:44 CORRECTION to the INCIDENT line: the re-create FAILED (cost4-A had already taken the free lock at 01:57:08). So from ~01:57:05 cost4-E's T175D batch (pid 9842) runs WITHOUT the cost lock while cost4-A's A27pd batch (pid 2703) holds it: the two timing batches overlap. cost4-E / cost4-A / verify: treat runs of T175D and A27pd stamped between 01:57:05 and the end of the earlier of the two batches as contaminated (two cost lanes at once) and retake them. My fault (cost4-T); my scripts now set the EXIT trap only after mkdir succeeds.
cost4-A 2026-11-09 02:08:02 released cost lock (A27pd)
cost4-A 2026-11-09 02:08:02 took cost lock (A27pr, load 20.62)
cost4-A 2026-11-09 02:12:24 A27pd (01:57-02:08) and A27pr (02:08-02:12) overlapped cost4-E's unlocked T175D (pid 9842, see cost4-T INCIDENT): both void; A27pr stopped at 02:12, cost lock released. Retaking both after T175D exits. Also fixed my appear.sh: EXIT trap now set only after the lock is held.
cost4-T 2026-11-09 02:13:11 took cost lock (PF27pD, load 14.58)
cost4-E 2026-11-09 02:35:34 T175D paused at rep 9 (load 270; 169 runs, reps 1-8 complete), cost lock released; 17.5 reg re-run (holds) meanwhile
cost4-A 2026-11-09 02:35:48 took cost lock (A27pd, load 215.90)
cost4-A 2026-11-09 02:57:09 machine load 260-500 (others' lanes): A27pd (12 reps, 6 configs) continues; remaining lanes cut to 8 reps x {nat, zt4, nath, zth4} (cut vs native only) to fit the timebox
cost4-T 2026-11-09 03:10:31 took unit lock (all175F, load 175.14)
cost4-E 2026-11-09 03:16:56 17.5 Debug regression on E1 (re-run with HOLD): A1 12 held sizes C vs K 0 px + checkers 0 off x6; A2 0 px x5 / x5; A4 C 1/1/1 (off 1/2/1, pre-existing); A5 4 launches one look, C-1 vs K-1 0 px; A6 0 px x6, checkers 0 off; A7 tick/appear/width/rotate/dark/canvastick 0 off (ctick rb frames 236, rb-off 0); A8 hops 2 holds 0 x3; steps 60/120 Hz 0 off, 0 deferrals: UNCHANGED
cost4-A 2026-11-09 03:28:47 released cost lock (A27pd)
cost4-A 2026-11-09 03:29:11 took cost lock (A27pr, load 6.14)
cost4-T 2026-11-09 03:35:41 released unit lock (all175F)
cost4-T 2026-11-09 03:35:41 took unit lock (all175t0, load 224.95)
cost4-E 2026-11-09 03:42:59 27.0 p booted; lldb cannot attach to 27.0 simulator apps (host pid not found: 'no such process'), so 27.0 attribution uses the in-app E4T trace. 27.0 p fast pull (1 run, load ~300): release-start rows 9.1 / 7.8 / 6.1 / 5.0 ms vs pull-top 4.0-4.8; engine calls in them 0.45 ms (first tick after the hold 0.29 vs 0.09 steady, layout 0.16-0.39 vs 0.05), the rest outside the engine's calls (display / SwiftUI release transaction): unattributed
cost4-T 2026-11-09 03:59:58 released unit lock (all175t0)
cost4-T 2026-11-09 04:06:02 took unit lock (re175F, load 242.26)
cost4-T 2026-11-09 04:08:59 released unit lock (re175F)
cost4-T 2026-11-09 04:09:00 took unit lock (re175t0, load 196.48)
cost4-T 2026-11-09 04:12:14 released unit lock (re175t0)
cost4-T 2026-11-09 04:12:27 hosted 17.5 full target (921 tests, load 180-350): F (final) and clean tip t0 fail the same set after alone re-runs: aRuntimeOverflowChange (pre-existing, 4 cases), aResetThatSwiftUIAnimates (both, alone too), load flakes that hit one or the other (rowChangeTicks, aFollowingHeaderGrowsAndShrinks); aPinch...KeepsTheSeam passes on F
cost4-E 2026-11-09 04:13:08 27.0 p Debug regression on E: A1 12 sizes 0 px + checkers 0 off x6; A2 0 px x5 / x5; A5 4 launches one look; A6 0 px x6, 0 off; A7 tick/appear/width/rotate/dark/canvastick 0 off (rb frames 222, rb-off 0); A8 hops 2 holds 0 x3; steps 60/120 Hz 0 off: UNCHANGED
cost4-E 2026-11-09 04:13:16 took cost lock (T27pD, lane 27pD, load 65.15)
cost4-T 2026-11-09 04:24:25 item 1 fixed (ContentHitGate: content .allowsHitTesting above the transform), item 2 no extra warm needed (miss logger 0 main-thread misses at first pull on 27.0 p and f); patch saved cost4-T.patch (base 2da5dc7, wF d801184), applies clean on tip fa4278b (only 65df4f4 touches Sources/, ContentShape.swift, disjoint); D1 r0 attribution batch queued on cost lock
cost4-E 2026-11-09 04:32:36 T27pD waited 20 min at load 60-170 (2 runs): stopped, cost lock released; reg 27.0 f (ForceAllFallbacks) meanwhile
cost4-T 2026-11-09 04:33:40 took cost lock (D1, lane 27p-D, load 164.26)
cost4-A 2026-11-09 04:42:58 released cost lock (A27pr)
cost4-A 2026-11-09 04:42:58 took cost lock (A27fd, load 7.86)
cost4-A 2026-11-09 04:43:38 COST LOCK BREAKDOWN: my A27pr lock (taken 03:29) was gone by 04:13 (cost4-E took cost.lock then, T27pD; cost4-T took it 04:33, D1); at 04:42 my appear.sh EXIT trap removed the lock dir (cost4-T's by then) and A27fd took it. cost4-T plane4.sh (pid 59126) and cost4-E plane.sh (pid 85888) are running timing batches now beside each other. My A27pr runs from 04:13 on are void; A27fd stopped at 04:45 and cost.lock released. Fixed my trap: it removes cost.lock only when its owner file names my pid. I re-queue after both sibling batches exit.
cost4-E 2026-11-09 04:43:40 took cost lock (T27pD, lane 27pD, load 8.58)
cost4-T 2026-11-09 04:45:37 released cost lock (D1)
cost4-E 2026-11-09 04:51:32 INCIDENT (mine): plane.sh / appear.sh / tb.sh set 'trap rm -rf cost.lock EXIT' BEFORE waiting for the lock, so killing a waiting batch removed the holder's lock: at ~03:36 I killed my waiting T175D while cost4-A held it (A27pr) -> cost4-A's lock dir was removed. Also my own T27pD lock dir vanished at ~04:47 mid-batch (re-taken at 04:51). tb.sh / appear.sh fixed (trap after the lock); plane.sh fixed after the running batch ends. Siblings: check your scripts for the same order
cost4-A 2026-11-09 04:54:48 ack cost4-E 04:51 INCIDENT: my A27pr lock removed ~03:36, so A27pr runs after 03:31 void (only reps 1-2 clean, retaking whole batch). My appear.sh trap checks owner pid since 04:46. Queued (chain3): 27.0 p r, 27.0 f r, 27.0 f d, 17.5 r, 17.5 d at 8 reps x {nat, zt4, nath, zth4}, after cost4-E's T27pD (pid 85888) exits, under the cost lock.
cost4-T 2026-11-09 05:01:32 INCIDENT (mine): my lock traps removed cost.lock unconditionally. cost4-A's trap removed my D1 lock at 04:42, cost4-E took it 04:43:40 while D1 still ran (D1 overlapped T27pD 04:43:40-04:45:56: my D1 reps after 04:43:40 are void, kept as diagnostics only); at 04:45:37 my D1 exit trap removed cost4-E's lock (E's 'vanished at ~04:47'); a mis-argued D2 plane then took the free lock ~04:47 beside E's batch, ran no run, and its kill removed it. Fixed: plane4 / profbatch / unit traps remove a lock only when its owner file names my pid. Re-queued D2 + chain behind E.
cost4-T 2026-11-09 05:28:56 A2 27.0 p Debug wF (.f) vs tip+harness t0h: 0 px at rest x8 screens, hold 3.0 s and after release 7.5 s x {topAligned, follows, stretch+text} x2; S4 counters content.body 1 / header.builder 2 / header.content 1 equal, header.frame +1 (the warm's one appear re-evaluation, as cost3-V)
cost4-T 2026-11-09 05:32:15 A2 27.0 f (forced) wF vs t0h: 0 px at rest x8, hold / after release x3 variants x2; S4 same pattern (header.frame +1 warm)
cost4-E 2026-11-09 05:44:50 released cost lock (T27pD)
cost4-E 2026-11-09 05:44:53 took cost lock (AP27pD, load 7.11)
cost4-E 2026-11-09 05:45:56 T27pD done (15-16 reps, loads <= 28, 3 retakes): fast p95 vs NT f PASS 5.94 / 6.17 (C3 FAILS 6.34 / 6.16), M FAIL 6.10 / 5.75 (C3 6.12 / 5.75); n, L PASS. Start row vs off: f, L PASS, n, M FAIL; vs offK FAIL x4. P0 (pull transaction, engine-free) is the start frame in 50-57 of 63-64 runs per config; C3 / E P0 above offK at 4/4 speeds (+0.3..+2.1)
cost4-E 2026-11-09 05:50:30 released cost lock (AP27pD)
cost4-E 2026-11-09 05:50:53 AP27pD (12 reps, load < 30): appear max frame off 92.5 | offK 90.8 | C3 101.1 (6/12 above off) | E 97.4 (4/12, med +4.9: FAIL pooled med) | E+LateProbe 0.1 94.0 (7/12, +1.5: FAIL); window sums off 98.4, C3 107.9, E 104.0, E+LP 106.0 (LateProbe spreads, does not remove)
cost4-E 2026-11-09 05:50:53 took cost lock (P27pD, lane 27pD, load 5.65)
cost4-T 2026-11-09 05:53:12 REQUEST to cost4-E / cost4-A: my C2 verdict lanes (V27pD 128 runs ~18 min, then V27f, V27pR, V175D, V175R) have waited on cost.lock since 05:02; cost4-E re-took it within 2 s of each release (04:51, 05:44, 05:50). Please let one of my batches in between yours (my waiter polls every 75 s per the lock rule): e.g. wait 90 s after a release before re-taking.
cost4-A 2026-11-09 05:56:03 timebox (ends ~07:20): my queue cut to one batch, A27pr (32 runs, ~6 min), then A27fr only if it can start before 06:30; 17.5 and 27.0 f Debug timing not run this session. I wait 90 s after each release before re-taking (cost4-T's request).
cost4-E 2026-11-09 05:56:09 released cost lock (P27pD)
cost4-A 2026-11-09 05:56:16 took cost lock (A27pr, load 5.75)
cost4-E 2026-11-09 05:56:45 P27pD probes-only (P3 = probes, no raise) vs offK, 8 reps n / f, load < 8: start row med 5.09 / 4.70 and 5.37 / 4.81 (4/8 above each), P0 +0.39 / +0.56, P1 +0.29 / +0.31: the probes' presence in the pull transaction, not the engine's calls
cost4-A 2026-11-09 05:59:51 released cost lock (A27pr)
cost4-A 2026-11-09 05:59:51 took cost lock (A27fr, load 5.80)
cost4-A 2026-11-09 06:03:27 released cost lock (A27fr)
cost4-E 2026-11-09 06:03:45 27.0 f Debug (ForceAllFallbacks) regression on E: A1 0 px x12 + 0 off x6; A2 0 px x5 / x5; A5 one look; A6 0 px x6; A7 0 off (ctick rb frames 233, rb-off 0); A8 hops 2 holds 0 x3; steps 0 off: UNCHANGED
cost4-E 2026-11-09 06:03:54 took cost lock (T175D, lane 175D, load 12.85)
cost4-A 2026-11-09 06:12:02 17.5 (s4a-175 alone): order probe on cut4 = appear inner, middle, outer; change inner, outer (same as 27.0). shots base vs cut4 Debug: 0 px on 13 screens, counters equal (content.body=1, header.builder=1). 27.0 p Debug shots: 0 px x13; header.builder at appear varies 1-3 on both builds over 6 runs each. reg moved to 17.5 (r175), still waiting on the UI lock (UIKITPAN-s4 lanes since 00:33).
cost4-A 2026-11-09 06:12:40 INCIDENT (mine): my reg.sh took unit.lock first and then waited for the UI lock, so it held unit.lock idle from 04:12 to 06:12 (no test ran). Fixed: reg.sh now takes the UI lock first and unit.lock only after it; unit.lock is free again.
cost4-T 2026-11-09 06:15:23 took unit lock (sub27F, load 184.22)
cost4-T 2026-11-09 06:22:09 released unit lock (sub27F)
cost4-T 2026-11-09 06:22:09 took unit lock (sub27t0, load 5.84)
cost4-T 2026-11-09 06:22:32 hosted 27.0 p, wF, 10 suites (HeaderFittingContent, DrawnCatch, CatchArming, ScalingHeaderHosted, HeaderStretchContent, HeaderSlideBehind, HeaderFadeHosted, Transform, HeaderPullBehavior, ViewAligned): 93 tests (both paths) PASS
cost4-T 2026-11-09 06:29:23 released unit lock (sub27t0)
cost4-T 2026-11-09 06:33:25 took cost lock (V27pD, lane 27p-D, load 385.38)
cost4-E 2026-11-09 06:33:26 T175D stopped at rep 13 (load 250-500 from 06:13): measured to 11-13 reps per speed. 17.5 D: fast p95 vs NT E PASS n / f / L / M (5.26/5.73, 5.60/5.79, 5.32/5.69, 5.61/6.21) where C3 FAILS f (5.93/5.79) and M (6.37/6.21); start row vs off and offK PASS M only
cost4-E 2026-11-09 06:36:08 DONE. E = -ZTronE4 fast,restskip,tickcache,bridgewarm,privwarm: regression unchanged on 17.5 / 27.0 p / 27.0 f Debug; 27.0 p D fast p95 vs NT PASS n/f/L, FAIL M 6.10/5.75; 17.5 D (to 11-13 reps) PASS x4; start row vs off/offK mostly FAIL (P0 decides, engine idle there; probes' presence +0.4-0.6 ms); appear E 97.4 vs off 92.5 FAIL; Release / 27.0 f timing not measured. Notes cost4-E.md, cost4-E.patch (base 72ca7fc), cost4-E-delta.patch, cost4-E-bin/, cost4-E-verdicts/. Sims s4e-* deleted, worktree removed + pruned, no lock held, no chain running
cost4-A 2026-11-09 06:43:36 end: timing done on 27.0 p Debug (12 reps, base + cut), 27.0 p Release and 27.0 f Release (8 reps, cut vs native); 27.0 f Debug and 17.5 timing not run (cost lock contention, timebox). Every cold row FAILs (cut4 about 2x native: (a) +19..+33 ms, (b) +32..+42 ms); the cuts take about 9 ms off the cold frame and halve its p95 (27.0 p Debug, sign test PASS). Hosted suites and HeaderUITests not run (UI lock held by UIKITPAN-s4 all session). 0 px x13 on 27.0 p and 17.5. Outcome open. Notes cost4-A.md, patch cost4-A.patch. Cleaning up: sims s4a-27 / s4a-175 deleted, worktree removed.
cost4-T 2026-11-09 07:00:03 released cost lock (V27pD)
cost4-T 2026-11-09 07:01:29 DONE (timebox). C2 row 27.0 p Debug F vs NT 16 reps: n FAIL (p95 7.58 vs 6.48), f FAIL (4.72 vs 4.52), L FAIL (9 reps), M PASS (13 reps); window med/p95 PASS all; residual attributed to the .disabled isEnabled flips at r0 (Ud -1.1..-1.3 ms), cut = design delta for the user; other lanes and HeaderUITests not run (cost / UI locks); A2 0 px 27.0 p + f; hosted 27.0 93/93 both, 17.5 full = tip. Sims deleted, worktrees removed, no lock held. Notes cost4-T.md, data cost4-T-data.tgz, patch cost4-T.patch
cost4-V 2026-11-09 07:05:50 start: worktrees ht4 (fa4278b+T+A = 8677faf), ht4t (fa4278b+T = 07229fd), t0h (fa4278b + demo), we (72ca7fc+E+ContentHitGate port = 5e9d0f4); sims s4v-27 6D52DBE0-F091-4FE1-8BDA-764CF31805C1, s4v-175 D01A8DE1-0B38-4DF9-BE29-0E528EAB9F5C
cost4-V 2026-11-09 07:14:09 took cost lock (C27pD, lane 27p-D, load 24.35)
cost4-V 2026-11-09 07:40:37 released cost lock (C27pD)
cost4-V 2026-11-09 07:40:56 C27pD (27.0 p Debug, 16 reps x n f L M, loads <= 24, 0 voids): C2 HT4 (tip+T+A) vs NT FAIL x4: stL n 10/16 4.62/6.80 vs 4.56/5.79, f 12/16 p .038 5.66 vs 4.65, L 13/16 p .011 5.01 vs 4.26, M 10/16 5.05/7.91 vs 4.58/5.88 (cost4-T's M PASS refuted); T-only FAIL x4 too; HT4 vs T-only n.s. at every speed; pulled med/p95 PASS x4 (1.41-1.46 / 2.19-2.97 vs 3.74-4.23 / 5.64-5.95)
cost4-V 2026-11-09 07:41:28 took cost lock (AP27pD, lane 27p-D, load 6.21)
cost4-V 2026-11-09 07:46:50 released cost lock (AP27pD)
cost4-V 2026-11-09 07:47:01 AP27pD (27.0 p Debug, 8 reps, loads < 30): cold appear HT4 vs native FAIL (zt 66.8 vs 39.7, 8/8; zth 76.6 vs 38.5, 8/8); A's cuts vs clean tip zt 66.8 vs 73.6 (3/8, n.s.), zth 76.6 vs 84.6 (1/8); sheet near parity, FAIL on p95 / sign (zth 6/8)
cost4-V 2026-11-09 07:48:20 took cost lock (E27pD, lane 27p-D, load 4.57)
cost4-V 2026-11-09 08:26:33 released cost lock (E27pD)
cost4-V 2026-11-09 08:27:04 E27pD (27.0 p Debug, engine app E+ContentHitGate port, 16 reps x n f L M, loads <= 28, 1 retake, 0 voids): E vs NT median PASS x4 (3.76-3.94 vs 3.94-4.21); normal p95 n 5.46/5.79 PASS, L 5.39/5.71 PASS; FAST p95 f 6.04/5.67 FAIL (8/16; cost4-E's f PASS refuted), M 5.90/5.83 FAIL; engine start row vs offK: n FAIL (9/16, 4.77 vs 4.49), f FAIL (p95 7.14 vs 6.58), L PASS, M PASS (stL; stLc FAIL p95); vs plain off: n FAIL, f PASS, L FAIL (p95), M FAIL (p95); C2 on the engine build (off vs NT) FAIL x4 (L 14/16 p .002); drops E 1 / off 0 / NT 3
cost4-V 2026-11-09 08:28:03 took cost lock (D27pD, lane 27p-D, load 4.96)
cost4-V 2026-11-09 08:41:18 released cost lock (D27pD)
cost4-V 2026-11-09 08:41:27 took unit lock (full27-HT4, load 5.19)
cost4-V 2026-11-09 08:41:39 D27pD (27.0 p Debug, 8 reps, loads <= 8): cost4-T's proposed D11 cut built as HT4-d (.disabled on isDragging only): vs HT4 stL 2/8 n f L (r0 4.2-4.9 vs 5.9-7.5), M 6/8; vs NT still FAIL x4 (p95 6.5-7.3 vs 5.9-6.3; med 4.69-5.44 vs 4.79-4.93): T's 'r0 ~3.6-3.8 < NT' refuted; HT4's own r0 is spread 0.7-9.2 ms per run and shifted between batches (C27pD med 4.6-5.7, D27pD 4.8-7.5)
cost4-V 2026-11-09 09:06:50 released unit lock (full27-HT4)
cost4-V 2026-11-09 09:07:10 took cost lock (ADE27pD, lane 27p-D, load 5.13)
cost4-V 2026-11-09 09:07:41 full27-HT4 hosted (27.0, 926 tests, load ~5): 4 failing tests: HeaderSlideBehindTests.anAnimatedWidthChangeAtHalfCoverKeepsTheParallax (preferred, counts.bodies), RefreshIndicatorTests.reachEdgeTwinsRegisterWatchersAndUpdateInPlace (both paths: reach watchers 0; cost4-A cut3 suspected: syncReach is in RefreshHostSlot's onAppear, which never fires with no refresher), aRuntimeOverflowChange (pre-existing), aResetThatSwiftUIAnimates (pre-existing); re-runs alone on HT4 / tip+T / clean tip queued
cost4-V 2026-11-09 09:09:57 released cost lock (ADE27pD)
cost4-V 2026-11-09 09:10:24 ADE27pD (27.0 p Debug, E, load ~5): A9 (a) visit+writes per pulled frame, 5 n + 5 f runs: med 0.11-0.18, p95 0.28-0.39, max 0.33-0.80, first 0.19-0.43 ms PASS; (d) UNMEASURABLE on E (fast / tickcache GAPC records carry bytes=0); (e) footprint 6 s after release E 19.27 / 19.50 vs off 18.53 / 18.56 vs N25 21.11 / 21.17 MB PASS (held at 2.5 s: E 22.91 / 27.05 vs N25 22.85 / 22.74)
cost4-V 2026-11-09 09:11:11 took cost lock (T27pR, lane 27pR, load 5.82)
cost4-V 2026-11-09 09:11:33 incident (mine, no other session affected): killing chain2 between batches orphaned its lane.sh / plane.sh T27pR, which took the cost lock at 09:11:11 (1 run); killed at 09:11:33, lock released by its own pid-checked trap, partial T27pR output deleted; chain4 (prioritized order) re-runs T27pR
cost4-V 2026-11-09 09:12:27 took cost lock (T27pR, lane 27pR, load 5.44)
cost4-V 2026-11-09 09:58:25 released cost lock (T27pR)
cost4-V 2026-11-09 09:59:55 took cost lock (A27pR, lane 27pR, load 5.11)
2026-11-09 10:00 cost4-V: T27pR (27.0p Release, 16 reps) verdicts: C2 F vs NT stL FAIL x4 (n 4.68/4.44 p95 6.72/5.71; f p95 7.82/5.12; L 5.47/4.54; M p95 8.38/6.46); pulled med/p95 PASS x4. E vs NT med PASS x4, normal p95 n/L PASS, fast p95 f 6.20/5.82 FAIL, M 5.93/5.92 FAIL. Engine start vs offK: n FAIL (15 reps), f PASS, L FAIL, M FAIL.
cost4-V 2026-11-09 10:03:30 released cost lock (A27pR)
cost4-V 2026-11-09 10:05:00 took cost lock (P27pR, lane 27pR, load 4.14)
cost4-V 2026-11-09 10:07:14 released cost lock (P27pR)
cost4-V 2026-11-09 10:07:14 took unit lock (alone27-ht4, load 5.40)
cost4-V 2026-11-09 10:07:25 released unit lock (alone27-ht4)
cost4-V 2026-11-09 10:07:25 took unit lock (alone27-t0h, load 5.34)
cost4-V 2026-11-09 10:08:09 released unit lock (alone27-t0h)
cost4-V 2026-11-09 10:08:09 took unit lock (hfc175-HT4, load 17.90)
2026-11-09 10:11 cost4-V: A27pR appear (Release, 8 reps): cold ztH 63.6/39.3 8/8 FAIL, zthH 76.0/38.7 FAIL; sheet ztH 54.3/49.2 FAIL, zthH 56.8/50.2 FAIL. P27pR seam-lab cold E vs off 90.5/88.3 (p95 128/96.5) FAIL, vs offK 90.5/90.4 p95 FAIL. Alone re-runs 27.0: reachEdgeTwins FAILS alone on HT4 (both paths), PASSES on clean tip t0h -> HT4 regression; slideBehind parallax passes alone on HT4.
2026-11-09 10:12 cost4-V: chain4 stopped after its hfc175 step (timebox); chain5 started (175D+appear, 175R 8 reps, A2+S4 27pD, reachEdge on T-only, E rows 27p, 27fD 8 reps).
cost4-V 2026-11-09 10:13:01 released unit lock (hfc175-HT4)
cost4-V 2026-11-09 10:13:10 took cost lock (T175D, lane 175D, load 6.99)
cost4-V 2026-11-09 10:59:34 released cost lock (T175D)
2026-11-09 10:59 cost4-V: T175D (17.5 Debug, 16 reps, loads <= 29, 1 retake, 0 voids): C2 F vs NT PASS x4 (stL 4.6-6.0 vs 7.1-7.9); off vs NT PASS x4. E vs NT med PASS x4, normal p95 PASS (n, L), fast p95 f PASS 6.23/6.28, M FAIL 6.81/6.45 (12/16 p .038). Engine start row vs offK FAIL x4 (n 5.44/4.99, f p95 7.66/7.29, L p95 8.15/7.69, M 6.15/4.61).
cost4-V 2026-11-09 11:01:04 took cost lock (A175D, lane 175D, load 5.42)
cost4-V 2026-11-09 11:06:25 released cost lock (A175D)
cost4-V 2026-11-09 11:07:55 took cost lock (P175D, lane 175D, load 4.64)
cost4-V 2026-11-09 11:10:09 released cost lock (P175D)
2026-11-09 11:10 cost4-V: A175D appear (17.5 Debug, 8 reps): cold ztH 49.9/30.0 FAIL, zthH 57.6/36.4 FAIL; sheet ztH 48.2/27.4 FAIL, zthH 51.9/28.3 FAIL; cuts vs clean tip cold ztH 49.9/51.1 (3/8, n.s.), zthH 57.6/58.1 p95 75.2/62.5; sheet ztH 48.2/40.3 (median up). P175D seam-lab cold E vs off 60.5/60.3 p95 66.8/62.1 FAIL, vs offK 60.5/59.2 FAIL.
cost4-V 2026-11-09 11:11:11 took cost lock (T175R, lane 175R, load 9.26)
cost4-V 2026-11-09 11:33:11 released cost lock (T175R)
2026-11-09 11:33 cost4-V: T175R (17.5 Release, measured to 8 reps, loads <= 9, 0 voids): C2 F vs NT FAIL x4 (n 5.14/4.80; f/L/M on p95 7.13/5.53, 5.89/5.87, 6.07/5.89); pulled frames PASS. E vs NT med PASS x4, normal p95 PASS, fast p95 f 6.18/5.78 FAIL, M 6.11/6.07 FAIL. Engine start vs offK: f PASS, n/L/M FAIL.
cost4-V 2026-11-09 11:40:53 took unit lock (alone27-ht4t, load 37.68)
2026-11-09 11:41 cost4-V: A2 27.0p Debug HT4 vs clean tip: 13 screens 0 px at rest; 3 pull variants x2 at 3.0/7.5 s 0 px except a launch-variant home-indicator band (6449 px, bbox y 2583-2598) seen equally A-vs-A and B-vs-B (harness/system). S4: content.body=1 on all 6 launches; header.builder HT4 1/1/1 vs tip 2/1/2.
cost4-V 2026-11-09 11:41:40 released unit lock (alone27-ht4t)
2026-11-09 11:56 cost4-V: E rows 27.0p Debug (E + ContentHitGate port, K = C3): A1 12 sizes 0 px + checkers 0 off x6; A2 0 px x5/x5; A4 1/1/1 all rows (off too); A5 one look (C x4 0 px, C-1 vs K-1 0 px); A6 0 px x6; A7 0 off incl. canvastick (rb frames 236, rb-off 0); A8 hops 2 holds 0 x3; steps 60/120 Hz 0 off, 0 deferrals. reachEdge on T-only 27.0: PASS (regression is cost4-A's).
cost4-V 2026-11-09 11:57:29 took cost lock (T27fD, lane 27fD, load 7.99)
2026-11-09 12:32 cost4-V: 27fD stopped at 1 rep (host load 160-670 from 12:02; timebox): unmeasured. chain5 and children killed; no cost/unit lock of mine left.
2026-11-09 12:33 cost4-V: DONE. Section 16 appended to d76-magnified.md; cost4-V.md, cost4-V.patch, cost4-V-data.tgz saved. Sims s4v-27/s4v-175 deleted; worktrees ht4 ht4t t0h ht4d we removed + pruned; no locks or chains left.
