import AppKit
import NavspacesCore

/// The rename dialog.
@MainActor
enum NamePrompt {
    /// `note`, when given, comes first in the dialog's text (e.g. that every display's Space is renamed).
    static func ask(title: String, current: String, defaultName: String, note: String? = nil) -> String? {
        // Renaming happens only in the Manage window, so focus stays with
        // Navspaces afterwards: only AppActivator may bring another app forward.
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = (note.map { $0 + " " } ?? "")
            + "Up to \(NameSanitizer.maxLength) characters. Leave empty to use “\(defaultName)”."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = current
        field.placeholderString = defaultName
        field.cell?.isScrollable = true
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        let response = alert.runModal()
        return response == .alertFirstButtonReturn ? field.stringValue : nil
    }
}
