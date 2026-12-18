import SwiftUI
import ZTronScrollView
#if canImport(UIKit)
import UIKit
#endif

/// N-b: nested arbitration (docs/design/NESTED-arbitration.md). An outer paging `ZTronScrollView` (3 pages) whose page 0
/// is a 16:9 zoomer (`ZTronScrollView([.horizontal, .vertical])`, zoom 1…4, double tap), page 1 a plain vertical list,
/// page 2 static text. The inner's policy comes from `-ZTronNestedPolicy automatic|innerWhenZoomed|independent|inner|outer`
/// (default `.automatic`). The readout (Snapshot) lives outside both scrollers and reads their states.
/// Item 131: `-ZTronNestedStartPage <n>` starts the outer on page n (Reset puts ours back there). `-ZTronNativeScroll` is the
/// native baseline (iOS 17+): SwiftUI's paging `ScrollView` with the same three pages, page 0 a two-axis `ScrollView` whose
/// content fits and does not bounce (`.basedOnSize`: a zoomer at its minimum scale, as a `UIScrollView` with no
/// `alwaysBounce…`), page 1 a vertical `ScrollView` list; the readout reads UIKit's offsets (`z` stays 1).
struct NestedPagerScreen: View {
    static let page = CGSize(width: 300, height: 220)
    private static let keys = ["content.body", "pan.catch"]
    @State private var outer: ZTronScrollState
    @State private var zoomer = ZTronScrollState()
    @State private var list = ZTronScrollState()
    @State private var snapshot: [String: Int] = [:]
    @State private var stateInfo = ""

    init() {
        let s = ZTronScrollState()
        s.isPagingEnabled = true
        _outer = State(initialValue: s)
    }

    private static var policyName: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronNestedPolicy"), i + 1 < a.count { return a[i + 1] }
        return "automatic"
    }

    private static let native = ProcessInfo.processInfo.arguments.contains("-ZTronNativeScroll")
    private static let startPage: Int = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronNestedStartPage"), i + 1 < a.count { return Int(a[i + 1]) ?? 0 }
        return 0
    }()

    private static var policy: ZTronNestedScrollPolicy {
        switch policyName {
        case "innerWhenZoomed": return .innerWhenZoomed
        case "independent": return .independent
        case "inner": return .inner
        case "outer": return .outer
        default: return .automatic
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Button("Reset") { reset() }.accessibilityIdentifier("Reset")
                Button("Snapshot") { takeSnapshot() }.accessibilityIdentifier("Snapshot")
            }
            Group {
                if Self.native { nativePager } else { ZTronScrollView(.horizontal, state: outer) { row } }
            }
                .frame(width: Self.page.width, height: Self.page.height)
                .border(Color.gray)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("nested.outer")
            VStack(spacing: 0) {
                ForEach(Self.keys, id: \.self) { CounterRow(key: $0, value: snapshot[$0] ?? 0) }
            }
            Text(stateInfo).font(.caption2).accessibilityIdentifier("stateInfo").accessibilityValue(stateInfo)
        }
        .padding(8)
    }

    /// The native baseline (item 131): SwiftUI's paging `ScrollView`, started on `startPage`.
    @ViewBuilder private var nativePager: some View {
        if #available(iOS 17, *) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        ScrollView([.horizontal, .vertical]) { NestedZoomerContent() }
                            .scrollBounceBehavior(.basedOnSize)
                            .frame(width: Self.page.width, height: Self.page.height).id(0)
                        ScrollView(.vertical) { NestedListContent() }
                            .frame(width: Self.page.width, height: Self.page.height).id(1)
                        NestedTextContent()
                            .frame(width: Self.page.width, height: Self.page.height).id(2)
                    }
                }
                .scrollTargetBehavior(.paging)
                .onAppear { if Self.startPage > 0 { proxy.scrollTo(Self.startPage, anchor: .leading) } }
            }
        } else {
            Text("The native baseline needs iOS 17")
        }
    }

    private var row: some View {
        HStack(spacing: 0) {
            ZTronScrollView([.horizontal, .vertical], state: zoomer) { NestedZoomerContent() }
                .zoomRange(min: .absolute(1), max: .absolute(4))
                .doubleTapToZoom()
                .nestedScrollPolicy(Self.policy)
                .frame(width: Self.page.width, height: Self.page.height)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("nested.zoomer")
            ZTronScrollView(.vertical, state: list) { NestedListContent() }
                .frame(width: Self.page.width, height: Self.page.height)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("nested.list")
            NestedTextContent()
                .frame(width: Self.page.width, height: Self.page.height)
        }
    }

    private func reset() {
        for s in [outer, zoomer, list] {
            s.stopScrollingAndZooming()
            s.setZoomScale(1, animated: false)
            s.setContentOffset(.zero, animated: false)
        }
        if Self.startPage > 0 {
            outer.setContentOffset(CGPoint(x: Self.page.width * CGFloat(Self.startPage), y: 0), animated: false)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            #if DEBUG
            ZTronRenderCounters.reset()
            #endif
        }
    }

    private func takeSnapshot() {
        #if DEBUG
        snapshot = ZTronRenderCounters.snapshot
        #endif
        var o = outer.contentOffset, z = zoomer.contentOffset, l = list.contentOffset
        #if canImport(UIKit)
        if Self.native { (o, l, z) = NestedNativeProbe.read() }
        #endif
        let og = outer.geometry
        stateInfo = String(format: "policy=%@ page=%d ox=%.2f z=%.4f ix=%.2f iy=%.2f ly=%.2f ophase=%d iphase=%d lphase=%d ocw=%.0f ovw=%.0f icw=%.0f",
                           Self.policyName, Int((o.x / Self.page.width).rounded()), o.x, zoomer.zoomScale, z.x, z.y, l.y,
                           outer.phase.rawValue, zoomer.phase.rawValue, list.phase.rawValue,
                           og.contentSize.width, og.containerSize.width, zoomer.geometry.contentSize.width)
    }
}

