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
// `-ZTronCostRowControls 1` gives every floor page the size sweep's rows (a Button and a Toggle each), as the native page.
// Counted for the meter's NOTE line: floor.rows (bodies of the rows' container: 1 = never re-evaluated), floor.tick,
// floor.effect.main / floor.effect.off (effect evaluations on and off the main thread), floor.tap, floor.gate (bodies of
// the flag's leaves).

enum CostFloor {
    static let forced = ProcessInfo.processInfo.arguments.contains("-ZTronForceAllFallbacks")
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
    var body: some View {
        let _ = CostNotes.bump("floor.rows")
        VStack(spacing: 0) {
            // As the native page (harness/D.patch): -ZTronCostRowControls 1 = the size sweep's rows.
            if CostRows.controls {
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
    var body: some View {
        TimelineView(.animation(paused: !phase.ticking)) { ctx in
            Color.clear.costOnChange(of: ctx.date) { date in
                CostNotes.bump("floor.tick")
                let t = date.timeIntervalSince(phase.t0)
                hot.y = CostFloor.travel * CGFloat(CostFloor.spring(t))
                if t >= CostFloor.duration { phase.ticking = false }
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
    private let rows = Int(HeaderDemo.argument("-ZTronShortRows", "30")) ?? 30

    var body: some View {
        page
            .border(Color.gray)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("short.scroller")
            .padding(.horizontal, 6)
    }

    @ViewBuilder private var page: some View {
        switch kind {
        case "floorB4", "floorB5", "floorB6": motion
        case "floorB2": pull(observer: true, clock: false, probe: false)
        case "floorB3": pull(observer: false, clock: true, probe: false)
        case "floorB23": pull(observer: true, clock: true, probe: false)
        case "floorBP": pull(observer: false, clock: false, probe: true)
        case "floorB0g", "floorB0b": FloorNativePage(kind: kind, rows: rows)
        case "floorBW0", "floorBW1", "floorBW3", "floorBWc", "floorBF": FloorEdgePage(kind: kind, rows: rows)
        case "floorB2d": pull(observer: false, clock: true, probe: false).modifier(FloorExtraGesture(kind: kind))
        case "floorB23p", "floorB23q": pull(observer: true, clock: true, probe: false).modifier(FloorExtraGesture(kind: kind))
        default: pull(observer: false, clock: false, probe: false)
        }
    }

    /// The scroller's frame: fills the space a scroll view would, the content top-aligned and clipped.
    private func frame<V: View>(_ content: V) -> some View {
        Color.clear.overlay(alignment: .top) { content }.clipped().contentShape(Rectangle())
    }

    private func pull(observer: Bool, clock: Bool, probe: Bool) -> some View {
        let hot = hot, marker = marker, phase = phase
        let drag = DragGesture(minimumDistance: 10)
            .onChanged { value in
                if clock, !observer, !phase.ticking { phase.ticking = true }
                hot.y = phase.base + value.translation.height
                if probe { FloorProbe.gestureWrote(marker, hot.y) }
            }
            .onEnded { _ in
                phase.base = hot.y
                if clock, !observer { phase.ticking = false }
            }
        return frame(FloorRows(count: rows).modifier(FloorGroup()).modifier(FloorLeaf(hot: hot, tag: probe ? 1 : 0)))
            .overlay(alignment: .topLeading) {
                if probe { Color.red.frame(width: 4, height: 4).modifier(FloorLeaf(hot: marker, tag: 2)) }
            }
            .gesture(drag)
            .modifier(FloorObserver(on: observer, phase: clock ? phase : nil))
            .background { if clock { FloorClock(phase: phase) } }
            .onAppear { if probe { D100BusyMeter.shared.onTick = { FloorProbe.tick() } } }
    }

    private var motion: some View {
        let hot = hot, phase = phase, kind = kind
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
                } else {
                    ForEach(0..<rows, id: \.self) { i in
                        HeaderRow(index: i).onTapGesture { CostNotes.bump("floor.tap") }
                    }
                }
            }
        }
        .padding(.vertical, 1)
    }
}

/// What a leaf of the flag does with it.
enum FloorGateKind { case disabled, hit, mark }

struct FloorGateApply: ViewModifier {
    let kind: FloorGateKind
    let on: Bool
    func body(content: Content) -> some View {
        let _ = CostNotes.bump("floor.gate")
        switch kind {
        case .disabled: content.disabled(on)
        case .hit: content.allowsHitTesting(!on)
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

/// BW0, BW1, BW3, BWc, BF: B1 with the writes the library makes at a drag's edges.
struct FloorEdgePage: View {
    let kind: String
    let rows: Int
    @State private var hot = FloorHot()
    @State private var phase = FloorPhase()
    /// The library's `panActive`: set by the first update of the drag, reset by SwiftUI when the drag ends or is cancelled.
    @GestureState private var active = false

    var body: some View {
        let hot = hot, phase = phase, kind = kind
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
        return Color.clear.overlay(alignment: .top) { moved(FloorRows(count: rows).modifier(FloorGroup())) }
            .clipped().contentShape(Rectangle())
            .modifier(FloorGate(hot: hot, kind: .mark))
            .gesture(drag)
    }

    @ViewBuilder private func moved<V: View>(_ rows: V) -> some View {
        switch kind {
        case "floorBF":
            rows.modifier(FloorGate(hot: hot, kind: .disabled)).modifier(FloorLeaf(hot: hot)).modifier(FloorGate(hot: hot, kind: .hit))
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
