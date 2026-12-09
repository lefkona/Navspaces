import XCTest
@testable import NavspacesCore

final class WindowPlacementTests: XCTestCase {
    /// A 1440×900 display at the origin, menu bar on top (visible area 1440×870),
    /// and a second 1920×1080 display to its right.
    private let laptop = CGRect(x: 0, y: 0, width: 1440, height: 900)
    private let laptopVisible = CGRect(x: 0, y: 0, width: 1440, height: 870)
    private let external = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
    private let externalVisible = CGRect(x: 1440, y: 0, width: 1920, height: 1050)

    func testKeepsFrameWhoseCentreIsOnTarget() {
        // Mostly on the laptop, a little over the edge onto the external display.
        let saved = CGRect(x: 900, y: 100, width: 760, height: 400)
        XCTAssertEqual(WindowPlacement.frame(saved: saved, on: laptop, visible: laptopVisible), saved)
    }

    func testMovesFrameWhoseCentreIsElsewhere() {
        let saved = CGRect(x: 100, y: 100, width: 760, height: 400)
        // Centred in the external display's usable area: x 1440 + (1920 - 760) / 2, y (1050 - 400) / 2.
        XCTAssertEqual(WindowPlacement.frame(saved: saved, on: external, visible: externalVisible),
                       CGRect(x: 2020, y: 325, width: 760, height: 400))
    }

    func testShrinksToSmallerDisplay() {
        let saved = CGRect(x: 1500, y: 20, width: 1800, height: 1000)
        let placed = WindowPlacement.frame(saved: saved, on: laptop, visible: laptopVisible)
        XCTAssertEqual(placed.size, CGSize(width: 1440, height: 870))
        XCTAssertEqual(placed.origin, laptopVisible.origin)  // exactly fills the usable area
    }
}
