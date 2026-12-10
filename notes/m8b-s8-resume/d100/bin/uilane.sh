#!/bin/bash
# d100-ui lane: uilane.sh <label> <runtime e.g. iOS-27-0> <devtype e.g. iPhone-18-Pro> <forced 0|1> <outdir> <only-testing...>
# Takes the ONE machine-wide UI lane lock, creates a private d100- device, runs scripts/test-demo-ui.sh, deletes the device.
label="$1"; rt="$2"; dt="$3"; forced="$4"; out="$5"; shift 5
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-fitting-scroll
DD="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/dd-ui"
L="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
mkdir -p "$out"; log="$out/$label.log"; : > "$out/$label.status"
echo "WAITLOCK $(date +%T)" >> "$out/$label.status"
until mkdir "$L" 2>/dev/null; do sleep 60; done
udid=""
cleanup() {
  if [ -n "$udid" ]; then xcrun simctl shutdown "$udid" >/dev/null 2>&1; xcrun simctl delete "$udid" >/dev/null 2>&1; fi
  rm -rf "$L"
  echo "RELEASED $(date +%T)" >> "$out/$label.status"
}
trap cleanup EXIT INT TERM
printf 'd100-ui (d100-fitting-scroll) lane %s pid %s start %s\n' "$label" "$$" "$(date '+%F %T')" > "$L/owner"
echo "LOCKED $(date +%T)" >> "$out/$label.status"
n=$(ps -A | wc -l); free=$(df -g / | tail -1 | awk '{print $4}')
if [ "$n" -ge 3300 ] || [ "$free" -lt 8 ]; then echo "ABORT procs $n free $free" >> "$out/$label.status"; exit 3; fi
udid=$(xcrun simctl create "d100-$label" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt" 2>>"$log")
[ -n "$udid" ] || { echo "ABORT create" >> "$out/$label.status"; exit 4; }
echo "DEVICE $udid" >> "$out/$label.status"
xcrun simctl boot "$udid" >>"$log" 2>&1; xcrun simctl bootstatus "$udid" -b >>"$log" 2>&1
xcrun simctl ui "$udid" appearance light >>"$log" 2>&1
args=(); for t in "$@"; do args+=("-only-testing:$t"); done
f=""; [ "$forced" = "1" ] && f="--forced"
cd "$W" && scripts/test-demo-ui.sh "id=$udid" $f -derivedDataPath "$DD" -collect-test-diagnostics never "${args[@]}" > "$log" 2>&1
echo "RC $? $(date +%T)" >> "$out/$label.status"
full=$(grep -o 'full log: .*' "$log" | tail -1 | sed 's/full log: //')
[ -n "$full" ] && cp "$full" "$out/$label.full.log" && rm -f "$full"
grep -E "Test Case .*(passed|failed)|Executed|error:|Restarting|SHORT " "$out/$label.full.log" > "$out/$label.summary" 2>/dev/null
echo DONE >> "$out/$label.status"
