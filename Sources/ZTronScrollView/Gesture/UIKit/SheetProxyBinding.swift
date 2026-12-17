#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// D87's wiring between the placed proxy and the view that owns it (design docs/design/SHEET-parity.md §14.2 step 6). One binding
// per `ZTronScrollView` whose gate is live and that opted into `.inSheet`; `ZTronDragPathState` holds it. It owns the view's
// route A (`ControlClaimRoute`, the proxy's own, or shared with the control claim where both exist: one scene walk per hop), and
// when the placement builds a shell it connects the shell's callbacks to `PanCoordinator`'s proxy entries (value types only), and
// the state's writes to the shell's idle sync. Nothing here runs per frame on the default path: the state's `onBatchEnd` is set
// only while a proxy is placed, and the touch hooks run per touch, not per frame. Public UIKit only.

@MainActor
final class SheetProxyBinding {
    /// The mark source, read once for the view's life: the placement's pan asks for it and the adapter attaches the recognizer by it, so
    /// the two ends never disagree, even if a DEBUG forced fallback is toggled later (S3 step 7 fix round).
    let markSource = SheetMarkSource.current
    /// The route: the leaf's frame store, the one scene walk and the placement.
    let route: ControlClaimRoute
    private weak var coordinator: PanCoordinator?
    private weak var pathState: ZTronDragPathState?
    /// The sheet's top edge during one drag (the move watch's samples).
    private var watch = SheetMoveWatch()
    /// The touch's place in viewport space at the sequence's touch-down.
    private var touchStart = CGPoint.zero
    /// The proxy's pan began (`willBeginDragging`) in this sequence: its end is the pan's, not the touch's.
    private var panBegan = false
    /// Our own motion ran at the last batch: the proxy's offset is stale until it ends or a touch arrives.
    private var wasMoving = false
    /// A coalesced run-loop hop for inputs that change outside a batch (`ZTronScrollState.onInputsChanged`).
    private var inputsHopPending = false
    /// A sync was skipped because UIKit owned the offset (the proxy was tracking a touch that has not ended yet: a tap on a control
    /// whose action wrote our offset runs before UIKit clears `isTracking`): the proxy is stale until a later sync. The touch's end
    /// and the next touch-down repeat it.
    private var syncSkipped = false
    /// The refresher's side of the proxy (step 8): the clear `UIRefreshControl` and its bridge, while a shell is placed.
    private(set) var refreshHost: SheetRefreshHost?

    init(coordinator: PanCoordinator, pathState: ZTronDragPathState) {
        self.coordinator = coordinator
        self.pathState = pathState
        route = ControlClaimRoute(placesProxy: true, claims: false)
        // `placesProxy: true` builds the placement.
        route.placement!.markSource = markSource
        route.placement!.onChange = { [weak self] shell in self?.shellChanged(shell) }
        route.placement!.onOutcome = { [weak pathState] outcome in pathState?.setSheetAttribution(outcome) }
    }

    private var shell: SheetProxyShell? { route.placement?.shell }

    // MARK: The shell appears and goes

    private func shellChanged(_ shell: SheetProxyShell?) {
        guard let coordinator else { return }
        guard let shell else {
            // The sequence in flight ends like a cancelled touch, and nothing of ours syncs any more.
            coordinator.proxyCancel()
            coordinator.state.onBatchEnd = nil
            coordinator.state.onInputsChanged = nil
            coordinator.onProxySequenceEnd = nil
            coordinator.onControlClaim = nil
            dropRefreshHost()
            panBegan = false
            wasMoving = false
            syncSkipped = false
            return
        }
        shell.view.onTouchDown = { [weak self] point in self?.touchDown(at: point) }
        shell.view.onTouchEnd = { [weak self] in self?.touchEnded() }
        shell.view.onPanState = { [weak self] state in self?.panState(state) }
        shell.onBeginDragging = { [weak self] in self?.beginDragging() }
        shell.onDidScroll = { [weak self] offset in self?.didScroll(offset) }
        shell.onWillEndDragging = { [weak self] velocity, offset in self?.willEnd(velocity: velocity, offset: offset) }
        // UIKit stops owning the offset: the proxy follows ours again (an ignored sequence moved the proxy and nothing of ours).
        shell.onDidEndDragging = { [weak self] _ in self?.sync() }
        shell.onDidEndDecelerating = { [weak self] in self?.sync() }
        // The proxy's offset is written when a touch can arrive (before UIKit's pan reads it), not per tick of our own motion.
        let placed = shell.view.beforeFirstTouch
        shell.view.beforeFirstTouch = { [weak self] in
            placed?()
            self?.touchWillStart()
        }
        coordinator.state.onBatchEnd = { [weak self] in self?.batchEnded() }
        coordinator.state.onInputsChanged = { [weak self] in self?.scheduleInputsSync() }
        coordinator.onProxySequenceEnd = { [weak self] in self?.sync() }
        coordinator.onControlClaim = { [weak self] claimed in self?.shell?.view.isClaimedByControl = claimed }
        makeRefreshHost(for: shell)
        wasMoving = false
        sync()
    }

