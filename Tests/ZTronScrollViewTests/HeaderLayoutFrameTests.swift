import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// Seam spike A: the header's frame comes from layout (`HeaderFrameLayout` on 16+, `HeaderFallbackFrame` on 15 / forced):
/// `(1 − p) · R(W) + p · min + stretch` at the proposed width, equal to the state's live height once committed, also when
/// the resting height exceeds the viewport (a landscape 16:9 header), and the header content is proposed the live frame.
@MainActor
@Suite(.serialized)
struct HeaderLayoutFrameTests {
    final class Box {
        var size: CGSize = .zero
        var minY: CGFloat = .nan
    }

    /// Fills the proposal it gets (the live frame) and records it.
    struct Probe: View {
        let box: Box
        var body: some View {
            GeometryReader { g in
                let _ = record(g)
                Color.red
            }
        }
        func record(_ g: GeometryProxy) {
            box.size = g.size
            box.minY = g.frame(in: .global).minY
        }
    }

    /// `.fit`'s probe: a 16:9 ideal height at any width, then the same fill-and-record.
    struct FitProbe: View {
        let box: Box
        var body: some View {
            Color.clear.aspectRatio(16.0 / 9.0, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(Probe(box: box))
        }
    }

    func window<V: View>(_ view: V, size: CGSize) -> UIWindow {
        let w = UIWindow(frame: CGRect(origin: .zero, size: size))
        w.rootViewController = UIHostingController(rootView: view)
        w.makeKeyAndVisible()
        pump(0.4)
        return w
    }

    enum Start: String, CaseIterable { case rest, half, collapsed }

    func host(_ path: OSPath, size: ZTronHeaderSize, start: Start, window: CGSize, box: Box) -> (ZTronScrollState, UIWindow) {
        let s = makeState(path)
        switch start {
        case .rest: break
        case .half: s.snapHeader(to: .progress(0.5), animated: false)
        case .collapsed: s.snapHeader(to: .collapsed, animated: false)
        }
        let w = withOSPath(path) {
            self.window(ZTronScrollView(.vertical, state: s) { Color.green.frame(height: 4000) }
                .withScalingHeader(size: size) { _ in
                    if size.isFit { AnyView(FitProbe(box: box)) } else { AnyView(Probe(box: box)) }
                }, size: window)
        }
        // The 15 / forced `.fit` resolves after its measuring pass (a run-loop block later); a loaded host can take a
        // while, and a resize in the same turn as the first resolution would capture its intent from the header-less
        // origin (D16), not what this suite looks at.
        var n = 0
        while s.peek.metrics.header == nil, n < 60 { pump(0.1); n += 1 }
        pump(0.3)
        if s.peek.metrics.header == nil {
            Issue.record("\(path) \(size) \(start): the header never resolved (natural \(String(describing: s.headerNatural)), measurements \(s.headerMeasurements))")
        }
        return (s, w)
    }

    static let sizes: [ZTronHeaderSize] = [.fixed(min: 64, max: 240), .aspectRatio(16.0 / 9.0, min: 64), .fit(min: 64)]

    @Test(arguments: OSPath.allCases, [CGSize(width: 402, height: 874), CGSize(width: 874, height: 402)])
    func theLayoutFrameIsTheStateHeight(path: OSPath, windowSize: CGSize) {
        for size in Self.sizes {
            for start in Start.allCases {
                let box = Box()
                let (s, w) = host(path, size: size, start: start, window: windowSize, box: box)
                guard let m = s.peek.metrics.header, let g = s.headerGeometry else {
                    Issue.record("\(size) \(start): unresolved"); unhost(w); continue
                }
                let p: CGFloat = start == .rest ? 0 : start == .half ? 0.5 : 1
                let expected = m.resting - p * m.band
                #expect(abs(g.height - expected) < 0.5, "\(path) \(size) \(start): state h \(g.height) vs \(expected)")
                #expect(abs(box.size.height - g.height) < 0.5,
                        "\(path) \(size) \(start) \(windowSize): layout h \(box.size.height) vs state \(g.height) (R \(m.resting))")
                #expect(abs(box.size.width - s.peek.metrics.viewportSize.width) < 0.5, "full width: \(box.size.width)")
                #expect(abs(box.minY - HeaderMath.top0(s.peek.metrics)) < 0.5, "top edge \(box.minY)")
                unhost(w)
            }
        }
    }

