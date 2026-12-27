import SwiftUI
import Combine
import Observation

// Stage 0 SCRATCH (the cost kit's overlay, never in the demo's own tree): the floor pages of
// docs/design/COST-native-parity.md, appendix B. No library code: they measure what the smallest pure-SwiftUI scroller costs
// against the native page (B0 = `-ZTronShortHost nativeScroll -ZTronShortNoHeader 1`), with the native page's rows.
// `-ZTronShortHost <kind>` (routed by `ShortContentScreen`, harness/D.patch):
//   floorB1   rows under one GeometryEffect in a geometry group, clipped; ONE DragGesture(minimumDistance: 10) writes one
//             observable value that one leaf reads (Observation on 17+, a published value when every fallback is forced)
//   floorB2   B1 + a second, simultaneous observer gesture (a SpatialEventGesture on 18+, a zero-distance drag before)
//   floorB3   B1 + a TimelineView that ticks while the drag moves, with an empty onChange
//   floorB23  B2 + B3, the clock from touch-down to the lift (the library's structure while a finger tracks)
//   floorB4   a tap starts a closed-form spring of 300 pt, STEPPED: tick, onChange, write, leaf body, effect (today's clock frame)
//   floorB5   the same spring SAMPLED in the TimelineView closure around the modifier's content (variant C)
//   floorB6   the same spring sampled by `effectValue` under one linear SwiftUI animation of a scalar (variant A)
//   floorBP   B1 + the flush probe: where a block performed on the run loop from the gesture runs, and whether what it
//             writes is drawn in the frame of the move (NOTE flush.<marks of one display frame>=<frames>; `FloorProbe`)
// The fifth set (suite `floor5`):
//   floorBN   the rows in a native ScrollView with scrolling off, moved from the page's DragGesture through a scroll reader
//             (`scrollTo` with a unit-point anchor on the whole content): pure SwiftUI, UIKit's scroll view does the move
//   floorBN23 BN under the observer gesture and the clock
//   floorBNe  BN with rows whose background does not read the safe area; floorB0e = the native page with those rows
//   floorBN4  B4's stepped spring moving BN's scroll view (a clock frame with the native mover)
//   floorBNp  BN with a probe of the frame a move lands in (NOTE flush.GSC = with the gesture, flush.GCS = one frame late)
//   floorZ    the library itself in this frame, its optional parts by mask (`CostLibraryScreens.swift`)
// The second set (design 2.9, appendix B "Pages to add"; suite `floor2`):
//   floorB0g  the NATIVE page in the floor pages' viewport, a tap gesture on every row
//   floorB0b  the native page, every row a Button
//   floorBW0  B1 with the library's edge writes in ONE transaction: a gesture state (set at the start, reset at the lift), a
//             flag written at the start and at the lift and read by one leaf, one more offset at the lift (the pixel snap)
//   floorBW1  the same writes with the library's transactions and order: the offsets inside
//             withTransaction(disablesAnimations), the flag plain; start = [gesture state][flag][offset],
//             lift = [gesture state reset][offset][flag]  (ZTronScrollState: beginDragging, writeDragOffset, track, endTracking)
//   floorBW3  BW1 with the lift reordered: [gesture state reset][flag][offset], one change of transaction
//   floorBWc  BW0 with the leaf's own transaction modifier: animations disabled where the offset is drawn, every write plain
//   floorBF   BW0 with the flag flipping the library's two content gates: `.disabled` between the geometry group and the
//             effect, hit-testing above the effect
//   floorB2d  B3 with the observer gesture attached by name and disabled (18+; before: masked to the subviews)
//   floorB23p B23 with a simultaneous magnify gesture that does nothing (the library's pinch on a page that cannot zoom)
//   floorB23q B23p with the magnify gesture attached by name and disabled
// The third set (design 2.11: what a finger frame's work per row is on 17.5; suite `floor3`). B1 with ONE thing changed
// between the rows and the effect, or the effect itself; the choice is made once, in a view that is never re-evaluated:
//   floorB1v  B1 through the third set's wrapper, nothing changed (the wrapper's own cost: it must read as B1)
//   floorB1n  B1 without the geometry group
//   floorB1c  B1 with a compositing group in the geometry group's place
//   floorB1k  B1 with the rows clipped to their own bounds between the geometry group and the effect
//   floorB1g  B1 with a compositing group between the geometry group and the effect
//   floorB1o  B1 moved by `.offset(y:)` in place of the GeometryEffect
//   floorB1a  B1 with the rows hidden from accessibility (XCUI switches accessibility on: what part of a frame is its)
//   floorB0p  the NATIVE page in the floor pages' viewport with the plain rows (B0g's page without the gestures)
//   floorB0a  B0p with the rows hidden from accessibility
//   floorB23t B23 with the offset written inside the library's transaction (`CostFloor.unanimated`, as
//             `ZTronScrollState.writeDragOffset` writes it): whether a transacted write under a ticking clock is drawn
//             in an update of its own, beside the tick's (17.5: the library page's two updates a frame, design 2.12)
//   floorB1u  the rows in a hosting controller of their own inside a UIKit view, moved from the gesture by that view's
//             transform: no SwiftUI view reads the offset, so a frame is the gesture and one layer change (the bound of
//             design 5.7's option, a content layer moved outside SwiftUI; the kit's scratch only)
// The fourth set (design 2.12, 2.13; suite `floor4`): what the library has between its rows and the screen, piece by piece.
//   floorB1s  B1 with the library's three named coordinate spaces (two under the group, one above the effect)
//   floorB1i  B1 with `.ignoresSafeArea(.all, edges: .vertical)` above the effect, as the library's viewport has
//   floorB1e  B1 with rows whose background does not read the safe area (`ignoresSafeAreaEdges: []`): what part of a
//             moved row's cost is its background resolving the safe area through the moving transform (R51)
//   floorB1x  B1 moved by a visual effect's offset (17+) in place of the GeometryEffect
// The seventh set (design 2.18; suite `rowsbg`): a scroll view that cannot scroll, as what ends the rows' safe-area chain
// and as a layer of its own. Pure SwiftUI; bounds, not proposals.
//   floorB1y  B1's rows and leaf INSIDE a native ScrollView with scrolling off: the rows are moved by the SwiftUI effect
//             as in B1, and a scroll view ends its content's safe-area chain at itself (R51)
//   floorB1w  the rows in a native ScrollView with scrolling off that is as tall as they are, and B1's leaf moves the
//             scroll view: whether SwiftUI then moves one platform layer where B1 moves every row's
//   floorB1z  B1w inside a second scroll view that cannot scroll and stays in the viewport: the outer one ends the
//             safe-area chain, so the moved one has no inset to follow its own move (B1w alone may: SwiftUI resolves a
//             safe area through an effect, and a scroll view turns its safe area into content insets)
//   floorB1j  B1 with EVERY safe-area edge consumed above the effect (`.ignoresSafeArea(.all, edges: .all)`), the rows
//             kept where B1 has them by a plain padding of the insets, read once outside the effect: whether the rows
//             then find nothing to resolve (the library's viewport consumes the scroll axis' edges only, as B1i)
//   floorB1b  B1 with the effect ignored by layout (`ignoredByLayout()`): nothing below sees the move in its transform,
//             so no safe area, responder or coordinate space follows it. A bound for a render-only move, not a page:
//             a touch lands where the rows were laid out
//   floorBNs  BN moved through a scroll position (`ScrollPosition.scrollTo(y:)`, iOS 18; before, and with every
//             fallback forced, BN itself) in place of the scroll reader, whose `scrollTo` runs an update of its own at
//             every event (design 2.18, R82). Suite `rowsbg18`, the 27.0 lanes only
// The eighth set (design 2.20; suite `rowsbg3`): the seventh set's two cheap structures, taken further. Pure SwiftUI.
//   floorB1w  as above, with the scroller's frame given to the UI test by a clear element of the page's size
//             (`FloorScrollerMark`): on 17.5 the page got no drags, the test's start point lay below the screen
//   floorB1bc B1b whose move becomes a layout offset at the lift: ignored by layout while the finger is down, one
//             ordinary move of the rows when it lifts. What a page pays that keeps touches and geometry right at rest
//   floorZs   the LIBRARY (floorZ) with its content inside a native ScrollView that cannot scroll and is as tall as
//             its rows: the library's own transform then moves one platform view. floorZsa: rows hidden from
//             accessibility
//   floorZn   floorZs inside a second scroll view that cannot scroll, of the page's size, which keeps the safe area
//             from the moved one (B1z's outer scroll view, around the library). floorZna: rows hidden
//   floorB1zb B1z whose effect is ignored by layout: the two cheap structures together. On 17.5 at 3000 rows B1z's
//             commit is the rows' graph update (66 of 67 M) and B1b's is everything but one (45 M, none of it a graph
//             update), so a scroll view moved whole by an effect that layout ignores should pay neither. A bound, as
//             B1b is: nothing under it sees the move
//   floorB1zc B1zb whose move becomes a layout offset at the lift (as B1bc is to B1b)
//   floorB1ue B1u with rows whose background does not read the safe area: the UIKit-moved bound without the rows'
//             safe-area resolution (B1u's hosting view is told of every move, and its rows resolve again)
//   floorB1ul B1u moved through the hosting view's LAYER: UIKit tells nobody, so SwiftUI does nothing while the rows
//             move. The lowest bound there is for a frame of the pull: the gesture and one layer change
//   floorB1ne B1n (no geometry group) with rows whose background does not read the safe area: on 27.0 the group is
//             what makes the bare page re-insert every row's layer (B1n 90 M an event at 3000 rows where B1 has 216,
//             an early look), and the rows' safe-area resolution is the other large part; this page has neither.
//             A bound: without a group the move is pushed down to the rows' layers, which is what the library's group
//             is there to prevent (a system rotation tears the content, `ContentLayerGroup`)
// Every page of this set, and B1e, B1i, B1s, B1x (never run before it), says where its rows are DRAWN after each lift
// (NOTE floor.drawn.y<lift> = <least window y of a layer of a row's size> of <such layers>, `FloorDrawn`): a page whose
// rows never moved cannot pass for a cheap one, and neither can one that draws fewer rows.
//   floorB23L B23t with everything the library puts around its content that does not change during a drag, in its order
//             (`FloorLibraryChain`): what is left between it and the library page is the library's own hot leaves and code
//   floorB23M B23L's chain with each wrapper behind a bit of `-ZTronCostChainMask` (`FloorMaskedChain`; every wrapper
//             when the argument is absent, none at 0 = B23t): a bisect of the chain by launch argument, without a build
//   floorB23c B23 with "never animated by the surroundings" as the hot leaf's own transaction modifier and every write
//             plain (BWc's leaf under the observer and the clock): Stage 4's candidate (b) on finger frames, against
//             B23t (the library's transacted write)
//   floorBFd  BF with the `.disabled` gate only; floorBFh with the hit-testing gate only; floorBFe with a custom
//             environment value flipped in the `.disabled` gate's place (what a change of ANY environment value over
//             the rows costs, against what the rows do when `isEnabled` changes): which half of D11's flip grows with
//             the content (design 2.13, R57)
// `-ZTronCostRowControls 1` gives every floor page the size sweep's rows (a Button and a Toggle each), as the native page.
// Counted for the meter's NOTE line: floor.rows (bodies of the rows' container: 1 = never re-evaluated), floor.tick,
// floor.effect.main / floor.effect.off (effect evaluations on and off the main thread), floor.tap, floor.gate (bodies of
// the flag's leaves), floor.variant.body (the third set's wrapper: 1), floor.move (B1u's moves; floor.hosted.size =
// the hosted rows' size), floor.chain.body (B23L's chain: 1), floor.chain.tx (calls of its two transaction hooks),
// floor.chain.size (its size measure's reports), floor.chain.mask (B23M: the mask it ran with).

