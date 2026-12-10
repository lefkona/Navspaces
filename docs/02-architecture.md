# 2. Technology and architecture

This chapter explains how Navspaces is built and why it is built that way. It first walks through the options that were weighed for each hard problem, then shows how the chosen pieces fit together, follows the main flows through the code, and ends with a map of every file. Read it before changing the code: most of the design follows from the priorities in [01-requirements.md](01-requirements.md), and the reasons recorded here explain choices that might otherwise look arbitrary.

## 2.1 Options considered

An app like Navspaces has to solve three problems that macOS doesn't solve for it: finding out which Spaces exist, switching between them, and showing them somewhere the user can always see. This section looks at each problem in turn, compares the available options, and records which one was chosen and why the others were rejected. It finishes with the language, build and dependency choices.

### How the app gets the list of Spaces

**No public API exists for this.** macOS offers no public way to list Spaces, so the app has to rely on a private one.

The app therefore uses `CGSCopyManagedDisplaySpaces`, a private function in SkyLight that CoreGraphics re-exports, together with `CGSGetActiveSpace` to learn which display you are using. This combination was **chosen** because it is read-only and returns every display with its Spaces and its current Space. Many Spaces tools (Spaceman, yabai, Amethyst, Hammerspoon) have used it for over 10 years, and it works on macOS 26 and 27. The risk is that Apple could change it. That risk is reduced by defensive parsing and by a clear "can't read Spaces" warning in place of a crash.

The hover icons (F10) need one more piece of information, namely which Space each window is on, and macOS has no public way to ask that either. For this the app combines `CGSCopySpacesForWindows`, which is private and read-only, with the public window list (`CGWindowListCopyWindowInfo`), and this pair was also **chosen**. Only each window's number, owning process, layer, alpha and size are used; titles would need Screen Recording and are never read. The code lives in `SpaceAppsReader.swift` only. The alternative considered was to remember the apps seen on each Space while it was showing, which needs only public API but would often be out of date.

A third option, screen-scraping Mission Control or the Accessibility tree of the Dock, was **rejected** because it is fragile, slow and needs more permissions.

### How the app switches Space

Switching is the riskiest thing the app does, so the options were compared on permissions and reliability as well as on outcome:

| Option | Permissions | Reliability | Verdict |
|---|---|---|---|
| Post the user's own "Switch to Desktop N" shortcut as a keyboard event (`CGEvent`) | Accessibility | High: it is exactly what macOS does when you press the keys. Requires the shortcut to be on. | **Chosen** for desktops 1–16. |
| Post "Move one Space left/right" N times (`CGEvent`) | Accessibility | Medium: visible steps, acts on the display under the mouse. | **Fallback** for full-screen Spaces and desktops > 16, only on the display under the pointer (the display whose menu bar was clicked). |
| AppleScript `tell System Events to key code …` (what Spaceman does) | Accessibility + Automation | Lower: slower (spawns Apple Events), a second permission, can time out. | Rejected. |
| Private `CGSManagedDisplaySetCurrentSpace` | none | **Low:** changes the picture but the Dock and window focus don't follow; windows end up on the wrong Space. | Rejected (data-loss-adjacent: windows appear "lost"). |
| yabai-style Dock injection | **SIP disabled** | High | Rejected: disabling System Integrity Protection is a major security downgrade. |
| Synthetic trackpad swipe events | Accessibility | Medium; depends on gesture settings | Rejected. |

The keyboard-shortcut method has one further advantage. Because the app can **read** your shortcut settings (`com.apple.symbolichotkeys`, read-only), it can tell you before a click that a shortcut is off, instead of failing silently. It presses only shortcuts those settings confirm on (`HotkeyTable.confirmedCombo`): one they don't mention counts as off, so a keystroke never lands in the app in front.

### UI technology

With the data and the switching settled, the remaining question was where the tiles should live.

A WidgetKit desktop widget was **rejected**. It can't refresh more often than about every 15 minutes, can't post keystrokes because it runs in a sandbox, and sits hidden behind windows; 01-requirements §1.4 gives the details.

A menu bar status item with small square tiles was **chosen**. It is always where the user looks, takes no desktop space, and stays narrow because it shows numbers only. It is a single `NSStatusItem` whose button holds a self-drawn `SpaceTilesView`, and `NavspacesCore/MenuBarGeometry` maps clicks to tiles. Because macOS may hide the item (when there is no room, beside the notch, or when the menu bar is hidden), a fallback panel stands in.

