import CoreGraphics
import Foundation
import ZTronScrollPhysics

// Pure core of the sheet drag source (D87, D89; design docs/design/SHEET-parity.md §5 items 2 and 4-9). No UIKit and no
// `#if`: it compiles everywhere and the `Sheet…Tests` suites cover it 100 %. The shell (S3) owns the proxy `UIScrollView`,
// reads its state into these inputs and applies what they return. The rules pinned here are the two-writer contract of
// §9 ("Two sources of offset"): UIKit writes the offset while the proxy moves by itself or under the finger, we write it
// otherwise, and nothing else writes it.

// MARK: - Path selection (§4)

/// Which drag code a `ZTronScrollView` runs.
enum SheetDragPath: Equatable, Sendable {
    /// `ztronScrollYieldsToSheet(true)`: inert to drags, as today (SHEET-s2; D60 §3 rule 1, first match wins).
    case yielding
    /// The proxy `UIScrollView` is the drag source.
    case proxy(SheetProxyRoute)
    /// Today's code: no proxy and no UIKit view.
    case today
}

/// Where the proxy goes (§5 item 3).
enum SheetProxyRoute: Equatable, Sendable {
    /// S1's hit route, every OS: the proxy sits in the UIKit view where the sheet's root hit-tests the viewport.
    case hit
    /// SHEET-s4's representable route: the anchor's own view chain. 18+ only, the fallback if the hit route's
    /// attribution fails (it makes 17.x pager sheets large-only, §5 item 10).
    case representable

    static let representableMinimumOS = 18
}

/// The one switch of D87's shell (design §14.1): off until step 11's contract rows pass, so every commit before the flip
/// leaves the shipped behaviour as it is. A DEBUG launch argument turns it on for lanes. Internal; tests flip it in a
/// serialized suite and restore it.
enum SheetProxyGate {
    /// `-ZTronSheetProxy on`.
    static func launchValue(arguments: [String]) -> Bool {
        guard let i = arguments.firstIndex(of: "-ZTronSheetProxy"), i + 1 < arguments.count else { return false }
        return arguments[i + 1] == "on"
    }

    /// The gate as the code reads it. A test opens it for one task only (`testOverride`), so a suite running in parallel never reads
    /// it open; the launch argument is the only other way, and DEBUG only.
    static var isLive: Bool {
        #if DEBUG
        return testOverride ?? launchIsLive
        #else
        return false
        #endif
    }

    #if DEBUG
    /// Tests: `SheetProxyGate.$testOverride.withValue(true) { … }` (the `.sheetGate` trait does it for a suite).
    @TaskLocal static var testOverride: Bool?
    private static let launchIsLive = launchValue(arguments: ProcessInfo.processInfo.arguments)
    #endif

    /// `-ZTronSheetProxyRoute representable`: the lanes' comparison with the 18+ fallback route (design §5 item 3). The adapter passes
    /// it as `SheetPathInput.prefersRepresentableRoute`. The fallback's placement is not built (step 10), so a view that asks for it
    /// keeps today's path.
    static func prefersRepresentableRoute(arguments: [String]) -> Bool {
        guard let i = arguments.firstIndex(of: "-ZTronSheetProxyRoute"), i + 1 < arguments.count else { return false }
        return arguments[i + 1] == "representable"
    }

    nonisolated(unsafe) static var prefersRepresentable: Bool = {
        #if DEBUG
        return prefersRepresentableRoute(arguments: ProcessInfo.processInfo.arguments)
        #else
        return false
        #endif
    }()
}

struct SheetPathInput: Equatable, Sendable {
    /// `SheetProxyGate.isLive`, passed in by the adapter. While false a sheet keeps today's path (the yield still wins).
    /// Defaults to false so a constructor that forgets to fill it cannot bypass the switch; the core's own tests set it.
    var gateOpen = false
    /// `ztronScrollYieldsToSheet(true)`, live.
    var yieldsToSheet = false
    /// The view's latched `ztronScrollUIKitPan(_:)` set.
    var scenarios = ZTronUIKitPan.standard
    /// The attribution of the route `select` picks (the scene walk for `.hit`, the view chain for `.representable`).
    var attribution = SheetAttribution.Outcome.unresolved
    var sceneSource = SheetSceneSource.connectedScenes
    /// `ProcessInfo.operatingSystemVersion.majorVersion`.
    var osMajor = 18
    /// The library's fallback switch (S2 / S4 found the hit attribution failing on this runtime). Ignored before 18.
    var prefersRepresentableRoute = false
}

