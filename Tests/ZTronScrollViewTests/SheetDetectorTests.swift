import Foundation
import SwiftUI
import Testing
@testable import ZTronScrollView

/// A view controller as `SheetDetector` sees it: no UIKit.
@MainActor
final class FakeSheetNode: SheetPresentationNode {
    let name: String
    var presented: FakeSheetNode?
    var parent: FakeSheetNode?
    var kind: SheetPresentationKind
    var dismissing = false
    var presenting = false

    init(_ name: String, _ kind: SheetPresentationKind = .notPresented) {
        self.name = name
        self.kind = kind
    }

    var sheetNodePresented: (any SheetPresentationNode)? { presented }
    var sheetNodeParent: (any SheetPresentationNode)? { parent }
    var sheetNodePresentation: SheetPresentationKind { kind }
    var sheetNodeIsBeingDismissed: Bool { dismissing }
    var sheetNodeIsBeingPresented: Bool { presenting }
    var canExpand = false
    var sheetNodeCanExpand: Bool { canExpand }

    /// `self` presents `node`; returns `node`.
    @discardableResult func present(_ node: FakeSheetNode) -> FakeSheetNode {
        presented = node
        return node
    }

    /// `child` is contained in `self`; returns `child`.
    @discardableResult func contain(_ child: FakeSheetNode) -> FakeSheetNode {
        child.parent = self
        return child
    }
}

/// `SheetDetector` (D87, D89; design SHEET-parity §5 item 1, §7 "Pure core"): the hit route's scene walk, the
/// representable route's view chain, the scene source and re-attribution. Pure: fake controllers, a fake hit test.
@MainActor
@Suite struct SheetDetectorTests {
    typealias Node = FakeSheetNode

    /// The hit test: the viewport lies in the root views of `nodes`.
    static func inside(_ nodes: Node...) -> (any SheetPresentationNode) -> Bool {
        { candidate in nodes.contains { $0 === candidate } }
    }

    static func attribute(_ roots: [Node], _ contains: (any SheetPresentationNode) -> Bool) -> SheetAttribution {
        SheetDetector.attribute(roots: roots, contains: contains)
    }

    // MARK: Presentation kinds

    @Test func onlySheetsAndAdaptedPopoversAreSheets() {
        #expect(SheetPresentationKind.sheet.isSheet)
        #expect(SheetPresentationKind.popover(adaptsToSheet: true).isSheet)
        #expect(!SheetPresentationKind.popover(adaptsToSheet: false).isSheet)
        #expect(!SheetPresentationKind.notPresented.isSheet)
        #expect(!SheetPresentationKind.other.isSheet)
    }

    // MARK: The hit route's scene walk

    /// The adapter's mapping (`SheetSceneWalk.swift`, D102): a presented controller's `presentationController`.
    @Test func aPresentedControllerReadsItsPresentationController() {
        #expect(SheetPresentationKind(sheet: true, popover: false, compactWidth: false) == .sheet)
        #expect(SheetPresentationKind(sheet: false, popover: true, compactWidth: true) == .popover(adaptsToSheet: true))
        #expect(SheetPresentationKind(sheet: false, popover: true, compactWidth: false) == .popover(adaptsToSheet: false))
        #expect(SheetPresentationKind(sheet: false, popover: false, compactWidth: true) == .other)
    }

    @Test func inlineContentIsOutside() {
        let root = Node("root")
        let a = Self.attribute([root], Self.inside(root))
        #expect(a.outcome == .outside)
        #expect(a.node === root)
    }

    @Test func aViewInASheetIsAttributedToTheSheet() {
        let root = Node("root")
        let sheet = root.present(Node("sheet", .sheet))
        let a = Self.attribute([root], Self.inside(sheet))
        #expect(a.outcome == .sheet)
        #expect(a.node === sheet)
    }

    @Test func aViewBehindASheetStaysOutsideWhenTheSheetDoesNotCoverIt() {
        let root = Node("root")
        root.present(Node("sheet", .sheet))
        let a = Self.attribute([root], Self.inside(root))
        #expect(a.outcome == .outside)
        #expect(a.node === root)
    }

