import Foundation
import SwiftUI
import Testing
import ScrollArbitration
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D121 (item 132): the content starts to follow a drag where UIKit's pan begins, at the first sample whose travel along an
/// axis the view can move on reaches the 10 pt hysteresis, and each such axis then leaves behind its travel up to 10 pt
/// (native on 17.5 / 18.5 / 26.5 / 27.0, ITEM132-s1). The recognition (`DragGesture`'s 10 pt along the drag), and so the
/// owner ask, the routes and `.beginDragging`, stay where they were.
@Suite struct PanEngagementTests {
    static let p0 = CGPoint(x: 100, y: 250)

    static func env(_ axes: Axis.Set, _ edit: (inout PanEnvironment) -> Void = { _ in }) -> PanEnvironment {
        var e = PanEnvironment()
        e.axes = axes
        e.boundsX = AxisBounds(min: 0, max: 400)
        e.boundsY = AxisBounds(min: 0, max: 700)
        e.viewport = CGSize(width: 300, height: 600)
        e.presentationOffset = p0
        edit(&e)
        return e
    }

    static func down(_ s: inout PanSession, _ e: PanEnvironment) {
        _ = s.handle(.touchDown(location: .zero, time: 1, touchCount: 1), env: e)
    }

    /// One sample; the environment then reads the offset it set, as the coordinator's next snapshot does.
    static func sample(_ s: inout PanSession, _ e: inout PanEnvironment, _ dx: CGFloat, _ dy: CGFloat) -> [PanEffect] {
        let fx = s.handle(.dragChanged(translation: CGSize(width: dx, height: dy), startLocation: .zero, time: 1.1), env: e)
        if let p = offset(fx) { e.presentationOffset = p }
        return fx
    }

    static func offset(_ fx: [PanEffect]) -> CGPoint? {
        for f in fx.reversed() { if case let .setOffset(p) = f { return p } }
        return nil
    }

    /// A slow straight drag to `end`: samples every 1 pt along it from 10 pt (where `DragGesture` recognizes) to the end.
    /// Returns the last offset.
    static func slowDrag(to end: CGSize, _ e0: PanEnvironment) -> CGPoint {
        var s = PanSession(), e = e0
        down(&s, e)
        let length = hypot(end.width, end.height)
        var last = e.presentationOffset
        for d in Array(stride(from: CGFloat(10), through: length, by: 1)) + [length] {
            let f = d / length
            last = offset(sample(&s, &e, end.width * f, end.height * f)) ?? last
        }
        return last
    }

    static func near(_ a: CGPoint, _ b: CGPoint) -> Bool { abs(a.x - b.x) < 1e-9 && abs(a.y - b.y) < 1e-9 }

    // MARK: One-axis views: exactly 10 pt along the axis, whatever the angle

    /// Native (ITEM132-s1, slow drags from a filler): a vertical view scrolls by the vertical travel minus 10 pt; at 9.5°
    /// the travel never reaches 10 pt and nothing scrolls. `DragGesture` recognized every one of these drags.
    static let verticalDrags: [(CGSize, CGFloat)] = [
        (CGSize(width: 0, height: -60), 50), (CGSize(width: 40, height: -60), 50), (CGSize(width: 50, height: -50), 40),
        (CGSize(width: 60, height: -40), 30), (CGSize(width: 60, height: -20), 10), (CGSize(width: 60, height: -10), 0)]
    static let horizontalDrags: [(CGSize, CGFloat)] = [
        (CGSize(width: -60, height: 0), 50), (CGSize(width: -60, height: -40), 50), (CGSize(width: -40, height: -60), 30),
        (CGSize(width: -20, height: -60), 10)]

    @Test(arguments: verticalDrags)
    func aVerticalViewLosesTenPointsAlongItsAxis(end: CGSize, moved: CGFloat) {
        #expect(Self.near(Self.slowDrag(to: end, Self.env(.vertical)), CGPoint(x: Self.p0.x, y: Self.p0.y + moved)))
    }

    @Test(arguments: horizontalDrags)
    func aHorizontalViewLosesTenPointsAlongItsAxis(end: CGSize, moved: CGFloat) {
        #expect(Self.near(Self.slowDrag(to: end, Self.env(.horizontal)), CGPoint(x: Self.p0.x + moved, y: Self.p0.y)))
    }

