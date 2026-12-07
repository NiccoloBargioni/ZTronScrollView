cost5-E 2026-11-09 12:44:25 start: scratch worktree w = 72ca7fc + cost4-V Part 2 (b1ba8b4) + Part 4 harness (55aca83) + D11 narrowing port (598dc60); tip fa4278b
cost5-C 2026-11-09 12:47:38 start: worktree w at HT5 = fa4278b + cost4-T.patch (c425858) + D11 narrowing (4a0f47b); sims s5c-27 A2A5502F-2271-4CF9-BEA3-BBBF721E70BC, s5c-175 212D06A4-D3EA-4F9B-84B3-6C41A4B685F8
cost5-A 2026-11-09 12:48:57 started; worktree /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost5/cost5-A/w at fa4278b; HT5=c19ea29 (T.patch + D11 narrowing); sims s5a-27 BD65E2C6-0CE2-461F-8FE9-831CCA73CCBA, s5a-175 6F1E4AE6-ADAF-4B19-AF11-3018F558C510
cost5-E 2026-11-09 12:53:42 booted s5e-27 (27.0), Ed (Debug, diag build 458285e) installed
cost5-A 2026-11-09 13:01:23 took unit lock (ri27, load 273.10)
cost5-A 2026-11-09 13:05:10 released unit lock (ri27)
cost5-A 2026-11-09 13:06:16 RefreshIndicatorTests 27.0 (both paths) on b24d059 (cut3 fix + 2 new hosted tests): 29/29 pass, reachEdgeTwins incl.
cost5-A 2026-11-09 13:09:25 took unit lock (full27, load 234.43)
cost5-E 2026-11-09 13:09:55 took cost lock (trace TR1, load 339.38)
cost5-E 2026-11-09 13:14:56 released cost lock (trace TR1)
cost5-E 2026-11-09 13:28:08 took cost lock (trace TR2, load 264.91)
cost5-E 2026-11-09 13:30:59 released cost lock (trace TR2)
cost5-A 2026-11-09 13:34:52 released unit lock (full27)
cost5-A 2026-11-09 13:36:09 full hosted 27.0 (p+f) on b24d059: 928 tests, 23 issues (11 known), load 234-345; non-known: HeaderFittingContent x3 (movesIn500 / step), HeaderFallbackSlot aWidthChangeInAHold, HeaderSlideBehind anAnimatedWidth (known passes-alone); re-running alone
cost5-E 2026-11-09 13:37:18 s5e-175 booted (27 shut down), Ed lean build 23420f1; Er built
cost5-E 2026-11-09 13:37:18 took cost lock (trace TR3, load 460.06)
cost5-E 2026-11-09 13:40:29 released cost lock (trace TR3)
cost5-E 2026-11-09 13:41:40 took cost lock (trace TR4, load 256.28)
cost5-A 2026-11-09 13:43:24 took unit lock (hdr27, load 215.34)
cost5-E 2026-11-09 13:49:28 released cost lock (trace TR4)
cost5-A 2026-11-09 13:52:19 released unit lock (hdr27)
cost5-E 2026-11-09 13:52:24 took cost lock (trace TR5, load 149.65)
cost5-A 2026-11-09 13:53:07 hdr27 re-run alone (E1 3fa1999, load 150-215): 98 tests 12 issues (3 known); failing set differs from the full run (movesIn500 frame-count rows in HeaderFittingContent): load-flaky, to compare with the clean tip
cost5-A 2026-11-09 13:54:14 order probe 27.0 p and f (dd = b24d059 + diag log): appear container, appear refresh hooks; step1 position, limits, sizing, anchor once each; step2 refresh signature, reach: exact
cost5-E 2026-11-09 13:58:48 released cost lock (trace TR5)
cost5-E 2026-11-09 14:00:02 took cost lock (trace TR6, load 263.41)
cost5-E 2026-11-09 14:01:05 released cost lock (trace TR6)
cost5-E 2026-11-09 14:02:33 took cost lock (trace TR7, load 116.56)
cost5-E 2026-11-09 14:04:07 released cost lock (trace TR7)
cost5-E 2026-11-09 14:04:40 found: 17.5 first layout raise 0.7-0.9 ms cpu was spike-flag parsing (argv bridged per flag); argv cached + flags primed at launch -> 0.18-0.20 ms cpu
cost5-E 2026-11-09 14:04:40 took cost lock (trace AT1, load 320.57)
cost5-E 2026-11-09 14:14:36 released cost lock (trace AT1)
cost5-E 2026-11-09 14:18:23 privwarm without bounds re-measured (27.0 wall: first notified write 0.040-0.045 ms vs 0.089-0.132 without warm, bounds variant 0.076; 17.5 cpu: no difference E 0.27/E0 0.25/fwarm 0.21 ms tick); passes the regex gate but writes a private layer outside 5.2 as written -> candidate E5 drops privwarm (fwarm inside the rules: no measurable gain, dropped too)
cost5-E 2026-11-09 14:18:23 (d) store bytes now recorded on fast + tickcache paths (27.0 smoke: ratio to s^2*rest 0.989..1.000)
cost5-E 2026-11-09 14:18:23 17.5 attribution (cpu, load ~300, 4 reps, D11 port): P0 offK 2.9-3.3 (round 4 ~5: narrowing removes the .disabled flip at P0); first pulled frame P2 offK 1.8, P3(probes only) 1.7-1.8, E 2.3-3.4 (first redraw), Ens 2.1-2.8
cost5-E 2026-11-09 14:18:23 regression chain chainR (pid 17104): Er built 14:16, reg-175 running
cost5-C 2026-11-09 14:22:33 took cost lock (diag it6, load 6.46)
cost5-C 2026-11-09 14:26:32 released cost lock (diag it6)
cost5-A 2026-11-09 14:26:52 took cost lock (m27pD, lane 27p-D, load 14.37)
cost5-C 2026-11-09 14:42:38 took unit lock (ig27, load 68.38)
cost5-C 2026-11-09 14:43:38 released unit lock (ig27)
cost5-C 2026-11-09 14:43:59 took unit lock (igOld27, load 53.30)
cost5-C 2026-11-09 14:44:50 released unit lock (igOld27)
cost5-C 2026-11-09 14:46:37 hosted InteractionGateTests 27.0: HT5 2/2 (both paths) pass; pre-narrowing build c425858 fails controlsStayEnabledDuringMotion on both paths (sensitivity)
cost5-C 2026-11-09 15:00:50 took unit lock (full27-ht6, load 297.78)
cost5-A 2026-11-09 15:11:50 disk full (596 MB free machine-wide at ~15:05); freed my dd-h-* (417 MB, apps kept)
cost5-C 2026-11-09 15:12:23 HT6 (fabb427): transaction-only motions fed by drawn frames (probe drawn sink, main hop per drawn frame); clock only for the settle ticks; diag check 27.0: r0 has no clock body/tick, didScroll 120 = HT5, 2 clock ticks per run (HT5 127). Full hosted 27.0 running; verdict batch v27pD-a (NT F5 F6) queued on the cost lock
cost5-A 2026-11-09 15:12:55 released cost lock (m27pD)
cost5-A 2026-11-09 15:12:55 took cost lock (m27pR, lane 27p-R, load 22.86)
cost5-A 2026-11-09 15:20:04 released cost lock (m27pR)
cost5-C 2026-11-09 15:20:32 took cost lock (v27pD-a, lane 27pD, load 30.36)
cost5-A 2026-11-09 15:21:09 27.0 p appear (b24d059 = HT5+cuts1-4 fixed cut3), 6-7 reps (file-name case collision ztH/zth cost reps; zth Debug re-running): cold D zt 66.3 vs nat 31.1 FAIL, HT5 84.3; zthH(HT5) 94.4 vs nath 41.2; R zt 53.2 vs 31.5 FAIL, zth 70.9 vs 30.0 FAIL; vs HT5 R -11 / -9 ms PASS; cut3 alone (n3 71.0 vs 68.6) no gain; E1 63.8 vs 68.6 ns; -ZTWarm 67.7 ns. Sheets near native, fail on p95/median by 3-4 ms
cost5-C 2026-11-09 15:26:26 released unit lock (full27-ht6)
cost5-C 2026-11-09 15:32:55 took unit lock (dbg27, load 290.93)
cost5-C 2026-11-09 15:33:14 released unit lock (dbg27)
cost5-C 2026-11-09 15:41:15 took unit lock (dbg27, load 439.05)
cost5-C 2026-11-09 15:42:33 released unit lock (dbg27)
cost5-C 2026-11-09 16:23:11 took unit lock (dbg27, load 291.78)
cost5-C 2026-11-09 16:25:21 released unit lock (dbg27)
cost5-A 2026-11-09 16:25:52 took unit lock (sub27-a2, load 294.33)
cost5-A 2026-11-09 16:26:09 released unit lock (sub27-a2)
cost5-A 2026-11-09 16:26:09 took unit lock (sub27-ht5, load 226.63)
cost5-A 2026-11-09 16:26:11 attribution 27.0 Debug cold window (lldb, main thread, a2d): zt vs nat: AG attrs 2195/1665, conformance misses 272/62, generic value metadata 1674/559 (extra: ModifiedContent +136, _GraphValue +128, Static/DynamicBody +70, conditional/view-list machinery ~+150, Array +55, Optional +33), mangled-name lookups 3796/919 (SwiftUICore +1359, libswiftCore +713, ZTron image +876): per-distinct-type SwiftUI graph machinery
cost5-A 2026-11-09 16:26:59 released unit lock (sub27-ht5)
cost5-A 2026-11-09 16:29:54 took unit lock (sub27-a2, load 116.56)
cost5-A 2026-11-09 16:38:40 released unit lock (sub27-a2)
cost5-A 2026-11-09 16:38:40 took unit lock (sub27-ht5, load 156.91)
cost5-A 2026-11-09 16:47:17 released unit lock (sub27-ht5)
cost5-C 2026-11-09 16:47:27 took unit lock (dbg27b, load 31.61)
cost5-A 2026-11-09 16:47:57 hosted 27.0 (p+f) subset HeaderFitting/FallbackSlot/SlideBehind/RefreshRetract/RefreshIndicator: candidate a2 (dc0e8fb) 98 tests, 9 issues (3 known), failing aReset, aRuntimeOverflow (known), anAnimatedWidthChange (known passes alone); HT5 113cc50 96 tests, 12 issues (3 known), failing aReset, aRuntimeOverflow, optionChangesIntoAndOutOfFollowsAnimate; header frame-count rows load-flaky on both. Patch + HT5 delta apply cleanly on tip b1a4a13
cost5-C 2026-11-09 16:48:20 released unit lock (dbg27b)
cost5-C 2026-11-09 16:48:37 took unit lock (full27-ht6b, load 13.64)
cost5-A 2026-11-09 16:49:13 shots 27.0 p Debug HT5 vs a2: 0 0 0 0 0 0 0 0 0 0 0 0 0 (counters.diff) 
cost5-C 2026-11-09 16:51:03 released cost lock (v27pD-a)
cost5-C 2026-11-09 16:51:03 took cost lock (tog7 diag, load 8.18)
cost5-A 2026-11-09 16:51:28 took cost lock (m27pD2, lane 27p-D, load 8.97)
cost5-C 2026-11-09 16:51:55 v27pD-a stopped after rep 7 (load-starved: ~1 rep / 13 min): F5=HT5 / F6=HT6 vs NT, stL med n 4.37/3.91 vs 3.94, f 4.43/4.76 vs 4.12, L 4.64/3.54 vs 3.06, M 4.98/4.79 vs 5.69 (5-7 pairs, not full); window med/p95 pass everywhere; HT6 stL p95 tighter (5.3/4.5 vs 7.4/6.9). HT6b hop fix (CFRunLoopPerformBlock): 4 transaction suites 31/31 on 27.0; full 27.0 running
cost5-A 2026-11-09 16:58:45 released cost lock (m27pD2)
cost5-A 2026-11-09 16:59:42 27.0 p Debug header rows (8 reps): cold zth 68.6 vs nath 32.2 FAIL (8/8), HT5 74.8; sheet zth 42.1 vs 42.2 median, p95 105 vs 62 FAIL. 0 px at rest HT5 vs candidate: 13/13 screens 0 px; seam lab content.body=1 both
cost5-E 2026-11-09 16:59:58 took cost lock (B127pD, lane 27pD, load 129.50)
cost5-C 2026-11-09 17:13:59 released unit lock (full27-ht6b)
cost5-C 2026-11-09 17:33:54 took unit lock (ht6b175, load 185.18)
cost5-C 2026-11-09 17:37:07 released unit lock (ht6b175)
cost5-A 2026-11-09 17:38:25 s5a-175 booted (27 shut down)
cost5-A 2026-11-09 17:38:38 took unit lock (full175-a2, load 247.70)
cost5-C 2026-11-09 17:39:07 took UI lock (gate27, load 277.60)
cost5-C 2026-11-09 17:39:48 released UI lock (gate27)
P25-L-offK-14 retake 3
P25-M-E-14 retake 1
P25-M-E-14 retake 2
P25-M-E-14 retake 3
P25-M-NT-14 retake 1
P25-M-NT-14 retake 2
P25-M-NT-14 retake 3
P25-M-offK-14 retake 1
P25-M-offK-14 retake 2
P25-M-offK-14 retake 3
P25-n-E-14 retake 1
P25-n-E-14 retake 2
P25-n-E-14 retake 3
P25-n-NT-14 retake 1
P25-n-NT-14 retake 2
P25-n-NT-14 retake 3
P25-n-offK-14 retake 1
P25-n-offK-14 retake 2
P25-n-offK-14 retake 3
P25-f-E-14 retake 1
P25-f-E-14 retake 2
P25-f-E-14 retake 3
P25-f-NT-14 retake 1
P25-f-NT-14 retake 2
P25-f-NT-14 retake 3
P25-f-offK-14 retake 1
P25-f-offK-14 retake 2
P25-f-offK-14 retake 3
P25-M-NT-15 retake 1
P25-M-NT-15 retake 2
P25-M-NT-15 retake 3
P25-M-offK-15 retake 1
P25-M-offK-15 retake 2
P25-M-offK-15 retake 3
P25-M-E-15 retake 1
P25-M-E-15 retake 2
P25-M-E-15 retake 3
P25-n-NT-15 retake 1
P25-n-NT-15 retake 2
P25-n-NT-15 retake 3
P25-n-offK-15 retake 1
P25-n-offK-15 retake 2
P25-n-offK-15 retake 3
P25-n-E-15 retake 1
P25-n-E-15 retake 2
P25-n-E-15 retake 3
P25-f-NT-15 retake 1
P25-f-NT-15 retake 2cost5-E 2026-11-09 17:46:39 released cost lock (B127pD)
cost5-C 2026-11-09 17:50:47 took UI lock (gate27b, load 8.01)
cost5-C 2026-11-09 17:58:50 released UI lock (gate27b)
cost5-C 2026-11-09 17:59:40 27.0 UI (HT6b): HeaderUITests 20/20; InteractionGateUITests ztron 4/4, native 3/4 (catch row: harness lookup, fixed, rerunning); ztron = native on press-through (fired 1, y 8), drag (fired 0), tap (1)
cost5-C 2026-11-09 17:59:40 took UI lock (gate27c, load 6.18)
cost5-C 2026-11-09 18:00:01 released UI lock (gate27c)
cost5-A 2026-11-09 18:03:12 released unit lock (full175-a2)
cost5-A 2026-11-09 18:03:40 hosted 17.5 full (p+f) on candidate dc0e8fb: 928 tests, 14 issues (8 known); failing only aResetThatSwiftUIAnimates.. and aRuntimeOverflowChange.. (known tip failures)
cost5-C 2026-11-09 18:04:12 took unit lock (ht6d175, load 4.47)
cost5-A 2026-11-09 18:05:02 shots 17.5 Debug HT5 vs a2: 0 0 0 0 0 0 0 0 0 0 0 0 0 equal 
cost5-C 2026-11-09 18:07:19 released unit lock (ht6d175)
cost5-C 2026-11-09 18:08:35 17.5 hosted (10 transaction suites, final tree): 106/107, open: ScrollToTests.hostedScrollToAnimatesOnlyInsideWithAnimation… (ambient scrollTo(id:) in withAnimation does not settle on 17.5, both paths); 17.5 app seam check settles (didScroll 120 = HT5). Patch cost5-C.patch (base fa4278b, tree 4a6134c); notes cost5-C.md. Cleaning up.
cost5-C 2026-11-09 18:09:10 done (outcome open): sims s5c-27 / s5c-175 deleted, worktrees w / wd removed + pruned, no lock or process left; patch cost5-C.patch (base fa4278b), notes cost5-C.md
cost5-A 2026-11-09 18:13:54 took seam lock (hdrui175)
cost5-A 2026-11-09 18:13:54 took UI lock (hdrui175, load 3.64)
orchestrator 2026-11-09 18:14:33 broke stale cost lock (owner cost5-E B127pD pid 88439 dead since the ENOSPC at ~17:44; E released B127pD at 17:46 but a dead child left the dir); B127pD runs that hit ENOSPC are void (reason: disk full)
cost5-E 2026-11-09 18:15:32 took cost lock (B127fD, lane 27fD, load 5.22)
cost5-A 2026-11-09 18:19:10 released UI lock (hdrui175)
cost5-A 2026-11-09 18:19:10 released seam lock (hdrui175)
cost5-A 2026-11-09 18:20:28 HeaderUITests on 17.5, candidate dc0e8fb: 20/20 (seam + UI lock, load 3.6-7.2). shots 17.5 Debug HT5 vs candidate: 13/13 0 px, seam-lab counters equal
cost5-A 2026-11-09 18:31:16 17.5 Debug cold-window counts (lldb main thread): candidate zt attr 2388 / cfmiss 288 / genmeta 2026 / mangled 2925; HT5 zt 2478 / 394 / 2299 / 3560; nat 1747 / 63 / 527 / 471 (cuts reduce 17.5 work like 27.0: misses -106, metadata -273, lookups -635)
cost5-E 2026-11-09 18:41:56 released cost lock (B127fD)
cost5-A 2026-11-09 18:43:08 took cost lock (m175D, lane 175-D, load 159.22)
cost5-A 2026-11-09 18:50:58 released cost lock (m175D)
cost5-A 2026-11-09 18:51:18 took cost lock (m175R, lane 175-R, load 11.18)
cost5-A 2026-11-09 19:01:02 released cost lock (m175R)
cost5-A 2026-11-09 19:01:31 17.5 appear 8 reps (load < 30): D cold zt 36.9 vs nat 34.8 FAIL (7/8, p95 77.5/44.5), HT5 53.5; zth 57.1 vs 39.0 FAIL, HT5 58.8; sheet zt 51.2 vs 27.0, zth 45.8 vs 24.7 FAIL. R cold zt 48.4 vs 32.6, zth 56.0 vs 37.3 FAIL (HT5 52.6 / 58.4); sheet max zt 50.5 vs 27.7 but sums 56.1 vs 53.0 (native splits the sheet over two frames). 27.0 f appear: unmeasured (cost lock)
cost5-E 2026-11-09 19:01:42 took cost lock (AP27fD, lane 27fD, load 16.80)
cost5-A 2026-11-09 19:02:14 done (outcome open): sims s5a-27 / s5a-175 deleted, worktrees w / h / d removed + pruned, no lock or process left; patch cost5-A.patch (base HT5 c19ea29), notes cost5-A.md
cost5-V 2026-11-09 19:08:20 start: tip a3f190c; HT5V 6b7d6aa (tip + cost4-T + D11 by hand), HT6V 11e31f8 (HT5V + cost5-C delta 4a0f47b..4a6134c + cost5-A delta c19ea29..dc0e8fb, 3-way, no conflicts); sims s5v-27/s5v-175; building
cost5-V 2026-11-09 19:15:48 chains started: chainV27 pid 98252 (A2, order, hosted 27, UI 27, C2 27pD x2, 27fD, 27pR, appear), chainV2 pid 3531 (17.5 C2 D/R, engine 175D, hosted 17.5, engine 27pD)
cost5-E 2026-11-09 19:16:32 released cost lock (AP27fD)
cost5-V 2026-11-09 19:17:31 took unit lock (full27, load 81.43)
cost5-E 2026-11-09 19:23:02 took cost lock (B227fD, lane 27fD, load 19.30)
cost5-E 2026-11-09 19:41:45 released cost lock (B227fD)
cost5-E 2026-11-09 19:43:15 took cost lock (B127pR, lane 27pR, load 3.65)
cost5-V 2026-11-09 19:44:38 released unit lock (full27)
cost5-V 2026-11-09 19:44:38 took UI lock (hdr27, load 4.54)
cost5-V 2026-11-09 19:53:19 released UI lock (hdr27)
cost5-E 2026-11-09 20:35:41 released cost lock (B127pR)
cost5-V 2026-11-09 20:35:56 took cost lock (C1-27pD, lane 27pD, load 8.62)
cost5-V 2026-11-09 21:24:10 released cost lock (C1-27pD)
cost5-E 2026-11-09 21:24:42 took cost lock (AP27pR, lane 27pR, load 14.76)
cost5-V 2026-11-09 21:25:15 B1 27pD (NT H6V H5V, 14-15 valid pairs): H6V C2 PASS x4 vs NT (stL med 2.98/3.10/3.23/2.92 vs 4.53/4.57/4.76/4.66), H5V FAIL L,M; H6V < H5V by 1-1.4 ms. Hosted 27 full on HT6V: ScrollToTests.hostedScrollToAnimatesOnlyInsideWithAnimation fails both paths (isolating). UI 27: HeaderUITests 20/20, InteractionGateUITests 7/7. A2 27pD H5V vs H6V 0 px x23.
cost5-V 2026-11-09 21:25:26 took unit lock (iso27-HT6V, load 96.62)
cost5-V 2026-11-09 21:25:48 released unit lock (iso27-HT6V)
cost5-V 2026-11-09 21:25:48 took unit lock (iso27-C4a6134c, load 208.50)
cost5-V 2026-11-09 21:26:53 released unit lock (iso27-C4a6134c)
cost5-V 2026-11-09 21:26:53 took unit lock (iso27-tip, load 250.78)
cost5-V 2026-11-09 21:27:52 released unit lock (iso27-tip)
cost5-V 2026-11-09 21:28:54 took unit lock (iso27-a2933de, load 159.75)
cost5-V 2026-11-09 21:29:46 released unit lock (iso27-a2933de)
cost5-E 2026-11-09 21:36:56 released cost lock (AP27pR)
cost5-V 2026-11-09 21:37:02 took cost lock (C2-27pD, lane 27pD, load 14.58)
cost5-V 2026-11-09 22:09:32 released cost lock (C2-27pD)
cost5-V 2026-11-09 22:09:33 took cost lock (C1-27fD, lane 27fD, load 4.51)
cost5-V 2026-11-09 22:09:54 B2 27pD (NT H6V H6CV, 17 reps): H6V C2 PASS x4 (n f M FULL; L 15 pairs), H6CV (C only, on tip) PASS x4; H6V vs H6CV no difference. ScrollTo row isolated on 27.0: fails on HT6V and on cost5-C's own 4a6134c, passes on tip a3f190c and on a2933de (pre test-rewrite) -> regression of b5fc769's driven-rig rewrite + HT6.
cost5-V 2026-11-09 22:28:13 released cost lock (C1-27fD)
cost5-E 2026-11-09 22:28:41 took cost lock (B227pR, lane 27pR, load 96.78)
cost5-E 2026-11-09 22:47:55 released cost lock (B227pR)
cost5-V 2026-11-09 22:48:08 took cost lock (C1-175D, lane 175D, load 4.38)
cost5-V 2026-11-09 23:06:46 released cost lock (C1-175D)
cost5-V 2026-11-09 23:06:52 took cost lock (C1-175R, lane 175R, load 5.69)
cost5-V 2026-11-09 23:07:19 C2 27fD (17 reps, FULL): H6V n FAIL (stL med 4.93 vs 4.78), f L M PASS; C2 175D (17, FULL): PASS x4 (stL 3.5-4.3 vs NT 6.4-8.8). E-chain data re-analysed: engine start row 27fD fails n f M (L passes both batches), 27pR fails x4 (both batches).
cost5-V 2026-11-09 23:25:30 released cost lock (C1-175R)
cost5-V 2026-11-09 23:25:30 took unit lock (sub175, load 3.44)
cost5-V 2026-11-09 23:32:24 released unit lock (sub175)
cost5-V 2026-11-09 23:32:25 took cost lock (EB1-175D, lane 175D, load 4.90)
cost5-V 2026-11-09 23:58:47 released cost lock (EB1-175D)
cost5-V 2026-11-09 23:58:57 took cost lock (C1-27pR, lane 27pR, load 11.20)
cost5-V 2026-11-09 23:59:39 hosted 17.5 subset (8 suites, 114 tests, HT6V): only ScrollTo row fails (both paths). C2 175R (17, FULL) PASS x4. Engine 175D (E5 apps, 16 FULL): start row vs offK FAIL x4 (p95), fast p95 vs NT FAIL f (6.02/5.76, p .011) and M (6.26/5.97); median + normal p95 PASS. R1 27pR running.
cost5-V 2026-11-10 00:21:44 released cost lock (C1-27pR)
cost5-V 2026-11-10 00:21:44 took cost lock (AP27pD, lane 27pD, load 4.48)
cost5-V 2026-11-10 00:25:17 released cost lock (AP27pD)
cost5-V 2026-11-10 00:26:02 C2 27pR (17, FULL) PASS x4; appear 27pD HT6V vs native FAIL x4 (cold zt 61.9/38.5, zth 72.5/41.6). Section 17 written to d76-magnified.md; notes cost5-V.md, patch cost5-V.patch (base a3f190c), data cost5-V-data.tgz. Cleaning up.
