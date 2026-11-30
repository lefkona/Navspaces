import AppKit
import NavspacesCore

/// Draws the user manual's pictures (`ManualFigure`) with AppKit. Tiles are
/// drawn by `TileArt`, exactly as in the menu bar. The images draw when shown,
/// with semantic colours, so they follow light and dark mode.
@MainActor
enum FigureArt {
    /// The picture as an image of its natural size (`ManualFigure.width` × `height` points).
    static func image(_ figure: ManualFigure, description: String) -> NSImage {
        let size = NSSize(width: ManualFigure.width, height: figure.height)
        let image = NSImage(size: size, flipped: true) { _ in
            MainActor.assumeIsolated {
                for shape in figure.shapes { draw(shape) }
            }
            return true
        }
        // Drawn afresh every time, so a switch to Dark mode shows at once.
        image.cacheMode = .never
        image.accessibilityDescription = description
        return image
    }

    /// A figure rectangle as an AppKit one (the image is flipped, so y still grows down).
    private static func rect(_ r: FigureRect) -> NSRect {
        NSRect(x: r.x, y: r.y, width: r.width, height: r.height)
    }

    /// The semantic macOS colour for a figure colour.
    private static func color(_ color: FigureColor) -> NSColor {
        switch color {
        case .label: return .labelColor
        case .secondary: return .secondaryLabelColor
        case .tertiary: return .tertiaryLabelColor
        case .orange: return Palette.strong
        case .accent: return .controlAccentColor
        case .red: return Palette.failed
        case .amber: return Palette.warning
        case .white: return .white
        case .blue: return .systemBlue
        case .green: return .systemGreen
        case .purple: return .systemPurple
        }
    }

    /// The system font at a figure's size and weight.
    private static func font(_ size: Double, _ weight: FigureShape.Weight) -> NSFont {
        let weights: [FigureShape.Weight: NSFont.Weight] = [.regular: .regular, .medium: .medium,
                                                           .semibold: .semibold, .bold: .bold]
        return NSFont.systemFont(ofSize: size, weight: weights[weight] ?? .regular)
    }

