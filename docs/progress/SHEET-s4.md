# SHEET-s4 handoff · 2026-11-02 · Opus 5.5 · max
Status: partial. The user stopped the session to turn the PC off. Measurements are about half done. The design is drafted in
`docs/design/SHEET-parity.md`; its `{{…}}` placeholders wait for the tables. No library code was changed, nothing was pushed, nothing merged.

Changed (branch `claude/sheet-s4-parity`, worktree `.claude/worktrees/sheet-s4`, from main ec5179b):
- `Demo/ZTronScrollViewDemo/SheetParityProbes.swift`: new. Probes for (b) detection, (c) `uikitPan`, (d) `proxy` (UIScrollView drag source),
  and the `-ZTronSheetProxyRefresh` option.
- `Demo/ZTronScrollViewDemo/SheetScreen.swift`: harness switches (content rows / nav / pager, inline, option, anchor-top, refreshable,
  presentation sheet / cover / popover).
- `Demo/ZTronScrollViewDemoUITests/SheetParityUITests.swift`: 30 cases (A1–X3), one `SHEETP` line per case.
- `scripts/sheet-parity-table.py`: per-row table, and `--matrix` (case × OS per variant, compared with native).
- `docs/design/SHEET-parity.md`: design draft (§1 method, §3–§12 written; §2 tables and the result sentences are placeholders).
- `docs/progress/SHEET-s4-data/`: every `SHEETP` line so far (`sheetp.txt`), the lane log, `lane.sh` (the lane runner) and `subset.txt`.
  A copy is in the shared notes folder.

Findings so far (27.0 and 17.5, native oracle against option (d) `proxy`):
- **(d) equals native in every comparable case on both OSes:** A1–A4, B1–B3, C1, C2 (`.scrolls`), C4 (live hand-off: the sheet expands,
  then the content scrolls in the same drag), C5, D1, D2, E1, E2, M1, M2, P1, P3, I1, I2, X1, X2. N1 and N3 are equal on 17.5.
- **Refresher (R1 / R2):** with `.refreshable`, native keeps the sheet still and pulls the refresh control (27.0: −86 / −148; 17.5: −83 / −147).
  The proxy without a refresh control dismisses / collapses. Probe option `-ZTronSheetProxyRefresh` (a clear `UIRefreshControl` on the
  proxy) is built, not yet run.
- **Nav cases harness bug, fixed in 1214ec3.** SwiftUI's `ScrollView` extends under the navigation bar, so native drags started on the bar.
  Drags now start below the bar. Native N1–N3 must be re-run on 17.5 and 27.0, and the 27.0 proxy N rows predate the inset fix (6897935).
- **P2 on 17.5:** in the proxy variant the pager sheet came up large-only (`det.dets=large`), while native had medium + large. Native P2 on
  17.5 does not expand the sheet (the content scrolls at medium). Check `ours` on 17.5: if ours is large-only too, it is a ZTron-in-TabView
  bug on 17.5 (a follow-up, not this task).
- **Detection works with public UIKit** (responder chain → presented controller → `UISheetPresentationController`). A popover on iPhone
  reads `det.style=7`, sheet = 1 (X3). `fullScreenCover` = `.overFullScreen`, no sheet. Custom detent heights are unreadable
  (`resolvedValue(in:)` crashes with an app-made context).

Decisions: none taken. D75 is free (main and `git log --all`). The recommendation (option (d), on by default and limited to sheets, with an
opt-out) is a proposal for the user (design §4, §12).

Open:
- runs still missing: §Next;
- (d)'s unmeasured rows: design §5 "Not covered";
- iOS 15/16 (M1 Mac lane, not set up).

Next (resume):
1. Re-create the scratchpad layout:
   - copy `docs/progress/SHEET-s4-data/lane.sh` to a scratchpad and set its `SP=` to that scratchpad (`WT=` stays the worktree);
   - make `$SP/out` and `$SP/results`, and seed `$SP/results/sheetp.txt` from `SHEET-s4-data/sheetp.txt`.

   Run `lane.sh <label> <base-udid> "VARIANT|SPARGS|PAN|TESTS"…` with `nohup … &`. The lanes take the machine-wide UI lane lock
   themselves. Run at most 2 lanes at once, started a minute apart.
2. 27.0 (base 897F9D8D-B10D-4D91-8E22-417A2B9D70AA):
   - `"ours|||"`;
   - `"native|||N"` and `"proxy|||N,testX3_popoverAtRest"`, where N = `testN1_navMediumTopDown,testN2_navLargeScrolledDown,testN3_navMediumTopUp`;
   - `"proxy|-ZTronSheetProxyRefresh||testR1_refreshableMediumTopDown,testR2_refreshableLargeTopDown,testA1_mediumTopDown"`;
   - `"maskTop|||$(cat subset.txt)"`;
   - `"uikitPan|-ZTronSheetUKRel requireFail||$(cat subset.txt)"`.
3. 17.5 (base 7279872B-2799-489C-8D6F-03B4829B6737): `"ours|||"`, `"native|||N"`, `"proxy|||testX3_popoverAtRest"`, the
   proxy-refresh config, maskTop, uikitPan (subset).
4. 18.5 (base F93037B3-616D-40AA-BE35-3FECC8233066): `"proxy|||"`, `"native|||"`, `"ours|||"`,
   `"ours||gesture|<subset>,testI1_pagerInlineSwipe,testP3_pagerInSheetScrolledDown"` (option b), maskTop, uikitPan, proxy-refresh.
5. 26.5 (A1C587D6-9D5F-45CD-8013-69C39FE7DCB2): proxy, native, ours. Then 18.0 (B9402E05-2202-46BE-841D-CEE5CFA422B6) and 18.6
   (C4BF18DC-8F0C-4315-83C1-8DEE20E43083): proxy, native.
6. Tabulate with `python3 scripts/sheet-parity-table.py <sheetp.txt> --matrix --os 17.5,18.0,18.5,18.6,26.5,27.0`. Fill SHEET-parity.md's
   `{{…}}` placeholders: §2 native and ours tables; §3 the options table and the a / b / c / d result sentences; X3; target 2 (§6: native
   and ours I1 per OS, proxy I1 turns on 17.5 and 27.0); the refresher note.
7. Finish this handoff and add an Orchestration line (D75 proposed, item 10 pointer). Commit on the branch, no push. Then the final report:
   English recap and Italian summary, plus design §12's questions.

Tests: SHEETP lanes (characterization; every config green): 27.0 proxy 29/29, 27.0 native 30/30, 17.5 proxy 29/29, 17.5 native 30/30.
27.0 ours was stopped mid-run (`sheetp-partial-27.0-ours.txt`, 17 rows).
Usage: not measured.
