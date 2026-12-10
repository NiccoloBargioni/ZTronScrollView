#!/bin/bash
# d100-ui seam lane: seamlane.sh <label> <runtime> <devtype> <outroot> <scenario-file>
# scenario-file lines: <name> <test> [--forced] <launch args...>
label="$1"; rt="$2"; dt="$3"; out="$4"; sc="$5"
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-fitting-scroll
DD="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/dd-ui"
L="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
mkdir -p "$out"; st="$out/$label.status"; : > "$st"
echo "WAITLOCK $(date +%T)" >> "$st"
until mkdir "$L" 2>/dev/null; do sleep 60; done
udid=""
cleanup() {
  if [ -n "$udid" ]; then xcrun simctl shutdown "$udid" >/dev/null 2>&1; xcrun simctl delete "$udid" >/dev/null 2>&1; fi
  rm -rf "$L"; echo "RELEASED $(date +%T)" >> "$st"
}
trap cleanup EXIT INT TERM
printf 'd100-ui (d100-fitting-scroll) seam lane %s pid %s start %s\n' "$label" "$$" "$(date '+%F %T')" > "$L/owner"
echo "LOCKED $(date +%T)" >> "$st"
n=$(ps -A | wc -l); free=$(df -g / | tail -1 | awk '{print $4}')
if [ "$n" -ge 3300 ] || [ "$free" -lt 8 ]; then echo "ABORT procs $n free $free" >> "$st"; exit 3; fi
udid=$(xcrun simctl create "d100-$label" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt")
[ -n "$udid" ] || { echo "ABORT create" >> "$st"; exit 4; }
echo "DEVICE $udid" >> "$st"
xcrun simctl boot "$udid"; xcrun simctl bootstatus "$udid" -b >/dev/null; xcrun simctl ui "$udid" appearance light
cd "$W" || exit 5
while read -r name test rest; do
  [ -z "$name" ] && continue; case "$name" in \#*) continue ;; esac
  echo "RUN $name $(date +%T)" >> "$st"
  ZS_SEAM_DD="$DD" ZS_SEAM_TIMEOUT=900 scripts/seam/measure.sh "$udid" "$test" "$out/$name" -- $rest > "$out/$name.log" 2>&1 < /dev/null
  echo "END $name rc $? $(date +%T)" >> "$st"
done < "$sc"
echo DONE >> "$st"
