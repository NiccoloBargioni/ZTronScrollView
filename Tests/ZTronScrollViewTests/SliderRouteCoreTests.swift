import CoreGraphics
import Testing
@testable import ZTronScrollView

// D118 and D119 (open items 128-130): the slider route's pure rules (`SliderRouteCore`), every OS. The measured reasons are in
// docs/design/ITEM128-slider-route.md; the shell's tests are `SliderRouteShellTests`.

@Suite
struct SliderRouteCoreTests {
    @Test func theRoutesConstantsAreUIScrollViewsAndTheClaims() {
        #expect(SliderRouteCore.holdInterval == 0.15, "UIScrollView's delay of content touches")
        #expect(SliderRouteCore.decisionDistance == 4 && SliderRouteCore.walkLength == 5, "the control claim's 4 pt and walk")
    }

    @Test func theModeNeedsAnEnabledSliderInAViewport() {
        #expect(SliderRouteCore.mode(inViewport: false, slider: .ownPan, scrollsX: true, scrollsY: true, blocks: true) == .off)
        #expect(SliderRouteCore.mode(inViewport: true, slider: nil, scrollsX: true, scrollsY: true, blocks: true) == .off)
    }

    /// Below 26 (no pan of its own) the route holds the touch where the views under it scroll along an axis, and remembers
    /// which; where they scroll along none, the slider keeps every drag as without the route.
    @Test func aSliderThatTracksItsTouchesIsDiscardedWhereTheViewsScroll() {
        #expect(SliderRouteCore.mode(inViewport: true, slider: .tracksTouches, scrollsX: true, scrollsY: false, blocks: true)
                == .discard(scrollsX: true, scrollsY: false))
        #expect(SliderRouteCore.mode(inViewport: true, slider: .tracksTouches, scrollsX: false, scrollsY: true, blocks: true)
                == .discard(scrollsX: false, scrollsY: true))
        #expect(SliderRouteCore.mode(inViewport: true, slider: .tracksTouches, scrollsX: true, scrollsY: true, blocks: false)
                == .discard(scrollsX: true, scrollsY: true))
        #expect(SliderRouteCore.mode(inViewport: true, slider: .tracksTouches, scrollsX: false, scrollsY: false, blocks: true)
                == .off)
    }

    /// From 26 (its own pan) the touch is held in every view, whatever the views scroll; `blocks` is `ZTronControlDrags.control`.
    @Test func aSliderWithItsOwnPanIsHeldEverywhere() {
        #expect(SliderRouteCore.mode(inViewport: true, slider: .ownPan, scrollsX: false, scrollsY: false, blocks: true)
                == .hold(blocks: true))
        #expect(SliderRouteCore.mode(inViewport: true, slider: .ownPan, scrollsX: true, scrollsY: true, blocks: false)
                == .hold(blocks: false))
    }

    /// A touch that reaches the slider at the interval stays the slider's (a 0.4 s press, then a drag: native never scrolls).
    @Test func theViewsDropAHeldTouchAtTheInterval() {
        #expect(SliderRouteCore.viewsDropAtTheInterval(.discard(scrollsX: true, scrollsY: false), otherFinger: false))
        #expect(SliderRouteCore.viewsDropAtTheInterval(.hold(blocks: true), otherFinger: false))
        #expect(SliderRouteCore.viewsDropAtTheInterval(.hold(blocks: false), otherFinger: false))
        #expect(!SliderRouteCore.viewsDropAtTheInterval(.off, otherFinger: false))
        #expect(!SliderRouteCore.viewsDropAtTheInterval(.hold(blocks: true), otherFinger: true), "a pinch is the views'")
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

    /// Below 26 a drag along an axis the views scroll is theirs (the held touch is discarded), along the other axis the slider's
    /// (it gets the touch): a pager's horizontal drag (item 128), a vertical view's vertical drag (item 130).
    @Test func theHoldDecidesOnlyBelow26AlongTheAxesTheViewsScroll() {
        let pager = SliderRouteCore.Mode.discard(scrollsX: true, scrollsY: false)
        let column = SliderRouteCore.Mode.discard(scrollsX: false, scrollsY: true)
        let both = SliderRouteCore.Mode.discard(scrollsX: true, scrollsY: true)
        #expect(SliderRouteCore.holdStep(.undecided, mode: both) == .keep)
        #expect(SliderRouteCore.holdStep(.horizontal, mode: pager) == .recognize, "the held touch is discarded: the views' drag")
        #expect(SliderRouteCore.holdStep(.vertical, mode: pager) == .fail, "the slider gets the touch")
        #expect(SliderRouteCore.holdStep(.vertical, mode: column) == .recognize, "item 130: the views' drag")
        #expect(SliderRouteCore.holdStep(.horizontal, mode: column) == .fail, "the slider gets the touch")
        #expect(SliderRouteCore.holdStep(.horizontal, mode: both) == .recognize)
        #expect(SliderRouteCore.holdStep(.vertical, mode: both) == .recognize)
        #expect(SliderRouteCore.holdStep(.horizontal, mode: .hold(blocks: true)) == .keep, "from 26 a recognizer ends the hold")
        #expect(SliderRouteCore.holdStep(.vertical, mode: .hold(blocks: false)) == .keep)
        #expect(SliderRouteCore.holdStep(.vertical, mode: .off) == .keep)
    }

    /// From 26 the slider's own recognizers take a touch on its thumb (one begins) and not one on its bare track (item 130).
    @Test func theSliderTakesATouchOneOfItsOwnRecognizersBegan() {
        #expect(SliderRouteCore.sliderTakes(ownBegan: [false, true]), "the thumb: the long press began, the pan has not")
        #expect(SliderRouteCore.sliderTakes(ownBegan: [true]))
        #expect(!SliderRouteCore.sliderTakes(ownBegan: [false, false]), "the bare track")
        #expect(!SliderRouteCore.sliderTakes(ownBegan: []))
    }

    /// With `ZTronControlDrags.control` the block begins on a drag the slider's own recognizers took, in any direction; on any
    /// other drag, in every other mode, and once another finger went down, it stays possible to the touch's end.
    @Test func theBlockBeginsOnADragTheSliderTookInAnyDirection() {
        let block = SliderRouteCore.Mode.hold(blocks: true)
        func begins(_ d: SliderRouteCore.Decision, _ mode: SliderRouteCore.Mode, takes: Bool, finger: Bool = false) -> Bool {
            SliderRouteCore.blockBegins(d, mode: mode, sliderTakes: takes, otherFinger: finger)
        }
        #expect(!begins(.undecided, block, takes: true))
        #expect(begins(.horizontal, block, takes: true))
        #expect(begins(.vertical, block, takes: true), "item 130: the thumb's vertical drag")
        #expect(!begins(.horizontal, block, takes: false), "the bare track's drag is the views'")
        #expect(!begins(.vertical, block, takes: false))
        #expect(!begins(.horizontal, .hold(blocks: false), takes: true), "`.ancestorGestures`")
        #expect(!begins(.vertical, .discard(scrollsX: true, scrollsY: false), takes: true))
        #expect(!begins(.vertical, block, takes: true, finger: true), "a pinch is the views'")
    }

    /// The views drop a drag that is the slider's: from 26 one its own recognizers took, in any direction; below 26 one along
    /// an axis they do not scroll (17.5's one stray sample, natively none); never once another finger went down.
    @Test func theViewsDropADragThatIsTheSliders() {
        func drops(_ d: SliderRouteCore.Decision, _ mode: SliderRouteCore.Mode, takes: Bool, finger: Bool = false) -> Bool {
            SliderRouteCore.viewsDrop(d, mode: mode, sliderTakes: takes, otherFinger: finger)
        }
        let column = SliderRouteCore.Mode.discard(scrollsX: false, scrollsY: true)
        for decision in [SliderRouteCore.Decision.horizontal, .vertical] {
            #expect(drops(decision, .hold(blocks: true), takes: true))
            #expect(drops(decision, .hold(blocks: false), takes: true))
            #expect(!drops(decision, .hold(blocks: true), takes: false), "the bare track's drag")
            #expect(!drops(decision, .discard(scrollsX: true, scrollsY: true), takes: false),
                    "below 26 a drag along an axis the views scroll is theirs")
            #expect(!drops(decision, .off, takes: true))
            #expect(!drops(decision, .hold(blocks: true), takes: true, finger: true), "another finger: the views' gesture")
        }
        #expect(drops(.horizontal, column, takes: false), "below 26 a mostly horizontal drag in a vertical view is the slider's")
        #expect(drops(.vertical, .discard(scrollsX: true, scrollsY: false), takes: false))
        #expect(!drops(.horizontal, column, takes: false, finger: true))
        #expect(!drops(.undecided, .hold(blocks: true), takes: true))
        #expect(!drops(.undecided, column, takes: false))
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
        #expect(!SliderRouteCore.holdEnds(by: .slider, mode: .discard(scrollsX: true, scrollsY: true)))
        #expect(!SliderRouteCore.holdEnds(by: .swiftUI, mode: .off))
    }

    @Test func theBlockStopsSwiftUIsRecognizersOnlyWhereItBlocks() {
        #expect(SliderRouteCore.blockStops(.swiftUI, mode: .hold(blocks: true)))
        for other in [SliderRouteCore.Other.slider, .scrollView, .window, .unrelated] {
            #expect(!SliderRouteCore.blockStops(other, mode: .hold(blocks: true)))
        }
        #expect(!SliderRouteCore.blockStops(.swiftUI, mode: .hold(blocks: false)))
        #expect(!SliderRouteCore.blockStops(.swiftUI, mode: .discard(scrollsX: true, scrollsY: true)))
        #expect(!SliderRouteCore.blockStops(.swiftUI, mode: .off))
    }
}