    /// 60 right and 40 up on a vertical view: `DragGesture` recognizes 10 pt along the drag, with 5.5 pt of vertical travel.
    /// The drag begins there (`.beginDragging`; the owner ask and the routes read this start), and the content stays until
    /// the vertical travel reaches 10 pt.
    @Test func theContentWaitsForItsAxisAfterTheRecognition() {
        var s = PanSession(), e = Self.env(.vertical)
        Self.down(&s, e)
        #expect(Self.sample(&s, &e, 8.32, -5.55) == [.beginDragging, .setOffset(Self.p0)])
        guard case let .dragging(d) = s.phase else { Issue.record("not dragging"); return }
        #expect(!d.engaged && d.dragStart == Self.p0)
        #expect(Self.sample(&s, &e, 14.8, -9.9) == [.setOffset(Self.p0)])
        #expect(Self.offset(Self.sample(&s, &e, 15.75, -10.5)) == CGPoint(x: 100, y: 250.5))
        #expect(Self.offset(Self.sample(&s, &e, 60, -40)) == CGPoint(x: 100, y: 280))
        guard case let .dragging(engaged) = s.phase else { Issue.record("not dragging"); return }
        #expect(engaged.engaged)
    }

    // MARK: Two-axis views: the cross axis keeps what it travelled when the first axis reached 10 pt

    /// The samples are explicit: the engagement is the first one at 10 pt or more along x or y; there each axis has absorbed
    /// its travel up to 10 pt. A fast drag's first sample is past 10 pt on both axes, so each loses 10.
    @Test func aTwoAxisViewKeepsTheCrossAxisTravelOfTheEngagement() {
        func run(_ samples: [(CGFloat, CGFloat)]) -> CGPoint {
            var s = PanSession(), e = Self.env([.horizontal, .vertical])
            Self.down(&s, e)
            var last = Self.p0
            for (dx, dy) in samples { last = Self.offset(Self.sample(&s, &e, dx, dy)) ?? last }
            return last
        }
        // 60 left, 10 up (9.5°): x reaches 10 at (-12, -2), so y keeps 2 behind: (50, 8).
        #expect(Self.near(run([(-9.9, -1.65), (-12, -2), (-60, -10)]), CGPoint(x: 150, y: 258)))
        // 60 left, 40 up (34°): x reaches 10 at (-12, -8): (50, 32).
        #expect(Self.near(run([(-8.3, -5.5), (-12, -8), (-60, -40)]), CGPoint(x: 150, y: 282)))
        // 45°: both reach 10 at once: (40, 40).
        #expect(Self.near(run([(-7.07, -7.07), (-10, -10), (-50, -50)]), CGPoint(x: 140, y: 290)))
        // Fast, 60 left and 20 up: the first sample, 40 pt along, is past 10 on both axes: (50, 10).
        #expect(Self.near(run([(-37.95, -12.65), (-60, -20)]), CGPoint(x: 150, y: 260)))
        // Before the engagement nothing moves.
        #expect(run([(-9.9, -1.65)]) == Self.p0)
    }

    // MARK: A drag that never engages

