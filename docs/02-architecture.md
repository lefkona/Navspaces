# 2. Technology and architecture

## 2.1 Options considered

### How the app gets the list of Spaces

| Option | Verdict |
|---|---|
| Public API | **None exists.** macOS has no public API that lists Spaces. |
| `CGSCopyManagedDisplaySpaces` (private, in SkyLight, re-exported by CoreGraphics), plus `CGSGetActiveSpace` to know which display you are using | **Chosen.** Read-only, returns every display with its Spaces and its current Space. Used by many Spaces tools (Spaceman, yabai, Amethyst, Hammerspoon) for over 10 years, and works on macOS 26 and 27. Risk: Apple could change it; mitigated by defensive parsing and a clear "can't read Spaces" warning instead of a crash. |
| `CGSCopySpacesForWindows` (private, read-only) with the public window list (`CGWindowListCopyWindowInfo`), for the hover icons (F10) | **Chosen.** macOS has no public way to ask which Space a window is on. Only window numbers and owning processes are used; titles would need Screen Recording and are never read. Lives in `SpaceAppsReader.swift` only. Alternative considered: remember the apps seen on each Space while it was showing (public only, but stale). |
| Screen-scraping Mission Control / Accessibility tree of the Dock | Fragile, slow, needs more permissions. Rejected. |

### How the app switches Space

| Option | Permissions | Reliability | Verdict |
|---|---|---|---|
| Post the user's own "Switch to Desktop N" shortcut as a keyboard event (`CGEvent`) | Accessibility | High: it is exactly what macOS does when you press the keys. Requires the shortcut to be on. | **Chosen** for desktops 1–16. |
| Post "Move one Space left/right" N times (`CGEvent`) | Accessibility | Medium: visible steps, acts on the display under the mouse. | **Fallback** for full-screen Spaces and desktops > 16, only on the display under the pointer (the display whose menu bar was clicked). |
| AppleScript `tell System Events to key code …` (what Spaceman does) | Accessibility + Automation | Lower: slower (spawns Apple Events), a second permission, can time out. | Rejected. |
| Private `CGSManagedDisplaySetCurrentSpace` | none | **Low:** changes the picture but the Dock and window focus don't follow; windows end up on the wrong Space. | Rejected (data-loss-adjacent: windows appear "lost"). |
| yabai-style Dock injection | **SIP disabled** | High | Rejected: disabling System Integrity Protection is a major security downgrade. |
| Synthetic trackpad swipe events | Accessibility | Medium; depends on gesture settings | Rejected. |

The keyboard-shortcut method has one more advantage: the app can **read** your shortcut settings (`com.apple.symbolichotkeys`, read-only) and say before a click if a shortcut is off, instead of failing silently.

### UI technology