A floating `NSPanel` with AppKit views serves only the fallback bar, the apps column and messages. These panels are non-activating, so they never steal focus, and they appear on all Spaces.

### Language, build and dependencies

The last group of choices keeps the code easy to audit. Each one exists to reduce what a reviewer has to trust:

| Choice | Why |
|---|---|
| Swift 6 toolchain (Swift 5 language mode), AppKit, Foundation, CoreGraphics, ServiceManagement | All Apple system frameworks. No third-party code, so nothing to vet but our own. |
| Swift Package Manager, no `.xcodeproj` | A `Package.swift` is 30 readable lines; an Xcode project file is thousands of opaque lines. Builds the same on CI and on any Mac with `swift build`. |
| One tiny C target for the private, read-only function declarations | Correct C calling convention and CoreFoundation ownership rules (`CF_RETURNS_RETAINED`) instead of Swift `@_silgen_name` hacks. If Apple removes a symbol, the build fails loudly on CI instead of crashing on your Mac. |
| `scripts/bundle.sh` wraps the binary into `Navspaces.app` | Writes Info.plist, signs with hardened runtime. About 75 lines of readable shell. |

## 2.2 Architecture

This section shows how the chosen pieces fit together inside the one process that makes up the app. The diagram below is the whole app; nothing runs outside it.

```
┌───────────────────────────── Navspaces.app (one process, no network) ──────────────────────────────┐
│                                                                                                     │
│  AppKit layer (target: Navspaces)                           Pure logic (target: NavspacesCore)          │
│                                                                                                     │
│  AppDelegate ── owns everything, wires callbacks           Model / SnapshotParser  Space list       │
│     │                                                      LogicalSpaces    names → logical spaces  │
│     ├─ SpaceMonitor ── on change ─▶ BarController          Names            names, tile labels      │
│     │    • NSWorkspace activeSpaceDidChange, wake          DisplayMemory    unplugged displays      │
│     │                                                      TileOrder        tile order              │
│     │    • screen parameters change                        Hotkeys          parse symbolichotkeys   │
│     │    • 60 s timer (safety net)                         SwitchPlanner    Space → keys to press   │
│     │    └─ SpaceReader ──▶ CGSPrivate (C) ──▶ CGSCopyManagedDisplaySpaces (read-only)              │
│     │                                                                                               │
│     ├─ BarController ── MenuBarItem (NSStatusItem + SpaceTilesView); FallbackBar (NSPanel) when     │
│     │    the item is off screen; apps column (SpaceAppsReader), Option-Control drag, messages       │
│     │                                                                                               │
│     ├─ SpaceSwitcher ── plans with SwitchPlanner, posts CGEvents, verifies, retries once            │
│     │    └─ KeyPoster ──▶ CGEvent.post(.cghidEventTap)   (needs Accessibility)                      │
│     │                                                                                               │
│     ├─ Menu (right-click tiles) ── Manage displays and spaces, Setup check, Refresh, Help, Quit     │
│     ├─ ManageWindowController ── grid of logical spaces × displays, renames, Advanced settings      │
│     ├─ ManualWindowController ── UserManual text + FigureArt pictures (ManualFigure shapes)         │
│     ├─ Setup check ── Accessibility granted? shortcuts on? "Displays have separate Spaces" on?      │
│     └─ Preferences ── UserDefaults (own domain only) via Names and DisplayMemory validation          │
└─────────────────────────────────────────────────────────────────────────────────────────────────────┘
```

The app is split into two targets, and the reason for the split is safety. Everything that can go wrong in subtle ways, such as parsing the private data, numbering desktops, mapping Spaces to shortcuts and cleaning names, lives in `NavspacesCore`. That target uses only Foundation and is covered by unit tests. The AppKit layer is thin glue around it. For the same reason, the menu bar geometry (where each square tile goes, and which tile a click lands on) sits in `NavspacesCore/MenuBarGeometry.swift`. On the AppKit side, the floating panels (fallback bar, apps column and messages) share one `FloatingPanel` base, so that all of them stay non-activating.

## 2.3 Key flows

The diagram shows the parts; this section shows them working. It follows the four things the app does most often, step by step, so that you can trace any behaviour back to the code that produces it.

### Refresh

A refresh keeps the tiles in step with what macOS shows.

