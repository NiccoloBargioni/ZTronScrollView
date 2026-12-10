#!/bin/bash
# i28 mix: mixrec.sh <udid> <outdir> <label> <record-seconds> [launch args...]
# Under the session's seam lock (no XCUI, so no UI lock): records the screen (h264) while the seam lab runs with the args.
S8=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8
udid="$1"; out="$2"; label="$3"; secs="$4"; shift 4
mkdir -p "$out"
LS=$S8/seam.lock; HELD=""
cleanup() { [ -n "$HELD" ] && rm -rf "$HELD"; }
trap cleanup EXIT; trap 'exit 130' INT TERM
until mkdir "$LS" 2>/dev/null; do sleep 2; done
HELD="$LS"
printf 'i28-stretch-blur (M8b-s8 designer, session d65ceda0)\nlane mixrec %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$LS/owner"
B=dev.ztron.ZTronScrollViewDemo
xcrun simctl terminate "$udid" "$B" >/dev/null 2>&1
sleep 1
xcrun simctl io "$udid" recordVideo --codec=h264 --force "$out/$label.mov" > "$out/$label.rec.log" 2>&1 &
rpid=$!
sleep 1.5
xcrun simctl launch --terminate-running-process "$udid" "$B" -ZTronScreen seamlab "$@" > "$out/$label.log" 2>&1
sleep "$secs"
kill -INT "$rpid"; wait "$rpid" 2>/dev/null
xcrun simctl terminate "$udid" "$B" >/dev/null 2>&1
echo "$label $(date +%T) load $(uptime | sed 's/.*averages: //')" >> "$out/recs.txt"
