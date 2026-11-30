import Foundation

/// The pictures in the user manual's quick start, described once as simple
/// shapes. The app draws them with AppKit (`FigureArt`, using the real tile
/// drawing) and `svg` writes the same picture for `docs/images`, so the manual
/// in the app and the one on GitHub show the same thing. A unit test checks
/// that the SVG files match.
///
/// Coordinates are points with the origin at the top left and y growing down.
public enum ManualFigure: String, CaseIterable, Sendable {
    case menuBar = "quick-start-menu-bar"
    case shortcuts = "quick-start-shortcuts"
    case accessibility = "quick-start-accessibility"
    case names = "quick-start-names"
    case click = "quick-start-click"
    case hover = "quick-start-hover"
    case legend = "tile-legend"

    /// Where the picture lives, relative to `docs/` (and as the manual's Markdown names it).
    public var path: String { "images/\(rawValue).svg" }

    /// The figure a Markdown image path names, if it's one of these.
    public init?(path: String) {
        guard let figure = Self.allCases.first(where: { $0.path == path }) else { return nil }
        self = figure
    }

    /// Every picture is this wide, so they line up in the manual window.
    public static let width: Double = 520

    /// The picture's height in points.
    public var height: Double {
        switch self {
        case .menuBar: return 62
        case .shortcuts: return 128
        case .accessibility: return 92
        case .names: return 154
        case .click: return 124
        case .hover: return 168
        case .legend: return 72
        }
    }
}

/// A rectangle in a figure (origin top left).
public struct FigureRect: Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(_ x: Double, _ y: Double, _ width: Double, _ height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    /// Horizontal centre.
    public var midX: Double { x + width / 2 }
    /// Vertical centre.
    public var midY: Double { y + height / 2 }
}

/// The colours a figure uses. Each has a light and a dark version (the app
/// takes them from macOS's semantic colours, the SVG from a CSS media query).
public enum FigureColor: String, CaseIterable, Sendable {
    case label, secondary, tertiary, orange, accent, red, amber, white, blue, green, purple
}

/// One element of a figure.
public enum FigureShape: Equatable, Sendable {
    /// A rounded background area.
    public enum PanelStyle: String, Sendable {
        /// A window or list: the lightest background, thin border.
        case card
        /// A menu bar.
        case bar
        /// A row inside a card.
        case row
        /// A display: grey, thicker border.
        case screen
        /// The glow under the pointer in the apps column.
        case glow
    }

    /// How a menu bar tile is coloured (the same three states as the app's tiles).
    public enum TileState: String, Sendable {
        /// The display you're working on shows it: strong orange.
        case strong
        /// Only another display shows it: pale orange.
        case pale
        /// Not on screen.
        case normal
    }

    /// Font weight of a text.
    public enum Weight: String, Sendable {
        case regular, medium, semibold, bold
    }

    /// Which point of the text `x` names.
    public enum Align: String, Sendable {
        case left, center, right
    }

    case panel(FigureRect, radius: Double, style: PanelStyle)
    /// `y` is the top of the text.
    case text(String, x: Double, y: Double, size: Double, weight: Weight, color: FigureColor, align: Align)
    /// A square menu bar tile with its number or label.
    case tile(String, state: TileState, frame: FigureRect, fullScreen: Bool = false, failed: Bool = false)
    /// The amber "!" after the tiles.
    case warning(FigureRect)
    /// A Space in the Manage window: its number and name; strong when on screen.
    case cell(number: String, name: String, frame: FigureRect, strong: Bool)
    /// A dashed "Not assigned" cell in the Manage window.
    case placeholder(String, frame: FigureRect)
    /// A ticked (or empty) 16-point tick box; `x`, `y` is its top left.
    case checkbox(x: Double, y: Double, on: Bool)
    /// A 32 × 18 on/off switch; `x`, `y` is its top left.
    case toggle(x: Double, y: Double, on: Bool)
    /// A made-up app icon: a coloured rounded square with a letter.
    case appIcon(String, color: FigureColor, frame: FigureRect)
    /// The mouse pointer, its tip at `x`, `y`.
    case pointer(x: Double, y: Double)
    /// A horizontal arrow from `fromX` to `toX`.
    case arrow(fromX: Double, toX: Double, y: Double)
}

