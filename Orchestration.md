# ZTronScrollView · Orchestration (resume here)

Last updated: 2026-11-09 (M8b-s8 closer on `claude/cool-stonebraker-0015c9`: D75–D80 built / ruled, handoff `docs/progress/M8b-s8.md`; open items 15 (b), 27 (instant / delay), 28 (grow case), 31–34, 41, 47 FIXED; open 15 (c), 35, 42–46, 48–54; next free D81 on this branch (main D84 / D86 / D88, other branches D82 / D85 / D87 / D89–D92: re-check) and open item 55) · previous: 2026-11-02 (header behaviors closer on `claude/cool-stonebraker-0015c9`: D68–D70 final, handoff `docs/progress/M8b-s7.md`; our open item 24 renumbered 27; open items 27–33; next free on this branch D75 (D71 DBG-s12, D72–D74 main) and open item 34) · previous: 2026-10-20 05:05 (side session M8b-s0 acting as orchestrator: step 3, D27 and the integrated verification of the fan-out green at f985f95; weekly all-models 44% ·
Fable 79%; 2026-10-19 session 3 + s3-C ended at 20% · 39%) · Status: **M0–M4 done ·
physics calibrated (unit) · M5 rotation: user full-screen tree PASSES criteria A+B on 27.0 + 17.5 (D18/D19) · criterion C
fixed in code (D20, staggered lift; probe + ZoomUITests 7/7 on 27.0 pref+forced, 17.5 pref) · user bounce report fixed
(D21, pixel-rounded effect size: 16:9 trees drew clamped + stayed `.animating`) · double-tap snap (D22) and
one-finger-lift snap (D23) fixed · programmatic zoom calibrated against native (D22 final, `ZoomTiming`), user device
checks DONE on the device (C, D21, D22, D25) · pinch overscroll rubber band (D24) · step 3 DONE 2026-10-20 (demo UI 42/42 on 27.0
both paths; 17.5 both paths green except the known Q3 pager case) · M6 (a) + N-a done → next = step 4** · MC freeze
blocked (user decision). **M8b/M8 designs amended 2026-10-19 per the user's three decisions (side session M8b-s0, D26): M8b-3 and
M8-8 build from the amended SPEC S9/S10/S11 + `docs/design/M8b-refresh-header.md` §2–3 + `M8-chrome.md` §7b.**
## RESUME HERE (2026-12-22/23, the user resumed ("Resume work on scaling header scroll view") and said "Start the run now"; items 106 DONE and 108 RUN (FAIL, reopened) on `claude/d100-item106`, from `claude/d100-cost107-kit`)
- Item 106 FIXED in the test, no library change: `FirstUseWarmTests.anAppearTimeAnimatedScrollWithTheSafeAreaRunsFromTheRestingTop` judges its curve over two sample intervals (`HeaderFittingContentTests.Motion.maxStepFraction2`: the verify's reds were the sampler's display-link read half a frame out of phase with the drawn frame, 1.5 frames' worth in one interval at the spring's peak, the balance in the next; not a double step of the drawn offset), spring bound 0.12 as the file's other spring rows, and an attempt whose sampler the host starved (40 samples or fewer, or a 6-frame gap) is run again (3 attempts, the last judged as it is and named). 10 alone runs per OS green: 27.0 at 1-min host load 46-380, 17.5 at 10-81, 160 cases, one re-run; `FirstUseWarmTests` + `HeaderFittingContentTests` 40/40 on 27.0 and 40/40 on 17.5 (547 s). Handoff `docs/progress/M8b-d100-item106.md`.
- Item 108 KIT (2026-12-22; the run = the next bullet): `scripts/cost/run.sh -N` measures the D page against its native match (NT = the same app's `-ZTronShortHost nativeScroll` page, T16 baseline b; `configs/cfg-nt.txt`; no port of cost6-E's `CostNative`, which is the seam lab's scenario), smoke-tested on 27.0 (16 runs, 8 kept, tables, no voids); design `docs/design/COST-item108.md`, handoff `docs/progress/M8b-d100-item108-kit.md`. **Next = the run, the user's go: `scripts/cost/run.sh -N -l 27p:2,27f:2,175:2 -c long,short,nh` (about 3 h, the Mac idle: load < 30; a failure is documented and reopened later, user 2026-12-13).** Then the fold of `claude/cool-stonebraker-0015c9` (fast-forward to this branch) is the user's call. Still open after it: items 78, 80, 83 (c) / 122, 109, 124, 126-127.
- **Item 108 RUN DONE (2026-12-23 04:55, `docs/design/COST-item108.md` §5, `docs/progress/M8b-d100-item108-run.md`, tables `scripts/cost/reference/nt-*.txt`): FAIL on every lane (27p, 27f, 175), every config (long, short, nh) and both speeds, 66 of 72 cells at p = 0.000: the ZTron page's main-thread busy per frame is about 2x native at the median of a normal drag (0.6-1.1 ms vs 0.1-0.5), 1.3-2.7x at p95, 3-6x in the start row, 1.1-1.5 dropped frames per drag on 27.0 (native 0), dearest in the band (`short`), the same without the header (so not the scaling header; with item 107 = one diagnosis of the library's standing per-frame cost). The six passing cells = the fast drag's medians of long / nh (native's rises with row realization, ZTron's does not). Not run: 27f batch 1 (host load 379-756 from other sessions; 27f rests on one batch of 17 pairs, agrees). Reopened as a diagnosis item per the 2026-12-13 ruling; it does not block the fold. Next = the fold of `claude/cool-stonebraker-0015c9` (fast-forward to this branch): the user's call; nothing pushed.**
- **Items 108 + 107 REOPENED AS A DESIGN (2026-12-23, Fable 5.2; the user: "Design a strategy to preserve behavior but reduce rendering cost to be near native ScrollView. Design dropped as .md"): `docs/design/COST-native-parity.md` (proposed D127), handoff `docs/progress/M8b-d100-cost-native-parity.md`. Design only: no library, demo, test or kit change; nothing measured (the Mac's load was 870-960 from other sessions), every number is the saved run's (`scripts/cost/reference/nt-runs.tsv.gz`) re-read by phase. The reading: the "about 2x" pools drag and idle frames; per phase at 300 pt/s D is 1.4-2.8x native on finger frames, 2.7-4.1x in the band's spring-back (the only clock-driven frames the kit has), 2.8-4.6x in the start frame, equal at rest, and on 17.5 the lift frame costs 18-20 ms against 2.1-2.5. Three readings of COST-item108 §5 corrected (the 27.0 spike is on the native page too; the header adds up to 0.7 ms per frame; the six passing cells = native flinging after XCUI's hold while ZTron rests, D49). Causes read in code: the frame clock runs through every drag only to flush `didScroll` (nothing sends `.frame(time:)`); a clock motion takes two update passes per frame; the indicator leaf, the header chain and seven modifiers re-evaluate when nothing they draw changes; phase edges flip `.disabled` on the whole content. The plan: Stage 0 repair the kit (raw rows, per-phase verdicts, second drag, short-hold fling, held finger, instructions per frame, Release lane, attribution profile, six bare floor pages), Stage 1 no clock while tracking, Stage 2 the per-frame diet + a budget oracle (counts), Stage 3 clock motions in one pass (variant C; variant A only on the user's go), Stage 4 start / lift (the 17.5 lift does not wait), Stage 5 content size, Stage 6 the decision gate if a measured floor stays above native. Next = the user's seven decisions (design §9; first the per-phase pass rule), then Stage 0 on an idle Mac. It does not block the fold. Next free D128 and open item 138 (none minted: the plan stays under items 108 / 107).** **STAGE 0 STARTED (2026-12-23): the user accepted decisions 1, 2 and 7 ("Accept. We will run when the machine load drops"): the per-phase pass rule, Release carries the verdict, the instruction counter in the kit only. The kit is built (299b621, `scripts/cost/README.md` "Stage 0", design §5.0.1): `run.sh -S phases|floor|size|smoke`, gesture programs (second drag, held finger, fling without a hold), `phases.py` (a verdict per phase, raw rows kept), instructions and touch events per frame, a Release app beside the Debug one, the floor pages B1-B6 + the flush probe, the ZTron page without its refresher as its own cell. NOT YET BUILT BY XCODE OR RUN: the Mac's load stayed at 530-740 from other sessions; checked without a simulator only (type-check of the overlay, synthetic logs through pooling and analysis). Handoff `docs/progress/M8b-d100-cost-stage0-kit.md`. Next = the build, the smoke run (`-S smoke`), then on an idle Mac `-S phases -l 27p,175,27f -r 13`, `-S floor`, `-S size`; the attribution profile (Stage 0 item 7) is still to write. Decisions 3-6 stay open.** **STAGE 0 BUILT, CHECKED AND FIRST READ (2026-12-23, later the same day; b8d5c6e, 01c63fd and the commit after): both apps and the UI tests build; the kit ran on a private 27.0 simulator with its load limit raised (the Mac stayed at load 400-1000 from other sessions all day): the check suite 36 of 36 runs, then the floor suite, stopped at 43 of 84 (launches stalled; a running lane holds the UI lane lock). NO MILLISECOND VERDICT YET: those runs are read in main-thread instructions only, a unit that agrees within a few percent between batches under load (design §2.6, R1-R10; rows saved in `scripts/cost/reference/s0-*`). First readings, 27.0 preferred, Release, no header, one to three runs: per touch event of a drag native 2.4-2.7 M, the bare two-gesture structure 3.1-3.2 M, D 4.4 M (1.6-1.8x; about 2.0-2.2x the native page of the same viewport); the lift frame 9.8 M against 1.0 M at every lift (21 M against 2.5 M after a fling) and the start frame 9.5 M against 2.0-2.3 M from the second drag on, neither first use; a held finger at native; a deceleration frame 4.0 M against 1.57 M; the tracking clock 0.1 M a frame; one pass saves 6 % of a bare clock frame, a SwiftUI-animated effect halves it; on 27.0 a block performed on the run loop from the gesture runs after SwiftUI's update (drawn one frame late), so Stage 1's flush would be the synchronous one; F3's rise = slower execution, instructions flat. What it does to the plan (design §1, §10; proposed, to be confirmed by the calm run): Stage 2 and Stage 4 carry the gain, Stage 1 and Stage 3's variant C little, and a bare one-gesture page is about 1.2-1.3x the native page of its own viewport, so Stage 6's gate will likely be reached on finger frames. Kit since: the calm gate also reads the idle CPU share (cannot wrap), a host sampler beside each batch, the UI lane lock given back while a lane waits. The meter's per-thread counter uses an undeclared `proc_pidinfo` flavor: ACCEPTED by the user on 2026-12-23 ("I accept it"), for the kit's scratch meter only (design §9, decision 7). Next = the armed `-S phases -l 27p:2 -r 9` on a calm Mac, then floor, attr (4000 Hz), 175, 27f, size; handoff `docs/progress/M8b-d100-cost-stage0-kit.md`.** **THE ARMED RUN FALSE-STARTED (2026-12-23, 21:32): a lull of less than six minutes (load 17, 16 % idle) opened a batch on a Mac that was saturated again before its simulator had settled; the test held the UI lane lock for 22 min and got one warm-up run; from 21:39 to midnight not one of 4,089 host samples had 10 % idle. Stopped, and armed again on 2026-12-24 with a gate that demands a lasting calm: `steady` (calm at every reading through 300 s, 40 % of the CPUs idle), the Mac read again after the boot and at the lock, a false start deletes its device and doubles the hold (`FALSESTART`), a waiting lane holds neither a device nor the lock; `scripts/cost/dryrun-lane.sh` checks that gating against a scripted host (24 of 24; 15 of 24 on the previous lane). Still no millisecond verdict.** **2026-12-24, THE USER, ASKED TO PAUSE THE OTHER SESSIONS FOR ABOUT THREE HOURS: "Not now, and won't soon". The millisecond half has no date; the armed run waited 00:17–10:50 and started nothing (23 of 24 readings at 0 % idle). Asked in return, open: Stage 0's instruction half on the loaded Mac (`attr` at 4000 Hz, `phases` on 27p / 175 / 27f, `floor`, `size`; six batches of up to an hour, sharing the Mac and the UI lane).** **STOPPED BY THE USER, 2026-12-24 21:33 ("stop", in reply to that question): no loaded runs, and the armed run ended by a TERM (it had just created a device on a calm Mac: device deleted, lock never taken, no process left). NOTHING IS ARMED AND NOTHING RUNS: START OR ARM NO COST RUN UNTIL THE USER SAYS SO. The day's record: calm stretches of 11.5 min at most, and one `FALSESTART` at 17:01 that may be the lane's own boot (handoff, Open).** **RESUMED BY THE USER, 2026-12-27 ("resume", then "reference COST-native-parity.md": Stage 0 as the design's §5.0 and §10 have it): the Mac was calm (no simulator of another session booted). The boot check first: a fresh 27.0 device's boot by itself takes a calm Mac to 0 % idle for 1 min 45 s and the 1-min load to 202, below 30 only 3 min 12 s after the boot, so the false start of 2026-12-24 was the lane's own boot; the lane now waits for the calm after the settle, 300 s at most (9644f46, dry run 27 of 27). THE MILLISECOND VERDICT ON 27.0 PREFERRED IS IN (2026-12-27, a calm Mac, two batches, 320 kept runs, 16 pairs, Release; design §2.7): D FAILS every row in which something moves or a touch begins or ends, in milliseconds and in instructions, and equals native held, at rest and idle. Finger frames 1.28–1.48x native in ms (1.7–2.65x in instructions), a deceleration frame 1.37–1.74x, the band's spring-back 1.09–1.14x without a header and 2.4x with one. Two rows of the first readings were cut one frame late and are corrected (4f9172e): the lift is two heavy frames, 2.1–2.9x native (5.7–7.5 ms against 2.4–3.2 ms; one lift in four loses a frame on a header page), not 9–10x; the start 1.3–2.1x from the second drag on. New row: the first touch-down of a launch costs 17–20 ms against 2.5–3.0 ms and loses one or two frames (the bare SwiftUI pages pay most of it too). The cost rise a few frames into a motion (F3) is on both pages at flat instructions: an instruction costs the main thread 4–5 times the cycles except for 0.1–0.3 s after a burst (an efficiency core or cold caches: not read yet), so on this Mac milliseconds follow the host's power management and instructions are the stable unit. Proposed decision 8 (what counts as equal) is the user's. THE FLOOR ON 27.0 IS IN (03:40, 10 pairs; design §2.8): the smallest pure-SwiftUI scroller (one gesture, one effect) is at native in ms on finger frames (0.89–1.11x; 1.02–1.05x like for like) and 4–12 % above it in instructions (30 % like for like), so §5.6's gate is reached on the finger rows and nowhere else: the lift, the later touch-downs and starts, the held finger and every clock frame have a floor at or below native, and the first touch of a launch is the bare structure's (one SwiftUI gesture 65 M / 14 ms against UIKit's 25 M / 2.8 ms, the clock's first start +22 M, the library +5.5 M). Proposed decision 9 (the finger rows' target) is the user's. THE ATTRIBUTION ON 27.0 IS IN (04:12, four runs a cell at 4000 Hz, the meter now writes each frame's work per kind of core; design §2.9): (1) F3's rise is the efficiency core: about 0.3 s after a touch the host moves the main thread there (5–6x the cycles per instruction) and keeps a heavier page on the fast cores longer, so busy ms compare the pages at different cores, in D's favour; at equal cores (cycles of frames run wholly on a performance core) a finger frame costs D 1.49–1.80x native, its bare structure 1.09–1.27x, one gesture 0.93–1.17x; proposed decision 10 makes that the time unit; (2) the first touch of a launch is 71–75 % conformance lookups of the Swift runtime for SwiftUI's gesture types on every page with a SwiftUI gesture, none of it the library's, and the SwiftUI pages are at native without them; a native page with a Button and a Toggle in each row pays 190–192 M at its first touch-down, the ZTron page on those rows 241 M (saved kit-check runs; proposed decision 11 judges the first touch on that pair); the ZTron page's 127 M at its first start on those rows is open; (3) two heavy frames were the test driver's: the 73–76 M frame of every first drag is the accessibility runtime XCUI switches on, and accessibility updates are 17 % of D's lift; (4) the lift's and the start's 11–12 M over the bare structure are graph updates SwiftUI runs inside an observable write when the transaction changes within one event (the offsets are written with animations disabled, the flags and the pan's gesture state plain: one extra update per start, two per lift; design R30), the flip on the content (environment checks of every Text and shape, accessibility attachments) and gesture machinery; the library's own code is 3–4 % of it: Stage 4's work list is design §5.4 "Attributed"; (5) Stage 2's reach on a finger frame is 0.76 M of D's 3.78 M without a header and 1.55 M more with one. Kit: `scripts/cost/cores.py`, `attrw.py`, the raw files in `scripts/cost/reference/s0-attr-27p-2026-12-27.tar.gz`. (6) a later touch-down's excess is named: event binding, gesture values rebuilt at every touch-down (0.9 M of it the pinch, attached also where the page cannot zoom; UIKit has no pinch recognizer then), deeper hit testing (R31). **THE MILLISECOND VERDICT ON 17.5 IS IN (06:12, a calm Mac, 320 kept runs, 16 pairs; design §2.10, R34 to R41): D fails every moving row and every touch edge in both units and by more than on 27.0 (a finger frame 2.6x native's instructions and 1.9–2.4x its ms, a start 5.2–6.1x, a lift 3.2–3.5x, the first lift of a launch 12x and 13–15 ms = F5 re-read, deceleration frames 3.3–3.7x); the excess over 27.0 is work per row of content (0.11–0.12 M per row per finger frame; 27.0 0.05; native 0.025); a held finger fails in ms with equal instructions; both pages run each phase on the same kind of core there. THE FLOOR AND THE ATTRIBUTION ON 17.5 ARE IN (06:58 and 07:25; design §2.11 R42 to R48, §2.12 R49 to R55): on 17.5 the smallest pure-SwiftUI scroller is itself 1.7x native's instructions and 1.35–1.45x its ms on a finger frame (27.0: at native), so 1.6 M of D's 3.7 M over native are below any library change unless another way of moving rows costs less; the held frame's cost is the clock; from the second drag on the lift, the start and the touch-down have a floor at native; SwiftUI's names are stripped in the 17.5 runtime, so the attribution is read by run-loop root (`scripts/cost/roots.py`): the library page updates the graph twice per finger frame there (the gesture's write 2.0 M, the clock's tick 1.8 M; its bare structure and 27.0 once), the cost per row sits in the update that draws the write, and 27.0 names the per-row rules (the layer update, the background's safe-area resolution through the moved transform, the hit-test responder, accessibility) = Stage 5's list; the library's own code is 0.12 M of a 6.09 M frame. THE SIZE SWEEP ON 17.5 IS IN (08:10, 187 runs, 10 pairs; design §2.13 R56 to R59): per row and finger frame native costs 0.027 M instructions, the bare one-gesture page 0.082 M, the library 0.107 M, so three quarters of the library's cost per row is the bare SwiftUI structure's; the library's FIRST start and lift of a launch grow faster than the content (28 / 388 / 58 400 M instructions at 30 / 300 / 3000 rows: 34 ms and 55 ms at 300 rows, one 3.6 s frame at 3000 rows; 273 and 291 ms at 300 rows with a Button and a Toggle each), which the bare structure does not have (candidate, not proven: D11's `.disabled` flip over the whole content); a bare stepped clock frame is 2.2x native's deceleration frame at equal content. THE THIRD SET OF FLOOR PAGES ON 17.5 IS IN (09:50, 286 runs, 10 pairs; design §2.14 R60 to R65): EVERY drag of the library page pays the start and the lift that grow with the content (at 300 rows 370–388 M instructions and 31–36 ms at each start, 324 M and 37 ms at each lift, against native's 10.7 M / 2.0 ms and 2.8 M / 2.3 ms: two dropped frames at 60 Hz at every touch, so Stage 4 comes first on 17.5); no pure-SwiftUI way of moving the rows is cheaper per row (0.078–0.085 M a row and frame against native's 0.027 M, whatever group, clip, effect or offset); rows hosted in a UIKit view and moved by its layer cost what native's cost (1.01x at 30 rows, 1.14x at 300: a measured bound in kit scratch, not a proposal; PROPOSED DECISION 12 puts 17.5's floor to the user); the transacted offset write is free, so the candidate for the library's 1.9 M over its bare structure is refuted. THE SIZE SWEEP ON 27.0 IS IN (10:45, 187 runs, 10 pairs; design §2.15 R66 to R70): the start and the lift that grow with the content are on the current OS too (the first start 9.7 / 219 / 17 964 M instructions at 30 / 300 / 3000 rows, the first lift 9.9 / 232 / 17 847 M: 17.6 ms and 32 ms at 300 rows against native's 5 and 3 ms, a frozen second each at 3000 rows), so Stage 4 comes first on both OS lines; per row and finger frame native costs 0.014 M, the bare one-gesture page 0.039 M, the library 0.047 M, so the bare page is at native at 30 rows and at 2.1x its instructions (1.74x its cycles at equal cores) at 300: the floor fails on long content on 27.0 as on 17.5, and PROPOSED DECISION 12 is reworded for every OS line (the user's); with a Button and a Toggle a row the library costs six times native per row (0.150 against 0.025 M) and both pages have a first-touch frame of 0.95 s at 300 rows (the platform's); at equal content a stepped clock frame's floor is 1.71x native's instructions and the animated effect is the one clock frame below native (R24 corrected). THE START AND THE LIFT ARE NAMED (suite `edge` on 27.0, 11:24, 60 runs; design §2.16 R71 to R76): every drag pays them on 27.0 too (219–221 M and 232 M instructions at each of three drags at 300 rows, native 5.9 and 2.5 M); the cause is an environment write above the rows at a drag's edges, D11's `.disabled` (the flip alone adds 96 M per edge to the bare page, a custom key the same, the hit-testing gate nothing); 65–68 % of the library's start and lift is SwiftUI re-deriving every row's ACCESSIBILITY ATTACHMENT once per gesture modifier above the content (`AccessibilityGestureModifier`; three in the library), done only with an accessibility client attached, and XCUI, which drives every kit run, is one; that part is the one quadratic in the rows, so the one-second frames at 3000 rows are an edge's cost for VoiceOver / Switch Control / Voice Control / Full Keyboard Access users and UI tests, not for a user without an assistive technology (estimated at 33–43 M per start and 64–81 M per lift at 300 rows: still Stage 4's first item, its remedy = decision 5, the user's); with controls in the rows the dearest frame on 27.0 is the platform's responder-based hit test at every drag's start. A RUN WITHOUT AN ACCESSIBILITY CLIENT IS IN (13:12, driven by hand on 27.0, 15 runs; design §2.17): no attachments are derived; the library's start costs 23–25 M instructions and its lift 33 M at 300 rows (220 and 232 M under XCUI), no frozen second at 3000 rows; the estimate above (33–43 M and 64–81 M) is replaced by this measurement; the finger frame is unchanged and is the larger cost on long content (258 M and 18 ms at 3000 rows against native's 43.5 M and 5.2 ms: SwiftUI re-inserts every row's layer in every frame, R80). THE FIFTH SET ON 17.5 IS IN (12:33, 189 runs; design §2.18): per finger frame at 300 rows, rows moved by a UIKit layer cost 1.13x native's instructions (0.93x in ms), rows in SwiftUI's own ScrollView moved through a scroll reader 1.47x (1.13x), and 43 % of the library's finger frame is every row's background resolving the safe area again (native's scroll view pays nothing for it; the library's viewport consumes the scroll axis' edges only: a suspect, not measured). A SEVENTH SET asks whether pure SwiftUI can end that chain (suite `rowsbg`, 30 cells, kit scratch only, 6fa8cbc; proposed decision 12 waits for it). THE SIXTH SET ON 27.0 IS IN (14:25; design §2.19, a1bd896; XCUI sessions): with an accessibility client the flip costs one accessibility pass per gesture modifier above the content (111 / 172 / 233 M an edge at 300 rows for one / two / three; the library has three and equals the three-modifier page), rows hidden from accessibility remove the term (a control, not a remedy), so decision 5 (the user's) has a second lever: fewer gesture modifiers above the content; and the finger frame that grows faster than the rows on 27.0 is the FLOOR's (the bare page 216 M an update at 3000 rows against native's 44 M, 70 M of it SwiftUI re-inserting every row's layer; the library adds 14–17 %). THE SEVENTH SET ON 17.5 IS IN (15:30; design §2.20, 44c1f44): a pure-SwiftUI structure reaches native's milliseconds on long content there, as a FLOOR: the rows inside a scroll view that cannot scroll, moved whole by the effect, cost 1.18–1.23x native's instructions per finger frame and 1.02–1.12x its milliseconds at 300 and 3000 rows (the bare page 2.66x / 2.97x; rows moved by a UIKit layer 1.13x / 1.18x); an effect that layout ignores is below native (0.87x; a bound: nothing under it sees the move); consuming the safe area above the effect changes nothing, in the library too (`.always`: 34.5 against 34.6 M; the suspect is refuted); the library's own work stays on top of any floor (4.8 M a finger frame). Proposed decision 12 (the user's) has two pure-SwiftUI candidates, (d1) and (d2), with what each costs in behaviour in §2.20. An EIGHTH SET (suites `rowsbg3` + `rowsbg3r`, kit scratch only, typechecked, not built: fb13dfe, 5cbe4da) measures (d1)'s structure in the library through its public API. THE SEVENTH SET ON 27.0 IS IN (17:05; design §2.20, R95 to R98): the scroll view moved whole holds there too (1.20x native's instructions at 300 rows, 1.28x at 3000, 1.16x its milliseconds), so (d1) is the one pure-SwiftUI structure near native on both OS lines; the effect ignored by layout does not (1.2x to 3.6x: 27.0's cost is the display list's); the geometry group is the larger part of the bare page's frame at 3000 rows on 27.0 (90 M an event without it, 216 M with it; the library has it for the rotation seam, and a scroll view moved whole is one rigid layer by construction); rows that UIKit moves are below native on 27.0 (0.87–0.89x). The eighth set grew by five pages (kit scratch, typechecked, not built). PUSHED on the user's word 2026-12-27 17:07 (`claude/d100-item106`, new on `origin`; `main`, `claude/hungry-rosalind-94fcbd` and `claude/item132-diagonal-offset` went up in the same request). PAUSED ON THE USER'S WORD (2026-12-27 17:00): the chain was stopped between two steps, before the eighth set's build; no run lost, nothing of the session running, queue intact (15 steps from `pebuild7`); RESUME = handoff, Next 0 (17:05), on the user's word. Decision 12 has not been put to the user yet: it waits for the eighth set; my recommendation (not accepted) is a spike of (d1), zoom first.**

## RESUME HERE (2026-12-13, user rulings recorded; ALL RUNS PAUSED by the user, branch `claude/d100-cost107-kit`)
- User, 2026-12-13: "Record decisions. Do not run anything at the moment. I will resume when I see fit." Nothing runs; resume only when the user says so.
- Rulings: item 106 = fix the unstable row before the fold; item 107 = documented, diagnosis deferred (`docs/design/COST-item107.md`, `scripts/cost/`); item 108 = run the comparison against native as a reproducible kit, a failure documented and reopened later; D114 = minimal fix accepted, M-A2 documented for a reopening (resize83 design §11).
- On resume, before the fold: (1) item 106 hardening + 10 alone runs per OS; (2) item 108 kit + its run against native; then the fold of `claude/cool-stonebraker-0015c9` (fast-forward to this branch) is the user's call. Still open after it: items 78, 80, 83 (c) / 122, 109, 124, 126-127.

## RESUME HERE (2026-12-12, D100 fold-candidate verify, branch `claude/m8b-integ-7` = afd417b + one docs commit)
- `claude/m8b-integ-7` is the whole D100 chain (9fe6e3a + d100-cost69 / seams / seams2 / first-use / rest-expanded / resize83 / expanded94 / cost78), a fast-forward of 9fe6e3a and a descendant of the tip ef9bf89 (so `claude/cool-stonebraker-0015c9` can fast-forward to it). Task d100-integ7-verify checks it as a whole: gates, full hosted 27.0 / 17.5, demo UI, cost against the tip, S4 / A2. **Read `docs/progress/M8b-integ-7.md` for the result; the numbers are in the side note `d100/integ7-verify.md`.** Open items of the chain: 64-96, 116-127 (this verify uses 106-109 for new findings); decisions D108, D113; D114 (item 83 (a) deferral vs M-A2) waits for the user.
- Verify result (2026-12-13, V = this branch's tip, library tree = afd417b's): gates green (build, check-uikit-scope 117 files / 0, physics 123, arbitration 39); hosted 27.0 and 17.5 1026 tests in 99 suites (tip 935 / 91: +91 tests and +8 suites = the tracks' 91 `@Test` declarations in 8 new files); demo UI 27.0 preferred 235 (6 skipped, 0 failures), 17.5 235 (3 failures: the 2 known 17.5 rows + item 109), 27.0 forced 235 (26 skipped, 0 failures); ShortCollapseUITests 18.6 and 26.5 25 / 25; S4 counters identical D vs tip (39 keys, content bodies 0, 27.0 and 17.5, both paths); A2 byte-identical vs the tip (bounce and no header, 8 / 8 on 27.0 preferred and forced). Cost: item 107 (small residual, strict A9 not passed, user decides); C2 not run (item 108); item 106 flaky new row. No regression found; `go` is false only for the cost rule and C2. Details: `docs/progress/M8b-integ-7.md`, `R/d100/integ7-verify.md`.
- Not folded. The fold (fast-forward of `claude/cool-stonebraker-0015c9` = ef9bf89) is the user's call.
- 2026-12-13 (orchestrator, run r4 `wf_3f455291-761` ended): d100-cost78 made no cut (stop rule; afd417b is docs only), d100-cost78-check said go, and d100-integ7-check said go = false with no must-fix (the verify's two blockers stand), so no fix round ran. **Waiting for the user: item 107 (accept the residual, or attribute and cut it first), item 108 (C2 against native), D114.** Before any fold: item 106's test. Handoff: `docs/progress/M8b-d100-r4.md`. **User ruling (2026-12-13): item 107 is deferred (a more capable model diagnoses it later) and documented: `docs/design/COST-item107.md` + the kit `scripts/cost/` (its proof run did not reproduce the forced long n slop row); item 108 and D114 still wait; handoff `docs/progress/M8b-d100-cost107-kit.md`.**

## RESUME HERE (2026-12-10, D100 follow-ups PAUSED after item 68; branch `claude/d100-pause`)
- The user paused the D100 follow-ups after item 68, to resume the following week from a new session on another computer and another account. **Read `docs/progress/M8b-d100-pause.md` first**: the finished tracks, what is left, the rulings in force, and how to resume on a new machine.
- Code: `claude/d100-pause` = the chain head f6f4e7d (integ-7 9fe6e3a → d100-cost69 → d100-seams → d100-seams2 → d100-first-use → d100-rest-expanded) plus the pause docs. Notes and Claude memory: orphan branch `claude/ztron-notes-archive`.
- Left before the fold: item 83 (a)/(c) (design and check done; BUILT partly in d100-resize83-build: (a) by deferral awaiting D114 (item 123), (c) in a resize partly (item 124), (c) alone BLOCKED (item 122); next: spike S2 at the hosts, the user's D114 ruling), item 78's cut (+ check), the fold-candidate verify of `claude/m8b-integ-7` and its adversarial check; then the fold onto `claude/cool-stonebraker-0015c9` (ef9bf89, a fast-forward). Script: `docs/progress/d100-workflow/d100-remaining.js`.
- Waiting for the user: item 94 RULED (B, D113, built in d100-expanded94), item 96 ACCEPTED (2026-12-12); item 68's cost verdict WAITS for d100-cost78's re-baseline and the verify (the user, 2026-12-12; strict rule not passed in d100-rest-expanded). D113 changes only a release over long content with `.expanded` and `snap: .disabled`: no per-frame work, the default path (`.bounce`, no header) takes one extra nil-returning check at a lift.
- Numbers: the remaining tracks use items 106–115 and 120–125, D112–D114. Used: items up to 105 and 116–119, D108 (item 68), D109; D110/D111 belong to other branches. The old Mac's unpushed main may use higher numbers: ask the user before the fold.

## RESUME HERE (2026-11-02 14:20, M8b-3 lead session, branch `claude/cool-stonebraker-0015c9`, pushed to origin)
- State: header behaviors D68–D70 built and closed (`docs/progress/M8b-s7.md`, 55c1881); the user's rulings committed (13c46d0, see
  Next step 6 (a)). Batch **M8b-s8** was launched and STOPPED by the user during its design phase (shutdown); nothing of it was
  committed; its scratch worktrees, simulators and processes were removed. Tree clean at this commit.
- 2026-11-02 14:35: batch M8b-s8 RE-LAUNCHED from base af2e66c (script `m8b-s8-workflow-r2.js` in the folder below, already
  re-pointed). If it is no longer running and `docs/progress/M8b-s8.md` does not exist, re-run it from the start the same way.
- 2026-11-02 16:05: USER RULING D76 (Decisions): `.stretch` content becomes an enum option, default `.keepTextMagnified`,
  still to be made crisp. Workflow `d76-magnified-eval` (script `d76-eval-workflow.js` in the folder below) evaluates crisp
  magnification beside M8b-s8 (pure SwiftUI, then a scoped UIKit path; nothing of it is built before the user accepts it).
  M8b-s8 is stopped when it reaches its plan stage and resumed in the same session with `m8b-s8-workflow-r3.js` (designers
  cached; the architect, builders, reviewers and closer carry the D76 ruling). In a new session: run the evaluation script
  fresh, then r3 fresh (its designers re-run).
- 2026-11-03 10:40: USER RULING D77 (Decisions): item 29 takes the public route, route P is documented, both in M8b-s9 after
  M8b-s8 (with D76's crisp path if accepted). M8b-s8's plan is committed (febf007, 10 steps); its builders run (same run ID,
  r3). The Mac slept 2026-11-02 18:30 → 11-03 10:12 (dark wakes only) and the batch crawled; a 24 h `caffeinate` now keeps it
  awake. The plan's other questions (§9 2–5) went unanswered: their defaults are built.
- 2026-11-03 23:55: USER ACCEPTED D76's crisp path (Decisions, D76): the scoped UIKit raster engine of `d76-magnified.md` (in the
  folder below until M8b-s9 commits it under `docs/design/`; §11 = the skeptic's re-measurement, verdict "partly", its measured
  repairs folded into §5). Built in M8b-s9 with D77′; one S2 / S14 / S16 / F6 / CLAUDE.md amendment names all three scoped UIKit
  exceptions (D31, D77′, D76). Its four open gaps are closed beside M8b-s8 by workflow `d76-gaps` (script `d76-gaps-workflow.js`
  in the folder below; one spike at a time; results go to `d76-magnified.md` §12):
  - the probes' accessibility elements (D77′'s probe too);
  - one text size at ×1.29;
  - the redraw cost at large pulls;
  - 17.5's 1/255 after a release.
- 2026-11-09 21:45: **batch M8b-s8 CLOSED** (closer, HEAD after fc44000; handoff `docs/progress/M8b-s8.md`, closer section first).
  Built: D75 `fittingContent:` (`.topAligned` default / `.headerFollows` / `.headerPinned`), D76 `stretchContent:`
  (`.keepTextMagnified` default = D69 bit for bit / `.keepTextSize`), D78 (15–16 header from its slot), D79 (catch where the reset
  is drawn), D80 (headerless gap indicator behind the content, D66 retired). Fixed: items 15 (b), 27 (instant / delay), 28 (grow
  case), 31, 32, 33, 41, 47; item 34 closed (no library change). Ruled for M8b-s9: 28 (`.keepTextMagnified` crisp path, D76), 29
  and 27's 15–16 rotation-start residual (D77). OPEN (all FIX, none accepted): 15 (c), 35, 42, 43, 44, 45, 46, 48, and the
  re-check-2 findings 49–52 (rows animation + app resize at the bottom / in either order / in one turn; header final width on
  `.preserve`), 53–54 (red tests). Before merging: fix them (Next step 6 (d)), then the full unit suite and the demo UI on 3 lanes
  (the last full runs were at ee0eaed; fc44000 had targeted runs only).
- How to re-run batch M8b-s8 from the start. Its workflow script (persistent copy):
  `~/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/m8b-s8-workflow.js`
  (a new session cannot resume the old run id; run the script fresh, after re-pointing its `SP` / `S8` constants to the new
  session's scratchpad and `BASE` to this commit; the old `/private/tmp` scratchpad is gone after a reboot, so its references to
  `${SP}/api/notes.md`, `${SP}/fu/suites/step.sh`, `${SP}/fu/notes.md` must point to the copies in that same folder:
  `api-notes-M8b-s7-builders.md`, `step.sh`, `fu-notes.md`; `QUEUE.md` there lists the batch contents).
- Batch M8b-s8 contents (user rulings 2026-11-02; nothing is accepted as a limit): D63 becomes an enum parameter of
  `withScalingHeader`, default = D63 (D75; D74 is SHEET's on main); FIX items 15 (b) (15–16 overflow-limited R lands in one frame,
  incl. width, F6 rows), 27 (15–16 reveal after an instant resize), 28 (`.stretch` text blur, ALL lanes), 29 (15–16 blend modes vs a
  `.slideBehind` header), 31 + 32 (`.stretch` `.system` spinner steps; proposed: centre the pull look in the band), 33 (17.5
  `.preserve` re-catch arrow over the content: triage, then fix).
- Machine rules: ONE demo UI suite at a time machine-wide via `mkdir "$(git rev-parse --git-common-dir)/ztron-ui-lane.lock"`
  (owner file, trap release); seam-lab runs go through SeamLabUITests, so they take it too; unit runs one at a time per session.
- M1 Mac (user): runs iOS 15.0 / 16.0 simulators; pending: Remote Login + an SSH connection in the Claude app + its macOS/Xcode
  versions; then a read-only verification session there on the pushed branch (fixes stay on this Mac).
- Merge notes (main moved to 71c9380+): `docs/progress/M8b-s7.md` merge section (250 pt/s release gate, BTN item 11, iOS 26+
  hosting rule, renumber open items 27–33 if main uses them).

## Resume in a new session (cheapest path)
1. Launch in `/Users/admin/Documents/ZTronScrollView` with the role's model (SPEC O2, l.897–918): Builder
   `claude --model sonnet --advisor opus`, Architect `claude --model fable`, Debugger `claude --model opus --effort high`.
   One model per session.
2. Read **only** this file, then the step you're doing and the files *it* names. `CLAUDE.md` loads by itself.
   Never read `docs/SPEC.md` whole: `grep -n '^## [SOF][0-9]' docs/SPEC.md` gives the line ranges.
3. Don't re-run green suites to "check": trust the State table and run only what you touch.
4. Before stopping: tick the step, add `docs/progress/M<n>-s<k>.md` (TEMPLATE.md), update the State row here and
   `docs/progress/STATE.md`, then commit.

## State (verified 2026-10-18, Xcode 27.0)
| Milestone | State | Proof / where |
|---|---|---|
| M0 setup | done | Part III files: CLAUDE.md, scripts/, .claude/, docs/progress/ |
| MC package | done | `scripts/test-arbitration.sh` → 39 tests, iOS build clean |
| MC spike | done | `Packages/ScrollArbitration/Spike`, run on 27.0/26.5/18.6/17.5; results in `docs/design/MC-contract.md` §6 |
| MC freeze (tag 1.0.0) | waiting (user) | Open item 1 decided 2026-10-25 (D50: option (a), no contract change); tag after the user actions of item 5 (own repo, iOS 15/16 + Xcode 26.6 runs) |
| M1 physics + availability | done | `scripts/test-physics.sh` → 99 tests; design note `docs/design/design-note.md` |
| M2 render path + proof | done | 0 `content.body` during animated + `withAnimation` scrolls, clock idle at rest, on 27.0 + 17.5, preferred + forced (`docs/progress/M2-s3.md`) |
| M3 (a) pan state + release | done | `Gesture/{PanSession,ReleasePipeline}.swift`, delegate, `ZTronScrollPhaseReader` (`M3-s1.md`) |
| M3 (b) gestures + demo | done | catch fixed; fling acceleration on the state clock (D14). iOS <18 catch observer is now gated (`CatchArming`: attached only while content moves or a seen touch is down), so UIKit controls work on 17.5. PanUITests 7/7 on 17.5 and 27.0, preferred and forced; demo UI 14/14 on 27.0 |
| M3 (c) arbitration | done | participant + 9 unit tests; demo pager stand-in (`PagerScreen`, ReferenceScrollArbiter) + `PagerUITests` green on 27.0; demo now links ScrollArbitration (`M3-s3.md`) |
| M4 (a) zoom state + PinchSession | done | `Gesture/PinchSession.swift`, `zoomRange`, solver-based `setZoomScale` (`M4-s1.md`) |
| M4 (b) pinch adapter + demo | done | pinch adapter, double tap, ZoomScreen; ZoomUITests **7/7** on 27.0 pref+forced, 17.5 pref (2026-10-19, after D20); criterion C staggered-lift fix in PanCoordinator (`M4-s3.md`, 6 new unit tests × 2 OS paths); step 3 re-run 2026-10-20: full suite green on 27.0 both paths and on 17.5 both paths except the known Q3 pager case (`ORCH-s1.md`) |
| M5 design | done | `docs/design/M5-resize.md` (+ orchestrator resolutions C1–C3, Q1–Q3 at the end) |
| M6–M9 designs | done | `docs/design/{M6-targets,M7-observation,M8-chrome,M8b-refresh-header,M9-virtualization}.md`, each ending with "Orchestrator resolutions" (read those first) and a builder-session split with file ownership + sequencing; **M8b amended 2026-10-19** (user decisions: refresh single source, `withScalingHeader` header preceding the content with `.preserve`/`.stretch`, delegate modifiers → SPEC S9/S10/S11/S14, M8b §2–3, M8-chrome §7b/M8-8; `docs/progress/M8b-s0.md`) |
| M5 (a) state + render | done | `docs/progress/M5-s1.md`: ResizeMath/Commit, TransformHost above layout host (C1 gate: Proof 6/6, demo UI 20/20 on 27.0), 134 unit tests on 27.0 + 17.5 |
| User scenario s1 | done | D15: zoom-enabled pan moves on any axis the zoomed content exceeds; demo `-ZTronScreen image` + `ImageUITests` 4/4 on 27.0 + 17.5, preferred + forced (`docs/progress/USER-s1.md`) |
| M5 (b) gestures + demo | partial | `docs/progress/M5-s2.md` s4: D18/D19 — intent captured from the DRAWN geometry (turn origin), inset-only change folds into an open resize, post-resize settle window; screen-space acceptance GREEN for the user's full-screen tree AND the 16:9 tree on 27.0 + 17.5, preferred + forced (odd rotations ≤ 0.56 pt, even rotations offset/zoom exact, markers ≤ 0.17 pt); `ResizeUITests` 11/11 on 27.0 pref+forced, 17.5 11/11 preferred + jump test forced after the monitor change + 27.0 11/11 re-run; `ProofUITests` 6/6; DEBUG jump monitor counts drawn frames only; (C) probe green on 27.0 pref+forced + 17.5 pref before and after D20 (`M4-s3.md`); D21 render-path pixel tolerance (16:9 trees drew clamped and stayed `.animating`; `USER-s2.md`); PanCoordinator rebase still todo |
| M6 (a) targets exemplar | done | `docs/progress/M6-s1.md` (7243121): member + twin `scrollTargetBehavior`, type mirror (`ZTronScrollTargetBehavior` family, SDK names), `.paging` ≡ `isPagingEnabled`, `ZTronScrollViewReader`/proxy `scrollTo` (+ animation overload), `ztronScrollID` + registry (0 writes while scrolling/zooming); 79 new unit tests, unit 275/275 on 27.0 + 17.5, `ZoomUITests` 7/7 on 27.0. Open 1 → D27 implemented in 96671ed (`decideTarget` converts to SwiftUI's target space; public `.paging` pages by the unobscured container, the `isPagingEnabled` knob by the viewport; 284/284 on 27.0 + 17.5 on HEAD + those files) |
| N-a nested arbitration | done | 3e8ae26 (design `docs/design/NESTED-arbitration.md` + resolutions a30a008): `ZTronNestedScrollPolicy`, `nestedScrollPolicy(_:)` / `ztronNestedScrollPolicy(_:)`, internal `NestedScrollArbiter`; `NestedArbitrationTests` 18 on both OS paths; no handoff file (the nested session went idle after the commit). N-b (demo `NestedPagerScreen` + `NestedPagerUITests`) and the SPEC amendment follow step 3 (NESTED-arbitration.md §4); polish (review findings): D15 effective axes for the paging axis, no `@_exported` re-export, `.independent` opts out of the nested container only, public `ZTronNestedScrollContext` init, consistent three-level rig + content-space conversion test; handoff `docs/progress/NESTED-s1.md` |
| N-b nested demo | done | 19361e1 + d5813bd: `NestedPagerScreen` (`-ZTronScreen nestedPager`, `-ZTronNestedPolicy`) + `NestedPagerUITests` **13/13 on 27.0 and 17.5, preferred + forced**; found and fixed D30 (nested scroll views leaked fallback measurements to the outer: outer never scrolled on iOS 15 / forced paths); SPEC S11/S12 amendment, parity row; observed `.independent` = outer pages, image +3 pt; handoff `docs/progress/NESTED-s2.md` |
| M6 (b) targets session 2 | done | `docs/progress/M6-s2.md` (612b068): `ZTronViewAlignedScrollTargetBehavior` + `LimitBehavior`, `NativeBridges.swift`, `ztronScrollTargetLayout`, resize keeps the aligned item (M5 pagingIndex hook); `ViewAlignedTests` 16; 133/133 in the touched suites on 27.0 + 17.5. D27 itself landed in 96671ed. R5 (`.automatic` / alwaysByOne vs native) open for session 3 |
| M8b (1) refresh engine | done | `docs/progress/M8b-s1.md`: pure per-edge `RefreshEngine` + `RefreshCoordinator` (action `Task` once per pull, hold, minimum visible time on a one-shot timer), `ScrollMetrics.refreshHold` folded into `adjustedContentInset` (opened bounds-only at the lift, BEFORE the release reads the bounds, so an over-pull springs to `−(aci.top + H)`; cleared by the M5 inset rule), `beginRefreshing` / `endRefreshing`, `ReachEdgeWatcher` list on the state, axis-wide bounce force + sample / lift hooks in `PanCoordinator`; `RefreshEngineTests` + `RefreshHoldTests` + `ReachEdgeTests` (43 tests, both OS paths) and the whole unit suite (345) green on 27.0 + 17.5; NOT wired into the container yet (M8b-2); device risks R1–R3 open |
| M8b (2) refresher API | done | `docs/progress/M8b-s2.md`: members `refresher` ×5 (async / completion / custom view ×2 / edge-aware) + `ztronRefresher` twins + `onZTronScrollReachEdge` (twin), `RefreshResolver` (member ?? twin ?? `.refreshable` bridge, per edge, narrowed to the scrolled axes), `RefreshOverlay` (cold host, the one container hook) → `RefreshIndicatorsHost` → `RefreshEdgeIndicator` (`ChromeLeaf` on offset + metrics, alive while pulling / refreshing / retracting with the content (D39); `.system` / `.default` / `overlay` / custom `Binding<ZTronRefreshState>`), haptic 17+, named accessibility elements, demo `-ZTronScreen refresh` (8 sections) + `RefreshUITests` **11/11 on 27.0 preferred + forced and 17.5 preferred**; found and fixed a double action at the lift (`liftedThisTouch` in M8b-1's coordinator, `RefreshLiftTests`); unit **582/582** on 27.0 + 17.5; device risks R1–R3, R9, R10 open |
| M8b (3) scaling header | done (merged into main at f3ea9c7, 2026-10-27) | `docs/progress/M8b-s3.md`, branch `claude/cool-stonebraker-0015c9` (main merged in at 80e2e08): `withScalingHeader(size:scalingBehavior:snap:fade:header:)` returning `Self` (type-erased builder), `ScalingHeader/` (types, pure `HeaderMath`, spec, cold host, hot frame leaf on `.target` + `.metrics`, D11 gate leaf, `.fit` measure: `HeaderLayout` 16+ / measuring pass 15, snap, reader, API), resting height in `adjustedContentInset.top`, `.preserve` / `.stretch`, both snap modes through the M6 pipeline (compose hook after the behavior, before `willEndDragging`), refresher gap / overlay over the stretched band, inset consumers (indicators, `scrollTo` at the target, resize), D51 (a resize keeps the header's place; the M5 header term is `h − R`); demo `profile` + `banner`, `HeaderUITests` **9/9 on 27.0 and 17.5, preferred and forced**, `content.body` 0 and `header.builder` 0 in every run; device risks R4–R10 open, R5 seam under a rotation with `.aspectRatio` / `.fit` (Open 1) |
| M8b (3) seamless header | done (branch `claude/cool-stonebraker-0015c9`, main 9e60063 merged in; not merged into main) | `docs/progress/M8b-s4.md` (seam matrix), `M8b-s5.md` (review d16 fixes; section "M8b-s6 (close)"), `M8b-s6.md` (lead): D61 `.preserve` moves with the content + `ZTronHeaderBackground` (`.ambientBlur` / `.frostedGlass` / `.color` / `.view`); D62 the seamless mechanism (layout-driven `R(W, H)` with inputs bit-stable across the resize commit, slot between the safe areas, rigid layer groups, `.fit` adopted in the commit or the change's transaction, refresh indicator at the presented geometry, unclamped resize progress + safe-area steps); D63 top alignment of fitting content under a header (user to confirm); D64 the overflow container excludes the keyboard; D65 pull behaviour modifier (`.openGap` default, `.followContent` = D61). Shared fixes found by the checks: resize retargets near the drawn size (`ResizeCommit.outer`), app-animated safe-area changes, content interaction gate leaf (open item 17, pre-existing on main), refresh indicator layer group (open item 18). Seam lab (`scripts/seam`, analyzer v2.2) on 27.0 / 17.5 / forced: rotations, width / height / spring / retarget / bottom-pinned resizes, pulls, refresh holds, snaps, `withAnimation` scrolls: |seam| <= 0.67 pt, lateral <= 0.7 pt, no one-frame step; keyboard gap 0 / overlap <= 0.3; known limits in SPEC S10 (open items 15, 16, 18, 22; 19 fixed, 20 resolved by D66, 21 fixed, follow-ups reviewed and fixed 2026-11-01). Tests at f4622af: unit 785/785 on 27.0 + 17.5 (1 known issue); demo UI 175 per lane: 27.0 pref 1 load flake, 17.5 the 2 pre-existing, forced 0 (`M8b-s6.md`) |
| M8b header behaviors (D68–D70) | done (branch `claude/cool-stonebraker-0015c9`, 859f58b…HEAD; not merged into main) | `docs/progress/M8b-s7.md` (5 workflow builders, design `docs/design/M8b-header-behaviors.md`): `withScalingHeader(size:collapse:pull:snap:fade:background:overflow:header:)` + the deprecated `scalingBehavior:` overload; D68 `collapse: .slideBehind(parallax:backdrop:)` (header behind the content, background slot, clipped at the scroll view's frame); D69 `.stretch` = a render-time scale (`HeaderStretchEffect` + `HeaderStretchClip`; the user's aspect-fit banner now grows); D70 split fade `ZTronHeaderFade { rest, collapse, pull }` drawn per frame by `HeaderFadeOverlay`; SPEC S10 amended; demo `appbanner` (the user's setup) + `HeaderUITests`; unit 837/82 suites on 27.0 + 17.5 (9 known); seam lab PASS on 27.0 / 17.5 / forced (design §7 risks all measured); open items 28, 29, 30. Fixer round 1 (2c6bba8…): S-RS-1 / item 30 fixed (the `.stretch` hold's indicator goes up with the content, clipped to the band: 168–275 → 0 frames over the content), C-RC-1 / C-RC-3 fixed, C-RC-2 / S-RS-2 in SPEC S10 and item 15 (b); unit 839/82 suites on 27.0 + 17.5 (9 known). Fixer round 2 (e0d2a8b…): R1-RC1-1 fixed (a short `.stretch` hold centres the `.system` spinner in the band; `holdOffset` 20 / 30: 0 / 10 → 20 pt of it drawn), seam lab `hsys<H>` / `hend<s>` + `spinner.py`, open item 31. Re-check 2: R1-RC1-1 confirmed fixed on 3 lanes; new LOW RC2-1 = open item 32 (a re-grab during the `.system` band retraction steps the spinner), pre-existing 17.5 `.preserve` re-catch = item 33. Closer (2026-11-02): our item 24 renumbered 27 (main's 24–26 are other sessions'); open items 27–33 (27, 28, 29, 31, 32 wait on the user, 33 on triage, 30 fixed); suites: full unit last at fixer round 1 (839 / 82 suites, 27.0 + 17.5), full demo UI at 9170ca3 (182 per lane: 27.0 p 0 failures, 17.5 the 2 pre-existing, forced 0), fixer round 2 targeted (refresh-indicator suites 50 / 3 + demo UI Refresh + Header + Proof 38/38 on 3 lanes) |
| M7 (a) observer hub | done | `docs/progress/M7-s1.md` (b0ab38a): `State/ObserverHub.swift` (geometry / phase / visibility / target-visibility boxes, frozen geometry per pass, `!=`-guarded, phase queue flushed last, ≤ 4 deferred passes, DEBUG counters) + `deliverObservers()` in `deliverPending` after the delegate + `setPhase` → `enqueuePhase`; `ZTronScrollGeometry` value init + `bounds` + 18+ bridge; member + twin `onScrollGeometryChange` / `onZTronScrollGeometryChange` (recipes → one box per scroll view, nesting works) and content `onZTronScrollVisibilityChange`; Q1 measured against native (native `0→0` then `0→-62`, ours `-62→-62`), Q4 unprefixed members ship; 48/48 in the touched suites + DelegateOrder/Reader/Counter/TargetRegistry on 27.0 + 17.5, both paths; open: `storage.phase =` sites still bypass the queue (session 2) |
| M8 (1) chrome exemplar | done | `docs/progress/M8-s1.md`: `Chrome/{ChromeConfig,ChromeLeaf,ScrollIndicators,NativeChromeBridges}.swift` = the M8 pattern (member on `ZTronScrollView` + `ztron…` twin writing the env AND applying the native modifier, type mirror with gated conversions, hot values only through `ChromeLeaf`): `ChromeLeaf` (declared channels offset / zoom / phase / metrics, `ChromeSample.overshoot`), scroll indicators (`scrollIndicators(_:axes:)` + twin, `scrollIndicatorsFlash(onAppear:/trigger:)` + twins, `ZTronScrollIndicatorVisibility` ⇄ native 16 / 16.4, `ZTronScrollState.scrollIndicatorInsets` (in `ScrollMetrics`) / `flashScrollIndicators()`, `IndicatorMath`, fade `IndicatorController` on one-shot timers + one SwiftUI animation), overlay inside the viewport root before `.ignoresSafeArea`; `showsIndicators:` precedence MEASURED on a hosted native ScrollView (an explicit `.visible` beats the flag; design §2 corrected); 79 new tests in 6 suites + unit **477/477 on 27.0 and 17.5** (both OS paths, committed tree 5b9a6f7 = 17fc47a + M8-1); device risk 3 (constants vs UIKit) open |
| M6 (c) targets session 3 | done | `docs/progress/M6-s3.md` (8ad77c2, 17fc47a, 07d8f54): `Position/{ZTronScrollPosition,PositionDriver,ScrollPositionModifiers}` (write-back only at the release target and at settle, ≤ 2 per gesture, held/pending requests, `withAnimation` through a `PositionTicket` effect), `scrollPosition` ×2 member + twins (18+/17+ native halves), `DefaultScrollAnchor` + `ZTronScrollAnchorRole` (initialOffset / sizeChanges / alignment), `ScrollPosition` / `ScrollAnchorRole` bridges; demo `-ZTronScreen targets` (6 sections) + `TargetsUITests` **7/7 on 27.0 preferred + forced and 17.5 preferred**; closed R4 (SwiftUI's context velocity is pt/ms, D32), R5 (`.alwaysByOne` = first item beyond the lift; all four limits equal SwiftUI's on 27.0) and Open 4 (proxy first match = frame order, the upper scroll view like SwiftUI); full unit suite **480** green on 27.0 + 17.5 (both OS paths) |
| M6b content-integral overlay | done | `docs/progress/M6b-s1.md` + `M6b-s2.md` (revision R6: unit types, free-axis lengths) + `M6b-s3.md` (R7: clamp diagnostics) (branch `m6b-content-overlay`, fast-forwarded): member `scrollContentIntegralOverlay(anchor:overlayAnchor:size:scaling:content:)` + twin `ztronScrollContentIntegralOverlay`, `ZTronContentOverlayAnchor` / `…Size` / `…Scaling`, host = `Layout` on 16+ / `GeometryReader` + alignment guides on 15, public `ztronScrollCounterScaled(anchor:)` (S6 helper), `ChannelStorage.targetZoomChannel`; `ContentOverlayTests` 21, unit 637 on 27.0 + 17.5 (one load flake re-run green); `ContentOverlayUITests` 4/4 + `ResizeUITests` 13/13 on 27.0 + 17.5 both paths; overlay bodies 0 through drag, 4 rotations and pinch (D41) |
| UIKit observer (a) core | done | `docs/progress/UIKIT-s1.md` (5aba0db): `Gesture/UIKit/TouchObserverCore.swift` (pure; `TouchSample` → `[ObserverOutput]` in SpatialCatchGesture's order, pair magnification continuous across pair changes, no NaN/inf, timestamps = the shell's `now()`), `ZTronCapability.uikitTouchObserver` (`#unavailable(iOS 17)`, internal `preferredOSCeiling`) + public DEBUG `forceUIKitTouchObserver(_:)`, `ZTronScrollState.usesUIKitTouchObserver` (`let`, never with spatial events); `TouchObserverCoreTests` 37 (core 27 + spatial-equivalence 6 + gating 4) + AvailabilityTests; **core 100 % lines / regions / functions** (llvm-cov on the unit profdata: `xccov` lists no library files for this SwiftPM scheme); unit **520/520** on 27.0 + 17.5 in a clean worktree. Next = (b) shell + wiring + UI tests + gates |
| UIKit observer (b) shell | done | `docs/progress/UIKIT-s2.md` (9330cff): `Gesture/UIKit/UIKitTouchObserver.swift` (109 lines: passive window recognizer + anchor view + representable), wiring (`GestureAttach.observer` nil on the observer path, `CatchArming` bypassed, `PinchGestureAdapter` recognition-only, `PanCoordinator.init` `.spatial`), demo `-ZTronForceUIKitObserver` / `-ZTronShowToggle` / `-ZTronCancelProbe` + counters, `UIKitObserverUITests` 8/8 on 27.0 + 17.5 (preferred + forced), `UIKitObserverShellTests` 5, `scripts/coverage-uikit.sh` (llvm-cov, union of unit + 27.0 ×2 + 17.5 UI runs) → **100 % lines in both files**, `scripts/check-uikit-scope.sh` (comment-stripping grep gate) clean; unit **587/587** on 27.0 + 17.5 (clean worktree at 76823c4). D33. Open: the user's real 15/16 run; (c) docs |
| M7 (b) observation session 2 | done | `docs/progress/M7-s2.md` (607f40a + docs commit): phase observers ×2 (member + twin; `ZTronScrollState.writePhase` is the one place the phase changes, queued and flushed after the delegate; `holdingPhase` orders `willBeginDragging` / `willBeginDecelerating` before their transition), `ZTronScrollPhaseChangeContext` (geometry at the flush, velocity pt/s, nil without a motion) + 18+ bridges, `onScrollTargetVisibilityChange` (member + twin, typed `TypedTargetVisibilityBox`, recomputed on registry frame changes), demo `EventLogScreen` (delegate + modifiers + phase + geometry + target visibility in one log, native twin on 18+) + `ObservationUITests` **3/3 on 27.0 preferred + forced and 17.5 preferred** (the native test skips < 18); R2 measured: after the drag begins native and ours agree, at touch-down native coalesces `idle>tracking>interacting` into `idle>interacting` for a synthesized drag; 108/108 in the touched suites (+ DelegateOrder, ReleasePipeline, PinchPan, Counter) on 27.0 + 17.5 both OS paths |
| M8-8 delegate modifiers | done | same handoff: `Observation/DelegateModifiers.swift` (13 members + 13 twins, `viewForZooming` none), `DelegateObserverBox` list in `ObserverHub`, `notifyX` wrappers at all 13 sites (delegate first, then the boxes in registration order; `willEndDragging` threads the `inout` target; `shouldScrollToTop` = conjunction), 14 parity rows (13 + `viewForZooming`); `ZTronScrollState.scrollToTop(animated:)` added because `shouldScrollToTop` / `didScrollToTop` had no call site (M8-7 can reuse it); `DelegateModifierTests` 16 |
| SHEET sheet cooperation | done | `docs/progress/SHEET-s1.md` (spike), `docs/progress/SHEET-s2.md` (API): `View.ztronScrollYieldsToSheet(_ yields: Bool = true)` (environment-backed; pan / observer / pinch / double tap attached with `GestureMask.subviews` while true, `isEnabled:` on 18+; coordinator gate for the 15–16 UIKit observer; drag / pinch in flight ≡ cancelled touch; deceleration settles); default ≙ `.scrolls` without hand-off (documented, S12 amendment, D36); `SheetUITests` Y1–Y6 + `SheetYieldTests` (26 cases) green on 27.0 + 17.5 preferred / forced / uikit; open: the user's real 15/16 run |
| M8b D100 `.collapse(rest: .expanded)` (D108, item 68) | built on `claude/d100-rest-expanded` (from f1c19fb; not merged) | `docs/progress/M8b-rest-expanded.md`: `fingerHolds` + `motionReach` + `liftingFinger`, `keepsBounce`, G0b table, hosted / UI / seam / 0 px evidence; open items 93-96 |
| M8b D100 item 94 (D113) `.expanded` snaps over long content | built on `claude/d100-expanded94` (from bc363f1; not merged) | `docs/progress/M8b-d100-expanded94.md`: `HeaderSnapBehavior` also for `.expanded` over long content, UIKit's 250 pt/s gate (G0c), hosted / unhosted / UI rows, red-without-the-change evidence; open items 126-127 |
| M7 (c) … M10 | todo | M7 session 3 (transitions, R1 first), M8-2…7, M9, M10: SPEC O4 l.970–990 |

Test totals now (integrated HEAD f985f95, 2026-10-20 05:00, after the fan-out M6 s2 + DBG-s1 + M8b-1 + N-b/D30 + D29): `ZTronScrollViewTests` **349** (31 suites) green on iOS 27.0 and 17.5 (both OS paths) · demo UI full suite **55 executed + 4 skipped by design per run**: 27.0 preferred 55/55, 27.0 forced 55/55, 17.5 preferred 54/55, 17.5 forced 54/55 (the one failure = `PagerUITests.testPagerArbitration`, spike Q3 on iOS ≤ 17, Open item 1; `ProofUITests.testNoClockTicksAtRest` green on both devices and paths, so DBG-s1's fresh-simulator failure was a device artifact) · physics 111 · arbitration 39.
physics 111 · arbitration 39. Designs: `docs/design/{design-note,M1-physics,MC-contract,M2-render,M3-pan,M4-zoom}.md`.

## Next steps (in order; prompts are ready to paste)
1. [x] **Rotation centre in the user's full-screen tree (criteria A+B)** — done 2026-10-19 (D18/D19, `docs/progress/M5-s2.md` s4):
   measured root cause (one rotation = `vp inset` → `cs idle` → `vp size` → `cs open` in ONE run-loop turn; the intent
   was captured from the half-mutated metrics), fixed by capturing from the drawn geometry (turn origin). Screen-space
   acceptance green on 27.0 + 17.5, preferred + forced, both trees. The user still has to confirm on their own app
   (ZTronTesting compiles `../ZTronScrollView`): rotate ×1…×4 zoomed on a detail; even rotations must land exactly.
2. [x] **Pinch-release animation (criterion C)** — done 2026-10-19 (D20, `docs/progress/M4-s3.md`): the probe
   (`ZoomUITests/testPinchInsideLimitsReleasesWithoutMotion`) was green on 27.0 pref+forced and 17.5 pref BEFORE any
   change (XCUITest lifts both fingers in one batch: no motion, counters 30→30 / 31→31). The staggered lift real fingers
   make had four `PanCoordinator` defects (stuck synthesized pan, fling from pinch-phase velocity, hand-off catching the
   release bounce, late/stale DragGesture jump), fixed + 6 unit tests × 2 OS paths; ZoomUITests 7/7 on 27.0 pref+forced,
   17.5 pref. Confirmed by the user on the device (2026-10-19, main ≥ 1486752).
2b. [x] **User report: bounce "does not work" in the 16:9 image tree** — done 2026-10-19 (D21, `docs/progress/USER-s2.md`):
   not the gesture/physics path (`FittingAxisBounceTests`), the DRAWN frame: pixel-rounded effect size vs unrounded
   committed viewport → every frame at rest clamped by the resize path and the launch resize never closed. Fixed with a
   1 pt tolerance in `ContentTransform.isPlainFrame` and `resizeTick`; demo `ResizeUITests` `testUserTree{Vertical,
   HorizontalAlways}…IsDrawn` + launch phase idle. Confirmed by the user on the device (2026-10-19).
2c. [x] **User reports: double-tap snap (D22) and one-finger-lift snap (D23)** — done 2026-10-19 (`USER-s2.md`).
   User check pending on both (rebuild ZTronTesting against main first). Follow-up left: pinch overscroll is linear,
   native rubber-bands it (D23).
2d. [x] **Programmatic zoom calibrated against native** — done 2026-10-19 (`USER-s3.md`, D22 final): spike `-zoomCal`
   measured UIScrollView's zoom animations (ease-in-out, duration law), `ZoomTiming` replaces the progress spring;
   native fixtures in `NativeCalibrationTests`. Confirmed by the user on the device (2026-10-19): double tap in/out native.
2e. [x] **Pinch overscroll rubber band + didZoom cadence** — done 2026-10-19 (D24, `USER-s4.md`): two-finger slide past an
   edge resists like a one-finger drag, hand-off continuous; didZoom per frame kept by SPEC (documented).
2h. [x] **Second finger down again during the continuation (D29)** — done 2026-10-20 (`USER-s4.md` addendum D29): the old
   magnify gesture's cumulative magnification re-armed the pinch with base 1 at the re-touch; the first sample is the base
   now, and a release after a hand-off is held until the observer confirms a lift or two fingers (coordinator guard).
   Unit-tested both OS paths (XCUITest cannot stagger fingers); full suite 349/349 in a clean worktree. User device check pending.
2f. [x] **Snap at the lift, from the user's video (D25)** — done 2026-10-19 (`USER-s4.md` addendum): the magnify gesture's
   trailing `.changed` after the observer's hand-off re-armed the pinch with base 1 (2× → 4× in one frame). Ignored now.
   **Confirmed by the user on the device (2026-10-19, main 1486752): lifting one finger during the pinch and dragging no
   longer snaps.** The user also confirmed on the device (2026-10-19): the 16:9 bounce (D21), the double tap in and out
   (D22) and criterion C all look native. Side session s3-C closed: nothing of it is pending on the user.
2g. [x] **M8b amendment (design only, side session M8b-s0, Architect)** — done 2026-10-19: the user's three decisions landed in SPEC S9/S10/S11/S14,
   `docs/design/M8b-refresh-header.md` §2–3 (rewritten) and `docs/design/M8-chrome.md` §7b + task M8-8: refresh API single source = S9's `refresher`;
   `ZTronScrollView.withScalingHeader(size:scalingBehavior:snap:fade:) { header in … }` with the header preceding the content (also above a
   horizontal view) and `.preserve` / `.stretch`; every UIScrollViewDelegate method as an `onZTronScroll…` modifier. Header geometry reaches
   children through `ZTronHeaderProxy` + `ZTronHeaderGeometryReader` (reader tier), not an ObservableObject (D26). A1–A10 at the end of the M8b design
   **approved by the user (2026-10-19)**, with two constraints: keep `.refresher { action }` (default loader) and `.refresher(refreshView:action:)`
   as spelled (S9 "Mandatory shapes"), and no introspection anywhere (S2; the S10 mention is the reference's technique). No library or demo code.
   Handoff `docs/progress/M8b-s0.md`.
3. [x] **Full demo UI suite re-run** — done 2026-10-20 at 5eca9a7 (`docs/progress/ORCH-s1.md`): 27.0 preferred 42/42 and 27.0 forced 42/42
   (the earlier 27.0 --forced pager failure of `M4-s2.md` did not recur); 17.5 preferred and forced 41/42 each, the only failure
   `PagerUITests.testPagerArbitration` "swipe at the trailing edge pages" = the known spike Q3 = NO on iOS ≤ 17 (Open item 1, user
   decision). CalibrateUITests' 4 tests skip by design. Two test-runner subagents in parallel, one simulator each, separate derived data
   (`.build/dd-ui27`, `.build/dd-ui175`): ~9 min per run on 27.0, 7–16 min on 17.5 (a 600 s "collecting diagnostics" timeout inflated the forced run).
3b. [x] **Integrated verification after the 2026-10-20 fan-out** — done at f985f95 (`docs/progress/ORCH-s1.md` addendum): unit 349/349 on 27.0 and 17.5; demo UI 55 executed per run,
   27.0 preferred + forced 0 failures, 17.5 preferred + forced only the known Q3 pager case; `NestedPagerUITests` 13/13 everywhere; ZoomUITests/PanUITests green with D29. Two test-runner
   agents were cut off by the 5-hour limit mid-run; the xcodebuild processes finished on their own and the logs were read directly.
4. [ ] M5 (b) remainder (PanCoordinator resize rebase, adjusted insets into pan/pinch env) → M6–M9 builds from the
   ready designs (`docs/design/M6…M9`), M10. Sequencing per each design's resolutions.
   M6 (a) done 2026-10-20 (`docs/progress/M6-s1.md`, 7243121), D27 in 96671ed, M6 (b) done 2026-10-20 (`docs/progress/M6-s2.md`, 612b068) → M6 (c) session 3 done 2026-10-20 (`docs/progress/M6-s3.md`, 07d8f54): M6 is complete (open: R5 on 17.5, lazy content = M9). M7 (a) done 2026-10-20 (`docs/progress/M7-s1.md`, b0ab38a) → M7 session 2 + M8-8 done 2026-10-20 (`docs/progress/M7-s2.md`) → next in M7: session 3 (transitions, R1 first). M8b-1 done 2026-10-20 (`docs/progress/M8b-s1.md`); M8 (1) chrome exemplar done 2026-10-20 (`docs/progress/M8-s1.md`) → M8b-2 done 2026-10-20 (`docs/progress/M8b-s2.md`) → M8b-3 (scaling header) done 2026-10-25 on branch `claude/cool-stonebraker-0015c9` (`docs/progress/M8b-s3.md`, D51; merge = user); next in M8: M8-2 (ContentMargins, ContainerRelativeFrame, ClipAndBackground) on the M8-1 pattern.
5. [ ] **UIKit touch observer for iOS 15–16 (D31)** — **(a) done 2026-10-20 (`docs/progress/UIKIT-s1.md`, 5aba0db), (b) done 2026-10-20 (`docs/progress/UIKIT-s2.md`, 9330cff)**; next = (c) docs + the user's real 15/16 run. After the M6/M7/M8 sessions have committed: session (a) Sonnet builder
   `docs/design/UIKIT-touch-observer.md` §builder split (core `Gesture/UIKit/TouchObserverCore.swift` + `TouchObserverCoreTests`
   100 %, `ZTronCapability.uikitTouchObserver`, state let); then (b) shell + wiring + `UIKitObserverUITests` + the two gate
   scripts, coverage chased to 100 % on 27.0 and 17.5 with `-ZTronForceUIKitObserver`; (c) docs. Open questions answered (R1–R6 in the design note).
6. [ ] **M8b header behaviors (D68–D70) + batch M8b-s8 (D75–D80): fix the open items, the user checks on a device, then merges** — built 2026-11-02, closed 2026-11-02
   (`docs/progress/M8b-s7.md`, branch `claude/cool-stonebraker-0015c9` at the closer's docs commit; not merged into main). Next, in order:
    (a) **USER RULINGS 2026-11-02 (done deciding): every open item here is FIXED, none is accepted as a limit** ("Animations skip are
    not acceptable"; 28 and 29 "will be fixed"): batch **M8b-s8** = items 15 (b), 27, 28, 29, 31, 32, 33 (triage, then fix if ours),
    and D63 becomes an enum parameter of `withScalingHeader` defaulting to D63 (item 15 (a); D75 if free). The 15–16 fixes are to
    be confirmed on real iOS 15.0 / 16.0 on the user's M1 Mac once its SSH connection exists (branch pushed to origin for it);
   (b) the user runs the `appbanner` screen (or their own banner) on a device: pull (the image grows from its top centre, its bottom
   on the content), a refresh hold, scrolling during a refresh, rotation in a hold, `.slideBehind` under their bar;
   (c) the user merges into main with the merge notes in M8b-s7 (main's 250 pt/s release gate and its re-derived `HeaderStateTests`,
   BTN open item 11, the iOS 26+ hosting rule for the three new hosted suites, our open items 28–33 against main's next free number,
   D71 (another branch) and D72–D74 (main) taken), then the full unit suite and demo UI on 27.0 / 17.5 / forced.
   (d) **M8b-s8 CLOSED 2026-11-09** (`docs/progress/M8b-s8.md`): (a)'s batch is built (D75, D76 API + grow case, D78, D79, D80;
   items 15 (b), 27 instant / delay, 28 grow case, 31, 32, 33, 41, 47 fixed with numbers). Next, in order:
   1. a fix batch for the OPEN items, all FIX by the user's rule: 49–52 (rows animation × app-animated resize at the bottom, in
      either order, in one turn; `.preserve` header at its final width) with 46 (`.stretch` `.headerFollows` rotation, the
      span-based lift), then 48 (17.5 keyboard), 42 (app-animated inset during a pull), 43 (15–16 `.keepTextSize` `.fit` hold
      resize), 45 (15–16 pinch of fitting content), 15 (c) (scroll command during a resize), 35 (trigger stall); tests 44, 53, 54;
   2. then the full unit suite and the demo UI on 27.0 preferred / 17.5 / 27.0 forced at that HEAD (the last full runs were at
      ee0eaed, before fixer r1 / r2);
   3. batch M8b-s9: D76's crisp `.keepTextMagnified` path (accepted 2026-11-03) + D77 (item 29, item 27's rotation residual);
   4. the user's M1 lane runs the real 15.0 / 16.0 checklist in `docs/progress/M8b-s8.md` (section "Real iOS 15.0 / 16.0");
   5. the user answers the naming questions there (defaults are built) and merges with its merge notes.

**Builder kickoff template** (any part):
```
M<n> · part (<x>) · Builder
Read: docs/design/M<n>-*.md (all), the latest docs/progress/M<n>-s*.md handoff, the docs/SPEC.md ranges the design
names. Nothing else up front.
Do: part (<x>) exactly as the design assigns it, with unit tests on both OS paths
(scripts/test.sh -only-testing:ZTronScrollViewTests) and demo UI tests via scripts/test-demo-ui.sh <dest> [--forced]
on iOS 27.0 (id=897F9D8D-B10D-4D91-8E22-417A2B9D70AA) and 17.5 (id=7279872B-2799-489C-8D6F-03B4829B6737).
Commit at every green state. Done when: tests green; handoff docs/progress/M<n>-s<k>.md; State row updated.
Budget ~1–2% weekly. 2 failed attempts → advisor once → stop and hand off.
```

## USER ACCEPTANCE CRITERIA (2026-10-18, verbatim — check these before calling M5/M4 done)
- (A) "Rotating any even amount of times should bring me back to the exact initial contentOffset and scale, if no
  action was performed between rotations."
- (B) Preserve the visible centre "using ZTronMapKit geometry, that does that perfectly" (port of
  `ContentGeometry.normalizedCenter` / `contentOffset(normalizedCenter:…)`, D16; never edit ZTronMapKit).
- (C) "When magnification gesture ends it does a weird animation" — must not.
- (D) Physics must feel like native UIScrollView: calibrated against native ScrollView on 27.0 (`dff908b`,
  `docs/design/PHYSICS-calibration.md`); pinch-then-pan with two fingers must behave like UIScrollView (`9091f20`).
- User's real view tree for rotation: `ResizeScreen -ZTronResizeUserTree` (NavigationStack + GeometryReader + 16:9 box
  + both axes + zoom 1…4). The user tests on their own app; demo results alone don't close these.

## Open items
1. **DECISION NEEDED (user): spike Q3 = NO on iOS 17.5** (MC-contract.md §6 note E). Once the SwiftUI page's
   `DragGesture` recognizes, the hosting view's recognizer takes the touch and a UIKit paging pan fails before
   `gestureRecognizerShouldBegin` runs, so a `.container` answer can't move a UIScrollView pager on iOS ≤ 17.
   iOS 18+ works via gesture names (Q1/Q2/Q4/Q5 yes on 18.6/26.5/27.0; start-point Δ = 0.00 pt).
   Options: (a) ZTronPages fallback on 15–17: drive the pager with a SwiftUI pan (or a recognizer outside the
   hosting view) while the participant drops the drag on `.container` — no API change; (b) revise the contract
   before 1.0.0 (e.g. an additive hand-off callback). The spike suggests (a). Don't tag until decided. **DECIDED (user, 2026-10-25, D50): option (a)** — ZTronPages drives its pager with a SwiftUI pan on iOS 15–17 while the participant drops the drag on `.container`; no contract change. The tag now waits only for the user actions of item 5.
2. Spike notes for ZTronPages: hosting views swallow `touchesBegan` (use a never-recognizing observer recognizer);
   the container's first ask can carry < 10 pt so rule 1 near 30° is noisy; on 18.6 an unnamed
   `UIKitResponderGestureRecognizer` reaches `.began` on taps, so key rule 5 on the arbiter's answer. Does ZTronPages
   host its pager through a Representable? One arbiter per page or one in pager space? (`ZTronPages.swift`:
   `/Users/admin/Documents/ZombieTron/ZombieTron/ZombieTron/Utils/Pages/`). **User 2026-10-25:** ZTronPages is not implemented yet; write a ZTronPages integration design that overcomes this limitation (D50 fallback on 15–17, names on 18+) and folds in these notes. Design session proposed. **DESIGN WRITTEN (2026-10-25, PAGES-s0, `docs/design/ZTRONPAGES-integration.md`, branch `claude/upbeat-mendeleev-3a9d67`, proposal, no D-number yet):** recommends ZTronPages = a paging `ZTronScrollView` on every OS (D28 nested arbitration, pure SwiftUI, so note E / D47 cannot occur); the UIKit pager (own `UIScrollView`, names 18+, Q3-s1 `cancel` ≤ 17) as a recipe only; 8 open questions, Q1 = may ZTronPages depend on ZTronScrollView (S16 premise).
3. Not measured yet: fps / `clock.lagFrames`, 120 Hz on device; confirm 27.0 *preferred* really uses Observation
   storage (its counters equal the forced path's); `phaseReaderOnTransitionsOnly` UI test still to add. **User 2026-10-25:** left undecided for now.
4. Minor: `AvailabilityTests.minimumOSTableMatchesSDK` only cross-checks two hand-kept tables; the
   `ZTronScrollPhysics` enum shares its module's name and top-level names (`Velocity`, `Decay`) are generic. **CLOSED (user, 2026-10-25): OK as is.**
5. User actions: push ScrollArbitration to its own repo + tag 1.0.0, then switch both projects to
   `.upToNextMinor(from: "1.0.0")`; iOS 15/16 + Xcode 26.6 runs; device checks (ProMotion, gesture feel). **User 2026-10-25:** later.
6. ~~27.0 + all fallbacks forced: a second copy of the content on a parent re-evaluation~~ RESOLVED 2026-10-20
   (`docs/progress/DBG-s1.md`): gesture/completion paths were chosen in bodies from the process-wide switch
   (`CatchObserver.usesSpatial` → `CatchArmingProbe`'s `if let` around the content), so a re-evaluation outside the
   test's `withOSPath` scope flipped the branch on 18+. Now `let` flags on `ZTronScrollState` (R6). App/real 15–16
   never flipped (the set is fixed at launch). New open: `ProofUITests.testNoClockTicksAtRest` red on a fresh 27.0
   simulator at fd3d17a with and without the patch (DBG-s1 Open). **CLOSED (user, 2026-10-25): OK.**
7. ~~~45 UIKit "Observation tracking feedback loop detected" warnings in the full 27.0 unit run~~ RESOLVED 2026-10-25
   (`docs/progress/DBG-s9.md`, D52): 203 at HEAD 80e2e08 (673 tests), 0 after (676/676 on 27.0 ×2 and 17.5). Not the library:
   iOS 26+ UIKit counts Observation-tracking invalidations per object address (threshold 40) and clears the counts through
   `UIApplication.shared`, which is nil in the package test process, so they never cleared; each native SwiftUI `ScrollView`
   window costs its window 2 counted invalidations and windows reuse the freed address, so after ~20 such windows every
   later window there warned. Test windows holding a `UIScrollView` are now kept for the run (`ScrollViewWindows`,
   `HostWindowTests`), and `scripts/run-filtered.sh` fails any run that prints the warning. Possible follow-up (user): a
   host-app unit-test target would give the tests a real `UIApplication` and remove the cause instead of avoiding it.
8. N-a/N-b handoffs: `docs/progress/NESTED-s1.md`, `NESTED-s2.md` (N-b done 2026-10-20; SPEC S11/S12 amendment + parity row written). Still open: user device check of the pager + zoomer on `.innerWhenZoomed` incl. a second finger landing during an outer-owned drag (not scriptable in XCUITest), ZTronPages adoption (R6), three-level phase 2. **User 2026-10-25:** stays open until ZTronPages exists.
9. M6 s3 leftovers (`docs/progress/M6-s3.md`): R5 on 17.5 (SwiftUI's `scrollPosition(id:)` reported 0 in the aligned comparison, only ours is asserted there); `scrollTo(point:)` is an offset, not SwiftUI's content-space point (untested against native); native `ScrollPosition` bridge exercised on 18+ only through a hosted `ScrollView` (edge); lazy content (R2) is M9's; the full demo UI suite was not re-run (TargetsUITests only). **User 2026-10-25: compare against native** — behavioural parity is mission-critical wherever the native version shows no defect (R5 on 17.5, `scrollTo(point:)` vs SwiftUI's content-space point, the `ScrollPosition` bridge). Comparison session proposed.
10. **Sheets (SHEET-s1, 2026-10-21, `docs/design/SHEET-spike.md`, `docs/progress/SHEET-s1.md`)**: inside a `.sheet` a drag that starts on a `ZTronScrollView` never moves or dismisses the sheet (content always wins at every detent; not ZTron-specific: any recognized SwiftUI `DragGesture` / `SpatialEventGesture` does the same; header / grabber drags still work). Pure-SwiftUI fix measured: mask the gestures with `including: .subviews` per detent (`ztronScrollYieldsToSheet(_:)`, ~1–1.5 %); live top-edge hand-off needs UIKit. DECIDED (user, 2026-10-21): both: the limitation text + parity rows are written (SPEC S8/S11/S12 amendment 2026-10-21, D36) and `ztronScrollYieldsToSheet(_:)` goes to a builder session. **BUILT (SHEET-s2, 2026-10-21, `docs/progress/SHEET-s2.md`)**: the flag masks pan / observer / pinch / double tap with `.subviews` (iOS 18+ `isEnabled:`), a drag / pinch in flight ends like a cancelled touch, a deceleration settles on its own; `SheetUITests` Y1–Y6 + `SheetYieldTests` green on 27.0 + 17.5 (preferred, forced, `--uikit`); open: the user's real 15/16 run. Found on the way: SwiftUI `.scrollDisabled` did not stop a `ZTronScrollView` (`.ztronScrollDisabled` did) — FIXED by DBG-s6 (D38; the reader never ran), and the "9 pt residual offset" was the harness readout resizing the viewport, not the library. **CLOSED (user, 2026-10-25): OK** — `ztronScrollYieldsToSheet(_:)` merged into main (cdca45e, unit 673/673 on 27.0 + 17.5).
15. **Scaling header limits (M8b-s4…s6, D62, SPEC S10 "Seamless edges")**: (a) **M8b-s8 CLOSED 2026-11-09: D75 built (API + alignment + shape + lift + stretch; fixer r1 / r2: C-F1–C-F4, R1-RC1-1–4); still open under it: rotation of a stretching `.headerFollows` header (item 46), the 17.5 keyboard step (48), the rows-animation × app-resize family (49–52).** **D75 API, alignment, shape BUILT 2026-11-08 (M8b-s8 s8, 2db4012…4b8178f, handoff `docs/progress/M8b-s8-s8.md`): `fittingContent:` `.topAligned` (default = D63) / `.headerPinned` built, `.headerFollows` draws as pinned until s9 (lift) and s10 (stretch).** **Lift BUILT 2026-11-08 (M8b-s8 s9, 9ebe1bd…7f57020, handoff `docs/progress/M8b-s8-s9.md`): the header rides on fitting content on both slots and the top refresh indicator; K2 (hide only) shipped; `.stretch` by `L` at rest is s10.** **Stretch BUILT 2026-11-08 (M8b-s8 s10, a24ac2c…f0e6d31) except rotation (open item 46, FIX).** **USER RULING 2026-11-02: D63 becomes an enum parameter of `withScalingHeader`, default = D63's behaviour (D75 if free; scheduled in M8b-s8)**; was "D63 needs the user's yes": under a scaling header, content that fits is top-aligned vertically (alternative: the header follows the centred content, a gap above it, `.stretch` grows by the pad at rest); (b) ~~**USER 2026-11-02: FIX (no animation skips or 15–16 look differences are accepted as limits); scheduled in M8b-s8.** 15/16 path only: an overflow-limited `R` (`.capped` / `.refit`) lands in one frame at the commit of an app-driven animated resize (forced lane 70 / 35 / 31 pt, 84 pt `.fixed`, 115 pt landscape; a width change lands the width too: `.capped(0.25)` half covered,
402 → 241 pt, seam 29.3 pt and lateral 159.3 pt in one frame, closing over 1.1 s, `.compress` and `.slideBehind(1)` alike, S-RS-2 of the
header behaviors review, 2026-11-02), and a `.fit` header inside the band steps on app-driven resizes; rotations are seamless there; possible fix: a cold slot-level reader (resizes only) around the 15-path frame~~ **FIXED 2026-11-04 (M8b-s8 s5, D78, 432f2fe…106c216)**: the 15–16 header resolves from its own slot (the cold `HeaderSlotReader`, closure on resizes only) and `.fit` through two ideal-ratio boxes, so the animated pass lays it out at its final `R(W, H)` and the viewport commit re-sets nothing; every row of the table below PASSES (|seam| ≤ 1 pt, lateral ≤ 1 pt, no 60 Hz step ≥ 0.5 of the change) on 27.0 forced and preferred, 17.5 forced and preferred; counters (`HeaderFallbackSlotTests`): scroll / collapse / pull `header.slot` 0, `header.builder` 0; a resize `header.slot` ≥ 1 on 15–16, 0 on 16+, builder 0, content bodies 0; (c) **open, queued as a fix (user rule 2026-11-02; not the header path: D78 design §1.4)**: a scroll command issued while an animated resize is open (`combo`) is not seamless (the M5 intervention snaps the content: `beginIntervention()` (`State/ZTronScrollState.swift` 365) → `closeResize()` (1137) writes the final metrics and offset unanimated while the header keeps animating; lateral, back segment: forced 50.0 pt (`base27f`), forced with spike A 52.1, 27.0 preferred 53.3 with a 29.8 pt gap and a 31.2 pt content step, fraction 0.25, so 16+ too; direction: close or retarget the resize inside the app's animated transaction instead of unanimated; needs its own design); (d) `compositingGroup` cost on a real iOS 15/16 device unmeasured; (e) `ZTronScrollState.stepDrawn` is a heuristic over the last three drawn sizes (bounded by the step it misjudges).
    Item 15 (b), seam lab (`scripts/seam/baseline.sh`; before 7206175, after 106c216; forced = `-ZTronForceAllFallbacks`;
    cell = |seam| pt / lateral pt / largest 60 Hz step as a fraction of the header's change; `-` = no lateral move or no
    net change; full table and lanes in `docs/progress/M8b-s8-s5.md`):

    | row (`…-forced` on the forced lanes) | 27.0 forced before → after | 27.0 preferred | 17.5 forced before → after | 17.5 preferred |
    |---|---|---|---|---|
    | `aspect-half-preserve-width-capped25` (S-RS-2) | 29.3 / 159.3 / 1.00 → 0.52 / 0.17 / 0.03 | 0.50 / 0.29 / 0.03 | 28.7 / 0.32 / 1.00 → 0.50 / 0.33 / 0.02 | 0.50 / 0.28 / 0.02 |
    | `aspect-half-preserve-width-capped25-slide1` | 29.3 / 159.3 / 1.00 → 0.17 / 0.17 / 0.02 | 0.17 / 0.17 / 0.02 | | |
    | `aspect-rest-preserve-width-capped-height04` | 70.0 / - / 1.00 → 0.33 / - / 0.03 | 0.33 / - / 0.03 | 69.3 / - / 1.00 → 0.50 / - / 0.03 | 0.50 / - / 0.03 |
    | `aspect-half-preserve-width-capped-height04` | 35.2 / - / 1.00 → 0.50 / - / 0.03 | 0.33 / - / 0.03 | | |
    | `aspect-rest-preserve-width-refit-height025` | 31.3 / - / 1.00 → 0.33 / - / 0.03 | 0.33 / - / 0.03 | | |
    | `fixed-rest-preserve-width-capped-height04` | 84.2 / - / 1.00 → 0.33 / - / 0.02 | 0.33 / - / 0.02 | 88.5 / - / 1.00 → 0.50 / - / 0.03 | 0.50 / - / 0.03 |
    | `aspect-rest-preserve-width-capped-height04-vland` | 114.8 / 0.33 / 1.00 → 0.33 / 0.38 / 0.10 | 0.33 / 0.33 / 0.10 | | |
    | `fit-half-preserve-width` | 45.2 / 159.3 / 1.00 → 0.50 / 0.28 / 0.03 | 0.50 / 0.17 / 0.03 | 44.5 / 0.18 / 1.00 → 0.67 / 0.33 / 0.03 | 0.67 / 0.33 / 0.03 |
    | `fit-half-preserve-width-capped25` | 29.3 / 159.3 / 1.00 → 0.50 / 0.20 / 0.03 | 0.50 / 0.32 / 0.03 | 28.7 / 0.28 / 1.00 → 0.50 / 0.28 / 0.03 | 0.50 / 0.33 / 0.02 |
    | `fit-half-preserve-width-vretarget` | 45.2 / 159.3 / 1.00 → 0.33 / 0.17 / 0.04 | 0.50 / 0.17 / 0.04 | | |
    | **`fit-half-preserve-width-grow`** (KEY: a `.fit` content change in the band) | not re-measured (0.17, the header kept its height) → 0.50 / - / 0.04 | 0.50 / - / 0.04 | not re-measured → 0.50 / - / 0.04 | 0.50 / - / 0.04 |
    | controls: `fit-rest-preserve-width`, `fit-half-preserve-width-slide1`, `fit-half-preserve-rotate-sticky`, `fit-rest-preserve-width-grow`, `fit-half-preserve-scroll-band`, `aspect-rest-preserve-width`, `aspect-rest-preserve-rotate-capped`, `aspect-half-preserve-scroll-band-capped25` | PASS before and after (≤ 0.50 / ≤ 0.49 / ≤ 0.10; 0.10 = a rotation's own frames) | same | | |
    | `aspect-rest-preserve-pull-capped25-opengap` | 102.0 (the `.openGap` pull, by design) before and after | 102.0 | | |

16. **Keyboard and the scaling header (D64, 2026-10-27)**: (a) iOS 15/16 runtimes unverified on this host: the 15 path (the probe in the viewport preference) is measured on the 27.0 forced lane, the 16+ path (`KeyboardProbeLayout`) on 17.5 and 27.0; (b) with an engaged limit the header can be taller than the region above the keyboard (landscape `.capped(0.5)`: 191 pt over 178 pt; `.refit` 382 pt): the content is reachable by scrolling (the header collapses); a direct consequence of D64; (c) not the header, seen before D64 too: while the keyboard animates, the container's clip follows its frame (SwiftUI animates it in the keyboard's curve, the keyboard moves on its own), so for several frames a band of the background shows between the content's last row and the keyboard's top (seam lab, 17.5 and 27.0).
17. ~~Per-frame content-overlay placements in a pinch after a rotation round trip (27.0 preferred under host load,
   `ContentOverlayUITests.testCounterScaledMarkerKeepsItsScreenSize`, M8b-s6 core check finding 3)~~ FIXED 2026-10-27 on
   branch `claude/overlay-place-fix` (from 79a5896; `docs/progress/M8b-s5.md` "Overlay placement fix"): pre-existing on main
   9e60063. `TransformHost`'s per-frame body re-created `.disabled(blocked)` (an environment transform), which on 27.0
   re-laid out every control in the content on every scroll / zoom frame, and with it the overlay `Layout` holding the
   demo banner's `Button`. The gate is now its own leaf (`ContentInteractionGate`, one `Bool`); regression unit test
   `ContentOverlayTests.motionFramesDoNotLayOutControlsAgain`. 17.5 never showed it (hosted or UI).
18. **D65 `.openGap` limits (2026-10-27)**: (a) ~~the hold indicator during a rotation that takes the gap below the screen~~
   FIXED 2026-10-27 (D65 review fixes, 8b5d3ad + 5b32f97; `docs/progress/M8b-s5.md` "D65 review fixes"). The first text ("not
   drawn") was wrong: on the way to landscape the indicator vanished at once, and on the way BACK it was drawn at its final
   portrait place over the header Core Animation was still shrinking (27.0 / 17.5 / forced, 5-8 frames, up to 79 pt off the gap),
   then drifted into the gap. Root cause: SwiftUI drew no layer for the indicator while its place was outside the viewport (no
   marker layer in the hosted layer tree, `RefreshIndicatorLayerTests`), so Core Animation had nothing to interpolate; `.stretch`
   the same (its overlay placement was nil there). The indicator box is now its own layer group (17+ `geometryGroup()`, 15–16
   `compositingGroup()` only under a scaling header since the final check, 53b272c: grouped in every view, the 15–16 group kept
   a headerless view's custom indicator from blending with what is behind it), still laid out at the clip's place (a
   render-time translation, 8b5d3ad, broke `withAnimation` resizes: 88 pt), and an overlay clip is never shorter than the
   indicator. Seam lab, rotation during a hold (uncapped 16:9, frames with
   the gap on the screen): see the handoff table; width hold unchanged (within 0.5 pt). (b) iOS 15/16 runtimes unverified here
   (the forced lane on 27.0 only), as item 16 (a).
19. **Headerless twin of item 18 (2026-10-28, reported by the D65 final check, pre-existing)**: ~~a view WITHOUT a header, a top
   refresh hold, a rotation to landscape and back: S7 scrolls the gap off the screen in landscape (the placement is nil there), and
   on the way back the indicator is drawn at its final place over the content for about 14 frames~~ FIXED 2026-10-28 (779acb1 +
   008aa87, `RefreshIndicators.swift`; notes `scratchpad/i19/notes-build.md`). In the gap, while refreshing (the hold, the spinner's
   retraction), the placement is kept whatever the pull: the indicator's box (a layer group) keeps its far edge on the content's
   edge (`[pull - max(L, hold, pull), pull]`), so it moves rigidly with the content off the screen too, and an outer group from the
   edge's base on clips the drawing to the gap (nothing visible while the gap is closed or covered: no change at rest or for
   pull > 0). `.system` keeps going with the content's edge below 0 (continuous) until it sits at the hold's rest place (H/2 before
   the edge). A pull or its release still ends at 0 (rig body runs unchanged). Seam lab (`holdgap.py`: frames with the indicator's
   place on the screen in place / over the content / missing, new `testRotateFromLandscape` for leading / trailing): 27.0 top
   66/73 in place, 16 over, 4 missing -> 73/73, 0, 0; bottom 67/74, 0, 4 -> 73/73; leading 49/61, 15, 9 -> 84/84; trailing 67/79, 0,
   9 -> 81/81; 17.5 top 50/55, 16, 3 -> 55/55; bottom 50/59, 0, 5 -> 59/59; leading 53/61, 15, 6 -> 54/54; trailing 53/64, 0, 9 ->
   63/63 (max deviation <= 0.75 pt). Overlay control and the header rotate-hold scenarios (item 18 (a)) unchanged (all 9 PASS,
   = the final check). Tests: `RefreshIndicatorTests.aHoldScrolledAwayKeepsItsBoxOnTheContentsEdge`,
   `aLargerHoldRestsTheSystemIndicatorInItsMiddle`, `RefreshIndicatorLayerTests.aHeaderlessHoldScrolledAwayKeepsItsIndicatorOnTheContentsEdge`.
20. **15–16: a custom refresh indicator without a header has no layer off the screen (2026-10-28, the remainder of item 19)**: ~~the
   final check of D65 keeps it ungrouped on 15–16 (a compositing group isolates its blend modes), so SwiftUI drops its layer while
   its gap is off the viewport and a rotation back draws it at once at its final place (forced lane, unchanged: top 9 frames over the
   content, leading 15; `withKnownIssue` in the layer test). The built-in indicator is grouped there and keeps its layer. A spike
   grouping every 15–16 indicator removed most of it (forced top 0 over, leading 79/79 in place) but the 15–16 headerless CONTENT
   itself tears in a rotation (its group is only under a header, review d16), so the indicator cannot be rigid with it there either.
   Lead / user decision: blend-mode parity (now) or the rotation (group custom indicators too; the blend test would change on 15–16).~~
   RESOLVED 2026-10-28 by D66 (2121913; notes `scratchpad/i19b/notes-build.md`): still ungrouped (blend modes kept, no layer off the
   screen: the layer test's `withKnownIssue` stays), but hidden (opacity 0) for a resize that begins with nothing of it visible,
   shown when the resize is drawn frame by frame or, for a rotation, in a 0.1 s reveal of its own. Forced lane, headerless hold
   (holdgap: in place / judged, over, missing): top rotation 70/77, 9, 7 -> 72/79, 0, 7; leading 68/79, 15, 9 -> 67/79, 0, 9;
   trailing 66/79, 0, 10 -> 66/78, 0, 9; bottom 68/81, 3, 10 -> 67/80, 3, 10 (those 3 at the first rotation's start: the 15–16
   headerless content lands at once, as before); a `withAnimation` resize shows it at once (height 0.4 and back 59/59 in place).
   17+ and the built-in indicator unchanged. Test `RefreshIndicatorTests.aResizeThatBeganWithNothingVisibleHidesItUntilItIsDrawnFrameByFrameOrOver`.
   Amended 2026-11-01 (review of item 21 follow-ups, 18620ed; D66 amended): that 0.1 s reveal was drawn as a translucent fade
   over the content still sliding in (SwiftUI animates what an Animatable modifier's body derives with the same transaction:
   the "0 for 85 %" hold became a 0.1 s fade from ~0.18 s into the 0.3 s rotation; holdgap saw only opaque white: forced
   leading 4 frames at 33-82 % at a19ea0f, 7 at 8f902f4; the bottom's 3 were the status bar's battery icon). The reveal now
   waits out the rotation (plain opacity, a 0.15 s fade after 0.3 s) and D66's gate reads the boxes' latched group. Forced lane,
   headerless rotations top / bottom / leading / trailing: 0 frames over (opaque or translucent), 0 off (was 0 / 3 / 3 / 3, up
   to 205 pt), missing 7 / 15 / 10 / 9 -> 23 / 30 / 23 / 24 (hidden through the rotation back, opaque 0.17-0.18 s after it
   lands: the price of no layer off the screen). iPad rotations (0.4 s) not measured.
   2026-11-04 (M8b-s8 s4, D80, supersedes D66): drawn BEHIND the content instead of hidden. No frame over the content, none
   missing after a rotation's end or an instant resize; the rotation's start residual is item 27's (ruled, M8b-s9).
21. **An animated resize during a hold draws the indicator over the content (2026-10-28, review of open item 19, pre-existing)**:
   ~~a headerless hold, the scroll view's height animated to 0.4 top-pinned and back (easeInOut 1.2 s): S7 takes the gap off the
   screen and back; during the open resize the leaf took the pull from the committed target and `RefreshResizeEffect` moved the
   placement by the inset / size change only, not by the content's S7 offset change: the indicator vanished at once on the way out
   and was drawn at its final place over the content still sliding in (holdgap.py: 57 frames over the content, about 1.1 s; 27.0,
   17.5 and forced, before and after item 19)~~ FIXED 2026-10-28 (a04c279 + 8b9cbcc, `RefreshIndicators.swift`; notes
   `scratchpad/i19b/notes-build.md`). The outer region is laid out as the drawn viewport from the committed base (plus a margin of
   the committed cross length on each side) and the box sits in a frame of the drawn viewport's size inside it, so the render-time
   moves are functions of the drawn size (`RefreshResizeEffect`): `.cross` at the leaf (centred in the drawn width / height, outside
   the groups: inside the 15–16 region group it was not drawn per frame, forced `.stretch` width 80.5 pt off), `.region` to the
   presented base, `.box` with the content's edge as `ContentTransform` draws it (`ResizeMath.resolve` at that size; an overlay with
   its base; `.followContent` less the bound's move). Identity at the committed size: rotations unchanged. Seam lab (holdgap.py: in place / judged,
   over, missing), height 0.4 and back, headerless top: 27.0 33/61, 57, 16 -> 59/59, 0, 0; 17.5 31/56, 57, 15 -> 58/58, 0, 0;
   forced 28/52, 47, 15 -> 59/59, 0, 0. The same at the bottom edge: 57 -> 0 frames over (27.0, 17.5, forced), the horizontal lab's
   leading gap in a width change 47 -> 0 (their missing frames are the gap beyond the shrinking scroll view, which holdgap's window
   base counts; forced bottom keeps ~10 more clipped frames at the end of the growth than 17+: the ungrouped indicator, item 20);
   headerless width 176/176 -> 178/178; `.openGap` / `.followContent` / `.stretch` height 0.4 and the `.stretch` width resize in
   place (lateral <= 0.34 pt; forced 80.5 pt at a04c279, fixed by 8b9cbcc); rotations unchanged (headerless, 4 edges, 0 over;
   item 18 (a) rotate-hold 9/9 PASS).
   Tests: `RefreshIndicatorLayerTests.anAnimatedResizeDuringAHoldKeepsTheIndicatorOnTheContentsEdge` (presented tree every 0.05 s,
   height and width, both paths: before 11 / 7 samples over the content), `RefreshResizeEffectTests` (cross / region / box deltas).
   Review 2026-10-28 (a19ea0f): a commit that moved the base (a top-pinned height change takes the bottom off the home
   indicator, inset 34 -> 0) left the box's effect at the committed size on 15-16, so a forced bottom overlay jumped 500 pt
   mid-content; the region's base is a render-time translation now and the cross move the box's (SPEC S9; test
   `anAnimatedResizeThatMovesTheBaseKeepsTheHoldOnItsDrawnEdge`). Verified 2026-11-01: drawn 84/143, 59 missing, a 500 pt step
   -> 157/157, 0 missing, largest step 0.10 of the travel (the forced recording's repeated frames; 17.5 / 27.0 0.025).
   Follow-ups 2026-11-01 (18620ed + the review commit): D66's reveal (item 20), `holdgap.py` sees a translucent probe and only
   a probe-sized ring (the battery icon and a lab button were 'over'); seam lab 3 lanes x 21 scenarios: 0 frames over, the
   rest as at a19ea0f (`M8b-s6.md` "Review of item 21 follow-ups").
   Fix round 2 2026-11-01 (27bc80f, review MEDIUM, pre-existing at 8f902f4): the symptom a19ea0f fixed for a resize ("a bottom
   hold in the gap vanished at once") remained for an app-animated bottom `.safeAreaInset` (seam lab kbfake, 150 pt). That is an
   inset-only change (the viewport extends over the inset: only `aci.bottom` moves, 128 -> 278 hosted), reported after the
   layout pass that animates the container's frame and written unanimated, so the indicator's region clip jumped to the new base
   while the container's clip (its frame) followed the app's curve: the gap hold vanished on the first frame (all 3 lanes) and an
   overlay jumped 150 pt. `ZTronScrollState.insetFollow` keeps the turn's animation; `RefreshBaseFollow` makes the leaf draw that
   base move in it (overlay always, the gap only where the content's edge stays), set BELOW `RefreshPlacementEffect` (its own
   `pull` lands at once: interpolating it re-animated the values its body derives every frame, which lagged most of the change).
   Seam lab (kbseam.py: frames judged / bad > 1 pt, gap vs the frame's drawn bottom, overlay vs its rest distance): gap 27.0
   26 bad -> 146 / 0, forced 26 -> 139 / 0, 17.5 26 -> 146 / 0; overlay 137 / 0, 119 / 0, 137 / 0 (worst 0.67 pt); controls
   unchanged (height04-hbottom, forced rotate-hbottom, forced height04-hbottom-hoverlay). Test
   `RefreshIndicatorLayerTests.anAnimatedSafeAreaInsetSlidesTheHoldWithTheFrame` (c5ffc4a 4/4 fail, fix 4/4).
27. **FIXED for instant resizes and the delay after a rotation (2026-11-04, M8b-s8 s4, D80, 5323f20); the 15–16 rotation-start
   residual is RULED by D77 (user, 2026-11-03) and scheduled in M8b-s9 (the custom headerless indicator grouped by the probe,
   i29 §5.5), not blocked on the user.** D80 draws the ungrouped headerless gap indicator BEHIND the content and deletes D66, so
   nothing is hidden and nothing has to tell an instant resize from a rotation. Numbers (forced, `holdgap.py`, before 6b00454 →
   after): instant resize (`fixed-rest-preserve-width-noheader-hold-height04-instant`) 26 frames missing → 0 (57/57 in place, 0 over /
   tint / ghost; with `clearrow` 29 → 0, 0 seen through the clear row); rotations top / leading / trailing / bottom: missing after
   the rotation's end 10 / 11 / 11 / 10 → 0, inside the rotation that brings the gap back 5 / 4 / 4 / 11 → 1 / 0 / 0 / 5, 0 over
   everywhere, the start unchanged within a frame (7 / 4 + 4 / 4 + 5 / 8); 27.0 preferred and 17.5 unchanged (0 missing / over
   / off).
   Residual (pre-existing in kind, as in the spike; ruled, M8b-s9): from a rotation's first frame the indicator is gone (its
   gap is off the window in the final layout and it keeps no layer, so Core Animation has nothing to turn away with the
   content); the top edge's return draws it one frame late; leading / trailing follow the window's edge for 3 frames at the
   end (up to 12.3 pt), and the leading `clearrow` shows it through the clear row in 1 frame then; at the bottom it is drawn
   at its final place for the 3 frames before the forced headerless content (180 pt off: its own 15–16 rotation) lands. 17+
   keep it in place. Real 15/16 (M1 lane): the checks in `docs/progress/M8b-s8-s4.md`.
   Was: **USER 2026-11-02: FIX (no animation skips or 15–16 look differences are accepted as limits); scheduled in M8b-s8.** **15–16: D66's reveal also delays an instant resize (2026-11-01, review LOW, not measured, OPEN; user decision)** (numbered 24
   on this branch until 2026-11-02, renumbered because main's 24–26 belong to other sessions; main reserves 27 for it): 18620ed's reveal (opacity
   0 for 0.3 s, then a 0.15 s fade) follows every resize the watch closes undrawn, and an instant (unanimated) resize closes
   undrawn exactly as a system rotation does ("never animated": SwiftUI lays out the final state once in both). So on the
   ungrouped path (15–16 or forced, a custom indicator, no header) a hold whose gap was off the screen and comes on it in an
   instant layout change (a toolbar hidden without animation) shows an empty gap for 0.3 s and is opaque after ~0.45 s (a19ea0f:
   ~0.1 s; before D66: at once). Not fixed: nothing pure-SwiftUI tells the two apart (the transaction has no animation in both, the
   watch closes one turn in for both); an orientation-flip heuristic would give single-axis system resizes (iPad Split View /
   Stage Manager, Core Animation-interpolated, no iPad lane) back the item 20 symptom (drawn over the content), which is worse
   than a late reveal. Options: accept; or reveal at once when the size change is single-axis and measure on an iPad lane first.
28. **GROW CASE FIXED 2026-11-07 (M8b-s8 s6 16+, s7 15–16): `.keepTextSize` keeps the header text at its point size on 27.0, 17.5 and forced (edge ratio 1.000 against rest, text box = rest); `.keepTextMagnified` crisp path in M8b-s9 (below).** **USER ACCEPTED 2026-11-03 (D76): the fix is the scoped UIKit raster engine of `d76-magnified.md`, built in M8b-s9.** **USER 2026-11-02: FIX (no animation skips or 15–16 look differences are accepted as limits); scheduled in M8b-s8.** **USER RULING 2026-11-02 (D76): an option, not a look change: default `.keepTextMagnified` (magnified as with D69, made crisp); the layout grow that keeps text at its point size is the other case.** **`.stretch` pull blurs text in the header while pulled (2026-11-01, header behaviors step 3 / D69, measured, OPEN; user
   decision)**: the stretch is a render-time scale (D69), so Core Animation scales the header layer's bitmap: a 24 pt
   text's edge width grows 1.25x (17.5) to 1.8x (27.0, forced) at s = 1.25 (seam lab `-ZTronSeamHeaderText 1`, all lanes, not
   only 15-16). Transient (pull and refresh hold), images unaffected in kind. A re-raster would re-run the header body (S4).
   Options: accept and document in SPEC S10 (proposed); or a user opt-in that re-lays the header at the pulled height.

29. **USER RULING 2026-11-03 (D77): the public route (G + a probe turning off the public `allowsGroupOpacity`), built in
   M8b-s9; route P documented, not built; the three pre-existing 15–16 blend differences only P closes stay by this ruling.**
   **USER 2026-11-02: FIX (no animation skips or 15–16 look differences are accepted as limits); scheduled in M8b-s8.** **15–16: a content child's blend mode does not reach a `.slideBehind` header (2026-11-02, header behaviors step 4 / D68,
   from the code, not pixel-measured, OPEN; user decision)**: the content scrolls over the header; on 15–16 its layer group is a
   `compositingGroup()` (`ContentLayerGroup`, needed for rigid rotations), so a `.blendMode` inside the content composites
   within the content, while on 17+ (`geometryGroup()`) it blends with the header behind. The mirror of SPEC S10 "15–16 layer
   groups" for the header. Options: accept and document in S10 (proposed, with the step 6 amendment); or measure with a
   pixel UI test on the forced lane first.

30. **A programmatic hold's opening draws the indicator over the content under a `.stretch` header (2026-11-02, header
   behaviors step 6 seam lab, measured, pre-existing)**: FIXED 2026-11-02 by the header behaviors' fixer round 1 (S-RS-1, 2c6bba8,
   `RefreshIndicatorMath.inStretchBand`; SPEC S10 "Refresh with the header"): the `.stretch` band's indicator is drawn only over the
   band and on its far end (the header's drawn bottom) once the band is shorter than the indicator, also while refreshing, with the
   gap's box and region (item 19). The same fix covers the reviewer's S-RS-1 (a hold the content is scrolled out of drew the
   indicator over the content the whole time: seam lab fling 168 / 170 / 168–275 frames on 27.0 / 17.5 / forced, all collapse modes,
   now 0). Opening, all `.stretch` hold scenarios (fling-hold k 0 / 0.25 / 1, appbanner, rotate-hold, width-hold, height 0.4): the
   probe stays 20.3–20.8 pt inside the band on 27.0, 17.5 and forced, 0 frames below the header's bottom (before: 27.0 9–11 frames, up
   to 37 pt). ~~`beginRefreshing` at rest (the lab's `-ZTronSeamHold 1`, 0.8 s
   after launch) animates the hold's inset 0 → 60 pt, but the indicator (the lab's opaque 20 pt square) is drawn at its final
   place in the stretched band from the first frame: the content and the header's bottom slide down under it, so for 13–17
   frames (about 0.25 s) its bottom is up to 40 pt below the header's bottom, over the content's top. Appbanner lab rotate-hold:
   27.0 15 frames (max 39.8 pt), 17.5 17 (39.9), forced 13 (39.9). The same before D68–D70: the M8b-s6 follow-up baseline
   `aspect-rest-stretch-rotate-uncapped-hold` 27.0 14 frames / 35.7 pt, 17.5 15 / 39.7 (`scratchpad/fu/seam`), b4's g27 14 /
   37.6. `probe.py`'s default window (−80, +6) counted those frames as missing, so earlier steps read "missing = before the hold";
   `--window=-80,40` shows them. Steady hold: the probe sits 20.3 pt inside the band. Not measured: a finger pull's hold (the
   content comes up to the hold, so the band never closes under the indicator), `.preserve`, a hold's retraction. A headerless
   hold keeps its far edge on the content's edge and is clipped to the gap (item 19), so it does not show this. Options: give the
   `.stretch` band's indicator item 19's treatment (box far edge on the header's drawn bottom, clipped to `[top0, top0 + g]`);
   or accept for programmatic openings.~~

31. ~~**A `.stretch` pull that triggers below `indicatorHeight` moves the `.system` spinner at the trigger** (2026-11-02, header
   behaviors fixer round 2 / R1-RC1-1, non-default configuration; USER 2026-11-02: fix, scheduled in M8b-s8)~~ **FIXED 2026-11-03
   (M8b-s8 s1, 8e0f364; drawn as measured once item 41 was fixed, 782513b; no D-number, plan C8)**: the band's `.system` pull look
   hands over to the refreshing look by the trigger (`center = min(s, L) − L/2 + max(0, L·dragPosition − p)/2`: the slide-in look
   for `T ≥ L`, `min(s, L)/2` from `p = T` on) and the band's / overlay's pull opacity is `min(1, max(p/L, dragPosition))` (L2: 1
   at the trigger). The designer's centred pull look (L1) is not built: an established look stays (plan §9 Q3 offers it as an
   option). Seam lab (`scripts/seam/handover.py`; 27.0 / 17.5 / forced, two runs where two numbers): `rtrig40` largest
   |Δcentre − Δpredicted| 0.83, 0.83 / 0.92, 0.67 / 1.0 pt (before, 61c7e21 lab on 88828d7: 9.67 / 10.33 / 9.67, at the
   trigger), centre − band/2 from the trigger on ≤ 0.33 / 1.0 / 0.67 (before 10.0 / 10.33 / 10.0), largest one-frame opacity
   rise 0.31, 0.21 / 0.29, 0.29 / 0.40 of the rise to the trigger (before 0.60 / 0.62 / 0.60); `rtrig30` 1.17, 1.0 / 1.0 / 1.0
   (before 10.33 / 10.0 / 10.0), centre ≤ 0.33 / 0.67 / 0.0, opacity rise 0.36, 0.34 / 0.30 / 0.27 (before 0.82 / 0.84 / 0.82);
   0 frames over the content, 0 jumps, 0 vanishings on every run. The 1.17 is one pre-trigger frame of a 6 pt band step; the
   same measurement reads 0.67–1.0 on the before's unchanged default pulls. Default trigger (`pull-refresh`): per band the
   drawn centre and height equal the before's (27.0: all; 17.5 / forced: 1–2 bands one pixel row apart, as two runs of the same
   code are). Was: the spinner moved `(L − T)/2` (10 pt at T 40) and the opacity stepped `T/L → 1` in the trigger's frame.
   Real 15/16 (M1 Mac lane): math (`RefreshIndicatorMath`), the same on every OS; check `rtrig40` / `rtrig30` (no centre step,
   opacity 1 at the trigger).

32. ~~**Re-grabbing the content during a `.stretch` `.system` spinner's retraction steps it** (2026-11-02, header behaviors
   recheck 2 / RC2-1, default configuration; USER 2026-11-02: fix, scheduled in M8b-s8)~~ **FIXED 2026-11-03 (M8b-s8 s1,
   8e0f364; no D-number)**: the engine carries the refreshing look through a catch of the retraction (`RefreshEngine.carried`,
   refresh design §3.2: until the pull fires, the lift (the retraction goes on with the look), a cancel or the content back at
   rest) and `holdsPlacement` holds the band placement for every built-in style (L3: the `.default` band end no longer drops to
   `H/L`, the sibling of item 31). Seam lab, 27.0 / 17.5 / forced: `regrab-rdur0p2` vanishings 0 / 0 / 0 frames (before 26 / 26
   / 30), the spinner drawn 20 pt whenever the band is 20 pt or more; `fling-hold-hsys60-hend1p5` 0 over, 0 jumps, 0 vanishings,
   20 pt at rest; `.default` band end (`hdef30` / `hdef45-hend1p5`) largest one-frame fall 0.09, 0.09 / 0.08, 0.13 / 0.06, 0.16
   (before 0.16, 0.22 / 0.22, 0.21 / 0.11, 0.20). Was: the spinner switched to the pull look in one frame (`(L − s)/2`, opacity
   `1 → s/L`). The catch during a SwiftUI reset (`hreset4`) is s3's (D79). Real 15/16: engine + math; check `regrab-rdur0p2` (no
   vanish) and `hdef30-hend1p5` (no opacity step).

33. **FIXED (2026-11-04, M8b-s8 s3, D79; the 17.5 header residual included).** Was (2026-11-02, header behaviors recheck 2,
   17.5, pre-existing): a finger that caught the content while the SwiftUI-drawn reset (`resetAnimation: .swiftUI`, D39) drew
   it back began from the MODEL (already at rest), so the drawn content dropped by the rest of the reset and SwiftUI 17.x
   added that rest to every effect afterwards (the `.preserve` arrow 1.3–10 pt over the content, the `.stretch` header off
   the content for 2+ s). Fix (D79): the touch catches the content where it is DRAWN (touch-down, the model adopts the probe's
   drawn offset and zoom), 17+ ends the reset at the catch (`CatchableResetAnimation`), every offset-following effect pins
   its model value until its interpolation reaches it (`CatchPin`; the 15–16 path's only mechanism). Seam lab
   (`hreset4` + `fdown`, `scripts/seam/catchcheck.py`), before (c1ec40f) → after, 27.0 / 17.5 / forced:
   - `.stretch` (`…-stretch-fling-hold-hsys60-hend1p5-hreset4-fdown`): band fall beyond the reset's own over the 4 frames
     before the catch 0.68 / 0.66 / 2.0 → −0.66 / 0.67 / 0.67; spinner 12–13.3 / 16–20 / 13.3–17.3 pt → 20 / 20 / 20 on
     every frame; its step against the content vs the centred look's (−band step/2) 4.67 / 10.34 / 4.0 → 0.0 / 0.67 /
     0.34 pt; vanish 2 / 0 / 0 frames → 0; header seam from the catch to rest 0.5 / 27.83 (131 frames > 1 pt) / 0.5 →
     0.5 / 0.5 / 0.5 (0 frames > 1 pt).
   - `.preserve` (`…-preserve-fling-hold-…`): fall beyond the reset 26.66 / 20.0 / 2.0 → 0.67 / 0.67 / 1.33 (forced: the
     reset's own 2-row step 4 frames before the touch, recording jitter; 0.67 and 0.68 in two other runs); over 0 / 11 / 0
     → 0; spinner 12–12.7 / 6–14.7 / 8.7–14 → 19.3–20 / 20 / 20; `--open-gap` gapExcess 0.0 on every lane.
   - `.preserve` + follow (`…-fling-hold-follow-…`): vanish 2 / 2 / 0 → 0; header seam 0.17 / 29.17 (114 frames) / 0.33 →
     0.33 / 0.17 / 0.33; gapExcess 0.33 / 0.17 / 0.33; spinner 20 on every frame (before 11.3–13.3 / 0–17.3 / 8–15.3).
   - DEBUG events (`info`): the content's first drawn offset after the catch −317.33 / −310.00 / −315.33 vs the caught
     −317.4 / −310.1 / −315.3; every pin ends at its first evaluation on 27.0 and forced, at the next update on 17.5 (before
     the 17+ cut: the header's after 2.7 s). Hosted: content.body 0 across a catch and the drag after it, one
     `transformHost.body` per model write (`DrawnCatchTests`).
   - An app inset animation 0.1 s after the catch (`cinset40`, design §8 risk): on 17.5 the pins have ended before it (t121
     vs t130) and the header follows the app's curve as without a catch; before the 17+ cut the pinned header drew it at its
     final value (41 pt in one frame). The steps left at that write are pre-existing on every lane, with or without a catch:
     open item 42.
   Real 15/16 (M1 Mac lane): the pin alone (no `CustomAnimation`). Check `…-hreset4-fdown` S / P / F (fall ≤ 1, spinner 20,
   seam ≤ 1) and the `info` events: whether 15/16 keep the reset's rest after the catch's unanimated write (pins ending after
   their first evaluation, as 17.5 without the cut). If they do, `cinset40` draws the app's animation at its final value while
   a pin holds (17.5 before the cut: the header 41 pt in one frame): a 15–16 difference to fix there.

34. **CLOSED (2026-11-04, M8b-s8 s2): the stall is the hosted test process's; the app draws the content's own animations on
   every frame (no library change).** Was (d75 spike, §2.3): in a hosted rig a `withAnimation(.easeInOut(duration: 0.5))` row
   change (5 → 10) inside a `ZTronScrollView` evaluated the content's `Animatable` probes twice, never again. Cause
   (measured; notes `s2-content-anim-stall`): in the app-less xctest process SwiftUI draws such frames off the main thread,
   and a main-thread pass it then needs comes only from the app's update cycle. There an animated insertion stalls in plain
   SwiftUI too (`uval` 1–2, 27.0 and 17.5), and on 27.0 so does anything under a `geometryGroup()` (plain SwiftUI +
   `geometryGroup()` too): of the 25 suspects bisected only `ContentLayerGroup` / `HeaderLayerGroup` matter, and only there.
   A native `ScrollView` ticks in the rig through `UIScrollView` layout passes. Rig fix: hosted drawn-frame gates host
   through `hostDriven` (`Tests/ZTronScrollViewTests/Support/AppFrameDriver.swift`: a running `TimelineView(.animation)`
   beside the host stands in for the app's per-frame main-thread pass); `ContentAnimationTickTests` (fa9525d) guards the
   content's own animation. Numbers (27.0 / 17.5 / 27.0 forced):
   - Rig, driven (no header, `.compress`, `.slideBehind`; internal and external; rows inserted or grown, both ways):
     `uval` / `uframe` 24–30 evaluations in 0.5 s, the bar drawn on 24–29 frames, largest drawn step 0.06 of the change,
     header-builder `hval` 24–28; S4: the kept rows' bodies 0, `header.builder` 0 for an internal change.
   - App, seam lab `fixed-rest-preserve-rows-rows5-rowsto10` with `-internal` / `-noheader` / `-rgrow` (b8b0b71, b32b40b,
     `scripts/seam/rows.py`): inserted rows fade in and out on 28 / 28 / 28 frames in 0.45 s, largest step 0.059, landing
     445–457 ms after the first frame; grown rows (`rgrow`, 60 → 120 pt) 27 / 28 / 27 frames, step 0.067 / 0.056 / 0.067;
     header seam 0; two recordings with load holes (27.0 external fade-out, 17.5 `-noheader`) re-recorded clean.
   - SwiftUI's own, not a ZTron difference: an INTERNAL change's last level (≤ 1 % of it: 2 opacity levels, 0.67 pt of a
     row) can wait for the next main-thread event (1.8–2.0 s in the lab): a native `ScrollView` on 27.0 at load 5
     (`-internal-hnative`: 2187 / 2458 ms); ZTron on 17.5 only under load 413 (2 runs), on time in every run below load 25
     (ZTron, native, plain).
   No regression: 27.0 `aspect-rest-preserve-width` |seam| 0.333, lateral 0.268, hJ 0.026 (M8b-s5: 0.33 / 0.27 / 0.026),
   `aspect-rest-preserve-rotate` gap 0, overlap 0.077, lateral 0.1; the s1 / s3 / s4 key scenarios read as their handoffs.
   Real 15/16 (M1 Mac lane): `ContentAnimationTickTests` (driven gates ≥ 20; the undriven printout shows whether 15–16's
   `compositingGroup()` stalls the rig as 27.0's `geometryGroup()` does) and seam lab `rows` (`…-rows5-rowsto10`,
   `-internal`, `-noheader`, `-rgrow`, with `-hnative` / `-hplain` references): ≥ 20 frames in 0.5 s, step < 0.5, landing
   ~450 ms, seam 0, and no late last level where native has none (d75 §10 item 7).

35. **A main-thread stall right after a refresh trigger (2026-11-03, M8b-s8 plan item 35 / refresh design §8, measured in s1,
   pre-existing, OPEN, FIX)**: the frame after a `.system` trigger stalls 30–77 ms (95–123 ms in a lane's first scenario after a
   build), on every lane; the arrow → spinner cross-fade (item 41) now starts 1–3 frames after that stalled frame (before, the
   swap landed in it). s1's evidence: the ProgressView creation dominates (`docs/progress/M8b-s8-s1.md` l.76). Next: profile on an
   idle machine (Instruments Time Profiler, 27.0 and 17.5), then pre-create the spinner hidden or move its creation out of the
   trigger's frame; measure with `handover.py` (no frame gap > 25 ms at the trigger). Real 15/16: the same trace on the M1.

41. **The arrow → spinner cross-fade and a begin's look switch were never drawn (2026-11-03, M8b-s8 s1, measured; pre-existing
   for the cross-fade; FIXED; numbered 36 in 170c1d3 / 542f59c and 39 in 8558f70 / d114c6f / 782513b: M9-s1 took 36, main
   37–38, INTEG-s2 39–40)**: before, at every trigger on every lane the arrow was drawn at full intensity on one frame and the
   spinner on the next (the 0.15 s `modeAnimated` cross-fade never drawn), and a `beginRefreshing()` while the pull look was
   drawn (fb4c52e's `RefreshLookSwitch`) landed in one frame (`rbegin50-pd80`: 11 pt on 27.0 / 17.5 / forced). Causes (NSLog and
   test squares, 27.0): (a) a `Group` hands `.animation(_:value:)` to its branch, so the swap ran unanimated → a `ZStack`;
   (b) SwiftUI resolves ancestors' opacity and geometry animations at the leaves, so the inserted spinner, a new leaf, started at
   their end values (a `GeometryEffect` shift also blanked the indicator 1–2 frames after a begin, 16 of 20 runs) → the switch is
   drawn frame by frame (`RefreshLookFade`: an animatable weight, the shift as centre guides, the opacity a factor, identity
   outside a switch); (c) a stack that took the spinner's size drew the fading arrow 0.67–1 pt off → both glyphs in a 24 pt
   square; (d) the arrow the cross-fade removes kept its last geometry relative to the box's layer group, which moves with the
   content: after a `T < L` trigger it went on with the content up to 8 pt off band/2 for 0.15 s → `RefreshGlyphBoundary`
   (782513b), an identity `GeometryEffect` around the glyphs. After (27.0 / 17.5 / forced): the cross-fade spans 5–6 frames,
   starting 1–3 frames after the trigger's stalled frame (item 35; the stall itself unchanged, 30–77 ms); a begin glides in 8–10
   frames, largest step 2.3–3.3 pt (0.21–0.29 of its 11 pt), 0 blank frames in 7 runs. Real 15/16 (M1 Mac lane): SwiftUI
   semantics the forced lane does not emulate; check (a) mixed arrow / spinner frames over 0.15 s at a trigger, (b)
   `rtrig300-rbegin50-pd80`: the glide, no blank frame, (c) `rtrig40` / `rtrig30`: the arrow at band/2 right after the trigger,
   (d) a flexible custom indicator keeps its size through a begin during a retraction.

42. **An app-animated `contentInset` write during a pull or its retraction is drawn in one frame (2026-11-04, M8b-s8 s3,
   measured, pre-existing, OPEN; every lane, with or without a catch)**: `withAnimation(.easeInOut(duration: 0.3)) {
   state.contentInset.top += 40 }` while the content is pulled (seam lab `cinset40`: 0.1 s after the first touch after a
   hold's end). The write reaches the state inside the app's closure but outside a container update, so
   `positionDriver.animationInTurn` is nil (`vp inset … txAnim:false` in every run) and nothing follows the app's curve:
   27.0 / forced, no catch (`…-hend1p5-fdown-cinset40`): the content −37 then +48 pt (−53 / +54 forced) in two frames and the
   header −29 (−39) pt in one; with a catch the header −39 / −40 pt in one frame or the content +37; 17.5, no catch: the
   content −53 pt in one frame to its old rest, the header +14.5 pt; with a catch −67 / +26. A retraction that a catch
   carries (item 32's spinner look) ends at that write: 17.5 the spinner 20 → 0 pt at a drawn band of 50 pt (before D79
   12 → 0 at 44.7), 27.0 / forced its centre 17.3 pt off the content in one frame (RefreshBaseFollow gets no animation).
   Before item 42 is fixed, `cinset40` cannot show a step-free app animation on any lane. Next: carry the app's
   transaction to the inset-only path for direct state writes (the container's `.transaction` hook sees it one update
   later), then re-measure `cinset40` on 3 lanes (the 17+ cut keeps the pins out of it; 15–16 see item 33's check).
43. **A pulled `.keepTextSize` `.fit` header's inner stack is drawn at its final grown rect from the viewport commit during
   an app-animated resize on the 15–16 path (2026-11-07, M8b-s8 s7, measured, OPEN; forced lane on the 27.0 runtime)**: the
   state commits the new viewport in the first frames of the app's animation (hosted trace, 27.0 and 17.5 alike: one
   resize pass, then `isCommittedViewport` true). The committed grown plan (height-fit at the committed `R`, measured on
   the layout box at `W · s_l`) is built from constants. The 27.0 runtime draws them final from that commit, and 17.5
   interpolates them. Its stack also differs from the resize pass's final stack: the resize pass proposes the stack
   `W + g_l·W/(N − m′)` wide, and the commit proposes `W · s_l = W + g_l·W/N` wide.
   - Hosted `aWidthChangeInAHoldIsDrawnWithTheContent` (forced, ksize, narrowing): seam 90.5 pt, lateral 107 pt, step
     1.0 of 90 on 27.0. It passes on 17.5. The 27.0+ case is in `withKnownIssue("open item 43", isIntermittent: true)`.
   - Seam lab y27f `fit-rest-stretch-width-hold-ruler-ksize-forced`: the header and content edges pass (0.50 / 0.35 /
     0.08). Inside the header, a ruler row's white run jumps 309 → 527 px in one frame at the widen's start (rowscan
     y = 248 px, t 15.93 → 16.01). Aspect-image content looks the same either way.
   Next: make the commit lay out what the resize pass targets.
   - Option 1: the resize pass's final stack equals `W · s_l`, so the stack ratio and the box ratio no longer conflict
     when `m′ > 0`.
   - Option 2: at a commit that lands a resize, keep the resize construct, which is exact there because `N′ = N`.
   Then re-measure the hosted test on 27.0 and 17.5 and the lab's ruler rows with rowscan. Real 15.0 / 16.0 behaviour is
   unknown (M1 Mac). 2026-11-09 (M8b-s8 fixer r1): not attempted
   (budget); same family as item 47 (a stack drawn final from the viewport commit on the 27.0 runtime).
44. **`HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence` q0.5 fails (2026-11-08, M8b-s8 s9, OPEN,
   pre-existing)**: `atNew` is empty or off by ≥ 0.5 on both paths, 27.0 and 17.5, in the 24-suite runs at 7f57020 and when
   run alone at f7138c0 (before the lift's state changes). Order / timing dependent; q0 / q1 pass. Next: trace `atNew`
   against the commit frame in isolation and under the suite order. 2026-11-09 (M8b-s8 fixer r1): pre-existing confirmed, it
   fails 2/2 alone at ee0eaed on both OSes and both paths (suites agent); not changed by C-F1…C-F4.
45. **A pinch of fitting content at the top differs between the 15–16 and 17+ paths (2026-11-08, M8b-s8 s9, measured, OPEN,
   pre-existing, no lift)**: seam lab `fixed-rest-preserve-pinch-rows5-{fpinned,ftop,ffollows}-zoomable` on 27.0 (pixel column
   x = 60). On 17+, the zoom overscrolls at the top while the fingers hold: the content top sits 44–49 pt below the header and
   is drawn as openGap. With `fpinned` the gap is the same. Forced (15–16 path): the zoomed content scrolls up under the
   collapsing header (content top 381 → 126) and nothing overscrolls. A 15–16 look difference: FIX (user rule 2026-11-02).
   Next: compare the two paths' pinch anchor and offset clamp during a magnification (`-ZTronSeamInfo 2` events), then make
   one path match the other and re-measure on 3 lanes plus 17.5.
46. **`.headerFollows` + `.stretch` rotation (2026-11-08, M8b-s8 s10, measured, OPEN, FIX)**: seam lab
   `fixed-rest-stretch-rotate-acenter-ffollows-rows5[-ksize][-forced]`, `L` 69–79 pt in portrait, 0 in landscape.
   17.5 `.keepTextMagnified`: the scale loses `L` in one frame at the rotation start (top and content stay), seam 69 pt
   decaying over the rotation, 341 pt lateral on the way back. 27.0 `.keepTextSize`: seam 79 pt, a 0.835 step. 27.0 and
   forced `.keepTextMagnified`: seam ≤ 0.167 but 348 pt lateral at the start of the way back (the header at the portrait
   width while the content is still landscape). 17.5 `.keepTextSize` and forced `.keepTextSize` pass (seam ≤ 0.167,
   lateral ≤ 0.34). Not changed by: E1's resize guard (8cbec47), `L` in the effects' animatable data (f0e6d31).
   Cause (open): the carriers read `L` at the committed viewport in body, while the content and `HeaderLiftHost` draw it
   from the DRAWN viewport per frame (`LiftSpan`, R2). Next: give the chain the span-based lift (evaluate the scale's and
   the placement's `L` where the slot's drawn size is known, as `HeaderLiftHost` does), then re-measure the 6 rotate
   scenarios on 3 lanes and the hold / rows keys.
   2026-11-09 (M8b-s8 fixer r1): not attempted (budget spent on items 47 / 48). Item 47 shares the symptom (a lifted stack
   drawn at its final width from the first frames of a resize) and may share the cause; fix them together.
   2026-11-09 (M8b-s8 fixer r2): item 47 is fixed (a3f190c, the lift memo's stale `.transaction` closure); rotation is NOT
   changed by it: lab at a3f190c, `fixed-rest-stretch-rotate-acenter-ffollows-rows5` 27.0 lateral 348 (2 runs), 17.5 seam
   69.3 / lateral 341 (the memo already skipped viewport-change updates, so the rotation's cause is elsewhere: the span-based
   lift above stays the lead).
47. ~~**A `.stretch` `.headerFollows` header narrows ahead of the content on 16+ (2026-11-09, M8b-s8 fixer r1, S-REV-S8-1, HIGH,
   measured, OPEN, FIX)**~~ **FIXED 2026-11-09 (M8b-s8 fixer r2, a3f190c; R1-RC1-4)**. Cause: `HeaderStretchLiftShift`'s
   lift memo stripped the layout animation with a `.transaction` closure; SwiftUI keeps the closure of the carrier's last
   evaluation and runs it on later transactions that reach the stack, so a lift step in the update before an app-animated
   narrowing (the lab's launch, an unanimated rows change, the reflow's `cs open` update) drew the stack at its final width
   from the first frame (hosted 161 pt; lab 155–159 pt, intermittent on every lane, also 17.5 `-ksize-text` and `rtw`).
   Fix: `.animation(nil, value: memo.jumps)` keyed by the memo's step count, and no step counted while a resize is open or
   in the update that closes it. Bisect (hosted, 17.5): only liftingOff / carriersOff / noMemo passed. Lab at a3f190c:
   width `rows5` / `-ksize` / `-ksize-text` lateral ≤ 0.67 on 27.0 (2 runs), forced and 17.5; `rtw0p15` see the session log.
   Hosted `aStretchingFollowingHeaderNarrowsAfterALiftStep` (old code fails on 17.5 and 27.0) and
   `aStretchingFollowingHeaderNarrowsWithTheContent` (known issue removed). 15/16 check: in an app-animated width change of
   a pulled-to-rest `.stretch` `.headerFollows` header, the header's sides stay on the content's from the first frame.
   Original entry: seam lab `fixed-rest-stretch-width-acenter-ffollows-rows5[-ksize]` 27.0 preferred: 159.3 pt lateral
   (the `-ksize-text` row passes, 0.67). Hosted `HeaderFittingContentTests.aStretchingFollowingHeaderNarrowsWithTheContent`
   (preferred, both `stretchContent:` cases, 27.0 and 17.5 hosted; the 17.5 lab passes): lateral 160.7 / 101 pt on the NARROW
   leg only (widening passes: the slot's animated clip hides a header at its final width). The `.topAligned` control
   (`aStretchingTopAlignedHeaderNarrowsWithTheContent`) passes. The test is in `withKnownIssue("open item 47")`.
   Measured facts: the stack's layer (and its clip's) is at the final width from frame 2 while the slot's clip is still at the
   old one; `L` stays 119.000 through the change (carrier events); `HeaderSlotLayout`'s placement (bounds, y, proposal, layout
   stretch, stretch, translation) is bit-identical between the animated pass and the unanimated `vp size` / `cs open` commit;
   E1 (`jumped`) never fires. Refuted (no change): a bounds-only clip path, a layout side clip (HeaderSideClip), a normalized
   clip input, ulp-stable resize targets (`ulpStable`), a 1e-6 lift memo in `HeaderStretchLiftShift`. Next: find which
   render-time piece that exists only with `L > 0` (the scale effect with `s != 1`, the y −L placement under `HeaderLiftHost`,
   the carriers' re-evaluation at the commit) gives the stack unanimated geometry on 27.0: bisect by forcing each to its
   `L = 0` value in the hosted test, then make that piece bit-stable across the commit or move it to a per-frame effect.
   15/16 check: the forced lane passes; on real 15/16 watch the header's sides against the content's in an app-animated width
   change.
48. **17.5: the system keyboard over centred fitting content steps it 17 pt the wrong way (2026-11-09, M8b-s8 fixer r1,
   S-REV-S8-2, measured, OPEN, FIX)**: seam lab `fixed-rest-preserve-width-acenter-ffollows-rows5-kbreal-info` 17.5: header
   bottom and content top move +17 pt (down) at the keyboard's first frames and hold 5 frames (the seam stays closed). Events
   (one turn, both `txAnim:true`, applyViewport's inset-only branch): bottom inset 34 -> 370 (17.5 counts the home indicator
   twice), then 370 -> 336; +17 = the transient's 34 pt / 2. The drawn values match the second write drawn without its
   animation (`336 − 336·(1 − p)`) while the first runs on the keyboard's curve. Not fixed: no fix candidate could be measured
   (the machine-wide UI lock was held by another session). Next: log both writes' transactions on 17.5; candidates: write a
   turn's second inset-only write with the first write's animation, or coalesce same-turn inset-only writes. Re-measure
   kbreal-info on 17.5 and kbreal on 27.0 / forced. 15/16 check: keyboard over centred fitting content moves it only up.

49. **A rows animation at the content's bottom drops its remainder in one frame when an app-animated resize opens mid-flight
   (2026-11-09, M8b-s8 recheck 2 / RC2-1, HIGH, measured, pre-existing at fa4278b, OPEN, FIX)**: R1-RC1-1 fixed this for centred
   content only. Seam lab `fixed-bottom-preserve-rows-rows10-rowsto5-acenter-<fitting>-rtw0p15` (content at its bottom, rows 10 → 5
   animated, app width change 0.15 s in): content and header step together, 27.0 120.8 pt in one frame (0.85 of the 142 pt change,
   `ftop` = default) / 0.55 (`ffollows`); forced 115.3 pt (0.81); 17.5 137.3 pt (0.85 / 0.60). Control without the width change:
   0.057 on all lanes. Hosted scratch (`s8/recheck2/ScratchRC2Tests.swift`, RC2b 'later'): 52–57 pt at the resize open, 0.89–0.92
   `.topAligned`, 0.28–0.32 pinned / follows, both OSes and paths. Suspect: the clamp part of the shrink (the keep / clamp offset,
   `State/ZTronScrollState.swift` ~1087) is rewritten unanimated by the resize open, as the pad was before 5a10e38. Next: carry
   the clamp's remainder the way `shapeBase` carries the pad; hosted test from the scratch file. Real 15/16: a narrowing that
   starts during a shrink at the bottom keeps content and header on the shrink's curve.

50. **A `.preserve` header is drawn at its final narrowed width from the first frame of an app width animation that opens
   during a rows animation at the bottom (2026-11-09, recheck 2 / RC2-2, HIGH, measured, pre-existing at fa4278b, OPEN, FIX;
   item 47's symptom without `.stretch`)**: same scenarios as item 49: lateral 157.6 pt over 61 frames on 27.0 (header right edge
   42 pt, content's 199.6 pt; montage `s8/recheck2/img/b-mont.png`), forced 158.5 pt over 62 frames, 17.5 0.18–0.33. fa4278b:
   157.6 (`ftop`) / 159.3 (`ffollows`). The same width change from rest passes (0.31 / 0.28 / 0.17). Suspect: a lift / alignment
   step in the update before the resize commit strips the frame chain's animation (item 47's family, `HeaderFrameModifier.swift`
   ~118). Fix with 49. Real 15/16: the header's sides stay on the content's through that width change.

51. **A rows animation that starts while an app-animated resize is open loses its curve (2026-11-09, recheck 2 / RC2-3, HIGH,
   measured hosted only, pre-existing at fa4278b, OPEN, FIX; the reverse order of R1-RC1-1)**: `setContentSize`'s
   `isResizeOpen` branch (`State/ZTronScrollState.swift` ~523) adopts the animated content-size change without its animation
   (now into `shapeBase`). Hosted `scratchRC2WidthThenRows` (width 0.6 s, rows 5 → 10 0.5 s from 0.3 s in): 60.7–67.8 pt in one
   frame (0.51–0.57), back leg 29.7–45.5 pt (0.25–0.38; `.keepTextSize` 0.94 at fa4278b); from 0.15 s in: 0.10–0.16. 27.0 and
   17.5, both paths, `.preserve` and both `.stretch` cases, pinned and follows. No lab knob yet (add width-then-rows). Real 15/16:
   rows inserted during an app width animation move centred content on the rows' curve.

52. **Rows 10 → 5 at the bottom and an app width change in ONE `withAnimation`: the header jumps 59–62 pt at the end
   (2026-11-09, recheck 2 / RC2-4, HIGH, measured hosted only, pre-existing at fa4278b, OPEN, FIX)**: hosted RC2b 'same' (offset
   240, `box.narrow = true` in the same 0.5 s animation): the header bottom moves in 1 frame (62.0 pt at 560 ms), the seam grows
   2.6 → 62.0 pt from 80 ms on (`.topAligned`, `.headerFollows`), the `.topAligned` content moves only 10 frames (ends at 210 ms);
   17.5 59 pt, both paths; without the width change seam 0.15. Suspect: `ZTronScrollState.swift` ~1108 (the shrink's clamp and
   the resize's commit in one turn). Also: rows at the bottom then a width change 0.15 s later in the same turn (RC2b
   'sameLater', hosted rig only) went from a −5.1 pt reversal + 50 ms hold (fa4278b) to +56.9 pt (0.315) + 50 ms hold (5a10e38's
   `shapeAnimated`); re-check it with 49–52's fix. Real 15/16: in a combined shrink + width animation the header rides the
   content's top on every frame.

53. **`HeaderFittingContentTests.aResizeOpenedDuringARowsAnimationKeepsItsCurve` is red on 27.0 (2026-11-09, recheck 2 /
   RC2-5, LOW, test harness, OPEN)**: 5 / 5 runs on this host (load 5–150), 3–9 issues per run (largest step 0.17–0.76 against
   0.15) with 30–240 ms gaps between samples; 17.5 2 / 2 green. The same scenarios in recheck 1's scratch test pass when run after
   it and show the same stalls (0.359 with no resize) when run first: a first-in-process hitch, not a product step. Next: a
   warm-up animation before the measured legs, or a stall-tolerant measure (skip legs whose sample gap > 25 ms, as the lab does).

54. **`RefreshRetractTests.aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent` is order-dependent (2026-11-09, M8b-s8
   fixer r1, pre-existing, OPEN)**: fails in a 4-test set at ee0eaed and at HEAD, passes alone at ee0eaed, 16e484f and HEAD;
   the full 27.0 suite (load 100–330) and the 17.5 suite fail it, alone it passes 2 / 2. Next: find the shared state it reads
   (global counters, the D79 drawn-motion window of a previous test's state) and isolate it.
55. **PA1: the D31 anchor adds a zero-size accessibility element (2026-11-07, D76 gap-A 1, pre-existing, OPEN, FIX)**:
   with `-ZTronForceUIKitObserver` the XCUI tree lists an extra `Other {0,62,0,0}` (27.0) / `{0,59,0,0}` (17.5); a native
   header lists none. An empty accessibility representation on the anchor removes it (0 lines, 27.0 p, 17.5). Evidence:
   side-session notes `m8b-s8-resume/d76-magnified.md` §12.11.
56. **PA2: the header background's accessibility idiom leaves an unlabelled element (2026-11-07, D76 gap-A 2, pre-existing,
   OPEN, FIX)**: `Other {0,-11,402,313}` / `{0,-9.3,393,308.3}` with the ambient background (27.0 / 17.5); a native header
   with a plain background lists none. An empty representation removes it. Evidence: §12.11.
57. **PA3: the header's `.contain` accessibility container spans the viewport at rest (2026-11-07, D76 gap-A 3,
   pre-existing, OPEN, FIX)**: `{0,62,402,778}` / `{0,59,393,759}` vs a native `.contain` header `{0,62,402,240}` /
   `{0,59,393,240}` (27.0 p, 17.5). VoiceOver impact unmeasured. Evidence: §12.11.
58. **PA4: a hidden header's controls stay in the XCUI tree, hittable, and taps do nothing (2026-11-07, D76 gap-A 4,
   pre-existing, OPEN, FIX)**: hittable = true at unclipped frames y 124–128 (27.0) / 67–72 (17.5); a native header scrolled
   past is hittable = false at its real frame, a native zero-height clipped header is absent. Evidence: §12.11.
59. **PA5: `snapHeader(to:)` collapsed before the first layout leaves the banner partly shown (2026-11-07, D76 gap-A,
   pre-existing, OS-dependent, OPEN, FIX)**: the banner stays 52 pt (27.0, 2/2 launches) / 90.7 pt (17.5) tall and its
   controls act; 18.6 hides it fully; a native scroll view started past the header shows 0 pt; the API doc promises the
   first layout. Evidence: §12.11.
60. **C2: the first frame of a pull or an app-animated scroll is expensive with the D76 engine off (2026-11-07, D76 gap-C 2,
   pre-existing, Release too, OPEN, FIX)**: first pulled frame busy 27.0 p 9.8–29.0 ms vs native `.scaleEffect` 0.2–4.5;
   17.5 3.0–8.0 vs 0.9–1.9. Round 4: both `.disabled` isEnabled flips (ContentInteractionGate, HeaderInteractionGate) fire in
   the start frame; round 5 (d76-cost5) narrows `.disabled` to isDragging (§16.11 point 1, accepted as a fix). Evidence:
   §12.11, §15, §16, d76-cost5 `cost5-C.md`. 2026-11-10 (M8b-cost-fold): cost4-T, the D11 narrowing and cost5-A are folded;
   C2 passes on 27.0 p D/R and 17.5 D/R only WITH cost5-C's HT6, which is NOT folded (its ScrollTo row is red), and fails
   27.0 f at n (HT6V r0 4.9 ms vs NT 4.78). The warm-up now runs in leaves of its own (F1 fix, 7a89524), not re-measured.
   Next: round 6 (`docs/progress/M8b-cost-fold.md`). 2026-11-17 (fold-ht6): HT6 folded alone (454fe34, 90f87bf; ProofUITests'
   withAnimation row counts the drawn feed, 080916a = 2bb3b91), without D100. Round-6 verify (d76-magnified §18, A9 (b′),
   F = d41c843 = HT6 + D100, engine off, vs NT, two batches per lane): 27.0 p D PASSES both batches. 27.0 f D still FAILS at
   n (both batches; L, M in B1, f, M in B2): F's r0 is 3.8–5.3 ms against the tip's 5.7–6.4 in the same batch, so the fail
   is narrowed and pre-existing. The single-run p95 FAILS on 17.5 D (M), 17.5 R (f, L) and 27.0 p R (n, M), one run each,
   medians below NT. Pulled frames PASS on every lane. Pooled p95 (proposed, §18.7 item 4, not adopted): every lane but
   27.0 f D would pass. The criteria proposals (§18.7) and the rule-text deltas (§18.6) wait for the user
   (`docs/progress/M8b-cost6-ht6.md`).
   2026-12-09 (D109): the engine track stays E (main-thread engine); the async-renderer alternative is dropped, documented for a
   reopening (d76-magnified §19.8 / §19.9, `docs/design/spikes/`). E and its base (`claude/d76-engine-s9` = c842d8b, item 97)
   fold after 18.5 step 5 (start row, fast p95, 27.0 f, 17.5, Release, A5 on 17.5) and item 105.
61. **V7: the engine-off path costs 1.0–1.5 ms per pulled frame, unchanged in Release (2026-11-08, d76-cost2, OPEN, FIX)**:
   17.5 P25 off 1.09–1.43 ms, 27.0 p 1.08–1.45 (SwiftUI graph of the header chrome); V7-S / V7-G cut 0.03–0.10. The user's
   bar: total per-frame cost ≤ native. Evidence: §13, `d76-cost2/cost2-F.md`, `d76-cost3/cost3-O.md`.
62. **The scaling header's appear costs 1.6–2.0× native (2026-11-09, d76-cost4, OPEN, FIX)**: measured on 27.0 and 17.5 in
   round 4; round 5's cost5-A spike targets it. Evidence: §16, `d76-cost5/cost5-A.md`. 2026-11-10 (M8b-cost-fold):
   cost5-A's cuts are folded (0d796b1) and the appear still FAILS vs native on every lane measured (27.0 p D cold zt 66.3 vs
   31.1 ms, cold zth 68.6 vs 32.2; 17.5 D cold zt 36.9 vs 34.8, zth 57.1 vs 39.0; 27.0 f unmeasured): the gap is first-use
   instantiation of the container's distinct types, and closing it needs them cut by about 3-4x (a restructuring, not a cut).
63. **Unclassed, re-check: C6 and B1 (2026-11-07, D76 gap-V / gap-B, OPEN)**: C6 = 17.5 `header.builder` runs twice at
   launch in 4 of 32 launches, engine on and off (0 of 48 on 27.0); next: a native `ScrollView` with the same header
   counting its body runs over 32 launches. B1 = D69's bitmap at s 1.08 differed between launches once, not reproduced
   (0 px in 9 launches). Evidence: §12.11.
64. **An app's appear-time animated `scroll(to:)` under a scaling header is dropped (2026-11-10, M8b-cost-fold, pre-existing,
   OPEN, FIX)**: `.onAppear { withAnimation(.linear(duration: 1.2)) { s.scroll(to: (0, 600)) } }` on a
   `.withScalingHeader(size: .fixed(min: 64, max: 240))` view: the drawn content stays at rest (content top 302 at every
   frame), phase idle at 0.6 s, both paths, 27.0, on the tip 4e47af8, 0d796b1 and 1f11bfb. Without a header the same idiom
   animates (FirstUseWarmTests). Native: a ScrollView's appear-time scrollTo runs. Next: trace the target through the
   header's first resolution (likely re-based to the start edge). Evidence: side-session `d76-fold/` f1-tip / f1-head / f1b.
   **Status 2026-12-09 (d100-first-use): FIXED by 07b9775 (header-first-use), reviewed adversarially in d100-first-use (items 88-90):
   newer commands win (48 rows), a first layout that comes late (items 89, 90) fixed; full hosted 27.0 and 17.5 green on the rows.**
65. **Order-dependent header rows in full and partial runs (2026-11-10, M8b-cost-fold, OPEN)**:
   `HeaderStretchScaleTests.aStretchHoldKeepsTheScaleAcrossAnAnimatedWidthChange` `.keepTextSize` red in 2-suite runs on
   27.0 (0d796b1 both paths, 7a89524 preferred; seam 90 pt, lateral 80 pt) and green alone on the tip, 0ce0213, 6dfc6f4 and in
   both full runs at 1f11bfb; `HeaderStretchContentTests.aSwitchDuringAFingerPullKeepsTheSeam` p (4 unsynced vs 3) and
   `HeaderFittingContentTests.aStretchingHeaderFollowsRowChangesAcrossTheKink` p `.keepTextSize` (19 moving frames vs 20) red
   in the 17.5 full run, 41/41 alone on 1f11bfb and on 0d796b1. Next: find the shared state, as item 54.
   **Status 2026-12-09 (d100-first-use, item 92): the order-dependent header rows are green in the full hosted runs on 27.0 and
   17.5 at 4985b95 (theDefaultIsD69BitForBit, aFollowingHeaderGrowsAndShrinksWithItsContent, the pinned rows, the stalled-sampler twin):
   no library first-use cause left; f2dea10's frame counting is kept and tightened (item 87).**
   2026-11-17 (integ-close, 87e528e): `HeaderFittingContentTests.aPinnedHeadersContentGrowsAndShrinksOnTheChangesCurve`
   p `.internal` shrink red in the 17.5 full run (17 moving frames vs 21, max step 0.259 vs 0.25), 28 / 28 alone.
(Item 66 is on `claude/uikitpan-u3-u5-dcb75f`, not on this branch: a vertical drag that starts on a control, UIKITPAN-s5.)
67. **A `.uikit` refresh hold at rest steps an `.openGap` header by `a · hold` in one frame (2026-11-17, integ-close, d100-review
   R12 remainder, pre-existing D75, FIXED in d100-seams, item 81)**: under `.headerFollows` with `pull: .openGap` a `beginRefreshing()` /
   `endRefreshing()` (`.uikit` reset) at rest moves the header's rest by `a · hold` (30 pt for a 60 pt hold): the content
   no longer steps since R12 (d9710ed: the offset takes the padding's change in the bounds' write, then the clock animates
   what is out of range), but the header's held rest at `L` is not driven by the clock, so the header steps 30 pt in one
   frame while the content moves on the curve. `.followContent` is clean (max step 2.0 pt = 0.067). Evidence: hosted
   `controlAUIKitHoldResetAtRestKeepsTheFollowingSeam` `.openGap` (printed, not asserted). Next: drive the header's rest
   lift with the hold's clock (or the content's drawn offset) during the reset.
68. **`.bounce` over content that fits is not a UIKit large title (2026-11-17, integ-close, G0 / d100-review R11, USER)**:
   a large title tracks its 52 pt collapse range 1:1, rubber-bands only past it and always rests expanded (27.0: bar 106 →
   54; 17.5: 96 → 44; a 300 pt held drag travels 170 pt); `.bounce` compresses the header by the rubber-banded distance
   (240 → 112.9, T7), `.collapse` rests at the nearer end. The docs say so (d5c7658). Decide: a third `fittingScroll:`
   option that matches the large title (1:1 through the band, the rubber band past it, always back to expanded), per the
   "contested behaviour becomes an API option" rule. Evidence: d100-ui2 G0 (side-session `m8b-s8-resume/d100/`).
   **Cost verdict (user, 2026-12-12): WAITS for d100-cost78's re-baseline and the verify, against the tip; d100-expanded94 adds no per-frame work (one nil-returning check per lift).**
   **BUILT as D108 (2026-12-10, d100-rest-expanded, `claude/d100-rest-expanded`, handoff `docs/progress/M8b-rest-expanded.md`)**:
   `.collapse(rest: .expanded)`; `.bounce` stays the default. G0b measured the large title by content length (27.0 and 17.5,
   `ShortCollapseUITests.testG0bUIKitLargeTitleByLength`): fits, 20 / 45 pt over, long; fits always rests expanded (the five
   gestures settle 0.565-0.657 s), 20 / 45 pt over snaps to the nearer end (slow 20 pt lift expanded, slow 40 pt and every
   flick collapsed, offset past the content's end), long content scrolls on and is not snapped by the library. Mechanism: a
   plain flag `ZTronScrollState.fingerHolds` (set at a sequence's first event, cleared at the lift; no storage write), and
   `motionReach`: while nothing holds the content and the content fits, the solver geometry drops the travel (the picture,
   the reported range and the indicator keep it); `liftingFinger` re-reads the bounds at the lift, so the release is a
   bounce from where the finger left, velocity-aware; `.expanded` over 0 < N < E is `.nearestEnd`; a switch to `.collapse(…)`
   away from rest keeps `.bounce`'s picture (`keepsBounce`, which also fixes `.bounce → .collapse` away from rest: a 57 pt
   header step under `.headerFollows`); a resize that stops the spring-back resumes it (`latchedSwitchTarget`). Evidence: the
   handoff.
69. **`.bounce` per-frame cost at D100 vs 0d796b1 is not measured (2026-11-17, integ-close, d100-review R9, OPEN)**: D100
   adds O(1) work to the default path (`HeaderMath.reach` in the overshoot and the indicator layout, the reach check in
   `AxisGeometry.bounds`, an `AxisReach?` per geometry, the cold backdrop leaf); T16 compared `.collapse` with `.bounce` on the
   D100 library only (equal). No code cut found without a number. Next: in the round-6 verify (cost lock, ABAB, load < 30)
   one batch `.bounce` at the integrated tree vs 0d796b1 (pull, release, long content), 27.0 p / f and 17.5.
78. **D100 default path vs the tip: a small residual (2026-12-09, d100-cost69, OPEN, measured)**: item 69's size (+10 % p95 f, +0.5 ms
   first frame) is not reproduced. 27.0 p Debug, 68 pairs, 4 batches: frame median -1 % n / +1 % f, p95 +3 % n / +2 % f, start row
   +0.15 ms at n (p .010); forced 34 pairs n p95 +9 % (p .012); 17.5 and 27.0 Release: nothing significant. Scratch cuts (old backdrop,
   cheap latch check, reach nil, old consumesLift) do not separate from D at 17 pairs. Evidence: `docs/progress/M8b-d100-cost69.md`.
78a. **Item 78 attribution (2026-12-12, d100-cost78, OPEN, no cut)**: 59fe225 vs tip, 35 pairs pooled per lane (27.0 preferred and forced, long and short content): nothing significant except forced n start row +0.17 ms (p .045); item 69's forced p95 and preferred start row not reproduced. Counters D==T; thread-CPU track() difference of tens of us not separable (candidate cut storage.holdsLiftLatch not applied). Library unchanged; the verify reports the row, the user decides. Item 68 cost: no row significant (f short p95 +4 %, p .088). Tables: side notes R/d100/cost78.md; handoff docs/progress/M8b-d100-cost78.md. Not run: 17.5, Release, no-header config, suites, item 80. Checks (2026-12-13): pooled over the four n lanes, the start row is D > T in 83/139 pairs (one-sided p .0135; +0.10 to +0.37 ms, 3-9 %), so item 78 is a small residual at the start frame with its cause unattributed, not "not reproduced" (d100-cost78-check F1, d100-integ7-check F2). The track() CPU delta does not reproduce (0-3 us over 6 interleaved rounds), so the holdsLiftLatch candidate is unsupported (d100-cost78-check F2).
79. **integ-7 as a whole not tested (2026-12-09, d100-cost69, OPEN)**: hosted 27.0 / 17.5, ShortCollapseUITests 27.0 / forced and S4 / A2 vs
   the tip were not run (disk below 8 GB).
80. **Micro bench T side (2026-12-09, d100-cost69, OPEN, minor)**: D only (chromeSample 895 ns, makeZoomGeometry+bounds 849 ns).
81. **Item 67 FIXED (2026-12-09, d100-seams); the cancel edge FIXED in d100-seams2 (item 119)**: reproduced on 27.0 and 17.5, both paths (`SeamProbeTests.aUIKitHoldAtRestStepsNoHeader`,
   `.openGap` begin and end: the header's bottom 421 → 391 and 391 → 421 in one display frame, the content on the clock's curve,
   2.0 pt a frame). Cause: the lift `L = slack · a` is a function of the insets (the hold narrows the slack by `hold`), which the
   metrics write changes at once; the content's offset takes the padding's change in the same write and the clock then animates
   it (R12), but the header's rest lift has no offset term. Fix: `ZTronScrollState.liftTransition` (from `L_old − L_new`, the
   kept offset and the clock motion's end, set by `RefreshCoordinator.openHold` / `closeHold` `.uikit` right after the offset
   command, cleared when the motion settles or is cancelled) and `HeaderLiftBase.residual` (the host adds `from · (y − end) /
   (start − end)` per frame, the top indicator's host too: it stays at the lifted header's edge). After: max step 2.0-2.5 pt a
   frame, seam steps ≤ 6 pt, both paths, 27.0 and 17.5. `HeaderFittingContentTests.aHoldInFollowsKeepsTheIndicatorAtTheLiftedHeader`
   counts the indicator "over the content" only once the gap fits it (the gap now opens on the curve; the one-frame step opened 30 pt
   at the first frame). Open edge: a finger or command that cancels the motion half way drops the residual (≤ 30 pt step, not
   probed).
82. **Item 71 FIXED on 17.x (2026-12-09, d100-seams)**: 27.0 never reproduced (SwiftUI cancels the residual at the write); 17.5, both
   paths, after a resize that stops an animated `scroll(to:)` (`SeamProbeTests.theBackdropTailFollowsTheContentThroughAPin`, `.resize`):
   the tail drawn 104 pt (`.topAligned`) / 209 pt (`.headerFollows`) below the header and the content for 26-27 frames while the
   content stayed pinned. Cause as named: `HeaderBackdropTail` animated the offset without the catch pin. Fix:
   `CatchPin.Key.backdropTail`, `HeaderBackdropTail.pinned(_:)` (the offset and zoom half, the leaf passes `state.catchPinRef`).
   The catch and stop rows on 17.5 moved the content too (item 85); all 12 rows (2 paths x 2 fittings x 3 stops) green on 27.0
   and 17.5 after.
83. **Item 72: the clamp FIXED, three remainders: (b) FIXED in d100-seams2, (a) and (c) BLOCKERS (item 116)**: reproduced as an option change in the transaction
   of an animated resize (`withAnimation { width.narrow = true; option.fittingScroll = .bounce }` over collapsed short content, 17.5
   both paths): the content took the whole 356 pt in one frame (`HeaderResize.lerp` returned `b`'s nil reach at t = 0, so the drawn
   clamp dropped to the range's end). Fix: a reach that ends (`b == nil`) shrinks along the curve (`length`, `freeShare` · (1 − t)
   at `a`'s origin). After: the content follows the resize's curve (max step 0.036 of the change, 27.0 and 17.5, both paths).
   Not reproduced: an option change or a header install mid-resize (the commit's snapshots are not rebuilt by it). Remainders:
   (a) the header's own first frame in that case still takes 179 pt (126 → 305; `withKnownIssue` in the probe), a second
   mechanism in the header's live input while a resize is open; (b) forced path only: an UNANIMATED `.collapse → .bounce` change
   after the resize began leaves the header collapsed (content 122.8 → 123.0) where the preferred path opens it (→ 479.5):
   `collapseToBounce` and `retarget` rows, printed; (c) an animated header install (`withAnimation { headerOn = true }`) moves the
   content in one frame, with or without a resize (`installControl`: 120 pt, `install`: 235 pt; the app's inset appears at once).
   **Build (2026-12-12, d100-resize83-build, 71986ac)**: (a) FIXED by deferral (item 123: needs the user's D114 ruling); (c) in a resize: end state, seam and the 235 pt step FIXED, the install's own one-frame step (120 pt, 1.0) stays a BLOCKER (item 122, two attempts). See items 122-125.
84. **Item 73 FIXED for callbacks a tick delivers (2026-12-09, d100-seams); the outside-a-tick case FIXED in d100-seams2 (item 117)**: reproduced on 17.5 forced, `scrollViewDidScroll`
   starting `setContentOffset(_:animated: true)` (`SeamProbeTests.aCommandMadeInsideATickDrawsNoEnd`, `.scrolled`: first drawn
   frames 59.5, 700.0, 73.7: the end for one frame); `scrollViewDidEndScrollingAnimation` did not reproduce, 27.0 neither.
   Fix: the motion started while `step(to:)` delivers is sampled at once (`deliveringTick`). Open: a call OUTSIDE a tick can draw
   the end for a frame when a frame renders between the call and the first tick (27.0 preferred control, once, at load ~100:
   157 → 700 → 145); `TargetPresentationTests.clockStepWritesBoth` and `ScrollToTests.uikitAnimationRunsOnTheClock` pin
   `targetOffset == end` at the call (a first sample there broke both), so the fix would be in the hosts (draw the presentation
   while a clock motion runs), not in the state.
85. **Item 74 FIXED (2026-12-09, d100-seams); the ambient `scroll(to:)` FIXED in d100-seams2 (item 118)**: 17.5, both paths: `stopScrollingAndZooming()`,
   `setContentOffset(_:animated: false)` and `(…animated: true)` interrupting an animated `scroll(to:)` drew the animation's start
   (488.7 against a stop at 103.8, 385 pt for 0.5 s, then back); 27.0 cancels at the write and was clean. Fix: `cancelMotion()` pins
   the effects when it stops a transaction motion (`pinDrawnResidual()`, as the catch and the resize; `beginTransactionMotion` does
   not). After: no drawn frame away from the stop on 27.0 and 17.5. OPEN: an UNANIMATED ambient `scroll(to:)` (no `withAnimation`)
   interrupting an animated one is drawn 365 pt away for 0.5 s on 27.0 AND 17.5, both paths (`withKnownIssue` in
   `anUnanimatedStopKeepsNoResidual`, `.scrollTo`): SwiftUI composes an unanimated write inside a running animation additively, and
   the call cannot tell it from an animated one (no public access to the caller's transaction; a speculative pin would draw an
   animated one at its end). The explicit routes are clean (`scrollTo(id:animation:)`, `setContentOffset`).
86. **Item 75 FIXED (2026-12-09, d100-seams); never skips since d100-seams2 (item 119)**: `HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire` now reads the library's
   `pan.catch` counter (the demo's header screens list it) and the button's count after each attempt: caught (1 catch, no tap) is the
   assertion; fired at rest (no catch, 1 tap) means the touch landed after the bounce and is retried (6 attempts, then `XCTSkip`);
   a catch with a tap, or neither, fails. Proof (27.0 and 17.5, private devices, other sessions' host load 65-100): 5 iterations
   each, 5 / 5 pass (27.0: 4-5 attempts in iterations 1-2, one in the rest; 17.5: one retry in all); at host load 130-480 (24
   `yes` burners on top) the row skips after 6 attempts (every touch landed after the bounce: 1 tap, `pan.catch` 0), never a
   failure; in the full `HeaderUITests` class on 27.0 / 17.5 / forced it passed. The first form of the demo change (a sixth counter
   row) wrapped the counters row in portrait and moved the scroll view by 13 pt: `ShortCollapseUITests.testT10RotationWhileCollapsed`
   red on 27.0 preferred and forced, green on the base and, as an overlay element, here (4eed812).
87. **f2dea10's `motion` excused a choppy drawing (2026-12-09, d100-first-use, FIXED)**: frames the sampler saw standing still counted
   (3 at most) for the step that ends them whatever the sampler saw, so a drawing that updated every 3rd or 4th frame (15-20 Hz)
   passed `movesIn500 >= 20` and the per-frame bound (synthetic: 16 steps x 3 frames). Now a standstill is excused when the sampler
   itself was starved in between (an interval of 2+ frames: host load) or when it is occasional (at most max(2, moves / 5)
   steps); otherwise the step counts 1 frame (`HeaderFittingContentTests.motion`, `Motion.standstillSteps`). Rows:
   `aSampledCleanCurvePassesTheRowsCriteria`, `aStarvedSamplerIsExcusedItsStalls`, `aChoppyDrawingTheSamplerSawIsNotExcused` (3, 4).
   The 2 stalled-sampler twins and every HeaderFittingContentTests row stay green (27.0 and 17.5 full runs).
88. **07b9775 review: a newer appear-time command (2026-12-09, d100-first-use, no library change)**: `FirstUseWarmTests.aNewerAppearTimeCommandWins`
   (header on / off x both paths x 12 ordered pairs of `scroll(to:)` animated / plain and `setContentOffset` animated / plain): the
   newer wins, an unanimated one is drawn at its target from the first frame, an animated one starts at the resting top and
   never draws the older target. 48 / 48 on 27.0 and 17.5 (full runs). One open edge, not changed: an unrelated animated transaction in
   the same `onAppear` as an unanimated `scroll(to:)` reaches the container's hook first and is taken for its animation
   (`noteAnimatedTransaction` cannot tell them apart).
89. **An animated appear-time command and a first layout that comes late (2026-12-09, d100-first-use, FIXED)**: the frame clock ticks
   (or the stall guard hands it a stalled feed) before the first layout, so `setContentOffset(_:animated: true)` was 80 % of its way
   when the layout came 0.45 s late (27.0 and 17.5: first drawn frame at -571 of -650, nothing animated). `resumeFirstLayoutMotion`
   now starts every animated command from the offset it was made at (`preLayoutOrigin`, the start edge re-based by the layout),
   not from the presentation. `FirstUseWarmTests.aCommandSurvivesAFirstLayoutThatComesLate` (the container gets no height for
   0.45 s: `Gate`).
90. **A first report with no height recorded a header's inset without re-basing the start edge (2026-12-09, d100-first-use, FIXED)**:
   `applyViewport`'s zero-size branch recorded the insets (the header's 240 pt) and left the presentation at 0: the content drew
   under the header at the layout (top 0 instead of 302, both paths, 27.0), not re-based by the layout either (the old geometry
   already had the inset). Sheets report 72 x 0 first on 17.5. The branch now keeps the start edge (`firstLayoutTarget`) and the
   held command's origin. `FirstUseWarmTests.aLateFirstLayoutDrawsTheContentAtTheStartEdge`.
91. **Item 70 not reproduced (2026-12-09, d100-first-use, OPEN: no fix, no guard)**: see item 70's status. If it returns in a full
   run, the row prints the first frames (`D100 control ...`); next step then is a per-frame probe of the header chain against
   `TransformHost` on the first drag of a fresh process.
92. **Item 65 closed (2026-12-09, d100-first-use)**: see item 65's status.
93. **A slow, short release over content that fits settles in 0.41 s, UIKit's large title in 0.13-0.18 s (2026-12-10, d100-rest-expanded, OPEN)**:
   G0b / `testExpandedMatchesTheLargeTitleOverContentThatFits` (27.0): lifts at about 36 pt/s after a 20 / 40 pt collapse: UIKit's
   title returns in 0.133 / 0.183 s (exponential, about 23 / s), `.expanded` 0.412 / 0.443 s (the library's bounce, 10.9 / s). A
   plain `UITableView` without the large title (`-ZTronG0Large 0`) settles the same lifts in 0.365 / 0.416 s, so the bounce is
   native-calibrated and the quick return is the title's own snap animation. Lifts with a velocity match within 0.03 s. Next:
   a faster spring for an `.expanded` release whose velocity is under UIKit's 250 pt/s gate (a measured ω, the release's
   per-frame curve in `R/d100/rex-e27b.full.log`), judged by the same UI row.
94. **Long content: UIKit snaps the large title at a slow lift, `.expanded` is inert there (2026-12-10, d100-rest-expanded, OPEN, decision)**:
   G0b long rows: a slow 20 pt lift returns expanded, 40 pt collapsed (settle 0.15-0.33 s); the library rests where it is
   released (as `.bounce`). The match is the header's `snap:` (`.immediately(at: [0, 1])`), not built into `.expanded`; recommend
   documenting the pairing or making `.expanded` imply the two-end snap over long content. User's choice.
   **RULED (user, 2026-12-12): (B) `.expanded` snaps, D113. BUILT (2026-12-12, d100-expanded94, `claude/d100-expanded94`, handoff
   `docs/progress/M8b-d100-expanded94.md`)**: `HeaderSnapBehavior` also applies for `fittingScroll: .collapse(rest: .expanded)` with
   `snap: .disabled` over content whose own range is at least the travel; positions `[0, 1]` on the projected rest, as `.immediately`.
   G0c (UIKit's large title over 40 rows, 27.0 and 17.5, with and without a `UIRefreshControl`) differed from the ruling's wording in one
   place and the code follows UIKit: the title has a release gate (a lift under about 250 pt/s starts no deceleration: 177 pt/s returns
   expanded, 284 pt/s scrolls on, a 244 pt/s lift at 50 pt snaps collapsed), so a gated slow lift inside the band is judged where the
   finger left and settles from rest (the plain spring; a velocity-less retargeted decay crept 22 pt in 2.1 s). Rows: unhosted
   `HeaderRestExpandedTests` (settle per release point, flicks, explicit snaps, the gate, a slow lift from outside the band), hosted
   `HeaderRestExpandedHostedTests` (seam <= 1 pt, no 60 Hz step of half the change, S4 0), UI `ShortCollapseUITests.testG0cUIKit…` /
   `testExpandedSettlesLikeTheLargeTitleOverLongContent`. Open: items 126 / 127.
95. **Not run in d100-rest-expanded (2026-12-10)**: a ZTron-page UI row for content that overflows by 20 / 45 pt (the unhosted
   row `overflowByLessThanTheTravelSnapsToTheNearerEnd` covers the rule, UIKit's rows are in G0b); a hosted refresher row with
   `endRefreshing()` while the finger holds the header collapsed (the unhosted `aRefreshHoldIsTheRestOfTheSpringBack` covers
   the hold's rest); a pinch combined with the hold (`fingerHolds` stays set while zooming, `endFingerHoldIfIdle`); real iOS
   15 / 16 devices (the forced lane passes every row). The XCUI holds are event-free pauses, so a "held still" lift keeps the
   pan's last velocity on both sides (G0b's `partial26held1s` lifted at 308 pt/s).
96. **`.bounce → .collapse(…)` away from rest now keeps `.bounce`'s picture until rest (2026-12-10, d100-rest-expanded, CHANGE ON A NON-DEFAULT PATH)**:
   `keepsBounce` fixes the one-frame header step (57 pt under `.headerFollows`, `HeaderRestExpandedTests.aSwitchAwayFromRestDrawsTheSamePicture`)
   that D100's `.bounce → .collapse` switch had while a finger held the rubber band or the release sprang back. Only a runtime
   switch of the option away from rest changes; every other path draws as on f1c19fb (0 px, 12 PNGs).
   **ACCEPTED by the user (2026-12-12): keep it.**
116. **Item 83 (d100-seams2): (b) FIXED, (a) and (c) BLOCKERS (2026-12-09)**: (b) forced path, an UNANIMATED `.collapse -> .bounce` change after a
   resize began left the header collapsed (content 123, final offset 53): not the option change but the frame clock. The resize's
   close (`closeResize`) wrote the idle phase and stopped the clock, then `resumeLatchedSwitch` (a `setContentOffset(animated:)`
   in the same tick's batch) wrote them on again; on the forced path the driver's `TimelineView` body was evaluated between the
   two writes (paused, idle) and the second write's notification was already spent for the batch (`BatchGate`), so the resumed
   motion never ticked (SCRATCH events: `driver body paused:true running:false phase:idle` between "resume latched switch" and the
   resume's own end state `motion:true clock:true phase:animating`). Fix: `latchedSwitchTarget()` (the resume's predicate, pure);
   the close keeps the phase and the clock on while a resume follows. Test: `SeamProbeTests.aChangeInsideAnOpenResizeClampsNoFrameEarly`
   `collapseToBounce` / `retarget` now assert the content opened (final offset < -250) on both paths (final -302.0 on 27.0; before: 53.0 forced).
   (a) the header's first frame (126 -> 305, 179 pt) in `simultaneous`: BLOCKER after 1 attempt + diagnosis. The header's live input is
   `.collapsed` (p = 1, 126 pt) for the whole resize (SCRATCH `liveInput anchor collapsed band 176`) while its lift `L` is the NEW
   geometry's at once (`HeaderLiftBase`: `ContentTransform.resolved` pad at the committed alignment, 179 pt), and the content's own top
   follows the reach lerp (`HeaderResize.lerp`); 126 + 179 = 305. Attempt 1 (adopting the metrics write in the transaction's
   animation, `withAnimationIfAny(animationInTurn)` in `headerSpecChanged`) changed nothing (reverted). A fix needs the lift host to
   consume the reach share of the resize at the drawn size (as `.lead(f)` does in the dead zone) and the anchor to interpolate to
   the new rest (p 1 -> 0): a design change in `HeaderLiftBase` / `HeaderLiveInput` that the probe row (`withKnownIssue`) keeps open. DESIGN: item 120 (`docs/design/M8b-d100-resize83.md`).
   (c) an animated header install steps the content in one frame (361 -> 481 at the 3rd frame, `installControl`; `install` with a
   resize 361 -> 126): not fixed. Diagnosed so far: the state does follow the transaction (`vp inset follows the transaction's animation`,
   `txAnim:true`), so the one frame is drawn by `ContentTransform`'s slow path (`ResizeMath.resolve`: the committed header snapshot
   (`HeaderResize` base / band / reach) is the new one while the insets interpolate, so `realize` returns the final offset at the
   first frame); `presented(commit, size:)` has no previous header to interpolate from at an install. 1 attempt (reading, no code change
   that reached a probe); the install rows stay printed in the probe.
   **Build (2026-12-12, d100-resize83-build)**: see item 83's build line and items 122-125.
117. **Item 84 FIXED (2026-12-09, d100-seams2)**: `setContentOffset(_:animated: true)` outside a tick holds the END as the target from the call
   (the contract `TargetPresentationTests.clockStepWritesBoth`, `ScrollToTests.uikitAnimationRunsOnTheClock`) and gets its first sample at
   the next tick; a frame rendered in between drew the end. Fix on the draw side: `ZTronScrollState.awaitsFirstSample` (set at the call,
   cleared by the first `writeBoth` or a cancel) and `drawnTargetOffset` (the presentation while it is set), read by the content's
   `TransformHost`, the header frame chain (`HeaderFrameModifier`), the backdrop tail and the lift host in place of `storage.targetOffset`;
   no new dependency on the hot path (the presentation is read only in the one window). Test: `SeamProbeTests.aClockMotionStartedOutsideATickDrawsNoEnd`
   (10 starts per path: `targetOffset == end` and `drawnTargetOffset == presentationOffset` at the call, the first 4 drawn frames of
   each start below 25 % of the travel; 27.0 max 73.8 / 700, 17.5 55.1 / 700). The frame race itself is not deterministic: the state-level
   rows are the proof, the hosted rows under 24 burners (load 130+) the check.
118. **Item 85 FIXED (2026-12-09, d100-seams2)**: parity target measured first (`NativeSeamParityTests`, `ScrollView` + `ScrollViewReader`): on 17.5 an
   unanimated `scrollTo` interrupting an animated one (UIKit's own animation, 0.15 s in) draws the new place AT ONCE (-249 -> -301 in one
   frame, no residual; the animated and `disablesAnimations` variants likewise continue / jump cleanly); on 27.0 the hosted native
   `scrollTo` is not driven in this app-less host (no frame for 1.5 s on the animated calls, the unanimated call ends at the first request's
   row): the 27.0 native sequence could NOT be measured here, the 17.5 behaviour is the target for both. Public route found: the content
   host's `.transaction` hook (already there for 17+'s completion, now on every OS: `CompletionObserver`) sees the transaction of the update a
   `scroll(to:)` caused: `scroll(to:)` made while another transaction motion is in flight records `ambientToken`; the hook calls
   `contentTransactionSeen(_:)`: an unanimated transaction (`animation == nil` or `disablesAnimations`) pins the drawn residual
   (`pinDrawnResidual`, the catch pin of D79) and `storage.republishTarget()` asks the hosts to rebuild their effects with the pin in the
   same update; an animated call is left alone. No private API. Test: `SeamProbeTests.anUnanimatedStopKeepsNoResidual` `.scrollTo` is a plain row
   (was `withKnownIssue`: 364 pt for 0.5 s; now first frame 67.0 = the stop's place, both paths, 27.0 and 17.5) and `.scrollToAnimated` the
   control (first frame at the stop, no frame over 30 pt). No D113 needed.
119. **Item 81 edge FIXED, item 75 row never skips (2026-12-09, d100-seams2)**: 81: a command or finger that cancelled the lift transition half
   way dropped the residual (reproduced on the base b4eebd7, 6 / 6 cases on 27.0: step 15.3-17.8 pt at the cancel, `stop`, `setOffset`,
   `interrupt(catching:)`, both paths). Fix: `cancelMotion` keeps `liftTransition` (the residual is a function of the drawn offset, so the
   header is continuous wherever the content stops); it ends when the offset reaches the transition's end (`writeBoth`), at the next
   hold change (`endLiftTransition`) or header change. Test: `SeamProbeTests.aCancelledLiftTransitionDropsNoResidual` (cancel at 40 % of the
   transition; max step 0.03-0.15 pt after). 75: the row (`HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire`) tries the bounce-back
   3 times as before (caught = the assertion) and then takes a window no host can miss: the demo's `header.slow` (an overlay control, no
   layout change) starts a 12 s linear animated pull, the tap lands on a view that moves without a finger, `pan.catch` >= 1 and no
   tap are asserted, then the same spot fires at rest; it never skips. Evidence in the handoff (5 iterations under 24 burners).
120. **Item 83 (a) and (c): DESIGN done, build open (2026-12-12, d100-resize83-design, design only, no library change)**: `docs/design/M8b-d100-resize83.md`
   (traces and tables: notes `d100/resize83.md`). Reproduced on 971c556, 27.0 and 17.5, both paths (identical within 1 pt). (a) is NOT "L is the
   new geometry's at once" (item 116's reading): in `simultaneous` the viewport commit of the same update adopts the new `fittingScroll` through
   `resolvedHeader` WITHOUT `headerSpecChanged`'s `.collapse -> .bounce` latch (`keepsLiftConsumed`), so the header chain stops consuming `L` at the
   first frame (126 + 179 = 305) while the content opens on the reach lerp; the open-resize header input is the captured anchor (p = 1) for the
   whole resize and re-derives at the close (+176). (c) alone: the follow write is two publishes of one batch (metrics, then the offset 15 ms
   later; 27.0 flushes SwiftUI at each) and the inset / offset animation is drawn at its start for one evaluation, then at its end (content 361 -> 481
   in one frame, header absent two frames and then at 481); the tip has the same (pre-existing). (c) in a resize: the install is folded into the
   resize's track (`applyViewport`'s inset-only-while-open branch: insets on the resize's progress, header snapshot `nil -> b` at once, intent captured before
   the header: ends at `o' = L`, offset -123, not the start edge): D100's with `.collapse` (the tip and `.bounce` keep content 361 -> 481, seam -120). Design:
   M-A1 one spec-adoption point with the latch; M-A2 a `HeaderResizeTrack(from, to)` in the commit (nil unless the anchors differ) giving the header the content's
   `o'` (recommended on animatable `k` in `effectData`, both paths; fallback M-A3 = defer the option to the close, item 83 (b)'s mechanism, D114 for the user); M-C1..C4 the install's own
   animated publish, the header growing 0 -> `R`, a track of its own inside a resize, swap. Spikes S1 / S2 before code. Next: the build track.
121. **Family probe findings (2026-12-12, d100-resize83-design; 100 cases, 27.0 / 17.5 identical; OPEN, FIX in the build track)**: besides (a) / (c): (1) an UNANIMATED
   `.collapse -> .bounce` right after an animated resize began ends collapsed (content 126, header 126 after 1.8 s; without a resize it opens to 481): the same adoption defect as (a);
   (2) `fittingContent:` changed in an animated resize from collapsed: the content steps 179 pt for the whole resize (126 -> -53, seam -179 / +179), cause not traced;
   (3) a header REMOVAL from collapsed, animated alone, steps the content 1.51 of its change (126 -> 361, header slid to 64 for `.bounce`: seam -120 ... +298, the tip's too);
   (4) `swap` (header size change) from collapsed inside / after a resize: header 126 -> 86 at frame 2, seam 40 / 31; at rest after: -43 / -45 (the tip's too);
   (5) `fittingContent:` changed in a resize at rest steps content and header together by 1.00 (seam 0; the tip's too); (6) a `.collapse -> .bounce` with the bottom `.safeAreaInset` animating:
   both step 1.39 together; `install` with it: seam 80. Rows are in the design doc section 3; the probe becomes `ResizeTrackTests.family`.
122. **Item 83 (c) alone: an animated header install steps the content 361 -> 481 in ONE frame, BLOCKER (2026-12-12, d100-resize83-build; two attempts, both refuted)**:
   `SeamProbeTests` `.installControl` (and `.install`, now 120 pt = 1.0 of the change, as the install alone) stays a `withKnownIssue` (the row asserts the end state and the seam plainly).
   Attempt 1: the follow write publishes the offset BEFORE the metrics (design M-C1 (i)): the same frame-3 step, 27.0 preferred and forced. Attempt 2: each publish (metrics, offset)
   inside its own `withAnimationIfAny(follow)` (the 27.0 flush ending the scope's transaction): the same step, preferred and forced. The forced path (one notification per channel)
   behaves like the Observation path, so the 27.0 synchronous flush is NOT the cause (design 2.4's lead refuted). Unexamined: the install's header slot mounts inside the transaction
   (the viewport report arrives after layout, outside it), so the animation may never reach the hosts; spike S2 at the hosts' evaluations (what transaction the first `ContentTransform`
   evaluation after the install has) is the next step. Same for `remove` (steps 1.51) and `swap`. Not solved by 71986ac: the header's 0 -> R growth (M-C2).
123. **Item 83 (a) built as a DEFERRAL: D114 for the user (2026-12-12, d100-resize83-build, c8d6c61)**: `adoptLatches(_:old:)` (HeaderHost.swift) is the one place `.collapse <-> .bounce` latches are decided;
   `resolvedHeader` (the viewport commit) calls it for a CHANGED option, so a change adopted inside an animated resize keeps `keepsLiftConsumed` and, as in item 83 (b), header AND content stay on the old
   picture (126) for the whole resize and open together at the close on the clock (`resumeLatchedSwitch`): header step 0.07-0.10, seam <= 0.3, no 179 / 176 pt steps, end state open (asserted),
   27.0 both paths (SeamProbeTests 7/7; 17.5 in the handoff). This is design M-A1 alone (the design check F1: the latch is read by the header chain AND the content's `resizeReach`, so M-A2's header track on top of it
   contradicts it). The option's own motion is therefore NOT on the transaction's curve (it runs after the resize). DECISION D114 (user): accept this (the minimal fix; header and content never part), or
   split the latch's two roles (header chain vs content reach) and measure the content opening on the curve with the header within 1 pt (design M-A2: an animatable `k`, F3's five interleavings and the
   cost against the tip all open). Item 120 / 121's unanimated variant (`.collapse -> .bounce` right after the resize began ends collapsed): NOT fixed, its cause is NOT the missing latch (design check F2:
   the new option never reaches the committed metrics in that row; probe artefact or library defect unproven).
   **D114 RULED (user, 2026-12-13): the minimal fix (this deferral, design M-A1) is accepted** ("an extremely rare occurrence"). The alternative (split the latch's two roles, design M-A2 / M-A2b, the content opening on the resize's curve with the header within 1 pt) is documented for a reopening in `docs/design/M8b-d100-resize83.md` §11. Item 120 / 121's unanimated variant stays open as written.
124. **Item 83 (c) in a resize: partly fixed, rest open (2026-12-12, d100-resize83-build, 71986ac)**: `applyViewport`'s folded branch (an inset-only change while a resize is open) now treats a header PRESENCE change
   (install or removal; presence, not `resting`, so a rotation's capped header is not caught: design check F4 (a)) as its own change: `previous` and `outer` shifted by it (`ResizeMath.shifted`) and, for a content at the start edge,
   the intent re-captured at the new start edge. Install in a resize (`.collapse`): end state -123 -> -302 (as unanimated), seam -176 -> 0.00, content step 235 pt (3.98) -> 120 pt (1.0, the install alone, item 122), 27.0 both paths.
   Open: removal in a resize, swap (size change) in a resize, the install in the settle window (`isInSettleWindow`, F4 (c)), `alignmentChanged` unanimated in a resize (F4 (d), F6: `fittingContent:` changed in a resize
   while collapsed steps the content 179 pt, still untraced), the interleavings of F3 / F10 (second resize, early close, refresh in the window), the lift write's track, removal's missing header view (F5): none has a probe row
   in the build (rows exist only in the scratch family probe `R/d100/resize83-design-check-files/`). Also open: M-C2 (the header growing 0 -> R with the install).
125. **Item 83 build: what was NOT run (2026-12-12, d100-resize83-build)**: NOT run: the A2 pixel comparison, new probe rows (removal, swap, F3 interleavings), S4 counters through the motions, two further revert demonstrations, rotation mid-motion; run: hosted 27.0 / 17.5 / 18.6 / 26.5, UI 27.0 / 17.5 / 27.0 forced (75 tests each, green): `docs/progress/M8b-d100-resize83.md`.
126. **Item 94 built (D113): where the library differs from UIKit's large title over long content (2026-12-12, d100-expanded94, OPEN, small)**: rests and ends match the title in every row of G0c (27.0, 17.5, forced; slow 10-48 pt, the gate sweep 100-400 pt/s, flicks, drags from collapsed, the top rubber band, a pull to refresh). Differences, reported not fixed: (1) the settle takes 0.43-0.55 s for a slow lift (a spring from rest) against 0.08-0.35 s for the title's own snap (item 93's class); (2) a slow lift from OUTSIDE the band (a drag down from collapsed that leaves 9 pt past the end) keeps the projected decay's tail: 0.88 s for a 5 pt move (the title does not move); (3) a 300 pt/s synthetic drag over 60 pt reads 244 pt/s in UIKit (under the gate: snaps collapsed at 52) and above 250 in this library's tracker (scrolls on to 187), the 200 / 300 / 400 pt/s rows bracket the gate and agree; (4) a lift at exactly the middle (26 pt) ties: UIKit expands on 27.0 and collapses on 17.5, this library expands (as `.immediately`); (5) an XCUI hold before the lift is an event-free pause: UIKit flings with the pan's last velocity, this library rests (D49), so the held rows are reported not compared.
127. **Item 94: not run, and what the gate does not cover (2026-12-12, d100-expanded94)**: the 250 pt/s gate and the from-rest start apply to the implicit `.expanded` settle over long content only; `.expanded` over 0 < N < E and `.nearestEnd` keep the projected rest (unchanged by request: HeaderRestExpandedTests and G0b rows stay green), so the same slow lift can settle differently there. Not run: a hosted refresher row for a release that leaves the header inside the travel with a refresh hold (the G0c pull-to-refresh row only compares rests), pinch combined with the settle, `.immediately` / `.afterFinishAccelerating` with `.expanded` on the forced lane at scale, real iOS 15 / 16 devices (the forced lane passes).
70. **The first drag after hosting draws the header one frame ahead of the content on the preferred path (2026-11-17,
   integ-close, pre-existing, OPEN, FIX)**: 4–7 pt for one frame, the first drag's first moving frame only, 27.0 preferred
   (d100-build's control). Hosted `HeaderFittingScrollHostedTests.controlTheFirstDragOnOverflowingBounceContentKeepsTheSeam`
   (`withKnownIssue`, intermittent). Next: trace the first-use frame of the header's frame chain against `TransformHost`
   (a first-use type or warm-up gap, D43 / F1).
   **Status 2026-12-09 (d100-first-use, item 91): NOT REPRODUCED, no fix. The row (withKnownIssue removed) is green in 52 isolated
   fresh-process runs on 27.0 (6 + 25 idle and 15 under 24 burners at b8aafda; 6 under 24 burners with 9fe6e3a's library), in the whole
   HeaderFittingScrollHostedTests suite and in both full hosted runs (27.0, 17.5): first frames 298/298 294/294 290/290 (header =
   content). The guard is gone; S4's `dropFirst(2)` stays until the cause is found.**
71. **Unverified: the backdrop tail ignores the D79 catch pin (2026-11-17, integ-close, d100-review R10, 17.5 only, FIXED in d100-seams, item 82)**:
   `HeaderBackdropTailLeaf` reads `targetOffset` without `state.catchPinRef`, which `ContentTransform` applies, so a touch
   that catches a SwiftUI-drawn motion (the option switch, an animated `scroll(to:)`) under `.collapse` with a backdrop could
   draw the tail for the target while the content stays pinned. Next: a hosted catch during an animated `scroll(to:)` while
   collapsed over short content with a backdrop; if red, pin the tail's offset layer as the content's.
72. **Unverified: an option change or a header install during an open resize clamps with the final reach (2026-11-17,
   integ-close, d100-review R14, content clamp FIXED in d100-seams, remainders open, item 83)**: `HeaderResize.lerp` takes `b`'s reach when either side is `nil`, and
   `ResizeMath.resolve` clamps every slow-path frame with the presented reach. Next: a hosted `fittingScroll:` change (and a
   header added) inside an app-animated width change; if a frame is clamped early, lerp from the side that has a reach.
73. **Unverified: `setContentOffset(_:animated:)` from a callback delivered inside a clock tick may draw its end for one frame
   (2026-11-17, integ-close, FIXED for callbacks a tick delivers in d100-seams, item 84)**: the R3 mechanism (135ca1b): a clock motion started inside `step(to:)` writes its end as
   the target and gets its first sample only at the next tick, so the end is drawn for one frame. R3's fix samples motions
   started in the resize's close; one an app starts in a delegate callback the tick delivers (`scrollViewDidEndDecelerating`,
   `scrollViewDidEndScrollingAnimation`, `scrollViewDidScroll`) is not sampled. Next: a hosted test (snap in
   `didEndDecelerating`, drawn frames) and, if red, sample any motion started while a tick runs at the tick's date.
74. **Unverified: 17.x keeps a SwiftUI animation's residual through the other unanimated stops (2026-11-17, integ-close,
   FIXED in d100-seams except the ambient `scroll(to:)`, item 85)**: the R3 17.5 mechanism (the pin fix of the resize path): 17.x keeps the rest of a running SwiftUI animation in
   the effects that interpolate the offset through an unanimated write of the model (27.0 cancels it), so a stop that
   makes the model the drawn state draws model + residual afterwards. The catch (D79) and, since the R3 follow-up, a
   resize pin the effects; `stopScrollingAndZooming()` and `scrollTo(id:)` / `scroll(to:)` interrupting an animated
   `scroll(to:)` do not. Next: a hosted 17.5 row per call (an animated `scroll(to:)`, stopped half way: no drawn frame away
   from the stop) and, if red, take `pinDrawnResidual()` in `interrupt()` for every stopped transaction motion.
75. **`HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire` races XCUITest's own delays under host load (2026-11-17,
   integ-close, pre-existing, FIXED in d100-seams, item 86)**: the row taps the header's button right after a fast pull's release and
   expects the tap to catch the bounce-back; when XCUITest synthesizes slowly (≥ 0.17 s from idle to the tap's
   synthesis in all 11 red iterations, ≤ 0.15 s in every green one) the touch lands after the bounce and the button
   fires, as it should at rest. Red on 9cf8553 and on the integrated tree alike: ABAB, 5 iterations each on 27.0, 9cf8553 5/5 (load
   44–155) and 2/5 (load 300–400), 2bb3b91 3/5 (load 218–327) and 1/5 (load 409–420); the full 27.0 lane on 87e528e hit it
   at a 1-min load of 125–600. Next: have the demo record the phase at the touch-down and assert the catch only for a
   touch that landed during the motion (else `XCTSkip`), or lengthen the bounce (a longer pull), so the row tests the gate
   and not the host's speed.
76. **The stall guard's catch-up step is not classified (2026-11-17, fold-ht6, HT6 454fe34, d76-magnified §18.4 item 2 /
   §18.10 item 5, OPEN)**: when a transaction-only motion gets no drawn frame for 0.1 s before its target, the guard
   (`drawnStalled`) hands it to the frame clock at the curve's time, so the next drawn frame takes one catch-up step. In
   17.5's app-less host (hosted, preferred) the published offset holds its first drawn value for about 0.1 s, then steps
   160 pt in one 50 ms sample (20, 20, 180, 240 … 600, `.idle` at 0.56 s); native in that host runs UIKit's own ~0.25 s
   curve. No app draws it: an app draws every frame, so the guard fires only after a ≥ 0.1 s render stall, where the tip's
   clock also resumed at the curve's time (integ-close, 87e528e: ProofUITests clock.tick 1, didScroll 59–60 per motion).
   27.0's app-less renderer can stall too (guard off: one trace 0, 40, 600). Next: classify it against native after the
   same stall in an app (a `withAnimation` `ScrollViewReader.scrollTo` and `setContentOffset(_:animated:)` behind a ≥ 0.1 s
   main-thread block: does native resume at the curve's time?); if native does not step, resume from the drawn value.

98–104. **Parked with D109 (2026-12-09): the async-renderer spike's risks** (d76-magnified §19.7: layer ownership by rectangle, TSan /
   MTC blind to `CALayer`, KVO lock order, flip cost per pull, gaps in what the spike measured, evidence hygiene, hosted suites
   and coverage not run on the spike). Not open work: they apply to the async path only, which the user dropped. They come back
   to life only if §19.9 reopens it.
105. **Engine base leftovers before the engine folds (2026-12-09, D109, OPEN, FIX, engine track)** (d76-magnified §19.6 item 4):
   make `ZTronGapADebug` (a `public enum` in `ScalingHeader/UIKit/HeaderRasterEngine.swift` on `claude/d76-engine-s9`) internal
   or DEBUG-only, and clear the demo VerifyLab's old gap-A / gap-C / E4 diagnostic flags (demo only). Scope-gate rule 4 belonged
   to the spike and is dropped with it.
(Number collision to fix at the fold: the engine branch's item 97 and main's item 97 (UIKITPAN-s5 review findings) are two items; main's header says next free D109 / item 98. Renumber then.)
(Item 97 and the engine base live on `claude/d76-engine-s9` = c842d8b, local, not pushed: real M8b-s9 work, E, still to fold after
18.5 step 5. The spike `claude/spike-async-engine` = 426f6a6 is local scratch; its patch is `docs/design/spikes/`.)

106. **`FirstUseWarmTests.anAppearTimeAnimatedScrollWithTheSafeAreaRunsFromTheRestingTop` is flaky: its spring bound is the spring's own peak (2026-12-13, d100-integ7-verify, OPEN, FIX in the test)**: red in both full hosted runs on V (27.0 forced header-less `setContentOffset`, 17.5 preferred header-less `setContentOffset`) and in 3 of 9 alone runs (27.0 r2 forced header-less; 27.0 f2 preferred header true `scrollTo` / `setContentOffset` ("seams.count > 10" under load 384) + header-less; 17.5 f2 preferred header true `setContentOffset`). Every spring failure reads the same: max step 66.2 pt of a 662 pt change (or 89.9 of 899) = 0.1000 of the change per frame against the bound `spring ? 0.1`, at the sample 0.103 -> 0.115 s (a 12 ms interval carrying 66 pt, two frames' worth). The bound sits on the spring's peak step, so frame-time jitter decides it; the row is the d100-first-use row (07b9775 / f1c19fb) and does not exist on the tip (no tip run possible). Not a library finding by itself (the first drawn frame is the resting top, the target is reached, no body runs); whether the 12 ms / 66 pt sample is a real double step of the drawn offset is not settled. Fix: bound at 0.12 or the sampler's own frame-gap normalisation, then 10 alone runs per OS to confirm. Evidence: R/d100/integ7-verify.md (out r, r3). Check (2026-12-13, d100-integ7-check F3): run alone on 27.0 at c90382f, the suite had 5 issues in 3 of 8 cases under load 34-69: a 19-frame sampler stall, 28 samples where xs.count > 40 is required, and a step on the bound. Harden the row (frame counting, the bound, or a load guard) before the fold. **Ruling (user, 2026-12-13): fix it before the fold ("an unreliable test has no value").** Harden the row (frame counting, the bound, or a load guard), then 10 alone runs per OS; no library change unless the hardened row still fails. **FIXED in the test (2026-12-22, `claude/d100-item106`, handoff `docs/progress/M8b-d100-item106.md`):** the reds were the sampler's phase against the drawn frame (1.5 frames' worth in one 12 ms interval at the spring's peak, the balance in the next sample: two frames on the curve), not a double step; the row judges its curve over two sample intervals (`Motion.maxStepFraction2`, bound 0.12 for the spring, 0.05 for the line), re-runs a starved attempt (40 samples or fewer, or a 6-frame gap; 3 attempts), two synthetic unit tests of the measure; 10 alone runs per OS green (27.0 at host load 46-380, 17.5 at 10-81; 160 cases, one re-run), touched suites 40/40 on 27.0 and 40/40 on 17.5 (547 s). No library change.
107. **Item 78 re-measured on V: a small residual remains, the strict A9 (b-prime) rule does not pass (2026-12-13, d100-integ7-verify, OPEN, user decides)**: V against the tip ef9bf89, Debug, `.bounce` header, long (30 rows) / short (2 rows) / no-header (30 rows), two batches pooled (34 valid pairs; rep 0 of each boot discarded; load < 30 at start and end), 17.5 one batch (17 pairs). Item 78's rows: 27.0 preferred long n start row 5.12 vs 5.09 ms (14/34, p .885: not dearer by the sign test, median +0.03 ms); 27.0 forced long n p95 5.91 vs 5.69 ms (+4 %, 22/34, p .061, the two batches +5 % / +3 %). New and consistent: on the forced path at n the first moves' row (slop) is dearer: long 1.86 vs 1.67 ms median (27/34, p < .001), p95 2.56 vs 1.84 ms; short 1.63 vs 1.55 (25/34, p .005), p95 2.47 vs 1.64. Item 68's row (short, `.bounce`): 27.0 preferred n p95 5.67 vs 5.53 (+2 %, 26/34, p .001) and start row 4.24 vs 4.13 (24/34, p .012); forced short rows not significant. Other significant rows: 27.0 preferred long f p95 5.47 vs 5.27 (+4 %, 25/34, p .005); 27.0 preferred no-header n start row +0.21 ms (23/34, p .029); 17.5 long n start row 7.16 vs 6.86 (14/17, p .006), no-header n 5.92 vs 5.56 (13/17, p .025). Medians over all frames are equal within +-5 % at 27.0 (the single +16 % cell is the no-header n median of a 0.7 ms frame). The strict rule (pooled median at or below the tip) fails on most cells in both directions, as in item 78's first read. The cut proposed in d100-cost78 (`storage.holdsLiftLatch` Bool instead of `beginIntervention`'s snapshot copy) is unapplied; the forced-n slop row is the instrument for it. Counters (S4) are identical D vs T. Tables: R/d100/integ7-verify.md. Orchestrator (2026-12-13, from integ7-verify-out vv-27p / vv-27f / vv-175): on 17.5 (one batch, 17 pairs), the long f median is +34 % (0.92 vs 0.69 ms, p .025), and with no header the n median is +36 % (1.01 vs 0.74 ms, p .025) and the n start row +0.36 ms (p .025). On 27.0 preferred with no header, the n start row is +0.21 ms (p .029). The residual shows with no header too, so it is default-path work outside the header code. "Medians within about +-5 %" holds for 27.0 only. About 100 cells are tested per run at p .05, so a single cell can be chance; the signal is the consistent D > T at the n start and slop rows. **Status 2026-12-13 (d100-cost107-kit): OPEN, documented, diagnosis deferred by the user (2026-12-13: a more capable model diagnoses it later; nothing is bisected, profiled or changed now).** The doc is `docs/design/COST-item107.md` (cells, method, what was excluded, what was not run, untested candidate causes) and the kit `scripts/cost/` (one command: `scripts/cost/run.sh -D c573c1b -l 27f:2,175:1 -c long,nh`; README there). Proof run 2026-12-13 (27.0 forced x2 batches = 33 pairs, 17.5 x1 = 17 pairs, long + no-header): the forced long n slop row did NOT reproduce (median 1.75 vs 1.77 ms, 17/33, p .50; verify 27/34, p < .001); the 17.5 no-header n start row did (13/17, p .025, +0.07 ms vs +0.36); forced long n p95 +5 % again (22/33, p .040); the 17.5 medians did not (-11 %, -5 %); 2 independent cells below .05 of 32 (1.6 expected by chance). So the residual is unconfirmed at the verify's size: a later diagnosis should start with a larger sample (`-l 27f:4 -c long`).
108. **C2 (start rows against native, NT) not run on V (2026-12-13, d100-integ7-verify)**: the cost-round harness (cost6-H demo-cost patch + cost6-E `CostNative` screen + plane.sh / vrun.sh) is written for the 0d796b1 / d41c843 demo files and does not apply to V's demo (DemoApp, SeamLabScreen conflicts; `CostNative` is in the cost6-E patch only). V against the tip is measured instead (item 107, T16 start rows, same batch, the tip as a config); V against NT is not. Item 60's 27.0 forced D start row stays known pre-existing. **Ruling (user, 2026-12-13): run it, as a reproducible test like D100's cost kit (item 107: `scripts/cost/` + `docs/design/COST-item107.md`).** Port the native-comparison harness (cost6-E `CostNative` screen + cost6-H demo-cost patch + plane.sh / vrun.sh) to the current demo as a one-command kit, then measure the start rows of this branch against native. A failure does not block by itself: it is documented (cells, method, what was not run, candidate causes) and reopened when a more capable model is available, like item 107. Not started: the user paused all runs on 2026-12-13. **Kit built (2026-12-22, `claude/d100-item106`, `docs/progress/M8b-d100-item108-kit.md`):** `scripts/cost/run.sh -N` (the reference = the D app's own native page, T16 baseline b, `configs/cfg-nt.txt`; `docs/design/COST-item108.md`: what is compared, the pass rule, the command, how to read), smoke-tested on 27.0 (pipeline only, 1 pair per cell). **Run done 2026-12-23 (`docs/design/COST-item108.md` §5, handoff `M8b-d100-item108-run.md`, `scripts/cost/reference/nt-*.txt`): FAIL on every lane, config and speed (66 of 72 cells, p = 0.000): about 2x native per frame at the median of a normal drag, 1.3-2.7x at p95, 3-6x in the start row, dropped frames on 27.0, dearest in the band, the same without the header; reopened as a diagnosis item (with item 107) per the 2026-12-13 ruling; does not block the fold.** **Reopened as a design 2026-12-23 (`docs/design/COST-native-parity.md`, proposed D127, handoff `M8b-d100-cost-native-parity.md`; docs only, nothing measured): the saved runs re-read by phase (finger frames 1.4-2.8x native, the band's spring-back 2.7-4.1x, the start frame 2.8-4.6x, rest equal, the 17.5 lift frame 18-20 ms against 2.1-2.5); three of §5's readings corrected (the 27.0 spike is native's too, the header adds up to 0.7 ms per frame, the six passing cells compare a native fling with a ZTron rest); causes read in code and a staged plan (Stage 0 the kit and a floor experiment, Stage 1 no clock while tracking, Stage 2 the per-frame diet, Stage 3 one-pass clock motions, Stage 4 start / lift, Stages 5-6). Waits for the user's decisions (design §9); nothing is built.**
109. **Load or order reds not on the known list (2026-12-13, d100-integ7-verify)**: `HeaderSafeAreaInsetTests.anAnimatedSafeAreaChangeMovesTheContentWithTheHeader` (27.0 forced, `r.drawn.count > 30`, full run only; green alone x2); `HeaderUITests.testAHeaderButtonWorksAtPartialHeightAndHidesAtZero` (17.5 full UI run, header height 0 vs 100 after `header.half`; green alone x2; the 2026-12-08 run saw the XCTAutomationSupport crash class on the same row). Neither is a regression: green alone twice, no library change in their area since the tip.

## Decisions (keep)
- D1 Naming map in CLAUDE.md (ZoomScroll → ZTronScroll, `ztronScroll…` modifiers; matches ZTronPages' `ztronPage()`).
- D2 Package, module and main type are all `ZTronScrollView`.
- D3 `swift-tools-version: 6.0`, Swift 6 mode, Swift-6.0-compatible code so Xcode 26.x builds iOS 15/16; iOS-27-SDK
  symbols behind `#if compiler(>=6.4)` + `#available(iOS 27, *)` (`ZTronCapability.isInBuildSDK`).
- D4 ScrollArbitration is a **path** dependency; freezing = git tag `ScrollArbitration-1.0.0` here.
- D5 Parallel agents never commit; the orchestrator commits. Parallel xcodebuilds pass `-derivedDataPath .build/dd-<name>`.
- D6 `scripts/test.sh`, `test-spike.sh`, `test-demo-ui.sh` run xcodebuild without `-quiet` (it hides Swift Testing results).
- D7 Arbiter semantics: `beginSequence()` snapshots moving-at-touch-down; our participant keeps
  `isMovingWithoutFinger` sticky until the decision (works under either order). With an arbiter, `.tracking` waits
  for the owner decision; without one it fires at touch-down (native).
- D8 `ScrollBounceBehavior` converts one way only → `ztronScrollBounceBehavior(_:axes:)` carries ours (S8 gap).
- D9 `onGeometryChange`: iOS 16 for the `(newValue)` overload only; `(old, new)` is iOS 18.
- D10 Render path: transform host wakes only on the `.target` channel (presentation writes never wake it); the
  fallback layout host uses `Color.clear.overlay(alignment: .topLeading)`, not a flexible frame.
- D11 Content and header interaction gate = `allowsHitTesting(false)` while moving without a finger or dragging;
  `.disabled(true)` only while dragging (`allowsHitTesting` alone doesn't cancel an in-progress Button press; narrowed by
  ruling 16.11.1, 2026-11-09: no disabled state during a deceleration or an app animation, as native).
- D12 Default gesture mode is `.simultaneousGesture` (27.0: `high` breaks Button/Slider). DEBUG launch arg
  `-ZTronPanGestureMode gesture|simultaneous|high`; `-ZTronForceAllFallbacks` forces the 15–16 paths.
- D13 Default zoom range is 1…1 (UIKit); zoom bounce phase is `.decelerating`; content centers when zoom is enabled.
- D14 Gesture event times (`DragGesture.Value.time`, spatial events) are on a different clock from the state clock
  (uptime-based on iOS 27). Use them only for deltas *inside* the velocity tracker; anything compared with or
  scheduled on the state clock uses `state.now()`.
- D15 With zoom enabled (max > min) the pan moves on any axis where the zoomed content exceeds the viewport, even if
  it isn't in `axes` (Photos-like; UIScrollView has no axes). `axes` still drives layout proposal and the pan when
  content fits. Such an axis bounces like `.basedOnSize`. Implemented in `PanEnvironment.effectiveAxes` (PanCoordinator).

- D18 (2026-10-19) The resize intent is captured from what was DRAWN, never from metrics mutated earlier in the same
  run-loop turn: `TurnOrigin` (snapshot + presentation) is remembered before the first idle geometry mutation of a turn
  and a viewport size change later in that turn captures from it (and interpolates from it). `endOfTurn()` is one
  `DispatchQueue.main.async` hop (Foundation; tests call it directly). An inset-only change while a resize is open folds
  into the commit instead of closing it. Measured need: SwiftUI delivers one rotation of a safe-area-dependent tree as
  several updates in one turn, the first ones with no resize open.
- D19 (2026-10-19) Post-resize settle window of 3 run-loop turns after `closeResize()`: idle content/inset changes inside
  it re-realise the sticky intent (ZTronMapKit "restore on every bounds change"; covers the M5 §9 slow reflow); outside
  it the D16 growing-list rule applies and the stale sticky intent is dropped at end of turn (an app action between
  rotations breaks criterion A on purpose). DEBUG `resize.jumpFrames` counts drawn frames (last evaluation of a turn).
- D20 (2026-10-19) Pinch release with a staggered lift (18+): after `handOffToPan(remaining:)` the pan's release
  velocity comes ONLY from the remaining finger's samples since the hand-off (tracker reset, the DragGesture's own
  `velocity` ignored): one finger of a spread is not a pan, UIScrollView never flings out of a pinch; a lift within
  `restDistance` (1 pt / 64 ms) rests, ≥ 1 pt/frame is a one-finger pan and decelerates per the calibrated physics.
  A synthesized pan (DragGesture dead) ends on `touchesEnded` (its release, from the last synthesized translation).
  A release bounce keeps owning the offset until settled; the hand-off feeds no touch-down meanwhile (it would catch =
  cancel the bounce) and the pan restarts where the finger is after the settle (travel during the bounce not replayed).
  A DragGesture appearing under a synthesized pan rebases (no jump); its `dragEnded` arriving under one is stale
  (the lifted finger's) and is dropped. `docs/progress/M4-s3.md`.
- D21 (2026-10-19, user report "bounce does not work in the 16:9 image tree") SwiftUI hands the transform effect and
  the presentation probe a PIXEL-ROUNDED container size (288.0) while the committed viewport is the unrounded layout
  size (288.125 = 402·9/16 + 62 pt bar). Two exact comparisons (0.01 pt) therefore never matched in such trees:
  `ContentTransform.resolved` sent every frame at rest down the resize path, whose result is clamped (no rubber band or
  bounce could be DRAWN on any axis with any behavior although the state rubber-banded), and `resizeTick` never saw
  the resize settle (a launch-time size change stayed open: `.animating` at rest, clock running, presentation = the
  clamped probe frame, content not hit-testable). Rule: within `ContentTransform.pixelTolerance` (1 pt) on size and
  insets IS the committed geometry; a real resize moves by far more. `docs/progress/USER-s2.md`; DEBUG draw-path
  counters `transform.fast/slow/slowClosed/clampedAtRest` + notes; demo `-ZTronResizeBounceAlways`.
- D22 (2026-10-19, user report "double tap animates, then snaps") Programmatic zoom (`zoom(to:animated:)`,
  `setZoomScale(_:animated:)`, double tap) follows native: UIKit's fixed-duration ease-in-out (Bézier 0.42, 0, 0.58, 1)
  on scale and offset alike, `duration = min(0.40 s, 0.125 + 0.19·(zoom ratio − 1))`, symmetric, model scale set at
  once (`ZoomTiming` in ZTronScrollPhysics). Measured on iOS 27.0 with the spike's `-zoomCal` UIScrollView screen (21
  cases; a critically damped spring misses by rms ≥ 0.09, the ease-in-out fits within 0.008). The bug was the progress
  spring settled by point thresholds read as progress (≈ 50 % after ≈ 150 ms, then the end values at once).
  `docs/design/PHYSICS-calibration.md` "Programmatic zoom", `docs/progress/USER-s3.md`.
- D23 (2026-10-19, user report "one-finger lift: ugly snap") A one-finger lift (18+) bounces only a scale past its
  limit; an out-of-bounds offset stays with the pan that continues from the remaining finger (rubber band; its release
  springs back), as UIScrollView does — springing the offset back under a finger still down was the snap. No pan
  taking the finger → the coordinator starts the offset bounce. Non-bouncing axes are clamped under a pinch
  (`PinchEnvironment.bouncesX/Y`). The adapter turns a magnify end with one finger still down into the hand-off event
  (delivery order no longer matters). 15–17 unchanged (no finger count there).
- D24 (2026-10-19) Under a pinch the offset past an edge is rubber-banded per bouncing axis with the pan's band
  (`c` 0.55, `d` viewport; UIScrollView's pan recognizer treats one and two touches alike — not drivable by XCUITest, the
  one-finger measurement is the reference), clamped on a non-bouncing axis; `bouncesZoom` concerns the scale only. The
  hand-off inverts the same band (continuity). `didZoom` stays per frame by SPEC l.41 / M4 §6 (native fires once: its
  `zoomScale` is the model); documented in `docs/design/PHYSICS-calibration.md`. `docs/progress/USER-s4.md`.
- D25 (2026-10-19, user video) After the observer's one-finger hand-off, the magnify gesture's trailing `.changed`
  (cumulative magnification of the ended gesture) is ignored until its `.ended` (`PinchSession.gestureEndPending`); it
  used to start a new session at the current scale with base 1 and multiply it again — the one-frame jump 2× → 4× at
  the lift seen in the recording (frames 0.97 → 0.98 s), the original "ugly snap". `USER-s4.md` addendum.
- D26 (2026-10-19, user amendment, design only — `docs/progress/M8b-s0.md`) Scaling header API = one member
  `ZTronScrollView.withScalingHeader(size: .fixed(min:max:) | .aspectRatio(_:min:) | .fit(min:), scalingBehavior: .preserve | .stretch,
  snap:, fade:) { header in … }` returning `Self` (builder type-erased; no `ZTronScalingHeaderScrollView`, no forwarding file). The header
  PRECEDES the content: its resting height is reserved in `adjustedContentInset.top`, it is drawn in the viewport overlay with its top edge
  pinned, also above a horizontal scroll view (a fixed banner there). Collapse = shrink from the bottom; `.stretch` grows by the rubber-banded
  overscroll, `.preserve` leaves a gap below the header. Live geometry = the TransformHost pattern: a `ViewModifier` leaf on the `.target`
  channel applies an animatable `frame(height:)` to the header placeholder (lockstep with the content transform under transactions; the
  header body is never re-evaluated). Children read it ONLY through `ZTronHeaderGeometryReader(header, of:)`, the existing reader tier over
  `ZTronScrollGeometry.header`; `ZTronHeaderProxy` exposes no geometry, so a hot read in the builder's scope is impossible. Rejected: an
  ObservableObject / @Observable `headerGeo` (object-wide invalidation on 15–16, no derived gating, builder-scope hazard). Refresh API single
  source = S9's `refresher`; every UIScrollViewDelegate method also an `onZTronScroll…` modifier (M8-chrome §7b, task M8-8 on M7's hub:
  delegate first, then modifiers in application order; `willEndDragging` target threaded; `shouldScrollToTop` ANDed).
- D27 (2026-10-20, M6-s1 Open 1, measured in `NativeBridgeTests`; **confirmed by the user 2026-10-20 as implemented in 96671ed: public `.paging`
  pages by the unobscured container like SwiftUI, only the `isPagingEnabled` knob keeps viewport-length pages**) Scroll-target space = SwiftUI's: a behavior sees `rect.origin = contentOffset +
  adjustedContentInset.start` (content coordinates; the inset includes the safe area, the scaling header's resting height and the refresh hold) and
  `containerSize = rect.size = unobscured size`; `ReleasePipeline.decideTarget` is the single conversion point (landing `−= I.start`, velocity cap on the
  unobscured length). Public `.paging` pages by the unobscured length (SwiftUI); the `isPagingEnabled` knob keeps the viewport page length (UIKit) through an
  internal paging behavior; both coincide with zero insets (M3 table unchanged). `docs/design/M6-targets.md` resolutions 2026-10-20. **Implemented in 96671ed** (M6-s1 addendum).
- D28 (2026-10-19/20, NESTED-arbitration R1–R7 + review) Nested `ZTronScrollView`s arbitrate by default (`.automatic` =
  inner while it can follow, UIScrollView parity); `.innerWhenZoomed` is the user's literal rule (outer iff zoom == min);
  the policy only replaces rule 5 inside the participant's `canFollow`, the frozen ScrollArbitration rules do the
  rest (internal `NestedScrollArbiter` wrapping `ReferenceScrollArbiter`, named space on the outer's content).
  `.independent` opts out of the nested container only (an external ZTronPages arbiter is still joined); a
  scroll-disabled or axis-less outer is never a container; the paging axis is the outer's D15 effective axis; no
  Binding API (`.custom` gets a non-tracked `ZTronNestedScrollContext`); no mid-gesture hand-off in v1.
- D29 (2026-10-20, user report "second finger again on screen during the one-finger continuation → snappy animation")
  A pinch session begun by the observer (two fingers reported while the magnify gesture has not begun anew) takes its
  magnification base from its first `.changed` sample instead of 1: SwiftUI's MagnifyGesture ends only when all its
  touches end, so after a re-touch the OLD gesture reports its cumulative magnification and the current scale was
  multiplied by it in one frame (D25's family). `USER-s4.md` addendum D29. Guarded too: a release after a hand-off is held until the
  observer confirms a lift (`touchesEnded`, released from the current time) or two fingers (dropped, the pinch takes over),
  so a DragGesture ending at the second landing before the count change no longer flings.
- D30 (2026-10-20, found by N-b `NestedPagerUITests`, `NESTED-s2.md`) Fallback measurements are per scroll view: on the fallback path (iOS 15, or
  `onGeometryChange` unavailable / forced) `ContentSizeKey` and `ViewportMetricsKey` preferences propagate to every ancestor, so an inner
  `ZTronScrollView` overwrote its container's content size and viewport (outer `ocw` 300 instead of 900: it fit its content and never scrolled, even under
  `.independent`). `MeasurementIsolation` (one `transformPreference` pair per scroll view, outside its receivers) clears both keys for ancestors.
  Red→green: `LayoutHostTests.nestedScrollViewMeasurementsDoNotLeakToTheOuter` on the forced path; demo matrix 6/12 red → 13/13 green; unit 279/279 on 27.0 + 17.5. Nesting on real
  iOS 15/16 was broken until this.
- D31 (2026-10-20, user) SPEC S2 amended: UIKit is allowed only on iOS 15–16, only to observe raw touches, only in
  `Sources/ZTronScrollView/Gesture/UIKit/` (`#if canImport(UIKit) && os(iOS)`, runtime `#unavailable(iOS 17)` or DEBUG
  `-ZTronForceUIKitObserver`): a never-recognizing `UIGestureRecognizer` on the window, installed by a zero-size
  representable at the viewport origin, filtered to the viewport, feeding the existing `PanEvent`/`PinchEvent` stream in
  SpatialCatchGesture's order (touch-down at rest, live centroid, count, magnification from the two touches;
  MagnificationGesture kept for recognition only), so D20/D23/D25/D29 work on 15–16 unchanged. iOS 17 stays pure
  SwiftUI with its documented divergences; 18+ keeps SpatialEventGesture. Gates (user: 100 % coverage of the UIKit
  code): `scripts/coverage-uikit.sh` (100 % line coverage of that directory, union of the unit run and the forced demo
  UI run) + `scripts/check-uikit-scope.sh` (grep), before any commit touching it and at milestone end. Does not touch
  Open item 1. Design `docs/design/UIKIT-touch-observer.md`, resolutions R1–R6 at its end (user, 2026-10-20: rect-only
  overlay filter; `.direct` + `.pencil`; MagnificationGesture for recognition only; ForceAllFallbacks turns the observer
  off; gates run by the orchestrator/test-runner, no hook/CI yet; cancelled-line scheme accepted); starts after the
  M6/M7/M8 sessions commit; ≈ 3–3.5 Sonnet builder sessions.
- D32 (2026-10-20, M6-s3, measured in `TargetsUITests.testNativeAndZTronTargetVelocityUnits`; **user decision 2026-10-20: match SwiftUI**)
  SwiftUI's `ScrollTargetBehaviorContext.velocity` is points per MILLISECOND (UIKit's `willEndDragging` unit; the same real swipe
  reads 0.6 natively and 644 pt/s in ours, on 27.0 and 17.5). `ZTronScrollTargetBehaviorContext.velocity` is therefore pt/ms too
  (`decideTarget` divides its pt/s by 1000; `TargetReleaseInfo.rawVelocity`, `PagingSolver` and the physics stay pt/s;
  `ZTronScrollTargetBehaviorContext(native)` passes SwiftUI's value through), so a behavior ported from SwiftUI sees the same numbers.
- D33 (2026-10-20, UIKIT-s2, measured on 27.0 + 17.5) D31 shell facts. (1) UIKit asks a never-recognizing recognizer `canBePrevented(by:)` but never
  `canPrevent(_:)` nor the delegate's `shouldRecognizeSimultaneouslyWith`; those answers are pinned by `UIKitObserverShellTests`, the UI test asserts `canPrevent == 0`.
  (2) `touchesCancelled` is not produced by a presented sheet or by the window / root view refusing touches; sending the app to Settings mid-press (`-ZTronCancelProbe`,
  4 s hold) produces it on both simulators, so R6 is not needed for the gate (the test still skips where a runtime delivers none). (3) On the observer path
  `GestureAttach.observer` is nil (SwiftUI has no public `EmptyGesture`). (4) The scope gate ignores comments (plain grep hits prose at HEAD). (5) The coverage gate runs
  `llvm-cov` over the derived-data dirs (the demo scheme instruments the package) and takes the union of unit + UI runs on both OSes (`--also-dest`); run it with
  `scripts/coverage-uikit.sh --run --dest <27.0> --also-dest <17.5>` before any commit touching `Gesture/UIKit/` (≈ 25 min).
- D35 (2026-10-21, user report "Refresher … if I pull down slowly, the refresh triggers but only the final part of the view shows"; `docs/progress/USER-s5.md`;
  D34 is DBG-s3's, on its branch) The display of a refresh must not depend on the speed of the pull. Measured with the DEBUG refresh trace on 27.0 and
  17.5 (`RefreshUITests.testASlowPullShowsTheWholeIndicatorUntilTheLift`, default / custom / system): the reveal (visible thickness = min(pull, indicator
  height)) and the whole indicator at the trigger were right at every speed; the speed-dependent part was the action returning under the finger. A slow pull
  outlives the action (0.6 s), and the engine dropped the refreshing look at once (spinner → ring, mode `.notRefreshing`, announce "Refresh complete") and
  opened no hold at the lift, so the indicator was gone at release; a fast pull lifts first, holds, and shows the spinner. `UIRefreshControl` keeps a refresh
  that ends mid-drag on screen until the touch ends (S9: "unless the user is tracking"). Rule now: an action that returns while the finger is down changes
  nothing on screen (`mode` stays `.refreshing`, `dragPosition` 1); at the lift, if the indicator has been refreshing for `minimumVisibleTime` counted from the
  TRIGGER the refresh just ends (no hold, the content springs back to rest), otherwise the hold opens for the time that is missing (`finishing(until: trigger +
  minimumVisibleTime)`); an action still running at the lift behaves as before. Unchanged and shared by both speeds: at the end of a refresh, and at a
  release below the trigger, the indicator still disappeared at once instead of retracting with the content (`USER-s5.md` Open 1; done in D39).
- D36 (2026-10-21, user decision after the SHEET-s1 spike, `docs/design/SHEET-spike.md`) Bottom sheets. Measured: a drag that starts on a `ZTronScrollView` never moves the sheet, on 27.0 and 17.5, all five gesture paths (any recognized SwiftUI drag or `SpatialEventGesture` does that; pinch / double tap do not; masking with `including: .subviews` frees the sheet). Decided: (1) the default is documented as a limitation (`.scrolls` without hand-off; SPEC S12 "Inside a bottom sheet", S8 behavior bullet, two parity rows); (2) `View.ztronScrollYieldsToSheet(_ yields: Bool = true)` (S11) is built: environment-backed, masks the whole gesture set with `.subviews` while true, driven by the app from its detent selection (`selection != .large` ≙ `.resizes`); (3) no live top-edge hand-off (needs UIKit), recipe via the delegate (lift with offset < -60) instead. Builder brief in `docs/progress/SHEET-s1.md` Next. Implemented in SHEET-s2 (`docs/progress/SHEET-s2.md`): a deceleration in flight at the flip is not interrupted (settles, clock stops); the 15–16 UIKit observer's events are dropped at the coordinator while the flag is true.
- D38 (2026-10-21, DBG-s6, `docs/progress/DBG-s6.md`; D34 and D37 are on the DBG-s5 branch) SwiftUI's `scrollDisabled(_:)` now stops a `ZTronScrollView` (it did nothing before, on every OS path, in a sheet or not;
  `ztronScrollDisabled(_:)` worked because it also writes our own key). Root cause: `NativeScrollEnabledReader` was a `ViewModifier` whose body returned its content; SwiftUI never evaluated that
  body (measured: a body counter stayed 0 on 27.0, the same code as a leaf `View` ran once and followed every flip), so `PanCoordinator.nativeScrollEnabled` was always `true`. Fix: a leaf `View` in a background reads
  `\.isScrollEnabled` (`PanGestureAdapter.swift` `NativeEnabledBridge`, `ScrollEnvironment.swift`). Behavior change for apps: `.scrollDisabled(true)` on a `ZTronScrollView` or on any ancestor (a Form, a screen root) now disables
  it, as SPEC S8-1 always said (the nested R7 idiom with a native `scrollDisabled` works too). A disabled view never moves from a drag; a viewport change still moves it (visible centre kept, S7). The 9 pt "residual offset" of
  SHEET-s1 V6b/V8b was that: the harness readout grew by three lines and shrank the viewport by 18 pt. Rule for the library: an environment reader is a leaf `View` (background), never a `ViewModifier` that only returns `content`.
- D39 (2026-10-21, USER-s6, follow-up of D35 / `USER-s5.md` Open 1, `docs/progress/USER-s6.md`; D34 / D37 are on the DBG-s5 branch) The refresh indicator retracts with the content, as
  `UIRefreshControl` keeps the spinner glued to the content edge until the gap closes (before, the engine went idle and the leaf was removed on the frame the content was still sliding back).
  Engine phase `.retracting(RetractLook, until:)` + effect `.retract(look?)`, entered where the engine used to go idle with the content still pulled (> 0.5 pt): a lift below the trigger or a
  cancelled one (look `.pull`: ring / arrow with the falling progress), the end of a refresh at the lift or by `resetAnimation` and the early-return release of D35 (look `.spinner`: a display-only
  override of the built-in indicator, `ZTronRefreshState` unchanged). In it `mode` is `.notRefreshing` and `dragPosition` follows `pull ÷ trigger` down to 0; it ends at pull ≤ 0.5, when a new pull takes
  over, or after 3 s. NOT "settled and not tracking" (the first flush after the lift runs before the release motion starts). Not entered for `sequenceEnd` / a missed lift, a disabled edge,
  `resetAnimation: nil`, or a pull already gone; an overlay edge keeps its own formula (slides out with the pull). Deviation from the proposal, measured on 27.0: the default reset
  `.swiftUI(.easeOut(0.3))` JUMPS the state's offset to rest in the call (`writeBoth` in the inset-only rule: presentation 0 at +0 ms, no clock, no flush) while SwiftUI draws the content 60 → 0
  over ~0.3 s from +60…100 ms (`state.probe`), so sampling the state cannot follow it. Hence: the retraction's effects are applied in ONE `withAnimation(resetAnimation)` and the leaf draws through an
  animatable placement (`RefreshPlacementEffect`, `pull` = `animatableData`), so SwiftUI interpolates the indicator in the content's transaction; and while an edge retracts the engine is fed
  `max(state pull, last drawn pull)` and sampled on a 30 Hz beat when the frame clock is idle, so it ends when the DRAWN content is at rest (no guess of the animation's length). Clock-driven motions
  (the release pipeline, `.uikit` reset) are sampled by the frames as proposed.
- D41 (2026-10-21, M6b-s1; the user's request + refinements R1–R5 in `docs/design/M6b-content-overlay.md`; D40 is taken on another branch)
  Content-integral overlay: an overlay laid out in the unscaled content space by LAYOUT, never by state. The host is the first modifier on the
  content (`.overlay(alignment: .topLeading)`), so it gets the content's size in the same pass, sits under the transform (scrolls and zooms
  with the content at render time) and inside both content spaces (a `ztronScrollID` in it is a target). A reflow is one layout pass whose
  frames SwiftUI interpolates with the content's curve, so the overlay stays glued to its content point every frame with nothing written
  to the state (measured ≤ 6e-14 pt vs a content marker across drag, 4 rotations and a pinch). The iOS 15 host is a `GeometryReader`
  because its closure was measured flat under `ContentTransform` (scroll, zoom, `.disabled` flips; 17.5 / 27.0, both paths). Re-render
  rules (the user's non-negotiable): no user body, no host body during motion; equal `Equatable` overlays keep their `AnyView` (an
  `EquatableView` inside `AnyView` did not gate the body); `.counterScaled` is a leaf on the target zoom alone (new
  `targetZoomChannel` on 15–16). Accepted cost, documented in S4: on 16+ an overlay holding a control is re-placed (layout only) about
  twice per gesture by the content gate's `.disabled` flips. Overlays do not extend the scrollable range; the overlay subtree drops the twin
  list (no recursion).
  Revision (user, 2026-10-21, M6b-s2, design R6): `.fillMaxWidth(height:)` / `.fillMaxHeight(width:)` take the free axis as
  `ZTronContentOverlayLength` (`.ideal` = SwiftUI decides, `.aspectRatio`, `.absolute`, `.relative` = fraction of the content on that
  axis); every `.relative` runs on a clamped unit type (`ZTronUnitLength` / `ZTronUnitSize` / `ZTronUnitPoint`, because SwiftUI's
  `UnitPoint` does not clamp); `ZTronContentOverlaySize` is a struct of static constructors with canonical equality (equal iff it draws
  the same frame), so `.fillMaxWidth(16/9)` still compiles. The user kept the twin environment-only (no `Self`-returning twin member).
  Revision R7 (user, 2026-10-21, M6b-s3: "Clamping should at least produce a log"): every silent normalization of caller input is
  reported in DEBUG builds by `ZTronDiagnostics` (NSLog, caller `#fileID:#line` through defaulted `fileID:line:` parameters on the clamping
  inits, size constructors, both modifiers and `ztronScrollCounterScaled`; literals re-reported with the enclosing call's location; once
  per site and value, ≤ 8 values per site, 512 keys); compiled out in release.
- D50 (2026-10-25, user, Open item 1) ScrollArbitration stays as frozen: on iOS 15–17 ZTronPages drives its pager with a
  SwiftUI pan (or a recognizer outside the hosting view) while a participant answering `.container` drops its drag (spike
  option (a), MC-contract §6 note E); 18+ keeps the gesture-name route. No contract change, so 1.0.0 can be tagged once the
  package has its own repo (user, item 5). A ZTronPages integration design that realises this comes first (item 2).
- D52 (2026-10-25, DBG-s9, `docs/progress/DBG-s9.md`, Open item 7) UIKit's "Observation tracking feedback loop detected" must
  stay at 0: `scripts/run-filtered.sh` (used by `scripts/test.sh`) counts it in the full log and a run that prints it exits 1
  with an `error:` line naming the objects. In the unit tests the warning came from the app-less process (UIKit's counts never
  clear and are keyed by address), so on iOS 26+ test windows holding a `UIScrollView` and their scroll views stay allocated
  until the process exits, retired (hidden, content dropped) by `unhost` or the next test's `host()` (`ScrollViewWindows`);
  a test whose native scroll view appears after `host()` and is never unhosted calls `keepIfScrolling` itself. No library change.
- D51 (2026-10-25, M8b-s3 builder; refines SPEC S7 for the scaling header) A resize (rotation, a `size` or `.fit` change) keeps the
  header's place: `o′ ≤ 0` (rest, a pull, a refresh hold) is kept, inside the band the collapse progress (`o′ = p · band_new`), and a
  collapsed header stays collapsed with the visible centre BELOW its minimum height preserved. Carried by the M5 intent
  (`ResizeIntent.header`, `ResizeCommit.Snapshot.header`, interpolated with the drawn size), so the transform effect realises it per
  frame and the sticky intent restores it exactly. The M5 header term is `h − R` (the resting height is in `adjustedContentInset.top`
  since M8b-3), negative while collapsed; `ScrollMetrics.headerObscured` is not used by the header (M9 reads `HeaderMath.obscuredDelta`).
  The user may veto: the alternative (centre rule everywhere) moves the header's progress on every rotation.
- D59 (2026-10-25, user, M8b-s3; numbered at the merge 2026-10-27, cited as D52 on the M8b-3 branch, which collided with
  DBG-s9) Header overflow policy `ZTronHeaderOverflow` on `withScalingHeader`: `.uncapped` (default: the size's own resting height,
  even taller than the container, so the content starts below the screen), `.capped(fraction:)` (at most that fraction of the
  container's height) and `.refit` (`.aspectRatio(r)` becomes the aspect fit inside `W × H`, `.fixed` / `.fit` limited to `H`);
  `min` is limited the same way. Resolved against the container below the adjusted safe area of each orientation, inside the same
  resize commit. Code: `ScalingHeader/HeaderTypes.swift`, `HeaderMath.swift`; tests `HeaderMathTests`, `HeaderResizeTests`.
- D61 (2026-10-26, user, M8b seamless header; numbered 2026-10-27) `.preserve` reverses A1: under a pull past the top the header
  moves down with the content at its resting height (no gap between header and content; the gap, and a `.preserve` refresh
  indicator, open above it). Since D65 this pull is the opt-in `ZTronHeaderPullBehavior.followContent`; the default `.openGap`
  is A1's still header again. `withScalingHeader(…, background: ZTronHeaderBackground? = nil)` wraps the header content in a container
  that fills the live frame in every animation: `.ambientBlur(radius:)` (a blurred, scaled-to-fill second instance of the header; its
  body runs per cold change, its readers are cold), `.frostedGlass(radius:)` (the system Material closest to the radius, approximate),
  `.color(_:)`, `.view { }`. Code: `ScalingHeader/HeaderTypes.swift`, `HeaderFrameModifier.swift`; SPEC S10.
- D62 (2026-10-27, lead, M8b-s4…s6; requirement: user 2026-10-26, "mission critical") Seamless scaling header: its frame comes from
  layout (`HeaderSlotLayout` on 16+, iOS 13 modifiers on 15/16), `h = (1 − p)·R(W, H) + p·min + stretch`, with `R(W, H)` and the D59
  policy resolved by layout against its slot (proposed between the safe areas) exactly as by the state, and `p` / stretch / the
  `.preserve` translation bit-stable across the unanimated resize commit; rigid layer groups (`geometryGroup` 17+, `compositingGroup`
  on 15/16 only with a header, latched) make system rotations follow Core Animation; `.fit` measurements are adopted in the viewport
  commit or in the transaction of the change that caused them; the refresh indicator is drawn at the presented geometry during a
  resize; the M5 resize progress is no longer clamped (spring overshoot, additive retargets) and a safe-area-only step shifts the open
  transition. Rejected after measuring: a render-time mask edge (spike B, `spike/seam-b-render-mask`: masks sticky overlays) and the
  state-driven height (one-frame jumps of 35–90 pt). Spikes A / C: `spike/seam-a-layout-header`, `spike/seam-c-rigid-group`. Limits: open item 15.
- D63 (2026-10-27, review d16 fixer; USER RULING 2026-11-02: an option, not a yes/no: an enum parameter of `withScalingHeader` whose default is this behaviour; open item 15 (a)) Under a scaling header, content smaller than the
  viewport is top-aligned vertically (horizontal alignment kept), whatever `defaultScrollAnchor(_:for: .alignment)` or the zoom
  default says, so it starts at the header's bottom edge (centred, it sat 119 pt below the header). One computed
  `ZTronScrollState.contentAlignment` feeds ContentTransform, ResizeMath and RefreshMath. SPEC S6 / S10 "Content that fits".
- D64 (2026-10-27, lead; clarifies D59, whose container is "below the adjusted safe area of each orientation") The overflow
  container excludes the keyboard: the `.capped` fraction, `.refit`'s `H`, the `.fixed` / `.fit` limit and the `min` limit are resolved
  against the region between the safe areas WITHOUT the keyboard's part of the bottom one, so the system keyboard never changes `R`
  or `min` and there is no header animation to match (before: landscape `.capped(0.5)` R 191 -> 89 with the keyboard up; its
  dismissal animated the header's slot in the keyboard's animation, which never reaches the container's `.transaction` hook, while
  the content's inset landed at once: an 85-95 pt gap closing over ~30 frames, 27.0). The content's adjusted inset still includes
  the keyboard (it scrolls above it; S8 unchanged); app-provided safe areas (`.safeAreaInset`, bars) still count (their animated
  path is drawn in the turn's animation since eebb2a4). Mechanism: the header's slot also ignores the `.keyboard` region on the
  bottom edge; a cold zero-height probe on the container's bottom edge ignores the same region, so its height is the keyboard's
  extension above the keyboard-free safe area (`ScrollMetrics.keyboardExtension`, 0 without a keyboard), recorded from its own
  layout pass on 16+ (`KeyboardProbeLayout`: a geometry action of its own reached the state after the viewport's on 27.0) and
  carried by the viewport preference on 15 / forced; `HeaderMath.containerHeight` gives it back. With an engaged limit the header
  can be taller than the region above the keyboard (landscape `.capped(0.5)`: 191 pt over 178 pt): it collapses as the content
  scrolls. Code: `Render/ViewportSpaces.swift`, `ZTronScrollView.swift`, `ScalingHeader/HeaderMath.swift`; tests `HeaderKeyboardTests`,
  `HeaderMathTests`; seam lab `kbreal` / `kbrotate`; SPEC S10 "Overflow".
- D65 (2026-10-27, user: "I would like the scaling header (open gap / follow content) to become a viewmodifier that defaults to
  .openGap") The pull of a `.preserve` scaling header is a setting, `public enum ZTronHeaderPullBehavior: Hashable, Sendable {
  case openGap, followContent }`, default `.openGap`: the environment twin `View.ztronScalingHeaderPullBehavior(_:)` (every
  `ZTronScrollView` below it; it travels in `ztronScrollConfig.headerPull`, the innermost twin wins) and the member
  `ZTronScrollView.scalingHeaderPullBehavior(_:)` (wins; order-independent with `withScalingHeader`, which stays member-only).
  `.openGap` restores the pre-D61 math (bd6ee6a^): the header stays still at its resting place and height (translation 0), the
  gap opens between its bottom edge and the content's top (`HeaderMath.gapBelow`, pre-D61 `contentGap`), the `.preserve` top
  refresh indicator sits there at the plain base `aci.top − hold` (`refreshTop` nil; it follows the inset in a resize,
  `RefreshResizeEffect` `baseFollowsInset`), `obscuredDelta` is `h − R` (0 under a pull: the indicators' track starts at the
  still header's bottom). `.followContent` is D61 unchanged. `.stretch` ignores the setting; a banner (no vertical axis) is
  unaffected (it keeps D61's translation, reachable only through D15's zoomed vertical pan). Mechanism: the container's body,
  which already reads `envConfig` for the other config twins (a View body, not a modifier returning bare content), resolves
  member, else twin, else `.openGap` into `HeaderSizing.pull` → `HeaderMetrics.pull`, so a change is a cold spec change
  (`headerSpecChanged()` through `onChangeCompat(of: sizing)`): no content body runs (the header builder runs once, as for any
  container re-evaluation, R7), and during a live pull the header takes the new mode's place in that update (animated if the
  change is). Both header paths read `HeaderLiveInput.translation` (16+ `HeaderSlotLayout` placement, 15/16 `HeaderTranslation`);
  with `.openGap` it is always 0, so the live input under a pull differs from the rest's in `o′` only (no per-frame cost, D62
  bit-stability untouched); background and fade are inside the framed stack in both modes. Code: `ScalingHeader/HeaderTypes.swift`,
  `HeaderMath.swift`, `HeaderSpec.swift`, `ScalingHeaderAPI.swift`, `Modifiers/ScrollConfigTwins.swift`, `ZTronScrollView.swift`;
  tests `HeaderMathTests`, `HeaderInsetConsumerTests`, `HeaderLayoutFrameTests`, `HeaderPullBehaviorTests`, `HeaderUITests`
  (`testProfileOpenGapHeaderStaysStillUnderAPull`; the D61 test runs with `-ZTronHeaderPull followContent`); demo
  `-ZTronHeaderPull`, seam lab `-ZTronSeamPull` (`opengap` / `follow`, `analyze.py --open-gap pull|hold`); SPEC S10. Measured
  (27.0, 17.5, 27.0 forced; pull, pull + refresh hold + end, rotation during a hold, snap, `withAnimation` scroll through the band,
  `.ambientBlur` pull, `.stretch` pull, both modes): `.openGap` header still under the pull (header bottom and height within 0.5 pt
  of rest, gap − pull within 0.33 pt), every other seam within 0.67 pt, lateral within 0.17 pt, no one-frame step above 0.25;
  limits: open item 18.
- D66 (2026-10-28, lead; open item 20) **SUPERSEDED 2026-11-04 by D80 (M8b-s8 s4): `RefreshResizeReveal`, its `reveal` input,
  the boxes' gate and the note `refresh.d66` are deleted; kept here as the record of why.** On iOS 15–16 (and the forced fallbacks) a custom refresh indicator in a view WITHOUT a
  scaling header stays ungrouped, which keeps its blend modes (final check of D65), so SwiftUI keeps no layer for it off the screen
  and a rotation or resize that takes its gap off the screen and back drew it over the content. On that path, while a resize is open
  and the indicator had no visible extent when it began, it is drawn at opacity 0: no group, no identity change, no body run (opacity
  only, `RefreshResizeReveal` in `RefreshPlacementEffect`). Amended by measurement (the builder, same day):
  "until the resize closes, then show it" changed nothing in a rotation (the resize watch closes one run-loop turn into it,
  M5-s2, while Core Animation runs the rotation; logged: hidden, then shown 1 ms later: top 10 / leading 15 frames over the content)
  and hid the indicator through a `withAnimation` resize that open item 21 draws in place (height 0.4 and back: 16 frames missing).
  So it is shown at once when the resize is drawn frame by frame (`phase == .animating` while open), and a resize that closes
  undrawn (a rotation) shows it in a 0.1 s animation of its own (opacity 0 for 85 % of it), set by `.transaction` (the close is
  written with `disablesAnimations`, which ignored `.animation(_:value:)` and a delayed opacity animation). Measured, forced lane,
  headerless hold: rotations 0 frames over the content, the missing frames those it already had on the way out (a longer reveal
  only added missing frames: 0.3 s 43 / 38, 0.6 s 63 / 61 for top / leading). Code `Refresh/RefreshIndicators.swift`; test
  `RefreshIndicatorTests.aResizeThatBeganWithNothingVisibleHidesItUntilItIsDrawnFrameByFrameOrOver`; SPEC S10 "15–16 layer groups".
  Amended 2026-11-01 (review of item 21 follow-ups, 18620ed; the semantics above unchanged, only the reveal's curve): the 0.1 s
  reveal was drawn over the content. SwiftUI animates the values an Animatable modifier's body derives (its inner opacity)
  with the transaction's animation, delay included, so the 85 % hold was a 0.1 s fade from ~0.18 s into the 0.3 s rotation
  (forced leading: 4 frames at 33-82 % opacity over the content, invisible to the opaque-only `holdgap.py` of the time). The
  reveal is now plain opacity with `RefreshResizeReveal.afterTransition` (`.linear(duration: 0.15).delay(0.3)`, set by the
  same `.transaction`; the transaction fires 1 ms into the resize, an iPhone rotation lasts 0.3 s): it fades in once the
  rotation has landed the content. The gate reads the boxes' latched group decision (`RefreshGroupLatched`, the `GroupLatch`
  of the group itself) instead of computing it live. Forced headerless rotations (4 edges): 0 frames over, translucent
  included, 0 off; missing 23-30 (opaque 0.17-0.18 s after the rotation lands; delay 0.4: 27-43). Test
  `RefreshIndicatorLayerTests.theFifteenIndicatorGroupIsOnlyUnderAHeader` (gate note `refresh.d66`).
- D68 (2026-11-01, user request 2026-11-01; lead decisions 2026-11-01; built 2026-11-02, M8b-s7) Scaling-header collapse
  modes: `withScalingHeader(size:collapse:pull:snap:fade:background:overflow:header:)`, `collapse: ZTronHeaderCollapseBehavior =
  .compress` (a struct: `.compress`, `.slideBehind` = parallax 0.5, `.slideBehind(parallax: CGFloat = 0.5, backdrop: Color? =
  nil)`, parallax clamped to 0…1, NaN → 0.5). `.slideBehind` keeps the resting height `R`, is drawn BEHIND the content (the
  container's always-present `.background(alignment: .top)` slot beside the `.compress` overlay slot, both after
  `.ignoresSafeArea` with the same safe-area pair) and moves up by `k · c`; band `R` (`min` ignored), progress / snap positions
  = the covered fraction; `backdrop:` = a color behind the content in its own space (nil → `Color.clear`, structure fixed);
  clipped at the scroll view's frame, not at `top0`; touches reach the uncovered band; a runtime mode switch re-installs the
  header (`@State` reset, accepted); a header change that keeps the insets but changes the band keeps the progress. 16+
  `HeaderSlotLayout` places at `minY + t_g − k·p·h`, 15 / forced `HeaderTranslation` is a `GeometryEffect` (same formula from its
  size). SPEC S10 "Collapse (D68)". Final (closer, 2026-11-02): built, reviewed (correctness + seamless), fixed in two rounds and
  re-checked twice; review C-RC-1 (doc comment) and C-RC-3 (collapse-aware DEBUG note) fixed, C-RC-2 (banners under D15's zoomed
  pan are covered) in SPEC S10; limits: open item 29 (15–16 blend modes), S-RS-2 (item 15 (b), the same under `.compress`). Not
  merged into main.
- D69 (2026-11-01, user request 2026-11-01, built 2026-11-01, M8b-s7) `pull:` (the former `scalingBehavior:`, same type
  `ZTronHeaderScalingBehavior`; the old label is a deprecated overload WITHOUT a default that forwards to `pull:`, renamed to the
  new member without `collapse:` so the fix-it maps the label) and `.stretch` = a render-time scale: the layout height never
  includes the stretch (`liveHeight`, `stateHeight`, `HeaderFallbackPlan`), the leaf draws the framed stack through
  `HeaderStretchEffect` (`GeometryEffect`, `s = (h + g)/h` from its own size, anchored top-centre) and clips it with
  `HeaderStretchClip` (`W × h·s`, `Path(rect)`), Animatable on `o′`. Replaces the relayout growth, which left an aspect-fit image
  unchanged (the user's banner never grew). `ZTronHeaderGeometry.height` is the drawn height; readers inside the header are scaled.
  Limits: text / vector art blur while pulled (open item 28), +0.125 pt in-motion bias at a non-integer `R` (accepted).
  SPEC S10 "Pull `.stretch` as a scale (D69)". Refresh under `.stretch` (fixer rounds 1–2, 2c6bba8 / e0d2a8b; SPEC S10 "Refresh
  with the header"): a hold's indicator (not an `overlay:` refresher) is drawn only over the stretched band, on its far end (the
  content's top), and goes up with the content when the hold is scrolled away (S-RS-1, HIGH, pre-existing since M8b-3, and item 30:
  168–275 → 0 frames over the content on 27.0 / 17.5 / forced); a `.system` spinner is centred in the band (`min(s, L)/2`, the
  gap's place) while refreshing and retracting (R1-RC1-1). Final (closer, 2026-11-02): open items 28 (text blur), 31 and 32 (the
  `.system` spinner's steps at a low trigger and at a re-grab during its retraction) wait on the user. Not merged into main.
- D70 (2026-11-01, user request 2026-11-01 "rest + per-direction, crossfaded", built 2026-11-02, M8b-s7) Split fade:
  `ZTronHeaderFade { rest, collapse, pull: Gradient? }`, `Gradient.linear(to:from:)` (start clamped), `init(rest:collapse:pull:)`,
  `.linear(to:from:)` = the same gradient in every state. Weights collapse `p`, pull `min(1, g / (R/2))` with `R` the stack's
  layout height (follows an animated resize); one gradient for one colour (stops at the union of the starts: exact), the
  over-operator pair with 8 cosine-spaced interior stops for two; `nil` = no fade in that state; `start` 1 = no visible fade. Drawn
  per frame by `HeaderFadeOverlay` in the header's leaf before the stretch effect (it stretches / moves with the header); the
  cold host fade is gone; the pull rides the live input only when `pull != rest` (`HeaderLiveInput.geometry` strips it for the
  layout). SPEC S10 `fade:` paragraph. Final (closer, 2026-11-02): no review finding; design risk 4 (gradient lag) none on 27.0 /
  17.5 / forced (opacity error ≤ 0.023, steps equal the model within 0.01); the resize step found in step 5 fixed (c0a3342). Not
  merged into main.
- D76 (user, 2026-11-02, on the M8b-s8 i28 design) `.stretch`'s header content is an OPTION, not a look change: an enum
  parameter of `withScalingHeader` (beside D75's), default `.keepTextMagnified` (the user's name) = D69's look, the whole header
  (text, symbols, controls, images) magnified by `s` while pulled. The other case (name proposed by the batch) is the i28 design:
  the stack laid out at `(W·s, h_L·s)`, top-centred and clipped, so text keeps its point size and stays crisp while the aspect-fit
  image grows exactly as with D69. The default must still be crisp: open item 28 stays a FIX for `.keepTextMagnified`. The i28
  designer found no pure-SwiftUI lever that re-rasterizes a magnified leaf (group changes, `\.displayScale`, `drawingGroup`
  variants; `drawingGroup` draws platform views as placeholders, which D74's rule refuses). So workflow `d76-magnified-eval`
  evaluates pure SwiftUI once more, then a scoped UIKit raster path (D31's pattern: active only for `.stretch` +
  `.keepTextMagnified` while pulled, 100 % line coverage, capability + force flag, `scripts/check-uikit-scope.sh`). SPEC S2 / S16
  and the CLAUDE.md non-negotiables change only after the user accepts that evaluated design. Docs: the i28 design (grow) and
  `d76-magnified.md` (evaluation), committed under `docs/design/` by the batch.
  **ACCEPTED (user, 2026-11-03): the crisp path is the scoped UIKit raster engine.**
  - Where: `Sources/ZTronScrollView/ScalingHeader/UIKit/`.
  - What it does: while the header is drawn magnified, its drawn layers get `contentsScale` = native·s and its platform views
    `contentScaleFactor` = native·s; every value is restored exactly at rest.
  - Gating: capability `.headerRasterDensity`, DEBUG flag `-ZTronForceRasterDensityOff`, 100 % line coverage and the scope gate.
  - Measured: text goes from ×1.37–1.79 of native to ×0.89–1.04; 0 px at rest on 27.0.
  - Rule text: `d76-magnified.md` §5, with §11.5's repairs. M8b-s9 applies it as one amendment together with D77′'s probe.
  - §11's open gaps are build acceptance items, not limits:
    - the probes add nothing to the accessibility tree;
    - A1: inside native text's own ±0.12 pt envelope at every size and frame;
    - A9 counts the redraw;
    - 17.5 is 0 px at rest after a release.
  **16+ BUILT (2026-11-07, M8b-s8 s6, 905177c + 90313c2, handoff `docs/progress/M8b-s8-s6.md`):** the API is
  `withScalingHeader(…, overflow:, stretchContent: ZTronHeaderStretchContent = .keepTextMagnified, header:)`.
  - `.keepTextMagnified` is D69 bit for bit: the hosted layer trees and the seam-lab PNGs match the before build.
  - `.keepTextSize` grows the layout by the laid-out share `m` (`AnimatablePair(o′, m)` on five modifiers), with a clip
    inset snapped to the pixel grid. Its text edges match rest at a ratio of 1.000.
  - A switch morphs inside the frame. Every seam-lab row passes on 3 lanes.
  - The 15 path draws both cases as D69 until s7 (C14).
  **15–16 BUILT (2026-11-07, M8b-s8 s7, f4eccdc + da40ef5, handoff `docs/progress/M8b-s8-s7.md`):** C14's stopgap is gone; the
  fallback frame lays the stack out at the grown slot `(W · s_l, h + g_l)` (a negative side padding lets it overhang, the clip
  cuts it). A pulled `.fit` box is height-fit at the committed `R` and measured on its layout box at the grown width (`N(W)`
  exact, as 16+), so content and Dynamic Type changes in a hold relayout in the same pass (C7: no noteBox skip, no adoption
  at release; C18: the measuring pass re-arms on Dynamic Type only before the first metrics, the box covers it after).
  Forced lane: `.keepTextSize` text edges ×1.000 and box = rest; `.keepTextMagnified` pixel-identical to the s6 (D69) shots.
  A resize's layout pass while pulled (animated width, rotation) takes the D78 rest box, width-fit, and proposes the stack
  the grown rect around it through negative paddings (`g_l` below, `g_l·W/(2(N′ − m′))` per side, `N′` predicted from the
  committed pair, 802537f): the forced `fit-rest-stretch-width-hold-ksize` row read a 90 pt seam and a 159 pt lateral step
  with the pulled plan alone, 0.50 / 0.34 / 0.13 after. Demo `stretchContent:` picker + 3 HeaderUITests (19/19 × 3 lanes).
  OPEN: item 43, the inner stack is drawn final from the viewport commit inside an app-animated resize (27.0 runtime, forced).
  **Final (M8b-s8 closer, 2026-11-09): BUILT** as ruled: `stretchContent: ZTronHeaderStretchContent = .keepTextMagnified`, right
  after `fittingContent:`; `.keepTextMagnified` = D69 bit for bit on both paths, `.keepTextSize` = the grow case on both paths (item
  28's grow case FIXED: text edge ratio 1.000 against rest on 27.0 / 17.5 / forced, before 1.25× on 17.5 and 1.8× on 27.0 and
  forced at s = 1.25); a switch costs one `header.builder` run and is seamless (R8, mixseq). The mechanism (laid-out share `m`,
  magnified share `g_s = g − m·g`) leaves `g_s` as the attachment point of the crisp path, so M8b-s9 adds it with no API change.
  Item 28 for `.keepTextMagnified` (the blur) is scheduled in M8b-s9, not a finding of this batch. Open under it: 43, 46.
- D77 (user, 2026-11-03, on the M8b-s8 i29 design) Item 29 takes the PUBLIC route (the design's D77′): on the 15–16 path one
  layer group G around the content and the `.slideBehind` slot, plus a 0 × 0 `UIViewRepresentable` probe that turns off the public
  `allowsGroupOpacity` on G's layer and on the header's group. It fixes item 29 and makes 15–16 fades equal 17+. G moves every
  content leaf per frame (+1.1–1.5 ms per step at 100 rows, +11–15 ms at 1 000–1 500 non-lazy rows, 27.0 sim under load,
  i29 §6.5), accepted with the route. NOT built: route P (the probe also turns off the PRIVATE `allowsGroupBlending` by key;
  15–16 equals 17+ in every pixel at no per-frame cost; App Review 2.5.1 risk for every linking app). By this ruling the three
  pre-existing 15–16 blend differences only P closes stay (a content blend against what is behind the scroll view, a header's
  own blend, an indicator's blend under a header): a recorded decision, not a known limit. The user asked that route P be
  DOCUMENTED for a future switch: mechanism, measurements, spike patch and switch steps go into the repo
  (`docs/design/D77-route-P.md`, the patch under `docs/design/spikes/`), and SPEC S10 points to it. The probe needs the S16 /
  CLAUDE.md scoped-UIKit exception (accepted with the route; verbatim text written by the build batch). Built in M8b-s9 after
  M8b-s8 closes, together with D76's crisp `.keepTextMagnified` if the user accepts that design; then the custom headerless
  indicator is grouped (i29 §5.5) to close item 27's 15–16 rotation-start residual.
- D79 (2026-11-04, M8b-s8 s3, open item 33 and item 32 during a reset; design `docs/design/M8b-s8-refresh-27-31-32-33.md`
  §2) A touch catches the content where it is DRAWN while the library's own SwiftUI animation draws it away from the model
  (the D39 reset `resetAnimation: .swiftUI`: the model is at rest at once, SwiftUI interpolates the content's transform, the
  refresh placement and the header's six effects).
  - The window: `noteSwiftUIDrawnMotion()` opens it before the two D39 `withAnimation` calls (RefreshCoordinator `apply`,
    `closeHold`). Any intervention, motion, transaction token, resize, tracking or zoom closes it, and so does the probe
    reading the model (within 0.5 pt). `drawnAway()` = the probe's drawn offset and zoom while it is open.
  - The catch is at TOUCH-DOWN (`.catchMotion`: the pan and pinch environments count a drawn-away state as moving):
    `interrupt(catching: true)` writes the drawn offset and zoom unanimated and takes the pin's number AFTER the write (on
    the channel path a host body runs synchronously at the write's will-change: a pin taken before it pinned the pre-catch
    model, forced −288.12 drawn for −313.28). 17.x delivers the synthesized touch-down and the recognition in one `handle()`
    call: the session is rebased on the caught presentation and the tail's `.setOffset` replaced. A pinch catch re-arms the
    pinch session on the caught, un-banded presentation (`PinchSession.rearm`).
  - Not at the drag's recognition (tried first, measured failing on 27.0): the touch-down's `.idle → .tracking` turns off
    TransformHost's pixel snap, an unanimated 1/8 pt step that cancels SwiftUI's reset under the finger on 18+ (the drag then
    began from the model), and the refresh engine's touch-down re-grab saw pull 0 and dropped the spinner look.
  - A caught touch that lifts without a drag springs content beyond its bounds back (`endCaughtTouch`), as UIKit; this also
    fixes a tap on a clock-driven bounce, which left the content overscrolled (pre-existing).
  - 17+ (`ZTronCapability.customAnimation`): the reset's animation is wrapped (`CatchableResetAnimation`, delegating to the
    base); the catch cuts its token, so from the next frame SwiftUI drops the rest of the reset. Measured on 17.5 without it:
    SwiftUI keeps the rest through the unanimated write and adds it (the header's effects 2.7 s past a catch of a 4 s reset),
    and an app's animation of the same inputs in that time was drawn at its final value under the pin (`cinset40`: the
    header 41 pt in one frame). With it every pin ends at the next update. 27.0 ends the animation at the write itself.
  - The pin (`Render/CatchPin.swift`, one latch per effect and catch): every effect that follows the offset
    (`ContentTransform`, `RefreshPlacementEffect`, the header's six) draws its model value until its own interpolation
    reaches it. The only mechanism on 15–16 and the forced lane; a one-update guard on 17+. Any future offset-animatable
    effect must read the pin, or a path that keeps the rest draws it over its neighbours again.
  - C17: DEBUG events only (window open / close, `catch drawn`, `pin start` / `pin end`, the content's first drawn offset).
- D80 (2026-11-04, M8b-s8 s4, open item 27; design `docs/design/M8b-s8-refresh-27-31-32-33.md` §5.2; supersedes D66) On the
  path without layer groups (15–16, the forced fallbacks: `!state.usesGeometryGroup`) a GAP refresh indicator without a layer
  group (the latched kind `.none`: a custom indicator, no scaling header, D65) is drawn in a slot BEHIND the content:
  `ScrollContainer` adds `.background(RefreshOverlay(…, layer: .behind).ignoresSafeArea(.all, edges:))` right after the
  transform host, in the viewport's own frame like the front slot. Whatever Core Animation draws in a system rotation, the
  content hides it until it has slid away, and an instant resize draws it at once in its place, as 17+ (UIKit's
  `UIRefreshControl` is the scroll view's lowest subview too). Nothing is hidden, so no resize has to be told apart (D66's
  premise: nothing pure-SwiftUI tells a rotation from an instant resize).
  - One coordinator: `RefreshHolder` is `ScrollContainer`'s `@StateObject`, passed to both slots. The front slot keeps what
    must exist once (the `onAppear` wiring: specs, `pan.refresh`, announcements, reach watchers; `cancelAll` on disappear;
    the accessibility elements; the haptic). The behind host (`RefreshIndicatorsHost(layer: .behind)`, hit testing off) lays
    out the leaves only and never reads `pan.refresh`. 17+ and the preferred path build the same tree as before (no slot).
  - Which slot draws: `RefreshLayerMath.draws(layer:kind:overlay:)` = `(kind == .none && !overlay) == (layer == .behind)`
    (pure), on the kind `RefreshGroupLatched` latches at the boxes' first frame and keeps while they exist (the hold, its
    retraction). Both slots carry the leaf on that path and exactly one draws; a header installed or the indicator swapped
    during a hold changes neither slot nor identity until the boxes are gone. An overlay indicator (`overlay:`, the
    `.stretch` band) floats over the content by design and stays in front (a placement that becomes an overlay's during a
    hold moves to the front slot: a new view there on 15–16). DEBUG: note `refresh.slot`, counters `refresh.leaf.front` /
    `refresh.leaf.behind`, `refresh.host.behind.body`.
  - Two leaves per edge on that path (29857c0, found by the forced `RefreshUITests`): what must happen once per switch is the
    front leaf's (the look switch's DEBUG trace, `RefreshLookSwitch.look(trace:)`), and each placement effect keeps its own
    D79 pin latch (`CatchPin.Key.refreshBehind`), so the slot that does not draw never ends the drawn one's pin.
  - Blend modes: behind the content the indicator composites with what is behind the scroll view, which is what the gap
    shows in front too (the content is not under the gap): D65's blend fidelity kept.
  - Not built (plan C9): the `fallbackLayer:` option of design §5.3. D77 groups the custom headerless indicator in M8b-s9
    (the probe keeps its blend modes), which closes item 27's rotation-start residual on 15–16.
  - Measured: forced, `holdgap.py`, 6b00454 → 5323f20 (table in `docs/progress/M8b-s8-s4.md`): an instant resize 26
    frames missing → 0 (`clearrow` 29 → 0, 0 seen through); rotations: 0 missing after the rotation's end (was 10–13), 0 over,
    the start unchanged within a frame (top 7, leading 4 + 4, trailing 4 + 5, bottom 8), the top's return 5 → 1
    (`clearrow` 4 → 2), leading / trailing 3 frames off at the end (≤ 12.3 pt: created at its final place in the viewport's
    frame, it follows the window's edge while it settles), leading `clearrow` 1 frame seen through the clear row at that
    moment, bottom 3 frames off at the end (186–207 pt from the forced content's edge, which lags 180 pt and lands in one
    frame there, before and after: the headerless content's own 15–16 rotation). Overlay rows drawn in every frame (62/62,
    112/112, largest step 0.10 of the travel); animated width and height 0.4, a fling during a hold, a catch of a headerless
    hold's reset (94/94 in place) and the header holds unchanged (0 over); 27.0 preferred and 17.5 unchanged; s1's and s3's
    key scenarios unchanged (s3's on forced too). The residual is item 27's (ruled, M8b-s9).
  - Unit tests that need a hold's retraction to END must drive the coordinator's `schedule` from the run loop (a `Timer`):
    GCD's main queue never runs inside a synchronous main-actor test's `pump`, so the retraction heartbeat
    (`DispatchQueue.main.asyncAfter`) never fired and the boxes never ended (`.retracting` at progress 0.6 for 4 s, at
    6b00454 too). Not a library defect.
- D75 (user ruling 2026-11-02, open item 15 (a); design `docs/design/M8b-s8-d75-short-content.md`) What a scaling header does
  with content that fits is an OPTION: `withScalingHeader(…, overflow:, fittingContent: ZTronHeaderFittingContent = .topAligned,
  stretchContent:, header:)`; `.topAligned` = D63 (the default), `.headerPinned` (content keeps its `.alignment` anchor, header at
  rest, the gap between them), `.headerFollows` (the header rides on the content's top, lift `L = slack·a`; `.stretch` grows by
  `L` at rest). **API, alignment, shape BUILT (2026-11-08, M8b-s8 s8, 2db4012 + e03fc97 + b527241, handoff `docs/progress/M8b-s8-s8.md`):**
  - The alignment is a published value (`ScrollMetrics.alignment`: content anchor + `liftY`), written by `alignmentChanged()` in
    the animation of its turn (an alignment ticket under the container's `.transaction` hook carries option changes).
  - The content's shape (size, alignment, lift) is an animatable attribute of its own (`ContentShapeShift`, Render/ContentShape.swift)
    beside `ContentTransform`, so the finger's and the clock's unanimated offset writes never cancel it (27.0 R6).
  - `setContentSize` adopts the animation of its turn (the container's and the content's `.transaction` hooks): the pad and the
    keep / clamp offset move on the change's curve, the clamp is catchable (D79), the shape is not pinned (C10); the metrics
    publish takes that animation's plain curve when the pad moves, and goes out inside the clamp's catchable write when only
    the offset moves (the 15–16 header reads both; two animations for it in one turn drop frames: e03fc97, b527241).
  - Measured: the shrink-at-the-bottom clamp 142 / 161 / 142 pt in one frame → 26–27 frames, 0.057 per 60 Hz frame, seam ≤ 0.167
    on 27.0 / 17.5 / forced; option change 30 frames 0.059 with the header still; counters: option change content.body 0,
    header.builder +1. `.headerFollows` draws as `.headerPinned` until s9 (lift, `liftY` already published) and s10 (stretch).
  **Lift BUILT (2026-11-08, M8b-s8 s9, 9ebe1bd … 7f57020, handoff `docs/progress/M8b-s8-s9.md`):**
  - `HeaderLift.swift`: `HeaderLiftBase` (TransformVector, catch-pinned `.lift(slot)`) + `HeaderLiftShift` (ContentShape)
    evaluate `ContentTransform.resolved` with alignment `(0, liftY)`, the content's pad term for term; `HeaderLiftHost` hot
    leaf on both header slots and the top refresh indicator (no wrapper, no preference, S4 kept). `HeaderMath.lift`;
    `obscuredDelta` + L; `ZTronHeaderGeometry.lift` and the reader report the drawn header.
  - R2: the slot sits between the safe areas, so `LiftSpan` / `LiftTrack` rebuild the content's viewport from the drawn
    slot height along `ResizeCommit.previous → current`; a safe-area step shifts each track by its own step (bottom-pinned
    height04: lift error 15.8 → 0.167).
  - Inset-only viewport changes that move aligned fitting content follow the turn's animation (kbfake: 75 pt in one frame
    → 70 frames 0.027). K2 `KeyboardInsetFollow` (`.interpolatingSpring(mass: 3, stiffness: 1000, damping: 500)`) only when
    a keyboard HIDES with no transaction: a shown keyboard's report lands in UIKit's keyboard animation block, which Core
    Animation interpolates; K2 on show put the header 43 pt (27.0) / 70 pt (17.5) ahead of the content (90ce814 → 99402c8).
  - Key 17.5 `fixed-rest-preserve-rows-rows5-rowsto10-acenter-ffollows`: rest gap 69.3 (79.2 on 27.0 / forced) → seam
    ≤ 0.333, 14 frames ≤ 0.115, 3 lanes; rotate / width / height04 / kbfake / kbreal ≤ 0.67, lateral ≤ 0.28.
  - Re-run after D71 merges: `pull-…-ffollows-hold-opengap` (−30 pt one-frame step at the hold start = D71's hold·a),
    `hold-follow`, `hold-hoverlay` (3 lanes), `pull-…-ffollows-slide-hold-opengap`.
  **Stretch BUILT except rotation (2026-11-08, M8b-s8 s10, a24ac2c … f0e6d31; open item 46):**
  - `.headerFollows` + `.stretch` on content that fits grows by `L` in both D76 cases: the header geometry is evaluated at
    `o″ = o′ − L` (`HeaderLiveInput.lift`, `lifted(_:)`, `relifted(_:)`): `R + L` at rest, `R + L + g` pulled, compression
    only after the content moved up by `L`; `.keepTextMagnified` scales by `(h + g + L)/h` (magnified at rest, C13 note
    on `HeaderStretchEffect` for M8b-s9: the crisp path gates on `g_s = (1 − m)(g + L) > 0`), `.keepTextSize` is laid out
    at `grownSize(W, h, g + L)`. The stack moves up by `L`, `HeaderLiftHost` moves the slot down by the exact lift: the
    bottom edge is the content's top by construction, the top edge stays where the two lifts agree.
  - `L` per frame: `HeaderStretchLiftBase` (TransformVector) + `HeaderStretchLiftShift` (ContentShape), Animatable
    carriers around the frame chain (`HeaderFrameChain`) at the committed viewport, mirroring `HeaderLiftHost`'s reads
    (offset snapped at idle, `.headerLift` catch-pin key). Never layout-interpolated.
  - E1: a lift that steps inside an animated update (a hold's release re-splits the lift's two attributes, 94 + 0 →
    0 + 119) is applied with the chain's transaction animation removed (`HeaderStretchLiftMemo`); otherwise 16+'s slot
    placement and the `.keepTextSize` growth (15: the grown frame) were layout-animated: top edge +25 pt, seam −30 pt
    (hosted 27.0, both paths). Skipped when the committed viewport changed (a resize).
  - The render-time consumers (scale, clip, fade, 15's translation) carry `L` in their animatable data (`effectData`).
  - `ZTronHeaderGeometry` reports `L + g` as `stretch`, `lift` 0. Demo page `-ZTronScreen shortContent` (375ac43).
  - Measured (seam lab, 27.0 / 17.5 / forced, both D76 cases): rows 5 ↔ 10, pull (KEY forced: seam ≤ 0.167, 0.06 per
    vsync), hold opengap / follow / hoverlay, switch1: seam ≤ 0.5, no lateral, steps ≤ 0.21 except the hold's +30 pt
    one-frame content step (C11 / D71, the same before). **Rotation FAILS (open item 46).**
  - Fixer r1 / r2 (2026-11-09): the D79 window closes at the drawn rest (C-F1, 16e484f); `obscuredDelta` of a lifted `.stretch`
    header at `o′ − L` (C-F3, 2da5dc7); a resize's reflow moves the plain base `ScrollMetrics.shapeBase`, never the shape
    effects' animatable data (27.0 cancelled the rows animation in flight; `TurnOrigin.shapeAnimated`; R1-RC1-1–3, 5a10e38); the
    stretch lift memo strips the layout animation with `.animation(nil, value: memo.jumps)`, not a retained `.transaction`
    closure, never while a resize is open (item 47, a3f190c: lateral 155–159 → ≤ 0.67 pt on every lane).
  - **Final (M8b-s8 closer, 2026-11-09): BUILT**, signature `withScalingHeader(size:collapse:pull:snap:fade:background:overflow:
    fittingContent:stretchContent:header:)`, source-compatible (defaulted; the deprecated `scalingBehavior:` overload forwards
    `.topAligned` / `.keepTextMagnified`); names are the plan's defaults (user questions in `docs/progress/M8b-s8.md`). OPEN under
    it (FIX): 46 (rotation of a stretching `.headerFollows` header), 48 (17.5 keyboard), 49–52 (rows animation × app resize).
- D100 (user, 2026-11-09: "E se scorro verso l'alto vorrei avere la possibilità di far collassare l'header invece di ricevere un
  bounce"; design `docs/design/M8b-s8-d100-collapse-fitting.md`, from side-session designs A / B and their draft) Collapsing the
  header over content shorter than its travel is an OPTION: `withScalingHeader(…, fittingContent:, fittingScroll:
  ZTronHeaderFittingScroll = .bounce, stretchContent:, header:)`; `.bounce` = today (the native transient collapse with the
  rubber band); `.collapse` = `.collapse(rest: .nearestEnd)` / `.collapse(rest: .anywhere)`: the vertical range's end is at least
  the travel `E = band + L` (`.compress` `R − min`, `.slideBehind` `R`; `.headerFollows` consumes the lift first), the rubber band
  past it, a `.disabled` snap goes to the nearer end while `N < E` (any `snap:` wins). Mechanism: `AxisReach` in
  ZTronScrollPhysics (`AxisGeometry.reach`, `bounds` / `contentBounds`), `HeaderMath.reach(m)` derived from the committed
  metrics (never stored), a required `reach:` on `ResizeMath.geometry` (10 direct callers, `ResizeMath.resolve`'s draw clamp
  among them) + `makeZoomGeometry` (the funnel for about 30 sites) + ChromeLeaf / IndicatorMath; `.preserve`
  `.headerFollows` reuses the `.stretch` lift carriers. Content-based: reach-edge, `defaultScrollAnchor` `.initialOffset` /
  `.sizeChanges`. Reporting: `contentSize` / `contentInsets` honest, `ZTronScrollGeometry.minimum/maximumContentOffset` new.
  Cost: per frame = a long-content collapse (+ the two carriers and the frame modifier's per-frame body for `.preserve
  .headerFollows`, on long content too), ≤ native measured by T16.
  User decision 2026-11-10 ("Accept all twelve"): every recommended answer of Q1–Q12 (Q1 `L + band`, lift consumed first;
  Q2 the accessors; Q3 `.anywhere` ships; Q4 `0 < N < E` too; Q5 indicator over the grown range; Q6 `.basedOnSize` bounces;
  Q7 content-based reach-edge / anchors, `scrollTo(edge: .bottom)` to the collapsed end; Q8 (b) backdrop tail revealed by
  the collapse; Q9 no new VoiceOver actions; Q10 the name; Q11 G0 once in the UI step, docs only; Q12 D100: CONFIRM AT
  MERGE). BUILT (library, physics, unhosted + hosted tests) on `claude/d100-fitting-scroll` (from 0d796b1; handoff
  `docs/progress/D100-build.md`): full hosted 970 / 92 on 27.0 and 17.5, reds = known items 44 / 54, the load-flaky
  `anAnimatedWidthChangeAtHalfCoverKeepsTheParallax`, and (27.0 suite runs only, green alone, item-54 family)
  `HeaderFittingScrollHostedTests.endRefreshingWhileCollapsedMovesNothing` preferred `.followsUIKit`. Build choices:
  `HeaderMetrics.keepsLiftConsumed` (a `.collapse → .bounce` change away from rest keeps the `.preserve` chain consuming
  the lift until drawn `o′ ≤ 0`) and the slow path's header anchor at the drawn insets (`ResizeMath.intent(liftInsets:)`).
  Demo page (short content), `ShortCollapseUITests` (T1–T20 without T16, plus T19b and G0), T16 cost and G0 done (d100-ui, d100-ui2).
  2026-11-17 (integ-close): CONFIRMED at merge (Q12; the number is used by nothing else). `claude/d100-fitting-scroll` with
  the d100-review fixes (R1–R8, R11, R12; R9 → item 69; R13 = this merge) merged into `claude/m8b-integ-6` from 9cf8553
  (ffce28f), then HT6 (b4b451d). `.bounce` over content that fits is not a UIKit large title (G0): documented,
  the third option is item 68. Handoff `docs/progress/M8b-d100.md`; open: items 67–75.
  fittingScroll list (2026-12-10): `.bounce` (default), `.collapse` (= `rest: .nearestEnd`), `.collapse(rest: .anywhere)`,
  `.collapse(rest: .expanded)` (D108, item 68).
- D78 (2026-11-04, M8b-s8 s5, open item 15 (b); design `docs/design/M8b-s8-i15b-15path-resize.md`) The 15–16 header
  resolves its frame from its own slot, as 16+'s `HeaderSlotLayout` does, so an app-animated resize lays it out at its
  final `R(W, H)` in the animated pass (U0) and the unanimated viewport commit (U1) re-sets nothing (D51 / D62).
  - `HeaderSlotReader` (`HeaderFrameModifier.swift`): a cold `GeometryReader` around the 15 path's frame leaf (16+: a
    pass-through, the leaf keeps its `Layout`). Its closure runs when the slot's size changes (a resize's layout pass, a
    host body run), never per frame: DEBUG counter `header.slot` (+ event `slot WxH`, note `header.slot.size`): 0 while
    scrolling, collapsing, pulling; ≥ 1 per resize on 15–16, 0 on 16+. C16: the slot's `H` is the committed overflow
    container at rest (both orientations, `HeaderFallbackSlotTests`).
  - Non-`.fit` sizes: `HeaderFallbackPlan(live, slot:)` = `HeaderMath.liveHeight(width: W, containerHeight: H)` (the
    overflow limit `L(H)` = `HeaderMath.overflowLimit`, extracted from `metrics`, and `min ≥ R` at the slot).
  - `.fit`: two ideal-ratio boxes. `aspectRatio(nil, .fit)` over the stack framed at `W` (its ideal height `N(W)`), less
    `m′ = min(min, L)` (`padding(.bottom, −m′)` inside, `+m′` outside), floored at ε = 1e-9, ideal width `W / (1 − q)`
    (q ≤ 1 − 1e-6; 0 under `.slideBehind`): the inner measuring box keeps the content's ratio; the outer layout box
    clamps the ideal height at `L − m′` (at the committed viewport never below the committed `R − m′`: a runtime
    overflow change keeps the old `R` until the state commits the new one, as 16+), so it is `W` wide at
    `R = min(N, L)`. A resize's pass fits the layout box to the width; the committed viewport
    (`HeaderMath.isCommittedViewport`, shared with 16+'s `layoutResting`) fits it to the committed `R`'s live height
    (`fixedSize(horizontal:)`; the boxes' widths carry the measurement). The measuring box, proposed the layout box's
    size, reports `N(W)` unlimited through the leaf's reporter (`noteBox`, DEBUG event `box fit w|h WxH q R`), as 16+'s
    ideal-size query: the state applies the limit, so a later limit change (a runtime overflow change) resolves from the
    same stored value on both paths (with a limited report it was adopted a turn later as a content change: 160.9 →
    145.1 pt animated on 15, 145.0 at once on 16+). Rejected: the limit offered to a single box as a height proposal
    (`frame(idealHeight: (1 − q)(L − m′))`, d89c745): same layouts, but an animated narrowing that leaves the limit
    (402 → 241 pt, `.capped(0.25)`, half collapsed) drew the header at its final size from the first frame on the
    forced path (seam 29.3 pt, lateral 160.7 pt in the hosted presentation tree; 29.3 / 159.3 in the seam lab), fixed
    by 106c216; `HeaderFallbackSlotTests.aWidthChangeIsDrawnWithTheContent` samples the drawn header and content per
    frame on both paths since.
  - `HeaderMeasuringPass` (C18): re-arms on a width change only while the header has no metrics (launch); later widths
    are the box's, in the resize's own pass (a flip re-laid the header out in a later update: lateral 76 pt on 27.0). Its
    first measurement is adopted at once (`setHeaderNatural` in the preference callback): deferred to the next run-loop
    turn, the first committed frame had neither the header nor its inset on the 15 path (at 7206175 too;
    `HeaderFallbackSlotTests.everyCommittedFrameFromTheFirstHasTheHeader` samples every turn after Core Animation's
    commit; seam lab: one forced recording's first frame).
  - C7: no `noteBox` skip while pulled, no adopt-at-release; the D79 pin (`live.pinned(.headerFallback)`) is kept.
  - What this changes for 15 users: an app-animated width or height change, a rotation, a split-view resize or a
    safe-area change animates the header with the content (`.fit`, a limited `R`, `.fixed`); a header content change
    inside the band is re-measured on 15 as on 16+ (SPEC S10's documented gap removed).
  - Measured (seam lab, before 7206175 → after): table in item 15 (b) and `docs/progress/M8b-s8-s5.md`.
  - Not this mechanism: item 15 (c) (`combo`, the M5 intervention snaps the content on every lane, 16+ too).
- D16 (user, 2026-10-18) Physics and the post-rotation re-centering are generated and tested by **Fable 5.1**
  (builder agents with model fable). Re-centering ports ZTronMapKit's normalized-centre discipline
  (ContentGeometry: capture before resize, restore = centre × newContentSize − newViewport/2, clamp, centre smaller
  axes, refit on every bounds change). **Never edit /Users/admin/Documents/ZTronMapKit**; agents read only a
  read-only snapshot (scratchpad `ztronmapkit-ref/`; recreate it with `cp` + `chmod a-w` if the scratchpad is gone).
- D108 (user, 2026-11-17 ruling d76-magnified §18.11; built 2026-12-10, d100-rest-expanded) `fittingScroll: .collapse(rest: .expanded)`:
  a UIKit large title over content that fits. While a finger holds the content the travel is part of the motion range
  (`.collapse`: 1:1 through `E = band + L`, the S6 rubber band past it); at the lift it leaves the range (`ZTronScrollState.motionReach`,
  content that fits) and the release springs back like a bounce, so the header always rests expanded. Over content that
  overflows by less than `E` it is `.nearestEnd` (G0b); longer content is untouched. `.bounce` stays the default (the established
  look). Recommended `snap:` `.disabled` (the default): any `snap:` decides with its own positions inside the lifted range, which over
  content that fits is `{0}`. Mechanism and evidence: item 68, `docs/progress/M8b-rest-expanded.md`, SPEC S10.
- D109 (user, 2026-12-09, "Abbandona, tieni E, ma documenta l'esistenza di questa alternativa se un giorno dovessi riaprire") The
  async-renderer lead of D76 is dropped; E (the main-thread engine) stays: option 1 of d76-magnified §19.6. Why: the rule as written
  writes to layers SwiftUI rebuilds when the probes leave (182 of 184 magnified frames blurred), the variant that works leaves stale
  frames (first frame of fast pulls; text appearing 191, text changing 230 frames; E 0) and the 15-16 lane never leaves the main
  thread. §5.2 / §5.3 stay as written, no §19.5 delta adopted, items 98–104 parked, item 105 open. The alternative is kept for a
  reopening: d76-magnified §19.8 (ruling) and §19.9 (guide), patch and README in `docs/design/spikes/`; branches
  `claude/d76-engine-s9` (c842d8b) and `claude/spike-async-engine` (426f6a6) are local only.
- D113 (user, 2026-12-12, item 94 option B; built 2026-12-12, d100-expanded94): the question was (A) document the pairing `.collapse(rest: .expanded)` + `snap: .immediately(at: [0, 1])`, or (B) make `.expanded` imply the two-end snap over long content. The ruling, verbatim: "(B) .expanded snaps". With `fittingScroll: .collapse(rest: .expanded)` and `snap: .disabled` (the default), a release over long content (content whose own range is at least the travel) that leaves the header inside its collapse travel settles at the nearer end, expanded or collapsed, as UIKit's large title does; any other `snap:` decides, as `Rest`'s doc already says for short content; over long content `.bounce`, `.collapse` (`.nearestEnd`), `.anywhere` and the no-header path are unchanged. Following UIKit where it differs from the wording (G0c): the decision is velocity-aware with UIKit's release gate, about 250 pt/s: a slower lift is judged where the finger left and settles from rest. Mechanism: `HeaderSnapBehavior` (`gated`, `judgedAtTheLift`), `ReleasePipeline.endDrag` (zero start velocity below the gate). Evidence: item 94, `docs/progress/M8b-d100-expanded94.md`, SPEC S10.
- D114 (user, 2026-12-13, item 123 / item 83 (a)): an option change (`.collapse <-> .bounce`) adopted inside an animated resize keeps header AND content on the old picture for the whole resize; both open together at the close on the clock (design M-A1, built c8d6c61, `adoptLatches` / `resumeLatchedSwitch`). Why: "an extremely rare occurrence", so the minimal fix (no one-frame step, header and content never part) is accepted over M-A2 (unmeasured per-frame cost, more design). The alternative is kept for a reopening: `docs/design/M8b-d100-resize83.md` §11.

## Environment
Xcode 27.0 (27A266a), Swift 6.4, macOS 27, 8 cores / 24 GB (≤ 2 simulators at once). Runtimes: iOS 17.5,
18.0–18.6, 26.0–26.5, 27.0; iOS 15/16 can't run on this host. `xcodebuild` can linger after UI runs
(`pkill -f "xcodebuild.*ZTronScrollViewDemo"`). `jq` present; no xcodegen/tuist/gh/tmux.

## Cost notes (read before choosing how to work)
- Fable has its own weekly bucket, but Fable *builders* at high effort also draw on all-models: two in parallel moved
  all-models ~3 pts per 15 min (81 → 84). Design docs on Fable are cheap; run at most one Fable builder at a time.
- Sonnet builders: ~0.5–1 all-models point per part (75–145 K tokens). UI-test debugging is where sessions run long
  (M3 (b): 99 min) — enforce the 2-attempt rule and escalate to the Debugger.
- 2026-10-14: one ultracode workflow (11 Opus/Fable agents, 1.64 M tokens) used the whole remaining weekly budget.
  Don't fan out builders; follow SPEC O2/O5.
- 2026-10-20 05:00: the same session then coordinated four concurrent sessions (M6 s2, DBG-s1, M8b-1, N-b) by message and ran the integrated verification
  (2 unit + 4 demo UI runs): Fable 68% → 79%, all-models 36% → 44% in ~2 h; two runners died at the 5-hour limit. Fable is now the scarce budget: hand the
  orchestration of builds/verification to a Sonnet session and keep Fable for design and physics only. `test-runner` (haiku) may run only the four
  scripts in its definition; demo UI runs need `general-purpose` with the exact `scripts/test-demo-ui.sh` command.
- 2026-10-20: orchestrating step 3 (4 demo UI runs through test-runner subagents) + D27 + bookkeeping from the Fable M8b-s0 session with a
  ~400 K context cost Fable 49% → 68% in one evening (all-models 25% → 36%, the Sonnet M6 s1 session included). Verification-only steps
  belong in a Sonnet session; keep Fable for design and the hard physics.
- 2026-10-19: lean ultracode works: 3 sequential workflows (measure 1 agent → fix+verify 4 → follow-ups+verify 3; one
  Fable builder at a time, review and the two simulators in parallel) = all-models 7% → 10%, Fable 13% → 18%
  in ~3 h (predicted 9–11 all-models points; actual 3). One fix+verify workflow (Fable builder xhigh 38 min + Fable review + 2 Sonnet test runners,
  457 K subagent tokens) ≈ +2 all-models / +4 Fable points. Measure the event order before fixing: it cost 1 agent and
  made the fix land on the first attempt.

## Session log
| Date | Session | Work | Weekly % |
|---|---|---|---|
| 2026-10-14 | Opus 5.5 ultracode #1 | M0; MC package; M1 (workflow) | → 100% (limit hit) |
| 2026-10-18 | Opus 5.5 #2 orchestrator | recovered MC/M1; M2–M9 designs (Fable); MC spike; M2–M4 builds; M5 (a); zoomed-axes + user image demo; physics calibration (Fable); ZTronMapKit re-centering port (Fable, user tree still failing) | 72% → 88% |
| 2026-10-19 | Fable 5.1 #3 side session s3-C | criterion C: probe green (3 configs); staggered-lift fix D20 (PanCoordinator), PinchPanTests 15, ZoomUITests 7/7 ×3; user reports → D21 (pixel-rounded effect size: ContentTransform + resizeTick tolerance), D22 (zoom animation = native ease-in-out, spike `-zoomCal` calibration, ZoomTiming), D23 (hand-off overscroll), D24 (pinch overscroll rubber band, didZoom cadence kept), D25 (lift snap = trailing magnify sample, from the user's video); unit 178 on 27.0 + 17.5, physics 111; ResizeUITests 13/13 (27.0), ZoomUITests + overscroll green on both | all 10% → 20% · Fable 18% → 39% |
| 2026-10-19/20 | Fable 5.1 #3 orchestrator (cont.), ultracode ×3 | NESTED-arbitration design (own session) + resolutions; N-a build + adversarial review + polish (D28); PanUITests flake attributed to concurrent M6 edits | all 10% → 36% · Fable 18% → 69% (all sessions) |
| 2026-10-19 | Fable 5.1 #3 orchestrator, ultracode ×3 | measured the rotation event order; D18/D19 turn-origin capture + settle window; user full-screen tree passes A+B on 27.0 + 17.5; jump monitor = drawn frames; 160 unit tests | all 7% → 10% · Fable 13% → 18% |
| 2026-10-19 | Fable 5.1 #3 side session M8b-s0 (Architect, design only) | user amendment: SPEC S9/S10/S11/S14 + M8b design §2–3 rewritten (`withScalingHeader`, `.preserve`/`.stretch`, proxy + reader geometry, iOS 15 fallback, counter tests, builder split) + M8-chrome §7b/M8-8 delegate modifiers; D26; A1–A10 for the user; no code | all 20% → 25% · Fable 39% → 49% (upper bound: the orchestrator ran concurrently) |
| 2026-10-19/20 | Sonnet 5.5 side session M6-s1 (Builder) | M6 session 1: type mirror, `.paging` ≡ knob, member/twin, reader/proxy/`scrollTo`, `ztronScrollID` registry; 79 new tests; findings in `M6-s1.md` + notes folder: SwiftUI's target space, 27.0 forced-fallback content duplication (pre-existing), sibling `onAppear` order, `EnvironmentValues` retention | all ≈30% → 32% · Fable 58% → 60% (all sessions together) |
| 2026-10-20 | Fable 5.1 side session M8b-s0, resumed as orchestrator | D27 (target space, M6-s1 Open 1) + M6 resolutions; N-a state row + open items 6–8; step 3: full demo UI suite ×4 (27.0/17.5 × preferred/forced) via test-runner subagents, all green except the known Q3 pager case on 17.5; handoff `ORCH-s1.md` | all 25% → 36% · Fable 49% → 68% |
| 2026-10-20 | Sonnet 5.5 side session M8b-1 (Builder) | refresh engine: `Refresh/{RefreshTypes,RefreshEngine,RefreshCoordinator,ReachEdgeWatcher}`, hold in `adjustedContentInset`, `beginRefreshing` / `endRefreshing`, reach-edge list, `PanCoordinator` bounce force + sample / lift hooks; 43 new tests; verified in a clean worktree because other sessions were editing the pinch files in the shared checkout | all 36% → 40% · Fable 68% → 72% (all sessions together; this one is Sonnet) |
| 2026-10-20 | Opus 5.5 side session DBG-s1 (Debugger) | open item 6 root cause (body-time capability reads flip a structural branch when the forced set changes; 18+ only) → `let` flags on the state, `ParentReevaluationTests`; unit 303/303 on 27.0 + 17.5; Proof+Resize UI 27.0 both paths 18/19 (pre-existing `testNoClockTicksAtRest`) | not measured |
| 2026-10-20 (03:00–05:05) | Fable 5.1 side session M8b-s0 as orchestrator (cont.) | coordinated M6 s1 (D27 impl.), M6 s2, DBG-s1, M8b-1, N-b in one checkout by message (file ownership, path commits, simulator split); integrated verification at f985f95: unit 349/349 ×2, demo UI 55/55 ×2 on 27.0 and 54/55 ×2 on 17.5 (known Q3 case); D27 confirmed by the user | all 36% → 44% · Fable 68% → 79% |
| 2026-10-20 | Sonnet 5.5 side session M8-1 (Builder) | chrome exemplar: `Chrome/{ChromeConfig,ChromeLeaf,ScrollIndicators,NativeChromeBridges}`, indicators (member + twin + mirror + hot leaf + fade controller + state API), 3 hunks in `ZTronScrollView` / `ZTronScrollState` / `ScrollMetrics`; `showsIndicators:` order measured on a hosted native ScrollView; 79 new tests; verified in a clean worktree at e650494 (other sessions had in-flight edits in the shared files) | all 48% · Fable 85% at the end (all sessions together; this one is Sonnet, ~530 K context tokens, mostly waiting on shared simulators) |
| 2026-10-20 | Sonnet 5.5 side session M6-s3 (Builder) | M6 session 3: Position driver + `scrollPosition` ×2, `defaultScrollAnchor` + roles, bridges, TargetsScreen/TargetsUITests; R4 (D32), R5, Open 4 closed; found and fixed a 17.5 xctest crash (iOS 18 type in a class's stored property); verified in a clean worktree because M7/M8 edits were live in the shared checkout | not measured |
| 2026-10-20 | Sonnet 5.5 side session UIKIT-s1 (Builder, session (a)) | D31 core: `TouchObserverCore` + `TouchObserverCoreTests` (core 100 %), `uikitTouchObserver` capability + `forceUIKitTouchObserver`, state `let`; two deviations from the design sketch (batch time parameter; magnification continuous across pair changes); coverage must be read with llvm-cov (xccov omits library files); unit 520/520 ×2 in a clean worktree |
| 2026-10-20 | Sonnet 5.5 side session M8b-2 (Builder) | refresher API + resolver + indicators + accessibility + demo `refresh`; `RefreshUITests` found a double action at the lift (M8b-1 coordinator, fixed); verified in clean worktrees (HEAD 615d43f + this change) because other sessions had in-flight edits; 582 unit tests ×2 OS | not measured |
| 2026-10-20 | Sonnet 5.5 side session UIKIT-s2 (Builder, session (b)) | D31 shell: `UIKitTouchObserver.swift`, wiring, demo probes, `UIKitObserverUITests`, both gate scripts (coverage 100 % lines, scope clean); `touchesCancelled` produced by backgrounding the app mid-press (sheet / window toggles do not); dedicated simulators, clean worktree at 76823c4; unit 587/587 ×2; one flaky default-path test noted (`testControlsUsable` forced 27.0 under load) | not measured |
| 2026-10-21 | Sonnet 5.5 side session SHEET-s1 (measurement spike) | ZTronScrollView in a bottom sheet: `SheetScreen` + `SheetUITests` (54 characterization tests), results ours vs native on 27.0 + 17.5 × 5 paths, mechanism (sheet's flex pan begins but declines; any SwiftUI drag freezes the sheet), pure-SwiftUI yield by gesture mask measured, recommendation in `docs/design/SHEET-spike.md`; no library change; clean worktree + private simulator clones | not measured |
| 2026-10-21 | Sonnet 5.5 side session SHEET-s2 (Builder) | `View.ztronScrollYieldsToSheet(_:)`: env key + masks in `GestureAttach` / `PinchGestureAttach` (`isEnabled:` on 18+, `including: .subviews` below), coordinator gate + `cancelForSheetYield()`, `CatchObserverState.reset()`; `SheetYieldTests` (14, 26 cases) + `SheetUITests` Y1–Y6 (sheet expands at medium, content scrolls at large, native C1/C2 equivalence, Button tappable, flip during a fling) on 27.0 + 17.5 × preferred / forced / uikit, private fresh simulators; parity row set; handoff `docs/progress/SHEET-s2.md` | not measured |
| 2026-10-21 | Sonnet 5.5 side session USER-s5 (Builder, user report) | slow-pull refresher bug: DEBUG `RefreshTrace` + `refresh.trace` readout, slow/fast probe UI tests (27.0 + 17.5), root cause = action returning under the finger (D35), engine fix + 6 unit tests, `RefreshSlowPullTests` | all 40% → 66% (all sessions together, not separable) · Fable 100% (not this session) |
| 2026-10-21 | Sonnet 5.5 side session DBG-s6 (Debugger) | SwiftUI `scrollDisabled` did nothing to a `ZTronScrollView`: root cause = the `ViewModifier` reader's body never evaluated (D38), leaf-`View` fix, `NativeScrollEnabledTests` (red before / green after, 595/595 unit ×2 OS), `ScrollDisabledUITests` 12 (outside / inside sheet / parent / toggled / vs native) on 27.0 + 17.5 preferred + forced; the 9 pt offset explained (viewport resize); clean worktree + private simulator clones | not measured |
| 2026-10-21 | Sonnet 5.5 side session USER-s6 (Builder, follow-up of USER-s5) | the refresh indicator retracts with the content (engine `.retracting`, animatable leaf placement in the reset transaction, drawn-content beat; D39): `RefreshRetractTests` ×21, RefreshUITests probe + short-pull test; edited in a detached worktree, re-verified at c19bb2e + patch on private 27.0 / 17.5 clones | not measured (host at load 300–900) |
| 2026-10-21 | Opus 5.5 side session M6b-s1 (Orchestrator, ultracode: L1 builder + 2 reviewers + fixer, L2 builder + reviewer + fixer) | content-integral overlay built in a private worktree and fast-forwarded (D41): library + `ContentOverlayTests`, demo flags on the resize screen + `ContentOverlayUITests`; unit 637 on 27.0 + 17.5, UI 17/17 per lane on 4 lanes; handoff `docs/progress/M6b-s1.md` |
| 2026-10-21 | Opus 5.5 side session M6b-s2 (Orchestrator, ultracode: builder + reviewer + fixer) | content-overlay API revision R6 (D41 revision): free-axis lengths for `fillMaxWidth` / `fillMaxHeight`, clamped unit types for every `.relative`, canonical size equality; unit 645 on 27.0 + 17.5, UI 17/17 on 4 lanes (one load flake per OS re-run green); handoff `docs/progress/M6b-s2.md` |
| 2026-10-21 | Opus 5.5 side session M6b-s3 (Orchestrator, ultracode: builder + reviewer + fixer) | content-overlay revision R7 (D41 revision): DEBUG clamp / normalization diagnostics with the caller's location (`ZTronDiagnostics`); unit 659 on 27.0 + 17.5, UI smoke 4/4, release build clean; handoff `docs/progress/M6b-s3.md` |
| 2026-10-25 | Opus 5.5 side session DBG-s9 (Debugger) | Open item 7 resolved (D52): the 27.0 unit run's feedback-loop warnings (203 at 80e2e08) came from UIKit's never-cleared, address-keyed invalidation counts in the app-less test process (UIApp nil) plus native-`ScrollView` windows reusing one address; scroll-view windows + scroll views kept allocated (retired after their test, iOS 26+), `HostWindowTests` (red without the keeper), warning guard in `run-filtered.sh`; unit 676/676 with 0 warnings on 27.0 ×2 + 17.5; private clones | not measured |
| 2026-10-25 | Opus 5.5 side session PAGES-s0 (Architect, design only) | ZTronPages integration design (`docs/design/ZTRONPAGES-integration.md`): T1–T8 per-OS matrix, options A–D, B recommended (paging ZTronScrollView container), spike notes A–E, acceptance A1–A12, split P-a…P-d; handoff `PAGES-s0.md` | not measured |
| 2026-10-25 | Opus 5.5 side session M8b-s3 (Builder) | scaling header (M8b-3): `ScalingHeader/` 9 files + state / pipeline / resize / indicator / refresh / scrollTo hooks, 8 unit suites, demo `profile` + `banner`, `HeaderUITests` 9/9 on 27.0 + 17.5 × preferred + forced; D51; main merged into the branch, not into main | not measured |
| 2026-10-27 | Opus 5.5 integrator stage 2 (M8b-s4) | seam matrix on 27.0 / 17.5 / forced (79 runs), lab refresh / band / combo options, 15/16 `.fit` rotation fix, SPEC S10 known limits, final table `scratchpad/seam/final-table.md` | not measured |
| 2026-10-27 | Opus 5.5 fixer (M8b-s5, review d16) | 9 review findings (7 fixed, 1 fixed + documented 15–16 difference, 1 documented 15-path limit), async-renderer crash in `HeaderSlotLayout`, seam lab `horizontal` / `grow` options and re-measurements, `HeaderReviewD16Tests` | not measured |
| 2026-10-27 | Opus 5.5 side session M8b-s6 (lead, ultracode: closer + verifier + fixer, then a core check: reviewer + full suites) | main merged (D52 → D59), the review finding the d16 fixer never received (an animated height change engaging `.capped`: header slot between the safe areas), refresh indicator during resizes, M5 resize progress unclamped + safe-area steps (spring / retarget / bottom-pinned resizes), D61–D63, open item 15, handoff `docs/progress/M8b-s6.md` | not measured |
| 2026-10-27 | Opus 5.5 workflow subagent (overlay placement root cause) | open item 17: per-frame overlay placements root-caused (the content gate's `.disabled` re-created per frame) and fixed (`ContentInteractionGate`), pre-existing on main; hosted regression test; handoff `docs/progress/M8b-s5.md` "Overlay placement fix" | not measured |
| 2026-10-28 | Opus 5.5 workflow subagent (D65 review fixes) | open item 18 (a) fixed: the refresh indicator box is a layer group laid out at its clip (rotations that take the gap / `.stretch` band below the screen keep it; a translation variant broke `withAnimation` resizes and was replaced), `.stretch` overlay clip; `ProofUITests` content.body 1 (forced) = the quiet-period harness's own parent update (main's library too, native `ScrollView` 6/6), settle label in its own leaf; `HeaderSafeAreaInsetTests` judged per elapsed frame + stalled-sampler test; seam lab 60 runs (27.0 / 17.5 / forced); handoff `docs/progress/M8b-s5.md` "D65 review fixes" | not measured |
| 2026-10-28 | Opus 5.5 workflow subagent (D65 final check fixes) | the 15–16 refresh indicator group isolated a custom indicator's blend modes in every view (forced lane, no header: a `.difference` probe drew white): `RefreshIndicatorGroup`, 15–16 `compositingGroup()` only under a scaling header (latched), 17+ unchanged; demo `blend` / `blendOverlay` + `RefreshUITests` pixel test, `RefreshIndicatorLayerTests` latch test; item 18 (a) seam rotate-hold 9/9 PASS; unit 785 green on 27.0 + 17.5; Refresh/Header/Proof UI 32/32 × 3 lanes; open item 19 (headerless twin, pre-existing) recorded; handoff `docs/progress/M8b-s5.md` "Final check fixes" | not measured |
| 2026-10-28 | Opus 5.5 side session M8b-s6 (lead, cont.: ultracode workflows keyboard+overlay, D65 build+review+suites, final check) | D64 keyboard seam, open item 17 cherry-picked from `claude/overlay-place-fix`, D65 pull behaviour, analyzer `--open-gap` per-segment reference, handoff `docs/progress/M8b-s6.md` | not measured |
| 2026-10-28 | Opus 5.5 workflow subagent (open item 19 builder) | open item 19 fixed: while refreshing, the gap indicator keeps its placement whatever the pull (box group with its far edge on the content's edge, region group from the base clipping to the gap; `.system` continuous below 0 to its hold rest place), so S7 rotations move it with the content; 15–16 group the built-in indicator too, a headerless custom one stays ungrouped (open item 20); seam lab `-ZTronSeamHoldEdge` / `-ZTronSeamHoldOverlay`, `testRotateFromLandscape`, `holdgap.py`; headerless 4 edges 27.0 + 17.5: 0 frames over the content, all in place (before: up to 16 frames over, 3-9 missing); item 18 (a) rotate-hold 9/9 PASS; unit 788 green on 27.0 + 17.5; Refresh/Header/Proof UI 32/32 × 3 lanes; no D-number; notes `scratchpad/i19/notes-build.md` | not measured |
| 2026-10-28 | Opus 5.5 workflow subagent (review of open item 19: A, B, open item 21, D66) | A: a scrolled-away custom indicator leaves VoiceOver's tree (`accessibilityHidden`; XCUITest lists hidden elements, so the demo reads its own `VoiceOverTree`); B: no indicator body while it draws nothing (`BuiltRefreshIndicator`, rig away 20 -> 3, other phases unchanged); open item 21 fixed (box on the content's drawn edge during an animated resize, region at the presented base, cross centring at the leaf: 57 -> 0 frames over on 27.0 / 17.5 / forced); D66 implemented and amended by measurement (item 20 resolved: forced rotations 9 / 15 -> 0 over); unit 793 green on 27.0 + 17.5 (9 known issues); Refresh/Header/Proof UI 33/33 x 3 lanes; seam lab 3 lanes; notes `scratchpad/i19b/notes-build.md` | not measured |
| 2026-11-01 | Opus 5.5 workflow subagent (fix round 2 of the item 21 follow-ups review) | MEDIUM fixed (27bc80f): a hold during an app-animated bottom `.safeAreaInset` (an inset-only change written unanimated) slides out clipped by the frame instead of vanishing (gap) or jumping 150 pt (overlay): `ZTronScrollState.insetFollow` + `RefreshBaseFollow`, the base move drawn in the turn's animation below `RefreshPlacementEffect`; seam lab kbfake 27.0 / forced / 17.5: 26 bad frames -> 0 (gap), overlay 0 bad, worst 0.67 pt; controls unchanged; LOW (D66 reveal after an instant resize) recorded as open item 24 (renumbered 27 on 2026-11-02; 22 and 23 are DBG-s10 / DBG-s12 on main); unit 796 green on 27.0 + 17.5 (9 known issues, 0 feedback loops); Refresh/Header/Proof/Resize UI 46/46 x 3 lanes (27.0 pref, 17.5, 27.0 forced); `scripts/seam/insetgap.py`; no D-number; notes `scratchpad/fu/fx2/` | not measured |
| 2026-11-01 | Opus 5.5 workflow subagent (review of item 21 follow-ups) | A: a19ea0f's 15-16 bottom overlay fix verified (forced: 84/143, a 500 pt step -> 157/157); B: D66's reveal waits out the rotation (plain opacity, 0.15 s after 0.3 s: the Animatable 0.1 s hold was a translucent fade over the content, 4-7 frames forced leading), `holdgap.py` counts a translucent probe and only a probe-sized ring; C: D66's gate reads the latched group (`RefreshGroupLatched`, layer test); seam lab 21 scenarios x 3 lanes: 0 frames over, forced rotations 0 off, missing 23-30 (was 7-15), the rest as at a19ea0f; unit 795 green on 27.0 (9 known issues), Refresh/Header/Indicator 258 green on 17.5; D66 + SPEC S9/S10 amended, no D-number; notes `scratchpad/fu/notes.md` | not measured |
| 2026-11-01/02 | Opus 5.5 workflow subagents b1–b5 (header behaviors, design §6 steps 1–6) | D68 `.slideBehind(parallax:backdrop:)`, D69 `.stretch` as a render-time scale (the user's aspect-fit banner grows), D70 split fade drawn per frame; `collapse:` / `pull:` API + deprecated `scalingBehavior:`; demo `appbanner` (the user's setup) + UI tests; SPEC S10 amended; design §7 risks measured on 27.0 / 17.5 / forced; open items 28, 29, 30 (30 pre-existing: a programmatic `.stretch` hold opening draws its indicator over the content); unit 837/82 suites on 27.0 + 17.5; handoff `docs/progress/M8b-s7.md` | not measured |
| 2026-11-02 | Opus 5.5 workflow subagent (header behaviors fixer round 1) | S-RS-1 (HIGH, pre-existing) + open item 30 fixed (2c6bba8): the `.stretch` hold's refresh indicator is drawn only over the stretched band and on its far end (`RefreshIndicatorMath.inStretchBand`, gap box / region of item 19), so a hold the content is scrolled out of goes up with it and a programmatic opening rides the content's top; seam lab finger fling out of a held refresh (new `testFling`, `probeover.py`): 168 / 170 / 168-275 -> 0 frames over the content on 27.0 / 17.5 / forced, opening 0 frames below the header's bottom, seams unchanged; C-RC-1 / C-RC-3 fixed (fbdc743: doc comment, collapse-aware DEBUG note), C-RC-2 in SPEC S10, S-RS-2 recorded (SPEC S10 + item 15 (b)); unit 839/82 on 27.0 + 17.5 (9 known); Refresh/Header/Proof UI 38/38 x 3 lanes; handoff `docs/progress/M8b-s7.md` "Fixer round 1" | not measured |
| 2026-11-02 | Opus 5.5 workflow subagent (header behaviors fixer round 2) | R1-RC1-1 (LOW, from S-RS-1) fixed (e0d2a8b): a refreshing `.system` spinner in the `.stretch` band is centred (`min(s, L)/2`, the gap's place; scrolled away the gap's rigid rule) and keeps that placement through its retraction (`RefreshIndicatorMath.holdsPlacement`); `holdOffset` 20 / 30 drew 0 / 10 of its 20 pt, now 20 centred on 27.0 / 17.5 / forced; seam lab `hsys<H>` / `hend<s>` + `scripts/seam/spinner.py` (05bc64f, 2860977): 0 frames over the content, 0 one-frame jumps, 0 vanishings in 21 recordings, seams as recheck1; open item 31 (trigger below `indicatorHeight`, non-default); unit Refresh* 50/3 on 27.0 + 17.5; Refresh/Header/Proof UI 38/38 x 3 lanes; handoff `docs/progress/M8b-s7.md` "Fixer round 2" | not measured |
| 2026-11-02 | Opus 5.5 workflow subagent (header behaviors closer) | docs only: our open item 24 renumbered 27 (main's 24–26 are other sessions'; main's 27+ checked free, `git log --all` too); open items 32 (RC2-1, re-check 2: a re-grab during the `.stretch` `.system` retraction steps the spinner) and 33 (17.5 `.preserve` re-catch arrow, pre-existing, triage); D68–D70 rows final; Next step 6 (user decisions first, device check, merge); `M8b-s7.md` final results (build steps, review findings and their fate, suites per lane, design §7 risks per lane, open items, merge notes); STATE row; parity rows for `withScalingHeader`, the refresh indicator under a header and 15–16 layer groups; SPEC S10 amendment wording (retraction at the default `holdOffset`, item 32); leftover workflow simulators and derived data removed | not measured |
| 2026-11-03 | Opus 5.5 workflow subagent (M8b-s8 s1, builder s1-refresh-31-32, resumed twice) | open items 31 and 32 fixed (8e0f364: the engine's carried spinner look, L2, L3, the C8 handover; lab `rtrig` / `hdef` / `rdur` / `rbegin` + `handover.py`, 61c7e21); a begin during a retraction switches in the cross-fade (fb4c52e); open item 41 found and fixed (170c1d3 … 782513b, 285a535: the cross-fade and the begin's switch drawn: `ZStack`, 24 pt square, `RefreshLookFade`, `RefreshGlyphBoundary`); unit Refresh* 124/124 on 27.0 + 17.5, `RefreshUITests` 17/17 on 3 lanes; SPEC S10 amended (both known limits removed); handoff `M8b-s8-s1.md` | – |
| 2026-11-04 | Opus 5.5 workflow subagent (M8b-s8 s3, builder s3-refresh-33-catch) | open item 33 fixed (9f12dbc, D79: the touch-down catch where the reset is drawn, the 17+ `CatchableResetAnimation` cut, `CatchPin` on every offset-following effect, the caught tap's spring back); open item 42 (pre-existing: an app-animated `contentInset` write during a pull is drawn in one frame); SPEC S9 / S10; unit 866 / 83 on 27.0 + 17.5; demo UI 5 suites on 3 lanes (2 failures classified: simulator appearance, pre-existing 17.5 `testControlsUsable`); handoff `docs/progress/M8b-s8-s3.md` | — |
| 2026-11-04 | Opus 5.5 workflow subagent (M8b-s8 s4, builder s4-refresh-27-behind) | open item 27 fixed for instant resizes and the delay after a rotation (5323f20, D80: the ungrouped headerless gap indicator drawn in a slot behind the content, `RefreshHolder` hoisted, `RefreshLayerMath`; D66 retired; 29857c0: the look-switch trace once and a pin latch per slot); lab `instant` / `clearrow` (6b00454); forced: instant resize 26 -> 0 missing, rotations 0 missing after the end, 0 over; the 15–16 rotation residual ruled (D77, M8b-s9); SPEC S9 / S10; unit 868 / 84 on 27.0 + 17.5; demo UI 4 suites on 3 lanes; handoff `docs/progress/M8b-s8-s4.md` | — |
| 2026-11-04 | Opus 5.5 workflow subagent (M8b-s8 s2, builder s2-content-anim-stall, retry) | open item 34 closed: the stall is the hosted test process's (no library change). An animated insertion stalls in plain SwiftUI there, and on 27.0 anything under a `geometryGroup()` does too; the app draws the content's own animations on every frame on 3 lanes (seam lab `rows`: 27–28 frames in 0.5 s, step ≤ 0.067, landing ~450 ms). Rig: `hostDriven` / `AppFrameDriver` and `ContentAnimationTickTests` (fa9525d, 777630a). Lab: `rows<n>` / `rowsto<m>` / `internal` / `plain` / `rgrow` / `hnative` / `hplain`, `rows.py` (b8b0b71, b32b40b). An internal change's late last level is SwiftUI's own (native `ScrollView` on 27.0). Unit: the touched suites on 27.0 + 17.5; demo UI ProofUITests + SeamLabUITests on 3 lanes. Handoff `docs/progress/M8b-s8-s2.md` | — |
| 2026-11-04 | Opus 5.5 workflow subagent (M8b-s8 s5, builder s5-i15b-d78, resumed 2026-11-07) | open item 15 (b) fixed (D78, 432f2fe…106c216: the 15–16 header resolves from its own slot, `HeaderSlotReader`; `.fit` through two ideal-ratio boxes, the measuring box reports N unlimited; `HeaderMath.overflowLimit` / `isCommittedViewport`; the measuring pass re-arms only before metrics and adopts its first measurement at once); rejected d89c745's single box (drew a narrowing at its final size, fixed by 106c216); every item 15 (b) row PASSES on 27.0 forced / preferred and 17.5 forced / preferred (before: up to 115 pt in one frame); 15 (c) stays open with its evidence; SPEC S10; unit 884 / 86 suites on 27.0 + 17.5; demo UI Header + Resize 29 / 29 on 3 lanes; s1–s4 key scenarios no regression (17.5 rtrig40 residual 2.0 = s3 / s4's record, open in the handoff); handoff `docs/progress/M8b-s8-s5.md` | — |
| 2026-11-07 | Opus 5.5 workflow subagent (M8b-s8 s6, builder s6-d76-api-16) | D76 `stretchContent:` on the 16+ path (905177c, 90313c2): the default `.keepTextMagnified` = D69 bit for bit (hosted layer dumps vs the d291afc reference, PNG identity); `.keepTextSize` = layout grow by `m` with a pixel-snapped clip (i28 R5), text edges ×1.000; switches morph inside the frame (text box step ≤ 0.04, monotone, 27.0 + 17.5); C14: the 15 path draws D69 for both until s7. Lab port a35cf4a + fdd6c49. Unit 10 suites 100/100 on 27.0 + 17.5; HeaderUITests 16/16 × 3 lanes; seam lab 3 lanes + key scenarios of s1–s5. Handoff `docs/progress/M8b-s8-s6.md` | — |
| 2026-11-07 | Opus 5.5 workflow subagent (M8b-s8 s7, builder s7-d76-15-ui) | D76 `.keepTextSize` on the 15–16 path (f4eccdc, da40ef5, 802537f): C14 stopgap gone, grown slot with clipped overhang, pulled `.fit` height-fit at the committed `R` and measured in layout (C7, C18 Dynamic Type), resize pass = D78 rest box + grow paddings (forced width-hold ksize 90 pt seam → 0.5). Forced text edges ×1.000; switches step 0.03, monotone, 3 lanes. Item 28 grow case fixed (crisp magnified in M8b-s9). Open item 43 (new): a resize in a pulled `.fit` ksize hold draws the inner stack final from the viewport commit on the 27.0 runtime (forced), not fixed. Demo picker + 3 HeaderUITests (19/19 × 3 lanes); unit 11 header suites 99/99 on 27.0 + 17.5; seam lab 3 lanes + s3/s5 keys. Handoff `docs/progress/M8b-s8-s7.md` | — |
| 2026-11-08 | Opus 5.5 workflow subagent (M8b-s8 s8, builder s8-d75-shape) | D75 part 1 built (2db4012, e03fc97, b527241: `fittingContent:` `.topAligned` / `.headerFollows` (draws pinned until s9) / `.headerPinned`, published `ScrollMetrics.alignment`, `ContentShapeShift`, `setContentSize` in the animation of its turn, metrics follow an animated clamp on 15–16); lab `fitting`, `-ZTronSeamStart bottom`, extras `acenter` `abottom` `ftop` `ffollows` `fpinned` (eda4455, 4b8178f); the bottom-shrink clamp 1 frame → 26–27 frames on 3 lanes; earlier key scenarios unchanged; unit 76 tests / 10 suites on 27.0 + 17.5 (tick-suite stalls as at base); demo UI 31/31 and 44/44 × 3 lanes; handoff `docs/progress/M8b-s8-s8.md` | — |
| 2026-11-08 | Opus 5.5 workflow subagent (M8b-s8 s9, builder s9-d75-lift) | D75 lift built (9ebe1bd, 49c3d65, 7f57020: `HeaderLiftBase` / `HeaderLiftShift` / `HeaderLiftHost` on both header slots + top refresh indicator, `LiftSpan` / `LiftTrack` R2, `HeaderMath.lift`, obscuredDelta + L, `ZTronHeaderGeometry.lift`); inset-only changes moving aligned fitting content follow the turn; K2 `KeyboardInsetFollow` hide only (90ce814 → 99402c8); lab pinch (f7138c0). Key 17.5 ffollows rest gap 69.3 → seam ≤ 0.333 on 3 lanes; R2 15.8 → 0.167; kbfake 1 frame → 70 frames. Extended rows + s1–s8 keys unchanged; unit 244 tests / 24 suites on 27.0 + 17.5 (only open item 44, pre-existing); demo UI 56/56 × 3 lanes. Open items 44, 45 (new); hold rows to re-run after D71. Handoff `docs/progress/M8b-s8-s9.md` | — |
| 2026-11-08 | Opus 5.5 workflow subagent (M8b-s8 s10, builder s10-d75-stretch) | D75 stretch built (a24ac2c, 8cbec47, f0e6d31, test fix in the docs commit): `.headerFollows` + `.stretch` grows by `L` in both D76 cases (geometry at `o′ − L`, carriers `HeaderStretchLiftBase` / `HeaderStretchLiftShift` around `HeaderFrameChain`, E1 unanimated lift step, `L` in the effects' animatable data); demo "Short content" (375ac43); SPEC S10 + D76 amendment. Seam lab 3 lanes × 2 cases: rows, pull (KEY forced 0.167 / 0.06), holds, switch1 seam ≤ 0.5; **rotation fails (open item 46)**. Regression keys s2/s6/s7/s8/s9 unchanged; unit 62 tests / 5 suites on 27.0 + 17.5 (only open item 44); demo UI 49/49 × 3 lanes. | — |
| 2026-11-09 | Opus 5.5 workflow subagent (M8b-s8 fixer r1) | C-F1 D79 window closes at the drawn rest (16e484f); C-F3 / C-F4 obscuredDelta at `o′ − L` past the band + lift doc (2da5dc7); C-F2 shape remainder kept across a resize opening mid-animation (65df4f4); SPEC S9 / S10 amendments. NOT fixed: S-REV-S8-1 → open item 47 (27.0 lab 159 pt lateral; hosted narrowing test as known issue, measured facts + bisect plan), S-REV-S8-2 → open item 48 (17.5 kbreal +17 pt; no free UI lane). Item 44 pre-existing; 43 / 46 not attempted. Unit 95 tests / 10 suites: 17.5 green, 27.0 green at low load (5 frame-count failures at load 285–480 pass alone). Full 27.0 suite 926 / 89: only item 44, load-sensitive frame counts and a pre-existing order-dependent RefreshRetractTests case. Demo UI and the 3-lane lab NOT run (UI lock held by UIKITPAN-s4 > 2 h). Handoff `docs/progress/M8b-s8.md` | — |
| 2026-11-09 | Opus 5.5 workflow subagent (M8b-s8 fixer r2) | R1-RC1-1 / -2 / -3 fixed (5a10e38): a resize's reflow moves the content shape's plain base (`ScrollMetrics.shapeBase`), never the shape effects' animatable data (27.0 cancelled the rows animation in flight: 0.72 / 1.0 of the change in one frame); `TurnOrigin.shapeAnimated` ends the C-F2 double count (+145 pt hosted). R1-RC1-4 = open item 47 fixed (a3f190c): the stretch lift memo strips the layout animation with `.animation(nil, value: jumps)` instead of a retained `.transaction` closure, never while a resize is open. Seam lab `rtw<s>` extra (b1a4a13). Lab at HEAD: rtw / width / ksize / ksize-text lateral ≤ 0.67, steps ≤ 0.27 of the change on 27.0, forced, 17.5 (were 155–159 pt, 0.72 / 1.0). Unit touched set 113 / 12 suites green on 27.0 + 17.5; demo UI Header + Resize 32/32 × 3 lanes. Item 46 rotation unchanged. Handoff `docs/progress/M8b-s8.md` | — |
| 2026-11-09 | Opus 5.5 workflow subagent (M8b-s8 closer) | batch M8b-s8 closed at fc44000 + docs: D75 / D76 built (API + grow case; `.keepTextMagnified` crisp path → M8b-s9), D78–D80 built, D77 ruled (M8b-s9); items 15 (b), 27 (instant / delay), 28 (grow), 31, 32, 33, 41, 47 FIXED, 34 closed; new open items 35 (trigger stall) and 49–54 (recheck 2's RC2-1–5, order-dependent refresh test); handoff `docs/progress/M8b-s8.md` (closer section: designs, plan, steps, findings, suites, per-item numbers, real 15/16 checklist, merge notes), SPEC S10 note, STATE row, parity rows 35 / 40 / 43. No suite re-run (last full runs at ee0eaed). | not measured |
| 2026-11-10 | Opus 5.5 workflow subagent (M8b-cost-fold fixer and closer) | D76 cost rounds' tip line folded: cost4-T (0ce0213), D11 narrowed to `.disabled` only while dragging (6dfc6f4, ruling 16.11.1), cost5-A (0d796b1); fold review F1 FIXED (7a89524: the first-use warm-up in leaves of its own; an appear-time animated `scroll(to:)` was drawn at once, FirstUseWarmTests), F3 FIXED (1f11bfb: `InteractionGate` predicates), F5 message count only (14 classes, not 13). NOT folded: HT6 (red ScrollTo row), the engine. Hosted full at 1f11bfb: 27.0 933 tests, 34 issues (11 known): 44, 54, parallax, rowChangeTicks stall; 17.5 933, 24 issues (8 known): 44, 54, rowChangeTicks, two order-flaky rows (item 65). Demo UI full (207 per lane): 27.0 0 failures, 17.5 the 2 known (pager, testControlsUsable), 27.0 forced 0. New items 64, 65; handoff `docs/progress/M8b-cost-fold.md` | |
| 2026-12-09 | Opus 5.5 workflow subagent (d100-seams2) | the remainders of d100-seams on `claude/d100-seams2` (from b4eebd7): 83 (b) the forced path's resumed `.collapse -> .bounce` motion (the frame clock paused between the close's and the resume's writes: `latchedSwitchTarget`), 84 (`drawnTargetOffset` until the first sample), 85 (parity target measured on the native `ScrollView` on 17.5; the ambient unanimated `scroll(to:)` pins through the content's `.transaction` hook + `republishTarget`), the 81 edge (a cancelled motion keeps its lift transition; reproduced on the base: 15-18 pt), 75 (the catch row's `header.slow` route: never skips). Blockers: 83 (a) (the `.collapsed` anchor against the new lift) and (c) (the install's slow path). Handoff `docs/progress/M8b-d100-seams2.md`, items 116-119 | not measured |
| 2026-11-10 | Opus 5.5 workflow subagent (d100-build) | D100 `fittingScroll:` build on `claude/d100-fitting-scroll` (from 0d796b1): SPEC S6 / S7 / S9 / S10 / S11 text from the approved draft (skeptic changes + user decision Q1–Q12), decision line; then physics `AxisReach`, library API + sites, hosted tests (see `docs/progress/` handoff of this build) | `docs/progress/D100-build.md`: 5 commits, full hosted 970 / 92 on 27.0 + 17.5 (known reds only, one order-dependent D100 case on 27.0) |
| 2026-11-17 | Opus 5.5 workflow subagent (integ-close) | d100-review fixes on `claude/d100-fitting-scroll`, one commit each: R4 42043e7, R6 08c8624 + 80bd511, R2 / R5 79a6244 + 98c920d, R1 + R12 d9710ed, R3 135ca1b + bd6d30b (17.5: the resize pins a SwiftUI-drawn motion's residual), R7 fd7508c, R8 574b98c, R11 d5c7658; R9 → item 69, R13 = the merge. `claude/m8b-integ-6` from 9cf8553: D100 merged (ffce28f; Orchestration session-log conflict, both rows kept), HT6 merged (b4b451d, no conflict), ProofUITests counts HT6's drawn feed (2bb3b91) | `docs/progress/M8b-d100.md`, `docs/progress/M8b-cost6-ht6.md`. Tree 87e528e: hosted 984 / 95 on 27.0 (17 issues, 11 known) and 17.5 (14, 8 known), only known / flaky reds (44, 54, the parallax row; a 17.5 pinned-header row green alone → item 65); demo UI 229 per lane, 27.0 2 failures, 17.5 4, 27.0 forced 1, all classified (ProofUITests fixed in 2bb3b91; the catch row a load race, red on 9cf8553 alike → item 75; a 17.5 XCTest-infrastructure crash, 3 / 3 alone; the 2 known); ShortCollapseUITests 18.6 / 26.5 21 / 21. New open items 67–75 |
| 2026-11-17 | Opus 5.5 workflow subagent (fold-ht6) | HT6 folded alone (d76-magnified §18.5 option (b)) on `claude/m8b-fold-ht6`, a fast-forward of this branch: 454fe34 (HT6 + stall guard) and 90f87bf (iOS 18 catch gate) from `claude/d76-cost6-ht6`, 2bb3b91 cherry-picked as 080916a (ProofUITests counts HT6's drawn feed). Docs: handoff `docs/progress/M8b-cost6-ht6.md` for the HT6-only tree (round-6 verify verdict per lane and batch, the pooled p95 proposal, the guard in 17.5's app-less host, the real 15/16 checklist), item 60 status, items 70 and 73–75 copied from `claude/m8b-integ-6`, new item 76. D100 and items 67–69, 71, 72 stay on `claude/m8b-integ-6` until item 69 is cut. The full hosted (27.0, 17.5) and demo UI (27.0, 17.5, 27.0 forced) suites run on this sha after the commit | not read |
| 2026-12-09 | Opus 5.5 workflow subagent (d109-write) | D109 recorded (user: drop the async-renderer lead, keep E, document the alternative): d76-magnified §19 (spike check) added to `docs/design/M8b-s8-d76-magnified.md` with §19.8 (ruling) and §19.9 (guide for reopening), `docs/design/spikes/` (patch `git diff --binary c842d8b 426f6a6` + README), items 98–104 parked, new item 105, engine-track status in item 60, handoff `docs/progress/M8b-s9-async-spike.md`. Docs only; branch `claude/d109-docs` on 9dae514 | not read |
| 2026-12-09 | Opus 5.5 workflow subagent (d100-seams) | items 67, 71-75 of D100's follow-ups on `claude/d100-seams` (from 35c4c64): hosted drawn-frame probes first (`SeamProbeTests`, both paths, 27.0 and 17.5), then the smallest fix at the cause: 67 the lift transition of a `.uikit` hold at rest (`liftTransition`, `HeaderLiftBase.residual`), 71 the backdrop tail's catch pin, 72 `HeaderResize.lerp` shrinks an ending reach along the curve, 73 a motion a tick's callback starts is sampled at once, 74 `cancelMotion` pins a stopped transaction motion, 75 the catch row reads `pan.catch` and retries / skips a touch that landed after the bounce. Open: 83 (header first frame, forced-path collapsed state, animated install), 84 (outside a tick), 85 (the ambient `scroll(to:)`). Handoff `docs/progress/M8b-d100-seams.md`, items 81-86 | not measured |
| 2026-12-09 | Opus 5.5 workflow subagent (d100-first-use) | 07b9775 / f2dea10 reviewed on `claude/d100-first-use` (from b8aafda): `motion` tightened (87), newer-command rows (88), first layout that comes late: animated commands start from their origin (89), a zero-height first report keeps the start edge under a header (90), item 70 not reproduced (91; withKnownIssue removed), item 65 rows green in the full runs (92). Handoff `docs/progress/M8b-d100-first-use.md`, items 87-92 | not measured |
| 2026-12-10 | Opus 5.5 workflow subagent (d100-rest-expanded) | item 68 built as D108 on `claude/d100-rest-expanded` (from f1c19fb): G0b (UIKit large title by content length, 27.0 / 17.5), `Rest.expanded`, `keepsBounce` (item 96), resize resume, hosted + unhosted + UI + seam rows, 0 px default-path compare; items 93-96 | `docs/progress/M8b-rest-expanded.md` |
| 2026-12-10 | Opus 5.5 orchestrator (D100 follow-ups) | paused by the user after item 68: handoff `docs/progress/M8b-d100-pause.md`, remaining-tracks script `docs/progress/d100-workflow/d100-remaining.js`, notes and memory archived on `claude/ztron-notes-archive`; both branches pushed with the user's OK | |
| 2026-12-12 | Sonnet 5.5 workflow subagent (d100-expanded94) | item 94 built as D113 on `claude/d100-expanded94` (from bc363f1): G0c (UIKit large title over long content, 27.0 / 17.5, with a refresh control), `.expanded` snaps over long content with UIKit's release gate, hosted + unhosted + UI rows, item 96 accepted, item 68 cost verdict waits; items 126-127 | `docs/progress/M8b-d100-expanded94.md` |
| 2026-12-12 | Sonnet 5.5 workflow subagent (d100-integ7-verify) | fold-candidate verify of `claude/m8b-integ-7` (afd417b): gates, hosted 27.0 / 17.5, demo UI, ShortCollapseUITests 18.6 / 26.5, cost D vs tip, S4 / A2; items 106-109 for new findings | `docs/progress/M8b-integ-7.md` |
| 2026-12-12 | Sonnet 5.5 workflow subagent (d100-cost78) | item 78 re-baselined at 59fe225 against the tip (35 pairs pooled per lane; the interrupted attempt's batches reused on the same Mac), counters and thread CPU: no cause found, no cut, library unchanged; item 78a | `docs/progress/M8b-d100-cost78.md` |
| 2026-12-13 | Opus 5.5 orchestrator (D100 r4) | resumed the D100 follow-ups on the first Mac as run r4 (`wf_3f455291-761`, 2026-12-12 17:24 to 2026-12-13 05:40): d100-cost78 (no cut), its check (go), the integ-7 verify and its check (no-go, no must-fix, so no fix round); the checks' corrections in items 78a / 106 / 107; the fold waits for the user | `docs/progress/M8b-d100-r4.md` |
| 2026-12-13 | Sonnet 5.5 workflow subagent (d100-cost107-kit) | item 107 documented, diagnosis deferred by the user: `docs/design/COST-item107.md` and the kit `scripts/cost/` (run.sh + lane / build / analyze / pool, harness for D and T, the verify's tables and a per-run extract that recomputes them exactly); smoke run ok; proof run (27.0 forced x2, 17.5 x1) did not reproduce the forced long n slop row (17/33, p .50); no library change | `docs/progress/M8b-d100-cost107-kit.md` |
| 2026-12-13 | Opus 5.5 orchestrator (item 107 kit) | ran `wf_9d00b9ea-aa5` (kit build; check: one must-fix on the doc's wall clock; fix; check2: go at 5aaf371); verified the scope (`scripts/cost/` and docs only, no machine paths) and the doc's numbers against the reference tables; doc fixes: the six cells where D is significantly cheaper than T, the reading no longer claims every lane (27.0 preferred long n goes the other way), the bisect wall clock, the proof run's times; `claude/m8b-integ-7` fast-forwarded to the kit, not pushed; weekly usage 25 % → 32 % | `docs/progress/M8b-d100-cost107-kit.md` |
| 2026-12-22 | Fable 5.1 (item 106, branch `claude/d100-item106`) | the user resumed the D100 chain; item 106 fixed in the test (two-interval step measure, spring bound 0.12, starved attempts re-run; the reds explained as the sampler's phase, no library change); 10 alone runs per OS green (27.0 / 17.5, 160 cases, one re-run), `FirstUseWarmTests` + `HeaderFittingContentTests` 40/40 on 27.0, 40/40 on 17.5 (547 s); handoff `docs/progress/M8b-d100-item106.md`; next item 108's kit | not measured |
| 2026-12-22 | Fable 5.1 (item 108 kit, same session, branch `claude/d100-item106`) | the native-comparison kit as `scripts/cost/run.sh -N` (NT = the D app's native page, T16 baseline b; cfg-nt.txt; D.patch's no-header native variant; design `COST-item108.md`), smoke-tested on 27.0; the run against native waits for an idle Mac and the user's go; handoff `docs/progress/M8b-d100-item108-kit.md` | not measured |
| 2026-12-23 | Fable 5.1 (item 108 run, same session, branch `claude/d100-item106`) | the user said "Start the run now": `scripts/cost/run.sh -N -l 27p:2,27f:2,175:2 -c long,short,nh` ran 23:02-04:55 (5 h 53 min; 27f batch 1 lost to other sessions' host load); result FAIL on every lane (about 2x native per frame at the median, 1.3-2.7x p95, 3-6x start row, the same without the header), documented in `docs/design/COST-item108.md` §5 and reopened as a diagnosis item; tables in `scripts/cost/reference/nt-*.txt`; handoff `docs/progress/M8b-d100-item108-run.md`. Next = the fold, the user's call. |
| 2026-12-23 | Fable 5.2 (items 108 + 107 design, branch `claude/d100-item106`) | the user asked for a strategy that keeps behaviour and brings the rendering cost near native, as a .md: `docs/design/COST-native-parity.md` (proposed D127): the saved 1020 runs re-read by phase (finger frames 1.4-2.8x native, the band 2.7-4.1x, the start frame 2.8-4.6x, rest equal, the 17.5 lift 18-20 ms), three readings of COST-item108 §5 corrected, the causes read in code with file:line, a per-phase pass rule, stages 0-6 with behaviour invariants and gates, seven decisions for the user; design only (no library, demo, test or kit change), nothing measured or built (host load 870-960 from other sessions); handoff `docs/progress/M8b-d100-cost-native-parity.md`. Next = the user's decisions, then Stage 0. | not measured |
| 2026-12-23 | Fable 5.2 (items 108 + 107, Stage 0 kit, branch `claude/d100-item106`) | the user accepted decisions 1, 2, 7 of `docs/design/COST-native-parity.md` §9 and said the run waits for the machine's load; Stage 0's kit built and committed (299b621): `scripts/cost/phases.py` (per-phase verdicts, cells, profiles, cadence, raw rows), the meter's touch events / instructions / cycles per frame, gesture programs in `ShortCostUITests`, the floor pages and the flush probe, `run.sh -S` suites with a Release app, `pool.py` fixed for runner lines; kit and docs only (no library, demo or test change); not built by Xcode or run (host load 530-740: `ps` took over a minute), checked by a type-check of the overlay and synthetic logs; handoff `docs/progress/M8b-d100-cost-stage0-kit.md`. Next = build, smoke, then the runs on an idle Mac. | not measured |
| 2026-12-23 | Fable 5.2 (items 108 + 107, Stage 0 first readings, same session, branch `claude/d100-item106`) | the kit built by Xcode (Debug + UI tests, Release), attribution built as an in-process stack sampler (`CostSampler.swift`, `attribute.py`, `dsc-extract.sh`), the main thread's instruction counter (`Mmain`, `Mev`), the lane hardened against a saturated Mac (resume whatever the exit code, logs copied after every test run, like-for-like viewports); check suite 36 of 36 runs and the floor suite to 43 of 84 on a private 27.0 simulator at load 400-1000, read in instructions only: design §2.6 (R1-R10) and the per-stage notes; then the calm gate's idle-CPU reading, the host sampler, the lock give-back, `phtab.py`, the runs' rows in `scripts/cost/reference/s0-*`; kit and docs only (no library, demo or test change); handoff `docs/progress/M8b-d100-cost-stage0-kit.md` rewritten. Next = the millisecond verdict on a calm Mac (one run armed), then floor / attr / 175 / 27f / size. | build rc 0; smoke 36/36 runs; floor 43/84 (stopped); no library suite (no library change) |
| 2026-12-24 | Fable 5.2 (items 108 + 107, Stage 0 calm gate, same session, branch `claude/d100-item106`) | the per-thread counter accepted by the user (72d72ba); the armed verdict run false-started in a lull of less than six minutes and held the UI lane lock 22 min for one warm-up run: stopped, its device deleted; `steady` (a calm that lasts 300 s at 40 % idle), re-reads after the boot and at the lock, `FALSESTART` (device deleted, hold doubled), no lock at the deadline, `scripts/cost/dryrun-lane.sh`; the run armed again. Kit and docs only. Next = unchanged: the millisecond verdict on a calm Mac, then floor / attr / 175 / 27f / size. | `dryrun-lane.sh` 24/24 (15/24 on the previous lane, as a control); no library suite (no library change) |
| 2026-12-24 | Fable 5.2 (items 108 + 107, Stage 0 stopped by the user, same session, branch `claude/d100-item106`) | the armed run waited 00:17–21:33 and measured nothing: from 10:53 the Mac was at 0–1 % idle in 62 % of the 10 s samples and calm for 11.5 min at most; the gate opened at 17:01 (`FALSESTART` at 17:07, perhaps the lane's own boot: handoff, Open) and at 21:32; asked to pause the other sessions the user answered "Not now, and won't soon" (a600211); asked whether to run Stage 0's instruction half on the loaded Mac the user answered "stop": the armed run stopped by a TERM (device deleted, lock never taken), nothing armed. Docs only. Next = nothing until the user's word; then the boot check, then the verdict run. | no run completed; a real lane showed `steady` twice and `FALSESTART` once; no library suite (no library change) |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0 resumed on the user's word, same session, branch `claude/d100-item106`) | the user: "resume", "reference COST-native-parity.md"; the Mac calm at last (no other simulator booted); boot check: one fresh 27.0 device's boot alone = 0 % idle for 1 min 45 s, load 202, below 30 only 3 min 12 s after the boot, so the false start of 2026-12-24 was the lane's own boot; the lane waits for the calm after the settle, 300 s at most (`settled`, `SETTLEMAX`, `SETTLED`; 9644f46; dry run 27 of 27); the millisecond verdict run armed at 00:25, its first calm batch measuring since 00:37 (`phases`, 27p, 2 x 180 runs, about 17 s a run). Kit and docs only. Next = the verdict when the run ends, then `floor`, `attr`, `phases` on 175 and 27f, `size` (handoff `M8b-d100-cost-stage0-kit`) |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the calm verdict on 27.0, same session, branch `claude/d100-item106`) | the verdict run ended clean at 02:40 (RC 0 twice, 320 kept runs, 16 pairs; one run void and one retaken under another session's simulator boot, `COST_IDLEMIN=20`); the kit's `start` and `lift` were cut one frame late (the display link's timestamp is a frame older than its tick, so a mark's own frame lies before the mark) and no touch-down row existed: fixed in `phases.py` / `phtab.py` (4f9172e; every other phase byte-identical on the saved rows); verdict = FAIL wherever something moves or a touch begins or ends, equal held / at rest / idle; finger frames 1.28–1.48x in ms and 1.7–2.65x in instructions; the lift 2.1–2.9x over two heavy frames, not 9–10x; the first touch-down of a launch 17–20 ms against 2.5–3.0 ms; F3's rise = cycles per instruction 4–5x at flat instructions on both pages outside 0.1–0.3 s after a burst (an efficiency core or cold caches: not read); design §2.7 (R11 to R19) + its §1, §2.3, §4, §5.0.1, §5.4, §8, §9 (decision 8 proposed), §10; README "The calm run"; the rows in `scripts/cost/reference/` (3.4 MB, a commit of its own); the remaining six suite runs armed as a chain at 02:51. Kit and docs only. Next = read each step of the chain as it ends (handoff, Next 1 to 3) |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the floor and the attribution on 27.0, same session, branch `claude/d100-item106`) | the chain's floor step ended clean at 03:40 (10 pairs) and its attribution step at 04:12 (45 of 45 runs); the meter was rebuilt in between to write each frame's instructions and cycles per kind of core (the kernel kept them apart already), gated on the first run; design §2.8 (R20 to R25: the pure-SwiftUI floor) and §2.9 (R26 to R33: the efficiency core behind F3 and what it does to milliseconds, the first touch = conformance lookups, F8 and part of the edge rows = XCUI's accessibility, the lift / start / touch-down / finger / clock frames attributed in instructions), the stages' measured bounds (§5.1 to §5.6), proposed decisions 9 to 11; kit: `cores.py`, `attrw.py`, the meter's split, reference data (floor rows, the attribution bundle), README; one unsampled re-run of the verdict cells with the split added to the chain (`sp27p`); no library, demo or test file changed; nothing pushed; chain still running (17.5, sp27p, size, forced) |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the verdict on 17.5, same session, branch `claude/d100-item106`) | the chain's 17.5 step ended clean at 06:12 (RC 0 twice, 320 kept runs, 16 pairs, host idle median 68–69 %); before it: the lift's and the start's update inside a write located in the source (a change of transaction within one event), a native page with controls measured at its first touch in saved runs (190 M), a later touch-down's excess named (the pinch on a page that cannot zoom), `phases.py` extended with the split per core type and replaced between two steps; design §2.10 (R34 to R41: 17.5 fails every moving row by more than 27.0, the excess is work per row of content, the first lift of a launch = F5, a held finger fails in ms at equal instructions, both pages on the same kind of core), R30 / R31 / R27 rewritten, §8 rows; kit: `phases.py` (`Pcyc` / `Ecyc`, rows with the split), `attrw.py` (`A<B`), the second set of floor pages (typechecked) and the suite `floor2`, reference rows for 17.5; chain queue: `attr175` and `size175` added, the second floor suite's build and lanes appended; no library, demo or test file changed; nothing pushed |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the floor and the attribution on 17.5, same session, branch `claude/d100-item106`) | the chain's 17.5 floor step ended clean at 06:58 (143 runs, 10 pairs) and its attribution step at 07:25 (45 of 45 runs, host idle median 69 %); design §2.11 (R42 to R48: on 17.5 the smallest pure-SwiftUI scroller is 1.7x native's instructions and 1.35–1.45x its ms per finger frame; the held frame = the clock; the edges' floor at native from the second drag on; a SwiftUI-animated effect stays on the main thread there; a flush performed from the gesture is drawn with the move on 17.5, one frame late on 27.0) and §2.12 (R49 to R55: the 17.5 runtime's SwiftUI has no local symbols, so the run is read by run-loop root; two graph updates per library finger frame against one on the bare structure and on 27.0; the per-row cost in the update that draws the write, named on 27.0 as the rows' layer update, safe-area resolution, responder and accessibility; a graph update inside the offset's setter at every start; the first lift's first use = conformance lookups under one graph traversal); kit: `roots.py`, program `fl2`, suites `fling2` / `floor2`, and, written and queued, a third set of floor pages with suites `floor3` / `floor3s` (not committed until built); the queue reordered at 07:46 so that the third set runs on 17.5 first; reference data in three commits (931318f, cb3edab, 8c7741a); next: the size sweep on 17.5 (running), the build, the third set; handoff `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the size sweep on 17.5, same session, branch `claude/d100-item106`) | the chain's 17.5 size step ended clean at 08:10 (187 runs, none left, host idle median 67 %); design §2.13 (R56 to R59: per row and finger frame native 0.027 M instructions, the bare one-gesture page 0.082 M, the library 0.107 M; the library's first start and lift superlinear in the row count, 388 / 380 M and 34 / 55 ms at 300 rows, one 3.6 s frame at 3000 rows, 3.6 G and 273–291 ms with controls at 300 rows, absent on the bare structure; the touch-down's excess 0.009 M a row; a bare clock frame 2.2x native's deceleration frame; the held frame flat in size); the rows committed as reference data (c04106b) and recomputed byte for byte by `phases.py --from`; the third set of floor pages typechecked, built (08:13) and committed (6ef948b), its 17.5 lane running since 08:15 with the library page at 300 rows and three drags added; eight 300-row edge cells added to `floor2` (the gates' flip alone); a fourth set written, typechecked and committed (bd4305f: the library's named spaces, safe-area modifier, rows without the safe-area background, a visual effect's offset, and the library's static chain rebuilt in scratch) with its sampled suite `floor4` and build step queued; the queue reordered (27.0's size sweep next); next: read the third set on 17.5, then the 27.0 sweep; handoff `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the third set of floor pages on 17.5, same session, branch `claude/d100-item106`) | the chain's `floor3175` step ended clean at 09:50 (286 runs, none left, host idle median 88 %); design §2.14 (R60: every drag's start and lift grow with the content, 1.30 and 1.17 M instructions per row, 31–37 ms each at 300 rows; R61: no pure-SwiftUI way of moving rows is cheaper per row; R62: accessibility is 0.006 M per row and frame on native as on the floor page; R63: rows moved by a UIKit layer are at native's cost, a measured bound; R64: the transacted write is free, R50's candidate refuted, the 1.9 M located by root and AttributeGraph entry point without its cause; R65: the geometry group and the touch-down), §5.6 read at the 17.5 floor, §5.7's note, proposed decision 12 (17.5's floor: the user's), proposed decision 10 amended; the rows committed (962f9f0); a fourth set of floor pages written, typechecked, built (09:53) and queued as suite `floor4` (45 sampled cells; page B23M bisects the library's static chain by launch-argument mask without further builds); next: 27.0's size sweep (running), then the second and fourth set on 17.5; handoff `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the size sweep on 27.0, same session, branch `claude/d100-item106`) | the chain's `size27p` step ended clean at 10:45 (187 runs, none left, host idle median 87 %); design §2.15 (R66: the library's first start and lift grow with the content on 27.0 too, 0.78 and 0.82 M instructions per row from 30 to 300 rows and 82 times the cost for ten times the rows after that, 17.6 ms and 32 ms at 300 rows, a second each at 3000; R67: per row and finger frame native 0.014 M, the bare page 0.039 M, the library 0.047 M, so the floor fails on long content on 27.0 as on 17.5; R68: a stepped clock frame's floor is 1.71x native's instructions at equal content, R24 corrected; R69: with a Button and a Toggle a row both pages have a first-touch frame of 0.95 s at 300 rows; R70: the first touch-down grows per row on every page), §1, §5.3 to §5.6, §8 and §10 read after it, proposed decision 12 reworded for every OS line (043b04e, bf9a550); the rows and the short suite `edge` committed (62cec58); the fifth set of floor pages built at 10:48 (pages Z, BN, BN23, BN4, BNe, BNp, B0e; suite `floor5`); next: `edge27p` (running), then the second, fifth and fourth set on 17.5; handoff `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the start and the lift attributed on 27.0, same session, branch `claude/d100-item106`) | a short suite `edge` (12 of `floor4`'s cells) put at the queue's head and run 10:50–11:24 (60 runs, none left, host idle median 89 %); design §2.16 (R71: every drag pays; R72: any environment write above the rows, the hit-testing gate free; R73: two thirds is accessibility attachments per gesture modifier above the content, only with an accessibility client, which XCUI is; R74: that part is the quadratic one; R75: what every user pays, estimated; R76: with controls the platform's hit test at every drag's start on 27.0), §1, §2.15, §5.4, §8, decision 5's measured facts and §10 read after it (d2136c2, fcf0f97, cf06ba1); rows and the plain-row cells' raw files committed (e126429); the sixth set of floor pages and suite `edge2` written and typechecked (0623833, c3f2021), its build and lanes queued; B1u added to `floor5` and its two lanes moved up (e8aa3e5); next: `floor5175` (running; read BN's notes first), `pebuild5`, `edge227p`; handoff `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: an edge without an accessibility client, the fifth set on 17.5, the seventh set, same session, branch `claude/d100-item106`) | a run driven by hand on 27.0 without an accessibility client (a hold step in the chain, `simctl launch` with the UI test's arguments, the drags as `touch_path` calls of the desktop app's simulator tool; 12:40–13:12, 15 runs, every run `AX start=1 end=1`): design §2.17 (R77: no attachments without a client, the start a tenth and the lift a seventh of XCUI's; R78: what every user pays, 23 M an edge on the bare flip page, the library's start 47 M and lift 48 M in two frames; R79: 3000 rows without a frozen second; R80: the library's finger frame grows faster than the rows on 27.0, SwiftUI re-inserts every row's layer per frame), §2.16's estimate corrected, kit `handrun/` + `cellcmp.py` + reference data (683d27d); the fifth set on 17.5 read (`floor5175`, 11:26–12:33, 189 runs): design §2.18 (R81: rows moved by a UIKit layer 1.13x native's instructions per finger frame at 300 rows; R82: rows in SwiftUI's own ScrollView moved through a scroll reader 1.47x, its excess the reader's own update at every event; R83: the rows' background resolving the safe area is 43 % of the library's finger frame, native pays nothing; R84: the library's optional parts; R85: the edges do not depend on the rows' background), reference rows and a sample pack (95a16fc, 7225551); a seventh set of floor pages in kit scratch, typechecked, its build queued (6fa8cbc: B1y, B1w, B1z, B1j, B1b, Z masks 64 / 96, a probe of where the rows are drawn; suite `rowsbg`, 30 cells); next = read `edge227p`, then the seventh set on both OS lines (does anything in pure SwiftUI end the rows' safe-area chain), then decision 12 to the user; `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the sixth set on 27.0, same session, branch `claude/d100-item106`) | the sixth set on 27.0 read and written up (design §2.19, R86 to R89, a1bd896; XCUI sessions): the flip costs one accessibility pass per gesture modifier above the content (61 M each at 300 rows; the library has three), rows hidden from accessibility remove it (a control), the faster-than-linear finger frame on 27.0 is the floor's (the bare page 216 M an update at 3000 rows against native's 44 M; SwiftUI re-inserts every row's layer per frame), rows with controls freeze the native page's start too under XCUI; `phases.py` reads runs cut short by the meter's window (`COST_PARTIAL=1`); reference rows and a sample pack; floor page BNs and suite `rowsbg18` (7e31a21); the seventh set's build passed, its 17.5 lane running; next = read `rowsbg175` and `rowsbg27p` (design §2.20), then decision 12 to the user; `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the seventh set on 17.5, same session, branch `claude/d100-item106`) | the seventh set's 17.5 lane read and written up (design §2.20, R90 to R93, 44c1f44; 30 cells, 150 runs, 4 kept): a scroll view ends the rows' safe-area chain and nothing else in pure SwiftUI does (every edge consumed above the effect, the library with `.always`: no change; the suspect of §2.18 refuted); the rows inside a scroll view that cannot scroll, moved whole, 1.18–1.23x native's instructions per finger frame and 1.02–1.12x its milliseconds at 300 and 3000 rows; an effect ignored by layout 0.87x (a bound); one page void (the test's start point lay below the screen: the kit's fault, fixed in the eighth set); an eighth set of floor pages (fb13dfe, 5cbe4da: the library with that structure through its public API, the layout-blind move committed at the lift, a probe of tall row backgrounds), suites `rowsbg3` + `rowsbg3r`, queued after the 27.0 lane with a build of its own; reference rows and a sample pack; next = read `rowsbg27p`, the eighth set, then decision 12 to the user; `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (items 108 + 107, Stage 0: the seventh set on 27.0, then PAUSED, same session, branch `claude/d100-item106`) | the seventh set's 27.0 lane read and written up (design §2.20, R95 to R98; 38 cells, 190 runs, 4 kept): the scroll view moved whole holds on 27.0 (1.20x / 1.28x native's instructions at 300 / 3000 rows), the effect ignored by layout does not (3.56x at 3000 rows), the geometry group is the larger part of the bare page's frame at 3000 rows there (90 against 216 M an event), UIKit-moved rows below native (0.87–0.89x); an attribution of the 17.5 lane at 3000 rows (R94: the touch event is per row on 17.5, native's too; the two cheap structures remove different halves of the commit); five more pages in the eighth set (B1zb, B1zc, B1ue, B1ul, B1ne); reference rows and packs for both lanes; `scripts/cost/chain/` (the chain's scripts and queue, for the resume); PAUSED at 17:00 on the user's word, the chain stopped between two steps; next = RESUME on the user's word (handoff Next 0, 17:05): eighth set's build and two lanes, then decision 12 to the user; `docs/progress/M8b-d100-cost-stage0-kit.md` |
| 2026-12-27 | Fable 5.2 (push on the user's word, same session) | the user: "push everything from every session that needs to, to the remote repo"; four branches held work `origin` lacked and were pushed, none forced, each checked with `git ls-remote`: `claude/d100-item106` (new there, 117 commits), `main` (5 docs commits of ITEM134-s0, → 066fe49), `claude/hungry-rosalind-94fcbd` (14, → 68116f9), `claude/item132-diagonal-offset` (4, → b544e9c); 92 other branches already in sync, no worktree with uncommitted changes; statements in older notes that these are "not pushed" are superseded by this row; a later push needs the user's word again; `docs/progress/M8b-d100-cost-stage0-kit.md` |
