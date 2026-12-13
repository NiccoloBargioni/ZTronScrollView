import SwiftUI
import Testing
import UIKit
import Darwin
@testable import ZTronScrollView

// d100-cost78 scratch instrument (never committed): thread CPU time per frame of a scripted drag, D vs T.
@MainActor
@Suite(.serialized)
struct CostCpuScratchTests {
    func cpuNs() -> Double {
        var ts = timespec(); clock_gettime(CLOCK_THREAD_CPUTIME_ID, &ts)
        return Double(ts.tv_sec) * 1e9 + Double(ts.tv_nsec)
    }
    @Test(arguments: OSPath.allCases) func cpu(path: OSPath) {
        for cfg in ["nohdr", "bounce"] {
            var firsts: [Double] = [], all: [Double] = [], tfirst: [Double] = [], tall: [Double] = []
            for rep in 0..<5 {
                let s = makeState(path)
                let counts = BodyCount()
                let w = UIWindow(frame: CGRect(origin: .zero, size: CGSize(width: 402, height: 874)))
                let rows = VStack(spacing: 0) { ForEach(0..<30, id: \.self) { i in Text("row \(i)").frame(height: 44) } }
                withOSPath(path) {
                    if cfg == "nohdr" {
                        w.rootViewController = UIHostingController(rootView: ZTronScrollView(.vertical, state: s) { rows })
                    } else {
                        w.rootViewController = UIHostingController(rootView: ZTronScrollView(.vertical, state: s) { rows }
                            .withScalingHeader(size: .fixed(min: 64, max: 240), pull: .stretch) { _ in Color.red })
                    }
                    w.makeKeyAndVisible(); pump(0.4)
                }
                let base = cfg == "nohdr" ? 0 : HeaderMath.base(s.peek.metrics)
                let ys = (1...150).map { CGFloat($0) * 4 } + (1...150).map { 600 - CGFloat($0) * 4 }
                var per: [Double] = [], trk: [Double] = []
                for y in ys {
                    let t0 = cpuNs()
                    s.track(offset: CGPoint(x: 0, y: y + base), zoom: 1)
                    trk.append(cpuNs() - t0)
                    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.016))
                    per.append(cpuNs() - t0)
                }
                _ = counts
                if rep > 0 { firsts.append(per[0]); all += per.dropFirst(); tfirst.append(trk[0]); tall += trk.dropFirst() }
                s.track(offset: .zero, zoom: 1); w.isHidden = true
            }
            all.sort()
            let med = all[all.count / 2], p95 = all[Int(Double(all.count) * 0.95)], mean = all.reduce(0, +) / Double(all.count)
            print("CPU \(cfg) \(path) n=\(all.count) med_us=\(Int(med/1000)) p95_us=\(Int(p95/1000)) mean_us=\(Int(mean/1000)) first_us=\(Int(firsts.sorted()[firsts.count/2]/1000)) trkfirst_us=\(Int(tfirst.sorted()[tfirst.count/2]/1000)) trkmed_us=\(Int(tall.sorted()[tall.count/2]/1000))")
        }
    }
}
