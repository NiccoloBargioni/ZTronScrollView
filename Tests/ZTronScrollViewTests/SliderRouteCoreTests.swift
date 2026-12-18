import CoreGraphics
import Testing
@testable import ZTronScrollView

// D118 (open items 128 and 129): the slider route's pure rules (`SliderRouteCore`), every OS. The measured reasons are in
// docs/design/ITEM128-slider-route.md; the shell's tests are `SliderRouteShellTests`.

@Suite
struct SliderRouteCoreTests {
    @Test func theRoutesConstantsAreUIScrollViewsAndTheClaims() {
        #expect(SliderRouteCore.holdInterval == 0.15, "UIScrollView's delay of content touches")
        #expect(SliderRouteCore.decisionDistance == 4 && SliderRouteCore.walkLength == 5, "the control claim's 4 pt and walk")
    }

    @Test func theModeNeedsAnEnabledSliderInAViewport() {
        #expect(SliderRouteCore.mode(inViewport: false, slider: .ownPan, scrollsX: true, blocks: true) == .off)
        #expect(SliderRouteCore.mode(inViewport: true, slider: nil, scrollsX: true, blocks: true) == .off)
    }

    /// Below 26 (no pan of its own) the route holds the touch only where the views under it scroll x: elsewhere the slider keeps
    /// a horizontal drag and the views keep a vertical one as they do today.
    @Test func aSliderThatTracksItsTouchesIsDiscardedOnlyWhereTheViewsScrollX() {
        #expect(SliderRouteCore.mode(inViewport: true, slider: .tracksTouches, scrollsX: true, blocks: true) == .discard)
        #expect(SliderRouteCore.mode(inViewport: true, slider: .tracksTouches, scrollsX: false, blocks: true) == .off)
    }

    /// From 26 (its own pan) the touch is held in every view; `blocks` is `ZTronControlDrags.control`.
    @Test func aSliderWithItsOwnPanIsHeldEverywhere() {
        #expect(SliderRouteCore.mode(inViewport: true, slider: .ownPan, scrollsX: false, blocks: true) == .hold(blocks: true))
        #expect(SliderRouteCore.mode(inViewport: true, slider: .ownPan, scrollsX: true, blocks: false) == .hold(blocks: false))
    }

    @Test func onlyAOneFingerSequenceIsTracked() {
        #expect(SliderRouteCore.tracks(eventTouches: 1))
        #expect(!SliderRouteCore.tracks(eventTouches: 2))
        #expect(!SliderRouteCore.tracks(eventTouches: nil))
    }

    @Test func theDecisionIsAt4ptAndATieIsVertical() {
        #expect(SliderRouteCore.decide(dx: 3, dy: 2) == .undecided)
        #expect(SliderRouteCore.decide(dx: 4, dy: 0) == .horizontal)
        #expect(SliderRouteCore.decide(dx: -5, dy: 2) == .horizontal)
        #expect(SliderRouteCore.decide(dx: 1, dy: -4) == .vertical)
        #expect(SliderRouteCore.decide(dx: 3, dy: 3) == .vertical)
    }

    @Test func theHoldDecidesOnlyBelow26() {
        #expect(SliderRouteCore.holdStep(.undecided, mode: .discard) == .keep)
        #expect(SliderRouteCore.holdStep(.horizontal, mode: .discard) == .recognize, "the held touch is discarded: the views' drag")
        #expect(SliderRouteCore.holdStep(.vertical, mode: .discard) == .fail, "the slider gets the touch")
        #expect(SliderRouteCore.holdStep(.horizontal, mode: .hold(blocks: true)) == .keep, "from 26 a recognizer ends the hold")
        #expect(SliderRouteCore.holdStep(.vertical, mode: .hold(blocks: false)) == .keep)
    }

    @Test func theBlockTakesAHorizontalDragOnly() {
        #expect(SliderRouteCore.blockStep(.undecided) == .keep)
        #expect(SliderRouteCore.blockStep(.horizontal) == .recognize)
        #expect(SliderRouteCore.blockStep(.vertical) == .fail)
    }

    @Test func theViewsDropAHorizontalDragFrom26Only() {
        #expect(SliderRouteCore.viewsDrop(.horizontal, mode: .hold(blocks: true)))
        #expect(SliderRouteCore.viewsDrop(.horizontal, mode: .hold(blocks: false)))
        #expect(!SliderRouteCore.viewsDrop(.vertical, mode: .hold(blocks: true)))
        #expect(!SliderRouteCore.viewsDrop(.undecided, mode: .hold(blocks: true)))
        #expect(!SliderRouteCore.viewsDrop(.horizontal, mode: .discard), "below 26 a horizontal drag is the views'")
    }

    /// From 26 the slider's own pan, SwiftUI's recognizer and a scroll view's end the hold; the window's never do, and below 26
    /// nothing does.
    @Test func whatEndsAHold() {
        let hold = SliderRouteCore.Mode.hold(blocks: true)
        #expect(SliderRouteCore.holdEnds(by: .slider, mode: hold))
        #expect(SliderRouteCore.holdEnds(by: .swiftUI, mode: hold))
        #expect(SliderRouteCore.holdEnds(by: .scrollView, mode: hold))
        #expect(!SliderRouteCore.holdEnds(by: .window, mode: hold))
        #expect(!SliderRouteCore.holdEnds(by: .unrelated, mode: hold))
        #expect(!SliderRouteCore.holdEnds(by: .slider, mode: .discard))
        #expect(!SliderRouteCore.holdEnds(by: .swiftUI, mode: .off))
    }

    @Test func theBlockStopsSwiftUIsRecognizersOnly() {
        #expect(SliderRouteCore.blockStops(.swiftUI))
        for other in [SliderRouteCore.Other.slider, .scrollView, .window, .unrelated] {
            #expect(!SliderRouteCore.blockStops(other))
        }
    }
}
