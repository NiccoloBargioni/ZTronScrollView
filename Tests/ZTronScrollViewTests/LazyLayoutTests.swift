import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// MARK: - R2 measurement (design M9 §11 R2, A6; resolution Q7 2026-11-03)
//
// A placement-only layout plus one size leaf per row, against SwiftUI's own `LazyVStack` in a `ScrollView`. Every case has
// its own row type (D43: a type SwiftUI has only just met can re-run once), and the numbers are meant to be read over
// fresh processes (`scripts/test.sh -only-testing:ZTronScrollViewTests/LazyR2Measurements`, 4 runs per OS). Each case
// prints one `R2|…` line to the test log.

@MainActor
enum R2Stats {
    static var bodies = 0
    static var appears = 0
    static var containerBodies = 0
    static var windowChanges = 0
    static var layoutPasses = 0
    static var transforms = 0
    static var actions = 0
    static var actionNanos: UInt64 = 0
    static var flushes = 0
    static var reports = 0
    static func reset() {
        bodies = 0; appears = 0; containerBodies = 0; windowChanges = 0; layoutPasses = 0
        transforms = 0; actions = 0; actionNanos = 0; flushes = 0; reports = 0
    }
}

enum R2Variant: String {
    /// Placement only, center anchor, `onGeometryChange` leaf (A6).
    case place
    /// Placement only, no size leaf (cost baseline for `place`).
    case placeNoMeasure
    /// Placement only, `onGeometryChange` applied to the row itself (no background leaf).
    case direct
    /// Placement reads `dimensions(in:)` for the alignment guide (Q7, Layout route).
    case guides
    /// Placement only, each row in `.frame(maxWidth: .infinity, alignment:)` (Q7, frame route).
    case frame
    /// iOS 15 path: ZStack + offset, background `GeometryReader` writing to the model.
    case fallback
}

enum R2TagNative {}
enum R2TagPlace {}
enum R2TagPlaceNoMeasure {}
enum R2TagGuides {}
enum R2TagFrame {}
enum R2TagFallback {}
enum R2TagNativeTiming {}
enum R2TagPlaceTiming {}
enum R2TagPlaceNoMeasureTiming {}
enum R2TagDirect {}
enum R2TagDirectTiming {}
enum R2TagFallbackTiming {}

struct R2Row<Tag>: View {
    let i: Int
    static func height(_ i: Int) -> CGFloat { 40 + CGFloat(i % 4) * 8 }
    var body: some View {
        let _ = R2Stats.bodies += 1
        Text("row \(i)")
            .frame(height: Self.height(i))
            .onAppear { R2Stats.appears += 1 }
    }
}

@MainActor
final class R2Box {
    var lengths: [CGFloat]
    var measured: [Bool]
    var positions: [CGFloat] = []
    var pending: [(Int, CGFloat)] = []
    var flushScheduled = false
    var onFlush: (() -> Void)?

    init(count: Int) {
        lengths = Array(repeating: 44, count: count)
        measured = Array(repeating: false, count: count)
        rebuild()
    }
    var total: CGFloat { positions.last ?? 0 }
    func rebuild() {
        var p: [CGFloat] = [0]
        p.reserveCapacity(lengths.count + 1)
        for l in lengths { p.append(p[p.count - 1] + l) }
        positions = p
    }
    func report(_ i: Int, _ h: CGFloat) {
        guard i < lengths.count, h != lengths[i] || !measured[i] else { return }
        R2Stats.reports += 1
        pending.append((i, h))
        guard !flushScheduled else { return }
        flushScheduled = true
        RunLoop.main.perform(inModes: [.common]) { MainActor.assumeIsolated { self.flush() } }
    }
    func flush() {
        flushScheduled = false
        guard !pending.isEmpty else { return }
        for (i, h) in pending { lengths[i] = h; measured[i] = true }
        pending.removeAll()
        rebuild()
        R2Stats.flushes += 1
        onFlush?()
    }
    func line(at p: CGFloat) -> Int {
        var lo = 0, hi = lengths.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if positions[mid + 1] <= p { lo = mid + 1 } else { hi = mid }
        }
        return min(lo, max(0, lengths.count - 1))
    }
    func range(_ w: R2Window) -> Range<Int> {
        guard w.last > w.first, !lengths.isEmpty, w.bucketLength > 0 else { return 0..<0 }
        let a = line(at: max(0, CGFloat(w.first) * w.bucketLength))
        let b = line(at: CGFloat(w.last) * w.bucketLength)
        return a..<(b + 1)
    }
}

