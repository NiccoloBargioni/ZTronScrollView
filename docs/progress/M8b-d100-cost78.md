# M8b-d100-cost78 handoff · 2026-12-12 · Sonnet 5.5 workflow subagent (d100-cost78); put on the template by the orchestrator on 2026-12-13
Status: done under the stop rule. Item 78 was re-measured and attributed with two instruments. No cause was found, so nothing was cut and the library is unchanged.
Changed: docs only (afd417b: Orchestration item 78a and this file).
Decisions: none, and no D112. The candidate cut `storage.holdsLiftLatch` is not applied. It is a Bool in place of `beginIntervention`'s `storage.snapshot()` copy. d100-cost78-check found no track() CPU difference for it to remove: 0-3 us over 6 interleaved rounds.
Open: a small start-row residual at n whose cause is unattributed (see Tests). Not run here: 17.5 Debug, 27.0 Release, the no-header config, item 80 (the micro bench on T), and the suites (there was no library change). The integ-7 verify re-measured all of these except Release and item 80; see item 107 and `docs/progress/M8b-integ-7.md`.
Next: the user rules on item 107.
Tests:
- Timing only: 59fe225 (D) against the tip ef9bf89 (T), 27.0 Debug, a `.bounce` header, long content (30 rows) and short content (2 rows, item 68's row), speeds n and f.
- 35 pairs pooled per lane; forced n short has 34, because its rep 16 is void.
- Reused from the interrupted attempt (same Mac, same app build, the tip in every batch): 27p reps 0-17 and 27f reps 0-17 and 18-35. New: 27p reps 18-35.
- The only row significant on its own: forced n long start row, 4.34 vs 4.17 ms (23/35, p .045).
- Pooled over the four n lanes, the start row is D > T in 83/139 pairs (one-sided p .0135; +0.10 to +0.37 ms, 3-9 %). So there is a small residual at the start frame; "not reproduced" was the wrong word (d100-cost78-check F1).
- Counters D == T (39 keys). Thread CPU per frame: track() differs by tens of us at most, which cannot be told apart from load.
- Item 68 (short content): no row is significant. The largest is preferred f p95 +4 % (p .088).
- Check (d100-cost78-check): go, no must-fix.
  - F1: the wording above.
  - F2: the cut candidate is unsupported.
  - F3: batch 18-35 had no discarded warm-up rep after its fresh boot; without rep 18 the verdict is the same.
  - F5: an independent forced batch (fresh builds, 17 pairs) agrees.
- Tables: R/d100/cost78.md and R/d100/cost78-check.md (side notes).
Usage: n/a
