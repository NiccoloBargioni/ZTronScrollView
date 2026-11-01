import CoreGraphics
import Foundation
import Testing
@testable import ZTronScrollPhysics

/// An end hold (a bottom / trailing refresh) lengthens the range by the hold whether or not the content fits, the mirror
/// of a start hold, which always lowers `min` (DBG-s12).
@Suite struct BoundsHoldTests {
    @Test func anEndHoldOnOverflowingContentIsAnOrdinaryInset() {
        let held = AxisBounds(contentLength: 2000, viewportLength: 844, insets: AxisInsets(start: 47, end: 34 + 60, endHold: 60))
        let plain = AxisBounds(contentLength: 2000, viewportLength: 844, insets: AxisInsets(start: 47, end: 34 + 60))
        #expect(held == plain)
        #expect(held.max == CGFloat(1250))
    }

    @Test func anEndHoldOnContentThatFitsLengthensTheRangeByTheHold() {
        let held = AxisBounds(contentLength: 300, viewportLength: 844, insets: AxisInsets(start: 47, end: 34 + 60, endHold: 60))
        #expect(held.min == -47)
        #expect(held.max == CGFloat(13))
        let mirrored = AxisBounds(contentLength: 300, viewportLength: 844, insets: AxisInsets(start: 47 + 60, end: 34))
        #expect(held.max - held.min == 60)
        #expect(mirrored.max == mirrored.min)   // the start hold moved `min` by 60: the same distance from rest
    }

    @Test func aHoldThatOnlyPartlyFitsAddsWhatTheContentLacks() {
        // content + end − hold − viewport = 800 + 34 − 844 = −10: above min = −47 the hold adds 60 on top of it, below
        // min = 0 on top of min.
        let held = AxisBounds(contentLength: 800, viewportLength: 844, insets: AxisInsets(start: 47, end: 34 + 60, endHold: 60))
        #expect(held.max == CGFloat(50))
        let short = AxisBounds(contentLength: 800, viewportLength: 844, insets: AxisInsets(start: 0, end: 34 + 60, endHold: 60))
        #expect(short.max == CGFloat(60))
    }

    /// Centred content that fits: a hold at either edge leaves the padding as it was, so the content moves by the hold
    /// (the offset range moves by it); without a hold the padding is unchanged.
    @Test func aHoldLeavesTheAlignmentPaddingAlone() {
        func g(_ i: AxisInsets) -> AxisGeometry { AxisGeometry(viewportLength: 800, unscaledContentLength: 300, insets: i, alignment: 0.5) }
        let rest = g(AxisInsets(start: 47, end: 34))
        #expect(rest.alignmentPadding(at: 1) == CGFloat(209.5))
        let top = g(AxisInsets(start: 47 + 60, end: 34, startHold: 60))
        let bottom = g(AxisInsets(start: 47, end: 34 + 60, endHold: 60))
        #expect(top.alignmentPadding(at: 1) == CGFloat(209.5))
        #expect(bottom.alignmentPadding(at: 1) == CGFloat(209.5))
        // Drawn start = pad − o: at the held bound each edge's content is 60 pt away from where it rested.
        let r0 = rest.alignmentPadding(at: 1) - rest.bounds(at: 1).min
        #expect(top.alignmentPadding(at: 1) - top.bounds(at: 1).min - r0 == CGFloat(60))
        #expect(r0 - (bottom.alignmentPadding(at: 1) - bottom.bounds(at: 1).max) == CGFloat(60))
        // Top-leading alignment: no padding either way.
        #expect(AxisGeometry(viewportLength: 800, unscaledContentLength: 300, insets: AxisInsets(start: 107, end: 34, startHold: 60))
            .alignmentPadding(at: 1) == 0)
    }

    /// A start hold that does not fit beside centred content: free = 800 − 81 − 700 = 19, the padding stays 9.5 at both
    /// edges and the content still moves by the hold. At the top its far end passes the end inset by 60 − 9.5 = 50.5,
    /// which the range then reaches, as `UIScrollView` reaches overflowing content; at the bottom the range is the hold.
    @Test func aStartHoldThatDoesNotFitBesideCentredContentScrollsTheRest() {
        let top = AxisGeometry(viewportLength: 800, unscaledContentLength: 700, insets: AxisInsets(start: 107, end: 34, startHold: 60),
                               alignment: 0.5)
        #expect(top.alignmentPadding(at: 1) == CGFloat(9.5))
        #expect(top.bounds(at: 1) == AxisBounds(min: -107, max: -107 + 50.5))
        let bottom = AxisGeometry(viewportLength: 800, unscaledContentLength: 700, insets: AxisInsets(start: 47, end: 94, endHold: 60),
                                  alignment: 0.5)
        #expect(bottom.alignmentPadding(at: 1) == CGFloat(9.5))
        #expect(bottom.bounds(at: 1) == AxisBounds(min: -47, max: -47 + 60))
        // Without a hold the padded length fits exactly: nothing scrolls, at any alignment.
        for a in [0, 0.5, 1] as [CGFloat] {
            #expect(!AxisGeometry(viewportLength: 800, unscaledContentLength: 700, insets: AxisInsets(start: 47, end: 34), alignment: a)
                .bounds(at: 1).isScrollable)
        }
    }

    @Test func theHoldIsClampedIntoTheEndInset() {
        #expect(AxisInsets(start: 0, end: 20, endHold: 60).endHold == 20)
        #expect(AxisInsets(start: 0, end: 20, endHold: -5).endHold == 0)
        #expect(AxisInsets(start: 0, end: 20, endHold: .nan).endHold == 0)
        #expect(AxisInsets(start: 0, end: 20) == AxisInsets(start: 0, end: 20, endHold: 0))
        #expect(AxisInsets(start: 20, end: 0, startHold: 60).startHold == 20)
    }
}
