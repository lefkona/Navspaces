# 3. UI and UX

This chapter describes what Navspaces looks like and how it responds to the user, from the tiles in the menu bar to the windows, the setup check and the first run. It is the reference for how every interaction should behave, so a change to the interface should be checked against it.

The Spaces live in the macOS menu bar as a single status item. Everything else builds on that item: the setup check is a standard macOS alert, and failure messages appear in a small panel under the tiles.

## 3.1 The menu bar item

The menu bar item is the part of the app that people see all day. This section explains what it shows and what takes its place when macOS hides it.

```
Menu bar, two displays, three logical spaces (Home, Music, Tech) and a full-screen app:
  … [1][2][3]   [FS]  !   🔋 Wi-Fi  Sat 7 Nov 17:20
    └ logical ┘  └ FS ┘
```

The item holds one small square tile for each logical space, which is a set of Spaces with the same name on different displays. Each tile is 22 pt, filling the 22 pt that macOS gives menu bar items, the most that isn't clipped (the menu bars themselves are about 30 pt, or 33 pt beside the notch, so there is still room around the tiles). The tiles sit 3 pt apart and are numbered 1, 2, 3 … in tile order. At first that is the order the names first appear, starting with the main display and following Mission Control's order; after that it is the app's own order (`tileOrder` in its preferences), which the user changes in the Manage window and which Mission Control doesn't change. A new logical space goes at the end. A logical space with a Tile displayed value shows those 1–2 characters instead of its number, drawn smaller if they are too wide for the square.

The tiles for full-screen app Spaces come next, 9 pt further along. They have a dashed outline and the letters "FS", and each one switches only its own display.

Spaces of an unplugged display that macOS moved onto a connected display have no tiles of their own; instead, they stay in their logical spaces. When you hover a logical tile, their apps are listed under the unplugged display's name, which is faded (`tertiaryLabelColor`, while connected displays' names use `secondaryLabelColor`), and clicking one of those apps goes to that Space. Such a column also starts, under the logical space's name, with display tiles. There is one per display with a Space in the logical space, one per line, as wide as the column and in section order. The unplugged display's name is faded, the tile for the Space on screen now is strong orange, and each tile glows under the pointer. Clicking a display tile switches to that display's Space.

A click on the logical tile itself switches only connected displays, each to its own Space. A logical space that only unplugged displays have switches its Space where macOS put it. When a host display is showing an unplugged display's Space, it counts as showing that logical space for the highlight. The full-screen Spaces of unplugged displays are ordinary FS tiles.

An amber **!** appears after the tiles only when the setup needs attention, or when the Space list can't be read.

The app draws the item itself, in the menu bar's own light or dark look. Command-drag moves it along the menu bar, and the position is remembered (`autosaveName`); the item can't be dragged out of the menu bar. Space names appear on hover: in the apps column when "Show apps on hover" is on, and otherwise as each tile's tooltip.

### Fallback bar

macOS, not the app, decides whether a status item is on screen. It hides items that don't fit (in a crowded menu bar or beside the notch), hides the whole menu bar over full-screen apps or when the menu bar is set to hide automatically, and lets the user switch items off in System Settings › Menu Bar. No app can force its item to stay visible.

The app therefore watches for this. Whenever the item has been off screen for 1 s, meaning its window isn't visible, is occluded, or isn't on any screen (checked on every occlusion change and every 2 s), a small floating bar with the same tiles appears. It is centred at the top of the main display, just under the menu bar, or at the very top when the menu bar is hidden. The bar is a non-activating panel that shows on every Space, also over full-screen apps, and behaves exactly like the item. It hides as soon as the item is back. It can be turned off with "Floating bar when the menu bar item is hidden" in Manage displays and spaces › Advanced, and it is on by default.

## 3.2 Highlighting

The highlight tells you which logical space each display is showing. This section explains how it is worked out and what each look means.

