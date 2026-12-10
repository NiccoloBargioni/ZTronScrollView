#!/bin/bash
# d100-rest-expanded T16 cost lane (side-by-side apps, @bid= tokens in the configs): costlane2.sh <lane label> <runtime> <devtype> <outdir> <rep-from> <rep-to> [batch reps, default 4]
# Configs: $CFG (label|args lines, default bin2/costcfg.txt). Per rep the speeds (n, f) and the configs are rotated (ABAB
# rotated, plane.sh's order). Per batch: waits for 1-min load < 30 holding no lock, takes cost.lock then the UI lane lock
# (if the UI lock is busy the cost lock is released and retried after 60 s), boots the lane's private device (light,
# ApplicationAccessibilityEnabled 0, read back), runs ShortCostUITests/testCost from the scratch worktree (Debug), copies
# the app's tmp/busy.log, shuts the device down, releases both locks, 90 s gap. The device is deleted at the end.
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/rex-bin/cost/lib.sh"
lane="$1"; rt="$2"; dt="$3"; out="$4"; r0="$5"; r1="$6"; bs="${7:-4}"
C="${COSTWT:-$W}"; DDC="${DDCOST:-$G/dd-d-Debug}"; CFG="${CFG:-$NB/cfg-rep.txt}"; APPS="${APPS:-$G/apps}"; SETTLE="${SETTLE:-240}"; APPS_LIST="${APPS_LIST:-D T}"; BIDS="${BIDS:-dev.ztron.cost.D dev.ztron.cost.T}"
mkdir -p "$out"; st="$out/$lane.status"; touch "$st"
udid=""
cleanup() { droplocks; [ "${KEEPDEV:-0}" = 1 ] || rmdev "$udid"; echo "EXIT $(date +%T)" >> "$st"; }
trap cleanup EXIT
trap 'exit 130' INT TERM
CF=(); while IFS= read -r line; do CF+=("$line"); done < <(grep -v '^#' "$CFG" | grep '|')
n=${#CF[@]}; SPS=(${SPEEDS:-n f}); m=${#SPS[@]}
plan() { local r j i sp c p=""
  for r in $(seq "$1" "$2"); do
    for j in $(seq 0 $((m - 1))); do sp=${SPS[$(( (j + r) % m ))]}
      # odd reps forward, even reps reversed (each pair's order alternates: AB / BA), rotated by the rep
      for i in $( [ $((r % 2)) = 1 ] && seq 0 $((n - 1)) || seq $((n - 1)) -1 0 ); do c=${CF[$(( (i + r) % n ))]}
        p="$p${c%%|*}-$sp-$r|$sp|${c#*|};"; done; done; done
  echo "$p"; }
uid=$(xcrun simctl list devices | grep "d100r2-rex-c-$lane (" | head -1 | grep -o '[0-9A-F-]\{36\}')
for b in $(seq "$r0" "$bs" "$r1"); do
  e=$((b + bs - 1)); [ $e -gt "$r1" ] && e=$r1
  P=$(plan "$b" "$e")
  until [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt 30 ]; do sleep 60; done
  takelock "$LCOST" "cost lane $lane reps $b-$e"
  echo "BATCH $b-$e LOCKED $(date +%T) load $(load1)" >> "$st"
  if [ -z "$uid" ]; then
    gate; uid=$(xcrun simctl create "d100r2-rex-c-$lane" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt")
  fi
  udid="$uid"
  gate
  xcrun simctl boot "$udid" >/dev/null 2>&1; xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
  xcrun simctl ui "$udid" appearance light >/dev/null 2>&1
  xcrun simctl spawn "$udid" defaults write com.apple.Accessibility ApplicationAccessibilityEnabled -bool false >/dev/null 2>&1
  ax=$(xcrun simctl spawn "$udid" defaults read com.apple.Accessibility ApplicationAccessibilityEnabled 2>&1)
  echo "DEVICE $udid appearance $(xcrun simctl ui "$udid" appearance) ax $ax" >> "$st"
  log="$out/$lane-b$b.log"
  X=(); if [ "$b" = "$r0" ]; then for t in ${FIRSTEXTRA:-}; do X+=("-only-testing:$t"); done; fi
  for b2 in $BIDS; do xcrun simctl uninstall "$udid" "$b2" >/dev/null 2>&1; done
  for a in $APPS_LIST; do xcrun simctl install "$udid" "$APPS/$a.app"; done
  pause "$SETTLE"
  while :; do
    if mkdir "$LUI" 2>/dev/null; then
      printf 'label d100-rest-expanded cost lane %s reps %s-%s\npid %s\nstart %s\n' "$lane" "$b" "$e" "$$" "$(date '+%F %T')" > "$LUI/owner"
      HELD+=("$LUI"); break
    fi
    if [ -d "$LUI" ]; then
      age=$(( $(date +%s) - $(stat -f %m "$LUI" 2>/dev/null || date +%s) )); op=$(grep -ao 'pid [0-9]*' "$LUI/owner" 2>/dev/null | head -1 | awk '{print $2}')
      if [ "$age" -gt 14400 ] && [ -n "$op" ] && ! kill -0 "$op" 2>/dev/null; then prog "stale UI lock (age ${age}s, owner pid $op dead): removed"; rm -rf "$LUI"; continue; fi
    fi
    sleep 30
  done
  echo "UILOCK $b-$e $(date +%T) load $(load1)" >> "$st"
  gate "$udid"
  ( cd "$C" && ZS_COST_PLAN="$P" TEST_RUNNER_ZS_COST_PLAN="$P" TEST_RUNNER_ZS_COST_COORD="${COORD:-springboard}" scripts/test-demo-ui.sh "id=$udid" ${FORCEDFLAG:-} -derivedDataPath "$DDC" \
      "${X[@]}" -only-testing:ZTronScrollViewDemoUITests/ShortCostUITests/testCost > "$log" 2>&1 ) &
  tp=$!; tl=$((SECONDS + ${BATCHMAX:-3000}))
  until ! kill -0 "$tp" 2>/dev/null || [ $SECONDS -ge $tl ]; do sleep 10; done
  if kill -0 "$tp" 2>/dev/null; then killtree "$tp"; echo "BATCH $b-$e TIMEOUT $(date +%T)" >> "$st"; fi
  wait "$tp"; rc=$?
  full=$(grep -o 'full log: .*' "$log" | tail -1 | sed 's/full log: //'); [ -n "$full" ] && [ -f "$full" ] && mv "$full" "$out/$lane-b$b.full.log"
  for b2 in $BIDS; do D="$(xcrun simctl get_app_container "$udid" $b2 data 2>/dev/null)"
    [ -n "$D" ] && [ -f "$D/tmp/busy.log" ] && cat "$D/tmp/busy.log" >> "$out/$lane-b$b.busy.log"; done
  echo "BATCH $b-$e RC $rc $(date +%T) load $(load1) runs $(grep -ac '^COSTRUN' "$out/$lane-b$b.full.log" 2>/dev/null)" >> "$st"
  xcrun simctl shutdown "$udid" >/dev/null 2>&1
  droplocks
  prog "cost lane $lane batch $b-$e rc $rc ($(grep -ac '^COSTRUN' "$out/$lane-b$b.full.log" 2>/dev/null) runs)"
  [ -f "$G/stop.cost" ] && { echo "STOPPED after batch $b" >> "$st"; break; }
  pause 90
done
echo "DONE $(date +%T)" >> "$st"
