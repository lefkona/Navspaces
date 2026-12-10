# 1. Requirements analysis

This chapter sets out what Navspaces must do, how well it must do it, and what it deliberately leaves out. Every later document refers back to the requirement IDs defined here (F for functional, N for non-functional, C for constraints), so this is the place to start when you want to know why the app behaves as it does.

The chapter describes Navspaces v0.1, written for macOS 26 and 27 and for people who use Spaces, Mission Control, Stage Manager and the Dock. Three priorities decide every trade-off, in this order: **security** (no breaches, no data loss), then **reliability**, then **simplicity**. Whenever two requirements pull in different directions, the higher priority wins.

## 1.1 Functional requirements

This section lists what the app does. Each requirement starts with the original wish in its heading, followed by how it has been interpreted and how you can tell that it is met.

### F1. Works in a widget mode

The app is always available in the macOS menu bar, on every Space. Where macOS doesn't show the menu bar item, a small floating bar with the same tiles stands in for it (F14). A real WidgetKit widget cannot meet F7 and N1; §1.4 explains why.

### F2. A small horizontal widget divided into areas, one per display

The app is one menu bar status item, laid out horizontally. Its first group holds one tile per logical space (F15), followed by the full-screen Spaces. The Spaces of unplugged displays have no tiles of their own; they stay in their logical spaces instead (F11). The Manage window shows the displays as the rows of a grid.

### F3. Each area divided into Spaces, each Space a small square

Each logical space gets one square tile, 22 pt in size (the full height macOS gives a menu bar item). The tile shows its number (1, 2, 3 …), or up to 2 characters that the user chose instead (Tile displayed, F15). Spaces that belong to full-screen apps appear as single tiles with a dashed outline and the letters "FS".

### F4. Spaces grouped by display

The menu bar groups Spaces by name across displays, as logical spaces (F15), while the Manage window shows them by display, one row each. When "Displays have separate Spaces" is turned off, macOS keeps one shared list of Spaces, and the app shows it as a single row.

### F5. Displays and Spaces can be named

Naming happens only in Manage displays and spaces, where you double-click (or right-click) a column heading, a Space or a display name. The menu bar's menu has no Rename command. A name can be at most 24 characters long, and an empty name brings back the default ("Desktop N", or the display name macOS uses). Names survive reboots and survive unplugging and re-plugging a display.

### F6. The widget displays the names

When you hover over a tile, it shows its Space's name: in the apps column (F10), or as a tooltip when the apps column is turned off. Display names are shown in the Manage window.

### F7. Clicking a Space makes macOS go to it