enum SheetPathSelector {
    /// The route the view's attribution is computed for.
    static func route(_ i: SheetPathInput) -> SheetProxyRoute {
        i.prefersRepresentableRoute && i.osMajor >= SheetProxyRoute.representableMinimumOS ? .representable : .hit
    }

    /// First match wins: the yield, then the gate and the opt-out, then the sheet; everything else keeps today's path. The hit route
    /// needs a window source; the representable route finds its window through its own view.
    static func select(_ i: SheetPathInput) -> SheetDragPath {
        if i.yieldsToSheet { return .yielding }
        guard i.gateOpen, i.scenarios.contains(.inSheet) else { return .today }
        let route = route(i)
        if route == .hit && i.sceneSource == .unavailable { return .today }
        return i.attribution == .sheet ? .proxy(route) : .today
    }
}

// MARK: - Geometry mirroring (§5 item 2)

/// The proxy's insets: `UIEdgeInsets`' fields, without UIKit.
struct SheetProxyInsets: Equatable, Sendable {
    var top: CGFloat = 0
    var left: CGFloat = 0
    var bottom: CGFloat = 0
    var right: CGFloat = 0
}

/// Everything the shell writes to the proxy apart from its offset. `contentInsetAdjustmentBehavior = .never`,
/// `scrollsToTop = false`, no indicators, clear, hidden from accessibility and `canCancelContentTouches = true` are
/// constants of the shell.
struct SheetProxyGeometry: Equatable, Sendable {
    /// The proxy's bounds size: the viewport.
    var size: CGSize = .zero
    var contentSize: CGSize = .zero
    var contentInset = SheetProxyInsets()
    /// `bounces`: any axis bounces.
    var bounces = true
    /// `bouncesHorizontally` / `bouncesVertically` (iOS 17.4+).
    var bouncesHorizontally = true
    var bouncesVertically = true
    var alwaysBounceHorizontal = false
    var alwaysBounceVertical = false
    var isScrollEnabled = true
    var isDirectionalLockEnabled = false
    /// The pan's `maximumNumberOfTouches`: 1 while zoom is enabled (our pinch owns two-finger pans), else UIKit's
    /// default (nil).
    var maximumTouches: Int?
}

/// Our side of the mirror: `PanCoordinator.peekEnvironment()`'s numbers.
struct SheetMirrorInput: Equatable, Sendable {
    var viewport: CGSize = .zero
    /// The scroll extent at the presentation zoom, insets included (`PanEnvironment.boundsX/Y`): the frame our own pan
    /// scrolls, not the content's size × zoom (S1's Z3).
    var boundsX = AxisBounds(min: 0, max: 0)
    var boundsY = AxisBounds(min: 0, max: 0)
    /// The effective axes (`PanEnvironment.axes`).
    var scrollsHorizontally = true
    var scrollsVertically = true
    /// `PanEnvironment.bouncesX/Y`, resolved.
    var bouncesX = true
    var bouncesY = true
    /// Our refresher's hold, inside `boundsY.min`. The proxy's refresh control owns that inset (§5 item 11), so it is
    /// left out of the inset we write.
    var refresherHoldTop: CGFloat = 0
    var isScrollEnabled = true
    var isDirectionalLockEnabled = false
    var isZoomEnabled = false
    /// D94: a scaling header swallows the sheet's drag (`SheetHeaderRoom.applies`). The top inset grows by
    /// `SheetHeaderRoom.length`, so the sheet never finds the proxy at its top edge.
    var headerRoom = false
}

