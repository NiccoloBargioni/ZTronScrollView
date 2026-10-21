import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// Content built from several views (`ZTronScrollView { A; B }`, design MULTIVIEW-content, D44): one implicit VStack at the
// head of the chain, on both OS paths. The frames against SwiftUI's ScrollView are `ScrollLayoutParityTests`; this suite
// gates what the library does with the stack: one content space, one measured size, one overlay host, identity and S4.

/// Latest frame per probe instance; a probe's `@State` id tells instances apart.
final class ProbeLog {
    private var frames: [String: [UUID: CGRect]] = [:]
    private var order: [String: [UUID]] = [:]
    func record(_ key: String, _ id: UUID, _ r: CGRect) {
        if frames[key]?[id] == nil { order[key, default: []].append(id) }
        frames[key, default: [:]][id] = r
    }
    func instances(_ key: String) -> Int { frames[key]?.count ?? 0 }
    func rects(_ key: String) -> [CGRect] { (order[key] ?? []).compactMap { frames[key]?[$0] } }
}

private struct Probe: View {
    let key: String
    let log: ProbeLog
    var space: CoordinateSpace = .global
    @State private var id = UUID()
    var body: some View {
        GeometryReader { p -> Color in
            log.record(key, id, p.frame(in: space))
            return .clear
        }
    }
}

/// A = 120 × 300, B = 80 × 500, each probed in the content space.
private struct PairContent: View {
    let log: ProbeLog
    var body: some View {
        Color.red.frame(width: 120, height: 300).background(Probe(key: "A", log: log, space: ZTronCoordinateSpaces.content))
        Color.blue.frame(width: 80, height: 500).background(Probe(key: "B", log: log, space: ZTronCoordinateSpaces.content))
    }
}

private let axisSets: [(String, Axis.Set)] = [("v", .vertical), ("h", .horizontal), ("vh", [.horizontal, .vertical])]

@MainActor
final class AxesModel: ObservableObject { @Published var horizontal = false }

private struct ZTronAxisFlip: View {
    @ObservedObject var model: AxesModel
    let state: ZTronScrollState
    let counts: BodyCount
    var body: some View {
        ZTronScrollView(model.horizontal ? .horizontal : .vertical, state: state) {
            StatefulContent(counts: counts)
            Color.blue.frame(width: 50, height: 50)
        }
    }
}

@MainActor
@Suite(.serialized)
struct MultiViewContentTests {
    /// One content space, one measured size (the stack's), one scroll view (before D44 the iOS 15 path measured A alone,
    /// gave each element its own content space at the origin and overlapped them).
    @Test(arguments: OSPath.allCases) func severalViewsAreStackedInOneContentSpace(path: OSPath) {
        for (name, axes) in axisSets {
            let s = makeState(path), log = ProbeLog()
            let w = withOSPath(path) {
                host(ZTronScrollView(axes, state: s) { PairContent(log: log) }.background(Probe(key: "root", log: log)))
            }
            pump(0.15)
            #expect(log.instances("root") == 1, "\(name)")
            #expect(log.rects("A") == [CGRect(x: 0, y: 0, width: 120, height: 300)], "\(name): \(log.rects("A"))")
            #expect(log.rects("B") == [CGRect(x: 20, y: 308, width: 80, height: 500)], "\(name): \(log.rects("B"))")
            #expect(s.peek.metrics.contentSize == CGSize(width: 120, height: 808), "\(name): \(s.peek.metrics.contentSize)")
            _ = w
        }
    }

