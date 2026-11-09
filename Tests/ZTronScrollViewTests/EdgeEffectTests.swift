import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

struct EdgeCountedStripes: View {
    let counter: Counter
    var body: some View {
        counter.runs += 1
        return VStack(spacing: 0) { ForEach(0..<40) { i in (i % 2 == 0 ? Color.black : Color.white).frame(height: 20) } }
    }
}

/// M8-5 (design M8 §7): scroll edge effects, measured beside a native `ScrollView`, and the `safeAreaBar` /
/// `backgroundExtensionEffect` twins.
@MainActor
@Suite(.serialized)
struct EdgeEffectTests {
    // MARK: resolution and math

    @Test func resolutionIsMemberFirstPerEdge() {
        let v: ZTronScrollView<Color> = ZTronScrollView { Color.red }
            .scrollEdgeEffectStyle(.hard, for: .top).scrollEdgeEffectStyle(.soft, for: .all).scrollEdgeEffectHidden(true, for: .bottom)
        #expect(v.chrome.edgeEffectStyle.top == .hard, "the inner (first) call wins")
        #expect(v.chrome.edgeEffectStyle.bottom == .soft && v.chrome.edgeEffectHidden.bottom == true)
        var twin = ChromeConfig()
        twin.edgeEffectStyle.set(.soft, for: .all, overwrite: true)
        twin.edgeEffectStyle.set(.hard, for: .leading, overwrite: true)
        twin.edgeEffectHidden.set(true, for: .top, overwrite: true)
        let r = EdgeEffectResolution.resolve(member: v.chrome, twin: twin)
        #expect(r.style.top == .hard && r.style.leading == .soft && r.hidden.top == true, "the member wins per edge")
        #expect(r.emulated(.top) == nil, "hidden wins over a style")
        #expect(r.emulated(.bottom) == nil && r.emulated(.leading) == .soft && r.emulated(.trailing) == .soft)
        #expect(EdgeEffectResolution.resolve(member: ChromeConfig(), twin: twin).emulated(.leading) == .hard)
        #expect(EdgeEffectResolution.resolve(member: ChromeConfig(), twin: ChromeConfig()).emulated(.top) == nil,
                "automatic emulates nothing below iOS 26")
        let nilStyle: ZTronScrollView<Color> = ZTronScrollView { Color.red }.scrollEdgeEffectStyle(nil, for: .top)
        #expect(nilStyle.chrome.edgeEffectStyle.top == .automatic)
    }

    @Test func theMirrorFollowsTheContentNearEachEdgeOnly() {
        // Inset 62 / 0, viewport 200, content 800: rest at −62, end at 600; reach 102.
        let r = { (o: CGFloat) in
            EdgeEffectMath.mirror(offset: o, insetStart: 62, insetEnd: 0, viewport: 200, scaledContent: 800, reach: EdgeEffectMath.reach(inset: 62))
        }
        #expect(r(-62) == (0, 102) && r(-80) == (0, 102), "rest and rubber band: nothing under the top edge")
        #expect(r(-61) == (1, 102) && r(38) == (100, 102))
        #expect(r(300) == (102, 102), "mid-content: both clamped, so the mirror does not move")
        #expect(r(560) == (102, 40) && r(600) == (102, 0) && r(640) == (102, 0))
        #expect(EdgeEffectMath.reach(inset: 92) == 132)
        var m = ScrollMetrics()
        m.viewportSize = CGSize(width: 200, height: 200)
        let unmeasured = ChromeSample(offset: CGPoint(x: 0, y: 0), zoom: 1, phase: .idle, metrics: m, overshoot: .zero)
        #expect(EdgeDistances(sample: unmeasured, axes: .vertical) == EdgeDistances(), "zero until the content is measured")
    }

    // MARK: beside a native ScrollView

    /// The scroll pocket UIKit draws (frame, alpha) and the pocket styles of the first `UIScrollView`, as the test reads them.
    static func pocket(_ w: UIWindow) -> String {
        var r: [String] = []
        func find(_ v: UIView) {
            if String(describing: type(of: v)) == "ScrollEdgeEffectView" {
                let f = v.convert(v.bounds, to: w)
                r.append("\(Int(f.minY))..\(Int(f.maxY))@\(v.alpha)")
            }
            v.subviews.forEach(find)
        }
        find(w)
        if #available(iOS 26, *), let sv = w.rootViewController.flatMap({ firstScrollView(in: $0.view, mirrors: true) }) {
            func n(_ e: UIScrollEdgeEffect) -> String { (e.style == .hard ? "h" : e.style == .soft ? "s" : "a") + (e.isHidden ? "H" : "") }
            r.append("t\(n(sv.topEdgeEffect))b\(n(sv.bottomEdgeEffect))")
        }
        return r.joined(separator: "+")
    }

    static func stripes() -> some View {
        VStack(spacing: 0) { ForEach(0..<40) { i in (i % 2 == 0 ? Color.black : Color.white).frame(height: 20) } }
    }

    static let offsets: [CGFloat] = [0, 1, 20, 31, 33, 100, 760, 790, 0, 100, 0]

    func compare(_ label: String, _ path: OSPath, native: some View, ours: (ZTronScrollState) -> some View) {
        let nw = host(native)
        pump(0.3)
        var n: [String] = []
        if let sv = firstScrollView(in: nw.rootViewController!.view) {
            for y in Self.offsets {
                sv.setContentOffset(CGPoint(x: 0, y: y - sv.adjustedContentInset.top), animated: false)
                pump(0.25)
                n.append(Self.pocket(nw))
            }
        }
        unhost(nw)
        let state = makeState(path)
        let ow = host(ours(state))
        pump(0.3)
        let first = Self.pocket(ow)
        var o: [String] = []
        for y in Self.offsets {
            state.setContentOffset(CGPoint(x: 0, y: y - state.adjustedContentInset.top), animated: false)
            pump(0.25)
            o.append(Self.pocket(ow))
        }
        unhost(ow)
        #expect(o == n, "\(label): native \(n) · ours \(o) · ours before the first offset \(first)")
    }

    /// iOS 26+: the pocket over our content has the frame, the alpha at each offset (bar threshold, hard stays on once
    /// shown) and the styles of a native `ScrollView`'s; below 26 neither draws one.
    @Test(arguments: OSPath.allCases) func thePocketMatchesANativeScrollView(path: OSPath) {
        withOSPath(path) {
            compare("plain", path, native: ScrollView { Self.stripes() }, ours: { ZTronScrollView(state: $0) { Self.stripes() } })
            compare("nav", path,
                    native: NavigationView { ScrollView { Self.stripes() }.navigationTitle("T").navigationBarTitleDisplayMode(.inline) }
                        .navigationViewStyle(.stack),
                    ours: { s in NavigationView { ZTronScrollView(state: s) { Self.stripes() }.navigationTitle("T").navigationBarTitleDisplayMode(.inline) }
                        .navigationViewStyle(.stack) })
            compare("bar30", path, native: ScrollView { Self.stripes() }.ztronSafeAreaBar(edge: .top) { Color.clear.frame(height: 30) },
                    ours: { ZTronScrollView(state: $0) { Self.stripes() }.ztronSafeAreaBar(edge: .top) { Color.clear.frame(height: 30) } })
            compare("bottomBar", path, native: ScrollView { Self.stripes() }.ztronSafeAreaBar(edge: .bottom) { Color.clear.frame(height: 30) },
                    ours: { ZTronScrollView(state: $0) { Self.stripes() }.ztronSafeAreaBar(edge: .bottom) { Color.clear.frame(height: 30) } })
            compare("twin.hard", path, native: ScrollView { Self.stripes() }.ztronScrollEdgeEffectStyle(.hard, for: .top),
                    ours: { ZTronScrollView(state: $0) { Self.stripes() }.ztronScrollEdgeEffectStyle(.hard, for: .top) })
            compare("twin.hidden", path, native: ScrollView { Self.stripes() }.ztronScrollEdgeEffectHidden(true, for: .top),
                    ours: { ZTronScrollView(state: $0) { Self.stripes() }.ztronScrollEdgeEffectHidden(true, for: .top) })
            if #available(iOS 26, *) {
                compare("member.hard.bottom", path,
                        native: ScrollView { Self.stripes() }.scrollEdgeEffectStyle(.hard, for: .bottom).safeAreaBar(edge: .bottom) { Color.clear.frame(height: 30) },
                        ours: { ZTronScrollView(state: $0) { Self.stripes() }.scrollEdgeEffectStyle(.hard, for: .bottom)
                            .safeAreaBar(edge: .bottom) { Color.clear.frame(height: 30) } })
                compare("member.hidden", path, native: ScrollView { Self.stripes() }.scrollEdgeEffectHidden(true, for: .top),
                        ours: { ZTronScrollView(state: $0) { Self.stripes() }.scrollEdgeEffectHidden(true, for: .top) })
            }
        }
    }

    /// The mirror takes no touch and no scroll, adds no scroll view below iOS 26, and scrolling past both edges re-runs
    /// no content body.
    @Test(arguments: OSPath.allCases) func theMirrorIsInertAndReRunsNoContent(path: OSPath) {
        withOSPath(path) {
            let state = makeState(path)
            let counter = Counter()
            let w = host(ZTronScrollView(state: state) { EdgeCountedStripes(counter: counter) })
            pump(0.3)
            let runs = counter.runs
            for y in [1, 50, 300, 640, 0] as [CGFloat] {
                state.setContentOffset(CGPoint(x: 0, y: y - state.adjustedContentInset.top), animated: false)
                pump(0.15)
            }
            #expect(counter.runs == runs, "scrolling re-runs no content body")
            let mirror = w.rootViewController.flatMap { firstScrollView(in: $0.view, mirrors: true) }
            if #available(iOS 26, *) {
                guard let mirror else { Issue.record("no mirror on 26+"); unhost(w); return }
                #expect(!mirror.isScrollEnabled && !mirror.isUserInteractionEnabled && isEdgePocketMirror(mirror))
                let hit = w.hitTest(CGPoint(x: 100, y: 150), with: nil)
                #expect(hit.map { !$0.isDescendant(of: mirror) } ?? true, "the mirror takes no touch")
            } else {
                #expect(mirror == nil, "no native effect, no mirror below iOS 26")
            }
            unhost(w)
        }
    }

    /// A native `onScrollGeometryChange` / `onScrollPhaseChange` written above our view sees only our view (bridged, as
    /// without the mirror), never the mirror: the mirror is UIKit's, not one of SwiftUI's (a SwiftUI mirror was observed,
    /// measured 27.0: extra calls with its clamped offsets and phases).
    @Test(arguments: OSPath.allCases) func nativeScrollObserversAboveOurViewSeeNoMirror(path: OSPath) {
        guard #available(iOS 18, *) else { return }
        func observed(hidden: Bool) -> [String] {
            withOSPath(path) {
                let state = makeState(path)
                let log = SeqLog()
                let w = host(ZTronScrollView(state: state) { Self.stripes() }
                    .scrollEdgeEffectStyle(.hard, for: .all)
                    .scrollEdgeEffectHidden(hidden, for: .all)
                    .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y }) { _, new in log.entries.append("g\(Int(new))") }
                    .onScrollPhaseChange { old, new in log.entries.append("p\(old)>\(new)") })
                pump(0.3)
                if #available(iOS 26, *) {
                    #expect((w.rootViewController.flatMap { firstScrollView(in: $0.view, mirrors: true) } != nil) == !hidden)
                }
                for y in Self.offsets {
                    state.setContentOffset(CGPoint(x: 0, y: y - state.adjustedContentInset.top), animated: false)
                    pump(0.1)
                }
                state.beginTracking()
                pump(0.05)
                state.endTracking()
                pump(0.2)
                unhost(w)
                return log.entries
            }
        }
        let bare = observed(hidden: true), mirrored = observed(hidden: false)
        #expect(mirrored == bare, "no mirror \(bare) · mirror \(mirrored)")
    }

    /// The twin's bar is a safe-area inset for our content exactly as for a native `ScrollView` (every OS).
    @Test(arguments: OSPath.allCases) func theSafeAreaBarTwinInsetsLikeNative(path: OSPath) {
        let nw = host(ScrollView { Self.stripes() }.ztronSafeAreaBar(edge: .top, spacing: 4) { Color.clear.frame(height: 30) })
        pump(0.3)
        let native = nw.rootViewController.flatMap { firstScrollView(in: $0.view) }?.adjustedContentInset.top
        unhost(nw)
        withOSPath(path) {
            let state = makeState(path)
            let w = host(ZTronScrollView(state: state) { Self.stripes() }.ztronSafeAreaBar(edge: .top, spacing: 4) { Color.clear.frame(height: 30) })
            pump(0.3)
            #expect(state.adjustedContentInset.top == native, "native \(String(describing: native)) · ours \(state.adjustedContentInset.top)")
            unhost(w)
        }
    }

    /// The twins apply SwiftUI's own modifiers on iOS 26+ (a native `ScrollView` below takes the style).
    @Test func theTwinsGiveANativeScrollViewTheNativeStyle() {
        guard #available(iOS 26, *) else { return }
        let w = host(ScrollView { Self.stripes() }.ztronScrollEdgeEffectStyle(.hard, for: .top).ztronScrollEdgeEffectHidden(true, for: .bottom))
        pump(0.3)
        let sv = w.rootViewController.flatMap { firstScrollView(in: $0.view) }
        #expect(sv?.topEdgeEffect.style == .hard && sv?.bottomEdgeEffect.isHidden == true)
        unhost(w)
        let e = host(Color.red.frame(height: 50).ztronBackgroundExtensionEffect())
        pump(0.1)
        unhost(e)
    }
}