struct R2Window: Equatable {
    var first: Int
    var last: Int
    var bucketLength: CGFloat
    static let empty = R2Window(first: 0, last: 0, bucketLength: 0)
    init(first: Int, last: Int, bucketLength: CGFloat) { self.first = first; self.last = last; self.bucketLength = bucketLength }
    init(visible r: CGRect, viewport: CGFloat) {
        guard viewport > 0 else { self = .empty; return }
        let u = viewport, bl = 0.5 * u
        first = Int(((r.minY - u) / bl).rounded(.down))
        last = first + 1 + Int(((r.height + 2 * u) / bl).rounded(.up))
        bucketLength = bl
    }
}

@available(iOS 16, *)
struct R2Layout: Layout {
    /// Line tops of the placed rows (from the model, computed in the container body) and the total length.
    let tops: [CGFloat]
    let total: CGFloat
    let guides: Bool
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 0, height: total)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        MainActor.assumeIsolated { R2Stats.layoutPasses += 1 }
        let p = ProposedViewSize(width: bounds.width, height: nil)
        for (k, s) in subviews.enumerated() where k < tops.count {
            let y = bounds.minY + tops[k]
            if guides {
                let d = s.dimensions(in: p)
                s.place(at: CGPoint(x: bounds.midX - d[HorizontalAlignment.center], y: y), anchor: .topLeading, proposal: p)
            } else {
                s.place(at: CGPoint(x: bounds.midX, y: y), anchor: .top, proposal: p)
            }
        }
    }
}

struct R2Measure: View {
    let i: Int
    let box: R2Box
    var body: some View {
        if #available(iOS 16, *) {
            Color.clear.onGeometryChange(for: CGFloat.self, of: { proxy in
                if Thread.isMainThread { MainActor.assumeIsolated { R2Stats.transforms += 1 } }
                return proxy.size.height
            }, action: { h in
                MainActor.assumeIsolated {
                    let t0 = DispatchTime.now().uptimeNanoseconds
                    R2Stats.actions += 1
                    box.report(i, h)
                    R2Stats.actionNanos += DispatchTime.now().uptimeNanoseconds - t0
                }
            })
        }
    }
}

struct R2FallbackMeasure: View {
    let i: Int
    let box: R2Box
    var body: some View {
        GeometryReader { proxy in
            let _ = MainActor.assumeIsolated {
                R2Stats.transforms += 1
                box.report(i, proxy.size.height)
            }
            Color.clear
        }
    }
}

struct R2Container<Tag>: View {
    let box: R2Box
    let state: ZTronScrollState
    let variant: R2Variant
    @State private var window = R2Window.empty
    @State private var version = 0

    var body: some View {
        let _ = R2Stats.containerBodies += 1
        let range = box.range(window)
        rows(range)
            .background(ReaderProbe(state: state, transform: { g in
                R2Window(visible: g.visibleRect, viewport: g.containerSize.height)
            }) { new in
                if new != window { R2Stats.windowChanges += 1; window = new }
            })
            .onAppear { box.onFlush = { version &+= 1 } }
    }

    @ViewBuilder
    private func rows(_ range: Range<Int>) -> some View {
        if variant != .fallback, #available(iOS 16, *) {
            let _ = version
            R2Layout(tops: range.map { box.positions[$0] }, total: box.total, guides: variant == .guides) {
                ForEach(range, id: \.self) { i in
                    switch variant {
                    case .placeNoMeasure: R2Row<Tag>(i: i)
                    case .direct: R2Row<Tag>(i: i).onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { h in
                        MainActor.assumeIsolated { R2Stats.actions += 1; box.report(i, h) }
                    })
                    case .frame: R2Row<Tag>(i: i).background(R2Measure(i: i, box: box)).frame(maxWidth: .infinity, alignment: .center)
                    default: R2Row<Tag>(i: i).background(R2Measure(i: i, box: box))
                    }
                }
            }
        } else {
            ZStack(alignment: .top) {
                ForEach(range, id: \.self) { i in
                    R2Row<Tag>(i: i).background(R2FallbackMeasure(i: i, box: box))
                        .offset(y: box.positions[i])
                }
            }
            .frame(maxWidth: .infinity, minHeight: box.total, maxHeight: box.total, alignment: .top)
            .id(version == -1)   // never changes; keeps `version` a dependency so a flush re-places the rows
        }
    }
}