extension SheetMirrorInput {
    /// `PanCoordinator.peekEnvironment()` as the mirror's input (§14.2 step 3). The bounds are the environment's, at the
    /// presentation zoom: never the content's size times the zoom (S1's Z3), so a zoomed view gets a bounds-based content
    /// size and, with zoom on, one touch. `refresherHoldTop`: our refresher's hold, inside `boundsY.min`. `room`: the header's
    /// room (`SheetHeaderRoom.make`), whose presence is the mirror's `headerRoom`.
    init(environment e: PanEnvironment, refresherHoldTop: CGFloat = 0, isZoomEnabled: Bool, room: SheetHeaderRoom?) {
        self.init()
        viewport = e.viewport
        boundsX = e.boundsX
        boundsY = e.boundsY
        scrollsHorizontally = e.axes.contains(.horizontal)
        scrollsVertically = e.axes.contains(.vertical)
        bouncesX = e.bouncesX
        bouncesY = e.bouncesY
        self.refresherHoldTop = refresherHoldTop
        isScrollEnabled = e.isScrollEnabled
        isDirectionalLockEnabled = e.isDirectionalLockEnabled
        self.isZoomEnabled = isZoomEnabled
        headerRoom = room != nil
    }
}

enum SheetProxyMirror {
    /// The proxy geometry whose UIKit bounds equal ours (`SheetProxyMirror.bounds(of:)` returns the input's bounds,
    /// minus the refresher's hold, with the header's room above them). Per axis: the start inset is `-min`, the content
    /// length `max(0, max + viewport)`, and the end inset takes the rest (negative only when the insets exceed the
    /// viewport). An axis the view does not scroll gets the viewport's length and no inset, so UIKit cannot move it.
    static func geometry(_ i: SheetMirrorInput) -> SheetProxyGeometry {
        let x = axis(i.boundsX, viewport: i.viewport.width, enabled: i.scrollsHorizontally, hold: 0)
        var y = axis(i.boundsY, viewport: i.viewport.height, enabled: i.scrollsVertically, hold: i.refresherHoldTop)
        if i.headerRoom && i.scrollsVertically { y.start += SheetHeaderRoom.length }
        let bx = i.scrollsHorizontally && i.bouncesX
        let by = i.scrollsVertically && i.bouncesY
        var g = SheetProxyGeometry()
        g.size = i.viewport
        g.contentSize = CGSize(width: x.length, height: y.length)
        g.contentInset = SheetProxyInsets(top: y.start, left: x.start, bottom: y.end, right: x.end)
        g.bounces = bx || by
        g.bouncesHorizontally = bx
        g.bouncesVertically = by
        g.alwaysBounceHorizontal = bx
        g.alwaysBounceVertical = by
        g.isScrollEnabled = i.isScrollEnabled
        g.isDirectionalLockEnabled = i.isDirectionalLockEnabled
        g.maximumTouches = i.isZoomEnabled ? 1 : nil
        return g
    }

    private static func axis(_ b: AxisBounds, viewport: CGFloat, enabled: Bool,
                             hold: CGFloat) -> (start: CGFloat, length: CGFloat, end: CGFloat) {
        guard enabled else { return (0, viewport, 0) }
        let reach = b.max + viewport
        let length = Swift.max(0, reach)
        return (-b.min - hold, length, reach - length)
    }

    /// UIKit's bounds for a geometry: `-inset.start` to `max(-inset.start, contentLength + inset.end - viewport)`, with
    /// `extraTop` added to the top inset (the refresh control's, in `adjustedContentInset`).
    static func bounds(of g: SheetProxyGeometry, extraTop: CGFloat = 0) -> (x: AxisBounds, y: AxisBounds) {
        let x = AxisBounds(contentLength: g.contentSize.width, viewportLength: g.size.width,
                           insets: AxisInsets(start: g.contentInset.left, end: g.contentInset.right))
        let y = AxisBounds(contentLength: g.contentSize.height, viewportLength: g.size.height,
                           insets: AxisInsets(start: g.contentInset.top + extraTop, end: g.contentInset.bottom))
        return (x, y)
    }

