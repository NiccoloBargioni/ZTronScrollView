#!/bin/bash
# usage: lane-v7.sh <label> <base-udid> <dd-name> <preferred|forced|uikit|forced+uikit> [<UITests class or class/test>]...
# env: PAN=<mode> (-> TEST_RUNNER_ZS_PAN_MODE + TEST_RUNNER_ZS_DEMO_PANMODE), WT=<tree>, ITERS=n, KEEP=1, EXTRA="..."
# Private device per lane (clone with retries, a fresh `simctl create` as the last resort), pre-booted, deleted on exit. Watchdog (kills the xcodebuild
# PROCESS itself, never its run-filtered wrapper): no `Test Case` line in the raw log for 15 min, or a quiet log for 20 min mid-run -> kill, one repeat.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-sweet-payne-efd027/60b1bb3c-eb05-4b5d-a77f-8d8f0d0c9534/scratchpad
WT=${WT:-$SP/wt-fin}
label="$1"; base="$2"; ddn="$3"; dd="$SP/dd/$3"; mode="$4"; shift 4
flags=""; case "$mode" in forced) flags="--forced";; uikit) flags="--uikit";; forced+uikit) flags="--forced --uikit";; esac
only=(); for t in "$@"; do only+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
it="${ITERS:-1}"; iterflag=(); [ "$it" != 1 ] && iterflag=(-test-iterations "$it")
name="$label-$mode${PAN:+-$PAN}"
c=""
cleanup() {
  if [ -n "$c" ] && [ -z "$KEEP" ]; then xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c" 2>/dev/null; fi
}
trap cleanup EXIT
echo "START $name $(date +%T) load=$(uptime | sed 's/.*load averages: //') head=$(git -C $WT rev-parse --short HEAD)" >> $SP/results.txt
for attempt in 1 2 3; do
  c=$(xcrun simctl clone "$base" "s9-$name" 2>>$SP/out/$name.clone.err) && [ -n "$c" ] && break
  c=""; echo "clone attempt $attempt failed" >> $SP/out/$name.clone.err; sleep 40
done
if [ -z "$c" ]; then
  read -r tid rid < <(python3 $SP/devinfo.py "$base")
  c=$(xcrun simctl create "s9-$name" "$tid" "$rid" 2>>$SP/out/$name.clone.err) || { c=""; echo "DONE $name clone and create failed: $(tail -2 $SP/out/$name.clone.err)" | tee -a $SP/results.txt; exit 1; }
  echo "FRESH device $c for $name" >> $SP/results.txt
fi
xcrun simctl boot "$c" 2>>$SP/out/$name.clone.err; timeout 420 xcrun simctl bootstatus "$c" -b >>$SP/out/$name.clone.err 2>&1 || echo "bootstatus rc=$?" >> $SP/out/$name.clone.err
cd "$WT" || exit 1
hungs=0
xcpid() { pgrep -f "Xcode.app/Contents/Developer/usr/bin/xcodebuild test .*-derivedDataPath $dd " | head -1; }
run_watched() {
  ( TEST_RUNNER_ZS_PAN_MODE=${PAN:-} ZS_PAN_MODE=${PAN:-} TEST_RUNNER_ZS_DEMO_PANMODE=${PAN:-} ZS_DEMO_PANMODE=${PAN:-} \
    scripts/test-demo-ui.sh "platform=iOS Simulator,id=$c" $flags -derivedDataPath "$dd" -collect-test-diagnostics never \
    "${only[@]}" "${iterflag[@]}" $EXTRA > "$SP/out/$name.out" 2>&1 ) &
  local wrapper=$! pid log age started
  while kill -0 $wrapper 2>/dev/null; do
    sleep 30
    pid=$(xcpid); [ -z "$pid" ] && continue
    log=$(lsof -p "$pid" -a -d 1 -Fn 2>/dev/null | sed -n 's/^n//p' | head -1)
    [ -f "$log" ] || continue
    age=$(( $(date +%s) - $(stat -f %m "$log") ))
    started=$(grep -c '^Test Case' "$log")
    if { [ "$started" -eq 0 ] && [ "$age" -gt 900 ]; } || [ "$age" -gt 1200 ]; then
      echo "WATCHDOG $name: raw log quiet ${age}s with $started test lines, killing xcodebuild $pid" >> $SP/results.txt
      kill "$pid"; sleep 15; kill -9 "$pid" 2>/dev/null; hungs=$((hungs+1)); sleep 5
    fi
  done
  wait $wrapper
}
run_watched
if [ "$hungs" -gt 0 ] || grep -q 'Unable to find a device matching' "$SP/out/$name.out"; then
  echo "retry $name after hang/device loss" >> $SP/out/$name.clone.err; sleep 20; hungs=0; run_watched
fi
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
{
echo "DONE $name $(date +%T) load=$(uptime | sed 's/.*load averages: //') log=$full"
grep -E "Executed [0-9]+ tests?, with" "$full" | tail -1
echo "failed: $(grep -E "^Test Case .* failed" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.([A-Za-z0-9_]+) ([A-Za-z0-9_]+)\]. failed.*/\1.\2/" | sort -u | tr '\n' ' ')"
echo "builderrors: $(grep -cE '^/.*: error: ' "$full") restarts: $(grep -c 'Restarting after' "$full") passed: $(grep -cE '^Test Case .* passed' "$full") failedlines: $(grep -cE '^Test Case .* failed' "$full") skipped: $(grep -cE '^Test Case .* skipped' "$full")"
} | tee -a $SP/results.txt
