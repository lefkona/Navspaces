# 6. Operations: install, set up, use, update, troubleshoot, uninstall

This chapter takes you through the whole life of Navspaces on your Mac: installing it, setting it up, using it day to day, updating it, fixing problems, backing up your names, removing it, and running the pen tests yourself. Each section is written to be followed in order, and the commands can be pasted as they are.

Everything here applies to macOS 26 and 27, and everything runs on your own Mac.

## 6.1 Install

There are two ways to get the app. Building it from source is the stronger option, because you run only code you can read; downloading a build made by CI is quicker. Both end with `Navspaces.app` in /Applications.

### Option A: build from source (strongest, recommended)

You need Xcode 26 or newer (from the App Store) and its command-line tools (`xcode-select --install`).

Paste the block below as a whole. Each step runs only if the previous one succeeded, so nothing is installed if a test or a security check fails.

```sh
git clone https://github.com/lefkona/Navspaces.git && cd Navspaces &&
git log -1 --format='%H %s' &&
swift test &&
scripts/bundle.sh 0.1.0 &&
scripts/security-check.sh &&
cp -R build/Navspaces.app /Applications/ &&
open /Applications/Navspaces.app
```

While it runs, look for three things: `git log` prints the commit you are building, `swift test` ends with all tests passed, and every `security-check.sh` line says PASS.

If you have already cloned the repository, run `cd Navspaces && git pull` and then the same block from `git log` onwards.

### Option B: download a CI build

