#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import UIKit.UIGestureRecognizerSubclass
@testable import ZTronScrollView

// Item 47 (option B2): the control claim's UIKit shell on a real `UIWindow` (the D31 / D60 shell-test precedent): the
// recognizer's settings, install, touch-down walk, 4 pt decision, finish, `canPrevent` per recognizer view, the hosted anchor
// and its attach in a `ZTronScrollView` tree.

/// A touch whose hit view and window location the test sets.
final class ClaimTouch: UITouch {
    var hit: UIView?
    var at = CGPoint.zero
    override var view: UIView? { hit }
    override func location(in view: UIView?) -> CGPoint { view.map { $0.convert(at, from: nil) } ?? at }
}

/// The claim's owner as the tests see it: what it was asked, claimed and told.
@MainActor final class FakeClaimOwner: ControlClaimOwner {
    var scrollsX = false
    /// The slider route's y walk (D119, `SliderRouteOwner`).
    var scrollsY = false
    private(set) var asked: [CGPoint] = []
    private(set) var askedY: [CGPoint] = []
    private(set) var claimedAt: [CGPoint] = []
    private(set) var ended = 0
    func scrollsHorizontally(under local: CGPoint) -> Bool { asked.append(local); return scrollsX }
    func scrollsVertically(under local: CGPoint) -> Bool { askedY.append(local); return scrollsY }
    func controlClaimed(under local: CGPoint) { claimedAt.append(local) }
    func controlClaimEnded() { ended += 1 }
}

/// A place that counts the tip lookups (route A's superview walk) and puts every touch in or out of the viewport.
@MainActor final class CountingClaimPlace: ControlClaimPlace {
    var inViewport = true
    private(set) var tips = 0
    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool) { (touch.location(in: nil), inViewport) }
    func tip(above hit: UIView?) -> UIView? { tips += 1; return hit }
}

@MainActor final class ClaimHostModel: ObservableObject {
    @Published var on = true
    @Published var owner = FakeClaimOwner()
}

struct ClaimHost: View {
    @ObservedObject var model: ClaimHostModel
    var body: some View {
        Color.clear.background(Group { if model.on { ControlClaimAnchor(owner: model.owner) } })
    }
}

@MainActor
@Suite(.serialized, .claimHooks)
struct ControlClaimShellTests {
    /// The anchor in every test here (route A's own tests: `ControlClaimRouteTests`), and a scene source that never reaches
    /// `UIApplication.shared`, which the unit tests do not have.
    init() {
        ControlClaimRoutePolicy.override = .anchor
        ViewWindowFinder.sceneSource = { [] }
    }

    /// A window with a host view: the anchor (300 × 500 at the origin), a slider and a switch whose hit view is a plain view
    /// three levels inside it (as measured on 17.5 / 18.5), all in the host as in SwiftUI's content.
    @MainActor struct Rig {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let anchor = ControlClaimAnchorView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
        let slider = UISlider(frame: CGRect(x: 20, y: 100, width: 200, height: 30))
        let toggle = UISwitch(frame: CGRect(x: 20, y: 200, width: 60, height: 30))
        let switchHit = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        let owner = FakeClaimOwner()
        var claim: ControlClaimRecognizer { anchor.recognizer }

        init() {
            anchor.recognizer.owner = owner
            window.addSubview(host)
            host.addSubview(anchor)
            host.addSubview(slider)
            host.addSubview(toggle)
            let a = UIView(), b = UIView()
            toggle.addSubview(a)
            a.addSubview(b)
            b.addSubview(switchHit)
        }

        func touch(_ hit: UIView?, at p: CGPoint) -> ClaimTouch {
            let t = ClaimTouch()
            t.hit = hit
            t.at = p
            return t
        }

        func event(_ touches: UITouch...) -> ScriptedEvent { event(touches) }

        func event(_ touches: [UITouch]) -> ScriptedEvent {
            let e = ScriptedEvent()
            e.touchSet = Set(touches)
            return e
        }

