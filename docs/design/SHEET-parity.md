# SHEET-parity · A ZTronScrollView in a sheet behaves like SwiftUI's ScrollView (SHEET-s4, spike + design, 2026-11-02 / 08)

**Requirement (D74, user, 2026-11-02).** Inside a SwiftUI `.sheet` a `ZTronScrollView` behaves exactly like SwiftUI's own `ScrollView`, on every OS,
detent and `presentationContentInteraction`, with the live top-edge behaviour included, and a native `TabView` page pager keeps behaving as with a
native `ScrollView`. If pure SwiftUI cannot do it, Introspect, reflection or UIKit may be evaluated, at 100 % test coverage and limited to this case.
SHEET-s3's exclusive pan from iOS 18 was refused because it stops a `TabView` pager from turning on 18.x.

**Answer.** Only a real `UIScrollView` gives that parity, because the sheet cooperates only with scroll views it can inspect (SHEET-s1 §3).
Option (d) puts an invisible `UIScrollView` (the *proxy*) behind each `ZTronScrollView` that sits in a sheet. Its pan recognizer moves onto
the view controller's root view and becomes the drag source, and its offset drives the view as a render-time transform. Measured with a demo
probe on 17.5, 18.0, 18.5, 18.6, 26.5 and 27.0, with a refresh control on the proxy when the content is refreshable, it equals native in
every comparable case on all six. That includes the live top-edge hand-off (C4), `.scrolls`, `interactiveDismissDisabled`, a
`NavigationStack` and a `TabView` pager inside the sheet. SHEET-s4 read one refresher row as 16 pt deeper (R1 on 27.0); S1 traced that to
the readouts, and with the refresh control owning the pull both refresh rows are within 2 pt of native (§5 item 11). On 17.5 one topology
still differs, through SwiftUI itself: a sheet whose `TabView` page holds any UIKit view opens large-only (§3 (d)). S1 (SHEET-s5) routes
around it. The proxy is no longer a SwiftUI view; it sits in the UIKit view the sheet hit-tests at the viewport's centre (the hit route, §5
item 3). That equals native on the whole suite on 17.5, 18.5 and 27.0, pagers included. Pure SwiftUI (a), detection alone (b) and D60's
recognizing pan with the sheet's rules replayed (c) each miss cases (§3).

**Accepted (D87, user, 2026-11-08):** (d), on by default and limited to sheets by a public-UIKit detector, with an opt-out (§4). Cost
≈ 13.5–18 points (Max 5x) in five sessions (§10; S1 re-estimated it at ≈ 16.5–22). It needs a SPEC S2 amendment (§8). The user's answers are in §12.

**Accepted (D89, user, 2026-11-08):** S1's recommendations in §5 are the basis for S2. They are the hit route with the
representable route as the 18+ fallback (items 3, 10), R2 (item 5), the idle sync (item 6), the tree route (item 7),
`touchesShouldCancel` true (item 8), the `repr` mark from 18 (item 9) and the refresh control owning the pull (item 11). The open rows
go to S3 (§12 item 7).

Branch `claude/sheet-s4-parity` (demo, tests and docs only; the library is untouched):
- `Demo/ZTronScrollViewDemo/SheetParityProbes.swift`: the probes for (b), (c) and (d);
- `Demo/ZTronScrollViewDemo/SheetScreen.swift`: the harness switches;
- `Demo/ZTronScrollViewDemoUITests/SheetParityUITests.swift`: 30 cases;
- `scripts/sheet-parity-table.py`: tables and the native comparison (`--matrix`).

Handoff: `docs/progress/SHEET-s4.md`.

## 1. Method

**Harness.** `SheetScreen` presents the same content per variant: 80 rows (content height 3520 pt), detents medium + large unless a case
says otherwise, the readout outside the scroller. The variants are:
- `native`: SwiftUI's `ScrollView`;
- `ours`: main at dc4892e, merged into the branch (3c69c9b);
- `maskTop`: option (a);
- `ours` with `-ZTronPanGestureMode gesture`: option (b) on 18.x;
- `uikitPan`: option (c);
- `proxy`: option (d).

Each case launches the app and presents the sheet. Some cases first scroll to row 15 (`mid`, offset 660) or 220 pt (`near`). The case
then resets the counters and makes one XCUI drag in the scroller: a 0.05 s press, then a drag at `.slow`, or `.fast` for a flick, then
a 0.3 s hold unless it flicks. After 1.5 s it reads the readout:
- the sheet's top in window points (min..max while the finger was down and after), dismissal and the final detent;
- the content offset range and its end value;
- the frames in which both moved, and the pager tab;
- the probe counters.

**Verdict letters.** D = dismissed, S = the sheet moved ≥ 20 pt, C = the content moved ≥ 20 pt, T = the pager turned. "Equal to native" means
the same letters, numbers within max(15 pt, 10 %), and the same final detent (`scripts/sheet-parity-table.py --matrix`).

**Lanes.** Private `simctl clone`s run under the machine-wide UI lane lock at host load 3–325 on 8 cores. Each row is one run; a red is
re-run alone before it counts. The non-native variants add `defaultScrollAnchor(.top, for: .sizeChanges)`, so 18.x's presentation transient
(D48, §11) does not start the medium cases at 169.

| Case | Setup | Drag |
|---|---|---|
| A1 / A2 | medium, at the top | down 250 / flick down |
| A3 | large, at the top | down 250 |
| A4 | large only, at the top | down 250 |
| E1 / E2 | `interactiveDismissDisabled`: medium / large only | down 300 / 250 |
| B1 / B2 / B3 | large, scrolled to 660 | down 150 / up 150 / flick down 300 |
| M1 / M2 | medium, scrolled to 660 | down 150 / up 150 |
| D1 | large, scrolled to 660 | down 700 (past the top) |
| D2 | large, scrolled to 220 | one 520 pt drag down across the top |
| C1 / C4 | medium, at the top | up 250 / up 520 |
| C2 | medium, at the top, `.presentationContentInteraction(.scrolls)` | up 250 |
| C5 | large, at the top | up 250 |
| N1 / N2 / N3 | a `NavigationStack` (inline title) in the sheet: as A1 / B1 / C1 | as A1 / B1 / C1 |
| P1 / P2 / P3 | a `TabView` page pager of three lists in the sheet: large / medium / large scrolled | swipe left 240 / up 250 / down 150 |
| I1 / I2 | the same pager inline (no sheet): target 2 | swipe left 240 / up 200 |
| R1 / R2 | `.refreshable`, medium / large, at the top | down 250 |
| X1 / X2 / X3 | `fullScreenCover` / `popover` (a sheet on iPhone) / the popover at rest | down 250 / down 250 / none (detection row) |

## 2. Native oracle and ours today