    @Test func theTopmostPresentationThatContainsTheViewportWins() {
        // A root view under an overlapping sheet hit-tests both: the sheet claims it. Harmless, because the proxy's pan
        // needs a mark from its own viewport (§5 item 9); the test pins the documented order.
        let root = Node("root")
        let sheet = root.present(Node("sheet", .sheet))
        let a = Self.attribute([root], Self.inside(root, sheet))
        #expect(a.outcome == .sheet)
        #expect(a.node === sheet)
    }

    @Test func anAdaptedPopoverCountsOnlyWhileTheAdaptationIsInEffect() {
        let root = Node("root")
        let popover = root.present(Node("popover", .popover(adaptsToSheet: true)))
        #expect(Self.attribute([root], Self.inside(popover)).outcome == .sheet)
        popover.kind = .popover(adaptsToSheet: false)
        #expect(Self.attribute([root], Self.inside(popover)).outcome == .outside)
    }

    @Test func aFullScreenCoverIsOutsideAndClaimsTheViewportBeforeTheSheetBelow() {
        let root = Node("root")
        let sheet = root.present(Node("sheet", .sheet))
        let cover = sheet.present(Node("cover", .other))
        let inCover = Self.attribute([root], Self.inside(sheet, cover))
        #expect(inCover.outcome == .outside)
        #expect(inCover.node === cover)
        #expect(inCover.sheetBelow)                          // D103 (§10.1): the claim keeps route A there
        // A view of the sheet under the cover is still the sheet's.
        let inSheet = Self.attribute([root], Self.inside(sheet))
        #expect(inSheet.outcome == .sheet)
        #expect(inSheet.node === sheet)
        #expect(!inSheet.sheetBelow)
    }

    @Test func aCoverOutsideAnySheetHasNoSheetBelow() {
        let root = Node("root")
        let cover = root.present(Node("cover", .other))
        let inCover = Self.attribute([root], Self.inside(cover))
        #expect(inCover.outcome == .outside && inCover.node === cover && !inCover.sheetBelow)
        #expect(!Self.attribute([root], Self.inside(root)).sheetBelow)
        // A popover in a regular width, presented from a popover that adapts to a sheet.
        let adapted = root.present(Node("adapted", .popover(adaptsToSheet: true)))
        let popover = adapted.present(Node("popover", .popover(adaptsToSheet: false)))
        #expect(Self.attribute([root], Self.inside(popover)).sheetBelow)
        #expect(!SheetAttribution.unresolved.sheetBelow)
    }

    @Test func aSheetPresentedFromASheet() {
        let root = Node("root")
        let first = root.present(Node("first", .sheet))
        let second = first.present(Node("second", .sheet))
        #expect(Self.attribute([root], Self.inside(second)).node === second)
        #expect(Self.attribute([root], Self.inside(first)).node === first)
        #expect(Self.attribute([root], Self.inside(first, second)).node === second)
    }

    @Test func aSheetBeingDismissedAndEverythingItPresentsAreDismissing() {
        let root = Node("root")
        let first = root.present(Node("first", .sheet))
        let second = first.present(Node("second", .sheet))
        first.dismissing = true
        let inFirst = Self.attribute([root], Self.inside(first))
        #expect(inFirst.outcome == .dismissing)
        #expect(inFirst.node === first)
        #expect(Self.attribute([root], Self.inside(second)).outcome == .dismissing)
        // The root's content is not dismissed with them.
        #expect(Self.attribute([root], Self.inside(root)).outcome == .outside)
    }

    @Test func aDismissingSheetAboveDoesNotAffectTheSheetBelow() {
        let root = Node("root")
        let first = root.present(Node("first", .sheet))
        let second = first.present(Node("second", .sheet))
        second.dismissing = true
        let a = Self.attribute([root], Self.inside(first))
        #expect(a.outcome == .sheet)
        #expect(a.node === first)
    }

    /// D116 (item 99): on 18.x a sheet laid out at the large size and then at its detent takes no hit test for 50-100 ms while it is
    /// being presented, so the presenter claims the viewport. That verdict names the presentation it must wait for.
    @Test func aVerdictBehindAPresentationInFlightIsProvisional() {
        let root = FakeSheetNode("root")
        let sheet = root.present(FakeSheetNode("sheet", .sheet))
        sheet.presenting = true
        let early = SheetDetector.attribute(roots: [root]) { $0 === root }
        #expect(early.outcome == .outside && early.node === root && !early.sheetBelow && early.pendingPresentation === sheet)
        let answered = SheetDetector.attribute(roots: [root]) { $0 === sheet || $0 === root }   // the sheet answers: final
        #expect(answered.outcome == .sheet && answered.node === sheet && answered.pendingPresentation == nil)
        let nothing = SheetDetector.attribute(roots: [root]) { _ in false }
        #expect(nothing.outcome == .unresolved && nothing.pendingPresentation === sheet)
        sheet.presenting = false                                                                // the presentation ended
        #expect(SheetDetector.attribute(roots: [root]) { $0 === root }.pendingPresentation == nil)
        #expect(SheetDetector.attribute(roots: [root]) { _ in false }.pendingPresentation == nil)
    }

