import SwiftUI
import ZTronScrollView

// M8b-3 R5: the seam lab (`-ZTronScreen seamlab`). A full-screen scaling-header scroll view drawn in pure colors so a
// screen recording can be classified per pixel (scripts/seam/analyze.py): pure blue background (also behind the
// content), a pure red header filling its live frame, a pure green first row (80 pt), then 40 rows alternating pure
// yellow / pure magenta (60 pt). No text in the measured column.
// `-ZTronHeaderSize fixed|aspect|fit` (fixed = .fixed(min: 64, max: 240), aspect = .aspectRatio(16/9, min: 64),
// fit = .fit(min: 64) over a 16:9 red view), `-ZTronHeaderBehavior preserve|stretch`, `-ZTronSeamStart rest|half|collapsed`
// (half = snapHeader(.progress(0.5), animated: false) before the first layout; collapsed = snapHeader(.collapsed)), `-ZTronSeamInset <pt>`
// (contentInset.top: the analyzer's control, a known gap between the header's bottom and the content's top).
// The white square at the bottom-trailing corner (`seam.width`) animates the scroll view's width between full and 60 %
// of the screen (easeInOut 1.2 s), centered: an app-driven animated viewport resize.

enum SeamLab {
    static let red = Color(red: 1, green: 0, blue: 0)
    static let green = Color(red: 0, green: 1, blue: 0)
    static let blue = Color(red: 0, green: 0, blue: 1)
    static let yellow = Color(red: 1, green: 1, blue: 0)
    static let magenta = Color(red: 1, green: 0, blue: 1)

    static var size: ZTronHeaderSize {
        switch HeaderDemo.argument("-ZTronHeaderSize", "fixed") {
        case "aspect": return .aspectRatio(16.0 / 9.0, min: 64)
        case "fit": return .fit(min: 64)
        default: return .fixed(min: 64, max: 240)
        }
    }

    static var isFit: Bool { HeaderDemo.argument("-ZTronHeaderSize", "fixed") == "fit" }

    static var behavior: ZTronHeaderScalingBehavior {
        HeaderDemo.argument("-ZTronHeaderBehavior", "preserve") == "stretch" ? .stretch : .preserve
    }

    static var startsHalf: Bool { HeaderDemo.argument("-ZTronSeamStart", "rest") == "half" }
    static var startsCollapsed: Bool { HeaderDemo.argument("-ZTronSeamStart", "rest") == "collapsed" }

    static var inset: CGFloat { CGFloat(Double(HeaderDemo.argument("-ZTronSeamInset", "0")) ?? 0) }
}

struct SeamLabScreen: View {
    @State private var state: ZTronScrollState = {
        let s = ZTronScrollState()
        s.contentInset.top = SeamLab.inset
        // Queued before the first layout: applied unanimated once the header, viewport and content are known.
        if SeamLab.startsHalf { s.snapHeader(to: .progress(0.5), animated: false) }
        if SeamLab.startsCollapsed { s.snapHeader(to: .collapsed, animated: false) }
        return s
    }()
    @State private var narrow = false

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .bottomTrailing) {
                // Laid out in the safe area like a native ScrollView: the library extends the viewport to the screen
                // edges it touches and reserves the safe area in adjustedContentInset (top0 = the safe-area top).
                ZTronScrollView(.vertical, state: state) { SeamLabContent() }
                    .scrollIndicators(.hidden)
                    .withScalingHeader(size: SeamLab.size, scalingBehavior: SeamLab.behavior) { _ in SeamLabHeader() }
                    .background(SeamLab.blue)
                    .frame(width: narrow ? g.size.width * 0.6 : g.size.width, height: g.size.height)
                    .frame(maxWidth: .infinity)
                Button {
                    withAnimation(.easeInOut(duration: 1.2)) { narrow.toggle() }
                } label: {
                    Color.white.frame(width: 24, height: 24)
                }
                .accessibilityIdentifier("seam.width")
                .padding(.trailing, 4)
                .padding(.bottom, 4)
            }
        }
        .background(SeamLab.blue.ignoresSafeArea())
        .overlay(SeamLabRefs())
    }
}

/// Spike C: `-ZTronSeamRefs` draws the rotation lab's four white reference squares (6, 9, 12, 15 pt at fixed window points,
/// over everything) so scripts/seam/rotlab.py --seam can measure the header and the content in WINDOW coordinates per
/// frame, and dumps the library's DEBUG event log to the unified log (`SEAMEV`) twice a second.
struct SeamLabRefs: View {
    static let on = ProcessInfo.processInfo.arguments.contains("-ZTronSeamRefs")
    @State private var dumped = 0

    var body: some View {
        if Self.on {
            ZStack(alignment: .topLeading) {
                Color.clear
                ForEach(0..<4, id: \.self) { i in
                    let r = RotLab.refs[i]
                    Color.white.frame(width: r.s, height: r.s).padding(.leading, r.x).padding(.top, r.y)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            #if DEBUG
            .onAppear { ZTronRenderCounters.eventCapacity = 400 }
            .onReceive(Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()) { _ in
                let ev = ZTronRenderCounters.events
                for e in ev where (Int(e.prefix(while: { $0 != "@" })) ?? 0) > dumped { NSLog("SEAMEV %@", e) }
                if let last = ev.last, let n = Int(last.prefix(while: { $0 != "@" })) { dumped = max(dumped, n) }
            }
            #endif
        }
    }
}

/// The header: pure red filling the live frame. Under `.fit` a 16:9 red view measures W · 9/16 at the proposed width.
struct SeamLabHeader: View {
    var body: some View {
        if SeamLab.isFit {
            SeamLab.red
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .background(SeamLab.red)
        } else {
            SeamLab.red
        }
    }
}

struct SeamLabContent: View {
    var body: some View {
        VStack(spacing: 0) {
            SeamLab.green.frame(height: 80)
            ForEach(0..<40, id: \.self) { i in
                (i % 2 == 0 ? SeamLab.yellow : SeamLab.magenta).frame(height: 60)
            }
        }
        .frame(maxWidth: .infinity)
        .background(SeamLab.blue)
    }
}
