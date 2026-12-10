#!/bin/bash
# build.sh <srcdir> <name> <Debug|Release> <bundle id> [extra build settings]: demo app, dd per src+cfg -> $G/apps/<name>.app re-bundle-id'd
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/rex-bin/cost/lib.sh"
src=$1; name=$2; cfg=$3; bid=$4; shift 4
dd=$G/dd-$(basename $src)-$cfg; mkdir -p $G/apps $G/logs
gate
echo "build $name start $(date +%T) load $(load1) free $(df -g /private/tmp | tail -1 | awk '{print $4}')" >> $G/logs/builds.txt
cd "$src" && ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj -configuration $cfg -derivedDataPath "$dd" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES "$@" > "$G/logs/build-$name.log" 2>&1
rc=$?
echo "build $name done rc=$rc $(date +%T) load $(load1)" >> $G/logs/builds.txt
if [ $rc = 0 ]; then rm -rf "$G/apps/$name.app"; cp -R "$dd/Build/Products/$cfg-iphonesimulator/ZTronScrollViewDemo.app" "$G/apps/$name.app"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $bid" "$G/apps/$name.app/Info.plist"; codesign --force --deep --sign - "$G/apps/$name.app" >/dev/null 2>&1; fi
exit $rc
