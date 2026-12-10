import Foundation

/// One line of the setup check (menu › Setup check…): whether it's fine, what
/// it checks, and what it found or how to fix it. Any line that isn't fine
/// shows the amber "!" on the bar.
public struct SetupCheck: Equatable, Sendable {
    public let ok: Bool
    public let title: String
    public let detail: String

    /// The setup checks, worked out from what the app read just now.
    /// - Parameters:
    ///   - permission: whether the app has the Accessibility permission.
    ///   - hotkeys: the user's Mission Control shortcuts.
    ///   - snapshot: the Space list as last read.
    ///   - secondsSinceRead: how long ago the Space list was read; nil when never.
    public static func all(permission: Bool, hotkeys: HotkeyTable, snapshot: Snapshot,
                           secondsSinceRead: Int?) -> [SetupCheck] {
        let desktops = min(snapshot.desktopCount, HotkeyID.desktopRange.count)
        let off = hotkeys.desktopsWithoutConfirmedShortcut(count: desktops)
        let steps = hotkeys.stepShortcutsConfirmed
        let readable = !snapshot.isEmpty
        let spans = snapshot.displays.first?.spansAllDisplays ?? false
        let ago = max(secondsSinceRead ?? 0, 0)
        let settings = SwitchPlanner.shortcutSettings

        return [
            SetupCheck(ok: permission, title: "Accessibility permission",
                       detail: permission ? "Granted. Used only to press the Switch to Desktop shortcuts."
                                          : "Not granted. Needed only to press the Switch to Desktop shortcuts. System Settings › Privacy & Security › Accessibility."),
            SetupCheck(ok: off.isEmpty, title: "Switch to Desktop shortcuts",
                       detail: off.isEmpty ? "On for all \(desktops) desktops."
                                           : "Not confirmed on for desktop \(off.map(String.init).joined(separator: ", ")). \(settings)."),
            SetupCheck(ok: steps, title: "Move left/right a space shortcuts",
                       detail: steps ? "On. Used for full-screen Spaces and desktops without a shortcut."
                                     : "Not confirmed on. Needed for full-screen Spaces and desktops without a shortcut. \(settings)."),
            SetupCheck(ok: true, title: "Displays have separate Spaces",
                       detail: spans ? "Off. One shared set of Spaces for all displays." : "On. Each display shows its own Spaces."),
            SetupCheck(ok: readable, title: "Reading the Space list",
                       detail: readable ? "Working. Last read \(ago) s ago." : "Not working. macOS returned no Spaces."),
        ]
    }
}
