import SwiftUI

// Reorder by long press + drag (SPEC S8 "Containers", design M8-chrome §7; M8-6): SwiftUI's iOS 27 `ForEach.reorderable()`
// / `reorderContainer(for:isEnabled:move:)` and `List`'s `onMove`, for rows anywhere. A 0.5 s press lifts the row; while
// it is lifted the enclosing `ZTronScrollView` does not scroll under the finger (`isScrollEnabled`, as UITableView), the
// rows between its place and the target make room, and within 44 pt of a viewport edge the view scrolls by itself (up to
// 600 pt/s). Rows report their frames in the content space, which scrolling does not change (S4), so the target follows
// rows of any height. The gesture is simultaneous, so a press that moves before 0.5 s still scrolls.

/// The pure parts of a reorder (tested without a host).
enum ReorderMath {
    static let liftDuration: TimeInterval = 0.5
    static let edgeBand: CGFloat = 44
    static let maxAutoScrollSpeed: CGFloat = 600

    /// The lifted row's final index: from `source`, step over each neighbour whose middle the lifted row's leading edge
    /// (its bottom going down, its top going up) has passed, as UITableView / SwiftUI's `List` (measured, 27.0: a 216 pt
    /// drag of a 60 pt row moves it 4 places). A neighbour never measured (not laid out by a lazy stack) stops the walk.
    static func target(source: Int, liftMinY: CGFloat, liftMaxY: CGFloat, midYs: [CGFloat?]) -> Int {
        var t = source
        while t + 1 < midYs.count, let m = midYs[t + 1], liftMaxY > m { t += 1 }
        if t != source { return t }
        while t - 1 >= 0, let m = midYs[t - 1], liftMinY < m { t -= 1 }
        return t
    }

    /// `onMove`'s destination (an index in the array before the removal) for a move from `source` to final index `target`.
    static func destination(source: Int, target: Int) -> Int { target > source ? target + 1 : target }

    /// The shift of the row at `index` while the row at `source` is lifted toward `target`.
    static func shift(index: Int, source: Int, target: Int, liftHeight: CGFloat) -> CGFloat {
        if source < target, index > source, index <= target { return -liftHeight }
        if target < source, index >= target, index < source { return liftHeight }
        return 0
    }

    /// The auto-scroll speed (pt/s, negative = toward the top) for the lifted row's edges at `top` / `bottom` in the
    /// viewport, whose visible span is `visibleTop ..< visibleBottom`.
    static func autoScrollVelocity(top: CGFloat, bottom: CGFloat, visibleTop: CGFloat, visibleBottom: CGFloat) -> CGFloat {
        let dTop = top - visibleTop, dBottom = visibleBottom - bottom
        if dTop < edgeBand { return -maxAutoScrollSpeed * min(1, (edgeBand - dTop) / edgeBand) }
        if dBottom < edgeBand { return maxAutoScrollSpeed * min(1, (edgeBand - dBottom) / edgeBand) }
        return 0
    }
}

/// The container's reorder state (`ztronReorderContainer`): the ids in order, the rows' content-space frames and the lift.
/// Cold-path class: it publishes at a lift, a target change, a drag step and a drop, never during a plain scroll.
@MainActor
final class ReorderHost: ObservableObject {
    var ids: [AnyHashable] = []
    var isEnabled = true
    var move: (IndexSet, Int) -> Void = { _, _ in }
    weak var state: ZTronScrollState?
    /// Each row's frame in `ZTronCoordinateSpaces.content` (kept after a lazy row leaves, for the target walk).
    var frames: [AnyHashable: CGRect] = [:]

    @Published private(set) var lifted: AnyHashable?
    @Published private(set) var target = 0
    /// The lifted row's offset from its place: the finger's translation plus what the view scrolled since the lift.
    @Published private(set) var liftOffset: CGFloat = 0
    @Published private(set) var autoScrollVelocity: CGFloat = 0
    private(set) var source = 0
    private var liftHeight: CGFloat = 0
    private var translation: CGFloat = 0
    private var startOffsetY: CGFloat = 0
    private var savedScrollEnabled = true
    private var lastTick: Date?

