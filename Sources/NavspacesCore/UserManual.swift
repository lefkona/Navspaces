import Foundation

/// The user manual shown by Help › User manual. Mirrors `docs/08-user-manual.md`
/// word for word (a unit test keeps the two in step), so the app needs no
/// bundled files and the manual works offline. Its pictures are drawn by the
/// app from `ManualFigure` (on GitHub: the matching SVGs in `docs/images`).
public enum UserManual {
    public static let markdown = #"""
# Navspaces User Manual

This manual explains how to use Navspaces, from the first two minutes of setup to every feature the app has. Start with the quick start; the later sections describe each part of the app in turn, and you can come back to them whenever you need one.

Navspaces shows your Spaces (desktops) as small square tiles in the macOS menu bar and switches Space when you click one. Spaces with the same name on different displays form one logical space, which has one tile, and one click on it switches every display. Navspaces has no Dock icon, except while one of its windows is open.

## Quick start

These five steps take about two minutes and get Navspaces ready to use. The picture below shows what Navspaces adds to your menu bar: one tile per logical space, with the one you're on in orange.

![The Navspaces tiles in the menu bar: tiles 1, 2 and 3 for the logical spaces, tile 1 orange, then a dashed FS tile for a full-screen app](images/quick-start-menu-bar.svg)

1. **Turn on the desktop shortcuts.** In System Settings › Keyboard › Keyboard Shortcuts › Mission Control, tick "Switch to Desktop 1", "Switch to Desktop 2" and so on, one for each desktop. Navspaces switches Space by pressing these shortcuts for you.

![Mission Control shortcuts with Switch to Desktop 1, 2 and 3 ticked, keys Control-1, Control-2 and Control-3](images/quick-start-shortcuts.svg)

2. **Click a tile and allow Accessibility.** The first click asks for this permission. Switch Navspaces on in System Settings › Privacy & Security › Accessibility, then click the tile again. The permission is used only to press the Switch to Desktop shortcuts.

![Navspaces switched on in Privacy & Security, Accessibility](images/quick-start-accessibility.svg)

3. **Name your Spaces.** Right-click the tiles › Manage displays and spaces, then double-click a column heading or a Space. Give the Spaces that belong together the same name on every display, for example Home, Music and Tech. Each name then becomes one logical space with one tile.

![Manage displays and spaces: columns Home, Music and Tech, a row for each display, and Not assigned where a display has no Tech](images/quick-start-names.svg)

4. **Click a tile to switch.** Every display switches to its Space in that logical space. An Option-click switches only the display whose menu bar you clicked.

![A click on tile 2 switches the built-in display and the studio display to Music](images/quick-start-click.svg)

5. **Rest on a tile to see its apps.** A column opens under the tile, listing every app that has a window there. Move into the column and click an app to go to it.

![The apps column under tile 1: Home, with Mail, Notes and Music](images/quick-start-hover.svg)

Two more habits help from the start. **Check the setup:** right-click the tiles › Setup check… shows what's on and what's missing, and an amber **!** after the tiles means something needs attention, so click it. **Keep the tiles in view:** hold Command and drag the tiles towards the clock. When menu bar items don't fit (for example beside the notch), macOS hides the ones furthest from the clock first, and Navspaces remembers where you put it.

## Logical spaces

Logical spaces are the idea that the rest of Navspaces is built on, so this section explains how they are formed and numbered.

**Same name, same logical space.** If one display has a Space named Home and another display also has a Space named Home, the two form one logical space called Home. Upper and lower case don't matter.

**Numbering.** Logical spaces are numbered 1, 2, 3… in tile order. At first that is the order their names first appear: the main display's Spaces come first, from left to right as in Mission Control, followed by names that only other displays have. After that the order is the app's own: you change it in Manage displays and spaces, a new logical space goes at the end, and reordering Spaces in Mission Control doesn't move the tiles.

**Displays without that Space.** A display that has no Space in a logical space is simply not switched. Manage displays and spaces shows that gap as "Not assigned".

**Unnamed Spaces.** A Space you haven't named ("Desktop N") is a logical space of its own, so it switches only its own display. Likewise, when two Spaces on one display have the same name, the second one gets a logical space of its own.

**Renaming moves a Space.** When you rename a Space, it moves to the logical space with the new name.

**Letters instead of numbers.** In Manage displays and spaces, you can type up to 2 characters in a logical space's Tile displayed field, for example H for Home. Its tile then shows H instead of 1, while the numbering itself stays the same. Leave the field empty to show the number again.

**The letter belongs to the name.** When you rename a logical space, its letter goes along with it, unless the new name already has a letter of its own. A Space that you rename into another logical space shows that logical space's letter.

## The tiles in the menu bar

The tiles are where you'll spend most of your time with Navspaces. This section explains what each tile shows and what its colours mean.

![The six looks of a tile: strong orange on this display, pale orange on another display, plain when not shown, dashed for a full-screen app, a red ring when a switch failed, and the amber ! when the setup needs fixing](images/tile-legend.svg)

There is **one tile per logical space,** showing its number, or the letter you chose for it (Tile displayed). After these tiles come the Spaces of full-screen apps, drawn with a dashed border and the letters "FS".

**Strong orange** means that the display you're working on, the one with the keyboard focus, shows this logical space. After a plain click every display shows the same number, so that number is strong.

**Pale orange** means that another display shows this logical space but the display you're working on doesn't. This happens, for example, after an Option-click, or when a display has no Space for the number you clicked. If you click into a window on another display, the colours change to that display's view.

macOS shows **one picture for every menu bar**: the same Navspaces item appears on every display's menu bar, so all menu bars show the colours of the display you're working on. To see which Space each display is actually showing, open Manage displays and spaces.

**Names** appear when you point at a tile: in the apps column when Show apps on hover is on, and otherwise as a tooltip.

**The first Space of a display** is shown on the built-in display but not on external displays. To change that, see Settings in the preferences file.

**Unplugged displays** need special handling, because macOS moves an unplugged display's Spaces onto a connected display. Navspaces keeps those Spaces in their logical spaces, so they get no tiles of their own; rest on a tile to see their apps under the unplugged display's name, which is faded. A click switches only connected displays, each to its own Space, and the unplugged display's Space stays where macOS put it. A name that only an unplugged display has keeps its own tile, which shows that Space where it is now.

**When you plug in or unplug a display,** Navspaces redraws all its tiles from scratch about a second later, as if it had been restarted.

**The menu** opens when you right-click (or Control-click) the tiles, or click in the gap between two groups.

## When the menu bar item is hidden

macOS, not Navspaces, decides which menu bar items are shown. It hides items that don't fit, hides the whole menu bar over full-screen apps or when the menu bar is set to hide automatically, and lets you switch items off in System Settings › Menu Bar. This section explains what Navspaces does when its tiles disappear.

**The floating bar** takes their place. Whenever macOS hasn't shown the tiles for more than a second, a small floating bar with the same tiles appears at the top centre of the main display. It works the same way as the menu bar item and disappears as soon as the item is back.

If you don't want it, turn it off in Manage displays and spaces › Advanced › Floating bar when the menu bar item is hidden.

## Switching Space

Switching is the heart of Navspaces. This section explains what a click does and what happens when a switch fails.

**Click a tile** to switch every display to its Space in that logical space. It doesn't matter which display's menu bar you click. The displays switch one after another, and the display you clicked on goes last, so you stay where you are.

**Option-click a tile** to switch only the display whose menu bar you clicked. If that display has no Space in that logical space, a short message says so.

The switch happens when you let go of the button, within half a second and without moving the pointer. **Pressing and holding** doesn't switch.

If a switch fails, the tile gets a red ring, and a short message under the tiles names the display and says how to fix the problem. The other displays still switch.

## Naming Spaces and displays

Names are what turn separate Spaces into logical spaces, so this section explains how to give them. All renaming happens in Manage displays and spaces; the menu bar's menu has no Rename.

**Rename a logical space** by double-clicking (or right-clicking) its column heading in Manage displays and spaces. Every display's Space in it gets the new name, which can be up to 24 characters long. Leave the name empty to give each Space its default name ("Desktop N") back.

**Rename one Space** by double-clicking it in Manage displays and spaces. It then belongs to the logical space with that name.

**Rename a display** in Manage displays and spaces by double-clicking its name, or by right-clicking it › Rename display…. Right-click › Reset to default name undoes the change.

## Apps on a Space

Navspaces can show you which apps are on a Space before you go there, and take you straight to one of them. This section explains how.

**Rest the pointer on a tile** for about a third of a second, and a column opens under it. The column shows the name and every app that has a window there, frontmost first, and a long list scrolls. For a logical space on several displays, the apps are listed under each display's name, and an unplugged display's name is faded.

**Display tiles** appear when the logical space has a Space of an unplugged display. Under its name, one tile per line shows every display with a Space in it, again with the unplugged display's name faded. Click one to go to that display's Space; the one on screen now is orange.

**Move into the column** and it stays open. Each app glows as the pointer passes over it.

**Click an app** to switch there and bring the app to the front, just as clicking it in the Dock would. An app listed under an unplugged display's name takes you to that display's Space, on the display macOS moved it to.

You can turn this off in Manage displays and spaces › Advanced › Show apps on hover. Navspaces reads only which apps have windows where, never window titles or contents.

## Moving a window to another Space (Option-Control drag)

Navspaces can help you carry a window to another Space by dragging it onto a tile. This section explains how the drag works and why Navspaces itself never moves the window.

**Turn it on once** in Manage displays and spaces › Advanced › Option-Control-drag windows to Spaces.

**Grab a window** by its title bar first, then hold Option and Control and drag the pointer onto a tile in the menu bar (or on the floating bar). The order matters, because Control-clicking a title bar counts as a right-click.

The tile gets a thick ring. When it has had the ring for a moment, the display you're dragging on switches to its Space in that logical space, and macOS carries the window along. Then let go.

Only that display switches. A tile whose logical space has no Space on that display doesn't react.

Navspaces never moves windows itself: you hold the window, and Navspaces only presses the desktop's Switch to Desktop shortcut. If that shortcut isn't turned on, the tile gets a red ring and a message says which one to turn on.

## Manage displays and spaces

Manage displays and spaces is the one window where you name, arrange and configure everything. This section walks through what it shows and what you can do in it.

You open it from the menu › Manage displays and spaces. It is a normal window that you can close, minimise and resize, and it opens in front of all other windows, ready to use, on the display whose menu bar or floating bar you clicked, whichever display it was last closed on. Like the manual window, it shows on every desktop, so it stays with you when you switch Space.

**The grid** shows the connected displays, with one column per logical space and one row per display, in macOS's display order. Each column's heading has three rows: Tile number, Tile name and Tile displayed. Each cell holds that display's Space, or "Not assigned" with the display's name when it has none. A Space is strong orange when it's the one on screen (in the disconnected displays' bars too) and pale when another Space of its logical space is; the headings follow the display you're working on.

