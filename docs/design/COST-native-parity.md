# Render cost against native: what item 108's data shows, and a staged strategy to close the gap without changing behaviour (proposed D127)

Status 2026-12-23: **design, with Stage 0 under way**. No library file has changed. §2.1 to §2.5 and §3 stand as first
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
waits for the Mac's load to drop. Decisions 3 to 6 stay open until their stage.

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
not known: §2.5.

**F4. The start frame costs 2.8–4.6x native (measured).** At 300 pt/s 2.7–4.5 ms against 0.9–1.3 ms. At 1000 pt/s on 27f
6.0–6.7 ms against 1.0–1.2 ms. Every measured drag is the first drag of its process, so this includes whatever D does once
per launch.

**F5. On 17.5 the lift frame costs 18–20 ms (measured).** Native: 2.1–2.5 ms. Every config, both speeds, every kept run, and
again it is the first lift of the process. On 27.0 the lift costs 1.1–2.2 ms against 0.7–1.7 ms. This one frame is longer than a
60 Hz frame interval. Item 108's tables do not show it: it is one frame in about 120 per run, above the p95, and the start row
looks only at the slop.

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
D's frames above 6 ms there are the upper end of its own plateau (median 4.1–4.5, p95 6.8–7.5).

**F9. After a 1000 pt/s drag the two pages do different things (cost measured, cause inferred).** On `nh` and `long` the native
page keeps costing 1.1–1.4 ms per frame for the whole release window, while D is idle. At 300 pt/s both are idle. The cause
is a fact BTN-s1 recorded (D49): with `thenHoldForDuration` XCUITest sends no touch move during the hold, UIKit then flings
with the velocity from before the pause, and ZTron rests after 64 ms by SPEC S6's rest rule. So the `f` cells' release half
compares a native deceleration with a ZTron rest. This is what made item 108's six fast medians pass. It also gives the one
native deceleration number in the data: **1.1–1.4 ms per frame**.

**F10. D drops frames on 27.0 and the saved data cannot say where (measured).** Frame intervals above 25 ms inside the windows:
40–47 per cell on 27p (33–34 runs) and 19–25 on 27f (17 runs) for D, 0–1 for NT; 3–8 for D on 17.5. The file keeps busy time
only, not the interval of each frame, and the run's raw logs were not kept.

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
slop and around the lift):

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

- **Rows.** Start, early pull, late pull, held finger, lift, deceleration, band, idle. Each is judged on its own. No row pools
  frames of another.
- **Runs.** The first drag after launch and the second drag of the same launch are separate verdicts.
- **Units.** Main-thread busy ms per frame and instructions retired per frame (Stage 0). A row passes when D is at or below NT
  in both, at the median and at p95, by the kit's paired sign test.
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
| 2 per phase | `phases.py`: start, early, late, late95, hold, lift, after, decel, decel95, clock, clock95, idle; a verdict per (pair, program, gesture, phase) by §4's rule | built, read back |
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

### 5.4 Stage 4: start, lift and touch-down

Attribution first (Stage 0, items 3 and 7). Then, by finding:

- **First use of library-owned leaves.** Warm them at appear, as `Render/FirstUseWarm.swift` already does for the transform and
  the clock. Never by flipping anything on the app's content: a `.disabled` flip resigns focus.
- **The 17.5 lift (F5).** One profile of that frame, first and second lift, names it. It is fixed in this stage whatever it is:
  a frame of 18–20 ms is a visible hitch.
- **The `.disabled` flip.** If the profile and the size sweep show it is the cost and that it grows with the content, the
  remedies all touch D11's ruling (a pressed Button is cancelled when the drag is recognized), so they go to the user
  (§9, decision 5).
- **Touch-down.** Stage 1 already removes the clock start from it.
- Item 107's residual (D against the tip, +0.1–0.4 ms in the start and slop rows) is the same rows and is closed or explained
  by the same attribution.

Main's D121 and proposed D122–D124 change the engagement and lift paths. This stage is measured on the tree that has them, or
measured again after they land.

**Read on 27.0 (§2.6, R5, R6).** Neither frame is first use: the lift costs 9.8 M at each of three lifts (native 1.0 M,
the bare structure 1.7 M), the start 9.5 M from the second drag on (native 2.0–2.3 M, bare 3.3 M), and a fling's lift
21 M (native 2.5 M). So warming does not help here, and the cost is in what the library writes at a phase edge. The
attribution suite samples these frames at 4000 Hz (one frame at 1000 Hz is two to five samples); its first run names the
work. These are the largest ratios of the whole table and they repeat at every gesture, so this stage runs beside Stage 2,
not after Stage 3.