extension ManualFigure {
    /// What the picture is made of, back to front.
    public var shapes: [FigureShape] {
        switch self {
        case .menuBar: return Self.menuBarShapes
        case .shortcuts: return Self.shortcutShapes
        case .accessibility: return Self.accessibilityShapes
        case .names: return Self.nameShapes
        case .click: return Self.clickShapes
        case .hover: return Self.hoverShapes
        case .legend: return Self.legendShapes
        }
    }

    /// A menu bar with three logical spaces (1 on screen) and a full-screen app.
    static var menuBarShapes: [FigureShape] {
        [
            .panel(FigureRect(0, 4, 520, 30), radius: 7, style: .bar),
            .text("File    Edit    View    Window", x: 16, y: 11, size: 12, weight: .regular, color: .secondary, align: .left),
            .tile("1", state: .strong, frame: FigureRect(248, 9, 20, 20)),
            .tile("2", state: .normal, frame: FigureRect(271, 9, 20, 20)),
            .tile("3", state: .normal, frame: FigureRect(294, 9, 20, 20)),
            .tile("FS", state: .normal, frame: FigureRect(340, 9, 20, 20), fullScreen: true),
            .text("Wi-Fi    Sat 17:20", x: 504, y: 11, size: 12, weight: .regular, color: .label, align: .right),
            .text("your logical spaces", x: 281, y: 42, size: 10, weight: .medium, color: .secondary, align: .center),
            .text("a full-screen app", x: 372, y: 42, size: 10, weight: .medium, color: .secondary, align: .left),
        ]
    }

    /// System Settings' Mission Control shortcuts with desktops 1–3 ticked.
    static var shortcutShapes: [FigureShape] {
        var shapes: [FigureShape] = [
            .panel(FigureRect(0, 0, 520, 128), radius: 10, style: .card),
            .text("Keyboard Shortcuts  ›  Mission Control", x: 16, y: 12, size: 12, weight: .semibold,
                  color: .label, align: .left),
        ]
        for number in 1...3 {
            let y = Double(10 + 28 * number)
            shapes += [
                .panel(FigureRect(10, y - 4, 500, 26), radius: 6, style: .row),
                .checkbox(x: 18, y: y, on: true),
                .text("Switch to Desktop \(number)", x: 44, y: y + 1, size: 12, weight: .regular, color: .label, align: .left),
                .text("\u{2303}\(number)", x: 500, y: y + 1, size: 12, weight: .medium, color: .secondary, align: .right),
            ]
        }
        return shapes
    }

    /// Navspaces switched on under Privacy & Security › Accessibility.
    static var accessibilityShapes: [FigureShape] {
        [
            .panel(FigureRect(0, 0, 520, 92), radius: 10, style: .card),
            .text("Privacy & Security  ›  Accessibility", x: 16, y: 12, size: 12, weight: .semibold,
                  color: .label, align: .left),
            .panel(FigureRect(10, 38, 500, 42), radius: 8, style: .row),
            .appIcon("D", color: .orange, frame: FigureRect(22, 47, 24, 24)),
            .text("Navspaces", x: 56, y: 51, size: 13, weight: .medium, color: .label, align: .left),
            .text("only presses Switch to Desktop", x: 446, y: 52, size: 11, weight: .regular,
                  color: .secondary, align: .right),
            .toggle(x: 462, y: 50, on: true),
        ]
    }

    /// Manage displays and spaces: Home, Music and Tech on two displays.
    static var nameShapes: [FigureShape] {
        let columns: [Double] = [146, 270, 394]
        var shapes: [FigureShape] = [
            .panel(FigureRect(0, 0, 520, 154), radius: 10, style: .card),
            .text("MANAGE DISPLAYS AND SPACES", x: 16, y: 12, size: 10, weight: .semibold, color: .secondary, align: .left),
        ]
        for (x, name) in zip(columns, ["Home", "Music", "Tech"]) {
            shapes.append(.cell(number: "", name: name, frame: FigureRect(x, 34, 112, 26), strong: name == "Home"))
        }
        let rows: [(String, [(String, String)?])] = [
            ("BUILT-IN DISPLAY", [("1", "Home"), ("2", "Music"), ("3", "Tech")]),
            ("STUDIO DISPLAY", [("4", "Home"), ("5", "Music"), nil]),
        ]
        for (index, row) in rows.enumerated() {
            let y = 70 + Double(index) * 42
            shapes += [
                .panel(FigureRect(8, y, 504, 36), radius: 11, style: .row),
                .text(row.0, x: 20, y: y + 12, size: 10, weight: .semibold, color: .secondary, align: .left),
            ]
            for (x, cell) in zip(columns, row.1) {
                let frame = FigureRect(x, y + 5, 112, 26)
                if let (number, name) = cell {
                    shapes.append(.cell(number: number, name: name, frame: frame, strong: name == "Home"))
                } else {
                    shapes.append(.placeholder("Not assigned", frame: frame))
                }
            }
        }
        return shapes
    }

