# SHEET-s5 handoff · 2026-11-08 · Opus 5.5 · max
Status: done. This is the S1 spike of `docs/design/SHEET-parity.md` §10 (D87). Only demo, test and doc files changed: no library code, nothing
pushed or merged. The design's header, §3 ("(d) in pager pages", "(d) on S1's rows"), §5 items 1–3 and 5–11, §9 and §10 are updated.

Changed (branch `claude/silly-poitras-7287e7` = main dc4892e + `claude/sheet-s4-parity` 8a3b2f8; 18 commits from f62e185, the last one
holds this handoff):
- `Demo/ZTronScrollViewDemo/SheetS1Probes.swift` (new):
  - the item-10 routes: an anchorless proxy with `-ZTronSheetAXHost root|wrapper|hit`, re-declared detents, a UIKit detent restore;
  - the nesting probe: `-ZTronSheetNest nn|zz|nz|zn` and `-ZTronSheetNestTree tree|tree0`;
  - R2 (`-ZTronSheetRelease r2`) and the occlusion marks (`-ZTronSheetOcclusion repr|press|press2`);
  - our refresher on the proxy: `-ZTronSheetOurRefresher` and `-ZTronSheetRefresherKeep`;
  - the zoom stand-ins, and the readouts (`ax.*`, `in*`, `oc.*`, `rf.*`, `r2.*`, `z*`).
- `Demo/ZTronScrollViewDemo/SheetParityProbes.swift`: the proxy shared by both routes, `-ZTronSheetProxyCancel`, `-ZTronSheetIdleInset`,
  and the readouts `px.vc` / `px.tsc` / `px.w` / `px.cw` / `px.x`.
- `Demo/ZTronScrollViewDemo/SheetScreen.swift`: S1's contents (controls, nest, zoom, header, nav push, overlay) and their summary fields.
- `Demo/ZTronScrollViewDemoUITests/SheetParityUITests.swift`:
  - P6–P8;
  - `SheetRowsUITests`: 47 cases (K1–K16, G1–G8, Z1–Z6, H1–H4, Q1–Q4, O1–O6, F1–F3);
  - `evidence()` tolerates a popped scroller (Q2).
- `scripts/sheet-parity-table.py`: `--fields` on the matrix.
- `docs/design/SHEET-parity.md`.
- `docs/progress/SHEET-s5-data/`:
  - `sheetp.txt`: all 885 `SHEETP` rows;
  - `tables.md`: every group as a case × OS matrix;
  - `findings.md`: the running notes;
  - the lane scripts.

Findings (details in design §3 and §5):
- **Item 10, the blocking one, is solved by the hit route.**
  - A SwiftUI leaf reports the viewport's `.global` frame. In a sheet that is window space, on 17.5, 18.5 and 27.0.
  - One main-queue hop later, the shell finds the sheet with a scene walk and hit-tests its root view at the viewport's centre.
  - The proxy goes into the deepest view that holds the viewport. In a pager, that is the page cell's hosting view.
  - No UIKit view enters SwiftUI's content, so 17.x pager sheets keep their detents and the app's `selection` binding.
  - The parity suite equals native in 32 of 35 cases on 17.5, 18.5 and 27.0. The three exceptions are R1 and R2 (run without a refresh
    control) and X1 (a cover, so no sheet).
  - D87's Fable search is not needed.
- **Rejected item-10 routes:**
  - re-declaring the detents, or restoring UIKit's: both leave the app's `selection` binding stale;
  - the proxy on the root view: the sheet tracks it instead of the pager (P2, P6, P7).
- **Native pager semantics differ per OS:** 17.5–18.6 track the pager, and 26+ track the page's list.
- **27.0 aborts** on a hosting-view hit test inside SwiftUI's update. All UIKit work runs one main-queue hop later (b11f098).
- **S1's rows, by group:**
  - **Nesting:** the tree route puts the inner proxy inside the outer one, with no `require(toFail:)` link.
    - zz G1–G8 = native on all three OSes.
    - nz: G1 and G4 differ. Our inner's pan sits on the root view and loses same-axis drags to SwiftUI's outer scroll view.
    - zn: G4 differs, because SwiftUI's inner scroll view cannot sit inside our proxy.
  - **Controls:** `touchesShouldCancel(in:)` returning true makes K3, K5, K8 and K9 = native on all three OSes, and K13 and K16 = on 17.5 and
    18.5. K15 is a layout difference under the keyboard, not the route.
  - **Overlays:** the `UIGestureRecognizerRepresentable` mark (18+) = native on 10 of 10 rows on 18.5 and 27.0. SwiftUI gesture marks claim
    the touch: `press` on every OS, `press2` on 17.5 and 27.0.
  - **Release:** R1 = R2 on all ten rows on all three OSes. F1 lands at 571 against UIKit's 572. Recommendation: R2.
  - **Refresher:** UIKit's control owns the pull and the inset, and the inset is written only while the proxy is idle. R1 and R2 then land
    within 2 pt of native by UIKit's offsets. SHEET-s4's "16 pt deeper" came from the readouts; the probe that rewrote the inset every
    frame pulled 42 pt less.
  - **Zoom:** pinch, double tap and the vertical pan work. Z3's missing horizontal pan is a probe artifact: the mirror uses the content's
    width × zoom (148 against 402 pt).
  - **Header:** = by movement on 18.5 and 27.0. On 17.5 our own view starts collapsed in a sheet too, even without the proxy. That is the
    library's first layout, not the route.
  - **Q2's edge back swipe:** = on all three OSes.

