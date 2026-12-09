import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// d100-seams2 item 85: the parity target. A native `ScrollView` + `ScrollViewReader` in the same sequences the library's
/// `SeamProbeTests.anUnanimatedStopKeepsNoResidual` draws (an animated scroll interrupted half way by an unanimated /
/// animated `scrollTo`): what does the platform draw per display frame? Printed lines start with `NATIVEPROBE`.
@MainActor
@Suite(.serialized)
struct NativeSeamParityTests {
    typealias F = HeaderFittingContentTests

    final class Box { var proxy: ScrollViewProxy? }

    struct NativeHost: View {
        let box: Box
        var body: some View {
            ScrollViewReader { p in
                let _ = { box.proxy = p }()
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(0..<40, id: \.self) { i in
                            (i == 0 ? F.color(F.contentMarker) : Color(white: i % 2 == 0 ? 0.8 : 0.6)).frame(height: 60).id(i)
                        }
                    }
                }
            }
        }
    }

    enum Interrupt: String, CaseIterable, Sendable { case unanimated, animated, disabledTransaction }

    @Test(arguments: Interrupt.allCases)
    func nativeScrollToInterruptedByScrollTo(_ kind: Interrupt) async {
        let box = Box()
        let w = hostDriven(NativeHost(box: box))
        let sampler = F.Sampler()
        sampler.start(w)
        defer { sampler.stop(); unhost(w) }
        pump(0.5)
        guard let proxy = box.proxy else { Issue.record("no proxy"); return }
        sampler.tick(nil)
        let y0 = F.frames(of: F.contentMarker, in: w).first?.minY ?? 0
        let tStart = CACurrentMediaTime()
        withAnimation(.easeInOut(duration: 0.8)) { proxy.scrollTo(12, anchor: .top) }
        pump(0.15)
        sampler.tick(nil)
        let t1 = CACurrentMediaTime()
        let atStop = F.frames(of: F.contentMarker, in: w).first?.minY ?? 0
        switch kind {
        case .unanimated: proxy.scrollTo(6, anchor: .top)
        case .animated: withAnimation(.easeInOut(duration: 0.8)) { proxy.scrollTo(6, anchor: .top) }
        case .disabledTransaction:
            var t = Transaction(animation: nil); t.disablesAnimations = true
            withTransaction(t) { proxy.scrollTo(6, anchor: .top) }
        }
        pump(1.4)
        let ys = F.frames(of: F.contentMarker, in: w).isEmpty ? [] : sampler.since(t1).compactMap { $0.content }
        let settled = ys.last ?? 0
        var away: CGFloat = 0
        for y in ys.dropFirst(2) { away = max(away, abs(y - settled)) }
        let traj = sampler.since(tStart).compactMap { s in s.content.map { String(format: "%.2f:%.0f", s.t - tStart, $0) } }
        print("NATIVEPROBE traj \(kind) (interrupt at \(String(format: "%.2f", t1 - tStart))): \(traj.joined(separator: " "))")
        print("NATIVEPROBE \(kind): start \(y0) at stop \(atStop) settled \(settled) (row 6 top: \(y0 - 360)); first \(ys.prefix(14).map { String(format: "%.1f", $0) }); max |y - settled| after 2 frames \(away); \(F.motion(sampler.since(t1).compactMap { s in s.content.map { (s.t, $0) } }))")
    }
}
