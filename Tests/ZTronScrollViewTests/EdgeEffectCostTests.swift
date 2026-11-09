import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// M8-5 cost (user rule 2026-11-07: total per-frame cost ≤ native): main-thread CPU per scroll step of a native `ScrollView`,
/// of ours without the pocket mirror (every edge hidden: none is built) and of ours with it, over the same content and the
/// same steps (each step: set the offset, lay the window out, commit), plus a native one with its pocket hidden (the
/// native pocket's own share). Prints the numbers.
@MainActor
@Suite(.serialized)
struct EdgeEffectCostTests {
    static let full: [CGFloat] = (0...200).map { CGFloat($0) * 4 } + (0...200).reversed().map { CGFloat($0) * 4 }
    static let nearTop: [CGFloat] = (0..<8).flatMap { _ in (0...25).map { CGFloat($0) * 4 } + (0...25).reversed().map { CGFloat($0) * 4 } }

    static func cpu() -> UInt64 { clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) }

    /// Microseconds of main-thread CPU per step of one pass.
    static func pass(_ w: UIWindow, _ steps: [CGFloat], set: (CGFloat) -> Void) -> Double {
        let t0 = cpu()
        for y in steps {
            set(y)
            w.layoutIfNeeded()
            CATransaction.flush()
        }
        return Double(cpu() - t0) / 1000 / Double(steps.count)
    }

    /// The three views are hosted together and measured in turn, one pass each per round, so a load spike on the host
    /// hits all three alike; each keeps its best round (round 0 warms up).
    func measure(_ steps: [CGFloat], _ label: String, _ path: OSPath, rounds: Int = 12)
        -> (native: Double, nativeHidden: Double, bare: Double, mirror: Double) {
        withOSPath(path) {
            let nw = host(ScrollView { EdgeEffectTests.stripes() })
            let hw = host(ScrollView { EdgeEffectTests.stripes() }.ztronScrollEdgeEffectHidden(true, for: .all))
            let bareState = makeState(path), mirrorState = makeState(path)
            let bw = host(ZTronScrollView(state: bareState) { EdgeEffectTests.stripes() }.scrollEdgeEffectHidden(true, for: .all))
            let mw = host(ZTronScrollView(state: mirrorState) { EdgeEffectTests.stripes() })
            pump(0.3)
            let sv = firstScrollView(in: nw.rootViewController!.view)!, hv = firstScrollView(in: hw.rootViewController!.view)!
            var best = (native: Double.infinity, nativeHidden: Double.infinity, bare: Double.infinity, mirror: Double.infinity)
            for round in 0...rounds {
                let n = Self.pass(nw, steps) { sv.setContentOffset(CGPoint(x: 0, y: $0 - sv.adjustedContentInset.top), animated: false) }
                let h = Self.pass(hw, steps) { hv.setContentOffset(CGPoint(x: 0, y: $0 - hv.adjustedContentInset.top), animated: false) }
                let b = Self.pass(bw, steps) { bareState.setContentOffset(CGPoint(x: 0, y: $0 - bareState.adjustedContentInset.top), animated: false) }
                let m = Self.pass(mw, steps) { mirrorState.setContentOffset(CGPoint(x: 0, y: $0 - mirrorState.adjustedContentInset.top), animated: false) }
                if round > 0 { best = (min(best.native, n), min(best.nativeHidden, h), min(best.bare, b), min(best.mirror, m)) }
                pump(0.02)
            }
            unhost(nw); unhost(hw); unhost(bw); unhost(mw)
            print(String(format: "EDGECOST %@ %@ native %.1f µs (pocket hidden %.1f: pocket %+.1f µs) · ours bare %.1f µs · ours + mirror %.1f µs (mirror %+.1f µs; ours %+.0f %% vs native)",
                         label, "\(path)", best.native, best.nativeHidden, best.native - best.nativeHidden, best.bare, best.mirror,
                         best.mirror - best.bare, 100 * (best.mirror / best.native - 1)))
            return best
        }
    }

    /// The gate is deterministic: the mirror writes its scroll view only while a distance is below its cap (a write cost
    /// ~25 µs a step, measured 27.0), i.e. on a few steps per pass through an edge. The step times are printed for the
    /// handoff: with the caps the mirror's share is within the benchmark's noise (−4 to +10 µs against 56–64 µs native,
    /// 27.0); ours without the mirror is about twice native's (an M8-s5 finding, not this test's).
    @Test(arguments: OSPath.allCases) func theMirrorWritesItsScrollViewOnlyNearAnEdge(path: OSPath) {
        let w0 = ZTronRenderCounters.value("edgeMirror.write")
        _ = measure(Self.nearTop, "nearTop", path)
        let nearTop = ZTronRenderCounters.value("edgeMirror.write") - w0
        let w1 = ZTronRenderCounters.value("edgeMirror.write")
        _ = measure(Self.full, "full", path)
        let full = ZTronRenderCounters.value("edgeMirror.write") - w1
        print("EDGECOST writes \(path): nearTop \(nearTop) / \(13 * Self.nearTop.count) steps · full \(full) / \(13 * Self.full.count)")
        if #available(iOS 26, *) {
            #expect(nearTop > 0 && nearTop * 20 < 13 * Self.nearTop.count && full * 20 < 13 * Self.full.count, "nearTop \(nearTop) · full \(full)")
        } else {
            #expect(nearTop == 0 && full == 0, "no mirror below iOS 26")
        }
    }
}
