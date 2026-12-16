#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

// S3 step 8 (design docs/design/SHEET-parity.md §14.2): the refresh bridge's UIKit side. A real `UIRefreshControl` on a real proxy:
// the control exists exactly while a top refresher needs it, UIKit's trigger starts our refresher, our refresher's changes drive the
// control, and the control's inset is only read. The bridge's decisions are `SheetRefreshBridgeTests`'; the binding's wiring (the
// coordinator's flags, the sync) is `SheetProxyBindingTests`'.

/// `pump` returns at once when the run loop has no source (a dispatch timer is none): this one keeps turning until `seconds` passed.
@MainActor func pumpFor(_ seconds: TimeInterval) {
    let end = Date().addingTimeInterval(seconds)
    while Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
}

@MainActor
@Suite(.serialized)
struct SheetRefreshHostTests {
    /// A proxy in a window, a host whose hops and timers the test runs by hand.
    @MainActor final class Rig {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        let shell = SheetProxyShell()
        var host: SheetRefreshHost!
        var began = 0
        var settled = 0
        var timers: [(delay: TimeInterval, fire: @MainActor () -> Void)] = []

        init() {
            shell.view.frame = CGRect(x: 0, y: 100, width: 320, height: 400)
            shell.view.contentSize = CGSize(width: 320, height: 1200)
            window.addSubview(shell.view)
            window.makeKeyAndVisible()                      // a control that is not on screen does not report `isRefreshing`
            ScrollViewWindows.keepIfScrolling(window)      // DBG-s9: UIKit's invalidation count is keyed by address
            host = SheetRefreshHost(shell: shell, beginOurRefresh: { [unowned self] in began += 1 },
                                    onSettled: { [unowned self] in settled += 1 })
            host.hop = { $0() }
            host.schedule = { [unowned self] delay, fire in timers.append((delay, fire)) }
        }

        func install() { host.update(needsControl: true); window.layoutIfNeeded() }
        var control: UIRefreshControl { host.control! }
        func fireTimers() { let t = timers; timers.removeAll(); t.forEach { $0.fire() } }
    }

    @Test func theControlExistsExactlyWhileARefresherNeedsIt() {
        let r = Rig()
        #expect(!r.host.hasControl && r.shell.view.refreshControl == nil)
        r.install()
        let rc = r.control
        #expect(r.host.hasControl && r.shell.view.refreshControl === rc && rc.tintColor == .clear)
        r.install()
        #expect(r.control === rc, "idempotent: one control")
        #expect(ZTronRenderCounters.value("uikit.sheet.refresh.made") >= 1)
        r.host.update(needsControl: false)
        #expect(!r.host.hasControl && r.shell.view.refreshControl == nil )
        r.host.update(needsControl: false)          // nothing to remove
        #expect(!r.host.hasControl)
    }

    @Test func uiKitsTriggerStartsOurRefresherOnceAndTheControlStaysRefreshing() {
        let r = Rig()
        r.install()
        r.control.sendActions(for: .valueChanged)                    // the control is not refreshing: not a trigger
        #expect(r.began == 0)
        r.control.beginRefreshing()
        r.control.sendActions(for: .valueChanged)
        #expect(r.began == 1 && r.control.isRefreshing)
        r.control.sendActions(for: .valueChanged)                    // the same refresh: no second begin
        #expect(r.began == 1)
        // Our refresher started by that begin reports its state; the control already holds the refresh, so nothing begins twice.
        r.host.ourRefreshChanged(isRefreshing: true)
        #expect(r.control.isRefreshing && r.timers.isEmpty)
        // Our action ends: the control lets go, and the proxy is left alone while the inset animates.
        r.host.ourRefreshChanged(isRefreshing: false)
        #expect(!r.control.isRefreshing && r.shell.isAnimatingRefreshInset && r.timers.count == 1)
        #expect(r.timers[0].delay == SheetRefreshHost.insetAnimationTime)
        r.fireTimers()
        #expect(!r.shell.isAnimatingRefreshInset && r.settled == 1)
    }

