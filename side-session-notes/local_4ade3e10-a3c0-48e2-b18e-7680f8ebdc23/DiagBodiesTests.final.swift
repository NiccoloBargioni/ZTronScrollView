import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

private struct PrintingContent: View {
    let counts: BodyCount
    @State private var n = 0
    var body: some View {
        let _ = Self._printChanges()
        counts.bodies += 1
        return Color.red.frame(height: 1000).onAppear { counts.appears += 1 }
    }
}

private struct DiagParent: View {
    @ObservedObject var model: TallModel
    let state: ZTronScrollState
    let counts: BodyCount
    let wrap: Int
    var body: some View {
        switch wrap {
        case 2:
            ScrollView(.vertical) { PrintingContent(counts: counts); Color.blue.frame(height: model.tall ? 200 : 100) }
        case 3:
            VStack { PrintingContent(counts: counts); Color.blue.frame(height: model.tall ? 200 : 100) }
        case 4:
            ScrollView(.vertical) { VStack { PrintingContent(counts: counts); Color.blue.frame(height: model.tall ? 200 : 100) } }
        case 1:
            ZTronScrollView(.vertical, state: state) { VStack { PrintingContent(counts: counts); Color.blue.frame(height: model.tall ? 200 : 100) } }
        default:
            ZTronScrollView(.vertical, state: state) { PrintingContent(counts: counts); Color.blue.frame(height: model.tall ? 200 : 100) }
        }
    }
}

@MainActor
@Suite(.serialized)
struct DiagBodiesTests {
    @Test(arguments: OSPath.allCases) func timeline(path: OSPath) {
        for wrap in [0, 1, 2, 3] {
            print("DIAG-BEGIN \(path)")
            let s = makeState(path), counts = BodyCount(), model = TallModel()
            let w = withOSPath(path) { host(DiagParent(model: model, state: s, counts: counts, wrap: wrap)) }
            let t0 = counts.bodies
            pump(0.5)
            let t1 = counts.bodies
            print("DIAG-RESIZE")
            withOSPath(path) { model.tall = true; pump(0.3) }
            let t2 = counts.bodies
            withOSPath(path) { model.tall = false; pump(0.3) }
            let t3 = counts.bodies
            print("DIAG|\(path)|wrap=\(wrap)|afterHost=\(t0) settled=\(t1) resize1=\(t2) resize2=\(t3) size=\(s.peek.metrics.contentSize)")
            _ = w
        }
    }
}
