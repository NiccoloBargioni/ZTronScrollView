import SwiftUI
import ScrollArbitration

/// The arbiter a `ZTronScrollView` offers to the `ZTronScrollView`s in its content (docs/design/NESTED-arbitration.md
/// §3 "Container side"). One per view identity, owned by the outer's `PanCoordinator`, injected into the content's
/// environment together with a named coordinate space on the outer's *content*: in that space an inner's frame does
/// not change while the outer scrolls, so registration stays cold.
///
/// Decisions go through `ScrollArbitrationRules.decide` (a `ReferenceScrollArbiter` does the bookkeeping):
/// - `pagingAxis` is the outer's single *effective* axis (D15: declared axes plus any axis its zoomed content
///   exceeds the viewport on, read at the deciding call); an outer effective on two axes decides with the dominant
///   axis of the translation and rule 1 disabled (it can follow any direction);
/// - rule 1's tolerance is set per decision by `OffAxisRule` (item 131, D120): UIKit's race between the two pans;
/// - `isContainerMoving` is the outer's `isMovingWithoutFinger`, snapshotted when the sequence begins;
/// - a sequence begins at the outer's touch-down (18+ spatial observer) or lazily at the first ask (≤ 17, gated
///   observer) and ends when the outer's pan session returns to idle;
/// - an outer that cannot scroll (`.ztronScrollDisabled`, no axis) is no container: its inners are answered
///   `.participant` without a sequence or a decision, as if they were alone.
/// - a participant whose UIKit pan declined the sequence (D60) is passed over until the sequence ends
///   (`participantDeclined(_:)`).
/// The log holds the current (or last) sequence only; the frozen contract is used additively (S16).
@MainActor
final class NestedScrollArbiter: ScrollArbiter {
    private static var nextSerial = 0
    private let reference: ReferenceScrollArbiter
    private var tokens: Set<ScrollArbitrationToken> = []
    /// Every registered participant's frame, also while the reference holds `.null` for it.
    private var frames: [ScrollArbitrationToken: CGRect] = [:]
    /// Every registered participant, weakly (the control claim's axis walk reads their coordinators).
    private struct WeakParticipant { weak var value: (any ScrollArbitrationParticipant)?; let order: Int }
    private var participants: [ScrollArbitrationToken: WeakParticipant] = [:]
    /// Registrations so far; a participant's `order` is its number, so the latest registered is the topmost.
    private var nextOrder = 0
    /// Participants that declined the active sequence: the reference holds `.null` for them until it ends.
    private var declined: Set<ScrollArbitrationToken> = []
    /// The container took a swipe decided for a participant that declined it afterwards.
    private var revived = false
    /// The active sequence began at a participant's ask, not at the outer's touch-down: it also ends with that
    /// participant's sequence, so a touch the outer never saw cannot leave a stale decision behind.
    private var beganLazily = false
    /// The outer; read at the deciding call (axes) and at `beginSequence` (motion).
    weak var container: PanCoordinator?

    let coordinateSpaceName: String

    init() {
        Self.nextSerial += 1
        coordinateSpaceName = "ztronScroll.nested.\(Self.nextSerial)"
        reference = ReferenceScrollArbiter(pagingAxis: .horizontal, coordinateSpaceName: coordinateSpaceName)
    }

    /// At least one inner is registered; the outer asks only then (an outer without inners behaves as today).
    var hasParticipants: Bool { !tokens.isEmpty }
    /// False while the outer cannot take a swipe (scroll disabled, no axis): its inners behave as if alone (no ask,
    /// tracking from touch-down: `PanEnvironment.hasArbiter` reads this), and an ask that still arrives is answered
    /// `.participant` without a sequence, a decision or a log entry.
    var isArbitrating: Bool { container?.canTakeSwipe ?? true }
    var isSequenceActive: Bool { reference.isSequenceActive }
    /// The decided owner; `.container` once the container took a swipe its participant declined (the reference keeps
    /// its own cached answer).
    var currentOwner: ScrollOwner? { revived ? .container : reference.currentOwner }
    /// Every call of the current or last sequence (cleared when a sequence begins).
    var log: [ScrollArbitrationLogEntry] { reference.log }

