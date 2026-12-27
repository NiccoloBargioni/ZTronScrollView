# Render cost against native: what item 108's data shows, and a staged strategy to close the gap without changing behaviour (proposed D127)

Status 2026-12-27: **design, with Stage 0 under way** (on 27.0 preferred its verdict run is in, §2.7, the floor, §2.8, and the
attribution with the core each frame ran on, §2.9; on 17.5 its verdict run, §2.10, its floor, attribution and size
runs, §2.11 to §2.14; on 27.0 the size sweep, §2.15, the start and the lift attributed, §2.16, and a run driven by hand
without an accessibility client, §2.17; on 17.5 the fifth set of floor pages, §2.18; on 27.0 the sixth set, §2.19;
the seventh set on both OS lines, §2.20; an eighth set, the forced path and the remaining floor suites follow.
PAUSED on the user's word 2026-12-27 17:00, the chain stopped between two steps; the handoff says how it resumes). No library file has changed. §2.1 to §2.5 and §3 stand as first
written, before anything was measured: their numbers come from saved runs (`scripts/cost/reference/nt-runs.tsv.gz`, the 1020
kept runs of 2026-12-23, and older raw logs where named) and their mechanisms from reading this branch's sources
(`claude/d100-item106`, 813fa83). Each statement says how it is known: **measured**, **read** (in code, not profiled) or
**inferred**. §2.6 adds Stage 0's first readings, taken the same day on a Mac saturated by other sessions (load 400–1000;
the kit's timing needs it below 30) and therefore read in main-thread instructions only. The document answers the
reopening of items 108 and 107 (ruling of 2026-12-13).

**Accepted by the user on 2026-12-23** ("Accept. We will run when the machine load drops"): decisions 1, 2 and 7 of §9 (the
per-phase pass rule, Release carries the verdict, the instruction counter in the kit only), and later the same day
("I accept it") the main thread's own counter in the kit's scratch meter, which decision 7 did not name (§9). Stage 0 is
therefore started: its kit is built on this branch (299b621 to 01c63fd; `scripts/cost/README.md`, "Stage 0"; §5.0.1 says
what it covers) and has run.
Its first readings, in main-thread instructions and taken on a saturated Mac, are §2.6. The verdict in milliseconds (§4)
was taken for 27.0 preferred on 2026-12-27, when the load had dropped: §2.7, which also corrects the start and lift rows
of §2.6 and adds a touch-down row. Decisions 3 to 6 stay open until their stage; decisions 8 to 11 are new.

Names used throughout: **D** = this branch's ZTron page, **NT** = the same app's native `ScrollView` page (`COST-item108.md` §1).
Lanes: **27p** = iOS 27.0 preferred path, **27f** = iOS 27.0 with every fallback forced, **175** = iOS 17.5. Configs: **long** (30 rows,
scaling header), **short** (2 rows, header, the drag ends in the rubber band), **nh** (30 rows, no header). Speeds: **n** = 300 pt/s,
**f** = 1000 pt/s. "Stage" always means a stage of this plan; "S4", "S7" are SPEC sections.

## 1. The answer in short

**What the saved data says once it is split by phase of the drag (§2).**

- Item 108's "about 2x at the median" is a median over drag frames and idle frames pooled together. Split by phase, at
  300 pt/s, D costs **1.4–2.8x** native per frame while the finger moves, **2.7–4.1x** in the band's spring-back (the only
  clock-driven frames the kit has), **2.8–4.6x** in the start frame, and on 17.5 its lift frame costs **18–20 ms against
  2.1–2.5 ms**. At rest the two pages are equal (0.06–0.16 ms).
- Three readings of `COST-item108.md` §5 do not hold. The 27.0 dropped-frame spike is on the native page too. The header does
  add cost (up to 0.7 ms per frame). The six passing cells are native flinging after the scripted hold while ZTron rests, not
  row realization.
- The instrument has limits that matter for any fix. It measures only the first drag after a fresh launch, only Debug builds, and
  has no deceleration, held-finger or second-drag row. Its unit, milliseconds of main-thread time, changes by a factor of 2.5–5
  inside one run for a reason the data cannot name. Ratios between the two pages at the same frame are usable. Absolute
  milliseconds are not yet.

**Why D costs more (§3, read in code).** Per frame, native does one thing: one offset change, one layer commit. D does more in
four ways:

1. It wakes the main thread twice per finger frame, because the frame clock runs through every drag only to flush `didScroll`.
2. It draws clock-driven motion in two SwiftUI update passes per frame: the tick, then the state write the tick causes.
3. It re-evaluates more than what changes on screen: the indicator leaf on every write, the header chain even when its output is
   constant, seven modifiers rebuilt around the content transform.
4. It does work at the start and at the lift of a drag that native does not do.

**The strategy (§5).**

| Stage | What changes | Frames it helps | Behaviour risk |
|---|---|---|---|
| 0 | Repair the instrument, attribute the cost, measure the pure-SwiftUI floor (kit and demo scratch only) | decides the rest | none |
| 1 | No frame clock while a finger tracks; `didScroll` is flushed at the end of the touch's own run-loop turn | finger frames, held finger, touch-down | low: `didScroll` arrives earlier in the same frame |
| 2 | Per-frame work equals what changes on screen: a one-effect hot leaf, the thumb moved by transform, the header chain skipped below its leaves while its output is constant | finger and clock frames | low: same math, fewer evaluations; the header part is the delicate one |
| 3 | Clock motions drawn in one pass, sampled at render time | deceleration, bounce, animated scroll | medium (variant C), high (variant A) |
| 4 | Start, lift and touch-down frames: attribute, then fix what the profile names | start, lift | depends on the finding |
| 5 | Cost independent of content size | large content, iOS 15–16 | medium on 15–16 |
| 6 | Decision gate if a measured floor stays above native | | the user's decision |

**What to expect.** Stages 1 and 2 remove work that is provably not needed, and I expect them to bring a page without a header
close to native on finger frames. A collapsing header will stay above the native page as long as it lays out the app's header
view every frame, which is what the feature is. Clock frames, which are most of the frames of real scrolling, need Stage 3.
Whether pure SwiftUI can reach **at or below** native on every row is not known today. Stage 0's floor experiment (§5.0, six bare
pages) answers it before any library change, and Stage 6 puts the options to the user if the answer is no.

**After the first readings (§2.6; instructions on a loaded Mac, one to three runs, 27.0 only: to be confirmed in milliseconds).**

- The excess is mostly the library's own, not the price of pure SwiftUI. Per touch event of a drag the native page retires
  2.4–2.7 M instructions, the bare two-gesture structure the library is built on 3.1–3.2 M, the library 4.4 M. Stage 2 is
  where a finger frame's gain is.
- The largest ratios are single frames that repeat at every gesture: the lift (9.8 M against 1.0 M, every lift; 21 M
  against 2.5 M after a fling) and the start (9.5 M against 2.0–2.3 M from the second drag on). Neither is first use.
  Stage 4 moves forward.
- The tracking clock costs about 0.1 M per frame and a held finger is already at native. Stage 1's gain is small, and on
  27.0 its flush has to be the synchronous one.
- Drawing a clock motion in one pass saves 6 % of a bare clock frame. A SwiftUI-animated effect halves it and is the only
  bare structure near native's spring-back frame (not yet like for like). Stage 3's variant C is near its own drop line;
  variant A becomes the question of decision 4.
- A bare pure-SwiftUI scroller with one gesture is at the full-screen native page (0.98–1.10x) and about 1.2–1.3x the
  native page of its own viewport (one run). If the calm run confirms that, "at or below native" on finger frames is out
  of pure SwiftUI's reach whatever the library does, and Stage 6 is reached.

**After the calm run (§2.7; 27.0 preferred, Release, 16 pairs, milliseconds and instructions).**

- The verdict: D fails every row in which something moves or a touch begins or ends, and equals native held, at rest
  and idle. One row passes: the start of the first drag of a launch.
- Finger frames cost 1.28–1.48x native in milliseconds and 1.7–2.65x in instructions (1.40–1.65x and 2.1–2.2x against
  the native page of the same viewport). A deceleration frame 1.37–1.74x; the band's spring-back 1.09–1.14x without a
  header and 2.4x with one.
- Two rows of §2.6 were cut one frame late and are corrected. The lift is two heavy frames, 2.1–2.9x native (5.7–7.5 ms
  against 2.4–3.2 ms), not 9–10x, and on a header page one lift in four loses a frame. The start is 1.3–2.1x from the
  second drag on; on the first drag native's own start is the dearer one.
- A row the table lacked holds the largest gap: the first touch of a launch costs 17–20 ms against 2.5–3.0 ms and loses
  one or two frames. It is the bare structure's, not the library's (§2.8, R23): a page with one SwiftUI gesture pays
  65 M instructions and 14 ms there (native 25 M and 2.8 ms), the second gesture 11 M more, the clock's first start
  22 M more, the library 5.5 M more.
- The floor (§2.8): the smallest pure-SwiftUI scroller is at native in milliseconds on finger frames and 4–12 % above
  it in instructions (30 % like for like), so the finger rows cannot pass §4's two-unit rule in pure SwiftUI: §5.6's
  gate is reached, with its numbers. The lift, the later touch-downs and starts, and every clock frame have a floor at
  or below native, so those gaps are the library's own and closable. (All of this at 30 rows. On long content the
  finger frames' floor is 2.1x native's instructions, and at equal content a stepped clock frame's is 1.71x: §2.15.)
- Milliseconds on this Mac follow the host's power management: except for 0.1–0.3 s after a burst, an instruction
  costs the main thread four to five times the cycles, on both pages and at constant work. That is F3's rise, and it
  is the efficiency core (§2.9). Instructions are the unit that neither the load nor the host moves, and only a
  device (decision 6) says what a phone does.

**After the attribution run (§2.9; 27.0 preferred, Release, four runs a cell, sampled at 4000 Hz).**

- The Mac moves the main thread to an efficiency core about 0.3 s after a touch, where an instruction costs 5–6 times
  the cycles, and keeps a heavier page on the fast cores longer. Milliseconds therefore compare the two pages at
  different kinds of core, in D's favour. At equal cores a finger frame costs D 1.49–1.80x native (performance-core
  cycles), its bare structure 1.09–1.27x and the one-gesture page 0.93–1.17x. Decision 10 proposes that unit.
- The first touch of a launch is the Swift runtime answering SwiftUI's first conformance questions (71–75 % of it, on
  every page with a SwiftUI gesture; none of it the library's code). Without them the SwiftUI pages' first touch is at
  native's. A native page with a `Button` and a `Toggle` in each row pays 190 M at its first touch-down, the ZTron
  page on the same rows 241 M (three older runs, instructions): on such a page the row is 1.26x, not 3–4x
  (decision 11). The same runs show an unexplained 127 M at the ZTron page's first start on those rows.
- Two heavy frames belonged to the test driver: the 73–76 M frame of every first drag is the accessibility runtime,
  which XCUI switches on, and accessibility updates are 17 % of D's lift and 11 % of its start.
- The lift and the start are named. D's 11–12 M over its bare structure at each is: a graph update run inside each
  write whose transaction differs from the pending one's (the library writes offsets unanimated and flags plain:
  2.7 M per start, 1.5 M per lift), the flip on the whole content (every Text and shape re-checks its environment,
  and its accessibility attachments are rebuilt), and SwiftUI's gesture machinery; the library's own code is 3–4 %
  of it.
- A finger frame: the library adds 0.76 M to its bare structure's 3.02 M (native 2.21 M), and a header 1.55 M more.
  Removing all of the first leaves D at 1.37x native in instructions and 1.09–1.27x in performance-core cycles.

**After the 17.5 verdict run (§2.10; iOS 17.5, Release, 16 pairs; its floor, attribution and size runs follow).**

- 17.5 fails the rows 27.0 fails, the first start included, and by more: a finger frame costs 2.6x native's
  instructions and 1.9–2.4x its milliseconds (6.0 against 2.27 M, 4.1–4.3 against 1.9–2.3 ms), a start 5.2–6.1x, a
  lift 3.2–3.5x, a deceleration frame 3.3–3.7x.
- The excess over 27.0 is work per row of content: 0.11–0.12 M instructions per row in every finger frame, against
  0.05 M on 27.0 and 0.025 M on the native page. With two rows the 17.5 page costs what the 27.0 page does. What that
  work is has not been read: the 17.5 attribution run says. Stage 5 is no longer conditional.
- F5 is the first lift of a launch: 13–15 ms against 3 ms in Release (34–36 M instructions against 2.8 M), 24 ms in
  Debug; later lifts 6 ms against 2.5 ms. 26 M of it is first use, which 27.0 does not have at its lift.
- A held finger fails in milliseconds (1.12–1.15x) with the instructions equal: 10–12 % more cycles for the same
  count, in every held frame.
- 27.0's dear first touch (104 M on the main thread) is not on 17.5 (24 M against 13.5 M).
- On 17.5 the two pages run each phase on the same kind of core, so its milliseconds agree with its cycles; the
  equal-core column there is the efficiency core's (decision 10 as amended in §9 allows it).

**After the floor and the attribution on 17.5 (§2.11, §2.12; iOS 17.5, Release; 10 pairs, then four sampled runs a
cell).**

- On 17.5 the smallest pure-SwiftUI scroller is itself above native on a finger frame: 1.7x in instructions and
  1.35–1.45x in milliseconds (on 27.0 it is at native). Of D's 3.7 M over native, 1.6 M are that floor, 0.26 M the
  bare structure's and 1.9 M the library's own. No library change removes the floor's part unless another way of
  moving rows costs less: the third set of floor pages (appendix B) measures seven.
- The held finger's cost is the clock: a page with one gesture and no clock holds at half of native's cost.
- From the second drag on, the lift, the start and the touch-down have a floor at native. The excess is the
  library's (5 M per lift, 13 M per start), and so is the first use at the first start and the first lift.
- SwiftUI's names are stripped in the 17.5 runtime, so the attribution is read by run-loop root. The floor's excess
  is SwiftUI's update of the moved rows. The library page updates the graph in two places in every finger frame (the
  gesture's write, 2.0 M, and the clock's tick, 1.8 M) where its bare structure, and 27.0, update once; so Stage 1
  may be worth far more on 17.5 than the clock alone (one floor page of the third set measures it).
- The cost per row sits in the update that draws the write, and its leaf is the Swift runtime: identities compared
  and existentials cast per row and frame. 27.0 names the rules that run per row: the layer update, the background's
  safe-area resolution through the moved transform, the hit-test responder, accessibility. That is Stage 5's list.
- The library's own code is 0.12 M of a 6.09 M finger frame; the rest is what its structure has SwiftUI do.
- A SwiftUI-animated effect stays on the main thread on 17.5 (148 evaluations of 148): variant A saves 6 % of a
  clock frame's instructions there, not half.
- A flush performed from the gesture is drawn with the move on 17.5 and one frame late on 27.0; the synchronous
  flush is right on both.

**After the size sweep on 17.5 (§2.13; 30, 300 and 3000 rows, 10 pairs, one drag a launch).**

- Per row and finger frame: native 0.027 M instructions, the bare one-gesture page 0.082 M, the library 0.107 M.
  Three quarters of the library's cost per row on 17.5 is what a SwiftUI effect over plain rows costs there. At 300
  rows the bare page is 2.7x native and the library 3.6x.
- The library's first start and first lift grow faster than the content: 28, 388 and 58 400 M instructions at 30,
  300 and 3000 rows (native 5, 12 and 87 M; the bare structure a finger frame's worth). That is 34 ms and 55 ms at
  300 rows and a 3.6 s frame at 3000 rows in which nothing follows the finger; with a `Button` and a `Toggle` in
  each row, 273 ms and 291 ms at 300 rows. The candidate is the `.disabled` flip on the whole content at a drag's
  start and lift (D11). Whether every drag pays it, and whether the flip alone reproduces it, are queued.
- A clock frame's floor on 17.5 is 2.2x native's deceleration frame at equal content; the library is 1.5x that
  floor, and none of Stage 3's variants moves the floor.

**After the third set of floor pages on 17.5 (§2.14; 26 pages, three drags a launch, 10 pairs).**

- Every drag of the library page pays the start and the lift that grow with the content, not only the first: at 300
  rows 370–388 M instructions and 31–36 ms at each start, 324 M and 37 ms at each lift, against native's 10.7 M /
  2.0 ms and 2.8 M / 2.3 ms. That is two dropped frames at 60 Hz at every touch of a 300-row page, so Stage 4 comes
  first on 17.5.
- No pure-SwiftUI way of moving the rows is cheaper per row. With or without a geometry group, a compositing group
  or a clip, by an effect or by an offset, a moved row costs 0.078–0.085 M a frame against native's 0.027 M.
  Accessibility is 0.006 M of it, and native pays the same.
- Rows hosted in a UIKit view and moved by its layer cost what native's cost (1.01x at 30 rows, 1.14x at 300 in
  instructions; 1.03x in cycles at equal cores). It is a measured bound in the kit's scratch, outside the
  non-negotiables, and whether it is ever an option is the user's call (§9, decision 12).
- The transacted offset write costs nothing on 17.5: the candidate for the library's 1.9 M over its bare structure
  is refuted, and the fourth set bisects the library's wrappers instead.

**After the size sweep on 27.0 (§2.15; 30, 300 and 3000 rows, 10 pairs, one drag a launch).**

- The start and the lift that grow with the content are on the current OS too: 17.6 ms and 32 ms at 300 rows
  (native 5 and 3 ms), a frozen frame of a second each at 3000 rows. They are the library's largest cost on long
  content on both OS lines, and Stage 4 comes first for that reason. (These are the figures of a session with an
  accessibility client, as every run of the kit is: the next paragraph.)
- Per row and finger frame on 27.0: native 0.014 M instructions, the bare one-gesture page 0.039 M, the library
  0.047 M. At 30 rows the bare page is at native; at 300 rows it costs 2.1x native's instructions and 1.74x its
  cycles at equal cores. So the floor fails on long content on 27.0 as on 17.5, and decision 12 is about every OS
  line: a row moved by a SwiftUI effect costs 2.8 to 3 times a row moved by UIKit's scroll view.
- With a `Button` and a `Toggle` in each row the library's cost per row is six times native's on 27.0 (0.150
  against 0.025 M), and its lift at 300 rows is a frame of 182 ms.
- At equal content a stepped clock frame's floor is 1.71x native's instructions on 27.0 (equal in milliseconds);
  the SwiftUI-animated effect is the one clock frame below native.

**After the start and the lift were attributed on 27.0 (§2.16; 300 rows, three drags, sampled).**

- Every drag pays the start and the lift on 27.0 as on 17.5.
- The cause is an environment write above the content at the edges of a drag: D11's `.disabled`. Any environment
  key costs the same there, and the hit-testing gate costs nothing.
- Most of that cost at 300 rows (two thirds by the samples; 86–89 % by the run without a client, §2.17), and
  nearly all of it at 3000, is SwiftUI re-deriving every row's
  accessibility attachment once per gesture modifier above the content (the library has three). SwiftUI does that
  only with an accessibility client attached, and XCUI, which drives every run of the kit, is one. So the frames of
  a second at 3000 rows are what a drag's edge costs a VoiceOver, Switch Control, Voice Control or Full Keyboard
  Access user, and a UI test. They are not what a user without an assistive technology pays.
- What every user pays was estimated here from the samples and has been measured since: the next paragraph.
- With controls in the rows the dearest frame on 27.0 is the platform's: SwiftUI's hit test walks every control at
  each drag's start, on any page.

**After a run driven by hand, without an accessibility client (§2.17; 27.0, two runs a cell, read in instructions).**

- What every user pays at an edge at 300 rows: 23–25 M instructions for the start's dearest frame and 33 M for the
  lift's, where a session with a client pays 220 and 232 M. Native: 6 and 2.5 M; the bare page: 15 and 13.5 M. The
  estimate written before the run (33–43 and 64–81 M) was too high.
- The finger frame is the same with and without a client: 16.9 M against native's 5.7 M at 300 rows.
- At 3000 rows there is no frozen second without a client. The first touch is one frame of 123 ms, a later start
  51–64 ms, a lift 76–82 ms; native's own first touch is 52 ms and its other frames 5–7 ms.
- On long content the finger frame is the larger cost: 258.5 M instructions and 17.7 ms a frame at 3000 rows
  against native's 43.5 M and 5.2 ms, more than one refresh of a 60 Hz display. It grows faster than the rows: in
  every frame SwiftUI puts every row's layer back at its index when the rows are moved by an effect above them, and
  one such call costs in proportion to the number of rows. The bare page makes the same call, so this belongs to
  the floor (decision 12), not to the library.
- Stage 4's first item keeps its place. Its weight differs by user: the environment write is worth 23 M an edge at
  300 rows to a user without an assistive technology and 96–200 M to one with.

**After the fifth set of floor pages on 17.5 (§2.18; the two bounds for rows that UIKit moves, the library by mask).**

- Both bounds are read on 17.5, per finger frame at 300 rows: rows moved by a UIKit layer cost 1.13x native's
  instructions (0.93x in milliseconds); rows in SwiftUI's own `ScrollView`, moved through a scroll reader, 1.47x
  (1.13x in milliseconds), half the bare page's frame.
- 43 % of the library's finger frame at 300 rows on 17.5 is every row's background resolving the safe area again in
  every frame. A native scroll view ends that chain at itself and pays nothing. With rows whose background does not
  read the safe area the library costs 2.0x native's instructions in place of 3.6x.
- So the floor of §2.11 to §2.14 is the floor for rows of the demo's kind (a `background` of the default kind, as
  most app rows have), and a remedy inside pure SwiftUI may exist. The seventh set (suite `rowsbg`, queued first on
  both OS lines) measures the bare page with plain rows, with its rows inside a scroll view that cannot scroll, and
  with such a scroll view moved as one layer. Decision 12 waits for it.

**After the sixth set on 27.0 (§2.19; XCUI sessions, so with an accessibility client).**

- The edge cost with a client is one accessibility pass per gesture modifier above the content, measured: 111, 172
  and 233 M instructions at 300 rows for one, two and three modifiers, nothing without the flip. The library has
  three and equals the three-modifier page.
- With the rows hidden from accessibility the edges fall to 37–50 M in the library (51–56 M on the flip page,
  whatever the count), and the frozen second at 3000 rows becomes a frame of 42–61 ms. Hiding rows is the control,
  not a remedy.
- The finger frame that grows faster than the rows is the floor's. At 3000 rows one update of the bare page costs
  216 M instructions against native's 44 M (4.9x); the library adds 14–17 %. 70 M of the 216 is SwiftUI
  re-inserting every row's layer, a call whose cost grows with the square of the rows.

**After the seventh set on 17.5 (§2.20).**

- A pure-SwiftUI structure reaches native's milliseconds there. With the rows inside a scroll view that cannot
  scroll, and that scroll view moved whole by the effect, a finger frame costs 1.18x native's instructions at 300
  rows and 1.23x at 3000, and 1.02–1.12x and 1.02x of its milliseconds (the bare page: 2.66x and 2.97x; rows that
  a UIKit layer moves: 1.13x and 1.18x).
- An effect that layout ignores is below native (0.87x of its instructions at both sizes, 0.95x and 0.60x of its
  milliseconds). It is a bound: nothing under it sees the move.
- Consuming the safe area above the effect changes nothing, on the bare page and in the library alike (the
  library with `contentInsetAdjustmentBehavior = .always`: 34.5 against 34.6 M). The suspect of §2.18 is refuted:
  only a scroll view, or rows that do not read the safe area, end the chain.
- These are floors. The library's own work comes on top (4.8 M a finger frame over its bare structure with plain
  rows), so no structure measured brings the library to native's instructions on 17.5 by itself. An eighth set
  measures the first structure in the library itself, through its public API.

**After the same set on 27.0 (§2.20, R95 to R98).**

- The scroll view moved whole holds on 27.0 too: 1.20x native's instructions at 300 rows and 1.28x at 3000
  (1.16x its milliseconds at 3000), where the bare page is 2.3x and 4.9x. It is the only pure-SwiftUI structure
  measured that stays near native on both OS lines.
- The effect that layout ignores does not help on 27.0: 1.2x at 300 rows, 3.6x at 3000. There the frame is the
  display list's, not the graph's.
- On 27.0 the geometry group is the larger part of the bare page's frame at 3000 rows: 90 M an event without it,
  216 M with it. The library has that group for the rotation seam; a scroll view moved whole is one rigid layer
  by construction.
- Rows that a UIKit view moves are below native on 27.0 (0.87–0.89x).

**Decisions needed from the user: §9.** The first is whether the per-phase pass rule of §4 replaces item 108's pooled windows.

## 2. What the saved measurements say

### 2.1 How the saved runs were re-read

Column 13 of `nt-runs.tsv.gz` holds the busy time of every frame in a run's two windows (`scripts/cost/analyze.py:95-102`):
the last frame before the slop (frame 0), the pull window `[slop, slop + D + 20 ms]`, then the release window
`[lift, lift + D + 20 ms]`. With `n` (D = 1 s) the lift is frame 62; with `f` (D = 0.3 s) it is frame 20. The hold between the
two windows (0.3 s, finger down and still) is not in the file.

Phases used below, all medians of busy ms per frame over every kept run of a cell (17 runs per cell on 27f, 32–34 elsewhere):

- **start**: the kit's own start value, the dearest of the last frame before the slop and the three after it.
- **early pull**: frames 2–5. **late pull**: frames 25–58 (`n`).
- **lift**: the dearest of frames 61–64 (`n`) or 20–22 (`f`).
- **after the lift**: frames 67–92 (`n`). On `short` this is the band's spring-back. On `long` and `nh` the content rests.

The script is in appendix A.

### 2.2 Per-phase table, 300 pt/s (measured; D / NT, busy ms per frame)

| Lane, config | Start | Early pull | Late pull (median) | Late pull (p95) | Lift | After the lift |
|---|---|---|---|---|---|---|
| 27p nh | 3.59 / 1.27 | 1.34 / 0.95 | 3.36 / 1.96 | 4.46 / 3.00 | 2.08 / 0.79 | 0.13 / 0.16 |
| 27p long | 4.22 / 1.31 | 2.03 / 0.92 | 3.76 / 2.13 | 4.99 / 3.03 | 2.19 / 0.68 | 0.13 / 0.14 |
| 27p short | 3.66 / 1.25 | 1.67 / 0.86 | 3.31 / 1.70 | 4.80 / 2.87 | 1.48 / 1.36 | 2.65 / 0.98 |
| 27f nh | 3.52 / 1.06 | 1.10 / 0.79 | 3.42 / 2.44 | 5.23 / 3.56 | 2.04 / 0.76 | 0.11 / 0.11 |
| 27f long | 3.63 / 1.03 | 1.25 / 0.73 | 4.08 / 2.14 | 5.73 / 3.46 | 1.95 / 0.72 | 0.13 / 0.12 |
| 27f short | 3.08 / 1.00 | 1.24 / 0.67 | 3.83 / 1.73 | 5.57 / 3.18 | 1.06 / 1.39 | 2.86 / 1.06 |
| 175 nh | 3.70 / 0.99 | 1.07 / 0.40 | 4.51 / 1.86 | 7.50 / 3.31 | 19.33 / 2.36 | 0.06 / 0.06 |
| 175 long | 4.47 / 0.98 | 1.44 / 0.51 | 4.53 / 1.96 | 7.50 / 3.41 | 20.09 / 2.52 | 0.06 / 0.06 |
| 175 short | 2.67 / 0.95 | 1.10 / 0.46 | 4.11 / 1.50 | 6.79 / 2.82 | 18.03 / 2.06 | 3.39 / 0.83 |

At 1000 pt/s the start is 3.7–6.7 / 0.9–1.3, the early pull 1.0–1.7 / 0.3–0.9, and the 17.5 lift 17.6–19.7 / 2.2–2.4.

### 2.3 Findings

**F1. Idle is at parity (measured).** After a lift that rests, both pages cost 0.06–0.16 ms per frame. S4.7's zero idle cost holds.

**F2. Finger frames cost 1.4–2.8x native (measured).** Early pull: 1.4x (27p nh), 1.9–2.2x (27p with a header), 2.4–2.8x (175).
Late pull: 1.7–1.9x (27p), 1.4–2.2x (27f), 2.3–2.7x (175).

**F3. Both pages get dearer a few frames into a motion, and D more slowly and further (measured).** Medians per frame after
the slop, `nh`, 300 pt/s:

| | Frames 2–4 | Rise | Plateau |
|---|---|---|---|
| 175 NT | 0.3–0.4 | frames 5–8 | 1.8–2.0 |
| 175 D | 1.0–1.1 | frames 6–10 | 4.2–4.6 |
| 27p NT | 0.8–0.9 | frames 5–10 | 1.9–2.2 |
| 27p D | 1.3–1.4 | frames 7–21 | 3.3–3.5 |

On 17.5 the rise sits at the same frames at 1000 pt/s (D: 1.0 in frames 2–5, 3.2 in frames 8–15), so it follows time since
the motion began (about 0.1 s), not distance. D shows the same rise again in the spring-back after the lift, with no touch at
all (175 `short`: 1.0, 0.8, 1.3, 2.0, 2.6, 2.9, 3.2, 3.4, then 3.4–3.7). Native's spring-back is flat (0.8–0.9). The cause is
not known: §2.5. **Placed on 27.0 by R11 (§2.7): the work per frame is flat, and an instruction costs 4–5 times
the cycles outside 0.1–0.3 s after a burst. The cause is the host's.**

**F4. The start frame costs 2.8–4.6x native (measured).** At 300 pt/s 2.7–4.5 ms against 0.9–1.3 ms. At 1000 pt/s on 27f
6.0–6.7 ms against 1.0–1.2 ms. Every measured drag is the first drag of its process, so this includes whatever D does once
per launch. **Cut one frame late (§2.7, correction 1): the native value misses the frame in which its pan begins, the
dearest of a first drag. R14 replaces it on 27.0.**

**F5. On 17.5 the lift frame costs 18–20 ms (measured).** Native: 2.1–2.5 ms. Every config, both speeds, every kept run, and
again it is the first lift of the process. On 27.0 the lift costs 1.1–2.2 ms against 0.7–1.7 ms. This one frame is longer than a
60 Hz frame interval. Item 108's tables do not show it: it is one frame in about 120 per run, above the p95, and the start row
looks only at the slop. **Cut one frame late as well (§2.7): both values miss the frame that handles the lift. Re-read on
the calm 17.5 run (§2.10, R35): the first lift of a launch, 13.3–14.7 ms against 2.8–3.0 ms in Release and 24 ms in
Debug; later lifts 5.8–6.2 ms against 2.3–2.6 ms.**

**F6. Clock-driven frames cost 2.7–4.1x native (measured).** The band's spring-back on `short`: 2.65 / 0.98 (27p), 2.86 / 1.06
(27f), 3.39 / 0.83 (175). This is the only clock-driven motion the kit records. A real flick spends most of its frames in a
deceleration, which the kit never measures on D (F9).

**F7. The header adds up to 0.7 ms per frame (measured).** `long` against `nh`, early pull, while the header collapses: +0.69
(27p), +0.15 (27f), +0.37 (175). Late pull, where the header has reached its minimum for most frames: +0.40 (27p), +0.66 (27f),
+0.02 (175). So it is not free once collapsed on 27.0, which fits cause C (the header chain never goes cold).

**F8. The 27.0 spike is on both pages (measured).** A frame above 6 ms sits 12–19 frames after the slop at both speeds, which
is about 0.3–0.4 s after touch-down, in 30–32 of 33–34 D runs and in 26–33 of 32–34 NT runs (27p, `n`). The native page's
dearest pull frame has a median of 10.1–11.9 ms, D's 7.6–8.3 ms. On 27.0 the count of loaded accessibility images goes from 3 to 70 during every kept
run on both pages (47 to 47 on 17.5), which is the likely cause (inferred). On 17.5 the native page has no frame above 6 ms.
D's frames above 6 ms there are the upper end of its own plateau (median 4.1–4.5, p95 6.8–7.5). **Placed by R13 (§2.7):
73–76 M instructions and 12–14 ms once per launch, 0.40 s after the first touch-down, on every page.**

**F9. After a 1000 pt/s drag the two pages do different things (cost measured, cause inferred).** On `nh` and `long` the native
page keeps costing 1.1–1.4 ms per frame for the whole release window, while D is idle. At 300 pt/s both are idle. The cause
is a fact BTN-s1 recorded (D49): with `thenHoldForDuration` XCUITest sends no touch move during the hold, UIKit then flings
with the velocity from before the pause, and ZTron rests after 64 ms by SPEC S6's rest rule. So the `f` cells' release half
compares a native deceleration with a ZTron rest. This is what made item 108's six fast medians pass. It also gives the one
native deceleration number in the data: **1.1–1.4 ms per frame**.

**F10. D drops frames on 27.0 and the saved data cannot say where (measured).** Frame intervals above 25 ms inside the windows:
40–47 per cell on 27p (33–34 runs) and 19–25 on 27f (17 runs) for D, 0–1 for NT; 3–8 for D on 17.5. The file keeps busy time
only, not the interval of each frame, and the run's raw logs were not kept. **Answered on 27.0 by R15 (§2.7): the first
touch-down of a launch and the lifts, nothing in between.**

**F11. A held, unmoving finger costs D about 0.8 ms per frame (measured on an older build, D only).** Raw logs of the cost-27
round (27.0, short page, 16–19 runs per config, side-session notes, not in the repo): frames deep in the 0.3 s hold have a
median of 0.6–1.5 ms in most runs (11–16 of 16 per config) and sit at idle level (0.1–0.2 ms) in the others. Idle before the
touch is 0.13–0.15 ms. The native page's held-finger cost was never recorded.

**F12. The library's own Swift is a small part of a frame (measured, hosted).** In the d100-cost78 check's thread-CPU table
(hosted window, Debug), `track()` takes 30–65 µs where the whole frame takes 0.4–1.2 ms. Cost round 13 found the header page's
pull path unchanged in Release (17.5: Debug 1.11–1.18 ms, Release 1.09–1.43 ms; `M8b-s8-d76-magnified.md:1164`). So most of a
frame is SwiftUI's reaction to what the library asks of it. The lever is asking for less, not optimizing arithmetic.

### 2.4 Corrections to `COST-item108.md` §5

| §5 says | The per-phase data says |
|---|---|
| About 2x native per frame at the median of a normal drag (0.6–1.1 ms against 0.1–0.5) | Those medians pool drag frames with idle frames. Drag frames: 1.0–4.5 ms against 0.4–2.4 ms, 1.4–2.8x (F2) |
| Dropped frames on 27.0, native none | The dearest 27.0 frame is on both pages, and larger on native (F8). The dropped-frame count is D's alone, and its place in the run is unknown (F10) |
| The same without the header, so the header is not the cause | The header adds up to 0.7 ms per frame (F7). It is not the only cause |
| The six passing cells: native's median rises with row realization | The native page is a non-lazy `VStack`. Native is decelerating in those frames and ZTron is resting (F9) |

Not in §5 at all: the 17.5 lift frame (F5) and the clock-driven ratio (F6).

### 2.5 What the instrument cannot tell

- **The unit is unstable.** The same page's cost per frame rises 2.5–5x about 0.1 s into a motion (F3), and tick-only frames
  are 0.1–0.2 ms in some runs and 0.6–1.5 ms in others (F11). Thread CPU time tracks busy time throughout, so the main thread
  is executing, not waiting. Three explanations fit and the data cannot choose:
  - the host runs the thread slower (the Mac is an M3 with 4 performance and 4 efficiency cores, and the kept runs' load
    averaged 5–14);
  - real extra work starts about 0.1 s into a motion (SwiftUI, Core Animation or accessibility);
  - more touch events arrive per frame later in the drag. This one cannot explain D's rise in the spring-back.

  Ratios survive the first explanation and not the second. On 17.5 the ratio is about the same before and after the rise
  (2.7x, then 2.4x), which favours the first.
- **First use is not separated from steady state.** Every run is launch, wait 2 s, one drag.
- **Debug only.** `scripts/cost/build-app.sh` builds Debug. D's hot path carries DEBUG-only work (§3, cause F).
- **No like-for-like deceleration, no held finger, no second drag, no band without a header.**
- **The two pages do not carry the same features (read, found 2026-12-23 while building Stage 0's kit).** Every D config has a
  `.system` refresher (`ShortContentScreen.swift`, `-ZTronShortRefresher` defaults to 1) and a strip of demo controls above
  the scroll view. The native page has no `.refreshable` and no strip, so its viewport is taller. In the kit's upward drags
  the refresher's indicator leaf is not alive (`Refresh/RefreshIndicators.swift:458-459`), but the coordinator is sampled on
  every flush (§3.2, cause C). What that costs is not known. Stage 0 measures a D cell without the refresher beside the
  others.
- **No attribution.** No profiler has ever been run on these rows (`COST-item107.md` §4).

### 2.6 Stage 0's first readings, in main-thread instructions (2026-12-23, a saturated Mac)

**What ran.** Two batches on a private iOS 27.0 simulator (iPhone 18 Pro, preferred path), both with the load limit raised
because the Mac never went below a load of 400: the kit's check (suite `smoke`: 18 cells, one kept run each, every program
and page) and the floor suite, which I stopped at 43 of its 84 runs (12 cells, two or three kept runs each): one launch in
five to twenty stalled, each resume added four runs in eight to ten minutes, and a running lane holds the machine-wide UI
lane lock against the other sessions. Release build unless said. The rows are saved
(`scripts/cost/reference/s0-smoke-2026-12-23-rows.tsv.gz`, `s0-floor-2026-12-23-rows.tsv.gz`; README, "The first readings",
recomputes every number below).

**The unit.** Millions of instructions the main thread retired: per display frame (`Mmain`), or per touch event of the
phase (`Mev`) where a finger moves, because a loaded host delivers no event in 0 to 12 % of the frames and the work of
one event then spreads over two. It can be read on a loaded Mac and busy milliseconds cannot: the same cell in the two
batches agrees within a few percent (the library's lift frame 9.7 to 9.9 M in seven readings, native's 0.98 to 1.07 M;
D's drag frame 4.2 to 4.6 M per event), while in milliseconds the native page came out dearer than the ZTron page in one
pair and cheaper in the next.

**What these readings are not.** They are not §4's verdict: that needs milliseconds too, medians and 95th percentiles
over at least ten pairs, on a calm Mac. They are one lane (no 17.5, no forced path), one to three runs a cell, and the
header pages have one run. Instructions are work, not time: a wake-up or a cache miss costs time without many instructions.

Names: **NT** = the native page (874 pt of the screen, under the status bar and the home indicator), **NTs** = the native
page kept inside the safe area (776 pt, the viewport of every other page here), **D** = the ZTron page without header and
without the demo's chrome (778 pt), **B1 … B6, BP** = appendix B's bare pages. g1, g2, g3 = the three drags of one launch
(pull, back, pull; 310 pt at 300 pt/s).

Finger frames, 30 rows, M instructions per touch event (`late`: the second half of each drag):

| Page | g1 | g2 | g3 | against NT |
|---|---|---|---|---|
| NT | 2.68 | 2.44 | 2.45 | 1 |
| NTs (one run, the other batch) | 2.20 | 2.12 | 2.00 | 0.81–0.91x |
| B1: one gesture, one effect | 2.63 | 2.68 | 2.64 | 0.98–1.10x |
| B3: B1 and a ticking clock | 2.72 | 2.77 | 2.82 | 1.01–1.15x |
| B2: B1 and a second gesture | 3.17 | 3.10 | 3.64 | 1.18–1.49x |
| B23: both, the library's structure, bare | 3.14 | 3.18 | 3.07 | 1.17–1.30x |
| D | 4.36 | 4.37 | 4.43 | 1.63–1.81x |

The other phases, M instructions per frame (g1 / g2 / g3; start and lift are the dearest frame of the four around the
slop and around the lift). **The start and lift rows were cut one frame late and miss the frame that handles the event
on every page (§2.7, correction 1); §2.7's tables replace them:**

| Phase | NT | B1 | B23 | D | D against NT |
|---|---|---|---|---|---|
| start | 5.01 / 2.04 / 2.27 | 6.42 / 2.76 / 2.60 | 6.93 / 3.30 / 3.27 | 9.64 / 9.54 / 9.52 | 1.9x, 4.7x, 4.2x |
| hold (finger down, still) | 0.61 / 0.62 / 0.60 | 0.43 | 0.54 | 0.57 | 0.92–0.95x |
| lift | 1.06 / 1.00 / 0.98 | 1.33 / 0.73 / 0.74 | 1.70 / 1.63 / 1.66 | 9.88 / 9.82 / 9.81 | 9.3–10.0x |
| at rest | 0.15 | 0.15 | 0.15 | 0.15 | 1.0x |

A fling (60 rows, 310 pt at 1000 pt/s, lifted without a hold) and the clock frames, M instructions per frame:

| Row | Native | D | Bare |
|---|---|---|---|
| Fling, per touch event | 2.84–2.94 | 5.73–5.84 (2.0x) | |
| Fling, lift frame | 2.48 | 21.3 (8.6x) | |
| Deceleration, median frame | 1.57 | 4.00 (2.55x) | |
| Deceleration, 95th percentile | 1.98 | 4.07 (2.1x) | |
| Band spring-back, 2 rows and a header (one run) | 0.78 | 2.74–3.11 (3.5–4.0x) | |
| Band pull, 2 rows and a header, per frame (one run) | 1.81–1.84 | 4.42–5.25 (2.4–2.9x) | |
| A spring stepped by the clock's action (B4) | | | 1.61 |
| The same spring sampled in the clock's closure (B5, variant C) | | | 1.52 |
| The same spring sampled by a SwiftUI-animated effect (B6, variant A) | | | 0.84 |

**R1. F3's rise is slower execution, not more work (measured on the loaded host).** Frame by frame through the first
pull, D's main-thread instructions stay at 4.2–4.5 M for 45 frames, with one touch event in every frame, while its
cycles rise from 3.8–4.1 M to 5–8 M and its busy time from 1.3 ms to 2–3 ms. So of §2.5's three explanations the first
holds here (the host runs the thread slower) and the other two do not (more work, more events). Ratios between the two
pages at the same frame are the truth, absolute milliseconds are the host's. On the calm runs of item 108 the rise was
2.5–5x, so this is to be seen again on a calm Mac.

**R2. A finger frame costs D 1.6–1.8x the native page, and about 2.0–2.2x the native page of the same viewport.** The
native `ScrollView` under the status bar is itself 10–20 % dearer per event than the same page inside the safe area
(one run). Item 108 compared a 520 pt ZTron view with the 874 pt native one. The like-for-like reference is NTs; it is
now in the `floor` suite beside `phases`.

**R3. About two thirds of that excess is the library's own.** Of D's 1.7–2.0 M above NT per event, about 0.5 M is the
second gesture (B2 and B23 against B1), at most 0.1–0.2 M the tracking clock (B3 against B1; nothing on top of the second
gesture), and 1.2–1.4 M what D does beyond its bare structure (D against B23; that includes its indicator and its
refresher, which B23 does not have). The one sampled pair says what kind of
work that is: 95 % of the samples of D's drag frames have no library function on their stack. They are SwiftUI's update
and AttributeGraph (F12 again). The cost is how much of the graph the library's writes make SwiftUI update, which is
Stage 2's premise.

**R4. A held finger is already at native** (0.57 against 0.60–0.62 M). The clock's tick alone is 0.11 M per frame
(B3 against B1). F11's 0.8 ms per held frame (an older Debug build) had no native row beside it: native's held
frame costs four times its frame at rest too.

*R5 and R6 carry the late cut of the start and lift rows: R13 and R14 (§2.7) replace them. R7's native spring-back row
was the header page: R17 replaces it. R10 is replaced by R19. R1, R2 and R4 are confirmed in milliseconds by R11, R18
and R16.*

**R5. The lift frame costs 9–10x native at every lift** (9.8 M against 1.0 M; the bare structure 1.7 M). It is the same
on the second and the third lift, so it is not first use. After a fling the lift frame is 21 M against 2.5 M. At the
rate of the same runs' first drag frames (1.3 ms for 4.4 M) that is about 3 ms at the end of every drag and 6 ms at the
start of every deceleration (inferred). F5's 18–20 ms on 17.5 may be the same work on a slower path; that lane has not
run.

**R6. The start frame costs 4–5x native from the second drag on** (9.5 M against 2.0–2.3 M; the bare structure 3.3 M).
On the first drag native's own first use hides it (9.6 against 5.0). D's start frame has no first-use share of its own:
it is the same on all three drags.

**R7. Clock frames: the excess is the per-frame work again, not the two passes.** A deceleration frame costs D 4.0 M
against 1.57 M, the band's spring-back 2.7–3.1 M against 0.78 M. The bare stepped clock (B4, 1.61 M) is already at
native's deceleration frame; D is 2.5 times its own bare structure. Drawing the motion in one pass (B5) saves 0.09 M of
the 1.61, 6 %. The SwiftUI-animated effect (B6) halves it: 0.84 M, with 142 of 147 effect evaluations off the main thread
(`floor.effect.off`). That is the level of native's spring-back frame, though the two are not like for like yet: native's
spring-back row here is the 2-row page with a header and B4 to B6 move 30 rows. The like-for-like band row (`snh`, in
the `phases` suite) has not run.

**R8. A flush performed on the run loop is drawn one frame late on 27.0 (Stage 1's open point, measured).** The probe
page's marks per display frame: `BEEZPAG` in 58 of 62 frames, in four of five runs. In order: the gesture writes, SwiftUI
updates (leaf body, effects, the marker's effect), and only then the performed block runs; no second pass follows, so the
marker shows the block's write in the next frame's update. The fifth run, the busiest launch, has the same order split
across frame boundaries (`BEEPAG`, then `ZG`). In one frame of about 310 the block ran before the update. The reason is
in the stacks of the sampled run: the touch's dispatch and SwiftUI's render are inside one run-loop callout on this OS
(`_UIUpdateSequenceRunNext` holds 96 % of D's drag samples), so a block performed from the gesture cannot run between
them.

**R9. Touch cadence.** One touch event per display frame in 88–100 % of the first frames of a pull, none in the rest. No
frame with two, apart from 1 % on one page under this load. Decision 3's case has not occurred.

**R10. Debug against Release (one run).** D's Debug build retires 0.3–0.5 M more per event (about 8–10 %) and 133 M in
the first lift frame of a launch; the native page is the same in both. Release carries the verdict (decision 2).

**What the readings do to the plan** is in §1 ("After the first readings") and at each stage of §5.

### 2.7 The millisecond verdict on 27.0 preferred (2026-12-27, a calm Mac), and two corrections to §2.6

**What ran.** Suite `phases` on a private iOS 27.0 simulator (iPhone 18 Pro, preferred path): two batches, each on a
fresh device, 20 cells and 9 reps (a batch's first rep is warm-up and is dropped), so 320 kept runs and 16 pairs per
comparison. The Mac was calm: no other session's simulator was booted when the run started, the host's idle share had a
median of 61 % and 63 % in the two batches, and no kept run saw a load above 24. At 01:13 another session booted a
simulator, which takes the Mac to 0 % idle for two minutes (§5.0.1). The lane waited 176 s and retook one run; the run in
flight when the boot began read 0 % idle and is void by `COST_IDLEMIN=20` (every other run's lowest 2 s sample is 29 to
66 %), which leaves 15 pairs where `rel-D-nh` is a side. Dropping it moves no median by more than 0.05 ms. Release
build unless said. Rows: `scripts/cost/reference/s0-phases-27p-2026-12-27-rows.tsv.gz`; README, "The calm run",
recomputes every number below.

**Correction 1: start and lift were cut one frame late (kit, 4f9172e).** The meter stamps a frame's row with the display
link's timestamp, which on the simulator is one frame older than the tick that closes the row, and a touch mark with the
clock at `sendEvent`. So the row that counts an event marked at M has t = M − 17 to 18 ms: that frame **handles** the
event, and the next one (t = M − 1 ms) **renders** it. `start` and `lift` began at the last row before their mark and left
the handling frame out, on both pages. That frame is the native page's dearest of a first drag (UIKit's pan begins in
it: 18 M instructions, 5.5–6.4 ms) and it is half of the ZTron page's lift. Both phases now begin 26 ms before the mark.
Every other phase keeps clear of the marks, and its lines are unchanged byte for byte on the saved rows. §2.6's start and
lift rows, R5 and R6 carry the old cut and are replaced by R13 and R14. §2.2's start and lift rows (item 108's saved
runs; F4, F5) carry it too and cannot be re-cut from what was saved: the calm 17.5 run replaces them.

**Correction 2: a touch-down row.** The table had no row for the frame that receives the touch. It has one now (`down`:
the dearest frame around the touch-down), and it holds the largest gap of the table (R12).

D against NT, 30 rows, no header (`nh`), 15 pairs. Busy ms per frame, then main-thread instructions per frame in
millions, each as D / NT (ratio); g1, g2, g3 = the three drags of a launch (pull, back, pull; 310 pt at 300 pt/s, each
held 0.6 s before the lift). Pass = §4's rule as the kit codes it, ms then instructions, per drag:

| Phase | g1, ms | g2, ms | g3, ms | Instructions, M: g1; g2; g3 | Pass (ms/ins) |
|---|---|---|---|---|---|
| down (the touch arrives) | 19.38 / 2.85 (6.81x) | 1.68 / 1.10 (1.52x) | 1.60 / 1.01 (1.59x) | 103.91 / 24.74 (4.20x); 11.49 / 7.38 (1.56x); 11.34 / 7.09 (1.60x) | F/F F/F F/F |
| start (the 10 pt slop) | 1.83 / 6.36 (0.29x) | 1.91 / 1.44 (1.33x) | 1.86 / 1.27 (1.47x) | 9.84 / 17.89 (0.55x); 9.33 / 4.38 (2.13x); 9.30 / 4.24 (2.20x) | P/P F/F F/F |
| early (frames 2–5) | 0.74 / 0.80 (0.93x) | 2.15 / 1.81 (1.19x) | 1.66 / 1.72 (0.97x) | 4.29 / 2.16 (1.99x); 4.26 / 2.50 (1.70x); 4.24 / 2.16 (1.97x) | P/F F/F F/F |
| late (second half of the drag) | 3.80 / 2.75 (1.38x) | 3.78 / 2.84 (1.33x) | 3.88 / 3.03 (1.28x) | 4.20 / 2.50 (1.68x); 4.21 / 2.33 (1.81x); 4.29 / 2.50 (1.71x) | F/F F/F F/F |
| late, 95th percentile | 4.29 / 3.69 (1.16x) | 4.25 / 3.46 (1.23x) | 4.43 / 3.70 (1.20x) | 4.46 / 2.61 (1.71x); 4.44 / 2.56 (1.74x); 4.44 / 2.58 (1.72x) | F/F F/F F/F |
| hold (finger down, still) | 1.16 / 1.01 (1.14x) | 1.13 / 1.10 (1.03x) | 1.08 / 1.09 (0.99x) | 0.57 / 0.59 (0.96x); 0.57 / 0.61 (0.93x); 0.57 / 0.59 (0.96x) | F/P F/P P/P |
| lift | 6.44 / 3.04 (2.12x) | 5.75 / 2.63 (2.19x) | 5.84 / 2.48 (2.36x) | 9.84 / 2.78 (3.54x); 9.74 / 2.37 (4.12x); 9.73 / 2.37 (4.12x) | F/F F/F F/F |
| after the lift (at rest) | 0.19 / 0.19 (1.00x) | 0.19 / 0.19 (1.03x) | 0.17 / 0.19 (0.94x) | 0.14 / 0.14 in every drag | F/F F/F F/F |
| idle (before the next touch) | 0.19 / 0.18 (1.06x) | 0.19 / 0.19 (1.01x) | 0.17 / 0.18 (0.94x) | 0.14 / 0.14 in every drag | F/P F/F P/F |

The same with the collapsing header (`long`), 16 pairs:

| Phase | g1, ms | g2, ms | g3, ms | Instructions, M: g1; g2; g3 | Pass (ms/ins) |
|---|---|---|---|---|---|
| down | 20.26 / 2.72 (7.44x) | 1.70 / 1.08 (1.57x) | 1.62 / 1.01 (1.60x) | 104.28 / 24.80 (4.21x); 11.72 / 7.44 (1.58x); 11.57 / 7.15 (1.62x) | F/F F/F F/F |
| start | 2.89 / 5.66 (0.51x) | 2.29 / 1.32 (1.73x) | 2.57 / 1.20 (2.13x) | 12.61 / 17.90 (0.70x); 10.49 / 4.38 (2.39x); 12.23 / 4.24 (2.88x) | P/P F/F F/F |
| early | 1.16 / 0.87 (1.32x) | 2.03 / 1.64 (1.24x) | 2.25 / 1.60 (1.41x) | 5.95 / 2.16 (2.76x); 5.02 / 2.50 (2.01x); 5.96 / 2.16 (2.77x) | F/F F/F F/F |
| late | 3.87 / 2.91 (1.33x) | 3.90 / 2.75 (1.42x) | 4.07 / 2.75 (1.48x) | 4.91 / 2.52 (1.95x); 6.18 / 2.33 (2.65x); 5.04 / 2.51 (2.01x) | F/F F/F F/F |
| late, 95th percentile | 5.06 / 3.52 (1.44x) | 5.38 / 3.33 (1.61x) | 5.22 / 3.50 (1.49x) | 6.43 / 2.60 (2.47x); 6.77 / 2.56 (2.65x); 6.48 / 2.58 (2.51x) | F/F F/F F/F |
| hold | 1.10 / 1.05 (1.05x) | 1.12 / 1.10 (1.02x) | 1.07 / 1.00 (1.07x) | 0.57 / 0.60 (0.96x); 0.57 / 0.61 (0.94x); 0.57 / 0.59 (0.96x) | F/P F/P F/P |
| lift | 7.50 / 3.23 (2.32x) | 6.76 / 2.75 (2.46x) | 6.87 / 2.37 (2.90x) | 10.68 / 2.79 (3.83x); 10.59 / 2.37 (4.47x); 10.58 / 2.36 (4.48x) | F/F F/F F/F |
| after the lift (at rest) | 0.17 / 0.20 (0.89x) | 0.17 / 0.19 (0.92x) | 0.19 / 0.18 (1.04x) | 0.14 / 0.14 in every drag | P/F P/F F/F |
| idle | 0.18 / 0.19 (0.96x) | 0.15 / 0.18 (0.84x) | 0.16 / 0.19 (0.83x) | 0.14 / 0.14 in every drag | F/F F/P F/P |

The band (2 rows; two pulls, g1 / g2) and the fling (60 rows, 310 pt at 1000 pt/s, lifted without a hold), 16 pairs
each, ms D / NT (ratio), then the instruction ratio:

| Row | No header | With the header |
|---|---|---|
| Band pull, late | 3.18 / 2.74 (1.16x), 3.36 / 2.64 (1.27x); ins 1.53x | 4.13 / 2.71 (1.52x), 4.25 / 2.61 (1.63x); ins 2.7x |
| Band, lift | 4.02 / 3.39 (1.19x), 4.13 / 2.42 (1.70x); ins 1.55–1.69x | 5.26 / 3.23 (1.63x), 4.41 / 2.28 (1.93x); ins 1.61–1.75x |
| Band, spring-back (`after`) | 1.59 / 1.46 (1.09x), 1.86 / 1.63 (1.14x); ins 1.06 / 0.77 M (1.38x) | 3.54 / 1.49 (2.38x), 3.56 / 1.48 (2.41x); ins 2.74–3.00 / 0.77 M (3.5–3.9x) |
| Fling, early | 0.88 / 0.76 (1.16x); ins 2.06x | 1.24 / 0.87 (1.44x); ins 2.70x |
| Fling, deceleration, median frame | 2.96 / 2.17 (1.37x); ins 3.87 / 1.56 M (2.47x) | 3.79 / 2.18 (1.74x); ins 4.58 / 1.56 M (2.93x) |
| Fling, deceleration, 95th percentile | 3.80 / 2.82 (1.35x); ins 2.02x | 4.20 / 2.91 (1.44x); ins 2.37x |
| Fling, lift (see R13) | 12.40 / 11.65 (1.06x); ins 91.5 / 74.7 M | 12.52 / 11.61 (1.08x); ins 93.5 / 74.7 M |

**The verdict.** By §4's rule the ZTron page fails every row in which something moves or a touch begins or ends, in
both units, on every drag, with one exception: the start of the first drag of a launch, where the native page's own
first use is dearer. Held, at rest and idle the two pages are equal (R16).

**R11. In milliseconds the excess is smaller than in instructions, and F3's rise is why: outside a fraction of a
second after a burst an instruction costs the main thread four to five times the cycles, on both pages (R1 confirmed
on a calm Mac; the cause was not read here and is since: the efficiency core, §2.9, R26).** A finger frame in the
second half of a drag costs D
3.8–3.9 ms against 2.75–3.03 ms without a header (1.28–1.38x) and 3.9–4.1 against 2.75–2.9 with one (1.33–1.48x); in
instructions 1.7–1.8x and 1.95–2.65x. Against the native page of the same viewport (NTs) it is 1.40–1.65x and
2.1–2.2x. Frame by frame through the first pull, D retires 4.1–4.4 M instructions in every frame and NT 2.1–2.6 M, from
the first to the last, and busy time is the thread's own CPU time in every frame (ratio 0.93–1.00: it never waits).
What rises is cycles: D's first eight frames take 1.8–2.9 M (0.7–1.1 ms) and from the twelfth on 8.8–9.5 M
(3.6–3.9 ms); NT's first four take 1.2–1.9 M (0.7–0.9 ms) and from the sixth on 5.7–8.5 M (2.2–3.6 ms). So the rise is
not more work, and it is not §2.6's loaded host.

What the counters show of it (measured):

- **The dear state is the default one.** Cycles per instruction are 1.4–2.9 on D and 2.1–3.3 on native in late finger
  frames, in a deceleration and in the band's spring-back, and 2.4–3.8 on both under a held finger (1.0–1.1 ms for
  0.57 M instructions) and at rest. They are 0.4–1.0 only from a touch-down or a heavy frame until 0.1–0.3 s later.
- **It follows the time since a burst, not the work.** After D's 104 M first touch the cheap state lasts until frame 9
  to 12 of the pull; after native's 25 M touch and 18 M start, until frame 5 to 6. On the second drag (touch-downs of
  11 M and 7 M) both pages change at frame 3 to 5. F8's heavy frame gives both pages a few cheap frames again.
- **The clock moves with it.** Cycles per CPU millisecond are 3.8 GHz in D's first-touch frame, decline smoothly to
  1.5–1.8 GHz over the cheap frames, and step up to 2.0–2.7 GHz in the frames in which the cycles per instruction
  jump.

The cause is not read: the meter does not log which core a frame ran on. This Mac is an M3 with four performance cores
(4.05 GHz at most) and four efficiency cores (2.75 GHz at most). Two readings fit the counters. Either the host's
performance controller keeps the thread on a performance core after a burst and lets it go to an efficiency core
afterwards, whose clock tops out where the dear state's does; or the thread finds its caches cold at every wake-up once
the burst is some frames back (its core in a deep idle state between frames, or its cluster's cache used by the
simulator's other processes). Logging the core of each frame settles it (`pthread_cpu_number_np`, a public call, in
the scratch meter: kit work for after the runs in progress). **Read on 2026-12-27 (§2.9, R26): the first.** The kernel
already kept the thread's counters per kind of core, so the meter needed no new call.

Four consequences. (1) On this Mac busy milliseconds are the host's power management as much as the page's work. In
the cheap state the page that works more gets the faster clock and the better rate (first pull, early frames: D 0.74 ms
for 4.3 M instructions, NT 0.80 ms for 2.2 M). In the dear state D's late frames take 8.5–10.1 M cycles against
native's 5.7–6.5 M (1.36–1.67x) for 1.7–2.65 times the instructions: a frame's cycles do not scale with its
instructions (over 28 late rows of the Release cells they fit 2.9 M + 1.3 per instruction, residual 0.8 M), and D's
clock is the higher one (2.2–2.5 GHz against 1.9–2.3). That is how 1.7 times the work becomes 1.3–1.4 times the time.
(2) A ratio in milliseconds depends on where in a motion the frame sits: `early` reads 0.93–1.41x and a 0.3 s fling's
`late` 0.48–0.71x while the instructions say 1.9–2.8x. `late`, `hold` and the deceleration have both pages in the same
state and are the rows to read in milliseconds. (3) What a millisecond row can gain is the page's share: D's 1.7–1.9 M
extra instructions per finger frame are 0.85–1.05 ms here. The kit's pair lines do not carry cycles yet. (4) None of
this is known to transfer to a device, where iOS schedules a touched app's main thread itself (§9, decision 6).
Instructions are the one unit here that neither the load nor the host's power management moves.

**R12. The first touch of a launch costs D one or two dropped frames (new row).** The frame that receives the first
touch-down costs 17–20 ms and 100–108 M main-thread instructions on every ZTron cell, against 2.5–3.0 ms and 21–29 M
on the native page (6–7x; 3.7–4.8x). Every ZTron run has a frame interval of 34–43 ms there and a few have two (17–22
long intervals in 16 runs of each cell); native has none. The finger has not moved yet, so nothing on screen jumps: what
is late is whatever the press should show. The whole process retires 294 M instructions in that frame (native 29 M), so
two thirds of it is on other threads, and 116 M in the first drag's start frame (native 19 M). The later touch-downs of
a launch cost 1.6–1.7 ms against 1.0–1.1 (1.5–1.6x; 11.3–11.7 M against 7.1–7.4 M), and 2.6 ms and 23 M under the
demo's chrome. Most of the first touch is not the library's own: re-cut, the loaded floor run of 2026-12-23 (two pairs,
instructions only) has the bare page with one SwiftUI gesture at 65 M, the bare two-gesture structure at 99 M, the
library at 105 M and native at 25 M. Whether it is paid once per process or once per page is not known (a run is one
launch and one page). The calm floor run and the attribution run are the next readings.

**R13. The lift, corrected: two heavy frames, 2.1–2.9x native in milliseconds (replaces R5).** With its handling frame
counted, native's lift costs 2.4–3.2 ms and 2.4–2.8 M instructions, not 1.0 M. D's dearest lift frame costs 5.7–7.5 ms
and 9.7–10.7 M: 2.1–2.4x without a header and 2.3–2.9x with one (3.5–4.5x in instructions). D's lift is two heavy frames
in a row: the one that handles the touch's end (medians over 48 lifts: 6.0 ms and 5.4 M without a header, 6.9 ms and
6.1 M with one) and the one that renders it (4.9 ms and 9.8 M; 5.9 ms and 10.6 M). Native's are 2.7–2.8 ms and 2.4 M,
then 1.2–1.3 ms and 1.0 M. Over the two frames that is 10.9–12.8 ms against 3.9–4.1 ms (2.8–3.1x) and 15.2–16.7 M
against 3.4 M (4.5–5.0x). On the header page one lift in four also loses a frame (12 intervals of 33 ms in 48 lifts; 1
in 48 without a header; native none). It is every lift, not first use.
A fling's lift is two frames as well: 7.9 ms and 11.8 M against 4.6 ms and 5.0 M in the frame that handles it, and
then F8's frame. F8's frame is now placed: 73–76 M instructions and 12–14 ms, once per launch, 283–299 ms after the
first slop (0.40 s after the first touch-down), on every page, native ones included, and in no second or third drag. A
0.31 s fling's lift is rendered in exactly that frame (12.4 ms and 91.5 M against 10.7 ms and 74.7 M), so the kit's row,
the dearest frame, reads 1.06–1.08x. D's excess over the two frames is 5 ms and 24 M. A second fling in the same launch
would be free of F8's frame; the kit has none yet.

**R14. The start, corrected (replaces R6).** On the first drag of a launch native's start is the dearer one: the frame
in which UIKit's pan begins costs 5.5–6.4 ms and 17.9 M, D's dearest start frame 1.8–2.9 ms and 9.8–12.6 M, and the
row passes (0.29–0.51x). From the second drag on D costs 1.9 ms against 1.3–1.4 without a header (1.33–1.47x) and
2.3–2.6 against 1.2–1.3 with one (1.7–2.1x); in instructions 9.3–12.2 M against 4.2–4.4 M (2.1–2.9x). First touch and
first start together: D 21–23 ms over two frames, native 8–9 ms.

**R15. Where D's dropped frames sit (answers F10).** Frame intervals above 25 ms from a touch-down to 1 s after its
lift, per cell of 16 runs: D 19–32, NT 0–2. On D, 17–22 of them are the first touch-down of the launch (R12) and the
rest are lifts (the header page 5, 3 and 4 at its three lifts; a fling 2; no header 1), plus one moving frame in one
cell. Nothing between the slop and the lift otherwise. NT's are the frame after F8's, in one or two runs of 16. Debug
adds its first lift (R19) and more lifts on the header page (8–9 of 16 at the second and third).

**R16. Held, at rest and idle the pages are equal (R4 confirmed in milliseconds).** A held finger: 1.07–1.16 ms against
1.00–1.10 (0.99–1.14x, the sign test failing in no row: p 0.15–1.0) and 0.57 M against 0.59–0.61 M: D retires less.
After the lift and before the next touch: 0.15–0.20 ms and 0.14 M on both. The kit's rule fails several of these rows
on a median 0.01–0.15 ms above native's that the sign test does not support; that is the rule's strictness, not a
finding (§9, decision 8).

**R17. Clock frames, like for like (replaces R7's native rows).** The band's spring-back without a header costs
1.6–1.9 ms against 1.5–1.6 (1.09–1.14x; 1.06 M against 0.77 M, 1.38x). With the header it is 3.5 ms against 1.5 (2.4x;
2.7–3.0 M): R7's 3.5–4.0x was the header page, and the header's layout in every frame is the larger part of it. A
deceleration frame costs 2.96 ms against 2.17 without a header (1.37x; 3.87 M against 1.56 M) and 3.79 against 2.18
with one (1.74x; 4.58 M).

**R18. What the asymmetries cost.** The refresher costs nothing: D against the same page without it is 0.98–1.05x in
both units in every moving row. The demo's chrome adds 5–7 % to a finger frame, 4–5 % to the lift, and doubles a later
touch-down (23 M against 11.5 M). The native page kept inside the safe area costs 0.85–0.95x the full-screen one in
milliseconds and 0.79–0.85x in instructions while a finger moves; its touch-down, start and lift are the same.

**R19. Debug against Release (16 pairs; replaces R10).** D's Debug build costs 4.0–4.2 ms per finger frame against
3.8–3.9 (4.7–4.8 M against 4.2–4.3 M, +11 %); the native page is the same in both builds. Debug only: the first lift
of a launch costs 46–49 ms and 132 M (a hitch of three frames in every run), and the first start 18–22 M instead of
9.8–12.6 M. Release has neither, so both are Debug's first use and not what ships.

**What the calm run does to the plan** is in §1 ("After the calm run") and at Stage 4 (§5.4).

### 2.8 The floor on a calm Mac (2026-12-27): what the smallest pure-SwiftUI scroller costs

**What ran.** Suite `floor` on a private iOS 27.0 simulator (preferred path), one batch, 13 cells and 11 reps, so 10 pairs
per comparison (9 where B23 is a side: one of its runs is void by the host's idle share, 18 %, and the kit marks those
rows SHORT). The host's idle share had a median of 62 %, no kept run saw a load above 6.1. Release builds. The pages are
appendix B's: all in the kit's overlay, the same 30 rows as `nh`, no library code. Rows:
`scripts/cost/reference/s0-floor-27p-2026-12-27-rows.tsv.gz`.

Per frame, the range over the three drags of a launch, as busy ms / M instructions:

| Page | Finger frame, late | Held finger | Lift | Touch-down, 2nd and 3rd | Start, 2nd and 3rd |
|---|---|---|---|---|---|
| NT, native full screen (B0) | 2.40–3.09 / 2.32–2.50 | 0.95–1.05 / 0.59–0.61 | 2.38–2.99 / 2.35–2.78 | 1.03–1.08 / 7.1–7.4 | 1.25–1.26 / 4.2–4.4 |
| NTs, native in the pages' own viewport | 2.59–2.61 / 1.98 | 0.79–0.94 / 0.59–0.60 | 2.44–2.99 / 2.35–2.77 | 1.02–1.08 / 7.0–7.3 | 1.67–1.91 / 4.2–4.4 |
| B1, one gesture, one effect | 2.66–2.74 / 2.58–2.60 | 0.45–0.50 / 0.42 | 1.96–2.45 / 2.13–2.34 | 1.07–1.13 / 6.0–6.2 | 1.37–2.05 / 2.6 |
| B2, B1 and a second gesture | 1.89–3.07 / 2.87–3.08 | 0.48–0.49 / 0.43 | 2.34–2.70 / 2.65–2.75 | 1.27–1.35 / 7.6–7.8 | 1.70–2.31 / 2.9–3.2 |
| B3, B1 and the clock | 2.88–2.96 / 2.69–2.71 | 0.47–0.82 / 0.53 | 1.58–2.92 / 2.26–2.46 | 1.07–1.13 / 6.0–6.2 | 1.40–2.14 / 3.3–3.4 |
| B23, the library's structure, bare | 3.10–3.31 / 3.00–3.07 | 0.80–0.84 / 0.54 | 2.25–3.32 / 2.68–2.98 | 1.26–1.34 / 7.6–7.8 | 2.09–2.46 / 3.25–3.27 |
| D, the library | 3.25–3.96 / 4.17–4.22 | 0.88–0.92 / 0.57 | 5.05–5.68 / 9.73–9.82 | 1.66–1.69 / 11.4–11.5 | 2.00–2.01 / 9.4–9.6 |

The first touch and the first start of a launch, and the frame intervals above 25 ms at the first touch in 10 runs:

| Page | First touch-down | First start | Both frames | Lost frames at the first touch |
|---|---|---|---|---|
| NT | 2.81 / 24.6 | 7.41 / 17.7 | 10.2 / 42 | 0 |
| B1 | 13.98 / 65.0 | 3.24 / 10.8 | 17.2 / 76 | 1 |
| B2 | 15.55 / 76.2 | 2.34 / 7.0 | 17.9 / 83 | 8 |
| B3 | 14.34 / 65.1 | 5.66 / 24.4 | 20.0 / 90 | 3 |
| B23 | 19.81 / 98.4 | 2.27 / 7.1 | 22.1 / 105 | 12 |
| D | 20.57 / 103.8 | 1.92 / 9.8 | 22.5 / 114 | 17 |

Clock frames, ms / M instructions per frame (the 95th percentile in brackets):

| Frame | Cost | Against B4 |
|---|---|---|
| Native deceleration (`rel-NT-nh60`) | 1.93 / 1.56 (2.48 / 1.94) | |
| The library's deceleration (`rel-D-nh60`) | 2.90 / 3.87 (3.26 / 3.93) | 1.75x / 2.40x |
| B4, a spring stepped by the clock's action | 1.66 / 1.61 (1.89 / 1.67) | |
| B5, the same spring sampled in the clock's closure (variant C) | 1.44 / 1.51 (1.62 / 1.57) | 0.87x / 0.94x |
| B6, sampled by a SwiftUI-animated effect (variant A) | 0.62 / 0.83 (0.72 / 0.85) | 0.38x / 0.51x |

**R20. The floor of a finger frame is at native in milliseconds and above it in instructions.** The bare page with one
gesture costs 2.66–2.74 ms against the native page's 2.40–3.09 (1.11x, 0.99x and 0.89x on the three drags) and 2.59–2.61
in its own viewport (1.02–1.05x); no sign test fails (p 0.17–0.99). In instructions it is 2.58–2.60 M against 2.32–2.50 M
(1.04–1.12x) and 1.98 M (1.30–1.31x), 10 runs of 10 each time. So by §4's rule, which asks for both units, no pure-SwiftUI
scroller passes the finger rows: the smallest one fails them in instructions by 4–12 %, and by 30 % like for like. In
milliseconds the floor is native's. This is §5.6's gate, measured: finger frames can come to native's milliseconds
within the noise of this instrument, and to about 1.05–1.3x its instructions, and no further without UIKit.

**R21. The library's structure, bare, costs a finger frame 0.4–0.5 M and 0.4–0.6 ms over that floor (R3 confirmed).**
B23 against B1: 1.16–1.18x in instructions, 1.13–1.21x in milliseconds. The second gesture is 0.3–0.5 M of it (B2
against B1: 1.10–1.18x; in milliseconds 0.69–1.12x, inside the noise) and the clock 0.1 M (B3 against B1: 1.04x; in
milliseconds 1.06–1.11x). The clock shows where the instructions do not: a held frame costs 0.80–0.84 ms on the bare
structure and 0.45–0.50 on the one-gesture page (0.54 M against 0.42 M). The second gesture is not it (B2: 0.48–0.49),
and on B3 two drags of three read 0.80–0.82 and one 0.47. That is Stage 1's bound: 0.15–0.35 ms a frame at most.
Against native the bare structure is at 1.20–1.32x in instructions and 1.00–1.18x in milliseconds (1.52–1.55x and
1.17–1.29x like for like).

**R22. What the library adds to its bare structure** (D against B23, 9 pairs):

| Row | Instructions | Milliseconds |
|---|---|---|
| Finger frame, late | +1.1–1.2 M (1.36–1.39x) | 0.99–1.21x; 95th percentile 1.23–1.26x |
| Held finger | +0.03 M (1.06–1.07x) | +0.08–0.10 ms (1.10–1.13x) |
| Touch-down, 2nd and 3rd | +3.6–3.7 M (1.47–1.49x) | +0.35–0.42 ms (1.25–1.33x) |
| Start, 2nd and 3rd | +6.0–6.3 M (2.84–2.92x) | 0.81–0.96x |
| Lift | +6.8–7.1 M (3.3–3.6x) | +2.0–3.0 ms (1.7–2.3x) |
| First touch-down | +5.5 M (1.06x) | +0.6 ms (1.03x; 5 runs of 9) |

The lift is the library's own from end to end: the bare structure's lift is at native (0.88–1.21x in milliseconds,
1.07–1.18x in instructions) and the one-gesture page's is below it (0.79–0.82x). The start is the library's own in
instructions; its milliseconds say nothing here (a start is one frame near a change of the host's state, R11: the bare
structure's start reads 1.6–1.95x native in milliseconds with 0.75–0.78x native's instructions).

**R23. The first touch is the bare structure's, not the library's (answers R12).** A page with one SwiftUI gesture pays
65 M and 14.0 ms in the frame of its first touch, against UIKit's 24.6 M and 2.8 ms; a second gesture adds 11 M and
1.6 ms; the tracking clock's first start, which the structure makes at the touch, adds 22 M and 4.3 ms (B23 against B2;
on B3, whose clock starts with the drag, the same cost sits in the first start: +13.6 M, +2.4 ms). The library adds
5.5 M to that. Over the first touch and the first start together native costs 10.2 ms and 42 M, the one-gesture page
17.2 ms and 76 M, the bare structure 22.1 ms and 105 M, the library 22.5 ms and 114 M. A frame is lost at the first
touch in 1 run of 10 with one gesture (its 14–15 ms sit at the edge of a 60 Hz frame; at 120 Hz it would not fit), in 8
with two, in every run with the clock, and the library loses two in most runs. So two parts of it can go without
leaving SwiftUI: the clock's first start (Stage 1 stops starting it at a touch, and it can be warmed at appear) and the
library's own 5.5 M. The gesture's first use, 65–76 M, is the platform's; the attribution run says what it is and
whether anything public warms it.

**R24. Clock frames: the floor is not the obstacle. (Corrected by R68, §2.15: the floor page had 30 rows and native's
page 60; at equal content the stepped clock costs 1.71x native's instructions and the same milliseconds, and only
the animated effect is below native.)** A bare stepped spring costs 1.66 ms and 1.61 M a frame, native's
deceleration frame 1.93 ms and 1.56 M: the floor is at native in instructions (1.03x) and below it in milliseconds
(0.86x). The library's deceleration frame costs 2.90 ms and 3.87 M, 1.75x and 2.4x its own bare clock, so its excess on
clock frames is its own work (Stage 2's and Stage 3's subject). One pass (variant C, B5) saves 13 % of the bare frame's
milliseconds and 6 % of its instructions. The SwiftUI-animated effect (variant A, B6) costs 0.62 ms and 0.83 M, a third
of native's deceleration frame in milliseconds, with 142 of its 147 evaluations off the main thread.

**R25. The flush probe, again on a calm Mac.** In the 652 marked frames of 10 runs no block performed on the run loop
from the gesture ran before the update that draws the move (`GPBEZ`: 0; `BEEZPAG`, the update and then the block, 414;
the rest are the same order split over two frames). Stage 1's flush on this lane is the synchronous one.

### 2.9 The attribution run, and the kind of core each frame ran on (2026-12-27)

**What ran.** Suite `attr` on a private iOS 27.0 simulator (preferred path): one batch, nine cells, four kept runs each,
Release builds, the kit's stack sampler at 4000 Hz. The host's idle share had a median of 68 % (minimum 23 %); the
samples cover 0.91–0.97 of the meter's busy time. Two things are new in the instrument and both are in the kit:

- **The meter writes each frame's work per kind of core.** The kernel keeps a thread's instruction and cycle counters
  per core type, and the call the meter already made returns them apart (`proc_pidinfo`, `PROC_PIDTHREADCOUNTS`: per
  type instructions, cycles, user and system time). The meter summed them; it now also writes type 0's instructions and
  cycles and the thread's CPU time on each type (`l0i`, `l0c`, `l0t`, `l1t`; read by `scripts/cost/cores.py`). On this
  M3 type 0 is the performance cores (`hw.perflevel0.name`; its clock reads up to 3.7 GHz here) and type 1 the
  efficiency cores (a constant 2.75 GHz, their top speed).
- **The attribution is also read in instructions** (`scripts/cost/attrw.py`): a stack sample is weighted by the
  instructions of the frame it was taken in, and goes to one category of work (the nearest frame to the leaf that names
  one). Time shares compare pages only when they ran on the same kind of core, which R26 shows they do not.

Raw files: `scripts/cost/reference/s0-attr-27p-2026-12-27.tar.gz` (README, "The attribution run").

**R26. F3's rise is the efficiency core (answers R11; measured).** Every page runs its touch-down, its start and the
first frames of a drag wholly on a performance core, at 0.45–0.67 cycles per instruction and a clock of 2.8–3.6 GHz.
From about 0.3 s after the touch the host moves the thread to an efficiency core, frame by frame. There an instruction
costs 2.4–3.0 cycles while the finger moves and 3.3–4.9 on a held or idle frame; on the performance core the clock has
meanwhile fallen to 1.35 GHz. One late finger frame of the native page (2.2–2.4 M instructions) so costs 1.03–1.16 M
cycles and 0.8 ms on a performance core, or 5.6–6.2 M cycles and 2.1–2.3 ms on an efficiency core; the same frame at
the start of the drag took 0.4 ms. A held finger runs on an efficiency core on every page (74–100 % of the frames; D
without a header 43–75 %).

Which core a frame gets follows the page's load, and that is what makes milliseconds unfair here:

| Late finger frame | M instructions | of them on a performance core | M cycles when wholly on a performance core | M cycles when wholly on an efficiency core |
|---|---|---|---|---|
| NT, no header | 2.23–2.39 | 54–61 % | 1.03–1.16 | 5.6–6.2 |
| B1, one gesture | 2.68–2.70 | 39–41 % | 1.08–1.30 | 5.1–6.3 |
| B23, the bare structure | 3.16–3.28 | 52–54 % | 1.27–1.31 | 6.6–7.8 |
| D, no header | 4.28–4.36 | 60–100 % | 1.73–1.85 | 6.5–8.3 (6–12 frames) |
| NT (the `long` pair) | 2.26–2.58 | 37–59 % | 1.15–1.24 | 5.1–6.7 |
| D, header | 5.00–6.14 | 96–100 % | 2.15–2.63 | 6.1–7.3 (2–6 frames) |

The heavier the page, the longer the host keeps it on the fast cores. On the third drag of this run D ran 63 % of its
late frames wholly on a performance core, at 2.43 GHz, and its median frame cost 0.82 ms; native ran 38 % of them
there and its median frame cost 1.72 ms: 0.48 times native's milliseconds for 1.8 times its instructions. Four
consequences:

1. **Milliseconds on this Mac compare the two pages at different kinds of core, in the heavier page's favour.** §2.7's
   1.28–1.48x on finger frames is a lower bound of the gap at equal cores. The sampler moves the placement too (the
   unsampled runs of §2.7 read 2.1–3.2 cycles per instruction in late frames, an efficiency core's figure, on both
   pages), so this run's milliseconds are not §2.7's.
2. **The time unit that compares is the cycles of frames that ran wholly on one kind of core.** On a performance core
   a late finger frame costs the one-gesture page 0.93–1.17x native, the bare structure 1.09–1.27x, D 1.49–1.80x
   without a header and 1.73–2.25x with one; D against its bare structure 1.36–1.42x. Early frames, which are all on a
   performance core, say the same: 0.96–1.06x, 1.13–1.33x, 1.56–1.74x. On an efficiency core the pages lie closer (the
   one-gesture page 0.90–1.01x, the bare structure 1.07–1.38x, D 1.04–1.43x on few frames), because a frame there pays
   a cost of its own that does not grow with the work, R11's "2.9 M and 1.3 per instruction".
3. **Three units, three answers for D's finger frame without a header:** milliseconds as this Mac scheduled them
   1.28–1.38x (§2.7; 0.48–1.17x in this run), performance-core cycles 1.49–1.80x, instructions 1.7–1.9x. The floor
   (R20) reads 0.93–1.17x in performance-core cycles: at native. Decision 10 (§9) proposes the unit.
4. **A held frame at equal cores** (wholly on an efficiency core): native 2.8–3.3 M cycles, D 2.8–2.9 M (0.86–0.99x),
   the bare structure 2.5–2.6 M, the one-gesture page 1.5 M (0.47–0.54x). R16 stands.

A phone has both kinds of core too. Where its scheduler keeps the main thread during a touch is not known here
(decision 6).

**R27. The first touch of a launch is Swift's conformance lookups (answers R12, sharpens R23; measured).**

| Page | First touch, M instructions | of which conformance lookups | without them |
|---|---|---|---|
| NT | 25.9 | 0 | 25.9 |
| B1, one gesture | 66.8 | 50.1 (75 %) | 16.7 |
| B23, the bare structure | 99.9 | 72.5 (73 %) | 27.4 |
| D, no header (with and without the refresher) | 83.8–105.3 | 60.1–74.8 (71–72 %) | 23.7–30.5 |
| D, header | 105.6 | 75.2 (71 %) | 30.4 |

On every page with a SwiftUI gesture, 71–75 % of the first touch is `swift_conformsToProtocol` finding no cached answer
and searching: the Swift runtime caches each (type, protocol) answer per process and the first question pays. The
questions are SwiftUI's own, asked when it builds the gesture's graph at its first event (read in the stacks): a quarter
to a third from `DynamicPropertyCache.fields(of:)` under `Gesture._makeGesture` (is each field of the gesture's value
types a `DynamicProperty`?), about 40 % from casts of events and responders to SwiftUI's internal protocols (the event
binding bridge, the gesture responder). Without the lookups the first touch costs 17–30 M on the SwiftUI pages against
native's 26 M: at native. Native pays the same kind of lookup later and smaller, 11.2 M of the 28 M of its first start
(the one-gesture page 11.0 M there; D under 1 M, having paid at the touch).

What follows:

- It is not the library's code, and it is not paid per frame or per touch: the second and third touch-downs carry
  0.4 M of lookups at most. By the runtime's cache it is once per process (inferred; a second page in one launch is the
  row that says it).
- R23's "second gesture" and "clock's first start" are lookups too: the bare structure's 72.5 M against the
  one-gesture page's 50.1 M. Stage 1 would move the clock's share from the first touch to the first clock motion, not
  remove it.
- The library cannot answer SwiftUI's questions for it. The types are SwiftUI's, most of the protocols are internal,
  and no public call sends a first event before the user does.
- **The comparison is not like for like.** The kit's native page has no SwiftUI gesture in its content. A native
  page whose rows hold a control builds a gesture graph at its first touch as well, **and it pays more than the ZTron
  page does on plain rows: 190–192 M instructions at its first touch-down** (the size sweep's native page, a `Button`
  and a `Toggle` in each of 30 rows, in the three kit-check runs of 2026-12-23 and 24; a loaded Mac, which
  instructions do not feel, and the same runs give the plain pages 26 M and 104 M as here). The ZTron page on the
  same rows spends 240–241 M. What the 190 M are is not sampled: that they are the same lookups is inferred from
  their size and place. The calm size sweep (queued) repeats the figures on ten pairs; a sampled run of that page
  and of a native page with a tap gesture alone (B0g, appendix B) names them. So on a page with controls the first
  touch-down is 1.26x native's, not 3–4x (decision 11).
- **A second figure in the same three runs is not explained:** the first drag's start costs the ZTron page 127–128 M
  on the rows with controls against 23–25 M on the native page with them and 19–27 M on its own plain rows. The
  flip reaches 30 buttons and 30 switches there for the first time (inferred: nothing was sampled, and the program
  has one drag, so whether a second start pays it again is not known). The size sweep carries the number; a sampled
  three-drag run of the pair is added to the pages to run (appendix B). It bears on decision 5.
- Whether a phone pays them at this size is not known. On a device the runtime can answer many lookups from tables
  prepared ahead of launch; whether a simulator process has them was not checked (decision 6).

**R28. F8 is the accessibility runtime's (answers F8; measured).** The 73–76 M frame 0.28–0.30 s after the first slop
of a launch, on every page (§2.7), is one block on the main queue:
`-[AXBinaryMonitor _processLoadedImagesMatchingName:]`, walking the process's loaded images by path (at least 117 of
the 178 samples of the native fling's lift phase; about 70 M instructions on both pages). Accessibility is on because
XCUI drives the app. Rows it lands in carry it on both sides: the fling's lift (native 84.7 M in all, D 116.7 M) and
the first drag's late frames.

**R29. Accessibility work is inside the phase-edge rows, on D far more than on native (measured).** With an
accessibility client attached SwiftUI keeps its accessibility attachments current, and D changes them at every phase
edge (`PropertiesTransform` → `AccessibilityNode.updateAttachment`, for the gesture modifiers and for the content the
flip of R30 touches): 2.8 M of the 16.1 M of a lift (17 %), 2.8 M of the 24.9 M of a start (11 %), 12.8 M of a fling's
lift. Native has 0.35 M and 0.84 M there, the bare structure 0.32 M and 0.14 M. A user without an assistive technology
does not pay this; a VoiceOver or Switch Control user does. XCUI cannot drive the app without it, so §2.7's start and
lift rows include it and the kit reports its share by attribution.

**R30. The lift, attributed (answers R13).** Instructions over the frames of each phase edge, second and third drag:

| All frames of the phase, M instructions | NT | B1 | B23 | D, no header | D, header |
|---|---|---|---|---|---|
| Touch-down (4 frames) | 8.7 | 7.6 | 10.1 | 14.5 | 15.1 |
| Start (5 frames) | 11.8 | 11.2 | 13.0 | 24.9 | 30.0 |
| Lift after a hold (5 frames) | 4.0 | 3.5 | 5.1 | 16.1 | 17.9 |

Where D's excess over its bare structure sits (D without a header minus B23; categories under 0.3 M everywhere left
out):

| Category | Lift, +11.0 M | Start, +11.9 M | Touch-down, +4.4 M | Late finger frame, +0.76 M |
|---|---|---|---|---|
| Accessibility attachments (R29) | +2.5 | +2.7 | +0.15 | 0 |
| Graph updates and transactions not under a category named here | +2.0 | +3.3 | +0.3 | +0.25 |
| Environment fan-out: every Text and shape style re-checking its environment | +1.5 | +0.5 | 0 | −0.04 |
| Observation notifications, with the graph flushes that run inside them | +1.25 | +1.7 | +0.3 | +0.06 |
| SwiftUI's gesture and hit-test machinery | +0.6 | +2.4 | +3.2 | +0.21 |
| UIKit's update and event delivery | +1.0 | −0.9 | 0 | −0.04 |
| Display list and render | +0.6 | 0 | −0.1 | +0.03 |
| Layer commit | +0.4 | +1.1 | +0.1 | +0.03 |
| The library's own code | +0.56 | +0.9 | +0.3 | +0.16 |
| View bodies, lists, layout | +0.3 | +0.7 | +0.1 | +0.19 |

Two mechanisms are read in the lift's stacks, and neither is the library's own code (0.56 M, 3 % of the lift):

1. **A graph update inside a write, whenever one event's writes carry different transactions.** At the lift
   `isDragging` (in `endTracking`'s batch) and `targetOffset` (in `track(offset:zoom:)`) each notify through
   Observation, and SwiftUI's handler flushes what is pending on the spot (`ObservationCenter.invalidate` →
   `GraphHost.asyncTransaction` → `flushTransactions` → the graph's update): 40 of the 45 samples under `willSet`. So
   the lift runs whole update passes inside the gesture's callback, before the frame's own. **When it does is read
   in the stacks and the source.** The library writes its offsets inside `unanimated { }`
   (`withTransaction(\.disablesAnimations, true)`: `writeDragOffset`, `track(offset:zoom:)`) and its flags and phase
   outside it (`beginTracking`, `beginDragging`, `endTracking`: `ZTronScrollState.swift:2304`–`2338`). A write whose
   transaction differs from the pending one's makes SwiftUI flush the pending one first. In a finger frame every write
   is unanimated and none flushes: 1 of 54 samples under an observed setter on D, 0 of 36 on the one-gesture page,
   whose writes are all plain. At a start the plain `isDragging` and phase are followed by the first unanimated
   offset: one update inside `targetOffset`'s setter, 2.7 M instructions (2.9 M with a header). At a lift an
   unanimated offset is followed by the plain flags and those by an unanimated offset again: two updates,
   `isDragging`'s 0.9 M and `targetOffset`'s 0.6 M (1.3 M and 0.6 M with a header). A fling: 3.7 M at its start,
   2.5 M inside `isClockRunning`'s setter at its lift. No other phase has one (deceleration, hold and idle frames
   update once, from the display link). The rule itself (a differing transaction flushes; equal ones merge) is
   inferred from these four cases; floor page BW runs it in isolation.
2. **The flip on the whole content (§3.2, cause D).** Every Text and shape style below it re-checks the environment it
   read (`ResolvedTextFilter`, `ShapeStyleResolver`, `TrackerData.hasDifferentUsedValues`), 1.5 M, and with an
   accessibility client its attachments are rebuilt, 2.5 M. Together 36 % of the lift's excess, and both grow with
   the content.

In this run's time (a lift after a hold ran on an efficiency core at least three times in four on every page) the
five frames take D 9.8 ms, its bare structure 6.9 ms, native 5.4 ms and the one-gesture page 3.5 ms. A fling's lift costs D about 47 M outside R28's block
against native's 12 M: accessibility attachments 12.8 M, graph updates 8.9 M, environment fan-out 6.3 M, and the first
deceleration frames.

**R31. The start and the touch-down, attributed (answers R14).** The start is the lift's two mechanisms again (the flag
writes and the flip: accessibility 2.7 M, observation 1.7 M, graph updates 3.3 M) and 2.4 M more in SwiftUI's gesture
machinery than the bare structure spends recognising the same drag. A later touch-down's excess is that machinery
almost alone: 8.0 M against 4.8 M. **Named since (the same samples, each function with everything it calls, per later
touch-down; D's three no-chrome cells, 24 touch-downs, against the bare structure's 8; the figures overlap):**

| Where | D | B23 |
|---|---|---|
| Delivering the touch-down to SwiftUI's gestures (`EventBindingManager.sendDownstream`) | 5.0 M | 2.4 M |
| of which binding the event to the gesture responders (`GestureResponder.bindEvent`) | 1.65 M | 0.34 M |
| of which building gesture values again (`makeDebuggableGesture`) | 1.19 M | none |
| of that, the magnify gesture's (`MagnifyGesture._makeGesture` under the simultaneous pair) | 0.90 M | none |
| Hit testing: gesture responders / content shapes / the rows' text responders | 1.66 / 1.38 / 0.96 M | 0.66 / 0.49 / none |
| Graph updates in the touch-down's frame (the tracking flags and their readers) | 3.4 M | 1.8 M |

Two things follow. The library attaches its pinch (and builds it at every touch-down) on a page that cannot zoom:
`PinchGestureAttach` is unconditional (`PanGestureAdapter.swift:81`, `PinchGestureAdapter.swift:83`–`106`) and the
session ignores its events when zoom is off (`PinchSession.swift:136`). UIKit's scroll view has no pinch recognizer
at all then (`UIScrollView.h`: "`pinchGestureRecognizer` will return nil when zooming is disabled"). That is 0.9 M
of a touch-down and an unmeasured share of every finger frame's 0.21 M of gesture machinery over the bare structure.
And the content is hit-tested down to every row's text at each touch-down, which the bare page's is not; why is not
read (the bare page's gesture sits on a shape that covers the content).

**R32. Finger frames, attributed.** Instructions per late finger frame, second and third drag (means over every late
frame, so a little below §2.7's medians):

| Category | NT | B1 | B23 | D, no header | D, header |
|---|---|---|---|---|---|
| Gesture machinery (native: UIKit's recognizers) | 0.23 | 0.50 | 0.80 | 1.01 | 0.99 |
| UIKit's scroll view | 0.39 | 0 | 0.01 | 0.01 | 0 |
| Graph updates and transactions | 0.39 | 0.56 | 0.61 | 0.86 | 1.23 |
| Display list and render | 0.07 | 0.27 | 0.31 | 0.34 | 0.46 |
| Layer commit | 0.38 | 0.27 | 0.20 | 0.23 | 0.33 |
| UIKit's update and event delivery | 0.50 | 0.44 | 0.48 | 0.44 | 0.43 |
| View bodies, lists, layout | 0 | 0.03 | 0.05 | 0.24 | 0.49 |
| Environment fan-out | 0.02 | 0.05 | 0.15 | 0.11 | 0.49 |
| Observation notifications | 0.03 | 0.08 | 0.06 | 0.12 | 0.20 |
| The page's own code (the library's; the demo page's) | 0.09 | 0.15 | 0.17 | 0.16; 0.16 | 0.25; 0.19 |
| Other (clock, accessibility, lookups, unsampled) | 0.11 | 0.11 | 0.18 | 0.10 | 0.27 |
| All | 2.21 | 2.46 | 3.02 | 3.78 | 5.33 |

- **The floor (B1 against NT, +0.25 M).** One SwiftUI gesture costs 0.50 M a frame, about what UIKit's recognizers and
  scroll view cost together (0.62 M). The floor's excess is the display list SwiftUI rebuilds for a moved effect
  (0.27 M against 0.07 M) and its graph update (0.56 M against 0.39 M); native commits more (0.38 M against 0.27 M).
- **The second gesture and the clock (B23 against B1, +0.56 M).** 0.30 M of gesture machinery, 0.10 M of environment
  checks, 0.05 M of clock.
- **The library (D against B23, +0.76 M, 20 % of D's frame).** Graph updates +0.25 M, gesture machinery +0.21 M,
  bodies and view lists +0.19 M, its own code +0.16 M, observation +0.06 M. This is the whole of what Stage 2 can
  remove from a finger frame without a header, and it would leave D at its bare structure: 1.37x native in
  instructions, 1.09–1.27x in performance-core cycles.
- **The header (D with one against D without, +1.55 M, 41 %).** Environment fan-out +0.38 M, graph updates +0.37 M,
  bodies and lists +0.25 M, accessibility +0.12 M, display list +0.12 M, commit +0.10 M: the bound of Stage 2's
  header item. An environment value that changes every frame is in it (0.49 M of checks a frame against 0.11 M).
- A view list is diffed in every D frame (`DynamicViewList`, `DynamicContainerInfo`: 2.7 % of a finger frame's
  samples, 5.6 % of a deceleration frame's): conditional content under a per-frame body.

**R33. Clock frames and the held frame, attributed.** A deceleration frame, M instructions: native 1.69 (graph updates
0.62, UIKit's scroll view 0.40, commit 0.27, events 0.14); D 4.00 (graph updates 1.78, display list and render 0.78,
commit 0.42, bodies and lists 0.28, its own code 0.15, observation 0.13, environment 0.09, the clock 0.06). In 10 % of
D's samples the leaf is `AG::Graph::propagate_dirty` (native 5.6 %): marking dependents dirty, the breadth of what one
write invalidates. The rule updates that run in every frame: bodies 4.2 %, the timeline's filter 3.5 %, the
`onChange` dispatcher 3.2 %, view lists and containers 5.6 %, shape styles 2.1 %, animatable attributes 1.9 %. So D's
2.3 M over native in a clock frame is breadth of invalidation and a deeper display list, not arithmetic: Stage 2's
subject, as R24 said. A held frame costs D 0.58 M, of which its own code 0.04 M, the clock 0.03 M and bodies 0.05 M
(native 0.65 M: it commits a layer transaction in every held frame, 0.13 M).

**What the attribution does to the plan** (details at each stage, §5):

- The verdict needs a time unit the host's choice of core does not move (decision 10); the verdict cells run once
  more, unsampled, with the split (`sp27p`).
- Stage 4 has its work list for the lift and the start: one update per event instead of one per change of
  transaction (2.7 M per start, 1.5 M per lift); the flip (decision 5); the touch-down's 3.2 M to be read. A third of
  the edge rows' excess is accessibility and environment work that grows with the content.
- Stage 2's reach on a finger frame is measured: 0.76 M of 3.78 M without a header, 1.55 M more with one.
- The first touch leaves the library's list: a native page with controls in its rows pays 190 M at its first
  touch-down, the ZTron page on the same rows 241 M (decision 11). The ZTron page's 127 M at its first start on
  those rows is new and open.
- Two of the instrument's largest frames were the test driver's (R28, R29).

### 2.10 The millisecond verdict on 17.5 (2026-12-27, a calm Mac)

**What ran.** Suite `phases` on a private iOS 17.5 simulator (iPhone 15 Pro), the cells and the script of §2.7: two
batches, each on a fresh device, 20 cells and 9 reps, so 320 kept runs and 16 pairs per comparison, none void. The Mac
was calm: the host's idle share had a median of 68 % and 69 % in the two batches, its lowest 2 s sample was 22 % and
20 %, and no run saw a load above 5.7. Accessibility was on in every run on both pages (47 to 47, as in the old
runs). Release build unless said. Rows, with the split per core type:
`scripts/cost/reference/s0-phases-175-2026-12-27-rows.tsv.gz` (`phases.py --from` recomputes every number below,
`phtab.py` prints one unit across the phases).

D against NT, 30 rows, no header (`nh`), 16 pairs; the columns of §2.7:

| Phase | g1, ms | g2, ms | g3, ms | Instructions, M: g1; g2; g3 | Pass (ms/ins) |
|---|---|---|---|---|---|
| down (the touch arrives) | 2.91 / 2.16 (1.35x) | 1.21 / 1.01 (1.19x) | 1.10 / 0.95 (1.15x) | 24.34 / 13.48 (1.81x); 6.15 / 5.31 (1.16x); 5.84 / 5.01 (1.17x) | F/F F/F F/F |
| start (the 10 pt slop) | 5.28 / 1.60 (3.30x) | 3.85 / 1.06 (3.65x) | 3.76 / 1.01 (3.71x) | 28.26 / 5.07 (5.57x); 17.61 / 3.36 (5.25x); 17.35 / 3.31 (5.24x) | F/F F/F F/F |
| early (frames 2–5) | 1.14 / 0.73 (1.55x) | 1.45 / 0.73 (1.98x) | 1.43 / 0.73 (1.95x) | 5.97 / 2.33 (2.57x); 6.02 / 2.32 (2.59x); 5.96 / 2.32 (2.57x) | F/F F/F F/F |
| late (second half of the drag) | 4.10 / 1.94 (2.11x) | 4.22 / 2.13 (1.98x) | 4.33 / 2.28 (1.90x) | 5.99 / 2.27 (2.63x); 6.03 / 2.27 (2.65x); 5.99 / 2.27 (2.64x) | F/F F/F F/F |
| late, 95th percentile | 4.73 / 2.46 (1.92x) | 4.83 / 2.46 (1.96x) | 6.33 / 2.51 (2.53x) | 6.06 / 2.33 (2.60x); 6.08 / 2.32 (2.62x); 8.22 / 2.30 (3.57x) | F/F F/F F/F |
| hold (finger down, still) | 0.86 / 0.76 (1.12x) | 0.86 / 0.75 (1.14x) | 0.85 / 0.76 (1.12x) | 0.57 / 0.57 (1.00x); 0.56 / 0.56 (1.00x); 0.57 / 0.56 (1.00x) | F/P F/F F/F |
| lift | 13.28 / 2.97 (4.47x) | 5.78 / 2.55 (2.27x) | 6.07 / 2.34 (2.60x) | 34.42 / 2.82 (12.19x); 8.18 / 2.51 (3.26x); 8.17 / 2.52 (3.24x) | F/F F/F F/F |
| after the lift | 0.09 / 0.09 (1.01x) | 0.08 / 0.08 (1.03x) | 0.08 / 0.08 (1.02x) | 0.06 / 0.06 (1.02x); 0.06 / 0.06 (1.02x); 0.06 / 0.06 (1.00x) | F/F F/F F/F |
| idle (before the next touch) | 0.08 / 0.08 (1.02x) | 0.08 / 0.08 (1.04x) | 0.08 / 0.09 (0.91x) | 0.06 / 0.06 (1.00x); 0.06 / 0.06 (1.02x); 0.06 / 0.06 (1.02x) | F/F F/F P/F |

The same with the collapsing header (`long`), 16 pairs:

| Phase | g1, ms | g2, ms | g3, ms | Instructions, M: g1; g2; g3 | Pass (ms/ins) |
|---|---|---|---|---|---|
| down (the touch arrives) | 2.89 / 2.18 (1.32x) | 1.17 / 1.04 (1.12x) | 1.14 / 0.97 (1.17x) | 24.30 / 13.67 (1.78x); 6.27 / 5.43 (1.15x); 6.11 / 5.17 (1.18x) | F/F F/F F/F |
| start (the 10 pt slop) | 5.95 / 1.60 (3.72x) | 4.41 / 1.08 (4.08x) | 4.63 / 1.03 (4.50x) | 31.69 / 5.09 (6.23x); 19.25 / 3.38 (5.69x); 20.25 / 3.34 (6.06x) | F/F F/F F/F |
| early (frames 2–5) | 1.47 / 0.73 (2.03x) | 1.60 / 0.73 (2.21x) | 1.89 / 0.71 (2.65x) | 7.75 / 2.35 (3.29x); 6.78 / 2.35 (2.89x); 7.75 / 2.35 (3.30x) | F/F F/F F/F |
| late (second half of the drag) | 4.59 / 1.97 (2.32x) | 4.65 / 1.96 (2.37x) | 4.56 / 2.01 (2.27x) | 6.80 / 2.30 (2.96x); 7.64 / 2.30 (3.33x); 6.79 / 2.30 (2.96x) | F/F F/F F/F |
| late, 95th percentile | 5.52 / 2.69 (2.05x) | 6.16 / 2.52 (2.44x) | 5.78 / 2.74 (2.11x) | 7.63 / 3.48 (2.19x); 8.01 / 2.50 (3.21x); 7.63 / 2.42 (3.15x) | F/F F/F F/F |
| hold (finger down, still) | 0.87 / 0.76 (1.14x) | 0.87 / 0.76 (1.15x) | 0.86 / 0.76 (1.13x) | 0.57 / 0.57 (1.00x); 0.56 / 0.56 (1.00x); 0.57 / 0.56 (1.00x) | F/P F/F F/F |
| lift | 14.70 / 2.84 (5.17x) | 6.18 / 2.56 (2.41x) | 6.10 / 2.55 (2.39x) | 35.95 / 2.82 (12.73x); 8.70 / 2.52 (3.45x); 8.68 / 2.52 (3.45x) | F/F F/F F/F |
| after the lift | 0.09 / 0.08 (1.01x) | 0.09 / 0.08 (1.08x) | 0.08 / 0.08 (1.01x) | 0.06 / 0.06 (1.03x); 0.06 / 0.06 (1.02x); 0.06 / 0.06 (1.02x) | F/F F/F F/F |
| idle (before the next touch) | 0.09 / 0.08 (1.01x) | 0.09 / 0.08 (1.03x) | 0.09 / 0.09 (0.98x) | 0.06 / 0.06 (1.00x); 0.06 / 0.06 (1.02x); 0.06 / 0.06 (1.00x) | F/P F/F F/F |

The band (2 rows; two pulls, g1 / g2) and the fling (60 rows, 310 pt at 1000 pt/s, lifted without a hold), 16 pairs
each, ms D / NT (ratio), then instructions:

| Row | No header | With the header |
|---|---|---|
| Band pull, late | 3.24 / 1.80 (1.80x), 3.08 / 1.78 (1.73x); ins 2.57 / 1.56 M (1.65x) | 4.51 / 1.85 (2.43x), 4.60 / 1.85 (2.49x); ins 4.25 / 1.58 M (2.70x) |
| Band, lift | 10.47 / 2.86 (3.66x), 5.26 / 2.37 (2.22x); ins 15.72 / 2.60 M, 6.28 / 2.29 M (2.74x) | 11.47 / 2.53 (4.53x), 6.83 / 2.34 (2.92x); ins 18.07 / 2.59 M, 8.45 / 2.28 M (3.70x) |
| Band, spring-back (`after`) | 1.57 / 1.09 (1.44x), 1.56 / 1.07 (1.45x); ins 1.22 / 0.59 M (2.07x) | 3.30 / 1.13 (2.93x), 3.32 / 1.12 (2.97x); ins 2.90 / 0.61 M (4.78x) |
| Fling, start | 7.97 / 1.31 (6.09x); ins 73.65 / 5.86 M (12.6x) | 8.74 / 1.33 (6.57x); ins 77.14 / 5.87 M (13.2x) |
| Fling, early | 1.30 / 0.65 (1.99x); ins 9.20 / 3.13 M (2.94x) | 1.65 / 0.67 (2.44x); ins 10.94 / 3.15 M (3.47x) |
| Fling, deceleration, median frame | 3.46 / 1.76 (1.97x); ins 7.12 / 2.13 M (3.34x) | 4.19 / 1.83 (2.30x); ins 7.92 / 2.15 M (3.69x) |
| Fling, deceleration, 95th percentile | 3.81 / 1.99 (1.91x); ins 3.33x | 4.52 / 2.12 (2.14x); ins 3.68x |
| Fling, lift | 18.20 / 4.56 (3.99x); ins 89.70 / 5.13 M (17.5x) | 16.99 / 4.85 (3.51x); ins 93.75 / 5.15 M (18.2x) |

**The verdict.** By §4's rule the ZTron page fails every row in which something moves or a touch begins or ends, in
both units, on every drag. The first start is no exception here (17.5's native page has no dear first use at its
start: 5.1 M), and the factors are larger than 27.0's in every moving row. The held finger fails in milliseconds
with equal instructions (R36). At rest and idle the pages are equal (0.06 M against 0.06 M; their letters are the
hundredths of a millisecond for which the coded rule has no tolerance, decision 8).

**R34. The excess over 27.0 is the rows: on 17.5 a row costs D 0.11–0.12 M instructions in every finger frame,
native 0.025–0.028 M.** Main-thread instructions per frame, M, D / NT, drags after the first:

| Row | 27.0 (§2.7) | 17.5 |
|---|---|---|
| Finger frame, 2 rows (the band) | 2.73–2.74 / 1.77–1.79 (1.53–1.54x) | 2.56–2.57 / 1.55–1.56 (1.65x) |
| Finger frame, 30 rows | 4.20–4.29 / 2.33–2.50 (1.68–1.81x) | 5.99–6.03 / 2.27 (2.63–2.65x) |
| Finger frame, 60 rows (the fling's, 1000 pt/s) | 5.58 / 2.96 (1.89x) | 9.23 / 3.10 (2.98x) |
| Deceleration frame, 60 rows | 3.87 / 1.56 (2.47x) | 7.12 / 2.13 (3.34x) |
| Start, 2 rows | 3.23 / 4.36 (0.74x) | 5.02 / 2.61 (1.92x) |
| Start, 30 rows | 9.30–9.33 / 4.24–4.38 (2.13–2.20x) | 17.35–17.61 / 3.31–3.36 (5.24–5.25x) |
| Lift, 2 rows | 3.78 / 2.23 (1.69x) | 6.28 / 2.29 (2.74x) |
| Lift, 30 rows | 9.73–9.74 / 2.37 (4.12x) | 8.17–8.18 / 2.51–2.52 (3.24–3.26x) |
| Touch-down, 30 rows | 11.34–11.49 / 7.09–7.38 (1.56–1.60x) | 5.84–6.15 / 5.01–5.31 (1.16–1.17x) |
| Held finger | 0.57 / 0.59–0.61 (0.93–0.96x) | 0.56–0.57 / 0.56–0.57 (1.00x) |

With two rows the 17.5 page is no dearer than the 27.0 page (2.57 against 2.74 M a finger frame). From 2 to 30 rows
it gains 3.4 M and from 30 to 60 another 3.2 M: 0.11–0.12 M per row per frame, where the 27.0 page gains 0.05 M
per row and the native page 0.025–0.028 M (27.0: 0.02 M). So at 30 rows more than half of a 17.5 finger frame
(3.4 of 6.0 M) is work per row of content, and a deceleration frame carries the same term (7.1 M at 60 rows). The
start grows with the rows as well, 0.44 M per row on 17.5 and 0.22 M on 27.0; the lift does on 27.0 (0.21 M per row)
and hardly on 17.5 (0.07 M). The three sizes are three different pages (a band, the plain page at 300 pt/s, the
fling's finger frames at 1000 pt/s), so the slopes are a first reading: the size sweep (30, 300 and 3000 rows, one
script) measures them, and it is queued on both lanes. **What the per-row work is on 17.5 is not read: 27.0's stacks
do not show it at this size. An attribution run on 17.5 is queued (`attr175`).** Stage 5 (§5.5) has its subject on
both lanes, and on 17.5 it is the largest term of the finger frame.

**R35. The start costs 5.2–6.1x native on every drag, and the first lift of a launch 12x: F5, re-read.** A start:
17.4–20.3 M against 3.3–3.4 M, 3.8–4.6 ms against 1.0–1.1 ms (27.0: 2.1–2.9x in instructions). A lift from the second
on: 8.2–8.7 M against 2.5 M, 5.8–6.2 ms against 2.3–2.6 ms. **The first lift of a launch: 34–36 M against 2.8 M,
13.3–14.7 ms against 2.8–3.0 ms,** wholly on an efficiency core (32.6 M cycles against 5.2 M). So 26 M of the first
lift is first use, where 27.0 has none at the lift, and in a Debug build the same frame is 90 M and 24 ms: F5's
18–20 ms were this frame in Debug under the old cut. What is used for the first time there is for the attribution
run. The fling's start (74–77 M against 5.9 M) and lift (90–94 M against 5.1 M) are the first of their launch too,
at 60 rows; this run cannot separate their first use (a second fling in a launch is still to add to the kit).

**R36. A held finger fails in milliseconds on 17.5 with the instructions equal.** 0.85–0.87 ms against 0.75–0.76 ms
(1.12–1.15x, 13 to 16 pairs of 16), 0.56–0.57 M against 0.56–0.57 M. Both pages run every held frame on an
efficiency core, and D's costs 2.52–2.54 M cycles against 2.27–2.31 M (1.10–1.12x): 4.4–4.6 cycles per instruction
against 3.9–4.1, in every frame of the hold, not at its beginning. The equal instruction counts are two different
sums (the page without the refresher reads 0.555 M, a Debug build 0.64 against 0.58 M). What they are is read on
27.0 only (R33: D's held frame is its clock's tick and its leaves, native's a layer transaction of UIKit's own);
17.5's held frames are not sampled yet. So Stage 1's gate (the held row at or below native) is not met on 17.5
today, by 0.1 ms a frame. The floor run answers it (R44): the excess is the clock, 0.39 ms of the frame.

**R37. The first touch is 27.0's.** A touch-down from the second drag on: 5.8–6.3 M against 5.0–5.4 M (1.15–1.18x;
27.0: 1.56–1.62x). The first of a launch: 24.3 M against 13.5–13.7 M, 2.9 ms against 2.2 ms. 27.0's 104 M and
19–20 ms (R12, R27) are not there: the conformance lookups for SwiftUI's gesture types are that OS's. What 17.5 has
instead is off the main thread: in the frame of the first touch-down the whole process retires 147–177 M
instructions against the native page's 45–48 M, and in the frame of the first start 91–172 M against 8–9 M; from
the second drag on, nothing (6.7 against 5.8 M). Not read: the kit's sampler follows the main thread only.

**R38. The refresher is free, the chrome costs 3–9 %, the header 0.8–1.8 M a finger frame.** D without the
refresher equals D within 3 % at every row's median. The demo's chrome adds 7–9 % to a finger frame (6.39–6.54
against 5.96–6.03 M), 5 % to a start and 3–8 % to a lift. The collapsing header adds 0.8–1.8 M to a finger frame
(6.78–7.75 against 5.96–6.03 M) and 1.6–3.4 M to a start. The native page inside the safe area equals the native
page at every median.

**R39. Clock frames.** A deceleration frame costs 7.1–7.9 M against 2.13–2.15 M (3.3–3.7x), 3.5–4.2 ms against
1.76–1.83 ms; the band's spring-back 1.22 M against 0.59 M without a header and 2.90 M against 0.61 M with one
(27.0: 1.06 and 2.74–3.00 M against 0.77 M). Both pages run them on efficiency cores (9.7–11.7 M cycles against
5.0–5.2 M in a deceleration).

**R40. On 17.5 the two pages are on the same kind of core in every phase, so its milliseconds can be read.**
`cores.py`: the touch-down, the start and the early frames run on performance cores (D 75–100 % of the early frames
wholly, native 65–75 %), and the late, held and lift frames on efficiency cores (79–100 % of them wholly, on both
pages; the late frames 91–100 %).
Late frames: 11.1–11.8 M cycles against 5.5–6.4 M (1.84–2.01x), against 1.90–2.11x in milliseconds. The profile says
the same: the instructions of a frame are flat from the second frame on (6.0 against 2.3 M), and the step in
milliseconds (native 0.7 to 2.0 ms over frames 5 and 6, D 1.1 to 4.0 ms over frames 6 to 9) is the move to the
efficiency core, about three frames later for the heavier page (R26's rule). On an efficiency core an instruction costs D 1.9 cycles and native
2.4–2.8. Decision 10's proposed unit, performance-core cycles, has no frame on either side in these rows on 17.5:
the equal-core unit here is the efficiency-core column (`Ecyc`), which the tables of this run carry.

**R41. Debug and dropped frames.** A Debug build adds 7–8 % to D's finger frame (6.44 against 5.99 M) and 13 % to its
held frame; Debug native is within 3 % of Release native. Dropped frames in 16 runs: D 4–5, native 2 (Debug: D 7–17, native
1–3); the band pages none.

**What 17.5 changes in the plan.** Nothing is decided on these readings alone; three runs on 17.5 follow them (the
floor pages, running; the attribution and the size sweep, queued). Until they are read: Stage 5 is no longer
conditional (R34); the first lift stays a Stage 4 item whatever it is (R35, §5.4); Stage 1 has a row to win on 17.5
(R36); and whether a pure-SwiftUI page can reach native on 17.5 at all (§5.6) is the floor run's question.

### 2.11 The floor on 17.5 (2026-12-27, a calm Mac)

**What ran.** Suite `floor` on a private iOS 17.5 simulator, one batch, 13 cells and 11 reps: 143 runs, none left over,
none void, 10 pairs per comparison. The host's idle share had a median of 69 %, no kept run saw a load above 4.0.
Release builds; the pages are §2.8's. Rows: `scripts/cost/reference/s0-floor-175-2026-12-27-rows.tsv.gz`.

Per frame, the range over the drags named, as busy ms / M instructions:

| Page | Finger frame, late | Held finger | Lift, 2nd and 3rd | Touch-down, 2nd and 3rd | Start, 2nd and 3rd |
|---|---|---|---|---|---|
| NT, native full screen | 1.94–1.95 / 2.27–2.28 | 0.74–0.76 / 0.56–0.57 | 2.61–2.63 / 2.52–2.53 | 0.96–1.04 / 5.02–5.33 | 0.98–1.05 / 3.32–3.36 |
| NTs, native in the pages' own viewport | 1.94–1.95 / 2.27–2.28 | 0.74–0.75 / 0.56–0.57 | 2.54–2.55 / 2.51–2.52 | 0.91–1.13 / 5.01–5.47 | 1.01–1.07 / 3.30–3.35 |
| B1, one gesture, one effect | 2.61–2.84 / 3.86 | 0.39–0.40 / 0.37 | 2.24–2.27 / 2.42–2.43 | 0.93–0.99 / 4.41–4.52 | 1.08–1.12 / 4.03–4.05 |
| B2, B1 and a second gesture | 2.66–2.97 / 3.98–3.99 | 0.39–0.40 / 0.37 | 2.19–2.38 / 2.60–2.62 | 0.99–1.06 / 4.86–4.96 | 1.05–1.10 / 4.05–4.06 |
| B3, B1 and the clock | 2.94–3.24 / 3.99–4.00 | 0.77–0.79 / 0.54–0.55 | 3.02–3.03 / 2.77–2.79 | 0.93–0.99 / 4.42–4.55 | 1.56–1.58 / 4.64–4.67 |
| B23, the library's structure, bare | 3.13–3.20 / 4.12–4.13 | 0.77–0.80 / 0.54–0.55 | 3.01–3.21 / 2.97 | 1.34–1.39 / 5.60–5.69 | 1.00–1.03 / 4.12–4.16 |
| D, the library | 4.02–4.24 / 5.99–6.03 | 0.84–0.88 / 0.56–0.57 | 5.77–5.85 / 8.21–8.28 | 1.10–1.19 / 5.85–6.09 | 3.91–3.99 / 17.47–17.66 |

The first touch, the first start and the first lift of a launch:

| Page | First touch-down | First start | First lift | The three frames |
|---|---|---|---|---|
| NT | 2.18 / 13.6 | 1.59 / 5.1 | 3.02 / 2.8 | 6.8 / 21 |
| B1 | 2.57 / 20.4 | 1.23 / 4.5 | 5.13 / 6.3 | 8.9 / 31 |
| B2 | 2.63 / 20.9 | 1.16 / 4.3 | 5.41 / 6.5 | 9.2 / 32 |
| B3 | 2.62 / 20.7 | 2.00 / 5.5 | 5.52 / 6.6 | 10.1 / 33 |
| B23 | 3.20 / 22.6 | 1.06 / 4.3 | 5.77 / 6.8 | 10.0 / 34 |
| D | 2.90 / 24.3 | 5.24 / 28.5 | 13.57 / 34.5 | 21.7 / 87 |

Clock frames, ms / M instructions per frame (the 95th percentile in brackets):

| Frame | Cost | Against B4 |
|---|---|---|
| Native deceleration, 60 rows (`rel-NT-nh60`) | 1.79 / 2.13 (1.96 / 2.15) | |
| The library's deceleration, 60 rows (`rel-D-nh60`) | 3.45 / 7.12 (3.80 / 7.17) | |
| B4, a spring stepped by the clock's action, 30 rows | 1.81 / 2.57 (1.99 / 2.64) | |
| B5, the same spring sampled in the clock's closure (variant C) | 1.77 / 2.55 (1.92 / 2.62) | 0.98x / 0.99x |
| B6, sampled by a SwiftUI-animated effect (variant A) | 1.51 / 2.42 (1.67 / 2.50) | 0.83x / 0.94x |

**R42. On 17.5 the floor of a finger frame is 1.35–1.45x native in milliseconds and 1.7x in instructions.** The bare
page with one gesture costs 2.61–2.84 ms against 1.94–1.95 (1.35x, 1.36x and 1.45x on the three drags; 8, 9 and 10
runs of 10) and 3.86 M against 2.27–2.28 M (1.69–1.70x, 10 of 10). In efficiency-core cycles, the equal-core unit of
this lane (R40), 7.35–7.90 M against 5.48–5.56 M (1.33–1.42x). The viewport is not it: on this OS the native page in
the pages' own viewport costs what the full-screen one does. On 27.0 the same page was at native in milliseconds and
4–12 % above it in instructions (R20). So on 17.5 a part of the gap is below any library change: 1.6 M of D's 3.7 M
over native, and 0.7–0.9 ms of its 2.1–2.3 ms. What those 1.6 M are is the attribution run's question (§2.12), and
whether they grow with the content the size sweep's.

**R43. The library's structure, bare, adds 0.26 M and 0.4–0.6 ms to that floor, the library 1.9 M and 0.8–1.0 ms
more.** B23 against B1: 1.07x in instructions (4.12–4.13 against 3.86 M) and 1.13–1.21x in milliseconds. The second
gesture is 0.12 M of it (B2: 1.03x) and the clock 0.13 M and 0.3–0.6 ms (B3: 1.03x and 1.12–1.22x). D against B23:
1.45–1.46x in instructions (5.99–6.03 against 4.12–4.13 M), 1.26–1.32x in milliseconds, 1.28–1.33x in efficiency-core
cycles. D's 3.7 M over native on a finger frame is therefore the floor's 1.58 M, the structure's 0.26 M and the
library's own 1.88 M (27.0: 0.1–0.3 M, 0.4–0.5 M and 1.1–1.2 M).

**R44. The held frame is the clock (answers R36).** The one-gesture page holds at 0.39–0.40 ms and 0.37 M, native at
0.74–0.76 ms and 0.56–0.57 M: a SwiftUI page with a gesture and no clock costs half of native while a finger rests.
The clock makes it 0.77–0.80 ms and 0.54–0.55 M (B3 and B23: 1.94–2.02x and 1.48x of B1, 10 runs of 10) and the
library adds 0.06–0.08 ms and 0.02 M. So D's and native's equal instruction counts in a held frame were two different sums:
UIKit's own held-frame work on one side, 0.37 M and the tick on the other. Stage 1, which stops the clock while a
finger tracks, takes the 17.5 held row from 1.12–1.15x native to about 0.6x (B1's 0.40 ms and the library's 0.07) and
0.3–0.6 ms off every finger frame.

**R45. From the second drag on, the lift, the start and the touch-down have a floor at native; the excess is the
library's.** The lift: B1 2.24–2.27 ms and 2.42–2.43 M against 2.61–2.63 and 2.52–2.53 (0.85–0.87x, 0.96x; PASS in
both units); the clock adds 0.75–0.79 ms (B3: 3.02–3.03); the bare structure is at 1.15–1.23x and 1.17–1.18x; D
costs 5.77–5.85 ms and 8.21–8.28 M, 2.6–2.8 ms and 5.2–5.3 M over its structure (1.82–1.92x, 2.77–2.79x). The start: B1 4.03–4.05 M
against 3.32–3.36 (1.20–1.21x) at the same milliseconds within the noise (1.07–1.09x, p 0.17–0.38); B23 4.12–4.16 M
and 1.00–1.03 ms; D 17.5–17.7 M and 3.9–4.0 ms, 13.4–13.5 M and 2.9–3.0 ms over its structure (4.24x, 3.9x). The touch-down:
B1 below native (0.85–0.88x in instructions, 0.96–0.97x in milliseconds); B23 at 1.07–1.11x and 1.34–1.39x; D retires
4–7 % more instructions than B23 in fewer milliseconds (0.82–0.86x, 0 runs of 10 above).

**R46. First use: the first touch is the structure's, the first start and the first lift are the library's (answers
R35).** First touch-down: the floor pages 20.4–22.6 M against 13.6 M (1.50–1.66x) and 2.6–3.2 ms against 2.2
(1.18–1.47x); the library adds 1.7 M to its structure and no milliseconds. First start: the floor pages are at or
below native (4.3–4.5 M against 5.1 M) but for the clock's start (B3: 5.5 M); D costs 28.5 M and 5.2 ms, 24 M over
its structure, of which 13.4–13.5 M are every start's (R45). First lift: B1 6.3 M and 5.1 ms against 2.8 M and 3.0 ms (the bare page's own first use: 3.9 M); B23
6.8 M and 5.8 ms; D 34.5 M and 13.6 ms, 27.7 M and 7.8 ms over its structure, of which 5.2–5.3 M and 2.6–2.8 ms are
every lift's. So F5 is the library's own first use at the lift, about 22 M and 5 ms that neither native nor the bare
structure pays, and 11 M of first use at the start. Over the three frames native spends 6.8 ms and 21 M, the bare
structure 10.0 ms and 34 M, the library 21.7 ms and 87 M.

**R47. Clock frames: the floor is above native here too, and the animated effect stays on the main thread.** The bare
stepped spring over 30 rows costs 1.81 ms and 2.57 M a frame; native's deceleration frame over 60 rows, twice the
content, 1.79 ms and 2.13 M (27.0: 1.66 ms and 1.61 M against 1.93 ms and 1.56 M, R24). The like-for-like figure
needs the clock pages at 60 rows: they are in the size sweep. One pass (B5) saves 1–2 %. The SwiftUI-animated effect
(B6) saves 6 % of the instructions and 17 % of the milliseconds, not half: all 148 of its evaluations ran on the main
thread (27.0: 142 of 147 off it). Why this OS keeps them there is not read; on this lane variant A buys little.

**R48. The flush probe on 17.5: the performed block runs before the update (answers §8's row).** The marks of one
display frame read `GPBAEZEZ` for every one of a pull's 60 touch events, in 11 runs of 11 (in two runs 10 and 16 of
the meter's frames hold the string twice): the gesture writes, the block performed on the run loop runs, and then
SwiftUI updates (the leaf's body, both effects). It is the reverse
of 27.0 (R8, R25): here a flush performed from the gesture is drawn with the move. The synchronous flush, which 27.0
needs, is correct on both, so Stage 1 can use the one form everywhere. Cadence: one touch event per frame in 84–95 %
of the first frames of a pull, none in 3–8 % and two in 3–8 %; the doubled probe strings show each of the two events
followed by its own update, so those pairs are the meter's tick falling early or late, not two moves in a frame.

### 2.12 The attribution on 17.5 (2026-12-27), read by run-loop root: SwiftUI's names are stripped there

**What ran.** Suite `attr` on a private iOS 17.5 simulator, one batch, 9 cells and 5 reps with the stack sampler at
4000 Hz: 45 runs, none left over, none void, 4 kept runs a cell, the samples covering 0.89–0.98 of the meter's busy
time. The host's idle share had a median of 69 %. Raw files: `scripts/cost/reference/s0-attr-175-2026-12-27.tar.gz`
(README, "The attribution run on 17.5"). A sampled run's meter reads 1–4 % above an unsampled one (a finger
frame: native 2.35 M against 2.27–2.28 M, D 6.09 M against 5.99–6.03 M).

**The limit.** The iOS 17.5 simulator runtime ships SwiftUI with its local symbols redacted (`<redacted function N>`,
220 474 local symbols): 881 of the 7051 SwiftUI addresses this run sampled have a name, and this Mac holds no other copy of
that build. §2.9's categories match SwiftUI's own names, so they cannot be formed on this lane. Every other framework
is named (UIKit, CoreAnimation, AttributeGraph, the Swift runtime, CoreFoundation), and so is the app, the library in
it. `scripts/cost/roots.py` (new) reads what that leaves: each sample, weighted by its frame's instructions as in
`attrw.py`, goes to the run-loop callout it ran under (UIKit's event dispatch, CoreAnimation's commit observer, a
display link, another run-loop observer), counts as "under a graph update" when an AttributeGraph update is on its
stack, and goes to the image of its leaf frame. The 27.0 run split the same way is quoted where it decides a reading.

A late finger frame, second and third drag, 30 rows, M instructions per frame (264 frames a page). The native page
with a header reads as the one without (2.35 M).

| | NT | B1 | B23 | D | D, no refresher | D, header |
|---|---|---|---|---|---|---|
| The frame (sampled) | 2.35 | 3.97 | 4.21 | 6.09 | 6.02 | 7.43 |
| UIKit's event dispatch | 1.35 | 1.68 | 1.46 | 2.21 | 2.25 | 2.08 |
| CoreAnimation's commit (on 17.5 SwiftUI renders in its layout pass) | 0.76 | 1.85 | 0 | 0 | 0 | 0.01 |
| A display link | 0.04 | 0.02 | 2.42 | 1.84 | 1.83 | 2.42 |
| Another run-loop observer | 0.07 | 0.36 | 0.25 | 1.97 | 1.83 | 2.86 |
| The rest | 0.13 | 0.06 | 0.07 | 0.08 | 0.10 | 0.06 |
| Under a graph update, all | 0.56 | 1.94 | 2.24 | 3.68 | 3.69 | 4.46 |
| ... in the event | 0.09 | 0.51 | 0.45 | 0.89 | 0.91 | 0.85 |
| ... in the commit | 0.45 | 1.28 | 0 | 0 | 0 | 0 |
| ... under the display link | 0.01 | 0 | 1.68 | 1.13 | 1.21 | 1.10 |
| ... in the other observer | 0 | 0.15 | 0.11 | 1.67 | 1.57 | 2.50 |
| Leaf in the Swift runtime | 0.21 | 0.92 | 0.83 | 1.53 | 1.60 | 1.87 |
| Leaf in SwiftUI | 0.21 | 0.75 | 0.99 | 1.51 | 1.45 | 1.65 |
| Leaf in AttributeGraph | 0.31 | 0.57 | 0.69 | 1.05 | 1.00 | 1.32 |
| Leaf in the app's own code | 0.01 | 0.05 | 0.03 | 0.12 | 0.07 | 0.16 |

27.0's run, the same split: native 2.21 M (event 0.82, commit 0.75, the rest of UIKit's update cycle 0.36), B1 2.46 M
(event 0.96, commit 0.90, cycle 0.38), B23 3.02 M (display link 1.26, event 1.42), D 3.78 M (display link 1.82,
event 1.62, commit 0.14, cycle 0.10); under a graph update 0.27, 0.78, 1.09 and 1.72 M (D: 1.15 M under the display
link, 0.56 M in the event).

**R49. The floor's excess on 17.5 is SwiftUI's update of the moved rows (answers R42's question in part).** B1 over
native: +1.62 M a frame. +1.09 M of it sits in CoreAnimation's commit, where both pages render (1.85 M against
0.76 M; the graph update inside it 1.28 M against 0.45 M), +0.33 M in the event (the SwiftUI gesture runs 0.51 M of
graph update there; UIKit's scroll view, which the bare page does not have, 0.63 M) and +0.29 M in a run-loop
observer (the transaction's flush). By leaf: the Swift runtime +0.71 M, SwiftUI +0.54 M, AttributeGraph +0.26 M. The
same page on 27.0 is 0.25 M over native (R32), with 0.78 M under a graph update where 17.5 has 1.94 M: the two OSes
differ by what one update of a moved subtree costs. Accessibility has no named frame in the bare page's finger frame
(the native page: 0.10 M, the scroll view annotating its indicators); what SwiftUI itself does for accessibility is
inside its unnamed code, and the third set's `floorB1a` (rows hidden from accessibility) measures it.

**R50. On 17.5 the library page updates the graph in two places in a finger frame; its bare structure, and 27.0, in
one.** D's frame is the event (2.21 M), an update in a run-loop observer (1.97 M, 1.67 M of it under a graph update;
`TransformHost.body`, the chrome leaves' bodies and the content effect run there, so it is the gesture's write being
drawn) and another under the display link (1.84 M, 1.13 M under a graph update; `FrameClockDriver`'s closure,
`step(to:)` and `deliverPending` run there, so it is the clock's tick). B23, the bare structure with a clock that
ticks through the drag, has one: 2.42 M under the display link and 0.25 M in the observer. The library page spends
3.81 M in updates where its bare structure spends 2.67 M and the one-gesture page 2.21 M. On 27.0 D's two parts are
one (1.82 M under the display link, nothing in an observer). What splits them on 17.5 cannot be read from stripped
stacks; the candidate is the transaction (the library writes a drag's offset inside `withTransaction`,
`ZTronScrollState.unanimated`; the bare pages write it plainly), and the third set's `floorB23t` is B23 with that one
difference. For Stage 1 this changes R44's figure: R44 priced the clock from the bare pages, where a tick shares the
frame's one update (B3 over B1: 0.13 M and 0.3–0.6 ms). In the library page the tick has an update to itself, so on 17.5 the clock
that goes while a finger drives is worth up to 1.84 M of a 6.09 M frame, and B23t's pair says how much of it comes
back in the update that remains. **Measured since (§2.14, R64): B23t reads as B23, so the transaction is not the
cause, and the 1.84 M under the display link is mostly the frame's render, which stays; the tick's own update is
0.3 M.**

**R51. The per-row term is in the update that draws the write, and its leaf is the Swift runtime (answers R42's
second question for the library page; the bare page's own slope is the size sweep's).** The first drag's finger
frames at 30 and at 60 rows. The 60-row cells are the fling cells: 36–39 frames, and another pull, so the event part
is not compared.

| | NT, 30 rows | NT, 60 | D, 30 | D, 60 |
|---|---|---|---|---|
| The frame | 2.39 | 3.05 | 5.98 | 8.84 |
| Event | 1.31 | 1.37 | 2.29 | 2.56 |
| Commit | 0.75 | 1.39 | 0 | 0 |
| Display link | 0.07 | 0 | 1.73 | 2.26 |
| Other observer | 0.06 | 0.09 | 1.90 | 3.94 |
| Under a graph update, all | 0.52 | 1.18 | 3.44 | 5.68 |
| ... in the other observer | 0 | 0 | 1.54 | 3.42 |
| Leaf in the Swift runtime | 0.19 | 0.48 | 1.56 | 3.46 |
| Leaf in AttributeGraph | 0.27 | 0.76 | 1.09 | 1.74 |
| Leaf in SwiftUI | 0.20 | 0.04 | 1.20 | 1.21 |

D gains 2.86 M for 30 more rows, 0.095 M a row (the unsampled verdict cells: 0.11–0.12 M, R34): 2.04 M of it in the
observer's update, 0.53 M under the display link. Native gains 0.66 M, 0.022 M a row, in the commit. By leaf, D's
gain is the Swift runtime's (+1.90 M) and AttributeGraph's (+0.65 M); SwiftUI's own code does not grow (+0.01 M).
The named frames that grow under the observer are `AnyHashable ==` (0.15 → 0.44 M a frame), dynamic casts (0.03 →
0.28 M), generic metadata lookups (0.17 → 0.31 M) and conformance checks (0.01 → 0.17 M): in every frame, for every
row, SwiftUI's rules compare identities and cast existentials, and this OS pays the runtime for each.

27.0 names the rules. Its two cells go from 4.11 to 4.71 M (native 2.25 → 2.59 M), M a frame at 30 → 60 rows:

- the layer updater walks the rows: `DisplayList.ViewUpdater.updateItemView` 0.29 → 0.47 (native: none, UIKit moves
  one layer);
- every row's background resolves the safe area again through the moved transform:
  `_BackgroundStyleModifier.BackgroundInfo` 0.19 → 0.31, `SafeAreaInsets.resolve` 0.16 → 0.26, `ViewTransform.convert`
  0.08 → 0.22. Native runs the same rule per row and frame (0.07 → 0.10) and resolves without converting (0.02 →
  0.04, no `ViewTransform.convert`): a native scroll view ends its rows' safe-area chain at itself. The demo's rows
  use `background(_ style:)`, whose default ignores every safe-area edge; most app rows do;
- accessibility: `AccessibilityViewGraph.needsUpdate` 0.02 → 0.13;
- the rows' hit-test responders: `ShapeStyledResponderFilter.updateValue` 0.02 → 0.11. B1 and native have none in a
  finger frame, B23 has 0.05 M at 30 rows: something B23 adds (the observer gesture or the clock; the second set's
  B3 and B2d separate them) has SwiftUI bring every row's responder up to date with the moved transform in every
  frame.

A view list's diff is not among them on 27.0: `DynamicContainerInfo.updateValue` reads 0.05–0.10 M a frame at 30 rows
and was not sampled at 60 (R32's last bullet: a container of the library's own, not the rows'). On 17.5 the growth
of `AnyHashable ==` says some rule compares every row's identity in every frame; which one has no name there. So
the per-row term is one kind of work on both OSes: rules of every row that read the content's transform (its layer,
its background's safe area, its responder, its accessibility) run again in every frame that moves the content, and
native runs fewer of them, each for less. This is Stage 5's work list. The third set's variants at 30 and 300 rows
(a compositing group or a clip under the effect, an offset in the effect's place, rows hidden from accessibility,
rows moved by a layer outside SwiftUI) measure which of it a structure can remove.

**R52. A deceleration frame at 60 rows is graph update: 5.4 M against 1.0 M.** Native 2.22 M: 1.89 M under the display
link, of which 1.00 M under a graph update and 0.80 M in UIKit's scroll view. D 7.24 M: 7.14 M under the display
link, 5.43 M under a graph update; leaf in the Swift runtime 2.35 M (native 0.31 M), SwiftUI 1.91 M (0.30 M),
AttributeGraph 1.48 M (0.62 M), allocation and release 0.79 M (0.28 M). One update per frame here, as the clock is
the only writer; it is R51's per-row update at 60 rows plus the step.

**R53. The edges from the second drag on.** M instructions over all the frames of each edge (8 occurrences a page,
some tens of samples each: read to about 0.5 M). The start: D 31.1 M, B23 12.1 M, native 9.8 M. D's is the event
14.3 M (5.3 M of it inside `ObservationStorage.targetOffset.setter`, under `unanimated`: the first transacted write
of a drag runs a graph update inside the setter, as on 27.0, R30 and R31), the observer 6.9 M, the commit 6.2 M and the
display link 3.4 M; under a graph update 19.5 M (B23 5.2 M, native 1.9 M). The lift: D 17.1 M, B23 4.7 M, native
3.8 M. D's is the display link 8.9 M (5.6 M under a graph update), the event 4.7 M and the observer 2.9 M; no
function of the library is on those stacks above 0.1 M but the pan's own handling in the event (0.9 M), so the lift's
9.7 M of graph update is what the lift's writes invalidate, not code of ours. The touch-down: D 6.6 M, B23 6.4 M,
native 5.7 M, nearly all of it the event.

**R54. First use on 17.5 is conformance lookups (R27's mechanism), and at the lift they come from one traversal of
the graph.** The first touch-down, M instructions under a Swift conformance lookup or cast: native 3.9 of 14.3, B1
9.9 of 21.2, B23 7.8 of 23.4, D 9.8 of 25.2 (the structure's, R46). The first lift, over all its frames: D 36.4 M against
17.1 M for a later one, with 14.2 M under a lookup or cast against 0.8 M later; 12.4 M of those are
`swift_conformsToProtocol` under `AG::Subgraph::apply`, called from the gesture recognizer's end
(`-[UIGestureRecognizer _componentsEnded:withEvent:]`): SwiftUI walks the graph once when the first gesture ends and
casts each attribute, and a type met for the first time costs a lookup. B1 has 3.0 M under a lookup or cast there and
B23 3.4 M; the library's graph holds more kinds of attribute. So 13 M of the first lift's 19 M over a later lift
(R46's first use at the lift) are these lookups.

**R55. The held frame is the tick.** Native 0.61 M (event 0.23, commit 0.19, main queue 0.10); B1 0.39 M; B23 0.59 M
and D 0.62 M, each with 0.33–0.36 M under the display link, 0.28–0.29 M of it a graph update. R44 stands.

**What this does to the plan** (details at each stage, §5):

- Stage 1 on 17.5 is worth more than R44 said if the tick's own update goes with the clock: up to 1.84 M of a
  6.09 M finger frame. B23t measures it. (Measured, §2.14 R64: about 0.3 M.)
- Stage 5 is no longer conditional and has its list (R51): the rows' layers, safe-area resolution, responders and
  accessibility, each re-run per row and frame because it reads the transform that moves.
- The library's own code is 0.12 M of a 6.09 M finger frame. As on 27.0, the cost is what its structure makes
  SwiftUI do.
- Attribution on 17.5 stays at this grain. A finer one needs SwiftUI's names for that build, which this Mac does not
  have; the floor pages answer by experiment what the names would have answered by reading.

### 2.13 The size sweep on 17.5 (2026-12-27, a calm Mac)

**What ran.** Suite `size` on a private iOS 17.5 simulator, one batch, 17 cells and 11 reps: 187 runs, none left
over, 10 kept runs a cell and 10 pairs a comparison (the library page at 3000 rows: 8, two of its runs gave no
rows). The host's idle share had a median of 67 %. Release builds. One drag a launch (program `n`), so every
touch-down, start and lift below is a launch's first. Rows: `scripts/cost/reference/s0-size-175-2026-12-27-rows.tsv.gz`.

A late finger frame, M instructions on the main thread:

| Rows | Native | B1, one gesture | B23, the bare structure | D, the library | D against native | D against B23 |
|---|---|---|---|---|---|---|
| 30 | 2.28 | 3.86 | 4.12 | 5.99 | 2.63x | 1.45x |
| 300 | 9.62 | 25.92 | 26.40 | 34.81 | 3.62x | 1.32x |
| 3000 | 82.85 | | | no finger frame (R57) | | |
| Per row, 30 to 300 | 0.027 | 0.082 | 0.083 | 0.107 | | |
| 30, a `Button` and a `Toggle` a row | 4.87 | | | 10.06 | 2.07x | |
| 300, the same rows | 35.64 | | | 75.68 | 2.12x | |
| Per row with controls | 0.114 | | | 0.243 | | |

At 300 rows every page runs its late frames on performance cores, so the cycles compare at equal cores: native
3.08 M, B1 6.63 M, B23 6.94 M, D 9.11 M (D 2.95x native and 1.31x B23; B1 2.15x native). In milliseconds 3.49, 4.46,
4.91 and 5.27.

The first start and the first lift of a launch, M instructions / busy ms of the largest frame:

| Page | Start, 30 rows | Start, 300 | Start, 3000 | Lift, 30 | Lift, 300 |
|---|---|---|---|---|---|
| Native | 5.1 / 1.6 | 12.3 / 2.9 | 86.6 / 15.9 | 2.8 / 2.5 | 2.8 / 3.0 |
| B23, the bare structure | 4.3 / 1.0 | 26.6 / 4.2 | | 6.8 / 5.7 | 9.7 / 6.7 |
| D, the library | 28.2 / 5.2 | 388 / 34.5 | 58 379 / 3588 | 34.3 / 13.5 | 380 / 54.8 |
| Native, rows with controls | 7.7 / 2.3 | 36.9 / 10.3 | | 3.2 / 3.5 | 6.1 / 7.0 |
| D, rows with controls | 158 / 22.6 | 3655 / 273 | | 157 / 38.8 | 3561 / 291 |

**R56. On 17.5 three quarters of the library's cost per row is the bare structure's (answers R42's second
question).** Per row and finger frame native spends 0.027 M instructions, the one-gesture page 0.082 M, the bare
structure 0.083 M and the library 0.107 M. A row that SwiftUI moves under an effect costs three times a row that
UIKit's scroll view moves, before the library adds anything; the library adds 0.024 M (R51's update that draws the
write). At 300 rows the one-gesture page is 2.7x native in instructions and 2.15x in performance-core cycles, the
library 3.6x and 2.95x. So on this OS Stage 5's reach by library changes alone is 0.024 M of 0.107 M a row, unless
another way of moving the rows costs less per row: the third set's seven variants at 30 and 300 rows ask that.
Native is not flat either (0.027 M a row: 83 M and 8.6 ms a frame at 3000 rows); the content is a plain `VStack` on
both pages.

**R57. The library's start and lift grow faster than the content (new, and the worst reading of the sweep).** The
first start of a launch costs 28 M instructions at 30 rows, 388 M at 300 and 58 400 M at 3000: 14 times for ten
times the rows, then 150 times. Native: 5.1, 12.3 and 86.6 M; the bare structure 4.3 and 26.6 M, one finger frame's
worth. The first lift: 34 and 380 M, against 2.8 M at every size on native and 6.8 and 9.7 M on the bare structure.
In time, at 300 rows a start of 34 ms and a lift of 55 ms (native 2.9 and 3.0 ms). At 3000 rows the frame after the
slop takes 3.6 s: the whole one-second pull is delivered inside it and nothing follows the finger (the meter saw
0.04 s of movement), where native draws a frame every 9 to 16 ms. With a `Button` and a `Toggle` in each row the
start and the lift cost 158 M and 23–39 ms each at 30 rows, and 3.6 G instructions and 273–291 ms each at 300 rows
(native 6–37 M and 7–10 ms). From 30 to 300 rows that is 1.3 M instructions per plain row at a start and at a lift,
and 13 M per row with controls.
The candidate is R30's mechanism: at a drag's start and at its lift the library flips `.disabled` on the whole
content (`ContentInteractionGate`, D11) and hit-testing above it, so everything in every row that reads the
environment resolves again, a control more than a text. This sweep does not prove it is that flip. It shows the
cost is per row, not R30's constant 11–12 M, and that the bare structure does not have it. Two things settle it,
both added to the queue: the library page at 300 rows with three drags (suite `floor3`: does every drag pay it, or
is it first use; at 30 rows a later start costs 17.5 M against the first's 28 M), and the gates' flip alone at 300
rows on plain rows and on rows with controls (floor pages BF and BFc against BW0, suite `floor2`, sampled).
If every drag pays it, Stage 4's first item is the largest single cost the library has on long content, on this OS
at least; 27.0's sweep is queued. (Read since: every drag pays it on 17.5, R60, and 27.0 has it too, §2.15 R66.)

**R58. The first touch-down grows with the rows on every page, and the library's excess does not.** Native 13.5,
34.7 and 246 M at 30, 300 and 3000 rows (0.078 M a row; 17.8 ms at 3000), the one-gesture page 20.4 and 38.8 M,
the library 24.3, 48.0 and 285 M: 1.80x, 1.38x and 1.15x native. The library's 11–13 M over native at 30 and 300
rows are R46's first use; at 3000 rows it is 38 M over, 0.009 M a row.

**R59. Clock frames at equal content (answers R47's question): the bare stepped spring costs 2.2x native's
deceleration frame, and Stage 3's variants save 0–12 % of it.** At 60 rows the bare stepped spring (B4) costs 4.71 M
and 2.61 ms a frame (30 rows: 2.57 M and 1.81 ms, so 0.071 M a row); native's deceleration frame over the same 60
rows 2.13 M and 1.79 ms; the library's 7.12 M and 3.45 ms (§2.11). Sampling in the clock's closure (B5) changes
nothing (1.00x in both units); the SwiftUI-animated effect (B6) saves 3 % of the instructions and 12 % of the
milliseconds and of the efficiency-core cycles. So on 17.5 a clock frame's floor is 2.2x native in instructions and
1.46x in milliseconds, the library is 1.5x that floor, and no variant of Stage 3 changes the floor.

**Smaller readings.** A held finger costs the same at every size on every page (0.57 M native, 0.37 M the
one-gesture page, 0.55–0.57 M with the clock), except native with controls, which pays 3.85 M a held frame at 300
rows (0.90 M at 30) where the library stays at 0.57 M. The meter counted 32–36 dropped frames in the library's ten
runs at 300 rows, 0–3 on native.

**What this does to the plan** (details at each stage, §5):

- Stage 5 on 17.5: the library's own share of the per-row cost is 0.024 M of 0.107 M. The rest is below any
  library change unless the third set finds a cheaper structure; §5.6's gate is reached on 17.5 with these numbers.
- Stage 4: the start and the lift are per row and superlinear, so their size on long content decides the order of
  work if the three-drag cell confirms that every drag pays them.
- Stage 3 on 17.5 can bring a clock frame from 3.3x native to its floor at 2.2x, no further.

### 2.14 The third set of floor pages on 17.5 (2026-12-27, a calm Mac)

**What ran.** Suite `floor3` on a private iOS 17.5 simulator, one batch, 26 cells and 11 reps: 286 runs, none left
over, 10 kept runs a cell and 10 pairs a comparison. The host's idle share had a median of 88 %. Release builds,
three drags a launch (program `n3`), no sampler. Rows: `scripts/cost/reference/s0-floor3-175-2026-12-27-rows.tsv.gz`.
The pages are appendix B's third set: ways of moving the same rows, at 30 and at 300 rows. Two controls hold: the
wrapper the variants go through costs nothing (B1v reads as B1 within 1 % in every phase, 3.86 M against 3.86 M a
late frame), and a native `ScrollView` built in the floor pages' file reads as the kit's native page (B0p 2.27 M
against 2.27 M).

A late finger frame of the second drag, M instructions on the main thread:

| Page | 30 rows | 300 rows | Per row | Against B1, 30 / 300 |
|---|---|---|---|---|
| Native, in the floor pages' viewport | 2.27 | 9.61 | 0.027 | |
| B0a: native, rows hidden from accessibility | 2.10 | 7.89 | 0.021 | |
| B1: one gesture, geometry group, `GeometryEffect` | 3.86 | 25.90 | 0.082 | |
| B1n: no geometry group | 4.35 | 25.28 | 0.078 | 1.13x / 0.98x |
| B1c: a compositing group in its place | 3.86 | 25.97 | 0.082 | 1.00x / 1.00x |
| B1k: a clip between the group and the effect | 3.87 | 25.96 | 0.082 | 1.00x / 1.00x |
| B1g: a compositing group between them | 3.87 | 25.95 | 0.082 | 1.00x / 1.00x |
| B1o: `.offset(y:)` in the effect's place | 3.94 | 26.81 | 0.085 | 1.02x / 1.04x |
| B1a: rows hidden from accessibility | 3.68 | 24.18 | 0.076 | 0.95x / 0.93x |
| B1u: the rows hosted in a UIKit view, moved by its layer | 2.29 | 10.93 | 0.032 | 0.59x / 0.42x |
| B23: observer gesture and clock | 4.12 | | | |
| B23t: B23, the offset written in the library's transaction | 4.04 | | | 0.98x of B23 |
| D: the library | 6.02 | 34.85 | 0.107 | |

At 300 rows every page runs these frames on performance cores: native 3.01 M cycles, B1 6.62, the variants
6.48–6.86, B1a 6.19, B1u 3.14, D 9.08. In milliseconds 3.53, 4.44, 4.31–4.42, 4.31, 3.31 and 5.63.

The start and the lift of each of the three drags, M instructions / busy ms of the largest frame:

| Page | Start: drag 1, 2, 3 | Lift: drag 1, 2, 3 |
|---|---|---|
| Native, 30 rows | 5.4 / 1.6, 3.4 / 1.0, 3.3 / 1.0 | 3.0 / 2.8, 2.7 / 2.2, 2.8 / 2.2 |
| Native, 300 rows | 12.7 / 2.7, 10.7 / 2.0, 10.6 / 2.2 | 3.1 / 2.6, 2.8 / 2.3, 2.7 / 2.2 |
| B1, 300 rows | 26.6 / 4.0, 26.2 / 4.1, 26.3 / 4.1 | 8.8 / 5.8, 4.9 / 2.6, 4.9 / 3.0 |
| B1u, 300 rows | 11.5 / 2.0, 11.1 / 2.0, 11.4 / 2.0 | 6.0 / 4.9, 2.2 / 1.8, 2.2 / 1.9 |
| D, 30 rows | 28.4 / 4.9, 17.5 / 3.6, 17.3 / 3.5 | 34.4 / 13.1, 8.1 / 4.9, 8.1 / 4.9 |
| D, 300 rows | 388 / 34.8, 370 / 31.3, 388 / 35.9 | 382 / 54.7, 324 / 37.1, 324 / 37.4 |

**R60. Every drag pays the start and the lift that grow with the content (answers R57's first question).** At 300
rows the library's second and third drag start with a frame of 370–388 M instructions and 31–36 ms and end with
one of 324 M and 37 ms; native's are 10.7 M / 2.0 ms and 2.8 M / 2.3 ms (35x and 118x in instructions, 15x and 16x
in milliseconds, 10 pairs of 10 in every unit). So it is not first use: first use adds 11 M to a start and 26 M
to a lift at 30 rows, and at 300 rows nothing measurable to a start (388 M at the first drag and at the third)
and 57 M to a lift. From the second drag on the cost per row is 1.30 M at a start and 1.17 M at a lift
((370 − 17.5) / 270 and (324 − 8.1) / 270); the bare one-gesture page starts a drag with one finger frame's cost
(26 M at 300 rows) and lifts for 4.9 M. Each start and each lift of a 300-row page lasts two display frames at
60 Hz and four at 120 Hz, at every touch: the meter counted 73 dropped frames in the library's ten runs against
12 on native and 2 on B1. What the cost is remains R57's candidate (the `.disabled` flip over the content) until the
flip is measured alone (suites `floor2`, `floor4`).

**R61. No pure-SwiftUI way of moving the rows costs less per row (the third set's main question; R56 stands).**
With or without a geometry group, with a compositing group or a clip between the group and the transform, by a
`GeometryEffect` or by `.offset`, a moved row costs 0.078–0.085 M instructions a frame against native's 0.027 M
(2.2x native's cycles at equal cores at 300 rows). The largest difference is the geometry group itself: without
it a frame costs 13 % more at 30 rows and 2 % less at 300, and a touch-down costs less (R65). An offset is 2–4 %
dearer than the effect. So on 17.5 the per-row cost of content moved by SwiftUI is SwiftUI's, whatever is put
around the rows.

**R62. Accessibility is 0.006 M per row and frame, on native as on the floor page.** Hiding the rows from
accessibility saves 0.18 M at 30 rows and 1.72 M at 300 on the floor page, and 0.17 M and 1.72 M on the native
page. The kit's runs have accessibility on because XCUI drives them, so both pages carry it in every number of
this document; without it the gap per row is 0.076 M against 0.021 M (3.5x where the tables say 3.0x). It is no
lever: native pays the same.

**R63. Rows moved by a UIKit layer cost what native's cost: the measured bound.** B1u hosts the same rows in a
`UIHostingController` inside a UIKit view and moves that view's layer from the same SwiftUI gesture; SwiftUI
updates nothing per frame. Its finger frame is 2.29 M at 30 rows (1.01x native, 0.93x in milliseconds) and
10.93 M at 300 rows (1.14x native in instructions, 1.03x in cycles at equal cores, 0.94x in milliseconds). Its
later lifts and touch-downs are below native's (0.79x and 0.86–0.91x) and its later starts 0.75x at 30 rows and
1.04x at 300; its first touch-down and first lift of a launch are the SwiftUI gesture's first use, as on every
floor page. Per row 0.032 M against 0.027 M. So what a moved SwiftUI row costs on 17.5 is SwiftUI's update and
render of the moved subtree, not Core Animation's work and not the rows' drawing. This is a measurement in the
kit's scratch, not a proposal: a UIKit-hosted content layer is outside the non-negotiables as they stand (§5.6,
§5.7).

**R64. The transacted write is free on 17.5 (refutes R50's candidate).** B23t reads 4.04 M a frame against B23's
4.12 M (0.98x), and its starts and lifts are B23's (4.05 against 4.17 M, 2.99 against 2.99 M). So writing the
offset inside the library's `withTransaction` under a clock adds no update, and the library's 1.9 M over its bare
structure has another cause. The attribution run of §2.12, split once more by root and by AttributeGraph's own
entry points, says where the 1.9 M lies without saying why: the library's view update runs in the run-loop
observer's flush (1.66 M under `AG::Subgraph::update`) with a second, small one under the display link (0.31 M),
where the bare structure has one under the display link (1.07 M) and 0.11 M in the flush: +0.8 M; the render
that follows pulls 0.82 M against 0.61 M; and the touch event costs 2.21 M against 1.46 M, in which reading graph
values costs 0.62 M against 0.02 M (`AG::Graph::value_ref`, with `AG::AttributeID::resolve_slow` at 0.37 M
against none) beside 0.12 M of the library's own code. R50's "two graph updates per finger frame" is therefore
one update moved into the observer's flush and made 0.6 M heavier, plus the tick's 0.3 M. The fourth set
(appendix B) takes the library's wrappers one group at a time to find which of them does it.

**R65. The geometry group makes a touch-down cost more per row.** A later touch-down costs 4.5 M at 30 rows and
22.9 M at 300 on B1, 4.4 M and 14.2 M without the geometry group (0.62x at 300 rows), 5.5 M and 27.1 M on native,
6.1 M and 29.6 M on the library (1.09x native at 300 rows, 10 pairs of 10; 1.12x at 30 rows by the cells'
medians). The library needs the group (the rotation seam, `ContentLayerGroup`), and its touch-down is within
12 % of native's from the second drag on, so nothing follows from this but the number.

**What this does to the plan** (details at each stage, §5):

- Stage 4 comes first on 17.5. A start and a lift of 31–55 ms at every drag of a 300-row page are hitches a
  finger sees, and they grow with the content; the per-frame rows differ by one or two milliseconds.
- Stage 5 has no structural remedy on 17.5: the library's reach is its own 0.024 M of 0.107 M per row and frame
  (the fourth set says which wrapper), and the 0.055 M per row between the bare structure and native stays
  unless the rows are moved by UIKit (R63). §5.6's gate is reached for 17.5's finger frames; the options there
  are the user's.
- Stage 1's worth on 17.5 is the tick's own update, about 0.3 M of a 6.0 M finger frame, beside the held frame
  (R44); not the 1.84 M that R50 allowed for.

### 2.15 The size sweep on 27.0 (2026-12-27, a calm Mac)

**What ran.** Suite `size` on a private iOS 27.0 simulator, one batch, 17 cells and 11 reps: 187 runs, none left
over, 10 kept runs a cell and 10 pairs a comparison. The host's idle share had a median of 87 %. Release builds.
One drag a launch (program `n`), so every touch-down, start and lift below is a launch's first. The native page is
the full-screen one (`rel-NT-…`), as in §2.13. Rows: `scripts/cost/reference/s0-size-27p-2026-12-27-rows.tsv.gz`.

A late finger frame, M instructions on the main thread:

| Rows | Native | B1, one gesture | B23, the bare structure | D, the library | D against native | D against B23 |
|---|---|---|---|---|---|---|
| 30 | 2.51 | 2.60 | 3.07 | 4.24 | 1.69x | 1.38x |
| 300 | 6.30 | 13.21 | 14.56 | 17.06 | 2.71x | 1.17x |
| 3000 | 44.58 | | | no finger frame (R66) | | |
| Per row, 30 to 300 | 0.014 | 0.039 | 0.043 | 0.047 | | |
| 30, a `Button` and a `Toggle` a row | 2.80 | | | 5.84 | 2.09x | |
| 300, the same rows | 9.63 | | | 46.24 | 4.80x | |
| Per row with controls | 0.025 | | | 0.150 | | |

At 300 rows the early finger frames of every page run on performance cores, so they compare at equal cores:
native 2.19 M cycles and 1.28 ms, B1 3.80 M and 2.01 ms, B23 4.27 M and 2.02 ms, D 5.77 M and 2.13 ms. Later in the
pull native's frames have moved to efficiency cores and the heavier pages' have not, and the busy milliseconds of a
late frame read the same on all four (3.8–4.0 ms): the case decision 10's unit exists for.

The first start and the first lift of a launch, M instructions / busy ms of the largest frame:

| Page | Start, 30 rows | Start, 300 | Start, 3000 | Lift, 30 | Lift, 300 | Lift, 3000 |
|---|---|---|---|---|---|---|
| Native | 17.9 / 5.2 | 17.7 / 5.2 | 46.5 / 6.2 | 2.8 / 2.9 | 2.8 / 2.9 | 7.9 / 9.3 |
| B1, one gesture | 10.8 / 2.6 | 17.0 / 2.9 | | 2.4 / 2.5 | 2.4 / 2.5 | |
| B23, the bare structure | 6.9 / 1.9 | 17.5 / 3.1 | | 3.1 / 3.0 | 3.1 / 2.7 | |
| D, the library | 9.7 / 1.8 | 219 / 17.6 | 17 964 / 1036 | 9.9 / 5.2 | 232 / 32.3 | 17 847 / 1037 |
| Native, rows with controls | 10.1 / 1.7 | in the first touch (R69) | | 2.8 / 2.8 | 2.8 / 7.1 | |
| D, rows with controls | 61.9 / 10.2 | in the first touch (R69) | | 98.4 / 26.7 | 2309 / 182 | |

**R66. On 27.0 too the library's start and lift grow with the content, and faster than it (R57 holds on the
current OS).** The first start costs 9.7 M instructions at 30 rows, 219 M at 300 and 17 964 M at 3000; the first
lift 9.9, 232 and 17 847 M. In time: 1.8 ms, 17.6 ms and 1.04 s for the start, 5.2 ms, 32 ms and 1.04 s for the
lift. Native: 17.9, 17.7 and 46.5 M at the start (5–6 ms at every size) and 2.8, 2.8 and 7.9 M at the lift; the bare
structure 6.9 and 17.5 M, 3.1 and 3.1 M. From 30 to 300 rows that is 0.78 M instructions per row at the start and
0.82 M at the lift (17.5: 1.30 and 1.17 M); from 300 to 3000 rows 6.6 M per row, 82 times the cost for ten times
the rows (17.5: 150 times). At 3000 rows nothing follows the finger: the frame after the slop lasts a second, the
pull is over when it ends, and the lift freezes the page for another second. Native draws a frame every 5–6 ms
there (44.5 M instructions each) and drops 13 frames in ten runs, the library 23 of the few it draws; at 300 rows
the library drops 35 and native none.
So the edges are the library's largest cost on long content on both OS lines, not a 17.5 matter. Whether every drag
pays them on 27.0 is the three-drag cell of `floor3s` (17.5: yes, R60); what they are is the suite `edge` (the
library page, the gates' flip whole and by halves, at 300 rows, sampled), which runs next on 27.0 because SwiftUI's
symbols are named there. (Read since, §2.16: every drag pays them; they are an environment write above the rows;
two thirds of them at 300 rows and nearly all at 3000 is accessibility work that only a session with an
accessibility client does, which every run of this kit is. The times above are such a session's.)

**R67. The cost per row of a finger frame on 27.0: native 0.014 M instructions, the bare page 0.039 M, the library
0.047 M. The floor fails on long content on the current OS too (corrects §5.6's reading for 27.0, which was made at
30 rows).** At 30 rows a late frame of the one-gesture page is at native (1.04x in instructions; an early one 1.19x
in instructions and 0.94x in cycles). At 300 rows a late frame of it costs 2.10x native's instructions, the bare
structure's 2.31x and the library's 2.71x (10 pairs of 10 each). In the early
frames, which every page runs on performance cores, the one-gesture page costs 1.74x native's cycles and 1.57x its
milliseconds, the bare structure 1.95x and 1.58x, the library 2.63x and 1.66x. A row that SwiftUI moves under an
effect costs 2.8 times a row that UIKit's scroll view moves, as on 17.5 (3.0 times), and nine tenths of the
library's cost per row is its bare structure's (17.5: three quarters). The library's own share is 0.005 M a row
(17.5: 0.024 M). With a `Button` and a `Toggle` in each row the library's cost per row is six times native's (0.150
against 0.025 M): a finger frame of 46 M instructions and 5.3 ms at 300 rows against 9.6 M and 1.9 ms.
The milliseconds understate these ratios twice over: by the mix of cores late in the pull, and on the performance
cores too, where the early frames above spend 1.7, 1.9, 2.1 and 2.7 M cycles per busy millisecond on native, B1,
B23 and D (the core's clock follows the load, R11, or a lighter frame waits for more of its busy time). Cycles and
instructions are the units that compare.

**R68. Clock frames at equal content (corrects R24, which set a 30-row floor page against native's 60-row page).**
At 60 rows the bare stepped spring (B4) costs 2.67 M instructions and 1.95 ms a frame; native's deceleration frame
over 60 rows 1.56 M and 1.93 ms (§2.7); the library's 3.87 M and 2.90 ms. So a stepped clock frame's floor is 1.71x
native in instructions and equal to it in milliseconds, not at native in both: a moved row costs a clock frame what
it costs a finger frame (0.035 M a row from 30 to 60 rows). Sampling in the clock's closure (B5, variant C) saves
4 % (2.57 M, 1.85 ms). The SwiftUI-animated effect (B6, variant A) halves the frame: 1.34 M and 0.84 ms, 0.86x
native's instructions and 0.44x its milliseconds, the only clock frame below native at equal content.

**R69. With controls in the rows, the first touch of a 300-row page is one frame of 0.95 s on both pages.** The
frame of the first touch-down and slop costs 13 350 M instructions and 943–952 ms on the native page and 13 402 M
and 957 ms on the library's (at 30 rows 192 M / 16 ms and 241 M / 26 ms: 70 times for ten times the rows). It is
the platform's, the same on both pages, and not attributed yet: the second set's sampled cells on 27.0 hold both
pages with these rows. XCUI has accessibility switched on, which may be part of it (R28). What is the library's own
there: its finger frames (4.8x native) and its first lift, 2309 M instructions and 182 ms against native's 2.8 M
and 7 ms. Its first start cannot be read apart: it lies inside the first touch's frame.

**R70. The first touch-down grows with the rows on every page; the library's excess over native does not.**
Native 24.9, 62.5 and 469 M instructions at 30, 300 and 3000 rows (0.14–0.15 M a row; 2.6, 5.1 and 34 ms), the
one-gesture page 65 and 85 M, the library 94.5, 143 and 530 M (14, 19 and 52 ms): 3.8x, 2.3x and 1.13x native. The
library's 60–80 M over native are R27's first use at every size.

**Smaller readings.** A held finger costs 0.57 M on the library page and 0.59–0.63 M on native at every size.
A late frame's 95th percentile follows its median on every page (D 19.1 M at 300 rows against 17.1 M).

**What this does to the plan** (details at each stage, §5):

- Stage 4 comes first on both OS lines. At 300 rows a drag on the current OS begins with a frame of 17.6 ms and ends
  with one of 32 ms; at 3000 rows with a second each.
- §5.6's gate is reached for finger frames on long content on 27.0 as on 17.5: per row the bare structure costs
  2.8 to 3 times native on both. Decision 12 is therefore not about one OS line. The two measured bounds for rows
  moved by UIKit (B1u, and BN through SwiftUI's own scroll view) run on 27.0 with the suites `floor3s` and
  `floor5`.
- Stage 5's reach by library changes is 0.005 M of 0.047 M a row on 27.0 with plain rows, and most of 0.150 M a row
  when the rows hold controls (native 0.025 M): what the library adds per control and frame is the stage's first
  question on this OS.
- Stage 3: at equal content variant A is the only clock variant below native; variant C buys 4 %.

### 2.16 The start and the lift at 300 rows on 27.0, attributed (2026-12-27, a calm Mac)

**What ran.** Suite `edge` on a private iOS 27.0 simulator, put at the head of the queue after §2.15: 12 cells and
5 reps, 60 runs, none left over, 4 kept runs a cell, all valid. The host's idle share had a median of 89 %. Release
builds, three drags a launch (program `n3`), sampled at 4000 Hz. The cells are 12 of the fourth set's: the native
page in the safe area and the library page at 300 rows, and the bare one-gesture page with the library's edge
writes (BW0) to which the gates' flip is added whole (BF), its `.disabled` half alone (BFd), its hit-testing half
alone (BFh), or a custom environment key that no view reads in the flip's place (BFe); each of the five on plain
rows and on rows with a `Button` and a `Toggle`. Rows: `scripts/cost/reference/s0-edge-27p-2026-12-27-rows.tsv.gz`;
the raw files of the seven plain-row cells: `s0-edge-27p-2026-12-27.tar.gz` beside it.

The start and the lift of each of the three drags, 300 plain rows, M instructions of the largest frame:

| Page | Start, drag 1 / 2 / 3 | Lift, drag 1 / 2 / 3 | Second drag, ms: start / lift |
|---|---|---|---|
| Native | 18.3 / 5.9 / 5.9 | 3.0 / 2.5 / 2.5 | 0.9 / 2.1 |
| BW0, no flip | 23.1 / 15.4 / 15.3 | 14.8 / 14.6 / 14.7 | 1.8 / 7.7 |
| BFh, the hit-testing gate alone | 23.2 / 15.5 / 15.4 | 14.9 / 14.7 / 14.7 | |
| BFd, `.disabled` alone | 118.6 / 111.0 / 110.7 | 110.5 / 110.6 / 110.6 | |
| BFe, a custom environment key | 118.7 / 110.9 / 110.7 | 110.9 / 110.8 / 110.5 | |
| BF, both gates | 118.9 / 111.0 / 110.9 | 111.1 / 111.0 / 110.7 | 8.9 / 26.5 |
| D, the library | 221.1 / 220.8 / 219.3 | 232.5 / 232.4 / 232.4 | 14.6 / 32.6 |

(The lifts run on efficiency cores on every page, so their milliseconds are those cores'; the starts run on
performance cores.)

Where a start's and a lift's instructions go, second and third drag, M per occurrence over all its frames
(`attrw.py`, each stack sample weighted by its frame's instructions):

| | Native | BW0 | BFh | BF | D |
|---|---|---|---|---|---|
| Start, all | 27.5 | 53.4 | 55.1 | 147.5 | 291.9 |
| accessibility attachments | 0.3 | 0.0 | 0.3 | 62.5 | 189.2 |
| environment fan-out | 0.2 | 0.5 | 0.2 | 19.0 | 17.9 |
| graph updates, transactions | 13.4 | 22.3 | 22.9 | 28.7 | 29.1 |
| display list, render, commit | 1.4 | 22.1 | 22.0 | 25.5 | 28.3 |
| Lift, all | 4.6 | 17.4 | 17.5 | 113.4 | 248.8 |
| accessibility attachments | 0.3 | 0.7 | 0.3 | 54.8 | 168.3 |
| environment fan-out | 0.0 | 0.0 | 0.2 | 22.7 | 36.3 |
| graph updates, transactions | 1.1 | 7.9 | 8.5 | 22.8 | 17.6 |
| observation | 0.0 | 0.1 | 0.1 | 0.2 | 7.4 |

A phase's sum holds the frames beside its dearest one (a start's has about four ordinary finger frames), so it is
larger than the first table's figure.

**R71. Every drag pays the start and the lift on 27.0 too (answers §8's row; R60 on 17.5).** 219–221 M
instructions at each of the three starts and 232 M at each of the three lifts, against native's 5.9 and 2.5 M from
the second drag on: 37 and 93 to 95 times. In time, with the sampler running: 14.6 ms and 32.6 ms against 0.9 and
2.1 ms.

**R72. The mechanism is an environment change above the rows; which key does not matter, and the hit-testing gate
is free.** The flip adds 96 M to each start and each lift of the bare page (BF against BW0). Its `.disabled` half
alone is all of it (BFd equals BF within 0.5 %), a custom environment key that no view reads costs the same (BFe),
and the hit-testing half alone costs nothing (BFh equals BW0 within 1.2 %, with no attachment and no fan-out in its
samples). So D11's `.disabled` is dear as an environment write, not for what disabling does to plain rows.

**R73. Two thirds of the library's start and lift is accessibility work, done only with an accessibility client
attached, and XCUI is one.** 189 M of a start's 292 M (65 %) and 168 M of a lift's 249 M (68 %) are one call
chain: `AccessibilityViewGraph.needsUpdate(graph:)` → `PropertiesTransform.updateValue()` →
`AccessibilityViewModifierAccessor.updatedAttachment(modifier:for:nodes:atIndex:)` → `AccessibilityGestureModifier`
`.updatedAttachment(for:nodes:atIndex:)` → `.initialAttachment(for:)`. SwiftUI gives the accessibility nodes below
a gesture modifier an attachment for that gesture, and derives it again for every node when the environment above
them changes. The bare flip page has 62.5 and 54.8 M of it (42 and 48 %), and without the flip there is none (BW0,
BFh: at most 0.7 M). The library has 3.03 and 3.07 times the bare page's: the bare page has one gesture modifier
above its rows and the library three (the catch observer and the pan of `PanGestureAdapter`, attached
separately in its default mode, and the pinch of `PinchGestureAttach`). That reading of the factor is
checked by the sixth set (BF2, BF3: the flip under two and three gestures).
Inside the attachment's update the samples are copies of each node's `AccessibilityAttachment?` and lookups of each
node's visibility (`AccessibilityProperties.visibility`, `resolvesToHidden`): each node's update walks the nodes,
which is where the square comes from.
A user without an assistive technology has no accessibility client, and SwiftUI then keeps no attachments (R29):
VoiceOver, Switch Control, Voice Control and Full Keyboard Access users have one, and so has every UI test.

**R74. The part that grows with the square of the rows is this one.** The leaf functions of the chain walk the
node list for each node (`AccessibilityProperties.index(of:)`, `find(_:key:filter:)`,
`AccessibilityProperties.visibility`, `resolvesToHidden`). In numbers: the library's attachments cost 2.5–2.7 M an
edge at 30 rows (R30) and 168–189 M at 300, which fits 0.03 M per row and 0.0019 M per pair of rows; the totals of
R66's three sizes fit 4 M and 0.13 M per row and 0.0020 M per pair of rows. The same square term from two routes:
it is the attachments', 0.0006 M per pair of rows and gesture modifier (the bare page's 62 M at 300 rows is 0.0007
M). At 3000 rows it makes about 17 000 of the start's 17 964 M. So the frames of a second at 3000 rows (R66, and
R57 on 17.5 if the mechanism is the same there) are the cost of a drag's edge **with an accessibility client**;
without one the fit leaves 0.13 M per row, about 40 M at 300 rows and 400 M at 3000.
That last figure is an estimate. XCUI cannot drive the app without being an accessibility client, so no lane of
this kit measures an edge without one. The sixth set measures the nearest thing under XCUI, the same pages with the
rows hidden from accessibility (suite `edge2`: BFa, BF3a, the library page Za, at 300 and 3000 rows); a run without
any client needs another touch source.
(Run since by hand, §2.17: the dearest frame of a start and of a lift is 23–25 and 33 M at 300 rows and 597–666 and
566 M at 3000. The fit's 40 M was high at 300 rows and its 400 M low at 3000.)

**R75. What a start and a lift cost beside the attachments.** At 300 rows the start's dearest frame keeps 33–43 M
of its 221 M (the fit gives 43 M; the phase's 292 M less the attachments and four ordinary finger frames gives
33 M), against the bare page's 15 M and native's 6 M. The lift's keeps 64–81 M of its 232 M (the frame, or the
phase, less the attachments), against 15 M and 2.5 M. Of the lift: the environment fan-out 36 M (0.12 M a row; the
flip page has 23 M, the start of both 18–19 M), graph updates 18 M, observation 7 M: R30's items, read at 30 rows
there, at ten times the rows here. These are paid by every user, and the lift is the larger of the two.
(Corrected by §2.17, R78: measured without a client the start's dearest frame is 22.6–24.5 M and the lift's 33.1 M.
The figures of this paragraph were too high, because a part of what a client costs lies outside the attachment
chain: the flip page's edge is 23 M without a client where the samples left 33–41 M beside the attachments.)

**R76. With controls in the rows the dearest frame is the platform's hit test, at every drag (attributes R69).**
On the bare page with 300 rows of a `Button` and a `Toggle` and no flip (BW0 with controls) the start of the second
and of the third drag costs 9 000–10 100 M instructions (the first: 5 200 M), and 97 % of it is one call chain:
`-[UIGestureEnvironment _updateForEvent:window:]` → `-[_UIFlexInteractionPanGestureRecognizer
touchesBegan:withEvent:]` → `-[UIGestureRecognizer _shouldBegin]` → `PlatformHitTestingManager.hitTest(…)` →
`uncachedResponderBasedHitTest` → `ViewResponder.hitTest(globalPoints:…)` →
`GestureResponder.containsGlobalPoints` → `MultiViewResponder` and
`ContentShapeResponder.containsGlobalPoints`: SwiftUI's responder-based hit test, asked by a system gesture
recognizer of UIKit's, walking the 600 gesture responders. R69's first-touch frame of 0.95 s, the same on the
native page (13 350 M), is this by its size; the sixth set samples the native page with these rows and three drags
(`rel-NT-nhc300`), which says whether native pays it at every drag. 17.5 does not have it (§2.13: native's first
start with the same rows costs 37 M). It is not the library's, and both pages carry it.
With these rows the flip costs more per row: a lift of 1 210 M on the flip page against 36 M without the flip, of
which attachments 503 M, the fan-out 249 M, graph updates 297 M, bodies and layout 55 M; a custom key 861 M, so
350 M is what `.disabled` itself does to 600 controls; the hit-testing gate alone 41 M.

**What this does to the plan** (details at Stage 4, §5.4):

- Stage 4's first item has its name: no environment change above the content at a drag's start and lift. Its cost
  has two parts. The fan-out proper, 18–36 M at 300 plain rows and linear in the rows, which every user pays. And
  the accessibility attachments, 168–189 M at 300 rows and quadratic in the rows, which a session with an
  accessibility client pays. Removing the write removes both, on plain rows and on rows with controls.
- The hit-testing gate is free, so D11's hit-testing half can stay as it is. What its `.disabled` half is for (a
  `Button` under the finger is cancelled when a drag is recognized) has to be had without an environment write:
  decision 5, the user's, now with these numbers.
- The square term is SwiftUI's, per gesture modifier above the content: three in the library. Fewer SwiftUI gesture
  modifiers above the content would cut what any environment change of the app's own costs there with an
  accessibility client (a colour-scheme change, the app's own `.disabled`): a note for Stage 4, not a proposal.
- §2.15's R66 stands as measured and needs its condition stated: the kit's start and lift rows are those of a
  session with an accessibility client. The verdict needs both readings; native pays nothing at an edge in either.
- §2.17 is the second reading, taken by hand, and replaces the estimates of R74 and R75.

### 2.17 The start and the lift without an accessibility client (27.0, 2026-12-27, driven by hand)

**What ran.** XCUI is an accessibility client, so no lane of the kit runs without one (R74). For this run the chain
was held (a hold step took the UI lane lock), a private iOS 27.0 simulator was made as the lanes make theirs, the
Release app of §2.16's run was started by `simctl launch` with the UI test's own arguments, and the three drags of
`n3` were sent as touch paths through the simulator's HID by the desktop app's simulator tool: 310 pt in 1.04 s, a
hold of 0.6 s, the lift, 64 points a drag. No test runner, no XCUI, nothing that reads the accessibility tree. Each
run's own log proves the condition: `AX start=1 end=1` (accessibility images loaded in the process; under XCUI 3 at
the start and 70 at the end). 15 runs: a warm-up, two each of the native page, BW0, BF and the library page at 300
rows and of the native and the library page at 3000 rows, and one sampled run of the library page at each size. The
host's idle share was 83–99 %. Rows: `scripts/cost/reference/s0-noax-27-2026-12-27-rows.tsv.gz`; the raw log, the
two sample files and the resolved names: `s0-noax-27-2026-12-27.tar.gz` beside it. The procedure and its scripts:
`scripts/cost/README.md`, "A run without an accessibility client".

Its limits, stated once.

- Two runs a cell. The instruction counts repeat within 1 % from run to run and are read as such. There is no sign
  test, and the milliseconds are noted, not judged (the frames ran on both kinds of core).
- Each drag is a tool call of its own, so 14–16 s pass between two drags (2.4 s under XCUI).
- The tool's hold is a pause without events, and UIKit's scroll view then decelerates as it does after any such
  pause (D49); the library rests. Native's frames cost 4.75 M each for 1.4 s after each lift (42.5 M at 3000 rows),
  the cost and the duration of a fling at 300 pt/s; its offset was not recorded. So native's lift row here is a
  fling frame, and the library's lift is set against native's lift at rest under XCUI, 2.5 M.

300 plain rows, M instructions of the largest frame; in brackets §2.16's figure under XCUI for the second and the
third drag:

| Page | Start, drag 1 / 2 / 3 | Lift, drag 1 / 2 / 3 | Finger frame |
|---|---|---|---|
| Native | 14.2 / 5.8 / 6.0 [5.9] | fling frames, 4.75 [at rest 2.5] | 5.7 [5.9] |
| BW0, no flip | 18.8 / 15.1 / 15.2 [15.3] | 13.6 / 13.5 / 13.6 [14.6] | 13.3 [13.3] |
| BF, both gates | 49.1 / 38.4 / 38.8 [111] | 36.8 / 36.7 / 36.8 [111] | 13.3 [13.3] |
| D, the library | 52.5 / 24.5 / 22.6 [220] | 48.0 / 33.1 / 33.1 [232] | 16.9 [17.1] |

Frame by frame, second and third drag. The library's start is two frames of 22–25 M, then finger frames of
16.9–18.9 M. Its lift is two frames, 15.2 M and 32.9–33.3 M (7.2–7.5 ms and 7.0–9.2 ms, on efficiency cores after
the hold), then rest. The flip page's start and lift are one frame each, and so are the bare page's.

**R77. Without an accessibility client the attachments are not there, and the library's start and lift cost a tenth
and a seventh of what they cost under XCUI.** The sampled run has no sample in R73's attachment chain at any start
and one of 170 at the lifts (in the check itself, `AccessibilityViewGraph.needsUpdate`). The start's dearest frame
is 22.6–24.5 M instructions against 220 M, the lift's 33.1 M against 232 M: the client's share of those frames is
89 % and 86 %. That is more than the two thirds which the samples put under the attachment chain (R73), so a part
of what a client costs lies outside that chain. The finger frame does not change (16.9 against 17.1 M; BW0, BF and
native alike), and neither do the edges of the bare page without the flip: a client costs at the edges of a drag,
where the environment changes.

**R78. What every user pays at an edge (replaces R75's estimate, which was too high).** The flip costs the bare
page 23.3 M at each start and each lift (BF less BW0: 0.078 M a row), against 96 M under XCUI. The library's start
is 47 M in two frames, 13 M more than two finger frames. Its lift is 48 M in two frames, against the bare page's
15 M (1.8 and 13.5 M) and native's 2.5 M at rest. Sampled, a lift's 50 M is the environment fan-out 16.6 M, graph
updates 11.6 M, the observation's notifications 7.3 M, the display list and the commit 5.3 M, gesture machinery
4.2 M; a start has the same fan-out, 16.0 M. Against native the dearest frame of a start is 3.8 to 4.2 times
(22.6–24.5 against 5.8–6.0 M) and that of a lift 13 times (33.1 against 2.5 M). So both rows fail by §4's rule
without a client as well. The excess over native is 17–19 M at a start and 31 M at a lift, where under XCUI it was
214 and 230 M.

**R79. At 3000 rows there is no frozen second without a client.** Two runs a page:

| 3000 plain rows | Native | D, the library | D under XCUI (R66) |
|---|---|---|---|
| First touch and start | 452 M (52 ms), then 248 M (34 ms) | 1 084 M, one frame of 123 ms | 17 964 M, 1 036 ms |
| A later start, dearest frame | 43.6–45.5 M (5.9–6.9 ms) | 597–666 M (51–64 ms) | not measured (one drag a launch) |
| Finger frame | 43.5 M (5.2–5.3 ms) | 258.5 M (17.7–18.1 ms) | not measurable (the start held the pull) |
| Lift | fling frames, 42.5 M | 566 M, one frame of 76–82 ms | 17 847 M, 1 037 ms |

The first two or three frames of a later drag cost 480–790 M each. Sampled, a lift's 568 M is the fan-out 193 M,
the observation's notifications 120 M, graph updates 102 M, the display list and the commit 98 M, gesture machinery
42 M: 11.4 times the lift at 300 rows for ten times the rows. So without a client the edge is close to linear in
the rows (0.19 M a row at the lift), as R74 took it to be, and about 17 000 of the 17 964 M under XCUI are the
client's.

**R80. The library's finger frame grows faster than the rows on 27.0, and the call that grows is SwiftUI's own.**
This is the first reading of the library's finger frame at 3000 rows: under XCUI the start's frame of a second
swallowed the pull. 258.5 M against native's 43.5 M is 5.9 times, and 4.4 times in cycles at equal cores (71
against 16 M, both pages on performance cores). A frame takes 17.7 ms, more than one refresh of a 60 Hz display,
and the two runs dropped 65 frames against native's 6. Per row: 0.047 M up to 300 rows (R67) and 0.090 M between
300 and 3000. Three callees grow faster than the rows (sampled, M per frame at 300 and at 3000 rows):

| Callee | 300 rows | 3000 rows | Growth for ten times the rows |
|---|---|---|---|
| `CA::Layer::insert_sublayer` | 0.96 | 75.3 | 78x |
| `AG::Graph::propagate_dirty` | 0.87 | 37.0 | 43x |
| `CA::Transaction::commit` | 0.45 | 23.4 | 52x |
| The rest of the frame | 15.2 | 149.5 | 9.8x |

The three are 136 M of the sampled frame's 285 M, and the rest is 0.050 M a row at both sizes. The first is called
by `DisplayList.ViewUpdater.updateItemView(container:from:localState:)`: in every frame SwiftUI's display-list
updater puts every row's layer back at its index with `-[CALayer insertSublayer:atIndex:]`, and one such call costs
in proportion to the number of sublayers (the samples are in the call's own body). It is not the library's. Under
XCUI at 300 rows the bare page has the same call for 0.67 M a frame, the flip page for 0.65 M, the library for
0.66 M, native not at all (§2.16's samples). So the floor of a page that moves its rows by an effect above them is
expected to grow with the square of the rows on 27.0. The sixth set has the bare page at 3000 rows, sampled
(`edge2`: `rel-BW0r3000`), which measures it; what makes the dirty propagation and the commit grow is not read yet.

**What this does to the plan.**

- R74's and R75's estimates are replaced by R77 to R79. §1, §5.4, §8, §9 and §10 carry the measured figures.
- Stage 4's first item (no environment write above the content at a drag's edges) is worth about 23 M
  instructions an edge at 300 rows to a user without an assistive technology: half of a lift, 1.4 finger frames.
  At 3000 rows it is about a third of a lift. To a session with an accessibility client it is nine tenths of both
  edges, and all of the frames of a second. It stays Stage 4's first item.
- On long content the finger frame is the larger cost for the common user: at 3000 rows a drag of 62 frames spends
  16 000 M in finger frames and 1 600–2 100 M at its two edges. That is the floor's question (decision 12), which
  R80 sharpens for 27.0.
- §4's start and lift rows need both readings, with a client and without. A run driven by hand is the one
  instrument for the second; it has been run on 27.0 only.

### 2.18 The fifth set of floor pages on 17.5 (2026-12-27, a calm Mac): both bounds for rows that UIKit moves, and the library by mask

**What ran.** Suite `floor5` on a private iOS 17.5 simulator: 27 cells and 7 reps, 189 runs, none left over, 6 kept
runs a cell, all valid. The host's idle share had a median of 92 %. Release builds, three drags a launch, sampled at
4000 Hz (the two clock cells: program `t`). Rows: `scripts/cost/reference/s0-floor5-175-2026-12-27-rows.tsv.gz`;
the samples of the six 300-row cells of the table by root: `s0-floor5-175-2026-12-27.tar.gz` beside it.
The pages (appendix B): **BN**, the rows in SwiftUI's own `ScrollView` with scrolling off, moved from the page's one
drag gesture through a scroll reader; **B1u**, the rows hosted in a UIKit view and moved by its layer (the third
set's bound, R63); each against the bare page B1 and native at 30 and 300 rows. BN under the library's bare
structure (BN23) and under the stepped clock (BN4). Rows whose background does not read the safe area, on the native
page (B0e) and on BN (BNe). And **Z**, the library through its public API in the floor pages' frame, its optional
parts by mask: 0 the smallest configuration, 1 with the scroll indicators, 3 with the default scroll anchor too, 7
with the refresher too (the demo's page D), 16 rows whose background does not read the safe area.
Each page's notes say that it moved as meant: BN's content stood 310 pt apart at successive lifts
(`floor.scroll.y1 / y2 / y3` = 251 / −59 / 251), and B1u's hosted view had the rows' size (381 × 15 000 at 300 rows).

A finger frame of the second and third drag (the median frame): M instructions and milliseconds; at 300 rows also
M cycles of the frames on performance cores:

| Page | 30 rows | 300 rows | M per row | 300 rows against native: instructions, ms, cycles |
|---|---|---|---|---|
| Native | 2.36 M, 1.40 ms | 9.74 M, 2.08 ms, 2.86 | 0.027 | |
| B0e: native, plain rows | | 9.77 M, 2.16 ms, 2.85 | | 1.00x, 1.04x, 1.00x |
| B1u: rows moved by a UIKit layer | 2.38 M, 1.66 ms | 11.05 M, 1.94 ms, 2.97 | 0.032 | 1.13x, 0.93x, 1.04x |
| BN: rows in SwiftUI's `ScrollView`, moved through a reader | 2.91 M, 1.67 ms | 14.33 M, 2.36 ms, 4.03 | 0.042 | 1.47x, 1.13x, 1.41x |
| BN23: BN under the observer and the clock | 3.28 M | 15.19 M | 0.044 | 1.56x |
| Z, mask 16: the library, plain rows | 3.95 M, 2.33 ms | 19.68 M, 3.39 ms, 5.54 | 0.058 | 2.02x, 1.63x, 1.94x |
| B1: the bare page | 3.96 M, 1.87 ms | 26.09 M, 2.89 ms, 6.75 | 0.082 | 2.68x, 1.39x, 2.36x |
| Z, mask 0: the library, the demo's rows | 5.54 M, 2.42 ms | 34.56 M, 3.86 ms, 9.14 | 0.107 | 3.55x, 1.86x, 3.20x |
| D: the demo's page | 6.15 M, 2.49 ms | 35.05 M, 3.96 ms, 9.30 | 0.107 | 3.60x, 1.90x, 3.25x |

By run-loop root at 300 rows (`roots.py`, M per frame; 17.5 has no names for SwiftUI's functions, §2.12):

| | Native | B1u | BN | Z, mask 16 | B1 | Z, mask 0 |
|---|---|---|---|---|---|---|
| The commit (SwiftUI's layout pass) | 5.40 | 9.01 | 3.63 | 0.00 | 20.41 | 0.00 |
| The transaction flush (`observer`) | 0.07 | 0.01 | 0.03 | 3.10 | 1.51 | 15.84 |
| The display link | 0.36 | 0.28 | 0.66 | 10.66 | 0.06 | 12.34 |
| The event | 3.63 | 1.73 | 9.80 | 5.53 | 4.20 | 6.00 |
| Under a graph update, any root | 6.45 | 6.72 | 11.34 | 11.92 | 18.91 | 25.70 |
| Under a graph update, in the event | 1.08 | 0.41 | 7.90 | 3.91 | 2.69 | 4.06 |

**R81. Rows moved by a UIKit layer cost native's (R63, now in one lane with BN).** 1.01x native's instructions at
30 rows and 1.13x at 300, 0.93x in milliseconds and 1.04x in cycles; its start is 0.74x to 1.06x native's and its
lift 0.80x to 0.87x. By the sign test as coded the finger frame at 300 rows still fails in instructions (6 of 6
runs above native, by 13 %): decision 8's question. Its frame is not one layer change. 9.0 M of it is the hosted
rows' layout pass in the commit (native: 5.4 M), so on 17.5 a cost per row stays even when UIKit moves the rows,
about 0.03 M a row on both pages.

**R82. Rows in SwiftUI's own `ScrollView`, moved through a scroll reader, halve the bare page's frame and stay
above native.** 1.23x native's instructions at 30 rows and 1.47x at 300 (1.13x to 1.25x in milliseconds, 1.41x in
cycles); against the bare page 0.73x and 0.55x. Per row 0.042 M, against native's 0.027 M and the bare page's
0.082 M. Its excess over native is in the event: 9.8 M against 3.6 M, of which 7.9 M under a graph update. The
reader's `scrollTo`, called from the gesture, runs an update of its own at every event; the commit is smaller than
native's (3.6 against 5.4 M). So the excess belongs to this way of driving the scroll view, not to the rows being
in one. Its lift at 300 rows is 10.1 M (native 2.7 M). A stepped clock frame at 60 rows through the same mover is
2.59 M against the bare clock page's 4.79 M (0.54x). A bound, not a proposal: decision 12 lists what a real scroll
view brings with it.

**R83. On 17.5 the rows' background is 43 % of the library's finger frame at 300 rows (R51's second item,
weighed).** With rows whose background does not read the safe area (`ignoresSafeAreaEdges: []`) the library reads
19.68 M where it reads 34.56 M with the demo's rows (0.57x), and 3.95 against 5.54 M at 30 rows: 0.049 M per row
and frame of its 0.107 M. What shrinks is the transaction flush, 15.8 to 3.1 M. The native page pays nothing for
the same rows (B0e 9.77 against 9.74 M) and neither does BN (BNe equals BN): a scroll view ends its content's
safe-area chain at itself, and under an effect every row's background resolves the safe area again through the
transform that moves. The demo's rows use `background(_ style:)`, whose default ignores every safe-area edge, as
most app rows do. With plain rows the library is at 2.02x native's instructions at 300 rows (1.63x in milliseconds,
1.94x in cycles) and below the bare page with the demo's rows (19.68 against 26.09 M).
So the bare page's figure, the floor of §2.11 to §2.14, is the floor for rows of the demo's kind, and how much of
it is this resolution has not been measured: the bare page with plain rows (B1e) is in the fourth set, which has
not run. If it loses what the library loses, it stands at about 11 M at 300 rows, where B1u stands. That is an
expectation; the suite `rowsbg` below measures it.

**R84. The library's optional parts cost little per frame at 30 rows.** The scroll indicators add 0.59 M to a
finger frame (1.11x) and 1.2 M to a start; with them the lift's dearest frame is 8.4 M where the smallest
configuration's is 15.2 M (not read further). The default scroll anchor and the refresher add nothing that the sign
test finds, and the demo's page equals mask 7. The smallest configuration against the floor page of the same
structure (B23t) is 1.33x a finger frame, 1.4 M more at 30 rows and 8.6 M more at 300: the fourth set's bisect
(`floor4`).

**R85. The start and the lift on 17.5 do not depend on the rows' background.** 371 and 367 M with plain rows
against 384 and 369 M (the library at 300 rows; native 11–15 and 2.7–2.9 M). These are a session's with an
accessibility client (§2.17); 17.5 has not been run by hand.

**What this does to the plan.**

- Decision 12 has both bounds on 17.5: rows moved by a UIKit layer 1.13x native's instructions at 300 rows (below
  native in milliseconds), rows in SwiftUI's own scroll view moved through a reader 1.47x.
- It may have a third candidate, which needs no UIKit code and no scroll reader: end the content's safe-area chain
  where a scroll view ends it. R83 says what that is worth to the library as it stands, 43 % of a finger frame at
  300 rows on 17.5. A first suspect is in the library's own viewport: its `.ignoresSafeArea` above the effect
  consumes the edges of the scroll axis only (`contentInsetAdjustmentBehavior.automatic`: top and bottom for a
  vertical view, `ZTronScrollView.swift:182`), and a row's default background ignores all four, so the two edges
  left may be what every row resolves through the moving transform, in portrait for an inset of zero. A suspect,
  not a finding: nothing has measured it.
- The seventh set asks by experiment (suite `rowsbg`, 30 cells, queued first on both OS lines; appendix B):
  - the bare page with plain rows (B1e), which is the cost with nothing to resolve;
  - the bare page with every safe-area edge consumed above the effect and the rows kept in place by a plain padding
    (B1j), against the scroll axis' edges only (B1i);
  - the library itself with its viewport consuming every edge (Z mask 96: its own state object with
    `contentInsetAdjustmentBehavior = .always`, against mask 64, the state object alone); in portrait the layout
    is the same;
  - the bare page's rows and effect inside a `ScrollView` that cannot scroll (B1y): a public view that ends the
    chain, scrolling off by `scrollDisabled` (iOS 16; what does it on iOS 15 is open);
  - the rows in such a scroll view as tall as they are, moved whole by the effect (B1w), and that inside a second
    inert scroll view (B1z): whether SwiftUI then moves one layer where it moves every row's. B1w alone may not
    move its rows at all: SwiftUI resolves a safe area through an effect, and a scroll view turns its safe area
    into content insets;
  - two render-only moves as bounds: the effect ignored by layout (B1b: no safe area, responder or coordinate space
    follows the move, so a touch would land where the rows were laid out) and a visual effect's offset (B1x);
  - both bounds for rows that UIKit moves beside them, and the main cells at 3000 rows for R80's question.

  Each new page says where its rows are drawn after every lift (`NOTE floor.drawn.y<lift>`, read from the layer
  tree outside the lift's frames), so that a page whose rows did not move, or that draws fewer rows, cannot pass
  for a cheap one.
- Stage 5's list (R51) has its first weight. Nothing is proposed from it before the seventh set is read.

### 2.19 The sixth set on 27.0 (2026-12-27, a calm Mac, XCUI sessions): the flip per gesture modifier, rows hidden from accessibility, 3000 rows

**What ran.** Suite `edge2` on a private iOS 27.0 simulator: 21 cells and 5 reps, 105 runs, none left over, 4 kept
runs a cell; the host's idle share was never below 64 % in a run. Release builds, three drags a launch, sampled at
4000 Hz. Every run has an accessibility client (`AX start=3 end=70`): these are XCUI sessions, to be read beside
§2.17. Rows: `scripts/cost/reference/s0-edge2-27p-2026-12-27-rows.tsv.gz`; the samples of the eight edge cells and
of the bare page at 3000 rows: `s0-edge2-27p-2026-12-27.tar.gz` beside it.
The pages (appendix B): the flip page BF (the bare page with the library's edge writes and D11's `.disabled` flip,
one gesture modifier above the rows) under two and three gesture modifiers (BF2, BF3); three gesture modifiers
without a flip (BW3g); the flip with the rows hidden from accessibility under one and three modifiers (BFa, BF3a);
the library with hidden rows (Za); the bare page, the flip page and the library at 3000 rows; the native and the
library page on rows with a `Button` and a `Toggle`.
The native page at 3000 rows fits two drags in the meter's 24 s window (XCUI takes about 10 s before each gesture
on that page), so its runs are read for their first two drags (`COST_PARTIAL=1`, a new switch of `phases.py`;
without it the tool reproduces the lane's own table line for line).

The start and the lift of the second and third drag at 300 rows: the dearest frame in M instructions and
milliseconds, and the accessibility attachments from the samples, summed over the edge's frames:

| Page | Gesture modifiers above the rows | Start | Lift | Attachments, start / lift |
|---|---|---|---|---|
| Native | | 5.9 M, 0.8 ms | 2.5 M, 3.0–3.6 ms | |
| BW0: the bare page with the edge writes, no flip | 1 | 15.3–15.4 M, 1.8 ms | 14.5 M, 5.8–6.5 ms | 0.0 / 0.5 M |
| BW3g: no flip | 3 | 15.9–16.0 M, 1.8–1.9 ms | 14.6 M, 7.2–7.3 ms | 0.0 / 0.9 M |
| BF: the flip | 1 | 110.9–111.4 M, 8.6–9.0 ms | 110.9–111.0 M, 24.6–26.8 ms | 61.2 / 55.0 M |
| BF2 | 2 | 172.2–172.4 M, 12.2–12.8 ms | 171.2–172.0 M, 20.0–32.5 ms | 121.5 / 108.6 M |
| BF3 | 3 | 233.4–233.5 M, 16.6 ms | 232.5–232.8 M, 29.2–36.0 ms | 180.2 / 161.7 M |
| D: the library | 3 | 222.2–222.3 M, 15.1–15.2 ms | 232.2–232.5 M, 28.5–33.7 ms | 191.1 / 169.3 M |
| BFa: the flip, rows hidden from accessibility | 1 | 51.4–51.5 M, 5.1 ms | 51.2 M, 15.5–18.3 ms | 11.8 / 10.7 M |
| BF3a | 3 | 55.9 M, 5.4–5.5 ms | 53.3–53.6 M, 11.9–16.7 ms | 13.2 / 12.5 M |
| Za: the library, rows hidden | 3 | 37.4–39.9 M, 3.3–3.6 ms | 49.9 M, 11.4–12.0 ms | 16.1 / 13.2 M |

**R86. With a client, the flip costs one accessibility pass per gesture modifier above the content (R73, now by
experiment).** 111, 172 and 233 M at each edge for one, two and three modifiers: 61 M a modifier at 300 rows (0.20 M
per row and modifier at that size, and about 2 M at 3000 rows: the term is quadratic). The sampled attachments say the
same (61, 122 and 180 M at the start; 55, 109 and 162 M at the lift). Without a flip three modifiers cost nothing at
the edges (BW3g equals BW0 within 4 %) and 4 % of a finger frame (13.9 against 13.3 M). The library equals the
three-modifier page (0.95x at the start, 1.00x at the lift): in the measured page it has three, the catch observer and
the pan as two simultaneous gestures (`GestureAttach`, `PanGestureAdapter.swift:155`) and the pinch
(`PinchGestureAdapter.swift:97`). A double-tap zoom adds a fourth; the pan's other modes compose the observer and the
pan into one.

**R87. With the rows hidden from accessibility the per-modifier term is gone.** Three modifiers then cost 4.4 M more
than one at the start and 2.1–2.4 M more at the lift. What is left of the flip is 36–37 M above the page without a
flip: by the samples 11–13 M of accessibility attachments that are not the rows', the environment's fan-out (15–21 M)
and the updates it causes. In the library the start falls from 220 to 37–40 M and the lift from 230 to 50 M. A session
with a client and hidden rows still costs more than one without a client (§2.17): 51 against 37–39 M on the flip page,
37–40 and 50 M against 23–25 and 33 M in the library. So 13–17 M of an XCUI session's edge is not the rows'
attachments. Hiding the rows is the control, not a remedy: rows must be accessible. At 3000 rows the flip page's edges
are 6 410 M (381–384 ms a start, 414–415 ms a lift), with hidden rows 665–669 M (54–55 and 87–88 ms; 0.10x), and
without a flip 230–333 M and 25–45 ms. The library's are 18 005 M and 1.04–1.06 s at every start and 17 889 M and
1.05 s at every lift; with hidden rows 538–546 M and 42 ms, and 647 M and 61 ms (0.03x to 0.04x). The frozen second is the
rows' attachments under three modifiers, and it grows with the square of the rows (the flip page 58x, the library 81x,
for ten times the rows).

**R88. The finger frame that grows faster than the rows is the floor's (closes R80's open point).** Per touch
event, which is one update, at 3000 rows:

| Page | M instructions per update | ms | Against native |
|---|---|---|---|
| Native | 44.4 | 4.8 a frame | |
| BW0: the bare page | 216.0 | 15 an update; a display frame of 30 ms holds two | 4.87x |
| BF: the flip page | 216.2 | the same | 4.87x |
| Za: the library, rows hidden | 247–253 | 18.8–20.0 | 5.6–5.7x |
| The library without a client (§2.17) | 258.5 | 17.7–18.1 | 5.9x of 43.5 |

The library with a client has no finger frame to read at this size: a drag's events arrive during or after its
one-second start. From 300 to 3000 rows the bare page's update grows 16x (13.3 to 216.0 M) where native's grows
7.5x (5.9 to 44.4 M). By leaf function per update: `CA::Layer::insert_sublayer` 70.3 M against 0.75 M at 300 rows
(94x: the square of the rows), `AG::Graph::propagate_dirty` 19.0 against 0.48 M (40x), everything else 127 against
12 M (10.5x). The caller is `DisplayList.ViewUpdater.updateItemView`, 115.9 M of an update. So on 27.0 every page
that moves its rows by an effect above them has SwiftUI re-insert every row's layer in every frame, and one
insertion costs more the more rows there are. The library adds 14–17 % to the floor at this size (20 % without a
client; 29–40 % at 300 rows): at 3000 rows nearly all of its finger frame is the platform's.

**R89. With a `Button` and a `Toggle` in every row (300 rows, XCUI), the start is the platform's and the lift is
the library's.** Every drag's start is a frame of 13.3–13.4 G instructions and 0.95–1.0 s on the NATIVE page and
on the library alike (0.99x to 1.00x). It is R76's hit test under a client; whether it is there without one has
not been measured. The lift costs native 2.5 M and 6–8 ms, and the library 2 330 M and 188–191 ms (778 M and
100 ms with hidden rows). A finger frame costs 41–47 M against native's 9.3–9.7 M (4.2x to 5.0x).

**What this does to the plan.**

- Decision 5 (the user's) has its numbers with a client: the flip costs a fan-out of 36–37 M plus 61 M per gesture
  modifier above the content, at 300 rows, at every edge. So besides removing the write (§5.4, candidate 1), a
  second lever exists and is new: one gesture modifier above the content in place of three. It is worth two thirds
  of the attachments' term to a user with a client (233 to 111 M at 300 rows; 18.0 to about 6.4 G at 3000) and
  nothing to a user without one. The library already composes the observer and the pan into one modifier in two
  of the pan's modes (`simultaneously(with:)`); that a composed gesture counts as one pass is expected, not
  measured, and whether the three can share one modifier without changing D31's, D60's and D86's behaviour is not
  known. Nothing is built.
- R80 is no longer the library's to fix: the re-insertion is the floor's on 27.0. The seventh set's cells at 3000
  rows say which pure-SwiftUI structure avoids it, if any (rows inside a scroll view that the effect moves whole,
  rows whose background does not read the safe area). A suite added for this question runs in the same lane
  (`ins3k`, no build: the third set's structure variants at 3000 rows; no geometry group, a compositing group in
  its place or under it, a clip, SwiftUI's own offset, a visual effect).
- The first-touch and edge rows of §4 keep their two readings: with a client, where the kit runs, and without one
  (§2.17). A row judged on XCUI sessions alone overstates the library's edges seven to ten times at 300 rows.

### 2.20 The seventh set of floor pages on 17.5 (2026-12-27, a calm Mac): what ends the rows' safe-area chain, and what moves the rows as one layer

**What ran.** Suite `rowsbg` on a private iOS 17.5 simulator: 30 cells and 5 reps, 150 runs, none left over, 4 kept
runs a cell; the host's idle share had a median of 91 % and was never below 35 %. Release builds, three drags a
launch, sampled at 4000 Hz; XCUI sessions (the meter's `AX` line ends at 47 in every run), so the edge rows are
with a client. Rows:
`scripts/cost/reference/s0-rowsbg-175-2026-12-27-rows.tsv.gz`; the samples of the seven 300-row cells of the table
by root: `s0-rowsbg-175-2026-12-27.tar.gz` beside it. The pages are in appendix B.
The cells at 3000 rows that hold a scroll view (native, B1y, B1z, BN) fit two drags in the meter's window and are
read for those (`COST_PARTIAL=1`, §2.19); against native at 3000 rows only the second drag has a pair.

**Where the rows were drawn (the probe added for this set).** Each new page says, 0.3 s after each lift, the least
window y of a layer of a row's size and how many such layers there are. All pages but one moved their rows as
meant: −251, 59 and −251 pt after the three lifts (the pull is 310 pt), as BN's scroll view reports its own offset
(251, −59, 251). B1i's rows stand 59 pt higher at every lift (0 at rest): it ignores the safe area's vertical
edges and has no inset in their place, so it is a page of another layout, read for its cost only.
**B1w is void.** The page whose scroll view is as tall as its rows got no drag: the test pressed and released at
one point (0 to 2 touch events a press where the other pages have 63). XCUI reports that page's frame as 15 059 pt
high (the scroll view stretches the frame of the page's accessibility container), and the test starts its drag at
85 % of that frame, at y = 12 800 pt, far below the screen. The kit's fault, not the page's; the eighth set gives the test the
frame through an element of the page's size (`FloorScrollerMark`).
The probe counts 300 of 300 rows as layers 50 pt high on the pages that hold the rows in a scroll view (B1y, B1z)
and on the page with plain rows (B1e), and 298 or 299 on every page whose rows read the safe area. There a row
that touches the top or the bottom safe area is not drawn as a layer of its own size: at rest the first row is
missing from the count and the least 50 pt layer stands at 109 pt, the second row's place (the first row's
background reaches under the status bar). Rows inside a scroll view are never drawn so. Whether the library's are
is asked in the eighth set (a note-only cell, with the height of such layers).

A finger frame of the second and third drag (the median frame), against the native page at the same number of
rows. M = millions of main-thread instructions; ms = main-thread busy time; cycles = M cycles on performance cores:

| Page | 300 rows: M | ms | cycles | 3000 rows: M | ms | cycles |
|---|---|---|---|---|---|---|
| Native | 9.8 | 2.05 | 2.84 | 84.3 | 9.08 | 35.1 |
| B1: the bare page | 26.1 (2.66x) | 2.95–3.02 (1.45–1.47x) | 6.8 (2.40x) | 250.2 (2.97x) | 24.3 (2.67x) | 91.7 (2.62x) |
| B1j: every safe-area edge consumed above the effect | 26.1 (2.66–2.67x) | 3.05–3.07 (1.49–1.51x) | 6.8 (2.38–2.40x) | 250.5 (2.97x) | 23.8 (2.62x) | 91.5 (2.61x) |
| B1x: moved by a visual effect | 26.1 (2.67x) | 2.93–3.02 (1.43–1.49x) | 6.8 (2.39–2.40x) | | | |
| B1e: rows whose background does not read the safe area | 14.9 (1.52x) | 2.28 (1.11–1.12x) | 4.04–4.07 (1.43x) | 138.8 (1.65x) | 12.0 (1.32x) | 46.4 (1.32x) |
| B1y: rows and effect inside a scroll view that cannot scroll | 15.4 (1.57x) | 2.36–2.37 (1.15–1.16x) | 4.2 (1.47–1.49x) | 142.0 (1.69x) | 12.7 (1.40x) | 49.2 (1.40x) |
| B1z: the rows in a scroll view that cannot scroll, moved whole | 11.6 (1.18–1.19x) | 2.08–2.28 (1.02–1.12x) | 3.2–3.3 (1.12–1.18x) | 103.5 (1.23x) | 9.3 (1.02x) | 35.9 (1.02x) |
| B1b: the effect ignored by layout (a bound) | 8.5 (0.86–0.87x) | 1.93–1.95 (0.95x) | 2.5 (0.87–0.88x) | 73.2 (0.87x) | 5.45 (0.60x) | 20.8 (0.59x) |
| BN: a scroll view moved through a scroll reader | 14.3 (1.46–1.47x) | 2.30–2.61 (1.13–1.27x) | 4.0 (1.42x) | 130.4 (1.55x) | 13.9 (1.54x) | 53.9 (1.54x) |
| B1u: rows that a UIKit layer moves | 11.0 (1.13x) | 1.96–2.19 (0.96–1.08x) | 2.93 (1.03x) | 99.3 (1.18x) | 9.06 (1.00x) | 35.0 (1.00x) |

At 30 rows: native 2.36 M, B1 3.96 M (1.68x), B1j 3.97 M, B1e 2.75 M (1.17x).

By run-loop root at 300 rows (M instructions per finger frame; `roots.py`):

| | Native | B1 | B1e | B1y | B1z | B1b | B1u |
|---|---|---|---|---|---|---|---|
| The frame (the meter) | 9.88 | 26.10 | 14.92 | 15.54 | 11.68 | 8.49 | 11.05 |
| The commit (the frame's layout pass) | 5.36 | 20.07 | 10.46 | 10.47 | 6.23 | 4.42 | 9.20 |
| The touch event | 3.63 | 4.15 | 3.99 | 4.35 | 4.80 | 3.81 | 1.70 |
| Run-loop observers | 0.09 | 1.68 | 0.38 | 0.61 | 0.52 | 0.18 | 0.01 |
| Under a graph update, in the commit | 5.06 | 15.25 | 5.88 | 6.38 | 5.88 | 0.08 | 6.29 |

The same at 3000 rows, second drag (`COST_PARTIAL=1 roots.py` on the lane's own folder; the pack holds the 300-row
cells only). B1's column is per meter row: the page runs below the display's rate there, and a row holds more than
one touch event (78 rows where the others have 132; per event it costs 250 M):

| | Native | B1 | B1e | B1y | B1z | B1b | B1u |
|---|---|---|---|---|---|---|---|
| The frame (the meter) | 84.4 | 301.0 | 142.0 | 142.9 | 103.2 | 74.6 | 100.6 |
| The touch event | 27.9 | 33.0 | 23.8 | 26.1 | 27.1 | 26.6 | 2.8 |
| The commit | 55.1 | 220.6 | 111.5 | 107.0 | 67.3 | 44.8 | 93.7 |
| of it, under a graph update | 54.5 | 172.4 | 71.9 | 73.4 | 66.3 | 0.2 | 59.7 |
| of it, the rest (the display list, the layers) | 0.6 | 48.2 | 39.6 | 33.5 | 1.0 | 44.6 | 34.0 |
| Run-loop observers | 0.0 | 45.3 | 5.1 | 9.8 | 8.7 | 1.8 | 0.0 |

**R90. A scroll view ends the rows' safe-area chain; nothing else in pure SwiftUI does.** Inside a scroll view
that cannot scroll the bare page's finger frame falls from 26.1 to 15.4 M at 300 rows and from 250 to 142 M at
3000 (B1y), which is what rows with a background that does not read the safe area cost (14.9 and 139 M, B1e).
Consuming every safe-area edge above the effect (B1j), ignoring the vertical edges there as the library's viewport
does (B1i) and moving by a visual effect (B1x) change nothing: 26.1 M each. In the library itself
`contentInsetAdjustmentBehavior = .always`, which makes the viewport consume every edge, changes nothing either:
34.5 against 34.6 M a finger frame (Z-96 against Z-64; Z-64 equals Z-0, 34.5 M; plain rows 19.7 M). §2.18's
suspect is refuted, and decision 12's (d) cannot be "consume more edges".

**R91. A scroll view that is moved whole is near native in instructions and at native in time.** B1z holds the
rows in a scroll view that cannot scroll and is as tall as they are; B1's effect moves that scroll view; a second
scroll view that cannot scroll, of the page's size, stands around both (it keeps the safe area from the moved one).
A finger frame costs 11.6 M at 300 rows and 103.5 M at 3000: 1.18–1.19x and 1.23x native's instructions, 1.02–1.12x
and 1.02x its milliseconds, 1.12–1.18x and 1.02x its cycles. It is what rows moved by a UIKit layer cost (B1u:
11.0 and 99.3 M), reached without UIKit in the page's own code. Its commit is 6.2 M against native's 5.4 M: the
rows are no longer walked (B1's commit is 20.1 M). What it has over native is the touch event (4.8 against
3.6 M: SwiftUI's drag gesture and the write, where native has UIKit's pan) and 0.9 M of commit.
Its edges: a start of 11.6 M at the second drag and 20.9 M at the third (native 10.8 and 10.7 M; the first of a
launch 11.9 against 16.7 M); a lift of 5.9 M at 300 rows and 37.5 M at 3000 against native's 2.7–2.8 M, about
what the bare page's lift costs (5.1 and 30.5 M; with a client).

**R92. An effect that layout ignores is below native.** B1b: 8.5 M at 300 rows and 73.2 M at 3000, 0.87x
native's instructions at both sizes, 0.95x and 0.60x its milliseconds. Its commit holds no graph update (0.08 M
where B1 has 15.3 M): SwiftUI moves one layer and derives nothing. The probe shows what that means: wherever the
rows are drawn, the first row stays out of the 50 pt layers (the least stands at −201, 109 and −201 pt, the
second row's place; on the pages that layout follows, the first row is a 50 pt layer again after a pull, at
−251 pt), because it was laid out touching the status bar and no layout follows the move. Touches, geometry readers and anything else that reads a transform see the
rows where they were laid out. So B1b is a bound. A page that could use it would have to give layout the offset
whenever something may read it (at rest, at least); the eighth set has that page (B1bc: the move ignored by layout
while the finger is down, made a layout offset at the lift).

**R93. BN and B1u on 17.5, second reading.** As §2.18 read them at 300 rows (BN 1.47x native's instructions, B1u
1.13x), and at 3000 rows BN 1.55x and B1u 1.18x (1.54x and 1.00x in milliseconds). BN's lift is 10 M at 300 rows
and 79 M at 3000 (its scroll reader again); B1u's is below native's at both sizes (0.84x, 0.87x).

**R94. At 3000 rows the two cheap structures remove different halves of the commit, and the touch event is
native's too.** Three readings of the 3000-row table.
The touch event costs 24–33 M on every page whose rows are in the page's own view graph, the native page included
(27.9 M, 26.8 M of it under UIKit's delivery of the touch to a gesture recognizer, which there is the scroll view's
pan and on the other pages SwiftUI's own; 7.6 M of it under a graph update, 21–30 M on the other pages), and 2.8 M
where the rows live in a hosting controller of their own (B1u). So a touch event costs about 0.009 M per row
wherever the rows share the touched view's graph, whoever moves them; no structure of this set changes it, and
native pays it. It is 17.5's: on 27.0 the same root at 3000 rows holds 1.6 M on the native page and 5.6 M on the
bare page (the sixth set's samples, `COST_PARTIAL=1 roots.py … e227p late 2 rel-NTs-nh3000,rel-BW0r3000`).
The commit is where the pages differ, and it has two parts. Under a graph update: 54.5 M on native, 66–73 M on
every page whose effect layout sees (B1e, B1y, B1z), 172 M with rows that read the safe area (B1), and nothing where
layout ignores the effect (B1b, 0.2 M). The rest, which is the display list and the layers: 0.6 M on native and
1.0 M on B1z, where a scroll view is moved whole, and 34–48 M on every other page, B1b included (44.6 M).
So B1z removes the display-list half and B1b the graph half, and no page of this set has both. A scroll view moved
whole by an effect that layout ignores should pay neither: by these parts, about 30 M a frame at 3000 rows, a
third of native's. That is a prediction, not a measurement; the eighth set has the page (B1zb).
B1u's commit (93.7 M) is the largest of the cheap pages', 59.7 M of it under a graph update: the hosted rows are
derived again in every frame although no SwiftUI view reads the pull. The likely cause, not shown by this lane:
UIKit tells a hosting view when its transform changes, and its rows, which read the safe area, resolve again.
The eighth set tests it with two fairer bounds: the same page with rows that do not read the safe area (B1ue), and
the page moved through the hosting view's layer, which should tell nobody (B1ul).

**The same set on 27.0** (lane `rowsbg27p`, suites `rowsbg`, `rowsbg18` and `ins3k`: 38 cells and 5 reps, 190
runs, none left over, 4 kept runs a cell; the host's idle share had a median of 88 % and one sample of 2364 below
10 %; XCUI sessions, `AX end=70`). Rows: `scripts/cost/reference/s0-rowsbg-27p-2026-12-27-rows.tsv.gz`; a lean
pack of samples beside it (`s0-rowsbg-27p-2026-12-27.tar.gz`: one kept run of six 3000-row cells, two of four
300-row cells). Every page moved its rows as on 17.5 (−248, 62 and −248 pt after the three lifts); B1w is void
there too (the same build and test). The cells at 3000 rows that hold a scroll view fit two drags.

A finger frame of the second drag against the native page. At 300 rows M instructions of the median frame; at
3000 rows M instructions per touch event (a meter row of the slow pages holds two) and the busy ms of a meter row.
Milliseconds at 300 rows are not given: such light frames move between core types (native's own read 1.24 and
2.30 ms in the two drags).

| Page | 300 rows: M | 3000 rows: M per event | 3000 rows: ms a meter row |
|---|---|---|---|
| Native | 5.87–5.92 | 44.4 | 4.81 |
| B1: the bare page | 13.3 (2.25–2.27x) | 216.0 (4.87x) | 30.4 (two events) |
| B1j: every safe-area edge consumed; B1x: a visual effect | 13.3–13.4 (2.26–2.27x) | 216.0 (4.87x) | 30.5 |
| B1e: rows whose background does not read the safe area | 7.37–7.42 (1.24–1.26x) | 158.1 (3.56x) | 8.48 (1.76x) |
| B1b: the effect ignored by layout | 7.16–7.40 (1.21–1.26x) | 158.1 (3.56x) | 8.42 (1.75x) |
| B1y: rows and effect inside a scroll view that cannot scroll | 11.4 (1.93–1.94x) | 198.4 (4.47x) | 20.6 |
| B1z: the rows in a scroll view that cannot scroll, moved whole | 7.06–7.10 (1.20x) | 56.8 (1.28x) | 5.56 (1.16x) |
| BN: a scroll view moved through a scroll reader | 7.51–7.78 (1.28–1.31x) | 57.1 (1.29x) | 6.33 (1.32x) |
| BNs: a scroll view moved through a `ScrollPosition` binding | 10.4–10.5 (1.77–1.78x) | 83.3 (1.88x) | 10.0 (2.09x) |
| B1u: rows that a UIKit layer moves | 5.20–5.28 (0.89x) | 38.4 (0.87x) | 4.15 (0.86x) |
| B1n: the bare page without its geometry group | not run | 89.8 (2.02x) | 7.67 (1.60x) |
| B1c, B1g, B1k: a compositing group in the group's place, beside it, a clip | not run | 216.0–216.4 (4.87–4.88x) | 23.3–30.7 |
| B1o: SwiftUI's own offset | not run | 224.8 (5.07x) | 17.1 |

The library at 300 rows: 17.7–18.2 M (3.0–3.1x native); with plain rows 10.7–11.3 M (1.83–1.91x); with
`contentInsetAdjustmentBehavior = .always` 16.8–17.3 M against 18.2–18.7 M with its own state object and
`.automatic` (0.92–0.93x; no change on 17.5). The lifts of the floor pages are at or below native's on 27.0 (2.3–2.4
against 2.5 M at 300 rows; 3.1–3.4 against 8.3 M at 3000 rows; with a client).

By run-loop root at 3000 rows, from the pack (one kept run a cell; MEANS over the phase's meter rows, where the
table above has medians; B1's rows hold two events):

| | Native | B1 | B1n | B1b | B1z | B1u |
|---|---|---|---|---|---|---|
| The frame (the meter) | 37.6 | 313.1 | 78.6 | 158.1 | 44.4 | 38.4 |
| The commit | 5.3 | 259.3 | 61.4 | 152.5 | 27.9 | 34.5 |
| The rest of UIKit's update cycle | 30.1 | 49.6 | 15.2 | 1.8 | 15.0 | 1.9 |
| The touch event | 1.3 | 3.8 | 1.5 | 3.4 | 1.1 | 1.6 |
| Under a graph update, all roots | 21.8 | 94.8 | 45.8 | 0.95 | 28.9 | 24.0 |

**R95. The scroll view moved whole holds on 27.0.** B1z: 7.1 M at 300 rows and 56.8 M an event at 3000, 1.20x and
1.28x native's instructions, 1.16x its milliseconds at 3000 rows. The bare page is at 2.26x and 4.87x there, so
this structure removes what R88 named (the re-insertion of every row's layer: B1z's commit is 27.9 M where B1's
is 259 M). With R91 it is near native on both OS lines: 1.18–1.23x on 17.5, 1.20–1.28x on 27.0.

**R96. On 27.0 the effect that layout ignores is no bound below native.** B1b: 1.21–1.26x at 300 rows and 3.56x
at 3000, to the digit what plain rows cost under the ordinary effect (B1e: 158.1 M both). Its frame holds no
graph update (0.95 M) and 152 M of commit: on 27.0 the cost of moving rows is in the display list and the layers,
which a layout-blind effect does not touch; what it saves is the rows' safe-area resolution, as plain rows do.
So (d2) of decision 12 is a 17.5 result only, and R94's prediction for the two structures together has to be
read on 27.0 before it is believed (the eighth set's B1zb).

**R97. On 27.0 the geometry group is the larger part of the bare page's frame at 3000 rows.** Without it (B1n)
an event costs 89.8 M, 2.02x native; with it 216.0 M. A compositing group in its place or beside it and a clip
change nothing (216.0–216.4 M). So about 126 M of 216 M come with a container above the rows, which is where R88
found the re-insertion. On 17.5 the group is neutral (§2.14: 25.3 against 25.9 M at 300 rows). The library has
the group for a reason (`ContentLayerGroup`: without it SwiftUI pushes the move down to the rows' layers and a
system rotation tears the content), so "drop the group" is not a remedy by itself. A scroll view moved whole is
one rigid layer by construction and pays neither term. B1y shows the other side: with the rows AND the effect
inside the scroll view the group is still above the rows, and the page stays at 4.47x.

**R98. Rows that UIKit moves are below native on 27.0; a `ScrollPosition` binding is the dearest way to drive a
scroll view.** B1u: 0.89x at 300 rows, 0.87x at 3000, 0.86x in milliseconds. BN (a scroll reader): 1.28–1.31x.
BNs (the binding of iOS 18 and later): 1.77–1.88x.

**What this does to the plan.**

- Decision 12 has two candidates inside pure SwiftUI, measured as floors on 17.5, neither built in the library:
  **(d1)** the content inside a native scroll view that cannot scroll, as tall as the content, moved whole by the
  library's own transform (B1z: 1.18–1.23x instructions and 1.02–1.12x milliseconds on 17.5; 1.20–1.28x and 1.16x
  on 27.0); **(d2)** the transform ignored by layout while the content moves and committed to layout at rest
  (B1b's bound: 0.87x on 17.5, but 1.2x to 3.6x on 27.0, R96: alone it is no candidate there). Their costs in behaviour
  are different and are what a spike has to settle before either is proposed:
  (d1) keeps layout, touches and geometry as they are, and puts a native scroll view around the content, whose own
  behaviours have to be switched off or shielded one by one (its pan and bounce: `scrollDisabled`, iOS 16 and
  later only, so iOS 15 keeps today's path; the safe area it turns into content insets; keyboard avoidance;
  `refreshable` in its environment; the scroll-edge effects of iOS 26; UIKit's chrome, which follows the first
  scroll view it finds; clipping at its bounds before iOS 17's `scrollClipDisabled`). Zoom is the one to settle
  first: a scale applied outside a platform view magnifies what that view has drawn, so zoomed text would blur
  where today it is drawn at the zoomed size (expected from how SwiftUI draws platform views, not measured); the
  scale would have to stay inside the scroll view and only the translation move it, and a pinch frame would then
  cost what it costs today.
  (d2) keeps the view tree as it is and changes what content can observe while it moves: a geometry reader in the
  content sees the offset at rest only, where under a native scroll view it sees every frame. By the rule for a
  contested behaviour that would be an option with today's behaviour as the default, not a replacement.
- Neither is the whole answer. The library's finger frame is 4.8 M above its bare structure with plain rows on
  17.5 (19.7 against 14.9 M), so on (d1)'s floor it would stand near 1.7x native's instructions unless Stage 2's
  items remove its own work. The eighth set measures this directly: the library through its public API with its
  content inside such a scroll view (Zs), and that page inside a second one (Zn).
- The eighth set (suite `rowsbg3`, a build of its own, queued after the seventh set's 27.0 lane): B1w with the
  frame given to the test; B1bc; Zs and Zn, and with hidden rows at 3000 rows; the probe on the library as it is
  and on the native page; and, since R94, B1zb (the two structures together), B1zc (that move committed to layout
  at the lift), B1ue and B1ul (the two fairer bounds for rows that UIKit moves).
- 27.0 ranks the structures differently, as expected (R95 to R98): (d1) is the one that holds on both lines;
  (d2) alone fails on 27.0; (b) is below native on 27.0 and at 1.13–1.18x on 17.5 before its fairer bounds are
  read. With (d1) the library's geometry group would hold one layer, the scroll view's, so R97's term would go
  with the same change. Recommended once the eighth set is read: a spike of (d1) in the library, zoom first.
- Not done when the work was paused (2026-12-27 17:00): the 27.0 lane's attribution by named function (`attrw.py`
  on the pack: what B1z's 12 M over native is, what B1n still pays), the eighth set (built by the next chain
  step), the hand checks of touches under B1z and B1b.

## 3. Where the cost comes from

### 3.1 One frame, native and D

| Frame | Native (inferred from UIKit's public behaviour) | D today (read) |
|---|---|---|
| Finger moves | Touch event → `UIScrollView`'s pan → one `contentOffset` → SwiftUI updates its scroll geometry → one layer change, one commit | Touch event → SwiftUI updates two gestures → `PanCoordinator.handle` → `writeDragOffset` → Observation invalidates the hot leaves → bodies, effects, display list, commit. **Then a second wake in the same frame:** the frame clock's tick, its `onChange`, `step(to:)`, `deliverPending()` |
| Finger down, still | Nothing | The clock's tick every frame |
| Clock motion | Display link → one `contentOffset` → as above | Tick → `onChange` → `step(to:)` → `writeBoth` → invalidation → **a second update pass** → hot leaves → commit |
| Start, lift | Pan begins or ends, the tracked control's touches are cancelled | Phase and flag writes; `.disabled` flips on the whole content (an environment change); hit gates; indicator; delegate; clock start |

### 3.2 Causes, with the code

**A. The frame clock runs through every finger drag (read).** `beginTracking()` sets `isClockRunning`
(`State/ZTronScrollState.swift:2304-2312`), and `step(to:)` keeps the clock while `isTracking` or `isZooming`
(`:1572`). During a drag the tick steps nothing: the pan and the pinch sessions each declare a `.frame(time:)` event
(`Gesture/PanSession.swift:17`, `PinchSession.swift:17`) and nothing sends either. The tick only runs `deliverPending()` (`:341-380`): the `didScroll` that
`writeDragOffset` deferred (`:2340-2349`), the observers, the reach edges, the refresh sample. Each tick is a `TimelineView`
update, its closure, an `onChange` action and the flush (`Render/FrameClockDriver.swift:18-31`). F11 is this cost seen alone.

**B. A clock motion costs two update passes per frame (read; the second pass inferred).** The tick's `onChange` action runs after
the update that delivered the date. `step(to:)` then writes target and presentation (`:1640-1693`, `writeBoth`), which invalidates
the hot leaves, which need another update in the same frame. Native's display link sets one offset.

**C. Per-frame invalidation is wider than what changes on screen (read).**

- `TransformHost.body` re-runs on every target write and rebuilds seven modifiers around the content
  (`Render/ContentTransform.swift:207-261`). Six of them have equal inputs on a plain scroll frame. One is a roughly 500-byte
  `ContentShapeShift` that SwiftUI must compare.
- The indicator leaf observes every channel whenever indicators can draw (`Chrome/ScrollIndicators.swift:455`, `.all`). It
  re-runs on each write even when the thumb is hidden or the content is too short to have one. It computes an `overshoot`
  nothing reads (`Chrome/ChromeLeaf.swift:42-67`). It moves the thumb with `.frame` and `.offset` (`ScrollIndicators.swift:476-500`),
  and `.frame(height:)` changes are layout.
- The header chain never goes cold. `HeaderLiveInput.offset` follows the live offset (`ScalingHeader/HeaderMath.swift:71-80`),
  so every value down the chain differs per frame even when the header is fully collapsed and its output is constant. Per
  frame with a `.fixed` header: five library bodies (`HeaderFrameModifier.swift:78`, `HeaderLift.swift:163, 271, 313`,
  `HeaderFrameModifier.swift:916`), one `Layout` placement that proposes a new size to the app's header
  (`HeaderFrameModifier.swift:390-406`), two or three effects, an animatable clip shape and a fade-layer array
  (`HeaderFadeMath.swift:116`). `HeaderLiftHost` stays hot under `.headerFollows` although its lift is then constant
  (`HeaderLift.swift:184`). `HeaderFrameModifier` builds a default `ScrollMetrics()` and a transform on each run when there is
  no stretch (`HeaderFrameModifier.swift:123`).
- While a finger is down the refresh coordinator is sampled on every flush once any refresher exists
  (`Gesture/PanCoordinator.swift:426-429`, `Refresh/RefreshCoordinator.swift:153-167`).

**D. Phase edges touch the whole content (read; shares unknown).** At the slop `beginDragging()` (`:2315-2323`) sets `isDragging`.
`TransformHost` then gives the content `.disabled(true)` (`ContentTransform.swift:251, 286-291`), an environment change every
control in the content must observe, and again at the lift. Hit gates, the indicator, `willBeginDragging` and, at touch-down,
the clock start ride on the same frames. How F4's +2.4–3.5 ms and F5's 18–20 ms divide among these, and how much is first use, is
not known.

**E. Two SwiftUI gestures process every touch (read).** The catch observer and the pan are attached together
(`Gesture/PanGestureAdapter.swift:96-176`). The observer must stay: touch-down has to catch a moving view before the pan's
10 pt. Its handler work during a recognized drag is redundant.

**F. DEBUG-only work in the hot path (read).** Every `effectValue` on the main thread runs string-keyed counters, a
`ResizeMath.intent`, an eight-argument `String(format:)` and a `DispatchQueue.main.async` (`ContentTransform.swift:129-159`,
`:179-186`). `PanCoordinator.effectsLog` grows without bound (`PanCoordinator.swift:355`). Each batch copies the roughly 700-byte
snapshot twice (`:320-338`), and each event builds a pan environment (`PanCoordinator.swift:142`). F12 says this is small. It is
still inside every number the kit has ever produced.

**G. Content size (inferred, unmeasured).** On 15–16 a view without a header has no layer group
(`ContentTransform.swift:316-345`), so the transform may land on every leaf layer. No run has varied the row count.

### 3.3 Per-frame budget, today and target (read; counts, not times)

| Per finger frame | Today, no header | Today, `.fixed` header | Target |
|---|---|---|---|
| Main-thread wakes | 2 | 2 | 1 |
| Library bodies | 2 and the clock's closure | 7 and the clock's closure | 1; with a header, its leaves' own bodies and nothing below them while its output is constant |
| Modifiers rebuilt around the content | 7 | 7 | 1 |
| Effects, shapes and fade layers re-evaluated | 1–2 | 4–6 | 1 for the content, 1 for a visible thumb; the header's only while its output changes |
| Layout passes | 0 (1 in the band: the thumb) | 1–2 (the app's header, the thumb) | 0; 1 while the header's height changes |
| Snapshot copies (about 700 bytes each) | 6 or more | 6 or more | 1 |

A clock frame today has the same counts with one wake and two update passes. The target is one pass.

## 4. Target and pass rule (proposed; replaces item 108's pooled windows)

- **Rows.** Touch-down (added 2026-12-27, §2.7), start, early pull, late pull, held finger, lift, deceleration, band, idle.
  Each is judged on its own. No row pools frames of another.
- **Runs.** The first drag after launch and the second drag of the same launch are separate verdicts.
- **Units.** Main-thread busy ms per frame and instructions retired per frame (Stage 0). A row passes when D is at or below NT
  in both, at the median and at p95, by the kit's paired sign test. As coded the rule also fails a row whose median is
  0.01 ms above native's while the sign test shows nothing (§2.7, R16); decision 8 proposes what counts as equal.
  Busy ms on this Mac compare the pages at different kinds of core (§2.9, R26); decision 10 proposes the cycles of
  frames run wholly on a performance core as the time unit, with busy ms reported beside it.
- **Builds.** Release carries the verdict, since Release is what ships. Debug is reported beside it.
- **Lanes.** 27p, 27f, 175 here. 15.0 and 16.0 on the M1 Mac when that lane exists.
- **Header pages** are compared with the plain native page, as today. Native has no collapsing header, so this is the stricter
  comparison.

This keeps the user's rule (the total against native, median and p95, run for run) and applies it per phase.

## 5. The stages

Each stage ends with the suites it touched, the budget oracle of Stage 2 once it exists, and the cost gate of §4. The full suite
runs at the end of the last stage. A stage that fails its behaviour checks is fixed inside that stage or reverted.

### 5.0 Stage 0: repair the instrument, attribute, measure the floor

Kit and demo scratch only (`scripts/cost/`). No library change.

1. **Keep the rows.** The per-run table keeps time, interval, busy and CPU for every frame from touch-down to 1 s after the
   lift. This answers F10.
2. **Per-phase analysis.** `analyze.py` reports the rows of §4 with a verdict each.
3. **New script rows.**
   - A second drag in the same launch, which splits first use from steady state (F4, F5).
   - A fling with a hold of 50 ms or less, so both pages decelerate (F9's fact, used on purpose). This is the missing
     like-for-like deceleration row.
   - A held finger of 0.5 s or more on both pages (cause A).
   - A band row without a header.
4. **A second unit.** Instructions and cycles per frame from `proc_pid_rusage(RUSAGE_INFO_V4)`. Checked on this host today:
   it returns both counters for the calling process without privileges. It works inside a simulator process too (§5.0.1).
   Instructions per frame do not depend on which core ran the thread or how fast. If instructions stay flat across F3's rise,
   the rise is the host's and ratios are the truth. If they rise too, the rise is real work and becomes a finding.
5. **Event cadence.** Touch events and `didScroll` calls per display frame, on both pages (Stage 1 needs this).
6. **A Release lane.**
7. **Attribution.** A time profile of the main thread for each row with a gap, on D and NT, first and second drag. The
   deliverable is one table: phase, component, ms and instructions.
8. **The floor experiment.** Six bare pages with the same rows (appendix B) measure what the smallest pure-SwiftUI scroller
   costs against native: one gesture, one write, one effect; then with a second gesture; then with a ticking clock; then a
   closed-form spring drawn three ways (stepped as today, sampled by the clock's closure, sampled by a SwiftUI animation).
9. **A size sweep.** 30, 300 and 3000 rows, with and without controls in the rows.
10. **A device run** if the user has a device to offer. The simulator shares the host's cores (§2.5).

**Exit.** Per-phase tables for D, NT and the six floor pages on 27.0 and 17.5, Debug and Release, first and second drag. F3's
rise explained. The attribution table. A measured bound in place of each estimate in this document.

#### 5.0.1 The kit as built (2026-12-23, 299b621 to 01c63fd; compiled, and run once as a check on a saturated Mac)

`scripts/cost/run.sh -S <suite>` (README, "Stage 0"). What each item of the list became:

| Item | In the kit | State |
|---|---|---|
| 1 rows | `out/rows-<lane>.tsv.gz`: every frame of every run (time, interval, busy, CPU, touch events, instructions and cycles of the process and of the main thread), re-read by `phases.py --from` | built, read back |
| 2 per phase | `phases.py`: down, start, early, late, late95, hold, lift, after, decel, decel95, clock, clock95, idle; a verdict per (pair, program, gesture, phase) by §4's rule | built, read back; start and lift re-cut and down added on 2026-12-27 (§2.7, 4f9172e) |
| 3 script rows | Programs: `n3` = pull, the same drag back, pull again (second drag; each held 0.6 s = the held finger); `n2` on band pages; `fl` = a fling lifted without a hold; config `snh` = the band without a header | built; every program's marks arrive |
| 4 second unit | `ins` / `cyc` per frame for the whole process (`proc_pid_rusage`) and `mi` / `mc` for the main thread alone (`proc_pidinfo`, PROC_PIDTHREADCOUNTS). Both calls work inside a simulator process. The process's count carries other threads' work (an idle app: up to 22 M instructions in a frame against 0.08 M on the main thread), so the main thread's is the unit (`Mmain`; `Mev` = per touch event) | built, checked |
| 5 cadence | `ev` = touch events delivered per display frame; the flush probe page `floorBP` (appendix B). `didScroll` is at most one per flush by construction (`State/ZTronScrollState.swift:349-352`), so it is not counted | built, checked |
| 6 Release | A second app from the same worktree, `-configuration Release`, cells `rel-*`; the Debug subset `dbg-*` beside it | built by Xcode (Debug, UI tests, Release) |
| 7 attribution | The kit's own stack sampler in the app (`CostSampler.swift`, `-ZTronCostSample 1000`): it stops the main thread 1000 times a second, copies its frame-pointer chain, skips the ticks that find the run loop asleep and tags each sample with the meter row it falls in. `attribute.py` cuts the samples by the rows `phases.py` reads and names them: per cell and phase by run-loop root, by owner of the leaf, by outermost library function, and the difference of each pair. Suite `attr` | built, checked: the samples cover 0.90–1.02 of the meter's busy time; iOS 27.0's frameworks are named from a copy extracted from the runtime's shared cache (`dsc-extract.sh`) |
| 8 floor | Suite `floor`: B1, B2, B3, B23, B4, B5, B6, BP and the references in the same batch | built; the pages scroll, spring and note their counts |
| 9 size | Suite `size`: 30 / 300 / 3000 rows, rows with two controls at 30 and 300 | built |
| 10 device | Not offered | open |

Cells beyond the list, each because an asymmetry between the two pages would otherwise be an argument and not a row:

- `rel-Dx-*`: the ZTron page without its refresher (§2.5).
- **Viewports.** The calibration lines show what item 108 compared on an iPhone 18 Pro: a ZTron scroller of 520 pt under the
  demo's chrome (buttons, pickers, a readout) against a native one of 874 pt. Every ZTron cell now runs without the chrome
  (`-ZTronCostNoChrome 1`, 778 pt: the safe area); `rel-Dc-nh` keeps it, as the bridge to §2's saved numbers. The native
  `ScrollView` still extends under the status bar and the home indicator (874 pt); `rel-NTs-nh` is the native page kept
  inside the safe area (776 pt), so the 96 pt are a row too.

**What the check run is and is not.** On 2026-12-23 the Mac never had a calm minute: about 1850 runnable threads from other
sessions' simulators, and a 1-minute load average that wraps at about 1000, so that it read 10 to 60 for a few seconds every
45 s (which is what the "lulls" this document's first version waited for were). The kit was therefore run with its
load limit raised: once as a check (18 cells, every program and page, 36 of 36 runs; marks, notes, both counters, samples,
attribution and pair tables read back), then the floor suite, stopped at 43 of 84 runs. Busy milliseconds of that run mean nothing (the native page came out dearer than the ZTron page in
one pair and cheaper in the next). The main thread's instructions do not move with the load; §2.6 reads them.

**What the runs taught the kit** (all in `scripts/cost/README.md`): the calm gate also reads the host's idle CPU share,
which cannot wrap, and a sampler files it every 2 s beside each batch; one launch in five to twenty timed out (the stalled
process sat in `dyld_sim`, mapping the runtime's shared cache) and XCTest ends the test there, so the lane resumes with
the runs that are left; a CoreSimulator service that did not answer returned no app container, so the logs are now read
from the device's directory after every test run; crash reports of other sessions' `xctest` processes count as failures
of the running test, so a plan that ran whole is complete whatever the test reported. And a calm reading of 20 s is not a
calm Mac: the first armed verdict run started in a lull of less than six minutes (load 17, 16 % of the CPUs idle) and
got one warm-up run in 22 min, holding the machine-wide UI lane lock; a batch now opens only on a Mac that stayed calm
through a hold (300 s, 40 % idle), is read again after the boot and at the lock, and deletes its device where it is
loaded again (`steady`, `FALSESTART`; checked without a simulator by `dryrun-lane.sh`). The boot loads the Mac by
itself (2026-12-27, a calm Mac, one fresh 27.0 device: 0 % of the CPUs idle for 1 min 45 s, the load at 202, below 30
only 3 min 12 s after the boot), so the reading after the boot waits for the calm, 300 s at most (`settled`).

**What the calm run taught the kit (2026-12-27; README).** A mark's own frame lies one frame before the mark, because
the display link's timestamp is a frame older than its tick: `start` and `lift` now begin 26 ms before theirs and a
`down` phase exists (§2.7). A run taken while another session boots a simulator is void by the host's idle share
(`COST_IDLEMIN=20`): the load average is too slow to catch the boot's first seconds. Both waits after the lane's own
boot were 0 s on the calm Mac, so the 240 s settle sufficed. A batch of 180 runs took 57 min, 17 to 19 s a run. One
lane's rows are 3.4 MB compressed. Still to add: a cycles column in the pair lines and the core each frame ran on
(R11), and a second fling in a launch (R13).

**What the attribution run taught the kit (2026-12-27; README).** The meter writes each frame's instructions and
cycles on core type 0 and the thread's CPU time per type (`cores.py` reads them; `phases.py` does not yet, so the
verdict lines still carry busy ms and instructions only). Time shares of a sampled phase compare pages only at equal
cores, so `attrw.py` weights each sample by its frame's instructions. The sampler itself changes where the host runs
the thread: a sampled run's milliseconds are not an unsampled run's. XCUI switches accessibility on, and that is in
the numbers twice (R28, R29): no run can leave it out, the attribution says how much it is. Since 04:54 on 2026-12-27
`phases.py` keeps the split in its rows and prints two more units per row, `Pcyc` and `Ecyc` (the main thread's cycles
over the frames wholly on a performance core, wholly on an efficiency core), with the same test and letter: decision
10's unit is in every table from the 17.5 run on. Still to add: the pages of appendix B's second table (written in
the overlay on 2026-12-27, not yet built or run) and their suite.

### 5.1 Stage 1: one wake per finger frame

**Mechanism.** Tracking alone no longer starts or keeps the clock. The clock runs for a motion, a transaction motion, an open
resize, and while a refresh engine is past idle (that keeps the refresh engines' per-tick sampling exactly as it is).
`writeDragOffset`, and the pinch's write, schedule one flush per run-loop turn with `RunLoop.main.perform(inModes: [.common])`.
The flush is today's `deliverPending()`. `flushPendingScroll()` before `willEndDragging` stays. With nothing to deliver (no
delegate, no observers, no reach-edge watchers, no refresher) not even the flush is scheduled.

**Why behaviour is preserved.** The same values are written in the same order. Callback order does not change. Delivery moves
from "the next clock tick" to "the end of the turn that moved the content". By the run loop's order a performed block runs
after the event source and before the turn's commit, so a delegate that reacts to `didScroll` is drawn with the move, where
today it waits for a tick that can fall in the next frame (inferred; a test in this stage pins it). The refresh engines and
the reach edges see every offset the finger produced, not one per tick, so thresholds fire on the same pull or sooner within
the same frame.

**Where the flush runs is the open point.** On a classic run loop a performed block runs right after the event source and
before the observers that lay out and commit. Where UIKit dispatches touches inside its own update cycle, the commit may come
first and the block after it, and `didScroll` would then arrive later than today. A hosted test cannot see the difference. So
Stage 0's cadence probe also records, per lane, whether a write a delegate makes in `didScroll` is drawn in the frame of the
move. On a lane where it is not, the flush moves to the exit of the gesture handler that wrote. That is synchronous and is
UIKit's own cadence. Its cost is two deliveries in a turn in which the pan and the pinch both write.

**The one contract to watch.** SPEC says `didScroll` fires at most once per frame (`docs/SPEC.md:1479, 1508`). A flush per turn
is a flush per delivered touch move. UIKit delivers one move per display frame on devices. Stage 0's cadence counter says
whether that holds on each simulator lane. If two moves ever land in one frame, that is a decision (§9, decision 3).

**Work.** Audit all sixteen writes of `isClockRunning` (`ZTronScrollState.swift:1367` to `:2476`) and the refresh heartbeat
(`RefreshCoordinator.swift:535`). Every path that today leaves something pending for the next tick while a finger is down
must flush in its own turn; a catch's end-of-motion callbacks are the first to check. `DelegateOrderTests`' coalescing rows pump
the run loop instead of ticking. New oracle: zero `clock.tick` during a drag with no motion in flight.

**Gate.** The held-finger row at idle and at or below native. The pull rows down by the tick's share. No other row worse.

**Estimate.** F11's 0.6–1.5 ms per held frame is roughly a fifth of a late-pull frame in the same logs. It is an estimate until
Stage 0's held-finger row exists for both pages.

**Read on 27.0 (§2.6, R4, R8).** The estimate does not hold in instructions: the tick is 0.11 M per frame, about 3 % of a
finger frame, and the held-finger row is already at native (0.57 against 0.60–0.62 M). And the open point is answered for
this lane: a block performed on the run loop runs after SwiftUI's update of the frame, so the flush here is the
synchronous one, at the exit of the handler that wrote. The stage stays behind Stage 2 and Stage 4 until the calm run
says what the second wake costs in time; if that is as small as its instructions, the stage is dropped and nothing of
`didScroll`'s delivery changes.

**Read on the calm floor (§2.8, R21, R23, R25).** In time the clock is not as small as its instructions: a held frame
costs 0.80–0.84 ms with it and 0.45–0.50 without, a finger frame 0.15–0.30 ms more (1.06–1.11x), and its first start
adds 22 M and 4.3 ms to the first touch of a launch. So the stage stays, behind Stage 4 and Stage 2, with a measured
bound of 0.15–0.35 ms a frame and 4 ms at the first touch, and with the synchronous flush (the probe's answer is the
same on the calm run).

**Attributed (§2.9, R27, R33).** The 4 ms at the first touch are conformance lookups for the clock's types, which the
first clock motion would pay instead: the stage moves them, it does not remove them. What the stage removes from a
held frame is 0.12 M of D's 0.58 M (its own code 0.04 M, the clock 0.03 M, bodies 0.05 M), and at equal cores D's
held frame already costs what native's does (0.86–0.99x). The stage stays last.

**Read on 17.5 (§2.11 R44, §2.12 R55, §2.14 R64).** A held frame there is the clock and nothing else: 0.37 M
instructions without it (the one-gesture page), 0.54–0.57 M with it (the bare structure and the library), against
native's 0.57 M. A finger frame's tick has a small update of its own, 0.3 M of the library's 6.0 M; the 1.84 M that
runs under the display link is mostly the frame's render, which stays wherever the clock goes (R64, correcting
R50). So on 17.5 the stage is worth 0.2 M a held frame and about 0.3 M a finger frame, and the held row already
equals native in instructions (it fails in milliseconds by 12–15 %, R36). The stage stays last.

### 5.2 Stage 2: per-frame work equals what changes on screen

**Mechanisms.**

1. **A one-effect hot leaf.** `TransformHost` splits into a cold outer body (metrics, phase, the gates, the shape shift, the
   completion observer) and a hot inner modifier that reads the target and builds only `ContentTransform`. The modifier order
   around the content does not change.
2. **DEBUG work behind a switch.** The per-frame counters, `ResizeJumpMonitor` and `effectsLog` record only when a test host or
   a demo proof screen turns recording on. It is off in the kit. Debug then costs what Release costs in the hot path.
3. **The indicator.** No hot leaf when no thumb can exist (content that does not overflow, indicators hidden): a cold test on
   the metrics. The thumb moves by transform in range. Its length changes in the band by a shape of the same geometry, not by
   `.frame`. `overshoot` is computed only for a reader that asks.
4. **The header chain.** Five consumers carry the header offset `o′` as animatable data today: `HeaderSlotLayout` (on the 15
   path `HeaderFallbackFrame` and `HeaderTranslation`), `HeaderStretchEffect`, `HeaderStretchClip` and `HeaderFadeOverlay`
   (the field is `HeaderLiveInput.offset`, `HeaderMath.swift:71-80`). That is deliberate and it stays. An app's animated
   `scroll(to:)` is drawn by SwiftUI interpolating `o′`, and each frame re-derives the header from it. Interpolating a derived
   value in its place left the header up to 132 pt off the content (seam lab). A header that stopped receiving `o′` while its
   output is constant would start its next animated scroll from a stale offset (inferred). So the state does **not** publish
   a derived sample in the offset's place. The change is one level down: **one** animatable carrier above the chain holds
   `o′` (with the laid-out share and the lift, as today), derives the header's sample once per frame with today's
   `HeaderMath` calls, and hands the consumers the sample without `o′`. While the header's output is constant they receive
   equal values and SwiftUI skips them: no placement, no effect, no path, no fade layers (inferred: the oracle's counts
   decide, and D43's byte comparison means the sample must be bit-stable). What still runs per frame is the header leaf, the
   lift carriers and the new carrier, a few lines of arithmetic each.
   `HeaderLiftHost`'s hot gate narrows from "the option is `.headerFollows`" to "the lift can depend on the offset now"
   (`HeaderLift.swift:184`). The per-run constructions are hoisted (`HeaderFrameModifier.swift:123`). While the header
   collapses, the app's header is still laid out at its new height each frame, which is the feature.
   Expected gain: at most F7's late-pull difference, 0.4–0.7 ms per frame on 27.0 and nothing on 17.5. This is the most
   delicate item of the stage, because D51, D62, D69, D70, D75, D76, D79 and D100 all live in this chain. It comes last,
   behind its own seam-lab and resize gate, and no other stage depends on it.
5. **Model hygiene.** One snapshot per batch, the pan environment cached per turn, the observer's handler a no-op once the pan
   is recognized, the refresh sample only when the offset is in the pull region or an engine is active.

**Why behaviour is preserved.** Every change evaluates the same functions less often or draws the same geometry with a cheaper
primitive. Each leaf gets an equivalence test: the old and the new leaf's output over a sweep of offsets, zooms and metrics,
equal to the pixel.

**The budget oracle (new, permanent).** A hosted test scripts a finger frame and a clock frame on six page types and asserts
the counts of §3.3: bodies, layout placements, effect evaluations, publishes, snapshots. Counts do not depend on the host,
so this guards the gain where timing cannot.

**Gate.** The oracle at the target column. Late pull of `long`, where the header is at its minimum, within 0.1 ms of `nh`.
§4's rows. For the header part also the seam lab's and the resize suites' rows on every lane.

**The stage's reach, measured (§2.9, R32, R33).** On a finger frame without a header the library adds 0.76 M
instructions to its bare structure's 3.02 M (20 % of D's 3.78 M): graph updates 0.25 M, gesture machinery 0.21 M,
bodies and view lists 0.19 M, its own code 0.16 M, observation 0.06 M. That is the most this stage can take from that
frame, and it leaves D at 1.37x native in instructions and 1.09–1.27x in performance-core cycles (the bare
structure's figures). A header adds 1.55 M (environment checks 0.38 M, graph updates 0.37 M, bodies and lists 0.25 M):
item 4's bound, larger than F7 suggested. On a deceleration frame the library's 2.3 M over native is graph updates
(1.78 M against 0.62 M) and the display list (0.78 M against 0.05 M). Three things the stacks name that the list
above does not have yet:

- **Breadth of invalidation.** `AG::Graph::propagate_dirty` is the leaf in 10 % of a deceleration frame's samples
  (native 5.6 %). Each hot write marks every dependent attribute; fewer dependents per write is the gain, which is
  what item 1 does for the transform and has to do for every other reader of the hot keys.
- **A view list diffed per frame.** `DynamicViewList` and `DynamicContainerInfo` update in every frame (2.7 % of a
  finger frame, 5.6 % of a deceleration frame): conditional content under a body that re-runs per frame. It belongs
  outside the hot leaf.
- **An environment value that changes per frame on a header page** (0.49 M of environment checks a frame against
  0.11 M without a header): to be found and taken out of the environment (inferred from the category; not yet
  located in the sources).

### 5.3 Stage 3: clock motions in one pass

The motions are already closed-form, pure and `Sendable`: `AxisMotion.sample(at:)` evaluates any instant independently and
settles exactly (`Packages/ZTronScrollPhysics/Sources/ZTronScrollPhysics/AxisMotion.swift:9-116`). So a frame can be drawn by
sampling the motion where the frame is rendered, instead of stepping the state and letting the state redraw.

**Variant C: sampled in the frame clock's closure (the candidate).** Each hot leaf is built inside the `TimelineView` closure
from `motion.sample(at: context.date)`. The tick's action still steps the state to the same sample afterwards, for everything
that reads values: delegate, observers, readers, the catch.

- Positions are the same function of the same dates as today, so the drawing is identical frame for frame. No SwiftUI animation
  is involved, so catching, `disablesAnimations`, completion and the 15–16 path are untouched.
- It removes the second pass and the invalidation round trip. The main thread still does one pass per frame.
- Conditions to prove per lane: the app's content, standing as the modifier's placeholder inside the closure, is never
  re-evaluated (the property `TransformHost` relies on today, `ContentTransform.swift:204-206`). During a motion the hot leaves
  do not also depend on the state's hot keys, or the publish re-runs them. On the 15–16 channel storage the relay's target
  subscription needs the same care.

**Variant A: sampled by a SwiftUI animation (a spike, only if C's rows still fail).** One linear animation of the transform's
spare scalar (`ContentTransform.swift:16-18`) over the motion's duration, and `effectValue` returns the sample at
`base + w`. SwiftUI then calls the effect every frame, off the main thread where it can. The D76 spike measured where that is:
in SwiftUI-animated motions with no platform view in the subtree, on 27.0 preferred and 17.5; never on the forced lane, never
beside a ticking `TimelineView`, never in the 15–16 emulation. Where it holds, a deceleration costs the main thread nothing per
frame, which is below native. This is not the lead D109 dropped (the library writes no layer; SwiftUI draws), but what made
that lead hard applies here too:

- An unanimated write over an animation in flight behaves differently per OS (27.0 cancels, 17.5 kept a residual). `CatchPin`
  exists for this and would carry every catch.
- A SwiftUI animation draws its start value on its first frame. The base time must be latched so the handoff from the finger
  repeats no frame.
- App-level switches reach SwiftUI animations and not UIKit's deceleration: an ancestor's `disablesAnimations`,
  `UIView.setAnimationsEnabled(false)` in UI tests, the simulator's Slow Animations.
- The settle (pixel snap, `didEndDecelerating`) has no tick to ride on.
- Every per-frame consumer still needs a main-thread tick, and its value must agree with the drawn frame.

So A is for pages with no per-frame consumer and no platform view, behind a launch argument, and only on the user's go
(§9, decision 4).

**Oracle for both.** Frame equivalence: the same scripted motion in the stepped build and the sampled build, date and drawn
offset per frame from the presentation probe, equal within 0.001 pt for C. The catch tests, the delegate order tests and the
physics calibration rows run unchanged.

**Gate.** The deceleration and band rows of §4. **Drop the stage** if appendix B's pages show no gain from one pass (B5 against
B4) on any lane.

**Read at the floor on 27.0 (§2.6, R7).** One pass saves 6 % of a bare clock frame (1.52 against 1.61 M), and the bare
stepped clock is already at native's deceleration frame. Most of D's clock-frame excess (4.0 M against its bare 1.6 M) is
the per-frame work Stage 2 removes. Variant C is therefore near its drop line: it is decided after Stage 2, on what is
left. Variant A's bare frame is 0.84 M, half the stepped clock's and the only one near native's spring-back (0.78 M on a
page with other content; the like-for-like row has not run): it is the candidate for the band's rows if they still fail
then, on the user's go (§9, decision 4). 17.5 and the forced path have not run.

**Read on the calm floor (§2.8, R24).** The bare stepped clock costs 1.66 ms and 1.61 M a frame against native's
deceleration frame of 1.93 ms and 1.56 M, so the floor is no obstacle here and the library's 2.90 ms and 3.87 M are its
own work. One pass is worth 13 % of the bare frame's milliseconds (0.22 ms) and 6 % of its instructions: variant C
stays near its drop line and is decided after Stage 2. Variant A's frame is 0.62 ms and 0.83 M.

**Attributed (§2.9, R33).** The library's deceleration frame is 4.00 M against native's 1.69 M, and the clock's own
part of it is small: the timeline's filter 3.5 % of the samples, the `onChange` dispatcher 3.2 %. One pass (variant
C) can take at most those and the second update's share of the graph work. The rest is Stage 2's.

**Read on 17.5 (§2.11 R47, §2.13 R59).** The floor is above native there: at 60 rows a bare stepped spring costs
4.71 M and 2.61 ms a frame against native's deceleration frame of 2.13 M and 1.79 ms (2.2x and 1.46x), and the
library's 7.12 M and 3.45 ms. One pass saves nothing (B5 at 1.00x of B4) and the animated effect 3–6 % of the
instructions and 12 % of the milliseconds, because a SwiftUI-animated effect is evaluated on the main thread on
17.5 (148 evaluations of 148). So neither variant moves a clock frame on 17.5: what Stages 2 and 5 take from the
library's 7.1 M brings it towards 4.7 M and no further, and the deceleration and band rows fail there at the floor
(§5.6, decision 12).

**Read on 27.0 at equal content (§2.15, R68; corrects the two readings above, which set 30 rows against 60).** At
60 rows the bare stepped spring costs 2.67 M instructions and 1.95 ms a frame against native's 1.56 M and 1.93 ms:
1.71x and equal. One pass saves 4 %. The animated effect costs 1.34 M and 0.84 ms, 0.86x and 0.44x native. So on
27.0 the stepped clock passes §4's rule in milliseconds and fails it in instructions at the floor, by the per-row
cost of a moved row; variant C does not change that, and variant A is the one variant below native (§9, decision
4).

### 5.4 Stage 4: start, lift and touch-down

Attribution first (Stage 0, items 3 and 7). Then, by finding:

- **First use of library-owned leaves.** Warm them at appear, as `Render/FirstUseWarm.swift` already does for the transform and
  the clock. Never by flipping anything on the app's content: a `.disabled` flip resigns focus.
- **The 17.5 lift (F5).** One profile of that frame, first and second lift, names it. It is fixed in this stage whatever it is:
  a frame of 18–20 ms is a visible hitch.
- **The `.disabled` flip.** If the profile and the size sweep show it is the cost and that it grows with the content, the
  remedies all touch D11's ruling (a pressed Button is cancelled when the drag is recognized), so they go to the user
  (§9, decision 5).
- **Touch-down.** Stage 1 already removes the clock start from it. The first touch of a launch is a separate item since
  §2.7 (R12): 17–20 ms and one or two lost frames, most of which a bare SwiftUI page with a gesture pays too. The
  attribution run names its parts. What is the library's own is fixed here, by warming at appear where a public way
  exists. What a bare SwiftUI gesture pays over UIKit's pan goes to Stage 6's gate with its number.
  Measured (§2.8, R23): of the first touch's 104 M and 20.6 ms, 65 M and 14.0 ms are one SwiftUI gesture's first use,
  11 M and 1.6 ms the second gesture's, 22 M and 4.3 ms the clock's first start, 5.5 M the library's own. The later
  touch-downs carry 3.6–3.7 M of the library's own (1.47–1.49x its bare structure).
- Item 107's residual (D against the tip, +0.1–0.4 ms in the start and slop rows) is the same rows and is closed or explained
  by the same attribution.

Main's D121 and proposed D122–D124 change the engagement and lift paths. This stage is measured on the tree that has them, or
measured again after they land.

**Read on 27.0 (§2.7, R12 to R14; replaces the reading taken from §2.6, whose start and lift rows were cut one frame
late).** With the frame that handles the event counted on both pages, the lift is two heavy frames on D: 10.9–12.8 ms
over the two against native's 3.9–4.1 ms (15–17 M instructions against 3.4 M), and on a header page one lift in four
loses a frame. It repeats at every lift, so warming does not help: the cost is in what the library writes at a phase
edge. The start costs 1.3–2.1x from the second drag on (9.3–12.2 M against 4.2–4.4 M); on the first drag native's own
first use is the dearer one. The largest single frame is the first touch-down of a launch (R12). The attribution suite
samples these frames at 4000 Hz (one frame at 1000 Hz is two to five samples) and its run names the work. A lost frame
at a lift is visible and the first touch is the first thing a user does, so this stage still runs beside Stage 2, not
after Stage 3.

**Attributed (§2.9, R27 to R31): the stage's work list.**

1. **One update per event, not one per change of transaction.** The library writes its offsets unanimated and its
   flags and phase plain, and SwiftUI runs a graph update inside the first write whose transaction differs from the
   pending one's (R30): one at a start (2.7 M, 2.9 M with a header), two at a lift (1.5 M, 1.9 M with a header), one
   at each edge of a fling (3.7 M and 2.5 M). Target: the writes of one event reach SwiftUI as one pending update.
   The flags cannot simply move inside the unanimated transaction: `isDragging` and the phase are public and a user's
   `.animation(_:value:)` on them must keep animating. Candidates, to be measured on floor page BW before any is
   chosen:
   (a) order the writes of an event so that the transaction changes once at most (plain first, then the offsets): a
   lift's two updates become one, a start keeps its one;
   (b) make "an offset is never animated by the surroundings" a property of the leaf that draws it (a `transaction`
   modifier there, on while a finger or the clock writes) and write the offsets plain, so that an event's writes are
   one transaction: no update inside a setter at all. It must leave an app-animated scroll animated (D79) and still
   cancel a SwiftUI animation in flight without a jump, which is what `unanimated` is for today;
   (c) one observed change per event that carries the others.
   Values, their order and the delegate's calls do not change in any of them. Bound: at most the figures above, and
   less if the frame's own update then does part of the same work; BW says how much.
2. **The flip on the content (§3.2, cause D; decision 5).** Measured at 1.5 M of environment checks and 2.5 M of
   accessibility attachments per lift (0.5 M and 2.7 M per start), 36 % of the lift's excess, and both grow with the
   content. Its remedies touch D11's ruling and stay the user's.
3. **The touch-down's 3.2 M of gesture and hit-test machinery** over the bare structure (8.0 M against 4.8 M), named
   in R31: event binding to more gesture responders, gesture values rebuilt at each touch-down, deeper hit testing.
   One candidate is plain parity: **no pinch (and no double tap) attached while the page cannot zoom**, as UIKit has
   no pinch recognizer then; 0.9 M of each touch-down and part of each finger frame. Zoom can become possible while
   the view lives (limits relative to the fit scale are recomputed on a resize), so the gesture follows
   `isZoomEnabled`, a value that changes at a resize at most. Whether a gesture disabled by name costs nothing or
   must be absent is measured first (floor pages B23p, B23q). It touches `PinchGestureAttach` beside `GestureAttach`:
   the whole UI suite on every lane.
4. **The first touch of a launch leaves this list** (R27): 71–75 % of it is the Swift runtime's conformance lookups
   for SwiftUI's own gesture types, the rest is at native's level, and warming cannot reach it (no public call
   builds a gesture's graph before its first event). It comes back only if B0g shows that a native page with a tap
   gesture does not pay the same (decision 11).
5. **The fling's lift**: about 47 M against native's 12 M outside the accessibility runtime's block, of which
   accessibility attachments 12.8 M, graph updates 8.9 M and environment checks 6.3 M: items 1 and 2 again, at the
   frame where a deceleration starts.

The library's own code is 0.56 M of a lift's 16 M and 0.9 M of a start's 25 M, so no amount of tightening that code
closes these rows: the gain is in what the writes make SwiftUI do.

**Read on 17.5 (§2.11 R45, R46; §2.12 R53, R54; §2.13 R57; §2.14 R60).** The edges are the library's largest gap
there, and the only one that grows without bound. At every drag a start costs 1.30 M and a lift 1.17 M instructions
per row of content: 17 M and 8 M at 30 rows, 370 M and 324 M at 300 rows (31–37 ms each), and the first drag of a
3000-row page is one frame of 3.6 s; with a `Button` and a `Toggle` in each row the first drag's start and lift
cost ten times as much per row (273 ms and 291 ms at 300 rows). The bare structure and native stay at a finger
frame's cost or below. First use adds 11 M to the first start and 26–57 M to the first lift (conformance lookups
under one traversal of the graph, R54). The candidate is item 2 of the list above, the flip; it is measured alone
and half by half next (`floor2`: BF against BW0 at 300 rows; `floor4`: BFd, BFh, BFe). If it is the flip, item 2 is
the first item on 17.5 and its remedy is the user's (decision 5); the order of the other items stands.

**Read on 27.0 (§2.15, R66, R69).** The same growth on the current OS: the first start 9.7, 219 and 17 964 M
instructions at 30, 300 and 3000 rows, the first lift 9.9, 232 and 17 847 M (17.6 ms and 32 ms at 300 rows, a second
each at 3000), where native and the bare structure stay within 3–47 M. With a `Button` and a `Toggle` in each row
the lift costs 98 M at 30 rows and 2309 M (182 ms) at 300. So R30's 11–12 M at 30 rows were the small end of a cost
that is 0.8 M per row and more than that per row as the content grows, and it is the first item of this stage on
both OS lines. The suite `edge` names it on 27.0.

**Read on 27.0, attributed (§2.16, R71 to R76).** The first item of this stage is now exact: **no environment write
above the content at a drag's start and lift.** The write is D11's `.disabled(isDragging)` (`ContentInteractionGate`
and the header's twin). What it costs at 300 plain rows, per edge: the fan-out itself, 18–36 M instructions, linear
in the rows and paid by every user; and, with an accessibility client attached, SwiftUI's update of every row's
accessibility attachment for each gesture modifier above the content, 168–189 M, quadratic in the rows (0.0006 M
per pair of rows and gesture modifier; three modifiers in the library). On rows with a `Button` and a `Toggle` the
same write costs 1 210 M a lift. Removing the write removes all of it; no rearrangement of the write does, since a
custom key in its place costs the same.
What a remedy has to keep is D11 narrowed (ruling 16.11.1): a `Button` under the finger is cancelled when a drag is
recognized, and nothing in the content fires at the lift of a drag. What is free: the hit-testing gate
(`ContentHitGate`), measured at nothing per row, so every remedy may keep it. The candidates, none built, all the
user's (decision 5): (1) cancel the content's touches at the drag's recognition in UIKit, the route item 135's
proposed D123 takes on iOS 18 and later for the same press, which costs nothing per row (D123's spike has not run,
and its own first risk is that SwiftUI treats such a recognizer's `cancelsTouchesInView` specially); (2) on the OS lines
without that route, keep the write and accept its cost there; (3) a press-cancelling gesture arrangement in pure
SwiftUI, which has to be found and measured first. The lift's other items (the graph updates SwiftUI runs inside
the observable writes of one event, R30) stand as they were: at 300 rows the graph updates are 18 M and the
observation 7 M of the lift's 64–81 M without attachments.
**Read without a client (§2.17, R77 to R79).** The estimate of the last sentence was too high. Measured, a lift at
300 rows is 48 M in two frames (33 M the dearer) and a start 47 M in two frames (13 M more than two finger frames);
the write itself is worth 23 M an edge (the bare page with and without it), and of a lift's samples the fan-out is
16.6 M, graph updates 11.6 M and the observation 7.3 M. At 3000 rows a lift is 566 M (76–82 ms) and a later start
597–666 M (51–64 ms), close to linear in the rows. So for a user without an assistive technology the write is half
of a lift and the graph updates inside the observable writes are most of the other half; for a session with a
client the write is nine tenths of both edges. The item keeps its place in this stage for both.
Fewer SwiftUI gesture modifiers above the content would divide what any environment change costs there with an
accessibility client, the app's own included (its `.disabled`, a colour-scheme change). On 18 and later the
library attaches three in its default configuration: the catch observer and the pan (`PanGestureAdapter`) and the
pinch (`PinchGestureAttach`), a fourth with double-tap zoom. A note for this stage, measured by the sixth set's
BF2 and BF3.

### 5.5 Stage 5: cost independent of content size

Stage 0's sweep decides whether there is anything to do. If the per-frame cost grows with the row count on a lane, the cause is
named there. For 15–16's missing layer group, a remedy that changes compositing becomes an option at the owning API with
today's behaviour as the default, per the standing rule for contested behaviour.

**Read on 17.5 (§2.10 R34, §2.12 R51, §2.13 R56, §2.14 R61 to R63).** There is something to do, and most of it is
out of the library's reach. Per row and finger frame native costs 0.027 M instructions, a SwiftUI effect over plain
rows 0.082 M and the library 0.107 M (with a `Button` and a `Toggle` in each row, native 0.114 M and the library
0.243 M). The 0.055 M between the bare structure and native is SwiftUI's on 17.5: no arrangement of the modifiers
around the rows changes it (R61), and it goes only when the rows are moved by UIKit (R63; decision 12). The
library's own 0.024 M per row is the stage's reach there. Where it comes from is the fourth set's question: the
named coordinate spaces, the safe-area modifier, the transaction hooks, the layout host, or the library's own
per-frame leaves (R51's per-row rules, named on 27.0, are the candidates). 27.0's sweep says what the stage is
worth on the current OS.

**Read on 27.0 (§2.15, R67).** Per row and finger frame native costs 0.014 M instructions, the one-gesture page
0.039 M, the bare structure 0.043 M and the library 0.047 M. The library's own share over its bare structure is
0.005 M a row, a tenth of its cost per row; the rest is SwiftUI's cost of a row moved by an effect. With a `Button`
and a `Toggle` in each row the picture differs: native 0.025 M a row, the library 0.150 M. What the library's
structure makes each control do per frame is this stage's question on 27.0 (the second set's sampled cells with
these rows name it).

### 5.6 Stage 6: the decision gate

If, after Stages 1–5, a row still fails and appendix B shows the bare pure-SwiftUI page failing the same row, the gap is the
platform's and no further diet closes it. The options then go to the user with their measured numbers:

1. Variant A where it applies, if not already taken.
2. D60's opt-in UIKit pan as the drag source on the lanes where the second gesture is the measured gap.
3. A stated residual, with its number, on the rows and lanes where nothing else is left.

It is never recorded as a known limit without that decision.

**Read at the floor on 27.0, calm (§2.8, R20 to R24; replaces the loaded reading of §2.6).** The gate is reached on
one kind of row and only there:

- **Finger frames.** The bare page with one gesture is at native in milliseconds (0.89–1.11x; 1.02–1.05x like for like,
  no sign test failing) and above it in instructions (1.04–1.12x; 1.30x like for like, 10 runs of 10). The library's
  bare structure is at 1.00–1.18x and 1.20–1.32x (1.17–1.29x and 1.52–1.55x like for like). So however lean the library
  becomes, a finger frame fails §4's rule in instructions, and passes or fails it in milliseconds inside the
  instrument's noise. What is reachable in pure SwiftUI: native's milliseconds, and 1.05–1.3x its instructions.
- **The first touch of a launch.** 14 ms and 65 M for one SwiftUI gesture against UIKit's 2.8 ms and 25 M. The
  attribution run says whether any of it can be warmed.
- **Everything else** has a floor at or below native: the lift (0.79–0.82x for one gesture, 0.88–1.21x for the bare
  structure), the later touch-downs and starts in instructions, the held finger (half of native's milliseconds), and
  the clock frames (0.86x native's deceleration frame). Those gaps are the library's own and Stages 2 to 4 close them.
  (The clock figure set 30 rows against 60: at equal content the stepped clock is 1.71x native's instructions and
  equal in milliseconds, R68.)

So the options for the finger rows go to the user with these numbers once Stages 2 and 4 have shown what is left
(option 2 still needs its own number: a D cell with D60's opt-in pan as the drag source, on the tree that has it; this
branch's demo page has no switch for it). Which unit decides a row on which the floor itself fails one unit and passes
the other is a decision too (§9, decision 9).

**At equal cores (§2.9, R26, R32).** In cycles of frames run wholly on a performance core the one-gesture page is at
native on finger frames (0.93–1.17x) and the library's bare structure at 1.09–1.27x; in instructions 1.11x and 1.37x
(means over every late frame). So with decision 10's unit the gate moves: one gesture passes or fails inside the
noise, and what stands between the library and native after Stage 2 is the bare structure's second gesture and clock,
0.56 M a frame (0.30 M of it SwiftUI's gesture machinery for the catch observer). A fourth option follows, to be
measured on a floor page before anything else: the observer attached only while something can be caught (a view at
rest has nothing to catch), so that a drag from rest runs one gesture. It touches `GestureAttach`, whose every change
has needed the whole UI suite, and D86's rule for 26+; it is listed here, not proposed.

**Read at the floor on 17.5 (§2.11, §2.13, §2.14; R42, R56, R59, R61, R63).** The gate is reached there on two kinds
of row, and by far more than on 27.0:

- **Finger frames.** The bare one-gesture page is 1.7x native in instructions and 1.35–1.45x in milliseconds at 30
  rows, and 2.7x in instructions, 2.2x in cycles at equal cores and 1.26x in milliseconds at 300 rows: 0.082 M per
  row and frame against native's 0.027 M. No arrangement of pure-SwiftUI modifiers around the rows moves it (R61:
  0.078–0.085 M with or without a geometry group, a compositing group, a clip, an offset). The library adds 0.024 M
  per row and 1.9 M per frame to that floor, which Stages 2, 4 and 5 can address; the floor itself they cannot.
- **Clock frames.** A bare stepped spring is 2.2x native's deceleration frame at equal content (R59), and a
  SwiftUI-animated effect stays on the main thread there (R47).
- **Everything else** has a floor at or below native from the second drag on: the later starts, lifts and
  touch-downs, and the held frame.

One page reaches native on 17.5: the rows hosted in a UIKit view and moved by its layer (B1u, R63: 1.01x at 30 rows,
1.14x at 300 in instructions, 1.03x in cycles at equal cores, later lifts and touch-downs below native's). It is a
measured bound, not an option of this design as it stands (§5.7); whether it becomes one is decision 12 of §9.

**Read at the floor on 27.0 at 300 rows (§2.15, R67, R68).** The reading above for 27.0 was made at 30 rows, where
the constant part of a frame hides the cost per row. At 300 rows the one-gesture page costs 2.10x native's
instructions per finger frame, 1.74x its cycles at equal cores and 1.57x its milliseconds; the bare structure
2.31x, 1.95x and 1.58x. Per row 0.039 M against 0.014 M. A stepped clock frame at 60 rows costs 1.71x native's
instructions and the same milliseconds. So on 27.0 the gate is reached on finger frames and on stepped clock
frames as soon as the content is long, exactly as on 17.5 with smaller numbers; only the short page is at native.
Two measured bounds for rows that UIKit moves run on 27.0 next: B1u (a hosted layer, kit scratch outside the
non-negotiables) and BN (SwiftUI's own `ScrollView` with scrolling off, moved through a scroll reader: pure
SwiftUI, appendix B).

### 5.7 Considered and not proposed

- **One SwiftUI gesture instead of two.** The pan's place in SwiftUI's arbitration (Buttons, sheets, native ancestors, D86)
  rests on `DragGesture`. Replacing it reopens every gesture-priority result.
- **Hosting the content in a UIKit view and setting its layer transform.** It breaks S4's render-time transform, the
  environment and preference flow, and the library's premise. Measured since as a bound on a floor page (B1u, §2.14,
  R63): it is the one structure at native's cost per row on 17.5. That does not make it proposed; it makes it a
  question for the user (§9, decision 12).
- **`drawingGroup`, a lower update rate, quantized offsets.** Each changes what is drawn.
- **A display link.** Forbidden by the non-negotiables.

## 6. Behaviour invariants and where each is checked

| Invariant | Stages that could touch it | Check |
|---|---|---|
| Content bodies never re-run while scrolling, zooming, refreshing, collapsing (S4) | 2, 3 | Render counters on every lane; the budget oracle |
| Delegate order and counts; `didScroll` at most once per frame | 1, 3 | `DelegateOrderTests`; Stage 0's cadence counter |
| Drawn positions of every motion (physics calibration) | 3 | Frame-equivalence oracle; calibration rows |
| A touch catches a moving view where it is drawn | 1, 3 | Catch tests, hosted and UI |
| Pixel-identical indicator and header | 2 | Per-leaf equivalence sweeps; existing geometry tests |
| Refresh thresholds and holds | 1, 2 | Refresh suites; pull-to-refresh UI rows |
| Rotation keeps the visible centre (S7); resize during a motion | 1, 3 | Resize suites; the clock stays on for an open resize |
| D11's press rules | 4 | `InteractionGateTests`; press UI rows |
| No animation skips, no one-frame jump | 1, 3, 4 | Presentation-probe step tests; the frame-equivalence oracle |
| Library imports and UIKit scope | all | `scripts/check-uikit-scope.sh` |

## 7. Risks

- **Stage 0 shows the rise is real work, not the host.** Then its cause is the largest single item, and the order of Stages 1–3
  is redrawn around it.
- **The floor page fails against native.** Then Stages 1–2 are still worth their gain, and Stage 6 is reached sooner.
- **Variant C moves the app's content inside a `TimelineView` closure.** D42 and D43 are the precedents for per-OS surprises
  when a view's place in the tree changes. The counters on every lane are the gate, and the stage is dropped if they are not at
  zero.
- **A simulator on a shared Mac cannot resolve differences of a few tenths of a millisecond.** Instructions per frame and the
  budget oracle are the answer. A device would be better.
- **iOS 15 and 16 cannot be measured on this Mac.** Changes to the fallback path are checked on 27f here, and on the M1 Mac's
  15.0 and 16.0 when that lane exists.

## 8. What is not known, and what settles it

| Unknown | Settled by | Read so far (§2.6: instructions, a loaded Mac; §2.7: milliseconds too, a calm Mac; 27.0 only) |
|---|---|---|
| Why cost rises 2.5–5x about 0.1 s into a motion (F3) | Instructions and cycles per frame; an idle host; a device | Settled (R11, R26): instructions flat; about 0.3 s after a touch the host moves the thread to an efficiency core, 5–6x the cycles per instruction, and the performance core's clock falls to 1.35 GHz. What a phone does: a device |
| What a held finger costs on the native page | The held-finger row | 0.60–0.62 M a frame; D 0.57 M (R4); 1.0–1.1 ms against D's 1.1–1.2 (R16) |
| Where D's dropped frames on 27.0 sit (F10) | Raw rows kept | The first touch-down of a launch and the lifts (R15) |
| How much of the start and of the 17.5 lift is first use (F4, F5) | The second-drag rows; a profile of the lift | 27.0: the lift none; the start: native's own first use is dearer; the first touch-down 17–20 ms (R12 to R14). 17.5 (R45, R46, R60): first use adds 11 M to the first start and 26–57 M to the first lift; the rest of a start and a lift there is paid at every drag and grows with the content |
| Release against Debug on these rows | The Release lane | Debug +11 % per finger frame, and 46–49 ms once at the first lift (R19) |
| The pure-SwiftUI floor against native | Appendix B, B1 against B0 | 0.98–1.10x NT, about 1.2–1.3x NTs (R2, R3) |
| Whether a clock frame really takes two passes, and what one pass saves | B5 against B4 | 6 % of the bare frame (R7) 17.5: 1–2 % (R47) |
| Where a SwiftUI-animated effect runs off the main thread | B6, with a main-thread counter per lane | 27.0 preferred: 142 of 147 evaluations (R7, R24). 17.5: none of 148 (R47); why is not read. The forced path open |
| Native's `didScroll` cadence under the same drag | The cadence counter on NT | One touch event per frame or none (R9) |
| Whether pure SwiftUI can reach native at all | The floor pages on a calm Mac | 27.0: finger frames at native in ms, 0.93–1.17x in performance-core cycles (§2.9) and 1.04–1.12x in instructions (1.30x like for like); the first touch 2.6x in instructions and 5x in ms, the excess all the Swift runtime's lookups for SwiftUI's gesture types, which a native page with controls in its rows pays more of (R27); every other row at or below native (§2.8). 17.5: queued after its verdict run 17.5 (§2.11): no on finger frames, by more than noise: the one-gesture page is at 1.35–1.45x native in milliseconds, 1.33–1.42x in efficiency-core cycles and 1.7x in instructions (R42); a bare clock frame over 30 rows costs more than native's deceleration frame over 60 (R47). Held, and at the later lifts, starts and touch-downs, the floor is at or below native (R44, R45) |
| Whether cost grows with content | The size sweep | Yes on both lanes by the verdict runs' three sizes (§2.10, R34): a row costs D 0.11–0.12 M per finger frame on 17.5 and 0.05 M on 27.0, native 0.025–0.028 and 0.02 M. The sweep on 17.5 (§2.13, R56): native 0.027 M, the bare one-gesture page 0.082 M, the library 0.107 M per row and finger frame, linear from 30 to 3000 rows. The sweep on 27.0 (§2.15, R67): native 0.014 M, the bare one-gesture page 0.039 M, the library 0.047 M (with a `Button` and a `Toggle` a row: native 0.025 M, the library 0.150 M) |
| What the per-row work of a 17.5 frame is (R34), and what the first lift there uses for the first time (R35) | An attribution run on 17.5 (`attr175`) | Read (§2.12, R51, R54): the per-row term is in the update that draws the write, its leaf the Swift runtime (identities compared, existentials cast per row); the first lift's first use is conformance lookups under one traversal of the graph |
| Why a held frame costs D 10–12 % more cycles than native on 17.5 at equal instructions (R36) | The floor pages on 17.5 (B1 against B3: the clock's tick) | Read (R44): it is the clock. Without it a SwiftUI page holds at 0.40 ms against native's 0.75, with it at 0.78; the library adds 0.07 |
| What the process does off the main thread at the first touch and the first start on 17.5 (R37) | A sampler that follows every thread, or Instruments | Open: not planned; it is not main-thread time |
| What the lift, the start and the touch-down frames do (R12 to R14) | The attribution suite at 4000 Hz | Read (R29 to R31): graph updates inside the observable writes, the flip's environment and accessibility work, gesture machinery; the library's own code 3–4 %. The touch-down's 3.2 M of gesture machinery is named (R31): event binding, gesture values rebuilt (0.9 M of it the pinch on a page that cannot zoom), deeper hit testing |
| What the pinch costs a page that cannot zoom, per touch-down and per finger frame, and whether a gesture disabled by name is free (R31) | Floor pages B23p, B23q | Open: pages written, not yet run |
| What the first touch of a launch pays for, and whether once per process or once per page (R12) | The floor and attribution runs; a second page in one launch | Read (R27): 71–75 % conformance lookups of the Swift runtime for SwiftUI's gesture types. Once per process: inferred, not run |
| Whether a native page with a SwiftUI gesture in its rows pays the first-touch lookups too (R27) | The size sweep's native page with controls; floor page B0g; a sampled run of both | It pays 190–192 M at its first touch-down (three kit-check runs; the ZTron page on the same rows 240–241 M). That they are the same lookups: not sampled yet |
| What the ZTron page's first start spends 127 M on when the rows hold controls (R27) | The size sweep; a sampled three-drag run of the pair | Open: the flip reaching the controls is the candidate. On 17.5 the first start and lift cost 273 ms and 291 ms at 300 rows with controls (R57); `floor2` and `floor4` measure the flip alone, with and without controls |
| Why an observable write runs a graph update inside its setter, and what makes several writes one update (R30) | A floor page with two writes in one gesture callback | Read in the stacks and the source (R30): one event's writes carry two transactions (offsets unanimated, flags plain) and each change of transaction flushes the pending one; 2.7 M per start, 1.5 M per lift. The rule in isolation and each remedy's gain: floor page BW, to be added |
| On which kind of core the unsampled verdict runs' frames ran (R26) | The verdict cells again with the split (`sp27p`) | Queued (last in the chain). 17.5's verdict run had the split: late, held and lift frames on efficiency cores at 30 rows, finger frames on performance cores at 300 (§2.10, §2.13) |
| What the dearest frame of a first drag is (F8) | The attribution | Settled (R28): the accessibility runtime's image scan, on every page, because XCUI switches accessibility on |
| Whether pure SwiftUI can reach native on 17.5 | The floor pages, the size sweep, the third set | No (R42, R56, R59, R61): a finger frame's floor is 1.7x native's instructions at 30 rows and 2.7x at 300, a clock frame's 2.2x, and no arrangement of modifiers moves it. Rows moved by a UIKit layer are at native (R63; decision 12). Reopened by §2.18 (R83): that floor is for rows whose background reads the safe area, which is 43 % of the library's finger frame at 300 rows; rows in SwiftUI's own scroll view moved through a reader cost 1.47x native (R82). The bare page with plain rows, and with its rows inside a scroll view that cannot scroll: suite `rowsbg`, queued Since the seventh set (§2.20): yes in time and within 1.18–1.23x in instructions, as a floor, with the rows inside a scroll view that cannot scroll and is moved whole (R91); below native with an effect that layout ignores (R92, a bound). The library's own work is on top of either |
| Whether pure SwiftUI can reach native on 27.0 | The size sweep (§2.15) | On short content yes: the one-gesture page is at native at 30 rows (1.04x instructions, 0.74x milliseconds). On long content no (R67): 2.1x native's instructions and 1.74x its cycles at equal cores per finger frame at 300 rows, 0.039 M per row against 0.014 M; a stepped clock frame 1.71x at 60 rows (R68). The bounds for rows moved by UIKit (B1u, BN) and the seventh set (`rowsbg`: plain rows, a scroll view that cannot scroll, 3000 rows) are queued on this lane |
| Whether every drag pays the start and the lift that grow with the content (R57) | The library page at 300 rows with three drags | 17.5: yes (R60), 1.30 and 1.17 M instructions per row, 31–37 ms each at 300 rows. 27.0: yes (§2.16, R71): 219–221 M and 232 M at each of three drags at 300 rows (R66: 0.78 and 0.82 M per row, 17.6 and 32 ms at 300 rows, a second each at 3000, with an accessibility client) |
| Whether D11's flip alone reproduces it, and which half | Floor pages BF, BFd, BFh, BFe at 300 rows, plain rows and rows with controls | 27.0 (§2.16, R72, R73): the flip adds 96 M per edge to the bare page, all of it the `.disabled` half, the same for a custom environment key, nothing for the hit-testing half; the library's edges are 2.0–2.1 times the flip page's because its accessibility attachments are three times as many (three gesture modifiers above the content: checked by BF2 / BF3, queued). 17.5: queued (`floor2`, `floor4`) |
| What a drag's start and lift cost without an accessibility client | The attribution of `edge`; the sixth set (rows hidden from accessibility); a run without XCUI | 27.0, measured by hand (§2.17, R77 to R79): at 300 rows 23–25 M for the start's dearest frame and 33 M for the lift's, of the 220 and 232 M under XCUI; at 3000 rows 597–666 M (51–64 ms) and 566 M (76–82 ms) where XCUI reads a second each; close to linear in the rows. The estimate (33–43 and 64–81 M) was too high. The sixth set bounds the same under XCUI (running). 17.5: not run by hand |
| Whether the floor's finger frame grows faster than the rows on 27.0 (R80: every row's layer is re-inserted in every frame) | The bare page at 3000 rows, sampled (`edge2`: `rel-BW0r3000`) | The library's does (0.047 M a row up to 300 rows, 0.090 M from 300 to 3000; 258.5 M a frame at 3000 against native's 43.5 M), and the bare page makes the same call at 300 rows. Answered (§2.19, R88): the bare page's update costs 216 M at 3000 rows against native's 44 M (4.9x), 70 M of it the re-insertion; the growth is the floor's, and the library adds 14–17 % |
| What the first-touch frame of 0.95 s with 600 controls is (R69) | The attribution of `edge` | 27.0 (§2.16, R76): SwiftUI's responder-based hit test, asked by a system gesture recognizer of UIKit's at the start of every drag, 97 % of 9 000–10 100 M on the bare page; whether native pays it at every drag is in the sixth set. 17.5 does not have it |
| What makes the library's finger frame 1.9 M dearer than its bare structure on 17.5 (R50, R64) | Floor pages B23L and B23M (the library's static wrappers, by mask); the library page with parts switched off | Not the transacted write (R64). Open: queued (`floor4`) |
| What a phone's scheduler does with these frames (R11) | A device | Open (decision 6) |
| Whether a flush performed from the gesture is drawn with the move | BP per lane | 27.0: no, one frame late (R8, R25). 17.5: yes, the block runs before the update (R48). The synchronous flush is right on both; the forced path is not probed and does not need to be if Stage 1 uses that form |

## 9. Decisions for the user (proposed D127)

1. **The reading and the pass rule.** Accept §2.4's corrections and §4's per-phase rule in place of item 108's pooled windows.
   Recommended: yes. **ACCEPTED 2026-12-23.**
2. **The verdict build.** Release carries the verdict and Debug is reported (§4), or both must pass. Recommended: Release.
   **ACCEPTED 2026-12-23: Release.**
3. **`didScroll` cadence (Stage 1), only if a lane ever delivers two touch moves in one frame.** Either the wording becomes
   "once per delivered touch move", which is UIKit's own cadence, or the clock stays on during a drag while a delegate or an
   observer is attached on that lane. Recommended: the wording, after Stage 0 shows native's count. Read so far: no frame
   with two moves (§2.6, R9), and Stage 1 itself may be dropped (§5.1).
4. **Variant A (Stage 3).** It is pure SwiftUI and inside the non-negotiables, but it changes what drives a motion, and it is
   close in mechanism to the lead D109 dropped. Recommended: decide after B6's numbers. B6's first numbers (§2.6, R7): half
   the bare clock frame, at native's spring-back level, on 27.0 preferred. Still recommended: decide after the calm run
   and after Stage 2, on the rows that still fail.
5. **Stages 4 and 6**, only if reached: the `.disabled` flip's remedies and the residual options. Measured since
   (§2.9, R30, R31): the flip costs 1.5 M of environment checks and 2.5 M of accessibility attachments per lift, 0.5 M
   and 2.7 M per start, of D's 11–12 M over its bare structure at each; a fling's lift 6.3 M and 12.8 M. Stage 4 is
   reached by the measurements; its first item (one update per turn) needs no ruling, this one does. Measured at
   300 rows on 27.0 (§2.16): the `.disabled` write costs 96 M per edge on the bare page and about 200 M in the
   library, at every drag; two thirds of the library's is accessibility attachments (only with an accessibility
   client, quadratic in the rows), the rest is paid by every user; the hit-testing half is free. The candidates
   are listed at §5.4; the one that costs nothing per row cancels the content's touches in UIKit at the drag's
   recognition (item 135's proposed D123, iOS 18 and later). Measured without a client (§2.17): the write costs
   23 M per edge on the bare page and the library's edges are 23–25 M (start) and 33 M (lift) in their dearest
   frame, so nine tenths of what §2.16 measured is the client's; at 3000 rows the edges are frames of 51–82 ms
   without a client and of a second with one. Measured per gesture modifier (§2.19, R86): with a client the flip
   costs a fan-out of 36–37 M plus 61 M for EACH gesture modifier above the content at 300 rows, and the library
   has three. So there are two levers, not one: no environment write at the edges, and fewer gesture modifiers
   above the content (one in place of three is worth two thirds of the client's term and nothing without a
   client). Both stay the user's; nothing is built.
6. **A device**, if one can be attached, for one lane of Stage 0. Since §2.7 (R11) it matters more: the simulator's
   milliseconds follow the Mac's power management (an instruction costs 4–5 times the cycles a few frames into a
   motion), so a device lane is the only reading of what a phone does with these frames.
7. **`proc_pid_rusage` in the kit's meter.** The macOS SDK declares it (`libproc.h`, marked available from iOS 7). The iOS and
   simulator SDKs ship its result type (`rusage_info_v4` in `sys/resource.h`) and not `libproc.h`, so the scratch meter would
   declare the function by hand (checked in Xcode 27.0's three SDKs). Kit only, never the library. The public route is
   `XCTCPUMetric`, which gives instructions for the whole app over one measured block: one number per run, not per frame,
   and not yet tried on a simulator. Recommended: yes for the kit, because F3 needs the per-frame number. The fallback is
   `XCTCPUMetric` per run and time alone on an idle Mac. **ACCEPTED 2026-12-23.** The counter is the whole app process's
   (every thread), since the per-thread counters have no declared interface.
   **Built beyond this, and ACCEPTED 2026-12-23 ("I accept it"):** the process's count turned out unusable (an idle app's
   other threads retire up to 22 M instructions in a frame against the main thread's 0.08 M), so the kit's scratch meter
   also reads the main thread's own counters with `proc_pidinfo` and the flavor `PROC_PIDTHREADCOUNTS`, looked up by name.
   That flavor is not in any SDK header. It is in the kit's demo overlay only, never in the library, and every number of
   §2.6 comes from it. The acceptance covers the kit's scratch meter and nothing else.
8. **What counts as equal (§4's rule as coded; proposed 2026-12-27).** The kit passes a row only when the sign test does
   not fail and D's median and 95th percentile are at or below native's. Rows in which the two pages do the same work
   (held, at rest, idle: 0.14 M instructions against 0.14 M) then fail on 0.01–0.15 ms about half the time (§2.7, R16).
   Proposed: such a row is reported EQUAL and counts as a pass when the sign test fails in neither unit and the
   instruction medians are within 2 % of each other; everything else stays as strict as it is. Recommended: yes. Until
   decided, the tables keep the strict letters and the text says which rows are equal.
9. **The finger rows' target, now that the floor is measured (proposed 2026-12-27; §2.8, §5.6).** The smallest
   pure-SwiftUI scroller is at native in milliseconds on finger frames and 4–12 % above it in instructions (30 % like
   for like), so decision 1's two-unit rule cannot be met on those rows without UIKit. The choices: (a) keep the rule
   and take the finger rows to §5.6's options after Stages 2 and 4 (D60's opt-in UIKit pan as the drag source, measured
   first); (b) on rows where the bare page fails one unit and passes the other, let milliseconds decide and record the
   instruction ratio beside it; (c) a stated residual. Recommended: (a), because the instruction unit is the one that
   the host does not move (§2.7, R11) and the user's bar is native without appeal; the decision is not needed before
   Stages 2 and 4 have run.
10. **The verdict's time unit (proposed 2026-12-27; §2.9, R26).** Decision 1 judges a row in busy ms and in
    instructions. Busy ms on this Mac depend on which kind of core the host gave each page's frames, and the heavier
    page gets the faster one (one drag of the attribution run: D at 0.48x native's milliseconds with 1.8x its
    instructions). Proposed: the time unit becomes the cycles of frames that ran wholly on a performance core, with
    the number of such frames on each side (a row with too few is SHORT); busy ms stay in every table as read, and
    instructions stay the second unit. It is the stricter unit for D (finger frames 1.49–1.80x against 1.28–1.38x in
    ms). Recommended: yes. Until decided the tables carry all three and no letter changes.
    **Amended after the 17.5 runs (§2.10, R36, R39; §2.13): one kind of core, not always the performance core.** On
    17.5 at 30 rows both pages run the late, held, lift and clock frames on efficiency cores, and at 300 rows every
    page's finger frames run on performance cores. So the proposed unit is the cycles of frames that ran wholly on
    one kind of core, the same kind on both sides: the performance core where both pages have enough such frames,
    otherwise the efficiency core (the kit's `Pcyc` and `Ecyc` columns). The proposal is otherwise unchanged.
11. **The first touch of a launch as a row (proposed 2026-12-27; §2.9, R27).** It is 71–75 % conformance lookups that
    the Swift runtime does once per process for SwiftUI's gesture types. The kit's native page has no SwiftUI gesture
    in its content and so never asks; with a `Button` and a `Toggle` in each row it spends 190 M at its first
    touch-down (R27). Proposed: judge the first touch on the pair with controls in the rows (the size sweep's `nhc`
    pair, three drags), where both pages build a gesture graph, and keep the plain pair's first touch as a reported
    row without a letter. Recommended: yes, once the calm size sweep and a sampled run of that pair are in. Until
    then the row stays as §4 has it.
12. **The floor on long content (raised by the measurements, 2026-12-27; §2.13, §2.14, §2.15, §5.6; first worded
    for 17.5 alone, reworded after 27.0's size sweep).** The smallest pure-SwiftUI scroller, rows moved by one
    effect under one gesture, costs more per row than UIKit's scroll view on both OS lines measured. On 17.5: 1.7x
    native's instructions per finger frame at 30 rows and 2.7x at 300 (1.35–1.45x and 1.26x in milliseconds), a
    clock frame 2.2x, and no arrangement of SwiftUI modifiers changes it (R61). On 27.0: 1.04x at 30 rows and 2.1x
    at 300 (1.74x in cycles at equal cores, 1.57x in milliseconds there), a stepped clock frame 1.7x; by the two
    sizes measured the bare page passes 1.2x native's instructions at about 50 rows of the test's kind. So the bar
    (at or below native, 20 % over being unacceptable) cannot be met on long eager content by a pure-SwiftUI content
    transform, however lean the library becomes; on short content the floor is at native on 27.0 and not on 17.5.
    The choices: (a) a stated residual for long eager content, with such content steered to the lazy stack, where
    the rows in the tree are the ones on screen; (b) a spike of the content hosted in a UIKit view and moved by its
    layer: the one structure measured at native's cost so far (R63, 17.5), and a change to the non-negotiables that
    only the user can make (the environment, preferences, focus, named coordinate spaces and anchors would have to
    cross a hosting boundary; S4 would need its wording; D87 and D60 are the precedents for scoped UIKit);
    (c) decide after the two bounds are read on both OS lines: B1u on 27.0 (suite `floor3s`), and BN (suite
    `floor5`), rows in SwiftUI's own `ScrollView` with scrolling off, moved through a scroll reader, which says
    whether rows can be had at native's cost per row without UIKit code. BN is a bound too, not a proposal: offsets
    past an edge, zoom, insets, the behaviours a real scroll view brings with it and iOS 15, which has no
    `scrollDisabled`, are all open. (iOS 15–16's own floor cannot be measured on this Mac: the forced lane runs the
    fallback code on 27.0's SwiftUI. The second Mac's 15.0 and 16.0 simulators could.) Recommended: (c) now, since
    nothing of Stages 2 and 4 depends on the answer. Not decided, and nothing is built for it.
    A fact added by §2.17 (R80): on 27.0 the library's finger frame at 3000 rows is 5.9x native's instructions
    (258.5 against 43.5 M, 17.7 against 5.2 ms), and the excess grows faster than the rows, because SwiftUI
    re-inserts every row's layer in every frame of a page that moves its rows by an effect above them. The bare
    page at that size is measured (§2.19, R88): 216 M an update against native's 44 M (4.9x), 70 M of it the
    re-insertion, whose cost per row grows with the rows. On 27.0 the floor on long content is this.
    Facts added by §2.20's 27.0 lane (R95 to R98): (d1) holds on 27.0 (1.20x native's instructions at 300 rows,
    1.28x at 3000, 1.16x its milliseconds); (d2) alone does not (1.2x to 3.6x: 27.0's cost is the display list's);
    (b) is below native there (0.87–0.89x); and the geometry group is the larger part of the bare page's frame at
    3000 rows on 27.0 (R97), a term (d1) removes with the same change. Recommended: a spike of (d1), zoom first,
    after the eighth set is read; (b) as the fallback if (d1)'s hazards do not close.
    Facts added by §2.20 (17.5, the seventh set): (d) exists, in two forms, as floors. (d1) the content inside a
    native scroll view that cannot scroll, moved whole: 1.18–1.23x native's instructions per finger frame and
    1.02–1.12x its milliseconds at 300 and 3000 rows, the cost of UIKit-moved rows without UIKit. (d2) the
    transform ignored by layout while the content moves: 0.87x native's instructions, and content that reads
    geometry sees the move at rest only, so it could only be an option. "Consume more safe-area edges" is not a
    form of (d): it changes nothing. What each costs in behaviour is in §2.20; the library's own work stays on top
    of either. Recommended now: read 27.0's lane and the eighth set (the library with (d1)'s structure through its
    public API), then choose between a spike of (d1), a spike of (b), and (a).
    Facts added by §2.18 (17.5, the fifth set): both bounds are read there. B1u is 1.13x native's instructions per
    finger frame at 300 rows (0.93x in milliseconds). BN is 1.47x (1.13x in milliseconds), half the bare page's
    frame, and its excess is the scroll reader's own update at every event. And the floor that this decision
    starts from is the floor for rows whose background reads the safe area: that resolution is 43 % of the
    library's finger frame at 300 rows (R83), and a scroll view does not pay it. So a fourth choice may exist
    inside pure SwiftUI, (d): end the content's safe-area chain as a scroll view does. Whether anything public
    ends it, and what the bare page then costs, is what the seventh set measures (`rowsbg`). Recommended now: wait
    for it before choosing among (a), (b) and (c).

## 10. Order of work

1. Stage 0 (one or two sessions, and one idle-Mac run of about 3 hours). Nothing else starts before its exit.
2. Stage 1, then Stage 2 in two parts (host leaf and indicator; header chain), each with its gate run.
3. Stage 3: the floor pages decide. Variant C if B5 beats B4.
4. Stage 4 as soon as its attribution exists. The 17.5 lift (F5) does not wait for the other stages.
5. Stage 5 and Stage 6 as their data requires.

**Proposed after §2.6, once the calm run confirms it:** Stage 0's exit, then Stage 4's attribution and Stage 2 together
(the largest ratios and the largest share), then what is left decides Stage 3 (variant C or A) and whether Stage 1 is
worth its change; Stage 6 is prepared early, because the floor reading says it will be needed for finger frames.

**After the calm run (§2.7):** confirmed for finger frames (1.7–2.65x in instructions, 1.28–1.48x in milliseconds) and
corrected for the lift and the start (2.1–2.9x and 1.3–2.1x, not 9–10x and 4–5x). The order stands, and Stage 4 gains
the first touch-down (R12). Stage 0's exit still needs the 17.5 tables, the floor pages, the attribution table and the
size sweep, which are running. Starting Stage 2 or Stage 4 in the library needs the user's word.

**After the attribution run (§2.9):** Stage 4 first, because its two mechanisms are named and bounded (one update per
turn needs no ruling; the flip is decision 5), then Stage 2 (0.76 M of a finger frame without a header, 1.55 M of a
header's, 2.3 M of a clock frame), then Stage 3 and Stage 1 on what is left, which the measurements say is little.
Before any library change, in the kit: the second set of floor pages (appendix B; `phases.py` reads the split since
04:54), and the verdict cells with the split (`sp27p`, queued). Stage 0's exit then lacks only 17.5, the forced path and the size
sweep.

**After 17.5 (§2.10 to §2.14):** the order stands and its reasons are stronger. Stage 4 first: on 17.5 every start
and every lift costs 1.2–1.3 M instructions per row of content, two dropped frames at every touch of a 300-row page
and seconds at 3000 rows, which no other row of the table comes near; its candidate cause is the flip (decision 5)
and is measured alone next. Then Stage 2 and Stage 5 together, whose reach on 17.5 is the library's own 1.9 M per
finger frame and 0.024 M per row. Stage 3 changes nothing on 17.5 (the animated effect stays on the main thread
there, one pass saves nothing) and Stage 1 is worth 0.2–0.3 M a frame: both stay last and are decided on 27.0's
numbers. What no stage reaches on 17.5 is the floor itself (decision 12).

**After 27.0's size sweep (§2.15).** The order stands, with one more reason for each step. The edges are on the
current OS too (17.6 ms and 32 ms at 300 rows, a second each at 3000), so Stage 4 is first on both lines. Stage 2 and
Stage 5 reach the library's own part: little per row on plain rows (0.005 M of 0.047 M), most of it on rows with
controls (0.150 M against native's 0.025 M). Stage 3 on 27.0: at equal content variant A is the one clock variant
below native and variant C buys 4 % (R68), so the stepped clock's floor fails in instructions there as well. And
the floor question is the same on both OS lines (decision 12, reworded for that). Stage 0's exit lacks the forced
path (queued).

**After the edges were attributed (§2.16).** Stage 4's first item is one write (D11's `.disabled` above the
content) and its remedy is decision 5. It is worth, per edge at 300 rows, 64–81 M of a lift and 33–43 M of a start
to every user, and three times that to a session with an accessibility client; with 3000 rows the second figure is
a frozen second. Nothing else in the plan removes as much with one change, so it stays first, and it needs the
user's ruling before it can start.

**After the run without a client (§2.17).** The figures of the last paragraph for "every user" were estimates and
were too high: measured, the write is worth 23 M an edge at 300 rows to a user without an assistive technology
(half of a lift) and about 200 M to a session with an accessibility client. The order stands. Stage 4's first item
is still the one change that removes the most for accessibility users and UI tests, and the frames of a second are
theirs. For the common user on long content the finger frame is now the larger item by far (258.5 M and 17.7 ms a
frame at 3000 rows against native's 43.5 M and 5.2 ms), and it is the floor's: decision 12 gains weight, and its
bounds on 27.0 (`floor5`, `floor3s`, the bare page at 3000 rows in `edge2`) are the next readings.

**After the fifth set on 17.5 (§2.18).** The order of the stages stands. What changes is what Stage 5 may hold: the
largest single item of a finger frame on long content on 17.5 is the rows' background resolving the safe area in
every frame (43 % at 300 rows), and native's scroll view does not pay it. The seventh set (`rowsbg`) runs before
the rest of the queue on both OS lines, because its answer decides how decision 12 is put to the user: if the bare
page with the chain ended is near native, the floor on long content is not the obstacle that §2.11 to §2.15 took
it for, and the remedy is a change of structure inside pure SwiftUI.

**After the seventh set on 17.5 (§2.20).** The floor on long content has a pure-SwiftUI answer on 17.5, measured
as two floors: a scroll view that cannot scroll around the content, moved whole (R91), and a transform that layout
ignores (R92). Stage 0 goes on with 27.0's lane of that set and with the eighth set, which puts the first
structure around the library's own content through its public API. Nothing is built in the library, and which of
(a), (b), (d1) and (d2) is spiked is decision 12, the user's.

**After the sixth set on 27.0 (§2.19).** Two things are settled. The edges with a client are the flip times the
number of gesture modifiers above the content, so decision 5 has a second lever (fewer modifiers) beside the first
(no write). And the finger frame's faster-than-linear growth on 27.0 is the floor's own, so Stage 5 cannot remove
it and decision 12 has to: the seventh set and `floor3s` on 27.0 are read for a structure that keeps the rows'
layers out of the per-frame update.

None of this blocks the fold of `claude/cool-stonebraker-0015c9`, which stays the user's call. The stages build on the fold
candidate.

## Appendix A: recomputing §2.2

```python
import gzip, statistics as st, collections
runs = collections.defaultdict(list)
for line in gzip.open('scripts/cost/reference/nt-runs.tsv.gz', 'rt'):
    p = line.rstrip('\n').split('\t')
    if p[6] != '-': continue                      # kept runs only
    runs[(p[0], p[2], p[3])].append(([float(x) for x in p[12].split(',')], float(p[7])))
med = st.median
for lane in ('27p', '27f', '175'):
    for cfg in ('nh', 'long', 'short'):
        for side in ('D', 'NT'):
            rs = runs[(lane, side + '-' + cfg, 'n')]
            late = sorted(x for r, _ in rs for x in r[25:58])
            print(lane, cfg, side,
                  'start %.2f' % med([s for _, s in rs]),
                  'early %.2f' % med([x for r, _ in rs for x in r[2:6]]),
                  'late %.2f p95 %.2f' % (med(late), late[int(.95 * len(late))]),
                  'lift %.2f' % med([max(r[61:65]) for r, _ in rs if len(r) > 65]),
                  'after %.2f' % med([x for r, _ in rs for x in r[67:92]]))
```

For `f` use frames 8–15 for the mid pull, 20–22 for the lift and 26–50 for after the lift.

F3's and F8's numbers come from the same `runs`, continuing the script (run it from the repository root):

```python
# F3: the median of each frame index (here 175, nh, n, the first 30 frames)
for side in ('D', 'NT'):
    rs = [r for r, _ in runs[('175', side + '-nh', 'n')]]
    print(side, ' '.join('%.1f' % med([r[i] for r in rs if len(r) > i]) for i in range(30)))
# F8: the frame index of each run's first frame above 6 ms (here 27p, nh, n; None = no such frame)
for side in ('D', 'NT'):
    rs = [r for r, _ in runs[('27p', side + '-nh', 'n')]]
    first = [next((i for i, v in enumerate(r) if i >= 2 and v > 6), None) for r in rs]
    print(side, sorted(collections.Counter(first).items(), key=lambda kv: (kv[0] is None, kv[0] or 0)))
```

F9 and F6 are the same per-frame medians read past the lift (frame 62 at `n`, frame 20 at `f`). F10 counts column 10 of the
file. F11 and F12 come from logs that are not in the repository (named in each finding), so they cannot be recomputed here.

## Appendix B: the floor pages (Stage 0, item 8)

All in the kit's scratch overlay, the same 30 rows as `nh`, no library code.

| Page | What it is | Answers | Read on 27.0 (§2.6, a loaded Mac; M instructions per touch event. The calm run, per frame in ms and M: §2.8) |
|---|---|---|---|
| B0 | Native `ScrollView` (today's NT; NTs = the same inside the safe area, the floor pages' viewport) | The reference | 2.44–2.68 per touch event; NTs 2.00–2.20 |
| B1 | Rows under one `GeometryEffect`, a `geometryGroup`, a clip; one `DragGesture(minimumDistance: 10)` writing one observable value read by one leaf | The smallest pure-SwiftUI finger frame | 2.63–2.68 |
| B2 | B1 and a second simultaneous observer gesture | The second gesture's cost (cause E) | 3.10–3.64: about +0.5 |
| B3 | B1 and a ticking `TimelineView` with an empty `onChange` | The tracking clock's cost (cause A) | 2.72–2.82: +0.1 to +0.2 |
| B23 | B2 and B3 together, the clock from touch-down to the lift (added with the kit) | The library's structure while a finger tracks, bare | 3.07–3.18 (D: 4.36–4.43) |
| B4 | A closed-form spring, stepped: tick, `onChange`, write, body, effect | Today's clock-frame structure, bare | 1.61 per frame |
| B5 | The same spring, the effect built in the `TimelineView` closure from `sample(at: date)` | Variant C's gain | 1.52 per frame |
| B6 | The same spring, a linear animation of one scalar, `effectValue` sampling; counts main-thread evaluations | Variant A's gain and reach | 0.84 per frame; 142 of 147 evaluations off the main thread |
| BP | B1 with the flush probe (added with the kit): the gesture performs a block on the run loop that writes a second value; the marks of each display frame are filed in order | Stage 1's open point: is a flush performed from the gesture drawn with the move, per lane | No: after the update, one frame late (58 of 62 frames) |

The second set (after the runs of 2026-12-27, §2.9; in the kit since df8e3d7, suite `floor2`, every cell with the
sampler):

| Page | What it is | Answers |
|---|---|---|
| B0g, B0b | The native page in the floor pages' viewport with a tap gesture on every row (B0g), with every row a `Button` (B0b) | What a native page with one SwiftUI gesture or control pays at its first touch (R27, decision 11). The size sweep's page with a `Button` and a `Toggle` per row already shows 190 M |
| NT-nhc, D-nhc with three drags | The size sweep's pair with controls under program `n3` | What both pages' first touch is made of, and whether the ZTron page's 127 M at its first start comes back at a second start (R27, decision 5) |
| BW0, BW1, BW3, BWc | B1 with the library's edge writes (a gesture state, a flag read by one leaf, one more offset at the lift): in one transaction (BW0); with the library's transactions and order, the offsets inside `withTransaction(disablesAnimations)` and the flag plain (BW1); BW1 with the lift reordered to one change of transaction (BW3); every write plain and the leaf's own `transaction` modifier disabling animations (BWc) | Does a change of transaction inside one event run a graph update inside the write (R30), what does each cost, and what do Stage 4's candidates (a) and (b) save? |
| BF, and BFc against BW0c | BW0 with the flag flipping the library's two content gates (`.disabled` between the geometry group and the effect, hit-testing above the effect), on plain rows and on rows with controls | What the gates' flip costs per row at a start and at a lift (R30, R31) |
| B2d | B3 with the observer gesture attached by name and disabled (18 and later; before: masked to the subviews) | Whether a gesture disabled by name is free in a finger frame (R31); with B3, whether the gesture or the clock has the rows' responders refreshed in every frame (R51) |
| B23p, B23q | B23 with a simultaneous magnify gesture that does nothing (the library's pinch on a page that cannot zoom); the same gesture attached by name and disabled | What the pinch costs a page that cannot zoom, per touch-down and per finger frame (R31, §5.4) |

Not built: BWu (the offset unanimated and no flag; BW0 against B1 and BW1 against BW0 bracket it) and B2m (B2 with
the observer attached only while the page moves: §5.6's question, asked only if Stage 6 is reached).

The third set (after the floor and the attribution on 17.5, §2.11 and §2.12; suites `floor3` and, with the sampler,
`floor3s`), at 30 and at 300 rows: B1 with one thing changed between its rows and its effect, chosen once in a view
that is never re-evaluated.

| Page | What it is | Answers |
|---|---|---|
| B1v | B1 through the set's wrapper, nothing changed | The wrapper's own cost: it must read as B1 |
| B1n, B1c, B1g, B1k | B1 without the geometry group (B1n); with a compositing group in its place (B1c) or between it and the effect (B1g); with the rows clipped to their own bounds between the group and the effect (B1k) | Whether something between the rows and the moving transform stops a finger frame's work per row (R51), on each OS |
| B1o | B1 moved by `.offset(y:)` in the `GeometryEffect`'s place | Whether SwiftUI's own offset costs less per row than a geometry effect |
| B1a against B1, B0a against B0p | B1 and the native page with their rows hidden from accessibility (B0p = the native page with the plain rows in the floor pages' viewport) | What part of a frame is the accessibility that XCUI switches on (R29, R49) |
| B23t | B23 with the offset written inside the library's transaction, as `ZTronScrollState.writeDragOffset` writes it | Whether a transacted write under a ticking clock is drawn in an update of its own beside the tick's (R50): Stage 1's bound on 17.5 |
| B1u | The rows in a hosting controller of their own inside a UIKit view, moved from the gesture by that view's transform; no SwiftUI view reads the offset | What a frame costs when it is the gesture and one layer change: the bound of the option §5.7 lists as not proposed. A measurement in the kit's scratch, not a proposal |

The fourth set (after the attribution and the size sweep on 17.5, §2.12 and §2.13; suite `floor4`, every cell with
the sampler), at 30 and at 300 rows: what the library has between its rows and the screen, piece by piece.

| Page | What it is | Answers |
|---|---|---|
| B1s | B1 with the library's three named coordinate spaces, two under the geometry group and one above the effect | Whether named spaces in a moved row's transform chain cost per row (on 17.5 a finger frame compares coordinate-space names per row, twice as often on the library page as on the bare structure; §2.12) |
| B1i | B1 with `.ignoresSafeArea(.all, edges: .vertical)` above the effect, as the library's viewport has | Whether the safe-area modifier changes what each row's background resolves per frame (R51) |
| B1e | B1 with rows whose background does not read the safe area (`ignoresSafeAreaEdges: []`) | What part of a moved row's cost is its background resolving the safe area through the moving transform (R51). The rows are the app's, so this sizes the rule; it is not a library change |
| B1x | B1 moved by a visual effect's offset (17 and later) in the `GeometryEffect`'s place | Whether a visual effect moves rows for less per row. If it does, whether hit-testing follows the drawn rows has to be checked before it is an option |
| B23L | B23t with everything the library puts around its content that does not change during a drag, in the library's order: the backdrop's and the overlays' slots, two environment values, the size measure with its transaction hook, two named spaces, the header's reserve, the layout host, the layer group, `.disabled`, the shape shift, the completion observer's transaction hook, hit-testing, the viewport's named space, the safe area. No library code | The chain B23, B23t, B23L, D splits the library's excess over its bare structure into the transacted write, its static wrappers, and its own per-frame bodies and code (Stage 2's and Stage 5's reach) |
| B23M | B23L's chain with each wrapper behind a bit of the launch argument `-ZTronCostChainMask` (every wrapper without it, none at 0 = B23t) | Which of the library's static wrappers, alone over B23t or removed from the whole chain, carries what B23L adds: five groups in the suite (the two transaction hooks; the size report, the reserve and the layout host; the three named spaces; the safe area; the rest), and any finer split is a new cell with another mask, without a build |
| B23c | B23 with "never animated by the surroundings" as the hot leaf's own transaction modifier and every write plain (BWc's leaf under the observer and the clock) | Stage 4's candidate (b) on finger frames: if B23t reads as the library page and B23c as B23, the second graph update of a 17.5 finger frame (R50) is the transacted write and the leaf's modifier removes it |
| BFd, BFh, BFe | BF (the second set's page that flips the library's two content gates at a drag's start and lift) with the `.disabled` gate alone, with the hit-testing gate alone, and with a custom environment value flipped in the `.disabled` gate's place; at 300 rows, plain and with controls | Which half of D11's flip grows with the content (R57), and whether it is the change of any environment value over the rows or what the rows do when `isEnabled` changes. Stage 4's second item and decision 5 need it |
| Z | The library itself in the floor pages' frame (`ZTronScrollView` over the same rows, through its public API only), its optional parts by launch-argument mask (`-ZTronCostZMask`): 1 the scroll indicators, 2 the default scroll anchor, 4 the refresher, 16 rows whose background does not read the safe area. Mask 0 is the library's smallest configuration, mask 7 the demo's page without a header. Suite `floor5` | From above what the floor pages take from below: what the library's smallest configuration costs over its bare structure (B23t), what each optional part adds per frame, and whether the rows' safe-area resolution is the library's cost per row |
| BF2, BF3 | BF (the bare page with the library's edge writes and D11's `.disabled` flip) with one and two more gesture modifiers above the rows | The flip's cost per gesture modifier above the content. Read (§2.19, R86): 61 M a modifier at 300 rows with a client |
| BW3g | BW0 (the edge writes, no flip) under three gesture modifiers | Whether the modifiers alone cost anything at the edges. Read: nothing; 4 % of a finger frame |
| BFa, BF3a | BF and BF3 with the rows hidden from accessibility (`accessibilityHidden(true)`) | The control for the attachments: what the flip costs when the rows have none. Read (R87): 51–56 M whatever the count |
| Za | The library page (Z) with the rows hidden from accessibility | The same control in the library. Read: 37–40 M a start, 50 M a lift at 300 rows; no frozen second at 3000 |
| B1y | B1's rows and effect inside a native `ScrollView` with scrolling off (`scrollDisabled`): the scroll view stays, the SwiftUI effect moves the rows inside it | Whether a scroll view that cannot scroll ends the rows' safe-area chain for an effect inside it (R83): the bare page with the demo's own rows when their backgrounds have nothing to resolve. Suite `rowsbg` |
| B1w | The rows in a native `ScrollView` with scrolling off that is as tall as its content, and B1's effect moves the scroll view | Whether SwiftUI then moves one platform layer where B1 moves every row's (R51's layer walk, R80's re-insertion on 27.0): the pure-SwiftUI counterpart of B1u. Suite `rowsbg` |
| B1z | B1w inside a second `ScrollView` with scrolling off that stays in the viewport | The same question with the moved scroll view's safe area ended by the outer one, so that no content inset follows the move |
| B1j | B1 with every safe-area edge consumed above the effect (`.ignoresSafeArea(.all, edges: .all)`), the rows kept in place by a plain padding of the insets read once outside the effect | Whether the rows' backgrounds then find nothing to resolve (the library's viewport consumes the scroll axis' edges only): against B1i (those edges only), B1e (plain rows) and B1 |
| B1b | B1 with its effect ignored by layout (`ignoredByLayout()`) | A bound for a render-only move: what a frame costs when nothing below reads the move in its transform. Not a page: a touch lands where the rows were laid out |
| Z, masks 64 and 96 | The library page with a state object of its own (64) and, on it, `contentInsetAdjustmentBehavior = .always` (96): the viewport consumes every safe-area edge | In the library itself, whether consuming all four edges removes the rows' safe-area resolution (R83). In portrait the layout is that of mask 0 |
| BN | The rows in SwiftUI's own `ScrollView` with scrolling off (`scrollDisabled`), moved from the page's one `DragGesture` through a scroll reader: `ScrollViewProxy.scrollTo` with a unit-point anchor on the whole content, which places it at any offset inside the scrollable range. No SwiftUI view reads the pull; UIKit's scroll view does the move. NOTE `floor.scroll.y1/y2/y3` = where the content was at each lift. BNp = the same page with a probe of the display frame a move lands in (a move, UIKit's offset change and the end of the gesture's run-loop turn, in order). BN23 = BN under the observer gesture and the clock; BN4 = B4's stepped spring moving BN's scroll view (a clock frame with this mover); BNe and B0e = BN and the native page with rows whose background does not read the safe area. Suite `floor5` | Whether a pure-SwiftUI page can have its rows moved at native's cost per row (R61 found no effect that does, R63 only a UIKit layer). A measured bound for offsets inside the range at zoom 1: a scroll reader cannot place content past an edge, and nothing here zooms |
| B1bc | B1b whose move becomes a layout offset at the lift: two effects, the committed part as B1's and the rest ignored by layout (the eighth set, suite `rowsbg3`) | What a page pays that moves below native and keeps touches and geometry right at rest: its lift is one ordinary move of the rows. Not read yet |
| B1zb, B1zc | B1z whose effect is ignored by layout (B1zb); that move made a layout offset at the lift, as B1bc is to B1b (B1zc) (the eighth set) | R94's prediction: a scroll view moved whole by an effect that layout ignores pays neither the display list nor the graph update. A bound, as B1b is. Not read yet |
| B1ue, B1ul | B1u with rows that do not read the safe area (B1ue); B1u moved through the hosting view's layer, so UIKit tells nobody and SwiftUI does nothing while the rows move (B1ul) (the eighth set; UIKit, the kit's scratch only) | The fair bound for rows that a UIKit view moves, and the lowest bound there is for a frame of the pull: the gesture and one layer change. Not read yet |
| B1ne | B1n (no geometry group) with rows that do not read the safe area (the eighth set) | What a page pays on 27.0 with neither the group's re-insertion of the rows' layers nor the rows' safe-area resolution. A bound: without a group the move is pushed down to the rows' layers, which the library's group is there to prevent (a system rotation tears the content). Not read yet |
| Zs, Zn | The LIBRARY page (Z) with its content inside a native `ScrollView` that cannot scroll and is as tall as its rows (Zs); that page inside a second such scroll view of the page's size (Zn); `Zsa`, `Zna`: rows hidden from accessibility (the eighth set) | (d1)'s structure in the library itself, through its public API: what the library's finger frame costs when its transform moves one platform view. Not read yet |
| BNs | BN with a `ScrollPosition` binding in place of the scroll reader (`scrollPosition`, `scrollTo(y:)`; iOS 18 and later, so the 27.0 lanes only: suite `rowsbg18`) | Whether BN's excess on 17.5 (R82: the scroll reader's own update at every event) belongs to the reader and not to moving rows through a scroll view. Not read yet |

B1 against B0 says whether D's excess is the library's own structure or the platform's floor. That one comparison decides how
far Stages 1 and 2 can go and whether Stage 6 is ever reached.
