import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// d100-cost78 scratch instrument (never committed): per-frame counters of a scripted drag, D vs T.
@MainActor
@Suite(.serialized)
struct CostCountScratchTests {
    struct Rows: View {
        let counts: BodyCount
        var body: some View {
            let _ = { counts.bodies += 1 }()
            VStack(spacing: 0) { ForEach(0..<30, id: \.self) { i in Text("row \(i)").frame(height: 44) } }
        }
    }
    func window<V: View>(_ view: V) -> UIWindow {
        let w = UIWindow(frame: CGRect(origin: .zero, size: CGSize(width: 402, height: 874)))
        w.rootViewController = UIHostingController(rootView: view)
        w.makeKeyAndVisible()
        pump(0.3)
        return w
    }
    @Test(arguments: OSPath.allCases) func dragCounts(path: OSPath) {
        for cfg in ["nohdr", "bounce"] {
            let s = makeState(path)
            let counts = BodyCount()
            ZTronRenderCounters.reset()
            let w: UIWindow = withOSPath(path) {
                if cfg == "nohdr" { return window(ZTronScrollView(.vertical, state: s) { Rows(counts: counts) }) }
                return window(ZTronScrollView(.vertical, state: s) { Rows(counts: counts) }
                    .withScalingHeader(size: .fixed(min: 64, max: 240), pull: .stretch) { _ in Color.red })
            }
            let install = ZTronRenderCounters.snapshot
            let base = HeaderMath.base(s.peek.metrics)
            let bodies0 = counts.bodies
            ZTronRenderCounters.reset()
            let frames = (1...150).map { CGFloat($0) * 4 } + (1...150).map { 600 - CGFloat($0) * 4 }
            for y in frames { s.track(offset: CGPoint(x: 0, y: y + (cfg == "nohdr" ? 0 : base)), zoom: 1); pump(0.02) }
            pump(0.1)
            let snap = ZTronRenderCounters.snapshot
            for k in Set(snap.keys).union(install.keys).sorted() {
                print("CNT \(cfg) \(path) \(k) install=\(install[k] ?? 0) drag=\(snap[k] ?? 0)")
            }
            print("CNT \(cfg) \(path) contentBodies drag=\(counts.bodies - bodies0)")
            _ = w
        }
    }
}
