#!/bin/bash
# lane.sh <label> <runtime> <devtype> <outdir> <reps>
# One batch = one private device boot: reps 0..<reps>-1 of every config and speed (rep 0 is the discarded warm-up after the boot).
# Environment (set by run.sh): COST_CFG (config file: `label|args` lines), COST_WT (the D worktree: the UI tests build and run
# from it), COST_DD (its DerivedData), COST_APPS (dir with D.app and T.app), COST_LOG, DEVPREFIX, SETTLE (s, default 240),
# SETTLEMAX (s, default 300: the longest wait after the settle for a Mac that reads calm again), SPEEDS (default "n f"),
# FORCEDFLAG (--forced for the iOS 15-16 path), BIDS, BATCHMAX (s, default 6000), COORD.
# Stage 0 (run.sh -S): COST_CELLS replaces COST_CFG and SPEEDS: a file of `label|program|args` cells, each run once per rep
# (a program is the gesture script of one launch: n, f, n3, n2, fl, t; ShortCostUITests). COST_LOADMAX (default 30): the
# 1-min load the batch waits for and above which a run is retaken (a smoke run of the kit on a busy Mac sets it high).
# Order: wait for a Mac that stays calm (lib.sh steady: 1-min load < 30 and 40 % of the CPUs idle on every reading through
# CALM_HOLD = 300 s) and for a CoreSimulator service that answers (simgate, before create, boot and test) ->
# create + boot a private device (light, accessibility off, read back) -> install the apps
# (APPSIDES: D and T, or D alone with run.sh -N) ->
# settle -> wait until the Mac reads calm again (settled: the boot's own load has to pass; SETTLEMAX s at most, SETTLED in
# the status file) -> take the machine-wide UI lane lock (waits, never breaks a live owner) -> read it once more; a Mac
# that is not calm by then, or loaded again once the lock is held, gets no test run: the device is deleted, the lock given
# back, and the lane waits again with twice the hold (FALSESTART in the status file) -> ShortCostUITests/testCost via
# scripts/test-demo-ui.sh -> copy the apps' tmp/busy.log (and tmp/samples) -> shut down, delete the device, release the lock. Per rep the speeds
# and configs are rotated, odd reps forward and even reps reversed (ABAB / BAAB pairs), so that each pair's order alternates.
# A test run that ends before the end of its plan (a launch that timed out, a Mac that was not calm) is resumed with the
# runs it did not reach (RESUME in the status file; RESUMEMAX times at most, default 12, and not after three resumed runs
# in a row that added no run: GIVEUP, exit 75 where the last test run itself exited 0); the resumed run gets the frames
# already calibrated. BATCHMAX bounds the whole batch, resumes included.
KIT="$(cd "$(dirname "$0")" && pwd)"
source "$KIT/lib.sh"
lane="$1"; rt="$2"; dt="$3"; out="$4"; reps="$5"
SETTLE="${SETTLE:-240}"; BIDS="${BIDS:-dev.ztron.cost.D dev.ztron.cost.T}"
mkdir -p "$out"; st="$out/$lane.status"; : > "$st"
udid=""; keepdev=""; hostpid=""
# The device is deleted at the end, unless the meter's log could not be read out of it (KEPT: shut down, not deleted).
cleanup() {
  droplocks
  [ -z "$hostpid" ] || kill "$hostpid" 2>/dev/null
  if [ -n "$keepdev" ] && [ -n "$udid" ]; then
    xcrun simctl shutdown "$udid" >/dev/null 2>&1
    echo "KEPT $udid $(date +%T): $keepdev (read <device>/data/Containers/Data/Application/*/tmp, then: xcrun simctl delete $udid)" >> "$st"
  else rmdev "$udid"; fi
  echo "EXIT $(date +%T)" >> "$st"
}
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
# waitcalm <hold> [until]: wait for a Mac that stays calm through <hold> seconds (lib.sh steady); with <until> (a value of
# SECONDS) give up there (status 1). One line in the progress log when the wait begins and one about every 30 min, with the
# readings, so that a long wait can be told from a hang and shows how far from calm the Mac is.
waitcalm() { local n=0
  until steady "$LOADMAX" "$1"; do
    [ -z "${2:-}" ] || [ $SECONDS -lt "$2" ] || return 1
    [ $((n % 40)) != 0 ] || prog "lane $lane: waiting for a calm Mac (1-min load below $LOADMAX and, for a timing limit, ${CALM_IDLE:-40} % of the CPUs idle, on every reading through $1 s; now load $(load1), idle $(cpuidle) %)"
    n=$((n + 1)); sleep 40
  done; }
