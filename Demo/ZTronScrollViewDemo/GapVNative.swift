import SwiftUI
import QuartzCore

/// gap-V (D76 gaps skeptic, scratch only): native SwiftUI counterparts of pre-existing findings (no ZTronScrollView).
/// `-ZTronScreen gvnative -GVNScene hidden0|scrolled|contain|bgidiom|scaled [-GVNScale 1.08]`.
struct GapVNativeScreen: View {
    static func arg(_ n: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: n), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    let scene = GapVNativeScreen.arg("-GVNScene") ?? "contain"
    @State private var on = true
    @State private var taps = 0
    @State private var text = "f"

    var header: some View {
        ZStack {
            Color.red
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Toggle("", isOn: $on).labelsHidden()
                    Button("Tap \(taps)") { taps += 1 }.foregroundColor(.black).accessibilityIdentifier("spike.button")
                    TextField("f", text: $text).frame(width: 60).background(Color.white)
                }
                Text("Stretch Aa 0123").font(.system(size: 24, weight: .bold)).foregroundColor(.black)
            }
        }
        .frame(height: 240)
    }

    var rows: some View {
        ForEach(0..<20, id: \.self) { i in
            Text("Row \(i)").frame(maxWidth: .infinity, minHeight: 60).background(i % 2 == 0 ? Color.yellow : Color.green).id(i)
        }
    }

    var body: some View {
        // testGapA taps "Reset" on custom screens: kept outside the scroll view (a tap on an off-screen button scrolls).
        ZStack(alignment: .bottom) {
            scenes
            if scene != "scaled" { Button("Reset") {}.padding(.bottom, 40) }
        }
    }

    @ViewBuilder var scenes: some View {
        switch scene {
        case "hidden0":
            // The ZTron chrome's hidden-header modifiers on a native header of visible height 0.
            ScrollView {
                VStack(spacing: 0) {
                    header.frame(height: 0, alignment: .top).clipped().allowsHitTesting(false).accessibilityHidden(true)
                    rows
                }
            }
        case "scrolled":
            // A native header scrolled past its height (600 pt).
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        header
                        rows
                    }
                }
                .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo(6, anchor: .top) } }
            }
        case "bgidiom":
            // The library's header-background idiom on a native header.
            ScrollView {
                VStack(spacing: 0) {
                    header.background(Color.red.accessibilityRepresentation { Color.clear.accessibilityHidden(true) }.accessibilityHidden(true))
                        .accessibilityElement(children: .contain)
                    rows
                }
            }
        case "scaled":
            // SwiftUI's own magnified text bitmap (the D69 rendering) without ZTronScrollView.
            let s = CGFloat(Double(GapVNativeScreen.arg("-GVNScale") ?? "1.08") ?? 1.08)
            VStack(spacing: 0) {
                ZStack { Color.red; Text("Stretch Aa 0123").font(.system(size: 24, weight: .bold)).foregroundColor(.black) }
                    .frame(height: 240).scaleEffect(s, anchor: .top)
                Spacer()
                Button("Reset") {}
            }
        default:
            // "contain": a native header as a .contain container (the frame XCUI reports for it), with a plain background.
            ScrollView {
                VStack(spacing: 0) {
                    header.background(Color.red).accessibilityElement(children: .contain)
                    rows
                }
            }
        }
    }
}

/// gap-V C2 counterpart `-ZTronGVNativeScale <s>` (`-ZTronGVNativeScaleWhat para|text`, default para): the P15/P25
/// paragraph (or a second copy of the header text) magnified NATIVELY by a render-time `.scaleEffect` animated 1 → s
/// over 1 s after 1 s, held 1 s, back over 1 s, with no ZTron pull: the first-frame cost of a plain SwiftUI magnification.
struct GapVNativeScale: View {
    static var target: CGFloat? { Spike28Lab.arg("-ZTronGVNativeScale").flatMap(Double.init).map { CGFloat($0) } }
    static var what: String { Spike28Lab.arg("-ZTronGVNativeScaleWhat") ?? "para" }
    let target: CGFloat
    @State private var s: CGFloat = 1
    var body: some View {
        Group {
            if Self.what == "text" {
                SpikeHeaderText().scaleEffect(s, anchor: .center)
            } else {
                VerifyPara().scaleEffect(s, anchor: .bottom).padding(.bottom, 8)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            print(String(format: "SPIKE28 pull start t=%.4f", CACurrentMediaTime()))
            withAnimation(.easeInOut(duration: 1)) { s = target }
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            print(String(format: "SPIKE28 release start t=%.4f", CACurrentMediaTime()))
            withAnimation(.easeInOut(duration: 1)) { s = 1 }
        }
    }
}
