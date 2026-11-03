import SwiftUI
import Testing
@testable import ZTronScrollView

/// Design M9 §9 tests 1 and 3 (model side): prefix sums, `line(at:)`, window bucketing per zoom octave, insets never in
/// the window (A2), the cross-key LRU (A7), flush δ and estimate, data edits, sections and grid lines, lane resolution,
/// the provider queries and the flush offset rules' order (A4).
@MainActor
@Suite(.serialized)
struct LazyModelTests {
    func model(count: Int, spacing: CGFloat = 0, estimate: CGFloat? = nil, axis: Axis = .vertical,
               lanes: [LazyLaneSpec]? = nil, cross: CGFloat = 390) -> LazyLayoutModel {
        let m = LazyLayoutModel(axis: axis)
        m.schedulesFlush = false
        m.configure(spacing: spacing, lanes: lanes, estimate: estimate)
        m.setCrossLength(cross)
        m.sync(count: count) { AnyHashable($0) }
        return m
    }

    func report(_ m: LazyLayoutModel, _ lengths: [Int: CGFloat], cross: CGFloat = 390) {
        for (i, l) in lengths { m.report(AnyHashable(i), size: m.axis == .vertical ? CGSize(width: cross, height: l) : CGSize(width: l, height: cross)) }
    }

    // MARK: Test 1: prefix sums, line(at:), window

    @Test func prefixSumsIncludeSpacingButNotAfterTheLastLine() {
        let m = model(count: 5, spacing: 10, estimate: 44)
        #expect(m.positions == [0, 54, 108, 162, 216, 260])
        #expect(m.total == 260)
        report(m, [1: 20, 3: 100])
        m.flush()
        #expect(m.positions == [0, 54, 84, 138, 248, 292])
        #expect(m.lines[1].isMeasured && !m.lines[0].isMeasured)
    }

    @Test func lineAtUsesTheLineAndItsTrailingSpacing() {
        let m = model(count: 5, spacing: 10, estimate: 44)
        #expect(m.line(at: -100) == 0)
        #expect(m.line(at: 0) == 0)
        #expect(m.line(at: 53.9) == 0, "the spacing after a line belongs to it")
        #expect(m.line(at: 54) == 1)
        #expect(m.line(at: 259) == 4)
        #expect(m.line(at: 10_000) == 4)
        #expect(LazyLayoutModel(axis: .vertical).line(at: 5) == 0, "no lines")
    }

    func input(_ axis: Axis = .vertical, origin: CGPoint = .zero) -> LazyProbeInput {
        LazyProbeInput(axis: axis, origin: origin, crossLength: 390, overscan: 1, bucket: 0.5)
    }

    func window(top: CGFloat, zoom: CGFloat = 1, height: CGFloat = 800, origin: CGPoint = .zero) -> LazyWindow {
        let visible = CGRect(x: 0, y: top, width: 390 / zoom, height: height / zoom)
        return LazyLayoutModel.window(visible: visible, viewportLength: height, zoom: zoom, input: input(origin: origin))
    }

