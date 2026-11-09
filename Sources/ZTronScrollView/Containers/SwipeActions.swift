import SwiftUI
import ScrollArbitration

// Swipe actions on any row (SPEC S8 "Containers", design M8-chrome §7; M8-6). SwiftUI's `swipeActions` works only in a
// `List` before iOS 27; ours works on any row inside (or outside) a `ZTronScrollView`. The row's horizontal drag is a
// ScrollArbitration participant of the enclosing view (frozen 1.0.0 API, no change): a horizontal start belongs to the
// row, a vertical one to the scroll view. The actions are the caller's `Button`s, laid out by a `PrimitiveButtonStyle`
// whose `trigger()` is how a full swipe performs the first one (pure SwiftUI cannot call a `Button`'s action otherwise).

/// The geometry of a swipe, as pure functions (tested without a host).
enum SwipeMath {
    /// A full swipe performs the first action once the row has moved this fraction of its width (design §7).
    static let fullSwipeFraction: CGFloat = 0.6
    /// A release past this fraction of the actions' width opens the row; below it closes.
    static let openFraction: CGFloat = 0.5
    /// A fling faster than this (pt/s) opens or closes by its direction.
    static let flingVelocity: CGFloat = 300

    /// The row offset for a finger translation `dx` from `start` (the offset at touch-down), toward `edge`'s side only;
    /// past the actions' width it follows the finger with resistance unless a full swipe is allowed.
    static func offset(start: CGFloat, dx: CGFloat, edge: HorizontalEdge, actionsWidth w: CGFloat, rowWidth: CGFloat,
                       allowsFullSwipe: Bool) -> CGFloat {
        let sign: CGFloat = edge == .trailing ? -1 : 1
        let raw = max(0, (start + dx) * sign)
        let past = raw - w
        let shown = past <= 0 || allowsFullSwipe ? raw : w + past / (1 + past / max(1, w))
        return min(shown, rowWidth) * sign
    }

    enum Release: Equatable { case open, close, fullSwipe }

    static func release(offset: CGFloat, velocity: CGFloat, edge: HorizontalEdge, actionsWidth w: CGFloat, rowWidth: CGFloat,
                        allowsFullSwipe: Bool) -> Release {
        let sign: CGFloat = edge == .trailing ? -1 : 1
        let shown = offset * sign, v = velocity * sign
        if allowsFullSwipe, isFullSwipe(shown: shown, rowWidth: rowWidth) { return .fullSwipe }
        if v > flingVelocity { return w > 0 ? .open : .close }
        if v < -flingVelocity { return .close }
        return w > 0 && shown > w * openFraction ? .open : .close
    }

    static func isFullSwipe(shown: CGFloat, rowWidth: CGFloat) -> Bool { rowWidth > 0 && shown >= rowWidth * fullSwipeFraction }
}

/// One row's swipe state. Cold-path class: the modifier re-renders on `offset` only (a row swipe, not a scroll).
@MainActor
final class SwipeRow: ObservableObject, ScrollArbitrationParticipant {
    @Published var offset: CGFloat = 0
    @Published var isFullSwipe = false
    let edge: HorizontalEdge
    let registration = ZTronScrollArbitrationRegistration()
    var actionsWidth: CGFloat = 0
    var rowWidth: CGFloat = 0
    /// Each action's trigger by its x in the actions strip (before the mirror: the first action has the smallest).
    var triggers: [CGFloat: () -> Void] = [:]
    var onPresentationChanged: ((Bool) -> Void)?
    weak var host: SwipeHost?
    /// Set at the first change of a drag: whether this row follows it.
    var owns: Bool?
    var dragStart: CGFloat = 0
    private var presented = false
    var phaseToken: ObserverHub.Token?

    init(edge: HorizontalEdge) {
        self.edge = edge
        registration.participant = self
    }

    var isOpen: Bool { offset != 0 }

    // MARK: ScrollArbitrationParticipant

    func canFollow(_ direction: FingerDirection) -> Bool {
        switch direction {
        case .left: return edge == .trailing || isOpen
        case .right: return edge == .leading || isOpen
        case .up, .down: return false
        }
    }

    var isMovingWithoutFinger: Bool { false }
    var isZoomEnabled: Bool { false }

    // MARK: Actions

    /// The first action: the trigger nearest the row's `edge`.
    var firstTrigger: (() -> Void)? { firstKey.flatMap { triggers[$0] } }

    /// The x of the first action in the strip, laid out left to right before a trailing strip is mirrored.
    var firstKey: CGFloat? { triggers.keys.min() }