enum CostFloor {
    static let forced = ProcessInfo.processInfo.arguments.contains("-ZTronForceAllFallbacks")
    /// B23M: which of the library's static wrappers `FloorMaskedChain` applies (bit i = wrapper i; all without the argument).
    static let chainMask = Int(HeaderDemo.argument("-ZTronCostChainMask", "8191")) ?? 8191
    static let travel: CGFloat = -300
    static let duration: Double = 1.2
    /// A critically damped spring from 0 to 1 in closed form (omega 8 / s), exactly 1 from `duration` on.
    nonisolated static func spring(_ t: Double) -> Double {
        t <= 0 ? 0 : t >= duration ? 1 : 1 - (1 + 8 * t) * exp(-8 * t)
    }
}

extension View {
    /// `onChange` without the iOS 17 deprecation (the library's `onChangeCompat` is internal).
    @ViewBuilder func costOnChange<V: Equatable>(of value: V, _ action: @escaping (V) -> Void) -> some View {
        if #available(iOS 17.0, *) {
            onChange(of: value) { _, new in action(new) }
        } else {
            onChange(of: value, perform: action)
        }
    }
}

@MainActor final class FloorHotC: ObservableObject {
    @Published var y: CGFloat = 0
    @Published var flag = false
}
@available(iOS 17.0, *) @MainActor @Observable final class FloorHotO {
    var y: CGFloat = 0
    var flag = false
}

/// The hot value behind either storage, chosen as the library chooses its own.
@MainActor struct FloorHot {
    let c = FloorHotC()
    let o: AnyObject?
    init() {
        if #available(iOS 17.0, *), !CostFloor.forced { o = FloorHotO() } else { o = nil }
        CostNotes.set("floor.storage", o == nil ? "published" : "observation")
    }
    var y: CGFloat {
        get {
            if #available(iOS 17.0, *), let o = o as? FloorHotO { return o.y }
            return c.y
        }
        nonmutating set {
            if #available(iOS 17.0, *), let o = o as? FloorHotO { o.y = newValue } else { c.y = newValue }
        }
    }
    /// The second set's edge flag (the library's `isDragging`), in the same object as the offset.
    var flag: Bool {
        get {
            if #available(iOS 17.0, *), let o = o as? FloorHotO { return o.flag }
            return c.flag
        }
        nonmutating set {
            if #available(iOS 17.0, *), let o = o as? FloorHotO { o.flag = newValue } else { c.flag = newValue }
        }
    }
}

/// Phase flags and the motion's bookkeeping: cold (written at a gesture's edges only).
@MainActor final class FloorPhase: ObservableObject {
    @Published var ticking = false
    @Published var w: CGFloat = 0
    var base: CGFloat = 0
    var started = false
    var t0 = Date.distantPast
    var rest: CGFloat = 0

    func sample(at date: Date) -> CGFloat {
        ticking ? CostFloor.travel * CGFloat(CostFloor.spring(date.timeIntervalSince(t0))) : rest
    }

    func settle(at date: Date) {
        guard ticking, date.timeIntervalSince(t0) >= CostFloor.duration else { return }
        rest = CostFloor.travel
        ticking = false
    }
}

/// `tag`: the flush probe's marks (1 = the content's effect, "E"; 2 = the marker's, "Z"); 0 = none.
nonisolated struct FloorEffect: GeometryEffect {
    var y: CGFloat
    var tag: UInt8 = 0
    var animatableData: CGFloat {
        get { y }
        set { y = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        CostNotes.bump(Thread.isMainThread ? "floor.effect.main" : "floor.effect.off")
        if tag != 0 { FloorProbe.mark(tag == 1 ? "E" : "Z") }
        return ProjectionTransform(CGAffineTransform(translationX: 0, y: y))
    }
}

/// Variant A: the spring sampled where SwiftUI evaluates the effect, `w` under one linear animation.
nonisolated struct FloorSpringEffect: GeometryEffect {
    var w: CGFloat
    var animatableData: CGFloat {
        get { w }
        set { w = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        CostNotes.bump(Thread.isMainThread ? "floor.effect.main" : "floor.effect.off")
        let y = CostFloor.travel * CGFloat(CostFloor.spring(Double(w) * CostFloor.duration))
        return ProjectionTransform(CGAffineTransform(translationX: 0, y: y))
    }
}

struct FloorLeafC: ViewModifier {
    @ObservedObject var hot: FloorHotC
    let tag: UInt8
    func body(content: Content) -> some View {
        let _ = tag == 1 ? FloorProbe.mark("B") : ()
        content.modifier(FloorEffect(y: hot.y, tag: tag))
    }
}

@available(iOS 17.0, *)
struct FloorLeafO: ViewModifier {
    let hot: FloorHotO
    let tag: UInt8
    func body(content: Content) -> some View {
        let _ = tag == 1 ? FloorProbe.mark("B") : ()
        content.modifier(FloorEffect(y: hot.y, tag: tag))
    }
}

/// The one hot leaf: `content` is the placeholder, so the rows are not re-evaluated when it runs.
struct FloorLeaf: ViewModifier {
    let hot: FloorHot
    var tag: UInt8 = 0
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let o = hot.o as? FloorHotO {
            content.modifier(FloorLeafO(hot: o, tag: tag))
        } else {
            content.modifier(FloorLeafC(hot: hot.c, tag: tag))
        }
    }
}

struct FloorGroup: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), !CostFloor.forced { content.geometryGroup() } else { content }
    }
}

struct FloorRows: View {
    let count: Int
    /// B1e: rows whose background does not read the safe area.
    var plain = false
    var body: some View {
        let _ = CostNotes.bump("floor.rows")
        VStack(spacing: 0) {
            // As the native page (harness/D.patch): -ZTronCostRowControls 1 = the size sweep's rows.
            if plain {
                ForEach(0..<count, id: \.self) { FloorPlainRow(index: $0) }
            } else if CostRows.controls {
                ForEach(0..<count, id: \.self) { CostControlRow(index: $0) }
            } else {
                ForEach(0..<count, id: \.self) { HeaderRow(index: $0) }
            }
        }
    }
}