    /// A width change (window resize, no animation): the layout's height at the new width equals the committed one, the
    /// progress kept; `.fit` adopts the layout's measurement in the viewport commit (one measurement).
    @Test(arguments: OSPath.allCases) func aWidthChangeKeepsLayoutAndStateTogether(path: OSPath) {
        for size in Self.sizes {
            for start in [Start.rest, .half] {
                let box = Box()
                let (s, w) = host(path, size: size, start: start, window: CGSize(width: 402, height: 874), box: box)
                let measurements = s.headerMeasurements
                // A synchronous main-actor test never drains main-queue blocks, so the state's end-of-turn hop (D16) never
                // runs: the turn origin captured when the 15-path `.fit` header resolved (an idle inset change) would still
                // stand at the resize. An app's next turn clears it; do that here.
                s.endOfTurn()
                w.frame = CGRect(x: 0, y: 0, width: 600, height: 874)
                pump(0.8)
                guard let m = s.peek.metrics.header, let g = s.headerGeometry else {
                    Issue.record("\(size): lost"); unhost(w); continue
                }
                if case .fixed = size {} else {
                    #expect(abs(m.resting - max(64, 600 / (16.0 / 9.0))) < 0.5, "\(size): R \(m.resting) at 600")
                }
                let p: CGFloat = start == .rest ? 0 : 0.5
                #expect(abs(g.progress - p) < 0.01, "\(size) \(start): progress kept \(g.progress)")
                if abs(g.progress - p) >= 0.01 { print("header resize events\n" + ZTronRenderCounters.events.suffix(40).joined(separator: "\n")) }
                #expect(abs(box.size.height - g.height) < 0.5, "\(path) \(size) \(start): layout \(box.size.height) vs state \(g.height)")
                if size.isFit { #expect(s.headerMeasurements == measurements + 1, "one measurement per width change") }
                unhost(w)
            }
        }
    }

    @Test func theFallbackPlan() {
        let m = HeaderMetrics(min: 64, resting: 226.125, behavior: .preserve, width: 402)
        var live = HeaderLiveInput(size: .aspectRatio(16.0 / 9.0, min: 64), metrics: m, progress: 0.5, stretch: 0, stateHeight: 145.0625)
        var plan = HeaderFallbackPlan(live)
        #expect(plan.ratio == 16.0 / 9.0 / 0.5 && plan.innerPad == -32 && plan.outerPad == 32 && plan.maxHeight == .infinity)
        live.progress = 1
        plan = HeaderFallbackPlan(live)
        #expect(plan.minHeight == live.stateHeight && plan.maxHeight == live.stateHeight && plan.ratio == HeaderFallbackPlan.neutralRatio,
                "collapsed: the state's height")
        live = HeaderLiveInput(size: .fit(min: 64), metrics: m, progress: 0.1 / m.band, stretch: 0, stateHeight: 226.025)
        plan = HeaderFallbackPlan(live)
        #expect(plan.fitRest && abs(plan.outerPad + 0.1) < 1e-9, ".fit at rest within the snap")
        live.progress = 0.2
        #expect(!HeaderFallbackPlan(live).fitRest)
        #expect(abs(HeaderMath.liveHeight(width: 600, natural: 337.5, HeaderLiveInput(size: .fit(min: 64), metrics: m,
                                                                                      progress: 0.5, stretch: 0, stateHeight: 0))
                    - (0.5 * 337.5 + 32)) < 1e-9)
        #expect(HeaderMath.liveHeight(width: 402, natural: 300, HeaderLiveInput(size: .fit(min: 64), metrics: m)) == 226.125,
                ".fit at the committed width keeps the committed R")
    }
}
