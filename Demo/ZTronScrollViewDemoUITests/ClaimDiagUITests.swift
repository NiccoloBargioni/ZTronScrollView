import XCTest

/// WIP measurement (item 47, option B; not for main): the native baselines and the claim modes, one line per cell.
/// Run with `-only-testing:ZTronScrollViewDemoUITests/ClaimDiagUITests`. Prints "DIAGC <os> cfg=… g=… slider= toggle= y= oy=".
final class ClaimDiagUITests: XCTestCase {
    private var os: String { UIDevice.current.systemVersion }
    override func setUp() { continueAfterFailure = true }

    private static let configs: [(String, [String])] = [
        ("native-nested", ["-ZTronNativeScroll", "-ZTronControlsTopology", "nested"]),
        ("native-plain", ["-ZTronNativeScroll"]),
        ("page-off", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "off"]),
        ("page-down", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "down"]),
        ("page-move", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "move"]),
        ("plain-off", ["-ZTronUIKitPanN", "-ZTronClaim", "off"]),
        ("plain-down", ["-ZTronUIKitPanN", "-ZTronClaim", "down"]),
        ("plain-move", ["-ZTronUIKitPanN", "-ZTronClaim", "move"]),
        ("page-down2", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "down", "-ZTronClaimScope", "uiscroll"]),
        ("page-move2", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "move", "-ZTronClaimScope", "uiscroll"]),
        ("plain-down2", ["-ZTronUIKitPanN", "-ZTronClaim", "down", "-ZTronClaimScope", "uiscroll"]),
    ]

    private func pairs(_ s: String?) -> [String: String] {
        var out: [String: String] = [:]
        for pair in (s ?? "").components(separatedBy: " ") {
            let kv = pair.components(separatedBy: "=")
            if kv.count == 2 { out[kv[0]] = kv[1] }
        }
        return out
    }

    private func cell(_ cfg: (String, [String]), _ g: String, id: String, _ act: (XCUIElement) -> Void) {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "uikitControls", "-ZTronControlsWheels"] + cfg.1
        app.launch()
        let e = app.descendants(matching: .any).matching(identifier: id).firstMatch
        guard e.waitForExistence(timeout: 5) else { print("DIAGC \(os) cfg=\(cfg.0) g=\(g) missing=\(id)"); return }
        act(e)
        Thread.sleep(forTimeInterval: 0.8)
        let v = pairs(app.staticTexts["values"].value as? String)
        var i: [String: String] = [:]
        for _ in 0..<3 {
            app.buttons["Info"].tap()
            Thread.sleep(forTimeInterval: 0.3)
            i = pairs(app.staticTexts["stateInfo"].value as? String)
            if i["y"] != nil { break }
        }
        print("DIAGC \(os) cfg=\(cfg.0) g=\(g) slider=\(v["slider"] ?? "?") toggle=\(v["toggle"] ?? "?") y=\(i["y"] ?? "?") oy=\(i["oy"] ?? "?") anc=\(v["anc"] ?? "?") ancEnd=\(v["ancEnd"] ?? "?")")
        app.terminate()
    }

    private func drag(_ e: XCUIElement, from: CGVector, by: CGVector, hold: TimeInterval, velocity: XCUIGestureVelocity) {
        let a = e.coordinate(withNormalizedOffset: from)
        a.press(forDuration: hold, thenDragTo: a.withOffset(by), withVelocity: velocity, thenHoldForDuration: 0.2)
    }

    func testSliderCells() {
        for c in Self.configs {
            cell(c, "sH", id: "ctl.slider") { s in
                let a = s.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
                a.press(forDuration: 0.05, thenDragTo: s.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)), withVelocity: .slow,
                        thenHoldForDuration: 0.2)
            }
            cell(c, "sHfast", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 220, dy: 0), hold: 0.05, velocity: .fast) }
            cell(c, "sHhold", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 220, dy: 0), hold: 0.5, velocity: .slow) }
            cell(c, "sV", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
            cell(c, "sVhold", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.5, velocity: .slow) }
            cell(c, "sVfast", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .fast) }
            cell(c, "sD30", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 130, dy: -75), hold: 0.05, velocity: .slow) }
            cell(c, "sD60", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 75, dy: -130), hold: 0.05, velocity: .slow) }
        }
    }

    private static let walkConfigs: [(String, [String])] = [
        ("native-nested", ["-ZTronNativeScroll", "-ZTronControlsTopology", "nested"]),
        ("native-plain", ["-ZTronNativeScroll"]),
        ("page-off", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "off"]),
        ("page-move2", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "move", "-ZTronClaimScope", "uiscroll"]),
        ("plain-off", ["-ZTronUIKitPanN", "-ZTronClaim", "off"]),
        ("plain-move2", ["-ZTronUIKitPanN", "-ZTronClaim", "move", "-ZTronClaimScope", "uiscroll"]),
    ]

    func testToggleWalkCells() {
        for c in Self.walkConfigs {
            cell(c, "tTap", id: "ctl.toggle") { $0.tap() }
            cell(c, "tH", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .slow) }
            cell(c, "tHfast", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .fast) }
            cell(c, "tV", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.5, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
        }
    }

    func testToggleFastCells() {
        let all = ("page-move", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "move"])
        cell(all, "tTap", id: "ctl.toggle") { $0.tap() }
        cell(all, "tH", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .slow) }
        cell(all, "tV", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.5, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
        for c in [all, Self.walkConfigs[3], Self.walkConfigs[3], Self.walkConfigs[2], Self.walkConfigs[0], Self.walkConfigs[4]] {
            cell(c, "tHfast", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .fast) }
        }
    }

    func testPageCells() { waitCells(first: Self.walkConfigs[2]) }

    func testWaitCells() { waitCells(first: nil) }

    private func waitCells(first: (String, [String])?) {
        let wait = first ?? ("page-wait", ["-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN", "-ZTronClaim", "move", "-ZTronClaimScope", "uiscroll", "-ZTronClaimWait"])
        let move2 = Self.walkConfigs[3]
        for c in [wait, move2] {
            cell(c, "sH", id: "ctl.slider") { s in
                let a = s.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
                a.press(forDuration: 0.05, thenDragTo: s.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)), withVelocity: .slow,
                        thenHoldForDuration: 0.2)
            }
            cell(c, "sHfast", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 220, dy: 0), hold: 0.05, velocity: .fast) }
            cell(c, "sHhold", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 220, dy: 0), hold: 0.5, velocity: .slow) }
            cell(c, "sV", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
            cell(c, "sVhold", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.5, velocity: .slow) }
            cell(c, "sVfast", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .fast) }
            cell(c, "sD30", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 130, dy: -75), hold: 0.05, velocity: .slow) }
            cell(c, "sD60", id: "ctl.slider") { drag($0, from: CGVector(dx: 0.1, dy: 0.5), by: CGVector(dx: 75, dy: -130), hold: 0.05, velocity: .slow) }
            cell(c, "tTap", id: "ctl.toggle") { $0.tap() }
            cell(c, "tH", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .slow) }
            cell(c, "tHfast", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .fast) }
            cell(c, "tV", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.5, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
        }
        // Drags that do not start on a control: the page must behave exactly as with the claim off (the wait is for controls only).
        for c in (first == nil ? [wait, Self.walkConfigs[2]] : [Self.walkConfigs[3], Self.walkConfigs[2]]) {
            cell(c, "pV", id: "Outer 0") { drag($0, from: CGVector(dx: 0.5, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
            cell(c, "pVfast", id: "Outer 0") { drag($0, from: CGVector(dx: 0.5, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .fast) }
        }
    }

    func testFlickStateCells() {
        for c in [Self.walkConfigs[3], Self.walkConfigs[5]] {
            cell(c, "tHfast", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .fast) }
        }
        cell(Self.walkConfigs[3], "tH", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .slow) }
    }

    func testHostStopCells() {
        let page = ("page-host", Self.walkConfigs[3].1 + ["-ZTronClaimHostStop"])
        let plain = ("plain-host", Self.walkConfigs[5].1 + ["-ZTronClaimHostStop"])
        for c in [page, plain] {
            cell(c, "tTap", id: "ctl.toggle") { $0.tap() }
            cell(c, "tH", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .slow) }
            for _ in 0..<2 {
                cell(c, "tHfast", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .fast) }
            }
            cell(c, "tV", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.5, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
        }
    }

    func testAncestorCells() {
        let a = ["-ZTronControlsAncestorDrag"]
        let cfgs = [("native-nested+a", Self.walkConfigs[0].1 + a), ("page-off+a", Self.walkConfigs[2].1 + a),
                    ("page-move2+a", Self.walkConfigs[3].1 + a), ("page-host+a", Self.walkConfigs[3].1 + ["-ZTronClaimHostStop"] + a)]
        for c in cfgs {
            cell(c, "tHfast", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .fast) }
            cell(c, "tH", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .slow) }
            cell(c, "sH", id: "ctl.slider") { s in
                let p = s.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
                p.press(forDuration: 0.05, thenDragTo: s.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)), withVelocity: .slow,
                        thenHoldForDuration: 0.2)
            }
            cell(c, "pH", id: "Outer 0") { drag($0, from: CGVector(dx: 0.3, dy: 0.5), by: CGVector(dx: 120, dy: 0), hold: 0.05, velocity: .slow) }
        }
    }

    func testToggleCells() {
        for c in Self.configs {
            cell(c, "tTap", id: "ctl.toggle") { $0.tap() }
            cell(c, "tH", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), hold: 0.05, velocity: .slow) }
            cell(c, "tV", id: "ctl.toggle") { drag($0, from: CGVector(dx: 0.5, dy: 0.5), by: CGVector(dx: 0, dy: -150), hold: 0.05, velocity: .slow) }
        }
    }
}