    /// Draws `text` with its top at `y`; `x` is its left edge, centre or right edge.
    private static func text(_ text: String, x: Double, y: Double, font: NSFont, color: NSColor,
                             align: FigureShape.Align) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let width = (text as NSString).size(withAttributes: attributes).width
        let left = align == .left ? x : (align == .center ? x - width / 2 : x - width)
        (text as NSString).draw(at: NSPoint(x: left, y: y), withAttributes: attributes)
    }

    /// Draws `text` centred in `box`.
    private static func centred(_ text: String, in box: NSRect, font: NSFont, color: NSColor) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let size = (text as NSString).size(withAttributes: attributes)
        (text as NSString).draw(at: NSPoint(x: box.midX - size.width / 2, y: box.midY - size.height / 2),
                                withAttributes: attributes)
    }

    /// Draws one shape into the current (flipped) graphics context.
    private static func draw(_ shape: FigureShape) {
        switch shape {
        case let .panel(r, radius, style):
            panel(rect(r), radius: radius, style: style)
        case let .text(value, x, y, size, weight, c, align):
            text(value, x: x, y: y, font: font(size, weight), color: color(c), align: align)
        case let .tile(label, state, frame, fullScreen, failed):
            let states: [FigureShape.TileState: TileModel.State] = [.strong: .strong, .pale: .pale, .normal: .normal]
            let model = TileModel(target: .space(0), number: label, name: label, state: states[state] ?? .normal,
                                  isFullScreen: fullScreen, failed: failed, accessibilityLabel: label)
            TileArt.drawTile(model, in: rect(frame))
        case let .warning(frame):
            TileArt.drawWarning(in: rect(frame))
        case let .cell(number, name, frame, strong):
            cell(number: number, name: name, in: rect(frame), strong: strong)
        case let .placeholder(label, frame):
            let box = rect(frame)
            let path = NSBezierPath(roundedRect: box.insetBy(dx: 1, dy: 1), xRadius: 6, yRadius: 6)
            path.lineWidth = 1
            path.setLineDash([3, 2], count: 2, phase: 0)
            NSColor.separatorColor.setStroke()
            path.stroke()
            text(label, x: box.minX + 8, y: box.midY - 6.5, font: .systemFont(ofSize: 10),
                 color: .tertiaryLabelColor, align: .left)
        case let .checkbox(x, y, on):
            let box = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: 16, height: 16), xRadius: 4, yRadius: 4)
            if on {
                NSColor.controlAccentColor.setFill()
                box.fill()
                let tick = NSBezierPath()
                tick.move(to: NSPoint(x: x + 4, y: y + 8.5))
                tick.line(to: NSPoint(x: x + 7, y: y + 11.5))
                tick.line(to: NSPoint(x: x + 12.5, y: y + 5))
                tick.lineWidth = 2
                tick.lineCapStyle = .round
                tick.lineJoinStyle = .round
                NSColor.white.setStroke()
                tick.stroke()
            } else {
                NSColor.separatorColor.setStroke()
                box.stroke()
            }
        case let .toggle(x, y, on):
            let track = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: 32, height: 18), xRadius: 9, yRadius: 9)
            (on ? NSColor.controlAccentColor : NSColor.separatorColor).setFill()
            track.fill()
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: (on ? x + 23 : x + 9) - 7, y: y + 2, width: 14, height: 14)).fill()
        case let .appIcon(letter, c, frame):
            let box = rect(frame)
            color(c).setFill()
            NSBezierPath(roundedRect: box, xRadius: box.width * 0.22, yRadius: box.width * 0.22).fill()
            centred(letter, in: box, font: .systemFont(ofSize: box.height * 0.55, weight: .bold), color: .white)
        case let .pointer(x, y):
            let path = NSBezierPath()
            for (index, point) in FigureShape.pointerOutline.enumerated() {
                let p = NSPoint(x: x + point.0, y: y + point.1)
                if index == 0 { path.move(to: p) } else { path.line(to: p) }
            }
            path.close()
            path.lineJoinStyle = .round
            path.lineWidth = 1
            NSColor.white.setFill()
            path.fill()
            NSColor.black.setStroke()
            path.stroke()
        case let .arrow(fromX, toX, y):
            let path = NSBezierPath()
            path.move(to: NSPoint(x: fromX, y: y))
            path.line(to: NSPoint(x: toX, y: y))
            path.move(to: NSPoint(x: toX - 7, y: y - 6))
            path.line(to: NSPoint(x: toX, y: y))
            path.line(to: NSPoint(x: toX - 7, y: y + 6))
            path.lineWidth = 2
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            NSColor.secondaryLabelColor.setStroke()
            path.stroke()
        }
    }

    /// A rounded background: a window, menu bar, row, display or glow.
    private static func panel(_ box: NSRect, radius: Double, style: FigureShape.PanelStyle) {
        let path = NSBezierPath(roundedRect: box.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
        let fill: NSColor
        var stroke: NSColor? = .separatorColor
        switch style {
        case .card: fill = .controlBackgroundColor
        case .bar: fill = NSColor.labelColor.withAlphaComponent(0.06)
        case .row: fill = NSColor.labelColor.withAlphaComponent(0.03)
        case .screen:
            fill = NSColor.labelColor.withAlphaComponent(0.1)
            stroke = .secondaryLabelColor
            path.lineWidth = 2
        case .glow:
            fill = NSColor.controlAccentColor.withAlphaComponent(0.22)
            stroke = nil
        }
        fill.setFill()
        path.fill()
        if let stroke {
            stroke.setStroke()
            path.stroke()
        }
    }

    /// A Space in the Manage window, as `TileView` draws it: number, then name;
    /// strong orange when it's on screen. A name alone (a heading) is centred.
    private static func cell(number: String, name: String, in box: NSRect, strong: Bool) {
        let path = NSBezierPath(roundedRect: box.insetBy(dx: 0.75, dy: 0.75), xRadius: 6, yRadius: 6)
        path.lineWidth = 1.5
        if strong {
            Palette.strong.setFill()
            path.fill()
            Palette.strong.setStroke()
        } else {
            NSColor.separatorColor.setStroke()
        }
        path.stroke()
        let textColor: NSColor = strong ? .black : .labelColor
        let nameFont = NSFont.systemFont(ofSize: number.isEmpty ? 12 : 11, weight: strong ? .bold : .medium)
        if number.isEmpty {
            centred(name, in: box, font: nameFont, color: textColor)
            return
        }
        text(number, x: box.minX + 9, y: box.midY - 6.5, font: Metrics.numberFont(1),
             color: strong ? NSColor.black.withAlphaComponent(0.7) : .secondaryLabelColor, align: .left)
        text(name, x: box.minX + 22, y: box.midY - 7, font: nameFont, color: textColor, align: .left)
    }
}