    @Test func windowEdgesSnapToBucketsAndMoveTogether() {
        // u = 800, bucket 400, overscan 800: first = ⌊(top − 800) / 400⌋, last = first + 1 + ⌈(800 + 1600) / 400⌉.
        let w0 = window(top: 0)
        #expect(w0 == LazyWindow(firstBucket: -2, lastBucket: 5, bucketLength: 400, crossLength: 390))
        #expect(window(top: 0) == w0, "same rect, equal window")
        #expect(window(top: 399.5) == w0, "less than a bucket scrolled: equal")
        var changes = 0, last = w0
        for top in stride(from: CGFloat(0), through: 4004, by: 7) {
            let w = window(top: top)
            if w != last { changes += 1; #expect(w.lastBucket - w.firstBucket == last.lastBucket - last.firstBucket) }
            last = w
        }
        #expect(changes == 10, "one change per bucket length scrolled (4000 / 400), both edges together")
    }

    @Test func windowCoversTheVisibleRectPlusOverscan() {
        let m = model(count: 1000, estimate: 50)
        for top in [0, 123, 5000, 20_000] as [CGFloat] {
            let w = window(top: top)
            let r = m.lines(in: w)
            let lo = max(0, top - 800), hi = min(m.total, top + 800 + 800)
            #expect(m.positions[r.lowerBound] <= lo)
            #expect(m.positions[r.upperBound] >= hi || r.upperBound == m.lineCount)
        }
    }

    @Test func windowUnitFollowsTheZoomOctave() {
        #expect(window(top: 0, zoom: 1).bucketLength == 400)
        #expect(window(top: 0, zoom: 1.9).bucketLength == 400, "inside the octave: same unit")
        #expect(window(top: 0, zoom: 2).bucketLength == 200)
        #expect(window(top: 0, zoom: 3.99).bucketLength == 200)
        #expect(window(top: 0, zoom: 0.75).bucketLength == 800)
        // A pinch inside one octave around a fixed point keeps the window.
        let a = window(top: 1000, zoom: 1.2), b = window(top: 1000 + 800 / 1.2 / 2 - 800 / 1.5 / 2, zoom: 1.5)
        #expect(a == b)
    }

    @Test func windowSubtractsTheContainerOrigin() {
        let w = window(top: 1000, origin: CGPoint(x: 0, y: 600))
        #expect(w == window(top: 400))
    }

    @Test func degenerateGeometryMaterializesNothing() {
        let m = model(count: 10)
        let w = LazyLayoutModel.window(visible: .zero, viewportLength: 0, zoom: 1, input: input())
        #expect(m.lines(in: w).isEmpty)
        #expect(m.lines(in: .everything(crossLength: 0)) == 0..<10)
        #expect(m.lines(in: window(top: -10_000)).isEmpty, "window ends above the container")
    }

    @Test(arguments: OSPath.allCases) func insetsHeaderAndHoldsNeverChangeTheWindow(path: OSPath) {
        let s = makeState(path)
        let base = ScrollMetrics(viewportSize: CGSize(width: 402, height: 874), contentSize: CGSize(width: 402, height: 30_000),
                                 safeAreaInsets: EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0), displayScale: 3)
        s.setMetrics(base)
        s.track(offset: CGPoint(x: 0, y: 1234), zoom: 1)
        let i = LazyProbeInput(axis: .vertical, origin: .zero, crossLength: 402, overscan: 1, bucket: 0.5)
        let w = LazyLayoutModel.window(geometry: s.peekGeometry(), input: i)
        var other = base
        other.safeAreaInsets = EdgeInsets(top: 300, leading: 0, bottom: 300, trailing: 0)
        s.setMetrics(other)
        s.track(offset: CGPoint(x: 0, y: 1234), zoom: 1)
        #expect(LazyLayoutModel.window(geometry: s.peekGeometry(), input: i) == w)
    }

    // MARK: Test 1: cross-key LRU (A7)

    @Test func rotationBackRestoresTheExactLengths() {
        let m = model(count: 4, estimate: 44)
        report(m, [0: 30, 1: 60, 2: 90, 3: 120])
        m.flush()
        let portrait = m.positions
        m.setCrossLength(844)
        #expect(m.positions == portrait, "the other cross length's lengths stand in until re-measured")
        #expect(m.lines.allSatisfy { !$0.isMeasured }, "but they are not measured at this cross length")
        report(m, [0: 20, 1: 20, 2: 20, 3: 20], cross: 844)
        m.flush()
        #expect(m.total == 80)
        m.setCrossLength(390)
        #expect(m.positions == portrait, "back: exact")
        #expect(m.lines.allSatisfy { $0.isMeasured })
        m.setCrossLength(600)          // a third key evicts the least recent (844)
        m.setCrossLength(390)
        #expect(m.positions == portrait && m.lines.allSatisfy { $0.isMeasured }, "390 survived the third key")
        m.setCrossLength(844)
        #expect(m.total == 300 && m.lines.allSatisfy { !$0.isMeasured }, "844 was evicted: the 390 lengths stand in")
    }

