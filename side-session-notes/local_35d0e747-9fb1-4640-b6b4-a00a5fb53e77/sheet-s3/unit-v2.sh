#!/bin/bash
# usage: unit-v2.sh <label> <base-udid> <dd-name> [extra xcodebuild args]  -- the ZTronScrollView unit suite on a private device (clone, else fresh)
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-sweet-payne-efd027/60b1bb3c-eb05-4b5d-a77f-8d8f0d0c9534/scratchpad
WT=${WT:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/sweet-payne-efd027}
label="$1"; base="$2"; dd="$SP/dd/$3"; shift 3
name="unit-$label"; c=""
cleanup() { if [ -n "$c" ]; then xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c" 2>/dev/null; fi; }
trap cleanup EXIT
echo "START $name $(date +%T) load=$(uptime | sed 's/.*load averages: //') head=$(git -C $WT rev-parse --short HEAD)" >> $SP/results.txt
for attempt in 1 2 3; do
  c=$(xcrun simctl clone "$base" "s9-$name" 2>>$SP/out/$name.clone.err) && [ -n "$c" ] && break
  c=""; sleep 40
done
if [ -z "$c" ]; then
  read -r tid rid < <(python3 $SP/devinfo.py "$base")
  c=$(xcrun simctl create "s9-$name" "$tid" "$rid" 2>>$SP/out/$name.clone.err) || { c=""; echo "DONE $name no device" | tee -a $SP/results.txt; exit 1; }
fi
xcrun simctl boot "$c" 2>>$SP/out/$name.clone.err; timeout 420 xcrun simctl bootstatus "$c" -b >>$SP/out/$name.clone.err 2>&1
cd "$WT" || exit 1
ZS_DEST="platform=iOS Simulator,id=$c" scripts/test.sh -derivedDataPath "$dd" -collect-test-diagnostics never "$@" > "$SP/out/$name.out" 2>&1
rc=$?
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
{
echo "DONE $name rc=$rc $(date +%T) load=$(uptime | sed 's/.*load averages: //') log=$full"
grep -E "Test run with [0-9]+ tests?|Executed [0-9]+ tests?, with|\*\* TEST (SUCCEEDED|FAILED) \*\*|✘ " "$full" | sort | uniq | head -20
} | tee -a $SP/results.txt
