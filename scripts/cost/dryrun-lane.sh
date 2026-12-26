#!/bin/bash
# dryrun-lane.sh [dir]: lane.sh's gating, run against a scripted host. No simulator, no Xcode, no real UI lane lock: `xcrun
# simctl`, `sysctl -n vm.loadavg`, `iostat` and scripts/test-demo-ui.sh are stubs on a private PATH, the lock lives in a
# throwaway git repository, and every `sleep` of the kit runs 20 times faster (waits on SECONDS keep their length). About
# five minutes; usable on a loaded Mac (its margins are in seconds, the scripted host is not the real one).
#
# What it checks (lib.sh calm / steady, lane.sh's start loop and its wait after a COSTABORT):
#   steady   passes only if every reading through the hold is calm; a coarse limit (above 100) has no hold and no idle floor
#   A        a batch on a host that is calm, loaded during the first boot and still loaded SETTLEMAX seconds after the
#            settle (FALSESTART 1: no lock, no test run, the device deleted, the hold doubled), loaded again while the
#            lane waits for a lock another lane holds
#            (FALSESTART 2: the lock given back, the device deleted), then calm: one device, the lock, the test; the test
#            gives the batch up on a loaded host (COSTABORT): the lock is free during the wait, taken again on a calm
#            host, and the resumed test runs exactly the runs that were left
#   B        the same abort on a host that never calms: the batch ends at its deadline (DEADLINE), without the lock
#   C        a test that runs its whole plan and still fails (rc 65: XCTest counts other sessions' xctest crash reports):
#            the batch is complete (TESTRC), exit 0; a host that is calm at the end of the settle is not kept waiting
#   D        a host that the boot itself loads and that reads calm again within SETTLEMAX of the settle: the lane waits
#            for it (SETTLED, with the wait), one device, no false start, the test runs once
# Exit 0 = every check passed. With [dir] the files are kept there; without it they are kept only on a failure.
set -u
KIT="$(cd "$(dirname "$0")" && pwd)"
KEEP="${1:-}"
DRY="${1:-$(mktemp -d "${TMPDIR:-/tmp}/cost-dry.XXXXXX")}"
mkdir -p "$DRY/bin" "$DRY/wt/scripts" "$DRY/apps/D.app" "$DRY/apps/T.app" "$DRY/box/tmp"
DRY="$(cd "$DRY" && pwd)"
git init -q "$DRY/repo" || { echo "dryrun-lane.sh: git init failed" >&2; exit 2; }
export DRY REPO="$DRY/repo" DRY_PID=$$ COST_LOG="$DRY/progress.log"
export DRY_LOCK="$(git -C "$REPO" rev-parse --path-format=absolute --git-common-dir)/ztron-ui-lane.lock"

cat > "$DRY/bin/sysctl" <<'EOF'
#!/bin/bash
if [ "$*" = "-n vm.loadavg" ]; then read -r l i < "$DRY/host"; echo "{ $l $l $l }"; else exec /usr/sbin/sysctl "$@"; fi
EOF
cat > "$DRY/bin/iostat" <<'EOF'
#!/bin/bash
read -r l i < "$DRY/host"
printf '        cpu    load average\n us sy id   1m   5m   15m\n  1  1 %s  %s %s %s\n  1  1 %s  %s %s %s\n' "$i" "$l" "$l" "$l" "$i" "$l" "$l" "$l"
EOF
cat > "$DRY/bin/xcrun" <<'EOF'
#!/bin/bash
[ "${1:-}" = simctl ] || exec /usr/bin/xcrun "$@"
shift; echo "simctl $*" >> "$DRY/simctl.log"
case "${1:-}" in
  create) n=$(( $(cat "$DRY/creates" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$DRY/creates"; echo "DRY-DEVICE-$n" ;;
  boot) n=$(( $(cat "$DRY/boots" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$DRY/boots"; "$DRY/event" boot "$n" ;;
  ui) [ -n "${4:-}" ] || echo light ;;
  spawn) case "$*" in *"defaults read"*) echo 0 ;; esac ;;
  get_app_container) echo "$DRY/box" ;;
esac
exit 0
EOF
# The scripted host. `host <load> <idle %>` is what the stubs report from then on.
cat > "$DRY/event" <<'EOF'
#!/bin/bash
host() { echo "$1 $2" > "$DRY/host.new" && mv "$DRY/host.new" "$DRY/host"; }
later() { local t="$1"; shift; ( /bin/sleep "$t"; "$0" "$@" ) > /dev/null 2>&1 & }
case "${1:-}" in
  host) host "$2" "$3"; exit 0 ;;
  unlock) rm -rf "$DRY_LOCK"; exit 0 ;;
  lockstate) if [ -d "$DRY_LOCK" ]; then echo held > "$DRY/$2"; else echo free > "$DRY/$2"; fi; exit 0 ;;
  afterwait)   # once the lane says it waits without the lock: look at the lock, then let the host calm down
    for i in $(seq 1 600); do grep -q 'UI lane lock released' "$DRY/progress.log" 2>/dev/null && break; /bin/sleep 0.5; done
    /bin/sleep 3; "$0" lockstate lock-in-wait; host 5 80; exit 0 ;;