    // MARK: Flush: δ above the anchor, estimate, sink

    final class SinkDouble: LazyFlushSink {
        var added = 0, removed = 0
        var results: [LazyFlushResult] = []
        func addLazyProvider(_ provider: LazyFrameProvider) { added += 1 }
        func removeLazyProvider(_ provider: LazyFrameProvider) { removed += 1 }
        func lazyProviderDidFlush(_ provider: LazyFrameProvider, _ result: LazyFlushResult) { results.append(result) }
    }

    @Test func flushReportsDeltaAboveTheAnchorAndTheTotalChange() {
        let m = model(count: 100, estimate: 50)
        let sink = SinkDouble()
        m.sink = sink
        var bumps = 0
        m.onFlush = { bumps += 1 }
        m.visibleSource = { (CGRect(x: 0, y: 1000, width: 390, height: 800), 1025) }   // anchor: line 20 (1000..<1050)
        report(m, [2: 80, 10: 20, 20: 70, 30: 10])
        #expect(m.flush())
        #expect(sink.results.count == 1 && bumps == 1)
        let r = sink.results[0]
        #expect(r.anchorLine == 20)
        #expect(r.delta == 0, "+30 and −30 above line 20; line 20 itself and below do not count")
        #expect(r.totalDelta == -20, "+30 − 30 + 20 − 40")
        #expect(m.version == 1)
        // Unchanged values are filtered before they reach a flush.
        report(m, [2: 80])
        #expect(!m.hasPendingReports)
        #expect(!m.flush())
        #expect(sink.results.count == 1)
    }

    @Test func estimateIsTheMeanOfMeasuredLinesUnlessConfigured() {
        let m = model(count: 10)
        #expect(m.estimate == 44)
        report(m, [0: 20, 1: 40])
        m.flush()
        #expect(m.estimate == 30)
        #expect(m.lines[5].length == 30 && !m.lines[5].isMeasured)
        m.configure(spacing: 0, lanes: nil, estimate: 100)
        #expect(m.lines[5].length == 100)
        #expect(m.lines[0].length == 20, "measured lines keep their length")
    }

    @Test func dataEditsKeepMeasurementsByIDAndProduceNoFlush() {
        let m = model(count: 3)
        let sink = SinkDouble()
        m.sink = sink
        report(m, [0: 10, 1: 20, 2: 30])
        m.flush()
        // Insert id 99 at the front.
        let ids: [Int] = [99, 0, 1, 2]
        #expect(m.sync(count: 4) { AnyHashable(ids[$0]) })
        #expect(m.lines.map(\.length) == [20, 10, 20, 30], "new line at the mean; others by id")
        #expect(sink.results.count == 1, "no flush, so no δ: the offset stays (SwiftUI / UIKit parity)")
        #expect(!m.sync(count: 4) { AnyHashable(ids[$0]) }, "same shape: no rebuild")
    }

    // MARK: Test 3 (model side): sections and grid lines

    func sectioned() -> LazyLayoutModel {
        let m = LazyLayoutModel(axis: .vertical)
        m.schedulesFlush = false
        m.configure(spacing: 0, lanes: nil, estimate: 40)
        m.setCrossLength(390)
        let ids = ["a0", "a1", "b0"]
        m.sync(sections: [LazySectionShape(items: 2, hasHeader: true, hasFooter: true),
                          LazySectionShape(items: 1, hasHeader: true, hasFooter: false)],
               sectionIDs: ["A", "B"], itemCount: 3) { AnyHashable(ids[$0]) }
        return m
    }