    // MARK: ScrollArbiter (participant side)

    func register(_ participant: any ScrollArbitrationParticipant, frame: CGRect) -> ScrollArbitrationToken {
        let token = reference.register(participant, frame: frame)
        tokens.insert(token)
        frames[token] = frame
        nextOrder += 1
        participants[token] = WeakParticipant(value: participant, order: nextOrder)
        return token
    }

    func update(_ token: ScrollArbitrationToken, frame: CGRect) {
        if tokens.contains(token) { frames[token] = frame }
        // A declined participant's frame reaches the reference when the sequence ends.
        guard !declined.contains(token) else { return }
        reference.update(token, frame: frame)
    }

    func unregister(_ token: ScrollArbitrationToken) {
        tokens.remove(token)
        frames[token] = nil
        participants[token] = nil
        declined.remove(token)
        reference.unregister(token)
    }

    /// The registered inner `ZTronScrollView` with the smallest frame containing `point` (this arbiter's content space), with
    /// that frame; declined ones included. On equal areas the latest registered wins. Read by the control claim's axis walk
    /// at a touch-down (item 47, D101), never per frame; other participants (public registrations) are skipped.
    func inner(at point: CGPoint) -> (coordinator: PanCoordinator, frame: CGRect)? {
        var best: (coordinator: PanCoordinator, frame: CGRect, key: (CGFloat, Int))?
        for (token, frame) in frames where frame.contains(point) {
            guard let entry = participants[token],
                  let coordinator = (entry.value as? ArbitrationParticipant)?.coordinator else { continue }
            let key = (frame.width * frame.height, -entry.order)
            if let best, best.key < key { continue }
            best = (coordinator, frame, key)
        }
        return best.map { ($0.coordinator, $0.frame) }
    }

    func owner(ofDragFrom start: CGPoint, translation: CGSize, touchCount: Int,
               participant: ScrollArbitrationToken) -> ScrollOwner {
        // Rule 6 must not hand a swipe to a container that ignores it (see `isArbitrating`).
        guard isArbitrating else { return .participant }
        let asking = participants[participant]?.value
        // A ZTron inner's heading is the finger's translation on the SwiftUI path only; a foreign participant's is its own
        // (UIKit's translation lacks the hysteresis): the angle alone decides for those.
        let coordinator = (asking as? ArbitrationParticipant)?.coordinator
        prepare(translation, participant: asking, isTranslation: coordinator?.sequenceAsksWithTranslation ?? false)
        return reference.owner(ofDragFrom: start, translation: translation, touchCount: touchCount, participant: participant)
    }

    // MARK: Container side

    /// The outer's own question, through the same rules and cache. `start` is in the outer's content space.
    func containerOwner(ofDragFrom start: CGPoint, translation: CGSize, touchCount: Int) -> ScrollOwner {
        prepare(translation, participant: resolvedParticipant(at: start), isTranslation: container?.sequenceAsksWithTranslation ?? false)
        return reference.containerOwner(ofDragFrom: start, translation: translation, touchCount: touchCount)
    }

    /// The participant the reference resolves `point` to: the smallest live frame containing it, the latest registered on
    /// equal areas; a declined one is passed over (the reference holds `.null` for it).
    private func resolvedParticipant(at point: CGPoint) -> (any ScrollArbitrationParticipant)? {
        var best: (participant: any ScrollArbitrationParticipant, key: (CGFloat, Int))?
        for (token, frame) in frames where !declined.contains(token) && frame.contains(point) {
            guard let entry = participants[token], let participant = entry.value else { continue }
            let key = (frame.width * frame.height, -entry.order)
            if let best, best.key < key { continue }
            best = (participant, key)
        }
        return best?.participant
    }

