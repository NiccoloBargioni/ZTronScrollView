#!/bin/bash
# d100-ui T16 cost lane: costlane.sh <label> <runtime> <devtype> <forced 0|1> <outdir> <configs>
label="$1"; rt="$2"; dt="$3"; forced="$4"; out="$5"; cfgs="$6"
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-fitting-scroll
DD="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/dd-cost"
L="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
mkdir -p "$out"; st="$out/$label.status"; : > "$st"
until mkdir "$L" 2>/dev/null; do sleep 60; done
udid=""
cleanup() { if [ -n "$udid" ]; then xcrun simctl shutdown "$udid" >/dev/null 2>&1; xcrun simctl delete "$udid" >/dev/null 2>&1; fi; rm -rf "$L"; echo "RELEASED $(date +%T)" >> "$st"; }
trap cleanup EXIT INT TERM
printf 'd100-ui (d100-fitting-scroll) cost lane %s pid %s start %s\n' "$label" "$$" "$(date '+%F %T')" > "$L/owner"
echo "LOCKED $(date +%T) load $(sysctl -n vm.loadavg)" >> "$st"
n=$(ps -A | wc -l); free=$(df -g / | tail -1 | awk '{print $4}')
if [ "$n" -ge 3300 ] || [ "$free" -lt 8 ]; then echo "ABORT procs $n free $free" >> "$st"; exit 3; fi
udid=$(xcrun simctl create "d100-$label" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt")
[ -n "$udid" ] || exit 4
xcrun simctl boot "$udid"; xcrun simctl bootstatus "$udid" -b >/dev/null; xcrun simctl ui "$udid" appearance light
f=""; [ "$forced" = "1" ] && f="--forced"
cd "$W" && ZS_COST_CONFIGS="$cfgs" TEST_RUNNER_ZS_COST_CONFIGS="$cfgs" ZS_COST_RUNS=4 TEST_RUNNER_ZS_COST_RUNS=4 \
  scripts/test-demo-ui.sh "id=$udid" $f -configuration Release -derivedDataPath "$DD" -collect-test-diagnostics never \
  -only-testing:ZTronScrollViewDemoUITests/ShortCostUITests/testCost > "$out/$label.log" 2>&1
echo "RC $? $(date +%T) load $(sysctl -n vm.loadavg)" >> "$st"
full=$(grep -o 'full log: .*' "$out/$label.log" | tail -1 | sed 's/full log: //'); [ -n "$full" ] && mv "$full" "$out/$label.full.log"
D="$(xcrun simctl get_app_container "$udid" dev.ztron.ZTronScrollViewDemo data 2>/dev/null)"
[ -f "$D/tmp/busy.log" ] && cp "$D/tmp/busy.log" "$out/$label.busy.log"
echo DONE >> "$st"