    /// True when the geometry needs the per-axis bounce flags (17.4+): one axis scrolls without bouncing while the other
    /// bounces. Before 17.4 `bounces` alone bounces both. An axis that fits and does not bounce never moves, flags or not.
    static func needsPerAxisBounce(_ g: SheetProxyGeometry) -> Bool {
        let b = bounds(of: g)
        return g.bounces && ((b.x.isScrollable && !g.bouncesHorizontally) || (b.y.isScrollable && !g.bouncesVertically))
    }
}

// MARK: - Idle sync (§5 item 6)

/// The proxy's moving state, read from UIKit.
struct SheetProxyPhase: Equatable, Sendable {
    var isTracking = false
    var isDragging = false
    var isDecelerating = false
    /// UIKit animates the offset itself: the refresh control's begin or end inset animation, until it settles.
    var isAnimatingRefreshInset = false
    /// The proxy's refresh control is refreshing.
    var isRefreshing = false

    /// UIKit owns the offset: under the finger, in its own deceleration (R1 only; R2 stops it) and in the refresh
    /// control's inset animation.
    var ownsOffset: Bool { isTracking || isDragging || isDecelerating || isAnimatingRefreshInset }
}

/// What the shell writes to the proxy this frame. Nil fields stay as they are.
struct SheetProxyWrite: Equatable, Sendable {
    var geometry: SheetProxyGeometry?
    var offset: CGPoint?

    var isEmpty: Bool { geometry == nil && offset == nil }
}

enum SheetProxySync {
    /// Below this an offset difference is the same offset (no feedback loop through `scrollViewDidScroll`).
    static let offsetTolerance: CGFloat = 0.01

    /// `scrollViewDidScroll` writes our offset only while UIKit owns it. Our own writes, made while it does not, come
    /// back through `didScroll` and are dropped here (S1's probe took every `didScroll`).
    static func acceptsDidScroll(_ p: SheetProxyPhase) -> Bool { p.ownsOffset }

    /// The offset an accepted `didScroll` writes to us: the proxy's, through the header's room when there is one.
    static func ourOffset(fromProxy p: CGPoint, room: SheetHeaderRoom?) -> CGPoint {
        guard let room else { return p }
        return CGPoint(x: p.x, y: room.ours(fromProxy: p.y))
    }

    /// What to write to the proxy, given what it holds now. Nothing while UIKit owns the offset. While the refresh control
    /// refreshes the inset stays the control's and our offset is not written (the control holds it); size, bounces
    /// and the other fields still follow, so content that grows during a refresh can be reached. With the header's room
    /// our offset is written in the proxy's terms (`SheetHeaderRoom.proxy(fromOurs:)`).
    static func write(wanted: SheetProxyGeometry, ourOffset: CGPoint, current: SheetProxyGeometry,
                      proxyOffset: CGPoint, phase: SheetProxyPhase, room: SheetHeaderRoom? = nil) -> SheetProxyWrite {
        guard !phase.ownsOffset else { return SheetProxyWrite() }
        var g = wanted
        if phase.isRefreshing { g.contentInset = current.contentInset }
        var w = SheetProxyWrite()
        if g != current { w.geometry = g }
        let target = room.map { CGPoint(x: ourOffset.x, y: $0.proxy(fromOurs: ourOffset.y)) } ?? ourOffset
        let moved = abs(target.x - proxyOffset.x) > offsetTolerance || abs(target.y - proxyOffset.y) > offsetTolerance
        if moved && !phase.isRefreshing { w.offset = target }
        return w
    }

    /// The finger lands on the proxy (`isTracking` turns true) while our motion runs (an R2 release, an animation, a
    /// spring-back): our motion stops there, as UIKit stops its own deceleration at touch-down. The proxy already holds
    /// our offset, written while it was idle.
    static func catches(from old: SheetProxyPhase, to new: SheetProxyPhase, isOurMotionRunning: Bool) -> Bool {
        !old.isTracking && new.isTracking && isOurMotionRunning
    }
}

// MARK: - The header's room (D94)

