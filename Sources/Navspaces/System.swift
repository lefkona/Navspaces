import AppKit
import CGSPrivate
import os
import ServiceManagement
import NavspacesCore

let log = Logger(subsystem: "io.github.lefkona.Navspaces", category: "app")

/// Reads the Space list. Read-only; takes well under a millisecond.
enum SpaceReader {
    /// The current Space list, or an empty one if macOS gives none.
    static func read() -> Snapshot {
        let connection = CGSMainConnectionID()
        guard let array: CFArray = CGSCopyManagedDisplaySpaces(connection) else {
            log.error("Space list unavailable")
            return .empty
        }
        return SnapshotParser.parse(array as NSArray as [AnyObject], activeSpaceID: CGSGetActiveSpace(connection))
    }
}

/// Reads the user's Mission Control shortcuts (read-only).
enum HotkeyReader {
    /// The shortcut settings now (re-read on every switch, so changes count at once).
    static func read() -> HotkeyTable {
        let domain = "com.apple.symbolichotkeys" as CFString
        CFPreferencesAppSynchronize(domain)
        let value = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, domain)
        return HotkeyParser.parse(value)
    }
}

/// Tells one boot of the Mac from the next: macOS reuses Space ids after a
/// restart, so saved ids count only within the same boot.
enum SystemBoot {
    /// `kern.bootsessionuuid`, which macOS makes anew at every boot (unlike
    /// `kern.boottime`, it doesn't move when the clock is set); read once, nil
    /// if it can't be read.
    static let current: String? = {
        var size = 0
        guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0, size > 1, size <= 64 else { return nil }
        var bytes = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.bootsessionuuid", &bytes, &size, nil, 0) == 0 else { return nil }
        let text = String(decoding: bytes.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
        return text.isEmpty ? nil : text
    }()
}

/// Maps macOS display identifiers to screens and names.
@MainActor
enum Screens {
    /// The CoreGraphics display number of a screen.
    static func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }

    /// A screen's display UUID, as the Space list names displays.
    static func identifier(of screen: NSScreen) -> String? {
        guard let id = displayID(of: screen),
              let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue(),
              let string = CFUUIDCreateString(nil, uuid) else { return nil }
        return string as String
    }

    /// The screen a display of the Space list is on (the main one when Spaces span displays).
    static func screen(for display: Display) -> NSScreen? {
        if display.spansAllDisplays { return NSScreen.screens.first }
        return NSScreen.screens.first { identifier(of: $0)?.caseInsensitiveCompare(display.identifier) == .orderedSame }
    }

    /// The name macOS gives a display ("All displays" when Spaces span displays).
    static func defaultName(for display: Display) -> String {
        if display.spansAllDisplays { return "All displays" }
        return screen(for: display)?.localizedName ?? "Display"
    }

    /// The display you are using: the one with the key window / menu bar focus.
    static func focusedIdentifier() -> String? {
        NSScreen.main.flatMap(identifier(of:))
    }

    /// The screen under the mouse pointer (the menu bar just clicked), else
    /// the one with the keyboard focus.
    static func pointerScreen() -> NSScreen? {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) } ?? NSScreen.main
    }

    /// The display under the mouse pointer.
    static func pointerIdentifier() -> String? {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }.flatMap(identifier(of:))
    }

    /// True for the Mac's built-in display, nil when no connected screen has this identifier.
    static func isBuiltIn(_ displayIdentifier: String) -> Bool? {
        guard let screen = NSScreen.screens.first(where: {
                  Self.identifier(of: $0)?.caseInsensitiveCompare(displayIdentifier) == .orderedSame
              }),
              let id = displayID(of: screen) else { return nil }
        return CGDisplayIsBuiltin(id) != 0
    }

    /// True when `identifier` names `display` (any display, when Spaces span displays).
    static func matches(_ identifier: String?, _ display: Display) -> Bool {
        if display.spansAllDisplays { return true }
        guard let identifier else { return false }
        return identifier.caseInsensitiveCompare(display.identifier) == .orderedSame
    }
}

/// Posts keyboard events. The only code in the app that sends input.
///
/// Security: it only accepts the Mission Control shortcut ids in `HotkeyID`
/// and only the modifier bits in `KeyCombo.allowedModifiers`.
enum KeyPoster {
    static var hasPermission: Bool { CGPreflightPostEventAccess() }

