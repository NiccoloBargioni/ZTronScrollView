import Foundation
import SwiftUI
import Testing
import ScrollArbitration
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D60 U3, below the UIKit shell: the drag-path selection after S2's sheet selector (D95), the cones, the per-view latch,
/// the detector's flips, and the coordinator's side of the shell contract (core inputs, container, picker rule, the
/// per-sequence latch and F1), plus the session reading the direction for the ask and the lock.
@MainActor
@Suite(.serialized)
struct UIKitPanPathTests {
    static func input(_ change: (inout ZTronDragPathInput) -> Void = { _ in }) -> ZTronDragPathInput {
        var i = ZTronDragPathInput()
        i.sheet.gateOpen = true
        i.sheet.scenarios = [.inSheet, .inNativeScrollView]
        i.nativePageSupported = true
        i.inNativeVerticalScrollView = true
        change(&i)
        return i
    }

    // MARK: Selection

    @Test func nativePageTakesTheUIKitPan() {
        #expect(ZTronDragPathSelector.select(Self.input()) == .uikitPan)
        #expect(ZTronDragPath.uikitPan.usesUIKitPan)
        #expect(!ZTronDragPath.swiftUI.usesUIKitPan && !ZTronDragPath.yielding.usesUIKitPan)
        #expect(!ZTronDragPath.sheetProxy(.hit).usesUIKitPan)
    }

    @Test func eachNativePageConditionIsRequired() {
        #expect(ZTronDragPathSelector.select(Self.input { $0.sheet.scenarios = [.inSheet] }) == .swiftUI)
        #expect(ZTronDragPathSelector.select(Self.input { $0.nativePageSupported = false }) == .swiftUI)
        #expect(ZTronDragPathSelector.select(Self.input { $0.inNativeVerticalScrollView = false }) == .swiftUI)
        #expect(ZTronDragPathSelector.select(ZTronDragPathInput()) == .swiftUI)
    }