@MainActor
private func r2Host<V: View>(_ view: V) -> UIWindow {
    HostingViews.retireReleased()
    ScrollViewWindows.retireFinished()
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.rootViewController = UIHostingController(rootView: AnyView(view))
    HostingViews.track(window)
    window.makeKeyAndVisible()
    pump(0.3)
    ScrollViewWindows.keepIfScrolling(window)
    return window
}

@MainActor
private func r2ScrollView(in view: UIView) -> UIScrollView? {
    if let s = view as? UIScrollView { return s }
    for v in view.subviews { if let s = r2ScrollView(in: v) { return s } }
    return nil
}

@MainActor
@Suite(.serialized)
struct LazyR2Measurements {
    static let count = 200
    static let viewport: CGFloat = 844

    struct Result: CustomStringConvertible {
        var name: String
        var bodies = 0, entered = 0, containerBodies = 0, windowChanges = 0, layoutPasses = 0
        var transforms = 0, actions = 0, actionMicros = 0.0, flushes = 0
        var steadyTransforms = 0, steadyActions = 0, steadyBodies = 0, steadyWindowChanges = 0, reports = 0
        var hostFlushes = 0, hostReports = 0
        var reruns: Int { bodies - entered }
        var description: String {
            "R2|\(name)|bodies \(bodies)|entered \(entered)|reruns \(reruns)|containerBodies \(containerBodies)|windowChanges \(windowChanges)"
                + "|layoutPasses \(layoutPasses)|host flushes \(hostFlushes) reports \(hostReports)|reports \(reports)|flushes \(flushes)|transforms \(transforms)|actions \(actions)"
                + "|actionMicros \(String(format: "%.1f", actionMicros))|steady transforms \(steadyTransforms) actions \(steadyActions)"
                + " bodies \(steadyBodies) windowChanges \(steadyWindowChanges)"
        }
    }

    /// Scrolls one viewport in 8 frames, then 10 frames of 1 pt (steady, no window change).
    func run(name: String, scroll: (CGFloat) -> Void) -> Result {
        var r = Result(name: name)
        r.hostFlushes = R2Stats.flushes; r.hostReports = R2Stats.reports
        R2Stats.reset()
        for k in 1...8 { scroll(Self.viewport * CGFloat(k) / 8); pump(0.05) }
        pump(0.3)
        r.bodies = R2Stats.bodies; r.entered = R2Stats.appears; r.containerBodies = R2Stats.containerBodies
        r.windowChanges = R2Stats.windowChanges; r.layoutPasses = R2Stats.layoutPasses; r.flushes = R2Stats.flushes; r.reports = R2Stats.reports
        r.transforms = R2Stats.transforms; r.actions = R2Stats.actions; r.actionMicros = Double(R2Stats.actionNanos) / 1000
        scroll(Self.viewport * 1.25); pump(0.3)
        R2Stats.reset()
        for k in 1...10 { scroll(Self.viewport * 1.25 + CGFloat(k)); pump(0.03) }
        pump(0.2)
        r.steadyTransforms = R2Stats.transforms; r.steadyActions = R2Stats.actions; r.steadyBodies = R2Stats.bodies
        r.steadyWindowChanges = R2Stats.windowChanges
        print(r)
        return r
    }

    @Test func native() {
        let w = r2Host(ScrollView { LazyVStack(spacing: 0) { ForEach(0..<Self.count, id: \.self) { R2Row<R2TagNative>(i: $0) } } })
        defer { unhost(w) }
        let sv = r2ScrollView(in: w)
        #expect(sv != nil)
        let r = run(name: "native") { y in sv?.contentOffset = CGPoint(x: 0, y: y) }
        #expect(r.entered > 0)
    }