**Click a column heading** to switch every display, or **click a Space** to switch only its display. **Rest on either** to see the apps, just as in the menu bar. After a switch, the window comes back in front of other windows and keeps the focus.

**Double-click a heading** to rename the logical space on every display, or **double-click a Space** to rename just that one.

**Tile displayed** lets you type up to 2 characters (letters, digits or an emoji) to show on the menu bar tile instead of the number. Enter or Tab saves it, and so does clicking elsewhere or leaving the window; Tab also moves on to the next column. An empty field shows the number, greyed.

**Drag a Space onto "Not assigned"** in its own row, and it gets that column's name and moves into that column.

**Drag a tile name onto another** to swap the two columns, with all their Spaces; the menu bar tiles follow. Only the app's order changes: Mission Control keeps its own order and desktop numbers.

**Disconnected displays** follow the grid, each as a bar with a dashed border. Their Spaces line up under the columns of their logical spaces, with an empty cell where a display has none. Drag one of their Spaces onto the row of the display macOS moved it to (that row lights up), and it then belongs to that display. Windows and Spaces don't move, because macOS doesn't let apps move a Space to another display.

**Forget** drops an unplugged display you won't use again. Its Spaces join the displays they're on.

**Undo and redo** work while the window is open: Command-Z undoes a rename, a Tile displayed change, a drag, a swap or a Forget, and Shift-Command-Z redoes it.

