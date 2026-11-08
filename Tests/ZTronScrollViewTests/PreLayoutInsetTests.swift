import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D90 (FIRSTLAYOUT-s2): an inset recorded before the first layout (at a zero-height first viewport, as a 17.5 sheet delivers;
/// a `contentInset` or the header's `onAppear` before the first viewport) keeps the start edge, so the first layout starts at
/// rest. Before D90 the content stayed at 0 and the scaling header opened collapsed (offset 0, height 64, rest −240).
@MainActor
@Suite(.serialized)
struct PreLayoutInsetTests {
    let header = HeaderSizing(size: .fixed(min: 64, max: 240), behavior: .stretch, snap: .disabled)
    let content = CGSize(width: 393, height: 3000)

    func vp(_ w: CGFloat, _ h: CGFloat, top: CGFloat = 0, bottom: CGFloat = 0) -> ViewportMetrics {
        ViewportMetrics(size: CGSize(width: w, height: h), safeArea: EdgeInsets(top: top, leading: 0, bottom: bottom, trailing: 0))
    }

    func expectHeaderAtRest(_ s: ZTronScrollState, _ comment: Comment) {
        #expect(s.adjustedContentInset.top == 240, comment)
        #expect(s.contentOffset.y == -240, "\(comment): offset \(s.contentOffset.y)")
        #expect(s.headerGeometry?.height == 240 && s.headerGeometry?.progress == 0, comment)
    }

    /// The sequence a medium sheet delivers on 17.5 (FIRSTLAYOUT-s2's event log): a 72 × 0 viewport (the header's inset is
    /// recorded there), the content at that width, then the real viewport with the bottom safe area, then the reflow.
    @Test(arguments: OSPath.allCases) func theFirstLayoutOfA17_5SheetStartsAtRest(path: OSPath) {
        let s = makeState(path)
        s.headerSpec = header                     // the container's cold write
        s.setViewport(vp(72, 0))
        s.setContentSize(CGSize(width: 72, height: 3520))
        s.setViewport(vp(393, 409.7, bottom: 34))
        s.headerSpecChanged()                     // its `onAppear`
        s.setContentSize(CGSize(width: 393, height: 3520))
        expectHeaderAtRest(s, "17.5 sheet")
        #expect(s.adjustedContentInset.bottom == 34)
    }

    @Test(arguments: OSPath.allCases) func everyFirstLayoutOrderStartsAtRest(path: OSPath) {
        typealias Step = (ZTronScrollState) -> Void
        let spec: Step = { $0.headerSpec = header }
        let appear: Step = { $0.headerSpecChanged() }
        let zero: Step = { $0.setViewport(vp(393, 0)) }
        let first: Step = { $0.setViewport(vp(393, 375)) }
        let size: Step = { $0.setContentSize(content) }
        let orders: [(String, [Step])] = [
            ("viewport, appear, content", [spec, first, appear, size]),
            ("content, appear, viewport", [spec, size, appear, first]),
            ("zero, viewport, content", [spec, zero, first, size]),
            ("content, zero, appear, viewport", [spec, size, zero, appear, first]),
            ("appear, zero, viewport, content", [spec, appear, zero, first, size]),
        ]
        for (name, steps) in orders {
            let s = makeState(path)
            for step in steps { step(s) }
            expectHeaderAtRest(s, Comment(rawValue: name))
        }
    }

    @Test(arguments: OSPath.allCases) func aContentInsetSetBeforeTheFirstViewportStartsAtTheStartEdge(path: OSPath) {
        let s = makeState(path)
        s.contentInset = EdgeInsets(top: 60, leading: 0, bottom: 0, trailing: 0)
        s.setViewport(vp(393, 375))
        s.setContentSize(content)
        #expect(s.adjustedContentInset.top == 60 && s.contentOffset.y == -60, "offset \(s.contentOffset.y)")
    }

    @Test(arguments: OSPath.allCases) func aSafeAreaSeenAtAZeroHeightFirstStartsAtTheStartEdge(path: OSPath) {
        let s = makeState(path)
        s.setViewport(vp(393, 0, top: 62))
        s.setViewport(vp(393, 852, top: 62))
        s.setContentSize(content)
        #expect(s.adjustedContentInset.top == 62 && s.contentOffset.y == -62, "offset \(s.contentOffset.y)")
    }

    @Test(arguments: OSPath.allCases) func anOffsetSetBeforeTheFirstLayoutIsKept(path: OSPath) {
        let s = makeState(path)
        s.setContentOffset(CGPoint(x: 0, y: 500), animated: false)
        s.contentInset = EdgeInsets(top: 60, leading: 0, bottom: 0, trailing: 0)
        #expect(s.contentOffset.y == 500, "not at the start edge: kept, not clamped against an empty layout")
        s.setViewport(vp(393, 375))
        s.setContentSize(content)
        #expect(s.contentOffset.y == 500)
    }

    @Test func theStartEdgeRuleMovesOnlyAnAxisAtTheStartEdge() {
        func g(top: CGFloat, leading: CGFloat) -> ZoomGeometry {
            ZoomGeometry(x: AxisGeometry(viewportLength: 0, unscaledContentLength: 0, insets: AxisInsets(start: leading, end: 0)),
                         y: AxisGeometry(viewportLength: 0, unscaledContentLength: 0, insets: AxisInsets(start: top, end: 0)))
        }
        let old = g(top: 0, leading: 10), new = g(top: 240, leading: 30)
        #expect(ResizeMath.startEdge(offset: CGPoint(x: -10, y: 0), scale: 1, old: old, new: new) == CGPoint(x: -30, y: -240))
        #expect(ResizeMath.startEdge(offset: CGPoint(x: 5, y: 500), scale: 1, old: old, new: new) == CGPoint(x: 5, y: 500))
        #expect(ResizeMath.startEdge(offset: CGPoint(x: -9.6, y: 0.4), scale: 2, old: old, new: new) == CGPoint(x: -30, y: -240))
    }
}
