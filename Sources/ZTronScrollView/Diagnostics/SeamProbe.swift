#if DEBUG
import SwiftUI
import Combine
import Observation

// TEMPORARY seam-mechanics probe (probe branch only, never merged): a thread-safe event log, cells written in the
// transaction of the library's measurement callbacks (never inside `unanimated`), and experimental header frames.
// Active only with the launch argument `-ZTronSeamMode <mode>`.

public enum ZTronSeamProbe {
    public enum Mode: String, Sendable {
        /// The library as is (plus probes).
        case baseline
        /// Q2: the header's frame (height, top padding) comes ONLY from `hdr`, written in setViewport's transaction.
        case animated
        /// Q3: as `animated`, and the leaf also reads the storage (invalidated by the unanimated commit); cell written after.
        case mixed
        /// Q3: as `mixed`, cell written BEFORE the commit.
        case mixedBefore
        /// Q4a: header overlay attached after the container's `.ignoresSafeArea`, no top padding (top0 by layout).
        case safeArea
        /// Q4b: `safeArea` + the header height from a Layout (proposal width: W / r, ideal height at W).
        case layout
        /// Q5: header frame from `hdr`, written `withTransaction(<the transaction of the update that changed the container>)`
        /// (captured by a `.transaction` closure on the container); an inset-only setViewport runs in it too.
        case replay
        /// Q5: `layout` + an inset-only setViewport replayed in the captured transaction.
        case layoutReplay
        /// Q3: `mixed` (the leaf also reads the storage, invalidated by the unanimated commit), the cell written AFTER the
        /// commit in the captured (animated) transaction.
        case mixedReplay
        /// Q3: as `mixedReplay`, the cell written BEFORE the commit.
        case mixedReplayBefore
        /// Q4 on iOS 15: `safeArea` + the header height from iOS 13 layout modifiers (`.aspectRatio(r, .fit)` for
        /// `.aspectRatio`, `.fixedSize(vertical:)` for `.fit`), no Layout protocol.
        case layoutModifiers
    }

    public static let isOn: Bool = ProcessInfo.processInfo.arguments.contains("-ZTronSeamMode")
    public static let mode: Mode = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronSeamMode"), i + 1 < a.count { return Mode(rawValue: a[i + 1]) ?? .baseline }
        return .baseline
    }()
    static var safePlacement: Bool { isOn && [.safeArea, .layout, .layoutReplay, .layoutModifiers].contains(mode) }
    static var layoutHeight: Bool { isOn && (mode == .layout || mode == .layoutReplay) }
    static var boxFrame: Bool {
        isOn && [.animated, .mixed, .mixedBefore, .replay, .mixedReplay, .mixedReplayBefore].contains(mode)
    }
    static var readsStorage: Bool { isOn && [.mixed, .mixedBefore, .mixedReplay, .mixedReplayBefore].contains(mode) }
    static var replays: Bool { isOn && (mode == .replay || mode == .layoutReplay) }

    /// The latest transaction seen by the container's `.transaction` closure (main), with its time.
    @MainActor static var captured: (t: Transaction, at: Double)?
    @MainActor static func capture(_ t: Transaction) {
        // Only animated transactions: the commit's own unanimated update follows the resize's within the same turn.
        guard t.animation != nil, !t.disablesAnimations else { return }
        captured = (t, now())
    }
    /// The captured transaction if it carries an animation and was seen within the last 50 ms (this update).
    @MainActor static var replayTransaction: Transaction? {
        guard let c = captured, c.t.animation != nil, !c.t.disablesAnimations, now() - c.at < 0.05 else { return nil }
        return c.t
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var lines: [String] = []
    nonisolated(unsafe) private static var seq = 0

    public static func now() -> Double { ProcessInfo.processInfo.systemUptime }

    /// One line: `seq  t  M|B  kind  fields`.
    public static func log(_ kind: String, _ fields: @autoclosure () -> String = "") {
        guard isOn else { return }
        let t = now()
        let main = Thread.isMainThread
        let f = fields()
        lock.lock()
        seq += 1
        lines.append("\(seq)\t\(String(format: "%.6f", t))\t\(main ? "M" : "B")\t\(kind)\t\(f)")
        lock.unlock()
    }

    public static func drain() -> [String] {
        lock.lock(); defer { lock.unlock() }
        let l = lines
        lines.removeAll()
        return l
    }

    /// Called (main) at every setViewport, before anything else: the demo starts its display-link recorder.
    nonisolated(unsafe) public static var onViewport: (@MainActor () -> Void)?

    public static func describe(_ t: Transaction) -> String {
        var a = "nil"
        if let anim = t.animation { a = String(String(describing: anim).prefix(140)).replacingOccurrences(of: "\t", with: " ") }
        return "anim=\(a) dis=\(t.disablesAnimations ? 1 : 0) cont=\(t.isContinuous ? 1 : 0)"
    }

    // MARK: Cells (written in the CURRENT transaction)

    @MainActor public static let vp = ZTronSeamCell(0.0)
    @MainActor public static let cs = ZTronSeamCell(0.0)
    @MainActor public static let fit = ZTronSeamCell(0.0)
    /// Positive control: written by the demo INSIDE its `withAnimation` (must show the animation and interpolate).
    @MainActor public static let ctl = ZTronSeamCell(0.0)
    @MainActor public static let hdr = ZTronSeamCell(SeamHeaderValues())
    @MainActor static var vpGen = 0
    @MainActor static var csGen = 0
    @MainActor static var fitGen = 0
}