    /// 60 right and 8 up on a vertical view: recognized, never 10 pt along y (UIKit's pan never begins): nothing moves and
    /// the lift releases with zero velocity, so a flick does not fling. An engaged drag keeps its velocity.
    @Test func aDragThatNeverEngagesMovesNothingAndFlingsNothing() {
        var s = PanSession(), e = Self.env(.vertical)
        Self.down(&s, e)
        for (dx, dy) in [(9.9, -1.3), (30.0, -4.0), (60.0, -8.0)] { #expect(Self.offset(Self.sample(&s, &e, dx, dy)) == Self.p0) }
        let fx = s.handle(.dragEnded(translation: CGSize(width: 60, height: -8), time: 1.5,
                                     fallbackVelocity: CGVector(dx: 2400, dy: -320)), env: e)
        guard case let .release(r) = fx.last else { Issue.record("no release"); return }
        #expect(r.zeroVelocity && r.origin == Self.p0 && r.liftTime == 1.5 && r.dragStart == Self.p0)

        // UIKit's pan never begins on the lift: a lift whose own translation reaches 10 pt along y engages nothing either.
        var g = PanSession(), f = Self.env(.vertical)
        Self.down(&g, f)
        _ = Self.sample(&g, &f, 9.9, -1.3)
        let gx = g.handle(.dragEnded(translation: CGSize(width: 60, height: -12), time: 1.5,
                                     fallbackVelocity: CGVector(dx: 2400, dy: -480)), env: f)
        #expect(Self.offset(gx) == Self.p0)
        guard case let .release(r2) = gx.last else { Issue.record("no release"); return }
        #expect(r2.zeroVelocity && r2.origin == Self.p0)
        // An engaged drag keeps its velocity, and its lift sample still moves it.
        var k = PanSession(), ke = Self.env(.vertical)
        Self.down(&k, ke)
        _ = Self.sample(&k, &ke, 9.9, -1.3)
        _ = Self.sample(&k, &ke, 20, -12)
        let kx = k.handle(.dragEnded(translation: CGSize(width: 40, height: -30), time: 1.5, fallbackVelocity: nil), env: ke)
        guard case let .release(r3) = kx.last else { Issue.record("no release"); return }
        #expect(!r3.zeroVelocity && r3.origin == CGPoint(x: 100, y: 270))
    }

    // MARK: Which axes count

    /// Only an axis the content can move on begins it: not one neither scrollable nor bouncing, not the other side of the
    /// directional lock.
    @Test func onlyAnAxisTheContentCanMoveOnBeginsIt() {
        // Both axes declared; x neither scrollable nor bouncing: a mostly horizontal drag waits for y.
        var s = PanSession()
        var e = Self.env([.horizontal, .vertical]) { $0.boundsX = AxisBounds(min: 0, max: 0); $0.bouncesX = false
            $0.presentationOffset = CGPoint(x: 0, y: 250) }
        Self.down(&s, e)
        #expect(Self.offset(Self.sample(&s, &e, -12, -4)) == CGPoint(x: 0, y: 250))
        #expect(Self.offset(Self.sample(&s, &e, -30, -10)) == CGPoint(x: 0, y: 250))
        #expect(Self.offset(Self.sample(&s, &e, -60, -20)) == CGPoint(x: 0, y: 260))
        // A bouncing axis counts though it cannot scroll (a declared axis of a view whose content fits, `.automatic`).
        var b = PanSession()
        var be = Self.env([.horizontal, .vertical]) { $0.boundsX = AxisBounds(min: 0, max: 0); $0.presentationOffset = CGPoint(x: 0, y: 250) }
        Self.down(&b, be)
        let banded = Self.offset(Self.sample(&b, &be, -12, -4))!
        #expect(banded.x > 0 && banded.x < 2 && banded.y == 250)
        // The directional lock (vertical, from the recognition sample): the travel along x never begins it.
        var l = PanSession()
        var le = Self.env([.horizontal, .vertical]) { $0.isDirectionalLockEnabled = true }
        Self.down(&l, le)
        #expect(Self.offset(Self.sample(&l, &le, -4.5, -9.2)) == Self.p0)
        #expect(Self.offset(Self.sample(&l, &le, -11, -9.5)) == Self.p0)
        #expect(Self.offset(Self.sample(&l, &le, -12, -10.5)) == CGPoint(x: 100, y: 250.5))
    }

    @Test func theRuleAsAPureFunction() {
        let v = Self.env(.vertical), both = Self.env([.horizontal, .vertical])
        func start(_ dx: CGFloat, _ dy: CGFloat, _ e: PanEnvironment, lock: Axis? = nil, cutoff: Double = 90) -> PanSession.Start {
            PanSession.start(CGSize(width: dx, height: dy), hysteresis: 10, lock: lock, cutoff: cutoff, env: e)
        }
        #expect(start(8.32, -5.55, v) == .wait)
        #expect(start(15, -10, v) == .engage(absorbed: CGSize(width: 10, height: -10)))
        #expect(start(-12, -2, both) == .engage(absorbed: CGSize(width: -10, height: -2)))
        #expect(start(-12, -2, both, lock: .vertical) == .wait)
        #expect(start(30, 0, v) == .wait)
        // Scrolling disabled: no axis.
        var off = v
        off.isScrollEnabled = false
        #expect(start(0, -40, off) == .wait)
        // Hysteresis 0 (tests, `rebase`): the whole translation.
        #expect(PanSession.start(CGSize(width: 3, height: -4), hysteresis: 0, lock: nil, cutoff: 90, env: v)
                == .engage(absorbed: CGSize(width: 3, height: -4)))
    }

