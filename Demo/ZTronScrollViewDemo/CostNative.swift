import SwiftUI
import QuartzCore
import os

/// cost-K (D76 cost spike, scratch only): native SwiftUI references for the engine's cost, no ZTronScrollView.
/// `-ZTronScreen costnative -CKNS <s> [-CKNWhat all|para] [-CKNScroll 0|1]`: the seam lab's header (red, 240 pt, the 24 pt
/// bold header text centred, the 12-sentence paragraph at the bottom) whose text grows natively 1 → s over 1 s after 1 s,
/// held 1 s, back over 1 s. `all` grows both texts (24·s, 15·s pt), `para` only the paragraph; `-CKNScroll 1` puts it at the top of a
/// native `ScrollView` with rows below and grows the header's height to 240·s (a native stretchy header with crisp text).
struct CostNativeScreen: View {
    static func arg(_ n: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: n), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    let target = CGFloat(Double(CostNativeScreen.arg("-CKNS") ?? "2.5") ?? 2.5)
    let all = (CostNativeScreen.arg("-CKNWhat") ?? "all") == "all"
    let scroll = CostNativeScreen.arg("-CKNScroll") == "1"
    @State private var s: CGFloat = 1

    var body: some View {
        Group {
            if scroll {
                ScrollView {
                    VStack(spacing: 0) {
                        CostNativeHeader(s: s, all: all, grow: true)
                        rows
                    }
                }
            } else {
                VStack(spacing: 0) {
                    CostNativeHeader(s: s, all: all, grow: false)
                    rows
                    Spacer(minLength: 0)
                }
            }
        }
        .background(Color.blue.ignoresSafeArea())
        .task {
            VerifyLab.start()
            let delay = Spike28Lab.arg("-ZTronSpikePullDelay").flatMap(Double.init) ?? 1
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            print(String(format: "SPIKE28 pull start t=%.4f", CACurrentMediaTime()))
            os_signpost(.event, log: costPOI, name: "pull")
            let dur = Spike28Lab.arg("-ZTronSpikePullDur").flatMap(Double.init) ?? 1
            let hold = Spike28Lab.arg("-ZTronSpikePullHold").flatMap(Double.init) ?? 1
            withAnimation(.easeInOut(duration: dur)) { s = target }
            try? await Task.sleep(nanoseconds: UInt64((dur + hold) * 1_000_000_000))
            print(String(format: "SPIKE28 release start t=%.4f", CACurrentMediaTime()))
            os_signpost(.event, log: costPOI, name: "release")
            withAnimation(.easeInOut(duration: dur)) { s = 1 }
        }
    }

    var rows: some View {
        ForEach(0..<12, id: \.self) { i in
            Text("Row \(i)").frame(maxWidth: .infinity, minHeight: 60).background(i % 2 == 0 ? Color.yellow : Color.green)
        }
    }
}

nonisolated struct CostNativeHeader: View, Animatable {
    var s: CGFloat
    let all: Bool
    let grow: Bool
    var animatableData: CGFloat { get { s } set { s = newValue } }
    var body: some View {
        ZStack {
            Color.red
            Text("Stretch Aa 0123").font(.system(size: 24 * (all ? s : 1), weight: .bold)).foregroundColor(.black)
                .multilineTextAlignment(.center).padding(.horizontal, 16)
            Text(String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 12))
                .font(.system(size: 15 * s)).foregroundColor(.black).multilineTextAlignment(.leading)
                .frame(width: 360 * s)
                .padding(.bottom, 8)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: 240 * (grow ? s : 1))
    }
}
