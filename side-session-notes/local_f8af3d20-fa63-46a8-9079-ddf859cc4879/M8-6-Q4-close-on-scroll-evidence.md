# M8-6 Q4: what closes a native swipe row, and the routes tried (27.0, 2026-11-09)

Probes: `SwipeReorderUITests.testClose*` / `testRoute*` (demo `SwipeReorderScreen`). Each probe opens row 3, then does an action, then reads the log. Every row has its own `@State` seed, checked before and after.

## What closes an open row inside `swipeActionsContainer()`

| Setup | User drag | Programmatic scroll (`scrollPosition`, animated → phase `.animating` / not animated) | Tap on another row |
|---|---|---|---|
| native `ScrollView` (rows inside) | closes (phase `.interacting`) | stays open / stays open | closes |
| native `ScrollView` `.scrollDisabled(true)` | stays open (no pan) | stays open / stays open | closes |
| no scroll view (`VStack`) | stays open | n/a | closes |
| native `ScrollView` as a **sibling** of the rows (not their ancestor) | **closes** when the sibling is dragged | — | — |
| UIKit `UIScrollView` sibling (`UIViewRepresentable`) | stays open when dragged | — | — |
| native rows inside **our** `ZTronScrollView` | stays open (our view scrolled 140 pt) | stays open | closes |

Conclusion:
- The container closes its open row when **any native SwiftUI `ScrollView` inside it enters `.interacting`** (a user pan). It behaves like an internal `onScrollPhaseChange` over its subtree.
- `.animating` (programmatic) does not close the row, and a UIKit scroll view is not seen.
- A tap anywhere in the container also closes the row, and ours already gets that.

## Routes to deliver "our user scroll" to the native container (all measured on 27.0, trigger = our phase entering `.interacting`)

| Route | Public? | Result |
|---|---|---|
| actions content `.id(token)` bumped on our scroll | yes | stays open (row @State kept) |
| row `.disabled(true)` for one run-loop turn | yes | stays open |
| actions emptied for one turn | yes | stays open |
| `allowsFullSwipe` toggled | yes | stays open |
| SDK search: dismiss action, presented binding, environment value for the swipe container or a scroll phase | yes | none exists (27.0 `SwiftUI` / `SwiftUICore` swiftinterface: only `swipeActions(…onPresentationChanged:)` and `swipeActionsContainer()`) |
| UIKit `UIScrollView`, the D98 pattern | scoped UIKit | excluded: a dragged UIKit scroll view does not reach the container |
| a real native SwiftUI `ScrollView` wrapping our content, panned by the same touch | yes | excluded by parity: native `onScrollGeometryChange` / `onScrollPhaseChange` above our view observe any native SwiftUI scroll view inside it (M8-5 measured this, 7 Observation tests red). It would also have to move to pan |
| SwiftUI's internal phase channel from descendant `ScrollView`s to the container | private | not attempted (no reflection or private symbols). Per D77 it is a documentation-only alternative, and needs the user's go-ahead to investigate |

So no public route, no UIKit route, and no native-ScrollView route keeps every native behaviour.

The remaining choices trade one native behaviour each:
- (a) forward native on 27+: native look, haptics and accessibility, but the open row does not close on our scroll;
- (b) ours on 27+: closes on scroll exactly as native (measured on all 4 OSes), with the UIKit-style look;
- (c) identity reset: loses the row's @State.

## Side finding

With native `swipeActions` inside our view, our phase goes `.interacting` during the horizontal swipe that opens a row (our pan runs beside the native swipe gesture). In a native `ScrollView` the phase stays `.idle`. Whether ours (`ztronSwipeActions`, an arbitration participant) shows it too is not measured yet.

## Decision (user, 2026-11-09)

(b): ours on every OS. The 27+ look (UIKit-style tiles instead of glass capsules, no haptics) is a documented parity defect (D99, parity matrix), not a known limit.
