import XCTest
@testable import NavspacesCore

final class SetupCheckTests: XCTestCase {
    let snap = Fixtures.twoDisplaysSnapshot

    /// The settings entry for a shortcut confirmed on.
    private func on(_ key: Int, _ mods: Int) -> [String: Any] {
        ["enabled": NSNumber(value: true),
         "value": ["parameters": [NSNumber(value: 65535), NSNumber(value: key), NSNumber(value: mods)], "type": "standard"] as [String: Any]]
    }

    /// Every Switch to Desktop shortcut the fixture needs, plus the two step shortcuts, confirmed on.
    private var allOn: HotkeyTable {
        var raw: [String: Any] = ["79": on(123, 8650752), "81": on(124, 8650752)]
        for number in 1...snap.desktopCount { raw[String(117 + number)] = on(17 + number, 262144) }
        return HotkeyParser.parse(raw)
    }

    func testAllFineWhenEverythingIsConfirmed() {
        let checks = SetupCheck.all(permission: true, hotkeys: allOn, snapshot: snap, secondsSinceRead: 3)
        XCTAssertEqual(checks.map(\.title), ["Accessibility permission", "Switch to Desktop shortcuts",
                                             "Move left/right a space shortcuts", "Displays have separate Spaces",
                                             "Reading the Space list"])
        XCTAssertTrue(checks.allSatisfy(\.ok))
        XCTAssertEqual(checks[4].detail, "Working. Last read 3 s ago.")
    }

    func testShortcutsTheSettingsDontMentionNeedFixing() {
        let checks = SetupCheck.all(permission: true, hotkeys: .defaults, snapshot: snap, secondsSinceRead: 0)
        XCTAssertEqual(checks.filter { !$0.ok }.map(\.title),
                       ["Switch to Desktop shortcuts", "Move left/right a space shortcuts"])
        XCTAssertTrue(checks[1].detail.hasPrefix("Not confirmed on for desktop 1, 2"), checks[1].detail)
        XCTAssertTrue(checks[2].detail.hasPrefix("Not confirmed on."), checks[2].detail)
    }

    func testOneStepShortcutOffNeedsFixing() {
        var raw: [String: Any] = ["79": on(123, 8650752), "81": on(124, 8650752)]
        raw["81"] = ["enabled": NSNumber(value: false)] as [String: Any]
        let checks = SetupCheck.all(permission: true, hotkeys: HotkeyParser.parse(raw), snapshot: snap, secondsSinceRead: 0)
        XCTAssertFalse(checks[2].ok)
    }

    func testNoPermissionAndNoSpaces() {
        let checks = SetupCheck.all(permission: false, hotkeys: allOn, snapshot: SnapshotParser.parse([]), secondsSinceRead: nil)
        XCTAssertFalse(checks[0].ok)
        XCTAssertFalse(checks[4].ok)
        XCTAssertEqual(checks[4].detail, "Not working. macOS returned no Spaces.")
    }
}