    // MARK: The off-axis cutoff of one-axis views

    /// Beyond the cutoff (degrees off the view's one axis, at the sample where the axis reaches 10 pt) UIKit's pan fails:
    /// the drag never moves the content, also when it later turns toward the axis. Within it, or on a two-axis view, it
    /// engages as usual. At the cutoff exactly it engages.
    @Test func aOneAxisViewFailsADragBeyondTheCutoff() {
        let v = Self.env(.vertical), h = Self.env(.horizontal), both = Self.env([.horizontal, .vertical])
        func start(_ dx: CGFloat, _ dy: CGFloat, _ e: PanEnvironment, cutoff: Double, lock: Axis? = nil) -> PanSession.Start {
            PanSession.start(CGSize(width: dx, height: dy), hysteresis: 10, lock: lock, cutoff: cutoff, env: e)
        }
        // 72° off vertical (60 right, 20 up) reaches 10 pt along y at (30, -10).
        #expect(start(30, -10, v, cutoff: 65) == .fail)
        #expect(start(30, -10, v, cutoff: 75) == .engage(absorbed: CGSize(width: 10, height: -10)))
        #expect(start(30, -10, v, cutoff: 90) == .engage(absorbed: CGSize(width: 10, height: -10)))
        // The horizontal mirror.
        #expect(start(-10, -30, h, cutoff: 65) == .fail)
        #expect(start(-15, -10, h, cutoff: 65) == .engage(absorbed: CGSize(width: -10, height: -10)))
        // 45° exactly at a 45° cutoff engages.
        #expect(start(10, -10, v, cutoff: 45) == .engage(absorbed: CGSize(width: 10, height: -10)))
        // Two axes: never.
        #expect(start(-30, -10, both, cutoff: 5) == .engage(absorbed: CGSize(width: -10, height: -10)))
        // A two-axis view held to one axis by the directional lock: not a one-axis view.
        var lockable = both
        lockable.isDirectionalLockEnabled = true
        #expect(start(-30, -10, lockable, cutoff: 5, lock: .vertical) == .engage(absorbed: CGSize(width: -10, height: -10)))
        // An axis that cannot move makes a declared two-axis view a one-axis one.
        let fits = Self.env([.horizontal, .vertical]) { $0.boundsX = AxisBounds(min: 0, max: 0); $0.bouncesX = false }
        #expect(start(-30, -10, fits, cutoff: 65) == .fail)

        // In a session: the failed drag never moves, even when it later turns vertical, and its lift flings nothing.
        var s = PanSession(), e = Self.env(.vertical) { $0.offAxisCutoff = 65 }
        Self.down(&s, e)
        for (dx, dy) in [(9.49, -3.16), (30.0, -10.0), (31.0, -40.0), (31.0, -90.0)] {
            #expect(Self.offset(Self.sample(&s, &e, dx, dy)) == Self.p0)
        }
        guard case let .dragging(d) = s.phase else { Issue.record("not dragging"); return }
        #expect(d.engagement == .failed)
        guard case let .release(r) = s.handle(.dragEnded(translation: CGSize(width: 31, height: -90), time: 1.5,
                                                         fallbackVelocity: nil), env: e).last else { Issue.record("no release"); return }
        #expect(r.zeroVelocity && r.origin == Self.p0)
        // The same drag within the cutoff (75) engages at (30, -10) and follows: 90 - 10.
        var w = PanSession(), we = Self.env(.vertical) { $0.offAxisCutoff = 75 }
        Self.down(&w, we)
        for (dx, dy) in [(9.49, -3.16), (30.0, -10.0)] { _ = Self.sample(&w, &we, dx, dy) }
        #expect(Self.offset(Self.sample(&w, &we, 31, -90)) == CGPoint(x: 100, y: 330))
    }

