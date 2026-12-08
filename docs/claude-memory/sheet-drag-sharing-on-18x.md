---
name: sheet-drag-sharing-on-18x
description: "Inside a .sheet SwiftUI 18.0-18.6 shares a .simultaneousGesture drag with the sheet's pan (17.5 / 26.5 / 27.0 do not); D47 (SHEET-s3, proposal) made the pan exclusive (adaptive) from iOS 18 for vertical views, cost: native horizontal pagers, REFUSED by the user (D74, 2026-11-02); also lays content out large-first then medium, and S7 follows; D94 (header swallows a sheet drag) is consistent across OSes only on the (d) proxy"
metadata:
  node_type: memory
  type: project
  originSessionId: 4ed2969d-7a51-4de0-93ea-d1988caf1fc2
  modified: 2026-11-08T10:11:51.038Z
---

Measured in DBG-s7 (2026-10-21, D46, `docs/design/SHEET-spike.md` §7, `docs/progress/DBG-s7.md`) on private clones of 18.0, 18.2, 18.4, 18.5 (preferred + forced), 18.6, plus 17.5, 26.5, 27.0 as controls:

- A plain pane with one `.simultaneousGesture(DragGesture)` (or `SpatialEventGesture`) **moves/dismisses** the sheet on 18.x while the gesture also runs; `.gesture` / `.highPriorityGesture` freeze it. On 17.5, 26.5, 27.0 every recognized drag freezes the sheet. ZTronScrollView attaches pan + observer with `.simultaneousGesture` (M3 §8), so on 18.x the sheet takes the drag WITH the view: B1 (large, scrolled to row 15, 150 pt down) sheet +140 and content unchanged, D1a (700 pt down) dismisses the sheet; the finger moves with the sheet so the pan's local translation stays ~0. `-ZTronPanGestureMode gesture` (DEBUG switch, env `TEST_RUNNER_ZS_DEMO_PANMODE`) restores the 27.0 behaviour on 18.5 (content wins, sheet fixed, = native for B1/D1a/D2).
- On 18.x the sheet content is laid out at the LARGE size first and at the detent size right after (pane 768 → 430, a native ScrollView too); S7 (centre rule) shifts a never-touched view by half: a medium-start list opens at offset 169 and follows every resize (disabled views too). `defaultScrollAnchor(.top, for: .sizeChanges)` removes it. 26.5 / 27.0 lay out at the detent size from the start.
- Two tests (`ScrollDisabledUITests.testSheetMediumScrollDisabledStopsTheView`, `SheetUITests.testD1_ours`) were red on all 18.x for exactly these reasons, not because of D38 (`scrollDisabled` works in a sheet on 18.x).

**Why:** SHEET-s1's "content always wins in a sheet" (SPEC S12, D36) was measured on 27.0 + 17.5 only; the unmerged `ztronScrollYieldsToSheet` (branch claude/strange-mendel-e1528c) was never run on 18.x, and its `false` is not `.scrolls` there.

**How to apply:** any sheet test or claim needs an 18.x lane (iPhone 16 Pro clones); compare "ours" with the plain-control (`-ZTronSheetPlain simultaneous|gesture`) before blaming the library; DBG-s5's `.adaptive` attach (branch claude/sharp-banach-dadf23, from iOS 26) is the vehicle if 18.x should get the exclusive attach. See [[swiftui-gesture-priority-facts]] and [[ui-test-harness-gotchas]].

**REFUSED (user, 2026-11-02, D74):** the pager cost below is not accepted. A sheet must behave exactly like a native `ScrollView` and `TabView` must not change. If pure SwiftUI cannot do it, SHEET-s4 evaluates Introspect, reflection or UIKit at 100 % coverage, for this case only. See [[feedback-parity-without-appeal]].