    // MARK: The refresher (§14.2 step 8)

    private func makeRefreshHost(for shell: SheetProxyShell) {
        refreshHost = SheetRefreshHost(shell: shell,
                                       beginOurRefresh: { [weak self] in self?.coordinator?.refresh?.begin(.top, runAction: true, decidedElsewhere: true) },
                                       onSettled: { [weak self] in self?.sync() })
    }

    private func dropRefreshHost() {
        refreshHost?.remove()
        refreshHost = nil
        coordinator?.refresh?.externallyTriggeredEdges = []
        coordinator?.refresh?.onRefreshingChanged = nil
    }

    /// The control exists while the view has a top refresher on a vertical view (`SheetRefreshBridge.needsRefreshControl`). The
    /// refresher's pull is then the control's: our engine tracks none there, and its refreshing state reaches the bridge. A diff
    /// only: nothing is written for an unchanged answer. Returns whether the control is installed.
    @discardableResult
    private func updateRefreshControl(scrollsVertically: Bool) -> Bool {
        guard let host = refreshHost else { return false }
        let refresh = coordinator?.refresh
        let needs = SheetRefreshBridge.needsRefreshControl(edges: refresh?.refresherEdges ?? [], scrollsVertically: scrollsVertically)
        guard needs != host.hasControl else { return needs }
        host.update(needsControl: needs)
        refresh?.externallyTriggeredEdges = needs ? [.top] : []
        refresh?.onRefreshingChanged = needs ? { [weak host] edge, isRefreshing in
            if edge == .top { host?.ourRefreshChanged(isRefreshing: isRefreshing) }
        } : nil
        // A refresh that began before the control existed (code in onAppear, a rebind) is the control's too.
        if needs, refresh?.states[.top]?.mode == .refreshing { host.ourRefreshChanged(isRefreshing: true) }
        return needs
    }

    // MARK: The mark (§14.2 step 7)

    /// The viewport's mark recognizer saw a touch go down: the proxy's gate remembers it (`SheetTouchGate.mark`). Per touch, never
    /// per frame; nothing to do without a placed proxy.
    func mark(touchDownAt time: TimeInterval, at point: CGPoint? = nil) {
        #if DEBUG
        ZTronRenderCounters.increment("uikit.sheet.mark")
        #endif
        shell?.view.mark(touchDownAt: time, at: point)
    }

    // MARK: Idle sync (§14.2 step 3, 6)

    /// The state's outermost batch ended. During our own motion (a deceleration or an animation without a finger) nothing is done
    /// per tick: the proxy's offset is written when a touch can arrive (`touchWillStart`) and, with the geometry, when the motion
    /// ends. Every other batch (a programmatic write, a resize, a finger drag whose `sync` is one phase read) syncs.
    private func batchEnded() {
        guard let state = coordinator?.state else { return }
        if (state.phase == .decelerating || state.phase == .animating) && !state.isTracking {
            wasMoving = true
            return
        }
        wasMoving = false
        sync()
    }

