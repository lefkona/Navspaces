# Windows Open on the Active Display Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Manage displays and spaces and the User manual open on the display under the pointer.

**Architecture:** A pure `WindowPlacement` function decides the frame; `AppWindow.present()` applies it on the pointer's screen.

**Tech Stack:** Swift, AppKit, Foundation, XCTest.

**Spec:** `docs/superpowers/specs/2026-12-09-window-on-active-display-design.md`

## Global Constraints

- Apple frameworks only; no new private API; no preferences change.
- `///` comments on every new type and function; no force-unwraps of macOS data.
- `UserManual.swift` and `docs/08-user-manual.md` stay identical.
- Branch `window-on-active-display` from `dev`; PR into `dev`.

## Review Focus

1. A saved frame partly on two displays: the display holding its centre wins. → `testKeepsFrameWhoseCentreIsOnTarget`, `testMovesFrameWhoseCentreIsElsewhere`.
2. Window bigger than the target display: shrunk to the visible area, never off screen. → `testShrinksToSmallerDisplay`.
3. Pointer on no screen (between displays): the window goes to `NSScreen.main`; with no screen at all, the frame is left alone. → hand check.

---

### Task 1: `WindowPlacement`

**Files:** Create `Sources/NavspacesCore/WindowPlacement.swift`, `Tests/NavspacesCoreTests/WindowPlacementTests.swift`.

**Produces:** `public enum WindowPlacement { public static func frame(saved: CGRect, on screen: CGRect, visible: CGRect) -> CGRect }`

- [ ] Tests: keep (centre on target), move (centre elsewhere → same size, centred in `visible`), shrink (larger than `visible` → equals `visible` size, inside it).
- [ ] Run `swift test --filter WindowPlacementTests`: fails (missing type).
- [ ] Implement; run again: passes. Commit.

### Task 2: Apply it when a window opens, and docs

**Files:** `Sources/Navspaces/System.swift` (`Screens.pointerScreen()`), `Sources/Navspaces/AppWindow.swift` (`present()`), the docs named in the spec.

- [ ] `pointerScreen() -> NSScreen?`: screen containing `NSEvent.mouseLocation`, else `NSScreen.main`.
- [ ] `present()`: if a screen is found, `setFrame(WindowPlacement.frame(saved: frame, on: screen.frame, visible: screen.visibleFrame), display: true)` before `bringToFront()`.
- [ ] Docs updated; `swift test`, `scripts/bundle.sh 0.1.0`, `scripts/security-check.sh build/Navspaces.app`, `scripts/source-check.sh` pass. Commit.
- [ ] Hand check (owner): open each window from the menu bar of each display; it appears on that display, also when already open elsewhere.
