import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// docs/design/MULTIVIEW-content.md §1: how content built from several views (`ZTronScrollView { A; B }`) is laid out today,
// next to SwiftUI's `ScrollView { A; B }`, on both OS paths. Measurement: every test prints `MULTIVIEW|…` lines (grep the
// full test log) and asserts only what the design relies on. D42's builder turns it into the parity gate (design §4).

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
    func describe(_ key: String) -> String {
        "\(key)×\(instances(key))=" + rects(key).map { "(\(Int($0.minX)),\(Int($0.minY)) \(Int($0.width))x\(Int($0.height)))" }.joined()
    }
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

@MainActor
private func probed(_ v: some View, _ key: String, _ log: ProbeLog, content: Bool) -> some View {
    v.background(Probe(key: key, log: log))
        .background(Group { if content { Probe(key: key + ".content", log: log, space: ZTronCoordinateSpaces.content) } })
}

/// A = 120 × 300, B = 80 × 500: different sizes on both axes, so stacking, spacing and alignment show in the frames.
private struct PairContent: View {
    let log: ProbeLog
    var content = true
    var body: some View {
        probed(Color.red.frame(width: 120, height: 300), "A", log, content: content)
        probed(Color.blue.frame(width: 80, height: 500), "B", log, content: content)
    }
}

private func relation(_ log: ProbeLog) -> String {
    guard let a = log.rects("A").first, let b = log.rects("B").first else { return "B-A: missing" }
    return "B-A: dMinX=\(b.minX - a.minX) dMinY=\(b.minY - a.minY) gapX=\(b.minX - a.maxX) gapY=\(b.minY - a.maxY) "
        + "dMidX=\(b.midX - a.midX) dMidY=\(b.midY - a.midY)"
}

private let axisSets: [(String, Axis.Set)] = [("v", .vertical), ("h", .horizontal), ("vh", [.horizontal, .vertical])]

@MainActor
final class AxesModel: ObservableObject { @Published var horizontal = false }

private struct NativeAxisFlip: View {
    @ObservedObject var model: AxesModel
    let counts: BodyCount
    let pair: Bool
    var body: some View {
        ScrollView(model.horizontal ? .horizontal : .vertical) {
            StatefulContent(counts: counts)
            if pair { Color.blue.frame(width: 50, height: 50) }
        }
    }
}

private struct ZTronAxisFlip: View {
    @ObservedObject var model: AxesModel
    let state: ZTronScrollState
    let counts: BodyCount
    let pair: Bool
    var body: some View {
        ZTronScrollView(model.horizontal ? .horizontal : .vertical, state: state) {
            StatefulContent(counts: counts)
            if pair { Color.blue.frame(width: 50, height: 50) }
        }
    }
}

/// `SiblingResizeParent` of `ParentReevaluationTests` with the implicit stack written out (the proposed change).
private struct WrappedSiblingResizeParent: View {
    @ObservedObject var model: TallModel
    let state: ZTronScrollState
    let counts: BodyCount
    var body: some View {
        ZTronScrollView(.vertical, state: state) {
            VStack {
                StatefulContent(counts: counts)
                Color.blue.frame(height: model.tall ? 200 : 100)
            }
        }
    }
}

@MainActor
@Suite(.serialized)
struct MultiViewContentTests {
    // MARK: SwiftUI's ScrollView (the parity target)

    @Test func nativeScrollViewStacksItsChildren() {
        for (name, axes) in axisSets {
            let log = ProbeLog()
            let w = host(ScrollView(axes) { PairContent(log: log, content: false) }.background(Probe(key: "root", log: log)))
            pump(0.1)
            print("MULTIVIEW|native|\(name)|\(log.describe("root")) \(log.describe("A")) \(log.describe("B")) \(relation(log))")
            #expect(log.instances("root") == 1)
            _ = w
        }
        let log = ProbeLog()
        let w = host(ScrollView { ForEach(0..<3) { i in Color.green.frame(width: 50, height: 40).background(Probe(key: "F", log: log)) } })
        pump(0.1)
        print("MULTIVIEW|native|forEach|\(log.describe("F"))")
        _ = w
        let empty = ProbeLog()
        let we = host(ScrollView { if empty.instances("x") < 0 { Color.red } }.background(Probe(key: "root", log: empty)))
        pump(0.1)
        print("MULTIVIEW|native|empty|\(empty.describe("root"))")
        _ = we
    }

    @Test(arguments: [false, true]) func nativeAxisFlipAndContentState(pair: Bool) {
        let counts = BodyCount(), model = AxesModel()
        let w = host(NativeAxisFlip(model: model, counts: counts, pair: pair))
        model.horizontal = true; pump(0.15)
        model.horizontal = false; pump(0.15)
        print("MULTIVIEW|native|axisFlip pair=\(pair)|ids=\(counts.ids.count) appears=\(counts.appears)")
        _ = w
    }

    // MARK: ZTronScrollView today

    @Test(arguments: OSPath.allCases) func multiViewContentToday(path: OSPath) {
        for (name, axes) in axisSets {
            let s = makeState(path), log = ProbeLog()
            let w = withOSPath(path) {
                host(ZTronScrollView(axes, state: s) { PairContent(log: log) }.background(Probe(key: "root", log: log)))
            }
            pump(0.15)
            let m = s.peek.metrics
            print("MULTIVIEW|ztron|\(path)|\(name)|\(log.describe("root")) \(log.describe("A")) \(log.describe("B")) "
                  + "\(log.describe("A.content")) \(log.describe("B.content")) \(relation(log)) "
                  + "contentSize=\(m.contentSize) viewport=\(m.viewportSize)")
            _ = w
        }
    }

