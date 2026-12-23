#!/bin/bash
# build-app.sh <srcdir> <name> <bundle id> <derivedData dir> <apps dir> [configuration]
# Builds the demo app (arm64 simulator; Debug, or the configuration given: Stage 0 builds Release as well) in <srcdir> with the repo's scripts/build.sh (never raw xcodebuild), then copies
# it to <apps dir>/<name>.app, rewrites its CFBundleIdentifier (so that D and T install side by side on one device) and
# ad-hoc codesigns it.
KIT="$(cd "$(dirname "$0")" && pwd)"
source "$KIT/lib.sh"
src="$1"; name="$2"; bid="$3"; dd="$4"; apps="$5"; conf="${6:-Debug}"
mkdir -p "$apps"
gate "" "$apps"
prog "build $name ($conf) start (load $(load1), free $(df -g "$apps" | tail -1 | awk '{print $4}') GB)"
# COST_BUILD_TESTS=1 (run.sh -S): the Debug build also builds the UI tests, so that the kit's test file fails here and not in a lane.
extra=""; [ -n "${COST_BUILD_TESTS:-}" ] && [ "$conf" = Debug ] && extra="build-for-testing"
( cd "$src" && ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj -configuration "$conf" \
    -derivedDataPath "$dd" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES $extra ) > "$apps/build-$name.log" 2>&1
rc=$?
prog "build $name done rc=$rc"
if [ $rc = 0 ]; then
  rm -rf "$apps/$name.app"; cp -R "$dd/Build/Products/$conf-iphonesimulator/ZTronScrollViewDemo.app" "$apps/$name.app" || exit 1
  # the debug symbols beside the copy: attribute.py names the app's frames from them after the device is gone
  rm -rf "$apps/$name.app.dSYM"
  [ -d "$dd/Build/Products/$conf-iphonesimulator/ZTronScrollViewDemo.app.dSYM" ] &&
    cp -R "$dd/Build/Products/$conf-iphonesimulator/ZTronScrollViewDemo.app.dSYM" "$apps/$name.app.dSYM"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $bid" "$apps/$name.app/Info.plist" || exit 1
  codesign --force --deep --sign - "$apps/$name.app" >/dev/null 2>&1
fi
exit $rc
