#if canImport(UIKit) && os(iOS)
import UIKit

// D88's picker probe on 17+ (PICKER-s4 S1b; design docs/design/PICKER-default-on.md §4, gap 5 of §3): one passive recognizer
// per window, shared by every `ZTronScrollView` of the window on the SwiftUI path whose modifier is not off. Each view finds
// its own window (`PickerProbeRoute`) and its route joins it here (the route is the member, PICKER-s4 fix round); the window's
// first member installs the recognizer and its last removes it. A report goes to every live member of the window: safe,
// because a view reads a report only through its own drag samples (docs/design/PICKER-decline.md §2). Views with an observer
// of their own (15-16's D31, D60's UIKit pan) report through it and never join; their anchor tells the tree its window.

/// What a picker probe recognizer tells at a sequence's first finger down: D31's coordinator, or a window's members.
@MainActor protocol PickerProbeSink: AnyObject {
    func touchSequenceBegan(onPicker: Bool)
}

extension PanCoordinator: PickerProbeSink {}

@MainActor
enum PickerProbeRegistry {
    private final class Member {
        weak var sink: (any PickerProbeSink)?
        init(_ sink: any PickerProbeSink) { self.sink = sink }
    }

    /// One window: its recognizer, which reports to the entry, and the entry's members.
    private final class Entry: PickerProbeSink {
        weak var window: UIWindow?
        var members: [Member] = []
        private(set) lazy var recognizer = UIKitTouchObserverRecognizer(probeFor: self)

        init(_ window: UIWindow) { self.window = window }

        /// Every live member hears it; the members that went away are dropped.
        func touchSequenceBegan(onPicker: Bool) {
            members.removeAll { $0.sink == nil }
            for member in members { member.sink?.touchSequenceBegan(onPicker: onPicker) }
        }
    }

    private static var entries: [Entry] = []

    /// `member` hears `window`'s recognizer, which the window's first member installs. A member of another window moves.
    static func join(_ member: any PickerProbeSink, _ window: UIWindow) {
        guard !members(on: window).contains(where: { $0 === member }) else { return }
        leave(member)
        let entry = entries.first { $0.window === window } ?? install(on: window)
        entry.members.append(Member(member))
    }

    /// `member` hears no window. A window whose last live member left loses its recognizer.
    static func leave(_ member: any PickerProbeSink) {
        for entry in entries { entry.members.removeAll { $0.sink == nil || $0.sink === member } }
        for entry in entries where entry.members.isEmpty { entry.recognizer.install(on: nil) }
        entries.removeAll { $0.members.isEmpty }
    }

    /// The live members of `window`'s recognizer (none: no recognizer).
    static func members(on window: UIWindow) -> [any PickerProbeSink] {
        entries.first { $0.window === window }?.members.compactMap(\.sink) ?? []
    }

    /// The unit tests' clean slate: every recognizer uninstalled.
    static func reset() {
        for entry in entries { entry.recognizer.install(on: nil) }
        entries = []
    }

    private static func install(on window: UIWindow) -> Entry {
        let entry = Entry(window)
        entry.recognizer.install(on: window)
        entries.append(entry)
        return entry
    }
}
#endif
