#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// D87's refresher on the sheet proxy (design docs/design/SHEET-parity.md §5 item 11, build plan §14.2 step 8). In a sheet the pull at
// the top belongs to a clear `UIRefreshControl` on the proxy: it decides whether the sheet or the content takes a drag down at the
// top (SHEET-s4), and its pull and inset stay UIKit's. `SheetRefreshBridge` (pure, 100 % in `SheetRefreshBridgeTests`) decides what
// each side's change means; this file reads UIKit into it and applies what it returns:
// - the control is installed while `SheetRefreshBridge.needsRefreshControl` (a top refresher on a vertical view), removed after;
// - on a pull the order is `valueChanged` -> (one hop) `RefreshCoordinator.begin(.top, runAction: true, decidedElsewhere: true)` ->
//   the lift: `begin` waits while a finger is down (`RefreshCoordinator.deferredBegin`) and fires at the lift, so the action starts
//   where the pipeline springs the content to the hold; a begin dropped before the lift ends the control (`onRefreshingChanged`);
// - our refresh state's changes (`RefreshCoordinator.onRefreshingChanged`) reach `ourRefreshChanged`: the end of our action ends the
//   control, a refresh begun from code begins it;
// - the control's inset is never written to ours or to the proxy (§5 item 6). `mirroredHold` reads it in tests only: the proxy's
//   sync subtracts our engine's hold (`RefreshEngine.holdSize`) on the assumption that it equals the control's inset (~60 pt), so a
//   custom `holdOffset` / `indicatorHeight` moves the proxy's top bound by the difference (open row, §14.3d).
// Every UIKit action runs one main-queue hop out of whatever called it (§14.1). Public UIKit only. No per-frame work: control events.

@MainActor
final class SheetRefreshHost: NSObject {
    /// How long the control's begin / end inset animation is taken to run (`SheetProxyShell.isAnimatingRefreshInset`): UIKit gives
    /// no completion for it. The proxy's idle sync waits that long before it writes again.
    static let insetAnimationTime: TimeInterval = 0.5

    private(set) var bridge = SheetRefreshBridge()
    private weak var shell: SheetProxyShell?
    private(set) weak var control: UIRefreshControl?
    /// `RefreshCoordinator.begin(.top, runAction: true)`.
    private let beginOurRefresh: () -> Void
    /// The settle of the control's inset animation: the owner syncs the proxy again.
    private let onSettled: () -> Void
    /// The one-shot timer (tests replace it to drive time by hand).
    /// A run-loop timer in the common modes (a finger still down on another scroll view does not hold it back).
    var schedule: (_ delay: TimeInterval, _ fire: @escaping @MainActor () -> Void) -> Void = { delay, fire in
        let timer = Timer(timeInterval: delay, repeats: false) { _ in MainActor.assumeIsolated { fire() } }
        RunLoop.main.add(timer, forMode: .common)
    }
    /// Actions run one run-loop hop out of the caller (tests replace it to run them at once).
    var hop: (_ body: @escaping @MainActor () -> Void) -> Void = { body in
        RunLoop.main.perform(inModes: [.common]) { MainActor.assumeIsolated(body) }
    }
    private var generation = 0
    private var valueChangedAction: UIAction?

    /// The host of one placed proxy `shell`. The shell outlives it (the binding drops the host first).
    init(shell: SheetProxyShell, beginOurRefresh: @escaping () -> Void, onSettled: @escaping () -> Void) {
        self.shell = shell
        self.beginOurRefresh = beginOurRefresh
        self.onSettled = onSettled
    }

    var hasControl: Bool { control != nil }

    /// The control's inset on the proxy, as our refresher's hold would mirror it (`SheetRefreshBridge.mirroredHold`): the proxy's
    /// adjusted top inset minus the top inset the idle sync wrote. Read only. (Measured: under `.never` the control adds its 60 pt to
    /// `contentInset.top` too, so the proxy's own value cannot stand for "what we wrote".)
    var mirroredHold: CGFloat {
        guard let proxy = shell?.view else { return 0 }
        return SheetRefreshBridge.mirroredHold(adjustedTop: proxy.adjustedContentInset.top,
                                               contentInsetTop: shell?.wantedTopInset ?? proxy.contentInset.top)
    }