Native (SwiftUI's `ScrollView`), one row per OS, grouped where the OSes agree. `D` = dismissed; `S a..b m/l` = the sheet's top moved
between a and b (window points) and ended at medium / large; `C a..b` = the content went from a to b; `T` = the pager turned.

| Case | 17.5 | 18.0 / 18.5 / 18.6 | 26.5 / 27.0 |
|---|---|---|---|
| A1, A2 | D | D | D |
| A3 | S 69..399 m | S 72..410 m | S 62..415 m |
| A4 | S 69..309 l | S 72..312 l | S 62..302 l |
| B1 | C 660..520 | C 660..520 | C 660..520 |
| B2 | C 660..800 | C 660..800 | C 660..800 |
| B3 | C 660..88 | C 660..34 / 88 / 61 | C 660..88 |
| C1 | S 69..399 l | S 72..410 l | S 62..415 l |
| C2 | C 0..237 | C 0..240 | C 0..250 |
| C4 | S 69..399 l, then C 0..178 | S 72..410 l, then C 0..172 | S 62..415 l, then C 0..168 |
| C5 | C 0..237 | C 0..240 | C 0..240 |
| D1 | C −16..0 | C −16..0 | C −16..0 |
| D2 | C −131..0 | C −132..0 | C −132..0 |
| E1 | S 399..486 m | S 410..499 m | S 415..506 m |
| E2 | S 69..148 l | S 72..152 l | S 62..142 l |
| I1 | T | T | T |
| I2 | C 0..190 | C 0..190 | C 0..190 |
| M1 / M2 | C 660..520 / 660..800 | C 660..520 / 660..800 | C 660..514 / 660..806 |
| N1 | D | D | D |
| N2 | C 660..520 | C 660..520 | C 660..520 |
| N3 | S 69..399 l | S 72..410 l | S 62..415 l |
| P1 | T | T | T |
| P2 | C 0..240 | C 0..240 | **S 62..415 l** |
| P3 | C 660..520 | C 660..520 | C 660..520 |
| R1 | C −83..0 | **C −140..0** | C −86..0 |
| R2 | C −147..0 | C −148..0 | C −148..0 |
| X1 | C −112..0 | C −113..0 | C −113..0 |
| X2 | D | D | D |
| X3 | − (detection only) | − | − |

Ours today (main at dc4892e), compared with native on the same OS: `=` within the tolerance, else what it did. 18.0 and 18.6 were not run
for ours.

| Case | 17.5 | 18.5 | 26.5 | 27.0 |
|---|---|---|---|---|
| A1, A2 | C −100..0 | = | C −104..0 | C −104..0 |
| A3, A4 | C −112..0 | = | C −113..0 | C −113..0 |
| B1 | = | S 72..212 l | = | = |
| B3 | = | S 72..410 m, C 638..660 | = | = |
| C1 | C 0..240 | = | C 0..250 | C 0..250 |
| C2 | = | S 72..410 l | = | = |
| C4 | C 0..510 | = | C 0..532 | C 0..532 |
| D1 | = | D | = | = |
| D2 | = | S 72..582 m | = | = |
| E1 | C −115..0 | S 410..499 m, C −88..0 | C −120..0 | C −120..0 |
| E2 | C −112..0 | S 72..152 l, C −79..0 | C −113..0 | C −113..0 |
| I1 | − | = | − | − |
| M1 | = | S 410..550 m | = | = |
| M2 | = | S 270..410 m | = | = |
| N1 | C −156..−56 | = | C −174..−70 | C −174..−70 |
| N2 | = | S 72..212 l | = | = |
| N3 | C −56..184 | = | C −70..180 | C −70..180 |
| P1 | − | = | − | − |
| P2 | = | S 72..410 l | C 0..250 | C 0..250 |
| P3 | = | S 72..212 l | = | = |
| R1 | C −100..0 | D | C −104..0 | C −104..0 |
| R2 | C −112..0 | S 72..410 m | C −113..0 | C −113..0 |
| X2 | C −100..0 | = | C −104..0 | C −104..0 |
| B2, C5, I2, X1, X3 | = | = | = | = |
| **differ** | **15 / 30** | **14 / 30** | **16 / 30** | **16 / 30** |

Reading the tables:
- **Native is one policy with per-OS geometry** (large top 69 / 72 / 62, medium top 399 / 410 / 415 on 17.5 / 18.x / 26+). It has two per-OS
  differences: a pager in a medium sheet expands the sheet on 26+ but scrolls the page's list before (P2), and a refreshable sheet pulls 140
  pt on 18.x against 83–86 elsewhere (R1). Flick ends vary from run to run (B3, below). Whatever the sheet does per OS, (d) inherits it; (c)
  would have to replay it.
- **Ours today on 17.5, 26.5 and 27.0: the sheet never moves while a drag starts on the view.** There is no dismiss or collapse from the
  top (A, E, N1, X2), no expansion (C1, and P2 on 26+) and no hand-off (C4), and a pager never turns, in or out of a sheet (P1, I1).
- **Ours today on 18.5: the top-edge cases match**, because SwiftUI shares our drag with the sheet (D46). The same sharing moves the sheet
  under a scrolled view (B1, M1, M2, N2, P3), dismisses it (D1, R1) and expands it under `.scrolls` (C2).

## 3. Options, measured

Cases that differ from native (`=` everywhere else). The 12-case subset is A1 A3 A4 B1 C1 C2 C4 C5 D2 E1 P1 R1.

| Option | 17.5 | 18.5 | 27.0 | Other OSes |
|---|---|---|---|---|
| ours today | 15 / 30 | 14 / 30 | 16 / 30 | 26.5: 16 / 30 |
| (a) `maskTop` | 4 / 12: C2 C4 C5 R1 | 6 / 12: C2 C4 C5 R1 B1 D2 | 4 / 12: C2 C4 C5 R1 | − |
| (b2) `.gesture` on 18.x | − | 9 / 14: A1 A3 A4 C1 C4 E1 I1 P1 R1 | − | − |
| (c) `uikitPan` | 2 / 12: C4 R1 | 2 / 12: C4 R1 | 2 / 12: C4 R1 | − |
| (d) `proxy` | R1 R2 P2 (§(d)) | R1 R2 | R1 R2 | 18.0, 18.6, 26.5: R1 R2 |
| (d) + refresh control | 0 / 3 | 0 / 3 | R1: −102 against −86 | − |

### (a) Pure SwiftUI

New here: **`maskTop`**. The view yields to the sheet (SHEET-s2's mask) exactly while it rests at its top edge. It decides that by itself,
with no app code. Results: on 17.5 and 27.0 it equals native in 8 of the 12 subset cases, on 18.5 in 6. It loses `.scrolls` (C2: the sheet
expands where native scrolls), the hand-off (C4: the sheet expands, then the content stays), the largest detent (C5: nothing moves) and the
refresher (R1: the sheet dismisses). On 18.5 the unmasked view shares its drag again once it leaves its top (B1: the sheet moves 140 pt; D2:
it collapses to medium).

The limit is structural. A view that is a gesture region cannot know the drag's direction before the drag starts (SHEET-s1 §4). So a masked view
at the top gives an upward drag to the sheet when native scrolls the content:
- at the largest detent (C5);
- under `.scrolls` (C2).

An unmasked view never hands a drag to the sheet mid-gesture (C4). On 18.x an unmasked view still shares its drag with the sheet (D46).

Considered, and rejected without a build:
- **A hidden SwiftUI `ScrollView` as the drag source.** S2 forbids wrapping `ScrollView`. Behind the content it never receives a touch; above
  it, it takes the content's taps.
- **Yielding per detent** (SHEET-s2's recipe, measured there). No collapse from the largest detent, no hand-off, and the app must drive it.
- **The exclusive attach** (SHEET-s3). Refused (D74).
- **Reading the sheet from SwiftUI.** The detent, the content interaction and `interactiveDismissDisabled` are not readable from the
  environment. `isPresented` reads false under a `NavigationView` root inside a sheet (SHEET-s3).

### (b) Detection only

**The detector works with public UIKit.** A zero-size representable view walks the responder chain to its view controller. It climbs `parent`
to the presented controller and requires that controller's `presentationController` to be a `UISheetPresentationController`. A popover counts
too when it has adapted to a sheet in compact width. What it reads:
- `selectedDetentIdentifier`;
- the detent identifiers (16+);
- `prefersScrollingExpandsWhenScrolledToEdge` (false under `.scrolls`);
- `isModalInPresentation`.

Measured (`det.*` fields):
- it finds the sheet with and without a `NavigationStack`, and with a `TabView` inside;
- a `fullScreenCover` reads `.overFullScreen`, with no sheet controller (X1);
- inline content has no presentation (I1);
- a `popover` on iPhone (X3, at rest) reads `.popover` (style 7) with a sheet controller: the adapted `adaptiveSheetPresentationController`.
  X1 and X3 read the same on all six OSes.

It cannot read a custom detent's height. `Detent.resolvedValue(in:)` needs UIKit's private context, and an app-made context crashed the demo
(`doesNotRecognizeSelector` inside `_UISheetDetentBlockMedium`). So with custom detents "at the largest detent" is unknown.

Detection alone only chooses among SwiftUI attaches, and none of them is parity:
- **(b1) `maskTop` in sheets** gives (a)'s results.
- **(b2) the exclusive `.gesture` on 18.x in sheets** gives 17.5's and 27.0's "content always wins". Measured on 18.5 with the DEBUG switch
  `-ZTronPanGestureMode gesture` (14 cases), 9 differ: A1, A3, A4, C1 and E1 keep the drag in the content, C4 has no hand-off, R1 pulls our
  refresher (−100 against −140), and P1 and I1 do not turn (the switch is global; b2 would keep I1 as today). A `TabView` pager inside the
  sheet stops turning on 18.x: that is SHEET-s3's refused cost, moved into the sheet.

### (c) D60's recognizing UIKit pan, with the sheet's decision replayed

The probe puts one `UIPanGestureRecognizer` on the controller's root view (the 18+ representable route also exists, `-ZTronSheetUKRoute`).
It requires the sheet's pan to wait for it (`shouldBeRequiredToFailBy`). It declines:
- horizontal drags, so a pager turns;
- a downward drag at the top inside a sheet, so the sheet dismisses or collapses;
- an upward drag at the top when the sheet expands and is not at its largest detent.

Otherwise it accepts and drives the offset with a UIKit-like band. Results: equal to native in 10 of the 12 subset cases, on 17.5, 18.5 and
27.0 alike. It misses C4: the sheet expands to large and the content never takes over. It also misses R1: the replayed "down at the top"
rule gives a refreshable sheet's pull to the sheet, which dismisses, while native pulls the refresh control. Fixing R1 means replaying one
more private rule.

What it misses by construction:
- **The live hand-off (C4).** After a decline the sheet owns the touch; after an accept it never gets it. No public API passes a sequence
  between them.
- **Custom detents.** The largest detent is unknown (above).
- **Replayed rules.** The rules are the sheet's private policy, replayed per OS. A UIKit change breaks parity silently.

### (d) A proxy UIScrollView as the drag source

The probe adds `SheetProxyAnchor`, a representable leaf in the scroller's background. It holds a clear `UIScrollView` (the proxy):
- the proxy has no indicators, `.never` inset adjustment, `alwaysBounceVertical` and `scrollsToTop = false`;
- the proxy fills the viewport, with `contentSize` and `contentInset` mirrored from ours (`adjustedContentInset`, which has a navigation
  bar's inset);
- at `didMoveToWindow` its `panGestureRecognizer` moves to the nearest view controller's root view. `gestureRecognizerShouldBegin` keeps only
  touches that start inside the viewport;
- `scrollViewDidScroll` writes the proxy's offset into `ZTronScrollState`. While the proxy is idle, a per-frame tick writes ours back;
- our own pan and observer are masked (`ztronScrollYieldsToSheet(true)`), so no SwiftUI drag holds the sheet.

Results:
- **Without a refresh control, equal to native in 28 of 30 cases on 18.0–27.0, and in 27 of 30 on 17.5 (P2, below).** The two misses are the
  refresher: native keeps the sheet still and pulls the refresh control, while the proxy hands the pull to the sheet (R1 dismisses, R2
  collapses).
- **With a refresh control** (`-ZTronSheetProxyRefresh`: a clear `UIRefreshControl` on the proxy while the content is refreshable), R1 and
  R2 equal native on 17.5 and 18.5. On 27.0 R2 equals and R1 pulls −102 against −86: the same verdict, 16 pt apart. Native's offset reader
  can lose points while the control refreshes, so S1 compares the UIKit offsets directly.
- **B3 is flick variance, not a difference.** A flick down from 660 ended, over four runs each on 18.0 and 18.6, at 34–100 with native and
  at 59–88 with the proxy; both mostly at 88, as on the other OSes.
- **P2 on 17.5: SwiftUI 17.5 makes a pager sheet large-only once a `TabView` page holds a UIKit view.** With the proxy, and with
  (c)'s probe, the pager sheet reads detents `[large]` and opens at the large height. P1 and P3 start large anyway, so they equal native.
  Checks on 17.5, with a pager of SwiftUI's own `ScrollView`s:
  - an inert `UIViewRepresentable` (no recognizer, no code) in each page gives the same `[large]`. Walking the responder chain changes
    nothing, and neither does leaving the proxy's pan on the proxy or moving it to the window;
  - inserting the inert view 1 s after the page appears switches the open sheet to large. Removing it 1 s after does not bring medium back;
  - repeating `.presentationDetents([.medium, .large])` inside the page keeps both detents, and P2 then equals native.

  So a page that has held a platform view publishes its own detents (by default `[large]`) over the sheet's. 18.0–27.0 keep both detents
  (P2 is equal there). The effect hits every UIKit anchor inside a pager page in a sheet on 17.x: (c), (d), D60's shell, and possibly
  D31's observer on 16 (unverified, M1 lane). §5 item 10 has S1's routes.
- The merge of main (3c69c9b) changed nothing measurable: the 27.0 subset re-ran equal.

Why it works:
- The sheet treats the proxy like any scroll view. It reads its offset and pins it at the top while the sheet moves. It hands the drag to the
  content at the largest detent (C4: the sheet expands, then the content scrolls in the same drag).
- The proxy's own direction rule fails horizontal drags, so a `TabView` pager turns (P1 and I1: `px.b=0`).
- On 18.x no SwiftUI drag is left to share with the sheet.

Counters in every row:
- `c.pan.ev.drag=0`: our pan never ran;
- `c.content.body=0`: no content body re-ran (S4);
- `px.host`: the root view the pan moved to (`_UIHostingView` on 17.5, `HostingView` or `_UIHostingView` on 27.0).

### (d) in pager pages: S1's routes (SHEET-s5, 2026-11-08)

Branch `claude/silly-poitras-7287e7`, probes in `Demo/ZTronScrollViewDemo/SheetS1Probes.swift`, rows in `SHEET-s5-data/sheetp.txt`.

**The large-only sheet is SwiftUI 17.x's, not the proxy's.**
- On 17.5 any platform view in a `TabView` page in a sheet triggers it: an inert `UIView` in an overlay, an inert
  `UIViewControllerRepresentable`, and SwiftUI's own `TextField`.
- The page gets no hosting controller of its own: the anchor's controller is the sheet's `PresentationHostingController`.
- SwiftUI swaps the detents between the anchor's `makeUIView` (`[medium, large]`) and its `didMoveToWindow` (`[large]`).

**Native pager behaviour differs per OS**, so a route must follow each OS, not one rule. New cases P6–P8: the content at the top with a
drag down at large (P6) and at medium (P7), and the content scrolled with a drag down at medium (P8).

| case | 17.5 | 18.5 | 27.0 |
|---|---|---|---|
| P2 medium, at the top, drag up | C 0..240 | C 0..240 | S expands |
| P6 large, at the top, drag down | C −111 (rubber band) | C −112 | S collapses to medium |
| P7 medium, at the top, drag down | C −98 | C −98 | D |
| P8 medium, scrolled, drag down | C 660 → 520 | C 660 → 520 | C 660 → 514 |

On 17.5–18.6 a vertical drag that starts on the page's content never moves the sheet: the sheet tracks the pager. On 26+ it tracks the page's
list as it tracks a plain list. SHEET-s4's representable route equals native on P1–P8 on 18.5 and 27.0.

**Routes measured on 17.5** (P1–P8):

| route | detents | P2 / P6 / P7 | the app's `selection` binding |
|---|---|---|---|
| re-declare the detents inside our view (read at the anchor's first `makeUIView`) | kept | = | stale in P4 / P5 |
| put UIKit's detents back when SwiftUI swaps them | kept | = | stale in P4 / P5 |
| anchorless: the proxy on the sheet's root view | kept | S / S / D | follows |
| **anchorless: the proxy in the view the root hit-tests at the viewport's centre** | kept | = | follows |

- Re-declaring overrides the app's `.presentationDetents(_:selection:)`. Restoring changes UIKit's detents behind SwiftUI's back. Either way
  the app's binding stops following the sheet, so neither is acceptable.
- On the sheet's root view the proxy is the first scroll view in a depth-first walk of the sheet, so UIKit tracks it instead of the pager.
- In the hit-tested view the proxy sits where a native `ScrollView`'s scroll view would. In a pager that is the page cell's hosting view,
  below the pager's `PagingCollectionView`. For plain content it is the root view, and in a `NavigationStack` it is the pushed controller's
  hosting view.

**The hit route on the whole suite** (`-ZTronSheetProxyRoute anchorless -ZTronSheetAXHost hit`, 35 cases with P4–P8):
- equal to native in every comparable case on 17.5, 18.5 and 27.0;
- the misses are config artifacts:
  - R1 and R2 ran without the refresh control. With it, they are in §5's rows;
  - X1 is a `fullScreenCover`. There is no sheet, so the probe fell back to the presenting root. The library keeps its own pan outside
    sheets (§4);
- on 27.0 the first build aborted the app in N1–N3. The probe hit-tested a hosting view inside SwiftUI's update, which trips an
  AttributeGraph precondition (17.5 tolerates it). One main-queue hop after the update fixes it: b11f098 is equal on 18.5, and the 27.0 re-run
  is in §5's rows.

Measured along the way:
- SwiftUI's `.global` is window space in a sheet on all three OSes: the reported frame equals the scroller's XCUI frame.
- S4 holds: no content body re-ran. P1 and I1 build the next page, as native does.

### (d) on S1's rows (SHEET-s5, 2026-11-08)

`SheetRowsUITests` holds 47 new cases in seven groups, and `SheetParityUITests` adds P6–P8. Every case ran against SwiftUI's own
`ScrollView` (native) on 17.5, 18.5 and 27.0. The matrices are in `docs/progress/SHEET-s5-data/tables.md` and the probe options in
`SheetS1Probes.swift`. "(d)" is SHEET-s4's probe (the representable route); the pager and navigation cases ran the hit route.

| Group | Native | (d) as SHEET-s4 probed it | S1's fix (probe option) | With the fix |
|---|---|---|---|---|
| Controls (K1–K16) | A vertical drag that starts on a Slider's track, a Stepper, a color well or a text field scrolls (on 17.5 and 18.5 the Slider's thumb too). Taps, a horizontal Slider drag, wheel and date pickers (D84) and the keyboard rows act on the control | K2 (17.5, 18.5), K3, K5, K8 and K9 leave the drag to the control. K13 scrolls 260 pt against 128 on 18.5, and 118 against 250 on 27.0, where the Button fires too | `touchesShouldCancel(in:)` answers true (`-ZTronSheetProxyCancel`), as SwiftUI's own scroll view does | K3, K5, K8 and K9 = on 17.5, 18.5 and 27.0; K13 and K16 = on 17.5 and 18.5. Open (§5 item 8): K2 on 17.5 and 18.5, K13 and K16 on 27.0. K15 is a layout difference: under the keyboard our viewport shrinks, while SwiftUI's `ScrollView` keeps its frame and insets its content, so the relative drag point lands on another row |
| Nesting (G1–G8: zz, nz, zn) | Same axis: the inner scrolls, and a drag down at its top moves the sheet. Across the axis: the outer scrolls, or the sheet moves | zz: G4, G7, G8. nz: G2, G5, G7, G8. zn: G4, G7, G8. The same on 17.5, 18.5 and 27.0 | The inner proxy inside the outer proxy, with no `require(toFail:)` link (`-ZTronSheetNestTree tree0`) | zz: G1–G8 = on 17.5, 18.5 and 27.0. nz: G1 (SwiftUI's outer scrolls instead of our inner) and G4 (the sheet moves at medium) still differ. zn: G4 (the sheet moves at medium) still differs. The rest = on all three OSes (§5 item 7) |
| Zoom (Z1–Z6) | None (compared with ours) | Pinch, double tap and a vertical pan when zoomed work; a horizontal pan when zoomed does not (Z3) | None | A probe artifact: it mirrors the content's own width × zoom (148 pt in a 402 pt viewport). S3 mirrors our zoomed scroll extent |
| Scaling header (H1–H4) | A 240 pt block stands in for the header: H1 dismisses, H2 scrolls, H3 moves the large-only sheet, H4 scrolls | = by movement on 18.5 and 27.0. On 17.5, H1 and H3 differ because the header starts collapsed (offset 0; its rest is −240) | None | None needed. Our own view started collapsed in a 17.5 sheet too, without the proxy (H1 C 0..−240): the library's own first layout, not the route. Fixed by D90 (FIRSTLAYOUT-s2): 17.5 first reports a 72 × 0 viewport, and the header's inset recorded there now keeps the start edge; with the proxy H1–H4 = by movement on 17.5 too |
| Pushed screen (Q1–Q4) | Q1 scrolls, Q2's edge swipe pops, Q3 dismisses, Q4 scrolls | = (Q1 by movement: our offsets include the navigation bar's inset, D56) | None | Q2 = on 17.5, 18.5 and 27.0: both pop |
| Overlays (O1–O6) | A drag that starts on an overlay drawn above the view does not scroll it | O1 and O4 scroll | A touch-down mark from our viewport; the proxy's pan begins only after it (§5 item 9) | `repr` (18+): O1–O6 and A1, B1, C1, C4 = on 18.5 and 27.0. On 17.5 no mark works: `repr` needs 18, and SwiftUI gesture marks claim the touch (§5 item 9) |
| Flicks (F1–F3; A2, B1, B3, C4, D1, D2, M1) | Measured in §2 | = | R2 (`-ZTronSheetRelease r2`) | R1 and R2 are equal on all ten on 17.5, 18.5 and 27.0. Our solver lands where UIKit's deceleration does (F1: 571 against 572 pt) |
| Refresh (R1, R2) | Read from UIKit's offsets. 27.0: R1 pulls to −144 with the control's 60 pt inset held at the bottom, and the action runs; R2 pulls to −148 and does not trigger at large. 17.5: −140 and −147, both run. 18.5: −140 and −148, neither runs | The clear refresh control alone: offsets close, but nobody runs the action. Our refresher at UIKit's trigger: it runs, but pulls 33–37 pt deeper | UIKit's control stays refreshing for our action (`-ZTronSheetRefresherKeep`); the inset is written only while the proxy is idle (`-ZTronSheetIdleInset`) | Keep alone: R1 pulls 42 pt less (−102 on 27.0, −98 on 17.5), because the probe rewrote the inset during the pull. Keep with the idle inset: R1 and R2 within 2 pt of native on all three OSes (17.5: −138, −147; 18.5: −139, −147; 27.0: −142, −147). The action runs where native's does, except R2 on 18.5 and 27.0 (§5 item 11) |

SHEET-s4's "R1 is 16 pt deeper on 27.0" compared our offset with the native readout, which loses the control's 60 pt while refreshing. Read
from UIKit's offsets, the probe's R1 pull is 42 pt shallower than native's.

## 4. Decision: (d), limited to sheets, on by default (D87)

**Scope rule (the detector of (b)).** The proxy path applies to a `ZTronScrollView` whose view controller chain reaches a presented controller
whose `presentationController` is a `UISheetPresentationController`. An adapted popover's `adaptiveSheetPresentationController` counts too
while it is in effect.
- The detector runs at the anchor's `didMoveToWindow` and again at every touch-down (in the proxy's `gestureRecognizerShouldBegin`), so a view
  that moves between presentations follows.
- Everything else keeps today's code paths: a `fullScreenCover`, a real popover, inline content and pushed screens outside a sheet. The
  anchor is there, but it is inert: no recognizer is moved and no proxy is created.
- `ztronScrollYieldsToSheet(true)` keeps priority: the view stays inert to drags, as today (first match wins, D60 §3 rule 1).
- Every `ZTronScrollView` in a sheet takes the path, whatever its axis. Any SwiftUI drag left on one would hold the sheet (SHEET-s1 §3).

**On by default, with an opt-out.**
- D74 asks for ScrollView's behaviour in sheets, "senza appello". As an opt-in, every app that never heard of the modifier keeps the
  non-native behaviour.
- The detector keeps UIKit to sheets.
- The cost outside sheets is one zero-size `UIView` per `ZTronScrollView`. D31 already has that on 15–16. It needs one regression measure:
  render counters and frame times in a lazy list of 50 carousels.
- The opt-out is one environment value, read once per view (D60's latch). Options:
  - D60's `ztronScrollUIKitPan(_:)` with `.inSheet` in its default set. Only D60's pure core is on main (U2, 34d1868); the modifier and
    the shell come with U3, not built yet;
  - a separate `ztronScrollSheetParity(_ enabled: Bool)`.

  The first keeps one switch for every UIKit drag path (§12 Q2).
- If the user prefers byte-identical structure outside sheets, the same design works as an opt-in through D60's `.inSheet`. Apps then add one
  line to the sheet's root.

**D60.** (d) covers D60's S scenario natively. On a horizontal ZTron pager in a sheet, the horizontal proxy fails vertical drags, so the sheet
expands, collapses or dismisses at every detent with no cones. Horizontal drags page. D60's N scenario (ZTron in SwiftUI's vertical
`ScrollView` on 26+, outside sheets) is unchanged. Its S rows in U3 and U4 are replaced by (d)'s matrix (D87, §12 Q3).

## 5. (d) in the library (design sketch, for S1–S3 of §10)

All UIKit code lives in `Sources/ZTronScrollView/Gesture/UIKit/`, wrapped in `#if canImport(UIKit) && os(iOS)`, like D31 and D60.

1. **Detector.** `SheetDetector` is a pure decision over a small protocol that a view controller adapts to (presented, presentation style,
   sheet controller, parent, being dismissed), so the unit tests need no UIKit. A flip re-runs the adapter body once, never the content's
   (SHEET-s2's precedent). With the hit route (item 3) no view of ours is in UIKit's tree, so the view is attributed without a view chain:
   - at each appearance, the window scene's presented controllers are walked to the topmost sheet that is not being dismissed. The probe
     uses `UIApplication.shared.connectedScenes`, which is unavailable in app extensions. S2 picks an extension-safe source, such as
     the window from `UIWindow.didBecomeKeyNotification`, or marks the path unavailable there;
   - the view belongs to that sheet only if the sheet's root view hit-tests the viewport's centre into one of its descendants;
   - every touch is confirmed. The proxy's pan begins only after a SwiftUI touch-down mark from its own viewport (item 9's mark), so a
     proxy attributed to the wrong sheet never takes a drag;
   - the view re-attributes when its sheet is dismissed or its host leaves the window.

   The scene walk returns no sheet for views outside sheets, so they create nothing: no proxy and no UIKit view, cheaper than SHEET-s4's
   per-view anchor.
2. **Proxy.** A `UIScrollView` subclass:
   - clear, with no indicators and no subviews;
   - `.never` inset adjustment, `scrollsToTop = false`, hidden from accessibility;
   - bounds = the viewport;
   - `contentSize` = our zoomed scroll extent, the frame our own pan scrolls (not the content's size × zoom: Z3);
   - `contentInset` = our adjusted inset: headers, navigation bars, a refresher while it refreshes; plus the header's room while a
     scaling header swallows the drag (§13, D94);
   - bounce flags per axis from our bounce behaviour;
   - one touch at most while zoom is enabled, because our pinch owns two-finger pans.
3. **Route (S1: the hit route, item 10).** No UIKit view sits inside SwiftUI's content:
   - a SwiftUI leaf in the viewport's background reports its `.global` frame (window space in a sheet, measured on 17.5, 18.5 and 27.0)
     into a reference box, with no state, so nothing re-renders (S4);
   - one main-queue hop later, never inside SwiftUI's update (27.0 aborts on a hosting-view hit test there), the shell finds the sheet
     (item 1). It then hit-tests the presented controller's root view at the viewport's centre and walks up to the deepest view whose
     bounds hold the whole viewport. It inserts the proxy there at index 0, with hit-testing off;
   - the proxy's pan goes on the presented controller's root view, filtered to touches that start in the proxy's frame. It goes back to
     the proxy when the view disappears.

   So the proxy sits where a native `ScrollView`'s scroll view would. UIKit then tracks the pager in a pager page on 17.5–18.6, and the
   page's list on 26+, as natively (§3 (d) in pager pages). The host is re-validated at each appearance and when it leaves the window,
   because pager and lazy-stack cells are reused. SHEET-s4's representable route (the anchor's own view chain, the pan on the nearest
   controller's root view) equals native on 18.0–27.0 but makes 17.x pager sheets large-only. It stays the fallback for 18+ if S2 or
   S4 find the hit route's attribution (item 1) failing.
4. **Drag phase.**
   - UIKit owns the offset while the finger is down: `scrollViewDidScroll` → our state, a render-time transform (S4).
   - Our SwiftUI pan and observer are disabled on this path. The mechanism is the yield's: `isEnabled: false` on 18+, `.subviews` on ≤ 17.
   - Pinch and double tap stay attached, because they never hold the sheet (SHEET-s1 P10 / P11).
   - The D31 observer stays the catch and pinch-centroid source on 15–16.
5. **Release: R2 (S1).** R1 and R2 are equal on the ten flick rows on 17.5, 18.5 and 27.0, and our solver lands where UIKit's
   deceleration does. So the choice rests on design, and R2 wins: one release path for every feature (targets, the refresher,
   D49, delegate callbacks, nested hand-off), the same path as outside a sheet, and UIKit owns the offset only while the finger is down.
   - Our `ReleasePipeline` takes UIKit's release velocity (`willEndDragging` × 1000 pt/s) and stops the proxy's own deceleration
     (`targetContentOffset = contentOffset`). The proxy then follows us.
   - It must not fling content the sheet held: if the sheet moved during the drag, the velocity is 0 (A2, C4).
   - R1 stays the documented fallback: the proxy decelerates with UIKit's physics and we follow it; our target behaviours map onto
     `targetContentOffset`.
6. **Idle sync.** We write offset, size and inset to the proxy only while it is neither tracking, dragging nor decelerating, and never
   while its refresh control refreshes. That covers programmatic scrolls, S7 resizes, zoom and the refresher's inset. In the other
   direction, `scrollViewDidScroll` writes our offset only while the proxy tracks, drags or decelerates. S1's probe broke both rules: it
   rewrote the inset every frame, which cost R1's pull (§3 (d) on S1's rows), and it took any `didScroll`. The scaling header's
   collapsed start on 17.5 was not a sync bug: our own view started collapsed in a 17.5 sheet without the proxy too (fixed by D90).
7. **Nesting (S1: the tree route).** Each nested ZTron view has its own proxy, placed where UIKit nests scroll views: the inner proxy is
   a subview of the outer proxy, framed in the outer's content coordinates, so it moves with the outer's offset. There is no failure
   link. UIKit fails the inner's pan at its top edge for a drag down and across its axis, and the sheet treats a scroll view inside the
   one it tracks as nested. zz: G1–G8 = native on 17.5, 18.5 and 27.0.
   - Rejected: the outer pan's `require(toFail:)` on the inner's. It holds the outer until the touch ends (G7, G8), and with sibling
     proxies the sheet takes the inner's drag at medium (G4).
   - A ZTron view inside SwiftUI's `ScrollView` (nz): our inner proxy already sits inside SwiftUI's scroll view, which is UIKit's
     shape; no link. G2, G5, G7 and G8 then equal native on all three OSes, but G1 and G4 do not: our inner's pan sits on the
     root view, and SwiftUI's outer scroll view's pan, deeper in the hit chain, takes same-axis drags first. S3: the inner's pan on the
     deepest view of the hit chain that holds the viewport.
   - SwiftUI's `ScrollView` inside a ZTron view (zn): SwiftUI's scroll view cannot move into our proxy. Without the link, G7 and G8
     equal native, but G4 does not on any of the three OSes: the sheet moves at medium, because SwiftUI's inner scroll view is not
     inside the proxy the sheet tracks. Open for S3.
8. **Controls (S1).** The proxy answers `touchesShouldCancel(in:)` true, as SwiftUI's own scroll view does. A vertical drag that starts on
   a Slider's track, a Stepper, a color well or a text field then scrolls (K3, K5, K8, K9 = native on 17.5, 18.5 and 27.0; K13 and
   K16 too on 17.5 and 18.5). A horizontal Slider drag and taps act on the control (K1, K4, K12), and wheel and date pickers absorb
   their drags (D84; K6, K7 =).
   Open, for S3:
   - K2 on 17.5 and 18.5: a vertical drag that starts on a Slider's thumb scrolls natively (190 pt), and the proxy leaves it to the
     Slider. The likely cause is UIKit's `delaysContentTouches`, which a scroll view outside the content's hit chain cannot apply
     (unmeasured). 27.0's native leaves it to the Slider too;
   - K13 on 27.0: a drag that starts on a SwiftUI `Button` fires the Button and scrolls 118 pt against 250. The press is SwiftUI's, not a
     `UIControl`'s, so `touchesShouldCancel` is never asked (D86's family). The candidate is ordering the hosting view's recognizers
     after the proxy's pan (`shouldBeRequiredToFailBy`), measured against D86's rows;
   - K16 on 27.0: with the keyboard up, a drag down at the top moves the sheet; native moves nothing.
9. **Occlusion (S1).** The proxy's pan begins only after a touch-down mark from its own viewport, so a drag that starts on an overlay drawn
   above the viewport is left alone, as native leaves it. The same mark is item 1's per-touch confirmation.
   - From 18: a recognizer from `UIGestureRecognizerRepresentable` on the viewport, which SwiftUI hit-tests for us. It marks the touch and
     fails at once. O1–O6 and A1, B1, C1, C4 = native on 18.5 and 27.0.
   - The mark cannot be a SwiftUI gesture. A 0 s `LongPressGesture` claims the touch and stops every drag that starts on the viewport, on
     all three OSes; one that never completes does the same on 17.5 and 27.0, and lets drags through only on 18.5.
   - ≤ 17: no mark found. `repr` needs 18, SwiftUI gestures claim the touch, and a platform view in the content would reopen item 10 in
     pager pages. Without a mark, O1 and O4 scroll and item 1 loses its per-touch confirmation. Open for S3: not an accepted limit (D74).
10. **17.x pager pages: solved by item 3's hit route (S1).** On 17.x no platform view may sit inside a `TabView` page in a sheet. Any
    platform view there, SwiftUI's own `TextField` included, makes the sheet large-only (§3 (d) in pager pages). The hit route puts no
    view inside SwiftUI's content and equals native on P1–P8 on 17.5, 18.5 and 27.0, with the app's `selection` binding intact. Rejected:
    - re-declaring the detents, and restoring UIKit's: both break the app's `selection` binding;
    - the proxy on the sheet's root view: the sheet tracks it instead of the pager.

    D87's Fable 5.1 search is not needed. SwiftUI's own `TextField` in a pager page keeps the bug on 17.x for native apps too, and that
    is outside this library.

11. **Refresher (S1).** In a sheet the pull belongs to the proxy's refresh control, which decides whether the sheet or the content takes a
    drag down at the top (SHEET-s4). Its pull and inset stay UIKit's: at its trigger our refresher begins, the control stays refreshing
    until our action ends, and its inset is mirrored into our state, never written back (item 6). With the inset written only while the
    proxy is idle, R1 and R2 pull within 2 pt of native on 17.5, 18.5 and 27.0, by UIKit's offsets, and the action runs where SwiftUI's
    does, except at large on 18.5 and 27.0: there the proxy's control triggers and SwiftUI's does not, although both pulls end at 147–148
    pt. The proxy is 34 pt shorter than SwiftUI's scroll view, which runs under the bottom safe area (734 against 768 pt on 27.0), and
    that may move UIKit's threshold. Open for S3.
    - Rejected: the clear control alone, because nobody runs the action; and ending it at the trigger and writing our hold into the
      proxy mid-pull, which pulls 33–37 pt deeper than native.

**Measured by S1** (§3 (d) on S1's rows): controls, wheel and date pickers; same-axis nesting and ZTron in SwiftUI's `ScrollView`; zoom,
pinch and double tap; our refresher on this path; the scaling header; a pushed screen's edge back swipe; overlays; the keyboard; R1
against R2.

**Still not covered:** 18.0 and 18.6 beyond SHEET-s4's rows; iOS 15/16; nesting deeper than two; a sheet presented from a sheet.

## 6. Target 2: a TabView page pager outside a sheet

- **Native:** an inline `TabView` page pager of three vertical lists turns under a horizontal swipe on all six OSes (I1), and a vertical
  drag scrolls the list (I2).
- **Ours today:** I1 turns on 18.5, because SwiftUI shares the drag (D46), and never on 17.5, 26.5 or 27.0, because our recognized drag
  holds the pager's pan. I2 equals native everywhere.
- **(d), installed inline by the probe:** I1 and I2 equal native on all six OSes. The proxy's direction rule fails horizontal drags, so the
  pager's own pan takes them.

So the same mechanism closes the gap. In the library it needs a second scope rule, because the sheet detector does not fire inline: "a
vertical `ZTronScrollView` with an ancestor `UIScrollView` that pages horizontally" (`isPagingEnabled`, public), found by the same anchor's
superview walk at `didMoveToWindow`. Everything else outside sheets keeps today's path. On 18.x the rule swaps today's turning mechanism
(sharing) for UIKit's, with the same result, so the regression lanes must show I1 and the native-pager suites unchanged there.

Cost: +2–3 points (the scope rule and its shell test, I1 / I2 and the native-pager suites as contract rows). The user chose to build it after (d)
lands (D87, §12 Q4).

## 7. Coverage plan ("100 %", D60 §6's gates)

**C1 · code.** Every file under `Gesture/UIKit/` reaches 100 % regions, lines and functions, counted over the union of the unit run and the
coverage lanes (`scripts/coverage-uikit.sh`). `&&` / `||` right-hand sides must run on both outcomes. `scripts/check-uikit-scope.sh` moves
`UIScrollView` from its `FORBIDDEN` regex to its `SCOPED` one (allowed only under `Gesture/UIKit/`, behind the `#if canImport(UIKit)` guard)
and adds `UIScrollViewDelegate`, `UISheetPresentationController`, `UIPresentationController` and `UIViewController` to `SCOPED`. One
fixture line per token checks the gate itself.

**Pure core (unit, no UIKit).**
- the detector's decision over the protocol: sheet, adapted popover, full screen, inline, a parent chain through a navigation and a tab
  controller, no controller, no window;
- the path selection: yield, then the sheet, then today;
- geometry mirroring: zoomed size, insets, bounce flags, the one-touch rule;
- the idle-sync rule;
- the release hand-off decision (R1 or R2);
- the nested decision.

**Shell (a real `UIWindow`, D33's precedent).**
- the detector on real controller hierarchies built in the test: `.pageSheet`, `.formSheet`, `.overFullScreen`, a popover forced compact, a
  navigation child, a bare window;
- the pan's move to the root view and its restore on dismantle;
- the viewport filter, and the arbiter's decline;
- delegate methods XCUI never reaches.

**Behaviour (UI).**
- This suite becomes the contract: every case is compared with the native baseline from the same lane, on 17.5, 18.0, 18.5, 18.6, 26.5 and
  27.0.
- S1's rows are added: controls in a sheet, nesting, zoom, pinch, double tap, refresher, scaling header, edge back swipe, overlays, keyboard.
- A DEBUG counter `uikit.sheet.made` must read 0 outside sheets, on every existing suite's teardown.

**Regression.** Full unit and full demo UI on 17.5, 18.5 and 27.0, preferred and forced.

**C4 · not runnable here.** Reported as "user run", never as passed: iOS 15/16 (the M1 Mac lane), real fingers, two fingers.

## 8. Amendments (accepted with D87; S5 applies them on main, at the latest with S3's merge)

- **SPEC S2**, a new exception next to D31 and D60: "On every iOS version, inside a sheet only, a `ZTronScrollView` may use one invisible
  `UIScrollView` as its drag source. Its pan recognizer is attached to the view controller's root view, and its offset is applied as our
  render-time offset. It never renders, lays out or hosts content. A zero-size anchor detects the sheet through the responder chain and
  public presentation properties. The code lives in `Gesture/UIKit/`, under the 100 % coverage and scope gates. Still forbidden:
  `UIHostingController`, class-name checks, KVC on private keys, private API."
  S2's D31 bullet "Still forbidden everywhere: `UIScrollView`" gets "except the sheet drag source".
- **SPEC S12** ("Inside a bottom sheet"): the limitation text (D36) is replaced by "behaves like `ScrollView`". `ztronScrollYieldsToSheet`
  stays as a stronger override.
- **SPEC S14**: the gates above.
- **SPEC S16**: untouched. ScrollArbitration's API does not change.
- **CLAUDE.md**, the non-negotiable "No UIKit/AppKit, …" gains: "except D31's observer, D60's pan and the sheet drag source, in
  `Gesture/UIKit/` only".

## 9. Risks

- **App Store and private API: none.** Only public API is used: `UIScrollView`, `addGestureRecognizer`, `UIResponder.next`,
  `presentingViewController`, `presentationController`, `sheetPresentationController`, `UIViewRepresentable`. The hit route (S1) adds
  `UIWindowScene.windows`, `presentedViewController`, `isBeingDismissed`, `UIView.hitTest(_:with:)`, `convert(_:from:)` and
  `insertSubview(_:at:)`. The library makes no class-name checks; the probe uses class names in its readout only.
- **Per-OS fragility.**
  - That the sheet works with a scroll view whose pan sits on another view is public API behaviour, but undocumented. It held on every
    runtime measured.
  - If a future UIKit finds the scroll view by hit-testing instead, the proxy stops cooperating. The contract suite catches that on each new
    runtime, and the fallback is the representable route.
- **SwiftUI hosting changes** (a new root view type, gesture recognizers moved). The root view is found through the responder chain, not by
  type.
- **SwiftUI 17.x pager pages**: settled by the hit route (§5 items 3 and 10). Its own risks:
  - SwiftUI's `.global` is window space in a sheet, measured on 17.5, 18.5 and 27.0. A runtime that changes it moves the proxy off the
    viewport, so the contract suite's P and N rows check the reported frame against XCUI's;
  - UIKit tracking the first scroll view of a depth-first walk is inferred from P2 / P6 / P7, not documented. The hit host follows the
    native layout, so the inference only explains the rejected routes; the route itself rests on the measured rows;
  - hit-testing a hosting view during SwiftUI's update aborts on 27.0. All UIKit work runs one main-queue hop after the report;
  - cell reuse in pagers and lazy stacks can move the host under another page. The host is re-validated at each appearance and when it
    leaves the window;
  - attribution has no view chain (§5 item 1). A wrong attribution is made harmless by the per-touch mark, and the representable
    route stays the fallback on 18+;
  - `UIApplication.shared` is unavailable in app extensions (§5 item 1).
- **iOS 15/16 are unverified** (no runtime here). The ≤ 17 route is the one measured on 17.5. The risk is SwiftUI 15/16 hosting
  differences, and 17.x's pager effect may exist on 16 too.
- **Two sources of offset.** UIKit and us both write the offset. The rules are: UIKit while the proxy is tracking or dragging, us
  otherwise (R2, §5 item 5). Any other write is a bug, so the pure core pins these rules. S1's probe broke them twice (§5 item 6).
- **S1's routes rest on measured, undocumented UIKit rules.** The tree route (§5 item 7) relies on UIKit failing an inner scroll view's
  pan at its top edge and across its axis, and on the sheet treating a scroll view inside the tracked one as nested; the cancel rule
  (item 8) on UIKit asking `touchesShouldCancel(in:)` for touches outside the proxy. The contract suite's G and K rows check both on
  each runtime.
- **SwiftUI gestures claim touches.** A SwiftUI gesture on the viewport that begins at touch-down stops the proxy's pan (item 9), so the
  library adds none on this path.
- **Performance.** One anchor per view, plus a per-frame idle sync only while something moves.

## 10. Cost and build split (Max 5x points)

| Session | Owns | Est. |
|---|---|---|
| S1 spike (Opus) | §5's uncovered rows on 17.5, 18.5 and 27.0; R1 against R2; the occlusion route; the 17.x pager route (§5 item 10); native baselines for the new rows | 4–5 (done: SHEET-s5) |
| S2 core (Sonnet builder) | detector decision and attribution (§5 item 1), path selection, mirroring, the sync rules (item 6) and R2's release (item 5), the nested placement (item 7), the cancel and mark rules (items 8, 9), the refresher's ownership (item 11); unit suites | 2.5–3.5 |
| S3 shell + wiring (Sonnet builder, Opus review) | the hit route's reporter, scene walk, host placement and re-validation (item 3); the proxy, nested proxies inside the outer one, the `repr` mark, the refresh-control bridge, adapter switch, `PanCoordinator` / `ReleasePipeline` hooks, DEBUG counters, the header's room (§13); shell tests; §5's open rows: K2 (17.x, 18.x), K13 and K16 (27.0), nz G1 / G4 and zn G4 (item 7), the mark on ≤ 17 (item 9), the refresh trigger at large (item 11) | 4.5–6.5; re-planned at about 8–10 (§14.6) |
| S4 demo + UI matrix (Sonnet; lanes by test-runner) | the parity suite as a contract on 6 runtimes, S1's 47 rows and P6–P8 with native baselines per runtime, regression lanes, coverage and scope gates | 5–6 |
| S5 docs (clerk) | SPEC S2 / S12 / S14, CLAUDE.md, Orchestration (item 10, D36 text), parity rows, D60's S rows | 0.5–1 |

Total ≈ 16.5–22 points (S1 measured more open rows than SHEET-s4 counted: §3 (d) on S1's rows). Target 2 adds ≈ 2–3 (§6), after (d)
lands. D60's S scenario folds into (d) (D87), so D60's U3 and U4 shrink by about 2–3 points. Order: S1 → S2 → S3 → S4 → S5 (S5 can draft
in parallel). S2 reuses D60's decline from U2's core, which is already on main (34d1868).

## 11. Separate issue: D48 (18.x lays the sheet's content out at the large size first)

On 18.x SwiftUI lays the sheet's content out at the large size first, then at the detent's. So a view that was never touched opens a medium
sheet at offset 169 (DBG-s7; D46 §(b)). D48 (`claude/dreamy-gagarin-5b45a9`, not merged) treats a size change in the first viewport's run-loop
turn as the first layout. Here it blocked nothing: the non-native variants ran with `defaultScrollAnchor(.top, for: .sizeChanges)`.
- (d) neither fixes nor worsens it: the idle sync mirrors whatever offset S7 produces.
- Once D48 merges, the suite drops the anchor (`ZS_SP_ANCHOR=0`) and gains one 18.x row: a medium sheet opens at 0.

## 12. The user's answers (D87 and D89, 2026-11-08)

1. Accept (d) as the sheet design, with the SPEC S2 amendment (one invisible `UIScrollView` per view, in sheets only)? **Yes.**
2. On by default with an opt-out, or opt-in through D60's `ztronScrollUIKitPan(.inSheet)`? **On by default, with an opt-out.** The opt-out's
   shape is §4's first option, one switch for every UIKit drag path, unless S2 finds a reason against it.
3. Fold D60's S scenario (a pager in a sheet) into (d), and drop its S rows from D60's U3 and U4? **Yes.**
4. Target 2: build the `TabView`-pager extension (+2–3 points) with (d), later, or never? **After (d) lands.**
5. iOS 15/16: may (d) merge with those two runtimes unverified until the M1 Mac lane runs the suite? **Open**, asked at merge time.
6. If S1 finds no library-side route around SwiftUI 17.x's large-only pager sheet (§5 item 10)? **A Fable 5.1 agent at max effort then
   searches for a fix, UIKit, reflection and introspection included.** An app-side line or a 17.x fallback is not chosen yet. Not
   triggered: S1 found the hit route (§5 item 10).
7. Accept S1's recommendations as the basis for S2? They are the hit route on every OS with the representable route as the 18+ fallback
   (items 3, 10), R2 (item 5), the idle sync (item 6), the tree route (item 7), `touchesShouldCancel` true (item 8), the `repr` mark from
   18 (item 9) and the refresh control owning the pull (item 11). **"Accept them" (D89, SHEET-s5).** The open rows go to S3: K2 on
   17.x / 18.x, K13 / K16 on 27.0, nz G1 / G4, zn G4, the mark on ≤ 17, and the refresh trigger at large.

## 13. The scaling header's drag in a sheet (D94, HDRSHEET-s1, 2026-11-08)

**The user's call.** Without the proxy, our header stretched in H1 and H3 where native lets the sheet take the drag, and on 18.5 H3 and H4
shared the drag (D46). The user (2026-11-08): "Let's try to make it a viewmodifier: default header swallows the drag. Must be consistent
across all devices." So a scaling header is the one place where (d) does not copy `ScrollView` by default. A header has no native
counterpart, and its pull is the feature.

**The user's amendment** (2026-11-08, after the first build kept every push in the content): "I would say if the header is collapsed
then pushing up expands sheet". So a push up that starts with the header collapsed expands a sheet that can still expand, as a
`ScrollView` at its top does. A push up with the header still open collapses it, and a pull never moves the sheet.

**API.** `View.ztronScrollHeaderSwallowsSheetDrag(_ swallows: Bool = true)` is environment-backed and propagating. The default is `true`.
- `true`: a drag that starts on the content of a view with a scaling header never moves, expands or dismisses the sheet. A pull past the
  top grows the header (`.stretch`) or opens the gap (`.preserve`) as outside a sheet. A push up at a smaller detent collapses the header
  first. A push up that starts with the header collapsed expands the sheet, as `ScrollView` does from its top (the push gate, below).
  Never a pull: the sheet never moves down or dismisses. The grabber and the sheet's own areas still move the sheet.
- `false`: the sheet takes the drag as with SwiftUI's `ScrollView`, which is (d)'s native behaviour.
- It is ignored by a view without a header, by one whose vertical axis does not bounce, and by one with a refresher, whose control
  owns the pull (§5 item 11) and already keeps it from the sheet.
- `ztronScrollYieldsToSheet(true)` wins over it.

**Why on (d) only.** Being the same on every OS needs (d). On today's path, 17.x and 26+ already keep the drag in the content (D36),
but 18.x shares it with the sheet (D46). The pure-SwiftUI fix for 18.x, an exclusive pan, costs `TabView` pagers and was refused (D74).
With (d) on by default in sheets (D87), the shipping configuration is consistent. A view that opts out of (d) (`ztronScrollUIKitPan`
without `.inSheet`) keeps D36 / D46 as documented.

**Mechanism: the header's room** (`SheetHeaderRoom` in `Gesture/UIKit/SheetProxyCore.swift`).
- `SheetMirrorInput.headerRoom` grows the proxy's top inset by `SheetHeaderRoom.length` (10 000 pt). The sheet only takes a drag from
  a scroll view that is at its top edge. The proxy now never is: the finger cannot travel 10 000 pt. This is the rule (d) already
  measured as native in H4 (content not at the top: the content scrolls), on every OS.
- Past our top edge (`boundsY.min`) the proxy moves 1:1 with the finger. `SheetHeaderRoom.ours(fromProxy:)` shows what our own pan
  shows there: the rubber band of the travel past the edge (`PanSession.offset`, viewport length, c = 0.55). So the stretch in a
  sheet equals the stretch outside one.
- `SheetHeaderRoom.proxy(fromOurs:)`, the band's inverse, goes back. `SheetProxySync.write(…, room:)` writes our offset in the proxy's
  terms, so an R2 spring-back, a programmatic scroll and a catch leave the proxy where the finger would have.
  `SheetProxySync.ourOffset(fromProxy:room:)` maps an accepted `didScroll`.
- The room needs R2 (§5 item 5). Under R1 UIKit would decelerate inside the room and never spring back. R2 is (d)'s release (D89).
  The release's origin and bounds are ours: the banded offset and `boundsY.min`.

**Mechanism: the push gate** (the user's amendment).
- `SheetHeaderRoom.collapsed` is our offset from which the header is collapsed: `edge` plus `collapseDistance`, the header's resting
  minus its minimum height. A header that cannot collapse counts as collapsed at the edge, so a push from rest expands the sheet,
  as native.
- `opensPushGate(proxyY:translation:sheetCanExpand:)` is true for a pan that meets all three conditions:
  - it begins upward (a negative translation, mostly vertical);
  - our offset is at or past `collapsed`, with half a point of tolerance;
  - the sheet is not at its largest detent.
- The shell asks in the proxy pan's `gestureRecognizerShouldBegin`. The direction is known there, and the pan's `.began`, where UIKit's
  sheet decides, has not fired yet. On yes it sets the proxy's top inset to `pushGateTopInset(proxyY:)`, which is `-proxyY`. That puts
  the proxy at its top edge exactly where it stands. The sheet then expands as for a `ScrollView` at its top, and UIKit holds the proxy
  (and so our offset) still while the sheet moves.
- `SheetProxySync.write` writes nothing while UIKit owns the offset, so the gate stays open for the whole pan. The first idle write
  brings the room back, and the offset, which is past our edge, does not move.

**For S3.**
- Read `\.ztronHeaderSwallowsSheetDrag` with the other latched values.
- Set `SheetMirrorInput.headerRoom` from `SheetHeaderRoom.applies(hasHeader:swallows:scrollsVertically:bouncesY:hasRefresher:)`.
- Build `SheetHeaderRoom(edge: boundsY.min, viewport: viewport.height, collapseDistance: restingHeight - minHeight,
  coefficient: PanSession.rubberBandCoefficient)`, with the heights from `ZTronScrollState.headerGeometry`. Pass it to
  `ourOffset(fromProxy:room:)` and `write(…, room:)`.
- Give `SheetRelease.request` our banded origin.
- In the proxy pan's `gestureRecognizerShouldBegin`, once the touch gate allows the pan, check
  `room.opensPushGate(proxyY: proxy.contentOffset.y, translation: pan.translation(in: proxy), sheetCanExpand: !atLargest)`. The
  detector supplies `atLargest`: the selected detent is the largest, or the sheet has a single detent. On yes, set
  `proxy.contentInset.top = SheetHeaderRoom.pushGateTopInset(proxyY:)`. Nothing else: `write` restores the room at rest.

The demo proxy (`SheetProxyProbe.room` and `gatePush`) does all of this today; it forces R2 when the room is on.

**SPEC text for S5** (S12, "Inside a bottom sheet", after D87's paragraph): "A view with a scaling header keeps a drag that starts on its
content by default: the header stretches or collapses, and the sheet does not move or dismiss. Once the header is collapsed, a push
up expands the sheet as `ScrollView` does from its top (`ztronScrollHeaderSwallowsSheetDrag(_:)`, default `true`; `false` hands every
drag to the sheet as `ScrollView` does)." In S10, one line pointing to it.

**Measured.** The demo proxy, `SheetRowsUITests` H1–H7 and strict W1–W5, on 17.5, 18.5 and 27.0: see `docs/progress/HDRSHEET-s1.md`.

**Open.**
- Not measured under the gate:
  - A push long enough to expand the sheet and then scroll, in one drag. UIKit hands the rest of the drag to the scroll view at large
    (Y1), and from the gate's edge the content should follow.
  - A push that opens the gate and then reverses. The sheet follows the finger down, as native, possibly below its starting detent.
  - `prefersScrollingExpandsWhenScrolledToEdge == false`: the gate opens, the sheet stays, and the proxy scrolls from the gate's edge.
- A header with a refresher: the control's pull (§5 item 11), unmeasured with a header.
- 18.0, 18.6, 26.x, and 15/16 (M1 lane) are not run.

## 14. S3 build plan (D87's shell and wiring; UIKITPAN-s5, 2026-12-14)

Planned at fbddb5d (this branch with HDRSHEET-s1 merged in). Four read-only agents surveyed the code and the design, and two more
checked the draft against both (a correctness lens and a completeness lens). Their corrections are folded in below. Nothing is built yet.

**Facts checked in the sources.**
- `.sheetProxy` is unreachable today. `PanGestureAdapter` (`PanGestureAdapter.swift:71-75`) sets `yields`, `scenarios`, `osMajor` and
  the native-page fields, but never `pathInput.sheet.attribution`, `sceneSource` or `prefersRepresentableRoute`. The selector therefore
  returns `.today` in every sheet (D95). `PanCoordinator` reads only `dragPath.usesUIKitPan`, which is false for `.sheetProxy`.
- `ZTronUIKitPan.standard` = `[.inSheet]`, so the path is on by default as soon as attribution is filled (D87 §12 Q2).
- No library code calls `SheetProxyCore`, `SheetRefreshBridge` or `SheetHeaderRoom` yet; only the tests and the demo's probe do.
  `\.ztronHeaderSwallowsSheetDrag` is written (`ScrollEnvironment.swift:255`) and read nowhere.
- `SheetSceneWalk` (the scene walk's UIKit side, D102 / D103) and route A's leaf and hop (`ControlClaim.swift:288-430`) are live and
  reusable. Host placement (hit-test the root view at the viewport's centre, then walk up to the deepest view that holds the viewport) is not
  built. `ControlClaimRoute.tip(above:)` starts from a touch's hit view instead.
- `FrameClockDriver` ticks only while our own motion runs (`paused: !state.isClockRunning`). It cannot sample during a proxy drag.
- `PanSession.rubberBandCoefficient` is 0.55, the same as `SheetHeaderRoom`'s. `PanCoordinator.tracker` and `releaseSettings()` are
  private, so the proxy entries go inside the class.
- This Mac (2026-12-14) runs Xcode 27.0 with the iOS 17.5, 18.0–18.6, 26.0–26.5 and 27.0 runtimes. iOS 15 and 16 run only on the
  M1 Mac lane. The 26.4.1 / 18.2 setup that `CLAUDE.md` and `MACHINE-SETUP-2026-12-07.md` describe is the other Mac's.

### 14.1 Rules for every step
- All UIKit code goes in `Gesture/UIKit/`, inside `#if canImport(UIKit) && os(iOS)`. Entries outside that folder take only value types
  (`PanCoordinator`'s proxy entries take `CGPoint` and `ReleaseRequest`, never a UIKit type). No private API, no reflection, no
  `CADisplayLink`.
- **One internal switch.** `SheetProxyGate.isLive` (internal and static) is off until step 11's contract rows pass on 17.5, 18.5 and
  27.0. On ≤ 17 it stays off until M3 settles the mark. While it is off, the selector keeps returning `.today`, so every commit before the
  flip leaves the shipped behaviour as it is. A DEBUG launch argument, `-ZTronSheetProxy on`, turns it on for lanes.
- Outside sheets nothing is created. The reporter is route A's leaf, extended, not a second leaf. One scene walk per appearance serves
  both the control claim and the proxy. Attribution flips publish only through `ZTronDragPathState`, so only the adapter body re-runs.
  `uikit.sheet.made` must read 0 at the teardown of every existing UI suite outside sheets (§7).
- Per-frame cost is at most native (user, 2026-11-07). During a drag, `SheetMoveWatch` samples come from the proxy pan's target action
  and `scrollViewDidScroll`, plus one sample at `willEndDragging`. Idle sync runs from the state's offset, size, inset and zoom writes,
  through a probe hook, and from the motion clock while our motion runs. It never forces a clock on.
- Every UIKit action is one main-queue hop out of SwiftUI's update (`RunLoop.main.perform(inModes: [.common])`). A hosting-view hit
  test inside the update aborts on 27.0.
- **Coverage stays at 100 %** of lines, regions and functions per file (`scripts/coverage-uikit.sh`). OS splits are decided by a
  parameter or a `ZTronCapability`, never by a raw `#available` that only the M1 Mac could reach:
  - `supportsPerAxisBounce` is passed into `apply`;
  - the iOS 15 frame reporter is chosen by `ZTronCapability.geometryChange`, so `-ZTronForceAllFallbacks` reaches it.

  Each new suite goes into the script's `suites` list. Paths that only a real sheet reaches go into a UI suite in its `--run` set.
- **Names.** Reuse the core: `SheetHeaderRoom.applies(…)` and its initialiser, and the `SheetProxyRoute` enum. The new files are
  `SheetProxyView.swift`, `SheetProxyPlacement.swift`, `SheetTouchMark.swift`, `SheetRefreshHost.swift` and `SheetNestLink.swift`.
  Avoid the demo's names (`SheetProxyScrollView`, `SheetProxyProbe`, the demo-local `SheetRefreshBridge` class).

### 14.2 Steps (each step is edit → build → unit test → commit)
0. **Amendments and the extension check.**
   - Apply §8 on this branch, reworded for the mechanisms the user accepted with D89:
     - S2: in a sheet only, an invisible `UIScrollView` per view as the drag source, placed by the hit route (no UIKit view inside
       SwiftUI's content); its pan on the presented root view or on the deepest hit view; a clear `UIRefreshControl` while a top
       refresher exists; from 18 a mark recognizer through `UIGestureRecognizerRepresentable`; nested proxies inside the outer proxy.
       D31's bullet "Still forbidden: `UIScrollView`" becomes "except the sheet drag source".
     - S12 keeps D36's text until the flip, then reads "behaves like `ScrollView`".
     - S14 gets the gates.
     - `CLAUDE.md`'s non-negotiable names the sheet drag source.
     - The user reviews the wording.
   - M0: build the library with `APPLICATION_EXTENSION_API_ONLY=YES`. `UIApplication.shared` at `SheetSceneWalk.swift:41` is already on
     this branch (D102). If the build breaks, D91's rule applies: the notification and registry source everywhere.
   - **Done 2026-12-14.**
     - S2's text is applied (SPEC S2 "the sheet drag source", D31's and D60's "Still forbidden" lines, S14's scope-gate line).
       `CLAUDE.md` names D101's claim and D87's drag source.
     - M0: with `APPLICATION_EXTENSION_API_ONLY=YES` set on the package, the build fails at `SheetSceneWalk.swift:41` ("'shared' is
       unavailable in application extensions"). Xcode does not set that flag on a Swift package that an extension links: Xcode 13
       beta 3 did, and the change was reverted. So an app extension that adds this package builds.
     - D91's switch to the notification source is therefore not taken. The setting only matters to a project that compiles the
       sources into its own extension-safe framework. That is a user call: the open note in Orchestration item 98.
1. **Seams and gates.**
   - Add `SheetProxyGate.isLive`.
   - Latch `\.ztronHeaderSwallowsSheetDrag` in `ZTronDragPathState`, beside the control-drag latch (first body wins).
   - Add the published attribution box (it publishes on a flip only).
   - Add `UIRefreshControl`, `UIEdgeInsets` and `UIEvent` to `check-uikit-scope.sh` (`SCOPED`, lines 19-24), with fixtures.
   - Tests: the latch; a flip publishes once; the content body is not evaluated across a flip; axis cases (horizontal-only,
     vertical-only and non-scrolling views all select `.sheetProxy` while live).
2. **The proxy view and its delegate** (`SheetProxyView.swift`), driven directly in unit tests as `UIKitPanShellTests` are.
   - `UIScrollView` subclass, with these constants:
     - `.never` inset adjustment, no `scrollsToTop`, no indicators;
     - clear, hidden from accessibility, `canCancelContentTouches`;
     - no subviews except nested proxies, and `hitTest` returns nil.
   - `touchesShouldCancel` answers `SheetTouchGate.touchesShouldCancel` (a constant).
   - The pan's `shouldBegin` runs in this order: the gate (`receive` / `shouldBegin(source:)`), then re-attribution, then the push gate.
   - `apply(_ geometry:, supportsPerAxisBounce:)`.
   - The delegate maps calls to the core:
     - `didScroll` → `SheetProxySync.acceptsDidScroll`;
     - `willEndDragging` sets `targetContentOffset` from `SheetRelease` (R2: stop UIKit's deceleration);
     - `didEndDragging`.
   - `maximumNumberOfTouches` = `SheetProxyGeometry.maximumTouches`, set on the pan wherever the pan lives.
   - Teardown: dismantle or deinit removes the pan from the root view and the proxy from its host. A test checks that nothing is left.
3. **Idle sync, header room, push gate.**
   - `sync` builds `SheetMirrorInput` from `PanCoordinator.peekEnvironment()` bounds (Z3: never content size × zoom), then calls
     `SheetProxyMirror.geometry`, `SheetProxySync.write(…, room:)` and `ourOffset(fromProxy:room:)`.
   - `isAnimatingRefreshInset` is owned by the shell.
   - The room comes from `SheetHeaderRoom.applies` plus `SheetHeaderRoom(edge:viewport:collapseDistance:coefficient:)`, with
     `ZTronScrollState.headerGeometry`.
   - Push gate: `opensPushGate` with `sheetCanExpand`, read by a new guarded `SheetPresentationNode` requirement in
     `SheetSceneWalk.swift`. It is the selected detent against the largest, with one detent counting as the largest, and it also reads
     `prefersScrollingExpandsWhenScrolledToEdge`.
   - Tests:
     - no write while tracking, dragging, decelerating or refreshing;
     - our own write's `didScroll` is rejected;
     - the push gate sets only `contentInset.top`, and the next idle write restores the room;
     - zoom 2× gives a bounds-based `contentSize` and one touch.
4. **`PanCoordinator`'s proxy entries**: `proxyBegin`, `proxyDidScroll`, `proxyWillEnd`, `proxyCancel`. These are internal and take value
   types only.
   - They keep the normal path's rules:
     - the `yieldsToSheet` guard;
     - `beginTracking`;
     - the touch-down stamps (`sequenceUsesUIKitPan`, the clock);
     - `peekEnvironment()`;
     - the pinch-owned pan, zoom bounce, pickers (`pickerAbsorbsUIKitPan`), `controlClaimed`, `cancelForSheetYield`;
     - the arbiter's decline (U2's core).
   - Catch: one owner on this path, `SheetProxySync.catches`, then `state.interrupt()`. `lastInterruptedVelocity` becomes
     `caughtVelocity`, once.
   - Release: `SheetRelease.request` with `sheetMoved` (zero fling velocity, A2 / C4), the pan's velocity as the spring-back seed, and
     the banded origin when the room is on (it forces R2). Then `state.endDrag(request, tracker: empty, …)`.
   - Tests:
     - the delegate order matches the SwiftUI path's (didScroll, willEndDragging, didEndDragging, willBeginDecelerating);
     - a sheet that moved gives no fling;
     - the seed equals the pan's velocity;
     - a catch is counted once;
     - a pinch-owned pan and a zoom bounce start no release.
5. **Placement** (`SheetProxyPlacement.swift`, extending route A's leaf and check).
   - After the walk returns `.sheet`:
     - hit-test `node.viewIfLoaded` at the centre;
     - walk up to the deepest view whose bounds hold the viewport;
     - insert the proxy there at index 0, with interaction off;
     - move the pan to the root view with the viewport filter (`receive`).
   - Re-validate:
     - at each appearance (pager and lazy cells are reused);
     - on leaving the window;
     - at touch-down (`SheetDetector.needsRebuild`).
   - Drop on `.dismissing`, `.outside` and `.unresolved`.
   - `sceneSource` is `.unavailable` when `candidateScenes` returns nil.
   - Extensions keep D102 / D103's rules: the anchor outside 17.x, E3 (`ztronScrollWindowRoot()`) as the opt-in. If the policy has to
     widen, that is a new decision for the user, and the public doc and `ControlClaimCore.route`'s comment change in the same commit.
   - Tests: `SheetProxyPlacementTests` with fake scenes (`.claimHooks`). They cover the deepest host, a stale host dropped, the hop out
     of the update, and nothing built outside a sheet.
   - UI after this step: placement counters only. The drag rows need step 6.
6. **The adapter switch** (`PanGestureAdapter`, `GestureAttach`), behind `isLive`.
   - **The hit route on every OS (D89, user decision, 2026-12-14).** Route A's leaf exists today only where
     `ControlClaimRoutePolicy.route == .sheetCheck` (17.x). While `isLive` and the view opted into `.inSheet`, the proxy builds the
     leaf and the scene walk on every OS (18+ and 15-16 too): one `SheetProxyBinding` per view owns the view's `ControlClaimRoute`, and
     on 17.x with the claim built the claim's host shares that route, so one walk per appearance serves both. The claim's own route
     policy (anchor outside 17.x) and `ZTronWindowRootPolicy` do not change, and D102 / D103's extension rules hold (an extension
     without scenes gets `sceneSource == .unavailable`: no proxy, unless E3's opt-in). This widens nothing: it adds a second consumer
     of the same leaf. Below `geometryChange` (iOS 15, `-ZTronForceAllFallbacks`) the leaf reports through a preference.
   - Fill `attribution`, `sceneSource` and `prefersRepresentableRoute`. The last comes from a DEBUG argument, as `ControlClaim.swift:462-480`
     does.
   - A new `proxy` flag: on 18+ `on = !yields && !uikitPan && !proxy`.
   - On ≤ 17 the mask arm gains `proxy`. It reads only `yields` today; `uikitPan` exists only in the 18+ arm.
   - Whether the observer stays on the path (catch and pinch centroid) is measured first. The `.gesture` and `.high` arms fuse
     `observer.simultaneously(with: pan)`, so keeping the observer needs those arms split. If it starves the sheet, the centroid comes
     from the proxy's touches.
   - Pinch and double tap stay. `ArbitrationRegistration` stays.
   - Tests: yield beats proxy; opting out of `.inSheet` gives today's path; a flip re-runs only the adapter; `SheetYieldTests` stay green.
   - UI (with `-ZTronSheetProxy on`): S1's P1–P8, A–C and K rows on 17.5, 18.5 and 27.0, then the full UI suite, preferred and forced,
     because `GestureAttach` changed (D86's family).
7. **The mark** (`SheetTouchMark.swift`, from 18).
   - A `UIGestureRecognizerRepresentable` on the viewport. It marks the touch-down time and fails at once.
   - It does not cancel or delay touches, and it is simultaneous with everything.
   - The proxy pan refuses a touch without a mark (0.1 ms tolerance).
   - UI: O1–O6, A1, B1, C1, C4 on 18.5 and 27.0.
8. **The refresh bridge** (`SheetRefreshHost.swift`).
   - It adds a clear `UIRefreshControl` when `SheetRefreshBridge.needsRefreshControl`.
   - Order on a pull: `valueChanged` → `willEndDragging` → lift → `RefreshCoordinator.begin(.top, runAction: true)`. `begin` defers
     while tracking and runs at the release.
   - Our refresh state's changes reach `ourRefreshChanged` through the refresher's state hook.
   - The hold is mirrored and never written back.
   - Tests: a real control on a real proxy.
   - UI: R rows on 18.5 and 27.0, plus 17.5 at large.
9. **Nesting** (`SheetNestLink.swift`).
   - The enclosing proxy shell travels by environment, the model being `ztronPickerProbeHub`.
   - `SheetNestPlacement.decide` makes the inner proxy a subview of the outer, in the outer's content coordinates. Its frame is written only
     while the outer is idle. No failure link.
   - Depth beyond two gets a unit test only.
   - UI: G1–G8 for nn, zz, nz and zn on 17.5, 18.5 and 27.0.
10. **Counters and arguments**:
    - the DEBUG counters `uikit.sheet.made`, `.route.wait`, `.route.sheet`, `.attrib.flip`, `.sync.write` and `.release`;
    - `-ZTronSheetProxyRoute representable`, which compares the 18+ fallback route;
    - the demo rows run on the library path, and the demo's probe stays for record rows only.
11. **The flip.**
    - A real-sheet smoke suite, `SheetProxyUITests`, in the coverage `--run` set. It covers:
      - attribution, placement, the drop on dismiss and pager-page reuse;
      - the push gate and the header room (W1–W5 as contracts);
      - the refresh smoke, zz nesting, Q1–Q4 (the edge back swipe), K, Z1–Z6 with pinch and double tap, the keyboard row, and a
        horizontal pager at each detent.
    - The 50-carousel lazy-list measure: render counters and frame times, today's path against the proxy, with a +0 % budget.
    - Then `isLive` turns on (≥ 18 at once, ≤ 17 after M3), S12's text changes, and the full unit and UI suites run, preferred and
      forced, on 17.5, 18.5 and 27.0, plus 26.5 for the 26+ rows.
    - S4 then owns the six-runtime contract matrix and retires D60's S rows (`UIKIT-pan.md`, U4's `SheetPagerUITests`).

### 14.3 Open rows (measured during the steps; each feeds one decision)
| ID | Row | Experiment | Native oracle | Feeds |
|---|---|---|---|---|
| M1 | K2 (17.5, 18.5): a vertical drag on a Slider thumb | `delaysContentTouches` on and off, with `touchesShouldCancel` true | Scrolls 190 pt | Step 2's setting. An API option only if no setting is native |
| M2 | K13 (27.0): a drag that starts on a SwiftUI `Button` | The hosting view's recognizers required to fail by the proxy pan, against D86's rows | 250 pt (18.5: 128) | Install the ordering only if no D86 row is lost |
| M3 | The mark on ≤ 17 | A window-level mark recognizer on the sheet's window, outside page content (the D102 / D103 precedent: 17.5 P2 native 16 / 16) | O1 / O4 do not scroll | `isLive` on ≤ 17 |
| M4 | K16 (27.0): keyboard up, drag down at the top | The proxy with keyboard-aware insets | Nothing moves | A shell fix |
| M5 | nz G1 / G4 | The inner's pan on the deepest hit view that holds the viewport, against the root view | SHEET-s5 data | Step 9's placement |
| M6 | zn G4 | SwiftUI's inner scroll view, tree route, no link | Native zn | A fix, or a contested row (an API option) |
| M7 | Refresh trigger at large (18.5, 27.0) | The proxy 34 pt shorter than SwiftUI's scroll view: a size delta needs a core change (`SheetProxyMirror.geometry` sets size = viewport) | No trigger | A core change with tests, or a recorded difference |
| M8 | Per-axis bounce on 15.0–17.3 | M1 Mac lane only | Native per axis | `supportsPerAxisBounce`'s fallback |
| M9 | D94's open items | A push that expands and then scrolls; a push and reverse; `prefersScrollingExpandsWhenScrolledToEdge == false`; a header with a refresher | Native rows | Push gate and room edge cases |
| M10 | A sheet presented from a sheet | Attribution with and without the mark (D91: top-down is unconfirmed on ≤ 17) | Native | The walk's rule |
| M9b | The detent order SwiftUI passes for `[.medium, .height(700)]` | Read `UISheetPresentationController.detents` in the sheet's presentation, for `[.medium, .height(700)]` and the reverse order, on each lane | The SDK header: smallest to largest | `SheetExpansion.canExpand` ranks by array index alone; a SwiftUI order that is not by height needs a rank from the presented heights |

18.0 and 18.6 rows run on this Mac (their runtimes are installed). iOS 15/16 rows need the M1 Mac lane. §12 Q5 (merge with 15/16
unverified) is asked at merge time.

### 14.3a Step 6 review fixes (2026-12-15)
- **When the proxy follows.** Never per tick of our own motion (deceleration or animation without a finger): the offset is written in the
  stamp's first-touch hook (`beforeFirstTouch`, before UIKit's pan reads it, so a catch still finds the proxy where the content is) and,
  with the geometry, when the motion ends. A batch that is not our own motion, UIKit ending its drag or its deceleration, an ignored or
  cancelled proxy sequence, and a change of an input no batch carries (scroll enabled, SwiftUI's own enable, bounce, axes, directional
  lock, zoom range) each sync once; the input changes are diff-only and coalesced into one run-loop hop. The last `SheetMirrorInput` is
  cached: an idle sync with an unchanged input compares only the offset (DEBUG counters `uikit.sheet.sync`, `uikit.sheet.sync.geometry`).
- **Control claims.** A claim (Slider, Button) sets `isClaimedByControl` on the proxy for the sequence: `shouldBegin` declines the proxy's
  pan, a pan already begun is cancelled by toggling it, so the sheet cannot follow the control's drag. `.cancelled` under the proxy path
  ends the proxy's sequence.
- **17.x `.outside`.** On 17.x an early `.outside` verdict (the walk before the view is in a sheet's hierarchy) is final for that view: the
  view settles (`settledOutside`) and the proxy is not built for it. The settle itself and the end of the hop-driven re-checks came with
  step 6's adapter switch (d59a0e9). New in this step (b7d8840): the leaf's frame reports are ignored while the view is settled (the report
  stores the frame and nothing else, `ControlClaimRoute.note`), and `disappear()` clears the settle as `appear` does, so the next
  appearance walks again. With the gate on, a view outside every sheet pays one walk per appearance and nothing after; that is the gate-on
  cost outside sheets.
- **Tests.** The gate is opened per task (`SheetProxyGate.testOverride`, `.sheetGate`), never globally, so suites running in parallel do
  not see it. The UI target forwards `ZS_EXTRA_ARGS` at every launch (`launchWithExtraArguments`), so the whole UI suite can run with
  `-ZTronSheetProxy on`. This step changed no UI oracle; the oracle changes of the fix round that followed (61d106e, 1428850, 113806d)
  assert the native measurements and are listed in §14.3b.

### 14.3b Step 6 regressions, gate on (2026-12-15)
Native oracle = SwiftUI's own `ScrollView` in the same sheet, measured on 27.0 and 17.5 (and 18.5 for the S1 rows).
- **A disabled view in a medium sheet** (`ScrollDisabledUITests`). Native: the sheet takes both drags (a disabled UIScrollView claims
  nothing): the scroller's frame goes 366 -> 724 -> 366 pt (27.0), 365 -> 695 -> 365 (17.5), its offset stays 0. Gate off, ours never moved
  the sheet (SwiftUI shares nothing with a simultaneous drag on 17.5 / 27.0); gate on it does, to the same heights. The offset at the end is
  0, not the old rule's 171: D17's centre intent is sticky and the reset button writes the offset it already has, so the rule applies to the
  viewport the view started at (381 -> 724 -> 381 gives 0, and a UIScrollView keeps its offset too). The row asserts the native heights and
  the sticky centre rule against the start; no code change.
- **Y2c, Y3, S1** (`SheetUITests`). Native, large at the top edge, drag down 250: the sheet goes to medium (top 62 -> 415 on 27.0, 69 -> 399 on
  17.5, 72 -> 410 on 18.5), the content stays (SheetParity A3 / D1b native). Gate on, ours does the same, so the rows' old oracles ("a content
  drag never moves the sheet", "the delegate saw the pull release", "ours = a plain simultaneous drag") are gate-off facts. Gate on they assert
  the native sheet result (detent, top), `pull == 0` (the sheet took the drag; there is nothing for the recipe to release) and `moved[ours] ==
  moved[native]`. Gate-off assertions are unchanged (`XCUIApplication.sheetProxyGateOn`).
- **Stale proxy after a control's action** (code, 17.5 SheetUITests M3). A tap on a content control whose action writes our offset ends
  while UIKit still reports the proxy tracking, so the sync was skipped and nothing repeated it: the proxy stayed at the top, the next drag
  took the sheet (top 69 -> 209) and rewrote our offset from the proxy (660 -> 0). A skipped sync is now remembered and repeated at the touch's
  end (one run-loop hop) and at the next touch-down (`touchWillStart`). M3 gate on = native: top 69, offset 520.
- **S3 step 6 fix round (2026-12-15).** (1) The content offset when a sheet drag resizes the viewport: fixed, no longer open. The proxy's drag
  sets `ZTronScrollState.sheetKeepsOffset` (begin of the drag; cleared by a release that left the sheet, the next touch and a width change,
  so a rotation keeps S7's centre), which makes the resize keep the top (`effectiveSizeChangesAnchor`, a developer anchor still wins). A3 / Y2c
  now assert native's `offMin` / `offMax`; the disabled view in a medium sheet asserts native's offset. (2) `yieldToControl` ends the proxy
  sequence before `onControlClaim(true)` toggles the proxy pan (a synchronous cancel on 18 and earlier found a live sequence and released it).
  (3) `touchEnded` reads `syncSkipped` after `proxyCancel()`. (4) The gate-off branch of the disabled-view row is the original per-step
  rule again. (5) Y3c: a sheet with one detent and no dismiss: gate off the content pulls (`pull == 1`); gate on the sheet takes the drag
  with resistance as SwiftUI's own ScrollView does (`pull == 0`, travel = native's): the recipe's pull path is gate-off only, by native parity.
- **FIXED 2026-12-16 (§14.3e): the D46 (b) presentation transient, 18.x, gate on and off alike (owner was: the D46 (b) step / `testSheetMediumStartsAtTheTop`).**
  A view presented in a medium sheet on 18.x starts at offset 165-169 (the sheet lays out large first, S7 keeps the centre across that
  change); SwiftUI's own `ScrollView` starts at 0. Same numbers gate off and on, so step 6 did not cause it, and the proxy does not fix it.
  The gate-on disabled-view row (`testSheetMediumDisabledViewFollowsTheViewportNotTheFinger`) launches the top-anchored view on 18.x so that
  it asks only about the drag's resize; that hides the transient in that row and nothing else. It is NOT closed: the 18.x gate-on 15-16 gap
  stays open (also behind `SheetUITests` Y1a, Y4 C1, Y5 on 18.5, gate off and on). 18.x gate-on parity is not done.
  Correction (2026-12-15, `docs/progress/ITEM99-diagnosis.md`): Y1b and Y4 C2 are not the transient. Gate off they are 18.x's shared drag (D46);
  gate on the proxy is not placed on 18.x when the sheet opens at medium (the first check reads `.outside` while the sheet refuses hit tests).

- **D115: a resize a sheet drag causes keeps our offset (sheets with the proxy only; user rule 2026-12-15, "every regression a step causes is
  fixed in this round"; 3d0d315).** Native measurement: a `UIScrollView` whose sheet is dragged between detents keeps its `contentOffset`
  (the top edge stays) while its bounds grow or shrink, so the content moves with the sheet; S7's centre rule would instead lose half of the
  height change at the top (A3 and Y2c differed from native's `offMin` / `offMax`, and the disabled view in a medium sheet from native's offset). Rule:
  `ZTronScrollState.sheetKeepsOffset` is set at the proxy's `willBeginDragging`, and while it is set the size-change anchor is `.top`
  (`effectiveSizeChangesAnchor`; a developer's `defaultScrollAnchor(_:for: .sizeChanges)` still wins). It is cleared at the next touch
  (`touchWillStart`), at a release where the sheet did not move (`willEnd`, the move watch; a control claim's sequence is cleared at its first touch,
  the stamp's hook runs before the claim's 4 pt), and by a change of the viewport's width, so a rotation or a Split View resize keeps the visible centre (S7). Scope: only a view whose proxy is
  placed (gate on, `.inSheet`, in a sheet); every other view, sheet or not, keeps S7 unchanged. SPEC S7 carries the exception.

### 14.3c Step 7: the mark (2026-12-15)
- Built: `SheetTouchMark.swift` (`SheetTouchMarkRecognizer`, `SheetTouchMarkGesture`, iOS 18). The recognizer reports the earliest touch-down
  timestamp of a sequence's first event to `SheetProxyBinding.mark`, which hands it to the proxy's gate, and sets `state = .failed` at once; it
  cancels and delays nothing and has no delegate. The gate is the existing `SheetTouchGate` (0.1 ms, strict): the pan begins only for a
  touch whose mark equals the stamp's. A new capability, `ZTronCapability.sheetTouchMark` (iOS 18; forced off by `-ZTronForceAllFallbacks`),
  and `SheetMarkSource.current` decide both ends from one value: the placement sets the proxy's `markSource` with it, and the adapter's
  `SheetTouchMarkAttach` attaches the recognizer with it, so a pan that asks for a mark always has a recognizer that gives one. On <= 17 (or
  forced) `markSource` is `.none` and nothing is attached: the gate behaves as at b0e8a51 (open row M3).
- Attach: constant per view (S4: the content's structure never flips). One recognizer per view that holds a proxy route (gate on,
  `.inSheet`, the hit route); `isEnabled` follows `path.usesSheetProxy`, so outside a sheet, yielding, or gate off, no touch is ever marked
  (`uikit.sheet.mark` reads 0; `uikit.sheet.mark.made` counts the recognizers; gate off or no `.inSheet` creates none). A view with
  `.inSheet` and the gate on but outside a sheet still holds one disabled recognizer, as it holds the route's leaf. No per-frame work: one
  callback per touch sequence. The touch's location is not carried: the gate needs the time only (the stamp filters the frame).
- SwiftUI vends a representable's recognizer only inside a real scene, so `makeUIGestureRecognizer` / `updateUIGestureRecognizer` are covered
  by the sheet UI rows (`SheetRowsUITests` O1, O5 with `-ZTronSheetProxy on`, in `scripts/coverage-uikit.sh`'s `--run` set); the unit suite
  (`SheetTouchMarkTests`) covers the rule, the recognizer's callback, the capability arms and the nothing-created rows.
- Measured, 27.0, gate on, ours against native in the same sheet: O1-O6 equal (O1 and O4 leave the view alone; O5 and O6 scroll or dismiss as
  native does). A1, B1, C1, C4 unchanged.

### 14.3c-fix Step 7 fix round (2026-12-16)
- **The mark source is latched.** `SheetProxyBinding.markSource` reads `SheetMarkSource.current` once, when the view's binding is made; the
  placement's pan asks for it (`SheetProxyPlacement.markSource`) and the adapter attaches the recognizer by it, so toggling the capability later
  (DEBUG `forceFallback`, tests) cannot leave a pan that asks for a mark with no recognizer, nor flip the attachment's `if` (S4). Unit
  test `theMarkSourceIsLatchedForTheViewsLife`.
- **What the unit rig proves and what it does not.** SwiftUI vends a representable's recognizer only inside a real scene, so in the fake sheet
  `uikit.sheet.mark.made` always reads 0 and no recognizer is ever found: `SheetTouchMarkTests` claims nothing about creation (its
  "nothing is created" rows are now `binding == nil` rows, the only real assertion). Creation, `isEnabled` and occlusion are the UI rows': the
  demo readout carries `sp.made` (proxy shells, kept across the readout's reset), `mk.made` (mark recognizers) and `c.uikit.sheet.mark` (touches
  marked), and `SheetRowsUITests` O1 / O5 assert them on every OS, gate on and off: the shell exists exactly with the gate on, the recognizer
  exactly with the gate on, iOS 18+ and a touch that reached the viewport (SwiftUI vends it with that touch: O5 reads `mk.made=1`
  `mark=1`, O1, whose only touch lands on the overlay, reads 0 / 0, which is the occlusion itself), a forced fallback attaches none,
  and with the gate off `sp.made = mk.made = mark = 0`.
- **W1-W5 are the demo proxy's rows**, not the library's: `headerDrag` skips unless the variant is `proxy` (the demo's own `SheetProxyScrollView`,
  HDRSHEET-s1, `px.pg` is its counter), and step 7 does not touch it. The library's header rows are H1-H7, measured gate on against native
  below.
- **Structure.** The adapter applies `SheetTouchMarkAttach` to every view (gate off, no binding: its body returns `content` in a
  `_ConditionalContent` branch). The shape is constant per view and the same on every OS; the behaviour on <= 17 is that of b0e8a51. The render-counter and
  body-evaluation suites ran with it on 17.5 (full demo UI suite, gate off) and on 18.5 / 27.0 (non-sheet views carry a nil binding).
- **Documented exceptions and notes.** `updateUIGestureRecognizer` writes `isEnabled` inside SwiftUI's update, against §14.1's one-hop rule,
  like `UIKitPanGesture`'s. The recognizer sets no delegate and fails inside `touchesBegan`, so it cannot delay anything; a touch SwiftUI does not
  route to the viewport gets no mark and the pan refuses it (fail-closed). `ZTronCapability.sheetTouchMark` stays public: the enum is the
  documented list of every fallback arm (`-ZTronForceAllFallbacks` forces each), pre-1.0, exhaustive switches over it are not a supported use.
- **Open rows (multi-touch, found in review).** M3a: finger 1 lands on an overlay inside the proxy's frame and is held; finger 2 lands on the
  viewport. The stamp accepts T1, the mark records T2 (the mark is per sequence, one time), so the pan refuses where a native
  UIScrollView would track finger 2 and scroll. M3b: one event holds two touches, one on the overlay and one on the viewport, with equal
  timestamps: the stamp's earliest pick and the mark's minimum match and the pan begins although one finger started on the overlay.
  Both need the touch's identity or location in the mark (not only its time); neither is in the O rows. Owner: the step that settles M3.
- **Measured after the fix round** (private simulators; demo UI classes SheetUITests, SheetParityUITests, SheetRowsUITests, ControlClaimUITests,
  UIKitControlsUITests, ButtonDragUITests, UIKitPanUITests, 209 tests per lane; unit suites 1141 tests, 17.5 and 27.0):
  - 27.0 gate on: 85 readout rows equal the step-7 run field by field; the only reds are the three picker wheels. Gate off: the same three; the
    85 rows equal the step-7 gate-off run (B3's flick end differs by noise). Ours against native in the same sheet (SheetRowsUITests lane with
    `-ZTronSheetNative`): O1-O6 equal on gate on (O1 -, O2-O4 S, O5 C, O6 D); gate off O6 is C where native is D (the known gate-off row).
  - 18.5 gate on: reds Y1, Y4, Y5 and the three wheels, exactly the set of the step-7 run (`full185on`: 375 tests, 39 skipped, 6 failed, the
    baseline for this model, not a b0e8a51-era run on another one); rows equal that run except flick noise (A2, F2, F3, K14 within a few
    points). O1-O5 equal native; O6 did NOT equal native on 18.5 (the sheet dismisses, `sp.made=0`: the placement race, §14.3d "OPEN, pre-existing"; run twice at 0b8d8dc and twice at HEAD, identical). Gate off: Y1-Y5, Y3c and the wheels (the known set).
  - 17.5 gate on: 0 failed (the mark does not exist there: `mk.made=0`, the proxy exists: `sp.made=1`). Full demo UI suite gate off
    (render-counter, body-evaluation and content suites included, the `SheetTouchMarkAttach` wrapper structure): 375 tests, 40 skipped, 0 failed.
  - A2 (a flick down at medium) leaves the dismissed sheet's content offset at 0 in native and at 0 / -12..-19 or, in one of four runs, 18 / 31 /
    102 in ours, gate on and gate off alike (18.5, four iterations each): flick residue after the dismissal, not caused by the mark, and
    not an assertion. Recorded as is.
  - Header rows (library): H1-H7 gate on equal the step-7 run on 27.0 and 18.5; where they differ from native (H1-H4 and H7 on 27.0, H2-H4 on 18.5) the difference is D94's header swallow (the user's call, §14.3 above) and is the same gate on and off.
  - O1 / O5 counters (UI): gate on 27.0 and 18.5: O5 `sp.made=1 mk.made=1 mark=1`, O1 `1 / 0 / 0`; 17.5 gate on `1 / 0 / 0` for both; gate off on
    all three OSes `0 / 0 / 0`.
  - Coverage (`scripts/coverage-uikit.sh --run`, 27.0 + 17.5): every step-7 file is 100 % lines, regions, functions (SheetTouchMark 24/24, SheetProxyBinding
    185/185, SheetProxyPlacement 78/78, SheetProxyCore 227/227, SheetProxyView 268/268). The script still exits 1 for files step 7 does not
    touch: PickerProbeRoute 0 %, UIKitPanRecognizer 98.2 %, ControlClaim 99.4 %; the added picker / UIKitPan / ControlClaim classes did not
    reach them (their paths are D103's gate lanes').
  - The unit suites carry the DBG-s9 guard: the added hosted sheet crossed the process-wide invalidation count at a reused `SheetProxyView` address, so
    `SheetTouchMarkTests` keeps its fake sheets' windows allocated (`ScrollViewWindows.keepIfScrolling`).

### 14.3d Step 7 fix round 2 and step 8 (2026-12-16)
- **M3a / M3b: a touch is its time and its window place.** The mark recognizer reports every touch that went down on the viewport (time
  and `location(in: nil)`); the stamp keeps every touch of an accepted sequence (the first one by the filter, later ones as they go down:
  `SheetTouchStamp.onLaterTouch`); `SheetTouchGate.shouldBegin(.representable)` is true when ANY accepted touch has a mark with the same time
  (0.1 ms) and place (0.5 pt). M3a (finger 1 held on an overlay in the proxy's frame, finger 2 on the viewport): the second finger is
  marked, the pan begins, as a `UIScrollView` tracks the finger that landed on it. M3b (one event, equal timestamps): the touches are told
  apart by place; the viewport's finger is marked, so the pan begins, as native does (the pan's centroid also counts the overlay finger, as it
  did before step 7: M3c (a)). O1 (an overlay finger alone) stays refused. A first touch outside the proxy's frame still refuses the sequence (as before
  step 7). Tests: `SheetTouchMarkTests` (M3a, the reverse order, M3b, bounded marks), `SheetProxyViewTests` (the stamp reports later fingers).
  **No UI row**: XCUITest has no "hold one finger, then touch with a second" primitive (`XCUICoordinate` presses are single-touch; only the
  two-finger gestures of `XCUIElement` exist), so native's answer for M3a / M3b is the UIKit contract, not a measurement; the unit rows are the
  oracle. No demo probe was built. **Scope of the claim (review, step 8 fix round):** M3a equals native only for a *held, still* overlay finger
  inside the proxy's frame. Three variants are open rows, see M3c below.
- **B: the UIKit warning "Adding 'SheetProxyView' as a subview of UIHostingController.view is not supported".** Found by logging the
  placement in a real sheet (27.0): the deepest view that holds the viewport is the sheet's `HostingView` itself (`_UIHostingView`, responder
  chain `UIKitKeyPressResponder` > `PresentationHostingController`; its superview is `_UIDropShadowClippingView` > `UIDropShadowView` >
  `UITransitionView`). In a `TabView(.page)` the tip is the page's own `_UIHostingView` (no controller) inside `UIKitPagingCell`; in a pushed
  screen a nested hosting view. So the proxy (index 0) was a subview of a hosting view in every sheet. **Is it a real risk?** The warning is
  UIKit's statement that a hosting view owns its subview list (SwiftUI adds and removes its own layers and platform views, runs its own
  layout and safe-area passes over them and orders them for accessibility and hit testing); an unknown subview there can be reordered, resized
  or removed by SwiftUI without our knowing. No failure was seen in the 3 step 6 / 7 runs (the proxy is clear, non-interactive, hidden from
  accessibility, and its frame is rewritten at each touch-down), so the risk is a latent one, not an observed one. **Fix (kept: no native row
  is lost).** `SheetProxyPlacement.insertionView(for:sheetView:)`: when the deepest view that holds the viewport is the sheet's root view or
  has a non-view responder parent (`next` is not a view: a controller, or SwiftUI's key-press responder: every hosting view), the proxy goes
  one level up, in that view's superview (the "common superview" the warning itself names), unless that is a window or there is none. Its
  frame is read in that view's coordinates (`refreshFrame` already converts through the host). The pan stays on the sheet's root view; the
  hit route, the viewport filter and the stamp are unchanged. Public `UIResponder.next` / `superview` only. Evidence: the warning read 112 times in the
  27.0 step 6 run, 71 in the first 92 tests of the next run, and **0** after the fix on 27.0 gate on in the sheet UI classes (see the run
  table below). The 17.5 / 18.5 "warning 0" counts have no positive control (no pre-fix log of those OSes with a non-zero count exists), so
  the claim is limited to 27.0. `SheetProxyPlacementTests` (19) cover the walk, the stale host, the root view with and without a container, a nested
  hosting view and a controller-less hosting view.
- **C: step 8, `SheetRefreshHost.swift`.** The clear `UIRefreshControl` (`tintColor = .clear`, a `UIAction` for `.valueChanged`, not a
  target: UIKit routes a target through `UIApplication`) exists on the proxy exactly while `SheetRefreshBridge.needsRefreshControl` (a top
  refresher on a vertical view), decided at the idle sync and at a touch-down, never from a body. Order on a pull, measured on 27.0 (R1):
  `valueChanged` (control refreshing) -> one run-loop hop -> `RefreshCoordinator.begin(.top, runAction: true)`, which waits while the finger
  is down; `willEndDragging` -> `RefreshCoordinator.lift` fires the edge as a trigger decided elsewhere (`RefreshEngine.Input.triggersAtLift`:
  the engine's `lift` fires, opens the hold for the release, the action runs) -> our `.refreshing` state reaches the bridge through
  `RefreshCoordinator.onRefreshingChanged` -> at our end the control ends. While the control owns the edge
  (`RefreshCoordinator.externallyTriggeredEdges`) our engine tracks no pull there (no second trigger). `refresherHoldTop` is passed to the
  mirror while the control exists, so our hold is not mirrored twice. The hold is read (`SheetRefreshHost.mirroredHold`, against the inset the idle
  sync wrote: **under `.never` UIKit adds the control's 60 pt to `contentInset.top` itself**, so the proxy's own value cannot stand for "what we
  wrote"), never written back.
  - **A bug the row found (R1, 27.0): the pan's end took the control's inset.** `closePushGate` restored the "wanted" top inset whenever it
    differed, so at the pan's end it wiped the 60 pt UIKit had added for the refresh; `endRefreshing` then subtracted it again
    (`contentInset.top` -60, proxy offset 0 instead of -60, and XCUITest waited three 60 s idle timeouts). It now restores only an inset the gate
    itself wrote (`pushGateIsOpen`). Unit: `thePansEndLeavesTheControlsInsetAlone`.
  - The control's begin / end animations set `SheetProxyShell.isAnimatingRefreshInset` for `SheetRefreshHost.insetAnimationTime` (0.5 s, one
    run-loop timer in the common modes; UIKit gives no completion) and the idle sync runs once after. No per-frame work.
  - Tests: `SheetRefreshHostTests` (a real control on a real proxy: install / remove, trigger, end, begin from code, stale timers, the inset
    read, default hop and timer), `SheetProxyBindingTests` (the coordinator's flags, the trigger through the coordinator, the end),
    `RefreshEngineTests` / `RefreshLiftTests` (the trigger at the lift, the begin without the action).
- **M7, refresh trigger at large: decided, no core change.** R rows by UIKit's offsets, native (SwiftUI's `.refreshable`) against ours with the
  bridge, gate on, private simulators:

  | OS | row | native: runs / pull | ours: runs / pull |
  |---|---|---|---|
  | 27.0 | R1 medium | 1 / -144 | 1 / -142 |
  | 27.0 | R2 large | 0 / -147 | 0 / -147 (control did not trigger) |
  | 17.5 | R1 medium | 1 / -140 | 1 / -138 |
  | 17.5 | R2 large | 1 / -147 | 1 / -147 |
  | 18.5 | R1 medium | 0 / -140 | open, pre-existing (below) |
  | 18.5 | R2 large | 0 / -148 | 0 / -147 (control made, no trigger) |

  With the library's proxy (the viewport's size, 34 pt shorter than SwiftUI's scroll view at large) the control's trigger at large equals native on
  the three OSes, so `SheetProxyMirror.geometry` is unchanged and `size = viewport` stays. (S1's probe saw the proxy's control trigger at large on
  18.5 / 27.0 where native does not; the library's control, sized by the mirror, does not.)
- **OPEN, pre-existing (verified at 0b8d8dc, same numbers): R1 on 18.5, gate on.** `sp.made=0`: no proxy is placed in the refreshable medium
  sheet. The one walk of the view's appearance returns `.outside` (hit view: the presenting screen's hosting view, the viewport frame already at
  its sheet position y 453 while the sheet is still arriving) and the view settles outside until its next appearance, so SwiftUI's pan takes the pull
  and the sheet dismisses (top 874) where native pulls the refresh control and runs nothing. It is not a bridge row (no control is made) and it is the
  same wave as the 18.x medium-start rows (Y1, Y4, Y5, item 99). Owner: the 18.x D46 (b) step: an `.outside` verdict while the sheet's presentation is
  still in transition must not settle. **Fixed by D116 (item 99, §14.3e): such a walk now settles nothing and checks again at the
  presentation's end. On the merged tree R1 reads `sp.made=1`, the pull reaches the content (-139) and the sheet stays at 410, not dismissed.**
  **O6 on 18.5, same cause and owner (D46 (b) / item 99):** the O6 readout dismisses the sheet (top 874, `sp.made=0`) where native stays at
  medium; two runs at 0b8d8dc and two at HEAD, identical. §14.3c's "O1-O6 equal native" holds on 27.0 only.
  **On the merged tree (item 99, D116) O6 on 18.5 reads `sp.made=1`: the proxy is placed now, and the sheet still dismisses (top 874,
  `dismissed=1`) where native stays at medium. The placement was not the whole cause; still open, same owner.**
- **Runs (private simulators, gate on, `-ZTronSheetProxy on` confirmed in the log).** Sheet / control UI classes (SheetUITests, SheetRowsUITests,
  SheetParityUITests, ScrollDisabledUITests, UIKitControlsUITests, ButtonDragUITests, ControlClaimUITests, UIKitPanUITests; 224 tests per lane):
  - 27.0 (iPhone 15 Pro): 22 skipped, 3 failed = the three picker wheels (pre-existing); the UIKit hosting-view warning reads 0 (it read 112 in
    the step 6 run). The first pass of this lane (before the responder-parent rule: sheet root only) still printed the warning in the pager and
    pushed-screen rows and had 29 `Critical process xctest crashed` failures that came from another project's xctest crashing on the same Mac; all
    29 pass on a re-run and the whole lane was repeated on the final build.
  - 18.5 (iPhone 16 Pro): 8 skipped, 6 failed = Y1, Y4, Y5 (item 99) and the three wheels, the baseline set; warning count 0 (no positive control, see B).
  - 17.5 (iPhone 15 Pro): 8 skipped, 0 failed; warning count 0 (no positive control, see B).
  - 27.0 `RefreshUITests` (gate off, refreshers outside sheets, `RefreshCoordinator` / engine changed): 14 pass.
  - Unit (whole `ZTronScrollViewTests`): 27.0 1162 tests in 93 suites pass; 17.5 1162, the only issue is `RefreshRetractTests`
    `aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent` under host load (the known flake: 21 / 21 pass alone).
  - Coverage (`scripts/coverage-uikit.sh --dd` over the unit run and the UI sheet run of the same OS): every Gesture/UIKit file this round
    touched is 100 % lines, regions and functions on 27.0 (SheetProxyBinding 215 / 215 lines, 123 / 123 regions, 67 / 67 functions;
    SheetProxyCore 237, SheetProxyPlacement 87 / 47 regions, SheetProxyView 281 / 129, SheetRefreshHost 97 / 53 / 26, SheetRefreshBridge 30,
    SheetSceneWalk 62, SheetTouchMark 24 / 9 / 7). On 17.5 the same, except SheetTouchMark (45.8 %: its recognizer is iOS 18 only; the union
    with the 27.0 run is the gate, as for every OS-split path). Untouched files keep their step 7 gaps (ControlClaim 99 %, PickerProbeRoute 0 %).
- **UI-only paths:** `SheetTouchMark` make / update (a real scene, O1 / O5), `SheetSceneWalk.foregroundScenes`, the hosting-view placement
  (a real `HostingView` / `TabView` page), the refresh control's real begin / end animation and `valueChanged` from a pull (R1 / R2).

### 14.3d Step 8 (fix round, 2026-12-17)
- **Built (step 8):** the refresh bridge (§14.3d C above): a clear `UIRefreshControl` on the proxy while a top refresher needs it; valueChanged
  -> begin (deferred to the lift) -> `triggersAtLift` -> hold; our refreshing state drives the control back.
- **Rows vs native:** the M7 table above (R1 / R2 on 27.0, 17.5; 18.5 R1 and O6 open, pre-existing).
- **Fixes of the review:**
  - *Begin before place (should-fix).* `updateRefreshControl` now passes our current top refreshing state to the bridge when it installs the
    control (`ourRefreshChanged(isRefreshing: true)` -> `beginControlRefreshing`), so the control holds the inset the sync already subtracts
    (`refresherHoldTop`). Unit: `SheetProxyBindingTests.aRefreshBegunBeforeTheControlWasInstalledBeginsTheControl`.
  - *Accessibility begin (note, a behaviour change outside sheets).* `triggersAtLift` was set for every deferred begin with an action, so an
    accessibility refresh begun during a touch fired at the lift (reveal false). `RefreshCoordinator.begin(_:runAction:decidedElsewhere:)`: only
    the bridge's begin passes `decidedElsewhere: true`; every other begin runs after the touch as before the step. Unit:
    `RefreshLiftTests.anAccessibilityBeginDuringATouchIsNotATriggerAtTheLift`.
  - *A dropped deferred begin left the control refreshing (note).* `end`, `cancelAll` and a removed edge drop a decided begin through
    `dropDeferredBegin`, which reports `onRefreshingChanged(edge, false)` so the bridge ends the control. Unit:
    `RefreshLiftTests.aDroppedDecidedBeginEndsTheOwnersRefresh`.
  - *`mirroredHold` (note).* It is read in tests only. The proxy's sync subtracts our engine's hold on the assumption that it equals the control's
    inset (UIKit's ~60 pt). With a custom `holdOffset` / `indicatorHeight` the proxy's top bound differs from ours by the difference. **Open row
    (M11; renamed from M8, which §14.3 already uses), owner: a later S3 step:** subtract the control's measured inset (`mirroredHold`) instead of our hold, with a test at a non-60 hold.
  - Comments corrected (`SheetTouchStamp`, `SheetRefreshHost` header: the order is valueChanged -> hop -> begin (deferred) -> lift).
- **M3c, open rows (found in review; M3a's claim narrowed to a held, still overlay finger inside the frame).** The pan sits on the sheet's root
  view and receives every touch of an accepted sequence, native's pan receives only touches that landed on the scroll view: (a) finger 1 held on an
  overlay, finger 2 moving on the viewport: our centroid moves at half of finger 2's speed, native's at full speed; (b) the overlay finger moves
  past the pan's threshold before finger 2 lands: `shouldBegin` refuses for the whole sequence, native scrolls; (c) a first finger outside the
  proxy's frame (header, toolbar) refuses the whole sequence, a second finger on the viewport does not scroll, native scrolls. No UI oracle exists
  (XCUITest has no hold-and-touch primitive), the unit rows are the UIKit contract. Fix direction: the pan ignores unmarked touches (a stamp-side
  `ignore(_:for:)` on the pan for later unmarked touches). Owner: the step that settles M3.
- **Pre-existing, not caused by this step:** 18.5 R1 and O6 (placement race, above); 17.5 O1 / O4 differ from native (the M3 row: no mark exists there).
- **17.5 `RefreshRetractTests.aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent`: not a flake, a test-isolation regression of step 8's
  tests, narrowed but not closed.** Same device (iPhone 15 Pro, 17.5), same load: at 0b8d8dc the whole unit suite ran once with no RefreshRetract
  failure (its one red was `AvailabilityTests.outlivingTaskDoesNotBypassTheGate`, another global-state test) and the 13 `Sheet*Tests` suites +
  RefreshRetractTests ran 2 / 2 green; at HEAD the whole unit suite failed 3 / 3 on it and the same 13-suite group failed 5 / 5. Alone it passes
  6 / 6 at HEAD and 3 / 3 at 0b8d8dc; with any one Sheet suite it passes (13 / 13 pairs, three 5-suite groups); the group minus
  `SheetProxyBindingTests` passes, minus `SheetRefreshHostTests` it still fails. Cause (by reading and bisect): the test awaits for 3 s while
  it reads the global `ZTronRenderCounters.events`; `SheetProxyBindingTests` (pre-existing synchronous tests) call `ZTronRenderCounters.reset()` and
  other tests put `eventCapacity` back to 40 when the unit run interleaves suites at the test's awaits, and step 8's async binding tests widened the
  interleaving. Production code is not involved (no finger, `onRefreshingChanged` nil, no external edges in the test). Fixes in this round: the step 8
  tests no longer spin a nested run loop (they await), and the test collects the leaf lines as they appear and holds the capacity. Result on the
  13-suite group: 4 issues -> 1 (the "from whole to nothing" expectation still loses a line to a reset in 5 of 5 group runs). **Open row (M12; renamed from M9, which §14.3 already uses),
  owner: the next test-hygiene step:** a per-test event log (or a parent `.serialized` suite over the counter-resetting suites). Not
  counted as a flake. **Closed by the item 99 merge (2026-12-17): the test reads the trace through `RefreshTrace.tap`, its own copy of every line
  (55f9a35 on `claude/item99-sheet-start`), so no reset elsewhere can drop one; on the merged tree the 13-suite group + RefreshRetractTests
  on 17.5: 3 / 3 green; full unit suite 1186 / 1186 on 17.5, 18.5 and 27.0.**
- **Coverage (Gesture/UIKit/, `scripts/coverage-uikit.sh`):** after this round, 27.0, unit run + the two sheet UI rows (the step 7 recipe): SheetProxyBinding
  207 / 207 lines, 115 / 115 regions, 66 / 66 functions; SheetRefreshHost 97 / 53 / 26; SheetProxyView 281 / 129 / 72; SheetProxyCore 237; SheetProxyPlacement 87;
  SheetRefreshBridge 30; SheetSceneWalk 62; SheetTouchMark 24 / 9 / 7: all 100 %. `RefreshCoordinator.swift` is outside Gesture/UIKit/ (its new
  branches are covered by `RefreshLiftTests`). Untouched files keep their gaps: ControlClaim 99.4 %, PickerProbeRoute 0 %, UIKitPanRecognizer 98.2 %,
  and UIKitPanPath 98.6 % (68 / 69, line 61; the earlier "100 %" for UIKitPanPath after the 17.5 merge is unverified: the file is untouched since
  0b8d8dc and the saved output shows 98.6 %). A note on the merge: the script's all-bundles merge printed SheetProxyBinding 207 / 217 (the demo UI
  bundles list `updateRefreshControl` as executable-uncovered and the unit bundle does not list its lines); the union of the unit run and the sheet
  UI run (the recipe of the earlier rounds) is 100 %.
- **Lanes (private simulators, gate on confirmed by the launch argument in the log):** sheet / control UI classes, 224 tests each:
  27.0 (iPhone 18 Pro): 22 skipped, 3 failed = the three wheels (baseline 3). 18.5 (iPhone 16 Pro): 8 skipped, 6 failed = Y1, Y4, Y5 + the three wheels
  (baseline 6). 17.5 (iPhone 15 Pro): 8 skipped, 0 failed (baseline 0). `RefreshUITests` (gate off): 14 / 14 on 27.0 and on 17.5. Unit, 27.0: the
  refresh / sheet suites 80 + 72 tests pass; 17.5 whole suite 1165 tests: only the RefreshRetract row above.

### 14.3e Item 99: the 18.x medium sheet, fixed (2026-12-16, branch `claude/item99-sheet-start`, D48 + D116)
Diagnosis `docs/progress/ITEM99-diagnosis.md`, handoff `docs/progress/ITEM99-s1.md`. Two independent 18.x defects sat behind the same rows:
- **Start offset 165-169** (gate on and off, and on main): an 18.x sheet lays its content out at the large size and about 20 ms later at its
  detent, in one run-loop pass, and S7 took the second layout for a resize. Fixed by D48 (S7 "First layout", confirmed by the user and ported
  from c55cc75): a size change in the first viewport's turn is the first layout again. Medium start 0 on 18.5 and 18.6;
  `testSheetMediumStartsAtTheTop` is strict on every runtime, and the disabled-view row's 18.x top anchor is gone.
- **The proxy never placed** (gate on, since step 6): after that double layout the sheet refuses hit tests for 50-100 ms while it is being
  presented. Route A's one check found the presenter, read `.outside` and latched it, so the view kept SwiftUI's pan: Y1b and Y4 C2 failed,
  and every medium-start row printed what the old path did. Fixed by D116: a walk made while a presentation above the view is in flight
  settles nothing, and one more check runs at the presentation's end (its transition coordinator's completion). The proxy is placed at
  about +0.5 s, when UIKit's sheet starts taking touches.
- Result (2026-12-16, private clones, one lane each): 18.5 gate on, `SheetUITests` + `ScrollDisabledUITests` 79 / 79 (at 94e1f5d the same night: Y1, Y4, Y5 red); every medium-start row runs on the proxy and equals native. 18.5 gate off: `ScrollDisabledUITests` 16 / 16 and Y5
  green; Y1 and Y4 now fail only at Y1b / Y4 C2, 18.x's shared drag (D46 a), which only the proxy fixes. 18.5 forced: 16 run (3 skipped), 0 red.
  27.0 and 17.5: gate off `ScrollDisabledUITests` 16 / 16, gate on Y1, Y4, Y5, A1, C1, C2, M2 and the medium-sheet rows 11 / 11. Unit, full
  suite: 1161 / 1161 on 17.5, 18.5 and 27.0.
- **Merged with S3's steps 7-8 (2026-12-17, `claude/item99-merge`; first with cd71ad8, then with step 8's fix round up to c6a5087).** 18.5 gate on, SheetUITests + ScrollDisabledUITests + SheetParityUITests +
  SheetRowsUITests + ControlClaimUITests: 186 run, 5 skipped, 0 red, so the 18.5 gate-on baseline of §14.3c / §14.3d (Y1, Y4, Y5 and the three
  wheels) is now the three wheels (UIKitControlsUITests, not run here); R1 fixed (§14.3d). 18.5 gate off: Y1b / Y4 C2 (D46). 17.5 off / on
  with ControlClaimUITests: 33 / 33, 28 / 28. 27.0 on (Y, medium rows, R1): 12 / 12. Unit 1183 / 1183 on 18.5, 27.0 and 17.5. After step 8's fix round: unit 1186 / 1186 on the three OSes;
  18.5 gate on SheetParityUITests + SheetRowsUITests + Y and medium rows 97 run, 5 skipped, 0 red (R1 / R2 as native; O6 still dismisses,
  §14.3c); M12 closed (§14.3d Step 8).
- §11's anchor (`ZS_SP_ANCHOR`, `-ZTronSheetAnchorTop` on the non-native parity variants) is no longer needed for the start offset. It also
  pins every later resize to the top, so dropping it changes other rows: a separate call (follow-up in the handoff).

### 14.4 Lanes
- One demo UI lane machine-wide (`ztron-ui-lane.lock`), on private simulators. Stagger the starts, and never `simctl shutdown all`.
- Steps 0–5 need unit runs only (the touched suites on 27.0 and 17.5, with coverage), plus placement counters after step 5.
- Steps 6–11 use the UI rows listed under each step.
- At the flip: the full suites as above. Each UI lane keeps its own `Coverage.profdata` copy.

### 14.5 For the user
- Step 0's SPEC S2, S12, S14 and `CLAUDE.md` wording (§8, reworded for the hit route).
- Contested rows (K2, K13, K16, M3, M6, M8): asked only if no fix keeps every native row. Then the rule is an API option with the
  recommended default.
- Extensions: widening `ZTronWindowRootPolicy` beyond 17.x would be a new decision. The plan keeps D102 / D103.
- §12 Q5 (15/16 unverified) at merge time; Target 2 (§6) after (d) lands.

### 14.6 Size
About 8–10 points in §10's unit:
- steps 0–10 about 5–6;
- the open rows and their fixes about 1.5–2;
- the smoke suite and the flip about 1;
- the review about 1.

This is above §10's 4.5–6.5, which left out the extension source, `canExpand`, the teardown and the 17.x / 18.x open rows. The
six-runtime contract matrix stays in S4.