    @Test func sectionsHaveHeaderAndFooterLines() {
        let m = sectioned()
        #expect(m.lines.map(\.kind) == [.header(section: 0), .items(section: 0, first: 0, count: 1), .items(section: 0, first: 1, count: 1),
                                         .footer(section: 0), .header(section: 1), .items(section: 1, first: 2, count: 1)])
        let cells = m.cells(in: .everything(crossLength: 390))
        #expect(cells.map(\.slot) == [.header(0), .item(0), .item(1), .footer(0), .header(1), .item(2)])
        #expect(cells[0].id == AnyHashable(LazyEdgeKey(section: "A", role: .header)))
        // Headers measure into their own lines and their own estimate.
        m.report(AnyHashable(LazyEdgeKey(section: "A", role: .header)), size: CGSize(width: 390, height: 28))
        m.flush()
        #expect(m.lines[0].length == 28 && m.lines[0].isMeasured)
        #expect(m.lines[4].length == 28, "unmeasured header: the measured headers' mean")
        #expect(m.lines[1].length == 40)
        // Headers and footers are not scroll targets.
        #expect(m.frames(in: CGRect(x: 0, y: 0, width: 390, height: 1000)).map(\.id) == ["a0", "a1", "b0"].map(AnyHashable.init))
    }

    @Test func gridLinesHoldOneItemPerLaneAndTakeTheLongest() {
        let specs = [LazyLaneSpec(size: .flexible(minimum: 10, maximum: .infinity)), LazyLaneSpec(size: .flexible(minimum: 10, maximum: .infinity)),
                     LazyLaneSpec(size: .flexible(minimum: 10, maximum: .infinity))]
        let m = model(count: 7, spacing: 5, estimate: 40, lanes: specs, cross: 316)
        #expect(m.lines.count == 3)
        #expect(m.lines[2].kind == .items(section: 0, first: 6, count: 1))
        #expect(m.lanes.lengths == [100, 100, 100] && m.lanes.offsets == [0, 108, 216])
        report(m, [0: 30, 1: 70, 2: 50], cross: 100)
        m.flush()
        #expect(m.lines[0].length == 70 && m.lines[0].isMeasured)
        #expect(m.positions[1] == 75)
        let c = m.cells(in: .everything(crossLength: 316))[1]
        #expect(m.placement(of: c) == LazyPlacement(main: 0, cross: 108, crossLength: 100))
        #expect(m.offsetInLine(of: m.cells(in: .everything(crossLength: 316))[0], unit: 0.5) == 20, "30 in a 70 line, centred")
        // Fewer lanes at a narrower cross length regroup the lines (adaptive).
        let adaptive = model(count: 7, estimate: 40, lanes: [LazyLaneSpec(size: .adaptive(minimum: 100, maximum: .infinity))], cross: 316)
        #expect(adaptive.lanes.count == 3)
        adaptive.setCrossLength(210)
        #expect(adaptive.lanes.count == 2 && adaptive.lines.count == 4)
    }

    @Test func laneResolutionFixedFlexibleAdaptive() {
        let flex = LazyLaneSpec(size: .flexible(minimum: 10, maximum: .infinity))
        // Fixed first, then the remainder over the flexible items in order.
        var l = LazyLanes.resolve([LazyLaneSpec(size: .fixed(100)), flex], available: 300, defaultSpacing: 8)
        #expect(l.lengths == [100, 192] && l.offsets == [0, 108])
        // A capped flexible item leaves the rest to the next one.
        l = LazyLanes.resolve([LazyLaneSpec(size: .flexible(minimum: 10, maximum: 50)), flex], available: 300, defaultSpacing: 8)
        #expect(l.lengths == [50, 242])
        // Adaptive: as many lanes of at least the minimum as fit, sharing the space.
        l = LazyLanes.resolve([LazyLaneSpec(size: .adaptive(minimum: 80, maximum: .infinity), spacing: 10)], available: 350, defaultSpacing: 8)
        #expect(l.count == 4 && l.lengths.allSatisfy { abs($0 - 80) < 1e-9 } && l.offsets == [0, 90, 180, 270])
        l = LazyLanes.resolve([LazyLaneSpec(size: .adaptive(minimum: 80, maximum: .infinity), spacing: 10)], available: 340, defaultSpacing: 8)
        #expect(l.count == 3 && l.lengths.allSatisfy { abs($0 - 320.0 / 3) < 1e-9 })
        // Narrower in total than the space: centred by the container's alignment.
        l = LazyLanes.resolve([LazyLaneSpec(size: .fixed(50)), LazyLaneSpec(size: .fixed(50))], available: 300, defaultSpacing: 0)
        #expect(l.offsets == [100, 150])
        #expect(LazyLanes.resolve([], available: 300, defaultSpacing: 8) == .single(300))
    }

    // MARK: Provider queries

    @Test func providerFramesIncludeTheOriginAndFlagEstimates() {
        let m = model(count: 100, estimate: 50)
        m.origin = CGPoint(x: 0, y: 300)
        report(m, [0: 20])
        m.flush()
        let f0 = m.frame(of: AnyHashable(0)), f5 = m.frame(of: AnyHashable(5))
        #expect(f0?.rect == CGRect(x: 0, y: 300, width: 390, height: 20) && f0?.isEstimate == false)
        #expect(f5?.rect == CGRect(x: 0, y: 300 + 20 + 4 * 50, width: 390, height: 50) && f5?.isEstimate == true)
        #expect(m.frame(of: AnyHashable(1000)) == nil)
        #expect(m.nearest(to: CGPoint(x: 10, y: 300 + 20 + 50 * 10 + 5))?.id == AnyHashable(11))
        #expect(m.nearest(to: CGPoint(x: 10, y: -500))?.id == AnyHashable(0))
        #expect(m.frames(in: CGRect(x: 0, y: 300 + 20 + 50, width: 390, height: 120)).map(\.id) == [2, 3, 4].map(AnyHashable.init))
    }

    @Test func resizeAnchorRoundTrips() {
        let m = model(count: 50, spacing: 4, estimate: 40)
        m.origin = CGPoint(x: 0, y: 100)
        for p in [100, 133.5, 600, 1500] as [CGFloat] {
            guard let a = m.anchor(at: p), let back = m.contentPoint(of: a) else { Issue.record("no anchor at \(p)"); continue }
            #expect(abs(back - p) < 1e-9 || a.unit == 1 || p - 100 > m.total)
        }
        let a = m.anchor(at: 100 + 44 * 3 + 10)
        #expect(a == LazyAnchor(id: AnyHashable(3), unit: 0.25))
        report(m, [0: 140])
        m.flush()
        #expect(m.contentPoint(of: a!) == 342, "100 + 144 + 2 · 44 + 10: the anchor follows its line through a correction above it")
    }

    // MARK: Flush offset rules (A4): order

    @Test func offsetRulesFirstMatchWins() {
        typealias I = LazyOffsetRule.Inputs
        #expect(LazyOffsetRule.decide(I(resizeOpenOrSettling: true, fitsBefore: true, initialAnchorHeld: true)) == .resizeOwnsAnchor)
        #expect(LazyOffsetRule.decide(I(fitsAfter: true, initialAnchorHeld: true)) == .fitted)
        #expect(LazyOffsetRule.decide(I(initialAnchorHeld: true, atSizeChangesAnchor: true)) == .initialAnchor)
        #expect(LazyOffsetRule.decide(I(atSizeChangesAnchor: true)) == .sizeChangesAnchor)
        #expect(LazyOffsetRule.decide(I(isIdle: false, initialAnchorHeld: true, atSizeChangesAnchor: true)) == .shift, "moving: shift")
        #expect(LazyOffsetRule.decide(I()) == .shift)
    }

    @Test func configurationNormalizesItsInputs() {
        let c = ZTronLazyConfiguration(estimatedLength: -3, overscan: -1, bucket: 0, maxRetargets: -2)
        #expect(c.resolvedEstimate == nil && c.resolvedOverscan == 0 && c.resolvedBucket == 0.05 && c.resolvedMaxRetargets == 0)
        #expect(ZTronLazyConfiguration(estimatedLength: .nan).resolvedEstimate == nil)
        #expect(ZTronLazyConfiguration().resolvedBucket == 0.5)
    }

    @Test func layoutValuesHaveNoPadding() {
        #expect(MemoryLayout<LazyWindow>.size == 32 && MemoryLayout<LazyWindow>.stride == 32, "D43: no padding bytes")
    }
}
