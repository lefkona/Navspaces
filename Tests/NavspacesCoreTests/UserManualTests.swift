import XCTest
@testable import NavspacesCore

final class UserManualTests: XCTestCase {
    func testMatchesTheDocsCopy() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let file = try String(contentsOf: root.appendingPathComponent("docs/08-user-manual.md"), encoding: .utf8)
        XCTAssertEqual(file.trimmingCharacters(in: .newlines), UserManual.markdown,
                       "docs/08-user-manual.md and UserManual.markdown must say the same")
    }

    func testBlocks() {
        let blocks = UserManual.blocks("# T\n\nIntro **bold** end\n\n## H\n- **Key:** text\n")
        XCTAssertEqual(blocks, [
            .title("T"),
            .paragraph([.init("Intro "), .init("bold", bold: true), .init(" end")]),
            .heading("H"),
            .bullet([.init("Key:", bold: true), .init(" text")]),
        ])
    }

    func testStepsAndFigures() {
        let blocks = UserManual.blocks("1. **Do** it\n12. Twelve\n![Tiles](images/tile-legend.svg)\n2.5 kg\n![x](elsewhere.svg)\n")
        XCTAssertEqual(blocks, [
            .step(1, [.init("Do", bold: true), .init(" it")]),
            .step(12, [.init("Twelve")]),
            .figure(.legend, caption: "Tiles"),
            .paragraph([.init("2.5 kg")]),
        ])
    }

    func testQuickStartUsesEveryFigureOnce() {
        let figures = UserManual.blocks().compactMap { block -> ManualFigure? in
            if case .figure(let figure, _) = block { return figure } else { return nil }
        }
        XCTAssertEqual(figures.sorted { $0.rawValue < $1.rawValue }, ManualFigure.allCases.sorted { $0.rawValue < $1.rawValue })
        let steps = UserManual.blocks().compactMap { block -> Int? in
            if case .step(let number, _) = block { return number } else { return nil }
        }
        XCTAssertEqual(steps, [1, 2, 3, 4, 5])
    }

    func testUnpairedBoldStaysPlain() {
        XCTAssertEqual(UserManual.spans("a **b"), [.init("a "), .init("**b")])
    }

    func testManualHasEverySection() {
        let headings = UserManual.blocks().compactMap { block -> String? in
            if case .heading(let text) = block { return text } else { return nil }
        }
        XCTAssertEqual(headings.first, "Quick start")
        XCTAssertTrue(headings.contains("Keyboard and mouse shortcuts"))
        XCTAssertTrue(headings.contains("Manage displays and spaces"))
        XCTAssertEqual(UserManual.blocks().first, .title("Navspaces User Manual"))
    }
}