    /// A click on tile 2: both displays switch to Music.
    static var clickShapes: [FigureShape] {
        var shapes: [FigureShape] = [
            .panel(FigureRect(0, 0, 520, 124), radius: 10, style: .card),
            .panel(FigureRect(14, 30, 120, 30), radius: 7, style: .bar),
            .tile("1", state: .normal, frame: FigureRect(39, 35, 20, 20)),
            .tile("2", state: .normal, frame: FigureRect(64, 35, 20, 20)),
            .tile("3", state: .normal, frame: FigureRect(89, 35, 20, 20)),
            .pointer(x: 79, y: 51),
            .text("click 2", x: 74, y: 78, size: 11, weight: .medium, color: .secondary, align: .center),
            .arrow(fromX: 148, toX: 186, y: 45),
        ]
        for (x, display) in [(200.0, "Built-in display"), (358.0, "Studio display")] {
            shapes += [
                .panel(FigureRect(x, 10, 150, 86), radius: 6, style: .screen),
                .panel(FigureRect(x + 3, 13, 144, 18), radius: 3, style: .bar),
                .tile("1", state: .normal, frame: FigureRect(x + 98, 16, 12, 12)),
                .tile("2", state: .strong, frame: FigureRect(x + 113, 16, 12, 12)),
                .tile("3", state: .normal, frame: FigureRect(x + 128, 16, 12, 12)),
                .text("Music", x: x + 75, y: 52, size: 16, weight: .semibold, color: .label, align: .center),
                .text(display, x: x + 75, y: 102, size: 10, weight: .medium, color: .secondary, align: .center),
            ]
        }
        return shapes
    }

    /// Resting on tile 1 opens the apps column under it.
    static var hoverShapes: [FigureShape] {
        var shapes: [FigureShape] = [
            .panel(FigureRect(0, 0, 520, 30), radius: 7, style: .bar),
            .tile("1", state: .strong, frame: FigureRect(200, 5, 20, 20)),
            .tile("2", state: .normal, frame: FigureRect(223, 5, 20, 20)),
            .tile("3", state: .normal, frame: FigureRect(246, 5, 20, 20)),
            .panel(FigureRect(196, 36, 172, 128), radius: 8, style: .card),
            .text("Home", x: 207, y: 45, size: 11, weight: .semibold, color: .secondary, align: .left),
            .panel(FigureRect(203, 64, 158, 28), radius: 5, style: .glow),
        ]
        for (index, app) in [("Mail", FigureColor.blue), ("Notes", .orange), ("Music", .purple)].enumerated() {
            let y = 66 + Double(index) * 32
            shapes += [
                .appIcon(String(app.0.prefix(1)), color: app.1, frame: FigureRect(209, y + 2, 20, 20)),
                .text(app.0, x: 237, y: y + 5, size: 12, weight: .regular, color: .label, align: .left),
            ]
        }
        shapes.append(.pointer(x: 216, y: 20))
        return shapes
    }

