import Foundation
import SwiftUI
import Testing
@testable import ZTronScrollView
#if canImport(UIKit) && os(iOS) && DEBUG
import UIKit

// PICKER-s4 G spike (PICKER-default-on.md §5 "G · The gate"; R0 = PickerGateCauseTests, whose rig this reuses). With DEBUG
// `-ZTronGatePulse` (forced here through `ContentGatePulse.override`) a recognized drag disables the content for its first frames
// only, enough for `.disabled` to be applied and end a Button's press under the finger (DBG-s3b), then keeps only its hits blocked
// until the drag ends. The lift then opens hit-testing alone, so a row the wheel reached during the drag and has not committed to
// its binding yet stays on 17.5 (on 27.0 the hits' flip itself selects the bound row again in about half of the fresh processes);
// today's gate flips `.disabled` at the lift and SwiftUI selects the bound row again on both (R0's zOpenOnly). The drag goes through
// the state hooks the pan coordinator calls, so this shows what the gate does to the wheel, not whether a real finger's Button press
// ends (the UI lanes measure that). One `G ` line per reading; `liftRows` traces the wheel's row frame by frame after the lift.

/// What the hosted wheels show now.
struct GatePulseReading {
    let row: Int
    let bound: Int
    /// `UIDatePicker.isEnabled`: SwiftUI's `.disabled` reached the UIKit controls (R0's dEn: 0 under `.disabled` on every OS).
    let dateEnabled: Bool
    /// The window's hit test at the picker's center lands in it (R0's pHit: 0 while hits are blocked).
    let pickerHit: Bool
    let gateDisabled: Int
    let pulseOver: Int
    let bodies: Int

    @MainActor init(_ r: PickerGateRig, _ stage: String) {
        let found = PickerGateRig.wheels(in: r.window)
        let p = found.pickers.first ?? r.picker, d = found.dates.first ?? r.datePicker
        row = p.selectedRow(inComponent: 0)
        bound = r.model.pick
        dateEnabled = d.isEnabled
        pickerHit = Self.hitLands(p, in: r.window)
        gateDisabled = ZTronRenderCounters.value("gate.disabled")
        pulseOver = ZTronRenderCounters.value("gate.pulseOver")
        bodies = r.counts.bodies
        let path = r.path.map { $0 == .preferred ? "pref" : "forced" } ?? "plain"
        print("G os=\(UIDevice.current.systemVersion) path=\(path) test=\(r.test) stage=\(stage) row=\(row) bound=\(bound)"
              + " dEn=\(dateEnabled ? 1 : 0) pHit=\(pickerHit ? 1 : 0) gate=\(gateDisabled) pulseOver=\(pulseOver)"
              + " drag=\(r.state?.isDragging == true ? 1 : 0) body=\(bodies)")
    }

    @MainActor private static func hitLands(_ v: UIView, in window: UIWindow) -> Bool {
        let center = v.convert(CGPoint(x: v.bounds.midX, y: v.bounds.midY), to: window)
        var hit = window.hitTest(center, with: nil)
        while let h = hit {
            if h === v { return true }
            hit = h.superview
        }
        return false
    }
}

@MainActor
@Suite(.serialized, .claimHooks) struct ContentGatePulseTests {
    /// No route override and no candidate window: nothing reads `UIApplication.shared` (as `PickerGateCauseTests`).
    init() {
        ControlClaimRoutePolicy.override = nil
        ViewWindowFinder.sceneSource = { [] }
    }

    /// One drag frame: the finger moves 2 pt (the target changes, so `TransformHost` evaluates the gate again).
    private func dragFrame(_ r: PickerGateRig, _ i: Int, from origin: CGPoint) {
        r.state?.writeDragOffset(CGPoint(x: origin.x, y: origin.y + CGFloat(i) * 2))
        pump(1.0 / 60)
    }