    /// Inputs no batch carries (scroll enabled, bounce, axes, directional lock, zoom range, SwiftUI's own enable) changed: one sync a
    /// run-loop hop later, out of the SwiftUI update that wrote them, coalesced. Only a diff reaches here.
    private func scheduleInputsSync() {
        guard !inputsHopPending else { return }
        inputsHopPending = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in
            MainActor.assumeIsolated {
                self?.inputsHopPending = false
                self?.sync()
            }
        }
    }

    /// A sequence's first touch is about to be read (the stamp, before the gate and before UIKit's pan can begin): the proxy takes
    /// our offset now if our motion left it behind.
    private func touchWillStart() {
        coordinator?.state.sheetKeepsOffset = false
        // A refresher that arrived after the last idle sync still gets its control before the pull can begin.
        if let coordinator { updateRefreshControl(scrollsVertically: coordinator.peekEnvironment().axes.contains(.vertical)) }
        guard wasMoving || syncSkipped else { return }
        wasMoving = false
        sync(atTouchDown: true)
    }

    /// The proxy follows our geometry and offset, from the batches that are not our own motion, when a touch arrives, when the motion
    /// ends and when an input changes. It never forces a clock on, and it writes nothing while UIKit owns the offset
    /// (`SheetProxySync.write`): a drag costs one phase read per batch. An unchanged input skips the geometry (`SheetProxyShell.sync`).
    func sync(atTouchDown: Bool = false) {
        guard let coordinator, let shell else { return }
        guard atTouchDown || !shell.phase.ownsOffset else {
            syncSkipped = true
            return
        }
        let env = coordinator.peekEnvironment()
        // Our refresher's hold is the control's inset while the control serves the top edge (§5 item 11): not mirrored twice.
        let holdsViaControl = updateRefreshControl(scrollsVertically: env.axes.contains(.vertical))
        let room = SheetHeaderRoom.make(environment: env, header: coordinator.state.peekGeometry().header,
                                        swallows: pathState?.latchedHeaderSwallows ?? true,
                                        hasRefresher: coordinator.refresh?.hasTopRefresher ?? false)
        var mirror = SheetMirrorInput(environment: env, refresherHoldTop: holdsViaControl ? coordinator.state.refreshHoldInset.top : 0,
                                      isZoomEnabled: coordinator.state.isZoomEnabled, room: room)
        // A view that yields to the sheet leaves every drag to it: the proxy's pan cannot begin.
        if coordinator.yieldsToSheet { mirror.isScrollEnabled = false }
        let write = shell.sync(mirror, ourOffset: env.presentationOffset, room: room, atTouchDown: atTouchDown)
        // The shell can still write nothing while UIKit owns the offset (a touch-down sync reads the phase without the touch: the
        // proxy may be decelerating): the proxy is stale until a later sync, so the flag clears only for a write that was applied or
        // for a phase that no longer owns the offset.
        var after = shell.phase
        if atTouchDown { after.isTracking = false }
        syncSkipped = write.isEmpty && after.ownsOffset
    }

    // MARK: The drag (UIKit's calls into `PanCoordinator`'s entries)

    /// The proxy's phase before the touch: the current one, not tracking. A catch is `SheetProxySync.catches` over it.
    private func phases(_ shell: SheetProxyShell) -> (before: SheetProxyPhase, now: SheetProxyPhase) {
        var before = shell.phase
        before.isTracking = false
        var now = before
        now.isTracking = true
        return (before, now)
    }

    /// A sequence's first touch landed in the proxy. While our own motion runs it is a catch, and the sequence begins here
    /// (the pan has not decided anything yet): our motion stops where it is, as UIKit stops its own deceleration at touch-down.
    private func touchDown(at point: CGPoint) {
        panBegan = false
        touchStart = point
        guard let coordinator, let shell else { return }
        let (before, now) = phases(shell)
        guard SheetProxySync.catches(from: before, to: now,
                                     isOurMotionRunning: coordinator.peekEnvironment().isMovingWithoutFinger) else { return }
        coordinator.proxyBegin(previous: before, current: now, location: point, direction: .zero, touchCount: 1)
    }

    /// The last finger lifted before the pan began (a tap, or a drag under the 10 pt): a caught motion settles. A sequence whose pan
    /// began ends through the pan's `willEndDragging`.
    private func touchEnded() {
        // The cancel's own end sync can be skipped while UIKit still tracks, so the skip flag is read after it. A write made
        // while this touch was tracking (a control's action) reaches the proxy once UIKit lets go of the offset.
        if !panBegan { coordinator?.proxyCancel() }
        if syncSkipped { scheduleInputsSync() }
    }

    /// `willBeginDragging`: the pan decided. A catch at touch-down already began the sequence; otherwise it begins here, with the
    /// pan's translation as its heading.
    private func beginDragging() {
        panBegan = true
        guard let coordinator, let shell else { return }
        watch.begin(top: sheetTop())
        coordinator.state.sheetKeepsOffset = true   // a resize the drag causes keeps our offset, as a UIScrollView's does
        guard !coordinator.isSequenceActive else { return }
        let pan = shell.view.panGestureRecognizer
        let translation = pan.translation(in: shell.view)
        let (before, _) = phases(shell)
        coordinator.proxyBegin(previous: before, current: shell.phase, location: touchStart,
                               direction: CGSize(width: translation.x, height: translation.y), touchCount: pan.numberOfTouches)
    }

    private func didScroll(_ offset: CGPoint) {
        watch.note(top: sheetTop())
        coordinator?.proxyDidScroll(offset: offset, room: shell?.room)
    }

    /// `willEndDragging`: one more sample of the sheet's edge, then the release (R2) with the pan's own velocity as the spring-back
    /// seed and the sheet's move as the "no fling" rule.
    private func willEnd(velocity: CGPoint, offset: CGPoint) {
        guard let coordinator, let shell else { return }
        watch.note(top: sheetTop())
        if !watch.moved { coordinator.state.sheetKeepsOffset = false }
        let pan = shell.view.panGestureRecognizer.velocity(in: shell.view)
        panBegan = false
        coordinator.proxyWillEnd(uikitVelocity: velocity, panVelocity: CGVector(dx: pan.x, dy: pan.y), offset: offset,
                                 sheetMoved: watch.moved, room: shell.room)
    }

    /// The pan's states, from its target action: the sheet's edge while it moves, and a cancelled pan ends the sequence.
    private func panState(_ state: UIGestureRecognizer.State) {
        switch state {
        case .changed:
            watch.note(top: sheetTop())
        case .cancelled:
            panBegan = false
            coordinator?.proxyCancel()
        default:
            break
        }
    }

    /// The sheet's presented view's top edge in window space (the move watch's sample, S1's probe).
    private func sheetTop() -> CGFloat {
        ((shell?.sheetNode as? UIViewController)?.viewIfLoaded).map { $0.convert(CGPoint.zero, to: nil).y } ?? 0
    }
}