    /// Every look a tile can have, each with what it means.
    static var legendShapes: [FigureShape] {
        let frame = FigureRect(0, 12, 26, 26)
        let items: [(FigureShape, String)] = [
            (.tile("1", state: .strong, frame: frame), "This display"),
            (.tile("2", state: .pale, frame: frame), "Other display"),
            (.tile("3", state: .normal, frame: frame), "Not shown"),
            (.tile("FS", state: .normal, frame: frame, fullScreen: true), "Full-screen app"),
            (.tile("4", state: .normal, frame: frame, failed: true), "Didn't switch"),
            (.warning(frame), "Setup to fix"),
        ]
        var shapes: [FigureShape] = [.panel(FigureRect(0, 0, 520, 72), radius: 10, style: .card)]
        let slot = ManualFigure.width / Double(items.count)
        for (index, item) in items.enumerated() {
            let center = slot * (Double(index) + 0.5)
            shapes.append(item.0.movedTo(midX: center))
            shapes.append(.text(item.1, x: center, y: 46, size: 10, weight: .medium, color: .secondary, align: .center))
        }
        return shapes
    }
}

extension FigureShape {
    /// A tile or "!" centred on `midX` (other shapes are returned unchanged).
    func movedTo(midX: Double) -> FigureShape {
        /// `r` moved sideways so its centre is at `midX`.
        func moved(_ r: FigureRect) -> FigureRect { FigureRect(midX - r.width / 2, r.y, r.width, r.height) }
        switch self {
        case let .tile(label, state, frame, fullScreen, failed):
            return .tile(label, state: state, frame: moved(frame), fullScreen: fullScreen, failed: failed)
        case let .warning(frame):
            return .warning(moved(frame))
        default:
            return self
        }
    }
}

// MARK: - SVG

extension ManualFigure {
    /// Light and dark values of every `FigureColor`, as CSS colours.
    static let palette: [FigureColor: (light: String, dark: String)] = [
        .label: ("#1d1d1f", "#f5f5f7"), .secondary: ("#6e6e73", "#a1a1a6"), .tertiary: ("#aeaeb2", "#636366"),
        .orange: ("#ff9500", "#ff9f0a"), .accent: ("#007aff", "#0a84ff"), .red: ("#ff3b30", "#ff453a"),
        .amber: ("#a05a00", "#ffb340"), .white: ("#ffffff", "#ffffff"), .blue: ("#0a84ff", "#0a84ff"),
        .green: ("#30d158", "#30d158"), .purple: ("#bf5af2", "#bf5af2"),
    ]

    /// Panel backgrounds and borders, light and dark.
    static let panelColors: [FigureShape.PanelStyle: (fill: (String, String), stroke: (String, String)?)] = [
        .card: (("#ffffff", "#1e1e1e"), ("#d2d2d7", "#3a3a3c")),
        .bar: (("#f2f2f7", "#2c2c2e"), ("#d2d2d7", "#3a3a3c")),
        .row: (("#f7f7f9", "#262628"), ("#e5e5ea", "#333335")),
        .screen: (("#e5e5ea", "#3a3a3c"), ("#8e8e93", "#8e8e93")),
        .glow: (("#007aff38", "#0a84ff38"), nil),
    ]

    /// The picture as a self-contained SVG file (no scripts, no external files),
    /// light or dark following the viewer's system setting.
    public var svg: String {
        var light: [String] = []
        var dark: [String] = []
        for color in FigureColor.allCases {
            guard let value = Self.palette[color] else { continue }
            light.append("--\(color.rawValue):\(value.light)")
            dark.append("--\(color.rawValue):\(value.dark)")
        }
        for style in [FigureShape.PanelStyle.card, .bar, .row, .screen, .glow] {
            guard let value = Self.panelColors[style] else { continue }
            light.append("--\(style.rawValue):\(value.fill.0)")
            dark.append("--\(style.rawValue):\(value.fill.1)")
            if let stroke = value.stroke {
                light.append("--\(style.rawValue)-line:\(stroke.0)")
                dark.append("--\(style.rawValue)-line:\(stroke.1)")
            }
        }
        var out = """
        <svg xmlns="http://www.w3.org/2000/svg" width="\(SVG.num(Self.width))" height="\(SVG.num(height))" \
        viewBox="0 0 \(SVG.num(Self.width)) \(SVG.num(height))">
        <style>
        svg{\(light.joined(separator: ";"))}
        @media (prefers-color-scheme: dark){svg{\(dark.joined(separator: ";"))}}
        text{font-family:-apple-system,BlinkMacSystemFont,"Helvetica Neue",Helvetica,Arial,sans-serif}
        </style>

        """
        for shape in shapes { out += SVG.element(shape) + "\n" }
        out += "</svg>\n"
        return out
    }
}