    /// Only a presentation ABOVE the controller that claimed the viewport can take it over; of several, the topmost is awaited.
    @Test func onlyAPresentationAboveTheDecidingControllerCounts() {
        let root = FakeSheetNode("root")
        let cover = root.present(FakeSheetNode("cover", .other))
        cover.presenting = true
        let answered = SheetDetector.attribute(roots: [root]) { $0 === cover }                 // the cover answers while presented
        #expect(answered.outcome == .outside && answered.node === cover && answered.pendingPresentation == nil)
        let sheet = cover.present(FakeSheetNode("sheet", .sheet))
        sheet.presenting = true
        #expect(SheetDetector.attribute(roots: [root]) { $0 === root }.pendingPresentation === sheet)
        #expect(SheetDetector.attribute(roots: [root]) { $0 === cover }.pendingPresentation === sheet)
        sheet.dismissing = true                                                                 // a dismissal decides as before
        #expect(SheetDetector.attribute(roots: [root]) { $0 === sheet }.outcome == .dismissing)
    }

    @Test func noWindowOrNoHitIsUnresolved() {
        #expect(Self.attribute([], Self.inside()).outcome == .unresolved)
        #expect(Self.attribute([], Self.inside()).node == nil)
        let root = Node("root")
        root.present(Node("sheet", .sheet))
        #expect(Self.attribute([root], Self.inside()).outcome == .unresolved)
    }

    @Test func windowsAreWalkedFrontToBack() {
        let front = Node("front")
        let back = Node("back")
        let sheet = back.present(Node("sheet", .sheet))
        let a = Self.attribute([front, back], Self.inside(sheet))
        #expect(a.node === sheet)
        // A front window that holds the viewport claims it first.
        #expect(Self.attribute([front, back], Self.inside(front, sheet)).node === front)
    }

    @Test func aPresentationCycleEndsTheChain() {
        let a = Node("a")
        let b = a.present(Node("b", .sheet))
        b.present(a)
        let chain = SheetDetector.presentationChain(from: a)
        #expect(chain.count == 2)
        #expect(chain[0] === a && chain[1] === b)
    }

    @Test func aChainIsCutAtTheMaximumDepth() {
        let root = Node("root")
        var tail = root
        for i in 0..<(SheetDetector.maximumDepth + 6) { tail = tail.present(Node("n\(i)", .sheet)) }
        #expect(SheetDetector.presentationChain(from: root).count == SheetDetector.maximumDepth)
    }

    // MARK: The representable route's view chain

    @Test func aChildThroughNavigationAndTabControllersFindsTheSheet() {
        let root = Node("root")
        let tab = root.present(Node("tab", .sheet))
        let nav = tab.contain(Node("nav"))
        let child = nav.contain(Node("child"))
        let a = SheetDetector.attribute(viewControllerChainFrom: child)
        #expect(a.outcome == .sheet)
        #expect(a.node === tab)
    }

    @Test func theViewChainOutsideASheet() {
        let root = Node("root")
        let child = root.contain(Node("child"))
        #expect(SheetDetector.attribute(viewControllerChainFrom: child).outcome == .outside)
        #expect(SheetDetector.attribute(viewControllerChainFrom: child).node === root)
        let cover = root.present(Node("cover", .other))
        #expect(SheetDetector.attribute(viewControllerChainFrom: cover.contain(Node("c"))).outcome == .outside)
        let popover = root.present(Node("popover", .popover(adaptsToSheet: true)))
        #expect(SheetDetector.attribute(viewControllerChainFrom: popover).outcome == .sheet)
    }

