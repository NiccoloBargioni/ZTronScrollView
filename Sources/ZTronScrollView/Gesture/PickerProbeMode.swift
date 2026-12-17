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

    /// Wheels keep their drags: the coordinator's decline switch, the probe and the hub join read this.
    var absorbs: Bool { self != .off }
}

/// The unset state's meaning, per process. `false` in every build (D88: nothing unless the app asks) until the user flips the
/// default (PICKER-default-on.md §5, stage S3). DEBUG `-ZTronPickerProbeDefault on` turns it on, to measure the flip (stage S2).
enum PickerProbeDefault {
    /// Read once.
    static let unsetMeansOn = isOn(arguments: ProcessInfo.processInfo.arguments)

    static func isOn(arguments: [String]) -> Bool {
        #if DEBUG
        if let i = arguments.firstIndex(of: "-ZTronPickerProbeDefault"), i + 1 < arguments.count {
            return arguments[i + 1] == "on"
        }
        #endif
        return false
    }
}
