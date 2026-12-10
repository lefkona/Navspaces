import AppKit

/// A short message under the tiles, e.g. why a switch failed. Hides itself.
@MainActor
final class MessagePanel: FloatingPanel {
    /// How long a message stays on screen.
    static let showDuration: TimeInterval = 6
    private let label = NSTextField(wrappingLabelWithString: "")
    private var hide: DispatchWorkItem?

    /// A panel that ignores the mouse, so it never gets in the way of a click.
    init() {
        super.init(size: NSSize(width: 420, height: 40))
        ignoresMouseEvents = true

        let box = PanelBoxView(cornerRadius: 8)
        box.border = Palette.warning
        label.font = NSFont.systemFont(ofSize: 12)
        label.textColor = .labelColor
        label.setAccessibilityRole(.staticText)
        box.addSubview(label)
        contentView = box
    }

    /// Shows `message` centred under `barFrame` (kept on its screen), announces
    /// it to VoiceOver, and hides it after `showDuration`.
    func show(_ message: String, below barFrame: NSRect) {
        label.stringValue = message
        let width: CGFloat = 420
        label.preferredMaxLayoutWidth = width - 24
        let height = ceil(label.intrinsicContentSize.height) + 18
        label.frame = NSRect(x: 12, y: 9, width: width - 24, height: height - 18)
        var x = barFrame.midX - width / 2
        let anchor = NSPoint(x: barFrame.midX, y: barFrame.midY)
        if let visible = NSScreen.screens.first(where: { $0.frame.contains(anchor) })?.visibleFrame {
            x = min(max(x, visible.minX + 6), visible.maxX - width - 6)
        }
        setFrame(NSRect(x: x, y: barFrame.minY - height - 6, width: width, height: height), display: true)
        orderFrontRegardless()
        NSAccessibility.post(element: label, notification: .announcementRequested,
                             userInfo: [.announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue])

        hide?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.orderOut(nil) }
        }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.showDuration, execute: work)
    }
}
