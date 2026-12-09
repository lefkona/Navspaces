import XCTest
@testable import NavspacesCore

final class BuildIDTests: XCTestCase {
    func testAcceptsReleaseAndTimestamp() {
        XCTAssertEqual(BuildID.validated("0.1.0_20261209232807"), "0.1.0_20261209232807")
        XCTAssertEqual(BuildID.validated("12.3.45_20270101000000"), "12.3.45_20270101000000")
    }

    func testSplitsOffTheLastFourDigits() {
        XCTAssertEqual(BuildID.emphasis("0.1.0_20261209232807").head, "0.1.0_2026120923")
        XCTAssertEqual(BuildID.emphasis("0.1.0_20261209232807").tail, "2807")
    }

    func testRejectsAnythingElse() {
        XCTAssertNil(BuildID.validated(nil))
        XCTAssertNil(BuildID.validated(7))
        XCTAssertNil(BuildID.validated(""))
        XCTAssertNil(BuildID.validated("0.1.0"))
        XCTAssertNil(BuildID.validated("0.1.0_2026120923280"))       // 13 digits
        XCTAssertNil(BuildID.validated("0.1_20261209232807"))
        XCTAssertNil(BuildID.validated("0.1.0_20261209232807\u{202E}"))
        XCTAssertNil(BuildID.validated("0.1.0_20261209232807 extra"))
        XCTAssertNil(BuildID.validated("0.1.0_20261209232807\n"))
        XCTAssertNil(BuildID.validated(String(repeating: "1", count: 500)))
    }
}
