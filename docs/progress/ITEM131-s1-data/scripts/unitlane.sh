#!/bin/bash
# usage: unitlane.sh <worktree> <name> <udid> <derivedData> [xcodebuild args...]
# One unit-test run (scripts/test.sh) on a private simulator, niced. No lock: unit lanes may run beside one UI lane.
W=$1; name=$2; id=$3; dd=$4; shift 4
D=/private/tmp/claude-501/s/640982767942/scratchpad
xcrun simctl boot "$id" 2>/dev/null; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1
cd "$W" && ZS_DEST="platform=iOS Simulator,id=$id" nice -n 15 scripts/test.sh -derivedDataPath "$dd" "$@" -collect-test-diagnostics never > "$D/logs/unit-$name.log" 2>&1
echo "exit=$?" >> "$D/logs/unit-$name.log"
xcrun simctl shutdown "$id" 2>/dev/null