esac
case "$(cat "$DRY/scenario")-$1-$2" in
  A-boot-1) host 400 0; later 15 host 5 80 ;;
  A-boot-2) mkdir "$DRY_LOCK" && printf 'label another lane\npid %s\nstart dry\n' "$DRY_PID" > "$DRY_LOCK/owner"
            later 25 host 400 0; later 26 unlock; later 40 host 5 80 ;;
  A-boot-3) "$0" lockstate lock-at-start-3 ;;
  A-test-1) host 400 0; ( "$0" afterwait ) > /dev/null 2>&1 & ;;
  B-test-1) host 400 0 ;;
  D-boot-1) host 400 0; later 5 host 5 80 ;;
esac
exit 0
EOF
# The UI test: one COSTRUN line and one meter row per run of the plan; its first invocation gives the batch up after 3 runs.
cat > "$DRY/wt/scripts/test-demo-ui.sh" <<'EOF'
#!/bin/bash
n=$(( $(cat "$DRY/tests" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$DRY/tests"
full=$(mktemp "$DRY/full.XXXXXX"); k=0; sc=$(cat "$DRY/scenario"); rc=0
IFS=';' read -ra items <<< "${ZS_COST_PLAN:-}"
for it in "${items[@]}"; do [ -n "$it" ] || continue
  if [ "$n" = 1 ] && [ $k = 3 ] && [ "$sc" != C ] && [ "$sc" != D ]; then
    "$DRY/event" test 1
    echo "COSTABORT loaded: the load stayed at or above 30 for three waits of 300 s, at ${it%%|*}" >> "$full"; break
  fi
  echo "COSTRUN ${it%%|*} try 1 load0 1.00 load1 1.00 waited 0" >> "$full"
  echo "BUSY t=0 dt=0 busy=0 label=${it%%|*}" >> "$DRY/box/tmp/busy.log"; k=$((k + 1))
done
echo "$k" >> "$DRY/ran"
[ "$sc" != C ] || rc=65
if [ $rc = 0 ]; then echo "** TEST SUCCEEDED **"; else echo "** TEST FAILED **"; fi
echo "exit=$rc · full log: $full"; exit $rc
EOF
chmod +x "$DRY/bin/"* "$DRY/event" "$DRY/wt/scripts/test-demo-ui.sh"
printf 'a|n|-DryCell 1\nb|n|-DryCell 2\n' > "$DRY/cells.txt"

export PATH="$DRY/bin:$PATH"
sleep() { /bin/sleep "$(awk -v s="$1" 'BEGIN {print s / 20}')"; }
export -f sleep
source "$KIT/lib.sh"
host() { "$DRY/event" host "$1" "$2"; }

fails=0; checks=0
ok() { checks=$((checks + 1)); if [ "$1" = 0 ]; then echo "  ok    $2"; else echo "  FAIL  $2"; fails=$((fails + 1)); fi; }
# inorder <file> <regex>...: the regexes match lines of <file> in this order.
inorder() { local f="$1" from=1 re n; shift
  for re in "$@"; do
    n=$(tail -n +"$from" "$f" 2>/dev/null | grep -n -m 1 -E -- "$re" | cut -d: -f1)
    [ -n "$n" ] || { echo "        missing after line $((from - 1)) of $(basename "$f"): $re"; return 1; }
    from=$((from + n))
  done; }

echo "steady"
host 5 80; t=$SECONDS; steady 30 3; r=$?; ok $(( r == 0 && SECONDS - t >= 3 ? 0 : 1 )) "a calm host passes after the whole hold (rc $r, $((SECONDS - t)) s of 3)"
host 5 80; ( /bin/sleep 2; "$DRY/event" host 400 0 ) & steady 30 8; r=$?; wait; ok $(( r != 0 ? 0 : 1 )) "a host that gets loaded during the hold is refused (rc $r)"
host 5 20; steady 30 0; r=$?; ok $(( r != 0 ? 0 : 1 )) "load 5 with 20 % idle is refused (the floor is 40; rc $r)"
host 5 20; CALM_IDLE=10 steady 30 0; r=$?; ok "$r" "the same host passes with CALM_IDLE=10"
host 250 0; t=$SECONDS; steady 300; r=$?; ok $(( r == 0 && SECONDS - t < 20 ? 0 : 1 )) "a coarse limit has no hold and no idle floor (rc $r, $((SECONDS - t)) s)"

# lanerun <scenario> <batchmax> [settlemax]: one batch of lane.sh (2 cells x 3 reps = 6 runs) against the scripted host; 300 s
# at most. SETTLEMAX is 3 s unless given: the scripted loads of A outlast it.
lanerun() { local sc="$1" p t
  rm -rf "$DRY_LOCK" "$DRY/out-$sc" "$DRY/box/tmp/busy.log"
  rm -f "$DRY/creates" "$DRY/boots" "$DRY/tests" "$DRY/ran" "$DRY/simctl.log" "$DRY/progress.log" "$DRY"/lock-*
  echo "$sc" > "$DRY/scenario"
  COST_CELLS="$DRY/cells.txt" COST_WT="$DRY/wt" COST_DD="$DRY/dd" COST_APPS="$DRY/apps" DEVPREFIX=dry- SETTLE=2 SETTLEMAX="${3:-3}" CALM_HOLD=4 \
    BATCHMAX="$2" "$KIT/lane.sh" "dry$sc" iOS-0-0 iPhone-0 "$DRY/out-$sc" 3 > "$DRY/lane-$sc.log" 2>&1 &
  p=$!; t=$((SECONDS + 300))
  while kill -0 "$p" 2>/dev/null; do
    [ $SECONDS -lt $t ] || { killtree "$p"; echo "        lane.sh still ran after 300 s: stopped"; break; }
    /bin/sleep 1
  done
  wait "$p"; LANERC=$?
  ST="$DRY/out-$sc/dry$sc.status"; }

echo "A  two false starts, then a batch whose test gives up once"
host 400 0; ( /bin/sleep 4; "$DRY/event" host 5 80 ) > /dev/null 2>&1 &
lanerun A 900
ok "$LANERC" "lane.sh exits 0 (rc $LANERC)"
inorder "$ST" '^CREATED DRY-DEVICE-1 ' '^FALSESTART 1 .*not calm again 3 s after the settle, device DRY-DEVICE-1 deleted, next hold 8 s' \
  '^CREATED DRY-DEVICE-2 ' '^FALSESTART 2 .*loaded again once the UI lane lock was held, device DRY-DEVICE-2 deleted, next hold 16 s' \
  '^CREATED DRY-DEVICE-3 ' '^UILOCK [0-9]' '^RESUME 1 .* left 3 of 6' \
  '^UILOCK again ' '^HOSTIDLE samples [0-9]+ ' '^RC 0 .* runs 6 .* left 0 of 6' '^EXIT '
ok $? "status file: two false starts, each with its reason, the third device runs, one resume, the host's samples, complete"
ok $(( $(grep -c '^UILOCK [0-9]' "$ST") == 1 && $(grep -c '^DEADLINE' "$ST") == 0 ? 0 : 1 )) "the lock is announced once before the test, no deadline"
inorder "$DRY/simctl.log" '^simctl create ' '^simctl delete DRY-DEVICE-1$' '^simctl create ' '^simctl delete DRY-DEVICE-2$' \
  '^simctl create ' '^simctl delete DRY-DEVICE-3$'
ok $? "each false start's device is deleted before the next one is created; the last one at the end"
ok $(( $(cat "$DRY/creates") == 3 && $(cat "$DRY/boots") == 3 ? 0 : 1 )) "three devices, three boots"
ok $(( $(cat "$DRY/tests") == 2 ? 0 : 1 )) "the test ran twice: no test run at a false start ($(cat "$DRY/tests"))"
ran=$(tr '\n' ' ' < "$DRY/ran" 2>/dev/null)
ok $([ "$ran" = "3 3 " ]; echo $?) "3 runs before the abort, the 3 that were left after it ($ran)"
ok $([ "$(cat "$DRY/lock-at-start-3" 2>/dev/null)" = free ]; echo $?) "the lock taken at false start 2 was given back ($(cat "$DRY/lock-at-start-3" 2>/dev/null))"
ok $([ "$(cat "$DRY/lock-in-wait" 2>/dev/null)" = free ]; echo $?) "the lock is free while the lane waits after the abort ($(cat "$DRY/lock-in-wait" 2>/dev/null))"
ok $([ ! -d "$DRY_LOCK" ]; echo $?) "no lock is left at the end"
inorder "$DRY/progress.log" 'waiting for a calm Mac' 'did not stay calm through the boot.*\(1\)' 'did not stay calm through the boot.*\(2\)' \
  'UI lane lock released, waiting for a calm one'
ok $? "progress log: the wait, both false starts, the wait without the lock"

echo "B  the test gives up and the host never calms: the batch ends at its deadline"
host 5 80
lanerun B 60
inorder "$ST" '^CREATED DRY-DEVICE-1 ' '^UILOCK [0-9]' '^RESUME 1 .* left 3 of 6' '^DEADLINE .* left 3 of 6' '^RC .* runs 3 .* left 3 of 6' '^EXIT '
ok $? "status file: one resume, then the deadline with 3 of 6 left (lane rc $LANERC)"
ok $(( $(grep -c '^UILOCK again' "$ST") == 0 && $(grep -c '^FALSESTART' "$ST") == 0 ? 0 : 1 )) "the lock is not taken again at the deadline, no false start"
ok $(( $(cat "$DRY/tests") == 1 ? 0 : 1 )) "the test ran once ($(cat "$DRY/tests"))"
ok $([ ! -d "$DRY_LOCK" ]; echo $?) "no lock is left at the end"
ok $(grep -q '^simctl delete DRY-DEVICE-1$' "$DRY/simctl.log"; echo $?) "the device is deleted"

echo "C  a test that runs its whole plan and exits 65"
host 5 80
lanerun C 900
ok "$LANERC" "lane.sh exits 0 (rc $LANERC)"
inorder "$ST" '^CREATED DRY-DEVICE-1 ' '^SETTLED .* after 0 s ' '^UILOCK [0-9]' '^TESTRC 65 with every run of the plan done' '^RC 0 .* runs 6 .* left 0 of 6' '^EXIT '
ok $? "status file: a calm host is not kept waiting, the plan ran whole, the test's code is kept, the batch is complete"
ok $(( $(grep -c -E '^(RESUME|FALSESTART)' "$ST") == 0 && $(cat "$DRY/tests") == 1 ? 0 : 1 )) "no resume, no false start, one test run"

echo "D  the boot itself loads the host, which reads calm again within the bound"
host 5 80
lanerun D 900 20
ok "$LANERC" "lane.sh exits 0 (rc $LANERC)"
inorder "$ST" '^CREATED DRY-DEVICE-1 ' '^SETTLED .* after [1-9][0-9]* s ' '^UILOCK [0-9]' '^RC 0 .* runs 6 .* left 0 of 6' '^EXIT '
ok $? "status file: the lane waited for the calm after the settle and wrote how long, then the lock and the whole plan"
ok $(( $(grep -c -E '^(RESUME|FALSESTART)' "$ST") == 0 && $(cat "$DRY/creates") == 1 && $(cat "$DRY/tests") == 1 ? 0 : 1 )) "no false start, one device, one test run"

echo "$((checks - fails)) of $checks checks passed"
if [ $fails = 0 ]; then [ -n "$KEEP" ] || rm -rf "$DRY"; exit 0; fi
echo "files kept in $DRY (lane-<scenario>.log, out-*/dry*.status, simctl.log and progress.log of the last scenario)"
exit 1
