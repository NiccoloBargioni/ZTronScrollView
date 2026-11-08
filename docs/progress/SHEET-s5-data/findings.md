# SHEET-s5 findings (scratch, for the design + handoff)

## Item 10 (17.5 pager pages), lanes i10a / i10b (2026-11-08 02:33-03:22, load 10-200)
- Trigger (native list in the pager page + one element, P2): an inert UIView overlay -> dets=large sel=large (opens large);
  an inert UIViewControllerRepresentable -> dets=large sel=medium (top 69: large position); SwiftUI's own TextField in a top
  overlay -> dets=large sel=medium (top 69). So ANY platform view in a TabView page in a sheet on 17.5, SwiftUI's TextField
  included, makes the sheet large-only. px.vc=PresentationHostingController: the page gets NO child hosting controller.
- Native 17.5 pager P2 (medium, top, drag up on content) = content scrolls 0->240, sheet stays medium (NOT expand like C1).
  P3 C 660->520, P4 S expand, P5 S collapse, P1 turn.
- Anchorless route (proxy on the sheet's root view, index 0; pan on root; frame from SwiftUI .global):
  - SwiftUI .global in a sheet = WINDOW space on 17.5 (ax.g y=112 = XCUI scrollerY 112; root at 69). First run converted from
    root space -> proxy 69 pt low (fixed 0db8b44).
  - full suite 17.5 (fixed): 27/32 equal; detents kept everywhere (P cases medium,large; binding `det` follows).
    Diffs: P2 S expand (native C); R1/R2 (no refresh control in that config, as SHEET-s4's proxy without it); X1 '-' (cover:
    no sheet, the probe fell back to the key root; library keeps its own pan outside sheets).
- Re-declare route (representable + .presentationDetents re-declared in our view, read late @appear from the anchor's first
  read make:medium,large): P2 = native (C 0..240 at medium), P1 T. BUT the app's selection binding goes stale: P4 ends UIKit
  large with det=medium, P5 UIKit medium with det=large. rd.log make:medium,large;win:large (SwiftUI switched between the
  anchor's make and its didMoveToWindow).
- Restore route (UIKit: sheet.detents = kept when they change; 1 restore at t0): P2 = native, same stale binding in P4/P5.
- Theory for P2: UIKit's sheet tracks the first scroll view of a depth-first walk from the presented view; native pager -> the
  horizontal pager is first, so a vertical drag in a page never resizes; anchorless proxy at root index 0 is first -> resizes.
  Test: `-ZTronSheetAXHost hit` (proxy inside the view the root hit-tests at the viewport centre, bounds holding the viewport).

## i10c (17.5, 03:32-03:43, load 30-360)
- Native pager P6 (large top drag down) C -111 rubber band, sheet fixed; P7 (medium top down) C -98, no dismiss; P8 (medium
  scrolled down) C 660->520. => in a pager the sheet never takes a vertical drag that starts on page content.
- Anchorless at root: P2 S expand, P6 S collapse, P7 D, P8 = (the proxy is the sheet's tracked scroll view).
- Anchorless hit (`-ZTronSheetAXHost hit`): 32/35 = native; P1-P8 all =; chain in pagers
  _UIHostingView<UIView<UIKitPagingCell<PagingCollectionView*<PlatformViewHost<_UIHostingView (proxy inside the page cell's
  hosting view, under the pager's collection view); rows content: the root _UIHostingView. Diffs R1/R2 (no refresh control in
  config) and X1 (cover: no sheet, probe fallback). Detents kept; selection binding follows (det = native).

## ax27 (27.0, 03:52-04:05, load 15-215)
- Native pager on 27.0 (and 26.5 per SHEET-s4 P2): P2 S expand, P6 S collapse, P7 D, P8 C, P3 C, P4/P5 S: the sheet tracks the
  page's list like a plain list (17.5-18.6: it tracks the pager, content drags never move the sheet).
- Representable route (SHEET-s4 proxy) P1-P8 all = native on 27.0 (px.vc=PresentationHostingController).
- Hit route (7cc41bb): all comparable = native incl. P1-P8; .global = window space on 27.0 too (ax.g = ax.pxw = scroller).
  N1-N3 CRASHED (app abort): SheetAnchorless.layout() -> _UIHostingView.hitTest -> ViewGraph.invalidateTransform ->
  AG precondition_failure, called synchronously from GeometryReader.Child.updateValue (re-entrant graph update; 17.5 tolerated
  it). Fix b11f098: layout one main-queue hop later. Re-run: rows27 config 1 (whole suite), rows175 config 1 (P1-P8, N1-N3).
  chain on 27.0: rows HostingView (root); pager _UIHostingView<UIView<UIKitPagingCell<PagingCollectionView*<UIKitPlatformViewHost<HostingView.

## ax185 (18.5, 04:14-04:25, load 14-230; fresh device, clones stuck in creation)
- Native pager on 18.5 = 17.5's rule (P2 C, P6 C -112, P7 C -98, P8 C), P4/P5 S.
- Representable route P2, P4-P8 = native on 18.5.
- Hit route with b11f098 (deferred layout): 35/35 pass, all = native except R1/R2 (no refresh control) and X1 (cover). N1-N3 =
  (no crash); N2 chain HostingView<UIViewControllerWrapperView<UINavigationTransitionView<UILayoutContainerView<PlatformViewHost<_UIHostingView.

## rows175 (17.5, 04:4x-05:4x, load 10-240; fresh device)
- Native K: K1 slider 0.80 no scroll; K2/K3/K5/K8 C 0..190; K9 C 0..173; K4 +1; K6 picker 2; K7 date moved; K10 kb 336; K11 S 69..399 m;
  K12 tap; K13 C 0..257; K14 D; K15 '-' (pk=6: the drag landed on the picker); K16 S 69..209 l.
- Proxy K (R1) = native: K1 K4 K6 K7 K10-K14 K16. Differ: K2 K3 K5 K8 K9 '-' (controls keep the drag; K3/K5/K8/K9 px.sb=1/0 px.b=0:
  the sheet's pan took it, top 60..69; K2 px.sb=0/0), K15 C 0..190 (native '-'). Candidate: -ZTronSheetProxyCancel (run5, rows27/185).
- Nesting (native nn: G1 '-', G2 S 69..209 l, G3 C 0..140, G4 '-', G5 S 399..589 m, G6 '-', G7 C 0..140, G8 S 399..589 m; the native
  inner is not measured: inY 0):
  - zz: G1 G2 G3 G5 G6 =; G4 S 259..399 m (inner pan 1/34/1, inner state still: the sheet tracks a proxy that is not "inside" the
    tracked one); G7 / G8 '-' (outer pan 1/0/1/0: began only at touch end, waiting on require(toFail:) for the inner's pan, which
    fails at touch end).
  - nz (native outer, our inner): G1 G3 G4 G6 =; G2 G5 G7 G8 '-' (inner sb=0/0, outer native waits on the inner, nothing moves).
  - zn (our outer, native inner): G1 G2 G3 G5 G6 =; G4 S 259..399 m; G7 G8 '-' (outer pan 1/0/1/0, the same link trap).
  - => the require(toFail:) link is the wrong rule (it holds the outer until touch end), and the sheet treats a scroll view as nested
    only when it sits inside the tracked one. Probe d70459b `-ZTronSheetNestTree tree|tree0` (inner proxy inside the outer proxy;
    tree0 without the link): run5 (17.5), rows27, rows185.
- Header H (native 240 pt block): H1 D, H2 C 0..237, H3 S 69..148 l, H4 C 900..760. Proxy: H2 =; H1 / H3 C 0..-240 (header base),
  H4 C 660..520: compare by movement (our nav inset / header shift the absolute offsets) - see rows27/185.
- Nav Q: native Q1 C 0..187, Q3 D, Q4 C 660..520; proxy Q3 Q4 =, Q1 C -56..134 (base -56 = our nav inset, 190 moved = native 187).
  Q2 harness fixed (6f4a7f7): re-run run5.
- Occlusion O: native O1 '-', O2 S 69..399 l, O3 S 69..399 m, O4 S 69..209 l, O5 C 0..237, O6 D. Proxy (no mark): O1 C 0..190, O4 C
  660..520 (the expected gap), rest =. `press` (0 s LongPress): O1-O4 = but O5 O6 A1 B1 C1 C4 all '-': px.sb=0/0, the press claims
  the touch at touch-down and the proxy's pan is never asked. Probe 049cc62 `press2` (a press that never completes, marks in onChanged):
  run5 + rows27/185.
- Release F + PAR7: R1 = R2 on every row (F1 562/572/571, F2, F3, A2 D, B1, B3, C4, D1, D2, M1). r2.zero=1 on A2 and C4 (the sheet
  moved during the drag: 0 velocity). No observable difference on 17.5.
- Refresh: native R1 C -83 (uk -140), R2 C -147 (uk -147). Our refresher on the proxy (ProxyRefresh + OurRefresher): R1 C -176
  (uk -176), R2 C -180: triggers (rf.trig=1, hold 60) but pulls 33-36 pt deeper than native.
- Zoom (proxy): Z2 dbl-tap z 2, Z3 dbl-tap + pan left: zx 0 (no horizontal pan, px.b=0), Z4 D, Z5 pinch z 4, Z6 dbl-tap + down C.
  Z1 red at launch (re-run run5). Compare with `ours`.
- Refresh, more: the clear refresh control alone (ProxyRefresh, representable or hit route): R1 / R2 offsets = native (uk -98 / -141)
  but rf.runs=0: nobody runs the action (and ukTopAtMin 0: the control never held its inset). Complete route = our refresher at UIKit's
  trigger; it pulls 33-36 pt deeper because the probe ends UIKit's control at the trigger and writes our 60 pt hold into the proxy's
  contentInset while the finger is down. Probe b43e2ed `-ZTronSheetRefresherKeep` (UIKit's control keeps refreshing for our action,
  the mirror leaves our hold out): run6 (17.5) + rows27/185.
- Hit route P1-P8, N1-N3 with b11f098 on 17.5: all = native.
- K15's gap is a layout artifact: under the keyboard our viewport shrinks (scrollerH 403) where SwiftUI's ScrollView keeps 739 and insets
  its content, so the relative drag point (uy 0.4) lands on a row instead of the wheel picker (native pk=6). Not the route.
- Header: on the proxy path the scaling header starts collapsed (off 0, hdr 64, rest is -240): H1 / H3 expand the header where native
  dismisses / moves the sheet. Probe or library? `ours|||H` in run6 + rows27/185.
- Zoom, ours (our own gestures): Z1 pinch z 3.75, Z2 dbl-tap z 3.82 (the library's double tap; the proxy rows use a SwiftUI stand-in
  that zooms to 2), Z3 pans x 0..52, Z4 C -100 (pull, no dismiss: ours keeps the drag, SHEET-s1), Z5 z 4, Z6 C. Proxy Z3: no x pan,
  px.sb=0/0 (UIKit's pan fails before asking: the signature of an axis it cannot scroll); a7e7ced adds px.w / px.cw / px.x.

## rows27 (27.0, from 05:52; load 90-400)
- Hit route full suite with b11f098: 35/35 pass (N1-N3 no longer abort); = native everywhere except R1 / R2 (no refresh control in
  that config) and X1 (cover: no sheet).
- Native rows 27.0 (43/43): K1 '-', K2 '-' (17.5: C), K3 C 183, K5/K8 C 190, K9 C 170, K4/K6/K7 '-', K10 '-', K11 '-' (17.5: S), K12 '-',
  K13 C 250, K14 D, K15 '-', K16 '-' (17.5: S 69..209 l); H1 D, H2 C 240, H3 S 62..142 l, H4 C 900..760; Q1 C 190, Q2 '-', Q3 D, Q4 C;
  O1 '-', O2 S l, O3 S m, O4 S 62..209 l, O5 C 240, O6 D; F1 602, F2 576, F3 593.
- Proxy rows 27.0 (46/46): = K1 K2 K4 K6 K7 K10-K12 K14 K15, H1 H3, Q2-Q4, O2 O3 O5 O6, F1-F3. Differ: K3 K5 K8 K9 '-' (as 17.5);
  K13 C 0..118 with k.bt=1 (the Button FIRES and the pan starts late: native 250, bt 0; D86's family on 26+); K16 S 62..212 l
  (native '-': with the keyboard up the native drag moves nothing); H2 / H4 / Q1 = by movement (27.0's header starts at rest -240,
  unlike 17.5's 0); O1 / O4 the expected occlusion gap.
- Zoom 27.0 proxy: px.cw=148 against px.w=402 at z 2: the probe mirrors geometry.contentSize x zoom (the content's own 74 pt width),
  so the proxy cannot pan x (Z3 sb=0/0). Ours pans x by its zoomed frame. Probe artifact; S3 rule: mirror our zoomed scroll extent.
- Nesting 27.0 = 17.5's pattern exactly (native nn: G2 S, G5 S, G7 C, G8 S; zz: G4 S 270..415 m, G7 G8 '-'; nz: G2 G5 G7 G8 '-';
  zn: G4 S 268..415 m, G7 G8 '-'): structural, not per OS.
- R1 vs R2 27.0: F1 572 / 571, F2 1244 / 1231, F3 67 / 66, A2 D / D, B1, C4, D1, D2, M1 identical; B3 32 / 95 (flick-end variance, as
  native's own B3). r2.zero=1 on A2 / C4. Our solver lands where UIKit's deceleration does (ZTronScrollPhysics calibration holds).
- Occlusion 27.0: `repr` (UIGestureRecognizerRepresentable mark, 18+) = native on O1-O6 + A1 B1 C1 C4 (10/10; oc.ok=1 on viewport
  touches, oc.no=1 on overlay touches). `press` as on 17.5: O1-O4 = but O5 O6 A1 B1 C1 C4 '-' (claims the touch).
- Controls 27.0 with `-ZTronSheetProxyCancel` (touchesShouldCancel(in:) = true): K2 K3 K5 K8 K9 = native (px.tsc=1). Still differ: K13
  (Button: tsc=0, the Button is SwiftUI content, not a UIControl; it fires and the pan starts late) and K16.
- Q2 (push, then the edge back swipe) 27.0: = native (both pop).
- Our refresher 27.0: R1 C -180, R2 C -181 (rf.trig 1, hold 60): deeper than native, as on 17.5.
- NESTING ROUTE (27.0): `tree0` = the inner proxy inside the outer proxy, no require(toFail:) link: G1-G8 ALL = native. Outer pan
  begins on G2 G5 G7 G8 (inner sb=0/0: UIKit fails the inner at its top edge / across its axis), the inner scrolls on G1 G4 G6.
  `tree` (link kept): G4 fixed, but G2 G5 G7 G8 '-' (the link holds the outer until touch end). 87e4eea: tree0 drops the link on nz /
  zn too (SwiftUI already nests our inner proxy inside its outer scroll view in nz); run7 (27.0, 17.5) + rows185.
- press2 27.0: claims the touch like press (O5 O6 A1 B1 C1 C4 '-'): not a route on 27.0 (repr is). 17.5: run5.
- Refresh 27.0 by UIKit offsets (the brief's recheck): native R1 uk -144 with the control's 60 pt inset held at the min (rf.runs 1),
  native R2 uk -148, no trigger at large (rf.runs 0). Proxy + clear control: R1 uk -102 (inset 0 at min, rf.runs 0), R2 -146.
  OurRefresher: R1 -180 / R2 -181 (inset 60: our hold written mid-drag). Keep: R1 -102 (trig 1, inset 0 at min), R2 -146 = native.
  => SHEET-s4's "R1 16 pt deeper" was the readouts: by UIKit offsets the proxy pulls 42 pt LESS on R1 (medium) and the control's
  inset never shows during the drag: the probe rewrites p.contentInset every frame (design §5 item 6 says idle only).
  Probe af8e675 `-ZTronSheetIdleInset`: run8 (27.0, 18.5, 17.5) with OurRefresher + Keep.
- Ours H 27.0: H1 C -344..-240 (ours stretches the header; native D: ours keeps the drag, as SHEET-s1), H2 240 moved, H3 stretch,
  H4 = by movement: ours starts at rest (-240) on 27.0, like the proxy there. 17.5: run6.

## rows185 (18.5, from 07:37)
- Native 43/43: K2 C 190 (as 17.5), K3 K5 K8 C 190, K9 C 176, K11 S 72..410 m, K13 C 0..128, K16 S 72..212 l; H1 D, H2 C 240, H3 S
  72..152 l, H4 C 900..760; Q1 C 190, Q2 '-', Q3 D, Q4 C; O as 17.5; F1 562, F2 562 moved, F3 92. G as 17.5 / 27.0.
- Proxy 46/46: differ K2 K3 K5 K8 K9 '-' (as everywhere), K13 C 0..260 (native 128: ours scrolls more on 18.5; 27.0: less + fires),
  K15 (layout artifact); H2 H4 Q1 = by movement (the header starts at rest on 18.5: only 17.5 starts collapsed); O1 O4 (no mark).
- zz: G4 S 270..410 m, G7 G8 '-' (as 17.5 / 27.0).
- nz / zn 18.5: as 17.5 / 27.0. repr 18.5: 10 / 10 = native. Cancel 18.5: K3 K5 K8 K9 K13 K16 Q2 =; K2 '-' (native C 190: the thumb drag
  scrolls natively on 17.x / 18.x because UIScrollView delays content touches; the proxy cannot delay the Slider's touch-down; 27.0's
  native K2 is '-' anyway). R1 / R2 18.5: F1 572 / 571, F2 1232 / 1231, F3 88 / 94, B3 88 / 89: equal.
- Tree 18.5: tree G4 fixed but G2 G5 G7 G8 '-' (the link); tree0 G1-G8 ALL = native (as 27.0).
- Refresh 18.5: native R1 uk -140 and R2 -148, NO trigger at either detent (rf.runs 0). Our refresher: R1 = (-139, no trigger), R2 -180
  with a trigger (the proxy's control triggers at large where SwiftUI's does not) and our hold written mid-pull.
- nz tree0 18.5 (no link): G2 G5 G7 G8 now =; G1 C 0..140 and G4 S 270..410 m: our inner's pan (on the root) loses same-axis drags to
  SwiftUI's outer scroll view's pan (deeper in the hit chain). S3 candidate: put the inner's pan on the deepest hit-chain view that holds
  the viewport (inside SwiftUI's scroll view), not on the root. zn tree0: G7 G8 now =; G4 S (structural: SwiftUI's inner cannot move
  into our outer proxy).
- press2 18.5: A1 C1 O5 O6 = (the never-completing press does not claim the touch on 18.5; it does on 27.0).
- Keep 18.5: R1 = (-139, no trigger, as native), R2 -144 = by offset, but the proxy's control triggers (rf.runs 1) where native's does
  not (native -148, rf.runs 0): the pull sits at the trigger threshold (~0.2 x height) at large.
- Ours H 18.5: starts at rest (-240); ours shares the drag with the sheet on 18.x (D46): H1 D, H3 / H4 S.

## f175 (17.5 follow-ups, from 08:41)
- Cancel 17.5: K3 K5 K8 K9 = native; K2 - (as 18.5); K13 K16 =; Q2 = (proxy and cancel: both pop). Z1 re-run alone: passes (the
  earlier red was a launch flake), pinch C 0..971.
- Tree 17.5: tree G4 fixed, G2 G5 G7 G8 '-'; tree0 G1-G8 ALL = native. => the tree route holds on 17.5, 18.5 and 27.0.
- press2 17.5: claims the touch (A1 B1 C1 C4 O5 O6 '-'), as on 27.0 (18.5 is the odd one out). Occlusion on <= 17: no route found
  (repr is 18+; SwiftUI gesture marks claim the touch; a background platform view never sees touches on content drawn above it).
- Ours H 17.5: ours ALSO starts collapsed (H1 C 0..-240, hdrMin 64): the 17.5 collapsed start is the library's own in a sheet, not the
  route's. Separate issue (follow-up), like D48's first-layout family.
- Keep 17.5: R1 uk -98 (native -140, rf.runs 1 both), R2 -143 (native -147): the same 42 pt R1 shortfall as 27.0.
- Mixed pairs without the link (27.0, 18.5, 17.5 alike): nz G1 C 0..140 + G4 S (our inner's pan on the root loses same-axis drags to
  SwiftUI's outer); zn G4 S (structural); every other G row =.
- REFRESHER ROUTE (keep + idle inset), by UIKit offsets: 27.0 R1 -142 inset 60 runs (native -144 / 60 / runs), R2 -147 (native -148);
  18.5 R1 -139 no trigger (native -140 no trigger), R2 -147 (native -148); 17.5 R1 -138 / 60 / runs (native -140 / 60 / runs), R2 -147
  runs (native -147 runs). Equal within 2 pt everywhere. Edge: at large on 18.5 / 27.0 the proxy's control triggers where SwiftUI's does
  not (both pulls end at ~147, the threshold).