    func ours<Tag>(_ tag: Tag.Type, _ variant: R2Variant, path: OSPath = .preferred) -> Result {
        R2Stats.reset()
        let s = makeState(path)
        let box = R2Box(count: Self.count)
        let w = withOSPath(path) {
            r2Host(ZTronScrollView(.vertical, state: s) { R2Container<Tag>(box: box, state: s, variant: variant) })
        }
        defer { unhost(w) }
        return withOSPath(path) {
            run(name: "\(variant.rawValue)-\(path)") { y in s.track(offset: CGPoint(x: 0, y: y), zoom: 1) }
        }
    }

    @Test func place() { let r = ours(R2TagPlace.self, .place); #expect(r.entered > 0) }
    @Test func placeNoMeasure() { let r = ours(R2TagPlaceNoMeasure.self, .placeNoMeasure); #expect(r.entered > 0) }
    @Test func direct() { let r = ours(R2TagDirect.self, .direct); #expect(r.entered > 0) }
    @Test func guides() { let r = ours(R2TagGuides.self, .guides); #expect(r.entered > 0) }
    @Test func frame() { let r = ours(R2TagFrame.self, .frame); #expect(r.entered > 0) }
    @Test func fallback() { let r = ours(R2TagFallback.self, .fallback, path: .forcedFallback); #expect(r.entered > 0) }

    /// Update cost per window change: 40 half-viewport steps through 2000 rows, each step's synchronous update timed
    /// (`layoutIfNeeded` until the probe's write has landed), with and without the size leaves.
    func timing<Tag>(_ tag: Tag.Type, _ variant: R2Variant?, path: OSPath = .preferred) -> (median: Double, p90: Double, actionMicros: Double, windowChanges: Int) {
        withOSPath(path) { timingBody(tag, variant) }
    }
    func timingBody<Tag>(_ tag: Tag.Type, _ variant: R2Variant?) -> (median: Double, p90: Double, actionMicros: Double, windowChanges: Int) {
        let s = ZTronScrollState()
        let box = R2Box(count: 4000)
        let w: UIWindow
        if let variant {
            w = r2Host(ZTronScrollView(.vertical, state: s) { R2Container<Tag>(box: box, state: s, variant: variant) })
        } else {
            w = r2Host(ScrollView { LazyVStack(spacing: 0) { ForEach(0..<4000, id: \.self) { R2Row<Tag>(i: $0) } } })
        }
        defer { unhost(w) }
        let sv = variant == nil ? r2ScrollView(in: w) : nil
        let host = w.rootViewController!.view!
        var samples: [Double] = []
        R2Stats.reset()
        for k in 1...80 {
            let y = Self.viewport * CGFloat(k) / 2
            let t0 = DispatchTime.now().uptimeNanoseconds
            if let sv { sv.contentOffset = CGPoint(x: 0, y: y) } else { s.track(offset: CGPoint(x: 0, y: y), zoom: 1) }
            for _ in 0..<3 { host.setNeedsLayout(); host.layoutIfNeeded() }
            samples.append(Double(DispatchTime.now().uptimeNanoseconds - t0) / 1000)
            pump(0.05)
        }
        let sorted = samples.sorted()
        let r = (sorted[sorted.count / 2], sorted[Int(Double(sorted.count) * 0.9)], Double(R2Stats.actionNanos) / 1000 / 80,
                 R2Stats.windowChanges)
        print("R2|timing-\(variant?.rawValue ?? "native")|median µs \(String(format: "%.0f", r.0))|p90 µs \(String(format: "%.0f", r.1))"
              + "|action µs per step \(String(format: "%.1f", r.2))|windowChanges \(r.3)|actions \(R2Stats.actions)")
        return r
    }

    @Test func timingNative() { _ = timing(R2TagNativeTiming.self, nil) }
    @Test func timingPlace() { _ = timing(R2TagPlaceTiming.self, .place) }
    @Test func timingPlaceNoMeasure() { _ = timing(R2TagPlaceNoMeasureTiming.self, .placeNoMeasure) }
    @Test func timingDirect() { _ = timing(R2TagDirectTiming.self, .direct) }
    @Test func timingFallback() { _ = timing(R2TagFallbackTiming.self, .fallback, path: .forcedFallback) }
}