1. Go to GitHub › [lefkona/Navspaces](https://github.com/lefkona/Navspaces) › Releases (or Actions › latest green run › Artifacts).
2. Download `Navspaces.zip`, then check that its hash matches the one on the release page or in the CI log:
   ```sh
   shasum -a 256 ~/Downloads/Navspaces.zip
   ```
3. Unzip it and move `Navspaces.app` to /Applications.
4. The app is not notarised, because there is no Apple developer account behind it, so remove the download quarantine for this one app:
   ```sh
   xattr -dr com.apple.quarantine /Applications/Navspaces.app
   open /Applications/Navspaces.app
   ```

## 6.2 First-run setup (once)

Once the app is installed, a few settings need to be made a single time before it can switch Spaces. The same steps, with pictures, are in the [user manual › Quick start](08-user-manual.md#quick-start).

1. **Turn on the Space shortcuts.** Go to System Settings › Keyboard › Keyboard Shortcuts… › Mission Control and tick **Switch to Desktop 1** and onwards, up to your number of desktops (macOS shows entries only for desktops that exist). You can keep the default keys (Control-1, Control-2, …) or pick your own, because the app reads whatever you set. Also keep **Move left a space / Move right a space** ticked; they are used for full-screen Spaces.
2. **Click any tile.** macOS asks you to give Navspaces **Accessibility** access. Allow it (System Settings › Privacy & Security › Accessibility), then click the tile again.
3. **Name things.** Right-click the tiles › Manage displays and spaces, then double-click a column heading, a Space or a display name.
4. **Place the tiles.** The tiles appear in the menu bar, one per logical space. Hold Command and drag them towards the clock, so that macOS hides them last when the menu bar gets full.
5. **Optionally,** right-click the tiles › Manage displays and spaces › Advanced and tick Launch at login.

To check everything at once, right-click the tiles › **Setup check…**. All five lines should show ✓, and the amber **!** disappears from the menu bar.

## 6.3 Daily use

With the setup done, the app needs little attention. This section collects the everyday tasks and how to do each one.

**Switching Space.** Click a tile, and every display switches to that logical space. An Option-click switches only the display whose menu bar you clicked.

**Opening the menu.** Right-click (or Control-click) the tiles in the menu bar.

**Renaming.** Open Manage displays and spaces and double-click a heading, which renames every display's Space in that logical space, or a Space, which renames just that one. The menu bar's menu has no Rename.

**Keeping the tiles visible.** Command-drag the tiles towards the clock, because macOS hides the items furthest from it first. If macOS hides them anyway, the floating fallback bar appears at the top of the main display. You can turn it off in Manage displays and spaces › Advanced › Floating bar when the menu bar item is hidden.

**Moving a window to another Space.** First, turn on Manage displays and spaces › Advanced › Option-Control-drag windows to Spaces; you only need to do this once. Then grab the window by its title bar, hold Option and Control, and drag the pointer onto a tile in the menu bar. Wait until the tile has had its thick ring for a moment and the Space changes, then let go.

**Seeing which apps are on a Space.** Rest the pointer on its tile. You can turn this off in Manage displays and spaces › Advanced › Show apps on hover.

**Jumping to an app on a Space.** Rest on the tile, move into the column and click the app.

**Showing or hiding first Spaces.** Run `defaults write io.github.lefkona.Navspaces firstSpaceExternal -bool true` (or `firstSpaceBuiltIn -bool false`), then choose Refresh now in the menu.

**Reading the manual or checking the version.** Open the menu › Help › User manual, or Help › Current release.

**Seeing all displays, including unplugged ones.** Open the menu › Manage displays and spaces. Forget drops an unplugged display you won't use again. Dragging one of its Spaces onto the bar of the display it is on now (in that window) stops grouping that Space under the unplugged display; windows don't move.

**Forcing a refresh.** Choose Refresh now in the menu. Normally this isn't needed, because the app refreshes automatically within 0.1 s, and also every 60 s.

## 6.4 Update

Updating means replacing the app with a newer build, which has one side effect worth knowing about.

1. Quit the old app (right-click the tiles › Quit Navspaces).
2. Pull or download the new version and repeat §6.1.
3. **Accessibility after an update:** macOS ties the permission to the app's signature, and each ad-hoc signed build has a new one. If clicks stop switching after an update, go to System Settings › Privacy & Security › Accessibility, select Navspaces and click **−**; then click a tile and allow access again. To avoid this, sign with your own stable certificate: create a "Code Signing" certificate in Keychain Access › Certificate Assistant, then run `SIGN_IDENTITY="Your Cert Name" scripts/bundle.sh 0.1.1`.

## 6.5 Troubleshooting

When something doesn't work, the app usually tells you why, and the Setup check is the first place to look. The table below lists the symptoms you may see and how to fix each one.

| Symptom | Fix |
|---|---|
| Amber **!** after the tiles | Click it; the Setup check names what's missing. |
| Click does nothing, message "Didn't switch to Desktop N" | Turn on "Switch to Desktop N" (§6.2 step 1). If it is on, check no other app uses the same key combination. |
| Message about Accessibility | §6.2 step 2, or §6.4 step 3 after an update. |
| Full-screen app tile says "only from its own display" | macOS steps through Spaces on the display under the pointer. Move the pointer onto that display first, or use Mission Control. |
| Only an amber **!** in the menu bar, no tiles | macOS didn't return the Space list (possible after a major macOS update). Quit and reopen; if it persists, open an issue with your macOS version. |
| Tiles missing from the menu bar | macOS hid them: the menu bar is full (or the notch is in the way), the menu bar is hidden (full-screen app, auto-hide), or Navspaces is switched off in System Settings › Menu Bar. The floating fallback bar stands in meanwhile. Command-drag other items away or Navspaces towards the clock. |
| Names gone after moving a Space | The first desktop of each display has no stable id in macOS, so its name follows its position. Rename it again. |

If you need more detail, the app's log shows what it is doing; names are never logged:

```sh
log stream --predicate 'subsystem == "io.github.lefkona.Navspaces"'
```

## 6.6 Back up and restore names

Your names and settings live in the app's preferences, so you can save them to a file and bring them back later. The first command exports them, and the second imports them:

```sh
defaults export io.github.lefkona.Navspaces ~/navspaces-backup.plist
defaults import io.github.lefkona.Navspaces ~/navspaces-backup.plist
```

## 6.7 Uninstall (leaves nothing behind)

Because the app writes only its own preferences and registers nothing besides an optional login item, removing it completely takes five steps:

1. Right-click the tiles › Manage displays and spaces › Advanced and untick Launch at login; then right-click the tiles › Quit Navspaces.
2. `rm -rf /Applications/Navspaces.app`
3. `defaults delete io.github.lefkona.Navspaces`
4. Go to System Settings › Privacy & Security › Accessibility and remove Navspaces.
5. Optionally, turn the Switch to Desktop shortcuts back off.

## 6.8 Pen tests on your Mac (P1–P16 from docs/04-security.md)

The security chapter defines sixteen manual pen tests; this section gives the exact steps for running them on your own Mac. Run them with the app installed and running, and record the results in `docs/07-pen-test-report.md`.

Start by setting two shell variables that the commands below use:

```sh
APP=/Applications/Navspaces.app; PID=$(pgrep -x Navspaces)
```

**P1, no network.** Expect no output from lsof and no rows with traffic in nettop:
```sh
lsof -nP -i -a -p "$PID"; nettop -p "$PID" -l 1 -x
```

**P2, integrity.** The hash must match the one on the release page or in the CI log:
```sh
shasum -a 256 ~/Downloads/Navspaces.zip
```

**P3, signature.** Expect flags=0x10000(runtime) and no entitlements:
```sh
codesign -dv --verbose=4 "$APP" 2>&1 | grep -E 'flags|Identifier|Signature'
codesign -d --entitlements - "$APP"
scripts/security-check.sh "$APP"
```

**P4, injection.** Build a dummy dylib that logs a line if it is loaded, then start the app with it; expect no "INJECTED":
```sh
printf '#include <stdio.h>\n__attribute__((constructor)) static void x(void){fprintf(stderr,"INJECTED\\n");}\n' > /tmp/inj.c
clang -dynamiclib /tmp/inj.c -o /tmp/inj.dylib
osascript -e 'quit app "Navspaces"' 2>/dev/null; pkill -x Navspaces
DYLD_INSERT_LIBRARIES=/tmp/inj.dylib "$APP/Contents/MacOS/Navspaces" & sleep 3; pkill -x Navspaces
open "$APP"
```

**P5, hostile names.** The command below prints four hostile names. Rename a Space by hand to each of them (copy and paste), and check that each shows at most 24 characters, literally, without a crash:
```sh
printf 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\nabc‮exe.txt\n%%@%%n%%s%%x\n🇵🇱🇵🇱👩‍👩‍👧‍👦é\n'
```

**P6, corrupt preferences.** The commands back up your preferences, fill them with garbage, start the app and restore the backup. Expect the app to start with default names and not crash:
```sh
pkill -x Navspaces
defaults export io.github.lefkona.Navspaces /tmp/navspaces-backup.plist
defaults write io.github.lefkona.Navspaces spaceNames -string garbage
defaults write io.github.lefkona.Navspaces tileLabels -string garbage
defaults write io.github.lefkona.Navspaces tileOrder -string garbage
defaults write io.github.lefkona.Navspaces displayMemory -string nope
open "$APP"; sleep 3; pgrep -x Navspaces && echo "still running: PASS"
pkill -x Navspaces; defaults import io.github.lefkona.Navspaces /tmp/navspaces-backup.plist; open "$APP"
```

**P12, login items.** Enable and then disable Launch at login, and run:
```sh
sfltool dumpbtm 2>/dev/null | grep -i -A3 navspaces
```

The remaining tests need no commands; you carry them out by hand:

- **P7, keystroke scope:** open TextEdit with an empty document and click tiles quickly 20 times. Expect the Spaces to switch and no characters to appear in TextEdit.
- **P8, permission revoked:** remove Navspaces from Accessibility while it runs, then click a tile. Expect a message, the amber !, and no crash.
- **P9, shortcut off:** untick "Switch to Desktop 3" and click tile 3. Expect a message naming "Switch to Desktop 3"; tick it again afterwards.
- **P10, hot-plug and sleep:** unplug and replug the external display, then sleep and wake the Mac. Expect correct areas within a second, with names kept.
- **P11, data loss:** note the window count per app (Window menu) before and after 5 minutes of switching. Expect them to be identical.
- **P13, Option-Control drag scope:** see docs/04-security.md P13.
- **P14, hover icons scope:** see docs/04-security.md P14.
- **P15, apps column clicks:** see docs/04-security.md P15.
- **P16, fallback bar scope:** see docs/04-security.md P16.
