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
// Counted for the meter's NOTE line: floor.rows (bodies of the rows' container: 1 = never re-evaluated), floor.tick,
// floor.effect.main / floor.effect.off (effect evaluations on and off the main thread).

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

@MainActor final class FloorHotC: ObservableObject { @Published var y: CGFloat = 0 }
@available(iOS 17.0, *) @MainActor @Observable final class FloorHotO { var y: CGFloat = 0 }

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
        VStack(spacing: 0) { ForEach(0..<count, id: \.self) { HeaderRow(index: $0) } }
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