# A batch takes hours, and the calm reading that opens it is ten minutes old once the device has booted and settled. So the
# Mac is read again before the machine-wide UI lane lock is taken, and once more when it is held (the wait for it can be
# long). Not calm at either: no test run, the lock given back, the device deleted (a lane that waits holds
# nothing), and the wait starts again with twice the hold, up to 30 min. On 2026-12-23 a lull of less than six minutes
# opened a batch on a saturated Mac: the test then held the lock for 22 min of launches and waits, for one warm-up run.
# settled: the reading after the settle waits, SETTLEMAX seconds at most (300), because the boot loads the Mac by itself.
# Measured on 2026-12-27 on a calm Mac with no other simulator booted (one fresh iOS 27.0 device, these very steps): 0 % of
# the CPUs idle from 5 s after the create for 1 min 45 s, the 1-min load at 202 after 80 s, the idle share back after
# 2 min 50 s, and the load below 30 only 3 min 12 s after the boot had ended: 54 s inside the settle of 240 s. On
# 2026-12-24, with three simulators of other sessions booted, the same boot took the load to 554; at the one reading the
# lane then took, 4 min 17 s after the boot, 52 % of the CPUs were idle and the load average still read 112 (it falls by
# a factor e a minute: 80 s short of 30). That start was refused, and the device deleted, on a Mac that was calm. A boot's
# own load is gone within the wait; a Mac that other sessions load is still refused at its end. `w` = the seconds from the
# end of the settle to the first reading of the calm that passed.
settled() { local t0=$SECONDS w
  while :; do w=$((SECONDS - t0)); calm "$LOADMAX" && break
    [ $SECONDS -lt $((t0 + ${SETTLEMAX:-300})) ] || return 1; sleep 10; done
  echo "SETTLED $(date +%T) after $w s load $(load1) idle $(cpuidle)" >> "$st"; }
