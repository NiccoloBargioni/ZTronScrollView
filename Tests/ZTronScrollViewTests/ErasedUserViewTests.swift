import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// The user views the library stores type-erased (`AnyView`) run their bodies only when their own inputs change (SPEC S4,
// D41: `EquatableView` inside `AnyView` does not gate a body, so the library cannot leave that to SwiftUI). Sites in
// Sources: the custom refresh indicator (`RefresherSpec.indicator`, member and twin), here; the content-integral overlay,
// in `ContentOverlayTests.parentReevaluationDoesNotRunInputFreeOverlayBodies`.

@MainActor
private enum IndicatorBodies {
    static var runs = 0
}

/// Input-free.
private struct PlainIndicator: View {
    var body: some View { IndicatorBodies.runs += 1; return Color.green }
}

/// A new reference on every call of the user's closure, yet `==` says equal: only `==` can tell it is unchanged.
private struct EquatableIndicator: View, Equatable {
    let ref: OverlayRef
    nonisolated static func == (l: EquatableIndicator, r: EquatableIndicator) -> Bool { true }
    var body: some View { IndicatorBodies.runs += 1; return Color.yellow }
}

/// The SPEC S9 shape `refreshView: { MyLoader($0) }`: holds the binding and reads the mode.
private struct BindingIndicator: View {
    @Binding var refresh: ZTronRefreshState
    var body: some View {
        IndicatorBodies.runs += 1
        return Color.orange.opacity(refresh.mode == .refreshing ? 1 : 0.5)
    }
}

/// `BindingIndicator` once more, one type per `Tag`: a view type SwiftUI has not compared yet.
private struct FirstSeenBindingIndicator<Tag>: View {
    @Binding var refresh: ZTronRefreshState
    var body: some View {
        IndicatorBodies.runs += 1
        return Color.orange.opacity(refresh.mode == .refreshing ? 1 : 0.5)
    }
}

/// One tag per case of `aParentReevaluationDoesNotRunAFirstSeenBindingHolder`.
private enum FirstSeen {
    enum PreferredMember {}
    enum PreferredTwin {}
    enum ForcedMember {}
    enum ForcedTwin {}
}

/// `IndicatorParent` for the binding kinds, holding `FirstSeenBindingIndicator<Tag>`.
private struct FirstSeenParent<Tag>: View {
    @ObservedObject var model: LabelModel
    let state: ZTronScrollState
    let twin: Bool

    var body: some View {
        scroll.accessibilityLabel(model.label)
    }

    @ViewBuilder private var scroll: some View {
        let label = model.label
        let view = ZTronScrollView(.vertical, state: state) { Color.red.frame(width: 200, height: 1000) }
        if twin {
            view.ztronRefresher(refreshView: { let _ = label; FirstSeenBindingIndicator<Tag>(refresh: $0) }) { }
        } else {
            view.refresher(refreshView: { let _ = label; FirstSeenBindingIndicator<Tag>(refresh: $0) }) { }
        }
    }
}

/// Which user view, declared by the member or by the environment twin.
enum ErasedIndicatorCase: String, CaseIterable, CustomStringConvertible, Sendable {
    case memberPlain, memberEquatable, memberBinding, twinPlain, twinEquatable, twinBinding
    var description: String { rawValue }
}

/// A parent re-evaluation that changes nothing about the indicator view, yet hands the library new closures: they capture
/// the parent's label without using it (on 27.0 SwiftUI skips a child whose closures capture the same values).
private struct IndicatorParent: View {
    @ObservedObject var model: LabelModel
    let state: ZTronScrollState
    let kind: ErasedIndicatorCase

    var body: some View {
        scroll.accessibilityLabel(model.label)
    }

    @ViewBuilder private var scroll: some View {
        let label = model.label
        let view = ZTronScrollView(.vertical, state: state) { Color.red.frame(width: 200, height: 1000) }
        switch kind {
        case .memberPlain: view.refresher(refreshView: { _ in let _ = label; PlainIndicator() }) { }
        case .memberEquatable: view.refresher(refreshView: { _ in let _ = label; EquatableIndicator(ref: OverlayRef()) }) { }
        case .memberBinding: view.refresher(refreshView: { let _ = label; BindingIndicator(refresh: $0) }) { }
        case .twinPlain: view.ztronRefresher(refreshView: { _ in let _ = label; PlainIndicator() }) { }
        case .twinEquatable: view.ztronRefresher(refreshView: { _ in let _ = label; EquatableIndicator(ref: OverlayRef()) }) { }
        case .twinBinding: view.ztronRefresher(refreshView: { let _ = label; BindingIndicator(refresh: $0) }) { }
        }
    }
}

@MainActor
@Suite(.serialized)
struct ErasedUserViewTests {
    /// Hosts the parent and begins a refresh, so the custom indicator is drawn (and stays: no action runs).
    private func refreshing(_ path: OSPath, _ kind: ErasedIndicatorCase, model: LabelModel) -> (ZTronScrollState, UIWindow) {
        let s = makeState(path)
        IndicatorBodies.runs = 0
        let w = withOSPath(path) { host(IndicatorParent(model: model, state: s, kind: kind)) }
        pump(0.3)
        s.beginRefreshing()
        pump(0.3)
        #expect(s.refresh?.states[.top]?.mode == .refreshing && s.refreshHoldInset.top > 0, "refreshing, hold open")
        #expect(IndicatorBodies.runs >= 1, "the custom indicator drew")
        return (s, w)
    }