public struct SeamHeaderValues: Equatable, Sendable {
    public var h: CGFloat = 0
    public var top0: CGFloat = 0
}

public final class ZTronSeamOOCell<Value: Equatable & Sendable>: ObservableObject {
    public let objectWillChange = ObservableObjectPublisher()
    public var value: Value
    init(_ v: Value) { value = v }
}

@available(iOS 17, *)
@MainActor
@Observable
public final class ZTronSeamObsCell<Value: Equatable & Sendable> {
    public var value: Value
    init(_ v: Value) { value = v }
}

/// An ObservableObject cell (fallback path) and an Observation cell (17+), written together.
@MainActor
public final class ZTronSeamCell<Value: Equatable & Sendable> {
    public let oo: ZTronSeamOOCell<Value>
    private let obsAny: Any?
    init(_ v: Value) {
        oo = ZTronSeamOOCell(v)
        if #available(iOS 17, *) { obsAny = ZTronSeamObsCell(v) } else { obsAny = nil }
    }
    @available(iOS 17, *) public var obs: ZTronSeamObsCell<Value> { obsAny as! ZTronSeamObsCell<Value> }
    public var peek: Value { oo.value }

    /// A plain write: whatever transaction is current (never `unanimated`).
    public func write(_ v: Value) {
        guard v != oo.value else { return }
        oo.objectWillChange.send()
        oo.value = v
        if #available(iOS 17, *) { obs.value = v }
    }
}

/// Relays one publisher to a leaf (fallback path).
public final class ZTronSeamRelay: ObservableObject {
    public let objectWillChange = ObservableObjectPublisher()
    private var c: AnyCancellable?
    public init() {}
    @MainActor public func subscribe(_ p: ObservableObjectPublisher) {
        guard c == nil else { return }
        c = p.sink { [weak self] in self?.objectWillChange.send() }
    }
}

/// Reports the size it is asked about at every evaluation (any thread).
struct SeamSizeProbe: GeometryEffect {
    let tag: String
    var animatableData: EmptyAnimatableData {
        get { EmptyAnimatableData() }
        set {}
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ZTronSeamProbe.log(tag, String(format: "w=%.3f h=%.3f", size.width, size.height))
        return ProjectionTransform()
    }
}

// MARK: State hooks

extension ZTronScrollState {
    func seamHeaderValues() -> SeamHeaderValues {
        let s = storage.snapshot()
        let m = s.metrics
        let h = HeaderMath.geometry(offset: s.targetOffset, zoom: s.targetZoom, metrics: m)?.height ?? 0
        return SeamHeaderValues(h: h, top0: HeaderMath.top0(m))
    }

    func seamWillSetViewport(_ v: ViewportMetrics) {
        guard ZTronSeamProbe.isOn else { return }
        ZTronSeamProbe.onViewport?()
        if ZTronSeamProbe.mode == .mixedBefore || ZTronSeamProbe.mode == .mixedReplayBefore {
            // Predicted values at rest (contentInset 0, no hold): top0 = safe.top, h = R at the new width.
            let old = storage.snapshot().metrics.header?.resting ?? 0
            let r = headerSpec?.resolve(width: v.size.width, natural: headerNatural, vertical: true)?.resting ?? old
            let values = SeamHeaderValues(h: r, top0: v.safeArea.top)
            if ZTronSeamProbe.mode == .mixedReplayBefore, let t = ZTronSeamProbe.replayTransaction {
                ZTronSeamProbe.log("replay.before", ZTronSeamProbe.describe(t))
                withTransaction(t) { ZTronSeamProbe.hdr.write(values) }
            } else {
                ZTronSeamProbe.hdr.write(values)
            }
        }
    }

    func seamDidSetViewport(_ v: ViewportMetrics) {
        guard ZTronSeamProbe.isOn else { return }
        ZTronSeamProbe.vpGen += 1
        let gen = ZTronSeamProbe.vpGen
        let m = storage.snapshot().metrics
        let hv = seamHeaderValues()
        ZTronSeamProbe.log("w.vp", String(format: "gen=%d size=%.2fx%.2f safeTop=%.2f aciTop=%.2f R=%.3f top0=%.2f h=%.3f open=%d ty=%.3f",
                                          gen, v.size.width, v.size.height, v.safeArea.top, m.adjustedContentInset.top,
                                          m.header?.resting ?? -1, hv.top0, hv.h, m.resize.isOpen ? 1 : 0,
                                          storage.snapshot().targetOffset.y))
        ZTronSeamProbe.vp.write(Double(gen))
        if ZTronSeamProbe.mode == .animated || ZTronSeamProbe.mode == .mixed { ZTronSeamProbe.hdr.write(hv) }
        if ZTronSeamProbe.mode == .replay || ZTronSeamProbe.mode == .mixedReplay {
            if let t = ZTronSeamProbe.replayTransaction {
                ZTronSeamProbe.log("replay", ZTronSeamProbe.describe(t))
                withTransaction(t) { ZTronSeamProbe.hdr.write(hv) }
            } else {
                ZTronSeamProbe.hdr.write(hv)
            }
        }
    }

