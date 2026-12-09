import XCTest
@testable import NavspacesCore

final class TileOrderTests: XCTestCase {
    func testStoredValueIsValidated() {
        XCTAssertEqual(TileOrder(stored: "garbage").keys, [])
        XCTAssertEqual(TileOrder(stored: ["home", 7, "", "home", "tech"] as [Any]).keys, ["home", "tech"])
        XCTAssertEqual(TileOrder(stored: [String(repeating: "x", count: 201), "a"]).keys, ["a"])
        XCTAssertEqual(TileOrder(stored: (0..<10_000).map { "k\($0)" }).keys.count, TileOrder.maxEntries)
    }

    func testFirstUpdateRecordsNaturalOrder() {
        var order = TileOrder()
        XCTAssertTrue(order.update(previous: [], current: [e("home", 1, 4), e("music", 2, 5), e("tech", 3, 6)]))
        XCTAssertEqual(order.keys, ["home", "music", "tech"])
        XCTAssertFalse(order.update(previous: [], current: [e("home", 1, 4)]))  // nothing new
    }

    func testNewLogicalSpaceGoesToTheEnd() {
        var order = TileOrder(keys: ["tech", "home"])
        order.update(previous: [], current: [e("home", 1), e("tech", 2), e("work", 3)])
        XCTAssertEqual(order.keys, ["tech", "home", "work"])
    }

    func testRenameCarriesPlaceBothWays() {
        var order = TileOrder(keys: ["home", "space:U-2", "tech"])
        // Naming the unnamed Space "Music": same Spaces, new key, old key gone.
        XCTAssertTrue(order.update(previous: [e("home", 1), e("space:U-2", 2), e("tech", 3)],
                                   current: [e("home", 1), e("music", 2), e("tech", 3)]))
        XCTAssertEqual(order.keys, ["home", "music", "tech"])
        // Undo brings the old key back in the same place.
        order.update(previous: [e("home", 1), e("music", 2), e("tech", 3)],
                     current: [e("home", 1), e("space:U-2", 2), e("tech", 3)])
        XCTAssertEqual(order.keys, ["home", "space:U-2", "tech"])
    }

    func testRenameIntoExistingNameDoesNotCarry() {
        var order = TileOrder(keys: ["home", "music", "tech"])
        XCTAssertFalse(order.update(previous: [e("home", 1), e("music", 2), e("tech", 3)],
                                    current: [e("home", 1, 3), e("music", 2)]))
        XCTAssertEqual(order.keys, ["home", "music", "tech"])
    }

    func testSplitColumnStartsAtTheEnd() {
        var order = TileOrder(keys: ["home", "tech"])
        // One Space of the two-display Home column renamed "Work".
        order.update(previous: [e("home", 1, 4), e("tech", 2)], current: [e("home", 1), e("tech", 2), e("work", 4)])
        XCTAssertEqual(order.keys, ["home", "tech", "work"])
    }

    func testSwapNeedsTwoKnownDifferentKeys() {
        var order = TileOrder(keys: ["home", "music", "tech"])
        XCTAssertTrue(order.swap("tech", "music"))
        XCTAssertEqual(order.keys, ["home", "tech", "music"])
        XCTAssertFalse(order.swap("tech", "tech"))
        XCTAssertFalse(order.swap("tech", "work"))
        XCTAssertEqual(order.keys, ["home", "tech", "music"])
    }

    func testFullListDropsEntriesNotInUseFirst() {
        var order = TileOrder(keys: (0..<TileOrder.maxEntries).map { "old\($0)" })
        order.update(previous: [], current: [e("old5", 1), e("new", 2)])
        XCTAssertEqual(order.keys.count, TileOrder.maxEntries)
        XCTAssertEqual(order.keys.last, "new")
        XCTAssertNotNil(order.rank(of: "old5"))
        XCTAssertNil(order.rank(of: "old0"))  // the oldest unused entry went first
    }

    /// An entry with Spaces "S-<n>".
    private func e(_ key: String, _ spaces: Int...) -> TileOrder.Entry {
        TileOrder.Entry(orderKey: key, spaces: Set(spaces.map { "S-\($0)" }))
    }
}