### 5.5 Stage 5: cost independent of content size

Stage 0's sweep decides whether there is anything to do. If the per-frame cost grows with the row count on a lane, the cause is
named there. For 15–16's missing layer group, a remedy that changes compositing becomes an option at the owning API with
today's behaviour as the default, per the standing rule for contested behaviour.

### 5.6 Stage 6: the decision gate

If, after Stages 1–5, a row still fails and appendix B shows the bare pure-SwiftUI page failing the same row, the gap is the
platform's and no further diet closes it. The options then go to the user with their measured numbers:

1. Variant A where it applies, if not already taken.
2. D60's opt-in UIKit pan as the drag source on the lanes where the second gesture is the measured gap.
3. A stated residual, with its number, on the rows and lanes where nothing else is left.

It is never recorded as a known limit without that decision.

**Read at the floor on 27.0 (§2.6, R2, R3).** The bare structure with two gestures is at 1.17–1.30x the native page per
touch event, and the bare page with one gesture at 0.98–1.10x (about 1.2–1.3x the native page of its own viewport, on
one run). If the calm run confirms it, this gate is reached on finger frames however lean the library becomes, and option
2 needs its number first: a D cell with D60's opt-in pan as the drag source, on the tree that has it (this branch's demo
page has no switch for it).

### 5.7 Considered and not proposed

- **One SwiftUI gesture instead of two.** The pan's place in SwiftUI's arbitration (Buttons, sheets, native ancestors, D86)
  rests on `DragGesture`. Replacing it reopens every gesture-priority result.
- **Hosting the content in a UIKit view and setting its layer transform.** It breaks S4's render-time transform, the
  environment and preference flow, and the library's premise.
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

| Unknown | Settled by | Read so far (§2.6: instructions, a loaded Mac, 27.0 only) |
|---|---|---|
| Why cost rises 2.5–5x about 0.1 s into a motion (F3) | Instructions and cycles per frame; an idle host; a device | Instructions flat, cycles up: slower execution (R1). A calm Mac to confirm |
| What a held finger costs on the native page | The held-finger row | 0.60–0.62 M a frame; D 0.57 M (R4) |
| Where D's dropped frames on 27.0 sit (F10) | Raw rows kept | Open: needs a calm run |
| How much of the start and of the 17.5 lift is first use (F4, F5) | The second-drag rows; a profile of the lift | None on 27.0 (R5, R6). 17.5 open |
| Release against Debug on these rows | The Release lane | Debug +8 % per event, and 133 M once at the first lift (R10) |
| The pure-SwiftUI floor against native | Appendix B, B1 against B0 | 0.98–1.10x NT, about 1.2–1.3x NTs (R2, R3) |
| Whether a clock frame really takes two passes, and what one pass saves | B5 against B4 | 6 % of the bare frame (R7) |
| Where a SwiftUI-animated effect runs off the main thread | B6, with a main-thread counter per lane | 27.0 preferred: 142 of 147 evaluations (R7). Other lanes open |
| Native's `didScroll` cadence under the same drag | The cadence counter on NT | One touch event per frame or none (R9) |
| Whether cost grows with content | The size sweep | Open: the suite has not run |
| What the lift and the start frames do (R5, R6) | The attribution suite at 4000 Hz | Open |
| Whether a flush performed from the gesture is drawn with the move | BP per lane | 27.0: no, one frame late (R8). 17.5 and the forced path open |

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
5. **Stages 4 and 6**, only if reached: the `.disabled` flip's remedies and the residual options.
6. **A device**, if one can be attached, for one lane of Stage 0.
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

## 10. Order of work

1. Stage 0 (one or two sessions, and one idle-Mac run of about 3 hours). Nothing else starts before its exit.
2. Stage 1, then Stage 2 in two parts (host leaf and indicator; header chain), each with its gate run.
3. Stage 3: the floor pages decide. Variant C if B5 beats B4.
4. Stage 4 as soon as its attribution exists. The 17.5 lift (F5) does not wait for the other stages.
5. Stage 5 and Stage 6 as their data requires.

**Proposed after §2.6, once the calm run confirms it:** Stage 0's exit, then Stage 4's attribution and Stage 2 together
(the largest ratios and the largest share), then what is left decides Stage 3 (variant C or A) and whether Stage 1 is
worth its change; Stage 6 is prepared early, because the floor reading says it will be needed for finger frames.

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

| Page | What it is | Answers | Read on 27.0 (§2.6; M instructions) |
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

B1 against B0 says whether D's excess is the library's own structure or the platform's floor. That one comparison decides how
far Stages 1 and 2 can go and whether Stage 6 is ever reached.
