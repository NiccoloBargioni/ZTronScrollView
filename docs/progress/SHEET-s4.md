# SHEET-s4 handoff · 2026-11-02 / 08 · Opus 5.5 · max
Status: done (spike + design); the user accepted (d) as D87 (2026-11-08). No library code changed; nothing pushed, nothing merged into
main. Design: `docs/design/SHEET-parity.md`.

Changed (branch `claude/sheet-s4-parity`, worktree `.claude/worktrees/sheet-s4`, from main ec5179b; main dc4892e merged in at 3c69c9b):
- `Demo/ZTronScrollViewDemo/SheetParityProbes.swift`: probes for (b) detection, (c) `uikitPan`, (d) `proxy` (a `UIScrollView` as the drag
  source), `-ZTronSheetProxyRefresh`, and the 17.5 page checks (`-ZTronSheetPageInert plain|walk|lazy|transient|detents`).
- `Demo/ZTronScrollViewDemo/SheetScreen.swift`: harness switches (content rows / nav / pager, inline, option, anchor-top, refreshable,
  presentation sheet / cover / popover, inert page view).
- `Demo/ZTronScrollViewDemoUITests/SheetParityUITests.swift`: 30 cases (A1–X3), one `SHEETP` line per case.
- `scripts/sheet-parity-table.py`: per-row table and `--matrix` (case × OS per variant, compared with native).
- `docs/design/SHEET-parity.md`: the design (method, native oracle and ours per OS, options measured, recommendation, library sketch,
  target 2, coverage plan, proposed SPEC / CLAUDE.md amendments, risks, cost, user questions).
- `docs/progress/SHEET-s4-data/`: every `SHEETP` row (`sheetp.txt`), the lane log, `lane.sh` and its drivers, `subset.txt`.

Findings (design §2–§3, §6):
- **(d) equals native on 17.5, 18.0, 18.5, 18.6, 26.5 and 27.0** in every comparable case, with a refresh control on the proxy when the
  content is refreshable. That includes the live hand-off (C4). Without the control it misses only R1 / R2. With it, R1 on 27.0 pulls −102
  against −86 (same verdict). B3's spread is flick variance (four runs each on 18.0 and 18.6).
- **SwiftUI 17.5: a sheet whose `TabView` page holds any UIKit view opens large-only.** An inert representable next to SwiftUI's own
  `ScrollView` does it; inserting it later or removing it does not help; repeating `.presentationDetents` inside the page avoids it. It hits
  (c), (d), D60's shell, and possibly D31's observer on 16. It is a blocking S1 item (design §5 item 10).
- (a) `maskTop`: 8 / 12 equal on 17.5 and 27.0, 6 / 12 on 18.5. (b2) `.gesture` on 18.x: 9 / 14 differ, and the pager in the sheet
  stops. (c) `uikitPan`: 10 / 12 everywhere; it misses the hand-off (C4) and the refresher (R1) by construction.
- Ours today differs from native in 15 / 14 / 16 / 16 of 30 cases on 17.5 / 18.5 / 26.5 / 27.0.
- Target 2: the proxy turns an inline `TabView` pager on all six OSes (I1); ours turns it on 18.x only. Extension cost +2–3 points.
- Detection with public UIKit reads the same on all six: a `fullScreenCover` has no sheet (X1); a popover on iPhone is an adapted sheet (X3).

Decisions: D87 (user, 2026-11-08; design §12): (d) is the sheet design, on by default in sheets with an opt-out (§4's first shape unless
S2 finds a reason against it); D60's S scenario folds into (d), so U3 / U4 drop their S rows; target 2 comes after (d) lands; if S1 finds no
library-side route for 17.x pager pages, a Fable 5.1 agent at max effort searches for a fix, UIKit, reflection and introspection included.
D88 is PICKER-s2's (claude/picker-hitview-spike).

Open:
- design §12 Q5: may (d) merge with iOS 15/16 unverified (asked at merge time);
- S1's list: design §5 "Not covered" and item 10 (17.x pager pages);
- iOS 15/16 (M1 lane, not set up), including whether D31's representable already makes a pager sheet large-only on 16;
- R1 on 27.0: compare UIKit offsets directly (S1).

Next:
1. S1 spike (Opus) per design §10, starting with §5 item 10 (17.x pager pages), from this branch's probes and harness.
2. If item 10 has no library-side route: a Fable 5.1 agent at max effort searches for a fix (UIKit, reflection, introspection; D87).
3. Then S2–S5 per design §10 (S5 applies design §8 on main); target 2 after (d) lands.

Tests (SHEETP lanes, every config green; rows in `SHEET-s4-data/sheetp.txt`): native and proxy 30 / 30 on all six OSes; ours 30 / 30 on
17.5, 18.5, 26.5, 27.0; `ours{pan=gesture}` 14 / 14 on 18.5; maskTop and uikitPan 12 / 12 on 17.5, 18.5, 27.0; proxy refresh 3 / 3 on 17.5,
18.5, 27.0; B3 repeats 3 / 3 × 4; 17.5 page checks 2 / 2 × 4 and 1 / 1.
Usage: weekly all-models 11 % at the end of the resume (the week reset on 2026-11-06; shared with other sessions).
