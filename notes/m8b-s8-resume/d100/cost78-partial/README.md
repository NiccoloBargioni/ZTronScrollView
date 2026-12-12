# Checkpoint of d100-cost78, interrupted 2026-12-12 16:26 (the 94% weekly-usage pause)

The step ran from 2026-12-12 12:23 on the first Mac, on base 59fe225 against the tip ef9bf89. It was stopped mid-way; its result was never returned. This folder keeps its partial work so the restart continues from it instead of starting over.

- Progress lines it wrote (also in R/d100/PROGRESS.md):

    2026-12-12 12:29:21 d100-cost78: started; worktrees s12/d100-cost78 (59fe225) and s12/d100-cost78-T (ef9bf89); counter instrument CostCountScratchTests; load gating timing batches
    2026-12-12 13:41:54 d100-cost78: counters D==T on default path (CostCountScratchTests); CPU instrument: track() state-side +24..39us/frame with a .bounce header in D (6/6 both paths), cause candidate beginIntervention storage.snapshot() copy (D100 latch check); cut = storage.holdsLiftLatch Bool; 3-w
    2026-12-12 14:18:14 d100-cost78: 27.0 preferred cost lane 27p started (D-long T-long D-short T-short, reps 0-17, n+f); waits for load<30
    2026-12-12 14:52:04 d100-cost78: cost lane 27p batch 0-17 rc 0 (144 runs)
    2026-12-12 14:52:26 d100-cost78: 27p batch 1 (17 pairs, maxload 15): D vs T long n med +9% (11/17) p95 +2% stL +0.14ms; short(item68) n med 0% p95 +2% stL +0.10; f ns; chain 27p2, 27f, 27f2 started
    2026-12-12 14:58:05 d100-cost78: cost lane 27p batch 18-35 rc 70 (0 runs)
    2026-12-12 15:33:11 d100-cost78: cost lane 27f batch 0-17 rc 0 (144 runs)
    2026-12-12 16:06:10 d100-cost78: cost lane 27f batch 18-35 rc 0 (144 runs)

- `agent-notes.md`: the agent's own running notes (its text messages): what it measured, concluded and planned next.
- Code: one patch per scratch worktree (`<worktree>.tracked.patch`, apply with `git apply` on the sha named) plus its untracked files under `<worktree>.untracked/`. The timing harness files (ShortCostUITests.swift, D100CostMeter.swift, the DemoApp / ShortContentScreen edits) are scratch: never commit them. The `*Scratch*Tests.swift` files are the counter and CPU instruments.
- `outputs/`: its small text outputs (batch tables, counter and CPU-instrument reads, lane statuses). Raw per-frame data and logs over 256 KB were not kept.

How to reuse it (the restarted step):
1. Read agent-notes.md and the progress lines first; re-check the attribution and the proposed cut with the counter and CPU instruments on your machine (quick), rather than redo the search.
2. Timing measured on the first Mac is comparable only on the first Mac with the same code and harness: on another machine, re-run the batches; on the first Mac, completed batches (D and T in the same batch) may be pooled with new ones.
3. Files here: 15 code entries, 53 outputs.