/// A scaling header that swallows the sheet's drag (`ztronScrollHeaderSwallowsSheetDrag`, on by default) keeps the proxy
/// away from its top edge. The proxy's top inset grows by `length` (`SheetMirrorInput.headerRoom`), so the sheet never
/// finds it at the top and never takes a drag that starts on the content; that is one rule on every OS, because UIKit
/// leaves a drag to a scroll view that is not at its edge. Past our top edge the proxy moves 1:1 with the finger, and we
/// show what our own pan shows there: the rubber band's displacement (`PanSession.offset`). Our offset goes back through
/// the band's inverse, so an R2 spring-back, a programmatic scroll or a catch leave the proxy where the finger left it.
struct SheetHeaderRoom: Equatable, Sendable {
    /// Longer than any drag: the finger never takes the proxy to its top edge.
    static let length: CGFloat = 10_000

    /// Our top edge, `boundsY.min` (the proxy's would be `edge - length`).
    var edge: CGFloat
    var band: RubberBand
    /// Our offset from which the header is collapsed: `edge` plus the header's collapse distance (resting minus minimum
    /// height). A header that cannot collapse is collapsed at the edge.
    var collapsed: CGFloat

    /// `viewport` and `coefficient`: our pan's band on the vertical axis (`PanSession.rubberBandCoefficient`).
    init(edge: CGFloat, viewport: CGFloat, collapseDistance: CGFloat = 0, coefficient: CGFloat = 0.55) {
        self.edge = edge
        band = RubberBand(dimension: viewport, coefficient: coefficient)
        collapsed = edge + Swift.max(0, collapseDistance)
    }

    /// Whether a view gets the room: a scaling header that swallows, on a vertical axis that scrolls and bounces, without
    /// a refresher (its refresh control owns the pull, §5 item 11, and already keeps it from the sheet).
    static func applies(hasHeader: Bool, swallows: Bool, scrollsVertically: Bool, bouncesY: Bool,
                        hasRefresher: Bool) -> Bool {
        hasHeader && swallows && scrollsVertically && bouncesY && !hasRefresher
    }

    /// The room a view gets, if any (D94, §14.2 step 3): `applies`, then the edge at our top bound and the header's collapse
    /// distance (resting minus minimum height; a header that cannot collapse is collapsed at the edge). `header` is
    /// `ZTronScrollState.headerGeometry`: nil without a scaling header.
    static func make(environment e: PanEnvironment, header: ZTronHeaderGeometry?, swallows: Bool, hasRefresher: Bool) -> SheetHeaderRoom? {
        guard let header, applies(hasHeader: true, swallows: swallows, scrollsVertically: e.axes.contains(.vertical),
                                  bouncesY: e.bouncesY, hasRefresher: hasRefresher) else { return nil }
        return SheetHeaderRoom(edge: e.boundsY.min, viewport: e.viewport.height,
                               collapseDistance: header.restingHeight - header.minHeight, coefficient: e.rubberBandCoefficient)
    }

    /// The proxy's offset as ours: unchanged at or below the edge, banded past it.
    func ours(fromProxy y: CGFloat) -> CGFloat {
        y >= edge ? y : edge + band.displacement(forOverscroll: y - edge)
    }

    /// Ours as the proxy's offset: the inverse of `ours(fromProxy:)`.
    func proxy(fromOurs y: CGFloat) -> CGFloat {
        y >= edge ? y : edge + band.overscroll(forDisplacement: y - edge)
    }

    /// D94 as the user amended it (2026-11-08): with the header collapsed, a push up expands a sheet that can still
    /// expand, as a `ScrollView` at its top does. The shell asks in the proxy pan's `gestureRecognizerShouldBegin`, where
    /// the direction is known and UIKit's sheet has not looked yet. `translation`: the pan's, so a push up is negative and
    /// mostly vertical. A pull never opens the gate, collapsed or not; neither does a push with the header still open.
    func opensPushGate(proxyY: CGFloat, translation: CGPoint, sheetCanExpand: Bool) -> Bool {
        sheetCanExpand && translation.y < 0 && -translation.y >= abs(translation.x)
            && ours(fromProxy: proxyY) >= collapsed - Self.collapsedTolerance
    }

