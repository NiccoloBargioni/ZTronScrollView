#!/bin/bash
# cost5-E costrun.sh <udid> <outdir> <label> <bundle> <screen> [args]: launch, wait WAIT s, copy busy.log, terminate; loads -> runs.txt
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
udid="$1"; out="$2"; label="$3"; bid="$4"; screen="$5"; shift 5
mkdir -p "$out"; MAXL=${COSTMAX:-30}
while :; do l=$(sysctl -n vm.loadavg | awk '{print int($2)}'); p=$(ps -U $USER -o pid= | wc -l); [ "$l" -lt "$MAXL" ] && [ "$p" -lt 3300 ] && break; sleep 10; done
l0=$(load1)
xcrun simctl terminate "$udid" "$bid" >/dev/null 2>&1
D="$(xcrun simctl get_app_container "$udid" "$bid" data 2>/dev/null)"; [ -n "$D" ] || { echo "$label NOTINSTALLED $bid" >> "$out/runs.txt"; exit 3; }
rm -f "$D/tmp/busy.log"
xcrun simctl launch --console-pty --terminate-running-process "$udid" "$bid" -ZTronScreen $screen "$@" > "$out/$label.log" 2>&1 &
lp=$!
sleep ${WAIT:-6.5}
cp "$D/tmp/busy.log" "$out/$label.busy" 2>/dev/null
l1=$(load1)
xcrun simctl terminate "$udid" "$bid" >/dev/null 2>&1; sleep 0.5; kill $lp >/dev/null 2>&1; wait $lp 2>/dev/null
echo "$label $(date +%T) load0 $l0 load1 $l1 bid $bid" >> "$out/runs.txt"