/// 16:9 content at the page width; the body counts itself and has no inputs.
struct NestedZoomerContent: View {
    var body: some View {
        #if DEBUG
        ZTronRenderCounters.increment("content.body")
        #endif
        return ZStack {
            LinearGradient(colors: [.blue, .green, .yellow, .orange], startPoint: .leading, endPoint: .trailing)
            VStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { r in
                    HStack(spacing: 0) {
                        ForEach(0..<8, id: \.self) { c in
                            Text("\(r),\(c)").font(.system(size: 9)).frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
        }
        .aspectRatio(16.0 / 9.0, contentMode: .fit)
        .frame(width: NestedPagerScreen.page.width)
    }
}

struct NestedListContent: View {
    var body: some View {
        #if DEBUG
        ZTronRenderCounters.increment("content.body")
        #endif
        return VStack(spacing: 0) {
            ForEach(0..<40, id: \.self) { i in
                Text("Row \(i)").frame(width: NestedPagerScreen.page.width, height: 44)
                    .background(i % 2 == 0 ? Color.blue.opacity(0.12) : Color.green.opacity(0.12))
            }
        }
    }
}

struct NestedTextContent: View {
    var body: some View {
        #if DEBUG
        ZTronRenderCounters.increment("content.body")
        #endif
        return Text("Page 3").font(.title).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.orange.opacity(0.3))
    }
}

#if canImport(UIKit)
/// The native baseline's offsets from UIKit (item 131, demo only, as `NativeScrollProbe`): outer = the outermost
/// `UIScrollView`, list = the one whose content is taller than its bounds, zoomer = the other one. Relative to the resting
/// position (`contentOffset + adjustedContentInset`).
@MainActor enum NestedNativeProbe {
    static func read() -> (outer: CGPoint, list: CGPoint, zoomer: CGPoint) {
        guard let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) else { return (.zero, .zero, .zero) }
        var all: [UIScrollView] = []
        func walk(_ v: UIView) {
            if let sv = v as? UIScrollView, !(v is UITableView), !(v is UICollectionView) { all.append(sv) }
            v.subviews.forEach(walk)
        }
        walk(window)
        func rest(_ sv: UIScrollView) -> CGPoint {
            CGPoint(x: sv.contentOffset.x + sv.adjustedContentInset.left, y: sv.contentOffset.y + sv.adjustedContentInset.top)
        }
        guard let outer = all.first(where: { sv in !all.contains { $0 !== sv && sv.isDescendant(of: $0) } }) else {
            return (.zero, .zero, .zero)
        }
        var list = CGPoint.zero, zoomer = CGPoint.zero
        for sv in all where sv !== outer {
            if sv.contentSize.height > sv.bounds.height + 1 { list = rest(sv) } else { zoomer = rest(sv) }
        }
        return (rest(outer), list, zoomer)
    }
}
#endif