**D47 / SHEET-s3 (2026-10-22, branch claude/sweet-payne-efd027, a proposal on top of DBG-s5 + DBG-s7, nothing merged):** `PanGestureMode.adaptive` is selected from iOS 18 (not 26) for views with a vertical axis (`attached(…axes:)`, 3 logic lines). 18.5: B1 content 660 → 520 sheet fixed, D1a content to 0, D2 content to 0 = native; `.scrolls` = C1 = C3. Measured costs: a vertical ZTron list in a native horizontal `TabView(.page)` stops turning the page (tab 1 → 0, as on 26+); a vertical list in a native vertical page wins the drag (page 50/list 0 → 0/50); horizontal views keep `.simultaneous` (carousel in a page still scrolls it). `isPresented` CANNOT detect a sheet: 0 at the root of a NavigationView inside a sheet and in a TabView page inside it (1 in sheet, cover, popover, push). Disabled / fitting views now freeze the sheet on 18.x like everywhere else (SHEET-s2's `ztronScrollYieldsToSheet` is the answer; an auto-yield for inert views is the follow-up). XCUITest cannot pop a NavigationView with an edge swipe (even a native screen), so the back-swipe exposure is unmeasured. See [[swiftui-gesture-priority-facts]].

**SHEET-s4 (2026-11-08, branch `claude/sheet-s4-parity`, design `docs/design/SHEET-parity.md`, unmerged):** option (d), an invisible
`UIScrollView` per view whose pan moves to the view controller's root view, equals native ScrollView in a sheet on 17.5 / 18.0 / 18.5 /
18.6 / 26.5 / 27.0 (live hand-off and refresher included, with a refresh control on the proxy); (a) maskTop, (b2) `.gesture` on 18.x and
(c) a replayed UIKit pan each miss cases. ACCEPTED as D87 (user, 2026-11-08): on by default in sheets with an opt-out, D60 S scenario folded in, target 2 after (d), Fable 5.1 max search if S1 finds no 17.x pager route. Blocker on 17.x: [[swiftui-175-pager-sheet-large-only]].

**S1 = SHEET-s5 (2026-11-08, branch `claude/silly-poitras-7287e7`, unmerged):** the hit route solves the 17.x pager blocker (no Fable
search); 32 / 35 parity cases = native on 17.5 / 18.5 / 27.0 (R1 / R2 without a refresh control and X1 not comparable). Recommends R2,
the tree route for nesting, `touchesShouldCancel` true, the `repr` mark from 18, refresh control owns the pull. Open rows (K2, K13, K16,
nz G1 / G4, zn G4, mark on ≤ 17, refresh trigger at large) go to S3; estimate 16.5–22 points.

**HDRSHEET-s1 (D94, renumbered from D92; 2026-11-08, branch `claude/practical-maxwell-f7f562`, unmerged):** the user asked for `ztronScrollHeaderSwallowsSheetDrag(_:)` (default true: a drag on a scaling header's content never moves the sheet) that is "consistent across all devices". That is only reachable on (d)'s proxy. Without it 17.5 / 27.0 already swallow (D36) while 18.5 shares the drag (H3: the sheet moves 72..152 AND the header stretches). Mechanism: the proxy's top inset +10 000 pt, because UIKit's sheet takes a drag only from a scroll view at its top edge; our offset past the edge = our rubber band of the proxy's overscroll. It needs R2, since under R1 UIKit decelerates inside the room. Demo: `-ZTronSheetHeaderSwallow 0` gives the sheet's way; strict rows W1–W3. Swallow is the same on 17.5 / 18.5 / 27.0 and `false` = native. User amendment the same day (68e0822): once the header is collapsed, a push up expands the sheet. The push gate sets the proxy's `contentInset.top = -contentOffset.y` in the pan's `gestureRecognizerShouldBegin`. UIKit's sheet reads the scroll view's top edge only after shouldBegin (at `.began`), so changing the inset there redirects the drag (W4 on 17.5 / 18.5 / 27.0); `write` restores the room at rest.