    func lift(_ id: AnyHashable) -> Bool {
        guard isEnabled, lifted == nil, let i = ids.firstIndex(of: id), let frame = frames[id] else { return false }
        if let state { guard !state.isDecelerating, !state.isScrollAnimating else { return false } }
        source = i
        target = i
        liftHeight = frame.height
        translation = 0
        liftOffset = 0
        startOffsetY = state?.contentOffset.y ?? 0
        savedScrollEnabled = state?.isScrollEnabled ?? true
        state?.isScrollEnabled = false
        withAnimation(.easeOut(duration: 0.15)) { lifted = id }
        return true
    }

    func drag(_ dy: CGFloat) {
        guard lifted != nil else { return }
        translation = dy
        update()
    }

    func drop() {
        guard let id = lifted else { return }
        let from = source, to = target
        state?.isScrollEnabled = savedScrollEnabled
        autoScrollVelocity = 0
        lastTick = nil
        withAnimation(.easeOut(duration: 0.2)) {
            lifted = nil
            liftOffset = 0
            target = 0
            if to != from, ids.firstIndex(of: id) == from { move(IndexSet(integer: from), ReorderMath.destination(source: from, target: to)) }
        }
    }

    /// One frame of auto-scroll (from the lifted row's timeline while `autoScrollVelocity` is not 0).
    func tick(_ date: Date) {
        defer { lastTick = date }
        guard let state, autoScrollVelocity != 0, let last = lastTick else { return }
        let dt = CGFloat(min(date.timeIntervalSince(last), 1.0 / 30))
        let g = state.geometry, inset = state.adjustedContentInset
        let minY = -inset.top, maxY = max(minY, g.contentSize.height + inset.bottom - g.containerSize.height)
        let y = min(max(state.contentOffset.y + autoScrollVelocity * dt, minY), maxY)
        guard y != state.contentOffset.y else { return }
        state.setContentOffset(CGPoint(x: state.contentOffset.x, y: y), animated: false)
        update()
    }

    func shift(for id: AnyHashable) -> CGFloat {
        guard lifted != nil, lifted != id, let i = ids.firstIndex(of: id) else { return 0 }
        return ReorderMath.shift(index: i, source: source, target: target, liftHeight: liftHeight)
    }

    private func update() {
        guard let id = lifted, let frame = frames[id] else { return }
        let scrolled = (state?.contentOffset.y ?? startOffsetY) - startOffsetY
        liftOffset = translation + scrolled
        let next = ReorderMath.target(source: source, liftMinY: frame.minY + liftOffset, liftMaxY: frame.maxY + liftOffset,
                                      midYs: ids.map { frames[$0]?.midY })
        if next != target { withAnimation(.easeInOut(duration: 0.2)) { target = next } }
        guard let state else { return }
        let top = frame.minY + liftOffset - state.contentOffset.y, inset = state.adjustedContentInset
        let v = ReorderMath.autoScrollVelocity(top: top, bottom: top + frame.height, visibleTop: inset.top,
                                               visibleBottom: state.geometry.containerSize.height - inset.bottom)
        if v != autoScrollVelocity { autoScrollVelocity = v }
    }
}

private struct ReorderHostKey: EnvironmentKey {
    static let defaultValue: ReorderHost? = nil
}

extension EnvironmentValues {
    var ztronReorderHost: ReorderHost? {
        get { self[ReorderHostKey.self] }
        set { self[ReorderHostKey.self] = newValue }
    }
}

extension ForEach where Content: View, Data.Element: Identifiable, ID == Data.Element.ID {
    /// SwiftUI's iOS 27 `ForEach.reorderable()`: each row can be lifted by a long press and dragged to a new place inside
    /// the nearest ``SwiftUI/View/ztronReorderContainer(for:isEnabled:move:)``.
    @MainActor public func ztronReorderable() -> some View {
        ForEach<Data, ID, ModifiedContent<Content, ReorderRowModifier>>(data) { content($0).modifier(ReorderRowModifier(id: AnyHashable($0.id))) }
    }
}

