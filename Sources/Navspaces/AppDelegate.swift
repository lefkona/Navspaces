import AppKit
import NavspacesCore

@MainActor
/// Owns every part of the app and wires them together: the Space monitor, the
/// switcher, the menu bar tiles (`BarController`), the menu, the Manage and
/// manual windows, and the setup check.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let prefs = Preferences()
    private let monitor = SpaceMonitor()
    private lazy var switcher = SpaceSwitcher(monitor: monitor)
    private lazy var bar = BarController(prefs: prefs, monitor: monitor, switcher: switcher)
    private let menu = NSMenu()
    private lazy var manageWindow = ManageWindowController(bar: bar)
    private lazy var manualWindow = ManualWindowController()
    /// Connected displays, to notice one being plugged in or unplugged.
    private var displays: Set<String> = []
    /// The pending soft restart after a display change.
    private var resetWork: DispatchWorkItem?
    /// macOS moves Spaces between displays for a moment after a change.
    private static let resetDelay: TimeInterval = 1

    /// Connects the callbacks, then starts watching Spaces and displays.
    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.delegate = self
        bar.onMenu = { [weak self] view in self?.openMenu(under: view) }
        bar.needsAttention = { [weak self] in self?.setupIssues().isEmpty == false }
        bar.onWarningClick = { [weak self] in self?.showSetupCheck() }
        monitor.onRefresh = { [weak self] snapshot in self?.bar.show(snapshot) }
        bar.onChange = { [weak self] in self?.manageWindow.reload() }
        monitor.start()
        bar.setDragWatching(bar.dragsWindows)
        displays = Self.connectedDisplays()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        log.notice("Started")
    }

    // MARK: Display connected or disconnected

    /// Redraws the Spaces from scratch shortly after a display is connected or
    /// disconnected (not on resolution or arrangement changes).
    @objc private func screensChanged() {
        let now = Self.connectedDisplays()
        guard now != displays else { return }
        displays = now
        log.notice("Display connected or disconnected")
        resetWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.bar.reset() }
        }
        resetWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.resetDelay, execute: work)
    }

    /// Identifiers of the displays connected now.
    private static func connectedDisplays() -> Set<String> {
        Set(NSScreen.screens.compactMap(Screens.identifier(of:)))
    }

    // MARK: Menu

    /// Opens the menu just under the menu bar (or the floating bar): right-click,
    /// Control-click, or a click between displays. It has no Rename: renaming
    /// is only in Manage displays and spaces.
    ///
    /// Placed under the bottom of the tiles' window, not of the tiles: beside
    /// the notch the menu bar is taller than the tiles, so just under the tiles
    /// is still inside the menu bar, and macOS then hides the menu's first item
    /// behind a scroll arrow.
    private func openMenu(under view: NSView) {
        let left = view.convert(view.bounds, to: nil).minX
        let point = view.convert(NSPoint(x: left, y: -4), from: nil)
        _ = menu.popUp(positioning: nil, at: point, in: view)
    }

    /// Builds the menu each time it opens, so the setup check count is current.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        // First, on its own, bold, a point larger and with an icon: the window
        // for renaming and the on/off settings (Advanced).
        let manage = add(menu, "Manage displays and spaces", #selector(showManageWindow))
        manage.attributedTitle = NSAttributedString(string: manage.title, attributes: [
            .font: NSFont.boldSystemFont(ofSize: NSFont.menuFont(ofSize: 0).pointSize + Self.manageFontStep),
        ])
        manage.image = NSImage(systemSymbolName: Self.manageSymbol, accessibilityDescription: nil)
        // macOS 27 hides menu item images unless the item asks for them. The
        // property is only in the macOS 27 SDK (Swift 6.4); older SDKs skip it.
        #if compiler(>=6.4)
        if #available(macOS 27.0, *) { manage.preferredImageVisibility = .visible }
        #endif
        menu.addItem(.separator())
        let issues = setupIssues().count
        add(menu, issues == 0 ? "Setup check…" : "Setup check… (\(issues) to fix)", #selector(showSetupCheck))
        add(menu, "Refresh now", #selector(refreshNow))
        let help = NSMenu(title: "Help")
        add(help, "Current release", #selector(showRelease))
        add(help, "User manual", #selector(showManual))
        let helpItem = NSMenuItem(title: "Help", action: nil, keyEquivalent: "")
        helpItem.submenu = help
        menu.addItem(helpItem)
        menu.addItem(.separator())
        let info = NSMenuItem(title: "Navspaces \(version) · no network access", action: nil, keyEquivalent: "")
        info.isEnabled = false
        menu.addItem(info)
        if let buildID = BuildID.validated(Bundle.main.object(forInfoDictionaryKey: BuildID.infoKey)) {
            let build = NSMenuItem(title: "Build \(buildID)", action: nil, keyEquivalent: "")
            build.attributedTitle = Self.buildTitle(buildID)
            build.isEnabled = false
            menu.addItem(build)
        }
        add(menu, "Quit Navspaces", #selector(quit), key: "q")
    }

    /// How many points larger than the rest of the menu Manage displays and
    /// spaces is drawn: the smallest step that still shows.
    private static let manageFontStep: CGFloat = 1

    /// The system symbol beside Manage displays and spaces (two displays).
    /// Drawn by macOS, so the app still bundles no image files.
    private static let manageSymbol = "display.2"

    /// "Build <id>", greyed like the version line, with the id's last 4 digits
    /// a weight heavier (medium), so they stand out only slightly. An
    /// attributed title isn't greyed by macOS, so its colour is set here.
    private static func buildTitle(_ id: String) -> NSAttributedString {
        let size = NSFont.menuFont(ofSize: 0).pointSize
        let color = NSColor.disabledControlTextColor
        let (head, tail) = BuildID.emphasis(id)
        let title = NSMutableAttributedString(string: "Build " + head, attributes: [
            .font: NSFont.menuFont(ofSize: size), .foregroundColor: color,
        ])
        title.append(NSAttributedString(string: tail, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: .medium), .foregroundColor: color,
        ]))
        return title
    }

    /// Adds an item that calls `action` on this object, and returns it.
    @discardableResult
    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
        return item
    }

    /// Menu › Refresh now: reads the Space list again.
    @objc private func refreshNow() { bar.refreshNow() }
    /// Menu › Manage displays and spaces.
    @objc private func showManageWindow() { manageWindow.show() }
    /// Menu › Help › User manual.
    @objc private func showManual() { manualWindow.show() }

    /// The version from Info.plist ("dev" when run outside the app bundle).
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }

    /// Help › Current release: the version and what's in it.
    @objc private func showRelease() {
        let alert = NSAlert()
        alert.messageText = "Navspaces \(version)"
        alert.informativeText = "In this release:\n\n"
            + ReleaseNotes.highlights.map { "•  " + $0 }.joined(separator: "\n")
            + "\n\nNo network access. Uses only the Accessibility permission, to press the Switch to Desktop shortcuts."
        alert.addButton(withTitle: "Close")
        alert.addButton(withTitle: "Open User Manual")
        NSApp.activate()
        if alert.runModal() == .alertSecondButtonReturn { manualWindow.show() }
    }

    /// Menu › Quit Navspaces.
    @objc private func quit() { NSApp.terminate(nil) }

    // MARK: Setup check

    /// One line of the setup check.
    struct Check {
        let ok: Bool
        let title: String
        let detail: String
    }

    /// The four setup checks, worked out now.
    private func checks() -> [Check] {
        let snapshot = monitor.snapshot
        let hotkeys = HotkeyReader.read()
        let desktops = min(snapshot.desktopCount, HotkeyID.desktopRange.count)
        let off = hotkeys.desktopsWithoutConfirmedShortcut(count: desktops)
        let permission = KeyPoster.hasPermission
        let readable = !snapshot.isEmpty
        let spans = snapshot.displays.first?.spansAllDisplays ?? false
        let ago = monitor.lastRead.map { Int((ContinuousClock.now - $0).components.seconds) } ?? -1

        return [
            Check(ok: permission, title: "Accessibility permission",
                  detail: permission ? "Granted. Used only to press the Switch to Desktop shortcuts."
                                     : "Not granted. Needed only to press the Switch to Desktop shortcuts. System Settings › Privacy & Security › Accessibility."),
            Check(ok: off.isEmpty, title: "Switch to Desktop shortcuts",
                  detail: off.isEmpty ? "On for all \(desktops) desktops."
                                      : "Not confirmed on for desktop \(off.map(String.init).joined(separator: ", ")). \(SwitchPlanner.shortcutSettings)."),
            Check(ok: true, title: "Displays have separate Spaces",
                  detail: spans ? "Off. One shared set of Spaces for all displays." : "On. Each display shows its own Spaces."),
            Check(ok: readable, title: "Reading the Space list",
                  detail: readable ? "Working. Last read \(max(ago, 0)) s ago." : "Not working. macOS returned no Spaces."),
        ]
    }

    /// The checks that need fixing (any of them shows the amber "!").
    private func setupIssues() -> [Check] { checks().filter { !$0.ok } }

    /// Shows the setup check with buttons to the two System Settings panes that fix it.
    @objc private func showSetupCheck() {
        let list = checks()
        let alert = NSAlert()
        alert.messageText = "Setup check"
        alert.informativeText = list.map { "\($0.ok ? "✓" : "✕")  \($0.title)\n      \($0.detail)" }.joined(separator: "\n\n")
        alert.addButton(withTitle: "Close")
        alert.addButton(withTitle: "Open Accessibility Settings")
        alert.addButton(withTitle: "Open Keyboard Settings")
        NSApp.activate()
        switch alert.runModal() {
        case .alertSecondButtonReturn:
            if !KeyPoster.hasPermission { KeyPoster.requestPermission() }
            SettingsLinks.open(SettingsLinks.accessibility)
        case .alertThirdButtonReturn:
            SettingsLinks.open(SettingsLinks.keyboard)
        default:
            break
        }
        // Read again, so the amber "!" reflects what the user may have just fixed.
        bar.refreshNow()
    }
}