    @Test func theViewChainOfADismissingSheet() {
        let sheet = Node("sheet", .sheet)
        let child = sheet.contain(Node("child"))
        sheet.dismissing = true
        let a = SheetDetector.attribute(viewControllerChainFrom: child)
        #expect(a.outcome == .dismissing)
        #expect(a.node === sheet)
    }

    @Test func aParentCycleStopsAtTheMaximumDepth() {
        let a = Node("a", .sheet)
        let b = a.contain(Node("b"))
        b.contain(a)
        // 64 steps up from `a` alternate b, a, …: the walk ends on `a` (even step count) and reads its presentation.
        #expect(SheetDetector.attribute(viewControllerChainFrom: a).node === a)
    }

    // MARK: Scene source

    @Test func theSceneSourceIsTheAppsScenesOrAnObservedKeyWindowInExtensions() {
        #expect(SheetSceneSource.choose(isAppExtension: false, hasObservedKeyWindow: false) == .connectedScenes)
        #expect(SheetSceneSource.choose(isAppExtension: false, hasObservedKeyWindow: true) == .connectedScenes)
        #expect(SheetSceneSource.choose(isAppExtension: true, hasObservedKeyWindow: true) == .observedKeyWindow)
        #expect(SheetSceneSource.choose(isAppExtension: true, hasObservedKeyWindow: false) == .unavailable)
    }

    @Test func anAppExtensionIsAnAppexBundle() {
        #expect(SheetSceneSource.isAppExtension(bundleURL: URL(fileURLWithPath: "/x/Share.appex")))
        #expect(SheetSceneSource.isAppExtension(bundleURL: URL(fileURLWithPath: "/x/Share.APPEX")))
        #expect(!SheetSceneSource.isAppExtension(bundleURL: URL(fileURLWithPath: "/x/Demo.app")))
        #expect(!SheetSceneSource.isAppExtension(bundleURL: Bundle.main.bundleURL))
    }

    /// PICKER-s4 S1 (gap 3): `UIApplication.shared` is read only in an `.app`. This process runs the tests without a host app.
    @Test func anAppIsAnAppBundleAndThisTestProcessIsNone() {
        #expect(SheetSceneSource.isApp(bundleURL: URL(fileURLWithPath: "/x/Demo.app")))
        #expect(SheetSceneSource.isApp(bundleURL: URL(fileURLWithPath: "/x/Demo.APP/")))
        #expect(!SheetSceneSource.isApp(bundleURL: URL(fileURLWithPath: "/x/Share.appex")))
        #expect(!SheetSceneSource.isApp(bundleURL: URL(fileURLWithPath: "/x/ZTronScrollViewTests.xctest")))
        #expect(!SheetSceneSource.isApp(bundleURL: URL(fileURLWithPath: "/x/Developer/Library/Xcode/Agents")))
        #expect(!SheetSceneSource.isApp(bundleURL: URL(fileURLWithPath: "/usr/bin")))
        #expect(!SheetSceneSource.isApp(bundleURL: Bundle.main.bundleURL), "main bundle \(Bundle.main.bundleURL.path)")
    }

    // MARK: Re-attribution

    @Test func rebuildsOnlyWhenTheSheetChanges() {
        let s1 = Node("s1", .sheet), s2 = Node("s2", .sheet), root = Node("root")
        func at(_ o: SheetAttribution.Outcome, _ n: Node?) -> SheetAttribution { SheetAttribution(outcome: o, node: n) }
        #expect(!SheetDetector.needsRebuild(from: at(.sheet, s1), to: at(.sheet, s1)))
        #expect(SheetDetector.needsRebuild(from: at(.sheet, s1), to: at(.sheet, s2)))
        #expect(SheetDetector.needsRebuild(from: at(.sheet, s1), to: at(.dismissing, s1)))
        #expect(SheetDetector.needsRebuild(from: at(.sheet, s1), to: .unresolved))
        #expect(SheetDetector.needsRebuild(from: .unresolved, to: at(.sheet, s1)))
        #expect(SheetDetector.needsRebuild(from: at(.outside, root), to: at(.sheet, s1)))
        #expect(!SheetDetector.needsRebuild(from: at(.outside, root), to: at(.dismissing, s1)))
        #expect(!SheetDetector.needsRebuild(from: at(.outside, root), to: at(.outside, s2)))
        #expect(!SheetDetector.needsRebuild(from: .unresolved, to: .unresolved))
    }
}
