import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// Reviewer probe: an ambient animated scroll issued from the app's onAppear (same update as the container's
/// first appearance) must run its full duration, not end at the first-use warm-up's zero-duration transaction.
@MainActor
@Suite(.serialized)
struct ReviewAppearScrollTests {
    @Test(arguments: OSPath.allCases) func anAppearTimeAmbientScrollRunsItsDuration(path: OSPath) {
        let s = makeState(path)
        s.contentInsetAdjustmentBehavior = .never
        final class Log { var phases: [String] = [] }
        let log = Log()
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) {
                Color.yellow.frame(height: 3000)
            }
            .onAppear {
                withAnimation(.linear(duration: 1.2)) { s.scroll(to: CGPoint(x: 0, y: 600)) }
            })
        }
        pump(0.05); log.phases.append("t0.05 \(s.phase) y=\(s.contentOffset.y)")
        pump(0.25); log.phases.append("t0.30 \(s.phase) y=\(s.contentOffset.y)")
        pump(0.30); log.phases.append("t0.60 \(s.phase) y=\(s.contentOffset.y)")
        print("REVIEWPROBE \(path) \(log.phases)")
        #expect(s.phase == .animating, "mid-animation at 0.6 s of 1.2 s: \(log.phases)")
        pump(1.2)
        #expect(s.phase == .idle && s.contentOffset.y == 600, "\(s.phase) \(s.contentOffset.y)")
        unhost(w)
    }

    /// Same, issued after the first appearance (control).
    @Test(arguments: OSPath.allCases) func aLaterAmbientScrollRunsItsDuration(path: OSPath) {
        let s = makeState(path)
        s.contentInsetAdjustmentBehavior = .never
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) { Color.yellow.frame(height: 3000) })
        }
        pump(0.3)
        withAnimation(.linear(duration: 1.2)) { s.scroll(to: CGPoint(x: 0, y: 600)) }
        pump(0.6)
        print("REVIEWPROBE later \(path) \(s.phase) y=\(s.contentOffset.y)")
        #expect(s.phase == .animating)
        pump(1.2)
        #expect(s.phase == .idle && s.contentOffset.y == 600)
        unhost(w)
    }
}
