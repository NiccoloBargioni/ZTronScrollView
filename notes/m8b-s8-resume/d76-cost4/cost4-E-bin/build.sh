#!/bin/bash
# cost4-E build.sh <srcdir> <name> <Debug|Release> [bundle id]: demo app with own derived data -> apps/<name>.app (rebid when given)
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/env.sh
src=$1; name=$2; cfg=$3; bid=$4; dd=$G/dd-$cfg
gate
echo "build $name start $(date +%T) load $(load1)" >> $G/logs/builds.txt
cd "$src" && ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj -configuration $cfg -derivedDataPath "$dd" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES > "$G/logs/build-$name.log" 2>&1
rc=$?
echo "build $name done rc=$rc $(date +%T) load $(load1)" >> $G/logs/builds.txt
if [ $rc = 0 ]; then rm -rf "$G/apps/$name.app"; cp -R "$dd/Build/Products/$cfg-iphonesimulator/ZTronScrollViewDemo.app" "$G/apps/$name.app"
  if [ -n "$bid" ]; then /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $bid" "$G/apps/$name.app/Info.plist"; codesign --force --deep --sign - "$G/apps/$name.app" >/dev/null 2>&1; fi; fi
exit $rc