/// B2: the second gesture. With `phase` (B23) it starts the clock at touch-down, as the library's tracking does.
struct FloorObserver: ViewModifier {
    let on: Bool
    let phase: FloorPhase?
    func body(content: Content) -> some View {
        if !on {
            content
        } else if #available(iOS 18.0, *), !CostFloor.forced {
            content.simultaneousGesture(SpatialEventGesture(coordinateSpace: .local).onChanged { _ in start() }.onEnded { _ in stop() })
        } else {
            content.simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in start() }.onEnded { _ in stop() })
        }
    }

    private func start() { if let phase, !phase.ticking { phase.ticking = true } }
    private func stop() { if let phase, phase.ticking { phase.ticking = false } }
}

/// B3: a clock that ticks and does nothing.
struct FloorClock: View {
    @ObservedObject var phase: FloorPhase
    var body: some View {
        TimelineView(.animation(paused: !phase.ticking)) { ctx in
            Color.clear.costOnChange(of: ctx.date) { _ in CostNotes.bump("floor.tick") }
        }
    }
}

/// B4: the frame clock as the library drives it today: the tick's action steps the model, the model redraws the leaf.
struct FloorStepper: View {
    let hot: FloorHot
    @ObservedObject var phase: FloorPhase
    /// BN4: the tick also moves the native scroll view (nothing reads `hot` there).
    var mover: FloorMover? = nil
    var body: some View {
        TimelineView(.animation(paused: !phase.ticking)) { ctx in
            Color.clear.costOnChange(of: ctx.date) { date in
                CostNotes.bump("floor.tick")
                let t = date.timeIntervalSince(phase.t0)
                hot.y = CostFloor.travel * CGFloat(CostFloor.spring(t))
                mover?.move(to: hot.y)
                if t >= CostFloor.duration {
                    phase.ticking = false
                    mover?.lifted()
                }
            }
        }
    }
}

/// B5 (variant C): the effect is built in the clock's closure from the motion's sample at the frame's date; the tick's action
/// only ends the motion. `content` is the modifier's placeholder inside the closure.
struct FloorSampled: ViewModifier {
    @ObservedObject var phase: FloorPhase
    func body(content: Content) -> some View {
        TimelineView(.animation(paused: !phase.ticking)) { ctx in
            content
                .modifier(FloorEffect(y: phase.sample(at: ctx.date)))
                .background(Color.clear.costOnChange(of: ctx.date) { date in
                    CostNotes.bump("floor.tick")
                    phase.settle(at: date)
                })
        }
    }
}

/// B6 (variant A).
struct FloorAnimated: ViewModifier {
    @ObservedObject var phase: FloorPhase
    func body(content: Content) -> some View { content.modifier(FloorSpringEffect(w: phase.w)) }
}

/// The flush probe's marks, filed per display frame: G = the gesture wrote, P = the block performed on the run loop ran (it
/// writes the marker's value, as a delegate would in `didScroll`), A = a block dispatched to the main queue ran, B = the
/// content leaf's body, E = the content's effect was evaluated, Z = the marker's effect was evaluated (the performed write
/// is drawn). Every non-empty frame is counted under its string. A frame ends at the meter's display-link tick, which may fall
/// inside the sequence, so read the strings as rotations of one cycle that starts at G: `GPBEZ` (or `BEZGP`) = the flush ran
/// before SwiftUI's update and its write was drawn with the move; `GBEPZ` = it ran after the update, drawn by a second pass;
/// a Z in a frame of its own = drawn one frame late.
final class FloorProbe: @unchecked Sendable {
    static let shared = FloorProbe()
    private let lock = NSLock()
    private var frame = ""
    private var hist: [String: Int] = [:]

    static func mark(_ c: String) {
        shared.lock.lock(); shared.frame += c; shared.lock.unlock()
    }

    /// A display frame ended.
    static func tick() {
        shared.lock.lock()
        let f = shared.frame
        shared.frame = ""
        var n = 0
        if !f.isEmpty, shared.hist.count < 32 || shared.hist[f] != nil {
            shared.hist[f, default: 0] += 1
            n = shared.hist[f] ?? 0
        }
        shared.lock.unlock()
        if n > 0 { CostNotes.set("flush." + f, String(n)) }
    }

    @MainActor static func gestureWrote(_ marker: FloorHot, _ y: CGFloat) {
        mark("G")
        RunLoop.main.perform(inModes: [.common]) {
            MainActor.assumeIsolated {
                FloorProbe.mark("P")
                marker.y = y
            }
        }
        DispatchQueue.main.async { FloorProbe.mark("A") }
    }
}

struct CostFloorScreen: View {
    let kind: String
    @State private var hot = FloorHot()
    @State private var marker = FloorHot()
    @State private var phase = FloorPhase()
    @State private var mover = FloorMover()
    private let rows = Int(HeaderDemo.argument("-ZTronShortRows", "30")) ?? 30

    var body: some View {
        if FloorScrollerMark.kinds.contains(kind) {
            page
                .border(Color.gray)
                .overlay { FloorScrollerMark() }
                .padding(.horizontal, 6)
        } else {
            page
                .border(Color.gray)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("short.scroller")
                .padding(.horizontal, 6)
        }
    }

