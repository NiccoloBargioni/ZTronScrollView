import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// Global frames recorded by `FrameProbe`, by key.
@MainActor final class FrameBox { var frames: [String: CGRect] = [:] }

/// A background `GeometryReader` writing its global frame into `box` under `key`.
struct FrameProbe: View {
    let box: FrameBox
    let key: String
    var body: some View {
        GeometryReader { g in
            Color.clear.onAppear { box.frames[key] = g.frame(in: .global) }
                .onChangeCompat(of: g.frame(in: .global)) { box.frames[key] = $0 }
        }
    }
}

/// What one hosted scroll view shows at rest: the content's global frame, the adjusted inset and the offset.
struct ContentMeasure: Equatable, CustomStringConvertible {
    var frame: CGRect
    var adjusted: EdgeInsets
    var offset: CGPoint

    var description: String { "frame \(frame) adjusted \(adjusted) offset \(offset)" }

    func matches(_ other: ContentMeasure, tolerance t: CGFloat = 0.5) -> Bool {
        func near(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= t }
        return near(frame.minX, other.frame.minX) && near(frame.minY, other.frame.minY)
            && near(frame.width, other.frame.width) && near(frame.height, other.frame.height)
            && near(adjusted.top, other.adjusted.top) && near(adjusted.leading, other.adjusted.leading)
            && near(adjusted.bottom, other.adjusted.bottom) && near(adjusted.trailing, other.adjusted.trailing)
            && near(offset.x, other.offset.x) && near(offset.y, other.offset.y)
    }
}

/// M8-2: SwiftUI's `ScrollView` with `contentMargins` / `safeAreaPadding` / `containerRelativeFrame` / `scrollClipDisabled`
/// side by side with a `ZTronScrollView` carrying the same modifiers (member or twin). Native is read from the `UIScrollView`
/// behind it (public UIKit API) and from a `GeometryReader` in the content; ours from the state and the same reader.
@MainActor
@Suite(.serialized)
struct NativeContentFixtureTests {
    static let content: CGFloat = 1000

    func native(_ view: (FrameBox) -> some View) -> (ContentMeasure, UIScrollView)? {
        let box = FrameBox()
        let w = host(view(box))
        pump(0.3)
        defer { unhost(w) }
        guard let root = w.rootViewController?.view, let sv = firstScrollView(in: root), let f = box.frames["c"] else { return nil }
        let a = sv.adjustedContentInset
        return (ContentMeasure(frame: f, adjusted: EdgeInsets(top: a.top, leading: a.left, bottom: a.bottom, trailing: a.right),
                               offset: sv.contentOffset), sv)
    }

    func ours(_ path: OSPath, _ view: (ZTronScrollState, FrameBox) -> some View) -> ContentMeasure? {
        withOSPath(path) {
            let state = makeState(path)
            let box = FrameBox()
            let w = host(view(state, box))
            pump(0.3)
            defer { unhost(w) }
            guard let f = box.frames["c"] else { return nil }
            return ContentMeasure(frame: f, adjusted: state.adjustedContentInset, offset: state.contentOffset)
        }
    }

    func probe(_ box: FrameBox) -> some View { FrameProbe(box: box, key: "c") }

    func expectParity(_ n: ContentMeasure?, _ o: ContentMeasure?, _ label: String) {
        guard let n, let o else { Issue.record("\(label): no measurement (native \(String(describing: n)), ours \(String(describing: o)))"); return }
        #expect(o.matches(n), "\(label): native \(n) · ours \(o)")
    }

    // MARK: contentMargins