    /// First finger down on the outer. A no-op while a sequence the outer began is active; a sequence that began lazily
    /// at an ask is superseded (an external participant cannot call `participantSequenceEnded()`, so a drag the outer's
    /// pan never recognized must not leave a stale owner for this touch).
    func beginSequence() {
        if beganLazily { endSequence() }
        beginSequence(lazily: false)
    }

    /// Last finger up on the outer. A no-op when idle.
    func endSequence() {
        guard reference.isSequenceActive else { return }
        reference.endSequence()
        beganLazily = false
        revived = false
        for token in declined { reference.update(token, frame: frames[token] ?? .null) }
        declined.removeAll()
    }

    /// The participant with `token` declined this sequence: its UIKit pan's `shouldBegin` answered false (D60 §2
    /// "Decline"). Until the sequence ends the reference sees a `.null` frame for it, so `containerOwner` resolves past
    /// it to the next participant under the point, or to `.container` when there is none, and the rules (rule 3
    /// included) never hand it a swipe it declined. If the sequence was already decided for it (the container asked
    /// first), the container takes the swipe after all. A sequence that is not active begins lazily, and ends with
    /// that participant's (`participantSequenceEnded()`). External arbiters are not told.
    func participantDeclined(_ token: ScrollArbitrationToken) {
        guard isArbitrating, tokens.contains(token), !declined.contains(token) else { return }
        if !reference.isSequenceActive { beginSequence(lazily: true) }
        declined.insert(token)
        reference.update(token, frame: .null)
        guard reference.currentOwner == .participant, decidedToken == token else { return }
        revived = true
        container?.reviveAfterParticipantDeclined()
    }

    /// The participant the active sequence was decided for: the reference keeps it private, its log records it (the
    /// log is cleared when a sequence begins, so the last deciding entry is this sequence's).
    private var decidedToken: ScrollArbitrationToken? {
        for entry in reference.log.reversed() {
            if case let .owner(_, _, _, _, _, _, resolved, _, true, _) = entry { return resolved }
        }
        return nil
    }

    /// A registered inner's own sequence ended: closes a sequence that began lazily at an ask (≤ 17 without the
    /// outer's observer); one begun by the outer's touch-down ends with the outer.
    func participantSequenceEnded() {
        if beganLazily { endSequence() }
    }

    private func beginSequence(lazily: Bool) {
        guard !reference.isSequenceActive else { return }
        reference.clearLog()
        reference.isContainerMoving = container?.isMovingForNestedArbiter ?? false
        reference.beginSequence()
        beganLazily = lazily
    }

    private func prepare(_ translation: CGSize, participant: (any ScrollArbitrationParticipant)?, isTranslation: Bool) {
        if !reference.isSequenceActive { beginSequence(lazily: true) }
        // D15 effective axes, not the declared ones: a zoomed outer whose content exceeds the viewport on an axis
        // outside `axes` pages on that axis too (rule 1 must not hand such a swipe to an inner that cannot move).
        let axes = container?.effectiveAxes ?? [.horizontal, .vertical]
        switch (axes.contains(.horizontal), axes.contains(.vertical)) {
        case (true, false), (false, true):
            let paging: Axis = axes.contains(.horizontal) ? .horizontal : .vertical
            reference.pagingAxis = paging
            // A one-axis inner's pan has a cone per OS; a two-axis one's has none (it scrolls in every direction).
            let movesAlong = Self.movesAcross(participant, paging)
            reference.directionTolerance = OffAxisRule.tolerance(
                translation: translation, pagingAxis: paging,
                innerMovesAcross: Self.movesAcross(participant, paging == .horizontal ? .vertical : .horizontal),
                isTranslation: isTranslation,
                innerCone: movesAlong ? 90 : OffAxisRule.innerCone(osMajor: ZTronDragPathSelector.osMajor))
        default:
            // Two axes: the outer follows any direction, so rule 1 is moot; the finger's dominant axis decides rule 5.
            reference.pagingAxis = abs(translation.width) >= abs(translation.height) ? .horizontal : .vertical
            reference.directionTolerance = 90
        }
    }