    func setOffset(_ value: CGFloat, animated: Bool) {
        if animated {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) { offset = value }
        } else {
            offset = value
        }
        let nowPresented = value != 0
        if nowPresented != presented {
            presented = nowPresented
            onPresentationChanged?(nowPresented)
            if nowPresented { host?.opened(self) } else { host?.closed(self) }
        }
    }

    func close() {
        isFullSwipe = false
        setOffset(0, animated: true)
    }
}

/// The container's coordination (`ztronSwipeActionsContainer()`): one open row at a time, closed when the scroll view
/// moves or a tap lands outside it.
@MainActor
final class SwipeHost {
    private weak var open: SwipeRow?

    func opened(_ row: SwipeRow) {
        if let other = open, other !== row { other.close() }
        open = row
    }

    func closed(_ row: SwipeRow) {
        if open === row { open = nil }
    }

    func closeAll() { open?.close() }
}

private struct SwipeHostKey: EnvironmentKey {
    static let defaultValue: SwipeHost? = nil
}

extension EnvironmentValues {
    var ztronSwipeHost: SwipeHost? {
        get { self[SwipeHostKey.self] }
        set { self[SwipeHostKey.self] = newValue }
    }
}

extension View {
    /// SwiftUI's `swipeActions(edge:allowsFullSwipe:content:)` (and the iOS 27 `onPresentationChanged:` overload) for a
    /// row anywhere: in a `ZTronScrollView`'s content its horizontal drag is arbitrated with the scroll view's pan.
    public func ztronSwipeActions<V: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true,
                                           @ViewBuilder content: () -> V,
                                           onPresentationChanged: ((Bool) -> Void)? = nil) -> some View {
        modifier(SwipeActionsModifier(edge: edge, allowsFullSwipe: allowsFullSwipe, actions: content(),
                                      onPresentationChanged: onPresentationChanged))
    }

    /// SwiftUI's iOS 27 `swipeActionsContainer()`: only one row below shows its actions at a time, and scrolling or a
    /// tap outside the open row closes it.
    public func ztronSwipeActionsContainer() -> some View {
        modifier(SwipeActionsContainerModifier())
    }
}

struct SwipeActionsContainerModifier: ViewModifier {
    @State private var host = SwipeHost()

    func body(content: Content) -> some View {
        content
            .environment(\.ztronSwipeHost, host)
            .simultaneousGesture(TapGesture().onEnded { host.closeAll() })
    }
}

struct SwipeActionsModifier<Actions: View>: ViewModifier {
    let edge: HorizontalEdge
    let allowsFullSwipe: Bool
    let actions: Actions
    let onPresentationChanged: ((Bool) -> Void)?
    @StateObject private var row: SwipeRow
    @Environment(\.ztronSwipeHost) private var host
    @Environment(\.ztronScrollState) private var scrollState

    init(edge: HorizontalEdge, allowsFullSwipe: Bool, actions: Actions, onPresentationChanged: ((Bool) -> Void)?) {
        self.edge = edge
        self.allowsFullSwipe = allowsFullSwipe
        self.actions = actions
        self.onPresentationChanged = onPresentationChanged
        _row = StateObject(wrappedValue: SwipeRow(edge: edge))
    }

    func body(content: Content) -> some View {
        row.onPresentationChanged = onPresentationChanged
        row.host = host
        return content
            .modifier(SwipeAccessibilityActions(actions: actions))
            .offset(x: row.offset)
            .background(GeometryReader { g in Color.clear.onAppear { row.rowWidth = g.size.width }
                .onChange(of: g.size.width) { row.rowWidth = $0 } })
            .background(alignment: edge == .trailing ? .trailing : .leading) { SwipeStrip(row: row, edge: edge, actions: actions) }
            .clipped()
            .simultaneousGesture(drag)
            .ztronScrollArbitrationParticipant(row.registration)
            .onChange(of: row.isOpen) { open in watchScroll(open) }
            .onDisappear { watchScroll(false) }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { v in
                if row.owns == nil {
                    let horizontal = abs(v.translation.width) > abs(v.translation.height)
                    let owner = row.registration.owner(ofDragFrom: v.startLocation, translation: v.translation, touchCount: 1)
                    row.owns = horizontal && owner == .participant
                        && row.canFollow(v.translation.width < 0 ? .left : .right)
                    row.dragStart = row.offset
                }
                guard row.owns == true else { return }
                let o = SwipeMath.offset(start: row.dragStart, dx: v.translation.width, edge: edge, actionsWidth: row.actionsWidth,
                                         rowWidth: row.rowWidth, allowsFullSwipe: allowsFullSwipe)
                let full = allowsFullSwipe && SwipeMath.isFullSwipe(shown: abs(o), rowWidth: row.rowWidth)
                if full != row.isFullSwipe { withAnimation(.easeOut(duration: 0.15)) { row.isFullSwipe = full } }
                row.setOffset(o, animated: false)
            }
            .onEnded { v in
                defer { row.owns = nil }
                guard row.owns == true else { return }
                let velocity = (v.predictedEndTranslation.width - v.translation.width) * 4
                switch SwipeMath.release(offset: row.offset, velocity: velocity, edge: edge, actionsWidth: row.actionsWidth,
                                         rowWidth: row.rowWidth, allowsFullSwipe: allowsFullSwipe) {
                case .open:
                    row.setOffset(edge == .trailing ? -row.actionsWidth : row.actionsWidth, animated: true)
                case .close:
                    row.close()
                case .fullSwipe:
                    let trigger = row.firstTrigger
                    row.close()
                    trigger?()
                }
            }
    }

