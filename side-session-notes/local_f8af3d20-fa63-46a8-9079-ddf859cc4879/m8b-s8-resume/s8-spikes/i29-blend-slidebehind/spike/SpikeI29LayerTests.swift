import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// SPIKE i29 (not shipped): which 15-16 content-group variant keeps the content's transform on ONE layer (rigid
/// rotations: rows culled in are placed relative to it) and what Core Animation properties the group layer has.
@MainActor
@Suite(.serialized)
struct SpikeI29LayerTests {
    static func marker(_ i: Int) -> (r: Double, g: Double, b: Double) { (0.05 + 0.03 * Double(i % 10), 0.37, 0.05 + 0.03 * Double(i / 10)) }

    struct Host: View {
        let state: ZTronScrollState
        var body: some View {
            ZTronScrollView(.vertical, state: state) {
                VStack(spacing: 0) {
                    ForEach(0..<30, id: \.self) { i in
                        let m = SpikeI29LayerTests.marker(i)
                        Color(red: m.r, green: m.g, blue: m.b).frame(height: 60)
                    }
                }
            }
            .withScalingHeader(size: .fixed(min: 0, max: 100), collapse: .slideBehind) { _ in Color.red }
        }
    }

    func markerLayers(_ root: CALayer) -> [Int: CALayer] {
        var out: [Int: CALayer] = [:]
        func visit(_ l: CALayer) {
            if let c = l.backgroundColor {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                if UIColor(cgColor: c).getRed(&r, green: &g, blue: &b, alpha: &a), abs(g - 0.37) < 0.004 {
                    for i in 0..<30 {
                        let m = Self.marker(i)
                        if abs(r - m.r) < 0.004, abs(b - m.b) < 0.004 { out[i] = l }
                    }
                }
            }
            l.sublayers?.forEach(visit)
        }
        visit(root)
        return out
    }

    func describe(_ l: CALayer) -> String {
        func kv(_ k: String) -> String { l.value(forKey: k).map { "\($0)" } ?? "nil" }
        return "\(type(of: l)) frame=\(l.frame) pos=\(l.position) tf=\(CATransform3DIsIdentity(l.transform) ? "id" : "\(l.transform.m41),\(l.transform.m42),\(l.transform.m11)") " +
            "masks=\(l.masksToBounds) mask=\(l.mask != nil) gOpacity=\(kv("allowsGroupOpacity")) gBlending=\(kv("allowsGroupBlending")) " +
            "cFilter=\(kv("compositingFilter")) filters=\(kv("filters")) raster=\(l.shouldRasterize) opacity=\(l.opacity) " +
            "subs=\(l.sublayers?.count ?? 0) delegate=\(l.delegate.map { "\(type(of: $0))" } ?? "nil")"
    }

    func ancestors(_ l: CALayer) -> [CALayer] {
        var out: [CALayer] = []
        var p = l.superlayer
        while let x = p { out.append(x); p = x.superlayer }
        return out
    }

    @Test(arguments: [OSPath.preferred, .forcedFallback],
          ["compositing", "none", "transformid", "maskgrad", "colormul", "saturation", "shadow", "outer"])
    func variant(path: OSPath, v: String) {
        if path == .preferred && v != "compositing" { return }
        SpikeGroup.outer = (v == "outer"); if v != "outer" { SpikeGroup.content = v }
        defer { SpikeGroup.content = "compositing"; SpikeGroup.outer = false }
        let s = makeState(path)
        let w = withOSPath(path) {
            let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
            w.rootViewController = UIHostingController(rootView: Host(state: s))
            w.makeKeyAndVisible()
            return w
        }
        defer { unhost(w) }
        var n = 0
        while s.peek.metrics.header == nil, n < 30 { pump(0.1); n += 1 }
        pump(0.4)
        let before = markerLayers(w.layer)
        let localBefore = before.mapValues { $0.frame }
        let winBefore = before.mapValues { $0.convert($0.bounds, to: w.layer) }
        // The common ancestor chain of the visible markers.
        var chainDesc: [String] = []
        if let first = before.values.first {
            let anc = ancestors(first)
            let common = anc.first { a in before.values.allSatisfy { m in self.ancestors(m).contains { $0 === a } } }
            if let common {
                var p: CALayer? = first.superlayer
                var k = 0
                while let x = p, k < 8 { chainDesc.append("  [\(k)] " + describe(x) + (x === common ? " <COMMON>" : "")); p = x.superlayer; k += 1 }
            }
        }
        s.scroll(to: CGPoint(x: 0, y: 150))
        pump(0.5)
        let after = markerLayers(w.layer)
        var sameObj = 0, localMoved = 0, winMoved = 0, superMoved = 0
        for (i, l) in after {
            guard let b = before[i], b === l else { continue }
            sameObj += 1
            if abs(l.frame.minY - (localBefore[i]?.minY ?? .nan)) > 0.5 { localMoved += 1 }
            let wf = l.convert(l.bounds, to: w.layer)
            if abs(wf.minY - (winBefore[i]?.minY ?? .nan)) > 0.5 { winMoved += 1 }
        }
        _ = superMoved
        print("SPIKE29 \(path) \(v): markers before \(before.count) after \(after.count) same \(sameObj) localMoved \(localMoved) windowMoved \(winMoved)")
        for line in chainDesc { print("SPIKE29 \(path) \(v) " + line) }
        #expect(Bool(true))
    }
}