1. A refresh is triggered when the Space changes, the displays change, the Mac wakes, the 60 s timer fires, or the user chooses "Refresh now" in the menu.
2. `SpaceReader` calls `CGSCopyManagedDisplaySpaces`, which takes less than 1 ms.
3. `SnapshotParser` turns the result into a `Snapshot`. Unknown or malformed entries are skipped, never force-unwrapped.
4. `LogicalSpaces` groups the Spaces by name across displays. If the resulting tiles differ from the last ones, `BarController` redraws the menu bar item (and the fallback bar) with one tile per logical space, followed by the full-screen Spaces. Otherwise nothing happens.
5. On every occlusion change of the item's window, and every 2 s, `BarController` checks whether the item is on screen. Once it has been off screen for 1 s, the fallback bar shows, and the bar hides as soon as the item is back.

### Switch (click on a tile)

A single switch moves one display to one Space.

1. `SwitchPlanner` decides what to do:
   - For Desktop N (1–16) with its shortcut turned on, it presses that shortcut.
   - For a full-screen Space or a desktop above 16 on the display under the mouse, it presses "Move left/right a Space" k times.
   - Otherwise it presses nothing and explains why.
2. `KeyPoster` posts the key events with exactly the key code and modifiers stored in your shortcut settings.
3. `SpaceSwitcher` re-reads the Space list every 50 ms for up to 1 s, timed on the monotonic clock so that a change to the Mac's time can't cut the wait short. The switch has succeeded when that display's current Space is the target.
4. If the display has not switched after a Switch to Desktop press, the app presses it once more after 300 ms (a step with Control-arrow isn't repeated, since a second press would step again). If it still has not switched, the tile gets a red ring and a message gives the exact fix.
5. Clicks that arrive while a switch is in progress are ignored, so fast clicking can't queue up a storm of keystrokes.

### Switch a logical space (click on a numbered tile)

A click on a numbered tile builds on the single switch above, repeating it for each display.

1. `LogicalSpaces`, rebuilt on every refresh from the Space names, gives the column for the tile: at most one Space per display.
2. An Option-click switches only the display under the pointer, as a single switch. If that display has no Space in the column, a message says so.
3. For a plain click, `SwitchPlanner.order` lists the displays that are not showing their Space yet, with the display under the pointer last.
4. `SpaceSwitcher.switchAll` switches them one after another. Each switch is planned on a fresh read and verified as described above, and a failure doesn't stop the others.
5. If the clicked display's Space is showing but doesn't have the focus (`CGSGetActiveSpace`), its own shortcut is pressed once more (`SwitchPlanner.refocusPlan`), so that the focus stays where the user clicked.
6. Any failure gives a red ring on the tile and a message that names the display and the fix.

### Rename

Renaming happens only in the Manage window; the menu bar's menu has no Rename. The user double-clicks (or right-clicks › Rename) and types into a small dialog. `NameSanitizer.sanitize` then cleans the name: it trims it, limits it to 24 characters and removes control characters and text-direction override characters. The name is saved to the app's own preferences, and the tiles redraw.

## 2.4 How names are remembered

Names are the app's only real data, so it matters how each one is keyed and what it survives. The table below answers that for every kind of thing the app names or remembers.

| Thing | Key | Survives |
|---|---|---|
| Display | macOS display UUID (`CGDisplayCreateUUIDFromDisplayID`, same value as the Space list's "Display Identifier"); `Main` when Spaces span displays | Reboots, re-plugging, changing ports |
| Space | The Space's `uuid` from the Space list | Reboots, reordering Spaces |
| Space whose `uuid` is empty (macOS leaves it empty for the first desktop of a display) | display UUID + position, e.g. `…#1` | Reboots. Moves with position if you reorder |
| Logical space | Nothing stored: worked out from the Space names on every refresh (same name, ignoring case = same logical space) | As long as the names do |
| Tile order | `tileOrder`: one entry per logical space, first tile first; its folded name, or for an unnamed one its Space's key (so a desktop number change doesn't move it) | Reboots, reordering Spaces in Mission Control, renaming (the place moves to the new name) |
| Unplugged display was built-in | `builtIn` in its `displayMemory` record | Reboots |
| Remembered Space's macOS id | `id` in its `displayMemory` record, saved with `boot` (`kern.bootsessionuuid`, new at every boot) | Until the Mac restarts: macOS reuses ids, so ids from an earlier boot are dropped and the Space is matched by its uuid key |
| First Space shown | `firstSpaceBuiltIn` (default on) and `firstSpaceExternal` (default off), set only with `defaults write` | Everything |

When you delete a Space in Mission Control, its old name stays in the preferences, unused, and is ignored. Old entries are capped at 256, so the file can't grow forever. The same goes for the tile order: an entry whose logical space is gone stays (it comes back in place with its display) and is skipped; when the list is full, the oldest unused entries make room.

## 2.5 Tech stack summary

This section gathers the technology choices from the sections above into one table, for readers who want the whole picture at a glance.

| Layer | Choice |
|---|---|
| OS | macOS 26.0+ (built and tested on 26 in CI, checked by hand on 27) |
| Language | Swift (Swift 6 toolchain, Swift 5 language mode) |
| UI | AppKit (`NSPanel`, `NSView`, `NSStatusItem`, `NSAlert`) |
| System | CoreGraphics (`CGEvent`, window list, private read-only `CGS…` calls), AppKit (`NSRunningApplication` for the apps column), ServiceManagement (`SMAppService` for launch at login) |
| Storage | `UserDefaults`, own domain `io.github.lefkona.Navspaces` |
| Build | Swift Package Manager + `scripts/bundle.sh`, ad-hoc code signing with hardened runtime |
| Tests | XCTest (unit tests for `NavspacesCore`), `scripts/security-check.sh` (binary checks) |
| CI/CD | GitHub Actions on `macos-26`, CodeQL for Swift, SHA-256 per build, Dependabot for Actions |
| Third-party dependencies | **none** |

## 2.6 Code map

This section lists every file, what it holds and who uses it, so that you can find your way into the code. It is meant as a starting point: each type and function in the code carries a `///` comment with the details. In total the app has about 7,000 lines of Swift including comments (about 2,650 in `NavspacesCore` and about 4,400 in the app), plus about 1,650 lines of tests.

### Libraries (frameworks)

All the libraries the app uses are Apple's; there is no third-party code.

| Library | Used for | Where |
|---|---|---|
| Foundation | Data types, text, numbers, dates | Everywhere (the only one `NavspacesCore` uses) |
| AppKit | Menu bar item, windows, panels, views, drawing, menus, alerts, `NSRunningApplication` (apps column), `NSWorkspace` (notifications, System Settings links) | `Sources/Navspaces` |
| CoreGraphics | Posting the Switch to Desktop key events (`CGEvent`), the window list (`CGWindowListCopyWindowInfo`), display ids and UUIDs, Accessibility permission check (`CGPreflightPostEventAccess`) | `System.swift`, `SpaceAppsReader.swift` |
| CoreGraphics, private part (SkyLight) | Read-only: the Space list, the focused Space, a window's Spaces | Declared in `Sources/CGSPrivate/include/CGSPrivate.h`, called from `System.swift` and `SpaceAppsReader.swift` |
| ServiceManagement | Launch at login (`SMAppService.mainApp`) | `System.swift` |
| os | The unified log (`Logger`); never logs names | `System.swift` and callers |
| XCTest | Unit tests | `Tests/NavspacesCoreTests` |

### `Sources/NavspacesCore` (pure logic, Foundation only, unit-tested)

This target holds the logic that decides what the app shows and does. None of it touches the screen or the system, which is what makes it testable.

| File | Holds |
|---|---|
| `Model.swift` | `Space`, `Display`, `Snapshot`: the Space list as the app sees it |
| `SnapshotParser.swift` | Turns the private Space list's raw dictionaries into a `Snapshot`; type-checks everything, caps sizes, never traps |
| `Hotkeys.swift` | `KeyCombo`, `HotkeyID` (the only shortcuts the app may press), `HotkeyTable` (which shortcuts are confirmed on), `HotkeyParser` (reads `com.apple.symbolichotkeys`) |
| `SwitchPlanner.swift` | How to reach a Space (`SwitchPlan`), why it can't (`SwitchProblem`), the order displays switch in, and every user-facing switch message |
| `SetupCheck.swift` | The lines of the Setup check (permission, both kinds of shortcut, shared Spaces, reading the Space list) and which need fixing |
| `Names.swift` | `NameSanitizer` (cleans typed names), `TileLabel`, `NameChange` (undoable), `Names` (stored names, validated) |
| `LogicalSpaces.swift` | `TileTarget`; groups Spaces by name into logical spaces (`Column`, `Cell`), sorts them by the tile order, highlight and switch rules |
| `TileOrder.swift` | `TileOrder`: the user's order of the logical spaces (validated, capped), new ones at the end, renamed ones keep their place, swaps |
| `DisplayMemory.swift` | Remembers which Spaces belong to which display, so an unplugged display's Spaces stay grouped |
| `DisplayOverview.swift` | What the Manage window lists: connected and disconnected displays with their Spaces |
| `FirstSpaceRule.swift` | Whether a display's first Space is shown (`firstSpaceBuiltIn`, `firstSpaceExternal`) |
| `MenuBarGeometry.swift` | Tile positions in the menu bar item, which tile a click hits, where the apps column goes, Option-click rule |
| `BuildID.swift` | The build id shown in the menu (`<release>_yyyymmddhh24miss`), validated from the Info.plist |
| `WindowPlacement.swift` | Where the Manage and manual windows open: on the display under the pointer, keeping their last frame when it is already there |
| `DragArming.swift` | When an Option-Control drag over a tile switches (0.4 s rest, once per visit) |
| `SpaceApps.swift` | Picks normal app windows out of the window list; which apps are on a Space |
| `UserManual.swift` | The manual's text (same as `docs/08-user-manual.md`), its Markdown-subset parser, and the release notes |
| `ManualFigures.swift` | The quick start's pictures and the tile legend as shapes (`ManualFigure`, `FigureShape`) and their SVG form for `docs/images` |

### `Sources/Navspaces` (the app: AppKit glue)

This target connects the logic above to macOS: it draws the tiles and windows, listens for changes and talks to system services.

| File | Holds |
|---|---|
| `main.swift` | Starts the app as a menu-bar-only (accessory) app |
| `AppDelegate.swift` | Owns and wires everything; the menu; Help › Current release; the Setup check window (its lines come from `SetupCheck`) |
| `Core.swift` | `Preferences` (own `UserDefaults` domain, validated), `SpaceMonitor` (refresh on every change), `SpaceSwitcher` (press, verify, retry) |
| `System.swift` | The app's only contact points with macOS services: `SpaceReader`, `HotkeyReader`, `Screens`, `KeyPoster` (the only code that posts input), `AppActivator` (the only code that brings another app forward), `LoginItem`, `SettingsLinks` |
| `SpaceAppsReader.swift` | The only code that reads the window list (number, owner, layer, alpha and size only) |
| `BarController.swift` | Keeps the tiles in sync, the floating bar, the apps column, switching, Option-Control drag, renaming |
| `NamePrompt.swift` | The rename dialog |
| `MessagePanel.swift` | The short message under the tiles, e.g. why a switch failed |
| `MenuBarItem.swift` | `SpaceTilesView` (the row of tiles), `TileArt` (draws a tile and the "!"), `MenuBarItem` (the status item), `FallbackBar` |
| `BarViews.swift` | `TileModel`, `Palette`, `Metrics`, `FloatingPanel`, `PanelBoxView`, the Manage window's tiles, and the apps column (`AppsPanel` and its rows) |
| `ManageWindow.swift` | The Manage displays and spaces window: grid, renames, drags, swapping columns, undo, Advanced settings |
| `HelpWindow.swift` | The user manual window: renders `UserManual` blocks, pictures included |
| `FigureArt.swift` | Draws a `ManualFigure` with AppKit, in light and dark mode |
| `AppWindow.swift` | Base of the two normal windows: standard shortcuts, Dock icon while open, on every desktop, opened on the display under the pointer |

### `Sources/CGSPrivate`

This small C target exists only to declare the private calls safely.

| File | Holds |
|---|---|
| `include/CGSPrivate.h` | Declarations of the four read-only private calls (and nothing that changes state) |
| `CGSPrivate.c` | Empty; SwiftPM needs one C file to build the module |

### `Tests/NavspacesCoreTests`

Each test file is named after the `NavspacesCore` file it covers, with three exceptions: `Hotkeys` is tested in `SwitchPlannerTests`, `DisplayOverview` in `DisplayMemoryTests`, and `Model` through the parser and planner tests. `Fixtures.swift` holds Space lists shaped like the ones macOS returns. Two tests guard the documentation as well: `UserManualTests` keeps the app's manual and `docs/08-user-manual.md` identical, and `ManualFigureTests` keeps `docs/images` in step with the pictures.
