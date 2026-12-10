### 12.6 A + B + C in one build: A1–A10 per lane

Config all against engine-off (D69) of the same build, same lane. A1, A2, A6 and A9 are judged on the wording of 12.10;
the result on today's wording is given where it differs. Loads are 1-min averages at the runs.

| # | 27.0 p | 27.0 f | 17.5 |
|---|---|---|---|
| A1 | **pass**: ×1.000, 13/13 glyphs at 12/12 sizes and both holds; 36 burst frames, phase-normalized ≤ ×1.022; checker 0 off 1:1 | **pass**: the same; 32 frames ≤ ×1.015 | **pass**: the same; 39 frames ≤ ×1.026 |
| A2 | **pass** on the rows run: at rest with the probes 5/5 groups, after release 15/15, end of a refresh hold 2/2, after a fast pull 2/2, all 0 px | **pass**: the same rows (release group A re-run at load ≤ 24) | **pass**: the same rows, plus after a rotation at a 120 pt hold 2/2 0 px (off vs off 0 px, counters equal) |
| A3 | **pass**: pull with header text and with content text rows, \|seam\| 0.167 pt, lateral 0, steps ≤ 0.13; fling-hold = D69 (steps 0.19 vs 0.13, overlap as D69) | **pass**: 0.167 / 0 / ≤ 0.07; fling-hold steps 0.30 = D69 0.30 | 12.7 |
| A4 | **pass**: 1 / 1 / 1 in 24/24 engine and 24/24 off logs | **pass**: the same | **pass**: `content.body` and `header.content` 1 in 32/32; pulls, holds, releases and a rotation add 0; `header.builder` 2 at launch in 4/32, engine on and off alike (12.11 C6) |
| A5 | **pass**: changes only inside the header (extras row, header text, group D's material over the text), 0 px below it 10/10; all = des 10/10 (per-item: §11 C8) | **pass**: the same, 10/10 | **pass**: the same, 10/10; all = des ⟨A5des⟩ |
| A6 | **pass**: field ×1.00 / ×1.00 vs the pinned field at `s` 1.25 / 1.5 (today's wording: ×1.09 at 1.25, fails on its reference); rest and restore 0 px; switch / button / field hits equal 16/16; XCUI and app walk identical | **pass**: the same | **pass**: the same; hits 24/24 |
| A7 | ⟨A7p⟩ | ⟨A7f⟩ | **pass** on the rows run: 0 stale of 428–430 magnified frames per run, platform layers too, 10/10 runs (text every second, text appearing / disappearing, width change, rotation, dark mode, at a 120 pt hold with a field and a label); engine-off 424–428 of 426–431 (q 0.667, calibration) |
| A8 | **pass**: hops 2 only (103–127 per run), 0 misses, 0 refusals | **pass**: the same | **pass**: hops 2 only (120–136), 0 / 0 in 32 logs |
| A9 | (a) **pass**; (b) increment **pass** 8/8 (AX off) + 6/6, total **fails**; (c) **open**: P15 normal 5/34 vs 0/33 pooled with gap-C, every drop in the first 4 frames; (d) not re-measured; (e) footprint **pass** 2/2, heap by type not run | (a) **pass**; (b) increment **pass** 6/6, total **fails**; (c) 9 + 9 runs: fast 1 vs 1, normal 0 vs 0; (d), (e) not run | (a) **pass**; (b) increment **pass** 6/6, total **fails**; (c) 0 drops in every run: P15 normal 0/13 vs 0/13, fast 0/3 vs 0/3, P25 and T 0/3 vs 0/3 at each speed; (e) footprint **pass** 2/2 |
| A10 | **not met by the prototype**: the scope gate admits only `Gesture/UIKit` (5 hits, every one a D76 file); §5.3's extension and the coverage run are not built (§11 C17) | the same | the same |

Not run on any lane: A2 after a morph and A7's morph rows (no morph in 72ca7fc, §11 C18), the release video (A2 gap-C row),
A9 (d) and heap by type.