        /// Touch-down on `hit` at `p`, then a move to `p + d`.
        func drag(_ hit: UIView?, at p: CGPoint, by d: CGVector) -> ClaimTouch {
            let t = touch(hit, at: p)
            claim.touchesBegan([t], with: event(t))
            t.at = CGPoint(x: p.x + d.dx, y: p.y + d.dy)
            claim.touchesMoved([t], with: event(t))
            return t
        }
    }

    /// UIKit 26+ leaves a recognizer that the test feeds touches outside its gesture environment in `.possible` (measured on
    /// 27.0). The state checks run below 26, where the claim is built (from 26 the 26 SDK runs N instead); the rest runs everywhere.
    private static let statesMove: Bool = {
        if #available(iOS 26, *) { return false } else { return true }
    }()

    @Test func theClaimTouchesNothingAndCannotBePrevented() {
        let rig = Rig()
        let g = rig.claim
        #expect(!g.cancelsTouchesInView && !g.delaysTouchesBegan && !g.delaysTouchesEnded)
        #expect(!g.canBePrevented(by: UIPanGestureRecognizer()))
        #expect(g.place === rig.anchor && g.owner === rig.owner && g.claimed == nil)
    }

    @Test func theAnchorInstallsTheRecognizerOnItsWindow() {
        let rig = Rig()
        #expect(rig.claim.view === rig.window)
        rig.claim.install(on: rig.window)                      // already there: nothing changes
        #expect(rig.window.gestureRecognizers?.filter { $0 === rig.claim }.count == 1)
        rig.anchor.removeFromSuperview()
        #expect(rig.claim.view == nil)
        let other = UIWindow(frame: rig.window.frame)
        other.addSubview(rig.anchor)
        #expect(rig.claim.view === other)
    }