| Option | Verdict |
|---|---|
| WidgetKit desktop widget | Can't refresh faster than ~every 15 min, can't post keystrokes (sandbox), hidden behind windows. Rejected, see 01-requirements §1.4. |
| Menu bar status item with small square tiles | **Chosen** (7 Nov 2026, replacing the floating bars at the owner's request). Always where the user looks, takes no desktop space, numbers only so it stays narrow. One `NSStatusItem` whose button holds a self-drawn `SpaceTilesView`; clicks are mapped to tiles by `NavspacesCore/MenuBarGeometry`. macOS may hide the item (no room, notch, hidden menu bar), so a fallback panel stands in. |
| Floating `NSPanel`, AppKit views | Used before 7 Nov 2026 for one bar per display; now only for the fallback bar, the apps column and messages. Non-activating (never steals focus), on all Spaces. |

### Language, build and dependencies

| Choice | Why |
|---|---|
| Swift 6 toolchain (Swift 5 language mode), AppKit, Foundation, CoreGraphics, ServiceManagement | All Apple system frameworks. No third-party code, so nothing to vet but our own. |
| Swift Package Manager, no `.xcodeproj` | A `Package.swift` is 30 readable lines; an Xcode project file is thousands of opaque lines. Builds the same on CI and on any Mac with `swift build`. |
| One tiny C target for the private, read-only function declarations | Correct C calling convention and CoreFoundation ownership rules (`CF_RETURNS_RETAINED`) instead of Swift `@_silgen_name` hacks. If Apple removes a symbol, the build fails loudly on CI instead of crashing on your Mac. |
| `scripts/bundle.sh` wraps the binary into `Navspaces.app` | Writes Info.plist, signs with hardened runtime. About 60 lines of readable shell. |

## 2.2 Architecture

```
┌───────────────────────────── Navspaces.app (one process, no network) ──────────────────────────────┐
│                                                                                                     │
│  AppKit layer (target: Navspaces)                           Pure logic (target: NavspacesCore)          │
│                                                                                                     │
│  AppDelegate ── owns everything, wires callbacks           Model / SnapshotParser  Space list       │
│     │                                                      LogicalSpaces    names → logical spaces  │
│     ├─ SpaceMonitor ── on change ─▶ BarController          Names            names, tile labels      │
│     │    • NSWorkspace activeSpaceDidChange, wake          DisplayMemory    unplugged displays      │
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

**Why the split:** everything that can be wrong in subtle ways (parsing the private data, numbering desktops, mapping to shortcuts, cleaning names) lives in `NavspacesCore`, which uses only Foundation and has unit tests. The AppKit layer is thin glue. Menu bar geometry (where each square tile goes, which tile a click lands on) is in `NavspacesCore/MenuBarGeometry.swift` for the same reason; the AppKit floating panels (fallback bar, apps column, messages) share one `FloatingPanel` base so they all stay non-activating.

## 2.3 Key flows

**Refresh**
1. Trigger: Space changed / displays changed / Mac woke / 60 s timer / "Refresh now" in the menu.
2. `SpaceReader` calls `CGSCopyManagedDisplaySpaces` (< 1 ms).
3. `SnapshotParser` turns it into a `Snapshot`. Unknown or malformed entries are skipped, never force-unwrapped.
4. `LogicalSpaces` groups the Spaces by name across displays. If the tiles differ from the last ones, `BarController` redraws the menu bar item (and the fallback bar): one tile per logical space, then the full-screen Spaces. Otherwise nothing happens.
5. Every occlusion change of the item's window, and every 2 s, `BarController` checks whether the item is on screen; after 1 s off screen the fallback bar shows, and it hides as soon as the item is back.

**Switch (click on a tile)**
1. `SwitchPlanner` decides:
   - Desktop N (1–16) with its shortcut on → press that shortcut.
   - Full-screen Space or desktop > 16, on the display under the mouse → press "Move left/right a Space" k times.
   - Otherwise → don't press anything; explain why.
2. `KeyPoster` posts the key events with exactly the key code and modifiers stored in your shortcut settings.
3. `SpaceSwitcher` re-reads the Space list every 50 ms for up to 1 s, measured on the monotonic clock (a change of the Mac's time can't cut it short). Success = that display's current Space is the target.
4. Not switched → one retry after 300 ms → still not switched → red ring on the tile and a message with the exact fix.
5. Clicks while a switch is in progress are ignored, so fast clicking can't queue a storm of keystrokes.

**Switch a logical space (click on a numbered tile)**
1. `LogicalSpaces` (rebuilt on every refresh from the Space names) gives the column: one Space per display at most.
2. Option-click: only the display under the pointer, as a single switch (above); a message if it has no Space in the column.
3. Otherwise `SwitchPlanner.order` lists the displays not showing their Space yet, the display under the pointer last.
4. `SpaceSwitcher.switchAll` switches them one after another, each planned on a fresh read and verified as above; a failure doesn't stop the others.
5. If the clicked display's Space is showing but doesn't have the focus (`CGSGetActiveSpace`), its own shortcut is pressed once more (`SwitchPlanner.refocusPlan`), so the focus stays where the user clicked.
6. Any failure: red ring on the tile and a message naming the display and the fix.

**Rename**
Double-click (or right-click › Rename) in the Manage window; the menu bar's menu has no Rename → small dialog → name cleaned by `NameSanitizer.sanitize` (trim, max 24 characters, control and text-direction override characters removed) → saved to the app's own preferences → tiles redraw.

## 2.4 How names are remembered

| Thing | Key | Survives |
|---|---|---|
| Display | macOS display UUID (`CGDisplayCreateUUIDFromDisplayID`, same value as the Space list's "Display Identifier"); `Main` when Spaces span displays | Reboots, re-plugging, changing ports |
| Space | The Space's `uuid` from the Space list | Reboots, reordering Spaces |
| Space whose `uuid` is empty (macOS leaves it empty for the first desktop of a display) | display UUID + position, e.g. `…#1` | Reboots. Moves with position if you reorder |
| Logical space | Nothing stored: worked out from the Space names on every refresh (same name, ignoring case = same logical space) | As long as the names do |
| Unplugged display was built-in | `builtIn` in its `displayMemory` record | Reboots |
| First Space shown | `firstSpaceBuiltIn` (default on) and `firstSpaceExternal` (default off), set only with `defaults write` | Everything |

Deleting a Space in Mission Control leaves its old name unused in preferences; it is ignored. Old entries are capped at 256 so the file can't grow forever.

## 2.5 Tech stack summary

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

Every file, what it holds and who uses it. Each type and function in the code has a `///` comment with the details; this map is where to start. About 6,500 lines of Swift including comments (`NavspacesCore` about 2,400, the app about 4,200), and about 1,400 lines of tests.

### Libraries (frameworks)

All are Apple's; there is no third-party code.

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

| File | Holds |
|---|---|
| `Model.swift` | `Space`, `Display`, `Snapshot`: the Space list as the app sees it |
| `SnapshotParser.swift` | Turns the private Space list's raw dictionaries into a `Snapshot`; type-checks everything, caps sizes, never traps |
| `Hotkeys.swift` | `KeyCombo`, `HotkeyID` (the only shortcuts the app may press), `HotkeyTable`, `HotkeyParser` (reads `com.apple.symbolichotkeys`) |
| `SwitchPlanner.swift` | How to reach a Space (`SwitchPlan`), why it can't (`SwitchProblem`), the order displays switch in, and every user-facing switch message |
| `Names.swift` | `NameSanitizer` (cleans typed names), `TileLabel`, `NameChange` (undoable), `Names` (stored names, validated) |
| `LogicalSpaces.swift` | `TileTarget`; groups Spaces by name into logical spaces (`Column`, `Cell`), highlight and switch rules |
| `DisplayMemory.swift` | Remembers which Spaces belong to which display, so an unplugged display's Spaces stay grouped |
| `DisplayOverview.swift` | What the Manage window lists: connected and disconnected displays with their Spaces |
| `FirstSpaceRule.swift` | Whether a display's first Space is shown (`firstSpaceBuiltIn`, `firstSpaceExternal`) |
| `MenuBarGeometry.swift` | Tile positions in the menu bar item, which tile a click hits, where the apps column goes, Option-click rule |
| `DragArming.swift` | When an Option-Control drag over a tile switches (0.4 s rest, once per visit) |
| `SpaceApps.swift` | Picks normal app windows out of the window list; which apps are on a Space |
| `UserManual.swift` | The manual's text (same as `docs/08-user-manual.md`), its Markdown-subset parser, and the release notes |
| `ManualFigures.swift` | The quick start's pictures as shapes (`ManualFigure`, `FigureShape`) and their SVG form for `docs/images` |

### `Sources/Navspaces` (the app: AppKit glue)

| File | Holds |
|---|---|
| `main.swift` | Starts the app as a menu-bar-only (accessory) app |
| `AppDelegate.swift` | Owns and wires everything; the menu; Help › Current release; the Setup check |
| `Core.swift` | `Preferences` (own `UserDefaults` domain, validated), `SpaceMonitor` (refresh on every change), `SpaceSwitcher` (press, verify, retry) |
| `System.swift` | The app's only contact points with macOS services: `SpaceReader`, `HotkeyReader`, `Screens`, `KeyPoster` (the only code that posts input), `AppActivator` (the only code that brings another app forward), `LoginItem`, `SettingsLinks` |
| `SpaceAppsReader.swift` | The only code that reads the window list (number, owner, layer, alpha and size only) |
| `BarController.swift` | Keeps the tiles in sync, the floating bar, the apps column, switching, Option-Control drag, renaming; `NamePrompt`, `MessagePanel` |
| `MenuBarItem.swift` | `SpaceTilesView` (the row of tiles), `TileArt` (draws a tile and the "!"), `MenuBarItem` (the status item), `FallbackBar` |
| `BarViews.swift` | `TileModel`, `Palette`, `Metrics`, `FloatingPanel`, `PanelBoxView`, the Manage window's tiles, and the apps column (`AppsPanel` and its rows) |
| `ManageWindow.swift` | The Manage displays and spaces window: grid, renames, drags, undo, Advanced settings |
| `HelpWindow.swift` | The user manual window: renders `UserManual` blocks, pictures included |
| `FigureArt.swift` | Draws a `ManualFigure` with AppKit, in light and dark mode |
| `AppWindow.swift` | Base of the two normal windows: standard shortcuts, Dock icon while open, on every desktop |

### `Sources/CGSPrivate`

| File | Holds |
|---|---|
| `include/CGSPrivate.h` | Declarations of the four read-only private calls (and nothing that changes state) |
| `CGSPrivate.c` | Empty; SwiftPM needs one C file to build the module |

### `Tests/NavspacesCoreTests`

Test files are named after the `NavspacesCore` file they cover; `Hotkeys` is tested in `SwitchPlannerTests`, `DisplayOverview` in `DisplayMemoryTests`, and `Model` through the parser and planner tests. `Fixtures.swift` holds Space lists shaped like macOS's. `UserManualTests` keeps the app's manual and `docs/08-user-manual.md` identical; `ManualFigureTests` keeps `docs/images` in step with the pictures.
