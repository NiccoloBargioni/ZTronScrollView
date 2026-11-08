#!/bin/bash
# SHEET-s5 lane 2 (lane.sh, but the lock is held across configs): lane2.sh <label> <base-udid> <config>...
#   config = "VARIANT|SPARGS|PAN|TESTS"  (TESTS = comma list of SheetParityUITests methods, empty = the whole class,
#            entries containing a "/" or starting with an upper-case letter are used as given)
# env: ANCHOR=0, KEEP=1, XARGS (extra xcodebuild args)
# Builds from $SP/lanewt, an rsync copy of the worktree made by sync.sh (so editing the worktree never races a build).
# One private clone per lane, deleted on exit. The machine-wide UI lane lock is taken at the first config and kept across
# configs; after a config that ends 30 min or more after it was taken it is released for 90 s (stale after 4 h).
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
WT=$SP/lanewt
LOCK=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
DD=$SP/dd/ui
mkdir -p "$SP/out" "$SP/results"
label="$1"; base="$2"; shift 2
c=""; held=""; since=0
acquire() {
  [ -n "$held" ] && return
  until mkdir "$LOCK" 2>/dev/null; do
    if [ -f "$LOCK/owner" ] && [ $(( $(date +%s) - $(stat -f %m "$LOCK/owner") )) -gt 14400 ]; then
      echo "STALE lock removed $(date +%T): $(tr '\n' ' ' < "$LOCK/owner")" >> "$SP/results.txt"; rm -rf "$LOCK"; continue
    fi
    sleep 2
  done
  held=1; since=$(date +%s)
  printf 'session SHEET-s5 (S1 spike, local side session of local_c43e4fd2)\nlane %s\nstart %s\npid %s\ndd %s\n' \
    "$1" "$(date '+%F %T')" "$$" "$DD" > "$LOCK/owner"
}
release() { [ -n "$held" ] && rm -rf "$LOCK"; held=""; }
cleanup() {
  release
  if [ -n "$c" ] && [ -z "$KEEP" ]; then xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c" 2>/dev/null; fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM

for attempt in 1 2 3; do
  c=$(xcrun simctl clone "$base" "s5-$label" 2>>"$SP/out/$label.clone.err")
  if [ -n "$c" ] && xcrun simctl list devices | grep -q "$c"; then break; fi
  c=""; echo "clone attempt $attempt failed" >> "$SP/out/$label.clone.err"; sleep 30
done
if [ -z "$c" ]; then
  read -r tid rid < <(xcrun simctl list devices -j | python3 -c "
import json,sys
d=json.load(sys.stdin)['devices']
for rt,devs in d.items():
    for x in devs:
        if x['udid']=='$base': print(x['deviceTypeIdentifier'], rt)")
  c=$(xcrun simctl create "s5-$label" "$tid" "$rid" 2>>"$SP/out/$label.clone.err")
  [ -z "$c" ] && { echo "DONE $label: no device" | tee -a "$SP/results.txt"; exit 1; }
  echo "FRESH device $c for $label" >> "$SP/results.txt"
fi
xcrun simctl boot "$c" 2>>"$SP/out/$label.clone.err"
xcrun simctl bootstatus "$c" -b >>"$SP/out/$label.clone.err" 2>&1

n=0
for cfg in "$@"; do
  n=$((n+1))
  IFS='|' read -r variant spargs pan tests <<< "$cfg"
  name="$label-$n-$variant"
  only=()
  if [ -z "$tests" ]; then only=(-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests)
  else
    IFS=',' read -ra tl <<< "$tests"
    for t in "${tl[@]}"; do
      case "$t" in */*|[A-Z]*) only+=("-only-testing:ZTronScrollViewDemoUITests/$t");;
                   *) only+=("-only-testing:ZTronScrollViewDemoUITests/SheetParityUITests/$t");; esac
    done
  fi
  acquire "$name"
  echo "START $name $(date +%T) load=$(uptime | sed 's/.*load averages: //') head=$(cat "$WT/.lanehead") cfg=[$cfg]" >> "$SP/results.txt"
  ( cd "$WT" && TEST_RUNNER_ZS_SP_VARIANT="$variant" TEST_RUNNER_ZS_SP_ARGS="$spargs" TEST_RUNNER_ZS_DEMO_PANMODE="$pan" \
      TEST_RUNNER_ZS_SP_ANCHOR="${ANCHOR:-1}" TEST_RUNNER_ZS_PAN_MODE="$pan" \
      scripts/test-demo-ui.sh "platform=iOS Simulator,id=$c" -derivedDataPath "$DD" -collect-test-diagnostics never ${XARGS} \
      "${only[@]}" > "$SP/out/$name.out" 2>&1 ) &
  wrapper=$!
  while kill -0 $wrapper 2>/dev/null; do
    sleep 30
    pid=$(pgrep -f "xcodebuild test .*id=$c" | head -1); [ -z "$pid" ] && continue
    log=$(lsof -p "$pid" -a -d 1 -Fn 2>/dev/null | sed -n 's/^n//p' | head -1)
    [ -f "$log" ] || continue
    age=$(( $(date +%s) - $(stat -f %m "$log") )); started=$(grep -c '^Test Case' "$log")
    if { [ "$started" -eq 0 ] && [ "$age" -gt 1500 ]; } || [ "$age" -gt 1200 ]; then
      echo "WATCHDOG $name: quiet ${age}s with $started test lines, killing $pid" >> "$SP/results.txt"
      kill "$pid"; sleep 15; kill -9 "$pid" 2>/dev/null
    fi
  done
  wait $wrapper
  if [ $n -ge $# ] || [ $(( $(date +%s) - since )) -ge 1800 ]; then release; [ $n -lt $# ] && sleep 90; fi
  full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
  grep -a '^SHEETP ' "$full" >> "$SP/results/sheetp.txt"
  {
    echo "DONE $name $(date +%T) load=$(uptime | sed 's/.*load averages: //') log=$full"
    grep -aE "Executed [0-9]+ tests?, with" "$full" | tail -1
    echo "failed: $(grep -aE "^Test Case .* failed" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.([A-Za-z0-9_]+) ([A-Za-z0-9_]+)\]. failed.*/\1.\2/" | sort -u | tr '\n' ' ')"
    echo "builderrors: $(grep -acE '^/.*: error: ' "$full") restarts: $(grep -ac 'Restarting after' "$full") passed: $(grep -acE '^Test Case .* passed' "$full") failedlines: $(grep -acE '^Test Case .* failed' "$full") sheetp: $(grep -ac '^SHEETP ' "$full")"
    grep -aE '^/.*: error: ' "$full" | head -5
  } | tee -a "$SP/results.txt"
  [ $n -lt $# ] && [ -n "$held" ] && sleep 5
done