    func seamDidSetContentSize(_ size: CGSize) {
        guard ZTronSeamProbe.isOn else { return }
        ZTronSeamProbe.csGen += 1
        ZTronSeamProbe.log("w.cs", String(format: "gen=%d size=%.2fx%.2f", ZTronSeamProbe.csGen, size.width, size.height))
        ZTronSeamProbe.cs.write(Double(ZTronSeamProbe.csGen))
    }

    func seamDidSetNatural(_ h: CGFloat) {
        guard ZTronSeamProbe.isOn else { return }
        ZTronSeamProbe.fitGen += 1
        let m = storage.snapshot().metrics
        ZTronSeamProbe.log("w.fit", String(format: "gen=%d natural=%.3f R=%.3f aciTop=%.2f", ZTronSeamProbe.fitGen, h,
                                           m.header?.resting ?? -1, m.adjustedContentInset.top))
        ZTronSeamProbe.fit.write(Double(ZTronSeamProbe.fitGen))
    }

    func seamHeaderMetricsChanged() {
        guard ZTronSeamProbe.boxFrame else { return }
        ZTronSeamProbe.hdr.write(seamHeaderValues())
    }
}

// MARK: Experimental header frames

/// Q2 / Q3: the frame values come from the `hdr` cell (written in the callback's transaction); `readsStorage` adds the
/// storage reads of the real leaf (metrics + target, written unanimated by the commit).
struct SeamBoxFrameModifier: ViewModifier {
    let state: ZTronScrollState
    let readsStorage: Bool
    @StateObject private var relay = ChannelRelay()
    @StateObject private var boxRelay = ZTronSeamRelay()

    func body(content: Content) -> some View {
        let forced = state.storage is ChannelStorage
        if let storage = state.storage as? ChannelStorage {
            boxRelay.subscribe(ZTronSeamProbe.hdr.oo.objectWillChange)
            if readsStorage { relay.subscribe(to: [.target, .metrics], of: storage) }
        }
        var v = ZTronSeamProbe.hdr.peek
        if !forced, #available(iOS 17, *) { v = ZTronSeamProbe.hdr.obs.value }   // tracked
        var sy: CGFloat = 0
        if readsStorage {
            let m = state.storage.metrics            // tracked on the Observation path
            sy = state.storage.targetOffset.y + m.adjustedContentInset.top
        }
        ZTronSeamProbe.log("b.hdr", String(format: "h=%.3f top0=%.2f stor=%.3f", v.h, v.top0, sy))
        return content
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: v.h, maxHeight: v.h, alignment: .top)
            .clipped()
            .modifier(SeamSizeProbe(tag: "fx.hdrH"))
            .padding(.top, v.top0)
            .modifier(SeamSizeProbe(tag: "fx.hdrB"))
            .transaction { t in ZTronSeamProbe.log("tx.hdr", ZTronSeamProbe.describe(t)) }
    }
}

/// Q4b: the header height from its proposal (16+): `.aspectRatio` W / r, `.fit` the ideal height at W, `.fixed` max;
/// plus the live delta `h − R` from the state (0 at rest).
@available(iOS 16, *)
struct SeamHeaderLayout: Layout {
    let size: ZTronHeaderSize?
    let delta: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 0
        var r: CGFloat = 0
        switch size {
        case let .aspectRatio(ratio, _)?: r = ratio > 0 ? w / ratio : 0
        case .fit?: r = subviews.first?.sizeThatFits(ProposedViewSize(width: w, height: nil)).height ?? 0
        case let .fixed(_, max)?: r = max
        case nil: r = 0
        }
        ZTronSeamProbe.log("L.hdr", String(format: "w=%.3f r=%.3f delta=%.3f", w, r, delta))
        return CGSize(width: w, height: Swift.max(0, r + delta))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size))
    }
}

/// The bottom edge of the header in screen space when the overlay respects the top safe area: a clear view behind the
/// header that ignores the top safe area spans from the screen top to the header's bottom edge.
struct SeamSafeBottomProbe: View {
    var body: some View {
        // Drawn (a clear color is culled from the display list and its effect never evaluates).
        Color.black.opacity(0.002)
            .modifier(SeamSizeProbe(tag: "fx.hdrB"))
            .ignoresSafeArea(.container, edges: .top)
            .allowsHitTesting(false)
    }
}
#endif