    @ViewBuilder private var page: some View {
        switch kind {
        case "floorB4", "floorB5", "floorB6", "floorBN4": motion
        case "floorB2": pull(observer: true, clock: false, probe: false)
        case "floorB3": pull(observer: false, clock: true, probe: false)
        case "floorB23": pull(observer: true, clock: true, probe: false)
        case "floorB23t": pull(observer: true, clock: true, probe: false, transacted: true)
        case "floorBP": pull(observer: false, clock: false, probe: true)
        case "floorB0g", "floorB0b", "floorB0p", "floorB0a", "floorB0e": FloorNativePage(kind: kind, rows: rows)
        case "floorB1v", "floorB1n", "floorB1c", "floorB1k", "floorB1g", "floorB1o", "floorB1a":
            pull(observer: false, clock: false, probe: false, moved: FloorRows(count: rows).modifier(FloorVariant(kind: kind, hot: hot)))
        case "floorB1u":
            pull(observer: false, clock: false, probe: false, moved: FloorHosted(rows: rows, mover: mover), mover: mover)
        case "floorB1ue", "floorB1ul":
            let _ = mover.layerOnly = kind == "floorB1ul"
            pull(observer: false, clock: false, probe: false,
                 moved: FloorHosted(rows: rows, mover: mover, plain: kind == "floorB1ue"), mover: mover)
        case "floorBN":
            pull(observer: false, clock: false, probe: false, moved: FloorScrolled(rows: rows, mover: mover), mover: mover)
        case "floorBNs":
            if #available(iOS 18.0, *), !CostFloor.forced {
                pull(observer: false, clock: false, probe: false, moved: FloorPositioned(rows: rows, mover: mover), mover: mover)
            } else {
                pull(observer: false, clock: false, probe: false, moved: FloorScrolled(rows: rows, mover: mover), mover: mover)
            }
        case "floorBNe":
            pull(observer: false, clock: false, probe: false, moved: FloorScrolled(rows: rows, mover: mover, plain: true),
                 mover: mover)
        case "floorBNp":
            pull(observer: false, clock: false, probe: false, moved: FloorScrolled(rows: rows, mover: mover, probing: true),
                 mover: mover)
        case "floorBN23":
            pull(observer: true, clock: true, probe: false, moved: FloorScrolled(rows: rows, mover: mover), mover: mover)
        case "floorB1s", "floorB1i", "floorB1x", "floorB1w", "floorB1y", "floorB1z", "floorB1j", "floorB1b", "floorB1zb":
            pull(observer: false, clock: false, probe: false, moved: FloorRows(count: rows).modifier(FloorVariant(kind: kind, hot: hot)))
        case "floorB1bc", "floorB1zc":
            pull(observer: false, clock: false, probe: false,
                 moved: FloorRows(count: rows).modifier(FloorVariant(kind: kind, hot: hot, committed: marker)))
        case "floorB1e":
            pull(observer: false, clock: false, probe: false,
                 moved: FloorRows(count: rows, plain: true).modifier(FloorGroup()).modifier(FloorLeaf(hot: hot)))
        case "floorB1ne":
            let _ = CostNotes.set("floor.group.absent", "plain rows")
            pull(observer: false, clock: false, probe: false, moved: FloorRows(count: rows, plain: true).modifier(FloorLeaf(hot: hot)))
        case "floorB23M":
            pull(observer: true, clock: true, probe: false, transacted: true,
                 moved: FloorRows(count: rows).modifier(FloorMaskedChain(hot: hot)))
        case "floorB23c":
            pull(observer: true, clock: true, probe: false,
                 moved: FloorRows(count: rows).modifier(FloorGroup()).modifier(FloorQuietLeaf(hot: hot)))
        case "floorB23L":
            pull(observer: true, clock: true, probe: false, transacted: true,
                 moved: FloorRows(count: rows).modifier(FloorVariant(kind: kind, hot: hot)))
        case "floorBW0", "floorBW1", "floorBW3", "floorBWc", "floorBF", "floorBFd", "floorBFh", "floorBFe":
            FloorEdgePage(kind: kind, rows: FloorRows(count: rows).modifier(FloorGroup()))
        // The sixth set (design 2.16): what the flip costs with the rows hidden from accessibility, and under two and
        // three gesture modifiers (the library has three above its content).
        case "floorBFa":
            let _ = CostNotes.set("floor.edge.gestures", "1 hidden")
            FloorEdgePage(kind: "floorBF", rows: FloorRows(count: rows).accessibilityHidden(true).modifier(FloorGroup()))
        case "floorBF2":
            let _ = CostNotes.set("floor.edge.gestures", "2")
            FloorEdgePage(kind: "floorBF", rows: FloorRows(count: rows).modifier(FloorGroup()))
                .modifier(FloorExtraGesture(kind: "floorB23p"))
        case "floorBF3":
            let _ = CostNotes.set("floor.edge.gestures", "3")
            FloorEdgePage(kind: "floorBF", rows: FloorRows(count: rows).modifier(FloorGroup()))
                .modifier(FloorObserver(on: true, phase: nil)).modifier(FloorExtraGesture(kind: "floorB23p"))
        case "floorBF3a":
            let _ = CostNotes.set("floor.edge.gestures", "3 hidden")
            FloorEdgePage(kind: "floorBF", rows: FloorRows(count: rows).accessibilityHidden(true).modifier(FloorGroup()))
                .modifier(FloorObserver(on: true, phase: nil)).modifier(FloorExtraGesture(kind: "floorB23p"))
        case "floorBW3g":
            let _ = CostNotes.set("floor.edge.gestures", "3 no flip")
            FloorEdgePage(kind: "floorBW0", rows: FloorRows(count: rows).modifier(FloorGroup()))
                .modifier(FloorObserver(on: true, phase: nil)).modifier(FloorExtraGesture(kind: "floorB23p"))
        // The library itself, its optional parts by mask (CostLibraryScreens.swift); floorZa: its rows hidden from accessibility.
        case "floorZ": CostLibraryPage(content: FloorRows(count: rows, plain: CostLibraryMask.value & 16 != 0))
        case "floorZa":
            let _ = CostNotes.set("floor.library.hidden", "1")
            CostLibraryPage(content: FloorRows(count: rows, plain: CostLibraryMask.value & 16 != 0).accessibilityHidden(true))
        // The eighth set: the library's content inside a scroll view that cannot scroll (Zs), that page shielded (Zn).
        case "floorZs", "floorZsa":
            CostLibraryPage(content: FloorInertRows(rows: rows, plain: CostLibraryMask.value & 16 != 0, hidden: kind == "floorZsa"))
        case "floorZn", "floorZna":
            FloorShielded {
                CostLibraryPage(content: FloorInertRows(rows: rows, plain: CostLibraryMask.value & 16 != 0, hidden: kind == "floorZna"))
            }
        case "floorB2d": pull(observer: false, clock: true, probe: false).modifier(FloorExtraGesture(kind: kind))
        case "floorB23p", "floorB23q": pull(observer: true, clock: true, probe: false).modifier(FloorExtraGesture(kind: kind))
        default: pull(observer: false, clock: false, probe: false)
        }
    }

    /// The scroller's frame: fills the space a scroll view would, the content top-aligned and clipped.
    private func frame<V: View>(_ content: V) -> some View {
        Color.clear.overlay(alignment: .top) { content }.clipped().contentShape(Rectangle())
    }

    private func pull(observer: Bool, clock: Bool, probe: Bool, transacted: Bool = false) -> some View {
        pull(observer: observer, clock: clock, probe: probe, transacted: transacted,
             moved: FloorRows(count: rows).modifier(FloorGroup()).modifier(FloorLeaf(hot: hot, tag: probe ? 1 : 0)))
    }

    /// `moved`: the rows with their group and the leaf that moves them (the third set changes only this). `mover`: B1u's
    /// UIKit move, made from the gesture beside the write that nothing reads there. `transacted`: B23t's write.
    private func pull<Moved: View>(observer: Bool, clock: Bool, probe: Bool, transacted: Bool = false, moved: Moved,
                                   mover: FloorMover? = nil) -> some View {
        let hot = hot, marker = marker, phase = phase
        let drawn = FloorDrawn.kinds.contains(kind)
        let commits = kind == "floorB1bc" || kind == "floorB1zc"
        let drag = DragGesture(minimumDistance: 10)
            .onChanged { value in
                if clock, !observer, !phase.ticking { phase.ticking = true }
                let y = phase.base + value.translation.height
                if transacted { CostFloor.unanimated { hot.y = y } } else { hot.y = y }
                mover?.move(to: y)
                if probe { FloorProbe.gestureWrote(marker, hot.y) }
            }
            .onEnded { _ in
                phase.base = hot.y
                if clock, !observer { phase.ticking = false }
                mover?.lifted()
                if commits { marker.y = hot.y }
                if drawn { FloorDrawn.lifted() }
            }
        return frame(moved)
            .overlay(alignment: .topLeading) {
                if probe { Color.red.frame(width: 4, height: 4).modifier(FloorLeaf(hot: marker, tag: 2)) }
            }
            .gesture(drag)
            .modifier(FloorObserver(on: observer, phase: clock ? phase : nil))
            .background { if clock { FloorClock(phase: phase) } }
            .onAppear { if probe { D100BusyMeter.shared.onTick = { FloorProbe.tick() } } }
    }

    private var motion: some View {
        let hot = hot, phase = phase, kind = kind, mover = mover
        let tap = DragGesture(minimumDistance: 0).onEnded { _ in
            guard !phase.started else { return }
            phase.started = true
            phase.t0 = Date()
            if kind == "floorB6" {
                withAnimation(.linear(duration: CostFloor.duration)) { phase.w = 1 }
            } else {
                phase.ticking = true
            }
        }
        let content = FloorRows(count: rows).modifier(FloorGroup())
        return frame(Group {
            switch kind {
            case "floorB4": content.modifier(FloorLeaf(hot: hot)).background(FloorStepper(hot: hot, phase: phase))
            case "floorBN4": FloorScrolled(rows: rows, mover: mover).background(FloorStepper(hot: hot, phase: phase, mover: mover))
            case "floorB5": content.modifier(FloorSampled(phase: phase))
            default: content.modifier(FloorAnimated(phase: phase))
            }
        })
        .gesture(tap)
    }
}

// MARK: The second set (design 2.9)

extension CostFloor {
    /// The library's `ZTronScrollState.unanimated(_:)`, as it is written there.
    @MainActor static func unanimated(_ body: () -> Void) {
        if #available(iOS 17.0, *), !forced {
            withTransaction(\.disablesAnimations, true, body)
        } else {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t, body)
        }
    }
}

/// B0g / B0b: a native ScrollView kept inside the safe area as `-ZTronCostNativeSafe 1` keeps the native page (a ScrollView
/// whose edge does not touch the safe area's does not extend under it), a SwiftUI gesture in every row.
struct FloorNativePage: View {
    let kind: String
    let rows: Int

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if kind == "floorB0b" {
                    ForEach(0..<rows, id: \.self) { i in
                        Button { CostNotes.bump("floor.tap") } label: { HeaderRow(index: i) }.buttonStyle(.plain)
                    }
                } else if kind == "floorB0g" {
                    ForEach(0..<rows, id: \.self) { i in
                        HeaderRow(index: i).onTapGesture { CostNotes.bump("floor.tap") }
                    }
                } else if kind == "floorB0e" {
                    // The fifth set: rows whose background does not read the safe area, on the native page.
                    ForEach(0..<rows, id: \.self) { FloorPlainRow(index: $0) }
                } else {
                    ForEach(0..<rows, id: \.self) { HeaderRow(index: $0) }
                }
            }
            .modifier(FloorAXHidden(on: kind == "floorB0a"))
        }
        .padding(.vertical, 1)
    }
}

/// What a leaf of the flag does with it.
enum FloorGateKind { case disabled, hit, mark, env }

struct FloorGateApply: ViewModifier {
    let kind: FloorGateKind
    let on: Bool
    func body(content: Content) -> some View {
        let _ = CostNotes.bump("floor.gate")
        switch kind {
        case .disabled: content.disabled(on)
        case .hit: content.allowsHitTesting(!on)
        case .env: content.environment(\.floorA, on ? 1 : 0)
        case .mark: content.overlay(alignment: .topTrailing) { Color.red.opacity(on ? 1 : 0.4).frame(width: 4, height: 4) }
        }
    }
}

struct FloorGateC: ViewModifier {
    @ObservedObject var hot: FloorHotC
    let kind: FloorGateKind
    func body(content: Content) -> some View { content.modifier(FloorGateApply(kind: kind, on: hot.flag)) }
}

@available(iOS 17.0, *)
struct FloorGateO: ViewModifier {
    let hot: FloorHotO
    let kind: FloorGateKind
    func body(content: Content) -> some View { content.modifier(FloorGateApply(kind: kind, on: hot.flag)) }
}

