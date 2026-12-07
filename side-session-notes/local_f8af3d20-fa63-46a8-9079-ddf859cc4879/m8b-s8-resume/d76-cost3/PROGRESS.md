cost3-O 2026-11-08 11:13:53 start: base 7f57020, scratch /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost3/cost3-O
cost3-U 2026-11-08 11:13:53 start: worktrees wtF (7f57020) and wtC (72ca7fc + cost2-V.patch) created
cost3-E 2026-11-08 11:13:59 worktree at 72ca7fc + cost2-V.patch (commit C)
cost3-E 2026-11-08 11:16:29 sims s3e-27 85FE8099-0B47-4CE6-81C6-23C64E726E02 / s3e-175 7EDC02C7-D1B7-4C68-B772-9E2C380477A9 created; building C Debug
cost3-U 2026-11-08 11:18:01 F change applied on head (wtF), patch saved cost3-U-F-head.patch; scratch KVO hook in wtF/wtH demo only
cost3-E 2026-11-08 11:34:34 took cost lock (d1 diag, load 70.55)
cost3-U 2026-11-08 11:54:28 s3u-27 booted (light); F Debug built
cost3-E 2026-11-08 12:19:12 took cost lock (d2 diag, load 197.79)
cost3-U 2026-11-08 12:23:47 27.0 KVO head vs head+F done (kvo27)
cost3-E 2026-11-08 12:26:39 released cost lock (d2)
cost3-U 2026-11-08 12:26:56 27.0 f A5 (C x4, off x2) shots done (a5f27)
cost3-U 2026-11-08 12:26:56 took unit.lock (unit27, load 42.76)
cost3-U 2026-11-08 12:27:33 A5 amended 27.0 f (combined build C, groups B+C x 60/120): C one look over 4 launches (0 px, 4/4 per hold); off 0 px x2; C vs off header-only (17-26k px, y <= 767 px)
cost3-U 2026-11-08 12:27:33 KVO 27.0 head (engine absent): header text redraws per 120 pt pull, magnified: head 6/6/6 (p), 6/6/6 (f) -> with F 2/0/2, 2/2/2; contentsScale writes 0 everywhere; size: head 124/122/124 per pull vs F 0 (re-checking layer identity)
cost3-E 2026-11-08 12:28:58 took cost lock (d4 diag, load 28.55)
cost3-E 2026-11-08 12:29:42 released cost lock (d4)
cost3-E 2026-11-08 12:30:26 took cost lock (d4 diag, load 138.54)
cost3-O 2026-11-08 12:35:25 lldb miss logger (ConformanceState::cacheResult) head 27.0 p: 7 main-thread misses at the pull (5 AnimationFinishingDefinition: HeaderSlotLayout, ContentTransform, HeaderFadeOverlay, HeaderStretchEffect, _ClipEffect<HeaderStretchClip>; 2 TimelineSchedule Equatable); forced 9; appear warm (-ZTronOWarm 7, completion-carrying animated no-op change) -> 0 on p and f
cost3-E 2026-11-08 12:37:14 released cost lock (d4)
cost3-O 2026-11-08 12:40:33 took cost lock (p27d, load 11.27)
cost3-U 2026-11-08 12:47:51 27.0 hosted unit suites (20 header suites, 138 tests, head+F): 1 failing test HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence (progress 0.5, p and f), 11 known issues; re-run alone vs head pending
cost3-O 2026-11-08 12:50:41 released cost lock (p27d)
cost3-E 2026-11-08 12:50:50 27.0 p diag: first raise lands in layout of r3 (tick finds 0 drawn: text not yet under the clip), layers moved not new, nd=1 already (no extra draw); the NEXT tick write costs 0.4-1.2 ms in the contentsScale setter (KVO handler 0.004 ms; same-value KVO warm does not help); start-window max = the C2 row (no engine work there)
cost3-O 2026-11-08 12:53:56 took cost lock (pf27d, load 7.44)
cost3-O 2026-11-08 12:54:21 released cost lock (pf27d)
cost3-O 2026-11-08 12:55:30 took cost lock (pf27d, load 7.06)
cost3-U 2026-11-08 12:56:28 released unit.lock (unit27)
cost3-U 2026-11-08 13:00:56 took unit.lock (unit27F1, load 13.86)
cost3-U 2026-11-08 13:01:23 KVO 27.0 round B (layer identity re-walked 6-7x per run; one header text layer, never replaced): magnified head 6 redraws/pull (p 3/3, f 3/3) -> F 2 (6/6); size head 124/pull (every pull + release frame, 6/6) -> F 0 (6/6); contentsScale writes 0 in 48 runs
cost3-U 2026-11-08 13:03:57 released unit.lock (unit27F1)
cost3-U 2026-11-08 13:03:57 took unit.lock (unit27H1, load 9.40)
cost3-U 2026-11-08 13:07:33 released unit.lock (unit27H1)
cost3-U 2026-11-08 13:07:50 HeaderFallbackSlotTests alone (load 9-14): head 7f57020 fails the same 4 cases as head+F (aRuntimeOverflowChangeFollowsTheSameSequence, q 0.5: drawn height animates 161->145 instead of at once) -> pre-existing on head, not F
cost3-U 2026-11-08 13:10:03 took ztron-ui-lane.lock (hdr27p, load 26.22)
cost3-O 2026-11-08 13:12:40 released cost lock (pf27d)
cost3-E 2026-11-08 13:13:45 took cost lock (d7 diag, load 8.37)
cost3-E 2026-11-08 13:14:28 released cost lock (d7)
cost3-E 2026-11-08 13:14:54 objckvo (one NSObject observer, addObserver + context, no Swift helper / dynamic cast): the first notified write 1.1-1.35 -> 0.06-0.07 ms, handler 5-7 -> 0.1-0.2 us (27.0 p Debug, 2 reps)
cost3-E 2026-11-08 13:15:07 took cost lock (ap1, load 8.39)
cost3-U 2026-11-08 13:16:19 released ztron-ui-lane.lock (hdr27p)
cost3-U 2026-11-08 13:16:38 HeaderUITests on head+F, 27.0 p: 20/20 pass (incl. testHeaderButtonCatchDuringBounceDoesNotFire: catch taps 0, rest taps 1, pull hmax 367.7), load 6-26
cost3-E 2026-11-08 13:17:22 released cost lock (ap1)
cost3-U 2026-11-08 13:17:49 took ztron-ui-lane.lock (hdr27f, load 4.79)
cost3-E 2026-11-08 13:18:12 took cost lock (fp1, load 6.05)
2026-11-08 13:22:21 cost3-O: gate split (HeaderHitGate above layer group) removes pull/release-start text re-display (lldb D1); measuring p27g
cost3-E 2026-11-08 13:23:20 released cost lock (fp1)
cost3-O 2026-11-08 13:23:36 took cost lock (p27g, load 6.72)
cost3-U 2026-11-08 13:24:08 released ztron-ui-lane.lock (hdr27f)
cost3-U 2026-11-08 13:24:15 HeaderUITests on head+F, 27.0 f (forced): Executed 20 tests, with 0 failures (0 unexpected) in 368.815 (368.836) seconds
cost3-U 2026-11-08 13:25:38 took seam.lock ztron-ui-lane.lock (seam27p, load 17.96)
cost3-O 2026-11-08 13:41:45 p27g stopped at rep 3 (gate only O: stL still 11.6/13.8/14.7 med n/f/L, FAIL; gate+warm Ow: 3.95/4.50/4.92 vs NT 4.55/4.08/5.14, borderline). Building final (warm unconditional, zero-duration, gate split)
cost3-O 2026-11-08 13:41:50 p27g stopped at rep 3 (gate only O stL med n/f/L 11.6/13.8/14.7 FAIL; gate+warm Ow 3.95/4.50/4.92 vs NT 4.55/4.08/5.14). Building final (warm unconditional, zero-duration, gate split)
cost3-E 2026-11-08 13:42:03 took cost lock (d8 diag, load 625.29)
cost3-U 2026-11-08 13:50:26 released seam.lock ztron-ui-lane.lock (seam27p)
cost3-U 2026-11-08 13:51:15 A3 seam 27.0 p (combined C vs off, load 12-829): pull text PASS 0.167/0/0.12 vs 0.333/0/0.03; ctext PASS 0.167/0/0.06 vs 0.167/0/0.03; rotate hh120 PASS lat 0.406 vs 0.112; width hh60 PASS lat 0.377 vs 0.384; appbanner refit PASS 0.5/0/0.06 vs 0.5/0/0.11; fling-hold C overlap 76.7 jumps 0.19 vs off overlap 0 (84 of 272 frames measured, load 270-317): re-run alone queued
cost3-O 2026-11-08 13:54:40 final build (b2638dc): 0 px vs head at rest/hold/after (27.0 p and forced, Debug); misses at pull 0 (p) / 1 Selector Hashable (forced, not ours); counters content.body 1, header.builder 2, header.content 1 as head (header.frame +1 at appear); starting p27D 16 reps NT/O
cost3-O 2026-11-08 13:59:11 took unit lock (u27, load 449.32)
cost3-U 2026-11-08 14:01:13 took seam.lock ztron-ui-lane.lock (seam27f, load 248.79)
cost3-E 2026-11-08 14:07:17 released cost lock (d8)
cost3-E 2026-11-08 14:08:35 fast-pull draw: engine redraw at s~2.5 costs d 1-4 ms/frame (forced display, d8); inherent to crisp raster, no cut without blur. Starting final 27.0 p Debug batch fin27pD (NT off C E; n f L M; 16 reps)
cost3-E 2026-11-08 14:08:35 took cost lock (fin27pD, load 19.07)
cost3-O 2026-11-08 14:13:16 released unit lock (u27): UNIT u27 rc=65
cost3-O 2026-11-08 14:13:58 took unit lock (uH, load 126.43)
cost3-U 2026-11-08 14:15:12 released seam.lock ztron-ui-lane.lock (seam27f)
cost3-O 2026-11-08 14:15:34 released unit lock (uH): UNIT uH rc=65
cost3-U 2026-11-08 14:15:41 A3 seam 27.0 f: pull text, ctext, rotate hh120, width hh60, appbanner refit PASS for C and off (|seam| <= 0.5, lateral <= 0.39, jumps <= 0.13); fling-hold C overlap 78.7 jumps 2.46 = a 2.5 s recorder stall (frames 185->186, t 12.70->15.22, load 106-206) vs off overlap 75.0 jumps 0.19: re-run alone queued
cost3-O 2026-11-08 14:15:47 unit suites (11 suites, 129 tests) on final: only HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence q 0.5 fails (4 issues), identical on head 72ab52c: pre-existing
cost3-E 2026-11-08 14:21:45 took cost lock (fin27pD, load 89.80)
cost3-E 2026-11-08 14:21:59 restarted 27.0 chain leaner (8 reps/speed, NT off E; start row pooled n+f and L+M = 16 pairs); plane/ap trap now set after the lock is taken
cost3-U 2026-11-08 14:22:54 pixels 27.0 head vs head+F (seam lab, 120 pt pull, hold + after release, magnified + size, p + f, 2 launches): 16/16 0 px (rows 186-2580; home indicator excluded, varies run to run)
cost3-E 2026-11-08 14:35:00 E release frames +~1 ms/frame vs C in fp1 (R2-19 sum E 70-81 vs C 27-75): stopped the final chain to attribute by token (d9: C, lean, objckvo, gate, all; f; 3 reps)
cost3-E 2026-11-08 14:35:00 took cost lock (d9 diag, load 129.04)
cost3-E 2026-11-08 14:38:46 released cost lock (d9)
cost3-O 2026-11-08 14:38:48 took cost lock (fin27pD-O, load 15.77)
cost3-E 2026-11-08 14:39:28 d9 (3 reps/token, f): release cost bimodal per RUN in every token (C R-sum 52-56, lean 22-68, objckvo 49-61, gate 41-56, all 48-72); slow runs are uniformly ~3x slower (visit 0.25 vs 0.08 ms, same apply/redraw counts): host scheduling, no token. E frozen = gate,objckvo (lean dropped: no appear/pull gain, more risk). Final chain restarted
cost3-U 2026-11-08 14:49:58 took seam.lock ztron-ui-lane.lock (fh27p-r1, load 87.66)
cost3-E 2026-11-08 14:50:47 17.5 round-2 drops (cost2-V data): Debug rep 6 one frame busy 36.9 ms, commit 9.1 ms, 2 run-loop iterations at release +37 ms; Release rep 2 three frames 28-34 ms busy at release +163..245 ms (commit < 0.2). Final chain reordered: 17.5 first (drops), then 27.0 p, appear, rows, 27.0 f, Release
cost3-U 2026-11-08 14:55:20 released seam.lock ztron-ui-lane.lock (fh27p-r1)
cost3-U 2026-11-08 14:56:02 fling-hold 27.0 p re-run alone (load 16-36 at start): C overlap 73.0 jumps 0.19/0.19/0.07 vs off overlap 76.3 jumps 0.13/0.13/0.07 (both the lab's by-construction FAIL, = D69 as in gap-V); second reps dropped for time, 27.0 f re-run next
cost3-U 2026-11-08 15:26:34 took seam.lock ztron-ui-lane.lock (fh27f-r1, load 7.62)
cost3-U 2026-11-08 15:28:41 released seam.lock ztron-ui-lane.lock (fh27f-r1)
cost3-U 2026-11-08 15:29:14 fling-hold 27.0 f re-run alone (load 7-9): C overlap 78.0 jumps 0.30/0.30/0.08 vs off overlap 77.3 jumps 2.46 (off now has the 2.46: the same 42.7 pt first frame of the 2nd XCUI fling after a 2.4-3.5 s static gap in the variable-rate recording, seen once in C and once in off over 2 runs each) -> C = D69 (lab FAIL by construction)
cost3-O 2026-11-08 15:29:36 released cost lock (fin27pD-O)
cost3-O 2026-11-08 15:29:36 took cost lock (ap27pD-O, load 9.61)
cost3-O 2026-11-08 15:30:21 27.0 p Debug C2 row (16 pairs, O = final vs NT): stL med/p95 n 4.69/8.10 vs 4.37/7.46 FAIL (sign 7/15 ok), f 3.71/6.91 vs 4.32/12.48 PASS, L 4.44/7.96 vs 4.50/20.34 PASS; pull med/p95 PASS all (1.1-1.2 / 2.0-2.2 vs 4.0-4.2 / 5.7-6.0). Head before (p27d): stL med 9.76/11.73/11.63
cost3-O 2026-11-08 15:31:51 released cost lock (ap27pD-O)
cost3-O 2026-11-08 15:32:03 27.0 p Release apps installed (Hr-h head, Or final)
cost3-O 2026-11-08 15:32:04 took cost lock (fin27pR-O, load 8.62)
cost3-E 2026-11-08 15:32:30 s3e-175 booted (light, AX 0), Debug app installed
cost3-U 2026-11-08 15:37:41 took ztron-ui-lane.lock (sens27p, load 10.44)
cost3-U 2026-11-08 15:38:06 released ztron-ui-lane.lock (sens27p)
cost3-U 2026-11-08 15:38:28 test sensitivity: testHeaderButtonCatchDuringBounceDoesNotFire on a scratch build with both gate halves open (wtS), 27.0 p: FAILS the first assertion (catch taps 1 != 0); on head+F it passes on 27.0 p and f
cost3-U 2026-11-08 15:42:09 17.5 KVO head vs head+F (3 runs each): magnified 2/2/2 redraws per pull both, size 0 both, contentsScale writes 0: F neutral on 17.5; pixels head vs head+F 8/8 0 px (hold + after, magnified + size, 2 launches)
cost3-U 2026-11-08 15:49:04 took ztron-ui-lane.lock (hdr175, load 4.51)
cost3-O 2026-11-08 15:52:06 released cost lock (fin27pR-O)
cost3-E 2026-11-08 15:52:07 took cost lock (fin175D, load 6.56)
cost3-O 2026-11-08 15:53:14 27.0 p Release C2 row (O final vs NT): stL med/p95 n 4.18/6.18 vs 4.75/12.72 PASS (12 pairs), f 4.05/7.14 vs 4.33/6.46 FAIL on p95 (15 pairs), L 4.37/26.65 vs 5.45/58.19 PASS (14); pull med/p95 PASS. Appear Debug: O max-frame med 79.9 vs head 70.9 (5/8 above): testing a deferred warm
cost3-U 2026-11-08 15:54:09 released ztron-ui-lane.lock (hdr175)
cost3-U 2026-11-08 15:54:23 HeaderUITests on head+F, 17.5: 20/20 pass (catch taps 0, rest taps 1, hmax 363); all three lanes green
cost3-E 2026-11-08 16:00:19 released cost lock (fin175D)
cost3-E 2026-11-08 16:00:19 17.5 Debug batch done
cost3-E 2026-11-08 16:00:19 took cost lock (d10 diag, load 8.00)
cost3-U 2026-11-08 16:00:39 took seam.lock ztron-ui-lane.lock (flick175, load 7.23)
cost3-E 2026-11-08 16:01:36 17.5 Debug fin175D (8 pairs/speed, loads 6-10): drops 0 in 16 runs each for NT/off/C/E; E vs NT med 4.05/3.99 vs 4.13/4.27 PASS, p95 f 5.68 vs 5.75 PASS, n 5.29 vs 5.66 PASS; start row E vs off pooled f+n 16 pairs: above 8/16, p95 6.99 vs 7.38, med 5.19 vs 4.78 FAIL (C 11/16, 5.20 vs 4.78)
cost3-U 2026-11-08 16:03:12 released seam.lock ztron-ui-lane.lock (flick175)
cost3-U 2026-11-08 16:03:44 17.5 XCUI flicks with field + label (testVerifyFlicks, combined build, load 7-178): C 0/0/0 off 1:1 of 286/288/292 magnified (platform 0); CnoP 12/9/8 off (all platform layers): P's claim confirmed
cost3-E 2026-11-08 16:04:01 released cost lock (d10)
cost3-O 2026-11-08 16:04:02 took cost lock (apdf27pD-O, load 54.97)
cost3-E 2026-11-08 16:04:04 s3e-175 shut down
cost3-E 2026-11-08 16:04:39 s3e-27 booted, Debug app installed
cost3-O 2026-11-08 16:10:59 released cost lock (apdf27pD-O)
cost3-E 2026-11-08 16:11:01 took cost lock (fin27pD, load 11.48)
cost3-O 2026-11-08 16:15:16 deferred final d383bf9: misses at pull 0 (p) / 1 Selector Hashable (forced); 0 px vs head rest/hold/after p and forced; starting 27.0 forced Debug row
cost3-O 2026-11-08 16:25:15 took unit lock (u27b, load 6.77)
cost3-E 2026-11-08 16:25:43 released cost lock (fin27pD)
cost3-E 2026-11-08 16:25:43 took cost lock (ap16, load 6.82)
cost3-E 2026-11-08 16:26:33 27.0 p Debug fin27pD (8 pairs/speed, loads 6-11): E vs NT med PASS n/f/L/M 3.81/3.92/3.88/4.04 vs 4.29/4.02/4.36/4.20; p95 PASS n 5.17/5.91, L 5.21/5.98, M 5.51/5.95, FAIL f 5.83 vs 5.64 (6/8, p95x 5.63 vs 5.65 PASS); drops E 1 (host stall, cpu 6.7 of 72.6) vs off 4 vs NT 2; start row E vs off n+f 9/16 med 10.08 vs 10.07 p95 17.2 vs 20.2; L+M (off L2 void, 366 ms stall) 10/16 med 10.24 vs 10.38 p95[cpu] 18.3 vs 16.9: C2 (10 ms in both) decides
cost3-E 2026-11-08 16:27:59 released cost lock (ap16)
cost3-E 2026-11-08 16:28:33 took cost lock (hold bin/reg3.sh)
cost3-U 2026-11-08 16:30:57 took seam.lock ztron-ui-lane.lock (seam175, load 6.35)
cost3-E 2026-11-08 16:33:47 27.0 p regression rows done
cost3-O 2026-11-08 16:35:04 released unit lock (u27b): UNIT u27b rc=65
cost3-O 2026-11-08 16:35:48 took unit lock (u27c, load 7.68)
cost3-E 2026-11-08 16:38:10 released cost lock (hold bin/reg3.sh)
cost3-E 2026-11-08 16:38:11 took cost lock (fin27f, load 4.99)
cost3-U 2026-11-08 16:38:27 released seam.lock ztron-ui-lane.lock (seam175)
cost3-E 2026-11-08 16:38:40 appear ap16 (27.0 p Debug, 8 reps, cpu): E 88.6 vs off 81.5 (above 6/8), C 83.0 (5/8): E pooled med above off FAIL. Rows 27.0 p (reg3, label C = E): A1 12 sizes 0 px vs round-2 C, checkers off 0 (fast/norm/norm25), A7 appear/tick/ctick(rb 202, rb-off 0)/dark/rotate/width off 0, steps 0/0; tick row exercises the objc KVO re-apply (6 resets, off 0)
cost3-U 2026-11-08 16:38:52 A3 seam 17.5 (load 5-9): pull text, ctext, rotate hh120, width hh60, appbanner refit PASS for C and off (|seam| <= 0.5, lateral <= 0.31, jumps <= 0.13); fling-hold C overlap 69.2 jumps 0.13 = off 75.8 / 0.13 (D69). All rows measured; cleanup next
cost3-U 2026-11-08 16:40:14 DONE. F on head: HeaderUITests 20/20 on 27.0 p / f / 17.5, F's test passes (and fails with the gate open), unit: 1 pre-existing head failure; redraws 27.0 6->2 (magnified), 124->0 (size), 17.5 neutral; 0 px. Combined: A3 15/15 rows PASS C and off + fling-hold = D69 on 3 lanes; A5 27.0 f one look x4; 17.5 flicks C 0/0/0, CnoP 12/9/8. Patch cost3-U-F-head.patch (= cost3-U.patch) applies on 7f57020 and tip f0e6d31; sims deleted, worktrees removed + pruned, no lock or chain left.
cost3-E 2026-11-08 16:44:19 released cost lock (fin27f)
cost3-E 2026-11-08 16:44:20 took cost lock (fin27pR, load 5.96)
cost3-E 2026-11-08 16:44:59 27.0 f (forced fallbacks, Debug, 8 pairs/speed): E vs NT med PASS f/n 3.52/3.90 vs 4.08/4.34; p95 n 5.22 vs 5.92 PASS, f 5.96 vs 5.60 FAIL (5/7, E f2 void: 172 ms host stall); start row f+n 15 pairs E vs off 6/15 med 10.99 vs 11.31 p95 19.1 vs 19.8 PASS; drops E 2 (both P1 = C2 row, 18.7/19.1 ms main-thread) vs off 1 (P1) vs NT 0
cost3-O 2026-11-08 16:46:06 released unit lock (u27c): UNIT u27c rc=65
cost3-O 2026-11-08 16:46:53 deferred warm (50 ms asyncAfter) REJECTED: HeaderStretchContentTests.anAnimatedSwitchMorphsInsideTheFrame fails (mid.count < 10, deterministic alone): a share switch before the deferred reset morphs from the out-of-range warm value; back to the in-appear warm b2638dc (unit suites green but the pre-existing aRuntimeOverflow)
cost3-O 2026-11-08 16:47:37 rebuilt in-appear warm (b13deef == b2638dc), starting 27.0 forced Debug row
cost3-E 2026-11-08 16:50:29 released cost lock (fin27pR)
cost3-O 2026-11-08 16:50:32 took cost lock (fin27fD-O, load 7.16)
cost3-E 2026-11-08 16:50:57 27.0 p Release fin27pR (8 pairs/speed): E vs NT med PASS 3.67/3.79 vs 3.70/4.09; p95 n 5.26 vs 5.82 PASS, f 6.10 vs 5.57 FAIL (5/8); start row 16 pairs E vs off 6/16 med 11.34 vs 11.52 p95 17.1 vs 17.8 PASS; drops E 1 vs off 1 (both P1 = C2 row). Starting 17.5 Release
cost3-E 2026-11-08 16:51:11 s3e-175 booted, Release app installed
cost3-O 2026-11-08 17:05:20 released cost lock (fin27fD-O)
cost3-E 2026-11-08 17:05:20 took cost lock (fin175R, load 7.26)
cost3-E 2026-11-08 17:11:28 released cost lock (fin175R)
cost3-O 2026-11-08 17:11:28 took cost lock (pff27, load 4.60)
cost3-E 2026-11-08 17:11:31 s3e-175 shut down
cost3-E 2026-11-08 17:11:47 17.5 Release fin175R (8 pairs/speed, loads 5-7): E vs NT med PASS 3.98/3.95 vs 4.21/4.35; p95 n 5.47 vs 5.92 PASS, f 5.88 vs 5.83 FAIL (6/8, p95x 5.88 vs 5.91 PASS); drops 0/0/0; start row E vs off 8/16 med 5.04 vs 4.82, p95 7.61 vs 6.32 FAIL
cost3-E 2026-11-08 17:12:30 done: outcome open; notes cost3-E.md, patch cost3-E.patch; sims s3e-27 / s3e-175 deleted, worktree removed and pruned, no lock held
cost3-O 2026-11-08 17:18:36 released cost lock (pff27)
cost3-O 2026-11-08 17:19:01 27.0 forced Debug C2 row (16 pairs): stL med n/f/L 5.89/6.73/7.00 vs NT 4.46/4.92/4.64 FAIL; pull med/p95 PASS; forced start-window xctrace O 5.5 vs NT 7.4 vs head 17.0 samples/run (residual unattributed)
cost3-O 2026-11-08 17:19:01 done: outcome open; notes cost3-O.md, patch cost3-O.patch (+ cost3-O-library.patch); cleaning up
cost3-V 2026-11-08 17:22:26 start: worktree wH = 7f57020 + cost3-O.patch + cost3-U F-head (test, docs, comment)
cost3-V 2026-11-08 17:30:13 s3v-27 booted (light, AX 0); Debug apps H / C3full / h0 / E installed
cost3-V 2026-11-08 17:35:36 took cost lock (A27pD, lane 27pD, load 11.39)
cost3-V 2026-11-08 17:50:46 builds: H (7f57020+O+U, cpu meter), h0 (head lib), C3full (72ca7fc+cost2-V+E + O warm ported: ContentTransform w, clock warm tick, header leaves spare scalar incl. raster tick; HitGate already in cost2-V), HT/t0 tip trees prepared (O-library does NOT apply on tip 80f5ad9: HeaderFrameModifier conflicts, mapped by hand). A27pD running (NT H off offK C3 h0, 16 reps x n f L M)
cost3-V 2026-11-08 18:36:57 took ztron-ui-lane.lock dev.lock (hdr27p, load 116.21)
cost3-V 2026-11-08 18:46:33 released ztron-ui-lane.lock dev.lock (hdr27p)
cost3-V 2026-11-08 18:47:20 UI: HeaderUITests on H (27.0 p, Debug) 20/20 incl. testHeaderButtonCatchDuringBounceDoesNotFire (load 116 -> 24); Hd reinstalled
cost3-V 2026-11-08 19:05:09 released cost lock (A27pD)
cost3-V 2026-11-08 19:07:32 A27pD done (16 reps): C2 row H vs NT FAIL n/f/L/M (h0 12.3 -> H 5.2 vs NT 4.4); engine start row C3 vs off FAIL n/f/M, PASS L; C3 n drops 5 vs off 0 (busy >> cpu frames, only at the 1 s pull). Starting A2 (C3 vs E vs off, n, 16 reps)
cost3-V 2026-11-08 19:07:33 took cost lock (A2, lane 27pD, load 5.89)
cost3-V 2026-11-08 19:17:38 released cost lock (A2)
cost3-V 2026-11-08 19:18:11 A2 (27.0 p Debug n, 16 reps): C3 drops 0 (A's 5 not reproduced: host), C3 (port) vs E (pre-port) start 4.64 vs 11.99 (1/14), C3 vs off start 7/15 med 5.01 vs 4.93 FAIL (+0.08), NTc = NT (med 4.03 vs 4.07). Starting 27.0 p rows: hreg (H vs h0) + reg (C3full vs E)
cost3-V 2026-11-08 19:47:42 took cost lock (T27pD, lane 27pD, load 142.41)
cost3-V 2026-11-08 19:57:03 reg-27p INVALID (shot.sh defaulted to the H app for the C shots: engine never on); fixed (SHOTB), re-running. Port pixel check (BID explicit): C3full = E app engine on 0 px at holds 1.04 / 1.24 (x2), engine off C3full = E app 0 px at 1.24 (101 px launch noise at 1.04 in both)
cost3-V 2026-11-08 20:13:21 released cost lock (T27pD)
cost3-V 2026-11-08 20:28:10 took cost lock (AP27pD, load 21.36)
cost3-V 2026-11-08 20:41:27 released cost lock (AP27pD)
cost3-V 2026-11-08 20:41:35 took cost lock (X27p, load 4.92)
cost3-V 2026-11-08 20:41:52 AP27pD appear (27.0 p Debug, 12 reps, max frame med): NTs 31.2, h0 92.1, H 89.3, off 92.2, offK 91.3, C3 96.2 (C3 above off 5/12, pooled med +4.0 FAIL); every ZTron config ~3x NTs (pre-existing). reg-27p all 0 px / 0 off, A4 1/1/1, A8 hops 2. chainC: X27p (a)/(d)/(e) -> A27pR (n L 16) -> A27fD (8) -> 17.5
cost3-V 2026-11-08 20:46:17 released cost lock (X27p)
cost3-V 2026-11-08 20:46:18 27.0 p Release apps installed (Hr, Cr); chainB re-plan for the timebox
cost3-V 2026-11-08 20:46:18 took cost lock (A27pR, lane 27pR, load 15.94)
cost3-V 2026-11-08 21:05:35 released cost lock (A27pR)
cost3-V 2026-11-08 21:05:36 took cost lock (A27fD, lane 27fD, load 4.31)
cost3-V 2026-11-08 21:06:46 X27p: A9 (a) visit+writes p95 0.33-0.58 max 0.97 (first incl.) PASS, (d) 0.998-1.001 PASS, (e) C3 +1.0 MB vs off, N25 +4.1 PASS. A27pR (27.0 p Release, 16 reps n L): C2 row H vs NT n 12/16 p .038 med 5.83 vs 4.77 FAIL, L 5.44 vs 5.07 FAIL (O's Release n / L PASS refuted); off(C3 app) vs NT p95 only FAIL; engine start C3 vs off n 5.45 vs 4.47, L 4.26 vs 3.94 FAIL (n.s.); pulled C3 vs NT PASS
cost3-V 2026-11-08 21:27:29 released cost lock (A27fD)
cost3-V 2026-11-08 21:28:41 A27fD (27.0 forced Debug, 8 reps x n f L M): C2 row H vs NT pooled 1s 13/16 p .011 med 6.76 vs 4.80 FAIL, 4s 6.11 vs 5.16 FAIL; off(C3 app) vs NT 12/16 p .038 both FAIL; engine start C3 vs off pooled FAIL (tails, n.s.); C3 vs NT med PASS, normal p95 PASS, fast p95 f 5.79 = 5.79 FAIL / M 5.93 vs 5.77 FAIL; drops C3 L 2 (1 host gap) vs off 0
cost3-V 2026-11-08 21:29:54 s3v-27 shut down; s3v-175 booted (light, AX 0), Debug apps installed
cost3-V 2026-11-08 21:29:55 took cost lock (A175D, lane 175D, load 98.65)
cost3-V 2026-11-08 22:39:03 A175D cut at 7 reps (timebox; host load 100-600 stalled it 21:45-22:40); 17.5 Release, X175 and flicks dropped; running hreg175, reg175 (a1 a2 a7 st), unit suites wC / wT
cost3-V 2026-11-08 22:39:39 A175D (17.5 Debug, 7 reps x n f L M, cut): C2 row PASS (H 4.87 / 4.84 vs NT 8.21 / 7.64 pooled; off 4.77 / 4.84); engine start C3 vs off FAIL (1 s 8/14 med 5.69 vs 4.77; 4 s 5.07 vs 4.84; n 6/7 and M 6/7 p .062); C3 vs NT med / normal p95 PASS, fast p95 f PASS 6.07 vs 6.16, M FAIL 6.02 vs 5.81; drops 0 everywhere
cost3-V 2026-11-08 23:09:22 took unit.lock (unitC, load 49.29)
cost3-V 2026-11-08 23:19:52 released unit.lock (unitC)
cost3-V 2026-11-08 23:19:52 took unit.lock (unitT, load 40.54)
cost3-V 2026-11-08 23:51:11 released unit.lock (unitT)
cost3-V 2026-11-08 23:52:44 took unit.lock (unitT0, load 252.75)
cost3-V 2026-11-09 00:01:01 released unit.lock (unitT0)
cost3-V 2026-11-09 00:01:28 units 17.5: C3full 19 suites 137/137 pass; tip mapping (HT + ee0eaed tests) 190 tests: HeaderFallbackSlot (pre-existing, also on clean tip) + 3 HeaderFittingContent tests fail that pass on the clean tip (re-running alone)
cost3-V 2026-11-09 00:11:36 took unit.lock (unitT2, load 272.68)
cost3-V 2026-11-09 00:15:28 released unit.lock (unitT2)
cost3-V 2026-11-09 00:17:02 done: section 15 written to d76-magnified.md; cost3-V.md + cost3-V.patch (3 parts) saved; sims s3v-27 / s3v-175 deleted; worktrees wH wH0 wC wT wT0 removed + pruned; no lock of mine held (UI / seam / unit locks held by fix1)