    /// Half a point: an offset that rounding left just short of the collapse point still counts as collapsed.
    static let collapsedTolerance: CGFloat = 0.5

    /// The proxy's top inset while the push gate is open: its top edge where it stands, so the sheet finds it at its top.
    /// The gate stays open while UIKit owns the offset, because `SheetProxySync.write` writes nothing then; the first idle
    /// write brings the room back.
    static func pushGateTopInset(proxyY: CGFloat) -> CGFloat { -proxyY }
}

// MARK: - The push gate's "can the sheet still expand" (D94)

/// One detent of the sheet. `UISheetPresentationController.detents` is documented "in order from smallest to largest height"
/// (SDK header), so the array's index is the whole ranking: a custom detent may be taller than `.medium`, and nothing outside
/// UIKit can read a custom detent's height. SwiftUI's order for `[.medium, .height(700)]` is an open row (§14.3, M9b).
struct SheetDetentInfo: Equatable, Sendable {
    var id: String
}

enum SheetExpansion {
    /// A sheet that can still expand when its content is pushed up at the edge: it prefers scrolling to expand, and its
    /// selected detent (the smallest while none is selected) is not the largest. One detent, and none read (iOS 15: the sheet
    /// is always large, SwiftUI has no detents), count as the largest.
    static func canExpand(prefersExpands: Bool, detents: [SheetDetentInfo], selectedID: String?) -> Bool {
        guard prefersExpands, detents.count > 1 else { return false }
        // The array runs smallest to largest: the selected detent (the first while none is selected) is not the last one.
        return (selectedID ?? detents[0].id) != detents[detents.count - 1].id
    }
}

// MARK: - Release: R2 (§5 item 5)

/// Watches the sheet's top edge (its presented view's frame in the window) during one drag.
struct SheetMoveWatch: Equatable, Sendable {
    /// More than this between the drag's start and any later frame is a sheet that moved (S1's probe: 1 pt).
    static let tolerance: CGFloat = 1

    private(set) var topAtBegin: CGFloat?
    private(set) var moved = false

    /// `scrollViewWillBeginDragging`.
    mutating func begin(top: CGFloat) {
        topAtBegin = top
        moved = false
    }

    /// Once per display frame while the proxy tracks or drags, and once more at the release.
    mutating func note(top: CGFloat) {
        guard let start = topAtBegin else { return }
        if abs(top - start) > Self.tolerance { moved = true }
    }
}

enum SheetRelease {
    /// `scrollViewWillEndDragging`'s velocity is in points per millisecond.
    static let velocityScale: CGFloat = 1000

    /// The release handed to `ZTronScrollState.endDrag` (with an empty tracker, so UIKit's velocity is the one used).
    /// - `uikitVelocity`: `willEndDragging`'s velocity, content direction, pt/ms. `ReleaseRequest` speaks finger motion
    ///   in pt/s, so it is negated and scaled by 1000.
    /// - `panVelocity`: the proxy pan's `velocity(in:)`, finger direction, pt/s: the spring-back seed (UIKit seeds it
    ///   with the pan's last velocity, ungated).
    /// - `sheetMoved`: the sheet moved during the drag, so it held the content: velocity 0, no fling (A2, C4).
    static func request(origin: CGPoint, dragStart: CGPoint, liftTime: TimeInterval, uikitVelocity: CGPoint,
                        panVelocity: CGVector, sheetMoved: Bool, caughtAt: TimeInterval? = nil,
                        caughtVelocity: CGVector = .zero) -> ReleaseRequest {
        var r = ReleaseRequest(origin: origin, dragStart: dragStart, liftTime: liftTime,
                               fallbackVelocity: CGVector(dx: -uikitVelocity.x * velocityScale,
                                                          dy: -uikitVelocity.y * velocityScale),
                               lock: nil, caughtAt: caughtAt, caughtVelocity: caughtVelocity, zeroVelocity: sheetMoved)
        r.springBackVelocity = panVelocity
        return r
    }