/// A leaf of its own on the flag (the library's `ContentInteractionGate` / `ContentHitGate`: one Bool in, the modifier out).
struct FloorGate: ViewModifier {
    let hot: FloorHot
    let kind: FloorGateKind
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let o = hot.o as? FloorHotO {
            content.modifier(FloorGateO(hot: o, kind: kind))
        } else {
            content.modifier(FloorGateC(hot: hot.c, kind: kind))
        }
    }
}

struct FloorQuietLeafC: ViewModifier {
    @ObservedObject var hot: FloorHotC
    func body(content: Content) -> some View {
        content.modifier(FloorEffect(y: hot.y)).transaction { t in
            t.animation = nil
            t.disablesAnimations = true
        }
    }
}

@available(iOS 17.0, *)
struct FloorQuietLeafO: ViewModifier {
    let hot: FloorHotO
    func body(content: Content) -> some View {
        content.modifier(FloorEffect(y: hot.y)).transaction { t in
            t.animation = nil
            t.disablesAnimations = true
        }
    }
}

/// BWc: the hot leaf with "never animated by the surroundings" as its own property, so that the writer needs no transaction.
struct FloorQuietLeaf: ViewModifier {
    let hot: FloorHot
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let o = hot.o as? FloorHotO {
            content.modifier(FloorQuietLeafO(hot: o))
        } else {
            content.modifier(FloorQuietLeafC(hot: hot.c))
        }
    }
}

/// BW0, BW1, BW3, BWc, BF: B1 with the writes the library makes at a drag's edges. Generic over the rows it moves, so
/// that the sixth set's variants (rows hidden from accessibility) leave the earlier pages' view tree as it was.
struct FloorEdgePage<Rows: View>: View {
    let kind: String
    let rows: Rows
    @State private var hot = FloorHot()
    @State private var phase = FloorPhase()
    /// The library's `panActive`: set by the first update of the drag, reset by SwiftUI when the drag ends or is cancelled.
    @GestureState private var active = false

    var body: some View {
        let hot = hot, phase = phase, kind = kind, rows = rows
        let mixed = kind == "floorBW1" || kind == "floorBW3"
        let drag = DragGesture(minimumDistance: 10)
            .updating($active) { _, active, _ in active = true }
            .onChanged { value in
                let y = phase.base + value.translation.height
                if !phase.started {                      // `beginDragging()`: the flags, outside any transaction
                    phase.started = true
                    hot.flag = true
                }
                if mixed { CostFloor.unanimated { hot.y = y } } else { hot.y = y }       // `writeDragOffset(_:)`
            }
            .onEnded { _ in
                phase.started = false
                let y = ((hot.y * 3).rounded() + 1) / 3  // a pixel snap that always moves: the lift's own offset write
                switch kind {
                case "floorBW1":                         // `track(offset:zoom:)`, then `endTracking()`
                    CostFloor.unanimated { hot.y = y }
                    hot.flag = false
                case "floorBW3":
                    hot.flag = false
                    CostFloor.unanimated { hot.y = y }
                default:
                    hot.y = y
                    hot.flag = false
                }
                phase.base = y
            }
        return Color.clear.overlay(alignment: .top) { moved(rows) }
            .clipped().contentShape(Rectangle())
            .modifier(FloorGate(hot: hot, kind: .mark))
            .gesture(drag)
    }

    @ViewBuilder private func moved<V: View>(_ rows: V) -> some View {
        switch kind {
        case "floorBF":
            rows.modifier(FloorGate(hot: hot, kind: .disabled)).modifier(FloorLeaf(hot: hot)).modifier(FloorGate(hot: hot, kind: .hit))
        case "floorBFd":
            rows.modifier(FloorGate(hot: hot, kind: .disabled)).modifier(FloorLeaf(hot: hot))
        case "floorBFh":
            rows.modifier(FloorLeaf(hot: hot)).modifier(FloorGate(hot: hot, kind: .hit))
        case "floorBFe":
            rows.modifier(FloorGate(hot: hot, kind: .env)).modifier(FloorLeaf(hot: hot))
        case "floorBWc":
            rows.modifier(FloorQuietLeaf(hot: hot))
        default:
            rows.modifier(FloorLeaf(hot: hot))
        }
    }
}

/// B2d, B23p, B23q: one more gesture on a pull page, attached after the page's own as the library attaches its pinch
/// after its pan (`PinchGestureAttach`), by name from 18 on.
struct FloorExtraGesture: ViewModifier {
    let kind: String

    func body(content: Content) -> some View {
        if kind == "floorB2d" {
            if #available(iOS 18.0, *), !CostFloor.forced {
                content.simultaneousGesture(SpatialEventGesture(coordinateSpace: .local).onChanged { _ in }.onEnded { _ in },
                                            name: "cost.floor.observer", isEnabled: false)
            } else {
                content.simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in }.onEnded { _ in }, including: .subviews)
            }
        } else {
            let on = kind == "floorB23p"
            if #available(iOS 18.0, *), !CostFloor.forced {
                content.simultaneousGesture(MagnifyGesture().onChanged { _ in }.onEnded { _ in }, name: "cost.floor.pinch", isEnabled: on)
            } else if #available(iOS 17.0, *) {
                content.simultaneousGesture(MagnifyGesture().onChanged { _ in }.onEnded { _ in }, including: on ? .all : .subviews)
            } else {
                content.simultaneousGesture(MagnificationGesture().onChanged { _ in }.onEnded { _ in }, including: on ? .all : .subviews)
            }
        }
    }
}

// MARK: The third set (design 2.11)

/// Hides its content from accessibility or leaves it as it is, decided once.
struct FloorAXHidden: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View {
        if on { content.accessibilityHidden(true) } else { content }
    }
}

@available(iOS 17.0, *)
struct FloorOffsetLeafO: ViewModifier {
    let hot: FloorHotO
    func body(content: Content) -> some View { content.offset(y: hot.y) }
}

struct FloorOffsetLeafC: ViewModifier {
    @ObservedObject var hot: FloorHotC
    func body(content: Content) -> some View { content.offset(y: hot.y) }
}

/// B1o's hot leaf: `FloorLeaf` with SwiftUI's own offset in the GeometryEffect's place.
struct FloorOffsetLeaf: ViewModifier {
    let hot: FloorHot
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let o = hot.o as? FloorHotO {
            content.modifier(FloorOffsetLeafO(hot: o))
        } else {
            content.modifier(FloorOffsetLeafC(hot: hot.c))
        }
    }
}

/// What stands between the rows and the screen on a page of the third set. `content` is the rows' placeholder and
/// neither `kind` nor `hot` changes, so this body runs once: the hot leaf below it is B1's own (`FloorLeaf`), or B1o's.
struct FloorVariant: ViewModifier {
    let kind: String
    let hot: FloorHot
    /// B1bc: the offset the layout knows, written at each lift.
    var committed: FloorHot? = nil

