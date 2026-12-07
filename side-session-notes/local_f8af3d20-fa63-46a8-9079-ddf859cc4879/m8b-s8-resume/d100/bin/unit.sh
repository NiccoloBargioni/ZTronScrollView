#!/bin/bash
# d100-ui hosted: unit.sh <label> <runtime> <devtype> <outdir> <only-testing...>  (takes the shared unit.lock per run)
label="$1"; rt="$2"; dt="$3"; out="$4"; shift 4
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-fitting-scroll
DD="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/dd-unit"
L=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/unit.lock
mkdir -p "$out"; st="$out/$label.status"; : > "$st"
until mkdir "$L" 2>/dev/null; do sleep 60; done
udid=""
cleanup() { if [ -n "$udid" ]; then xcrun simctl shutdown "$udid" >/dev/null 2>&1; xcrun simctl delete "$udid" >/dev/null 2>&1; fi; rm -rf "$L"; echo "RELEASED $(date +%T)" >> "$st"; }
trap cleanup EXIT INT TERM
printf 'label d100-ui unit %s\npid %s\nstart %s\n' "$label" "$$" "$(date '+%F %T')" > "$L/owner"
echo "LOCKED $(date +%T)" >> "$st"
n=$(ps -A | wc -l); free=$(df -g / | tail -1 | awk '{print $4}')
if [ "$n" -ge 3300 ] || [ "$free" -lt 8 ]; then echo "ABORT procs $n free $free" >> "$st"; exit 3; fi
udid=$(xcrun simctl create "d100-u-$label" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt")
[ -n "$udid" ] || exit 4
xcrun simctl boot "$udid"; xcrun simctl bootstatus "$udid" -b >/dev/null; xcrun simctl ui "$udid" appearance light
args=(); for t in "$@"; do args+=("-only-testing:$t"); done
cd "$W" && ZS_DEST="id=$udid" scripts/test.sh -derivedDataPath "$DD" "${args[@]}" > "$out/$label.log" 2>&1
echo "RC $? $(date +%T)" >> "$st"
full=$(grep -o 'full log: .*' "$out/$label.log" | tail -1 | sed 's/full log: //'); [ -n "$full" ] && mv "$full" "$out/$label.full.log"
echo DONE >> "$st"