    /// `willEndDragging`'s `targetContentOffset`: the current offset, so UIKit does not decelerate the proxy; it follows
    /// our motion through the idle sync.
    static func uikitTarget(contentOffset: CGPoint) -> CGPoint { contentOffset }
}

// MARK: - Nesting: the tree route (§5 item 7)

/// Where a view's proxy goes.
enum SheetNestPlacement: Equatable, Sendable {
    /// The hit route's host (§5 item 3): a view alone, or inside SwiftUI's `ScrollView` (nz), whose UIKit scroll view
    /// already holds the host.
    case hitHost
    /// A subview of the enclosing ZTron view's proxy, framed in its content coordinates, so it moves with the outer
    /// offset as UIKit nests scroll views (zz).
    case insideOuterProxy(frame: CGRect)

    /// The tree route has no `require(toFail:)` between the two pans: UIKit fails the inner's pan at its edges and
    /// across its axis, and the sheet treats a scroll view inside the one it tracks as nested. The link held the outer
    /// until the touch ended (G7, G8).
    static let linksFailure = false

    /// The enclosing `ZTronScrollView`, as the inner's shell sees it.
    struct Outer: Equatable, Sendable {
        /// The outer viewport's frame in window space (the hit route's `.global` report).
        var viewport: CGRect
        /// The outer proxy's `contentOffset`.
        var contentOffset: CGPoint
        /// The outer took the proxy path in the same sheet.
        var isOnProxyPathInSameSheet: Bool
    }

    /// `inner` is the inner viewport's frame in window space. The frame in the outer's content coordinates is the inner's
    /// offset from the outer viewport plus the outer offset: it does not change while the outer scrolls.
    static func decide(inner: CGRect, outer: Outer?) -> SheetNestPlacement {
        guard let outer, outer.isOnProxyPathInSameSheet else { return .hitHost }
        let origin = CGPoint(x: inner.minX - outer.viewport.minX + outer.contentOffset.x,
                             y: inner.minY - outer.viewport.minY + outer.contentOffset.y)
        return .insideOuterProxy(frame: CGRect(origin: origin, size: inner.size))
    }

    /// The inner frame is rewritten only while the outer proxy is idle: mid-drag, SwiftUI's frame report and UIKit's
    /// offset can be a frame apart, and the frame is constant under scrolling anyway.
    static func reframes(outerPhase: SheetProxyPhase) -> Bool { !outerPhase.ownsOffset }
}

// MARK: - Controls and the touch-down mark (§5 items 8 and 9)

enum SheetMarkSource: Equatable, Sendable {
    /// A `UIGestureRecognizerRepresentable` recognizer on the viewport (18+): SwiftUI hit-tests it for us; it marks the
    /// touch and fails at once.
    case representable
    /// No mark (≤ 17, open for S3): every touch that starts in the proxy's frame may begin the pan.
    case none

    static let representableMinimumOS = 18

    static func source(osMajor: Int) -> SheetMarkSource {
        osMajor >= representableMinimumOS ? .representable : .none
    }

    /// The source this runtime uses: the OS's, unless `ZTronCapability.sheetTouchMark` is unavailable (iOS 15-17, or a forced
    /// fallback), which is the ≤ 17 arm: no mark, every touch in the proxy's frame may begin the pan (open row M3).
    static func resolve(osMajor: Int, capabilityAvailable: Bool) -> SheetMarkSource {
        capabilityAvailable ? source(osMajor: osMajor) : .none
    }

    /// `resolve` for the running OS. The proxy's placement reads it for the pan's gate and the adapter reads it for the recognizer,
    /// so a pan that needs a mark always has a recognizer that gives it one.
    static var current: SheetMarkSource {
        resolve(osMajor: ZTronDragPathSelector.osMajor, capabilityAvailable: ZTronAvailability.isAvailable(.sheetTouchMark))
    }
}

