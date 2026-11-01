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

    @Test func theHoldIsClampedIntoTheEndInset() {
        #expect(AxisInsets(start: 0, end: 20, endHold: 60).endHold == 20)
        #expect(AxisInsets(start: 0, end: 20, endHold: -5).endHold == 0)
        #expect(AxisInsets(start: 0, end: 20, endHold: .nan).endHold == 0)
        #expect(AxisInsets(start: 0, end: 20) == AxisInsets(start: 0, end: 20, endHold: 0))
    }
}