    @Test(arguments: OSPath.allCases) func topLevelForEachRowsAreStacked(path: OSPath) {
        let s = makeState(path), log = ProbeLog()
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) {
                ForEach(0..<3) { i in
                    Color.green.frame(width: 50, height: 40).background(Probe(key: "F\(i)", log: log, space: ZTronCoordinateSpaces.content))
                }
            })
        }
        pump(0.15)
        #expect((0..<3).map { log.rects("F\($0)").first?.minY } == [0, 48, 96])
        #expect(s.peek.metrics.contentSize == CGSize(width: 50, height: 136))
        _ = w
    }

    /// The content-integral overlay host is instantiated once and laid out over the whole stack (before D44: one host per
    /// element, each sized to its element).
    @Test(arguments: OSPath.allCases) func oneOverlayHostOverTheWholeContent(path: OSPath) {
        let s = makeState(path), log = ProbeLog()
        ZTronRenderCounters.reset()
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) { PairContent(log: log) }
                .scrollContentIntegralOverlay { Probe(key: "ov", log: log, space: ZTronCoordinateSpaces.content) })
        }
        pump(0.2)
        #expect(log.instances("ov") == 1)
        #expect(log.rects("ov") == [CGRect(x: 0, y: 0, width: 120, height: 808)])
        #expect(ZTronRenderCounters.value("contentOverlay.host.body") == 1)
        _ = w
    }

    /// Empty content keeps the scroll view, as SwiftUI's ScrollView does: an empty stack, a zero content size, and a zero
    /// width (the axis it does not scroll takes the content's size, D45; native 0 × 138 on 17.5 and 27.0).
    @Test(arguments: OSPath.allCases) func emptyContentKeepsTheScrollView(path: OSPath) {
        let s = makeState(path), log = ProbeLog()
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) { if log.instances("x") < 0 { Color.red } }
                .background(Probe(key: "root", log: log)))
        }
        pump(0.15)
        #expect(log.instances("root") == 1)
        #expect(s.peek.metrics.viewportSize == CGSize(width: 0, height: 200))
        #expect(s.peek.metrics.contentSize.height == 0)
        _ = w
    }

    /// The stack's type does not depend on the axes: content `@State` survives an axis flip, as in SwiftUI's ScrollView.
    @Test(arguments: OSPath.allCases) func axisFlipKeepsContentState(path: OSPath) {
        let s = makeState(path), counts = BodyCount(), model = AxesModel()
        let w = withOSPath(path) { host(ZTronAxisFlip(model: model, state: s, counts: counts)) }
        withOSPath(path) { model.horizontal = true; pump(0.15); model.horizontal = false; pump(0.15) }
        #expect(counts.ids.count == 1 && counts.appears == 1)
        _ = w
    }

    /// A stack around one view changes no size (the stack is always applied, D44).
    @Test(arguments: OSPath.allCases) func aOneChildStackIsLayoutNeutral(path: OSPath) {
        func sizes<V: View>(_ name: String, _ axes: Axis.Set, _ v: @escaping () -> V) {
            var out: [String] = []
            for wrap in ["none", "VStack", "HStack", "ZStack"] {
                let s = makeState(path)
                let w = withOSPath(path) {
                    host(ZTronScrollView(axes, state: s) {
                        switch wrap {
                        case "VStack": VStack { v() }
                        case "HStack": HStack { v() }
                        case "ZStack": ZStack { v() }
                        default: v()
                        }
                    })
                }
                pump(0.1)
                out.append("\(wrap)=\(s.peek.metrics.contentSize)")
                _ = w
            }
            #expect(Set(out.map { $0.split(separator: "=")[1] }).count == 1, "\(name): \(out)")
        }
        sizes("color.v", .vertical) { Color.red }
        sizes("color1000.v", .vertical) { Color.red.frame(height: 1000) }
        sizes("color1000.h", .horizontal) { Color.red.frame(width: 1000) }
        sizes("maxInf.v", .vertical) { Color.red.frame(maxWidth: .infinity, maxHeight: .infinity) }
        sizes("text.v", .vertical) { Text("Hello, world. A longer line that wraps inside two hundred points.") }
        sizes("geometryReader.v", .vertical) { GeometryReader { _ in Color.red } }
        sizes("lazyVStack.v", .vertical) { LazyVStack { ForEach(0..<20) { _ in Color.red.frame(height: 50) } } }
        sizes("image.vh", [.horizontal, .vertical]) { Color.red.frame(width: 600, height: 900) }
    }

    /// S4 with several views: no content body during motion, none of a child when its sibling resizes, one identity; the
    /// sibling's resize reaches the measured size on both paths.
    @Test(arguments: OSPath.allCases) func severalViewsKeepTheRenderContract(path: OSPath) {
        let s = makeState(path), counts = BodyCount(), model = TallModel()
        let w = withOSPath(path) { host(SiblingResizeParent(model: model, state: s, counts: counts)) }
        pump(0.1)
        let base = counts.bodies
        #expect(s.peek.metrics.contentSize.height == 1108)
        for y in stride(from: 10.0, through: 200.0, by: 20) { s.track(offset: CGPoint(x: 0, y: y), zoom: 1 + y / 400); pump(0.03) }
        pump(0.1)
        #expect(counts.bodies == base, "motion")
        withOSPath(path) { model.tall = true; pump(0.15) }
        #expect(counts.bodies == base, "sibling resize")
        #expect(s.peek.metrics.contentSize.height == 1208)
        #expect(counts.ids.count == 1 && counts.appears == 1)
        _ = w
    }
}
