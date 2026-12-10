# d100-seams2 (items 116-119) - notes of the run of 2026-12-09

Branch `claude/d100-seams2` from b4eebd7: 3e0a3aa + e0f714c (library, probes, demo), 02b1b58 (item 84's criterion by time), the docs commit. Scripts: `seams2-bin/` (lib.sh, unit3.sh with LOAD burners, uilane3.sh, chain-final.sh, chain-ui.sh). Logs: `s11/s2work/out/*.full.log` (deleted with the worktree directory at the end: the summaries below are the record; copies of the key logs are in `seams2-logs/`).

## Probes (SeamProbeTests, 27.0 unless noted)
- baseline b0-27 (4 known issues): 74 `.scrollTo` away 364.0; 72 `simultaneous` header 126 -> 305; `collapseToBounce` forced content 126 -> 126 final 53.
- 85 parity: NativeSeamParityTests on 17.5 (n2-175): interrupt at 0.15 s: unanimated -249 -> -301 in one frame, then still; animated continues -266 -> -301 over 0.5 s; `disablesAnimations` -285 -> -301. 27.0 (n2-27): the hosted native `scrollTo` shows no animation frames in 1.5 s (animated calls leave the content at 62; the unanimated call ends at the first request's row): not usable.
- 83 (b) cause chase (e2-e6): events show `driver body paused:true running:false phase:idle` between `resume latched switch` and the resume's end state `motion:true clock:true phase:animating`; fixed by keeping the phase / clock on (p2-27 forced `collapseToBounce` final -302.0).
- 85 after the fix (p2-27): `.scrollTo` first frame 67.0 (the stop's place), away 0.15, both paths; `.scrollToAnimated` first frame 106.8 = the stop.
- 81 edge on the BASE (b81-27, new probe, tree b4eebd7 + the probe): 6 / 6 fail, step 15.3-17.8 pt; with the fix (p5-27) max step 0.02-0.15.
- 83 (a) attempt 1 (animationInTurn around setHeaderMetrics): header ["126","305",...] unchanged (p4-27); reverted. SCRATCH liveInput events: `anchor collapsed band 176` all through the resize.
- 84: p6-27 / p6-175 (10 starts per path): drawn first 4 frames 73.8 / 55.1 of 700; under load see handoff.

## Hosted / UI lanes
f27 (52 suites + probes + native, 506 tests, 17 issues, 13 known + item 44), f175 (506, 15 issues, 10 known + item 44 + `aFitContentChangeInTheBandMovesWithTheCommit`, fc1/fc2-175 green alone), f186 / f265 (SeamProbeTests 7 tests, 2 known), l84-27 / l84-175 (old frame criterion; 17.5 failed under load: criterion replaced), l84b-175 / l84b-27 / l84c-175 (time criterion: green), r-27 / r-175 / r-27f (4 UI classes: 65 / 65 each), u75-27 (row 5 / 5, gate rows 5 / 5 + 5 / 5, load 126), u75-175 (1 tear-down failure), u75r-175 (15 / 15, load 158).
