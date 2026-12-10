cost2-S 2026-11-08 01:15:56 start: worktree /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost2/cost2-S/wt at 72ca7fc+cost-K.patch
2026-11-08 01:15:58 cost2-F: worktree at 72ca7fc + cost-K.patch, tools extracted
cost2-P 2026-11-08 01:16:04 worktree created at 72ca7fc + cost-K.patch
cost2-S 2026-11-08 01:20:25 sims created (FC4563C5-A778-469C-BCD7-88316C73DF1B 27.0, A3B8F854-49B8-423D-9B20-0138A884CFBD 17.5); s2s-27 booted, base installed
cost2-P 2026-11-08 01:24:01 booted s2p-175, diag app installed
2026-11-08 01:42:51 cost2-F: counts (27.0 p/f, P25 normal): per pulled frame content.effect x2, PositionTicket x1, slot place+size x1 (16+), fallback.body x1 (forced), fade.body x1 (off, no fade), stretch effect+clip x1; hfm.body once per transaction
cost2-P 2026-11-08 01:45:11 bimodal cause found (17.5): RenderBoxLayer (RBDrawingView; contents nil, child RBSurfaceContentsLayer IOSurface) for Canvas and drawingGroup is raised or skipped by the needs-display rule depending on launch timing (nd=1 at first visit -> raise, stuck; nd=0 -> skip)
cost2-P 2026-11-08 01:59:28 17.5 B/C holds x4 launches: K bimodal reproduced; -ZTronP2RB skip (no needs-display selection for contents-less layers with sublayers) 0 px vs off in canvas/dg boxes, 4/4 identical; -ZTronP2RB raise (RB layer always raised) 4/4 identical and crisper (mid/ink canvas 0.25->0.16, 0.27->0.14; dg 0.20->0.17, 0.20->0.14)
2026-11-08 02:07:33 cost2-F: F1 (KVO re-apply without setNeedsDisplay) refuted: SwiftUI marks needsDisplay itself after its contentsScale reset (27.0, both layers, pull end + release start). V7-S projection-skip setter: slot/fade/fallback bodies 60 -> 1 per window (27.0 p, f); GeometryEffects (ticket, content x2, translation) still evaluated per frame by SwiftUI
cost2-P 2026-11-08 02:10:32 27.0 p: Canvas and drawingGroup are RBDrawingLayer (contents nil, child RBSurfaceContentsLayer) skipped (nd=0); raising them changes 0 px on 27.0 (RB ignores contentsScale there), 17.5 raise is crisper -> choose SKIP (needs-display rule only for contents-less layers without sublayers) for one look on every OS
cost2-P 2026-11-08 02:15:56 RB raise (-ZTronP2RB raise: contents-less layer with a delegate-less non-image child = drawn) 17.5: 4/4 launches identical per hold (B,C x 60/120), per-frame RB surfaces 0 of 108/217 off 1:1 in fast/normal pulls incl. Canvas+dg inserted every 1 s mid-hold (K: 112/203 blurred + 5 over; off 111/203 calibration); skip variant rejected: an RB layer inserted mid-hold is raised by the needs-display rule for its first frame (one-frame look jump); 27.0: raise = 0 px vs K (RB ignores the density there)
cost2-P 2026-11-08 02:31:34 flick over-density reproduced without XCUI (timer-driven unanimated steps, 17.5, field+label): an update outside the display cycle runs the tick + a layout pass in a commit BEFORE SwiftUI's render moves the transform; SwiftUI drawn layers AND platform layers over-dense (P2C after-commit log). Fix -ZTronP2Gate 1 (write only when the probe's drawn scale under the clip = s): steps 60/120 Hz 0 over/0 blur (K 33/18 over), fast/normal pulls 0/0
cost2-S 2026-11-08 02:37:05 k1 batch queued (27.0 p: off K KC=clock warm Kn=nudge nt, 6 reps)
cost2-F 2026-11-08 02:47:34 27.0 p Debug b2n/b2f (8 reps, load<30): K passes med+p95 vs NT on P15/P25 normal and fast once the 3 start frames (C2, cost2-S) are excluded; with them only P25 fast p95 fails (5.90 vs 5.88). V7-S off-path med -0.03..-0.10 ms (24/32 pairs), not separable with the engine. The 27.0 contentsScale resets (pull end, release start) are caused by the header gate's .allowsHitTesting flip (0 resets with it constant; .disabled flips cause none)
cost2-P 2026-11-08 02:48:03 27.0 p/f candidate c (= K + -ZTronP2Gate 1 -ZTronP2RB raise): steps 60/120 Hz + fast/normal pulls with field,uilabel,canvas,dgtext: 0 off (mag, plat, RB surfaces) in 8/8 runs per lane; K: RB surfaces stale in pulls (27.0 p normal 52 blur + 48 over of 217). A5 27.0 p and f: c, cf, off, offf one look per config over 4 launches (B, C x 60/120), c = K 0 px, p = f 0 px. CORRECTION: 27.0 K raises the RB layer at holds too (nd=1 later): Canvas mid/ink 0.187 (c = K) vs off 0.263 -> raise is the 27.0 look; skip would regress it
cost2-P 2026-11-08 03:00:16 17.5 A5 c / cf: one look per config over 4 launches (B, C x 60/120), = kraise 0 px. 17.5 A7 rows (tick, appear, width, rotate, dark, + canvastick) at 120 pt with field+label: c 0 off of 425-431 magnified in 12/12 runs (plat 0, RB 0); K RB surfaces off in 56 frames per canvastick run
cost2-P 2026-11-08 03:07:00 took cost lock (cost175, load 11.15)
cost2-S 2026-11-08 03:09:21 27.0 p k1 (lag-aware start = max of the display-link row before the pull and the next 3): K 5.8-12.7 vs NT 2.2-3.5 FAIL; clock warm (real TimelineView tick at rest) no help (3.1-8.3); real 0.5 pt animated nudge at 0.3 s fixes (Kn 1.4-3.5, pooled med 3.21 vs NT 3.25 PASS 5 pairs); hidden type twin no help; S2Vec plain-SwiftUI: first animation ~1-2 ms per new effect type (vec4 4-10 ms vs cg4 3.8-6.2); first pull adds 1 layer only
cost2-P 2026-11-08 03:12:05 released cost lock (/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost2/cost2-P/out/cost175)
cost2-F 2026-11-08 03:20:04 V7-G: the header gate's .allowsHitTesting moved above the layer group (own .phase leaf after HeaderFrameModifier; .disabled stays inside): 0 contentsScale resets on 27.0 p and f (was 4 per pull); b3f attribution (6 reps, load<30): K release-start frame 6.3 -> 1.6 ms with the gate constant; V7-S dropped (gain <= 0.1 ms off-path, getter-staleness risk under interruption). Clean tree wt2 + HeaderUITests catch test written; regression rows running on 27.0 p
cost2-P 2026-11-08 03:21:32 released cost lock (cost175b)
cost2-P 2026-11-08 03:24:35 took seam + UI locks (fl175b, load 18.48 22.36 31.36)
cost2-P 2026-11-08 03:24:37 released cost lock (cost175c)
cost2-S 2026-11-08 03:25:57 C2 pinned (lldb on swift_conformsToProtocolMaybeInstantiateSuperclasses, 27.0 K pull at 10 s): the first update after appear checks View/DynamicView conformance of every branch type of HeaderFrameModifier.chrome's Group{switch Spike28.variant} (~30 unique ModifiedContent/_ConditionalContent types, each a conformance-cache miss = full scan; profile: 41/88 pull-window samples in that scan); plus AnimationFinishingDefinition for 5 chrome types. Lean single-chain chrome built (w6): the header-chain lookups are gone from the pull
cost2-P 2026-11-08 03:32:35 released seam + UI locks (fl175b)
cost2-P 2026-11-08 03:32:35 17.5 chain done (cost175, fl175b)
cost2-P 2026-11-08 03:33:01 17.5 XCUI flicks (testVerifyFlicks, field+label, 3 runs, loads 18-393): K off 10/9/8 of 266-290 magnified (all platform layers), c 0/0/0 (mag, plat, RB). 17.5 cost K vs c (P25/P25X n/f, 4-12 reps, load<30): med/p95 even; P25 fast start c<=K only 2/12 (pooled 5.22 vs 3.87 ms, still < NT 8.46): splitting gate vs RB raise next
cost2-P 2026-11-08 03:40:54 27.0 A7 rows c/cf done (a7c27)
cost2-P 2026-11-08 03:41:01 27.0 A7 rows (tick, appear, width, rotate, dark, canvastick; 120 pt, field+label) c (p) and cf (f): 0 off (mag, plat, RB) of 343-431 magnified in 12/12 runs
cost2-P 2026-11-08 03:43:24 took seam + UI locks (fl27p, load 36.50 129.40 170.81)
cost2-P 2026-11-08 03:50:49 released seam + UI locks (fl27p)
cost2-P 2026-11-08 03:50:49 took seam + UI locks (fl27f, load 186.76 241.35 222.54)
cost2-P 2026-11-08 03:52:09 released seam + UI locks (fl27f)
cost2-P 2026-11-08 03:52:15 27.0 XCUI flicks (field+label, 3 runs each, loads 150-423): p K 0/0/0, p c 0/0/0, f c 0/0/0 off (mag, plat, RB) of 237-506 magnified
cost2-F 2026-11-08 04:03:03 regression rows on the hit-gate candidate (27.0 p, -CF2HitOut): A1 12/12 0 px + checker 0 of 6 runs; A2 0 px x5 after + rest; A4 1/1/1 everywhere; A6 0 px x6; A7 K 0 off-1:1 10/10, all 5/5; A8 hops 2, no miss/refusal; base vs candidate 51 images 0 px (rows 186-2580; the only diff anywhere is the system home indicator, also between base runs)
cost2-F 2026-11-08 04:35:21 b4f 27.0 p Debug fast, 8 reps, load<30 (3 retakes): P25 K vs NT med 3.95 vs 3.88 FAIL (6/8), p95 6.22 vs 5.80 FAIL (start frames excluded); kC (hit gate above the group) med 3.06 PASS (0/8), p95 5.21 PASS (1/8); kC < K med 8/8 pairs (-0.9 ms), release-start frame 5.5 -> 1.5 ms. P15 K and kC both pass. With the C2 start frames included kC P25 p95 6.16 vs 5.78 still fails on pooled only (cost2-S's frame)
cost2-S 2026-11-08 04:38:54 lean chrome alone (w6, 27.0 p, 8 reps): K start 3.7-17.9 vs NT 0.8-4.5 FAIL 8/8, off 5.4-8.8 FAIL 7/7; remaining first-pull lookups (lldb): SwiftUI DynamicViewList.WrappedList / DynamicView / View checks of the container's conditional leaves (Optional<HeaderHost>, the 16+/15 AnyView slot, TimelineView content, tick slot), AnimationFinishingDefinition x5, AG layouts; an unanimated or animated no-change wake of the scroll keys (touch) does NOT move them (lldb 50-52 lookups still at the pull) -> they follow a real layout / animated value change
cost2-F 2026-11-08 04:49:28 b6f 27.0 f Debug fast + b5f 27.0 p Release fast (8 reps, load<30, no retakes): medians pass everywhere with kC (f P25 2.66 vs 3.74, rel P25 3.35 vs 3.91; Release K P25 med FAILS 4.00 vs 3.91); fast P25 p95 w/o start still fails on f (6.35 vs 5.73) and marginally on Release p (5.90 vs 5.86, sign 6/8): frames r2-r5 (first release frames, s 2.25-2.49) 4.7-6.5 ms vs NT 3.7-5.6, same 17 MB redraw as pull frames at that s; per-run r2 2-10 ms, not attributed in the timebox
cost2-P 2026-11-08 04:53:25 released cost lock (cost27)
cost2-P 2026-11-08 04:53:25 27.0 p cost K/g/L/c done (cost27)
cost2-P 2026-11-08 05:07:10 released cost lock (cost175d)
cost2-P 2026-11-08 05:07:10 17.5 cost K/g/L/c done (cost175d)
cost2-P 2026-11-08 05:07:23 cost (b'), interleaved, load<30: 27.0 p 6 reps K/g(gate)/L(layout-only)/c: P25 fast even (c<=K med 4/6 p95 4/6 start 3/6), P25 normal c<=K med 2/6 p95 2/6 (pooled 3.79 vs 3.38 ms; g, L the same: the layout-phase write); 17.5 6 reps: P25 f c<=K med 5/6 start 4/6, P25X f med 4/6 start 3/6 (the earlier 12-rep start 2/12 did not replicate). Trying gate mode 2 (adaptive: tick writes unless an out-of-cycle update was seen in 0.5 s; later passes put back the committed transform's density)
cost2-P 2026-11-08 05:10:41 gate mode 2 (c2 = K + -ZTronP2Gate 2 -ZTronP2RB raise, diag3): 17.5 steps 60/120 Hz (field+label) and pulls 0.15/1.0 (field,uilabel,canvas,dgtext), 2 reps: 0 off (mag, plat, RB) in 8/8; deferrals 0 in pulls (c: 36-220), 141-156 + 18 in-commit fixes in steps (c: 232-249)
cost2-P 2026-11-08 05:11:44 17.5 A7 rows c2 done (a7c2_175)
cost2-S 2026-11-08 05:15:58 sub-pixel collapse nudge (-0.1 pt animated at 0.3 s) removes the start excess (27.0 p, 6 reps: K 1.2-4.8 vs NT 2.5-4.1, off 2.0-3.5 PASS) but is NOT invisible: during it the content's 1-px row edges blend (8 rows, 9648 px differ vs rest; pxdiff of simctl screenshots), so refused; no-change wakes (touch, animated touch) do not warm
cost2-P 2026-11-08 05:26:16 released cost lock (cost175e)
cost2-P 2026-11-08 05:26:29 17.5 c2: A7 rows 0 off of 429-431 in 6/6 (canvastick RB 240 frames 0 off); cost K vs c2 6 reps (load 10-27): P25 f med 3/6 p95 3/6 start 5/6, P25 n med 3/6 p95 1/6, P25X f med 1/6 p95 2/6 (pooled within -2..+5% med); sign counts scatter both ways across batches
cost2-P 2026-11-08 05:31:16 took seam + UI locks (fl175c, load 176.28 127.60 97.57)
cost2-P 2026-11-08 05:32:22 released seam + UI locks (fl175c)
cost2-P 2026-11-08 05:32:22 17.5 c2 cost + flicks done (cost175e, fl175c)
cost2-P 2026-11-08 05:32:31 17.5 XCUI flicks c2 (field+label, 3 runs, loads 102-137): 0/0/0 off (mag, plat, RB) of 282-290 magnified
cost2-F 2026-11-08 05:38:36 27.0 f rows on the candidate: A1 12/12 0 px, checker 0 in 6 runs, A2 0 px x10, A4 1/1/1 x10, A6 0 px x6, A8 hops 2 no miss; base vs candidate 57 images 0 px. UI lock held by s8-d75-shape all session: header catch test not yet run. Moving to 17.5
cost2-F 2026-11-08 05:38:38 switched lanes: s2f-27 shut down, s2f-175 booted, light, AX 0
cost2-P 2026-11-08 05:42:30 27.0 c2 (p, f): steps 60/120 + pulls 0.15/1.0 (field,uilabel,canvas,dgtext) 0 off in 8/8, 0 deferrals and 0 fixes (the gate never engages on 27.0: K's timing)
cost2-P 2026-11-08 05:45:56 27.0 c2 steps/pulls + A7 rows done (gate2_27, a7c2_27)
cost2-P 2026-11-08 05:52:16 took seam + UI locks (fl27c2p, load 9.70 67.23 112.11)
cost2-P 2026-11-08 05:53:47 released seam + UI locks (fl27c2p)
cost2-P 2026-11-08 06:01:57 27.0 p XCUI flicks c2 (3 runs, loads 113-145): 0/0/0 off of 265-284 magnified
cost2-S 2026-11-08 06:11:22 OUTCOME open: start-frame C2 not fixed without a visible first change (27.0 p Debug); kept lean chrome (0 px, S4 ok, ~30 first-use lookups removed, start not measurably moved); metric fix: lag-aware start (row before the pull holds its first work); notes cost2-S.md, patches cost2-S.patch / cost2-S-delta.patch
cost2-S 2026-11-08 06:11:39 cleanup done: s2s-27 and s2s-175 deleted, scratch worktree removed + pruned, no lock or background chain held
cost2-F 2026-11-08 06:13:59 b7f 17.5 Debug fast (8 reps, load<30): K and kC pass med, p95 and start vs NT on P15 and P25 (P25 kC 3.83/5.48 vs NT 3.89/5.81; no 27.0-style resets on 17.5); kC vs K on P25 med lower in 2/8 (pooled +0.28 ms, not significant: fail at 7)
cost2-F 2026-11-08 06:19:48 b8f 17.5 Release fast (8 reps, no retakes): kC passes med and p95 on P15 (2.53/4.04 vs 3.09/5.11) and P25 (3.51/5.58 vs 4.01/5.73); start fails on P15 for K and kC (C2, cost2-S)
cost2-P 2026-11-08 06:23:38 released seam + UI locks (fl27c2f)
cost2-P 2026-11-08 06:23:38 released cost lock (cost27b)
cost2-P 2026-11-08 06:26:43 released cost lock (cost27b)
cost2-P 2026-11-08 06:26:52 27.0 p cost K vs c2, 6 reps, loads 8-11: P25 n c2<=K med 5/6 p95 4/6 start 4/6 (pooled 3.48 vs 3.64), P25 f med 3/6 p95 4/6 start 4/6 (3.59 vs 3.41): no raise
cost2-P 2026-11-08 06:29:21 27.0 A5 holds c2 vs c (B, C x 60/120, p and f): 0 px (to 835 pt), = the earlier c launch 0 px, p = f 0 px
cost2-P 2026-11-08 06:32:13 17.5 A5 holds c2 vs c (B, C x 60/120, 2 launches): 0 px, c2 r1 = r2 0 px, = the earlier c launches 0 px. 27.0 f XCUI flicks for c2 not run (UI lock held by M8b-s8 s8 to the end); 27.0 f c flicks 0/0/0 and c2 f steps/pulls 0 off with 0 deferrals stand in
cost2-P 2026-11-08 06:32:41 done: recommended c2 = K + -ZTronP2Gate 2 -ZTronP2RB raise (adaptive commit gate + surface-backed raise row); 17.5 flicks K 10/9/8 -> c2 0/0/0, A5 one look, A7 0 off, cost no raise; notes cost2-P.md, patches cost2-P.patch / cost2-P-delta.patch; sims deleted, worktree removed
cost2-F 2026-11-08 06:38:09 17.5 rows on the candidate: A1 12/12 0 px, checker 0 x6, A2 0 px x10, A4 1/1/1 x10, A6 0 px x6, A8 ok; base vs candidate 57 images 0 px. Stopped before the normal-speed 17.5 batches (timebox). Notes in cost2-F.md
cost2-F 2026-11-08 06:38:21 cleanup: s2f-27 and s2f-175 deleted, worktrees wt/wt2 removed and pruned, no chain running, no lock held
cost2-V 2026-11-08 06:40:52 worktree /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost2/cost2-V/wt at 72ca7fc + cost-K.patch (local commit) + S/F/P deltas
cost2-V 2026-11-08 06:44:44 s2v-27 booted (light, AX 0), C (combined) and K (base, bundle .base) Debug installed
cost2-V 2026-11-08 06:52:20 27.0 p Debug A9 batch p27d started (NT N off K C x n f L, 8 reps)
cost2-V 2026-11-08 06:52:20 took cost lock (p27d, load 154.81)
cost2-V 2026-11-08 07:33:06 released cost lock (p27d)
cost2-V 2026-11-08 07:33:20 took cost lock (ap27, load 12.03)
cost2-V 2026-11-08 07:35:16 harness defect: the 4 s-pull meter (T0 3.9, cost-V's vrun) starts 18-43 ms after the pull in every run (round-1 l27/l175 too): late start frames were unmeasured; T0 3.6 now, 27.0 p L re-run; S's lag-aware 20 ms window drops a post-pull frame when two rows fall in it (fixed: last row before + 3 after)
cost2-V 2026-11-08 07:44:48 released cost lock (ap27)
cost2-V 2026-11-08 07:44:53 took cost lock (p27d, load 23.20)
cost2-V 2026-11-08 07:52:04 released cost lock (p27d)
cost2-V 2026-11-08 07:52:04 27.0 p Debug L re-run done (meter from 0.4 s before the 4 s pull)
cost2-V 2026-11-08 08:06:30 27.0 p regression rows done
cost2-V 2026-11-08 08:06:30 took cost lock (f27d, load 10.49)
cost2-V 2026-11-08 08:06:45 27.0 p Debug A9 (C=combined vs NT, 8 pairs, load<30): med PASS n/f/L; normal p95 PASS; fast p95 FAIL (6/8, 6.02 vs 5.49; w/o start 5.74 vs 5.55); start FAIL at 1 s (n 8/8 15.5 vs 4.0 ms, f 7/8) AND at 4 s (7/8, 12.4 vs 3.8; meter fixed); C vs K fast med 5/8 above (3.72 vs 3.55): F's 'kC<K 8/8' not reproduced; resets K 4/run, C 0. Rows 27.0 p: A1 12/12 0 px vs K, checker 0 off x6; A2 0 px x5 + rest; A4 1/1/1; A5 one look x4 = K; A6 0 px; A7 rows 0 off (CnoP canvastick RB-off 58); A8 hops 2; steps 0 off
cost2-V 2026-11-08 08:23:58 released cost lock (f27d)
cost2-V 2026-11-08 08:23:58 27.0 f batch done
cost2-V 2026-11-08 08:38:38 27.0 f regression rows done
cost2-V 2026-11-08 08:40:07 re-ordered: chain3 (27.0 p Release, extra, F/P interaction p+f, seam 27p short deadline, 17.5 lane, seam 27p retry); seam + UI locks held by s9-d75-lift / SHEET-s5
cost2-V 2026-11-08 08:40:17 27.0 Release apps installed
cost2-V 2026-11-08 08:40:17 took cost lock (p27r, load 26.55)
cost2-V 2026-11-08 09:37:19 released cost lock (p27r)
cost2-V 2026-11-08 09:37:31 27.0 p Release batch done
cost2-V 2026-11-08 09:37:39 27.0 Debug apps re-installed
cost2-V 2026-11-08 09:37:39 took cost lock (x27, load 5.49)
cost2-V 2026-11-08 09:40:20 released cost lock (x27)
cost2-V 2026-11-08 09:40:20 27.0 p extra (a)/(d)/(e) done
cost2-V 2026-11-08 09:40:20 took cost lock (p27i, load 10.97)
cost2-V 2026-11-08 09:44:27 released cost lock (p27i)
cost2-V 2026-11-08 09:44:27 27.0 p F/P interaction batch done
cost2-V 2026-11-08 09:44:27 took cost lock (f27i, load 5.44)
cost2-V 2026-11-08 09:48:34 released cost lock (f27i)
cost2-V 2026-11-08 09:48:34 27.0 f F/P interaction batch done
cost2-V 2026-11-08 09:48:59 27.0 p Release (8 pairs): C vs NT med PASS n/f/L, normal p95 PASS, fast p95 FAIL pooled 6.42 vs 6.00 (5/8; p95x PASS 5.88 vs 6.01), start FAIL 1 s and 4 s (8/8). Interaction (fast, 8 pairs): CnoP (S+F) vs K p95 lower on p and f (2/8 above), median not lower (F's -0.9 ms 8/8 refuted); C vs CnoP p95 above 13/16 pairs (p~.01, +0.1 ms): P's gate costs fast p95 on 27.0; f27d's 'C worse than K' did not replicate (f27i 3/8). (a) 27.0 p: one first-raise visit 5.8 ms (P15 n, 1 run) > 4 ms max; (d) <= s2*rest +0.08 %; (e) C +0.7 MB vs N +2.6 MB after release
cost2-V 2026-11-08 09:54:52 s2v-27 shut down
cost2-V 2026-11-08 09:55:16 s2v-175 booted (light, AX 0), Debug apps installed
cost2-V 2026-11-08 09:55:16 took cost lock (p175d, load 86.28)
cost2-V 2026-11-08 10:27:30 released cost lock (p175d)
cost2-V 2026-11-08 10:27:30 17.5 Debug batch done
cost2-V 2026-11-08 10:28:20 17.5 Debug (8 pairs, C vs NT): med PASS n/f/L; normal p95 PASS; fast p95 PASS (4/8, 5.93 vs 6.09; p95x 5.96 vs 5.59 FAIL); start 1 s n FAIL on pooled p95 only (2/8; 8.55 vs 7.72), f PASS (0/8), 4 s PASS (2/8, 4.86 vs 7.33): V2 vs NT not reproduced; 0 resets on 17.5. Re-ordered: chain5 (rows, extra, Release n/f, seam 175 last); UI/seam locks held by s9-d75-lift
cost2-V 2026-11-08 10:43:03 17.5 regression rows done
cost2-V 2026-11-08 10:43:03 took cost lock (x175, load 12.18)
cost2-V 2026-11-08 10:45:44 released cost lock (x175)
cost2-V 2026-11-08 10:45:44 17.5 extra done
cost2-V 2026-11-08 10:45:44 17.5 Release apps installed
cost2-V 2026-11-08 10:45:44 took cost lock (p175r, load 4.87)
cost2-V 2026-11-08 10:59:51 released cost lock (p175r)
cost2-V 2026-11-08 10:59:51 17.5 Release batch done
cost2-V 2026-11-08 11:00:37 took cost lock (p175ri, load 8.54)
cost2-V 2026-11-08 11:04:43 released cost lock (p175ri)
- cost2-V 11:00 17.5 Release batch p175r (n, f) + interaction p175ri (f, NT / K / CnoP / C) done: median / normal p95 PASS; fast p95 FAIL for every engine config by 0.0-0.55 ms; start FAIL pooled by 0.3-0.6 ms (Release only). C-only drops on 17.5 fast pulls (5 in 24 pulls; off / K 0): A9 (c) not met on 17.5.
- cost2-V 11:05 seam 175 abandoned (seam + UI locks held by s9-d75-lift UI suites from 11:01): A3 and XCUI flicks unmeasured on every lane.
- cost2-V 11:07 DONE. Verdict partly. d76-magnified.md §14 appended; cost2-V.md final; cost2-V.patch / cost2-V-delta.patch verified equal to the worktree before removal; s2v-27 / s2v-175 deleted; wt / wtK removed, worktrees pruned; no cost2-V chain or lock left.