Because macOS shows one picture of the item on every display's menu bar, the colours are seen from the display you're working on. The Manage window, by contrast, colours each Space on its own terms: strong when it is the one on screen (which also applies to a disconnected display's Space, wherever macOS moved it), and pale when another Space of its logical space is on screen.

| State | Look |
|---|---|
| Shown on the display you're working on (the one with the focus) | Solid orange (`systemOrange`), black bold number |
| Shown only on other displays (they differ, e.g. after an Option-click) | Pale orange fill (35 %), orange ring, bold number |
| Other tiles | No fill, outline in the menu bar's text colour |
| Switch failed | Red ring for 3.5 s + message naming the display |
| Option-Control drag: tile under the held window | Thick ring in the text colour (switches after 0.4 s) |

Colour is never the only signal. Current tiles also have a bold number, and VoiceOver reads the current Spaces in the item's label. Per-tile VoiceOver access is available in the Manage window.

## 3.3 Interactions

This section describes every way the user can act on the app and what happens in return. The tiles are the main entry point, and the menu and the two windows build on them.

### Clicking the tiles

A click on a tile switches every display that has a Space in that logical space, one after another. The clicked display goes last, so it keeps the focus. The switch happens when the button is let go, within half a second and without moving; pressing and holding doesn't switch. The tile turns orange as soon as macOS confirms the switch.

An Option-click switches only the display whose menu bar (or floating bar) was clicked. If that display has no Space in the logical space, a short message says so.

A right-click or Control-click on the tiles, or a click in a gap between groups, opens the menu. The menu has no Rename; renaming happens only in Manage displays and spaces. A click on the **!** opens the Setup check window. Command-dragging the item moves it along the menu bar, which is macOS's own behaviour, and the position is remembered.

### Resting on a tile

When the pointer rests on a tile, a column appears under it after 0.35 s. It shows the Space's full name and then each app with a window there (icon and name), front-most first, every app, or "No windows". The column opens under the tile when it fits, otherwise over it, and otherwise on the side with more room, where it scrolls. It stays open while the pointer is on the tile or on the column, and it disappears 0.25 s after the pointer leaves both, or when you click. Each app row glows under the pointer, and clicking a row switches to that Space and brings the app to the front. The column replaces the tile's tooltip.

### Option-Control drag

When "Option-Control-drag windows to Spaces" is on, the user can grab a window, then hold Option and Control and drag the pointer onto a tile. The tile under the pointer gets a thick ring, and after 0.4 s the display under the pointer switches to its Space in that logical space with the window still in the user's hand. Letting go drops the window there. Only that display switches, and a tile whose logical space has no Space on that display doesn't react. This works on the menu bar item and on the fallback bar.

### Manage displays and spaces

Choosing Manage displays and spaces in the menu opens a normal window, which can be closed, minimised and resized. Navspaces shows in the Dock while the window is open, and the window shows on every desktop. Like the manual window, it opens on the display under the pointer (the menu bar just clicked): where it was last if that was on this display, otherwise centred on it at its last size, shrunk to fit. Opening it again while it is open on another display brings it over; it doesn't follow you on its own.

The connected displays form a grid. Each logical space has a heading of three rows, titled on the left. The first row is Tile number ("1"). The second is Tile name ("Home"), coloured like the menu bar tile. The third is Tile displayed, a field for up to 2 characters that the menu bar tile shows instead of the number; when it is empty, the number shows greyed. Enter, Tab, a click elsewhere or leaving the window saves the field, and Tab moves on to the next column. Below the headings there is one row per display, in macOS's display order. Each row holds that display's Space in each column, or a dashed "Not assigned – <display>" cell, and then the display's full-screen Spaces.

A click on a heading switches every display, and a click on a Space switches only its display. Hovering shows the apps. After a switch, the window stays in front and keeps the focus.

Double-clicking or right-clicking a heading renames every Space in the column. Doing the same on a Space renames just that Space, which then moves to the column with that name, and doing it on a display name renames the display. Dragging a Space onto "Not assigned" in its own row (the cell lights up) gives it that column's name. Dragging a heading's name tile onto another heading's (which gets a thick ring) swaps the two logical spaces, with all their Spaces, in the grid and in the menu bar; only the app's order changes. A quick click on a heading still switches.

The disconnected displays follow the grid, with a dashed border, "last connected" in the name's tooltip, and a Forget button. Their Spaces line up under the columns of their logical spaces, with an empty dashed cell where the display has none; Spaces in no column (not found, or full-screen) follow after the columns. One of their Spaces can be dragged onto the row of the display it is on now, which moves it into that display's group; this changes only the grouping.

Command-Z undoes renames, Tile displayed changes, drags, swaps and Forget, and Shift-Command-Z redoes them, until the window closes.

At the bottom, the Advanced section has tick boxes for "Floating bar when the menu bar item is hidden" ✓ (on by default), "Show apps on hover" ✓ (on by default), "Option-Control-drag windows to Spaces" (off by default) and "Launch at login". Each one takes effect at once, and Launch at login shows what macOS really did. The whole window updates live.

### Help

Menu › Help › Current release shows an alert with the version and what's in this release; its "Open User Manual" button opens the manual.

Menu › Help › User manual opens a normal, read-only window with the user manual. The manual is built into the app and has the same text as docs/08-user-manual.md, and its text can be selected and copied. It opens with a five-step quick start, where each step has a picture drawn by the app (the tiles use the menu bar's own drawing, in light or dark mode), and the tile section starts with a picture of every tile look. Command-W closes the window and Command-M minimises it, and both shortcuts work in the Manage window too.

### The menu

The menu lists Manage displays and spaces first, in bold and 1 pt larger than the other items, with the system's two-displays symbol (`display.2`) to its left (opted in with `preferredImageVisibility = .visible`, since macOS 27 hides menu item images by default), and a separator under it. Renaming and the on/off settings (in its Advanced section) are found only there. Then come Setup check…, Refresh now, Help › (Current release, User manual), a version line that says "no network access", a build line ("Build 0.1.0_20261209232807": the release and the local time `scripts/bundle.sh` built it, from `NavspacesBuildID` in the Info.plist; its last 4 digits, the minutes and seconds, a weight heavier (medium) so two builds of one day are told apart at a glance; left out when missing or malformed), and Quit.

### Keyboard

The tiles take no keyboard input. They never take focus, by design, so they can't steal your typing. The Manage and manual windows support Command-Z, Shift-Command-Z, Command-W and Command-M as described above.

## 3.4 Setup check

The setup check tells the user in one place whether everything the app depends on is in order. It shows five lines, each marked ✓ or ✕, and each names the exact place to fix a problem:

1. Accessibility permission (needed only to press the Switch to Desktop shortcuts).
2. Switch to Desktop shortcuts on for every desktop you have (lists the ones that aren't).
3. "Move left a space" and "Move right a space" on (needed for full-screen Spaces and desktops beyond 16).
4. "Displays have separate Spaces" (informational; both settings work).
5. Reading the Space list works (time of last successful read).

A shortcut counts as on only when the keyboard settings say it is on and give it a key. One the settings don't mention (never turned on) counts as off, and the app never presses it.

The buttons "Open Accessibility Settings" and "Open Keyboard Settings" open those panes through Apple's `x-apple.systempreferences:` URLs. No other URLs exist in the app, and the code refuses to open any other kind.

## 3.5 First run

The first run should ask for as little as possible. This section describes what the user sees the first time the app starts.

1. The app starts, and its tiles appear in the menu bar. New items start at the left end of the status area, so the user should Command-drag the tiles towards the clock, which makes macOS hide them last.
2. Spaces and highlights work immediately, because reading needs no permission.
3. On the first click on a tile, if Accessibility isn't granted, macOS shows its own prompt and the amber **!** appears after the tiles. Nothing else is asked for.

## 3.6 Coexistence

Navspaces shares the screen with macOS's own tools for Spaces and windows. This section explains how it stays out of their way.

- **Mission Control:** the menu bar item is part of the menu bar, and the fallback bar stays put and is not shown as a window in the spread.
- **Stage Manager:** clicking the tiles never creates a stage or changes the active stage.
- **Dock and Cmd-Tab:** as a menu-bar app, Navspaces has no Dock icon and is not in Cmd-Tab, except while the Manage or manual window is open.
- **Full-screen apps and an auto-hiding menu bar:** the menu bar slides away and takes the item with it. The fallback bar stands in after a second and goes away when the menu bar comes back. If it is in the way, turn the fallback off in Manage displays and spaces › Advanced.
- **A crowded menu bar or the notch:** macOS hides the items furthest from the clock first, and the fallback bar stands in.
