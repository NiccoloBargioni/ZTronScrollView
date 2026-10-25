#!/bin/bash
# usage: scripts/seam/lane.sh <udid> <label> [--forced] [-only-testing:... ...]
# Runs SeamProbeUITests on <udid> with its own derived data (.dd/<label>) and copies the app's seam-*.tsv logs to
# scripts/seam/out/<label>/.
cd "$(dirname "$0")/../.." || exit 1
root="$PWD"
udid="$1"; label="$2"; shift 2
dd="${SEAM_DD:-$label}"
out="$root/scripts/seam/out/$label"
mkdir -p "$out"
"$root/scripts/test-demo-ui.sh" "platform=iOS Simulator,id=$udid" "$@" \
  -derivedDataPath "$root/.dd/$dd" -collect-test-diagnostics never > "$out/xcodebuild.txt" 2>&1
echo "exit=$?" >> "$out/xcodebuild.txt"
find "$HOME/Library/Developer/CoreSimulator/Devices/$udid/data/Containers/Data/Application" -name 'seam-*.tsv' \
  -exec cp {} "$out"/ \; 2>/dev/null
echo "LANE DONE $label" >> "$out/xcodebuild.txt"