/// The proxy pan's per-sequence gate (§5 item 1's per-touch confirmation, item 9's occlusion rule) and its cancel rule.
///
/// A touch is known by its touch-down time and, in production, its place in window coordinates: two touches of one event can
/// share a timestamp (M3b), so the time alone cannot say which finger the viewport's mark belongs to. The pan begins when ANY touch the
/// stamp accepted was marked, as a `UIScrollView`'s pan tracks whichever finger lands on the scroll view (M3a).
struct SheetTouchGate: Equatable, Sendable {
    /// `touchesShouldCancel(in:)`: true for every view, as SwiftUI's own scroll view answers (K3, K5, K8, K9).
    static let touchesShouldCancel = true
    /// Two touch-down timestamps closer than this are the same touch (UIKit gives both recognizers the same event).
    static let timeTolerance: TimeInterval = 1e-4
    /// Two window points closer than this (both axes) are the same touch place: both recognizers read the same `UITouch`.
    static let pointTolerance: CGFloat = 0.5
    /// The marks kept per gate (a sequence has a handful of fingers; the marks of unaccepted sequences are never cleared).
    static let markCapacity = 16

    /// One touch: its touch-down time and its place in window coordinates (nil: the caller has no place, the time alone decides).
    struct Touch: Equatable, Sendable {
        var time: TimeInterval
        var point: CGPoint?

        func matches(_ other: Touch) -> Bool {
            guard abs(time - other.time) < SheetTouchGate.timeTolerance else { return false }
            guard let a = point, let b = other.point else { return true }
            return abs(a.x - b.x) < SheetTouchGate.pointTolerance && abs(a.y - b.y) < SheetTouchGate.pointTolerance
        }
    }

    /// The touches the pan received this sequence: the first one (inside the proxy's frame) and the later ones.
    private(set) var acceptedTouches: [Touch] = []
    /// The touches the viewport's mark recognizer saw go down (kept until a sequence ends).
    private(set) var markedTouches: [Touch] = []

    /// The touch-down time of the sequence's first accepted touch.
    var acceptedTouchDown: TimeInterval? { acceptedTouches.first?.time }
    /// The last mark's touch-down time.
    var markedTouchDown: TimeInterval? { markedTouches.last?.time }

    /// The mark recognizer saw a touch begin on its own viewport (one call per touch).
    mutating func mark(touchDownAt time: TimeInterval, at point: CGPoint? = nil) {
        markedTouches.append(Touch(time: time, point: point))
        if markedTouches.count > Self.markCapacity { markedTouches.removeFirst() }
    }

    /// The pan's `shouldReceive` for a touch. The first touch of a sequence (`isFirstTouch`) must start in the proxy's
    /// frame (the root-view pan's viewport filter, §5 item 3); later touches follow the first one's answer and are remembered by
    /// identity, so a later finger on the viewport can carry the mark (M3a). `windowPoint` is the touch's place in the window.
    mutating func receive(touchDownAt time: TimeInterval, location: CGPoint, proxyFrame: CGRect, isFirstTouch: Bool,
                          windowPoint: CGPoint? = nil) -> Bool {
        let touch = Touch(time: time, point: windowPoint)
        guard isFirstTouch else {
            guard !acceptedTouches.isEmpty else { return false }
            acceptedTouches.append(touch)
            return true
        }
        guard proxyFrame.contains(location) else {
            acceptedTouches = []
            return false
        }
        acceptedTouches = [touch]
        return true
    }

    /// The pan's `gestureRecognizerShouldBegin`: a received touch, and with a mark source, a mark for one of the received touches.
    /// A drag that starts on an overlay above the viewport gets no mark and is left alone (O1-O6); a proxy attributed
    /// to the wrong sheet never gets one either.
    func shouldBegin(source: SheetMarkSource) -> Bool {
        guard !acceptedTouches.isEmpty else { return false }
        switch source {
        case .none: return true
        case .representable: return acceptedTouches.contains { a in markedTouches.contains { a.matches($0) } }
        }
    }

    /// The last touch lifted or the sequence was cancelled.
    mutating func sequenceEnded() {
        acceptedTouches = []
        markedTouches = []
    }
}