    @Test(arguments: [(17, 90.0), (18, 90.0), (26, 90.0), (27, 60.0), (28, 60.0), (15, 90.0)])
    func theCutoffPerOS(osMajor: Int, degrees: Double) {
        #expect(PanSession.offAxisCutoff(osMajor: osMajor) == degrees)
    }

    // MARK: The other entries into a drag

    /// The owner decision (a nested pair): the drag engages at the decision when its sample is past 10 pt along y, else
    /// later; a revived yield the same.
    @Test func theArbitratedDragEngagesByTheSameRule() {
        var s = PanSession()
        var e = Self.env(.vertical) { $0.hasArbiter = true }
        Self.down(&s, e)
        #expect(Self.sample(&s, &e, 8.32, -5.55) == [.askOwner(start: .zero, translation: CGSize(width: 8.32, height: -5.55), touchCount: 1)])
        #expect(s.decided(.participant, env: e) == [.beginTracking, .beginDragging, .setOffset(Self.p0)])
        #expect(Self.offset(Self.sample(&s, &e, 60, -40)) == CGPoint(x: 100, y: 280))

        var late = PanSession()
        var le = Self.env(.vertical) { $0.hasArbiter = true }
        Self.down(&late, le)
        _ = Self.sample(&late, &le, 8.32, -5.55)
        _ = Self.sample(&late, &le, 30, -20)
        #expect(Self.offset(late.decided(.participant, env: le)) == CGPoint(x: 100, y: 260))

        var y = PanSession()
        var ye = Self.env(.vertical) { $0.hasArbiter = true }
        Self.down(&y, ye)
        _ = Self.sample(&y, &ye, 8.32, -5.55)
        #expect(y.decided(.container, env: ye) == [])
        _ = Self.sample(&y, &ye, 14.8, -9.9)
        #expect(Self.offset(y.revive(env: ye)) == Self.p0)
        #expect(Self.offset(Self.sample(&y, &ye, 60, -40)) == CGPoint(x: 100, y: 280))
    }

    /// A bounce caught past the top edge: nothing moves until y reaches 10 pt, then the content follows from exactly where
    /// it was, through the rubber band (no jump).
    @Test func theEngagementKeepsACaughtBounceInPlace() {
        var s = PanSession()
        var e = Self.env(.vertical) { $0.presentationOffset = CGPoint(x: 100, y: -37) }
        Self.down(&s, e)
        #expect(Self.offset(Self.sample(&s, &e, 8, 6)) == CGPoint(x: 100, y: -37))
        let at = Self.offset(Self.sample(&s, &e, 9, 10))!
        #expect(abs(at.y + 37) < 1e-6)
        let further = Self.offset(Self.sample(&s, &e, 9, 20))!
        #expect(further.y < -37 && further.y > -47)
    }

    /// The UIKit pan's translation already excludes its hysteresis, per axis from its own begin (F1): the content moves by
    /// the whole recognition sample, a diagonal one too.
    @Test func theUIKitPathMovesByItsWholeTranslation() {
        var s = PanSession()
        var e = Self.env(.vertical) { $0.translationExcludesHysteresis = true }
        Self.down(&s, e)
        #expect(Self.near(Self.offset(Self.sample(&s, &e, 21.7, -16.3))!, CGPoint(x: 100, y: 266.3)))
        guard case let .dragging(d) = s.phase else { Issue.record("not dragging"); return }
        #expect(d.engaged)
    }