Decisions:
- **D89 (user, 2026-11-08): S1's recommendations are the basis for S2.** The user was asked "Accept S1's recommendations as the basis
  for S2?" and answered "Accept them" (relayed by the SHEET-s4 session). They are:
  - the hit route on every OS, with the representable route as the 18+ fallback (items 3, 10);
  - R2 (item 5) and the idle sync (item 6);
  - the tree route (item 7) and `touchesShouldCancel` true (item 8);
  - the `repr` mark from 18 (item 9);
  - the refresh control owning the pull (item 11).
- The open rows go to S3. Recorded in `Orchestration.md` (D89), the design's header and §12 item 7.
- Next free: D90. Main is at D88 (PICKER-s2) and does not hold D89 yet, so check main and `git log --all`.

Open (S3 owns these unless noted):
- **K2 on 17.5 and 18.5.** A drag on a Slider's thumb scrolls natively, but the proxy leaves it to the Slider. UIKit's
  `delaysContentTouches` is the likely cause; unmeasured.
- **K13 on 27.0.** A drag that starts on a SwiftUI `Button` fires it and scrolls 118 pt against native's 250 (D86's family). The candidate
  is `shouldBeRequiredToFailBy`.
- **K16 on 27.0.** With the keyboard up, a drag down moves the sheet; native moves nothing.
- **nz G1 and G4.** Candidate: put the inner's pan on the deepest hit-chain view that holds the viewport.
- **zn G4.** No candidate yet.
- **The occlusion mark on ≤ 17.** No route was found:
  - `repr` needs iOS 18;
  - SwiftUI gestures claim the touch;
  - a platform view inside the content reopens item 10.
  This is not an accepted limit (D74).
- **The refresher at large on 18.5 and 27.0.** The proxy's control triggers where SwiftUI's does not. Both pulls end at 147–148 pt. One
  lead: the proxy is 34 pt shorter than SwiftUI's scroll view (734 against 768 pt).
- **Follow-up outside D87:** on 17.5 the scaling header starts collapsed in a sheet without the proxy too (H1 C 0..−240). It looks like
  D48's first-layout family. Fixed by D90 (`docs/progress/FIRSTLAYOUT-s2.md`): a 17.5 sheet first reports a 72 × 0 viewport, where the
  header's inset was recorded without the start-edge rule.
- **Not measured here:** iOS 15/16 (no runtime on this Mac), 18.0 and 18.6 beyond SHEET-s4's rows, 26.x in S1, nesting deeper than two,
  and a sheet presented from a sheet.

Next:
1. S2 core (design §10, 2.5–3.5 points), built on D89: attribution, the sync rules, R2, nested placement, the cancel, mark and refresher
   rules, and unit suites.
2. S3, the shell (4.5–6.5 points): the hit route's reporter and host placement, the proxy, and the open rows above, each measured against
   native first.
3. The 17.5 header follow-up runs in its own session (`header-175-sheet`); it is outside D87.

Tests: 16 lanes ran one at a time under the machine lock (`SHEET-s5-data/lane2.sh`), on fresh `simctl create` devices that were deleted on
exit. Clones got stuck "in creation".
- Totals: 82 configs and 885 rows (`SHEET-s5-data/sheetp.txt`). Apart from the three reds below, every case passed, native and proxy, on 17.5, 18.5
  and 27.0, including the hit route's 35 cases on each OS.
- Three configs had reds; each was fixed and re-run green, or explained:
  - N1–N3 on 27.0 aborted before b11f098;
  - Q2 failed before 6f4a7f7, which was a harness fix;
  - Z1 on 17.5 was a launch flake and passed when re-run alone.
- Host load was 10–400 from other sessions.

The build (`ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj`) was green at every commit.

Usage: weekly, all models, 20 % at the end (Ultra).