    func body(content: Content) -> some View {
        let _ = CostNotes.bump("floor.variant.body")
        switch kind {
        case "floorB1n": content.modifier(FloorLeaf(hot: hot))
        case "floorB1c": content.compositingGroup().modifier(FloorLeaf(hot: hot))
        case "floorB1k": content.modifier(FloorGroup()).clipped().modifier(FloorLeaf(hot: hot))
        case "floorB1g": content.modifier(FloorGroup()).compositingGroup().modifier(FloorLeaf(hot: hot))
        case "floorB1o": content.modifier(FloorGroup()).modifier(FloorOffsetLeaf(hot: hot))
        case "floorB1a": content.accessibilityHidden(true).modifier(FloorGroup()).modifier(FloorLeaf(hot: hot))
        case "floorB1s":
            content.modifier(FloorNamedSpace(name: "floor.space.content")).modifier(FloorNamedSpace(name: "floor.space.nested"))
                .modifier(FloorGroup()).modifier(FloorLeaf(hot: hot)).modifier(FloorNamedSpace(name: "floor.space.viewport"))
        case "floorB1i": content.modifier(FloorGroup()).modifier(FloorLeaf(hot: hot)).ignoresSafeArea(.all, edges: .vertical)
        case "floorB1x": content.modifier(FloorGroup()).modifier(FloorVisualLeaf(hot: hot))
        case "floorB1j":
            let _ = CostNotes.set("floor.safearea.consumed", "all edges")
            GeometryReader { geometry in
                content.modifier(FloorGroup()).modifier(FloorLeaf(hot: hot))
                    .padding(geometry.safeAreaInsets)
                    .ignoresSafeArea(.all, edges: .all)
            }
        case "floorB1b":
            let _ = CostNotes.set("floor.layout.blind", "ignoredByLayout")
            content.modifier(FloorGroup()).modifier(FloorBlindLeaf(hot: hot))
        case "floorB1y":
            let _ = CostNotes.set("floor.inert.scroll", "inside")
            ScrollView(.vertical, showsIndicators: false) { content.modifier(FloorGroup()).modifier(FloorLeaf(hot: hot)) }
                .modifier(FloorScrollOff())
        case "floorB1w":
            // 50 pt a row (`HeaderRow`): the scroll view is as tall as its content, so there is nothing to scroll.
            let count = Int(HeaderDemo.argument("-ZTronShortRows", "30")) ?? 30
            let _ = CostNotes.set("floor.inert.scroll", "moved \(count)")
            ScrollView(.vertical, showsIndicators: false) { content }
                .modifier(FloorScrollOff())
                .frame(height: CGFloat(count) * 50)
                .modifier(FloorGroup()).modifier(FloorLeaf(hot: hot))
        case "floorB1z":
            let count = Int(HeaderDemo.argument("-ZTronShortRows", "30")) ?? 30
            let _ = CostNotes.set("floor.inert.scroll", "nested \(count)")
            ScrollView(.vertical, showsIndicators: false) {
                ScrollView(.vertical, showsIndicators: false) { content }
                    .modifier(FloorScrollOff())
                    .frame(height: CGFloat(count) * 50)
                    .modifier(FloorGroup()).modifier(FloorLeaf(hot: hot))
            }
            .modifier(FloorScrollOff())
        case "floorB1bc":
            let _ = CostNotes.set("floor.layout.blind", "committed at the lift")
            content.modifier(FloorGroup()).modifier(FloorCommitLeaf(hot: hot, committed: committed ?? hot))
        case "floorB1zb", "floorB1zc":
            // B1z's structure; only the leaf that moves the inner scroll view differs.
            let count = Int(HeaderDemo.argument("-ZTronShortRows", "30")) ?? 30
            let commits = kind == "floorB1zc"
            let _ = CostNotes.set("floor.inert.scroll", "nested \(count)")
            let _ = CostNotes.set("floor.layout.blind", commits ? "committed at the lift" : "ignoredByLayout")
            ScrollView(.vertical, showsIndicators: false) {
                ScrollView(.vertical, showsIndicators: false) { content }
                    .modifier(FloorScrollOff())
                    .frame(height: CGFloat(count) * 50)
                    .modifier(FloorGroup())
                    .modifier(FloorBlindOrCommitLeaf(hot: hot, committed: commits ? (committed ?? hot) : nil))
            }
            .modifier(FloorScrollOff())
        case "floorB23L": content.modifier(FloorLibraryChain(hot: hot))
        default: content.modifier(FloorGroup()).modifier(FloorLeaf(hot: hot))
        }
    }
}

/// Where a page's rows are drawn after a lift, read from the layer tree 0.3 s later, outside the lift's own frames: the
/// least window y of a layer of a row's size (50 pt high, wider than 300 pt) and how many such layers there are. The
/// effect of B1b and of B1x is invisible to SwiftUI's own geometry, so a geometry reader could not say it.
@MainActor enum FloorDrawn {
    static let kinds: Set<String> = ["floorB1e", "floorB1i", "floorB1s", "floorB1x", "floorB1y", "floorB1w", "floorB1z",
                                     "floorB1j", "floorB1b", "floorB1bc", "floorB1zb", "floorB1zc", "floorB1ne"]
    private static var lifts = 0

    /// For a page with no gesture of its own (the library's): ask at every touch's end, through the meter.
    static func atEveryLift() { D100BusyMeter.shared.onUp = { FloorDrawn.lifted() } }

    static func lifted() {
        lifts += 1
        let lift = lifts
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000)
            var top = CGFloat.greatestFiniteMagnitude
            var count = 0
            // Layers of a row's width that are taller than a row and shorter than a page: a row's background that
            // reaches into the safe area (the first row of a page whose rows read it is one, 109 pt at rest).
            var tall = 0
            var tallest: CGFloat = 0
            func walk(_ layer: CALayer, in root: CALayer) {
                let bounds = layer.bounds
                if abs(bounds.height - 50) < 0.5, bounds.width > 300 {
                    top = min(top, layer.convert(bounds, to: root).minY)
                    count += 1
                } else if bounds.width > 300, bounds.height > 50.5, bounds.height < 400 {
                    tall += 1
                    tallest = max(tallest, bounds.height)
                }
                for sub in layer.sublayers ?? [] { walk(sub, in: root) }
            }
            for scene in UIApplication.shared.connectedScenes {
                for window in (scene as? UIWindowScene)?.windows ?? [] { walk(window.layer, in: window.layer) }
            }
            let rows = count == 0 ? "none" : "\(Int(top.rounded())) of \(count)"
            CostNotes.set("floor.drawn.y\(lift)", tall == 0 ? rows : "\(rows) tall \(Int(tallest.rounded()))x\(tall)")
        }
    }
}

// MARK: The fourth set (design 2.12, 2.13)

/// B1e's row: `HeaderRow` with a background that does not read the safe area. The style overload the demo's rows use
/// ignores every safe-area edge by default, so each row resolves the safe area through the moving transform.
struct FloorPlainRow: View {
    let index: Int
    var body: some View {
        Text("Row \(index)")
            .frame(maxWidth: .infinity, minHeight: 50, maxHeight: 50)
            .background(index % 2 == 0 ? Color.blue.opacity(0.12) : Color.green.opacity(0.12), ignoresSafeAreaEdges: [])
            .accessibilityIdentifier("header.row.\(index)")
    }
}

/// A named coordinate space, attached as the library attaches its own (`NamedSpaceModifier`).
struct FloorNamedSpace: ViewModifier {
    let name: String
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), !CostFloor.forced { content.coordinateSpace(.named(name)) } else { content.coordinateSpace(name: name) }
    }
}

@available(iOS 17.0, *)
struct FloorVisualLeafO: ViewModifier {
    let hot: FloorHotO
    func body(content: Content) -> some View {
        let y = hot.y
        content.visualEffect { effect, _ in effect.offset(y: y) }
    }
}

@available(iOS 17.0, *)
struct FloorBlindLeafO: ViewModifier {
    let hot: FloorHotO
    func body(content: Content) -> some View { content.modifier(FloorEffect(y: hot.y).ignoredByLayout()) }
}

struct FloorBlindLeafC: ViewModifier {
    @ObservedObject var hot: FloorHotC
    func body(content: Content) -> some View { content.modifier(FloorEffect(y: hot.y).ignoredByLayout()) }
}

@available(iOS 17.0, *)
struct FloorCommitLeafO: ViewModifier {
    let hot: FloorHotO
    let committed: FloorHotO
    func body(content: Content) -> some View {
        let base = committed.y
        content.modifier(FloorEffect(y: base)).modifier(FloorEffect(y: hot.y - base).ignoredByLayout())
    }
}

struct FloorCommitLeafC: ViewModifier {
    @ObservedObject var hot: FloorHotC
    @ObservedObject var committed: FloorHotC
    func body(content: Content) -> some View {
        let base = committed.y
        content.modifier(FloorEffect(y: base)).modifier(FloorEffect(y: hot.y - base).ignoredByLayout())
    }
}

/// B1bc's hot leaf: the part of the move the layout knows (`committed`, written at each lift) as B1's effect, and the
/// rest ignored by layout. While the finger is down only the second changes; at the lift both do, in one update, and
/// what is drawn stays where it was.
struct FloorCommitLeaf: ViewModifier {
    let hot: FloorHot
    let committed: FloorHot
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let o = hot.o as? FloorHotO, let c = committed.o as? FloorHotO {
            content.modifier(FloorCommitLeafO(hot: o, committed: c))
        } else {
            content.modifier(FloorCommitLeafC(hot: hot.c, committed: committed.c))
        }
    }
}

/// B1zb's and B1zc's hot leaf: the blind one, or the one that commits at the lift.
struct FloorBlindOrCommitLeaf: ViewModifier {
    let hot: FloorHot
    let committed: FloorHot?
    func body(content: Content) -> some View {
        if let committed {
            content.modifier(FloorCommitLeaf(hot: hot, committed: committed))
        } else {
            content.modifier(FloorBlindLeaf(hot: hot))
        }
    }
}

/// The scroller's frame for the UI test on a page that holds a UIKit scroll view taller than the screen directly: the
/// test drags from 85 % of the frame XCUI reports for "short.scroller", and on 17.5 B1w's page got a press and a
/// release at one point (no move events, design 2.20). A clear element of the page's own size carries the identifier
/// there, and the page's own container does not.
struct FloorScrollerMark: View {
    static let kinds: Set<String> = ["floorB1w", "floorZs", "floorZsa"]
    var body: some View {
        let _ = CostNotes.set("floor.scroller.mark", "clear element")
        Color.clear
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("scroller")
            .accessibilityIdentifier("short.scroller")
    }
}

