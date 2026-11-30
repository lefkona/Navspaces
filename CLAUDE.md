# Navspaces

The app is Navspaces: `Navspaces.app`, SwiftPM package, executable target and process `Navspaces`, bundle ID `io.github.lefkona.Navspaces` (also the preferences domain and log subsystem).

A small macOS menu-bar app: one square tile per logical space (Spaces with the same name across displays) in the menu bar, a click switches every display; a floating bar stands in when macOS hides the item. Owner: Kamil Ośródka; repository `lefkona/Navspaces` (GitHub organisation lefkona).

## Priorities (in this order)
1. Security: no breaches, no data loss.
2. Reliability over fancy.
3. Simplicity: less is more.

## Hard rules
- **No third-party dependencies.** Apple frameworks only.
- **No networking, scripts, process launching, dynamic loading or event taps.** `scripts/source-check.sh` and `scripts/security-check.sh` enforce this; never weaken them to make a change pass.
- Never add entitlements, never turn off the hardened runtime, never add auto-update.
- Only the Mission Control shortcuts in `HotkeyID` may ever be posted (`KeyPoster`).
- The app writes only its own preferences. Never touch the user's windows or files.
- Window list: only `SpaceAppsReader.swift` may read it (hover icons), and only each window's number, owning process, layer, alpha and size. Never titles or contents, never Screen Recording. `source-check.sh` enforces this.
- Other apps: only `AppActivator` (System.swift) may bring one to the front, and only when the user clicks it in the apps column. Never quit, hide or force-quit apps (`source-check.sh` enforces this).
- Option-Control drag (opt-in) only reads pointer position, mouse buttons and modifier flags via public `NSEvent` class properties and presses a Switch to Desktop shortcut; macOS carries the window the user is holding. No AX, no mouse events, no global monitors (`source-check.sh` enforces this).
- Private API: only the read-only `CGSMainConnectionID`, `CGSCopyManagedDisplaySpaces`, `CGSGetActiveSpace` and `CGSCopySpacesForWindows` (hover icons; approved by the owner on 20 Oct 2026). Don't add private write calls (e.g. `CGSManagedDisplaySetCurrentSpace`).
- The only regular windows are "Manage displays and spaces" (`ManageWindow.swift`) and the User manual (`HelpWindow.swift`), both `AppWindow`; the app shows in the Dock only while one is open. The manual text lives in `UserManual.swift` and must match `docs/08-user-manual.md` (a test checks); update both when behaviour changes. The manual's pictures are described once in `ManualFigures.swift`: the app draws them (`FigureArt.swift`, tiles via `TileArt`) and `docs/images/*.svg` are generated from them; after changing a figure run `UPDATE_FIGURES=1 swift test --filter ManualFigureTests` (a test fails while they differ). The app never bundles image files. Disconnected displays' Spaces are remembered in `DisplayMemory` (own preferences); macOS still moves them, the app only groups them; dragging or forgetting in that window changes only this grouping.
- Pin GitHub Actions by full commit SHA with the version in a comment.

## Layout
- `Sources/NavspacesCore`: pure logic (Foundation only) with unit tests in `Tests/NavspacesCoreTests`. Put anything that can be tested here.
- `Sources/Navspaces`: AppKit glue (menu bar item, fallback bar, views, menu, key posting, monitor).
- `Sources/CGSPrivate`: C header for the private read-only call.
- `Assets/`: app icon (`AppIcon.svg`, rendered to `AppIcon.iconset` PNGs that `bundle.sh` turns into `AppIcon.icns`).
- `scripts/`: `bundle.sh` (build + sign), `security-check.sh` (binary checks), `source-check.sh` (forbidden APIs).
- `docs/`: requirements, architecture (with a code map of every file), UI/UX, security + pen-test plan, CI/CD, operations, pen-test report, user manual; `docs/images/` holds the manual's generated SVGs; `docs/superpowers/` holds past design specs and plans (historical).

## Build and test
macOS 26+ with Xcode 26:
```sh
swift test
scripts/bundle.sh 0.1.0
scripts/security-check.sh build/Navspaces.app
```
Cloud sessions can't compile macOS code: push a branch and read the CI run (`.github/workflows/ci.yml`) instead. CI is the source of truth for "it builds".

## Style
Match the existing code: small types, a `///` doc comment on every type and function (memberwise initialisers excepted) and on any property whose name doesn't say it all, no force unwraps on data from macOS or preferences. Timings are named constants; waits use the monotonic clock (`ContinuousClock`), never `Date()`. Display identifiers are compared ignoring case. When you add or rename a file, update the code map in `docs/02-architecture.md` §2.6.