    /// While open, a scroll of the enclosing view closes the row (inside a container, as SwiftUI's).
    private func watchScroll(_ open: Bool) {
        guard let state = scrollState else { return }
        if open, host != nil, row.phaseToken == nil {
            let box = PhaseObserverBox { [weak row] _, new, _ in if new != .idle { row?.close() } }
            row.phaseToken = box.add(to: state.observers)
        } else if !open, let token = row.phaseToken {
            state.observers.remove(token)
            row.phaseToken = nil
        }
    }
}

/// The actions, nearest-first from `edge`: a trailing strip is mirrored (its tiles un-mirrored), so the first action is the
/// outermost, as UIKit's (an RTL layout direction is drawn mirrored but hit-tested and reported unmirrored, measured 27.0).
/// The row's offset reveals it; during a full swipe the first action covers it.
struct SwipeStrip<Actions: View>: View {
    @ObservedObject var row: SwipeRow
    let edge: HorizontalEdge
    let actions: Actions

    var body: some View {
        let shown = abs(row.offset)
        return HStack(spacing: 0) {
            actions
        }
        .buttonStyle(SwipeActionButtonStyle(row: row, mirrored: edge == .trailing))
        .tint(.gray)
        .fixedSize(horizontal: true, vertical: false)
        .frame(maxHeight: .infinity)
        .coordinateSpace(name: swipeStripSpace)
        .scaleEffect(x: edge == .trailing ? -1 : 1, y: 1)
        .background(GeometryReader { g in Color.clear.onAppear { row.actionsWidth = g.size.width }
            .onChange(of: g.size.width) { if !row.isFullSwipe { row.actionsWidth = $0 } } })
        .frame(width: shown, alignment: edge == .trailing ? .leading : .trailing)
        .clipped()
        .opacity(shown > 0 ? 1 : 0)
        .accessibilityHidden(shown == 0)
    }
}

/// VoiceOver reaches the actions of a closed row as the row's custom actions, as in a `List` (16+; on 15 only once the
/// row is open).
struct SwipeAccessibilityActions<Actions: View>: ViewModifier {
    let actions: Actions

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16, *) {
            content.accessibilityActions { actions }
        } else {
            content
        }
    }
}

/// Lays out one swipe action as UIKit does: a full-height tile (red for `.destructive`, the button's tint otherwise,
/// gray by default) with a white label; a tap performs it and closes the row. During a full swipe the first action covers
/// the strip and the others fold away.
struct SwipeActionButtonStyle: PrimitiveButtonStyle {
    let row: SwipeRow
    let mirrored: Bool

    func makeBody(configuration: Configuration) -> some View {
        SwipeActionTile(row: row, configuration: configuration, mirrored: mirrored)
    }
}

/// The strip's coordinate space: each tile registers its trigger by its x there, which scrolling does not change.
let swipeStripSpace = "ztron.swipe.strip"

struct SwipeActionTile: View {
    @ObservedObject var row: SwipeRow
    let configuration: PrimitiveButtonStyleConfiguration
    let mirrored: Bool
    /// This tile's x in the strip, recorded at appear (before a full swipe folds the others).
    @State private var x: CGFloat?

    var body: some View {
        let isFirst = x != nil && x == row.firstKey
        let folded = row.isFullSwipe && !isFirst
        return configuration.label
            .lineLimit(1)
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(minWidth: folded ? 0 : 74, maxHeight: .infinity)
            .frame(width: folded ? 0 : row.isFullSwipe ? abs(row.offset) : nil)
            .opacity(folded ? 0 : 1)
            .scaleEffect(x: mirrored ? -1 : 1, y: 1)
            .background(configuration.role == .destructive ? AnyShapeStyle(Color.red) : AnyShapeStyle(.tint))
            .contentShape(Rectangle())
            .onTapGesture {
                row.close()
                configuration.trigger()
            }
            .background(GeometryReader { g in
                Color.clear.onAppear {
                    let key = g.frame(in: .named(swipeStripSpace)).minX.rounded()
                    x = key
                    row.triggers[key] = configuration.trigger
                }
            })
    }
}