extension ZTronDragPathState {
    /// The view's binding, made at its first use (only views whose gate is live and that opted into `.inSheet` make one).
    @MainActor
    func sheetBinding(for coordinator: PanCoordinator) -> SheetProxyBinding {
        if let binding = sheetProxy as? SheetProxyBinding { return binding }
        let binding = SheetProxyBinding(coordinator: coordinator, pathState: self)
        sheetProxy = binding
        return binding
    }

    /// The idle sync after an input the state's batches do not carry (the yield flipping).
    @MainActor
    func syncSheetProxy() { (sheetProxy as? SheetProxyBinding)?.sync() }
}

// MARK: - The leaf where the geometry reporter's fallback is needed

/// Route A's leaf on a runtime without `onGeometryChange` (`ZTronCapability.geometryChange`: iOS 15, or `-ZTronForceAllFallbacks`):
/// the viewport's `.global` frame through a preference. Pure SwiftUI, so the content holds no UIKit view. The preference follows
/// layout, not a pure transform of an ancestor: the placement refreshes the proxy's frame from the stored report at each touch-down
/// (`SheetProxyPlacement.refreshFrame`), and the sheet moves the whole content, so a stale report is one the layout already corrected.
struct SheetProxyFrameLeaf: View {
    let owner: any ControlClaimOwner
    /// Owned by the binding; the leaf never observes it.
    let route: ControlClaimRoute
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        Color.clear
            .background(GeometryReader { proxy in
                Color.clear.preference(key: SheetProxyFrameKey.self, value: proxy.frame(in: .global))
            })
            .onPreferenceChange(SheetProxyFrameKey.self) { frame in
                MainActor.assumeIsolated { route.note(frame) }
            }
            .onAppear { route.appear(owner: owner, identity: undoManager) }
            .onDisappear { route.disappear() }
            .onChangeCompat(of: ViewWindowIdentity(undoManager)) { route.noteIdentity($0.manager) }
    }
}

struct SheetProxyFrameKey: PreferenceKey {
    static var defaultValue: CGRect { .zero }
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}
#endif
