# DBG-s10 · refresher hidden on a pull after a scroll (2026-11-01)
- Branch `claude/dbg-refresh-reversal`, commit 91ea62b (off main 9e60063), not merged, not pushed. Handoff: `docs/progress/DBG-s10.md` on that branch; Orchestration open item 22 + session row.
- Root cause: `RefreshCoordinator.liftedThisTouch` (M8b-2 lift mask) was ended only by a sample; a lift that left every edge idle stopped sampling, so the mask outlived the touch and the next pull read as not tracking. Fix: `isActive` covers the mask (1 line).
- Merges: into main clean; with `claude/cool-stonebraker-0015c9` only `Orchestration.md` conflicts (both append open items / log rows; keep both). The coordinator / engine / pan files are identical on that branch, so the bug is there too.
- D67 offered by the M8b-3 session, left unused. Open items 16–21 are the M8b-3 branch's; 22 is this one.
- Seen in passing (open item 22, not investigated): our displayed overscroll for the same finger travel ≈ 115 pt vs native ≈ 60–74 pt (ScrollGeometry), native trigger ≈ 64–74 pt vs our default 100.