**Advanced,** at the bottom, has tick boxes for Floating bar when the menu bar item is hidden, Show apps on hover, Option-Control-drag windows to Spaces and Launch at login. A change takes effect at once.

A desktop shown dimmed as "–" was deleted by macOS when its display was unplugged, because macOS removes an unplugged display's first desktop.

## Settings in the preferences file

One setting has no window of its own: whether a display's first Space is shown. This section explains how to change it in Navspaces' preferences file. Type the commands below in Terminal; Navspaces picks up the change on its next refresh, or when you choose Refresh now in the menu.

- **Show external displays' first Space:** defaults write io.github.lefkona.Navspaces firstSpaceExternal -bool true
- **Hide the built-in display's first Space:** defaults write io.github.lefkona.Navspaces firstSpaceBuiltIn -bool false
- **Back to the defaults:** defaults delete io.github.lefkona.Navspaces firstSpaceExternal (and the same with firstSpaceBuiltIn).

A Mac without a built-in display, or with its lid closed, has only external displays, so by default no first Space is shown. A hidden first Space is still there, though: its Switch to Desktop shortcut and Mission Control still reach it.

## Help

The Help submenu has two items. **Help › Current release** shows the version you're running and what's in it, and **Help › User manual** opens this manual, on the display whose menu bar you clicked.