/// The eighth set's content for the library: the rows inside a native `ScrollView` that cannot scroll and is as tall
/// as they are (50 pt a row), so that whatever moves it moves one platform view.
struct FloorInertRows: View {
    let rows: Int
    var plain = false
    var hidden = false
    var body: some View {
        let _ = CostNotes.set("floor.inert.scroll", "library \(rows)\(hidden ? " hidden" : "")")
        let _ = FloorDrawn.atEveryLift()
        ScrollView(.vertical, showsIndicators: false) {
            if hidden {
                FloorRows(count: rows, plain: plain).accessibilityHidden(true)
            } else {
                FloorRows(count: rows, plain: plain)
            }
        }
        .modifier(FloorScrollOff())
        .frame(height: CGFloat(rows) * 50)
    }
}

/// A page inside a native `ScrollView` that cannot scroll and has the page's own size: what it holds meets no safe
/// area (B1z's outer scroll view, around a whole page).
struct FloorShielded<Page: View>: View {
    @ViewBuilder let page: () -> Page
    var body: some View {
        let _ = CostNotes.set("floor.shield.scroll", "outer")
        GeometryReader { geometry in
            ScrollView(.vertical, showsIndicators: false) {
                page().frame(width: geometry.size.width, height: geometry.size.height)
            }
            .modifier(FloorScrollOff())
        }
    }
}

/// B1b's hot leaf: `FloorLeaf` with its effect ignored by layout.
struct FloorBlindLeaf: ViewModifier {
    let hot: FloorHot
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let o = hot.o as? FloorHotO {
            content.modifier(FloorBlindLeafO(hot: o))
        } else {
            content.modifier(FloorBlindLeafC(hot: hot.c))
        }
    }
}

/// B1x's hot leaf: the offset as a visual effect (17+; before, and with every fallback forced, B1o's offset).
struct FloorVisualLeaf: ViewModifier {
    let hot: FloorHot
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let o = hot.o as? FloorHotO {
            content.modifier(FloorVisualLeafO(hot: o))
        } else {
            content.modifier(FloorOffsetLeafC(hot: hot.c))
        }
    }
}

/// The library's `ScrollContentLayout` for a vertical view: takes the proposal, places the content at the top-leading
/// corner at its own height.
@available(iOS 16.0, *)
struct FloorContentLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 0, height: proposal.height ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let p = ProposedViewSize(width: bounds.width, height: nil)
        for sub in subviews { sub.place(at: bounds.origin, anchor: .topLeading, proposal: p) }
    }
}

struct FloorLayoutHost: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *), !CostFloor.forced {
            FloorContentLayout { content }
        } else {
            Color.clear.overlay(alignment: .topLeading) { content.fixedSize(horizontal: false, vertical: true) }
        }
    }
}

/// The library's `ContentSizeKey`.
struct FloorSizeKey: PreferenceKey {
    static let defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let n = nextValue()
        if n != .zero { value = n }
    }
}

private struct FloorEnvA: EnvironmentKey { static let defaultValue = 0 }
private struct FloorEnvB: EnvironmentKey { static let defaultValue = 0 }
extension EnvironmentValues {
    var floorA: Int {
        get { self[FloorEnvA.self] }
        set { self[FloorEnvA.self] = newValue }
    }
    var floorB: Int {
        get { self[FloorEnvB.self] }
        set { self[FloorEnvB.self] = newValue }
    }
}

/// The library's shape shift at rest: a second geometry effect above the content's, the identity.
nonisolated struct FloorShiftEffect: GeometryEffect {
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(.identity) }
}

/// The library's size measure (`ContentSizeMeasure`): a transaction hook directly around the content, then the size
/// reported by `onGeometryChange` (16+) or a background reader and a preference.
struct FloorSizeMeasure: ViewModifier {
    func body(content: Content) -> some View {
        let hooked = content.transaction { _ in CostNotes.bump("floor.chain.tx") }
        if #available(iOS 16.0, *), !CostFloor.forced {
            hooked.onGeometryChange(for: CGSize.self, of: { $0.size }, action: { _ in CostNotes.bump("floor.chain.size") })
        } else {
            hooked
                .background(GeometryReader { Color.clear.preference(key: FloorSizeKey.self, value: $0.size) })
                .onPreferenceChange(FloorSizeKey.self) { _ in CostNotes.bump("floor.chain.size") }
        }
    }
}

/// B23L: what stands between the library's rows and the screen and does not change during a drag, in the library's
/// order (`ZTronScrollView.body`: the backdrop's and the overlays' slots, two environment values, the size measure
/// with its transaction hook, two named spaces, the header's reserve, the layout host; `TransformHost.body`: the layer
/// group, `.disabled`, the content effect, the shape shift, the completion observer's transaction hook, hit-testing;
/// then the viewport's named space and the safe area). No library code, and nothing here is evaluated per frame but
/// the effect's leaf: the library's own per-frame bodies and its state are what this page does not have.
struct FloorLibraryChain: ViewModifier {
    let hot: FloorHot

    func body(content: Content) -> some View {
        let _ = CostNotes.bump("floor.chain.body")
        content
            .background { Color.clear }
            .overlay(alignment: .topLeading) { EmptyView() }
            .environment(\.floorA, 1)
            .environment(\.floorB, 2)
            .modifier(FloorSizeMeasure())
            .modifier(FloorNamedSpace(name: "floor.space.content"))
            .modifier(FloorNamedSpace(name: "floor.space.nested"))
            .padding(.bottom, 0)
            .modifier(FloorLayoutHost())
            .modifier(FloorGroup())
            .disabled(false)
            .modifier(FloorLeaf(hot: hot))
            .modifier(FloorShiftEffect())
            .transaction { _ in CostNotes.bump("floor.chain.tx") }
            .allowsHitTesting(true)
            .modifier(FloorNamedSpace(name: "floor.space.viewport"))
            .ignoresSafeArea(.all, edges: .vertical)
    }
}

// MARK: B23M: the chain by mask

/// One wrapper of the masked chain: applied when its bit is set in `CostFloor.chainMask`.
struct FloorMasked<M: ViewModifier>: ViewModifier {
    let bit: Int
    let modifier: M
    func body(content: Content) -> some View {
        if CostFloor.chainMask & (1 << bit) != 0 { content.modifier(modifier) } else { content }
    }
}

extension View {
    func floorMasked<M: ViewModifier>(_ bit: Int, _ modifier: M) -> some View { self.modifier(FloorMasked(bit: bit, modifier: modifier)) }
}

struct FloorSlots: ViewModifier {
    func body(content: Content) -> some View {
        content.background { Color.clear }.overlay(alignment: .topLeading) { EmptyView() }
    }
}

struct FloorEnvPair: ViewModifier {
    func body(content: Content) -> some View { content.environment(\.floorA, 1).environment(\.floorB, 2) }
}

struct FloorTxHook: ViewModifier {
    func body(content: Content) -> some View { content.transaction { _ in CostNotes.bump("floor.chain.tx") } }
}

struct FloorSizeReport: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *), !CostFloor.forced {
            content.onGeometryChange(for: CGSize.self, of: { $0.size }, action: { _ in CostNotes.bump("floor.chain.size") })
        } else {
            content
                .background(GeometryReader { Color.clear.preference(key: FloorSizeKey.self, value: $0.size) })
                .onPreferenceChange(FloorSizeKey.self) { _ in CostNotes.bump("floor.chain.size") }
        }
    }
}

struct FloorInnerSpaces: ViewModifier {
    func body(content: Content) -> some View {
        content.modifier(FloorNamedSpace(name: "floor.space.content")).modifier(FloorNamedSpace(name: "floor.space.nested"))
    }
}

struct FloorReserve: ViewModifier {
    func body(content: Content) -> some View { content.padding(.bottom, 0) }
}

struct FloorDisabledOff: ViewModifier {
    func body(content: Content) -> some View { content.disabled(false) }
}

struct FloorHitOn: ViewModifier {
    func body(content: Content) -> some View { content.allowsHitTesting(true) }
}

struct FloorSafe: ViewModifier {
    func body(content: Content) -> some View { content.ignoresSafeArea(.all, edges: .vertical) }
}

/// B23M: `FloorLibraryChain` with each wrapper behind a bit of `-ZTronCostChainMask`, in the same order:
/// 0 the backdrop's and the overlays' slots, 1 the two environment values, 2 the size measure's transaction hook,
/// 3 its size report, 4 the two inner named spaces, 5 the header's reserve, 6 the layout host, 7 `.disabled(false)`,
/// 8 the shape shift, 9 the completion observer's transaction hook, 10 `.allowsHitTesting(true)`, 11 the safe area,
/// 12 the viewport's named space. With every bit it must read as B23L (the control), with none as B23t.
struct FloorMaskedChain: ViewModifier {
    let hot: FloorHot

    func body(content: Content) -> some View {
        let _ = CostNotes.set("floor.chain.mask", String(CostFloor.chainMask))
        content
            .floorMasked(0, FloorSlots())
            .floorMasked(1, FloorEnvPair())
            .floorMasked(2, FloorTxHook())
            .floorMasked(3, FloorSizeReport())
            .floorMasked(4, FloorInnerSpaces())
            .floorMasked(5, FloorReserve())
            .floorMasked(6, FloorLayoutHost())
            .modifier(FloorGroup())
            .floorMasked(7, FloorDisabledOff())
            .modifier(FloorLeaf(hot: hot))
            .floorMasked(8, FloorShiftEffect())
            .floorMasked(9, FloorTxHook())
            .floorMasked(10, FloorHitOn())
            .floorMasked(12, FloorNamedSpace(name: "floor.space.viewport"))
            .floorMasked(11, FloorSafe())
    }
}

