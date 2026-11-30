# 7. Pen-test report: v0.1.0

This chapter records the results of the security tests planned in [04-security.md §4.5](04-security.md), using the commands in [06-operations.md §6.8](06-operations.md). It shows what has been verified so far, what still has to be checked on a real Mac, what was found and fixed, and which risks are accepted. Read it to judge how much of the security design has been proven rather than merely promised.

## 7.1 Automated (GitHub Actions, macOS 26.6.2, Xcode 26.6, Swift 6.3.3), 19 Oct 2026

The automated checks were the first to run, so their results come first. The results below come from the first CI runs on `main` on 19 Oct 2026. CI repeats these checks on every push (Actions tab › CI), and both the unit test suite and `source-check.sh` (C13–C15) have grown since then.

| Control | Check | Result |
|---|---|---|
| C12 | No forbidden APIs in source (`source-check.sh`) | PASS |
| C5–C8 | 35 unit tests: parser robustness incl. 2,000-case random fuzz, malformed and oversized input; name sanitising (bidi overrides, control chars, 24-char grapheme-safe cut, format strings); preference validation and 256-entry cap; switch planning incl. allow-list of shortcut ids and modifier bits | PASS |
| C1 | No socket/DNS imports; no URLSession / CFNetwork / Network.framework symbols; no networking frameworks linked | PASS |
| C1 | Launch smoke test: app runs 5 s, `lsof -i` shows **no sockets** | PASS |
| C2 | Hardened runtime flag set; **no entitlements** | PASS |
| C3 | No process launching, no AppleScript / Apple Events, no `dlopen`/`dlsym` | PASS |
| C4 | No event taps or HID managers (app never reads input) | PASS |
| — | Only `/System/Library` and `/usr/lib` libraries linked; bundle holds only the binary (no helpers, frameworks, plug-ins); Info.plist has no URL schemes, services, AppleScript or ATS exceptions | PASS |
| C11 | CodeQL 2.27.2, security-and-quality queries on all app and core sources | PASS: 0 error-level findings |

## 7.2 Manual on a real Mac (macOS 27): not yet recorded

CI can't click tiles or watch Spaces change, so the remaining tests need a real Mac. None of them has been recorded yet; the empty boxes below are waiting for those results.

| ID | Test | Result | Notes |
|---|---|---|---|
| P1 | No network (`lsof`, `nettop`) | ☐ | |
| P2 | SHA-256 matches CI / release | ☐ | |
| P3 | Signature: runtime flag, no entitlements | ☐ | |
| P4 | `DYLD_INSERT_LIBRARIES` ignored | ☐ | |
| P5 | Hostile names | ☐ | |
| P6 | Corrupt preferences | ☐ | |
| P7 | Keystroke scope (TextEdit stays empty) | ☐ | |
| P8 | Permission revoked mid-run | ☐ | |
| P9 | Shortcut off → clear message | ☐ | |
| P10 | Display hot-plug, sleep/wake | ☐ | |
| P11 | No windows lost | ☐ | |
| P12 | Login item cleaned up | ☐ | |
| P13 | Option-drag scope | ☐ | |
| P14 | Hover icons: no Screen Recording, windows unchanged | ☐ | |
| P15 | Apps column clicks | ☐ | |
| P16 | Fallback bar scope | ☐ | |

The same session on macOS 27 should also confirm that the app behaves as designed. These functional checks are:

| Check | Result |
|---|---|
| One menu bar item, one tile per logical space (same name across displays), numbered in Mission Control order | ☐ |
| Fallback bar appears within about 2 s when the item is hidden (full-screen app, crowded menu bar) and goes when it's back | ☐ |
| Tile numbers match "Switch to Desktop N" (click 4 on the second display goes there) | ☐ |
| Highlight follows Space changes made with the keyboard, trackpad and Mission Control | ☐ |
| Full-screen app shows as dashed "FS" tile | ☐ |
| Clicking a tile never steals focus from the app you're typing in | ☐ |
| The fallback bar stays put in Mission Control; no Stage Manager stage is created | ☐ |

## 7.3 Findings

The testing so far turned up two problems, both in the build pipeline rather than in the app, and both are fixed. The automated tests found no security problems in the app code.

| # | Severity | Finding | Status |
|---|---|---|---|
| 1 | Low (build only) | `security-check.sh` misread `otool` output for universal binaries and failed the build | Fixed in CI before release |
| 2 | Info | CodeQL job lacked `actions: read` | Fixed |
| — | — | No security findings in the app code from automated tests | — |

## 7.4 Residual risks (accepted for v0.1)

No design removes every risk. These five remain, and each has been accepted for v0.1 for the reason given:

1. **Private API.** A future macOS could change `CGSCopyManagedDisplaySpaces`. The impact is limited: the menu bar item would show only the amber "!", with no crash and no data loss.
2. **Accessibility is powerful.** This risk is reduced by the small size of the code (about 6,500 lines of Swift including comments), the key allow-list, the absence of any event reading, the hardened runtime and the CI binary checks. Any future change to `KeyPoster` should be reviewed with care.
3. **Not notarised.** Downloads need the quarantine flag removed. Building from source avoids this.
4. **Ad-hoc signature.** Accessibility must be granted again after each update, unless you sign with your own certificate (06-operations §6.4).
5. **CI isn't a real macOS 27 desktop.** Switching, highlighting and Stage Manager behaviour can only be verified on a real Mac (§7.2).
