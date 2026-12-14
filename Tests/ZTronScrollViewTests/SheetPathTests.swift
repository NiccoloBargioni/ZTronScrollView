import SwiftUI
import Testing
@testable import ZTronScrollView

/// The sheet path's selection and its opt-out (D87 §4, §12 Q2: `ztronScrollUIKitPan(_:)` with `.inSheet` in its default
/// set). Pure.
@Suite struct SheetPathTests {
    static func input(_ change: (inout SheetPathInput) -> Void = { _ in }) -> SheetPathInput {
        var i = SheetPathInput()
        i.gateOpen = true
        i.attribution = .sheet
        change(&i)
        return i
    }

    @Test func onByDefaultInASheet() {
        #expect(SheetPathInput().scenarios == [.inSheet])
        #expect(SheetPathSelector.select(Self.input()) == .proxy(.hit))
    }

    @Test func theYieldWinsOverEverything() {
        #expect(SheetPathSelector.select(Self.input { $0.yieldsToSheet = true }) == .yielding)
        #expect(SheetPathSelector.select(Self.input { $0.yieldsToSheet = true; $0.scenarios = [] }) == .yielding)
        #expect(SheetPathSelector.select(Self.input { $0.yieldsToSheet = true; $0.attribution = .outside }) == .yielding)
    }

    @Test func theOptOutKeepsTodaysPath() {
        #expect(SheetPathSelector.select(Self.input { $0.scenarios = [] }) == .today)
    }

    @Test(arguments: [SheetAttribution.Outcome.outside, .dismissing, .unresolved])
    func onlyASheetTakesTheProxy(outcome: SheetAttribution.Outcome) {
        #expect(SheetPathSelector.select(Self.input { $0.attribution = outcome }) == .today)
    }

    @Test func theHitRouteNeedsAWindowSource() {
        #expect(SheetPathSelector.select(Self.input { $0.sceneSource = .unavailable }) == .today)
        #expect(SheetPathSelector.select(Self.input { $0.sceneSource = .observedKeyWindow }) == .proxy(.hit))
    }

    @Test func theRepresentableFallbackRunsFrom18Only() {
        let fallback18 = Self.input { $0.prefersRepresentableRoute = true; $0.osMajor = 18 }
        #expect(SheetPathSelector.route(fallback18) == .representable)
        #expect(SheetPathSelector.select(fallback18) == .proxy(.representable))
        // It finds its window through its own view, so an extension without a key window can still take it.
        #expect(SheetPathSelector.select(Self.input { $0.prefersRepresentableRoute = true; $0.osMajor = 27
            $0.sceneSource = .unavailable }) == .proxy(.representable))
        let fallback17 = Self.input { $0.prefersRepresentableRoute = true; $0.osMajor = 17 }
        #expect(SheetPathSelector.route(fallback17) == .hit)
        #expect(SheetPathSelector.select(fallback17) == .proxy(.hit))
    }

    @Test func theEnvironmentDefaultIsTheSheetPath() {
        var e = EnvironmentValues()
        #expect(e.ztronUIKitPan == .standard)
        #expect(ZTronUIKitPan.standard == [.inSheet])
        e.ztronUIKitPan = []
        #expect(e.ztronUIKitPan.isEmpty)
        #expect(ZTronUIKitPan(rawValue: ZTronUIKitPan.inSheet.rawValue) == .inSheet)
    }

    @Test @MainActor func theModifierBuilds() {
        let view = Text("x").ztronScrollUIKitPan([])
        #expect(String(describing: type(of: view)).contains("ModifiedContent"))
    }
}