    @Test func aRefreshBegunFromCodeBeginsTheControlAndRevealsIt() {
        let r = Rig()
        r.install()
        r.shell.view.contentOffset = CGPoint(x: 0, y: 30)
        r.host.ourRefreshChanged(isRefreshing: true)
        #expect(r.control.isRefreshing && r.began == 0, "ours began: nobody asks our refresher to begin again")
        #expect(r.shell.isAnimatingRefreshInset && r.timers.count == 1)
        r.fireTimers()
        pumpFor(0.6)
        #expect(r.settled == 1)
        #expect(r.shell.view.contentOffset.y <= -r.shell.view.adjustedContentInset.top + 0.5,
                "the proxy goes to where the control's inset shows (offset \(r.shell.view.contentOffset.y), inset \(r.shell.view.adjustedContentInset.top))")
        // The control is refreshing already: a second begin changes nothing.
        let n = r.timers.count
        r.host.ourRefreshChanged(isRefreshing: true)
        #expect(r.control.isRefreshing && r.timers.count == n)
        // No control at all: the bridge says begin, the host has nothing to begin.
        let q = Rig()
        q.host.ourRefreshChanged(isRefreshing: true)
        q.host.ourRefreshChanged(isRefreshing: false)
        #expect(q.timers.isEmpty && !q.host.hasControl)
    }

    @Test func aPulledDeeperProxyIsNotMovedBackByTheBeginAndALaterCallIsStale() {
        let r = Rig()
        r.install()
        r.shell.view.contentOffset = CGPoint(x: 0, y: -90)
        r.host.ourRefreshChanged(isRefreshing: true)
        #expect(r.control.isRefreshing)
        r.fireTimers()
        // A second animation supersedes the first one's timer.
        r.host.ourRefreshChanged(isRefreshing: false)
        let first = r.timers
        r.timers.removeAll()
        r.host.ourRefreshChanged(isRefreshing: true)
        r.host.ourRefreshChanged(isRefreshing: false)
        first.forEach { $0.fire() }
        #expect(r.shell.isAnimatingRefreshInset && r.settled == 1, "a stale timer neither clears the flag nor syncs")
        r.fireTimers()
        #expect(!r.shell.isAnimatingRefreshInset)
    }

    @Test func removingTheControlWhileItRefreshesEndsItAndForgetsEverything() {
        let r = Rig()
        r.install()
        r.control.beginRefreshing()
        r.control.sendActions(for: .valueChanged)
        let rc = r.control
        #expect(rc.isRefreshing)
        r.host.ourRefreshChanged(isRefreshing: false)                // an end in flight: the control ended, a timer is pending
        #expect(!rc.isRefreshing && !r.timers.isEmpty)
        r.host.remove()
        #expect(r.shell.view.refreshControl == nil && !r.shell.isAnimatingRefreshInset)
        r.fireTimers()                                               // the pending settle belongs to a control that is gone
        #expect(r.settled == 0)
        r.install()                                                  // a fresh control starts a fresh bridge
        r.control.beginRefreshing()
        r.control.sendActions(for: .valueChanged)
        #expect(r.began == 2)
    }

    @Test func theControlsInsetIsReadAgainstWhatTheIdleSyncWroteAndNeverWritten() {
        let r = Rig()
        #expect(r.host.mirroredHold == 0, "no shell, no control")
        r.install()
        // No idle sync yet: the proxy's own inset stands for what was written.
        #expect(r.host.mirroredHold == 0)
        var input = SheetMirrorInput()
        input.viewport = CGSize(width: 320, height: 400)
        input.boundsY = AxisBounds(min: -52, max: 500)
        input.scrollsHorizontally = false
        r.shell.sync(input, ourOffset: CGPoint(x: 0, y: -52), room: nil)
        #expect(r.shell.view.contentInset.top == 52 && r.host.mirroredHold == 0)
        r.control.beginRefreshing()
        r.window.layoutIfNeeded()
        // UIKit's control added its inset on top of ours (to `contentInset` itself under `.never`): that is the hold, read and not written.
        let held = r.shell.view.adjustedContentInset.top
        #expect(held > 52 && r.host.mirroredHold == held - 52)
        #expect(r.host.mirroredHold == SheetRefreshBridge.mirroredHold(adjustedTop: held, contentInsetTop: 52))
    }

    @Test func aControlStillRefreshingIsEndedWhenItIsRemoved() {
        let r = Rig()
        r.install()
        let rc = r.control
        rc.beginRefreshing()
        #expect(rc.isRefreshing)
        r.host.remove()
        #expect(!rc.isRefreshing && !r.host.hasControl)
        // A host whose shell is gone installs nothing.
        var lost: SheetProxyShell? = SheetProxyShell()
        let orphan = SheetRefreshHost(shell: lost!, beginOurRefresh: {}, onSettled: {})
        lost = nil
        orphan.update(needsControl: true)
        #expect(!orphan.hasControl && orphan.mirroredHold == 0)
        orphan.ourRefreshChanged(isRefreshing: true)
    }

    /// R1 on 27.0: the pan's end closed the push gate, which restored the "wanted" inset over the control's own, and UIKit then subtracted
    /// the control's inset again at `endRefreshing` (contentInset.top -60, the app never idle). Only an inset the gate wrote is restored.
    @Test func thePansEndLeavesTheControlsInsetAlone() {
        let r = Rig()
        r.install()
        var input = SheetMirrorInput()
        input.viewport = CGSize(width: 320, height: 400)
        input.boundsY = AxisBounds(min: -52, max: 500)
        input.scrollsHorizontally = false
        r.shell.sync(input, ourOffset: CGPoint(x: 0, y: -52), room: nil)
        r.control.beginRefreshing()
        let held = r.shell.view.contentInset.top
        #expect(held > 52)
        r.shell.closePushGate()                                      // the pan ended after the trigger
        #expect(r.shell.view.contentInset.top == held, "the control's inset stays")
        r.control.endRefreshing()
        #expect(r.shell.view.contentInset.top == 52, "UIKit gives back what it took, no more")
    }

    /// The defaults a lane runs: the hop is one run-loop turn, the timer is real time.
    @Test func theDefaultHopAndTimerRunTheActionsLater() {
        let r = Rig()
        var began = 0, settled = 0
        let host = SheetRefreshHost(shell: r.shell, beginOurRefresh: { began += 1 }, onSettled: { settled += 1 })
        host.update(needsControl: true)
        r.window.layoutIfNeeded()
        host.control!.beginRefreshing()
        host.control!.sendActions(for: .valueChanged)
        #expect(began == 0, "one hop out of UIKit's call")
        pump(0.05)
        #expect(began == 1)
        host.ourRefreshChanged(isRefreshing: false)
        pump(0.05)
        #expect(!host.control!.isRefreshing && r.shell.isAnimatingRefreshInset)
        pumpFor(SheetRefreshHost.insetAnimationTime + 0.2)
        #expect(!r.shell.isAnimatingRefreshInset, "flag")
        #expect(settled == 1, "settled \(settled)")
        host.remove()
    }
}
#endif
