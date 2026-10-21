import SwiftUI
import ScrollArbitration
import ZTronScrollView

/// Page 3: a real two-axis `ZTronScrollView` (900 x 1600 content) next to the stand-ins. It joins the page arbiter
/// through the library's own registration (`\.scrollArbiter` + the named coordinate space); the spike adds nothing
/// to its gestures. Offsets reach the recorder from `onZTronScrollDidScroll`.
struct ZTronPage: View {
    let index: Int
    let arbiter: ReferenceScrollArbiter
    let recorder: SequenceRecorder
    let state: ZTronScrollState

    var body: some View {
        ZTronScrollView([.horizontal, .vertical], state: state) {
            ZTronPageContent(index: index, recorder: recorder)
        }
        .onZTronScrollDidScroll { recorder.ztronScrolled($0.contentOffset) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("page.\(index).scroller")
        .ignoresSafeArea()
        .coordinateSpace(name: arbiter.coordinateSpaceName)
    }
}

private struct ZTronPageContent: View {
    let index: Int
    let recorder: SequenceRecorder
    @State private var taps = 0

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [.blue, .green, .yellow], startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(0.4)
            VStack(alignment: .leading, spacing: 12) {
                Text("page \(index) ZTronScrollView").font(.headline).accessibilityIdentifier("page.\(index)")
                Button("Tap") { taps += 1; recorder.buttonTapped() }
                    .buttonStyle(.bordered).accessibilityIdentifier("page.\(index).button")
                Text("\(taps)").accessibilityIdentifier("page.\(index).buttonCount").accessibilityLabel("\(taps)")
            }
            .padding(.top, 60)
            .padding(.leading, 40)
        }
        .frame(width: 900, height: 1600)
    }
}
