#if canImport(UIKit) && os(iOS)
import Testing
@testable import ZTronScrollView

// The control claim's and D88's probe route's process-wide test hooks (`ControlClaimRoutePolicy.override`,
// `ViewWindowFinder.sceneSource`, `ZTronWindowRootPolicy.override`, `ZTronWindowRegistry`) take a different value per suite,
// set in the suite's `init()`. A synchronous test body is atomic (`pump` runs no other suite's main-actor job), but Swift
// Testing suspends between a suite's `init()` and the test body, and runs suites in parallel. So another suite's `init()`
// can flip the hooks in between (18.5, D103: `ControlClaimRouteTests` set `.sheetCheck` between `ControlClaimShellTests`'
// `.anchor` and its body, which then built route A's leaf instead of the anchor).
//
// `.claimHooks` runs the suites that carry it one at a time, and after each one puts the hooks back: no override, no
// candidate window yet (`{ [] }`: the routes wait; the unit tests' process is not an app, so since PICKER-s4 S1 the library's
// own scene source answers nil there, which would take the anchor, where it used to trap on `UIApplication.shared`), an empty
// window registry, D88's unset state as the process reads it (`PickerProbeDefault.override`, PICKER-s4 S1b) and no probe
// recognizer (`PickerProbeRegistry`).

/// FIFO mutual exclusion across suites, held for a whole suite.
actor ClaimHooksGate {
    static let shared = ClaimHooksGate()
    private var busy = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func acquire() async {
        guard busy else {
            busy = true
            return
        }
        await withCheckedContinuation { waiting.append($0) }
    }

    func release() {
        if waiting.isEmpty {
            busy = false
        } else {
            waiting.removeFirst().resume()
        }
    }
}

/// A non-recursive suite trait: Swift Testing provides its scope once, around the whole suite.
struct ClaimHooksTrait: SuiteTrait, TestScoping {
    func provideScope(for test: Test, testCase: Test.Case?,
                      performing function: @Sendable () async throws -> Void) async throws {
        await ClaimHooksGate.shared.acquire()
        do {
            try await function()
        } catch {
            await Self.restore()
            await ClaimHooksGate.shared.release()
            throw error
        }
        await Self.restore()
        await ClaimHooksGate.shared.release()
    }

    @MainActor static func restore() {
        ControlClaimRoutePolicy.override = nil
        ZTronWindowRootPolicy.override = nil
        ViewWindowFinder.sceneSource = { [] }
        ZTronWindowRegistry.reset()
        PickerProbeDefault.override = nil
        PickerProbeRegistry.reset()
        SliderRouteRegistry.reset()
        SliderRouteRegistry.holdInterval = SliderRouteCore.holdInterval
    }
}

/// Opens the sheet proxy's gate for the suite's task only (`SheetProxyGate.testOverride`, a task-local): no suite running in parallel
/// reads it open, and nothing is left to restore.
struct SheetGateTrait: SuiteTrait, TestScoping {
    func provideScope(for test: Test, testCase: Test.Case?,
                      performing function: @Sendable () async throws -> Void) async throws {
        try await SheetProxyGate.$testOverride.withValue(true) { try await function() }
    }
}

extension Trait where Self == SheetGateTrait {
    /// The gate is open for every test of the suite (`SheetProxyGate.$testOverride.withValue(false)` closes it for a part).
    static var sheetGate: Self { Self() }
}

extension Trait where Self == ClaimHooksTrait {
    /// The suite runs alone among the suites that set the claim's and the probe's hooks, and the hooks are put back after it.
    static var claimHooks: Self { Self() }
}
#endif