/// Turns figure shapes into SVG elements. Mirrors the app's drawing
/// (`TileArt`, `FigureArt`): same sizes, line widths and colours.
enum SVG {
    /// A number without trailing zeros, always with a dot (never the user's locale).
    static func num(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text == "-0" ? "0" : text
    }

    /// Escapes text for XML.
    static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// The CSS variable holding a figure colour (light or dark).
    static func color(_ color: FigureColor) -> String { "var(--\(color.rawValue))" }

    /// A rounded `<rect>` with inline CSS.
    static func rect(_ r: FigureRect, radius: Double, style: String) -> String {
        "<rect x=\"\(num(r.x))\" y=\"\(num(r.y))\" width=\"\(num(r.width))\" height=\"\(num(r.height))\" "
            + "rx=\"\(num(radius))\" style=\"\(style)\"/>"
    }

    /// The CSS font weight.
    static func weight(_ weight: FigureShape.Weight) -> Int {
        switch weight {
        case .regular: return 400
        case .medium: return 500
        case .semibold: return 600
        case .bold: return 700
        }
    }

    /// Text whose top is at `y` (the baseline sits about 0.8 of the size lower).
    static func text(_ text: String, x: Double, y: Double, size: Double, weight w: FigureShape.Weight,
                     color: String, align: FigureShape.Align, extra: String = "") -> String {
        let anchor = align == .left ? "start" : (align == .center ? "middle" : "end")
        return "<text x=\"\(num(x))\" y=\"\(num(y + size * 0.8))\" font-size=\"\(num(size))\" "
            + "font-weight=\"\(weight(w))\" text-anchor=\"\(anchor)\" style=\"fill:\(color)\(extra)\">\(escape(text))</text>"
    }

    /// Text centred in a rectangle.
    static func centred(_ text: String, in r: FigureRect, size: Double, weight w: FigureShape.Weight,
                        color: String) -> String {
        self.text(text, x: r.midX, y: r.midY - size * 0.47, size: size, weight: w, color: color, align: .center)
    }