    /// The UIKit path with the finger's displacement (`direction`): UIKit's pan begins when either axis reaches 10 pt, so on a
    /// vertical view a drag 56° off the axis began on x, with 6.7 pt of vertical travel in its translation's origin. The
    /// content waits for the vertical displacement to reach 10 pt and then loses exactly 10, as a `UIScrollView` (30 for
    /// 60 right / 40 up, not 33.3). On a two-axis view UIKit's own begin is the rule's: the whole translation, as F1. No
    /// cutoff on the UIKit path (its cones decided).
    @Test func theUIKitPathEngagesOnTheFingersDisplacement() {
        func uikit(_ dx: CGFloat, _ dy: CGFloat, began d0: CGSize, _ s: inout PanSession, _ e: inout PanEnvironment) -> CGPoint? {
            // UIKit's translation: the displacement minus the per-axis clamp at its own begin (U1 Q5).
            let c = CGSize(width: max(-10, min(10, d0.width)), height: max(-10, min(10, d0.height)))
            let fx = s.handle(.dragChanged(translation: CGSize(width: dx - c.width, height: dy - c.height), startLocation: .zero,
                                           time: 1.1, direction: CGSize(width: dx, height: dy)), env: e)
            if let p = Self.offset(fx) { e.presentationOffset = p }
            return Self.offset(fx)
        }
        var s = PanSession()
        var e = Self.env(.vertical) { $0.translationExcludesHysteresis = true; $0.offAxisCutoff = 5 }
        Self.down(&s, e)
        let d0 = CGSize(width: 10.5, height: -7)
        #expect(uikit(10.5, -7, began: d0, &s, &e) == Self.p0)
        #expect(uikit(15, -10, began: d0, &s, &e) == CGPoint(x: 100, y: 250))
        #expect(Self.near(uikit(60, -40, began: d0, &s, &e)!, CGPoint(x: 100, y: 280)))
        // The lift reads UIKit's translation: the same place.
        guard case let .release(r) = s.handle(.dragEnded(translation: CGSize(width: 49.5, height: -33), time: 1.5,
                                                         fallbackVelocity: nil), env: e).last else { Issue.record("no release"); return }
        #expect(Self.near(r.origin, CGPoint(x: 100, y: 280)) && !r.zeroVelocity)
        // Within 45° of the axis UIKit began on it: nothing changes (F1).
        var a = PanSession(), ae = Self.env(.vertical) { $0.translationExcludesHysteresis = true }
        Self.down(&a, ae)
        let a0 = CGSize(width: 7, height: -10.5)
        #expect(Self.near(uikit(7, -10.5, began: a0, &a, &ae)!, CGPoint(x: 100, y: 250.5)))
        #expect(Self.near(uikit(40, -60, began: a0, &a, &ae)!, CGPoint(x: 100, y: 300)))
        // Two axes: UIKit's begin is the rule's.
        var b = PanSession(), be = Self.env([.horizontal, .vertical]) { $0.translationExcludesHysteresis = true }
        Self.down(&b, be)
        let b0 = CGSize(width: -12, height: -2)
        #expect(Self.near(uikit(-12, -2, began: b0, &b, &be)!, CGPoint(x: 102, y: 250)))
        #expect(Self.near(uikit(-60, -10, began: b0, &b, &be)!, CGPoint(x: 150, y: 258)))
    }

    /// The observer missed the touch-down (the session synthesized it): UIKitPanCore's displacement then starts at UIKit's first
    /// sample, about 10 pt along the drag, so the UIKit path keeps F1 (the whole translation); the next sequence reads again.
    @Test func theUIKitPathKeepsF1WhenTheTouchDownWasMissed() {
        var s = PanSession()
        let e = Self.env(.vertical) { $0.translationExcludesHysteresis = true }
        let fx = s.handle(.dragChanged(translation: CGSize(width: 0, height: -21), startLocation: .zero, time: 1.1,
                                       direction: CGSize(width: 0, height: -21)), env: e)
        #expect(Self.offset(fx) == CGPoint(x: 100, y: 271))
        #expect(s.touchDownWasSynthesized)
        _ = s.handle(.dragEnded(translation: CGSize(width: 0, height: -21), time: 1.2, fallbackVelocity: nil), env: e)
        _ = s.handle(.touchesEnded(time: 1.2), env: e)
        Self.down(&s, e)
        #expect(!s.touchDownWasSynthesized)
    }

    /// A pinch's remaining finger rebases a waiting drag: it engages there and follows the live translation from then on.
    @Test func aRebaseEngagesAWaitingDrag() {
        var s = PanSession()
        var e = Self.env(.vertical)
        Self.down(&s, e)
        _ = Self.sample(&s, &e, 8.32, -5.55)
        s.rebase(presentation: CGPoint(x: 100, y: 300), translation: CGSize(width: 8.32, height: -5.55), env: e)
        e.presentationOffset = CGPoint(x: 100, y: 300)
        #expect(Self.near(Self.offset(Self.sample(&s, &e, 8.32, -9.55))!, CGPoint(x: 100, y: 304)))
    }
}
