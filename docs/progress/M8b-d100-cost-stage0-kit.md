# M8b-d100-cost-stage0-kit handoff · 2026-12-23 · Fable 5.2
Status: partial, PAUSED ON THE USER'S WORD (2026-12-27 17:00: "yes pause the handout for the resume"). The chain was
  stopped BETWEEN two steps (stop file found at 16:59:39, before `pebuild7`): no run was lost, no simulator and no
  UI lock of this session is left, the queue is intact. RESUME = Next 0 (17:05). The branch was PUSHED at 17:07 on
  the user's word, with the three other branches that held unpushed work (Changed, 17:10). Bullets marked 17:05 under
  Changed, Open and Next are the state at the pause.
  LATEST RESULT (17:05): the seventh set on 27.0 is IN (design §2.20, R95 to R98): the scroll view moved whole
  HOLDS on 27.0 (B1z 1.20x native's instructions at 300 rows, 1.28x at 3000, 1.16x its milliseconds), so (d1) is
  near native on both OS lines; the effect ignored by layout does NOT (B1b 1.2x at 300 rows, 3.56x at 3000: on
  27.0 the cost is the display list's); the geometry group is the larger part of the bare page's frame at 3000
  rows on 27.0 (90 M an event without it, 216 M with it); rows that UIKit moves are below native there (0.87–0.89x).
  BEFORE THAT (15:30; bullets marked 15:30): the seventh set on
  17.5 is IN (design §2.20, commit 44c1f44): on 17.5 a pure-SwiftUI structure reaches native's milliseconds on long
  content, as a FLOOR (the rows inside a scroll view that cannot scroll, moved whole by the effect: 1.18–1.23x
  native's instructions per finger frame and 1.02–1.12x its milliseconds at 300 and 3000 rows; the bare page
  2.66x / 2.97x); an effect that layout ignores is below native (0.87x; a bound, nothing under it sees the move);
  consuming the safe area above the effect changes nothing, in the library too (the suspect of 13:55 is refuted).
  The set's 27.0 lane runs since 15:25 (about 17:00), then the eighth set's build and lanes.
  BEFORE THAT (14:25; bullets marked 14:25): the sixth set on
  27.0 is IN (design §2.19; XCUI sessions, so with an accessibility client): the flip costs one accessibility pass
  per gesture modifier above the content (111 / 172 / 233 M instructions at each edge at 300 rows for one / two /
  three modifiers; the library has three and equals the three-modifier page), rows hidden from accessibility remove
  the term (the library's edges 220–230 M to 37–50 M; a control, not a remedy), and the finger frame that grows
  faster than the rows on 27.0 is the FLOOR's (the bare page 216 M an update at 3000 rows against native's 44 M,
  70 M of it SwiftUI re-inserting every row's layer; the library adds 14–17 %). The seventh set's build passed
  (14:14) and its 17.5 lane runs since 14:16.
  BEFORE THAT (13:55; bullets marked 13:55): a run driven by hand
  WITHOUT an accessibility client is IN on 27.0 (design §2.17): the library's start costs 23–25 M instructions and its
  lift 33 M at 300 rows where XCUI's sessions read 220 and 232 M, so 86–89 % of those edge frames is the client's;
  no frozen second at 3000 rows; the finger frame is unchanged and is the larger cost on long content (258 M and
  18 ms at 3000 rows against native's 43.5 M and 5.2 ms). The fifth set of floor pages on 17.5 is IN (design §2.18):
  per finger frame at 300 rows, rows moved by a UIKit layer cost 1.13x native's instructions (0.93x in ms), rows in
  SwiftUI's own ScrollView moved through a scroll reader 1.47x (1.13x), and 43 % of the library's finger frame is
  every row's background resolving the safe area again (native's scroll view pays nothing for it). A seventh set
  (suite `rowsbg`, 30 cells) asks whether pure SwiftUI can end that chain; its build and both lanes are queued first.
  EARLIER: The millisecond verdict on 17.5 is IN (06:12 on 2026-12-27, a calm Mac, two batches, 320 kept runs,
  16 pairs; design §2.10): the ZTron page fails every moving row and every touch edge in both units, by more than on
  27.0 (a finger frame 2.6x native's instructions and 1.9–2.4x its milliseconds, a start 5.2–6.1x, a lift 3.2–3.5x,
  the first lift of a launch 12x and 13–15 ms, deceleration frames 3.3–3.7x), and a held finger fails in milliseconds
  with equal instructions. Its excess over 27.0 is work per row of content (0.11–0.12 M instructions per row per
  finger frame; 27.0 0.05; native 0.025). The floor on 17.5 is IN (06:58, 10 pairs; design §2.11): the smallest
  pure-SwiftUI scroller costs 1.7x native's instructions and 1.35–1.45x its milliseconds per finger frame there (27.0:
  at native), the held frame's cost is the clock, and from the second drag on the lift, the start and the touch-down
  have a floor at native. The attribution on 17.5 is IN (07:25, four sampled runs a cell; design §2.12): SwiftUI's
  names are stripped in that runtime, so it is read by run-loop root (`scripts/cost/roots.py`). The floor's excess is
  SwiftUI's update of the moved rows; the library page updates the graph twice in a finger frame (the gesture's write
  2.0 M, the clock's tick 1.8 M) where its bare structure and 27.0 update once; the cost per row sits in the update
  that draws the write, and 27.0 names the per-row rules (layers, the background's safe-area resolution, responders,
  accessibility); the first lift's first use is conformance lookups under one traversal of the graph. A third set of
  floor pages (seven ways of moving rows at 30 and 300 rows, the library's transacted write under a clock, rows moved
  by a UIKit layer as a measured bound) is IN on 17.5 (09:50, 286 runs, 10 pairs; design §2.14): EVERY drag of the
  library page pays the start and the lift that grow with the content (370–388 M instructions and 31–36 ms at each
  start, 324 M and 37 ms at each lift at 300 rows, against native's 10.7 M / 2.0 ms and 2.8 M / 2.3 ms; per row 1.30
  and 1.17 M); no pure-SwiftUI way of moving the rows is cheaper per row (0.078–0.085 M a row and frame against
  native's 0.027 M, with or without a geometry group, a compositing group, a clip, an offset); rows hosted in a UIKit
  view and moved by its layer cost what native's cost (1.01x at 30 rows, 1.14x at 300; a measured bound in kit
  scratch, NOT a proposal; proposed decision 12 puts 17.5's floor to the user); the transacted offset write is free
  (B23t = B23), so the candidate for the library's 1.9 M over its bare structure is refuted. The size sweep on 17.5 is IN
  (08:10, 187 runs, 10 pairs; design §2.13): per row and finger frame native costs 0.027 M instructions, the bare
  one-gesture page 0.082 M, the library 0.107 M (three quarters of the library's cost per row is the bare
  structure's); the library's first start and first lift grow faster than the content (28, 388 and 58 400 M
  instructions at 30, 300 and 3000 rows; 34 ms and 55 ms at 300 rows, a 3.6 s frame at 3000 rows; 273 ms and 291 ms
  with a Button and a Toggle per row at 300 rows), which the bare structure does not have; a clock frame's floor is
  2.2x native's deceleration frame at equal content. A fourth set is BUILT (09:53, `pebuild3` rc 0) and queued, suite
  `floor4`, 45 sampled cells: the library's static wrappers rebuilt in scratch piece by piece and by a launch-argument
  mask (page B23M: a further bisect is a new cell, no build), D11's flip half by half at 300 rows (the `.disabled`
  gate alone, the hit-testing gate alone, a custom environment value in its place), the leaf-level transaction
  under a clock (B23c), the library and the native page at 3000 rows with three drags. The attribution on 27.0 is IN (04:12, four runs a cell at 4000 Hz, with the meter's new split per kind
  of core; design §2.9): F3's rise is the efficiency core (the host moves the main thread there about 0.3 s after a
  touch, 5–6x the cycles per instruction, and keeps a heavier page on the fast cores longer, so busy ms compare the
  pages at different cores; at equal cores a finger frame costs D 1.49–1.80x native, its bare structure 1.09–1.27x,
  one gesture 0.93–1.17x); the first touch is 71–75 % conformance lookups of the Swift runtime for SwiftUI's gesture
  types; the 73–76 M frame of every first drag is the accessibility runtime XCUI switches on; the lift's and the
  start's 11–12 M over the bare structure are graph updates run inside the observable writes, the flip's environment
  and accessibility work and gesture machinery (the library's own code 3–4 %). Proposed decisions 10 (the time unit)
  and 11 (the first-touch row). The floor on 27.0 is IN too (03:40, 10 pairs; design §2.8): the smallest pure-SwiftUI scroller is at
  native in milliseconds on finger frames and 4–12 % above it in instructions (30 % like for like), so §5.6's gate is
  reached on the finger rows; the first touch of a launch is the bare structure's (65 M and 14 ms for one SwiftUI
  gesture against UIKit's 25 M and 2.8 ms); the lift, the later touch-downs and starts and every clock frame have a
  floor at or below native. The millisecond verdict on 27.0 preferred is IN (2026-12-27, a calm Mac, two batches, 320
  kept runs, 16 pairs; design §2.7): the ZTron page fails every row in which something moves or a touch begins or ends, in
  milliseconds and in instructions, and equals native held, at rest and idle. The kit's start and lift rows were cut one
  frame late and are corrected, and a touch-down row is new (4f9172e). Stage 0's remaining suites are RUNNING as a
  chain since 02:51 (done: floor and attribution on 27.0; phases, floor, attribution, size sweep and third set on
  17.5; the size sweep on 27.0 (IN at 10:45, design §2.15: the start and the lift that grow with the content are on
  27.0 too, 17.6 ms and 32 ms at 300 rows and a second each at 3000; per row and finger frame native 0.014 M, the
  bare page 0.039 M, the library 0.047 M, so the floor fails on long content on 27.0 as on 17.5); the builds of the
  second to fifth set; the short suite `edge` on 27.0 (IN at 11:24, design §2.16: every drag pays the start and
  the lift; they are an environment write above the rows, D11's `.disabled`; two thirds of them at 300 rows and
  nearly all at 3000 is SwiftUI re-deriving every row's accessibility attachment per gesture modifier above the
  content, done only with an accessibility client, which XCUI is; the hit-testing gate is free); running since
  11:26: the fifth set on 17.5; queued in this order: the build of the sixth set, the sixth and the fifth set on
  27.0, the sixth, second and fourth set on 17.5 with the forced path's verdict between, the forced floor, the
  third set sampled, the second and fourth set on 27.0, the two-fling suite on 17.5 and on 27.0, the verdict cells
  on 27.0 again with the split; until after midnight if the Mac stays calm). Stage 0 has not exited. No library, demo or test file changed. (Resumed on the user's word
  on 2026-12-27: "resume", then "reference COST-native-parity.md"; the stop of 2026-12-24 is lifted.)
Changed (branch `claude/d100-item106`, PUSHED 2026-12-27 17:07 on the user's word, see the first bullet; `scripts/cost/` and docs only):
- (17:10) PUSHED on the user's word ("push everything from every session that needs to, to the remote repo"): `origin` =
  `github.com/NiccoloBargioni/ZTronScrollView`; four branches held work the remote lacked and went up, none forced:
  `claude/d100-item106` (new branch there, 117 commits, tip dc20e14), `main` (5 docs commits of ITEM134-s0, 780e6d5 →
  066fe49), `claude/hungry-rosalind-94fcbd` (14 commits, → 68116f9), `claude/item132-diagonal-offset` (4 commits, →
  b544e9c); each checked against `git ls-remote` afterwards. The other 92 local branches were already in sync;
  `claude/elegant-bartik-78256a` has no branch on the remote and no commit the remote lacks (nothing to push). No
  session's worktree held uncommitted changes. That word covered that push: a later push needs the user's word again
  (this handoff's own bookkeeping commit went up with it, in the same request).
- The user accepted decisions 1, 2 and 7 of `docs/design/COST-native-parity.md` §9 ("Accept. We will run when the machine
  load drops"): the per-phase pass rule, Release carries the verdict, the instruction counter in the kit only (55ae767).
- 299b621 to 8b26750: `phases.py` (a verdict per phase of each gesture; `--cells`, `--profile`, `--cadence`, `--rows` /
  `--from`), gesture programs in `ShortCostUITests` (`n`, `f`, `n3`, `n2`, `fl`, `t`), the meter's `ev` / `ins` / `cyc`, the
  floor pages B1–B6, B23 and the flush probe BP, `run.sh -S <suites>` with a Release app beside the Debug one.
- d5453d5, b8d5c6e, 01c63fd: both apps and the UI tests build (`run.sh --build-only`). The meter reads the main thread's own
  instructions (`mi` / `mc`; `Mmain` per frame, `Mev` per touch event). Attribution is the kit's own stack sampler in the
  app (`CostSampler.swift`, `attribute.py`, `dsc-extract.sh` for iOS 27.0's frameworks). The lane resumes a test run that
  ended early whatever its exit code, copies the meter's log after every test run, keeps a device it could not read.
  Viewports like for like (`-ZTronCostNoChrome`, `rel-NTs-nh`, `rel-Dc-nh`).
- 0de8160: `calm` also needs 10 % of the CPUs idle (a reading that cannot wrap), `hostidle.py` samples the host beside
  each batch and `phases.py` files each run's lowest sample (`host.idle.min`; `COST_IDLEMIN` voids below it, off by default);
  a lane that waits for a calm Mac after an abort gives the UI lane lock back; `rel-NTs-nh` in `floor`; `attr` at 4000 Hz
  with B23; `phtab.py` (pair lines as a table in one unit); the two runs' rows in `scripts/cost/reference/s0-*`.
- Design: §2.6 (readings R1–R10), §1 "After the first readings", a "Read" note at Stages 1, 3, 4 and 6, §8's third column,
  notes at decisions 3, 4 and 7, §10's proposed order, appendix B's read column, §5.0.1 rewritten.
- 72d72ba: the user's acceptance of the per-thread counter recorded (design §9).
- This commit (2026-12-24): a batch opens only on a Mac that stays calm. `steady` in `lib.sh` (calm at every reading
  through `CALM_HOLD` = 300 s), `CALM_IDLE` 40 (was 10); `lane.sh` reads the Mac again after the settle and once the UI lane
  lock is held, and where it is loaded again runs no test, gives the lock back, deletes its device and waits with twice
  the hold (`FALSESTART`); the wait after a `COSTABORT` uses `steady` and takes no lock at the deadline; a waiting lane
  writes its readings to the progress log about every 30 min. `dryrun-lane.sh`: that gating against a scripted host.
- 9644f46 (2026-12-27): the reading after the settle waits for the calm, `SETTLEMAX` seconds at most (300; `settled` in
  `lane.sh`, `SETTLED <time> after <s> s` in the status file), and `FALSESTART` names its reason; `dryrun-lane.sh` has
  the case (scenario D); README, "The boot loads the Mac by itself".
- 4f9172e (2026-12-27): `phases.py` takes `start` and `lift` from 26 ms before their mark (the frame that handles the
  event; the display link's timestamp is one frame older than its tick) and has a `down` phase; `phtab.py`; README.
- 2026-12-27, docs: design §2.7 (the calm run: tables, R11 to R19, two corrections to §2.6), its §1, §2.3, §4, §5.0.1,
  §5.4, §8, §9 (decision 8, proposed) and §10; README "The calm run"; the run's rows in
  `scripts/cost/reference/s0-phases-27p-2026-12-27-rows.tsv.gz` (3.4 MB, a commit of its own).
- 2026-12-27, 06:00 to 08:10: design §2.10 (518805a), §2.11 (88575b8), §2.12 (b66d4d1), §1 and appendix B (3bb1688,
  fe0095c); the kit's `roots.py` (b66d4d1: a phase's instructions by run-loop root, by what is on the stack and by
  the leaf's image), program `fl2` and the suites `fling2` and `floor2` (20e9a15, bdf9126), the bare pages at 30 and
  300 rows and the clock pages at 60 rows in `size` (20e9a15, ffa63ef); reference data, each a commit of its own:
  `s0-phases-175-2026-12-27-rows.tsv.gz` (8c7741a), `s0-floor-175-2026-12-27-rows.tsv.gz` (931318f),
  `s0-attr-175-2026-12-27.tar.gz` (cb3edab).
- 6ef948b: the third set of floor pages in `harness/overlay/.../CostFloorScreens.swift` (floorB1v, B1n, B1c, B1k,
  B1g, B1o, B1a, B0p, B0a, B23t, B1u; design appendix B) and its suites `floor3` / `floor3s` in
  `configs/cells-s0.txt` (26 cells, 37 pairs each, the library page at 300 rows with three drags among them);
  typechecked and built by `pebuild2` at 08:13 (rc 0, both apps carry the markers).
- c04106b, b4db4bb, f39ccc1: the size sweep on 17.5: its rows (`s0-size-175-2026-12-27-rows.tsv.gz`, recomputed byte
  for byte by `phases.py --from`), design §2.13 (R56 to R59) and §1, README; `floor2` gains eight sampled cells at
  300 rows (the library and the native page with three drags, plain rows and rows with controls; the content
  gates' flip alone, BF against BW0).
- bd4305f, e0baa32, 8249e5d, b641452, 3dffd58: the fourth set (floorB1s, B1i, B1e, B1x, B23L; `FloorLibraryChain` =
  the library's static wrappers in the library's order with no library code; B23M = the same chain with each
  wrapper behind a bit of `-ZTronCostChainMask`; BFd / BFh / BFe = D11's flip half by half; B23c = the leaf-level
  transaction under a clock) and its sampled suite `floor4` (45 cells, 48 pairs: also the library and the native
  page at 3000 rows with three drags); typechecked, built by `pebuild3` at 09:53 (rc 0, markers found, the previous
  apps in `…/scratchpad/s0/apps-old3`).
- 962f9f0, 953bf8b, 87ca1a1: the third set on 17.5: its rows (`s0-floor3-175-2026-12-27-rows.tsv.gz`, 3.2 MB;
  `phases.py --from` recomputes the lane's table but for a last digit in 5 lines of 2206, the saved times being
  rounded), design §2.14 (R60 to R65), §1, §5.6 read at the 17.5 floor, §5.7's note, proposed decision 12; README.
- b8b88b7: proposed decision 10 amended (the equal-core unit is one kind of core on both sides; 17.5 runs its late
  frames on efficiency cores).
- (13:55) 683d27d: the run without an accessibility client. Design §2.17 (R77 to R80) with corrections to §2.16's
  R74 / R75 (the estimate without a client was wrong), §1, §5.4, §8, decisions 5 and 12's facts, §10. Kit:
  `scripts/cost/handrun/` (`hold.sh` takes the UI lane lock and a private device, `noax.sh` starts the app by
  `simctl launch` with the UI test's arguments and collects the meter's log, `points.py` gives the drags' points),
  `cellcmp.py`, README "A run without an accessibility client", reference `s0-noax-27-2026-12-27-rows.tsv.gz` and
  `.tar.gz` (the two sampled library runs). The drags are `touch_path` calls of the desktop app's iOS Simulator
  tool: one screenshot per device first (auto mode refuses simulator input before one), never `inspect` or
  `read_screen` (they attach an accessibility client). The kit's `handrun/` scripts were checked for syntax and
  arguments; the run itself used their scratch originals.
- (13:55) 95a16fc, 7225551: the fifth set on 17.5. Design §2.18 (R81 to R85), §1, §8, decision 12's facts, §10,
  appendix B; README; reference `s0-floor5-175-2026-12-27-rows.tsv.gz` (2.1 MB) and `.tar.gz` (4.5 MB: samples and
  frame log of the six 300-row cells of the table by run-loop root; `roots.py` on the unpacked pack reproduces it).
- (17:05) The seventh set's 27.0 lane (`rowsbg27p`, 15:25 to 16:57, rc 0, 190 runs, none left, 4 kept; host idle
  median 88 %, one sample of 2364 below 10 %): design §2.20's 27.0 block (table, by-root table at 3000 rows, R95 to
  R98, §1, decision 12's fact block, the plan bullets), README paragraph with its recompute commands (run: the
  lane's own table but for 13 tied `idle` rows), reference rows `s0-rowsbg-27p-2026-12-27-rows.tsv.gz` (2.2 MB) and
  a LEAN pack `s0-rowsbg-27p-2026-12-27.tar.gz` (4.3 MB: one kept run of rel-NTs-nh3000, B1r3000, B1n3000, B1b3000,
  B1z3000, B1u3000; two of rel-NTs-nh300, B1r300, B1z300, B1u300; `roots.py` on it gives the design's by-root table).
  The lane's full output is in the scratchpad only (`S/s0/out-rowsbg27p`, 55 MB of samples).
  What it reads, second drag's finger frame, M main-thread instructions (300 rows: median frame; 3000 rows: per
  touch event), native 5.9 / 44.4: bare page 13.3 / 216.0; B1j, B1x the same; B1e 7.4 / 158.1; B1b 7.2–7.4 / 158.1;
  B1y 11.4 / 198.4; B1z 7.1 / 56.8; BN 7.5–7.8 / 57.1; BNs 10.4–10.5 / 83.3; B1u 5.2–5.3 / 38.4; B1n (no group) - /
  89.8; B1c, B1g, B1k - / 216.0–216.4; B1o - / 224.8; the library at 300 rows 17.7–18.2, with plain rows 10.7–11.3,
  with `.always` 16.8–17.3 (0.92–0.93x of its `.automatic` twin). B1w void again (same build).
- (17:05) One more page in the eighth set after the early look at that lane (4ce79df): `floorB1ne` = no geometry
  group and rows that do not read the safe area (a bound), with `rel-B1n300` and the reference `rel-B1n3000`.
  Suite `rowsbg3` is now 22 cells, `rowsbg3r` 14 references, 51 pairs: 180 runs a lane with 5 reps, about 80 min.
  `S/tools/pe-build7.sh` also checks the marker `floor.group.absent`. Typechecked rc 0, NOT built.
- (17:05) `scripts/cost/chain/`: copies of the scratch scripts a resume needs (`chain.sh`, `pe-build7.sh`,
  `hostwatch.sh`, `read-rowsbg.sh`, `read-rowsbg3.sh`, `early.py`, `incl.py`) and the queue as it stood at the pause
  (`queue-2026-12-27.txt`), with a README. The scratchpad is not durable; these are.
- (15:45) 9b2810d, 8e4aa8b: FOUR MORE PAGES in the eighth set (kit scratch, typechecked rc 0, NOT built yet; suite
  `rowsbg3` then 19 cells + 13 references in `rowsbg3r`, 43 pairs; `S/tools/pe-build7.sh` also checks the marker
  `floor.uikit.move`), after an attribution of the 17.5 lane at 3000 rows (design §2.20's second by-root table
  and R94; `COST_PARTIAL=1 roots.py … late 2 <the seven 3000-row cells>` on `S/s0/out-rowsbg175`): the touch event
  costs 24–33 M at 3000 rows on every page whose rows share the touched view's graph, NATIVE INCLUDED (27.9 M),
  and 2.8 M on B1u; the commit has two halves: under a graph update (native 54.5, B1e / B1y / B1z 66–73, B1 172,
  B1b 0.2, B1u 59.7) and the rest = display list and layers (native 0.6, B1z 1.0, every other page 34–48, B1b
  44.6). So B1z removes the display-list half, B1b the graph half, and no measured page has both.
  `floorB1zb` = B1z's inner scroll view moved by `FloorBlindLeaf` (prediction: about 30 M a frame at 3000 rows, a
  third of native's; a bound, as B1b); `floorB1zc` = that move committed at the lift (`FloorBlindOrCommitLeaf`,
  `commits` in `pull`); `floorB1ue` = B1u with plain rows (`FloorHosted(plain:)`); `floorB1ul` = B1u moved through
  `target.layer.setAffineTransform` (`FloorMover.layerOnly`: UIKit tells no geometry observer, SwiftUI does
  nothing while the rows move). The two UIKit cells run with `-ZTronCostDrawn 1` (they are not in
  `FloorDrawn.kinds`).
- (15:30) 44c1f44: the seventh set on 17.5. Design §2.20 (R90 to R93; §1, §8, decision 12's fact block, §10,
  appendix B rows for B1bc and Zs / Zn), README (the set's paragraph with its recompute commands; `rowsbg3` and
  `rowsbg3r` in the suite list; `-ZTronCostDrawn`), reference rows `s0-rowsbg-175-2026-12-27-rows.tsv.gz` (1.6 MB)
  and the pack `s0-rowsbg-175-2026-12-27.tar.gz` (2.7 MB: names, status, filtered frame log, 28 sample files of
  the seven 300-row cells of the by-root table). Checked before the commit: the README's recompute command gives
  the lane's own table but for seven rows of the `after` and `idle` phases whose values tie at the file's precision
  (a ratio or a sign count moves by one step, no verdict changes); `roots.py` on the unpacked pack gives
  the by-root table to the digit.
  What it reads, per finger frame of the second and third drag, M main-thread instructions at 300 / 3000 rows
  (ms): native 9.8 / 84.3 (2.05 / 9.08); bare page 26.1 / 250 (2.95–3.02 / 24.3); B1j (every edge consumed) 26.1 /
  250; B1i, B1x 26.1; B1e (plain rows) 14.9 / 139 (2.28 / 12.0); B1y (rows and effect inside an inert scroll view)
  15.4 / 142 (2.36 / 12.7); B1z (the rows' inert scroll view moved whole) 11.6 / 103.5 (2.08–2.28 / 9.3); B1b
  (ignored by layout) 8.5 / 73.2 (1.93–1.95 / 5.45); BN 14.3 / 130; B1u 11.0 / 99.3 (1.96–2.19 / 9.06); the library
  Z-0 34.5, Z-64 34.6, Z-96 (`.always`) 34.5, Z-16 (plain rows) 19.7. B1w VOID (no drag: XCUI reports the page's
  frame as 15 059 pt high, the test's start point lay below the screen; `COSTCAL` line in the lane's full log).
- (14:55) fb13dfe, 5cbe4da, f0e1ded: an EIGHTH set of floor pages, kit scratch only, typechecked, NOT built yet
  (build step `pebuild7` queued after `rowsbg27p`, then lanes `rowsbg327p` and `rowsbg3175`: `-S rowsbg3,rowsbg3r`,
  23 cells, tag `rc`): B1w with the scroller's frame given to the UI test by a clear element (`FloorScrollerMark`;
  cells `rel-B1wm*`), B1bc (the layout-blind move committed as a layout offset at the lift), Zs / Zn (the LIBRARY by
  public API with its content inside a scroll view that cannot scroll and is as tall as its rows, alone and inside a
  second such scroll view of the page's size; `a` = rows hidden from accessibility), the drawn probe at every
  touch's end for any page (`-ZTronCostDrawn 1`; it also counts rows whose background is taller than the row:
  `tall <height>x<count>`), two note-only cells (the library as it is, the native page). Also suite `ins3k` for the
  27.0 lane of the seventh set (the third set's structure variants at 3000 rows, no build).
- (14:55) An early look at the seventh set on 17.5 (warm-up rep and one more, per finger frame at 300 rows, M
  instructions; native 9.8, the bare page 26.1): rows inside a scroll view that cannot scroll and is moved whole by
  the effect (B1z) 11.6, and 104 at 3000 rows against native's 84–102; rows and effect inside an inert scroll view
  (B1y) 15.4 = plain rows (B1e 14.9); every safe-area edge consumed above the effect (B1j, B1i) and the library with
  `.always` (Z-96) change NOTHING (26.1; 34.6 = 34.6): the suspect of 13:55 is refuted; an effect ignored by layout
  (B1b) 8.5, below native. B1w got NO drags (a press and a release at one point: its page's frame as XCUI reports
  it is taller than the screen, the test's start point lay below it): void on this lane, rebuilt as B1wm.
- (14:25) a1bd896: the sixth set on 27.0. Design §2.19 (R86 to R89), §1, §8, decisions 5 and 12, §10, appendix B
  (BF2, BF3, BW3g, BFa, BF3a, Za, BNs); `phases.py` reads runs that end before their last gesture
  (`COST_PARTIAL=1`, off by default: under XCUI the native page at 3000 rows fits two of three drags in the meter's
  24 s window; without the switch the tool reproduces the lane's table line for line); README (recompute lines,
  the switch, `rowsbg18`); reference `s0-edge2-27p-2026-12-27-rows.tsv.gz` (1.2 MB) and `.tar.gz` (5.3 MB: samples
  and frame log of the eight 300-row edge cells and of the bare page at 3000 rows; `attrw.py` on the unpacked pack
  reproduces the attachments' table).
- (14:25) 7e31a21: floor page BNs (BN driven by a `ScrollPosition` binding, iOS 18 and later) and suite `rowsbg18`
  (27.0 lanes only). The build step `pebuild6` passed at 14:14 (typecheck, both apps, every marker present); the
  apps in `S/s0/apps` carry the seventh set.
- (13:55) 6fa8cbc: the seventh set of floor pages, kit scratch only (`CostFloorScreens.swift`,
  `CostLibraryScreens.swift`; typechecked, NOT built yet): B1y (rows and effect inside a ScrollView with scrolling
  off), B1w (such a scroll view as tall as its rows, moved whole by the effect), B1z (B1w inside a second inert
  scroll view), B1j (every safe-area edge consumed above the effect, a plain padding keeps the rows in place), B1b
  (the effect ignored by layout: a bound, touches would miss), Z masks 64 / 96 (the library with a state object of
  its own and `contentInsetAdjustmentBehavior = .always`), `FloorDrawn` (NOTE `floor.drawn.y<lift>`: where the rows
  are drawn 0.3 s after each lift, read from the layer tree; on for the new pages and B1e, B1i, B1s, B1x). Suite
  `rowsbg` (30 cells, 58 pairs) in `configs/cells-s0.txt`.
Decisions:
- Loaded runs are read in main-thread instructions only, per touch event on drag frames — the same cell agrees within a
  few percent between two batches at load 400–1000, while busy ms flips sign between pairs.
- The floor batch was stopped at 43 of 84 runs, and `attr` / `phases` were not started under load — one launch in five to
  twenty stalled, a resume added four runs in eight to ten minutes, and the lane holds the machine-wide UI lane lock.
- `COST_IDLEMIN` is off by default — no calm batch has shown what a clean run reads; set it from the first one.
- The first armed run was stopped and armed again with the new gate — it had started on 2026-12-23 at 21:32 in a lull of
  less than six minutes (load 17, 16 % idle), taken the UI lane lock at load 183 and held it 22 min for one warm-up run;
  from 21:39 to midnight not one of 4,089 host samples had 10 % idle. Its first batch would have ended at its deadline
  with nothing, leaving 8 pairs where a verdict needs 10.
- `CALM_IDLE` 40 and `CALM_HOLD` 300 are first settings — no calm Mac has been read since the gate exists. Both are
  environment variables; the waiting lines in the progress log show how far from them the Mac is.
- The main thread's counters come from `proc_pidinfo` with the flavor `PROC_PIDTHREADCOUNTS`, which no SDK header
  declares (kit's demo overlay only) — the process's count that decision 7 names carries other threads' work (22 M in an
  idle frame against 0.08 M). Beyond the letter of decision 7; the user accepted it on 2026-12-23 ("I accept it"), for
  the kit's scratch meter only (design §9).
- 2026-12-24, the user, asked to pause the other sessions for about three hours: "Not now, and won't soon" — the
  millisecond half of design §4 has no date. Do not ask for the pause again.
- 2026-12-24 21:33, the user, asked whether to run Stage 0's instruction half on the loaded Mac: "stop" — taken as: no
  loaded runs, and the armed run stopped too (it had just created a device on a calm Mac). A TERM to `run.sh`: both
  processes gone within 10 s, the 18-second-old device deleted by the trap, the UI lane lock never taken. Nothing is
  armed, and nothing starts again without the user's word.
- 2026-12-27, the user: "resume", then "reference COST-native-parity.md" — the stop is lifted and the design is the
  reference: Stage 0 to its exit (§5.0), nothing else before it (§10). The Mac was calm at the resume, so the
  millisecond run was armed at once and the loaded, instruction-only route of Open was not needed.
- The reading after the settle became a bounded wait and not a longer settle — a boot's own load is gone within it
  (the load average falls by a factor e a minute), and a Mac that other sessions load is still refused at its end.
- `BATCHMAX=9000` for the verdict run (the default is 6300 s for its 180 runs) — no calm batch had been timed, and a
  batch cut at its deadline loses its last rep. Measured since: about 17 s a run, so the default would have done.
- `COST_IDLEMIN=20` for the calm runs' tables. It voids the one run in flight when another session booted a simulator
  (0 % of the CPUs idle). Not 40: the lane's own launches dip single 2 s samples to 29–39 %, which still leaves the
  app's thread a free core, and voiding them would drop four more runs for nothing.
- The pass rule's strict letters stay in the tables; the text says which rows are equal. What counts as equal is the
  user's (design §9, decision 8, proposed).
- A verdict lane's rows (3.4 MB) are committed alone, so that a fold can leave them out. Attribution's folded stacks
  are not committed.
- The remaining suites run as a chain from the scratchpad (`tools/chain.sh`: one `run.sh` at a time, 120 s apart, steps
  read from a queue file). Between two lanes the UI lane lock is free for at least ten minutes (the pause, the calm
  hold, the boot and its settle).
- No kit script is edited while the chain runs: `run.sh` calls `phases.py` and `attribute.py` at each lane's end.
- The queue was reordered at 07:46 on 2026-12-27: the build and the third set on 17.5 first — the 17.5 attribution
  cannot name SwiftUI's work, and the third set answers by experiment what Stages 1 and 5 are worth on that OS.
- The 17.5 attribution is read by run-loop root — the 17.5 runtime's SwiftUI has no local symbols (881 of 7051
  sampled addresses named) and this Mac holds no other copy of that build.
- B1u (the rows in a UIKit view moved by its layer) is a measurement in the kit's scratch, not a proposal — design
  §5.7 lists that option as not proposed; its number is the bound a decision at §5.6's gate would rest on.
- The hosted page's note is `floor.hosted.size` and the wrapper's `floor.variant.body` — `pebuild2` greps the built
  binaries for them, and Swift keeps a literal of 15 bytes or fewer inline, where grep does not find it.
- The queue was reordered again at 08:22 and 08:26: 27.0's size sweep right after the lane in flight (whether R57's
  growth exists on the current OS is the number most missed), then the second set on 17.5 with the 300-row edge
  cells, then the fourth set.
Open:
- (17:05) DECISION 12 IS READY TO BE PUT TO THE USER once the eighth set is read (not asked yet; the user paused
  first). What both OS lines say: (d1) = content inside a native scroll view that cannot scroll, moved whole, is
  the only pure-SwiftUI structure near native on both (17.5: 1.18–1.23x instructions, 1.02–1.12x ms; 27.0:
  1.20–1.28x, 1.16x ms at 3000 rows), and it would also take R97's geometry-group term away (the group would hold
  one layer); (d2) = layout-blind effect is a 17.5 result only; (b) = UIKit-hosted content is below native on 27.0
  and 1.13–1.18x on 17.5 before its fairer bounds (B1ue, B1ul) are read; (a) = stated residual. My recommendation,
  NOT accepted by anyone: a spike of (d1) in the library, zoom first, with (b) as the fallback. Starting any
  library stage still needs the user's word.
- (17:05) Not done at the pause: the 27.0 lane's attribution by named function (`attrw.py` / `incl.py` on
  `S/s0/out-rowsbg27p`, or on the pack: what B1z's 12 M over native is at 3000 rows, what B1n still pays, why the
  by-root MEANS (native 37.6, B1z 44.4) sit below the table's MEDIANS (44.4, 56.8)); the eighth set; the hand
  checks of touches under B1z / B1b / B1bc; 17.5's edges without an accessibility client; the rest of the queue.
- (15:45) (d1)'s first hazard to settle in a spike is ZOOM: a scale applied outside a platform view magnifies its
  bitmap, so zoomed text would blur (expected, not measured); the scale would have to stay inside the scroll view
  and only the translation move it. Also unmeasured: where the per-row cost of a touch event comes from (0.009 M
  per row, native's too on 17.5; read it on 27.0, where SwiftUI's symbols have names, from `rowsbg27p`'s 3000-row
  cells before calling it irreducible).
- (15:30) Decision 12 has two pure-SwiftUI candidates since §2.20, both measured as floors on 17.5 only, neither
  built in the library, the choice the user's: (d1) the content inside a native scroll view that cannot scroll,
  moved whole (keeps layout, touches and geometry; the scroll view's own behaviours must be switched off or
  shielded: pan and bounce need `scrollDisabled` = iOS 16+, so iOS 15 keeps today's path; safe-area insets,
  keyboard avoidance, `refreshable`, iOS 26's scroll-edge effects, UIKit chrome following the first scroll view,
  clipping before iOS 17); (d2) the transform ignored by layout while moving and committed at rest (geometry
  readers in content see the move at rest only: an option at best). Not yet known: what 27.0 says (its term is the
  layers' re-insertion, R88), what the library costs with (d1)'s structure through its public API (eighth set:
  Zs, Zn), where touches land under B1z and B1b (hand check).
- (15:30) The library's own work stays on top of any floor: 4.8 M a finger frame over its bare structure with
  plain rows on 17.5 (19.7 against 14.9 M). On (d1)'s floor that is about 1.7x native's instructions unless
  Stage 2's items remove it.
- (14:25) Decision 5 has a second lever since §2.19, not built and the user's: fewer gesture modifiers above the
  content (three in the measured page: the catch observer and the pan as two simultaneous gestures,
  `PanGestureAdapter.swift:155`, and the pinch; a double-tap zoom adds a fourth). One in place of three is worth
  two thirds of the client's term (233 to 111 M an edge at 300 rows, 18.0 to about 6.4 G at 3000) and nothing to a
  user without a client. The pan's `.gesture` and `.high` modes already compose observer and pan into one modifier;
  that a composed gesture counts as one pass is expected, not measured. Whether three gestures can share one
  modifier under D31 / D60 / D86 is unknown.
- (14:25) On 27.0 the floor on long content is SwiftUI's re-insertion of every row's layer in every frame under a
  moving effect (R88: 70 of 216 M an update at 3000 rows, the call grows with the square of the rows). The
  seventh set's 3000-row cells (B1w / B1z: a scroll view moved whole; B1y) and `floor3s27p` (a compositing group
  between the effect and the rows) are read for a pure-SwiftUI structure that avoids it. Decision 12 waits.
- (14:25) Rows with controls under XCUI: every drag's start is a 13.3 G, one-second frame on the NATIVE page too
  (R89: the platform's hit test under a client). Without a client: not measured.
- (13:55) The floor on long content (§2.11 to §2.15, proposed decision 12) was measured with the demo's rows, whose
  backgrounds resolve the safe area through the moving transform. On 17.5 that resolution is 43 % of the library's
  finger frame at 300 rows (R83). A suspect, not measured: the library's viewport consumes the scroll axis' edges
  only (`ZTronScrollView.swift:182`, `contentInsetAdjustmentBehavior.automatic`), a row's default background ignores
  all four. Suite `rowsbg` decides (Z mask 96 against 64 in the library itself; B1j against B1i and B1e on the bare
  page; B1y / B1w / B1z for a scroll view that cannot scroll). Read its `floor.drawn.y<lift>` notes FIRST: a page
  whose rows did not move is not a cheap page (B1w may be one: a scroll view under a moving effect may turn the
  safe area it meets into content insets). Expected where the rows move: y1 and y3 near BN's `floor.scroll.y1`
  negated (−251 on 17.5), y2 near 59.
- (13:55) 17.5 has not been run without an accessibility client (its edges at 300 rows, 370–390 M, are a session's
  with XCUI attached). `scripts/cost/handrun/` takes `COST_HAND_RUNTIME=iOS-17-5 COST_HAND_DEVTYPE=iPhone-15-Pro`;
  the scroller's frame comes from a 17.5 lane's `COSTCAL` line.
- (13:55) Auto mode blocks removing the deleted simulators' log folders (`~/Library/Logs/CoreSimulator/<udid>`,
  about 250 KB each, one per batch, and the hand-driven device's `A12A5389-6C00-44C9-A84D-6342B631A693`): the user
  can remove them.
- R57 / R60 (every drag's start and lift cost 1.2–1.3 M instructions per row on 17.5) name a candidate, not a
  cause: the `.disabled` flip on the whole content at a drag's start and lift (`ContentInteractionGate`, D11).
  `floor2`'s BF300 / BFc300 against BW0r300 / BW0c300 say whether the flip alone reproduces it, `floor4`'s BFd /
  BFh / BFe which half and whether any environment change does it, `size27p` and `floor3s27p` whether 27.0 has
  it. Any remedy touches D11's ruling (decision 5): the user's.
- R64: what makes the library's finger frame 1.9 M dearer than its bare structure on 17.5 is NOT the transaction.
  Read from the saved attribution run: the view update runs in the run-loop observer's flush (1.66 M under
  `AG::Subgraph::update`) plus 0.31 M under the display link, against one of 1.07 M on the bare structure; the
  render pull 0.82 against 0.61 M; the event 2.21 against 1.46 M (graph reads 0.62 against 0.02 M). `floor4`'s
  chain B23, B23t, B23L, B23M masks, D bisects it; if B23L reads as B23, the cause is in the library's own
  per-frame leaves and gestures (the next page to write then: a second hot leaf outside the content, as the
  indicator's, and the library's gesture set).
- Proposed decision 12, reworded after 27.0's sweep (bf9a550): the floor on long eager content, on every OS line
  (a stated residual with long content steered to the lazy stack, or a spike of UIKit-moved content, or decide
  after the bounds B1u on 27.0 and BN on both lanes are read: recommended): the user's; nothing is built for it. iOS 15–16's own floor cannot be measured on this Mac (the forced
  lane is the fallback code on 27.0's SwiftUI); the second Mac's 15.0 / 16.0 simulators could.
- The sixth set (0623833, c3f2021; typechecked 11:30, rc 0; NOT built yet): suite `edge2`, 21 cells and 25 pairs,
  sampled, three drags: BFa / BF3a / Za = the flip page, the flip under three gestures and the library page (page
  Z) with the rows hidden from accessibility; BF2 / BF3 = the flip under two and three gesture modifiers (is the
  library's factor of three its three gesture modifiers); BW3g = three gestures and no flip; the same at 3000 rows
  (does what is left without attachments still grow faster than the rows); and rows with controls (the native and
  the library page with three drags; the library with hidden rows). `FloorEdgePage` and `CostLibraryPage` are
  generic over their rows now, so the earlier pages' view trees are unchanged. Queue as rewritten at 11:33 (the one
  before: `S/s0/chain.queue.before-1133`): `pebuild5` = `bash S/tools/pe-build5.sh` (as `pe-build4.sh`; markers
  `floor.edge.gestures`, `floor.library.hidden`; on a failure the two `edge2` lanes are switched off; previous apps
  to `S/s0/apps-old5`), `edge227p` = `-S edge2 -l 27p -r 5 --minpairs 4 --tag e2` (105 runs, about 40 min),
  `floor527p`, `edge2175`, `floor2175`, `ms27f`, `floor4175`, `floor27f`, `floor3s27p`, `floor2`, `floor427p`,
  `fling2175`, `fling2`, `sp27p`. The overlay sources are frozen until `pebuild5` has run.
- What `edge2` cannot say: what an edge costs with NO accessibility client. XCUI is a client, so every lane of the
  kit has one. The direct check is a hand-driven run, queued at 11:47 as the chain's next step: `hold1` =
  `bash S/tools/hold.sh 2400` keeps the chain from starting a lane for at most 40 min, takes the machine-wide UI
  lane lock as a lane does, and at its end deletes the device named in `S/s0/hold.udid` and gives the lock back,
  whatever happened. Inside it: `bash S/tools/noax.sh prep` (a private iOS 27.0 iPhone 18 Pro as `lane.sh` makes it,
  `R.app` installed), `noax.sh run <suite> <cell> <rep>` (`simctl launch` with the UI test's arguments, the cell's
  own from the config, the meter's window up to 75 s), the three drags of program `n3` through the desktop app's
  simulator tool (`touch_path`; the point lists come from `python3 S/tools/noax-points.py <tap-space w> <h>`; never
  the tool's `inspect` or `read_screen`, which read the accessibility tree), `noax.sh log`, `noax.sh collect
  S/noax nx`, `noax.sh table S/noax nx "<pairs>"` (`pool.py` drops rep 0, so the first launch is a rep 0),
  `noax.sh end`. The proof that no client attached is the meter's `AX start=3 end=3` line (under XCUI: `end=70`).
  If the simulator tool needs the user's grant and gets none, nothing is driven another way: `noax.sh end`, and the
  question stays with the sixth set's hidden rows.
- Added at 10:47 at the queue's head: `edge27p` = `-S edge -l 27p -r 5 --minpairs 4 --tag ed` (suite `edge`,
  62cec58: 12 of `floor4`'s cells, sampled, three drags each: the native and the library page at 300 rows, and the
  gates' flip whole and by halves (BF, BFd, BFh, BFe against BW0) on plain rows and on rows with controls; 60 runs,
  about 25 min). It names R66's start and lift on the lane where SwiftUI's symbols are readable, hours before the
  long suites reach them. Read: the pairs against `rel-BW0r300` (does the flip alone make the start and lift, and
  which half), `rel-BF300:rel-D-nh300` (what of the library's edges the flip explains), then `attrw.py` on the
  start and lift frames of `rel-D-nh300`.
- The queue was reordered at 10:59 (the one before: `S/s0/chain.queue.before-1059`), the two lanes of `floor5`
  first because they hold both bounds of proposed decision 12 on both OS lines: `floor5175`, `floor527p`,
  `floor2175`, `ms27f`, `floor4175`, `floor27f`, `floor3s27p`, `floor2`, `floor427p`, `fling2175`, `fling2`,
  `sp27p`. `floor5` now has 27 cells and 34 pairs (e8aa3e5: `rel-B1u` and `rel-B1u300`, the UIKit-moved rows,
  beside BN; 189 runs a lane, about 70 min). BN has not run on a device yet: about 4 min after `floor5175`'s
  `UILOCK` its first runs are in the device container's `busy.log` (Next 1's mid-lane look): read the NOTE lines
  `floor.move`, `floor.scroll.found`, `floor.scroll.range` and `floor.scroll.y1/y2/y3` (about 300 / 0 / 300)
  before trusting a BN number, and fix the page with a build step before `floor527p` if they are wrong.
- The queue as rewritten at 10:12 (the one before: `S/s0/chain.queue.before-1012`): `pebuild4` = `bash
  S/tools/pe-build4.sh` (the build with floor page Z; on a failure the old apps stay, the chain goes on and the two
  `floor5` lanes are switched off by `out-<name>/SKIPPED`; previous apps to `S/s0/apps-old4`), `floor2175`,
  `floor5175` = `-S floor5 -l 175 -r 7 --minpairs 6 --tag v5` (25 cells, 175 runs, about 65 min), `floor4175`,
  `ms27f` (the forced-path verdict, an exit criterion, moved up), `floor27f` = `-S floor -l 27f -r 11 --tag fl` (the
  first set of floor pages with every fallback forced, added 10:18), `floor3s27p`, `floor2`, `floor527p`,
  `floor427p`, `fling2175`, `fling2`, `sp27p`.
- Floor page Z (7b497aa; `CostLibraryScreens.swift`, the one overlay file that imports the library): the library in
  the floor pages' frame, its optional parts by `-ZTronCostZMask` (1 indicators, 2 default scroll anchor, 4
  refresher, 16 rows whose background does not read the safe area). Typechecked against the library's module of the
  last build (`-I S/s0/dd-D/Build/Products/Debug-iphonesimulator`, stubs `S/tc/stubs2.swift`: rc 0). What to read
  first: `rel-Z-7` against `rel-D-nh` (the same parts in two host pages: expected equal, or the page is not what it
  claims), then `rel-Z-0` against `rel-B23t` (the library's smallest configuration over its bare structure), then
  each part's pair. Its NOTE line carries `floor.library.mask=<n>` and `floor.rows=1` (the content's body runs
  once: SPEC S4).
- Floor page BN (the same build and suite): the rows in a native `ScrollView` with scrolling off, moved from the
  page's `DragGesture` through `ScrollViewProxy.scrollTo` with a unit-point anchor on the whole content. Pure
  SwiftUI, and UIKit's scroll view does the move. It asks whether rows can be moved at native's cost per row without
  UIKit code (R61: no effect does; R63: a UIKit layer does). NOT run yet on any device: read its NOTE first,
  `floor.move` (the gesture arrived), `floor.scroll.found` (UIKit scroll views in the windows), `floor.scroll.range`
  and `floor.scroll.y1/y2/y3` (each scroll view's offset at each lift, about 300/0/300 for the page's own): if the
  content did not move, the cells say nothing. A bound for offsets inside the range at zoom 1 only (no bounce past
  an edge, no zoom), not a proposal. `rel-BNp` is the same page with a probe of the frame a move lands in: NOTE
  `flush.GSC` = UIKit's offset changed in the gesture's own run-loop turn (drawn with the gesture), `flush.GCS` = in
  a later turn of the same display frame, `flush.GC` with frames that start with `S` = a display frame late (a
  scroller that trails the finger by a frame is not an option, whatever it costs). In the same suite: `rel-BN23`
  (BN under the observer gesture and the clock, against `rel-B23t`: the library's bare structure with each
  mover), `rel-BN4r60` (the stepped spring moving the scroll view, against `rel-B4r60`: a clock frame with each
  mover; `floor.scroll.y1` = where the spring left the content), and `rel-B0e300` / `rel-BNer300` (rows whose
  background does not read the safe area on the native page and on BN: whether native's own 0.021 M per row is
  that resolution).
- Read in the library's source on 2026-12-27, not measured yet: two `.transaction { }` hooks sit around the content
  (`ContentSizeMeasure`, directly around it; `CompletionObserver`, above the transform), and every drag offset is
  written inside `withTransaction(disablesAnimations)` (`unanimated`). A write whose transaction differs from the
  empty one changes the graph's transaction for that update and again when it resets, and the animatable
  attributes of every row read it. If that is R50's second update and R51's per-row term in the flush, the remedy
  is Stage 4's candidate (b) applied to finger frames too: write the offset plainly and disable animations where it
  is drawn. B23t (third set) and the chain B23, B23t, B23L, D (fourth set, sampled) measure it.
- R50's cause is a hypothesis until `floorB23t` is read: that the library's transacted write under a ticking clock
  is what gives its page a second graph update per finger frame on 17.5. If B23t reads as B23, the split comes from
  something else the library has (the clock's action writing state in `step(to:)`, `deliverPending`'s callbacks):
  bisect with the kit's pages before Stage 1's 17.5 bound is written.
- R51: no pure-SwiftUI way is known to end the rows' safe-area chain inside a moving transform as a native scroll
  view does. What the library controls is the chain between the rows and the viewport (`ZTronScrollView.swift:160`–
  `240`: three named coordinate spaces, the header reserve, the layout host, the transform host, `ignoresSafeArea`).
  The rows' responders are refreshed per frame on B23 and D and not on B1: the second set's B3 and B2d say whether
  the observer gesture or the clock causes it.
- The third set is not compiled yet. `pebuild2` typechecks the overlay first and stops the chain if that fails (log
  `…/scratchpad/tc/tc-pebuild2.log`): fix, remove `…/s0/chain.stop`, start `chain.sh` again.
- Design R11 is answered (R26: the efficiency core). What is left of it: `phases.py` does not read the split, so the
  verdict lines have no performance-core cycles yet (kit work for after the chain, with a second fling in a launch;
  F8's frame, which falls on a 0.31 s fling's lift, is the accessibility runtime's: R28).
- Design R27: the first touch is conformance lookups, once per process by the runtime's cache (inferred: a run is one
  launch and one page). The native page with a `Button` and a `Toggle` in each row spends 190–192 M at its first
  touch-down (the three kit-check runs of 2026-12-23/24, read on 2026-12-27; plain native 26 M, the ZTron page on
  plain rows 104 M, on the rows with controls 240–241 M), so on a page with controls the row is 1.26x, not 3–4x; what
  the 190 M are is not sampled (B0g, B0b and a sampled `nhc` pair, to add). Not explained: the ZTron page's first
  start on rows with controls costs 127–128 M (native 23–25 M); the calm size sweep carries the number. Whether a
  phone pays the lookups at this size: unknown.
- Design R30: the graph update inside an observable write is read in the stacks and the source: the library writes
  offsets inside `unanimated { }` and flags plain (`ZTronScrollState.swift:2304`–`2338`), and each change of
  transaction inside one event flushes the pending one (one update per start, 2.7 M; two per lift, 1.5 M; none in a
  finger frame). The rule in isolation and what each remedy of design §5.4 item 1 saves: floor page BW, five
  variants, to add before Stage 4's first item is designed.
- Design R31: the touch-down's 3.2 M of gesture and hit-test machinery over the bare structure is named (event
  binding to more responders, gesture values rebuilt at each touch-down, deeper hit testing). 0.9 M of it is the
  pinch, which the library attaches also where the page cannot zoom (`PinchGestureAttach` is unconditional; UIKit has
  no pinch recognizer when zooming is disabled): floor pages B23p / B23q measure it. Why the content is hit-tested
  down to the rows' text is not read.
- Design R32: an environment value that changes every frame on a header page (0.49 M of environment checks a frame)
  is not located in the sources.
- Another session's simulator (iPhone 18 Pro 897F9D8D-…, booted at 01:13 on 2026-12-27) was still booted at 03:00. Not
  mine, left alone; its boot voided one run and delayed one.
- Not taken up, and not needed on 2026-12-27 (the Mac was calm at the resume): Stage 0's instruction half on a loaded
  Mac (`COST_LOADMAX=100000`, one suite and one batch at a time; it shares the Mac and the UI lane with the other
  sessions). It stays the one way to move if the Mac is loaded again before the suites of Next 2 are through, and it
  is the user's to choose. Design §10 lets nothing start before Stage 0's exit, and the exit includes the millisecond
  run: stages starting on instructions alone is a further decision for the user.
- What the armed run met on 2026-12-24 (00:17–21:33; nothing measured). Until 10:50: 24 progress readings, 23 at 0 % of
  the CPUs idle. From 10:53 a host log every 10 s (`…/s0/hostwatch.log`, 3,838 samples): 62 % of them at 0–1 % idle, 17 %
  calm (40 % idle and load below 30); eleven calm stretches of 2 min or more, the longest 11.5 min (still running at the
  stop), the others 8.5 min or less. The gate opened twice: at 17:01 after 6 calm minutes, ending in `FALSESTART` at
  17:07 (device deleted, no lock, no test, hold doubled to 600 s: the first run of that path in a real lane); at 21:32
  after 11 calm minutes, cut 18 s later by the user's "stop". A run of three hours had no room anywhere in the day.
- Checked on 2026-12-27 (it was the suspicion of 2026-12-24): the boot loads the Mac by itself. One fresh 27.0 device
  on a calm Mac with no other simulator, the lane's own steps (`…/scratchpad/tools/bootcheck.sh`, its log in
  `…/s0/bootcheck/`): created 00:14:24 at load 3.9 and 67 % idle; 0 % idle from 5 s later for 1 min 45 s; the load at
  202 after 80 s; the idle share back after 2 min 50 s; the load below 30 only 3 min 12 s after the boot had ended,
  54 s inside the settle of 240 s. So the 17:01 false start of 2026-12-24 was the lane's own boot beside three other
  simulators (load 554; 112 at the one reading, with 52 % idle): a start refused on a calm Mac. Fixed by 9644f46; the
  first real start after it read `SETTLED 00:36:52 after 0 s load 8.73 idle 67`.
- The Mac at rest on 2026-12-27 reads 57–75 % idle at load 2.5–6 with no simulator booted (`dasd` alone held a core at
  00:20). The floor of 40 % leaves that margin; a clean batch's `host.idle.min` will show what to set `COST_IDLEMIN` to.
- Leftovers: a deleted device leaves its log folder, `~/Library/Logs/CoreSimulator/<udid>` (about 250 KB each), and auto
  mode blocked its removal on 2026-12-24 (not tried again). So far `C8DF3D10-92D1-4B8F-ABCE-FF44D5AFA26F` (2026-12-24),
  `930A447E-FE1A-4F03-A135-E04081F760C7` (the boot check), the verdict run's two and one per batch of the chain (the
  udid is the `CREATED` line of each `raw/*.status`; ten batches in all if the chain completes). The user can remove
  them.
- The millisecond verdict exists for 27.0 preferred (design §2.7) and 17.5 (§2.10). Not yet run or read: lane `27f`,
  the size sweep on either lane, the second and the third set of floor pages, the two-fling suite.
- 17.5's readings of design §2.10, as they stand: the per-row work of a frame (R34) is located and, on 27.0, named
  (R51); the first lift's first use (R35) is conformance lookups (R54); the held frame (R36) is the clock (R44, R55).
  Still open: what the process does off the main thread at the first touch and start (100–160 M instructions, R37).
- The floor reading that decides the most: a bare one-gesture page is 0.98–1.10x the full-screen native page per touch
  event and about 1.2–1.3x the native page of its own viewport (one run, two batches, a loaded Mac). If the calm floor
  run confirms it, finger frames cannot reach native in pure SwiftUI and design §5.6's gate is reached. The same run
  says how much of the first touch's 105 M instructions a bare page pays (65–99 M on the loaded run).
- Not yet seen in a real lane run: `TESTRC`, and a wait in `settled` that is longer than 0 s; `dryrun-lane.sh` covers
  them against a scripted host. Seen for real: `steady` and `FALSESTART` (2026-12-24, 17:01–17:07, and the 600 s hold
  after it), a start that passes both readings after the boot (2026-12-27, 00:36–00:37), the resume whatever the exit
  code (4 resumes, 43 runs), the lock given back after an abort and the host sampler (2026-12-23 night).
- The UI test itself reads only the load average (two readings 6 s apart, which a wrap can pass) and holds the lock
  through three waits of 300 s before `COSTABORT`. Changing it needs a rebuild of the UI tests; until then the lane's
  gate and each run's `host.idle.min` are the guard.
- Stopping a lane with TaskStop left its simulator behind (the trap did not finish): delete the device by its UDID from
  the status file (the last `CREATED <udid>`) and its `~/Library/Logs/CoreSimulator/<udid>`. A TERM to `run.sh`'s own pid
  lets the traps finish (2026-12-24: device deleted, `EXIT` written 45 s later).
- One run's meter block was missing once (`rel-D-nhc`, a loaded launch): such a run is void, not explained.
Next:
0. (17:05) RESUME (only on the user's word; the Mac's calm is theirs to judge, the lanes wait for it by themselves).
   State: nothing of this session runs. `S` = `/private/tmp/claude-501/s/518981355033/scratchpad`. `S/s0/chain.stop`
   EXISTS and must be removed first. `S/s0/chain.queue` starts with `pebuild7` (15 steps: `pebuild7`, `rowsbg327p`,
   `rowsbg3175`, `floor3s27p`, `floor527p`, `edge2175`, `floor2175`, `ms27f`, `floor4175`, `floor27f`, `floor2`,
   `floor427p`, `fling2175`, `fling2`, `sp27p`; a copy is `scripts/cost/chain/queue-2026-12-27.txt`).
   (a) Check the scratchpad is still there: `ls S/s0/apps S/s0/dd-D S/tools/chain.sh S/s0/chain.queue`. If it is
   gone, see `scripts/cost/chain/README.md` (rebuild the kit, restore the scripts and the queue).
   (b) `rm -f S/s0/chain.stop`, then start in the background, one command each:
   `S=<S>/s0; exec bash <S>/tools/chain.sh > $S/chain-<mmdd>.log 2>&1` and
   `exec bash <S>/tools/hostwatch.sh "$(cat <S>/s0/chain.pid)" <S>/s0/hostwatch-chain-<mmdd>.log 10`.
   (c) One background waiter per step (`until [ -e $S/out-<name> ] || [ -e $S/chain.stop ] || ! kill -0 "$(cat
   $S/chain.pid)"; do sleep 20; done`). `pebuild7` takes about 3 min: read `S/s0/chain-pebuild7.log` (typecheck rc,
   built rc, "new apps in place"); if it wrote SKIPPED the eighth set's lanes do not run and the overlay needs a fix.
   (d) Read `rowsbg327p` and `rowsbg3175` with `scripts/cost/chain/read-rowsbg3.sh <phases file> notes` first (every
   new page must say where its rows were drawn: −248 / 62 / −248 on 27.0, −251 / 59 / −251 on 17.5; B1wm must
   have slop marks now), then `m300`, `m3000`, `lib`, `ms`. Write them as design §2.21 (B1zb = R94's prediction,
   B1zc and B1bc = the lift of a committed blind move, B1ue / B1ul = (b)'s fairer bounds, B1ne, Zs / Zn = (d1)'s
   structure around the library's own content, the drawn probe on the library and on native), reference rows,
   commit. THEN put decision 12 to the user (Open, 17:05).
   (e) Before or beside (d): the 27.0 lane's attribution (Open, 17:05).
   Do not edit `scripts/cost/*.sh`, the overlay or `S/s0/wt-D` once the chain runs a build or a lane.
0. (15:30) SUPERSEDED by 17:05 (the lane ended 16:57 and is read). Was: Running: `rowsbg27p` (started 15:25; suites `rowsbg,rowsbg18,ins3k`, 38 cells, 190 runs, about 17:00).
   Read it as the 17.5 lane was read (`S/tools/read-rowsbg.sh <phases file> notes|m300|m3000|m30|ms`; then
   `attrw.py` at 300 and 3000 rows for the re-insertion's share on B1z / B1y / B1e / B1b and the `ins3k` variants),
   add its part to design §2.20 (or a §2.21 if it ranks the structures differently), reference rows, commit.
   B1w will be void there too (same build, same test). Then `pebuild7` (check `S/tc/tc-pebuild7.log`: typecheck,
   build, the two new markers, the swap), `rowsbg327p`, `rowsbg3175`. After both lanes of the eighth set are read,
   put decision 12 to the user with both OS lines.
0. (14:55) The queue after `rowsbg27p` is now `pebuild7`, `rowsbg327p`, `rowsbg3175` (the eighth set), then the
   rest as below. Read the eighth set by its notes first too (`floor.scroller.mark`, `floor.shield.scroll`,
   `floor.inert.scroll`, `floor.drawn.y<lift>` with its `tall` count).
0. (14:25) Running: `rowsbg175` (started 14:16, 30 cells, 150 runs, about 15:30). Then `rowsbg27p` (with
   `rowsbg18` and `ins3k`), `floor3s27p`, `floor527p`, `edge2175`, `floor2175`, `ms27f`, `floor4175`, `floor27f`, `floor2`,
   `floor427p`, `fling2175`, `fling2`, `sp27p`. The suites with 3000-row cells run with `env COST_PARTIAL=1`.
   Read `rowsbg175` by its notes first (`grep '^note' <phases file>`: `floor.drawn.y<lift>` says where each new
   page's rows were drawn after each lift; a page whose rows did not move is not a cheap page), then the pairs:
   Z-96 against Z-64 (the library with every safe-area edge consumed), B1j / B1i / B1e, B1y / B1w / B1z, B1b, the
   bounds at 3000 rows. Write design §2.20, then put decision 12 to the user with what it shows.
0a. (13:55, superseded where it differs) The chain's queue then (S = `/private/tmp/claude-501/s/518981355033/scratchpad`; `S/s0/chain.queue`, one
   step a line, rewritten atomically at any time): running `edge227p` (`-S edge2 -l 27p -r 5 --minpairs 4 --tag e2`,
   105 runs, about 14:15); then `pebuild6` (`S/tools/pe-build6.sh`: typecheck, both apps into `S/s0b`, markers, swap
   into `S/s0/apps`, old apps to `S/s0/apps-old6`; on any failure it leaves SKIPPED notes in `out-rowsbg175` and
   `out-rowsbg27p` and the chain goes on), `rowsbg175` and `rowsbg27p` (`-S rowsbg -l <lane> -r 5 --minpairs 4
   --tag rb`, 150 runs each, about 65 min each), `floor527p`, `edge2175`, `floor2175`, `ms27f`, `floor4175`,
   `floor27f`, `floor3s27p`, `floor2`, `floor427p`, `fling2175`, `fling2`, `sp27p`. Read each as it ends
   (`phtab.py`, `roots.py` on 17.5, `attrw.py` on 27.0), write its design section, commit its rows under
   `scripts/cost/reference/`. `edge227p`: the bare page at 3000 rows (`rel-BW0r3000`, R80's open point), the flip
   under two and three gestures, rows hidden from accessibility. Then design §2.20 = the seventh set (§2.19 became the sixth set on 27.0), and decision
   12 put to the user with what it shows. Nothing in the library changes before the user's word.
1. The chain is running (2026-12-27 02:51; S = `/private/tmp/claude-501/s/518981355033/scratchpad`): `bash
   S/tools/chain.sh`, its pid in `S/s0/chain.pid`, the running `run.sh`'s in `S/s0/run.pid`, the steps still to start
   in `S/s0/chain.queue`, its log `S/s0/chain-1227.log`, each step's log `S/s0/chain-<name>.log` and output
   `S/s0/out-<name>`, a host record every 10 s in `S/s0/hostwatch-chain-1227.log`. It dies with its session. To stop
   it: `touch S/s0/chain.stop`, then a TERM to the pid in `run.pid`. The steps, each with `--no-build --keep -o S/s0`
   and `COST_IDLEMIN=20`: `floor27p` = `-S floor -l 27p -r 11 --tag fl`; `attr27p` = `-S attr -l 27p -r 5 --tag at`;
   `ms175` = `BATCHMAX=9000 … -S phases -l 175:2 -r 9 --tag ms`; `floor175` = `-S floor -l 175 -r 11 --tag fl`; `ms27f`
   = `BATCHMAX=9000 … -S phases -l 27f:2 -r 9 --tag ms`; `size27p` = `-S size -l 27p -r 11 --tag sz`. If it is found
   dead: the same script again (a step whose `out-<name>` exists is skipped; put the missing steps back in the queue).
   Done at 03:44: `floor27p` (read: design §2.8) and `pebuild` (`S/tools/pe-build.sh`, a step added to the queue). The
   kernel keeps a thread's counters per core type and the meter summed them; the meter now writes the split too (`l0i`,
   `l0c`, `l0t`, `l1t` on each `BUSY` line, `NOTE perf.levels`: `harness/overlay/.../D100CostMeter.swift`). `pebuild`
   built both apps into `S/s0b` (rc 0, 20 s and 26 s) and put them in `S/s0/apps` (the old ones are in
   `S/s0/apps-old`); `attr27p` is the first step that runs with them, and the step `pegate` after it
   (`S/tools/pe-gate.sh`) puts the old ones back unless `attr27p` ran clean with the split in every row. `phases.py` ignores the new fields;
   `S/tools/cores.py <kit> <out-…/raw> <lane>` reads them from the raw logs (which kind of core each frame ran on:
   design R11). After the chain: the fields into `phases.py`'s rows.
   Done at 04:14: `attr27p` (rc 0, 45 of 45 runs, the split in all 34 238 rows; read: design §2.9) and `pegate` (the
   new apps stay). `cores.py` and a new `attrw.py` (attribution weighted by each frame's instructions) are in the kit;
   the run's raw files are `scripts/cost/reference/s0-attr-27p-2026-12-27.tar.gz`. Queue changed at 04:35: after
   `floor175` comes `sp27p` = `BATCHMAX=9000 … -S phases -l 27p -r 11 --tag sp` (the verdict cells unsampled, with
   the split, 10 pairs: which kind of core §2.7's frames ran on, and the verdict in performance-core cycles), then
   `size27p`, then `ms27f`.
   Done at 06:12: `ms175` (rc 0 in both batches, 180 of 180 runs each, `HOSTIDLE` median 68 and 69, lowest 22 and
   20; read: design §2.10; rows: `scripts/cost/reference/s0-phases-175-2026-12-27-rows.tsv.gz`). Queue changed at
   06:16 and 06:26, because 17.5's excess is not explained by 27.0's attribution: after `floor175` (started 06:14,
   measuring since 06:26) come `attr175` = `-S attr -l 175 -r 5 --tag at`, `size175` = `-S size -l 175 -r 11 --tag
   sz`, `size27p`, `ms27f`, `sp27p`, then `pebuild2` = `bash S/tools/pe-build2.sh` (builds both apps with the second
   set of floor pages into `S/s0b`, swaps them into `S/s0/apps` only if both carry the pages and the split, the
   previous ones to `S/s0/apps-old2`; on any failure it stops the chain), `floor2` = `-S floor2 -l 27p -r 5 --tag
   f2` and `floor2175` = the same with `-l 175`.
   Done at 06:58: `floor175` (rc 0, 143 of 143 runs, `HOSTIDLE` median 69; read: design §2.11; rows:
   `scripts/cost/reference/s0-floor-175-2026-12-27-rows.tsv.gz`). Queue as reordered at 06:31 (the lines of
   `S/s0/chain.queue`, in order): `attr175` (started 07:00), `size175`, `size27p`, `ms27f`, `pebuild2`, `floor2`,
   `floor2175`, `fling2` = `bash S/tools/lane-s0b.sh fling2 -S fling2 -l 27p -r 11 --tag f3`, `fling2175` = the same
   with `-l 175`, `sp27p`. The two-fling program `fl2` is only in the UI tests `pebuild2` builds, and the lanes that
   need it run from that build's directory: `lane-s0b.sh <name> <run.sh arguments>` = `run.sh … --no-build --keep -o
   S/s0b`, a TERM passed on to `run.sh`, its `out` moved to `S/s0/out-<name>`. The UI test source with `fl2` was
   typechecked at 06:59 (`swiftc -typecheck` with XCTest's framework path: rc 0, no diagnostic). The suite `size`
   grew twice before `size175` started: the bare pages B1 and B23 at 30 and 300 rows (06:31), and the bare clock pages
   B4, B5, B6 at 60 rows (07:05; like for like with a deceleration frame of the 60-row fling cells): 17 cells, 16
   pairs, about an hour a lane.
   Done at 07:25: `attr175` (rc 0, 45 of 45 runs, `HOSTIDLE` median 69; read: design §2.12; raw files:
   `scripts/cost/reference/s0-attr-175-2026-12-27.tar.gz`). Done at 08:10: `size175` (rc 0, 187 of 187 runs,
   `HOSTIDLE` median 67; read: design §2.13; rows: `scripts/cost/reference/s0-size-175-2026-12-27-rows.tsv.gz`).
   Done at 08:13: `pebuild2` (typecheck rc 0, both builds rc 0, the new apps in `S/s0/apps`, the previous ones in
   `S/s0/apps-old2`). Done at 09:50: `floor3175` = `-S floor3 -l 175 -r 11 --tag v3` (rc 0, 286 of 286 runs,
   `HOSTIDLE` median 88; read: design §2.14; rows: `scripts/cost/reference/s0-floor3-175-2026-12-27-rows.tsv.gz`).
   Done at 09:53: `pebuild3` = `bash S/tools/pe-build3.sh` (typecheck rc 0, both builds rc 0, markers
   `floor.chain.body`, `floor.space.content`, `floor.chain.mask` beside the earlier ones; the previous apps in
   `S/s0/apps-old3`). Done at 10:45: `size27p` = `-S size -l 27p -r 11 --tag sz` (rc 0, 187 of 187 runs,
   `HOSTIDLE` median 87; read: design §2.15; rows: `scripts/cost/reference/s0-size-27p-2026-12-27-rows.tsv.gz`).
   Done at 10:48: `pebuild4` (typecheck rc 0, both builds rc 0, the fifth set's markers in both apps, no lane
   switched off; the previous apps in `S/s0/apps-old4`). Done at 11:24: `edge27p` (rc 0, 60 of 60 runs,
   `HOSTIDLE` median 89; read: design §2.16; rows and the plain-row cells' raw files:
   `scripts/cost/reference/s0-edge-27p-2026-12-27-rows.tsv.gz` and `.tar.gz`; the five cells with controls have
   their samples in `S/s0/out-edge27p` only). `floor5175` started 11:26 (`UILOCK` 11:37:55, 189 runs, until about
   12:50). The queue before these, as rewritten at
   08:26 (earlier ones: `S/s0/chain.queue.before-v3`, `.before-0822`): `floor2175` (27 cells, `-r 5`), `floor4175` =
   `-S floor4 -l 175 -r 7 --minpairs 6 --tag v4` (45 cells, 315 runs, about 100 min), `floor3s27p` = `-S floor3s -l
   27p -r 7 --minpairs 6 --tag v3s`, `floor2`, `floor427p` = the fourth set with `-l 27p`, `ms27f`, `fling2175`,
   `fling2`, `sp27p`. A mid-lane look without touching the lane: the meter's log is in the device's container
   (`~/Library/Developer/CoreSimulator/Devices/<udid>/data/Containers/Data/Application/*/tmp/busy.log`; the udid is
   the status file's `CREATED` line): copy it to `<dir>/<lane>-b0.busy.log` beside an empty `<lane>-b0.full.log` and
   run `phases.py --cells --loadmax 99 <dir> <lane> "<pairs>" 3` (`S/tools/celltab.py <phases file> <unit>
   <gesture:phase> ...` prints the per-cell medians as one table).
2. As each step ends: `out-<name>/phases-<lane>.txt` (and `attr-<lane>.txt`; its coverage column first), `SETTLED` /
   `HOSTIDLE` / `RC` in `out-<name>/raw/*.status`, the reading into the design (the floor against §2.6's and §5.6's;
   the attribution of the lift, the start, the first touch and of early against late frames, R11 to R14; 17.5 against
   F4 / F5), the rows into `scripts/cost/reference/` in a commit of their own.
3. `phases.py` reads the split since 04:54 on 2026-12-27 (put in place atomically between two calls; `Pcyc` / `Ecyc`
   columns, rows files with thirteen fields, older files unchanged byte for byte: README). The second set of floor
   pages is in the overlay (`CostFloorScreens.swift`: floorB0g, B0b, BW0, BW1, BW3, BWc, BF, B2d, B23p, B23q; design
   appendix B; df8e3d7), TYPECHECKED on 2026-12-27 between two chain steps (`swiftc -typecheck -swift-version 6
   -strict-concurrency=complete -target arm64-apple-ios15.0-simulator` with `S/tc/stubs.swift`: rc 0, no
   diagnostic) and not yet built into the apps. The suite `floor2` is in `configs/cells-s0.txt` (19 sampled `n3`
   cells with `rel-NT-nhc` / `rel-D-nhc` and the references in one batch, 17 pairs); its build and its two lanes
   are among the chain's last steps (Next 1). If 17.5's attribution asks for a page of its own, add it to the
   overlay and typecheck it in a gap between two steps before `pebuild2` starts (about 11:30). The second fling in a
   launch is written (program `fl2`, suite `fling2`; `phases.py` reads it: checked on fabricated two-fling runs
   and byte-identical on the saved rows). The third set is read with `phases.py`'s tables (`floor3`) and, sampled,
   with `roots.py` on 17.5 and `attrw.py` on 27.0 (`floor3s`). What it decides: Stage 1's bound on 17.5 (B23t
   against B23 and D), Stage 5's reach (which variant is flat from 30 to 300 rows, on each OS), the share of the
   test driver's accessibility (B1a, B0a), and the bound of a content layer moved outside SwiftUI (B1u; the user's
   call at §5.6's gate). Then a measured bound for what is still an estimate in the design and Stage 0's exit.
4. Then Stage 4 (its work list is design §5.4, "Attributed") and Stage 2, after the user's word on it. Decisions 3 to
   6 and 8 to 11 are open (10: the cycles of frames run wholly on a performance core as the time unit; 11: the first
   touch judged against a native page with a tap gesture).
The scratchpad was left in place on 2026-12-24 (`…/scratchpad/s0`, 3.9 GB: the built apps, DerivedData, 3.4 GB of
  extracted 27.0 frameworks, the logs of the runs). If the scratchpad is gone: `run.sh -S smoke,phases,floor,size,attr --build-only -o <dir>`, then
  `scripts/cost/dsc-extract.sh` for the 27.0 frameworks (3.4 GB, about 25 s).
Tests: `run.sh --build-only` → rc 0 (Debug + UI tests, Release). Kit check on a private 27.0 device (`-S smoke`, load limit
  raised) → 36 of 36 runs, 17 of 18 kept runs valid. `-S floor` → stopped at 43 of 84, 31 kept runs, 29 valid.
  `phases.py` on the saved logs before and after this commit → identical. `calm 30` with a load mocked to 5 on the
  saturated Mac → refused (0 % idle). `hostidle.py` → samples, ends with its parent. Per-run idle note and void with a
  planted host log → as planted. 2026-12-24: `scripts/cost/dryrun-lane.sh` → 24 of 24 checks (two false starts, an abort
  with the lock free during the wait, the deadline, a complete plan that exits 65); the same script against the previous
  `lane.sh` / `lib.sh` → 15 of 24 (it fails where the old lane starts at once and retakes the lock at the deadline).
  2026-12-24, a real lane: `steady` passed twice (after 6 and 11 calm minutes), `FALSESTART` once (device deleted, no
  lock taken, hold 600 s); stopped by a TERM to `run.sh` (processes gone in 10 s, the device deleted). No run completed.
  2026-12-27: the boot check on a calm Mac → the numbers of Open; `scripts/cost/dryrun-lane.sh` → 27 of 27 checks (the 24,
  and scenario D: a boot that loads the host, calm within the bound, one device, no false start); the real lane →
  `steady` after 5 min 46 s, `SETTLED … after 0 s`, the lock at 00:36:53, 13 runs in the first 7 min at loads 4–6, none
  retaken. The verdict run → RC 0 in both batches (181 and 180 runs, 131012 and 130087 rows; one run retaken after
  a 176 s wait under another session's simulator boot; `SETTLED … after 0 s` twice; `HOSTIDLE` median 61 and 63).
  `phases.py --from` on the saved rows before and after 4f9172e → every line outside down / start / lift identical; on
  the saved floor rows of 2026-12-23 → reads. The README's "calm run" command → byte-identical to the table the design
  cites. No library suite run (no library change).
Usage: not measured
