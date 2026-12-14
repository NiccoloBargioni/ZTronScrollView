import Combine
import Foundation

// Which drag code a `ZTronScrollView` runs (D60 §3, D87, D95). Pure apart from the latch box's DEBUG log: no UIKit and no
// `#if` around the types, so `UIKitPanPathTests` covers it on every OS. The sheet decision is S2's `SheetPathSelector`
// (the only sheet attribution, D95); this file adds D60's N arm after it.

/// The path a view's drags take for the next sequence.
enum ZTronDragPath: Equatable, Sendable {
    /// `ztronScrollYieldsToSheet(true)`: inert to drags (SHEET-s2).
    case yielding
    /// D87's proxy `UIScrollView`. Until SHEET S3 builds the shell this runs today's SwiftUI path unchanged (D95), and
    /// `SheetProxyGate.isLive` keeps the selector from returning it at all.
    case sheetProxy(SheetProxyRoute)
    /// D60's N: the UIKit pan and the D31 observer, SwiftUI's pan and observer disabled.
    case uikitPan
    /// Today's code.
    case swiftUI

    /// The UIKit pan and its D31 observer are live.
    var usesUIKitPan: Bool { self == .uikitPan }

    /// D87's proxy is the drag source (S3 step 6): SwiftUI's pan and observer are disabled, and the sheet proxy's entries
    /// (`PanCoordinator.proxyBegin` …) carry the drag. The D31 observer on 15-16 still feeds the pinch.
    var usesSheetProxy: Bool {
        if case .sheetProxy = self { return true }
        return false
    }
}

struct ZTronDragPathInput: Equatable, Sendable {
    /// S2's inputs: the yield, the latched set, the sheet attribution (unresolved until S3 resolves it).
    var sheet = SheetPathInput()
    /// The app was built with the iOS 26 SDK or later and runs on iOS 26+ (`#if compiler(>=6.2)`, `#available(iOS 26, *)`).
    var nativePageSupported = false
    /// The detector leaf reports `bounds(of: .scrollView(axis: .vertical)) != nil` (U1 Q4, C7).
    var inNativeVerticalScrollView = false
}

enum ZTronDragPathSelector {
    /// First match wins (D60 §3 "Per sequence"): S2's yield, then S2's sheet proxy, then N, else today's path.
    static func select(_ i: ZTronDragPathInput) -> ZTronDragPath {
        switch SheetPathSelector.select(i.sheet) {
        case .yielding: return .yielding
        case let .proxy(route): return .sheetProxy(route)
        case .today: break
        }
        return nativePageHolds(i) ? .uikitPan : .swiftUI
    }

    /// N holds (§3): the view opted in, its OS and SDK can run N, and it sits in SwiftUI's vertical `ScrollView`.
    static func nativePageHolds(_ i: ZTronDragPathInput) -> Bool {
        i.sheet.scenarios.contains(.inNativeScrollView) && i.nativePageSupported && i.inNativeVerticalScrollView
    }

    /// N's OS and SDK gate (§3): built with the iOS 26 SDK or later (D47 is gated by the linked SDK) and running on 26+.
    static var nativePageSupported: Bool {
        #if compiler(>=6.2)
        if #available(iOS 26, *) { return true }
        #endif
        return false
    }

    /// `ProcessInfo`'s major OS version, for the cones and S2's input.
    static let osMajor = ProcessInfo.processInfo.operatingSystemVersion.majorVersion

    /// The control claim (item 47, B2; SPEC S2 amendment 2026-11-16) is built in a view that opted into
    /// `.inNativeScrollView` with `controlDrags: .control`, where N cannot run, when no `ZTronScrollView` encloses it.
    /// Constant per view: the set and the option are latched, the gate is static, the tree position fixed per identity.
    static func claimsControls(scenarios: ZTronUIKitPan, controlDrags: ZTronControlDrags, nativePageSupported: Bool,
                               outermost: Bool) -> Bool {
        scenarios.contains(.inNativeScrollView) && controlDrags == .control && !nativePageSupported && outermost
    }

    /// The acceptance cones (§2): keyed on whether N holds, not on which scenario picked the path. Later OSes use 27.0's
    /// values until a newer runtime is swept (R10).
    static func cones(nativePageHolds: Bool, osMajor: Int) -> UIKitPanCones {
        guard nativePageHolds else { return .standard }
        return osMajor >= 27 ? .nativePage27 : .nativePage26
    }
}

/// D60's per-view latch of `ztronScrollUIKitPan(_:)` plus the N detector's live answer. A plain reference kept in
/// `@State`: latching stores no published value, so it triggers no update and no second body. `objectWillChange` fires
/// only when the detector flips, and only the adapter observes it (C-8: the content's body never re-runs).
final class ZTronDragPathState: ObservableObject, @unchecked Sendable {
    private(set) var latched: ZTronUIKitPan?
    private(set) var inNativeVerticalScrollView = false
    /// The view's `UIKitPanShell` once it latched N (UIKit type, kept opaque here; `shell(for:)` makes it).
    var uikitShell: AnyObject?
    /// The view's `SheetProxyBinding` (S3 step 6; UIKit type, kept opaque here; `sheetBinding(for:)` makes it, only while the
    /// proxy's gate is live and the view opted into `.inSheet`).
    var sheetProxy: AnyObject?
    #if DEBUG
    private var loggedChange = false
    #endif

    /// The set read at the view's first body; later values are ignored (a DEBUG log says so once).
    @MainActor func latch(_ environment: ZTronUIKitPan) -> ZTronUIKitPan {
        guard let latched else {
            latched = environment
            return environment
        }
        #if DEBUG
        if environment != latched, !loggedChange {
            loggedChange = true
            ZTronRenderCounters.increment("uikitpan.latchIgnored")
            NSLog("ZTronScrollView: ztronScrollUIKitPan changed after this view appeared; it keeps its first set (D60 latch)")
        }
        #endif
        return latched
    }

    private(set) var latchedControlDrags: ZTronControlDrags?

    /// `ztronScrollUIKitPan(_:controlDrags:)`'s option, latched with the set (read at the view's first body).
    @MainActor func latchControlDrags(_ environment: ZTronControlDrags) -> ZTronControlDrags {
        guard let latchedControlDrags else {
            latchedControlDrags = environment
            return environment
        }
        return latchedControlDrags
    }

    private(set) var latchedHeaderSwallows: Bool?

    /// `ztronScrollHeaderSwallowsSheetDrag(_:)`, latched at the view's first body beside the control-drag option (D94: read
    /// once per view when it enters a sheet; the first body wins).
    @MainActor @discardableResult func latchHeaderSwallows(_ environment: Bool) -> Bool {
        guard let latchedHeaderSwallows else {
            latchedHeaderSwallows = environment
            return environment
        }
        return latchedHeaderSwallows
    }

    /// The sheet attribution's outcome for the path selector (D87, step 1's published box). Written by the scene walk once
    /// the shell resolves it (step 5); read by the adapter's body only.
    private(set) var sheetAttribution = SheetAttribution.Outcome.unresolved

    /// Publishes only on a flip, so only the adapter's body re-runs and never the content's (C-8).
    func setSheetAttribution(_ value: SheetAttribution.Outcome) {
        guard value != sheetAttribution else { return }
        objectWillChange.send()
        sheetAttribution = value
    }

    /// The detector leaf's report; publishes only on a flip.
    func setInNativeVerticalScrollView(_ value: Bool) {
        guard value != inNativeVerticalScrollView else { return }
        objectWillChange.send()
        inNativeVerticalScrollView = value
    }
}