    /// The control exactly while the view has a refresher on an edge the control serves. Idempotent; called from the idle sync and at
    /// a touch-down, never from a body.
    func update(needsControl: Bool) {
        if needsControl {
            guard control == nil, let shell else { return }
            let rc = UIRefreshControl()
            rc.tintColor = .clear      // our refresher draws the indicator; UIKit's control only detects the pull and holds the inset
            // A `UIAction`, not a target: UIKit routes a target through `UIApplication`, and the same code must work in a unit test.
            let action = UIAction { [weak self] action in
                if let rc = action.sender as? UIRefreshControl { self?.valueChanged(rc) }
            }
            rc.addAction(action, for: .valueChanged)
            valueChangedAction = action
            shell.view.refreshControl = rc
            control = rc
            #if DEBUG
            ZTronRenderCounters.increment("uikit.sheet.refresh.made")
            #endif
        } else {
            remove()
        }
    }

    /// The control off the proxy, refreshing or not (the view lost its refresher, or the proxy is dropped).
    func remove() {
        generation += 1
        guard let rc = control else { return }
        if let valueChangedAction { rc.removeAction(valueChangedAction, for: .valueChanged) }
        valueChangedAction = nil
        if rc.isRefreshing { rc.endRefreshing() }
        shell?.view.refreshControl = nil
        shell?.isAnimatingRefreshInset = false
        control = nil
        bridge = SheetRefreshBridge()
    }

    /// UIKit's trigger: the control is refreshing. Our refresher begins (deferred while the finger is down) and the control stays
    /// refreshing until our action ends.
    private func valueChanged(_ rc: UIRefreshControl) {
        #if DEBUG
        ZTronRenderCounters.increment("uikit.sheet.refresh.value")
        #endif
        apply(bridge.controlValueChanged(isRefreshing: rc.isRefreshing))
    }

    /// Our refresher's refreshing state changed (`RefreshCoordinator.onRefreshingChanged`, top edge).
    func ourRefreshChanged(isRefreshing: Bool) {
        apply(bridge.ourRefreshChanged(isRefreshing: isRefreshing))
    }

    private func apply(_ actions: [SheetRefreshBridge.Action]) {
        for action in actions {
            switch action {
            case .beginOurRefresh:
                // The valueChanged is UIKit's own call, but `begin` reaches the engines: one hop, like every action.
                hop { [weak self] in
                    #if DEBUG
                    ZTronRenderCounters.increment("uikit.sheet.refresh.begin")
                    #endif
                    self?.beginOurRefresh()
                }
            case .beginControlRefreshing:
                hop { [weak self] in self?.controlBegins() }
            case .endControlRefreshing:
                hop { [weak self] in self?.controlEnds() }
            }
        }
    }

    /// Our refresher began from code: the control holds the inset too, and the proxy goes to where it is shown.
    private func controlBegins() {
        guard let rc = control, let proxy = shell?.view, !rc.isRefreshing else { return }
        animatesInset()
        rc.beginRefreshing()
        // `beginRefreshing` opens the inset and does not scroll: the proxy goes to where the inset shows. Not animated: the proxy draws
        // nothing, and the content's own reveal is our clock's.
        let rest = -proxy.adjustedContentInset.top
        if proxy.contentOffset.y > rest { proxy.setContentOffset(CGPoint(x: proxy.contentOffset.x, y: rest), animated: false) }
    }

    /// Our action ended: the control lets go of its inset.
    private func controlEnds() {
        guard let rc = control else { return }
        #if DEBUG
        ZTronRenderCounters.increment("uikit.sheet.refresh.end")
        #endif
        animatesInset()
        rc.endRefreshing()
    }

    /// The control animates the proxy's inset and offset for `insetAnimationTime`: the shell does not write meanwhile, and syncs
    /// after.
    private func animatesInset() {
        shell?.isAnimatingRefreshInset = true
        generation += 1
        let mine = generation
        schedule(Self.insetAnimationTime) { [weak self] in
            guard let self, self.generation == mine else { return }
            self.shell?.isAnimatingRefreshInset = false
            self.onSettled()
        }
    }
}
#endif