extension ForEach where Content: View, Data.Element == ID {
    /// ``SwiftUI/ForEach/ztronReorderable()`` for a `ForEach(_:id: \.self)`.
    @MainActor public func ztronReorderable() -> some View {
        ForEach<Data, ID, ModifiedContent<Content, ReorderRowModifier>>(data, id: \.self) { content($0).modifier(ReorderRowModifier(id: AnyHashable($0))) }
    }
}

extension View {
    /// SwiftUI's iOS 27 `reorderContainer(for:isEnabled:move:)` with `List.onMove`'s `move`: `ids` are the rows' ids in
    /// order; a drop calls `move(source, destination)` with `onMove`'s indices.
    public func ztronReorderContainer<ID: Hashable>(for ids: [ID], isEnabled: Bool = true,
                                                    move: @escaping (IndexSet, Int) -> Void) -> some View {
        modifier(ReorderContainerModifier(ids: ids.map { AnyHashable($0) }, isEnabled: isEnabled, move: move))
    }
}

struct ReorderContainerModifier: ViewModifier {
    let ids: [AnyHashable]
    let isEnabled: Bool
    let move: (IndexSet, Int) -> Void
    @StateObject private var host = ReorderHost()

    func body(content: Content) -> some View {
        host.ids = ids
        host.isEnabled = isEnabled
        host.move = move
        return content.environment(\.ztronReorderHost, host)
    }
}

public struct ReorderRowModifier: ViewModifier {
    let id: AnyHashable
    @Environment(\.ztronReorderHost) private var host

    init(id: AnyHashable) { self.id = id }

    public func body(content: Content) -> some View {
        content.modifier(ReorderRow(id: id, host: host))
    }
}

/// Always the same structure (an absent host only disables the gesture), so a lift never changes the row's identity.
struct ReorderRow: ViewModifier {
    let id: AnyHashable
    let host: ReorderHost?
    @Environment(\.ztronScrollState) private var scrollState

    func body(content: Content) -> some View {
        // The frame is read outside the lift's offset: a reader under an `offset` reports the moved frame, and the target
        // walk needs each row's place (measured, 27.0: a 216 pt drag went 8 rows instead of 4).
        content
            .modifier(ReorderLift(id: id, host: host ?? ReorderRow.inert, scrollState: scrollState, enabled: host != nil))
            .background(GeometryReader { g in
                Color.clear
                    .onAppear { host?.frames[id] = g.frame(in: ZTronCoordinateSpaces.content) }
                    .onChangeCompat(of: g.frame(in: ZTronCoordinateSpaces.content)) { host?.frames[id] = $0 }
            })
    }

    @MainActor static let inert = ReorderHost()
}

struct ReorderLift: ViewModifier {
    let id: AnyHashable
    @ObservedObject var host: ReorderHost
    let scrollState: ZTronScrollState?
    let enabled: Bool

    func body(content: Content) -> some View {
        let lifted = host.lifted == id
        if lifted, host.state == nil { host.state = scrollState }
        return content
            .scaleEffect(lifted ? 1.03 : 1)
            .shadow(color: .black.opacity(lifted ? 0.25 : 0), radius: lifted ? 8 : 0, y: lifted ? 3 : 0)
            .offset(y: lifted ? host.liftOffset : host.shift(for: id))
            .zIndex(lifted ? 1 : 0)
            .background(TimelineView(.animation(minimumInterval: nil, paused: !lifted || host.autoScrollVelocity == 0)) { ctx in
                Color.clear.frame(width: 0, height: 0).onChangeCompat(of: ctx.date) { host.tick($0) }
            })
            .simultaneousGesture(gesture, including: enabled ? .all : .subviews)
    }

    private var gesture: some Gesture {
        LongPressGesture(minimumDuration: ReorderMath.liftDuration)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .onChanged { value in
                switch value {
                case .first: break
                case .second(true, let drag):
                    if host.lifted == nil {
                        host.state = scrollState
                        guard host.lift(id) else { return }
                    }
                    if host.lifted == id { host.drag(drag?.translation.height ?? 0) }
                default: break
                }
            }
            .onEnded { _ in if host.lifted == id { host.drop() } }
    }
}
