import Foundation

/// What a view's picker probe does (PICKER-s4 S1, design docs/design/PICKER-default-on.md §4), from its `PickerAbsorbSetting`
/// and the process's meaning of the unset state. Pure.
enum PickerProbeMode: Equatable, Sendable {
    /// Nothing installed, and a report never declines (D88 off).
    case off
    /// The unset state once the default is on: the probe only where the window is found without a UIKit view, else none
    /// (no app, an extension that has seen no window, windows that cannot be told apart).
    case onNoAnchor
    /// The app asked (`ztronScrollPickersAbsorbDrags(true)`): the probe, with the anchor where the window cannot be told.
    case on

    static func resolve(_ setting: PickerAbsorbSetting, unsetMeansOn: Bool) -> PickerProbeMode {
        switch setting {
        case .on: return .on
        case .off: return .off
        case .unset: return unsetMeansOn ? .onNoAnchor : .off
        }
    }

    /// Wheels keep their drags: the coordinator's decline switch and the probe read this.
    var absorbs: Bool { self != .off }

    /// Where the probe goes when its view's window cannot be told without a UIKit view (PICKER-s4 S1b). Only `.on` falls
    /// back: to the view's own anchor at the top of a tree, to the window its tree found inside another ZTron view.
    func fallback(enclosed: Bool) -> PickerProbeFallback {
        guard self == .on else { return .none }
        return enclosed ? .enclosingWindow : .anchor
    }
}

/// `PickerProbeMode.fallback(enclosed:)`'s answers (design docs/design/PICKER-default-on.md §4).
enum PickerProbeFallback: Equatable, Sendable {
    /// A zero-size anchor in the view's background learns its window (the app asked, and no ZTron view encloses this one).
    case anchor
    /// The window another view of the tree joined (`PickerProbeScope`): an anchor inside another ZTron view breaks that
    /// view's drags (docs/design/PICKER-decline.md §5.1).
    case enclosingWindow
    /// No probe: the view behaves as with the modifier off (`.onNoAnchor`: no UIKit view is ever built for it).
    case none
}

/// The unset state's meaning, per process. `false` in every build (D88: nothing unless the app asks) until the user flips the
/// default (PICKER-default-on.md §5, stage S3). DEBUG `-ZTronPickerProbeDefault on` turns it on, to measure the flip (stage S2).
enum PickerProbeDefault {
    /// Read once.
    static let unsetMeansOn = isOn(arguments: ProcessInfo.processInfo.arguments)
    /// The unit tests' seam (`.claimHooks` puts it back to nil).
    @MainActor static var override: Bool?
    /// What the pan adapter reads.
    @MainActor static var current: Bool { override ?? unsetMeansOn }

    static func isOn(arguments: [String]) -> Bool {
        #if DEBUG
        if let i = arguments.firstIndex(of: "-ZTronPickerProbeDefault"), i + 1 < arguments.count {
            return arguments[i + 1] == "on"
        }
        #endif
        return false
    }
}
