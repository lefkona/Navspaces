import XCTest
@testable import NavspacesCore

final class ManualFigureTests: XCTestCase {
    /// The repository's `docs` folder.
    static let docs = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs")

    /// The SVGs in docs/images are generated from the same shapes the app draws.
    /// After changing a figure, write them again with:
    ///     UPDATE_FIGURES=1 swift test --filter ManualFigureTests
    func testSVGFilesMatchTheFigures() throws {
        let update = ProcessInfo.processInfo.environment["UPDATE_FIGURES"] == "1"
        for figure in ManualFigure.allCases {
            let url = Self.docs.appendingPathComponent(figure.path)
            if update {
                try figure.svg.write(to: url, atomically: true, encoding: .utf8)
                continue
            }
            let file = try String(contentsOf: url, encoding: .utf8)
            XCTAssertEqual(file, figure.svg, "\(figure.path) is out of date: run UPDATE_FIGURES=1 swift test --filter ManualFigureTests")
        }
    }

    func testPathsRoundTrip() {
        for figure in ManualFigure.allCases {
            XCTAssertEqual(ManualFigure(path: figure.path), figure)
        }
        XCTAssertNil(ManualFigure(path: "images/unknown.svg"))
    }

    func testShapesStayInsideTheFigure() {
        for figure in ManualFigure.allCases {
            for shape in figure.shapes {
                guard let frame = Self.frame(of: shape) else { continue }
                XCTAssertGreaterThanOrEqual(frame.x, 0, "\(figure) \(shape)")
                XCTAssertGreaterThanOrEqual(frame.y, 0, "\(figure) \(shape)")
                XCTAssertLessThanOrEqual(frame.x + frame.width, ManualFigure.width, "\(figure) \(shape)")
                XCTAssertLessThanOrEqual(frame.y + frame.height, figure.height, "\(figure) \(shape)")
            }
        }
    }

    func testSVGIsSelfContained() {
        for figure in ManualFigure.allCases {
            let svg = figure.svg
            XCTAssertTrue(svg.hasPrefix("<svg xmlns=\"http://www.w3.org/2000/svg\""))
            XCTAssertFalse(svg.contains("<script"), "\(figure)")
            XCTAssertFalse(svg.contains("href"), "\(figure)")
            XCTAssertTrue(svg.contains("prefers-color-scheme: dark"), "\(figure)")
        }
    }

    func testNumbersUseADotAndNoTrailingZeros() {
        XCTAssertEqual(SVG.num(12), "12")
        XCTAssertEqual(SVG.num(0.75), "0.75")
        XCTAssertEqual(SVG.num(1.5), "1.5")
        XCTAssertEqual(SVG.num(-0.001), "0")
    }

    func testEscapesText() {
        XCTAssertEqual(SVG.escape("A & <b> \"c\""), "A &amp; &lt;b&gt; &quot;c&quot;")
    }

    /// The area a shape covers, where it has one.
    static func frame(of shape: FigureShape) -> FigureRect? {
        switch shape {
        case let .panel(r, _, _), let .tile(_, _, r, _, _), let .warning(r), let .cell(_, _, r, _),
             let .placeholder(_, r), let .appIcon(_, _, r):
            return r
        case let .checkbox(x, y, _):
            return FigureRect(x, y, 16, 16)
        case let .toggle(x, y, _):
            return FigureRect(x, y, 32, 18)
        case let .pointer(x, y):
            return FigureRect(x, y, 12, 19)
        case .text, .arrow:
            return nil
        }
    }
}
