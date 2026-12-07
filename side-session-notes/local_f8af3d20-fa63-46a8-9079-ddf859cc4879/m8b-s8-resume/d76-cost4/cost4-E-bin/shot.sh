#!/bin/bash
# cost4-E shot.sh <udid> <bundle id> <outdir> <label> <wait-seconds> [launch args...]: the bundle id is REQUIRED (round 3's helper
# defaulted to another app: 15.9). Launch the seam lab, wait, lossless PNG, copy vf log, terminate. Load gate SHOTMAX (175), re-take
# up to 4 times when the 1-min load at the shot is >= SHOTMAX.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/env.sh
udid="$1"; bid="$2"; out="$3"; label="$4"; wait="$5"; shift 5
case "$bid" in dev.ztron.*) ;; *) echo "shot.sh: bundle id required, got '$bid'" >&2; exit 2 ;; esac
xcrun simctl get_app_container "$udid" "$bid" >/dev/null 2>&1 || { echo "shot.sh: $bid not installed on $udid" >&2; exit 3; }
mkdir -p "$out"
MAXL=${SHOTMAX:-175}
for attempt in 1 2 3 4; do
  while :; do
    l=$(sysctl -n vm.loadavg | awk '{print int($2)}'); p=$(ps -U $USER -o pid= | wc -l)
    [ "$l" -lt "$MAXL" ] && [ "$p" -lt 3300 ] && break
    sleep 10
  done
  devlock
  l0=$(sysctl -n vm.loadavg | awk '{print $2}')
  xcrun simctl terminate "$udid" "$bid" >/dev/null 2>&1
  D="$(xcrun simctl get_app_container "$udid" "$bid" data 2>/dev/null)"
  rm -f "$D/tmp/vf.log" "$D/tmp/busy.log"
  xcrun simctl launch --console-pty --terminate-running-process "$udid" "$bid" -ZTronScreen seamlab "$@" > "$out/$label.log" 2>&1 &
  pid=$!
  if [ -n "${SHOT_PRE:-}" ]; then sleep "${SHOT_PRE_AT:-3}"; eval "$SHOT_PRE"; sleep "$(python3 -c "print(max(0.1, $wait - ${SHOT_PRE_AT:-3}))")"; else sleep "$wait"; fi
  xcrun simctl io "$udid" screenshot --type=png "$out/$label.png" >/dev/null 2>&1
  l1=$(sysctl -n vm.loadavg | awk '{print $2}')
  sleep "${SHOT_TAIL:-0}"
  cp "$D/tmp/vf.log" "$out/$label.vf" 2>/dev/null
  xcrun simctl terminate "$udid" "$bid" >/dev/null 2>&1
  sleep 0.5
  kill "$pid" >/dev/null 2>&1
  wait "$pid" 2>/dev/null
  devunlock
  echo "$label $(date +%T) load0 $l0 load1 $l1 attempt $attempt bid $bid" >> "$out/shots.txt"
  python3 -c "import sys; sys.exit(0 if float('$l1') < $MAXL else 1)" && break
done
exit 0
