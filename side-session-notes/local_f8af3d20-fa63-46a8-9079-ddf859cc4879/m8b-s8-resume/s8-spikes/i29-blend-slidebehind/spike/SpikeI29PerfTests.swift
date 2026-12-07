import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// SPIKE i29 (not shipped): the per-frame cost of the 15-16 group placements while scrolling a long non-lazy content.
@MainActor
@Suite(.serialized)
struct SpikeI29PerfTests {
    struct Host: View {
        let state: ZTronScrollState
        let rows: Int
        let header: Bool
        var body: some View {
            let v = ZTronScrollView(.vertical, state: state) {
                VStack(spacing: 0) {
                    ForEach(0..<rows, id: \.self) { i in
                        Text("Row \(i)")
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(i % 2 == 0 ? Color.blue.opacity(0.1) : Color.green.opacity(0.1))
                    }
                }
            }
            if header {
                v.withScalingHeader(size: .fixed(min: 0, max: 100), collapse: .slideBehind) { _ in Color.red }
            } else {
                v
            }
        }
    }

    func countLayers(_ l: CALayer) -> Int { 1 + (l.sublayers ?? []).reduce(0) { $0 + countLayers($1) } }

    @Test(arguments: ["warmup", "compositing", "outer", "none", "headerless", "pref"], [100, 300, 1000])
    func scrollCost(v: String, rows: Int) {
        #if DEBUG
        let path: OSPath = v == "pref" ? .preferred : .forcedFallback
        SpikeGroup.outer = (v == "outer"); if v != "outer" && v != "headerless" && v != "pref" { SpikeGroup.content = v == "warmup" ? "compositing" : v }
        defer { SpikeGroup.content = "compositing"; SpikeGroup.outer = false }
        let s = makeState(path)
        let w = withOSPath(path) {
            let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
            w.rootViewController = UIHostingController(rootView: Host(state: s, rows: rows, header: v != "headerless"))
            w.makeKeyAndVisible()
            return w
        }
        defer { unhost(w) }
        pump(1.0)
        let layers = countLayers(w.layer)
        ZTronRenderCounters.reset()
        let view = w.rootViewController!.view!
        var times: [Double] = []
        for round in 0..<9 {
            let t0 = CACurrentMediaTime()
            for k in 0..<120 {
                s.scroll(to: CGPoint(x: 0, y: CGFloat((k + round * 7) % 120) * 9))
                view.setNeedsLayout()
                view.layoutIfNeeded()
                CATransaction.flush()
            }
            times.append((CACurrentMediaTime() - t0) * 1000 / 120)
        }
        let effects = ZTronRenderCounters.snapshot["transform.effect"] ?? -1
        // Layers whose window position changes in one scroll step (the per-frame Core Animation work).
        func positions(_ root: CALayer) -> [ObjectIdentifier: CGPoint] {
            var out: [ObjectIdentifier: CGPoint] = [:]
            func visit(_ l: CALayer) {
                out[ObjectIdentifier(l)] = l.convert(CGPoint.zero, to: w.layer)
                l.sublayers?.forEach(visit)
            }
            visit(root)
            return out
        }
        // Layers whose own model geometry changes in one step (position, bounds origin, transform).
        func geometry(_ root: CALayer) -> [ObjectIdentifier: [CGFloat]] {
            var out: [ObjectIdentifier: [CGFloat]] = [:]
            func visit(_ l: CALayer) {
                out[ObjectIdentifier(l)] = [l.position.x, l.position.y, l.bounds.origin.x, l.bounds.origin.y,
                                            l.transform.m41, l.transform.m42]
                l.sublayers?.forEach(visit)
            }
            visit(root)
            return out
        }
        s.scroll(to: CGPoint(x: 0, y: 300)); view.setNeedsLayout(); view.layoutIfNeeded(); CATransaction.flush()
        let g0 = geometry(w.layer)
        s.scroll(to: CGPoint(x: 0, y: 310)); view.setNeedsLayout(); view.layoutIfNeeded(); CATransaction.flush()
        let g1 = geometry(w.layer)
        let changed = g1.filter { k, v in g0[k].map { $0 != v } ?? false }.count
        let sorted = times.sorted()
        print(String(format: "SPIKE29PERF %@ rows %d layers %d changedPerStep %d ms/step min %.3f med %.3f max %.3f effects %d load %@",
                     v, rows, layers, changed, sorted.first ?? -1, sorted[sorted.count / 2], sorted.last ?? -1, effects,
                     { var l = [Double](repeating: 0, count: 3); getloadavg(&l, 3); return String(format: "%.0f", l[0]) }()))
        #endif
    }
}