// MARK: B1u (the third set): the rows hosted in a UIKit view, moved by its layer and never by SwiftUI

/// Where B1u's gesture writes. No SwiftUI view reads it: a frame of the pull is the gesture and one layer transform.
@MainActor final class FloorMover {
    weak var target: UIView?
    /// B1ul: the move is made on the target's layer, so UIKit tells nobody that the view moved (a view's geometry
    /// observers hear of `transform`, not of its layer's) and the hosted SwiftUI graph is not invalidated.
    var layerOnly = false
    /// BN: the scroll reader's move (the anchor's fraction of the scrollable range) and that range.
    var scroll: ((CGFloat) -> Void)?
    var range: CGFloat = 0
    /// BN: every UIKit scroll view of the app's windows (the page's own, and any a screen below it left in the
    /// hierarchy), read at each lift only: where the content really is.
    private var scrolled: [() -> UIScrollView?] = []
    private var lifts = 0
    /// BNp: the order, per display frame, of a move (G), UIKit's offset changing (S) and the end of the run-loop turn
    /// the move was made in (C: a before-waiting observer placed after Core Animation's own, so the turn's implicit
    /// transaction is committed by then). A frame ends at the meter's display-link tick. `GSC`: the offset changed in the
    /// gesture's own turn, so the move is in that turn's commit. `GCS`: it changed in a later turn of the same display
    /// frame. `GC` and then a frame that starts with `S`: it changed a display frame late.
    /// (NOTE flush.<string>=<frames>, `FloorProbe`.)
    var probing = false
    private var observations: [NSKeyValueObservation] = []
    private var turnOpen = false
    private var turnObserver: CFRunLoopObserver?

    func move(to y: CGFloat) {
        CostNotes.bump("floor.move")
        if let scroll {
            guard range > 0 else { return }
            if probing {
                FloorProbe.mark("G")
                turnOpen = true
            }
            scroll(min(max(-y / range, 0), 1))
        } else if layerOnly {
            target?.layer.setAffineTransform(CGAffineTransform(translationX: 0, y: y))
        } else {
            target?.transform = CGAffineTransform(translationX: 0, y: y)
        }
    }

    /// BN: where the pull left the content (NOTE floor.scroll.y<lift>), so that a page whose content never moved
    /// cannot pass for a cheap one.
    func lifted() {
        guard scroll != nil else { return }
        lifts += 1
        let offsets = scrolled.map { $0().map { String(Int($0.contentOffset.y.rounded())) } ?? "gone" }
        CostNotes.set("floor.scroll.y\(lifts)", offsets.isEmpty ? "none" : offsets.joined(separator: "/"))
    }

    /// BN: the scroll views, looked up once after the page appeared (never during a gesture).
    func find() {
        var found: [() -> UIScrollView?] = []
        func walk(_ view: UIView) {
            if let s = view as? UIScrollView { found.append { [weak s] in s } }
            for sub in view.subviews { walk(sub) }
        }
        for scene in UIApplication.shared.connectedScenes {
            for window in (scene as? UIWindowScene)?.windows ?? [] { walk(window) }
        }
        scrolled = found
        CostNotes.set("floor.scroll.found", String(found.count))
        if probing {
            observations = found.compactMap { $0() }.map { view in
                view.observe(\.contentOffset, options: [.old, .new]) { _, change in
                    if change.oldValue != change.newValue { FloorProbe.mark("S") }
                }
            }
            // Core Animation commits the implicit transaction from a before-waiting observer of order 2 000 000.
            let o = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, 2_000_001) { [weak self] _, _ in
                MainActor.assumeIsolated {
                    guard let self, self.turnOpen else { return }
                    self.turnOpen = false
                    FloorProbe.mark("C")
                }
            }
            if let o {
                CFRunLoopAddObserver(CFRunLoopGetMain(), o, .commonModes)
                turnObserver = o
            }
        }
    }
}

/// The rows in a hosting controller of their own (without a safe area: a moved hosting view must not lay its root out
/// again as it crosses the window's insets), at their fitting height, inside a view that clips them to the scroller's frame.
final class FloorHostController: UIViewController {
    private let host: UIHostingController<FloorRows>
    private let mover: FloorMover
    private var fitted = CGSize.zero

    init(rows: Int, mover: FloorMover, plain: Bool = false) {
        host = UIHostingController(rootView: FloorRows(count: rows, plain: plain))
        self.mover = mover
        super.init(nibName: nil, bundle: nil)
        CostNotes.set("floor.uikit.move", (mover.layerOnly ? "layer" : "view") + (plain ? ", plain rows" : ""))
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("not from a nib") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.clipsToBounds = true
        if #available(iOS 16.4, *) { host.safeAreaRegions = [] }
        host.view.backgroundColor = .clear
        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)
        mover.target = host.view
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = view.bounds.width
        guard width > 0, width != fitted.width else { return }
        fitted = CGSize(width: width, height: host.sizeThatFits(in: CGSize(width: width, height: 1_000_000)).height)
        // Bounds and centre, not the frame: the view carries the pull's transform.
        host.view.bounds = CGRect(origin: .zero, size: fitted)
        host.view.center = CGPoint(x: fitted.width / 2, y: fitted.height / 2)
        CostNotes.set("floor.hosted.size", "\(Int(fitted.width))x\(Int(fitted.height))")
    }
}

// MARK: BN (the fifth set): the rows in a native ScrollView that never scrolls by itself, moved through a scroll reader

/// The rows in SwiftUI's own `ScrollView` with scrolling off, moved from the page's DragGesture by
/// `ScrollViewProxy.scrollTo` with a unit-point anchor on the whole content: an anchor at fraction f puts the content at
/// offset f * (content height - viewport height). Pure SwiftUI, and UIKit's scroll view does the move: no SwiftUI view
/// reads the pull. A measured bound for an offset inside the scrollable range at zoom 1, not a proposal: a scroll reader
/// cannot place content past an edge (the bounce) and nothing here zooms.
struct FloorScrolled: View {
    let rows: Int
    let mover: FloorMover
    /// BNp: with the probe of where a move lands (`FloorMover.probing`).
    var probing = false
    /// BNe: rows whose background does not read the safe area.
    var plain = false
    static let contentID = "floor.scrolled.content"

    var body: some View {
        let rows = rows, mover = mover, probing = probing, plain = plain
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                FloorRows(count: rows, plain: plain).id(FloorScrolled.contentID)
            }
            .modifier(FloorScrollOff())
            .background(GeometryReader { geometry in
                // Outside the scrolled content: read once, never per frame. The rows are 50 pt each (`HeaderRow`).
                Color.clear.onAppear {
                    mover.range = CGFloat(rows) * 50 - geometry.size.height
                    CostNotes.set("floor.scroll.range", String(Int(mover.range)))
                }
            })
            .onAppear {
                mover.scroll = { fraction in proxy.scrollTo(FloorScrolled.contentID, anchor: UnitPoint(x: 0.5, y: fraction)) }
                if probing {
                    mover.probing = true
                    D100BusyMeter.shared.onTick = { FloorProbe.tick() }
                }
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    mover.find()
                }
            }
        }
    }
}

/// BNs (18+): BN moved through a scroll position in place of the scroll reader. The move is a state write of this
/// view, so its body runs at every event; the rows' body does not (`floor.rows` stays 1).
@available(iOS 18.0, *)
struct FloorPositioned: View {
    let rows: Int
    let mover: FloorMover
    @State private var position = ScrollPosition(edge: .top)

    var body: some View {
        let rows = rows, mover = mover
        ScrollView(.vertical, showsIndicators: false) {
            FloorRows(count: rows)
        }
        .scrollPosition($position)
        .scrollDisabled(true)
        .background(GeometryReader { geometry in
            Color.clear.onAppear {
                mover.range = CGFloat(rows) * 50 - geometry.size.height
                CostNotes.set("floor.scroll.range", String(Int(mover.range)))
            }
        })
        .onAppear {
            CostNotes.set("floor.scroll.driver", "position")
            mover.scroll = { fraction in position.scrollTo(y: fraction * mover.range) }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 400_000_000)
                mover.find()
            }
        }
    }
}

struct FloorScrollOff: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) { content.scrollDisabled(true) } else { content }
    }
}

struct FloorHosted: UIViewControllerRepresentable {
    let rows: Int
    let mover: FloorMover
    /// B1ue: rows whose background does not read the safe area.
    var plain = false

    func makeUIViewController(context: Context) -> FloorHostController {
        FloorHostController(rows: rows, mover: mover, plain: plain)
    }
    func updateUIViewController(_ controller: FloorHostController, context: Context) {}
}