    @Test func aMostlyHorizontalDragFromASliderIsClaimedAt4pt() {
        ZTronRenderCounters.reset()
        let rig = Rig()
        let t = rig.drag(rig.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 3, dy: 0))
        #expect(rig.claim.state == .possible && rig.claim.claimed == .slider && rig.owner.claimedAt.isEmpty)
        #expect(rig.owner.asked == [CGPoint(x: 50, y: 115)])                        // once, at touch-down, viewport space
        t.at = CGPoint(x: 55, y: 113)
        rig.claim.touchesMoved([t], with: rig.event(t))
        #expect((!Self.statesMove || rig.claim.state == .began) && ZTronRenderCounters.value("claim.began") == 1)
        #expect(rig.owner.claimedAt == [CGPoint(x: 50, y: 115)] && rig.owner.ended == 0)   // the touch-down point
        rig.claim.touchesMoved([t], with: rig.event(t))
        #expect(!Self.statesMove || rig.claim.state == .changed)
        rig.claim.touchesEnded([t], with: rig.event(t))
        #expect(!Self.statesMove || rig.claim.state == .ended)
        rig.claim.reset()
        #expect(rig.claim.claimed == nil && rig.owner.ended == 1)
        rig.claim.reset()                                                           // a sequence it never claimed
        #expect(rig.owner.ended == 1)
    }

    /// The real owner: the claim marks the coordinator (the drop rule itself is `ControlClaimDeclineTests`') and its reset
    /// clears the mark.
    @Test func theClaimHandsTheSequenceToTheCoordinatorUntilItEnds() {
        let rig = Rig()
        let s = makeState(.preferred)
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 300, height: 500), contentSize: CGSize(width: 300, height: 2000),
                                   displayScale: 2))
        let coordinator = PanCoordinator(state: s, axes: .vertical)
        rig.claim.owner = coordinator
        _ = rig.drag(rig.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 6, dy: -2))
        #expect(coordinator.declinedForControl)
        rig.claim.reset()
        #expect(!coordinator.declinedForControl)
    }

    @Test func aClaimedSequenceThatIsCancelledIsCancelled() {
        let rig = Rig()
        let t = rig.drag(rig.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: -6, dy: 1))
        #expect(rig.claim.claimed == .slider && (!Self.statesMove || rig.claim.state == .began))
        rig.claim.touchesCancelled([t], with: rig.event(t))
        #expect(!Self.statesMove || rig.claim.state == .cancelled)
    }

    @Test func aSteepDragOrAViewThatScrollsXFails() {
        let steep = Rig()
        _ = steep.drag(steep.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 3, dy: -6))
        #expect(!Self.statesMove || steep.claim.state == .failed)
        #expect(steep.owner.claimedAt.isEmpty)
        let carousel = Rig()
        carousel.owner.scrollsX = true
        _ = carousel.drag(carousel.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 8, dy: 0))
        #expect((!Self.statesMove || carousel.claim.state == .failed) && carousel.owner.asked == [CGPoint(x: 50, y: 115)])
        carousel.claim.reset()
        #expect(carousel.owner.claimedAt.isEmpty && carousel.owner.ended == 0)
        let orphan = Rig()
        orphan.claim.owner = nil                                                    // no owner: nothing scrolls x, nobody told
        _ = orphan.drag(orphan.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 8, dy: 0))
        #expect(!Self.statesMove || orphan.claim.state == .began)
        orphan.claim.reset()
        #expect(orphan.owner.asked.isEmpty && orphan.owner.claimedAt.isEmpty && orphan.owner.ended == 0)
    }

    @Test func aLiftBeforeTheDecisionFails() {
        let lift = Rig()
        let t = lift.drag(lift.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 1, dy: 0))
        lift.claim.touchesEnded([t], with: lift.event(t))
        #expect(!Self.statesMove || lift.claim.state == .failed)
        let cancel = Rig()
        let u = cancel.drag(cancel.slider, at: CGPoint(x: 50, y: 115), by: .zero)
        cancel.claim.touchesCancelled([u], with: cancel.event(u))
        #expect(!Self.statesMove || cancel.claim.state == .failed)
    }

    @Test func touchDownFailsOffTheViewportOffAControlOrWithASecondTouch() {
        let outside = Rig()
        _ = outside.drag(outside.slider, at: CGPoint(x: 350, y: 115), by: .zero)   // right of the 300 pt anchor
        #expect(outside.claim.claimed == nil && (!Self.statesMove || outside.claim.state == .failed))
        let plain = Rig()
        _ = plain.drag(plain.host, at: CGPoint(x: 50, y: 400), by: .zero)
        #expect(plain.claim.claimed == nil && (!Self.statesMove || plain.claim.state == .failed))
        let two = Rig()
        let a = two.touch(two.slider, at: CGPoint(x: 50, y: 115)), b = two.touch(two.slider, at: CGPoint(x: 80, y: 115))
        two.claim.touchesBegan([a], with: two.event(a, b))
        #expect(two.claim.claimed == nil && (!Self.statesMove || two.claim.state == .failed))
        let late = Rig()
        _ = late.drag(late.slider, at: CGPoint(x: 50, y: 115), by: .zero)
        let c = late.touch(late.slider, at: CGPoint(x: 80, y: 115))
        late.claim.touchesBegan([c], with: late.event(c))                          // a second finger before the decision
        #expect(!Self.statesMove || late.claim.state == .failed)
        let gone = Rig()
        gone.anchor.recognizer.place = nil                                         // no place: no viewport
        _ = gone.drag(gone.slider, at: CGPoint(x: 50, y: 115), by: .zero)
        #expect(gone.claim.claimed == nil && (!Self.statesMove || gone.claim.state == .failed))
    }

    /// Review item 97 (2): only a touch-down the claim tracks looks for the tip.
    @Test func onlyATrackedTouchDownLooksForTheTip() {
        let rig = Rig()
        let place = CountingClaimPlace()
        func down(_ hit: UIView, inViewport: Bool = true, second: Bool = false) -> ControlClaimRecognizer {
            let claim = ControlClaimRecognizer(place: place)
            place.inViewport = inViewport
            let t = rig.touch(hit, at: CGPoint(x: 50, y: 115))
            let others = second ? [t, rig.touch(hit, at: CGPoint(x: 80, y: 115))] : [t]
            claim.touchesBegan([t], with: rig.event(others))
            return claim
        }
        #expect(down(rig.host).claimed == nil)                                      // off a control
        #expect(down(rig.slider, inViewport: false).claimed == nil)                 // off the viewport
        #expect(down(rig.slider, second: true).claimed == nil)                      // a second touch
        #expect(place.tips == 0)
        #expect(down(rig.slider).claimed == .slider && place.tips == 1)
    }

    /// Review item 97 (3): the view disappears mid-claim. The recognizer's removal ends the claim once, whether or not UIKit
    /// resets the recognizer then, and the coordinator takes drags again.
    @Test func aRemovalMidClaimEndsTheClaimOnce() {
        let rig = Rig()
        _ = rig.drag(rig.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 6, dy: 0))
        #expect(rig.owner.claimedAt.count == 1 && rig.owner.ended == 0)
        rig.anchor.removeFromSuperview()                                            // `install(on: nil)`
        #expect(rig.claim.view == nil && rig.owner.ended == 1)
        rig.claim.reset()
        #expect(rig.owner.ended == 1)                                               // once
        let other = UIWindow(frame: rig.window.frame)
        other.addSubview(rig.anchor)                                                // a move with no claim reports nothing
        #expect(rig.claim.view === other && rig.owner.ended == 1)

        let real = Rig()
        let s = makeState(.preferred)
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 300, height: 500), contentSize: CGSize(width: 300, height: 2000),
                                   displayScale: 2))
        let coordinator = PanCoordinator(state: s, axes: .vertical)
        real.claim.owner = coordinator
        _ = real.drag(real.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 6, dy: -2))
        #expect(coordinator.declinedForControl)
        real.anchor.removeFromSuperview()
        #expect(!coordinator.declinedForControl)
    }

    @Test func touchesOutsideTheSequenceChangeNothing() {
        let rig = Rig()
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 115))
        rig.claim.touchesMoved([t], with: rig.event(t))                            // no touch-down seen: stays possible
        #expect(rig.claim.state == .possible)
        rig.claim.touchesBegan([t], with: rig.event(t))
        rig.claim.touchesBegan([t], with: rig.event(t))
        #expect(!Self.statesMove || rig.claim.state == .failed)
        rig.claim.touchesBegan([t], with: rig.event(t))                            // not possible: ignored
        rig.claim.touchesMoved([t], with: rig.event(t))
        #expect(!Self.statesMove || rig.claim.state == .failed)
    }

    @Test func theWalkFindsASwitchThreeLevelsUpAndSkipsDisabledControls() {
        let rig = Rig()
        #expect(ControlClaimRecognizer.control(at: rig.slider) == .slider)
        #expect(ControlClaimRecognizer.control(at: rig.switchHit) == .toggle)
        #expect(ControlClaimRecognizer.control(at: rig.host) == nil)
        #expect(ControlClaimRecognizer.control(at: nil) == nil)
        #expect(ControlClaimRecognizer.control(at: UIControl()) == nil)                // enabled, neither a slider nor a switch
        let deep = UIView()
        var top = deep
        for _ in 0..<4 { let v = UIView(); v.addSubview(top); top = v }               // five plain views, then the switch
        rig.toggle.addSubview(top)
        #expect(ControlClaimRecognizer.control(at: deep) == nil)
        rig.slider.isEnabled = false
        #expect(ControlClaimRecognizer.control(at: rig.slider) == nil)
    }

    @Test func canPreventStopsVerticalScrollViewsAndAClaimedSwitchsHost() {
        let page = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
        page.contentSize = CGSize(width: 300, height: 2000)
        let carousel = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
        carousel.contentSize = CGSize(width: 900, height: 100)
        let bouncing = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
        bouncing.alwaysBounceHorizontal = true
        let detached = UIPanGestureRecognizer()
        /// One rig per claimed control: SwiftUI's stand-in on the host, a window recognizer, the switch's own.
        func rig() -> (Rig, host: UIGestureRecognizer, window: UIGestureRecognizer, switchOwn: UIGestureRecognizer) {
            let r = Rig()
            let h = UIPanGestureRecognizer(), w = UIPanGestureRecognizer(), s = UIPanGestureRecognizer()
            r.host.addGestureRecognizer(h)
            r.window.addGestureRecognizer(w)
            r.switchHit.addGestureRecognizer(s)
            return (r, h, w, s)
        }

        let slider = rig()
        _ = slider.0.drag(slider.0.slider, at: CGPoint(x: 50, y: 115), by: CGVector(dx: 6, dy: 0))
        let s = slider.0.claim
        #expect(s.claimed == .slider && (!Self.statesMove || s.state == .began))
        #expect(s.canPrevent(page.panGestureRecognizer))
        #expect(!s.canPrevent(carousel.panGestureRecognizer))
        #expect(!s.canPrevent(bouncing.panGestureRecognizer))
        #expect(!s.canPrevent(slider.window))
        #expect(!s.canPrevent(slider.host))                                        // a slider leaves SwiftUI's recognizer
        #expect(!s.canPrevent(detached))

        let toggle = rig()
        _ = toggle.0.drag(toggle.0.switchHit, at: CGPoint(x: 25, y: 205), by: CGVector(dx: 6, dy: 0))
        let t = toggle.0.claim
        #expect(t.claimed == .toggle && (!Self.statesMove || t.state == .began))
        #expect(t.canPrevent(page.panGestureRecognizer))
        #expect(t.canPrevent(toggle.host))                                         // B2: the hosting view's recognizer
        #expect(!t.canPrevent(toggle.window))
        #expect(!t.canPrevent(toggle.switchOwn))                                   // never the switch's own
        #expect(!t.canPrevent(detached))
        #expect(!t.canPrevent(carousel.panGestureRecognizer))
    }

    @Test func theHostedAnchorInstallsUpdatesAndUninstalls() {
        ZTronRenderCounters.reset()
        let model = ClaimHostModel()
        let window = host(ClaimHost(model: model))
        #expect(ZTronRenderCounters.value("claim.made") == 1)
        let anchor = Self.anchors(in: window).first
        #expect(anchor?.recognizer.view === window && anchor?.isUserInteractionEnabled == false)
        #expect(anchor?.recognizer.owner === model.owner)
        let second = FakeClaimOwner()
        model.owner = second
        pump(0.1)
        #expect(anchor?.recognizer.owner === second)
        model.on = false
        pump(0.1)
        #expect(anchor?.recognizer.view == nil && Self.anchors(in: window).isEmpty)
    }

    @Test func theAttachBuildsTheAnchorOnlyWhenEnabled() {
        ZTronRenderCounters.reset()
        let owner = PanCoordinator(state: makeState(.preferred), axes: .vertical)
        let on = host(Color.clear.modifier(ControlClaimAttach(enabled: true, owner: owner)))
        let off = host(Color.clear.modifier(ControlClaimAttach(enabled: false, owner: owner)))
        #expect(ZTronRenderCounters.value("claim.made") == 1)
        #expect(Self.anchors(in: on).count == 1 && Self.anchors(in: off).isEmpty)
        #expect(Self.anchors(in: on).first?.recognizer.owner === owner)
    }

    /// Below N the outermost opted-in view builds the one claim of its tree; the option or the plain set builds none.
    @Test func onlyTheOutermostOptedInViewBuildsAClaim() {
        let below = !ZTronDragPathSelector.nativePageSupported
        func made(_ set: ZTronUIKitPan, _ option: ZTronControlDrags) -> Int {
            ZTronRenderCounters.reset()
            let w = host(ZTronScrollView(.vertical) {
                ZTronScrollView(.vertical) { Color.red.frame(height: 400) }.frame(height: 100)
            }.ztronScrollUIKitPan(set, controlDrags: option))
            defer { _ = w }
            return ZTronRenderCounters.value("claim.made")
        }
        #expect(made([.inSheet, .inNativeScrollView], .control) == (below ? 1 : 0))
        #expect(made([.inSheet, .inNativeScrollView], .ancestorGestures) == 0)
        #expect(made(.standard, .control) == 0)
    }

    /// The axis walk (design §4 risk, measured on 17.5: a slider in a horizontal ZTron carousel inside the outermost vertical
    /// view, in a native page, must stay the carousel's as natively): the outermost asks the views nested under the point.
    @Test func theAxisWalkFindsAHorizontalViewNestedUnderThePoint() {
        func coordinator(_ axes: Axis.Set, viewport: CGSize, content: CGSize) -> PanCoordinator {
            let s = makeState(.preferred)
            s.setMetrics(ScrollMetrics(viewportSize: viewport, contentSize: content, displayScale: 2))
            return PanCoordinator(state: s, axes: axes)
        }
        let outer = coordinator(.vertical, viewport: CGSize(width: 300, height: 500), content: CGSize(width: 300, height: 2000))
        let middle = coordinator(.vertical, viewport: CGSize(width: 300, height: 200), content: CGSize(width: 300, height: 600))
        let carousel = coordinator(.horizontal, viewport: CGSize(width: 300, height: 100), content: CGSize(width: 900, height: 100))
        let m = ArbitrationParticipant(arbiter: outer.nestedArbiter, coordinator: middle)
        m.register(frame: CGRect(x: 0, y: 100, width: 300, height: 200))           // in the outer's content space
        let c = ArbitrationParticipant(arbiter: middle.nestedArbiter, coordinator: carousel)
        c.register(frame: CGRect(x: 0, y: 50, width: 300, height: 100))            // in the middle's content space
        #expect(!outer.scrollsHorizontally(under: CGPoint(x: 50, y: 50)))           // the outer's own rows
        #expect(!outer.scrollsHorizontally(under: CGPoint(x: 50, y: 120)))          // the middle, above its carousel
        #expect(outer.scrollsHorizontally(under: CGPoint(x: 50, y: 170)))           // the carousel, two levels down
        #expect(outer.nestedArbiter.inner(at: CGPoint(x: 50, y: 400)) == nil)
        let panel = ArbitrationRegistrationTests.FakePanel()                         // a public registration: no coordinator
        _ = outer.nestedArbiter.register(panel, frame: CGRect(x: 0, y: 350, width: 300, height: 100))
        #expect(outer.nestedArbiter.inner(at: CGPoint(x: 50, y: 400)) == nil)
        #expect(!outer.scrollsHorizontally(under: CGPoint(x: 50, y: 400)))
        let twin = ArbitrationParticipant(arbiter: outer.nestedArbiter, coordinator: carousel)   // the middle's area: the later registration wins
        twin.register(frame: CGRect(x: 0, y: 100, width: 300, height: 200))
        #expect(outer.nestedArbiter.inner(at: CGPoint(x: 50, y: 120))?.frame == CGRect(x: 0, y: 100, width: 300, height: 200))
        #expect(outer.nestedArbiter.inner(at: CGPoint(x: 50, y: 120))?.coordinator === carousel)
        twin.unregister()
        c.unregister()
        #expect(!outer.scrollsHorizontally(under: CGPoint(x: 50, y: 170)))
        let wide = coordinator(.horizontal, viewport: CGSize(width: 300, height: 500), content: CGSize(width: 900, height: 500))
        #expect(wide.scrollsHorizontally(under: CGPoint(x: 50, y: 50)))             // the view itself
        wide.settings.isScrollEnabled = false
        #expect(!wide.scrollsHorizontally(under: CGPoint(x: 50, y: 50)))            // disabled: takes no drag
    }

    private func innerCoordinator(_ axes: Axis.Set) -> PanCoordinator {
        let s = makeState(.preferred)
        let content = axes == .horizontal ? CGSize(width: 900, height: 100) : CGSize(width: 300, height: 600)
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 300, height: 100), contentSize: content, displayScale: 2))
        return PanCoordinator(state: s, axes: axes)
    }

    private func outerCoordinator() -> PanCoordinator {
        let s = makeState(.preferred)
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 300, height: 500), contentSize: CGSize(width: 300, height: 2000),
                                   displayScale: 2))
        return PanCoordinator(state: s, axes: .vertical)
    }

    /// Equal areas under a point: the latest registered (the topmost view) wins, whatever the dictionary's order.
    @Test func equalAreaOverlapPicksTheLastRegistered() {
        let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        for _ in 0..<20 {
            let arbiter = NestedScrollArbiter()
            let a = innerCoordinator(.vertical), b = innerCoordinator(.vertical)
            let pa = ArbitrationParticipant(arbiter: arbiter, coordinator: a)
            let pb = ArbitrationParticipant(arbiter: arbiter, coordinator: b)
            pa.register(frame: frame)
            pb.register(frame: frame)
            #expect(arbiter.inner(at: CGPoint(x: 5, y: 5))?.coordinator === b)
            let swapped = NestedScrollArbiter()
            let pb2 = ArbitrationParticipant(arbiter: swapped, coordinator: b)
            let pa2 = ArbitrationParticipant(arbiter: swapped, coordinator: a)
            pb2.register(frame: frame)
            pa2.register(frame: frame)
            #expect(swapped.inner(at: CGPoint(x: 5, y: 5))?.coordinator === a)
            withExtendedLifetime((pa, pb, pa2, pb2)) {}
        }
    }

    @Test func aSmallerAreaStillBeatsALaterLargerOne() {
        let arbiter = NestedScrollArbiter()
        let small = innerCoordinator(.vertical), large = innerCoordinator(.vertical)
        let ps = ArbitrationParticipant(arbiter: arbiter, coordinator: small)
        let pl = ArbitrationParticipant(arbiter: arbiter, coordinator: large)
        ps.register(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        pl.register(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        #expect(arbiter.inner(at: CGPoint(x: 5, y: 5))?.coordinator === small)
        withExtendedLifetime((ps, pl)) {}
    }

    @Test func updatingAFrameKeepsItsRegistrationOrder() {
        let arbiter = NestedScrollArbiter()
        let a = innerCoordinator(.vertical), b = innerCoordinator(.vertical)
        let pa = ArbitrationParticipant(arbiter: arbiter, coordinator: a)
        let pb = ArbitrationParticipant(arbiter: arbiter, coordinator: b)
        pa.register(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        pb.register(frame: CGRect(x: 200, y: 0, width: 100, height: 100))
        pa.update(frame: CGRect(x: 200, y: 0, width: 100, height: 100))
        #expect(arbiter.inner(at: CGPoint(x: 205, y: 5))?.coordinator === b)
        pb.unregister()
        pb.register(frame: CGRect(x: 200, y: 0, width: 100, height: 100))
        pa.update(frame: CGRect(x: 200, y: 0, width: 100, height: 100))
        #expect(arbiter.inner(at: CGPoint(x: 205, y: 5))?.coordinator === b)
        withExtendedLifetime((pa, pb)) {}
    }

    /// The claim drops the topmost of two equal overlapping inners, and the axis walk reads the same one.
    @Test func theControlClaimDropsTheTopmostEqualTwin() {
        let outer = outerCoordinator()
        let below = innerCoordinator(.vertical), top = innerCoordinator(.horizontal)
        let frame = CGRect(x: 0, y: 100, width: 300, height: 100)
        let belowParticipant = ArbitrationParticipant(arbiter: outer.nestedArbiter, coordinator: below)
        belowParticipant.register(frame: frame)
        let topParticipant = ArbitrationParticipant(arbiter: outer.nestedArbiter, coordinator: top)
        topParticipant.register(frame: frame)
        for _ in 0..<5 { #expect(outer.scrollsHorizontally(under: CGPoint(x: 50, y: 150))) }
        outer.controlClaimed(under: CGPoint(x: 50, y: 150))
        #expect(top.declinedForControl)
        #expect(!below.declinedForControl)
        outer.controlClaimEnded()
        withExtendedLifetime((belowParticipant, topParticipant)) {}
    }

    private static func anchors(in view: UIView) -> [ControlClaimAnchorView] {
        ((view as? ControlClaimAnchorView).map { [$0] } ?? []) + view.subviews.flatMap { anchors(in: $0) }
    }
}
#endif