    /// The drag the tests share: recognized, 12 frames (about 0.2 s), 4 more, the wheel moves to row 2 (no delegate call, as in
    /// mid-spin), 2 more frames, then the lift: without a fling (the gate opens), or with one (`fling`: the content moves 100 pt
    /// without a finger, so the hits stay blocked until it settles). Returns the readings taken while the finger was down and after.
    private func drag(_ r: PickerGateRig, fling: Bool = false) throws
        -> (during: [GatePulseReading], opened: GatePulseReading, after: GatePulseReading) {
        let state = try #require(r.state)
        let origin = state.contentOffset
        var during: [GatePulseReading] = []
        r.close()
        for i in 1...16 {
            dragFrame(r, i, from: origin)
            during.append(GatePulseReading(r, "frame\(i)"))
        }
        r.move()
        for i in 17...18 { dragFrame(r, i, from: origin) }
        during.append(GatePulseReading(r, "moved"))
        #expect(state.isDragging, "the finger is still down")
        if fling { r.decelerate() } else { r.open() }
        // The wheel's row frame by frame after the lift, with the phase (i idle, d decelerating; where a flip to the bound row
        // lands), and the host's evaluations.
        var rows: [String] = []
        let hostBodies = ZTronRenderCounters.value("transformHost.body")
        for _ in 0..<(fling ? 90 : 18) {
            pump(1.0 / 60)
            let row = (PickerGateRig.wheels(in: r.window).pickers.first ?? r.picker).selectedRow(inComponent: 0)
            rows.append("\(row)\(state.phase == .idle ? "i" : state.phase == .decelerating ? "d" : "?")")
        }
        print("G os=\(UIDevice.current.systemVersion) path=\(r.path == .preferred ? "pref" : "forced") test=\(r.test)"
              + " liftRows=\(rows.joined(separator: ",")) liftHostBodies=\(ZTronRenderCounters.value("transformHost.body") - hostBodies)")
        let opened = GatePulseReading(r, "opened")
        pump(0.3)
        return (during, opened, GatePulseReading(r, "after"))
    }

    /// The pulse: `.disabled` is applied at the recognition, dropped a few frames later while the hits stay blocked; the lift then
    /// leaves the wheel on the row it reached. 27.0 only: the lift's `allowsHitTesting` flip sometimes selects the bound row again
    /// (2026-12-17: 8 of 18 cases in 9 fresh processes, 0 of 16 when one process repeats the test 8 times; in the fling diagnostic
    /// below, 1 of 8, on the settle's first idle frame, where only the hits open, never during the deceleration; R0's
    /// zHitsOnly flips at the hits' close in 8 of 12 cases on 27.0 and never on 17.5 / 18.5 / 26.5): an intermittent known issue
    /// there. 17.5 keeps the row.
    @Test(arguments: OSPath.allCases) func thePulseDropsDisabledAndTheLiftKeepsTheWheelsRow(path: OSPath) throws {
        ContentGatePulse.override = 2
        defer { ContentGatePulse.override = nil }
        let r = try PickerGateRig.ztron(path, "gPulseOn")
        defer { r.finish() }
        let bodies = r.counts.bodies
        let d = try drag(r)

        #expect(d.during.allSatisfy { !$0.pickerHit }, "hits stay blocked for the whole drag")
        let firstDisabled = d.during.firstIndex { !$0.dateEnabled }
        let firstEnabledAgain = d.during.firstIndex { $0.dateEnabled }
        #expect(firstDisabled == 0, "the recognition applied .disabled (it reached the UIKit controls)")
        #expect(firstEnabledAgain != nil && firstEnabledAgain! > 0, "the pulse dropped .disabled while the finger was down")
        if let i = firstEnabledAgain {
            #expect(d.during[i...].allSatisfy { $0.dateEnabled }, "never disabled again in the same drag")
            #expect(d.during[i...].allSatisfy { $0.gateDisabled == d.during[i].gateDisabled }, "no evaluation disables after the pulse")
        }
        #expect(d.during[0].gateDisabled >= 1)
        #expect((d.during.last?.pulseOver ?? 0) >= 1, "gate.pulseOver counted the drag frames after the pulse")
        #expect(d.opened.bound == 0, "selectRow made no delegate call")
        #expect(d.opened.pickerHit, "the lift opened the hits")
        #expect(d.after.bodies == bodies, "no content body re-ran")
        let keepsRow = {
            #expect(d.opened.row == 2, "the lift opened hit-testing only: the wheel keeps row 2 (today's .disabled flip selects row 0)")
            #expect(d.after.row == 2)
        }
        if RunningOS.isAtLeast((27, 0)) {
            withKnownIssue("27.0: the lift's allowsHitTesting flip sometimes selects the bound row again", isIntermittent: true) {
                keepsRow()
            }
        } else {
            keepsRow()
        }
    }