One click on a logical space switches every display that has a Space in it. The displays switch one after another, and the clicked display goes last so that it keeps the focus. An Option-click switches only the display whose menu bar was clicked. The app verifies each switch. If a Switch to Desktop press fails, the app presses it once more while the other displays still switch (a step with Control-arrow isn't repeated, since a second press would step again), and then it names the display and says exactly why the switch failed (for example a missing permission or a shortcut that is turned off). The app presses only shortcuts that the keyboard settings confirm on; one the settings don't mention counts as off and is never pressed, since its keystroke would land in the app in front.

### F8. The current Space is highlighted

The highlight is seen from the display you're working on, which is the one showing the focused Space. The logical space (or single Space) that this display shows is strong orange. Logical spaces that only other displays show are pale orange, which tells you that the displays differ. Because macOS shows one picture of the item on every menu bar, all menu bars use the view of the focused display.

The Manage window works differently: it colours each Space on its own terms. A Space is strong when it is the one on screen, which also applies to a disconnected display's Space wherever macOS moved it, and pale when another Space of its logical space is on screen. In both places the highlight is worked out from what macOS shows, not from how the switch was clicked. A failed switch shows a red ring.

### F9. Option-Control drag a window to a Space (opt-in)

This feature stays off until the user ticks "Option-Control-drag windows to Spaces" in Manage displays and spaces › Advanced. The user first grabs a window, and only then holds Option and Control; the order matters because Control-clicking a title bar counts as a right-click. The user then drags the pointer onto a tile in the menu bar (or on the fallback bar). The tile gets a thick ring, and after 0.4 s the app switches the display under the pointer to its Space in that logical space, so that macOS carries the held window along. The drag presses only that desktop's Switch to Desktop shortcut, never "Move left/right a space"; when the shortcut is off, the tile gets a red ring and a message says which shortcut to turn on.

Only that one display switches. A logical space that has no Space on that display doesn't arm, and neither do full-screen tiles. The app never reads, moves or clicks windows itself.

### F10. Apps on a Space shown on hover

When the pointer rests on a tile for 0.35 s, a column appears under it. The column starts with the Space's full name and then lists one row (icon and name) for every app with a window on that Space, front-most first. It lists every app, and the column scrolls when it is taller than the room on screen. The list is read fresh on every hover, and nothing is stored.

The setting "Show apps on hover" in Manage displays and spaces › Advanced controls the feature and is on by default. The column shows only app names and icons, never window titles, so it needs no Screen Recording permission. It stays open while the pointer is on it, and each app row glows under the pointer. Clicking a row switches to that Space and brings the app to the front, just as a click in the Dock would.

### F11. Disconnected displays keep their Spaces together

The app remembers which Spaces belong to which display. When a display is unplugged, macOS moves its Spaces onto a connected display. The app can't prevent that, but it keeps those Spaces grouped under the unplugged display's name, and in the app's memory they don't join the display that now hosts them.

These Spaces stay in their logical spaces as the unplugged display's cells and have no tiles of their own. Hovering a logical tile lists their apps under the unplugged display's name, faded, and clicking such an app goes to that Space. In that case the column also starts with one tile per display, connected and unplugged alike, one per line, and each of these display tiles goes to that display's Space. A click on the logical tile itself switches only connected displays, each to its own Space; a logical space that only unplugged displays have switches its Space where macOS put it. A host display that is showing one of these Spaces counts as showing that logical space.

The menu item "Manage displays and spaces" opens a normal window that can be closed, minimised and resized. It opens on the display under the pointer (the one whose menu bar was clicked), not where it was last closed; so does the manual window (F12). It shows the connected displays as a grid (F15) in macOS's display order, with the menu-bar display first, followed by a bar for every disconnected display, each with a Forget button. All name cells share one width, and all Space cells share another. Clicking a Space switches to it and hovering shows its apps, just as in the menu bar; after the switch, the window keeps the focus.

Dragging a heading onto another heading swaps the two logical spaces, with all their Spaces, in the grid and in the menu bar; the disconnected displays' Spaces line up under the same columns. Only the app's order changes, never Mission Control's.

A disconnected display's Space can be dragged onto the row of the connected display it now sits on, which moves it into that display's group. Moving only changes the app's grouping. macOS gives apps no way to move a Space to another display, so a Space can only go to the display macOS already put it on. While the window is open, Command-Z and Shift-Command-Z undo and redo renames, moves, swaps and Forget. Whether a display's first Space is shown follows F16.

At the bottom of the window, an Advanced section holds the app's on/off settings as tick boxes: floating bar, apps on hover, Option-Control drag and launch at login. The window shows on every desktop.

Two things are not kept. The grouping of a display's first desktop is lost after the Mac restarts, because macOS gives that desktop no lasting identifier. Grouping is also not kept when shared Spaces are used ("Displays have separate Spaces" turned off).

### F12. Help

The menu has a "Help" submenu with two items. "Current release" shows the version and what's in this release, and "User manual" opens a read-only window that explains how to use the app, how to navigate, the shortcuts and the features. The manual opens with a five-step quick start with pictures and includes a picture of every tile look. It is built into the app, works offline and matches docs/08-user-manual.md. The app draws the pictures itself, without image files, and `docs/images` holds the same pictures as SVGs generated from the same description.

### F13. Fresh tiles after display changes

About 1 s after a display is connected or disconnected (but not after a resolution or arrangement change), the app throws away all passing state and draws the tiles again from a fresh read. The effect is the same as relaunching the app, but it happens inside the running app. No process is launched and no other app, such as the Dock, is restarted.

### F14. Always visible

The item is narrow, can't be dragged out of the menu bar, and remembers where the user Command-drags it. macOS can still hide it, for example when the menu bar is crowded or the notch is in the way, over full-screen apps, when the menu bar hides automatically, or when the item is switched off in System Settings › Menu Bar. So after the item has been off screen for 1 s, a small floating bar with the same tiles appears at the top centre of the main display. It works the same way as the item and stays until the item is back. The fallback is on by default and is controlled by "Floating bar when the menu bar item is hidden" in Manage displays and spaces › Advanced.

### F15. Logical spaces

Spaces with the same name (ignoring case) on different displays form one logical space, and nothing extra is stored to achieve this. Logical spaces are numbered in tile order. At first that is the order their names first appear, starting with the main display and following Mission Control's order. After that the app keeps its own order in its preferences: reordering Spaces in Mission Control doesn't move the tiles, a new logical space goes at the end, and a renamed one keeps its place. A Space without a custom name is a logical space of its own, and a second Space with the same name on the same display also gets its own.

Manage displays and spaces shows the logical spaces as a grid, with one column per logical space and one row per display, and a "Not assigned – <display>" cell where a display has none. Each column heading has three rows: Tile number, Tile name and Tile displayed. Tile displayed holds up to 2 characters, for example H for Home, which the menu bar tile shows instead of the number; the number itself doesn't change, and an empty field shows the number. This value is stored under the logical space's name and moves along when the logical space is renamed.

In the grid, a click on a heading switches all displays, and a click on a Space switches its own display. You can rename a heading, which renames every Space in the column, or a single Space. Dragging a Space onto "Not assigned" in its own row gives it that column's name. All of this can be undone and redone.

### F16. First Space of each display

The first Space of each display is shown on the built-in display and hidden on external displays. This applies in the menu bar, in the logical spaces and in the Manage window. It can be changed only in the preferences file, through `firstSpaceBuiltIn` and `firstSpaceExternal`, set with `defaults write`. Unplugged displays remember whether they were built-in.

## 1.2 Non-functional requirements

The functional requirements say what the app does; this section says how well it must do it. These qualities follow directly from the three priorities, and each one names the evidence that shows it is met.

### N1. Refreshed in the background

The app refreshes whenever something happens: on every Space change, every display change and every wake from sleep. These refreshes are effectively instant, typically under 100 ms. A 60-second timer adds a safety net, and the menu offers Refresh now. Reading the Space list costs less than 1 ms.

### N2. Compliant with macOS 26 and 27

The deployment target is macOS 26.0. The app is built with the Xcode 26 SDK on GitHub's `macos-26` runner and checked by hand on macOS 27 (see [07-pen-test-report.md](07-pen-test-report.md)). It uses no API that is deprecated in macOS 26.

### N3. Security: no breaches

The app contains no network code at all, no third-party dependencies, no listening sockets, no IPC and no scripts. It asks for the smallest possible set of permissions, which is Accessibility only, and runs with the hardened runtime. [04-security.md](04-security.md) covers this in depth.

### N4. Security: no data loss

The app writes only its own preferences: names, settings, the tile order, and which Spaces belong to which display. It never reads, moves, closes or deletes windows, apps or files. If the preferences file is corrupt, the app falls back to defaults instead of crashing.

### N5. Reliability over fancy

The app uses no animations beyond the system's own. It parses the private Space list defensively and verifies every switch. When the setup is incomplete, it shows a visible warning (an amber "!") instead of failing silently.

### N6. Simplicity

Navspaces is one small native app of about 7,000 lines of Swift, comments included (the code map is in [02-architecture.md §2.6](02-architecture.md#26-code-map)). It has no Xcode project file, no dependencies and a single build script.

### N7. Coexist with Mission Control, Stage Manager and the Dock

The app consists of a menu bar status item plus, only when needed, a non-activating fallback panel. Clicking either one never steals focus and never creates a Stage Manager stage. The app does not appear in the Dock or in Cmd-Tab, except while the Manage or manual window is open, and the panel is left out of Mission Control's window spread.

## 1.3 Constraints

Some limits come from macOS itself rather than from choices made in this project. This section records them, because they explain behaviour that might otherwise look like a shortcoming of the app.

- **C1.** macOS offers "Switch to Desktop N" shortcuts only for desktops 1–16. Desktops beyond 16, and the Spaces of full-screen apps, are reached by pressing "Move one Space left/right" the right number of times, and only on the display under the pointer. That is slower, and each step is visible.
- **C2.** The "Switch to Desktop N" keyboard shortcuts must be turned on in System Settings › Keyboard › Keyboard Shortcuts › Mission Control. macOS has no public API for changing Space, and pressing its own shortcut is the most reliable method that doesn't require SIP to be disabled.
- **C3.** Accessibility permission is required to press those shortcuts programmatically. The app uses it for nothing else, and the code is small enough for anyone to verify that.
- **C4.** The app is designed for a single-user Mac, installed in /Applications, and either built from source or downloaded from a release.
- **C5.** There is no App Store distribution and no notarisation. The app is ad-hoc signed by CI or by whoever builds it.

## 1.4 Can it be a real macOS widget (WidgetKit)?

The original wish was for a widget, so it is fair to ask why Navspaces isn't one. This section gives the answer and the reasoning behind it.

**The answer is no, not without breaking F7 and N1.** The reasoning was checked against Apple's WidgetKit documentation ("Keeping a widget up to date"), and three problems stand in the way.

The first problem is refresh. WidgetKit gives a frequently viewed widget about 40–70 reloads per day, roughly one every 15–60 minutes, with timeline entries "at least about 5 minutes apart". Updating within a second of every Space change is therefore impossible. The app could push a reload on every Space change, but those reloads still count against the budget and get throttled.

The second problem is switching. Widget buttons run an App Intent inside a sandboxed extension. Sandboxed code can't post keyboard events, and Accessibility permission can't be granted to a widget extension. A widget therefore can't switch Spaces by itself; it would have to launch the main app first, which steals focus and is slow.

The third problem is visibility. Desktop widgets sit behind your windows, so you would see them only on an empty desktop or after "Show Desktop".

**The decision** was therefore a native app whose Spaces live in the menu bar as small square tiles, with a floating fallback bar for when macOS hides the item. This design stays visible on every Space, refreshes instantly and switches reliably. A WidgetKit widget could still be added later as an extra, read-only view without changing the core.

## 1.5 Out of scope for v0.1

Knowing what the app will not do is as useful as knowing what it does. The following features were left out on purpose, each for the reason given:

- Creating, deleting or reordering Spaces, because it needs private write APIs or Dock scripting, which is risky.
- Moving windows between Spaces by the app itself. Option-Control drag (F9) only lets macOS carry a window that the user is holding.
- Window thumbnails or titles, because they need Screen Recording permission, which is not worth the privacy cost.
- Auto-update, which is deliberately excluded so that updates come only from code the user can review.
- The App Store, notarisation and localisation.