HOLD0="${CALM_HOLD:-300}"; hold=$HOLD0; starts=0
while :; do
  waitcalm "$hold"
  gate "" "$out"; simgate
  udid=$(xcrun simctl create "$DEVPREFIX$lane" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt") || { echo "lane.sh: simctl create failed for $rt / $dt" >&2; exit 3; }
  echo "CREATED $udid $(date +%T) load $(load1) idle $(cpuidle)" >> "$st"
  gate "$udid" "$out"; simgate
  xcrun simctl boot "$udid" >/dev/null 2>&1; xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
  xcrun simctl ui "$udid" appearance light >/dev/null 2>&1
  xcrun simctl spawn "$udid" defaults write com.apple.Accessibility ApplicationAccessibilityEnabled -bool false >/dev/null 2>&1
  ax=$(xcrun simctl spawn "$udid" defaults read com.apple.Accessibility ApplicationAccessibilityEnabled 2>&1)
  echo "DEVICE $udid appearance $(xcrun simctl ui "$udid" appearance) ax $ax boot $(date +%T)" >> "$st"
  for b2 in $BIDS; do xcrun simctl uninstall "$udid" "$b2" >/dev/null 2>&1; done
  for a in ${APPSIDES:-D T}; do xcrun simctl install "$udid" "$COST_APPS/$a.app" || { echo "lane.sh: install of $a.app failed" >&2; exit 4; }; done
  pause "$SETTLE"
  why="not calm again ${SETTLEMAX:-300} s after the settle"
  if settled; then
    takelock "$UILOCK" "ztron-cost107 lane $lane"
    calm "$LOADMAX" && break
    droplocks; why="loaded again once the UI lane lock was held"
  fi
  starts=$((starts + 1)); hold=$((hold * 2)); [ $hold -le 1800 ] || hold=1800
  echo "FALSESTART $starts $(date +%T) load $(load1) idle $(cpuidle): $why, device $udid deleted, next hold $hold s" >> "$st"
  prog "lane $lane: the Mac did not stay calm through the boot ($why; load $(load1), idle $(cpuidle) %): no test run, device deleted, waiting again with a hold of $hold s ($starts)"
  rmdev "$udid"; udid=""
done
echo "UILOCK $(date +%T) load $(load1) idle $(cpuidle)" >> "$st"
gate "$udid" "$out"; simgate
log="$out/$lane-b0.log"; : > "$out/$lane-b0.full.log"
# The host's idle CPU share every 2 s beside the whole batch (hostidle.py; it ends by itself once this shell is gone). The
# load average is the gate's and the meter's reading, and it wraps on a saturated Mac; this one cannot.
: > "$out/$lane-b0.host.log"
python3 "$KIT/hostidle.py" $$ 2 >> "$out/$lane-b0.host.log" 2>/dev/null &
hostpid=$!
# container <bundle id>: the app's data container. Read from the device's own directory, by the bundle id in each
# container's metadata; simctl is asked only where that finds nothing. On 2026-12-23 `simctl get_app_container` of a
# saturated CoreSimulator service came back empty, the copy below copied nothing and the device was then deleted with 11
# runs in it.
container() { local d="" m
  for m in "$HOME/Library/Developer/CoreSimulator/Devices/$udid/data/Containers/Data/Application/"*/.com.apple.mobile_container_manager.metadata.plist; do
    [ -f "$m" ] || continue
    if [ "$(/usr/libexec/PlistBuddy -c 'Print :MCMMetadataIdentifier' "$m" 2>/dev/null)" = "$1" ]; then d=$(dirname "$m"); break; fi
  done
  [ -n "$d" ] || d=$(xcrun simctl get_app_container "$udid" "$1" data 2>/dev/null)
  echo "$d"; }
# collect: the meter's log and the stack samples of the cells run with -ZTronCostSample (CostSampler.swift: one file per
# run, read by attribute.py), out of every app's container; after every test run, so that a later failure loses nothing.
collect() { local b2 D tmp="$out/$lane-b0.busy.log.new"
  : > "$tmp"
  for b2 in $BIDS; do D=$(container "$b2")
    [ -n "$D" ] && [ -f "$D/tmp/busy.log" ] && cat "$D/tmp/busy.log" >> "$tmp"
    if [ -n "$D" ] && ls "$D/tmp/samples/"*.zsmp >/dev/null 2>&1; then
      mkdir -p "$out/$lane-b0.samples" && cp "$D/tmp/samples/"*.zsmp "$out/$lane-b0.samples/" \
        && gzip -f "$out/$lane-b0.samples/"*.zsmp
    fi; done
  mv "$tmp" "$out/$lane-b0.busy.log"; }
P0="$P"; try=0; resumes=0; dry=0; total=$(printf '%s' "$P" | tr ';' '\n' | grep -c '|'); lastleft=$total; deadline=$((SECONDS + ${BATCHMAX:-6000}))
# The frames the test calibrated so far (`COSTCAL <args> frame (x, y, w, h)`) as `args|x,y,w,h;...`: a resumed test run does
# not launch each configuration again to read them.
frames() { grep -a '^COSTCAL .* frame (' "$1" 2>/dev/null \
  | sed -E 's/^COSTCAL (.*) frame \(([0-9.]+), ([0-9.]+), ([0-9.]+), ([0-9.]+)\).*$/\1|\2,\3,\4,\5/' | awk '!seen[$0]++' | tr '\n' ';'; }
while :; do
  FR=$(frames "$out/$lane-b0.full.log")
  ( cd "$COST_WT" && ZS_COST_PLAN="$P" TEST_RUNNER_ZS_COST_PLAN="$P" TEST_RUNNER_ZS_COST_COORD="${COORD:-springboard}" \
      TEST_RUNNER_ZS_COST_LOADMAX="$LOADMAX" TEST_RUNNER_ZS_COST_FRAMES="$FR" \
      scripts/test-demo-ui.sh "id=$udid" ${FORCEDFLAG:-} -derivedDataPath "$COST_DD" \
      -only-testing:ZTronScrollViewDemoUITests/ShortCostUITests/testCost > "$log" 2>&1 ) &
  tp=$!
  until ! kill -0 "$tp" 2>/dev/null || [ $SECONDS -ge $deadline ]; do sleep 10; done
  if kill -0 "$tp" 2>/dev/null; then killtree "$tp"; echo "TIMEOUT $(date +%T)" >> "$st"; fi
  wait "$tp"; rc=$?
  full=$(grep -o 'full log: .*' "$log" | tail -1 | sed 's/full log: //')
  aborted=0
  [ -n "$full" ] && [ -f "$full" ] && { grep -aq '^COSTABORT' "$full" && aborted=1; cat "$full" >> "$out/$lane-b0.full.log"; rm -f "$full"; }
  collect
  # xcodebuild did not find the booted device (a saturated CoreSimulator service lists no simulator): nothing ran. Twice more.
  if [ "$rc" = 70 ] && grep -aq 'Unable to find a device matching' "$log" && [ $try -lt 2 ]; then
    try=$((try + 1)); echo "NODEVICE retry $try $(date +%T) load $(load1)" >> "$st"; pause 120; simgate; continue
  fi
  # The test run ended before the end of its plan: one launch that times out ends the whole XCUI test, whatever the test
  # does about it (2026-12-23, a saturated host: 15 min in "Launch", then rc 65; later the same day one launch in five to
  # twenty; declared an expected failure, the test still ends there, as passed, rc 0), or the test gave the batch up
  # because the Mac was not calm (COSTABORT). Run what is left of the plan, whatever the exit code: RESUMEMAX times at most
  # (12), and no more once three resumed runs in a row added no run. A run counts as done once the runner printed its
  # `COSTRUN <label> try` line; the meter's log and the samples are per device, so they keep what the earlier runs wrote,
  # and a run taken again replaces its first try (same label). After a COSTABORT the lane first waits for a Mac that
  # stays calm (steady), without the UI lane lock.
  if [ $SECONDS -lt $deadline ]; then
    rest=""; IFS=';' read -ra items <<< "$P"
    for it in "${items[@]}"; do [ -n "$it" ] || continue
      grep -aqF -- "COSTRUN ${it%%|*} try " "$out/$lane-b0.full.log" || rest="$rest$it;"; done
    if [ -n "$rest" ]; then
      left=$(printf '%s' "$rest" | tr ';' '\n' | grep -c '|')
      if [ "$left" -lt "$lastleft" ]; then dry=0; else dry=$((dry + 1)); fi
      lastleft=$left
      if [ $resumes -lt "${RESUMEMAX:-12}" ] && [ $dry -lt 3 ]; then
        resumes=$((resumes + 1))
        echo "RESUME $resumes $(date +%T) load $(load1) rc $rc left $left of $total" >> "$st"
        prog "lane $lane: the test run ended rc $rc with $left of $total runs left, resuming ($resumes)"
        P="$rest"; pause 30
        if [ $aborted = 1 ]; then
          # This wait can last as long as the batch. The machine-wide UI lane lock is given back for it, so that a lane
          # that only waits does not hold up the other sessions' UI lanes, and taken again before the next test run.
          # It ends at the batch's deadline, where the lock is not taken again (nothing after this loop needs it). The lock
          # is kept only on a Mac that is still calm once it is held: the wait for it can be long too.
          prog "lane $lane: the test gave up on a loaded Mac; UI lane lock released, waiting for a calm one"
          droplocks; relock=0
          while waitcalm "$HOLD0" "$deadline"; do
            takelock "$UILOCK" "ztron-cost107 lane $lane"
            if calm "$LOADMAX"; then relock=1; break; fi
            droplocks
          done
          [ $relock = 0 ] || echo "UILOCK again $(date +%T) load $(load1) idle $(cpuidle)" >> "$st"
        fi
        [ $SECONDS -lt $deadline ] || { echo "DEADLINE $(date +%T) left $left of $total" >> "$st"; break; }
        simgate; continue
      fi
      echo "GIVEUP $(date +%T) rc $rc left $left of $total after $resumes resumes ($dry in a row without a new run)" >> "$st"
      [ "$rc" != 0 ] || rc=75
    fi
  fi
  break
done
collect
runs=$(grep -ac '^COSTRUN .* try ' "$out/$lane-b0.full.log" 2>/dev/null); rows=$(grep -ac '^BUSY' "$out/$lane-b0.busy.log" 2>/dev/null)
[ "${runs:-0}" -gt 0 ] && [ "${rows:-0}" = 0 ] && keepdev="$runs runs and no meter row copied"
# A test that ran its whole plan and still failed did not fail in a run: XCTest counts the crash reports of any process
# named xctest as failures of the running test ("Critical process xctest crashed", 2026-12-23: seven of them, from other
# sessions' test runs on other simulators). The batch is complete: exit 0, the test's own code kept in the status file.
left=0; IFS=';' read -ra items <<< "$P0"
for it in "${items[@]}"; do [ -n "$it" ] || continue
  grep -aqF -- "COSTRUN ${it%%|*} try " "$out/$lane-b0.full.log" || left=$((left + 1)); done
if [ "$rc" != 0 ] && [ $left = 0 ]; then echo "TESTRC $rc with every run of the plan done: taken as complete" >> "$st"; rc=0; fi
if [ -s "$out/$lane-b0.host.log" ]; then
  echo "HOSTIDLE $(awk '{print $2}' "$out/$lane-b0.host.log" | sort -n | awk '{v[NR] = $1; if ($1 < 10) b++} END {if (NR) printf "samples %d below10 %d min %d median %d", NR, b, v[1], v[int((NR + 1) / 2)]}')" >> "$st"
fi
echo "RC $rc $(date +%T) load $(load1) runs ${runs:-0} rows ${rows:-0} left $left of $total" >> "$st"
prog "lane $lane rc $rc ($(grep -ac '^COSTRUN' "$out/$lane-b0.full.log" 2>/dev/null) runs)"
[ "$rc" = 0 ] || exit "$rc"