    @Test(arguments: OSPath.allCases) func scrollContentMarginsMatchANativeScrollView(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let h = Self.content
        let n = native { b in ScrollView { Color.red.frame(height: h).background(probe(b)) }.contentMargins(20, for: .scrollContent) }
        let member = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.contentMargins(20, for: .scrollContent)
        }
        let twin = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.ztronContentMargins(20, for: .scrollContent)
        }
        expectParity(n?.0, member, "member .scrollContent 20")
        expectParity(n?.0, twin, "twin .scrollContent 20")
    }

    @Test(arguments: OSPath.allCases) func indicatorMarginsLeaveTheContentAlone(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let h = Self.content
        let n = native { b in ScrollView { Color.red.frame(height: h).background(probe(b)) }.contentMargins(20, for: .scrollIndicators) }
        let o = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.contentMargins(20, for: .scrollIndicators)
        }
        expectParity(n?.0, o, "member .scrollIndicators 20")
        if let sv = n?.1 { #expect(sv.verticalScrollIndicatorInsets == UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)) }
    }

    @Test(arguments: OSPath.allCases) func perEdgeTheInnerCallWinsAndEdgesCombine(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let h = Self.content
        let n = native { b in
            VStack { ScrollView { Color.red.frame(height: h).background(probe(b)) }.contentMargins(.top, 30).contentMargins(.leading, 10) }
                .contentMargins(.top, 5)
        }
        let member = ours(path) { s, b in
            VStack { ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.contentMargins(.top, 30).contentMargins(.leading, 10) }
                .ztronContentMargins(.top, 5)
        }
        let twins = ours(path) { s, b in
            VStack { ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.ztronContentMargins(.top, 30).ztronContentMargins(.leading, 10) }
                .ztronContentMargins(.top, 5)
        }
        let repeated = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }
                .contentMargins(.top, 30).contentMargins(.leading, 10).contentMargins(.top, 5)
        }
        expectParity(n?.0, member, "member inner + twin outer")
        expectParity(n?.0, twins, "twins")
        expectParity(n?.0, repeated, "member called twice on an edge: the first call wins")
    }

    @Test(arguments: OSPath.allCases) func aHorizontalViewTakesItsMarginsOnBothAxes(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let n = native { b in ScrollView(.horizontal) { Color.red.frame(width: 1000).background(probe(b)) }.contentMargins(20) }
        let o = ours(path) { s, b in
            ZTronScrollView(.horizontal, state: s) { Color.red.frame(width: 1000).background(probe(b)) }.contentMargins(20)
        }
        expectParity(n?.0, o, "horizontal .automatic 20")
    }

    @Test(arguments: OSPath.allCases) func contentShorterThanTheViewportRestsAtTheMargins(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let n = native { b in ScrollView { Color.red.frame(height: 50).background(probe(b)) }.contentMargins(20, for: .scrollContent) }
        let o = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(height: 50).background(probe(b)) }.contentMargins(20, for: .scrollContent)
        }
        expectParity(n?.0, o, "short content")
    }

    // MARK: safeAreaPadding

    @Test(arguments: OSPath.allCases) func safeAreaPaddingAddsToTheMarginsAsNatively(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let h = Self.content
        let padded = native { b in ScrollView { Color.red.frame(height: h).background(probe(b)) }.safeAreaPadding(20) }
        let o = ours(path) { s, b in ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.ztronSafeAreaPadding(20) }
        expectParity(padded?.0, o, "safeAreaPadding 20")
        let both = native { b in ScrollView { Color.red.frame(height: h).background(probe(b)) }.safeAreaPadding(.top, 20).contentMargins(.top, 7) }
        let ob = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.contentMargins(.top, 7).ztronSafeAreaPadding(.top, 20)
        }
        expectParity(both?.0, ob, "safeAreaPadding + member margins")
        let twin = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(height: h).background(probe(b)) }.ztronSafeAreaPadding(.top, 20).ztronContentMargins(.top, 7)
        }
        expectParity(both?.0, twin, "safeAreaPadding + twin margins")
    }

    // MARK: containerRelativeFrame

    // A native vertical `ScrollView` hugs its content's width (measured: 50 pt content → a 50 pt scroll view, 17.5 and 27.0),
    // ours is greedy, so the cross-axis cases below give the content a full-width sibling: the scroll view then takes the
    // proposal on both, and only the container differs if the modifier is wrong. (Content whose width comes from the
    // container-relative frame alone collapses natively; reported in M8-s2, outside these modifiers.)

    /// `crf` content whose cross extent the full-width `Color.clear` sibling fixes.
    func wide(_ crf: some View) -> some View { VStack(spacing: 0) { Color.clear.frame(height: 0); crf } }

    @Test(arguments: OSPath.allCases) func containerRelativeFrameResolvesAgainstThisViewport(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let n = native { b in
            ScrollView { wide(Color.red.containerRelativeFrame([.horizontal, .vertical]).background(probe(b))) }
                .contentMargins(.vertical, 20).safeAreaPadding(.top, 10)
        }
        let o = ours(path) { s, b in
            ZTronScrollView(state: s) { wide(Color.red.ztronContainerRelativeFrame([.horizontal, .vertical]).background(probe(b))) }
                .contentMargins(.vertical, 20).ztronSafeAreaPadding(.top, 10)
        }
        // Cross-axis margins under a full-length frame: 17.5 resolves 200 (the margins ignored) where 27.0 resolves 160, and
        // the wider content then grows a hugging native scroll view (M8-s2 Open); the count overload below takes them off on both.
        expectParity(n?.0, o, "both axes, scroll-axis margins + padding")
    }

    @Test(arguments: OSPath.allCases) func containerRelativeFrameCountSpanSpacingAndClosure(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let n = native { b in
            ScrollView { wide(Color.red.containerRelativeFrame(.horizontal, count: 3, span: 2, spacing: 10).frame(height: 1000).background(probe(b))) }
                .frame(width: 200, height: 200)
        }
        let o = ours(path) { s, b in
            ZTronScrollView(state: s) { wide(Color.red.ztronContainerRelativeFrame(.horizontal, count: 3, span: 2, spacing: 10).frame(height: 1000).background(probe(b))) }
                .frame(width: 200, height: 200)
        }
        expectParity(n?.0, o, "count 3 span 2 spacing 10")
        let nc = native { b in
            ScrollView { wide(Color.red.containerRelativeFrame([.horizontal, .vertical]) { l, a in a == .horizontal ? l / 2 : l / 4 }.background(probe(b))) }
                .frame(width: 200, height: 200)
        }
        let oc = ours(path) { s, b in
            ZTronScrollView(state: s) { wide(Color.red.ztronContainerRelativeFrame([.horizontal, .vertical]) { l, a in a == .horizontal ? l / 2 : l / 4 }.background(probe(b))) }
                .frame(width: 200, height: 200)
        }
        expectParity(nc?.0, oc, "closure")
        let na = native { b in
            ScrollView { Color.red.frame(width: 50, height: 50).containerRelativeFrame(.horizontal, alignment: .leading).background(probe(b)) }
                .frame(width: 200, height: 200)
        }
        let oa = ours(path) { s, b in
            ZTronScrollView(state: s) { Color.red.frame(width: 50, height: 50).ztronContainerRelativeFrame(.horizontal, alignment: .leading).background(probe(b)) }
                .frame(width: 200, height: 200)
        }
        expectParity(na?.0, oa, "alignment")
    }

    @Test(arguments: OSPath.allCases) func containerRelativeFrameAlongTheScrollAxis(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let n = native { b in
            ScrollView { VStack(spacing: 10) { Color.red.frame(height: 30); Color.red.containerRelativeFrame(.vertical, count: 2, spacing: 10).background(probe(b)) } }
                .contentMargins(.vertical, 12)
        }
        let o = ours(path) { s, b in
            ZTronScrollView(state: s) { VStack(spacing: 10) { Color.red.frame(height: 30); Color.red.ztronContainerRelativeFrame(.vertical, count: 2, spacing: 10).background(probe(b)) } }
                .contentMargins(.vertical, 12)
        }
        expectParity(n?.0, o, "vertical count 2, margins 12")
    }

    @Test(arguments: OSPath.allCases) func containerRelativeFrameAcrossMarginsAndHorizontalSafeArea(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let n = native { b in
            ScrollView { wide(Color.red.containerRelativeFrame(.horizontal, count: 2, spacing: 0).frame(height: 10).background(probe(b))) }
                .contentMargins(20)
        }
        let o = ours(path) { s, b in
            ZTronScrollView(state: s) { wide(Color.red.ztronContainerRelativeFrame(.horizontal, count: 2, spacing: 0).frame(height: 10).background(probe(b))) }
                .contentMargins(20)
        }
        expectParity(n?.0, o, "cross axis, margins 20")
        let np = native { b in
            ScrollView { wide(Color.red.containerRelativeFrame(.horizontal, count: 2, spacing: 0).frame(height: 10).background(probe(b))) }
                .contentMargins(20).safeAreaPadding(.horizontal, 10)
        }
        let op = ours(path) { s, b in
            ZTronScrollView(state: s) { wide(Color.red.ztronContainerRelativeFrame(.horizontal, count: 2, spacing: 0).frame(height: 10).background(probe(b))) }
                .contentMargins(20).ztronSafeAreaPadding(.horizontal, 10)
        }
        // Measured: 17.5 and 27.0 lay the content out inside the horizontal safe area (70 = 140 / 2, as ours); 18.5 and 26.5 do
        // not (80 = 160 / 2, x = 60), and two crf + horizontal `safeAreaPadding` layouts hang SwiftUI on 18.5 (M8-s2 Open 4).
        if [18, 26].contains(ProcessInfo.processInfo.operatingSystemVersion.majorVersion) {
            withKnownIssue("18.x / 26.x: native ignores a horizontal safeAreaPadding in the content's layout (M8-s2 Open 4)") {
                expectParity(np?.0, op, "cross axis, margins 20 + horizontal safe area 10")
            }
        } else {
            expectParity(np?.0, op, "cross axis, margins 20 + horizontal safe area 10")
        }
    }

    @Test(arguments: OSPath.allCases) func containerRelativeFrameInAHorizontalView(path: OSPath) {
        guard #available(iOS 17, *) else { return }
        let n = native { b in
            ScrollView(.horizontal) { HStack { Color.red.containerRelativeFrame(.horizontal).background(probe(b)); Color.blue.frame(width: 300) } }
                .contentMargins(.horizontal, 15)
        }
        let o = ours(path) { s, b in
            ZTronScrollView(.horizontal, state: s) { HStack { Color.red.ztronContainerRelativeFrame(.horizontal).background(probe(b)); Color.blue.frame(width: 300) } }
                .contentMargins(.horizontal, 15)
        }
        expectParity(n?.0, o, "horizontal, margins 15")
    }

    // MARK: scrollClipDisabled

    @Test func scrollClipDisabledTurnsOffTheNativeClip() {
        guard #available(iOS 17, *) else { return }
        let n = native { b in ScrollView { Color.red.frame(height: 1000).background(probe(b)) }.scrollClipDisabled() }
        #expect(n?.1.clipsToBounds == false)
        let parent = native { b in VStack { ScrollView { Color.red.frame(height: 1000).background(probe(b)) } }.scrollClipDisabled() }
        #expect(parent?.1.clipsToBounds == false, "native: an environment, it reaches the scroll view from a parent")
    }
}
