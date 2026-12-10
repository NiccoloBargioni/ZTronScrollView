#!/bin/bash
# buildapp.sh <name> <Debug|Release> <bundle id> [extra xcodebuild args...]: demo app from the worktree, own derived data -> apps/<name>.app
source "$(dirname "$0")/lib.sh"
name=$1; cfg=$2; bid=$3; shift 3
dd=$G/dd-$name
gate
cd "$W" && ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj -configuration $cfg -derivedDataPath "$dd" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES "$@" > "$G/logs/build-$name.log" 2>&1
rc=$?
echo "build $name rc=$rc $(date +%T)"
if [ $rc = 0 ]; then rm -rf "$G/apps/$name.app"; cp -R "$dd/Build/Products/$cfg-iphonesimulator/ZTronScrollViewDemo.app" "$G/apps/$name.app"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $bid" "$G/apps/$name.app/Info.plist"; codesign --force --deep --sign - "$G/apps/$name.app" >/dev/null 2>&1; fi
exit $rc