    /// A parent that stacks the scroll view shows how many viewports it contributes.
    @Test(arguments: OSPath.allCases) func multiViewContentInsideAVStack(path: OSPath) {
        let s = makeState(path), log = ProbeLog()
        let w = withOSPath(path) {
            host(VStack(spacing: 0) {
                ZTronScrollView(.vertical, state: s) { PairContent(log: log) }.background(Probe(key: "root", log: log))
            })
        }
        pump(0.15)
        print("MULTIVIEW|ztron|\(path)|inVStack|\(log.describe("root")) \(log.describe("A")) \(log.describe("B")) "
              + "viewport=\(s.peek.metrics.viewportSize) contentSize=\(s.peek.metrics.contentSize)")
        _ = w
    }

    /// The container's pieces (transform host, indicators, refresh overlay, frame clock, content-integral overlay host)
    /// counted for `{ A; B }` against the same views in one explicit stack.
    @Test(arguments: OSPath.allCases) func containerPiecesPerElement(path: OSPath) {
        for wrapped in [true, false] {
            let s = makeState(path), log = ProbeLog()
            ZTronRenderCounters.reset()
            let w = withOSPath(path) {
                host(Group {
                    if wrapped {
                        ZTronScrollView(.vertical, state: s) { VStack(spacing: 0) { PairContent(log: log) } }
                            .scrollContentIntegralOverlay { Probe(key: "ov", log: log, space: ZTronCoordinateSpaces.content) }
                    } else {
                        ZTronScrollView(.vertical, state: s) { PairContent(log: log) }
                            .scrollContentIntegralOverlay { Probe(key: "ov", log: log, space: ZTronCoordinateSpaces.content) }
                    }
                })
            }
            pump(0.2)
            let atHost = ["transformHost.body", "indicators.host.body", "refresh.host.body", "contentOverlay.host.body"]
                .map { "\($0)=\(ZTronRenderCounters.value($0))" }.joined(separator: " ")
            ZTronRenderCounters.reset()
            s.setContentOffset(CGPoint(x: 0, y: 300), animated: true)
            pump(1.2)
            print("MULTIVIEW|ztron|\(path)|pieces wrapped=\(wrapped)|atHost: \(atHost) | animatedScroll: "
                  + "clock.tick=\(ZTronRenderCounters.value("clock.tick")) clock.dupTick=\(ZTronRenderCounters.value("clock.dupTick")) "
                  + "transformHost.body=\(ZTronRenderCounters.value("transformHost.body")) | \(log.describe("ov")) "
                  + "contentSize=\(s.peek.metrics.contentSize) offset=\(s.contentOffset)")
            _ = w
        }
    }

    @Test(arguments: OSPath.allCases) func emptyContentToday(path: OSPath) {
        let s = makeState(path), log = ProbeLog()
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) { if log.instances("x") < 0 { Color.red } }
                .background(Probe(key: "root", log: log)))
        }
        pump(0.15)
        print("MULTIVIEW|ztron|\(path)|empty|\(log.describe("root")) viewport=\(s.peek.metrics.viewportSize)")
        _ = w
    }

    @Test(arguments: OSPath.allCases) func axisFlipAndContentStateToday(path: OSPath) {
        for pair in [false, true] {
            let s = makeState(path), counts = BodyCount(), model = AxesModel()
            let w = withOSPath(path) { host(ZTronAxisFlip(model: model, state: s, counts: counts, pair: pair)) }
            withOSPath(path) { model.horizontal = true; pump(0.15); model.horizontal = false; pump(0.15) }
            print("MULTIVIEW|ztron|\(path)|axisFlip pair=\(pair)|ids=\(counts.ids.count) appears=\(counts.appears)")
            _ = w
        }
    }

    // MARK: The proposed change, simulated with an explicit stack in the content

    /// Single-view content measures the same with and without a one-child stack around it (the "always apply" case).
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
            print("MULTIVIEW|ztron|\(path)|neutral|\(name)|" + out.joined(separator: " "))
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

    /// Multi-view content in an explicit stack: no content body during motion, one identity across a sibling resize.
    @Test(arguments: OSPath.allCases) func wrappedMultiViewKeepsTheRenderContract(path: OSPath) {
        let s = makeState(path), counts = BodyCount(), model = TallModel()
        let w = withOSPath(path) { host(WrappedSiblingResizeParent(model: model, state: s, counts: counts)) }
        pump(0.1)
        let base = counts.bodies
        let size0 = s.peek.metrics.contentSize
        ZTronRenderCounters.reset()
        for y in stride(from: 10.0, through: 200.0, by: 20) { s.track(offset: CGPoint(x: 0, y: y), zoom: 1 + y / 400); pump(0.03) }
        pump(0.1)
        let motionBodies = counts.bodies - base
        withOSPath(path) { model.tall = true; pump(0.15) }
        print("MULTIVIEW|ztron|\(path)|wrappedContract|motionBodies=\(motionBodies) "
              + "transformHost.body=\(ZTronRenderCounters.value("transformHost.body")) siblingResizeBodies=\(counts.bodies - base) "
              + "ids=\(counts.ids.count) appears=\(counts.appears) size \(size0) -> \(s.peek.metrics.contentSize)")
        #expect(motionBodies == 0)
        #expect(counts.ids.count == 1 && counts.appears == 1)
        _ = w
    }
}
