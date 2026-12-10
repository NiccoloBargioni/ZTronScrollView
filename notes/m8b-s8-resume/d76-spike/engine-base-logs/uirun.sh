#!/bin/bash
# uirun.sh <label> <udid> <dd> [--forced] -- <test-demo-ui extra args...>: one demo UI lane under the machine-wide UI lock.
source "$(dirname "$0")/lib.sh"
label=$1; u=$2; dd=$3; shift 3
forced=""; [ "$1" = "--forced" ] && { forced="--forced"; shift; }
[ "$1" = "--" ] && shift
takelock "$LUI" "$label"
trap droplocks EXIT
gate $u
cd "$W" || exit 1
( scripts/test-demo-ui.sh "platform=iOS Simulator,id=$u" $forced -derivedDataPath "$dd" "$@" > "$G/logs/$label.txt" 2>&1 ) &
pid=$!
t=$((SECONDS + ${RT_TIMEOUT:-5400}))
done_at=0
until ! kill -0 $pid 2>/dev/null || [ $SECONDS -ge $t ]; do
  sleep 10
  if [ $done_at -eq 0 ] && grep -qaE "\*\* TEST (SUCCEEDED|FAILED) \*\*" "$(ls -t /var/folders/7y/s6b_jp997bl6j5yw9d17lvfm0000gn/T/ztronscroll-log.* 2>/dev/null | head -1)" 2>/dev/null; then done_at=$SECONDS; fi
  if [ $done_at -ne 0 ] && [ $((SECONDS - done_at)) -ge 45 ]; then break; fi
done
if kill -0 $pid 2>/dev/null; then killtree $pid; echo "TIMEOUT-OR-LINGER" >> "$G/logs/$label.txt"; fi
L=$(ls -t /var/folders/7y/s6b_jp997bl6j5yw9d17lvfm0000gn/T/ztronscroll-log.* | head -1)
cp "$L" "$G/logs/$label.full.txt"