    /// Diagnostic (27.0's flip): the same drag released into a fling. The lift then changes the phase but no lever of the gate (the
    /// hits stay blocked while the content moves without a finger); they open when it settles. `liftRows` shows which of the two
    /// moments selects the bound row again, if any. Only the set-up is asserted.
    @Test(arguments: OSPath.allCases) func thePulseThenAFlingDiagnostic(path: OSPath) throws {
        ContentGatePulse.override = 2
        defer { ContentGatePulse.override = nil }
        let r = try PickerGateRig.ztron(path, "gPulseFling")
        defer { r.finish() }
        let d = try drag(r, fling: true)
        #expect((d.during.last?.pulseOver ?? 0) >= 1 && d.during.last?.dateEnabled == true, "the pulse was over before the move")
        #expect(d.after.pickerHit && r.state?.phase == .idle, "settled, hits open")
    }

    /// Today's gate (knob off): `.disabled` for the whole drag, and its flip at the lift selects the bound row again.
    @Test(arguments: OSPath.allCases) func withoutThePulseTheLiftSelectsTheBoundRowAgain(path: OSPath) throws {
        ContentGatePulse.override = -1
        defer { ContentGatePulse.override = nil }
        let r = try PickerGateRig.ztron(path, "gPulseOff")
        defer { r.finish() }
        let bodies = r.counts.bodies
        let d = try drag(r)

        #expect(d.during.allSatisfy { !$0.pickerHit && !$0.dateEnabled }, "disabled and hits blocked for the whole drag")
        #expect(d.during.allSatisfy { $0.pulseOver == 0 })
        #expect(d.opened.row == 0, "today: the .disabled flip at the lift selects the bound row again (R0 zOpenOnly)")
        #expect(d.opened.dateEnabled && d.opened.pickerHit)
        #expect(d.after.bodies == bodies, "no content body re-ran")
    }

    /// A finger held still right after the recognition: no drag frame re-evaluates the gate, so the pulse's own wake must end it.
    @Test(arguments: OSPath.allCases) func thePulseEndsWithTheFingerStill(path: OSPath) throws {
        ContentGatePulse.override = 2
        defer { ContentGatePulse.override = nil }
        let r = try PickerGateRig.ztron(path, "gPulseStill")
        defer { r.finish() }
        let bodies = r.counts.bodies
        r.close(); pump(1.0 / 60)
        let closed = GatePulseReading(r, "closed")
        pump(0.2)
        let held = GatePulseReading(r, "held")
        #expect(!closed.dateEnabled && closed.gateDisabled >= 1, "the recognition applied .disabled")
        #expect(held.pulseOver >= 1 && held.dateEnabled, "the wake ended the pulse without a drag frame")
        #expect(held.gateDisabled == closed.gateDisabled)
        #expect(!closed.pickerHit && !held.pickerHit, "hits stay blocked")
        r.move(); pump(0.1)
        r.open(); pump(0.3)
        let opened = GatePulseReading(r, "opened")
        #expect(opened.bodies == bodies, "no content body re-ran")
        if RunningOS.isAtLeast((27, 0)) {
            withKnownIssue("27.0: the lift's allowsHitTesting flip sometimes selects the bound row again", isIntermittent: true) {
                #expect(opened.row == 2)
            }
        } else {
            #expect(opened.row == 2)
        }
    }
}
#endif