    /// S2 decides first (D95): the yield wins, then the sheet proxy, then N.
    @Test func theSheetSelectorDecidesFirst() {
        #expect(ZTronDragPathSelector.select(Self.input { $0.sheet.yieldsToSheet = true }) == .yielding)
        #expect(ZTronDragPathSelector.select(Self.input { $0.sheet.attribution = .sheet }) == .sheetProxy(.hit))
        // A set naming only N turns the sheet path off below it (D91's warning): N decides.
        #expect(ZTronDragPathSelector.select(Self.input { $0.sheet.attribution = .sheet; $0.sheet.scenarios = [.inNativeScrollView] })
                == .uikitPan)
    }

    @Test func theConesFollowNAndTheOS() {
        #expect(ZTronDragPathSelector.cones(nativePageHolds: false, osMajor: 27) == .standard)
        #expect(ZTronDragPathSelector.cones(nativePageHolds: true, osMajor: 26) == .nativePage26)
        #expect(ZTronDragPathSelector.cones(nativePageHolds: true, osMajor: 27) == .nativePage27)
        #expect(ZTronDragPathSelector.cones(nativePageHolds: true, osMajor: 28) == .nativePage27)
        #expect(ZTronDragPathSelector.nativePageHolds(Self.input()))
    }

    @Test func theOSGateMatchesTheRuntime() {
        let major = ProcessInfo.processInfo.operatingSystemVersion.majorVersion
        #expect(ZTronDragPathSelector.osMajor == major)
        #expect(ZTronDragPathSelector.nativePageSupported == (major >= 26))
    }

    @Test func theOptionSetKeepsS2sDefault() {
        #expect(ZTronUIKitPan.inNativeScrollView.rawValue == 1)
        #expect(ZTronUIKitPan.standard == [.inSheet])
        #expect(!ZTronUIKitPan.standard.contains(.inNativeScrollView))
    }

    // MARK: Latch and detector

    @Test func theFirstSetWinsAndTheChangeLogsOnce() {
        ZTronRenderCounters.reset()
        let s = ZTronDragPathState()
        #expect(s.latched == nil)
        #expect(s.latch([.inNativeScrollView]) == [.inNativeScrollView])
        #expect(s.latch([.inNativeScrollView]) == [.inNativeScrollView])
        #expect(ZTronRenderCounters.value("uikitpan.latchIgnored") == 0)
        #expect(s.latch([]) == [.inNativeScrollView])
        #expect(s.latch([.inSheet]) == [.inNativeScrollView])
        #expect(ZTronRenderCounters.value("uikitpan.latchIgnored") == 1)
    }

    @Test func theDetectorPublishesOnlyFlips() {
        let s = ZTronDragPathState()
        var sends = 0
        let sub = s.objectWillChange.sink { sends += 1 }
        s.setInNativeVerticalScrollView(false)
        #expect(sends == 0)
        s.setInNativeVerticalScrollView(true)
        s.setInNativeVerticalScrollView(true)
        #expect(sends == 1 && s.inNativeVerticalScrollView)
        s.setInNativeVerticalScrollView(false)
        #expect(sends == 2 && !s.inNativeVerticalScrollView)
        sub.cancel()
    }

    // MARK: Coordinator side

    func coordinator(_ axes: Axis.Set, content: CGSize, viewport: CGSize = CGSize(width: 100, height: 200),
                     configure: (ZTronScrollState) -> Void = { _ in }) -> PanCoordinator {
        let s = makeState(.preferred)
        s.setMetrics(ScrollMetrics(viewportSize: viewport, contentSize: content, displayScale: 2))
        configure(s)
        return PanCoordinator(state: s, axes: axes)
    }

    @Test func theCoreInputReadsTheRawAxisInputs() {
        let c = coordinator(.vertical, content: CGSize(width: 100, height: 600))
        c.yieldsToSheet = true
        var i = c.uikitPanInput(cones: .nativePage27, isEnvironmentEnabled: false)
        #expect(i.isScrollEnabled && i.yieldsToSheet && !i.isEnvironmentEnabled && i.cones == .nativePage27)
        #expect(i.vertical == .init(isInAxes: true, isScrollable: true))
        #expect(i.horizontal == .init())
        #expect(i.container == nil)

        // `.always` (with `bounces`), `alwaysBounce` and a refresher, never `bouncesX/Y`.
        let fits = coordinator([.horizontal, .vertical], content: CGSize(width: 100, height: 200)) { s in
            s.alwaysBounceHorizontal = true
        }
        fits.settings.bounceY = .always
        let refresh = RefreshCoordinator(state: fits.state)
        refresh.setSpecs([.trailing: RefresherSpec(action: { _ in })])
        fits.refresh = refresh
        i = fits.uikitPanInput(cones: .standard, isEnvironmentEnabled: true)
        #expect(i.horizontal == .init(isInAxes: true, alwaysBounces: true, refresherBounces: true))
        #expect(i.vertical == .init(isInAxes: true, bouncesAlways: true))
        fits.state.bounces = false
        #expect(!fits.uikitPanInput(cones: .standard, isEnvironmentEnabled: true).vertical.bouncesAlways)
    }

    @Test func theContainerIsTheOneAxisArbiter() {
        // A nested one-axis outer: its effective axis, the arbiter's static 45° (item 131, D120).
        let outer = coordinator(.horizontal, content: CGSize(width: 300, height: 200))
        let inner = coordinator([.horizontal, .vertical], content: CGSize(width: 100, height: 200))
        inner.setArbiter(outer.nestedArbiter)
        #expect(inner.uikitPanInput(cones: .standard, isEnvironmentEnabled: true).container
                == .init(pagingAxis: .horizontal, tolerance: 45))
        let vOuter = coordinator(.vertical, content: CGSize(width: 100, height: 600))
        inner.setArbiter(vOuter.nestedArbiter)
        #expect(inner.uikitPanInput(cones: .standard, isEnvironmentEnabled: true).container
                == .init(pagingAxis: .vertical, tolerance: 45))
        // A two-axis outer follows any direction: no container.
        let both = coordinator([.horizontal, .vertical], content: CGSize(width: 300, height: 600))
        inner.setArbiter(both.nestedArbiter)
        #expect(inner.uikitPanInput(cones: .standard, isEnvironmentEnabled: true).container == nil)
        // An external reference arbiter: its own axis and tolerance.
        inner.setArbiter(ReferenceScrollArbiter(pagingAxis: .vertical, directionTolerance: 20))
        #expect(inner.uikitPanInput(cones: .standard, isEnvironmentEnabled: true).container
                == .init(pagingAxis: .vertical, tolerance: 20))
        inner.setArbiter(ReferenceScrollArbiter(pagingAxis: .horizontal))
        #expect(inner.uikitPanInput(cones: .standard, isEnvironmentEnabled: true).container == .init(pagingAxis: .horizontal))
        // Any other arbiter: none.
        inner.setArbiter(OtherArbiter())
        #expect(inner.uikitPanInput(cones: .standard, isEnvironmentEnabled: true).container == nil)
    }

    final class OtherArbiter: ScrollArbiter {
        let base = ReferenceScrollArbiter()
        var coordinateSpaceName: String { base.coordinateSpaceName }
        func register(_ participant: any ScrollArbitrationParticipant, frame: CGRect) -> ScrollArbitrationToken {
            base.register(participant, frame: frame)
        }
        func update(_ token: ScrollArbitrationToken, frame: CGRect) {}
        func unregister(_ token: ScrollArbitrationToken) {}
        func owner(ofDragFrom start: CGPoint, translation: CGSize, touchCount: Int,
                   participant: ScrollArbitrationToken) -> ScrollOwner { .participant }
    }

    @Test func thePickerRuleKeepsVerticalDragsOnAWheel() {
        ZTronRenderCounters.reset()
        let c = coordinator(.vertical, content: CGSize(width: 100, height: 600))
        #expect(!c.pickerAbsorbsUIKitPan(direction: CGSize(width: 0, height: 20)))       // no report
        c.touchSequenceBegan(onPicker: true)
        #expect(!c.pickerAbsorbsUIKitPan(direction: CGSize(width: 0, height: 20)))       // modifier off
        c.pickersAbsorbDrags = true
        #expect(c.pickerAbsorbsUIKitPan(direction: CGSize(width: 0, height: 20)))
        #expect(!c.pickerAbsorbsUIKitPan(direction: CGSize(width: 0, height: 20)))       // once per sequence
        #expect(ZTronRenderCounters.value("picker.declined") == 1)
        c.touchSequenceBegan(onPicker: true)
        #expect(!c.pickerAbsorbsUIKitPan(direction: CGSize(width: 30, height: 20)))      // across the wheel: ours
    }

    @Test func thePathIsLatchedAtTheTouchDownAndSetsF1() {
        let c = coordinator(.vertical, content: CGSize(width: 100, height: 600))
        #expect(!c.peekEnvironment().translationExcludesHysteresis && !c.sequenceUsesUIKitPan)
        c.dragPath = .uikitPan
        #expect(c.peekEnvironment().translationExcludesHysteresis)
        #expect(!c.sequenceUsesUIKitPan)                                    // not before the touch-down
        c.handle(.touchDown(location: CGPoint(x: 50, y: 100), time: 0, touchCount: 1))
        #expect(c.sequenceUsesUIKitPan)
        c.dragPath = .swiftUI                                               // a flip mid-sequence changes nothing
        #expect(c.sequenceUsesUIKitPan)
        c.handle(.touchesEnded(time: 0))
        c.handle(.touchDown(location: CGPoint(x: 50, y: 100), time: 0, touchCount: 1))
        #expect(!c.sequenceUsesUIKitPan)
    }

    // MARK: Session: the direction drives the ask and the lock

    @Test func theAskReadsTheDirection() {
        var s = PanSession()
        var e = PanEnvironment()
        e.axes = .horizontal
        e.boundsX = AxisBounds(min: 0, max: 200)
        e.hasArbiter = true
        _ = s.handle(.touchDown(location: CGPoint(x: 50, y: 50), time: 0, touchCount: 1), env: e)
        let bent = CGSize(width: 1.7, height: 0), real = CGSize(width: 12, height: 10)
        let fx = s.handle(.dragChanged(translation: bent, startLocation: CGPoint(x: 50, y: 50), time: 0.1, direction: real), env: e)
        #expect(fx == [.askOwner(start: CGPoint(x: 50, y: 50), translation: real, touchCount: 1)])
        // Samples while waiting keep it current; the SwiftUI path (nil) asks with the translation.
        _ = s.handle(.dragChanged(translation: bent, startLocation: CGPoint(x: 50, y: 50), time: 0.2, direction: nil), env: e)
        guard case let .awaitingDecision(p) = s.phase else { Issue.record("not waiting"); return }
        #expect(p.direction == nil && p.heading == bent)
        var t = PanSession()
        _ = t.handle(.touchDown(location: .zero, time: 0, touchCount: 1), env: e)
        #expect(t.handle(.dragChanged(translation: bent, startLocation: .zero, time: 0.1), env: e)
                == [.askOwner(start: .zero, translation: bent, touchCount: 1)])
    }

    @Test func theLockReadsTheDirection() {
        var e = PanEnvironment()
        e.axes = [.horizontal, .vertical]
        e.isDirectionalLockEnabled = true
        e.boundsX = AxisBounds(min: 0, max: 200)
        e.boundsY = AxisBounds(min: 0, max: 200)
        var s = PanSession()
        _ = s.handle(.touchDown(location: .zero, time: 0, touchCount: 1), env: e)
        // The bent translation reads horizontal; the real direction is diagonal: no lock.
        _ = s.handle(.dragChanged(translation: CGSize(width: 20, height: 2), startLocation: .zero, time: 0.1,
                                  direction: CGSize(width: 20, height: 15)), env: e)
        guard case let .dragging(d) = s.phase else { Issue.record("not dragging"); return }
        #expect(d.lock == nil)
        // Ignored after the decision, the yielded sample keeps the direction for a revival.
        var y = PanSession()
        var a = e
        a.hasArbiter = true
        _ = y.handle(.touchDown(location: .zero, time: 0, touchCount: 1), env: a)
        _ = y.handle(.dragChanged(translation: .zero, startLocation: .zero, time: 0.1, direction: CGSize(width: 1, height: 0)), env: a)
        _ = y.decided(.container, env: a)
        _ = y.handle(.dragChanged(translation: CGSize(width: 30, height: 1), startLocation: .zero, time: 0.2,
                                  direction: CGSize(width: 40, height: 2)), env: a)
        _ = y.revive(env: a)
        guard case let .dragging(r) = y.phase else { Issue.record("not revived"); return }
        #expect(r.lock == .horizontal)
    }
}
