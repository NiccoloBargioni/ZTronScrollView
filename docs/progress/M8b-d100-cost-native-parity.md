# M8b-d100-cost-native-parity handoff · 2026-12-23 · Fable 5.2
Status: done (design only, docs) — the implementation waits for the user's decisions (design §9), then Stage 0
Changed:
- `docs/design/COST-native-parity.md` (new): items 108 and 107 reopened as a design, proposed D127. The saved 1020 runs
  re-read by phase of the drag (§2), the causes read in code with file:line (§3), a per-phase pass rule (§4), stages 0–6 (§5),
  behaviour invariants and their checks (§6), risks, unknowns, seven decisions for the user (§9), order of work (§10),
  appendix A (the recipe that recomputes §2.2, F3 and F8), appendix B (the floor pages B0–B6).
- `docs/design/COST-item108.md` §5: a pointer to the corrections (three of its readings do not hold).
- `Orchestration.md` (RESUME HERE 2026-12-23 design, item 108's entry, session log), `docs/progress/STATE.md` (row).
- No library, demo, test or kit file. Branch `claude/d100-item106`, not pushed.
Decisions (all proposed, none taken; D127 = the whole plan):
- The verdict is read per phase (start, early pull, late pull, held finger, lift, deceleration, band, idle), first and second
  drag, in busy ms and instructions per frame, Release carrying it — item 108's pooled windows mix drag and idle frames.
- Stage 1: no frame clock while a finger tracks; `didScroll` flushed in the touch's own run-loop turn (fallback: at the
  exit of the gesture handler that wrote) — the tick steps nothing during a drag, nothing sends `.frame(time:)`.
- Stage 2: one-effect hot leaf, DEBUG work behind a switch, indicator by transform, header consumers fed a derived sample by
  ONE animatable carrier that keeps `o′` — the state must not publish a derived sample in the offset's place (an animated
  `scroll(to:)` interpolates `o′`; the seam lab's 132 pt; a stale offset at the next animated scroll).
- Stage 3: clock motions drawn in one pass, variant C (sampled in the `TimelineView` closure) the candidate; variant A
  (a SwiftUI animation sampling the motion, async-eligible) only on the user's go — it is close to what D109 dropped.
- A floor experiment (six bare pages) before any library change — whether pure SwiftUI can be at or below native on every
  row is not known; Stage 6 puts the options to the user if it cannot.
Open:
- Nothing was measured today: the Mac's 1-minute load was 870–960 from other sessions. Every number is from saved runs.
- Unknown (design §8): why cost per frame rises 2.5–5x about 0.1 s into a motion on BOTH pages (host or real work); the
  native page's held-finger cost; where D's 27.0 dropped frames sit; first-use share of the start frame; Release on these
  rows; the pure-SwiftUI floor.
- The 17.5 lift frame costs 18–20 ms against native's 2.1–2.5 (every config, both speeds, every kept run; first lift of the
  process). Unexplained, a visible hitch if it is not first use: Stage 4, not waiting for the other stages.
- The kit's limits (design §2.5): first drag after launch only, Debug only, no deceleration / held-finger / second-drag row,
  no raw rows kept, no attribution. Its `f` release half compares a native fling with a ZTron rest (XCUI's hold, D49).
- Stage 1's flush point per OS (touches dispatched inside UIKit's update cycle would run a performed block after the commit).
- `proc_pid_rusage` returns instructions and cycles on the host (checked); not yet tried inside a simulator process.
- Next free numbers: D128, open item 138 (none minted: the plan stays under items 108 and 107).
Next:
1. The user's decisions, design §9 (1 the pass rule, 2 the verdict build, 7 the instruction counter first).
2. Stage 0 on an idle Mac (kit and demo scratch only): keep raw rows, per-phase `analyze.py`, the new script rows (second
   drag, short-hold fling, held finger, band without header), instructions per frame, a Release lane, the attribution
   profile, the floor pages B0–B6, the size sweep.
3. Stage 1, then Stage 2 (host leaf and indicator first, the header chain last), each behind its gate; Stage 3 only if B5
   beats B4; Stage 4 as soon as the attribution exists.
Tests: none run (docs only; the host load forbade builds and runs). Appendix A's script, run from the repository root,
  reproduces §2.2's 18 rows and F3's / F8's numbers from `scripts/cost/reference/nt-runs.tsv.gz`.
Usage: not measured