## Keyboard and mouse shortcuts

This section gathers every shortcut from the sections above in one list, for quick reference.

- **Click a tile:** switch every display to that logical space.
- **Option-click a tile:** switch only the display whose menu bar you clicked.
- **Right-click or Control-click the tiles:** the menu.
- **Command-drag the tiles:** move them along the menu bar.
- **Double-click a heading, Space or display name in Manage displays and spaces:** rename it.
- **Drag a tile name onto another in Manage displays and spaces:** swap the two logical spaces.
- **Grab a window, then hold Option and Control and drag it onto a tile:** move it to that Space (when turned on).
- **Command-Z / Shift-Command-Z:** undo / redo in Manage displays and spaces.
- **Command-W / Command-M:** close / minimise the Manage and manual windows.
- **Command-Q** (in the menu): quit Navspaces.
- **Control-1, Control-2 …** (macOS's own Switch to Desktop shortcuts) keep working as usual.

## The menu

The menu is deliberately short. **Manage displays and spaces** comes first, on its own, in bold, a little larger and with a small two-displays icon, because renaming and the on/off settings (in its Advanced section) live there. Below a line come **Setup check…**, **Refresh now** and **Help**, and then, greyed, the version and the build (for example Build 0.1.0_20261209232807: the release and when it was built), and **Quit Navspaces**.

## Privacy and limits

This last section sums up what Navspaces will never do, and the limits that macOS sets on what it can do.

Navspaces has no network access, runs no scripts and needs no permission other than Accessibility. It writes only its own preferences.

Navspaces presses only the Mission Control shortcuts that your keyboard settings show as turned on. A shortcut you never turned on counts as off: Navspaces doesn't press it, the Setup check lists it, and a click on its tile says which one to turn on.

Desktops 1 to 16 switch with one shortcut each. macOS has no shortcut beyond 16, so those desktops, like a full-screen app's Space, are reached step by step, and only on the display under the pointer.

macOS has no shortcut that switches all displays at once, so a logical space is switched one display after another.

macOS alone decides whether the menu bar item fits; when it doesn't, the floating bar stands in.

The name of a display's first desktop follows the display, because macOS gives that desktop no lasting id.
"""#

    /// One line of the manual, as the help window draws it.
    public enum Block: Equatable, Sendable {
        /// `# ` The manual's title.
        case title(String)
        /// `## ` A section heading.
        case heading(String)
        /// `- ` A bullet point.
        case bullet([Span])
        /// `1. ` A numbered step (the quick start).
        case step(Int, [Span])
        /// `![caption](images/name.svg)` One of the quick start's pictures.
        case figure(ManualFigure, caption: String)
        /// Any other line.
        case paragraph([Span])
    }

    /// A run of text, bold or plain.
    public struct Span: Equatable, Sendable {
        /// The words.
        public let text: String
        /// Drawn in bold.
        public let bold: Bool

        public init(_ text: String, bold: Bool = false) {
            self.text = text
            self.bold = bold
        }
    }

    /// Splits the small Markdown subset the manual uses: `# ` title, `## ` heading,
    /// `- ` bullet, `1. ` numbered step, `![caption](path)` picture, other
    /// non-empty lines as paragraphs, `**bold**` inside lines. A picture whose
    /// path isn't one of `ManualFigure`'s is left out.
    public static func blocks(_ text: String = markdown) -> [Block] {
        text.split(separator: "\n", omittingEmptySubsequences: true).compactMap { raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { return nil }
            if line.hasPrefix("## ") { return .heading(String(line.dropFirst(3))) }
            if line.hasPrefix("# ") { return .title(String(line.dropFirst(2))) }
            if line.hasPrefix("- ") { return .bullet(spans(String(line.dropFirst(2)))) }
            if line.hasPrefix("![") { return figure(line) }
            if let (number, rest) = step(line) { return .step(number, spans(rest)) }
            return .paragraph(spans(line))
        }
    }

    /// `![caption](path)` as a known picture, or nil.
    static func figure(_ line: String) -> Block? {
        guard line.hasSuffix(")"), let middle = line.range(of: "](") else { return nil }
        let caption = String(line[line.index(line.startIndex, offsetBy: 2)..<middle.lowerBound])
        let path = String(line[middle.upperBound..<line.index(before: line.endIndex)])
        return ManualFigure(path: path).map { .figure($0, caption: caption) }
    }

    /// "12. text" as (12, "text"): one or two digits, a dot and a space.
    static func step(_ line: String) -> (Int, String)? {
        let digits = line.prefix { $0.isASCII && $0.isNumber }
        guard (1...2).contains(digits.count), let number = Int(digits) else { return nil }
        let rest = line.dropFirst(digits.count)
        guard rest.hasPrefix(". ") else { return nil }
        return (number, String(rest.dropFirst(2)))
    }

    /// `**` toggles bold; an unpaired `**` leaves the rest plain.
    static func spans(_ line: String) -> [Span] {
        let parts = line.components(separatedBy: "**")
        let paired = parts.count % 2 == 1
        return parts.enumerated().compactMap { index, part in
            guard !part.isEmpty else { return nil }
            let bold = index % 2 == 1 && (paired || index < parts.count - 1)
            return Span(bold ? part : (index % 2 == 1 ? "**" + part : part), bold: bold)
        }
    }
}

/// What Help › Current release shows besides the version number.
public enum ReleaseNotes {
    public static let highlights = [
        "Logical spaces: Spaces with the same name on different displays share one tile; one click switches every display.",
        "Option-click a tile to switch only the display whose menu bar you clicked.",
        "Orange highlight: strong for the number the display you're working on shows, pale for numbers only other displays show.",
        "Tile displayed: show a letter (H for Home) on a tile instead of its number, set in Manage displays and spaces.",
        "Rest on a tile to see its apps; click an app to switch there and bring it forward.",
        "Manage displays and spaces is a grid: one column per logical space, one row per display, with renames, drag and undo.",
        "The on/off settings are in Manage displays and spaces › Advanced.",
        "An unplugged display's Spaces stay in their logical spaces: no extra tiles, and their apps show on hover under its faded name.",
        "Hover a logical space with an unplugged display's Space: a tile per display takes you to that display's Space.",
        "Option-Control-drag a window onto a tile to move it to that Space (off until turned on).",
        "First Spaces: shown on the built-in display, hidden on external displays; changeable in the preferences file.",
        "A small floating bar stands in whenever macOS hides the menu bar item (can be turned off).",
        "Works in light and dark mode.",
        "Help menu with this note and a user manual: a five-step quick start with pictures, and a picture of every tile look.",
    ]
}
