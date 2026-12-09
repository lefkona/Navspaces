# Windows open on the active display

## Intent

The owner wants Manage displays and spaces and the User manual to open where
they are working: on the active display (and Space), not where the window was
last closed.

## Goals

- Opening either window (menu, Help › User manual, Help › Current release's "Open User Manual" button)
  puts it on the display under the pointer: the menu bar just clicked.
- If the window's saved frame is already on that display (its centre lies on
  it), it opens there as before. Otherwise it opens centred on that display's
  visible area, at its saved size, shrunk to fit a smaller display.
- Opening a window that is already open on another display moves it.
- It already shows on every Space (`.canJoinAllSpaces`); that stays.

## Non-goals

- The window doesn't follow the pointer or the focus while it is open.

## Approaches

- **A. Place on open (picked).** Each `present()` places the window on the
  pointer's display, then brings it to front. Small, predictable.
- **B. Follow the active display while open.** Rejected by the owner: a window
  that jumps while you work gets in the way.
- **C. Use the display with the keyboard focus (`NSScreen.main`).** Dropped:
  for a menu-bar app with no focused window it may not be the menu bar
  clicked; the pointer always is. `NSScreen.main` stays the fallback.

## Design

- Pure geometry in `NavspacesCore` (`WindowPlacement.frame(saved:on:visible:)`),
  unit-tested: keep `saved` when its centre is inside the target display's
  frame; else the size clamped to `visible` and centred in it.
- `Screens.pointerScreen()` in `System.swift` (reads `NSEvent.mouseLocation`,
  like `pointerIdentifier()` already does), falling back to `NSScreen.main`.
- `AppWindow.present()` applies the placement before `bringToFront()`. The
  frame autosave keeps working, so the next open starts from the last frame.
- Docs: the manual (both copies), UI/UX, requirements, code map.

No new API beyond what the app already uses; no preferences change.
