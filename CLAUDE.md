# Navspaces

This file is the briefing for AI coding assistants that work on Navspaces. It says what the app is, which rules can never be bent, where the code lives, how to build it and how the code should read. Read it in full before changing anything; the rules here outrank convenience.

The app is called Navspaces. The built app is `Navspaces.app`; the SwiftPM package, its executable target and the running process are all named `Navspaces`; and the bundle ID is `io.github.lefkona.Navspaces`, which also serves as the preferences domain and the log subsystem.

Navspaces is a small macOS menu-bar app. It shows one square tile in the menu bar for each logical space, which is a set of Spaces that share the same name across displays, and a click on a tile switches every display. When macOS hides the menu bar item, a floating bar stands in for it. The owner is Kamil Ośródka, and the code lives in the repository `lefkona/Navspaces` (GitHub organisation lefkona).

## Priorities

Every decision in this project is settled by three priorities, in this order:

1. Security: no breaches, no data loss.
2. Reliability over fancy.
3. Simplicity: less is more.

## Hard rules

The rules below follow from those priorities. They are not preferences: a change that breaks one of them is wrong, even if it builds and its tests pass. Several are enforced automatically by the check scripts, and those scripts must never be weakened to let a change through.

- **No third-party dependencies.** Use Apple frameworks only.
- **No networking, scripts, process launching, dynamic loading or event taps.** `scripts/source-check.sh` and `scripts/security-check.sh` enforce this; never weaken them to make a change pass.
- Never add entitlements, never turn off the hardened runtime, and never add auto-update.
- Only the Mission Control shortcuts listed in `HotkeyID` may ever be posted, and only by `KeyPoster`.
- The app writes only its own preferences. It never touches the user's windows or files.
- Only `SpaceAppsReader.swift` may read the window list (for the hover icons), and it may read only each window's number, owning process, layer, alpha and size. It never reads titles or contents and never uses Screen Recording. `source-check.sh` enforces this.
- Only `AppActivator` (in `System.swift`) may bring another app to the front, and only when the user clicks that app in the apps column. The app never quits, hides or force-quits other apps; `source-check.sh` enforces this.
- Option-Control drag is opt-in. It only reads the pointer position, the mouse buttons and the modifier flags through public `NSEvent` class properties, and then presses a Switch to Desktop shortcut; macOS itself carries the window the user is holding. It uses no AX, posts no mouse events and installs no global monitors; `source-check.sh` enforces this.
- The only private API allowed is the read-only set `CGSMainConnectionID`, `CGSCopyManagedDisplaySpaces`, `CGSGetActiveSpace` and `CGSCopySpacesForWindows` (the last one is for the hover icons, approved by the owner on 20 Oct 2026). Don't add private calls that change state, such as `CGSManagedDisplaySetCurrentSpace`.
- The only regular windows are "Manage displays and spaces" (`ManageWindow.swift`) and the User manual (`HelpWindow.swift`). Both are `AppWindow`s, and the app shows in the Dock only while one of them is open.
- The manual's text lives in `UserManual.swift` and must match `docs/08-user-manual.md` exactly; a test checks this. When behaviour changes, update both.
- The manual's pictures are described once, in `ManualFigures.swift`. The app draws them (`FigureArt.swift`, with tiles drawn by `TileArt`), and `docs/images/*.svg` are generated from the same description. After changing a figure, run `UPDATE_FIGURES=1 swift test --filter ManualFigureTests`; a test fails while the two differ. The app never bundles image files.
- The Spaces of disconnected displays are remembered in `DisplayMemory`, inside the app's own preferences. macOS still moves those Spaces; the app only groups them. Dragging or forgetting in the Manage window changes only this grouping.
- Pin GitHub Actions by full commit SHA, with the version in a comment.

## Layout

The repository is split so that everything that can be tested sits apart from the code that talks to macOS. Knowing the split tells you where a change belongs.

- `Sources/NavspacesCore`: pure logic that uses only Foundation, with unit tests in `Tests/NavspacesCoreTests`. Put anything that can be tested here.
- `Sources/Navspaces`: the AppKit glue (menu bar item, fallback bar, views, menu, key posting, monitor).
- `Sources/CGSPrivate`: the C header for the private read-only calls.
- `Assets/`: the app icon. `AppIcon.svg` is rendered to the PNGs in `AppIcon.iconset`, which `bundle.sh` turns into `AppIcon.icns`.
- `scripts/`: `bundle.sh` (build and sign), `security-check.sh` (binary checks) and `source-check.sh` (forbidden APIs).
- `docs/`: requirements, architecture (with a code map of every file), UI/UX, security and pen-test plan, CI/CD, operations, pen-test report and user manual. `docs/images/` holds the manual's generated SVGs, and `docs/superpowers/` holds past design specs and plans, which are historical.

## Build and test

On macOS 26 or later with Xcode 26, these three commands run the tests, build and sign the app, and check the binary:

```sh
swift test
scripts/bundle.sh 0.1.0
scripts/security-check.sh build/Navspaces.app
```

Cloud sessions can't compile macOS code. Instead, push a branch and read the CI run (`.github/workflows/ci.yml`). CI is the source of truth for whether the code builds.

## Style

New code should look like the code around it, so that a reviewer can check it quickly. Keep types small. Give every type and function a `///` doc comment (memberwise initialisers excepted), and do the same for any property whose name doesn't say it all. Never force-unwrap data that comes from macOS or from preferences. Make timings named constants, and measure waits with the monotonic clock (`ContinuousClock`), never with `Date()`. Compare display identifiers ignoring case. When you add or rename a file, update the code map in `docs/02-architecture.md` §2.6.
