import SwiftUI

// Every user view the library stores type-erased goes through here (SPEC S4, D41, D42): the content-integral overlays and
// the custom refresh indicators. SwiftUI diffs a new `AnyView` against the old one by the wrapped view's fields, so an
// input-free view keeps its body, but `EquatableView` inside `AnyView` does not gate one: measured in M6b L1 (17.5, 27.0;
// on 27.0 even a bare `EquatableView` did not) and again for the refresh indicators (ERASE-s1). An `Equatable` user view
// holding a fresh reference (a model, a closure) would run its body on every evaluation of its parent. The library compares
// such values itself and hands SwiftUI the very same `AnyView` while they are equal, which SwiftUI does not diff at all.

/// A user view erased once, with its `==` when its type is `Equatable` (detected at the call, so the public API keeps one
/// overload per name: a `Text`, an `Image` or a `Color`, all `Equatable`, take this path too).
struct ErasedUserView {
    var view: AnyView
    var equality: ErasedViewEquality?

    init<V: View>(_ view: V) {
        self.init(view: AnyView(view), equality: ErasedViewEquality.make(view))
    }

    /// `view` may wrap the user's view in a library root; `equality` is the user's view's own.
    init(view: AnyView, equality: ErasedViewEquality?) {
        self.view = view
        self.equality = equality
    }
}

/// The `==` of an `Equatable` user view, type-erased.
struct ErasedViewEquality {
    let value: Any
    let isEqual: (Any) -> Bool

    init<V: Equatable>(_ value: V) {
        self.value = value
        self.isEqual = { ($0 as? V) == value }
    }

    /// The `==` of `view` when its type is `Equatable`, else `nil`.
    static func make<V>(_ view: V) -> ErasedViewEquality? {
        guard let equatable = view as? any Equatable else { return nil }
        return opened(equatable)
    }

    private static func opened<E: Equatable>(_ value: E) -> ErasedViewEquality { ErasedViewEquality(value) }
}

/// Per key, the `Equatable` user view last shown and its `AnyView`. Never publishes (a `@StateObject` holds it once per
/// identity).
@MainActor
final class ErasedViewCache: ObservableObject {
    private var entries: [AnyHashable: (value: Any, view: AnyView)] = [:]

    /// What to hand SwiftUI for `key`: the `AnyView` already shown when `erased` is `Equatable` and `==` to the view shown
    /// (which stays the remembered value, as `EquatableView` keeps the old one), else `erased.view`.
    func stable(_ key: AnyHashable, _ erased: ErasedUserView) -> AnyView {
        guard let equality = erased.equality else {
            entries[key] = nil
            return erased.view
        }
        if let kept = entries[key], equality.isEqual(kept.value) { return kept.view }
        entries[key] = (equality.value, erased.view)
        return erased.view
    }

    /// Forgets every key not in `keys`.
    func retain(_ keys: Set<AnyHashable>) {
        entries = entries.filter { keys.contains($0.key) }
    }
}