    /// Whether a drag along `axis` can begin `participant`'s pan, as UIKit's would begin a scroll view's (item 131):
    /// `PanCoordinator.canMoveForArbitration(along:)` for a ZTron inner; true for a foreign participant (rule 1 as the
    /// contract states it) or none. Read for both axes: across the outer's (rule 1 at all) and along it (a two-axis pan,
    /// no cone).
    private static func movesAcross(_ participant: (any ScrollArbitrationParticipant)?, _ axis: Axis) -> Bool {
        guard let coordinator = (participant as? ArbitrationParticipant)?.coordinator else { return true }
        return coordinator.canMoveForArbitration(along: axis)
    }

    /// Rule 1's tolerance for a one-axis outer (item 131, D120; SPEC S12 "Nested ZTronScrollViews"). Natively the two
    /// scroll views' pans race: each begins at the first touch sample that has moved `hysteresis` along an axis its view
    /// can scroll, in a direction within its acceptance cone (`innerCone` around its axis); the first to begin takes the
    /// touch, and a tie (both in one sample) goes to the inner view, the deeper recognizer, when its cone holds the drag.
    /// So for one decision:
    /// - an inner whose pan cannot begin across the outer's axis never takes a swipe by rule 1 (90°): rules 2–6 decide,
    ///   as when only the outer's pan can begin (a 1× zoomer in a pager, a vertical list in a vertical outer);
    /// - an inner that can, with the translation at least `hysteresis` across the axis, has begun natively, alone or in a
    ///   tie, if the drag lies in its cone: off-axis means more than `90 - innerCone` (a fast drag's first sample);
    /// - otherwise neither pan has begun, and the one that will is the one whose axis the drag is closer to (45°; a
    ///   drag at exactly 45° crosses both in one sample, a tie, the inner's: `boundary` minus `tieMargin`, as rule 1 needs
    ///   more than its tolerance). The angle alone also decides for a heading that is not the finger's translation
    ///   (`isTranslation` false: D60's UIKit pan, the sheet proxy, a foreign participant).
    enum OffAxisRule {
        /// UIScrollView's pan hysteresis along an axis (`PanSession.hysteresis`).
        static let hysteresis: CGFloat = 10
        /// The static boundary, degrees from the outer's axis.
        static let boundary: Double = 45
        /// How far below `boundary` the static tolerance sits, so that 45° itself is off-axis (rule 1 adds a 1e-9° slack).
        static let tieMargin: Double = 1e-6

        static func tolerance(translation: CGSize, pagingAxis: Axis, innerMovesAcross: Bool, isTranslation: Bool,
                              innerCone: Double) -> Double {
            guard innerMovesAcross else { return 90 }
            let across = pagingAxis == .horizontal ? translation.height : translation.width
            if isTranslation, across.magnitude >= hysteresis { return min(boundary, max(0, 90 - innerCone)) }
            return boundary - tieMargin
        }

        /// The half-angle, in degrees, of a one-axis `UIScrollView` pan's acceptance cone around its axis (an inner that also
        /// moves along the outer's axis scrolls in every direction: 90), per OS. 27.0 gives a vertical list a tie 56° off its
        /// axis and the pager one 60° off it (ITEM131-s1, first samples of fast drags), as a lone one-axis view scrolls at 56°
        /// and fails from 62° (ITEM132-s1, D121's `PanSession.offAxisCutoff`, the same 60°); 17.5 / 18.5 / 26.5 give the list
        /// every tie measured (to 75° off its axis) and lone views scroll to 80°: no cone. Later OSes take 27.0's until a
        /// newer runtime is measured; 15 / 16 are unmeasured and take 17.5's.
        static func innerCone(osMajor: Int) -> Double { osMajor >= 27 ? 60 : 90 }
    }
}