    /// The container re-evaluates (new declarations, new closures) and the indicator calls the user's closure again.
    /// A binding holder gets the very same binding while the state is unchanged (D43); the next test covers the case
    /// where that matters most.
    @Test(arguments: OSPath.allCases, ErasedIndicatorCase.allCases)
    func aParentReevaluationDoesNotRunTheCustomIndicatorBody(path: OSPath, kind: ErasedIndicatorCase) {
        let model = LabelModel()
        let (s, w) = refreshing(path, kind, model: model)
        let refresh = s.refresh?.states[.top]
        IndicatorBodies.runs = 0
        ZTronRenderCounters.reset()
        for label in ["b", "c", "d"] {
            withOSPath(path) { model.label = label; pump(0.2) }
        }
        #expect(ZTronRenderCounters.value("refresh.indicator.body") >= 3, "the user's closure ran again")
        #expect(s.refresh?.states[.top] == refresh, "the refresh state did not change")
        #expect(IndicatorBodies.runs == 0)
        unhost(w)
    }

    /// A binding holder of a view type SwiftUI has only just met, one type per case. Measured with a binding built anew on
    /// each evaluation (ERASE-s2): such a holder re-ran on parent evaluations (27.0 preferred 10 of 12 cases, forced 2 of
    /// 12; 17.5 preferred 1 of 6), while a holder of a type compared for a while did not. The same binding over a state
    /// with padding inside still re-ran; the same binding over a padding-free state did not (D43). Only the first
    /// iteration of a test process meets the types first.
    @Test(arguments: OSPath.allCases, [ErasedIndicatorCase.memberBinding, .twinBinding])
    func aParentReevaluationDoesNotRunAFirstSeenBindingHolder(path: OSPath, kind: ErasedIndicatorCase) {
        let model = LabelModel()
        let s = makeState(path)
        let twin = kind == .twinBinding
        func parent<Tag>(_: Tag.Type) -> UIWindow { host(FirstSeenParent<Tag>(model: model, state: s, twin: twin)) }
        IndicatorBodies.runs = 0
        let w = withOSPath(path) {
            switch (path, twin) {
            case (.preferred, false): parent(FirstSeen.PreferredMember.self)
            case (.preferred, true): parent(FirstSeen.PreferredTwin.self)
            case (.forcedFallback, false): parent(FirstSeen.ForcedMember.self)
            case (.forcedFallback, true): parent(FirstSeen.ForcedTwin.self)
            }
        }
        pump(0.3)
        s.beginRefreshing()
        var frames = 0
        while IndicatorBodies.runs == 0, frames < 50 { pump(0.02); frames += 1 }    // the indicator's first frame, no more
        #expect(IndicatorBodies.runs >= 1, "the custom indicator drew")
        let refresh = s.refresh?.states[.top]
        IndicatorBodies.runs = 0
        ZTronRenderCounters.reset()
        for label in ["b", "c"] {
            withOSPath(path) { model.label = label; pump(0.2) }
        }
        #expect(ZTronRenderCounters.value("refresh.indicator.body") >= 2, "the user's closure ran again")
        #expect(s.refresh?.states[.top] == refresh, "the refresh state did not change")
        #expect(IndicatorBodies.runs == 0)
        unhost(w)
    }

    /// The indicator's leaf re-evaluates on every offset frame (a pull, a scroll while refreshing, the hold's reveal) and
    /// hands SwiftUI the view built by the last indicator evaluation; the refresh state stays the same while refreshing.
    @Test(arguments: OSPath.allCases, ErasedIndicatorCase.allCases)
    func aLeafReevaluationDoesNotRunTheCustomIndicatorBody(path: OSPath, kind: ErasedIndicatorCase) {
        let model = LabelModel()
        let (s, w) = refreshing(path, kind, model: model)
        let refresh = s.refresh?.states[.top]
        let rest = s.contentOffset
        IndicatorBodies.runs = 0
        ZTronRenderCounters.reset()
        for dy: CGFloat in [10, 20, 5] {
            s.setContentOffset(CGPoint(x: rest.x, y: rest.y + dy), animated: false)
            pump(0.1)
        }
        #expect(ZTronRenderCounters.value("refresh.leaf") >= 3, "the leaf followed the offset")
        #expect(ZTronRenderCounters.value("refresh.host.body") == 0, "no parent work")
        #expect(ZTronRenderCounters.value("refresh.indicator.body") == 0, "the user's closure is not called per frame")
        #expect(s.refresh?.states[.top] == refresh, "the refresh state did not change")
        #expect(IndicatorBodies.runs == 0)
        unhost(w)
    }

    /// The stable binding is still live: a state change runs the holder's body, and its writes begin / end the refresh.
    @Test(arguments: OSPath.allCases, [ErasedIndicatorCase.memberBinding, .twinBinding])
    func theBindingFollowsTheStateAndItsWritesBeginAndEnd(path: OSPath, kind: ErasedIndicatorCase) {
        let model = LabelModel()
        let (s, w) = refreshing(path, kind, model: model)
        let coordinator = try! #require(s.refresh)
        let binding = coordinator.indicatorBinding(.top)
        #expect(binding.wrappedValue == coordinator.states[.top])
        IndicatorBodies.runs = 0
        binding.wrappedValue.mode = .notRefreshing
        pump(0.5)                                                   // the minimum visible time (0.5 s) runs out first
        #expect(coordinator.states[.top]?.mode == .notRefreshing, "a write of .notRefreshing ends the refresh")
        #expect(IndicatorBodies.runs >= 1, "the holder ran with the new state while going back")
        pump(1)
        coordinator.indicatorBinding(.top).wrappedValue.mode = .refreshing
        pump(0.3)
        #expect(coordinator.states[.top]?.mode == .refreshing && s.refreshHoldInset.top > 0, "a write of .refreshing begins one")
        let other = coordinator.indicatorBinding(.top)
        other.wrappedValue.dragPosition = 0.2
        #expect(coordinator.states[.top]?.dragPosition == 1, "other fields are read-only")
        unhost(w)
    }
}
