# 4. Security: threat model, controls and pen-test plan

This chapter explains how Navspaces is kept safe. It starts with what there is to protect, describes every way the app could be reached or misused, matches each threat with the control that answers it, and ends with the tests that prove the controls work. Security is the project's first priority, so this chapter is the one to read before any change that touches input, windows, files, the build or permissions.

## 4.1 What there is to protect

Before looking at threats, it helps to be clear about what an attacker could gain or what a bug could damage. Four things matter, and the first matters most:

| Asset | Why it matters |
|---|---|
| Your keyboard and input | The app holds **Accessibility** permission, which allows posting keystrokes. If the app were hijacked, that power could type into other apps. This is the main risk. |
| Your windows, apps and files | Data loss would mean windows "lost" on hidden Spaces, or files changed. |
| The app binary and its build | A tampered build would inherit the Accessibility permission. |
| Your Space and display names | Low value, but should not leak (they can hint at what you work on). |

## 4.2 Attack surface (v0.1)

An attacker can only reach the app through the ways it connects to the rest of the system. This section lists every such connection and states whether it exists. Most of the answers are "no", and that is by design.

| Surface | Present? |
|---|---|
| Network (outgoing or listening) | **No.** No networking code, no network entitlement needed, verified on the binary in CI. |
| IPC: XPC, Mach services, Apple Events, URL schemes, distributed notifications | **No.** The app registers none and accepts none. |
| Files read | Own preferences; `com.apple.symbolichotkeys` (read-only). |
| Files written | Own preferences only (`~/Library/Preferences/io.github.lefkona.Navspaces.plist`), including `displayMemory`: per display its id, name, whether it is built in, last-connected time, the boot its Space ids come from (ids from an earlier boot are dropped, since macOS reuses them) and its Spaces' keys, ids and names (validated on read, capped at 16 displays × 64 Spaces), and `tileOrder`: the logical spaces' order keys (validated on read, capped at 256 entries of at most 200 characters). |
| Processes launched | **None.** |
| Scripts | **None** (no AppleScript, no shell, no JavaScript). |
| Event taps (reading keyboard/mouse) | **None.** The app only *posts* events; it never listens to your typing. With "Option-Control-drag windows to Spaces" on, it samples the pointer position, which mouse buttons are down and which modifier keys are held (public `NSEvent.mouseLocation`, `pressedMouseButtons`, `modifierFlags`) 20 times a second. No key codes, no typed text, no event tap or global monitor, no permission. |
| Private API | Read-only calls only: `CGSMainConnectionID` (the app's own connection), `CGSCopyManagedDisplaySpaces` (the Space list), `CGSGetActiveSpace` (which Space has focus) and `CGSCopySpacesForWindows` (which Space a window is on, for the hover icons). |
| Other apps' windows | Read only, on hover, in `SpaceAppsReader.swift`: the public window list's window number, owning process, layer, alpha and size, to work out which apps are on a Space. Never titles or contents (so no Screen Recording permission), never stored, never changed. Nothing else touches windows: Option-Control drag works because macOS itself carries a window you are holding when the Space changes. |
| User input | Names typed into the rename dialog and the Tile displayed fields. |
| Bundled files | **None** besides the binary, Info.plist and the icon. The user manual and its pictures are compiled into the binary; the pictures are drawn by the app's own code, never loaded from files or the network. |
| Third-party code | **None.** |

## 4.3 Threats (STRIDE) and controls

With the assets and the attack surface known, this section goes through the threats one by one, using the STRIDE categories (spoofing, tampering, repudiation, information disclosure, denial of service and elevation of privilege). Each threat is followed by the control that answers it. The numbers T1–T15 are used elsewhere in the documentation.

**T1. Code injection into the app**, to borrow its Accessibility permission (for example through `DYLD_INSERT_LIBRARIES` or a malicious plugin). The hardened runtime is on (`--options runtime`), and the app has no entitlements that weaken it: no `disable-library-validation`, no `allow-dyld-environment-variables` and no `get-task-allow`. The app loads no plugins or bundles, and CI fails if the binary isn't signed this way.

**T2. A tampered binary**, from a swapped build or a compromised CI. The defence starts with building only from source you can read. GitHub Actions are pinned to full commit SHAs, and the SHA-256 of each build is published and printed in the CI log; releases also carry a build provenance attestation. Building from source on your own Mac remains the strongest option. Finally, macOS TCC ties the Accessibility grant to the code signature, so a swapped binary loses the permission.

**T3. Keystroke abuse**, in which the app is made to type something other than a Space shortcut. `KeyPoster` can only post key codes that come from your own Mission Control shortcut settings (IDs 79, 81 and 118–133), and only for shortcuts those settings confirm on; one they don't mention is never pressed. It rejects anything else. Only one switch runs at a time, clicks during a switch are ignored, and a switch presses at most 32 keys.

**T4. Malicious names**, such as very long names, control characters, right-to-left override spoofing or format strings. `NameSanitizer.sanitize` strips control characters, Unicode bidi overrides and isolates (U+202A–U+202E, U+2066–U+2069) and zero-width characters. It then collapses whitespace, trims the name and cuts it to 24 characters, counted by grapheme (2 for Tile displayed). Names are only ever displayed as plain text and never interpreted. This is unit-tested.

**T5. A tampered preferences file**, where another process writes junk. On load, every value is type-checked and sanitised again, invalid entries are dropped, the number of entries is capped at 256, and invalid values fall back to defaults. Any local process running as you could already do worse, so this control is about not crashing rather than about trust.

**T6. The private API changes shape** in a macOS update. The parser checks every type, skips unknown entries and never force-unwraps. If nothing usable is returned, the menu bar item shows only the amber **!**. Unit tests cover malformed input.

**T7. Data loss**, meaning windows stranded or files changed. The app never moves, closes or hides windows, and it never touches files except its own preferences. Switching uses macOS's own shortcuts, so macOS's own logic decides what is shown. `CGSManagedDisplaySetCurrentSpace` was rejected for exactly this reason.

**T8. Information disclosure of names.** Names stay in the app's own preferences, names are never logged, and there is no network. Unified log messages contain only counts and error codes.

**T9. The supply chain**, through a dependency or CI. The app has zero dependencies. Workflows use least privilege (`permissions: contents: read` by default), no secrets, no `pull_request_target` and no self-hosted runners. Dependabot watches only the GitHub Actions pins, and CodeQL scans the Swift code.

**T10. Denial of service**, from a flood of Space-change notifications or display hot-plugging. Bursts of notifications are coalesced into one read per 100 ms, and the app redraws only when the snapshot actually changed. (Only while a switch is being verified does the app re-read the list every 50 ms, for at most 1 s.)

**T11. Elevation of privilege.** The app runs as you, never asks for admin rights, and installs no helpers, launch agents or daemons. Launch at login uses Apple's `SMAppService.mainApp`, which you can see and turn off in System Settings › General › Login Items.

**T12. An unintended switch while dragging** (Option-Control drag). The feature is off by default. It needs the left button, Option and Control held together and the pointer resting for 0.4 s on a tile. It switches only the display under the pointer, fires once per tile visit, and presses only the allowed Switch to Desktop shortcut, the same as a click.

**T13. Information disclosure through the hover icons**, which reveal which apps are open. The icons are shown only on your own screen and only while you hover. They are read fresh each time and never stored or logged, and they consist only of app names and icons, never window titles or contents. The feature can be turned off in Manage displays and spaces › Advanced.

**T14. Unintended app activation** from the apps column. An app is activated only when you click its row. The app is then brought to the front through the public `NSRunningApplication` API, just as a Dock click does, and it is never quit, hidden or changed, and neither are its windows. Only `AppActivator` may do this, which `source-check.sh` enforces.

**T15. The documentation pictures** (`docs/images/*.svg`, shown on GitHub). They are generated by the unit tests from the same shapes the app draws, as plain SVG with inline styles and no scripts, links or external files, which `ManualFigureTests` checks. They are not part of the app.

## 4.4 Security controls checklist (each one is checked somewhere)

A control is only worth something if it is checked. This section lists every control, numbered C1–C15, together with the place where it is verified, so that none of them rests on good intentions alone.

| ID | Control | Where checked |
|---|---|---|
| C1 | No networking symbols in the binary (`socket`, `connect`, `URLSession`, `NWConnection`, `CFStream`, `getaddrinfo`…) | CI `security-check.sh`, pen test P1 |
| C2 | Hardened runtime flag set, no entitlements | CI `security-check.sh`, pen test P3 |
| C3 | No `NSAppleScript`, `Process`/`NSTask`, `system`, `popen`, `dlopen`, `NSBundle load` | CI `security-check.sh` (binary symbols) and `source-check.sh` (source, including `NSBundle` and `Bundle` loading) |
| C4 | No event taps (`CGEventTapCreate`) | CI `security-check.sh` |
| C5 | Only allow-listed hotkey IDs posted | Unit tests (`SwitchPlannerTests`) |
| C6 | Names sanitised | Unit tests (`NamesTests`), pen test P5 |
| C7 | Preferences validated | Unit tests, pen test P6 |
| C8 | Parser never crashes on malformed data | Unit tests (`SnapshotParserTests`) incl. randomised fuzz test |
| C9 | Actions pinned to SHAs, least-privilege workflows | Review + Dependabot |
| C10 | Build integrity: SHA-256 per build, pinned actions, provenance attestation on releases | Release workflow, pen test P2 |
| C11 | Static analysis | CodeQL (Swift) on pushes to `main`, PRs and weekly |
| C12 | Forbidden APIs never appear in source | CI `source-check.sh` |
| C13 | No window access, mouse-event posting, cursor warping or global event monitors (`AXUIElement`, `CGEventCreateMouseEvent`, `mouseEventSource`, `CGWarpMouseCursorPosition`, `addGlobalMonitorForEvents`) | CI `source-check.sh`, pen test P13 |
| C14 | Window list read in one file only; window titles, screen capture and private window-changing calls never appear (`kCGWindowName`, `CGWindowListCreateImage`, ScreenCaptureKit, `CGSAddWindowsToSpaces`, `CGSSetWindow…`) | CI `source-check.sh`, pen test P14 |
| C15 | Other apps are brought to the front only by `AppActivator` (any other `.activate(` call fails the check); quitting, force-quitting or hiding apps never appears (`forceTerminate`, `.terminate()`, `.hide()`) | CI `source-check.sh`, pen test P15 |
| C16 | Input is posted only by `KeyPoster` in `System.swift` (`CGEvent(keyboardEventSource:`, `.post(tap:`, `CGEventPost` anywhere else fails the check) | CI `source-check.sh` |

## 4.5 Pen-test plan

The checklist above says where each control is checked; this section describes the tests themselves. Some run automatically on every build, and the rest need a real Mac and a person.

The automated tests run in CI on a macOS 26 runner. They cover C1–C8 and C11–C15, plus a launch smoke test that fails if the app opens any socket.

The manual tests run on a real Mac with macOS 26 or 27 and take about 20 minutes. The exact commands are in `docs/06-operations.md` §6.8.

| ID | Test | Pass when |
|---|---|---|
| P1 | **No network:** run the app, switch Spaces a few times, then `lsof -i -a -p $(pgrep -x Navspaces)` and `nettop -p $(pgrep -x Navspaces) -l 1` | No sockets listed, no traffic |
| P2 | **Integrity:** compare `shasum -a 256 Navspaces.zip` to the release page and CI log (or build from source) | Hashes match |
| P3 | **Signature and hardening:** `codesign -dv --verbose=4` and `codesign -d --entitlements -` on the app | `flags=0x10000(runtime)`, no entitlements |
| P4 | **Library injection:** `DYLD_INSERT_LIBRARIES=/tmp/x.dylib /Applications/Navspaces.app/Contents/MacOS/Navspaces` | Library is ignored (hardened runtime strips DYLD vars) |
| P5 | **Hostile names:** rename a Space to 200 characters, to text containing U+202E, to `%@%n%s`, to emoji/combining characters; type the same into a Tile displayed field | Stored ≤ 24 characters (≤ 2 for Tile displayed), overrides removed, displayed literally, no crash |
| P6 | **Corrupt preferences:** `defaults write io.github.lefkona.Navspaces spaceNames -string garbage` (and the same for `tileLabels` and `tileOrder`), also an array of 10,000 items, then relaunch | App starts with defaults, no crash |
| P7 | **Keystroke scope:** with TextEdit focused, click tiles quickly 20 times | Only Space switches happen; no characters typed into TextEdit |
| P8 | **Permission revoked mid-run:** remove Accessibility while running, click a tile | No crash; amber **!** and clear message |
| P9 | **Shortcut off:** turn off "Switch to Desktop 3" (or, on a fresh account, never turn it on), click tile 3 | Message names the shortcut to turn on; nothing else pressed |
| P10 | **Display hot-plug and sleep/wake:** unplug/replug the external display, sleep/wake | Tile groups match the connected displays within about a second, names kept |
| P11 | **Data loss check:** before/after a session of switching, compare window counts per app (`Window` menu) | Nothing closed, nothing missing |
| P12 | **Persistence check:** `sfltool dumpbtm \| grep -i spaces` after enabling/disabling Launch at login | Only the app itself is registered; nothing left after disabling |
| P13 | **Option-Control drag scope:** with the setting off, Option-Control-drag a window over the tiles; then turn it on, sweep a held window quickly across the tiles, then rest on one | Off: nothing happens. On: no switch while sweeping; one switch after resting; window arrives with its size and content unchanged; Option-clicking a tile without holding a window switches only the clicked display, as Option-click does |
| P14 | **Hover icons scope:** hover tiles of several Spaces, then open System Settings › Privacy & Security › Screen Recording | Each column lists the right apps; no Screen Recording prompt; Navspaces is not in the Screen Recording list; windows unchanged |
| P15 | **Apps column clicks:** hover a tile, move into the column, hover each row, click one; repeat for a Space on another display | Rows glow one at a time; nothing happens on hover alone; a click shows that Space and brings only that app to the front; no app quits, hides or loses a window |
| P16 | **Fallback bar scope:** make the menu bar item disappear (open a full-screen app; or fill the menu bar), then bring it back | The fallback bar appears after about a second, takes no focus, switches like the item and goes away when the item is back; nothing else changes |

The results are recorded in `docs/07-pen-test-report.md`.
