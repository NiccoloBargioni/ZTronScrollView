#!/bin/bash
# lane.sh <label> <runtime> <devtype> <outdir> <reps>
# One batch = one private device boot: reps 0..<reps>-1 of every config and speed (rep 0 is the discarded warm-up after the boot).
# Environment (set by run.sh): COST_CFG (config file: `label|args` lines), COST_WT (the D worktree: the UI tests build and run
# from it), COST_DD (its DerivedData), COST_APPS (dir with D.app and T.app), COST_LOG, DEVPREFIX, SETTLE (s, default 240),
# SPEEDS (default "n f"), FORCEDFLAG (--forced for the iOS 15-16 path), BIDS, BATCHMAX (s, default 6000), COORD.
# Stage 0 (run.sh -S): COST_CELLS replaces COST_CFG and SPEEDS: a file of `label|program|args` cells, each run once per rep
# (a program is the gesture script of one launch: n, f, n3, n2, fl, t; ShortCostUITests). COST_LOADMAX (default 30): the
# 1-min load the batch waits for and above which a run is retaken (a smoke run of the kit on a busy Mac sets it high).
# Order: wait for 1-min load < 30 on three readings 10 s apart (lib.sh calm) and for a CoreSimulator service that answers (simgate, before create, boot and test) ->
# create + boot a private device (light, accessibility off, read back) -> install the apps
# (APPSIDES: D and T, or D alone with run.sh -N) ->
# settle -> take the machine-wide UI lane lock (waits, never breaks a live owner) -> ShortCostUITests/testCost via
# scripts/test-demo-ui.sh -> copy the apps' tmp/busy.log (and tmp/samples) -> shut down, delete the device, release the lock. Per rep the speeds
# and configs are rotated, odd reps forward and even reps reversed (ABAB / BAAB pairs), so that each pair's order alternates.
# A test run that dies before the end of its plan is resumed with the runs it did not reach (RESUME in the status file);
# BATCHMAX bounds the whole batch, resumes included.
KIT="$(cd "$(dirname "$0")" && pwd)"
source "$KIT/lib.sh"
lane="$1"; rt="$2"; dt="$3"; out="$4"; reps="$5"
SETTLE="${SETTLE:-240}"; BIDS="${BIDS:-dev.ztron.cost.D dev.ztron.cost.T}"
mkdir -p "$out"; st="$out/$lane.status"; : > "$st"
udid=""
cleanup() { droplocks; rmdev "$udid"; echo "EXIT $(date +%T)" >> "$st"; }
trap cleanup EXIT
trap 'exit 130' INT TERM
LOADMAX="${COST_LOADMAX:-30}"
if [ -n "${COST_CELLS:-}" ]; then
  CF=(); while IFS= read -r line; do CF+=("$line"); done < <(grep -v '^#' "$COST_CELLS" | grep '|.*|')
  n=${#CF[@]}
  [ "$n" -gt 0 ] || { echo "lane.sh: no cells in $COST_CELLS" >&2; exit 2; }
  plan() { local r i c lab rest p=""
    for r in $(seq 0 $(( $1 - 1 ))); do
      for i in $( [ $((r % 2)) = 1 ] && seq 0 $((n - 1)) || seq $((n - 1)) -1 0 ); do c=${CF[$(( (i + r) % n ))]}
        lab=${c%%|*}; rest=${c#*|}
        p="$p$lab-${rest%%|*}-$r|${rest%%|*}|${rest#*|};"; done; done
    echo "$p"; }
else
  CF=(); while IFS= read -r line; do CF+=("$line"); done < <(grep -v '^#' "$COST_CFG" | grep '|')
  n=${#CF[@]}; SPS=(${SPEEDS:-n f}); m=${#SPS[@]}
  [ "$n" -gt 0 ] || { echo "lane.sh: no configs in $COST_CFG" >&2; exit 2; }
  plan() { local r j i sp c p=""
    for r in $(seq 0 $(( $1 - 1 ))); do
      for j in $(seq 0 $((m - 1))); do sp=${SPS[$(( (j + r) % m ))]}
        for i in $( [ $((r % 2)) = 1 ] && seq 0 $((n - 1)) || seq $((n - 1)) -1 0 ); do c=${CF[$(( (i + r) % n ))]}
          p="$p${c%%|*}-$sp-$r|$sp|${c#*|};"; done; done; done
    echo "$p"; }
fi
P=$(plan "$reps")
calm "$LOADMAX" || prog "lane $lane: waiting for a calm Mac (1-min load below $LOADMAX on three readings 10 s apart; now $(load1))"
until calm "$LOADMAX"; do sleep 40; done
gate "" "$out"; simgate
udid=$(xcrun simctl create "$DEVPREFIX$lane" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt") || { echo "lane.sh: simctl create failed for $rt / $dt" >&2; exit 3; }
echo "CREATED $udid $(date +%T) load $(load1)" >> "$st"
gate "$udid" "$out"; simgate
xcrun simctl boot "$udid" >/dev/null 2>&1; xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
xcrun simctl ui "$udid" appearance light >/dev/null 2>&1
xcrun simctl spawn "$udid" defaults write com.apple.Accessibility ApplicationAccessibilityEnabled -bool false >/dev/null 2>&1
ax=$(xcrun simctl spawn "$udid" defaults read com.apple.Accessibility ApplicationAccessibilityEnabled 2>&1)
echo "DEVICE $udid appearance $(xcrun simctl ui "$udid" appearance) ax $ax boot $(date +%T)" >> "$st"
for b2 in $BIDS; do xcrun simctl uninstall "$udid" "$b2" >/dev/null 2>&1; done
for a in ${APPSIDES:-D T}; do xcrun simctl install "$udid" "$COST_APPS/$a.app" || { echo "lane.sh: install of $a.app failed" >&2; exit 4; }; done
pause "$SETTLE"
takelock "$UILOCK" "ztron-cost107 lane $lane"
echo "UILOCK $(date +%T) load $(load1)" >> "$st"
gate "$udid" "$out"; simgate
log="$out/$lane-b0.log"; : > "$out/$lane-b0.full.log"
try=0; resumes=0; total=$(printf '%s' "$P" | tr ';' '\n' | grep -c '|'); deadline=$((SECONDS + ${BATCHMAX:-6000}))
while :; do
  ( cd "$COST_WT" && ZS_COST_PLAN="$P" TEST_RUNNER_ZS_COST_PLAN="$P" TEST_RUNNER_ZS_COST_COORD="${COORD:-springboard}" \
      TEST_RUNNER_ZS_COST_LOADMAX="$LOADMAX" \
      scripts/test-demo-ui.sh "id=$udid" ${FORCEDFLAG:-} -derivedDataPath "$COST_DD" \
      -only-testing:ZTronScrollViewDemoUITests/ShortCostUITests/testCost > "$log" 2>&1 ) &
  tp=$!
  until ! kill -0 "$tp" 2>/dev/null || [ $SECONDS -ge $deadline ]; do sleep 10; done
  if kill -0 "$tp" 2>/dev/null; then killtree "$tp"; echo "TIMEOUT $(date +%T)" >> "$st"; fi
  wait "$tp"; rc=$?
  full=$(grep -o 'full log: .*' "$log" | tail -1 | sed 's/full log: //')
  [ -n "$full" ] && [ -f "$full" ] && { cat "$full" >> "$out/$lane-b0.full.log"; rm -f "$full"; }
  # xcodebuild did not find the booted device (a saturated CoreSimulator service lists no simulator): nothing ran. Twice more.
  if [ "$rc" = 70 ] && grep -aq 'Unable to find a device matching' "$log" && [ $try -lt 2 ]; then
    try=$((try + 1)); echo "NODEVICE retry $try $(date +%T) load $(load1)" >> "$st"; pause 120; simgate; continue
  fi
  # The test run died before the end of its plan (one launch that times out on a saturated host fails the whole XCUI test,
  # 2026-12-23: 15 min in "Launch", then rc 65 with every run after it lost): run what is left of the plan, three times at
  # most. A run counts as done once the runner printed its COSTRUN line; the meter's log and the samples are per device, so
  # they keep what the earlier runs wrote, and a run taken again replaces its first try (same label).
  if [ "$rc" != 0 ] && [ $resumes -lt 3 ] && [ $SECONDS -lt $deadline ]; then
    rest=""; IFS=';' read -ra items <<< "$P"
    for it in "${items[@]}"; do [ -n "$it" ] || continue
      grep -aqF -- "COSTRUN ${it%%|*} " "$out/$lane-b0.full.log" || rest="$rest$it;"; done
    if [ -n "$rest" ]; then
      resumes=$((resumes + 1)); left=$(printf '%s' "$rest" | tr ';' '\n' | grep -c '|')
      echo "RESUME $resumes $(date +%T) load $(load1) rc $rc left $left of $total" >> "$st"
      prog "lane $lane: the test run ended rc $rc with $left of $total runs left, resuming ($resumes)"
      P="$rest"; pause 60; simgate; continue
    fi
  fi
  break
done
: > "$out/$lane-b0.busy.log"
for b2 in $BIDS; do D="$(xcrun simctl get_app_container "$udid" "$b2" data 2>/dev/null)"
  [ -n "$D" ] && [ -f "$D/tmp/busy.log" ] && cat "$D/tmp/busy.log" >> "$out/$lane-b0.busy.log"
  # the stack samples of the cells run with -ZTronCostSample (CostSampler.swift): one file per run, read by attribute.py
  if [ -n "$D" ] && ls "$D/tmp/samples/"*.zsmp >/dev/null 2>&1; then
    mkdir -p "$out/$lane-b0.samples" && cp "$D/tmp/samples/"*.zsmp "$out/$lane-b0.samples/" && gzip -f "$out/$lane-b0.samples/"*.zsmp
  fi; done
echo "RC $rc $(date +%T) load $(load1) runs $(grep -ac '^COSTRUN' "$out/$lane-b0.full.log" 2>/dev/null)" >> "$st"
prog "lane $lane rc $rc ($(grep -ac '^COSTRUN' "$out/$lane-b0.full.log" 2>/dev/null) runs)"
[ "$rc" = 0 ] || exit "$rc"