    /// The SVG for one shape (one or a few elements).
    static func element(_ shape: FigureShape) -> String {
        switch shape {
        case let .panel(r, radius, style):
            var css = "fill:var(--\(style.rawValue))"
            if style == .screen {
                css += ";stroke:var(--screen-line);stroke-width:2"
            } else if style != .glow {
                css += ";stroke:var(--\(style.rawValue)-line);stroke-width:1"
            }
            return rect(r, radius: radius, style: css)
        case let .text(value, x, y, size, w, c, align):
            return text(value, x: x, y: y, size: size, weight: w, color: color(c), align: align)
        case let .tile(label, state, frame, fullScreen, failed):
            return tile(label, state: state, frame: frame, fullScreen: fullScreen, failed: failed)
        case let .warning(r):
            let box = FigureRect(r.x + 0.75, r.y + 0.75, r.width - 1.5, r.height - 1.5)
            return rect(box, radius: 3.5, style: "fill:none;stroke:\(color(.amber));stroke-width:1.2") + "\n"
                + centred("!", in: r, size: 0.65 * r.height, weight: .bold, color: color(.amber))
        case let .cell(number, name, r, strong):
            let box = FigureRect(r.x + 0.75, r.y + 0.75, r.width - 1.5, r.height - 1.5)
            let fill = strong ? color(.orange) : "none"
            let line = strong ? color(.orange) : "var(--card-line)"
            var out = rect(box, radius: 6, style: "fill:\(fill);stroke:\(line);stroke-width:1.5")
            let textColor = strong ? "#000000" : color(.label)
            let nameWeight: FigureShape.Weight = strong ? .bold : .medium
            if number.isEmpty {
                out += "\n" + centred(name, in: r, size: 12, weight: nameWeight, color: textColor)
            } else {
                let numberColor = strong ? "#000000b3" : color(.secondary)
                out += "\n" + text(number, x: r.x + 9, y: r.midY - 5, size: 10, weight: .regular, color: numberColor,
                                   align: .left)
                out += "\n" + text(name, x: r.x + 22, y: r.midY - 5.5, size: 11, weight: nameWeight, color: textColor,
                                   align: .left)
            }
            return out
        case let .placeholder(label, r):
            return rect(FigureRect(r.x + 1, r.y + 1, r.width - 2, r.height - 2), radius: 6,
                        style: "fill:none;stroke:var(--card-line);stroke-width:1;stroke-dasharray:3 2") + "\n"
                + text(label, x: r.x + 8, y: r.midY - 5, size: 10, weight: .regular, color: color(.tertiary), align: .left)
        case let .checkbox(x, y, on):
            let box = rect(FigureRect(x, y, 16, 16), radius: 4,
                           style: on ? "fill:\(color(.accent))" : "fill:none;stroke:var(--card-line);stroke-width:1")
            guard on else { return box }
            return box + "\n<path d=\"M\(num(x + 4)) \(num(y + 8.5)) L\(num(x + 7)) \(num(y + 11.5)) "
                + "L\(num(x + 12.5)) \(num(y + 5))\" style=\"fill:none;stroke:#ffffff;stroke-width:2;"
                + "stroke-linecap:round;stroke-linejoin:round\"/>"
        case let .toggle(x, y, on):
            let track = rect(FigureRect(x, y, 32, 18), radius: 9,
                             style: "fill:\(on ? color(.accent) : "var(--card-line)")")
            let knobX = on ? x + 23 : x + 9
            return track + "\n<circle cx=\"\(num(knobX))\" cy=\"\(num(y + 9))\" r=\"7\" style=\"fill:#ffffff\"/>"
        case let .appIcon(letter, c, r):
            return rect(r, radius: r.width * 0.22, style: "fill:\(color(c))") + "\n"
                + centred(letter, in: r, size: r.height * 0.55, weight: .bold, color: "#ffffff")
        case let .pointer(x, y):
            let points = FigureShape.pointerOutline.map { "\(num(x + $0.0)),\(num(y + $0.1))" }.joined(separator: " ")
            return "<polygon points=\"\(points)\" style=\"fill:#ffffff;stroke:#000000;stroke-width:1;"
                + "stroke-linejoin:round\"/>"
        case let .arrow(fromX, toX, y):
            return "<path d=\"M\(num(fromX)) \(num(y)) L\(num(toX)) \(num(y)) M\(num(toX - 7)) \(num(y - 6)) "
                + "L\(num(toX)) \(num(y)) L\(num(toX - 7)) \(num(y + 6))\" style=\"fill:none;stroke:\(color(.secondary));"
                + "stroke-width:2;stroke-linecap:round;stroke-linejoin:round\"/>"
        }
    }

    /// A menu bar tile, as `TileArt.drawTile` draws it.
    static func tile(_ label: String, state: FigureShape.TileState, frame r: FigureRect, fullScreen: Bool,
                     failed: Bool) -> String {
        var lineWidth = 1.2
        var fill = "none"
        var stroke: String
        var textColor = color(.label)
        switch state {
        case .strong:
            fill = color(.orange)
            stroke = color(.orange)
            textColor = "#000000"
        case .pale:
            fill = color(.orange) + ";fill-opacity:0.35"
            stroke = color(.orange)
            lineWidth = 1.6
        case .normal:
            stroke = color(.label) + ";stroke-opacity:0.45"
        }
        if failed {
            stroke = color(.red)
            lineWidth = 2
        }
        let inset = lineWidth / 2 + 0.15
        let box = FigureRect(r.x + inset, r.y + inset, r.width - 2 * inset, r.height - 2 * inset)
        var css = "fill:\(fill);stroke:\(stroke);stroke-width:\(num(lineWidth))"
        if fullScreen { css += ";stroke-dasharray:2 1.5" }
        let size = (label.count > 1 ? 0.5 : 0.6) * r.height
        return rect(box, radius: 3.5, style: css) + "\n"
            + centred(label, in: r, size: size, weight: state == .normal ? .medium : .bold, color: textColor)
    }
}

extension FigureShape {
    /// The arrow pointer's outline, its tip at (0, 0).
    public static let pointerOutline: [(Double, Double)] = [
        (0, 0), (0, 16), (4, 12.5), (6.8, 18.5), (9.4, 17.4), (6.7, 11.4), (11.5, 11.4),
    ]
}
