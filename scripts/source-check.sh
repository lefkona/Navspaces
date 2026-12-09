#!/bin/bash
# Source-level guard rails (run before building). Fails on APIs this app must never use.
set -euo pipefail
cd "$(dirname "$0")/.."
pattern='URLSession|NSURLConnection|import Network|NWConnection|NSAppleScript|OSAScript|Process\(|NSTask|dlopen|dlsym|CGEventTapCreate|NSUserAppleScriptTask|FileManager\.default\.removeItem|\.removeItem\(|CGSManagedDisplaySetCurrentSpace|CGSMoveWindowsToManagedSpace|AXUIElement|CGEventCreateMouseEvent|mouseEventSource|CGWarpMouseCursorPosition|addGlobalMonitorForEvents|kCGWindowName|CGWindowListCreateImage|SCScreenshotManager|SCStream|CGSAddWindowsToSpaces|CGSRemoveWindowsFromSpaces|CGSSetWindow|forceTerminate|\.terminate\(\)|\.hide\(\)|disable-library-validation|allow-dyld-environment-variables|NSBundle|Bundle\((path|url|identifier|for):|\.load\(\)|loadAndReturnError|principalClass|classNamed\(|CFBundle(Create|LoadExecutable|GetFunctionPointer|GetDataPointer)'
if grep -rnE "$pattern" Sources; then
  echo "FAIL  forbidden API found in Sources (see above)"
  exit 1
fi
echo "PASS  no forbidden APIs in Sources"

# Reading the window list (owner process and window number only) is allowed in one file.
window_reads="$(grep -rlE 'CGWindowListCopyWindowInfo|CGWindowListCreate|CGSCopySpacesForWindows' Sources \
  | grep -vE '^Sources/(Navspaces/SpaceAppsReader\.swift|CGSPrivate/include/CGSPrivate\.h)$' || true)"
if [[ -n "$window_reads" ]]; then
  echo "FAIL  window list read outside SpaceAppsReader.swift: $window_reads"
  exit 1
fi
echo "PASS  window list read only in SpaceAppsReader.swift"

# Bringing another app to the front (apps column click) is allowed in one place only.
# Any other .activate( call counts, except the app activating itself and layout constraints.
activations="$( { grep -rlE 'yieldActivation|activate\(from:' Sources || true
  grep -rnE '\.activate\(' Sources | sed -E 's/NSApp\.activate\(\)//g; s/NSLayoutConstraint\.activate\(//g' \
    | grep -E '\.activate\(' | cut -d: -f1 || true
} | sort -u | grep -vE '^Sources/Navspaces/System\.swift$' || true)"
if [[ -n "$activations" ]]; then
  echo "FAIL  other apps activated outside AppActivator (System.swift): $activations"
  exit 1
fi
echo "PASS  other apps activated only by AppActivator"

# Posting input (the Mission Control shortcuts) is allowed in KeyPoster only.
posting="$(grep -rlE 'CGEvent\(keyboardEventSource|CGEventCreateKeyboardEvent|\.post\(tap|CGEventPost|postToPid|postToPSN' Sources \
  | grep -vE '^Sources/Navspaces/System\.swift$' || true)"
if [[ -n "$posting" ]]; then
  echo "FAIL  input posted outside KeyPoster (System.swift): $posting"
  exit 1
fi
echo "PASS  input posted only by KeyPoster"