    /// Asks macOS to show its Accessibility prompt.
    static func requestPermission() {
        _ = CGRequestPostEventAccess()
    }

    private static let modifierKeys: [(bit: UInt64, keyCode: CGKeyCode)] = [
        (KeyCombo.control, 59), (KeyCombo.option, 58), (KeyCombo.shift, 56), (KeyCombo.command, 55),
    ]

    /// Presses and releases one shortcut, holding its modifier keys around it.
    static func press(_ combo: KeyCombo, hotkeyID: Int) async -> Bool {
        guard HotkeyID.isAllowed(hotkeyID), combo.keyCode <= KeyCombo.maxKeyCode else {
            log.fault("Refused to post a key that is not a Space shortcut")
            return false
        }
        let modifiers = combo.modifiers & KeyCombo.allowedModifiers
        let source = CGEventSource(stateID: .hidSystemState)
        let held = modifierKeys.filter { modifiers & $0.bit != 0 }

        var flags: UInt64 = 0
        var ok = true
        for key in held {
            flags |= key.bit
            ok = post(source, key.keyCode, down: true, flags: flags) && ok
            await pause()
        }
        ok = post(source, CGKeyCode(combo.keyCode), down: true, flags: modifiers) && ok
        await pause()
        ok = post(source, CGKeyCode(combo.keyCode), down: false, flags: modifiers) && ok
        for key in held.reversed() {
            await pause()
            flags &= ~key.bit
            ok = post(source, key.keyCode, down: false, flags: flags) && ok
        }
        return ok
    }

    /// Posts one key-down or key-up with `flags`; false if macOS couldn't make the event.
    private static func post(_ source: CGEventSource?, _ key: CGKeyCode, down: Bool, flags: UInt64) -> Bool {
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down) else { return false }
        event.flags = CGEventFlags(rawValue: flags)
        event.post(tap: .cghidEventTap)
        return true
    }

    /// The pause between key events, so macOS sees each one separately.
    private static let keyPause: Duration = .milliseconds(8)

    /// A short pause between key events (`keyPause`).
    private static func pause() async {
        try? await Task.sleep(for: keyPause)
    }
}

/// Brings another app to the front, as clicking it in the Dock would.
/// The only code that activates other apps; used only on the user's click
/// in the apps column. Never hides, quits or changes the app's windows.
@MainActor
enum AppActivator {
    /// Brings `app` to the front, unless it has quit meanwhile.
    static func bringToFront(_ app: NSRunningApplication) {
        guard !app.isTerminated else { return }
        // macOS lets an app hand activation only to another while it is itself
        // active; the bar never is, so take it for a moment (as the rename dialog does).
        NSApp.activate()
        NSApp.yieldActivation(to: app)
        if !app.activate(from: NSRunningApplication.current, options: []) {
            log.error("Couldn't bring an app to the front")
        }
    }
}

/// Launch at login, through Apple's `SMAppService.mainApp` (also shown, and
/// switchable, in System Settings › General › Login Items). No helper, launch
/// agent or daemon is installed.
@MainActor
enum LoginItem {
    /// True when macOS will start the app at login.
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// Turns it on or off; says why in a dialog when macOS refuses.
    static func set(_ on: Bool) {
        guard on != isEnabled else { return }
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            log.error("Launch at login change failed")
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at login"
            alert.informativeText = "Move Navspaces to the Applications folder and try again. You can also manage it in System Settings › General › Login Items."
            NSApp.activate()
            alert.runModal()
        }
    }
}

/// The two System Settings panes the Setup check links to. These are the only
/// URLs in the app, and `open` refuses anything that isn't a System Settings link.
enum SettingsLinks {
    /// Privacy & Security › Accessibility.
    static let accessibility = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    /// Keyboard (Keyboard Shortcuts › Mission Control is one click further).
    static let keyboard = "x-apple.systempreferences:com.apple.Keyboard-Settings.extension"

    /// Opens a System Settings pane; ignores any other kind of URL.
    @MainActor
    static func open(_ string: String) {
        guard let url = URL(string: string), url.scheme == "x-apple.systempreferences" else { return }
        NSWorkspace.shared.open(url)
    }
}
