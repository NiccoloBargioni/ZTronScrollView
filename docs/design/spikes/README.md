# Spikes (scratch work kept as patches)

## d76-async-renderer-spike.patch

The D76 async-renderer spike: the crisp magnified header drawn from SwiftUI's asynchronous renderer thread instead of the main-thread
engine E. Dropped by the user on 2026-12-09 (D109); kept so the lead can be reopened. Verdict and reasons: `docs/design/M8b-s8-d76-magnified.md` §19.1;
the guide for reopening: §19.9.

- What it is: `git diff --binary c842d8b 426f6a6`. 10 files, 910 insertions, 12 deletions. A ledger of layers the effect writes from the
  render thread (`HeaderRasterAsync.swift`), a probe gate, a locate-after-flip walk, a scope-gate rule 4, 13 hosted tests, one UI test, demo launch arguments.
- Base: `claude/d76-engine-s9` = c842d8bee762c12261b9dc2af7d60837195305e5 (9dae514 + 6 commits: the cherry-picked cost6-E history 8d09075, 74dbe71, 9b05b03, then the engine-base commits d8bea8d, 27a63a8, c842d8b; the engine E without 4c59f99; local branch, never pushed).
  Spike tip: `claude/spike-async-engine` = 426f6a61818ed257a56613da3bbd0e70284b6668 (local, never pushed, never folded).
- Apply: check out c842d8b and run `git apply docs/design/spikes/d76-async-renderer-spike.patch`. On a later tree use `git apply -3`, or apply by hand.
  It does not apply on 9dae514 (the engine base changed the files it touches).
- The 10 commits, oldest first:
  - 0cfb9ed Spike: async-renderer engine, first cut (ledger, at-rest walk, probe gate leaf, effect writes)
  - a791e0d Spike: probes leave via .transition(.identity), locate the post-flip layers, counters, tree dump
  - 86edd7e Spike: gate model for the probe slot, scope gate variant (effect file rule), drop engine dumps
  - a4814c8 Spike: keep variant (probes stay out, sync locate at the edge), UI finger-pull test, async hosted tests
  - 222f814 Spike: report a return to rest after magnified frames the ledger could not write; MTC/TSan self-tests in the demo
  - 2b67a3f Spike: locate on dismantle too, watchdog gives the probes back when no ledger is armed in time
  - be24457 Spike: no locate from dismantle (it runs before SwiftUI rebuilds the layers: it found the dying ones)
  - 0eaf145 Spike tests: the hosted rig keeps its own engine
  - 5f14b50 Spike tests: wait out the watchdog; report the state in between
  - 426f6a6 Spike tests: the pull test is async (a sync body starves the main-queue hops)
- Pointer: `docs/design/M8b-s8-d76-magnified.md` §19.9 (what exists, what it buys, why it was dropped, when to reopen, how to reproduce).
