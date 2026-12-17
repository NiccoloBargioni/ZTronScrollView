import Testing
import Foundation
@testable import ZTronScrollView

/// The content gate (M3b, DBG-s3b): which touches the content takes, and by which means.
@Suite struct ContentGatePolicyTests {
    private func lock(_ phase: ZTronScrollPhase, tracking: Bool = false, dragging: Bool = false, editing: Bool = false,
                      pulseOver: Bool = false) -> ContentLock {
        ContentGatePolicy.lock(phase: phase, isTracking: tracking, isDragging: dragging, isEditingText: editing,
                               disablePulseOver: pulseOver)
    }

    /// Every combination the state can be in (a drag needs a finger, so it implies tracking).
    private var states: [(phase: ZTronScrollPhase, tracking: Bool, dragging: Bool)] {
        ZTronScrollPhase.allCases.flatMap { phase in
            [(phase, false, false), (phase, true, false), (phase, true, true)]
        }
    }

    @Test func contentIsOpenWhileNothingMovesWithoutAFinger() {
        for editing in [false, true] {
            #expect(lock(.idle, editing: editing) == .open)
            #expect(lock(.tracking, tracking: true, editing: editing) == .open)
            #expect(lock(.interacting, tracking: true, editing: editing) == .open)
        }
    }

    @Test func aNewTouchIsBlockedByHitTestingWhileTheContentMovesWithoutAFinger() {
        for phase in [ZTronScrollPhase.decelerating, .animating] {
            #expect(lock(phase) == ContentLock(blocksHits: true), "nothing is disabled: \(phase)")
        }
    }

    @Test func theCatchingTouchOpensTheGate() {
        for editing in [false, true] {
            #expect(lock(.decelerating, tracking: true, editing: editing) == .open)
            #expect(lock(.animating, tracking: true, editing: editing) == .open)
        }
    }

    @Test func aRecognizedDragDisablesTheContentToEndThePressUnderTheFinger() {
        for phase in [ZTronScrollPhase.interacting, .tracking] {
            #expect(lock(phase, tracking: true, dragging: true) == ContentLock(blocksHits: true, disables: true), "\(phase)")
        }
    }

    @Test func whileATextInputIsEditedTheShieldAndTheMaskStandInForHitTestingAndDisabled() {
        for phase in [ZTronScrollPhase.decelerating, .animating] {
            #expect(lock(phase, editing: true) == ContentLock(shields: true), "\(phase)")
        }
        for phase in [ZTronScrollPhase.interacting, .tracking] {
            #expect(lock(phase, tracking: true, dragging: true, editing: true) == ContentLock(shields: true, masksGestures: true), "\(phase)")
        }
    }

    @Test func whileATextInputIsEditedNeitherDisabledNorHitTestingIsEverUsed() {
        // UIKit resigns the focused field for either (and SwiftUI only gives the focus back after hit-testing).
        for s in states {
            let l = lock(s.phase, tracking: s.tracking, dragging: s.dragging, editing: true)
            #expect(!l.disables && !l.blocksHits, "\(s)")
        }
    }

    @Test func nothingButADragEverDisablesTheContent() {
        // A fling's deceleration, an animated scroll and a resize used to disable it and dismissed the keyboard.
        for s in states {
            #expect(lock(s.phase, tracking: s.tracking, dragging: s.dragging).disables == s.dragging, "\(s)")
        }
    }

    @Test func editingChangesTheMeansNeverWhichTouchesAreTaken() {
        for s in states {
            let plain = lock(s.phase, tracking: s.tracking, dragging: s.dragging)
            let editing = lock(s.phase, tracking: s.tracking, dragging: s.dragging, editing: true)
            #expect((plain.blocksHits || plain.shields) == (editing.blocksHits || editing.shields), "\(s)")
            #expect((plain.disables || plain.masksGestures) == (editing.disables || editing.masksGestures), "\(s)")
        }
    }

    // MARK: PICKER-s4 G spike: `disablePulseOver` (DEBUG `-ZTronGatePulse`)

    @Test func withoutThePulseArgumentTheGateIsTodays() {
        for editing in [false, true] {
            for s in states {
                let byDefault = ContentGatePolicy.lock(phase: s.phase, isTracking: s.tracking, isDragging: s.dragging,
                                                       isEditingText: editing)
                #expect(byDefault == lock(s.phase, tracking: s.tracking, dragging: s.dragging, editing: editing), "\(s) \(editing)")
            }
        }
    }

    @Test func afterThePulseARecognizedDragBlocksHitsWithoutDisablingTheContent() {
        for phase in [ZTronScrollPhase.interacting, .tracking] {
            #expect(lock(phase, tracking: true, dragging: true, pulseOver: true) == ContentLock(blocksHits: true), "\(phase)")
        }
        // Which touches are taken never changes, only whether the content is disabled.
        for s in states {
            let today = lock(s.phase, tracking: s.tracking, dragging: s.dragging)
            #expect(lock(s.phase, tracking: s.tracking, dragging: s.dragging, pulseOver: true)
                    == ContentLock(blocksHits: today.blocksHits), "\(s)")
        }
    }

    @Test func thePulseChangesNothingWithoutADrag() {
        for editing in [false, true] {
            for s in states where !s.dragging {
                #expect(lock(s.phase, tracking: s.tracking, editing: editing, pulseOver: true)
                        == lock(s.phase, tracking: s.tracking, editing: editing), "\(s) \(editing)")
            }
        }
    }

    @Test func thePulseLeavesTheTextPathAlone() {
        for s in states {
            #expect(lock(s.phase, tracking: s.tracking, dragging: s.dragging, editing: true, pulseOver: true)
                    == lock(s.phase, tracking: s.tracking, dragging: s.dragging, editing: true), "\(s)")
        }
    }

    #if DEBUG
    @Test func theLaunchArgumentGivesThePulseInFrames() {
        #expect(ContentGatePulse.parse(arguments: ["app"]) == nil, "absent: off")
        #expect(ContentGatePulse.parse(arguments: ["app", "-ZTronGatePulse"]) == 2, "alone: 2 frames")
        #expect(ContentGatePulse.parse(arguments: ["app", "-ZTronGatePulse", "3"]) == 3)
        #expect(ContentGatePulse.parse(arguments: ["app", "-ZTronGatePulse", "0"]) == 0, "0: never disabled")
        #expect(ContentGatePulse.parse(arguments: ["app", "-ZTronGatePulse", "-ZTronPanGestureMode", "high"]) == 2)
        #expect(ContentGatePulse.parse(arguments: ["app", "-ZTronGatePulse", "-1"]) == 2)
        #expect(ContentGatePulse.parse(arguments: ["app", "-ZTronGatePulse", "x"]) == 2)
    }
    #endif
}
