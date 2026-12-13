#!/bin/bash
# build-app.sh <srcdir> <name> <bundle id> <derivedData dir> <apps dir>
# Builds the demo app (Debug, arm64 simulator) in <srcdir> with the repo's scripts/build.sh (never raw xcodebuild), then copies
# it to <apps dir>/<name>.app, rewrites its CFBundleIdentifier (so that D and T install side by side on one device) and
# ad-hoc codesigns it.
KIT="$(cd "$(dirname "$0")" && pwd)"
source "$KIT/lib.sh"
src="$1"; name="$2"; bid="$3"; dd="$4"; apps="$5"
mkdir -p "$apps"
gate "" "$apps"
prog "build $name start (load $(load1), free $(df -g "$apps" | tail -1 | awk '{print $4}') GB)"
( cd "$src" && ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj -configuration Debug \
    -derivedDataPath "$dd" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES ) > "$apps/build-$name.log" 2>&1
rc=$?
prog "build $name done rc=$rc"
if [ $rc = 0 ]; then
  rm -rf "$apps/$name.app"; cp -R "$dd/Build/Products/Debug-iphonesimulator/ZTronScrollViewDemo.app" "$apps/$name.app" || exit 1
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $bid" "$apps/$name.app/Info.plist" || exit 1
  codesign --force --deep --sign - "$apps/$name.app" >/dev/null 2>&1
fi
exit $rc
